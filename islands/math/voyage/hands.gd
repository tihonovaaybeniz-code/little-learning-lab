extends RefCounted
## 普通操作只接受同一目标上的短按。长按只试听，拖动换位只能在已排好的箭头间结束。
const HOLD:=.58
const SLOP:=29.0
var key:=""
var origin:=Vector2.ZERO
var point:=Vector2.ZERO
var duration:=0.0
var heard:=false
var wandering:=false
var dragging:=false
var down_at:=0

func cancel() -> void:
	key=""
	duration=0
	heard=false
	dragging=false
	wandering=false
	down_at=0

func _age() -> float:
	return maxf(duration,(Time.get_ticks_msec()-down_at)*.001)

func tick(g,dt:float) -> void:
	if key.is_empty() or wandering or heard:return
	duration+=dt
	if _age()>=HOLD:
		heard=true
		g.preview(key)

func touch(g,kind:String,p:Vector2) -> void:
	if kind=="cancel":
		cancel()
		return
	if kind=="down":
		cancel()
		key=g.controls.hit(p)
		origin=p
		point=p
		down_at=Time.get_ticks_msec()
		if not key.is_empty():g.start_touch(key)
		return
	if key.is_empty():return
	point=p
	if not heard and point.distance_to(origin)>SLOP:
		if not wandering:
			dragging=key.begins_with("slot/") and _age()<HOLD and kind=="move"
		wandering=true
		# 离开箭头托盘取消本次重排，即使随后滑回来也不代替点击。
		if not g.controls.TAPE.grow(24).has_point(p):dragging=false
	if kind!="up":return
	var pressed:=key
	var listen:=not heard and not wandering and _age()>=HOLD
	var click:bool=not heard and not wandering and not listen and g.controls.allowed(pressed,p)
	var swap:=dragging and not heard
	cancel()
	if listen:g.preview(pressed)
	elif click:g.act(pressed)
	elif swap:
		var target:String=g.controls.hit(p)
		if target.begins_with("slot/") and target!=pressed:
			g.swap_slots(int(pressed.get_slice("/",1)),int(target.get_slice("/",1)))
