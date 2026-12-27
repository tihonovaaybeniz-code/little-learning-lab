extends RefCounted
## 仅保存陶器形状、釉色和表面坐标。选择工具、旋转观察或打开样品都不改变作品。
const Clay = preload("res://paint/outing/clay.gd")
const Lines = preload("res://paint/outing/lines.gd")
const Pigment = preload("res://paint/pigment.gd")
const TERRA := Color("#d99772")
const Brush = preload("res://paint/outing/brush.gd")
const Sample = preload("res://paint/outing/inspiration.gd")
const WIDTHS := Brush.WIDTHS
const STAMP_WIDTHS := Brush.STAMP_WIDTHS
const COPIES := Brush.COPIES
const PEN := Brush.PEN
const RAINBOW := Brush.RAINBOW
const BAND := Brush.BAND
const ERASER := Brush.ERASER
const STAMP := Brush.STAMP
const LIMIT := 256
const PER_MARK := 560
const MAX_SAMPLES := 18000
const HISTORY := 54
var data := {}
var past := []
var future := []
var revision := 0
var samples := 0
var layer := "shape"
var turn := 0.0
var brush := PEN
var pen_size := 1
var motif := 0
var copies := 1
var selected := Color.WHITE
var live := {}
var scratch := {}
var origin := Vector2.ZERO
var location := 0.0
var drag_mode := ""
var side := 1.0
var left_paper := false

static func fresh() -> Dictionary:
	return {"body":Clay.form(),"glaze":TERRA,"finish":1,"marks":[]}

static func _color(value) -> bool:
	if not value is Color:return false
	for channel in [value.r,value.g,value.b,value.a]:
		if not is_finite(channel) or channel<0.0 or channel>1.0:return false
	return value.a>0.99

static func valid(record) -> bool:
	if not record is Dictionary or record.size()!=4:return false
	if not Clay.valid(record.get("body")) or not _color(record.get("glaze")):return false
	if not record.get("finish") is int or record.finish<0 or record.finish>2:return false
	if not record.get("marks") is Array or record.marks.size()>LIMIT:return false
	var total := 0
	for m in record.marks:
		if not m is Dictionary or m.size()!=5:return false
		if not m.get("kind") is int or m.kind<0 or m.kind>STAMP:return false
		if not _color(m.get("color")) or not m.get("motif") is int or m.motif<0 or m.motif>=Lines.MOTIFS.size():return false
		if not m.get("copies") is int or not m.copies in COPIES:return false
		if not m.get("path") is PackedVector4Array or m.path.is_empty() or m.path.size()>PER_MARK:return false
		if m.kind in [STAMP,BAND] and m.path.size()!=1:return false
		total += m.path.size()
		if total>MAX_SAMPLES:return false
		for q in m.path:
			if not q.is_finite() or q.x<0.0 or q.x>1.0 or q.y<0.0 or q.y>1.0:return false
			if q.z<0.001 or q.z>0.17 or q.w<0.005 or q.w>0.26:return false
	return true

func start(world: int, record: Dictionary = {}, yaw: float = 0.0) -> void:
	data = record if not record.is_empty() else fresh()
	turn = fposmod(yaw,TAU)
	brush = PEN
	pen_size = 1
	layer = "shape"
	motif = Lines.ORDERS[world][6]
	selected = Pigment.PALETTE[Lines.ORDERS[world][7]]
	copies = 1
	past.clear()
	future.clear()
	cancel()
	_count()
	revision+=1

func _count() -> void:
	samples = 0
	for item in data.marks:samples+=item.path.size()

func full() -> bool:
	return data.marks.size()>=LIMIT or samples>=MAX_SAMPLES

func changed() -> bool:
	return data!=fresh()

func active_body() -> Dictionary:
	return data.body if scratch.is_empty() else scratch

func _apply(key: String, value) -> bool:
	if data[key]==value:return false
	past.append(data)
	if past.size()>HISTORY:past.pop_front()
	future.clear()
	data = data.duplicate()
	data[key] = value
	revision+=1
	if key=="marks":_count()
	return true

func undo(redo: bool = false) -> bool:
	cancel()
	var from := future if redo else past
	var to := past if redo else future
	if from.is_empty():return false
	to.append(data)
	data = from.pop_back()
	revision+=1
	_count()
	return true

func shape(id: int) -> bool:
	return _apply("body",Clay.form(id))

func soften() -> bool:
	return _apply("body",Clay.polish(data.body))

func use_color(color: Color) -> bool:
	if layer=="glaze":return _apply("glaze",color)
	selected = color
	if layer=="paint" and brush in [ERASER,RAINBOW]:brush=PEN
	return false

func finish(id: int) -> bool:
	return _apply("finish",id) if id>=0 and id<=2 else false

