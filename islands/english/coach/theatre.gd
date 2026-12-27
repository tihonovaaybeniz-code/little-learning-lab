extends "res://english/outing/objects.gd"
## 木偶台、胶片和演员共用一套软陶模具。每场只装一次，两个片格在记录动作时归位。
const Plan=preload("res://english/coach/plan.gd")
const Reel=preload("res://english/coach/reel.gd")
const VELVET:=0xa52e49
const ROAN:=0xd64854
const WALL:=0x256064
const POOL:=0x198985
const VANILLA:=0xffedc0
const BRONZE:=0xb06235
const NIGHT_BLUE:=0x353564
const DENIM:=0x3257a0
const PINE:=0x358677
const OCHRE:=0xe79039
const HUES_STAGE:=[ROAN,POOL,0xf2983d,0x7f66c3,0x43a6c8,0x31aaa3,0xd66d91,0x368dab,
	0x5da1ce,0x559f62,0xda8247,0x368b9c,0x9f64bf,0xf5944f,0xe25a47,0x64a967,0x378ec2,0x6755b6]
var plan:Plan
var island:=0
var live:=false
var examples:=[]
var number:=0
var theme:=0
var pivots:={}

func at_pixel(p:Vector2,depth:float=0,k:float=1,axes:=Basis.IDENTITY) -> void:
	begin(Plan.space(p,depth),axes,k)

func mold_at(key:String,p:Vector2,k:float,depth:float=0,axes:=Basis.IDENTITY) -> void:
	at_pixel(p,depth,k,axes)
	sculpt(key)
	end()

func attach(tag:String,i:int=-1,pivot:=Vector3.ZERO) -> void:
	clip(tag,pivot,i)
	if not pivots.has(tag):pivots[tag]={}
	pivots[tag][i]=motion

func stage_start(m:Reel,layout:Plan) -> void:
	reset()
	labels.clear()
	pivots.clear()
	plan=layout
	island=m.world
	live=m.staged()
	number=m.number
	examples=m.pair
	theme=HUES_STAGE[island]
	model={"chapter":"director","light":false,"liquid":""}
	accent=ROAN if not live else POOL
	second=SKY if not live else GOLD
	_floor()
	for role in 2:_player(role)
	_reels()
	_glove()

func _floor() -> void:
	at_pixel(Vector2(640,464),-81)
	box(v(0,-13),551,15,116,COCOA)
	box(v(0,-7),566,13,116,BRONZE)
	box(v(0,1),560,11,111,BISCUIT)
	box(v(0,11),548,4,106,VANILLA)
	box(v(0,15),278,3,99,mix_color(theme,VANILLA,.38))
	for side in [-1,1]:
		box(v(346*side,-9,114),100,4,3,TOAST)
		box(v(475*side,-9,114),17,4,3,GOLD)
	end()
	for x in [197,1083]:
		at_pixel(Vector2(x,451),24)
		disk(v(0,-9),126,12,91,BRONZE)
		disk(v(0,-4),126,12,90,theme)
		disk(v(0,5),122,5,88,MERINGUE)
		shade(v(0,13),99,65,.33)
		end()

func _player(role:int) -> void:
	var face:="bunny" if role==0 else "bear"
	# 头、耳、嘴和手臂都有各自的转轴。装扮衣物随演员一起移动。
	at_pixel(Plan.ACTORS[role],38,2.06,yaw(.18 if role==0 else -.18))
	attach("player",role,v(0,-42))
	character(face,face)
	begin(v(0,-10,20),Basis.IDENTITY,.78)
	for s in [-1,1]:egg(v(5*s,0,0),6.8,4.5,3,ROAN if role==0 else POOL,roll(.35*s))
	bead(v(0,0,3),3.8,LEMON)
	end()
	fixed()
	end()

func _hub(p:Vector3,r:float,tint:int) -> void:
	coin(p,r,3.8,BRONZE)
	coin(p+v(0,0,4),r*.98,3.6,tint)
	for i in 5:
		var arm:=roll(i*TAU/5).y*(r*.61)
		coin(p+arm+v(0,0,8),r*.217,2.3,WALL)
	coin(p+v(0,0,10),r*.23,3.4,IVORY)

