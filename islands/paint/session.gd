extends RefCounted
## 纯笔迹层。画笔位置永远按孩子的手势记录，示范路径不用于替换他们画的东西。

const Folios = preload("res://paint/folios.gd")
const Sheet = preload("res://paint/sheet.gd")
# 灯、泪珠、按钮、纽扣、串珠和个人标记可以只有一个点。只放宽这些细节，不替孩子补完成幅画。
const DOTTED := {"rescue":[1],"guitar":[2],"hat":[2],"lantern":[1,2],"blue":[1],"shop":[2],"nightwalk":[2],"sleepbot":[1],"gift":[2],"coat":[2],"necklace":[1],"tower":[2],"trumpet":[1]}
# 想象课里的表情、花朵、心愿和背景添画允许直接用印章，但不放开外来接力贴画自动过关。
const OPEN_STAMP_IMAGINE := {"winter":[1],"picnic":[2],"wish":[1,2]}
const MAX_MARKS := 480
const MAX_POINTS := 48000
const MAX_INK_POINTS := 740
const MAX_UNDO := 64
const EXTRA_ROUTE_TOLERANCE := 24.0
const BRUSHES := ["pen","chalk","candy","glow","jelly"]
const TOOLS := ["pen","chalk","candy","glow","jelly","stamp"]
const PAPERS := ["plain","field","pool","air","pearl","night"]
const WIDTHS := [9.0,17.0,30.0,47.0]
const PAPER_RECT := Rect2(Vector2.ZERO,Sheet.SIZE)

var sheet
var free := false
var source_id := ""
var guide_index := 0
var hits := {}
# 仅缓存当前步骤的实际命中笔和有效点，不写进作品或历史记录。
var _hit_marks: Array = []
var _span_points := PackedVector2Array()
var _span_bounds := Rect2()
var marks: Array = []
var past: Array = []
var future: Array = []
var misses := 0
var total_points := 0
var paper := "plain"
var mirror := false
var tool := "pen"
var stamp := 0
var erasing := false
var selected := Sheet.RED
var width := 17.0
var current: Dictionary = {}
var removing := false
var removed := false
var before_erase: Array = []
var dirty := false
var revision := 0
var erase_cursor := Vector2.ZERO
var erase_outside := false
# 以下为单次按压越界收/续笔的内存态，绝不写入存档或撤销历史，保持 .ink 兼容。
var stroke_outside := false
var outside_cursor := Vector2.ZERO
var edge_event := ""
var _stroke_style: Dictionary = {}
var _stroke_result := "idle"
var _stroke_missed := false
var _stroke_locked := false
var _stroke_saved := false
var can_advance := false
var last_group := 0
var own_color := false
var own_width := false

func start(id: String, draft: Dictionary = {}) -> void:
	free = id == "free"
	source_id = draft.get("base",id) if free else id
	sheet = Folios.page(source_id)
	marks = draft.get("marks",[]).duplicate()
	last_group = 0
	for mark in marks:
		last_group = maxi(last_group,mark.get("group",0))
		if not mark.has("bounds"):mark.bounds = _bounds(mark.points)
	paper = draft.get("paper","plain") if source_id == "free" else sheet.scenery
	if source_id == "free": sheet.prepare("free",paper,"float")
	mirror = draft.get("mirror",sheet.mirror) if free else sheet.mirror
	past.clear()
	future.clear()
	current.clear()
	removed = false
	removing = false
	before_erase.clear()
	_reset_edge_state()
	tool = "pen"
	erasing = false
	stamp = 0
	width = 17.0
	own_color = false
	own_width = false
	selected = Sheet.GOLD if paper == "night" else Sheet.RED
	var restored := _refresh()
	_recommend()
	if draft.get("tool","") in TOOLS:
		tool = draft.tool
		selected = draft.get("color",selected)
		width = draft.get("width",width)
		stamp = draft.get("stamp",0)
		own_color = draft.get("own_color",false)
		own_width = draft.get("own_width",false)
		# 旧版擦除后可能记下了错误步骤的推荐笔。只纠正明确为自动推荐的笔，不改孩子的选择。
		if restored and not is_open():
			for previous in sheet.steps:
				if not draft.get("own_color",true) and selected==previous.color:selected = task().color
				if not draft.get("own_width",true) and width==previous.width:width = task().width
	misses = 0
	dirty = false
	revision += 1

func record() -> Dictionary:
	return {"base":source_id,"marks":marks.duplicate(),"mirror":mirror,"tool":tool,
		"width":width,"color":selected,"stamp":stamp,"paper":paper,"own_color":own_color,"own_width":own_width}

func is_open() -> bool:
	return free or guide_index >= sheet.steps.size()

func task() -> Dictionary:
	return {} if is_open() else sheet.steps[guide_index]

func full() -> bool:
	return marks.size() >= MAX_MARKS or total_points >= MAX_POINTS

