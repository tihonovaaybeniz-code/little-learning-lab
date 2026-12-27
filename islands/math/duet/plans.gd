extends RefCounted
## 每张图纸给出两岸的三件候选，按物件的真实属性验算，不存“第几个按钮是答案”。
## 接缝、数量、桥面高度、图案次序都由这张图纸同时驱动实体和检验。
const Lines=preload("res://math/duet/lines.gd")
const FREE:=3
const COLORS:=[0xe85462,0x219abb,0xf4a332,0x9271cf,0x339777,0xe55f98]
const SEAL_COLORS:=[0xe94654,0x197cbf,0xffbf22]
const SYMBOLS:=[0xe75762,0x2797c4,0xf6b737]
const FABRIC:=16
const SCALES:=19
const WEATHER:=22
const POSTS:=15
const BOAT:=14
const BLOOMS:=3
const TRAIN:=7
const CLICKS:=20

# 长度用小格，灯位从桥心向外数，扣子十字表按颜色分行、形状分列。
# 三连花样从左到右记录，右岸也按看见的顺序读。钟面按半小时一格记录。
const CARDS:=[
	[["gap",3,[1,2,3],[1,2,3]],["gap",4,[1,2,3],[1,2,3]],["gap",5,[1,2,3],[1,2,3]]],
	[["even",0,[1,2,3],[2,1,3]],["delta",1,[1,2,3],[2,4,3]],["delta",-1,[2,3,4],[3,2,1]]],
	[["shade",0,[0,4,8],[7,2,3]],["shape",0,[4,8,0],[6,1,5]],["twin",0,[7,3,2],[2,7,3]]],
	[["raise",0,[1,2,3],[2,1,3]],["raise",1,[1,2,3],[1,2,3]],["raise",0,[1,2,3],[3,2,1],2]],
	[["sum",3,[0,1,2],[1,2,3]],["sum",5,[1,2,3],[2,3,4]],["sum",8,[3,4,5],[3,4,5]]],
	[["outer",0,["021","102","210"],["021","102","210"]],
	 ["inner",0,["120","201","012"],["201","012","120"]],
	 ["copy",0,["012","120","201"],["201","012","120"]]],
	[["alternate",0,["010","101","020"],["101","202","010"]],
	 ["rainbow",0,["012","210","102"],["102","012","210"]],
	 ["double",0,["001","220","112"],["220","112","001"]]],
	[["stations",1,[1,2,3],[5,6,4]],["stations",-1,[8,7,6],[4,5,3]],["stations",2,[1,2,3],[8,9,7]]],
	[["gap",5,[1,2,3],[2,3,4]],["gap",6,[2,3,4],[2,3,4]],["gap",7,[2,3,4],[3,4,5]]],
	[["sum",5,[1,2,3],[2,3,4]],["sum",6,[2,3,4],[2,3,4]],["sum",7,[2,3,4],[3,4,5]]],
	[["inner",0,["211","102","020"],["202","012","120"]],
	 ["outer",0,["021","110","202"],["120","102","201"]],
	 ["mirror",0,["021","102","210"],["012","120","201"]]],
	[["sum",6,[1,2,3],[3,4,5]],["sum",8,[2,3,4],[4,5,6]],["sum",10,[4,5,6],[4,5,6]]],
	[["pop",2,[1,2,3],[1,2,3],5],["pop",3,[1,2,3],[1,2,3],7],["pop",4,[2,3,4],[1,2,3],9]],
	[["sum",6,[2,4,6],[2,4,6]],["sum",8,[2,4,6],[2,4,6]],["sum",5,[1,2,3],[2,4,6]]],
	[["beacon",-1,[1,2,3],[1,2,3]],["beacon",1,[1,2,3],[1,2,3]],["beacon",0,[1,2,3],[1,2,3]]],
	[["cross_shape",0,[0,4,8],[5,6,1]],["cross_color",0,[2,3,7],[6,0,4]],["apart",0,[0,5,7],[1,3,8]]],
	[["gap",5,[1,2,3],[2,4,6]],["gap",7,[1,2,3],[2,4,6]],["gap",8,[2,3,4],[2,4,6]]],
	[["raise",0,[1,2,3],[1,2,3],2],["raise",-1,[1,2,3],[1,2,3]],["raise",2,[1,2,3],[2,3,4]]],
	[["sum",4,[1,2,3],[1,2,3]],["sum",5,[1,2,3],[2,4,6]],["sum",8,[2,4,6],[2,4,6]]],
	[["even",0,[1,2,3],[2,3,1]],["even",1,[1,2,3],[2,3,4]],["even",-2,[2,3,4],[1,2,3]]],
	[["clock",2,[16,20,24],[2,18,22]],["clock",1,[6,12,18],[19,7,13]],["clock",4,[16,22,24],[4,20,2]]],
	[["even",0,[1,2,3],[1,2,3]],["even",0,[2,4,6],[2,4,6]],["even",0,[2,3,6],[0,3,6]]],
	[["bigger",1,[2,3,4],[1,3,4]],["delta",1,[1,2,3],[3,2,4]],["even",0,[2,3,4],[2,3,4]]],
	[["gap",8,[3,4,5],[3,4,5]],["alternate",0,["202","121","010"],["212","101","020"]],["raise",0,[1,2,3],[3,2,1],2]],
]
const STRANDS:=["copy","outer","inner","mirror","alternate","rainbow","double"]
const SEALS:=["shape","shade","twin","cross_color","cross_shape","apart"]
const ITEMS:=["even","delta","sum","pop","bigger"]

