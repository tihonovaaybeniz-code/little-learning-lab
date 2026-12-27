extends "res://common/surface.gd"

const Content = preload("res://paint/content.gd")
const Colors = preload("res://paint/colors.gd")
const Sheet = preload("res://paint/sheet.gd")
const Session = preload("res://paint/session.gd")
const Folios = preload("res://paint/folios.gd")
const Pigment = preload("res://paint/pigment.gd")
const Rails = preload("res://paint/rails.gd")
const Paper = preload("res://paint/paper.gd")
const Album = preload("res://paint/album.gd")
const Postcard = preload("res://paint/prints/postcard.gd")
const AQUA := Color("#169f9b")
const ROSE := Color("#ee5d6b")
const HONEY := Color("#ffe29b")
const VIOLET := Color("#8c66be")
const WHITE := Color.WHITE
const NORMAL := Rect2(188,118,904,560)
const WIDE := Rect2(104,109,1072,579)
const HOLD_TIME := 2.5
const HOLD_RADIUS := 32.0
const MAX_HOLD_STEP := 0.45

var studio
var s
var shelf
var hub
var action_areas := {}
var mode := ""
var pressed := ""
var held := 0.0
var last_hold_msec := 0
var buffer: Dictionary = {}
var page_at := 0
var stored_away := false
var names := PackedStringArray()
var missing: Dictionary = {}
var entry_name := ""
var selected_item: Dictionary = {}
var previews: Array = []
var user_play := false
var selected_preview
var moved := false
var touch_start := Vector2.ZERO
var dragging_tone := -1
var drag_spot := Vector2.ZERO
var mix_time := 1.0
var challenge_id := ""
var challenge_step := -1
var explore_tries := 0
var give_palette_hint := false
var discovery := false
var postcard := Postcard.new()
var print_state := ""

func attach(owner_game) -> void:
	studio = owner_game
	s = studio.session
	hub = studio.hub
	shelf = studio.album
	add_child(postcard)
	visible = false

func open(key: String) -> void:
	# 离开导出确认页时撤回尚未交给系统的操作，防止回到画册后误存旧作品。
	if mode=="print" and key!="print":postcard._interrupt()
	else:postcard.cancel_press()
	_clear_previews()
	visible = true
	mode = key
	pressed = ""
	_reset_hold()
	action_areas.clear()
	action_areas.close = Rect2(1002,128,76,76)
	match mode:
		"brush":
			hub.prompt("试试不同的笔和粗细")
			for i in Session.BRUSHES.size():
				action_areas["brush/"+str(i)] = Rect2(222+169*i,210,158,127)
			for i in 4:
				action_areas["size/"+str(i)] = Rect2(225+212*i,393,194,85)
			if s.free:
				action_areas.mirror = Rect2(231,530,220,86)
				if s.source_id=="free":action_areas.surfaces = Rect2(480,530,212,86)
			elif not s.is_open():
				action_areas.suggested = Rect2(262,530,314,86)
			action_areas.use = Rect2(755 if s.free else 679 if not s.is_open() else 483,530,285 if s.free else 314,86)
		"surfaces":
			hub.prompt("挑张喜欢的画纸")
			for i in 6:
				action_areas["paper/"+str(i)] = Rect2(231+(i%3)*276,222+(i>>1)*200,254,172)
		"stamps":
			hub.prompt("选一枚印章，再点点画纸")
			for i in 8:
				action_areas["stamp/"+str(i)] = Rect2(242+(i%4)*202,213+(i>>2)*166,185,150)
			if s.free:action_areas.my_stamps = Rect2(445,555,390,78)
		"ideas":
			hub.prompt("选一个想画的小主意")
			for i in 8:
				action_areas["idea/"+str(i)] = Rect2(232+(i%4)*207,223+(i>>2)*200,194,172)
		"mix":
			dragging_tone = -1
			buffer.clear()
			mix_time = 1.0
			challenge_id = ""
			give_palette_hint = false
			discovery = false
			hub.prompt("点两种颜料，混出新颜色")
			action_areas.challenge = Rect2(210,128,192,74)
			for i in 3:action_areas["cup/"+str(i)] = Rect2(341+233*i,190,124,124)
			for i in Pigment.PALETTE.size():
				action_areas["paint/"+str(i)] = Rect2(285+121*(i%6),365+86*(i/6),104,79)
			action_areas.use = Rect2(476,551,328,81)
		"grid":
			names = shelf.list(stored_away)
			if names.is_empty():hub.prompt("小抽屉是空的" if stored_away else "画好点小星星，收好第一幅画")
			elif s.free and not stored_away:hub.prompt("点一幅画，可以接着画或拼贴")
			else:hub.prompt("选一幅画，点「看我画」看回放")
			page_at = clampi(page_at,0,_pages()-1)
			action_areas.close = Rect2(1085,116,76,76)
			action_areas.drawer = Rect2(133,118,197,72)
			action_areas.again = Rect2(355,594,240,76)
			action_areas.resume = Rect2(684,594,240,76)
			if page_at>0:action_areas.prev = Rect2(145,594,162,76)
			if page_at+1<_pages():action_areas.next = Rect2(971,594,162,76)
			_load_page()
		"view":
			hub.prompt("可以再画一版，或点拼贴" if s.free and not stored_away else "这是你的画！")
			action_areas.close = Rect2(1085,116,76,76)
			action_areas.return_grid = Rect2(139,117,180,73)
			if not stored_away:action_areas.export = Rect2(880,113,186,71)
			action_areas.dance = Rect2(898,193,227,78)
			action_areas.play_ink = Rect2(898,287,227,78)
			if stored_away:
				action_areas.restore = Rect2(898,381,227,78)
				action_areas.discard = Rect2(898,548,227,76)
			else:
				action_areas.continue_art = Rect2(898,381,227,78)
				action_areas.archive = Rect2(898,557,227,74)
				if s.free:action_areas.paste = Rect2(898,470,227,74)
			selected_preview = _mount(selected_item,Vector2(147,185),0.81,false)
			user_play = false
			selected_preview.celebrate(hub.motion)
		"print":
			postcard.explain()
			print_state = ""
			_update_print()
			hint()
		"discard":
			hub.prompt("请大人帮忙整理画册")
			action_areas.no = Rect2(260,485,303,89)
			action_areas.remove = Rect2(656,485,342,89)
		"fresh","warning","unsaved":
			hub.prompt("先照顾好正在画的作品")
			action_areas.no = Rect2(252,481,310,86)
			action_areas.confirm = Rect2(631,481,383,86)
	queue_redraw()

