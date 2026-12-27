extends "res://english/voyage/friends.gd"
## 舞台实物以中心为原点，局部高度约一百二十。所有活动部件以最终位置建模，纪念品保留演出后的样子。

func straw_hat() -> void:
	hinge("brim",v(0,0))
	disk(v(0,-16),74,7,53,PEACH)
	disk(v(0,-11),71,4,50,GOLD)
	egg(v(0,-5),45,37,39,LEMON)
	disk(v(0,-2),46,8,40,CHERRY)
	for i in 8:
		var p:=yaw((i-3.5)*.32)
		box(v(0,-11)+p.z*54,5,1.7,2,VANILLA,p)
	flower(v(-25,0,34),14,GLAZE,Basis.IDENTITY)
	latch()
	hinge("butterfly",v(12,-37,21))
	begin(v(12,-58,21),Basis.IDENTITY,.32)
	butterfly()
	end()
	latch()

func rolled_mat() -> void:
	hinge("mat",v(-65,-42))
	box(v(0,-47),65,6,42,TEAL)
	box(v(0,-42),62,3,40,0x8ce4c4)
	for x in [-55,-49,49,55]:box(v(x,-38),1.8,1.2,39,GLAZE)
	for n in 11:
		box(v((n-5)*11,-47,43),3.4,2.5,7,GLAZE)
	latch()
	hinge("roller",v(61,-31,0))
	disk(v(61,-31),13,42,13,WAVE,tilt(PI/2))
	coin(v(61,-31,42),12,2,TEAL)
	coin(v(61,-31,44),8,2,MILK)
	coin(v(61,-31,46),5,1.5,TEAL)
	latch()
	hinge("nap_cat",v(-6,-39))
	begin(v(-6,-1),roll(-.08),.68)
	kitten(true)
	end()
	latch()

func pinwheel_fan() -> void:
	disk(v(0,-52),44,7,25,TEAL)
	disk(v(0,-47),41,4,23,WAVE)
	bead(v(17,-43,9),6.3,CHERRY)
	box(v(0,-20,-5),8,27,9,STEEL)
	var center:=v(0,12)
	coin(center,50,8,MARINE)
	coin(center+v(0,0,7),45,4,CHALK)
	hinge("fan",center)
	for i in 5:
		var axes:=roll(TAU*i/5.0)
		egg(center+axes.y*24+v(0,0,14),11,18,5,WAVE if i%2==0 else TEAL,axes*roll(.47))
	latch()
	hoop(center+v(0,0,20),50,50,TEAL,Basis.IDENTITY)
	for i in 3:
		var d:=roll(PI*i/3.0)*v(0,45)
		rod(center+d+v(0,0,20),center-d+v(0,0,20),1.5,MILK)
	coin(center+v(0,0,23),12,6,GOLD)
	coin(center+v(0,0,28),6,3,GLAZE)

func griddle() -> void:
	begin(v(-17,-23),tilt(.23))
	hinge("pan",v(52,0,0))
	disk(v(0,0),52,10,44,METAL)
	disk(v(0,8),56,6,47,STEEL)
	disk(v(0,12),52,3,43,INK)
	rod(v(45,6,2),v(72,13,3),6.5,METAL,true)
	rod(v(64,12,3),v(95,20,3),8.5,CHERRY,true)
	latch()
	hinge("pancake",v(0,24))
	disk(v(0,21),38,6,33,HONEY)
	disk(v(0,25),37,4,32,PEACH)
	egg(v(0,29),21,2,16,0xb76a2e)
	box(v(-7,31,2),10,3,7,LEMON,yaw(-.42))
	bead(v(15,31,6),5.8,VIOLET)
	bead(v(15,31,-5),6.1,IRIS)
	latch()
	end()

