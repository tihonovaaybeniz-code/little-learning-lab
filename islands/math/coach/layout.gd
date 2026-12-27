extends RefCounted
## 教具、触点、小夹爪和手势提示共用一份几何。坐标以主界面的逻辑像素计。
const B=preload("res://math/coach/bench.gd")
const Clay=preload("res://islets/pottery.gd")
const PORT:=Rect2(24,101,1232,596)
const WORK:=Rect2(185,123,906,413)
const ROBOT:=Vector2(1162,207)
const BEFORE:=Vector2(115,231)
const REWIND:=Vector2(1149,610)
const ANOTHER:=Vector2(640,615)
const SPRING:=Vector2(640,608)
const EMPTY:=-1
const UNDO:=-2
const AGAIN:=-3
const PLAY:=-4
const HINT:=-5
const MEMORY:=-6
const TRAY:=100
var slots:=[]
var shelf:=[]
var boxes:=[]
var spacing:=0.0
var mid:=Vector2.ZERO

static func camera() -> Transform3D:
	return Transform3D(Clay.FACE,Clay.VIEW*1550-Clay.FACE.y*(PORT.get_center().y-Clay.FOCUS.y))

func _row(n:int,each:float,y:float,span:float=745.0,x:float=640.0) -> void:
	spacing=minf(each,span/maxi(1,n-1))
	mid=Vector2(x,y)
	for i in n:slots.append(mid+Vector2((i-(n-1)*.5)*spacing,0))

func _grid(n:int,cols:int,dx:float,dy:float,y:float,x:float=640.0) -> void:
	mid=Vector2(x,y)
	var rows:=ceili(float(n)/cols)
	for i in n:
		var count:=mini(cols,n-i/cols*cols)
		slots.append(mid+Vector2((i%cols-(count-1)*.5)*dx,(i/cols-(rows-1)*.5)*dy))
	spacing=dx

func build(b:B) -> void:
	slots=[]
	boxes=[]
	shelf=[]
	var n:=b.cells.size()
	var size:=Vector2(155,155)
	if b.mode==B.Rule.SAIL:
		_grid(n,b.cols,180,113,328)
		size=Vector2(179,113)
	else:
		match b.world:
			B.CART,B.CAMP:
				_row(n,260,422,680)
				size=Vector2(171,165)
			B.HARES:
				_row(n,235,351,760)
				for i in n:slots[i].y+=(-19 if i%2==0 else 19)*int(b.second)
				size=Vector2(159,231)
			B.LOCK:
				_row(n,198,338)
				size=Vector2(182,197)
			B.BELLS:
				_row(n,170,314)
				size=Vector2(167,295)
			B.GLOW,B.SUB:
				_grid(n,5,150,122,369 if n<=5 else 359)
				size=Vector2(145,121 if n>5 else 155)
			B.GATE:
				_row(n,202,341)
				size=Vector2(185,190)
			B.PATTERN:
				_row(n,122,346,784)
				size=Vector2(spacing,146)
			B.TRAIN:
				_row(n,155,359)
				size=Vector2(154,193)
			B.CRANE:
				_row(1,1,269)
				size=Vector2(805,206)
			B.ACORN:
				_row(2,432,357)
				size=Vector2(358,263)
			B.MIRROR:
				if b.second:
					_grid(n,b.cols,148,94,324)
					size=Vector2(146,94)
				else:
					_grid(n,b.cols,123,111,325)
					size=Vector2(122,111)
			B.OVEN:
				_row(1,1,389)
				size=Vector2(836,160)
			B.COIN,B.WHALE:
				_row(1,1,346)
				size=Vector2(593,302)
			B.POST:
				_grid(n,b.cols,142,100,369,757)
				size=Vector2(140,99)
			B.TAPE:
				_row(n,87,374)
				size=Vector2(87,236)
			B.BLOCKS:
				_row(n,239,325)
				size=Vector2(213,332)
			B.WEIGH:
				_row(1,1,280-48.0*(b.goal-b.value)/b.goal,1,423 if b.second else 857)
				size=Vector2(319,218)
			B.CLOCK:
				_row(1,1,322,1,808)
				size=Vector2(365,365)
			B.SHARE:
				_row(n,274,362,681)
				size=Vector2(215,214)
			B.WEATHER:
				_row(2,362,316)
				size=Vector2(270,368)
	for p in slots:boxes.append(Rect2(p-size*.5,size))
	for i in b.tools.size():shelf.append(Vector2(640+(i-(b.tools.size()-1)*.5)*172,609))

func point(index:int) -> Vector2:
	match index:
		UNDO:return REWIND
		AGAIN:return ANOTHER
		HINT:return ROBOT
		MEMORY:return BEFORE
		PLAY:return WORK.get_center()
	if index>=TRAY:return shelf[index-TRAY]
	if index>=0:return slots[index]
	return Vector2.ZERO

func cell(p:Vector2,pad:float=0.0) -> int:
	# 扩大松手容错时，相邻触区的重叠部分交给最近的中心。
	var near:=INF
	var best:=EMPTY
	for i in slots.size():
		if not boxes[i].grow(pad).has_point(p):continue
		var d:=p.distance_squared_to(slots[i])
		if d<near:
			near=d
			best=i
	return best

func hit(b:B,p:Vector2,done:bool) -> int:
	if not PORT.has_point(p):return EMPTY
	if p.distance_to(ROBOT)<77:return HINT
	if b.second and p.distance_to(BEFORE)<77:return MEMORY
	if done:
		if p.distance_to(ANOTHER)<77:return AGAIN
		if WORK.has_point(p):return PLAY
		return EMPTY
	if not b.prior.is_empty() and p.distance_to(REWIND)<73:return UNDO
	for i in shelf.size():
		if p.distance_to(shelf[i])<76:return TRAY+i
	if b.world==B.CLOCK and p.distance_to(SPRING)<73:return 0
	return cell(p)

func path(b:B,a:Vector2i) -> Array:
	var to:=point(a.y)
	if a.x>=0:
		var from:=point(a.x if shelf.is_empty() else TRAY+a.x)
		return [from,from] if b.mode==B.Rule.ADD else [from,to]
	match b.mode:
		B.Rule.SAIL:return [point(b.value),to]
		B.Rule.MEASURE:return [point(b.value),to]
		B.Rule.HOUR:return [SPRING,SPRING]
		B.Rule.REFLECT:return [point(b.opposite(a.y)),to]
		_:return [to,to]
