extends RefCounted
## 以画板坐标雕出封闭的三维软体。每一截有自己的宽度、厚度和朝向。
## 画笔命中、示范笔尖和表面 UV 都从同一条母线产生，不维护另一套裁剪图。
const SIZE := Vector2(768,448)
const HALF := SIZE*0.5
const STILL := 0
const FIN := 1
const TENDRIL := 2
const LEG := 3
const PINCER := 4
const EYELID := 5
const SMILE := 6
const LANTERN := 7
const LEAF := 8
const SPARK := 9

var build_mesh := true
var small := false
var collect := true
var species := 0
var parts := []
var safe_eyes := []
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var joints := PackedVector2Array()
var paint := PackedColorArray()
var tri := PackedInt32Array()
var hinge := 0.0
var slope := Vector2.ZERO
var anchor := Vector2.ZERO
var _circle := {}

static func texture_at(p: Vector2) -> Vector2:
	return (p+HALF)/SIZE

static func point_at(t: Vector2) -> Vector2:
	return t*SIZE-HALF

static func paintable(hex: int, dye: float = 1.0) -> Color:
	# 顶点的透明通道存底色混合量。零表示独立的小眼睛等固定部件。
	return Color(Color.hex((hex<<8)|255),dye)

func _point(p: Vector2, z: float, color: Color, k: int, w: float) -> void:
	vertices.append(Vector3(p.x,-p.y,z+slope.dot(p-anchor)))
	normals.append(Vector3.ZERO)
	uv.append(texture_at(p))
	joints.append(Vector2(k,hinge if k in [EYELID,SMILE] else w))
	paint.append(color)

func _triangle(a: int, b: int, c: int) -> void:
	# 正面顺时针。按面积累加面法线，末尾再归一化，让整个截面连续吃光。
	var n := (vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
	normals[a]+=n
	normals[b]+=n
	normals[c]+=n
	tri.append(a)
	tri.append(b)
	tri.append(c)

func _join(row: int, previous: int, sides: int, first: bool, last: bool) -> void:
	for j in sides:
		var next := (j+1)%sides
		if first:
			_triangle(previous,row+j,row+next)
		elif last:
			_triangle(previous+j,row,previous+next)
		else:
			_triangle(previous+j,row+j,previous+next)
			_triangle(previous+next,row+j,row+next)

func _lathe(samples: PackedVector4Array, z: float, color: Color, joint: int, sides: int) -> void:
	var record := collect and color.a>0.01
	if not (build_mesh or record):return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var last := samples.size()-1
	var circle := PackedVector2Array()
	if build_mesh:
		if not _circle.has(sides):
			for j in sides:circle.append(Vector2.from_angle(TAU*j/sides))
			_circle[sides]=circle
		circle=_circle[sides]
	var prev := -1
	for i in samples.size():
		var a := samples[maxi(i-1,0)]
		var b := samples[mini(i+1,last)]
		var side := Vector2(b.y-a.y,a.x-b.x).normalized()
		var v := samples[i]
		var c := Vector2(v.x,v.y)
		var span := side*v.z
		if record:
			left.append(c+span)
			if i>0 and i<last:right.append(c-span)
		if not build_mesh:continue
		var row := vertices.size()
		var u := float(i)/last
		if i==0 or i==last:_point(c,z,color,joint,u)
		else:
			for w in circle:
				_point(c+span*w.x,z+v.w*w.y,color,joint,u)
		if i>0:_join(row,prev,sides,i==1,i==last)
		prev=row
	if record:
		right.reverse()
		left.append_array(right)
		var bounds := Rect2(left[0],Vector2.ZERO)
		for p in left:bounds=bounds.expand(p)
		parts.append({"outline":left,"bounds":bounds.grow(0.01),"curve":samples,"z":z})

func oval(x: float, y: float, rx: float, ry: float, depth: float, color: Color,
		z: float = 0.0, angle: float = 0.0, joint: int = STILL, detail: int = 16) -> void:
	if not build_mesh and (not collect or color.a<=0.01):return
	var c := Vector2(x,y)
	var tangent := Vector2.from_angle(angle)*rx
	var steps := maxi(5,roundi(detail*(0.58 if small else 1.0)))
	var sides := 4*maxi(2,roundi(steps*0.375))
	var samples := PackedVector4Array()
	for i in steps+1:
		var a := PI*i/steps
		var p := c-tangent*cos(a)
		var r := sin(a) if i>0 and i<steps else 0.0
		samples.append(Vector4(p.x,p.y,ry*r,depth*r))
	_lathe(samples,z,color,joint,sides)

func tube(line: Array, color: Color, z: float = 0.0, joint: int = STILL, detail: int = 4, sides: int = 16) -> void:
	if not build_mesh and (not collect or color.a<=0.01):return
	# 控制点的后两个值为正面半宽、前后半厚。起点和终点共用各自的封口顶点。
	var p := PackedVector2Array()
	var r := PackedVector2Array()
	for q in line:
		p.append(Vector2(q[0],q[1]))
		r.append(Vector2(q[2],q[3]))
	var steps := maxi(2,ceili(detail*0.53)) if small else detail
	var samples := PackedVector4Array()
	for i in p.size()-1:
		var a := maxi(i-1,0)
		var b := mini(i+2,p.size()-1)
		for j in steps:
			var t := float(j)/steps
			var c := p[i].cubic_interpolate(p[i+1],p[a],p[b],t)
			var wh := r[i].cubic_interpolate(r[i+1],r[a],r[b],t)
			samples.append(Vector4(c.x,c.y,maxf(wh.x,0.1),maxf(wh.y,0.1)))
	samples[0]=Vector4(p[0].x,p[0].y,0,0)
	samples.append(Vector4(p[-1].x,p[-1].y,0,0))
	_lathe(samples,z,color,joint,maxi(8,4*roundi(sides*0.15)) if small else sides)

func arrays() -> Array:
	for i in normals.size():normals[i]=normals[i].normalized()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX]=vertices
	out[Mesh.ARRAY_NORMAL]=normals
	out[Mesh.ARRAY_COLOR]=paint
	out[Mesh.ARRAY_TEX_UV]=uv
	out[Mesh.ARRAY_TEX_UV2]=joints
	out[Mesh.ARRAY_INDEX]=tri
	return out

