extends "res://common/surface.gd"
## 星星册里的一座小镇。课程进度只用于展示已经获得的玩具，不扣除星星。
const Program=preload("res://islets/village/program.gd")
const START := "选个玩具，放到小镇的圆点上吧。"
const PICK := "点一点下面的玩具吧。"
const PLACE := "找个空圆点，放在这里吧。"
const MOVE := "拖一拖，帮它换个地方。也可以点转一转。"
const STORED := "玩具收进箱子啦，还能再拿出来。"
const FULL := "这里摆满啦，换个地方试试吧。"
const EMPTY := "先点小镇里的一个玩具吧。"
const LOCK_ONE := "到这座岛玩过一关，就能带回这个玩具。"
const LOCK_ALL := "把这座岛的六关都玩完，就能带回它啦。"
const GROUNDS := ["花花草地","贝壳沙滩","星光花园","云朵雪乡"]
const STARTERS := ["彩色小屋","小松林","热气球","小花园"]

static func voices() -> Array:
	return [START,PICK,PLACE,MOVE,STORED,FULL,EMPTY,LOCK_ONE,LOCK_ALL,Program.PICK,Program.READY,Program.COME]+GROUNDS+STARTERS

const Layout := preload("res://islets/village/plan.gd")
const Board := preload("res://islets/village/board.gd")
const Overlay := preload("res://islets/village/overlay.gd")
const Cast := preload("res://common/cast.gd")
const Spot := preload("res://cast/spot.gd")
const WINDOW := Vector2(1120,656)
const AREA := 20
const UNDO := 21
const REDO := 22
const DANCE := 23
const TURN := 24
const PACK := 25
const LEFT := 26
const RIGHT := 27
const WRITE:=28
const VISITOR := 29
const INVITE:=Vector2(324,509)
# 团子访友单角舞台停靠在左右安全角，避开 13 个摆位、两侧按钮、顶栏与底部抽屉。
const VISITOR_LEFT := Vector2(192.0,212.0)
const VISITOR_RIGHT := Vector2(1088.0,212.0)
const VISITOR_HEIGHT := 98.0
const VISITOR_IDLE_SLEEP := 0.05
const VISITOR_STILL_GLINT := 0.42
const PORT_IDLE_SLEEP := 0.05
const PORT_IDLE_FRAMES := 2
const BUTTONS := {
	AREA:Vector2(74,173),UNDO:Vector2(74,309),REDO:Vector2(74,445),
	DANCE:Vector2(1206,173),TURN:Vector2(1206,309),PACK:Vector2(1206,445),
	LEFT:Vector2(63,620),RIGHT:Vector2(1217,620)
}

var hub
var program
var _home_folder:=""
var _program_invited:=false
var plan := Layout.new()
var board := Board.new()
var layer := Overlay.new()
var chosen := -1
var picked := ""
var held := -1
var hover := -1
var drag := false
var party := false
var time := 0.0
var _origin := Vector2.ZERO
var _pointer := false
var _locked := ""
var _swipe := false
var _queue:Array = []
var _next_beat := 0.0
var _port:SubViewport
var _image:Sprite2D
var _dirty_time := 0.0
var _port_idle := 0.0
var _port_frames := 0
var _loaded := false
var _exit_check := false
var _abandoned := false
var _island_buddies:Dictionary = {}
var _visitor_spot:Spot = null
var _visitor_shadow:GradientTexture2D = null
var _visitor_buddy := ""
var _visitor_island := ""
var _visitor_toy := ""
var _visitor_foot := VISITOR_RIGHT
var _visitor_target := Vector2(640.0,337.0)
var _visitor_action := "idle"
var _visitor_elapsed := 0.0
var _visitor_active_left := 0.0
var _visitor_time := 0.0
var _visitor_dormant := true
var _visitor_sleep_wait := 0.0
var _visitor_glint_left := 0.0
var _visitor_hidden_for_drag := false
var _visitor_frames := 0
var _visitor_motion := true
var _visitor_speaking := false
var _visitor_voice_lines:Array[String] = []

