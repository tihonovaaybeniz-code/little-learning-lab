extends "res://common/surface.gd"
## 拼读列车入口。主控负责学科、旅伴、离开确认和配音。本页只推动小火车里的动作。
const Lines=preload("res://english/voyage/lines.gd")
const Route=preload("res://english/voyage/route.gd")
const Journal=preload("res://english/voyage/journal.gd")
const Layout=preload("res://english/voyage/layout.gd")
const Hand=preload("res://english/voyage/hand.gd")
const View=preload("res://english/voyage/view.gd")
const Phase=Journal.Phase
const SAY=Lines.GUIDE
const SUN:=Color("ffba36")
const PLAY:=Color("14ac9e")
const ACTION_FX:={
	"cat":"toy","hat":"wing","mat":"cloth","fan":"wing","pan":"pop","van":"roll",
	"map":"paper","cap":"cloth","nap":"soft","hen":"wing","pen":"brush","ten":"pop",
	"jet":"wing","wet":"splash","net":"basket","pig":"bubble","dig":"brush","big":"pop",
	"sit":"toy","fit":"block","hit":"snap","dip":"mix","sip":"pour","zip":"tidy",
	"mop":"brush","top":"roll","hop":"toy","pot":"door","dot":"stamp","hot":"wing",
	"bug":"wing","rug":"cloth","mug":"mix","sun":"yes","bun":"door","run":"roll",
	"hut":"door","nut":"roll","cut":"snip","cub":"toy","tub":"bubble","rub":"cloth"
}
var mode:="voyage"
var hub
var view
var trip:=Route.new()
var hand:=Hand.new()
var motion:=true
var disposed:=false
var saved_warning:=false
var first_visit:=false
var welcome_needed:=false
var focused_car:=-1
var journey_complete:=false
var pending:=""
var age:=9.0
var clock:=0.0
var idle:=0.0
var event:={}
var spins:=[0.0,0.0,0.0]
var last:={}
var captions:={}
var transient:=false
var assisted:=false
var help_from:=""
var help_to:=""
var help_style:=""
var help_age:=0.0
var show_paused:=false
var show_done:=false
var show_time:=0.0
var show_motion:=0.0

func setup(host,lesson:Dictionary) -> void:
	hub=host
	motion=bool(hub.motion)
	trip.setup(str(lesson.get("storage","")))
	first_visit=not trip.journal.data.intro
	welcome_needed=first_visit
	if first_visit and trip.journal.blocked.is_empty():
		trip.journal.data.intro=true
		trip.journal.mark()
	if is_inside_tree():view=View.new()
	_refresh()
	_announce()
	_save()

func _save() -> void:
	if try_preserve():return
	if not saved_warning:
		saved_warning=true
		hub.note("列车暂时没能保存，离开时可以重试")
		if view!=null:view.sync(self)

func try_preserve() -> bool:
	if trip.journal.abandoned:return true
	if not trip.journal.preserve():return false
	if saved_warning:
		saved_warning=false
		if view!=null:view.sync(self)
	return true

func abandon_changes() -> void:
	trip.journal.abandon()

func suspend() -> void:
	if disposed:return
	hand.cancel()
	_save()
	if view!=null:view.sync(self)

func leave() -> void:
	if disposed:return
	hand.cancel()
	try_preserve()
	if view!=null:view.dispose()
	view=null
	disposed=true

func back() -> bool:
	if disposed:return false
	hand.cancel()
	if pending!="":
		if view!=null:view.sync(self)
		return false
	if not trip.back():
		if view!=null:view.sync(self)
		return false
	_refresh()
	_announce()
	_save()
	return true

func _header() -> void:
	var prompt:=trip.instruction()
	match trip.page:
		"story":hub.prompt(prompt,mini(trip.phase+1,8),8)
		"show":hub.prompt(prompt,trip.show_position(),3-trip.seats.count(""))
		"history":
			var total:int=trip.journal.data.history.size()
			if total>0:hub.prompt(prompt,trip.history_index+1,total)
			else:hub.prompt(prompt)
		_:hub.prompt(prompt)

func _refresh() -> void:
	trip.refresh()
	_header()
	focused_car=-1
	pending=""
	assisted=false
	help_from=""
	help_to=""
	help_style=""
	event={}
	age=9
	idle=0
	spins=[0.0,0.0,0.0]
	show_paused=false
	show_done=false
	show_time=0
	show_motion=0
	journey_complete=trip.completed
	if view!=null:view.build(self)

