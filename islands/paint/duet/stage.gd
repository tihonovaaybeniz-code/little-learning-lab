extends Node2D
const Workbench = preload("res://paint/duet/panel.gd")
## 两扇窗和合体后的两只拨轮共用同一离屏世界。静止时不跑三维帧。
const Pose = preload("res://paint/duet/pose.gd")
const Model = preload("res://paint/duet/model.gd")
const Layout = preload("res://paint/duet/layout.gd")
const Themes = preload("res://paint/duet/themes.gd")
const Form = preload("res://paint/duet/forms.gd")
const Enamel = preload("res://paint/duet/enamel.gd")
const METAL = preload("res://paint/duet/metal.gdshader")
const LENS = preload("res://paint/duet/window.gdshader")
const POOL = preload("res://paint/duet/pool.gdshader")

var game
var pose := Pose.new()
var forms := []
var sheets := []
var _frames := []
var _glass := []
var _cranks := []
var _docks := []
var _stands := []
var _eyes := []
var _sockets := []
var _materials := []
var _porcelain := ShaderMaterial.new()
var _reflection := ShaderMaterial.new()
var _port: SubViewport
var _face: Sprite2D
var _pool: Sprite2D
var _panel
var _dirty := true
var _building := true
var _pending := true
var _slow := false
var _miss := 0
var _interval := 0.0
var _signature := []
var _paused := false

func mount(host) -> void:
	if DisplayServer.get_name()=="headless" or _port!=null:return
	game=host
	_porcelain.shader=METAL
	_reflection.shader=POOL
	for side in 2:
		var form: Form=game.meeting.form(side)
		forms.append(form)
		var coat := Enamel.new(side)
		coat.mount(form)
		sheets.append(coat)
	_pool=Sprite2D.new()
	_pool.centered=true
	_pool.position=Vector2(640,560)
	_pool.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_pool.texture=sheets[0].texture
	_pool.material=_reflection
	_reflection.set_shader_parameter("partner",sheets[1].texture)
	add_child(_pool)
	_port=SubViewport.new()
	_port.own_world_3d=true
	_port.transparent_bg=true
	_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_port.msaa_3d=Viewport.MSAA_2X
	add_child(_port)
	var camera := Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Pose.HEIGHT
	camera.position=Vector3(0,0,960)
	camera.near=200
	camera.far=1800
	_port.add_child(camera)
	camera.current=true
	_make_parts()
	_face=Sprite2D.new()
	_face.position=Pose.ORIGIN
	_face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_face.texture=_port.get_texture()
	add_child(_face)
	_panel=Workbench.new()
	_panel.game=game
	_panel.art=self
	_panel.accent=game.accent
	add_child(_panel)
	visibility_changed.connect(refresh)
	get_viewport().size_changed.connect(_size)
	_size()
	tick(0.0)

func _size() -> void:
	if _port==null or _paused:return
	var screen := DisplayServer.window_get_size()
	var density := minf(screen.x/1280.0,screen.y/720.0)
	var factor := 1.08 if density>1.45 else (1.0 if density>.86 else .85)
	if _slow:factor=.76
	var rect := Vector2(1280,Pose.HEIGHT)
	_port.size=Vector2i((rect*factor).round())
	_face.scale=rect/Vector2(_port.size)
	_signature=[]
	refresh()

