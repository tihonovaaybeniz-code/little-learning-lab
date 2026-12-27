extends RefCounted
## 每个主意都有一张可编辑画纸和一份独立收藏。存一份原笔迹即可还原任意瓣数的倒影。
const Layout := preload("res://paint/invention/layout.gd")
const VERSION := 1
const MAX_MARKS := 96
const MAX_POINTS := 1600
const MAX_SINGLE := 480
const MAX_LENGTH := 19200.0
const HISTORY := 112
const CODES := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
# 工具、色号、瓣数、灯光。主意只提供起笔选择，不强制照着范画描。
const START := [[0,0,6,0],[4,0,5,0],[0,4,4,2],[5,1,8,1]]

var active := 0
var works := []
var kept := [{},{},{},{}]
var past := [[],[],[],[]]
var future := [[],[],[],[]]
var total := Vector2.ZERO

func _init() -> void:
	for i in 4:works.append(blank(i))

static func blank(i:int) -> Dictionary:
	var spec:Array=START[i]
	return {"tool":spec[0],"hue":spec[1],"petals":spec[2],"light":spec[3],"angle":0,"marks":[]}

static func number(value:Variant,low:int,high:int) -> bool:
	if not value is int and not value is float:return false
	return is_finite(float(value)) and value>=low and value<=high and floorf(float(value))==value

static func length_of(path:PackedVector2Array) -> float:
	var length := 0.0
	for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
	return length

# 一个坐标轴占九位。每个点写成三个普通可打印字符，不保存图片、浮点数或引擎对象。
# 每一笔单独成串，首字符同时记住工具和色号。抬手才编码，翻页和旋转直接复用。
static func pack(tool:int,hue:int,path:PackedVector2Array) -> Dictionary:
	var text:String = CODES[tool*6+hue]
	for p in path:
		var pair := ((int(p.x)+256)<<9) | (int(p.y)+256)
		text+=CODES[pair>>12]+CODES[(pair>>6)&63]+CODES[pair&63]
	return {"tool":tool,"hue":hue,"path":path,"text":text}

static func unpack(data:Variant) -> Dictionary:
	if not data is String or data.length()<4 or data.length()>MAX_SINGLE*3+1 or data.length()%3!=1:return {}
	var code := CODES.find(data[0])
	if code<0 or code>=36:return {}
	var tool := code/6
	if tool>=2 and data.length()!=4:return {}
	var limit := Layout.GLASS-float(Layout.RADIUS[tool])
	var path := PackedVector2Array()
	for i in range(1,data.length(),3):
		var a := CODES.find(data[i])
		var b := CODES.find(data[i+1])
		var c := CODES.find(data[i+2])
		if mini(a,mini(b,c))<0:return {}
		var pair := (a<<12) | (b<<6) | c
		var p := Vector2((pair>>9)-256,(pair&511)-256)
		if p.length_squared()>limit*limit or (not path.is_empty() and p==path[-1]):return {}
		path.append(p)
	return {"tool":tool,"hue":code%6,"path":path,"text":data}

static func _expand(raw:Variant) -> Dictionary:
	if not raw is Dictionary or raw.size()!=6:return {}
	for key in ["tool","hue"]:
		if not number(raw.get(key),0,5):return {}
	if not number(raw.get("petals"),3,8) or int(raw.petals) not in Layout.PETALS:return {}
	if not number(raw.get("angle"),0,359) or not number(raw.get("light"),0,2):return {}
	if not raw.get("marks") is Array or raw.marks.size()>MAX_MARKS:return {}
	var records := []
	var points := 0
	var length := 0.0
	for item in raw.marks:
		var mark := unpack(item)
		if mark.is_empty():return {}
		points+=mark.path.size()
		length+=length_of(mark.path)
		if points>MAX_POINTS or length>MAX_LENGTH:return {}
		records.append(mark)
	return {"tool":int(raw.tool),"hue":int(raw.hue),"petals":int(raw.petals),
		"light":int(raw.light),"angle":int(raw.angle),"marks":records}

static func _brief(work:Dictionary) -> Dictionary:
	if work.is_empty():return {}
	var raw := work.duplicate()
	raw.marks=[]
	for mark in work.marks:raw.marks.append(mark.text)
	return raw

