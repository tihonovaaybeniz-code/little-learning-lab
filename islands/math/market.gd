extends RefCounted
## 集市只使用游戏里的星星币。数量、重量和价格分别计算，买家和店长都可自由选择硬币组合。
const Storage=preload("res://math/storage.gd")
const Relay=preload("res://math/relay.gd")
const SKILL_WORLDS:=["scale","market"]
const SKILL_NAMES:={"scale":"森林天平","market":"面包集市"}
const PRODUCTS:=[
	["apple","苹果",0,0,2,2],
	["carrot","胡萝卜",5,0,1,1],
	["bread","面包",2,0,3,3],
	["mushroom","小蘑菇",0,0,2,1],
	["cookie","曲奇",2,0,1,2],
	["bread","蛋糕",3,2,4,4],
]
const COINS:=[1,2,5,10]
const WEIGHTS:=[1,2,5]
const MAX_ITEMS:=4
const MAX_LOADS:=6
var basket:Array=[]
var prices:Array=[]
var loads:Array=[]
# 货架物品可重复取用。按重量缓存最少所需件数及第一件物品，不进入玩家存档。
var load_plan:=[{"count":0,"item":-1}]
var coins:Array=[]
var shopkeeper:=false
var number:=0
var closed:=false
var alternate:=false
var rev:=0
var path:=""
var saved:=true
var storage:=Storage.new()
var stored:Dictionary={}

func open(location:String) -> void:
	DirAccess.make_dir_recursive_absolute(location)
	path=location+"/market.json"
	prices.clear()
	for product in PRODUCTS:prices.append(product[5])
	for data in storage.candidates(path):
		if int(data.rev)<=rev or not _valid(data):continue
		_restore(data)
		rev=int(data.rev)
		storage.accept(data)
	if closed and not settled():closed=false
	stored=_record().duplicate(true)

func _restore(data:Dictionary) -> void:
	basket=_ints(data.basket)
	prices=_ints(data.prices)
	loads=_ints(data.loads)
	coins=_ints(data.coins)
	number=clampi(int(data.number),0,999999)
	shopkeeper=data.shopkeeper
	closed=data.closed
	alternate=false

func _ints(a:Array) -> Array:
	var out:=[]
	for n in a:out.append(int(n))
	return out

func _valid(data:Dictionary) -> bool:
	if not (data.get("number") is float or data.get("number") is int):return false
	if not data.get("closed") is bool or not data.get("shopkeeper") is bool:return false
	for key in ["prices","basket","loads","coins"]:
		if not data.get(key) is Array:return false
		if data[key].size()>24:return false
		for n in data[key]:
			if not (n is float or n is int):return false
			var v:=int(n)
			if float(v)!=float(n):return false
			match key:
				"prices":
					if v<1 or v>5:return false
				"basket":
					if v<0 or v>=PRODUCTS.size():return false
				"loads":
					if v<0 or v>=PRODUCTS.size()+WEIGHTS.size():return false
				"coins":
					if v not in COINS:return false
	if data.prices.size()!=PRODUCTS.size() or data.basket.size()>MAX_ITEMS or data.loads.size()>MAX_LOADS:return false
	var due:=0
	for id in data.basket:due+=int(data.prices[int(id)])
	# 每一枚币仅在差额为正时可放入。拒绝异常序列，避免损坏记录产生超出面值范围的找零。
	var limit:int=5-(due%5) if data.shopkeeper and due>0 else due
	var running:=0
	for coin in data.coins:
		if running>=limit:return false
		running+=int(coin)
	if data.closed:
		if due==0:return false
		if data.shopkeeper:return running==limit
		return running>=limit
	return true

# 结账、换身份和下一单先构造候选账本。写入失败时原来的收据、零钱、货篮都还在。
func _record(action:String="") -> Dictionary:
	var data:={"rev":rev+1,"basket":basket,"prices":prices,"loads":loads,
		"coins":coins,"number":number,"shopkeeper":shopkeeper,"closed":closed}
	match action:
		"finish":data.closed=true
		"swap":
			data.shopkeeper=not shopkeeper
			data.coins=[]
		"next":
			data.basket=[]
			data.loads=[]
			data.coins=[]
			data.number=(number+1)%1000000
			data.closed=false
	return data

func save(action:String="") -> bool:
	var data:=_record(action)
	if not storage.write(path,data):
		if action=="":saved=false
		return false
	stored=data.duplicate(true)
	saved=true
	rev+=1
	return true

func discard() -> void:
	if saved or storage.read_only:return
	_restore(stored)
	saved=true

func _new_bill() -> void:
	coins.clear()
	alternate=false

func swap() -> void:
	if closed:return
	_restore(_record("swap"))

func price(id:int,delta:int) -> bool:
	if not shopkeeper or closed or id<0 or id>=PRODUCTS.size():return false
	var value:int=prices[id]+delta
	if value<1 or value>5:return false
	prices[id]=value
	# 调整货架上其他商品的价签不会改变本单，保留孩子已经凑好的零钱。
	if basket.has(id):_new_bill()
	return true

func take(id:int) -> bool:
	if closed or id<0 or id>=PRODUCTS.size() or basket.size()>=MAX_ITEMS:return false
	basket.append(id)
	_new_bill()
	return true

func put_back(index:int) -> bool:
	if closed or index<0 or index>=basket.size():return false
	basket.remove_at(index)
	_new_bill()
	return true

func add_load(id:int) -> bool:
	if closed or id<0 or id>=WEIGHTS.size()+PRODUCTS.size() or loads.size()>=MAX_LOADS:return false
	loads.append(id)
	return true

func unload(index:int) -> bool:
	if closed or index<0 or index>=loads.size():return false
	loads.remove_at(index)
	return true

