extends "res://common/surface.gd"
## 搭桥伙伴。两岸独立选件并落锁，中间小铃负责最后一次试车。
## 所有进度都由本页维护，回看只操作副本，不改课程、徽章和自己的桥。
const Lines=preload("res://math/duet/lines.gd")
const Plans=preload("res://math/duet/plans.gd")
const Bridge=preload("res://math/duet/bridge.gd")
const Archive=preload("res://math/duet/archive.gd")
const Layout=preload("res://math/duet/layout.gd")
const Hands=preload("res://math/duet/hands.gd")
const Stage=preload("res://math/duet/stage.gd")
const Mech=preload("res://math/duet/mechanism.gd")
const Paint=preload("res://math/duet/paint.gd")
var hub
var world:=0
var page:=Layout.BOARD
var store:=Archive.new()
var scene:=Stage.new()
var ui:=Layout.new()
var hands:=Hands.new()
var art:=Paint.new()
var book:Dictionary
var run:Bridge
var works:=[]
var category:=-1
var next_pair:=[]
var totals:=[]
var recent_index:=-1
var rewind_step:=0
var rewind_wait:=0.0
var cue:=""
var cue_left:=0.0
var idle:=0.0
var cue_idle:=0.0
var flash:=""
var flash_left:=0.0
var failed_notice:=false
var active:=true
var first_session:=true
var first_completion:=false
var finished:=false
var passed_gate:=false
var crossed_joint:=false
var still_held_tip:=true

func setup(host,lesson:Dictionary) -> void:
	hub=host
	world=clampi(int(lesson.get("world_index",0)),0,Lines.ISLANDS.size()-1)
	var folder:String=lesson.get("storage","")
	store.open(folder.path_join("duet") if not folder.is_empty() else "")
	first_session=store.revision==0
	book=store.chapter(world)
	for i in 3:totals.append(Plans.new(world,i).solutions.size())
	scene.setup(self)
	_open(Plans.FREE if book.creative else book.page,false)
	if store.read_only:hub.note("原记录受保护，本次改动暂时无法保存")
	elif store.recovered:hub.note("已找回上一份可用的搭法")
	if run.rolling>=0:
		if not passed_gate:_speak("roll")
	elif run.crossed:_speak("again")
	elif not run.steps.is_empty():hub.sequence([Lines.CUES.resume,run.card.task[1]])
	elif first_session:
		hub.sequence([Lines.CUES["in"],run.card.task[1]])
		_point(run.help().id)
	else:hub.say(run.card.task[1])

func _speak(key:String) -> void:
	hub.say(Lines.CUES[key])

func _many(lines:Array) -> void:
	if lines.size()==1:hub.say(lines[0])
	elif not lines.is_empty():hub.sequence(lines)

func _guide(text:String) -> void:
	if page!=Layout.BOARD or run.free_build():hub.prompt(text)
	else:hub.prompt(text,run.card.page+1,3)

func _standard() -> void:
	if page==Layout.ALBUM:
		if category>=0:_guide("换一座看看，两边各搭了什么")
		else:_guide("最近过桥的搭法" if not book.recent.is_empty() else "让小车过桥，就能留下一座桥")
	elif page==Layout.VIEW:
		_guide("回看搭法  ·  "+run.card.title)
	elif run.rolling>=0:_guide("小车过桥啦")
	elif run.crossed:_guide("换一块再试，或敲铃再开一趟")
	elif run.ready():_guide("敲响小铃，让小车过桥")
	elif run.installed() and not run.locked():_guide("点两边的转轮，放下桥板")
	else:_guide(run.card.task[0])

func _change_page(target:int) -> void:
	hands.cancel(self)
	next_pair=[]
	page=target
	cue=""
	cue_left=0
	flash=""
	flash_left=0
	idle=0
	cue_idle=0
	first_completion=false
	finished=false
	passed_gate=false
	crossed_joint=false

func _present() -> void:
	ui.build(self)
	if page!=Layout.ALBUM:
		scene.show(run,hub.motion)
		finished=run.crossed
		if run.rolling>=0:
			passed_gate=run.rolling>=.135
			crossed_joint=_past_joint()
	_standard()
	queue_redraw()

