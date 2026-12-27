extends "res://islets/village.gd"

func kite() -> void:
	moving(Motion.ROCK,v(0,62),1.0,1.15)
	begin(v(0,72),roll(-0.29))
	for i in 4:
		begin(Vector3.ZERO,roll(PI*i/2))
		box(v(12,12),13.7,13.7,6.3,[ROSE,LEMON,MINT,SKY][i],roll(0.0))
		end()
	for i in [-1,1]:
		rod(v(-28,-28*i,5.8),v(28,28*i,5.8),1.4,CREAM)
	star(v(0,0,7),9,LEMON,Basis.IDENTITY)
	rod(v(-25,-25),v(-9,-54),1.8,BROWN)
	for x in [-1,1]:
		egg(v(-17+6*x,-41),7.8,4.7,4.4,accent,roll(0.3*x))
	end()
	fixed()

func sports() -> void:
	for s in [-1,1]:
		hoop(v(30*s,78,-9),21,19,LEMON,Basis.IDENTITY)
	box(v(0,14),40,12,29,BROWN)
	box(v(0,16,27),26,8,4,LEMON)
	disk(v(0,39),11,20,11,HONEY)
	egg(v(0,73),38,33,31,GOLD)
	disk(v(0,91),36,6.8,31,LEMON)
	star(v(0,74,31),16.5,MILK,Basis.IDENTITY)
	moving(Motion.FLOAT,v(0,111),0.0,1.6)
	star(v(0,110),16,GOLD,Basis.IDENTITY)
	fixed()

func ball() -> void:
	bead(v(0,53),49,MILK)
	for a in [-1.05,0.0,1.05]:
		egg(v(0,53),12,49.8,49.8,accent if a==0.0 else second,roll(a))
	coin(v(0,53,47),13,3.5,LEMON)
	star(v(0,52,50),9.7,MILK,Basis.IDENTITY)

func gem() -> void:
	for i in 3:
		var a := (1-i)*0.45
		begin(v(13*(i-1),14),roll(a),1.0-0.25*abs(i-1))
		var c:int = [accent,second,SKY][i]
		disk(v(0,38),15,39,16,c)
		cone(v(0,85),15,12,16,c)
		egg(v(-6,52,13),2.9,14.0,2.2,CREAM)
		end()
	star(v(37,83),11.5,MILK,Basis.IDENTITY,1.0)
	star(v(-41,38),9.7,LEMON,Basis.IDENTITY,1.0)

func acorn() -> void:
	begin(v(0,56),roll(-0.18))
	egg(v(0,-9),37,44,36,TOAST)
	egg(v(0,21),44,24,43,BROWN)
	disk(v(0,13),42,7,42,BROWN)
	rod(v(0,33),v(5,59),5,BROWN)
	egg(v(27,46),26,9,7,LEAF,roll(0.23))
	merry(v(0,-10,33),13.9)
	end()

func firefly() -> void:
	var points := [v(0,11),v(-21,29),v(-47,50),v(-45,86),v(-22,113),v(9,115),v(30,88),v(29,55),v(8,45),v(-9,65),v(5,77)]
	for i in range(1,points.size()):
		rod(points[i-1],points[i],3.7,LEAF,true)
	moving(Motion.FIREFLY,v(22,40),0.7,1.1)
	bead(v(24,45),18,LEMON,1.0)
	bead(v(34,60,4),13,BROWN)
	for s in [-1,1]:
		egg(v(12+9*s,62,0),9,18,8,MILK,roll(0.87*s))
		bead(v(35+4*s,62,15),2.2,MILK)
	fixed()

func bell() -> void:
	hoop(v(0,99),17,17,second,Basis.IDENTITY)
	bead(v(0,23),16,HONEY)
	egg(v(0,65),38,40,32,GOLD)
	disk(v(0,39),45,12,34,GOLD)
	disk(v(0,35),48,6,35,LEMON)
	star(v(0,64,30),17,MILK,Basis.IDENTITY)

func brush_pot() -> void:
	for i in 3:
		brush(v(8*i-8,14,-7),0.41-0.41*i,[ROSE,MINT,LILAC][i],0.95)
	box(v(0,35,0),31,30,21,second)
	box(v(0,63,0),35,6.2,22,CREAM)
	flower(v(0,35,23),15,accent,Basis.IDENTITY)

func houseplant() -> void:
	egg(v(0,27),30,24,24,TOAST)
	disk(v(0,44),33,7,24,CREAM)
	for i in 5:
		var spin := roll((i-2)*0.56)
		egg(v(0,44)+spin.y*32,11,35,9,LEAF if i%2==0 else LIME,spin)
	flower(v(-3,74,14),22.7,accent,Basis.IDENTITY)

func bow() -> void:
	for s in [-1,1]:
		box(v(22*s,34),13,31,9,accent,roll(s*0.63))
		egg(v(24*s,73),31,22,20,accent,roll(0.4*s))
		egg(v(30*s,72,10),18,12,14,second,roll(0.36*s))
	bead(v(0,68,13),19,LEMON)
	star(v(0,68,30),12,MILK,Basis.IDENTITY)

