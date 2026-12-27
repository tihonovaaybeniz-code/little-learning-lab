extends RefCounted
## 绘制和取点共用坐标。先按下再松手才提交，取消、滑出舞台及按到主控按钮都放弃手势。
const Lines=preload("res://english/parade/lines.gd")
const SAFE:=Rect2(18,100,1244,608)
const CAST:=Rect2(15,112,126,113)
const CUE:=Rect2(154,114,290,98)
const UNDO:=Rect2(1013,114,106,98)
const PLAY:=Rect2(1131,114,128,98)
const DEMO:=Rect2(21,287,125,133)
const TEAM:=Rect2(1134,287,125,133)
const TRAY:=Rect2(19,537,1242,160)
const DRAG:=32.0
var key:=""
var index:=-1
var p:=Vector2.ZERO
var start:=Vector2.ZERO
var distance:=0.0
var drop:=""
var dest:=-1

static func card(i:int) -> Rect2:
	return Rect2(456+111*i,114,100,98)

static func pad(i:int) -> Rect2:
	return Rect2(42+242*i,551,228,131)

static func tag(i:int) -> Rect2:
	return Rect2(177+240*i,444,206,78)

static func hit(pos:Vector2,count:int) -> Array:
	if not SAFE.has_point(pos) or CAST.has_point(pos):return ["",-1]
	if PLAY.grow(5).has_point(pos):return ["play",-1]
	if UNDO.grow(5).has_point(pos):return ["undo",-1]
	if CUE.grow(5).has_point(pos):return ["cue",-1]
	for i in count:
		if card(i).grow(5).has_point(pos):return ["card",i]
	if DEMO.grow(8).has_point(pos):return ["demo",-1]
	if TEAM.grow(8).has_point(pos):return ["actor",Lines.ALL]
	# 身体和下方名牌整片都可点。左右两端给侧边按钮留出独立通道。
	if Rect2(160,226,960,305).has_point(pos):return ["actor",floori((pos.x-160)/240)]
	for i in 5:
		if pad(i).grow(7).has_point(pos):return ["pad",i]
	return ["",-1]

func clear() -> void:
	key=""
	index=-1
	distance=0
	drop=""
	dest=-1

func down(pos:Vector2,count:int) -> void:
	# 主控只送一根手指。异常的第二次按下不能替第一根手指提交。
	if not key.is_empty():
		clear()
		return
	clear()
	var item:=hit(pos,count)
	key=item[0]
	index=item[1]
	p=pos
	start=pos

func dragging() -> bool:
	return key in ["pad","card"] and distance>=DRAG

func update(pos:Vector2,count:int) -> void:
	if key.is_empty():return
	if not SAFE.has_point(pos) or CAST.has_point(pos):
		clear()
		return
	p=pos
	distance=maxf(distance,start.distance_to(pos))
	drop=""
	dest=-1
	if not dragging():return
	var item:=hit(pos,count)
	if item[0]=="actor":
		drop="give" if key=="pad" else "assign"
		dest=item[1]
	elif item[0]=="card" and (key!="card" or index!=item[1]):
		drop="change" if key=="pad" else "swap"
		dest=item[1]

func release(pos:Vector2,count:int) -> Array:
	update(pos,count)
	var result:=[]
	if not drop.is_empty():
		result=[drop,index,dest]
	elif key!="" and distance<DRAG and hit(pos,count)==[key,index]:
		result=[key,index,-1]
	clear()
	return result
