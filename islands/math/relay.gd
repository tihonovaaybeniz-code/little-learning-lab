extends RefCounted
## 同岛实物接力与一题多解记忆。独立保存于当前宿主旅伴目录的 relay.json，
## 缺失、损坏、超限或只读均静默自愈，绝不影响主课星星、断点续玩种子或旧版存档。
const Course = preload("res://math/content.gd")
const Storage = preload("res://math/storage.gd")

const FORMAT := 1
const MAX_BYTES := 65536
const MAX_WAYS_PER_TOTAL := 12
const MAX_TOTALS_PER_WORLD := 16
const MAX_DISCOVERIES_PER_WORLD := 48
const MAX_PARTS := 8
const MULTI_MODES := ["tree", "market", "scale", "dock"]
const SAFE_STAGE_FRAME := Rect2(12.0, 100.0, 1256.0, 612.0)
const VALID_ICONS := [
	"apple", "carrot", "cookie", "paint", "square", "flower", "mushroom", "firefly",
	"wing", "gem", "board", "crate", "acorn", "flake", "star_cookie", "bubble",
	"coin", "shell", "tower", "letter", "stamp", "drop", "weight", "clock", "sun", ""
]

var storage := Storage.new()
var location := ""
var path := ""
var rev := 0
var saved := true
var save_failed := false
var worlds: Dictionary = {}

static func _world_ids() -> Dictionary:
	var out: Dictionary = {}
	for w in Course.WORLDS:
		out[str(w[0])] = true
	return out

# 宿主目录护栏：只接受字符串形式的 user:// 子目录或绝对路径；拒绝 null、相对路径、.. 回退与非法字符，绝不越宿主档案。
static func safe_folder(folder: Variant) -> String:
	if not folder is String:
		return ""
	var clean: String = folder.strip_edges()
	if clean.is_empty():
		return ""
	if clean.contains("..") or clean.contains("<") or clean.contains(">") or clean.contains("\n") or clean.contains("\r"):
		return ""
	while clean.ends_with("/") and clean != "user://" and clean != "/":
		clean = clean.left(clean.length() - 1)
	if clean == "user://" or clean == "/":
		return ""
	if not (clean.begins_with("user://") or clean.begins_with("/")):
		return ""
	return clean

static func is_multi_round(board) -> bool:
	if board == null or board.trip:
		return false
	if board.mode in ["tree", "market", "scale"]:
		return true
	return board.mode == "dock" and board.stage < 3

static func target_total(board) -> int:
	if board == null:
		return 0
	match board.mode:
		"tree":
			return int(board.data.get("total", 0))
		"market":
			return int(board.data.get("goal", 0))
		"scale":
			return maxi(0, int(board.data.get("goal", 0)) - int(board.data.get("fixed", 0)))
		"dock":
			return int(board.data.get("goal", 0))
	return 0

# 规范化数学组合：tree 保持左/右屋有序对；market/scale/dock 按升序多重集归一，
# 避免换一枚同面值/同重量/同长度零件被误判为新解法。
static func canonical_way(mode: String, parts: Array) -> Array:
	var out: Array = []
	for v in parts:
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT]:
			return []
		var n := int(v)
		if float(n) != float(v) or n <= 0 or n > 20:
			return []
		out.append(n)
	if out.is_empty() or out.size() > MAX_PARTS:
		return []
	if mode == "tree":
		return out if out.size() == 2 else []
	out.sort()
	return out

static func way_sum(way: Array) -> int:
	var s := 0
	for v in way:
		s += int(v)
	return s

static func way_sig(mode: String, parts: Array) -> String:
	var norm := canonical_way(mode, parts)
	if norm.is_empty():
		return ""
	var items := PackedStringArray()
	for v in norm:
		items.append(str(v))
	return "+".join(items)

static func _valid_way_for(mode: String, total: int, way: Array) -> bool:
	if total <= 0 or total > 20:
		return false
	var norm := canonical_way(mode, way)
	if norm.is_empty() or way_sum(norm) != total:
		return false
	match mode:
		"tree":
			return norm.size() == 2 and norm[0] >= 1 and norm[1] >= 1
		"market", "scale":
			for v in norm:
				if v not in [1, 2, 5]:
					return false
			return true
		"dock":
			for v in norm:
				if v not in [1, 2, 3]:
					return false
			return true
	return false

