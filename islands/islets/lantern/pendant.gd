extends RefCounted
## 灯帽下的珐琅小吊牌。徽记由金片压边后嵌入，和底座烘成同一张网格。
const Forms := preload("res://islets/lantern/forms.gd")
const GILT := 0xffbd4f
const CREAM := 0xfff5c5
const RED := 0xff6d65
const CYAN := 0x65e6da
var _metal:Forms
var _center:Transform3D

func hang(build:Forms,index:int,tone:int) -> void:
	_metal = build
	_center = Transform3D(Basis(Vector3.RIGHT,-0.251),Vector3(0,269,8))
	_metal.frame = _center*Transform3D(Basis(Vector3.RIGHT,PI/2.0),Vector3.ZERO)
	_metal.lathe([Vector2(0,-3),Vector2(16.3,-3),Vector2(19.1,-1.6),
		Vector2(19.4,1.2),Vector2(17,3.1),Vector2(0,3.1)],28,Forms.dye(GILT,2))
	_metal.lathe([Vector2(16.1,3.0),Vector2(15.8,3.86),Vector2(0,3.86)],28,Forms.dye(tone,1))
	_metal.frame = _center
	match index:
		0:
			_stamp([0,-10, -8,-3, -11,2, -10,7, -6,10, -2,9, 0,6,
				2,9, 6,10, 10,7, 11,2, 8,-3],CREAM)
		1:
			_stamp([0,-8, -4,-10, -8,-8, -10,-2, -9,4, -6,6,
				0,4, 6,6, 9,4, 10,-2, 8,-8, 4,-10],RED)
			_stamp([-1,6, 0,10, 7,12, 6,8, 2,6],CYAN)
		2:
			for i in 5:
				_oval(Vector2.UP.rotated(i*TAU/5)*7,4.21,4.21,CREAM)
			_oval(Vector2.ZERO,4,4,GILT,0.72)
		3:
			_metal.frame = _center*Transform3D(Basis.IDENTITY,Vector3(0,-4,5.1))
			for i in 3:
				_metal.arc(0,PI,11.7-3.7*i,1.42,13,5,Forms.dye([RED,GILT,CYAN][i],3,1))
		4:
			_stamp([-12,-4, 12,-4, 7,-10, -7,-10],GILT)
			_stamp([-10,-2, -1,-2, -1,9],CYAN)
			_stamp([1,-2, 11,-2, 1,12],CREAM)
		5:
			_stamp([0,12, 7,2, 8,-3, 6,-9, 0,-11, -6,-9, -8,-3, -7,2],CYAN)
			_oval(Vector2(-3,-2),1.6,3.2,CREAM,1.2)
		6:
			_stamp([-10,-9, 10,-9, 10,0, 8,2, -8,2, -10,0],CREAM)
			_stamp([-1.5,3, 1.5,3, 1.5,8, -1.5,8],GILT)
			_oval(Vector2(0,10.5),2,2.48,RED)
		7:
			for s in [-1,1]:
				_oval(Vector2(6.3*s,4),5.35,6.25,CREAM)
				_oval(Vector2(5*s,-5),4.1,4.79,CYAN)
			_oval(Vector2.ZERO,1.65,8.2,GILT,0.73)
		8:
			_stamp([-12,-5, -7,-1, -6,5, -3,8, 3,8, 6,5, 7,-1,
				12,-5, 10,-7, -10,-7],CREAM)
			_stamp([-7,0, 7,0, 7,-3, -7,-3],RED,1.1)
		9:
			_stamp([-12,1, 0,12, 12,1, 8,1, 8,-9, -8,-9, -8,1],CREAM)
			_stamp([-3,-9, -3,-2, 3,-2, 3,-9],RED,1.1)
		10:
			_stamp([-7,-6, -7,8, 8,11, 8,-5, 5,-5, 5,6, -4,4, -4,-6],CREAM)
			_oval(Vector2(-8,-7),4.3,3.4,GILT,0.6)
			_oval(Vector2(4,-5),4.2,3.33,GILT,0.6)
		11:
			var star := []
			for i in 10:
				var p := Vector2.DOWN.rotated(i*TAU/10.0)*(12.4 if i%2==0 else 5.25)
				star.append_array([p.x,p.y])
			_stamp(star,GILT)
	_metal.frame = Transform3D.IDENTITY

func _oval(p:Vector2,w:float,h:float,c:int,lift:=0.0) -> void:
	var values := []
	for i in 10:
		values.append_array([p.x+w*cos(TAU*i/10),p.y+h*sin(TAU*i/10)])
	_stamp(values,c,lift)

func _stamp(values:Array,c:int,lift:=0.0) -> void:
	var points := PackedVector2Array()
	var mean := Vector2.ZERO
	for i in range(0,values.size(),2):
		var p := Vector2(values[i],values[i+1])
		points.append(p)
		mean += p
	var count := points.size()
	mean /= count
	var side := -1.0 if Geometry2D.is_polygon_clockwise(points) else 1.0
	var top := 5.11+lift
	var tone := Forms.dye(c,3,1)
	for i in count:
		var a := points[i]
		var b := points[(i+1)%count]
		var dir := (b-a).normalized()*side
		var n := Vector3(dir.y,-dir.x,0.17)
		var left := a.lerp(mean,0.104)
		var right := b.lerp(mean,0.104)
		var start := _metal.put(Vector3(a.x,a.y,top-1.27),n,tone)
		_metal.put(Vector3(b.x,b.y,top-1.27),n,tone)
		_metal.put(Vector3(left.x,left.y,top),n,tone)
		_metal.put(Vector3(right.x,right.y,top),n,tone)
		_metal.join(start,start+2,2,false)
	var front := _metal.points.size()
	for p in points:
		var q := p.lerp(mean,0.104)
		_metal.put(Vector3(q.x,q.y,top),Vector3.BACK,tone)
	var cut := Geometry2D.triangulate_polygon(points)
	for i in range(0,cut.size(),3):
		_metal.tri(front+cut[i],front+cut[i+1],front+cut[i+2])
