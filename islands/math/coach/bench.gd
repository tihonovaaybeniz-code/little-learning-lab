extends RefCounted
## 两次修理共用规则，第二件玩具会改变数量、方位、间隔或起点。
## 动作的 x 是零件盘编号或出发点，y 是落点。没有来源的轻点用 -1。
enum {CART,HARES,LOCK,BELLS,GLOW,GATE,PATTERN,TRAIN,CRANE,ACORN,MIRROR,OVEN,
	SUB,COIN,FERRY,POST,TAPE,BLOCKS,WHALE,WEIGH,CLOCK,SHARE,WEATHER,CAMP}
enum Rule {FIT,SWAP,LIGHT,TURN,ADD,DIVIDE,REFLECT,POP,SAIL,MAIL,MEASURE,LEVEL,HOUR,GAP}
const NONE:=Vector2i(-1,-1)
const SOUND:=["snap","basket","door","toy","pop","block","stamp","block","block",
	"basket","pop","stamp","bubble","coin","splash","stamp","snip","block","pour",
	"scale","toy","basket","block","snap"]
var world:int
var example:int
var second:bool
var mode:Rule
var cells:=[]
var aim:=[]
var tools:=[]
var marks:=[]
var cols:=0
var value:=0
var goal:=0
var anchor:=0
var stock:=0
var unit:=1
var locked:=0
var look:=0
var first:=NONE
var prior:=[]
var changed:=0

