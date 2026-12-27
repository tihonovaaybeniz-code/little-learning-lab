extends RefCounted
## 数学小街的第三个房间。只有真实运行结束才记录装置完成，回看、改造、清空都不扣分。
const Kit=preload("res://math/marble/catalog.gd")
const Track=preload("res://math/marble/track.gd")
const Roll=preload("res://math/marble/roll.gd")
const Cabinet=preload("res://math/marble/cabinet.gd")
const Lines=preload("res://math/marble/lines.gd")
const Renderer=preload("res://math/marble/renderer.gd")
const Overlay=preload("res://math/marble/overlay.gd")
enum Phase { DESIGN, ROLLING, PAUSED, LANDED }
const TOOL_NAMES:=["","直轨","弯轨","轮流","分色","转向","拿回"]
# 右栏上下还有翻页和球序按钮，只有中间的工具箱可以收走已有轨道。
const TOOLBOX:=Rect2(971,289,288,316)
const MODES:=[Vector2(269,254),Vector2(640,254),Vector2(1011,254),Vector2(446,527),Vector2(834,527)]
const HOLD:=.58
signal blocked(action:String)
var book:=Cabinet.new()
var world:=Renderer.new()
var ui:=Overlay.new()
var g
var a
var phase:=Phase.DESIGN
var menu:=false
var run:Dictionary={}
var time:=0.0
var slow:=false
var observed:=false
var won:=false
var hint_time:=0.0
var hint_step:Dictionary={}
var reset_left:=0.0
var idle:=0.0
var hold:=0.0
var started_msec:=0
var can_hold:=false
var title_left:=0.0
var choose:=0
var controls:Array=[]
var down:=""
var pointer:=Vector2.ZERO
var origin:=Vector2.ZERO
var dragging:=false
var trace:=[]
var pulse:=0.0
var focus:=-1
var last_basket:=-1.0
var message:=""

func setup(view,painter,folder:String) -> void:
	g=view
	a=painter
	book.open(folder)
	world.setup(view)
	_enter()
	if book.read_only:g.hub.note("存档来自新版本，本次不会覆盖")
	elif book.recovered and book.rev>0:g.hub.say(Lines.CUES.restored[1])
	elif book.recovered:g.hub.note("未读出旧装置，先用初始搭法")

func _enter() -> void:
	_stop()
	_layout()
	_cue(book.opening())
	if (book.current().index==0 and not book.page().tested) or book.opening()=="launch":_guide(4.2)

func _stop() -> void:
	_cancel_gesture()
	phase=Phase.DESIGN
	title_left=0
	run.clear()
	time=0
	won=false
	observed=false
	reset_left=0
	idle=0
	choose=0
	hint_time=0
	focus=-1
	pulse=0
	world.sync(book)

func _saved() -> void:
	if book.read_only:g.hub.note(book.Storage.NEWER)
	elif not book.saved:g.hub.note("空间不足，装置没存好")

func _button(id:String,p:Vector2,size:Vector2,title:String="") -> void:
	controls.append({"id":id,"at":p,"rect":Rect2(p-size*.5,size),"title":title})

func _layout() -> void:
	controls=[]
	if menu:
		_button("dismiss",Vector2(55,174),Vector2(80,82))
		for i in MODES.size():_button("mode/"+str(i),MODES[i],Vector2(338,246),Lines.TITLES[i])
		return
	_button("modes",Vector2(1115,150),Vector2(245,76),Lines.TITLES[book.group()])
	_button("prev",Vector2(1029,241),Vector2(84,76))
	_button("next",Vector2(1201,241),Vector2(84,76))
	var tools:Array=book.current().tools
	for i in tools.size():
		var tool:int=tools[i]
		var wide:=tools.size()==1 or (tools.size()==3 and i==2)
		var pos:=Vector2(1115 if wide else 1053+124*(i%2),348+110*floori(i*.5))
		_button("tool/"+str(tool),pos,Vector2(235 if wide else 114,102),TOOL_NAMES[tool])
	if book.group()!=Kit.GUESS:
		_button("tool/5",Vector2(1053,558),Vector2(114,77),"转向")
		_button("tool/6",Vector2(1177,558),Vector2(114,77),"拿回")
	if book.group()==Kit.FREE:_button("queue",Vector2(1115,648),Vector2(240,76))
	elif won:_button("copy",Vector2(1115,648),Vector2(240,76),"带去自由搭")
	for slot in [
		["undo",73,110,"撤销"],["redo",196,110,"重做"],["reset",324,121,"重搭"],
		["rewind",466,139,"回看"],["pace",610,124,"慢放"],["play",821,254,"放球"]]:
		_button(slot[0],Vector2(slot[1],658),Vector2(slot[2],77),slot[3])

