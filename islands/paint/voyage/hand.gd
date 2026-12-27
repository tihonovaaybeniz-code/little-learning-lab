extends RefCounted
## 按下只认一个对象。长按试听、离开后滑回和取消都不会触发普通按钮。
const Layout = preload("res://paint/voyage/layout.gd")
const Water = preload("res://paint/voyage/water.gd")
var pressed := ""
var finger := Vector2.ZERO
var origin := Vector2.ZERO
var held := 0.0
var down_at := 0
var slipped := false
var heard := false
var far := 0.0
var angle := 0.0
var tilt := 0.0
var borrowed := {}
var boxes := {}

func touch(g, kind: String, p: Vector2) -> void:
	if kind=="cancel" or not p.is_finite():
		cancel(g)
		return
	if kind=="down":
		if not pressed.is_empty():cancel(g)
		_down(g,p)
	elif not pressed.is_empty():
		_move(g,p)
		if kind=="up":
			# 低帧率时按真实按住时长补判试听，不用补帧增粗孩子的线条。
			if pressed!="ink":tick(g,0.0)
			_up(g)

func _down(g, p: Vector2) -> void:
	g.busy()
	down_at=Time.get_ticks_msec()
	pressed=""
	heard=false
	slipped=false
	held=0.0
	far=0.0
	origin=p
	finger=p
	boxes=Layout.active(g)
	pressed=Layout.hit(boxes,p)
	if not pressed.is_empty() or not g.modal.is_empty():return
	match g.page:
		"studio":
			if not Layout.PAINT.has_point(p):return
			if g.sketch.start(p-Water.BOARD):
				pressed="ink"
				_sound(g)
			else:pressed="miss"
		"sea":
			if not Water.VIEW.has_point(p):return
			pressed="water"
			g.water.down(p)
		"choice","album":
			if Layout.DISPLAY.has_point(p) and not g.items.is_empty():pressed="carousel"
		"spin":
			if p.y>=100 and p.y<=594:
				pressed="spin_body"
				angle=g.turn
				tilt=g.pitch
				g.turning=false
				g.turn_left=0.0

func _sound(g) -> void:
	g.hub.fx(["brush","brush","stamp","erase"][g.sketch.tool])

func _move(g, p: Vector2) -> void:
	finger=p
	var d := p-origin
	far=maxf(far,d.length())
	match pressed:
		"ink":
			g.sketch.stroke(p-Water.BOARD)
			g.stage.changed()
		"water":g.water.move(p)
		"spin_body":
			if far>=8.0:
				g.turn=fposmod(angle+d.x*0.0116,TAU)
				g.pitch=clampf(tilt+d.y*0.0064,-0.76,0.76)
		"hold":
			if far>22 or not boxes.hold.has_point(p):
				slipped=true
				held=0
		"seek":
			if absf(d.y)>62:slipped=true
		_:
			if far>29.0:slipped=true
			if boxes.has(pressed) and not boxes[pressed].grow(8).has_point(p):slipped=true
			# 也能直接把一杯颜料拖到伙伴身上。没有落笔便取消时，原笔和颜色保持不动。
			if heard or not pressed.begins_with("color/") or g.sketch.painting_base:return
			if not Layout.PAINT.has_point(p) or far<40 or not g.sketch.pattern.covers(p-Water.BOARD):return
			borrowed={"tool":g.sketch.tool,"hue":g.sketch.hue}
			g.sketch.tint(int(pressed.get_slice("/",1)))
			if g.sketch.start(p-Water.BOARD):
				pressed="ink"
				_sound(g)
				origin=p
				far=0.0
				held=0.0
			else:_restore(g)

func _restore(g) -> void:
	if borrowed.is_empty():return
	g.sketch.hue=borrowed.hue
	g.sketch.tool=borrowed.tool
	borrowed={}

func _up(g) -> void:
	var tag := pressed
	var delta := finger-origin
	var listened := heard
	var clean := not heard and not slipped
	var ready := held>=Layout.HOLD
	pressed=""
	held=0
	heard=false
	borrowed={}
	if tag=="ink":
		var mark: Dictionary=g.sketch.live
		var over: bool=g.sketch.over
		if g.sketch.commit():g.finished_mark(mark,over)
		return
	if tag=="water":
		if listened:
			g.water.cancel()
			return
		if not Water.FIELD.grow(25).has_point(finger):
			g.water.cancel()
			return
		g.water_input(g.water.up(finger))
		return
	if tag=="miss":
		if far<21.0:g.missed()
		return
	if tag=="spin_body":return
	if tag in ["carousel","before","after"] and not g.items.is_empty():
		if absf(delta.x)>88 and absf(delta.x)>1.5*absf(delta.y) and not listened:
			g.slide(1 if delta.x<0 else -1)
			return
		if tag=="carousel":
			if clean and far<=23.0:g.describe_view()
			return
	if not boxes.has(tag):return
	if tag=="seek":
		if not slipped and boxes[tag].grow(8).has_point(finger):
			var f := clampf(inverse_lerp(339,807,finger.x),0.0,1.0)
			g.show_index(roundi(f*(g.items.size()-1)))
		return
	if not clean or not boxes[tag].has_point(finger):return
	if tag=="hold" and not ready:
		g.speak("store")
		return
	g.action(tag)

func cancel(g) -> void:
	if pressed=="ink":
		if g.sketch.interrupt():g.changed_picture(true)
		else:_restore(g)
	elif pressed=="water":g.water.cancel()
	pressed=""
	borrowed={}
	boxes={}
	slipped=false
	heard=false
	held=0
	g.stage.changed()

func tick(g, dt: float) -> void:
	if pressed.is_empty():return
	var previous := held
	held=maxf(held+dt,(Time.get_ticks_msec()-down_at)*.001)
	if pressed=="ink":
		var before: float=g.sketch.live.radius
		g.sketch.grow(dt)
		if not is_equal_approx(before,g.sketch.live.radius):g.stage.changed()
		return
	if slipped or heard:return
	if pressed=="hold":
		if held>=Layout.HOLD:
			# 必须在同一按钮内松手，倒计时结束本身不会移走画。这里的提示也不算试听。
			if previous<Layout.HOLD:
				g.hub.fx("snap")
				g.speak("release")
		return
	if held<Layout.LISTEN:return
	if pressed=="water" and g.water.mode!="feed" and not g.water.dragging and g.water.touched>=0:
		heard=true
		g.say(g.Lines.PICK[g.water.members[g.water.touched].kind])
		g.water.cancel()
		return
	if not boxes.has(pressed) or pressed=="seek":return
	heard=true
	g.listen(pressed)
