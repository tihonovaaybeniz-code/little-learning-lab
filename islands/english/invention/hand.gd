extends RefCounted
## 记录按下时的对象。滑出普通按钮后即使滑回来也不触发，横穿别的玩具不改变起点。
const Rack=preload("res://english/invention/layout.gd")
var key:=""
var origin:=Vector2.ZERO
var point:=Vector2.ZERO
var drag:=false
var preview:=false
var canceled:=false
var held:=0.0
var started_msec:=0
var aim:=-1
var turn:=0.0
var offset:=Vector2.ZERO

func clear() -> void:
	key=""
	drag=false
	preview=false
	canceled=false
	held=0
	started_msec=0
	aim=-1
	turn=0
	offset=Vector2.ZERO

func down(g,p:Vector2) -> void:
	clear()
	started_msec=Time.get_ticks_msec()
	origin=p
	point=p
	key=Rack.hit(g,p)
	if key=="hook":aim=Rack.align(g.book,p)
	if key.begins_with("item"):
		# 从玩具边缘捏住时保留手指偏移，拖远后再逐渐收回中心。
		offset=Rack.source(g.book,int(key.right(1)))-p

func pressed(action:String) -> bool:
	return key==action and not canceled

func tick(g,dt:float) -> void:
	if key.is_empty() or drag or preview or canceled:return
	# 主场景会限制慢帧的动画步长，手指按住的实际时间不能跟着缩短。
	held=maxf(held+dt,(Time.get_ticks_msec()-started_msec)*.001)
	if held<.57:return
	if key.begins_with("item"):
		preview=true
		g.hear_toy(int(key.right(1)))
	elif key=="hook":
		preview=true
		g.coach()
	elif key.begins_with("topic"):
		preview=true
		g.hear_group(int(key.right(1)))

func update(g,p:Vector2) -> void:
	if canceled or key.is_empty():return
	if not p.is_finite() or not Rack.in_play_area(g,p):
		canceled=true
		return
	point=p
	var delta:=point-origin
	var travel:=delta.length()
	var item:=key.begins_with("item")
	var gift:=key.begins_with("gift")
	var crane:=key=="hook"
	if not item and not gift and not crane:
		if travel>47 or not Rack.button_has_point(g,key,p):canceled=true
		return
	if p.y>=600:
		canceled=true
		return
	if not drag and travel<26.0:return
	var index:=-1 if crane else int(key.right(1))
	if item and index in g.book.taken:
		canceled=true
		return
	if not drag:
		drag=true
		g.finish_ride()
	if gift:
		if not Rack.RECEIVER.has_point(p):
			canceled=true
			return
		turn=clampf(delta.x*.018,-TAU,TAU)
	elif crane:
		aim=Rack.align(g.book,p)
		g.arm.guide(g.book,aim,p,false,g.motion)
	else:
		aim=index
		var landing:=Rack.RECEIVER.has_point(p)
		var follow:=p if landing else p+offset*(1.0-smoothstep(30.0,160.0,travel))
		g.arm.guide(g.book,index,follow,true,g.motion)

func release(g) -> String:
	# 松手可能先于下一帧。先补算试听，再决定是否选择，拖动、取消沿用原规则。
	tick(g,0.0)
	if canceled or key.is_empty() or (preview and not drag):return ""
	if key=="hook":
		if not drag:return key
		if origin.distance_to(point)<48:return ""
		return "item"+str(aim) if aim>=0 else ""
	if key.begins_with("item"):
		if drag:return key if Rack.RECEIVER.has_point(point) else ""
		return key if Rack.region(g.book,key).has_point(point) else ""
	if key.begins_with("gift") and drag:return ""
	return key
