extends RefCounted
## 存档只包含数值、布尔、数组和字典。任何一页异常时，整份原作交给父级保护。
const Work=preload("res://math/invention/work.gd")
const Plans=preload("res://math/invention/plans.gd")
const VERSION:=1
var boards:=[]
var page:=0
var free:=0
var creative:=false

func _init() -> void:
	for i in Plans.PAPERS.size():boards.append(Work.new(i))

func current() -> Work:
	return boards[Plans.COUNT+free if creative else page]

func snapshot() -> Dictionary:
	var records:=[]
	for w in boards:records.append(w.snapshot())
	return {"v":VERSION,"page":page,"free":free,"creative":creative,"boards":records}

func read(draft:Dictionary) -> bool:
	if draft.is_empty():return true
	if draft.size()!=5 or not Work.whole(draft.get("v"),VERSION,VERSION):return false
	if not Work.whole(draft.get("page"),0,Plans.COUNT-1) or not Work.whole(draft.get("free"),0,Plans.FREE-1):return false
	if not draft.get("creative") is bool or not draft.get("boards") is Array:return false
	if draft.boards.size()!=boards.size():return false
	for i in boards.size():
		if not boards[i].read(draft.boards[i]):return false
	page=int(draft.page)
	free=int(draft.free)
	creative=draft.creative
	return true
