extends RefCounted
## 两卷轮换。记模型编号、定制顺序和已收下的作品，不记人名、触点或声音。
const Lines=preload("res://english/duet/lines.gd")
const VERSION:=1
const CAP:=999999999
const MAX_BYTES:=32*1024
const FILES:=["shop-a.json","shop-b.json"]
var directory:=""
var data:={}
var revision:=0
var dirty:=false
var abandoned:=false
var blocked:=""
var _original:={}
var _pending:=""

static func blank() -> Dictionary:
	return {"batch":0,"wish":-1,"offer":-1,"agreed":false,"trim":-1,"worked":false,
		"seller_first":false,"tool_first":false,"orders":[],"total":0}

static func _empty() -> Dictionary:
	var pages:=[]
	for island in Lines.SHOPS.size():pages.append(blank())
	return {"swap":false,"parts":false,"pages":pages}

static func _int(n:Variant,low:int,high:int) -> bool:
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):return false
	return low<=n and n<=high and floor(n)==n

# 单页的候选编号必须实际在这个货架上。防止坏档把不存在的物件传给三维模具。
static func _page(raw:Variant,world:int) -> Dictionary:
	if not raw is Dictionary:return {}
	var row:=blank()
	for key in ["agreed","worked","seller_first","tool_first"]:
		if not raw.get(key) is bool:return {}
		row[key]=raw[key]
	if not _int(raw.get("total"),0,CAP) or not _int(raw.get("trim"),-1,1):return {}
	if not _int(raw.get("batch"),0,Lines.batches(world)-1):return {}
	row.batch=int(raw.batch)
	row.total=int(raw.total)
	row.trim=int(raw.trim)
	var choices:=Lines.items(world,row.batch)
	for key in ["wish","offer"]:
		if not _int(raw.get(key),-1,Lines.count(world)-1):return {}
		row[key]=int(raw[key])
		if row[key]!=-1 and row[key] not in choices:return {}
	var joined:bool=row.wish>=0 and row.offer>=0
	if row.seller_first and row.offer<0:return {}
	if not row.seller_first and row.wish<0 and row.offer>=0:return {}
	if row.agreed and not joined:return {}
	if joined and row.wish==row.offer and not row.agreed:return {}
	if not row.agreed and (row.trim>=0 or row.worked):return {}
	if row.tool_first and not row.worked:return {}
	if not row.tool_first and row.trim<0 and row.worked:return {}
	if not raw.get("orders") is Array or raw.orders.size()>Lines.count(world)*2:return {}
	if raw.orders.size()>row.total or (raw.orders.is_empty() and row.total>0):return {}
	var distinct:={}
	for part in raw.orders:
		if not part is Array or part.size()!=6:return {}
		if not _int(part[0],0,Lines.batches(world)-1):return {}
		var group:=Lines.items(world,int(part[0]))
		if not _int(part[1],0,Lines.count(world)-1) or not _int(part[2],0,Lines.count(world)-1):return {}
		if int(part[1]) not in group or int(part[2]) not in group:return {}
		if not _int(part[3],0,1) or not part[4] is bool or not part[5] is bool:return {}
		var identity:=int(part[2])*2+int(part[3])
		if distinct.has(identity):return {}
		distinct[identity]=true
		row.orders.append([int(part[0]),int(part[1]),int(part[2]),int(part[3]),part[4],part[5]])
	if row.worked and row.trim>=0:
		if row.orders.is_empty() or row.orders[0]!=ticket(row):return {}
	return row

static func ticket(row:Dictionary) -> Array:
	return [row.batch,row.wish,row.offer,row.trim,row.seller_first,row.tool_first]

