extends Node2D
## 自由画室里的纸偶导演台。只接收主控分派的单指事件，绝不读取麦克风或外部图片。
const Words = preload("res://paint/puppet/words.gd")
const Story = preload("res://paint/puppet/story.gd")
const Notebook = preload("res://paint/puppet/notebook.gd")
const Stage = preload("res://paint/puppet/stage.gd")
const Desk = preload("res://paint/puppet/desk.gd")
const Picker = preload("res://paint/puppet/picker.gd")
const Motion = preload("res://paint/puppet/motion.gd")
const Reel = preload("res://paint/puppet/reel.gd")

var studio
var hub
var book
var story
var viewing
var stage := Stage.new()
var desk := Desk.new()
var menu := Picker.new()
var reel := Reel.new()
var pressed := ""
var down := Vector2.ZERO
var grab := Vector2.ZERO
var touched := -1
var prior_player := 0
var caught_preview := false
var dragged := false
var travel := PackedVector2Array()
var waiting := 0.0
var fx_left := 0.0
var hint_left := 0.0
var invitation := ""
var notes_sent := false

func install(owner_game, storage = null) -> void:
	studio = owner_game
	hub = studio.hub
	book = Notebook.new(storage)
	story = book.story
	add_child(stage)
	stage.install()
	add_child(desk)
	desk.install()
	add_child(menu)
	menu.bind(studio,book)
	visible = false

func enter() -> void:
	visible = true
	viewing = null
	var greeting := "again"
	if story.blank() and not studio.session.marks.is_empty():
		if story.invite(0,Story.picture(studio.session.record())):
			story.history.clear()
			book.modified()
			greeting = "first_copy"
			_fx("snip")
	_edit()
	if story.blank():
		menu.which = 0
		_open("cast")
	elif book.recovered:
		book.recovered = false
		_say("old")
	else:_say(greeting)

func _paper() -> void:
	_cancel()
	menu.dismiss()
	reel.stop()
	viewing = null
	visible = false
	studio.return_to_paper()
	if not book.preserve():
		hub.note("小剧场还没存好，先别关闭画室")
		_say("return")
	elif not story.blank():_say("draft")
	else:_say("return")

func preserve() -> bool:
	return book.preserve()

func abandon() -> void:
	book.abandon()

func suspend() -> void:
	_cancel()
	if reel.mode==Reel.WATCH:_pause(false)
	elif reel.mode==Reel.TRY:_edit()
	if not book.persist():hub.note("故事还没保存，请腾出空间")

func back() -> void:
	_cancel()
	if menu.visible:
		match menu.mode:
			"album":_open(menu.purpose)
			"details":_shelf()
			"delete":_open("details")
			_:
				if story.blank():_paper()
				else:_edit()
	elif reel.mode!=Reel.EDIT:_stop()
	else:_paper()

func _project():
	return story if viewing==null else viewing

func _fx(key: String) -> void:
	if fx_left>0.0:return
	hub.fx(key)
	fx_left = 0.24

func _say(key: String) -> void:
	if not key.is_empty():hub.say(Words.ASK[key])

func _waiting_for_route() -> bool:
	# 别的分镜已经能开演时，刚加的空白段和新上台的搭档仍需要拖动引导。
	var track: Dictionary = story.track()
	if not track.path.is_empty() or track.move!=0:return false
	var clip: Dictionary = story.current()
	for i in clip.time:
		if clip.events[i]!=0:return false
	return true

func _desk_cues() -> Array:
	var targets: Array = []
	if story==null or desk==null or reel.mode!=Reel.EDIT:return targets
	if story.ready() and desk.controls.has("play"):targets.append("play")
	if story.data.clips.size()==1 and desk.controls.has("add"):targets.append("add")
	elif targets.is_empty() and desk.controls.has("add"):targets.append("add")
	return targets

func _guide() -> void:
	if story.blank():hub.prompt("请一只纸偶上台")
	elif _waiting_for_route():hub.prompt("拖着纸偶，画一条路")
	elif story.data.clips.size()==1:hub.prompt("加一段，或点开演")
	else:hub.prompt("选小画格，改这一段",story.index+1,story.data.clips.size())

