extends "res://islets/friends.gd"
## 沿街小屋与交通工具采用实厚屋檐、玻璃窗格、凸起木料和不同的门洞构图。

func round_window(p:Vector3,r:float,frame:=CREAM) -> void:
	coin(p,r,r*0.15,frame)
	coin(p+v(0,0,r*0.135),r*0.77,r*0.12,SKY if not night else LEMON)
	box(p+v(0,0,r*0.27),r*0.08,r*0.81,r*0.068,frame)
	box(p+v(0,0,r*0.27),r*0.81,r*0.08,r*0.069,frame)

func door(p:Vector3,r:float,paint:int) -> void:
	begin(p,Basis.IDENTITY,r)
	box(v(0,0.76),1.0,0.76,0.17,CREAM)
	coin(v(0,1.44),1,0.17,CREAM)
	box(v(0,0.71,0.15),0.82,0.71,0.12,paint)
	coin(v(0,1.38,0.15),0.82,0.12,paint)
	bead(v(0.49,0.98,0.30),0.136,GOLD)
	heart(v(0,1.58,0.29),0.32,MILK)
	end()

func pennant(p:Vector3,c:int) -> void:
	rod(p,p+v(0,24),1.7,BROWN)
	bead(p+v(0,23),3.2,LEMON)
	egg(p+v(11,17),10.9,5.7,2.7,c,roll(-0.08))
	egg(p+v(21,19),6.6,5.1,2.1,c,roll(0.30))

func cottage(barn:=false) -> void:
	var wall := BERRY if barn else CREAM
	var roof := 0x495c8d if barn else accent
	box(v(0,41),54,40,31,wall)
	egg(v(0,75),42,32,30,wall)
	box(v(35,92,-8),8,18,9,TOAST)
	box(v(35,109,-8),10,4.5,10,BROWN)
	for s in [-1,1]:
		box(v(31*s,86),41,9,37,roof,roll(-s*0.54))
		egg(v(31*s,84,36),40,5.1,6.4,mix_color(roof,MILK,0.25),roll(-s*0.54))
		round_window(v(36*s,45,31),10.6,TOAST if not barn else CREAM)
	if barn:
		box(v(0,30,32),22,27,4,MILK)
		box(v(0,30,36),18,24,3,BROWN)
		for s in [-1,1]:
			rod(v(-16,30-21*s,40),v(16,30+21*s,40),2.6,MILK)
		coin(v(0,73,27),11,4.3,MILK)
		star(v(0,73,33),8.6,GOLD,Basis.IDENTITY)
	else:
		door(v(0,3,31),18.7,second)
		round_window(v(0,78,30),12,TOAST)
	box(v(0,6,31),28,6,16,TOAST)

func castle(sand:=false) -> void:
	var stone := 0xf1bb66 if sand else second
	for s in [-1,1]:
		var offset := v(45*s,0)
		disk(offset+v(0,39),20.6,37,20.6,stone)
		disk(offset+v(0,73),23.0,5,23,CREAM)
		if sand:
			for j in 5:
				var b := yaw(j*TAU/5)
				box(offset+v(0,81)+b.z*15.1,6.6,7.5,5.4,stone,b)
		else:
			cone(offset+v(0,93),24,21,24,accent)
			bead(offset+v(0,115),4.4,GOLD)
		round_window(offset+v(0,52,20),8)
	box(v(0,34),45,28,21,stone if sand else CREAM)
	for i in 5:
		box(v(i*14-28,62),5.1,8.8,20,stone if sand else CREAM)
	door(v(0,5,22),16.8,HONEY if sand else accent)
	disk(v(0,74,-7),20,22,21,stone)
	disk(v(0,93,-7),24,5.5,24,CREAM)
	pennant(v(0,98,-7),ROSE)
	star(v(0,79,15),10,LEMON,Basis.IDENTITY)

func tower(kind:String) -> void:
	var coast := kind=="lighthouse"
	var clock := kind=="clock"
	disk(v(0,13),41,11,33,second)
	disk(v(0,53),27,42,23,CREAM)
	if coast:
		for i in 2:
			disk(v(0,28+i*38),27.6,9,23.6,accent)
		round_window(v(0,47,23),8.8,TOAST)
	elif clock:
		door(v(0,8,24),11.5,BROWN)
		coin(v(0,62,21),23,3.5,accent)
		coin(v(0,62,24),18,2.5,MILK)
		for i in 12:
			bead(v(0,62,27)+roll(i*PI/6.0).y*14.2,1.3,BROWN)
		rod(v(0,62,29),v(0,74,29),1.65,DARK)
		rod(v(0,62,29),v(8,59,29),1.65,DARK)
		bead(v(0,62,29),2.6,HONEY)
	else:
		door(v(0,8,24),11.5,BROWN)
		hoop(v(0,55,24),14.5,14.5,accent,Basis.IDENTITY)
	disk(v(0,89),35,6,31,accent)
	disk(v(0,100),26,12,22,GOLD if coast else SKY)
	for i in 4:
		var theta := PI*i/3.0
		rod(v(26*cos(theta),90,22*sin(theta)),v(26*cos(theta),111,22*sin(theta)),2.0,BROWN)
	cone(v(0,117),34,9.8,31,accent)
	bead(v(0,126),4.3,LEMON)

