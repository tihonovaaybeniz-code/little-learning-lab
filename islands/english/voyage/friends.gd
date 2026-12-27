extends "res://english/voyage/clay.gd"
## 玩具身上的眼睛、耳朵、四肢和尾巴分别绕接缝转动，操作时保留真实关节关系。

func _eyes(p:Vector3,w:float,asleep:bool=false) -> void:
	for s in [-1,1]:
		var q:=p+v(w*s,0)
		if asleep:
			rod(q+v(-5,1),q+v(0,-2),1.8,INK,true)
			rod(q+v(0,-2),q+v(5,1),1.8,INK,true)
		else:
			hinge("eyes",q)
			egg(q,w*.21,w*.29,w*.18,INK)
			bead(q+v(-w*.05,w*.10,w*.16),w*.079,GLAZE)
			latch()
		egg(q+v(w*s*.29,-w*.47,-1.2),w*.28,w*.124,2,PINK)

func kitten(asleep:bool=false) -> void:
	var fur:=0xffac55
	hinge("kitty_tail",v(27,-29,-8))
	rod(v(24,-29,-8),v(50,-22,-12),8,fur,true)
	rod(v(50,-22,-12),v(58,-3,-11),8,fur,true)
	rod(v(58,-3,-11),v(55,8,-10),8,MILK,true)
	latch()
	egg(v(0,-24),32,34,25,fur)
	egg(v(0,-24,17),20,25,12,VANILLA)
	for s in [-1,1]:
		egg(v(20*s,-50,12),15,10,14,MILK)
		hinge("kitty_paw",v(26*s,-11,8),s)
		egg(v(29*s,-22,15),10,19,11,fur,roll(.26*s))
		bead(v(33*s,-38,19),10.4,MILK)
		latch()
	hinge("head",v(0,-5))
	for s in [-1,1]:
		cone(v(s*29,42),17,21,15,fur,roll(-s*.32))
		cone(v(s*29,43,9),10,14,8,PINK,roll(-s*.32))
	egg(v(0,19,2),45,36,33,fur)
	for i in 3:egg(v((i-1)*10,47,21),3.6,8,3.8,HONEY,roll((i-1)*.19))
	for s in [-1,1]:
		egg(v(9*s,10,31),12,10,5,GLAZE)
		for j in 2:rod(v(34*s,11+j*5,23),v(51*s,8+j*11,17),1.28,ROAST,true)
	_eyes(v(0,22,32),17,asleep)
	egg(v(0,15,36),5.2,3.3,3.7,SPICE)
	latch()
	box(v(0,-11,23),23,4,5,TEAL)
	bead(v(0,-16,29),6.5,GOLD)

func bear_head(p:Vector3,s:float,asleep:bool=false,puppy:bool=false) -> void:
	begin(p,Basis.IDENTITY,s)
	hinge("head",v(0,-27))
	var fur:=0xc67843 if not puppy else 0xe6a568
	for side in [-1,1]:
		if puppy:
			hinge("flop",v(34*side,20),side)
			egg(v(41*side,-1,-1),15,29,12,ROAST,roll(.26*side))
			latch()
		else:
			bead(v(30*side,24),15,fur)
			bead(v(31*side,26,8),9,PEACH)
	egg(v(0,0),40,34,30,fur)
	egg(v(0,-9,27),18,14,8,CREAM)
	_eyes(v(0,4,27),17,asleep)
	egg(v(0,-5,35),6.5,4.2,4,INK)
	for side in [-1,1]:
		egg(v(3.6*side,-12,35),4,1.5,1,ROAST,roll(side*.32))
	latch()
	end()

func teddy(p:Vector3,s:float,action:String="") -> void:
	begin(p,Basis.IDENTITY,s)
	egg(v(0,-26),32,31,26,TOAST)
	egg(v(0,-29,19),20,21,10,CREAM)
	for side in [-1,1]:
		hinge("paw_"+action,v(27*side,-10,2),side)
		egg(v(34*side,-24,3),12,19,13,TOAST,roll(.3*side))
		bead(v(39*side,-37,5),11.5,PEACH)
		latch()
		hinge("foot_"+action,v(17*side,-38,0),side)
		egg(v(21*side,-50,11),16,13,20,TOAST)
		egg(v(21*side,-50,27),10,8,5,PEACH)
		latch()
	bear_head(v(0,19),1.0,action=="sleep")
	for side in [-1,1]:egg(v(9*side,-14,23),11,7,6,CHERRY,roll(.26*side))
	bead(v(0,-14,29),6.5,GOLD)
	end()

func bunny(p:Vector3,s:float,action:String) -> void:
	begin(p,Basis.IDENTITY,s)
	egg(v(0,-25),28,28,22,GLAZE)
	egg(v(0,-27,17),20,19,8,PEACH)
	for side in [-1,1]:
		hinge("bunny_"+action,v(10*side,26),side)
		egg(v(14*side,43),10,24,10,MILK,roll(-side*.24))
		egg(v(14*side,44,6),5,17,5,PINK,roll(-side*.24))
		latch()
		hinge("paw_"+action,v(24*side,-17),side)
		egg(v(29*side,-23,13),9,17,10,GLAZE,roll(.5*side))
		latch()
		egg(v(19*side,-53,9),16,11,15,MILK)
	egg(v(0,8),40,31,31,GLAZE)
	_eyes(v(0,11,28),16)
	egg(v(0,8,31),4.4,3,3,ROSE)
	for side in [-1,1]:egg(v(3.7*side,2,31),4,1.6,1.7,INK,roll(.38*side))
	painted_heart(v(0,-27,25),8,CHERRY)
	end()

