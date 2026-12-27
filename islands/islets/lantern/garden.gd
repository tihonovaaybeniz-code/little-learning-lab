extends "res://islets/lantern/craft.gd"
## 前六盏从花园出发，经果店、野餐地、云朵和海边，来到一场小雨。
func sculpt_garden(which:int) -> void:
	match which:
		0:_daisy()
		1:_heart()
		2:_friend(false)
		3:_orchard()
		4:_hamper()
		5:_stall()
		6:_quilt()
		7:_shortcake()
		8:_friend(true)
		9:_sunny_cloud()
		10:_teardrop()
		11:_spectrum()
		12:_island()
		13:_skiff()
		14:_beacon()
		15:_shower()
		16:_parasol()
		17:_puddle()

func _daisy() -> void:
	stamp(Extra.BOWL,v(0,15),v(31,15,29),0xff774f)
	disk(v(0,28),33,4.1,31,AMBER,Basis.IDENTITY,BRASS)
	disk(v(0,30.9),28,2.3,25,COCOA)
	glazed_heart(v(0,15,28.3),8.7,MILK,tilt(-0.14))
	hinge(&"bloom",v(0,31))
	line(v(0,26),v(0,99),4.1,JADE)
	for s in [-1,1]:
		var p := v(15*s,48+7*s)
		egg(p,20.3,9.8,5.8,LIME if s==1 else LEAF,roll(0.58*s))
		line(v(0,p.y-9,5),p+v(10*s,6,5),0.93,JADE)
	begin(v(0,99,2),tilt(-0.22))
	for j in 8:
		begin(Vector3.ZERO,roll(j*TAU/8))
		hinge(&"petal",v(0,8),j)
		egg(v(0,30,-2),13.8,21,9.5,BLUSH if j%2 else 0xff5774,tilt(0.113))
		egg(v(0,28,7.3),3.2,8.2,1.15,0xffad9a)
		fixed()
		end()
	egg(v(0,0,7.6),23.1,23.1,12.7,GOLD,Basis.IDENTITY,LIT)
	smile(v(0,2.2,19.8),8.8)
	wick(v(0,0,12.5))
	end()
	fixed()

func _heart() -> void:
	# 双层搪瓷心从一对卷叶上托起，正反都留有金边。
	line(v(0,11),v(0,48),4.4,GOLD,BRASS)
	for s in [-1,1]:
		egg(v(21*s,11,-2),32,12,20,PINK,roll(0.23*s))
		egg(v(40*s,23,-3),12.7,23.7,10.2,IVORY,roll(-0.72*s))
		hinge(&"flyout",v(s*52,114),s)
		glazed_heart(v(s*50,120,-2),10.7,AMBER,roll(-0.26*s),BRASS)
		fixed()
	hinge(&"heart",v(0,73))
	begin(v(0,75),tilt(-0.17))
	glazed_heart(Vector3.ZERO,59,GOLD,Basis.IDENTITY,BRASS)
	glazed_heart(v(0,0,6.9),54.5,RUBY)
	glazed_heart(v(0,1.1,14.4),45,0xff5678,Basis.IDENTITY,LIT)
	egg(v(-25,22,28.9),5.6,9.1,3.2,0xffd4cf,roll(-0.52),LIT)
	bead(v(-33,10,28.9),2.82,IVORY,LIT)
	star(v(19,1.8,32.7),9.4,IVORY,roll(0.21),LIT)
	star(v(0,1,-24.6),15.2,IVORY,roll(-0.19),LIT)
	star(v(18,15,-22.4),6.52,ROSE,roll(0.24))
	wick(v(0,1,26))
	end()
	fixed()

