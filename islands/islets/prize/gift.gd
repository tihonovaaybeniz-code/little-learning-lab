extends Node2D
## 主界面负责礼物何时送达、命中、播音与存档。这里只接收拆盒、旋转和招手动作。
const Catalog := preload("res://islets/prize/catalog.gd")
const Parcel := preload("res://islets/prize/parcel.gd")
const Exhibit := preload("res://islets/prize/exhibit.gd")
const WINDOW := Vector2i(224,208)
const FINISH := Exhibit.FINISH
const HELLO := 0.91
const GLINTS := 10
const IDLE_SLEEP_DELAY := 0.05
enum Phase { OFF, WRAPPED, OPENING, OPEN, GREETING, STILL }
var _phase := Phase.OFF
var _timer := 0.0
var _heading := 0.0
var _motion := false
var _accumulator := 0.0
var _idle_time := 0.0
var _frames := 0
var _hidden_while_active := false
var _resume_refresh := false
var _case := Parcel.new()
var _toy := Exhibit.new()
var _stage := Exhibit.new()
var _port:SubViewport
var _image:Sprite2D
var _camera:Camera3D
var _lights:MultiMeshInstance3D

static func gift_id(page:Dictionary,tier:int) -> String:
	return Catalog.gift_id(page,tier)

static func gift_name(subject:String,page:Dictionary,tier:int) -> String:
	return Catalog.gift_name(subject,page,tier)

static func viewport_density() -> float:
	var physical := DisplayServer.window_get_size()
	return 2.0 if minf(physical.x/1280.0,physical.y/720.0)>1.46 else 1.5

static func sync_viewport_density(port:SubViewport,image:Sprite2D,window_size:Vector2i=WINDOW) -> bool:
	if not is_instance_valid(port) or not is_instance_valid(image):
		return false
	var density := viewport_density()
	var target := Vector2i(Vector2(window_size)*density)
	if port.size==target and image.scale.is_equal_approx(Vector2.ONE/density):
		return false
	port.size = target
	image.scale = Vector2.ONE/density
	return true

static func setup_viewport(owner:Node2D,toy_rig:Exhibit,window_size:Vector2i=WINDOW,glints:int=GLINTS) -> Dictionary:
	# 礼盒与领奖成长展台共用同一套透明黑清屏正交视口，静止后立即休眠。
	var density := viewport_density()
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_2X
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	port.size = Vector2i(Vector2(window_size)*density)
	owner.add_child(port)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = window_size.y
	camera.near = 80.0
	camera.far = 510.0
	camera.transform = Transform3D(Exhibit.FACE,Exhibit.VIEW*286.0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0,0.0,0.0,0.0)
	camera.environment = env
	port.add_child(camera)
	camera.current = true
	var image := Sprite2D.new()
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.centered = true
	image.texture = port.get_texture()
	image.scale = Vector2.ONE/density
	owner.add_child(image)
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_custom_data = true
	stars.mesh = toy_rig._mold(Exhibit.Mold.STAR)
	stars.instance_count = 2*glints
	for i in 2*glints:
		stars.set_instance_custom_data(i,[Color("#ffdc59"),Color("#fff9e6"),Color("#ff91ac")][i%3])
	var lights := MultiMeshInstance3D.new()
	lights.multimesh = stars
	lights.material_override = toy_rig._clay
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.visible = false
	port.add_child(lights)
	return {"port":port,"camera":camera,"image":image,"lights":lights}

func _init() -> void:
	hide()
	# 三部分共用基础网格。自定义盒壁与蝴蝶结由礼盒单独缓存。
	_case._molds = _toy._molds
	_stage._molds = _toy._molds

func _attach() -> void:
	if is_instance_valid(_port):
		return
	var rig := setup_viewport(self,_toy,WINDOW,GLINTS)
	_port = rig.port
	_camera = rig.camera
	_image = rig.image
	_lights = rig.lights

func present(subject:String,page:Dictionary,tier:int,motion:bool,already_open:bool=false) -> void:
	if gift_name(subject,page,tier).is_empty() or not Exhibit.ATLAS[subject].has(page.id):
		stop()
		return
	_attach()
	_hidden_while_active = false
	_resume_refresh = false
	_case.reset()
	_heading = 0
	_motion = motion
	_frames = 0
	_toy.make_toy(subject,page,tier)
	_toy.mount(_port)
	_stage.make_stage(subject,tier,Parcel.PAPER[subject])
	_stage.mount(_port)
	if not already_open:
		_case.build_case(subject,tier)
		_case.mount(_port)
	_change(Phase.OPEN if already_open else Phase.WRAPPED)
	_update(0.0)
	show()

func _change(next:Phase) -> void:
	_phase = next
	_timer = 0
	_accumulator = 0
	_idle_time = 0.0

func pop() -> void:
	match _phase:
		Phase.WRAPPED:
			_change(Phase.OPENING if _motion else Phase.OPEN)
		Phase.OPEN,Phase.GREETING,Phase.STILL:
			if _phase!=Phase.OPEN and _timer<0.145:
				return
			_change(Phase.GREETING if _motion else Phase.STILL)
		_:
			return
	_update(0.0)

