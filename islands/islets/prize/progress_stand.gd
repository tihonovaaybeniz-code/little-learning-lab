extends "res://common/surface.gd"
## 第 2~5 星或重温通关时的 3D 领奖成长展台。
## 复用礼盒透明正交视口与岛屿主展品，叠加 6 星成长软陶环与无字下一课接力徽记；
## 主控挂接全部收口为独立接口，不读写用户存档，静置自动回到 UPDATE_DISABLED 休眠。
const Catalog := preload("res://islets/prize/catalog.gd")
const Parcel := preload("res://islets/prize/parcel.gd")
const Exhibit := preload("res://islets/prize/exhibit.gd")
const Gift := preload("res://islets/prize/gift.gd")

const WINDOW := Gift.WINDOW
const FINISH := Exhibit.FINISH
const INTRO := 0.56
const HELLO := Gift.HELLO
const STILL_TIME := 0.38
const IDLE_SLEEP_DELAY := 0.05
const GLINTS := Gift.GLINTS
const DRAG_THRESHOLD := 13.0
const TOY_BOX := Rect2(-108.0,-98.0,216.0,196.0)
const RELAY_CENTER := Vector2(188.0,6.0)
const RELAY_BOX := Rect2(120.0,-48.0,136.0,108.0)
const FORWARD_TARGET := Vector2(775.0,590.0)
const RELAY_NODES := [
	Vector2(150.0,-16.0),Vector2(188.0,-16.0),Vector2(226.0,-16.0),
	Vector2(150.0,26.0),Vector2(188.0,26.0),Vector2(226.0,26.0)
]
const GOLD := Color("#FFC136")
const AQUA := Color("#16AEA5")
const CORAL := Color("#F66558")
const WHITE := Color.WHITE

enum Phase { OFF, INTRO, OPEN, GREETING, STILL }
enum Zone { NONE, TOY, RELAY }

var _phase := Phase.OFF
var _timer := 0.0
var _accumulator := 0.0
var _idle_time := 0.0
var _heading := 0.0
var _motion := true
var _obscured := false
var _resume_refresh := false
var _frames := 0
var _redraws := 0
var _relay_pulse := 0.0

var _subject := ""
var _page_id := ""
var _island_name := ""
var _gift_name := ""
var _buddy := ""
var _marks:Array[bool] = []
var _earned := 0
var _current_lesson := -1
var _next_lesson := -1
var _next_lesson_name := ""
var _show_relay := true

var _pointer_key := -1
var _press_zone := Zone.NONE
var _start_pos := Vector2.ZERO
var _last_x := 0.0
var _dragging := false
var _drag_total := 0.0

var _toy := Exhibit.new()
var _stage := Exhibit.new()
var _port:SubViewport
var _image:Sprite2D
var _camera:Camera3D
var _lights:MultiMeshInstance3D

func _init() -> void:
	hide()
	_stage._molds = _toy._molds

func _attach() -> void:
	if is_instance_valid(_port):
		return
	var rig := Gift.setup_viewport(self,_toy,WINDOW,GLINTS)
	_port = rig.port
	_camera = rig.camera
	_image = rig.image
	_lights = rig.lights

func is_active() -> bool:
	return _phase!=Phase.OFF

func is_dormant() -> bool:
	if _phase==Phase.OFF:
		return true
	if _obscured:
		return _port==null or _port.render_target_update_mode==SubViewport.UPDATE_DISABLED
	return _phase==Phase.OPEN and (_port==null or _port.render_target_update_mode==SubViewport.UPDATE_DISABLED)

func next_relay_index() -> int:
	return _next_lesson if _show_relay else -1

func is_relay_shown() -> bool:
	return _phase!=Phase.OFF and _show_relay

func earned_count() -> int:
	return _earned

func gift_label() -> String:
	return _gift_name

