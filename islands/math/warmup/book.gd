extends RefCounted
## 每个数字保留自己的轨迹和池塘。听数游戏只是拿另一组玩具作比较，不动孩子原来画的滑梯。
const Rails=preload("res://math/warmup/rails.gd")
const VISITS:=[3,0,2,5,1,8,4,10,6,9,7]
const FIELDS:=["version","number","pages","listening","visit","trial","undo"]
var tracks:Array[Rails]=[]
var pages:=[]
var number:=1
var listening:=false
var visit:=-1
var trial:=-1
var undo:={}

func _init() -> void:
	for n in 11:
		tracks.append(Rails.new(n))
		pages.append(_fresh(n))

func _fresh(n:int) -> Dictionary:
	return {"marks":tracks[n].blank(),"pond":1 if n==0 else 0}

func track() -> Rails:
	return tracks[number]

func page() -> Dictionary:
	return pages[number]

func ready() -> bool:
	return _complete(page().marks)

static func _complete(marks:Array) -> bool:
	for s in marks:
		if s.contains("0"):return false
	return true

func done() -> bool:
	return ready() and page().pond==number

func pond() -> int:
	return VISITS[visit] if listening else page().pond

func pick(n:int) -> void:
	if number!=n:undo={}
	number=n
	listening=false
	trial=-1

func choose_visit() -> void:
	visit=(visit+1)%VISITS.size()
	listening=true
	trial=-1

func paint(marks:Array) -> void:
	undo={}
	page().marks=marks

func reset() -> bool:
	if not undo.is_empty():
		pages[number]=undo
		undo={}
		return true
	var blank:=_fresh(number)
	if page()!=blank:
		undo=page()
		pages[number]=blank
	return false

func snapshot() -> Dictionary:
	return {"version":1,"number":number,"pages":pages,"listening":listening,
		"visit":visit,"trial":trial,"undo":undo}

static func _int_between(raw,low:int,high:int) -> bool:
	return typeof(raw) in [TYPE_INT,TYPE_FLOAT] and is_finite(raw) and raw>=low and raw<=high and raw==floorf(raw)

func _read_page(n:int,raw) -> Dictionary:
	if not raw is Dictionary or raw.size()!=2 or not raw.has_all(["marks","pond"]):return {}
	if not _int_between(raw.pond,0,maxi(1,n)):return {}
	if not raw.marks is Array or raw.marks.size()!=tracks[n].strokes.size():return {}
	for i in raw.marks.size():
		var s=raw.marks[i]
		var stroke:=tracks[n].strokes[i]
		if not s is String or not stroke.valid_marks(s):return {}
	if not _complete(raw.marks) and raw.pond!=(1 if n==0 else 0):return {}
	return {"marks":raw.marks.duplicate(),"pond":int(raw.pond)}

func read(data:Dictionary) -> bool:
	if data.is_empty():return true
	if data.size()!=FIELDS.size() or not data.has_all(FIELDS):return false
	if not _int_between(data.version,1,1) or not _int_between(data.number,0,10):return false
	if not data.pages is Array or data.pages.size()!=11 or not data.undo is Dictionary:return false
	if typeof(data.listening)!=TYPE_BOOL or not _int_between(data.visit,-1,10) or not _int_between(data.trial,-1,10):return false
	if (data.listening and data.visit<0) or (not data.listening and data.trial!=-1):return false
	var valid:=[]
	for n in 11:
		var value:=_read_page(n,data.pages[n])
		if value.is_empty():return false
		valid.append(value)
	var current:=int(data.number)
	var save:={}
	if not data.undo.is_empty():
		save=_read_page(current,data.undo)
		if save.is_empty() or valid[current]!=_fresh(current) or save==valid[current]:return false
	# 全部验证完才替换，损坏的某一页不能连带改变试玩的起点。
	number=current
	pages=valid
	undo=save
	listening=data.listening
	visit=int(data.visit)
	trial=int(data.trial)
	return true