# 从当前已完成的题面提取规范化组合。
static func current_way(board) -> Array:
	if not is_multi_round(board):
		return []
	match board.mode:
		"tree":
			if board.spots.size() < 2:
				return []
			var left: int = board.spots[0].items.size()
			var right: int = board.spots[1].items.size()
			return canonical_way("tree", [left, right])
		"market":
			var coins: Array = []
			for p in board.pieces:
				if p.action == "coin" and p.used:
					coins.append(int(p.value))
			return canonical_way("market", coins)
		"scale":
			var weights: Array = []
			for p in board.pieces:
				if p.action == "weight" and p.used:
					weights.append(int(p.value))
			return canonical_way("scale", weights)
		"dock":
			if board.stage >= 3:
				return []
			var boards: Array = []
			for p in board.pieces:
				if p.action == "wood" and p.used:
					boards.append(int(p.value))
			return canonical_way("dock", boards)
	return []

# 精确枚举当前题面全部合法的规范化数学组合（零件数 <= 6，穷举耗时在微秒级）。
# completed_state=true 用于判对刚完成时回看本轮作答前的真实可选组合数（tree 开放分法此时 board.past 已追加本轮结果）。
static func valid_ways(board, completed_state: bool = false) -> Array:
	if not is_multi_round(board):
		return []
	var goal := target_total(board)
	if goal <= 0:
		return []
	var out: Array = []
	var seen: Dictionary = {}
	if board.mode == "tree":
		if board.stage <= 3:
			var fixed_left: int = int(board.data.get("goal", 0))
			if fixed_left > 0 and fixed_left < goal:
				out.append([fixed_left, goal - fixed_left])
			return out
		var used_past: Array = board.past
		if completed_state and board.completed and not used_past.is_empty():
			used_past = used_past.slice(0, used_past.size() - 1)
		for k in range(1, goal):
			if k in used_past:
				continue
			out.append([k, goal - k])
		return out
	var action := "coin" if board.mode == "market" else ("weight" if board.mode == "scale" else "wood")
	var vals: Array = []
	for p in board.pieces:
		if p.action == action:
			vals.append(int(p.value))
	if vals.is_empty() or vals.size() > 8:
		return []
	for mask in range(1, 1 << vals.size()):
		var sum := 0
		var sub: Array = []
		for j in vals.size():
			if (mask & (1 << j)) != 0:
				var v: int = vals[j]
				sum += v
				sub.append(v)
		if sum != goal:
			continue
		var norm := canonical_way(board.mode, sub)
		var sig := way_sig(board.mode, norm)
		if not sig.is_empty() and not seen.has(sig):
			seen[sig] = true
			out.append(norm)
	return out

static func _safe_equation(a: int, b: int) -> String:
	if a >= 1 and b >= 1 and a + b >= 2 and a + b <= 10:
		return Course.equation(a, b, false)
	return ""

# 全部鼓励/算式语音均从 Course.voices() 既有语料选取，严禁新增任何音频键。
static func discovery_voice(board, discovery: Dictionary, existing_voice: Array) -> Array:
	if board == null or discovery.is_empty():
		return []
	var curr: Array = discovery.get("curr", [])
	var mode: String = str(discovery.get("mode", ""))
	var out: Array = []
	match mode:
		"market":
			if curr.size() == 2:
				var eq := _safe_equation(int(curr[0]), int(curr[1]))
				if not eq.is_empty() and not existing_voice.has(eq):
					out.append(eq)
			var alt: String = Course.CUES.shop_alt[1]
			if not existing_voice.has(alt):
				out.append(alt)
		"scale", "dock":
			# 天平与铺桥触发多解时仅在两件组合下补播既有加法算式，避免叠播与一题多解语义无关的提示语。
			if curr.size() == 2:
				var eq := _safe_equation(int(curr[0]), int(curr[1]))
				if not eq.is_empty() and not existing_voice.has(eq):
					out.append(eq)
		"tree":
			# 松鼠树屋原结算已播报 Course.equation(left, right, false)，无需冗长叠播。
			pass
	return out