func _lens(side: int, small: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader=LENS
	material.set_shader_parameter("marks",sheets[side].texture)
	material.set_shader_parameter("partner",sheets[1-side].texture)
	material.set_shader_parameter("foil",float(side))
	material.set_shader_parameter("small",float(small))
	var frame := Themes.lacquer(game.world,side)
	material.set_shader_parameter("frame_color",Vector3(frame.r,frame.g,frame.b))
	return material

func _part(where: Node, mesh: ArrayMesh, tint: ShaderMaterial) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh=mesh
	piece.material_override=tint
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.add_child(piece)
	return piece

func _make_parts() -> void:
	var lens := Model.lens().mesh()
	var mini := Model.wheel_lens().mesh()
	var blink := Model.eyes().mesh()
	for side in 2:
		var materials := [_lens(side,false),_lens(side,true)]
		_materials.append(materials)
		_frames.append(_part(_port,Model.rim(game.world,side,forms[side]).mesh(),_porcelain))
		_glass.append(_part(_port,lens,materials[0]))
		var foot := _part(_port,Model.foot(game.world,side).mesh(),_porcelain)
		_stands.append(foot)
		var eyes := _part(foot,blink,_porcelain)
		eyes.position=Vector3(0,28,103)
		_eyes.append(eyes)
		var crank := Node3D.new()
		_port.add_child(crank)
		_cranks.append(crank)
		_part(crank,Model.wheel_rim(game.world,side).mesh(),_porcelain)
		_part(crank,mini,materials[1])
		var handle := _part(crank,Model.crank(game.world,side).mesh(),_porcelain)
		handle.scale=Vector3.ONE/Pose.KNOB
		var dock := _part(_port,Model.dock(game.world,side).mesh(),_porcelain)
		_docks.append(dock)
		_sockets.append(Pose.world(Layout.WHEELS[side]))

func _paint() -> bool:
	var data: Dictionary=game.current()
	var changed := false
	_building=false
	for side in 2:
		var pending: Dictionary=game.desk.glass.pending[side] if game.page=="edit" else {}
		var sheet: Enamel=sheets[side]
		if sheet.redraw(data.marks[side],pending,1050 if _slow else 1500):changed=true
		if not sheet.settled:_building=true
	return changed

func _apply() -> void:
	var data: Dictionary=game.current()
	pose.set_pose(game.joined,game.lean,game.angle_for(0),game.angle_for(1))
	var lamp: Color=Themes.LAMPS[data.light]
	var rgb := Vector3(lamp.r,lamp.g,lamp.b)
	var u := pose.merge
	var shining := u
	var small := pose.reveal
	_porcelain.set_shader_parameter("lamp",rgb)
	_porcelain.set_shader_parameter("lit",shining)
	_pool.visible=u>.005
	_pool.scale=Vector2(650-110.0*pose.tilt,101)/Vector2(_pool.texture.get_size())
	_pool.position.x=640.0-56.0*pose.tilt
	_reflection.set_shader_parameter("lamp",rgb)
	_reflection.set_shader_parameter("power",u)
	for side in 2:
		_stands[side].transform=pose.toes[side]
		_frames[side].transform=pose.shells[side]
		_glass[side].transform=pose.holders[side]
		var beat: float=game.pressed_time[side] if game.motion() else 0.0
		var blink := sin(PI*clampf(beat/.18,0,1))
		var awake := 1.0 if not data.marks[side].is_empty() or not game.desk.glass.pending[side].is_empty() else .41
		_eyes[side].scale=Vector3(1,lerpf(awake,.16,blink),1)
		var here := Vector2.from_angle(pose.angles[side])
		var there := Vector2.from_angle(-pose.angles[1-side])
		_reflection.set_shader_parameter("left_rotation" if side==0 else "right_rotation",Vector2(here.x,-here.y))
		for k in 2:
			var material: ShaderMaterial=_materials[side][k]
			material.set_shader_parameter("here",here)
			material.set_shader_parameter("there",there)
			material.set_shader_parameter("lamp",rgb)
			material.set_shader_parameter("shine",blink)
			if k==1:continue
			material.set_shader_parameter("closed",u)
			material.set_shader_parameter("ghost",.245 if data.ghost else 0.0)
			var linked := side==1 and u>.25
			material.set_shader_parameter("shift",pose.delta if linked else 0.0)
			material.set_shader_parameter("curve",6.0*tan(pose.yaw)/Layout.GLASS if linked else 0.0)
		_cranks[side].visible=small>.015
		_docks[side].visible=small>.015
		if small>.015:
			var transform: Transform3D=pose.wheels[side]
			transform.basis=transform.basis.scaled(Vector3.ONE*small)
			_cranks[side].transform=transform
			_docks[side].transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*small),_sockets[side])
	queue_redraw()

func refresh() -> void:
	if _paused:return
	_dirty=true
	if _panel!=null:_panel.refresh()

func _apply_if_needed() -> bool:
	# 语音提示和示范手势只更新二维界面，不把静止的立体玩具重画几十次。
	var data: Dictionary=game.current()
	var state := [game.joined,game.lean,game.angle_for(0),game.angle_for(1),data.light,data.ghost]
	for s in 2:
		state.append(game.pressed_time[s] if game.motion() else 0.0)
		state.append(not data.marks[s].is_empty() or not game.desk.glass.pending[s].is_empty())
	if _signature==state:return false
	_signature=state
	_apply()
	return true

func tick(dt: float) -> void:
	if _paused or _port==null:return
	_interval+=dt
	if not _dirty and not _building and not _pending:return
	if not _slow:
		_miss=clampi(_miss+(2 if dt>.039 else -1),0,21)
		if _miss>=18:
			_slow=true
			_port.msaa_3d=Viewport.MSAA_DISABLED
			_size()
	if _dirty or _building:
		if _paint():_pending=true
		if _apply_if_needed():_pending=true
		_dirty=false
	if _pending and (not _slow or _interval>=.033):
		_port.render_target_update_mode=SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
		_pending=false
		_interval=0.0

func _shadow(p: Vector2, size_: Vector2, shade: float) -> void:
	draw_set_transform(p,0,Vector2(1.0,size_.y/size_.x))
	for i in range(1,10):
		var step := i/9.0
		draw_circle(Vector2.ZERO,size_.x*(.35+.65*step),Color(.24,.09,.1,shade*.12*(1.35-step)),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw() -> void:
	for side in 2:
		_shadow(pose.feet[side]+Vector2(12,11),Vector2(121,16),.53)
		_shadow(pose.feet[side]+Vector2(28,-3),Vector2(173,29),.16)
		if pose.reveal>.02:
			_shadow(Layout.WHEELS[side]+Vector2(14,200),Vector2(115,16)*pose.reveal,.44*pose.reveal)

func stop() -> void:
	_paused=true
	if _port!=null:_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
