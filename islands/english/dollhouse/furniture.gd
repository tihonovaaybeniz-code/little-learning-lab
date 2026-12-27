extends "res://english/dollhouse/props.gd"
## 家具独立搭建。宽度约 190，地面在局部 y=-82。桌面上的食物和装扮另有完整触点。
func fixture(key:String) -> void:
	match key:
		"bed":_bed()
		"window":_window()
		"sink":_sink()
		"tub":_tub()
		"toaster":_toaster()
		"plate":_plate()
		"bag":_bag()
		"pot":_pot()
		"basket":_basket()
		"bench":_bench()
		"box":_box()
		"table":_table()
		"lamp":_lamp()

func _feet(width:float,depth:float,top:float,tint:int) -> void:
	for side in [-1,1]:
		for z in [-1,1]:
			var foot:=v(side*width,-76,z*depth)
			rod(foot,v(side*(width-4),top,z*depth),8,tint,true)
			bead(foot,9,HAZEL)

func _dresser(knobs:int=2) -> void:
	_feet(64,32,-56,TOAST)
	box(v(0,-42),78,25,42,0xc8794b)
	box(v(0,-42,38),70,20,6,0xf9b777)
	box(v(0,-13),88,8,49,OAT)
	for i in knobs:
		var x:float=(i-(knobs-1)*0.5)*55
		bead(v(x,-41,46),6.5,HAZEL)
		bead(v(x,-39,49),5.2,GOLD)

func _bed() -> void:
	_feet(71,51,-26,HAZEL)
	box(v(0,-22),95,13,65,0xeaab78)
	box(v(0,42,-55),88,32,10,accent)
	for x in [-1,1]:
		rod(v(80*x,-42,-53),v(80*x,63,-53),7,TOAST,true)
		bead(v(80*x,65,-53),10,GOLD)
	for i in 7:
		egg(v(23*(i-3),60,-52),19,21+8*cos((i-3)*0.7),9,accent)
	star(v(0,62,-39),16,LEMON,Basis.IDENTITY)
	box(v(0,0),89,14,62,0xa9bbeb if model.chapter=="sleep" else GLAZE)
	box(v(0,1,55),83,9,10,MERINGUE)
	for j in 8:
		egg(v(-70+j*20,1,65),4,4,1.6,CANDY if j%2==0 else GOLD)
	if model.chapter=="wake" and not model.has("fold"):
		box(v(-3,12,26),85,6,36,0xbdafeb)
		box(v(-3,17,-3),84,4,8,0xffecba)
	if model.chapter=="sleep" and not model.has("pillow"):
		egg(v(0,20,-32),55,12,23,CREAM)

func _window() -> void:
	var open:bool=model.has("look_out") or model.has("curtains")
	var rain:bool=model.day==1
	box(v(0,12,-29),80,69,8,0xb86b45)
	box(v(0,11,-20),74,63,4,GLAZE)
	box(v(0,12,-14),68,57,4,0x88b2dd if rain else 0x7adeff)
	if rain:
		cloud(v(0,39,-10),0.86,0xb5cde9)
		for i in 6:
			var offset:=v(-49+i*19,-2+10*(i%2),-6)
			egg(offset,3,8,3,OCEAN,roll(-0.23))
	else:
		bead(v(22,39,-8),20,LEMON,0.86)
		cloud(v(-18,28,-2),0.79)
		for i in 3:egg(v(-38+i*37,-31,-3),31,16,5,LIME if i%2==1 else LEAF)
	box(v(0,13,8),3,60,3,GLAZE)
	box(v(0,13,8),70,3,3,GLAZE)
	rod(v(-92,80,12),v(92,80,12),5.5,TOAST,true)
	for s in [-1,1]:
		bead(v(95*s,80,12),7.8,GOLD)
		clip("curtain",v(70*s,74,21),s)
		for i in 4:
			var x:float=s*(10+18*i)
			box(v(x,15,23+3*(i%2)),12,62,7,accent if i%2==0 else mix_color(accent,GLAZE,0.25))
			egg(v(x,-44,24),12,9,7,accent)
			bead(v(x,78,21),4.6,GLAZE)
		flower(v(34*s,23,35),13,CREAM,Basis.IDENTITY)
		fixed()
	box(v(0,-57,7),90,7,42,CREAM)
	if open:
		flower(v(56,-44,42),10.5,accent,Basis.IDENTITY)

func _sink() -> void:
	_dresser()
	egg(v(0,1),77,18,50,GLAZE)
	disk(v(0,10),61,4,39,0xc5f1eb)
	rod(v(0,11,-32),v(0,64,-32),8,OCEAN,true)
	rod(v(0,64,-32),v(0,64,5),8,OCEAN,true)
	rod(v(0,65,5),v(0,56,5),7,SKY,true)
	for s in [-1,1]:
		disk(v(36*s,19,-30),11,8,11,OAT)
		bead(v(36*s,28,-30),10,CORAL if s<0 else BLUEBERRY)
	if model.has("water_on") and not model.has("water_off"):
		rod(v(0,53,5),v(0,12,5),4.8,0x7dddff)
		for j in 6:
			clip("spray",v(0,17),j)
			bead(v(6*j-16,17+5*(j%3),6+4*(j%2)),4,SKY,0.95)
			fixed()

