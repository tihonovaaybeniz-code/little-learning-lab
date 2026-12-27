extends "res://english/outing/objects.gd"
## 沿用英语小镇的角色和熟悉的单词模具。工具、货架、样品和成品都使用同一套陶瓷材质。
const Layout=preload("res://english/duet/layout.gd")
const Scene=Layout.Scene
const Lines=Layout.Market.Lines
const SEA:=0x167f7a
const PINE:=0x125b5c
const CLOVER:=0x32b998
const ROUGE:=0xd34455
const JAM:=0xb83d50
const MARMALADE:=0xf48038
const FRUIT:=0xffb44a
const BRASS:=0xda8434
const WALNUT:=0x864332
const BUTTER:=0xffdf81
const DUCK:=0xffc42c
const LINEN:=0xffefcd
const FROST:=0xfffdf0
const COAL:=0x40323e
const NIGHT:=0x364973
const SKY_BLUE:=0x3d7ddd
const CELADON:=0x9de9d5
const ICE:=0xafdef8
const MELON:=0xff98a1
const RED_BLUE:=[0xe14846,0x3176d9]
const METAL:=0x638798
const ZINC:=0xb6d4d9
const SIDE_COLOR:=[ROUGE,SEA]
const SIDE_DARK:=[JAM,PINE]
const SIDE_LIGHT:=[0xffcebc,0xb0ebd7]
const FLAVORS:=[0xffb529,0xc4d862,0xff8418]
const QUANTITIES:=["one","two","three","four","five"]
const PIN_IDS:=["heart","star"]
const ROUTES:=["beach","garden"]
const SEASONS:=["sun","moon"]
var joints:={}
var anchors:={}
var side_of:={}
var context:=-1
var world:=0
var item:={}
var detail:=-1
var inward:=1
var stage_mode:=0
var artwork:=false

func clear_stage(m) -> void:
	reset()
	labels.clear()
	joints.clear()
	anchors.clear()
	side_of.clear()
	context=-1
	# 原有单词模具需要一个本地服装和食物状态，不引用课程记录或场景节点。
	model={"chapter":"shop","liquid":"","light":false}
	accent=ROUGE
	second=CLOVER
	world=m.world
	detail=m.detail()
	stage_mode=m.state()
	artwork=stage_mode in [Scene.DONE,Scene.ALBUM]
	inward=1 if Layout.seat(m,1)==0 else -1
	item=m.products[m.material()] if m.material()>=0 else m.products[m.shelf[0]]

func joint(tag:String,pivot:=Vector3.ZERO,weight:float=0.0) -> void:
	clip(tag,pivot,weight)
	joints[motion]=pose.basis
	if context>=0:side_of[motion]=context

func pin(id:String,p:=Vector3.ZERO) -> void:
	anchors[id]=[motion,pose*p]

func projected(id:String) -> Vector2:
	var bind:Array=anchors[id]
	return Layout.project(_transforms[bind[0]]*bind[1])

func stripe(a:Vector3,b:Vector3,r:float,color:int,n:int) -> void:
	for i in n:
		var u:=(i+.5)/n
		var half:=.31/n
		rod(a.lerp(b,u-half),a.lerp(b,u+half),r,color,true)

func fastener(p:Vector3,r:float) -> void:
	coin(p,r,r*.27,BRASS)
	coin(p+v(0,0,r*.2),r*.89,r*.26,GOLD)
	rod(p+v(-.41*r,-.25*r,.47*r),p+v(.41*r,.25*r,.47*r),.115*r,BRASS,true)
	bead(p+v(-.37*r,.42*r,.41*r),.18*r,FROST)

func little_bow(p:Vector3,r:float,tint:int) -> void:
	begin(p,Basis.IDENTITY,r)
	for sign_x in [-1,1]:
		egg(v(.6*sign_x,.06),.59,.53,.34,tint,roll(.35*sign_x))
		egg(v(.53*sign_x,.06,.27),.34,.15,.085,mix_color(tint,FROST,.37),roll(.27*sign_x))
		box(v(.38*sign_x,-.52,-.17),.2,.55,.15,tint,roll(.45*sign_x))
	bead(v(0,0,.18),.38,mix_color(tint,GOLD,.18))
	end()

func little_hand() -> void:
	begin(Vector3.ZERO,roll(-.19))
	box(v(0,-32),16,7,11,SEA)
	egg(v(0,-9),24,23,11,BISCUIT)
	egg(v(0,-7,3),23.5,23,10,BUTTER)
	for i in 4:
		var size_y:float=[18,30,35,26][i]
		rod(v((i-1.5)*10.2,0),v((i-1.5)*12.7,size_y),5.7,BUTTER,true)
	rod(v(-17,-12,3),v(-31,4,6),7.5,BUTTER,true)
	heart(v(0,-9,14),10,ROUGE)
	end()
	for n in 2:rod(v(26+n*9,19-n*9),v(33+n*10,27-n*10),2.7,GOLD,true)

