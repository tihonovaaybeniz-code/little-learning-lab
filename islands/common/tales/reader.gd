extends "res://common/surface.gd"
## 同一本立体书可以先听完整个故事，也可以自己翻页、留下作品。
## 自动讲读只控制声音和书页，绝不替孩子完成动作或覆盖手动阅读的书签。
const Shelf=preload("res://common/tales/shelf.gd")
const Controls=preload("res://common/tales/controls.gd")
const Stage=preload("res://islets/folio/stage.gd")
const SURFACE:=Rect2(151,152,978,367)
const RESET_TIME:=1.6
const HOLD_RADIUS:=32.0
const MAX_HOLD_STEP:=0.45
# 立体卷角位于插画之外，触摸区延伸到纸页边缘，便于小手操作。
const LEFT_FOLD:=Rect2(49,415,98,102)
const RIGHT_FOLD:=Rect2(1133,415,98,102)

var hub
var book:Dictionary
var world:=0
var page:=0
var motion:=true
var spread
var maker
var stage
var controls
var shelf:=Shelf.new()
var down:=""
var edge_start:=Vector2.ZERO
var elapsed:=0.0
var hold:=0.0
var last_hold_msec:=0
var hold_start:=Vector2.ZERO
var replay_hint:=0.0
var listening:=false
var just_answered:=false
var quiet_left:=-1.0
var announced:=false
var informed:=false
var note_delay:=-1.0
var thanks:=-1.0
var pending_snapshot:=false
var store_in:=-1.0
var warned:=false
var first:=true
var closed:=false
var closing:=false
var narration_only:=false

func setup(h,data:Dictionary) -> void:
	hub=h
	motion=h.motion
	world=data.world_index
	var base:String="res://"+h.subject+"/tales/"
	maker=load(base+"spread.gd")
	book=load(base+"scripts.gd").books()[world]
	shelf.open(data.storage,h.subject,book.id)
	page=shelf.cursor
	stage=Stage.new()
	add_child(stage)
	stage.setup(h.subject,world,page,motion)
	controls=Controls.new()
	controls.accent=accent
	controls.source=self
	add_child(controls)
	if shelf.blocked:h.note("这本书暂时不能保存，原作会保留")
	elif shelf.recovered:h.note("从上次留下的副本打开了故事")
	_show()

func _draw() -> void:
	# 用半透暖色衬出实物书，保留每座小岛自己的远景。
	draw_rect(Rect2(-1600,-1080,4480,2880),Color("#35223D54"))

func script_data() -> Dictionary:return book.pages[page]
func turning() -> bool:return closed or stage==null or stage.busy() or spread==null
func speaking() -> bool:return hub.speaking()
func say(text:String) -> void:hub.say(text)
func sequence(lines:Array) -> void:hub.sequence(lines)
func fx(key:String) -> void:hub.fx(key)
func spark(p:Vector2,tint:Color=Color.WHITE) -> void:hub.spark(p,tint)
func complete() -> bool:return spread!=null and spread.finished()
func show_after() -> bool:return just_answered if narration_only else complete()

func _show() -> void:
	hub.prompt(book.title,page+1,3)
	if stage.busy():return
	spread=maker.new()
	spread.accent=accent
	add_child(spread)
	spread.setup(self,world,page,script_data(),shelf.pages[page].duplicate(true))
	announced=complete()
	controls.queue_redraw()
	_read(first)
	first=false

func _read(welcome:bool=false,short:bool=false) -> void:
	var data:=script_data()
	var audio:Array=[]
	if welcome and shelf.cursor>0 and not shelf.blocked:audio.append("小书签帮你记住了这一页。")
	var lines:Array=data.done if show_after() else data.tell
	if short and not show_after() and lines.size()>1:
		audio.append(lines[-1])
	else:
		audio.append_array(lines)
	sequence(audio)
	quiet_left=-1
	note_delay=8.0 if not listening and not show_after() else -1.0

func _clear_spread() -> void:
	if spread==null:return
	spread.cancel()
	remove_child(spread)
	spread.queue_free()
	spread=null

func _stop_listening() -> void:
	if listening or narration_only:
		hub.sound.clear()
	listening=false
	narration_only=false
	just_answered=false
	quiet_left=-1
	thanks=-1

