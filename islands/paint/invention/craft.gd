extends RefCounted
## 共用画室的网格工台，按真实转轴分组。镜面、筒身、花轮分别旋转，底托和档位不随动。
const Forge := preload("res://paint/duet/forge.gd")
const Layout := preload("res://paint/invention/layout.gd")
const GOLD := Color("#E6A23C")
const HONEY := Color("#FFCF61")
const MILK := Color("#FFF0CA")
const PINK := Color("#F07884")
const RED := Color("#C74769")
const SEA := Color("#29B7AE")
const JADE := Color("#207E83")
const MINT := Color("#83E5CA")
const BLUE := Color("#5A83BD")
const VIOLET := Color("#62559C")
const WOOD := Color("#A55A39")
const PLUM := Color("#6B414B")
const FWD := Vector3.BACK
const SMALL := 0.43
const MINI := 0.177
const RIM := [Vector2(210.5,-14),Vector2(210.5,1),Vector2(213,8),Vector2(218,12),
	Vector2(225,15),Vector2(232,14),Vector2(237,9),Vector2(240,1),Vector2(239,-12),
	Vector2(234,-20),Vector2(225,-24),Vector2(215,-23)]
const BODY := [Vector2(48,-94),Vector2(48,96),Vector2(52,101),Vector2(57,100),
	Vector2(59,94),Vector2(60,71),Vector2(59,19),Vector2(59,-53),Vector2(58,-92),Vector2(53,-99)]
const COLOR_TIPS := [Color("#FF515E"),Color("#FEBA32"),Color("#8BCE4C"),Color("#20BDA9"),
	Color("#508CE9"),Color("#AC6CDD")]

static func at(p:Vector2,z:float=0.0) -> Vector3:
	return Vector3(p.x-Layout.PAPER.get_center().x,Layout.PAPER.get_center().y-p.y,z)

static func polar(angle:float,r:float,z:float) -> Vector3:
	return Vector3(cos(angle)*r,sin(angle)*r,z)

static func turn(angle:float) -> Basis:
	return Basis(FWD,angle)

static func _drop(f:Forge,p:Vector3,r:float,c:Color) -> void:
	f.oval(p,Vector3(r,r,r*0.77),c,0.83,Basis.IDENTITY,10,6)
	if r>6.0:f.oval(p+Vector3(-0.29,0.3,0.65)*r,Vector3(0.19,0.13,0.08)*r,MILK,0.58,turn(0.4),8,4)

static func _petals(f:Forge,p:Vector3,r:float,count:int,hue:Color,work:Basis=Basis.IDENTITY) -> void:
	for j in count:
		var a:=PI*0.5+TAU*j/count
		var b:=work*turn(a)
		var tint:=hue.lightened(0.09 if j%2==0 else 0.0)
		f.oval(p+b.x*(r*0.54),Vector3(r*0.51,r*minf(0.47,2.05/count),r*0.25),tint,0.57,b,12,6)
	f.oval(p+work.z*(r*0.22),Vector3(r*0.34,r*0.34,r*0.25),HONEY,0.75,work,12,6)

static func _star(f:Forge,p:Vector3,r:float,c:Color,work:Basis=Basis.IDENTITY,n:int=5) -> void:
	# 花形浮雕由同心轮廓收向凸顶。圆角尖端和内凹处共享连续的切向法线。
	var steps:=8*n
	var bottom:=f.point(p-work.z*(0.18*r),-work.z,c,0.4,0.71)
	var rings:=[Vector3(0.85,-0.14,-0.7),Vector3(1.0,0.01,0.04),
		Vector3(0.9,0.23,0.57),Vector3(0.59,0.37,0.8)]
	for k in rings.size():
		var band:Vector3=rings[k]
		var base:=f.pts.size()
		for i in steps:
			var a:=i*TAU/steps
			var shape:=0.59+0.41*pow(0.5+0.5*cos(a*n),2.0)
			var slope:float=-0.41*n*sin(n*a)*(0.5+0.5*cos(n*a))/shape
			var axis:=work*turn(PI*0.5+a)
			var normal:Vector3=(axis.x-slope*axis.y).normalized()*(1.0-absf(band.z))+band.z*axis.z
			var point:=p+r*(axis.x*shape*band.x+axis.z*band.y)
			f.point(point,normal,c,0.64,0.88+0.04*k)
		for i in steps:
			var j:=(i+1)%steps
			if k==0:f.face(bottom,base+i,base+j)
			else:
				f.face(base-steps+i,base-steps+j,base+i)
				f.face(base+i,base-steps+j,base+j)
	var cap:=f.point(p+work.z*(0.44*r),work.z,c.lightened(0.12),0.6,1.0)
	for i in steps:f.face(cap,cap-steps+i,cap-steps+(i+1)%steps)

