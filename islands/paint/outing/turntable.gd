extends Node2D
## 同一个三维转台负责拉坯、灵感样品、烧制和展台。角度变化时只转节点，不重建几何和贴图。
const Clay = preload("res://paint/outing/clay.gd")
const Lathe = preload("res://paint/outing/lathe.gd")
const Paint = preload("res://paint/outing/raster.gd")
const COAT := preload("res://paint/outing/ceramic.gdshader")
const WOOD := preload("res://paint/outing/wheel.gdshader")
const SHINE := [1.0,0.18,0.57]
var _port: SubViewport
var _cam: Camera3D
var _face: Sprite2D
var _clay: MeshInstance3D
var _wheel: MeshInstance3D
var _pottery: ShaderMaterial
var _base: ShaderMaterial
var _pattern: ImageTexture
var _paint := Paint.new()
var _small := false
var _profile := {}
var _record := {}
var _top := false
var _fired := false
var _heat := -1.0
var _yaw := -1.0
var _reshape := false
var _pending := {}
var _dirty := false
var _need_upload := false
var _last_upload := 0

func mount(small: bool = false) -> void:
	if DisplayServer.get_name()=="headless" or _port!=null:return
	_small=small
	_port=SubViewport.new()
	_port.own_world_3d=true
	_port.transparent_bg=true
	_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_port.msaa_3d=Viewport.MSAA_DISABLED if small else Viewport.MSAA_2X
	add_child(_port)
	_cam=Camera3D.new()
	_cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect=Camera3D.KEEP_HEIGHT
	_cam.near=200.0
	_cam.far=2100.0
	_port.add_child(_cam)
	_cam.current=true
	_pottery=ShaderMaterial.new()
	_pottery.shader=COAT
	_base=ShaderMaterial.new()
	_base.shader=WOOD
	_clay=MeshInstance3D.new()
	_wheel=MeshInstance3D.new()
	_port.add_child(_clay)
	_port.add_child(_wheel)
	var wheel_mesh := ArrayMesh.new()
	wheel_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,Lathe.wheel(Lathe.COARSE if small else Lathe.FINE))
	_wheel.mesh=wheel_mesh
	_wheel.material_override=_base
	_clay.material_override=_pottery
	_paint.start(small)
	_pattern=ImageTexture.create_from_image(_paint.image)
	_pottery.set_shader_parameter("painted",_pattern)
	_pottery.set_shader_parameter("lip_margin",0.55/_paint.size.y)
	_face=Sprite2D.new()
	_face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_resize()
	_face.centered=true
	_face.texture=_port.get_texture()
	add_child(_face)
	visibility_changed.connect(_refresh)
	if is_inside_tree():get_viewport().size_changed.connect(_resize)

func _resize() -> void:
	var screen := DisplayServer.window_get_size()
	var density := minf(screen.x/1280.0,screen.y/720.0)
	var factor := 1.5 if density>=1.72 else (1.25 if density>=1.26 else 1.0)
	if _small:factor = 0.5 if density>1.35 else 0.375
	_port.size = Vector2i((Clay.VIEW.size*factor).round())
	_face.scale = Clay.VIEW.size/Vector2(_port.size)
	_refresh()

func _refresh() -> void:
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func place(center: Vector2, factor: float = 1.0) -> void:
	position=center
	scale=Vector2.ONE*factor

func show_piece(record: Dictionary, yaw: float, fired: bool, top: bool = false,
		heating: float = 0.0, profile: Dictionary = {}, pending: Dictionary = {}) -> void:
	if _port==null:return
	if _small and not is_same(_record,record) and _record==record:record=_record
	var body: Dictionary = profile if not profile.is_empty() else record.body
	var changed := false
	var new_body := not is_same(body,_profile)
	if new_body:
		_profile=body
		_reshape=true
		changed=true
	if top!=_top or new_body:
		_top=top
		var eye := Clay.eye(body,top)
		_cam.transform=eye.aim
		_cam.size=eye.height
		_pottery.set_shader_parameter("altitude",Clay.TOP_ANGLE if top else Clay.TILT)
		changed=true
	if not is_same(record,_record) or fired!=_fired:
		if _small and not is_same(record,_record):_face.hide()
		_record=record
		_fired=fired
		var c: Color = record.glaze
		_pottery.set_shader_parameter("glaze",Vector3(c.r,c.g,c.b))
		_pottery.set_shader_parameter("shine",SHINE[record.finish])
		_pottery.set_shader_parameter("sand",1.0 if record.finish==2 else 0.0)
		_pottery.set_shader_parameter("fired",1.0 if fired else 0.0)
		changed=true
	_pending=pending
	if absf(_heat-heating)>0.002:
		_heat=heating
		_pottery.set_shader_parameter("heat",heating)
		changed=true
	if _yaw!=yaw:
		_yaw=yaw
		_clay.rotation=Vector3(0,yaw,0)
		_wheel.rotation=Vector3(0,yaw,0)
		changed=true
	if changed:_dirty=true

func needs_frame() -> bool:
	return _port!=null and not _record.is_empty() and (_dirty or _need_upload or _reshape or not _paint.settled(_record.marks,_pending))

func waiting() -> bool:
	return _port!=null and not _record.is_empty() and not _paint.settled(_record.marks,_pending)

func flush(budget_us: int) -> void:
	# 多次触点事件汇成一帧。即使一帧内收到十几次拖动，也只建一次网格、上传一张贴图。
	if not needs_frame():return
	if _reshape:
		_clay.mesh=Lathe.make(_profile,Lathe.COARSE if _small else Lathe.FINE)
		_base.set_shader_parameter("foot",_profile.r[0])
		_reshape=false
		_dirty=true
	if _paint.sync(_record.marks,_pending,budget_us):_need_upload=true
	if _small and waiting():return
	_face.show()
	if _need_upload and (not waiting() or _last_upload==0 or Time.get_ticks_usec()-_last_upload>60000):
		_pattern.update(_paint.image)
		_last_upload=Time.get_ticks_usec()
		_need_upload=false
		_dirty=true
	if _dirty:
		_dirty=false
		_refresh()
