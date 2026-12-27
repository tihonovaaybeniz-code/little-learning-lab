extends RefCounted
## 在展开的釉面上落笔。存档只记弧面上的笔迹，贴图可随时从头再造，换底釉不烫掉花纹。
const Pot = preload("res://paint/outing/vessel.gd")
const Pattern = preload("res://paint/outing/patterns.gd")
const Colors = preload("res://paint/pigment.gd")
const FULL := Vector2i(1152,512)
const SMALL := Vector2i(352,160)
var size := FULL
var image: Image
var _committed := []
var _ready := 0
var _draft := {}
var _count := 0
var _copies := 1
var _distance := 0.0
var _designs := {}
var _before := []
var _buffer

func start(small: bool = false) -> void:
	size = SMALL if small else FULL
	image = Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
	clear()

func clear() -> void:
	_committed = []
	_ready = 0
	_draft = {}
	_count = 0
	_buffer = null
	_before = []
	_reset()

func _snapshot():
	if size==SMALL or image==null:return null
	return image.duplicate()

func _restore() -> void:
	image=_buffer

func _rewind(marks: Array) -> void:
	# 大作品只在内存留一笔之前的釉面。撤销和中断可立即还原，其余历史从笔迹分批重建。
	if _buffer==null or not is_same(marks,_before):
		clear()
		return
	_restore()
	_buffer=null
	_committed=marks
	_ready=marks.size()
	_before=[]
	_draft={}
	_count=0

func _reset() -> void:
	image.fill(Color.TRANSPARENT)

func _row(x: int, y: int, length: int, color: Color) -> void:
	image.fill_rect(Rect2i(x,y,length,1),color)

func _span(y: int, left: float, right: float, color: Color) -> void:
	if y<0 or y>=size.y:return
	var first := roundi(left)
	var count := clampi(roundi(right)-first,1,size.x)
	# 一圈重复时只计算一次花瓣的轮廓，再把相同的釉料落到每个角度。
	for k in _copies:
		var x := posmod(first+k*(size.x/_copies),size.x)
		var length := mini(count,size.x-x)
		_row(x,y,length,color)
		if length<count:_row(0,y,count-length,color)

func _dab(p: Vector2, r: Vector2, color: Color) -> void:
	var rx := maxf(0.65,r.x)
	var ry := maxf(0.65,r.y)
	var low := maxi(0,roundi(p.y-ry))
	var high := mini(size.y,roundi(p.y+ry))
	for y in range(low,high):
		var factor := (y+0.5-p.y)/ry
		var dx := rx*sqrt(maxf(0.0,1.0-factor*factor))
		_span(y,p.x-dx,p.x+dx,color)

func _wash(path: PackedVector2Array, color: Color) -> void:
	# 半开区间处理拐角，同一个顶点只和一条边相交。
	var low := size.y
	var high := 0
	for point in path:
		low = mini(low,roundi(point.y))
		high = maxi(high,roundi(point.y))
	for y in range(maxi(0,low),mini(size.y,high)):
		var xs := PackedFloat32Array()
		var prev := path[-1]
		var line := y+0.5
		for q in path:
			if (prev.y>line)!=(q.y>line):
				xs.append(lerpf(prev.x,q.x,(line-prev.y)/(q.y-prev.y)))
			prev = q
		xs.sort()
		for i in range(1,xs.size(),2):_span(y,xs[i-1],xs[i],color)

func _thread(path: PackedVector2Array, radius: Vector2, tint: Color) -> void:
	var prev := path[0]
	_dab(prev,radius,tint)
	for i in range(1,path.size()):
		var here := path[i]
		var steps := maxi(1,ceili(((here-prev)/radius).length()))
		for k in range(1,steps+1):
			_dab(prev.lerp(here,float(k)/steps),radius,tint)
		prev = here

func _stamp(m: Dictionary, center: Vector2, scale: Vector2) -> void:
	var key := Vector2i(m.motif,m.color.to_rgba32())
	if not _designs.has(key):
		if _designs.size()>=40:_designs.clear()
		_designs[key] = Pattern.new().make(m.motif,m.color).art
	_copies = m.copies
	scale /= 32.0
	for op in _designs[key]:
		if op.kind=="bead":
			_dab(center+op.p*scale,scale*op.radius,op.color)
			continue
		var path: PackedVector2Array = op.path.duplicate()
		for i in path.size():path[i]=center+path[i]*scale
		if op.kind=="shape":
			_wash(path,op.tones[0].lerp(op.tones[op.tones.size()/2],0.5))
		if op.width>0:_thread(path,scale*(0.5*op.width),op.color)
	_copies = 1

