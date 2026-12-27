extends Control
## 舞台仅依赖交互事件，将存档、解法、演员与画面分开，Web 与安卓使用同一个入口。
const UI=preload("res://src/ui.gd")
const Voyage=preload("res://src/voyage.gd")
const Talk=preload("res://src/speech.gd")
const Doll=preload("res://src/cast.gd")
const Dress=preload("res://src/dressing.gd")
const Atlas=preload("res://src/atlas.gd")
const Board=preload("res://src/board.gd")
const Field=preload("res://src/field.gd")
const DESIGN=Vector2(1440,810)
const NICK={"bird":"叮豆","rabbit":"朵朵","frog":"露跳跳","fox":"暖尾","mouse":"小栗","robot":"发条鸟","deer":"鹿米","sunda":"小满","lunna":"月芽"}
const AREAS=["花瓣车站","云上花车","蜜糖小屋","微风花园","裁缝铺","星灯书屋","月牙舞厅","云朵王国"]

var voyage=Voyage.new()
var sound=Talk.new()
var world:TextureRect
var canvas:Control
var page:Control
var overlay:Control
var interaction
var current_screen:=""
var mode:=""
var page_no:=0
var deck:=0
var remembered_view:=""
var epoch:=0
var pending:=false
var star_actor
var quiet:bool
var studio_from:=""
var location_gate:=false
var elapsed:=0.
var overlay_clock:=0.
var unlock_pressed:=false
var unlocking_bar:Panel
var saving_alert:Panel
var parent_mode:=false
var test_file="user://flowers_v1"
var start_silent=false
var hint_count=0
var trial_id:=0

func _ready() -> void:
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	var params: Dictionary={}
	if OS.has_feature("web"):
		var window=JavaScriptBridge.get_interface("window")
		if window!=null:
			var query=String(window.location.search).trim_prefix("?")
			for pair in query.split("&",false):
				var sides=pair.split("=",true,1)
				if sides.size()==2:params[sides[0]]=sides[1]
	trial_id=int(params.get("trial","0"))
	if trial_id<1 or trial_id>26:trial_id=0
	# 网页制作预览完全使用内存，不读取也不写入正常游戏进度。
	voyage.start("" if trial_id>0 else test_file)
	if trial_id>0:
		voyage.preview_episode(trial_id,params.get("pin","")=="wing",params.get("level","")=="1",params.get("step",""))
	quiet=voyage.settings.calm
	add_child(sound)
	if start_silent:voyage.settings.voice=false
	sound.enabled=voyage.settings.voice
	sound.feedback=voyage.settings.effects
	world=UI.picture(self,load("res://assets/backdrops/b1.webp"),Rect2(Vector2.ZERO,size),Color.WHITE,true)
	world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas=Control.new()
	canvas.name="SafeStage"
	canvas.size=DESIGN
	canvas.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(canvas)
	_layout()
	resized.connect(_layout)
	if trial_id>0:_resume()
	else:_show("home")
	print("CLOUD_POST_READY ",OS.get_name()," progress=",voyage.data.done," model=GLB stages=",voyage.all.size()," phase=",mode)

func _layout() -> void:
	if not is_instance_valid(canvas):return
	var room=Rect2(Vector2.ZERO,size)
	if OS.has_feature("android"):
		var safe:=DisplayServer.get_display_safe_area()
		var dims:=Vector2(DisplayServer.window_get_size())
		if dims.x>1 and dims.y>1 and safe.size.x>10 and safe.size.y>10:
			var pixels:=size/dims
			var usable:=Rect2(Vector2(safe.position)*pixels,Vector2(safe.size)*pixels)
			if usable.size.x>room.size.x*.72 and usable.size.y>room.size.y*.72:
				room=room.intersection(usable)
	var scale_factor:=minf(room.size.x/DESIGN.x,room.size.y/DESIGN.y)
	canvas.scale=Vector2.ONE*scale_factor
	canvas.position=room.position+(room.size-DESIGN*scale_factor)*.5

func _notification(code:int) -> void:
	if not is_instance_valid(canvas) or not is_node_ready():return
	if code==NOTIFICATION_APPLICATION_PAUSED:
		voyage.save()
		sound.cancel()
	elif code==NOTIFICATION_APPLICATION_RESUMED:
		_layout()
	elif code==NOTIFICATION_WM_GO_BACK_REQUEST:_back()
	elif code==NOTIFICATION_WM_CLOSE_REQUEST:
		voyage.save()
		get_tree().quit()

