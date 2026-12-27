extends RefCounted
## 从一幅已收好的作品中拿出手画笔迹。复制后只保留向量点，不引用原件文件。
## 同岛跨课接力（prepare_relay）额外过滤已有 group 的外来拼贴笔迹，杜绝递归复制膨胀，
## 并保证粘贴笔迹始终 stage=-1/hit=-1，绝不替代课程步骤完成判定。
const Sheet = preload("res://paint/sheet.gd")
const Session = preload("res://paint/session.gd")
const Pigment = preload("res://paint/pigment.gd")
const Colors = preload("res://paint/colors.gd")

const ACTIONS := {
	"small":Rect2(33,149,141,88),
	"middle":Rect2(33,269,141,88),
	"large":Rect2(33,389,141,88),
	"flip":Rect2(33,544,141,92),
	"left":Rect2(1095,149,156,90),
	"right":Rect2(1095,273,156,90),
	"cancel":Rect2(1095,433,156,86),
	"place":Rect2(1095,550,156,97)
}
const RELAY_SWITCH := Rect2(33,484,141,54)
const SIZES := [Vector2(171,137),Vector2(304,239),Vector2(516,395)]
const ORIGIN := Vector2(208,128)
const SHEET_RECT := Rect2(Vector2.ZERO,Sheet.SIZE)
# 单次跨课接力上限及课程余量：确保纸上始终留足孩子自己继续手绘的空间。
const RELAY_MAX_MARKS := 240
const RELAY_MAX_POINTS := 24000
const LESSON_RESERVE_MARKS := 24
const LESSON_RESERVE_POINTS := 2400

var source: Array = []
var display: Array = []
var level := 1
var reflected := false
var turn := 0
var pos := Sheet.CENTER
var extent := Vector2.ZERO
var touch_delta := Vector2.ZERO
var touch_start := Vector2.ZERO
var previous_pos := Vector2.ZERO
var choice := ""
var points_total := 0
# 同岛跨课接力专用状态（自由画室默认 relay_mode=false，完全沿用原行为）。
var relay_mode := false
var relay_label := ""
var relay_index := 0
var relay_total := 0
var play_bounds := SHEET_RECT

static func own_marks(work: Dictionary) -> Array:
	# 仅提取原作中孩子亲手画下的笔迹，排除已带 group 标记的外来拼贴副本，防止跨课套娃膨胀。
	var extracted: Array = []
	var raw_marks = work.get("marks",[])
	if not raw_marks is Array:return extracted
	for item in raw_marks:
		if not item is Dictionary:continue
		if item.has("group"):continue
		var pts = item.get("points")
		if not pts is PackedVector2Array or pts.is_empty():continue
		var mirrored: bool = bool(item.get("mirror",false))
		for side in (2 if mirrored else 1):
			var m: Dictionary = item.duplicate()
			m.points = _flipped(pts) if side else pts.duplicate()
			if m.has("fill") and m.fill is PackedVector2Array:
				m.fill = _flipped(m.fill) if side else m.fill.duplicate()
			m.mirror = false
			m.stage = -1
			m.hit = -1
			m.erase("confirmed")
			m.erase("leeway")
			m.erase("group")
			extracted.append(m)
	return extracted

static func count_own(work: Dictionary) -> Vector2i:
	var extracted := own_marks(work)
	var pts := 0
	for m in extracted:pts += m.points.size()
	return Vector2i(extracted.size(),pts)

func prepare(work: Dictionary, paper) -> bool:
	relay_mode = false
	relay_label = ""
	relay_index = 0
	relay_total = 0
	play_bounds = SHEET_RECT
	source.clear()
	points_total = 0
	for item in work.marks:
		for side in (2 if item.mirror else 1):
			var m: Dictionary = item.duplicate()
			if side:
				m.points = _flipped(item.points)
				if m.has("fill"):m.fill = _flipped(item.fill)
			else:
				m.points = item.points.duplicate()
				if m.has("fill") and item.fill is PackedVector2Array:m.fill = item.fill.duplicate()
			m.mirror = false
			m.stage = -1
			m.hit = -1
			m.erase("confirmed")
			m.erase("leeway")
			m.erase("group")
			source.append(m)
			points_total += m.points.size()
	if source.is_empty() or source.size()+paper.marks.size()>Session.MAX_MARKS:return false
	if points_total+paper.total_points>Session.MAX_POINTS:return false
	_rebuild()
	return true

