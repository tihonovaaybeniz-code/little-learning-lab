extends RefCounted
## 24 座岛各有独立草稿和三项挑战。展柜保存副本，不持有工地内可变的数组。
## 两个轮换卷永远先写另一卷，写完重读一致才切换。断电后也尝试恢复完整的暂存卷。
const C=preload("res://math/outing/catalog.gd")
const State=preload("res://math/outing/state.gd")
const EDITION:=1
const CAPACITY:=24
const SIZE_LIMIT:=512*1024
var cards:=C.catalog()
var ids:={}
var pages:={}
var position:=[]
var shelf:=[]
var hidden:={}
var folder:=""
var last_slot:=-1
var rev:=0
var dirty:=false
var wait_left:=0.0
var recovered:=false
var read_only:=false
var failed:=false
var discarded:=false

func _init() -> void:
	for i in cards.size():ids[cards[i].id]=i
	position.resize(C.ISLANDS)
	position.fill(0)
	for i in CAPACITY:shelf.append({})

func room(island:int,stage:int):
	var index:=island*4+stage
	if not pages.has(index):pages[index]=State.new(cards[index])
	return pages[index]

func move(island:int,stage:int) -> void:
	if stage==C.DRAFT or position[island]==stage:return
	position[island]=stage
	modified()

func completed(island:int,stage:int) -> bool:
	var key:=island*4+stage
	return pages.has(key) and pages[key].done

func honored(island:int) -> bool:
	for n in C.TASKS:
		if completed(island,n):return true
	return false

func count() -> int:
	var tally:=0
	for slot in shelf:
		if not slot.is_empty():tally+=1
	return tally

# 展柜操作不允许只在内存中宣称成功。原先未保存的积木台仍由退出前的重试流程接管。
func shelf_checkpoint() -> Dictionary:
	return {"items":shelf.duplicate(),"hidden":hidden,"dirty":dirty}

func undo_shelf(checkpoint:Dictionary) -> void:
	shelf=checkpoint.items
	hidden=checkpoint.hidden
	dirty=checkpoint.dirty

# 只比较积木本身，同一塔从左搭或从右搭都算同一件作品。
# 同一格不能重复占用，故每件积木在造型中至多出现一次。
func _same(a:Array,b:Array) -> bool:
	if a.size()!=b.size():return false
	for piece in a:
		if piece not in b:return false
	return true

func put_on_shelf(state) -> Dictionary:
	if state.stack.is_empty():return {"key":"no_art","slot":-1}
	var free:=-1
	for i in shelf.size():
		var item:Dictionary=shelf[i]
		if item.is_empty():
			if free<0 or (not hidden.is_empty() and free==hidden.slot):free=i
		elif item.world==state.card.world and _same(item.stack,state.stack):return {"key":"again","slot":i}
	# 收起后直接重存原作时，恢复原来的格子，避免同一件作品重复占位。
	if not hidden.is_empty() and hidden.record.world==state.card.world and _same(hidden.record.stack,state.stack):free=hidden.slot
	if free<0:return {"key":"full","slot":-1}
	shelf[free]={"world":state.card.world,"side":state.side,"stack":state.stack.duplicate(true)}
	if not hidden.is_empty() and hidden.slot==free:hidden={}
	modified()
	return {"key":"saved","slot":free}

func hide_piece(slot:int) -> bool:
	if slot<0 or slot>=shelf.size() or shelf[slot].is_empty():return false
	hidden={"slot":slot,"record":shelf[slot]}
	shelf[slot]={}
	modified()
	return true

func show_again() -> bool:
	if hidden.is_empty() or not shelf[hidden.slot].is_empty():return false
	shelf[hidden.slot]=hidden.record
	hidden={}
	modified()
	return true

func modified() -> void:
	dirty=true
	wait_left=.4

func _pack() -> Dictionary:
	var rooms:={}
	for index in pages:
		var s=pages[index]
		if s.done or not s.empty() or s.side!=s.card.start_face:rooms[s.card.id]=s.record()
	return {"edition":EDITION,"rev":rev+1,"rooms":rooms,"position":position,"shelf":shelf,"hidden":hidden}

func _decode_item(item):
	if not item is Dictionary:return null
	if item.is_empty():return {}
	if not State.whole(item.get("world"),0,C.ISLANDS-1) or not State.whole(item.get("side"),0,3):return null
	if not item.get("stack") is Array or item.stack.is_empty():return null
	var checked:=State.validate(item.stack,cards[int(item.world)*4+C.DRAFT])
	if checked.size()!=item.stack.size():return null
	return {"world":int(item.world),"side":int(item.side),"stack":checked}

