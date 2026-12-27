extends RefCounted
## 牌面与托盘共用图案。即使不认字、不听声音，也能靠长耳朵、鱼尾和星角辨认动作。
const INK := Color("#573E45")
const PAPER := Color("#FFFDF2")
const SUN := Color("#FFBE31")
const ROSE := Color("#F16A80")
const SEA := Color("#1AABA8")
const GRAPE := Color("#896BD2")
const COLORS := [ROSE,SEA,GRAPE]
const PASTELS := [Color("#FFE0DE"),Color("#D1F8EE"),Color("#EDE4FF")]

func line(s,points:Array,color:Color,width:float) -> void:
	s.draw_polyline(PackedVector2Array(points),color,width,true)
	for p in points:
		s.draw_circle(p,width*0.5,color,true,-1,true)

func dot(s,p:Vector2,r:float,tint:Color) -> void:
	s.draw_circle(p,r,tint,true,-1,true)

func _poly(s,points:Array,tint:Color) -> void:
	s.draw_colored_polygon(PackedVector2Array(points),tint)

func symbol(s,id:int,p:Vector2,k:float=1.0) -> void:
	match id:
		0:_bunny(s,p,k)
		1:_fish(s,p,k)
		2:_star(s,p,k)

func _face(s,p:Vector2,k:float) -> void:
	for side in [-1,1]:
		dot(s,p+Vector2(7*side,0)*k,2.65*k,INK)
		dot(s,p+Vector2(10*side,4.5)*k,2.1*k,Color("#FA9DAC"))
	s.draw_arc(p+Vector2(0,2)*k,3.2*k,0.18,PI-0.18,10,INK,2*k,true)

func _bunny(s,p:Vector2,k:float) -> void:
	var outline := Color("#DB506A")
	for side in [-1,1]:
		var ear := [p+Vector2(7*side,-5)*k,p+Vector2(12*side,-24)*k]
		line(s,ear,outline,16*k)
		line(s,ear,PAPER,10*k)
		line(s,ear,Color("#FFA4AA"),4.5*k)
		line(s,[p+Vector2(25*side,10)*k,p+Vector2(28*side,1)*k],outline,3.0*k)
		line(s,[p+Vector2(22*side,21)*k,p+Vector2(24*side,17)*k],outline,3.0*k)
	var c := p+Vector2(0,5*k)
	dot(s,c,20.5*k,outline)
	dot(s,c,17*k,PAPER)
	_face(s,c,k)
	line(s,[p+Vector2(-10,30)*k,p+Vector2(10,30)*k],ROSE,3.6*k)

func _fish(s,p:Vector2,k:float) -> void:
	var deep := Color("#158B91")
	var c := p+Vector2(4,-2)*k
	_poly(s,[p+Vector2(-12,-1)*k,p+Vector2(-31,-16)*k,p+Vector2(-31,12)*k],deep)
	for side in [-1,1]:
		dot(s,p+Vector2(-28,side*10-2)*k,5.4*k,deep)
	dot(s,c,22*k,deep)
	dot(s,c,18.5*k,Color("#66D9CC"))
	dot(s,c+Vector2(5,-2)*k,11.8*k,PAPER)
	dot(s,c+Vector2(8,-3)*k,4.1*k,INK)
	dot(s,c+Vector2(9,-4.5)*k,1.25*k,Color.WHITE)
	s.draw_arc(c+Vector2(-8,1)*k,7*k,PI*0.5,PI*1.5,12,deep,3*k,true)
	for point in [Vector2(28,-18),Vector2(17,-27)]:
		dot(s,p+point*k,4*k,SEA)
		dot(s,p+point*k,1.6*k,PAPER)
	var wave := []
	for i in 23:
		wave.append(p+Vector2(2.6*(i-11),25+2.4*sin(i*PI/5.5))*k)
	s.draw_polyline(PackedVector2Array(wave),deep,3.7*k,true)

func _star(s,p:Vector2,k:float) -> void:
	for side in [-1,1]:
		var start := 0.18 if side == 1 else PI+0.18
		s.draw_arc(p,29*k,start,start+2.22,23,GRAPE,4.3*k,true)
		var tip:Vector2 = p+Vector2(-21,20)*side*k
		_poly(s,[tip+Vector2(-4,-9)*side*k,tip+Vector2(-5,6)*side*k,tip+Vector2(9,-1)*side*k],GRAPE)
	s.star(p,24*k,Color("#E98D25"))
	s.star(p,20*k,Color("#FFDA47"))
	_face(s,p,k*0.76)

func crown(s,p:Vector2,k:=1.0) -> void:
	var rim := Color("#BF691B")
	var outline := []
	for v in [Vector2(-18,-6),Vector2(-8,0),Vector2(0,-13),Vector2(8,0),Vector2(18,-6),Vector2(14,10),Vector2(-14,10)]:
		outline.append(p+v*k)
	_poly(s,outline,SUN)
	line(s,outline+[outline[0]],rim,2.3*k)
	for i in [0,2,4]:
		dot(s,outline[i],3.5*k,rim)
		dot(s,outline[i],2.2*k,SUN)
	line(s,[p+Vector2(-11,6)*k,p+Vector2(11,6)*k],PAPER,2.6*k)
	dot(s,p+Vector2(0,1)*k,3.8*k,ROSE)

func pencil(s,p:Vector2) -> void:
	var ends := [p+Vector2(-11,10),p+Vector2(13,-14)]
	line(s,ends,INK,21)
	line(s,ends,SUN,15)
	line(s,[p+Vector2(11,-12),p+Vector2(14,-15)],ROSE,15)
	_poly(s,[p+Vector2(-19,4),p+Vector2(-25,25),p+Vector2(-4,20)],INK)
	_poly(s,[p+Vector2(-17,6),p+Vector2(-21,18),p+Vector2(-7,17)],PAPER)
	s.star(p+Vector2(-20,-17),9,GRAPE)
	s.star(p+Vector2(19,13),7,SEA)

func arrows(s,p:Vector2) -> void:
	for sign_x in [-1,1]:
		var start:Vector2 = p+Vector2(-18,-8)*sign_x
		var end:Vector2 = p+Vector2(18,-8)*sign_x
		line(s,[start,end,end+Vector2(-9,-8)*sign_x],PAPER,5.5)
		line(s,[end,end+Vector2(-9,8)*sign_x],PAPER,5.5)

func undo(s,p:Vector2) -> void:
	s.draw_arc(p,16,PI*0.91,TAU+1.88,36,PAPER,5.6,true)
	line(s,[p+Vector2(-23,-6),p+Vector2(-16,6),p+Vector2(-4,-2)],PAPER,5.0)

func point(s,p:Vector2) -> void:
	# 只点图案边沿，手指不会盖住待辨认的图形。
	for rim in [true,false]:
		var color := INK if rim else PAPER
		var palm := p+Vector2(14,24)
		dot(s,palm,18 if rim else 15,color)
		for v in [Vector2(0,0),Vector2(12,8),Vector2(20,10),Vector2(27,15),Vector2(-4,29)]:
			line(s,[palm,p+v],color,13 if rim else 8)
	dot(s,p+Vector2(14,24),6,SUN)
