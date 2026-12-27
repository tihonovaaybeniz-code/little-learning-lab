extends RefCounted
## 三个应用的写入根目录和文件名都独立。只记录课程编号、掌握次数与设置，不存身份信息。
const BREAKS:=[0,10,15,20]
const OPTIONS:=["voice","effects","music","motion"]
var folder:String
var primary:String
var pref:={"voice":true,"effects":true,"music":true,"motion":true}
var completed:Dictionary={}
var souvenirs:Dictionary={}
var taught_here:Dictionary={}
var _stored_cups:Dictionary={}
var bookmarks:Dictionary={}
var _written_marks:Dictionary={}
var last:=""
var course:Array=[]
var pages:Array=[]
var by_id:Dictionary={}
var index:Dictionary={}
var extra:Dictionary
var practice_time:=0.0
var break_minutes:=0
var failed:=false
var blocked:=false
var recent_island:=""
var revision:=0
var source_path:=""

# 存档可能来自升级前的版本或断电后的半截文件。先检查字段，再比较修订号，
# 避免错误内容遮住另一份完整的记录，或让无效类型进入主场景。
func _whole(value:Variant,limit:int) -> bool:
	if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return false
	return is_finite(value) and value>=0 and value<=limit and float(value)==floorf(value)

# 中途书签只记下一题的起点。任意一条坏记录都不能牵连已保存的星星。
func _read_mark(value:Variant) -> Dictionary:
	if not value is Dictionary or value.size()!=3:return {}
	if not _whole(value.get("at"),63) or not _whole(value.get("total"),64):return {}
	if value.at<1 or value.at>=value.total or not value.get("key") is String:return {}
	var code:String=value.key
	if code.is_empty() or code.length()>140:return {}
	for c in code:
		if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.,:-":return {}
	return {"at":int(value.at),"total":int(value.total),"key":code}

func keep_mark(id:String,at:int,total:int,token:String) -> void:
	if not by_id.has(id):return
	var mark:=_read_mark({"at":at,"total":total,"key":token})
	if mark.is_empty():return
	var prev:Dictionary=bookmarks.get(id,{})
	# 回调重入、同一步反复庆祝不能推进下一题或换掉已确认的出题顺序。
	if int(prev.get("at",0))+1!=at or int(prev.get("total",total))!=total:return
	bookmarks[id]=mark
	persist()

func pending_mark(id:String) -> bool:
	return bookmarks.get(id,{})!=_written_marks.get(id,{})

func restore_mark(id:String) -> void:
	# 仅在确认放弃无法写入的这几题时撤回，其他课程和原有星星不动。
	if _written_marks.has(id):bookmarks[id]=_written_marks[id]
	else:bookmarks.erase(id)

func cup_waiting(id:String) -> bool:
	return taught_here.has(id) and not _stored_cups.has(id)