static func lens(small:bool=false) -> Forge:
	var f:=Forge.new()
	f.lens(Layout.GLASS,56 if small else 120,3 if small else 8)
	return f

static func rim(small:bool=false) -> Forge:
	var f:=Forge.new()
	if small:
		f.ring(RIM,SEA,0.4,56)
		f.wire(214,7,6,HONEY,Transform3D.IDENTITY,56,6)
		return f
	f.ring(RIM,SEA,0.53,128,16,3.2)
	f.wire(211.8,3.7,3.3,GOLD,Transform3D.IDENTITY,112,8)
	f.wire(215.7,10,2.1,MILK,Transform3D.IDENTITY,112,7,0.41)
	f.wire(237.6,2.8,3.3,JADE,Transform3D.IDENTITY,112,6,0.46)
	for i in 16:
		var a:=i*TAU/16.0
		for sign_ in [-1.0,1.0]:
			var side:float=a+sign_*0.063
			f.oval(polar(side,228.3,14.0),Vector3(2.7,6.3,2.4),MINT,0.4,turn(side-sign_*0.3),8,4)
		_drop(f,polar(a,228,14.5),4.4,MILK if i%4 else HONEY)
	return f

static func accents(count:int) -> Forge:
	var f:=Forge.new()
	for i in count:
		var a:=PI*0.5-TAU*i/count
		var p:=polar(a,228.0,20.0)
		f.oval(p,Vector3(12.0,13.5,4.7),GOLD,0.72,turn(a),16,6)
		if i==0:_star(f,p+FWD*4.8,12.3,MILK,turn(a-PI*0.5))
		else:f.oval(p+FWD*3.7,Vector3(8.2,9.3,5.3),PINK,0.84,turn(a),12,6)
	return f

static func tube_basis() -> Basis:
	# +Z 是镜筒本身的轴，向左下探出。前端的小镜和筒套共用这一坐标系。
	var z:=Vector3(-0.85,-0.266,0.456).normalized()
	var x:=Vector3(-z.y,z.x,0.0).normalized()
	return Basis(x,z.cross(x),z)

static func _band(f:Forge,z:float,r:float,half:float,c:Color) -> void:
	f.ring([Vector2(r-10,z-half),Vector2(r-10,z+half),Vector2(r-4,z+half+1),
		Vector2(r,z+half-3),Vector2(r,z-half+3),Vector2(r-3,z-half-1)],c,0.62,56)

static func barrel() -> Forge:
	var f:=Forge.new()
	f.ring(BODY,SEA,0.42,64)
	_band(f,-85,65.0,16.0,PINK)
	_band(f,85,65.3,16.0,PINK)
	for v in [-1.0,1.0]:
		f.wire(63,v*72,3.0,HONEY,Transform3D.IDENTITY,56,7)
		f.wire(63,v*97,3.5,GOLD,Transform3D.IDENTITY,56,7)
		f.wire(59,v*59,2.8,MILK,Transform3D.IDENTITY,56,6)
	# 背光端有短颈和透镜，近端为向外张开的软陶护圈。中间留孔嵌入实时花纹。
	f.ring([Vector2(29,-125),Vector2(29,-91),Vector2(54,-91),Vector2(53,-104),
		Vector2(45,-113),Vector2(43,-124),Vector2(36,-131)],JADE,0.5,56)
	f.wire(39,-126,6,HONEY,Transform3D.IDENTITY,48,7)
	f.oval(Vector3(0,0,-127),Vector3(34,34,7),BLUE,0.71,Basis.IDENTITY,28,8)
	f.ring([Vector2(45,92),Vector2(45,122),Vector2(48,130),Vector2(55,134),
		Vector2(63,131),Vector2(69,123),Vector2(68,113),Vector2(62,107),Vector2(56,96)],JADE,0.51,64)
	f.wire(49,130,4,HONEY,Transform3D.IDENTITY,56,8)
	f.wire(65,123,4,SEA,Transform3D.IDENTITY,56,7)
	for i in 10:
		var a:=TAU*i/10
		var normal:=polar(a,1,0)
		var axis:=Basis(Vector3(-sin(a),cos(a),0),FWD,normal)
		var p:=normal*59.6+FWD*(20.0 if i%2==0 else -20.0)
		if i%2==0:_petals(f,p,17.3,5,MILK,axis)
		else:_star(f,p,17.5,HONEY,axis)
		f.oval(p-FWD*(38.0 if i%2==0 else -38.0),Vector3(5,10,2.8),MINT,0.54,axis*turn(0.58),10,5)
		for sign_ in [-1,1]:
			f.oval(normal*65+FWD*(sign_*85.0),Vector3(5.7,4.3,3.7),MILK,0.56,axis,10,5)
	return f

