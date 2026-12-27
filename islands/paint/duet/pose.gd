extends RefCounted
## 正交镜头、玻璃贴图和触摸共用毫米尺式的像素单位。
## 光从前片沿观察方向射入后片。用两片实际的投影间距反算后片采样点。
const Layout = preload("res://paint/duet/layout.gd")
const Model = preload("res://paint/duet/model.gd")
const TOP := 100
const HEIGHT := 610
const ORIGIN := Vector2(640,405)
const HALF := 27.0
const PEEK := .897
const KNOB := .506
var merge := 0.0
var tilt := 0.0
var yaw := 0.0
var delta := 0.0
var reveal := 0.0
var centers := [Vector2.ZERO,Vector2.ZERO]
var feet := [Vector2.ZERO,Vector2.ZERO]
var holders := [Transform3D.IDENTITY,Transform3D.IDENTITY]
var shells := [Transform3D.IDENTITY,Transform3D.IDENTITY]
var wheels := [Transform3D.IDENTITY,Transform3D.IDENTITY]
var toes := [Transform3D.IDENTITY,Transform3D.IDENTITY]
var angles := [0.0,0.0]

static func world(p: Vector2, depth: float = 0.0) -> Vector3:
	return Vector3(p.x-ORIGIN.x,ORIGIN.y-p.y,depth)

static func screen(p: Vector3) -> Vector2:
	return ORIGIN+Vector2(p.x,-p.y)

func set_pose(join: float, lean: float, a: float, b: float) -> void:
	merge=smoothstep(0.0,1.0,join)
	tilt=smoothstep(0.0,1.0,lean)
	var lift := sin(PI*merge)
	yaw=PEEK*tilt+.21*lift
	var stand := Basis(Vector3.UP,yaw)
	reveal=smoothstep(.36,.985,merge)
	angles[0]=a
	angles[1]=b
	for side in 2:
		var sign_ := -1.0 if side==0 else 1.0
		var center: Vector2=Layout.CENTERS[side].lerp(Layout.TOY,merge)
		var ring := Basis(Vector3.BACK,-angles[side])
		var axial := sign_*(merge*(HALF+36.0*tilt)+lift*33.0)
		var holder := Transform3D(stand*ring,world(center)+stand.z*axial)
		holders[side]=holder
		centers[side]=screen(holder.origin)
		var swage := lerpf(1.0,Model.REAR,merge) if side==0 else 1.0
		shells[side]=holder.scaled_local(Vector3(swage,swage,1))
		feet[side]=Vector2(lerpf(center.x,640+sign_*96,merge),Model.FOOT)
		toes[side]=Transform3D(Basis.IDENTITY,world(feet[side],merge*48))
		wheels[side]=Transform3D(ring.scaled(Vector3.ONE*KNOB),world(Layout.WHEELS[side]))
	delta=(centers[1].x-centers[0].x)/(cos(yaw)*Layout.GLASS)

func project(side: int, at: Vector2) -> Vector2:
	return screen(holders[side]*Vector3(at.x,-at.y,0))

func rear_point(p: Vector2) -> Vector2:
	var aligned := p.rotated(angles[1])+Vector2(delta*Layout.GLASS,0)
	return aligned.rotated(-angles[0])
