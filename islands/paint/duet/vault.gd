extends RefCounted
## 一座岛各自一排灯位。只有最新的一盏可以续画，灯架只展示已合窗的版本。
## 每件作品独立轮换两卷；将来版本、同修订冲突和损坏孤卷均占位，不当作新窗覆盖。
const Glass = preload("res://paint/duet/glass.gd")
const MAGIC := 0x4C554D31
const VERSION := 1
const MAX_SIZE := 320*1024
const LIMIT := 24
const MAX_REV := 999999999
var folder: String
var world: int
var known := {}
var protected := {}
var recovered := false
var blocked := false
var issue := ""
var _retry := {}

func _init(path: String, island: int) -> void:
	folder=path
	world=island
	refresh()

func path_at(slot: int, bank: int) -> String:
	return folder.path_join("lamp-%02d-%02d-%d.lum"%[world,slot,bank])

func valid(value, slot: int) -> bool:
	if not value is Dictionary or value.size()!=6 or not Glass.number(slot,0,LIMIT-1):return false
	if not Glass.number(value.get("world"),world,world) or not Glass.number(value.get("slot"),slot,slot):return false
	if not Glass.number(value.get("rev"),1,MAX_REV) or not value.get("lit") is bool:return false
	if not Glass.valid(value.get("work"),world) or not value.get("kept") is Dictionary:return false
	if value.lit:return Glass.ready(value.work) and value.kept.is_empty()
	return value.kept.is_empty() or (Glass.valid(value.kept,world) and Glass.ready(value.kept))

func _read(path: String, slot: int) -> Dictionary:
	var f := FileAccess.open(path,FileAccess.READ)
	if f==null:return {"locked":true}
	if f.get_length()<8 or f.get_32()!=MAGIC:return {}
	var version := f.get_32()
	if version>VERSION:return {"locked":true}
	if version!=VERSION or f.get_length()<16 or f.get_length()>MAX_SIZE+16:return {}
	var n := f.get_32()
	var checksum := f.get_32()
	if n<1 or n+16!=f.get_length():return {}
	var raw := f.get_buffer(n)
	f.close()
	if raw.size()!=n or hash(raw)!=checksum:return {}
	var value=bytes_to_var(raw)
	if not valid(value,slot):return {}
	return {"value":value,"sum":checksum}

func _best(slot: int) -> Dictionary:
	var newest := {}
	var lost := false
	var conflict := false
	for bank in 2:
		var base := path_at(slot,bank)
		for file in [base,base+".part"]:
			if DirAccess.dir_exists_absolute(file):return {"locked":true}
			if not FileAccess.file_exists(file):continue
			var probe := _read(file,slot)
			if probe.has("locked"):return probe
			if probe.is_empty():
				lost=true
				continue
			if newest.is_empty() or probe.value.rev>newest.value.rev:
				newest=probe
				newest.bank=bank
				newest.file=file
				conflict=false
			elif probe.value.rev==newest.value.rev and probe.value!=newest.value:
				conflict=true
	if conflict or (newest.is_empty() and lost):return {"locked":true}
	if not newest.is_empty():newest.rescued=lost or newest.file.ends_with(".part")
	return newest

func _remember(slot: int, probe: Dictionary) -> void:
	var record: Dictionary=probe.value
	known[slot]={"rev":record.rev,"bank":probe.bank,"sum":probe.sum,"file":probe.file,
		"shown":record.lit or not record.kept.is_empty()}
	if probe.get("rescued",false):recovered=true

func refresh() -> void:
	known.clear()
	protected.clear()
	recovered=false
	blocked=folder.is_empty() or not folder.is_absolute_path() or FileAccess.file_exists(folder)
	if blocked or not DirAccess.dir_exists_absolute(folder):return
	var dir := DirAccess.open(folder)
	if dir==null:
		blocked=true
		return
	var occupied := {}
	dir.include_hidden=true
	for name in dir.get_files():occupied[name]=true
	for name in dir.get_directories():occupied[name]=true
	for id in LIMIT:
		var a := path_at(id,0).get_file()
		var b := path_at(id,1).get_file()
		if not (occupied.has(a) or occupied.has(b) or occupied.has(a+".part") or occupied.has(b+".part")):continue
		var probe := _best(id)
		if probe.is_empty() or probe.has("locked"):protected[id]=true
		else:_remember(id,probe)

