extends "res://english/tales/scenery.gd"
## 画面提示只用机关上的光点、小手和短轨迹。已完成时撤去全部提示，孩子仍能点听。
const Moves := preload("res://english/tales/moves.gd")
const GUIDE := Color("168d90")
const BRIGHT := Color("ffb12c")

func paint(items:Array) -> void:
	scenery()
	for item in items:
		pose(item)
	foreground()

func foreground() -> void:
	reset()
	if g.echo_time > 0:
		_echo_mark()
	if not g.finished():
		_guide()
	reset()

func _guide() -> void:
	var choices:Array = g.choices()
	if choices.is_empty():
		return
	var demo := 0.0
	var show:bool = g.guide_left > 0 or g.idle >= 4.0 and fposmod(g.idle-4.0,7.0) < 2.4
	if g.guide_left > 0:
		demo = (2.8-g.guide_left)/2.8
	elif show:
		demo = fposmod(g.idle-4.0,7.0)/2.4
	var index:int = g.grab if g.grab >= 0 else choices[0]
	var a:Dictionary = g.actions[index]
	var pulse := .5+.5*sin(g.clock*3.4)
	for i in choices:
		if i in g.staged:
			continue
		var mark:Dictionary = g.actions[i]
		if g.grab < 0:
			_focus(mark.a,mark.r,pulse,show)
			if mark.kind == "join":
				_focus(mark.b,mark.r,pulse,show)
	if a.kind in Moves.MOVABLE and (show or g.grab >= 0):
		_trail(a)
	if show and g.grab < 0:
		var t := smoothstep(.14,.78,demo)
		var where:Vector2 = a.a
		match a.kind:
			"carry","lift","path":
				where = Moves.arc(a,t)
			"join":
				where = a.a.lerp(a.b,.42*t)
			"shake":
				where.x += 32*sin(t*TAU*2)
			"spin":
				where += Vector2.from_angle(t*TAU*1.4)*40
			"sweep":
				where = a.a.lerp(g.actions[choices[-1]].a,t)
			_:
				where.y += 8*cos(t*TAU*2)
		if not g.host.motion:
			where = a.a
		_hand_hint(where)

func _focus(p:Vector2,r:float,pulse:float,strong:bool) -> void:
	var radius := clampf(r*.85,45,86)
	radius = minf(radius,minf(p.y-175,501-p.y))
	var angle := .08*sin(g.clock*2.2)
	var size := (3.5 if strong else 2.0)+.8*pulse
	for i in 3:
		var start := -PI*.67+i*TAU/3+angle
		var finish := start+(.84 if strong else .55)
		arc(p.x,p.y,radius,start,finish,size+3.3,Color("fffdf3ed"))
		arc(p.x,p.y,radius,start,finish,size,GUIDE if strong else BRIGHT)
	var point := p+Vector2.from_angle(-.72+angle)*radius
	star(point.x,point.y,9+3*pulse,IVORY)
	star(point.x,point.y,6+3*pulse,HONEY)

func _trail(a:Dictionary) -> void:
	var end:Vector2 = a.a.lerp(a.b,.5) if a.kind == "join" else a.b
	var steps := clampi(ceili(a.a.distance_to(end)/23.0),4,23)
	for i in range(1,steps):
		var t := i/float(steps)
		var p := Moves.arc(a,t*.5 if a.kind == "join" else t)
		dot(p.x,p.y,5.3,IVORY)
		dot(p.x,p.y,3.5,GUIDE)
	arc(end.x,end.y,28,0,TAU,7,IVORY)
	arc(end.x,end.y,28,0,TAU,3,GUIDE)
	star(end.x,end.y,14,GOLD)

func _hand_hint(p:Vector2) -> void:
	var pos := p.clamp(Vector2(194,177),Vector2(1080,425))
	reset(pos,96,-.25)
	stroke(0,7,0,35,19,GUIDE)
	oval(9,41,25,22,GUIDE)
	stroke(26,25,31,45,16,GUIDE)
	stroke(0,7,0,35,13,IVORY)
	oval(9,41,22,19,IVORY)
	stroke(26,25,31,45,11,IVORY)
	stroke(-15,33,0,47,13,IVORY)
	rect(15,60,41,16,6,LAGOON)
	star(15,59,7,GOLD)
	reset()

func _echo_mark() -> void:
	var p:Vector2 = g.echo_pos
	var t:float = 1.0-g.echo_time/.55 if g.host.motion else .45
	var radius := minf(27+t*21,minf(minf(p.x-164,1116-p.x),minf(p.y-170,505-p.y)))
	if radius < 3:
		return
	arc(p.x,p.y,radius,0,TAU,3,Color(GUIDE,1.0-t))