func _flip(target:int,auto:bool=false) -> void:
	if turning() or target<0 or target>2:return
	spread.cancel()
	if not _collect():return
	if not auto:
		_stop_listening()
		if not shelf.blocked:shelf.bookmark(target)
	_flush()
	_clear_spread()
	hub.sound.clear()
	just_answered=false
	note_delay=-1
	page=target
	down=""
	replay_hint=0.0
	_reset_hold()
	fx("page")
	stage.turn(page)
	controls.queue_redraw()
	_show()

func _listen() -> void:
	if listening:
		_stop_listening()
		_read()
		return
	listening=true
	narration_only=true
	just_answered=false
	thanks=-1
	quiet_left=-1
	if page!=0:_flip(0,true)
	else:
		spread.cancel()
		_read()

func _story_tick(dt:float) -> void:
	if not down.is_empty() or speaking():return
	if thanks>=0:
		thanks-=dt
		if thanks<=0:
			thanks=-1
			say("这本故事听完啦，下次再见！")
		return
	if not listening:
		if note_delay>0:
			note_delay-=dt
			if note_delay<=0 and not show_after():
				if not complete():spread.hint()
				if not informed and hub.user.pref.voice:
					informed=true
					say("轻点下面这句话，就能再听一次。")
		return
	if quiet_left<0:
		if not just_answered and not complete():spread.hint()
		# 关掉声音时保留足够的独立读字时间，避免一秒翻过好几页。
		quiet_left=(1.45 if just_answered else 2.35) if hub.user.pref.voice else (4.5 if just_answered else 6.8)
	quiet_left-=dt
	if quiet_left>0:return
	quiet_left=-1
	if not just_answered:
		just_answered=true
		_read()
	elif page<2:_flip(page+1,true)
	else:
		listening=false
		thanks=.6
		stage.celebrate()

func tick(dt:float) -> void:
	if closed or dt<=0 or not is_finite(dt):return
	motion=hub.motion
	if motion:elapsed+=dt
	stage.tick(dt,motion)
	if spread==null:
		if not stage.busy():_show()
		return
	if down=="replay":_sync_hold(dt)
	if replay_hint>0.0:replay_hint=maxf(0.0,replay_hint-dt)
	if store_in>=0 and down=="":
		store_in-=dt
		if store_in<=0:try_preserve()
	spread.tick(dt)
	if spread!=null:spread.queue_redraw()
	_story_tick(dt)
	controls.queue_redraw()

func changed() -> void:
	if closed or closing or shelf.discarded or spread==null:return
	pending_snapshot=true
	store_in=.38

func solved() -> void:
	if announced or not complete() or listening:return
	announced=true
	changed()
	stage.celebrate()
	hub.cheer()
	spark(Vector2(641,153),Color("#FFDE73"))
	fx("yes")
	sequence(script_data().done)
	note_delay=-1

func _collect() -> bool:
	if not pending_snapshot or shelf.discarded:return true
	if spread==null or not shelf.set_page(page,spread.snapshot()):
		_warn()
		return false
	pending_snapshot=false
	shelf.bookmark(page)
	return true

func _warn() -> void:
	if not warned:
		hub.note("原作会保留，请家长检查这个版本" if shelf.blocked else "这页还没存好，请留些空间")
	warned=true
	store_in=7.0

func _flush() -> bool:
	if shelf.save():
		store_in=-1
		warned=false
		return true
	_warn()
	return false

func try_preserve() -> bool:
	if shelf.discarded:return true
	return _collect() and _flush()

func abandon_changes() -> void:
	shelf.discard()
	pending_snapshot=false
	store_in=-1

func _restart() -> void:
	_stop_listening()
	spread.cancel()
	if not try_preserve() or shelf.blocked:
		hub.note("先把这页存好，再重新开始吧")
		return
	# 先提交空页再移走旧场景，若写入失败保留可继续操作的原作。
	var old:Dictionary=shelf.pages[page]
	var before:=shelf.cursor
	shelf.set_page(page,{})
	shelf.bookmark(page)
	if not _flush():
		shelf.set_page(page,old)
		shelf.bookmark(before)
		return
	_clear_spread()
	hub.sound.clear()
	fx("paper")
	_show()

func _close() -> void:
	# 合上书不抹作品。自己读到结尾才把纸书签夹回第一页。
	if not _collect():return
	if not narration_only and not shelf.blocked:shelf.bookmark(0)
	hub.exit_game()

func echo_line() -> Dictionary:
	# 只接入家长已开启的英语回声。整本连读或翻页时不出现录音入口。
	if hub==null or hub.subject!="english" or turning() or narration_only:return {}
	var data:=script_data()
	var after:=show_after()
	var actor:String=data.reply if after else data.actor
	var line:String=data.en_after if after else data.en
	return {"key":actor+"|"+line,"text":line,"zh":data.after if after else data.caption}

