extends "res://islets/lantern/garden.gd"
## 后六盏是小剧场、梳妆台、衣橱、积木街、森林乐队和窗前的夜空。
func sculpt_playroom(which:int) -> void:
	match which:
		0:_parcel()
		1:_birthday()
		2:_bouquet()
		3:_wings()
		4:_mirror()
		5:_grin()
		6:_bonnet()
		7:_wool()
		8:_armoire()
		9:_tower()
		10:_house()
		11:_beach_ball()
		12:_grove()
		13:_maracas()
		14:_snare()
		15:_window()
		16:_crescent()
		17:_star()

func _parcel() -> void:
	# 四面盒壁围出真正的盒腔，盖子沿后沿开合，金星从盒中升起。
	box(v(0,5),47,5,36,0xca3860)
	for s in [-1,1]:
		box(v(0,33,s*33),46.7,32,3.5,0xfb5574)
		box(v(43.2*s,33),3.9,32,33.8,0xf14471)
		box(v(0,33,s*36.3),8.7,32,1.64,AMBER)
		box(v(47.2*s,33),1.35,32,7.2,AMBER)
		star(v(s*24,31,36.7),8.75,CREAM,roll(s*0.18))
	hinge(&"surprise",v(0,40))
	star(v(0,40),22.5,GOLD,Basis.IDENTITY,LIT)
	smile(v(0,41.8,5.97),6.65)
	wick(v(0,40,5.8))
	fixed()
	hinge(&"lid",v(0,64,-34))
	box(v(0,70),50,8,39,PINK)
	box(v(0,70),9.1,8.66,40.1,AMBER)
	box(v(0,70),50.7,8.22,7.9,AMBER)
	bow_at(v(0,90,5),23.2,ROSE,tilt(-0.25))
	fixed()

func _birthday() -> void:
	disk(v(0,6),60,6,53,PINK)
	disk(v(0,11),57,4.1,51,MILK)
	disk(v(0,34),50,21,46,0xe58355)
	disk(v(0,34),50.8,4.8,46.6,IVORY)
	disk(v(0,51),52,8.2,48,0xff99ac)
	for i in 10:
		var a := i*TAU/10.0
		egg(v(46.4*sin(a),51,42*cos(a)),8.1,10.2+(i%3)*1.8,7.8,0xff99ac)
	disk(v(0,72),36,16,33,0xffb967)
	disk(v(0,86),37.4,6.5,34,IVORY)
	for i in 6:
		var a := TAU*i/6.0
		egg(v(34*sin(a),72,31*cos(a)),4.5,4.5,4.5,ROSE if i%2 else IVORY)
	for s in [-1,1]:
		_berry(v(s*27,97,4),10)
	for i in 3:
		var x := (i-1)*13
		var h := 12+4*(i%2)
		disk(v(x,92+h),3.91,h,3.91,SKY if i%2 else BLUSH)
		for j in 2:
			disk(v(x,99+j*8),4.12,1.72,4.12,MILK,roll(-0.111))
		var p := v(x,92+2*h)
		hinge(&"flame",p,i*1.47)
		stamp(Extra.DROP,p+v(0,8),v(5.87,11.2,5.87),AMBER,Basis.IDENTITY,LIT)
		egg(p+v(0,6,4.6),2.71,5.62,2.12,LEMON,Basis.IDENTITY,LIT)
		if i==1:
			wick(p+v(0,7))
		fixed()

func _bouquet() -> void:
	for s in [-1,1,0]:
		hinge(&"balloon",v(0,17),s)
		var center := v(35*s,120-32*absf(s),10 if s==0 else -3.2)
		var tint := ROSE if s==0 else (SKY if s<0 else AMBER)
		line(v(0,10),center-v(0,25),1.23,IVORY)
		cone(center-v(0,29),5,6,5,tint)
		egg(center,26.7,32.4,25,tint,roll(-0.21*s),0.83)
		egg(center+v(-10,15,20),3.6,6.4,2.1,IVORY,roll(-0.48),LIT)
		if s==0:
			glazed_heart(center+v(0,0,24.5),11.4,IVORY)
			wick(center+v(0,0,17))
		else:
			star(center-v(0,0,24),9.45,IVORY,roll(0.23*s),LIT)
		fixed()
	stamp(Extra.BOWL,v(0,14),v(20,14,17),PINK)
	bow_at(v(0,26,16),13.4,ROSE)

