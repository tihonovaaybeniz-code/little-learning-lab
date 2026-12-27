extends RefCounted
## 每位旅伴独立保存，海湾设置和每一件手绘作品各有两份轮换文件。
## 总表只在内存中按顺序重建，某一件画损坏不会遮住其他画，也不会把它的位置当空位。
const Sketch = preload("res://paint/voyage/sketch.gd")
const Lines = preload("res://paint/voyage/lines.gd")
const MAGIC := 0x53454131
const FORMAT := 1
const PROFILE := -1
const CAP := 192
const MAX_BYTES := 256*1024
const MAX_ORDER := 999999999
const SCHOOL := 8
var folder := ""
var known := {}
var locked := {}
var recovered := false
var inaccessible := false
var issue := ""
var order := 0
var _pending := {}
# 只保留最近几卷通过结构和笔迹检查的原始字节，不共享画册返回的可变字典。
var _checked := {}

func _init(path: String) -> void:
	folder=path
	refresh()

static func defaults() -> Dictionary:
	return {"place":0,"pearls":PackedInt32Array([0,0,0,0]),"teaching":true}

static func valid_meta(value) -> bool:
	if not value is Dictionary or value.size()!=3:return false
	if not value.get("place") is int or value.place<0 or value.place>=Lines.PLACES.size():return false
	if not value.get("teaching") is bool:return false
	if not value.get("pearls") is PackedInt32Array or value.pearls.size()!=Lines.PLACES.size():return false
	for n in value.pearls:
		if n<0 or n>7:return false
	return true

static func valid(value, slot: int) -> bool:
	if not value is Dictionary or value.size()!=4:return false
	if not value.get("id") is int or value.id!=slot or slot<PROFILE or slot>=CAP:return false
	if not value.get("revision") is int or value.revision<1 or value.revision>MAX_ORDER:return false
	if not value.get("order") is int or value.order<value.revision or value.order>MAX_ORDER:return false
	var data=value.get("data")
	if slot==PROFILE:return valid_meta(data)
	if not data is Dictionary or data.size()!=3 or not data.get("bottle") is bool:return false
	if not data.get("water") is int or data.water<0 or data.water>value.order:return false
	return Sketch.valid(data.get("work"))

func path_at(slot: int, bank: int) -> String:
	var id := "water" if slot==PROFILE else ("draw-%03d"%slot)
	return folder.path_join(id+("-a.bay" if bank==0 else "-b.bay"))

func _read(path: String, slot: int) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<8 or file.get_32()!=MAGIC:return {}
	var version := file.get_32()
	# 新版卷即使跟在旧卷旁边也要保护，不能按一份空白旧画处理。
	if version>FORMAT:return {"future":true}
	if version!=FORMAT or file.get_length()<16 or file.get_length()>MAX_BYTES+16:return {}
	var n := file.get_32()
	var stamp := file.get_32()
	if n<1 or file.get_length()!=n+16:return {}
	var bytes := file.get_buffer(n)
	file.close()
	if bytes.size()!=n:return {}
	# 仍逐次打开文件并检查版本和长度。即便校验值相同，只要字节不同就重新核对全部字段。
	var key := [slot,stamp]
	if _checked.get(key)==bytes:return {"value":bytes_to_var(bytes),"stamp":stamp}
	if hash(bytes)!=stamp:return {}
	var value=bytes_to_var(bytes)
	if not valid(value,slot):return {}
	_checked[key]=bytes
	if _checked.size()>SCHOOL+4:_checked.erase(_checked.keys()[0])
	return {"value":value,"stamp":stamp}

func _latest(slot: int) -> Dictionary:
	var newest := {}
	var lost := false
	var future := false
	var same := false
	for bank in 2:
		var base := path_at(slot,bank)
		for path in [base,base+".part"]:
			if not FileAccess.file_exists(path):continue
			var probe := _read(path,slot)
			if probe.is_empty():
				lost=true
				continue
			if probe.has("future"):
				future=true
				continue
			var item: Dictionary=probe.value
			if newest.is_empty() or item.revision>newest.value.revision:
				newest={"value":item,"stamp":probe.stamp,"bank":bank,"path":path}
				same=false
			elif item.revision==newest.value.revision and item!=newest.value:
				same=true
	if future or same or (newest.is_empty() and lost):return {"blocked":true}
	if not newest.is_empty():newest.recovered=lost or newest.path.ends_with(".part")
	return newest

func _remember(slot: int, candidate: Dictionary) -> void:
	var item: Dictionary=candidate.value
	var meta := {"revision":item.revision,"order":item.order,"bank":candidate.bank,
		"path":candidate.path,"stamp":candidate.stamp}
	if slot>=0:
		meta.kind=item.data.work.kind
		meta.water=item.data.water
		meta.bottle=item.data.bottle
	known[slot]=meta
	order=maxi(order,item.order)
	if candidate.get("recovered",false):recovered=true

