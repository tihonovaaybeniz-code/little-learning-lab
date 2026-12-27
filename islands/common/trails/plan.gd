extends RefCounted
## 每站三节真实主课。选课顺序单独编排，星星、作品、书签仍由当前旅伴的旅行册负责。
const START:="今天想玩什么？挑一条喜欢的小路吧！"
const PICK:="三个游戏，想先玩哪一个？按住图案，还能听名字。"
const NEXT:="三颗星星都亮啦！和家人试试下面的小游戏吧。"
const RESUME:="小路上还有上次没玩完的游戏哦。"
const ROUTES:=6
const SIZE:=3
var paths:Array=[]
var lookup:Dictionary={}
var route:=0
var stop:=0
var source:Dictionary={}
var cursors:Dictionary={}

func open(subject:String,lessons:Dictionary) -> bool:
	var path:="res://"+subject+"/trails.json"
	if not FileAccess.file_exists(path):return false
	return prepare(JSON.parse_string(FileAccess.get_file_as_string(path)),lessons)

func _named(obj:Variant,fields:Array) -> bool:
	if not obj is Dictionary:return false
	for key in fields:
		if not obj.get(key) is String or obj[key].strip_edges().is_empty():return false
	return true

func prepare(data:Variant,lessons:Dictionary) -> bool:
	# 不接收残缺、同课多次或跨学科的路线。无效扩展只关闭入口，不改动原来的岛和存档。
	paths=[]
	lookup={}
	reset()
	if not data is Array or data.size()!=ROUTES:return false
	var seen:={}
	var names:={}
	for i in ROUTES:
		var group=data[i]
		if not _named(group,["name","invite"]) or names.has(group.name):return false
		names[group.name]=true
		if not group.get("stations") is Array or group.stations.is_empty():return false
		for j in group.stations.size():
			var station=group.stations[j]
			if not _named(station,["title","play","look"]):return false
			if not station.get("lessons") is Array or station.lessons.size()!=SIZE:return false
			for k in SIZE:
				var id=station.lessons[k]
				if not id is String or not lessons.has(id) or seen.has(id):return false
				seen[id]=[i,j,k]
	if seen.size()!=lessons.size():return false
	paths=data
	lookup=seen
	return true

func reset() -> void:
	source={}
	cursors={}
	route=0
	stop=0

func voices() -> Dictionary:
	var script:={START:"guide",PICK:"guide",NEXT:"guide",RESUME:"guide"}
	for path in paths:script[path.invite]="guide"
	return script

func station() -> Dictionary:
	return paths[route].stations[stop]

func stars(user,section:Dictionary) -> int:
	var steps:=0
	for key in section.lessons:
		if user.completed.has(key):steps+=1
	return steps

func earned(user,index:int) -> int:
	var count:=0
	for section in paths[index].stations:count+=stars(user,section)
	return count

func choose(index:int,user) -> bool:
	if index<0 or index>=paths.size():return false
	route=index
	stop=0
	if cursors.has(index):
		stop=cursors[index]
	else:
		# 返回最近的一站，没来过的路先找第一处还没点满的地方。任何一站都可以直接翻到。
		var last:Array=lookup.get(user.last,[])
		if not last.is_empty() and last[0]==index:
			stop=last[1]
		else:
			for j in paths[route].stations.size():
				if stars(user,paths[route].stations[j])<SIZE:
					stop=j
					break
	cursors[route]=stop
	return true

func turn(delta:int) -> void:
	stop=posmod(stop+delta,paths[route].stations.size())
	cursors[route]=stop

func key_at(i:int) -> String:
	if paths.is_empty() or i<0 or i>=SIZE:return ""
	return station().lessons[i]

func detail(user) -> String:
	var mask:=0
	for i in SIZE:
		if user.completed.has(key_at(i)):mask|=1<<i
	return "trail_%d_%d_%d"%[route,stop,mask]