func setup(host,subject:String,pages:Array,completed:Dictionary,folder:String,carry:String="") -> void:
	hub = host
	_home_folder=folder
	_island_buddies.clear()
	for page in pages:
		if page is Dictionary and page.get("id") is String and not page.id.is_empty():
			var buddy_id := str(page.get("buddy","heart"))
			if not Cast.NAMES.has(buddy_id):
				buddy_id = "heart"
			_island_buddies[page.id] = {"buddy":buddy_id,"island":str(page.get("name",""))}
	plan.prepare(subject,pages,completed,folder,STARTERS)
	# 从领奖页带来的玩具直接选中，落到哪里仍由孩子决定，绝不覆盖已摆好的玩具。
	if not carry.is_empty() and plan.available(carry):
		plan.page = floori(plan.order.find(carry)/float(plan.PAGE_SIZE))
		plan.dirty = true
		if plan.has_room():picked = carry
	_view()
	layer.h = self
	layer.accent = accent
	add_child(layer)
	_loaded = true
	_build()
	_reset_hint()
	if not picked.is_empty():
		_visit_for_toy(picked,Board.FOCUS,"nod")
	if plan.recovered and not plan.newer_format:
		hub.note("已从上一次完整布置恢复" if plan.revision>0 else "布置未能读出，先用初始小镇")
	if not picked.is_empty():
		hub.sequence([plan.cards[picked].name,PLACE])
	elif not carry.is_empty() and plan.available(carry):
		hub.say(FULL)
	else:
		hub.say(START)

func _view() -> void:
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.msaa_3d = Viewport.MSAA_2X
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_port)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = WINDOW.y
	camera.near = 110
	camera.far = 2080
	camera.transform = Transform3D(Board.FACE,Board.VIEW*1080)
	_port.add_child(camera)
	camera.current = true
	_image = Sprite2D.new()
	_image.centered = true
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_image.position = Board.FOCUS
	_fit()
	_image.texture = _port.get_texture()
	add_child(_image)
	get_viewport().size_changed.connect(_fit)

func _fit() -> void:
	if not is_instance_valid(_port) or not is_instance_valid(_image):
		return
	var physical := DisplayServer.window_get_size()
	var density := 1.25 if minf(physical.x/1280.0,physical.y/720.0)>1.47 else 1.0
	var dimensions:=WINDOW if program==null else Vector2(1280,WINDOW.y)
	_port.size = Vector2i(dimensions*density)
	_image.scale = Vector2.ONE/density
	_refresh()

func _refresh(controls:=true) -> void:
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	_port_idle = 0.0
	_port_frames = 0
	if controls:
		layer.redraw_program()

func board_dormant() -> bool:
	return not is_instance_valid(_port) or _port.render_target_update_mode==SubViewport.UPDATE_DISABLED

func _notification(what:int) -> void:
	if not _loaded:
		return
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(_port):
			_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_WM_WINDOW_FOCUS_IN:
		# 切后台返回前台时单帧重绘 3D 视口，防 GLES3 上下文重建后黑屏，随后按静置规则归回 UPDATE_DISABLED。
		if is_instance_valid(_port):
			_refresh(false)
		if has_visitor() and is_instance_valid(_visitor_spot):
			_visitor_sleep_wait = 0.0
			_step_visitor_pose(0.0,true)

func _exit_tree() -> void:
	var vp := get_viewport()
	if vp!=null and vp.size_changed.is_connected(_fit):
		vp.size_changed.disconnect(_fit)
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _build() -> void:
	board.build_village(plan)
	board.mount(_port)
	queue_redraw()
	_refresh()
	if plan.newer_format:
		hub.note("新版存档受保护，本次布置不会保存")
	elif plan.failed and plan.pending_edits:
		hub.note("存档有变化，原布置未覆盖" if plan.conflict else "布置暂未保存，请留一点空间")

func tick(dt:float) -> void:
	if not _loaded:
		return
	time += dt
	if program!=null:
		program.tick(dt)
		return
	if is_instance_valid(_port) and _port.render_target_update_mode==SubViewport.UPDATE_ONCE:
		_port_frames += 1
	if party:
		_next_beat -= dt
		if _next_beat<=0:
			if _queue.is_empty():
				_stop_party()
				if has_visitor() and hub.motion:
					_greet_visitor("win",Board.FOCUS)
				if not _program_invited and hub.has_method("speaking") and not hub.speaking():
					_program_invited=true
					hub.say(Program.COME)
				if hub.motion:
					hub.cheer()
			else:
				var slot:int = _queue.pop_front()
				board.wake(slot)
				var placed_item := plan.placed(slot)
				if not placed_item.is_empty():
					var placed_card:Dictionary = plan.cards.get(placed_item.id,{})
					if int(placed_card.get("tier",0))>0:
						_visit_for_toy(placed_item.id,Board.model_center(slot),"win")
				hub.spark(Board.model_center(slot))
				hub.fx("pop")
				_next_beat = 0.81 if hub.motion else 0.52
	_dirty_time += minf(0.1,dt)
	if _dirty_time>=1.0/30.0:
		if board.animate_frame(_dirty_time,hub.motion):
			_refresh()
		else:
			if not party and is_instance_valid(_port) and _port.render_target_update_mode==SubViewport.UPDATE_ONCE:
				_port_idle += _dirty_time
				if _port_frames>=PORT_IDLE_FRAMES and _port_idle>=PORT_IDLE_SLEEP:
					_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if hub.motion and (picked!="" or plan.has_toy(chosen) or drag):
				# 选中时只有空位提示需要脉动，静置和关闭动态均无需刷新上层控件。
				layer.queue_redraw()
		_tick_visitor(_dirty_time)
		_dirty_time = 0.0