func grid(drawer: bool = false) -> void:
	stored_away = drawer
	page_at = 0
	open("grid")

func show_work(name: String) -> bool:
	var data: Dictionary = shelf.work(name,stored_away)
	if data.is_empty():
		hub.note("这幅画暂时读不到")
		return false
	entry_name = name
	selected_item = data
	open("view")
	return true

func _pages() -> int:
	return maxi(1,ceili(names.size()/6.0))

func _load_page() -> void:
	missing.clear()
	for i in 6:
		var n := page_at*6+i
		if n>=names.size():break
		var r := Rect2(166+(i%3)*320,198+(i/3)*196,293,181)
		action_areas["entry/"+str(n)] = r
		var info: Dictionary = shelf.work(names[n],stored_away)
		if not info.is_empty():_mount(info,r.position+Vector2(17,9),0.30,true)
		else:missing[n] = true

func _mount(info: Dictionary, pos: Vector2, factor: float, tiny: bool):
	var paper = Paper.new()
	add_child(paper)
	paper.position = pos
	paper.scale = Vector2.ONE*factor
	paper.view(info,tiny)
	previews.append(paper)
	return paper

func _clear_previews() -> void:
	for item in previews:
		item.hide()
		item.queue_free()
	previews.clear()
	selected_preview = null

func _reset_hold() -> void:
	held = 0.0
	last_hold_msec = 0

func _sync_remove(dt: float = 0.0) -> void:
	if mode!="discard" or pressed!="remove":return
	var now := Time.get_ticks_msec()
	var dt_step := maxf(0.0,dt) if is_finite(dt) else 0.0
	# 分段单调时钟增量并封顶单步，既补偿持续慢帧又阻断单帧大卡顿下零反馈一键误删。
	var wall_step := clampf(float(now-last_hold_msec)/1000.0,0.0,MAX_HOLD_STEP)
	last_hold_msec = now
	held = minf(HOLD_TIME,held+maxf(dt_step,wall_step))
	if held+0.000001>=HOLD_TIME:held = HOLD_TIME

func dismiss() -> void:
	postcard._interrupt()
	_clear_previews()
	visible = false
	mode = ""
	pressed = ""
	_reset_hold()
	selected_item = {}
	studio.menu_closed()

func close_back() -> void:
	match mode:
		"surfaces":open("brush")
		"view","fresh":open("grid")
		"discard","print":open("view")
		"grid":
			if stored_away:grid()
			else:dismiss()
		_:dismiss()

