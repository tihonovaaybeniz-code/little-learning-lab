extends Node
## 入口只负责调度与触摸，学习记录独立于三维演出、视频和语音。
const Lesson=preload("res://src/lesson.gd")
const Stage=preload("res://src/stage.gd")
const Views=preload("res://src/views.gd")
const Sound=preload("res://src/sound.gd")
const Pen=preload("res://src/pen.gd")
const Reader=preload("res://src/reader.gd")
const Layout=preload("res://src/layout.gd")
const Voyage=preload("res://src/voyage.gd")
const Wardrobe=preload("res://src/wardrobe.gd")
var trip=Voyage.new()
var layout=Layout.new()
const L=Lesson
var state=Lesson.new()
var stage=Stage.new()
var hud=Views.new()
var audio=Sound.new()
var pen=Pen.new()
var reader=Reader.new()
var film:=VideoStreamPlayer.new()
var mode:="home"
var confirming_exit:=false
var previous:="home"
var movie_name:=""
var movie_return:=""
var controls:Dictionary={}
var input_id:=-100
var pressed:=""
var selected:=-1
var dragging:=false
var pointer:=Vector2.ZERO
var origin:=Vector2.ZERO
var bolt:=0.0
var floats:=[.0,.0,.0]
var clock:=0.0
var elapsed:=0.0
var idle:=0.0
var shake:=0.0
var cheer:=0.0
var fade:=0.0
var demo:=-1.0
var wrong:=-1
var example:=false
var frame_time:=0.0
var focus_x:=640.0
var paused:=false
var reveal:=false
var gather:=.0
var seal_from:=Vector2.ZERO
var seal_age:=0.0
var input_blocked:=false
var page:=-1
var note:=""
var note_age:=.0
var hint_spoken:=false
var prompt_key:=""
var heard:=false
var pending:=""
var wait_left:=.0
var ready_to_play:=false
var audit:=false
var backgrounded:=false
var app_paused:=false
var frame_stamp:=0
var reward_announced:=false
var walking_to_box:=false
var clip_started:=false
var last_event:=""
var rendered_scene:=""
var replaying_movie:=false
var last_back_frame:=-1
var last_back_msec:=-1000
var last_back_dup:=false
var last_window_size:=Vector2.ZERO
var last_safe_pixels:=Rect2()
var inset_timer:=0.0
var ready_msec:=0
var first_frame_queued:=false

func _ready() -> void:
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	audit=OS.has_feature("editor") and "--audit" in OS.get_cmdline_user_args()
	if audit:
		state.save_path="user://audit-book.json"
		audio.muted_test=true
	state.load_book()
	trip.setup(self)
	add_child(stage)
	stage.setup(self)
	audio.prefs=state
	add_child(audio)
	get_tree().on_request_permissions_result.connect(permission_changed)
	var cinema:=CanvasLayer.new()
	cinema.layer=2
	add_child(cinema)
	cinema.add_child(film)
	film.expand=true
	film.size=Vector2(1280,720)
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.visible=false
	film.volume_db=-80
	film.finished.connect(_film_ended)
	var front:=CanvasLayer.new()
	front.layer=4
	add_child(front)
	front.add_child(hud)
	hud.setup(self)
	ready_to_play=true
	get_viewport().size_changed.connect(on_screen_changed)
	on_screen_changed()
	go("home")
	ready_msec=Time.get_ticks_msec()
	print("WishPost READY ",ProjectSettings.get_setting("application/config/version"))
	if audit:
		var checks=load("res://qa/stories.gd" if "--stories" in OS.get_cmdline_user_args() else "res://qa/voyage.gd" if "--trip" in OS.get_cmdline_user_args() else "res://qa/routes.gd").new()
		add_child(checks)
		checks.call_deferred("run",self)

func on_screen_changed() -> void:
	if not ready_to_play:return
	var logical:Vector2=get_viewport().get_visible_rect().size
	var pixels:=Vector2(get_window().size)
	if logical.x<1 or logical.y<1 or pixels.x<1 or pixels.y<1:return
	var visible:=Rect2(Vector2.ZERO,pixels)
	if OS.has_feature("android"):
		# 安卓返回屏幕像素。分屏窗口只处理与当前应用相交的部分。
		var display:=Rect2(DisplayServer.get_display_safe_area())
		display.position-=Vector2(DisplayServer.window_get_position())
		if display.has_area():visible=visible.intersection(display)
	if layout.view==logical and last_window_size==pixels and last_safe_pixels==visible:return
	last_window_size=pixels
	last_safe_pixels=visible
	configure_frame(logical,pixels,visible)

