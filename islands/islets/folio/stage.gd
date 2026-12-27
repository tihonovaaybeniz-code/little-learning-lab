extends Node2D
## 阅读器只需推进一条时钟。舞台不收触摸、不读取档案，也不会自己打开下一幕。
const Binding := preload("res://islets/folio/binding.gd")
const Props := preload("res://islets/folio/props.gd")
const PAGE_TIME := 0.66
const CHEER_TIME := 0.82
const STILL_TIME := 0.42
const FRAME := Vector2(1280,432)
enum State { EMPTY, OPENING, TURNING, READY, CHEER, GLINT }

var _port:SubViewport
var _rig:Node3D
var _art:Sprite2D
var _book:Binding
var _props:Props
var _state := State.EMPTY
var _motion := false
var _page := 0
var _direction := 1
var _time := 0.0
var _cool := 0.0
var _frames := 0

func _ready() -> void:
	visibility_changed.connect(_refresh)
	get_viewport().size_changed.connect(_resize)

func setup(subject:String,world:int,page:int,motion:bool) -> void:
	dispose()
	if not Props.ATLAS.has(subject):
		subject = "paint"
	world = clampi(world,0,Props.ATLAS[subject].size()-1)
	_mount()
	_motion = motion
	_page = clampi(page,0,2)
	_props = Props.new()
	_props.prepare(subject,world)
	_book = Binding.new()
	_book.mount(_rig,subject,_props.ground,_props.accent,_props.second)
	_props.load_page(_rig,_page)
	_change(State.OPENING if motion else State.READY)

func turn(next_page:int) -> void:
	if _state==State.EMPTY:
		return
	var target := clampi(next_page,0,2)
	if target==_page:
		return
	# 允许主控在重进、跳页或中途关闭动效时直接接管，不遗留悬在空中的纸页。
	if busy():
		rest()
	_direction = 1 if target>_page else -1
	_page = target
	_change(State.TURNING if _motion else State.READY)

func busy() -> bool:
	return _state==State.OPENING or _state==State.TURNING

func celebrate() -> void:
	if _state==State.READY:
		_change(State.CHEER if _motion else State.GLINT)

func rest() -> void:
	if _state!=State.EMPTY and _state!=State.READY:
		_change(State.READY)

func dispose() -> void:
	_state = State.EMPTY
	if _port!=null:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_art.free()
		_port.free()
	_rig = null
	_art = null
	_port = null
	_props = null
	_book = null

func tick(dt:float,motion:bool) -> void:
	if _state==State.EMPTY:
		return
	if _motion!=motion:
		_motion = motion
		if not motion:
			rest()
			return
	if _state==State.READY or not is_finite(dt) or dt<=0.0:
		return
	_time += dt
	var limit := PAGE_TIME if busy() else (CHEER_TIME if _state==State.CHEER else STILL_TIME)
	if _time+0.000001>=limit:
		rest()
		return
	if _state==State.GLINT:
		return
	# 按真实经过的时间推进。跳帧不重放遗漏姿势，最后的展开状态也不等限帧器。
	_cool -= dt
	if _cool<=0.000001:
		var step := 1.0/60.0 if busy() else 1.0/30.0
		_cool = step+maxf(-step*0.5,_cool)
		_pose()

func _change(state:State) -> void:
	_state = state
	_time = 0.0
	_cool = 1.0/60.0 if busy() else 1.0/30.0
	_pose()

func _pose() -> void:
	var u := clampf(_time/PAGE_TIME,0.0,1.0)
	var cover := 0.0
	var roll := 0.0
	var blossom := 1.0
	var cheer := -1.0
	match _state:
		State.OPENING:
			cover = 1.0-smoothstep(0.0,0.71,u)
			blossom = clampf((u-0.48)/0.52,0,1)
		State.TURNING:
			roll = smoothstep(0.125,0.78,u)
			# 旧机关压到纸面后才更换背景物件。新机关等卷页越过书脊再弹起。
			blossom = 1.0-clampf(u/0.22,0,1) if u<0.5 else clampf((u-0.64)/0.36,0,1)
		State.CHEER:
			cheer = _time/CHEER_TIME
		State.GLINT:
			cheer = 0.48
	if _state!=State.TURNING or u>=0.5:
		_props.load_page(_rig,_page)
	_book.show_at(cover,roll,_direction,blossom,-1.0 if _state==State.GLINT else cheer,_props.displayed)
	_props.show_at(blossom,cheer,_state==State.GLINT)
	_refresh()

func _mount() -> void:
	_frames = 0
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.gui_disable_input = true
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_port.msaa_3d = Viewport.MSAA_2X
	add_child(_port)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_PERSPECTIVE
	eye.keep_aspect = Camera3D.KEEP_HEIGHT
	eye.near = Binding.LENS-800.0
	eye.far = Binding.LENS+200.0
	eye.fov = rad_to_deg(2.0*atan(FRAME.y*0.5/Binding.LENS))
	eye.transform = Transform3D(Props.FACE,Props.VIEW*Binding.LENS)
	_port.add_child(eye)
	eye.current = true
	# 纸张仍按正面坐标制作，整座小舞台与相机一起转到岛屿软陶共用的采光方向。
	_rig = Node3D.new()
	_rig.transform = Transform3D(Props.FACE,Vector3.ZERO)
	_port.add_child(_rig)
	_art = Sprite2D.new()
	_art.centered = true
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.position = Binding.CENTER
	# 透明视口已把颜色乘过覆盖率，不能让细金边在桌面上再发黑一次。
	var canvas := CanvasItemMaterial.new()
	canvas.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_art.material = canvas
	_resize()
	_art.texture = _port.get_texture()
	add_child(_art)

static func resolution(physical:Vector2i) -> Vector2i:
	var factor := minf(physical.x/1280.0,physical.y/720.0)
	var density := 1.5 if factor>=1.72 else (1.25 if factor>=1.26 else 1.0)
	return Vector2i(FRAME*density)

func _resize() -> void:
	if _port==null:
		return
	var size_px := resolution(DisplayServer.window_get_size())
	if _port.size!=size_px:
		_port.size = size_px
		_art.scale = FRAME/Vector2(size_px)
		_refresh()

func _notification(what:int) -> void:
	# 安卓切回前台时补一帧，静止页不必等到下次翻动才重新填好纹理。
	if what==NOTIFICATION_APPLICATION_RESUMED:
		_refresh()

func _refresh() -> void:
	if _port==null or _state==State.EMPTY:
		return
	if is_visible_in_tree():
		_frames += 1
		_port.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
