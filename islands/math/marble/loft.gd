extends RefCounted
## 沿下坡的同一条中心线扫出弧形滑槽。内槽与圆润外壳共用边界，以便每种形状批量复用。
const Track=preload("res://math/marble/track.gd")
const PROFILE:=[
	Vector2(-34,-9),Vector2(-34,7),Vector2(-33,12),Vector2(-31,15),Vector2(-28,16),Vector2(-25,15),
	Vector2(-22,12),Vector2(-19,7),Vector2(-15,3.6),Vector2(-11,1.7),Vector2(-5,.29),Vector2(0,0),
	Vector2(5,.29),Vector2(11,1.7),Vector2(15,3.6),Vector2(19,7),Vector2(22,12),Vector2(25,15),
	Vector2(28,16),Vector2(31,15),Vector2(33,12),Vector2(34,7),Vector2(34,-9),
	Vector2(33,-14),Vector2(31,-17),Vector2(26,-19),Vector2(0,-19),Vector2(-26,-19),Vector2(-31,-17),Vector2(-33,-14),
]
const LEAD:=5
var meshes:={}
var pieces:={}
var gates:={}
var current:={}

static func sample(lane:int,lining:bool) -> Dictionary:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var faces:=PackedInt32Array()
	var steps:=18 if lane in [3,4] else 1
	var initial:=5 if lining else 17
	var count:=13 if lining else PROFILE.size()-11
	for j in steps+1:
		var u:=float(j)/steps
		var frame:=Track.frame(1,.5+.5*u) if lane==LEAD else Track.frame(lane,u)
		for i in count:
			var k:=(i+initial)%PROFILE.size()
			var p:Vector2=PROFILE[k]
			var before:Vector2=PROFILE[posmod(k-1,PROFILE.size())]
			var after:Vector2=PROFILE[(k+1)%PROFILE.size()]
			var side:Vector2=(p-before).normalized()+(after-p).normalized()
			var normal:=Vector3(0,side.x,-side.y).normalized()
			vertices.append(frame*Vector3(0,p.y,p.x))
			normals.append(frame.basis*normal)
			if j>0 and i>0:
				var a:=(j-1)*count+i-1
				faces.append_array(PackedInt32Array([a,a+count,a+1,a+1,a+count,a+count+1]))
	return {"v":vertices,"n":normals,"f":faces}

func _mesh(id:int) -> ArrayMesh:
	if meshes.has(id):return meshes[id]
	var data:=sample(id>>1,(id&1)==1)
	var mesh:=ArrayMesh.new()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=data.v
	arrays[Mesh.ARRAY_NORMAL]=data.n
	arrays[Mesh.ARRAY_INDEX]=data.f
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	meshes[id]=mesh
	return mesh

func reset() -> void:
	pieces.clear()
	gates.clear()
	current.clear()

func add(lane:int,origin:Vector3,color:int,lining:int,gate:int=-1,output:int=-1) -> void:
	for i in 2:
		var key:=lane*2+i
		if not pieces.has(key):pieces[key]=[]
		var tint:=Color.hex(((lining if i==1 else color)<<8)|255)
		tint.a=.54 if i==1 else .71
		pieces[key].append([Transform3D(Basis.IDENTITY,origin),tint,gate,output])

func mount(parent:Node,material:ShaderMaterial) -> void:
	for key in pieces:
		var parts:Array=pieces[key]
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=_mesh(key)
		batch.instance_count=parts.size()
		for i in parts.size():
			var item:Array=parts[i]
			batch.set_instance_transform(i,item[0])
			batch.set_instance_custom_data(i,item[1])
			if item[2]>=0:
				if not gates.has(item[2]):gates[item[2]]=[]
				gates[item[2]].append([batch,i,item[0],item[3]])
		var instance:=MultiMeshInstance3D.new()
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.material_override=material
		instance.multimesh=batch
		parent.add_child(instance)

# 每个机关预先装好两条真轨道。未接通的分支放在相机之外，只切换实例，不逐帧生成网格。
func select(k:int,output:int) -> bool:
	if not gates.has(k) or current.get(k,-1)==output:return false
	current[k]=output
	for part in gates[k]:
		var t:Transform3D=part[2]
		if output!=part[3]:t.origin.y-=3600
		part[0].set_instance_transform(part[1],t)
	return true