func configure_frame(logical:Vector2,pixels:Vector2,visible:Rect2) -> void:
	cancel_input()
	layout.fit(logical,pixels,visible)
	hud.position=layout.origin
	film.position=layout.origin+layout.cover.position
	film.size=layout.cover.size
	stage.resize_world()
	if OS.has_feature("android"):
		# 2.5K 下保留原生分辨率的文字和模型，避免在高像素数上额外申请多重采样缓存。
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED if pixels.x*pixels.y>=3000000 else Viewport.MSAA_2X
		print("WishPost DISPLAY px=",pixels," world=",logical," origin=",layout.origin," safe=",layout.safe," msaa=",get_viewport().msaa_3d)
	refresh()

func _notification(what:int) -> void:
	if not ready_to_play:return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:system_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if not confirming_exit:ask_exit()
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if what==NOTIFICATION_APPLICATION_PAUSED:app_paused=true
			cancel_input()
			if reader.busy():reader.cancel()
			refresh()
			state.save()
			if mode=="voyage":trip.save()
			backgrounded=true
			audio.freeze(true)
			if film.is_playing():film.paused=true
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			if what==NOTIFICATION_APPLICATION_RESUMED:app_paused=false
			if not app_paused:recover_focus()

func recover_focus() -> void:
	backgrounded=false
	frame_stamp=0
	reader.check_access()
	refresh()
	if OS.has_feature("android"):call_deferred("on_screen_changed")
	audio.freeze(paused)
	if film.is_playing():film.paused=paused

func say(keys:Array) -> void:
	heard=false
	prompt_key=keys[-1] if not keys.is_empty() else ""
	audio.say(keys)

func speak_one(key:String) -> void:
	say([key])

func flash(text:String,secs:=1.8) -> void:
	note=text
	note_age=secs

func cancel_input() -> void:
	Input.use_accumulated_input=true
	input_blocked=false
	input_id=-100
	pressed=""
	pointer=Vector2.ZERO
	dragging=false
	selected=-1
	pen.pause()
	trip.pen.pause()
	if trip.page=="story":trip.story_stage.cancel_input()
	bolt=0

func reset_moment() -> void:
	cancel_input()
	pen.clear()
	reader.cancel()
	elapsed=0
	idle=0
	shake=0
	cheer=0
	hint_spoken=false
	wrong=-1
	pending=""
	note_age=0
	example=false
	reveal=false
	gather=0
	seal_age=0
	reward_announced=false
	walking_to_box=false
	demo=-1
	heard=false
	prompt_key=""
	focus_x=640
	audio.silence()

func go(where:String) -> void:
	if mode=="voyage" and where!="voyage":
		if trip.page=="story":trip.story_stage.leave()
		trip.save()
	if mode=="movie":
		film.stop()
		film.visible=false
		film.stream=null
		movie_name=""
	mode=where
	confirming_exit=false
	paused=false
	audio.freeze(false)
	reset_moment()
	fade=.92
	rendered_scene=""
	match where:
		"home":speak_one("home_again" if state.intro_seen or trip.count_all()>0 else "home")
		"map":
			if not state.intro_seen:
				movie("intro","map")
				return
			if state.marks==0 and state.slots.is_empty():say(["welcome","route"])
			else:speak_one("route" if state.marks!=31 else "complete")
		"album":
			page=-1
			speak_one("book")
		"final":speak_one("complete")
		"lesson":introduce()
	refresh()

func movie(id:String,after:String,repeat:=false) -> void:
	reset_moment()
	movie_name=id
	movie_return=after
	replaying_movie=repeat
	mode="movie"
	rendered_scene=""
	clip_started=false
	# 低动态模式和无法解码的设备使用同一首帧和独立旁白。
	if state.motion and not audit and ResourceLoader.exists("res://video/"+id+".ogv"):
		film.stream=load("res://video/"+id+".ogv")
		if film.stream:
			film.visible=true
			film.play()
			clip_started=film.is_playing()
			if not clip_started:film.visible=false
	speak_one("flower_hello" if id=="intro" else "thanks")
	refresh()

func _film_ended() -> void:
	if mode=="movie":clip_started=false

func end_film() -> void:
	if mode!="movie":return
	if movie_name=="intro" and not replaying_movie:
		state.intro_seen=true
		state.save()
	go(movie_return)

func open_stop(i:int,restart:=false) -> void:
	if not state.allowed(i):
		speak_one("locked")
		flash("先完成前一站吧")
		return
	var resume:bool=state.slots.has(str(i)) and state.slots[str(i)].phase!="prize" and not restart
	state.enter(i,restart)
	for k in 3:floats[k]=1.0 if (state.found & (1<<k))!=0 else 0.0
	go("lesson")
	if resume:flash("继续上一次的心愿")
	if OS.is_debug_build():print("WishPost STOP ",i," ",state.phase)

