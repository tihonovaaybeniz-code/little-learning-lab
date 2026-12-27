extends "res://english/progress_file.gd"
## 只记故事读到哪一步、发现过的小伙伴。摆放和试玩状态只在本次进入小屋期间保留。
const Story:=preload("res://english/dollhouse/script.gd")
var room:=0
var day:=0
var log:={}
var visited:={}
var finds:={}

func _init() -> void:
	filename="user://english/dollhouse.json"

func _id(d:int,n:int) -> String:
	return Story.ROOMS[n][0]+"_"+str(d)

func count(d:int,n:int) -> int:
	return int(log.get(_id(d,n),0))

func done(d:int,n:int) -> bool:
	return visited.has(_id(d,n))

func advance(d:int,n:int,k:int,completed:bool) -> void:
	var key:=_id(d,n)
	if count(d,n)!=k:
		log[key]=k
		dirty=true
	if completed and not visited.has(key):
		visited[key]=true
		dirty=true
	save()

func visit(n:int,d:int) -> void:
	if n==room and d==day:return
	room=n
	day=d
	dirty=true
	save()

func discover(n:int) -> void:
	if finds.has(Story.ROOMS[n][0]):return
	finds[Story.ROOMS[n][0]]=true
	dirty=true
	save()

func _integer(value,maximum:int) -> int:
	if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:return 0
	if not (value>=0 and value<=maximum) or int(value)!=value:return 0
	return int(value)

func _valid(data:Dictionary) -> bool:
	return _integer(data.get("version"),VERSION)==VERSION and data.get("progress") is Dictionary

func _record() -> Dictionary:
	return {"version":VERSION,"day":day,"room":room,"progress":log,"visited":visited,"secret":finds}

func _restore(data:Dictionary) -> void:
	log.clear()
	visited.clear()
	finds.clear()
	var progress:Dictionary=data.get("progress",{})
	var discovered:Dictionary=data.secret if data.get("secret") is Dictionary else {}
	var completed:Dictionary=data.visited if data.get("visited") is Dictionary else {}
	room=_integer(data.get("room"),Story.ROOMS.size()-1)
	day=_integer(data.get("day"),Story.DAYS.size()-1)
	for n in Story.ROOMS.size():
		var name:String=Story.ROOMS[n][0]
		if discovered.get(name) is bool and discovered[name]:finds[name]=true
		for d in Story.DAYS.size():
			var key:=_id(d,n)
			var limit:=Story.itinerary(n,d).size()
			log[key]=_integer(progress.get(key),limit)
			if log[key]==limit or (completed.get(key) is bool and completed[key]):visited[key]=true