func _reset_hint() -> void:
	if picked!="":
		hub.prompt("点一个空圆点放下")
	elif chosen>=0:
		hub.prompt("点空位搬家，拖动可交换" if plan.has_toy(chosen) else "再选一个玩具")
	else:
		hub.prompt(GROUNDS[plan.district]+" · 选玩具摆一摆")

func hint() -> void:
	if program!=null:
		program.hint()
		return
	_clear_visitor_speech()
	if party:
		hub.say(GROUNDS[plan.district])
	elif _locked!="":
		var card:Dictionary = plan.cards[_locked]
		hub.sequence([card.name,LOCK_ONE if card.lock==1 else LOCK_ALL])
	elif picked!="":
		hub.say(PLACE)
	elif chosen>=0:
		hub.say(MOVE if plan.has_toy(chosen) else PICK)
	else:
		hub.say(START)

func suspend() -> void:
	if not _loaded:
		return
	_cancel_hand()
	if program!=null:
		program.suspend()
		return
	_stop_party()
	_sleep_visitor()
	board.rest()
	_refresh()
	# 退出确认期间只接受外层明确的重试。切后台和 leave 不能替孩子重新决定。
	if not _exit_check and not _abandoned and not _preserve_layout():
		hub.note("布置暂未保存")

func _preserve_layout() -> bool:
	if plan.newer_format:
		return true
	var saved := plan.save()
	# 新版只允许临时试摆。仅玩具箱翻页等偏好写入失败时，不要求家长放弃作品。
	return saved or plan.newer_format or not plan.pending_edits

func try_preserve() -> bool:
	if program!=null:return program.try_preserve()
	if not _loaded or _abandoned:
		return true
	_exit_check = true
	return _preserve_layout()

func abandon_changes() -> void:
	if program!=null:
		program.abandon_changes()
		return
	# 只有主控长按确认后调用。旧存档与上一次完整的撤回记录保留原样。
	_abandoned = true
	_exit_check = true
	if _loaded:
		_cancel_hand()

func leave() -> void:
	suspend()
	_dispose_visitor()
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if program!=null:
		program.leave()
		program=null
	_loaded = false

func _rehearse() -> void:
	# 进入前先确认布置已保存，排练始终只操作副本。
	if not _preserve_layout():
		hub.note("小镇还没存好，先留在这里")
		return
	_hide_visitor()
	_program_invited=true
	hub.sound.clear()
	hub.sound.set_scene(false)
	program=Program.new()
	_fit()
	program.setup(self,_home_folder)
	queue_redraw()

func finish_return() -> void:
	if program==null:return
	program.leave()
	program=null
	_fit()
	_build()
	_reset_hint()
	hub.sound.clear()
	hub.sound.set_scene(true)

func back() -> bool:
	if program!=null:
		if program.back():return true
		if not try_preserve():hub.cannot_store()
		else:finish_return()
		return true
	if not drag:
		return false
	_cancel_hand()
	return true

func _stop_party() -> void:
	if not party:
		return
	party = false
	_queue.clear()
	board.rest()
	_sleep_visitor()
	_refresh()
	_reset_hint()

func _start_party() -> void:
	if party:
		_stop_party()
		return
	_queue = plan.populated()
	if _queue.is_empty():
		hub.say(START)
		return
	_deselect()
	party = true
	_next_beat = 0
	hub.prompt("小镇开派对啦")

func _cancel_hand(restore_visitor:=true) -> void:
	var was_drag := drag
	if drag:
		board.stop_drag()
		_refresh()
		_reset_hint()
	_pointer = false
	held = -1
	hover = -1
	drag = false
	_swipe = false
	if was_drag and restore_visitor:
		_restore_visitor_after_cancel()
	layer.queue_redraw()

func _deselect() -> void:
	chosen = -1
	picked = ""
	_hide_visitor()
	_reset_hint()
	queue_redraw()
	layer.queue_redraw()

func _nearest(p:Vector2,dropping:bool) -> int:
	if p.x<146 or p.x>1134 or p.y<103 or p.y>518:
		return -1
	var best := 1.0
	var match_id := -1
	for i in Board.SLOTS.size():
		var center:Vector2 = Board.SLOTS[i]
		var extents := Vector2(80,55)
		if plan.has_toy(i):
			center.y -= 32.0
			extents = Vector2(83,78)
		else:
			center.y -= 7.0
		if dropping:
			extents += Vector2(21,23)
		var score := ((p-center)/extents).length_squared()
		if score<best:
			match_id = i
			best = score
	return match_id

