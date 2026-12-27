extends "res://english/coach/theatre.gd"
## 每座岛用两套布景。排练和正式演出共享词义，换掉环境、说话人和操作对象。
func assemble(m:Reel,layout:Plan) -> void:
	stage_start(m,layout)
	match island:
		0:
			if live:_station()
			else:_portal()
		1:
			if live:_discovery()
			else:_huts()
		2:_orchard()
		3:_color_light()
		4:_ball_track()
		5:_kitchen()
		6:_face_mirror()
		7:_wardrobe()
		8:_forecast()
		9:
			if live:_huts()
			else:_discovery()
		10:_shell_rows()
		11:_crossing()
		12:_hideout()
		13:_snack_or_nap()
		14:_puppet_dance()
		15,16,17:_alphabet()

func _rail_bed(p:Vector2,r:float) -> void:
	at_pixel(p,-25)
	box(v(0,-6),r,6,23,HAZEL)
	for i in 14:box(v((i-6.5)*r/7,-1),7,5,34,BISCUIT)
	for s in [-1,1]:rod(v(-r,5,21*s),v(r,5,21*s),4,STEEL,true)
	end()

func _shelf(p:Vector2,r:float,tint:int) -> void:
	at_pixel(p,-16)
	disk(v(0,-6),r,9,r*.49,mix_color(tint,COCOA,.32))
	disk(Vector3.ZERO,r,6,r*.49,tint)
	disk(v(0,6),r*.96,2.5,r*.46,mix_color(tint,IVORY,.55))
	shade(v(0,10),r*.83,r*.4)
	end()

func _portal() -> void:
	# 门后住着小熊。横向滑动外板，门和把手一起移动，开度直接跟随手指。
	at_pixel(Vector2(640,324),-124)
	box(Vector3.ZERO,256,120,22,BRONZE)
	box(v(0,3,12),249,113,18,MERINGUE)
	box(v(144,0,30),103,115,11,WALL)
	for s in [-1,1]:
		box(v(144+100*s,0,40),9,121,13,TOAST)
		box(v(-101+64*s,3,29),47,76,9,POOL)
		box(v(-101+64*s,4,37),38,68,5,SKY)
		box(v(-101+64*s,10,46),38,4,4,VANILLA)
		box(v(-101+64*s,13,46),3,66,4,VANILLA)
	box(v(0,119,5),258,11,48,VELVET)
	for j in 9:
		var col:=ROAN if j%2==0 else IVORY
		box(v(57*(j-4),113,49),29,14,35,col,tilt(.31))
		egg(v(57*(j-4),100,77),29,16,12,col)
	end()
	at_pixel(Vector2(784,354),-23,1.55)
	attach("guest")
	character("bear","bear")
	fixed()
	end()
	for y in [225,450]:
		at_pixel(Vector2(640,y),51)
		box(Vector3.ZERO,256,7,16,BRONZE)
		box(v(0,3,7),250,3,14,GOLD)
		end()
	at_pixel(plan.grip,107)
	attach("rail")
	box(v(0,7),108,111,12,VELVET)
	box(v(0,8,9),105,109,13,ROAN)
	for j in 4:
		box(v((j-1.5)*45,8,18),20,98,5,0xe75851)
	for y in [-73,84]:
		box(v(0,y,24),94,8,5,0xf27c51)
		for s in [-1,1]:bead(v(77*s,y,29),4,GOLD)
	coin(v(0,4,26),41,8,COCOA)
	coin(v(0,4,32),35,8,GOLD)
	coin(v(0,4,37),28,8,OCHRE)
	heart(v(0,4,49),20,VANILLA)
	for i in [-1,1]:
		var a:=v(80*i,4,28)
		for s in [-1,1]:rod(a,a+v(-16*i,15*s),5,VANILLA,true)
	fixed()
	end()