func hint() -> void:
	match mode:
		"ideas":hub.say(Colors.IDEAS_OPEN)
		"brush","surfaces":hub.say(Content.TOOL_VOICE)
		"mix":
			if challenge_id.is_empty():hub.say(Content.MIX_VOICE)
			else:
				give_palette_hint = true
				hub.say(Colors.MIXES[challenge_id][2])
				queue_redraw()
		"stamps":hub.say(Content.STAMP_VOICE)
		"grid":
			if names.is_empty():
				if not stored_away:hub.say(Content.EMPTY_VOICE)
			else:hub.say(Content.ALBUM_VOICE if s.free and not stored_away else Content.BROWSE_VOICE)
		"warning":hub.say(Content.DRAFT_VOICE)
		"unsaved":hub.say(Content.RETRY_VOICE)
		"fresh":hub.say(Colors.SAVE)
		"print":
			if print_state=="confirm":hub.say(Postcard.CONFIRM)
			elif print_state=="unsupported":hub.say(Postcard.OLD)
			elif print_state=="saved":hub.say(Postcard.DONE)
			elif not postcard.active():hub.say(Postcard.FAIL)
		"view":
			user_play = true
			selected_preview.celebrate(true)
			hub.say(Content.SHOW_VOICE)
			queue_redraw()

func tick(dt: float) -> void:
	if mode=="print":
		if print_state!=postcard.state:
			_update_print()
			if print_state in ["saved","failed","invalid","unsupported"]:hint()
		if pressed=="print_now":
			postcard.advance(dt)
			queue_redraw()
	if mode=="mix" and mix_time<1.0:
		mix_time = minf(1.0,mix_time+dt*2.0) if hub.motion else 1.0
		queue_redraw()
	if selected_preview!=null:
		var was_playing: bool = selected_preview.replay.playing
		selected_preview.tick(dt,hub.motion or user_play)
		if was_playing and not selected_preview.replay.playing:queue_redraw()
	if mode=="discard" and pressed=="remove":
		_sync_remove(dt)
		queue_redraw()

func hit(p: Vector2) -> String:
	for id in action_areas:
		if action_areas[id].has_point(p):return id
	return ""

func touch(kind: String, p: Vector2) -> void:
	if kind!="cancel" and not p.is_finite():
		kind = "cancel"
	# 和主控的家长长按一致。低帧设备可能只送松手坐标，划远后再滑回也要重新按。
	if kind in ["move","up"] and pressed in ["remove","print_now"] and (p.distance_to(touch_start)>HOLD_RADIUS or hit(p)!=pressed):
		kind = "cancel"
	if kind=="down":
		postcard.cancel_press()
		pressed = hit(p)
		_reset_hold()
		if mode=="print" and pressed=="print_now":postcard.press()
		elif mode=="discard" and pressed=="remove":last_hold_msec = Time.get_ticks_msec()
		touch_start = p
		dragging_tone = int(pressed.get_slice("/",1)) if pressed.begins_with("paint/") else -1
		drag_spot = p
		moved = false
		queue_redraw()
	elif kind=="cancel":
		postcard.cancel_press()
		dragging_tone = -1
		pressed = ""
		_reset_hold()
		moved = false
		queue_redraw()
	elif kind=="move":
		if dragging_tone>=0:
			drag_spot = p
			queue_redraw()
		if p.distance_to(touch_start)>45:moved = true
	elif kind=="up":
		var chosen := pressed
		var delta := p-touch_start
		# 松手通过位移与命中护栏后再补算真实耗时，防止零中间帧漏判也防止误删。
		if mode=="discard" and chosen=="remove" and not moved and hit(p)=="remove" and delta.length()<=HOLD_RADIUS:
			_sync_remove(0.0)
		pressed = ""
		if dragging_tone>=0 and (moved or delta.length()>45.0):
			for i in 2:
				if action_areas["cup/"+str(i)].grow(23).has_point(p):
					_add_mix(dragging_tone,i)
					break
		elif mode=="grid" and absf(delta.x)>107 and absf(delta.x)>1.4*absf(delta.y):
			var go := "next" if delta.x<0 else "prev"
			if action_areas.has(go):_choose(go)
		elif not moved and (not s.free or delta.length()<=45.0) and not chosen.is_empty() and hit(p)==chosen:
			_choose(chosen)
		postcard.cancel_press()
		dragging_tone = -1
		_reset_hold()
		queue_redraw()

