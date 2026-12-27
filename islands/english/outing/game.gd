extends "res://common/surface.gd"
## 英语寻宝队。朋友开口、侦探动手。没有答题分数，点了别的东西就听听它的名字。
const Tales:=preload("res://english/outing/lines.gd")
const Trail:=preload("res://english/outing/trail.gd")
const Journal:=preload("res://english/outing/journal.gd")
const Orbit:=preload("res://english/outing/orbit.gd")
const Gesture:=preload("res://english/outing/gesture.gd")
const View:=preload("res://english/outing/view.gd")
const Recap:=preload("res://english/outing/recap.gd")
const GOLD:=Color("ffc440")
const SEA:=Color("26b5a1")
const ROSE:=Color("f37068")
const BERRY:=Color("9863bf")
const SKY:=Color("2698ba")
const BUTTONS:={
	"street":["voice","chinese","album","prev","next","bag","hint"],
	"album":["close","local","prev","next","resume"],
	"won":["map","again","shelf","story","prize","voice"],
	"recap":["voice","close","local","prev","next"]
}
var hub
var view
var mode:="outing"
var page:="street"
var origin_page:="street"
var motion:=true
var trail:=Trail.new()
var journal:=Journal.new()
var orbit:=Orbit.new()
var gesture:=Gesture.new()
var recap:=Recap.new()
var selected:=-1
var event:={}
var age:=2.0
var idle:=0.0
var clock:=0.0
var assistance:=0
var remind:=false
var transient:=false
var captions:={}
var last:={}
var disposed:=false
var spin:=0.0
var cabinet:=0
var tray:=0
var silent_time:=0.0
var save_reported:=false
var exhibited:=0
var misses:=0
var skip_tap:=false

func _muted() -> bool:
	if hub==null:return false
	if hub.has_method("voice_enabled"):return not hub.voice_enabled()
	var u=hub.get("user")
	if u is Dictionary:
		var pref=u.get("pref")
		if pref is Dictionary:return not bool(pref.get("voice",true))
	return false

func setup(host,data:Dictionary) -> void:
	hub=host
	motion=bool(hub.motion)
	var world:=clampi(int(data.get("world_index",0)),0,Tales.TRIPS.size()-1)
	var folder:String=hub.user.folder
	journal.open(folder.path_join("outing") if not folder.is_empty() else "")
	# 逻辑检查不把节点挂进场景。游戏本身在节点加入主场景后调用 setup。
	if is_inside_tree():view=View.new()
	_start(world,journal.start(world),false)

func _start(index:int,path:int,replay:bool) -> void:
	gesture.cancel(self)
	var record:=journal.route_record(index)
	var rank:int=record.ranks[path]
	var at:int=record.sides[path]
	if rank>=5:
		rank=0
		at=0
	page="street"
	trail.begin(index,path,rank,journal.arrangement(index,path))
	_sync_badges()
	orbit.set_side(at)
	selected=-1
	assistance=0
	remind=false
	misses=0
	skip_tap=false
	age=2
	spin=0
	event={}
	_header()
	var list:=[]
	if not journal.seen_intro:
		journal.seen_intro=true
		journal.dirty=true
		list.append(Tales.GUIDE.start)
	elif replay and rank==0 and journal.count()>0:list.append(Tales.GUIDE.again)
	elif rank==0:list.append(trail.intro())
	list.append(trail.phrase())
	_play(list)
	_save()
	_build()

func _header() -> void:
	match page:
		"street":hub.prompt(trail.title,mini(trail.rank+1,5),5)
		"album":hub.prompt("寻宝队 · 藏品柜")
		"recap":hub.prompt("故事回听 · "+trail.title,recap.index+1,Recap.LENGTH)
		"won":hub.prompt("发现了新宝物" if journal.count()==1 else "寻宝成功")

func _build() -> void:
	if view!=null:view.build(self)

func _save() -> void:
	if not try_preserve() and not save_reported:
		save_reported=true
		hub.note("存档暂时没有写入，离开时会重试")

func _sync_badges() -> void:
	# 主控与线索册分别落盘。进入时幂等补记，第一次保存失败时不能提前发章。
	if journal.abandoned:return
	var stars:=journal.saved_stars(trail.island)
	if stars==0 or stars==exhibited:return
	exhibited=stars
	hub.exhibit()

