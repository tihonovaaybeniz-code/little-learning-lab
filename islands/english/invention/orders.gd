extends RefCounted
## 每张心愿单保留实际拿走的格子。听到“两辆车”时，只要是还没送过的小汽车都可以。
const Lines=preload("res://english/invention/lines.gd")
const VERSION:=1
const COUNT:=3
const LISTEN:="listen"
const MAKE:="make"
const PLAY:="play"
const BLANK:={"version":VERSION,"page":LISTEN,"at":0,"slot":0,"made":[8,19,30]}
var data:={}
var request:={}
var taken:Array=[]
var assigned:Array=[]

func _init() -> void:
	blank()

func blank() -> void:
	data=BLANK.duplicate(true)
	data["trays"]=[]
	for i in Lines.ORDERS.size()+COUNT:data.trays.append([])
	refresh()

static func shape(key:String) -> String:
	return key.get_slice(".",0)

static func hue(key:String) -> String:
	return key.get_slice(".",1) if key.contains(".") else ""

static func words(key:String,with_color:bool) -> Array:
	var noun:String=Lines.WORDS[shape(key)]
	return [hue(key),noun] if with_color and not hue(key).is_empty() else [noun]

# 低位表示数量，接着两位表示颜色，再往上表示玩具。整句、实物和编辑器据此同源生成。
static func recipe(toy:int,color:int,amount:int) -> int:
	return (toy*4+color)*2+amount-1

static func parts(id:int) -> Array:
	return [id/8,id/2%4,id%2+1]

static func named(toy:int,color:int) -> String:
	return Lines.TOYS[toy]+"."+Lines.COLORS[color]

static func _custom_board(id:int) -> Array:
	var info:=parts(id)
	var toy:int=info[0]
	var color:int=info[1]
	var item:=named(toy,color)
	var second:=named((toy+1)%4,color)
	var third:=named(toy,(color+1)%4)
	var spare:=item if info[2]==2 else named((toy+3)%4,(color+3)%4)
	# 稳定排布，重开时仍在同一格。既有同色的不同玩具，也有同玩具的不同颜色。
	var shift:int=(toy+color*3+info[2])%4
	var result:=[]
	var base:=[item,second,spare,third]
	for i in 4:result.append(base[(i+shift)%4])
	return result

static func order(at:int) -> Dictionary:
	var row:Array=Lines.ORDERS[at]
	if row[0] is int:return custom(row[0],row[1])
	var extra=row[4] if row.size()==5 else null
	return _ticket(row[0],row[1],row[2],row[3],extra if extra is int else -1,extra if extra is String else "")

static func custom(id:int,placed:Array=[]) -> Dictionary:
	var info:=parts(id)
	var key:=named(info[0],info[1])
	var noun:=shape(key)
	var meaning:String="请给我"+("一" if info[2]==1 else "两")+Lines.UNIT[noun]+Lines.PAINT[hue(key)]+"色的"+Lines.NAMES[noun]+"。"
	var items:=_custom_board(id) if placed.is_empty() else placed
	var need:=[key] if info[2]==1 else [key,key]
	return _ticket(Lines.MENU[id/2][id%2],meaning,need,items,-1,"")

static func _ticket(voice:String,meaning:String,need:Array,items:Array,side:int,act:String) -> Dictionary:
	var r:={"voice":voice,"pal":voice.get_slice("|",0),"meaning":meaning,"items":items,
		"need":need,"side":side,"act":act,"tinted":not hue(need[0]).is_empty(),"answers":[]}
	_assign(r,[])
	return r

# 最多四选二。列出从每个请求槽到实际玩具的所有合法分配，提示和判定共用，不锁死首选或先后。
static func _assign(r:Dictionary,used:Array) -> void:
	if used.size()==r.need.size():
		r.answers.append(used)
		return
	var wanted:String=r.need[used.size()]
	for i in r.items.size():
		if i in used or (r.side>=0 and i!=r.side):continue
		var key:String=r.items[i]
		if key==wanted or shape(key)==wanted:_assign(r,used+[i])

