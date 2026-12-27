extends RefCounted
## 正在制作的一件始终留在内存。存储失败时允许继续捏、重试或由主控明确询问放弃。
const Vessel = preload("res://paint/outing/vessel.gd")
var clay := Vessel.new()
var archive
var archived := ""
var frame := {}
var cooked := false
var recovered := false
var resumed := false
var abandoned := false
var dirty := false
var timeout := -1.0
var age := 0.0
var issue := ""

func _init(storage) -> void:
	archive=storage
	var saved: Dictionary = archive.draft()
	recovered=archive.recovered
	if saved.is_empty():
		clay.start(archive.world)
		return
	clay.start(archive.world,saved.record,saved.turn)
	resumed=clay.changed()
	# 文件名只是索引。旧展品被删或损坏以后，完整的草稿仍是单独的一份作品。
	var item: Dictionary = archive.read_work(saved.work)
	if not item.is_empty() and item.record==clay.data and item.fired==saved.fired:
		_remember(saved.work,item)

func _remember(name: String, item: Dictionary) -> void:
	archived=name
	frame=clay.data if not name.is_empty() else {}
	cooked=item.get("fired",false)

func matches() -> bool:
	return not archived.is_empty() and frame==clay.data

func _same() -> Dictionary:
	if not matches():return {}
	var item: Dictionary = archive.read_work(archived)
	if item.is_empty() or item.record!=clay.data or item.fired!=cooked:return {}
	return item

func may_switch() -> bool:
	return not clay.changed() or not _same().is_empty()

func modified() -> void:
	if abandoned:return
	dirty=true
	timeout=0.55

func tick(dt: float) -> bool:
	if abandoned or timeout<0.0:return true
	age+=dt
	timeout-=dt
	if timeout>0.0 and age<3.0:return true
	return persist()

func persist(verify: bool = false) -> bool:
	if abandoned:return true
	timeout=-1.0
	age=0.0
	if not dirty and (not verify or not clay.changed() or archive.latest_equals(clay.data)):return true
	var linked := matches()
	var result: bool = archive.keep(clay.data,clay.turn,archived if linked else "",linked and cooked)
	if verify and not result:result=archive.latest_equals(clay.data)
	dirty=not result
	issue="" if result else "write"
	return result

func collect(fired: bool) -> bool:
	if abandoned or not clay.changed():return false
	var old := _same()
	if not old.is_empty() and (not fired or (old.fired and old.world==archive.world)):
		if dirty:persist()
		issue=""
		return true
	var name: String = archive.collect(clay.data,clay.turn,fired)
	if name.is_empty():
		issue=archive.issue
		return false
	var stored: Dictionary = archive.read_work(name)
	if stored.is_empty() or stored.record!=clay.data or stored.world!=archive.world or stored.fired!=fired:
		issue="write"
		return false
	_remember(name,stored)
	modified()
	persist()
	# 展品已完整回读，第二份草稿写入失败不应诱导反复上架同一件。
	issue=""
	return true

func preserve() -> bool:
	if abandoned or persist(true):return true
	if not _same().is_empty():return true
	return clay.changed() and collect(false)

func replace(name: String = "") -> bool:
	if abandoned or not may_switch():return false
	var item: Dictionary = {}
	var next := Vessel.fresh()
	var turn := 0.0
	if not name.is_empty():
		item=archive.read_work(name)
		if item.is_empty():
			issue="bad"
			return false
		next=item.record
		turn=item.turn
	if not archive.keep(next,turn,name,item.get("fired",false)):
		issue="write"
		return false
	# 新草稿完整落盘之后才替换内存，写入失败时保留当前作品及撤销历史。
	clay.start(archive.world,next,turn)
	_remember(name,item)
	recovered=false
	resumed=false
	dirty=false
	timeout=-1.0
	age=0.0
	issue=""
	return true

func discard(name: String) -> bool:
	if abandoned or not archive.discard(name):return false
	if name==archived:
		_remember("",{})
		modified()
	return true

func abandon() -> void:
	abandoned=true
	timeout=-1.0
