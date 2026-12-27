extends RefCounted
## 正面看向机背，机头朝局部 +X。玩具、风门和花朵共用画室的珐琅网格工台。
const Forge := preload("res://paint/duet/forge.gd")
const SKY := Color("#40B9DA")
const SEA := Color("#16AEA6")
const JADE := Color("#196E82")
const PLUM := Color("#703D62")
const CREAM := Color("#FFF4CF")
const GOLD := Color("#FFC448")
const HONEY := Color("#E58D28")
const MINT := Color("#8AE8D7")
const CORAL := Color("#FF6674")
const LILAC := Color("#AB88E9")
const GLASS := Color("#3EAEE4")
const WINGS := [CORAL,SEA,Color("#EB70A0"),Color("#8B76DE")]
const RIMS := [SEA,SKY,Color("#A975DB"),Color("#508ACD")]
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP

static func _turn(a:float) -> Basis:
	return Basis(Z,a)

static func _bead(f:Forge,p:Vector3,r:float,tint:Color) -> void:
	f.oval(p,Vector3(1,1,0.87)*r,tint,0.78,Basis.IDENTITY,12,6)
	if r>4.8:
		f.oval(p+Vector3(-0.3,0.32,0.74)*r,Vector3(0.24,0.14,0.1)*r,CREAM,0.62,_turn(0.46),9,4)

static func _wing(f:Forge,side:float,body:Color,tip:Color) -> void:
	# 用连续的翼剖面做后掠和上反角，机身转弯时能看见机翼厚度及圆润的翼尖。
	const N := 18
	var sections:=[0.0,0.22,0.43,0.62,0.68,0.78,0.81,0.91,0.96,0.99,0.999]
	for j in sections.size():
		var t:float=sections[j]
		var strip:=f.pts.size()
		var color:=body
		if t>=0.81:color=tip
		elif t>=0.68:color=CREAM
		var p:=Vector3(8-21*t*t,side*(4+51*t),-4+8*t*t)
		var chord:=19.8*sqrt(1.0-pow(t,3.2))
		var thick:=5.6*sqrt(1.0-t*t)
		var sweep:=-42.0*t/51.0
		var lift:=16.0*t/51.0
		for i in N:
			var loop:=Vector2.from_angle(i*TAU/N)
			var point:=p+X*loop.x*chord+Z*loop.y*thick
			var nx:=loop.x/chord
			var nz:=loop.y/thick
			var normal:=Vector3(nx,side*(t/51.0-sweep*nx-lift*nz),nz)
			f.point(point,normal,color,0.47,0.95+loop.y*0.05)
		if j>0:
			for i in N:
				var k:=(i+1)%N
				f.face(strip-N+i,strip-N+k,strip+i)
				f.face(strip+i,strip-N+k,strip+k)
	var cap:=f.point(Vector3(-13,55.15*side,4),Y*side,tip,0.6,0.97)
	for i in N:f.face(cap,cap-N+i,cap-N+(i+1)%N)
	var patch:=Vector3(4.7,side*25,2.5)
	f.oval(patch,Vector3(7.4,7.4,1.8),CREAM,0.4,Basis.IDENTITY,16,5)
	f.oval(patch+Z*1.35,Vector3(4.6,4.6,1.5),GOLD,0.58,Basis.IDENTITY,12,5)
	_bead(f,Vector3(-10,side*51,6.8),2.45,CREAM)

