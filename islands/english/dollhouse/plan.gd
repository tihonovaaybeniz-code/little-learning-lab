extends RefCounted
## 同一份房间布置决定模型中心、词义、点击与落点。三维视口不参与判题，低帧率下也不会漏接抬手。
const Story:=preload("res://english/dollhouse/script.gd")
const PAL:=Vector2(640,358)
const LEFT:=Vector2(302,352)
const RIGHT:=Vector2(978,352)
const SECRET:=Vector2(169,240)
const POINTS:=[Vector2(237,514),Vector2(439,510),Vector2(640,516),Vector2(841,510),Vector2(1043,514),
	Vector2(474,316),Vector2(806,316)]
const FLOOR:=Rect2(176,453,928,113)
# 两件大件家具和七件可点的小物品。末两件先放在悬空小架上。
const PLACES:=[
	["bed","window","pillow","blanket","slippers","teddy","book","clock","flower"],
	["sink","tub","soap","comb","duck","cup","toothbrush","mirror","towel"],
	["toaster","plate","bread","milk","juice","strawberry","apple","cup","butter"],
	["window","bag","coat","shoes","umbrella","apple","gift","hat","bow"],
	["pot","basket","yellow_seed","blue_seed","red_seed","apple","carrot","can","snail"],
	["bench","box","wings","chimney","sticker","brush","bell","wheels","key"],
	["table","bear","plate","cake","drum","bell","flowers","balloon","gift"],
	["bed","lamp","pillow","blanket","teddy","milk","star","book","toy"]
]
const SEEDS:=["seed_red","seed_blue","seed_yellow"]
const DECOR:=["add_berry","add_apple","add_butter"]
const OPENING:=["clock","curtains","look_out","mirror","lights"]
const WARDROBE:=3
const GARDEN:=4
const WORKSHOP:=5
# 衣帽依附于小兔，三个房间使用完全相同的穿戴位置。离开雨天换装间后收起雨伞。
const CLOTHES:={
	"hat":[Vector2(0,-64),138,166],"coat":[Vector2(0,42),110,121],
	"bow":[Vector2(45,-72),84,184],"shoes":[Vector2(0,76),113,37]
}
# 再做一次时只撤销依赖它的结果。例如重新打肥皂时重新出现泡泡，其他摆放不受影响。
const AGAIN:={
	"water_on":["water_off"],"water_off":["water_on"],
	"hands":["dry"],"toothbrush":["rinse"],"float":["dry_duck","soap_duck","rinse_duck"],
	"soap_duck":["rinse_duck","dry_duck"],"rinse_duck":["dry_duck"],"dry_duck":["soap_duck"],
	"toast":["serve_toast","breakfast"],"water_seed":["bloom","pick_flower"],
	"read":["drink"],"drink":["read"]
}
var book
var room:=0
var day:=0
var free_mode:=false
var spec:Array=[]
var path:Array=[]
var all_codes:Array=[]
var state:Dictionary={}
var flags:Dictionary={}
var objects:Dictionary={}
var undo_stack:=[]
var free_states:={}
var layouts:={}
var current_slot:=""
var chapter:=""
var toy:=""
var toy_parts:={}
var bouquet:=""
var pal:=""
var sidekick:=""

func enter(logbook,room_id:int,day_id:int,sandbox:bool) -> void:
	book=logbook
	room=posmod(room_id,Story.ROOMS.size())
	day=posmod(day_id,Story.DAYS.size())
	free_mode=sandbox
	spec=Story.ROOMS[room]
	chapter=spec[0]
	pal=spec[3]
	sidekick=spec[4]
	toy=Story.DAYS[day][2]
	current_slot=chapter+"_"+str(day)
	path=Story.itinerary(room,day)
	all_codes=path.duplicate()
	for other in Story.DAYS.size():
		for action in Story.itinerary(room,other):
			if action not in all_codes:all_codes.append(action)
	undo_stack.clear()
	if free_mode:
		if not free_states.has(current_slot):
			# 第一次进自由模式，沿用刚刚演到的位置，之后两份状态互不影响。
			var keys:={}
			for code in path.slice(0,book.count(day,room)):keys[code]=true
			free_states[current_slot]={"marks":keys,"spots":layouts.get(current_slot,{}).duplicate()}
		state=free_states[current_slot]
	else:
		state={"marks":{},"spots":layouts.get(current_slot,{}).duplicate(),"progress":book.count(day,room)}
	# 自由试玩只换眼前的房间。主动切回听故事时，才把新房间记作下次的接续位置。
	if not free_mode:book.visit(room,day)
	rebuild()

