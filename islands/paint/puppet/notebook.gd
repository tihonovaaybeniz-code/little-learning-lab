extends RefCounted
## 排练中的故事独立持有，即使暂时回到画纸也不销毁未保存的编排。
const Story = preload("res://paint/puppet/story.gd")
const Shelf = preload("res://paint/puppet/shelf.gd")
var story := Story.new()
var shelf
var dirty := false
var recovered := false
var archived := ""
var archive_frame := {}
var countdown := -1.0
var abandoned := false

func _init(storage = null) -> void:
	shelf = Shelf.new() if storage==null else storage
	var old: Dictionary = shelf.draft()
	recovered = shelf.recovered and not old.is_empty()
	if old.is_empty():return
	story.reset(old.show,old.at,old.who)
	if not old.archive.is_empty() and _contains(old.archive,story.data):
		archived = old.archive
		archive_frame = story.data

func _contains(name: String, expected: Dictionary) -> bool:
	return not name.is_empty() and shelf.read_work(name).get("show",{})==expected

func unchanged() -> bool:
	return not archived.is_empty() and archive_frame==story.data and _contains(archived,story.data)

func modified() -> void:
	if abandoned:return
	dirty = true
	countdown = 0.54

func step(delta: float) -> bool:
	if countdown<0.0 or abandoned:return true
	countdown = maxf(0.0,countdown-delta)
	return true if countdown>0.0 else persist()

func persist(verify: bool = false) -> bool:
	if abandoned:return true
	countdown = -1.0
	if not dirty and (not verify or story.blank() or shelf.latest_equals(story.data)):return true
	# 未真正换纸时切换预览角色不影响存档内容；收藏引用只在整份内容相同时使用。
	var ref := archived if story.data==archive_frame else ""
	var ok: bool = shelf.keep(story.data,story.index,story.player,ref)
	if verify:ok = shelf.latest_equals(story.data)
	dirty = not ok
	return ok

func collect() -> bool:
	if abandoned or story.blank():return false
	if unchanged():
		if dirty:persist()
		return true
	var name: String = shelf.collect(story.data,story.index,story.player)
	if name.is_empty() or not _contains(name,story.data):return false
	archived = name
	archive_frame = story.data
	dirty = true
	persist()
	return true

func preserve() -> bool:
	if abandoned:return true
	if persist(true) or unchanged():return true
	return not story.blank() and collect()

func may_switch() -> bool:
	return story.blank() or unchanged()

func replace(name: String = "") -> bool:
	if abandoned or not may_switch():return false
	var show := Story.new_show()
	var at := 0
	var who := 0
	if not name.is_empty():
		var item: Dictionary = shelf.read_work(name)
		if item.is_empty():return false
		show = item.show
		at = item.at
		who = item.who
	# 先把下一份草稿完整落盘，再切换内存中的故事。失败时当前分镜和撤销栈原样保留。
	if not shelf.keep(show,at,who,name):return false
	story.reset(show,at,who)
	dirty = false
	countdown = -1.0
	archived = name
	archive_frame = {} if name.is_empty() else show
	return true

func discard(name: String) -> bool:
	if not shelf.discard(name):return false
	if name==archived:
		archived = ""
		archive_frame = {}
		modified()
	return true

func abandon() -> void:
	abandoned = true
	countdown = -1.0
