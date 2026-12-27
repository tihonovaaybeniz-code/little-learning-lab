extends "res://islets/pottery.gd"
## 六个街区的软陶模具。车站、街边小景和旅行地图使用同一种地标，方便孩子凭轮廓认路。
const TURF:=[0x94ce69,0x54c5df,0xeabd58,0xc5ebf4,0xf4b6bc,0x595284]
const TRIM:=[0x50ad79,0x318ebb,0xd38738,0x78bedd,0xe47e9b,0x424878]
const ROAD:=[0x728896,0x657f95,0x857b79,0x7196b1,0x967c8a,0x384668]
const KEY:=[0xf45451,0x1298cf,0xf59d23,0x83b6d6,0xe969a2,0x9473d6]
const PEACH:=0xffd193
const GLAZE:=0x2896bd
const TEAL:=0x217781
const PINE:=0x267c6b
const CHALK:=0xfffcf0
const NIGHT:=0x463f78
const JAM:=0xd94162
const CAKE:=0xf9d3b0
var anim:=[]
var lights:=[]
var gear:=[]
var chime:=[]
var world_id:=0

func clear_town(id:int) -> void:
	reset()
	anim=[]
	lights=[]
	gear=[]
	chime=[]
	world_id=id

func _spin(point:Vector3,axis:Vector3,speed:float) -> void:
	moving(Motion.TWIRL,point)
	anim.append({"id":motion,"axis":(pose.basis*axis).normalized(),"speed":speed})

func _sway(point:Vector3,axis:Vector3,speed:float,float_y:float=0) -> void:
	moving(Motion.ROCK,point)
	lights.append({"id":motion,"axis":(pose.basis*axis).normalized(),"speed":speed,"lift":float_y})

func _spin_at(id:int,axis:Vector3,radians:float,lift:float=0) -> void:
	var center:Vector3=groups[id].pivot
	var rot:=Basis(axis,radians)
	var placement:=Transform3D(rot,center+Vector3.UP*lift-rot*center)
	if placement!=_transforms[id]:_set_motion(id,placement)

func animate(time:float,bridge:float,alive:bool) -> void:
	if _base==null:return
	for item in gear:
		_spin_at(item.id,item.axis,item.angle*(1-bridge))
	for item in chime:
		_spin_at(item.id,item.axis,.51*sin(bridge*TAU*2.5)*sin(PI*bridge))
	for item in anim:_spin_at(item.id,item.axis,item.speed*time)
	for item in lights:
		var wave:=sin(item.speed*time+item.id) if alive else 0.0
		_spin_at(item.id,item.axis,.095*wave,item.lift*wave)

func _window(p:Vector3,lit:bool=false) -> void:
	box(p,5.4,6.15,1.4,CREAM)
	box(p+Vector3.BACK,4.2,4.86,.96,LEMON if lit else GLAZE,Basis.IDENTITY,.91 if lit else .42)
	box(p+Vector3.BACK*1.84,.55,5.0,.35,CHALK)
	box(p+Vector3.BACK*1.84,4.53,.55,.35,CHALK)

func _apple_tree() -> void:
	disk(Vector3(0,2,0),23.5,2.71,21,PINE)
	disk(Vector3(0,4.34,0),22,2.11,20,LIME)
	rod(Vector3(0,4,0),Vector3(0,41,0),5.47,BROWN)
	rod(Vector3(0,22,0),Vector3(-13,34,2),3,BROWN)
	rod(Vector3(0,28,0),Vector3(11,38,0),3,BROWN)
	for side in [-1,1]:
		egg(Vector3(side*12,42,0),16,17,16,LEAF if side<0 else MINT)
	egg(Vector3(0,54,-1),19.5,18.2,17.2,LEAF)
	egg(Vector3(1,42,9),17,14.3,14.2,0x96cf4a)
	for p in [Vector3(-18,43,13),Vector3(14,34,14),Vector3(8,56,15),Vector3(-6,40,22),Vector3(-8,62,11)]:
		bead(p,5,JAM)
		egg(p+Vector3(2.5,5.35,0),3.48,1.47,2.2,PINE,roll(.52))
		bead(p+Vector3(-1.7,2.1,3.87),.99,MILK)
	# 果筐放在树下，不侵入行车道。
	begin(Vector3(-13,8,9))
	disk(Vector3.ZERO,8,5.6,6.82,TOAST)
	disk(Vector3(0,4,0),9,.98,7.5,BROWN)
	bead(Vector3(-3,6,0),3.8,CORAL)
	bead(Vector3(3,6,1),3.6,ROSE)
	end()

