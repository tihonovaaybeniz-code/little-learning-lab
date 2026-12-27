extends RefCounted
## 故事架与画册完全分离。两份草稿轮换，新文件校验完整后才提交。
const Story = preload("res://paint/puppet/story.gd")
const DEFAULT := "user://rainbow_puppets"
const SIGN := 0x43555453
const FORMAT := 2
const MAX_BYTES := 16*1024*1024
const MAX_WORKS := 48
const MAX_SUM := 96*1024*1024
const EXT := ".show"
var folder := ""
var generation := -1
var slot := -1
var recovered := false
var last_issue := ""

func _init(path: String = DEFAULT) -> void:
	folder = path
	_prepare()

func _prepare() -> bool:
	if DirAccess.dir_exists_absolute(folder+"/plays"):return true
	return DirAccess.make_dir_recursive_absolute(folder+"/plays")==OK

static func _valid_name(name: String) -> bool:
	if name!=name.get_file() or not name.ends_with(EXT):return false
	var parts := name.get_basename().split("-")
	if parts.size()!=2 or parts[0].length()!=9:return false
	for chunk in parts:
		if not chunk.is_valid_int() or chunk.begins_with("+"):return false
	return true

func list() -> PackedStringArray:
	var names := PackedStringArray()
	var dir := DirAccess.open(folder+"/plays")
	if dir==null:return names
	for name in dir.get_files():
		if _valid_name(name):names.append(name)
	names.sort()
	names.reverse()
	return names

func read_work(name: String) -> Dictionary:
	if not _valid_name(name):return {}
	var item := _read(folder+"/plays/"+name)
	if item.is_empty() or item.show.cast[0].is_empty():return {}
	return item

func _slot(i: int) -> String:
	return folder+"/draft"+str(i)+EXT

func draft() -> Dictionary:
	var best := {}
	generation = 0
	slot = -1
	recovered = false
	for i in 2:
		var path := _slot(i)
		if not FileAccess.file_exists(path):continue
		var item := _read(path)
		if item.is_empty():
			recovered = true
		elif item.order>generation:
			best = item
			slot = i
			generation = item.order
	return best

func keep(show: Dictionary, at: int, who: int, archived: String = "") -> bool:
	if generation<0:draft()
	var next := 0 if slot!=0 else 1
	var item := {"order":generation+1,"show":show,"at":at,"who":who,"archive":archived}
	if not _write(_slot(next),item):return false
	generation += 1
	slot = next
	recovered = false
	return true

func latest_equals(show: Dictionary) -> bool:
	if generation<0:draft()
	if slot<0:return false
	var current := _read(_slot(slot))
	return current.get("show",{})==show

func _size() -> int:
	var used := 0
	for name in list():
		var f := FileAccess.open(folder+"/plays/"+name,FileAccess.READ)
		if f==null:continue
		used += f.get_length()
		f.close()
	return used

func collect(show: Dictionary, at: int, who: int) -> String:
	last_issue = "write"
	if not show.get("cast") is Array or show.cast.size()!=2 or not show.cast[0] is Dictionary or show.cast[0].is_empty():return ""
	var names := list()
	if names.size()>=MAX_WORKS:
		last_issue = "full"
		return ""
	var seq := 1 if names.is_empty() else 1+int(names[0].get_slice("-",0))
	var name := "%09d-%d.show"%[seq,Time.get_ticks_usec()]
	var path := folder+"/plays/"+name
	if FileAccess.file_exists(path):return ""
	var item := {"order":seq,"show":show,"at":at,"who":who,"archive":""}
	if not _write(path,item,true):return ""
	return name

func discard(name: String) -> bool:
	# 只允许移除已经在独立故事页上长按确认的具体文件，不清空文件夹。
	if not _valid_name(name):return false
	return DirAccess.remove_absolute(folder+"/plays/"+name)==OK

func _valid_item(item) -> bool:
	if not item is Dictionary or item.size()!=5:return false
	if not item.get("order") is int or item.order<=0:return false
	if not item.get("at") is int or not item.get("who") is int or item.who<0 or item.who>1:return false
	if not item.get("archive") is String or not (item.archive.is_empty() or _valid_name(item.archive)):return false
	if not Story.valid(item.get("show")):return false
	return item.at>=0 and item.at<item.show.clips.size()

static func _token(art: Dictionary, drawings: Array):
	if not art.has("ink"):return art
	var i := drawings.find(art)
	if i>=0:return i
	drawings.append(art)
	return drawings.size()-1

static func _pack(item: Dictionary) -> Dictionary:
	# 同一张纸同时作两只纸偶和六段布景时，故事文件只保留一份独立笔迹。
	var packed := item.duplicate()
	var drawings := []
	var cast := []
	var clips := []
	for person in item.show.cast:cast.append(_token(person,drawings))
	for segment in item.show.clips:
		var c: Dictionary = segment.duplicate()
		c.place = _token(segment.place,drawings)
		clips.append(c)
	packed.show = {"cast":cast,"clips":clips}
	packed.drawings = drawings
	return packed

static func _unpack(item: Dictionary) -> Dictionary:
	if not item.get("drawings") is Array or item.drawings.size()>Story.LIMIT+2:return {}
	var pictures: Array = item.drawings
	if not item.get("show") is Dictionary:return {}
	var show: Dictionary = item.show
	if not show.get("cast") is Array or show.cast.size()!=2:return {}
	if not show.get("clips") is Array or show.clips.size()>Story.LIMIT:return {}
	for i in 2:
		var code = show.cast[i]
		if code is int:
			if code<0 or code>=pictures.size():return {}
			show.cast[i] = pictures[code]
	for clip in show.clips:
		if not clip is Dictionary or not clip.has("place"):return {}
		if clip.place is int:
			if clip.place<0 or clip.place>=pictures.size():return {}
			clip.place = pictures[clip.place]
	item.erase("drawings")
	return item

func _write(path: String, item: Dictionary, final: bool = false) -> bool:
	last_issue = "write"
	if not _prepare() or not _valid_item(item):return false
	var body := var_to_bytes(_pack(item))
	if body.is_empty() or body.size()>MAX_BYTES:return false
	if final and _size()+body.size()+16>MAX_SUM:
		last_issue = "full"
		return false
	var temp := path+".part"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return false
	f.store_32(SIGN)
	f.store_32(FORMAT)
	f.store_32(body.size())
	f.store_32(hash(body))
	f.store_buffer(body)
	f.flush()
	var ok := f.get_error()==OK and f.get_length()==body.size()+16
	f.close()
	if not ok or _read(temp)!=item or (final and FileAccess.file_exists(path)) or DirAccess.rename_absolute(temp,path)!=OK:
		DirAccess.remove_absolute(temp)
		return false
	if _body(path).get("raw")!=body:return false
	last_issue = ""
	return true

func _body(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<16 or f.get_length()>MAX_BYTES+16:return {}
	if f.get_32()!=SIGN:return {}
	var format := f.get_32()
	if format!=1 and format!=FORMAT:return {}
	var count := f.get_32()
	var checksum := f.get_32()
	if count!=f.get_length()-16:return {}
	var bytes := f.get_buffer(count)
	f.close()
	if hash(bytes)!=checksum:return {}
	return {"format":format,"raw":bytes}

func _read(path: String) -> Dictionary:
	var record := _body(path)
	if record.is_empty():return {}
	var item = bytes_to_var(record.raw)
	if not item is Dictionary:return {}
	if record.format==FORMAT:item = _unpack(item)
	return item if _valid_item(item) else {}
