extends "res://common/surface.gd"
## 奇妙小巴入口。主控负责顶部导航、离开确认和共用声音，活动只持有本旅伴的行车簿。
const Routes=preload("res://math/voyage/routes.gd")
const Lines=preload("res://math/voyage/lines.gd")
const Ride=preload("res://math/voyage/ride.gd")
const Archive=preload("res://math/voyage/archive.gd")
const Stage=preload("res://math/voyage/stage.gd")
const Layout=preload("res://math/voyage/layout.gd")
const Hands=preload("res://math/voyage/hands.gd")
const Paint=preload("res://math/voyage/paint.gd")
const SUN:=Color("#ffca43")
const SEAT_ACTION:={"new":"点点刚上车的朋友","empty":"点亮空着的座位","riders":"点点车里的乘客","vacated":"点点刚空出来的座位","compare":"乘客多，还是空座多？"}
const NOTES:={
	"before":"先接排在前面的朋友","after":"先把乘客送到红屋","capacity":"空座不够，先送一程",
	"later":"先接到朋友再过来","again":"这一站已经接过啦","blocked":"先去铃铛站放下桥",
	"open":"桥放好啦","gap":"这里的路没有连起来","near":"先点相邻的路口","same":"小巴就在这里",
	"long":"先开完这一段","go":"按出发，照着箭头开","plan":"先排箭头，再按出发","direct":"点旁边的路口开过去",
	"pause":"小巴停好啦","trim":"点箭头，从那一步重新排","rewound":"可以换条路试试","swap_bad":"换过来走不通，原样保留",
	"edited":"两个箭头换好啦","edit":"拖动两个箭头换位置","marked":"这一盏已经点过啦",
	"vacant":"这里是空座","used":"这个座位有人啦","old":"找刚上车的朋友","unchanged":"看看留下的小脚印",
	"pair":"给一位乘客配一个空座","more":"乘客多","less":"空座多","equal":"一样多",
	"starred":"路线已收藏","known":"收藏里已经有啦","little":"先开一段路吧","full":"收藏已满，先收起一趟",
	"remove":"再点一下，从收藏里收起","removed":"已从收藏里收起","restart":"再点一下，回到发车点",
	"paint":"每个街区都藏着一种新车色","read":"车票上的图案是下车站","seat":"数数乘客和空座",
	"watch":"这趟路放完啦","next":"再开一趟或去下一站","last":"打开地图，看看别的街区"
}
var hub
var store:=Archive.new()
var scene:=Stage.new()
var controls:=Layout.new()
var hands:=Hands.new()
var art:=Paint.new()
var run
var page:=Layout.DRIVE
var world:=0
var stage:=0
var first_visit:=false
var finished:=false
var completed_now:=false
var active:=true
var running:=false
var pause_next:=false
var help_later:=false
var wait:=0.0
var previous_page:=Layout.DRIVE
var stars:=false
var index:=0
var item:={}
var film
var movie:=false
var clock:=0.0
var idle:=0.0
var guide:=""
var guide_time:=0.0
var confirm:=""
var confirm_time:=0.0
var speech_time:=0.0
var feedback:=""
var feedback_time:=0.0
var paired:=false
var warned:=false

func setup(host,lesson:Dictionary) -> void:
	hub=host
	store.open(str(lesson.storage).path_join("voyage"))
	first_visit=store.rev==0 and not store.read_only
	scene.setup(self)
	art.attach(self)
	_open(store.active,false)
	if store.read_only:
		_warn(true)
	elif store.recovered:_say("recover")
	elif finished:_say("last" if run.road.id==Routes.COUNT-1 else "next")
	elif not run.question.is_empty():_say(run.question.kind)
	elif not run.path.is_empty() or not run.tape.is_empty():_say("continue")
	else:_announce()

func diagnostic() -> Dictionary:
	return {"page":page,"id":run.road.id,"world":world,"stage":stage,"first":first_visit,
		"stop":run.car.at,"aboard":run.occupied(),"route":run.path,"arrows":run.tape.size(),
		"task":run.question.get("kind",""),"busy":scene.transit.busy(),"finished":finished,
		"completed_now":completed_now,"earned":store.completed.size(),"rev":store.rev}