func buoy_ring() -> void:
	hoop(v(0,58),51,51,MILK,Basis.IDENTITY)
	for i in 4:
		var b := roll((i+0.5)*PI/2)
		egg(v(0,58)+b.y*43.5,17,9.5,9.1,accent,b)
	star(v(0,58),14,LEMON,Basis.IDENTITY)

func trophy_sun() -> void:
	begin(v(0,61))
	moving(Motion.TWIRL,Vector3.ZERO,0.0,0.18)
	for i in 11:
		var angle := i*TAU/11
		egg(roll(angle).y*49,5.5,11.7,5.4,GOLD,roll(angle))
	fixed()
	bead(Vector3.ZERO,39,LEMON)
	merry(v(0,0,36),14)
	end()

func flag_pick(p:Vector3,k:float,sgn:int) -> void:
	begin(p,FACE,k)
	rod(v(0,1),v(0,68),2.9,TOAST)
	bead(v(0,68),5.0,GOLD)
	for i in 3:
		var x := (7+i*12)*sgn
		egg(v(x,57+sin(i)*3),10,9-i,3,accent)
	star(v(14*sgn,57,3),5.2,MILK,Basis.IDENTITY)
	end()

func float_bubbles(p:Vector3) -> void:
	for i in 3:
		var center := p + v((i%2)*14,21*i,0)
		moving(Motion.FIREFLY,center,1.83*i,1.14)
		var r := 9.2-i*2
		bead(center,r,mix_color(SKY,MILK,0.25),0.82)
		bead(center+v(-0.35,0.5,0.66)*r,r*0.25,0xffffff,1.0)
		fixed()

func picnic_blanket(p:Vector3) -> void:
	begin(p,yaw(-0.25))
	box(v(0,1.3),40,1.7,28,CREAM)
	for i in 3:
		box(v((i-1)*22,3.2),5.5,0.4,27,accent)
		box(v(0,3.5,(i-1)*18),39,0.5,4.5,mix_color(accent,MILK,0.4))
	apple(v(0,14,3),11.8,ROSE)
	end()

func tape_measure() -> void:
	coin(v(-8,51),46,24,accent)
	coin(v(-8,51,21),41,7,CREAM)
	coin(v(-8,51,27),34,5,second)
	hoop(v(-8,51,32),29,29,MILK,Basis.IDENTITY)
	hoop(v(-8,51,33),17,17,MILK,Basis.IDENTITY)
	box(v(29,11,32),35,8.8,4.5,LEMON)
	for i in 9:
		box(v(7+i*6,14,37),1.1,3.9 if i%2==0 else 1.9,1.0,BROWN)
	box(v(63,11,34),4.4,11,5.8,TOAST)

func crane() -> void:
	for s in [-1,1]:
		rod(v(-41+10*s,12),v(-41+10*s,100),4.1,GOLD)
		rod(v(-41,116),v(-41+27*s,98),2.1,BROWN)
	for i in 4:
		var a := 10 if i%2==0 else -10
		rod(v(-41-a,15+20*i),v(-41+a,35+20*i),3.2,HONEY)
	box(v(-41,9),25,8,20,accent)
	box(v(0,98),70,7,10,GOLD)
	box(v(-41,80,10),23,15,11,second)
	box(v(-33,83,20),12,9,3,CREAM)
	rod(v(-41,116),v(46,101),1.7,BROWN)
	bead(v(-41,117),5.5,CORAL)
	moving(Motion.ROCK,v(30,95),0.38,1.33)
	for s in [-1,1]:
		rod(v(30+7*s,92),v(30+7*s,62),1.33,DARK)
		rod(v(30,59),v(30+18*s,42),1.67,BROWN)
		disk(v(30+12*s,44),7,4,7,accent)
	bead(v(30,60),5.3,second)
	box(v(30,30),26,12,16,accent)
	star(v(30,30,17),9,MILK,Basis.IDENTITY)
	fixed()

func capacity() -> void:
	for i in 3:
		var high := 30+17*i
		begin(v((i-1)*35,7))
		disk(v(0,48),15.6,43,14.3,0xc7e9ef)
		disk(v(0,91),17.9,5,15.5,MILK)
		disk(v(0,91),13,5.7,11.6,SKY)
		disk(v(0,high*0.5+5),15.9,high*0.5,15.0,[accent,second,ROSE][i])
		for mark in 4:
			box(v(-4,20+mark*17,14.3),6.3 if mark%2==0 else 3.7,1.6,2.1,MILK)
		end()
	box(v(0,13),60,6,23,TOAST)
	box(v(0,38,17),60,5.4,6.7,TOAST)
	for s in [-1,1]:
		box(v(56*s,31),4.1,21,18,TOAST)

