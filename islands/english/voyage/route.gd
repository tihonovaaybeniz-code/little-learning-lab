extends RefCounted
## 本次舞台摆放与持久进度分开。动作松手即记入进度，短演出结束再切换舞台。
const Lines=preload("res://english/voyage/lines.gd")
const Journal=preload("res://english/voyage/journal.gd")
const Phase=Journal.Phase
const ORDERS:=[[0,1,2],[1,2,0],[2,0,1],[0,2,1],[2,1,0],[1,0,2]]
const ACTS:=[Phase.FIRST,Phase.SECOND,Phase.THIRD]
const PROMPTS:=[
	"听一听，找玩具","跟着玩具动一动","换第一块积木","让新朋友动起来",
	"把积木装上车","试试这个动作","谁和它的结尾听起来一样？","点车头，出发喽","这一站的玩具到齐啦"
]
var journal:=Journal.new()
var page:="story"
var map_origin:="story"
var show_origin:="yard"
var browsing:=0
var history_index:=0
var show_index:=0
var preview_word:=""
var station:=0
var phase:=Phase.FIND
var names:=[]
var toys:=[]
var seats:=[]
var rack:=[]
var coat:=0
var target:=""
var letters:=""
var match_index:=-1
var completed:=false
var title:=""
var record:={}

func setup(storage:String) -> void:
	journal.open(storage)
	page="yard" if journal.data.editing else "story"
	refresh()

func is_action() -> bool:
	return page=="story" and phase in ACTS

func is_puzzle() -> bool:
	return page=="story" and phase in [Phase.CHANGE,Phase.BUILD]

func has_car(word_index:int) -> bool:
	return page=="story" and (phase!=Phase.BUILD or (int(record.blocks)&(1<<word_index))!=0)

func visible_rack(i:int) -> bool:
	if i<0 or i>=rack.size():return false
	return page!="story" or phase!=Phase.BUILD or not has_car(target.find(rack[i]))

func active_word(i:int) -> String:
	if i<0 or i>=rack.size():return ""
	if page=="story" and phase==Phase.BUILD:return target
	return rack[i]+String(Lines.STOPS[station][0])

func _arrange(values:Array,number:int) -> Array:
	var order:Array=ORDERS[posmod(number,ORDERS.size())]
	return [values[order[0]],values[order[1]],values[order[2]]]

func _story() -> void:
	var rank:=mini(int(phase/2),2)
	var lap:int=record.rides
	target=names[rank]
	letters=target
	toys[1]=target
	match phase:
		Phase.FIND:
			toys=_arrange(names,station+lap)
		Phase.CHANGE:
			letters=preview_word if preview_word in names else names[0]
			toys[1]=letters
			rack=_arrange([names[0][0],names[1][0],names[2][0]],station+lap)
		Phase.BUILD:
			rack=_arrange([target[0],target[1],target[2]],2+(station+lap)%5)
			if rack==[target[0],target[1],target[2]]:rack=[target[1],target[0],target[2]]
		Phase.COMPARE:
			# 来访者通常与真正的伙伴共享首音，避免孩子只看开头就能找对。
			var branch:=(station+lap)%2
			match_index=0 if (int(station/2)+int(lap/2))%2==0 else 2
			toys[match_index]=names[branch]
			toys[2-match_index]=Lines.STOPS[station][5][branch]
		Phase.READY:
			toys=names.duplicate()
			seats=names.duplicate()
			letters=""
		Phase.DONE:
			if preview_word in names:target=preview_word
			toys[1]=target
			seats=names.duplicate()
			letters=""
	completed=phase==Phase.DONE

func _free() -> void:
	target=journal.data.choice
	rack=[names[0][0],names[1][0],names[2][0]]
	toys[1]=target
	seats=journal.data.seats.duplicate()

func _programme() -> void:
	if page=="show" and show_origin=="yard":
		seats=journal.data.seats.duplicate()
	elif not journal.data.history.is_empty():
		var show:Dictionary=journal.data.history[history_index]
		seats=show.seats.duplicate()
		coat=show.coat
	if page=="show":
		target=seats[show_index]
		toys[1]=target
	else:
		toys=seats.duplicate()
		for word in toys:
			if word!="":
				target=word
				break
	if not target.is_empty():station=Lines.stop_of(target)

func refresh() -> void:
	station=journal.current() if page=="story" else Lines.stop_of(journal.data.choice)
	if page=="map":station=browsing
	letters=""
	target=""
	rack=[]
	toys=Journal.EMPTY.duplicate()
	seats=Journal.EMPTY.duplicate()
	match_index=-1
	completed=false
	coat=journal.data.coat
	if page in ["show","history"]:_programme()
	record=journal.record(station)
	phase=int(record.phase)
	names=Lines.names(station)
	title=Lines.STOPS[station][1]
	match page:
		"story":_story()
		"yard":_free()
		"map":
			toys=names.duplicate()
			target=names[0]

