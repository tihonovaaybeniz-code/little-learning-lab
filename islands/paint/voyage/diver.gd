extends RefCounted
## 一个可复用的游泳伙伴包含实体和地面软影。笔迹没有变化就只更新姿态和光照参数。
const Layer = preload("res://paint/voyage/ink.gd")
const Pigment = preload("res://paint/pigment.gd")
const Water = preload("res://paint/voyage/water.gd")
const Reef = preload("res://paint/voyage/reef.gd")
const COAT = preload("res://paint/voyage/pearl.gdshader")
const POOL = preload("res://paint/voyage/shade.gdshader")
var figure := MeshInstance3D.new()
var shade := MeshInstance3D.new()
var skin := ShaderMaterial.new()
var plane := ShaderMaterial.new()
var layer := Layer.new()
var bitmap: ImageTexture
var small := false
var identity := -1
var coat := -1
var waiting := false
var _marks := []
var _changed := false
var _wave := -1.0
var _blink := -1.0
var _nibble := -1.0
var _water := -2
var _amount := -1.0

static func disc() -> ArrayMesh:
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-1,1,0),Vector3(1,1,0),Vector3(1,-1,0),Vector3(-1,-1,0)])
	parts[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	parts[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	return mesh

func mount(port: SubViewport, shadow: ArrayMesh, tiny: bool) -> void:
	small=tiny
	skin.shader=COAT
	plane.shader=POOL
	figure.material_override=skin
	figure.extra_cull_margin=95
	shade.mesh=shadow
	shade.material_override=plane
	port.add_child(figure)
	port.add_child(shade)
	hide()

func hide() -> void:
	figure.hide()
	shade.hide()

# 伙伴在海中只换姿态，复用画过的纹理。切回曾经隐藏过的槽也要恢复实体与投影。
func ready_for(work: Dictionary, pending: Dictionary) -> bool:
	if waiting or identity!=work.kind or coat!=work.coat or not is_same(_marks,work.marks):return false
	if not layer.settled(_marks,pending):return false
	if not figure.visible:
		figure.show()
		shade.show()
	return true

func set_form(mesh: ArrayMesh, work: Dictionary, pending: Dictionary, end_us: int) -> bool:
	if work.kind!=identity:
		figure.mesh=mesh
		identity=work.kind
		layer.start(identity,small)
		bitmap=ImageTexture.create_from_image(layer.image)
		skin.set_shader_parameter("painted",bitmap)
		skin.set_shader_parameter("species",float(identity))
		waiting=true
		_changed=false
		_marks=[]
	if coat!=work.coat:
		coat=work.coat
		var color: Color=Pigment.PALETTE[coat]
		skin.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
	var marks: Array=work.marks
	if not is_same(_marks,marks):
		# 切换画册时先挡住上一幅画；工作台上的连续笔画可以逐笔显示。
		if marks.is_empty() or _marks.is_empty() or not is_same(marks[0],_marks[0]):waiting=true
		_marks=marks
	var budget := end_us-Time.get_ticks_usec()
	var ready := layer.settled(marks,pending)
	# 首次建立网格即使已经用完补绘预算，也能立刻确认空画布。
	if not ready and (budget>0 or (marks.is_empty() and pending.is_empty())):
		if layer.sync(marks,pending,maxi(1,budget)):_changed=true
		ready=layer.settled(marks,pending)
	if ready:waiting=false
	if not waiting and _changed:
		bitmap.update(layer.image)
		_changed=false
	figure.visible=not waiting
	shade.visible=not waiting
	return not ready

func pose(transform: Transform3D, wave: float, beat: float, blink: float, nibble: float,
		tide: float, water: int = -1, side: bool = false) -> void:
	figure.transform=transform
	if _wave!=wave:
		_wave=wave
		skin.set_shader_parameter("strength",wave)
	if _blink!=blink:
		_blink=blink
		skin.set_shader_parameter("blink",blink)
	if _nibble!=nibble:
		_nibble=nibble
		skin.set_shader_parameter("nibble",nibble)
	if wave!=0.0:skin.set_shader_parameter("beat",beat)
	if water>=0:skin.set_shader_parameter("tide",tide)
	if _water!=water:
		_water=water
		skin.set_shader_parameter("wet",1.0 if water>=0 else 0.0)
		if water>=0:
			var tone: Color=Reef.WATER[water]
			skin.set_shader_parameter("water_color",Vector3(tone.r,tone.g,tone.b))
		else:skin.set_shader_parameter("depth_mix",0.0)
	var p := Water.projected(transform.origin)
	var size := transform.basis.x.length()
	var width := 258.0*size
	var amount := 0.21
	var floor_y := 556.0
	var z := -372.0
	if water>=0:
		var depth := clampf((160.0-transform.origin.z)/350.0,0,1)
		skin.set_shader_parameter("depth_mix",0.18*depth)
		floor_y=569.0-19.0*depth
		amount=lerpf(0.045,0.26,smoothstep(279.0,538.0,p.y))
		width*=1.16
		z=-157.0
	else:
		if side:floor_y=p.y+size*198
	shade.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(width,maxf(12.0,width*0.117),1.0)),Water.stage_at(Vector2(p.x+7,floor_y),z))
	if _amount!=amount:
		_amount=amount
		plane.set_shader_parameter("amount",amount)
