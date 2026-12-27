extends RefCounted
## 设备台账只保存搭法和选择，不保存小球半途的浮点位置。回看从同一套轨道和球序重新计算。
const Kit=preload("res://math/marble/catalog.gd")
const Track=preload("res://math/marble/track.gd")
const Storage=preload("res://math/storage.gd")
const VERSION:=1
const TURN:=5
const ERASE:=6
const LIMIT:=32
var plans:=Kit.plans()
var pages:Array=[]
var active:=0
var last:=[0,0,0,0,0]
var path:=""
var rev:=0
var saved:=true
var recovered:=false
var read_only:=false
var storage:=Storage.new()
var stored:Dictionary={}

func _init() -> void:
	for card in plans:
		pages.append({"grid":card.seed.duplicate(),"guess":-1,"queue":0,"done":false,"tested":false,"past":[],"next":[]})

func current() -> Dictionary:return plans[active]
func page() -> Dictionary:return pages[active]
func group() -> int:return current().group
func layout() -> Array:return page().grid
func colors() -> Array:return Kit.QUEUES[page().queue] if group()==Kit.FREE else current().balls
func can_edit(i:int) -> bool:return i in current().editable
func can_start() -> bool:return group()!=Kit.GUESS or page().guess>=0
func empty() -> bool:return layout()==current().seed and page().guess==-1 and page().queue==0

func opening() -> String:
	# 重新进入已经接通的装置时，不再提示孩子拆改刚搭好的第一块。
	if group()!=Kit.GUESS and Track.matches(current(),Track.walk(layout(),colors()),page().guess):return "launch"
	var n:int=current().index
	match group():
		Kit.REPAIR:
			if n==0:return "first"
			if n==1:return "bend"
			return "repair"
		Kit.GUESS:return "predicted" if page().guess>=0 else "predict"
		Kit.DIVIDE:return "first_switch" if n==1 else "split"
		Kit.COLOR:return "combine" if n==5 else "sort"
	return "free"

func target(which:int,shift:int=0) -> int:
	if which<0 or which>=last.size():return -1
	return Kit.group_base(which)+posmod(last[which]+shift,Kit.GROUP_SIZES[which])

func select(which:int,shift:int=0) -> void:
	var dest:=target(which,shift)
	if dest>=0 and (read_only or save(dest)):visit(dest)

func _remember() -> void:
	stored=page().duplicate(true)

func discard() -> void:
	if saved or read_only or stored.is_empty():return
	pages[active]=stored.duplicate(true)
	saved=true

# 只有保存候选记录成功后才更换当前台。复制也只向空台增加一次可撤销操作。
func visit(dest:int,copy:bool=false) -> void:
	var copied:=_copy_record() if copy else []
	active=dest
	last[group()]=current().index
	if copy:
		var before:=_snapshot()
		page().grid=copied[0]
		page().queue=copied[2]
		_changed(before,false)
	_remember()

func _snapshot() -> Array:
	return [layout().duplicate(),page().guess,page().queue,page().tested]

func _changed(before:Array,persist:bool=true) -> bool:
	if before[0]==layout() and before[1]==page().guess and before[2]==page().queue:return false
	var item:=page()
	item.past.append(before)
	if item.past.size()>LIMIT:item.past.pop_front()
	item.next.clear()
	item.tested=false
	if persist:save()
	return true

func undo(redo:bool=false) -> bool:
	var item:=page()
	var from:Array=item.next if redo else item.past
	var to:Array=item.past if redo else item.next
	if from.is_empty():return false
	to.append(_snapshot())
	var data:Array=from.pop_back()
	item.grid=data[0]
	item.guess=data[1]
	item.queue=data[2]
	item.tested=data[3]
	save()
	return true

func reset() -> bool:
	var before:=_snapshot()
	var item:=page()
	item.grid=current().seed.duplicate()
	item.guess=-1
	item.queue=0
	return _changed(before)

func predict(column:int) -> bool:
	if group()!=Kit.GUESS or column<0 or column>=Kit.COLS:return false
	var before:=_snapshot()
	page().guess=column
	return _changed(before)

func new_queue() -> bool:
	if group()!=Kit.FREE:return false
	var before:=_snapshot()
	page().queue=page().queue+1 if page().queue<Kit.DIRECT_QUEUES-1 else 0
	return _changed(before)

func install(i:int,tool:int) -> bool:
	if not can_edit(i):return false
	var before:=_snapshot()
	var grid:=layout()
	var old:int=grid[i]
	if tool==ERASE:grid[i]=0
	elif tool==TURN:
		if old==0:return false
		var input:=Track.intake_at(grid,colors(),i)
		if Kit.kind(old)>=Kit.SWITCH and input!=Kit.entry(old):
			grid[i]=Kit.piece(Kit.kind(old),input,Kit.exit_for(old,0,0))
		else:grid[i]=Kit.flip(old)
	elif tool in current().tools:
		var into:=Track.intake_at(grid,colors(),i)
		grid[i]=Kit.piece(tool,into)
		if Kit.kind(old)==tool and Kit.entry(old)==into:grid[i]=Kit.flip(old)
	else:return false
	return _changed(before)

func move_piece(origin:int,target:int) -> bool:
	if not can_edit(origin) or not can_edit(target) or origin==target or layout()[origin]==0:return false
	var before:=_snapshot()
	var grid:=layout()
	var old:int=grid[target]
	grid[target]=grid[origin]
	grid[origin]=old
	return _changed(before)

func observe(route:Dictionary) -> bool:
	var ok:=Track.matches(current(),route,page().guess)
	if ok and group()!=Kit.FREE:page().done=true
	page().tested=true
	save()
	return ok

