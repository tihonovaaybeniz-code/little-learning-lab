extends RefCounted
## 一辆车只有一份上下车规则。实车、预排、放映和求助都用同一个路口转移。
const Routes=preload("res://math/voyage/routes.gd")
const SLOTS:=7
const PATH_LIMIT:=640
const EMPTY:=-1
var road:Dictionary
var car:Dictionary
var history:=[]
var path:=""
var tape:=[]
var coding:=false
var question:={}
var lights:=0

func _init(map:Dictionary) -> void:
	road=map
	coding=not road.free and road.id>=6
	var seats:=[]
	seats.resize(road.capacity)
	seats.fill(EMPTY)
	car={"at":road.start,"head":road.facing,"took":0,"sent":0,"open":road.bell<0,"seats":seats}
	for i in road.groups.size():
		if road.groups[i].at<0:_fill(car,i)

func _fill(frame:Dictionary,team:int) -> int:
	var assigned:=0
	for n in road.groups[team].size:
		var k:int=frame.seats.find(EMPTY)
		assert(k>=0,"上车前必须先找到足够的空座")
		frame.seats[k]=team
		assigned|=1<<k
	frame.took|=1<<team
	return assigned

func spaces() -> int:
	return car.seats.count(EMPTY)

func occupied() -> int:
	return road.capacity-spaces()

func parked(frame:Dictionary) -> bool:
	return frame.sent==road.all and (road.free or frame.at==road.goal)

func finished() -> bool:
	return not road.free and parked(car)

func obstructed(frame:Dictionary,at:int) -> bool:
	return not frame.open and at in road.bridge and frame.at in road.bridge and frame.at!=at

func problem(frame:Dictionary,to:int) -> String:
	if to==frame.at:return "same"
	if to<0 or to not in road.links[frame.at]:
		return "gap" if to>=0 and Routes.direction(frame.at,to)>=0 else "near"
	if obstructed(frame,to):return "blocked"
	return ""

func approach(frame:Dictionary,team:int) -> String:
	if frame.took&(1<<team):return "again"
	var group:Dictionary=road.groups[team]
	var first:int=group.before
	if first>0 and not frame.took&(1<<(first-1)):return "before"
	if first<0 and not frame.sent&(1<<(-first-1)):return "after"
	if frame.seats.count(EMPTY)<group.size:return "capacity"
	return ""

static func mask_count(mask:int) -> int:
	var count:=0
	for n in 6:
		if mask&(1<<n):count+=1
	return count

static func standing(seats:Array) -> int:
	var occupied_mask:=0
	for i in seats.size():
		if seats[i]!=EMPTY:occupied_mask|=1<<i
	return occupied_mask

# 车上的具体座次要保留。先下车腾出的位子，下趟接人时才会重新使用。
func _drop(frame:Dictionary) -> int:
	var left:=0
	for k in frame.seats.size():
		var team:int=frame.seats[k]
		if team!=EMPTY and road.groups[team].dest==frame.at:
			left|=1<<k
			frame.sent|=1<<team
			frame.seats[k]=EMPTY
	return left

func _observe(frame:Dictionary,task:String,mask:int) -> Dictionary:
	if road.free or task=="":return {}
	var riders:=standing(frame.seats)
	var used:=mask_count(riders)
	var vacant:int=road.capacity-used
	var target:=mask
	match task:
		"empty":target=((1<<road.capacity)-1)^riders
		"riders":target=riders
		"compare":
			return {"kind":task,"target":0 if used>vacant else (1 if used==vacant else 2)}
	# 如果换了接送顺序，可能恰好满座。此时直接报“没有空座”，不要求点不存在的座位。
	return {"kind":task,"target":target} if target>0 else {}

