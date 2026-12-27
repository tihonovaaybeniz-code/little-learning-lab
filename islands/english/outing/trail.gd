extends RefCounted
## 逻辑与画面共用这十二处物件状态。只保存完成的动作数量，重返时从原始布置确定性重建。
const Tales:=preload("res://english/outing/lines.gd")
const MOVES:=["ring","wave","open","take","give","spin","sweep","pair","hop","tap","tint","beat",
		"go","up","clear","pour","down","post","ride","stop","letter"]
const TOGETHER:=["pair","pour"]
const HANDLED:=["nest","pond","lily","ramp","cart"]
# 分支街面轮流换位置。整条街一起搬，不能打乱“盒子在小狗旁边”等口语线索。
const LAYOUTS:=[[0,1,2,3],[0,2,3,1],[0,3,1,2],[0,1,3,2],[0,3,2,1],[0,2,1,3]]
const COLORS:={"red":0xe93e49,"pink":0xff8cbf,"yellow":0xffcf19,"blue":0x3486f4,
	"green":0x56bd54,"purple":0x9855de,"white":0xfffbf1,"wood":0xe69650}
var island:=0
var path:=0
var layout:=0
var rank:=0
var taps:=0
var chapter:=""
var title:=""
var story:Array=[]
var steps:Array=[]
var trophy:=""
var sites:Array=[]
var pocket:Array=[]
var pigments:Array=[]
var paint:=""
var shells:=""
var shell_count:=0
var repaired:=false
var running:=false
var opened:=false
var light:=false
var rolling:=false
var friendly:=false
var emblem:=""
var chapter_role:=""
# 复用玩具屋的造型时只读取这些接口，不创建或读写它的任何游戏状态。
var day:=0
var toy:="car"
var toy_parts:={}
var liquid:=""

func has(code:String) -> bool:
	return not liquid.is_empty() and code=="pour_"+liquid

func seed_key() -> String:
	return ""

func _slot(original:int) -> int:
	return LAYOUTS[layout][floori(original/3.0)]*3+original%3

func begin(index:int,choice:int,checkpoint:int=0,plan:int=0) -> void:
	island=clampi(index,0,Tales.TRIPS.size()-1)
	path=clampi(choice,0,2)
	layout=clampi(plan,0,LAYOUTS.size()-1)
	story=Tales.TRIPS[island]
	chapter=story[0]
	title=story[1]
	trophy=Tales.prize(island,path)
	steps=Tales.route(island,path).duplicate(true)
	for row in steps:
		row[1]=_slot(row[1])
		if row[0] in TOGETHER:row[2]=_slot(row[2])
	rank=0
	taps=0
	sites.clear()
	pigments.clear()
	pocket.clear()
	liquid=""
	paint=""
	shells=""
	shell_count=0
	running=false
	repaired=false
	rolling=false
	opened=false
	friendly=false
	light=false
	emblem=""
	chapter_role=story[3][0].get_slice("|",0)
	var items:=Tales.names(island)
	sites.resize(items.size())
	for j in items.size():
		var item:String=items[j]
		sites[_slot(j)]={"item":item,"initial":item,"cargo":[],"effect":"","used":false,"charge":0}
	for n in clampi(checkpoint,0,steps.size()):
		_apply(steps[n])
		rank+=1

func completed() -> bool:
	return rank==steps.size()

func wanted() -> Array:
	return [] if completed() else steps[rank]

func verb() -> String:
	return "" if completed() else steps[rank][0]

func focus() -> int:
	return -1 if completed() else int(steps[rank][1])

func face() -> int:
	return -1 if completed() else floori(focus()/3.0)

func partner() -> int:
	return int(steps[rank][2]) if verb() in TOGETHER else -1

func repeats() -> int:
	return int(steps[rank][2]) if verb()=="beat" else 1

func intro() -> Dictionary:
	return Tales.line(story[3])

func ending() -> Dictionary:
	return Tales.line(story[7])

func phrase() -> Dictionary:
	return ending() if completed() else Tales.line(steps[rank])

func word_at(number:int) -> String:
	if number<0 or number>=sites.size():return ""
	var site:Dictionary=sites[number]
	if site.item in HANDLED and not site.cargo.is_empty():return site.cargo[0]
	if site.item=="gate" and opened:return "bear"
	if site.item=="door" and opened and chapter=="hello":return "bear"
	return site.item

