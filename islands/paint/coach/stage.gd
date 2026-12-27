extends Node2D
## 两件实物共用正交场景，小画笔单独占用一块小纹理。手势只改变前景笔迹和画笔位置，
## 不重复生成三维物件或贴图。换位和从后台恢复时才需要重绘静物。
const Table = preload("res://paint/coach/table.gd")
const Play = preload("res://paint/coach/play.gd")
const Toys = preload("res://paint/coach/toys.gd")
const METAL = preload("res://paint/duet/metal.gdshader")
const FRAME := Rect2(24,102,1232,462)
const PEN := Rect2(-39,-128,78,136)
var _world: SubViewport
var _stylus: SubViewport
var _material: ShaderMaterial
var _parts:=[]
var _pair:=[]
var _running:=false
var brush: Texture2D
var play:=Play.new()

func _port(frame: Rect2) -> SubViewport:
	var port:=SubViewport.new()
	port.own_world_3d=true
	port.size=Vector2i(frame.size)
	port.transparent_bg=true
	port.msaa_3d=Viewport.MSAA_2X
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=frame.size.y
	camera.position=Vector3(0,0,960)
	camera.near=200
	camera.far=1800
	port.add_child(camera)
	camera.current=true
	return port

func _part(port: SubViewport,mesh: ArrayMesh) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.material_override=_material
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	port.add_child(piece)
	return piece

func _mount() -> void:
	_material=ShaderMaterial.new()
	_material.shader=METAL
	_world=_port(FRAME)
	_stylus=_port(PEN)
	var pen:=_part(_stylus,Toys.new().brush().mesh())
	pen.position=Vector3(0,PEN.get_center().y,0)
	brush=_stylus.get_texture()
	var face:=Sprite2D.new()
	face.position=FRAME.get_center()
	face.texture=_world.get_texture()
	face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(face)
	visibility_changed.connect(refresh)
	get_viewport().size_changed.connect(refresh)

func set_pair(toys: Array) -> void:
	if DisplayServer.get_name()=="headless":return
	_running=true
	if _world==null:_mount()
	if _parts.is_empty():
		for toy in toys:_parts.append(_part(_world,Toys.new().make(toy).mesh()))
	elif _pair[0]/2!=toys[0]/2:
		for side in 2:_parts[side].mesh=Toys.new().make(toys[side]).mesh()
	elif _pair[0]!=toys[0]:_parts.reverse()
	_pair=toys.duplicate()
	for side in 2:
		_parts[side].position=Vector3(Table.CENTERS[side].x-FRAME.get_center().x,0,0)
	refresh()
	queue_redraw()

func refresh() -> void:
	if not _running or not is_visible_in_tree():return
	_world.render_target_update_mode=SubViewport.UPDATE_ONCE
	_stylus.render_target_update_mode=SubViewport.UPDATE_ONCE

func pose() -> void:
	if not _running:return
	var pose_: Transform3D=play.transform
	pose_.origin+=Vector3(Table.CENTERS[1].x-FRAME.get_center().x,0,0)
	_parts[1].transform=pose_
	_world.render_target_update_mode=SubViewport.UPDATE_ONCE

func settle() -> void:
	if not play.active:return
	play.reset()
	pose()

func stop() -> void:
	_running=false
	if _world!=null:
		_world.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_stylus.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_RESUMED:refresh()

func _draw() -> void:
	if not _running:return
	for center in Table.CENTERS:
		var base: Vector2=center+Vector2(2,186)
		draw_set_transform(base,0,Vector2(1,.145))
		for i in 5:draw_circle(Vector2.ZERO,254-i*22,Color("#4722380d"))
		draw_set_transform(base,0,Vector2.ONE)
		draw_circle(Vector2(0,-22),38,Toys.Copper)
		draw_set_transform(base+Vector2(0,8),0,Vector2(1,.145))
		draw_circle(Vector2.ZERO,186,Toys.Wood)
		draw_set_transform(base,0,Vector2(1,.145))
		draw_circle(Vector2.ZERO,186,Toys.Sun)
		draw_circle(Vector2.ZERO,176,Toys.Milk)
	draw_set_transform(Vector2.ZERO)