func introduce() -> void:
	var n:=str(state.level)
	match state.phase:
		"play":
			if state.level==4:
				say(["final","gift0"] if state.round_no==0 and state.gift_bits==0 else ["gift"+str(state.round_no)])
			elif state.level==0:say(["win0","task0"])
			else:speak_one("task"+n)
		"read":
			say(["read"+n,"press"])
			prompt_key="read"+n
		"choose":
			var ask:="gift3" if state.level==4 else ("seal" if state.round_no==0 else "mail")+n
			speak_one(ask)
		"trace":speak_one(stroke_cue())
		"say":invite_reading()
		"prize":
			walking_to_box=state.level==2 and state.motion
			if walking_to_box:speak_one("post")
			else:reward_voice()
	refresh()

func invite_reading(written:=false) -> void:
	if mode=="voyage" and trip.page=="say":
		trip.invite()
		return
	reader.warm()
	var keys:Array=["say"+str(state.level)] if reader.family_mode() else ["mic_tap","mic_before","say"+str(state.level)]
	if written:keys.push_front("written")
	say(keys)

func permission_changed(permission:String,granted:bool) -> void:
	if reader.status!="request":return
	reader.permission_result(permission,granted)
	if granted and reader.status=="ready":invite_reading()
	refresh()

# 仅处理当前关卡、前台的一次收音结果。实际发音和目标一致，才给这一站盖戳。
func check_reading(dt:float) -> void:
	if example and audio.current=="" and idle>3.6:example=false
	var previous_status:String=reader.status
	var index:int=reader.poll(dt)
	if index>=0:
		if state.confirm_reading(index):
			reset_moment()
			cheer=1
			audio.fx("pop")
			introduce()
			return
		reader.transition("retry")
	if previous_status==reader.status:return
	if reader.status in ["retry","quiet"]:
		say(["mic_retry","say"+str(state.level)])
	elif reader.status=="ready" and previous_status in ["request","settings","denied"]:
		invite_reading()
	refresh()

func stroke_cue() -> String:
	if state.writing==0:return "trace"+str(state.level)
	if state.level==3 and state.writing==1:return "corner"
	if state.level==2 and state.writing==1:return "middle"
	if state.writing==L.PATHS[state.level].size()-1:return "bottom"
	return "trace0"

func reward_voice() -> void:
	reward_announced=true
	if state.level==1:say(["wish","end1"])
	elif state.level==4:speak_one("complete")
	else:speak_one("end"+str(state.level))

func crossing() -> bool:
	return mode=="lesson" and state.phase=="prize" and walking_to_box and state.motion and elapsed<4.5

func celebrating() -> bool:
	if mode=="voyage":return trip.page in ["award","prize"] or (trip.page=="story" and trip.story_stage.is_complete())
	return mode=="final" or (mode=="lesson" and state.phase=="prize" and not crossing())

func scene_key() -> String:
	var key:="%s|%s|%d|%s|%d|%d|%d|%s"%[mode,movie_name,state.level,state.phase,state.round_no,state.found,state.gift_bits,str(reveal)]
	if mode=="voyage":key+="|"+trip.status()
	return key

# 进入暂停时清掉切场过渡白幕；若 3D 舞台尚未切到当前状态，则零步进同步一帧。
func settle_pause_view() -> bool:
	if not ready_to_play or backgrounded or app_paused:return false
	var changed:=false
	if fade>0.0:
		fade=0.0
		changed=true
	var stage_id:String=mode+str(state.level)+state.phase+str(state.round_no)+movie_name
	var key:=scene_key()
	if stage.current_scene!=stage_id or rendered_scene!=key:
		var prev_dt:=frame_time
		frame_time=0.0
		stage.render()
		frame_time=prev_dt
		rendered_scene=key
		changed=true
	return changed

func refresh() -> void:
	var audio_phase:String=state.phase
	if mode=="voyage":
		audio_phase="story_finale" if (trip.page=="story" and trip.story_stage.is_complete()) else trip.page
	audio.scene(mode,audio_phase)
	build_controls()
	if paused:settle_pause_view()
	hud.queue_redraw()

func control(id:String,x:float,y:float,w:float,h:float,label_:="",symbol:="",accent:=false,color:=Color("#ef634e")) -> void:
	var p:Vector2=layout.adapt(Vector2(x,y))
	var size:=Vector2(w,h)
	if y<70 and label_=="":size=Vector2(84,84)
	if y>600 and id!="skip":size.y=maxf(size.y,83)
	controls[id]=[Rect2(p-size*.5,size),label_,symbol,accent,color]

func round_button(id:String,x:float,icon:String) -> void:
	control(id,x,55,72,72,"",icon)

func speaking() -> bool:
	return (mode=="lesson" and state.phase=="say") or (mode=="voyage" and trip.page=="say")

