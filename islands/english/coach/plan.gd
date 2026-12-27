extends RefCounted
## 投影、实体关节、指尖和提示共用一个坐标系。操作点均指道具本身，文字不参与判断。
const AREA:=Rect2(24,102,1232,594)
const FOCUS:=Vector2(640,399)
const CAMERA:=Basis(Vector3.RIGHT,-.195)
const ACTORS:=[Vector2(201,355),Vector2(1079,355)]
const FRAMES:=[Vector2(456,609),Vector2(824,609)]
const PROJECTOR:=Vector2(640,604)
const AGAIN:=Vector2(1084,608)
const LISTEN:=Vector2(196,608)
const ROLE_BOX:=[Rect2(30,110,346,387),Rect2(904,110,346,387)]
const CAPTIONS:=[Vector2(204,166),Vector2(1076,166)]
const STAGE:=Rect2(354,167,572,328)
# 一件可双向移动的物件，或两件有独立支点的物件。拍摄下一幕时，拖动和轻点都有效。
enum Way { SLIDE, CARRY, LIFT, PRESS, ROUTE, BALL, FACE, JUMP, PLACE }
var world:=0
var live:=false
var way:=Way.SLIDE
var grip:=Vector2.ZERO
var source:=[]
var target:=[]
var fx:=["toy","toy"]

static func space(p:Vector2,depth:float=0) -> Vector3:
	return CAMERA*Vector3(p.x-FOCUS.x,FOCUS.y-p.y,depth)

static func offset(d:Vector2,depth:float=0) -> Vector3:
	return CAMERA*Vector3(d.x,-d.y,depth)

static func project(p:Vector3) -> Vector2:
	return FOCUS+Vector2(p.x,-p.dot(CAMERA.y))

static func around(p:Vector2,w:float,h:float) -> Rect2:
	return Rect2(p-Vector2(w,h)*.5,Vector2(w,h))

static func _pair(x:float,y:float) -> Array:
	return [Vector2(640-x,y),Vector2(640+x,y)]

func _shared(kind:Way,center:Vector2,ends:Array) -> void:
	way=kind
	grip=center
	source=[center,center]
	target=ends

func _two(kind:Way,starts:Array,d:Vector2) -> void:
	way=kind
	source=starts
	target=[starts[0]+d,starts[1]+d]

func _carry(starts:Array,where:Vector2) -> void:
	way=Way.CARRY
	source=starts
	target=[where,where]