func _choose(code: String) -> void:
	var id := code.get_slice("/",0)
	if id in ["return_grid","paper","prev","next","entry","drawer"]:hub.fx("page")
	elif id not in ["paint","cup","restore","archive"]:hub.fx("tap")
	var i := int(code.get_slice("/",1)) if "/" in code else 0
	match id:
		"export":open("print")
		"print_now":
			if mode=="print":
				if not postcard.confirm(selected_item) and postcard.state=="confirm":
					hub.note("请大人按住，等进度走满后松开")
				_update_print()
		"close","resume":
			if mode=="print":close_back()
			else:dismiss()
		"no":close_back()
		"idea":
			studio.active_idea = i
			dismiss()
			hub.say(Colors.IDEAS[i][1])
		"brush":
			hub.say(Colors.BRUSHES[i])
			s.tool = Session.BRUSHES[i]
			s.erasing = false
			if s.width>47.0:s.width = 47.0
			studio.remember_tool()
		"size":
			s.width = Session.WIDTHS[i]
			s.own_width = true
			if s.tool=="stamp":s.tool = "pen"
			s.erasing = false
			studio.remember_tool()
		"suggested":
			s.suggested_pen()
			dismiss()
		"mirror":
			s.mirror = not s.mirror
			s.dirty = true
			if s.mirror:hub.say(Content.MIRROR_VOICE)
		"surfaces":open("surfaces")
		"paper":
			s.paper = Session.PAPERS[i]
			s.sheet.prepare("free",s.paper,"float")
			if s.paper=="night" and s.selected.get_luminance()<0.22:s.selected = Sheet.LEMON
			s.dirty = true
			s.revision += 1
			dismiss()
		"stamp":
			s.stamp = i
			s.tool = "stamp"
			s.erasing = false
			studio.remember_tool()
			dismiss()
		"my_stamps":
			grid()
			hub.say(Content.EMPTY_VOICE if names.is_empty() else Colors.CLIP_HELP)
		"paste":
			studio.paste_copy(selected_item)
		"challenge":_challenge()
		"paint":_add_mix(i)
		"cup":
			if i==2 and buffer.size()==2:
				_choose("use")
			elif buffer.has(i):
				buffer.erase(i)
				discovery = false
				hub.fx("soft")
		"use":
			if mode=="mix":
				if buffer.size()!=2:
					hub.say(Content.MIX_VOICE)
					hub.note("再点一种颜色吧" if buffer.size()==1 else "先选两种颜色")
					return
				s.choose_color(Pigment.blend(buffer[0],buffer[1]))
				studio.remember_tool()
			elif s.tool=="stamp":
				s.tool = "pen"
				studio.remember_tool()
			s.erasing = false
			dismiss()
		"return_grid":open("grid")
		"drawer":grid(not stored_away)
		"entry":show_work(names[i])
		"prev","next":
			page_at += -1 if id=="prev" else 1
			open("grid")
		"again":
			if s.marks.is_empty() or studio.unmodified():
				studio.fresh()
			else:
				open("fresh")
				hub.say(Colors.SAVE)
		"confirm":
			if mode=="warning":
				dismiss()
				studio.complete_without_copy()
			elif mode=="unsaved":
				dismiss()
				studio._action("action")
			elif mode=="fresh":studio.fresh()
		"play_ink":
			selected_preview.replay_strokes(not selected_preview.replay.playing)
			if selected_preview.replay.playing:hub.say(Colors.REPLAY)
		"dance":
			user_play = true
			selected_preview.celebrate(selected_preview.party<0)
			if selected_preview.party>=0:hub.say(Content.SHOW_VOICE)
		"continue_art":
			if s.free:studio.continue_copy(selected_item,entry_name)
			else:dismiss()
		"archive","restore":
			var restore := id=="restore"
			if shelf.move_work(entry_name,restore):
				hub.fx("tidy")
				studio.moved_work(entry_name,restore)
				open("grid")
				hub.note("已经放回画册" if restore else "暂存在小抽屉了")
			elif restore:hub.note("画册满了，请先整理")
			else:hub.note("小抽屉满了，请大人整理")
		"discard":open("discard")
		"remove":
			if mode=="discard" and held>=HOLD_TIME:
				if shelf.discard_archived(entry_name):
					studio.moved_work(entry_name,false)
					open("grid")
				else:hub.note("没有移除，请再试试")
			else:hub.note("请大人按住直到进度走满")