# 若重新核对后的步骤与旧命中记录不同，读档时可一并修正自动推荐笔。
func _refresh() -> bool:
	can_advance = false
	total_points = 0
	guide_index = 0
	hits.clear()
	_hit_marks.clear()
	_span_points.clear()
	for mark in marks:
		total_points += mark.points.size()
	if free:return false
	var restored := false
	for index in sheet.steps.size():
		hits.clear()
		_hit_marks.clear()
		_span_points.clear()
		var step: Dictionary = sheet.steps[index]
		for mark in marks:
			if mark.stage == index and mark.hit >= 0:
				hits[mark.hit] = true
				_hit_marks.append(mark)
		# 原来命中的笔优先。仅在可选目标不足时查找添画，不改草稿、画册或撤销栈里的原笔迹。
		if hits.size()<step.need and step.paths.size()>step.need and step.kind in ["dot","trace"]:
			for mark in marks:
				if mark.hit>=0 or (mark.stage>=0 and mark.stage<=index):continue
				var extra := _extra_target(mark,mark.stage if mark.stage>=0 else sheet.steps.size())
				if extra.x!=index or hits.has(extra.y) or _repeated_hit(step.kind,mark.points):continue
				hits[extra.y] = true
				_hit_marks.append(mark)
				if hits.size()>=step.need:
					restored = true
					break
		if step.kind=="imagine":
			# 第二个点的旧命中记录不能单独作证，撤销、擦除和读档都要看同一步剩下的笔。
			if not _enough():
				restored = restored or not hits.is_empty()
				hits.clear()
				_hit_marks.clear()
				return restored
			restored = restored or hits.is_empty()
			hits[0] = true
		if hits.size() < step.need: return restored
		if step.kind=="create":
			# 擦掉主体后重新补画时，旧微点的确认记录不能代替孩子再点一次箭头。
			if not _enough(true):
				can_advance = _enough()
				return restored
		guide_index += 1
	hits.clear()
	_hit_marks.clear()
	return restored

func _extra_radius(step: Dictionary) -> float:
	return 54.0 if source_id=="alien" else maxf(36.0,step.width*0.84)

func _extra_target(mark: Dictionary, before: int) -> Vector2i:
	# 只认已画过的步骤。就近归到唯一目标，不能因最近的点已被占用就挪给旁边的点。
	var best := Vector2i(-1,-1)
	if mark.tool=="stamp" or mark.has("group"):return best
	var raw: PackedVector2Array = mark.points
	var is_dot: bool = mark.bounds.size.length_squared()<144.0
	# 连续点画时，按下已比较过两步距离，交界处优先当前目标。
	if is_dot and before<sheet.steps.size() and sheet.steps[before].kind=="dot":return best
	var nearest := INF
	for i in before:
		var step: Dictionary = sheet.steps[i]
		if step.paths.size()<=step.need:continue
		if is_dot and step.kind=="dot":
			var limit := _extra_radius(step)
			for k in step.paths.size():
				var point: Vector2 = step.paths[k][0]
				var distance := raw[0].distance_to(point)
				if mirror:distance = minf(distance,flip(raw[0]).distance_to(point))
				if distance<limit and distance<nearest:
					nearest = distance
					best = Vector2i(i,k)
		elif not is_dot and step.kind=="trace":
			# 添画比课堂描线更严格，起止点及整条路线都要靠近示范，横穿或短划不能代替描线。
			for k in step.paths.size():
				var path: PackedVector2Array = step.paths[k]
				if not _follows_route(mark,path):continue
				if _trace_score(path,sample(raw,9.0),0.0)>=0.0:return Vector2i(i,k)
	return best

func _follows_route(mark: Dictionary, path: PackedVector2Array) -> bool:
	return _extra_route(mark,path) or (mirror and _extra_route(mark,path,true))

static func _extra_route(mark: Dictionary, path: PackedVector2Array, reflect: bool = false) -> bool:
	var raw: PackedVector2Array = mark.points
	if path[0].distance_squared_to(path[-1])<1.0:
		# 蘑菇上的圆没有固定起笔处。只轮换示范的起点，原笔迹、方向和大小均不改动。
		if raw[0].distance_to(raw[-1])>EXTRA_ROUTE_TOLERANCE:return false
		var offset: Vector2 = raw[0]-mark.bounds.get_center()
		if reflect:offset.x = -offset.x
		var start := _bounds(path).get_center()+offset
		var at := 0
		for i in path.size()-1:
			if start.distance_squared_to(path[i])<start.distance_squared_to(path[at]):at = i
		path = path.slice(at,-1)+path.slice(0,at+1)
	return _repeats(raw,path,reflect,EXTRA_ROUTE_TOLERANCE)

func _stamp_imagine(index: int = guide_index) -> bool:
	return index in OPEN_STAMP_IMAGINE.get(source_id,[])

func _field_margin() -> float:
	return 11.0 if creating() and task().strict_zone else 6.0

func creating() -> bool:
	return not is_open() and sheet.steps[guide_index].kind=="create"