func _friend(bunny:bool) -> void:
	var fur := MILK if bunny else 0xc07945
	var inset := 0xffafaf if bunny else 0xf3b374
	var neck := 59.0 if bunny else 63.0
	var head := 85.0 if bunny else 92.0
	var torso := 24.0 if bunny else 29.0
	if bunny:
		hinge(&"hare")
		bead(v(0,27,-24),12,IVORY)
		line(v(-18,58,-8),v(-11,48,-22),3.2,0x47b7ce)
		egg(v(-8,46,-22),11.7,13,5.93,SKY,roll(-0.19))
		star(v(-8,45,-27.8),6.77,IVORY,roll(0.14))
	else:
		bead(v(0,30,-22),11.4,0xaf6337)
	egg(v(0,37),torso,38,24,fur)
	egg(v(0,34,17.2),18,23,9.2,IVORY)
	for s in [-1,1]:
		egg(v(21*s,13,13),15,12.8,19.6,fur,roll(s*0.18))
		egg(v(22*s,14,31),7.8,6.1,2.9,inset)
		if not bunny and s==1:
			hinge(&"paw",v(22,45,2))
			egg(v(36,53,7),11.5,21,12,fur,roll(-0.97))
			bead(v(50,64,8),13,fur)
			egg(v(50,64,19.6),6.2,5.2,2.3,inset)
			fixed()
		else:
			egg(v(26*s,40,11),10,19.2,10.3,fur,roll(0.27*s))
	begin(v(0,head,0),tilt(-0.209))
	if not bunny:
		hinge(&"nod",v(0,-29))
	for s in [-1,1]:
		if bunny:
			hinge(&"ear",v(13*s,21),s)
			egg(v(20*s,43,-2),12.5,33.8,10.5,MILK,roll(-0.307*s))
			egg(v(20*s,44,5),6.8,24.6,4.8,inset,roll(-0.307*s))
			fixed()
		else:
			bead(v(28*s,26,-4),15.5,fur)
			egg(v(28*s,26,7),9.8,9.9,4.9,inset)
	egg(v(0,0),39.6 if bunny else 42,34.7,34,fur)
	for s in [-1,1]:
		egg(v(14.2*s,3.2,31),4,5.6,3.9,DARK)
		bead(v(14.2*s-1.12,4.8,34.3),1.46,MILK,LIT)
		egg(v(23.3*s,-6.3,27.9),5.38,2.81,2.17,BLUSH,roll(s*0.09))
	egg(v(0,-6.68,31.8),15.1,10.6,5.7,IVORY)
	egg(v(0,-2.51,37.2),5.63,3.98,3.5,ROSE if bunny else DARK)
	for s in [-1,1]:
		arch(v(3.62*s,-6.4,37.9),4.12,3.6,9.4,DARK,roll(PI))
	if not bunny:
		fixed()
	end()
	bow_at(v(0,neck,26),14.1,JADE if bunny else ROSE,tilt(-0.21))
	glazed_heart(v(0,34,26.2),9.2,BLUSH if bunny else AMBER,tilt(-0.12),LIT)
	wick(v(0,58,23))
	if bunny:
		fixed()

func _orchard() -> void:
	hinge(&"tree",v(0,9))
	line(v(0,1),v(0,89),10.5,AUBURN,WOOD)
	for s in [-1,1]:
		line(v(0,30),v(34*s,78,-2),5.7,COCOA,WOOD)
	egg(v(0,111,-6),43,44,34,0x64b954)
	egg(v(-26,88,2),32,32,30,0x76cb55)
	egg(v(27,89,4),32,35,29,0xa1d54d)
	egg(v(0,81,17),28,28,22,0x8dce43)
	var sites := [v(-13,124,24),v(-32,91,31),v(2,75,39),v(30,101,29)]
	for j in sites.size():
		var p:Vector3 = sites[j]
		hinge(&"apple",p+v(0,15),j*0.81)
		apple(p,12.4 if j%2 else 14.1,0xff4537 if j!=2 else 0xffb428)
		if j==2:
			wick(p)
		fixed()
	fixed()
	leaf_pair(v(-21,2,9),17,JADE)
	flower(v(18,9,12),10.3,IVORY,tilt(-0.33))