func at(key:String) -> Vector2:
	for button in controls:
		if button.id==key:return button.at
	return Vector2.ZERO

func _hit(pos:Vector2) -> String:
	for button in controls:
		if button.rect.has_point(pos):return button.id
	if menu:return ""
	if pos.distance_to(Track.project(Track.ready()))<=55:return "source"
	if book.group()==Kit.GUESS:
		var col:=Track.cup_at(pos)
		if col>=0:return "cup/"+str(col)
	var k:=Track.cell_at(pos)
	if k>=0:return "slot/"+str(k)
	return ""

# 边缘落点优先吸附到邻近的可编辑格。拖动提示和放手必须落在同一格。
func drop_target(pos:Vector2) -> int:
	var slot:=Track.cell_at(pos,true,book.current().editable)
	return slot if slot>=0 else Track.cell_at(pos,true)

func _cue(key:String,speak:bool=true) -> void:
	message=key
	var line:Array=Lines.CUES[key]
	g.hub.prompt(line[0])
	if speak:g.hub.say(line[1])

func _guide(span:float) -> void:
	hint_step=book.advice()
	# 空闲提示或摸到固定格时，已经选好了正确工具就直接指落点，再点工具反而会取消。
	if hint_step.action=="tool" and choose==hint_step.tool:hint_step.action="slot"
	hint_time=span
	# 猜测前让孩子自己看路径，只有实际试过以后才指向正确的小碗。
	if hint_step.action=="cup" and not book.page().tested:hint_step={"action":"trace"}

func hint() -> void:
	# 重新示范要从未选工具的状态开始。避免先前选择使孩子按提示点出的第一步变成取消。
	choose=0
	title_left=0
	reset_left=0
	idle=0
	if menu:
		_cue("home")
		return
	if phase==Phase.ROLLING:
		_cue("watch")
		return
	if phase==Phase.PAUSED:
		_cue("pause")
		return
	if phase==Phase.LANDED and won:
		_cue(_result_line())
		return
	_guide(4.6)
	match hint_step.action:
		"cup":_cue("see")
		"trace":_cue("predict")
		"start":_cue("predicted" if book.group()==Kit.GUESS else "launch")
		"tool":
			if hint_step.tool==Cabinet.TURN:
				var family:=Kit.kind(book.layout()[hint_step.cell])
				_cue("sort" if family==Kit.SORT else ("first_switch" if family==Kit.SWITCH else "turn"))
			else:_cue(book.opening())

func _cancel_gesture() -> void:
	hold=0.0
	started_msec=0
	can_hold=false
	down=""
	dragging=false
	trace.clear()

func _dismiss_reset() -> void:
	if reset_left<=0:return
	reset_left=0
	_cue(book.opening(),false)

func cancel() -> void:
	_cancel_gesture()
	_dismiss_reset()
	if phase==Phase.ROLLING:
		phase=Phase.PAUSED
		_cue("pause",false)

func back() -> bool:
	if menu:_request("dismiss")
	elif phase in [Phase.ROLLING,Phase.PAUSED]:_request("stop")
	else:return false
	return true

func _request(action:String) -> void:
	if try_preserve(action):finish_return(action)
	else:blocked.emit(action)

func try_preserve(action:String="") -> bool:
	if book.read_only:return true
	if action.begins_with("visit/") or action.begins_with("copy/"):
		return book.save(int(action.get_slice("/",1)),action.begins_with("copy/"))
	return book.saved or book.save()

func finish_return(action:String,discard:bool=false) -> void:
	if discard and not book.saved:
		# 运行现场由搭法推算。主动放弃后不可沿用旧轨道的小球落点。
		book.discard()
		_stop()
		_layout()
		_cue(book.opening(),false)
	if action=="dismiss":
		menu=false
		_layout()
		if phase==Phase.PAUSED:_cue("pause")
		elif phase==Phase.LANDED:_cue(_result_line())
		else:_cue(book.opening())
	elif action=="stop":
		_stop()
		_layout()
		_cue(book.opening())
	elif action=="modes":
		cancel()
		menu=true
		title_left=0
		_layout()
		_cue("home")
		g.hub.fx("page")
	elif action.begins_with("visit/") or action.begins_with("copy/"):
		var copy:=action.begins_with("copy/")
		if discard and copy:return
		menu=false
		book.visit(int(action.get_slice("/",1)),copy)
		_enter()
		if copy:_cue("copy")
		else:g.hub.fx("page")

