extends "res://common/inventions/bench.gd"
## 齿轮花园。手势先预览，松手再试装；通水与否从当前齿轮传动现场求解。
const Lines=preload("res://math/invention/lines.gd")
const Plans=preload("res://math/invention/plans.gd")
const Work=preload("res://math/invention/work.gd")
const Notebook=preload("res://math/invention/notebook.gd")
const Train=preload("res://math/invention/train.gd")
const Layout=preload("res://math/invention/layout.gd")
const Hands=preload("res://math/invention/hands.gd")
const Flow=preload("res://math/invention/flow.gd")
const Voice=preload("res://math/invention/voice.gd")
const Stage=preload("res://math/invention/stage.gd")
const Ink=preload("res://math/invention/ink.gd")
const Sheets=preload("res://math/invention/sheets.gd")
const EDGE_BOTTOM:=748.0
# 仅对核心取放与原地换向托盘放宽底边；禁用 undo（误撤销）及 map/free/next（误跳台）的屏外扩展。
const EDGE_TRAY:=["pick/1","pick/2","pick/3","reverse"]
var sheets:=Sheets.new()
var book:=Notebook.new()
var run:Work
var ui:Layout
var hands:=Hands.new()
var flow:=Flow.new()
var stage:=Stage.new()
var art:=Ink.new()
var atlas:=false
var alive:=false
var time:=0.0
var idle:=0.0
var cue:=""
var partner:=""
var cue_left:=0.0
var notice:=0.0
var flash:={}
var pending_line:=""

func begin_play(draft:Dictionary) -> void:
	if not book.read(draft):
		protect_draft()
		book=Notebook.new()
	alive=true
	stage.setup(self)
	_open()
	if run.water==run.card.all:_say(Lines.TALK.again)
	elif not draft.is_empty() and not temporary_only:_say(Lines.TALK.resume)
	else:_say(Lines.TALK[run.card.task])
	_help(false)
	sheets.install(self)
	if is_inside_tree():
		visibility_changed.connect(_wake_sheets)
		get_viewport().size_changed.connect(_wake_sheets)

func _save() -> void:
	if not temporary_only:keep_draft(book.snapshot())

func _say(line:String) -> void:
	if not line.is_empty() and hub.user.pref.voice:hub.say(line)

func _prompt(key:String="") -> void:
	var topic:=key
	if topic.is_empty():topic="map" if atlas else Voice.topic(run)
	hub.prompt(Lines.PROMPTS[topic])

func _message(key:String,span:float=2.35) -> void:
	notice=span
	_prompt(key)

func _cue(first:String,second:String="",span:float=4.2) -> void:
	cue=first
	partner=second
	cue_left=span

func _clear_notice() -> void:
	notice=0
	flash={}
	cue_left=0
	cue=""
	partner=""
	idle=0

func _refresh() -> void:
	if not alive:return
	stage.rebuild(run,ui)
	stage.update(run,ui,hands,flow,hub.motion)
	sheets.sync(self)

func _settle() -> void:
	pending_line=""
	flow.stop()
	stage.rest()
	hands.clear()

func _open() -> void:
	_settle()
	_clear_notice()
	atlas=false
	run=book.current()
	ui=Layout.new(run.card)
	_refresh()
	_prompt()

func _switch(index:int,creative:bool) -> void:
	book.creative=creative
	if creative:book.free=index
	else:book.page=index
	_open()
	_save()
	hub.fx("page")
	if run.water==run.card.all:_say(Lines.TALK.again)
	elif run.state_key()=="empty":_say(Lines.TALK[run.card.task])
	else:_say(Lines.TALK.resume)
	_help(false)

func _map(show:bool) -> void:
	_settle()
	_clear_notice()
	atlas=show
	_prompt()
	_refresh()
	hub.fx("book")
	if show:_say(Lines.TALK.map)

