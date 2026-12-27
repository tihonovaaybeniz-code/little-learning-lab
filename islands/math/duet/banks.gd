extends "res://islets/workshop.gd"
## 软陶小岛同一套主题色和岛上玩具，只取两件作为岸边路标。甲板、船、闸杆和桥墩在这里单独搭建。
const Rules=preload("res://math/duet/plans.gd")
const Layout=preload("res://math/duet/layout.gd")
const Mech=preload("res://math/duet/mechanism.gd")
const TEAL_DEEP:=0x207062
const WARM:=0xf8b967
const SHORE:=0x7eaf53
const RAIL:=0x5e4350
const TIDE:=0xbceff4
var bars:=[]
var ornaments:=[]
var skiff:=-1
var wind:=[]
var island:=0
var raised:=[]
var sail_height:=0.0

func make(run) -> void:
	reset()
	bars=[]
	ornaments=[]
	raised=[]
	wind=[]
	skiff=-1
	island=run.card.world
	var theme:Array=ATLAS.math[Rules.Lines.ISLANDS[island][0]]
	soil=TURF[theme[0]][0]
	peel=TURF[theme[0]][1]
	binding=TURF[theme[0]][2]
	accent=theme[1]
	second=theme[2]
	snow=theme[0]=="ice"
	night=theme[0]=="dusk"
	shore=theme[0] in ["ocean","sand"]
	for side in 2:
		_bank(side)
		var x:=92.0 if side==0 else 1162.0
		var first:=groups.size()
		_dais(Vector2(x,316),theme[side+3],.72 if side==0 else .67,side==0)
		ornaments.append([first,groups.size()])
		_guard(side)
		if run.card.kind=="raise":_jack(run,side)
	if Mech.sail(run):
		sail_height=Mech.mast(run)
		_sailboat()
	if not run.free_build() and island==Rules.SCALES:_balance(run.card)
	_ripples()

func _bank(side:int) -> void:
	var sign_x:=-Mech.direction(side)
	var center:=v(sign_x*449,0)
	var hue:int=Layout.SIDE[side]
	var turf:=mix_color(0xb1d66b,soil,.25) if not snow else 0xe5f7ec
	var edge:=mix_color(SHORE,peel,.32) if not snow else 0x81c1cf
	# 岸台有自己的厚度和立柱，底层仅借用主控的山谷与河道。
	shade(center+v(4,Mech.WATER,12),202,223,.31,0x285c5c)
	box(center+v(0,-65,-10),167,42,180,0xb57144)
	box(center+v(0,-40,-12),173,23,189,0xffd185)
	box(center+v(0,-23,-12),175,11.3,192,edge)
	box(center+v(0,-14,-12),176,10,192,turf)
	for i in 5:
		var x:=sign_x*(310+i*68)
		rod(v(x,-97,148),v(x,-31,148),15.45,0xb26f43)
		disk(v(x,-67,148),16.62,6.12,16.62,0xffc36b)
		disk(v(x,-36,148),16.87,6.42,16.87,0xf6d683)
	for z in [-56,56]:
		var foot:=v(sign_x*291,-63,z)
		disk(foot,18,45,18,0xbd7442)
		disk(foot+v(0,-32),19,4,19,0xffd48a)
		disk(foot+v(0,20),20,5,20,0x87574b)
		shade(foot+v(0,-46),43,36,.32,0x327784)
	var road:=v(sign_x*417,0)
	box(road+v(0,-12),145.1,9.25,71.4,0xa0633d)
	box(road+v(0,-7.77),145.4,6,70.7,0xffdd9d)
	box(road+v(0,-3),145.48,3,65.8,0xeab173)
	for j in 5:
		var x:=sign_x*(300+j*58)
		box(v(x,.07),12.31,.13,1.91,MILK)
		for z in [-55,55]:
			box(v(x,.07,z),26.82,1.24,2.81,hue)
			disk(v(x+16,1,z),2.56,1.36,2.56,LEMON)
	# 外侧两簇草高度错开，避开车道、转轮与按钮，前景水草靠近立柱。
	for foot in [v(321*sign_x,-2,-99),v(588*sign_x,-2,88),v(342*sign_x,-2,84)]:
		shade(foot,34.4,21.6,.16)
		tuft(foot,.73,TEAL_DEEP,1.1+side)
		for i in 2:
			var p:Vector3=foot+v((15*i-8)*sign_x,16-i*6,1+i*12)
			rod(foot,p,1.4,TEAL_DEEP)
			flower(p,7.4,MILK if i==0 else second)
	# 过桥门柱立在后缘，近侧路面留出车轮的完整轮廓。
	begin(v(337*sign_x,0,-135))
	disk(Vector3.ZERO,17,6,17,0xa5613c)
	rod(v(0,3),v(0,72),4.05,NUT_COLOR,true)
	bead(v(0,73),7.5,LEMON)
	moving(Motion.ROCK,v(0,54))
	wind.append(motion)
	var sx:=-sign_x
	box(v(18*sx,53),18,13.2,2.67,hue,roll(-sign_x*.08))
	star(v(17*sx,53,4.2),7.27,WHITE_FLAG,Basis.IDENTITY)
	fixed()
	end()

