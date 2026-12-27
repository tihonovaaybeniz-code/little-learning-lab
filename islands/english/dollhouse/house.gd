extends "res://english/activity.gd"
## 一次只发出一个真实的生活请求。操作可用拖放或前后两次轻点完成，也可以停下来听单词。
const Story:=preload("res://english/dollhouse/script.gd")
const Journal:=preload("res://english/dollhouse/journal.gd")
const Plan:=preload("res://english/dollhouse/plan.gd")
const CONTROLS:={
	"back":Rect2(21,113,130,76),"day":Rect2(164,113,143,76),
	"caption":Rect2(322,104,636,92),"mode":Rect2(974,113,149,76),"help":Rect2(1140,113,116,76),
	"undo":Rect2(16,383,100,91),"reset":Rect2(1164,383,100,91),
	"prior":Rect2(13,608,120,87),"next":Rect2(1147,608,120,87)
}
const START_TAB:=Vector2(201,653)
const OFFSET:=125.5
const ROOM_COUNT:=8
const PREVIEW_TIME:=0.62
const DRAG_MIN:=23.0
# 复听栏右上角「课堂老朋友」小星标位置，纯 2D 叠加不扰动 3D 视口休眠。
const FAMILIAR_STAR:=Vector2(944,114)
const FAMILIAR_ALIAS:={
	"flowers":"flower","toast":"bread",
	"yellow_seed":"yellow","blue_seed":"blue","red_seed":"red",
}
const ACTION_FAMILIAR:={
	"water_on":"water","water_off":"water","hands":"hands",
	"toast":"bread","serve_toast":"bread","add_berry":"strawberry",
	"add_apple":"apple","bag_apple":"apple","pack_apple":"apple",
	"pour_milk":"milk","drink":"milk","pour_juice":"juice",
	"seed_yellow":"yellow","seed_blue":"blue","seed_red":"red",
	"bloom":"flower","pick_flower":"flower",
	"paint_car":"car","gift_car":"car","paint_plane":"plane","gift_plane":"plane","gift_train":"train",
	"drum_bunny":"drum","music":"drum","teddy_bed":"teddy","bear_hug":"teddy",
}
var journal:=Journal.new()
var plan:=Plan.new()
var view
var caption:Dictionary={}
var lines:={}
var selected:=""
var held_key:=""
var via_button:=""
var sliding:=false
var preview:=false
var action:=""
var tapped:=""
var response:=false
var assist:=false
var secret_open:=false
var clock:=0.0
var idle:=0.0
var pulse_age:=2.0
var timer:=0.0
var closing:=false
var disposed:=false
var source_point:=Vector2.ZERO
var secret_age:=0.0
var familiar_word:=""
var familiar_age:=0.0
var wrong_taps:=0

func enter(presentation=null) -> void:
	view=presentation
	journal.open()
	_switch(journal.room,journal.day,false,Story.GUIDE.start)

static func tab_center(i:int) -> Vector2:
	return START_TAB+Vector2.RIGHT*OFFSET*i

func _switch(n:int,d:int,explore:bool,guide:String="") -> void:
	cancel()
	selected=""
	assist=false
	wrong_taps=0
	secret_open=false
	action=""
	tapped=""
	response=false
	pulse_age=2
	closing=false
	familiar_word=""
	familiar_age=0.0
	plan.enter(journal,n,d,explore)
	_title()
	var opening:=[]
	if not guide.is_empty():opening.append(guide)
	if explore:
		if guide.is_empty():opening.append(Story.GUIDE.free)
		opening.append(Story.word(plan.pal))
	else:
		if guide.is_empty() or plan.finished():opening.append(Story.opening(plan.room,plan.day))
		if not plan.finished():opening.append(_request_line())
	_play(opening)
	if view!=null:view.build(self)

func _title() -> void:
	var title:String=plan.spec[1]+" · "+("自由玩" if plan.free_mode else Story.DAYS[plan.day][0])
	if plan.free_mode:g.hub.prompt(title)
	else:g.hub.prompt(title,mini(plan.completed()+1,plan.path.size()),plan.path.size())

func _request_line() -> Dictionary:
	return Story.speech(plan.room,plan.wanted())

func _play(sequence:Array) -> void:
	lines.clear()
	var keys:=[]
	for entry in sequence:
		if entry is String:
			keys.append(entry)
		else:
			caption=entry
			lines[entry.key]=entry
			keys.append(entry.key)
	idle=0
	if muted() and not plan.wanted().is_empty():assist=true
	g.play(keys)