func needs_line() -> bool:
	return not is_open() and (task().kind=="trace" or (task().kind=="imagine" and not _stamp_imagine()) or (creating() and not task().allow_stamp))

func can_turn() -> bool:
	return can_advance

func _legacy_leeway(zone: Rect2) -> int:
	# 旧想象课没保存放宽级别。用同一步命中前剩余的尝试次数推算，不把所有纸边的点算进来。
	var level := 0
	for mark in marks:
		if mark.stage!=guide_index or mark.tool=="stamp" or mark.has("leeway"):continue
		if mark.hit>=0:
			# 已命中的笔本身至少碰过当时的有效区，前面的尝试可能已被擦掉。
			while level<3 and _within(mark.points,zone.grow(38+level*27)).is_empty():level += 1
			return level
		level = mini(3,level+1)
	return 0

func _enough(confirmed_only: bool = false, added: Dictionary = {}) -> bool:
	var step := task()
	if step.is_empty() or step.kind not in ["create","imagine"]:return false
	var imagine: bool = step.kind=="imagine"
	var span := 12.0 if imagine else float(step.span)
	var legacy := -1
	if added.is_empty():_span_points.clear()
	# 新落笔只追加这笔在有效区域内的部分。读档、擦除、撤销或确认才重建。
	for mark in (marks if added.is_empty() else [added]):
		if mark.stage!=guide_index or mark.has("group") or (not imagine and mark.hit<0):continue
		if confirmed_only and not mark.get("confirmed",false):continue
		var zone: Rect2 = step.zone
		if imagine:
			if not mark.has("leeway") and legacy<0:legacy = _legacy_leeway(zone)
			zone = zone.grow(38+mark.get("leeway",legacy)*27)
			if mark.tool=="stamp":
				if _stamp_imagine() and zone.has_point(mark.points[0]):return true
				continue
		else:
			if mark.tool=="stamp":
				if step.allow_stamp:return true
				continue
			if step.allow_stamp and guide_index in DOTTED.get(source_id,[]) and zone.has_point(mark.points[0]):return true
			if not step.strict_zone:zone = zone.grow(40+mark.get("leeway",3)*28)
		var inside := _within(mark.points,zone)
		if inside.is_empty():continue
		if _span_points.is_empty():_span_bounds = Rect2(inside[0],Vector2.ZERO)
		for p in inside:
			_span_bounds = _span_bounds.expand(p)
			if maxf(_span_bounds.size.x,_span_bounds.size.y)>=span:return true
		_span_points.append_array(inside)
	if _span_points.size()<2 or _span_bounds.size.length_squared()<span*span:return false
	# 斜向临界时，外框对角线可能根本没画过。只比较凸包的对踵点，避免两两遍历长笔迹。
	_span_points = Geometry2D.convex_hull(_span_points)
	var count := _span_points.size()-1
	var opposite := 1
	for i in count:
		var edge := _span_points[i+1]-_span_points[i]
		while edge.cross(_span_points[opposite+1]-_span_points[opposite])>0.0:
			opposite = (opposite+1)%count
		for p in [_span_points[i],_span_points[i+1]]:
			if p.distance_squared_to(_span_points[opposite])>=span*span:return true
	return false

func turn() -> String:
	if not can_turn():return "idle"
	# 孩子按箭头才进入下一部分。用独立副本标记完成，撤销一步可回到创作状态。
	var previous := marks
	marks = previous.duplicate()
	for i in marks.size():
		if marks[i].stage == guide_index and marks[i].hit>=0:
			if marks[i].tool=="stamp" and needs_line():continue
			marks[i] = previous[i].duplicate()
			marks[i].confirmed = true
	_remember(previous)
	_refresh()
	# 擦掉多余一笔后可直接翻页。下一步先拿回画笔，避免误擦作品或继续播橡皮提示。
	erasing = false
	_recommend()
	misses = 0
	return "ready" if is_open() else "next"

func _recommend() -> void:
	if not is_open():
		var step := task()
		if not own_color:selected = step.color
		if not own_width:width = step.width
		if tool == "stamp" and needs_line():
			tool = "pen"

func suggested_pen() -> void:
	own_color = false
	own_width = false
	erasing = false
	tool = "pen"
	_recommend()

func choose_color(color: Color) -> void:
	selected = color
	own_color = true
	erasing = false

func _set_edited() -> void:
	dirty = true
	revision += 1

func _remember(previous: Array) -> void:
	past.append(previous)
	if past.size() > MAX_UNDO:past.pop_front()
	future.clear()
	_set_edited()

func rewind(redo: bool = false) -> bool:
	cancel()
	var source := future if redo else past
	var other := past if redo else future
	if source.is_empty():return false
	var index := guide_index
	other.append(marks)
	marks = source.pop_back()
	_refresh()
	if index != guide_index:
		_recommend()
	misses = 0
	_set_edited()
	return true

