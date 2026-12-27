extends "res://english/activity.gd"
## 第一遍只负责把声音与事物连起来。孩子可以先打开任何尚未发现的盒子，不必猜。
var dots:Array=[]
var visible:Array=[]
var lens:=Vector2(180,368)
var discovery:=true
var reveal_letters:=false
var hunting:=false
var _replay:=""
var _silent_left:=0.0

func _end_replay() -> void:
	if _replay.is_empty():return
	_replay=""
	_silent_left=0
	g.last_english=g.word(g.focus)

func cancel() -> void:
	super.cancel()
	_end_replay()

func tick(dt:float) -> void:
	if _replay.is_empty():return
	if g.hub.speaking():
		_silent_left=0
		return
	_silent_left-=dt
	if _silent_left<=0:_end_replay()

func is_waiting() -> bool:
	return not _replay.is_empty()

# 开盒与找卡指示轻点目标；放大镜寻物从当前镜心滑向目标，已在目标上时指示轻点确认。
func demo_spec() -> Dictionary:
	if g.locked or not _replay.is_empty():return {}
	var idx:int=visible.find(g.focus)
	if idx<0 or idx>=dots.size():return {}
	var c:Vector2=dots[idx]
	if discovery:
		var tip:Vector2=c+Vector2(0,20 if reveal_letters else 36)
		var offset:Vector2=Vector2(82 if c.x<900.0 else -82,58)
		return {"kind":"tap","action":"pick_letter" if reveal_letters else "open_box","from":tip+offset,"to":tip,"target":g.focus}
	if hunting:
		if lens.distance_to(c)>64.0:
			return {"kind":"drag","action":"move_lens","from":lens,"to":c,"target":g.focus}
		var offset:Vector2=Vector2(82 if c.x<960.0 else -82,58)
		return {"kind":"tap","action":"move_lens","from":c+offset,"to":c,"target":g.focus}
	var offset:Vector2=Vector2(86 if c.x<960.0 else -86,62)
	return {"kind":"tap","action":"find_card","from":c+offset,"to":c+Vector2(0,10),"target":g.focus}

func begin() -> void:
	cancel()
	dots.clear()
	discovery=g.mode in ["open","alpha"]
	reveal_letters=g.mode=="alpha"
	hunting=g.mode=="hunt"
	if discovery:
		visible=g.words.duplicate()
		for i in visible.size():
			dots.append(place(i,visible.size(),410,354))
	elif hunting:
		# 探索完的物品保留在场地，下一轮改变目标，不挪走刚认识的朋友。
		if g.index==0:
			visible=g.words.duplicate()
			g.shuffle(visible)
		for i in visible.size():
			if visible.size()<=3:
				dots.append(place(i,visible.size(),405+cos(i*3.1)*45,315))
			else:
				dots.append(place(i%3,3,327+213*floori(i/3.0),314)+Vector2(32 if i<3 else -36,0))
	else:
		visible=g.alternatives(g.words)
		for i in visible.size():
			dots.append(place(i,visible.size(),424,336))

func cue() -> Array:
	if discovery:
		_end_replay()
		return [g.word(g.focus)]
	return [_search_target()]

func _search_target() -> String:
	# 玩具的例句是收纳指令，放大镜只要寻找物件。标题、首播、求助和纠错共用这个目标。
	return g.word(g.focus) if hunting and g.topic=="toys" else g.sentence(g.focus)

func _response(key:String) -> Array:
	return [key,g.word(g.example(key))] if reveal_letters else [g.word(key),g.sentence(key)]

func box_token() -> String:
	return _replay if not _replay.is_empty() else g.focus

func box_title() -> String:
	var token:=box_token()
	if not reveal_letters:return g.sentence(token) if g.locked else g.word(token)
	var title:=token+"   "+token.to_lower()
	if g.locked or not _replay.is_empty():title+="     "+g.word(g.example(token))
	return title

func box_echo() -> String:
	# 播音结束后，播放器仍可能保留上一句的键。回声应当随高亮回到当前目标。
	if not _replay.is_empty() and g.hub.speaking() and g.hub.has_method("current_voice"):
		var heard:String=g.hub.current_voice()
		if heard in _response(_replay):return heard
	return g.word(box_token())

func touch(kind:String,p:Vector2) -> void:
	match kind:
		"down":
			_end_replay()
			var item:=near(dots,p,148 if discovery else 133)
			if hunting:lens=_limit(p)
			start(item,p)
		"move":
			move(p)
			if hunting:lens=_limit(p)
		"up":
			var item:=near(dots,p,164 if discovery else 145 if not hunting else 121)
			if not hunting and held<0 and item<0 and p.y<238:
				g.hint()
			if item<0 and not hunting and held>=0 and p.distance_to(origin)<90:item=held
			cancel()
			if item<0:return
			var key:String=visible[item]
			if discovery:
				var chosen:int=g.order.find(key)
				if chosen<g.index:
					# 复听只切换临时高亮，不改待完成题目。无声时也给孩子留出辨认时间。
					_replay=key
					g.play(_response(key))
					_silent_left=0.0 if g.hub.speaking() else 1.2
					return
				# 当前这轮选择的物件先讲，其余顺延，不增加重复完成数。
				g.order[chosen]=g.focus
				g.order[g.index]=key
				g.focus=key
				g.accept(dots[item],_response(key),1.8)
			elif key==g.focus:
				lens=dots[item]
				g.accept(dots[item],[g.word(key)])
			else:
				g.nudge(dots[item],key)