func completed(group_id:int) -> int:
	var count:=0
	for i in Kit.GROUP_SIZES[group_id]:
		if pages[Kit.group_base(group_id)+i].done:count+=1
	return count

# 把装置送到空的工作台。保留原题、原工作台、用户撤销后尚能重做的内容。
func free_target() -> int:
	if group()==Kit.FREE:return -1
	for i in Kit.GROUP_SIZES[Kit.FREE]:
		var dest:Dictionary=pages[Kit.group_base(Kit.FREE)+i]
		if dest.grid.count(0)==Kit.SIZE and dest.next.is_empty():
			return Kit.group_base(Kit.FREE)+i
	return -1

func _copy_record() -> Array:
	return [layout().duplicate(),-1,maxi(0,Kit.QUEUES.find(colors())),false,false]

func copy_to_free() -> bool:
	var dest:=free_target()
	if dest<0 or read_only or not save(dest,true):return false
	visit(dest,true)
	return true

func _recommend(i:int,code:int) -> Dictionary:
	var old:int=layout()[i]
	var tool:=TURN if Kit.kind(old)==Kit.kind(code) else Kit.kind(code)
	return {"action":"tool","tool":tool,"cell":i}

# 一次只给一处提示。先检查孩子自己的路线，任何满足落点与数量要求的答案都通过。
# 未接通时从上游找第一处不同；前缀正确时，下一块的入口方向由现有通道唯一确定。
func advice() -> Dictionary:
	var card:=current()
	var live:=Track.walk(layout(),colors())
	if group()==Kit.GUESS:
		if page().guess<0 or (page().tested and page().guess!=live.traces[0].cup):
			return {"action":"cup","cup":live.traces[0].cup}
		return {"action":"start"}
	if Track.matches(card,live,page().guess):return {"action":"start"}
	if group()==Kit.FREE:
		var i:int=live.issue
		if i>=0:
			var stopped:Dictionary=live.traces.back()
			var into:int=stopped.intake
			# 两条分路可能从不同入口重新汇到一格。来回翻转这一格会让两颗球交替卡住，
			# 因此先找上游的分岔，提示用一段普通轨道沿已接通的那一支走。
			for j in live.traces.size()-1:
				var prior:Dictionary=live.traces[j]
				var conflict:=false
				for step in prior.steps:
					if step.k==i and step.entry!=into:conflict=true
				if not conflict:continue
				for now in stopped.steps:
					for earlier in prior.steps:
						if now.k==earlier.k and earlier.out!=now.out:
							return _recommend(now.k,Kit.lane(earlier.entry,earlier.out))
			return _recommend(i,Kit.lane(into,Kit.SOUTH))
	else:
		var answer:=Track.walk(card.answer,colors())
		for trace in answer.traces:
			for step in trace.steps:
				var i:int=step.k
				if layout()[i]!=card.answer[i]:return _recommend(i,card.answer[i])
	return {"action":"start"}

func save(dest:int=-1,copy:bool=false) -> bool:
	if path=="":return true
	var packed:={}
	for i in pages.size():
		var state:Dictionary=pages[i]
		packed[plans[i].id]=[state.grid,state.guess,state.queue,state.tested,state.done]
	var index:=active if dest<0 else dest
	var nav:=last.duplicate()
	nav[plans[index].group]=plans[index].index
	if copy:packed[plans[index].id]=_copy_record()
	if read_only or not storage.write(path,{"format":VERSION,"rev":rev+1,"active":index,"last":nav,"items":packed}):
		if dest<0:saved=false
		return false
	saved=true
	rev+=1
	_remember()
	return true

func _whole(n,low:int,high:int) -> bool:
	return (n is int or n is float) and n>=low and n<=high and n==int(n)

func _load_record(data:Dictionary) -> bool:
	if not _whole(data.get("format"),VERSION,VERSION) or not _whole(data.get("active"),0,plans.size()-1):return false
	if not data.get("items") is Dictionary or not data.get("last") is Array or data.last.size()!=last.size():return false
	var restored:=[]
	var nav:=[]
	for g in last.size():
		if not _whole(data.last[g],0,Kit.GROUP_SIZES[g]-1):return false
		nav.append(int(data.last[g]))
	for card in plans:
		var row=data.items.get(card.id)
		if not row is Array or row.size()!=5 or not row[0] is Array or row[0].size()!=Kit.SIZE:return false
		if not _whole(row[1],-1,Kit.COLS-1 if card.group==Kit.GUESS else -1):return false
		if not _whole(row[2],0,Kit.QUEUES.size()-1 if card.group==Kit.FREE else 0):return false
		if not row[3] is bool or not row[4] is bool:return false
		var grid:=[]
		for k in Kit.SIZE:
			if not _whole(row[0][k],0,12):return false
			var code:=int(row[0][k])
			if k in card.editable:
				if code!=0 and Kit.kind(code) not in card.tools:return false
			elif code!=card.seed[k]:return false
			grid.append(code)
		restored.append({"grid":grid,"guess":int(row[1]),"queue":int(row[2]),"tested":row[3],"done":row[4],"past":[],"next":[]})
	pages=restored
	active=int(data.active)
	last=nav
	last[group()]=current().index
	rev=int(data.rev)
	return true

func open(folder:String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	path=folder+"/marble.json"
	for data in storage.candidates(path,VERSION):
		if int(data.rev)>rev and _load_record(data):storage.accept(data)
	read_only=storage.read_only
	recovered=storage.recovered or (FileAccess.file_exists(path) and rev==0)
	_remember()