func _draw() -> void:
	if mode.is_empty():return
	draw_rect(Rect2(0,96,1280,624),Color("#3e253d82"))
	var bounds := WIDE if mode in ["grid","view"] else NORMAL
	plate(bounds,cream,43,8,WHITE,5)
	match mode:
		"brush":_tools()
		"surfaces":_papers()
		"stamps":_stickers()
		"mix":_mix()
		"ideas":_ideas()
		"grid":_gallery()
		"view":_work()
		"print":_print_dialog()
		"discard","fresh","warning","unsaved":_confirm()
	var rect: Rect2 = action_areas.close
	var p := rect.get_center()
	plate(rect,ROSE,38,4,WHITE,3)
	for side in [-1,1]:
		Pigment.stroke(self,PackedVector2Array([p+Vector2(-12,12*side),p+Vector2(12,-12*side)]),WHITE,7)

func _caption(title: String) -> void:
	label(title,Vector2(640,165),39,ink,558)

func _tile(code: String, chosen: bool = false) -> Rect2:
	var r: Rect2 = action_areas[code]
	if code==pressed:r.position.y += 3
	plate(r,Color("#ccf7eb") if chosen else WHITE,22,4,AQUA if chosen else Color("#f4dab4"),4)
	return r

func _button(code: String, text: String, fill: Color, fg: Color = WHITE, size: int = 31) -> void:
	if not action_areas.has(code):return
	var r: Rect2 = action_areas[code]
	if pressed==code:r.position.y += 4
	pill(r,text,fill,size,fg)

func _tools() -> void:
	_caption("我的画笔")
	for i in Session.BRUSHES.size():
		var r := _tile("brush/"+str(i),s.tool==Session.BRUSHES[i] and not s.erasing)
		var p := r.get_center()
		var path: PackedVector2Array = s.sheet.wave(p.x-61,p.y-22,122,12,1.28)
		var tool_color: Color = s.selected
		if s.selected.get_luminance()>0.89:tool_color = AQUA
		if Session.BRUSHES[i]=="jelly":
			path = s.sheet.oval(p.x,p.y-18,42,24,-12)
			draw_colored_polygon(path.slice(0,-1),Color(tool_color,0.49))
		Pigment.paint(self,{"points":path,"width":14.0 if i==4 else 21.0,"tool":Session.BRUSHES[i],"color":tool_color,"mirror":false})
		label(Pigment.TOOL_NAMES[i],p+Vector2(0,36),28,ink)
	label("果冻笔画一圈，里面也有颜色" if s.tool=="jelly" else "笔尖粗细",Vector2(640,365),26,ink)
	for i in 4:
		var tool_color: Color = s.selected
		if s.selected.get_luminance()>0.89:tool_color = AQUA
		var width: float = Session.WIDTHS[i]
		var size_rect := _tile("size/"+str(i),is_equal_approx(width,s.width))
		var q := size_rect.get_center()
		Pigment.stroke(self,PackedVector2Array([q-Vector2(48,0),q+Vector2(48,0)]),tool_color,width)
	_button("mirror","镜像开" if s.mirror else "镜像关",VIOLET if s.mirror else HONEY,WHITE if s.mirror else ink)
	_button("surfaces","换画纸",HONEY,ink)
	_button("suggested","用推荐的笔",HONEY,ink)
	_button("use","选好了",AQUA)

func _papers() -> void:
	_caption("挑一张画纸")
	for i in 6:
		var page := Sheet.new()
		page.prepare("free",Session.PAPERS[i])
		var r := _tile("paper/"+str(i),s.paper==Session.PAPERS[i])
		var center := r.get_center()
		plate(Rect2(center-Vector2(102,69),Vector2(204,95)),page.paper_color,12,0,Color("#efdabd"),2)
		var p := center-Vector2(0,20)
		match page.scenery:
			"night":star(p,25,Sheet.GOLD)
			"pool":Pigment.stroke(self,page.wave(p.x-55,p.y,110,10,2),AQUA,8)
			"air":
				for side in [-1,0,1]:draw_circle(p+Vector2(25*side,abs(side)*7),23,WHITE)
			"field":Pigment.sticker(self,p,2,28.0,Sheet.ROSE)
			"pearl":Pigment.sticker(self,p,0,28.0,Sheet.ROSE)
			_:Pigment.dot(self,p,22,Sheet.LEMON)
		label(Pigment.PAPER_NAMES[i],center+Vector2(0,54),28,ink)