func hint() -> void:
	if menu.visible:
		if menu.mode=="effects" and story.current().events.max()>0:_say("undo_fx")
		elif menu.mode=="scene":_say("scenery")
		elif menu.mode=="rests" and story.current().tracks[0].show and story.current().tracks[1].show:_say("pair_rests")
		else:_menu_voice()
		return
	match reel.mode:
		Reel.WATCH:_say("play")
		Reel.PAUSED:_say("pause")
		Reel.END:_say("end")
		_:
			if _overlap():_say("lost")
			elif _waiting_for_route():
				# 点提示时直接给出已有的拖动示意，关闭声音或动态效果后也可用。
				if reel.mode==Reel.EDIT:
					waiting = 2.85
					stage.hint(true,0.46)
				var other: Dictionary = story.current().tracks[1-story.player]
				_say("bring" if other.show and not other.path.is_empty() else "first")
			elif story.data.clips.size()==1:
				var targets := _desk_cues()
				if not targets.is_empty():
					waiting = 8.05
					desk.highlight(targets,0.5)
				_say("add")
			elif story.data.clips.size()==Story.LIMIT:
				var targets := _desk_cues()
				if not targets.is_empty():
					waiting = 8.05
					desk.highlight(targets,0.5)
				_say("full")
			elif story.index>0 and story.current().place==story.data.clips[story.index-1].place:_say("first_scene")
			else:
				var targets := _desk_cues()
				if not targets.is_empty():
					waiting = 8.05
					desk.highlight(targets,0.5)
				_say("director")

func _overlap() -> bool:
	if stage.pose_list[0].is_empty() or stage.pose_list[1].is_empty():return false
	return stage.pose_list[0].center.distance_to(stage.pose_list[1].center)<85.0

func _edit(force: bool = false) -> void:
	menu.dismiss()
	reel.stop()
	viewing = null
	pressed = ""
	waiting = 0.0
	desk.pressure("")
	desk.highlight([])
	desk.sync(story,reel,false,force)
	stage.setup(story,story.index,story.player)
	stage.update_pose(1.0,true)
	stage.hint(false)
	_guide()

func _watch(one: bool = false, quick: bool = false) -> void:
	menu.dismiss()
	var model = _project()
	if not one and not model.ready() and viewing==null:
		_edit()
		_say("empty")
		return
	reel.start(model,one,quick)
	stage.hint(false)
	desk.highlight([])
	stage.setup(model,reel.clip,model.player)
	stage.update_pose(0.0,false,PackedVector2Array(),reel.time)
	desk.sync(model,reel,viewing!=null,true)
	if one:
		hub.prompt("排练第 "+str(story.index+1)+" 段")
	else:
		hub.prompt("纸偶小剧场，开演啦！")
		_say("play")
		_fx("toy")

func _stop() -> void:
	if viewing==null:_edit()
	else:
		var name_: String = menu.entry_name
		_edit(true)
		_details(name_)

func _pause(speak: bool = true) -> void:
	reel.pause()
	desk.sync(_project(),reel,viewing!=null)
	if reel.mode==Reel.PAUSED:
		# 切后台时只更新恢复操作提示，不让暂停语音挤入主控队列。
		if speak:_say("pause")
		hub.prompt("点三角形，接着看")
	elif reel.mode==Reel.WATCH:hub.prompt("纸偶小剧场")

func _preview() -> void:
	_watch(true,true)