func _say(key:String) -> void:
	hub.say(Lines.CUES.get(key,key))

func _sequence(lines:Array) -> void:
	var queue:=[]
	for key in lines:queue.append(Lines.CUES.get(key,key))
	hub.sequence(queue)

func _spark(p:Vector2) -> void:
	if hub.motion:hub.spark(p,SUN)

func _announce() -> void:
	if run.road.free:_say("free")
	elif finished:_say("last" if run.road.id==Routes.COUNT-1 else "next")
	else:_say(Lines.trip(run.road.id)[1])

func _title(text:String,duration:float=0) -> void:
	speech_time=duration
	if page==Layout.DRIVE and not run.road.free:hub.prompt(text,stage+1,6)
	else:hub.prompt(text)

func _ordinary() -> void:
	if page==Layout.MAP:
		_title("选街区，再点一个站牌")
	elif page==Layout.BOOK:
		if movie:_title("小巴放映中" if running else "按播放，接着看")
		elif item.is_empty():_title("点爱心收藏喜欢的路线" if stars else "开一段路，再回来看看")
		else:_title("收藏的路线" if stars else "最近走过的路")
	elif finished:
		_title("大家都到站啦！")
	elif not run.question.is_empty():
		_title(SEAT_ACTION[run.question.kind])
	elif running or scene.transit.busy():
		_title("照着箭头开" if running else "小巴出发啦")
	elif run.road.free:
		_title("再接一车，或者继续兜风" if run.parked(run.car) else "自由开车 · "+Lines.WORLDS[world])
	elif run.road.id==0:
		_title("点小兔，开车去接它" if run.car.took==0 else "点苹果，送小兔去果园")
	elif run.coding and not run.tape.is_empty():_title("排了 "+str(run.tape.size())+" 步，按出发")
	else:
		_title(Lines.trip(run.road.id)[0]+(" · 点路口排箭头" if run.coding else " · 点路口开车"))

func _cue(key:String,sound:bool=true) -> void:
	if NOTES.has(key):_title(NOTES[key],3.4)
	else:_ordinary()
	if sound:_say(key)

func _layout() -> void:
	controls.build(self)
	art.refresh()

func _clear() -> void:
	art.refresh()
	hands.cancel()
	idle=0
	guide=""
	guide_time=0
	confirm=""
	confirm_time=0
	feedback=""
	feedback_time=0
	speech_time=0
	paired=false
	help_later=false
	pause_next=false

func _open(id:int,speak:bool=true) -> void:
	_clear()
	movie=false
	running=false
	film=null
	item={}
	store.select(id)
	run=store.room(id)
	page=Layout.DRIVE
	world=run.road.world
	stage=id%6 if id<Routes.COUNT else -1
	finished=run.finished()
	completed_now=false
	scene.street(run,store.paint,hub.motion)
	_layout()
	_ordinary()
	if speak:
		if not run.question.is_empty():_say(run.question.kind)
		else:_announce()
	if id==0 and not finished:_guide(false)

func _map() -> void:
	_clear()
	page=Layout.MAP
	movie=false
	running=false
	film=null
	item={}
	scene.map(hub.motion)
	_layout()
	_ordinary()
	hub.fx("page")
	_say("map")

func items() -> Array:
	return store.favorites if stars else store.recent

func _book(favorites:bool) -> void:
	if page!=Layout.BOOK:previous_page=page
	stars=favorites
	page=Layout.BOOK
	_show(0)
	if item.is_empty():_say("empty_book" if stars else "none")
	else:_say("saved" if stars else "recent")

func _show(n:int) -> void:
	_clear()
	movie=false
	running=false
	index=posmod(n,items().size()) if not items().is_empty() else 0
	item={} if items().is_empty() else items()[index]
	if item.is_empty():
		film=null
		scene.street(run,store.paint,hub.motion)
	else:
		film=Ride.new(Routes.make(item.id,item.round))
		film.restore(item,true)
		scene.street(film,item.paint,hub.motion)
	_layout()
	_ordinary()
	hub.fx("page")