var world:int
var page:int
var kind:String
var target:int
var extra:=0
var trays:Array
var solutions:=[]
var title:String
var task:Array

func _init(island:int,number:int) -> void:
	world=island
	page=number
	title=Lines.ISLANDS[world][1]
	var data:Array=CARDS[world][page] if page<FREE else ["free",0,[1,2,3],[1,2,3]]
	kind=data[0]
	target=data[1]
	trays=[data[2],data[3]]
	if data.size()>4:extra=data[4]
	task=Lines.ISLANDS[world][3+page] if page<FREE else ["设计自己的小桥",Lines.CUES.free]
	for i in 3:
		for j in 3:
			if reason(i,j).is_empty():solutions.append([i,j])

func item(side:int,slot:int):
	return trays[side][slot]

func value(side:int,slot:int) -> int:
	return 0 if slot<0 else int(item(side,slot))

func unit(side:int) -> int:
	if page==FREE:return 1
	match world:
		13:return 1 if page==2 and side==0 else 2
		FABRIC:return 1+side
		18:return 2 if page==2 or (page==1 and side==1) else 1
		21:
			if page==1 and side==0:return 2
			if page==2 and side==1:return 3
	return 1

func base(side:int) -> int:
	if kind=="raise" or (kind=="even" and world==SCALES):
		return maxi(0,target*(1 if side==0 else -1))
	return 0

func meter(side:int,slot:int) -> int:
	return base(side)+value(side,slot)

func stripe(side:int,slot:int) -> Array:
	var result:=[]
	if slot<0:return result
	if kind=="stations":
		for j in 3:result.append(value(side,slot)+target*j)
	elif kind in STRANDS:
		for digit in item(side,slot):result.append(int(digit))
	return result

# 空串表示所有条件都满足，其他短键直接对应可听的修理理由。
func reason(left:int,right:int) -> String:
	if left<0:return "left"
	if right<0:return "right"
	var a:=value(0,left)
	var b:=value(1,right)
	var x:=meter(0,left)
	var y:=meter(1,right)
	match kind:
		"gap":
			if a+b!=target:return "short" if a+b<target else "long"
		"sum":
			if a+b!=target:return "more" if a+b<target else "less"
		"pop":
			var remain:=extra-a-b
			if remain!=target:return "pop_more" if remain>target else "pop_less"
		"even":
			if world==SCALES and x!=y:return "light_l" if x>y else "light_r"
			if x!=y:return "extra_l" if x>y else "extra_r"
		"delta":
			if b-a!=target:return "compare"
		"bigger":
			if a<=b:return "compare"
		"raise":
			if x!=y:return "low_l" if x<y else "low_r"
			if x<extra:return "boat"
		"beacon":
			if signi(a-b)!=target:return "lamp"
		"clock":
			if posmod(b-a,24)!=target:return "half" if target==1 else "time"
		"stations":
			if a+3*target!=b:return "station"
		"shade":
			if a/3!=b/3:return "color"
		"shape":
			if a%3!=b%3:return "shape"
		"twin":
			if a!=b:return "secret"
		"cross_color":
			if a/3!=b/3 or a%3==b%3:return "secret"
		"cross_shape":
			if a/3==b/3 or a%3!=b%3:return "secret"
		"apart":
			if a/3==b/3 or a%3==b%3:return "secret"
		"inner","outer","copy","mirror","alternate","double","rainbow":
			var band:String=item(0,left)+item(1,right)
			match kind:
				"inner":
					if band[2]!=band[3]:return "near"
				"outer":
					if band[0]!=band[5]:return "far"
				"mirror":
					if band.left(3)!=band.right(3).reverse():return "mirror"
				"alternate":
					if band[0]==band[1] or band!=band.left(2).repeat(3):return "stripe"
				"copy","double","rainbow":
					if band.left(3)!=band.right(3):return "repeat"
					if kind=="double" and (band[0]!=band[1] or band[1]==band[2]):return "repeat"
					if kind=="rainbow" and (band[0]==band[1] or band[1]==band[2] or band[0]==band[2]):return "repeat"
		"free":pass
		_:return "both"
	return ""

func preview(side:int,slot:int) -> Array:
	var n:=value(side,slot)
	if kind in STRANDS:
		var list:=[]
		for s in stripe(side,slot):list.append(Lines.GEMS[s])
		return list
	if kind in SEALS:return [Lines.SEALS[n]]
	match kind:
		"stations":
			var list:=[]
			for station in stripe(side,slot):list.append(Lines.Course.NUM[station])
			return list
		"gap","free":return [Lines.SIZES[n-1]]
		"beacon":return [Lines.SPOTS[n-1]]
		"clock":return [Lines.clock_key(n)]
		"raise":return [Lines.LEVELS[n-1]]
	return [Lines.COUNTS[n]]