func _stickers() -> void:
	_caption("小印章")
	for i in 8:
		var rect := _tile("stamp/"+str(i),s.tool=="stamp" and s.stamp==i)
		var p := rect.get_center()
		if s.selected.get_luminance()>0.81:draw_circle(p,73.0,Sheet.LILAC)
		Pigment.sticker(self,p,i,56.0,s.selected)
	_button("my_stamps","用画册里的笔迹拼贴",VIOLET)

func _mix() -> void:
	_button("challenge","猜一猜" if challenge_id.is_empty() else "换一种",VIOLET,WHITE,27)
	if challenge_id.is_empty():
		label("调色盘",Vector2(640,150),36,ink)
	else:
		label("调出"+str(Colors.MIXES[challenge_id][0]),Vector2(604,150),32,ink,292)
		Pigment.dot(self,Vector2(776,150),27,Colors.MIXES[challenge_id][1])
	for i in 3:
		var p := Vector2(403+233*i,252)
		var hint_cup := dragging_tone>=0 and i<2 or discovery and i==2
		plate(Rect2(p-Vector2(59,59),Vector2(118,118)),WHITE,59,6,AQUA if hint_cup else HONEY,5)
		if buffer.has(i):
			Pigment.dot(self,p,47,buffer[i])
			label(Colors.COLORS[Pigment.PALETTE.find(buffer[i])].trim_suffix("。"),p+Vector2(0,86),27,ink)
		elif i==2 and buffer.size()==2:
			Pigment.dot(self,p,8+41*smoothstep(0.44,0.95,mix_time),Pigment.blend(buffer[0],buffer[1]))
			if mix_time>0.6:
				label(_mix_description()[0],p+Vector2(0,86),27,ink)
				if discovery:Rails.check(self,p,Color.WHITE if Pigment.blend(buffer[0],buffer[1]).get_luminance()<0.63 else ink)
		else:label("?" if i==2 else str(i+1),p,43,Color("#bb956d"))
		if i<2:label("+" if i==0 else "=",p+Vector2(117,0),52,ink)
	for i in Pigment.PALETTE.size():
		var r := _tile("paint/"+str(i),Pigment.PALETTE[i] in buffer.values())
		Pigment.dot(self,r.get_center(),29,Pigment.PALETTE[i])
		if give_palette_hint and str(i) in challenge_id.split("_"):
			star(r.position+Vector2(84,17),14,Sheet.GOLD)
	_button("use","用这个颜色" if buffer.size()==2 else "点两种颜色",AQUA if buffer.size()==2 else HONEY,WHITE if buffer.size()==2 else ink)
	if mix_time<0.75 and buffer.size()==2:
		var t := mix_time/0.75
		for i in 2:
			var p := Vector2(403+233*i,252)
			var drop := p.lerp(Vector2(869,252),t)+Vector2(0,(55 if i==0 else -48)*sin(t*PI))
			Pigment.dot(self,drop,17,buffer[i])
	if dragging_tone>=0 and moved:Pigment.dot(self,drag_spot,28,Pigment.PALETTE[dragging_tone])

func _challenge() -> void:
	# 猜一猜是可选的颜色实验。选到别的颜色也仍可带回画纸，不判错、不挡住课程。
	var pairs := Colors.MIXES.keys()
	challenge_step = posmod(challenge_step+1,pairs.size())
	challenge_id = pairs[challenge_step]
	buffer.clear()
	discovery = false
	give_palette_hint = false
	explore_tries = 0
	mix_time = 1.0
	var target: Array = Colors.MIXES[challenge_id]
	hub.prompt("调出"+str(target[0])+"，点喇叭听提示")
	hub.say(Colors.challenge(challenge_id))

func _add_mix(index: int, slot: int = -1) -> void:
	discovery = false
	if slot<0 and buffer.size()>=2:buffer.clear()
	if slot<0:slot = 1 if buffer.has(0) else 0
	buffer[slot] = Pigment.PALETTE[index]
	hub.fx("mix" if buffer.size()==2 else "pop")
	if buffer.size()==2:
		mix_time = 0.0 if hub.motion else 1.0
		hub.spark(Vector2(869,252),Pigment.blend(buffer[0],buffer[1]))
		var new_color: String = _mix_description()[1]
		if challenge_id.is_empty():
			hub.say(new_color)
		else:
			var actual := Colors.key(Pigment.PALETTE.find(buffer[0]),Pigment.PALETTE.find(buffer[1]))
			discovery = actual==challenge_id
			if discovery:
				hub.cheer()
				hub.sequence([new_color,Colors.TARGET_OK])
			elif buffer[0]==buffer[1]:
				# 色盘里也可能有目标色。说清两种颜料的配方，避免误报颜色不同。
				give_palette_hint = true
				hub.sequence([new_color,Colors.MIXES[challenge_id][2]])
			else:
				explore_tries += 1
				if explore_tries>=2:give_palette_hint = true
				hub.sequence([new_color,Colors.TARGET_MORE if explore_tries==1 else Colors.TARGET_HINT])
	else:
		hub.say(Colors.COLORS[index])