func _hamper() -> void:
	hinge(&"basket",v(0,16))
	arch(v(0,41,-8),58,77,62,COCOA)
	arch(v(0,41,-6.1),55,73,53,TOAST)
	stamp(Extra.BOWL,v(0,23),v(58,23,39),0xdc8d41)
	for j in 4:
		loop(v(0,8.6+10.7*j),46+j*4.5,31+j*2.97,3.1,0xffba65)
	for j in 11:
		var a := TAU*j/11.0
		line(v(41*sin(a),4,27*cos(a)),v(57*sin(a),43,39*cos(a)),1.87,0xac6031)
	disk(v(0,41),53,3.8,36,COCOA)
	for j in 3:
		hinge(&"toss",v(0,46),j)
		match j:
			0:
				apple(v(-29,56,1),23,CORAL)
			1:
				begin(v(17,64,-12),roll(-0.27))
				egg(v(0,-3),23,22,22,0xffd44b)
				egg(v(0,15),14.7,18.3,15.2,0xffd44b)
				rod(v(0,26),v(2,40),2.6,COCOA)
				leaf_pair(v(1,33,1),11.8,LEAF)
				end()
			2:
				apple(v(14,53,18),18.3,RUBY)
				wick(v(5,58,25))
		fixed()
	bow_at(v(0,39,40.8),14.9,ROSE,tilt(-0.16))
	fixed()

func _stall() -> void:
	box(v(0,46,-28),48,45,5,0xf39c48)
	# 背墙还有一块苹果小招牌，绕到店后面也能认出它。
	begin(v(0,51,-33.3),yaw(PI))
	box(v(0,0),25,19,2.3,JADE)
	apple(v(0,-2,3.1),12.5,ROSE)
	end()
	box(v(0,52,-22),39,29,3.6,0x7b4741)
	for s in [-1,1]:
		box(v(s*46,53),5.2,52,23.7,0xffbd69)
		box(v(s*46,55,25),5.4,54,5.3,IVORY)
	box(v(0,22,17),51,21,17,JADE)
	for j in 7:
		box(v((j-3)*14,23,34),5.7,17,1.7,0x55c388)
	box(v(0,42,16),56,4.1,24,CREAM)
	for j in 5:
		var p := v((j-2)*17,52,21)
		bead(p,9.3,[ROSE,AMBER,LEAF,ROSE,AMBER][j])
		egg(p+v(-1.4,9),4.1,2.1,2.2,JADE,roll(-0.37))
	box(v(0,100,-17),55,6.4,19,ROSE)
	for j in 7:
		var c := ROSE if j%2==0 else IVORY
		box(v((j-3)*16,98,8),8.3,4.48,33.4,c,tilt(0.309))
		egg(v((j-3)*16,86,39.8),8.2,10,4.7,c)
	line(v(0,102),v(0,138),3.4,AUBURN)
	hinge(&"sign",v(0,138))
	box(v(0,123,8),35,16.7,5.2,COCOA)
	box(v(0,123,12),32,13.3,4,0xffda75)
	apple(v(0,123,17),11.7,ROSE)
	for s in [-1,1]:
		star(v(s*21,123,16.7),5.4,IVORY,Basis.IDENTITY,LIT)
	wick(v(0,123,20))
	fixed()

func _quilt() -> void:
	# 从后边支起一块有坡度的野餐布，最外一列沿真实缝线翻起，流苏和花边随它一起走。
	begin(v(0,32,-1),tilt(0.57))
	for i in 4:
		if i==3:
			hinge(&"flap",v(30,0))
		var x := (i-1.5)*30
		box(v(x,0),15.1,2.9,49,0xff7067)
		for j in 4:
			var tone := 0xf14756 if i%2==0 and j%2==0 else (IVORY if (i+j)%2==0 else 0xffa894)
			box(v(x,2.7,(j-1.5)*23),15,1.05,11.65,tone,Basis.IDENTITY,WEAVE)
		for j in 3:
			line(v(x+(j-1)*8,0,46),v(x+(j-1)*8,0,55),1.95,IVORY)
		if i==3:
			fixed()
	flower(v(-21,5,9),16.2,IVORY,tilt(-PI*0.5),AMBER)
	wick(v(-21,7,9))
	end()
	egg(v(0,13,-10),48,13,32,0x8bc059)
	leaf_pair(v(-37,8,30),10.4,JADE)