func bake() -> ArrayMesh:
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays())
	return surface

func skin(p: Vector2) -> float:
	# 用截面的半椭圆求贴近皮肤的深度。眼珠、嘴角贴着曲面，转身时不会悬在半空。
	var high := -2048.0
	for part in parts:
		if not part.bounds.has_point(p):continue
		var curve: PackedVector4Array = part.curve
		for i in range(1,curve.size()):
			var a := curve[i-1]
			var b := curve[i]
			var axis := Vector2(b.x-a.x,b.y-a.y)
			var start := Vector2(a.x,a.y)
			var t := (p-start).dot(axis)/maxf(0.001,axis.length_squared())
			if t< -0.06 or t>1.06:continue
			var wh := a.lerp(b,clampf(t,0.0,1.0))
			if wh.z<0.01:continue
			var span := p.distance_squared_to(start+axis*t)/(wh.z*wh.z)
			if span<=1.0:high=maxf(high,part.z+wh.w*sqrt(1.0-span))
	return high

func tangent(p: Vector2) -> float:
	anchor=p
	var z := skin(p)
	var x := skin(p+Vector2(3,0))-skin(p-Vector2(3,0))
	var y := skin(p+Vector2(0,3))-skin(p-Vector2(0,3))
	slope=Vector2(clampf(x/6.0,-1,1),clampf(y/6.0,-1,1))
	return z

func covers(p: Vector2) -> bool:
	for part in parts:
		if part.bounds.has_point(p) and Geometry2D.is_point_in_polygon(p,part.outline):return true
	return false

func pick(p: Vector2, tolerance: float = 0.0, guard_eye: bool = false) -> Vector2:
	# 轻点正好落在眼睛上时，将第一颗彩点让到眼眶边。连续拖线仍原样穿过，眼睛叠在上层。
	if guard_eye:
		for eye in safe_eyes:
			var c := Vector2(eye.x,eye.y)
			if p.distance_squared_to(c)<eye.z*eye.z:
				var d := (p-c).normalized()
				if d==Vector2.ZERO:d=Vector2.DOWN
				var near: Vector2 = c+d*eye.z
				if covers(near):return near
	if covers(p):return p
	if tolerance<=0.0:return Vector2.INF
	var best := Vector2.INF
	var dist := tolerance*tolerance
	for part in parts:
		if not part.bounds.grow(tolerance).has_point(p):continue
		var points: PackedVector2Array = part.outline
		var prev := points[-1]
		for q in points:
			var point := Geometry2D.get_closest_point_to_segment(p,q,prev)
			var d := point.distance_squared_to(p)
			if d<=dist:
				dist=d
				best=point
			prev=q
	return best