func piglet(p:=Vector3.ZERO,s:=1.0) -> void:
	begin(p,Basis.IDENTITY,s)
	egg(v(0,-22),42,32,30,0xff94a9)
	for side in [-1,1]:
		hinge("flop",v(31*side,40),side)
		cone(v(31*side,43,-3),19,18,15,PINK,roll(-side*.55))
		cone(v(31*side,44,4),11,12,10,ROSE,roll(-side*.55))
		latch()
		disk(v(24*side,-49,12),11,10,12,0xff9eb2)
		disk(v(24*side,-57,12),11.7,4,12,SPICE)
	egg(v(0,14),50,42,35,0xffa7b7)
	_eyes(v(0,21,31),22)
	hinge("snout",v(0,6,36))
	egg(v(0,5,35),21,15,11,0xfb648b)
	for side in [-1,1]:egg(v(7*side,5,44),3.7,5.6,2,0xa3385e)
	latch()
	painted_heart(v(40,39,16),8,CHERRY)
	end()

func squirrel(p:Vector3,s:float) -> void:
	begin(p,Basis.IDENTITY,s)
	hinge("bush",v(26,-30))
	egg(v(40,2,-19),27,45,20,SPICE,roll(-.42))
	egg(v(52,18,-12),15,23,13,PEACH,roll(-.42))
	latch()
	egg(v(0,-24),26,31,21,HONEY)
	egg(v(0,-27,16),18,21,8,CREAM)
	for side in [-1,1]:
		cone(v(23*side,39),10,16,10,BROWN,roll(-side*.16))
		egg(v(16*side,-47,12),14,8,12,BROWN)
		egg(v(20*side,-23,22),10,16,9,BROWN,roll(-side*.53))
	egg(v(0,14),37,30,29,HONEY)
	_eyes(v(0,16,26),16)
	for side in [-1,1]:
		egg(v(side*9,3,25),13,11,8,MILK)
		box(v(side*2.7,-5,31),2.4,4.7,2.8,GLAZE)
	bead(v(0,9,33),4,INK)
	end()

func small_chick(p:Vector3,k:float) -> void:
	begin(p,Basis.IDENTITY,k)
	egg(v(0,0),11,12,9,LEMON)
	cone(v(0,0,10),3,3,3,PAPAYA,tilt(PI/2))
	for side in [-1,1]:
		bead(v(4*side,3,8),1.6,INK)
		egg(v(side*9,-2),3,6,4,GOLD,roll(.42*side))
	end()

func little_hen() -> void:
	egg(v(0,-19),44,36,36,GLAZE)
	for side in [-1,1]:
		rod(v(17*side,-39,3),v(17*side,-57,4),4.5,PAPAYA)
		egg(v(side*18,-58,10),15,4,12,HONEY)
		hinge("hen_wing",v(side*36,-5,2),side)
		for n in 3:egg(v(side*(39+7*n),-12-5*n,5),11,20,11,0xffdb91,roll(side*(.16+n*.25)))
		latch()
	hinge("head",v(0,-2))
	for n in 3:egg(v((n-1)*11,48-n*2),9,14,10,CHERRY,roll(.3-.1*n))
	egg(v(0,16,1),35,34,31,MILK)
	_eyes(v(0,18,30),15)
	egg(v(0,1,29),6,11,6,CHERRY)
	cone(v(0,10,35),10,10,8,GOLD,tilt(PI/2))
	latch()

func running_dog() -> void:
	egg(v(-9,-17),35,25,25,TOAST)
	hinge("wag",v(-38,-12,-5))
	egg(v(-48,1,-5),9,20,11,ROAST,roll(.6))
	latch()
	for side in [-1,1]:
		for front in [-1,1]:
			hinge("run_leg",v(-8+front*19,-25,side*12),side*front)
			egg(v(-8+front*19,-37,side*12),8,18,9,TOAST)
			egg(v(-4+front*19,-53,side*12),13,7,10,MILK)
			latch()
	bear_head(v(16,15,5),.9,false,true)
	box(v(13,-12,19),22,4,7,ROSE)
	box(v(-21,8,-5),18,15,15,TEAL)
	rod(v(-28,23,-3),v(-14,23,-3),4,GOLD,true)
	star(v(-23,10,11),10,GOLD,Basis.IDENTITY)

func ladybug() -> void:
	# 三对足从胸腹侧面伸出。翅鞘打开后仍有一对浅色内翅。
	egg(v(0,-11),31,40,22,INK)
	for side in [-1,1]:
		for j in 3:
			var base:=v(23*side,7-18*j,-3)
			rod(base,base+v(19*side,-4*j),3.3,INK,true)
			rod(base+v(19*side,-4*j),base+v(28*side,-6-5*j),2.8,INK,true)
		hinge("wings",v(4*side,16),side)
		egg(v(16*side,-17,-8),16,36,8,CHALK,roll(side*.14))
		egg(v(17*side,-14,12),16,37,14,CHERRY,roll(.08*side))
		for j in 3:bead(v((15+j%2*7)*side,2-j*16,24),5.3,INK)
		latch()
		rod(v(10*side,37,1),v(20*side,57),2,INK,true)
		bead(v(20*side,57),4.6,CHERRY)
	egg(v(0,24,7),27,22,22,INK)
	for side in [-1,1]:
		bead(v(side*11,27,26),7.2,MILK)
		bead(v(side*11,26,32),4,INK)
		bead(v(side*11-1,28,35),1.6,GLAZE)
		egg(v(side*3,16,27),3,1.1,1,GLAZE,roll(.39*side))
