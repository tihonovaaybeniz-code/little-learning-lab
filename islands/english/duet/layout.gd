extends RefCounted
## 正交镜头与命中区共用一个坐标系。换角色时只换两边的货架、演员和机关，不颠倒文字。
const Market=preload("res://english/duet/market.gd")
const Scene=Market.Scene
const AREA:=Rect2(0,100,1280,610)
const FOCUS:=Vector2(640,405)
const CAMERA:=Basis(Vector3.RIGHT,-0.235)
const VIEW:=CAMERA.z
const CORE:=Rect2(482,206,316,365)
const PRODUCT:=Vector2(640,369)
const FIXED:={
	"no":Rect2(488,478,144,89),"yes":Rect2(648,478,144,89),
	"album":Rect2(24,603,228,85),"parts":Rect2(270,603,208,85),
	"swap":Rect2(498,603,284,85),"page":Rect2(802,603,208,85),
	"reset":Rect2(802,603,208,85),"new":Rect2(802,603,208,85),"demo":Rect2(802,603,208,85),
	"repeat":Rect2(1028,603,228,85),
	"resume":Rect2(24,603,228,85),"story":Rect2(498,603,284,85),
	"same":Rect2(802,603,454,85),"continue":Rect2(802,603,454,85),
	"prev":Rect2(128,409,236,136),"next":Rect2(916,409,236,136)
}

static func world_at(point:Vector2,depth:float=0.0) -> Vector3:
	return CAMERA*Vector3(point.x-FOCUS.x,FOCUS.y-point.y,depth)

static func project(p:Vector3) -> Vector2:
	return FOCUS+Vector2(p.x,-p.dot(CAMERA.y))

static func offset(delta:Vector2,depth:float=0.0) -> Vector3:
	return CAMERA*Vector3(delta.x,-delta.y,depth)

static func around(p:Vector2,size:Vector2) -> Rect2:
	return Rect2(p-size*.5,size)

static func seat(m,role:int) -> int:
	return 1-role if m.book.data.swap else role

static func at_side(m,role:int,x:float,y:float) -> Vector2:
	return Vector2(x+788.0*seat(m,role),y)

static func actor(m,role:int) -> Vector2:
	return at_side(m,role,246,297)

static func speech(m,role:int) -> Rect2:
	return around(at_side(m,role,246,155),Vector2(452,94))

static func pick(m,role:int,i:int) -> Vector2:
	return at_side(m,role,97+i*149,444)

static func trim(m,i:int) -> Vector2:
	return at_side(m,0,151+190*i,444)

static func machine(m) -> Vector2:
	return at_side(m,1,246,444)

static func direction(m) -> Vector2:
	var toward:=1.0 if seat(m,1)==0 else -1.0
	match m.shop[4]:
		"up":return Vector2.UP
		"pull":return Vector2.DOWN if m.world==17 else Vector2(-toward,0)
		"push","tilt":return Vector2(toward,0)
		"shake":return Vector2.RIGHT
	return Vector2.DOWN

static func footer(m) -> Array:
	if m.page>=0:
		return ["resume","parts","story","same" if m.fresh() or m.traded() else "continue"]
	var change:="reset"
	if m.traded():change="new"
	elif m.fresh():change="page" if Market.Lines.batches(m.world)>1 else "demo"
	return ["album","parts","swap",change,"repeat"]

static func actions(m) -> Array:
	var top:=["voice0","voice1","actor0","actor1"]
	match m.state():
		Scene.PICK,Scene.TALK:
			for k in ["wish","offer"]:
				for i in 3:top.append(k+str(i))
			if m.state()==Scene.TALK:top.append_array(["no","yes"])
			else:top.append("center")
		Scene.MAKE:top.append_array(["trim0","trim1","tool","center"])
		Scene.DONE:top.append_array(["center","listen","again"])
		Scene.ALBUM:
			top.append("center")
			if m.row.orders.size()>1:top.append_array(["prev","next"])
	return top+footer(m)

static func area(m,id:String) -> Rect2:
	if FIXED.has(id):return FIXED[id]
	var n:=int(id.right(1))
	match id.left(-1):
		"voice":return speech(m,n)
		"actor":
			var near_tool:bool=m.state() in [Scene.MAKE,Scene.DONE]
			return around(actor(m,n)+Vector2(-56 if seat(m,n)==0 else 56,-19 if near_tool else -10),Vector2(328,146 if near_tool else 164))
		"wish","offer":return around(pick(m,int(id.begins_with("offer")),n)+Vector2(0,24),Vector2(143,184))
		"trim":return around(trim(m,n)+Vector2(0,23),Vector2(181,194))
	match id:
		"tool":return around(machine(m)+Vector2(0,17),Vector2(376,218))
		"center":return CORE
		"listen","again":return around(at_side(m,int(id=="again"),246,458),Vector2(324,212))
	return Rect2()

static func point(m,id:String) -> Vector2:
	var n:=int(id.right(1))
	if id.begins_with("actor"):return actor(m,n)
	if id.begins_with("trim"):return trim(m,n)
	if id.begins_with("wish") or id.begins_with("offer"):return pick(m,int(id.begins_with("offer")),n)
	if id in ["tool","again"]:return machine(m)
	if id=="center":return PRODUCT
	return area(m,id).get_center()

static func hit(m,p:Vector2) -> String:
	if not AREA.has_point(p):return ""
	for id in actions(m):
		if area(m,id).has_point(p):return id
	return ""

static func owner(id:String) -> int:
	if id.begins_with("wish") or id.begins_with("trim") or id in ["actor0","voice0"]:return 0
	if id.begins_with("offer") or id in ["tool","actor1","voice1"]:return 1
	return -1
