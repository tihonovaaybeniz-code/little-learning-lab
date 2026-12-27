extends "res://math/invention/clay.gd"
## 摇把、活动轮和双斗水轮。拖动时提起原来的整只三维玩具，到位才落轴。
const Hands=preload("res://math/invention/hands.gd")
var nodes:=[]
var tray:=[]

func make(run:Work,ui:Layout) -> void:
	reset()
	nodes=[]
	tray=[]
	for i in run.train.sizes.size():
		var kind:int=run.train.sizes[i]
		if kind==0:
			nodes.append(0)
			continue
		begin(ui.axle(i),Layout.frame(),ui.scale)
		moving(Motion.TWIRL)
		nodes.append(motion)
		var tone:int=RIM[kind]
		if i==0:tone=0xf8ad3c
		elif i<run.card.fixed.size():tone=LAGOON
		_body(kind,tone)
		if i==0:_crank(kind)
		elif i<run.card.fixed.size():_wheel(kind,run.train.phase[i])
		else:_knob(kind)
		fixed()
		end()
	for size in [1,2,3]:
		begin(Layout.surface(Layout.supply(size)),FACE*tilt(.16),Layout.TINY)
		moving(Motion.TOY)
		tray.append(motion)
		_body(size,RIM[size])
		_knob(size)
		fixed()
		end()

func _body(kind:int,tint:int) -> void:
	var r:float=Train.RADII[kind]
	var deep:=mix_color(tint,WALNUT,.38)
	soft(v(3,-9,-16),r+18,r+14,.43)
	soft(v(0,-6,-15),r+5,r+3,.25)
	tooth_ring(kind,tint)
	# 单独的辐条连接轮缘和轴套，中间保持镂空。白色陶钉随着轮子走，能看清快慢。
	for i in 6:
		var ray:=roll(i*TAU/6)
		rod(ray.y*r*.12,ray.y*r*.668,r*.102,deep)
		rod(ray.y*r*.12+v(0,0,2.3),ray.y*r*.671+v(0,0,2.3),r*.098,tint)
		var stud_at:=ray.y*r*.703+v(0,0,11.1)
		coin(stud_at,r*.051,1.5,deep)
		coin(stud_at+v(0,0,1.3),r*.038,1.3,MILK if i==0 else mix_color(tint,MILK,.49))
	hoop(v(0,0,8.6),r*.666,r*.666,mix_color(tint,MILK,.17),Basis.IDENTITY)
	coin(v(0,0,4),maxf(20,r*.314),10,deep)
	coin(v(0,0,9),maxf(19,r*.31),7,tint)

func _knob(kind:int) -> void:
	var r:float=maxf(17.5,Train.RADII[kind]*.277)
	coin(v(0,0,15),r,3.8,SHAFT[kind])
	coin(v(0,0,18),r*.936,3.2,MILK)

func _crank(kind:int) -> void:
	var r:float=Train.RADII[kind]
	var hand:=v(-.54*r,-.25*r,23)
	var axle:=v(0,0,23)
	var width:=maxf(7.7,r*.12)
	coin(v(0,0,15),r*.29,7.35,METAL)
	coin(v(0,0,20),r*.243,4.2,BUTTER)
	rod(axle,hand,width,METAL,true)
	rod(axle+v(0,0,2.8),hand+v(0,0,2.8),width*.94,CREAM,true)
	coin(axle+v(0,0,width),width*1.25,3.7,WALNUT)
	stud(axle+v(0,0,width+3.7),width*.84)
	var knob:=maxf(13,r*.176)
	coin(hand+v(0,0,10),knob*.57,9,METAL)
	coin(hand+v(0,0,17),knob,.36*knob,0xb33648)
	egg(hand+v(0,0,20),knob,knob,knob*.94,BERRY,Basis.IDENTITY,.64)
	coin(hand+v(0,0,20+knob*.84),.46*knob,knob*.16,0xff9a78)
	star(hand+v(0,0,21+knob),knob*.38,MILK,Basis.IDENTITY)

func _wheel(kind:int,offset:float) -> void:
	# 双斗沿横轴起步，抵消该轮为啮合而转过的初相。每半圈恰有一个水斗到达最高点。
	var r:float=Train.RADII[kind]
	begin(Vector3.ZERO,roll(-offset))
	for i in 6:
		begin(Vector3.ZERO,roll(TAU*i/6))
		box(v(0,r*.434,9.2),r*.13,r*.172,4.15,0x165e91,roll(-.22))
		box(v(0,r*.454,12),r*.12,r*.16,3.7,0x5bcde1,roll(-.22))
		end()
	for side in [-1,1]:
		var arm:=v(r*.53*side,0,18.4)
		rod(v(0,0,18.4),arm,maxf(4.3,r*.083),0x1a6e98,true)
		coin(arm,r*.148,5.5,0x145380)
		coin(arm+v(0,0,3),r*.132,4.35,MILK)
		egg(arm+v(0,0,6),r*.110,r*.104,4.53,SKY,Basis.IDENTITY,.79)
	coin(v(0,0,22),r*.284,4.9,0x195a7e)
	coin(v(0,0,25),r*.241,3.26,AQUA)
	end()

func _move(id:int,ui:Layout,hand:Hands,old:Basis,unit:float,turns:int,angle:float=0) -> void:
	var extent:=ui.scale
	var goal:=hand.ghost(ui)
	if hand.preview.is_empty():extent=minf(ui.scale,.86)
	var aim:=Layout.frame()
	# 合法落点先在高处转到对应齿槽，着陆时只沿轴心下降。
	if not hand.preview.is_empty() and hand.preview.issue=="":
		angle=Train.angle(hand.preview.train,ui.card.fixed.size()+hand.over,turns)
	var rot:=Basis(aim.z,angle)*aim*old.transposed()*Basis.from_scale(Vector3.ONE*extent/unit)
	motion_at(id,rot,Layout.surface(goal,128)-groups[id].pivot)

func pose_at(run:Work,ui:Layout,hand:Hands,sample:Dictionary,landing:int,rise:float) -> void:
	var axis:=Layout.frame().z
	for i in nodes.size():
		var id:int=nodes[i]
		if id==0:continue
		if hand.dragging and hand.source>=0 and i==run.card.fixed.size()+hand.source:
			_move(id,ui,hand,Layout.frame(),ui.scale,run.turns,sample.angles[i])
			continue
		var shift:=Vector3.ZERO
		if landing==i:shift=axis*rise
		if hand.id=="crank" and i==0 and not hand.dragging:shift-=axis*3.5
		if hand.id=="pump/"+str(i-1):shift-=axis*3.5
		if hand.id=="slot/"+str(i-run.card.fixed.size()):shift-=axis*3.4
		motion_at(id,Basis(axis,sample.angles[i]),shift)
	for k in range(1,4):
		var id:int=tray[k-1]
		if hand.dragging and hand.source<0 and hand.size==k:
			_move(id,ui,hand,FACE*tilt(.16),Layout.TINY,run.turns)
			continue
		var press:=hand.id=="pick/"+str(k)
		var lift:=(-4.0 if press else (4.0 if run.pick==k else 0.0))
		motion_at(id,Basis.IDENTITY,FACE.y*lift+VIEW*lift)
