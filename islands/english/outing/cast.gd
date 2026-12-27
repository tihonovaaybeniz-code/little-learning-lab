extends "res://english/dollhouse/props.gd"
## 小镇的棉布居民和发条动物。以一百单位为一个小玩具，眼、耳、嘴、尾巴和手臂都有独立部件。
const BISCUIT:=0xf8ae58
const CARAMEL:=0xb95e38
const TAN:=0xffcfa0
const SEA_GLASS:=0x80ddcc
const LAPIS:=0x286ed0
const SHELL:=0xff799a
const SPEARMINT:=0x52bd9e
const VIOLET:=0x9258cf
const GINGER:=0xe87c37
const CHERRY:=0xe44a5d
const IVORY:=0xfff8e5
const COCOA:=0x6d3933
const MARSH:=0xa1d150
const STEEL:=0x5a7285
const PORCELAIN:=0xbce3ff
const FACES:=["bunny","bear","cat","dog","chick","lion","zebra","bird","fish","frog","snail",
	"bee","butterfly","crab","rabbit","teddy","doll","queen","robot","snowman"]
const PARTS:=["ears","eyes","nose","mouth","hands","feet"]
const EYE:=0x402c35

func resident(key:String,slot:int) -> void:
	match key:
		"bunny","bear":
			var mood:bool=slot>=0 and model.chapter=="feelings" and key=="bear"
			character(key,key)
			if mood and not model.friendly:
				if model.rank<4:
					egg(v(20,6,24),2.5,4,2.7,SKY)
					bead(v(19.3,7.4,26),1,MILK)
				if model.path==1 and model.rank<4:
					for i in 2:egg(v(-38-i*5,6+i*6),2.6,4.6,3.1,LAPIS,roll(0.35))
			if mood and model.friendly:heart(v(0,-19,24),12,ROSE)
		"cat","dog","lion","zebra":_animal(key)
		"chick":_chick()
		"bird":little_friend("bird")
		"fish":fish(Vector3.ZERO,1.05)
		"crab":_crab()
		"bee","snail","butterfly","rabbit","teddy":
			var k:float={"bee":0.81,"snail":0.77,"butterfly":0.84,"rabbit":0.75,"teddy":0.78}[key]
			begin(v(0,-46),Basis.IDENTITY,k)
			match key:
				"bee":bee()
				"snail":snail()
				"butterfly":butterfly()
				"rabbit":rabbit()
				"teddy":bear()
			end()
		"frog":_leaf_friend()
		"doll","queen":_doll(key=="queen")
		"robot":_robot(slot>=0 and model.chapter=="body")
		"snowman":_snow_pal()

func _eye(point:Vector3,r:float) -> void:
	egg(point,r,r*1.2,r*0.69,EYE)
	bead(point+v(-0.26*r,0.37*r,0.59*r),r*0.35,GLAZE,0.98)
	bead(point+v(0.30*r,-0.27*r,0.63*r),r*0.14,TAN)

func _animal(key:String) -> void:
	var kitten:=key=="cat"
	var puppy:=key=="dog"
	var lion:=key=="lion"
	var striped:=key=="zebra"
	var fur:int={"cat":BISCUIT,"dog":MERINGUE,"lion":0xffcb4c,"zebra":IVORY}[key]
	var inner:int=0xffebc6 if not striped else 0xdde2e6
	egg(v(0,-22,-1),24,21,20,fur)
	egg(v(0,-24,16),15,12,6,inner)
	for side in [-1,1]:
		egg(v(17*side,-38,6),10,8,11,DARK if striped else fur)
		egg(v(21*side,-20,8),8.5,12,10,fur,roll(side*0.24))
	if not striped:
		clip("tail",v(21,-29,-5))
		for i in 5:
			var p:=v(22+14*sin(i*0.52),-28+6.5*i,-8)
			bead(p,5.7 if not lion else 4.6,(CARAMEL if lion else GLAZE) if i==4 else fur)
		fixed()
	clip("pet_head",v(0,-4))
	if lion:
		for i in 12:
			var b:=roll(TAU*i/12)
			egg(v(0,11,-5)+b.y*31,13,15,15,0xdc6327 if i%2 else GINGER,b)
	if striped:
		for j in 6:
			egg(v(0,18+5*j,-26+4*j),7,11,9,DARK,tilt(-0.65))
	for s in [-1,1]:
		if kitten:
			cone(v(23*s,35),13,14,13,fur,roll(-s*0.26))
			cone(v(22*s,35,8),7.6,9.5,7,PINK,roll(-s*0.26))
		elif puppy:
			egg(v(32*s,19,0),12,22,13,CARAMEL,roll(s*0.26))
			egg(v(32*s,11,9),8,11,5,TOAST,roll(s*0.26))
		elif striped:
			egg(v(21*s,38),8.4,15,8,IVORY,roll(-s*0.33))
			egg(v(21*s,39,5),4.6,10,4,PINK,roll(-s*0.33))
		else:
			bead(v(23*s,35),9.9,fur)
			bead(v(23*s,35,4),6.7,CANDY)
	egg(v(0,11),33 if not striped else 27,26,24,fur)
	if puppy:egg(v(-13,14,17),13,14,7,TOAST,yaw(-0.32))
	if kitten or striped:
		var line_color:=0xc46a2c if kitten else 0x493748
		for i in 3:
			egg(v((i-1)*8,32,13),3.2,7.7,3.8,line_color,tilt(-0.36)*roll((i-1)*0.18))
		for s in [-1,1]:
			for j in 2:egg(v(24*s,11+j*8,13),6.4,2.2,4.6,line_color,yaw(s*0.75)*roll(s*0.17))
	for s in [-1,1]:
		_eye(v(12*s,15,22),4.25)
		egg(v(19*s,7,19),5,2.6,2.5,CANDY)
		if kitten:
			for j in [-1,1]:rod(v(19*s,2,21),v(34*s,2+j*4,20),0.83,COCOA)
	if striped:
		egg(v(0,0,22),20,13,10,0xc7bfcc)
		for s in [-1,1]:egg(v(8*s,3,31),2.1,3.1,1.7,DARK,roll(0.23*s))
	else:
		for s in [-1,1]:
			egg(v(5*s,6,23),7.5,6.6,4.2,inner)
			egg(v(3*s,2.6,27),3.2,1.2,1.4,DARK,roll(0.34*s))
		egg(v(0,8.4,27),4.5,3.3,3,ROSE if kitten else EYE)
		if puppy:egg(v(0,0.5,26),3.2,4.1,1.5,PINK)
	fixed()
	if not lion and not striped:
		disk(v(0,-12),22,3,18,JADE if kitten else LAPIS)
		bead(v(0,-14,21),4.6,GOLD)