func _mix_description() -> Array:
	var a := Pigment.PALETTE.find(buffer[0])
	var b := Pigment.PALETTE.find(buffer[1])
	if a==b:return [Colors.COLORS[a].trim_suffix("。"),Colors.SAME]
	var key := Colors.key(a,b)
	if Colors.MIXES.has(key):return [Colors.MIXES[key][0],Colors.MIXES[key][2]]
	return ["新颜色",Colors.SURPRISE]

func _ideas() -> void:
	_caption("小小灵感盒")
	for i in 8:
		var r := _tile("idea/"+str(i),studio.active_idea==i)
		var p := r.get_center()-Vector2(0,20)
		var shell := Sheet.new()
		match i:
			0:
				shell.shape(shell.oval(p.x-3,p.y,47,26),Sheet.ORANGE,3,Sheet.EARTH)
				shell.shape(shell.pts([p.x+41,p.y,p.x+68,p.y-26,p.x+68,p.y+24]),Sheet.GOLD,3,Sheet.EARTH)
				shell.shape(shell.oval(p.x+10,p.y-22,13,32,43),Sheet.MINT,3,AQUA)
				shell.bead(p.x-24,p.y-2,6,Sheet.INK)
			1:
				shell.bead(p.x,p.y,44,Sheet.LILAC)
				shell.thread(shell.arc(p.x,p.y,74,20,180,0,-17),ROSE,8)
				shell.gleam(p.x+48,p.y-36,13,Sheet.GOLD)
			2:
				shell.thread(shell.curve([p.x,p.y-23,p.x,p.y+39,p.x+19,p.y+43]),AQUA,6)
				shell.shape(shell.arc(p.x,p.y,52,40,180,360),Sheet.ROSE,3,Sheet.RED)
				for j in [-1,1]:shell.bead(p.x+j*38,p.y+28,8,Sheet.SKY)
			3:
				for j in [-1,0,1]:
					shell.bead(p.x+j*29,p.y+absi(j)*11,36 if j==0 else 29,Sheet.SKY,false)
				shell.face(p.x,p.y+7,22,0.69)
			4:
				shell.thread(PackedVector2Array([p+Vector2(-14,-16),p+Vector2(44,41),p+Vector2(65,23)]),Sheet.ORANGE,16)
				shell.shape(shell.heart(p.x-29,p.y-23,32),Sheet.ROSE,4,Sheet.EARTH)
			5:Pigment.sticker(self,p,5,49,Sheet.GOLD)
			6:Pigment.sticker(self,p,3,52,Sheet.ROSE)
			7:
				shell.bead(p.x,p.y,49,Sheet.GOLD)
				shell.bead(p.x+17,p.y-11,42,WHITE,false)
				shell.gleam(p.x+34,p.y-2,23,Sheet.ORANGE)
		Pigment.plot(self,shell)
		label(Colors.IDEAS[i][0],p+Vector2(0,73),28,ink,163)

func _gallery() -> void:
	label(("小抽屉" if stored_away else "我的画册")+"   %d / %d"%[page_at+1,_pages()],Vector2(640,154),36,ink)
	_button("drawer","回画册" if stored_away else "小抽屉",HONEY,ink,29)
	if names.is_empty():
		Rails.album(self,Vector2(640,322))
		label("小抽屉是空的" if stored_away else "你的画会收藏在这里",Vector2(640,411),35,ink)
		label("不用的作品可以放进抽屉" if stored_away else "点小星星，收好第一幅画吧",Vector2(640,464),28,VIOLET)
	for i in 6:
		var n := page_at*6+i
		if n>=names.size():break
		var r := _tile("entry/"+str(n))
		if missing.has(n):label("读不到这张画",r.get_center(),23,ink)
	_button("prev","上一页",VIOLET,WHITE,27)
	_button("next","下一页",VIOLET,WHITE,27)
	_button("again","新画纸" if s.free else "重新画",HONEY,ink)
	_button("resume","接着画",AQUA)