# 为 24 座岛提取本轮完成后的零识字实物摘要，供同岛下一课接力对照。
static func snapshot(board) -> Dictionary:
	if board == null or not board.lesson is Dictionary:
		return {}
	var world_id: String = str(board.lesson.get("mode", board.mode))
	var lesson_stage: int = clampi(int(board.lesson.get("stage", board.stage)), 0, 5)
	var d: Dictionary = board.data
	var snap := {
		"lesson": str(board.lesson.get("id", "")),
		"stage": lesson_stage,
		"kind": board.mode,
		"total": 0,
		"parts": [],
		"icon": "",
		"meta": {}
	}
	match board.mode:
		"orchard":
			snap.total = int(d.get("got", 0))
			snap.parts = [snap.total]
			snap.icon = "apple"
		"picnic":
			snap.total = board.spots.size()
			snap.parts = [snap.total, 1 if board.pieces.size() > board.spots.size() else 0]
			snap.icon = "carrot"
		"sort":
			snap.total = board.spots.size()
			snap.parts = [snap.total]
			snap.icon = "paint" if board.stage < 2 else "square"
		"garden":
			snap.total = board.pieces.size()
			snap.parts = [snap.total]
			snap.icon = "flower" if board.stage < 2 else ("mushroom" if board.stage < 4 else "apple")
			snap.meta = {"asc": bool(d.get("asc", true))}
		"pond":
			snap.total = int(d.get("n", 0))
			snap.parts = [snap.total]
			snap.icon = "firefly"
		"castle":
			snap.total = board.spots.size()
			snap.parts = [snap.total]
			snap.icon = "square"
		"trail":
			var unit: int = clampi(int(d.get("unit", 2)), 1, 4)
			var pat: Array = d.get("pattern", [])
			var icons: Array = []
			var cols: Array = []
			for i in mini(unit, pat.size()):
				icons.append(str(pat[i].get("icon", "flower")))
				cols.append(int(pat[i].get("color", 0)))
			snap.total = unit
			snap.parts = cols
			snap.icon = "wing"
			snap.meta = {"icons": icons}
		"train":
			var wagons: Array = d.get("wagons", [])
			var first_v: int = int(wagons[0].value) if not wagons.is_empty() else 1
			var last_v: int = int(wagons[-1].value) if not wagons.is_empty() else 5
			snap.total = wagons.size()
			snap.parts = [first_v, last_v]
			snap.icon = "gem"
		"dock":
			snap.total = int(d.get("goal", 0))
			if board.stage < 3:
				snap.parts = current_way(board)
				snap.icon = "board"
			else:
				snap.parts = [int(d.get("goal", 0)), int(d.get("got", 0))]
				snap.icon = "crate"
		"tree":
			var way := current_way(board)
			snap.total = int(d.get("total", 0))
			snap.parts = way
			snap.icon = "acorn"
		"mirror":
			snap.total = board.spots.size()
			snap.parts = [snap.total]
			snap.icon = "flake"
			snap.meta = {"horiz": bool(d.get("horizontal", false))}
		"bake":
			var a_v: int = int(d.get("a", 0)) if board.stage < 4 else int(d.get("b", 0))
			var b_v: int = int(d.get("b", 0)) if board.stage < 4 else int(d.get("goal", 0))
			snap.total = a_v + b_v
			snap.parts = [a_v, b_v]
			snap.icon = "star_cookie"
		"bay":
			var n_v: int = int(d.get("n", 0))
			var pop_v: int = int(d.get("got", 0))
			snap.total = maxi(0, n_v - pop_v)
			snap.parts = [n_v, pop_v, snap.total]
			snap.icon = "bubble"
		"market":
			snap.total = int(d.get("goal", 0))
			snap.parts = current_way(board)
			snap.icon = "coin"
		"sea":
			var shells_n: int = board.boat.shells.size() if board.boat != null else 0
			snap.total = shells_n
			snap.parts = [shells_n]
			snap.icon = "shell" if shells_n > 0 else "tower"
		"post":
			snap.total = board.spots.size()
			snap.parts = [int(d.get("cols", 2)), int(d.get("rows", 2))]
			snap.icon = "letter" if board.stage < 3 else "stamp"
		"stitch":
			if board.stage < 2:
				var got_arr: Array = d.get("got", [0, 0])
				snap.total = int(d.get("n", 0))
				snap.parts = [int(got_arr[0])] if board.stage == 0 else [int(got_arr[0]), int(got_arr[1])]
			elif board.stage < 4:
				snap.total = int(d.get("length", 0))
				snap.parts = [snap.total]
			else:
				snap.total = int(d.get("rows", 2)) * int(d.get("cols", 4))
				snap.parts = [board.pieces.size()]
			snap.icon = "flower"
		"build":
			var lv: Array = []
			for h in d.get("level", []):
				lv.append(int(h))
			snap.total = lv.size()
			snap.parts = lv.slice(0, MAX_PARTS)
			snap.icon = "square"
		"pour":
			var am: Array = []
			for v in d.get("goal", []):
				am.append(int(v))
			snap.total = am.size()
			snap.parts = am.slice(0, MAX_PARTS)
			snap.icon = "drop"
		"scale":
			var need := target_total(board)
			snap.total = need
			snap.parts = current_way(board)
			snap.icon = "weight"
			snap.meta = {"goal": int(d.get("goal", 0)), "fixed": int(d.get("fixed", 0))}
		"clock":
			snap.total = clampi(int(d.get("goal", 0)), 0, 23)
			snap.parts = [snap.total]
			snap.icon = "clock"
		"share":
			snap.total = int(d.get("total", 0))
			snap.parts = [int(d.get("guests", 2)), int(d.get("each", 1))] if not bool(d.get("cut", true)) else [snap.total]
			snap.icon = "cookie"
		"chart":
			var cts: Array = []
			for c in d.get("counts", []):
				cts.append(int(c))
			snap.total = int(d.get("total", 0))
			snap.parts = cts.slice(0, MAX_PARTS)
			snap.icon = "sun"
		_:
			snap.total = board.rounds
			snap.parts = [board.round_no + 1]
			snap.icon = "star_cookie"
	if board.trip:
		snap.meta["world"] = world_id
	return snap

