extends RefCounted
## 画布、点按和手势提示共享一组 1280 × 720 设计坐标。道路始终取三维路口的实际投影。
const Ride=preload("res://math/voyage/ride.gd")
const Lane=preload("res://math/voyage/roadway.gd")
const Town=preload("res://math/voyage/town.gd")
const DRIVE:="road"
const MAP:="map"
const BOOK:="book"
const TOP:=Rect2(961,108,303,110)
const CABIN:=Rect2(961,226,303,243)
const RAIL:=Rect2(12,594,1256,108)
const TAPE:=Rect2(340,600,564,91)
const LOW:=Vector2(0,646)
var boxes:={}
var nodes:={}
var targets:=[]
var preview:={}
var coach:=Vector2.ZERO
var parked:=false
var locked:=false
var can_pause:=false

static func centered(p:Vector2,width:float,height:float) -> Rect2:
	return Rect2(p-Vector2(width,height)*.5,Vector2(width,height))

static func slot(i:int) -> Vector2:
	return Vector2(382+80*i,646)

static func seat(i:int,capacity:int) -> Vector2:
	var columns:=2 if capacity==4 else 3
	var count:=mini(columns,capacity-(i/columns)*columns)
	var y:=351 if capacity==3 else 310+84*(i/columns)
	return Vector2(1112+(i%columns-(count-1)*.5)*91,y)

static func compare(i:int) -> Vector2:
	return Vector2(1013+i*99,529)

func _bar(key:String,x:float,width:float) -> void:
	boxes[key]=Rect2(x,602,width,87)

func _lower(key:String,x:float,width:float) -> void:
	boxes[key]=Rect2(x,487,width,84)

func _map() -> void:
	for i in 6:
		boxes["world/"+str(i)]=centered(Town.Atlas[i]+Vector2(0,-3),252,172)
		boxes["stage/"+str(i)]=centered(Vector2(1015+(i%3)*98,267+(i/3)*118),88,91)
	_lower("free",965,294)
	_bar("return",20,167)
	_bar("recent",201,190)
	_bar("saved",405,186)
	_bar("resume",945,311)

func _book(g) -> void:
	if g.movie:
		_bar("stop",20,196)
		_bar("go",1021,235)
		return
	_bar("return",20,147)
	_bar("recent",180,187)
	_bar("saved",379,184)
	if not g.item.is_empty():
		_bar("remove" if g.stars else "heart",604,258)
		_bar("drive",944,311)
		_lower("play",1058,109)
		if g.items().size()>1:
			_lower("previous",968,82)
			_lower("following",1175,82)

func _road(g) -> void:
	var run=g.run
	preview=run.project(run.tape)
	locked=g.scene.transit.busy() or g.running
	can_pause=g.running
	_bar("map",20,96)
	_bar("book",124,96)
	if not run.path.is_empty() or not run.tape.is_empty():_bar("undo",229,97)
	boxes["title"]=TOP
	if not run.question.is_empty() and run.question.kind=="compare":
		for i in 3:boxes["compare/"+str(i)]=centered(compare(i),91,84)
	else:
		_lower("heart",967,86)
		if g.finished:
			_lower("advance",1063,196)
		else:
			_lower("paint",1064,89)
			_lower("again",1163,96)
	for i in run.road.capacity:
		boxes["seat/"+str(i)]=centered(seat(i,run.road.capacity),82,79)
	if not run.question.is_empty():return
	# 到站奖励可以当场换色。只保留车身热区，不再接受路口导航。
	coach=g.scene.lens.project(g.scene.phase.at,24)
	if g.finished:
		parked=true
		_bar("again",920,140)
		_bar("free",1072,184)
		return
	for at in run.road.points:nodes[at]=g.scene.lens.station(at)
	for at in run.road.links[preview.cursor.at]:
		if at>=0:targets.append(at)
	if run.coding:
		for i in run.tape.size():boxes["slot/"+str(i)]=centered(slot(i),76,84)
		_bar("repeat",913,91)
		_bar("mode",1012,115)
		_bar("go",1136,120)
	else:
		_bar("mode",922,159)
		_bar("course" if run.road.free else "free",1090,166)

func build(g) -> void:
	boxes={}
	nodes={}
	targets=[]
	parked=false
	locked=false
	can_pause=false
	preview={}
	match g.page:
		DRIVE:_road(g)
		MAP:_map()
		BOOK:_book(g)

func at(key:String) -> Vector2:
	if boxes.has(key):return boxes[key].get_center()
	if key.begins_with("node/"):return nodes.get(int(key.get_slice("/",1)),Vector2.ZERO)
	if key=="coach":return coach
	return Vector2.ZERO

func hit(p:Vector2) -> String:
	if locked:return "go" if can_pause and boxes.has("go") and boxes.go.has_point(p) else ""
	for key in boxes:
		if boxes[key].has_point(p):return key
	if not Lane.PORT.has_point(p):return ""
	if parked:return "coach" if p.distance_to(coach)<48.0 else ""
	if nodes.is_empty():return ""
	var best:=-1
	var limit:=53.0
	for id in nodes:
		var dist:=p.distance_to(nodes[id])
		if dist<limit:
			limit=dist
			best=id
	# 排箭头时可以经过原来的停车处。正在选的相邻路口比车身换色更优先。
	if best in targets and limit<=43.0:return "node/"+str(best)
	if p.distance_to(coach)<41.0 and p.distance_to(coach)+4<limit:return "coach"
	return "node/"+str(best) if best>=0 else ""

func allowed(key:String,p:Vector2) -> bool:
	if hit(p)==key:return true
	if hit(p)!="":return false
	if boxes.has(key):return boxes[key].grow(9).has_point(p)
	return key.begins_with("node/") and p.distance_to(at(key))<59
