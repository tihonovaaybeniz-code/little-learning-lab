extends Node2D
## 只由主控提供进度、触摸增量与时间，灯里没有存档、输入处理或自行运行的计时器。
const Lens := preload("res://islets/lantern/lens.gd")
const Scene := preload("res://islets/lantern/scene.gd")
const Cabinet := preload("res://islets/lantern/cabinet.gd")
const SHOW_GLINT := 0.46
const STEP := 1.0/30.0
const GAIN := 0.007
const DRAG := 4.35
const STOP := 0.014
const RELEASE := 1.0/24.0
const TOLERANCE := 0.000002

var _port:SubViewport
var _art:Sprite2D
var _case:Cabinet
var _stage:Scene
var _shell:Array[PackedVector2Array] = []
var _index := -1
var _mask := 0
var _motion := false
var _sleeping := false
var _angle := 0.0
var _trays := Vector3.ZERO
var _velocity := 0.0
var _pending := 0.0
var _grip := false
var _quiet := 0.0
var _target := -1
var _begin := 0.0
var _sweep := 0.0
var _gears := Vector3.ZERO
var _shift := Vector3.ZERO
var _travel := 0.0
var _duration := 0.0
var _clock := Vector3(-1,-1,-1)
var _delay := Vector3.ZERO
var _chorus := -1.0
var _festival := false
var _cool := 0.0
var _frames := 0

func _ready() -> void:
	visibility_changed.connect(_refresh)
	get_viewport().size_changed.connect(_resize)

func present(index:int,mask:int,motion:bool) -> void:
	var choice := clampi(index,0,11)
	var lights := clampi(mask,0,7)
	if _port==null:
		_mount()
	if choice!=_index:
		_clear_motion()
		_angle = 0.0
		_trays = Vector3.ZERO
		_index = choice
		_stage.assemble(_port,choice)
		_case.install(_port,_stage,choice)
	elif _mask==lights and _motion==motion:
		return
	_set_motion(motion)
	_mask = lights
	_update()

func spin(dx:float) -> void:
	if _index<0 or not is_finite(dx) or is_zero_approx(dx):
		return
	# 拖动时立刻跟手。帧间多个触摸样本只累计一次速度，手离开后自然减速。
	_target = -1
	var delta := clampf(dx,-Lens.FRAME.x,Lens.FRAME.x)*GAIN
	_angle = wrapf(_angle+delta,-PI,PI)
	if _motion:
		_pending += delta
		_grip = true
	_update()

func _brake() -> void:
	_velocity = 0.0
	_pending = 0.0
	_grip = false
	_quiet = 0.0

func focus(part:int) -> void:
	if _index<0 or part<0 or part>2 or _target==part:
		return
	_brake()
	_target = part
	_begin = _angle
	_sweep = wrapf(Lens.angle_for(part)-_begin,-PI,PI)
	_gears = _trays
	# 选中的小转盘反向回正，面孔始终朝前；其余齿轮在最短一圈内归位。
	_shift = Vector3.ZERO
	for i in 3:
		if i==part:
			var heading := _begin+_gears[i]+float(Lens.TURNS[i])
			_shift[i] = wrapf(-heading,-PI,PI)-_sweep
		else:
			_shift[i] = wrapf(-_gears[i],-PI,PI)
	_duration = 0.24+0.42*absf(_sweep)/PI
	_travel = 0.0
	if not _motion or (absf(_sweep)<0.004 and _shift.length()<0.004):
		_arrive()

func _arrive(respond:=true) -> void:
	var chosen := _target
	_angle = wrapf(_begin+_sweep,-PI,PI)
	for i in 3:
		_trays[i] = wrapf(_gears[i]+_shift[i],-PI,PI)
	_target = -1
	if respond:
		play(chosen)

func hit(local:Vector2) -> int:
	if _index<0 or not local.is_finite() or not Lens.BOUNDS.has_point(local):
		return -1
	for contour in _shell:
		if Geometry2D.is_point_in_polygon(local,contour):
			return _stage.pick(local)
	return -1

func play(part:int) -> void:
	if _index<0 or part<0 or part>3:
		return
	_target = -1
	_brake()
	if part==3:
		_show_all(false)
	else:
		_clock[part] = 0.0
		_delay[part] = 0.0
		_update()

func celebrate() -> void:
	if _index>=0:
		_show_all(true)

func _show_all(big:bool) -> void:
	_festival = big
	_chorus = 0.0
	_clock = Vector3.ZERO
	_delay = Vector3(0,0.092,0.184) if _motion else Vector3.ZERO
	_update()

func _set_motion(enabled:bool) -> void:
	if _motion==enabled:
		return
	# 在选课转动途中关闭动效，直接对准这一课。重新打开动效时不续播上次点按。
	if not enabled and _target>=0:
		_arrive(false)
	_clear_motion()
	_motion = enabled