static func beads() -> Forge:
	# 筒口镶一圈独立滑珠。拨筒时它们沿铜槽滞后，和大圆镜里的玻璃珠使用同一行程。
	var f:=Forge.new()
	f.wire(57.5,132.0,1.9,GOLD,Transform3D.IDENTITY,52,6)
	for i in 12:
		var a:=TAU*i/12.0
		var p:=polar(a,57.5,134.0)
		_drop(f,p,5.4,MILK if i%2 else COLOR_TIPS[i/2])
	return f

static func saddle() -> Forge:
	var f:=Forge.new()
	f.oval(Vector3(3,-82,-18),Vector3(132,12,57),WOOD,0.16,Basis.IDENTITY,40,8)
	f.oval(Vector3(1,-76,-22),Vector3(122,10,51),HONEY,0.34,Basis.IDENTITY,36,7)
	for d in [-1,1]:
		var p:=Vector3(d*73,-70,-22)
		var rest:=p+Vector3(6,42+18*d,-38)
		f.pin(p,rest,16,RED,0.42,12)
		f.oval(rest,Vector3(26,24,19),PINK,0.43,Basis.IDENTITY,14,6)
		f.oval(p,Vector3(26,13,25),PINK,0.53,Basis.IDENTITY,14,7)
	return f

static func base() -> Forge:
	var f:=Forge.new()
	f.oval(Vector3(0,-5,-10),Vector3(85,85,12),WOOD,0.18,Basis.IDENTITY,56,8)
	f.oval(Vector3.ZERO,Vector3(85,85,11),JADE,0.41,Basis.IDENTITY,56,8)
	f.wire(82,0,4,HONEY,Transform3D.IDENTITY,64,7)
	for j in 5:
		var a:=PI*0.5-TAU*j/5
		_drop(f,polar(a,74,6),4.8,MILK)
	return f

static func wheel(count:int) -> Forge:
	var f:=Forge.new()
	f.oval(FWD*18,Vector3(62,62,15),SEA,0.4,Basis.IDENTITY,40,7)
	f.wire(59,20,6.5,MINT,Transform3D.IDENTITY,56,8,0.43)
	for i in count:
		var a:=PI*0.5-TAU*i/count
		var p:=polar(a,39,34)
		var r:=minf(25.0,111.0/count)
		f.oval(p,Vector3(21.2,r,9.1),PINK.lightened(0.06*(i%2)),0.54,turn(a),18,7)
		f.oval(p+FWD*8.8,Vector3(9.6,r*0.24,2),Color("#FFBBB1"),0.39,turn(a),10,5)
	f.oval(FWD*43,Vector3(25,25,9),HONEY,0.63,Basis.IDENTITY,28,7)
	f.oval(FWD*48,Vector3(21,21,7),MILK,0.39,Basis.IDENTITY,24,6)
	f.oval(Vector3(0,67,23),Vector3(8.8,11.4,6.0),HONEY,0.68,Basis.IDENTITY,12,6)
	return f

