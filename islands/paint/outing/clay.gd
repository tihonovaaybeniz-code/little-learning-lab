extends RefCounted
## 旋转体以逻辑像素作长度单位。显示、手指逆投影和存档共同使用同一条纵剖面。
const CENTER := Vector2(640,361)
const VIEW := Rect2(255,102,770,518)
const BASE := 538.0
const TILT := 0.24
const SIN := sin(TILT)
const COS := cos(TILT)
const TOP_ANGLE := 0.86
const SECTIONS := 24
const LOW := 157.0
const HIGH := 366.0
const MIN_R := 36.0
const MAX_R := 185.0
const WALL := 8.0
const STARTER := [266.0,88.0,112.0,121.0,124.0,122.0,111.0,107.0]
const FORMS := [
	[185.0,76.0,106.0,126.0,146.0,157.0,166.0,171.0],
	[268.0,96.0,103.0,107.0,108.0,111.0,115.0,119.0],
	[342.0,77.0,124.0,139.0,113.0,67.0,49.0,64.0],
	[263.0,91.0,133.0,154.0,158.0,145.0,104.0,95.0],
	[157.0,101.0,108.0,116.0,140.0,161.0,178.0,184.0],
	[364.0,85.0,101.0,108.0,102.0,87.0,62.0,58.0],
	[235.0,88.0,96.0,106.0,116.0,128.0,139.0,158.0],
	[286.0,99.0,111.0,133.0,150.0,137.0,108.0,110.0]
]

static func form(id: int = -1) -> Dictionary:
	var recipe: Array = FORMS[id] if id>=0 and id<FORMS.size() else STARTER
	var radii := PackedFloat32Array()
	for i in SECTIONS+1:
		var j := mini(5,i/4)
		var f := float(i-j*4)/4.0
		f = lerpf(f,f*f*(3.0-2.0*f),0.40)
		radii.append(lerpf(recipe[j+1],recipe[j+2],f))
	return _constrain(recipe[0],radii)

static func _constrain(height: float, radii: PackedFloat32Array) -> Dictionary:
	# 厚底、圆口和连续斜率避免捏穿、尖刺、自交，并为小手保留落笔面积。
	height = clampf(height,LOW,HIGH)
	var max_step := height/SECTIONS*1.34
	for i in radii.size():
		var minimum := lerpf(56.0,MIN_R,minf(1,i/4.0))
		var maximum := lerpf(152.0,MAX_R,minf(1,i/4.0))
		if i==SECTIONS:minimum=45.0
		radii[i] = clampf(radii[i],minimum,maximum)
	for i in range(1,radii.size()):
		radii[i] = clampf(radii[i],radii[i-1]-max_step,radii[i-1]+max_step)
	radii[SECTIONS] = maxf(45.0,radii[SECTIONS])
	for i in range(SECTIONS-1,-1,-1):
		radii[i] = clampf(radii[i],radii[i+1]-max_step,radii[i+1]+max_step)
	return {"h":height,"r":radii}

static func valid(body) -> bool:
	if not body is Dictionary or body.size()!=2:return false
	if not body.get("h") is float or not body.h>=LOW or not body.h<=HIGH:return false
	if not body.get("r") is PackedFloat32Array or body.r.size()!=SECTIONS+1:return false
	for i in SECTIONS+1:
		var r: float = body.r[i]
		if not r>=MIN_R or not r<=MAX_R:return false
		if i>0 and absf(body.r[i-1]-r)>body.h/SECTIONS*1.34+0.001:return false
	return body.r[0]>=55.99 and body.r[0]<=152.01 and body.r[SECTIONS]>=44.99

static func stretch(body: Dictionary, dy: float) -> Dictionary:
	return _constrain(body.h-dy*0.95,body.r.duplicate())

