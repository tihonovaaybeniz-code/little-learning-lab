extends RefCounted
## 教学进度只读。玩具箱里每个编号代表一种可重复摆放的玩具，移动和收起不消耗星星。
const Catalog := preload("res://islets/prize/catalog.gd")
const Atlas := preload("res://islets/workshop.gd")
const SLOT_COUNT := 13
const DISTRICTS := 4
const PAGE_SIZE := 6
const HISTORY := 12
const VERSION := 1
const BYTE_LIMIT := 524288
const TURNS := [0.0,0.36,0.72,-0.72,-0.36]
const START_IDS := ["seed_house","seed_pines","seed_balloon","seed_flowers"]
var cards:Dictionary = {}
var order:Array = []
var maps:Array = []
var undo_stack:Array = []
var redo_stack:Array = []
var subject := ""
var district := 0
var page := 0
var count_available := 0
var failed := false
var recovered := false
var dirty := false
# 翻页、第一次打开玩具箱也会置 dirty。只有改过布置或撤回记录才需要离开保护。
var pending_edits := false
var newer_format := false
var conflict := false
var revision := 0
var _folder := ""
var _index := 1
var _known:Array = []
var _paths:Array = []
var _on_disk:Dictionary = {}
var _foreign := false
var _unconfirmed := PackedByteArray()

func prepare(app:String, course:Array, completed:Dictionary, folder:String, starters:Array) -> void:
	subject = app
	_folder = folder
	_paths = [folder.path_join("village.json"),folder.path_join("village.old.json")]
	for i in START_IDS.size():
		var key:String = START_IDS[i]
		cards[key] = {"id":key,"name":starters[i],"model":key,"lock":0,"tier":0,"theme":[]}
		order.append(key)
	var pending := []
	for world in course:
		var key:String = world.id
		if not Atlas.ATLAS[subject].has(key):
			continue
		var earned := 0
		for lesson in world.lessons:
			if completed.has(lesson.id):
				earned += 1
		var theme:Array = Atlas.ATLAS[subject][key]
		for tier in 2:
			var id := Catalog.gift_id(world,tier+1)
			var title := Catalog.gift_name(subject,world,tier+1)
			var lock := 0
			if tier==0 and earned==0:
				lock = 1
			elif tier==1 and earned<world.lessons.size():
				lock = 2
			cards[id] = {"id":id,"name":title if not title.is_empty() else world.name,"island":world.name,"model":theme[3+tier],"lock":lock,"tier":tier+1,
				"earned":earned,"goal":1 if tier==0 else world.lessons.size(),"theme":theme}
			if lock==0:
				order.append(id)
			else:
				pending.append(id)
	count_available = order.size()
	order.append_array(pending)
	_open()

func page_count() -> int:
	return ceili(order.size()/float(PAGE_SIZE))

func shelf(i:int) -> Dictionary:
	var slot := page*PAGE_SIZE+i
	if i<0 or i>=PAGE_SIZE or slot>=order.size():
		return {}
	return cards[order[slot]]

func available(id:String) -> bool:
	return cards.has(id) and cards[id].lock==0

func placed(i:int) -> Dictionary:
	if i<0 or i>=SLOT_COUNT:
		return {}
	var record:Dictionary = maps[district][i]
	return record if not record.is_empty() and available(record.id) else {}

func has_toy(i:int) -> bool:
	return not placed(i).is_empty()

func _reserved(record:Dictionary) -> bool:
	return not record.is_empty() and not available(record.id)

func reserved_id(i:int) -> String:
	# 课程进度和小镇分开保存。课程回退时暂时看不到的摆件仍占有原来的位置。
	if i<0 or i>=SLOT_COUNT:
		return ""
	var record:Dictionary = maps[district][i]
	return record.id if _reserved(record) else ""

func has_room() -> bool:
	for record in maps[district]:
		if record.is_empty():
			return true
	return false

func populated() -> Array:
	var result := []
	for i in SLOT_COUNT:
		if has_toy(i):
			result.append(i)
	return result

func change_district(amount:int) -> bool:
	var previous := district
	var was_dirty := dirty
	district = posmod(previous+amount,DISTRICTS)
	if newer_format or district==previous:
		return true
	dirty = true
	if save():
		return true
	# 只有布置和目标场地一起提交成功，才让界面切页。失败时原场地还可撤回和重试。
	district = previous
	dirty = was_dirty
	return false

func turn_page(delta:int) -> void:
	page = posmod(page+delta,page_count())
	dirty = true

func install(id:String,at:int) -> bool:
	if not available(id) or at<0 or at>=SLOT_COUNT or not maps[district][at].is_empty():
		return false
	var proposed:Array = maps[district].duplicate(true)
	proposed[at] = {"id":id,"turn":0}
	return _accept(proposed)

func shift(source:int,target:int) -> bool:
	if source==target or not has_toy(source) or target<0 or target>=SLOT_COUNT or not reserved_id(target).is_empty():
		return false
	var proposed:Array = maps[district].duplicate(true)
	proposed[source] = placed(target).duplicate()
	proposed[target] = placed(source).duplicate()
	return _accept(proposed)

