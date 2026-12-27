extends RefCounted
## 棋盘上的每个下标仅指本次生成的数据。界面与存档不自行推算正确答案。
const WRONG = -1
const WAIT = 0
const GOOD = 1
const FINISH = 2
const BLOCK = -2
const FALLBACK = ["heart","bow","star","leaf","cup","berry","cloud","note","moon","sun"]
const NAMES = {"jig":"拼一拼","fit":"影子工坊","ring":"花瓣圆环","echo":"花纹接龙",
	"pairs":"找朋友","diff":"小小观察家","path":"接通小路","wish":"心事小卡","find":"眼力小侦探"}
const PLACING = ["fit","ring","jig"]

var kind: String
var level: int
var args: Array
var cards: Array = []
var clues: Array = []
var state: Array = []
var holes: Array = []
var face := -1
var current := 0
var goal := 0
var version := ""
var rng := RandomNumberGenerator.new()
var width := 0
var first_node := 0
var last_node := 0
var pic := ""

func shuffled(items: Array) -> Array:
	var a: Array=items.duplicate()
	for i in range(a.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var tmp = a[j]
		a[j] = a[i]
		a[i]=tmp
	return a

func setup(spec: Dictionary, grade: int, seed_value: int, work := {}) -> void:
	kind = spec.type
	level = clampi(grade,0,1)
	args = spec["keys"].duplicate()
	version = "%s/%s/%d/%d/v2" % [kind,",".join(args),level,seed_value]
	rng.seed = seed_value+level*71
	current=0
	face=-1
	cards=[]; clues=[]; state=[]; holes=[]
	var n := 2+level
	match kind:
		"jig","fit","ring":
			if kind=="jig":
				pic = args[0]
				for i in 2+2*level: clues.append(i)
			elif kind=="ring":
				clues = args.slice(0,2+2*level)
			else:
				clues = args.slice(0,2 if args[0]=="sharecard" else n)
			goal = clues.size()
			cards = shuffled(clues)
			if cards==clues: cards.push_back(cards.pop_front())
			holes.resize(goal); holes.fill(-1)
			# 多一件干扰物。简单档的正式拼图没有多余图块。
			if kind=="fit" and level and args.size()>goal: cards.append(args[-1])
		"echo":
			clues = args.slice(0,2+2*level)
			for c in args:
				if not c in cards: cards.append(c)
			if not level: cards = cards.slice(0,clampi(cards.size(),2,3))
			# 遇到同一枚记号重复，只需再次点同一个实体。
			for c in clues:
				if not c in cards: cards.append(c)
			cards = shuffled(cards)
			goal=clues.size()
		"pairs":
			clues=args.slice(0,n)
			cards=shuffled(clues+clues)
			goal=clues.size()
		"diff":
			var altered: String = args[0]
			if "drop" in args: altered = "drop"
			if "hand" in args: altered = "hand"
			var candidates=FALLBACK+args
			var pool=[]
			for key in args+shuffled(candidates):
				if key!=altered and key not in pool: pool.append(key)
			clues=shuffled(pool.slice(0,n+1))
			cards=clues.duplicate()
			var changed := shuffled(range(cards.size()))
			goal=1+level
			cards[changed[0]]=altered
			if level: cards[changed[1]]=pool[n+1]
		"wish":
			# 两条路都处理两张明确表达过的心愿，探索档只多一张空信封。
			clues=args.slice(0,2)
			goal=2
			cards=shuffled(args.slice(0,2+level))

		"find":
			clues=[args[0]]
			cards=shuffled(args.slice(0,2+level*2))
			goal=1
		"path":
			_make_path()
	if state.is_empty():
		state.resize(cards.size()); state.fill(0)
	if work.get("id","")==version and work.get("state",[]).size()==state.size() and work.get("holes",[]).size()==holes.size():
		var hits:=int(work.get("progress",0))
		if hits>=0 and hits<goal:
			current=hits
			for i in state.size(): state[i]=int(work.state[i])
			for i in holes.size(): holes[i]=int(work.holes[i])

func record() -> Dictionary:
	return {"id":version,"state":state.duplicate(),"progress":current,"holes":holes.duplicate()}

func placing() -> bool: return kind in PLACING
func complete() -> bool: return goal>0 and current==goal

func _make_path() -> void:
	width=3+level
	# 地图按从入口到出口的相邻格生成，不用一张静态图假装接通。
	var route = ([0,1,4,5] if rng.randi_range(0,1) else [0,3,4,1,2]) if not level else ([0,4,5,1,2,6,7] if rng.randi_range(0,1) else [0,1,5,6,2,3])
	first_node=route[0]
	last_node=route[-1]
	var turns := shuffled(route.slice(1,route.size()-1)).slice(0,1+2*level)
	goal=turns.size()
	clues.resize(width*2); clues.fill(0)
	state.resize(width*2); state.fill(BLOCK)
	for k in route.size():
		var i: int=route[k]
		var previous: int = route[k-1] if k>0 else i-1
		var next: int = route[k+1] if k<route.size()-1 else i+1
		var sides := {1:1,width:2,-1:4,-width:8}
		var mask: int=sides[previous-i]|sides[next-i]
		clues[i]=mask
		if i in turns:
			var count=2 if mask in [5,10] else 4
			state[i]=count-rng.randi_range(1,count-1 if level else 1)
	cards=clues.duplicate()

func mask_at(i: int) -> int:
	var rot: int=maxi(0,state[i])
	var mask: int=clues[i]
	return ((mask<<rot)|(mask>>(4-rot)))&15

func path_connected() -> bool:
	if kind!="path": return false
	var i:=first_node
	var incoming:=4
	for _j in cards.size():
		var ports:=mask_at(i)
		if (ports & incoming)==0: return false
		var out:=ports^incoming
		if i==last_node and out==1: return true
		if out==1 and i%width==width-1: return false
		if out==4 and i%width==0: return false
		i+=int({1:1,2:width,4:-1,8:-width}.get(out,0))
		if i<0 or i>=cards.size(): return false
		incoming=int({1:4,2:8,4:1,8:2}.get(out,0))
	return false

func usable(i: int) -> bool:
	if i<0 or i>=cards.size() or complete(): return false
	if kind=="path": return state[i]>0
	return state[i]==0

# 指向下一次可尝试的位置，仅用于第二次求助。提示过程不调用 choose 或 put。
func suggested_card() -> int:
	if complete():return -1
	for i in cards.size():
		if not usable(i):continue
		match kind:
			"path":return i
			"echo":
				if cards[i]==clues[current]:return i
			"pairs":
				if face<0 or (i!=face and cards[i]==cards[face]):return i
			"wish":
				if cards[i]==clues[current]:return i
			"diff":
				if cards[i]!=clues[i]:return i
			"find":
				if cards[i]==clues[0]:return i
			"fit","jig","ring":
				if cards[i] in clues:return i
	return -1

func _hit() -> int:
	current+=1
	face=-1
	return FINISH if complete() else GOOD

func put(i: int, slot: int) -> int:
	if not placing() or not usable(i) or slot<0 or slot>=holes.size() or holes[slot]!=-1: return WAIT
	if cards[i]!=clues[slot]: return WRONG
	holes[slot]=i
	state[i]=1
	return _hit()

func choose(i: int) -> int:
	if not usable(i): return WAIT
	if placing():
		face=i
		return WAIT
	match kind:
		"pairs":
			if i==face:
				face=-1
				return WAIT
			if face<0:
				face=i
				return WAIT
			if cards[i]!=cards[face]:
				face=-1
				return WRONG
			state[face]=1
			state[i]=1
		"echo":
			if cards[i]!=clues[current]: return WRONG
		"diff":
			if cards[i]==clues[i]: return WRONG
			state[i]=1
		"wish":
			if cards[i]!=clues[current]: return WRONG
			state[i]=1
		"find":
			if cards[i]!=clues[0]: return WRONG
			state[i]=1
		"path":
			state[i]=(int(state[i])+1)%4
			if mask_at(i)!=clues[i]: return WAIT
			state[i]=0
			if current+1==goal and not path_connected(): return WRONG
		_: return WAIT
	return _hit()