func _pulse(kind:String,origin:String="",dest:String="",extra:float=0.0) -> void:
	event={"kind":kind,"from":origin,"to":dest,"extra":extra}
	if hand.carrying():event.release=hand.finger-Vector2.DOWN*12
	age=0
	idle=0
	help_from=""
	help_to=""
	help_style=""

func _say(lines:Array,brief:bool=false) -> void:
	var keys:=[]
	captions={}
	transient=brief
	idle=0
	for row in lines:
		if row is Dictionary and not row.is_empty():
			last=row
			captions[row.key]=row
			if keys.is_empty() or keys[-1]!=row.key:keys.append(row.key)
		elif row is String and not row.is_empty():keys.append(row)
	if keys.size()==1:hub.say(keys[0])
	elif keys.size()>1:hub.sequence(keys)
	if view!=null:view.sync(self)

func echo_line() -> Dictionary:
	var key:String=hub.current_voice() if hub.has_method("current_voice") else ""
	return captions.get(key,last).duplicate()

func _words(values:Array) -> Array:
	var result:=[]
	for item in values:
		if not item.is_empty():result.append(Lines.word_line(item))
	return result

func _announce() -> void:
	last={}
	if trip.page=="yard":
		_say([SAY.play,Lines.word_line(trip.target)])
		return
	if trip.page=="map":
		_say([SAY.stops]+_words(trip.names))
		return
	if trip.page=="history":
		if trip.target=="":_say([SAY.nodraft])
		else:_say([SAY.history]+_words(trip.seats))
		return
	var word:=Lines.word_line(trip.target)
	match trip.phase:
		Phase.FIND:
			_say([SAY.start if welcome_needed else SAY.find,Lines.story(trip.station),word])
			welcome_needed=false
		Phase.FIRST,Phase.SECOND,Phase.THIRD:
			_say([word,Lines.action(trip.target)])
			_action_guide()
		Phase.CHANGE:_say([SAY.change,Lines.word_line(trip.letters),word])
		Phase.BUILD:_say([SAY.build,word])
		Phase.COMPARE:_say([SAY.compare]+_words([trip.target,trip.toys[0],trip.toys[2],trip.target]))
		Phase.READY:_say([Lines.story(trip.station,true),SAY.ready])
		Phase.DONE:_say([Lines.story(trip.station,true),SAY.next])

func _demo(a:String,b:String="",style:String="tap") -> void:
	help_from=a
	help_to=b
	help_style=style
	help_age=0.0

func _action_guide() -> void:
	_demo("toy/1","",Lines.row_for(trip.target)[2])

func hint() -> void:
	if disposed:return
	hand.cancel()
	demonstrate()
	if view!=null:view.sync(self)

func demonstrate() -> void:
	assisted=true
	if pending!="":
		_demo("right")
		_say([Lines.example(trip.target)] if pending=="perform" else _words(trip.names))
		return
	match trip.page:
		"map":
			_demo("go" if trip.map_origin=="story" else "create")
			_say([SAY.stops]+_words(trip.names))
			return
		"yard":
			var empty:=trip.seats.find("")
			if focused_car>=0:
				_demo("replace")
				_say([SAY.seat,Lines.word_line(trip.target)])
			elif empty!=-1:
				_demo("toy/1","car/"+str(empty),"bring")
				_say([SAY.seat,Lines.word_line(trip.target)])
			else:
				_demo("engine")
				_say([SAY.show])
			return
		"show":
			if show_done:
				_demo("engine")
				_say([SAY.again])
			elif show_paused:
				_demo("center")
				_say([SAY.pause])
			else:_read_show()
			return
		"history":
			_demo("center")
			_announce()
			return
	var word:=Lines.word_line(trip.target)
	match trip.phase:
		Phase.FIND:
			_demo("toy/"+str(trip.toy_slot()))
			_say([SAY.reveal,word])
		Phase.FIRST,Phase.SECOND,Phase.THIRD:
			_action_guide()
			var action:=Lines.action(trip.target)
			_say([action.zh,SAY.act,action])
		Phase.CHANGE:
			_demo("rack/"+str(trip.guided_rack()),"car/0","bring")
			_say([SAY.first,word])
		Phase.BUILD:_guide_slot(trip.guided_rack())
		Phase.COMPARE:
			_demo("toy/"+str(trip.match_index),"toy/1","bring")
			_say([SAY.join,word,Lines.word_line(trip.toys[trip.match_index])])
		Phase.READY:
			_demo("engine")
			_say([SAY.ready])
		Phase.DONE:
			_demo("center")
			_say([SAY.next])