func configure(island:int,on_stage:bool,reel:int) -> void:
	world=island
	live=on_stage
	grip=Vector2.ZERO
	match world:
		0:
			var y:=350 if live else 344
			_shared(Way.SLIDE,Vector2(640,y),_pair(144,y))
			fx=["roll","roll"] if live else ["door","door"]
		1:
			if live:_shared(Way.SLIDE,Vector2(640,335),_pair(144,335))
			else:_two(Way.LIFT,_pair(135,302),Vector2(0,-92))
			fx=["snap","snap"] if live else ["door","door"]
		2:
			_carry(_pair(143,279),Vector2(640,388) if live else ACTORS[1]+Vector2(-58,20))
			fx=["basket","basket"] if live else ["peel","peel"]
		3:
			_carry(_pair(182,350),Vector2(640,355 if live else 299))
			fx=["cloth","cloth"] if live else ["mix","mix"]
		4:
			_shared(Way.BALL,Vector2(562,393),[Vector2(782,393),Vector2(562,231)])
			fx=["roll","toy"]
		5:
			_carry(_pair(174,287),Vector2(640,358))
			fx=["pour","pour"]
		6:
			_shared(Way.FACE,Vector2(827,399),[Vector2(640,365),Vector2(566,234 if live else 254)])
			fx=["bubble","wing"]
		7:
			_carry(_pair(144,309),ACTORS[0 if live else 1])
			target=[target[0]+Vector2(0,-91),target[1]+Vector2(0,26)]
			fx=["cloth","cloth"]
		8:
			if live:_two(Way.PRESS,_pair(198,298),Vector2(0,99))
			else:_shared(Way.SLIDE,Vector2(640,275),_pair(130,275))
			fx=["wing","splash"]
		9:
			if live:_two(Way.LIFT,_pair(134,317),Vector2(0,-99))
			else:_shared(Way.SLIDE,Vector2(640,337),_pair(142,337))
			fx=["wing","soft"]
		10:
			var x:=640+(reel+1)*38
			_shared(Way.SLIDE,Vector2(x,333),[Vector2(x,422),Vector2(x,258)])
			fx=["block","coin"]
		11:
			if live:_shared(Way.PLACE,Vector2(640,423),_pair(149,291))
			else:_two(Way.ROUTE,[Vector2(478,266),Vector2(478,402)],Vector2(317,0))
			fx=["roll","splash"]
		12:
			_shared(Way.PLACE,Vector2(456,336),[Vector2(673,251),Vector2(673,414)])
			fx=["block","roll"]
		13:
			if live:_carry(_pair(132,329),ACTORS[1]+Vector2(-55,26))
			else:_shared(Way.SLIDE,Vector2(640,327),_pair(151,327))
			fx=["basket","soft"]
		14:
			if live:_two(Way.PRESS,_pair(140,317),Vector2(0,80))
			else:_shared(Way.JUMP,Vector2(640,361),[Vector2(640,222),Vector2(771,361)])
			fx=["toy","snap"]
		15,16,17:
			if live:
				_carry(_pair(173,290),Vector2(640,367))
			elif world==15:_two(Way.LIFT,_pair(137,290),Vector2(0,-81))
			elif world==16:_two(Way.PRESS,_pair(148,238),Vector2(0,143))
			else:_shared(Way.SLIDE,Vector2(640,281),_pair(147,252))
			fx=[["door","door"],["cloth","cloth"],["snap","snap"]][world-15]

func shared() -> bool:
	return grip!=Vector2.ZERO

func origin(previous:int) -> Vector2:
	if previous>=0 and way in [Way.SLIDE,Way.PLACE,Way.FACE]:return target[previous]
	return grip

func mirror() -> Vector2:
	return Vector2(1280-target[1].x,target[1].y)

func hint_path(side:int,last:int) -> Array:
	if shared():
		if way==Way.JUMP and side==1:return [target[1],grip]
		return [origin(last),target[side]]
	return [source[side],target[side]]

func nearest(point:Vector2,points:Array) -> int:
	var d0:=point.distance_squared_to(points[0])
	var d1:=point.distance_squared_to(points[1])
	if way in [Way.FACE,Way.JUMP] and points==target:d1=minf(d1,point.distance_squared_to(mirror()))
	return 0 if d0<=d1 else 1

func distance(point:Vector2,side:int) -> float:
	var d:=point.distance_to(target[side])
	if side==1 and way in [Way.FACE,Way.JUMP]:d=minf(d,point.distance_to(mirror()))
	return d

func thumb(p:Vector2,previous:int) -> int:
	# 返回 2 表示共用把手，0、1 分别表示道具或落点，-1 是空处。
	if not STAGE.has_point(p):return -1
	if shared():
		var side:=nearest(p,target)
		var d:=distance(p,side)
		var a:=p.distance_to(origin(previous))
		if d<=85 and (d<=a or a>69):return side
		if a<=86:return 2
		if d<=92:return side
	elif way==Way.ROUTE:
		for i in 2:
			if absf(p.y-source[i].y)<=65 and p.x>=397 and p.x<=873:return i
	else:
		var side:=nearest(p,source)
		if p.distance_to(source[side])<=91:return side
		if way in [Way.LIFT,Way.PRESS]:
			if absf(p.x-source[side].x)<86 and absf(p.y-source[side].y)<133:return side
	return -1