func _tower() -> void:
	disk(Vector3(0,2,0),23,3,23,TEAL)
	disk(Vector3(0,5,0),22.5,2.56,22.5,PEACH)
	for i in 4:
		var radius:=16.8-i*1.38
		disk(Vector3(0,11+10*i,0),radius,6,radius,MILK if i%2==0 else CORAL)
	box(Vector3(0,14,16),5.3,8.24,1.8,GLAZE)
	egg(Vector3(1,33,13.7),3.76,3.76,1.5,NIGHT)
	disk(Vector3(0,46,0),18.5,1.83,18.5,TEAL)
	disk(Vector3(0,54,0),11.8,6.5,11.8,LEMON,Basis.IDENTITY,.99)
	for s in [-1,1]:
		rod(Vector3(s*8,47,8),Vector3(s*8,62,8),1.28,NIGHT)
	cone(Vector3(0,67,0),16.1,8.2,16.1,CORAL)
	bead(Vector3(0,76,0),3.06,GOLD)
	_spin(Vector3(0,54,0),Vector3.UP,1.9)
	egg(Vector3(0,54,12.26),3.5,4.6,1.42,CHALK,Basis.IDENTITY,1.0)
	fixed()

func _windmill() -> void:
	disk(Vector3(0,2,0),24,3.78,23,LEAF)
	disk(Vector3(0,16,0),19,13.5,18,PEACH)
	disk(Vector3(0,37,0),16.75,12.11,15.15,CREAM)
	cone(Vector3(0,56,0),21.3,12,19.4,JAM)
	box(Vector3(0,14,17.8),6.4,10,1.35,BROWN)
	bead(Vector3(3.28,14,18.75),1.2,GOLD)
	_window(Vector3(7,32,14))
	_spin(Vector3(0,46,19),Vector3.BACK,1.68)
	begin(Vector3(0,46,19),roll(.47))
	for i in 4:
		begin(Vector3.ZERO,roll(i*PI*.5))
		rod(Vector3(0,0,0),Vector3(0,26,0),1,BROWN)
		box(Vector3(3,16,0),4.3,10,1.4,MILK,roll(-.15))
		box(Vector3(2.5,23,1),4.42,2,1,SKY,roll(-.15))
		end()
	bead(Vector3(0,0,2),4.3,CORAL)
	end()
	fixed()

func _snowman() -> void:
	egg(Vector3(0,17,0),20.7,18,20.7,CHALK)
	egg(Vector3(0,41,0),17.5,16.5,17.5,CHALK)
	disk(Vector3(0,29,0),19.5,3.46,18.02,JAM)
	box(Vector3(9,22,16.6),4.2,9.67,1.92,ROSE,roll(.26))
	for s in [-1,1]:
		rod(Vector3(s*13,21,0),Vector3(s*27,31,0),1.83,BROWN,true)
		bead(Vector3(s*6,44,15.55),2.27,NIGHT)
		egg(Vector3(s*10.5,39,13.39),3.2,2.2,1.1,PINK)
	for i in 2:bead(Vector3(0,12+i*9,19.93),1.9,BLUEBERRY)
	cone(Vector3(0,40,20),3.8,7.5,3.8,HONEY,tilt(PI*.5))
	begin(Vector3(0,55,0),roll(-.15))
	disk(Vector3.ZERO,19.81,2,18.54,BLUEBERRY)
	disk(Vector3(0,8,0),13.88,8.12,13.32,NIGHT)
	disk(Vector3(0,6,0),14.12,2.2,13.54,MINT)
	star(Vector3(0,6,14.1),4,LEMON,Basis.IDENTITY)
	end()

const BLUEBERRY:=0x466097

func _bakery() -> void:
	box(Vector3(0,17,0),22.4,17,19,CAKE)
	box(Vector3(0,8.3,0),22.5,3.2,19.14,JAM)
	box(Vector3(0,16,19.4),7.23,13.46,1.72,MILK)
	box(Vector3(0,15.6,20.3),5.75,11.64,1.16,GLAZE)
	for s in [-1,1]:_window(Vector3(s*14,17,19))
	box(Vector3(0,35,0),24.88,5.4,20.15,ROSE)
	for j in 7:
		var p:=Vector3((j-3)*6.34,31.1,20)
		var tint:=MILK if j%2==0 else PINK
		box(p,3.24,1.1,6.64,tint,tilt(.31))
		egg(p+Vector3(0,-2,6),3.4,2.87,1.53,tint)
	disk(Vector3(0,45,0),12.5,6.17,12.5,TOAST)
	for i in 5:
		var a:=i*TAU/5
		bead(Vector3(9*cos(a),52,9*sin(a)),6.65,MILK)
	bead(Vector3(0,58,0),10,CHALK)
	bead(Vector3(0,68,0),5.62,JAM)
	egg(Vector3(3.01,73,0),4,1.43,2,PINE,roll(.41))

