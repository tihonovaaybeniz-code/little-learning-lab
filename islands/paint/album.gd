extends RefCounted
## 画册保存可继续编辑的笔迹；草稿按课程分开。每次正式收画都新建文件，不改原件。
const Session = preload("res://paint/session.gd")
const Folios = preload("res://paint/folios.gd")
const SIGN := 0x4d4b5041
const FORMAT := 1
const MAX_BYTES := 2400000
const EXT := ".ink"
const MAX_WORKS := 600
const MAX_DRAWER := 12
const DEFAULT := "user://rainbow_album"

var root := DEFAULT

func _init(folder: String = DEFAULT, create: bool = true) -> void:
	root = folder
	if not create:return
	DirAccess.make_dir_recursive_absolute(root+"/works")
	DirAccess.make_dir_recursive_absolute(root+"/drawer")
	DirAccess.make_dir_recursive_absolute(root+"/drafts")

func list(drawer: bool = false) -> PackedStringArray:
	var names := PackedStringArray()
	var dir := DirAccess.open(root + ("/drawer" if drawer else "/works"))
	if dir == null:return names
	for name in dir.get_files():
		if _valid_name(name):
			names.append(name)
	names.sort()
	names.reverse()
	return names

func _valid_name(name: String) -> bool:
	if name != name.get_file() or not name.ends_with(EXT):return false
	var tokens := name.get_basename().split("_",true,1)
	if tokens.size()!=2 or not Folios.catalog().has(tokens[1]):return false
	# 兼容早期的纯序号，新增作品另有本次落盘的微秒戳。
	var serial := tokens[0].split("-")
	if serial.size()>2:return false
	for part in serial:
		if not part.is_valid_int() or part.begins_with("+"):return false
	return true

func work(name: String, drawer: bool = false) -> Dictionary:
	if not _valid_name(name):return {}
	return _read(root+("/drawer/" if drawer else "/works/")+name)

func move_work(name: String, restore: bool = false) -> bool:
	if not _valid_name(name):return false
	if list(not restore).size()>=(MAX_WORKS if restore else MAX_DRAWER):return false
	var origin := root+("/drawer/" if restore else "/works/")+name
	var target := root+("/works/" if restore else "/drawer/")+name
	if not FileAccess.file_exists(origin) or FileAccess.file_exists(target):return false
	return DirAccess.rename_absolute(origin,target)==OK

func discard_archived(name: String) -> bool:
	if not _valid_name(name):return false
	return DirAccess.remove_absolute(root+"/drawer/"+name)==OK

# 地图只需知道草稿里是否真的有笔迹。未画过的孩子连画册目录都不必创建。
static func has_drawing(place: String, key: String) -> bool:
	var folder := DEFAULT if place=="user://paint" else place.path_join("album")
	if not FileAccess.file_exists(folder+"/drafts/"+key+EXT):return false
	var reader := new(folder,false)
	var saved := reader.draft(key)
	return not saved.is_empty() and not saved.marks.is_empty()

func draft(key: String) -> Dictionary:
	if not Folios.catalog().has(key):return {}
	var data := _read(root+"/drafts/"+key+EXT)
	if key!="free" and data.get("base","")!=key:return {}
	return data

func keep(key: String, data: Dictionary) -> bool:
	if not Folios.catalog().has(key):return false
	if key!="free" and data.get("base","")!=key:return false
	if not _valid(data):return false
	return _write(root+"/drafts/"+key+EXT,data)

func clear_draft(key: String) -> bool:
	if not Folios.catalog().has(key):return false
	var path := root+"/drafts/"+key+EXT
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:return false
	if FileAccess.file_exists(path+".tmp"):DirAccess.remove_absolute(path+".tmp")
	return true

