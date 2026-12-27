extends RefCounted
## 听词记录和小屋进度各自保存。写入失败时保留现场，只有明确放弃才恢复上次确认的内容。
const VERSION:=1
var filename:=""
var dirty:=false
var read_only:=false
var _confirmed:={}
var _unreadable:=false

func _valid(_data:Dictionary) -> bool:
	return false

func _restore(_data:Dictionary) -> void:
	pass

func _record() -> Dictionary:
	return {}

func _candidates() -> Dictionary:
	# 按原有顺序读取。写入前也检查备份和暂存文件，防止覆盖较新版本或暂时打不开的文件。
	_unreadable=false
	var records:={}
	for suffix in ["",".new",".old"]:
		var path:String=filename+suffix
		if not FileAccess.file_exists(path):continue
		var file:=FileAccess.open(path,FileAccess.READ)
		if file==null:
			_unreadable=true
			continue
		var text:=file.get_as_text()
		file.close()
		var json:=JSON.new()
		if json.parse(text)!=OK or not json.data is Dictionary:continue
		var data:Dictionary=json.data
		if typeof(data.get("version")) in [TYPE_INT,TYPE_FLOAT] and data.version>VERSION:
			read_only=true
			break
		if _valid(data):records[suffix]=data
	return records

func open() -> void:
	if filename.is_empty():return
	var records:=_candidates()
	if not records.is_empty():_restore(records.values()[0])
	_confirmed=_record().duplicate(true)

func needs_save() -> bool:
	return dirty and not read_only and not filename.is_empty()

func save() -> bool:
	if not dirty or filename.is_empty():return true
	if read_only:return false
	var path:=ProjectSettings.globalize_path(filename)
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return false
	var records:=_candidates()
	if read_only or _unreadable:return false
	var temporary:=path+".new"
	var backup:=path+".old"
	# 上次中断后，暂存文件可能是唯一可用的进度。先保留它，再复用文件名。
	if not records.has("") and records.has(".new"):
		if DirAccess.rename_absolute(temporary,backup)!=OK:return false
	var data:=_record()
	var encoded:=JSON.stringify(data)
	var file:=FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:return false
	file.store_string(encoded)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	ok=ok and FileAccess.get_file_as_string(temporary)==encoded
	# 损坏的主档不能替换好备份。失败的暂存也不能在下次打开时恢复成已放弃的内容。
	if ok and records.has(""):ok=DirAccess.rename_absolute(path,backup)==OK
	if not ok or DirAccess.rename_absolute(temporary,path)!=OK:
		DirAccess.remove_absolute(temporary)
		return false
	_confirmed=data.duplicate(true)
	dirty=false
	return true

func abandon_changes() -> void:
	if not dirty or read_only:return
	_restore(_confirmed)
	dirty=false