func preview(frame:Dictionary,to:int) -> Dictionary:
	if problem(frame,to)!="" or (not road.free and parked(frame)):return {}
	var next:=frame.duplicate()
	next.seats=frame.seats.duplicate()
	next.at=to
	next.head=Routes.direction(frame.at,to)
	var cue:=""
	var team:=-1
	var on:=0
	var off:=0
	var task:=""
	if to==road.bell and not next.open:
		next.open=true
		cue="open"
	elif road.waits.has(to):
		team=road.waits[to]
		cue=approach(frame,team)
		if cue=="":
			on=_fill(next,team)
			task=road.groups[team].ask
			cue="pickup"
	elif to==road.goal or to==road.home:
		off=_drop(next)
		if off==0:cue="later"
		elif to==road.home:
			task="vacated"
			cue="home"
	var gate:=_observe(next,task,on|off)
	return {"from":frame,"to":next,"tag":cue,"team":team,"on":on,"off":off,
		"question":gate,"no_space":task=="empty" and gate.is_empty()}

# 所有已开始的路段直到抵达才原子提交。载客动画期间旧帧仍对应最近一次存档。
func arrive(event:Dictionary,watch:bool=false) -> bool:
	if event.is_empty() or event.from!=car or not question.is_empty():return false
	if not tape.is_empty():
		if tape.front()!=event.to.head:return false
		tape.pop_front()
	if path.length()>=PATH_LIMIT:_fold_loop()
	history.append(car)
	path+=Routes.letter(event.to.at)
	car=event.to
	question={} if watch else event.question
	lights=0
	return true

# 等待、在车里、已送达，各队的状态只向前变化。最多四队加一座桥，共十段；
# 每一段最多十五路口乘四个朝向。在 640 步前必有同状态、同朝向的无事件环。
func _fold_loop() -> void:
	var seen:={}
	for i in history.size():
		var key:=signature(history[i])*4+int(history[i].head)
		if seen.has(key):
			var first:int=seen[key]
			history=history.slice(0,first)+history.slice(i)
			path=path.left(first)+path.substr(i)
			return
		seen[key]=i
	assert(false,"超过存档步数时应当存在可折叠的无事件环")

func rewind() -> Dictionary:
	if not tape.is_empty() and question.is_empty():
		tape.pop_back()
		return {"trim":true}
	if history.is_empty():return {}
	var before:Dictionary=history.pop_back()
	var event:=preview(before,car.at)
	path=path.left(-1)
	car=before
	question={}
	lights=0
	tape.clear()
	return event

func project(commands:Array) -> Dictionary:
	var frame:=car
	var points:=[car.at]
	for d in commands:
		if d<0 or d>3:return {}
		var to:int=road.links[frame.at][d]
		var event:=preview(frame,to)
		if event.is_empty():return {}
		points.append(to)
		frame=event.to
	return {"cursor":frame,"trail":points}

func extend(to:int) -> String:
	if tape.size()>=SLOTS:return "long"
	var cursor:Dictionary=project(tape).cursor
	if not road.free and parked(cursor):return "go"
	var issue:=problem(cursor,to)
	if issue!="":return issue
	tape.append(Routes.direction(cursor.at,to))
	return ""

func repeat_last() -> String:
	if tape.is_empty():return "plan"
	var cursor:Dictionary=project(tape).cursor
	return extend(road.links[cursor.at][tape.back()])

func swap(a:int,b:int) -> bool:
	if mini(a,b)<0 or maxi(a,b)>=tape.size() or a==b:return false
	var edited:=tape.duplicate()
	edited[a]=tape[b]
	edited[b]=tape[a]
	if project(edited).is_empty():return false
	tape=edited
	return true

func trim(index:int) -> void:
	if index>=0 and index<tape.size():tape.resize(index)

