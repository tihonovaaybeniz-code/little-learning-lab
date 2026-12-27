extends "res://islets/accessories.gd"
## 动手创作岛的主展品提取课程中最醒目的形状，副展品提示另一种画法。

func toy_car() -> void:
	begin(v(0,10))
	egg(v(-8,51),39,39,25,accent)
	egg(v(-8,53,6),32,29,21,SKY)
	box(v(-8,65,28),3.5,17,3.1,accent)
	box(v(0,34),64,17,27,accent)
	egg(v(60,33,13),9,10,11,LEMON)
	box(v(0,23,23),64,5,7,CREAM)
	for s in [-1.0,1.0]:
		begin(v(s*37,14,25))
		coin(Vector3.ZERO,20,8,DARK)
		coin(v(0,0,7),14.0,4,MILK)
		moving(Motion.TWIRL,v(0,0,9),0.0,-0.57)
		star(v(0,0,12),10.0,second,Basis.IDENTITY)
		fixed()
		end()
	heart(v(0,38,29),8,MILK)
	end()

func keyboard() -> void:
	for s in [-1,1]:
		rod(v(46*s,3),v(44*s,44),6.3,BROWN)
	box(v(0,69),59,39,25,accent)
	box(v(0,108),64,5.7,29,second)
	box(v(0,72,27),42,19,3.8,CREAM)
	box(v(0,40,18),62,12,26,second)
	for i in 8:
		box(v(13.8*i-48.3,47,34),6.3,7.5,16,MILK)
	for i in [0,1,3,4,5]:
		box(v(13.8*i-41.4,52,33),4.6,6,11.3,DARK)
	for s in [-1,1]:
		egg(v(15*s-4,68,34),6.4,4.2,3,ROSE,roll(0.31))
		box(v(15*s,75,34),1.6,9.8,2.4,ROSE)
	box(v(0,84,34),16,2.8,2.3,ROSE)

func drum() -> void:
	disk(v(0,50),46,34,39,accent)
	for i in range(7):
		var az := PI*i/6.0
		var tip := v(45*cos(az),50+29*(1-2*(i%2)),38*sin(az))
		bead(tip,5.7,LEMON)
		if i>0:
			var prev := v(45*cos(az-PI/6),50-29*(1-2*(i%2)),38*sin(az-PI/6))
			rod(prev,tip,2.5,GOLD)
	for s in [-1,1]:
		disk(v(0,50+31*s),49,5.7,42,CREAM)
		rod(v(39*s,88),v(-21*s,111),3.6,BROWN)
		bead(v(-21*s,111),8.4,second)
	star(v(0,49,39),12.4,MILK,Basis.IDENTITY)

func gown() -> void:
	rod(v(0,0),v(0,111),4.7,BROWN)
	disk(v(0,7),28,5,19,TOAST)
	bead(v(0,114),9.6,TOAST)
	for s in [-1,1]:
		rod(v(0,100),v(35*s,89),4.3,BROWN)
		bead(v(29*s,87,2),13.8,second)
	box(v(0,79,5),23.2,17,12,accent)
	cone(v(0,50,5),49,30,21,accent)
	egg(v(0,21,5),49,6.7,20,second)
	box(v(0,66,19),22,5,4,MILK)
	heart(v(0,66,23),8,ROSE)
	for i in 5:
		star(v((i-2)*14,33+4*(i%2),22),4.6,MILK,Basis.IDENTITY)

func dome() -> void:
	disk(v(0,40),41,34,31,CREAM)
	egg(v(0,76),42,33,32,second)
	disk(v(0,72),46,6.6,35,accent)
	bead(v(0,111),7.7,GOLD)
	door(v(0,15,31),17.2,accent)
	for s in [-1,1]:
		round_window(v(29*s,49,22),9.4,TOAST)
	for j in 3:
		box(v(0,15-j*5,34+8*j),21+3*j,3.4,10,TOAST if j%2==0 else BROWN)

func spotlight() -> void:
	for s in [-1,1]:
		rod(v(0,52),v(24*s,0),3.9,BROWN,true)
	rod(v(0,52),v(0,73),4.5,DARK)
	begin(v(0,78),roll(-0.39))
	disk(v(0,0),25,28,22,second,roll(PI/2))
	disk(v(-24,0),28,6,23,accent,roll(PI/2))
	disk(v(25,0),29,5.5,27,accent,roll(PI/2))
	disk(v(32,0),26,4,23,LEMON,roll(PI/2),1.0)
	for side in [-1,1]:
		box(v(42,side*23),12,3.8,18,accent,roll(side*0.47))
	star(v(0,0,24),12.9,GOLD,Basis.IDENTITY)
	end()
	bead(v(0,55,14),8.4,HONEY)

