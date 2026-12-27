extends RefCounted
## 只比较题目要求的事实。影子图允许前后互换；拼板允许不同分块，不用坐标答案表卡住孩子。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")

static func matches(c:Dictionary,stack:Array,side:int=0,beads:int=0) -> bool:
	match c.mode:
		C.COPY:return B.map_mask(stack)==c.mask
		C.SHADOW:
			for plan in c.plans:
				if B.shadow(stack,c.size,plan.face)!=plan.shadow:return false
			return true
		C.TURN:
			var goal:Dictionary=c.plans[0]
			return B.silhouette_size(c.size,side)==goal.span and B.shadow(stack,c.size,side)==goal.shadow
		C.COUNT:return beads==c.request
	return false

static func remaining(c:Dictionary,stack:Array) -> Dictionary:
	var rest:Dictionary=c.inventory.duplicate()
	for i in range(c.fixed,stack.size()):
		var key:int=stack[i][0]
		rest[key]=rest.get(key,0)-1
	return rest

static func visible(face:int,t:Vector3i,size:Vector3i) -> int:
	var xy:=B.picture(t,size,face)
	return 1<<(xy.x+xy.y*4)

static func _offending(c:Dictionary,p:Array) -> bool:
	if c.mode==C.COPY:return (B.mask_of(p)&~int(c.mask))!=0
	for t in B.cells(p):
		for plan in c.plans:
			if (visible(plan.face,t,c.size)&plan.shadow)==0:return true
	return false

# 两种合法高度组合的逐格最大值仍满足同一组影子。若另有搭法，
# 当前作品必能加一块或撤去一块顶层方块而不改变影子。
# 仅在确实有另一种搭法时，才鼓励孩子再寻找别的答案。
static func other_shadow(c:Dictionary,stack:Array) -> bool:
	if c.mode!=C.SHADOW or not matches(c,stack):return false
	var grid:=B.occupied(stack)
	for i in range(c.fixed,stack.size()):
		if B.covered(i,stack,grid):continue
		var rest:=stack.duplicate()
		rest.remove_at(i)
		if matches(c,rest):return true
	for z in c.size.z:
		for x in c.size.x:
			var h:=B.height_at(grid,x,z)
			if h<c.size.y and not _offending(c,B.make(B.CUBE,x,h,z)):return true
	return false

static func _above(index:int,stack:Array,grid:Array) -> int:
	for t in B.cells(stack[index]):
		for y in range(B.MAX_SIDE-1,t.y,-1):
			var i:=B.index_at(grid,t.x,y,t.z)
			if i>=0 and i!=index:return _above(i,stack,grid)
	return index

# 所有影子要求都是正向包含关系。只要新加的每格都落在要求的影子里，
# 就能保留孩子已有的所有正确积木，最终一定可扩充到与范例的并集。
static func _shadow(c:Dictionary,stack:Array,grid:Array) -> Array:
	var prints:=[]
	for plan in c.plans:prints.append(B.shadow(stack,c.size,plan.face))
	var best:=[]
	var score:=-1.0
	for z in c.size.z:
		for x in c.size.x:
			var bottom:=B.height_at(grid,x,z)
			var gain:=0
			var projected:Array=prints.duplicate()
			for level in range(bottom,c.size.y):
				var t:=Vector3i(x,level,z)
				var legal:=true
				for j in c.plans.size():
					var plan:Dictionary=c.plans[j]
					var bit:=visible(plan.face,t,c.size)
					if (bit&plan.shadow)==0:
						legal=false
						break
					if (projected[j]&bit)==0:gain+=1
					projected[j]|=bit
				if not legal:break
				if gain<=0:continue
				var value:=float(gain)/(level-bottom+1)
				if (c.mask&(1<<B.index(t)))!=0:value+=.05
				if value>score:
					score=value
					best=B.make(B.CUBE,x,bottom,z)
	return best

# 拼图零件有库存。先解决脚下那一层，再叠放桥梁。只沿能把剩余零件放完的分支提示。
static func _cover(c:Dictionary,stack:Array,stock:Dictionary,failed:Dictionary) -> Array:
	var mask:=B.map_mask(stack)
	if mask==c.mask:return [true]
	var key:=[mask,stock.values()]
	if failed.has(key):return []
	var grid:=B.occupied(stack)
	for kind in stock:
		if stock[kind]<=0:continue
		for turn in B.TURNS[kind]:
			var size:=B.size_of(kind,turn)
			for z in c.size.z-size.z+1:
				for x in c.size.x-size.x+1:
					var p:=B.drop_piece(kind,x,z,turn,0,grid)
					if B.conflict(p,c.size,stack,grid)!="" or _offending(c,p):continue
					stack.append(p)
					stock[kind]-=1
					var next:=_cover(c,stack,stock,failed)
					stock[kind]+=1
					stack.pop_back()
					if not next.is_empty():return p
	failed[key]=true
	return []

static func _step(c:Dictionary,stack:Array,grid:Array) -> Array:
	if c.mode==C.SHADOW:return _shadow(c,stack,grid)
	if c.split:return _cover(c,stack.duplicate(),remaining(c,stack),{})
	for p in c.witness:
		if grid[B.index(B.origin(p))]<0:return p
	return []

static func advice(c:Dictionary,stack:Array,side:int=0,beads:int=0) -> Dictionary:
	if c.mode==C.FREE:return {"action":"free"}
	if matches(c,stack,side,beads):return {"action":"check"}
	if c.mode==C.TURN:
		for distance in range(1,3):
			for direction in [1,-1]:
				if matches(c,stack,posmod(side+distance*direction,4)):return {"action":"turn","dir":direction}
	if c.mode==C.COUNT:return {"action":"plus" if c.request>beads else "minus"}
	var grid:=B.occupied(stack)
	for i in range(stack.size()-1,c.fixed-1,-1):
		if _offending(c,stack[i]):return {"action":"take","index":_above(i,stack,grid)}
	var piece:=_step(c,stack,grid)
	if not piece.is_empty():return {"action":"place","piece":piece}
	# 错误分块可能使余下的缺口无法拼满。优先撤回能一步解围的零件。
	for i in range(stack.size()-1,c.fixed-1,-1):
		if B.covered(i,stack,grid):continue
		var rest:=stack.duplicate()
		rest.remove_at(i)
		if not _step(c,rest,B.occupied(rest)).is_empty():return {"action":"take","index":i}
	if stack.size()>c.fixed:return {"action":"take","index":stack.size()-1}
	return {"action":"check"}