func turn(i:int) -> bool:
	if not has_toy(i):
		return false
	var proposed:Array = maps[district].duplicate(true)
	proposed[i].turn = (int(proposed[i].turn)+1)%TURNS.size()
	return _accept(proposed)

func pack(i:int) -> bool:
	if not has_toy(i):
		return false
	var proposed:Array = maps[district].duplicate(true)
	proposed[i] = {}
	return _accept(proposed)

func _accept(proposed:Array) -> bool:
	if proposed==maps[district]:
		return false
	var stack:Array = undo_stack[district]
	stack.append(maps[district])
	if stack.size()>HISTORY:
		stack.pop_front()
	redo_stack[district].clear()
	maps[district] = proposed
	pending_edits = true
	dirty = true
	save()
	return true

func can_undo(redo:=false) -> bool:
	var src:Array = redo_stack[district] if redo else undo_stack[district]
	if src.is_empty():
		return false
	# 仅暂停会改变保留位置、朝向或归属的历史。其他玩具仍可正常撤回和重做。
	var current:Array = maps[district]
	var previous:Array = src[-1]
	for i in SLOT_COUNT:
		if current[i]!=previous[i] and (_reserved(current[i]) or _reserved(previous[i])):
			return false
	return true

func undo(redo:=false) -> bool:
	if not can_undo(redo):
		return false
	var src:Array = redo_stack[district] if redo else undo_stack[district]
	var dest:Array = undo_stack[district] if redo else redo_stack[district]
	dest.append(maps[district])
	maps[district] = src.pop_back()
	pending_edits = true
	dirty = true
	save()
	return true

func _blank() -> void:
	for i in DISTRICTS:
		var row := []
		for j in SLOT_COUNT:
			row.append({})
		maps.append(row)
		undo_stack.append([])
		redo_stack.append([])
	# 第一次来到小镇，房子和树已在等孩子。以后即便全部收起也尊重孩子留下的空地。
	maps[0][0] = {"id":START_IDS[1],"turn":0}
	maps[0][6] = {"id":START_IDS[0],"turn":0}

func _open() -> void:
	_blank()
	var best := {}
	var saw_invalid := false
	var repair := false
	for where in 2:
		for suffix in ["",".new"]:
			var path:String = _paths[where]+suffix
			var raw:Variant = _read_bytes(path)
			if raw==null:
				continue
			if not raw is PackedByteArray:
				saw_invalid = true
				continue
			_on_disk[path] = raw
			var candidate := _parse(raw,true)
			if candidate.is_empty():
				saw_invalid = true
				repair = repair or suffix.is_empty()
				continue
			if int(candidate.revision)>revision:
				revision = int(candidate.revision)
				best = candidate
				_index = where
				recovered = not suffix.is_empty()
	if not best.is_empty():
		maps = best.layouts
		district = clampi(int(best.get("district",0)),0,DISTRICTS-1)
		page = clampi(int(best.get("page",0)),0,page_count()-1)
		# 允许旧文件没有撤回记录，有缺损时仅放弃有缺损的历史，不丢当前作品。
		_restore_history(undo_stack,best.get("undo",[]))
		_restore_history(redo_stack,best.get("redo",[]))
		if best.get("known") is Array:
			for item in best.known:
				if item is String and cards.has(item) and not _known.has(item):
					_known.append(item)
	elif _on_disk.has(_paths[0]):
		# 只有损坏的主档时，保留原件，第一次主动编辑写到另一槽。
		_index = 0
	repair = repair or recovered
	recovered = recovered or saw_invalid
	# 新解锁的礼物直接翻到对应页。曾经摆过的场地与摆放位置保持不动。
	if _known.size()>0:
		for i in range(START_IDS.size(),count_available):
			if not order[i] in _known:
				cards[order[i]].fresh = true
				page = floori(i/float(PAGE_SIZE))
	else:
		page = 0
	dirty = repair or order.slice(0,count_available)!=_known
	_known = order.slice(0,count_available)
	if best.is_empty() and saw_invalid:
		# 没有可用历史时，仅在主动编辑后保存，不因进出页面覆盖原文件。
		dirty = false
	if newer_format:
		failed = true
		dirty = false

func _parse_row(row:Variant) -> bool:
	if not row is Array or row.size()!=SLOT_COUNT:
		return false
	for obj in row:
		if not obj is Dictionary:
			return false
		if obj.is_empty():
			continue
		if not obj.get("id") is String:
			return false
		if not cards.has(obj.id):
			# 课程目录暂缺整座岛时，已知的两档礼物仍保存在原位。
			var key:String = obj.id
			if key.get_extension() not in ["1","2"] or not Atlas.ATLAS[subject].has(key.get_basename()):
				return false
		if not _integer(obj.get("turn")) or obj.turn<0 or obj.turn>=TURNS.size():
			return false
		# JSON 的数字统一解成 float。转回整数后，重启前后的快照和编辑记录才能判等。
		obj.turn = int(obj.turn)
	return true