# 提示只指向能实际执行的下一步，不替孩子安装，也不更改选择和历史。
func _help(speak:bool) -> void:
	# 自由底板把路线选择留给孩子，需要时再按公共提示键。
	if book.creative and not speak:return
	var line:=""
	var topic:=""
	if atlas:
		_cue("page/"+str(book.page))
		line=Lines.TALK.map
	elif run.water==run.card.all:
		_cue("next","crank")
		line=Lines.TALK.free_next if book.creative else Lines.TALK.again
	elif Train.ready(run.card,run.train,run.hand):
		_cue("crank")
		topic="ready"
		line=Lines.TALK.handle
	elif Train.ready(run.card,run.train,-run.hand):
		_cue("reverse")
		topic="flip"
		line=Lines.TALK.flip
	else:
		var advice:=Train.suggest(run.card,run.slots,run.hand,run.pick)
		if advice.is_empty() or advice.slot<0:return
		var well:="slot/"+str(advice.slot)
		var tool:="pick/"+str(advice.size)
		if advice.size==0 and run.pick>0:
			# 手上有轮子时点旧轮会替换，先示意放回手上的工具，避免提示与实际动作不一致。
			_cue("pick/"+str(run.pick))
			topic="swap"
			line=Lines.TALK.swap
		elif advice.size==0:
			_cue(well)
			topic="remove"
			line=Lines.TALK.remove
		elif run.pick==advice.size:
			_cue(well)
			topic="place"
			line=Lines.TALK.place
		elif run.pick<0 and run.pick!=-advice.slot-1:
			_cue("slot/"+str(-run.pick-1))
			topic="choose"
			line=Lines.TALK.choose
		else:
			_cue(tool,well)
			topic="choose"
			line=Lines.HINTS[advice.size]
	if speak:
		if not topic.is_empty():_message(topic,3.4)
		_say(line)

func hint() -> void:
	if not alive:return
	_settle()
	_clear_notice()
	_refresh()
	_prompt()
	_help(true)
	sheets.sync(self)

func _gap(slot:int) -> bool:
	if run.slots[slot]==0 or run.slots[slot]==3:return false
	var node:int=slot+run.card.fixed.size()
	for k in range(run.slots[slot]+1,4):
		var option:=Hands.trial(run,slot,k)
		if option.issue=="" and option.train.links[node].size()>run.train.links[node].size():return true
	return false

func _fit(test:Dictionary) -> void:
	var slot:int=test.slot
	if not test.issue.is_empty():
		# 齿顶相撞、奇数闭环或相位冲突都在提交前退回。原搭法和撤销栈不变。
		flash={"slot":slot,"issue":test.issue,"at":test.train.at}
		_message(test.issue)
		_say(Lines.TALK[test.issue])
		hub.fx("soft")
		return
	var changed:bool=run.slots!=test.row
	var size:int=test.row[slot]
	run.fit(test.row,test.train)
	_save()
	_prompt()
	if not changed:
		_say(Lines.TALK.swap)
		return
	if size==0:
		hub.fx("tidy")
		return
	hub.fx("block")
	if hub.motion:stage.land(slot+run.card.fixed.size())
	var mark:=Train.status(run.card,run.train,run.hand)
	if mark=="ready":
		_cue("crank")
		_say(Lines.TALK.ready)
	elif mark=="wrong":
		_cue("reverse")
		_say(Lines.TALK.flip)
	elif mark=="repair":
		_message("repair")
		_say(Lines.TALK.repair)
	elif _gap(slot):
		_message("gap")
		_say(Lines.TALK.gap)
		flash={"slot":slot,"issue":"gap","at":[slot+run.card.fixed.size()]}

func _pick(size:int) -> void:
	if run.pick<0:
		_fit(Hands.trial(run,-run.pick-1,size))
		return
	run.pick=size if run.pick!=size else 0
	_save()
	_prompt()
	hub.fx("tap")
	if run.pick>0:
		_say(Lines.SIZES[size])
		if run.card.holes==1:_cue("slot/0")

func _slot(slot:int) -> void:
	if run.pick>0:
		_fit(Hands.trial(run,slot,run.pick))
	elif run.slots[slot]!=0:
		_fit(Hands.trial(run,slot,0))
	else:
		run.pick=-slot-1 if run.pick!=-slot-1 else 0
		_save()
		_prompt()
		hub.fx("tap")
		if run.pick<0:_say(Lines.TALK.choose)