func _remember() -> void:
	undo_stack.append(state.duplicate(true))
	if undo_stack.size()>32:undo_stack.pop_front()

func reset() -> void:
	_remember()
	state.marks.clear()
	state.spots.clear()
	if not free_mode:state.progress=0
	_commit()

func undo() -> bool:
	if not undo_stack.is_empty():
		state=undo_stack.pop_back()
	elif not free_mode and completed()>0:
		state.progress-=1
	else:return false
	_commit()
	return true

func completed() -> int:
	return int(state.get("progress",0))

func finished() -> bool:
	return not free_mode and completed()>=path.size()

func wanted() -> String:
	return "" if free_mode or finished() else path[completed()]

func request() -> Array:
	return [] if wanted().is_empty() else Story.ACTIONS[wanted()]

func _commit() -> void:
	if free_mode:free_states[current_slot]=state
	else:
		layouts[current_slot]=state.spots.duplicate()
		book.advance(day,room,completed(),finished())
	rebuild()

func has(code:String) -> bool:
	return flags.has(code)

func _earlier(n:int) -> Dictionary:
	# 直接跳房间也能玩。来自其他房间的物品只随当天的已做步骤变化，不要求先通关。
	var slot:String=Story.ROOMS[n][0]+"_"+str(day)
	if free_mode and free_states.has(slot):return free_states[slot].marks
	var steps:=Story.itinerary(n,day)
	var made:={}
	for i in book.count(day,n):made[steps[i]]=true
	return made

func _continue_day() -> void:
	# 给朋友做好的礼物与刚才装配的部件、车漆、贴纸一致。未去过工坊时，展示当日完整样品。
	toy_parts={}
	bouquet=""
	if chapter=="workshop":toy_parts=flags
	elif chapter in ["party","sleep"]:
		var made:=_earlier(WORKSHOP)
		if made.has("wind"):toy_parts=made
		else:
			for part in Story.itinerary(WORKSHOP,day):toy_parts[part]=true
	if chapter=="party":
		var plants:=_earlier(GARDEN)
		if plants.has("water_seed"):
			for code in SEEDS:
				if plants.has(code):bouquet=Story.ACTIONS[code][0]
	if chapter in ["workshop","party"]:
		var worn:=_earlier(WARDROBE)
		for key in CLOTHES:
			if worn.has(key):
				_item(key,PAL,1,1)
				_wear(key)

func _item(key:String,pt:Vector2,size:float,height:float,word:String="",slot:int=-1) -> void:
	objects[key]={"id":key,"point":pt,"size":size,"height":height,"slot":slot,
		"word":key if word=="" else word,"attached":false}

func _move(key:String,pt:Vector2,size:float,height:float) -> void:
	if not objects.has(key):return
	var item:Dictionary=objects[key]
	item.point=pt
	item.size=size
	item.height=height
	item.attached=true