func _integer(value:Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and absf(float(value))<=1e12 and value==floorf(float(value))

func _restore_history(target:Array,records:Variant) -> void:
	if not records is Array or records.size()!=DISTRICTS:
		return
	for i in DISTRICTS:
		if records[i] is Array and records[i].size()<=HISTORY:
			for row in records[i]:
				if _parse_row(row):
					target[i].append(row)

func _read_bytes(path:String) -> Variant:
	# null 表示不存在。打不开、短读和超限都不能当成空位覆盖。
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null:
		return false
	var length := file.get_length()
	if length<0 or length>BYTE_LIMIT:
		file.close()
		return false
	var raw := file.get_buffer(length)
	var ok := file.get_error()==OK and raw.size()==length
	file.close()
	if not ok:
		return false
	return raw

func _parse(raw:PackedByteArray,opening:=false) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(raw.get_string_from_utf8())!=OK or not parser.data is Dictionary:
		return {}
	var parsed:Dictionary = parser.data
	if not parsed.get("subject") is String or not _integer(parsed.get("version",1)):
		return {}
	if parsed.subject!=subject:
		if opening:_foreign = true
		return {}
	if parsed.get("version",1)>VERSION:
		newer_format = true
		return {}
	if not _integer(parsed.get("revision")) or parsed.revision<=0:
		return {}
	if not parsed.get("layouts") is Array or parsed.layouts.size()!=DISTRICTS:
		return {}
	for row in parsed.layouts:
		if not _parse_row(row):
			return {}
	for key in ["district","page"]:
		if not _integer(parsed.get(key,0)):
			return {}
	return parsed

func _unchanged(confirmed_path:String="") -> bool:
	# 空间不足时可能在重试前换入了其他完整存档。即便修订号相同也不覆盖不同内容。
	conflict = _foreign
	for base in _paths:
		for suffix in ["",".new"]:
			var path:String = base+suffix
			if path==confirmed_path:
				continue
			var raw:Variant = _read_bytes(path)
			if raw is PackedByteArray:
				if not _on_disk.has(path) or raw!=_on_disk[path]:
					_parse(raw)
					conflict = true
			elif raw!=null or _on_disk.has(path):
				conflict = true
	return not conflict and not newer_format

func _write_part(path:String,payload:PackedByteArray) -> bool:
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f==null:
		return false
	var ok := f.store_buffer(payload)
	f.flush()
	ok = ok and f.get_error()==OK and f.get_length()==payload.size()
	f.close()
	return ok

func _publish(part:String,dest:String) -> bool:
	return DirAccess.rename_absolute(part,dest)==OK

func _matches(path:String,payload:PackedByteArray) -> bool:
	var readback:Variant = _read_bytes(path)
	return readback is PackedByteArray and readback==payload

func _discard_part(path:String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _encode() -> PackedByteArray:
	var record := {"version":VERSION,"revision":revision+1,"subject":subject,"district":district,
		"page":page,"layouts":maps,"known":_known,"undo":undo_stack,"redo":redo_stack}
	return JSON.stringify(record).to_utf8_buffer()

func _committed(slot:int,payload:PackedByteArray,more_changes:=false) -> void:
	_on_disk[_paths[slot]] = payload
	revision += 1
	_index = slot
	dirty = more_changes
	pending_edits = more_changes and pending_edits
	failed = false

func _resolve_write() -> bool:
	# 换名和回读同时报错时，不能确定文件是否已落地。用上次尝试的原文核对，
	# 不能拿孩子在等待期间又编辑过的布置去比较并误判为另一份存档。
	var next := 1-_index
	var dest:String = _paths[next]
	var current:Variant = _read_bytes(dest)
	if current is bool:
		return false
	if current is PackedByteArray and current==_unconfirmed:
		if not _unchanged(dest):
			return false
		_committed(next,_unconfirmed,_encode()!=_unconfirmed)
	_unconfirmed = PackedByteArray()
	return true

func save() -> bool:
	if newer_format:
		return false
	if not _unconfirmed.is_empty() and not _resolve_write():
		return false
	if not dirty or (revision==0 and recovered and not pending_edits):
		return true
	var retry := failed
	failed = true
	if _folder.is_empty() or DirAccess.make_dir_recursive_absolute(_folder)!=OK:
		return false
	var next := 1-_index
	var dest:String = _paths[next]
	# 旧版 .new 仍是可恢复的正式候选。新写入用 .part，换名失败或放弃后绝不自动恢复。
	var part := dest+".part"
	var payload := _encode()
	if payload.size()>BYTE_LIMIT or _parse(payload).is_empty():
		return false
	if retry and not _unchanged():
		return false
	if not _write_part(part,payload) or not _matches(part,payload) or not _unchanged():
		_discard_part(part)
		return false
	if not _publish(part,dest):
		_discard_part(part)
		var actual:Variant = _read_bytes(dest)
		if actual is bool:
			_unconfirmed = payload
			return false
		if not actual is PackedByteArray or actual!=payload:
			return false
	_committed(next,payload)
	return true
