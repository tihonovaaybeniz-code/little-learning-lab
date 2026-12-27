extends RefCounted
## 一张节目卡只认站位，不认玩具身份。换演员后，同一套口令可以原样重演。
const Lines=preload("res://english/parade/lines.gd")
const LIMIT:=5
const HISTORY:=12
const VERSION:=1
var district:=0
var verbs:=[]
var beats:=[]
var source:="fresh"
var _past:=[]

func open(place:int,draft:Dictionary) -> void:
	district=place
	verbs=Lines.BASE+[Lines.LOCAL[district]]
	beats=[]
	_past=[]
	source="fresh"
	if draft.is_empty():return
	# 不截断未知版本、不挑着恢复半段。此时仍可在内存排练，原记录留给主控。
	source="safe"
	if draft.size()!=3 or not _number(draft.get("version"),VERSION,VERSION):return
	if not _number(draft.get("district"),district,district):return
	var rows=draft.get("beats")
	if not rows is Array or rows.size()>LIMIT:return
	var restored:=[]
	for beat in rows:
		if not beat is Array or beat.size()!=2:return
		if not beat[0] is String or beat[0] not in verbs or not _number(beat[1],0,Lines.ALL):return
		restored.append([beat[0],int(beat[1])])
	beats=restored
	source="load"

static func _number(value:Variant,lo:int,hi:int) -> bool:
	if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return false
	return is_finite(value) and value>=lo and value<=hi and value==int(value)

func record() -> Dictionary:
	return {"version":VERSION,"district":district,"beats":beats.duplicate(true)}

func full() -> bool:
	return beats.size()>=LIMIT

func _commit(next:Array) -> bool:
	if next==beats:return false
	_past.append(beats)
	if _past.size()>HISTORY:_past.pop_front()
	beats=next
	if source!="safe":source="saved"
	return true

func add(verb:String,seat:int) -> bool:
	if full():return false
	return _commit(beats+[[verb,seat]])

func replace(index:int,verb:String,seat:int) -> bool:
	var next:=beats.duplicate()
	next[index]=[verb,seat]
	return _commit(next)

func swap(a:int,b:int) -> bool:
	var next:=beats.duplicate()
	next[a]=beats[b]
	next[b]=beats[a]
	return _commit(next)

func undo() -> bool:
	if beats.is_empty():return false
	# 进入剧场前的快照不另存。已恢复的节目仍可从尾部逐招取下。
	if _past.is_empty():beats=beats.slice(0,beats.size()-1)
	else:beats=_past.pop_back()
	if source!="safe":source="saved"
	return true