func present(subject:String,page:Dictionary,marks:Array,current_lesson:int,motion:bool,next_override:int=-2,show_relay:bool=true) -> bool:
	var toy_title := Catalog.gift_name(subject,page,1)
	if toy_title.is_empty() or not Exhibit.ATLAS.has(subject) or not Exhibit.ATLAS[subject].has(page.id):
		stop()
		return false
	var info := Exhibit.ring_layout(marks,current_lesson,next_override)
	if info.earned<=0:
		stop()
		return false
	cancel_gesture()
	_attach()
	_subject = subject
	_page_id = str(page.id)
	_island_name = str(page.get("name",""))
	_gift_name = toy_title
	_buddy = str(page.get("buddy","heart"))
	_marks = info.lit
	_earned = info.earned
	_current_lesson = info.current
	_show_relay = show_relay
	_next_lesson = info.next if _show_relay else -1
	_next_lesson_name = ""
	var lessons = page.get("lessons",[])
	if _show_relay and _next_lesson>=0 and lessons is Array and _next_lesson<lessons.size():
		var item = lessons[_next_lesson]
		if item is Dictionary:
			_next_lesson_name = str(item.get("name",""))
	accent = Color.hex((Parcel.PAPER.get(subject,Parcel.PAPER.paint)<<8)|255)
	_heading = 0.0
	_motion = motion
	_obscured = false
	_resume_refresh = false
	_frames = 0
	_redraws = 0
	_toy.make_toy(subject,page,1)
	_toy.mount(_port)
	_stage.make_growth_stage(subject,Parcel.PAPER[subject],_marks,_current_lesson,_next_lesson,_show_relay)
	_stage.mount(_port)
	_relay_pulse = 1.0 if _motion else 0.0
	_change(Phase.INTRO if _motion else Phase.OPEN)
	_update(0.0)
	show()
	queue_redraw()
	return true

# 主控单点接入：直接读取宿主只读字段，隔离期无需改动 common/main.gd。
func present_for_host(host) -> bool:
	if host==null or host.get("user")==null:
		stop()
		return false
	var pages:Array = host.user.pages
	var w := int(host.world)
	if w<0 or w>=pages.size():
		stop()
		return false
	var page:Dictionary = pages[w]
	var cur := -1
	if host.get("current") is Dictionary:
		cur = int(host.current.get("lesson_index",-1))
	# 心愿灯与主题小路右下按钮为「看心愿灯 / 回到小路」，不展示/播报本岛下一课接力徽记。
	var from_lantern:bool = host.has_method("in_lantern_course") and bool(host.in_lantern_course())
	var from_trail:bool = host.has_method("in_trail") and bool(host.in_trail())
	var allow_relay:bool = not from_lantern and not from_trail
	var next_override := -2
	if allow_relay and host.get("next") is Dictionary and int(host.next.get("world_index",-1))==w:
		next_override = int(host.next.get("lesson_index",-2))
	return present(str(host.subject),page,host.user.marks(w),cur,bool(host.motion),next_override,allow_relay)

func _change(next_phase:Phase) -> void:
	_phase = next_phase
	_timer = 0.0
	_accumulator = 0.0
	_idle_time = 0.0

func pop() -> bool:
	if _phase==Phase.OFF or _obscured:
		return false
	if _phase in [Phase.GREETING,Phase.STILL] and _timer<0.145:
		return false
	_relay_pulse = 1.0 if _motion else 0.0
	_change(Phase.GREETING if _motion else Phase.STILL)
	_update(0.0)
	queue_redraw()
	return true

func spin(delta_x:float) -> bool:
	if _phase==Phase.OFF or _obscured or not is_finite(delta_x) or is_zero_approx(delta_x):
		return false
	# 沿用礼盒手势比例：轻扫 300 设计像素转一圈，减动模式同样支持手动旋转。
	_heading = wrapf(_heading+delta_x*(TAU/300.0),-PI,PI)
	if _phase!=Phase.OPEN:
		_relay_pulse = 0.0
		_change(Phase.OPEN)
		_update(0.0)
		queue_redraw()
		return true
	_toy.show_toy(FINISH,_heading,0.0,0.0,_motion)
	_request()
	return true