func _work() -> void:
	_button("return_grid","看画册",HONEY,ink)
	label(Folios.title(selected_item.base),Vector2(613,148),34,ink,465)
	_button("export","存到相册",Color("#397dba"),WHITE,26)
	plate(Rect2(136,175,722,463),WHITE,18,5,HONEY,4)
	_button("dance","停一停" if selected_preview.party>=0.0 else "动起来",VIOLET)
	_button("play_ink","停止回放" if selected_preview.replay.playing else "看我画",ROSE)
	_button("restore","放回画册",AQUA)
	_button("continue_art","再画一版" if s.free else "回到课堂",AQUA)
	_button("paste","拼贴",Color("#397dba"))
	_button("archive","放入抽屉",HONEY,ink,26)
	_button("discard","整理这幅画",HONEY,ink,26)
	if not stored_away and not s.free:
		label("自由画室可以续画",Vector2(1011,499),24,ink,236)

func _update_print() -> void:
	print_state = postcard.state
	action_areas.erase("print_now")
	action_areas.no = Rect2(483,535,314,83)
	if print_state=="confirm":
		action_areas.no = Rect2(254,535,292,83)
		action_areas.print_now = Rect2(590,535,431,83)
		hub.prompt("请大人来帮忙")
	elif postcard.active():hub.prompt("正在保存图片")
	else:hub.prompt("回画册可以继续看画")
	queue_redraw()

func _print_dialog() -> void:
	_caption("把这幅画存到系统相册？" if print_state=="confirm" else "我的画作")
	label(Folios.title(selected_item.base),Vector2(640,241),36,VIOLET,709)
	var lines: Array
	match print_state:
		"confirm":
			lines = ["只复制选中的一张图片，原画会留在画册。","请先确认画面里没有姓名等个人信息。","设备开启相册同步时，图片可能随系统备份。"]
		"saved":
			lines = ["保存成功！","在系统相册的「小芽成长乐园」中查看。","原画仍然可以在画册里接着画。"]
		"unsupported":
			lines = ["当前设备暂时无法保存到系统相册。","需要安卓 10 或更高版本和可用的本机存储。","画册里的作品不受影响。"]
		"preparing","encoding","saving":
			lines = ["正在保存这张图片…","请稍等片刻。"]
		_:
			lines = ["这次没能保存到系统相册。","原画还在画册里。","请检查可用空间，回到画册后可以重试。"]
	for i in lines.size():
		label(lines[i],Vector2(640,319+i*64),29,ink,775)
	_button("no","先不保存" if print_state=="confirm" else "回到画册",AQUA)
	if print_state=="confirm":
		_button("print_now","松开保存" if postcard.held>=Postcard.PRESS else "请大人按住 2.5 秒保存",VIOLET,WHITE,29)
		if postcard.held>0:
			var r: Rect2 = action_areas.print_now
			draw_rect(Rect2(r.position+Vector2(37,70),Vector2((r.size.x-74)*postcard.held/Postcard.PRESS,7)),WHITE)

func _confirm() -> void:
	match mode:
		"discard":
			_caption("请大人来整理")
			label("从抽屉里彻底移除这幅画？",Vector2(640,278),37,ink)
			label("移除后不能找回。请长按红色按钮确认。",Vector2(640,366),28,ink,766)
			_button("no","留下来",AQUA)
			_button("remove","长按移除",ROSE)
			var r: Rect2 = action_areas.remove
			if held>0.0:draw_rect(Rect2(r.position+Vector2(32,69),Vector2((r.size.x-64)*held/HOLD_TIME,7)),WHITE)
		"fresh":
			_caption("换张新画纸")
			label("先把这幅收进画册，再换纸。",Vector2(640,301),37,ink)
			label("原来的画可以在自由画室接着画。",Vector2(640,376),28,ink)
			_button("no","接着画",HONEY,ink)
			_button("confirm","收好，再换纸",AQUA)
		"warning":
			_caption("草稿已保存")
			label("画册还没收好这幅画。",Vector2(640,296),35,ink,799)
			label("领完星星，回到这一课还能接着画。",Vector2(640,375),28,ink)
			_button("no","回到画室",HONEY,ink)
			_button("confirm","先领星星",AQUA)
		"unsaved":
			_caption("这幅画还没保存")
			label("请大人帮忙腾出储存空间。",Vector2(640,296),35,ink,799)
			label("先别关闭画室，腾出空间后再试一次。",Vector2(640,375),28,ink)
			_button("no","接着画",HONEY,ink)
			_button("confirm","重试保存",AQUA)
