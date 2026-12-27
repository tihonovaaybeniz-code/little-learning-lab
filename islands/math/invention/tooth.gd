extends RefCounted
## 直齿轮的轮缘是有内孔和圆边的一体模型。齿面按同一模数与 25 度压力角取渐开线。
## 小圆角只向材料内退，轮齿真实伸入相邻齿槽，用整圈轮缘替代相互穿插的方块。
const Train=preload("res://math/invention/train.gd")
const PRESSURE:=25.0*PI/180.0
const THICK:=11.0
const BORE:=.59
# 在节圆上给单个齿留千分之二个设计单位，消除浮点量化让两齿尖相交的毛刺。
const RELIEF:=.002

static func _flank(kind:int,r:float) -> float:
	var radius:float=Train.RADII[kind]
	var a:=acos(clampf(radius*cos(PRESSURE)/r,-1,1))
	return (PI*.5-RELIEF/Train.MODULE)/Train.TEETH[kind]+tan(PRESSURE)-PRESSURE-tan(a)+a

static func contact_ratio(a:int,b:int) -> float:
	var length:=0.0
	for size in [a,b]:
		var r:float=Train.RADII[size]
		var tip:=r+Train.ADDENDUM-.54
		length+=sqrt(tip*tip-pow(r*cos(PRESSURE),2))-r*sin(PRESSURE)
	return length/(PI*Train.MODULE*cos(PRESSURE))

static func outline(kind:int) -> PackedVector2Array:
	var radius:float=Train.RADII[kind]
	var root:=radius-Train.DEDENDUM
	var tip:=radius+Train.ADDENDUM
	var low:=maxf(root+.64,radius*cos(PRESSURE))
	var width:=_flank(kind,tip)
	var base_width:=_flank(kind,low)
	var step:float=TAU/Train.TEETH[kind]
	# 先描半只齿。两侧镜像；节圆保留精确采样点，齿根有让位，齿顶磨圆。
	var half:=[Vector2(0,tip),Vector2(width-.56/tip,tip),Vector2(width-.12/tip,tip-.16)]
	for i in 4:
		var r:=lerpf(tip-.54,radius,i/3.0)
		half.append(Vector2(_flank(kind,r),r))
	for i in range(1,5):
		var r:=lerpf(radius,low,i*.25)
		half.append(Vector2(_flank(kind,r),r))
	if low>root+.75:
		base_width+=.18/root
		half.append(Vector2(base_width,root+.64))
	half.append(Vector2(base_width+.14/root,root+.15))
	half.append(Vector2(base_width+.58/root,root))
	var ring:=PackedVector2Array()
	for tooth in Train.TEETH[kind]:
		var a:float=tooth*step
		ring.append(Vector2.from_angle(a-step*.5)*root)
		for j in range(half.size()-1,0,-1):ring.append(Vector2.from_angle(a-half[j].x)*half[j].y)
		for p in half:ring.append(Vector2.from_angle(a+p.x)*p.y)
	return ring

static func model(kind:int) -> Array:
	var ring:=outline(kind)
	var count:=ring.size()
	var inner:float=Train.RADII[kind]*BORE
	# 从后侧内壁起，沿后面、外缘、前倒角、孔壁扫回起点。
	# 正数半径从孔壁向外量，负数从齿廓向内量，零约定为原始齿廓。
	var sections:=[
		Vector4(1.3,-THICK,-.58,-.82),Vector4(-.95,-THICK,.4,-.92),
		Vector4(0,-8.8,1,0),Vector4(0,8.8,1,0),
		Vector4(-.22,10.25,.84,.54),Vector4(-.73,10.83,.42,.91),
		Vector4(-1.34,THICK,0,1),Vector4(1.95,THICK,0,1),
		Vector4(.54,10.45,-.7,.7),Vector4(.01,9.1,-1,0),Vector4(.01,-9.5,-1,0)
	]
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var faces:=PackedInt32Array()
	var total:=count*sections.size()
	vertices.resize(total)
	normals.resize(total)
	faces.resize(total*6)
	for j in count:
		var p:=ring[j]
		var radial:=p.normalized()
		var t:=((p-ring[posmod(j-1,count)]).normalized()+(ring[(j+1)%count]-p).normalized()).normalized()
		var side:=Vector2(t.y,-t.x)
		for i in sections.size():
			var band:Vector4=sections[i]
			var q:=p+radial*band.x if band.x<=0 else radial*(inner+band.x)
			var normal:=side if band.x<=0 else radial
			var a:=i*count+j
			var b:=i*count+(j+1)%count
			var c:=(a+count)%total
			var d:=(b+count)%total
			vertices[a]=Vector3(q.x,q.y,band.y)
			normals[a]=Vector3(normal.x*band.z,normal.y*band.z,band.w).normalized()
			# Godot 正面按顺时针定义，内孔也有独立的向内法线。
			faces[a*6]=a
			faces[a*6+1]=c
			faces[a*6+2]=b
			faces[a*6+3]=b
			faces[a*6+4]=c
			faces[a*6+5]=d
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=faces
	return data

static func mold(kind:int) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,model(kind))
	return mesh