func guidance() -> String:
	match verb():
		"open","post":return "open"
		"sweep","wave","clear","go","ride":return "sweep"
		"spin":return "twist"
		"up","hop":return "lift"
		"down":return "pull"
		"beat":return "beat"
		"pair","pour":return "join"
		"take":return "take"
		"give":return "give"
		"letter":
			match sites[focus()].item:
				"ball","hat","kite","rabbit","umbrella","yoyo":return "lift"
				"cat","queen","violin","zebra","train":return "sweep"
	return "inspect"

func ready() -> bool:
	if completed():return false
	if verb() not in MOVES or word_at(focus())=="":return false
	if verb() in TOGETHER and word_at(partner())=="":return false
	if verb() in ["give","ride"] and pocket.is_empty():return false
	return true

func visit(number:int,destination:int=-1) -> Dictionary:
	if not ready() or number!=focus() or destination!=partner():return {}
	var row:=wanted()
	var event:={"action":verb(),"origin":number,"dest":destination,"object":word_at(number),
		"old":sites[number].item,"bag":pocket.duplicate(),"argument":row[2],"partial":false,"count":0}
	if verb()=="beat":
		taps+=1
		event.count=taps
		if taps<repeats():
			event.partial=true
			return event
	_apply(row)
	taps=0
	rank+=1
	return event

func _apply(row:Array) -> void:
	var op:String=row[0]
	var point:int=row[1]
	var site:Dictionary=sites[point]
	var arg=row[2]
	site.used=true
	match op:
		"open","sweep","hop":
			if arg is String:
				site.item=arg
				site.effect="found"
			else:site.effect=op
		"pair":
			var holder:Dictionary=sites[arg]
			holder.cargo=[site.item]
			holder.effect="pair"
			holder.used=true
			site.item=""
		"pour":
			sites[arg].item="cup_"+site.item
			sites[arg].used=true
			sites[arg].effect="poured"
		"take":
			pocket.append(site.item)
			site.item=""
		"post":
			pocket.append("letter")
			site.effect="sent"
		"give":
			site.cargo=pocket.duplicate()
			site.effect=arg
			pocket.clear()
			if arg=="repair":repaired=true
			if arg in ["meet","letters"]:opened=true
		"tint":
			pigments.append(site.item)
			paint=arg if arg is String else site.item
			site.effect="tint"
		"beat":
			site.charge=arg
			if chapter=="beach":
				shells=site.item
				shell_count=arg
			elif chapter=="travel":opened=true
		"letter":
			emblem=arg
			pocket.append(arg)
			site.effect=arg
		"clear":site.item=""
		"go":
			site.effect="go"
			if chapter=="move":running=true
			if chapter=="clothes":rolling=true
		"stop":
			running=false
			site.effect="stop"
		"down":
			site.effect="down"
			if chapter=="body":light=true
			elif chapter=="home":rolling=true
		"tap":
			if chapter=="feelings" and point==2:friendly=true
		_:site.effect=op

static func sound(event:Dictionary) -> String:
	match event.action:
		"letter":
			match event.object:
				"water","fish":return "splash"
				"kite","bird":return "wing"
				"hat","umbrella":return "cloth"
				"train","yoyo":return "toy"
			return "peel"
		"beat":
			if event.object in ["gate","door"]:return "door"
			if event.object.ends_with("_shell"):return "basket"
			return "pop"
		"take":return "basket"
		"open":return "door" if event.object=="closet" else "tidy"
		"give":
			match event.argument:
				"meet","letters","post":return "door"
				"wear":return "cloth"
				"ball","repair":return "toy"
				"pearl":return "bubble"
				"sail":return "paper"
				"shells","picnic","fill":return "basket"
				"care":return "cloth" if event.bag[0]!="bread" else "soft"
			return "snap"
		"pour":return "pour"
		"pair":
			match event.object:
				"bird":return "wing"
				"frog","fish":return "splash"
			return "snap"
		"ride":
			if event.object=="plane":return "wing"
			if event.object=="boat":return "splash"
			return "toy"
		"post":return "paper"
		"down","spin","go","stop":return "toy"
		"tint":return "mix"
		"clear":return "tidy"
	return "pop"