static func slots(r:Dictionary,picks:Array) -> Array:
	var best:=[]
	for answer:Array in r.answers:
		var result:=[]
		for i in picks:
			var slot:=answer.find(i)
			if slot<0 or slot in result:break
			result.append(slot)
		if result.size()!=picks.size():continue
		# 两个相同物件总是先填左边，避免送第二件时已送达的玩具换位。
		if result.is_empty() or result[0]==0:return result
		best=result
	return best

static func _uint(x,limit:int) -> bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(x) and x>=0 and x<limit and floorf(x)==x

static func valid(d:Dictionary) -> bool:
	if d.size()!=6 or not _uint(d.get("version"),VERSION+1) or int(d.version)!=VERSION:return false
	if typeof(d.get("page"))!=TYPE_STRING or d.page not in [LISTEN,MAKE,PLAY]:return false
	if not _uint(d.get("at"),Lines.ORDERS.size()) or not _uint(d.get("slot"),COUNT):return false
	if not d.get("made") is Array or d.made.size()!=COUNT:return false
	for recipe_id in d.made:
		if not _uint(recipe_id,Lines.MENU.size()*2):return false
	if not d.get("trays") is Array or d.trays.size()!=Lines.ORDERS.size()+COUNT:return false
	for index in d.trays.size():
		var row=d.trays[index]
		if not row is Array or row.size()>2:return false
		if row.is_empty():continue
		var preset:=Lines.ORDERS.size()
		var r:=order(index) if index<preset else custom(int(d.made[index-preset]))
		var picked:=[]
		for item in row:
			if not _uint(item,r.items.size()):return false
			picked.append(int(item))
		if slots(r,picked).size()!=row.size():return false
	return true

func read(d:Dictionary) -> bool:
	if not valid(d):return false
	# JSON 数字读回为浮点，做过有限整数检查后统一还原为整数，避免索引和相等判断分歧。
	data=d.duplicate(true)
	for key in ["version","at","slot"]:data[key]=int(data[key])
	for i in COUNT:data.made[i]=int(data.made[i])
	for row:Array in data.trays:
		for i in row.size():row[i]=int(row[i])
	refresh()
	return true

func ticket_id() -> int:
	return data.at if data.page==LISTEN else Lines.ORDERS.size()+data.slot

func recipe_id() -> int:
	return data.made[data.slot]

func refresh() -> void:
	request=order(data.at) if data.page==LISTEN else custom(recipe_id())
	taken=data.trays[ticket_id()]
	assigned=slots(request,taken)

func complete() -> bool:
	return taken.size()==request.need.size()

func can_take(index:int) -> bool:
	return data.page!=MAKE and not complete() and index>=0 and index<request.items.size() and index not in taken and slots(request,taken+[index]).size()==taken.size()+1

func take(index:int) -> bool:
	if not can_take(index):return false
	taken.append(index)
	assigned=slots(request,taken)
	return true

func reply() -> String:
	var talk:Array=Lines.SMALL_TALK[request.pal]
	if not complete():return talk[1]
	if not request.act.is_empty():return Lines.PLAY_REPLY[request.act]
	return talk[2 if taken.size()==2 else 0]

func turn(step:int) -> void:
	if data.page==LISTEN:data.at=posmod(data.at+step,Lines.ORDERS.size())
	else:data.slot=posmod(data.slot+step,COUNT)
	refresh()

func change(page:String) -> void:
	data.page=page
	refresh()

func edit(part:int,value:int) -> bool:
	if data.page!=MAKE:return false
	var info:=parts(recipe_id())
	if info[part]==value:return false
	info[part]=value
	data.made[data.slot]=recipe(info[0],info[1],info[2])
	# 只替换正在编辑的那一单，其他两个自制心愿及常规心愿都保留原来的摆放。
	taken.clear()
	refresh()
	return true

func code() -> String:
	if data.page==LISTEN:return "crane_%d_%d"%[data.at+1,taken.size()]
	var mode:="edit" if data.page==MAKE else "send"
	return "crane_%s_%d_%d_%d"%[mode,data.slot+1,recipe_id(),taken.size()]