const NUT_COLOR:=0x874934
const WHITE_FLAG:=0xfffbee

func _guard(side:int) -> void:
	var pole:=v(-308*Mech.direction(side),0,-57)
	var hue:int=Layout.SIDE[side]
	disk(pole+v(0,6),12.2,6.11,11.68,RAIL)
	rod(pole+v(0,6),pole+v(0,34),7.26,hue,true)
	var peg:=pole+v(0,33)
	bead(peg,10.16,LEMON)
	moving(Motion.TWIRL,peg)
	bars.append(motion)
	rod(peg,peg+v(0,0,104),4.12,MILK,true)
	for i in 4:box(peg+v(0,0,17+i*24),4.5,4.47,5.4,hue)
	bead(peg+v(0,0,104),5.9,hue)
	fixed()

func _jack(run,side:int) -> void:
	var pos:=v(-53*Mech.direction(side),0,-49)
	var hue:int=Layout.SIDE[side]
	var base_levels:int=run.card.base(side)
	var y:=Mech.WATER
	disk(pos+v(0,y),18,7,20,TEAL_DEEP)
	disk(pos+v(0,y+20),14,18,17,NUT_COLOR)
	for i in base_levels:
		box(pos+v(0,y+40+(i+.5)*Mech.LEVEL),20,Mech.LEVEL*.49,23,0xe18938)
		box(pos+v(0,y+43+(i+.5)*Mech.LEVEL),21.25,2,23.2,LEMON)
	# 卷扬器升降时套筒上端跟随桥身，套筒底部仍藏在岸桩内。
	disk(pos+v(0,y+40+base_levels*Mech.LEVEL),13.5,4,15,hue)
	moving(Motion.TOY,pos+v(0,y+37))
	raised.append(motion)
	disk(pos+v(0,-42),9,19.8,11.42,0xe9d8bb)
	box(pos+v(0,-25),16.45,4.21,15.4,hue)
	fixed()
	if run.card.extra>0:
		var top:=v(-85*Mech.direction(side),Mech.LEVEL*1.5,-83)
		rod(top-v(0,87),top,2.8,0xa76035)
		bead(top,6.52,GOLD)
		if side==0:rod(top,top+v(170,0),2.7,LEMON)

func _sailboat() -> void:
	moving(Motion.SAIL)
	skiff=motion
	shade(v(0,-2,2),46,61,.26,0x23617a)
	egg(v(0,3),31.43,14.63,45.3,0xbc583e)
	egg(v(0,10),31.54,10.82,45.16,CREAM)
	disk(v(0,14),28,4,40,0xf3a456)
	disk(v(0,17),23.4,3.11,34.7,0xffddab)
	var height:=sail_height-25
	rod(v(0,16,-2),v(0,sail_height-4,-2),2.56,NUT_COLOR,true)
	bead(v(0,sail_height-3,-2),3.0,LEMON)
	for s in [-1,1]:
		for j in 6:
			var w:float=11.65*(1.0-j/7.0)
			var c:=MILK if j%3!=0 else (CORAL if s<0 else SKY)
			box(v((w+3)*s,23+height*(j+.5)/6,1.5),w,height/11.6,2.32,c)
		rod(v(s*27,12,-10),v(s*27,17,15),2.92,TEAL_DEEP)
		rod(v(s*28,3,-16),v(s*32,2,-37),1.9,TIDE,true)
	fixed()