func _wings() -> void:
	flower(v(-5,12,7),17.3,BLUSH,tilt(-0.68))
	leaf_pair(v(9,1,1),19,LEAF)
	line(v(0,13,-11),v(0,93,-11),1.77,AMBER,BRASS)
	hinge(&"butterfly",v(0,78))
	begin(v(0,80),tilt(-0.125))
	for s in [-1,1]:
		hinge(&"wing",Vector3.ZERO,s)
		egg(v(32*s,15,-3),26.1,39.3,9.1,VIOLET,roll(-0.61*s))
		egg(v(34*s,17,0),22.2,33.2,9.1,0xfa7cad,roll(-0.61*s))
		egg(v(27*s,-23,-2),22.1,26,9.1,0x3772bd,roll(0.66*s))
		egg(v(27*s,-23,2.8),17.7,22.1,8.2,0x64dcd7,roll(0.66*s))
		egg(v(35*s,21,9.1),9.4,13,2.4,LEMON,roll(-0.46*s))
		star(v(28*s,-21,10.9),8.9,IVORY,roll(0.22*s),LIT)
		bead(v(46*s,33,7.2),3.7,IVORY,LIT)
		fixed()
		line(v(0,19,2),v(s*14,49,8),1.8,DARK)
		bead(v(s*14,49,8),4.3,AMBER,BRASS)
	egg(v(0,-7,7),11.1,30.4,10.7,COCOA)
	egg(v(0,-7,12),11.7,6.1,8.2,AMBER)
	bead(v(0,16,9),15.9,AMBER)
	smile(v(0,17,24.6),6.1)
	wick(v(0,5,16))
	end()
	fixed()

func _mirror() -> void:
	disk(v(0,6),58,6.4,31.7,0xbd6b50)
	disk(v(0,12),54.5,5.52,30.7,AMBER,Basis.IDENTITY,BRASS)
	for s in [-1,1]:
		line(v(51*s,12),v(54*s,83),3.64,AMBER,BRASS)
		bead(v(54*s,79),7.26,AMBER,BRASS)
	hinge(&"mirror",v(0,78))
	begin(v(0,78),tilt(-0.179))
	disk(v(0,0),53,7.46,62,0xca733a,tilt(PI/2),BRASS)
	disk(v(0,0,4.5),49.5,5.67,58.6,0xffdd85,tilt(PI/2),BRASS)
	disk(v(0,0,9),43.6,3.64,52.2,0x82dcee,tilt(PI/2),SILVER)
	loop(v(0,0,12),46,55,1.64,IVORY,tilt(PI/2))
	# 镜背的蝴蝶由四片珐琅和一颗长珠镶成，随镜框一起转。
	for s in [-1,1]:
		egg(v(12*s,7,-7.4),11,15.4,2.71,CREAM,roll(-0.48*s))
		egg(v(10*s,-8,-7.8),8.77,11,2.71,0x58c8b7,roll(0.58*s))
		line(v(0,10,-9),v(s*6,17,-8.7),1.44,COCOA)
	egg(v(0,0,-10.1),4.15,13,3.21,ROSE)
	hinge(&"shine",v(-17,21,13))
	star(v(-17,21,13),11.2,MILK,roll(-0.135),LIT)
	star(v(-28,7,13),4.85,IVORY,Basis.IDENTITY,LIT)
	wick(v(-15,18,15))
	fixed()
	glazed_heart(v(0,58,7),11.4,RUBY)
	end()
	fixed()

