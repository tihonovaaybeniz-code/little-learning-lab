extends RefCounted
## 一岛两份轮换草稿，二十岛共享一个只增不改的个人展台。数据只含陶坯参数和釉面笔迹。
const Vessel = preload("res://paint/outing/vessel.gd")
const SIGN := 0x434c4159
const FORMAT := 1
const EXT := ".clay"
const MAX_WORKS := 120
const MAX_BYTES := 512*1024
const MAX_SUM := 48*1024*1024
var folder: String
var world: int
var row := ""
var generation := -1
var slot := -1
var recovered := false
var issue := ""
var _latest := ""

func _init(path: String, island: int) -> void:
	folder=path
	row=folder.path_join("exhibits")
	world=island

static func _digits(s: String) -> bool:
	if s.is_empty():return false
	for c in s:
		if c<"0" or c>"9":return false
	return true

static func valid_name(name: String) -> bool:
	if name.length()>38 or not name.ends_with(EXT) or name!=name.get_file():return false
	var pieces := name.get_basename().split("-")
	if pieces.size()!=3 or pieces[0].length()!=9 or pieces[1].length()!=2:return false
	for part in pieces:
		if not _digits(part):return false
	return int(pieces[1])<20 and int(pieces[0])>0

func list(only_here: bool = false) -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(row):return result
	var dir := DirAccess.open(row)
	if dir==null:return result
	for name in dir.get_files():
		if not valid_name(name):continue
		if only_here and int(name.get_slice("-",1))!=world:continue
		result.append(name)
	result.sort()
	result.reverse()
	return result

func _path(i: int) -> String:
	return folder.path_join("wheel-%02d-%d.clay"%[world,i])

static func valid(item) -> bool:
	if not item is Dictionary or item.size()!=6:return false
	if not item.get("order") is int or item.order<1 or item.order>999999999:return false
	if not item.get("world") is int or item.world<0 or item.world>=20:return false
	if not item.get("turn") is float or not is_finite(item.turn) or item.turn<0 or item.turn>TAU+0.0001:return false
	if not item.get("work") is String or not (item.work.is_empty() or valid_name(item.work)):return false
	if not item.get("fired") is bool:return false
	return Vessel.valid(item.get("record"))

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<16 or file.get_length()>MAX_BYTES+16:return {}
	if file.get_32()!=SIGN or file.get_32()!=FORMAT:return {}
	var count := file.get_32()
	var checksum := file.get_32()
	if count!=file.get_length()-16:return {}
	var payload := file.get_buffer(count)
	file.close()
	if payload.size()!=count or hash(payload)!=checksum:return {}
	var item = bytes_to_var(payload)
	return item if valid(item) else {}

func read_work(name: String) -> Dictionary:
	if not valid_name(name):return {}
	var item := _read(row.path_join(name))
	if item.is_empty() or not item.work.is_empty():return {}
	if item.order!=int(name.get_slice("-",0)) or item.world!=int(name.get_slice("-",1)):return {}
	return item

func has_exhibit() -> bool:
	# 展台与主控徽章是两笔独立的写入。重新进入时只认本岛完整、确实烧制过的展品。
	for name in list(true):
		var item := read_work(name)
		if item.get("fired",false) and item.world==world and item.record!=Vessel.fresh():return true
	return false

func draft() -> Dictionary:
	var current := {}
	generation=0
	recovered=false
	slot=-1
	_latest=""
	for i in 2:
		# 应用在完整写入与原子更名之间被暂停时，临时槽仍可能是最新一份。
		# 仅把通过整份内容校验的临时槽作为候选；下一笔仍写到另一槽。
		for path in [_path(i),_path(i)+".part"]:
			if not FileAccess.file_exists(path):continue
			var item := _read(path)
			if item.is_empty() or item.world!=world:
				recovered=true
			elif item.order>generation:
				slot=i
				generation=item.order
				current=item
				_latest=path
	if _latest.ends_with(".part"):recovered=true
	return current

func latest_equals(record: Dictionary) -> bool:
	if generation<0:draft()
	if slot<0:return false
	var value := _read(_latest)
	return not value.is_empty() and value.world==world and value.record==record

func _write(path: String, item: Dictionary, final: bool = false) -> bool:
	issue="write"
	if not valid(item):return false
	var directory := path.get_base_dir()
	if directory.is_empty() or folder.is_empty():return false
	if not DirAccess.dir_exists_absolute(directory) and DirAccess.make_dir_recursive_absolute(directory)!=OK:return false
	var raw := var_to_bytes(item)
	if raw.is_empty() or raw.size()>MAX_BYTES:return false
	if final:
		var bytes := raw.size()+16
		for name in list():
			var source := FileAccess.open(row.path_join(name),FileAccess.READ)
			if source==null:return false
			bytes+=source.get_length()
			source.close()
		if bytes>MAX_SUM:
			issue="full"
			return false
	var temp := path+".part"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_32(SIGN)
	file.store_32(FORMAT)
	file.store_32(raw.size())
	file.store_32(hash(raw))
	file.store_buffer(raw)
	file.flush()
	var ok := file.get_error()==OK and file.get_length()==raw.size()+16
	file.close()
	# 临时文件和最终落盘都要回读。失败时原草稿槽和所有上架作品仍然保留。
	if not ok or _read(temp)!=item or (final and FileAccess.file_exists(path)) or DirAccess.rename_absolute(temp,path)!=OK:
		if FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
		return false
	if _read(path)!=item:return false
	issue=""
	return true

func keep(record: Dictionary, turn: float, work: String, fired: bool) -> bool:
	if generation<0:draft()
	var next := 1 if slot==0 else 0
	var item := {"order":generation+1,"world":world,"turn":fposmod(turn,TAU),
		"record":record,"work":work,"fired":fired}
	if not _write(_path(next),item):return false
	generation+=1
	slot=next
	_latest=_path(next)
	recovered=false
	return true

func collect(record: Dictionary, turn: float, fired: bool) -> String:
	issue="write"
	var names := list()
	if names.size()>=MAX_WORKS:
		issue="full"
		return ""
	var order := 1 if names.is_empty() else int(names[0].get_slice("-",0))+1
	var name := "%09d-%02d-%d.clay"%[order,world,Time.get_ticks_usec()]
	var path := row.path_join(name)
	if not valid_name(name) or FileAccess.file_exists(path):return ""
	var item := {"order":order,"world":world,"turn":fposmod(turn,TAU),"record":record,"work":"","fired":fired}
	return name if _write(path,item,true) else ""

func discard(name: String) -> bool:
	# 只能由展台详情页的独立长按动作触发，不提供目录级清理。
	return valid_name(name) and DirAccess.remove_absolute(row.path_join(name))==OK
