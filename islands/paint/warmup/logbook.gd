extends RefCounted
## 三张随心画和三份自创试飞独立保存，新画不会抹去先前摆好的风门。
const Route := preload("res://paint/warmup/route.gd")
const Page := preload("res://paint/warmup/page.gd")
const Mark := preload("res://paint/warmup/mark.gd")
const EDITION := 1

var active := 0
var brush := 0
var sheets: Array[Page] = []
var designs := ["","",""]

func _init() -> void:
	for i in Route.COUNT:
		var page:=Page.new()
		page.prepare(i)
		sheets.append(page)

func current() -> Page:
	return sheets[active]

func proposal() -> Dictionary:
	if not current().free_draw:return {}
	var mark:=current().longest()
	if mark==null:return {}
	var route:=Route.new()
	if not route.design(mark.points):return {}
	return {"route":route,"code":mark.encode(),"slot":active-Route.BASIC}

func accept(candidate:Dictionary) -> void:
	var slot:int=candidate.slot
	active=Route.TRIAL+slot
	if designs[slot]==candidate.code:return
	sheets[active].clear()
	sheets[active].route=candidate.route
	designs[slot]=candidate.code

func snapshot() -> Dictionary:
	var pages:=[]
	var redo:=[]
	var pending:=false
	for page in sheets:
		pages.append(page.encoded)
		redo.append(page.pending())
		if not page.undone.is_empty():pending=true
	var data:={"edition":EDITION,"active":active,"brush":brush,"pages":pages,"designs":designs.duplicate()}
	# 可选键显式使用字符串，避免点赋值产生书架不接收的 StringName 键。
	if pending:data["redo"]=redo
	return data

static func _integer(value,lo:int,hi:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value>=lo and value<=hi and floorf(value)==value

func restore(data:Dictionary) -> bool:
	for key in data:
		if typeof(key)!=TYPE_STRING:return false
	var has_redo:=data.has("redo")
	if data.size()!=(6 if has_redo else 5) or not _integer(data.get("edition"),EDITION,EDITION):return false
	if has_redo and (not data.redo is Array or data.redo.size()!=Route.COUNT or data.redo.count("")==Route.COUNT):return false
	if not _integer(data.get("active"),0,Route.COUNT-1) or not _integer(data.get("brush"),0,3):return false
	if not data.get("pages") is Array or data.pages.size()!=Route.COUNT:return false
	if not data.get("designs") is Array or data.designs.size()!=Route.FREE:return false
	# 先在局部副本完整读回。损坏的最后一页也不能污染前面已经验证过的画页。
	var draft: Array[Page] = []
	for i in Route.COUNT:
		if typeof(data.pages[i])!=TYPE_STRING or (has_redo and typeof(data.redo[i])!=TYPE_STRING):return false
		var redo:String=data.redo[i] if has_redo else ""
		var page:=Page.new()
		page.prepare(i)
		if i>=Route.TRIAL:
			var source=data.designs[i-Route.TRIAL]
			if typeof(source)!=TYPE_STRING or source.length()>4*Mark.MAX_POINTS:return false
			if source.is_empty():
				if data.active==i or not data.pages[i].is_empty() or not redo.is_empty():return false
			else:
				var sample:=Mark.decode(source)
				if sample.size()!=1 or not page.route.design(sample[0][1]):return false
		if not page.restore(data.pages[i],redo):return false
		draft.append(page)
	sheets=draft
	active=int(data.active)
	brush=int(data.brush)
	designs=data.designs.duplicate()
	return true