func _station() -> void:
	at_pixel(Vector2(498,327),-117)
	for s in [-1,1]:
		rod(v(88*s,-101),v(88*s,86),10,TOAST,true)
		rod(v(88*s,21),v(42*s,76),6,TOAST,true)
	box(v(0,77),122,12,42,POOL)
	box(v(0,91),110,7,34,SEA_GLASS)
	coin(v(0,87,39),44,6,BRONZE)
	coin(v(0,87,46),38,6,MILK)
	for i in 12:bead(v(sin(i*TAU/12)*31,87+cos(i*TAU/12)*31,54),2.6,HAZEL)
	rod(v(0,87,57),v(0,111,57),3,WALL,true)
	rod(v(0,87,57),v(14,75,57),4,WALL,true)
	bead(v(0,87,60),5,ROAN)
	end()
	_rail_bed(Vector2(640,426),268)
	at_pixel(plan.grip,47)
	attach("rail")
	box(v(-1,-34),103,16,41,VELVET)
	box(v(-1,-30,3),102,11,42,ROAN)
	disk(v(-42,-2),35,46,34,POOL,roll(PI*.5))
	disk(v(-85,-2),37,8,37,SEA_GLASS,roll(PI*.5))
	coin(v(-53,-3,36),19,5,GOLD)
	star(v(-53,-3,43),13,IVORY,Basis.IDENTITY)
	disk(v(-64,37),15,22,15,COCOA)
	disk(v(-64,59),21,7,20,ROAN)
	box(v(46,10),48,49,28,ROAN)
	box(v(46,19,30),39,35,3,WALL)
	begin(v(46,5,34),Basis.IDENTITY,.71)
	character("bunny","bunny")
	end()
	box(v(46,-16,46),43,15,8,ROAN)
	box(v(46,65),57,8,40,GOLD)
	for i in 3:
		var p:=v(-64+62*i,-48,37)
		attach("axle",i,p)
		_hub(p,25,STEEL)
		fixed()
	rod(v(-65,-48,58),v(60,-48,58),3,GOLD,true)
	fixed()
	end()

func _huts() -> void:
	var pond:=island==9
	for i in 2:
		var x:float=plan.source[i].x
		_shelf(Vector2(x,427),115,SKY if pond else POOL)
		at_pixel(Vector2(x,350),-42)
		if pond:
			for s in [-1,1]:egg(v(58*s,-48),44,17,31,LEAF,roll(.18*s))
		else:
			box(Vector3.ZERO,85,70,28,TOAST)
			box(v(0,2,25),75,67,18,MERINGUE)
			box(v(0,-1,42),62,64,5,COCOA)
		end()
		at_pixel(Vector2(x,368),35,1.4)
		attach("reveal",i)
		sculpt(examples[i][0])
		fixed()
		end()
		at_pixel(plan.source[i],128)
		attach("lift",i)
		if pond:
			egg(v(0,-14),103,74,16,LEAF,roll(-.14))
			for j in range(-3,4):
				rod(v(1,-62,14),v(83*sin(.47*j),-25+65*cos(.47*j),15),3,MARSH,true)
			flower(v(-44,18,16),29,SHELL,Basis.IDENTITY)
		else:
			var tint:=ROAN if i==0 else LAPIS
			for s in [-1,1]:
				box(v(50*s,20),61,14,51,tint,roll(-.38*s))
				bead(v(91*s,3),14,tint)
			box(v(0,-18),98,26,38,tint)
			box(v(0,-37,34),99,8,11,mix_color(tint,IVORY,.26))
			coin(v(0,-10,40),19,5,GOLD)
			star(v(0,-10,48),13,IVORY,Basis.IDENTITY)
		fixed()
		end()