func rebuild() -> void:
	objects.clear()
	flags=state.marks.duplicate()
	if not free_mode:
		for code in path.slice(0,completed()):flags[code]=true
	var layout:Array=PLACES[room]
	_item(layout[0],LEFT,188,82)
	_item(layout[1],RIGHT,188,82)
	_item("pal",PAL,185,98,pal)
	_item("secret",SECRET,80,158,sidekick)
	for i in POINTS.size():
		var key:String=layout[i+2]
		var p:Vector2=state.spots.get(key,POINTS[i])
		var shelf:=p.y<405
		var size:=98.0 if not shelf else 90.0
		_item(key,p,size,102 if shelf else 47,toy if key=="toy" else key,i)
	match chapter:
		"wake","sleep":_bedroom()
		"bath":_bath()
		"kitchen":_kitchen()
		"closet":_clothes()
		"garden":_yard()
		"workshop":_repair()
		"party":_party()
	_continue_day()

func _bedroom() -> void:
	if has("pillow"):_move("pillow",Vector2(290,302),115,112)
	if has("teddy_bed"):_move("teddy",Vector2(369,328),82,108)
	if has("slippers"):_move("slippers",Vector2(640,435),105,41)
	if has("fold"):_move("blanket",Vector2(302,363),154,107)
	if chapter=="sleep":
		if has("tuck_in"):_move("pal",Vector2(285,335),144,135)
		if has("cover"):_move("blanket",Vector2(309,377),161,146)
		if has("star_lamp"):_move("star",Vector2(979,308),69,146)
		if has("bear_hug"):_move("teddy",objects.pal.point+Vector2(51,26),94,149)
		if not has("tuck_in"):
			if has("read"):_move("book",Vector2(640,408),111,99)
			if has("drink"):_move("milk",Vector2(695,394),86,99)

func _bath() -> void:
	if has("float"):_move("duck",Vector2(978,332),102,101)
	if has("dry_duck"):_move("duck",Vector2(914,378),93,111)
	if has("brush_hair"):_move("comb",Vector2(722,398),94,105)
	if has("toothbrush") and not has("rinse"):_move("toothbrush",Vector2(675,350),97,145)
	if has("dry"):_move("towel",Vector2(640,399),102,116)

func _kitchen() -> void:
	if has("toast") or has("serve_toast"):objects.bread.word="toast"
	if has("toast"):_move("bread",Vector2(301,292),104,137)
	if has("serve_toast"):_move("bread",Vector2(955,344),106,110)
	for code in DECOR:
		if has(code):
			var topping:String=Story.ACTIONS[code][0]
			_move(topping,Vector2(957,334) if code=="add_butter" else Vector2(1021,343),57 if code=="add_butter" else 75,124)

func _clothes() -> void:
	for key in CLOTHES:
		if has(key):_wear(key)
	if has("umbrella"):_move("umbrella",PAL+Vector2(93,-34),148,152)
	if has("bag_apple"):_move("apple",RIGHT+Vector2(-33 if has("bag_gift") else 0,-42),71,112)
	if has("bag_gift"):_move("gift",RIGHT+Vector2(31 if has("bag_apple") else 0,-39),74,112)

func _wear(key:String) -> void:
	var fit:Array=CLOTHES[key]
	_move(key,PAL+fit[0],fit[1],fit[2])

func _yard() -> void:
	if has("water_seed"):
		_item("flower",Vector2(300,286),113,143)
		if has("pick_flower"):_move("flower",Vector2(979,287),119,127)
	for code in SEEDS:
		if has(code):objects.erase(Story.ACTIONS[code][0])
	if has("snail"):_move("snail",Vector2(391,383),84,67)
	if has("pack_apple"):_move("apple",RIGHT+Vector2(-33 if has("pack_carrot") else 0,-25),78,106)
	if has("pack_carrot"):_move("carrot",RIGHT+Vector2(37,-29),85,105)

func _repair() -> void:
	for code in ["wheels","wings","chimney","sticker","train_bell"]:
		if has(code):objects.erase(Story.ACTIONS[code][0])
	if has("wind"):
		objects.bench.word=toy
		objects.bench.point=LEFT-Vector2(0,19)
	if packed():objects.bench.word="bench"

func packed() -> bool:
	return has("gift_car") or has("gift_plane") or has("gift_train")