static func lamp(kind:int) -> Forge:
	var f:=Forge.new()
	var sky:Color=[Color("#FFA646"),VIOLET,Color("#54C7DF")][kind]
	f.oval(FWD*10,Vector3(68,68,21),sky,0.57,Basis.IDENTITY,56,12)
	f.wire(65,11,4.9,MILK,Transform3D.IDENTITY,64,8)
	if kind==0:
		for j in 8:
			var a:=j*TAU/8.0
			f.oval(polar(a,43,27),Vector3(10.3,4.1,3.9),MILK,0.49,turn(a),10,5)
		f.oval(FWD*33,Vector3(27,27,10),Color("#FFF088"),0.62,Basis.IDENTITY,28,8)
		for d in [-1,1]:
			f.oval(Vector3(d*9,3,42),Vector3(2.5,4.5,2.6),PLUM,0.24,Basis.IDENTITY,10,5)
		f.arc(Vector3(0,-2,43),7.7,1.6,PI*1.17,PI*1.83,PLUM,12,6)
	elif kind==1:
		f.oval(Vector3(-5,1,31),Vector3(34,34,12),HONEY,0.66,Basis.IDENTITY,32,9)
		f.oval(Vector3(10,12,39),Vector3(30,30,7),sky,0.36,Basis.IDENTITY,32,9)
		_star(f,Vector3(23,17,48),14.4,MILK)
		_star(f,Vector3(-24,39,33),7.5,MILK,Basis.IDENTITY,4)
		_drop(f,Vector3(38,-18,33),4.1,MILK)
	else:
		for j in 2:
			var p:=Vector3(0,7-j*21,33)
			var tint:=MILK if j==0 else JADE
			f.arc(p-Vector3(21,7,0),20.9,4.3,0,PI,tint,16,7)
			f.arc(p+Vector3(21,-7,0),20.9,4.3,PI,TAU,tint,16,7)
		_drop(f,Vector3(13,26,34),8.8,MILK)
		_drop(f,Vector3(31,37,33),4.4,MILK)
		_drop(f,Vector3(-22,-27,33),4.7,MILK)
	return f

static func tool(i:int,tint:Color) -> Forge:
	var f:=Forge.new()
	if i<2:
		var b:=turn(0.80)
		if i==0:
			f.pin(-b.x*12,b.x*31,8.0,tint,0.43,14)
			f.oval(b.x*31,Vector3(8,8,8),tint,0.48,b,12,7)
			f.pin(-b.x*17,-b.x*6,9.6,HONEY,0.72,14)
			f.oval(-b.x*24,Vector3(12.7,10.8,9.4),tint,0.67,b,16,8)
			f.oval(-b.x*32-b.y*4,Vector3(7,5.8,5.8),tint,0.61,b*turn(0.38),12,6)
			f.oval(b.x*10+FWD*7,Vector3(13,1.6,1.9),MILK,0.45,b,10,5)
		else:
			for j in 6:
				f.oval(b.x*(-15+9*j),Vector3(8,10.2,10.2),COLOR_TIPS[j],0.6,b,14,7)
			f.oval(-b.x*23,Vector3(9,8.7,8.7),MILK,0.6,b,14,7)
			_star(f,-b.x*31+FWD*6,10.7,HONEY)
			_star(f,Vector3(-21,22,7),9,MINT,Basis.IDENTITY,4)
	elif i==2:
		_drop(f,Vector3.ZERO,29,tint)
		f.arc(Vector3(1,0,17),19.4,2.1,PI*1.29,PI*1.93,tint.lightened(0.53),12,6)
		_drop(f,Vector3(24,19,13),7.4,HONEY)
	elif i==3:
		var b:=turn(0.78)
		f.oval(Vector3.ZERO,Vector3(36,20,10),tint,0.43,b,28,9)
		f.oval(b.x*27,Vector3(12.5,12,6.6),tint,0.53,b,14,7)
		f.pin(-b.x*40+FWD*10,b.x*28+FWD*10,2.5,MILK,0.27,8)
		for sign_ in [-1,1]:
			for j in 2:
				var p:=b.x*(14*j-16)+FWD*10
				f.pin(p,p+b.x*11+b.y*13*sign_,1.55,MILK,0.29,7)
	elif i==4:_petals(f,Vector3.ZERO,32.0,5,tint)
	else:
		_star(f,Vector3.ZERO,35.2,tint)
		_star(f,Vector3(0,0,15),12,MILK)
	return f
