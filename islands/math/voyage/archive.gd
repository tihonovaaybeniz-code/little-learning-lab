extends RefCounted
## 旅伴自己的小巴行车簿。完成记录保留实际行驶路线，收藏保留独立副本。
const Ride=preload("res://math/voyage/ride.gd")
const Routes=preload("res://math/voyage/routes.gd")
const EDITION:=1
const RECENT:=12
const STARS:=18
const MAX_BYTES:=192*1024
const TOP_REV:=2147483646
var records:={}
var completed:={}
var recent:=[]
var favorites:=[]
var active:=0
var course:=0
var paint:=0
var folder:=""
var last_slot:=-1
var rev:=0
var recovered:=false
var read_only:=false
var bad_original:=false
var dirty:=false
var failed:=false
var discarded:=false
var countdown:=0.0

func room(id:int):
	if not records.has(id):records[id]=Ride.new(Routes.make(id))
	return records[id]

func select(id:int) -> void:
	if id==active:return
	active=id
	if active<Routes.COUNT:course=active
	touch()

func restart(id:int) -> void:
	var next:=(int(room(id).road.round)+1)%16 if id>=Routes.COUNT else 0
	records[id]=Ride.new(Routes.make(id,next))
	touch()

func colors() -> Array:
	var list:=[0]
	for world in Routes.DISTRICTS:
		for stage in 6:
			if completed.has(world*6+stage):
				list.append(world+1)
				break
	return list

func repaint() -> int:
	var available:=colors()
	if available.size()<2:return -1
	paint=available[(available.find(paint)+1)%available.size()]
	touch()
	return paint

static func same(a:Dictionary,b:Dictionary) -> bool:
	return a.id==b.id and a.round==b.round and a.path==b.path

func photo(source) -> Dictionary:
	var item:Dictionary=source.clip()
	item.paint=paint
	return item

# 同一次行驶持续延伸时只更新第一条。重新出发、换地方和不同走法都可以回看。
func log_ride(source) -> bool:
	touch()
	if source.path.is_empty():return false
	var item:=photo(source)
	if not recent.is_empty() and recent.front().id==item.id and recent.front().round==item.round:
		var prefix:String=recent.front().path
		if item.path.begins_with(prefix):recent.pop_front()
	for k in recent.size():
		if same(recent[k],item):
			recent.remove_at(k)
			break
	recent.push_front(item)
	if recent.size()>RECENT:recent.pop_back()
	if not source.finished() or completed.has(item.id):return false
	var fresh:=not colors().has(int(source.road.world)+1)
	completed[item.id]=source.clip()
	return fresh

func has_star(item:Dictionary) -> bool:
	for entry in favorites:
		if same(entry,item):return true
	return false

# 先写盘再反馈“收藏成功”。失败只撤销本次收藏动作，行车进度仍可留在原地重试。
func _edit(values:Array) -> bool:
	var was_dirty:=dirty
	var previous:=favorites
	favorites=values
	touch()
	if save():return true
	favorites=previous
	dirty=was_dirty
	return false

func add_star(item:Dictionary) -> String:
	if item.path.is_empty():return "little"
	if has_star(item):return "known"
	if favorites.size()>=STARS:return "full"
	var next:=favorites.duplicate()
	next.push_front(item.duplicate())
	return "starred" if _edit(next) else ""

func remove_star(index:int) -> bool:
	if index<0 or index>=favorites.size():return false
	var next:=favorites.duplicate()
	next.remove_at(index)
	return _edit(next)

func touch() -> void:
	dirty=true
	countdown=.46

func _encode() -> Dictionary:
	var snapshots:=[]
	for run in records.values():snapshots.append(run.record())
	return {"edition":EDITION,"rev":rev+1,"active":active,"course":course,"paint":paint,
		"rides":snapshots,"completed":completed.values(),"recent":recent,"favorites":favorites}

func _verified(data,clip:bool):
	if not Ride.valid_header(data):return null
	var state:=Ride.new(Routes.make(int(data.id),int(data.round)))
	return state if state.restore(data,clip) else null

func _clips(data,limit:int,allowed:Array):
	if not data is Array or data.size()>limit:return null
	var result:=[]
	for value in data:
		var run=_verified(value,true)
		if run==null or not Ride.whole(value.get("paint"),0,Routes.DISTRICTS) or int(value.paint) not in allowed:return null
		var item:Dictionary=run.clip()
		item.paint=int(value.paint)
		for previous in result:
			if same(previous,item):return null
		result.append(item)
	return result

