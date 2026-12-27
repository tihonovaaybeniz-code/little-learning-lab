extends RefCounted
## 共用设备上的本地旅伴。只记图案编号，不收集姓名、年龄、账户或声音。
const LABELS:=["小彩虹","小星星","小帆船","小画笔"]
const ICONS:=["1f308","1f31f","1f6a2","1f58c"]
const TINT:=["#FF805E","#EDA92D","#44A9C6","#A877CB"]
const VOICES:=["这是小彩虹的旅行册。","这是小星星的旅行册。","这是小帆船的旅行册。","这是小画笔的旅行册。"]
var subject:=""
var slot:=0
var serial:=0
var base:=""
var current:=""
var origin:="user://"

func folder(i:int) -> String:
	assert(i>=0 and i<LABELS.size())
	# 第一份保留首版的课程、玩具与作品路径，其余旅伴只写各自子目录。
	return origin.path_join(subject) if i==0 else origin.path_join("companions/%s/%d"%[subject,i])

func _read(path:String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return {}
	var data:=f.get_as_text() if f.get_length()<=512 else ""
	f.close()
	var obj:=JSON.new()
	if obj.parse(data)!=OK or not obj.data is Dictionary:return {}
	var key=obj.data.get("slot")
	var rev=obj.data.get("revision")
	if typeof(key) not in [TYPE_FLOAT,TYPE_INT] or typeof(rev) not in [TYPE_FLOAT,TYPE_INT]:return {}
	if not is_finite(key) or not is_finite(rev) or key<0 or key>=LABELS.size() or key!=floorf(key):return {}
	if rev<1 or rev>999999999 or rev!=floorf(rev):return {}
	return {"slot":int(key),"revision":int(rev)}

func open(course:String,root:String="user://") -> void:
	assert(course in ["paint","math","english"])
	subject=course
	origin=root
	base=folder(0).path_join("passport")
	serial=0
	slot=0
	current=""
	for file in [base+".a",base+".b"]:
		var data:=_read(file)
		if int(data.get("revision",0))>serial:
			serial=data.revision
			slot=data.slot
			current=file

func choose(index:int) -> bool:
	if index<0 or index>=LABELS.size():return false
	if slot==index:return true
	if DirAccess.make_dir_recursive_absolute(folder(0))!=OK:return false
	var path:=base+(".b" if current==base+".a" else ".a")
	var data:={"revision":serial+1,"slot":index}
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	# 写入后的真实文件也能读回，才让首页切换。上次使用的选择一直保留。
	if not ok or _read(path)!=data:return false
	current=path
	serial+=1
	slot=index
	return true
