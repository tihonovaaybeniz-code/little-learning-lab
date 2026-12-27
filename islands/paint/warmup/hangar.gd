extends Node2D
## 小飞机和风门共用一扇透明正交视口。重复使用同一组网格，停手后让视口休息。
const Route := preload("res://paint/warmup/route.gd")
const Craft := preload("res://paint/warmup/craft.gd")
const METAL := preload("res://paint/duet/metal.gdshader")
const SPACE := Rect2(0,96,1280,496)
var port: SubViewport
var face: Sprite2D
var toy: MeshInstance3D
var rings: Array[MeshInstance3D] = []
var _metal := ShaderMaterial.new()
var _cache := {}
var _queued := false
var _slow := false
var _missed := 0
var _lag := 0.0
var _signature := []
var _gate_state := []

func _piece() -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=_metal
	port.add_child(node)
	return node

func _mesh(key:int) -> ArrayMesh:
	if not _cache.has(key):
		if key<4:_cache[key]=Craft.glider(key).mesh()
		elif key<8:_cache[key]=Craft.bloom(key-4).mesh()
		else:_cache[key]=Craft.hoop(key>=10,key%2==1).mesh()
	return _cache[key]

func mount() -> void:
	if port!=null or DisplayServer.get_name()=="headless":return
	port=SubViewport.new()
	port.transparent_bg=true
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=SPACE.size.y
	camera.position=Vector3(0,0,780)
	camera.near=140
	camera.far=1550
	port.add_child(camera)
	camera.current=true
	face=Sprite2D.new()
	face.texture=port.get_texture()
	face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	face.position=SPACE.get_center()
	add_child(face)
	_metal.shader=METAL
	_metal.set_shader_parameter("lit",0.42)
	toy=_piece()
	for i in Route.MAX_GATES:rings.append(_piece())
	get_viewport().size_changed.connect(_resize)
	visibility_changed.connect(_invalidate)
	_resize()

func _invalidate() -> void:
	_signature.clear()
	_queued=true

func _resize() -> void:
	if port==null:return
	var size:=DisplayServer.window_get_size()
	var ratio:=minf(size.x/1280.0,size.y/720.0)
	var k:=0.75 if _slow else (0.87 if ratio<0.88 else 1.0)
	port.size=Vector2i((SPACE.size*k).round())
	face.scale=SPACE.size/Vector2(port.size)
	_invalidate()

static func at(p:Vector2,z:float) -> Vector3:
	return Vector3(p.x-SPACE.get_center().x,SPACE.get_center().y-p.y,z)

static func pose(p:Vector2,turn:float,bank:float,grab:bool) -> Transform3D:
	var axes:=Basis(Vector3.BACK,-turn)*Basis(Vector3.RIGHT,-0.29+bank)*Basis(Vector3.UP,0.115)
	return Transform3D(axes.scaled(Vector3.ONE*(0.94 if grab else 1.0)),at(p,112.0))

func _gates(route:Route,passed:int,watching:bool) -> void:
	var signature:=[route,passed,watching]
	if _gate_state==signature:return
	_gate_state=signature
	for i in rings.size():
		var ring:=rings[i]
		ring.visible=i<route.gates.size() and (not watching or i<=passed)
		if not ring.visible:continue
		var front:=i==passed
		if not front:
			# 交叉航线只让最近的门站出来，远处的门和已经开过的花不会盖住它。
			for j in range(passed,mini(route.gates.size(),i if i>passed else passed+1)):
				if route.gates[i].distance_to(route.gates[j])<79.0:
					ring.visible=false
					break
		if not ring.visible:continue
		var kind:=4+i%4 if i<passed else (10 if front else 8)+int(i==route.gates.size()-1)
		ring.mesh=_mesh(kind)
		var tilt:=Basis(Vector3.LEFT,0.22)*Basis(Vector3.UP,-0.14)
		if i<passed:tilt=tilt*Basis(Vector3.BACK,i*0.73)
		var size:=0.87 if front and route.reach[i]<61.0 else 1.0
		ring.transform=Transform3D(tilt.scaled(Vector3.ONE*size),at(route.gates[i],35.0 if front else 0.0))

func sync(g) -> void:
	if port==null:return
	visible=g.mode!="chart"
	if not visible:
		pause()
		return
	var route:Route=g.current().route
	var brush:int=g.film.page.strokes[g.film.index].brush if g.mode=="watch" else g.book.brush
	var pose_now:=pose(g.head(),g.turn,g.bank,g.drawing())
	var state:=[pose_now,brush,route,g.passed(),g.mode=="watch"]
	if _signature==state:return
	_signature=state
	toy.mesh=_mesh(brush)
	toy.transform=pose_now
	_gates(route,g.passed(),g.mode=="watch")
	_queued=true

func tick(dt:float) -> void:
	if port==null or not _queued or not is_visible_in_tree():return
	_lag+=dt
	if not _slow:
		_missed=clampi(_missed+(2 if dt>0.041 else -1),0,22)
		if _missed>=18:
			_slow=true
			port.msaa_3d=Viewport.MSAA_DISABLED
			_resize()
	if _slow and _lag<0.033:return
	_lag=0.0
	_queued=false
	port.render_target_update_mode=SubViewport.UPDATE_ONCE

func pause() -> void:
	if port!=null:port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_invalidate()

func dispose() -> void:
	if port==null:return
	pause()
	if get_viewport().size_changed.is_connected(_resize):get_viewport().size_changed.disconnect(_resize)
	if visibility_changed.is_connected(_invalidate):visibility_changed.disconnect(_invalidate)
	face.texture=null
	face=null
	toy=null
	rings.clear()
	_gate_state.clear()
	_cache.clear()
	port=null
