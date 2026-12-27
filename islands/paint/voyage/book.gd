extends RefCounted
## 画板和海湾设置各自标记待保存。储存失败保留手上的画和撤销栈，退出前仍可重试。
const Sketch = preload("res://paint/voyage/sketch.gd")
const Album = preload("res://paint/voyage/album.gd")
var archive
var sketch := Sketch.new()
var slot := -1
var meta := Album.defaults()
var issue := ""
var abandoned := false
var dirty := false
var options_dirty := false
var editing := false
var timeout := -1.0
var age := 0.0

func _init(storage) -> void:
	archive=storage
	var saved: Dictionary=archive.get_data(Album.PROFILE)
	if not saved.is_empty():meta=saved

func attach(id: int, record: Dictionary, copy: bool = false) -> void:
	slot=id
	editing=true
	sketch.open(record)
	if copy:modified()

func close() -> void:
	editing=false
	slot=-1

func modified() -> void:
	if abandoned or not editing:return
	dirty=true
	timeout=0.52

func preference() -> void:
	# 保护打不开的偏好卷，本局改动只保留在内存。独立的作品卷仍能保存。
	if abandoned or archive.locked.has(Album.PROFILE):return
	options_dirty=true
	timeout=0.4

func award(index: int) -> bool:
	var place: int=meta.place
	var current: int=meta.pearls[place]
	if current&(1<<index):return false
	meta.pearls[place]=current|(1<<index)
	preference()
	return true

func try_keep(send: bool = false, verify: bool = true) -> bool:
	if abandoned:return true
	timeout=-1.0
	age=0.0
	issue=""
	# 先存画笔偏好和珍珠，失败时不会提前把尚未确认入海的画改成成品。
	if options_dirty:
		if not archive.settings(meta):
			issue=archive.issue
			return false
		options_dirty=false
	if editing:
		if slot<0 and not sketch.changed():dirty=false
		if dirty or send:
			var saved: int=archive.keep(slot,sketch.data,send)
			if saved<0:
				issue=archive.issue
				return false
			slot=saved
			dirty=false
		elif verify and slot>=0:
			if not archive.matches(slot,sketch.data):
				issue="protected"
				return false
	return true

func tick(dt: float) -> bool:
	if abandoned or timeout<0.0:return true
	age+=dt
	timeout-=dt
	if timeout>0.0 and age<3.0:return true
	return try_keep(false,false)

func discard() -> void:
	abandoned=true
	dirty=false
	options_dirty=false
	timeout=-1.0