func thin_letter(code:String,p:Vector3,r:float,col:int) -> void:
	begin(p,Basis.IDENTITY,r)
	for stroke in STROKES[code]:
		var last:=Vector3.ZERO
		for i in range(0,stroke.size(),2):
			var mark:=v(stroke[i],stroke[i+1])
			if i>0:rod(last,mark,5.12,col)
			bead(mark,5.12,col)
			last=mark
	end()

func pinwork(code:String,p:Vector3,r:float) -> void:
	if code=="star":
		star(p,r,BRASS,Basis.IDENTITY)
		star(p+v(0,0,.1*r),.9*r,LEMON,Basis.IDENTITY,.83)
	elif code=="heart":
		heart(p,r,ROUGE)
		bead(p+v(-.3*r,.32*r,.32*r),r*.14,MELON)
	else:small(code,p,r/48.0)

func decoration(slot:int,p:Vector3,r:float) -> void:
	if slot>=0:pinwork(PIN_IDS[slot],p,r)
	else:
		coin(p,r*.75,r*.16,BRASS)
		coin(p+v(0,0,r*.1),r*.6,r*.13,LINEN)

func _headband() -> void:
	hoop(v(0,-21),28,15,ROUGE,Basis.IDENTITY)
	for s in [-1,1]:
		egg(v(s*20,14),13,37,11,LINEN,roll(-s*.18))
		egg(v(s*20,15,7),8,31,6,CANDY,roll(-s*.18))

func _clothing(kind:String,tint:int) -> void:
	var deeper:=mix_color(tint,COAL,.21)
	match kind:
		"hat":
			egg(v(0,-6),32,31,28,tint)
			disk(v(0,-19),38,8,32,deeper)
			for j in 7:
				var a:=(j-3)*.41
				egg(v(36*sin(a),-19,30*cos(a)),5,8.6,4,tint)
			bead(v(0,26),10,LINEN)
			star(v(0,1,27),11,LEMON,Basis.IDENTITY)
		"scarf":
			box(v(-4,-7),14,31,8,tint,roll(-.34))
			box(v(11,-5),14,30,9,deeper,roll(.24))
			for i in 4:rod(v(-22+i*6,-33,4),v(-26+i*6,-42,6),2.35,tint,true)
			egg(v(0,16),42,13,28,deeper)
			egg(v(0,23),41,11,27,tint,roll(.08))
			egg(v(0,29),31,5.6,19,LINEN)
			for j in 5:
				egg(v(-28+j*14,17,25-2*absf(j-2)),4,8,3,mix_color(tint,FROST,.35),roll(-.32))
		"coat":
			box(v(0,-6),28,32,19,tint)
			for s in [-1,1]:
				rod(v(23*s,14),v(42*s,-11),11,tint,true)
				egg(v(43*s,-15),12,6,12,LINEN,roll(.6*s))
				egg(v(11*s,24,13),15,7.6,8,LINEN,roll(.42*s))
				box(v(16*s,-17,19),7,6,1.8,deeper)
			rod(v(0,18,20),v(0,-34,20),1.8,deeper,true)
			for i in 3:bead(v(3,10-i*15,21),3.7,DUCK)

func _ball(tint:int) -> void:
	bead(Vector3.ZERO,36,tint)
	for i in 6:
		var b:=yaw(i*PI/3)
		egg(b.z*30,5.2,26,6.9,mix_color(tint,FROST,.68),b*roll(.39))
	bead(v(0,31),9,FROST)
	bead(v(-15,17,26),6,mix_color(tint,FROST,.72))

func _box_scene(pos:String,tint:int,active:bool=false) -> void:
	var cx:=-16.0 if pos=="next" else 0.0
	var cy:=-14.0 if pos=="on" else 0.0
	begin(v(cx,cy))
	box(v(0,-17),30,4,22,WALNUT)
	box(v(0,0,-18),30,20,4,TOAST)
	for s in [-1,1]:box(v(28*s,2),4,19,22,TOAST)
	box(v(0,-5,20),31,15,4,BISCUIT)
	box(v(0,10,21),32,3,5,HONEY)
	if pos=="on":box(v(0,20),32,3,23,HONEY)
	for s in [-1,1]:fastener(v(s*24,-5,24),3.6)
	heart(v(0,-6,24),7.3,ROUGE)
	var target:=v(0,7) if pos=="in" else (v(0,39) if pos=="on" else v(51,-5))
	begin(target)
	if active:joint("magic")
	_ball_small(tint)
	if active:fixed()
	end()
	end()

func _ball_small(tint:int) -> void:
	bead(Vector3.ZERO,15.7,tint)
	bead(v(-6,7,11),3.1,MILK)
	star(v(2,-2,15),5.4,LEMON,Basis.IDENTITY)