func leave() -> void:
	cancel()
	world.release()

func _mark_trace(p:Vector2) -> void:
	var cell:=Track.cell_at(p)
	if cell<0 or (trace.size()>0 and trace.back()==cell):return
	if trace.size()>=2 and trace[-2]==cell:trace.pop_back()
	else:trace.append(cell)
	if trace.size()>32:trace.pop_front()

func _preview_mode(dt:float) -> bool:
	if not menu or not can_hold or dragging or not down.begins_with("mode/"):return false
	var step:=dt if is_finite(dt) and dt>0.0 else 0.0
	# 主控会限制慢帧的动画步长，手指按住的实际时间不能跟着缩短。
	hold=maxf(hold+step,(Time.get_ticks_msec()-started_msec)*.001)
	if hold<HOLD:return false
	var title:String=Lines.TITLES[int(down.get_slice("/",1))]
	g.hub.prompt(title)
	g.hub.say(title)
	if g.hub.motion:g.hub.spark(origin,Color("#ffcf56"))
	title_left=2.1
	_cancel_gesture()
	return true

func touch(kind:String,p:Vector2) -> void:
	if kind=="cancel" or not p.is_finite():
		_cancel_gesture()
		_dismiss_reset()
		return
	pointer=p
	idle=0
	if kind=="down":
		_cancel_gesture()
		origin=p
		down=_hit(p)
		can_hold=menu and down.begins_with("mode/")
		if can_hold:started_msec=Time.get_ticks_msec()
		hint_time=0
		if down!="reset":_dismiss_reset()
		if down.begins_with("slot/") and book.group()==Kit.GUESS:_mark_trace(p)
		return
	if down=="":return
	if down=="reset" and _hit(p)!=down:
		_cancel_gesture()
		_dismiss_reset()
		return
	if menu and (_hit(p)!=down or (down.begins_with("mode/") and p.distance_to(origin)>28)):
		_cancel_gesture()
		return
	if p.distance_to(origin)>28:
		# 同一格内的小幅晃动仍算轻点。真正拖出后又放回原格时，不触发转向。
		if not down.begins_with("slot/") or Track.cell_at(p)!=int(down.get_slice("/",1)):dragging=true
		can_hold=false
		hold=0.0
	if dragging and book.group()==Kit.GUESS and (down=="source" or down.begins_with("slot/")):_mark_trace(p)
	if kind!="up":return
	# 松手可能先于下一帧。先补算模式长按试听，避免慢帧时误切进该模式。
	if _preview_mode(0.0):return
	var key:=down
	var drag:=dragging
	_cancel_gesture()
	var dest:=_hit(p)
	if key==dest:
		if drag and key.begins_with("slot/"):return
		_action(key)
		return
	if not drag or menu or phase in [Phase.ROLLING,Phase.PAUSED]:return
	var id:=int(key.get_slice("/",1))
	if book.group()==Kit.GUESS:
		if dest.begins_with("cup/") and (key=="source" or key.begins_with("slot/") or key.begins_with("cup/")):_action(dest)
		return
	var target:=drop_target(p)
	if key.begins_with("tool/") and target>=0:_place(target,id)
	elif key.begins_with("slot/") and book.can_edit(id):
		if book.layout()[id]>0 and target>=0 and book.can_edit(target):
			if book.move_piece(id,target):_changed(target,"block")
		elif TOOLBOX.has_point(p) and book.layout()[id]!=0:_place(id,Cabinet.ERASE)
		elif dest.begins_with("tool/"):_place(id,int(dest.get_slice("/",1)))

func _changed(i:int,effect:String) -> void:
	_stop()
	_layout()
	_saved()
	focus=i
	pulse=.35
	g.hub.fx(effect)
	_cue(book.opening(),false)
	if book.group()!=Kit.GUESS and book.advice().action=="start":
		_cue("launch",book.current().index==0 and book.group()!=Kit.FREE)
		_guide(2.8)

func _place(cell:int,tool:int) -> void:
	if not book.can_edit(cell):
		_cue("locked")
		_guide(3.4)
		return
	if tool==0 and book.layout()[cell]!=0:tool=Cabinet.TURN
	if tool==0 and book.current().tools.size()==1:tool=book.current().tools[0]
	if tool==0:
		_cue("tools")
		_guide(3.4)
		return
	if book.install(cell,tool):
		_changed(cell,"tidy" if tool==Cabinet.ERASE else ("toy" if tool==Cabinet.TURN else "block"))
	else:
		g.hub.fx("soft")
		_guide(3.0)