func picnic_van() -> void:
	# 两根车轴分别驱动四个轮子，车窗与门缝使用独立的凹面。
	box(v(-3,-21),69,20,29,TEAL)
	box(v(-15,4),55,26,29,WAVE)
	box(v(-15,5,27),49,18,5,MILK)
	for i in 3:
		box(v(-45+i*31,6,30),13.5,14.5,4,MARINE)
		rod(v(-52+i*31,15,35),v(-58+i*31,6,35),2.3,SKY,true)
	box(v(42,2),13,22,26,MARINE,roll(.52))
	box(v(-15,30),59,4,31,GLAZE)
	box(v(0,-30,28),64,4,5,GOLD)
	painted_heart(v(-30,-19,33),7,CHERRY)
	for side in [-1,1]:
		box(v(side*66,-26),7,7,32,CREAM)
		bead(v(side*64,-13,22),7.5,LEMON if side>0 else CHERRY)
		hinge("van_wheel",v(side*41,-40,27))
		coin(v(side*41,-40,27),18.5,8,INK)
		coin(v(side*41,-40,34),12,4,MILK)
		coin(v(side*41,-40,37),6.5,4,GOLD)
		bead(v(side*41+7,-40,40),2.2,ROAST)
		latch()
		coin(v(side*41,-40,-26),18.5,8,INK)
	box(v(-16,41),28,10,17,PAPAYA)
	box(v(-16,44),4,11,18,ROSE)
	rod(v(-21,54),v(-10,54),3.5,ROAST,true)

func travel_map() -> void:
	# 三折的小地图用真实折页，画上的小树和目的地会跟着纸页展开。
	begin(v(0,1),roll(.05))
	for i in 3:
		var base:=v(-45+i*45,0)
		hinge("fold",v(-67.5+45*i,0),i)
		box(base,23,49,3,GLAZE)
		box(base+v(0,0,2),21.5,46,2,0xabe4bf)
		if i==0:
			egg(base+v(0,13,5),17,26,2,SKY)
			coin(base+v(-6,-25,6),7,3,CHERRY)
		elif i==1:
			rod(base+v(7,4,5),base+v(7,23,5),3.8,BROWN)
			egg(base+v(7,25,6),13,14,5,LEAF)
			egg(base+v(3,-31,6),13,7,4,SKY)
		else:
			cone(base+v(1,18,9),10,15,8,CHERRY,roll(PI))
			coin(base+v(1,31,10),13,5,CHERRY)
			coin(base+v(1,31,15),6,3,GLAZE)
		for j in 4:
			var t:=float(4*i+j)
			box(base+v(-17+j*11,-25+2.8*t+6*sin(t*.6),8),3.6,2,1.6,ROAST,roll(.25+.31*cos(.6*t)))
		latch()
	end()

func baseball_cap() -> void:
	bunny(v(-4,-21),.62,"cap")
	hinge("cap",v(0,20))
	begin(v(0,23,14),roll(.1))
	egg(v(-4,2),45,26,37,BLUE)
	disk(v(-4,-6),47,6,36,MARINE)
	egg(v(19,-9,23),42,5,33,BLUE,roll(-.06))
	bead(v(-3,28),5.5,MARINE)
	star(v(-10,4,37),11,LEMON,Basis.IDENTITY)
	end()
	latch()

func sunshade() -> void:
	for side in [-1,1]:
		rod(v(side*59,-48,-20),v(side*59,55,-20),4.5,TOAST,true)
		bead(v(side*59,55,-20),7.4,ROAST)
	box(v(0,-47),68,10,39,TOAST)
	box(v(0,-34),64,8,37,GLAZE)
	egg(v(-31,-24,6),31,8,25,CREAM)
	bear_head(v(-29,-11,8),.61,true)
	box(v(26,-25,8),34,17,35,IRIS)
	star(v(23,-22,44),12,LEMON,Basis.IDENTITY)
	hinge("shade",v(0,54,-5))
	box(v(0,28,-7),63,26,10,TEAL)
	for i in 7:
		box(v(-54+i*18,29,-2),9,25,8,VANILLA if i%2==0 else WAVE)
		egg(v(-54+i*18,4,-1),9,10,10,VANILLA if i%2==0 else WAVE)
	latch()
	rod(v(-63,55),v(63,55),5.5,ROAST,true)