func _reels() -> void:
	at_pixel(Plan.PROJECTOR,114,1,Plan.CAMERA)
	box(v(0,-22),286,57,14,COCOA)
	box(v(0,-16,5),286,56,15,BRONZE)
	box(v(0,-10,12),283,56,16,WALL)
	box(v(0,-8,21),280,48,9,POOL)
	for side in [-1,1]:
		box(v(122*side,-11,30),18,7,3,COCOA)
		box(v(122*side,-8,33),18,5,3,BRONZE)
	end()
	for i in 2:
		at_pixel(Plan.FRAMES[i],161,1,Plan.CAMERA)
		box(Vector3.ZERO,80,59,9,WALL)
		box(v(0,0,8),75,47,4,0x214b56)
		for edge in [-1,1]:
			for j in 7:box(v((j-3)*21,edge*52,11),4.8,3.2,3,0x94c8bb)
		box(v(0,0,12),28,5,3,0x5a8b83)
		box(v(0,0,12),5,28,3,0x5a8b83)
		end()
		at_pixel(Plan.FRAMES[i],212,1,Plan.CAMERA)
		attach("film",i)
		box(Vector3.ZERO,74,49,8,GOLD)
		box(v(0,1,7),71,46,7,VANILLA)
		box(v(0,1,13),66,41,3,GLAZE)
		_symbol(i)
		fixed()
		end()
	at_pixel(Plan.PROJECTOR,194,1,Plan.CAMERA)
	box(v(0,-12),63,40,23,VELVET)
	box(v(0,-8,14),62,38,15,ROAN)
	box(v(0,-52,0),73,8,21,BRONZE)
	for i in 2:
		var p:=v(-33+66*i,34,10)
		attach("reel",i,p)
		_hub(p,32,BISCUIT if i==0 else GOLD)
		fixed()
	coin(v(0,-12,32),29,6,COCOA)
	coin(v(0,-12,39),25,5,GOLD)
	coin(v(0,-12,44),20,3,WALL)
	cone(v(2,-12,50),13,12,13,GLAZE,roll(-PI*.5))
	end()
	_console(false)
	_console(true)

func _console(next:bool) -> void:
	at_pixel(Plan.AGAIN if next else Plan.LISTEN,146,1,Plan.CAMERA)
	if next:attach("next")
	var col:=theme if next else POOL
	box(v(0,-6),93,49,14,COCOA)
	box(Vector3.ZERO,95,49,13,mix_color(col,COCOA,.31))
	box(v(0,4,10),93,47,13,col)
	box(v(0,25,21),78,2,2,mix_color(col,IVORY,.38))
	if next:
		hoop(v(-2,17,30),20,19,GLAZE,Basis.IDENTITY)
		cone(v(-20,26,33),9,10,9,LEMON,roll(.86))
	else:
		box(v(-19,15,25),8,10,8,VANILLA)
		cone(v(-5,15,28),18,12,18,IVORY,roll(PI*.5))
		for r in [14,24]:
			for j in range(-2,2):
				var a:=j*.32
				rod(v(9+cos(a)*r,15+sin(a)*r,30),v(9+cos(a+.32)*r,15+sin(a+.32)*r,30),2.6,LEMON,true)
	if next:fixed()
	end()

func _symbol(side:int) -> void:
	var key:String=examples[side][0]
	begin(v(0,0,45),tilt(.10))
	match island:
		0:
			box(v(6,0),27,32,6,TOAST)
			box(v(6,0,6),22,28,3,WALL)
			box(v(-19 if side==0 else 6,0,11),21,28,3,ROAN)
			bead(v(-4 if side==0 else 21,0,15),4,GOLD)
			if side==0:heart(v(19,0,16),10,CANDY)
		4:
			begin(v(-13,-9),Basis.IDENTITY,.6)
			sculpt("ball")
			end()
			var d:=Vector3.RIGHT if side==0 else Vector3.UP
			rod(v(8,4),v(8,4)+d*20,4,POOL,true)
			cone(v(8,4)+d*23,9,10,9,POOL,roll(-PI*.5) if side==0 else Basis.IDENTITY)
		10:
			var n:=number+1+side
			for i in n:
				begin(v((i-(n-1)*.5)*minf(43,103.0/n),0),Basis.IDENTITY,minf(.71,1.41/n))
				sculpt(["pink_shell","blue_shell","yellow_shell"][i%3])
				end()
		12:
			box(v(0,1),37,4,10,TOAST)
			for i in [-1,1]:box(v(31*i,-13),3,16,7,BROWN)
			begin(v(0,18 if side==0 else -16),Basis.IDENTITY,.34)
			sculpt("ball")
			end()
		13:
			begin(Vector3.ZERO,Basis.IDENTITY,.82)
			sculpt("bread" if side==0 else "pillow")
			end()
		14:
			if side==0:
				begin(v(-10,0),Basis.IDENTITY,.82)
				sculpt("feet")
				end()
				rod(v(31,-20),v(31,11),4,POOL,true)
				cone(v(31,19),9,11,9,POOL)
			else:
				begin(Vector3.ZERO,Basis.IDENTITY,.94)
				sculpt("hands")
				end()
		15,16,17:
			begin(v(-27,0),Basis.IDENTITY,.70)
			letter_key(examples[side][5])
			end()
			begin(v(33,1),Basis.IDENTITY,.58)
			sculpt(key)
			end()
		_:
			begin(Vector3.ZERO,Basis.IDENTITY,.8)
			sculpt(key)
			end()
	end()

func _glove() -> void:
	# 食指尖即逻辑触点。手套只作手势示范，自己不接收触摸。
	at_pixel(Vector2.ZERO,525,1,Plan.CAMERA)
	attach("glove")
	rod(v(0,-8),v(9,-39),8,IVORY,true)
	for j in 3:
		var x:float=18+12*j
		rod(v(x,-28-4*j),v(x,-47),7,IVORY,true)
	egg(v(21,-46),28,20,13,IVORY)
	rod(v(6,-48),v(-9,-36),8,IVORY,true)
	box(v(23,-62),21,7,11,ROAN,roll(.09))
	heart(v(21,-48,13),9,ROAN)
	fixed()
	end()