func _init(island:int,number:int,other:bool=false) -> void:
	world=clampi(island,0,CAMP)
	example=posmod(number,3)
	second=other
	var k:=example
	match world:
		CART,CAMP:
			mode=Rule.FIT
			tools=[0,1]
			_slots(k+2+int(second))
		HARES:
			mode=Rule.FIT
			tools=[0]
			_slots(k+2+2*int(second))
			if second:cells[0]=0
		LOCK:
			mode=Rule.FIT
			# 同色异形和同形异色并列摆放，必须同时看两条线索。
			tools=[0,1,3,4]
			aim=([[3,1,0],[0,4,3,1],[1,3,4,0]] if second else [[0,4],[3,1,0],[0,3,4,1]])[k].duplicate()
			_slots(aim.size())
		BELLS:
			mode=Rule.SWAP
			cells=([[1,4,2,3],[2,4,1,3],[3,1,5,2,4]] if second else [[2,3,1],[4,2,1,3],[2,5,4,1,3]])[k].duplicate()
			aim=cells.duplicate()
			aim.sort()
			if second:aim.reverse()
		GLOW,SUB:
			mode=Rule.LIGHT if world==GLOW else Rule.POP
			if world==GLOW:
				goal=([4,7,6] if second else [3,5,0])[k]
				_slots(5 if goal<=5 else 10,0)
				if goal==0:
					for i in 3:cells[i]=1
			else:
				goal=([1,3,4] if second else [2,0,5])[k]
				_slots(([5,7,10] if second else [4,6,9])[k],1)
			value=cells.count(1)
		GATE:
			mode=Rule.TURN
			aim=([[1,3,2],[2,3,1],[3,2,1,3]] if second else [[0,1],[2,0,3],[0,2,3,1]])[k].duplicate()
			for i in aim.size():cells.append(posmod(aim[i]-1-(i+k)%2*int(i!=0),4))
		PATTERN:
			mode=Rule.FIT
			tools=[0,1,2] if k==2 else [0,1]
			var group:Array=([[1,0],[1,1,0],[2,0,1]] if second else [[0,1],[0,0,1],[0,1,2]])[k]
			# 保留两个观察单位，让孩子先找重复，再接着印。
			aim=group+group+group
			locked=group.size()*2
			if second and k==0:aim+=group
			cells=aim.duplicate()
			for i in range(locked,cells.size()):cells[i]=-1
		TRAIN:
			mode=Rule.SWAP
			locked=2
			unit=2 if k==2 else 1
			var head:int=([7,15,20] if second else [1,6,2])[k]
			for i in 5:aim.append(head+i*unit*(-1 if second else 1))
			cells=[aim[0],aim[1],aim[3],aim[4],aim[2]]
		CRANE,OVEN,COIN,WHALE,WEIGH:
			mode=Rule.ADD
			_slots(1)
			tools=[1,2]
			match world:
				CRANE:
					goal=[4,5,6][k]+int(second)
					if k>0:tools.append(3)
				OVEN:
					marks=([[3,2],[2,5],[6,4]] if second else [[2,1],[2,3],[3,5]])[k].duplicate()
					goal=marks[0]+marks[1]
				COIN:
					goal=([4,7,10] if second else [3,6,8])[k]
					if k>0:tools.append(5)
				WHALE:goal=([4,5,7] if second else [3,6,5])[k]
				WEIGH:goal=([4,6,7] if second else [3,5,6])[k]
		ACORN,SHARE:
			mode=Rule.DIVIDE
			tools=[0]
			if world==ACORN:
				_slots(2,0)
				goal=[3,5,7][k]+int(second)
			else:
				_slots(2+int(second)+int(k==2),0)
				unit=3 if k==1 else 2
				goal=cells.size()*unit
			stock=goal
		MIRROR:
			mode=Rule.REFLECT
			cols=3 if second else 6
			_slots(18 if not second else 12,0)
			marks=([[0,4,2],[1,2,3,5],[0,1,3,5]] if second else [[1,8],[0,7,14],[2,6,13,14]])[k].duplicate()
			for i in marks:
				cells[i]=1
				aim.append(opposite(i))
		FERRY:_sailing()
		POST:
			mode=Rule.MAIL
			cols=3
			_slots(9,-1)
			marks=[2,0,1] if second else [0,1,2]
			aim=([[0,4,8],[7,0,5],[4,6,2]] if second else [[0,4],[5,6,1],[7,0,5]])[k].duplicate()
		TAPE:
			mode=Rule.MEASURE
			anchor=[2,4,1][k] if second else 0
			goal=anchor+([4,3,5] if second else [3,4,5])[k]
			_slots(9)
		BLOCKS:
			mode=Rule.LEVEL
			cells=([[1,5,3],[1,3,5],[5,3,1]] if second else [[4,2,3],[5,1,3],[1,4,4]])[k].duplicate()
			goal=3
		CLOCK:
			mode=Rule.HOUR
			_slots(1)
			value=([11,22,23] if second else [16,23,13])[k]
			goal=posmod(value+2+k,24)
		WEATHER:
			mode=Rule.GAP
			cells=([[2,4],[1,4],[1,5]] if second else [[3,2],[4,2],[5,2]])[k].duplicate()
			marks=cells.duplicate()
			goal=cells.max()-cells.min()

func _slots(n:int,empty:int=-1) -> void:
	cells.resize(n)
	cells.fill(empty)

func _sailing() -> void:
	mode=Rule.SAIL
	cols=4
	cells=[]
	_slots(12,0)
	tools=[]
	# 每张水道留有回头路。船的起点、灯塔和第一块石头都随场景变化。
	value=([3,11,7] if second else [0,8,4])[example]
	goal=([8,0,8] if second else [11,3,11])[example]
	marks=([[2,6],[7,6,3],[6,9,10]] if second else [[5],[6,1],[5,8,9]])[example].duplicate()
	for stone in marks:cells[stone]=1

func opposite(i:int) -> int:
	var row:=i/cols
	return (3-row)*cols+i%cols if second else row*cols+cols-1-i%cols

func finished() -> bool:
	match mode:
		Rule.FIT:return not cells.has(-1) and world!=CAMP
		Rule.SWAP,Rule.TURN:return cells==aim
		Rule.DIVIDE:return stock==0
		Rule.REFLECT:
			for i in aim:
				if cells[i]==0:return false
			return true
		Rule.MAIL:return value==aim.size()
		Rule.LEVEL:return cells.min()==cells.max()
		_:return value==goal