static func pinch(body: Dictionary, level: float, delta: float) -> Dictionary:
	var radii: PackedFloat32Array = body.r.duplicate()
	var at := clampf(level,0.0,1.0)*SECTIONS
	var width := 3.1 if at>21 else 4.45
	for i in radii.size():
		var influence := (i-at)/width
		radii[i] += clampf(delta,-163,163)*exp(-0.5*influence*influence)
	# 从手指所在的一圈向两边传播，不能总让底部优先抵消口沿的改变。
	var focus := roundi(at)
	var bound: float = body.h/SECTIONS*1.20
	radii[focus] = clampf(radii[focus],MIN_R,MAX_R)
	for side in [-1,1]:
		var i := focus
		while i+side>=0 and i+side<=SECTIONS:
			radii[i+side] = clampf(radii[i+side],radii[i]-bound,radii[i]+bound)
			i += side
	return _constrain(body.h,radii)

static func polish(body: Dictionary) -> Dictionary:
	var r: PackedFloat32Array = body.r.duplicate()
	for i in range(1,SECTIONS):
		r[i] = (body.r[i-1]+body.r[i]*2+body.r[i+1])*0.25
	return _constrain(body.h,r)

static func radius(body: Dictionary, height: float) -> float:
	var s := clampf(height,0.0,1.0)*SECTIONS
	var i := mini(SECTIONS-1,floori(s))
	return lerpf(body.r[i],body.r[i+1],s-i)

static func project(p: Vector3) -> Vector2:
	return Vector2(CENTER.x+p.x,BASE-p.y*COS+p.z*SIN)

static func map_uv(body: Dictionary, uv: Vector2, turn: float) -> Vector2:
	var r := radius(body,1.0-uv.y)
	var theta := (uv.x-0.5)*TAU+turn
	return project(Vector3(r*sin(theta),body.h*(1.0-uv.y),r*cos(theta)))

static func edge(body: Dictionary, t: float, side: float) -> Vector2:
	return Vector2(CENTER.x+side*radius(body,t),BASE-COS*t*body.h)

static func pick(body: Dictionary, p: Vector2, turn: float, tolerance: float = 23.0) -> Dictionary:
	# 正交射线与逐段圆台求交。取最近且朝向观察者的一点，防止从瓶口画穿到背面。
	var x := p.x-CENTER.x
	if absf(x)>MAX_R+tolerance:return {}
	var y0 := (BASE-p.y)/COS
	var dy: float = body.h/SECTIONS
	var best := -INF
	var t := 0.0
	for i in SECTIONS:
		var slope: float = (body.r[i+1]-body.r[i])/dy
		var a: float = body.r[i]+slope*(y0-i*dy)
		var b := slope*SIN/COS
		var det := a*a-(1-b*b)*x*x
		if det<0 or a<0:continue
		var z := (a*b+sqrt(det))/(1-b*b)
		var y := y0+z*SIN/COS
		if y<i*dy-0.001 or y>(i+1)*dy+0.001 or z<=best:continue
		best = z
		t = clampf(y/body.h,0,1)
	if best>-INF:
		return _contact(body,t,atan2(x,best),turn)
	if tolerance<=0:return {}
	# 手指挡住边缘时，允许落在轮廓外一小圈，吸附到最近的正面。
	var nearest := tolerance*tolerance
	var theta := 0.0
	var found := false
	for i in SECTIONS+1:
		var r: float = body.r[i]
		var a := asin(clampf(x/r,-0.98,0.98))
		var q := project(Vector3(r*sin(a),dy*i,r*cos(a)))
		var d := q.distance_squared_to(p)
		if d>nearest:continue
		nearest = d
		theta = a
		t = i/float(SECTIONS)
		found = true
	return _contact(body,t,theta,turn) if found else {}

static func _contact(body: Dictionary, level: float, theta: float, turn: float) -> Dictionary:
	return {"uv":Vector2(fposmod(0.5+(theta-turn)/TAU,1.0),1.0-level),"r":radius(body,level)}

static func eye(body: Dictionary, top: bool = false) -> Dictionary:
	var angle := TOP_ANGLE if top else TILT
	var toward := Vector3(0,sin(angle),cos(angle))
	var focus := Vector3(0,body.h*0.5 if top else (BASE-CENTER.y)/COS,0)
	return {"aim":Transform3D(Basis(Vector3.RIGHT,Vector3(0,cos(angle),-sin(angle)),toward),focus+1080.0*toward),
		"height":VIEW.size.y/(0.80 if top else 1.0)}
