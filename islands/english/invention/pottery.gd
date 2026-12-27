extends "res://english/outing/objects.gd"
## 沿用英语小镇的软陶、彩釉、布偶和玩具。蜜蜂滑车、细绳、抓臂、棉球和可敲响的小鼓在这里单独塑形。
const Rack=preload("res://english/invention/layout.gd")
const Orders=Rack.Orders
const Lines=Orders.Lines
const Lift=preload("res://english/invention/lift.gd")
const AQUA:=0x21afa9
const SEA:=0x158183
const POOL:=0x80ddd1
const TURQUOISE:=0x347b89
const NAVY:=0x345371
const CLOVE:=0x684332
const PUMPKIN:=0xf17843
const MELON:=0xffaa72
const ACAI:=0x8155ad
const FROST:=0xfffcf1
const TINT:={"red":0xe83f46,"blue":0x2676e2,"yellow":0xffcb27,"green":0x39b653}
const FACE_TINT:={"red":0xc9394c,"blue":0x2368cf,"yellow":0xb15e11,"green":0x16775b}
const SIZES:={"car":1.33,"ball":1.0,"plane":1.31,"drum":1.19,"train":1.33,
	"teddy":1.17,"dog":1.20,"cat":1.21,"robot":1.19}
var mounts:={}
var owners:={}
var anchors:={}
var count:=0

func wipe() -> void:
	reset()
	labels.clear()
	mounts.clear()
	owners.clear()
	anchors.clear()
	count=0

func joint(tag:String,at_point:=Vector3.ZERO,value:float=0.0) -> void:
	clip(tag,at_point,value)
	mounts[motion]=[pose.basis,pose.basis.inverse()]

func pin(tag:String,at_point:=Vector3.ZERO) -> void:
	anchors[tag]=[motion,pose*at_point]

func projected(tag:String) -> Vector2:
	var node:Array=anchors[tag]
	return Rack.screen(_transforms[node[0]]*node[1])

func enamel(id:String,p:Vector3,s:float) -> void:
	# 红心、蓝星、黄太阳、绿叶与色块同时出现，色觉不同也能认图案。
	begin(p,Basis.IDENTITY,s)
	match id:
		"red":
			heart(v(0,-1),15,FROST)
			bead(v(-6,5,6),2.1,MERINGUE)
		"blue":star(v(0,0),17,FROST,Basis.IDENTITY)
		"yellow":
			for i in 8:
				var b:=roll(TAU*i/8.0)
				egg(b.y*13.7,1.75,3.75,2.3,CLOVE,b)
			coin(v(0,0),8.8,2.1,CLOVE)
		"green":
			egg(v(-2,1),9.4,16,3.4,FROST,roll(-.66))
			rod(v(-13,-12,4),v(4,8,4),1.6,SEA,true)
			rod(v(-4,-2,4),v(-5,6,4),1.2,SEA,true)
	end()

func stamp(p:Vector3,tone:String,s:float) -> void:
	begin(p,Basis.IDENTITY,s)
	coin(v(0,0),25,4.8,FROST)
	coin(v(0,0,5),21.8,4,TINT[tone])
	enamel(tone,v(0,0,9),.94)
	end()

func _cotton_ball() -> void:
	# 以主色为球体本色，缝线只用低对比亮色，避免把花球认成另一个颜色。
	bead(v(0,0),55,accent,.42)
	for i in 6:
		var b:=yaw(i*PI/3.0)
		egg(b.z*46,4.2,36,9.8,mix_color(accent,FROST,.54),b*roll(.34))
	coin(v(0,0,54),16,2.3,mix_color(accent,FROST,.35))
	star(v(0,0,57),11.8,MILK,Basis.IDENTITY)
	egg(v(-19,22,47),6.8,3.9,2.2,mix_color(accent,FROST,.80),roll(.4))