func _limit(p:Vector2) -> Vector2:
	return p.clamp(Vector2(88,184),Vector2(1150,586))

func paint() -> void:
	if discovery:
		_boxes()
	else:
		_search()

func _boxes() -> void:
	var target:=box_token()
	var wide:bool=g.locked or not _replay.is_empty()
	g.bubble(box_title(),Vector2(640,163),564 if wide else 360,80,g.JADE if g.locked else g.OCEAN,43)
	for i in visible.size():
		var token:String=visible[i]
		var selected:bool=token==target
		var opened:bool=g.order.find(token)<g.index or (selected and g.locked)
		var lift:float=g.fraction() if selected and g.locked else 1.0 if opened else 0.0
		var c:Vector2=dots[i]
		var tint:Color=[g.CORAL,g.JADE,g.GRAPE][i]
		var heart:Vector2=c+Vector2(0,40-110*lift)
		var edge:Vector2=c+Vector2(0,83)
		g.shadow(c+Vector2(0,162),310)
		if not opened:
			g.plate(g.rect(c+Vector2(0,17),Vector2(254,264)),tint.lightened(0.72),92,10,tint,6)
			g.plate(g.rect(c+Vector2(0,17),Vector2(215,238)),tint.lightened(0.88),86,0,Color.WHITE,3)
		if selected and not g.locked:
			g.halo(c,139)
		# 可先看到礼物轮廓，再听到名称；开盒后保留词图便于主动回听。
		var wobble:float=(3+g.pulse()*5) if selected and not opened else 0
		var hero_size:=156+34*lift
		if selected and g.locked:hero_size+=g.bounce()*22
		if not opened and reveal_letters:
			g.label(token,c-Vector2(0,wobble+39),102,tint,162)
		else:
			g.thing(g.example(token),heart-Vector2(0,75*(1-lift)+wobble),hero_size)
		if opened:
			if reveal_letters:g.label(token+" "+token.to_lower(),c+Vector2(0,27),38,g.ink,128)
			g.pill(g.rect(edge,Vector2(253,70)),g.word(g.example(token)),tint,34)
			g.star(edge+Vector2(108,-31),22,Color("ffe271"))
			if not reveal_letters:g.bubble(g.meaning(token),c+Vector2(0,166),190,59,tint,28)
		else:
			g.plate(g.rect(edge,Vector2(276,91)),tint,24,8,Color.WHITE,4)
			g.plate(g.rect(edge+Vector2(0,-38),Vector2(292,43)),tint.lightened(0.16),19,6,Color.WHITE,3)
			g.plate(g.rect(edge,Vector2(53,89)),Color("ffd976"),9,0,Color("fff3bf"),3)
			g.star(edge,22,Color("fff3ad"))

func _search() -> void:
	g.bubble(_search_target(),Vector2(640,160),570,79,g.OCEAN,40)
	for i in dots.size():
		var c:Vector2=dots[i]
		var k:String=visible[i]
		var win:bool=g.locked and k==g.focus
		var featured:bool=hunting and lens.distance_to(c)<94
		var size:=140.0 if hunting else 191.0
		var h:float=8.0*sin(g.clock*1.8+i*1.1)+g.bounce()*23.0 if win else 4.0*sin(g.clock*2+i)
		if not g.motion:h=0
		var pos:=c+Vector2.UP*h
		g.shadow(c+Vector2.DOWN*(size*0.48),size*1.24)
		if hunting:
			# 花园用叶片搭小窝，森林和玩具店用柔软坐垫。
			if g.topic=="garden":
				g.thing("leaf",c+Vector2(0,35),135)
			else:
				g.oval(c+Vector2(0,51),Vector2(98,35),Color("fff0b5e6"))
		else:
			g.plate(g.rect(c+Vector2(0,27),Vector2(260,282)),Color("fff6e1"),84,11,g.JADE if win else Color.WHITE,5)
		if win or (g.assist() and g.focus==k):g.halo(c,size*0.61)
		g.thing(k,pos,size*(1.17 if featured or win else 1.0))
		if win:g.pill(g.rect(c+Vector2.DOWN*(size*0.58),Vector2(200,62)),g.word(k),g.JADE,32)
	if hunting and not g.locked:
		var c:Vector2=lens
		g.draw_line(c+Vector2(54,56),c+Vector2(105,107),g.ink,26,true)
		g.draw_line(c+Vector2(54,54),c+Vector2(107,107),g.CORAL,19,true)
		g.draw_circle(c,77,Color("e4fbff30"),true,-1,true)
		g.draw_arc(c,82,0.0,TAU,54,g.ink,18,true)
		g.draw_arc(c,82,0.0,TAU,54,g.GOLD,11,true)
		g.draw_arc(c,63,3.62,4.5,16,Color.WHITE,7,true)