# 校验单条快照，保证坏文件、截断或篡改字段绝不渗入绘制与判定层。
static func _sanitize_snap(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var st = raw.get("stage", -1)
	var tot = raw.get("total", -1)
	if typeof(st) not in [TYPE_INT, TYPE_FLOAT] or typeof(tot) not in [TYPE_INT, TYPE_FLOAT]:
		return {}
	var stage_i := int(st)
	var total_i := int(tot)
	if float(stage_i) != float(st) or float(total_i) != float(tot):
		return {}
	if stage_i < 0 or stage_i > 5 or total_i < 0 or total_i > 24:
		return {}
	var kind := str(raw.get("kind", ""))
	if kind.is_empty() or kind.length() > 20:
		return {}
	var icon := str(raw.get("icon", ""))
	if icon.length() > 24 or icon not in VALID_ICONS:
		return {}
	var lesson := str(raw.get("lesson", ""))
	if lesson.length() > 24:
		return {}
	var parts_raw = raw.get("parts", [])
	if not parts_raw is Array or parts_raw.size() > MAX_PARTS:
		return {}
	var parts: Array = []
	for p in parts_raw:
		if typeof(p) not in [TYPE_INT, TYPE_FLOAT]:
			return {}
		var pi := int(p)
		if float(pi) != float(p) or pi < 0 or pi > 24:
			return {}
		parts.append(pi)
	var meta: Dictionary = {}
	var meta_raw = raw.get("meta", {})
	if meta_raw is Dictionary and meta_raw.size() <= 6:
		for k in meta_raw:
			var ks := str(k)
			if ks.length() > 16:
				continue
			var v = meta_raw[k]
			if v is bool:
				meta[ks] = v
			elif typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(v) and int(v) == v and int(v) >= -10 and int(v) <= 24:
				meta[ks] = int(v)
			elif v is String and v.length() <= 24:
				meta[ks] = v
			elif v is Array and v.size() <= 6:
				var arr: Array = []
				var ok := true
				for item in v:
					if item is String and item.length() <= 16:
						arr.append(item)
					else:
						ok = false
						break
				if ok:
					meta[ks] = arr
	return {
		"lesson": lesson,
		"stage": stage_i,
		"kind": kind,
		"total": total_i,
		"parts": parts,
		"icon": icon,
		"meta": meta
	}

static func _sanitize_worlds(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var allowed := _world_ids()
	var clean: Dictionary = {}
	for wid in raw:
		var wkey := str(wid)
		if not allowed.has(wkey):
			continue
		var entry = raw[wid]
		if not entry is Dictionary:
			continue
		var box := {"last": {}, "stages": {}, "ways": {}, "discoveries": []}
		if entry.has("last"):
			box.last = _sanitize_snap(entry.last)
		if entry.get("stages") is Dictionary:
			for sk in entry.stages:
				var skey := str(sk)
				if skey not in ["0", "1", "2", "3", "4", "5"]:
					continue
				var s_clean := _sanitize_snap(entry.stages[sk])
				if not s_clean.is_empty():
					box.stages[skey] = s_clean
		if wkey in MULTI_MODES and entry.get("ways") is Dictionary:
			var count_totals := 0
			for tk in entry.ways:
				if count_totals >= MAX_TOTALS_PER_WORLD:
					break
				var tkey := str(tk)
				if not tkey.is_valid_int():
					continue
				var tval := tkey.to_int()
				if tval <= 0 or tval > 20:
					continue
				var list = entry.ways[tk]
				if not list is Array:
					continue
				var kept: Array = []
				var seen: Dictionary = {}
				for cand in list:
					if kept.size() >= MAX_WAYS_PER_TOTAL:
						break
					if not cand is Array:
						continue
					var norm := canonical_way(wkey, cand)
					if not _valid_way_for(wkey, tval, norm):
						continue
					var sig := way_sig(wkey, norm)
					if not seen.has(sig):
						seen[sig] = true
						kept.append(norm)
				if not kept.is_empty():
					box.ways[str(tval)] = kept
					count_totals += 1
		if wkey in MULTI_MODES and entry.get("discoveries") is Array:
			var seen_d: Dictionary = {}
			for item in entry.discoveries:
				if box.discoveries.size() >= MAX_DISCOVERIES_PER_WORLD:
					break
				if not item is String:
					continue
				var ds := str(item)
				if ds.is_empty() or ds.length() > 32 or seen_d.has(ds):
					continue
				seen_d[ds] = true
				box.discoveries.append(ds)
		if not box.last.is_empty() or not box.stages.is_empty() or not box.ways.is_empty():
			clean[wkey] = box
	return clean

func _file_within_limit(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return false
	var ok := f.get_length() <= MAX_BYTES
	f.close()
	return ok

func open(folder: String) -> void:
	storage = Storage.new()
	location = safe_folder(folder)
	path = "" if location.is_empty() else location + "/relay.json"
	rev = 0
	saved = true
	save_failed = false
	worlds = {}
	if path.is_empty():
		return
	var primary_data: Dictionary = {}
	var chosen: Dictionary = {}
	var chosen_worlds: Dictionary = {}
	for name in [path, path + ".pending", path + ".old"]:
		if not _file_within_limit(name):
			continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(name)) != OK:
			continue
		var data = parser.data
		if not data is Dictionary:
			continue
		var fmt = data.get("format", 1)
		if (fmt is float or fmt is int) and fmt > FORMAT:
			storage.read_only = true
			continue
		var r = data.get("rev")
		if not (r is float or r is int) or r < 1 or r > 2147483646 or r != int(r):
			continue
		if not data.get("worlds") is Dictionary:
			continue
		if name == path:
			primary_data = data
		if int(r) > rev:
			var cleaned := _sanitize_worlds(data.worlds)
			if cleaned.is_empty() and not data.worlds.is_empty():
				continue
			rev = int(r)
			chosen = data
			chosen_worlds = cleaned
	if not chosen.is_empty():
		worlds = chosen_worlds
		storage._primary = primary_data
		storage.accept(chosen)

func save() -> bool:
	if path.is_empty() or storage.read_only:
		saved = true
		save_failed = false
		return true
	var payload := {"format": FORMAT, "rev": rev + 1, "worlds": worlds}
	if not storage.write(path, payload):
		saved = false
		save_failed = true
		return false
	rev += 1
	saved = true
	save_failed = false
	return true

func _world_box(world_id: String) -> Dictionary:
	if not worlds.has(world_id):
		worlds[world_id] = {"last": {}, "stages": {}, "ways": {}, "discoveries": []}
	return worlds[world_id]

func known_ways(world_id: String, total: int) -> Array:
	if not worlds.has(world_id) or total <= 0:
		return []
	var ways_map: Dictionary = worlds[world_id].get("ways", {})
	var arr = ways_map.get(str(total), [])
	return arr.duplicate(true) if arr is Array else []

func has_stage(world_id: String, stage: int) -> bool:
	if not worlds.has(world_id):
		return false
	var stages: Dictionary = worlds[world_id].get("stages", {})
	var sk := str(stage)
	return stages.has(sk) and stages[sk] is Dictionary and not stages[sk].is_empty()

func discovery_count(world_id: String = "") -> int:
	if not world_id.is_empty():
		return worlds.get(world_id, {}).get("discoveries", []).size()
	var n := 0
	for wid in worlds:
		n += worlds[wid].get("discoveries", []).size()
	return n

# 记录刚完成的一轮实物结果与多解发现。无论孩子采用新旧合法解法，始终允许通关。
# 仅当本轮作答前题面本身具备 >= 2 种可选数学组合且用出新组合时，才触发 discovery 与计入 discoveries；
# 单解固定题面只静默记录 stages/ways 供同岛接力卡对照，绝不误报多解突破。
func record_round(board) -> Dictionary:
	if board == null or not board.lesson is Dictionary:
		return {}
	var world_id: String = str(board.lesson.get("mode", board.mode))
	if not _world_ids().has(world_id):
		return {}
	var snap := snapshot(board)
	if snap.is_empty():
		return {}
	var box := _world_box(world_id)
	var discovery: Dictionary = {}
	if is_multi_round(board):
		var total := target_total(board)
		var curr := current_way(board)
		var round_ways := valid_ways(board, true)
		var truly_multi: bool = round_ways.size() >= 2
		if _valid_way_for(board.mode, total, curr):
			var tkey := str(total)
			var list: Array = box.ways.get(tkey, [])
			var sig := way_sig(board.mode, curr)
			var already := false
			var prev_way: Array = []
			for idx in range(list.size() - 1, -1, -1):
				var existing: Array = list[idx]
				if way_sig(board.mode, existing) == sig:
					already = true
				elif prev_way.is_empty():
					prev_way = existing.duplicate()
			if not already:
				if list.size() < MAX_WAYS_PER_TOTAL:
					list.append(curr.duplicate())
					box.ways[tkey] = list
				if truly_multi and not prev_way.is_empty():
					var dkey := "%d:%s" % [total, sig]
					var first_time: bool = dkey not in box.discoveries
					if first_time and box.discoveries.size() < MAX_DISCOVERIES_PER_WORLD:
						box.discoveries.append(dkey)
					discovery = {
						"mode": board.mode,
						"total": total,
						"prev": prev_way,
						"curr": curr.duplicate(),
						"fixed": int(board.data.get("fixed", 0)),
						"first": first_time
					}
	box.last = snap
	box.stages[str(snap.stage)] = snap
	save()
	return discovery

func _prior_snapshot(world_id: String, stage: int, allow_same_stage: bool = false) -> Dictionary:
	if not worlds.has(world_id):
		return {}
	var box: Dictionary = worlds[world_id]
	var stages: Dictionary = box.get("stages", {})
	# 优先衔接同岛最近的前序课（stage - 1 向下检索），确保 0 -> 5 逐课顺畅接力。
	for s in range(stage - 1, -1, -1):
		var sk := str(s)
		if stages.has(sk) and stages[sk] is Dictionary and not stages[sk].is_empty():
			return stages[sk]
	# 仅在真正重玩本课时才回看本关上次记录；首次接触某关时不把刚做的第 1 轮当成“上一课”改变初见体验。
	if allow_same_stage:
		var cur := str(stage)
		if stages.has(cur) and stages[cur] is Dictionary and not stages[cur].is_empty():
			return stages[cur]
	return {}

# 汇总当前题面所有可交互零件与接收点的安全禁区（含 6px 呼吸边距）。
static func _hit_obstacles(board) -> Array:
	var boxes: Array = []
	for p in board.pieces:
		if not p.visible and not p.active:
			continue
		var rect: Rect2
		if p.has("hit"):
			rect = p.hit
		else:
			var r: float = maxf(48.0, float(p.size) * 0.62)
			rect = Rect2(p.at - Vector2.ONE * r, Vector2.ONE * r * 2.0)
		boxes.append(rect.grow(6.0))
	for z in board.spots:
		var rect: Rect2
		if z.has("hit"):
			rect = z.hit
		else:
			var r: float = float(z.r) + 14.0
			rect = Rect2(z.at - Vector2.ONE * r, Vector2.ONE * r * 2.0)
		boxes.append(rect.grow(6.0))
	return boxes

static func _rect_clear(rect: Rect2, obstacles: Array) -> bool:
	if not SAFE_STAGE_FRAME.encloses(rect):
		return false
	for box in obstacles:
		if rect.intersects(box):
			return false
	return true

# 为每个主题提供视觉协调且无遮挡的候选安全留白区，并实时做触区碰撞核验兜底。
static func safe_badge_rect(board) -> Rect2:
	if board == null:
		return Rect2()
	var obstacles := _hit_obstacles(board)
	var preferred: Array = []
	match board.mode:
		"orchard":
			preferred = [Rect2(24, 106, 206, 56), Rect2(24, 626, 206, 56)]
		"picnic":
			preferred = [Rect2(24, 104, 204, 52), Rect2(1052, 104, 204, 52)]
		"sort":
			preferred = [Rect2(1052, 104, 204, 54), Rect2(24, 104, 204, 54)]
		"garden":
			preferred = [Rect2(24, 104, 204, 54), Rect2(1052, 104, 204, 54)]
		"pond":
			preferred = [Rect2(1046, 124, 204, 54), Rect2(92, 124, 204, 54)]
		"castle":
			preferred = [Rect2(24, 114, 214, 58), Rect2(1042, 114, 214, 58)]
		"trail":
			preferred = [Rect2(24, 104, 216, 54), Rect2(1040, 104, 216, 54)]
		"train":
			preferred = [Rect2(1046, 104, 210, 54), Rect2(24, 104, 210, 54)]
		"dock":
			preferred = [Rect2(24, 102, 224, 52), Rect2(1032, 102, 224, 52)]
		"tree":
			preferred = [Rect2(508, 102, 264, 54), Rect2(24, 102, 198, 52), Rect2(1058, 102, 198, 52)]
		"mirror":
			preferred = [Rect2(24, 114, 204, 56), Rect2(1052, 114, 204, 56)]
		"bake":
			preferred = [Rect2(526, 102, 228, 54), Rect2(24, 102, 200, 52)]
		"bay":
			preferred = [Rect2(1048, 106, 206, 54), Rect2(26, 106, 206, 54)]
		"market":
			preferred = [Rect2(1078, 104, 184, 56), Rect2(1078, 434, 184, 56), Rect2(24, 488, 200, 52)]
		"sea":
			preferred = [Rect2(1070, 220, 192, 54), Rect2(762, 468, 174, 48)]
		"post":
			preferred = [Rect2(1046, 104, 206, 54), Rect2(24, 104, 206, 54), Rect2(1046, 634, 206, 52)]
		"stitch":
			preferred = [Rect2(24, 102, 204, 50), Rect2(1052, 102, 204, 50), Rect2(24, 636, 204, 50)]
		"build":
			preferred = [Rect2(1046, 104, 206, 54), Rect2(572, 102, 206, 52), Rect2(24, 104, 206, 54)]
		"pour":
			preferred = [Rect2(24, 102, 206, 46), Rect2(1050, 102, 206, 46), Rect2(536, 102, 208, 46)]
		"scale":
			preferred = [Rect2(490, 102, 226, 54), Rect2(24, 102, 206, 54), Rect2(1050, 102, 206, 52)]
		"clock":
			preferred = [Rect2(20, 102, 196, 54), Rect2(1064, 102, 196, 54)]
		"share":
			preferred = [Rect2(20, 102, 206, 54), Rect2(1054, 102, 206, 54)]
		"chart":
			preferred = [Rect2(16, 104, 182, 50), Rect2(1064, 666, 196, 44), Rect2(1070, 102, 188, 48)]
		_:
			preferred = [Rect2(24, 104, 204, 52), Rect2(1052, 104, 204, 52)]
	var fallbacks := [
		Rect2(20, 102, 196, 48),
		Rect2(1064, 102, 196, 48),
		Rect2(542, 102, 196, 48),
		Rect2(20, 644, 196, 48),
		Rect2(1064, 644, 196, 48),
		Rect2(20, 102, 152, 42),
		Rect2(1108, 102, 152, 42),
		Rect2(564, 102, 152, 42),
		Rect2(20, 650, 152, 42),
		Rect2(1108, 650, 152, 42),
	]
	for cand in preferred:
		if _rect_clear(cand, obstacles):
			return cand
	for cand in fallbacks:
		if _rect_clear(cand, obstacles):
			return cand
	return Rect2()

# 计算当前题面应展示的同岛实物接力牌及多解迁移引导状态（纯只读）。
# allow_same_stage=true 仅在重玩本课时允许回看本关历史；单解固定题面严禁置 can_try_new=true。
func relay_card(board, allow_same_stage: bool = false) -> Dictionary:
	if board == null or not board.lesson is Dictionary:
		return {}
	var world_id: String = str(board.lesson.get("mode", board.mode))
	var st: int = int(board.lesson.get("stage", board.stage))
	var multi := is_multi_round(board)
	var total := target_total(board) if multi else 0
	var known: Array = known_ways(world_id, total) if multi else []
	var all_ways: Array = valid_ways(board, false) if multi else []
	var alt_ways: Array = []
	if multi and all_ways.size() >= 2 and not known.is_empty():
		var known_sigs: Dictionary = {}
		for w in known:
			known_sigs[way_sig(board.mode, w)] = true
		for w in all_ways:
			if not known_sigs.has(way_sig(board.mode, w)):
				alt_ways.append(w)
	var prev_snap := _prior_snapshot(world_id, st, allow_same_stage)
	# 仅当本轮具备真多解（>= 2 种合法组合）或存在跨关/重玩前序记录时，才以同总数历史解做对照。
	var can_try_new: bool = multi and all_ways.size() >= 2 and not known.is_empty() and not alt_ways.is_empty()
	var prev_way: Array = known.back().duplicate() if (not known.is_empty() and (not prev_snap.is_empty() or all_ways.size() >= 2)) else []
	if prev_snap.is_empty() and prev_way.is_empty():
		return {}
	# 若同总数已有历史解法，优先展示同总数的上次实物组合，直接构成多解迁移对照。
	var display_snap: Dictionary = prev_snap
	if not prev_way.is_empty():
		display_snap = {
			"lesson": str(prev_snap.get("lesson", "")),
			"stage": int(prev_snap.get("stage", st)),
			"kind": board.mode,
			"total": total,
			"parts": prev_way.duplicate(),
			"icon": "acorn" if board.mode == "tree" else ("coin" if board.mode == "market" else ("weight" if board.mode == "scale" else "board")),
			"meta": {"fixed": int(board.data.get("fixed", 0))} if board.mode == "scale" else {}
		}
	var rect := safe_badge_rect(board)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return {}
	return {
		"visible": true,
		"world": world_id,
		"mode": str(display_snap.get("kind", board.mode)),
		"from_stage": int(display_snap.get("stage", st)),
		"to_stage": st,
		"snap": display_snap,
		"rect": rect,
		"multi": multi,
		"total": total,
		"prev_way": prev_way,
		"used_count": known.size(),
		"total_ways": all_ways.size(),
		"alt_count": alt_ways.size(),
		"can_try_new": can_try_new
	}

# 只读查询某座概念岛在当前旅伴档案下的通关星数。优先走宿主 hub.done(id)，绝不越目录读档。
static func _read_journal_completed(folder: String) -> Dictionary:
	var clean := safe_folder(folder)
	if clean.is_empty():
		return {}
	var base := clean + "/journal.json"
	var best_rev := 0
	var best_done: Dictionary = {}
	for file in [base, base + ".new", base + ".old", base + ".next"]:
		if not FileAccess.file_exists(file):
			continue
		var f := FileAccess.open(file, FileAccess.READ)
		if f == null:
			continue
		if f.get_length() > 131072:
			f.close()
			continue
		var text := f.get_as_text()
		f.close()
		var parser := JSON.new()
		if parser.parse(text) != OK or not parser.data is Dictionary:
			continue
		var rec: Dictionary = parser.data
		var r = rec.get("revision", 0)
		if typeof(r) not in [TYPE_INT, TYPE_FLOAT] or int(r) < 1 or float(int(r)) != float(r):
			continue
		if not rec.get("completed") is Dictionary:
			continue
		if int(r) > best_rev:
			best_rev = int(r)
			best_done = rec.completed
	return best_done

static func world_mastery(world_id: String, hub = null, folder: String = "") -> Dictionary:
	var stars := 0
	var use_hub: bool = hub != null and hub.has_method("done")
	var completed: Dictionary = {} if use_hub else _read_journal_completed(folder)
	for i in 6:
		var lid := "%s_%02d" % [world_id, i + 1]
		var ok := false
		if use_hub:
			ok = bool(hub.done(lid))
		else:
			var v = completed.get(lid, 0)
			ok = (typeof(v) in [TYPE_INT, TYPE_FLOAT]) and int(v) > 0
		if ok:
			stars += 1
	return {
		"world": world_id,
		"stars": stars,
		"total": 6,
		"mastered": stars >= 6
	}
