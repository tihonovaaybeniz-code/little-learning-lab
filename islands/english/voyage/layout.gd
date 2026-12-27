extends RefCounted
## 正交镜头略向下俯视。舞台、轨道、积木、手势目标与字幕共用这组投影。
const Journal=preload("res://english/voyage/journal.gd")
const Phase=Journal.Phase
const AREA:=Rect2(0,100,1280,610)
const FOCUS:=Vector2(640,405)
const CAMERA:=Basis(Vector3.RIGHT,-0.287)
const VIEW:=CAMERA.z
const TOYS:=[Vector2(370,293),Vector2(640,293),Vector2(910,293)]
const WAGONS:=[Vector2(394,474),Vector2(600,474),Vector2(806,474)]
const BLOCKS:=[Vector2(428,637),Vector2(640,637),Vector2(852,637)]
const ENGINE:=Vector2(1056,459)
const SIGNAL:=Vector2(151,437)
const CONTROLS:={
	"back":Rect2(20,108,183,78),"map":Rect2(20,108,183,78),
	"caption":Rect2(221,102,838,90),"chinese":Rect2(1077,108,183,78),
	"prev":Rect2(34,228,122,110),"next":Rect2(1124,228,122,110),
	"left":Rect2(28,597,245,88),"right":Rect2(1007,597,245,88),
	"center":Rect2(321,596,638,90),"light":Rect2(42,359,202,188),
	"engine":Rect2(920,389,284,171),
	"goal":Rect2(807,246,170,90),
	"replace":Rect2(258,245,219,90),"remove":Rect2(803,245,219,90),
	"go":Rect2(64,437,279,93),"create":Rect2(937,437,279,93)
}
# 仅向实际可见屏幕底边内统一上限 748 向下容错，不动 1280×720 视觉常量与原有水平间距。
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
	if AREA.has_point(p):return true
	var vis:=visible_bounds(g)
	if not vis.has_point(p):return false
	return p.x>=AREA.position.x and p.x<AREA.end.x and p.y>=AREA.end.y and p.y<=minf(vis.end.y,EDGE_BOTTOM)

static func edge_expandable(g,id:String) -> bool:
	# 仅底栏非破坏性按键允许向下容错；remove（下车键）、replace 及故事完成页 right（再玩这站）严禁外扩。
	if id in ["left","center"]:return true
	if id=="right":
		return not (g.trip.page=="story" and g.pending=="" and g.trip.phase==Phase.DONE)
	return false

static func project(point:Vector3) -> Vector2:
	return FOCUS+Vector2(point.x,-point.dot(CAMERA.y))

static func at_point(p:Vector2,depth:float=0.0) -> Vector3:
	return CAMERA*Vector3(p.x-FOCUS.x,FOCUS.y-p.y,depth)

static func shift(offset:Vector2,depth:float=0.0) -> Vector3:
	return CAMERA*Vector3(offset.x,-offset.y,depth)

static func marker(n:int) -> Vector2:
	return Vector2(94+84*n,636)

static func box(p:Vector2,size:Vector2) -> Rect2:
	return Rect2(p-size*0.5,size)

static func point(id:String) -> Vector2:
	var n:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"toy":return TOYS[n]
		"car":return WAGONS[n]
		"rack":return BLOCKS[n]
		"station":return marker(n)
		"engine":return ENGINE
		"light":return SIGNAL
	if CONTROLS.has(id):return CONTROLS[id].get_center()
	return Vector2.ZERO

static func buttons(g) -> Array:
	var route=g.trip
	var list:=["map" if route.page in ["story","yard"] else "back","caption","chinese"]
	if route.page=="map":return list+["prev","next","go","create"]
	if route.page=="history" and route.seats==Journal.EMPTY:return list+["center"]
	if route.page=="yard" and g.focused_car>=0:list+=["replace","remove"]
	if route.page=="story" and route.phase==Phase.CHANGE and route.letters!=route.target:list.append("goal")
	list+=["engine","light","left","right"]
	if route.page in ["show","history"]:list+=["prev","next"]
	if route.rack.is_empty():list.append("center")
	return list

static func cart_at(p:Vector2,drop:bool=false) -> int:
	for i in 3:
		var size:=Vector2(202,184) if drop else Vector2(192,153)
		if box(WAGONS[i],size).has_point(p):return i
	return -1

static func tag_area(n:int) -> Rect2:
	return box(TOYS[n]+Vector2(0,96),Vector2(128,34))

static func tag_visible(g,n:int) -> bool:
	var r=g.trip
	if g.pending=="ride" or r.toys[n]=="":return false
	if r.page!="story" or r.phase in [Phase.READY,Phase.DONE,Phase.CHANGE,Phase.BUILD]:return true
	if r.phase==Phase.COMPARE and (n==1 or r.record.rides==0):return true
	return g.assisted or (g.hand.preview and g.hand.owner=="toy/"+str(n))

static func hit(g,p:Vector2) -> String:
	if not p.is_finite() or not in_play_area(g,p):return ""
	var r=g.trip
	if AREA.has_point(p):
		# 词牌下沿略低于玩具中心的触区，孩子点到文字也能执行同一个请求。
		for n in 3:
			if tag_area(n).has_point(p) and tag_visible(g,n):return "toy/"+str(n)
		for id in buttons(g):
			if CONTROLS[id].has_point(p):return id
		for n in 3:
			if r.toys[n]=="" or not box(TOYS[n],Vector2(242,190)).has_point(p):continue
			return "toy/"+str(n)
		if r.page=="map":
			for n in 14:
				if box(marker(n),Vector2(82,110)).has_point(p):return "station/"+str(n)
		elif not (r.page=="history" and r.seats==Journal.EMPTY):
			var slot:=cart_at(p)
			if slot>=0:return "car/"+str(slot)
			for n in r.rack.size():
				if r.visible_rack(n) and box(BLOCKS[n],Vector2(154,131)).has_point(p):return "rack/"+str(n)
	# 原有直接命中优先；未命中时仅对底栏非破坏性按钮、底部积木与选站底排在可见底边（<=748）向下容错。
	for id in buttons(g):
		if edge_expandable(g,id) and _bottom_edge_hit(g,CONTROLS[id],p):return id
	if r.page=="map":
		for n in 14:
			if _bottom_edge_hit(g,box(marker(n),Vector2(82,110)),p):return "station/"+str(n)
	elif not (r.page=="history" and r.seats==Journal.EMPTY):
		for n in r.rack.size():
			if r.visible_rack(n) and _bottom_edge_hit(g,box(BLOCKS[n],Vector2(154,131)),p):return "rack/"+str(n)
	return ""
