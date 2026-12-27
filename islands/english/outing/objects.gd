extends "res://english/outing/letters.gd"
## 机关与物件。模型都按吃、穿、传递、收集等真实动作搭建。清单未覆盖的物品由检查脚本直接报错。
const TRANSIT:=["boat","bus","car","cart","plane","rocket","sled","train","truck"]
const FIXTURES:=["ball_in","ball_on","ball_under","chair","door","gate","hamper","basket","crate","box","bucket","lamp",
	"bed","button","compass","lever","lunchbox","wheel","ramp","shovel","scale"]

func sculpt(key:String,n:int=-1) -> void:
	if key in FACES:resident(key,n)
	elif key=="umbrella" and n>=0 and model.chapter in ["weather","stu"]:_parasol()
	elif key in PARTS:body_piece(key)
	elif key in NATURE:nature(key,n>=0 and model.sites[n].effect=="pearl")
	elif key in GEAR:gear(key)
	elif key in HOME_ART:accessory(key)
	elif key in PANTRY:pantry(key)
	elif key in STROKES:letter_key(key)
	elif key in TRANSIT:_traffic(key,n)
	elif key in FIXTURES:_mechanism(key,n)
	elif key in HUES:_paint_drop(HUES[key])
	else:
		match key:
			"letter":envelope()
			"heart":
				heart(v(0,-3),36,CHERRY)
				heart(v(0,-3,11),23,PINK)
				heart(v(0,-3,17),13,MILK)
			"block":
				box(Vector3.ZERO,29,29,29,TURF.ice[1])
				for i in 4:
					var a:=yaw(i*PI/2)
					coin(a.z*29,20,3,GLAZE,a)
					star(a.z*32,13,CORAL,a)
			"ball","castle","closet","mailbox","kite","spool","palette":
				var scale_by:float={"ball":0.77,"castle":0.74,"closet":0.80,"mailbox":0.80,"kite":0.97,
					"spool":0.74,"palette":0.74}[key]
				begin(v(0,-45),Basis.IDENTITY,scale_by)
				match key:
					"ball":ball()
					"castle":castle(true)
					"closet":closet()
					"mailbox":mailbox()
					"kite":kite()
					"spool":spool()
					"palette":palette()
				end()
			_:assert(false,"未制作的寻宝物件 "+key)

func _parasol() -> void:
	# 伞骨与伞面单独运动。伞收起时仍留出弯钩和中杆，孩子能按轮廓认出雨伞。
	rod(v(0,41),v(0,-31),3.1,TOAST,true)
	hoop(v(-7,-31),7.5,8.5,LAPIS,Basis.IDENTITY)
	rod(v(-14,-31),v(-14,-27),2.7,LAPIS,true)
	bead(v(0,43),4.8,GOLD)
	clip("canopy",v(0,39))
	egg(v(0,19),43,20,36,0xc87ce9)
	for j in 9:
		var b:=yaw(j*TAU/9.0)
		var base:=v(0,15)+b.z*32
		egg(base,14,10,13,LILAC if j%2 else CANDY,b)
		rod(v(0,36),base+b.z*10,1.65,MERINGUE,true)
		bead(base+b.z*10-v(0,5),2.8,GLAZE)
	fixed()

func envelope() -> void:
	box(Vector3.ZERO,37,26,6,0xfab65d)
	box(v(0,0,4),35,24,3,MILK)
	for s in [-1,1]:
		rod(v(33*s,21,7),v(0,-4,7),1.9,BISCUIT,true)
		rod(v(33*s,-21,7),v(11*s,-3,7),1.4,0xf5d59c)
	heart(v(0,-3,10),10,ROSE)

func _paint_drop(tint:int) -> void:
	disk(v(0,-11),33,23,31,mix_color(tint,DARK,0.23))
	disk(v(0,-11),32,18,32,tint)
	disk(v(0,11),36,5,35,TOAST)
	disk(v(0,16),32,3.4,32,tint)
	egg(v(1,18),30,6,30,tint)
	for j in 3:egg(v(-16+j*17,11+j*3,26+5*(j%2)),6,15-3*j,6,tint)
	bead(v(-14,23,7),3.5,mix_color(tint,IVORY,0.67))
	heart(v(0,-15,32),9,IVORY if tint!=GLAZE else GINGER)
	disk(v(0,-34),34,4,32,MERINGUE)

