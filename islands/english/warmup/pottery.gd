extends "res://english/outing/objects.gd"
## 小兔邮递员、翻旗信箱、蜡印与盖章器使用小镇软陶模具。模型只在换字母时重建。
const Layout=preload("res://english/warmup/layout.gd")
const Lines=preload("res://english/warmup/lines.gd")
const INK_BLUE:=0x224b68
const TIDE:=0x187c80
const TEAL:=0x22b4a4
const ICE:=0x84ead7
const VERMILION:=0xf05445
const CURRANT:=0xca3545
const FLAX:=0xffe6a3
const PORCH:=0xfffaf2
const SMOKE:=0x673d48
const SIZES:=[1.83,1.83,1.54,1.55,1.71,1.90,1.76,1.94,1.45,1.72,1.62,1.43,1.72,
	1.95,1.76,1.70,1.36,1.46,1.62,1.61,1.67,1.66,1.69,1.80,1.70,1.46]
var anchors:={}
var item:=""
var count:=0

func wipe() -> void:
	reset()
	labels.clear()
	anchors.clear()
	count=0

func _mark(key:String,local:=Vector3.ZERO) -> void:
	anchors[key]=[motion,pose*local]

func projected(key:String) -> Vector2:
	var entry:Array=anchors[key]
	return Layout.screen(_transforms[entry[0]]*entry[1])

func _brass(p:Vector3,r:float) -> void:
	coin(p,r,3.0,HONEY)
	coin(p+v(0,0,2),r*.81,2.7,GOLD)
	egg(p+v(-.25*r,.27*r,4.6),.31*r,.14*r,1.2,FLAX,roll(.52))

func _badge_letter(key:String) -> void:
	# 大写与主课共用糖条骨架。手写小写由同一张信纸的数据另画，不用印刷字体替代。
	for stroke in STROKES[key]:
		var last:=Vector3.ZERO
		for i in range(0,stroke.size(),2):
			var p:=v(stroke[i],stroke[i+1],0)
			if i>0:rod(last,p,5.1,CURRANT)
			bead(p,5.1,CURRANT)
			last=p

func _rabbit_post(i:int) -> void:
	begin(Layout.world(Vector2(169,254),-70),Layout.CAMERA)
	# 斜肩带穿过蓝绿制服，短檐帽上别一枚迷你信封。
	egg(v(0,-140,-3),89,97,54,TIDE)
	egg(v(0,-125,20),85,82,44,TEAL)
	for side in [-1,1]:
		egg(v(62*side,-207,10),44,32,36,IVORY)
		egg(v(99*side,-129),37,73,35,TIDE,roll(side*.35))
	egg(v(0,-66,44),73,24,22,VERMILION)
	rod(v(-62,-90,62),v(59,-187,62),10,HAZEL,true)
	clip("cap",v(0,-51))
	for side in [-1,1]:
		clip("post_ear",v(42*side,55),side)
		egg(v(57*side,93,-8),25,53,22,IVORY,roll(-.35*side))
		egg(v(57*side,94,9),13,41,9,0xffb3b6,roll(-.35*side))
		fixed()
	egg(v(0,-2),89,74,59,PORCH)
	for s in [-1,1]:
		egg(v(51*s,-20,38),18,10,11,0xffabb5)
		egg(v(48*s,-18,49),5,1.7,1.4,MERINGUE,roll(.22*s))
		clip("blink",v(31*s,0,55))
		_eye(v(31*s,0,55),9.3)
		fixed()
		egg(v(6.0*s,-20,59),7.6,2.4,2.1,SMOKE,roll(.39*s))
	egg(v(0,-12,60),8,5.8,4.8,CHERRY)
	egg(v(-2,-10,64),2.3,1,1.3,PINK)
	egg(v(0,62,13),81,34,54,TIDE)
	egg(v(0,71,20),80,26,53,TEAL)
	egg(v(-29,82,52),26,5,6,SEA_GLASS,roll(.16))
	egg(v(0,48,39),72,9.5,44,GOLD)
	egg(v(0,41,58),72,12,37,INK_BLUE)
	begin(v(0,68,78),Basis.IDENTITY,.48)
	envelope()
	end()
	fixed()
	end()
	begin(Layout.world(Vector2(169,400),41),Layout.CAMERA)
	clip("address")
	box(v(0,-5),121,92,13,HAZEL)
	box(v(0,0,5),120,92,12,GOLD)
	box(v(0,1,15),113,85,7,IVORY)
	for side in [-1,1]:
		for j in 8:
			var x:float=(j-3.5)*23.0
			box(v(x,72*side,22),7,2.4,1.5,TEAL if j%2 else VERMILION,roll(.28))
		egg(v(119*side,-10,17),21.5,29,20,IVORY,roll(.19*side))
		for j in 2:egg(v((113+8*j)*side,-3,35),1.5,5,1.5,0xffc4ae,roll(.15*side))
	begin(v(-52,6,28),Basis.IDENTITY,1.50)
	_badge_letter(Lines.name_of(i))
	end()
	_mark("sample",v(59,25,25))
	fixed()
	end()

