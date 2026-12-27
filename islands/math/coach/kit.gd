extends "res://math/duet/tokens.gd"
## 沿用小镇的十二种软陶网格和合批材质。正面工件的 z 轴朝向镜头，
## 从轮轴到夹爪都直接使用二维触点所在的投影线，不用位图冒充可转动的零件。
const B=preload("res://math/coach/bench.gd")
const L=preload("res://math/coach/layout.gd")
const RUBBER:=0x344153
const RUST:=0xad5340
const PEACOCK:=0x176378
const PINE:=0x166e63
const AQUA:=0x5ccecb
const CHERRY:=0xf15757
const BISCUIT:=0xffdda1
const STEEL:=0x7194aa
const PEARL:=0xfff8e8
const HUES:=[0xe94654,0x197cbf,0xffbf22]
const DARK_INK:=Color("#4a3541")
const FROST:=Color("#fffcec")
var labels:=[]
var drives:=[]
var action:=""
var tint:=0

func start(b:B) -> void:
	reset()
	labels=[]
	drives=[]
	action=""
	tint=[CHERRY,0x168e9d,0xab6bbd][(b.example+int(b.second))%3]

func face_plane() -> void:
	begin(Vector3.ZERO,FACE)

static func p(at_point:Vector2,z:float=0) -> Vector3:
	return Vector3(at_point.x-FOCUS.x,FOCUS.y-at_point.y,z)

static func q(x:float,y:float,z:float=0) -> Vector3:
	return Vector3(x-FOCUS.x,FOCUS.y-y,z)

func mark(value,at_point:Vector3,size:int=32,color:Color=DARK_INK,max_size:float=64) -> void:
	labels.append([str(value),pose*at_point,size,color,max_size,motion])

func chip(at_point:Vector3,w:float,h:float,depth:float,color:int) -> void:
	# 方砖沿本地 y 轴倒角，翻到正面后四角圆润，下面保留可见的压边。
	box(at_point-v(0,3,3),w,depth,h,mix_color(color,NUT,.31),tilt(PI*.5))
	box(at_point,w,depth,h,color,tilt(PI*.5))

func cap(at_point:Vector3,r:float,color:int,deep:float=5) -> void:
	plate_coin(at_point+v(0,-3,-3),r,deep,mix_color(color,NUT,.35))
	plate_coin(at_point,r,deep,color)

func rivet(at_point:Vector3,r:float=7) -> void:
	plate_coin(at_point,r,r*.45,PEACOCK)
	plate_coin(at_point+v(0,0,r*.4),r*.74,r*.37,SKY)
	rod(at_point+v(-r*.33,-r*.33,r*.83),at_point+v(r*.33,r*.33,r*.83),r*.14,PEACOCK)

func recess(at_point:Vector3,r:float) -> void:
	plate_coin(at_point,r,4,PEARL)
	plate_coin(at_point+v(0,0,4),r*.85,3,RUBBER)
	plate_coin(at_point+v(0,0,7),r*.71,2,STEEL)
	for i in 8:
		var dir:=roll(TAU*i/8)
		egg(at_point+dir.y*r*.78+v(0,0,8),r*.065,r*.042,1.1,PEARL,dir)

func face(at_point:Vector3,r:float,smile:bool=true) -> void:
	for s in [-1,1]:
		var dot:=at_point+v(r*.34*s,r*.12)
		egg(dot,r*.097,r*.139,r*.084,DARK)
		bead(dot+v(-r*.03,r*.04,r*.079),r*.035,WHITE)
		egg(at_point+v(r*.55*s,-r*.11,-r*.069),r*.15,r*.077,r*.048,PINK)
	if smile:
		for s in [-1,1]:rod(at_point+v(s*r*.145,-r*.108),at_point-v(0,r*.204),r*.043,DARK,true)
	else:egg(at_point-v(0,r*.146),r*.094,r*.086,r*.043,DARK)

func wheel(at_point:Vector3,r:float,style:int) -> void:
	begin(at_point,Basis.IDENTITY,r/58)
	plate_coin(Vector3.ZERO,58,13,RUBBER)
	hoop(v(0,0,11),54,54,0x49526b,Basis.IDENTITY)
	for i in 10:
		var turn:=roll(TAU*i/10)
		box(turn.y*54+v(0,0,10),4,2.1,3.3,0x273951,turn)
	plate_coin(v(0,0,14),43,5,BISCUIT)
	plate_coin(v(0,0,19),35,3,0xc8434e if style==0 else PEACOCK)
	badge(style,v(0,0,24),26)
	bead(v(0,0,31),6.3,MILK)
	end()

func flower(index:int,at_point:Vector3,r:float) -> void:
	if index!=1:
		badge(0 if index==0 else 3,at_point,r)
		return
	for s in [-1,1]:
		egg(at_point+v(s*r*.47,r*.25),r*.37,r*.57,r*.18,LILAC,roll(-s*.5))
		egg(at_point+v(s*r*.4,-r*.35),r*.31,r*.38,r*.17,OCEAN,roll(s*.53))
	egg(at_point+v(0,0,r*.19),r*.13,r*.54,r*.13,PLUM)

func triangle(at_point:Vector3,r:float,color:int,direction:int) -> void:
	# 三根同宽包边配合圆角三棱芯。角度按孩子看到的顺时针计。
	begin(at_point,roll(-PI*.5*direction),r)
	cone(v(0,.212),.792,.667,.18,color)
	var last:=Vector3.UP*.91
	for i in range(1,4):
		var next:=roll(TAU*i/3).y*.91
		rod(last,next,.082,color,true)
		last=next
	end()

