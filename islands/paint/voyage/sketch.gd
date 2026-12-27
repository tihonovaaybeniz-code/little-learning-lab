extends RefCounted
## 作品只保存本体、底色和每一笔的画板坐标。换工具、看示范和转身都不会变更作品。
const Friends = preload("res://paint/voyage/friends.gd")
const Pigment = preload("res://paint/pigment.gd")
const PEN := 0
const RAINBOW := 1
const PEARL := 2
const ERASER := 3
const RADII := [6.5,14.0,26.0]
const LIMIT := 320
const HISTORY := 72
const PER_LINE := 680
const SAMPLES := 14800
const LENGTH := 110000.0
const LONG_LINE := 13000.0
var data := {}
var pattern := Friends.new()
var tool := PEN
var hue := 6
var width := 1
var mirror := false
var painting_base := false
var live := {}
var past := []
var future := []
var points := 0
var length := 0.0
var cut := false
var over := false
var grown := 0.0
var drawn := 0.0
var initial := Vector2.ZERO
var revision := 0

static func fresh(id: int) -> Dictionary:
	return {"kind":id,"coat":Friends.BASE[id],"marks":[]}

static func _inside(n, limit: int) -> bool:
	return n is int and n>=0 and n<limit

static func line_length(path: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1,path.size()):total+=path[i-1].distance_to(path[i])
	return total

static func valid(record) -> bool:
	if not record is Dictionary or record.size()!=3:return false
	if not _inside(record.get("kind"),Friends.BASE.size()) or not _inside(record.get("coat"),Pigment.PALETTE.size()):return false
	if not record.get("marks") is Array or record.marks.size()>LIMIT:return false
	var count := 0
	var dist := 0.0
	var bounds := Rect2(-Friends.HALF,Friends.SIZE)
	for mark in record.marks:
		if not mark is Dictionary or mark.size()!=5:return false
		if not _inside(mark.get("tool"),4) or not _inside(mark.get("hue"),Pigment.PALETTE.size()):return false
		if not mark.get("radius") is float or not is_finite(mark.radius) or mark.radius<6 or mark.radius>46:return false
		if not mark.get("both") is bool or not mark.get("path") is PackedVector2Array:return false
		var path: PackedVector2Array=mark.path
		if path.is_empty() or path.size()>PER_LINE:return false
		count+=path.size()
		if count>SAMPLES:return false
		# 同一次遍历检查边界和长度。落笔点到自身为零，不改变后续累加顺序。
		var previous := path[0]
		var long := 0.0
		for q in path:
			if not q.is_finite() or not bounds.has_point(q):return false
			long+=previous.distance_to(q)
			previous=q
		if long>LONG_LINE+0.001:return false
		dist+=long
		if dist>LENGTH+0.001:return false
	return true

func open(record: Dictionary) -> void:
	cancel()
	data=record
	pattern=Friends.new()
	pattern.make(int(data.kind),false)
	past=[]
	future=[]
	_count()
	tool=PEN
	hue=Friends.FIRST_INK[data.kind]
	if hue==data.coat:hue=11 if hue!=11 else 6
	width=1
	mirror=false
	painting_base=false
	revision+=1

func _count() -> void:
	points=0
	length=0.0
	for mark in data.marks:
		points+=mark.path.size()
		length+=line_length(mark.path)

func changed() -> bool:
	return not data.marks.is_empty() or data.coat!=Friends.BASE[data.kind]

func full() -> bool:
	return data.marks.size()>=LIMIT or points>=SAMPLES or length>=LENGTH

func _apply(key: String, value) -> void:
	past.append(data)
	if past.size()>HISTORY:past.pop_front()
	future.clear()
	data=data.duplicate()
	data[key]=value
	revision+=1

func tint(index: int) -> bool:
	if painting_base:
		painting_base=false
		if index==data.coat:return false
		_apply("coat",index)
		return true
	if tool==ERASER:tool=PEN
	hue=index
	return false

func step(redo: bool = false) -> bool:
	cancel()
	painting_base=false
	var source := future if redo else past
	var target := past if redo else future
	if source.is_empty():return false
	target.append(data)
	data=source.pop_back()
	_count()
	revision+=1
	return true

func start(p: Vector2) -> bool:
	cancel()
	if full() or painting_base or (tool==ERASER and data.marks.is_empty()):return false
	var tip := pattern.pick(p,23.0,true)
	if not tip.is_finite():return false
	initial=p
	var radius: float=RADII[width]
	if tool==ERASER:radius=maxf(17.0,radius*1.28)
	live={"tool":tool,"hue":hue,"radius":radius,"both":mirror,"path":PackedVector2Array([tip])}
	return true

func grow(dt: float) -> void:
	if live.is_empty() or live.path.size()>1 or cut or tool==ERASER:return
	grown+=dt
	var scale := smoothstep(0.20,1.14,grown)
	live.radius=RADII[width]*(1.0+0.68*scale)

func stroke(p: Vector2) -> void:
	if live.is_empty() or cut or not p.is_finite():return
	# 轻按时允许手指小幅抖动。第一次出界剪掉笔尾，绕回时不会多出一条横线。
	if live.path.size()==1 and initial.distance_squared_to(p)<36.0:return
	var tip := pattern.pick(p,28.0)
	if not tip.is_finite():
		cut=true
		return
	var amount: float=tip.distance_to(live.path[-1])
	if amount<2.45:return
	if live.path.size()>=PER_LINE or points+live.path.size()>=SAMPLES or drawn+amount>LONG_LINE or length+drawn+amount>LENGTH:
		over=true
		cut=true
		return
	live.path.append(tip)
	drawn+=amount

func commit() -> bool:
	if live.is_empty():return false
	var marks: Array=data.marks.duplicate()
	marks.append(live)
	points+=live.path.size()
	length+=drawn
	_apply("marks",marks)
	cancel()
	return true

func cancel() -> void:
	live={}
	grown=0.0
	drawn=0.0
	cut=false
	over=false

func interrupt() -> bool:
	# 后台和系统返回保留拖出的笔迹。尚未松手的一次点按不算作确认。
	if not live.is_empty() and live.path.size()>1:return commit()
	cancel()
	return false