func _play() -> void:
	if item.is_empty():return
	_clear()
	film=Ride.new(Routes.make(item.id,item.round))
	scene.street(film,item.paint,hub.motion)
	running=true
	movie=true
	wait=.36
	_say("replay")
	_layout()
	_ordinary()

func _pin() -> void:
	var key:=store.add_star(item if page==Layout.BOOK else store.photo(run))
	if key=="":
		_warn(true)
		return
	_cue(key)
	if key=="starred":
		hub.fx("stamp")
		_spark(controls.at("heart"))
		hub.cheer()

func _ask(key:String,cue:String) -> bool:
	if key==confirm and confirm_time>0:
		confirm=""
		confirm_time=0
		return true
	confirm=key
	confirm_time=4
	_cue(cue)
	hub.fx("tap")
	return false

func _issue(key:String,button:String) -> void:
	feedback=button
	feedback_time=.52
	hub.fx("soft")
	_cue(key)
	if page==Layout.DRIVE and key not in ["same","swap_bad"]:_guide(false)

func _launch(event:Dictionary,reverse:bool=false) -> void:
	hands.cancel()
	wait=0
	idle=0
	guide=""
	guide_time=0
	completed_now=false
	scene.begin(event,reverse,movie)
	hub.fx("roll")
	_layout()
	_ordinary()

func _next_segment() -> void:
	if movie:
		if film.path.length()>=item.path.length():
			_show(index)
			_cue("watch")
			return
		var to:=Routes.index(item.path[film.path.length()])
		_launch(film.preview(film.car,to))
		return
	if run.tape.is_empty() or not run.question.is_empty() or finished:
		running=false
		_layout()
		_ordinary()
		return
	var next:int=run.road.links[run.car.at][run.tape[0]]
	_launch(run.preview(run.car,next))

func _drive(to:int) -> void:
	if run.coding:
		var reason:String=run.extend(to)
		if reason!="":
			_issue(reason,"node/"+str(to))
			return
		store.touch()
		hub.fx("block")
		_layout()
		_ordinary()
		_spark(controls.at("slot/"+str(run.tape.size()-1)))
		if run.tape.size()==1 and run.road.id==6:_say("go")
		return
	var reason:String=run.problem(run.car,to)
	if reason!="":
		_issue(reason,"node/"+str(to))
		return
	_launch(run.preview(run.car,to))

func _go() -> void:
	if running:
		running=false
		pause_next=scene.transit.busy()
		if not pause_next:_cue("pause")
		_layout()
		return
	if scene.transit.busy():return
	if movie:
		running=true
		wait=0
		_ordinary()
		return
	if run.tape.is_empty():
		_issue("plan","go")
		return
	running=true
	pause_next=false
	_next_segment()

func _arrival(event:Dictionary,earned:bool) -> void:
	if finished:
		hub.fx("win")
		hub.cheer()
		scene.wake(3.1)
		_spark(scene.lens.station(run.car.at))
		var lines:=[Lines.trip(run.road.id)[2]]
		var riders:=Ride.mask_count(event.off)
		if riders>=4:lines.push_front(Lines.DROPS[riders-1])
		if earned:lines.append("gift")
		_sequence(lines)
		return
	if run.road.free and event.off and run.parked(run.car):
		hub.cheer()
		hub.fx("win")
		_say("delivered")
		_spark(scene.lens.station(run.car.at))
		return
	if not run.question.is_empty():
		var keys:=[]
		if event.tag=="home":keys.append("home")
		keys.append(run.question.kind)
		_sequence(keys)
		return
	if event.on:
		if run.road.id==0:
			_say("first")
			_guide(false)
		elif event.no_space:_say(Lines.SPACES[0])
		else:_say(Lines.BOARDS[Ride.mask_count(event.on)-1])
	elif event.off:_say(Lines.DROPS[Ride.mask_count(event.off)-1])
	elif event.tag!="":
		_cue(event.tag)
		if event.tag in ["before","after","capacity"]:_guide(false)
	elif not running and pause_next:_cue("pause")

