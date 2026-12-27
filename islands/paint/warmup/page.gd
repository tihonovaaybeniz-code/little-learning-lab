extends RefCounted
## 飞行图上的每张卡单独留墨，换图再回来时从同一架飞机接着画。
const Route := preload("res://paint/warmup/route.gd")
const Mark := preload("res://paint/warmup/mark.gd")
const GUIDE_POINTS := 288
const FREE_POINTS := 960
const GUIDE_STROKES := 40
const FREE_STROKES := 64

var route := Route.new()
var free_draw := false
var strokes: Array[Mark] = []
var undone: Array[Mark] = []
var count := 0
var encoded := ""

func prepare(id:int) -> void:
	free_draw=Route.free_page(id)
	if id<Route.BASIC:route.make(id)

func passed() -> int:
	return 0 if strokes.is_empty() else strokes[-1].passed

func done() -> bool:
	return not route.gates.is_empty() and passed()>=route.gates.size()

func head() -> Vector2:
	return route.start() if strokes.is_empty() else strokes[-1].points[-1]

func room() -> int:
	return (FREE_POINTS if free_draw else GUIDE_POINTS)-count

func has_art() -> bool:
	return not strokes.is_empty() or not undone.is_empty()

func full() -> bool:
	return room()<(1 if free_draw else 2) or strokes.size()>=(FREE_STROKES if free_draw else GUIDE_STROKES)

func _append(mark:Mark) -> void:
	strokes.append(mark)
	count+=mark.points.size()
	encoded+=mark.encode()

func put(mark:Mark) -> bool:
	if done() or full() or mark.points.is_empty() or mark.points.size()>mini(room(),Mark.MAX_POINTS):return false
	if mark.before!=passed() or mark.brush<0 or mark.brush>=4:return false
	if not free_draw:
		if route.gates.is_empty() or mark.points[0]!=head() or mark.extent<Mark.MIN_MOVE:return false
	_append(mark)
	undone.clear()
	return true

func step(redo:bool) -> bool:
	if redo:
		if undone.is_empty():return false
		_append(undone.pop_back())
	else:
		if strokes.is_empty():return false
		var mark:Mark=strokes.pop_back()
		undone.append(mark)
		count-=mark.points.size()
		encoded=encoded.left(count*4)
	return true

func clear() -> void:
	strokes.clear()
	undone.clear()
	count=0
	encoded=""

func pending() -> String:
	# 撤回时只移动笔画的归属，待重做的点也计入整张画纸的上限。
	var text:=""
	for i in range(undone.size()-1,-1,-1):text+=undone[i].encode()
	return text

func _read(text:String) -> bool:
	if text.is_empty():return true
	var original:=encoded
	if text.length()>4*room():return false
	var pieces:=Mark.decode(text)
	if pieces.is_empty():return false
	for pair in pieces:
		var mark:=Mark.new()
		mark.trace(pair[0],pair[1],route,passed())
		if not put(mark):return false
	return encoded==original+text

func restore(text:String,redo:String="") -> bool:
	if not _read(text):return false
	var end:=strokes.size()
	# 先按原顺序验证所有笔迹，再倒退到上一次停下的笔画，防止重做时跳门。
	if not _read(redo):return false
	while strokes.size()>end:step(false)
	return true

func longest() -> Mark:
	var best:Mark
	for mark in strokes:
		if best==null or mark.length>=best.length:best=mark
	return best
