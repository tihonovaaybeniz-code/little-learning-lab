extends RefCounted
## 心愿灯只读取真实课程星星。已经玩过的关卡立刻点亮，不维护另一套完成记录。
const TOTAL:=12
const PARTS:=3
const ALL:=(1<<PARTS)-1
const INVITE:="想点亮一盏心愿灯吗？来看看吧。"
const HEAR:="点一点灯里的小玩具，听听它的心愿。"
const CHOOSE:="轻轻转一转，或者点旁边的小画片。"
const READY:="三样小玩具都醒啦！转转看，有什么变化？"
const GO:="选好了吗？点出发，我们一起去！"
const TOGETHER:="小灯亮啦！快看看发生了什么。"
const TURN:="还有好多盏小灯，点箭头去看看吧。"
const TITLE:="心愿灯"
const SPEECH:={INVITE:"sprout",HEAR:"heart",CHOOSE:"heart",READY:"sprout",
	GO:"sprout",TOGETHER:"heart",TURN:"heart",TITLE:"sprout"}

var shared:Array=[]
var paths:Array=[]
var user
var links:Dictionary={}

static func rows(path:String) -> Array:
	if not FileAccess.file_exists(path):return []
	var result=JSON.parse_string(FileAccess.get_file_as_string(path))
	return result if result is Array else []

func open(subject:String,reader) -> bool:
	shared=rows("res://common/lanterns.json")
	paths=rows("res://"+subject+"/lanterns.json")
	user=reader
	links.clear()
	if shared.size()!=TOTAL or paths.size()!=TOTAL:return false
	for i in TOTAL:
		var story=shared[i]
		var row=paths[i]
		if not story is Dictionary or not row is Array or row.size()!=PARTS:return false
		if not story.get("items") is Array or story.items.size()!=PARTS:return false
		for key in ["name","start","end","home"]:
			if not story.get(key) is String or story[key].strip_edges().is_empty():return false
		for j in PARTS:
			var item=story.items[j]
			if not item is Array or item.size()!=2:return false
			for entry in item:
				if not entry is String or entry.strip_edges().is_empty():return false
			if not row[j] is Dictionary:return false
			for key in ["id","link","why"]:
				if not row[j].get(key) is String or row[j][key].strip_edges().is_empty():return false
			var id:String=row[j].id
			if not user.by_id.has(id) or links.has(id):return false
			links[id]=[i,j]
	return true

func voices() -> Dictionary:
	var table:Dictionary=SPEECH.duplicate()
	for i in shared.size():
		var part:Dictionary=shared[i]
		for text in [part.name,part.start,part.end]:table[text]="sprout"
		for item in part.items:table[item[1]]="heart"
		for row in paths[i]:table[row.link]="heart"
	return table

func mask(index:int) -> int:
	if index<0 or index>=paths.size():return 0
	var value:=0
	for slot in PARTS:
		if user.completed.has(paths[index][slot].id):value|=1<<slot
	return value

func illuminated() -> int:
	var all_on:=0
	for i in TOTAL:
		if mask(i)==ALL:all_on+=1
	return all_on

func goal(index:int,slot:int) -> Dictionary:
	if index<0 or index>=paths.size() or slot<0 or slot>=PARTS:return {}
	return user.by_id[paths[index][slot].id]

func resume_index() -> int:
	# 继续与刚才那节课有关的心愿。否则优先回到已经点起一两件的灯。
	# 普通课程的“下一关”可能碰巧属于第七盏灯。优先接续确实点亮过的主题。
	if links.has(user.last):
		var last:int=links[user.last][0]
		if mask(last) not in [0,ALL]:return last
	for i in TOTAL:
		if mask(i) not in [0,ALL]:return i
	for i in TOTAL:
		if mask(i)!=ALL:return i
	return 0

func next_part(index:int,previous:int=-1) -> int:
	var on:=mask(index)
	for delta in range(1,PARTS+1):
		var slot:=posmod(previous+delta,PARTS)
		if on&(1<<slot)==0:return slot
	return clampi(previous,0,PARTS-1)

## 从当前盏向后环形查找下一盏未三件全亮的心愿灯；全部十二盏已亮时返回 -1。
func next_unlit(current:int) -> int:
	if paths.size()!=TOTAL:return -1
	for delta in range(1,TOTAL):
		var candidate:=posmod(current+delta,TOTAL)
		if mask(candidate)!=ALL:return candidate
	return -1