# 抵达后才改变路线历史，后台、返回和正常播放从同一处提交本段，不会重复上车。
func _arrived(sound:bool=true) -> void:
	if not scene.transit.busy():return
	var event:=scene.transit.event
	var reverse:=scene.transit.reverse
	var help:=help_later
	help_later=false
	if movie:
		film.arrive(event,true)
		scene.park(film.car)
		wait=.37 if event.on or event.off else .13
		if film.path.length()>=item.path.length():
			_show(index)
			if sound:_cue("watch")
		else:
			_layout()
			_ordinary()
		return
	var earned:=false
	if not reverse:
		run.arrive(event)
		finished=run.finished()
		completed_now=finished
		earned=store.log_ride(run)
		if finished or (run.road.free and event.off and run.parked(run.car)):try_preserve()
	scene.park(run.car)
	if run.tape.is_empty() or not run.question.is_empty() or finished:running=false
	wait=.48 if event.on or event.off or event.tag=="open" else .13
	hands.cancel()
	idle=0
	_layout()
	_ordinary()
	if sound:
		if reverse:_cue("rewound")
		else:_arrival(event,earned)
		if help:_guide(true)
	pause_next=false

func _undo() -> void:
	var result:Dictionary=run.rewind()
	if result.is_empty():return
	finished=false
	completed_now=false
	running=false
	paired=false
	store.touch()
	if result.has("trim"):
		_layout()
		hub.fx("tidy")
		_ordinary()
	else:_launch(result,true)

func _restart() -> void:
	if not finished and not run.parked(run.car) and (not run.path.is_empty() or not run.tape.is_empty()) and not _ask("again","restart"):return
	if not try_preserve():return
	var id:int=run.road.id
	store.restart(id)
	_open(id,id<Routes.COUNT)
	if id>=Routes.COUNT:_say("another")
	hub.fx("toy")

func _seat(n:int) -> void:
	if run.question.is_empty():
		_sequence([Lines.RIDERS[run.occupied()],Lines.SPACES[run.spaces()]])
		hub.fx("pop")
		return
	if run.question.kind=="compare":
		paired=true
		_cue("pair")
		return
	var result:Dictionary=run.light(n)
	if result.is_empty():return
	if result.has("wrong"):
		_issue(result.wrong,"seat/"+str(n))
		return
	store.touch()
	hub.fx("pop")
	_spark(controls.at("seat/"+str(n)))
	_layout()
	_ordinary()
	if result.done:
		hub.cheer()
		match result.kind:
			"empty":_say(Lines.SPACES[result.count])
			"riders":_sequence([Lines.NUMBERS[result.count-1],Lines.RIDERS[result.count]])
			"new":_say("sat")
			"vacated":_say("lit")
		if not run.tape.is_empty():_guide(false)
	else:_say(Lines.NUMBERS[result.count-1])

func _compare(n:int) -> void:
	var result:String=run.compare(n)
	if result=="":return
	if result=="pair":
		paired=true
		_issue("pair","compare/"+str(n))
		return
	_spark(controls.at("compare/"+str(n)))
	store.touch()
	hub.fx("yes")
	hub.cheer()
	paired=false
	_layout()
	_cue(result)
	if not run.tape.is_empty():_guide(false)

func _mode() -> void:
	if not run.tape.is_empty():
		_cue("trim")
		guide="slot/0"
		guide_time=3.2
		return
	run.coding=not run.coding
	store.touch()
	hub.fx("paper")
	_layout()
	_cue("plan" if run.coding else "direct")

func swap_slots(a:int,b:int) -> void:
	if run.tape[a]==run.tape[b]:
		_cue("edit")
		return
	if not run.swap(a,b):
		_issue("swap_bad","slot/"+str(a))
		return
	store.touch()
	hub.fx("block")
	_layout()
	_cue("edited")