func _discovery() -> void:
	var garden:=island==9
	for i in 2:
		var center:Vector2=plan.target[i]
		_shelf(Vector2(center.x,426),108,PINE if garden else VELVET)
		at_pixel(center,-78)
		if garden:
			for s in [-1,1]:
				rod(v(s*56,-78),v(s*76,53),5,PINE,true)
				flower(v(73*s,48),27,CANDY if s==1 else GOLD,Basis.IDENTITY)
				egg(v(72*s,-4),20,8,7,LEAF,roll(s*.41))
		else:
			box(Vector3.ZERO,113,94,15,NIGHT_BLUE)
			for s in [-1,1]:
				for n in 3:egg(v(s*(78+n*15),0,17),14,102,12,VELVET if n%2==0 else ROAN)
				egg(v(s*46,88,29),73,23,17,ROAN,roll(.23*s))
			star(v(0,75,52),13,GOLD,Basis.IDENTITY)
		end()
		at_pixel(center,12,1.41)
		attach("focus",i)
		sculpt(examples[i][0])
		fixed()
		end()
	at_pixel(plan.grip,142)
	attach("rail")
	if garden:
		rod(v(52,-44),v(109,-99),12,BRONZE,true)
		rod(v(61,-53),v(111,-101),10,POOL,true)
		hoop(Vector3.ZERO,85,85,GOLD,Basis.IDENTITY)
		hoop(v(0,0,8),77,77,WALL,Basis.IDENTITY)
	else:
		rod(v(0,73),v(0,128),7,STEEL)
		box(v(0,117),32,23,12,WALL)
		egg(v(0,98),41,14,17,GOLD)
		hoop(Vector3.ZERO,87,87,GOLD,Basis.IDENTITY)
	for j in range(2,7):
		rod(v(-78*cos(.13*j),78*sin(.13*j),13),v(-78*cos(.13*(j+1)),78*sin(.13*(j+1)),13),3,IVORY,true)
	fixed()
	end()

func _carried(i:int,id:String,k:float) -> void:
	at_pixel(plan.source[i],109,k)
	attach("carry",i)
	sculpt(id)
	fixed()
	end()

func _orchard() -> void:
	if live:
		at_pixel(Vector2(640,421),-15)
		box(Vector3.ZERO,239,6,83,ROAN)
		for i in 9:box(v((i-4)*51,7),11,2,83,CANDY)
		for i in 4:box(v(0,8,(i-1.5)*42),237,2,10,MERINGUE)
		end()
		mold_at("basket",Vector2(640,378),2.1,23)
	else:
		at_pixel(Vector2(640,370),-57)
		rod(v(0,-61),v(0,107),27,BRONZE,true)
		for s in [-1,1]:
			rod(v(0,11),v(134*s,91),15,TOAST,true)
			egg(v(119*s,96),99,79,48,LEAF)
			egg(v(55*s,135),85,70,54,MARSH)
			egg(v(139*s,114,36),25,11,13,PINE,roll(.42*s))
		disk(v(0,-64),111,8,55,LEAF)
		end()
	for i in 2:
		if live:_shelf(plan.source[i]+Vector2.DOWN*61,69,GOLD)
		_carried(i,examples[i][0],1.64)

func _color_light() -> void:
	# 三套有限几何共用位置，变色只切换可见组，无需生成新纹理。
	for i in range(-1,2):
		var c:int=[0xe83738,0x2466e1,IVORY][i if i>=0 else 2]
		at_pixel(Vector2(640,301),13)
		attach("variant",i)
		if live:
			box(Vector3.ZERO,63,63,10,c,roll(PI*.25))
			box(v(0,0,10),58,58,4,mix_color(c,IVORY,.12),roll(PI*.25))
			for s in [-1,1]:
				rod(v(0,89,8),v(s*89,0,8),3.3,c,true)
				rod(v(0,-89,8),v(s*89,0,8),3.3,c,true)
				egg(v(16+11*s,-111),15,8,8,c,roll(.34*s))
			rod(v(0,86,16),v(0,-87,16),3,IVORY,true)
			rod(v(-86,0,16),v(86,0,16),3,IVORY,true)
			rod(v(0,-86),v(31,-136),3,BRONZE,true)
		else:
			egg(Vector3.ZERO,88,101,72,c)
			egg(v(-35,43,55),17,26,7,mix_color(c,IVORY,.58),roll(-.44))
			cone(v(0,-99),13,12,13,c)
			rod(v(0,-104),v(9,-137),2.5,TOAST,true)
		# 镜片的印记跟着颜色走，静音或不易分辨红蓝时也能看出动作结果。
		var seal:=v(0,0,24 if live else 73)
		if i==0:heart(seal,24,IVORY)
		if i==1:star(seal,23,IVORY,Basis.IDENTITY)
		fixed()
		end()
	for i in 2:
		var tint:=0xe83738 if i==0 else 0x2466e1
		at_pixel(plan.source[i],124)
		attach("carry",i)
		if live:
			for s in [-1,1]:
				egg(v(26*s,4),32,24,16,tint,roll(.28*s))
				box(v(16*s,-27),11,31,8,tint,roll(.33*s))
			bead(Vector3.ZERO,18,mix_color(tint,IVORY,.28))
		else:
			coin(Vector3.ZERO,58,8,HAZEL)
			coin(v(0,0,8),54,7,GOLD)
			coin(v(0,0,15),48,8,tint)
			bead(v(-21,20,22),8,mix_color(tint,IVORY,.56))
		if i==0:heart(v(0,0,28),17,IVORY)
		else:star(v(0,0,28),16,IVORY,Basis.IDENTITY)
		fixed()
		end()

