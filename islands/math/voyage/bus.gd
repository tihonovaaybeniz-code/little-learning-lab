extends "res://islets/pottery.gd"
## 车头朝本地 +X，右侧滑门朝 +Z。四轮、悬架和车门分别绕自己的支点转动。
const Lane=preload("res://math/voyage/roadway.gd")
const PAINT:=[0xffb126,0xf95b50,0x29a9de,0x46c994,0xa188ec,0xff769d,0x5858bb]
const WINDOW:=0x267494
const TYRE:=0x363049
const FRAME:=0x226288
var tires:=[]
var doors:=[]
var cabin:=-1
var finish:=0
var places:=[]
var seats:=0
var color:=0

static func seat(index:int,count:int) -> Vector3:
	var columns:=2 if count==4 else 3
	var n:=mini(columns,count-(index/columns)*columns)
	var offset:=(index%columns-(n-1)*.5)*16.2
	var right:=0.0 if count==3 else (-8.3 if index<columns else 8.3)
	return Vector3(-6.5+offset,26.2,right)

func make(capacity:int,paint:int) -> void:
	reset()
	seats=capacity
	finish=paint
	color=PAINT[paint]
	tires=[]
	doors=[]
	places=[]
	shade(Vector3(1,.61,1),46,27,.50,0x3b3553)
	box(Vector3(0,10.8,0),30,3,16,TYRE)
	for pair in Lane.AXLES:_wheel(pair)
	moving(Motion.TOY)
	cabin=motion
	_body()
	_cockpit()
	_balcony()
	fixed()

func _wheel(pair:Vector2) -> void:
	var side:=signf(pair.y)
	var center:=Vector3(pair.x,Lane.TIRE+.36,pair.y)
	moving(Motion.TOY,center)
	tires.append(motion)
	var axis:=tilt(PI*.5)
	disk(center,Lane.TIRE,2.56,Lane.TIRE,TYRE,axis)
	disk(center+Vector3(0,0,side*2.38),6.5,.55,6.5,MILK,axis)
	disk(center+Vector3(0,0,side*2.95),4.3,.6,4.3,WINDOW,axis)
	bead(center+Vector3(0,0,side*3.35),1.68,GOLD)
	# 偏心铆钉让滚动角度可见。
	for i in 3:
		var r:=Vector2.from_angle(TAU*i/3.0)*5.34
		bead(center+Vector3(r.x,r.y,side*2.97),.76,LEMON)
	fixed()

func _body() -> void:
	box(Vector3(0,18.6,0),35.7,6.8,17.9,color)
	box(Vector3(-1,22.1,0),35.9,2,18.2,CREAM)
	box(Vector3(-32.8,31.1,0),2.45,11,17.3,color)
	box(Vector3(-35.1,29.6,0),1.0,6.3,13.1,WINDOW)
	box(Vector3(-35.6,11.8,0),1.1,2.6,16.4,MILK)
	for side in [-1,1]:
		egg(Vector3(-35.7,18.8,11.9*side),1.15,2.2,2.3,ROSE)
		egg(Vector3(-35.7,24.5,11.9*side),1.06,1.7,2.1,LEMON)
		box(Vector3(-6,25.9,side*16.8),27.5,2.5,1.22,WINDOW)
		box(Vector3(-6,40.7,side*16.8),27.5,2.0,1.25,color)
		for x in [-30,-14,13]:
			box(Vector3(x,33.1,side*16.8),1.25,8.2,1.19,MILK)
		# 抬起侧窗边缘，让车内的伙伴能露出脸和耳朵。
		box(Vector3(-6,27.1,side*17.4),26.8,.82,.9,SKY)
		star(Vector3(-14,18.8,side*18.2),3.5,MILK,yaw(PI if side<0 else 0))
		egg(Vector3(31,16.4,side*16.1),2.2,2.3,2.3,LEMON)
	for turn in [-1,1]:
		moving(Motion.TOY)
		doors.append(motion)
		var x:float=Lane.DOOR.x+3.55*turn
		box(Vector3(x,26.6,18.1),3.59,13.55,.95,mix_color(color,BROWN,.12))
		box(Vector3(x,32.5,18.96),2.68,5.6,.53,WINDOW)
		box(Vector3(x,34.3,19.32),1.47,2.83,.38,SKY,roll(-.2))
		box(Vector3(x,19.7,19.1),2.2,1,.56,MILK)
		fixed()
	box(Vector3(2,10.9,17.2),8.8,1.1,2.4,DARK)