func dots(at_point:Vector3,num:int,space:float,color:int,rows:int=5) -> void:
	for i in num:
		var count:=mini(rows,num-i/rows*rows)
		var x:float=(i%rows-(count-1)*.5)*space
		var y:float=((ceili(float(num)/rows)-1)*.5-i/rows)*space
		plate_coin(at_point+v(x,y),space*.36,2.7,color)

func target_count(num:int) -> void:
	var width:=maxf(1,mini(num,5))*33
	var center:=q(640,178)
	chip(center,width*.5+72,48,9,PEARL)
	cap(center-v(width*.5+21,0,-11),32,PEACOCK)
	mark(num,center-v(width*.5+21,0,-18),37,FROST)
	if num>0:dots(center+v(40,0,13),num,31,tint)

func supply(world:int,n:int,where:Vector3,space:float,r:float,rows:int=5) -> void:
	for i in n:
		var count:=mini(rows,n-i/rows*rows)
		var offset:=v((i%rows-(count-1)*.5)*space,((ceili(float(n)/rows)-1)*.5-i/rows)*space)
		token(world,0,where+offset,r)

func stack_tool(b:B,index:int,here:Vector3) -> void:
	var n:int=b.tools[index]
	match b.world:
		B.CART,B.CAMP:wheel(here,48,n)
		B.HARES,B.ACORN,B.SHARE:token(b.world,0,here,41)
		B.LOCK:
			rod(here+v(0,-34),here,10,GOLD,true)
			rod(here+v(0,-30),here+v(16,-30),6,HONEY,true)
			jewel(n,here+v(0,10,6),31,true)
		B.PATTERN:
			plate_coin(here,46,10,PLANK)
			plate_coin(here+v(0,0,10),40,5,PEARL)
			flower(n,here+v(0,0,19),32)
		B.CRANE:
			for i in n:
				var at_point:=here+v((i-(n-1)*.5)*39,0)
				chip(at_point,18,24,10,[AQUA,GOLD,CHERRY][index])
				rivet(at_point+v(0,0,11),8)
		B.OVEN:
			chip(here,24*n+6,31,12,BISCUIT)
			supply(B.OVEN,n,here+v(0,0,17),48,20)
		B.COIN:coin(here,n,36+index*5)
		B.WHALE:
			var tip:=here+v(-17,-8)
			rod(tip,here+v(39,26),7,PLANK,true)
			egg(tip,25+n*6,17+n*5,18,PEACOCK)
			egg(tip+v(0,3,8),22+n*5,14+n*5,14,SKY)
			for i in n:token(B.WHALE,0,tip+v((i-(n-1)*.5)*24,2,24),12)
		B.WEIGH:weight(here,n,34+index*7)

func coin(at_point:Vector3,n:int,r:float) -> void:
	cap(at_point,r,HONEY)
	plate_coin(at_point+v(0,0,6),r*.87,4,LEMON)
	hoop(at_point+v(0,0,11),r*.81,r*.81,GOLD,Basis.IDENTITY)
	mark(n,at_point+v(0,0,15),roundi(r*1.06),DARK_INK,r)

func weight(at_point:Vector3,n:int,r:float) -> void:
	hoop(at_point+v(0,r*.59),r*.45,r*.44,RUBBER,Basis.IDENTITY)
	chip(at_point-v(0,r*.22),r,r*.76,9,STEEL if n==1 else PEACOCK)
	mark(n,at_point-v(0,r*.22,-11),roundi(r*1.11),FROST,r)

func joint(key:int,pivot:Vector3,kind:String="tap",shift:float=0) -> void:
	moving(Motion.PIN,pivot)
	drives.append([motion,key,kind,shift])

func pose_parts(grip:int,drag:Vector2,landed:int,settle:float,show:float,trip:Vector2,other:int) -> void:
	if _base==null:return
	var pulse:=sin(PI*show)
	var pop:=sin(PI*settle)
	for d in drives:
		var id:int=d[0]
		var key:int=d[1]
		var delay:float=d[3]
		var jump:=0.0
		var angle:=0.0
		var delta:=Vector2.ZERO
		var z:=0.0
		var more:=1.0
		if key==landed:
			jump=pop*9
			more+=pop*.045
			delta=trip*(1.0-settle)
			if d[2]=="turn":angle=(1-settle)*PI*.5
			if d[2]=="minute":angle=(1-settle)*PI
			if d[2]=="hour":angle=(1-settle)*PI/12
		if key==other:delta=-trip*(1.0-settle)
		if pulse>.001:
			match d[2]:
				"wheel":angle=-34*pulse/(29.0 if action=="train" else 60.0)
				"bell":angle=sin(show*TAU*2-delay)*pulse*.21
				"rock":angle=sin(show*TAU*2-delay)*pulse*.10
				"spin":angle=-TAU*show
				"up":jump=pulse*46
				"door","turn":jump=pulse*23
				"jet":jump=pulse*(39+delay)
				"shine":more+=pulse*.14
				"press":jump=-pulse*12
				"lock":angle=sin(show*PI)*.32
				"drum":jump=sin(show*TAU*3+delay)*pulse*13
				_:jump+=pulse*4
		if key==grip:
			delta=drag
			more=1.06
			z=170
		var pivot:Vector3=groups[id].pivot
		var spin:=Basis(VIEW,angle).scaled(Vector3.ONE*more)
		var offset:=FACE*v(delta.x,jump-delta.y,z)
		group_pose(id,Transform3D(spin,pivot+offset-spin*pivot))

func print_numbers(view) -> void:
	if _base==null:return
	for data in labels:
		var loc:=screen(_base.transform*_transforms[data[5]]*data[1])
		if L.PORT.has_point(loc):view.label(data[0],loc,data[2],data[3],data[4])