func field() -> Rect2:
	if creating() and task().strict_zone:return task().zone
	return Rect2(Vector2.ZERO,Sheet.SIZE)

func _reset_edge_state() -> void:
	stroke_outside = false
	outside_cursor = Vector2.ZERO
	edge_event = ""
	_stroke_style.clear()
	_stroke_result = "idle"
	_stroke_missed = false
	_stroke_locked = false
	_stroke_saved = false

func _inner_rect() -> Rect2:
	var inset := 40.0 if tool == "stamp" else width*0.66+3.0
	return field().grow(-inset)

func _inset(p: Vector2) -> Vector2:
	var rect := _inner_rect()
	return p.clamp(rect.position,rect.end)

static func _clip_segment(a: Vector2, b: Vector2, rect: Rect2) -> PackedVector2Array:
	# 计算线段 a->b 与安全绘画矩形的交段，供出纸收笔与回纸续笔定位精准边界交点。
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		var delta: float = b[axis]-a[axis]
		if absf(delta)<0.0001:
			if a[axis]<rect.position[axis] or a[axis]>rect.end[axis]:
				return PackedVector2Array()
			continue
		var low: float = (rect.position[axis]-a[axis])/delta
		var high: float = (rect.end[axis]-a[axis])/delta
		enter = maxf(enter,minf(low,high))
		leave = minf(leave,maxf(low,high))
	if enter>leave:return PackedVector2Array()
	return PackedVector2Array([a.lerp(b,enter),a.lerp(b,leave)])

func _append_point(next: Vector2, min_sq: float = 6.25) -> void:
	var n: int = current.points.size()
	if current.points[n-1].distance_squared_to(next)<min_sq:return
	if n >= MAX_INK_POINTS:
		# 一直不抬手时抽稀前段、保留端点，笔尖仍能连续跟随。
		var shorter := PackedVector2Array()
		for i in range(0,n,2):shorter.append(current.points[i])
		shorter.append(current.points[-1])
		current.points = shorter
	current.points.append(next)

func _resume_inside(p: Vector2) -> void:
	# 从纸外滑回画纸时，自最近纸外点到纸内点的边界交点起新笔，杜绝与前段出纸点拉出长连线。
	var rect := _inner_rect()
	var inside_pt := p.clamp(rect.position,rect.end)
	var clipped := _clip_segment(outside_cursor,inside_pt,rect)
	var entry_pt := clipped[0] if clipped.size()>=2 else inside_pt
	var pts := PackedVector2Array([entry_pt])
	if entry_pt.distance_squared_to(inside_pt)>=6.25:
		pts.append(inside_pt)
	current = {
		"points":pts,
		"color":_stroke_style.get("color",selected),
		"width":_stroke_style.get("width",width),
		"tool":tool,
		"stamp":stamp,
		"mirror":mirror,
		"stage":-1 if is_open() else _stroke_style.get("stage",guide_index),
		"hit":-1
	}
	stroke_outside = false

static func _merge_result(first: String, second: String) -> String:
	const RANK := {"idle":0,"try":1,"paint":2,"hit":3,"decorate":4,"next":5,"ready":6}
	return second if int(RANK.get(second,0))>=int(RANK.get(first,0)) else first

func begin(p: Vector2) -> bool:
	cancel()
	if erasing:
		before_erase = marks.duplicate()
		removing = true
		removed = false
		erase_outside = false
		erase_cursor = p.clamp(Vector2(24,24),Sheet.SIZE-Vector2(24,24))
		_rub(erase_cursor,erase_cursor)
		return true
	if full() or not field().grow(_field_margin()).has_point(p):return false
	var first := _inset(p)
	current = {"points":PackedVector2Array([first]),"color":selected,"width":width,
		"tool":tool,"stamp":stamp,"mirror":mirror,"stage":-1 if is_open() else guide_index,"hit":-1}
	# 花瓣画到规定数量后，还有孩子想把剩下的花瓣点完。保留原颜色和粗细，不发错误提示。
	if not is_open() and guide_index>0 and task().kind=="dot" and tool!="stamp":
		var active_dist := INF
		for target in task().paths:
			active_dist = minf(active_dist,p.distance_to(target[0]))
		for i in range(guide_index-1,-1,-1):
			var earlier: Dictionary = sheet.steps[i]
			if earlier.kind!="dot":continue
			for old in earlier.paths:
				var dist := p.distance_to(old[0])
				if dist<_extra_radius(earlier) and dist+26<active_dist:
					current.stage = -1
					if not own_color:current.color = earlier.color
					if not own_width:current.width = earlier.width
					_stroke_style = {"color":current.color,"width":current.width,"stage":current.stage}
					return true
	_stroke_style = {"color":current.color,"width":current.width,"stage":current.stage}
	return true