func fountain_pen() -> void:
	begin(v(0,-18),tilt(.43))
	box(v(0,0),66,35,6,PEACH)
	box(v(0,0,6),62,32,2.7,GLAZE)
	for n in 3:box(v(0,n*16-16,9),54,1.3,.8,CHALK)
	hinge("pen_ink",v(-48,-4,11))
	for i in 9:
		var p:=v(-48+i*11,-4+7*sin(i*1.65),11)
		var q:=v(-37+i*11,-4+7*sin((i+1)*1.65),11)
		rod(p,q,2.5,BLUE,true)
	latch()
	end()
	hinge("pen",v(40,-18,34))
	begin(v(40,-18,34),roll(-.31))
	cone(v(0,10),8,14,6,GOLD,roll(PI))
	box(v(0,5,6),.8,5,1,ROAST)
	disk(v(0,41),9,22,9,MARINE)
	disk(v(0,61),11,9,11,BLUE)
	disk(v(0,24),10,3,10,GOLD)
	rod(v(-5,69,10),v(-5,48,10),2.3,GOLD,true)
	end()
	latch()

func ten_chicks() -> void:
	# 两排各五只。逐排破壳后头部完整露出，不用十个重合的粒子冒充十只小鸡。
	for row in 2:
		var center:=v(0,8-48*row,-14+29*row)
		box(center,77,10,17,HONEY)
		box(center+v(0,6,0),78,5,18,PEACH)
		for col in 5:
			var root:=center+v((col-2)*30,24,0)
			egg(root-v(0,5),13,9.7,12,GLAZE)
			hinge("hatch",root,row*5+col)
			small_chick(root+v(0,5,3),1.0)
			latch()
			hinge("eggshell",root,row*5+col)
			egg(root+v(0,8,-2),12,10,12,GLAZE)
			latch()
	for i in 2:
		var a:=v(12*i-13,-49,36)
		if i==0:
			rod(a+v(0,-7),a+v(0,7),2.2,INK,true)
			rod(a+v(-4,3),a+v(0,7),2.2,INK,true)
		else:hoop(a+v(2,0),6,9,INK,Basis.IDENTITY)

func jump_jet() -> void:
	begin(v(0,1),roll(.19))
	egg(v(0,0),72,19,19,GLAZE)
	egg(v(50,4,13),17,8.5,8,MARINE,roll(-.14))
	egg(v(-4,-7),62,8,18,BLUE)
	for side in [-1,1]:
		box(v(-9,-3,side*24),14,4,32,SKY,yaw(-side*.41))
		box(v(-22,-1,side*48),12,5,9,IRIS,yaw(-side*.41))
		disk(v(-2,-8,side*33),9,17,9,MARINE,roll(PI/2))
		disk(v(14,-8,side*33),9.5,3,9.5,STEEL,roll(PI/2))
	box(v(-51,15),11,21,5,CHERRY,roll(.42))
	star(v(-53,21,6),7,GOLD,Basis.IDENTITY)
	for n in 4:coin(v(-22+n*15,5,18),4.3,2.2,TEAL)
	hinge("contrail",v(-59,-1))
	for i in 3:egg(v(-70-i*11,-2),10-i,5-i,5-i,VANILLA)
	latch()
	end()

func wet_day() -> void:
	rod(v(0,-41),v(0,12),3.6,SPICE,true)
	rod(v(0,-41),v(-7,-52),3.6,SPICE,true)
	rod(v(-7,-52),v(-16,-44),3.6,SPICE,true)
	egg(v(0,-2),58,20,40,ROSE)
	for i in 5:
		var t:=float(i-2)
		egg(v(t*22.5,-6,28-5*t*t),13,13,15,PEACH if i%2==0 else CHERRY)
	bead(v(0,18),5,GOLD)
	cloud(v(2,39,-8),.86,CHALK)
	for i in 5:
		var slot:=i-2
		var root:=v(slot*22,-18+4*(i%2),39-4*slot*slot)
		hinge("rain",root,i)
		spritz(root,6.5)
		latch()
		hinge("water",root,i)
		bubble(v(slot*17,3+5*cos(i),40-3*slot*slot),4.6)
		latch()

