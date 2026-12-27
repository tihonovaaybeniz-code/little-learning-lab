extends RefCounted
## 玻璃、轮框、底座与拨轮按运动关系分组。二十岛各按本岛的波瓣、配色和徽饰装配。
const Form = preload("res://paint/duet/forms.gd")
const Forge = preload("res://paint/duet/forge.gd")
const Themes = preload("res://paint/duet/themes.gd")
const Layout = preload("res://paint/duet/layout.gd")

const GOLD := Color("#EAA443")
const GILT := Color("#FFD475")
const SILK := Color("#FFEFCE")
const WOOD := Color("#99513B")
const COCOA := Color("#52303A")
const ROSE := Color("#FF8B83")
const REAR := 1.057
const POS := Vector3.BACK
const BACK := Vector3.FORWARD
const FOOT := 584.0
const FRAME := [
	Vector2(181.8,-6),Vector2(181.8,0),Vector2(183.1,5),Vector2(187,9),
	Vector2(192,12.4),Vector2(198,13.5),Vector2(203,11),Vector2(207,6),
	Vector2(209,0),Vector2(208,-8),Vector2(204,-14),Vector2(197,-18),
	Vector2(189,-18),Vector2(184,-14)
]
const FOOT_PROFILE := [
	Vector2(1,2),Vector2(1,13),Vector2(61,13),Vector2(77,12),
	Vector2(85,9),Vector2(90,4),Vector2(91,-2),Vector2(88,-7),
	Vector2(82,-10),Vector2(72,-11),Vector2(1,-11)
]

static func lens() -> Forge:
	var f := Forge.new()
	f.lens(Layout.GLASS)
	return f

static func _at(center: Vector3, factor: Vector3 = Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(factor),center)

static func _horizontal(p: Vector3, z_scale: float = .51) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT,-PI*.5).scaled(Vector3(1,1,z_scale)),p)

static func _crest(f: Forge, form: Form, side: int, color: Color, other: Color) -> void:
	var a := PI*(.75 if side==0 else .25)
	var c := Vector3(cos(a)*197,sin(a)*197,13)
	f.oval(c,Vector3(28.5,28.5,8.8),GOLD,.61,Basis.IDENTITY,32,8)
	f.oval(c+POS*4.7,Vector3(25.1,25.1,6.9),SILK,.34,Basis.IDENTITY,28,8)
	f.wire(25.6,6,2.1,GILT,_at(c),36,7)
	f.cameo(form,c+POS*10.9,.714,color.lerp(other,.066))

static func rim(world: int, side: int, form: Form) -> Forge:
	var f := Forge.new()
	var paint := Themes.lacquer(world,side)
	var other := Themes.lacquer(world,1-side)
	var lobes := Themes.lobes(world,side)
	var n := 120 if lobes%5==0 else 144
	f.ring(FRAME,paint,.49,n,lobes,4.5+float(world%5))
	f.wire(183.6,4.8,3.6,GILT,Transform3D.IDENTITY,112)
	f.wire(188.6,9.5,1.75,SILK,Transform3D.IDENTITY,112,7,.45)
	f.wire(206,-8.6,3.0,GOLD,Transform3D.IDENTITY,112)
	# 被前圈遮住时，从后圈内沿可看到一圈发亮的黄铜托轨。
	if side==0:
		f.ring([Vector2(169.0,-12),Vector2(171,-6.5),Vector2(178,-3.1),Vector2(185,-4),
			Vector2(187,-9),Vector2(181,-15)],GOLD,.6,96)
	for i in lobes:
		var a := TAU*i/lobes
		var crest := PI*(.75 if side==0 else .25)
		if absf(angle_difference(a,crest))<.192:continue
		var c := Vector3(cos(a)*201,sin(a)*201,12)
		var work := Basis(Vector3.BACK,a)
		if side==0:
			f.oval(c,Vector3(6.2,7.3,3.3),GOLD,.65,work,10,5)
			f.oval(c+POS*2.4,Vector3(4.8,5.6,4.0),SILK if i%2==0 else GILT,.67,work,10,5)
		else:
			f.oval(c,Vector3(5.9,10.5,3.8),GILT,.73,work,10,5)
			f.oval(c+POS*2.7,Vector3(3.4,7.2,2.6),other.lerp(SILK,.28),.62,work,10,5)
		var t := a+PI/lobes
		if absf(angle_difference(t,crest))>.165:
			f.oval(Vector3(cos(t)*196,sin(t)*196,13.5),Vector3.ONE*2.45,SILK,.5,Basis.IDENTITY,8,4)
	_crest(f,form,side,paint,other)
	return f