# 每个座位只记一次。点错时保留已点亮的灯，不计时、不减分。
func light(index:int) -> Dictionary:
	if question.is_empty() or question.kind=="compare" or index<0 or index>=road.capacity:return {}
	var bit:=1<<index
	var task:String=question.kind
	if lights&bit:return {"wrong":"marked"}
	if not question.target&bit:
		var reason:String={"empty":"used","riders":"vacant","new":"old","vacated":"unchanged"}[task]
		if task=="new" and car.seats[index]==EMPTY:reason="vacant"
		return {"wrong":reason}
	lights|=bit
	var count:=mask_count(lights)
	var done:bool=lights==question.target
	if done:
		question={}
		lights=0
	return {"kind":task,"count":count,"done":done}

func compare(choice:int) -> String:
	if question.get("kind","")!="compare" or choice<0 or choice>2:return ""
	if choice!=question.target:return "pair"
	question={}
	lights=0
	return ["more","equal","less"][choice]

# 求助只合并未来可走的路完全相同的状态。座次和车头朝向不影响上下车或通行。
static func signature(frame:Dictionary) -> int:
	return int(frame.at)|(int(frame.took)<<4)|(int(frame.sent)<<8)|(int(frame.open)<<12)

func solution(start:Dictionary={}) -> Array:
	var origin:Dictionary=car if start.is_empty() else start
	if parked(origin):return []
	var seen:={}
	seen[signature(origin)]=true
	var queue:=[origin]
	var parents:=[-1]
	var k:=0
	while k<queue.size():
		var here:Dictionary=queue[k]
		for to in road.links[here.at]:
			if to<0 or obstructed(here,to):continue
			var next:Dictionary=preview(here,to).to
			var key:=signature(next)
			if seen.has(key):continue
			if parked(next):
				var result:=[to]
				var prev:=k
				while prev>0:
					result.push_front(queue[prev].at)
					prev=parents[prev]
				return result
			seen[key]=true
			queue.append(next)
			parents.append(k)
		k+=1
	return []

func tip() -> String:
	if not question.is_empty():
		if question.kind=="compare":return "compare/"+str(question.target)
		for k in road.capacity:
			if question.target&(1<<k) and not lights&(1<<k):return "seat/"+str(k)
	if finished():return "advance"
	if not tape.is_empty():return "go"
	if road.free and parked(car):return "again"
	var steps:=solution()
	if steps.is_empty():return "undo"
	return "node/"+str(steps.front())

func clip() -> Dictionary:
	return {"id":road.id,"round":road.round,"path":path}

func record() -> Dictionary:
	var saved:=clip()
	saved.coding=coding
	saved.tape=tape.duplicate()
	saved.lights=-1 if question.is_empty() else lights
	return saved

static func whole(value,low:int,high:int) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=low and value<=high and floor(value)==value

# 文件中不信任座位、完成标志或开桥状态。只从街区和已行驶路段重新推演。
static func valid_header(data) -> bool:
	return data is Dictionary and whole(data.get("id"),0,Routes.ALL-1) and whole(data.get("round"),0,15 if data.id>=Routes.COUNT else 0) and data.get("path") is String and data.path.length()<=PATH_LIMIT

func restore(data:Dictionary,clip_only:bool=false) -> bool:
	if not valid_header(data) or road.id!=data.id or road.round!=data.round:return false
	var last:={}
	for ch in data.path:
		var event:=preview(car,Routes.index(ch))
		if not arrive(event,true):return false
		last=event.question
	if clip_only:return not path.is_empty()
	if not data.get("coding") is bool or not data.get("tape") is Array:return false
	if data.tape.size()>SLOTS or (not data.coding and not data.tape.is_empty()):return false
	if not whole(data.get("lights"),-1,(1<<road.capacity)-1):return false
	coding=data.coding
	for d in data.tape:
		if not whole(d,0,3):return false
		tape.append(int(d))
	if project(tape).is_empty():return false
	if data.lights>=0:
		if last.is_empty():return false
		question=last
		lights=int(data.lights)
		if last.kind=="compare":return lights==0
		if lights==last.target or lights&~int(last.target):return false
	return true