func tick(dt:float,motion:bool) -> void:
	if _phase==Phase.OFF or _obscured:
		return
	if motion!=_motion:
		_motion = motion
		if not _motion:
			_relay_pulse = 0.0
			_change(Phase.OPEN)
			_update(0.0)
			queue_redraw()
			return
	if not is_finite(dt) or dt<=0.0:
		return
	var step_dt := minf(dt,0.1)
	if _phase==Phase.OPEN:
		if _idle_time<IDLE_SLEEP_DELAY:
			_idle_time += step_dt
		if _idle_time>=IDLE_SLEEP_DELAY and is_instance_valid(_port) and _port.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
			_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_timer += step_dt
	if _phase==Phase.STILL:
		if _timer>=STILL_TIME:
			_change(Phase.OPEN)
			_update(0.0)
			queue_redraw()
		return
	_accumulator += step_dt
	var limit := INTRO if _phase==Phase.INTRO else HELLO
	if _timer>=limit:
		_relay_pulse = 0.0
		_change(Phase.OPEN)
		_update(0.0)
		queue_redraw()
	elif _accumulator>=1.0/30.0:
		var frame_dt := _accumulator
		_accumulator = 0.0
		_relay_pulse = clampf(1.0-_timer/limit,0.0,1.0)
		_update(frame_dt)
		queue_redraw()

func set_obscured(hidden:bool) -> void:
	if _obscured==hidden:
		return
	_obscured = hidden
	if hidden:
		cancel_gesture()
		hide()
		if _phase!=Phase.OFF:
			_relay_pulse = 0.0
			_change(Phase.OPEN)
			if is_instance_valid(_lights):
				_lights.visible = false
			if is_instance_valid(_port):
				_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _phase!=Phase.OFF:
		show()
		_update(0.0)
		queue_redraw()

func suspend() -> void:
	cancel_gesture()
	if _phase==Phase.OFF:
		return
	_resume_refresh = true
	_relay_pulse = 0.0
	_change(Phase.OPEN)
	_stage.show_growth_stage(1.0,0.0,false)
	_toy.show_toy(FINISH,_heading,0.0,0.0,false)
	if is_instance_valid(_lights):
		_lights.visible = false
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	queue_redraw()

func cancel_gesture() -> void:
	_pointer_key = -1
	_press_zone = Zone.NONE
	_dragging = false
	_drag_total = 0.0

func has_pointer(key:int) -> bool:
	return _pointer_key==key

func has_any_pointer() -> bool:
	return _pointer_key!=-1

func hit_zone(global_design_pos:Vector2) -> Zone:
	if _phase==Phase.OFF or _obscured or not visible or not global_design_pos.is_finite():
		return Zone.NONE
	var local_p := global_design_pos-position
	if TOY_BOX.has_point(local_p):
		return Zone.TOY
	if _show_relay and RELAY_BOX.has_point(local_p):
		return Zone.RELAY
	return Zone.NONE