func sync_voice(replay:bool) -> void:
	if muted():
		if not plan.wanted().is_empty():assist=true
	elif replay:
		# 已做完的动作先听回应，未动手就重听当前请求，不重新布置房间。
		if response:timer=0
		_play([caption if response or plan.wanted().is_empty() else _request_line()])

func echo_line() -> Dictionary:
	var now:String=g.hub.current_voice() if g.hub.has_method("current_voice") else ""
	return lines.get(now,caption)

func cue() -> Array:
	idle=0
	response=false
	if not plan.free_mode and not plan.finished():
		assist=true
		caption=_request_line()
	lines={caption.key:caption}
	return [caption.key]

func cancel() -> void:
	super.cancel()
	held_key=""
	via_button=""
	sliding=false
	preview=false

func previous() -> bool:
	# 电台确认进度已保存或家长明确放弃后，再释放小屋。
	if g.radio!=null and g.radio.has_method("close_house"):g.radio.close_house()
	else:leave()
	return true

func leave() -> void:
	if disposed:return
	disposed=true
	cancel()
	journal.save()
	if view!=null:
		view.dispose()
		view=null

func _preview(dt:float) -> void:
	if sliding or preview or held_key in ["","secret"] or travelled>=32:return
	if held_seconds(dt)<PREVIEW_TIME:return
	# 闹钟、水龙头等直接操作的东西也能长按听词，听完仍可顺手拖走物品。
	preview=true
	_hear(held_key)

func tick(dt:float) -> void:
	if disposed:return
	if g.motion:
		clock+=dt
		if not familiar_word.is_empty():familiar_age+=dt
	pulse_age+=dt
	secret_age+=dt
	timer+=dt
	if held<0:
		# 引导和开场问候较长，等最后一个词播放完再给孩子完整的思考时间。
		if g.hub.speaking():idle=0
		else:idle+=dt
	else:_preview(dt)
	# 暂停、回声话筒或系统中断时由主控停止 tick，重返后从手上的这一步继续。
	if response and held<0 and timer>=1.35 and (not g.hub.speaking() or timer>=8.5):
		response=false
		if not plan.free_mode:
			if not plan.finished():
				familiar_word=""
				familiar_age=0.0
				_play([_request_line()])
			elif plan.room==ROOM_COUNT-1 and not closing:
				closing=true
				_play([Story.GUIDE.done,caption])
	elif not response and not assist and held<0 and idle>=6.6 and not g.hub.speaking() and not plan.wanted().is_empty():
		assist=true
		var reminder:=[]
		if plan.request()[1]!="":reminder.append(Story.GUIDE.move)
		reminder.append(_request_line())
		_play(reminder)
	if view!=null:view.tick(self,dt)

func _control(p:Vector2) -> String:
	for button in CONTROLS:
		if CONTROLS[button].grow(5).has_point(p):return button
	for i in ROOM_COUNT:
		if g.rect(tab_center(i),Vector2(120,102)).has_point(p):return "room_"+str(i)
	return ""

func _nav(button:String) -> void:
	g.hub.fx("book")
	match button:
		"back":previous()
		"day":_switch(0,plan.day+1,plan.free_mode,Story.GUIDE.tomorrow)
		"mode":_switch(plan.room,plan.day,not plan.free_mode,Story.GUIDE.resume if plan.free_mode else "")
		"help":
			g.notebook.bilingual=not g.notebook.bilingual
			g.notebook.dirty=true
			g.notebook.save()
		"caption":
			if response:timer=0
			var current:=echo_line()
			var again:=[current]
			# 点读正在讲的开场问候时，保留原队列里还没说出口的请求。
			if not plan.wanted().is_empty():
				var request:=_request_line()
				if request.key!=current.key and lines.has(request.key):again.append(request)
			_play(again)
		"prior":_switch(plan.room-1,plan.day,plan.free_mode)
		"next":
			if plan.room==ROOM_COUNT-1:_switch(0,plan.day+1,plan.free_mode,Story.GUIDE.tomorrow)
			else:_switch(plan.room+1,plan.day,plan.free_mode)
		"undo","reset":
			if button=="reset":plan.reset()
			elif not plan.undo():
				g.play(cue())
				return
			_after_edit()
		_:
			if button.begins_with("room_"):
				var target:=int(button.get_slice("_",1))
				# 点当前房间只复听，不清除刚刚重玩或挪动物件前的撤销记录。
				if target==plan.room:g.play(cue())
				else:_switch(target,plan.day,plan.free_mode)

