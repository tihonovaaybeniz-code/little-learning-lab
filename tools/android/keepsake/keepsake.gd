extends RefCounted
## 仅导出一张已获同意的画纸。默认没有许可，任何其他操作都不能触发保存。

const MAX_BYTES := 8*1024*1024
const STATES := ["off","ready","saving","saved","unsupported","invalid","failed"]
var status := "off"
var _ticket := 0
var _bridge
var _activity

func _connect_backend() -> bool:
	if _bridge!=null:return true
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	_activity=Engine.get_singleton("AndroidRuntime").getActivity()
	if _activity==null:return false
	_bridge=JavaClassWrapper.wrap("org.littlelearninglab.keepsake.Keepsake")
	return _bridge!=null

func supported() -> bool:
	return _connect_backend() and _bridge.available(_activity)

func enable(on:bool) -> String:
	# 已明确提交的写入由后台事务自行完成。这里不能中断发布，也不排队下一次保存。
	if status=="saving":return status
	if _ticket>0:
		_bridge.disarm(_ticket)
		_ticket=0
	if not on:
		status="off"
	elif not supported():
		status="unsupported"
	else:
		_ticket=_bridge.arm(_activity)
		status="ready" if _ticket>0 else "failed"
	return status

func save(data:PackedByteArray) -> String:
	if status!="ready" or _ticket<=0:return status
	if data.size()<32 or data.size()>MAX_BYTES:
		_bridge.disarm(_ticket)
		_ticket=0
		status="invalid"
		return status
	status="saving"
	return _result(_bridge.save(_activity,_ticket,data))

func poll() -> String:
	if status=="saving":return _result(_bridge.poll(_ticket))
	return status

func _result(code:int) -> String:
	if code==2:return "saving"
	# 成功、失败和格式拒绝都用完本次许可。保留结果供主控显示，禁止自动重试。
	if _ticket>0:_bridge.disarm(_ticket)
	_ticket=0
	status=STATES[code] if code>=3 and code<STATES.size() else "failed"
	return status
