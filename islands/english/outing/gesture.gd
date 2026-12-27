extends RefCounted
## 手指离开前绝不提交。小镇转动、玩具操作、长按听词和跨街送物互斥，避免边滑边触发别的机关。
var held:=false
var origin:=Vector2.ZERO
var finger:=Vector2.ZERO
var age:=0.0
var started_msec:=0
var radius:=0.0
var target:=-1
var control:=""
var motion:=""
var preview:=false
var first_angle:=0.0
var preview_pod:=-1
var preview_spin:=0.0

func reset() -> void:
	held=false
	age=0
	started_msec=0
	radius=0
	target=-1
	control=""
	motion=""
	preview=false
	preview_pod=-1
	preview_spin=0.0

func cancel(g) -> void:
	if motion=="rotate":g.orbit.set_side(g.orbit.side)
	reset()

func looking_at(g) -> int:
	return preview_pod if motion=="show" and preview_pod>=0 else int(g.tray)

func spun_to(g) -> float:
	return preview_spin if motion=="show" else float(g.spin)

func tick(g,dt:float) -> void:
	if not held:return
	# 低帧率下只累计动画步长会把长按错当成一次选取。
	age=maxf(age+dt,(Time.get_ticks_msec()-started_msec)*.001)
	if age<0.58 or preview or motion!="" or radius>23:return
	if target>=0 and g.page=="street" and g.orbit.front(target) and g.trail.word_at(target)!="":
		preview=true
		g.listen(target)
	elif control=="bag" and not g.trail.pocket.is_empty():
		preview=true
		g.unpack_voice()

func feed(g,kind:String,p:Vector2) -> void:
	match kind:
		"cancel":cancel(g)
		"down":
			cancel(g)
			held=true
			started_msec=Time.get_ticks_msec()
			origin=p
			finger=p
			first_angle=g.spin
			g.idle=0
			control=g.button_at(p)
			if control!="" and control!="bag" and control!="prize" and not control.begins_with("pod_"):
				motion="button"
			elif g.page=="street":
				if g.orbit.turning:motion="wait"
				elif control=="":target=g.orbit.hit(p)
		"move":if held:_track(g,p)
		"up":
			if not held:return
			_track(g,p)
			tick(g,0.0)
			_release(g,p)
			reset()

func _track(g,p:Vector2) -> void:
	finger=p
	# 本次按下已经用于点读。即使听完后手指滑向另一个目标，也只允许松手退出试听。
	if preview:return
	var delta:=finger-origin
	radius=maxf(radius,delta.length())
	if radius<24:return
	if motion=="":
		if g.page!="street":
			if control=="prize" or control.begins_with("pod_"):
				motion="show"
				if control.begins_with("pod_"):
					preview_pod=int(control.get_slice("_",1))
					if preview_pod!=g.tray:first_angle=0.0
			elif g.page=="album" and absf(delta.x)>absf(delta.y):motion="browse"
		elif control=="bag" and not g.trail.pocket.is_empty():motion="carry"
		elif target>=0 and g.orbit.front(target) and target==g.trail.focus():
			if g.trail.verb() in ["pair","pour"]:motion="match"
			elif g.trail.verb()=="take":motion="pack"
			elif g.trail.guidance() in ["open","sweep","twist","lift","pull"]:motion="play"
		if motion=="" and g.page=="street" and absf(delta.x)>absf(delta.y)*1.1:motion="rotate"
	if motion=="play" and g.trail.guidance() in ["open","lift","pull"]:
		# 从正好能掀开的盒子开始横滑，仍允许孩子换街，不能把换街当开盖。
		if absf(delta.x)>135 and absf(delta.x)>absf(delta.y)*1.8:motion="rotate"
	if motion=="rotate":g.orbit.drag(delta.x)
	elif motion=="show":preview_spin=first_angle+delta.x*0.013

func _release(g,p:Vector2) -> void:
	if preview:return
	var delta:=p-origin
	if motion=="rotate":
		g.rotate_release(delta.x)
		return
	if motion=="browse":
		if absf(delta.x)>86:g.press("next" if delta.x<0 else "prev")
		return
	if motion=="show":
		# 旋转任意一个橱窗都能直接拿起它。中途收到系统取消事件则维持原有选择和角度。
		if preview_pod>=0 and preview_pod!=g.tray:g.press(control)
		g.spin=preview_spin
		return
	if motion=="wait":return
	if motion=="carry":
		if g.orbit.front(g.trail.focus()) and p.distance_to(g.orbit.point(g.trail.focus()))<=135:
			if g.trail.verb()=="give":g.act(g.trail.focus())
			elif g.trail.verb()=="ride":g.act(g.trail.focus())
		return
	if control!="":
		if g.button_at(p)==control:g.press(control)
		return
	if g.page!="street" or target<0 or g.button_at(p)!="" and motion!="pack":return
	if not g.orbit.front(target):
		if radius<65:g.navigate(floori(target/3.0))
		return
	if motion=="match":
		if p.distance_to(g.orbit.point(g.trail.partner()))<=126:
			g.act(target,g.trail.partner())
		elif radius<78:g.pick(target)
		else:g.highlight_source(target)
		return
	if motion=="pack":
		if g.button_at(p)=="bag" or (p.y>228 and p.y<575 and delta.length()<128):
			g.act(target)
		elif radius>85:g.highlight_source(target)
		return
	if motion=="play":
		if p.x>=122 and p.x<1158 and p.y>=205 and p.y<=607:g.act(target)
		return
	if radius<76 or g.orbit.hit(p)==target:g.pick(target)