func handle_pointer(host,kind:String,key:int,p:Vector2) -> bool:
	if _phase==Phase.OFF or _obscured or not visible:
		return false
	if not p.is_finite():
		if _pointer_key!=-1:
			cancel_gesture()
			return true
		return false
	if kind=="cancel":
		if _pointer_key!=-1:
			cancel_gesture()
			return true
		return false
	if kind=="down":
		if _pointer_key!=-1:
			return true
		if host!=null:
			var host_active = host.get("active")
			if host_active!=null and int(host_active)!=-1:
				return false
			var host_pending = host.get("pending")
			if host_pending is String and not host_pending.is_empty():
				return false
			var lock_left = host.get("frame_lock")
			var ready_at = host.get("ready_after")
			if lock_left!=null and ready_at!=null and float(lock_left)>0.0 and Time.get_ticks_msec()<int(ready_at):
				return false
		var z := hit_zone(p)
		if z==Zone.NONE:
			return false
		_pointer_key = key
		_press_zone = z
		_start_pos = p
		_last_x = p.x
		_dragging = false
		_drag_total = 0.0
		_touch_host_activity(host,p)
		return true
	if key!=_pointer_key:
		return _pointer_key!=-1
	if kind=="move":
		if _press_zone==Zone.TOY:
			if not _dragging and absf(p.x-_start_pos.x)>DRAG_THRESHOLD:
				_dragging = true
			if _dragging:
				var dx := p.x-_last_x
				_last_x = p.x
				_drag_total += absf(dx)
				spin(dx)
				_watch_host(host,p)
		elif _press_zone==Zone.RELAY:
			if p.distance_to(_start_pos)>32.0 or hit_zone(p)!=Zone.RELAY:
				_press_zone = Zone.NONE
		return true
	if kind!="up":
		return true
	var zone := _press_zone
	var was_drag := _dragging
	var moved := _drag_total
	var dist := p.distance_to(_start_pos)
	cancel_gesture()
	_touch_host_activity(host,p)
	if was_drag:
		if moved>=36.0:
			_react_host(host,"discover",position)
		return true
	if zone==Zone.TOY and (hit_zone(p)==Zone.TOY or dist<24.0):
		_celebrate_toy(host)
	elif zone==Zone.RELAY and hit_zone(p)==Zone.RELAY and dist<32.0:
		_cue_next_relay(host)
	return true

func _touch_host_activity(host,p:Vector2) -> void:
	if host==null:
		return
	if "last_tap" in host and "elapsed" in host:
		host.last_tap = host.elapsed
	_watch_host(host,p)

func _watch_host(host,p:Vector2) -> void:
	if host!=null and bool(host.get("motion")) and host.get("actor")!=null and host.actor.has_method("watch"):
		host.actor.watch(p)

func _react_host(host,action:String,target:Vector2) -> void:
	if host!=null and host.get("actor")!=null and host.actor.has_method("react"):
		host.actor.react(action,target)

func _clear_host_caption(host) -> void:
	if host==null:
		return
	if host.get("memory")!=null and host.memory.has_method("reset"):
		host.memory.reset()
	if "story_remaining" in host:
		host.story_remaining = 0.0

func _protect_opening_voice(host) -> bool:
	if host==null:
		return false
	var story_left = host.get("story_remaining")
	var milestone:bool = bool(host.get("done_all")) or bool(host.get("transformed")) or (story_left!=null and float(story_left)>0.0)
	if not milestone:
		return false
	# 全收集、换装或岛屿结局开场语音尚未播完前，点展台只做弹跳与视觉回应，不抢话也不清字幕。
	return host.has_method("speaking") and bool(host.speaking())

func _celebrate_toy(host) -> void:
	pop()
	if host==null:
		return
	var keep_opening := _protect_opening_voice(host)
	if not keep_opening:
		_clear_host_caption(host)
		if host.has_method("fx"):
			host.fx("toy")
		if host.has_method("say") and not _gift_name.is_empty():
			host.say(_gift_name)
	# 联动两侧 3D 小芽与本岛团子一起转身欢呼。
	_react_host(host,"win",position)
	if host.has_method("spark"):
		host.spark(position+Vector2(-78.0,-28.0))
		host.spark(position+Vector2(78.0,-28.0))

func _cue_next_relay(host) -> void:
	if not _show_relay:
		return
	pop()
	if host==null:
		return
	var keep_opening := _protect_opening_voice(host)
	if not keep_opening:
		_clear_host_caption(host)
		if host.has_method("fx"):
			host.fx("pop")
		var voice_line := _next_lesson_name if not _next_lesson_name.is_empty() else _island_name
		if host.has_method("say") and not voice_line.is_empty():
			host.say(voice_line)
	_react_host(host,"invite",FORWARD_TARGET)
	if host.has_method("spark"):
		host.spark(position+RELAY_CENTER)

func _request() -> void:
	_frames += 1
	_idle_time = 0.0
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE

