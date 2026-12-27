extends RefCounted
## 一座工地的搭建状态。动作只有整块成功后才入历史，拖到一半和非法摆放都不改变原作。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const Guide=preload("res://math/outing/guide.gd")
const MAX_HISTORY:=40
const MAX_BEADS:=15
var card:Dictionary
var stack:Array
var cells:Array
var stock:Dictionary
var side:int
var beads:=0
# 直接点过的方块与珠子一一配对。加号放入的未配对珠子也可参与估计。
var paired:=[]
var done:=false
var past:=[]
var future:=[]
var mark:=0

func _init(spec:Dictionary) -> void:
	card=spec
	stack=spec.seed.duplicate()
	side=spec.start_face
	_refresh()

func _refresh() -> void:
	cells=B.occupied(stack)
	stock=Guide.remaining(card,stack)
	mark+=1

func empty() -> bool:return stack==card.seed and beads==0
func correct() -> bool:return Guide.matches(card,stack,side,beads)
func advice() -> Dictionary:return Guide.advice(card,stack,side,beads)
func touchable() -> bool:return card.mode not in [C.COUNT,C.TURN]

func _snapshot() -> Array:return [stack.duplicate(),beads,paired.duplicate()]

func _change(old:Array) -> void:
	past.append(old)
	if past.size()>MAX_HISTORY:past.pop_front()
	future.clear()
	_refresh()

func reverse(redo:bool=false) -> bool:
	var source:Array=future if redo else past
	var dest:Array=past if redo else future
	if source.is_empty():return false
	dest.append(_snapshot())
	var record:Array=source.pop_back()
	stack=record[0]
	beads=record[1]
	paired=record[2]
	_refresh()
	return true

func reset() -> bool:
	if empty():return false
	var old:=_snapshot()
	stack=card.seed.duplicate()
	beads=0
	paired=[]
	_change(old)
	return true

func set_side(which:int) -> void:
	side=posmod(which,4)

func adjust(delta:int) -> bool:
	if card.mode!=C.COUNT:return false
	if beads+delta<0 or beads+delta>MAX_BEADS:return false
	var old:=_snapshot()
	beads+=delta
	while paired.size()>beads:paired.pop_back()
	_change(old)
	return true

func pair_block(index:int) -> bool:
	if card.mode!=C.COUNT or index<0 or index>=stack.size():return false
	var old:=_snapshot()
	if index in paired:
		paired.erase(index)
		beads-=1
	elif beads<MAX_BEADS:
		paired.append(index)
		beads+=1
	else:return false
	_change(old)
	return true

func take_reason(i:int) -> String:
	if i<0 or i>=stack.size():return "take"
	if i<card.fixed:return "fixed"
	if B.covered(i,stack,cells):return "blocked"
	return ""

func take(i:int) -> String:
	var why:=take_reason(i)
	if not why.is_empty():return why
	var old:=_snapshot()
	stack.remove_at(i)
	_change(old)
	return ""

func test_stack(skip:int=-1) -> Array:
	if skip<0:return stack
	var list:=stack.duplicate()
	list.remove_at(skip)
	return list

func test_grid(skip:int=-1) -> Array:
	return cells if skip<0 else B.occupied(test_stack(skip))

func check_piece(p:Array,skip:int=-1) -> String:
	if not touchable():return "fixed"
	if skip>=0:
		var why:=take_reason(skip)
		if not why.is_empty():return why
		if p[0]!=stack[skip][0] or p[5]!=stack[skip][5]:return "fixed"
	elif stock.get(p[0],0)<=0:return "empty"
	var pieces:=test_stack(skip)
	var grid:Array=cells if skip<0 else B.occupied(pieces)
	var reason:=B.conflict(p,card.size,pieces,grid)
	if reason!="":return reason
	var fall:=B.drop_piece(p[0],p[1],p[3],p[4],p[5],grid)
	if p[2]!=fall[2]:return "space"
	return ""

func put(p:Array,skip:int=-1) -> String:
	var reason:=check_piece(p,skip)
	if reason!="":return reason
	if skip>=0 and stack[skip]==p:return "same"
	var old:=_snapshot()
	if skip>=0:stack.remove_at(skip)
	stack.append(p.duplicate())
	_change(old)
	return ""

func bring(pieces:Array) -> bool:
	if card.mode!=C.FREE or stack==pieces:return false
	var valid:=validate(pieces,card)
	if valid.size()!=pieces.size():return false
	var old:=_snapshot()
	stack=valid
	_change(old)
	return true

func record() -> Array:
	var row:=[stack,side,beads,done]
	if not paired.is_empty():row.append(paired)
	return row

static func whole(value,a:int,b:int) -> bool:
	return (value is float or value is int) and value>=a and value<=b and value==int(value)

# 入档前把数值恢复成整数，检查固定地基、数量、朝向、承重和逐件可达性。
# 不能以「JSON 可以解析」代替作品完整性。
static func validate(raw:Array,spec:Dictionary) -> Array:
	if raw.size()>B.CELLS or raw.size()<spec.fixed:return []
	var pieces:=[]
	var remaining:Dictionary=spec.inventory.duplicate()
	# 边验证边记下已占格，避免满载展柜反复扫描同一批积木。
	var grid:=B.occupied([])
	for i in raw.size():
		var data=raw[i]
		if not data is Array or data.size()!=6:return []
		if not whole(data[0],0,B.TURNS.size()-1):return []
		var kind:=int(data[0])
		for field in [1,2,3]:
			if not whole(data[field],0,B.MAX_SIDE-1):return []
		if not whole(data[4],0,B.TURNS[kind]-1) or not whole(data[5],0,B.PAINT.size()-1):return []
		var piece:=B.make(kind,int(data[1]),int(data[2]),int(data[3]),int(data[4]),int(data[5]))
		if i<spec.fixed:
			if spec.seed[i]!=piece:return []
		else:
			if remaining.get(kind,0)<1:return []
			remaining[kind]-=1
		if B.conflict(piece,spec.size,pieces,grid)!="":return []
		if B.drop_piece(kind,piece[1],piece[3],piece[4],piece[5],grid)!=piece:return []
		pieces.append(piece)
		for cell in B.cells(piece):grid[B.index(cell)]=i
	return pieces

func restore(raw) -> bool:
	if not raw is Array or raw.size() not in [4,5] or not raw[0] is Array:return false
	if not whole(raw[1],0,3) or not whole(raw[2],0,MAX_BEADS if card.mode==C.COUNT else 0):return false
	if not raw[3] is bool or (card.mode==C.FREE and raw[3]):return false
	var valid:=validate(raw[0],card)
	if valid.size()!=raw[0].size() or valid.size()<card.fixed:return false
	var matches:=[]
	if raw.size()==5:
		if card.mode!=C.COUNT or not raw[4] is Array or raw[4].size()>raw[2]:return false
		for value in raw[4]:
			if not whole(value,0,valid.size()-1) or int(value) in matches:return false
			matches.append(int(value))
	paired=matches
	stack=valid
	side=int(raw[1])
	beads=int(raw[2])
	done=raw[3]
	past.clear()
	future.clear()
	_refresh()
	return true
