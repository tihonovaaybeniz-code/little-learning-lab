extends RefCounted
## 手指编号没有上限。只在明确的按下事件分配起始岸，滑出后一直取消到本次抬起。
## 中间和切页操作独占这一拍，防止第二指的旧抬手穿透到另一张图纸或启动试车。
const HOLD:=.58
const SLOP:=29.0
var active:={}
var pressed:={}

func cancel(g) -> void:
	if active.is_empty():return
	active.clear()
	pressed.clear()
	g.press_changed()

func _time(t:Dictionary) -> float:
	return maxf(t.dt,(Time.get_ticks_msec()-int(t.when))*.001)

func _listen(g,t:Dictionary) -> void:
	if t.preview or t.dead or _time(t)<HOLD:return
	t.preview=true
	pressed.erase(t.id)
	g.press_changed()
	g.preview(t.id)

func tick(g,dt:float) -> void:
	for t in active.values():
		t.dt+=dt
		_listen(g,t)

func contact(g,key:int,kind:String,p:Vector2) -> void:
	if kind=="down":
		if active.size()>=2 or active.has(key) or not p.is_finite():return
		var id:String=g.ui.hit(p)
		if id.is_empty():return
		var lane:int=g.ui.zones[id].lane
		for previous in active.values():
			if lane<0 or previous.lane<0 or previous.lane==lane:return
		active[key]={"id":id,"lane":lane,"start":p,"when":Time.get_ticks_msec(),
			"dt":0.0,"dead":false,"preview":false}
		pressed[id]=true
		g.start_touch()
		g.press_changed()
		return
	if not active.has(key) or kind not in ["move","up","cancel"]:return
	var t:Dictionary=active[key]
	if not t.dead and (kind=="cancel" or not p.is_finite() or p.distance_to(t.start)>SLOP or g.ui.hit(p)!=t.id):
		t.dead=true
		pressed.erase(t.id)
		g.press_changed()
	if kind=="move":return
	# 低帧率时 down 和 up 可能挤在同一帧，补判长按后再决定是否安装。
	if kind=="up":_listen(g,t)
	active.erase(key)
	pressed.erase(t.id)
	g.press_changed()
	if kind=="up" and not t.dead and not t.preview:g.tap(t.id)