func _guide_slot(i:int) -> void:
	assisted=true
	_demo("rack/"+str(i),"car/"+str(trip.target.find(trip.rack[i])),"bring")
	_say([SAY.load,Lines.word_line(trip.target)])

func _spot_word(id:String) -> String:
	var i:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"rack":return trip.active_word(i)
		"toy":return trip.toys[i]
		"car":
			if not trip.seats[i].is_empty():return trip.seats[i]
			if not trip.letters.is_empty():return trip.letters
	return trip.target

func audition(id:String) -> void:
	if id.begins_with("station/"):
		_say(_words(Lines.names(int(id.get_slice("/",1)))),true)
		return
	if id=="caption" and not last.is_empty():
		_say([echo_line()],transient)
		return
	if id=="engine":
		_say([SAY.train])
		return
	var word:=_spot_word(id)
	if word!="":_say([Lines.word_line(word)],true)

func rotate_toy(i:int,turn:float) -> void:
	spins[i]=wrapf(turn,-PI,PI)
	hub.fx("soft")
	audition("toy/"+str(i))

func _choose_toy(i:int) -> void:
	var toy:String=trip.toys[i]
	if toy=="":return
	var spot:="toy/"+str(i)
	if trip.page=="yard" or trip.is_action():
		perform()
		return
	if trip.page=="show":
		_read_show()
		return
	if trip.page!="story" or trip.phase not in [Phase.FIND,Phase.COMPARE]:
		hub.fx("toy")
		_pulse("play",spot)
		_say([Lines.word_line(toy),Lines.example(toy)],true)
		return
	var choosing:=trip.phase==Phase.FIND
	if not choosing and i==1:
		_say(_words([trip.target,trip.toys[0],trip.toys[2],trip.target]))
		return
	var correct:=trip.find_toy(i) if choosing else trip.pair(i)
	if not correct:
		hub.fx("soft")
		_pulse("peek",spot)
		assisted=true
		var destination:="toy/"+str(trip.toy_slot())
		if choosing:_demo(destination)
		else:_demo(destination,"toy/1","bring")
		var cue:=[Lines.word_line(toy),SAY.reveal,Lines.word_line(trip.target)]
		if not choosing:cue=[Lines.word_line(trip.target),Lines.word_line(toy),SAY.join,Lines.word_line(trip.toys[trip.match_index])]
		_say(cue,true)
		return
	hub.spark(Layout.TOYS[i],SUN)
	hub.fx("yes")
	_refresh()
	_save()
	if choosing:
		_pulse("enter",spot,"toy/1")
		_announce()
	else:
		_pulse("join",spot)
		_say([Lines.word_line(trip.target),Lines.word_line(toy),SAY.pair,SAY.ready])
		_demo("engine")
		hub.cheer()

func perform(amount:float=0.0) -> void:
	if pending!="" or (not trip.is_action() and trip.page!="yard"):return
	var action:String=trip.target
	_pulse("perform","toy/1","",amount)
	hub.spark(Layout.TOYS[1]+Vector2(57,-38),SUN)
	hub.fx(ACTION_FX[action])
	_say([Lines.example(action)])
	if trip.page=="story":
		trip.perform()
		pending="perform"
		_save()

func load_block(i:int,car:int=-1) -> void:
	if not trip.is_puzzle() or not trip.visible_rack(i) or pending!="":return
	var swap:=trip.phase==Phase.CHANGE
	var dest:=0 if swap else trip.target.find(trip.rack[i])
	var initial:=trip.letters
	var next_word:=trip.active_word(i)
	var from:="rack/"+str(i)
	if not trip.put(i,car):
		if not swap:
			_guide_slot(i)
			return
		if car>0:
			demonstrate()
			return
		# 另一块开头也是真词。让它变出来，保留任务，孩子可以立即再换。
		_refresh()
		_pulse("change",from,"car/0")
		hub.fx("block")
		_say([Lines.word_line(initial),Lines.word_line(next_word),SAY.first,Lines.word_line(trip.target)])
		assisted=true
		_demo("rack/"+str(trip.guided_rack()),"car/0","bring")
		return
	hub.fx("block")
	hub.spark(Layout.WAGONS[dest],PLAY)
	_refresh()
	_save()
	_pulse("change" if swap else "load",from,"car/"+str(dest))
	if swap:
		_say([Lines.word_line(initial),Lines.word_line(next_word),SAY.same,Lines.action(next_word)])
		_action_guide()
	elif trip.phase==Phase.THIRD:
		hub.cheer()
		_announce()
	else:
		last=Lines.word_line(trip.target)
		captions={}
		if not hub.speaking():_say([last])

