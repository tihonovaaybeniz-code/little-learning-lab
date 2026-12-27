extends "res://english/voyage/toys.gd"
## 各车轮用实际半径换算角速度。两个等大的驱动轮由同相曲柄和一根刚性连杆连接。
const RAIL_ORIGIN:=Vector2(640,542)
const HEIGHT:=150.0
const PAPERCOLOR:=0xfff3d2
const CAR_DARK:=0x376e85

func rails() -> void:
	begin(Layout.at_point(RAIL_ORIGIN,HEIGHT))
	box(v(0,-20),652,9,72,0xbb805f)
	for j in 26:
		var x:=float(50*j-625)
		box(v(x,-9),15,6,69,TOAST if j%2==0 else 0xd78749)
		for side in [-1,1]:bead(v(x,-3,60*side),2.5,ROAST)
	for side in [-1,1]:
		box(v(0,-2,45*side),657,5,7,METAL)
		box(v(0,1,45*side),657,2.5,8,STEEL)
	end()

func _wheel(x:float,r:float,powered:bool=false) -> void:
	var axle:=v(x,r+3,45)
	coin(v(x,r+3,-45),r,6,INK)
	rod(v(x,r+3,-45),axle,5,METAL)
	coin(axle,r,8,INK)
	coin(axle+v(0,0,6),r*.84,5,STEEL)
	coin(axle+v(0,0,10),r*.76,4,livery[0] if powered else MARINE)
	joint("wheel",axle,r)
	for k in (4 if powered else 3):
		var ray:=roll(PI*k/(4.0 if powered else 3.0)).y*r*.59
		rod(axle-ray+v(0,0,14),axle+ray+v(0,0,14),r*.080,PEACH if powered else WAVE)
	coin(axle+v(0,0,15),r*.31,4,GOLD)
	if powered:coin(axle+v(0,-12,18),5.2,4,VANILLA)
	fixed()

func _conductor() -> void:
	# 驾驶室里的小熊由同一套陶土工具捏成，手臂绕肩膀挥动。
	begin(v(-74,112,41),Basis.IDENTITY,.59)
	miniature=true
	bear_head(v(0,0),1.0)
	miniature=false
	disk(v(0,30),32,9,28,MARINE)
	disk(v(0,25,7),36,5,31,INK)
	star(v(0,31,28),9,GOLD,Basis.IDENTITY)
	joint("wave_driver",v(28,-25,15))
	rod(v(28,-25,15),v(46,-5,21),8.2,TOAST,true)
	bead(v(46,-4,23),11,PEACH)
	fixed()
	end()

func engine() -> void:
	begin(Layout.at_point(RAIL_ORIGIN,HEIGHT)+v(Layout.ENGINE.x-640,0))
	anchor("engine",v(0,87,0))
	shade(v(0,5,0),147,66,.36)
	box(v(0,54),111,13,47,MARINE)
	box(v(0,64),118,6,51,livery[2])
	box(v(0,69),114,4,49,ROAST)
	# 锅炉沿行车方向横置，铜箍、烟箱、前灯与保险杠顺次向车头伸出。
	disk(v(38,100),46,68,46,livery[0],roll(PI/2))
	for x in [-10,50,90]:
		disk(v(x,100),48,4,48,GOLD,roll(PI/2))
		disk(v(x-2,100),48.5,1.6,48.5,VANILLA,roll(PI/2))
	disk(v(99,100),48,9,48,METAL,roll(PI/2))
	disk(v(107,100),41,6,41,MARINE,roll(PI/2))
	disk(v(115,100),25,8,25,LEMON,roll(PI/2))
	for side in [-1,1]:
		box(v(121,55,side*36),12,11,9,CHERRY)
		bead(v(124,72,side*36),7,LEMON,1.0)
	for n in 5:
		rod(v(109,55,21*n-42),v(136,19,21*n-42),4.3,livery[0],true)
	box(v(132,19),9,5,48,livery[2])
	# 面向孩子的锅炉铭牌。
	coin(v(22,99,47),29,6,ROAST)
	coin(v(22,99,52),25,4,livery[2])
	coin(v(22,99,56),21,3,GLAZE)
	star(v(22,99,60),17,livery[0],Basis.IDENTITY)
	rod(v(-20,75,46),v(89,75,46),3.2,PEACH,true)
	# 烟囱法兰和汽笛。
	disk(v(70,141),26,8,26,METAL)
	disk(v(70,161),17,18,17,INK)
	disk(v(70,175),24,8,24,livery[0])
	disk(v(70,182),26,4,26,GOLD)
	disk(v(70,186),20,2,20,INK)
	disk(v(6,144),16,9,16,HONEY)
	egg(v(6,151),16,14,16,livery[2])
	bead(v(6,165),5.5,ROAST)
	# 圆顶驾驶室、窗框和列车长。车笛活动时小熊探出窗外。
	box(v(-70,105),48,43,39,livery[1])
	box(v(-70,113,37),41,33,7,GOLD)
	box(v(-70,112,43),36,29,6,INK)
	_conductor()
	box(v(-70,84,50),40,4,7,VANILLA)
	box(v(-70,154),58,9,49,ROAST)
	box(v(-70,160),60,7,50,livery[0])
	egg(v(-70,164),55,8,44,livery[0])
	box(v(-69,153,49),52,3,3,livery[2])
	for n in 5:bead(v(-110+20*n,153,52),3.3,GLAZE)
	# 车轮、连杆和导向活塞在同一曲柄相位下运动。
	_wheel(-73,29,true)
	_wheel(-6,29,true)
	_wheel(68,20)
	joint("crank",v(-40,32,65))
	rod(v(-73,20,66),v(-6,20,66),4.3,STEEL,true)
	for x in [-73,-6]:coin(v(x,20,68),4.8,3,MILK)
	fixed()
	box(v(62,47,42),30,8,12,STEEL)
	joint("piston",v(24,47,54))
	rod(v(5,47,54),v(68,47,54),3.6,CHALK,true)
	fixed()
	for i in 4:
		var center:=v(70,190,-5)
		joint("puff",center,i)
		bead(center,13+i*1.8,GLAZE)
		bead(center+v(10,-1,-1),9+i*1.2,VANILLA)
		fixed()
	end()