func _hit(p:Vector2) -> int:
	if Rect2(INVITE-Vector2(102,33),Vector2(204,66)).has_point(p):return WRITE
	for button in BUTTONS:
		var d:Vector2 = (p-BUTTONS[button]).abs()
		if d.x<(42 if button==LEFT or button==RIGHT else 57) and d.y<60:
			return button
	if p.y>=547 and p.y<=705:
		for i in plan.PAGE_SIZE:
			if absf(Board.shelf_pos(i).x-p.x)<90.0 and not plan.shelf(i).is_empty():
				return Board.TRAY_FIRST+i
	var slot := _nearest(p,false)
	if slot>=0:
		return slot
	# 手里正拿抽屉玩具待落草地时屏蔽访友命中，避免后排摆位误触访友。
	if picked.is_empty() and has_visitor() and visitor_rect().has_point(p):
		return VISITOR
	return -1

func _can_drag() -> bool:
	if held>=Board.TRAY_FIRST and held<AREA:
		var item := plan.shelf(held-Board.TRAY_FIRST)
		return not item.is_empty() and item.lock==0
	return plan.has_toy(held)

func _drag_to(p:Vector2) -> void:
	var d := p-_origin
	if not drag:
		if held<AREA and _origin.y>=547 and p.y>=530 and absf(d.x)>1.25*absf(d.y):
			_swipe = true
			return
		if not _can_drag() or d.length()<18.0:
			return
		_swipe = false
		drag = true
		_yield_visitor_for_drag()
		board.begin_drag(held)
		hub.fx("soft")
	var next := _nearest(p,true)
	if next!=hover:
		hover = next
		if hover<0:
			hub.prompt("松手会回到原处")
		elif not plan.reserved_id(hover).is_empty():
			hub.prompt("位置已保留，换个空位吧")
		else:
			if held<Board.TRAY_FIRST and plan.has_toy(hover) and held!=hover:
				hub.prompt("松手，让它们换位置")
			elif held>=Board.TRAY_FIRST and plan.has_toy(hover):
				hub.prompt("这里有玩具啦，找个空位")
			else:
				hub.prompt("松开小手，摆好啦")
	board.pull(p)
	_refresh()

func touch(kind:String,p:Vector2) -> void:
	if not _loaded or _abandoned:
		return
	if program!=null:
		program.touch(kind,p)
		return
	if not p.is_finite():
		_cancel_hand()
		return
	if kind=="cancel":
		_cancel_hand()
		return
	if kind=="down":
		_exit_check = false
		_cancel_hand()
		_pointer = true
		_locked = ""
		held = _hit(p)
		_origin = p
		if held!=DANCE:
			_stop_party()
		layer.queue_redraw()
		return
	if not _pointer:
		return
	if kind=="move":
		_drag_to(p)
		return
	if kind!="up":
		return
	_drag_to(p)
	var start := held
	var destination := hover
	var carrying := drag
	var page_swipe := _swipe and absf(p.x-_origin.x)>78
	var distance := p.distance_to(_origin)
	_cancel_hand(not carrying or destination<0)
	if carrying:
		_drop(start,destination)
	elif page_swipe:
		_page(1 if p.x<_origin.x else -1)
	elif start==VISITOR:
		if _hit(p)==VISITOR and distance<28.0:
			_action(VISITOR)
	elif start>=0 and (start==_hit(p) or distance<23):
		if start>=AREA:
			_action(start)
		elif start>=Board.TRAY_FIRST:
			_pick(start-Board.TRAY_FIRST)
		else:
			_visit(start)
	elif start<0 and distance<23:
		_deselect()

func _drop(from:int,to:int) -> void:
	if to<0:
		_reset_hint()
		return
	if _kept(to):
		_restore_visitor_after_cancel()
		return
	if from>=Board.TRAY_FIRST:
		var item := plan.shelf(from-Board.TRAY_FIRST)
		if not item.is_empty():
			_place(item.id,to)
		else:
			_restore_visitor_after_cancel()
	elif from!=to:
		_move(from,to)
	else:
		_visit(from)

func _pick(index:int) -> void:
	var item := plan.shelf(index)
	if item.is_empty():
		return
	if item.lock!=0:
		_locked = item.id
		hub.fx("soft")
		hub.prompt("玩一关带回这个玩具" if item.lock==1 else "再玩 "+str(item.goal-item.earned)+" 关带回它")
		hint()
		return
	if chosen>=0 and not plan.has_toy(chosen):
		_place(item.id,chosen)
		return
	if picked==item.id:
		_deselect()
		return
	if not plan.has_room():
		_clear_visitor_speech()
		hub.prompt("摆满啦，换场地或收起")
		hub.say(FULL)
		return
	picked = item.id
	chosen = -1
	_clear_visitor_speech()
	hub.fx("tap")
	hub.prompt("点一个空圆点放下")
	# 保持选玩具原单句节奏，访友仅无声开心点头，双句播报专属留给直接点访友。
	hub.say(item.name)
	if int(item.get("tier",0))>0:
		_visit_for_toy(item.id,Board.shelf_pos(index),"nod")
	else:
		_hide_visitor()
	queue_redraw()
	layer.queue_redraw()

