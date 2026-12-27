extends RefCounted
## 只有手势、触点反馈和普通字形走二维层。关动态后同时保留起点、落点和方向。
const L=preload("res://math/coach/layout.gd")
const B=preload("res://math/coach/bench.gd")
const SUN:=Color("#ffc034")
const HONEY:=Color("#bd6237")
const ICE:=Color("#fff9e7")
const INK:=Color("#175967")
const SEEN:=Color("#19b59e")

func _ring(g,at:Vector2,r:float,hue:Color) -> void:
	g.draw_arc(at,r,0,TAU,48,ICE,9,true)
	g.draw_arc(at,r,0,TAU,48,hue,4.6,true)

func _glove(g,p:Vector2) -> void:
	# 手指尖才是准确触点。靠近下边界时把手掌翻到上面。
	var side:=-1 if p.x>1120 else 1
	var down:=-1 if p.y>622 else 1
	var hand:=p+Vector2(side*19,down*36)
	var joints:=[p,p+Vector2(13*side,14*down),p+Vector2(26*side,19*down),p+Vector2(37*side,24*down),p+Vector2(-8*side,31*down)]
	for line in [true,false]:
		var hue:=INK if line else ICE
		var width:=17 if line else 10
		for i in joints.size():
			var stop:Vector2=joints[i]
			g.draw_line(hand,stop,hue,width,true)
			g.draw_circle(stop,width*.5,hue)
		g.draw_circle(hand,22 if line else 18,hue)
	g.draw_circle(hand,7,SUN)

func _trail(g,a:Vector2,b:Vector2,u:float) -> void:
	var dist:=a.distance_to(b)
	if dist>52:
		_ring(g,a,34,SEEN)
		var dir:=a.direction_to(b)
		for n in range(51,int(dist)-34,24):
			var here:=a+dir*n
			g.draw_circle(here,6.4,INK)
			g.draw_circle(here,4.1,ICE)
		for s in [-1,1]:
			var tip:=b-dir*39
			g.draw_line(tip,tip-dir.rotated(s*.62)*19,ICE,10,true)
			g.draw_line(tip,tip-dir.rotated(s*.62)*19,INK,4,true)
	_ring(g,b,28+4*sin(u*PI),SUN)
	_glove(g,a.lerp(b,u))

func draw(g) -> void:
	var layout:L=g.place
	if g.since_copy>0:
		var where:=layout.point(g.plan.act.y)
		_ring(g,where,38,SEEN)
	if g.wrong_time>0 and g.wrong>=0:_ring(g,layout.point(g.wrong),43,HONEY)
	if g.selected>=0:
		_ring(g,layout.point(g.selected),57 if g.selected>=L.TRAY else 43,SUN)
	if g.pressed!=L.EMPTY and not g.moved:
		var pressed:=layout.point(g.pressed)
		if g.bench.world==B.CLOCK and g.pressed==0 and g.origin.y>525:pressed=L.SPRING
		_ring(g,pressed,42,SUN)
	if g.moved and g.pressed!=L.EMPTY:
		var idx:=layout.cell(g.finger,22)
		if idx>=0 and g._draggable(g.pressed):_ring(g,layout.point(idx),46,SUN)
	if g.tip_time<=0 or g.tip.is_empty() or g.pressed!=L.EMPTY:return
	var t:=1.0
	if g.motion:t=smoothstep(.12,.82,fmod(3.8-g.tip_time,1.9)/1.9)
	_trail(g,g.tip[0],g.tip[1],t)