func snapshot() -> Dictionary:
	var pages := []
	var saved := []
	for i in 4:
		pages.append(_brief(works[i]))
		saved.append(_brief(kept[i]))
	return {"version":VERSION,"active":active,"works":pages,"kept":saved}

func restore(draft:Dictionary) -> bool:
	if draft.size()!=4 or not number(draft.get("version"),VERSION,VERSION) or not number(draft.get("active"),0,3):
		return false
	for key in ["works","kept"]:
		if not draft.get(key) is Array or draft[key].size()!=4:return false
	# 即使本次只打开一页，也先校验另外三页和所有收藏。整份通过后再交给画桌。
	var pages := []
	var saved := []
	for i in 4:
		var sheet := _expand(draft.works[i])
		if sheet.is_empty():return false
		pages.append(sheet)
		var raw:Variant=draft.kept[i]
		if not raw is Dictionary:return false
		var fixed := {}
		if not raw.is_empty():
			fixed=_expand(raw)
			if fixed.is_empty() or fixed.marks.is_empty():return false
		saved.append(fixed)
	works=pages
	kept=saved
	past=[[],[],[],[]]
	future=[[],[],[],[]]
	choose(int(draft.active))
	return true

func current() -> Dictionary:
	return works[active]

func choose(index:int) -> void:
	active=index
	_measure()

func _measure() -> void:
	var points := 0
	var length := 0.0
	for mark in current().marks:
		points+=mark.path.size()
		length+=length_of(mark.path)
	total=Vector2(points,length)

func full() -> bool:
	return current().marks.size()>=MAX_MARKS or total.x>=MAX_POINTS

func room_for(path:PackedVector2Array) -> bool:
	if full() or path.size()>MAX_SINGLE or path.is_empty() or total.x+path.size()>MAX_POINTS:return false
	if path.size()==1:return true
	# 保留小于一个像素的余量，避免运行期单精度向量与逐笔复算的末位舍入不同。
	return total.y+length_of(path)<MAX_LENGTH-0.1

func _commit(work:Dictionary,history:bool=true) -> bool:
	if work==current():return false
	if history:
		past[active].append(current())
		if past[active].size()>HISTORY:past[active].pop_front()
		future[active].clear()
	# 只替换整页，旧笔画此后不再原地更改。撤销和收藏可以安全地共享这些点。
	works[active]=work
	_measure()
	return true

func setting(key:String,value:int) -> bool:
	var sheet := current().duplicate()
	sheet[key]=value
	return _commit(sheet,key not in ["tool","hue"])

func put(tool:int,hue:int,path:PackedVector2Array,replace:int=-1) -> bool:
	var sheet := current().duplicate()
	sheet.marks=sheet.marks.duplicate()
	if replace>=0:
		if replace>=sheet.marks.size() or tool<2 or sheet.marks[replace].tool!=tool or path.size()!=1:return false
		if sheet.marks[replace].path==path and sheet.marks[replace].hue==hue:return false
		sheet.marks.remove_at(replace)
	elif not room_for(path):
		return false
	sheet.marks.append(pack(tool,hue,path))
	sheet.tool=tool
	return _commit(sheet)

func available(redo:bool) -> bool:
	if redo:return not future[active].is_empty()
	return not past[active].is_empty() or not current().marks.is_empty()

func rewind(redo:bool) -> bool:
	if not available(redo):return false
	var from:Array=future[active] if redo else past[active]
	var to:Array=past[active] if redo else future[active]
	to.append(current())
	if to.size()>HISTORY:to.pop_front()
	var previous:Dictionary
	if from.is_empty():
		# 重新打开只恢复笔迹本身。没有本次操作历史时，仍能逐笔撤回和重做。
		previous=current().duplicate()
		previous.marks=previous.marks.duplicate()
		previous.marks.pop_back()
	else:previous=from.pop_back().duplicate()
	previous.tool=current().tool
	previous.hue=current().hue
	works[active]=previous
	_measure()
	return true

func remembered() -> bool:
	var saved:Dictionary=kept[active]
	if saved.is_empty():return false
	var sheet:=current()
	for key in ["angle","light","petals","marks"]:
		if sheet[key]!=saved[key]:return false
	return true

func collect() -> void:
	if not current().marks.is_empty():kept[active]=current()

func fresh() -> bool:
	if not remembered():return false
	return _commit(blank(active))

func archived() -> Array:
	var result := []
	for i in 4:
		if not kept[i].is_empty():result.append(i)
	return result