func _rainbow(length: float) -> Color:
	var n := length/47.0
	var i := floori(n)
	return Colors.SWATCH[i%8].lerp(Colors.SWATCH[(i+1)%8],n-i)

func _plot(m: Dictionary, first: int, end: int) -> void:
	var path: PackedVector4Array = m.path
	if first>=path.size():return
	var wh := Vector2(size)
	var kind: int = m.kind
	var tint: Color = Color.TRANSPARENT if kind==Pot.ERASER else m.color
	if first==0:
		_distance=0.0
		var q := path[0]
		var center := Vector2(q.x,q.y)*wh
		var radius := Vector2(q.z,q.w)*wh
		if kind==Pot.BAND:
			for y in range(roundi(center.y-radius.y),roundi(center.y+radius.y)):
				_span(y,0,size.x,tint)
			return
		if kind==Pot.STAMP:
			_stamp(m,center,radius)
			return
		_dab(center,radius,_rainbow(0.0) if kind==Pot.RAINBOW else tint)
	for j in range(maxi(1,first),end):
		var prev := path[j-1]
		var next := path[j]
		# 0 与 1 是同一条接缝，跨过它只画两点间的短弧。
		next.x = prev.x+fposmod(next.x-prev.x+0.5,1.0)-0.5
		var delta := Vector2(next.x-prev.x,next.y-prev.y)
		var length := (delta*Vector2(FULL)).length()
		var unit := Vector2(minf(prev.z,next.z),minf(prev.w,next.w))
		var count := clampi(ceili((delta/unit).length()*1.33),1,128)
		for k in range(1,count+1):
			var t := float(k)/count
			var q := prev.lerp(next,t)
			if kind==Pot.RAINBOW:tint=_rainbow(_distance+t*length)
			_dab(Vector2(q.x,q.y)*wh,Vector2(q.z,q.w)*wh,tint)
		_distance += length

func settled(marks: Array, pending: Dictionary = {}) -> bool:
	if not is_same(marks,_committed) or _ready<marks.size():return false
	if pending.is_empty():return _draft.is_empty()
	return is_same(pending,_draft) and _count==pending.path.size()

func sync(marks: Array, pending: Dictionary = {}, budget_us: int = 0) -> bool:
	# 录入和提交共用同一个笔迹对象。只在取消、撤销或切换作品时重放。
	# 笔迹多的作品按时间预算分段恢复。交互、存档始终使用完整数据，不取临时贴图。
	if settled(marks,pending):return false
	var end_us := Time.get_ticks_usec()+budget_us
	var dirty := false
	var reset := marks.size()<_ready
	if not reset and not is_same(_committed,marks):
		for i in _ready:
			if not is_same(_committed[i],marks[i]):
				reset = true
				break
	if not reset and not _draft.is_empty():
		var at: Dictionary = marks[_ready] if marks.size()>_ready else pending
		reset = not is_same(at,_draft)
	if reset:
		_rewind(marks)
		dirty = true
	if _draft.is_empty() and _ready>=5 and _ready==_committed.size() and not is_same(_committed,_before):
		if marks.size()==_ready+1 or (marks.size()==_ready and not pending.is_empty()):
			_before=_committed
			_buffer=_snapshot()
	_committed = marks
	while _ready<marks.size() or not pending.is_empty():
		var stroke: Dictionary = marks[_ready] if _ready<marks.size() else pending
		if _count<stroke.path.size():
			var limit: int = mini(_count+18,stroke.path.size()) if budget_us>0 else stroke.path.size()
			_plot(stroke,_count,limit)
			_draft=stroke
			_count=limit
			dirty=true
		if _count>=stroke.path.size():
			if _ready==marks.size():break
			_ready+=1
			_count=0
			_draft={}
		if budget_us>0 and Time.get_ticks_usec()>=end_us:break
	return dirty