func _berry(p:Vector3,r:float) -> void:
	begin(p,roll(-0.16),r)
	stamp(Extra.DROP,v(0,0.02),v(0.81,1.04,0.81),0xff3852,roll(PI))
	for j in 5:
		var x := (j%3-1)*0.36+0.12*(j/3)
		bead(v(x,0.27-(j/3)*0.46,0.77-0.31*absf(x)),0.074,LEMON)
	for j in 4:
		var a := yaw(j*PI*0.5)
		egg(v(0,0.92)+a.z*0.29,0.19,0.088,0.478,LEAF,a*tilt(0.14))
	end()

func _shortcake() -> void:
	disk(v(0,5),53,5.4,43,PINK)
	disk(v(0,9),50,3.4,41,IVORY)
	hinge(&"frosting",v(0,18))
	stamp(Extra.BOWL,v(0,38),v(45,27,42),0xf99758)
	for i in 12:
		var a := TAU*i/12.0
		line(v(32*cos(a),15,30*sin(a)),v(43*cos(a),61,41*sin(a)),3.1,0xffbd69)
	egg(v(0,65),46,16.6,43.4,COCOA)
	for j in 3:
		egg(v(0,77+13*j),44-j*8,14.6,43-j*8,0xffe0c8 if j==1 else IVORY,roll(-0.053+j*0.061))
	for j in 7:
		var a := j*TAU/7
		bead(v(36*sin(a),72,36*cos(a)),3.8,BLUSH if j%2 else AMBER)
	hinge(&"berry",v(0,112))
	_berry(v(0,126),17.5)
	wick(v(0,123))
	fixed()
	fixed()

func _sunny_cloud() -> void:
	disk(v(0,7),31,7,29,SKY)
	line(v(-2,9,-2),v(-2,89,-2),2.95,AMBER,BRASS)
	hinge(&"cloud",v(0,81))
	bead(v(24,102,-12),28.6,AMBER,LIT)
	for j in 7:
		var a := j*PI/6.0
		egg(v(24+36*cos(a),102+36*sin(a),-12),3.3,7.2,3.6,AMBER,roll(a-PI/2),LIT)
	cloud(v(0,72),1.54,IVORY)
	egg(v(0,74,14),36.2,19,14.8,MILK)
	smile(v(0,77,28.2),11.2)
	wick(v(16,96,0))
	fixed()

func _teardrop() -> void:
	disk(v(0,5),52,5,40,0x68ddea,Basis.IDENTITY,WATER)
	loop(v(0,10),44,32,2.2,IVORY)
	hinge(&"drop",v(0,11))
	stamp(Extra.DROP,v(0,68),v(43,57,40),0x36c5ef,Basis.IDENTITY,0.83)
	egg(v(-21,66,27),5.4,11.4,3.4,0xc7faff,roll(-0.29),LIT)
	bead(v(-14,83,20),3.5,IVORY,LIT)
	smile(v(0,45,39),14.4)
	bead(v(-13,44,-37.6),5.66,0xc5fcff,0.83)
	bead(v(4,55,-39),3.55,IVORY,LIT)
	bead(v(15,65,-32),2.83,0xc5fcff,0.83)
	wick(v(0,56,33))
	fixed()

func _spectrum() -> void:
	var bands := [0xff5472,0xff9254,0xffda4e,0x70d673,0x55d4fb,0x9872f2]
	for j in 6:
		hinge(&"rainbow",v(0,39),j)
		var r := 69.2*pow(0.857,j)
		arch(v(0,39,-0.9*j),r,r*1.27,65,bands[j],Basis.IDENTITY,0.75)
		if j==0:
			star(v(0,124,3),12,AMBER,Basis.IDENTITY,LIT)
			wick(v(0,121))
		fixed()
	for s in [-1,1]:
		egg(v(s*46,17),22.4,17,18,0xbbf3ff)
		cloud(v(s*45,32,4),0.706,MILK)
		glazed_heart(v(s*45,31,16),7.4,BLUSH,tilt(-0.13))