func _adjacent(a:int,b:int) -> bool:
	return absi(a%cols-b%cols)+absi(a/cols-b/cols)==1

func _address() -> int:
	var mark:int=aim[value]
	return mark%3*3+marks.find(mark/3)

# 先判定再改状态。留一颗给另一只松鼠，避免孩子走进分无可分的死角。
func issue(a:Vector2i) -> String:
	var x:=a.x
	var y:=a.y
	if finished() or y<0 or y>=cells.size():return "guide"
	if not tools.is_empty() and (x<0 or x>=tools.size()):return "pick"
	match mode:
		Rule.FIT:
			if cells[y]>=0:return "occupied"
			if not aim.is_empty() and aim[y]!=tools[x]:return "locked" if world==LOCK else "print"
		Rule.SWAP:
			if mini(x,y)<locked:return "fixed" if locked>0 else "swap"
			if x>=cells.size() or x==y:return "swap"
		Rule.TURN:
			if cells[y]==aim[y]:return "occupied"
		Rule.ADD:
			if value+tools[x]>goal:return "full"
		Rule.DIVIDE:
			if world==ACORN and stock==1 and cells[y]>0 and cells.has(0):return "each"
			if world==SHARE and cells[y]>=unit:return "fair"
		Rule.REFLECT:
			if cells[y]>0:return "occupied"
			if not y in aim:return "mirror"
		Rule.POP:
			if cells[y]==0:return "guide"
		Rule.SAIL:
			if cells[y]:return "reef"
			if not _adjacent(value,y):return "near"
		Rule.MAIL:
			if y!=_address():return "aim"
		Rule.MEASURE:
			if y<=anchor:return "cut"
			if y!=goal:return "short" if y<goal else "long"
		Rule.LEVEL:
			if x<0 or x>=cells.size() or cells[x]<=cells[y]:return "high"
		Rule.GAP:
			if cells[y]>=cells[1-y]:return "low"
	return ""

func _save() -> void:
	if prior.size()>=64:prior.pop_front()
	prior.append([mode,cells.duplicate(),tools.duplicate(),marks.duplicate(),value,goal,
		stock,cols,look,first,changed])

func undo() -> bool:
	if prior.is_empty():return false
	var old:Array=prior.pop_back()
	mode=old[0]
	cells=old[1]
	tools=old[2]
	marks=old[3]
	value=old[4]
	goal=old[5]
	stock=old[6]
	cols=old[7]
	look=old[8]
	first=old[9]
	changed=old[10]
	return true

func perform(a:Vector2i,child:bool=true) -> String:
	var problem:=issue(a)
	if problem!="":return problem
	if child:
		_save()
		if first==NONE:first=a
		changed+=1
	var x:=a.x
	var y:=a.y
	match mode:
		Rule.FIT:
			cells[y]=tools[x]
			if world==CAMP and not cells.has(-1):
				look=cells[0]
				_sailing()
		Rule.SWAP:
			var temp:int=cells[x]
			cells[x]=cells[y]
			cells[y]=temp
		Rule.LIGHT,Rule.POP:
			cells[y]=1-cells[y]
			value=cells.count(1)
		Rule.TURN:cells[y]=(cells[y]+1)%4
		Rule.ADD:
			marks.append(tools[x])
			value+=tools[x]
		Rule.DIVIDE:
			cells[y]+=1
			stock-=1
		Rule.REFLECT:cells[y]=2
		Rule.SAIL,Rule.MEASURE:value=y
		Rule.MAIL:
			cells[y]=aim[value]
			value+=1
		Rule.LEVEL:
			cells[x]-=1
			cells[y]+=1
		Rule.HOUR:value=(value+1)%24
		Rule.GAP:
			cells[y]+=1
			value+=1
	return ""