func _grin() -> void:
	disk(v(0,6.2),34,6.3,26,LILAC)
	line(v(0,9),v(0,48),5.1,AMBER,BRASS)
	hinge(&"smile",v(0,76))
	begin(v(0,76),tilt(-0.187))
	coin(v(0,0),55.4,11.3,0xff9147)
	coin(v(0,0,4.2),51.1,10.2,0xffd344,Basis.IDENTITY,LIT)
	smile(v(0,3,15.2),20.6,true)
	bow_at(v(-35,38,9),16.6,ROSE,roll(0.49))
	wick(v(0,0,13))
	end()
	fixed()

func _bonnet() -> void:
	disk(v(0,6),39,6,30,AUBURN)
	disk(v(0,12),32.7,4.2,23.6,0xffc677)
	line(v(0,13),v(0,71),7.9,AUBURN,WOOD)
	bead(v(0,67),20.9,0xffc677)
	hinge(&"bonnet",v(0,69))
	begin(v(0,69),tilt(0.08))
	disk(v(0,0),65,4.9,51,0xf3a847,Basis.IDENTITY,WEAVE)
	loop(v(0,1),65.3,51.8,3.1,IVORY)
	stamp(Extra.CROWN,v(0,20.4),v(41,23,37),0xffc654,Basis.IDENTITY,WEAVE)
	disk(v(0,12),42,6.34,38,ROSE)
	bow_at(v(0,12,38),18.2,RUBY)
	flower(v(20,18,32),9.7,IVORY,tilt(-0.213))
	wick(v(0,13,35))
	end()
	fixed()

func _wool() -> void:
	disk(v(0,5),48,5.4,32.9,COCOA)
	line(v(0,9,-7),v(0,133,-7),4.65,0xbe773b,WOOD)
	line(v(-47,113,-7),v(47,113,-7),4,0xf19c52,WOOD)
	for s in [-1,1]:
		bead(v(48*s,113,-7),6.15,AMBER,BRASS)
		hinge(&"scarf",v(s*14,109),s)
		var end := 16 if s==1 else 35
		var x:float = s*15.7
		box(v(x,(end+108)*0.5,13),13.9,(108-end)*0.5,6.22,0xff5669,roll(0.037*s),WEAVE)
		for i in 3:
			box(v(x,end+9+i*8.9,14),14.11,2.77,6.23,IVORY if i!=1 else GOLD,roll(0.079*s),WEAVE)
		for i in 5:
			line(v(x+(i-2)*5.29,end+1,12),v(x+(i-2)*5.97,end-10,13),2.1,RUBY)
		fixed()
	for i in 2:
		loop(v(0,105+13*i),43,27,10.2,0xff7681 if i==1 else 0xf34061,roll((i-0.5)*0.1),WEAVE)
		egg(v(0,104+13*i,23),41,10.4,8,0xff7681 if i==1 else 0xf34061,roll((i-0.5)*0.11))
	flower(v(-9,112,33),12.8,IVORY,tilt(-0.106))
	wick(v(-8,111,31))

func _armoire() -> void:
	box(v(0,74,-24),51,64.3,4.52,0x854b3b)
	box(v(0,75,-17),45.7,51.9,2.8,0x53365c)
	box(v(0,15),54,10.3,29,0xbd6841)
	box(v(0,15,29),47.72,7.9,2.66,0xffb66d)
	coin(v(0,15,33),4.2,2.23,GOLD,Basis.IDENTITY,BRASS)
	box(v(0,75,-28.9),38,48,1.88,0xb86946)
	coin(v(0,78,-31),16.5,3.12,AMBER,Basis.IDENTITY,BRASS)
	coin(v(0,78,-33.8),12.5,2.25,JADE)
	for i in 4:
		bead(v(4.82*(1-2*(i%2)),78+4.82*(1-2*(i/2)),-35.74),2.26,COCOA)
	box(v(0,133),54,6,30.4,0xf3a755)
	egg(v(0,138),46,10,18,0xd27f4e)
	star(v(0,139,17),9.6,GOLD,Basis.IDENTITY,LIT)
	line(v(-46,114),v(46,114),2.4,AMBER,BRASS)
	line(v(0,114),v(0,104),2.1,IVORY)
	for s in [-1,1]:
		line(v(0,104),v(s*28,91),2.37,IVORY)
		box(v(48*s,74),4.9,66,25,0xc77843)
		box(v(42*s,7),8.1,7.1,24.1,0x874533)
		box(v(s*18.4,86,5),11.2,9.8,4.75,SKY,roll(-0.54*s))
	box(v(0,75,6),16,20,4.4,SKY)
	box(v(0,66,7),18.77,3.4,5.12,IVORY)
	cone(v(0,52,4),27.2,21.8,11.2,0x3bcac8)
	for s in [-1,1]:
		hinge(&"closet",v(s*46,76,27),s)
		box(v(s*23,76,28),22.9,51.9,3.47,0xfca35a)
		box(v(s*23,78,31),17.6,43.2,2.1,0xffc378)
		bead(v(s*8.7,75,35.3),4.91,AMBER,BRASS)
		flower(v(23*s,99,34.5),8.1,IVORY,Basis.IDENTITY,BLUSH)
		fixed()
	wick(v(0,123,25))