func _emotion(key:String) -> void:
	for s in [-1,1]:
		egg(v(s*17,25),9.5,19,10,LINEN,roll(-s*.2))
		egg(v(s*17,27,5),6.5,15,7,MELON,roll(-s*.2))
	egg(v(0,-4),33,27,23,FROST)
	for s in [-1,1]:
		if key=="sleepy":
			for sign_x in [-1,1]:egg(v(s*13+sign_x*3,1,22),4,1.4,1.4,COAL,roll(.3*sign_x))
		else:_eye(v(s*13,1,21),4.2)
		egg(v(s*21,-6,18),5,3,4,ICE if key=="cold" else MELON)
	bead(v(0,-4,23),3.5,ROUGE)
	match key:
		"sleepy":
			egg(v(0,-14,21),5,6,3,COAL)
			small("moon",v(28,24,13),.49)
		"hungry":
			egg(v(0,-12,21),7,6,3,COAL)
			egg(v(3,-13,24),6,4.5,2,MELON)
			small("bread",v(24,-24,26),.38)
		"cold":
			for i in 3:
				rod(v(-8+5*i,-12-2*(i%2),22),v(-3+5*i,-14+2*(i%2),22),1.4,NIGHT,true)
			small("snow",v(26,23,6),.43)
			for s in [-1,1]:egg(v(s*31,-19,7),7,12,9,ICE,roll(-.4*s))

func _shells(amount:int) -> void:
	for i in amount:
		var p:Vector3
		if amount<=3:p=v((i-(amount-1)*.5)*34,7*(i%2))
		elif amount==4:p=v((i%2-.5)*45,19-38*floori(i*.5))
		else:p=v((i-1)*33,17) if i<3 else v((i-3.5)*33,-17)
		var k:float=[.78,.43,.32,.39,.30][amount-1]
		begin(p,roll(-.18+.34*(i%2)),k)
		_shell_piece([CANDY,SKY,LEMON,MINT,APRICOT][i],false)
		end()

func _beach() -> void:
	egg(v(0,-21),46,13,27,SKY)
	egg(v(-6,-18),34,14,25,BUTTER)
	begin(v(2,9),roll(-.32),.74)
	parasol(CORAL,-1,false)
	end()
	small("shell",v(-24,-17,17),.33)

func _garden() -> void:
	egg(v(0,-31),46,13,24,LEAF)
	small("tree",v(-10,2),.87)
	small("pink_flower",v(20,-8,12),.57)

func small(key:String,p:=Vector3.ZERO,k:float=1.0,axes:=Basis.IDENTITY) -> void:
	begin(p,axes,k)
	match key:
		"hello":little_hand()
		"morning","sunny":sculpt("sun")
		"thanks":sculpt("heart")
		"rainy":sculpt("rain")
		"snowy":sculpt("snow")
		"ears":_headband()
		"sleepy","hungry","cold":_emotion(key)
		"one","two","three","four","five":_shells(QUANTITIES.find(key)+1)
		"in","on","next":_box_scene(key,ROUGE)
		"jump","clap","turn":_action_sign(key)
		"bow":little_bow(Vector3.ZERO,30,ROUGE)
		"beach":_beach()
		"garden":_garden()
		"milk","juice","water":sculpt("cup_"+key)
		"umbrella":parasol(ROUGE,-1,false)
		"scarf":_clothing(key,CLOVER)
		"bear":resident("bear",-1)
		_:sculpt(key)
	end()

func _action_sign(which:String) -> void:
	match which:
		"jump":
			for i in 3:hoop(v(0,-23+10*i),25,14,SEA,tilt(-1.21))
			disk(v(0,-31),34,6,26,ROUGE)
			rod(v(0,-6),v(0,37),5,GOLD,true)
			for s in [-1,1]:rod(v(17*s,20),v(0,37),5,GOLD,true)
		"clap":
			sculpt("hands")
			for i in [-1,0,1]:rod(v(i*9,27),v(i*12,36),2.5,HONEY,true)
		"turn":
			cone(v(0,-10),25,23,25,CORAL,roll(PI))
			disk(v(0,7),32,9,32,SEA)
			disk(v(0,15),27,4,27,LEMON)
			rod(v(0,16),v(0,32),5,BRASS,true)
			for s in [-1,1]:
				rod(v(22*s,32),v(34*s,18),2.8,SKY_BLUE,true)
				rod(v(34*s,18),v(40*s,16),2.8,SKY_BLUE,true)

func parasol(tint:int,style:int,animate:bool) -> void:
	rod(v(0,39),v(0,-32),3.4,WALNUT,true)
	hoop(v(-8,-32),10,11,SEA,Basis.IDENTITY)
	rod(v(-16,-32),v(-16,-28),3.1,SEA,true)
	bead(v(0,43),5.6,DUCK)
	if animate:joint("canopy_open",v(0,39))
	egg(v(0,19),44,21,35,tint)
	for i in 10:
		var b:=yaw(i*TAU/10)
		var loc:=v(0,15)+b.z*34
		egg(loc,14,11,12,mix_color(tint,FROST,.25 if i%2 else .02),b)
		rod(v(0,37),loc+b.z*10,1.17,LINEN)
		bead(loc+b.z*10-v(0,6),2.3,FROST)
		if i in [1,9] and style>=0:
			begin(loc+b.z*12,b,.72)
			decoration(style,Vector3.ZERO,11.0)
			end()
	if animate:fixed()