func _play(list:Array,brief:bool=false) -> void:
	captions.clear()
	var keys:=[]
	for row in list:
		if row is String:
			keys.append(row)
		elif row is Dictionary and row.has("key"):
			last=row
			captions[row.key]=row
			if keys.is_empty() or keys[-1]!=row.key:keys.append(row.key)
	idle=0
	transient=brief
	if keys.size()==1:hub.say(keys[0])
	elif not keys.is_empty():hub.sequence(keys)

func echo_line() -> Dictionary:
	var current:String=hub.current_voice() if hub.has_method("current_voice") else ""
	return captions.get(current,last).duplicate()

func hint() -> void:
	if disposed:return
	if page=="recap":
		recap.autoplay=false
		_play([recap.line()])
		return
	if page=="album":
		_announced_prize()
		return
	if page=="won" or trail.completed():
		_play([echo_line()])
		return
	if _muted():
		_guide(true)
		return
	# 第一次听原文，第二次给中文和方向，第三次旋转到线索前，始终让孩子亲手完成动作。
	if assistance==0:
		assistance=1
		_play([trail.phrase()])
	else:_guide(assistance>=2)

func _guide(reveal:bool) -> void:
	if page!="street" or trail.completed():return
	assistance=3 if reveal else 2
	remind=true
	var instruction:=trail.guidance()
	if not orbit.front(trail.focus()):
		if reveal:
			orbit.glide(trail.face(),not motion)
			journal.update(trail.island,trail.path,trail.rank,orbit.side)
			silent_time=0
			selected=-1
		else:instruction="turn"
	if _muted():
		captions.clear()
		last=trail.phrase()
		idle=0
		transient=false
		return
	_play([Tales.GUIDE[instruction],trail.phrase()])

func listen(n:int) -> void:
	var token:=trail.word_at(n)
	if token.is_empty():return
	hub.fx("tap")
	event={"action":"listen","origin":n,"object":token,"dest":-1,"partial":false}
	age=0
	_play([Tales.word(token)],true)

func unpack_voice() -> void:
	if trail.pocket.is_empty() and not trail.paint.is_empty():
		# 先把两罐颜料的名字放在一起听，再由居民说出混合结果。
		var colors:=[]
		for token in trail.pigments:colors.append(Tales.word(token))
		if trail.pigments.size()==2:colors.append(trail.phrase())
		_play(colors,true)
		return
	if trail.pocket.is_empty():
		hint()
		return
	var list:=[]
	for item in trail.pocket:list.append(Tales.word(item))
	_play(list,true)

func highlight_source(n:int) -> void:
	selected=n
	misses=0
	assistance=maxi(assistance,2)
	listen(n)

func pick(n:int) -> void:
	if trail.completed() or not orbit.front(n):return
	if selected>=0 and selected==trail.focus() and trail.partner()>=0:
		if n==trail.partner():
			act(selected,trail.partner())
			return
		if n==selected:
			_play([trail.phrase()])
			return
	if n!=trail.focus():
		selected=-1
		misses+=1
		if misses>=2 and (assistance<3 or not orbit.front(trail.focus())):
			_guide(true)
			return
		if misses==1 and not orbit.front(trail.focus()):
			assistance=maxi(assistance,2)
		if trail.word_at(n)!="":listen(n)
		else:_play([trail.phrase()])
		return
	if trail.partner()>=0:
		highlight_source(n)
		return
	act(n)

func act(n:int,to:int=-1) -> void:
	if page!="street" or trail.completed() or orbit.turning or not orbit.front(n):return
	var next:=trail.visit(n,to)
	if next.is_empty():return
	event=next
	age=0
	idle=0
	selected=-1
	hub.fx(Trail.sound(event))
	hub.spark(orbit.point(to if to>=0 else n),GOLD)
	if event.partial:
		_play([Tales.word(Tales.NUMBERS[event.count-1])],true)
		return
	assistance=0
	remind=false
	misses=0
	skip_tap=false
	_header()
	_save()
	var lines:=[]
	if event.count>1:lines.append(Tales.word(Tales.NUMBERS[event.count-1]))
	if event.action=="letter":lines.append(Tales.word(event.argument))
	lines.append(trail.phrase())
	_play(lines)
	if trail.completed():
		hub.cheer()
	_build()