func _chick() -> void:
	egg(v(0,-9),32,28,28,LEMON)
	bead(v(0,12),28,LEMON)
	for s in [-1,1]:
		egg(v(28*s,-9),9,17,13,GOLD,roll(s*0.55))
		egg(v(11*s,-37,4),12,5.6,12,HONEY)
		_eye(v(11*s,14,24),4)
	for i in 3:egg(v(-9+8*i,37,3),5,9,4,GOLD,roll(-0.4))
	egg(v(0,6,28),9,4,7,HONEY)

func _crab() -> void:
	egg(v(0,-7),32,21,25,CHERRY)
	egg(v(0,-11,17),20,11,10,CORAL)
	for s in [-1,1]:
		for j in 3:
			rod(v(21*s,-8,-12+j*10),v(38*s,-27+j*4,-16+j*13),3.6,CORAL,true)
		rod(v(18*s,6),v(13*s,23),4,CORAL)
		bead(v(13*s,23),10,GLAZE)
		_eye(v(13*s,23,8),4.9)
		clip("pinch",v(s*23,1),s)
		rod(v(24*s,-2),v(40*s,11),5.2,CHERRY)
		bead(v(40*s,11),9.3,CHERRY)
		for sign_x in [-1,1]:
			egg(v(40*s+5*sign_x,17),4.6,11,8.3,CHERRY,roll(-sign_x*0.39))
		fixed()
		egg(v(4.8*s,-5,26),5.2,1.8,1.4,DARK,roll(s*0.27))

func _leaf_friend() -> void:
	egg(v(0,-20),29,21,24,0x77c33f)
	egg(v(0,-23,17),20,13,9,MERINGUE)
	egg(v(0,6),41,24,26,MARSH)
	for s in [-1,1]:
		var center:=v(s*20,24,6)
		bead(center,15.3,MARSH)
		bead(center+v(0,0,5),12.2,GLAZE)
		_eye(center+v(0,0,15),6.2)
		egg(v(5*s,2,26),5.6,1.8,1.4,DARK,roll(s*0.35))
		egg(v(26*s,7,20),6,3,4,PINK)
		egg(v(27*s,-23,3),11,15,12,LEAF,roll(s*0.43))
		egg(v(28*s,-36,9),17,7,12,MARSH)
		for j in 3:bead(v((12+5*j)*s,-32,22),3.2,LEAF)

func _doll(royal:bool) -> void:
	var gown_color:=VIOLET if royal else CANDY
	var hair:=CARAMEL if royal else 0x934745
	for s in [-1,1]:
		egg(v(s*11,-38),7,10,8,PLUM)
		rod(v(s*17,-8),v(s*25,-17),4,gown_color,true)
		bead(v(s*27,-19),5.3,TAN)
		bead(v(s*27,16),12,hair)
	cone(v(0,-13),28,24,19,gown_color)
	disk(v(0,-33),28,4,19,MERINGUE)
	egg(v(0,16,-3),28,26,23,hair)
	bead(v(0,13,4),23,TAN)
	for s in [-1,1]:
		egg(v(s*10,30,16),14,8,7,hair,roll(-s*0.47))
		_eye(v(s*9,14,25),3)
		egg(v(s*14,8,21),3.7,2,2,CANDY)
		egg(v(s*2.5,6,26),3,1.2,1,DARK,roll(s*0.23))
	star(v(0,-14,15),7.2,GOLD,Basis.IDENTITY)
	if royal:
		disk(v(0,38),19,4.3,13,GOLD)
		for i in 3:
			var p:=v((i-1)*12,44+5*(i%2),4)
			cone(p,6.7,9.5,7,GOLD)
			bead(p+v(0,8),3.5,LEMON)
		bead(v(0,39,13),4.5,JADE)
	else:
		for s in [-1,1]:egg(v(s*9,39,5),12,8.5,8.5,CORAL,roll(s*0.44))
		bead(v(0,36,11),7.3,LEMON)