func _snare() -> void:
	# 鼓槌各自绕手柄端抬起和落下，鼓面在击打时有轻微回弹。
	disk(v(0,-12),43,27,38,accent)
	for i in 7:
		var b:=yaw((i-3)*.47)
		var c:=yaw((i-2)*.47)
		var side:=1 if i%2 else -1
		var tip:=v(43*b.z.x,-12+21*side,38*b.z.z)
		if i<6:rod(tip,v(43*c.z.x,-12-21*side,38*c.z.z),1.85,MERINGUE,true)
		bead(tip,3.2,GOLD)
	for s in [-1,1]:
		disk(v(0,-12+27*s),46,4.3,41,mix_color(accent,COCOA,.27))
		disk(v(0,-12+26*s),46.5,1.7,41.5,MERINGUE)
	coin(v(0,-12,38),13,3.1,accent)
	star(v(0,-12,42),11.5,FROST,Basis.IDENTITY)
	joint("skin",v(0,17))
	disk(v(0,18),43,3,39,FROST)
	fixed()
	for s in [-1,1]:
		var handle:=v(45*s,21,s*6)
		joint("stick",handle,s)
		rod(handle,v(8*s,42,s*6),3.6,HAZEL,true)
		rod(handle,v(36*s,26,s*6),4.2,TAN,true)
		bead(v(8*s,42,s*6),9.6,accent)
		bead(v(7*s,45,8+s*6),2.35,MERINGUE)
		fixed()

func toy(key:String,factor:float,owner:int=-1,neutral:bool=false) -> void:
	var first:=groups.size()
	var id:=Orders.shape(key)
	var color:=Orders.hue(key)
	accent=TINT.get(color,CHERRY if id!="robot" else LAPIS)
	second=mix_color(accent,MILK,.22) if not color.is_empty() else AQUA
	# 没有限定颜色且同类玩具有多种涂装时，用原木样品表达物名，不能暗示只收某种颜色。
	if neutral:
		accent=0xe0a06b
		second=0xffdfac
	var turn:float={"car":-.12,"plane":-.10,"train":-.12,"teddy":-.08,"cat":.10,"dog":-.11,"robot":.06}.get(id,0.0)
	begin(v(0,0),yaw(turn),SIZES[id]*factor)
	match id:
		"ball":_cotton_ball()
		"drum":
			begin(v(0,-2.6))
			_snare()
			end()
		"plane":
			sculpt(id)
			# 小镇飞机原本在空中飞，补一对圆脚轮，让它停在货台上也能稳稳落地。
			for x in [-26,15]:
				rod(v(x,-4,7),v(x-2,-34,11),2.6,STEEL,true)
				coin(v(x-2,-34,11),8,4.8,NAVY)
				coin(v(x-2,-34,16),4.5,1.8,FROST)
				bead(v(x-2,-34,18),2.4,accent)
		"teddy":
			# 泰迪熊的橙色蝴蝶结与右侧穿背带裤的小熊区分开。
			accent=PUMPKIN
			sculpt(id)
		_:
			sculpt(id)
	end()
	for group in range(first,groups.size()):owners[group]=owner

func _rivet(p:Vector3,r:float=8.0,tint:int=GOLD) -> void:
	coin(p,r,r*.33,tint)
	coin(p+v(0,0,r*.3),r*.68,r*.23,MERINGUE)
	box(p+v(0,0,r*.58),r*.49,r*.108,r*.13,mix_color(tint,COCOA,.27),roll(.61))

func _track() -> void:
	# 滑轨和立柱置于手、玩具和台面后方，花纹只落在支架上。
	for x in [65,848]:
		begin(Rack.world(Vector2(x,349),-173),Rack.CAMERA)
		box(v(0,0),21,199,15,SEA)
		box(v(0,0,16),15,196,5,AQUA)
		box(v(-8,4,20),2,152,2,POOL)
		for i in 7:coin(v(1,150-i*49,22),4.6,2.3,SEA)
		for s in [-1,1]:
			box(v(0,163*s,2),27,12,21,POOL)
			_rivet(v(0,163*s,24))
		end()
	begin(Rack.world(Vector2(619,Rack.TRACK),-114),Rack.CAMERA)
	box(v(0,0),584,22,20,SEA)
	box(v(0,3,15),581,17,13,POOL)
	box(v(0,4,25),564,10,6,NAVY)
	box(v(0,7,31),558,2.1,2.1,TURQUOISE)
	for n in 39:box(v((n-19)*28,-1,30),7.2,2.6,2.3,STEEL,roll(.03))
	for s in [-1,1]:
		begin(v(565*s,2,23))
		coin(v(0,0),29,8,AQUA)
		coin(v(0,0,7),22,6.5,GLAZE)
		star(v(0,0,14),16,GOLD,Basis.IDENTITY)
		end()
	end()