func rain_drop() -> void:
	moving(Motion.FLOAT,v(0,60),0.51,1.19)
	egg(v(0,48),37,39,34,SKY)
	cone(v(0,84),31,35,28,SKY)
	merry(v(0,46,32),13)
	egg(v(-12,68,26),5,10,2.9,MILK,roll(-0.38))
	fixed()
	disk(v(0,8),54,5,38,0x4dbdc9)
	hoop(v(0,15,1),55,34,CREAM,tilt(1.42))

func balance() -> void:
	disk(v(0,10),33,8.8,23,second)
	disk(v(0,55),5.5,46,6,GOLD)
	star(v(0,112),12,GOLD,Basis.IDENTITY)
	begin(v(0,90))
	moving(Motion.ROCK,Vector3.ZERO,0.0,1.49)
	rod(v(-53,0),v(53,0),4.0,TOAST,true)
	for s in [-1,1]:
		begin(v(48*s,0))
		# 两个托盘依靠重力垂下，托盘相对横杆的摆角与横杆相反。
		moving(Motion.ROCK,Vector3.ZERO,PI,1.49)
		for edge in [-1,1]:
			rod(v(0,0),v(edge*21,-47),1.43,BROWN)
		disk(v(0,-48),25,5,22,GOLD)
		if s<0:
			apple(v(0,-31,6),13.6,ROSE)
		else:
			egg(v(0,-30,6),12.5,14,12.5,LIME)
			egg(v(6,-17,3),8,3.5,4.8,LEAF,roll(0.42))
		fixed()
		end()
	fixed()
	bead(v(0,0,8),8.4,accent)
	end()

func sunshine_clock() -> void:
	begin(v(0,62))
	for i in 12:
		var b := roll(i*TAU/12.0)
		egg(b.y*53,5.2,9.9,7.8,GOLD,b)
	coin(v(0,0),46,14,HONEY)
	coin(v(0,0,12),43,6,LEMON)
	coin(v(0,0,18),37,4,MILK)
	for i in 12:
		var b := roll(i*TAU/12.0)
		bead(v(0,0,22)+b.y*31,3.4 if i%3==0 else 2.2,accent)
	moving(Motion.CLOCK,v(0,0,23),0.0,-0.025)
	rod(v(0,0,23),v(-15.58846,9,23),3.2,second,true)
	fixed()
	moving(Motion.CLOCK,v(0,0,25),0.0,-0.3)
	rod(v(0,0,25),v(0,26,25),2.4,accent,true)
	fixed()
	bead(v(0,0,27),5.5,GOLD)
	end()

func portions() -> void:
	begin(v(0,60))
	coin(v(0,0),60,8,second)
	coin(v(0,0,8),54,6,CREAM)
	coin(v(0,0,14),48,9,TOAST)
	coin(v(0,0,21),44,5.8,MILK)
	for i in 4:
		begin(v(0,0,27),roll(PI*i/2))
		rod(v(0,0),v(0,46),2.4,TOAST)
		bead(v(19,19,3),9.7,ROSE)
		egg(v(13,26,5),8,3.2,3.6,LEAF,roll(-0.56))
		end()
	end()

func broadcast() -> void:
	box(v(0,51),60,39,19,second)
	box(v(0,52,18),53,33,4,MILK)
	var values := [36,19,28]
	for i in 3:
		var x := 29*i-29
		var h:float = values[i]
		box(v(x,26+h*0.5,23),10.8,h*0.5,4.5,[GOLD,SKY,MINT][i])
	bead(v(-29,73,27),7.8,LEMON)
	egg(v(0,57,27),5.2,9,4.8,OCEAN)
	cloud(v(29,66,26),0.27,0xbee5ed)
	for s in [-1,1]:
		box(v(37*s,11),12,6,10,BROWN)
		rod(v(0,86),v(26*s,114),2.2,BROWN)
		bead(v(26*s,114),5,accent)

func tent() -> void:
	for s in [-1,1]:
		box(v(31*s,55),12.4,58,27,accent,roll(s*0.52))
		rod(v(s*62,4,27),v(0,105,27),3.6,CREAM,true)
		egg(v(s*44,32,29),8.5,23,3.7,second,roll(0.55*s))
	cone(v(0,48,-1),56,42,13,TOAST)
	cone(v(0,43,19),28,28,7,BROWN)
	pennant(v(0,99,13),second)
	egg(v(22,13,25),20,8.4,14,LEAF)
	flower(v(30,24,38),9.8,GOLD,Basis.IDENTITY)

func lantern() -> void:
	hoop(v(0,90),27,30,BROWN,Basis.IDENTITY)
	disk(v(0,20),34,7,29,second)
	egg(v(0,48),26,32,24,LEMON,Basis.IDENTITY,1.0)
	for s in [-1,1]:
		rod(v(27*s,20),v(27*s,72),3.4,BROWN)
	star(v(0,50,24),15,CREAM,Basis.IDENTITY,1.0)
	cone(v(0,81),38,12,31,accent)
	bead(v(0,95),7.2,BROWN)