func _tap(id:String) -> void:
	var index:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"map":_map(true)
		"close":_map(false)
		"create":_switch(book.free,true)
		"page":_switch(index,false)
		"free":_switch(book.page if book.creative else book.free,not book.creative)
		"next":
			if book.creative:_switch((book.free+1)%Plans.FREE,true)
			else:_switch((book.page+1)%Plans.COUNT,false)
		"pick":_pick(index)
		"slot":_slot(index)
		"reverse":
			run.reverse()
			_save()
			hub.fx("toy")
			_say(Lines.TALK.cw if run.hand>0 else Lines.TALK.ccw)
			if Train.ready(run.card,run.train,run.hand):_cue("crank")
			_prompt()
		"undo":
			if run.undo():
				hub.fx("tidy")
				_save()
				_say(Lines.TALK.undo)
			else:
				hub.fx("soft")
				_say(Lines.TALK.empty)
			_prompt()
		"pump":
			if run.water&(1<<index):
				# 每一盆独立报数，双层花房也能听清不同水轮送来了多少水。
				_say(Lines.DROPS[run.card.drops[index]])
				_cue("pot/"+str(index))
			elif Train.ready(run.card,run.train,run.hand):
				_cue("crank")
				_say(Lines.TALK.handle)
			elif Train.ready(run.card,run.train,-run.hand):
				_cue("reverse")
				_say(Lines.TALK.flip)
			else:
				_message("track")
				_say(Lines.TALK.track)
				_help(false)
			hub.fx("bubble")
		"pot":
			run.swap_flower(index)
			_save()
			if hub.motion:stage.greet(index)
			_message("garden")
			_say(Lines.TALK.pot)
			hub.fx("wing")

func _spin(way:int,part:float) -> void:
	var before:=run.turns
	run.spin(way)
	_save()
	flow.begin(run,before,part,hub.motion)
	var line:=Voice.observation(run)
	if not flow.active() or Voice.immediate(line):_say(line)
	else:pending_line=line
	var why:=Train.status(run.card,run.train,run.hand)
	if why=="ready":
		# 松手先保存，但不提前宣布开花，给孩子留出观察出水顺序的时间。
		if flow.active():_prompt("watering" if run.card.gates.size()>1 else "moving")
		else:_prompt()
	else:_message(why,3.0)
	hub.fx("roll")
	if not hub.motion and run.water!=0:hub.fx("pour")

func _feedback() -> void:
	if flow.preview:return
	var sample:=stage.sample
	if not pending_line.is_empty() and (not flow.active() or sample.hits>0):
		_say(pending_line)
		pending_line=""
	if not flow.active():return
	if sample.hits>flow.landed:
		flow.landed=sample.hits
		hub.fx("splash")
	if flow.fresh and run.water==run.card.all:
		var ready:=true
		for bed in sample.beds:
			if bed.open<.92:ready=false
		if ready:
			flow.fresh=false
			for k in run.flowers.size():hub.spark(ui.bed(k))

# 读取实际可见视口逻辑范围；无主控边界时回退到 1280×720 设计画布，不越界扩展。
func _visible_bounds() -> Rect2:
	if hub!=null:
		var rect=hub.get("bounds")
		if rect is Rect2 and rect.size.x>0 and rect.size.y>0:return rect
	return Rect2(Vector2.ZERO,Vector2(1280,720))

# 手势移动容许停留的可见区：常规屏沿用 Layout.PORT，16:10 向下兼容至 min(bounds.end.y, 748)。
func _in_touch_area(p:Vector2) -> bool:
	if not p.is_finite():return false
	if Layout.PORT.has_point(p):return true
	var rect:=_visible_bounds()
	if rect.end.y<=720.0:return false
	return p.x>=maxf(0.0,rect.position.x) and p.x<minf(1280.0,rect.end.x) and p.y>=720.0 and p.y<=minf(rect.end.y,EDGE_BOTTOM)

# 仅在常规工作台（非图纸簿）放宽核心操作键（pick/1..3、reverse）的纵向下沿，
# 严禁向屏外扩展 undo/map/free/next 防扶边误撤销或误跳台，同时保留原有横向间隔防串触。
func _edge_tray(p:Vector2) -> String:
	if atlas or not p.is_finite():return ""
	var rect:=_visible_bounds()
	if p.x<rect.position.x or p.x>=rect.end.x:return ""
	var bottom:=minf(rect.end.y,EDGE_BOTTOM)
	var in_edge:=(rect.end.y>720.0 and p.y>=697.0 and p.y<=bottom) or (rect.end.y<=720.0 and p.y>=697.0 and p.y<minf(rect.end.y,720.0))
	if not in_edge:return ""
	for i in Layout.BUTTONS.size():
		var id:String=Layout.BUTTONS[i]
		if id not in EDGE_TRAY:continue
		var box:=Layout.button(i)
		if p.x>=box.position.x and p.x<box.end.x:return id
	return ""

func _hit_at(p:Vector2) -> String:
	var direct:=ui.hit(p,run.train.sizes,atlas)
	return direct if not direct.is_empty() else _edge_tray(p)