func spin(delta_x:float) -> void:
	if _phase in [Phase.OFF,Phase.WRAPPED] or not is_finite(delta_x) or is_zero_approx(delta_x):
		return
	# 主动转动不依赖自动动画。轻扫 300 个设计像素正好转一圈，不会松手后自己转走。
	_heading = wrapf(_heading+delta_x*(TAU/300.0),-PI,PI)
	if _phase!=Phase.OPEN:
		# 孩子刚点开就开始擦动时，直接接管展示。保留第一次划过的距离。
		_change(Phase.OPEN)
		_update(0.0)
		return
	_toy.show_toy(FINISH,_heading,0.0,0.0,_motion)
	_request()

func tick(dt:float,motion:bool) -> void:
	if _phase==Phase.OFF:
		return
	if motion!=_motion:
		_motion = motion
		if not _motion and _phase!=Phase.WRAPPED:
			_change(Phase.OPEN)
			_update(0.0)
			return
	if _phase in [Phase.WRAPPED,Phase.OPEN] or dt<=0 or not is_finite(dt):
		if _phase in [Phase.WRAPPED,Phase.OPEN] and is_finite(dt) and dt>0.0:
			if _idle_time<IDLE_SLEEP_DELAY:
				_idle_time += minf(dt,0.1)
			if _idle_time>=IDLE_SLEEP_DELAY and is_instance_valid(_port) and _port.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
				_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_timer += dt
	if _phase==Phase.STILL:
		if _timer>=0.38:
			_change(Phase.OPEN)
			_update(0.0)
		return
	_accumulator += dt
	if _timer>=(FINISH if _phase==Phase.OPENING else HELLO):
		_change(Phase.OPEN)
		_update(0.0)
	elif _accumulator>=1.0/30.0:
		var step := _accumulator
		_accumulator = 0.0
		_update(step)

func _request() -> void:
	_frames += 1
	_idle_time = 0.0
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE

func _update(dt:float) -> void:
	var t := 0.0 if _phase==Phase.WRAPPED else (_timer if _phase==Phase.OPENING else FINISH)
	var greeting := _timer/HELLO if _phase==Phase.GREETING else 0.0
	if _case._base!=null:
		if t>=0.95:
			_case.reset()
		else:
			_case.show_at(t)
	_stage.show_stage(t)
	_toy.show_toy(t,_heading,greeting,dt,_motion)
	var progress := -1.0
	if _phase==Phase.OPENING:
		progress = (t-0.38)/0.865
	elif _phase==Phase.GREETING:
		progress = greeting
	elif _phase==Phase.STILL:
		progress = 0.56
	_sparkles(progress)
	_request()

func _sparkles(u:float) -> void:
	_lights.visible = u>=0.0 and u<=1.0
	if not _lights.visible:
		return
	for i in GLINTS:
		for j in 2:
			_lights.multimesh.set_instance_transform(i*2+j,_spark_pose(i,j,u))

static func _spark_pose(i:int,j:int,u:float) -> Transform3D:
	var side := 1.0 if i%2==0 else -1.0
	var lag := fmod(i*0.077,0.21)
	var a := floori(i/2.0)
	var r := clampf((u-lag-0.055*j)/0.735,0,1)
	var push := 1.0-(1-r)*(1-r)
	var x := side*(19+(68.0-3.4*a)*push)
	var y := -15.0+(113.0-23*a)*push-37.0*r*r
	var radius := maxf(0.025,(8.6+1.7*(a%2))*sin(PI*r)*(1.0-0.66*j))
	var basis := Exhibit.FACE*Exhibit.roll(0.35*i+side*1.8*r)*Exhibit.tilt(PI/2.0)
	var center := Exhibit.FACE*Vector3(x,y,112-j*11)
	return Transform3D(basis*Basis.from_scale(Vector3(radius,0.31*radius,radius)),center)

func _notification(what:int) -> void:
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			if not visible and _phase!=Phase.OFF:
				_hidden_while_active = true
				if is_instance_valid(_port):
					_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
			elif visible and _hidden_while_active and _phase!=Phase.OFF:
				_hidden_while_active = false
				if is_instance_valid(_port):
					sync_viewport_density(_port,_image,WINDOW)
					_request()
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _phase!=Phase.OFF and is_instance_valid(_port):
				_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
				_resume_refresh = true
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			if _resume_refresh:
				_resume_refresh = false
				if _phase!=Phase.OFF and visible and is_instance_valid(_port):
					sync_viewport_density(_port,_image,WINDOW)
					_request()
		NOTIFICATION_WM_SIZE_CHANGED:
			if sync_viewport_density(_port,_image,WINDOW) and _phase!=Phase.OFF and visible:
				_request()

func stop() -> void:
	_hidden_while_active = false
	_resume_refresh = false
	hide()
	_change(Phase.OFF)
	_case.reset()
	_toy.reset()
	_stage.reset()
	if is_instance_valid(_port):
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_image.free()
		_port.free()
	_port = null
	_camera = null
	_lights = null
	_image = null