func tick(dt:float,motion:bool) -> void:
	if _index<0 or _sleeping or not is_finite(dt) or dt<0.0:
		return
	if _motion!=motion:
		_set_motion(motion)
		_update()
		return
	if dt<=0.0 or not is_visible_in_tree() or get_tree().paused:
		return
	var dirty := false
	var finish := false
	if _grip:
		# 用当前帧总位移估速度，钳住低帧率或一帧内反向拖动产生的异常尖峰。
		var sample := clampf(_pending/maxf(1.0/120.0,dt+_quiet),-3.6,3.6)
		var follow := 0.82 if sample*_velocity<0.0 else 0.56
		_velocity = lerpf(_velocity,sample,follow) if dt<0.18 else 0.0
		_pending = 0.0
		_grip = false
		_quiet = 0.0
	elif _target>=0:
		_travel += dt
		if _travel+TOLERANCE>=_duration:
			_arrive()
			return
		var u := smoothstep(0.0,_duration,_travel)
		_angle = wrapf(_begin+_sweep*u,-PI,PI)
		_trays = _gears+_shift*u
		dirty = true
	elif absf(_velocity)>0.0:
		# 两次较慢的触摸采样之间不抢着滑动。松手后解析积分阻尼，减少帧率对落点的影响。
		var wait := minf(dt,maxf(0.0,RELEASE-_quiet))
		_quiet += wait
		if dt>wait:
			var drag := exp(-DRAG*(dt-wait))
			_angle = wrapf(_angle+_velocity*(1.0-drag)/DRAG,-PI,PI)
			_velocity *= drag
			if absf(_velocity)<STOP:
				_brake()
				finish = true
			dirty = true
	for i in 3:
		if _clock[i]<0.0:
			continue
		_clock[i] += dt
		var limit := _stage.length_of(i)+_delay[i] if _motion else SHOW_GLINT
		# 分量时钟只有单精度，不能让静止星光在总时钟结束后多闪一帧。
		if _clock[i]+TOLERANCE>=limit:
			_clock[i] = -1.0
			finish = true
		dirty = dirty or _motion
	if _chorus>=0.0:
		_chorus += dt
		if _chorus+TOLERANCE>=(_case.span(_festival) if _motion else SHOW_GLINT):
			_chorus = -1.0
			finish = true
		dirty = dirty or _motion
	if not finish and not dirty:
		return
	_cool -= dt
	if finish or _cool<=0.000001:
		_update()

func _clear_motion() -> void:
	_target = -1
	_brake()
	_clock = Vector3(-1,-1,-1)
	_delay = Vector3.ZERO
	_chorus = -1.0
	_festival = false
	_cool = 0.0

func _update() -> void:
	var u := Vector3.ZERO
	var pulse := Vector3.ZERO
	var whole := -1.0
	if _chorus>=0.0:
		whole = _chorus/_case.span(_festival) if _motion else 0.49
	for i in 3:
		if _clock[i]>=_delay[i]:
			u[i] = (_clock[i]-_delay[i])/_stage.length_of(i) if _motion else 0.0
			pulse[i] = 0.43*(1.0-u[i])+0.72*sin(PI*u[i]) if _motion else 0.84
	var wiggle := 0.0
	if whole>=0.0 and _motion:
		wiggle = (0.132 if _festival else 0.082)*sin(TAU*whole)*sin(PI*whole)
	_stage.arrange(_angle+wiggle,_trays,u)
	_case.illuminate(_stage,_mask,pulse,u,whole,_festival,_motion)
	# 快速转动的一小段按 60 Hz 更新，独立机关和慢速滑行按 30 Hz 更新。
	var step := STEP*0.5 if _target>=0 or absf(_velocity)>1.15 else STEP
	_cool = step+clampf(_cool,-step*0.5,0.0)
	_refresh()

func dispose() -> void:
	_clear_motion()
	_index = -1
	if _port!=null:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_art.free()
		_port.free()
	_port = null
	_art = null
	_stage = null
	_case = null
	_shell.clear()

func _mount() -> void:
	_frames = 0
	_shell = Lens.outline()
	_port = SubViewport.new()
	_port.transparent_bg = true
	_port.own_world_3d = true
	_port.gui_disable_input = true
	_port.msaa_3d = Viewport.MSAA_2X
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_port)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_PERSPECTIVE
	eye.keep_aspect = Camera3D.KEEP_HEIGHT
	eye.near = Lens.DISTANCE-400.0
	eye.far = Lens.DISTANCE+410.0
	eye.fov = rad_to_deg(2.0*atan(Lens.FRAME.y*0.5/Lens.DISTANCE))
	eye.transform = Transform3D(Lens.EYE,Lens.CAMERA)
	_port.add_child(eye)
	eye.current = true
	_art = Sprite2D.new()
	_art.centered = true
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_art.material = blend
	_resize()
	_art.texture = _port.get_texture()
	add_child(_art)
	_stage = Scene.new()
	_case = Cabinet.new()

func _resize() -> void:
	if _port==null:
		return
	var size_px := Lens.density(DisplayServer.window_get_size())
	if _port.size!=size_px:
		_port.size = size_px
		_art.scale = Lens.FRAME/Vector2(size_px)
		_refresh()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED:
		_sleeping = true
		_brake()
		_refresh()
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		_sleeping = false
		_refresh()

func _refresh() -> void:
	if _port==null or _index<0:
		return
	if is_visible_in_tree() and not _sleeping:
		_frames += 1
		_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