func _ball_track() -> void:
	at_pixel(Vector2(640,432),-12)
	box(Vector3.ZERO,226,8,73,theme)
	box(v(0,9),223,4,67,VANILLA)
	for i in 8:box(v((i-3.5)*50,14),11,3,3,POOL)
	end()
	at_pixel(plan.target[1],-38)
	rod(v(-83,-176),v(-83,0),9,POOL,true)
	rod(v(-83,0),v(-54,0),10,POOL,true)
	hoop(Vector3.ZERO,63,63,ROAN if live else GOLD,Basis.IDENTITY)
	if live:
		for i in 7:rod(v((i-3)*14,-31),v((i-3)*9,-83),2.3,GLAZE,true)
		hoop(v(0,-67),35,14,IVORY,Basis.IDENTITY)
	end()
	at_pixel(plan.target[0],-19)
	if live:
		for s in [-1,1]:box(v(s*64,4),13,41,44,POOL)
		for i in 12:
			var angle:=PI*i/12
			rod(v(cos(angle)*64,33+sin(angle)*64),v(cos(angle+PI/12)*64,33+sin(angle+PI/12)*64),15,SEA_GLASS,true)
	else:
		for i in range(-1,2):
			disk(v(22*i,1,20*i),14,28,14,ROAN if i==0 else GOLD)
			bead(v(22*i,33,20*i),16,IVORY)
	end()
	# 轨迹是有限的一组小凸点。即使关闭动态，水平滚动与向上弹跳仍有不同的结果。
	for side in 2:
		at_pixel(plan.grip,81)
		attach("trail",side)
		for i in 5:
			var t:=(i+1)/6.0
			var p:=v(223*t,1,0) if side==0 else v(0,169*t,0)
			bead(p,7-i*.42,POOL if side==0 else ROAN)
			bead(p+v(-1,1,4),2.1,GLAZE)
		fixed()
		end()
	at_pixel(plan.grip,112,1.17)
	attach("ball_run")
	sculpt("ball")
	fixed()
	end()

func _kitchen() -> void:
	_shelf(Vector2(640,432),226,POOL if live else ROAN)
	for i in 2:
		_shelf(plan.source[i]+Vector2.DOWN*67,70,BRONZE)
		_carried(i,examples[i][0],1.6)
	at_pixel(Vector2(640,389),30)
	if live:
		hoop(v(42,31),31,36,POOL,Basis.IDENTITY)
		box(Vector3.ZERO,47,37,31,PINE)
		disk(v(0,34),34,12,27,WALL)
		disk(v(0,46),36,6,28,SEA_GLASS)
		coin(v(0,0,34),25,4,GOLD)
	else:
		hoop(v(52,0),30,36,ROAN,Basis.IDENTITY)
		disk(Vector3.ZERO,53,36,51,ROAN)
		disk(v(0,36),56,7,54,MERINGUE)
		coin(v(0,0,52),25,4,VANILLA)
	for i in range(-1,2):
		attach("variant",i)
		disk(v(0,47 if live else 41),30 if live else 49,3,26 if live else 49,[GLAZE,HONEY,COCOA][i if i>=0 else 2])
		var badge:=v(0,0,40 if live else 58)
		if i==0:
			coin(badge,21,3,BLUEBERRY)
			heart(badge+v(0,0,5),14,GLAZE)
		elif i==1:
			bead(badge,15,HONEY)
			egg(badge+v(12,13,11),10,5,5,LEAF,roll(.31))
		else:star(badge,17,WALL,Basis.IDENTITY)
		fixed()
	end()
	for i in 2:
		var tint:=IVORY if i==0 else HONEY
		at_pixel(Vector2(640,340),76)
		attach("liquid",i)
		rod(Vector3.ZERO,v((-1 if i==0 else 1)*10,72),8,tint,true)
		for s in [-1,1]:egg(v(17*s,13,2),5,9,5,tint,roll(s*.4))
		fixed()
		end()