func _traffic(key:String,n:int) -> void:
	match key:
		"train","car","rocket","plane":
			var k:float={"train":0.72,"car":0.78,"rocket":0.74,"plane":0.85}[key]
			begin(v(0,-44),Basis.IDENTITY,k)
			match key:
				"train":train()
				"car":toy_car()
				"rocket":rocket()
				"plane":plane()
			end()
		"boat":
			# 字母港湾的船一开始没有帆，另外的海滩和交通场景始终展示完整的帆船。
			var bare:bool=n>=0 and model.chapter=="jkl" and model.sites[n].effect!="sail"
			egg(v(0,-24),47,20,21,LAPIS)
			box(v(0,-14),48,5,21,MERINGUE)
			box(v(0,-21,16),31,2.4,3,LEMON)
			rod(v(0,-12),v(0,43),3.3,TOAST,true)
			if not bare:
				clip("sailcloth",v(0,-12))
				for s in [-1,1]:
					cone(v(16*s,12),17,23,8,IVORY if s<0 else CORAL,roll(0.35*s))
					bead(v(22*s,-22,18),4.9,SKY)
				star(v(-8,12,8),8.3,GOLD,Basis.IDENTITY)
				box(v(8,42),10,4,2,ROSE,roll(0.12))
				fixed()
			egg(v(0,-41),50,5,15,SKY)
		"bus","truck":
			var bus:=key=="bus"
			var coat:=LEMON if bus else CORAL
			box(v(0,-15),45,11,22,coat)
			if bus:
				box(v(0,7),44,20,22,LEMON_DROP)
				for depth in [-1,1]:
					for i in 4:box(v((i-1.5)*20,11,depth*21),8,10,3,0x70c2e4)
				box(v(0,28),42,4.5,21,MERINGUE)
				box(v(0,-8,22),42,2.4,3,CARAMEL)
			else:
				box(v(28,6),16,19,21,CORAL)
				box(v(30,12),13,8,22,SKY)
				box(v(-17,9),26,23,23,SEA_GLASS)
				box(v(-17,27),26,5,24,JADE)
				star(v(-17,7,23),12,IVORY,Basis.IDENTITY)
			for s in [-1,1]:
				for z in [-1,1]:_hubcap(v(29*s,-25,22*z),11,z)
			bead(v(43,-8,11),5.5,IVORY)
			bead(v(43,-8,-11),5.5,IVORY)
		"sled":
			for s in [-1,1]:
				var z:float=20*s
				rod(v(-43,-23,z),v(33,-23,z),4,LAPIS,true)
				rod(v(33,-23,z),v(44,-14,z),4,LAPIS,true)
				rod(v(44,-14,z),v(47,0,z),4,LAPIS,true)
				for x in [-25,21]:rod(v(x,-19,z),v(x,2,z),4,CORAL)
			for i in 4:box(v(0,2,-18+12*i),39,5,5.8,BISCUIT if i%2 else TOAST)
			rod(v(-32,0),v(-36,28),4,TOAST)
			box(v(-36,22),4,9,21,CARAMEL)
			heart(v(0,1,26),8.5,ROSE)
		"cart":
			for s in [-1,1]:
				for z in [-1,1]:_hubcap(v(24*s,-25,17*z),11,z)
			box(v(0,-11),37,12,20,ROSE)
			box(v(0,1),39,4,22,BISCUIT)
			box(v(0,4),33,2,17,CARAMEL)
			rod(v(-33,0),v(-47,23),3.4,BROWN,true)
			bead(v(-47,24),5.1,HONEY)
			star(v(0,-12,21),10,IVORY,Basis.IDENTITY)

func _hubcap(p:Vector3,r:float,s:int) -> void:
	coin(p,r,5,STEEL)
	clip("tire",p)
	coin(p+v(0,0,5*s),r*0.62,1.9,GLAZE)
	star(p+v(0,0,7*s),r*0.44,GOLD,Basis.IDENTITY)
	fixed()