func build_controls() -> void:
	controls.clear()
	if confirming_exit:
		control("exit_yes",502,425,222,84,"退出游戏","close")
		control("exit_no",778,425,222,84,"继续玩","play",true)
		return
	if paused:
		for i in 4:control("pref"+str(i),766,205+74*i,128,57)
		if mode=="home":
			control("exit_ask",491,515,210,74,"退出游戏","close")
		else:
			control("return",491,515,210,74,"回地图" if mode=="lesson" else "回首页","map" if mode=="lesson" else "home")
		control("continue",773,515,211,74,"继续","play",true)
		return
	if speaking() and reader.dialog():
		if reader.status!="request":
			control("mic_later",485,490,218,78,"先等等","back")
			if reader.status=="family":
				control("parent_read",795,490,274,78,"读对了","yes",true)
			else:
				control("mic_allow",795,490,274,78,"去设置" if reader.status=="denied" else "家长允许","mic",true)
		return
	if mode=="movie":
		control("skip",minf(1180,layout.right_edge-84),643,139,64,"跳过","skip")
		return
	if mode!="home":round_button("back",63,"back")
	round_button("settings",1213,"gear" if mode=="home" else "pause")
	match mode:
		"voyage":trip.touch.controls(self,trip)
		"home":
			control("voyage", 536, 422, 416, 124, "识字远行", "map", true, Color("#f56851"))
			control("album", 1135, 53, 73, 73, "", "album")
		"map":
			round_button("album", 1127, "album")
			if state.marks == 31:
				control("finale", 196, 55, 171, 67, "看回信", "mail")
			# 手机底栏上移时将邮局地图底栏拉齐到安全净空带（距底 >= 106），平板保持原 y=656。
			var map_y: float = 646.0 if layout.foot_shift < 0.0 else 656.0
			if trip.has_story(0):
				control("story_zero", 580, map_y, 224, 83, "玩邮局故事", "toy", false, Color("#079e93"))
			control("voyage", 870, map_y, 230, 83, "识字远行", "map", state.marks == 31, Color("#f56851"))
		"lesson":
			if state.phase=="say" and reader.busy():
				control("mic_cancel",640,641,292,92,"停止跟读","close",true,Color("#e75761"))
				return
			round_button("listen",1126,"speaker")
			if state.phase!="prize":round_button("again",151,"repeat")
			if reveal or pending!="":return
			match state.phase:
				"play":
					if state.level==4:control("check",1097,637,102,80,"","yes",true,Color("#0daf94"))
				"trace":
					# 手机底栏上移时与远行描红统一基线（642），避免底栏按钮上撞原邮局描红画板。
					var trace_y:float=642.0 if layout.foot_shift<0.0 else 635.0
					control("demo",398,trace_y,208,71,"看示范","play")
					control("skip_trace",946,trace_y,200,71,"去跟读","next")
				"say":
					control("example",320,641,214,78,"听例句","quote")
					control("mic",640,641,307,95,"家长陪读" if reader.family_mode() else ("再试一次" if reader.status in ["retry","quiet","unavailable"] else "我来读"),"mic",true,Color("#e94f78"))
					control("pronounce",960,641,214,78,"听读音","speaker")
				"prize":
					if not crossing():
						control("again",444,625,229,80,"再玩一次","repeat")
						control("advance",811,625,248,80,"下一站" if state.level<4 else "收回信","next",true)
		"final":
			control("album", 292, 650, 212, 83, "看邮票", "album")
			control("voyage", 640, 646, 344, 94, "继续去远行", "map", true, Color("#f56851"))
			control("return", 988, 650, 212, 83, "回邮局", "map")

