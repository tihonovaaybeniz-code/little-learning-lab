extends RefCounted
## 闭合旋转网格。外壁、圆唇、内壁、内底和底足都有实际顶点，UV 水平方向环绕一整圈。
const Clay = preload("res://paint/outing/clay.gd")
const FINE := 112
const COARSE := 64

static func shell(body: Dictionary) -> PackedVector4Array:
	# 每行依次保存半径、高度、釉面图纵坐标、绘画层权重。
	var rings := PackedVector4Array()
	var h: float = body.h
	for i in Clay.SECTIONS+1:
		var t := i/float(Clay.SECTIONS)
		rings.append(Vector4(body.r[i],t*h,1.0-t,1.0))
	var lip: float = body.r[-1]
	for j in range(1,9):
		var a := j*PI/8
		rings.append(Vector4(lip-0.5*Clay.WALL*(1-cos(a)),h+0.5*Clay.WALL*sin(a),0.0,maxf(0.0,1.0-j/4.0)))
	for j in range(Clay.SECTIONS-1,0,-1):
		var y := j*h/Clay.SECTIONS
		if y<19.0:break
		rings.append(Vector4(body.r[j]-Clay.WALL,y,0,0))
	var r := Clay.radius(body,16.0/h)-Clay.WALL
	rings.append(Vector4(r,16,0,0))
	rings.append(Vector4(r-2.0,12,0,0))
	rings.append(Vector4(r-6.0,10,0,0))
	rings.append(Vector4(r-12.0,10,0,0))
	return rings

static func arrays(body: Dictionary, steps: int = FINE) -> Array:
	var rings := shell(body)
	var stride := steps+1
	var total := rings.size()*stride
	var verts := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var mask := PackedVector2Array()
	var index := PackedInt32Array()
	verts.resize(total+2)
	normal.resize(total+2)
	uv.resize(total+2)
	mask.resize(total+2)
	index.resize(steps*6*rings.size())
	var e := 0
	var axes := PackedVector2Array()
	for j in stride:
		var a := TAU*(float(j)/steps-0.5)
		axes.append(Vector2(sin(a),cos(a)) if j<steps else axes[0])
	for i in rings.size():
		var row := rings[i]
		var before := rings[maxi(0,i-1)]
		var after := rings[mini(rings.size()-1,i+1)]
		var n := Vector2(after.y-before.y,before.x-after.x).normalized()
		var weight := 1.0
		if i>Clay.SECTIONS+4:weight = lerpf(0.45,0.93,pow(row.y/(body.h+4.0),1.48))
		elif i<=2:weight = 0.84+0.05*i
		for j in stride:
			var m := i*stride+j
			var axis := axes[j]
			verts[m] = Vector3(row.x*axis.x,row.y,row.x*axis.y)
			normal[m] = Vector3(n.x*axis.x,n.y,n.x*axis.y)
			uv[m] = Vector2(float(j)/steps,row.z)
			mask[m] = Vector2(row.w,weight)
			if i>0 and j>0:
				# 从外侧看顺时针。内壁的走向正好相反，不依赖双面材质来掩盖法线。
				index[e] = m-stride-1
				index[e+1] = m-1
				index[e+2] = m-stride
				index[e+3] = m-stride
				index[e+4] = m-1
				index[e+5] = m
				e += 6
	verts[total] = Vector3.ZERO
	normal[total] = Vector3.DOWN
	verts[total+1] = Vector3(0,10,0)
	normal[total+1] = Vector3.UP
	mask[total] = Vector2(0,0.60)
	mask[total+1] = Vector2(0,0.38)
	for j in steps:
		index[e] = total
		index[e+1] = j
		index[e+2] = j+1
		index[e+3] = total+1
		index[e+4] = total-stride+j+1
		index[e+5] = total-stride+j
		e += 6
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = verts
	parts[Mesh.ARRAY_NORMAL] = normal
	parts[Mesh.ARRAY_TEX_UV] = uv
	parts[Mesh.ARRAY_TEX_UV2] = mask
	parts[Mesh.ARRAY_INDEX] = index
	return parts

static func make(body: Dictionary, steps: int = FINE) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays(body,steps))
	return mesh

static func wheel(steps: int = FINE) -> Array:
	# 陶轮靠近外缘微微鼓起，左右拨动时侧面的青瓷珠和木纹都随之旋转。
	var rim := PackedVector2Array([Vector2(208,-23),Vector2(216,-21),Vector2(220,-16),
		Vector2(220,-7),Vector2(217,-3),Vector2(210,-0.5),Vector2(198,-0.5)])
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in rim.size():
		var tangent := rim[mini(i+1,rim.size()-1)]-rim[maxi(i-1,0)]
		var n := Vector2(tangent.y,-tangent.x).normalized()
		for k in steps:
			var a := TAU*k/steps
			vertices.append(Vector3(rim[i].x*sin(a),rim[i].y,rim[i].x*cos(a)))
			normals.append(Vector3(n.x*sin(a),n.y,n.x*cos(a)))
			if i==0:continue
			var here := i*steps+k
			var next := i*steps+(k+1)%steps
			indices.append_array(PackedInt32Array([here-steps,here,next-steps,next-steps,here,next]))
	var center := vertices.size()
	vertices.append(Vector3(0,-0.5,0))
	normals.append(Vector3.UP)
	for k in steps:
		indices.append_array(PackedInt32Array([center,center-steps+(k+1)%steps,center-steps+k]))
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = vertices
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_INDEX] = indices
	return parts