func _open(number:int,speak:bool=true) -> void:
	_change_page(Layout.BOARD)
	run=store.open_page(world,number)
	recent_index=-1
	_present()
	if speak:
		if run.rolling>=0:
			if not passed_gate:_speak("roll")
		elif run.crossed:_speak("again")
		else:hub.say(run.card.task[1])

func _album(section:int=-1) -> void:
	_change_page(Layout.ALBUM)
	category=section
	works=book.recent if section<0 else book.found[section]
	_present()
	_speak("blank" if book.recent.is_empty() else "album")

func _view(index:int) -> void:
	_change_page(Layout.VIEW)
	recent_index=index
	var saved:Bridge=works[index]
	run=Bridge.new(world,saved.card.page)
	run.paints=saved.paints.duplicate()
	run.decor=saved.decor.duplicate()
	run.driver=saved.driver
	run.arch=saved.arch
	rewind_step=0
	rewind_wait=.37
	_present()
	_speak("show")

func _replay(dt:float) -> void:
	if run.crossed or run.rolling>=0:return
	rewind_wait-=dt
	if rewind_wait>0:return
	var recipe:Array=works[recent_index].steps
	if rewind_step>=recipe.size():
		_depart()
		return
	var code:int=recipe[rewind_step]
	var side:=code/4
	var piece:=code%4
	var gear:=piece==Bridge.GEAR
	run.replay(code)
	rewind_step+=1
	rewind_wait=.78 if hub.motion else .56
	scene.refresh()
	flash="wheel/"+str(side) if gear else "piece/%d/%d"%[side,piece]
	flash_left=rewind_wait
	hub.fx("snap" if gear else "block")
	queue_redraw()

func _failure() -> void:
	if not failed_notice:
		failed_notice=true
		hub.note("小桥还没存好，可继续玩或稍后重试")
		_speak("saved_error")

func _save() -> bool:
	if store.save():
		failed_notice=false
		return true
	_failure()
	return false

func _depart() -> void:
	if not run.ready() or run.rolling>=0:return
	hands.cancel(self)
	run.rolling=0
	next_pair=[]
	run.crossed=false
	finished=false
	passed_gate=false
	crossed_joint=false
	start_touch()
	if page==Layout.BOARD:store.touch()
	_standard()
	hub.fx("yes")
	_speak("roll")
	scene.strike()
	queue_redraw()

func _past_joint() -> bool:
	var joint:float=scene.masks[0].width-Mech.HALF
	return lerpf(-Mech.START,Mech.START,Mech.travel(run.rolling))>=joint

func _drive(dt:float) -> void:
	var duration:=Mech.DURATION if hub.motion else Mech.QUIET_DURATION
	run.rolling+=dt/duration
	if not passed_gate and run.rolling>=.135:
		passed_gate=true
		hub.fx("roll")
	if not crossed_joint and _past_joint():
		var joint:float=scene.masks[0].width-Mech.HALF
		crossed_joint=true
		hub.fx("snap")
		hub.spark(Vector2(640+joint,354-.8*scene.masks[0].rise),Color("#fff097"))
	if run.rolling<1:return
	run.rolling=-1.0
	run.crossed=true
	finished=true
	ui.move_car(true)
	scene.refresh(true)
	scene.wave()
	_standard()
	hub.fx("win")
	hub.spark(Vector2(1051,286),Color("#f7b536"))
	if page==Layout.BOARD:
		first_completion=not run.free_build() and not book.earned[run.card.page]
		if not run.free_build() and Archive.known(book.found[run.card.page],run.pick)<0:
			hub.spark(ui.at("task/"+str(run.card.page)),Color("#ffd246"))
		store.remember(run)
		hub.cheer()
		if _save():hub.say(Lines.CUES.own if run.free_build() else Lines.ISLANDS[world][6])
	else:_speak("again")
	idle=0
	cue_idle=0
	queue_redraw()