func action(id:String) -> void:
	if confirming_exit:
		if id=="exit_yes":quit_cleanly()
		elif id=="exit_no":cancel_exit()
		return
	if id not in ["mic","mic_cancel","mic_allow"] and not reader.busy():audio.fx()
	if mode=="voyage" and id.begins_with("trip_"):
		trip.touch.action(self,trip,id)
		return
	match id:
		"voyage","start":trip.begin()
		"story_zero":trip.open_story(0,{"mode":"group","group":0})
		"back":back()
		"exit_ask":ask_exit()
		"intro":movie("intro","home",true)
		"settings","continue":
			paused=not paused
			if reader.busy():reader.cancel()
			cancel_input()
			audio.freeze(paused)
			refresh()
		"return":
			go("map" if mode in ["lesson","final"] else "home")
		"album":
			trip.focus=-1
			trip.book_from="home"
			trip.show("book")
		"skip":end_film()
		"again":open_stop(state.level,true)
		"listen":
			if not state.voice:
				flash("语音引导已关闭，可在暂停里开启")
			elif state.phase=="say":
				example=false
				invite_reading()
			elif prompt_key!="":audio.say([prompt_key])
		"check":check_gift()
		"demo":
			demo=0
			state.assisted=true
			audio.say(["show"])
		"skip_trace":
			state.phase="say"
			state.assisted=true
			state.checkpoint()
			reset_moment()
			introduce()
		"example","pronounce":
			if state.phase!="say" or reader.busy():return
			example=id=="example"
			if not state.voice:flash("语音引导已关闭，可在暂停里开启")
			speak_one(("example" if example else "say")+str(state.level))
		"mic":
			if not speaking() or paused:return
			example=false
			audio.prepare_mic()
			reader.tap(audio.quiet_for)
			refresh()
		"mic_cancel","mic_later":
			reader.cancel()
			refresh()
		"parent_read":
			if not speaking() or paused or backgrounded or reader.status!="family" or not reader.family_mode():return
			reader.cancel()
			if mode=="voyage":
				trip.parent_read()
			elif state.level<4 and state.phase=="say":
				state.tried_speaking=true
				state.finish()
				reset_moment()
				cheer=1
				audio.fx("pop")
				introduce()
		"mic_allow":
			reader.ask()
			refresh()
		"advance":
			if state.level<4:open_stop(state.level+1)
			else:movie("ending","final")
		"finale":movie("ending","final",true)
		_:
			if id.begins_with("pref"):
				match id:
					"pref0":state.voice=not state.voice
					"pref1":state.music=not state.music
					"pref2":state.sound=not state.sound
					"pref3":
						state.motion=not state.motion
						if not state.motion:walking_to_box=false
				state.save()
				audio.apply_settings()
				if id=="pref0" and state.voice and prompt_key!="":audio.say([prompt_key])
				refresh()

func system_back() -> void:
	dispatch_back(Engine.get_process_frames(),Time.get_ticks_msec(),OS.has_feature("android"))

func dispatch_back(frame:int,stamp:int,android:bool) -> void:
	# 平板上一次物理返回常连发两次通知，多数同帧、偶发落到紧邻下一帧。
	# 同帧一律合并并记录已见重复，永不多退；未见同帧重复时安卓保留相邻帧去重，
	# 已合并同帧重复且相隔满 165 毫秒的相邻帧视为新返回放行。
	# 任何重复通知均不刷新帧号与 165 毫秒基准，桌面与画面按钮保持独立。
	if frame==last_back_frame:
		last_back_dup=true
		return
	if android and last_back_frame>=0 and frame==last_back_frame+1 and not last_back_dup:return
	if android and stamp-last_back_msec<165:return
	last_back_frame=frame
	last_back_msec=stamp
	last_back_dup=false
	back()

func ask_exit() -> void:
	# 确认层独占输入。打开前取消原手势，防止抬手落在退出键上。
	cancel_input()
	if reader.busy():reader.cancel()
	confirming_exit=true
	paused=true
	audio.freeze(true)
	if film.is_playing():film.paused=true
	refresh()

func cancel_exit() -> void:
	cancel_input()
	confirming_exit=false
	paused=false
	audio.freeze(false)
	if film.is_playing():film.paused=false
	refresh()

func back() -> void:
	if confirming_exit:
		cancel_exit()
		return
	if reader.dialog():
		reader.cancel()
		refresh()
		return
	if paused:
		action("continue")
		return
	match mode:
		"home":
			ask_exit()
		"album":go(previous)
		"map":go("home")
		"voyage":trip.back()
		"movie":end_film()
		_:go("map")

func choice_box(i:int) -> Rect2:
	var w:=212 if state.order.size()==2 else 195
	var spacing:=304 if state.order.size()==2 else 223
	var x:float=640.0+spacing*(i-(state.order.size()-1)*.5)
	return Rect2(x-w*.5,267,w,224)

func album_box(i:int) -> Rect2:
	return Rect2(282+i*232,191,200,257)

func hit_control(p:Vector2) -> String:
	for k in controls:
		if paused and k.begins_with("pref") and Rect2(397,177+74*int(k[-1]),460,57).has_point(p):return k
		if controls[k][0].grow(5).has_point(p):return k
	return ""

func _input(e:InputEvent) -> void:
	if not ready_to_play or app_paused:return
	if backgrounded:
		# 某些系统浮窗收起后只送来触摸事件。限前台按下时恢复，绝不自动重启收音。
		if not (e is InputEventScreenTouch and e.pressed and not e.canceled):return
		recover_focus()
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:system_back()
	elif e is InputEventScreenTouch:
		if e.canceled:
			if input_id==e.index:cancel_input()
		elif e.pressed:press(e.index,layout.region(e.position))
		else:release(e.index,layout.region(e.position))
	elif e is InputEventScreenDrag:drag(e.index,layout.region(e.position))
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:press(-1,layout.region(e.position))
		else:release(-1,layout.region(e.position))
	elif e is InputEventMouseMotion and input_id==-1:drag(-1,layout.region(e.position))