func move(p: Vector2) -> void:
	if removing:
		# 无论主课还是自由画室，橡皮滑出画纸即停擦；回纸后从新落点起擦，不跨空白连线。
		if not PAPER_RECT.has_point(p):
			erase_outside = true
			return
		var next_center := p.clamp(Vector2(24,24),Sheet.SIZE-Vector2(24,24))
		_rub(next_center if erase_outside else erase_cursor,next_center)
		erase_outside = false
		erase_cursor = next_center
		return
	if _stroke_locked:return
	if not current.is_empty() and current.tool == "stamp":return
	# 果冻画笔依赖单笔首尾闭合生成色块，越界时不拆段，保持原 _inset(p) 连续采样。
	if not current.is_empty() and current.tool == "jelly":
		_append_point(_inset(p))
		return
	if stroke_outside:
		if not PAPER_RECT.has_point(p) or full() or not field().grow(_field_margin()).has_point(p):
			outside_cursor = p
			return
		_resume_inside(p)
		return
	if current.is_empty():return
	if not PAPER_RECT.has_point(p):
		# 手绘滑出画纸（含 16:10 上下扩展带与 20:9 左右侧边）：按交点平顺收笔，再等待回纸续笔。
		var rect := _inner_rect()
		var prev: Vector2 = current.points[-1]
		var clipped := _clip_segment(prev,p,rect)
		if clipped.size()>=2:
			_append_point(clipped[1],1.0)
		var res := _commit_mark(true)
		outside_cursor = p
		if res in ["next","ready","decorate"]:
			_stroke_locked = true
			stroke_outside = false
			edge_event = res
		else:
			stroke_outside = true
			if res == "try":
				_stroke_missed = true
			elif res != "idle":
				_stroke_result = _merge_result(_stroke_result,res)
		return
	_append_point(_inset(p))

func cancel() -> void:
	current.clear()
	_reset_edge_state()
	if removing and removed:
		marks = before_erase
		revision += 1
	removing = false
	removed = false
	before_erase = []

func _commit_mark(segmented: bool) -> String:
	if current.is_empty():return "idle"
	var mark := current
	current = {}
	var raw: PackedVector2Array = mark.points
	# 轻微平滑手抖，只移动中间的采样点，起点和落点不变。
	if raw.size() > 3:
		var points := raw.duplicate()
		for i in range(1,raw.size()-1):
			points[i] = raw[i]*0.6+(raw[i-1]+raw[i+1])*0.2
		mark.points = points
	mark.bounds = _bounds(mark.points)
	if mark.tool=="jelly":
		mark.fill = jelly_shape(mark.points,mark.bounds,mark.width)
	# 需要孩子亲手画的步骤仍可用印章装饰，盖完自动拿回画笔。
	var decoration: bool = mark.tool=="stamp" and needs_line()
	if decoration:mark.stage = -1
	# 补画前面步骤的可选目标时，不抢当前任务、不累计失误，也不打断口播。
	if mark.stage>0 and not creating():
		var extra := _extra_target(mark,mark.stage)
		if extra.x>=0:
			mark.stage = -1
			# 星球访客允许任意数量的眼睛，仍沿用眼睛的推荐笔。
			if source_id=="alien" and extra.x==1:
				if not own_color:mark.color = sheet.steps[1].color
				if not own_width:mark.width = sheet.steps[1].width
	var open: bool = mark.stage<0
	if not open:
		mark.hit = _choose_hit(mark)
	# 单次按住手势无论越界分段几次，只在首段落入 marks 前记录一次撤销快照，
	# 保证孩子“画一笔、点一次撤销就整笔撤完”。
	if not _stroke_saved:
		_remember(marks.duplicate())
		_stroke_saved = true
	else:
		_set_edited()
	marks.append(mark)
	var prev := guide_index
	total_points += mark.points.size()
	if mark.hit>=0:
		if creating():
			hits[mark.hit] = true
			if not can_advance:can_advance = _enough(false,mark)
		else:
			_refresh()
	if decoration:
		tool = "pen"
		return "decorate"
	if open:return "paint"
	if guide_index != prev:
		misses = 0
		if is_open():return "ready"
		_recommend()
		return "next"
	if mark.hit >= 0:
		misses = 0
		return "hit"
	if not segmented:
		misses += 1
	return "try"

func commit() -> String:
	if removing:
		removing = false
		if not removed:
			before_erase = []
			return "idle"
		_remember(before_erase)
		before_erase = []
		removed = false
		_refresh()
		if not is_open(): _recommend()
		return "erase"
	if _stroke_locked:
		_reset_edge_state()
		return "idle"
	if not current.is_empty():
		var prior := _stroke_result
		var result := _commit_mark(prior == "hit")
		_reset_edge_state()
		if result == "try" and prior != "idle":
			return prior
		return _merge_result(prior,result)
	var result := _stroke_result
	var missed := _stroke_missed
	_reset_edge_state()
	if result != "idle":return result
	if missed:
		misses += 1
		return "try"
	return "idle"