func windmill() -> void:
	disk(v(-10,45,-8),30,43,26,CREAM)
	disk(v(-10,9,-8),35,7,30,TOAST)
	cone(v(-10,95,-8),36,23,31,accent)
	door(v(-13,5,21),13.7,second)
	begin(v(0,75,26))
	moving(Motion.TWIRL,Vector3.ZERO,0.52,-0.39)
	for i in 4:
		begin(Vector3.ZERO,roll(i*PI/2.0))
		rod(v(0,0),v(0,48),3.6,TOAST)
		box(v(3,32,4),7.9,16,3.1,MILK)
		for j in 3:
			box(v(3,21+10*j,7),8,1.5,0.9,second)
		end()
	bead(v(0,0,7),10.0,HONEY)
	fixed()
	end()

func blocks() -> void:
	for s in [-1,1]:
		box(v(38*s,19),21,18,19,second if s==1 else accent)
		disk(v(38*s,53),19,17,19,LEMON if s==1 else MINT)
		cone(v(38*s,87),22,19,22,accent if s==1 else second)
		bead(v(38*s,111),6.7,GOLD)
	box(v(0,65),43,8,23,TOAST)
	box(v(0,87),17,14,16,MILK)
	disk(v(0,108),11,12,11,ROSE)
	hoop(v(0,32,4),25,27,MILK,Basis.IDENTITY)

func market(bread:bool) -> void:
	for s in [-1,1]:
		box(v(48*s,50),4.2,45,4,BROWN)
	box(v(0,26),56,25,24,TOAST)
	for i in 9:
		box(v(12*i-48,26,22),4,20,3,0xfabb6c)
	box(v(0,46,8),61,5.4,27,CREAM)
	box(v(0,94),63,11,30,BROWN)
	for i in 9:
		var c := accent if i%2==0 else MILK
		box(v(14*i-56,97,5),7.7,12,31,c,tilt(0.23))
		egg(v(14*i-56,83,32),7.4,10,6,c)
	if bread:
		for i in 3:
			begin(v(-29+i*29,61,12),roll(-0.32+i*0.07))
			egg(Vector3.ZERO,12.4,19,10,TOAST)
			for j in 2:
				egg(v(0,-3+j*9,8.8),7.8,1.9,2.4,CREAM,roll(-0.37))
			end()
		hoop(v(0,27,29),15,15,CREAM,Basis.IDENTITY)
	else:
		for i in 4:
			apple(v(-39+i*26,62,11),12.9,LIME if i%2==0 else ROSE)
		heart(v(0,26,29),12,MILK)
	star(v(0,109,18),12.1,LEMON,Basis.IDENTITY)

func mushroom() -> void:
	egg(v(0,42),35,38,28,CREAM)
	disk(v(0,70),54,9,38,MILK)
	egg(v(0,83),54,32,39,accent)
	for q in [v(-27,86,30),v(5,99,34),v(32,79,31)]:
		egg(q,8.8,7.7,3.4,MILK)
	door(v(0,4,26),15.3,TOAST)
	round_window(v(22,48,22),8.3,BROWN)
	flower(v(-26,22,25),12,second,Basis.IDENTITY)

func treehouse() -> void:
	tree(v(0,2,-26),1.2,"leaf",LEAF)
	rod(v(-14,0,-4),v(-8,90,-16),14.7,BROWN)
	box(v(0,46),56,5,20,TOAST)
	begin(v(0,47),Basis.IDENTITY,0.61)
	cottage()
	end()
	for s in [-1,1]:
		rod(v(16+s*9,0,18),v(21+s*9,45,11),2.4,TOAST)
	for i in 5:
		rod(v(7+i,7+i*8,18-i),v(26+i,7+i*8,18-i),2.3,CREAM)
	egg(v(-27,10,0),15,9,10,LIME)

func mailbox() -> void:
	disk(v(0,9),34,7,23,second)
	disk(v(0,34),8,23,8,BROWN)
	box(v(0,65),46,25,26,accent)
	egg(v(0,87),46,20,25,accent)
	box(v(0,81,24),28,5.2,5,DARK)
	box(v(0,88,27),30,2.2,3,LEMON)
	begin(v(-5,60,34),roll(-0.18))
	box(Vector3.ZERO,26,15,3,CREAM)
	for s in [-1,1]:
		rod(v(s*24,13,3),v(0,-2,3),1.7,HONEY)
	heart(v(0,-2,5),7.6,ROSE)
	end()
	pennant(v(48,87,6),GOLD)