func _update(dt:float) -> void:
	var t_toy := FINISH
	var stage_t := 1.0
	var pulse := 0.0
	var greeting := 0.0
	if _phase==Phase.INTRO:
		var u := clampf(_timer/INTRO,0.0,1.0)
		# 从 0.72 进入避免触发拆礼盒时的整圈翻滚，仅保留轻盈弹出回弹。
		t_toy = lerpf(0.72,FINISH,u)
		stage_t = u
		pulse = u
	elif _phase==Phase.GREETING:
		greeting = clampf(_timer/HELLO,0.0,1.0)
		pulse = greeting
	_stage.show_growth_stage(stage_t,pulse,_motion)
	_toy.show_toy(t_toy,_heading,greeting,dt,_motion)
	var sparkle := -1.0
	if _phase==Phase.GREETING:
		sparkle = greeting
	elif _phase==Phase.STILL:
		sparkle = 0.56
	_sparkles(sparkle)
	_request()

func _sparkles(u:float) -> void:
	if not is_instance_valid(_lights):
		return
	_lights.visible = u>=0.0 and u<=1.0
	if not _lights.visible:
		return
	for i in GLINTS:
		for j in 2:
			_lights.multimesh.set_instance_transform(i*2+j,Gift._spark_pose(i,j,u))