func _trolley() -> void:
	begin(Rack.world(Vector2(Rack.BASE.x,Rack.TRACK),139),Rack.CAMERA)
	joint("carriage")
	pin("carriage")
	box(v(0,1,-14),53,28,14,TURQUOISE)
	for s in [-1,1]:
		var hub:=v(47*s,1,4)
		joint("wheel",hub,s)
		coin(hub,21,9,NAVY)
		coin(hub+v(0,0,9),16,6,AQUA)
		for i in 3:
			var b:=roll(TAU*i/3)
			egg(hub+b.y*10+v(0,0,15),3.2,4,1.8,FROST,b)
		_rivet(hub+v(0,0,15),8)
		fixed()
		joint("wing",v(31*s,9),s)
		egg(v(50*s,14,-12),26,13,8,0xb7f2ee,roll(.46*s))
		egg(v(56*s,17,-4),11,4,2,FROST,roll(.46*s))
		fixed()
		rod(v(14*s,21,11),v(23*s,36,10),2.75,CLOVE,true)
		bead(v(23*s,36,10),6.4,PUMPKIN)
		bead(v(22*s-2,38,15),1.4,MILK)
	egg(v(0,0,14),45,29,23,GOLD)
	egg(v(0,-3,27),35,22,13,0xffdb6f)
	for s in [-1,1]:
		egg(v(34*s,4,24),4.8,17,5.6,COCOA,roll(.17*s))
		_eye(v(15*s,2,40),4)
		egg(v(23*s,-7,36),5.8,3,2.3,PINK)
		egg(v(2.6*s,-6,40),3.5,1.55,1.5,CLOVE,roll(.36*s))
	egg(v(-6,17,34),10,3,2.1,MERINGUE,roll(.11))
	fixed()
	end()

func _cord() -> void:
	begin(Rack.world(Vector2(Rack.BASE.x,Rack.ROPE),149),Rack.CAMERA)
	joint("cable")
	pin("rope_end",v(0,-65))
	for s in [-1,1]:
		rod(v(8*s,0),v(8*s,-65),4.1,NAVY)
		rod(v(8*s-1,0,3.3),v(8*s-1,-65,3.3),1.1,STEEL)
	for j in 5:rod(v(-8,-9-j*12),v(8,-12-j*12),1.4,TURQUOISE)
	fixed()
	end()

func _finger(side:int) -> void:
	# 两处关节按手掌空间的同一套尺寸装配。实际端点和接触位置可由无渲染核对直接读取。
	begin(v(side*Lift.HINGE.x,-Lift.HINGE.y,0))
	joint("upper",v(0,0),side)
	rod(v(0,0),v(0,-Lift.UPPER),11.5,AQUA,true)
	rod(v(0,-7,9),v(0,-Lift.UPPER+7,9),3.4,POOL,true)
	pin("arm"+str(side),v(0,-Lift.UPPER))
	fixed()
	joint("lower",v(0,0),side)
	pin("elbow"+str(side))
	rod(v(0,0),v(0,-Lift.LOWER),9.5,FROST,true)
	rod(v(0,-7,8),v(0,-Lift.LOWER+8,8),2.6,0xffd48d,true)
	coin(v(0,0,5),14,8,SEA)
	_rivet(v(0,0,13),9.3)
	fixed()
	joint("pad",v(0,0),side)
	pin("pad"+str(side))
	egg(v(0,0,2),10.3,14.2,12,PUMPKIN,roll(-.13*side))
	egg(v(-5*side,0,3),6.1,10,12.6,MELON)
	coin(v(0,0,13),4.2,2.3,MILK)
	fixed()
	end()

