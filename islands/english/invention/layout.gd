extends RefCounted
## 玩具的几何中心、抓手轨迹及触点共用同一套屏幕坐标。只有建模和提交关节时才转换到三维。
const Orders=preload("res://english/invention/orders.gd")
const AREA:=Rect2(0,96,1280,504)
const CAMERA:=Basis(Vector3.RIGHT,-.211)
const BASE:=Vector2(455,324)
const TRACK:=151.0
const ROPE:=176.0
const DROP:=83.0
const PAL:=Vector2(1167,393)
const BUBBLE:=Rect2(928,182,320,101)
const FOYER:=Rect2(1084,284,174,261)
const RECEIVER:=Rect2(842,178,430,399)
const RAIL:=Rect2(59,102,1084,101)
const PLAY_AREA:=Rect2(0,96,1280,624)
const RIDE:=Rect2(41,100,816,474)
const BOTTOM:=[
	Rect2(26,608,215,84),Rect2(260,608,224,84),Rect2(503,608,216,84),
	Rect2(738,608,251,84),Rect2(1008,608,256,84)]
const BUTTONS:=["topics","make","previous","again","next"]
const DESIGN:=["listen","page0","page1","page2","play"]
const RETURN:=Rect2(488,608,304,84)
# 仅向下兼容实际可见屏内的底边外延，严守按钮原宽度防串触，不动视觉常量与缓存尺寸。
const EDGE_BOTTOM:=748.0

static func visible_bounds(g) -> Rect2:
	var hub=g.get("hub") if g!=null else null
	if hub!=null:
		var b=hub.get("bounds")
		if b is Rect2 and b.size.x>0.0 and b.size.y>0.0 and b.position.is_finite() and b.size.is_finite():
			return b
	return Rect2(Vector2.ZERO,Vector2(1280.0,720.0))

static func _bottom_edge_hit(g,rect:Rect2,p:Vector2) -> bool:
	var vis:=visible_bounds(g)
	if not vis.has_point(p):return false
	return p.x>=rect.position.x and p.x<rect.end.x and p.y>=rect.end.y and p.y<=minf(vis.end.y,EDGE_BOTTOM)

static func in_play_area(g,p:Vector2) -> bool:
	if not p.is_finite():return false
	if PLAY_AREA.has_point(p):return true
	var vis:=visible_bounds(g)
	if not vis.has_point(p):return false
	return p.x>=PLAY_AREA.position.x and p.x<PLAY_AREA.end.x and p.y>=PLAY_AREA.end.y and p.y<=minf(vis.end.y,EDGE_BOTTOM)

static func button_has_point(g,key:String,p:Vector2) -> bool:
	if not p.is_finite():return false
	var r:=region(g.book,key)
	if r.has_point(p):return true
	# "again" 单击直接重置当前订单/已吊运玩具，严禁屏外扩展防扶边误清空。
	if key=="again":return false
	if (key=="back" and g.library) or (not g.library and key in buttons(g.book)):
		return _bottom_edge_hit(g,r,p)
	return false

static func world(p:Vector2,z:float=0.0) -> Vector3:
	return offset(p-AREA.get_center(),z)

static func offset(change:Vector2,z:float=0.0) -> Vector3:
	return CAMERA*Vector3(change.x,-change.y,z)

static func screen(p:Vector3) -> Vector2:
	return AREA.get_center()+Vector2(p.x,-p.dot(CAMERA.y))

static func box(p:Vector2,width:float,height:float) -> Rect2:
	return Rect2(p-Vector2(width,height)*.5,Vector2(width,height))

static func source(q,i:int) -> Vector2:
	return Vector2(200+i*255 if q.request.items.size()==3 else 154+i*197,430)

static func tray(q,i:int) -> Vector2:
	return Vector2(988,439) if q.request.need.size()==1 else Vector2(929+i*115,449)

static func served_size(q) -> float:
	return .85 if q.request.need.size()==1 else .68

static func ticket(q,i:int) -> Vector2:
	return Vector2(1112,230) if q.request.need.size()==1 else Vector2(1066+i*107,230)

static func card(i:int) -> Rect2:
	return box(Vector2(249+(i%3)*391,236+(i/3)*216),361,190)

static func parts(which:int,i:int) -> Vector2:
	if which==2:return Vector2(926,347+i*124)
	return Vector2(145+198*i,302+172*which)

static func buttons(q) -> Array:
	if q.data.page==Orders.MAKE:return DESIGN
	if q.data.page==Orders.PLAY:return ["listen","make","previous","again","next"]
	return BUTTONS

static func region(q,key:String) -> Rect2:
	if key=="back":return RETURN
	if key=="bubble":return BUBBLE.grow(3)
	if key=="pal":return FOYER
	var button:=buttons(q).find(key)
	if button>=0:return BOTTOM[button]
	var i:=int(key.right(1))
	match key.left(-1):
		"topic":return card(i)
		"item":return box(source(q,i)+Vector2(0,16),211 if q.request.items.size()==3 else 188,216)
		"gift":return box(tray(q,i),164 if q.request.need.size()==1 else 114,164)
		"toy":return box(parts(0,i),180,153)
		"color":return box(parts(1,i),180,150)
		"amount":return box(parts(2,i),162,117)
	return Rect2()

static func hook(p:Vector2,grip:Vector2) -> bool:
	return RAIL.has_point(p) or Rect2(grip.x-100,102,200,grip.y-82).has_point(p)

static func hit(g,p:Vector2) -> String:
	if not p.is_finite() or not in_play_area(g,p):return ""
	var q=g.book
	if g.library:
		if RETURN.has_point(p):return "back"
		for i in 6:
			if card(i).has_point(p):return "topic"+str(i)
		if _bottom_edge_hit(g,RETURN,p):return "back"
		return ""
	for i in BOTTOM.size():
		if BOTTOM[i].has_point(p):return buttons(q)[i]
	if BUBBLE.grow(3).has_point(p):return "bubble"
	if q.data.page==Orders.MAKE:
		if FOYER.has_point(p):return "pal"
		for part in 3:
			for i in (2 if part==2 else 4):
				var key:String=["toy","color","amount"][part]+str(i)
				if region(q,key).has_point(p):return key
		var make_btns:=buttons(q)
		for i in BOTTOM.size():
			if make_btns[i]=="again":continue
			if _bottom_edge_hit(g,BOTTOM[i],p):return make_btns[i]
		return ""
	for slot in q.assigned:
		var id:="gift"+str(slot)
		if region(q,id).has_point(p):return id
	if FOYER.has_point(p):return "pal"
	for i in q.request.items.size():
		if region(q,"item"+str(i)).has_point(p):return "item"+str(i)
	if hook(p,g.arm.center):return "hook"
	# 原有直接命中优先；未命中时仅对非破坏性底栏按钮在可见屏内向下外延，保持原水平间距防串触。
	# "again" 单击直接重置已吊运进度，严禁向底边屏外扩展。
	var play_btns:=buttons(q)
	for i in BOTTOM.size():
		if play_btns[i]=="again":continue
		if _bottom_edge_hit(g,BOTTOM[i],p):return play_btns[i]
	return ""

static func align(q,p:Vector2) -> int:
	if not RIDE.has_point(p):return -1
	var dist:=114.0 if q.request.items.size()==3 else 97.5
	var chosen:=-1
	for i in q.request.items.size():
		if i in q.taken:continue
		var dx:=absf(source(q,i).x-p.x)
		if dx<dist:
			dist=dx
			chosen=i
	return chosen