func button_at(p:Vector2) -> String:
	for id in BUTTONS[page]:
		if id=="resume" and cabinet!=trail.island:continue
		if Orbit.CONTROLS[id].grow(4).has_point(p):return id
	if page=="street":
		var mark:=orbit.at_marker(p)
		if mark>=0:return "side_"+str(mark)
	if page=="album":
		for n in 3:
			if p.distance_to(Orbit.PODS[n])<135:return "pod_"+str(n)
	if page=="recap":
		var jump:=Recap.button(p)
		if jump>=0:return "page_"+str(jump)
		if recap.piece_at(p)>=0:return "prize"
	return ""

func navigate(side:int) -> void:
	if trail.completed() or page!="street":return
	orbit.glide(side,not motion)
	_turned()

func rotate_release(dx:float) -> void:
	if page!="street":return
	if trail.completed():
		orbit.set_side(orbit.side)
		return
	var prev:=orbit.side
	orbit.release(dx,not motion)
	if prev!=orbit.side:_turned()

func _turned() -> void:
	idle=0
	selected=-1
	journal.update(trail.island,trail.path,trail.rank,orbit.side)
	silent_time=0
	hub.fx("soft")
	if transient:_play([trail.phrase()])

func press(control:String) -> void:
	if disposed:return
	if page=="recap":
		_recap_control(control)
		return
	if control=="voice":
		_play([echo_line()],transient)
		return
	if control=="hint":
		hint()
		return
	if control=="bag":
		unpack_voice()
		return
	if control.begins_with("side_"):
		navigate(int(control.get_slice("_",1)))
		return
	if control in ["prev","next"]:
		var offset:=1 if control=="next" else -1
		if page=="album":_turn_cabinet(cabinet+offset)
		else:navigate(orbit.side+offset)
		return
	if control.begins_with("pod_"):
		tray=int(control.get_slice("_",1))
		_announced_prize()
		return
	match control:
		"story":
			recap.open(trail)
			page="recap"
			_read_card(0,true)
		"album","shelf":
			_save()
			origin_page=page
			page="album"
			_turn_cabinet(trail.island,true)
		"local":_turn_cabinet(trail.island)
		"resume":
			if cabinet!=trail.island:return
			if tray==trail.path and not trail.completed():_close_album()
			else:_start(trail.island,tray,tray!=trail.path)
		"close":_close_album()
		"prize":_announced_prize()
		"chinese":
			journal.bilingual=not journal.bilingual
			journal.dirty=true
			hub.fx("book")
			_save()
		"map":
			if try_preserve():hub.exit_game()
			else:hub.note("暂时存不下，请清出一点空间")
		"again":_start(trail.island,journal.following(trail.island,trail.path),true)

func _read_card(index:int,automatic:bool) -> void:
	recap.choose(index,automatic)
	spin=0
	age=0
	event={}
	_header()
	_play([recap.line()])
	_build()

func _recap_control(control:String) -> void:
	if control.begins_with("page_"):
		hub.fx("page")
		_read_card(int(control.get_slice("_",1)),false)
		return
	match control:
		"local":
			if recap.autoplay:
				recap.autoplay=false
				hub.fx("soft")
			else:_read_card(0 if recap.index==Recap.LENGTH-1 else recap.index,true)
		"prev","next":
			hub.fx("page")
			_read_card(recap.index+(-1 if control=="prev" else 1),false)
		"voice":hint()
		"prize":
			var n:=recap.piece_at(gesture.finger)
			if n<0:return
			recap.autoplay=false
			hub.fx("tap")
			hub.spark(recap.at(n),GOLD)
			_play([Tales.word(recap.items()[n])])
		"close":_close_recap()

func _close_recap() -> void:
	recap.autoplay=false
	page="won"
	spin=0
	age=2
	_header()
	_play([Tales.word(trail.trophy)])
	_build()