func _cockpit() -> void:
	box(Vector3(25.5,30,0),9.1,10.5,17.6,OCEAN)
	box(Vector3(32.5,31.7,0),2.25,9.8,16.6,WINDOW,roll(.09))
	for side in [-1,1]:
		box(Vector3(23.8,32,side*17.1),6.15,7.3,1.18,WINDOW)
		box(Vector3(26.2,34.5,side*18.2),1.3,4.23,.32,SKY,roll(-.24))
		egg(Vector3(34.8,32.4,side*7.6),1.35,3.52,2.38,TYRE)
		egg(Vector3(35.9,33.9,side*8.08),.56,1.04,.93,MILK)
		egg(Vector3(34.8,27.5,side*11.1),1.0,1.38,2.94,PINK)
		egg(Vector3(35.24,17.8,side*11.6),1.78,3.06,3.13,LEMON,Basis.IDENTITY,.94)
		rod(Vector3(29,32,side*16),Vector3(29,32,side*20),.84,DARK)
		egg(Vector3(29,33,side*20.55),2.19,3.47,1.11,color)
		rod(Vector3(35.7,27.9,side*3.7),Vector3(35.9,26.1,0),.86,TYRE,true)
	box(Vector3(35.7,12.4,0),1.11,2.3,16.8,MILK)
	box(Vector3(24.7,41.8,0),10.4,2.4,18.81,MILK)
	box(Vector3(31.2,44.6,0),2.27,3.51,9.9,color)
	star(Vector3(33.1,44.9,0),3.29,LEMON,yaw(PI*.5))

func _balcony() -> void:
	box(Vector3(-7.2,24.7,0),23.8,1.11,15.85,FRAME)
	for k in seats:
		var p:=seat(k,seats)
		places.append(p)
		box(p,6.39,1,6.1,CREAM)
		box(p+Vector3(-5.2,2.7,0),1.2,3.1,6.2,MINT)
	# 敞篷小巴的奶油色扶手和行李架。
	box(Vector3(-33,42.0,0),3.47,1.83,18.49,MILK)
	for side in [-1,1]:
		rod(Vector3(-32,42.1,side*17.5),Vector3(21,42.1,side*17.5),1.6,MILK,true)
		rod(Vector3(-28,42.4,side*16),Vector3(-26,47.1,side*15),.82,GOLD,true)
		egg(Vector3(-26,47,side*14.6),3.1,2.81,2.9,color)

static func chassis(step:Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,-step.yaw),Lane.world(step.at))

static func suspension(step:Dictionary) -> Transform3D:
	var rot:=Basis(Vector3.BACK,step.get("pitch",0.0))*Basis(Vector3.RIGHT,-step.get("bank",0.0))
	var anchor:=Vector3.UP*15.0
	return Transform3D(rot,anchor-rot*anchor)

# 按完整变换比较，不设角度或位移阈值。停靠时车门可单独开合，车轮无需反复写回批次。
func _place(index:int,placement:Transform3D) -> void:
	if _transforms[index]!=placement:_set_motion(index,placement)

func set_pose(step:Dictionary) -> void:
	if _base==null:return
	var anchor_pose:=chassis(step)
	if _base.transform!=anchor_pose:_base.transform=anchor_pose
	var body:=suspension(step)
	_place(cabin,body)
	for i in 2:
		var slide:Vector3=Vector3.RIGHT*(i*2-1)*step.get("door",0.0)*7.7
		_place(doors[i],body*Transform3D(Basis.IDENTITY,slide))
	for i in 4:
		var anchor:Vector3=groups[tires[i]].pivot
		var rot:=yaw(-step.steering[i])*roll(step.spins[i])
		_place(tires[i],Transform3D(rot,anchor-rot*anchor))