func _island() -> void:
	egg(v(0,11),56,14.6,44.5,0xffd384)
	egg(v(-15,18,-4),39,11.4,32,0xffe49a)
	line(v(-13,19),v(-16,57),8.5,0xa95931,WOOD)
	line(v(-16,56),v(1,103),7.9,0xbe713a,WOOD)
	for j in 4:
		var p := v(-15+j*4.1,56+12*j)
		disk(p,8.9,1.8,9.1,0xe59a4b,roll(-0.339))
	for j in 7:
		begin(v(0,101),yaw(j*TAU/7))
		hinge(&"palm",Vector3.ZERO,j*0.79)
		egg(v(0,4,23.5),12.7,4.8,29,LEAF if j%2 else LIME,tilt(-0.18))
		egg(v(0,5.4,44),8.7,4.3,15.4,LEAF if j%2 else LIME,tilt(0.38))
		line(v(0,6,6),v(0,10.5,43),1.04,JADE)
		fixed()
		end()
	for s in [-1,1]:
		bead(v(s*8.9,93,6),9.5,COCOA)
	begin(v(28,30,6),tilt(-0.12))
	for i in 5:
		var a := (i-2)*0.43
		egg(v(11*sin(a),8*cos(a)),4.1,12.4,4.7,CORAL if i%2 else IVORY,roll(-a))
	bead(v(0,1,6),6.6,IVORY,LIT)
	end()
	star(v(-27,22,29),11.6,BLUSH,tilt(-0.56))
	wick(v(26,35,12))

func _skiff() -> void:
	hinge(&"sail",v(0,19))
	stamp(Extra.HULL,v(0,20),v(63,18,28),RUBY)
	disk(v(0,37),63.3,4.1,28.6,IVORY)
	disk(v(0,39.7),60,3.6,26,0xffba64)
	for j in 3:
		var p := v((j-1)*24,22,25.2-1.6*absf(j-1))
		coin(p,6.9,2.8,GOLD,Basis.IDENTITY,BRASS)
		coin(p+v(0,0,2.6),4.65,2.3,BLUE)
	loop(v(0,24,-28),13.5,13.5,3.88,IVORY,tilt(PI/2))
	for j in 4:
		var angle := TAU*j/4.0
		egg(v(12.42*sin(angle),24+12.42*cos(angle),-29.1),2.87,2.14,3.47,RUBY,roll(-angle))
	line(v(0,39),v(0,140),3.1,COCOA,WOOD)
	stamp(Extra.SAIL,v(-4,50),v(49,70,10),0x59d8ed,yaw(PI))
	stamp(Extra.SAIL,v(4,49),v(51,79,10),IVORY)
	line(v(-52,49),v(55,48),2.4,HONEY)
	star(v(18,72,10.5),10.8,AMBER,roll(0.08),LIT)
	hinge(&"flag",v(0,132))
	box(v(13,135),13.3,7.1,2.2,CORAL,roll(-0.13))
	bead(v(0,143),4.8,GOLD,BRASS)
	fixed()
	wick(v(19,71,8))
	fixed()
	for s in [-1,1]:
		egg(v(s*38,6,25),19.6,6.7,6.6,IVORY,roll(s*0.16))