func tick(dt: float) -> void:
	if not visible:return
	fx_left = maxf(0.0,fx_left-dt)
	# 按住角色只是临时选中，取消时会还原。待松手再把最终选角写进草稿。
	if pressed!="stage" and not book.step(dt):
		if not notes_sent:hub.note("故事还没存好，请留出储存空间")
		notes_sent = true
	elif not book.dirty:notes_sent = false
	if menu.visible:
		menu.tick(dt,hub.motion)
		return
	if reel.playing():
		var result := reel.step(dt)
		if result=="edit":
			_edit()
			if not invitation.is_empty() and not hub.speaking():_say(invitation)
			invitation = ""
			return
		var model = _project()
		if result=="scene":
			stage.setup(model,reel.clip,model.player)
			if not hub.speaking():_fx("page")
		if reel.cue and not hub.speaking():_fx("pop")
		if result=="end":
			hub.cheer()
			hub.prompt("给你的故事起个名字吧")
			_say("end")
		stage.update_pose(reel.ratio(),false,PackedVector2Array(),reel.time)
		desk.sync(model,reel,viewing!=null)
		return
	if reel.mode!=Reel.EDIT or not pressed.is_empty():return
	waiting += dt
	hint_left -= dt
	if hint_left<=0:
		hint_left = 1.0/24.0
		if _waiting_for_route():
			desk.highlight([])
			if waiting>=2.8:
				var cycle := fposmod(waiting-2.8,12.7)
				var show := cycle<4.2
				stage.hint(show,fposmod(cycle*0.68,1.0) if show and hub.motion else 0.46)
			else:
				stage.hint(false)
		else:
			stage.hint(false)
			if waiting>=8.0:
				var cycle := fposmod(waiting-8.0,12.7)
				if cycle<4.2:
					desk.highlight(_desk_cues(),0.5+0.5*sin(cycle*5.0) if hub.motion else 0.5)
				else:
					desk.highlight([])
			else:
				desk.highlight([])

func _cancel() -> void:
	if menu.visible:menu.touch("cancel",Vector2.ZERO)
	if pressed=="stage" and reel.mode==Reel.EDIT:
		if story.player!=prior_player and story.focus(prior_player):
			stage.setup(story,story.index,story.player)
			desk.sync(story,reel)
		stage.update_pose(1.0,true)
	pressed = ""
	travel.clear()
	touched = -1
	dragged = false
	desk.pressure("")
	desk.highlight([])

func touch(kind: String, p: Vector2) -> void:
	if not visible or book.abandoned:return
	if kind=="cancel":
		_cancel()
		return
	waiting = 0.0
	if menu.visible:
		var key := menu.touch(kind,p)
		if not key.is_empty():_option(key)
		return
	if kind=="down":
		invitation = ""
		stage.hint(false)
		desk.highlight([])
		var prior: int = stage.who(p)
		# 短排练会在回到编辑态时把纸偶放回终点。先记住按下时手与纸偶的真实偏移。
		grab = stage.pose_list[prior].center-p if prior>=0 else Vector2.ZERO
		caught_preview = reel.mode==Reel.TRY
		if caught_preview:_edit()
		pressed = desk.hit(p)
		down = p
		desk.pressure(pressed)
		if pressed=="stage" and reel.mode==Reel.EDIT:_grab(p,prior)
		return
	if pressed.is_empty():return
	if pressed=="stage" and reel.mode==Reel.EDIT:
		_drag(p,kind=="up")
		return
	if p.distance_to(down)>=51.0:
		_cancel()
		return
	if kind=="up":
		var code := pressed
		pressed = ""
		desk.pressure("")
		if desk.hit(p)==code:_act(code)

func _grab(p: Vector2, before: int) -> void:
	dragged = false
	touched = before
	prior_player = story.player
	travel.clear()
	if touched>=0 and story.focus(touched):
		stage.setup(story,story.index,story.player)
		if caught_preview:
			stage.update_pose(1.0,true,PackedVector2Array([story.from_point(story.index,story.player),Motion.ground(p+grab)]))
		else:stage.update_pose(1.0,true)
		desk.sync(story,reel)
	else:
		Motion.append(travel,Motion.ground(p))

func _drag(p: Vector2, last: bool) -> void:
	# 新角色仍可短拖起步，已有路线的角色要明确拖远才会重画路线。
	var threshold := 20.0 if not story.track().path.is_empty() else 10.0
	if not dragged and down.distance_to(p)>threshold:
		dragged = true
		_fx("paper")
	# 排练时轻点空处只停下，避免刚画好的路被一次误触覆盖。编辑态仍可点选落脚点。
	if caught_preview and touched<0 and not dragged:
		if last:
			travel.clear()
			_edit()
		return
	if dragged or touched<0:
		Motion.append(travel,Motion.ground(p+grab),last)
		var route := PackedVector2Array([story.from_point(story.index,story.player)])
		route.append_array(travel)
		stage.update_pose(1.0,true,route)
	if not last:return
	pressed = ""
	desk.pressure("")
	if prior_player!=story.player:book.modified()
	if not dragged and touched>=0:
		if caught_preview:stage.update_pose(1.0,true)
		_guide()
		var friend: Dictionary = story.current().tracks[1-touched]
		if _overlap():_say("lost")
		elif friend.show and not friend.path.is_empty() and story.track().path.is_empty():_say("bring")
		else:_say("actor")
		return
	var first: bool = not story.ready()
	if story.place_route(Motion.smooth(travel)):
		book.modified()
		if first:invitation = "next_move"
		elif story.data.clips.size()==1 and story.track().path.size()>=2:invitation = "add"
		_preview()
	else:_edit()
	travel.clear()