func _read(record:Dictionary) -> bool:
	if not State.whole(record.get("edition"),EDITION,EDITION):return false
	if not record.get("rooms") is Dictionary or record.rooms.size()>cards.size():return false
	if not record.get("position") is Array or record.position.size()!=C.ISLANDS:return false
	if not record.get("shelf") is Array or record.shelf.size()!=CAPACITY:return false
	var active:=[]
	var pinned:=[]
	var rooms:={}
	for value in record.position:
		if not State.whole(value,0,C.TASKS-1):return false
		active.append(int(value))
	for name in record.rooms:
		if not ids.has(name):return false
		var i:int=ids[name]
		var state:=State.new(cards[i])
		if not state.restore(record.rooms[name]):return false
		rooms[i]=state
	for item in record.shelf:
		var decoded=_decode_item(item)
		if decoded==null:return false
		pinned.append(decoded)
	# 只保留最近收起的一件，重启后依然能撤销收起。兼容早期不带该字段的记录。
	var stored=record.get("hidden",{})
	if not stored is Dictionary:return false
	var pending:={}
	if not stored.is_empty():
		if not State.whole(stored.get("slot"),0,CAPACITY-1):return false
		var slot:=int(stored.slot)
		if not pinned[slot].is_empty():return false
		var entry=_decode_item(stored.get("record"))
		if entry==null or entry.is_empty():return false
		pending={"slot":slot,"record":entry}
	hidden=pending
	position=active
	pages=rooms
	shelf=pinned
	rev=int(record.rev)
	return true

func path(slot:int) -> String:
	return folder.path_join("brick_city_"+str(slot)+".json")

func open(root:String) -> void:
	folder=root
	var bad:=false
	var from_temp:=false
	var candidates:=[]
	for slot in 2:
		for extension in ["",".writing"]:
			var source:String=path(slot)+extension
			if not FileAccess.file_exists(source):continue
			var file:=FileAccess.open(source,FileAccess.READ)
			if file==null or file.get_length()>SIZE_LIMIT:
				bad=true
				if file!=null:file.close()
				continue
			var text:=file.get_as_text()
			file.close()
			var parser:=JSON.new()
			if parser.parse(text)!=OK or not parser.data is Dictionary:
				bad=true
				continue
			var record:Dictionary=parser.data
			if State.whole(record.get("edition"),EDITION+1,2147483647):
				read_only=true
				continue
			if not State.whole(record.get("rev"),1,2147483646):
				bad=true
				continue
			candidates.append({"slot":slot,"temp":extension!="","record":record})
	# 大部分启动只需详细校验最新的一卷。若新卷内容有损坏，再回到上一次。
	candidates.sort_custom(func(a,b):
		if a.record.rev!=b.record.rev:return a.record.rev>b.record.rev
		return not a.temp and b.temp)
	for candidate in candidates:
		if _read(candidate.record):
			last_slot=candidate.slot
			from_temp=candidate.temp
			break
		bad=true
	recovered=bad or from_temp

func _write_slot(slot:int,body:String) -> bool:
	var final:=path(slot)
	var temp:=final+".writing"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_string(body)
	file.flush()
	var error:=file.get_error()
	file.close()
	if error!=OK or FileAccess.get_file_as_string(temp)!=body:
		DirAccess.remove_absolute(temp)
		return false
	if FileAccess.file_exists(final) and DirAccess.remove_absolute(final)!=OK:
		DirAccess.remove_absolute(temp)
		return false
	if DirAccess.rename_absolute(temp,final)!=OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

func _commit() -> bool:
	if read_only or folder=="" or rev>=2147483646:return false
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var slot:=1 if last_slot==0 else 0
	var body:=JSON.stringify(_pack())
	if not _write_slot(slot,body):return false
	# 初次写入没有旧卷可回退，趁另一格还空着保留同一版本的副本。
	# 副本不足以写入时，已确认写好的主卷仍有效，下次修改会再轮换。
	if rev==0 and not FileAccess.file_exists(path(1)) and not FileAccess.file_exists(path(1)+".writing"):
		_write_slot(1,body)
	rev+=1
	last_slot=slot
	dirty=false
	return true

func save() -> bool:
	if not dirty or discarded:return true
	failed=not _commit()
	wait_left=7.0 if failed else 0.0
	return not failed

func tick(dt:float) -> bool:
	if not dirty or discarded:return true
	wait_left-=dt
	return wait_left>0 or save()