func _claw() -> void:
	_trolley()
	_cord()
	begin(Rack.world(Rack.BASE-Vector2(0,Rack.DROP),160),Rack.CAMERA)
	joint("palm")
	pin("palm")
	for side in [-1,1]:_finger(side)
	box(v(0,0),31,15,14,TURQUOISE)
	box(v(0,3,6),29,13,12,AQUA)
	for s in [-1,1]:_rivet(v(21*s,-6,16),7.4)
	coin(v(0,0,15),17.3,7.3,FROST)
	coin(v(0,0,22),13.8,4.2,GOLD)
	heart(v(0,-1,27),9,CHERRY)
	fixed()
	end()

func _counter() -> void:
	begin(Rack.world(Vector2(453,526),-42))
	box(v(0,-10),418,23,87,0xbb6645)
	box(v(0,8),421,16,88,TOAST)
	box(v(0,15),425,16,90,0xffce86)
	box(v(0,27),421,8,89,0xffebb9)
	for side in [-1,1]:
		box(v(side*376,-38),28,14,54,HAZEL)
		box(v(side*376,-44,33),31,6.2,30,TOAST)
		_rivet(v(side*389,-5,89),10)
	for i in 32:box(v((i-15.5)*23,-11,89),5.1,1.4,1.3,0xffca87)
	end()

func _rack_item(q,i:int) -> void:
	var at_point:=Rack.source(q,i)
	begin(Rack.world(at_point+Vector2(0,68),0))
	disk(v(0,-2),92,11,67,AQUA)
	disk(v(0,5),85,7.8,62,POOL)
	disk(v(0,9),79,5,56,0xd2f5de)
	joint("shadow",v(0,15),i)
	shade(v(0,15),78,51,.37)
	fixed()
	end()
	var id:String=q.request.items[i]
	if q.request.tinted:
		begin(Rack.world(at_point+Vector2(0,102),103),Rack.CAMERA)
		stamp(v(0,0),Orders.hue(id),1.01)
		end()
	begin(Rack.world(at_point,10))
	joint("cargo",Vector3.ZERO,i)
	pin("item"+str(i))
	toy(id,1.0,i)
	fixed()
	end()

func _wagon(q) -> void:
	begin(Rack.world(Vector2(988,519),-25))
	box(v(0,-8),120,14,62,SEA)
	box(v(0,7),123,17,63,AQUA)
	box(v(0,19),129,8,68,POOL)
	box(v(0,25),123,7,60,0xe4f3c8)
	for s in [-1,1]:
		var p:=v(s*80,-17,56)
		coin(p,26,10,NAVY)
		coin(p+v(0,0,10),19.6,4,FROST)
		coin(p+v(0,0,15),14,4,GOLD)
		for i in 5:bead(p+roll(TAU*i/5).y*9+v(0,0,19),2.6,TOAST)
		_rivet(p+v(0,0,21),6,ACAI)
		rod(v(s*104,1,65),v(s*115,17,65),2.8,MILK,true)
	heart(v(0,0,67),18,0xffdcad)
	heart(v(0,0,73),13,CHERRY)
	end()
	for slot in q.request.need.size():
		begin(Rack.world(Rack.tray(q,slot),-25))
		var floor_height:float=45 if q.request.need.size()==1 else 35
		joint("arrived",v(0,-floor_height),slot)
		shade(v(0,-floor_height),63 if q.request.need.size()==1 else 52,46,.36)
		fixed()
		end()

