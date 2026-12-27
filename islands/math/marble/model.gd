extends "res://islets/pottery.gd"
## 复用小镇的软陶模具、材质与批绘制。底盘、立柱、道岔和小球均为立体零件。
const Kit=preload("res://math/marble/catalog.gd")
const Track=preload("res://math/marble/track.gd")
const Loft=preload("res://math/marble/loft.gd")
const Roll=preload("res://math/marble/roll.gd")
const BASE:=0x77c7b3
const BLUE:=0x3497d0
const RED:=0xfb5b70
const CARAMEL:=0xd38b59
const CLOTH:=0xb7dfcf
const TRIMS:=[0x149d9a,0xfa9760,0x9969df,0xe55386]
const SLANT:=Basis(Vector3.BACK,-.09066)*Basis(Vector3.RIGHT,.09029)
var rails:=Loft.new()
var balls:=[]
var shades:=[]
var fixed_gates:={}
var last_pose:=[]
var last_outputs:={}

# 小碗要容下六颗半径十七的球，杯口的内半径保留五十六以上。
func _mold(kind:Mold) -> Mesh:
	if kind!=Mold.HALO:return super._mold(kind)
	if not _molds.has(kind):
		var profile:=[]
		for j in 13:
			var a:=TAU*j/12.0
			profile.append(Vector2(.96+.04*cos(a),sin(a)))
		_molds[kind]=_turn(profile,32,kind)
	return _molds[kind]

func _plinth() -> void:
	var base:=Track.xyz(2.5,1.50)
	base.y=-15
	box(base-Vector3.UP*12,428,19,289,CARAMEL)
	box(base,431,14,292,CREAM)
	box(base+Vector3.UP*8,422,8,284,CLOTH)
	for x in [0,5]:
		for r in [0,3]:
			var p:=Track.center(x+r*Kit.COLS)
			p.y=6
			disk(p,27,5,27,TOAST)
			disk(p+Vector3.UP*5,20,5,20,HONEY)
	for x in 5:
		var peg:=Track.xyz(x+.5,3.63)
		peg.y=6
		disk(peg,7,3,7,MILK)
		bead(peg+Vector3.UP*2,4,GOLD)

func _support(k:int,code:int,editable:bool) -> void:
	var p:=Track.center(k)
	var tall:float=p.y-29
	var shade_color:=0x304559
	shade(Vector3(p.x+8,2,p.z+7),55,54,.22,shade_color)
	disk(Vector3(p.x,tall*.5+2,p.z),22,tall*.5,22,BASE if editable else CARAMEL)
	disk(Vector3(p.x,10,p.z),33,8,33,MINT if editable else TOAST)
	if tall>45:
		disk(Vector3(p.x,27,p.z),25,4,25,CREAM)
		if tall>83:disk(Vector3(p.x,69,p.z),25,4,25,CREAM)
	var coat:=0xffbf51 if editable else 0xd59768
	box(p-Vector3.UP*28,62,10,61,coat,SLANT)
	box(p-Vector3.UP*20,61,6,60,0xffeda8 if editable else CREAM,SLANT)
	if code==0:
		disk(p-Vector3.UP*11,40,5,40,HONEY,SLANT)
		disk(p-Vector3.UP*9,35,6,35,MILK,SLANT)
		bead(p-Vector3.UP*2,9,GOLD)
		return
	var style:=Kit.kind(code)
	var color:int=TRIMS[style-1] if editable else 0x4eaab3
	if style<Kit.SWITCH:
		rails.add(code,p,color,MILK)
	else:
		var into:=Kit.entry(code)
		for out in 2:
			var lane:=Kit.lane(into,out)
			rails.add(lane,p,color,0xfff1cd,k,out)
			# 另一条路的虚点保持可见，帮助观察下一次改道的出口。
			for j in range(5,10):
				var seat:=Track.frame(lane,j*.1).origin
				bead(p+seat-Vector3.UP*11,4.8,color)
		fixed_gates[k]=code
		var pin:=p+Vector3(-42,0,-41)
		disk(pin,15,13,15,color)
		disk(pin+Vector3.UP*13,13,5,13,CREAM)
		bead(pin+Vector3.UP*18,8,LEMON)
	if editable:
		for side in [-1,1]:
			var rivet:=p+SLANT*Vector3(side*45,-13,-45)
			if style>=Kit.SWITCH and side<0:continue
			bead(rivet,4.5,GOLD)

func _starter() -> void:
	var p:=Track.xyz(-1,0)
	rails.add(Loft.LEAD,p,0xea6069,0xffebb8)
	box(Vector3(p.x,5,p.z),48,12,48,TOAST)
	disk(Vector3(p.x,(p.y-16)*.5,p.z),28,(p.y-16)*.5,28,RED)
	for i in 3:disk(Vector3(p.x,32+i*39,p.z),30,5,30,MILK)
	box(p-Vector3.UP*21,48,9,45,HONEY)
	disk(p-Vector3.UP*11,43,9,43,CREAM)
	for side in [-1,1]:
		bead(p+Vector3(-16,2,side*30),10,RED)
		rod(p+Vector3(-31,0,side*17),p+Vector3(-31,24,side*17),7,HONEY,true)
	star(p+Vector3(-28,18,0),15,LEMON,FACE)

