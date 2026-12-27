extends RefCounted
## 只画一个扇面。每种笔头第一次使用时制作，画纸、筒内小镜、灵感簿共用同一批笔头。
const Layout := preload("res://paint/invention/layout.gd")
const PEARL := Color("#FFFAE5")
const GOLD := Color("#FFD15F")
const RAINBOW_STEPS := 8
var _cache := {}
var _dab:Image
var _unit := 1.0
var _origin := Vector2.ZERO

func _oval(at:Vector2,r:Vector2,color:Color) -> void:
	var center:=_origin+at*_unit
	var size:=r*_unit
	var first:=maxi(0,roundi(center.y-size.y))
	var last:=mini(_dab.get_height(),roundi(center.y+size.y))
	for y in range(first,last):
		var t:=(y+0.5-center.y)/size.y
		var dx:=sqrt(maxf(0.0,1.0-t*t))*size.x
		var x:=maxi(0,roundi(center.x-dx))
		var width:=mini(_dab.get_width(),roundi(center.x+dx))-x
		if width>0:_dab.fill_rect(Rect2i(x,y,width,1),color)

func _dot(at:Vector2,r:float,color:Color) -> void:
	_oval(at,Vector2.ONE*r,color)

func _line(a:Vector2,b:Vector2,r:float,c:Color) -> void:
	var steps:=maxi(1,ceili(a.distance_to(b)/maxf(r,0.7)))
	for i in steps+1:_dot(a.lerp(b,float(i)/steps),r,c)

func _bead(tint:Color) -> void:
	_dot(Vector2.ZERO,18,tint.darkened(0.35))
	for i in 13:
		var t:=i/12.0
		_dot(Vector2(-2.7,-4.5)*t,16.7-11.6*t,tint.lightened(0.08+0.38*t*t))
	_oval(Vector2(3.6,9.8),Vector2(7.8,3.3),tint.lightened(0.53))
	_oval(Vector2(-5.6,-7.8),Vector2(5.8,3.5),PEARL)
	_dot(Vector2(4.2,-9.6),1.9,Color.WHITE)
	_dot(Vector2(10,2),1.35,PEARL)

func _leaf(tint:Color) -> void:
	# 两条弧面汇在一条叶脉上。叶尖朝外，在镜缝边能拼成成对的小叶片。
	var edge:=tint.darkened(0.29)
	for i in 3:
		var r:=21.0-1.65*i
		for j in range(-42,43):
			var t:=j/42.0
			var h:float=(1.0-pow(absf(t),1.55))*(12.3-1.35*i)
			var p:=Vector2(r*t,1.55*t-1.2)
			_oval(p,Vector2(1.3,h+0.9),edge if i==0 else tint.lightened((i-1)*0.16))
	for i in [-1,1]:
		for j in 3:
			var a:=Vector2(-13+8*j,-1)
			_line(a,a+Vector2(7,7.0*i),1.03,tint.lightened(0.69))
	_line(Vector2(-21,-2),Vector2(17,0),1.5,PEARL)

func _flower(tint:Color) -> void:
	for n in 5:_dot(Vector2.from_angle(TAU*n/5.0)*12,10,tint.darkened(0.25))
	for n in 5:
		var dir:=Vector2.from_angle(TAU*n/5.0)
		_dot(dir*12,8.5,tint)
		_dot(dir*14+Vector2(-1,-1),5.45,tint.lightened(0.26))
		_dot(dir*15+Vector2(-2,-1.6),1.55,PEARL)
	_dot(Vector2.ZERO,8.4,PEARL)
	_dot(Vector2.ZERO,6.1,GOLD)
	_dot(Vector2(-1.7,-2.0),2.2,PEARL)

func _star(tint:Color) -> void:
	for layer in 3:
		var c:Color=[tint.darkened(0.29),tint,tint.lightened(0.19)][layer]
		var radius:=19.4-2.2*layer
		_dot(Vector2.ZERO,radius*0.59,c)
		for i in 5:
			var axis:=Vector2.from_angle(TAU*i/5.0)
			for d in 12:
				var t:=d/11.0
				_dot(axis*radius*(0.35+0.65*t),radius*(0.4-0.26*t),c)
	_line(Vector2(-5,0),Vector2(5,0),1.55,PEARL)
	_line(Vector2(0,-5),Vector2(0,5),1.55,PEARL)
	_dot(Vector2.ZERO,2.8,PEARL)

static func rainbow(hue:int,distance:float) -> int:
	return posmod(hue*RAINBOW_STEPS+floori(distance/4.25),RAINBOW_STEPS*6)

func tip(tool:int,hue:int,distance:float,scale:int,dot:bool=false) -> Image:
	var step:=rainbow(hue,distance) if tool==1 else hue
	var key:=Vector3i(tool,step,-scale if dot and tool<2 else scale)
	if _cache.has(key):return _cache[key]
	var r:=ceili((Layout.RADIUS[tool]+1.5)*scale)
	_unit=scale
	_origin=Vector2(r,r)
	_dab=Image.create_empty(2*r,2*r,false,Image.FORMAT_RGBA8)
	_dab.fill(Color.TRANSPARENT)
	var tint:Color=Layout.SWATCH[hue]
	match tool:
		0:
			_dot(Vector2.ZERO,9.8,tint)
			if dot:
				_dot(Vector2(-1.4,-1.6),6.8,tint.lightened(0.18))
				_oval(Vector2(-3,-4),Vector2(2.7,1.6),PEARL)
		1:
			var here:=step/RAINBOW_STEPS
			var color:Color=Layout.SWATCH[here].lerp(Layout.SWATCH[(here+1)%6],float(step%RAINBOW_STEPS)/RAINBOW_STEPS)
			_dot(Vector2.ZERO,10.7,color)
			if dot:
				for i in range(1,4):_dot(Vector2.ZERO,10.7-i*2.5,Layout.SWATCH[(hue+i)%6])
				_dot(Vector2.ZERO,1.75,PEARL)
		2:_bead(tint)
		3:_leaf(tint)
		4:_flower(tint)
		5:_star(tint)
	_cache[key]=_dab
	return _dab