# 提示只找下一步，允许绕路、换一种配币法或自由选择点亮灯泡的位置。
func _next_water() -> int:
	var queue:=[goal]
	var next:={goal:goal}
	while not queue.is_empty():
		var here:int=queue.pop_front()
		for i in cells.size():
			if cells[i] or next.has(i) or not _adjacent(i,here):continue
			next[i]=here
			if i==value:return here
			queue.append(i)
	return -1

func suggest() -> Vector2i:
	if finished():return NONE
	match mode:
		Rule.FIT:
			var spot:=cells.find(-1)
			return Vector2i(0 if aim.is_empty() else tools.find(aim[spot]),spot)
		Rule.SWAP:
			for i in range(locked,cells.size()):
				if cells[i]!=aim[i]:return Vector2i(cells.find(aim[i]),i)
		Rule.LIGHT,Rule.POP:return Vector2i(-1,cells.find(int(value>goal)))
		Rule.TURN:
			for i in aim.size():
				if aim[i]!=cells[i]:return Vector2i(-1,i)
		Rule.ADD:
			for i in range(tools.size()-1,-1,-1):
				if value+tools[i]<=goal:return Vector2i(i,0)
		Rule.DIVIDE:return Vector2i(0,cells.find(cells.min()))
		Rule.REFLECT:
			for i in aim:
				if cells[i]==0:return Vector2i(-1,i)
		Rule.SAIL:return Vector2i(-1,_next_water())
		Rule.MAIL:return Vector2i(-1,_address())
		Rule.MEASURE:return Vector2i(-1,goal)
		Rule.LEVEL:return Vector2i(cells.find(cells.max()),cells.find(cells.min()))
		Rule.HOUR:return Vector2i(-1,0)
		Rule.GAP:return Vector2i(-1,cells.find(cells.min()))
	return NONE

# 小伙伴记住孩子的第一步。可沿用时保留轮花、勺量、币种或起手方向，
# 换了条件则先比较，再自己调整，不能把留给孩子的收尾也一起做完。
func lesson_from(teacher) -> Dictionary:
	var old:Vector2i=teacher.first
	if world==HARES:
		cells[0]=-1
		cells[old.y]=0
	var action:=suggest()
	var compare:=-1
	match world:
		CART,CAMP:
			action=Vector2i(old.x,old.y)
		HARES:compare=old.y
		LOCK,PATTERN:
			# 仍然从老师喜欢的那一头开始。颜色或花样变了，需要换手里的工具。
			var right:bool=old.y*2>=teacher.cells.size()+teacher.locked
			var next:=cells.rfind(-1) if right else cells.find(-1)
			action=Vector2i(tools.find(aim[next]),next)
			if world==LOCK:compare=tools.find((aim[next]+3)%6)
		BELLS,TRAIN:
			# 交换两头都能排好。保留孩子习惯的起手顺序。
			if (old.x<old.y)!=(action.x<action.y):action=Vector2i(action.y,action.x)
		GATE:
			# 先修离示范位置最近、只差一次转动的尖角。
			for i in cells.size():
				if (cells[i]+1)%4==aim[i] and absi(i-old.y)<absi(action.y-old.y):action.y=i
		MIRROR:
			# 竖轴变横轴，先试着保留第一次示范离镜线的距离。
			var distance:=old.y%6-2
			for i in aim:
				if i/cols-1==mini(distance,2):
					action.y=i
					break
		GLOW,SUB:
			if issue(old)=="":action=old
		CRANE,OVEN,COIN,WHALE,WEIGH:
			if tools[old.x]<goal:action=Vector2i(old.x,0)
		ACORN:action=Vector2i(0,old.y)
		FERRY:compare=marks[0]
		POST:compare=aim[0]%3*3+aim[0]/3
		TAPE:action=Vector2i(-1,anchor)
		SHARE:action=Vector2i(0,cells.size()-1)
		WEATHER:compare=old.y
	return {"act":action,"compare":compare}

func follow(plan:Dictionary) -> String:
	# 剪刀先回到布边，量长度和落剪仍由孩子完成。
	if world==TAPE:
		value=anchor
		return ""
	return perform(plan.act,false)