func press(index:int,p:Vector2) -> void:
	if index>=0 and not layout.safe.has_point(p):return
	if input_id!=-100:
		# 握住平板边缘或手掌停在空白处时，允许另一个手指操作。
		# 不抢走正在描写、拖拽、按住按钮或滑动翻页的手指。
		if index<0 or input_id<0 or index==input_id or input_blocked:return
		if not pressed.is_empty() or selected>=0 or dragging or pen.active or trip.pen.active:return
		if mode=="voyage" and trip.page=="story" and trip.story_stage.is_gesture_active():return
		if pointer.distance_to(origin)>22:return
		var rim:bool=not layout.safe.grow(-76).has_point(origin)
		if not rim and hit_control(p).is_empty() and mode!="voyage":return
		if mode=="voyage" and trip.page=="play" and trip.card().toy==2 and not rim:return
		if mode=="voyage" and trip.page=="story" and trip.story_stage.is_sweeping() and not rim:return
		cancel_input()
	input_id=index
	input_blocked=false
	origin=p
	pointer=p
	idle=0
	focus_x=p.x
	pressed=hit_control(p)
	if pressed=="" and not paused and mode=="voyage":
		trip.touch.press(self,trip,p)
		return
	if not pressed.is_empty() or paused or mode!="lesson":return
	if reveal or pending!="":
		input_blocked=true
		return
	if state.phase=="trace":
		demo=-1
		# 描红时保留每个方向变化，避免快速横折和低帧率时丢失拐角。
		Input.use_accumulated_input=false
		pen.start(p,state.stroke(state.writing))
	if mailing():
		selected=-1
		for i in state.order.size():
			if choice_box(i).has_point(p):selected=i
	if state.phase!="play":return
	match state.level:
		0:dragging=Rect2(456,287,497,127).has_point(p)
		1:
			for i in 2:
				if has_clip(i,p,false):
					selected=i
					dragging=false
					return
		2:sweep(p,p)
		4:
			selected=gift_index(p)
			dragging=false

func has_clip(i:int,p:Vector2,slot:bool) -> bool:
	if state.found & (1<<i):return false
	var o:Vector2=L.SLOTS[i] if slot else L.CLIPS[i]
	return absf(p.x-o.x)<127+i*44 and absf(p.y-o.y)<69

func gift_index(p:Vector2) -> int:
	var k:=0
	for i in 4:
		var taken:bool=(state.gift_bits & (1<<i))!=0
		var loc:=Vector2(467+120*k,471) if taken else Vector2(391+i*170,277)
		if p.distance_to(loc)<(60 if taken else 77):return i
		if taken:k+=1
	return -1

func drag(index:int,p:Vector2) -> void:
	if mode=="voyage":
		if input_id==index and not paused and not input_blocked and not controls.has(pressed):
			trip.touch.drag(self,trip,p)
		return
	if input_id!=index or input_blocked or paused or mode!="lesson" or pressed!="" or reveal or pending!="":return
	var start:=pointer
	pointer=p
	idle=0
	focus_x=p.x
	if state.phase=="trace":pen.add(p)
	elif mailing() and selected>=0:dragging=p.distance_to(origin)>19
	elif state.phase=="play":
		match state.level:
			0:
				if dragging:bolt=clampf((p.x-origin.x)/249.0,0,1)
			1,4:
				if selected>=0 and p.distance_to(origin)>17:dragging=true
			2:sweep(start,p)

func release(index:int,p:Vector2) -> void:
	if input_id!=index:return
	Input.use_accumulated_input=true
	var down:=pressed
	input_id=-100
	pressed=""
	if mode=="voyage" and not paused and not input_blocked and not controls.has(down):
		trip.touch.release(self,trip,p,down)
		return
	if down!="":
		if down==hit_control(p):action(down)
		return
	if paused or input_blocked or pending!="" or reveal:return
	if mode=="map":
		for i in 5:
			var d:Vector2=p-layout.site(i)
			if absf(d.x)<109 and d.y>=-108 and d.y<=164 and p.distance_to(origin)<65:
				audio.fx()
				open_stop(i)
				return
	elif mode=="home":
		if p.distance_to(Vector2(196,465))<140:
			var partner:=Wardrobe.partner(trip.recommend()>>2)
			flash(Wardrobe.NAMES[partner])
			if partner=="heart":speak_one("hello")
			else:audio.fx("pop")
		elif Rect2(808,141,300,539).has_point(p):
			flash(Wardrobe.LOOK_NAMES[Wardrobe.look(trip)])
			speak_one("home")
	elif mode=="album":
		for i in 4:
			if album_box(i).has_point(p):
				if state.earned(i):
					page=i
					audio.fx()
					speak_one("word"+str(i))
				else:speak_one("locked")
	elif mode=="lesson":
		match state.phase:
			"play":play_release(p)
			"read":
				if Rect2(394,101,493,478).has_point(p) and elapsed>.36:
					audio.fx("snap")
					state.practice()
					reset_moment()
					introduce()
			"choose":
				var held:=selected
				selected=-1
				if mailing() and held>=0 and L.LETTER_BOX.grow(22).has_point(p):
					answer(held,p)
				else:
					for i in state.order.size():
						if choice_box(i).has_point(p) and choice_box(i).grow(20).has_point(origin):
							answer(i,choice_box(i).get_center())
							break
			"trace":
				if pen.finish(p):
					audio.fx("snap")
					state.trace_done()
					reset_moment()
					if state.phase=="say":invite_reading(true)
					else:speak_one(stroke_cue())
					refresh()
				elif Rect2(349,93,652,485).has_point(origin):
					if pen.has_ink():
						flash("再向下画一点" if pen.piece>0 else "从小星星接着画",1.3)
					elif audio.current!="retry":
						audio.say(["retry"])
						flash("从亮点起笔，慢慢画")
					if pen.guided():state.assisted=true
			"say":
				# 点中大字随时听范读。麦克风工作时禁用外放，防止自己的声音被识别为答案。
				if not reader.busy() and not reader.dialog() and Rect2(444,112,392,354).has_point(p) and p.distance_to(origin)<55:
					action("pronounce")
	dragging=false

