extends "res://islets/pottery.gd"
## 糖果小屋、软糖描画盘和十格水池。与小岛共用釉面、软影和按模具合批的绘制方式。
const Layout=preload("res://math/warmup/layout.gd")
const BUTTER:=0xffd981
const LAGOON:=0x148cac
const PEPPERMINT:=0x41c3ba
const STRAWBERRY:=0xec5e75
const WALNUT:=0x91526b
const BLUEBERRY:=0x5464a6
const BISCUIT:=0xcb784f
const FRONT:=Basis(Vector3.RIGHT,PI*.5)

static func surface(p:Vector2,depth:float) -> Vector3:
	return FACE*Vector3(p.x-FOCUS.x,FOCUS.y-p.y,depth)

func _plate(x:float,y:float,z:float,w:float,h:float,d:float,c:int) -> void:
	box(Vector3(x,-y,z),w*.5,d,h*.5,c,FRONT)

func _shade_panel(x:float,y:float,z:float,w:float,h:float) -> void:
	_put(Mold.SHADE,Vector3(x,-y,z),Vector3(w,1,h),WALNUT,FRONT,.32)

func _bolt(x:float,y:float) -> void:
	disk(Vector3(x,-y,-10),11,3,11,BISCUIT,FRONT)
	disk(Vector3(x,1.5-y,-6),9.5,3,9.5,BUTTER,FRONT)
	rod(Vector3(x-3,-y-1,-3),Vector3(x+3,4-y,-3),1.6,HONEY,true)

func _board() -> void:
	begin(surface(Vector2(560,340),0),FACE)
	_shade_panel(2,21,-82,306,257)
	_plate(0,11,-67,484,433,13,WALNUT)
	_plate(0,6,-53,482,433,11,STRAWBERRY)
	_plate(0,1,-39,484,432,9,BUTTER)
	_plate(0,-2,-28,469,418,8,MILK)
	for x in [-193,193]:
		_bolt(x,-151)
		_bolt(x,151)
		# 小把手留在描画路径之外，中央没有需要避开的贴纸。
		_plate(signi(x)*233,1,-36,34,133,11,STRAWBERRY)
		_plate(signi(x)*234,-2,-24,24,117,8,PINK)
		rod(Vector3(signi(x)*234-3,20,-16),Vector3(signi(x)*234-3,39,-16),2.9,MILK,true)
	end()

func _pond() -> void:
	begin(surface(Vector2(1042,296),0),FACE)
	_shade_panel(0,24,-72,256,163)
	_plate(0,9,-54,435,234,13,BLUEBERRY)
	_plate(0,3,-37,437,236,12,LAGOON)
	_plate(0,-3,-22,436,234,10,PEPPERMINT)
	_plate(0,-4,-11,424,220,8,CREAM)
	_plate(0,-4,0,416,210,7,0x58cde6)
	# 第一排和第二排都从左侧数起。空位只有水纹，不能和真正的小鸭混淆。
	for i in 10:
		var center:=Layout.duck(i)-Vector2(1042,296)
		var p:=Vector3(center.x,-center.y-10,9)
		egg(p,34,24,3,0x2cb2d2)
		egg(p+Vector3(0,1,1),29,20,3.3,0x7fe0f1)
		egg(p+Vector3(-18,9,5),7,2.1,1.9,MILK,roll(.43))
		egg(p+Vector3(-8,12.5,5),2.6,1.7,1.5,MILK)
	for x in [-1,1]:
		egg(Vector3(x*179,-100,9),18,9,4,LIME,roll(.26*x))
		egg(Vector3(x*156,-95,9),11,6,4,LEAF,roll(-.35*x))
	end()

func _kiosk() -> void:
	begin(surface(Vector2(157,219),0),FACE)
	_shade_panel(0,28,-75,147,128)
	_plate(0,16,-56,225,181,16,WALNUT)
	_plate(0,10,-36,225,181,13,BISCUIT)
	_plate(0,5,-22,218,177,10,BUTTER)
	_plate(0,6,-11,190,153,8,MILK)
	disk(Vector3(0,-3,1),64,6,60,PEPPERMINT,FRONT)
	disk(Vector3(0,0,8),55,6,53,LAGOON,FRONT)
	disk(Vector3(0,1,15),48,5,46,0x69d7e3,FRONT)
	for x in [-1,1]:
		_plate(x*100,19,8,16,133,8,STRAWBERRY)
		star(Vector3(x*77,-2,16),13,HONEY,Basis.IDENTITY)
		star(Vector3(x*77,1,22),12,LEMON,Basis.IDENTITY)
	# 草莓奶油雨篷有真实厚度，每块布边都是独立的圆弧。
	_plate(0,-66,10,242,48,9,STRAWBERRY)
	for i in 7:
		var x:=35*(i-3)
		var tint:=STRAWBERRY if i%2==0 else MILK
		_plate(x,-66,23,35,44,9,tint)
		egg(Vector3(x,47,25),17.5,10.5,10.5,tint)
		egg(Vector3(x-6,76,33),3,4,2,0xffddcb if i%2==0 else MILK)
	_plate(0,-89,30,238,15,8,WALNUT)
	_plate(0,-92,37,238,14,7,BUTTER)
	star(Vector3(0,90,48),23,HONEY,Basis.IDENTITY)
	star(Vector3(0,93,54),20,LEMON,Basis.IDENTITY)
	end()

func build(parent:Node) -> void:
	_board()
	_pond()
	_kiosk()
	mount(parent)
