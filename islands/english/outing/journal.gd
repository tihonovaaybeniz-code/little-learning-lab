extends RefCounted
## 三条线索各存一份步骤，不因为重玩扣回藏品。记录中只有关卡编号和进度，无任何声音或身份字段。
const Tales:=preload("res://english/outing/lines.gd")
const Trail:=preload("res://english/outing/trail.gd")
const LIMIT:=999999999
const VERSION:=1
var filename:=""
var revision:=0
var source:=""
var dirty:=false
var read_only:=false
var bilingual:=false
var seen_intro:=false
var records:={}
var abandoned:=false
var confirmed:={}
var writing:=""

static func _integer(value:Variant,limit:int,fallback:=0) -> int:
	if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return fallback
	if not is_finite(value) or value<0 or value>limit or floor(value)!=value:return fallback
	return int(value)

static func _fresh() -> Dictionary:
	return {"route":0,"stars":0,"ranks":[0,0,0],"sides":[0,0,0],"layouts":[0,0,0]}

static func _clean(raw:Variant) -> Dictionary:
	var row:=_fresh()
	if not raw is Dictionary:return row
	row.route=_integer(raw.get("route"),2)
	row.stars=_integer(raw.get("stars"),7)
	var limits:={"ranks":5,"sides":3,"layouts":Trail.LAYOUTS.size()-1}
	for field in limits:
		if not raw.get(field) is Array:continue
		for n in mini(3,raw[field].size()):
			row[field][n]=_integer(raw[field][n],limits[field])
			if field=="ranks" and row.ranks[n]==5:row.stars|=1<<n
	return row

func _load(name:String) -> Dictionary:
	if not FileAccess.file_exists(name):return {}
	var f:=FileAccess.open(name,FileAccess.READ)
	if f==null:return {}
	if f.get_length()>96*1024:
		f.close()
		return {}
	var text:=f.get_as_text()
	f.close()
	var obj:=JSON.new()
	if obj.parse(text)!=OK or not obj.data is Dictionary:return {}
	var row:Dictionary=obj.data
	if _integer(row.get("version"),LIMIT)<VERSION:return {}
	if _integer(row.get("revision"),LIMIT)<1 or not row.get("routes") is Dictionary:return {}
	return row

func open(folder:String) -> void:
	if folder.is_empty():return
	filename=ProjectSettings.globalize_path(folder.path_join("routes.json"))
	var latest:={}
	for path in [filename,filename+".new",filename+".old",filename+".next"]:
		var record:=_load(path)
		if record.is_empty() or record.revision<=revision:continue
		latest=record
		source=path
		revision=int(record.revision)
	if latest.is_empty():return
	read_only=latest.version>VERSION
	if latest.get("zh") is bool:bilingual=latest.zh
	if latest.get("intro") is bool:seen_intro=latest.intro
	for trip in Tales.TRIPS:
		var id:String=trip[0]
		if latest.routes.has(id):records[id]=_clean(latest.routes[id])
	_remember()

func _remember() -> void:
	# 仅保留已经从完整文件中读回、或已完成最后一次原子替换的藏品位。
	confirmed.clear()
	for key in records:confirmed[key]=int(records[key].stars)

func saved_stars(index:int) -> int:
	return int(confirmed.get(Tales.TRIPS[index][0],0))

func route_record(index:int) -> Dictionary:
	var id:String=Tales.TRIPS[index][0]
	if not records.has(id):records[id]=_fresh()
	return records[id]

func has(index:int,n:int) -> bool:
	return (int(route_record(index).stars)&(1<<n))!=0

func count() -> int:
	var result:=0
	for item in records.values():
		for bit in 3:result+=1 if int(item.stars)&(1<<bit) else 0
	return result

func start(index:int) -> int:
	var item:=route_record(index)
	var path:int=item.route
	return following(index,path) if item.ranks[path]==5 else path

func following(index:int,path:int) -> int:
	# 先找没有完成的，再按顺序重玩。上一条走到一半时也能接着走。
	for offset in [1,2]:
		var n:int=(path+offset)%3
		if not has(index,n):return n
	return (path+1)%3

func arrangement(index:int,path:int) -> int:
	var row:=route_record(index)
	# 三件藏品集齐前使用固定地形。已完成路线重新出发才换街，暂离后回来不会改变位置。
	if row.stars==7 and row.ranks[path]==5:
		row.layouts[path]=(row.layouts[path]+1)%Trail.LAYOUTS.size()
		dirty=true
	return row.layouts[path]

func update(index:int,path:int,rank:int,side:int) -> void:
	var row:=route_record(index)
	if row.route==path and row.ranks[path]==rank and row.sides[path]==side:return
	row.route=path
	row.ranks[path]=rank
	row.sides[path]=side
	if rank==5:row.stars|=1<<path
	dirty=true

func preserve() -> bool:
	if not dirty or abandoned:return true
	if filename.is_empty() or read_only or revision>=LIMIT:return false
	if DirAccess.make_dir_recursive_absolute(filename.get_base_dir())!=OK:return false
	# 写入区不在恢复候选中。即使最后更名失败，主动放弃的通关也不会在下次启动时复活。
	var temporary:=filename+".writing"
	var file:=FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:return false
	writing=temporary
	var row:={"version":VERSION,"revision":revision+1,"routes":records,"zh":bilingual,"intro":seen_intro}
	file.store_string(JSON.stringify(row))
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok:return false
	var check:=_load(temporary)
	if check.is_empty() or check.revision!=revision+1:return false
	if source==filename and FileAccess.file_exists(filename):
		if DirAccess.rename_absolute(filename,filename+".old")!=OK:return false
		source=filename+".old"
	if DirAccess.rename_absolute(temporary,filename)!=OK:return false
	writing=""
	source=filename
	revision+=1
	dirty=false
	_remember()
	return true

func abandon() -> void:
	abandoned=true
	dirty=false
	if writing!="" and FileAccess.file_exists(writing):DirAccess.remove_absolute(writing)
	writing=""