func _mechanism(key:String,n:int) -> void:
	match key:
		"door","gate":_entryway(key=="gate",n)
		"box","crate","ball_in","lunchbox":_case(key,n)
		"ball_on","ball_under","chair":_hide_ball(key)
		"basket","hamper":_woven(key=="hamper")
		"compass","wheel":_dial(key=="compass",n)
		"lamp":
			disk(v(0,-38),24,6,20,BLUEBERRY)
			rod(v(0,-37),v(0,27),4,GOLD)
			bead(v(0,8),18,LEMON,0.96)
			cone(v(0,22),36,19,32,CANDY)
			disk(v(0,35),18,5,16,LEMON)
			disk(v(0,6),34,3,31,IVORY)
			star(v(0,18,27),8,MILK,Basis.IDENTITY)
			rod(v(22,5),v(22,-9),1.7,BROWN)
			bead(v(22,-10),4.2,ROSE)
		"bed":
			_feet()
			box(v(0,-14),45,8,31,TOAST)
			box(v(0,-2),44,7,30,CREAM)
			box(v(-39,5),5,24,31,TOAST)
			egg(v(-20,11),15,9,24,IVORY)
			box(v(16,9),27,6.4,28,LAVENDER)
			star(v(21,6,29),7.2,MILK,Basis.IDENTITY)
		"bucket":
			disk(v(0,-2),31,29,28,CORAL)
			disk(v(0,23),35,5.2,33,MILK)
			disk(v(0,26),29,3.6,27,CARAMEL)
			hoop(v(0,21),34,29,LEMON,Basis.IDENTITY)
			star(v(0,-4,29),13,MERINGUE,Basis.IDENTITY)
		"shovel":
			begin(Vector3.ZERO,roll(-0.4))
			rod(v(0,-22),v(0,31),4,TOAST)
			hoop(v(0,32),12,10,ROSE,Basis.IDENTITY)
			box(v(0,-20),18,16,6,LAPIS)
			egg(v(0,-31),18,10,6,LAPIS)
			rod(v(0,-2,6),v(0,-25,6),3.6,SKY,true)
			end()
		"button","lever":
			disk(v(0,-25),33,10,27,LAPIS)
			disk(v(0,-13),32,5,27,SEA_GLASS)
			clip("switch",v(0,-10),1 if key=="lever" else 0)
			if key=="button":
				disk(v(0,-2),24,12,22,RUBY)
				egg(v(0,9),24,7,22,0xff6c61)
				star(v(0,16),9.1,MERINGUE,tilt(-1.25))
			else:
				rod(v(0,-13),v(0,24),4.8,STEEL)
				bead(v(0,29),14.5,CHERRY)
				egg(v(-4,34,11),3.2,5,3,MERINGUE)
			fixed()
		"ramp":
			var b:=roll(-0.46)
			for side in [-1,1]:
				box(v(0,-3,24*side),48,5,4,JADE,b)
				box(v(-28,-19,18*side),6,23,6,BISCUIT)
			box(v(0,-6),48,5,21,TOAST,b)
			for j in 3:box(v(j*18-21,5-j*9),3,2.6,20,IVORY,b)
		"scale":_fruit_scale(n)

func _feet() -> void:
	for s in [-1,1]:
		for depth in [-1,1]:
			rod(v(31*s,-42,depth*21),v(29*s,-12,depth*19),5.5,HAZEL,true)

func _case(key:String,n:int) -> void:
	var closed:=key in ["box","lunchbox"]
	var stage_ball:bool=n>=0 and model.chapter=="home" and model.sites[n].effect=="ball"
	var tint:=SPEARMINT if key=="box" else CANDY if key=="lunchbox" else TOAST
	box(v(0,-5),37,24,29,tint)
	box(v(0,19),39,4,31,MERINGUE)
	box(v(0,21),33,3,25,0xa95f34)
	if key=="crate":
		for j in 3:box(v(0,7-j*12,29),36,4.7,2.5,BISCUIT)
		for s in [-1,1]:box(v(32*s,-5,31),4,24,3,HAZEL)
		box(v(0,-5,33),28,3,3,TOAST,roll(-0.46))
	else:
		box(v(0,-7,28),5,22,3,LEMON)
		heart(v(0,-5,31),11,MILK)
	if closed:
		box(v(0,24),39,6,31,tint)
		if key=="lunchbox":
			box(v(0,25),6,7,32,MILK)
			hoop(v(0,31),18,12,ROSE,Basis.IDENTITY)
		else:
			for s in [-1,1]:hoop(v(11*s,35),13,9,GOLD,roll(0.48*s))
			bead(v(0,32),6.9,LEMON)
	if key=="ball_in" or stage_ball:
		clip("pop_ball",v(0,23))
		begin(v(0,2),Basis.IDENTITY,0.43)
		ball()
		end()
		fixed()

func _hide_ball(key:String) -> void:
	var desk:=key in ["ball_under","desk"]
	var h:=18.0 if desk else -9.0
	for s in [-1,1]:
		for z in [-1,1]:rod(v(34*s,-43,23*z),v(34*s,h,23*z),5,HAZEL,true)
	box(v(0,h),42,5.8,30,BISCUIT)
	if not desk:
		for s in [-1,1]:rod(v(33*s,-11,-21),v(33*s,41,-21),4.4,TOAST,true)
		box(v(0,31,-22),34,11,6,TOAST)
		heart(v(0,32,-16),7.2,MILK)
	if key not in ["chair","desk"]:
		begin(v(0,-41 if desk else -6,12),Basis.IDENTITY,0.41)
		ball()
		end()

