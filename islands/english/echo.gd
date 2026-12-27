extends Node
## 回声模式只做即时回听。家长开关、系统授权和一次主动收音是三件独立的事。
signal changed(state:String)

const PERMISSION := "android.permission.RECORD_AUDIO"
const NATIVE_STATES := ["ready", "starting", "recording", "playing", "quiet", "unavailable", "denied"]
const LIMIT := 4.0
var status := "off"
var _enabled := false
var _waiting := false
var _blocked := false
var _had_permission := false
var _paused := false
var _unfocused := false
var _timeout := 0.0
var _bridge
var _activity

func _ready() -> void:
	get_tree().on_request_permissions_result.connect(_permission_result)
	set_process(false)
	if _enabled:_check()

func _exit_tree() -> void:
	if get_tree().on_request_permissions_result.is_connected(_permission_result):
		get_tree().on_request_permissions_result.disconnect(_permission_result)
	enable(false)
	_bridge=null
	_activity=null

func _connect_backend() -> bool:
	if _bridge!=null:return true
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	_activity=Engine.get_singleton("AndroidRuntime").getActivity()
	if _activity==null:return false
	_bridge=JavaClassWrapper.wrap("org.littlelearninglab.echo.EchoMic")
	return _bridge!=null

func supported() -> bool:
	# Godot 安卓授权回调会尝试激活引擎音频输入。若工程允许该行为，本模块禁止请求权限。
	if ProjectSettings.get_setting_with_override("audio/driver/enable_input")!=false:return false
	return _connect_backend() and _bridge.available(_activity)

func _change(next:String) -> void:
	set_process(next in ["request","starting","recording","playing"])
	if next==status:return
	status=next
	changed.emit(status)

func enable(on:bool) -> void:
	if not on:
		_enabled=false
		_waiting=false
		_blocked=false
		_had_permission=false
		cancel()
		return
	if _enabled:return
	_enabled=true
	if is_inside_tree():_check()

func _check() -> void:
	if not _enabled:
		_change("off")
	elif not supported():
		_change("unavailable")
	elif _bridge.granted(_activity):
		_had_permission=true
		_blocked=false
		_waiting=false
		_change("ready")
	elif _waiting:
		_change("request")
	else:
		# 曾经获准的权限在系统设置被撤回，不能把它当作初次访问再弹授权框。
		if _had_permission:_blocked=true
		_change("denied" if _blocked else "ready")

func busy() -> bool:
	return status in ["starting","recording","playing"]

func remaining() -> float:
	if status=="starting":return LIMIT
	if status!="recording" or _bridge==null:return 0.0
	return clampf(float(_bridge.remainingMs())*.001,0.0,LIMIT)

func cancel() -> void:
	if _bridge!=null and busy():_bridge.cancel()
	if not _enabled:_change("off")
	elif busy():_change("ready")
	# 系统权限框的失焦通知可能早于授权结果。取消录放不取消权限结果的接收。

func _ask_os() -> bool:
	return OS.request_permission(PERMISSION)

func tap() -> String:
	if not _enabled or not is_inside_tree() or _paused or _unfocused or _waiting:return status
	if status=="recording":
		_bridge.finish()
		return status
	if busy():
		cancel()
		return status
	if status in ["denied","unavailable"]:
		# 这些按钮当下并不表示“开始跟说”。设备恢复后只刷新界面，下一次点按才可收音。
		_check()
		return status
	if not supported():
		_change("unavailable")
		return status
	if not _bridge.granted(_activity):
		if _blocked or _had_permission:
			_blocked=true
			_change("denied")
			return status
		_waiting=true
		_timeout=2.0
		_change("request")
		if _enabled and _waiting:
			if not supported():
				_waiting=false
				_change("unavailable")
			elif _ask_os():_resolve_permission()
		# 即使系统同步返回已授权，也必须等下一次按键。
		return status
	_had_permission=true
	_blocked=false
	_change("starting")
	if _enabled and status=="starting" and not _paused and not _unfocused:
		_bridge.begin(_activity)
		_poll()
	return status

func _permission_result(permission:String,_granted:bool) -> void:
	if (permission==PERMISSION or permission=="RECORD_AUDIO") and _enabled and (_waiting or _blocked):
		# 排队的系统回调也可能在权限超时之后才到，此处只同步状态。
		_resolve_permission()

func _resolve_permission() -> void:
	_waiting=false
	_blocked=true
	_check()

func _poll() -> void:
	var code:int=_bridge.poll()
	if code<0 or code>=NATIVE_STATES.size():code=5
	if code==6:_blocked=true
	_change(NATIVE_STATES[code])

func _process(delta:float) -> void:
	if _paused or _unfocused or not _enabled:return
	if _waiting:
		_timeout-=minf(delta,.1)
		if _bridge.granted(_activity) or _timeout<=0.0:_resolve_permission()
	elif busy():_poll()

func _notification(what:int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if what==NOTIFICATION_APPLICATION_PAUSED:_paused=true
			else:_unfocused=true
			cancel()
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			if what==NOTIFICATION_APPLICATION_RESUMED:_paused=false
			else:_unfocused=false
			if not _paused and not _unfocused and _enabled and not busy():
				if _waiting:
					# 有的系统先恢复焦点再回调授权。短暂等待，超时后按实时权限作答。
					_timeout=.6
				_check()
