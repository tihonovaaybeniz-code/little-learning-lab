extends Node
## 只接收画册里的一幅画。临时画纸独占二维画布，不读取当前屏幕、系统相册或麦克风。
const Paper = preload("res://paint/paper.gd")
const Sheet = preload("res://paint/sheet.gd")
const FILE = "res://paint/prints/keepsake.gd"
const FACTOR := 2
const PRESS := 2.5
const MAX_HOLD_STEP := 0.45
const CONFIRM := "请爸爸妈妈看看这幅画，再决定要不要保存到相册。"
const DONE := "画作已存到系统相册，画册里的原画也还在。"
const FAIL := "这次没有存到相册，原画还在画册里。"
const OLD := "这台设备暂时不能导出，画还在画册里。"
var state := "idle"
var bridge
var canvas:SubViewport
var worker:Thread
var generation := 0
var allowed := false
var held := 0.0
var last_hold_msec := 0

static func voices() -> Array:
	return [CONFIRM,DONE,FAIL,OLD]

func active() -> bool:
	return state in ["preparing","encoding","saving"]

func _ready() -> void:
	if OS.has_feature("android") and ResourceLoader.exists(FILE):
		bridge = load(FILE).new()
	set_process(false)

func explain() -> void:
	if active() or worker!=null:return
	cancel_press()
	state = "confirm" if bridge!=null and bridge.supported() else "unsupported"

func cancel_press() -> void:
	allowed = false
	held = 0.0
	last_hold_msec = 0

func press() -> void:
	cancel_press()
	if state=="confirm":
		allowed = true
		last_hold_msec = Time.get_ticks_msec()

func _sync_press(dt:float=0.0) -> void:
	if not allowed or state!="confirm":return
	var now := Time.get_ticks_msec()
	var dt_step := clampf(dt,0.0,.1) if is_finite(dt) else 0.0
	# 分段单调时钟增量并封顶单步，既补偿持续慢帧又阻断单帧假死下离线长按误放行，不触碰相册通道。
	var wall_step := clampf(float(now-last_hold_msec)/1000.0,0.0,MAX_HOLD_STEP)
	last_hold_msec = now
	held = minf(PRESS,held+maxf(dt_step,wall_step))
	if held+0.000001>=PRESS:held = PRESS

func advance(dt:float) -> void:
	_sync_press(dt)

func confirm(item:Dictionary) -> bool:
	_sync_press(0.0)
	var ready := allowed and held>=PRESS and state=="confirm"
	cancel_press()
	if not ready:return false
	if not item.has("base") or not item.get("marks") is Array or item.marks.is_empty():
		state = "invalid"
		return false
	if bridge==null or not bridge.supported():
		state = "unsupported"
		return false
	# 先锁定选中的画。即使孩子随后换了一幅，也不能改变已同意导出的内容。
	state = "preparing"
	generation += 1
	_prepare(item.duplicate(true),generation)
	return true

func _prepare(item:Dictionary,token:int) -> void:
	canvas = SubViewport.new()
	canvas.disable_3d = true
	canvas.size = Vector2i(Sheet.SIZE)*FACTOR
	canvas.transparent_bg = false
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(canvas)
	var leaf = Paper.new()
	leaf.scale = Vector2.ONE*FACTOR
	canvas.add_child(leaf)
	leaf.view(item,false)
	# 静止的原始矢量笔迹和底纸只有这一层，无操作按钮、角色、指针或完成特效。
	await RenderingServer.frame_post_draw
	if token!=generation or state!="preparing":return
	var picture:Image = canvas.get_texture().get_image()
	_release_canvas()
	if picture==null or picture.is_empty() or picture.get_size()!=Vector2i(Sheet.SIZE)*FACTOR:
		state = "failed"
		return
	worker = Thread.new()
	state = "encoding"
	if worker.start(_encode.bind(picture))!=OK:
		worker = null
		state = "failed"
	else:
		set_process(true)

static func _encode(picture:Image) -> PackedByteArray:
	# 编码在工作线程中完成，期间不碰场景树或系统相册。
	if picture.get_format()!=Image.FORMAT_RGB8:picture.convert(Image.FORMAT_RGB8)
	return picture.save_png_to_buffer()

func _submit(bytes:PackedByteArray) -> void:
	if state!="encoding" or bridge==null:return
	if bytes.is_empty() or bytes.size()>8*1024*1024:
		state = "invalid"
		return
	if bridge.enable(true)!="ready":
		state = "failed"
		return
	state = bridge.save(bytes)

func _process(_dt:float) -> void:
	if worker!=null:
		if worker.is_alive():return
		var encoded = worker.wait_to_finish()
		worker = null
		if state=="encoding":
			if encoded is PackedByteArray:_submit(encoded)
			else:state = "failed"
	if state=="saving":
		state = bridge.poll()
		if state=="off":state = "failed"
	if not active():set_process(false)

func _release_canvas() -> void:
	if canvas!=null:
		canvas.queue_free()
		canvas = null

func _interrupt() -> void:
	cancel_press()
	# 只有系统已经接手的一笔写入可在后台完成，未提交的授权和长按立即作废。
	if state in ["preparing","encoding"]:
		generation += 1
		_release_canvas()
		state = "failed"

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_interrupt()

func _exit_tree() -> void:
	_interrupt()
	if worker!=null and worker.is_started():worker.wait_to_finish()
	worker = null
	if bridge!=null:bridge.enable(false)