func _face_mirror() -> void:
	var fur:=IVORY if live else 0xd58c51
	at_pixel(Vector2(640,322),-41)
	coin(Vector3.ZERO,154,12,BRONZE)
	coin(v(0,0,11),148,14,GOLD)
	coin(v(0,0,22),136,13,SEA_GLASS)
	egg(v(0,-10,42),113,93,61,fur)
	if not live:egg(v(0,-28,87),45,34,16,TAN)
	for s in [-1,1]:
		var a:=v(s*74,91 if live else 67,49)
		attach("tickle_ear",0 if s==-1 else 1,a)
		egg(a,32 if live else 39,65 if live else 39,26,fur,roll(s*.18))
		egg(a+v(0,2,18),21 if live else 27,48 if live else 25,13,PINK,roll(s*.18))
		fixed()
		_eye(v(43*s,5,96),14)
		egg(v(66*s,-21,91),16,9,6,CANDY)
		rod(v(0,-35,108),v(13*s,-42,105),3,COCOA,true)
	attach("tickle_nose",0,v(0,-24,111))
	egg(v(0,-24,111),17,11,9,ROAN if live else COCOA)
	bead(v(-5,-21,119),4,GLAZE)
	fixed()
	end()
	at_pixel(plan.grip,151)
	attach("probe")
	if live:
		rod(v(11,-14),v(49,-60),5,PINE,true)
		egg(v(44,-28),21,11,7,LEAF,roll(.58))
		flower(Vector3.ZERO,43,ROAN,Basis.IDENTITY)
	else:
		rod(v(-21,26),v(44,-52),4,TOAST,true)
		for j in range(-2,3):
			for s in [-1,1]:
				egg(v(j*9+s*10,-j*11+7*s,1),19,9,6,SKY if j%2 else LAPIS,roll(s*.24))
		rod(v(-21,27,9),v(22,-27,9),2.9,IVORY,true)
	fixed()
	end()

func _wardrobe() -> void:
	at_pixel(Vector2(640,337),-70)
	if live:
		box(v(0,49),212,84,13,BRONZE)
		box(v(0,48,15),199,74,7,MERINGUE)
		box(v(0,-56,53),217,42,74,POOL)
		box(v(0,-41,124),215,37,8,WALL)
		for s in [-1,1]:
			box(v(144*s,-61,132),21,38,5,BISCUIT)
			box(v(144*s,-36,138),16,13,5,GOLD)
		hoop(v(0,-55,138),39,19,HAZEL,Basis.IDENTITY)
		for j in 5:
			star(v((j-2)*80,88,27),11.5,SKY,Basis.IDENTITY)
	else:
		for s in [-1,1]:
			rod(v(213*s,-92),v(213*s,112),11,BRONZE,true)
			rod(v(173*s,-92),v(240*s,-92),11,HAZEL,true)
		rod(v(-222,105),v(222,105),11,TOAST,true)
		for s in [-1,1]:
			hoop(v(144*s,105),14,16,GOLD,Basis.IDENTITY)
			rod(v(144*s,93),v(144*s,68),4,HAZEL,true)
			for d in [-1,1]:rod(v(144*s,68),v(144*s+d*69,40),6,GOLD,true)
	end()
	_carried(0,"hat",1.82)
	_carried(1,"scarf",1.62)

