extends RefCounted
## 向右、向前各下降一层。E 表示向右，S 表示向孩子一侧，所有轨道都顺着重力。
## 每条样例路径用于制作图纸和给出提示；完成判断只看实际到达的小碗，允许其它可行搭法。
const COLS:=6
const ROWS:=4
const SIZE:=COLS*ROWS
const EAST:=0
const SOUTH:=1
const STRAIGHT:=1
const BEND:=2
const SWITCH:=3
const SORT:=4
const REPAIR:=0
const GUESS:=1
const DIVIDE:=2
const COLOR:=3
const FREE:=4
const MAX_BALLS:=6
# 前八组可直接切换，其余顺序用于把手工装置原样复制到自由工坊。
const DIRECT_QUEUES:=8
const QUEUES:=[[0],[1],[0,0],[0,1],[0,0,0],[1,0,0,1],[0,1,0,1,1],[0,0,1,1,0,1],
	[1,1,1],[0,0,0,0,0],[1,1,1,1,1],[1,0,0],[0,0,1,1],[1,0,1,1],[0,1,1,0,1]]
const GROUP_SIZES:=[6,6,6,6,3]

static func empty() -> Array:
	var grid:=[]
	grid.resize(SIZE)
	grid.fill(0)
	return grid

# 轨道编号 1—4 是四种普通部件。5—8 为交替拨片，9—12 为按色分球器。
# 两类机关各有两种入口和两种初始出口，翻拨片不改变入口。
static func piece(kind:int,into:int,out:int=0) -> int:
	if kind<1:return 0
	if kind<=BEND:return 1+(kind-1)*2+into
	return 5+(kind-SWITCH)*4+2*into+out

static func kind(code:int) -> int:
	if code<1:return 0
	if code<=4:return 1 if code<=2 else 2
	return SWITCH if code<=8 else SORT

static func entry(code:int) -> int:
	return (code-1)%2 if code<=4 else ((code-5)>>1)%2

static func exit_for(code:int,visits:int,hue:int) -> int:
	if code<=4:return entry(code) if code<=2 else 1-entry(code)
	return ((code-5)+(visits if code<=8 else hue))&1

static func flip(code:int) -> int:
	return 0 if code==0 else 1+((code-1)^1)

static func lane(into:int,out:int) -> int:
	return piece(STRAIGHT if into==out else BEND,into)

static func next_cell(k:int,out:int) -> int:
	if out==EAST:return k+1 if k%COLS<COLS-1 else -1
	return k+COLS

static func group_base(group:int) -> int:return group*6

static func _recipe(group:int,index:int,paths:Array,gates:Dictionary,holes:Array,turns:Array,balls:Array,targets:Array,spares:Dictionary={}) -> Dictionary:
	var result:=empty()
	var seen:={}
	for path in paths:
		var k:=0
		var dir:=EAST
		for j in path.length():
			var out:=EAST if path[j]=="E" else SOUTH
			var code:=lane(dir,out)
			if gates.has(k):
				var spec:Array=gates[k]
				code=piece(spec[0],dir,spec[1])
				seen[k]=true
			assert(k>=0 and k<SIZE and (result[k]==0 or result[k]==code),"图纸线路相交")
			result[k]=code
			k=next_cell(k,out)
			dir=out
		assert(k>=SIZE and k<SIZE+COLS,"轨道必须从下边到达小碗")
	assert(seen.size()==gates.size())
	for k in spares:
		assert(result[k]==0)
		result[k]=spares[k]
	var seed:=result.duplicate()
	var editable:=[]
	for k in holes:
		assert(seed[k]!=0)
		editable.append(k)
		seed[k]=0
	for k in turns:
		assert(seed[k]!=0 and k not in editable)
		editable.append(k)
		seed[k]=flip(seed[k])
	var tools:=[STRAIGHT,BEND]
	if group==REPAIR and index<2:tools=[STRAIGHT if index==0 else BEND]
	if group==GUESS:tools=[]
	if group==DIVIDE:tools.append(SWITCH)
	if group==COLOR:tools=[STRAIGHT,BEND,SORT]
	if group==FREE or (group==COLOR and index==5):tools=[STRAIGHT,BEND,SWITCH,SORT]
	if group==FREE:editable=range(SIZE)
	return {"id":"%d_%d"%[group,index],"group":group,"index":index,"seed":seed,"answer":result,
		"editable":editable,"tools":tools,"balls":balls,"targets":targets}