func refresh() -> void:
	known.clear()
	locked.clear()
	inaccessible=false
	recovered=false
	order=0
	issue=""
	if folder.is_empty() or not folder.is_absolute_path() or FileAccess.file_exists(folder):
		inaccessible=true
		return
	if not DirAccess.dir_exists_absolute(folder):return
	var dir := DirAccess.open(folder)
	if dir==null:
		inaccessible=true
		return
	var names := {}
	for name in dir.get_files():names[name]=true
	for i in range(PROFILE,CAP):
		var a := path_at(i,0).get_file()
		var b := path_at(i,1).get_file()
		if not names.has(a) and not names.has(b) and not names.has(a+".part") and not names.has(b+".part"):continue
		var current := _latest(i)
		if current.is_empty() or current.has("blocked"):
			locked[i]=true
			continue
		_remember(i,current)

func list(bottles: bool = false, swimming: bool = false) -> Array:
	var ids := []
	for i in known:
		if i==PROFILE or known[i].bottle!=bottles:continue
		if swimming and known[i].water==0:continue
		ids.append(i)
	var key := "water" if swimming else "order"
	ids.sort_custom(func(a,b):
		if known[a][key]==known[b][key]:return a>b
		return known[a][key]>known[b][key])
	if swimming and ids.size()>SCHOOL:ids.resize(SCHOOL)
	return ids

func available() -> int:
	if inaccessible:return -1
	for i in CAP:
		if not known.has(i) and not locked.has(i):return i
	return -1

func get_data(slot: int) -> Dictionary:
	if not known.has(slot):return {}
	var memo: Dictionary=known[slot]
	var probe := _read(memo.path,slot)
	if not probe.has("value") or probe.stamp!=memo.stamp or probe.value.revision!=memo.revision:return {}
	return probe.value.data

func matches(slot: int, expected: Dictionary = {}) -> bool:
	if locked.has(slot) or inaccessible:return false
	var current := _latest(slot)
	if current.has("blocked"):return false
	if not known.has(slot):return current.is_empty()
	if current.is_empty():return false
	var memo: Dictionary=known[slot]
	if memo.revision!=current.value.revision or memo.order!=current.value.order or memo.stamp!=current.stamp:return false
	if expected.is_empty():return true
	# 最近卷就是原来的路径时，本轮已经读到原作。不重复打开第三次。
	var data: Dictionary=current.value.data if current.path==memo.path else get_data(slot)
	return data.get("work")==expected

func _replace(temp: String, path: String) -> bool:
	return DirAccess.rename_absolute(temp,path)==OK

func _write(path: String, value: Dictionary) -> bool:
	if not DirAccess.dir_exists_absolute(folder) and DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var temp := path+".part"
	var raw := var_to_bytes(value)
	if raw.is_empty() or raw.size()>MAX_BYTES:return false
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_32(MAGIC)
	file.store_32(FORMAT)
	file.store_32(raw.size())
	file.store_32(hash(raw))
	file.store_buffer(raw)
	file.flush()
	var ok := file.get_error()==OK and file.get_length()==16+raw.size()
	file.close()
	# 仅移除本次失败的临时卷。原卷和已通过校验的最近临时卷都在另一个槽。
	if not ok or _read(temp,value.id).get("value")!=value or not _replace(temp,path):
		if FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
		return false
	return true

func _put(slot: int, data: Dictionary) -> bool:
	issue="write"
	if slot<PROFILE or slot>=CAP or order>=MAX_ORDER:return false
	if inaccessible:refresh()
	if _pending.has(slot):
		# 原子更名已经成功，若恰好在最终回读时中断，重试只接受上次写出的那份。
		var probe := _latest(slot)
		if probe.get("value")==_pending[slot]:
			_remember(slot,probe)
		_pending.erase(slot)
	if not matches(slot):
		issue="protected"
		return false
	var old: Dictionary=known.get(slot,{})
	var bank := 1 if old.get("bank",-1)==0 else 0
	var value := {"id":slot,"revision":int(old.get("revision",0))+1,"order":order+1,"data":data}
	if not valid(value,slot):return false
	var path := path_at(slot,bank)
	if not _write(path,value):return false
	var check := _read(path,slot)
	if check.get("value")!=value:
		_pending[slot]=value
		return false
	check.bank=bank
	check.path=path
	_remember(slot,check)
	issue=""
	return true

func settings(meta: Dictionary) -> bool:
	return _put(PROFILE,meta)

func keep(slot: int, work: Dictionary, launch: bool = false) -> int:
	var next := slot
	if inaccessible:refresh()
	if next==-1:
		next=available()
		if next<0:
			issue="blocked" if inaccessible else "full"
			return -1
	elif not known.has(slot) or slot<0 or known[slot].bottle:
		issue="protected"
		return -1
	var water := int(known[slot].water) if slot>=0 else 0
	var item := {"work":work,"bottle":false,"water":order+1 if launch else water}
	return next if _put(next,item) else -1

func move(slot: int, to_bottle: bool, expected: Dictionary) -> bool:
	issue="protected"
	if slot<0 or not known.has(slot):return false
	var entry := get_data(slot)
	if entry.is_empty() or entry.bottle==to_bottle or entry.work!=expected:return false
	entry.bottle=to_bottle
	return _put(slot,entry)