func _forecast() -> void:
	at_pixel(Vector2(640,320),-115)
	if live:
		egg(v(0,-113),241,32,55,LEAF)
		for s in [-1,1]:
			rod(v(198*s,137),v(198*s,31),5,GOLD)
			bead(v(198*s,131),12,BRONZE)
	else:
		box(Vector3.ZERO,247,132,14,TOAST)
		box(v(0,1,14),234,118,8,PORCELAIN)
		box(v(0,-111,31),256,13,44,BRONZE)
		for s in [-1,1]:
			for j in 3:egg(v((195+20*j)*s,11,24),18,117,17,CANDY if j%2 else ROAN)
	end()
	var sun:=Vector2(640,267) if live else Vector2(762,274)
	mold_at("sun",sun,1.72,-49)
	if live:
		for i in 2:
			at_pixel(plan.source[i],81)
			attach("press",i)
			rod(v(0,23),v(0,108),4,BRONZE,true)
			coin(Vector3.ZERO,43,9,TOAST)
			begin(v(0,0,12),Basis.IDENTITY,.8)
			sculpt("sun" if i==0 else "rain")
			end()
			fixed()
			end()
		for i in 3:mold_at("flower",Vector2(540+i*98,381),1.23,3)
	at_pixel(sun if live else plan.grip,37,2.33)
	attach("cloud_slide" if live else "rail")
	sculpt("cloud")
	fixed()
	end()
	at_pixel(sun+Vector2.DOWN*48,86)
	attach("rainfall")
	for i in 7:
		egg(v((i-3)*26,-(i%3)*22),5,13,6,LAPIS,roll(-.19))
		egg(v((i-3)*26,-(i%3)*22+5,4),2,5,2,SKY,roll(-.19))
	fixed()
	end()
	at_pixel(Vector2(650 if live else 550,390),127,1.45)
	attach("umbrella_open")
	sculpt("umbrella")
	fixed()
	end()

func _shell_rows() -> void:
	at_pixel(Vector2(640,310),-33)
	if live:
		box(Vector3.ZERO,228,114,14,BRONZE)
		box(v(0,0,14),221,107,11,GOLD)
		box(v(0,0,22),203,89,12,VANILLA)
		box(v(0,-38,37),172,39,3,SKY)
		egg(v(0,-54,41),136,20,9,LEAF)
		flower(v(-94,-24,52),26,CANDY,Basis.IDENTITY)
		flower(v(-43,-34,52),22,ROAN,Basis.IDENTITY)
	else:
		egg(v(0,-94),250,42,68,BISCUIT)
		for j in range(-2,3):
			box(v(j*85,-17),43,75,32,TAN)
			for k in [-1,1]:box(v(j*85+25*k,64),15,16,26,MERINGUE)
		egg(v(-88,-58,37),28,42,11,BRONZE)
		box(v(-88,-76,37),28,26,9,BRONZE)
		rod(v(-162,68),v(-162,132),3,BRONZE)
		box(v(-139,119),23,13,5,ROAN)
	end()
	var n:=number+1
	for i in n+1:
		var p:=Vector2(640+(i*2-n)*38,258)
		at_pixel(p,42)
		coin(Vector3.ZERO,33,6,HAZEL)
		coin(v(0,1,7),29,4,TOAST)
		end()
		if i<n:mold_at(["blue_shell","pink_shell","yellow_shell"][i%3],p,.78,73)
	_shelf(plan.target[0]+Vector2.DOWN*11,61,POOL)
	at_pixel(plan.grip,139,.84)
	attach("rail")
	sculpt("pink_shell")
	fixed()
	end()

func _crossing() -> void:
	if live:
		_rail_bed(Vector2(486,367),111)
		_shelf(Vector2(795,364),112,SKY)
		for i in 2:
			at_pixel(plan.target[i],13,1.63)
			attach("vehicle",i)
			sculpt(examples[i][0])
			fixed()
			end()
		at_pixel(plan.grip,151)
		attach("place")
		hoop(v(0,25),20,17,HAZEL,Basis.IDENTITY)
		box(Vector3.ZERO,49,31,18,OCHRE)
		for s in [-1,1]:box(v(29*s,0,18),5,30,3,BRONZE)
		star(v(0,0,21),14,IVORY,Basis.IDENTITY)
		fixed()
		end()
	else:
		_rail_bed(Vector2(640,315),249)
		at_pixel(Vector2(640,428),-52)
		egg(Vector3.ZERO,251,21,63,SKY)
		for j in 9:egg(v((j-4)*51,6,43),30,8,13,OCEAN)
		end()
		for i in 2:
			at_pixel(plan.source[i],48,1.47)
			attach("drive",i)
			sculpt(examples[i][0])
			fixed()
			end()