static func jelly_shape(path: PackedVector2Array, bounds: Rect2, width: float) -> PackedVector2Array:
	# 只有孩子自己围起来的轮廓才变成色块。开口太大、形状过小或自相交时保留原笔迹。
	var empty := PackedVector2Array()
	if path.size()<4 or minf(bounds.size.x,bounds.size.y)<22.0:return empty
	var tolerance := clampf(maxf(bounds.size.x,bounds.size.y)*0.22+width*0.21,16.0,60.0)
	if path[0].distance_to(path[-1])>tolerance:return empty
	var poly := PackedVector2Array([path[0]])
	var threshold := maxf(3.0,bounds.size.length()/124.0)
	for i in range(1,path.size()):
		if poly[-1].distance_to(path[i])>=threshold:poly.append(path[i])
	while poly.size()>3 and poly[-1].distance_to(path[0])<threshold:
		poly = poly.slice(0,-1)
	if poly.size()<3 or poly.size()>360:return empty
	if Geometry2D.triangulate_polygon(poly).is_empty():return empty
	var reflected := PackedVector2Array()
	for point in poly:reflected.append(flip(point))
	if Geometry2D.triangulate_polygon(reflected).is_empty():return empty
	return poly

func paste(items: Array) -> bool:
	if not free or items.is_empty() or marks.size()+items.size()>MAX_MARKS:return false
	var count := total_points
	for item in items:count += item.points.size()
	if count>MAX_POINTS:return false
	_remember(marks.duplicate())
	last_group += 1
	for item in items:
		item.group = last_group
		marks.append(item)
	erasing = false
	_refresh()
	return true

func _rub(a: Vector2, b: Vector2) -> void:
	# 一次擦除可带走多笔，松手后只需一次撤销就能一起找回。
	var clusters := {}
	for i in range(marks.size()-1,-1,-1):
		var m: Dictionary = marks[i]
		if _rubs(m,a,b) or (m.mirror and _rubs(m,flip(a),flip(b))):
			if m.has("group"):clusters[m.group] = true
			marks.remove_at(i)
			removed = true
			revision += 1
	if not clusters.is_empty():
		for i in range(marks.size()-1,-1,-1):
			if marks[i].get("group",0) in clusters:marks.remove_at(i)

static func _bounds(path: PackedVector2Array) -> Rect2:
	var result := Rect2(path[0],Vector2.ZERO)
	for p in path:result = result.expand(p)
	return result

func _rubs(mark: Dictionary, a: Vector2, b: Vector2) -> bool:
	var limit := 23.0+(float(mark.get("radius",35.0)) if mark.tool=="stamp" else float(mark.width)*0.5)
	# 先排除橡皮碰不到的整笔，避免在低端平板上逐帧扫描整张纸。
	var region := Rect2(a,b-a).abs().grow(limit)
	if mark.has("bounds") and not region.intersects(mark.bounds,true):return false
	if mark.has("fill") and not mark.fill.is_empty() and Geometry2D.is_point_in_polygon(b,mark.fill):return true
	var points: PackedVector2Array = mark.points
	var r2 := limit*limit
	for i in points.size():
		if distance_sq(points[i],a,b)<=r2:return true
		if i:
			# 兼容快划产生的稀疏采样，以及橡皮在一个点按下就抬手。
			var c := points[i-1]
			var d := points[i]
			if distance_sq(a,c,d)<=r2 or distance_sq(b,c,d)<=r2:return true
			if (d-c).cross(a-c)*(d-c).cross(b-c)<0.0 and (b-a).cross(c-a)*(b-a).cross(d-a)<0.0:
				return true
	return false

static func flip(p: Vector2) -> Vector2:
	return Vector2(Sheet.SIZE.x-p.x,p.y)

static func distance_sq(q: Vector2, a: Vector2, b: Vector2) -> float:
	var v := b-a
	if v.length_squared()<0.0001:return q.distance_squared_to(a)
	return q.distance_squared_to(a+v*clampf((q-a).dot(v)/v.length_squared(),0,1))

static func sample(path: PackedVector2Array, spacing: float = 15.0) -> PackedVector2Array:
	if path.size() < 2:return path
	# 快速跨纸来回划动也不会让彩虹笔或手势匹配生成无界的点列。
	if path.size()>5:
		var length := 0.0
		for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
		spacing = maxf(spacing,length/540.0)
	var points := PackedVector2Array([path[0]])
	var left := spacing
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		var dist := a.distance_to(b)
		if dist<0.001: continue
		while dist>=left:
			a = a.lerp(b,left/dist)
			points.append(a)
			dist -= left
			left = spacing
		left -= dist
	if points[-1].distance_squared_to(path[-1])>1.0: points.append(path[-1])
	return points

