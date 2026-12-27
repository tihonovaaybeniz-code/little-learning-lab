extends RefCounted
## 按书心建立坐标。纸面的 1 个单位对应阅读器的 1 个设计像素，厚度沿 +Z 朝向孩子。
const CENTER := Vector2(640,310)
const LENS := 18000.0
var points := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var indices := PackedInt32Array()

static func at(x:float,y:float,z:float) -> Vector3:
	return Vector3(x-CENTER.x,CENTER.y-y,z)

static func screen(p:Vector3) -> Vector2:
	return CENTER+Vector2(p.x,-p.y)*(LENS/(LENS-p.z))

static func dye(value:int) -> Color:
	return Color.hex((value<<8)|255)

func add(p:Vector3,c:Color,coord:=Vector2.ZERO) -> int:
	var i := points.size()
	points.append(p)
	colors.append(c)
	uv.append(coord)
	return i

func tri(a:int,b:int,c:int) -> void:
	indices.append(a)
	indices.append(b)
	indices.append(c)

func quad(a:int,b:int,c:int,d:int) -> void:
	tri(a,b,c)
	tri(a,c,d)

func seam(a:int,b:int,stride:int,loop:bool=false) -> void:
	for i in (stride if loop else stride-1):
		var j := (i+1)%stride
		quad(a+i,a+j,b+j,b+i)

func cap(first:int,count:int,p:Vector3,c:Color) -> void:
	var center := add(p,c)
	for j in count:
		tri(first+j,first+(j+1)%count,center)

func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

static func attach(parent:Node,shape:Mesh,shader:Shader) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var paint := ShaderMaterial.new()
	paint.shader = shader
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = paint
	node.mesh = shape
	parent.add_child(node)
	return node