func _observatory() -> void:
	disk(Vector3(0,4,0),24.5,4.54,24.5,BLUEBERRY)
	disk(Vector3(0,17,0),21.08,14.11,21.08,0x9a8cd5)
	egg(Vector3(0,31,0),21.57,20.44,21.57,BLUEBERRY)
	disk(Vector3(0,31,0),23.2,1.91,23.2,GOLD)
	for i in 5:
		begin(Vector3.ZERO,yaw((i-2)*.61))
		_window(Vector3(0,18,20.15),true)
		end()
	begin(Vector3(0,45,0),roll(-.64))
	rod(Vector3(0,-6,0),Vector3(0,20,0),6.4,GOLD)
	rod(Vector3(0,17,0),Vector3(0,28,0),8.7,MILK)
	disk(Vector3(0,28,0),7.32,1.44,7.32,GLAZE)
	end()
	_sway(Vector3(-13,60,0),Vector3.BACK,2.15,3.01)
	star(Vector3(-13,60,0),12.37,LEMON,FACE)
	fixed()

func emblem(which:int,at_:Vector3,k:float) -> void:
	begin(at_,yaw(-.12),k)
	match which:
		0:_apple_tree()
		1:_tower()
		2:_windmill()
		3:_snowman()
		4:_bakery()
		5:_observatory()
	end()

func cottage(p:Vector3,k:float,color:int=CORAL,snow:bool=false) -> void:
	begin(p,yaw(-.18),k)
	box(Vector3(0,14,0),18,14.5,15,CAKE)
	box(Vector3(0,25,0),12,12,15,MILK,roll(PI*.25))
	for s in [-1,1]:
		box(Vector3(s*10.2,32,0),14.3,3.16,17,color,roll(-s*.64))
		if snow:box(Vector3(s*10.2,34.4,0),14.32,2.36,17,MILK,roll(-s*.64))
	rod(Vector3(0,39,-16),Vector3(0,39,16),3.18,MILK if snow else color,true)
	box(Vector3(9,37,-5),3.16,6.96,3.46,BROWN)
	box(Vector3(-6,10,14.8),5.24,9.62,1.46,TEAL)
	bead(Vector3(-3.71,10,16.1),.94,GOLD)
	_window(Vector3(7,14,14.82),world_id==5)
	egg(Vector3(0,29,15),3.61,3.61,1.45,GOLD)
	end()

func small_pine(p:Vector3,k:float,snow:bool) -> void:
	begin(p,Basis.IDENTITY,k)
	rod(Vector3.ZERO,Vector3(0,17,0),3.48,BROWN)
	for j in 3:
		var size:=15.01-j*2.73
		var y:=18.2+j*10.55
		cone(Vector3(0,y,0),size,11.72,size,PINE if j<1 else 0x439f81)
		if snow:cone(Vector3(0,y+4.2,0),size*.79,9.5,size*.79,CHALK)
		else:bead(Vector3(0,y-3,size*.83),2.72,GOLD if j==0 else CORAL)
	end()

func boat(p:Vector3,k:float) -> void:
	begin(p,yaw(-.29),k)
	_sway(Vector3.ZERO,Vector3.BACK,2.4,1.24)
	egg(Vector3(0,3.3,0),18,5.6,9.2,CORAL)
	box(Vector3(0,5.86,0),17,1.52,8.3,MILK)
	rod(Vector3(0,6,0),Vector3(0,31,0),1.1,BROWN,true)
	for s in [-1,1]:
		cone(Vector3(s*5,17,0),6.3,9.7,1.79,CREAM if s>0 else GOLD,roll(s*.19))
	bead(Vector3(0,32,0),2.16,JAM)
	fixed()
	end()

func bell(p:Vector3,k:float) -> void:
	begin(p,Basis.IDENTITY,k)
	for s in [-1,1]:rod(Vector3(s*13,0,0),Vector3(s*13,35,0),2.76,PINE)
	rod(Vector3(-16,34,0),Vector3(16,34,0),3.12,MINT,true)
	moving(Motion.ROCK,Vector3(0,32,0))
	chime.append({"id":motion,"axis":Vector3.BACK})
	egg(Vector3(0,22,0),9.3,10.8,9.3,GOLD)
	disk(Vector3(0,17,0),10.98,2.63,10.98,HONEY)
	bead(Vector3(0,13.5,0),3.2,JAM)
	fixed()
	end()