func _act(code: String) -> void:
	var tag := code.get_slice("/",0)
	var i := int(code.get_slice("/",1)) if "/" in code else 0
	match tag:
		"stage","pause":_pause()
		"finish":_stop()
		"again":_watch()
		"edit_saved":_request_switch(menu.entry_name)
		"play":_watch()
		"paper":_paper()
		"shelf":_shelf()
		"store":_save()
		"scene","action","tempo","effects","clip":_open(tag)
		"cast":
			if story.player!=i and story.focus(i):
				book.modified()
				_edit()
				_say("actor")
			else:
				menu.which = i
				_open("cast")
		"undo","redo":
			if story.undo(tag=="redo"):
				_fx("paper")
				book.modified()
				_edit()
				if story.blank():
					menu.which = 0
					_open("cast")
		"beat":
			var replay: bool = story.index==i
			story.pick(i)
			if not replay:book.modified()
			_edit()
			if replay:_watch(true)
			else:_fx("page")
		"add":
			if story.insert(false,true):
				book.modified()
				_fx("page")
				_edit()
				_say("next")

func _open(key: String, speak: bool = true) -> void:
	pressed = ""
	desk.pressure("")
	desk.highlight([])
	menu.open(key)
	hub.prompt(Picker.TITLES[key])
	if speak:_menu_voice()

func _menu_voice() -> void:
	match menu.mode:
		"cast":_say("open" if story.blank() else ("partner" if menu.which==1 else "cast"))
		"scene":_say("place")
		"album":_say("album" if not menu.entries.is_empty() else "no_ink")
		"action","tempo","clip","retry","rests":_say(menu.mode)
		"effects":_say("fx")
		"shelf":_say("shelf_empty" if menu.entries.is_empty() else "shelf")
		"details":_say("bad" if menu.selected.is_empty() else "edit")
		"delete":_say("remove")
		"quota":_say("space")
		"first_save":_say("save_first")

func _option(code: String) -> void:
	var tag := code.get_slice("/",0)
	var i := int(code.get_slice("/",1)) if "/" in code else 0
	match tag:
		"close","cancel":
			if menu.mode=="delete":_open("details")
			elif story.blank():_paper()
			else:_edit()
		"up":back()
		"prev","next","page":
			menu.page = i if tag=="page" else menu.page+(1 if tag=="next" else -1)
			_fx("page")
			_open(menu.mode,false)
		"album":
			menu.page = 0
			_open("album")
		"item":
			if i<0 or i>=menu.entries.size():return
			if menu.mode=="shelf":_details(menu.entries[i])
			else:
				var original: Dictionary = studio.album.work(menu.entries[i])
				if original.is_empty():
					hub.note("这张画暂时读不到")
					return
				_take(Story.picture(original))
		"live":
			if studio.session.marks.is_empty():
				_paper()
				_say("no_ink")
			else:_take(Story.picture(studio.session.record()))
		"friend","set":_take({"id":i})
		"visibility":
			if story.show_actor(menu.which,not story.current().tracks[menu.which].show):
				book.modified()
				_edit()
				_fx("paper")
		"move":
			if story.gesture(i):book.modified()
			_fx("wing" if i==5 else "paper")
			hub.say(Words.ACTION_LINES[i])
			if i==0 and story.track().path.is_empty():
				_edit()
				_say("first")
			else:_preview()
		"time":
			if story.timing(i):book.modified()
			hub.say(Words.TEMPO_LINES[Words.TEMPOS.find(i)])
			_watch(true)
		"rests":_open("rests")
		"hold":
			var beat := int(code.get_slice("/",2))
			if story.rest(i,beat):
				book.modified()
				_fx("soft")
				menu.queue_redraw()
			else:_say("move_once")
		"reset":
			if story.clear_rests():
				book.modified()
				_say("reset_rests")
				menu.queue_redraw()
		"effect":
			menu.effect = i
			_open("effects",false)
			hub.say(Words.FX_LINES[i-1])
		"cue":
			if story.cue(i,menu.effect):
				book.modified()
				_fx("pop")
				menu.queue_redraw()
				hub.spark(menu.areas[code].get_center())
		"perform":_watch(true)
		"done":_edit()
		"part":_part(i)
		"new":_request_switch("")
		"watch_saved":
			if menu.selected.is_empty():return
			viewing = Story.new()
			viewing.reset(menu.selected.show)
			_watch()
		"edit_saved":_request_switch(menu.entry_name)
		"erase_play":_open("delete")
		"short":_say("remove")
		"confirm":_confirm()