func tick(dt:float) -> void:
	if not active:return
	hands.tick(self,dt)
	if not store.tick(dt):_failure()
	elif not store.failed:failed_notice=false
	if page==Layout.ALBUM:return
	# 按住回看按钮试听时，暂时停在眼前这一步，松手后再继续演示。
	if page!=Layout.VIEW or hands.active.is_empty():
		if page==Layout.VIEW:_replay(dt)
		if run.rolling>=0:_drive(dt)
	if scene.tick(dt,hub.motion):queue_redraw()
	if cue_left>0 or flash_left>0:
		cue_left=maxf(0,cue_left-dt)
		flash_left=maxf(0,flash_left-dt)
		if cue_left<=0:cue=""
		if flash_left<=0:flash=""
		queue_redraw()
	# 停一停周期无声复亮，不替人拼、不重播催促语音；首局 17 秒保留长按试听说明。
	if page==Layout.BOARD and run.rolling<0 and not run.crossed and hands.active.is_empty():
		var before:=idle
		idle+=dt
		if cue_left<=0:
			cue_idle+=dt
			if cue_idle>=7.5:
				cue_idle=0.0
				_point(run.help(next_pair).id)
		else:cue_idle=0.0
		if before<17 and idle>=17 and still_held_tip and first_session:
			still_held_tip=false
			if not hub.speaking():_speak("hold")

func contact(key:int,kind:String,p:Vector2) -> void:
	if not active or (page==Layout.BOARD and run.rolling>=0):return
	hands.contact(self,key,kind,p)

func start_touch() -> void:
	idle=0
	cue_idle=0
	cue=""
	cue_left=0
	flash=""
	flash_left=0
	queue_redraw()

func press_changed() -> void:
	if page!=Layout.ALBUM:scene.press(hands.pressed)
	queue_redraw()

func _point(id:String) -> void:
	cue=id
	cue_left=3.2
	queue_redraw()

func _choose(side:int,index:int) -> void:
	run.choose(side,index)
	ui.move_car(false)
	if not next_pair.is_empty() and next_pair[side]!=run.pick[side]:next_pair=[]
	hub.fx("block" if run.pick[side]>=0 else "soft")
	store.touch()
	finished=false
	first_completion=false
	scene.refresh()
	_standard()
	if run.pick[side]<0:return
	if run.installed():
		var next:="wind"
		if run.latch[1-side]:next="wind_l" if side==0 else "wind_r"
		_speak(next)
		_point("wheel/"+str(side))
	elif not hub.speaking():
		_speak("right" if side==0 else "left")

func _warn() -> void:
	var why:=run.reason()
	var help:=run.help(next_pair)
	_point(help.id)
	_guide(run.card.task[0])
	if why in ["left","right"]:_speak(help.voice)
	elif not why.is_empty():_many([Lines.CUES[why],Lines.CUES[help.voice]])
	else:_speak(help.voice)

func _wheel(side:int) -> void:
	if run.pick[side]<0:
		var suggestion:=run.closest() if next_pair.is_empty() else next_pair
		_point("piece/%d/%d"%[side,suggestion[side]])
		_speak("empty")
		return
	if run.secure(side):
		store.touch()
		scene.refresh()
		hub.spark(Layout.wheel(side),Color.hex((Layout.SIDE[side]<<8)|255))
		hub.fx("snap")
	_standard()
	if run.locked() and not run.ready():
		_warn()
	elif run.ready():
		_point("bell")
		_speak("again" if run.crossed else "bell")
	elif run.installed():
		_point("wheel/"+str(1-side))
		_speak("wind_l" if side==1 else "wind_r")
	else:_speak("right" if side==0 else "left")

func tap(id:String) -> void:
	if not active:return
	var tag:=id.get_slice("/",0)
	var part:=int(id.get_slice("/",1))
	if tag not in ["piece","wheel","bell"]:hub.fx("tap")
	match tag:
		"back":back()
		"album","recent":_album()
		"found":_album(part)
		"work":_view(part)
		"repeat":_view(recent_index)
		"other":_view((recent_index+1)%works.size())
		"free":_open(Plans.FREE)
		"task":
			if part==run.card.page:
				_standard()
				if run.crossed:_speak("next")
				else:hub.say(run.card.task[1])
			else:_open(part)
		"clue":
			_standard()
			hub.say(run.card.task[1])
		"piece":_choose(part,int(id.get_slice("/",2)))
		"wheel":_wheel(part)
		"pilot":
			_speak(Lines.PARTNERS[run.driver])
			scene.wave()
			_point(run.help(next_pair).id)
		"bell":
			if run.ready():_depart()
			else:
				scene.strike()
				hub.fx("soft")
				_warn()
		"paint","decor","driver","arch":
			run.change(part,tag)
			ui.move_car(false)
			finished=false
			store.touch()
			scene.refresh()
			_standard()
			if tag=="driver":
				_speak(Lines.PARTNERS[run.driver])
				scene.wave()
			elif tag=="arch":
				hub.fx("scale")
				if run.arch>0:hub.say(Lines.LEVELS[run.arch-1])
			else:hub.fx("paint" if tag=="paint" else "stamp")
	queue_redraw()

