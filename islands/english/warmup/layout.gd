extends RefCounted
## 同一组锚点用于触摸、软陶投影、邮票描线和练习册。所有输入均为主控换算后的 1280×720 坐标。
const AREA:=Rect2(0,96,1280,504)
const CAMERA:=Basis(Vector3.RIGHT,-.212)
const MID:=Vector2(640,305)
const PAPER:=Rect2(338,116,604,466)
const WRITE:=Rect2(318,100,638,495)
const REACH:=Rect2(285,96,710,504)
const SOURCE:=Rect2(22,104,290,478)
const LOWER:=Vector2(228,375)
const TOY:=Rect2(958,106,298,200)
const BOX:=Rect2(958,306,298,276)
const SLOT:=Vector2(1090,355)
const DISPLAY:=Vector2(1090,217)
const LETTER:=Rect2(399,219,482,284)
const RECEIPT:=Rect2(362,154,556,394)
const RETURN:=Rect2(477,606,326,86)
const FOOT:=[Rect2(45,607,238,84),Rect2(324,607,260,84),Rect2(631,607,258,84),Rect2(930,607,292,84)]
const ACTIONS:=["previous","album","again","next"]
# 宽屏与 16:10 平板底部扩展带上限，仅在实际可见 bounds 内生效，不动视觉排版。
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

static func world(p:Vector2,z:float=0.0) -> Vector3:
	return offset(p-AREA.get_center(),z)

static func offset(delta:Vector2,z:float=0.0) -> Vector3:
	return CAMERA*Vector3(delta.x,-delta.y,z)

static func screen(p:Vector3) -> Vector2:
	return AREA.get_center()+Vector2(p.x,-p.dot(CAMERA.y))

static func stamp(i:int,total:int) -> Rect2:
	var gap:=146.0 if total==4 else 190.0
	var size:=Vector2(gap-14,246)
	return Rect2(Vector2(640+gap*(i-(total-1)*.5),360)-size*.5,size)

static func ticket(i:int) -> Rect2:
	var row:=i/7 if i<14 else (i-14)/6+2
	var col:=i%7 if i<14 else (i-14)%6
	return Rect2(640+(col-(3.0 if i<14 else 2.5))*165-76,168+104*row,152,92)

static func candidate(book,p:Vector2) -> int:
	for i in book.choices.length():
		if stamp(i,book.choices.length()).has_point(p):return i
	return -1

static func receiver(p:Vector2) -> bool:
	return BOX.has_point(p) or TOY.has_point(p)

static func hit(g,p:Vector2) -> String:
	if not p.is_finite():return ""
	if g.album:
		if RETURN.has_point(p):return "back"
		for i in 26:
			if ticket(i).has_point(p):return "pick"+str(i)
		if _bottom_edge_hit(g,RETURN,p):return "back"
		return ""
	for i in FOOT.size():
		if FOOT[i].has_point(p):return ACTIONS[i]
	if SOURCE.has_point(p):return "source"
	if TOY.has_point(p):return "toy"
	if BOX.has_point(p):return "box"
	var b=g.book
	match b.phase:
		b.FIND:
			var index:=candidate(b,p)
			if index>=0:return "card"+str(index)
		b.TRACE:
			if WRITE.has_point(p):return "pen"
		b.SEAL:
			if LETTER.grow(16).has_point(p):return "letter"
		b.SENT:
			if RECEIPT.has_point(p):return "read"
	# 原有直接命中优先；未命中时仅对非破坏性底栏键在可见屏内向下外延，横向不扩张防串触。
	# "again" 在写字/封信阶段单击即重置在途作品，严禁屏外扩展防扶平板底边误清空。
	for i in FOOT.size():
		if ACTIONS[i]=="again":continue
		if _bottom_edge_hit(g,FOOT[i],p):return ACTIONS[i]
	return ""
