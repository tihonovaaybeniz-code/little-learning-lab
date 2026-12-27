extends RefCounted
## 规律由舞伴的位置决定。星光花园练习镜像，云朵雪乡由孩子选出两种不同的动作。
const PAIRS := [[2,3,0,1],[1,0,3,2],[3,2,1,0]]
const TITLES := ["轮流跳","两个一对","照镜子"]
const BLANK := [-1,-1,-1,-1]
const ORDER := [0,1,2,3]
const CARDS := [
	[[0,1,0,-1],[1,2,-1,2],[2,0,-1,-1]],
	[[0,-1,2,-1],[-1,1,-1,0],[2,-1,-1,1]],
	[[0,1,-1,-1],[-1,-1,0,2],[1,-1,2,-1]],
	[BLANK,BLANK,BLANK]
]
const FIELDS := ["version","district","page","free","answers","steps","order"]
const HISTORY := 24

var district := 0
var page := 0
var free := false
# 每页只存孩子按顺序填入的格子。原题始终只读，重新进场也能一步步撤回。
var answers := [[],[],[]]
var steps := BLANK.duplicate()
var order := ORDER.duplicate()
var history := []
var restored := false
var protected := false

func rule() -> int:
	return page if district == 3 else district

func actor(slot:int) -> int:
	return int(order[slot]) if free else slot

func row() -> Array:
	if free:
		return steps.duplicate()
	var result:Array = CARDS[district][page].duplicate()
	for entry in answers[page]:
		result[entry[0]] = entry[1]
	return result

static func partner(pattern:int,slot:int) -> int:
	return PAIRS[pattern][slot]

static func pattern_of(dance:Array) -> int:
	if dance.has(-1):
		return -1
	if dance.count(dance[0]) == 4:
		return 3
	for pattern in PAIRS.size():
		var same := true
		for i in 4:
			if dance[i] != dance[partner(pattern,i)]:
				same = false
				break
		if same:
			return pattern
	return -1

# 同组要相同，另一组要不同。让孩子从任意空位开始，避免把自创题限制成唯一答案。
static func fits(dance:Array,pattern:int,slot:int,step:int) -> bool:
	if dance[slot] != -1:
		return false
	var buddy := partner(pattern,slot)
	for i in 4:
		if dance[i] >= 0 and (i == buddy) != (dance[i] == step):
			return false
	return true

func set_step(slot:int,step:int) -> bool:
	if slot not in ORDER or step < 0 or step > 2:
		return false
	if free:
		if steps[slot] == step:
			return false
		_snapshot()
		steps[slot] = step
	elif fits(row(),rule(),slot,step):
		answers[page].append([slot,step])
	else:
		return false
	return true

func _snapshot() -> void:
	history.append([steps.duplicate(),order.duplicate()])
	if history.size() > HISTORY:
		history.pop_front()

func swap_slots(a:int,b:int) -> bool:
	if not free or a == b or a not in ORDER or b not in ORDER:
		return false
	_snapshot()
	# 换演出顺序时，玩具带着自己的动作走。这里的序号仅指舞台位置，与背包身份无关。
	for strip in [order,steps]:
		var item:int = strip[a]
		strip[a] = strip[b]
		strip[b] = item
	return true

func can_undo() -> bool:
	return not history.is_empty() if free else not answers[page].is_empty()

func undo() -> bool:
	if not can_undo():
		return false
	if free:
		var previous:Array = history.pop_back()
		steps = previous[0]
		order = previous[1]
	else:
		answers[page].pop_back()
	return true

func encode() -> Dictionary:
	return {"version":1,"district":district,"page":page,"free":free,
			"answers":answers.duplicate(true),"steps":steps.duplicate(),"order":order.duplicate()}

func open(place:int,draft:Dictionary) -> void:
	district = place
	if draft.is_empty():
		return
	restored = _read(draft)
	protected = not restored

static func _whole(value:Variant,low:int,high:int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high and value == floorf(float(value))

# 在局部重放每一页的落子，再一次性交付。未知版本、异常字段和不可能出现的过程都保留原档。
func _read(draft:Dictionary) -> bool:
	if draft.size() != FIELDS.size():
		return false
	for field in FIELDS:
		if not draft.has(field):
			return false
	if not _whole(draft.version,1,1) or not _whole(draft.district,district,district):
		return false
	if not _whole(draft.page,0,2) or not draft.free is bool:
		return false
	if not draft.steps is Array or draft.steps.size() != 4 or not draft.order is Array or draft.order.size() != 4:
		return false
	var dance := []
	var sequence := []
	for i in 4:
		if not _whole(draft.steps[i],-1,2) or not _whole(draft.order[i],0,3) or int(draft.order[i]) in sequence:
			return false
		dance.append(int(draft.steps[i]))
		sequence.append(int(draft.order[i]))
	if not draft.answers is Array or draft.answers.size() != 3:
		return false
	var pages := []
	for number in 3:
		var cells:Array = CARDS[district][number].duplicate()
		var pattern := number if district == 3 else district
		var edits := []
		var entries:Variant = draft.answers[number]
		if not entries is Array or entries.size() > cells.count(-1):
			return false
		for entry in entries:
			if not entry is Array or entry.size() != 2 or not _whole(entry[0],0,3) or not _whole(entry[1],0,2):
				return false
			var slot := int(entry[0])
			var step := int(entry[1])
			if not fits(cells,pattern,slot,step):
				return false
			cells[slot] = step
			edits.append([slot,step])
		pages.append(edits)
	page = int(draft.page)
	free = draft.free
	steps = dance
	order = sequence
	answers = pages
	return true
