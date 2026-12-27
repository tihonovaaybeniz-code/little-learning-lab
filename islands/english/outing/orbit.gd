extends RefCounted
## 固定正交相机与触控共用投影函数。转动整个三维场景，人物、机关、阴影与它们的落点始终同源。
const FOCUS:=Vector2(640,448)
const SIZE:=Vector2(1088,544)
const AREA:=Rect2(FOCUS-SIZE*0.5,SIZE)
const PITCH:=0.419
const CAMERA:=Basis(Vector3.RIGHT,-PITCH)
const VIEW:=CAMERA.z
const STEP:=PI*0.5
const MARKERS:=[Vector2(443,649),Vector2(574,649),Vector2(706,649),Vector2(837,649)]
const PODS:=[Vector2(347,397),Vector2(640,397),Vector2(933,397)]
const CONTROLS:={
	"voice":Rect2(226,104,828,99),
	"chinese":Rect2(25,113,179,76),"album":Rect2(1076,113,179,76),
	"prev":Rect2(20,353,109,118),"next":Rect2(1151,353,109,118),
	"bag":Rect2(20,594,307,102),"hint":Rect2(1026,601,223,88),
	"close":Rect2(25,113,165,76),"local":Rect2(1076,113,179,76),
	"map":Rect2(114,596,272,91),"again":Rect2(435,586,410,108),"shelf":Rect2(894,596,272,91),
	"story":Rect2(668,485,262,77),
	"resume":Rect2(404,591,472,99),"prize":Rect2(410,209,460,337)
}
var side:=0
var angle:=0.0
var turning:=false
var start:=0.0
var goal:=0.0
var elapsed:=0.0
var duration:=0.0

static func yaw_for(n:int) -> Basis:
	return Basis(Vector3.UP,floori(n/3.0)*STEP)

static func plinth(n:int) -> Vector3:
	var slot:=n%3
	return yaw_for(n)*Vector3((slot-1)*191,15.0,262 if slot==1 else 312)

static func anchor(n:int) -> Vector3:
	return plinth(n)+Vector3.UP*72

static func to_screen(point:Vector3,orientation:float) -> Vector2:
	var a:=Basis(Vector3.UP,-orientation)*point
	return FOCUS+Vector2(a.x,-a.dot(CAMERA.y))

static func from_screen(coordinate:Vector2,depth:float=0) -> Vector3:
	return CAMERA*Vector3(coordinate.x-FOCUS.x,FOCUS.y-coordinate.y,depth)

static func offset(delta:Vector2,orientation:float,depth:float=0) -> Vector3:
	return Basis(Vector3.UP,orientation)*(CAMERA*Vector3(delta.x,-delta.y,depth))

static func weight(n:int,orientation:float) -> float:
	# 两侧街景退后一点，正面的三个可操作玩具保持最大尺寸。
	var front:=cos(floori(n/3.0)*STEP-orientation)
	return 0.52+0.48*smoothstep(-0.46,0.97,front)

func point(n:int) -> Vector2:
	var root:=plinth(n)
	return to_screen(root+Vector3.UP*72*weight(n,angle),angle)

func front(n:int) -> bool:
	return n>=0 and floori(n/3.0)==side

func _nearby(p:Vector2,lo:int,hi:int,radius:float) -> int:
	var selected:=-1
	var gap:=radius
	for n in range(lo,hi):
		var dist:=point(n).distance_to(p)
		if dist<gap:
			selected=n
			gap=dist
	return selected

func hit(p:Vector2) -> int:
	if turning:return -1
	var active:=_nearby(p,side*3,side*3+3,106)
	if active!=-1:return active
	# 直接点到两旁的小景时转过去看，不能隔着房子误触背面的机关。
	for delta in [-1,1]:
		var start_slot:=posmod(side+delta,4)*3
		var index:=_nearby(p,start_slot,start_slot+3,75)
		if index!=-1:return index
	return -1

func at_marker(p:Vector2) -> int:
	for i in MARKERS.size():
		if p.distance_to(MARKERS[i])<=56:return i
	return -1

func set_side(n:int) -> void:
	side=posmod(n,4)
	angle=side*STEP
	start=angle
	goal=angle
	turning=false
	elapsed=0

func glide(n:int,reduced:bool=false) -> void:
	side=posmod(n,4)
	var spin:=wrapf(float(n)*STEP-angle,-PI,PI)
	if is_equal_approx(spin,-PI) and n*STEP>angle:spin=PI
	if reduced or absf(spin)<0.005:
		set_side(side)
		return
	start=angle
	goal=angle+spin
	duration=0.17+minf(0.40,0.18*absf(spin/STEP))
	elapsed=0
	turning=true

func drag(dx:float) -> void:
	turning=false
	angle=side*STEP-clampf(dx/324.0,-2.0,2.0)*STEP

func release(dx:float,reduced:bool=false) -> void:
	var quantity:=clampi(roundi(absf(dx)/324.0),1,2) if absf(dx)>55 else 0
	glide(side-signi(int(dx))*quantity,reduced)

func step(dt:float,reduced:bool=false) -> void:
	if not turning:return
	elapsed+=dt
	if elapsed>=duration or reduced:
		set_side(side)
		return
	angle=lerpf(start,goal,smoothstep(0,duration,elapsed))