func _party() -> void:
	if has("set_plate"):_move("plate",LEFT+Vector2(-17,-8),119,104)
	if has("cake"):_move("cake",LEFT+Vector2(-25,-27),111,131)
	if has("flowers"):_move("flowers",LEFT+Vector2(59,-43),90,135)
	if has("balloon"):_move("balloon",LEFT+Vector2(-77,-71),116,162)
	if has("bell_bear"):_move("bell",RIGHT+Vector2(57,32),74,127)
	# 鼓在小兔右手边，留出外套的触区，穿着雨衣也能点鼓和鞋子。
	if has("drum_bunny"):_move("drum",PAL+Vector2(62,47),106,142)
	if has("give_gift"):_move("gift",RIGHT+Vector2(-92,44),111,67)
	if has("play_toy"):
		# 拆开的礼物变成能拿到手的玩具，继承原来的收纳格。拿走它不会占用别的物品的位置。
		var place:Vector2=state.spots.get("gift",POINTS[6])
		objects.erase("gift")
		_item("toy",place,100,102 if place.y<405 else 47,toy,6)

func point(key:String) -> Vector2:
	return objects[key].point

func word_id(key:String) -> String:
	return objects[key].word

func hit(p:Vector2) -> String:
	# 取离触点最近的物件中心，避免手里的杯子、铃铛等被大面积的人物身体截走。
	var nearest:=""
	var best:=INF
	for key in objects:
		var obj:Dictionary=objects[key]
		var d:=p.distance_to(obj.point)
		var radius:=clampf(obj.size*0.62,52,110)
		if key=="secret":radius=50
		if d<=radius and d<best:
			nearest=key
			best=d
	return nearest

func is_loose(key:String) -> bool:
	return objects.has(key) and objects[key].slot>=0 and not objects[key].attached

func can_carry(key:String) -> bool:
	if is_loose(key):return true
	if key=="bread" and has("toast") and not has("serve_toast"):return true
	if key=="pal":return chapter=="sleep" and not has("tuck_in")
	if key=="bench":return has("wind") and not packed()
	return chapter=="garden" and key=="flower" and has("bloom") and not has("pick_flower")

func touch_through(key:String) -> String:
	# 小朋友常常会直接点覆盖在盘子上面的吐司或抱在手里的礼盒。仅在剧情提到它时允许替代点击。
	var action:=wanted()
	match action:
		"breakfast":
			if key=="bread" and has("serve_toast"):return action
		"play_toy":
			if key=="gift" and has("give_gift"):return action
		"lights":
			if key=="star" and has("star_lamp"):return action
	return ""

func action_for(key:String,target:String) -> String:
	if not objects.has(key):return ""
	if not free_mode:
		if finished():return ""
		var want:=request()
		return wanted() if key==want[0] and target==want[1] else ""
	# 自由活动的开关能反复使用，工坊只提供当天的玩具，避免给飞机装上烟囱。
	if key=="sink" and target.is_empty():
		return "water_off" if has("water_on") and not has("water_off") else "water_on"
	if chapter=="workshop" and packed():return ""
	var options:=path if chapter=="workshop" else all_codes
	for code in options:
		var row:Array=Story.ACTIONS[code]
		if row[0]!=key or row[1]!=target:continue
		if code=="play_toy" and not has("give_gift"):continue
		if code=="bloom" and has("bloom"):continue
		if code=="serve_toast" and not has("toast"):continue
		if code=="add_butter" and not has("serve_toast"):continue
		if code in ["soap_duck","rinse_duck","dry_duck"] and not has("float"):continue
		if code=="snail" and not has("water_seed"):continue
		if code=="breakfast" and not has("serve_toast"):continue
		if code=="music" and not has("drum_bunny"):continue
		if code=="pick_flower" and not has("bloom"):continue
		if code=="water_seed" and seed_key().is_empty():continue
		if code=="wind" and not (has("wheels") or has("wings")):continue
		if code in ["gift_car","gift_plane","gift_train"] and not has("wind"):continue
		return code
	return ""