func _unhandled_key_input(e:InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			_back()
			get_viewport().set_input_as_handled()
		elif e.keycode==KEY_SPACE:
			sound.play_again()
			get_viewport().set_input_as_handled()

func _drop(n:Node) -> void:
	if is_instance_valid(n):
		if n.get_parent():n.get_parent().remove_child(n)
		n.queue_free()

func _process(dt:float) -> void:
	elapsed+=dt
	if unlock_pressed and is_instance_valid(overlay) and is_instance_valid(unlocking_bar):
		overlay_clock+=dt
		unlocking_bar.size.x=clampf(overlay_clock/1.8,0.,1.)*440.
		if overlay_clock>=1.8:
			unlock_pressed=false
			parent_mode=true
			_settings()
	if is_instance_valid(saving_alert):saving_alert.visible=not voyage.saved

func _show(destination:String) -> void:
	epoch+=1
	pending=false
	hint_count=0
	sound.cancel()
	sound.last_line=""
	_close_popup()
	_drop(page)
	page=Control.new()
	page.name="Screen"
	page.size=DESIGN
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(page)
	interaction=null
	star_actor=null
	current_screen=destination
	quiet=voyage.settings.calm
	sound.enabled=voyage.settings.voice
	sound.feedback=voyage.settings.effects
	mode=voyage.live.phase
	match destination:
		"home": _home()
		"map","gallery": _atlas()
		"postcard": _postcard()
		"dressing":_dress()
		"rest":_rest()
		"clip":_movie()
		"play":
			match mode:
				"story","request","reply","stamp":_talk_scene()
				"seek","gift":_outdoors()
				"play":_lab()
				"dress":
					studio_from="stage"
					_dress()
	if trial_id>0:
		UI.badge(page,"临时试玩",Rect2(4,766,127,37),Color("ffe3be"),20)
	if destination!="clip":
		saving_alert=UI.badge(page,"暂时无法保存",Rect2(553,116,334,54),Color("ffdfad"),21)
		saving_alert.visible=not voyage.saved
	if OS.is_debug_build() or OS.has_feature("web"):
		print("CLOUD_POST_SCENE ",destination," ep=",voyage.live.ep," step=",mode)

func _change_bg(id:int,washed:=false) -> void:
	world.texture=load("res://assets/backdrops/b"+str(id)+".webp")
	world.modulate=Color("ede0e2") if washed else Color.WHITE

func _say(text:String) -> void:
	sound.speak(text)

func _line(key:String) -> void:
	sound.speak(voyage.words.get(key,key))

func _home() -> void:
	_change_bg(1)
	voyage.leave_replay()
	mode=voyage.live.phase
	# 标题在角色左侧，右边保留火车，近景留给大按钮。
	var unit:=Control.new()
	unit.position=Vector2(75,145)
	unit.size=Vector2(688,375)
	unit.mouse_filter=MOUSE_FILTER_IGNORE
	page.add_child(unit)
	UI.badge(unit,"花铃公主的云上邮局",Rect2(77,30,496,69),Color("fff0cb"),34)
	UI.icon(unit,"note",Vector2(96,57),103).rotation=-.21
	UI.icon(unit,"leaf",Vector2(566,61),66)
	for i in 4:
		var c:Color=[Color("e6537a"),Color("e6537a"),Color("238b93"),Color("238b93")][i]
		var title=UI.label(unit,"云朵花信".substr(i,1),Rect2(145*i,85+(16 if i%2 else 0),193,210),157,c,HORIZONTAL_ALIGNMENT_CENTER,true)
		UI.outlined(title,18,Color("fffbeb"),4)
		title.pivot_offset=title.size*.5
		title.rotation=[-.104,.06,-.058,.101][i]
	UI.icon(unit,"flower",Vector2(628,121),79).rotation=.23
	UI.icon(unit,"spark",Vector2(49,129),59)
	UI.icon(unit,"spark",Vector2(583,277),48)
	UI.enter(unit,quiet)
	var hero=_actor("courier",Rect2(715,69,466,666),voyage.live.clothes)
	hero.look=-.21
	hero.hello()
	var pal=_actor("bird",Rect2(1109,244,220,245),voyage.live.clothes)
	pal.look=-.47
	pal.hello()
	star_actor=hero
	var start_txt:="开始送信" if voyage.data.done==0 and voyage.live.phase=="story" else "继续冒险"
	if voyage.data.done==26:start_txt="我的旅程"
	var button=UI.button(page,Rect2(185,478,430,127),start_txt,"play",_start,UI.PINK,"Start",51)
	if not quiet:UI.pulse(button,.034)
	UI.button(page,Rect2(146,643,232,100),"地图","map",_open_map,UI.PAPER,"Map",35)
	UI.button(page,Rect2(411,643,235,100),"换装","dress",_open_closet,UI.PAPER,"Closet",35)
	UI.circle(page,"book",Vector2(75,69),_open_album,UI.PAPER,"Album")
	UI.circle(page,"sound" if voyage.settings.voice else "mute",Vector2(1260,69),_toggle_sound,UI.PAPER,"Sound")
	UI.circle(page,"gear",Vector2(1368,69),_settings,UI.PAPER,"Settings")
	if voyage.data.done>0:UI.badge(page,"%d / 26"%voyage.data.done,Rect2(159,37,149,58),UI.PAPER,26)
	if not quiet:_petals()
	if voyage.data.done==0 and mode=="story":_line("welcome")

func _petals() -> void:
	# 少量装饰只飘过背景，不挡住交互按钮。
	for i in 6:
		var x:float=81+fmod(i*278.,1290.)
		var icon=UI.icon(page,"spark" if i%3 else "flower",Vector2(x,100+60*i),27.+i*1.5,Color(1,1,1,.75))
		icon.z_index=-1
		var t=icon.create_tween().set_loops()
		t.tween_property(icon,"position",Vector2(x-80,850),6.+i).from(Vector2(x+105,-100)).set_delay(i*.53)

func _actor(id:String,bounds:Rect2,gear:Array) -> Control:
	var node=Doll.new()
	UI.place(node,bounds)
	page.add_child(node)
	node.setup(id,gear,quiet,1.24 if bounds.size.y>360 else 1.)
	return node

func _start() -> void:
	if pending:return
	sound.effect()
	if voyage.data.done==26:
		_open_album()
		return
	if voyage.live.phase=="stamp":
		_after()
	else:_resume()

func _resume() -> void:
	if voyage.live.phase=="story" and not voyage.live.watched and voyage.live.ep in [1,3] and (not voyage.replay or not quiet):
		_show("clip")
	else:_show("play")

func _movie() -> void:
	# 直接让本关伙伴带着信物进场，不需要视频文件或媒体权限。
	var first:bool=voyage.live.ep==1
	_change_bg(1 if first else 3)
	var ep:Dictionary=voyage.current()
	var guide=_actor(ep.friend,Rect2(483,195,474,478),[0,0,0,0])
	guide.hello()
	guide.look=-.13
	var icon="petalticket" if first else "star"
	var marker=UI.icon(page,icon,Vector2(939,286),158)
	marker.pivot_offset=marker.size*.5
	UI.badge(page,ep.title,Rect2(450,60,540,95),UI.PAPER,44)
	UI.button(page,Rect2(1175,671,216,98),"跳过","skip",_skip_movie,UI.PAPER,"Skip")
	if not quiet:
		guide.position.x-=190
		guide.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(guide,"position:x",483.,.82)
		var enter=marker.create_tween().set_parallel(true)
		enter.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		enter.tween_property(marker,"rotation",.16,.88).from(-.7)
		enter.tween_property(marker,"position:y",marker.position.y,.88).from(-148.)
	UI.gleam(page,Vector2(961,290),4 if quiet else 10,94.)
	var own:=epoch
	get_tree().create_timer(2.6).timeout.connect(func():
		if own==epoch and current_screen=="clip":_skip_movie())

func _skip_movie() -> void:
	if pending or current_screen!="clip":return
	pending=true
	voyage.mark_movie()
	_show.call_deferred("play")

func _open_map() -> void:
	voyage.leave_replay()
	page_no=voyage.chapter(voyage.live.ep)
	_show("map")

func _open_album() -> void:
	page_no=clampi(voyage.pages()-1 if voyage.data.done in Voyage.CHAPTER_ENDS else voyage.pages(),0,7)
	_show("gallery")

func _atlas() -> void:
	var is_book=current_screen=="gallery"
	_change_bg(6 if is_book else 8,is_book)
	var a=Atlas.new()
	a.size=DESIGN
	page.add_child(a)
	a.setup(voyage,page_no,is_book)
	a.leave.connect(_show.bind("home"))
	a.alternate.connect(_open_map if is_book else _open_album)
	a.changed_page.connect(_flip)
	a.refused.connect(func():sound.speak(voyage.words.locked,false))
	a.launched.connect(_enter)
	a.read_stamp.connect(_select_card)
	interaction=a
	if not voyage.settings.calm:UI.enter(a,quiet)
	_line("medal" if is_book else "map")

func _flip(id:int) -> void:
	page_no=id
	_show(current_screen)
	sound.effect()

func _enter(id:int) -> void:
	if voyage.open(id):_resume()

func _select_card(id:int) -> void:
	deck=id
	_show("postcard")

func _postcard() -> void:
	var entry=voyage.all[deck-1]
	_change_bg(entry.place)
	_actor("courier",Rect2(122,63,436,577),voyage.look_at(deck)).hello()
	_actor(entry.friend,Rect2(599,219,303,338),voyage.look_at(deck)).hello()
	UI.circle(page,"back",Vector2(76,69),_show.bind("gallery"),UI.PAPER,"BackAlbum")
	UI.badge(page,entry.title,Rect2(445,30,531,86),UI.PAPER,40)
	UI.button(page,Rect2(1006,359,335,100),"再玩一次","repeat",_enter.bind(deck),UI.GOLD,"Replay",35)
	UI.button(page,Rect2(1006,482,335,100),"回到地图","map",_open_map,UI.PAPER,"Map")
	_caption(entry.fin,"stamp","听一听",sound.play_again,"sound")
	_say(entry.fin)

func _open_closet() -> void:
	studio_from=current_screen
	_show("dressing")

func _dress() -> void:
	_change_bg(5)
	var d=Dress.new()
	d.name="Wardrobe"
	d.size=DESIGN
	page.add_child(d)
	d.setup(voyage,0)
	d.confirm.connect(_confirm_clothes)
	d.cancel.connect(_cancel_clothes)
	d.voice.connect(_line)
	d.changed.connect(func():sound.effect("brush"))
	interaction=d
	if studio_from=="stage" and voyage.current().has("dress_hint"):_say(voyage.current().dress_hint)
	else:_line("closet" if studio_from!="stage" else "guide")

func _confirm_clothes() -> void:
	if studio_from=="stage":
		voyage.step("dress")
		_resume()
	else:_show(studio_from)

func _cancel_clothes() -> void:
	voyage.preview.clear()
	if studio_from=="stage":_open_map()
	else:_show(studio_from)

func _header() -> void:
	var id:int=voyage.live.ep
	var entry=voyage.current()
	UI.circle(page,"map",Vector2(71,67),_open_map,UI.PAPER,"Map")
	UI.circle(page,"dress",Vector2(183,67),_open_closet,UI.PAPER,"Closet")
	var title=("%02d    "%id)+entry.title
	if voyage.replay:title="重温  ·  "+title
	UI.badge(page,title,Rect2(412,27,616,80),UI.PAPER,36)
	UI.circle(page,"sound" if sound.enabled else "mute",Vector2(1255,67),_relisten,UI.PAPER,"Listen")
	UI.circle(page,"pause",Vector2(1365,67),_settings,UI.PAPER,"Pause")
	var phase_keys:Array=entry.route
	var seg=phase_keys.find(mode)
	var origin:float=725.-phase_keys.size()*22.5
	for i in phase_keys.size():
		UI.panel(page,Rect2(origin+45*i,101,35,10),UI.PINK if seg>=i else Color("ead6ce"),5,Color("ffefd9"),2,0)

func _caption(line:String,tag:String,button_text:String,handler:Callable,button_icon:="arrow") -> void:
	var r=Rect2(61,641,1318,145)
	var plate=UI.panel(page,r,Color("fffaf1"),46,Color("ffdfad"),5,14)
	if tag: UI.icon(plate,tag,Vector2(85,70),103)
	var start=153 if tag else 45
	var span=1018-start if button_text!="" else 1264-start
	UI.label(plate,line,Rect2(start,10,span,123),37,UI.INK,HORIZONTAL_ALIGNMENT_LEFT,false,true)
	if button_text:
		UI.button(plate,Rect2(1033,21,259,107),button_text,button_icon,handler,UI.GOLD if button_icon!="hint" else Color("d7f1e5"),"Continue",35)

func _talk_scene() -> void:
	var e=voyage.current()
	_change_bg(int(e.place))
	var done=mode=="stamp"
	var h=voyage.live.clothes.duplicate()
	if done and e.id==26: h[0]=5
	var lead=_actor("courier",Rect2(313,116,371,509),h)
	lead.look=.235
	lead.hello()
	star_actor=lead
	if mode in ["request","reply"] and e.id==26:
		_siblings()
	elif done and e.id==26:
		for i in 5:
			var actor=_actor(["deer","lunna","sunda","bird","robot"][i],Rect2(646+i*146,375+43*cos(i*1.71),172,190),h)
			actor.hello()
	else:
		var partner=_actor(e.friend,Rect2(801,242,334,366),h)
		partner.look=-.26
		partner.hello()
		UI.badge(page,NICK[e.friend],Rect2(865,555,210,59),Color("fff0d5"),28)
		if mode=="story":
			var note=UI.panel(page,Rect2(840,132,214,114),UI.PALE,48,Color("ffcc9b"),4,6)
			UI.icon(note,e.item,Vector2(103,54),101)
			UI.icon(note,"spark",Vector2(13,17),51)
	_header()
	var line:String=e.opening
	var title:="出发"
	var mark="note"
	var handler:Callable=_next_line
	var arrow:="arrow"
	if mode in ["request","reply"]:
		var cue:Dictionary=e[mode]
		title=cue.label
		line=cue.text
		mark=cue.icon
		arrow="heart"

	elif done:
		line=e.fin
		title="下一封" if e.id<26 else "看邮票"
		if voyage.replay:title="回地图"
		mark="stamp"
		handler=_after
		var x=187
		var card=UI.panel(page,Rect2(x-92,221,187,236),Color("fff4ce"),30,Color.WHITE,7,14)
		card.rotation=-.12
		UI.icon(card,e.item,Vector2(93,98),127)
		UI.label(card,"%02d / 26"%e.id,Rect2(14,168,159,54),28)
		UI.icon(card,"check",Vector2(152,39),58)
		UI.enter(card,quiet)
		if not quiet:UI.gleam(page,Vector2(703,270),16,252.)
		if not voyage.replay and e.id in [3,4,9,10,16,18,23]:
			UI.badge(page,"衣橱有新礼物",Rect2(1061,129,292,64),Color("ffe6a7"),27)
		if e.id==26:UI.badge(page,"帮助会传回来",Rect2(687,164,519,108),Color("fff1c4"),48)
	_caption(line,mark,title,handler,arrow)
	_say(line)

func _siblings() -> void:
	for i in 2:
		var here=(i==0 and mode=="request") or (i==1 and mode=="reply")
		var x=822+i*286
		var actor=_actor("lunna" if i==0 else "sunda",Rect2(x-126,308,252,281),voyage.live.clothes)
		if here:actor.hello()
		UI.icon(page,"moon" if i==0 else "sun",Vector2(x,235),136. if here else 89.)
		UI.badge(page,"月芽" if i==0 else "小满",Rect2(x-91,556,182,60),Color("ffe3a4") if here else UI.PAPER)

func _next_line() -> void:
	if pending:return
	if voyage.step(mode):_resume()

func _after() -> void:
	var view=voyage.after_stamp()
	if view=="gallery":_open_album()
	elif view=="map":_open_map()
	elif view=="rest":_show("rest")
	else:_resume()

func _rest() -> void:
	_change_bg(4)
	var card=UI.panel(page,Rect2(266,110,908,588),UI.PAPER,61)
	var little=_actor("bird",Rect2(585,128,263,271),[0,0,0,0])
	little.look=-.16
	UI.label(card,"休息一下吧",Rect2(100,278,708,85),59,UI.INK,HORIZONTAL_ALIGNMENT_CENTER,true)
	UI.label(card,"信件已经收好，下次还从这里出发",Rect2(56,370,796,58),32)
	UI.button(card,Rect2(80,461,344,101),"回到车站","home",_show.bind("home"),UI.PAPER,"RestHome",34)
	UI.button(card,Rect2(479,461,344,101),"接着送信","play",_resume,UI.GOLD,"RestGo",34)
	_line("rest")

func _outdoors() -> void:
	var e=voyage.current()
	_change_bg(int(e.place))
	var kit=Field.new()
	kit.size=DESIGN
	page.add_child(kit)
	kit.setup(voyage)
	interaction=kit
	kit.accepted.connect(_celebrate)
	kit.action.connect(_feedback)
	kit.partial.connect(voyage.part)
	kit.revealed.connect(_refresh_field,CONNECT_DEFERRED)
	_header()
	var line:String=kit.instruction()
	var tag:String=kit.prompt_icon()
	_caption(line,tag,"帮帮我",_help,"hint")
	_say(line)

func _refresh_field() -> void:
	# 揭开遮挡后的道具是同一动作中的下一小步，落盘后再换提示。
	if current_screen=="play" and mode=="gift" and not pending:_show("play")

func _lab() -> void:
	var e=voyage.current()
	_change_bg(int(e.place),true)
	var ground=UI.panel(page,Rect2(383,133,995,486),Color("fff7e8"),52,Color("ffdfad"),6,14)
	var current=voyage.hint()
	star_actor=_actor("courier",Rect2(45,192,300,331),voyage.live.clothes)
	star_actor.look=.37
	var pal=_actor(e.friend,Rect2(234,380,130,141),voyage.live.clothes)
	pal.look=-.46
	# 在同一动作内可以直接切换胸针，两边都不会撤销上一段探索。
	for i in 2:
		var chosen=voyage.live.clothes[3]==i
		var spot=Vector2(131+i*132,568)
		UI.circle(page,["flower","butterfly"][i],spot,_switch_pin.bind(i),UI.GOLD if chosen else UI.PAPER,"Pin"+str(i),108)
		if chosen:UI.icon(page,"check",spot+Vector2(39,24),45)
	var board=Board.new()
	board.name="Puzzle"
	board.size=Vector2(980,473)
	board.position=Vector2(390,141)
	page.add_child(board)
	board.setup(current,voyage.settings.level,voyage.live.seed,voyage.live.work,quiet)
	interaction=board
	board.accepted.connect(_celebrate)
	board.changed.connect(voyage.part)
	board.response.connect(_feedback)
	board.repeat_help.connect(_line)
	_header()
	UI.badge(page,board.model.NAMES[current.type],Rect2(86,122,216,65),Color("ffefba"),30)
	_caption(current.hint,"flower" if voyage.live.clothes[3]==0 else "butterfly","帮帮我",_help,"hint")
	_say(current.hint)

func _switch_pin(idx:int) -> void:
	if pending:return
	if idx==voyage.live.clothes[3]:
		sound.play_again()
		return
	voyage.badge(idx)
	_show("play")
	sound.effect("brush")

func _help() -> void:
	if pending or not is_instance_valid(interaction):return
	hint_count+=1
	if mode=="play":
		interaction.help()
	else:
		interaction.help(hint_count)
		if interaction.game=="give":_line("dragdrop")
		elif interaction.game=="mark":_line("savechair" if voyage.live.ep==13 else "mark")
		elif hint_count>1:_line("point")
		else:_say(interaction.instruction())

func _feedback(good:bool) -> void:
	if good:
		sound.effect("spark")
		if is_instance_valid(star_actor):star_actor.hello()
	else:
		sound.effect("brush")
		if not sound.voice.playing:
			sound.speak(voyage.words.retry,false)

func _pin_magic(surface:Control,wing:bool) -> void:
	# 胸针在完成那一步才生效。选花朵就铺出花路，选蝴蝶就由蝴蝶领路。
	var path=[Vector2(285,514),Vector2(416,485),Vector2(539,501),Vector2(681,545),Vector2(813,548),Vector2(942,511),Vector2(1056,438)]
	if wing:
		var butterfly=UI.icon(surface,"butterfly",path[0],115)
		butterfly.pivot_offset=Vector2(57,57)
		var flight=butterfly.create_tween()
		for i in range(1,path.size()):
			flight.set_parallel(true)
			flight.tween_property(butterfly,"position",path[i]-Vector2(57,57),.12)
			flight.tween_property(butterfly,"scale:x",.62 if i%2 else 1.,.12)
			flight.tween_property(butterfly,"rotation",sin(i*1.13)*.28,.12)
			flight.chain()
	else:
		for i in path.size():
			var flower=UI.icon(surface,"flower" if i%2==0 else "leaf",path[i],76 if i%2==0 else 56)
			flower.scale=Vector2.ZERO
			flower.rotation=i*.43
			var bloom=flower.create_tween()
			bloom.tween_interval(i*.072)
			bloom.tween_property(flower,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_SINE)

func _celebrate() -> void:
	if pending:return
	pending=true
	var here:=epoch
	sound.cancel()
	sound.effect("spark")
	if is_instance_valid(star_actor):star_actor.hello()
	if not voyage.step(mode):
		pending=false
		return
	# 先提交再展示反馈；进后台也不会要求孩子重做。
	var block=Control.new()
	block.size=DESIGN
	block.mouse_filter=Control.MOUSE_FILTER_STOP
	page.add_child(block)
	if mode=="play":_pin_magic(block,voyage.live.clothes[3]==1)
	UI.badge(block,"送到啦" if mode=="gift" else "真棒",Rect2(597,318,246,96),Color("ffde81"),45)
	UI.gleam(block,Vector2(720,343),7 if quiet else 16,157.)
	get_tree().create_timer(.90 if quiet else 1.05).timeout.connect(func():
		if epoch==here:_resume())

func _toggle_sound() -> void:
	voyage.settings.voice=not voyage.settings.voice
	sound.enabled=voyage.settings.voice
	sound.feedback=voyage.settings.effects
	voyage.save()
	if is_instance_valid(overlay):
		if not sound.enabled:sound.cancel()
		_settings()
	else:
		_show(current_screen)

func _relisten() -> void:
	if not sound.enabled:
		_toggle_sound()
	else:
		# 支持提示之后再听原句。
		if mode=="play":_say(voyage.hint().hint)
		elif mode in ["seek","gift"]:_say(interaction.instruction())
		else:sound.play_again()

func _close_popup() -> void:
	unlock_pressed=false
	if is_instance_valid(overlay):
		_drop(overlay)
		overlay=null
		page.process_mode=Node.PROCESS_MODE_INHERIT
	unlocking_bar=null

func _settings() -> void:
	if pending:return
	var was_open=is_instance_valid(overlay)
	sound.cancel()
	_close_popup()
	if not was_open:parent_mode=false
	page.process_mode=Node.PROCESS_MODE_DISABLED
	overlay=Control.new()
	overlay.name="Pause"
	overlay.size=DESIGN
	canvas.add_child(overlay)
	var fog=ColorRect.new()
	fog.color=Color(.18,.11,.23,.58)
	fog.position=Vector2(-1550,-1110)
	fog.size=Vector2(4600,3000)
	fog.mouse_filter=Control.MOUSE_FILTER_STOP
	overlay.add_child(fog)
	var box=UI.panel(overlay,Rect2(286,62,868,684),UI.PAPER,58,Color("fff5ce"),7,18)
	UI.label(box,"家长设置" if parent_mode else "歇一歇",Rect2(174,28,520,80),56,UI.INK,HORIZONTAL_ALIGNMENT_CENTER,true)
	UI.circle(box,"close",Vector2(794,69),_dismiss,UI.PALE,"ClosePopup",82)
	if parent_mode:
		UI.label(box,"每送几封信，提醒休息一次？",Rect2(61,123,746,77),36)
		for i in 4:
			var n=[1,2,3,0][i]
			UI.button(box,Rect2(56+i*192,235,178,96),str(n)+" 封" if n else "关闭","",_interval.bind(n),UI.GOLD if voyage.settings.interval==n else UI.PALE,"RestEvery"+str(n),31)
		UI.label(box,"进度仅保存在本机。关闭提醒也可以随时停下来。",Rect2(71,378,726,89),29,UI.INK,HORIZONTAL_ALIGNMENT_CENTER,false,true)
		UI.button(box,Rect2(214,514,440,108),"完成","check",_dismiss,UI.GOLD,"ConfirmFamily",37)
		return
	var pref=voyage.settings
	UI.button(box,Rect2(69,129,236,94),"语音开" if pref.voice else "语音关","sound" if pref.voice else "mute",_toggle_sound,Color("def3e7"),"Speech",30)
	UI.button(box,Rect2(316,129,236,94),"轻柔动效" if pref.calm else "活泼动效","leaf",_calm,Color("ece0fa"),"Motion",28)
	UI.button(box,Rect2(563,129,236,94),"音效开" if pref.effects else "音效关","spark",_toggle_feedback,Color("ffe7f1") if pref.effects else UI.PALE,"Foley",28)
	UI.label(box,"难度",Rect2(74,260,122,81),33)
	for i in 2:
		UI.button(box,Rect2(217+i*300,255,281,96),["轻松","探索"][i],["flower","star"][i],_level.bind(i),UI.GOLD if pref.level==i else UI.PALE,"Grade"+str(i),33)
	UI.label(box,"改变难度，只会重新布置当前小题",Rect2(83,353,704,58),25,Color("906479"))
	UI.button(box,Rect2(75,430,337,98),"回到车站","home",_show.bind("home"),UI.PALE,"PauseHome",34)
	UI.button(box,Rect2(452,430,337,98),"继续","play",_dismiss,UI.PINK,"ResumeGame",37)
	var parental=UI.button(box,Rect2(214,549,440,92),"按住进入家长区","parent",Callable(),Color("ebeeff"),"AdultHold",30)
	parental.button_down.connect(func():overlay_clock=0.;unlock_pressed=true)
	parental.button_up.connect(_stop_hold)
	parental.mouse_exited.connect(_stop_hold)
	unlocking_bar=UI.panel(box,Rect2(214,638,0,7),UI.MINT,4,Color.TRANSPARENT,0,0)
	unlocking_bar.visible=true

func _stop_hold() -> void:
	unlock_pressed=false
	if is_instance_valid(unlocking_bar):unlocking_bar.size.x=0.

func _interval(count:int) -> void:
	voyage.settings.interval=count
	voyage.needs_break=false
	voyage.data.rest_pending=false
	voyage.data.inbox=0
	voyage.save()
	_settings()

func _level(grade:int) -> void:
	if grade==voyage.settings.level:return
	voyage.toggle_level()
	_settings()

func _calm() -> void:
	voyage.settings.calm=not voyage.settings.calm
	voyage.save()
	_settings()

func _toggle_feedback() -> void:
	voyage.settings.effects=not voyage.settings.effects
	sound.feedback=voyage.settings.effects
	voyage.save()
	_settings()

func _leave() -> void:
	voyage.save()
	if not voyage.saved:
		_close_popup()
		saving_alert.visible=true
		return
	sound.cancel()
	get_tree().quit()

func _ask_exit() -> void:
	# 返回键再次按下时先收起确认框，不能二次连按直接退出。
	sound.cancel()
	page.process_mode=Node.PROCESS_MODE_DISABLED
	overlay=Control.new()
	overlay.name="Exit"
	overlay.size=DESIGN
	canvas.add_child(overlay)
	var shade=ColorRect.new()
	shade.color=Color(.18,.11,.23,.58)
	UI.place(shade,Rect2(-1550,-1110,4600,3000))
	overlay.add_child(shade)
	var box=UI.panel(overlay,Rect2(316,209,808,392),UI.PAPER,58,Color("fff5ce"),7,18)
	UI.icon(box,"cloud",Vector2(404,66),110)
	UI.label(box,"要离开云朵花信吗？",Rect2(54,120,700,80),45,UI.INK)
	UI.button(box,Rect2(58,240,320,96),"离开","home",_leave,UI.PALE,"ExitGame",34)
	UI.button(box,Rect2(430,240,320,96),"继续","play",_dismiss,UI.GOLD,"StayGame",35)

func _dismiss() -> void:
	_show(current_screen)

func _back() -> void:
	if pending:return
	if is_instance_valid(overlay):
		_dismiss()
	elif current_screen=="clip":_skip_movie()
	elif current_screen=="dressing" or (current_screen=="play" and mode=="dress"):_cancel_clothes()
	elif current_screen in ["map","gallery","rest"]:_show("home")
	elif current_screen=="postcard":_show("gallery")
	elif current_screen=="home":_ask_exit()
	else:_settings()