# 每一卷完全验证后才替换内存。若最新一卷只有部分可读，不拼接两卷中的旅程。
func _decode(data:Dictionary) -> bool:
	if not Ride.whole(data.get("active"),0,Routes.ALL-1) or not Ride.whole(data.get("course"),0,Routes.COUNT-1):return false
	if data.active<Routes.COUNT and data.active!=data.course:return false
	if not data.get("completed") is Array or data.completed.size()>Routes.COUNT:return false
	if not data.get("rides") is Array or data.rides.size()>Routes.ALL:return false
	var sessions:={}
	var stamps:={}
	var allowed:=[0]
	for clip in data.completed:
		var trip=_verified(clip,true)
		if trip==null or not trip.finished() or stamps.has(trip.road.id):return false
		stamps[trip.road.id]=trip.clip()
		allowed.append(trip.road.world+1)
	if not Ride.whole(data.get("paint"),0,Routes.DISTRICTS) or int(data.paint) not in allowed:return false
	for raw in data.rides:
		var trip=_verified(raw,false)
		if trip==null or sessions.has(trip.road.id):return false
		if trip.finished() and not stamps.has(trip.road.id):return false
		sessions[trip.road.id]=trip
	var last=_clips(data.get("recent"),RECENT,allowed)
	if last==null:return false
	var stars=_clips(data.get("favorites"),STARS,allowed)
	if stars==null:return false
	records=sessions
	completed=stamps
	recent=last
	favorites=stars
	active=int(data.active)
	course=int(data.course)
	paint=int(data.paint)
	rev=int(data.rev)
	return true

func path(slot:int) -> String:
	return folder.path_join("shuttle_"+str(slot)+".json")

func open(root:String) -> void:
	folder=root
	var damaged:=false
	var sources:=[]
	for slot in 2:
		for suffix in ["",".writing"]:
			var filename:String=path(slot)+suffix
			if not FileAccess.file_exists(filename):continue
			var file:=FileAccess.open(filename,FileAccess.READ)
			if file==null or file.get_length()>MAX_BYTES:
				damaged=true
				if file!=null:file.close()
				continue
			var raw:=file.get_as_text()
			file.close()
			var parser:=JSON.new()
			if parser.parse(raw)!=OK or not parser.data is Dictionary:
				damaged=true
				continue
			var body:Dictionary=parser.data
			var edition=body.get("edition")
			if (edition is int or edition is float) and edition>EDITION:
				read_only=true
				continue
			if not Ride.whole(edition,EDITION,EDITION) or not Ride.whole(body.get("rev"),1,TOP_REV):
				damaged=true
				continue
			sources.append({"slot":slot,"temp":suffix!="","body":body})
	sources.sort_custom(func(a,b):
		if a.body.rev!=b.body.rev:return a.body.rev>b.body.rev
		return not a.temp and b.temp)
	for source in sources:
		if _decode(source.body):
			last_slot=source.slot
			recovered=damaged or source.temp
			return
		damaged=true
	# 没有一卷可信时不覆盖任何原件。可继续玩，退出时由主控提供重试和放弃。
	bad_original=damaged
	read_only=read_only or damaged

func _write(slot:int,body:String) -> bool:
	var final:=path(slot)
	var temp:=final+".writing"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_string(body)
	file.flush()
	var status:=file.get_error()
	file.close()
	if status!=OK or FileAccess.get_file_as_string(temp)!=body:
		DirAccess.remove_absolute(temp)
		return false
	if DirAccess.rename_absolute(temp,final)==OK:return true
	DirAccess.remove_absolute(temp)
	return false

func _commit() -> bool:
	if read_only or folder.is_empty() or rev>=TOP_REV:return false
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var body:=JSON.stringify(_encode())
	if body.length()>MAX_BYTES:return false
	var slot:=1 if last_slot==0 else 0
	if not _write(slot,body):return false
	# 首次成功时，两格都为空则保留同版后备卷。此后的保存永远只轮换一格。
	if rev==0 and not FileAccess.file_exists(path(1)) and not FileAccess.file_exists(path(1)+".writing"):
		_write(1,body)
	last_slot=slot
	rev+=1
	dirty=false
	return true

func save() -> bool:
	if discarded or not dirty:return true
	failed=not _commit()
	countdown=7.0 if failed else 0.0
	return not failed

func tick(dt:float) -> bool:
	if discarded or not dirty:return true
	countdown-=dt
	return countdown>0 or save()
