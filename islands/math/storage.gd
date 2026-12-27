extends RefCounted
## 小街各类作品与集市独立存档。先由各玩法校验内容，再记住有效的上一版。
const NEWER:="存档来自新版本，本次不会覆盖"
var read_only:=false
var recovered:=false
var _primary:Dictionary={}
var _recovery:Dictionary={}

func candidates(path:String,version:int=1) -> Array:
	var result:=[]
	for name in [path,path+".pending",path+".old"]:
		if not FileAccess.file_exists(name):continue
		var parser:=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(name))!=OK:continue
		var data=parser.data
		if not data is Dictionary:continue
		# 即使暂存或备份来自新版、缺少旧版所需字段，也不能在下一次轮换时覆盖。
		var format=data.get("format",1)
		if (format is float or format is int) and format>version:
			read_only=true
			continue
		var rev=data.get("rev")
		if not (rev is float or rev is int) or rev<1 or rev>2147483646 or rev!=int(rev):continue
		if name==path:_primary=data
		result.append(data)
	return result

func accept(record:Dictionary) -> void:
	recovered=record!=_primary
	_recovery=record if recovered else {}

static func _store(name:String,data:Dictionary) -> bool:
	if DirAccess.dir_exists_absolute(name):return false
	var file:=FileAccess.open(name,FileAccess.WRITE)
	if file==null:return false
	var body:=JSON.stringify(data)
	file.store_string(body)
	file.flush()
	var error:=file.get_error()
	file.close()
	# 有些文件系统在刷新时才暴露空间不足。回读核对全文后才允许移动旧主档。
	if error==OK and FileAccess.get_file_as_string(name)==body:return true
	DirAccess.remove_absolute(name)
	return false

# 从备份或暂存恢复时，先还原已校验的版本，不能让损坏的主档进入下一轮备份。
static func _promote(path:String,validated:Dictionary) -> bool:
	var copy:=path+".restoring"
	if not _store(copy,validated):return false
	if DirAccess.rename_absolute(copy,path)==OK:return true
	DirAccess.remove_absolute(copy)
	return false

func write(path:String,data:Dictionary) -> bool:
	if read_only or path.is_empty() or data.rev>2147483646:return false
	# 首次进房间时连目录都可能没有建成。腾出空间后原地重试也能补建。
	var folder:=path.get_base_dir()
	if folder!="" and not DirAccess.dir_exists_absolute(folder):
		if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	if not _recovery.is_empty():
		if not _promote(path,_recovery):return false
		_recovery={}
	var tmp:=path+".pending"
	var previous:=path+".old"
	var rotate:=FileAccess.file_exists(path)
	if DirAccess.dir_exists_absolute(path) or (rotate and DirAccess.dir_exists_absolute(previous)):return false
	if not _store(tmp,data):return false
	if rotate and DirAccess.rename_absolute(path,previous)!=OK:
		DirAccess.remove_absolute(tmp)
		return false
	if DirAccess.rename_absolute(tmp,path)==OK:return true
	# 失败后不可留下能被下次启动选中的新记录，尤其是孩子明确放弃的副本。
	DirAccess.remove_absolute(tmp)
	if rotate:DirAccess.rename_absolute(previous,path)
	return false
