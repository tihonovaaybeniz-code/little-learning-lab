extends RefCounted
## 点按、提起一只鸭、描线互斥。普通按钮一旦滑开就取消，抬手时不会误触另一个按钮。
const Layout=preload("res://math/warmup/layout.gd")
const Book=preload("res://math/warmup/book.gd")
const Pen=preload("res://math/warmup/pen.gd")
var id:=""
var origin:=Vector2.ZERO
var point:=Vector2.ZERO
var dragging:=false
var valid:=false
var pen:=Pen.new()
var _carry:=false

func clear() -> void:
	id=""
	valid=false
	dragging=false
	_carry=false
	pen.clear()

func down(book:Book,p:Vector2,carry:bool) -> void:
	clear()
	id=Layout.hit(p,book)
	origin=p
	point=p
	valid=not id.is_empty()
	if id=="draw":pen.start(book.track(),book.page().marks,p)
	_carry=carry and (id.begins_with("duck/") or (id=="house" and not book.listening and book.ready() and
		(book.pond()<book.number or (book.number==0 and book.pond()==0))))

func move(book:Book,p:Vector2) -> void:
	point=p
	if id.is_empty():return
	if id=="draw":
		if not Layout.DRAW_AREA.has_point(p):
			clear()
			return
		pen.move(p)
		return
	var d:=p.distance_to(origin)
	if _carry:
		if d>24:dragging=true
		if dragging:
			var goal:=Layout.POND.grow(14) if id=="house" else Layout.HOUSE.grow(14)
			valid=goal.has_point(p) or (Layout.BOARD.has_point(p) and book.track().touches(p,68))
		else:valid=Layout.hit(p,book)==id
	elif id=="slide":
		valid=valid and Layout.BOARD.has_point(p)
		if d>24:dragging=true
		if dragging and not book.track().touches(p,72):valid=false
	else:valid=valid and d<=51 and Layout.hit(p,book)==id