func collect(data: Dictionary) -> String:
	if not _valid(data) or data.marks.is_empty():return ""
	var names := list()
	if names.size()>=MAX_WORKS:return ""
	var drawer := list(true)
	var next := 1
	if not names.is_empty():next = int(names[0].get_slice("_",0).get_slice("-",0))+1
	if not drawer.is_empty():next = maxi(next,int(drawer[0].get_slice("_",0).get_slice("-",0))+1)
	# 若删除了编号最大的原作，序号可以再用；其他课程的旧草稿仍可能指向原文件。
	var name := "%09d-%d_%s.ink" % [next,Time.get_ticks_usec(),data.base]
	if FileAccess.file_exists(root+"/works/"+name):return ""
	return name if _write(root+"/works/"+name,data) else ""

func _write(path: String, data: Dictionary) -> bool:
	var bytes := var_to_bytes(data)
	if bytes.is_empty() or bytes.size() > MAX_BYTES:return false
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f == null:return false
	f.store_32(SIGN)
	f.store_32(FORMAT)
	f.store_32(bytes.size())
	f.store_32(hash(bytes))
	f.store_buffer(bytes)
	f.flush()
	var ok := f.get_error()==OK and f.get_length()==bytes.size()+16
	f.close()
	if not ok:
		DirAccess.remove_absolute(temp)
		return false
	# 同目录原子改名，存储不足或中断时保留旧草稿。
	if DirAccess.rename_absolute(temp,path)==OK:return true
	DirAccess.remove_absolute(temp)
	return false

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length()<16 or f.get_length()>MAX_BYTES+16:return {}
	if f.get_32()!=SIGN or f.get_32()!=FORMAT:return {}
	var count := f.get_32()
	var checksum := f.get_32()
	if count!=f.get_length()-16:return {}
	var bytes := f.get_buffer(count)
	f.close()
	if hash(bytes)!=checksum:return {}
	var data = bytes_to_var(bytes)
	if data is Dictionary and _valid(data):return data
	return {}

func _valid(data: Dictionary) -> bool:
	if not Folios.catalog().has(data.get("base","")):return false
	if not data.get("marks") is Array or data.marks.size() > Session.MAX_MARKS:return false
	if not data.get("tool","") in Session.TOOLS:return false
	if not data.get("width") is float or not data.width>=4.0 or not data.width<=76.0:return false
	if not data.get("color") is Color or not data.get("mirror") is bool:return false
	if not data.get("own_color",false) is bool or not data.get("own_width",false) is bool:return false
	if not data.get("stamp") is int or data.stamp<0 or data.stamp>7:return false
	if data.base=="free" and not data.get("paper","") in Session.PAPERS:return false
	var total := 0
	for m in data.marks:
		if not m is Dictionary or not m.get("points") is PackedVector2Array:return false
		if m.points.size()<1 or m.points.size()>Session.MAX_INK_POINTS:return false
		total += m.points.size()
		if total>Session.MAX_POINTS+Session.MAX_INK_POINTS:return false
		if not m.get("color") is Color or not m.get("mirror") is bool:return false
		if m.has("bounds") and not m.bounds is Rect2:return false
		if m.has("fill"):
			if not m.fill is PackedVector2Array or m.fill.size()>360:return false
			if not m.fill.is_empty() and Geometry2D.triangulate_polygon(m.fill).is_empty():return false
		if m.has("confirmed") and not m.confirmed is bool:return false
		if m.has("leeway") and (not m.leeway is int or m.leeway<0 or m.leeway>3):return false
		if not m.get("stage") is int or m.stage< -1 or m.stage>2:return false
		if not m.get("hit") is int or m.hit< -1 or m.hit>16:return false
		if not m.get("tool","") in Session.TOOLS:return false
		if not m.get("stamp") is int or m.stamp<0 or m.stamp>7:return false
		if not m.get("width") is float or not m.width>=2.0 or not m.width<=76.0:return false
		if m.has("group") and (not m.group is int or m.group<1):return false
		if m.has("radius") and (not m.radius is float or not m.radius>=3.9 or not m.radius<=74.0):return false
		for point in m.points:
			if not point.is_finite() or point.x<0 or point.x>864 or point.y<0 or point.y>544:return false
	return true
