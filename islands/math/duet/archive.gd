extends RefCounted
## 每岛三张图纸、一份自由稿、六座最近过车的不同作品，另永久留下每题发现的合法搭法。
## 新卷完全写入另一槽并核验后才切换，完整的中断暂存卷也能成为恢复来源。
const Bridge=preload("res://math/duet/bridge.gd")
const Lines=preload("res://math/duet/lines.gd")
const CAP:=6
const EDITION:=1
const LIMIT:=192*1024
const LAST:=2147483646
var folder:=""
var revision:=0
var active_slot:=-1
var chapters:={}
var ids:={}
var dirty:=false
var read_only:=false
var recovered:=false
var failed:=false
var discarded:=false
var delay:=0.0

func _init() -> void:
	for i in Lines.ISLANDS.size():ids[Lines.ISLANDS[i][0]]=i

func _new_chapter() -> Dictionary:
	return {"page":0,"creative":false,"earned":[false,false,false],"rooms":[null,null,null,null],
		"found":[[],[],[]],"recent":[]}

func chapter(island:int) -> Dictionary:
	if not chapters.has(island):chapters[island]=_new_chapter()
	return chapters[island]

func room(island:int,page:int) -> Bridge:
	var book:=chapter(island)
	if book.rooms[page]==null:book.rooms[page]=Bridge.new(island,page)
	return book.rooms[page]

func open_page(island:int,page:int) -> Bridge:
	var book:=chapter(island)
	var creative:=page==Bridge.Plans.FREE
	if book.creative!=creative:
		book.creative=creative
		touch()
	if page!=Bridge.Plans.FREE and book.page!=page:
		book.page=page
		touch()
	return room(island,page)

static func known(list:Array,pair:Array) -> int:
	for i in list.size():
		if list[i].pick==pair:return i
	return -1

func remember(run:Bridge) -> void:
	if not run.crossed or not run.ready():return
	var p:=run.card.page
	var book:=chapter(run.card.world)
	var copy:Bridge=Bridge.read(run.card.world,p,run.snapshot())
	if not run.free_build():
		book.earned[p]=true
		var own:Array=book.found[p]
		var index:=known(own,run.pick)
		if index<0:own.append(copy)
		else:own[index]=copy
	# 作品独立于可继续改动的草稿。相同成品重新过车，只更新最近一次的操作次序。
	var list:Array=book.recent
	for i in list.size():
		if run.same_design(list[i]):
			list.remove_at(i)
			break
	list.push_front(copy)
	while list.size()>CAP:list.pop_back()
	touch()

func touch() -> void:
	if discarded:return
	dirty=true
	delay=.46

func _pack() -> Dictionary:
	var data:={}
	for island in chapters:
		var book:Dictionary=chapters[island]
		var rooms:=[]
		var recent:=[]
		var routes:=[[],[],[]]
		for room_ in book.rooms:rooms.append(null if room_==null else room_.snapshot())
		for item in book.recent:recent.append([item.card.page,item.snapshot()])
		for i in 3:
			for saved in book.found[i]:routes[i].append(saved.snapshot())
		data[Lines.ISLANDS[island][0]]={"page":book.page,"creative":book.creative,
			"routes":routes,"rooms":rooms,"recent":recent}
	return {"edition":EDITION,"revision":revision+1,"chapters":data}

func _chapter(island:int,value):
	if not value is Dictionary or value.size()!=5 or not value.get("creative") is bool:return null
	if not Bridge.whole(value.get("page"),0,2):return null
	if not value.get("rooms") is Array or value.rooms.size()!=4:return null
	if not value.get("routes") is Array or value.routes.size()!=3:return null
	if not value.get("recent") is Array or value.recent.size()>CAP:return null
	var book:=_new_chapter()
	book.page=int(value.page)
	book.creative=value.creative
	for i in 3:
		if not value.routes[i] is Array or value.routes[i].size()>9:return null
		for data in value.routes[i]:
			var route=Bridge.read(island,i,data)
			if route==null or not route.crossed or known(book.found[i],route.pick)!=-1:return null
			book.found[i].append(route)
		book.earned[i]=not book.found[i].is_empty()
		if book.earned[i] and value.rooms[i]==null:return null
	for page in 4:
		if value.rooms[page]==null:continue
		var work=Bridge.read(island,page,value.rooms[page])
		if work==null:return null
		if page<3 and work.crossed and known(book.found[page],work.pick)<0:return null
		book.rooms[page]=work
	for item in value.recent:
		if not item is Array or item.size()!=2 or not Bridge.whole(item[0],0,3):return null
		var p:=int(item[0])
		var work=Bridge.read(island,p,item[1])
		if work==null or not work.crossed or (p<3 and known(book.found[p],work.pick)<0):return null
		for existing in book.recent:
			if work.same_design(existing):return null
		book.recent.append(work)
	return book