static func _within(raw: PackedVector2Array, zone: Rect2) -> PackedVector2Array:
	# 慢设备可能只收到按下和松开。对每段求矩形内的两端，不能把区域外长线计入有效跨度。
	var inside := PackedVector2Array()
	# 所有采样点都在矩形内时，连接它们的线段也在里面，不必重复构造每段的端点。
	var contained := true
	for p in raw:
		if not zone.has_point(p):
			contained = false
			break
	if contained:return raw
	for i in range(1,raw.size()):
		var a := raw[i-1]
		var b := raw[i]
		var enter := 0.0
		var leave := 1.0
		for axis in 2:
			var delta: float = b[axis]-a[axis]
			if absf(delta)<0.0001:
				if a[axis]<zone.position[axis] or a[axis]>zone.end[axis]:
					leave = -1.0
					break
				continue
			var low: float = (zone.position[axis]-a[axis])/delta
			var high: float = (zone.end[axis]-a[axis])/delta
			enter = maxf(enter,minf(low,high))
			leave = minf(leave,maxf(low,high))
		if enter<=leave:
			inside.append(a.lerp(b,enter))
			inside.append(a.lerp(b,leave))
	return inside

static func _even_points(path: PackedVector2Array) -> PackedVector2Array:
	# 等距取样后，同一笔即使两次落点的频率不同也能比较。
	var length := 0.0
	for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
	if length<1.0:return path
	return sample(path,length/12.0)

static func _repeats(raw: PackedVector2Array, earlier: PackedVector2Array, reflect: bool = false, tolerance: float = 7.0) -> bool:
	# 只比较起止点都贴近的笔迹。小幅手抖、反着描或镜像描，同一条不算两个目标。
	if raw.size()<2 or earlier.size()<2:return false
	var a := flip(raw[0]) if reflect else raw[0]
	var b := flip(raw[-1]) if reflect else raw[-1]
	var end_limit := maxf(10.0,tolerance)*maxf(10.0,tolerance)
	var forward := a.distance_squared_to(earlier[0])<=end_limit and b.distance_squared_to(earlier[-1])<=end_limit
	var reverse := a.distance_squared_to(earlier[-1])<=end_limit and b.distance_squared_to(earlier[0])<=end_limit
	if not forward and not reverse:return false
	var line := _even_points(raw)
	var other := _even_points(earlier)
	if line.size()!=other.size():return false
	var same := 0.0
	var backwards := 0.0
	for i in line.size():
		var p := flip(line[i]) if reflect else line[i]
		same += p.distance_squared_to(other[i])
		backwards += p.distance_squared_to(other[-1-i])
	var limit := tolerance*tolerance*line.size()
	return (forward and same<=limit) or (reverse and backwards<=limit)

func _repeated_hit(kind: String, raw: PackedVector2Array) -> bool:
	# 退回本步时，留下的添画也要参与判重，包括镜像和反向重描。
	for done in _hit_marks:
		if kind=="dot":
			var prior: Vector2 = done.points[0]
			if prior.distance_to(raw[0])<20 or (mirror and flip(prior).distance_to(raw[0])<20):return true
		elif _repeats(raw,done.points) or (mirror and _repeats(raw,done.points,true)):return true
	return false

func _repeated_trace(mark: Dictionary) -> bool:
	if hits.is_empty():return false
	if _repeated_hit("trace",mark.points):return true
	# 分段达标后，最后一段不代表整条线。完整重描也不能顶替另一条，后续接笔同样排除。
	var paths: Array = task().paths
	for k in paths.size():
		if hits.has(k) and _follows_route(mark,paths[k]):return true
	return false

func _choose_hit(mark: Dictionary) -> int:
	var step := task()
	var raw: PackedVector2Array = mark.points
	if step.kind=="create":
		var zone: Rect2 = step.zone
		if not step.strict_zone:
			mark.leeway = mini(misses,3)
			zone = zone.grow(40+mark.leeway*28)
		return -1 if _within(raw,zone).is_empty() else 0
	if step.kind=="imagine":
		mark.leeway = mini(3,misses)
		if _enough(false,mark):return 0
		# 雪人表情允许先点第一只眼睛：首点落区先记命中不计失误，仍需第二笔或足够跨度才推进。
		if source_id=="winter" and guide_index==1 and mark.tool!="stamp" and not mark.has("group"):
			var face_zone: Rect2 = step.zone.grow(38+mark.leeway*27)
			if not _within(raw,face_zone).is_empty():
				var prior_inside := false
				for earlier in marks:
					if earlier.stage==guide_index and earlier.tool!="stamp" and not earlier.has("group") and not _within(earlier.points,face_zone).is_empty():
						prior_inside = true
						break
				if not prior_inside:return 0
		return -1
	if step.kind=="trace":
		if raw.size()<2 or mark.tool=="stamp" or _repeated_trace(mark):return -1
	elif _repeated_hit(step.kind,raw):return -1
	var best := -1
	var best_score := -INF
	var extra := minf(misses,3)*14.0
	var sampled := sample(raw,9.0)
	for k in step.paths.size():
		var path: PackedVector2Array = step.paths[k]
		var score := -1.0
		if step.kind=="dot":
			var d := raw[0].distance_to(path[0])
			if mirror:d = minf(d,flip(raw[0]).distance_to(path[0]))
			if hits.has(k):
				# 葡萄、花瓣等大圆内再点一次仍是同一颗，不挪给旁边未点的目标。
				if d<=step.width*0.5:return -1
				continue
			var limit := 50.0+float(step.width)*0.40+extra
			if d<=limit:score = 1.0-d/limit
		else:
			if hits.has(k):continue
			score = _trace_score(path,sampled,extra)
			if score<0.0 and sampled.size()>1:
				score = _continued(path,sampled,extra)
		if score>=0.0 and score>best_score:
			best_score = score
			best = k
	return best

