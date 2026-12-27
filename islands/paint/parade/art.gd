extends RefCounted
## 同一件玩具在脚灯、笔迹和色卡中使用相同的颜色和小印花。
const PAINT := [Color("#E84576"),Color("#008E82"),Color("#2481D5"),Color("#8A52C8")]
const WHITE := Color("#FFFDF6")
const HONEY := Color("#FFCD47")
const INK := Color("#643E37")
const PINK := Color("#E04952")
const GREEN := Color("#108957")

static func dot(s,p:Vector2,r:float,c:Color) -> void:
	s.draw_circle(p,r,c,true,-1,true)

static func stroke(s,a:Vector2,b:Vector2,w:float,c:Color) -> void:
	s.draw_line(a,b,c,w,true)
	dot(s,a,w*0.5,c)
	dot(s,b,w*0.5,c)

static func polygon(s,points:Array,c:Color) -> void:
	s.draw_colored_polygon(PackedVector2Array(points),c)

static func mark(s,i:int,p:Vector2,r:float,c:Color) -> void:
	match i:
		0:
			for j in 5:
				dot(s,p+Vector2.from_angle(-PI*0.5+j*TAU/5.0)*r*0.57,r*0.43,c)
			dot(s,p,r*0.32,HONEY)
		1:
			# 贝壳中间留一颗小珍珠。
			var base := p+Vector2(0,r*0.49)
			for j in range(-2,3):
				var v := Vector2.from_angle(-PI*0.5+j*0.42)
				stroke(s,base,base+v*r*(1.22-0.08*absf(j)),r*0.4,c)
			dot(s,base,0.30*r,HONEY)
		2:
			s.star(p,r,c)
			dot(s,p,r*0.25,HONEY)
		3:
			for j in 6:
				var v := Vector2.from_angle(j*PI/3.0+0.52)
				stroke(s,p,p+v*r*0.87,r*0.18,c)
				dot(s,p+v*r*0.87,0.145*r,c)
			dot(s,p,r*0.25,c)

static func jewel(s,p:Vector2,i:int,r:float,c:Color) -> void:
	dot(s,p+Vector2(0,2.8),r,Color("#632B4E42"))
	dot(s,p,r,WHITE)
	dot(s,p,r*0.84,c)
	dot(s,p-Vector2(0,r*0.1),r*0.73,c.lightened(0.17))
	mark(s,i,p,r*0.63,WHITE)

static func brush(s,p:Vector2,r:float,c:Color) -> void:
	var d := Vector2(0.67,-0.742)*r
	var n := Vector2(-d.y,d.x)
	stroke(s,p-d*0.23,p+d,r*0.46,c)
	stroke(s,p-d*0.31,p-d*0.05,r*0.54,HONEY)
	dot(s,p-d*0.75,0.37*r,c)
	polygon(s,[p-d*0.56-n*0.32,p-d*1.21-n*0.23,p-d*0.88+n*0.32,p-d*0.46+n*0.17],c)

static func play(s,p:Vector2,r:float) -> void:
	var a := p+Vector2(-0.57,-0.72)*r
	var b := p+Vector2(0.76,0)*r
	var c := p+Vector2(-0.57,0.72)*r
	polygon(s,[a,b,c],WHITE)
	for edge in [[a,b],[b,c],[c,a]]:
		stroke(s,edge[0],edge[1],r*0.28,WHITE)

static func arrow(s,p:Vector2,r:float,direction:float,c:Color) -> void:
	var path := PackedVector2Array()
	for j in 25:
		var a := lerpf(0.46,4.78,float(j)/24.0)
		path.append(p+Vector2(-direction*cos(a),sin(a))*r)
	s.draw_polyline(path,c,r*0.36,true)
	dot(s,path[0],r*0.18,c)
	var tip := p+Vector2(direction*0.75,-0.99)*r
	polygon(s,[tip,p+Vector2(-direction*0.07,-1.61)*r,p+Vector2(-direction*0.07,-0.36)*r],c)