func _drive() -> void:
	if trip.page in ["yard","history"]:
		if not trip.show_start():
			_say([SAY.empty,Lines.word_line(trip.target)])
			_demo("toy/1","car/0","bring")
			return
		_refresh()
		_read_show()
		_save()
		hub.fx("roll")
		return
	if trip.page=="show":
		_replay_show()
		return
	if trip.phase==Phase.READY:
		trip.depart()
		_pulse("drive","engine")
		pending="ride"
		hub.fx("roll")
		hub.cheer()
		_say([SAY.leave]+_words(trip.names))
		_save()
		return
	_pulse("whistle","engine")
	hub.fx("toy")
	_say(_words(trip.names),true)

func _settle(announce:bool=true) -> void:
	var old:=pending
	_refresh()
	if not announce:return
	if old=="perform":_announce()
	elif old=="ride":
		hub.spark(Layout.ENGINE,SUN)
		_say([Lines.story(trip.station,true),SAY.all if trip.journal.finished()==Lines.STOPS.size() else SAY.next])
		_demo("center")

func arrange(to:int,from:int=-1) -> void:
	if trip.page!="yard" or (from>=0 and trip.seats[from]==""):return
	var item:String=trip.seats[from] if from>=0 else trip.target
	trip.board(to,from)
	_refresh()
	_save()
	var start:="car/"+str(from) if from>=0 else "toy/1"
	var dest:="car/"+str(to) if to>=0 else ""
	_pulse("board",start,dest)
	hub.fx("basket" if to>=0 else "soft")
	if to>=0:hub.spark(Layout.WAGONS[to],PLAY)
	var lines:=[Lines.word_line(item)]
	if to>=0 and trip.rhyming_train():
		hub.cheer()
		for p in Layout.WAGONS:hub.spark(p,SUN)
		lines=[SAY.pair]+_words(trip.seats)
		_demo("engine")
	elif to>=0 and from<0:
		var count:=3-trip.seats.count("")
		lines.append(SAY.show if count==3 else (SAY.swap if count==1 else SAY.lift))
	_say(lines)

func _read_show() -> void:
	show_time=0.0
	show_motion=0.0
	show_paused=false
	show_done=false
	_pulse("play","toy/1")
	_say([Lines.word_line(trip.target),Lines.example(trip.target)])

func _replay_show() -> void:
	for i in 3:
		if trip.seats[i]!="":
			trip.show_index=i
			break
	_refresh()
	_read_show()

func _browse(delta:int) -> void:
	if not trip.browse(delta):return
	_refresh()
	hub.fx("page")
	if trip.page=="show":_read_show()
	elif trip.page=="map":_say(_words(trip.names))
	else:_say(_words(trip.seats))

func _control(id:String) -> void:
	match trip.page:
		"story":
			if id=="left":
				trip.choose(trip.target)
				_refresh()
				_announce()
				_save()
			elif trip.completed:
				trip.start(trip.station if id=="right" else trip.next_stop(),true)
				_refresh()
				_announce()
				_save()
			elif trip.phase==Phase.READY:
				if id=="center":_say(_words(trip.names))
				else:_drive()
			elif id=="right":demonstrate()
			elif trip.is_action():_say([Lines.action(trip.target)])
			elif trip.phase==Phase.COMPARE:_say(_words([trip.target,trip.toys[0],trip.toys[2],trip.target]))
			else:_say([Lines.word_line(trip.target)])
		"yard":
			if id=="left":trip.start(trip.journal.current())
			else:trip.history()
			_refresh()
			_announce()
			_save()
		"history":
			if id=="left" or trip.target=="":back()
			elif id=="right":
				# 恢复已存的演出时保留原来的列车，孩子可以从最近演出中再取回。
				if trip.journal.data.seats!=Journal.EMPTY:trip.journal.remember()
				trip.journal.data.seats=trip.seats.duplicate()
				trip.journal.data.coat=trip.coat
				trip.choose(trip.target)
				_refresh()
				_announce()
				_save()
			else:_drive()
		"show":
			if id=="left":back()
			elif id=="right" or show_done:_replay_show()
			elif show_paused:_read_show()
			else:
				show_paused=true
				_say([SAY.pause])