func gross() -> int:
	var n:=0
	for id in basket:n+=int(prices[id])
	return n

func goods() -> int:
	var n:=0
	for id in basket:n+=int(PRODUCTS[id][4])
	return n

func mass(id:int) -> int:
	if id<WEIGHTS.size():return WEIGHTS[id]
	return PRODUCTS[id-WEIGHTS.size()][4]

func counterweight() -> int:
	var n:=0
	for id in loads:n+=mass(id)
	return n

func cash() -> int:
	var n:=0
	for v in coins:n+=int(v)
	return n

func offered() -> int:
	if not shopkeeper:return cash()
	# 店长模式的客人总给出足额的五元整倍数，留一至五元可由孩子自由组合找零。
	return (floori(gross()/5.0)+1)*5

func change() -> int:
	return maxi(0,offered()-gross())

func amount_needed() -> int:
	return change() if shopkeeper else gross()

func add_coin(v:int) -> bool:
	if v not in COINS or closed or basket.is_empty():return false
	if cash()>=amount_needed():return false
	coins.append(v)
	return true

func give_back(v:int) -> bool:
	if closed or not coins.has(v):return false
	coins.erase(v)
	return true

func settled() -> bool:
	if basket.is_empty():return false
	if shopkeeper:return cash()==change()
	return cash()>=gross()

func finish() -> bool:
	if not settled() or closed:return false
	_restore(_record("finish"))
	return true

func receipt_coins() -> Array:
	var total:=change()
	if total==0:return []
	var given:=[]
	if shopkeeper:given=coins.duplicate()
	else:
		for d in [5,2,1]:
			while total>=d:
				total-=int(d)
				given.append(d)
	if not alternate:return given
	if given.size()==change():
		given.clear()
		total=change()
		for d in [5,2,1]:
			while total>=d:
				total-=int(d)
				given.append(d)
	else:
		given=[]
		given.resize(change())
		given.fill(1)
	return given

func visitor() -> int:
	return number%4

func wishes() -> Array:
	return [[0,1],[2,3],[4,5],[0,5]][visitor()]

func next() -> void:
	if not closed:return
	_restore(_record("next"))

func _plan_loads(goal:int) -> void:
	while load_plan.size()<=goal:
		var need:=load_plan.size()
		var best:={"count":MAX_LOADS+1,"item":-1}
		# 同重量优先砝码，重三份的面包和重四份的蛋糕也能一步补齐。
		for id in WEIGHTS.size()+PRODUCTS.size():
			var value:=mass(id)
			if value>need:continue
			var count:int=1+load_plan[need-value].count
			if count<best.count:
				best.count=count
				best.item=id
		load_plan.append(best)

# 能直接补齐就不动原来的物品。否则挑移动次数最少的方案，步数相同时少拿回一件。
func weigh_hint() -> String:
	var goal:=goods()
	if goal==0:return "page/0"
	var need:=goal-counterweight()
	if need==0:return "pay"
	_plan_loads(goal)
	if need>0 and loads.size()+load_plan[need].count<=MAX_LOADS:
		return "load/"+str(load_plan[need].item)
	var best:=999
	var saved_count:=-1
	var result:="page/0"
	for kept in range((1<<loads.size())-1):
		var total:=0
		var count:=0
		var remove:=-1
		for i in loads.size():
			if (kept&(1<<i))!=0:
				total+=mass(loads[i])
				count+=1
			else:remove=i
		if total>goal:continue
		var n:int=load_plan[goal-total].count
		if count+n>MAX_LOADS:continue
		var cost:=loads.size()-count+n
		if cost>best or (cost==best and count<=saved_count):continue
		best=cost
		saved_count=count
		result="unload/"+str(remove)
	return result

# 枚举指定找零额的合法硬币多重集（不改动原有 market.json 存档结构）。
static func change_ways(amount:int,max_coins:int=10) -> Array:
	if amount<=0 or amount>10:return []
	var out:Array=[]
	var denoms:=[5,2,1]
	_collect_ways(amount,0,denoms,[],max_coins,out)
	return out

static func _collect_ways(remain:int,idx:int,denoms:Array,cur:Array,limit:int,out:Array) -> void:
	if remain==0:
		var way:=cur.duplicate()
		way.sort()
		out.append(way)
		return
	if idx>=denoms.size() or cur.size()>=limit:return
	var d:int=denoms[idx]
	if d<=remain:
		cur.append(d)
		_collect_ways(remain-d,idx,denoms,cur,limit,out)
		cur.pop_back()
	_collect_ways(remain,idx+1,denoms,cur,limit,out)

# 只读查询主课天平/货币两座概念岛在当前旅伴档案下的通关星数，供集市展示非强制本领呼应。
func skill_status(hub=null) -> Dictionary:
	var folder:String=path.get_base_dir() if not path.is_empty() else ""
	var out:Dictionary={}
	for wid in SKILL_WORLDS:
		var info:Dictionary=Relay.world_mastery(wid,hub,folder)
		info.title=SKILL_NAMES[wid]
		out[wid]=info
	return out

func skill_badge(current_page:int,hub=null) -> Dictionary:
	var all:=skill_status(hub)
	var primary_id:String="scale" if (not closed and current_page==1) else "market"
	var primary:Dictionary=all[primary_id]
	var secondary_id:String="market" if primary_id=="scale" else "scale"
	var secondary:Dictionary=all[secondary_id]
	return {
		"visible":bool(primary.mastered),
		"world":primary_id,
		"title":primary.title,
		"stars":int(primary.stars),
		"total":int(primary.total),
		"mastered":bool(primary.mastered),
		"companion_world":secondary_id,
		"companion_mastered":bool(secondary.mastered),
		"all":all
	}