func _after_edit(listen_to:String="") -> void:
	response=false
	closing=false
	selected=""
	action=""
	tapped=""
	pulse_age=2
	assist=false
	wrong_taps=0
	familiar_word=""
	familiar_age=0.0
	_title()
	if listen_to!="":_hear(listen_to)
	elif not plan.wanted().is_empty():_play([_request_line()])
	else:_play([Story.opening(plan.room,plan.day)])
	if view!=null:view.build(self)

func _is_mastered_word(key:String) -> bool:
	if key.is_empty() or g==null or g.notebook==null:return false
	var marks=g.notebook.get("marks")
	if not marks is Dictionary or not marks.has(key):return false
	var row=marks[key]
	return row is Array and not row.is_empty() and int(row[0])>=1

func _resolve_familiar(candidates:Array) -> String:
	for raw in candidates:
		var token:String=String(raw)
		if token.is_empty():continue
		if _is_mastered_word(token):return token
		var mapped:String=String(FAMILIAR_ALIAS.get(token,""))
		if not mapped.is_empty() and _is_mastered_word(mapped):return mapped
	return ""

func _refresh_familiar(candidates:Array) -> void:
	familiar_word=_resolve_familiar(candidates)
	familiar_age=0.0

func familiar_badge() -> Dictionary:
	if disposed or familiar_word.is_empty():return {}
	return {
		"active":true,
		"word":familiar_word,
		"center":FAMILIAR_STAR,
		"motion":bool(g.motion) if g!=null else false,
	}

func _perform(code:String,start_at:Vector2) -> bool:
	if code.is_empty():return false
	var row:Array=Story.ACTIONS[code]
	var first:String=row[0]
	var dest:String=row[1]
	var before_word:String=plan.word_id(first) if plan.objects.has(first) else first
	var end_point:=plan.point(dest if dest!="" else first)
	source_point=start_at
	var reverse:bool=plan.free_mode and code in plan.OPENING and plan.has(code)
	if not plan.perform(code):return false
	selected=""
	tapped=first
	action=code
	timer=0
	pulse_age=0
	assist=false
	wrong_taps=0
	response=true
	var candidates:Array=[before_word,first]
	if ACTION_FAMILIAR.has(code):candidates.append(ACTION_FAMILIAR[code])
	if code=="play_toy":candidates.append(plan.toy)
	_refresh_familiar(candidates)
	_title()
	# 自由玩时再次拉窗帘是在关窗，不能再说“我能看见外面了”。
	_play([Story.word(plan.word_id(first)) if reverse else Story.speech(plan.room,code,true)])
	g.hub.fx(_effect(code,not dest.is_empty()))
	g.hub.spark(end_point,g.GOLD)
	if plan.finished():g.hub.cheer()
	if view!=null:view.build(self)
	return true

func _effect(code:String,placing:bool) -> String:
	match code:
		"pillow","fold","slippers","cover","tuck_in","hat","coat","bow","shoes","dry","dry_duck":return "cloth"
		"water_on","float","rinse_duck":return "splash"
		"hands","soap_duck":return "bubble"
		"pour_milk","pour_juice","water_seed":return "pour"
		"bag_apple","bag_gift","pack_apple","pack_carrot","pick_flower":return "basket"
		"sticker":return "peel"
		"wind","play_toy":return "toy"
		"gift_car","gift_plane","gift_train":return "tidy"
		"give_gift":return "paper"
		"paint_car","paint_plane":return "paint"
		"read":return "page"
	return "snap" if placing else "pop"

func _hear(key:String,count_miss:bool=false) -> void:
	# 回应时抢先点读别的物件，等词念完仍要接上下一步请求。
	response=response and not plan.wanted().is_empty()
	if response:timer=0
	tapped=key
	action=""
	pulse_age=0
	var active_story:bool=not plan.free_mode and not plan.wanted().is_empty()
	if not active_story:
		assist=false
	elif count_miss and key!="secret":
		if key==plan.request()[0]:wrong_taps=0
		else:
			wrong_taps+=1
			if wrong_taps>=2:assist=true
	g.hub.fx("tap")
	if key=="secret":
		secret_age=0
		secret_open=not secret_open
		var article:=Story.word(plan.sidekick)
		if secret_open:
			var discovered:=journal.finds.has(plan.chapter)
			journal.discover(plan.room)
			g.hub.spark(plan.point(key),g.GOLD)
			if not discovered:_play([Story.GUIDE.secret,article])
			else:_play([article])
		else:_play([article])
		if view!=null:view.build(self)
		_refresh_familiar([plan.sidekick])
	else:
		var spoken_word:String=plan.word_id(key)
		_refresh_familiar([spoken_word,key])
		_play([Story.word(spoken_word)])

