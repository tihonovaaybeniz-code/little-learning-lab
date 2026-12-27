extends RefCounted
## 一幅画只用一张透明笔迹层。沿画板坐标采样，转身和摆尾只改顶点，不重绘花纹。
const Sketch = preload("res://paint/voyage/sketch.gd")
const Friends = preload("res://paint/voyage/friends.gd")
const Colors = preload("res://paint/pigment.gd")
const BIG := Vector2i(768,448)
const LITTLE := Vector2i(288,168)
var size := BIG
var density := 1.0
var image: Image
var kind := 0
var _previous := []
var _snapshot
var _seen := []
var _done := 0
var _live := {}
var _count := 0
var _radius := 0.0
var _distance := 0.0
var _pearl := 0.0

func start(id: int, small: bool) -> void:
	kind=id
	size=LITTLE if small else BIG
	density=float(size.x)/BIG.x
	_create()
	clear()

func _create() -> void:
	image=Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)

func _empty() -> void:
	image.fill(Color.TRANSPARENT)

func _save():
	return image.duplicate()

func _load() -> void:
	image=_snapshot

func _row(x: int, y: int, count: int, tint: Color) -> void:
	image.fill_rect(Rect2i(x,y,count,1),tint)

func clear() -> void:
	_seen=[]
	_done=0
	_live={}
	_count=0
	_previous=[]
	_snapshot=null
	_empty()

func _rewind(marks: Array) -> void:
	if _snapshot==null or not is_same(marks,_previous):
		clear()
		return
	_load()
	_snapshot=null
	_previous=[]
	_seen=marks
	_done=marks.size()
	_live={}
	_count=0

func _dab(p: Vector2, radius: float, tint: Color) -> void:
	var c := (p+Friends.HALF)*density
	var r := maxf(0.8,radius*density)
	var bottom := mini(size.y,roundi(c.y+r))
	for row in range(maxi(0,roundi(c.y-r)),bottom):
		var dy := row+0.5-c.y
		var dx := sqrt(maxf(0.0,r*r-dy*dy))
		var start_x := maxi(0,roundi(c.x-dx))
		var end_x := mini(size.x,roundi(c.x+dx))
		if end_x>start_x:_row(start_x,row,end_x-start_x,tint)

func _hue(m: Dictionary, dist: float) -> Color:
	if m.tool==Sketch.ERASER:return Color.TRANSPARENT
	if m.tool!=Sketch.RAINBOW:return Colors.PALETTE[m.hue]
	var k := dist/43.0
	var i := (floori(k)+maxi(0,Colors.SWATCH.find(Colors.PALETTE[m.hue])))%Colors.SWATCH.size()
	return Colors.SWATCH[i].lerp(Colors.SWATCH[(i+1)%Colors.SWATCH.size()],k-floorf(k))

func _drop(m: Dictionary, p: Vector2, dist: float) -> void:
	var tint := _hue(m,dist)
	var r: float=m.radius
	_dab(p,r,tint)
	if m.tool==Sketch.PEARL:
		_dab(p-Vector2(0.13,0.17)*r,r*0.74,tint.lightened(0.22))
		_dab(p-Vector2(0.39,0.42)*r,r*0.24,tint.lightened(0.84))
	if m.both:
		var other := Friends.reflect(kind,p)
		if other.distance_squared_to(p)<0.01:return
		_dab(other,r,tint)
		if m.tool==Sketch.PEARL:
			_dab(other-Vector2(0.13,0.17)*r,r*0.74,tint.lightened(0.22))
			_dab(other-Vector2(0.39,0.42)*r,r*0.24,tint.lightened(0.84))

func _sample(mark: Dictionary, i: int) -> void:
	var p: Vector2=mark.path[i]
	var gap: float=mark.radius*2.42
	if i==0:
		_distance=0.0
		_pearl=gap
		_radius=mark.radius
		_drop(mark,p,0.0)
		return
	var a: Vector2=mark.path[i-1]
	var length := p.distance_to(a)
	if length<=0.001:return
	if mark.tool==Sketch.PEARL:
		while _pearl<=_distance+length:
			_drop(mark,a.lerp(p,(_pearl-_distance)/length),_pearl)
			_pearl+=gap
	else:
		var spacing := maxf(2.4,minf(mark.radius*0.44,6.0))
		var steps := maxi(1,ceili(length/spacing))
		for k in range(1,steps+1):
			var u := float(k)/steps
			_drop(mark,a.lerp(p,u),_distance+u*length)
	_distance+=length

func settled(marks: Array, pending: Dictionary = {}) -> bool:
	if not is_same(marks,_seen) or _done<marks.size():return false
	if pending.is_empty():return _live.is_empty()
	return is_same(_live,pending) and _count==pending.path.size() and is_equal_approx(pending.radius,_radius)

func sync(marks: Array, pending: Dictionary = {}, budget_us: int = 0) -> bool:
	# 手势和落笔提交传入同一个对象。连续拖动只补新增采样，不反复上传已经完成的所有笔迹。
	if settled(marks,pending):return false
	var until := Time.get_ticks_usec()+budget_us
	var dirty := false
	var reset := _done>marks.size()
	if not reset and not is_same(_seen,marks):
		for i in _done:
			if not is_same(_seen[i],marks[i]):reset=true;break
	if not reset and not _live.is_empty():
		var ref: Dictionary=marks[_done] if _done<marks.size() else pending
		reset=not is_same(_live,ref)
	if reset:
		_rewind(marks)
		dirty=true
	if size==BIG and _live.is_empty() and _done==_seen.size() and _done>2:
		if marks.size()==_done+1 or (_done==marks.size() and not pending.is_empty()):
			_previous=_seen
			_snapshot=_save()
	_seen=marks
	while _done<marks.size() or not pending.is_empty():
		var mark: Dictionary=marks[_done] if _done<marks.size() else pending
		# 长按变大的笔尖只覆盖第一颗点；连续拖出后，余下笔画沿用这个半径。
		if _count==1 and mark.radius>_radius+0.0001:_count=0
		_live=mark
		while _count<mark.path.size():
			_sample(mark,_count)
			dirty=true
			_count+=1
			if budget_us>0 and Time.get_ticks_usec()>=until:return dirty
		if _done==marks.size():break
		_done+=1
		_live={}
		_count=0
	return dirty
