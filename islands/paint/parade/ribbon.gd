extends RefCounted
## 透明叠层在玩具前面。将每条线按四件玩具的身体切开，让彩带从身后穿过。
const Layout := preload("res://paint/parade/layout.gd")
var masks := []
var _paths := [null,null,null,null]
var _runs := [null,null,null,null]
var _bounds := [[],[],[],[]]
const BLOCK := 4

func place(feet:PackedVector2Array,scales:Array) -> void:
	masks.clear()
	for i in 4:
		var k:float = scales[i]
		masks.append(Layout.body(feet[i],k))

func clear_at(p:Vector2,r:float) -> bool:
	for rect in masks:
		if rect.grow(r).has_point(p):
			return false
	return true

static func _cut(a:Vector2,b:Vector2,rect:Rect2) -> Vector2:
	var lo := rect.position
	var hi := rect.end
	if maxf(a.x,b.x)<=lo.x or minf(a.x,b.x)>=hi.x or maxf(a.y,b.y)<=lo.y or minf(a.y,b.y)>=hi.y:
		return Vector2.ZERO
	var d := b-a
	var start := 0.0
	var end := 1.0
	if not is_zero_approx(d.x):
		var l := (lo.x-a.x)/d.x
		var r := (hi.x-a.x)/d.x
		start = maxf(start,minf(l,r))
		end = minf(end,maxf(l,r))
	if not is_zero_approx(d.y):
		var t := (lo.y-a.y)/d.y
		var u := (hi.y-a.y)/d.y
		start = maxf(start,minf(t,u))
		end = minf(end,maxf(t,u))
	return Vector2(start,end) if end>start else Vector2.ZERO

static func _segments(points:PackedVector2Array,first:int,stop:int,candidates:Array,result:Array,run:PackedVector2Array) -> PackedVector2Array:
	for i in range(first,stop):
		var a := points[i-1]
		var b := points[i]
		var covered := []
		for rect in candidates:
			var cut := _cut(a,b,rect)
			if cut.y>cut.x:
				covered.append(cut)
		# 线段的两端即便都在身体外面，中途也可能横穿多个玩具。
		if covered.size()>1:
			covered.sort()
		var at := 0.0
		for cut in covered:
			if cut.x>at:
				if run.is_empty():
					run.append(a.lerp(b,at))
				run.append(a.lerp(b,cut.x))
			if run.size()>1:
				result.append(run)
			run = PackedVector2Array()
			at = maxf(at,cut.y)
		if at<1.0:
			if run.is_empty():
				run.append(a.lerp(b,at))
			run.append(b)
	return run

# 长路线的几何范围只由笔迹决定。每组把首段的起点也包含进来，不遗漏跨组的穿越。
static func _blocks(points:PackedVector2Array) -> Array:
	var boxes := []
	for first in range(1,points.size(),BLOCK):
		var lo := points[first-1]
		var hi := lo
		for i in range(first,mini(points.size(),first+BLOCK)):
			lo = lo.min(points[i])
			hi = hi.max(points[i])
		boxes.append(Vector4(lo.x,lo.y,hi.x,hi.y))
	return boxes

func clip(points:PackedVector2Array,boxes:Array=[]) -> Array:
	var result := []
	var run := PackedVector2Array()
	if boxes.is_empty():
		run = _segments(points,1,points.size(),masks,result,run)
	var first := 1
	for box:Vector4 in boxes:
		var stop := mini(points.size(),first+BLOCK)
		var candidates := []
		var hidden := false
		for rect:Rect2 in masks:
			var lo := rect.position
			var hi := rect.end
			if box.z<=lo.x or box.x>=hi.x or box.w<=lo.y or box.y>=hi.y:
				continue
			if box.x>lo.x and box.z<hi.x and box.y>lo.y and box.w<hi.y:
				hidden = true
				break
			candidates.append(rect)
		# 只整组跳过确定全遮挡或完全畅通的部分。其余仍按原交点逐段裁剪。
		if hidden:
			if run.size()>1:
				result.append(run)
			run = PackedVector2Array()
		elif candidates.is_empty():
			if run.is_empty():
				run.append(points[first-1])
			run.append_array(points.slice(first,stop))
		else:
			run = _segments(points,first,stop,candidates,result,run)
		first = stop
	if run.size()>1:
		result.append(run)
	return result

func runs(trail,i:int,editing:bool) -> Array:
	if _paths[i]!=trail:
		_paths[i] = trail
		_runs[i] = null
		_bounds[i] = []
	if not editing:
		if trail.points.size()<=BLOCK:
			return clip(trail.points)
		if _bounds[i].is_empty():
			_bounds[i] = _blocks(trail.points)
		return clip(trail.points,_bounds[i])
	# 编辑时脚灯固定，重绘只需要重算刚变过的那条线。
	if _runs[i]==null:
		_runs[i] = clip(trail.points)
	return _runs[i]

static func invitation(district:int,foot:Vector2) -> PackedVector2Array:
	# 虚线只作引导，不加入作品、撤回栈或播放队列。
	var side := 1.0 if foot.x<640 else -1.0
	var result := PackedVector2Array()
	for i in 25:
		var t := float(i)/24.0
		var q := Vector2.ZERO
		match district:
			0:q = Vector2(374.0*t,-171.0*sin(PI*t)+32*t)
			1:q = Vector2(440.0*t,-79.0+79.0*cos(TAU*2*t))
			2:q = Vector2(424.0*t,-162.0*(1.0-absf(fposmod(t*4,2.0)-1.0))+t*32.0)
			3:
				if i<4:
					q = Vector2(120,-12)*float(i)/4.0
				else:
					var u := (i-4)/20.0
					var r := 112.0-103.0*u
					q = Vector2(120,-96)+Vector2.from_angle(PI*0.5-u*TAU*1.25)*Vector2(r,r*0.75)
		result.append(foot+q*Vector2(side,1))
	return result