func _press(key:String,p:Vector2) -> void:
	if not selected.is_empty():
		var attempt:=plan.action_for(selected,key)
		if _perform(attempt,plan.point(selected)):return
		if selected!=key:
			var local_target:=plan.destination(selected,p)
			if not local_target.is_empty() and _perform(plan.action_for(selected,local_target),plan.point(selected)):return
		# 同一玩具再点一下也能递到目的地。手眼协调还在发展的孩子不用精确拖动。
		if selected==key and not plan.wanted().is_empty() and plan.request()[0]==key:
			if _perform(plan.wanted(),plan.point(key)):return
		if selected==key and plan.free_mode:
			selected=""
			_hear(key)
			return
		selected=""
	if _perform(plan.action_for(key,""),plan.point(key)):return
	if not plan.free_mode and _perform(plan.touch_through(key),plan.point(key)):return
	if plan.free_mode and plan.detach(key):
		_after_edit("bench" if key=="box" else key)
		return
	if plan.can_carry(key):selected=key
	_hear(key,not plan.free_mode)

func touch(kind:String,p:Vector2) -> void:
	if disposed:return
	if kind=="down":
		if held>=0:cancel()
		start_timed(0,p)
		idle=0
		via_button=_control(p)
		held_key=plan.hit(p) if via_button.is_empty() else ""
		return
	if held<0:return
	if kind=="move":
		travelled=maxf(travelled,origin.distance_to(p))
		finger=p
		# 幼儿按住时会小幅抖动，按最大位移判断拖动，避免把抖动的累计路程解释为挪动。
		if held_key!="" and plan.can_carry(held_key) and origin.distance_to(p)>=DRAG_MIN:sliding=true
		return
	if kind!="up":return
	var origin_key:=held_key
	var command:=via_button
	var start_point:=origin
	var distance:=start_point.distance_to(p)
	var carried:=origin_key!="" and plan.can_carry(origin_key) and (sliding or distance>=DRAG_MIN)
	travelled=maxf(travelled,distance)
	if not carried:_preview(0)
	var listened:=preview
	cancel()
	if command!="":
		if _control(p)==command:_nav(command)
		return
	if origin_key=="":
		if distance<45:selected=""
		return
	if listened and not carried:return
	if _control(p)!="" or p.y<197 or p.y>=602:return
	if carried:
		var landing:=plan.destination(origin_key,p)
		if landing!="" and _perform(plan.action_for(origin_key,landing),p):return
		# 指尖略滑出目标也能完成点读。自由模式允许把物品摆在地板或木架上。
		if distance>50 and plan.rearrange(origin_key,p):
			selected=""
			_hear(origin_key)
			if view!=null:view.build(self)
			return
		if distance>72:
			selected=origin_key
			_hear(origin_key)
			assist=true
			return
	if not listened and (distance<=80 or plan.hit(p)==origin_key):_press(origin_key,p)

func _draw_familiar_star() -> void:
	if familiar_word.is_empty() or g==null or not g.has_method("star"):return
	var c:=FAMILIAR_STAR
	var pop:float=1.0+0.18*sin(minf(familiar_age/0.45,1.0)*PI) if g.motion else 1.0
	if g.motion and familiar_age<0.9:
		var ring_r:float=24.0+16.0*(familiar_age/0.9)
		g.draw_arc(c,ring_r,0,TAU,28,Color(g.GOLD,0.75*(1.0-familiar_age/0.9)),3.5,true)
	g.draw_circle(c,22.0*pop,Color("fffdf5f2"),true,-1,true)
	g.draw_arc(c,22.0*pop,0,TAU,32,g.GOLD,3.4,true)
	g.star(c,13.5*pop,g.GOLD)
	g.star(c+Vector2(-15.0,-14.0),5.2,Color("ffe268"))
	g.star(c+Vector2(16.0,12.0),4.6,Color("ffe268"))

func paint() -> void:
	if view!=null and not disposed:
		view.paint(self)
		_draw_familiar_star()