func _car_body(n:int,seat:bool) -> void:
	var tint:int=livery[0] if n==0 and not seat else livery[1]
	var top:=96.0 if seat else 117.0
	begin(Layout.at_point(RAIL_ORIGIN,HEIGHT)+v(Layout.WAGONS[n].x-640,0))
	shade(v(0,4,0),105,62,.33)
	rod(v(82,37,0),v(122,37,0),7,METAL,true)
	box(v(0,44),92,8,49,ROAST)
	box(v(0,49),90,6,50,GOLD)
	box(v(0,(top+50)*.5),88,(top-50)*.5,47,tint)
	box(v(0,top),92,5,51,mix_color(tint,GLAZE,.21))
	if seat:box(v(0,top+4),72,5,41,PEACH)
	for sign_x in [-1,1]:
		box(v(sign_x*76,(top+50)*.5,46),5,(top-52)*.5,4,mix_color(tint,INK,.16))
		for y in [59,top-8]:bead(v(sign_x*76,y,51),3,GOLD)
		_wheel(sign_x*54,19)
	end()

func _letter_block(letter:String,index:int,empty:bool,show_example:bool=true) -> void:
	var tint:=CHERRY if index==0 else TEAL
	var edge:=0xa47551 if empty else tint
	var main:=0xe6c399 if empty else PAPERCOLOR
	box(v(0,0,-10),60,44,19,edge)
	box(v(0,0,9),56,41,5,main)
	if empty:
		box(v(0,0,13),52,38,4,0xffedc8)
		if show_example:
			begin(v(0,0,17),Basis.IDENTITY,.91)
			lettering(letter,0xc4a781)
			end()
		else:
			for s in [-1,1]:bead(v(11*s,0,17),4.6,TOAST)
	else:
		begin(v(0,0,15),Basis.IDENTITY,.91)
		lettering(letter,0xb52b46 if index==0 else 0x067478)
		end()

func _car(g,n:int) -> void:
	var r=g.trip
	var seat:bool=r.letters==""
	var id:="car/"+str(n)
	var p:Vector2=Layout.WAGONS[n]
	_car_body(n,seat)
	joint("car",Layout.at_point(p,262),n)
	if seat:
		begin(Layout.at_point(p+Vector2(0,25),256),Layout.CAMERA)
		box(v(0,0),65,18,6,VANILLA)
		anchor("plate/"+str(n))
		end()
		if r.seats[n]!="":
			begin(Layout.at_point(p+Vector2(0,-37),248),tilt(-.04),.62)
			joint("passenger",Vector3.ZERO,n)
			anchor(id)
			miniature=true
			sculpt(r.seats[n])
			miniature=false
			fixed()
			end()
		else:
			begin(Layout.at_point(p+Vector2(0,-23),242),Layout.CAMERA)
			anchor(id)
			coin(Vector3.ZERO,26,5,WAVE)
			for angle in [0.0,PI*.5]:box(v(0,0,6),14,3.3,2.8,MILK,roll(angle))
			end()
	else:
		begin(Layout.at_point(p,248),Layout.CAMERA)
		anchor(id)
		_letter_block(r.letters[n],n,not r.has_car(n),r.record.rides==0)
		end()
	fixed()

func steam_train(g) -> void:
	joint("train")
	for i in 3:_car(g,i)
	engine()
	fixed()

func block_stand(g) -> void:
	var r=g.trip
	begin(Layout.at_point(Vector2(640,685),342))
	box(v(0,-2),319,10,37,BROWN)
	box(v(0,6),329,8,40,PEACH)
	for i in 3:
		var x:=float(i-1)*212
		shade(v(x,15),85,39,.33)
		for sign_x in [-1,1]:bead(v(x+77*sign_x,8,37),4.1,GLAZE)
	end()
	for n in r.rack.size():
		if not r.visible_rack(n):continue
		var angle:float=.045*(1-n)
		begin(Layout.at_point(Layout.BLOCKS[n],390),Layout.CAMERA*tilt(.12)*yaw(angle),1.06)
		joint("rack",Vector3.ZERO,n)
		anchor("rack/"+str(n))
		var index:=0
		if r.page=="story" and r.phase==Phase.BUILD:index=r.target.find(r.rack[n])
		_letter_block(r.rack[n],index,false)
		fixed()
		end()
