extends RefCounted
## 每个旅伴每座岛各放一本书。单独切换或重做一页，不改课程进度或另两页的笔迹。
const EDITION:=1
const LIMIT:=48*1024
const MAX_FILE:=3*LIMIT+8192
const MAX_REV:=2100000000

var folder:=""
var key:=""
var pages:Array=[{},{},{}]
var cursor:=0
var revision:=0
var side:=-1
var dirty:=false
var blocked:=false
var discarded:=false
var recovered:=false

static func _number(v,low:int,high:int) -> bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and low<=v and v<=high and floorf(v)==v

# 只接受能无损往返的短小 JSON 树，拒绝引擎对象和非有限坐标。
static func _plain(v,depth:int=0) -> bool:
	if depth>16:return false
	match typeof(v):
		TYPE_INT,TYPE_FLOAT:return is_finite(v) and absf(v)<9007199254740992.0
		TYPE_BOOL,TYPE_NIL:return true
		TYPE_STRING:return v.length()<=LIMIT
		TYPE_ARRAY:
			if v.size()>LIMIT/2:return false
			for item in v:
				if not _plain(item,depth+1):return false
		TYPE_DICTIONARY:
			if v.size()>LIMIT/3:return false
			for tag in v:
				if typeof(tag)!=TYPE_STRING or tag.length()>256 or not _plain(v[tag],depth+1):return false
		_:return false
	return true

static func acceptable(page) -> bool:
	return page is Dictionary and _plain(page) and JSON.stringify(page).to_utf8_buffer().size()<=LIMIT

func path(slot:int) -> String:
	return folder.path_join(key+(".a" if slot==0 else ".b"))

func _load(file:String) -> Dictionary:
	var f:=FileAccess.open(file,FileAccess.READ)
	if f==null:
		blocked=true
		return {}
	var length:=f.get_length()
	var text:=f.get_as_text() if length>0 and length<=MAX_FILE else ""
	f.close()
	if length>MAX_FILE:blocked=true
	var parser:=JSON.new()
	if text=="" or parser.parse(text)!=OK or not parser.data is Dictionary:return {}
	var record:Dictionary=parser.data
	if _number(record.get("edition"),EDITION+1,MAX_REV):
		blocked=true
		return {}
	if not _number(record.get("edition"),EDITION,EDITION) or typeof(record.get("key"))!=TYPE_STRING or record.key!=key:return {}
	if not _number(record.get("revision"),1,MAX_REV) or not _number(record.get("cursor"),0,2):return {}
	if not record.get("pages") is Array or record.pages.size()!=3:return {}
	for page in record.pages:
		if not acceptable(page):return {}
	return record

func open(root:String,subject:String,id:String,section:String="tales") -> void:
	pages=[{},{},{}]
	cursor=0
	revision=0
	side=-1
	dirty=false
	blocked=false
	discarded=false
	recovered=false
	folder=root.path_join(section)
	key=subject+"_"+id
	if section not in ["tales","parades","inventions"] or root=="" or subject not in ["paint","math","english"] or not id.is_valid_identifier() or id.length()>80:
		blocked=true
		return
	var found:=false
	for slot in 2:
		var file:=path(slot)
		if not FileAccess.file_exists(file):continue
		found=true
		var record:=_load(file)
		if record.is_empty():
			recovered=true
		elif record.revision>revision:
			side=slot
			revision=int(record.revision)
			cursor=int(record.cursor)
			pages=record.pages
	if found and side<0:blocked=true

func set_page(i:int,data:Dictionary) -> bool:
	if discarded or i<0 or i>2 or not acceptable(data):return false
	if pages[i]!=data:
		pages[i]=data.duplicate(true)
		dirty=true
	return true

func bookmark(i:int) -> void:
	if i<0 or i>2 or i==cursor or discarded:return
	cursor=i
	dirty=true

func _store(slot:int,body:String) -> bool:
	var target:=path(slot)
	var temp:=target+".part"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return false
	f.store_string(body)
	f.flush()
	var error:=f.get_error()
	f.close()
	if error!=OK or FileAccess.get_file_as_string(temp)!=body:
		DirAccess.remove_absolute(temp)
		return false
	# 替换的永远是较旧的一卷。改名失败时保留已确认的进度，临时文件不参与选卷。
	if FileAccess.file_exists(target) and DirAccess.remove_absolute(target)!=OK:
		DirAccess.remove_absolute(temp)
		return false
	if DirAccess.rename_absolute(temp,target)!=OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

func save() -> bool:
	if discarded or not dirty:return true
	if blocked or revision>=MAX_REV or DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var payload:=JSON.stringify({"edition":EDITION,"revision":revision+1,"cursor":cursor,"pages":pages,"key":key})
	if payload.to_utf8_buffer().size()>MAX_FILE:return false
	var next:=0 if side!=0 else 1
	if not _store(next,payload):return false
	if revision==0:_store(1-next,payload)
	revision+=1
	side=next
	dirty=false
	return true

func discard() -> void:
	discarded=true
	dirty=false