func _tower() -> void:
	for s in [-1,1]:
		var x:float = s*25
		var h := 38 if s==1 else 61
		hinge(&"blocks",v(x,0),0.0 if s==1 else 1.0)
		box(v(x,h*0.5),23.7,h*0.5,23.5,0x42c3ba if s==1 else SKY)
		coin(v(x,h*0.5,23.6),11.3,2.84,IVORY)
		star(v(x,h*0.5,26.1),7.97,AMBER,Basis.IDENTITY,LIT)
		# 上层在随塔身弹起的同时再跳一拍，落地时仍堆在原来那层上。
		hinge(&"blocks",v(x,h),2.0 if s==1 else 3.0)
		disk(v(x,h+14.9),21.5,15,21.5,AMBER if s==1 else BLUSH)
		cone(v(x,h+46),23.9,18.5,23.9,CORAL if s==1 else LEMON)
		if s==-1:
			wick(v(x,h+39,8))
		fixed()
		fixed()

func _house() -> void:
	box(v(0,7),54.5,7.15,36.1,0xc07745)
	box(v(0,48),48.6,39.8,32,0xffd078)
	box(v(0,51,-32.7),23,22,2.56,IVORY)
	box(v(0,51,-35.1),19,18,1.51,0xfcaf45,Basis.IDENTITY,LIT)
	box(v(0,51,-37),1.81,18.4,1.34,IVORY)
	box(v(0,51,-37),19.4,1.81,1.34,IVORY)
	box(v(0,27,-36),27,3,5.42,0xdb6842)
	box(v(0,87),31.2,31.2,30.8,0xffd078,roll(PI/4))
	box(v(31,111,-11),8.1,21.5,9.2,COCOA)
	box(v(31,132,-11),11,4.6,11.6,0xf0784a)
	for s in [-1,1]:
		box(v(28*s,108),36.1,6.9,39.1,0xe74745,roll(-0.589*s))
		box(v(28*s,109,38),36.6,3.32,3.57,0xff8260,roll(-0.589*s))
		box(v(s*32,53,32.4),11,15.8,2.6,MILK)
		box(v(s*32,53,35.2),8.04,12,2.41,0x60cdf2)
		box(v(s*32,53,37.8),8.2,1.42,1.33,IVORY)
		box(v(s*32,53,37.8),1.42,12.2,1.33,IVORY)
	coin(v(0,98,32),12.7,2.67,IVORY)
	coin(v(0,98,35),9.18,2.25,0xffaf45,Basis.IDENTITY,LIT)
	box(v(0,37,33.9),18.4,26.3,2.51,COCOA)
	box(v(0,36,36),15.4,24.16,1.17,0x473444)
	star(v(0,38,37.9),11.2,GOLD,Basis.IDENTITY,LIT)
	hinge(&"door",v(-16,37,40.8))
	box(v(0,36,40.8),16.6,24.83,2.31,0x1da88c)
	box(v(0,46,42.9),11.33,9.7,1.91,0x52d4b2)
	bead(v(10.6,33,44),3.4,AMBER,BRASS)
	fixed()
	wick(v(0,92,33))