func closet() -> void:
	box(v(0,58),56,54,23,TOAST)
	box(v(18,58,21),36,49,5,CREAM)
	box(v(-32,58,25),17,49,8,second)
	box(v(0,112,1),60,6,25,accent)
	bead(v(-24,57,33),4.2,GOLD)
	rod(v(-14,96,28),v(49,96,28),2.2,BROWN)
	hoop(v(17,91,30),7.4,7.4,HONEY,Basis.IDENTITY)
	for s in [-1,1]:
		rod(v(17,84,30),v(17+21*s,74,30),2.1,HONEY)
		egg(v(17+s*15,72,33),8.6,8,5.4,accent)
	box(v(17,66,33),13.4,14,6,accent)
	cone(v(17,50,33),27,23,12,accent)
	egg(v(17,29,33),26,5.5,11,accent)
	box(v(17,57,39),14,3,4,MILK)
	heart(v(17,57,44),6.5,ROSE)

func train() -> void:
	for i in 3:
		var p := v(37*i-39,22,21)
		coin(p,18,8,BROWN)
		coin(p+v(0,0,8),12.6,3,second)
		bead(p+v(0,0,12),5.3,CREAM)
	box(v(0,37),65,9,21,accent)
	box(v(-29,68),26,28,20,second)
	box(v(-29,73,19),18,15,5,CREAM)
	box(v(-29,73,23),14,11,3.1,SKY)
	box(v(-29,96),33,6,24,accent)
	disk(v(29,58),22,30,18,LEMON,roll(PI/2))
	disk(v(55,58),23,4,21,HONEY,roll(PI/2))
	disk(v(39,83),10,10,10,BROWN)
	disk(v(39,94),13,4,12,accent)
	star(v(23,59,19),12.7,accent,Basis.IDENTITY)
	moving(Motion.FLOAT,v(31,106),0.22,2.35)
	bead(v(33,108),7.1,MILK)
	bead(v(19,117),9.2,MILK)
	egg(v(4,121),10.4,6.1,7,MILK)
	fixed()

func boat() -> void:
	moving(Motion.SAIL,v(0,55),0.38,1.12)
	egg(v(0,32),62,23,28,accent)
	box(v(0,45),67,5.7,28,MILK)
	box(v(0,37,24),46,3.1,3.1,LEMON)
	rod(v(0,46),v(0,117),3.1,TOAST)
	for s in [-1.0,1.0]:
		cone(v(s*18,78),22,27,7,CREAM if s==-1.0 else second,roll(0.36*s))
		bead(v(s*31,29,25),4.6,SKY)
	star(v(0,67,13),11.2,LEMON,Basis.IDENTITY)
	egg(v(12,114),13,5.4,4,ROSE)
	fixed()
	for s in [-1,1]:
		egg(v(37*s,12,19),30,4,12,SKY)

func plane() -> void:
	moving(Motion.SAIL,v(0,57),1.1,1.46)
	begin(v(0,58),roll(0.2))
	egg(v(-12,1),54,17,19,accent)
	egg(v(-53,15),10.6,23,10,accent,roll(0.41))
	egg(v(-9,-10,15),16,35,15,second,roll(-0.61))
	egg(v(-1,14,-14),15,31,15,second,roll(-0.61))
	egg(v(11,12,1),19,15,15,SKY)
	for i in 3:
		coin(v(-34+i*17,5,17),5.5,2.7,CREAM)
	disk(v(38,0),16,7,16,CREAM,roll(PI/2))
	bead(v(47,0),9.6,TOAST)
	var pivot := v(50,0)
	moving(Motion.TWIRL,pivot,0.0,2.8)
	egg(pivot,5.6,24,6.1,second)
	bead(pivot+v(0,0,4),7.8,BROWN)
	fixed()
	end()
	fixed()

func rocket() -> void:
	moving(Motion.FLOAT,v(0,58),0.12,1.7)
	begin(v(0,63),roll(-0.36))
	for s in [-1.0,1.0]:
		egg(v(s*21,-26),10,24,11,accent,roll(0.49*s))
	egg(v(0,-43),10.8,19.3,10.8,GOLD)
	disk(v(0,-35),15.4,5.8,16.5,second)
	egg(v(0,7),24,47,24,MILK)
	cone(v(0,44),18,17,18,accent)
	coin(v(0,12,21),13,4,second)
	coin(v(0,12,26),9.6,2,SKY)
	bead(v(-3,16,28),2.9,MILK)
	end()
	fixed()
	cloud(v(-33,12),0.48)
	star(v(-42,87),13,LEMON,Basis.IDENTITY,1.0)
