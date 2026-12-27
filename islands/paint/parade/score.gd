extends RefCounted
## 一件玩具一条线。游标以后的笔画是可重做的部分，改另一位的节目不会丢掉它们。
const Trail := preload("res://paint/parade/trail.gd")
const VERSION := 1
const MAX_PIECES := 16
var focus := 0
var heads := [0,0,0,0]
var pieces := [[],[],[],[]]
var trails := []
var anchors := PackedVector2Array()
var restored := false
var temporary := false

func prepare(host,draft:Dictionary) -> void:
	for i in 4:
		anchors.append(host.origin(i))
		trails.append(null)
	if not draft.is_empty():
		restored = _restore(draft)
		temporary = not restored
	for i in 4:
		_rebuild(i)

static func _number(value:Variant,minimum:int,maximum:int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=minimum and value<=maximum and value==floorf(float(value))

func _restore(saved:Dictionary) -> bool:
	if saved.size()!=4 or not _number(saved.get("version"),VERSION,VERSION) or not _number(saved.get("focus"),0,3):
		return false
	for key in ["heads","pieces"]:
		if not saved.get(key) is Array or saved[key].size()!=4:
			return false
	# 所有路线，包括重做区都校验完才接纳。未知版本、断笔或非法坐标不能被新编辑冲掉。
	var rows := []
	var cursors := []
	for i in 4:
		var row:Variant = saved.pieces[i]
		if not row is Array or row.size()>MAX_PIECES or not _number(saved.heads[i],0,row.size()):
			return false
		var parts := []
		var previous := anchors[i]
		for raw in row:
			if not raw is Array or raw.is_empty() or raw.size()>Trail.SAMPLES*2 or raw.size()%2!=0:
				return false
			var packed := []
			var long_enough := false
			var anchor := previous
			for j in range(0,raw.size(),2):
				if not _number(raw[j],int(Trail.LO.x),int(Trail.HI.x)) or not _number(raw[j+1],int(Trail.LO.y),int(Trail.HI.y)):
					return false
				var p := Vector2(raw[j],raw[j+1])
				if p==previous:
					return false
				long_enough = long_enough or p.distance_to(anchor)>=Trail.MIN_MARK
				packed.append(int(p.x))
				packed.append(int(p.y))
				previous = p
			if not long_enough:
				return false
			parts.append(packed)
		rows.append(parts)
		cursors.append(int(saved.heads[i]))
	focus = int(saved.focus)
	pieces = rows
	heads = cursors
	return true

func snapshot() -> Dictionary:
	# 坐标摊平成整型对，最满的四份谱连同重做区仍小于 32 KiB。
	return {"version":VERSION,"focus":focus,"pieces":pieces.duplicate(true),"heads":heads.duplicate()}

func _rebuild(i:int) -> void:
	var trail := Trail.new()
	trail.begin(anchors[i])
	for n in heads[i]:
		var line: Array = pieces[i][n]
		var stroke := PackedVector2Array([trail.points[-1]])
		for k in range(0,line.size(),2):
			stroke.append(Vector2(line[k],line[k+1]))
		trail.append_piece(stroke)
	trails[i] = trail

func count() -> int:
	var total := 0
	for n in heads:
		if n>0:
			total += 1
	return total

func full(i:int) -> bool:
	return heads[i]>=MAX_PIECES

func add(i:int,wet:PackedVector2Array) -> bool:
	if full(i) or wet.size()<2 or wet.size()>Trail.SAMPLES+1 or wet[0]!=trails[i].points[-1]:
		return false
	var packed := []
	var long_enough := false
	for j in range(1,wet.size()):
		var p := wet[j]
		if not p.is_finite() or p!=Trail.lock_point(p) or p==wet[j-1]:
			return false
		long_enough = long_enough or p.distance_to(wet[0])>=Trail.MIN_MARK
		packed.append(int(p.x))
		packed.append(int(p.y))
	if not long_enough:
		return false
	focus = i
	pieces[i].resize(heads[i])
	pieces[i].append(packed)
	heads[i] += 1
	_rebuild(i)
	return true

func available(redo:bool) -> bool:
	return heads[focus]<pieces[focus].size() if redo else heads[focus]>0

func rewind(redo:bool) -> bool:
	if not available(redo):
		return false
	heads[focus] += 1 if redo else -1
	_rebuild(focus)
	return true