var pointer_id:=0
var scale_pans:=[]
var weights:=[]
func _balance(card) -> void:
	var p:=at(640,237,34)
	# 托盘始终水平。横杆绕轴转动，盘绳跟着两个端点平移。
	rod(p-v(0,63),p,6.22,NUT_COLOR)
	disk(p-v(0,62),25,4,13,TEAL_DEEP)
	moving(Motion.TWIRL,p)
	pointer_id=motion
	rod(p+v(-108,0),p+v(108,0),5.48,TEAL_DEEP,true)
	bead(p,11.42,GOLD)
	fixed()
	scale_pans=[]
	weights=[]
	for s in [-1,1]:
		var anchor:=p+v(s*108,0)
		var side:=0 if s<0 else 1
		moving(Motion.TOY,anchor)
		scale_pans.append(motion)
		for dx in [-43,43]:rod(anchor,anchor+v(dx,-44),1.86,NUT_COLOR)
		disk(anchor+v(0,-46),50,5.3,19.43,WARM)
		bead(anchor,6.7,LEMON)
		fixed()
		for j in range(5):
			var center:=anchor+v((j%3-1)*21,-32+(j/3)*16)
			var color:int=0xb8572e if j<card.base(side) else 0x48718a
			moving(Motion.PIN,center)
			weights.append([motion,side,j])
			begin(center,FACE)
			box(Vector3.ZERO,8.63,6.2,4,color)
			hoop(v(0,6),3.64,3.19,color,Basis.IDENTITY)
			bead(v(0,0,4),1.89,LEMON)
			end()
			fixed()

func _ripples() -> void:
	for side in 2:
		var sign_x:=-Mech.direction(side)
		for j in 3:
			var p:=v(sign_x*(210+j*12),Mech.WATER,111-j*16)
			disk(p,18-j*3,1.21,2,TIDE)
		var leaf:=v(219*sign_x,Mech.WATER,149)
		disk(leaf,26.1,2.64,18.78,0x38ae8a)
		flower(leaf+v(0,9),10.3,WHITE_FLAG)

func _transform_group(i:int,xf:Transform3D) -> void:
	if _transforms[i]!=xf:_set_motion(i,xf)

func _hinged(i:int,axis:Vector3,angle:float) -> void:
	var p:Vector3=groups[i].pivot
	var rot:=Basis(axis,angle)
	_transform_group(i,Transform3D(rot,p-rot*p))

func set_pose(run,data:Dictionary,beat:float,lifts:Array,tilt_scale:float) -> void:
	if _base==null:return
	for side in 2:
		_hinged(bars[side],Vector3.RIGHT,-data.gate*1.46)
		_hinged(wind[side],Vector3.BACK,.12*beat*(1-2*side))
		if not raised.is_empty():
			var id:int=raised[side]
			var low:Vector3=groups[id].pivot
			var h:float=1.0+maxf(0,lifts[side])*.806/54.0
			var basis:=Basis.from_scale(v(1,h,1))
			_transform_group(id,Transform3D(basis,low-basis*low))
	if skiff>=0:
		var point:=Mech.boat_position(data.water)
		point.y+=beat*1.41
		_transform_group(skiff,Transform3D(yaw(-.12-.51*sin(PI*Mech.unit((data.water-.67)/.33)))*roll(beat*.047),point))
	if island==6:
		var offset:=v(700*data.progress,65*sin(data.progress*PI),0)
		for i in range(ornaments[0][0],ornaments[0][1]):_transform_group(i,Transform3D(Basis.IDENTITY,offset))
	if island==Rules.SCALES and not run.free_build():
		_hinged(pointer_id,Vector3.BACK,tilt_scale)
		for side in 2:
			var arm:=v(-108*Mech.direction(side),0)
			var delta:=roll(tilt_scale)*arm-arm
			_transform_group(scale_pans[side],Transform3D(Basis.IDENTITY,delta))
			for piece in weights:
				if piece[1]!=side:continue
				var present:bool=piece[2]<run.card.meter(side,run.pick[side])
				_transform_group(piece[0],Transform3D(Basis.IDENTITY,delta if present else Vector3.DOWN*800))