func _entryway(gate:bool,n:int) -> void:
	var arch:=0xc84f48 if gate else 0xc5723d
	var color:=LAPIS if gate else JADE
	for side in [-1,1]:
		var p:=v(36*side,-5)
		box(p,7,37,8,arch)
		disk(p+v(0,39),9.1,4,9,MILK)
		bead(p+v(0,46),6.5,GOLD)
	box(v(0,31),38,7,9,arch)
	egg(v(0,36),29,12,8,arch)
	heart(v(0,38,8),8,LEMON)
	box(v(0,-42),43,5,15,BISCUIT)
	var visible:bool=n>=0 and model.opened
	if visible:
		begin(v(0,-5,-5),Basis.IDENTITY,0.71 if model.chapter!="abc" else 0.45)
		if model.chapter=="abc":
			begin(v(0,-57))
			cottage()
			end()
		else:character("bear","bear")
		end()
	clip("hinge",v(-28,-4,7))
	box(v(0,-5,6),28,33,5,color)
	for i in 5:
		box(v(-22+11*i,-6,11),4.9,30,1.8,color if i%2 else mix_color(color,IVORY,0.16))
	if gate:
		for j in [-1,1]:box(v(j*10,-3,14),9,11,2,MILK)
		star(v(0,-5,16),9,GOLD,Basis.IDENTITY)
	else:
		hoop(v(0,10,14),9,9,GOLD,Basis.IDENTITY)
		bead(v(0,17,17),4.2,LEMON)
		box(v(0,-21,13),14,4.2,3,HAZEL)
		box(v(0,-18,15),15,1.8,2,BISCUIT)
	bead(v(19,-7,14),4.5,GOLD)
	fixed()

func _woven(closed:bool) -> void:
	hoop(v(0,9,-5),41,34,HAZEL,Basis.IDENTITY)
	box(v(0,-15),39,19,28,TOAST)
	for i in 4:box(v(0,1-i*10),41-i,3.8,30-i*0.5,BISCUIT)
	for k in 7:box(v(11*(k-3),-15,28.7),2.1,17,2,0xc5743d)
	if closed:
		box(v(0,7),43,6,31,ROSE)
		for i in 5:box(v((i-2)*16,12),5,1.7,31,GLAZE)
		for z in [-17,0,17]:box(v(0,13,z),42,2.1,3.8,CANDY)
		heart(v(0,-13,30),10,MILK)
	else:
		box(v(0,5),42,4.2,31,HONEY)
		box(v(0,7),34,2.4,24,CARAMEL)
		flower(v(-20,-13,31),10.4,MILK,Basis.IDENTITY)

func _dial(compass:bool,n:int) -> void:
	disk(v(0,-39),35,6,20,TOAST)
	rod(v(0,-39),v(0,0),6,HAZEL)
	coin(v(0,3),37.3,8,TOAST)
	coin(v(0,3,7),35,4,GLAZE)
	clip("dial",v(0,3))
	if compass:
		for j in 8:
			var b:=roll(TAU*j/8.0)
			egg(v(0,3,12)+b.y*28,2.8,5,1.8,GOLD if j%2 else LAPIS,b)
		for side in [-1,1]:
			begin(v(0,3,14),roll(PI*0.21 if side==1 else PI*1.21))
			cone(v(0,12),8,16,3,CHERRY if side==1 else JADE)
			end()
	else:
		for j in 8:
			var b:=roll(TAU*j/8.0)
			var tint:int=[RUBY,GOLD,LEMON,MARSH,JADE,SKY,VIOLET,PINK][j]
			var toy:bool=n>=0 and model.chapter=="jkl"
			if toy:
				rod(v(0,3,12),v(0,3,12)+b.y*44,3.3,TOAST,true)
				bead(v(0,3,12)+b.y*44,4.4,0x9d582e)
			else:
				egg(v(0,3,13)+b.y*20,8.2,13,5.4,tint,b)
	bead(v(0,3,17),8.7,GOLD)
	bead(v(0,3,23),4.8,MERINGUE)
	fixed()

func _fruit_scale(n:int) -> void:
	disk(v(0,-33),36,7,28,BLUEBERRY)
	coin(v(0,-7),25,14,CANDY)
	coin(v(0,-6,12),21,6,IVORY)
	for i in 7:
		var b:=roll((i-3)*0.41)
		box(v(0,-6,18)+b.y*16,1.6,2.4,1.2,LAPIS,b)
	var loaded:bool=n>=0 and not model.sites[n].cargo.is_empty()
	clip("needle",v(0,-6,19))
	rod(v(0,-6,20),v(0,8,20),2.4,ROSE,true)
	bead(v(0,-6,22),3.9,HONEY)
	fixed()
	disk(v(0,14),8,7,7,TOAST)
	var drop:=4 if loaded else 0
	egg(v(0,24-drop),43,8,29,JADE)
	disk(v(0,29-drop),39,3.5,27,0xccf4e5)