func _beach_ball() -> void:
	hinge(&"ball",v(0,45))
	begin(v(0,45),roll(-0.64)*tilt(0.29))
	for i in 8:
		stamp(Extra.GORE,Vector3.ZERO,Vector3.ONE*44,[0xff5c57,IVORY,0xffc643,0x3ab6e2][i%4],yaw(i*PI/4.0),0.74)
	for s in [-1,1]:
		disk(v(0,43*s),8.6,2.33,8.6,IVORY)
	wick(v(0,14,31))
	end()
	fixed()

func _grove() -> void:
	for j in 3:
		var pos:Vector3 = [v(-30,0,5),v(8,0,-14),v(35,0,13)][j]
		hinge(&"grove",pos,0.92*j)
		begin(pos,Basis.IDENTITY,[0.79,1.08,0.624][j])
		disk(v(0,26),6.6,26,6.6,COCOA,Basis.IDENTITY,WOOD)
		if j==1:
			for i in 3:
				var r := 35-i*5.2
				cone(v(0,54+i*23),r,33,r,[0x149268,0x43c578,0x87d755][i])
			star(v(0,131),11.7,AMBER,Basis.IDENTITY,LIT)
			begin(v(0,64,-31),yaw(PI))
			line(v(0,-11,-20),v(0,-11),3.25,COCOA)
			line(v(-8,-11),v(27,-11),3.3,BROWN)
			egg(v(9,0),13,11,10,ROSE)
			bead(v(-0.52,9,1.4),8.69,AMBER)
			bead(v(-2,9,9),2.01,DARK)
			cone(v(-10,8),3.35,5,3.3,CREAM,roll(PI/2))
			egg(v(12,3,9),8,4.6,2.31,BLUSH,roll(0.31))
			end()
			wick(v(0,129))
		else:
			egg(v(0,79),29.1,48.7,23.2,0x6dc661 if j==0 else 0x98d549)
			for s in [-1,1]:
				line(v(0,42,20),v(s*14,61,20),2.12,JADE)
				bead(v(s*12,85+10*s,20),5.92,ROSE if j==0 else GOLD)
		end()
		fixed()
	for s in [-1,1]:
		leaf_pair(v(s*16,0,26),15.2,JADE)
		flower(v(s*24,9,32),7.88,IVORY,tilt(-0.28))

func _maracas() -> void:
	disk(v(0,5.6),44.2,5.4,27.4,0xdc8749)
	for s in [-1,1]:
		begin(v(s*17.2,10,0),roll(-0.161*s))
		hinge(&"shaker",v(0,6),s)
		disk(v(0,38),6.6,37.5,6.6,0xffb15a,Basis.IDENTITY,WOOD)
		bead(v(0,6),9.74,RUBY if s==1 else JADE)
		disk(v(0,59),11.2,6.8,11.2,AMBER,Basis.IDENTITY,BRASS)
		egg(v(0,89),25.66,32.8,25.66,0xff5761 if s==1 else 0x37c6a2)
		disk(v(0,89),26.06,7.77,26.06,LEMON)
		for j in 8:
			var a := TAU*j/8
			egg(v(25.32*sin(a),89,25.32*cos(a)),3.55,5.6,2.41,IVORY,yaw(a)*roll(-0.34))
		star(v(0,106,22.4),7.22,IVORY,tilt(-0.32),LIT)
		if s==1:
			wick(v(0,95,20))
		fixed()
		end()

func _snare() -> void:
	disk(v(0,41),48,35,43,0xf1525d)
	for h in [10,75]:
		disk(v(0,h),51.2,6.7,46.3,0x2861a9)
		loop(v(0,h),52.5,47.45,1.74,AMBER,Basis.IDENTITY,BRASS)
	disk(v(0,80),47.66,2.8,42.77,0xffe7af)
	for j in 12:
		var a := TAU*j/12
		var b := TAU*(j+1)/12
		var p := v(49.6*sin(a),67 if j%2 else 17,44.6*cos(a))
		var q := v(49.6*sin(b),17 if j%2 else 67,44.6*cos(b))
		line(p,q,1.79,CREAM)
		bead(p,3.57,GOLD,BRASS)
	for s in [-1,1]:
		var pivot := v(57*s,124,s*14)
		var end := v(12*s,103,s*9)
		hinge(&"drum",pivot,0.0 if s==1 else 1.0)
		line(pivot,end,3.83,HONEY,WOOD)
		bead(pivot,4.3,COCOA)
		bead(end,7.42,IVORY,LIT)
		fixed()
	star(v(0,42,44),14,GOLD,Basis.IDENTITY,LIT)
	wick(v(0,50,39))