func _repaint() -> void:
	var n:=store.repaint()
	if n<0:
		_cue("paint")
		return
	scene.repaint(n)
	_say(Lines.PAINT[n])
	hub.fx("mix")
	_spark(controls.coach)

func act(key:String) -> void:
	var id:=key.get_slice("/",0)
	var n:=int(key.get_slice("/",1)) if key.contains("/") else 0
	match id:
		"node":_drive(n)
		"seat":_seat(n)
		"compare":_compare(n)
		"paint","coach":_repaint()
		"title":
			if run.question.is_empty():_announce()
			else:hint()
		"go":_go()
		"mode":_mode()
		"slot":
			run.trim(n)
			store.touch()
			hub.fx("tidy")
			_layout()
			_ordinary()
		"repeat":
			var issue:String=run.repeat_last()
			if issue!="":_issue(issue,"repeat")
			else:
				store.touch()
				_layout()
				_ordinary()
				hub.fx("block")
		"undo":_undo()
		"again":_restart()
		"advance":
			if run.road.id==Routes.COUNT-1:_map()
			else:_open(run.road.id+1)
		"world":
			world=n
			_spark(controls.at(key))
			_say(Lines.WORLDS[world])
			hub.fx("toy")
		"stage":_open(world*6+n)
		"course":_open(store.course)
		"free":_open(Routes.COUNT+world)
		"return","resume":back()
		"map":_map()
		"saved","recent","book":_book(id=="saved")
		"play":_play()
		"stop":_show(index)
		"drive":_open(item.id)
		"previous","following":_show(index+(-1 if id=="previous" else 1))
		"heart":_pin()
		"remove":
			if not _ask("remove","remove"):return
			if not store.remove_star(index):
				_warn(true)
				return
			_show(mini(index,items().size()-1))
			_cue("removed")

func start_touch(key:String) -> void:
	idle=0
	guide=""
	guide_time=0
	scene.wake(1.9)
	if key!=confirm and confirm!="":
		confirm=""
		confirm_time=0
		_ordinary()

func preview(key:String) -> void:
	var id:=key.get_slice("/",0)
	var n:=int(key.get_slice("/",1)) if key.contains("/") else 0
	match id:
		"world":_say(Lines.WORLDS[n])
		"stage":_say(Lines.trip(world*6+n)[1])
		"node":
			var cursor:Dictionary=controls.preview.cursor
			if n in run.road.waits:_say("pickup" if run.approach(cursor,run.road.waits[n])=="" else run.approach(cursor,run.road.waits[n]))
			elif n==run.road.bell:_say("open" if cursor.open else "blocked")
			elif n==run.road.home or n==run.road.goal:_say("read")
			elif run.problem(cursor,n)=="":_say(Lines.DIRECTIONS[Routes.direction(cursor.at,n)])
			else:_say(run.problem(cursor,n))
		"title":
			if run.road.free:_say("free")
			else:_say("read")
		"coach":_say(Lines.TITLE)
		"paint":_say("paint")
		"seat":_say(run.question.get("kind","seat"))
		"compare":_say("compare")
		"mode":_say("direct" if run.coding else "plan")
		"heart":_say("add")
		"slot":_say("edit" if run.tape.size()>1 else "trim")
		"map":_say("map")
		"repeat":_say("repeat")
		"undo":_say("undo")
		"go":_say("running" if running else "go")
		"saved":_say("saved")
		"recent","book":_say("recent")
		"free":_say("free")
		"advance":_say("next" if run.road.id<Routes.COUNT-1 else "last")
		"play":_say("replay")
		"remove":_say("remove")
		"again":_say("restart")
		_:_say(Lines.TITLE)
	_spark(controls.at(key))

