extends RefCounted
## 只保存列车游戏里的词、进度和布置。两个卷交替替换，另一个卷始终保留上一次可用记录。
const Lines=preload("res://english/voyage/lines.gd")
const VERSION:=1
const CAP:=999999999
const RIDES:=9999
const MAX_BYTES:=32*1024
const KEEP:=5
const COATS:=4
const EMPTY:=["","",""]
const FILES:=["train-a.json","train-b.json"]
enum Phase { FIND, FIRST, CHANGE, SECOND, BUILD, THIRD, COMPARE, READY, DONE }
var data:={}
var directory:=""
var revision:=0
var source:=-1
var dirty:=false
var abandoned:=false
var blocked:=""
var working:=""

static func _fresh() -> Dictionary:
	var records:={}
	for stop in Lines.STOPS:records[stop[0]]={"phase":0,"blocks":0,"toys":0,"rides":0}
	return {"station":"at","intro":false,"bilingual":true,"editing":false,"choice":"cat",
		"coat":0,"seats":EMPTY.duplicate(),"history":[],"records":records}

static func _number(n:Variant,maximum:int) -> int:
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):return -1
	return int(n) if n>=0 and n<=maximum and floor(n)==n else -1

static func _station(tail:String) -> int:
	for i in Lines.STOPS.size():
		if Lines.STOPS[i][0]==tail:return i
	return -1

static func _arrangement(list:Variant) -> bool:
	if not list is Array or list.size()!=3:return false
	for w in list:
		if not w is String or (w!="" and Lines.stop_of(w)<0):return false
	return true

static func _validated(raw:Variant) -> Dictionary:
	if not raw is Dictionary:return {}
	if not raw.get("station") is String or _station(raw.station)<0:return {}
	if not raw.get("choice") is String or Lines.stop_of(raw.choice)<0:return {}
	for flag in ["intro","bilingual","editing"]:
		if not raw.get(flag) is bool:return {}
	if _number(raw.get("coat"),COATS-1)<0 or not _arrangement(raw.get("seats")):return {}
	if not raw.get("history") is Array or raw.history.size()>KEEP:return {}
	if not raw.get("records") is Dictionary or raw.records.size()!=Lines.STOPS.size():return {}
	var clean:=_fresh()
	for key in ["station","choice","intro","bilingual","editing","seats"]:clean[key]=raw[key]
	clean.coat=int(raw.coat)
	for show in raw.history:
		if not show is Dictionary or not _arrangement(show.get("seats")) or show.seats==EMPTY:return {}
		if _number(show.get("coat"),COATS-1)<0:return {}
		clean.history.append({"seats":show.seats,"coat":int(show.coat)})
	for tail in clean.records:
		var row:Variant=raw.records.get(tail)
		if not row is Dictionary:return {}
		var phase:=_number(row.get("phase"),Phase.DONE)
		var blocks:=_number(row.get("blocks"),7)
		var toys:=_number(row.get("toys"),7)
		var rides:=_number(row.get("rides"),RIDES)
		if phase<0 or blocks<0 or toys<0 or rides<0:return {}
		if (phase<Phase.BUILD and blocks!=0) or (phase==Phase.BUILD and blocks==7):return {}
		if phase>Phase.BUILD and blocks!=7:return {}
		if phase==Phase.DONE and rides==0:return {}
		# 一趟完整故事必有三件玩具。重玩时允许从第一步继续持有它们。
		var owned:=7 if rides>0 or phase>=Phase.COMPARE else (3 if phase>=Phase.BUILD else (1 if phase>=Phase.CHANGE else 0))
		if toys!=owned:return {}
		clean.records[tail]={"phase":phase,"blocks":blocks,"toys":toys,"rides":rides}
	return clean