func _kept(index:int) -> bool:
	var id := plan.reserved_id(index)
	if id.is_empty():
		return false
	_clear_visitor_speech()
	hub.fx("soft")
	if plan.cards.has(id):
		_locked = id
		hub.prompt(plan.cards[id].island+" · 位置已保留")
		hint()
	else:
		hub.prompt("位置已保留，换个空位吧")
		hub.say(PLACE if plan.has_room() else FULL)
	return true

func _visit(index:int) -> void:
	if _kept(index):
		return
	if not plan.has_toy(index):
		if picked!="":
			_place(picked,index)
		elif plan.has_toy(chosen):
			_move(chosen,index)
		elif chosen==index:
			_deselect()
		else:
			chosen = index
			_hide_visitor()
			hub.fx("tap")
			hub.prompt("再选一个玩具")
			hub.say(PICK)
			layer.queue_redraw()
		return
	chosen = index
	picked = ""
	_clear_visitor_speech()
	var record:Dictionary = plan.cards[plan.placed(index).id]
	hub.say(record.name)
	hub.prompt("点空位搬家，拖动可交换")
	hub.fx("pop")
	board.wake(index)
	if int(record.get("tier",0))>0:
		_visit_for_toy(record.id,Board.model_center(index),"nod")
	else:
		_hide_visitor()
	queue_redraw()
	_refresh()

func _place(id:String,index:int) -> void:
	if not plan.install(id,index):
		_clear_visitor_speech()
		_restore_visitor_after_cancel()
		hub.prompt("找个空圆点放下")
		hub.say(PLACE if plan.has_room() else FULL)
		return
	var heard := picked==id
	_landed(index)
	_clear_visitor_speech()
	var card:Dictionary = plan.cards[id]
	if not heard:
		hub.say(card.name)
	if int(card.get("tier",0))>0:
		_visit_for_toy(id,Board.model_center(index),"jump" if not heard else "nod")
	else:
		_hide_visitor()

func _move(source:int,target:int) -> void:
	var swap := plan.has_toy(target)
	if plan.shift(source,target):
		_landed(target)
		var moved_id := str(plan.placed(target).get("id",""))
		if int(plan.cards.get(moved_id,{}).get("tier",0))>0:
			_visit_for_toy(moved_id,Board.model_center(target),"nod")
		else:
			_hide_visitor()
		if swap:
			hub.spark(Board.model_center(source))
			hub.prompt("两件玩具换好位置啦")
	else:
		_visit(target)

func _landed(slot:int) -> void:
	chosen = slot
	picked = ""
	_build()
	board.wake(slot)
	hub.spark(Board.model_center(slot))
	hub.fx("block")
	hub.prompt("点玩具听一听，转一转")

func _page(delta:int) -> void:
	plan.turn_page(delta)
	picked = ""
	if plan.has_toy(chosen):
		chosen = -1
	_hide_visitor()
	hub.fx("page")
	if chosen>=0:
		hub.prompt("再选一个玩具")
	else:
		_reset_hint()
	_build()

func _action(code:int) -> void:
	if code==LEFT or code==RIGHT:
		_page(-1 if code==LEFT else 1)
		return
	if code==VISITOR:
		_tap_visitor()
		return
	if code not in [TURN,PACK,UNDO,REDO]:hub.fx("tap")
	match code:
		AREA:
			if not plan.change_district(1):
				hub.note("这次没存好，先留在这里")
				return
			_deselect()
			hub.say(GROUNDS[plan.district])
			_build()
		DANCE:
			_start_party()
		WRITE:
			_rehearse()
		UNDO,REDO:
			if plan.undo(code==REDO):
				_deselect()
				_build()
				hub.fx("soft")
			elif not (plan.redo_stack if code==REDO else plan.undo_stack)[plan.district].is_empty():
				hub.prompt("这一步会改动保留的玩具")
			else:
				hub.prompt("还没有可恢复的动作" if code==REDO else "还没有可撤回的动作")
		TURN,PACK:
			if not plan.has_toy(chosen):
				_clear_visitor_speech()
				hub.prompt("先点小镇里的玩具")
				hub.say(EMPTY)
			elif code==TURN:
				if plan.turn(chosen):
					_build()
					hub.fx("toy")
					hub.spark(Board.model_center(chosen))
					var turned_id := str(plan.placed(chosen).get("id",""))
					if int(plan.cards.get(turned_id,{}).get("tier",0))>0:
						_visit_for_toy(turned_id,Board.model_center(chosen),"nod")
			elif plan.pack(chosen):
				hub.fx("tidy")
				_deselect()
				_build()
				hub.say(STORED)
				hub.prompt("收好啦，点撤回能拿回来")