func _decode(record:Dictionary) -> bool:
	if record.size()!=3 or not Bridge.whole(record.get("edition"),EDITION,EDITION):return false
	if not record.get("chapters") is Dictionary or record.chapters.size()>ids.size():return false
	var books:={}
	for id in record.chapters:
		if not ids.has(id):return false
		var island:int=ids[id]
		var book=_chapter(island,record.chapters[id])
		if book==null:return false
		books[island]=book
	chapters=books
	revision=int(record.revision)
	return true

func path(slot:int) -> String:
	return folder.path_join("math_bridge_"+str(slot)+".json")

func open(root:String) -> void:
	folder=root
	if root.is_empty():return
	var list:=[]
	var present:=false
	for slot in 2:
		for suffix in ["",".writing"]:
			var file_name:String=path(slot)+suffix
			if not FileAccess.file_exists(file_name):continue
			present=true
			var file:=FileAccess.open(file_name,FileAccess.READ)
			if file==null or file.get_length()>LIMIT:
				if file!=null:file.close()
				# 超出本版边界或没有读取权限时，无法判断是否来自新版，优先保留原件。
				read_only=true
				continue
			var raw:=file.get_as_text()
			file.close()
			var parser:=JSON.new()
			if parser.parse(raw)!=OK or not parser.data is Dictionary:
				recovered=true
				continue
			var record:Dictionary=parser.data
			var version=record.get("edition")
			if (version is int or version is float) and version>EDITION:
				read_only=true
				continue
			if not Bridge.whole(record.get("revision"),1,LAST):
				recovered=true
				continue
			list.append({"slot":slot,"temp":not suffix.is_empty(),"data":record})
	# 相同修订优先正式卷。若最新数据没有合法搭法，旧卷仍可作为整份恢复来源。
	list.sort_custom(func(a,b):
		if a.data.revision!=b.data.revision:return a.data.revision>b.data.revision
		if a.temp!=b.temp:return not a.temp
		return a.slot<b.slot)
	for entry in list:
		if _decode(entry.data):
			active_slot=entry.slot
			if entry.temp:recovered=true
			if revision>=LAST:read_only=true
			break
		recovered=true
	if present and active_slot<0:read_only=true

func _write(slot:int,body:String) -> bool:
	var final:=path(slot)
	var temp:=final+".writing"
	var out:=FileAccess.open(temp,FileAccess.WRITE)
	if out==null:return false
	out.store_string(body)
	out.flush()
	var error:=out.get_error()
	out.close()
	if error!=OK or FileAccess.get_file_as_string(temp)!=body:
		DirAccess.remove_absolute(temp)
		return false
	# 始终在非活动槽处理同名目标，更新失败仍保留上一份原件。
	if DirAccess.rename_absolute(temp,final)!=OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

func _commit() -> bool:
	if folder.is_empty() or read_only or revision>=LAST:return false
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var slot:=1 if active_slot==0 else 0
	var body:=JSON.stringify(_pack())
	if body.to_utf8_buffer().size()>LIMIT or not _write(slot,body):return false
	if revision==0 and not FileAccess.file_exists(path(1)) and not FileAccess.file_exists(path(1)+".writing"):
		_write(1,body)
	active_slot=slot
	revision+=1
	dirty=false
	return true

func save() -> bool:
	if discarded or not dirty:return true
	failed=not _commit()
	delay=7.0 if failed else 0.0
	return not failed

func tick(dt:float) -> bool:
	if discarded or not dirty:return true
	delay-=dt
	return delay>0 or save()