func _read(path:String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return {}
	if f.get_length()>128*1024:
		f.close()
		return {}
	var data:=f.get_as_text()
	f.close()
	var json:=JSON.new()
	if json.parse(data)!=OK or not json.data is Dictionary:return {}
	var record:Dictionary=json.data
	if not _whole(record.get("revision"),9999999999) or record.revision<1:return {}
	if not record.get("completed") is Dictionary:return {}
	if not record.get("last","") is String or not record.get("settings",{}) is Dictionary:return {}
	if not _whole(record.get("seconds",0),9999999999):return {}
	for lid in record.completed:
		if not _whole(record.completed[lid],999999999):return {}
	return record

func _newest(path:String) -> Dictionary:
	var result:Dictionary={}
	for file in [path,path+".new",path+".old",path+".next"]:
		var data:=_read(file)
		if int(data.get("revision",0))>int(result.get("revision",0)):
			result=data
			result["origin"]=file
	return result

func _has_record(path:String) -> bool:
	for suffix in ["",".new",".old",".next"]:
		if FileAccess.file_exists(path+suffix) or DirAccess.dir_exists_absolute(path+suffix):return true
	return false

func count_at(location:String) -> int:
	# 只读其他旅伴的卡片。未开启的存档不预建目录，也不载入其作品。
	var path:=location.path_join("journal.json")
	var saved:=_newest(path)
	if saved.is_empty():return -2 if _has_record(path) else -1
	var result:=0
	for id in saved.completed:
		if by_id.has(id) and int(saved.completed[id])>0:result+=1
	return result

func prepare(subject:String,content,location:String="") -> void:
	folder="user://"+subject if location.is_empty() else location
	primary=folder+"/journal.json"
	DirAccess.make_dir_recursive_absolute(folder)
	pages=content.worlds()
	for w in pages.size():
		var world:Dictionary=pages[w]
		for a in world.lessons.size():
			var l:Dictionary=world.lessons[a]
			var lid:=str(l.id)
			assert(not by_id.has(lid))
			l.world_index=w
			l.lesson_index=a
			l.world_name=world.name
			l.buddy=l.get("buddy",world.buddy)
			by_id[lid]=l
			index[lid]=course.size()
			course.append(lid)
	extra=content.extra()
	extra.world_index=-1
	extra.lesson_index=-1
	extra.world_name=extra.name
	# 意外终止可能只写完临时文件。按修订号选择最后一份完整记录。
	var record:=_newest(primary)
	if record.is_empty():
		# 已有但无法读取的册子不按新建处理。目录暂时离线或文件损坏时绝不回写空内容。
		blocked=_has_record(primary)
		failed=blocked
		return
	revision=int(record.revision)
	source_path=record.origin
	if record.get("bookmarks") is Dictionary:
		for id in course:
			if not record.bookmarks.has(id):continue
			var mark:=_read_mark(record.bookmarks[id])
			if not mark.is_empty():bookmarks[id]=mark
		_written_marks=bookmarks.duplicate()
	if record.get("taught_here") is Dictionary:
		for page in pages:
			if record.taught_here.get(page.id) is bool and record.taught_here[page.id]:taught_here[page.id]=true
		_stored_cups=taught_here.duplicate()
	if record.get("souvenirs") is Dictionary:
		for page in pages:
			if record.souvenirs.get(page.id) is bool and record.souvenirs[page.id]:souvenirs[page.id]=true
	if record.get("recent_island") is String and souvenirs.has(record.recent_island):
		recent_island=record.recent_island
	if record.get("settings") is Dictionary:
		for key in OPTIONS:
			if record.settings.get(key) is bool:pref[key]=record.settings[key]
	last=str(record.get("last",""))
	if not by_id.has(last):last=""
	practice_time=maxf(0.0,float(record.get("seconds",0.0)))
	var minutes=record.get("break_minutes",0)
	if _whole(minutes,20) and int(minutes) in BREAKS:break_minutes=int(minutes)
	for lid in record.completed:
		if by_id.has(lid) and int(record.completed[lid])>0:
			completed[lid]=int(record.completed[lid])

func persist() -> void:
	if blocked:
		failed=true
		return
	revision+=1
	failed=true
	var data:={"revision":revision,"last":last,"settings":pref,"completed":completed,"seconds":floori(practice_time),"break_minutes":break_minutes,"souvenirs":souvenirs,"recent_island":recent_island,"bookmarks":bookmarks,"taught_here":taught_here}
	# 若上次是在临时文件中找回的进度，写入新稿前保住它，直至新稿可用。
	var temp:=primary+(".next" if source_path==primary+".new" else ".new")
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return
	f.store_string(JSON.stringify(data))
	f.flush()
	var error:=f.get_error()
	f.close()
	if error!=OK:return
	# 正常轮换保留上次有效记录。损坏的主文件不能覆盖找回存档用的备份。
	if FileAccess.file_exists(primary):
		if source_path==primary:
			var old:=primary+".old"
			if FileAccess.file_exists(old) and DirAccess.remove_absolute(old)!=OK:return
			if DirAccess.rename_absolute(primary,old)!=OK:return
			source_path=old
		elif DirAccess.remove_absolute(primary)!=OK:return
	if DirAccess.rename_absolute(temp,primary)!=OK:return
	source_path=primary
	_stored_cups=taught_here.duplicate()
	_written_marks=bookmarks.duplicate()
	failed=false

func recommendation() -> Dictionary:
	if last.is_empty():return by_id[course[0]]
	if bookmarks.has(last) or not completed.has(last):return by_id[last]
	for advance in range(1,course.size()):
		var key:String=course[(int(index[last])+advance)%course.size()]
		if not completed.has(key):return by_id[key]
	return by_id[last]

func marks(w:int) -> Array:
	var result:=[]
	for l in pages[w].lessons:result.append(completed.has(l.id))
	return result

func full(w:int) -> bool:
	return not marks(w).has(false)

func reached(lid:String) -> bool:
	if not by_id.has(lid):return false
	var fresh:=not completed.has(lid)
	bookmarks.erase(lid)
	completed[lid]=int(completed.get(lid,0))+1
	last=lid
	persist()
	return fresh

func swap(key:String) -> void:
	if not pref.has(key):return
	pref[key]=not pref[key]
	persist()
