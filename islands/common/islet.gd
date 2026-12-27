extends Node2D
## 选关小岛只接收本页完成态。点击和存档始终归主界面，触摸区不随装饰摆动。
const Workshop := preload("res://islets/workshop.gd")
const SIZE := Vector2(1168,592)
const EXHIBITS := [Rect2(489,125,142,145),Rect2(770,142,127,125)]
var _port: SubViewport
var _art: Sprite2D
var _camera: Camera3D
var _shop := Workshop.new()
var _delay := 0.0
var _serial := ""
var _peak := 0.0
var _remembered := {}
var _frame_at := 0
var _slow_frames := 0
var _quiet := false

func reset_visit() -> void:
	_remembered.clear()
	_serial=""
	_peak=0

func centers() -> Array:
	return Workshop.PINS.duplicate()

func _init_view() -> void:
	if _port!=null:
		return
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_port.msaa_3d = Viewport.MSAA_2X
	add_child(_port)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.size = SIZE.y
	_camera.near = 200.0
	_camera.far = 2100.0
	_camera.transform = Transform3D(Workshop.FACE,Workshop.VIEW*1080.0)
	_port.add_child(_camera)
	_camera.current = true
	_art = Sprite2D.new()
	_art.centered = true
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.position = Workshop.FOCUS
	_fit()
	_art.texture = _port.get_texture()
	add_child(_art)
	visibility_changed.connect(_change_visibility)
	if is_inside_tree():
		get_viewport().size_changed.connect(_fit)

func _fit() -> void:
	# 手机不铺整块物理屏，平板按原比例加密，保留柔和边缘。
	var screen := DisplayServer.window_get_size()
	var scale_factor := minf(float(screen.x)/1280.0,float(screen.y)/720.0)
	var density := 1.5 if scale_factor>=1.8 else (1.25 if scale_factor>=1.35 else 1.0)
	_port.size = Vector2i(SIZE*density)
	_art.scale = Vector2.ONE/density
	_change_visibility()

func _change_visibility() -> void:
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
	if not is_visible_in_tree():
		_shop.rest()

func present(subject:String, world:Dictionary, index:int, completed:Array) -> void:
	_init_view()
	var mask := 0
	for i in mini(completed.size(),6):
		if completed[i]:
			mask |= 1<<i
	var world_id := str(world.get("id",""))
	var page := subject + "/" + world_id + "/" + str(index)
	var serial := page + "/" + str(mask)
	if _serial!=serial:
		# 只给上次离开这座岛后新增的收藏播放绽放。翻页、恢复存档时不会反复庆祝。
		var gained := mask & ~int(_remembered.get(page,mask))
		if gained!=0:_peak=1.16
		_shop.build(subject,world_id,index,mask,gained)
		_shop.mount(_port)
		_remembered[page] = mask
		_serial = serial
	_frame_at = 0
	_delay = 1.0/30.0
	_change_visibility()

func react(index:int) -> void:
	if index>=0 and index<6:
		_shop.react(index)
		_peak = 0.55
		_delay = 1.0/60.0

func play_at(p:Vector2) -> bool:
	# 主控先处理课程按钮和翻页。两处展台只在地图可见时接收空白区域的短点。
	if _port==null or not is_visible_in_tree():
		return false
	for i in EXHIBITS.size():
		if EXHIBITS[i].has_point(p):
			_shop.play(i)
			_peak = 0.93
			_delay = 1.0/60.0
			return true
	return false

func tick(dt:float,animate:bool,now:int=-1) -> void:
	if _port==null or not is_visible_in_tree():
		return
	_delay += minf(dt,0.1)
	_peak = maxf(0.0,_peak-dt)
	# 只计算持续的空闲慢帧，排除首次切页、手指操作、偶发停顿。
	# 慢设备保留高分辨率岛屿纹理、点按玩具和收集反馈，暂停后台持续摆动。
	# 物理步长会封顶，性能判断采用真实帧间隔。后台返回和 shader 首次编译不纳入。
	var frame_ms:=int(dt*1000) if now<0 else now-_frame_at
	if now>=0:_frame_at=now
	if not _quiet and animate and _peak<=0 and frame_ms<500:
		_slow_frames=clampi(_slow_frames+(1 if frame_ms>=54 else -1),0,6)
		if _slow_frames==6:_quiet=true
	var moving:=animate and (not _quiet or _peak>0)
	if moving and _delay < (1.0/60.0 if _peak>0.0 else 1.0/30.0):
		return
	if _shop.move(_delay,moving):
		_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	_delay = 0.0