static func foot(world: int, side: int) -> Forge:
	var f := Forge.new()
	var paint := Themes.lacquer(world,side)
	var dark := paint.lerp(WOOD,.42)
	var p := Vector3(0,0,28)
	f.ring(FOOT_PROFILE,dark,.17,56,0,0,_horizontal(p,.78))
	f.wire(90.5,-1.8,2.7,GOLD,_horizontal(p,.79),56,7)
	f.wire(85.0,8.3,2.5,SILK,_horizontal(p,.75),56,7,.46)
	f.oval(Vector3(0,11,18),Vector3(79,9,54),paint,.4,Basis.IDENTITY,24,9)
	# 背板接到轮圈背后，圆弧摇篮从前面稳稳托住重心。
	f.oval(Vector3(0,36,-56),Vector3(55,36,20),dark,.23,Basis.IDENTITY,20,8)
	f.oval(Vector3(0,18,1),Vector3(49,17,61),GOLD,.58)
	f.arc(Vector3(0,105,56),78,7,PI*1.28,PI*1.72,paint,24,9,.5)
	for d in [-1,1]:
		f.oval(Vector3(d*61,54,57),Vector3(9.4,10.8,9.8),GILT,.7)
		f.oval(Vector3(d*61,55,63),Vector3(6.1,6,4.3),SILK,.35)
	# 小灯精灵分别住在两扇窗的摇篮上。两只模型有不同的耳朵与帽檐。
	var head := Vector3(0,27,79)
	for d in [-1,1]:
		var ear := head+Vector3(d*24,17,0)
		var axis := Basis(Vector3.BACK,-d*.42)
		var h := 16.0 if side==0 else 12.5
		f.oval(ear,Vector3(11.5,h,10.5),paint,.43,axis,16,7)
		f.oval(ear+Vector3(0,0,6),Vector3(7,h*.68,6),ROSE,.32,axis,12,6)
	f.oval(head,Vector3(39,28,20),paint,.38,Basis.IDENTITY,24,11)
	f.oval(head+Vector3(0,-2,8),Vector3(33.3,22.7,16),SILK,.29,Basis.IDENTITY,24,11)
	for d in [-1,1]:
		f.oval(head+Vector3(d*20,-6,20.4),Vector3(5.7,3,1.7),ROSE,.2)
	f.arc(head+Vector3(0,-3.5,23.8),4.8,1.25,PI*1.15,PI*1.85,COCOA,10,7)
	f.oval(head+Vector3(0,22,14),Vector3(9.2,6.2,5),GILT,.72)
	f.oval(head+Vector3(-2.5,24,17),Vector3.ONE*2.1,SILK,.83)
	return f

static func eyes() -> Forge:
	var f := Forge.new()
	for d in [-1,1]:
		f.oval(Vector3(d*12,0,0),Vector3(3.8,5.3,2.7),COCOA,.36,Basis.IDENTITY,12,6)
		f.oval(Vector3(d*12-1.0,1.7,2.3),Vector3.ONE*1.3,Color.WHITE,.45,Basis.IDENTITY,8,5)
	return f

static func crank(world: int, side: int) -> Forge:
	var f := Forge.new()
	var paint := Themes.lacquer(world,side)
	# 偏心的拇指把手随窗轮转动；彩光与花纹在轮里各自单独显示。
	var p := Vector3(-89 if side==0 else 89,-38,13)
	f.oval(p,Vector3(17,17,8),GOLD,.70)
	f.oval(p+Vector3(0,0,8),Vector3(14,14,11),paint,.6)
	f.oval(p+Vector3(-3,4,17),Vector3(6.5,5.7,4.0),GILT,.8)
	return f

static func dock(world: int, side: int) -> Forge:
	var f := Forge.new()
	var paint := Themes.lacquer(world,side)
	var dir := 1.0 if side==0 else -1.0
	var dark := paint.lerp(WOOD,.4)
	# 双轴、咬合铜环和接地的小木脚。轴藏在后面，不挡中间的画。
	for dy in [-11,11]:
		var a := Vector3(dir*81,dy,-161)
		var b := Vector3(dir*407,dy,-161)
		f.pin(a,b,5.5,GOLD,.8,12)
		for x in [128,148,256,268]:
			f.oval(Vector3(dir*x,dy,-161),Vector3(6.2,9.8,9.8),dark,.4)
	f.pin(Vector3(0,-177,-24),Vector3(0,-33,-24),14,dark,.24)
	f.pin(Vector3(0,-177,-15),Vector3(0,-33,-15),9,paint,.42)
	for y in [-120,-146,-174]:
		f.oval(Vector3(0,y,-24),Vector3(22,7.8,22),GILT,.78)
	f.ring(FOOT_PROFILE,dark,.35,40,0,0,_horizontal(Vector3(0,-190,-19),.55))
	f.wire(88,1,3.7,GOLD,_horizontal(Vector3(0,-190,-19),.55),44)
	f.oval(Vector3(0,-178,-20),Vector3(57,13,51),paint,.45,Basis.IDENTITY,18,10)
	return f

static func wheel_rim(world: int, side: int) -> Forge:
	# 两个小拨轮只占主窗直径的一半。独立的铜圈与小齿足以指示转动，不重复绘制主窗的浮雕背面。
	var f := Forge.new()
	var paint := Themes.lacquer(world,side)
	var count := Themes.lobes(world,side)
	f.ring(FRAME,paint,.49,64,count,8)
	f.wire(183.7,5.5,5.6,GILT,Transform3D.IDENTITY,56,6)
	for i in 12:
		var angle := i*PI/6
		f.oval(Vector3(200*cos(angle),200*sin(angle),12),Vector3(6.1,9.7,4.1),
			SILK if i%3!=0 else GOLD,.52,Basis(Vector3.BACK,angle),8,4)
	return f

static func wheel_lens() -> Forge:
	var f := Forge.new()
	f.lens(Layout.GLASS,56,4)
	return f