func _take(asset: Dictionary) -> void:
	if asset.is_empty():return
	if menu.purpose=="scene":
		if story.scenery(asset):book.modified()
		_edit()
		_fx("page")
		if asset.has("ink"):_say("custom")
		else:hub.say(Words.SET_LINES[asset.id])
		return
	var first: bool = story.blank()
	var joined: bool = story.data.cast[menu.which].is_empty() and menu.which==1
	if story.invite(menu.which,asset):
		if first:story.history.clear()
		book.modified()
	elif story.data.cast[menu.which]!=asset:
		hub.note("这张画暂时不能用，换一张试试")
		return
	story.focus(menu.which)
	_edit()
	_fx("snip" if asset.has("ink") else "paper")
	if asset.has("ink"):_say("pair" if joined else "first_copy")
	elif first or joined:hub.sequence([Words.FRIEND_LINES[asset.id],Words.ASK["pair" if joined else "first"]])
	else:hub.say(Words.FRIEND_LINES[asset.id])

func _part(i: int) -> void:
	var changed := false
	var line := ""
	match i:
		0:
			_watch(true)
			return
		1:
			changed = story.place_route(PackedVector2Array())
			line = "clear"
		2:
			changed = story.insert(true)
			line = "copy"
		3,4:
			changed = story.shift(-1 if i==3 else 1)
			line = "moved"
		5:changed = story.remove()
	if changed:
		book.modified()
		_fx("snip" if i==5 else "page")
		_edit()
		_say(line)

func _shelf() -> void:
	menu.page = menu.shelf_page
	_fx("page")
	_open("shelf")

func _details(name_: String) -> void:
	menu.entry_name = name_
	menu.selected = book.shelf.read_work(name_)
	_open("details")

func _save_failed(reason: String) -> void:
	menu.retry = reason
	_open("quota" if reason!="open" and book.shelf.last_issue=="full" else "retry")

func _save() -> void:
	if story.blank():return
	if not book.collect():
		_save_failed("store")
		return
	if reel.mode==Reel.END:_edit()
	elif menu.visible:_edit()
	hub.cheer()
	hub.spark(Desk.BASE.store.get_center())
	_fx("snap")
	_say("kept")
	hub.note("已收藏到故事架")

func _request_switch(name_: String) -> void:
	menu.pending_switch = name_
	if viewing!=null:_edit(true)
	if book.may_switch():_switch()
	else:_open("first_save")

func _switch() -> void:
	var target := menu.pending_switch
	if not book.replace(target):
		if not target.is_empty() and book.shelf.read_work(target).is_empty():
			_shelf()
			_say("bad")
		else:_save_failed("open")
		return
	_edit(true)
	if target.is_empty():
		menu.which = 0
		_open("cast")
	else:_say("edit")

func _confirm() -> void:
	match menu.mode:
		"first_save":
			if book.collect():_switch()
			else:_save_failed("switch")
		"quota":_shelf()
		"retry":
			match menu.retry:
				"store":_save()
				"switch":
					if book.collect():_switch()
					else:_save_failed("switch")
				"open":_switch()
		"delete":
			if book.discard(menu.entry_name):
				_fx("tidy")
				_shelf()
			else:hub.note("这份故事还在，请稍后再试")
