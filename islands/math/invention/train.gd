extends RefCounted
## 一台无摩擦的外啮合直齿轮机。坐标、初相和传动比共用相同的节圆及齿数。
## 上板前先解全部连通分量，即使一个齿轮没接到摇把，也不允许穿模或卡住。
const Plans=preload("res://math/invention/plans.gd")
const TEETH:=[0,12,18,24]
const RADII:=[0.0,48.0,72.0,96.0]
const MODULE:=8.0
const ADDENDUM:=.88*MODULE
const DEDENDUM:=1.10*MODULE
const TOLERANCE:=.015
const SOCKET:=14.0
const PERIOD:=12

static func assemble(card:Plans,slots:Array) -> Dictionary:
	var sizes:=card.fixed+slots
	var n:=sizes.size()
	var links:=[]
	var signs:=[]
	var phase:=[]
	var powered:=[]
	for i in n:
		links.append([])
		signs.append(0)
		phase.append(0.0)
		powered.append(0)
		var size:int=sizes[i]
		for j in i:
			var other:int=sizes[j]
			var d:float=card.distance[i][j]
			if size==0 or other==0:
				if d<RADII[maxi(size,other)]+ADDENDUM+SOCKET:return {"issue":"crowd","at":[i,j]}
				continue
			var gap:float=d-RADII[size]-RADII[other]
			if absf(gap)<=TOLERANCE:
				links[i].append(j)
				links[j].append(i)
			elif gap<2*ADDENDUM+.1:return {"issue":"crowd","at":[i,j]}
	for root in n:
		if sizes[root]==0 or signs[root]!=0:continue
		var queue:=[root]
		signs[root]=1
		while not queue.is_empty():
			var a:int=queue.pop_back()
			if root==0:powered[a]=signs[a]
			for b in links[a]:
				# 以齿顶中心为零相位。两只轮子朝接触点的局部齿相相加必须是半个齿距。
				var first:int=TEETH[sizes[a]]
				var second:int=TEETH[sizes[b]]
				var phi:float=(first+second)*card.axis[a][b]+second*PI-PI-first*phase[a]
				if signs[b]!=0:
					if signs[b]==signs[a] or absf(wrapf(phi-second*phase[b],-PI,PI))>.001:
						return {"issue":"loop","at":[a,b]}
					continue
				phase[b]=wrapf(phi,-PI,PI)/second
				signs[b]=-signs[a]
				queue.append(b)
	var connected:=0
	var wet:=[0,0,0]
	for k in card.gates.size():
		var at_pump:int=powered[k+1]
		if at_pump==0:continue
		connected|=1<<k
		for hand in [-1,1]:
			if card.gates[k]==0 or card.gates[k]==at_pump*hand:wet[hand+1]|=1<<k
	return {"issue":"","sizes":sizes,"phase":phase,"powered":powered,"links":links,"connected":connected,"wet":wet}

static func angle(train:Dictionary,i:int,revolutions:float) -> float:
	# 正的手摇圈数沿屏幕顺时针。三维模型的局部 y 轴朝上，故角度取负。
	var kind:int=train.sizes[i]
	if kind==0:return 0.0
	return train.phase[i]-TAU*revolutions*train.powered[i]*TEETH[train.sizes[0]]/TEETH[kind]

static func ready(card:Plans,train:Dictionary,hand:int) -> bool:
	return train.wet[hand+1]==card.all

static func status(card:Plans,train:Dictionary,hand:int) -> String:
	if ready(card,train,hand):return "ready"
	if ready(card,train,-hand):return "wrong"
	if train.connected==card.all:return "repair"
	if train.wet[hand+1]!=0:return "half"
	return "try"

