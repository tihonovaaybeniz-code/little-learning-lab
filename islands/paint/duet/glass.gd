extends RefCounted
## 每一笔存窗片本地坐标。转完再添一笔，手下的点要先撤销窗片的转角。
## 笔画只在抬手时提交，撤销、重做和未完成的轨迹均按窗片分开。
const Layout = preload("res://paint/duet/layout.gd")
const Themes = preload("res://paint/duet/themes.gd")
const SPINS := 120
const MAX_MARKS := 128
const MAX_POINTS := 6000
const MAX_PER_LINE := 400
const MAX_DABS := 8600
const MAX_GEMS := 960
const STEPS := [[3.8,33.0,66.0],[2.8,34.0,66.0]]
const RADII := [[13.5,12.5,31.0],[7.8,14.5,31.0]]
const MAX_UNDO := 128

var world := 0
var work := {}
var pending := [{},{}]
var redos := [[],[]]
var cost := [Vector3.ZERO,Vector3.ZERO]
var live_cost := [Vector3.ZERO,Vector3.ZERO]
var sealed := [false,false]
var long_line := [false,false]

static func fresh(island: int) -> Dictionary:
	return {
		"tools":[2,2],"hues":[Themes.hue(island,0),Themes.hue(island,1)],
		"repeat":[false,false],"ghost":true,"angles":[0,0],"light":0,"marks":[[],[]]
	}

static func angle(value: int) -> float:
	return value*TAU/SPINS

static func number(value, low: int, high: int) -> bool:
	return value is int and value>=low and value<=high

static func valid(data, island: int) -> bool:
	if not number(island,0,19) or not data is Dictionary or data.size()!=7:return false
	if not data.get("ghost") is bool or not number(data.get("light"),0,2):return false
	for key in ["tools","hues","repeat","angles","marks"]:
		if not data.get(key) is Array or data[key].size()!=2:return false
	for side in 2:
		if not number(data.tools[side],0,2) or not number(data.hues[side],0,5):return false
		if not data.repeat[side] is bool or not number(data.angles[side],0,SPINS-1):return false
		var layer=data.marks[side]
		if not layer is Array or layer.size()>MAX_MARKS:return false
		var total := Vector3.ZERO
		for item in layer:
			if not item is Dictionary or item.size()!=4:return false
			if not number(item.get("tool"),0,2) or not number(item.get("hue"),0,5):return false
			if not item.get("copies") is int or item.copies not in [1,Themes.petals(island)]:return false
			var points=item.get("points")
			if not points is PackedVector2Array or points.is_empty() or points.size()>MAX_PER_LINE:return false
			total+=_first(item)
			var reach := radius(side,item.tool)
			var prev: Vector2=points[0]
			for i in points.size():
				var p: Vector2=points[i]
				if i>0 and p.distance_squared_to(prev)<8.99:return false
				if not p.is_finite() or p.length()>reach+.005:return false
				total+=_distance(prev,p,side,item)
				prev=p
			if not _fits(total):return false
	return true

static func radius(side: int, tool: int) -> float:
	return Layout.GLASS-float(RADII[side][tool])-1.5

static func _first(item: Dictionary) -> Vector3:
	return Vector3(1,item.copies,(item.copies if item.tool==2 else 0))

static func _distance(a: Vector2, b: Vector2, side: int, item: Dictionary) -> Vector3:
	if a==b:return Vector3.ZERO
	var steps := ceilf(a.distance_to(b)*item.copies*16.0/STEPS[side][item.tool])/16.0
	return Vector3(1,steps,steps if item.tool==2 else 0.0)

static func _fits(value: Vector3) -> bool:
	return value.x<=MAX_POINTS and value.y<=MAX_DABS and value.z<=MAX_GEMS

static func _measure(item: Dictionary, side: int) -> Vector3:
	var value := _first(item)
	var points: PackedVector2Array=item.points
	for i in range(1,points.size()):value+=_distance(points[i-1],points[i],side,item)
	return value

static func ready(data: Dictionary) -> bool:
	return not data.marks[0].is_empty() and not data.marks[1].is_empty()

func open(island: int, data: Dictionary = {}) -> void:
	world=island
	work=fresh(world) if data.is_empty() else data
	for side in 2:
		_reset(side)
		redos[side].clear()
		cost[side]=Vector3.ZERO
		for mark in work.marks[side]:cost[side]+=_measure(mark,side)

func _reset(side: int) -> void:
	pending[side]={}
	live_cost[side]=Vector3.ZERO
	sealed[side]=false
	long_line[side]=false

func local(side: int, p: Vector2) -> Vector2:
	var reach := radius(side,work.tools[side])
	return (p-Layout.CENTERS[side]).limit_length(reach).rotated(-angle(work.angles[side]))

func begin(side: int, p: Vector2) -> bool:
	if not p.is_finite() or not pending[side].is_empty():return false
	if p.distance_to(Layout.CENTERS[side])>Layout.REACH:return false
	var mark := {"tool":work.tools[side],"hue":work.hues[side],
		"copies":Themes.petals(world) if work.repeat[side] else 1,"points":PackedVector2Array([local(side,p)])}
	if work.marks[side].size()>=MAX_MARKS or not _fits(cost[side]+_first(mark)):return false
	_reset(side)
	pending[side]=mark
	live_cost[side]=_first(mark)
	return true

func move(side: int, p: Vector2) -> bool:
	var mark: Dictionary=pending[side]
	if mark.is_empty() or sealed[side] or not p.is_finite():return false
	# 离窗后封住轨迹。不跨屏投射，不把再进来的一点连成横穿整扇窗的线。
	if p.distance_to(Layout.CENTERS[side])>Layout.REACH:
		sealed[side]=true
		return false
	var next := local(side,p)
	var points: PackedVector2Array=mark.points
	if points[-1].distance_squared_to(next)<9:return false
	var add := _distance(points[-1],next,side,mark)
	if points.size()>=MAX_PER_LINE or not _fits(cost[side]+live_cost[side]+add):
		long_line[side]=true
		sealed[side]=true
		return false
	# 只改这一扇窗的未提交记录。旧记录不再改动，便于增量重放。
	mark.points.append(next)
	live_cost[side]+=add
	return true

func end(side: int, keep: bool) -> Dictionary:
	var mark: Dictionary=pending[side]
	if mark.is_empty():return {}
	# 只有起点、随即滑出圆窗的试探不算一笔；画过的有效部分可以保留。
	if sealed[side] and mark.points.size()==1:keep=false
	if keep:
		work.marks[side].append(mark)
		cost[side]+=live_cost[side]
		redos[side].clear()
	_reset(side)
	return mark if keep else {}

func undo(side: int, redo: bool) -> bool:
	if not pending[side].is_empty():return false
	var strokes: Array=work.marks[side]
	var future: Array=redos[side]
	if (future if redo else strokes).is_empty():return false
	if redo:
		var restored: Dictionary=future.pop_back()
		strokes.append(restored)
		cost[side]+=_measure(restored,side)
	else:
		var taken: Dictionary=strokes.pop_back()
		future.append(taken)
		if future.size()>MAX_UNDO:future.pop_front()
		cost[side]-=_measure(taken,side)
	return true