func _guide(say:bool) -> void:
	var cue:=""
	if page==Layout.MAP:
		var next:=0
		for n in 6:
			if not store.completed.has(world*6+n):
				next=n
				break
		guide="stage/"+str(next)
		cue=Lines.trip(world*6+next)[1]
	elif page==Layout.BOOK:
		if movie:
			guide="go"
			cue="running" if running else "go"
		elif item.is_empty():
			guide="return"
			cue="empty_book" if stars else "none"
		else:
			guide="play"
			cue="replay"
	else:
		guide=run.tip()
		if guide.begins_with("node/"):
			var n:=int(guide.get_slice("/",1))
			cue=Lines.DIRECTIONS[Routes.direction(run.car.at,n)]
			if run.road.id==0:cue=Lines.trip(0)[1] if run.car.took==0 else "first"
		elif guide.begins_with("seat/") or guide.begins_with("compare/"):
			cue=run.question.kind
			if cue=="compare":paired=true
		elif guide=="advance":cue="last" if run.road.id==Routes.COUNT-1 else "next"
		elif guide=="again":cue="any"
		else:cue=guide
	guide_time=4.2 if say else 3.2
	if say:_say(cue)

func hint() -> void:
	art.refresh()
	hands.cancel()
	idle=0
	confirm=""
	confirm_time=0
	if page==Layout.DRIVE and (scene.transit.busy() or running):
		running=false
		if scene.transit.busy():
			help_later=true
			return
		_layout()
	_ordinary()
	_guide(true)

func touch(kind:String,p:Vector2) -> void:
	if not active:return
	hands.touch(self,kind,p)
	if kind!="move" or not hands.key.is_empty():art.refresh()

func tick(dt:float) -> void:
	if not active:return
	clock+=dt
	hands.tick(self,dt)
	if not store.tick(dt):_warn()
	var ended:=scene.tick(dt,hub.motion)
	if scene.transit.busy():
		if scene.transit.phase.docked and not scene.transit.at_door:
			scene.transit.at_door=true
			var event:=scene.transit.event
			if event.on or event.off:hub.fx("door")
			elif event.tag=="open":hub.fx("coin")
		if ended:_arrived()
	elif running:
		wait=maxf(0,wait-dt)
		if wait<=0:_next_segment()
	if speech_time>0:
		speech_time=maxf(0,speech_time-dt)
		if speech_time<=0:_ordinary()
	if feedback_time>0:
		feedback_time=maxf(0,feedback_time-dt)
		if feedback_time<=0:feedback=""
	if confirm_time>0:
		confirm_time=maxf(0,confirm_time-dt)
		if confirm_time<=0:
			confirm=""
			_ordinary()
	if guide_time>0:
		guide_time=maxf(0,guide_time-dt)
		if guide_time<=0:guide=""
	if hands.key.is_empty() and not scene.transit.busy() and not running and confirm=="" and not hub.speaking():
		idle+=dt
		if idle>=8.4:
			idle=0
			if page==Layout.DRIVE and not finished and not run.road.free:_guide(false)
	art.sync(self)

func _warn(force:bool=false) -> void:
	if warned and not force:return
	warned=true
	if store.bad_original:hub.note("行车簿暂时打不开，已保留原件")
	elif store.read_only:hub.note("新版行车簿已保留，请更新应用")
	else:hub.note("路线还没存好，请留些空间再试")

func try_preserve() -> bool:
	var ok:=store.save()
	if ok:warned=false
	else:_warn(true)
	return ok

func _pause() -> void:
	_clear()
	running=false
	if scene.transit.busy():_arrived(false)
	_layout()
	_ordinary()

func back() -> bool:
	if not active:return false
	if not confirm.is_empty() or hands.dragging:
		_clear()
		_ordinary()
		return true
	if page==Layout.BOOK:
		if movie:_show(index)
		elif previous_page==Layout.MAP:_map()
		else:_open(store.active,false)
		return true
	if page==Layout.MAP:
		_open(store.active,false)
		return true
	_pause()
	if run.road.free:
		if not try_preserve():return false
		_open(store.course,false)
		return true
	return false

func suspend() -> void:
	if not active:return
	_pause()
	try_preserve()

func abandon_changes() -> void:
	store.discarded=true

func leave() -> void:
	if not active:return
	if not store.discarded:suspend()
	active=false
	scene.release()

func _draw() -> void:
	if active and run!=null:scene.draw(self)