func _window() -> void:
	box(v(0,69),52.1,60.4,8.94,COCOA)
	var linework := [v(-34,44,-9),v(-12,64,-9),v(14,54,-9),
		v(30,90,-9),v(2,111,-9),v(-4,96,-9)]
	for j in linework.size():
		if j>0:
			line(linework[j-1],linework[j],1.34,AMBER,BRASS)
		if j==3:
			star(linework[j],8.92,LEMON,roll(-0.26),LIT)
		else:
			bead(linework[j],3.77,IVORY,LIT)
	box(v(0,69,7.9),48.7,56.33,5.1,0xffbe6e)
	box(v(0,69,11.7),43.51,51.33,3.3,0x474986)
	for j in 6:
		var p := v(-31+(j%3)*26,36+(j/3)*44+sin(6.9*j)*14,16)
		star(p,5.72+j%3,LEMON,roll(j*0.4),LIT)
	box(v(0,69,15.2),2.44,53.42,2.3,0xffce8b)
	box(v(0,72,16.1),44,2.49,2.44,0xffce8b)
	box(v(0,9,7),57,8.3,18,0xffac53)
	line(v(-56,127,22),v(56,127,22),2.61,GOLD,BRASS)
	for s in [-1,1]:
		bead(v(57*s,127,22),5.11,GOLD,BRASS)
		hinge(&"curtain",v(s*49,120,21),s)
		for j in 4:
			var x:float = s*(45-8.62*j)
			box(v(x,70,23.5+1.42*sin(j*2.54)),5.64,51-1.2*j,5.62,PINK if j%2==0 else 0xe875ae)
			loop(v(x,122,22),4.96,7.87,1.35,AMBER,tilt(PI/2),BRASS)
		box(v(s*32,55,30),18.1,3.8,2.14,AMBER)
		fixed()
	bow_at(v(0,126,25),12.23,ROSE)
	wick(v(0,79,18))

func _crescent() -> void:
	cloud(v(0,16),1.28,0xcef0ff)
	hinge(&"moon",v(-9,53))
	begin(v(0,77),tilt(-0.12)*roll(-0.227))
	stamp(Extra.MOON,v(0,0),v(48.5,54,53.6),0xffcd48,Basis.IDENTITY,LIT)
	arch(v(-34,2,19.13),6.37,3.17,12.8,COCOA,roll(PI))
	egg(v(-34,-7,18.7),5.61,2.78,1.91,0xff9871)
	star(v(25,6,0),17.22,IVORY,roll(0.23),LIT)
	line(v(25,22),v(25,42),1.31,GOLD,BRASS)
	wick(v(-27,9,14))
	end()
	fixed()
	cloud(v(17,11,15),0.88,IVORY)

func _star() -> void:
	cloud(v(0,14),1.12,0xb6deff)
	for s in [-1,1]:
		hinge(&"satellite",v(s*51,100),s)
		star(v(51*s,102+17*s),9.8,IVORY,roll(s*0.28),LIT)
		bead(v(45*s,126+16*s),3.33,LEMON,LIT)
		fixed()
	hinge(&"star",v(0,74))
	begin(v(0,74),tilt(-0.25))
	star(Vector3.ZERO,56.33,0xff9e38,Basis.IDENTITY,BRASS)
	star(v(0,0,6),49.71,LEMON,Basis.IDENTITY,LIT)
	smile(v(0,3,18.74),12.3)
	wick(v(0,4,13.44))
	end()
	fixed()