func _tub() -> void:
	for s in [-1,1]:
		bead(v(s*56,-70,20),11,GOLD)
	egg(v(0,-24),87,47,57,SKY)
	egg(v(0,0),95,25,61,GLAZE)
	disk(v(0,14),85,5,54,0x58c6e3)
	for i in 5:
		bead(v(-68+i*34,17+3*(i%2),38-10*(i%2)),8,0xc3ebfd)
	heart(v(0,-26,57),21,GLAZE)
	if model.has("soap_duck") and not model.has("rinse_duck"):
		for i in 12:
			clip("suds",v(0,32),i*1.46)
			var p:=v(-66+(i%6)*26,24+(i%3)*9,28+19*sin(i))
			bead(p,9+i%5,0xd2f1ff,0.9)
			bead(p+v(-4,6,6),3,GLAZE)
			fixed()

func _toaster() -> void:
	_dresser()
	box(v(0,22),62,31,40,CORAL)
	box(v(0,51),61,7,38,0xff9986)
	for s in [-1,1]:box(v(0,58,16*s),46,2,6,DARK)
	rod(v(57,18),v(74,18),4,BLUEBERRY)
	bead(v(74,18),9,CORAL)
	coin(v(30,17,41),12,4,OAT)
	bead(v(31,20,46),4,HONEY)
	for j in 3:bead(v(-38+15*j,18,40),4.8,LEMON if model.has("toast") else OAT)

func _plate() -> void:
	_feet(71,33,-13,TOAST)
	box(v(0,-18),87,9,54,TOAST)
	box(v(0,-11),90,6,56,CREAM)
	disk(v(0,-3),76,6,51,0x66bfc4)
	disk(v(0,2),74,3,48,MILK)
	disk(v(0,5),61,1,37,0xffedcd)

func _bag() -> void:
	_dresser()
	hoop(v(0,55,-7),35,36,HAZEL,Basis.IDENTITY)
	box(v(0,26),57,34,28,0xd48631)
	box(v(0,23,22),44,26,10,GOLD)
	box(v(0,54,3),58,7,29,0xfdae44)
	heart(v(0,25,33),17,OAT)
	for s in [-1,1]:
		rod(v(s*39,14,30),v(s*37,51,30),4,HAZEL,true)
		bead(v(s*37,46,36),4.8,LEMON)

func _pot() -> void:
	disk(v(0,-64),69,8,58,0xb55e34)
	disk(v(0,-57),73,7,61,0xf49a63)
	disk(v(0,-29),51,28,46,0xd67047)
	disk(v(0,0),59,9,55,0xf6a575)
	disk(v(0,8),52,4,46,0x764329)
	flower(v(0,-31,47),16,CREAM,Basis.IDENTITY)
	if not model.seed_key().is_empty() and not model.has("water_seed"):
		bead(v(0,13),13,SEED_COLORS[model.seed_key()])
	if model.has("water_seed") and not model.has("pick_flower"):
		rod(v(0,10),v(0,63),4.7,LEAF)
	for side in [-1,1]:
		egg(v(49*side,-63,39),17,8.7,12,0xc4cc9f)
		bead(v(68*side,-71,37),8.5,LIME)

func _basket() -> void:
	hoop(v(0,22,-8),64,56,TOAST,Basis.IDENTITY)
	box(v(0,-30),69,37,46,HAZEL)
	for j in 4:
		box(v(0,-57+j*16),69+j,5.6,47,0xf3be71)
	for j in 7:box(v(-54+j*18,-34,47),3.4,28,3,TOAST)
	box(v(0,1),77,8,49,HONEY)
	flower(v(-44,-24,53),16,MILK,Basis.IDENTITY)
	if model.has("pack_apple") or model.has("pack_carrot") or model.has("pick_flower"):
		heart(v(17,-27,52),14,CANDY)

func _bench() -> void:
	_dresser(3)
	if model.packed():
		heart(v(0,6,8),21,CANDY)
		return
	clip("machine",v(0,28))
	_vehicle(model.toy)
	fixed()

func _box() -> void:
	box(v(0,-31),70,45,54,0x47b49c)
	box(v(0,-31),13,45.5,55,LEMON)
	box(v(0,15),70,5,53,CREAM)
	box(v(0,19),60,3,45,0xa95d4c)
	heart(v(-31,-31,54),16,GLAZE)
	clip("lid",v(0,19,-51))
	box(v(0,28),75,13,57,0xdc6a81)
	box(v(0,29),13.5,13,58,LEMON)
	for s in [-1,1]:hoop(v(17*s,51),22,13,GOLD,roll(s*0.45))
	bead(v(0,46),12,LEMON)
	fixed()

func _table() -> void:
	_feet(76,36,-5,TOAST)
	box(v(0,-14),86,13,49,0xd87546)
	box(v(0,-5),98,7,59,0xffe3a6)
	for i in 10:
		egg(v(18*i-81,-11,54),10,16,8,CANDY if i%2==0 else OAT)
	for i in 5:box(v(i*37-73,2),7.5,1.7,57,0xffbda2)
	if model.has("balloon"):rod(v(-76,3),v(-78,65),1.6,GLAZE)

func _lamp() -> void:
	_dresser()
	disk(v(0,-3),39,6,32,BLUEBERRY)
	rod(v(0,0),v(0,52),6,GOLD)
	var off:bool=model.has("lights")
	bead(v(0,43),19,0x8197c6 if off else LEMON,0.42 if off else 1.0)
	cone(v(0,65),54,38,46,0x7e7cb2 if off else 0xffc561)
	egg(v(0,92),25,6,20,LAVENDER if off else OAT)
	bead(v(0,99),6,HONEY)
	disk(v(0,32),52,5,44,0xab9dce if off else MERINGUE)
	for s in [-1,1]:
		star(v(22*s,52,28),9.4,0xd9e2fc if off else GLAZE,Basis.IDENTITY)
	rod(v(36,34),v(36,9),1.5,BROWN)
	bead(v(36,9),6,ROSE)
