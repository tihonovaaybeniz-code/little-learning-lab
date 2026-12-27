extends "res://islets/mementos.gd"
## 主题装饰均为原创玩具动物。它们与页面左下角真正的节日伙伴分层，避免抢走引导位置。

func sunflower(tall:=false) -> void:
	var y := 80.0 if tall else 76.0
	rod(v(0,2,-2),v(0,y-3,-2),5.8,LEAF)
	for s in [-1,1]:
		egg(v(s*16,19,1),25,10,8.6,LIME,roll(s*0.44))
		egg(v(s*18,19,8),14,1.4,2,LEAF,roll(s*0.44))
	begin(v(0,y))
	moving(Motion.ROCK,Vector3.ZERO,0.8,1.0)
	for i in 9:
		var b := roll(TAU*i/9)
		egg(b.y*32,13.9,17.4,10,accent if i%3==0 else second,b)
	egg(v(0,0,8),27,26,16,LEMON)
	merry(v(0,1.4,22.2),10.2)
	fixed()
	end()

func butterfly() -> void:
	begin(v(0,61),roll(0.125))
	moving(Motion.FLOAT,Vector3.ZERO,0.7,1.95)
	for s in [-1,1]:
		var b := roll(-0.73*s)
		egg(v(31*s,19),24,37,11,accent,b)
		egg(v(28*s,-16),23,24,9,second,roll(0.49*s))
		egg(v(35*s,22,9),14,25,3.7,mix_color(accent,MILK,0.52),b)
		egg(v(36*s,24,12),8.5,10,3.5,MILK)
		egg(v(29*s,-20,8),11.5,12,4.2,LEMON)
		star(v(29*s,-20,12),7.6,MILK,Basis.IDENTITY)
		rod(v(0,22,7),v(12*s,48,6),2.0,BROWN)
		bead(v(12*s,48,6),4.8,BROWN)
	egg(v(0,-3,12),10,32,10,BROWN)
	bead(v(0,20,16),14,GOLD)
	merry(v(0,20,29.0),5.5)
	fixed()
	end()

func rabbit() -> void:
	egg(v(0,34,-3),27,32,21,MILK)
	for s in [-1,1]:
		egg(v(13*s,100),10.9,27,10.9,MILK,roll(-s*0.24))
		egg(v(13.3*s,102,7.5),5.9,18.5,3.8,PINK,roll(-s*0.24))
		egg(v(17*s,10,8),14,10,13,CREAM)
	egg(v(0,69),37,32,30,MILK)
	merry(v(0,70,28),14.6)
	egg(v(0,69,30),4,2.4,3.5,ROSE)
	carrot(v(5,31,21),0.84,-0.57)
	for s in [-1,1]:
		egg(v(19*s,32,21),10,14,10,MILK,roll(s*0.83))

func bear(dog:=false) -> void:
	var coat := 0xe6a35d if dog else 0xd98950
	egg(v(0,36),32,31,31,coat)
	egg(v(0,30,25),18,20,9,CREAM)
	for s in [-1,1]:
		if dog:
			egg(v(s*39,73,2),15,31,13,BROWN,roll(s*0.20))
		else:
			bead(v(s*30,102),15.5,coat)
			bead(v(s*30,103,7),10.7,PINK)
		egg(v(36*s,35),12,20,13,coat,roll(s*-0.5))
		egg(v(23*s,13,17),16,13,14,coat)
		egg(v(23*s,13,28),9,7,4,CREAM)
	egg(v(0,78),40,34,34,coat)
	egg(v(0,72,31),17,13.5,9,CREAM)
	for s in [-1,1]:
		bead(v(s*17,83,30),4.85,DARK)
		bead(v(s*17-1,84,34),1.5,MILK)
	egg(v(0,76,41),6.8,4.8,4.3,DARK)
	for s in [-1,1]:
		egg(v(3*s,67,39),4.3,1.7,1.8,DARK,roll(s*0.35))
		egg(v(9*s,47,29),11,6,6,accent,roll(0.28*s))
	bead(v(0,47,33),6,GOLD)

func frog() -> void:
	egg(v(0,13),60,10,35,LEAF)
	egg(v(0,33),33,29,29,0x8ac949)
	egg(v(0,28,19),20,16,10,CREAM)
	egg(v(0,65),47,29,32,LIME)
	for s in [-1,1]:
		bead(v(24*s,88,6),19,LIME)
		bead(v(24*s,90,17),13,MILK)
		bead(v(24*s,90,26),8.4,DARK)
		bead(v(24*s-2,93,32),2.7,MILK)
		egg(v(5*s,60,32),6,1.9,1.8,DARK,roll(0.4*s))
		egg(v(30*s,65,24),7.8,4.8,4.4,PINK)
		egg(v(30*s,29,17),11,16,10,LEAF,roll(0.54*s))
		egg(v(31*s,21,28),15,6.5,10,LIME)
	for i in 3:
		var q := v(-64+i*10,52+21*i,10)
		moving(Motion.FIREFLY,q,1.9*i,1.55)
		bead(q,4.0+i,LEMON,1.0)
		fixed()
	flower(v(44,30,29),12.8,MILK,Basis.IDENTITY)

func hippo() -> void:
	egg(v(0,36),38,33,30,LILAC)
	hoop(v(0,31),62,50,accent,tilt(1.15))
	for s in [-1,1]:
		bead(v(35*s,99,0),13,LILAC)
		bead(v(35*s,100,7),8.6,PINK)
		egg(v(40*s,43,17),12,15.7,13.4,LILAC,roll(0.31*s))
	egg(v(0,80),44,32,34,LILAC)
	for s in [-1,1]:
		bead(v(19*s,88,31),4.4,DARK)
		bead(v(19*s-1,89,35),1.45,MILK)
		egg(v(12*s,44,39),5.8,8.8,4.4,MILK)
	egg(v(0,65,29),40,20,20,0xe0b7f1)
	for s in [-1,1]:
		egg(v(18*s,68,46),4.4,3.6,3.9,PLUM)