func start_shape(p: Vector2) -> bool:
	cancel()
	var level: float = (Clay.BASE-p.y)/(Clay.COS*data.body.h)
	if level< -0.15 or level>1.24:return false
	location = clampf(level,0.0,1.0)
	if absf(Clay.CENTER.x-p.x)>Clay.radius(data.body,location)+66:return false
	origin = p
	side = -1.0 if p.x<Clay.CENTER.x else 1.0
	drag_mode = "waiting"
	scratch = data.body
	return true

func start_height(p: Vector2) -> void:
	# 独立高度尺可以点击，也可以从任意位置起拖，不要求孩子精确按住瓶口。
	cancel()
	origin = p
	drag_mode = "gauge"
	scratch = data.body

func move_shape(p: Vector2) -> void:
	if scratch.is_empty():return
	var delta := p-origin
	if drag_mode=="waiting":
		if delta.length_squared()<16.0:return
		drag_mode = "height" if absf(delta.y)>absf(delta.x)*1.18 else "waist"
	if drag_mode=="gauge":
		if absf(delta.y)<4.0 and is_same(scratch,data.body):return
		scratch = Clay.stretch(data.body,delta.y/Clay.COS)
	elif drag_mode=="height":
		scratch = Clay.stretch(data.body,delta.y)
	else:
		# 手落在肚子正中时，无论向左还是向右都能拉出胀肚；靠边时往里收、往外放。
		var amount := absf(delta.x) if absf(origin.x-Clay.CENTER.x)<24.0 else delta.x*side
		scratch = Clay.pinch(data.body,location,amount*0.86)

func start_mark(p: Vector2) -> bool:
	cancel()
	if full() or (layer=="paint" and brush==ERASER and data.marks.is_empty()):return false
	var hit := Clay.pick(data.body,p,turn,31.0)
	if hit.is_empty():return false
	origin = p
	var kind := STAMP if layer=="stamp" else brush
	live = Brush.stroke(kind,selected,motif,copies if kind==STAMP else 1)
	_append(hit)
	return true

func move_mark(p: Vector2) -> bool:
	if live.is_empty() or left_paper or live.kind in [STAMP,BAND]:return false
	if live.path.size()>=PER_MARK or samples+live.path.size()>=MAX_SAMPLES:return false
	var hit := Clay.pick(data.body,p,turn,42.0)
	if hit.is_empty():
		# 出界就停笔，避免手从另一边绕回来时画一道横贯陶器的误线。
		left_paper = true
		return false
	return _append(hit)

func _append(hit: Dictionary) -> bool:
	var uv: Vector2 = hit.uv
	var radius: float = STAMP_WIDTHS[pen_size] if live.kind==STAMP else WIDTHS[pen_size]
	if live.kind==ERASER:radius=maxf(radius,15.5)
	if live.kind==STAMP:
		if copies==8:radius=minf(radius,hit.r*TAU/17.0)
		# 靠近口沿或底足时，向内让出一枚印章的位置，避免指尖挡住半朵花。
		uv.y=clampf(uv.y,radius/data.body.h,1.0-radius/data.body.h)
		hit.r=Clay.radius(data.body,1.0-uv.y)
		if copies==8:radius=minf(radius,hit.r*TAU/17.0)
	if not live.path.is_empty():
		var prev: Vector4 = live.path[-1]
		var du := fposmod(uv.x-prev.x+0.5,1.0)-0.5
		var d: Vector2 = Vector2(du*TAU*hit.r,(uv.y-prev.y)*data.body.h)
		if d.length_squared()<4.0:return false
	live.path.append(Vector4(uv.x,uv.y,radius/(hit.r*TAU),radius/data.body.h))
	return true

func commit() -> bool:
	var written := false
	if not scratch.is_empty():
		if drag_mode=="gauge" and is_same(scratch,data.body):
			var mouth: float = Clay.BASE-Clay.COS*data.body.h
			scratch = Clay.stretch(data.body,-29.0 if origin.y<mouth else 29.0)
		elif drag_mode=="waiting":
			# 轻点也是一次有效捏泥。到达最大宽度后，下一次点击向里轻推。
			var r := Clay.radius(data.body,location)
			scratch = Clay.pinch(data.body,location,8.0 if r<145.0 else -8.0)
		written = _apply("body",scratch)
	elif not live.is_empty():
		var marks: Array = data.marks.duplicate()
		marks.append(live)
		written = _apply("marks",marks)
	cancel()
	return written

func cancel() -> void:
	scratch = {}
	live = {}
	drag_mode = ""
	left_paper = false

func interrupt() -> bool:
	# 暂停时保留实际拖出的线和拉坯动作，未松手的点按不计。
	if (not scratch.is_empty() and not is_same(scratch,data.body)) or (not live.is_empty() and live.path.size()>1):
		return commit()
	cancel()
	return false

static func sample(world: int) -> Dictionary:
	# 灵感卡只供转着看，不替孩子往泥坯上添加任何一笔。
	return Sample.new().make(world)