func shadow_puppet() -> void:
	box(v(0,61),65,49,11,second)
	box(v(0,63,11),57,42,5,LEMON)
	var silhouette := 0x483955
	bead(v(0,62,23),18,silhouette)
	egg(v(0,34,21),22,14,10,silhouette)
	for s in [-1,1]:
		egg(v(9*s,85,19),5.3,14,6,silhouette,roll(-0.19*s))
		egg(v(23*s,36,19),11,5.4,6,silhouette,roll(s*0.73))
		bead(v(8*s,62,39),2.6,MILK)
	box(v(0,12),69,7,12,accent)
	star(v(0,112,9),12,LEMON,Basis.IDENTITY)

func mirror() -> void:
	begin(v(0,65))
	egg(v(0,0),46,56,12,accent)
	egg(v(0,0,8),40,50,10,CREAM)
	egg(v(0,0,13),37,47,9,SKY)
	bead(v(0,-4,22),25.7,LEMON)
	merry(v(0,-3,45),10.1)
	for s in [-1,1]:
		egg(v(10*s,22,28),14,7,7,PINK,roll(s*0.43))
	bead(v(0,19,31),7,ROSE)
	star(v(-29,21,19),10,MILK,Basis.IDENTITY,1.0)
	star(v(27,-23,20),8,MILK,Basis.IDENTITY,1.0)
	end()
	box(v(0,10),33,8,14,TOAST)

func cog(p:Vector3,r:float,c:int,angular_speed:float) -> void:
	begin(p,Basis.IDENTITY,r)
	moving(Motion.TWIRL,Vector3.ZERO,0.15,angular_speed)
	coin(v(0,0),0.80,0.18,c)
	for i in 9:
		var b := roll(TAU*i/9)
		box(b.y*0.84,0.146,0.16,0.128,c,b)
	coin(v(0,0,0.17),0.48,0.107,CREAM)
	coin(v(0,0,0.28),0.29,0.06,second)
	fixed()
	end()

func automaton() -> void:
	for s in [-1,1]:
		box(v(14*s,13),10.4,11,11,second)
		box(v(30*s,45),8.4,9.8,8.4,GOLD)
		rod(v(30*s,46),v(47*s,34),4.4,BROWN)
		bead(v(48*s,33),10,second)
	box(v(0,41),25,20,16,accent)
	heart(v(0,43,17),11.4,MILK)
	box(v(0,84),38,23,21,second)
	box(v(0,82,21),28,16,5.3,CREAM)
	merry(v(0,83,27),13)
	for s in [-1,1]:
		disk(v(39*s,82),13.2,5.7,12,accent,roll(PI/2))
	rod(v(0,106),v(0,118),2.4,TOAST)
	bead(v(0,118),6.8,GOLD)

func moon() -> void:
	# 沿半圆逐步缩窄两端，月牙的空心处保留底图。
	for i in 15:
		var u := i/14.0
		var theta := lerpf(PI*0.28,PI*1.7,u)
		var r := 4.0+15.5*sin(PI*u)
		var center := v(7+39*cos(theta),65+42*sin(theta),0)
		bead(center,r,LEMON)
	star(v(23,61,0),22.8,GOLD,Basis.IDENTITY,1.0)
	star(v(40,99,2),9.8,MILK,Basis.IDENTITY,1.0)
	cloud(v(5,18,17),1.12)

func book() -> void:
	for s in [-1,1]:
		begin(v(0,58),roll(s*0.126))
		box(v(30*s,0),31,44,8.9,accent)
		box(v(28*s,0,7),29,40,6,MILK)
		if s<0:
			flower(v(-29,14,14),14,second,Basis.IDENTITY)
			for j in 2:
				box(v(-30,-12-10*j,14),18-j*4,2.3,2,SKY)
		else:
			star(v(28,-13,14),14.3,GOLD,Basis.IDENTITY)
			cloud(v(28,11,14),0.43,SKY)
		end()
	rod(v(0,17,12),v(0,98,12),2.3,TOAST)
	heart(v(0,103,14),12.6,ROSE)

func chatter() -> void:
	for sign_x in [-1,1]:
		var p := v(17*sign_x,65-16*sign_x,14*sign_x)
		egg(p,40,25,17,second if sign_x==1 else accent)
		cone(p+v(sign_x*16,-17,0),11,15,10,second if sign_x==1 else accent,roll(PI+sign_x*0.31))
		for i in 3:
			bead(p+v(14*(i-1),0,16),4.6,MILK)

func invention() -> void:
	cog(v(-28,44,-12),38,second,0.38)
	cog(v(31,31,-5),30.6,accent,-0.42)
	bead(v(7,89,6),29,LEMON,1.0)
	disk(v(7,63,6),15,9,15,GOLD)
	for i in 3:
		disk(v(7,49+5*i,6),16,2.7,14,CREAM if i%2==0 else BROWN)
	for s in [-1,1]:
		rod(v(7,68,28),v(7+s*11,94,33),2,TOAST)
		egg(v(7+s*40,103),3.8,9,4,LEMON,roll(-s*0.82))
	star(v(7,95,35),9,MILK,Basis.IDENTITY)