func _continued(path: PackedVector2Array, samples: PackedVector2Array, extra: float) -> float:
	# 读档或撤销会清空连续尝试数。续画只看本步实际保留的短线，不依赖提示计数。
	var parts := []
	for i in range(marks.size()-1,maxi(-1,marks.size()-9),-1):
		var older: Dictionary = marks[i]
		if older.stage!=guide_index or older.hit>=0 or older.tool=="stamp":continue
		if older.bounds.size.length()<6.0 or _repeated_trace(older):continue
		parts.append(older.points)
		if parts.size()>=5:break
	if parts.is_empty():return -1.0
	extra = maxf(extra,mini(parts.size(),3)*14.0)
	var guide := sample(path,18.0)
	var near := false
	var margin := 48.0+extra
	for p in samples:
		for q in guide:
			if p.distance_squared_to(q)<margin*margin or (mirror and flip(p).distance_squared_to(q)<margin*margin):
				near = true
				break
		if near:break
	if not near:return -1.0
	var together := samples.duplicate()
	var lifts := {}
	for part in parts:
		lifts[together.size()] = true
		together.append_array(sample(part,12.0))
	return _trace_score(path,together,extra,lifts)

func _trace_score(path: PackedVector2Array, actual: PackedVector2Array, extra: float, lifts: Dictionary = {}) -> float:
	# 允许反向、歪斜与偏离；覆盖到一段目标并确实移动笔尖即可，不要求描得像字帖。
	var ideal := sample(path,16.0)
	var radius := 48.0+extra
	var hit_count := 0
	var near_sum := 0.0
	var active_span := 0.0
	var first := Vector2.ZERO
	var farthest := Vector2.ZERO
	for q in ideal:
		var min_d := INF
		for p in actual:
			var d := p.distance_squared_to(q)
			if mirror:d = minf(d,flip(p).distance_squared_to(q))
			if d < min_d:
				min_d = d
				if d<16.0:break
		if min_d<=radius*radius:
			hit_count += 1
			near_sum += 1.0-sqrt(min_d)/radius
	var minimum := clampf(ideal.size()*16.0*0.18,15.0,75.0)*(1.0-extra*0.01)
	if hit_count<maxi(2,ceili(ideal.size()*(0.22-extra*0.0025))):return -1.0
	# 明确的长直线也要沿着示范方向走一点，单纯垂直穿过不会算完成。弧线、短线不受影响。
	var chord := ideal[-1]-ideal[0]
	var check_axis := chord.length()>=maxf(84.0,(ideal.size()-2)*15.0)
	var axis := chord.normalized()
	var low := INF
	var high := -INF
	var split := not lifts.is_empty()
	var previous := -1
	var travel := 0.0
	var travel_along := 0.0
	for i in actual.size():
		var p := actual[i]
		var mirrored := flip(p) if mirror else p
		for q in ideal:
			var direct_distance := p.distance_squared_to(q)
			var mirror_distance := mirrored.distance_squared_to(q) if mirror else INF
			if direct_distance>=radius*radius and mirror_distance>=radius*radius:continue
			var reflected := mirror_distance<direct_distance
			var local := mirrored if reflected else p
			var point := local if split else p
			if previous<0:
				first = point
				farthest = point
			elif split:
				# 接笔处可能在弧线中间，同时和已经走到的远端比较，不能只量半段。
				active_span = maxf(active_span,point.distance_to(farthest))
				if point.distance_squared_to(first)>farthest.distance_squared_to(first):farthest = point
				# 只累计同一笔在示范附近真正走过的距离。两次竖划之间的空白不算横线。
				if previous==i-1 and not lifts.has(i):
					var delta := p-actual[previous]
					if reflected:delta.x = -delta.x
					travel += delta.length()
					if check_axis:travel_along += absf(delta.dot(axis))
			active_span = maxf(active_span,point.distance_to(first))
			previous = i
			if check_axis:
				var along := local.dot(axis)
				low = minf(low,along)
				high = maxf(high,along)
				# 多段短线可以从中间起笔，按两端实际达到的范围计入。
				active_span = maxf(active_span,high-low)
			break
		if active_span<minimum or (check_axis and high-low<minimum*0.44):continue
		if split and (travel<minimum or (check_axis and travel_along<minimum*0.44)):continue
		return (hit_count+near_sum)/ideal.size()
	return -1.0
