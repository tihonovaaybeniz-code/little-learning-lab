extends RefCounted
## 每张底板独立记录。选中的轮子为正数，先点过的空窝记作负数，零表示手里没有东西。
const Plans=preload("res://math/invention/plans.gd")
const Train=preload("res://math/invention/train.gd")
const UNDO_LIMIT:=10
const FLOWERS:=6
var card:Plans
var slots:Array
var hand:=1
var turns:=0
var water:=0
var flowers:=[]
var pick:=0
var best:=[]
var history:=[]
var train:Dictionary

func _init(index:int) -> void:
	card=Plans.new(index)
	slots=card.blank()
	for k in card.gates.size():flowers.append((index+2*k)%FLOWERS)
	train=Train.assemble(card,slots)

func _state() -> Array:
	return [slots.duplicate(),hand,turns,water,flowers.duplicate()]

func _remember() -> void:
	history.append(_state())
	while history.size()>UNDO_LIMIT:history.pop_front()

func _place(state:Array) -> void:
	slots=state[0]
	hand=state[1]
	turns=state[2]
	water=state[3]
	flowers=state[4]
	train=Train.assemble(card,slots)

func undo() -> bool:
	if history.is_empty():return false
	_place(history.pop_back())
	pick=0
	return true

func fit(row:Array,checked:Dictionary) -> void:
	pick=0
	if slots==row:return
	_remember()
	slots=row
	train=checked
	water=0

func swap_flower(k:int) -> void:
	_remember()
	flowers[k]=(flowers[k]+1)%FLOWERS

func reverse() -> void:
	_remember()
	hand=-hand
	water&=train.wet[hand+1]

func spin(way:int) -> void:
	# 只有手势正式松开才拨动水斗。整圈结束后保存相位，演出本身不再写盘。
	if way!=hand:
		_remember()
		hand=way
	turns=posmod(turns+hand,Train.PERIOD)
	water=train.wet[hand+1]
	if water==card.all:best=[slots.duplicate(),hand]
	pick=0

func state_key() -> String:
	if pick>0:return "pick"+str(pick)
	if pick<0:return "pin"+str(-pick)
	if water==card.all:return "bloom"
	if water!=0:return "half"
	if slots.count(0)==slots.size():return "empty"
	var status:=Train.status(card,train,hand)
	return "part" if status in ["try","half"] else status

func snapshot() -> Dictionary:
	return {"state":_state(),"pick":pick,"best":best.duplicate(true),"undo":history.duplicate(true)}

static func whole(value,lo:int,hi:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value) and value>=lo and value<=hi and floorf(value)==value

static func _numbers(values,count:int,hi:int) -> Array:
	if not values is Array or values.size()!=count:return []
	var out:=[]
	for value in values:
		if not whole(value,0,hi):return []
		out.append(int(value))
	return out

func _read_state(input) -> Array:
	if not input is Array or input.size()!=5:return []
	var row:=_numbers(input[0],card.holes,3)
	var beds:=_numbers(input[4],card.gates.size(),FLOWERS-1)
	if row.is_empty() or beds.is_empty():return []
	if not whole(input[1],-1,1) or input[1]==0:return []
	if not whole(input[2],0,Train.PERIOD-1) or not whole(input[3],0,card.all):return []
	var body:=Train.assemble(card,row)
	if body.issue!="":return []
	var wet:=int(input[3])
	if wet!=0 and wet!=body.wet[int(input[1])+1]:return []
	if wet==card.all and best.is_empty():return []
	return [row,int(input[1]),int(input[2]),wet,beds]

func read(input) -> bool:
	if not input is Dictionary or input.size()!=4:return false
	if not input.get("best") is Array or input.best.size() not in [0,2]:return false
	if not input.best.is_empty():
		var row:=_numbers(input.best[0],card.holes,3)
		if row.is_empty() or not whole(input.best[1],-1,1) or input.best[1]==0:return false
		var body:=Train.assemble(card,row)
		if body.issue!="" or not Train.ready(card,body,int(input.best[1])):return false
		best=[row,int(input.best[1])]
	var state:=_read_state(input.get("state"))
	if state.is_empty() or not whole(input.get("pick"),-card.holes,3):return false
	_place(state)
	pick=int(input.pick)
	if pick<0 and slots[-pick-1]!=0:return false
	if not input.get("undo") is Array or input.undo.size()>UNDO_LIMIT:return false
	for previous in input.undo:
		var saved:=_read_state(previous)
		if saved.is_empty():return false
		history.append(saved)
	return true