func prepare_relay(work: Dictionary, paper, title: String = "", index: int = 0, total: int = 1, area: Rect2 = SHEET_RECT, keep_pos: bool = false) -> bool:
	var extracted := own_marks(work)
	if extracted.is_empty():return false
	var pts := 0
	for m in extracted:pts += m.points.size()
	if extracted.size()>RELAY_MAX_MARKS or pts>RELAY_MAX_POINTS:return false
	if extracted.size()+paper.marks.size()>Session.MAX_MARKS-LESSON_RESERVE_MARKS:return false
	if pts+paper.total_points>Session.MAX_POINTS-LESSON_RESERVE_POINTS:return false
	var bounds := area.intersection(SHEET_RECT)
	if not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.x<80.0 or bounds.size.y<80.0:
		bounds = SHEET_RECT
	source = extracted
	points_total = pts
	relay_mode = true
	relay_label = title
	relay_index = maxi(0,index)
	relay_total = maxi(1,total)
	play_bounds = bounds
	if not keep_pos:
		pos = play_bounds.get_center()
	_rebuild()
	return true

static func _flipped(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:out.append(Session.flip(p))
	return out

func _turn(p: Vector2) -> Vector2:
	var point := Vector2(-p.x,p.y) if reflected else p
	return point.rotated(deg_to_rad(15.0*turn))

func _map(path: PackedVector2Array, pivot: Vector2, k: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in path:result.append((_turn(p)-pivot)*k)
	return result

static func _translate(points: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in points:out.append(v+delta)
	return out

static func _clamp_points(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in points:
		out.append(Vector2(clampf(v.x,0.0,Sheet.SIZE.x),clampf(v.y,0.0,Sheet.SIZE.y)))
	return out

func _rebuild() -> void:
	# 每次都从原笔迹计算位置，连续放大、缩小不会损失细节。
	var box := Rect2(_turn(source[0].points[0]),Vector2.ZERO)
	var max_scale := INF
	for m in source:
		var inset: float = m.get("radius",35.0) if m.tool=="stamp" else m.width*0.68
		max_scale = minf(max_scale,73.0/inset if m.tool=="stamp" else 75.0/m.width)
		for point in m.points:
			var p := _turn(point)
			box = box.expand(p-Vector2.ONE*inset).expand(p+Vector2.ONE*inset)
	var hint: Vector2 = SIZES[level]
	if relay_mode:
		hint = Vector2(minf(hint.x,maxf(64.0,play_bounds.size.x-20.0)),minf(hint.y,maxf(64.0,play_bounds.size.y-20.0)))
	var k := minf(hint.x/maxf(1,box.size.x),hint.y/maxf(1,box.size.y))
	# 圆点和单枚印章很容易撞到笔宽上限。先按档位等比限幅，边框跟随真实笔迹大小。
	k = minf(k,max_scale*hint.y/SIZES[-1].y)
	extent = box.size*k/2.0+Vector2(7,7)
	display.clear()
	for note in source:
		var item: Dictionary = note.duplicate()
		item.points = _map(note.points,box.get_center(),k)
		item.width = clampf(note.width*k,2.0,75.0)
		item.bounds = Session._bounds(item.points)
		if item.has("fill"):item.fill = _safe_fill(_map(note.fill,box.get_center(),k))
		if item.tool=="stamp":item.radius = clampf(item.get("radius",35.0)*k,4.0,73.0)
		display.append(item)
	_move(pos)

func _move(point: Vector2) -> void:
	var lo := play_bounds.position+extent
	var hi := play_bounds.end-extent
	if lo.x>hi.x:
		var cx := play_bounds.get_center().x
		lo.x = cx
		hi.x = cx
	if lo.y>hi.y:
		var cy := play_bounds.get_center().y
		lo.y = cy
		hi.y = cy
	pos = point.clamp(lo,hi)

func copy_marks() -> Array:
	var out := []
	for note in display:
		var item: Dictionary = note.duplicate()
		item.points = _clamp_points(_translate(note.points,pos))
		item.width = clampf(float(item.width),2.0,75.0)
		item.mirror = false
		item.stage = -1
		item.hit = -1
		item.erase("confirmed")
		item.erase("leeway")
		item.bounds = Session._bounds(item.points)
		if item.has("fill"):
			item.fill = _safe_fill(_clamp_points(_translate(note.fill,pos)))
		out.append(item)
	return out

static func _safe_fill(poly: PackedVector2Array) -> PackedVector2Array:
	# 反复缩小拼贴可能把相邻顶点压到同一位置，此时仅保留线稿。
	if poly.is_empty() or Geometry2D.triangulate_polygon(poly).is_empty():return PackedVector2Array()
	return poly

func hit(p: Vector2) -> String:
	if relay_mode and relay_total>1 and RELAY_SWITCH.has_point(p):return "switch"
	for id in ACTIONS:
		if ACTIONS[id].has_point(p):return id
	return "paper" if Rect2(ORIGIN,Sheet.SIZE).has_point(p) else ""

func touch(kind: String, p: Vector2) -> String:
	var local := p-ORIGIN
	if kind=="cancel":
		if choice=="paper":pos = previous_pos
		choice = ""
		return ""
	if kind=="down":
		touch_start = p
		choice = hit(p)
		if choice=="paper":
			previous_pos = pos
			var rect := Rect2(pos-extent,extent*2.0)
			touch_delta = pos-local if rect.has_point(local) else Vector2.ZERO
	if choice=="paper":
		_move(local+touch_delta)
		if kind=="up":choice = ""
	elif p.distance_to(touch_start)>45.0:
		choice = ""
	elif kind=="up":
		var action := choice
		choice = ""
		if action.is_empty() or action!=hit(p):return ""
		match action:
			"place","cancel","switch":return action
			"small":level = 0
			"middle":level = 1
			"large":level = 2
			"flip":reflected = not reflected
			"left":turn = posmod(turn-1,24)
			"right":turn = posmod(turn+1,24)
		_rebuild()
		return "adjust"
	return ""

func overlay(node: CanvasItem) -> void:
	node.draw_set_transform(pos,0.0,Vector2.ONE)
	for m in display:Pigment.paint(node,m)
	node.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
	var frame := Rect2(pos-extent+Vector2(1,1),extent*2.0-Vector2(2,2))
	node.draw_rect(frame,Color("#ffffffbe"),false,6,true)
	node.draw_rect(frame,Sheet.TEAL,false,3,true)
	for corner in [frame.position,frame.end,Vector2(frame.end.x,frame.position.y),Vector2(frame.position.x,frame.end.y)]:
		Pigment.dot(node,corner,6,Sheet.GOLD)

func draw_controls(node) -> void:
	for i in 3:
		var r: Rect2 = ACTIONS[["small","middle","large"][i]]
		var fill := Sheet.MINT if i==level else Sheet.PEARL
		node.plate(r,fill,26,6,Sheet.TEAL if i==level else Sheet.WHITE,4)
		node.star(r.get_center()-Vector2(24,0),14+i*8,Sheet.ROSE)
		node.label(["小","中","大"][i],r.get_center()+Vector2(31,0),34,Sheet.INK)
	if relay_mode and relay_total>1:
		node.plate(RELAY_SWITCH,Color("#ffdf87"),22,5,Sheet.WHITE,3)
		node.label("换一幅",RELAY_SWITCH.get_center(),26,Sheet.INK,124)
	node.pill(ACTIONS.flip,"翻面",Sheet.BLUE)
	node.pill(ACTIONS.left,"向左转",Sheet.TEAL)
	node.pill(ACTIONS.right,"向右转",Sheet.TEAL)
	node.pill(ACTIONS.cancel,"放回去",Sheet.LEMON,30,Sheet.INK)
	node.pill(ACTIONS.place,"贴上",Sheet.ROSE,34)
	if relay_mode and not relay_label.is_empty():
		var badge_text := "本岛作伴 · %s" % relay_label
		if relay_total>1:
			badge_text = "本岛作伴 · %s  %d/%d" % [relay_label,relay_index+1,relay_total]
		var strip := Rect2(390,686,500,30)
		node.plate(strip,Sheet.PEARL,15,2,Color("#f4dab4"),2)
		node.label(badge_text,strip.get_center(),20,Sheet.INK,470)