func has_visitor() -> bool:
	return not _visitor_buddy.is_empty() and is_instance_valid(_visitor_spot) and _visitor_spot.visible and not drag and program==null

func visitor_pos() -> Vector2:
	return _visitor_foot

func visitor_name() -> String:
	return Cast.NAMES.get(_visitor_buddy,"")

func visitor_island() -> String:
	return _visitor_island

func visitor_glint() -> float:
	return clampf(_visitor_glint_left/VISITOR_STILL_GLINT,0.0,1.0)

func visitor_rect() -> Rect2:
	return Rect2(_visitor_foot-Vector2(40.0,92.0),Vector2(80.0,102.0))

func visitor_dormant() -> bool:
	if not is_instance_valid(_visitor_spot):
		return true
	return _visitor_dormant and _visitor_spot._view.render_target_update_mode==SubViewport.UPDATE_DISABLED

func visitor_owns_voice() -> bool:
	if not _visitor_speaking or not has_visitor() or hub==null:
		return false
	if hub.has_method("voice_enabled") and not bool(hub.voice_enabled()):
		return false
	if hub.has_method("speaking") and not bool(hub.speaking()):
		return false
	if hub.has_method("current_voice"):
		var cur_v := str(hub.current_voice())
		if cur_v.is_empty() or not _visitor_voice_lines.has(cur_v):
			return false
	return true

func _clear_visitor_speech() -> void:
	_visitor_speaking = false
	_visitor_voice_lines.clear()

func _top_bar_buddy() -> String:
	if hub==null:
		return ""
	var guest_val = hub.get("guest")
	if guest_val is String and not guest_val.is_empty():
		return guest_val
	var cur = hub.get("current")
	if cur is Dictionary and cur.get("buddy") is String:
		return str(cur.buddy)
	return ""

func _host_stars() -> int:
	if hub!=null and hub.get("user")!=null and hub.user.get("completed") is Dictionary:
		return hub.user.completed.size()
	return 0

func _island_info_for_toy(toy_id:String) -> Dictionary:
	if toy_id.is_empty() or not plan.available(toy_id):
		return {}
	var card:Dictionary = plan.cards.get(toy_id,{})
	if int(card.get("tier",0))<=0:
		return {}
	return _island_buddies.get(toy_id.get_basename(),{})

func _build_visitor_shadow() -> GradientTexture2D:
	if _visitor_shadow!=null:
		return _visitor_shadow
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0,0.22,0.46,0.68,0.84,0.94,1.0])
	grad.colors = PackedColorArray([
		Color.WHITE,Color(1,1,1,0.94),Color(1,1,1,0.68),Color(1,1,1,0.32),
		Color(1,1,1,0.10),Color(1,1,1,0.02),Color(1,1,1,0.0)
	])
	_visitor_shadow = GradientTexture2D.new()
	_visitor_shadow.gradient = grad
	_visitor_shadow.width = 64
	_visitor_shadow.height = 64
	_visitor_shadow.fill = GradientTexture2D.FILL_RADIAL
	_visitor_shadow.fill_from = Vector2(0.5,0.5)
	_visitor_shadow.fill_to = Vector2(1.0,0.5)
	return _visitor_shadow

func _ensure_visitor_spot() -> void:
	if is_instance_valid(_visitor_spot):
		return
	# 全小镇仅复用唯一一份单角 Spot 透明舞台，保留透明黑清屏与既有角色修复。
	_visitor_spot = Spot.new()
	_visitor_spot.name = "IslandVisitor"
	add_child(_visitor_spot)
	if is_instance_valid(layer):
		move_child(_visitor_spot,layer.get_index())
	_visitor_spot.prepare(false,_build_visitor_shadow())