func _letterbox() -> void:
	begin(Layout.world(Layout.SLOT,-38),Layout.CAMERA)
	clip("shell")
	# 宽脚座与立柱稳住箱身，蘑菇顶的小托盘承托每封信的实物。
	box(v(0,-197,-5),124,23,54,TIDE)
	box(v(0,-188,5),126,16,57,TEAL)
	box(v(0,-184,4),121,7,54,ICE)
	box(v(0,-90,-8),111,109,52,TIDE)
	box(v(0,-90,13),107,108,44,TEAL)
	box(v(0,-146,30),109,8,34,TIDE)
	for s in [-1,1]:
		box(v(99*s,-88,35),5,70,15,ICE)
		_brass(v(89*s,-155,58),5)
	box(v(0,20,0),117,42,58,0x137676)
	egg(v(0,46,2),130,40,60,TEAL)
	box(v(0,48,8),129,10,57,ICE)
	egg(v(0,64,1),108,13,53,GOLD)
	egg(v(0,71,5),92,9,45,PORCH)
	# 正面名牌和投信口共用投影锚点；槽内的遮挡片在信进入时向内转。
	box(v(0,-95,60),96,47,9,TIDE)
	box(v(0,-92,67),96,47,9,IVORY)
	_mark("name",v(0,-92,74))
	_brass(v(-82,-92,77),5)
	_brass(v(82,-92,77),5)
	clip("lamp")
	box(v(0,0,61),111,32,9,HONEY)
	box(v(0,3,67),110,29,7,GOLD)
	box(v(0,1,72),102,21,7,INK_BLUE)
	box(v(0,-1,76),95,14,5,0x462f3d)
	_mark("slot",v(0,0,82))
	fixed()
	clip("flap",v(0,15,82))
	box(v(0,9,83),95,7,3,0x38657c)
	box(v(0,13,86),88,2,1.5,0x6e96a8)
	fixed()
	# 收信旗由侧面黄铜轴带动，回信状态始终竖起，关闭动效也能辨别。
	var hinge:=v(116,-47,23)
	clip("flag",hinge)
	rod(hinge,hinge+v(0,112),7.5,INK_BLUE,true)
	rod(hinge+v(0,10,5),hinge+v(0,110,5),3.4,ICE,true)
	box(hinge+v(17,96,5),22,16,7,VERMILION)
	heart(hinge+v(17,96,13),11,PORCH)
	fixed()
	_brass(hinge+v(0,0,16),15)
	clip("mailheart",v(0,-160,65))
	heart(v(0,-160,65),17,GOLD)
	heart(v(0,-160,70),10,VERMILION)
	fixed()
	fixed()
	end()

func _recipient(i:int) -> void:
	item=Lines.item(i)
	var angle:float={"cat":-.11,"lion":-.09,"zebra":.09,"kite":.1,"train":-.12}.get(item,0.0)
	begin(Layout.world(Layout.DISPLAY,42),yaw(angle),SIZES[i])
	clip("toy")
	_mark("toy")
	accent=VERMILION
	second=TEAL
	if item=="nose":
		# 给鼻子一个安放的位置，避免把孤立的红球误认成 ball 或 apple。
		egg(v(0,0,-19),40,37,19,MERINGUE)
		for s in [-1,1]:
			_eye(v(16*s,12,0),4.7)
			egg(v(24*s,-3,-1),7,3.8,3,CANDY)
			egg(v(3*s,-19,1),4,1.6,2,COCOA,roll(.3*s))
		begin(v(0,-2,6),Basis.IDENTITY,.56)
		sculpt(item)
		end()
	else:sculpt(item)
	fixed()
	end()

func _wax(form) -> void:
	# 把四线格上的同一套手写笔迹压上蜡封。以字形实际边界居中，短字母在蜡印上也能看清。
	coin(v(0,-5,22),88,9,HONEY)
	coin(v(0,0,26),87,9,VERMILION)
	for j in 18:
		var direction:=roll(TAU*j/18.0)
		egg(v(0,0,27)+direction.y*78,16,12,8,VERMILION,direction)
	coin(v(0,0,32),77,8,CURRANT)
	coin(v(0,0,37),71,6,VERMILION)
	var k:=minf(.65,109.0/maxf(form.bounds.size.x,form.bounds.size.y))
	for line in form.lines:
		var last:=Vector3.ZERO
		for j in line.size():
			var pt:Vector2=(line[j]-form.bounds.get_center())*k
			var p:=v(pt.x,-pt.y,46)
			if j>0:rod(last,p,7.4,PORCH)
			bead(p,9.1 if line.size()==1 else 7.4,PORCH)
			last=p

func _envelope(form) -> void:
	begin(Layout.world(Layout.LETTER.get_center(),151),Layout.CAMERA)
	clip("letter")
	_mark("letter")
	box(v(0,-7,-10),238,140,11,TOAST)
	box(v(0,0,-6),238,140,12,FLAX)
	box(v(0,2,2),233,135,6,PORCH)
	for side in [-1,1]:
		rod(v(side*213,116,11),v(0,-18,11),4.5,0xe7b279,true)
		rod(v(side*212,-114,10),v(side*66,21,10),3.6,0xf1c88e,true)
		for i in 12:
			box(v((i-5.5)*34,124*side,11),11,4,2,TEAL if i%2 else VERMILION,roll(.24))
	clip("wax")
	_wax(form)
	fixed()
	fixed()
	end()
	# 压印的木把手单独运动，盖章时可以直接摸走信封。
	begin(Layout.world(Layout.LETTER.get_center(),250),Layout.CAMERA*tilt(-.34))
	clip("press")
	disk(v(0,0),85,13,69,HAZEL)
	disk(v(0,10),82,9,68,GOLD)
	disk(v(0,18),74,12,60,TOAST)
	disk(v(0,47),24,25,24,HAZEL)
	disk(v(0,38),27,6,26,HONEY)
	egg(v(0,88),58,48,45,TIDE)
	egg(v(0,96),53,42,40,TEAL)
	egg(v(-22,117,29),14,5,5,ICE,roll(.38))
	heart(v(0,90,42),21,FLAX)
	fixed()
	end()

func build(book) -> void:
	wipe()
	model={"chapter":"post","liquid":"","light":false}
	_rabbit_post(book.active)
	_letterbox()
	_recipient(book.active)
	_envelope(book.form)
	for kind in rows:count+=rows[kind].size()