func _beacon() -> void:
	egg(v(0,7.5),45.1,11,37,0xb1b7aa)
	disk(v(0,16),33,6.6,31,BLUE)
	for j in 4:
		var r := 29.5-j*2.75
		disk(v(0,30+17*j),r,9.9,r,IVORY if j%2==0 else 0xfa4c42)
		if j%2==0:
			coin(v(0,30+17*j,r),7.55,2.4,AMBER,Basis.IDENTITY,BRASS)
			coin(v(0,30+17*j,r+2),5.39,2.2,BLUE)
	disk(v(0,94),32,5.8,32,BLUE)
	loop(v(0,106),31,31,1.6,GOLD,Basis.IDENTITY,BRASS)
	for i in 8:
		var a := i*TAU/8.0
		line(v(29*sin(a),95,29*cos(a)),v(29*sin(a),106,29*cos(a)),1.43,BLUE)
	hinge(&"beacon",v(0,112))
	disk(v(0,112),18,14,18,AMBER,Basis.IDENTITY,LIT)
	var dir := v(-0.913,-0.098,0.39).normalized()
	var axes := Basis(Quaternion(Vector3.UP,-dir))
	var lamp := v(0,113)+dir*18
	disk(lamp,10,4,10,GOLD,axes,BRASS)
	disk(lamp+dir*3,8,4,8,IVORY,axes,LIT)
	stamp(Extra.LIGHT,lamp+dir*35,v(18,31,18),LEMON,axes)
	wick(lamp+dir*3)
	fixed()
	disk(v(0,127),25,3.9,25,BLUE)
	cone(v(0,139),27.4,12.9,27.4,CORAL)
	bead(v(0,153),5.9,GOLD,BRASS)

func _shower() -> void:
	line(v(0,6,-17),v(0,99,-17),2.4,0x78aeda)
	cloud(v(0,99),1.54,0x91aade)
	egg(v(0,99,11.3),38,16.8,15.5,0xaabced)
	smile(v(0,102.3,26.5),11.8)
	for j in 3:
		var p := v((j-1)*33,44+10*(j%2),3)
		hinge(&"rain",p,j)
		stamp(Extra.DROP,p,v(11.7,18.1,11.2),0x459edc if j%2 else SKY,Basis.IDENTITY,LIT)
		egg(p+v(-4,-1,9),1.93,3.4,1.44,IVORY,roll(-0.25))
		if j==1:
			wick(p)
		fixed()
		loop(v(p.x,2.3,2),17.2,11.1,1.35,IVORY)

func _parasol() -> void:
	arch(v(-13,19),14.1,17,46,CORAL,roll(PI))
	bead(v(-26,20),4.2,RUBY)
	line(v(0,18),v(0,128),3.2,AMBER,BRASS)
	disk(v(0,57),6.6,7.8,6.6,CORAL)
	hinge(&"umbrella",v(0,122))
	var colors := [0xf95c72,0xffca50,0x4ad7c7,0xfff4c4]
	for j in 8:
		var a := TAU*(j+0.5)/8.0
		stamp(Extra.CANOPY,v(0,75),v(69,51,69),colors[j%4],yaw(a))
		var edge := yaw(a-PI/8).z*69.9+v(0,77)
		bead(edge,3.6,AMBER,BRASS)
		line(v(0,89),edge,1.2,AMBER,BRASS)
	disk(v(0,128),6.1,5.4,6.1,RUBY)
	bead(v(0,135),5.4,LEMON,LIT)
	wick(v(0,128))
	fixed()

func _puddle() -> void:
	egg(v(0,5.85),60.3,7.79,45.4,0x41b9ea,Basis.IDENTITY,WATER)
	egg(v(9,13,-30),13.3,2.79,10.7,JADE)
	flower(v(9,17,-30),9.2,PINK,tilt(-1.25),GOLD)
	for s in [-1,1]:
		egg(v(s*31,6.1,-10*s),32.1,5.84,29.4,0x41b9ea,Basis.IDENTITY,WATER)
		leaf_pair(v(s*37,10,-19),12.3,JADE)
	for j in 3:
		var p := v(0,13.5+0.92*j,5)
		hinge(&"ripple",p,j)
		loop(p,46-j*15,30-j*10,1.73,IVORY if j%2==0 else 0x97f8f1,Basis.IDENTITY,LIT)
		fixed()
	for s in [-1,0,1]:
		var p := v(26*s,61-17*absf(s),4)
		hinge(&"splash",p,s)
		var k := 1.0-0.33*absf(s)
		stamp(Extra.DROP,p,v(13.7,20.3,12.9)*k,0x2ca7f4,roll(-s*0.48),0.87)
		egg(p+v(-4,-3,11.7)*k,2.4*k,3.8*k,1.9*k,IVORY,roll(-0.27),LIT)
		if s==0:
			wick(p)
		fixed()