func hint() -> void:
	if turning():return
	_stop_listening()
	if not complete():spread.hint()
	_read(false,true)

func _help() -> void:
	_stop_listening()
	if complete():sequence(script_data().done)
	else:
		spread.hint()
		sequence(script_data().help)
	note_delay=-1

func _reset_hold() -> void:
	hold=0.0
	last_hold_msec=0
	hold_start=Vector2.ZERO

func _sync_hold(dt:float=0.0) -> void:
	if down!="replay":return
	var old:=hold
	var now:=Time.get_ticks_msec()
	var dt_step:=maxf(0.0,dt) if is_finite(dt) else 0.0
	# 分段单调时钟增量并封顶单步，既补偿持续慢帧又阻断主线程单帧大卡顿零反馈误重玩。
	var wall_step:=clampf(float(now-last_hold_msec)/1000.0,0.0,MAX_HOLD_STEP)
	last_hold_msec=now
	hold=minf(1.0,hold+maxf(dt_step,wall_step)/RESET_TIME)
	if hold+0.000001>=1.0:hold=1.0
	if old<1.0 and hold>=1.0:fx("snap")

func _cancel() -> void:
	if spread!=null:spread.cancel()
	down=""
	replay_hint=0.0
	_reset_hold()
	if controls!=null:controls.queue_redraw()

func touch(kind:String,p:Vector2) -> void:
	if closed:return
	if kind=="cancel" or not p.is_finite():
		_cancel()
		return
	if turning():
		if not down.is_empty():_cancel()
		return
	if kind=="down":
		if down!="":return
		note_delay=-1
		replay_hint=0.0
		down=controls.hit(p)
		_reset_hold()
		if down=="replay":
			last_hold_msec=Time.get_ticks_msec()
			hold_start=p
			controls.queue_redraw()
		if down=="" and p.y>=146 and p.y<=517:
			if p.x>=20 and p.x<=148 and page>0:down="left_edge"
			elif p.x>=1132 and p.x<=1260 and page<2:down="right_edge"
			edge_start=p
		if down=="" and SURFACE.has_point(p):
			_stop_listening()
			down="page"
			spread.touch("down",p)
		return
	if down in ["left_edge","right_edge"]:
		var left:=down=="left_edge"
		var delta:=p-edge_start
		var fold:=LEFT_FOLD if left else RIGHT_FOLD
		if absf(delta.y)>175:
			down=""
			return
		if kind=="up":
			down=""
			var swipe:bool=(delta.x if left else -delta.x)>maxf(73,absf(delta.y)*1.2)
			if swipe or (fold.has_point(edge_start) and fold.grow(12).has_point(p)):
				_flip(page+(-1 if left else 1))
		return
	if down=="page":
		if kind=="up":down=""
		spread.touch(kind,p)
		return
	# 重玩按钮滑出范围或位移超限即作废，滑回也不恢复，防止儿童滑动误清空本页作品。
	if down=="" or controls.hit(p)!=down or (down=="replay" and p.distance_to(hold_start)>HOLD_RADIUS):
		down=""
		_reset_hold()
		if controls!=null:controls.queue_redraw()
		return
	if kind!="up":return
	if down=="replay":_sync_hold(0.0)
	var key:=down
	var tried:=hold>.18
	var ready:=hold>=1.0
	down=""
	_reset_hold()
	if controls!=null:controls.queue_redraw()
	match key:
		"prev":_flip(page-1)
		"next":
			if page==2:_close()
			else:_flip(page+1)
		"words":
			fx("book")
			_read(false,true)
		"replay":
			if ready:_restart()
			else:
				_stop_listening()
				replay_hint=1.0
				if controls!=null:controls.queue_redraw()
				hub.note("按住小圆箭头，转满一圈再松手")
				say("等小圆圈转满，就能从头玩这一页。" if tried else "想从头玩这一页，就按住小圆箭头。")
		"listen":_listen()
		"help":_help()

func suspend() -> void:
	_cancel()
	if stage!=null:stage.rest()
	try_preserve()

func back() -> bool:
	var had_replay:=down=="replay"
	_cancel()
	if had_replay:return true
	if listening:
		_stop_listening()
		return true
	return false

func leave() -> void:
	closing=true
	_cancel()
	if not shelf.discarded:try_preserve()
	closed=true
	_clear_spread()
	if stage!=null:stage.dispose()