func _snow_pal() -> void:
	bead(v(0,-22),28,GLAZE)
	bead(v(0,14),23,IVORY)
	for side in [-1,1]:
		_eye(v(side*8,18,21),2.9)
		egg(v(side*12,10,18),4.2,2.7,3.1,PINK)
		rod(v(side*20,-20),v(37*side,-7),2.9,TOAST,true)
		rod(v(side*33,-11),v(38*side,-16),2.2,TOAST,true)
		egg(v(side*3,7,22),3.4,1.3,1.6,DARK,roll(side*0.34))
	cone(v(0,13,26),5.3,10.1,5.3,HONEY,tilt(1.55)*yaw(-0.31))
	for i in 3:bead(v(0,-11-i*10,27-i*0.6),3.4,STEEL)

func _robot(needs_help:bool) -> void:
	var missing:int=model.path if needs_help and not model.repaired else -1
	rod(v(0,34),v(0,48),2.5,LAPIS)
	bead(v(0,49),5.3,LEMON if model.light else RUBY)
	box(v(0,-20),20,16,15,0x539cc3)
	for s in [-1,1]:
		box(v(11*s,-39),9,7.1,12,LAPIS)
		rod(v(19*s,-13),v(30*s,-21),5,STEEL,true)
		bead(v(32*s,-24),7.5,LEMON)
	box(v(0,14),35,23,22,SEA_GLASS)
	box(v(0,14,17),30,19,8,0x276290)
	for s in [-1,1]:
		disk(v(35*s,14),12,4.3,12,STEEL,roll(PI/2))
		if missing!=0:
			bead(v(38*s,14),10.6,GOLD)
			bead(v(41*s,15,5),5.7,LEMON)
		if missing!=2:
			bead(v(13*s,19,24),7,GLAZE)
			_eye(v(13*s,19,29),3.6)
		else:coin(v(13*s,19,25),6.4,1,0x174878)
	if missing!=1:bead(v(0,12,26),4.9,CHERRY)
	else:bead(v(0,12,24),3,0x174878)
	for i in 5:bead(v((i-2)*4.3,3+0.62*(i-2)*(i-2),25),1.5,MILK)
	heart(v(0,-19,15),9,LEMON if model.light else ROSE)
	if model.light:
		clip("radar",v(0,49))
		hoop(v(0,49),13,13,LEMON,Basis.IDENTITY)
		fixed()

func body_piece(key:String) -> void:
	# 用玩具零件表达身体词汇，鼻子、眼睛和耳朵与机器人面板上缺少的部件使用同样的配色。
	match key:
		"eyes":
			rod(v(-20,0),v(20,0),5,SEA_GLASS)
			for s in [-1,1]:
				bead(v(21*s,0),21,GLAZE)
				_eye(v(21*s,0,17),11.8)
		"ears":
			hoop(v(0,2),35,37,LAPIS,Basis.IDENTITY)
			for s in [-1,1]:
				egg(v(31*s,-4),14,21,18,GOLD)
				egg(v(34*s,-4,6),10,16,17,LEMON)
				egg(v(34*s,-4,22),4,8,2,HONEY)
		"nose":
			egg(v(0,-4),26,22,23,CHERRY)
			egg(v(-9,4,19),6.8,3.6,2,0xffb6aa,roll(0.61))
			for s in [-1,1]:egg(v(s*9,-15,17),4,2.9,3,0xa53135)
		"mouth":
			egg(v(0,-5),33,21,16,CHERRY)
			egg(v(0,-5,6),28,16,13,DARK)
			egg(v(0,-12,16),16,7,5,PINK)
			for s in [-1,1]:box(v(7.7*s,5,16),7,5,4,MILK)
		"hands":
			for side in [-1,1]:
				clip("clap",v(19*side,-8),side)
				begin(v(21*side,-4),roll(-0.14*side))
				egg(v(0,-7),16,18,11,MERINGUE)
				for j in 4:
					var extra:float=[0,5.0,8.0,3.0][j]
					rod(v((j-1.5)*8*side,1),v((j-1.5)*8.6*side,14+extra),4.4,MERINGUE,true)
				rod(v(-9*side,-10),v(-16*side,1),5.3,MERINGUE,true)
				box(v(0,-26),13.2,6,9,LAPIS)
				heart(v(0,-8,11),6.4,CORAL)
				end()
				fixed()
		"feet":
			for side in [-1,1]:
				begin(v(side*20,-4),roll(-side*0.23))
				egg(v(0,-12),11.8,15,8,TAN)
				egg(v(0,6),15,12,7,MERINGUE)
				for j in 5:
					var r:=5.6-0.68*j
					bead(v((j-2)*6.7*side,27-j*2.1),r,TAN)
				end()