func seed_key() -> String:
	if chapter=="party":return bouquet
	for code in SEEDS:
		if has(code):return Story.ACTIONS[code][0]
	return ""

func destination(source:String,p:Vector2) -> String:
	if not can_carry(source):return ""
	var closest:=""
	var distance:=INF
	for key in objects:
		if source==key or action_for(source,key).is_empty():continue
		var dist:=point(key).distance_to(p)
		# 拖到朋友的头、手、脚都算送达；右上角的小杯子也无需瞄准杯口。
		if dist<=clampf(objects[key].size*0.84,88,137) and dist<distance:
			closest=key
			distance=dist
	return closest

func perform(code:String) -> bool:
	if code.is_empty():return false
	var row:Array=Story.ACTIONS[code]
	if action_for(row[0],row[1])!=code:return false
	_remember()
	if not free_mode:state.progress+=1
	else:
		for old in AGAIN.get(code,[]):state.marks.erase(old)
		if code in SEEDS:
			for old in SEEDS+["water_seed","bloom","pick_flower","snail"]:state.marks.erase(old)
		if code in DECOR:
			for old in DECOR:state.marks.erase(old)
		if code in ["pour_juice","pour_milk"]:
			state.marks.erase("pour_milk")
			state.marks.erase("pour_juice")
		if code in OPENING and has(code):state.marks.erase(code)
		else:state.marks[code]=true
	_commit()
	return true

func detach(key:String) -> bool:
	if not free_mode or not objects.has(key) or can_carry(key):return false
	if chapter!="closet" and key in CLOTHES:return false
	if key=="box" and packed():
		_remember()
		for code in ["gift_car","gift_plane","gift_train"]:state.marks.erase(code)
		_commit()
		return true
	if not objects[key].attached:return false
	_remember()
	for code in flags:
		if Story.ACTIONS[code][0]==key:state.marks.erase(code)
	if key=="bread":
		for code in DECOR+["breakfast"]:state.marks.erase(code)
	if key=="duck":
		for code in AGAIN.float:state.marks.erase(code)
	if key=="gift":state.marks.erase("play_toy")
	if key=="pal":state.marks.erase("cover")
	_commit()
	return true

func rearrange(key:String,drop:Vector2) -> bool:
	if not is_loose(key):return false
	# 空地可自由挪动。与另一个玩具挨得太近就互换，两边都保留足够大的独立触区。
	var p:=drop.clamp(FLOOR.position+Vector2(25,38),FLOOR.end-Vector2(25,24))
	if drop.y<434:
		if drop.distance_to(POINTS[5])<95:p=POINTS[5]
		elif drop.distance_to(POINTS[6])<95:p=POINTS[6]
		else:return false
	for other in objects:
		if other==key:continue
		# 鞋子、拖鞋紧挨前排收纳格，不应让小朋友失去脚边储物的位置。
		var garment:bool=other in CLOTHES or other=="slippers"
		var gap:=72.0 if garment and objects[other].attached else 119.0
		if objects[other].point.distance_to(p)>=gap:continue
		if not is_loose(other):return false
	# 已穿上或藏在其他物件里的玩具也保留归位格。占用它的旧位置时互换归位格，避免脱下衣服后叠在一起。
	var slot:int=objects[key].slot
	var nearby:=""
	var best:=119.0
	var destination_pt:=p
	for i in POINTS.size():
		if i==slot:continue
		var other:String=PLACES[room][i+2]
		var original:Vector2=state.spots.get(other,POINTS[i])
		var gap:=original.distance_to(p)
		if gap<best:
			best=gap
			nearby=other
			destination_pt=original
	_remember()
	if not nearby.is_empty():state.spots[nearby]=point(key)
	state.spots[PLACES[room][slot+2]]=destination_pt
	_commit()
	return true