func _action(key:String) -> void:
	var action:=key.get_slice("/",0)
	var id:=int(key.get_slice("/",1)) if "/" in key else -1
	match action:
		"dismiss":back()
		"modes":_request("modes")
		"mode","prev","next":
			var dest:=book.target(id) if action=="mode" else book.target(book.group(),1 if action=="next" else -1)
			if dest>=0:_request("visit/"+str(dest))
		"play","source":
			if phase==Phase.ROLLING:
				phase=Phase.PAUSED
				_cue("pause")
			elif phase==Phase.PAUSED:
				phase=Phase.ROLLING
				_cue("watch",false)
			else:_start(false)
		"rewind":
			if book.page().tested or not run.is_empty():_start(true)
			else:hint()
		"pace":
			slow=not slow
			g.hub.fx("tap")
		"reset":
			if phase in [Phase.ROLLING,Phase.PAUSED]:
				_request("stop")
			elif reset_left>0:
				book.reset()
				_enter()
				_saved()
				g.hub.fx("tidy")
			elif not book.empty():
				reset_left=3.25
				_cue("clear")
		_:
			if phase in [Phase.ROLLING,Phase.PAUSED]:
				g.hub.fx("soft")
				return
			match action:
				"tool":
					choose=id if choose!=id else 0
					g.hub.fx("tap")
					if choose==0:_cue(book.opening(),false)
					elif id==Cabinet.ERASE:_cue("lift")
					elif id==Kit.SORT:_cue("sort")
					elif id==Kit.SWITCH:_cue("split")
				"slot":
					if book.group()==Kit.GUESS:_cue("predict")
					else:_place(id,choose)
				"cup":
					if book.predict(id):_changed(-1,"tap")
					_cue("predicted")
					_guide(2.4)
				"undo","redo":
					if book.undo(action=="redo"):_changed(-1,"tidy" if action=="undo" else "block")
					else:g.hub.fx("soft")
				"queue":
					if book.new_queue():
						_changed(-1,"tap")
						_cue("queue")
				"copy":
					var dest:=book.free_target()
					if book.read_only:g.hub.note(book.Storage.NEWER)
					elif won and dest>=0:_request("copy/"+str(dest))
					else:_cue("full")

func _start(review:bool) -> void:
	if not book.can_start():
		hint()
		return
	reset_left=0
	hint_time=0
	choose=0
	focus=-1
	time=0
	run=Roll.schedule(book.layout(),book.colors())
	phase=Phase.ROLLING
	observed=review
	won=false
	last_basket=-1.0
	_layout()
	world.update(run,time,g.hub.motion)
	_cue("again" if review else "watch")
	g.hub.fx("roll")

func _result_line() -> String:
	if run.reason!="":return run.reason
	if won:return ["done","correct","fair","matching","invent"][book.group()]
	return ["wrong","see","count","mixed","gap"][book.group()]

func _advance(dt:float) -> void:
	var old:=time
	time=minf(run.duration,time+dt*(.56 if slow or observed else 1.0))
	world.update(run,time,g.hub.motion,dt)
	for path in run.paths:
		if old<path.start and time>=path.start:g.hub.fx("roll")
		if old<path.impact and time>=path.impact:
			if path.cup>=0:
				if time-last_basket>.23:
					g.hub.fx("basket")
					last_basket=time
				if g.hub.motion:g.hub.spark(Track.project(Track.cup(path.cup)),Color("#ffcf56"))
			else:g.hub.fx("soft")
	if time<run.duration:return
	world.update(run,time,g.hub.motion)
	phase=Phase.LANDED
	won=book.observe(run)
	_saved()
	_layout()
	_cue(_result_line())
	if won:g.hub.cheer()
	else:_guide(4.3)

func tick(dt:float) -> void:
	if menu:
		if title_left>0:
			title_left-=dt
			if title_left<=0:_cue("home",false)
		_preview_mode(dt)
		return
	pulse=maxf(0,pulse-dt)
	hint_time=maxf(0,hint_time-dt)
	if phase==Phase.ROLLING:
		_advance(dt)
		return
	if phase==Phase.PAUSED:return
	if reset_left>0:
		reset_left-=dt
		if reset_left<=0:_cue(book.opening(),false)
	if down=="" and not won:
		idle+=dt
		if idle>=8.0:
			_guide(3.3)
			idle=-1.5

func draw() -> void:
	if not menu:world.draw(g)
	ui.draw(self)