func _visit_for_toy(toy_id:String,toy_pos:Vector2,action:String="nod") -> bool:
	if program!=null or drag:
		return false
	_clear_visitor_speech()
	var info := _island_info_for_toy(toy_id)
	if info.is_empty():
		_hide_visitor()
		return false
	_ensure_visitor_spot()
	var buddy_id := str(info.buddy)
	# 当访友伙伴与顶栏 (158,85) 角色相同时，优先停靠右侧安全角避开上下重影。
	var same_as_top := not _top_bar_buddy().is_empty() and buddy_id==_top_bar_buddy()
	var foot := VISITOR_RIGHT if same_as_top else (VISITOR_LEFT if toy_pos.x>640.0 else VISITOR_RIGHT)
	var was_visible := _visitor_spot.visible
	var prev_dir:float = _visitor_spot._direction
	_visitor_buddy = buddy_id
	_visitor_island = str(info.island)
	_visitor_toy = toy_id
	_visitor_foot = foot
	_visitor_target = toy_pos
	_visitor_hidden_for_drag = false
	_visitor_motion = hub.motion
	_visitor_spot.cue.configure(false,_visitor_buddy,_visitor_foot,VISITOR_HEIGHT,"village",plan.subject,_host_stars())
	var cast_changed := _visitor_spot.set_cast(_visitor_buddy,_visitor_foot,VISITOR_HEIGHT)
	_visitor_spot.face(_visitor_target.x)
	var static_unchanged:bool = not hub.motion and was_visible and not cast_changed and is_equal_approx(prev_dir,_visitor_spot._direction)
	if static_unchanged:
		# 减动模式下同一伙伴原位复响：仅亮静态星光，不触发三维视口重绘。
		_visitor_glint_left = VISITOR_STILL_GLINT
		_visitor_dormant = true
		_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_greet_visitor(action,_visitor_target)
	layer.queue_redraw()
	return true

func _greet_visitor(action:String,target:Vector2) -> void:
	if not is_instance_valid(_visitor_spot) or not _visitor_spot.visible:
		return
	_visitor_target = target
	_visitor_spot.face(target.x)
	_visitor_glint_left = VISITOR_STILL_GLINT
	_visitor_sleep_wait = 0.0
	if hub.motion:
		_visitor_action = action if Cast.DURATIONS.has(action) else "nod"
		_visitor_elapsed = 0.0
		_visitor_active_left = maxf(0.65,float(Cast.DURATIONS.get(_visitor_action,0.9)))
		_visitor_dormant = false
		_step_visitor_pose(0.0,true)
	else:
		_visitor_action = "idle"
		_visitor_elapsed = 0.0
		_visitor_active_left = 0.0
		_visitor_dormant = true
		_step_visitor_pose(0.0,true)
	layer.queue_redraw()

func _tap_visitor() -> void:
	if not picked.is_empty() or not has_visitor():
		return
	var card:Dictionary = plan.cards.get(_visitor_toy,{})
	var island_title := str(card.get("island",_visitor_island))
	var toy_title := str(card.get("name",""))
	var lines:Array[String] = []
	if not island_title.is_empty():
		lines.append(island_title)
	if not toy_title.is_empty() and toy_title!=island_title:
		lines.append(toy_title)
	_clear_visitor_speech()
	var voice_ok:bool = not lines.is_empty() and (not hub.has_method("voice_enabled") or bool(hub.voice_enabled()))
	if lines.size()>1:
		hub.sequence(lines)
	elif lines.size()==1:
		hub.say(lines[0])
	if voice_ok and (not hub.has_method("speaking") or bool(hub.speaking())):
		_visitor_voice_lines = lines
		_visitor_speaking = true
	if hub.motion:
		_greet_visitor("jump",_visitor_target)
	else:
		# 减动模式下轻点访友伙伴仅刷新静态星光，不重绘三维视口。
		_visitor_glint_left = VISITOR_STILL_GLINT
		_visitor_dormant = true
		_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		layer.queue_redraw()
	hub.fx("pop")
	hub.spark(_visitor_foot-Vector2(0.0,52.0))

func _step_visitor_pose(dt:float,force:bool) -> void:
	if not is_instance_valid(_visitor_spot) or not _visitor_spot.visible:
		return
	var animate:bool = hub.motion and not _visitor_dormant
	var talking := false
	var energy := -1.0
	# 仅当访友自身拥有播音归属时才驱动唇形，绝不随顶栏或系统语音抢嘴。
	if animate and _visitor_speaking:
		if visitor_owns_voice():
			if hub!=null and hub.get("sound")!=null:
				talking = hub.sound.articulating()
				energy = hub.sound.speech_energy()
			else:
				talking = true
		else:
			_clear_visitor_speech()
	var before_pose:float = _visitor_spot._pose_time
	_visitor_spot.advance(_visitor_time,dt,talking,animate,_visitor_action,_visitor_elapsed,force,energy,false,_visitor_target)
	if force or _visitor_spot._pose_time<=before_pose:
		_visitor_frames += 1