func play_release(p:Vector2) -> void:
	match state.level:
		0:
			if dragging and (bolt>.55 or p.distance_to(origin)<31 or p.x-origin.x>139):hit(0)
			elif dragging:audio.say(["hint0"])
			bolt=0.0
		1:
			for i in 2:
				if has_clip(i,p,true):
					if selected==i:
						selected=-1
						hit(i)
					elif selected>=0:
						audio.say(["badslot"])
						flash("试试另一个位置")
					else:audio.say(["hint1"])
					return
			if selected>=0:
				if dragging:selected=-1
				else:audio.say(["pickslot"])
		2:sweep(pointer,p)
		3:
			if Rect2(L.MOUTH-Vector2(64,24),Vector2(128,74)).has_point(p):hit(0)
			elif Rect2(476,250,348,102).has_point(p):
				audio.say(["nose" if absf(p.x-L.MOUTH.x)<36 else "eye"])
			else:audio.say(["hint3"])
		4:
			var i:=selected
			selected=-1
			if i<0:return
			var put:=Rect2(346,391,600,178).has_point(p)
			var was:bool=(state.gift_bits & (1<<i))!=0
			if put!=was or (p.distance_to(origin)<36 and gift_index(p)==i):
				state.gift_toggle(i)
				audio.fx("pop" if not was else "soft")
				var amount:int=state.count(state.gift_bits)
				if amount>0:audio.enqueue("num"+str(amount-1))

func sweep(a:Vector2,b:Vector2) -> void:
	# 同一帧横跨多块木板时逐段命中，位掩码让回扫和多次点击只计一次。
	for j in 3:
		if reveal:return
		var i:=j if b.y>=a.y else 2-j
		var at:Vector2=L.DECKS[i]+Vector2(0,12)
		var q:=b if a==b else Geometry2D.get_closest_point_to_segment(at,a,b)
		if absf(q.x-at.x)<L.WIDTHS[i]/2+16 and absf(q.y-at.y)<54:hit(i)

func hit(i:int) -> void:
	if not state.visit(i):return
	audio.fx("snap")
	cheer=.55
	if state.level==2:audio.enqueue("num"+str(state.count(state.found)-1))
	if state.phase=="read":
		reveal=true
		elapsed=0
		match state.level:
			0:audio.say(["open"])
			1:audio.say(["pinned"])
			2:audio.enqueue("bridge")
			3:audio.say(["mouth"])
		prompt_key=["open","pinned","bridge","mouth"][state.level]
	else:
		if state.level==1:audio.say(["pinone"])
	refresh()

func mailing() -> bool:
	return mode=="lesson" and state.level<4 and state.phase=="choose" and state.round_no==1 and pending==""

func answer(i:int,at:Vector2) -> void:
	var send:=mailing()
	var correct:bool=state.answer(state.order[i],heard and state.voice)
	if correct:
		audio.fx("pop")
		cheer=1.0
		if state.phase=="prize":
			reset_moment()
			introduce()
			return
		audio.say(["great" if state.phase=="choose" else "yes"])
		# 结果已存盘。演出保留刚答对的字，下一题出现时立即可点。
		pending="seal" if send else "ask"
		seal_from=at
		seal_age=0
		wait_left=.86 if state.motion else .32
		refresh()
	else:
		wrong=i
		shake=.52
		audio.fx("soft")
		audio.say(["wrong"+str(mini(3,state.level))] if state.errors<3 else ["choose_again","wrong"+str(mini(3,state.level))])
		if state.errors>=2:
			state.assisted=true
			state.checkpoint()
		flash("再看一看",1.0)