static func _validated(raw:Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("swap") is bool or not raw.get("parts") is bool:return {}
	if not raw.get("pages") is Array or raw.pages.size()!=Lines.SHOPS.size():return {}
	var clean:={"swap":raw.swap,"parts":raw.parts,"pages":[]}
	for world in raw.pages.size():
		var page:=_page(raw.pages[world],world)
		if page.is_empty():return {}
		clean.pages.append(page)
	return clean

static func _read(path:String) -> Dictionary:
	if DirAccess.dir_exists_absolute(path):return {"state":"unreadable"}
	if not FileAccess.file_exists(path):return {"state":"empty"}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return {"state":"unreadable"}
	if file.get_length()>MAX_BYTES:
		file.close()
		return {"state":"oversize"}
	var text:=file.get_as_text()
	file.close()
	var doc:=JSON.new()
	if doc.parse(text)!=OK or not doc.data is Dictionary:return {"state":"bad"}
	var entry:Dictionary=doc.data
	var version:Variant=entry.get("version")
	if typeof(version) in [TYPE_INT,TYPE_FLOAT] and version>VERSION:return {"state":"future"}
	if not _int(version,VERSION,VERSION) or not _int(entry.get("revision"),1,CAP):return {"state":"bad"}
	var restored:=_validated(entry.get("data"))
	if restored.is_empty():return {"state":"bad"}
	return {"state":"ok","revision":int(entry.revision),"data":restored}

# 保存前再扫描两卷。若活动暂停期间有新版应用或另一份更新写入，就保留现场等待重试。
func _survey() -> Dictionary:
	var result:={"active":-1,"revision":0,"reason":"","entries":[]}
	var bad:=false
	for i in FILES.size():
		var row:=_read(directory.path_join(FILES[i]))
		result.entries.append(row)
		match row.state:
			"ok":
				if row.revision>result.revision:
					result.active=i
					result.revision=row.revision
				elif row.revision==result.revision and row.data!=result.entries[result.active].data:
					result.reason="conflict"
			"empty":pass
			"bad":bad=true
			_:result.reason=row.state
	if bad and result.active<0 and result.reason=="":result.reason="damaged"
	return result

func open(storage:String) -> void:
	data=_empty()
	if storage.is_empty():
		blocked="missing"
		return
	directory=ProjectSettings.globalize_path(storage.path_join("duet"))
	var survey:=_survey()
	blocked=survey.reason
	if survey.active>=0:
		data=survey.entries[survey.active].data
		revision=survey.revision
		_original=data.duplicate(true)

func mark() -> void:
	if not abandoned:dirty=true

func preserve() -> bool:
	if abandoned or not dirty:return true
	if directory.is_empty() or revision>=CAP or _validated(data).is_empty():return false
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return false
	var survey:=_survey()
	blocked=survey.reason
	if not blocked.is_empty():return false
	if survey.revision!=revision or (survey.active>=0 and survey.entries[survey.active].data!=_original):
		blocked="conflict"
		return false
	var which:=1 if survey.active==0 else 0
	var dest:=directory.path_join(FILES[which])
	var temp:=dest+".writing"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	_pending=temp
	var ok:=file.store_string(JSON.stringify({"version":VERSION,"revision":revision+1,"data":data}))
	file.flush()
	ok=ok and file.get_error()==OK
	file.close()
	if not ok:return false
	var checked:=_read(temp)
	if checked.state!="ok" or checked.revision!=revision+1 or checked.data!=data:return false
	# 可用卷保留原位，坏卷在另有健康记录时才允许隔离。临时文件永远不当作一次成交。
	if survey.entries[which].state=="bad":
		var backup:=""
		for n in 4:
			var candidate:=dest+".broken"+str(n)
			if not FileAccess.file_exists(candidate) and not DirAccess.dir_exists_absolute(candidate):
				backup=candidate
				break
		if backup.is_empty() or DirAccess.rename_absolute(dest,backup)!=OK:return false
	if DirAccess.rename_absolute(temp,dest)!=OK:return false
	_pending=""
	revision+=1
	_original=checked.data
	dirty=false
	return true

func abandon() -> void:
	abandoned=true
	dirty=false
	if not _pending.is_empty() and FileAccess.file_exists(_pending):DirAccess.remove_absolute(_pending)
	_pending=""
