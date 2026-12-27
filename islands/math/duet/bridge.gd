extends RefCounted
## 一次搭法只保留最后仍在桥上的两件和两次落锁。重选只会撤下本岸的锁和桥板。
## 回看从同一条动作记录逐步装桥，不依赖保存时的屏幕大小、帧率或触点编号。
const Plans=preload("res://math/duet/plans.gd")
const STYLES:=4
const GEAR:=3
const ARCHES:=3
var card:Plans
var pick:=[-1,-1]
var latch:=[false,false]
var steps:=[]
var paints:=[0,1]
var decor:=[0,1]
var driver:=0
var arch:=0
var crossed:=false
var rolling:=-1.0

func _init(island:int,number:int) -> void:
	card=Plans.new(island,number)
	driver=(island+number)%3
	if number==Plans.FREE:
		paints=[island%6,(island+1)%6]
		decor=[island%STYLES,(island+1)%STYLES]
	elif island==1:driver=0

func free_build() -> bool:
	return card.page==Plans.FREE

func installed() -> bool:
	return -1 not in pick

func locked() -> bool:
	return latch[0] and latch[1]

func reason() -> String:
	return card.reason(pick[0],pick[1])

func ready() -> bool:
	return locked() and reason().is_empty()

func choose(side:int,index:int) -> void:
	# 重复点同一个可以收回，另一边的计划不受影响。
	steps.erase(4*side+GEAR)
	if pick[side]>=0:steps.erase(4*side+pick[side])
	pick[side]=-1 if pick[side]==index else index
	latch[side]=false
	crossed=false
	if pick[side]>=0:steps.append(4*side+index)

func secure(side:int) -> bool:
	if pick[side]<0 or latch[side]:return false
	latch[side]=true
	steps.append(4*side+GEAR)
	return true

func change(side:int,what:String) -> void:
	if not free_build():return
	match what:
		"paint":paints[side]=(paints[side]+1)%Plans.COLORS.size()
		"decor":decor[side]=(decor[side]+1)%STYLES
		"driver":driver=(driver+1)%3
		"arch":arch=(arch+1)%ARCHES
	crossed=false

func replay(code:int) -> bool:
	var side:=code/4
	var index:=code%4
	if index==GEAR:return secure(side)
	if pick[side]!=-1:return false
	choose(side,index)
	return true

# 优先保留已落锁的一侧，其次保留最近装上的桥板。当前搭法本身可行时绝不改解。
func closest() -> Array:
	var best:Array=card.solutions.front()
	var best_score:=-1
	for choice in card.solutions:
		var score:=0
		for side in 2:
			if pick[side]==choice[side]:
				score+=10+(3 if latch[side] else 0)
				if not steps.is_empty() and int(steps.back())/4==side:score+=1
		if score>best_score:
			best=choice
			best_score=score
	return best

func help(preferred:Array=[]) -> Dictionary:
	var pair:=closest() if preferred.is_empty() else preferred
	var replace_both:bool=installed() and pair[0]!=pick[0] and pair[1]!=pick[1]
	# 若一边挑了无论如何都配不上的款式，先修这个位置，避免另一边做无用功。
	for side in 2:
		if pick[side]>=0 and pair[side]!=pick[side]:
			var cue:="both" if replace_both else ("repair_l" if side==0 else "repair_r")
			if not installed():cue="left" if side==0 else "right"
			return {"id":"piece/%d/%d"%[side,pair[side]],"voice":cue}
	for side in 2:
		if pick[side]<0:
			return {"id":"piece/%d/%d"%[side,pair[side]],"voice":"left" if side==0 else "right"}
	for side in 2:
		if not latch[side]:
			var line:="wind" if true not in latch else ("wind_l" if side==0 else "wind_r")
			return {"id":"wheel/"+str(side),"voice":line}
	return {"id":"bell","voice":"again" if crossed else "bell"}

func snapshot() -> Dictionary:
	var progress:=-1 if rolling<0 else clampi(roundi(rolling*10000),0,9999)
	return {"steps":steps.duplicate(),"paints":paints.duplicate(),"decor":decor.duplicate(),
		"driver":driver,"arch":arch,"crossed":crossed,"rolling":progress}

func same_design(other) -> bool:
	return card.page==other.card.page and pick==other.pick and paints==other.paints \
		and decor==other.decor and driver==other.driver and arch==other.arch

static func whole(v,lo:int,hi:int) -> bool:
	return (v is int or v is float) and is_finite(v) and v>=lo and v<=hi and floorf(v)==v

static func _pair(v,n:int) -> bool:
	return v is Array and v.size()==2 and whole(v[0],0,n-1) and whole(v[1],0,n-1)

static func read(island:int,number:int,data):
	if not data is Dictionary or data.size()!=7:return null
	if not data.get("steps") is Array or data.steps.size()>4:return null
	if not _pair(data.get("paints"),Plans.COLORS.size()) or not _pair(data.get("decor"),STYLES):return null
	if not whole(data.get("driver"),0,2) or not data.get("crossed") is bool:return null
	if not whole(data.get("arch"),0,ARCHES-1 if number==Plans.FREE else 0):return null
	if not whole(data.get("rolling"),-1,9999):return null
	var result=new(island,number)
	# JSON 数会以浮点读回。逐项验证为整数后再做数组全等比较。
	var dye:=[int(data.paints[0]),int(data.paints[1])]
	var pattern:=[int(data.decor[0]),int(data.decor[1])]
	if result.free_build():
		result.driver=int(data.driver)
		result.arch=int(data.arch)
		result.paints=dye
		result.decor=pattern
	elif result.driver!=data.driver or result.paints!=dye or result.decor!=pattern:return null
	for code in data.steps:
		if not whole(code,0,7) or not result.replay(int(code)):return null
	if (data.crossed or data.rolling>=0) and not result.ready():return null
	if data.crossed and data.rolling>=0:return null
	result.crossed=data.crossed
	result.rolling=-1.0 if data.rolling<0 else float(data.rolling)/10000.0
	return result