func _hideout() -> void:
	at_pixel(Vector2(673,330),-6)
	for s in [-1,1]:
		box(v(128*s,-50),13,57,34,HAZEL)
		box(v(128*s,-94),21,9,41,BISCUIT)
		if live:
			box(v(129*s,64,-39),10,92,9,BRONZE)
			bead(v(129*s,145,-39),14,GOLD)
	if live:
		for i in 3:box(v(0,34+i*38,-41),161,15,9,POOL)
		box(v(0,6),168,14,52,SPEARMINT)
		for s in [-1,1]:bead(v(127*s,5,48),5,GOLD)
	else:
		box(v(0,6),172,12,77,TOAST)
		box(v(0,16),174,7,77,ROAN)
		for j in 9:egg(v((j-4)*38,3,71),21,17,8,ROAN if j%2==0 else VELVET)
	end()
	at_pixel(plan.grip,105,1.36)
	attach("place")
	sculpt("car" if live else "ball")
	fixed()
	end()

func _snack_or_nap() -> void:
	if live:
		for i in 2:
			_shelf(plan.source[i]+Vector2.DOWN*78,98,POOL if i==0 else LAVENDER)
			_carried(i,"bread" if i==0 else "pillow",1.8)
	else:
		mold_at("bed",Vector2(790,388),2.21,-27)
		at_pixel(Vector2(488,402),-8)
		disk(v(0,0),105,13,60,BISCUIT)
		disk(v(0,-28),23,21,26,HAZEL)
		end()
		at_pixel(plan.grip,35,1.27)
		attach("rail")
		character("bunny","bunny")
		fixed()
		end()
		mold_at("bread",Vector2(445,375),1.11,94)
		at_pixel(Vector2(809,389),111)
		attach("quilt")
		box(Vector3.ZERO,68,27,9,LAVENDER)
		box(v(0,22,8),71,6,7,GLAZE)
		star(v(0,-2,14),14,GOLD,Basis.IDENTITY)
		fixed()
		end()

func _puppet_dance() -> void:
	if live:
		_shelf(Vector2(500,422),102,ROAN)
		_shelf(Vector2(780,421),102,POOL)
		at_pixel(Vector2(500,410),-25)
		for j in 15:
			var a:=j*TAU/5
			var b:=(j+1)*TAU/5
			attach("spring",j)
			rod(v(46*cos(a),j*5,36*sin(a)),v(46*cos(b),(j+1)*5,36*sin(b)),6,STEEL,true)
			fixed()
		end()
		at_pixel(plan.source[0],29)
		attach("press",0)
		disk(Vector3.ZERO,74,15,55,ROAN)
		disk(v(0,15),68,5,52,GOLD)
		begin(v(0,66),Basis.IDENTITY,1.09)
		sculpt("rabbit")
		end()
		fixed()
		end()
		at_pixel(plan.source[1],36,1.94)
		attach("press",1)
		sculpt("drum")
		fixed()
		end()
	else:
		_shelf(Vector2(640,429),179,POOL)
		at_pixel(plan.grip,0,1.41)
		attach("dancer")
		sculpt("robot")
		fixed()
		end()
		for i in 2:
			var s:=-1 if i==0 else 1
			at_pixel(Vector2(640+131*s,361),89)
			attach("palms",i)
			egg(Vector3.ZERO,37,34,24,TAN)
			for j in 4:
				var x:=(j-1.5)*16
				rod(v(x,12),v(x,50+3*sin(j)),8,TAN,true)
			rod(v(-23*s,-8),v(-47*s,18),10,TAN,true)
			heart(v(0,0,26),16,ROAN)
			box(v(0,-31),30,10,17,LAPIS)
			fixed()
			end()
		at_pixel(plan.target[0],-41)
		for s in [-1,1]:rod(v(0,0),v(27*s,-27),8,GOLD,true)
		rod(v(0,-7),v(0,-44),7,GOLD,true)
		end()

