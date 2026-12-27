extends "res://islets/pottery.gd"
## 每只搪胶小鸭有嘴、眼睛、绒毛和翅膀。十只池中小鸭加一个取鸭位，运动只改变实例矩阵。
const Cabinet=preload("res://math/warmup/cabinet.gd")
const Layout=preload("res://math/warmup/layout.gd")
const Book=preload("res://math/warmup/book.gd")
const Hands=preload("res://math/warmup/hands.gd")
const Ride=preload("res://math/warmup/ride.gd")
const DUCK:=0xffcd3c
const DOWNY:=0xffdc60
const FEATHER:=0xffea85
const APRICOT:=0xff842a
const EYES:=0x493047
const HIDDEN:=Vector4(-300,-300,1,0)
var bodies:=PackedInt32Array()
var wings:=PackedInt32Array()
var _angles:=PackedFloat32Array()

func _duck(i:int) -> void:
	moving(Motion.TOY)
	bodies.append(motion)
	_angles.append(0.0)
	var tint:=0xff647c if i<5 or i==10 else 0x218fa3
	_put(Mold.SHADE,Vector3(0,-23,-27),Vector3(33,1,14),0x365477,Cabinet.FRONT,.33)
	egg(Vector3(-2,-9,0),26,16,18,DUCK,Basis.IDENTITY,.63)
	egg(Vector3(-20,-6,1),12,7,7,DUCK,roll(-.69))
	for side in [-1,1]:
		moving(Motion.TOY,Vector3(side*14,-9,9))
		wings.append(motion)
		egg(Vector3(side*20,-8,9),10,7.4,7,DOWNY,roll(side*.38))
		egg(Vector3(side*22,-6,14),4,1.3,1.8,FEATHER,roll(side*.34))
		fixed()
	egg(Vector3(0,-6,1),18,4,17,tint)
	egg(Vector3(0,7,2),20,18.5,18,DOWNY,Basis.IDENTITY,.72)
	egg(Vector3(-3,24,1),4.5,7,3.3,DUCK,roll(.55))
	egg(Vector3(3,24,2),3.2,5.4,3.4,DUCK,roll(-.46))
	egg(Vector3(-9,19,12),4.6,2,2,FEATHER,roll(.41))
	for side in [-1,1]:
		egg(Vector3(side*8,10,18.4),2.75,3.9,2.2,EYES)
		bead(Vector3(side*8-1,11.5,20.5),.96,MILK)
		egg(Vector3(side*13,4,15.1),3.8,2.2,1.7,0xff9571)
	egg(Vector3(0,0,20),7.8,3.3,5.9,0xe36730)
	egg(Vector3(0,2,21),9,3.1,6.8,APRICOT)
	for side in [-1,1]:egg(Vector3(side*4,-9,17),5,3.8,2.6,tint,roll(side*.29))
	bead(Vector3(0,-9,20),2.4,CREAM)
	fixed()

func build(parent:Node,base:Cabinet) -> void:
	_molds=base._molds
	_clay=base._clay
	_shade=base._shade
	for i in 11:_duck(i)
	mount(parent)

func _place(i:int,state:Vector4,carried:bool,flap:float) -> void:
	var p:=Vector2(state.x,state.y)
	var heading:=(.12 if i%2==0 else -.12)-state.w*.64
	var axes:=FACE*roll(state.w)*yaw(heading)*tilt(-.055)
	axes=axes.scaled(Vector3.ONE*state.z)
	var t:=Transform3D(axes,Cabinet.surface(p,159 if carried else 86+i*.1))
	if _transforms[bodies[i]]==t and is_equal_approx(_angles[i],flap):return
	_angles[i]=flap
	_set_motion(bodies[i],t)
	# 翅膀各自绕肩膀转，再叠加整只小鸭的俯仰与位移。
	for j in 2:
		var id:=wings[2*i+j]
		var pivot:Vector3=groups[id].pivot
		var turn:=roll(flap*(-1 if j==0 else 1))
		_set_motion(id,t*Transform3D(turn,pivot-turn*pivot))

func update(book:Book,hands:Hands,ride:Ride) -> void:
	var drag:=-1
	if hands.dragging:
		if hands.id=="house":drag=10
		elif hands.id.begins_with("duck/"):drag=int(hands.id.get_slice("/",1))
	var total:=book.pond()
	for i in 11:
		var pose4:=HIDDEN
		if i==drag:
			var cursor:=hands.point.clamp(Vector2(35,155),Vector2(1245,563))
			pose4=Vector4(cursor.x,cursor.y-16,1.24,.13)
		elif i<10:pose4=ride.pose(i,total)
		elif not book.listening and ((book.number>total) or (book.number==0 and total==0)):
			var scale:=ride.gate_scale()
			if scale>.04:pose4=Vector4(Layout.GATE.x,Layout.GATE.y+13*(1-scale),1.45*scale,-.10)
		_place(i,pose4,i==drag,.49 if i==drag else ride.wing(i))