func check_gift() -> void:
	var diff:int=state.gift_check()
	if diff==0:
		reset_moment()
		cheer=.9
		introduce()
		audio.fx("snap")
	else:
		audio.say(["few" if diff<0 else "many"])
		flash("还差一点" if diff<0 else "拿出多放的礼物")

func idle_hint() -> void:
	if hint_spoken or idle<8.0 or audio.current!="" or pending!="" or reveal:return
	hint_spoken=true
	if mode!="lesson":return
	match state.phase:
		"play":audio.say(["gift_help" if state.level==4 else "hint"+str(state.level)])
		"read":audio.say(["press"])
		"trace":
			if not pen.active:
				demo=0
				audio.say(["move"])
		"choose":
			if mailing():audio.say(["deliver_hint","choose"+str(state.level)])
			elif prompt_key!="":audio.say([prompt_key])
		"prize":audio.say(["next"])

# 日志只输出关卡状态和计数。跟读录入的声音与识别文本不会出现在这里。
func log_transition() -> void:
	var key:="%s %s L%d %s found=%d round=%d pen=%d gifts=%d stamps=%d paused=%s"%[mode,movie_name,state.level,state.phase,state.found,state.round_no,state.writing,state.gift_bits,state.marks,str(paused)]
	if mode=="voyage":key+=trip.status()
	if key!=last_event:
		last_event=key
		print("WishPost STATE ",key)

func _process(dt:float) -> void:
	if not ready_to_play or backgrounded:return
	if OS.has_feature("android"):
		var now:=Time.get_ticks_msec()
		if frame_stamp>0 and now-frame_stamp>=250:
			print("WishPost FRAME ",trip.page if mode=="voyage" else mode," gap_ms=",now-frame_stamp)
		frame_stamp=now
	# 安卓改变开孔、手势区或翻转横屏时不一定通知窗口尺寸变化。
	# 仅低频读取几何数据。没有改变时不干扰描写、拖放和语音。
	if OS.has_feature("android"):
		inset_timer-=dt
		if inset_timer<=0:
			inset_timer=.35
			on_screen_changed()
	log_transition()
	frame_time=minf(dt,.1)
	if not paused:
		clock+=frame_time
		elapsed+=frame_time
		idle+=frame_time
		fade=maxf(.0,fade-frame_time*4)
		shake=maxf(.0,shake-frame_time)
		cheer=maxf(.0,cheer-frame_time)
		note_age=maxf(.0,note_age-frame_time)
		if demo>=0:
			demo+=frame_time
			if demo>1.98:demo=-1
		if audio.last_finished==prompt_key and prompt_key!="":heard=true
		if mode=="movie" and ((not clip_started and elapsed>.9 and audio.current=="") or elapsed>9.5):
			end_film()
		if mode=="lesson":
			if state.phase=="say":check_reading(dt)
			for i in 3:
				var target:=1.0 if (state.found & (1<<i))!=0 else .0
				floats[i]=move_toward(floats[i],target,frame_time*2.5) if state.motion else target
			if reveal and ((elapsed>1.05 and audio.current=="") or elapsed>8):
				gather=move_toward(gather,1.0,frame_time/(.99 if state.motion else .27))
			if reveal and gather>=1.0:
				reset_moment()
				stage.current_scene=""
				introduce()
			if pending!="":
				seal_age+=frame_time
				wait_left-=frame_time
				if wait_left<=0 and (audio.current=="" or wait_left< -1.5):
					reset_moment()
					introduce()
			if state.phase=="prize" and not crossing() and not reward_announced:
				reward_voice()
				refresh()
			idle_hint()
		if mode=="voyage":trip.tick(dt)
		stage.render()
		rendered_scene=scene_key()
		hud.queue_redraw()
		if not first_frame_queued and DisplayServer.get_name()!="headless":
			first_frame_queued=true
			RenderingServer.frame_post_draw.connect(_on_first_frame,CONNECT_ONE_SHOT)
	elif settle_pause_view():
		hud.queue_redraw()

# 首帧绘制完成后单次输出，供冷启动验证确认首屏已真正呈现。
func _on_first_frame() -> void:
	var now:=Time.get_ticks_msec()
	print("WishPost FIRST_FRAME ready_ms=",now-ready_msec," boot_ms=",now)

func quit_cleanly() -> void:
	if not ready_to_play:return
	ready_to_play=false
	state.save()
	trip.save()
	reader.close()
	film.stop()
	film.stream=null
	audio.stop_all()
	# 让最后一个混音缓冲释放流，快速退出时也不会残留解码资源。
	await get_tree().create_timer(.16).timeout
	get_tree().quit()