func _alphabet() -> void:
	if live:
		_receiver()
		for i in 2:
			_shelf(plan.source[i]+Vector2.DOWN*72,74,theme)
			at_pixel(plan.source[i],122,1.33)
			attach("carry",i)
			if island==17:
				box(v(0,0,-32),57,55,6,GOLD)
				box(v(0,0,-26),52,50,4,IVORY)
			sculpt(examples[i][0])
			fixed()
			end()
			at_pixel(Vector2(640,223),132,1.14)
			attach("variant",i)
			letter_key(examples[i][5])
			fixed()
			end()
		return
	if island==17:
		at_pixel(Vector2(640,308),-116)
		box(Vector3.ZERO,248,137,16,NIGHT_BLUE)
		for j in 9:star(v((j-4)*53,97-27*(j%3)),6+j%3,GOLD,Basis.IDENTITY)
		end()
	for i in 2:
		var p:Vector2=plan.target[i] if island==17 else plan.source[i]
		var x:=p.x
		_shelf(Vector2(x,421),105,theme)
		if island==15:
			at_pixel(Vector2(x,345),-14)
			egg(Vector3.ZERO,96,89,37,TOAST)
			egg(v(0,4,15),80,74,31,HAZEL)
			end()
		elif island==16:
			at_pixel(Vector2(x,368),-6)
			egg(v(0,-33),105,29,37,POOL)
			box(v(0,-16),111,7,36,LEMON)
			rod(v(-63,-10),v(-63,182),8,BRONZE,true)
			for j in range(-1,2):coin(v(49*j,-32,36),13,3,IVORY)
			end()
		at_pixel(Vector2(x,358 if island!=16 else 306),48,1.31)
		attach("reveal",i)
		sculpt(examples[i][0])
		fixed()
		end()
		at_pixel(p,131)
		if island==15:
			attach("lift",i)
			egg(v(0,5),104,56,30,HAZEL)
			box(v(0,-14),104,17,36,BROWN)
			rod(v(0,45),v(7,64),8,BRONZE,true)
			egg(v(37,56),27,11,8,LEAF,roll(.26))
		elif island==16:
			attach("press",i)
			box(v(0,0),79,57,8,ROAN if i==0 else LAPIS)
			box(v(0,-49,7),76,4,4,GOLD)
		else:
			attach("starlight",i)
			star(Vector3.ZERO,85,GOLD,Basis.IDENTITY)
		begin(v(0,0,39),Basis.IDENTITY,1.03)
		letter_key(examples[i][5])
		end()
		fixed()
		end()
	if island==17:
		at_pixel(plan.grip,201)
		attach("rail")
		hoop(Vector3.ZERO,68,68,SEA_GLASS,Basis.IDENTITY)
		rod(v(0,-67),v(0,-104),10,BRONZE,true)
		egg(v(0,-115),44,21,27,POOL)
		coin(v(0,-115,26),14,5,GOLD)
		fixed()
		end()

func _receiver() -> void:
	at_pixel(Vector2(640,346),-42)
	match island:
		15:
			box(Vector3.ZERO,93,99,37,TOAST)
			egg(v(0,101),124,55,41,LEAF)
			egg(v(0,-12,28),70,67,25,HAZEL)
			egg(v(0,-13,36),61,61,24,COCOA)
			for s in [-1,1]:rod(v(79*s,-43,35),v(79*s,52,35),4,BROWN,true)
		16:
			rod(v(-90,-55),v(-109,46),7,BRONZE,true)
			rod(v(-109,46),v(-143,46),8,ROAN,true)
			box(v(0,-25),105,37,32,POOL)
			for s in [-1,1]:_hub(v(67*s,-66,33),28,TOAST)
			box(v(0,6),111,7,39,GOLD)
		17:
			box(Vector3.ZERO,86,73,37,ROAN)
			for s in [-1,1]:_hub(v(51*s,74,11),47,IVORY)
			box(v(0,-9,40),77,9,5,COCOA)
			rod(v(-60,-71),v(-60,-91),9,HAZEL,true)
			rod(v(60,-71),v(60,-91),9,HAZEL,true)
	end()