func _move_hand(p:Vector2) -> void:
	if hands.id.is_empty():return
	if not _in_touch_area(p):
		hands.clear()
		return
	if hands.id=="crank":
		hands.move(ui,run,atlas,p)
		return
	hands.finger=p
	if hands.size>0:
		if p.distance_to(hands.start)>Hands.DRAG:hands.dragging=true
		if hands.dragging:
			var target:=ui.target(p,run.train.sizes)
			if target!=hands.over:
				hands.over=target
				hands.preview=Hands.trial(run,hands.over,hands.size,hands.source) if hands.over>=0 and hands.over!=hands.source else {}
			return
	if p.distance_to(hands.start)>Hands.SLIP or _hit_at(p)!=hands.id:hands.clear()

func _release_hand(p:Vector2) -> Dictionary:
	_move_hand(p)
	var result:={}
	if hands.id=="crank":
		if not hands.dragging:result={"action":"turn","way":run.hand,"part":0.0}
		elif absf(hands.angle)>=Hands.TURN:result={"action":"turn","way":int(signf(hands.angle)),"part":absf(hands.angle)/TAU}
	elif hands.dragging:
		if not hands.preview.is_empty():result={"action":"fit","test":hands.preview}
		elif hands.source>=0 and _hit_at(p).begins_with("pick/"):
			result={"action":"fit","test":Hands.trial(run,hands.source,0)}
	elif not hands.id.is_empty():result={"action":"tap","id":hands.id}
	hands.clear()
	return result

func touch(kind:String,p:Vector2) -> void:
	if not alive:return
	if kind=="cancel":
		hands.clear()
		if flow.preview:flow.stop()
		_refresh()
		return
	if kind=="down":
		if not hands.id.is_empty():return
		hands.down(ui,run,atlas,p)
		if hands.id.is_empty():
			var edge:=_edge_tray(p)
			if not edge.is_empty():
				hands.id=edge
				hands.start=p
				hands.finger=p
				if edge.begins_with("pick/"):hands.size=int(edge.get_slice("/",1))
		if hands.id.is_empty():return
		# 触摸任何可操作部件都先停机，手指拖轮时绝不带动别的轮子。
		flow.stop()
		pending_line=""
		stage.rest()
		_clear_notice()
		_prompt()
	elif hands.id.is_empty():return
	elif kind=="move":
		_move_hand(p)
		if hands.dragging and hands.id=="crank" and hub.motion:flow.show(run,hands.angle/TAU)
		elif flow.preview:flow.stop()
	elif kind=="up":
		var action:=_release_hand(p)
		if flow.preview:flow.stop()
		match action.get("action",""):
			"fit":_fit(action.test)
			"tap":_tap(action.id)
			"turn":_spin(action.way,action.part)
	else:return
	_refresh()

func tick(dt:float) -> void:
	if not alive or not is_finite(dt) or dt<=0:return
	if hub.motion:time+=dt
	if not hub.motion and flow.preview:flow.stop()
	var watching:=flow.active() and not flow.preview
	flow.tick(dt,hub.motion)
	if stage.tick(dt,run,ui,hands,flow,hub.motion):_feedback()
	if watching and not flow.active() and notice<=0:_prompt()
	if notice>0:
		notice=maxf(0,notice-dt)
		if notice<=0:
			flash={}
			_prompt()
	cue_left=maxf(0,cue_left-dt)
	if not atlas and hands.id.is_empty() and not flow.active() and run.water!=run.card.all:
		idle+=dt
		if idle>=8.0:
			idle=0
			_help(false)
	sheets.sync(self)

func back() -> bool:
	if not alive or not atlas:return false
	_map(false)
	return true

func pause_play() -> void:
	if not alive:return
	_settle()
	_clear_notice()
	_refresh()
	_prompt()

func close_play() -> void:
	if not alive:return
	alive=false
	_settle()
	stage.release()
	run=null
	ui=null
	book=null

func diagnostic() -> String:
	if not alive:return "gear_closed"
	if atlas:return "gear_map"
	var prefix:="free%d"%(book.free+1) if book.creative else "%02d"%(book.page+1)
	return "gear_%s_%s"%[prefix,run.state_key()]

func _wake_sheets() -> void:
	if alive and is_inside_tree():sheets.wake(self)

func _notification(what:int) -> void:
	if not alive or what not in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:return
	# 前台恢复时重新填充原有纹理，不推进演出、不重放声音或改写作品。
	_wake_sheets()
	if stage.port!=null and not atlas:stage.port.render_target_update_mode=SubViewport.UPDATE_ONCE