func rhyming_train() -> bool:
	# 三个不同的整词才构成一列完整词族，重复同一件玩具仍可发车。
	return seats[0]!="" and seats[1]!="" and seats[2]!="" \
		and seats[0]!=seats[1] and seats[1]!=seats[2] and seats[2]!=seats[0] \
		and seats[0].substr(1)==seats[1].substr(1) and seats[1].substr(1)==seats[2].substr(1)

func instruction() -> String:
	match page:
		"story":return PROMPTS[phase]
		"map":return "选车站 · 已到过 %d/%d 站"%[journal.finished(),Lines.STOPS.size()]
		"yard":return "三个词的结尾听起来一样！" if rhyming_train() else "自由玩 · 把玩具送进车厢"
		"show":return "我的玩具演出"
		"history":return "演出盒 · 最近的列车"
	return ""

func guided_rack() -> int:
	if phase==Phase.CHANGE:return rack.find(target[0])
	if phase==Phase.BUILD:
		for i in 3:
			if not has_car(i):return rack.find(target[i])
	return -1

func toy_slot() -> int:
	if page=="story" and phase==Phase.COMPARE:return match_index
	return toys.find(target)

func _progress(next_phase:int) -> void:
	record.phase=next_phase
	preview_word=""
	journal.mark()

func find_toy(n:int) -> bool:
	if phase!=Phase.FIND or toys[n]!=target:return false
	_progress(Phase.FIRST)
	return true

func perform() -> void:
	if not is_action():return
	record.toys=int(record.toys)|(1<<int(phase/2))
	_progress(phase+1)

func put(i:int,car:int=-1) -> bool:
	if not visible_rack(i) or not is_puzzle():return false
	if phase==Phase.CHANGE:
		if car>0:return false
		preview_word=active_word(i)
		if preview_word!=target:return false
		_progress(Phase.SECOND)
		return true
	var pos:=target.find(rack[i])
	if pos<0 or (car>=0 and pos!=car):return false
	record.blocks=int(record.blocks)|(1<<pos)
	journal.mark()
	if record.blocks==7:_progress(Phase.THIRD)
	return true

func pair(n:int) -> bool:
	if phase!=Phase.COMPARE or n!=match_index:return false
	_progress(Phase.READY)
	return true

func depart() -> void:
	if phase!=Phase.READY:return
	record.rides=mini(Journal.RIDES,int(record.rides)+1)
	_progress(Phase.DONE)

func next_stop() -> int:
	for i in range(1,Lines.STOPS.size()):
		var n:=(journal.current()+i)%Lines.STOPS.size()
		if journal.record(n).rides==0:return n
	return (journal.current()+1)%Lines.STOPS.size()

func start(n:int,restart:bool=false) -> void:
	page="story"
	preview_word=""
	journal.data.station=Lines.STOPS[n][0]
	journal.data.editing=false
	var row:=journal.record(n)
	if restart and row.phase==Phase.DONE:
		row.phase=Phase.FIND
		row.blocks=0
	journal.mark()
	refresh()

func choose(word:String) -> void:
	if Lines.stop_of(word)<0:return
	page="yard"
	preview_word=""
	journal.data.choice=word
	journal.data.editing=true
	journal.mark()
	refresh()

func board(to:int,from:int=-1) -> void:
	if page!="yard" or to not in [-1,0,1,2] or from not in [-1,0,1,2]:return
	if from>=0 and seats[from].is_empty():return
	if to>=0:journal.data.seats[to]=seats[from] if from>=0 else target
	if from>=0:journal.data.seats[from]=seats[to] if to>=0 else ""
	journal.mark()
	refresh()

func livery() -> void:
	journal.data.coat=(int(journal.data.coat)+1)%Journal.COATS
	journal.mark()
	refresh()

func timetable() -> void:
	map_origin=page
	browsing=station
	page="map"
	refresh()

func history() -> void:
	page="history"
	history_index=0
	refresh()

func show_start() -> bool:
	if seats==Journal.EMPTY:return false
	show_origin=page
	if page=="yard":journal.remember()
	show_index=0
	while seats[show_index].is_empty():show_index+=1
	page="show"
	refresh()
	return true

func show_position() -> int:
	var pos:=0
	for n in show_index+1:pos+=int(not seats[n].is_empty())
	return pos

func browse(delta:int,looped:bool=true) -> bool:
	match page:
		"map":browsing=posmod(browsing+delta,Lines.STOPS.size())
		"history":
			if journal.data.history.is_empty():return false
			history_index=posmod(history_index+delta,journal.data.history.size())
		"show":
			var n:=show_index
			for i in 3:
				n+=delta
				if not looped and (n<0 or n>=3):return false
				n=posmod(n,3)
				if not seats[n].is_empty():
					show_index=n
					break
		_:return false
	refresh()
	return true

func back() -> bool:
	match page:
		"show":page=show_origin
		"history":page="yard"
		"map":page=map_origin
		"yard":
			page="story"
			journal.data.editing=false
			journal.mark()
		_:return false
	refresh()
	return true