# 路径搜索只遍历能真实接触的邻轴，下一只轮径由当前轮径和轴距唯一决定。
# 各出口的路径合并后再查闭环，保证双花提示不会让孩子在两个出口之间来回拆。
static func _routes(card:Plans,node:int,target:int,sizes:Array,seen:int,out:Array) -> void:
	if node==target:
		out.append(sizes.slice(card.fixed.size()))
		return
	for next in sizes.size():
		if seen&(1<<next):continue
		var d:float=card.distance[node][next]
		var k:=roundi((d-RADII[sizes[node]])/Plans.UNIT)-1
		if k<1 or k>3 or absf(d-RADII[sizes[node]]-RADII[k])>TOLERANCE:continue
		var previous:int=sizes[next]
		if previous!=0 and previous!=k:continue
		sizes[next]=k
		_routes(card,next,target,sizes,seen|(1<<next),out)
		sizes[next]=previous

static func routes(card:Plans) -> Array:
	if not card.solutions.is_empty():return card.solutions
	var combos:=[card.blank()]
	for k in card.gates.size():
		var paths:=[]
		_routes(card,0,k+1,card.fixed+card.blank(),1,paths)
		var merged:=[]
		for a in combos:
			for b in paths:
				var row:Array=a.duplicate()
				var match_ok:=true
				for i in row.size():
					if a[i]!=0 and b[i]!=0 and a[i]!=b[i]:
						match_ok=false
						break
					row[i]=maxi(a[i],b[i])
				if match_ok and not merged.has(row):merged.append(row)
		combos=merged
	for slots in combos:
		var train:=assemble(card,slots)
		if train.issue!="":continue
		for hand in [1,-1]:
			if ready(card,train,hand):card.solutions.append([slots,hand])
	return card.solutions

static func _hints(card:Plans,slots:Array,hand:int) -> Array:
	# 保留不妨碍通水的支线。先比较必动的轮数，长路线不再反复试装。
	var options:=[]
	var cheapest:=card.holes+2
	var switches:=not card.gates.all(func(gate):return gate==0)
	for route in routes(card):
		if not switches and hand!=route[1]:continue
		var row:Array=route[0].duplicate()
		var cost:=0 if hand==route[1] else 1
		for j in row.size():
			if row[j]!=0 and row[j]!=slots[j]:cost+=1
		if cost>cheapest:continue
		var take:=-1
		for j in row.size():
			if row[j]!=0 or slots[j]==0:continue
			row[j]=slots[j]
			if assemble(card,row).issue=="":continue
			row[j]=0
			if take<0:take=j
			cost+=1
			if cost>cheapest:break
		if cost>cheapest:continue
		if cost<cheapest:
			options.clear()
			cheapest=cost
		options.append([row,route[1],take])
	# 同一摆法下每次重新拿起工具，只需换一条偏好。相同的试装最多解一次。
	var allowed:={}
	var best:=[{},{},{},{}]
	for option in options:
		var row:Array=option[0]
		var next:int=option[2]
		var blocked:=-1
		var choices:=[-1,-1,-1,-1]
		if next<0:
			for j in row.size():
				if row[j]==slots[j]:continue
				var key:int=4*j+row[j]
				if not allowed.has(key):
					var trial:=slots.duplicate()
					trial[j]=row[j]
					allowed[key]=assemble(card,trial).issue==""
				if allowed[key]:
					if next<0:next=j
					if choices[row[j]]<0:choices[row[j]]=j
				elif slots[j]!=0:blocked=j
		# 两只错放的轮子互相挡住时先拿下一只，下一步再装正确尺寸。
		var remove:=next<0 and blocked>=0
		if remove:next=blocked
		for pick in 4:
			var slot:int=choices[pick] if choices[pick]>=0 else next
			if not best[pick].is_empty() and (choices[pick]<0 or best[pick].size==pick):continue
			var size:int=0 if remove or slot<0 else row[slot]
			best[pick]={"slot":slot,"size":size,"row":row,"hand":option[1]}
	return best

static func suggest(card:Plans,slots:Array,hand:int,pick:int=0) -> Dictionary:
	if card.last_slots!=slots or card.last_hand!=hand:
		card.hints=_hints(card,slots,hand)
		card.last_slots=slots.duplicate()
		card.last_hand=hand
	return card.hints[maxi(pick,0)]