func _reward() -> void:
	skip_tap=false
	gesture.cancel(self)
	page="won"
	age=0
	spin=0
	cabinet=trail.island
	tray=trail.path
	event={}
	_header()
	hub.spark(Vector2(640,373),GOLD)
	hub.fx("peel")
	_play([Tales.GUIDE.finish,Tales.word(trail.trophy)])
	_build()

func _turn_cabinet(next:int,welcome:bool=false) -> void:
	cabinet=posmod(next,Tales.TRIPS.size())
	tray=trail.path if cabinet==trail.island else 0
	if cabinet!=trail.island:
		for path in 3:
			if journal.has(cabinet,path):
				tray=path
				break
	age=0
	selected=-1
	spin=0
	event={}
	_header()
	hub.fx("page")
	var list:=[]
	if welcome:list.append(Tales.GUIDE.album)
	if journal.has(cabinet,tray):list.append(Tales.word(Tales.prize(cabinet,tray)))
	else:list.append(Tales.line(Tales.TRIPS[cabinet][3]))
	_play(list)
	_build()

func _announced_prize() -> void:
	spin=0
	age=0
	hub.fx("tap")
	if journal.has(cabinet,tray):
		hub.spark(Orbit.PODS[tray] if page=="album" else Vector2(640,363),GOLD)
		_play([Tales.word(Tales.prize(cabinet,tray))])
	elif cabinet==trail.island:
		_play([Tales.line(Tales.route(cabinet,tray)[1])])
	else:
		_play([Tales.line(Tales.TRIPS[cabinet][3])])
		hub.note("去这座岛找到新的宝物吧")

func _close_album() -> void:
	page=origin_page
	spin=0
	event={}
	age=2
	selected=-1
	cabinet=trail.island
	tray=trail.path
	_header()
	if page=="won":_play([Tales.word(trail.trophy)])
	else:_play([trail.phrase()])
	_build()

func tick(dt:float) -> void:
	if disposed:return
	motion=bool(hub.motion)
	if motion:clock+=dt
	age+=dt
	gesture.tick(self,dt)
	orbit.step(dt,not motion)
	if journal.dirty and not save_reported:
		silent_time+=dt
		if silent_time>1.3:
			_save()
			silent_time=0
	if page=="recap" and recap.advance(dt,hub.speaking(),gesture.held):
		_read_card(recap.index+1,true)
	if page=="street":
		if gesture.held or orbit.turning:idle=0
		elif trail.completed():
			if age>1.55 and (not hub.speaking() or age>7.5):_reward()
		elif hub.speaking():idle=0
		else:
			idle+=dt
			if transient and idle>1.55:
				transient=false
				last=trail.phrase()
				captions.clear()
			if _muted():
				if idle>=6.0 and assistance<3:_guide(true)
			elif idle>=7.3 and not remind:_guide(false)
			elif idle>=12 and assistance==2:_guide(true)
	if view!=null:view.tick(self,dt)

func touch(kind:String,p:Vector2) -> void:
	if disposed:return
	if page=="street" and trail.completed():
		gesture.cancel(self)
		if kind=="down" and age>=1.8 and p.is_finite() and p.y>=96.0:skip_tap=true
		elif kind=="up" and skip_tap and age>=1.8 and p.is_finite() and p.y>=96.0:_reward()
		elif kind!="move":skip_tap=false
		return
	gesture.feed(self,kind,p)

func suspend() -> void:
	skip_tap=false
	gesture.cancel(self)
	orbit.set_side(orbit.side)
	_save()

func try_preserve() -> bool:
	if journal.abandoned:return true
	journal.update(trail.island,trail.path,trail.rank,orbit.side)
	if not journal.preserve():return false
	save_reported=false
	_sync_badges()
	return true

func abandon_changes() -> void:
	journal.abandon()

func leave() -> void:
	if disposed:return
	gesture.cancel(self)
	try_preserve()
	if view!=null:
		view.dispose()
		view=null
	disposed=true

func back() -> bool:
	gesture.cancel(self)
	if page=="recap":
		_close_recap()
		return true
	if page=="album":
		_close_album()
		return true
	return false

func _draw() -> void:
	if view!=null and not disposed:view.paint(self)