func whale() -> void:
	moving(Motion.SAIL,v(0,49),0.7,1.21)
	egg(v(11,50),53,35,36,OCEAN)
	egg(v(15,33,14),42,17,25,SKY)
	egg(v(-45,57),24,14,15,OCEAN,roll(-0.5))
	for s in [-1,1]:
		egg(v(-58+9*s,76,2),7.5,17.8,8.6,OCEAN,roll(-0.76*s))
	egg(v(-4,35,31),17,9.4,8.1,OCEAN,roll(-0.4))
	bead(v(35,53,32),6.1,DARK)
	bead(v(33,55,36),1.8,MILK)
	egg(v(30,46,33),6.4,3.1,2.6,PINK)
	egg(v(53,40,22),6.9,2.0,2.6,DARK,roll(0.1))
	for s in [-1,1]:
		egg(v(8*s,98),3.9,14.5,4.5,SKY,roll(0.51*s))
		egg(v(17*s,107),8.7,6,7.7,SKY,roll(-0.28*s))
		bead(v(24*s,97,1),3.2,SKY)
	fixed()
	for i in 3:
		egg(v(39*i-39,13-i%2*4,15),26,8.6,15,0xc8f6f5)

func fish(p:Vector3,k:float) -> void:
	moving(Motion.SAIL,p,0.13,1.46)
	begin(p,roll(0.18),k)
	egg(v(0,0),37,26,22,accent)
	egg(v(-4,0),12,26.9,22.4,CREAM)
	for s in [-1,1]:
		egg(v(-39,8*s),10,17,7,second,roll(0.47*s))
	bead(v(17,5,20),5.8,DARK)
	bead(v(15,6,25),1.65,MILK)
	egg(v(-5,-6,22),12,7,5.5,second,roll(0.36))
	end()
	fixed()

func snail() -> void:
	egg(v(0,26),61,17,28,GOLD)
	egg(v(41,50,9),22,31,24,LEMON)
	for x in [29,50]:
		rod(v(x,65,8),v(x+5,93,8),2.4,HONEY)
		bead(v(x+5,94,8),7.5,GOLD)
	bead(v(43,56,32),4.2,DARK)
	bead(v(42,58,35),1.4,MILK)
	egg(v(39,48,32),5.1,2.2,2.3,PINK)
	bead(v(-17,66),39,accent)
	hoop(v(-17,64,31),23,23,CREAM,Basis.IDENTITY)
	bead(v(-16,64,39),9,second)
	flower(v(-37,95,23),11,LEMON,Basis.IDENTITY)

func bee() -> void:
	moving(Motion.SAIL,v(0,60),1.17,1.2)
	for s in [-1,1]:
		egg(v(12*s,96),12,23,10,MILK,roll(-0.36*s))
	egg(v(0,60),47,34,34,LEMON)
	egg(v(-12,60),10,34,33.6,BROWN)
	egg(v(-31,60),7,26.7,26.8,BROWN)
	egg(v(22,61,9),31,30,28,LEMON)
	merry(v(29,62,35),10.9)
	for s in [-1,1]:
		var tip := v(30+13*s,100,14)
		rod(v(29+s*8,82,14),tip,1.9,BROWN)
		bead(tip,5.1,BROWN)
	fixed()
	flower(v(-22,20,13),17.6,accent,Basis.IDENTITY)

func snowman() -> void:
	bead(v(0,36),33,MILK)
	bead(v(0,76),27,MILK)
	disk(v(0,56),31,5.6,28,accent)
	box(v(13,44,27),7,18,3.6,accent,roll(0.22))
	disk(v(0,96),29,5,25,second)
	disk(v(0,107),20,11,20,second)
	disk(v(0,102),20.5,3,21,LEMON)
	merry(v(0,78,25),10.8)
	egg(v(5,74,28),9,3.4,4.1,HONEY,roll(-0.22))
	for s in [-1,1]:
		rod(v(s*24,40,2),v(s*44,59,2),3.1,BROWN,true)
		egg(v(s*47,62,2),7.2,11,8.1,accent,roll(-0.55*s))
	for i in 2:
		bead(v(-4,29+i*13,32),3.1,BROWN)

func tooth() -> void:
	for s in [-1,1]:
		egg(v(17*s,41),16,32,19,MILK,roll(s*0.14))
		egg(v(16*s,72),28,35,29,MILK,roll(-0.21*s))
	egg(v(0,67,10),33,31,22,MILK)
	merry(v(0,68,31),14)
	star(v(-41,99,12),13.6,LEMON,Basis.IDENTITY,1.0)
	begin(v(44,8),roll(-0.17))
	rod(v(0,0),v(0,90),5.8,accent,true)
	for i in 6:
		box(v(-9,62+5*i,0),10.5,2.1,5.2,SKY if i%2==0 else OCEAN)
	end()

func stage_masks() -> void:
	box(v(0,67,-19),66,51,18,PLUM)
	for s in [-1,1]:
		egg(v(59*s,63,0),16,52,14,BERRY)
		egg(v(31*s,104,3),40,15,12,ROSE,roll(s*0.22))
	disk(v(0,14),77,11,36,accent)
	star(v(0,109,11),12,LEMON,Basis.IDENTITY)
	for s in [-1,1]:
		begin(v(s*24,57+6*s,17-s*7),roll(-0.14*s))
		bead(Vector3.ZERO,25,LEMON if s==-1 else SKY)
		merry(v(0,2,23),10.0,1 if s>0 else 0)
		end()
