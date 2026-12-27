extends RefCounted
## 每个玩具只定义一处位置。立体模型、操作提示、手指落点和测试共用以下画布坐标。
const Book=preload("res://math/warmup/book.gd")
const PORT:=Rect2(0,96,1280,624)
const BOARD:=Rect2(303,107,514,470)
const DRAW_AREA:=Rect2(289,96,542,493)
const HOUSE:=Rect2(28,119,258,215)
const RESET:=Rect2(33,353,247,87)
const LISTEN:=Rect2(33,467,247,87)
const HEADER:=Rect2(853,112,378,82)
const POND:=Rect2(837,204,410,184)
const PLAY:=Rect2(849,454,386,108)
const PICK:=Rect2(381,436,358,96)
const GATE:=Vector2(157,220)
const CONTROLS:={"house":HOUSE,"reset":RESET,"listen":LISTEN,"speaker":HEADER,"play":PLAY}

static func digit(n:int) -> Rect2:
	return Rect2(40+110*n,598,100,100)

static func slot(i:int) -> Rect2:
	return Rect2(837+82*(i%5),204+92*(i/5),82,92)

static func duck(i:int) -> Vector2:
	return slot(i).get_center()

static func bubble(i:int) -> Vector2:
	return Vector2(404+78*(i%5),265+79*(i/5))

static func hit(p:Vector2,book:Book) -> String:
	if not p.is_finite() or not PORT.has_point(p):return ""
	for i in 11:
		if digit(i).has_point(p):return "digit/"+str(i)
	for key in CONTROLS:
		if CONTROLS[key].has_point(p):return key
	if BOARD.has_point(p):
		if book.listening:
			if book.trial>=0:return "pick" if PICK.has_point(p) else "bubbles"
			return "speaker"
		if not book.ready():return "draw"
		return "slide" if book.track().touches(p,55) else "help"
	if POND.has_point(p):
		if not book.listening and book.ready():
			for i in book.pond():
				if slot(i).has_point(p):return "duck/"+str(i)
		return "speaker"
	return ""