static func glider(brush:int) -> Forge:
	var f:=Forge.new()
	var wing:Color=WINGS[brush]
	var tip:Color=RIMS[brush]
	for s in [-1,1]:
		_wing(f,s,wing,tip)
		f.oval(Vector3(-36,13*s,-1),Vector3(10.6,15.9,3.5),tip,0.47,_turn(0.43*s),18,7)
		f.oval(Vector3(-39,20*s,1.9),Vector3(6.4,3.3,1.8),CREAM,0.51,_turn(0.43*s),10,6)
	# 尾端像一支蘸满颜料的笔，舱盖用深色镶边和蓝色凸透镜嵌入奶油白机身。
	f.oval(Vector3(-16,0,1),Vector3(37,9.5,9.5),GOLD,0.52,Basis.IDENTITY,26,10)
	f.oval(Vector3(9,0,2),Vector3(39.5,17.6,16.1),CREAM,0.45,Basis.IDENTITY,30,13)
	f.oval(Vector3(36,0,3),Vector3(14.5,13.3,12.7),wing,0.67,Basis.IDENTITY,20,9)
	f.oval(Vector3(47,0,3.3),Vector3(6,7,7),GOLD,0.7,Basis.IDENTITY,16,8)
	f.oval(Vector3(8,0,14.5),Vector3(21.3,13.8,6.8),JADE,0.56,Basis.IDENTITY,26,9)
	f.oval(Vector3(9,0,17.4),Vector3(18.7,11.6,9.7),GLASS,0.91,Basis.IDENTITY,24,10)
	f.oval(Vector3(6,4.7,26.1),Vector3(7.5,1.96,1.12),Color("#D8FFF7"),0.76,_turn(0.2),13,5)
	_bead(f,Vector3(17,2.8,26),1.72,CREAM)
	f.oval(Vector3(-36,0,8.8),Vector3(14,3.65,10.1),wing,0.64,Basis(Y,0.47),18,8)
	f.oval(Vector3(-40,0,15.4),Vector3(6.7,3.1,4.9),GOLD,0.55,Basis(Y,0.47),14,6)
	f.oval(Vector3(-50,0,0),Vector3(8.5,7,6.7),tip,0.66,Basis.IDENTITY,16,7)
	_bead(f,Vector3(-55,0,0),5.6,wing)
	return f

static func hoop(active:bool,finish:bool) -> Forge:
	var f:=Forge.new()
	var hue:=CORAL if finish else SEA
	if not active:
		f.wire(28,0,5.8,CREAM,Transform3D.IDENTITY,40,7,0.55)
		f.wire(28,4.5,3.4,Color("#F3B66B") if finish else MINT,Transform3D.IDENTITY,38,6,0.49)
		for s in [-1,1]:_bead(f,Vector3(28*s,0,6.2),3.8,HONEY if finish else JADE)
		return f
	f.wire(42,0,9.2,hue,Transform3D.IDENTITY,56,10,0.58)
	f.wire(36.4,4.8,2.8,CREAM,Transform3D.IDENTITY,56,7,0.64)
	f.wire(49.2,2.3,3.0,GOLD,Transform3D.IDENTITY,56,7)
	for i in 8:
		var a:=TAU*i/8.0
		_bead(f,_turn(a).x*43.7+Z*8.4,3.9 if i%2 else 5.4,CREAM if i%2 else GOLD)
	# 两只短短的翅膀嵌在风圈外，最后一扇多一枚蝴蝶结。
	for side in [-1,1]:
		for j in 2:
			f.oval(Vector3((51+j*3)*side,4-j*9,2.4),Vector3(10.6-j*2,5.3,3.8),CREAM,
					0.53,_turn(side*(0.43-j*0.6)),14,6)
		if finish:
			f.oval(Vector3(11*side,46,9),Vector3(12.1,8.6,6.9),CORAL,0.61,_turn(0.38*side),14,7)
	if finish:_bead(f,Vector3(0,45,11.3),7.9,GOLD)
	return f

static func bloom(i:int) -> Forge:
	var f:=Forge.new()
	var c:Color=WINGS[i]
	for j in 5:
		var axis:=_turn(PI*0.5+j*TAU/5.0)
		f.oval(axis.x*10.2,Vector3(10.7,7.1,5.5),c.lightened(0.10*(j%2)),0.66,axis*_turn(0.22),13,6)
	_bead(f,Vector3(0,0,5),8.3,GOLD)
	return f