func _notification(what:int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _phase!=Phase.OFF:
				_resume_refresh = true
				if is_instance_valid(_port):
					_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			if _resume_refresh:
				_resume_refresh = false
				if _phase!=Phase.OFF and not _obscured and visible and is_instance_valid(_port):
					Gift.sync_viewport_density(_port,_image,WINDOW)
					_request()
					queue_redraw()
		NOTIFICATION_WM_SIZE_CHANGED:
			if Gift.sync_viewport_density(_port,_image,WINDOW) and _phase!=Phase.OFF and not _obscured and visible:
				_request()

func stop() -> void:
	cancel_gesture()
	hide()
	_obscured = false
	_resume_refresh = false
	_relay_pulse = 0.0
	_change(Phase.OFF)
	_subject = ""
	_page_id = ""
	_island_name = ""
	_gift_name = ""
	_buddy = ""
	_marks.clear()
	_earned = 0
	_current_lesson = -1
	_next_lesson = -1
	_next_lesson_name = ""
	_show_relay = false
	_toy.reset()
	_stage.reset()
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_image.free()
		_port.free()
	_port = null
	_camera = null
	_lights = null
	_image = null

func _draw() -> void:
	draw_stand(self)

func draw_stand(s) -> void:
	if _phase==Phase.OFF or _obscured or not visible:
		return
	_redraws += 1
	# 净白圆底已由 hud._award() 统一绘制（与礼盒台一致），此处仅绘无字滑转提示与接力徽记，避免叠影。
	_draw_spin_cues(s)
	if _show_relay:
		_draw_relay_badge(s)

func _draw_spin_cues(s) -> void:
	# 两侧无字弧形转向提示，帮助不识字的幼儿感知可左右滑转。
	var tint := Color(0.95,0.75,0.34,0.68)
	for side in [-1.0,1.0]:
		var pts := PackedVector2Array()
		for i in 9:
			var a := lerpf(0.28,0.88,i/8.0)
			pts.append(Vector2(side*80.0*cos(a),80.0*sin(a)*0.84+6.0))
		s.draw_polyline(pts,tint,3.2,true)
		var tip := pts[0]
		s.draw_colored_polygon(PackedVector2Array([
			tip+Vector2(0.0,-5.0),
			tip+Vector2(side*6.0,3.0),
			tip+Vector2(-side*5.0,4.0)
		]),tint)

func _draw_relay_badge(s) -> void:
	# 右侧安全留白内的纯图形接力徽记：无任何文字，直觉展示本岛 6 星进展与下一课接力位置。
	var rect := RELAY_BOX
	var border := GOLD if _next_lesson<0 else AQUA
	s.plate(rect,cream,28.0,5.0,border,4.0)
	if _next_lesson<0:
		_draw_complete_emblem(s)
		return
	var track := Color("#E5D1AC")
	for pair in [[0,1],[1,2],[3,4],[4,5]]:
		var a:Vector2 = RELAY_NODES[pair[0]]
		var b:Vector2 = RELAY_NODES[pair[1]]
		var lit_edge := _marks[pair[0]] and _marks[pair[1]]
		s.draw_line(a,b,GOLD if lit_edge else track,4.0 if lit_edge else 3.0,true)
	# 上下排拐弯虚线连接第 3 课到第 4 课。
	var bend := PackedVector2Array([Vector2(226.0,-4.0),Vector2(226.0,5.0),Vector2(150.0,5.0),Vector2(150.0,14.0)])
	s.draw_polyline(bend,GOLD if (_marks[2] and _marks[3]) else track,2.6,true)
	for i in Exhibit.RING_STARS:
		var pt:Vector2 = RELAY_NODES[i]
		if _marks[i]:
			if i==_current_lesson:
				var ring_r := 14.2+(1.8*sin(PI*_relay_pulse) if _motion and _relay_pulse>0.0 else 0.0)
				s.draw_circle(pt,ring_r,Color("#FFE699"),true,-1,true)
				s.draw_arc(pt,ring_r,0.0,TAU,28,accent,2.6,true)
				s.star(pt,10.6,GOLD)
			else:
				s.draw_circle(pt,11.0,WHITE,true,-1,true)
				s.star(pt,9.4,GOLD)
		elif i==_next_lesson:
			var pulse_r := 14.0+(2.2*sin(PI*_relay_pulse) if _motion and _relay_pulse>0.0 else 0.0)
			s.draw_circle(pt,pulse_r,AQUA,true,-1,true)
			s.draw_circle(pt,10.2,WHITE,true,-1,true)
			s.draw_colored_polygon(PackedVector2Array([
				pt+Vector2(-4.0,-5.8),
				pt+Vector2(6.5,0.0),
				pt+Vector2(-4.0,5.8)
			]),CORAL)
			# 下一课节点上方加一个小指示箭头，强化接力落点。
			var top := pt+Vector2(0.0,-pulse_r-2.5)
			s.draw_colored_polygon(PackedVector2Array([
				top+Vector2(-5.0,-6.0),
				top+Vector2(5.0,-6.0),
				top
			]),CORAL)
		else:
			s.draw_circle(pt,6.6,Color("#E6D4B4"),true,-1,true)
			s.draw_circle(pt,2.6,WHITE,true,-1,true)

func _draw_complete_emblem(s) -> void:
	# 全岛 6 星通关重温：6 颗金星环绕皇冠与向右前进双箭标。
	var center := RELAY_CENTER+Vector2(0.0,-8.0)
	s.draw_arc(center,30.0,0.0,TAU,36,Color("#FFE394"),3.0,true)
	for i in Exhibit.RING_STARS:
		var angle := -PI*0.5+TAU*i/float(Exhibit.RING_STARS)
		s.star(center+Vector2.from_angle(angle)*30.0,7.5,GOLD)
	# 中央金色小皇冠图形
	s.draw_colored_polygon(PackedVector2Array([
		center+Vector2(-12.0,7.0),
		center+Vector2(-14.0,-6.0),
		center+Vector2(-5.5,0.0),
		center+Vector2(0.0,-10.0),
		center+Vector2(5.5,0.0),
		center+Vector2(14.0,-6.0),
		center+Vector2(12.0,7.0)
	]),GOLD)
	s.draw_circle(center+Vector2(0.0,-10.0),2.6,CORAL,true,-1,true)
	# 底部向右启航双箭头
	for k in 2:
		var q := RELAY_CENTER+Vector2(-5.0+k*12.0,36.0)
		s.draw_polyline(PackedVector2Array([q+Vector2(-5.0,-6.0),q+Vector2(2.0,0.0),q+Vector2(-5.0,6.0)]),AQUA,3.6,true)