func last() -> int:
	# 只向后取新灯位。旧灯位出现缺口也不回填，重启后永远能找到手上这一盏。
	var id := -1
	for k in known:id=maxi(id,k)
	for k in protected:id=maxi(id,k)
	return id

func shelf() -> Array:
	var result := []
	for id in range(LIMIT-1,-1,-1):
		if known.has(id) and known[id].shown:result.append(id)
	return result

func load_piece(id: int) -> Dictionary:
	if not known.has(id):return {}
	var old: Dictionary=known[id]
	var candidate := _read(old.file,id)
	if candidate.get("sum",-1)!=old.sum or candidate.value.rev!=old.rev:return {}
	return candidate.value

func matches(id: int) -> bool:
	if blocked or protected.has(id):return false
	var recent := _best(id)
	if not known.has(id):return recent.is_empty()
	if not recent.has("value"):return false
	return recent.value.rev==known[id].rev and recent.sum==known[id].sum

func _rename(a: String, b: String) -> bool:
	return DirAccess.rename_absolute(a,b)==OK

func _put(path: String, value: Dictionary) -> bool:
	var raw := var_to_bytes(value)
	if raw.is_empty() or raw.size()>MAX_SIZE:return false
	var temp := path+".part"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return false
	f.store_32(MAGIC)
	f.store_32(VERSION)
	f.store_32(raw.size())
	f.store_32(hash(raw))
	f.store_buffer(raw)
	f.flush()
	var ok := f.get_error()==OK and f.get_length()==raw.size()+16
	f.close()
	# 一次失败只清理本次写的临时卷，最近有效卷在另一侧。
	if not ok or _read(temp,value.slot).get("value")!=value or not _rename(temp,path):
		if FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
		return false
	return true

func save(id: int, work: Dictionary, lit: bool, kept: Dictionary) -> bool:
	issue="write"
	if blocked:
		# 目录恢复时先检查此前不可见的数据，绝不能把刚出现的存档认作本局的底稿。
		if folder.is_empty() or not folder.is_absolute_path() or FileAccess.file_exists(folder):return false
		if DirAccess.dir_exists_absolute(folder):
			var dir := DirAccess.open(folder)
			if dir==null:return false
			for name in dir.get_files():
				if name.begins_with("lamp-%02d-"%world):
					issue="protected"
					return false
		blocked=false
	if id>=LIMIT:
		issue="full"
		return false
	if id<0:return false
	# 更名后恰巧回读失败，重试先认领相同的一卷，不能把上一笔误报成外部改动。
	if _retry.has(id):
		var trial := _best(id)
		if trial.get("value")==_retry[id]:_remember(id,trial)
		_retry.erase(id)
	if not matches(id) or id<last():
		issue="protected"
		return false
	var old: Dictionary=known.get(id,{})
	var bank := 1 if old.get("bank",-1)==0 else 0
	var value := {"world":world,"slot":id,"rev":int(old.get("rev",0))+1,
		"lit":lit,"work":work,"kept":kept}
	if not valid(value,id):return false
	if not DirAccess.dir_exists_absolute(folder) and DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var target := path_at(id,bank)
	if not _put(target,value):return false
	var confirm := _read(target,id)
	if confirm.get("value")!=value:
		_retry[id]=value.duplicate(true)
		return false
	confirm.bank=bank
	confirm.file=target
	_remember(id,confirm)
	# 首笔若已直接点亮，尚无上一版可恢复。仅在另一卷完全空白时补一份相同的首卷。
	# 首卷已完整回读，备用卷失败不妨碍当前会话，下一次保存仍轮换到空槽。
	if old.is_empty() and bank==0:
		var spare := path_at(id,1)
		if not FileAccess.file_exists(spare) and not FileAccess.file_exists(spare+".part"):
			_put(spare,value)
	issue=""
	return true
