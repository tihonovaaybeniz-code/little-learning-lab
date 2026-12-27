extends RefCounted
## 沿真实笔画扫出圆润的滑槽。直线只用头尾两个截面，急拐处用圆端衔接，不铺成数百个独立节点。
const Rails=preload("res://math/warmup/rails.gd")
const Clay=preload("res://islets/pottery.gd")
const STEPS:=[0.0,.62,.86,.96,1.0]
const HEIGHT:=[1.0,.98,.84,.52,0.0]
const SLOPE:=[0.0,.05,.26,.68,.98]
const SIDES:=28
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var triangles:=PackedInt32Array()
var radius:float
var depth:float

func _add(p:Vector2,normal:Vector2,ring:int) -> void:
	var v:Vector2=p+normal*radius*STEPS[ring]
	vertices.append(Vector3(v.x,v.y,depth*HEIGHT[ring]))
	var f:float=SLOPE[ring]
	normals.append(Vector3(normal.x*f,normal.y*f,sqrt(1-f*f)))

func _face(a:int,b:int,c:int) -> void:
	triangles.append(a)
	triangles.append(b)
	triangles.append(c)

func _round_end(p:Vector2) -> void:
	var mid:=vertices.size()
	_add(p,Vector2.ZERO,0)
	for ring in range(1,STEPS.size()):
		var offset:=vertices.size()
		for j in SIDES:
			_add(p,Vector2.from_angle(TAU*j/SIDES),ring)
			var a:=offset+j
			var b:=offset+(j+1)%SIDES
			if ring==1:_face(mid,b,a)
			else:
				_face(a-SIDES,b-SIDES,a)
				_face(b-SIDES,b,a)

func _slice(p:Vector2,tangent:Vector2,merge:bool) -> void:
	var normal:=Vector2(-tangent.y,tangent.x)
	var origin:=vertices.size()
	var width:=STEPS.size()*2-1
	for j in range(1-STEPS.size(),STEPS.size()):
		_add(p,normal*signi(j),absi(j))
	if not merge:return
	for j in range(width-1):
		var a:=origin+j
		_face(a-width,a-width+1,a)
		_face(a-width+1,a+1,a)

static func _xy(p:Vector2) -> Vector2:
	return Vector2(p.x-Clay.FOCUS.x,Clay.FOCUS.y-p.y)

func _sweep(stroke:Rails.Stroke) -> void:
	var last:=stroke.path.size()-1
	for i in stroke.path.size():
		var p:=_xy(stroke.path[i])
		var before:=(_xy(stroke.path[i])-_xy(stroke.path[i-1])).normalized() if i>0 else Vector2.ZERO
		var after:=(_xy(stroke.path[i+1])-p).normalized() if i<last else Vector2.ZERO
		if stroke.closed and (i==0 or i==last):
			before=(p-_xy(stroke.path[last-1])).normalized()
			after=(_xy(stroke.path[1])-p).normalized()
		if before.dot(after)<.78:
			if i>0:_slice(p,before,true)
			_round_end(p)
			if i<last:_slice(p,after,false)
		else:_slice(p,(before+after).normalized(),i>0)

func build(track:Rails,r:float,h:float) -> ArrayMesh:
	radius=r
	depth=h
	for stroke in track.strokes:_sweep(stroke)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
