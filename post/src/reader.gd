extends RefCounted
## 家长同意、系统权限、单次收音三个步骤分开。切回前台或重开游戏不会自行收音。
const PERMISSION:="RECORD_AUDIO"
var backend
var activity
var status:="ready"
var elapsed:=0.0
var volume:=0.0
var requested:=false
var active:=false
var guard_time:=.27

func connect_android() -> bool:
	if backend!=null:return true
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	var runtime=Engine.get_singleton("AndroidRuntime")
	activity=runtime.getActivity()
	backend=JavaClassWrapper.wrap("org.littlelearninglab.voice.WishMic")
	return activity!=null and backend!=null

func transition(to:String) -> void:
	if status==to:return
	status=to
	elapsed=0
	if to!="listening":volume=0
	# 只记录收音阶段，避免将声音、识别内容或音量写入日志。
	if OS.has_feature("android"):print("WishPost MIC ",to)

func busy() -> bool:
	return status in ["arming","starting","listening","checking"]

func family_mode() -> bool:
	# 桌面端没有安卓识别组件，家长听完后单独确认，不伪造音节识别结果。
	return not OS.has_feature("android") and backend==null

func dialog() -> bool:
	return status in ["explain","request","denied","family"]

func cancel() -> void:
	if backend!=null and active:backend.cancel()
	active=false
	transition("ready")

func close() -> void:
	cancel()
	if backend!=null:backend.close()
	backend=null
	activity=null

func warm() -> void:
	if OS.has_feature("android") and connect_android():backend.warm(activity)

func tap(quiet_for:=.0) -> void:
	if busy() or dialog():return
	if family_mode():
		transition("family")
		return
	if not connect_android():
		transition("unavailable")
		return
	if not backend.granted(activity):
		transition("denied" if requested else "explain")
		return
	# 给外放的最后一小段缓冲留出时间。此后只能由这一轮的手动点击开始录入。
	guard_time=clampf(.29-quiet_for,.055,.29)
	transition("arming")

func ask() -> void:
	if status!="explain" and status!="denied":return
	if backend.granted(activity):
		transition("ready")
		return
	if status=="denied" and requested:
		transition("settings")
		backend.settings(activity)
		return
	requested=true
	transition("request")
	if OS.request_permission(PERMISSION) and backend.granted(activity):transition("ready")

func permission_result(permission:String,granted:bool) -> void:
	if not permission.ends_with(PERMISSION) or status!="request":return
	transition("ready" if granted else "denied")

func check_access() -> void:
	if status in ["request","settings","denied"] and backend!=null:
		if backend.granted(activity):transition("ready")
		elif status=="settings":transition("denied")

func poll(dt:float) -> int:
	# 系统授权框和分屏恢复时，首帧可能包含在后台停留的时间。
	elapsed+=minf(dt,.06 if status=="arming" else .10)
	if status=="request":
		if backend.granted(activity):transition("ready")
		elif elapsed>2.0:transition("denied")
		return -1
	if status=="settings" and elapsed>1.5:
		check_access()
		return -1
	if not busy():return -1
	if status=="arming":
		if elapsed>=guard_time:
			backend.begin(activity)
			active=true
			transition("starting")
		return -1
	if elapsed>8.5:
		cancel()
		transition("unavailable")
		return -1
	var result:int=backend.poll()
	var code:=result & 65535
	if code>=1 and code<=3:
		transition(["","starting","listening","checking"][code])
		if code==2:volume=clampf(float(result>>16)*.01,0,1)
		return -1
	backend.cancel()
	active=false
	if code>=10 and code<410:
		transition("heard")
		return code-10
	match code:
		4:transition("quiet")
		5:transition("retry")
		7:transition("denied")
		_:transition("unavailable")
	return -1
