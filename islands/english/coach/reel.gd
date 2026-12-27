extends RefCounted
## 小导演的胶片只在本局存在。两次不同示范组成排练，孩子决定哪一幕先搬进新布景。
const Lines=preload("res://english/coach/lines.gd")
enum Part { TEACH, COMPARE, EDIT, STAGE, ENCORE }
const NAMES:=["teach","compare","edit","stage","encore"]
var world:=0
var number:=0
var part:=Part.TEACH
var pair:=[]
var order:=[]
var opening:=-1
var last:=-1
var completed:=0

func start(index:int) -> void:
	world=clampi(index,0,Lines.PLAYS.size()-1)
	completed=0
	_load(0)

func _load(n:int) -> void:
	number=n
	pair=Lines.reel(world,n)
	order.clear()
	last=-1
	opening=-1
	part=Part.TEACH

func another() -> void:
	if part==Part.ENCORE:_load((number+1)%Lines.reel_count(world))

func staged() -> bool:
	return part>=Part.STAGE

func guide() -> String:
	var play:Array=Lines.PLAYS[world]
	return [play[2],play[3],Lines.REEL,play[4],Lines.ENCORE][part]

func title() -> String:
	return Lines.PLAYS[world][0]

func lead() -> int:
	return 1 if staged() else 0

func dialogue(side:int) -> Array:
	return Lines.scene(pair[side],staged())

func action(side:int) -> String:
	return pair[side][0]

func hint_side() -> int:
	# 首岛默认先让朋友相见。孩子仍可从告别开始，再拍团聚的结局。
	if last<0:return 0
	if part==Part.EDIT:return order[0]
	return 1-last

func cut(slot:int) -> bool:
	# 允许在正式表演前改选开场。换片本身不能替代孩子在新布景上的操作。
	if part not in [Part.EDIT,Part.STAGE] or slot<0 or slot>=order.size():return false
	var changed:=part==Part.EDIT
	opening=order[slot]
	last=opening
	part=Part.STAGE
	return changed

func perform(side:int) -> bool:
	# 重听不补拍另一格。开场胶片放入后，须亲手在新场景改变一次情境。
	if side not in [0,1]:return false
	match part:
		Part.TEACH:
			order.append(side)
			part=Part.COMPARE
		Part.COMPARE:
			if side!=order[0]:
				order.append(side)
				part=Part.EDIT
		Part.STAGE:
			if side!=opening:
				completed+=1
				part=Part.ENCORE
				last=side
				return true
	last=side
	return false

func flag() -> String:
	var frames:=""
	for side in order:frames+=str(side)
	return "e%02d.%d.%s.%s.%d.%d.%d"%[world+1,number+1,NAMES[part],frames if frames!="" else "-",opening,last,completed]