static func _read(path:String) -> Dictionary:
	if not FileAccess.file_exists(path):return {"state":"empty"}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return {"state":"unreadable"}
	if file.get_length()>MAX_BYTES:
		file.close()
		return {"state":"oversize"}
	var text:=file.get_as_text()
	file.close()
	var json:=JSON.new()
	if json.parse(text)!=OK or not json.data is Dictionary:return {"state":"bad"}
	var row:Dictionary=json.data
	var version:Variant=row.get("version")
	if typeof(version) in [TYPE_INT,TYPE_FLOAT] and version>VERSION:return {"state":"future"}
	if _number(version,VERSION)!=VERSION:return {"state":"bad"}
	var rev:=_number(row.get("revision"),CAP)
	if rev<1:return {"state":"bad"}
	var state:=_validated(row.get("data"))
	if state.is_empty():return {"state":"bad"}
	return {"state":"ok","revision":rev,"data":state}

func _path(index:int) -> String:
	return directory.path_join(FILES[index])

func open(storage:String) -> void:
	data=_fresh()
	if storage.is_empty():
		blocked="missing"
		return
	directory=ProjectSettings.globalize_path(storage.path_join("voyage"))
	var damaged:=false
	for n in 2:
		var row:=_read(_path(n))
		match row.state:
			"ok":
				if int(row.revision)>revision:
					data=row.data
					revision=int(row.revision)
					source=n
			"bad":damaged=true
			"empty":pass
			_:blocked=row.state
	if source<0 and damaged and blocked.is_empty():blocked="damaged"

func mark() -> void:
	if not abandoned:dirty=true

func current() -> int:
	return _station(data.station)

func record(n:int) -> Dictionary:
	return data.records[Lines.STOPS[n][0]]

func finished() -> int:
	var count:=0
	for row in data.records.values():count+=int(row.rides>0)
	return count

func collected() -> int:
	var count:=0
	for row in data.records.values():
		for i in 3:count+=(int(row.toys)>>i)&1
	return count

func remember() -> void:
	if data.seats==EMPTY:return
	var show:={"seats":data.seats.duplicate(),"coat":data.coat}
	data.history.erase(show)
	data.history.push_front(show)
	if data.history.size()>KEEP:data.history.pop_back()
	mark()

func preserve() -> bool:
	if abandoned or not dirty:return true
	if not blocked.is_empty() or directory.is_empty() or revision>=CAP:return false
	if _validated(data).is_empty():return false
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return false
	# 只有已经提交的卷才能恢复。验证区不入选，避免失败后选择放弃却又恢复半次修改。
	var target:=1 if source==0 else 0
	var destination:=_path(target)
	var previous:=_read(destination)
	if source>=0:
		# 留在后台期间卷可能被较新的应用替换。即使另一卷可写，也不把未知格式降级。
		var active:=_read(_path(source))
		if active.state not in ["ok","empty","bad"]:return false
		if active.state=="ok" and int(active.revision)!=revision:return false
	if previous.state not in ["ok","empty","bad"]:return false
	if previous.get("revision",0)>revision:return false
	if previous.state=="bad" and source<0:return false
	var temp:=destination+".writing"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	working=temp
	file.store_string(JSON.stringify({"version":VERSION,"revision":revision+1,"data":data}))
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok:return false
	var checked:=_read(temp)
	if checked.state!="ok" or int(checked.revision)!=revision+1 or checked.data!=data:return false
	# 只在首个健康卷已经选中时隔离损坏卷，保留原始内容，避免覆盖无法解释的数据。
	if previous.state=="bad":
		var backup:=destination+".damaged"
		for i in 3:
			if not FileAccess.file_exists(backup):break
			backup=destination+".damaged."+str(i+1)
		if FileAccess.file_exists(backup) or DirAccess.rename_absolute(destination,backup)!=OK:return false
	if DirAccess.rename_absolute(temp,destination)!=OK:return false
	source=target
	working=""
	revision+=1
	dirty=false
	return true

func abandon() -> void:
	abandoned=true
	dirty=false
	if not working.is_empty() and FileAccess.file_exists(working):DirAccess.remove_absolute(working)
	working=""
