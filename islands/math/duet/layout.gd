extends RefCounted
## 触点、物件中心、提示手势共用这套设计坐标。除自由稿的两个工具外，两岸完全对称。
const BOARD:=0
const ALBUM:=1
const VIEW:=2
const PORT:=Rect2(0,100,1280,610)
const PIXELS:=Vector2i(1152,549)
const BELL:=Vector2(640,620)
const CLUE:=Vector2(640,152)
const LEFT:=202.0
const GEAR_Y:=460.0
const PIECE_Y:=620.0
const SIDE:=[0xe35247,0x168aab]
const P=preload("res://islets/pottery.gd")
var buttons:=[]
var zones:={}

static func camera() -> Transform3D:
	# 子视口中心和小岛模具的投影中心不同。平移目点，让投影和命中位置相同。
	return Transform3D(P.FACE,P.VIEW*1550.0-P.FACE.y*(PORT.get_center().y-P.FOCUS.y))

static func wheel(side:int) -> Vector2:
	return Vector2(LEFT if side==0 else 1280-LEFT,GEAR_Y)

static func piece(side:int,slot:int) -> Vector2:
	return Vector2(103+746*side+164*slot,PIECE_Y)

static func option(kind:String,side:int) -> Vector2:
	var x:=79.0 if kind=="paint" else 325.0
	return Vector2(x if side==0 else 1280-x,GEAR_Y)

# 桥册的两岸都从左向右读。右岸的锚点在接缝右边，取样时必须从接缝往岸边数。
static func album_cell(shore:Vector2,joint:Vector2,index:int,total:int) -> Vector2:
	var t:=(index+.5)/total
	return shore.lerp(joint,t) if shore.x<joint.x else joint.lerp(shore,t)

func _add(id:String,point:Vector2,size:Vector2,lane:int=-1) -> void:
	var data:={"id":id,"point":point,"area":Rect2(point-size*.5,size),"lane":lane}
	buttons.append(data)
	zones[id]=data

func build(g) -> void:
	zones.clear()
	buttons.clear()
	if g.page==ALBUM:
		_add("back",Vector2(114,151),Vector2(182,82))
		_add("recent",Vector2(780,151),Vector2(148,82))
		for i in 3:
			if g.book.earned[i]:_add("found/"+str(i),Vector2(937+118*i,151),Vector2(110,82))
		for i in g.works.size():
			_add("work/"+str(i),Vector2(238+(i%3)*402,317+(i/3)*244),Vector2(370,217))
		return
	if g.page==VIEW:
		_add("back",Vector2(114,151),Vector2(182,82))
		_add("repeat",Vector2(1022,151),Vector2(148,82))
		if g.works.size()>1:_add("other",Vector2(1190,151),Vector2(148,82))
		return
	_add("album",Vector2(1186,151),Vector2(148,82))
	if g.run.free_build():
		_add("back",Vector2(114,151),Vector2(182,82))
		_add("arch",Vector2(446,151),Vector2(193,82))
		_add("driver",Vector2(733,151),Vector2(350,82))
		for side in 2:
			for what in ["paint","decor"]:
				_add(what+"/"+str(side),option(what,side),Vector2(94,94),side)
	else:
		for i in 3:_add("task/"+str(i),Vector2(70+94*i,151),Vector2(84,82))
		_add("clue",CLUE,Vector2(560,88))
		_add("free",Vector2(1018,151),Vector2(152,82))
	for side in 2:
		_add("wheel/"+str(side),wheel(side),Vector2(144,140),side)
		for i in 3:_add("piece/%d/%d"%[side,i],piece(side,i),Vector2(152,146),side)
	_add("bell",BELL,Vector2(172,158))
	_add("pilot",Vector2.ZERO,Vector2(142,117))
	move_car(g.run.crossed)

func move_car(arrived:bool) -> void:
	if not zones.has("pilot"):return
	var slot:Dictionary=zones.pilot
	slot.lane=1 if arrived else 0
	slot.point=Vector2(1054 if arrived else 226,324)
	slot.area.position=slot.point-slot.area.size*.5

func hit(p:Vector2) -> String:
	if not PORT.has_point(p):return ""
	for b in buttons:
		if b.area.has_point(p):return b.id
	return ""

func at(id:String) -> Vector2:
	return zones[id].point if zones.has(id) else Vector2.ZERO