func _bowl(i:int,wanted:Array) -> void:
	var p:=Track.cup(i)
	var tint:int=[0xec718a,0x61bae2,0xf4ac46,0x65bf9b,0xb390e1,0x41acd0][i]
	if wanted[0]+wanted[1]>0:tint=RED if wanted[0] else BLUE
	shade(p-Vector3.UP*25+Vector3(5,0,9),64,54,.27)
	disk(p-Vector3.UP*25,53,7,53,CARAMEL)
	disk(p-Vector3.UP*20,58,8,58,tint)
	disk(p-Vector3.UP*18,56,1,56,MILK)
	# 杯底是软垫，外壁由两层同心圆环构成，留出可落球的空心杯口。
	hoop(p-Vector3.UP*4,61,61,tint,tilt(-PI*.5))
	hoop(p+Vector3.UP*3,62,62,CREAM,tilt(-PI*.5))
	if wanted[0]+wanted[1]>0:
		star(p+Vector3(48,24,-5),16,LEMON,FACE)

func _catcher(i:int) -> void:
	# 在球离开滑槽后放一只与物理导流点对齐的软环，接住多颗球时依次拨向空位。
	var end:=Track.ball_center(Track.center(i+Kit.COLS*(Kit.ROWS-1)),2,1)
	var point:=end+Vector3(0,-5,Roll.GUIDE)
	hoop(point,27,27,HONEY,Basis.IDENTITY)
	for side in [-1,1]:
		var pin:=point+Vector3(side*27,0,0)
		rod(pin,pin-Vector3(0,20,Roll.GUIDE+3),5,TOAST,true)
		bead(pin,6,GOLD)

func _ball(hue:int) -> void:
	moving(Motion.TOY)
	balls.append(motion)
	bead(Vector3.ZERO,Track.RADIUS,RED if hue==0 else BLUE,.73)
	# 两面都有独立纹样，随球真实转动。浅色小点便于孩子看出自转快慢。
	for side in [-1,1]:
		begin(VIEW*side*(Track.RADIUS-.65),FACE*yaw(0 if side==1 else PI))
		if hue==0:
			box(Vector3(0,-1.2,0),4.05,4.05,.8,MILK,roll(PI*.25))
			for direction in [-1,1]:egg(Vector3(2.72*direction,1.9,0),3.28,3.28,1.2,MILK)
		else:star(Vector3.ZERO,7.6,CREAM,Basis.IDENTITY)
		end()
	for j in 5:
		var q:=TAU*j/5
		bead(FACE*Vector3(cos(q),sin(q),0)*(Track.RADIUS-.6),1.85,MILK)
	fixed()
	moving(Motion.TOY)
	shades.append(motion)
	shade(Vector3.ZERO,17,14,.29)
	fixed()

func prepare(card:Dictionary,grid:Array,colors:Array) -> void:
	reset()
	rails.reset()
	balls.clear()
	shades.clear()
	last_pose.clear()
	fixed_gates.clear()
	last_outputs.clear()
	_plinth()
	_starter()
	for k in Kit.SIZE:
		var editable:bool=k in card.editable
		if grid[k]!=0 or editable:_support(k,grid[k],editable)
		else:
			var p:=Track.center(k)
			p.y=2.6
			disk(p,12,2,12,BASE)
			disk(p+Vector3.UP*2,8,2,8,CREAM)
	var needed:=Track.goals(card)
	for i in Kit.COLS:
		_bowl(i,needed[i])
		# 每个可接球出口都有相同结构，不提前透露哪边会接到多颗球。
		var code:int=grid[Kit.SIZE-Kit.COLS+i]
		if colors.size()>1 and (code>=5 or code in [2,3]):_catcher(i)
	for hue in colors:
		_ball(hue)
		last_pose.append(null)

func attach(target:Node) -> void:
	mount(target)
	rails.mount(_base,_clay)

static func switch_output(code:int,k:int,plan:Dictionary,at_time:float) -> int:
	var d:=Kit.exit_for(code,0,0)
	if plan.is_empty():return d
	for path in plan.paths:
		for step in path.steps:
			if step.k!=k:continue
			if at_time<step.begin-.18:return d
			d=step.out
			if at_time<=step.end+.09:return d
			if Kit.kind(code)==Kit.SWITCH:d=1-d
	return d

func position_at(plan:Dictionary,at_time:float,animate:bool) -> bool:
	var changed:=false
	for k in fixed_gates:
		var out:=switch_output(fixed_gates[k],k,plan,at_time)
		if rails.select(k,out):changed=true
		last_outputs[k]=out
	for i in balls.size():
		var position:=Transform3D(Basis.IDENTITY,Vector3(0,-3500,0))
		if plan.is_empty():
			if i==0:position.origin=Track.ready()
		elif i<plan.paths.size():
			var path:Dictionary=plan.paths[i]
			if at_time>=path.start:
				position=Roll.sample(path,at_time,animate)
		if last_pose[i]==null or last_pose[i]!=position:
			last_pose[i]=position
			_set_motion(balls[i],position)
			_set_motion(shades[i],Transform3D(Basis.IDENTITY,position.origin-Vector3.UP*(Track.RADIUS-.5)))
			changed=true
	return changed
