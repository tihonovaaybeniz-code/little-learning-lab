extends RefCounted
## 透视投影、命中和玻璃剖面共用这一组参数。地面为 y=0，正 z 朝向孩子。
const FRAME := Vector2(628,540)
const BOUNDS := Rect2(-314,-270,628,540)
const CENTER := Vector3(0,112,0)
const DISTANCE := 1700.0
const PITCH := -0.3469168975271617
const EYE := Basis(Vector3.RIGHT,PITCH)
const CAMERA := CENTER+EYE.z*DISTANCE
# 玻璃从铜圈中吹出，鼓腹后收肩，最后扣进灯帽。每项为半径和高度。
const BELL := [
	Vector2(209,1),Vector2(211,4),Vector2(214,12),Vector2(221,24),
	Vector2(230,45),Vector2(237,70),Vector2(242,97),Vector2(244,121),
	Vector2(244,144),Vector2(242,164),Vector2(237,187),Vector2(230,206),
	Vector2(220,225),Vector2(207,242),Vector2(191,258),Vector2(173,272),
	Vector2(152,284),Vector2(130,294),Vector2(106,302),Vector2(78,309),
	Vector2(54,313),Vector2(34,315),Vector2(15,316),Vector2(0,316.5)
]
# 左前、中后、右前三个转盘。定位以底座接触面为准，三盏微光各有独立支点。
const ANCHORS := [Vector3(-114,15,48),Vector3(0,37,-99),Vector3(114,15,48)]
const TURNS := [0.145,0.0,-0.145]
const SCALES := [1.01,1.235,1.01]

static func profile(inward:bool) -> Array:
	# 鼓腹厚约 2.67 个设计单位，收口处向下留出灯帽里的玻璃顶壁。
	var rings := []
	for ring:Vector2 in BELL:
		if inward:
			var shoulder := smoothstep(187.0,316.0,ring.y)
			ring.x = maxf(0,ring.x-2.67)
			ring.y -= 1.75*shoulder
		rings.append(ring)
	return rings

static func project(p:Vector3) -> Vector2:
	var a := EYE.transposed()*(p-CENTER)
	return Vector2(a.x,-a.y)*(DISTANCE/(DISTANCE-a.z))

static func ray(p:Vector2) -> Vector3:
	return EYE*Vector3(p.x,-p.y,-DISTANCE)

static func angle_for(part:int) -> float:
	var p:Vector3 = ANCHORS[part]
	return -atan2(p.x,p.z)

static func density(physical:Vector2i) -> Vector2i:
	var k := minf(physical.x/1280.0,physical.y/720.0)
	return Vector2i(FRAME*(1.5 if k>=1.72 else (1.25 if k>=1.26 else 1.0)))

static func _outline(profile:Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for ring:Vector2 in profile:
		for i in 40:
			var a := TAU*i/40.0
			points.append(project(Vector3(ring.x*sin(a),ring.y,ring.x*cos(a))))
	return Geometry2D.convex_hull(points)

static func outline() -> Array[PackedVector2Array]:
	# 灯肩、束腰、提环三段分别投影，避免把玻璃外的四角误当成底座。
	return [_outline(BELL),_outline([Vector2(211,-44),Vector2(236,-37),
		Vector2(237,-29),Vector2(234,3),Vector2(217,9)]),
		_outline([Vector2(38,314),Vector2(31,329),Vector2(20,357),Vector2(9,369)])]