func preview(id:String) -> void:
	var part:=int(id.get_slice("/",1))
	still_held_tip=false
	match id.get_slice("/",0):
		"piece":_many(run.card.preview(part,int(id.get_slice("/",2))))
		"wheel":
			if run.pick[part]<0:_speak("empty")
			elif run.latch[part]:_speak(run.help().voice)
			else:_speak("wind_l" if part==0 else "wind_r")
		"bell":_speak(run.help().voice)
		"clue":hub.sequence([Lines.CUES.name,run.card.title])
		"task":hub.say(Lines.ISLANDS[world][3+part][1])
		"free":_speak("mine")
		"paint":_speak("color_l" if part==0 else "color_r")
		"decor":_speak("pattern_l" if part==0 else "pattern_r")
		"driver":_speak("driver")
		"pilot":_speak(Lines.PARTNERS[run.driver])
		"arch":hub.say(Lines.LEVELS[run.arch-1] if run.arch>0 else Lines.CUES.free)
		"work":
			var saved:Bridge=works[part]
			hub.say(saved.card.task[1])
		"album","recent":_speak("album")
		"found":hub.say(Lines.ISLANDS[world][3+part][1])
		"repeat":_speak("show")
		"other":_speak("other")
		"back":_speak("home")

func hint() -> void:
	if not active:return
	hands.cancel(self)
	start_touch()
	if page==Layout.ALBUM:
		_speak("album" if not book.recent.is_empty() else "blank")
		return
	if page==Layout.VIEW:
		_speak("show")
		return
	if run.rolling>=0:
		_speak("roll")
		return
	if run.crossed:
		_speak("redo")
		# 刚完成时再次求助，优先指出尚未收集的搭法。用户另有主意时立刻放开引导。
		next_pair=[]
		for pair in run.card.solutions:
			if pair==run.pick:continue
			if next_pair.is_empty():next_pair=pair
			if not run.free_build() and Archive.known(book.found[run.card.page],pair)<0:
				next_pair=pair
				break
		_point(run.help(next_pair).id)
		return
	var step:=run.help(next_pair)
	_point(step.id)
	var lines:=[Lines.CUES[step.voice]]
	if step.id.begins_with("piece/"):
		var side:=int(step.id.get_slice("/",1))
		var slot:=int(step.id.get_slice("/",2))
		lines.append_array(run.card.preview(side,slot))
	if run.locked() and not run.ready():lines.push_front(Lines.CUES[run.reason()])
	_many(lines)

func back() -> bool:
	hands.cancel(self)
	if page==Layout.VIEW:
		_album(category)
		return true
	if page==Layout.ALBUM:
		_open(Plans.FREE if book.creative else book.page)
		return true
	if run.free_build():
		if run.rolling>=0:store.touch()
		_open(book.page)
		return true
	return false

func suspend() -> void:
	if not active:return
	hands.cancel(self)
	start_touch()
	try_preserve()

func try_preserve() -> bool:
	if not active or store.discarded:return true
	if page==Layout.BOARD and run.rolling>=0:store.touch()
	return _save()

func abandon_changes() -> void:
	store.discarded=true
	store.dirty=false
	hands.cancel(self)

func leave() -> void:
	if not active:return
	hands.cancel(self)
	if not store.discarded and store.dirty:_save()
	active=false
	scene.release()

func diagnostic() -> String:
	var status:="start"
	if page==Layout.ALBUM:status="album"
	elif page==Layout.VIEW:status="view"
	elif run.rolling>=0:status="drive"
	elif run.crossed:status="done"
	elif run.ready():status="ready"
	elif run.locked():status="repair"
	elif run.installed():status="pair"
	elif not run.steps.is_empty():status="part"
	return "bridge_w%d_p%d_%s"%[world,run.card.page,status]

func _draw() -> void:
	if not active or run==null:return
	if page!=Layout.ALBUM:scene.draw(self)
	art.draw(self)
