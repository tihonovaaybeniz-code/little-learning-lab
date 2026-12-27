extends RefCounted
## 所有场景共用一名调度员。单次只保留当前手指的状态，不在场景里启动异步计时器。
const Lex:=preload("res://english/lexicon.gd")
# 16:10 平板与宽屏手机底部边缘触控上限，仅在当前可见 bounds 内扩展，不动 1280×720 视觉布局。
const EDGE_BOTTOM:=748.0

var g
var held:=-1
var finger:=Vector2.ZERO
var origin:=Vector2.ZERO
var travelled:=0.0
var press_age:=0.0
var _pressed_at:=0

func _init(session) -> void:
	g=session

func begin() -> void:
	cancel()

func cue() -> Array:
	return [g.sentence(g.focus)]

func muted() -> bool:
	return g.hub.has_method("voice_enabled") and not g.hub.voice_enabled()

func paint() -> void:
	pass

func tick(_dt:float) -> void:
	pass

func touch(_kind:String,_p:Vector2) -> void:
	pass

func cancel() -> void:
	held=-1
	travelled=0.0
	press_age=0.0

func start(index:int,p:Vector2) -> void:
	held=index
	origin=p
	finger=p
	travelled=0.0

func start_timed(index:int,p:Vector2) -> void:
	start(index,p)
	press_age=0.0
	_pressed_at=Time.get_ticks_msec()

func held_seconds(dt:float) -> float:
	# 主控限制了每帧步长。长按试听还要看实际按住多久，避免低帧率时松手反而选中。
	press_age=maxf(press_age+dt,(Time.get_ticks_msec()-_pressed_at)*0.001)
	return press_age

func move(p:Vector2) -> void:
	travelled+=finger.distance_to(p)
	finger=p

func near(items:Array,point:Vector2,radius:float) -> int:
	var nearest:=-1
	var distance:=radius
	for i in items.size():
		var d:float=point.distance_to(items[i])
		if d<distance:
			nearest=i
			distance=d
	return nearest

func place(index:int,total:int,y:float,spacing:float=288.0) -> Vector2:
	return Vector2(640+(float(index)-(total-1)*0.5)*spacing,y)

func visible_bounds() -> Rect2:
	var hub=g.get("hub") if g!=null else null
	if hub!=null:
		var b=hub.get("bounds")
		if b is Rect2 and b.size.x>0.0 and b.size.y>0.0 and b.position.is_finite() and b.size.is_finite():
			return b
	return Rect2(Vector2.ZERO,Vector2(1280.0,720.0))

func in_bottom_edge(p:Vector2,left:float,right:float,top:float) -> bool:
	if not p.is_finite():return false
	var vis:=visible_bounds()
	if not vis.has_point(p):return false
	return p.x>=left and p.x<right and p.y>=top and p.y<=minf(vis.end.y,EDGE_BOTTOM)