func _tick_visitor(dt:float) -> void:
	if not is_instance_valid(_visitor_spot) or not _visitor_spot.visible:
		return
	if hub.motion!=_visitor_motion:
		_visitor_motion = hub.motion
		if not hub.motion:
			_clear_visitor_speech()
			_visitor_action = "idle"
			_visitor_elapsed = 0.0
			_visitor_active_left = 0.0
			_visitor_dormant = true
			_visitor_sleep_wait = 0.0
			_step_visitor_pose(0.0,true)
			layer.queue_redraw()
			return
	if _visitor_glint_left>0.0:
		_visitor_glint_left = maxf(0.0,_visitor_glint_left-dt)
		if hub.motion or _visitor_glint_left<=0.0:
			layer.queue_redraw()
	var own_speaking := visitor_owns_voice()
	if _visitor_speaking and not own_speaking:
		_clear_visitor_speech()
	if not hub.motion:
		_visitor_sleep_wait += dt
		if _visitor_sleep_wait>=VISITOR_IDLE_SLEEP:
			_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _visitor_active_left>0.0 or own_speaking:
		_visitor_time += dt
		_visitor_elapsed += dt
		_visitor_active_left = maxf(0.0,_visitor_active_left-dt)
		if _visitor_action!="idle" and _visitor_elapsed>=float(Cast.DURATIONS.get(_visitor_action,0.9)):
			_visitor_action = "idle"
			_visitor_elapsed = 0.0
		_visitor_dormant = false
		_visitor_sleep_wait = 0.0
		_step_visitor_pose(dt,false)
	elif not _visitor_dormant:
		_visitor_action = "idle"
		_visitor_elapsed = 0.0
		_visitor_dormant = true
		_visitor_sleep_wait = 0.0
		_step_visitor_pose(0.0,true)
		layer.queue_redraw()
	else:
		_visitor_sleep_wait += dt
		if _visitor_sleep_wait>=VISITOR_IDLE_SLEEP:
			_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _sleep_visitor() -> void:
	_clear_visitor_speech()
	if not is_instance_valid(_visitor_spot) or not _visitor_spot.visible:
		return
	var already_rested := _visitor_dormant and _visitor_action=="idle" and _visitor_active_left<=0.0
	_visitor_action = "idle"
	_visitor_elapsed = 0.0
	_visitor_active_left = 0.0
	_visitor_glint_left = 0.0
	_visitor_dormant = true
	_visitor_sleep_wait = VISITOR_IDLE_SLEEP
	if not already_rested:
		_step_visitor_pose(0.0,true)
	_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	layer.queue_redraw()

func _hide_visitor() -> void:
	_clear_visitor_speech()
	_visitor_buddy = ""
	_visitor_island = ""
	_visitor_toy = ""
	_visitor_action = "idle"
	_visitor_elapsed = 0.0
	_visitor_active_left = 0.0
	_visitor_glint_left = 0.0
	_visitor_dormant = true
	_visitor_sleep_wait = VISITOR_IDLE_SLEEP
	_visitor_hidden_for_drag = false
	if is_instance_valid(_visitor_spot):
		_visitor_spot.set_cast("heart",_visitor_foot,0.0)
	if is_instance_valid(layer):
		layer.queue_redraw()

func _yield_visitor_for_drag() -> void:
	_clear_visitor_speech()
	if is_instance_valid(_visitor_spot) and _visitor_spot.visible:
		_visitor_hidden_for_drag = true
		_visitor_spot.visible = false
		_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		layer.queue_redraw()

func _restore_visitor_after_cancel() -> void:
	if not _visitor_hidden_for_drag:
		return
	_visitor_hidden_for_drag = false
	var still_valid := false
	if not picked.is_empty() and picked==_visitor_toy and plan.available(picked):
		still_valid = true
	elif plan.has_toy(chosen) and plan.placed(chosen).get("id","")==_visitor_toy:
		still_valid = true
	if program!=null or not still_valid or _visitor_buddy.is_empty() or not is_instance_valid(_visitor_spot):
		_hide_visitor()
		return
	_visitor_spot.visible = true
	_visitor_action = "idle"
	_visitor_elapsed = 0.0
	_visitor_active_left = 0.0
	_visitor_dormant = true
	_visitor_sleep_wait = 0.0
	_step_visitor_pose(0.0,true)
	layer.queue_redraw()

func _dispose_visitor() -> void:
	_hide_visitor()
	if is_instance_valid(_visitor_spot):
		_visitor_spot._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_visitor_spot.free()
	_visitor_spot = null
	_visitor_shadow = null

func _draw() -> void:
	if not _loaded or program!=null:
		return
	plate(Rect2(13,545,1254,153),Color("#FFF0CE"),41.0,7.0,Color("#FFFDF3"),5.0)
	for i in plan.PAGE_SIZE:
		var card := plan.shelf(i)
		var p := Board.shelf_pos(i)
		var selected:bool = card.get("id","-")==picked
		var panel := Rect2(p.x-85,555,170,133)
		if card.is_empty():
			plate(panel,Color("#F6E6C8"),26,0,Color("#FAEFDB"),2)
			continue
		var fill := Color("#FFFDF0") if card.lock==0 else Color("#DAE6EA")
		plate(panel,fill if not selected else Color("#FFF0AB"),26,3,accent if selected else Color.WHITE,5 if selected else 2)