func _touch_car(i:int) -> void:
	if trip.page=="yard":
		if trip.seats[i]=="":arrange(i)
		else:
			# 已占用的车厢先点读并亮出两种明确操作，双击也不会意外删除。
			focused_car=-1 if focused_car==i else i
			_say([Lines.word_line(trip.seats[i]),SAY.lift],true)
	elif trip.page=="story" and trip.completed:
		trip.preview_word=trip.seats[i]
		_refresh()
		_pulse("play","toy/1")
		_say([Lines.word_line(trip.target),Lines.example(trip.target)])
		hub.fx(ACTION_FX[trip.target])
	elif trip.page=="show" and trip.seats[i]!="":
		trip.show_index=i
		_refresh()
		_read_show()
	elif trip.is_puzzle() and trip.phase==Phase.BUILD and not trip.has_car(i):
		_guide_slot(trip.rack.find(trip.target[i]))
	else:
		var word:=_spot_word("car/"+str(i))
		if word!="":
			_pulse("tap","car/"+str(i))
			_say([Lines.word_line(word)],true)
			hub.fx("block")

func press(id:String) -> void:
	if disposed:return
	if id=="chinese":
		trip.journal.data.bilingual=not trip.journal.data.bilingual
		trip.journal.mark()
		_save()
		hub.fx("book")
		if view!=null:view.sync(self)
		return
	if id=="caption":
		if not last.is_empty():_say([echo_line()],transient)
		return
	if pending!="":
		if id=="map" or id=="left":_settle(false)
		elif id in ["right","engine"]:_settle()
		elif id=="center":
			_say([Lines.example(trip.target)] if pending=="perform" else _words(trip.names))
		else:audition(id)
		if id not in ["map","left"]:return
	var i:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"back":back()
		"goal":demonstrate()
		"map":
			trip.timetable()
			_refresh()
			_announce()
		"station":
			trip.browsing=i
			_refresh()
			_say(_words(trip.names))
			hub.fx("page")
		"prev","next":_browse(-1 if id=="prev" else 1)
		"go","create":
			if id=="go":trip.start(trip.station,true)
			else:trip.choose(trip.names[0])
			_refresh()
			_announce()
			_save()
		"rack":
			if trip.page=="yard":
				var old:=trip.target
				trip.choose(trip.active_word(i))
				_refresh()
				_save()
				_pulse("change",id,"toy/1")
				_say([Lines.word_line(old),Lines.word_line(trip.target)])
				hub.fx("block")
			else:load_block(i)
		"car":_touch_car(i)
		"replace":
			if focused_car>=0:arrange(focused_car)
		"remove":
			if focused_car>=0:arrange(-1,focused_car)
		"toy":_choose_toy(i)
		"engine":_drive()
		"light":
			if trip.page=="yard":
				trip.livery()
				_refresh()
				_save()
				hub.spark(Layout.SIGNAL,SUN)
				hub.fx("mix")
			else:
				hub.fx("toy")
				if trip.page=="story":_say([SAY.train,Lines.story(trip.station,trip.completed)],true)
				else:_say(_words(trip.seats),true)
				_pulse("light","light")
		"left","right","center":_control(id)

func touch(kind:String,p:Vector2) -> void:
	if disposed:return
	hand.feed(self,kind,p)
	if view!=null:view.sync(self)

func _show_tick(dt:float) -> void:
	if show_paused or show_done:return
	show_time+=dt
	show_motion+=dt
	if show_time<2.9 or (hub.speaking() and show_time<6.7):return
	if trip.browse(1,false):
		_refresh()
		_read_show()
	else:
		show_done=true
		_demo("engine")
		hub.cheer()
		_say([SAY.again])

func tick(dt:float) -> void:
	if disposed:return
	motion=bool(hub.motion)
	if motion:clock+=dt
	age+=dt
	help_age+=dt
	hand.tick(self,dt)
	if hand.held:idle=0
	elif pending!="":
		var minimum:=1.42 if pending=="perform" else 2.44
		if not motion:minimum=0.58
		if age>=minimum and (not hub.speaking() or age>=4.9):_settle()
	elif trip.page=="show":_show_tick(dt)
	elif hub.speaking():idle=0
	else:
		idle+=dt
		if transient and idle>1.42:
			transient=false
			captions={}
			last=Lines.action(trip.target) if trip.is_action() else Lines.word_line(trip.target)
		if idle>=6.5 and not assisted and trip.page in ["story","yard"]:demonstrate()
	if view!=null:view.tick(self,dt)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_RESUMED and not disposed and view!=null:
		view.wake(self)

func _draw() -> void:
	if view!=null and not disposed:view.paint(self)