static func plans() -> Array:
	var out:=[]
	var fix:=[
		["ESSSS",[0],[],1],
		["EESSSS",[2],[],2],
		["SESSES",[6,13],[],2],
		["ESESESS",[1,7],[21],3],
		["EESSEESS",[1,8,14],[16],4],
		["SEEESESES",[0,7,9,15],[22,23],5],
	]
	for i in fix.size():
		var row:Array=fix[i]
		out.append(_recipe(REPAIR,i,[row[0]],{},row[1],row[2],[i%2],[row[3]]))
	# 固定的旁支从未连接发球口。沿球出发的方向观察，不能只凭哪只碗上面有轨道判断。
	var look:=[
		["SSSS",0,{8:2,14:2,20:2}],
		["EESSSS",2,{6:2,12:2,18:2,15:4,16:3,22:2}],
		["EESSSES",3,{6:4,7:3,13:2,19:2,16:4,17:3,23:2}],
		["SSEEEESS",4,{1:1,2:3,8:2,18:2,21:2}],
		["SESSES",2,{1:1,2:3,8:4,9:3,15:2,21:2,17:2,23:2}],
		["EESESEESS",5,{6:4,7:3,13:2,19:2,3:3,14:2,20:2,21:2}],
	]
	for i in look.size():
		var row:Array=look[i]
		out.append(_recipe(GUESS,i,[row[0]],{},[],[],[(i+1)%2],[row[1]],row[2]))
	# 前两台先感受轮流，再让孩子用奇数颗球比较哪边多一颗。最后一台会经过两级机关。
	out.append(_recipe(DIVIDE,0,["ESSSS","EEESSSS"],{1:[SWITCH,SOUTH]},[1],[],[0,0],[1,3]))
	out.append(_recipe(DIVIDE,1,["ESSSS","EESSSS"],{1:[SWITCH,EAST]},[],[1],[1,1,1],[2,1,2]))
	out.append(_recipe(DIVIDE,2,["ESSSS","ESEESSS"],{7:[SWITCH,SOUTH]},[7,9],[],[0,0,0],[1,3,1]))
	out.append(_recipe(DIVIDE,3,["EESESSS","EEEEESSSS"],{2:[SWITCH,EAST]},[8,11],[2],[0,0,0,0,0],[5,3,5,3,5]))
	out.append(_recipe(DIVIDE,4,["SSESS","SEEESESS"],{6:[SWITCH,SOUTH]},[6,13,15],[16],[1,1,1,1,1],[1,4,1,4,1]))
	out.append(_recipe(DIVIDE,5,["SSSS","EESSSS","EEEEESSSS"],{0:[SWITCH,EAST],2:[SWITCH,EAST]},[0,2,5,14],[],[0,0,0,0,0],[5,0,2,0,5]))
	# 红色球带心形，蓝色球带星形。按类别分流时，即使同色连续到达也不能送错家。
	out.append(_recipe(COLOR,0,["ESSSS","EEESSSS"],{1:[SORT,SOUTH]},[],[1],[0,1],[1,3]))
	out.append(_recipe(COLOR,1,["SSSS","SESSS"],{6:[SORT,EAST]},[6],[],[1,0,0],[0,1,1]))
	out.append(_recipe(COLOR,2,["ESSSS","ESEESSS"],{7:[SORT,EAST]},[8,13],[7],[0,0,1,1],[3,3,1,1]))
	out.append(_recipe(COLOR,3,["EESSSS","EESESEESS"],{8:[SORT,SOUTH]},[8,15,16],[17],[1,0,1,1],[5,2,5,5]))
	out.append(_recipe(COLOR,4,["SSEESS","SEEESESES"],{6:[SORT,EAST]},[12,13,15,22],[6],[0,1,1,0,1],[5,2,2,5,2]))
	out.append(_recipe(COLOR,5,["SSSS","EESSSS","EEEEESSSS"],{0:[SORT,SOUTH],2:[SWITCH,EAST]},[0,2,5,14],[],[0,1,1,0,1],[0,5,2,0,5]))
	for i in GROUP_SIZES[FREE]:out.append(_recipe(FREE,i,[],{},[],[],QUEUES[0],[]))
	return out