func _customer(q) -> void:
	begin(Rack.world(Rack.PAL+Vector2(0,92),-42))
	disk(v(0,-18),86,26,69,0xff9566)
	disk(v(0,0),89,10,69,0xffcb80)
	disk(v(0,7),76,6,61,OAT)
	shade(v(0,14),71,44,.32)
	for s in [-1,1]:flower(v(s*44,-21,56),10,FROST,Basis.IDENTITY)
	end()
	begin(Rack.world(Rack.PAL,-17),yaw(-.14),1.72)
	joint("friend")
	pin("pal")
	character(q.request.pal,q.request.pal)
	fixed()
	end()

func _cloud(q) -> void:
	var color:=0xe66a8a if q.request.pal=="bunny" else SEA
	begin(Rack.world(Rack.BUBBLE.get_center(),-181),Rack.CAMERA)
	for i in 2:
		var c:=color if i==0 else FROST
		var r:=50.0 if i==0 else 45.0
		box(v(0,-3 if i==0 else 0,i*12),112,r,10,c)
		for s in [-1,1]:coin(v(108*s,-3 if i==0 else 0,i*12),r,10,c)
	egg(v(94,-49),12,9,7,FROST)
	bead(v(102,-64),5.5,FROST)
	coin(v(-117,0,25),29,6,color)
	# 五根音柱只表示在听，静音、主动求助或等待片刻后换成同模具的实物小样。
	for i in 5:
		var p:=v(-30+i*28,0,28)
		joint("bar",p,i)
		var height:float=[10,19,25,16,10][i]
		rod(p-v(0,height),p+v(0,height),6.2,[POOL,AQUA,color,GOLD,MELON][i],true)
		fixed()
	end()
	for i in q.request.need.size():
		var p:=Rack.ticket(q,i)
		var key:String=q.request.items[q.request.answers[0][i]]
		var neutral:=false
		for answer in q.request.answers:
			if q.request.items[answer[i]]!=key:neutral=true
		begin(Rack.world(p,-102))
		joint("sample",v(0,0),i)
		pin("sample"+str(i))
		toy(key,.49 if q.request.tinted else .55,-1,neutral)
		if q.request.tinted:
			begin(v(28,-17,45),Rack.CAMERA)
			stamp(v(0,0),Orders.hue(key),.72)
			end()
		fixed()
		end()

func _selector(q) -> void:
	# 双层木架，顶层选模具，底层压印颜色。右手的两个小托盘直接摆一件或两件成品。
	var info:=Orders.parts(q.recipe_id())
	begin(Rack.world(Vector2(442,371),-137),Rack.CAMERA)
	box(v(0,0),399,195,22,SEA)
	box(v(0,0,16),392,186,16,0xe2f5d9)
	for row in 2:
		for i in 4:
			var p:=v((i-1.5)*198,69-172*row,32)
			coin(p,72,6,FROST)
			coin(p+v(0,0,6),65,6,0xffedcc if row==0 else 0xcce9dc)
	end()
	for i in 4:
		begin(Rack.world(Rack.parts(0,i),12))
		joint("option",v(0,0),i)
		toy(Orders.named(i,info[1]),.80)
		fixed()
		end()
		begin(Rack.world(Rack.parts(1,i),12),Rack.CAMERA)
		joint("swatch",v(0,0),i)
		stamp(v(0,0),Lines.COLORS[i],2.14)
		fixed()
		end()
	for i in 2:
		begin(Rack.world(Rack.parts(2,i),-50),Rack.CAMERA)
		box(v(0,0),78,55,12,SEA)
		box(v(0,0,11),72,50,11,FROST)
		end()
		for k in i+1:
			var p:=Rack.parts(2,i)+Vector2(64*k-i*32,0)
			begin(Rack.world(p,21))
			joint("amount",v(0,0),i)
			toy(q.request.need[0],.52 if i==0 else .405)
			fixed()
			end()

func build(q) -> void:
	wipe()
	model={"chapter":"crane","liquid":"","light":false}
	_customer(q)
	_cloud(q)
	if q.data.page==Orders.MAKE:
		_selector(q)
	else:
		_track()
		_counter()
		_wagon(q)
		for i in q.request.items.size():_rack_item(q,i)
		_claw()
	for kind in rows:count+=rows[kind].size()