func catch_star() -> void:
	hinge("basket",v(0,-13))
	begin(v(-6,-7),roll(-.29))
	rod(v(-64,-58),v(-18,-12),5.5,TOAST,true)
	rod(v(-64,-58),v(-48,-42),7.2,CHERRY,true)
	for i in 5:
		var v1:=float(i-2)*13
		var k:=sqrt(1.0-v1*v1/(42*42))
		rod(v(v1+10,-27*k,-6),v(v1+10,27*k,-6),1.6,TEAL)
		rod(v(10-42*k,v1*.65,-6),v(10+42*k,v1*.65,-6),1.6,TEAL)
	hoop(v(10,0),49,32,TEAL,Basis.IDENTITY)
	end()
	latch()
	hinge("caught",v(3,1,11))
	token(v(3,1,11),.85)
	latch()

func digging() -> void:
	piglet(v(-42,-19,-7),.52)
	egg(v(0,-47,5),72,12,37,0xa66439)
	hinge("hole",v(17,-36,10))
	egg(v(17,-38,10),24,6,17,0x5a3222)
	latch()
	hinge("spade",v(17,-30,11))
	begin(v(17,-30,11),roll(-.26))
	rod(v(0,4),v(0,65),5.2,TOAST,true)
	hoop(v(0,71),15,12,CHERRY,Basis.IDENTITY)
	egg(v(0,4),20,19,6,METAL)
	box(v(0,14),19,7,6,STEEL)
	box(v(0,6,6),3.3,13,2,CHALK)
	end()
	latch()
	for n in 5:
		var p:=v(13+6*n,-37,27)
		hinge("soil",p,n)
		bead(p,4.0+n*.43,BROWN)
		latch()

func garden_flower() -> void:
	disk(v(0,-42),31,17,25,CHERRY)
	disk(v(0,-27),35,6,28,PAPAYA)
	egg(v(0,-22),27,4,22,ROAST)
	painted_heart(v(0,-41,25),9,MILK)
	hinge("grow",v(0,-22))
	rod(v(0,-22),v(0,27),4.4,FERN,true)
	for side in [-1,1]:egg(v(18*side,-5),21,8,9,LEAF,roll(.42*side))
	for i in 9:
		var b:=roll(TAU*i/9.0)
		egg(v(0,28)+b.y*28,11,14,10,GOLD if i%2==0 else LEMON,b)
	coin(v(0,28,9),22,9,PAPAYA)
	merry(v(0,29,18),8.8)
	latch()

func small_stool() -> void:
	for side in [-1,1]:
		for z in [-1,1]:rod(v(19*side,-27,z*16),v(27*side,-56,z*23),5.5,ROAST,true)
	disk(v(0,-24),40,8,32,TEAL)
	disk(v(0,-19),39,6,31,WAVE)
	hinge("sit",v(0,-3))
	teddy(v(0,14),.65,"sit")
	latch()

func star_socket() -> void:
	box(v(0,-25),61,31,32,TEAL)
	box(v(0,-20,31),58,27,6,WAVE)
	star(v(0,-20,37),30,MARINE,Basis.IDENTITY)
	for side in [-1,1]:
		coin(v(45*side,-21,38),7.2,4,GLAZE)
		coin(v(45*side,-21,42),3.5,3,GOLD)
	hinge("fit",v(0,-20,42))
	token(v(0,-20,42))
	latch()

func snare() -> void:
	disk(v(0,-20),48,28,38,CHERRY)
	for j in 6:
		var a:=PI*j/6.0
		var b:=PI*(j+1)/6.0
		var s:=-1 if j%2==0 else 1
		rod(v(47*cos(a),-20+s*23,38*sin(a)),v(47*cos(b),-20-s*23,38*sin(b)),2.7,GOLD,true)
	for n in [-1,1]:disk(v(0,-20+27*n),52,5,42,TEAL)
	disk(v(0,10),48,3,38,VANILLA)
	star(v(0,-22,40),14,GLAZE,Basis.IDENTITY)
	for side in [-1,1]:
		var grip:=v(side*58,21,13)
		hinge("mallet",grip,side)
		rod(grip,v(side*12,50,16),4.6,BROWN,true)
		bead(v(side*12,50,16),11,LEMON if side<0 else WAVE)
		latch()
