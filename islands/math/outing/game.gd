extends "res://common/surface.gd"
## 积木城入口。作品、挑战与展柜共用积木规则，奖励只在首次完成本岛任意挑战时产生。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const Lines=preload("res://math/outing/lines.gd")
const Guide=preload("res://math/outing/guide.gd")
const State=preload("res://math/outing/state.gd")
const Archive=preload("res://math/outing/archive.gd")
const Lens=preload("res://math/outing/lens.gd")
const Stage=preload("res://math/outing/stage.gd")
const Layout=preload("res://math/outing/layout.gd")
const Hands=preload("res://math/outing/hands.gd")
const Paint=preload("res://math/outing/paint.gd")
const Clay=preload("res://math/clay.gd")
const GOLD:=Color("#ffca56")
var hub
var world:=0
var store:=Archive.new()
var state
var scene:=Stage.new()
var controls:=Layout.new()
var hands:=Hands.new()
var art
var paint:=Paint.new()
var page:=Layout.SITE
var previous_page:=Layout.SITE
var shelf_page:=0
var display_id:=-1
var tool:=0
var hue:=0
var turns:=[0,0,0,0,0,0,0]
var finished:=false
var ask:=""
var ask_left:=0.0
var guide:={}
var guide_left:=0.0
var idle:=0.0
var message:=""
var message_left:=0.0
var nudge:=Vector2.ZERO
var nudge_time:=0.0
const RETURN_TIME:=.31
var rebound:={}
var warned:=false
var badge_pending:=false
var active:=true
var pointers:=0

func setup(host,data:Dictionary) -> void:
	hub=host
	world=clampi(int(data.get("world_index",0)),0,C.ISLANDS-1)
	art=Clay.new(self)
	art.motion=hub.motion
	store.open(hub.user.folder.path_join("outing"))
	scene.setup(self)
	_site(store.position[world])
	if store.read_only:
		hub.note("作品来自更新版本，将保留原件")
	elif store.recovered:
		if store.rev>0:_cue("recover")
		else:hub.note("暂时没有读到原来的搭法")
	if store.honored(world):hub.exhibit()

func _start_tool() -> void:
	tool=0
	for kind in state.stock:
		if state.stock[kind]>0:
			tool=kind
			return
	if state.touchable():tool=Layout.BIN

func _site(stage:int,speak:bool=true) -> void:
	_cancel()
	page=Layout.FREE if stage==C.DRAFT else Layout.SITE
	store.move(world,stage)
	state=store.room(world,stage)
	turns.fill(0)
	hue=world%B.PAINT.size()
	_start_tool()
	finished=state.done and state.correct()
	var look:=Lens.FACE if state.card.mode==C.TURN else Lens.TILT
	if state.card.mode==C.SHADOW and state.card.plans.size()==1 and state.card.plans[0].face==B.TOP:look=Lens.TOP
	scene.load_site(state,look)
	_layout()
	_standard(speak)
	if page==Layout.SITE and not finished and state.card.stage==0 and state.card.mode==C.COPY:_guide(false)

func _layout() -> void:
	controls.build(self)

func _prompt(text:String) -> void:
	if page==Layout.SITE:hub.prompt(text,state.card.stage+1,C.TASKS)
	else:hub.prompt(text)

func _cue(id:String,speak:bool=true,duration:float=3.1) -> void:
	message=id
	message_left=duration
	var line:Array=Lines.CUES[id]
	_prompt(line[0])
	if speak:hub.say(line[1])

func _standard(speak:bool=false) -> void:
	message_left=0
	if page==Layout.ALBUM:
		_cue("shelf",speak,0)
	elif page==Layout.VIEW:
		_cue("angle",speak,0)
	elif page==Layout.FREE:
		_cue("free",speak,0)
	elif finished:
		_cue("next",speak,0)
	else:
		message="task"
		_prompt(state.card.label[0])
		if speak:hub.say(state.card.label[1])

func preview(id:String) -> void:
	if id.begins_with("plan/"):
		_cue("view")
		_spark(controls.at(id))
		return
	var title:String=state.card.title
	if id=="mascot":title=Lines.WORLDS[state.card.world][1]
	if id=="title" and page!=Layout.SITE:
		_standard(true)
		return
	if id.begins_with("display/"):
		var slot:Dictionary=store.shelf[int(id.get_slice("/",1))]
		if slot.is_empty():return
		title=Lines.WORLDS[slot.world][1]
	message="title"
	message_left=2.0
	hub.say(title)
	_prompt(title)
	_spark(controls.at(id))

func _spark(p:Vector2) -> void:
	if hub.motion:hub.spark(p,GOLD)

func _cancel() -> void:
	hands.cancel()
	idle=0
	guide={}
	guide_left=0
	nudge_time=0
	rebound={}
	ask=""
	ask_left=0

func touched(key:String) -> void:
	rebound={}
	scene.settle()
	pointers+=1
	idle=0
	if ask!="" and key!=ask:
		ask=""
		ask_left=0
		_standard()
	# 拖放开始前保留当前明确的引导目标，用于小手抖动的辅助吸附。
	guide_left=0

func _confirm(key:String,line:String) -> bool:
	if ask==key and ask_left>0:
		ask=""
		ask_left=0
		return true
	ask=key
	ask_left=4.0
	_cue(line,true,0)
	hub.fx("tap")
	return false

func _turn(step:int) -> void:
	var look:=scene.lens.mode
	if look==Lens.TOP:look=Lens.TILT
	state.set_side(state.side+step)
	scene.orbit(look,state.side,hub.motion)
	if page!=Layout.VIEW:store.modified()
	hub.fx("toy")
	_layout()
	if state.card.mode==C.TURN and not finished:
		if state.correct():_cue("check",false)
		else:_standard()
	elif look==Lens.FACE:_cue(["front","right","back","left"][state.side],false)

func _look(look:int,side:int,speak:bool=true) -> void:
	if look!=Lens.TOP and side!=state.side:
		state.set_side(side)
		if page!=Layout.VIEW:store.modified()
	scene.orbit(look,state.side,hub.motion)
	_layout()
	if look==Lens.TILT:_cue("build",speak)
	elif look==Lens.TOP:_cue("top",speak)
	else:_cue(["front","right","back","left"][state.side],speak)

func _plan(index:int) -> void:
	var plan:Dictionary=state.card.plans[index]
	if plan.face<0:
		_turn(1)
		return
	if plan.face==B.TOP:
		_look(Lens.TILT if scene.lens.mode==Lens.TOP else Lens.TOP,state.side)
	elif scene.lens.mode==Lens.FACE and state.side==plan.face:
		_look(Lens.TILT,state.side)
	else:_look(Lens.FACE,plan.face)
	hub.fx("toy")

func _layer() -> void:
	var next:=scene.layer+1
	if next>=state.card.size.y:next=-1
	scene.layer=next
	scene.refresh(state,false)
	scene.orbit(Lens.TOP if next>=0 else Lens.TILT,state.side,hub.motion)
	_layout()
	hub.fx("page")
	if next>=0:_cue("layer",next==0)
	else:_standard()

func count_at(p:Vector2) -> void:
	var index:=scene.count_pick(p)
	if index<0:
		_layer()
		return
	var added:bool=index not in state.paired
	if not state.pair_block(index):
		_cue("over")
		return
	_record("pop" if added else "tidy",-1,false)
	if added:
		if not scene.count_positions.has(index):scene.count_positions[index]=p
		_spark(p)

func _award() -> void:
	if state.card.mode==C.COUNT and scene.layer>=0:
		# 合起各层，让孩子看到刚才用珠子数完的整座小楼。
		scene.layer=-1
		scene.refresh(state,false)
		scene.orbit(Lens.TILT,state.side,hub.motion)
	var known:=store.honored(world)
	state.done=true
	finished=true
	store.modified()
	guide={}
	guide_left=0
	_layout()
	var cue:="packed" if state.card.split else "built"
	match state.card.mode:
		C.SHADOW:
			if Guide.other_shadow(state.card,state.stack):cue="prints"
			elif state.card.plans.size()==1:cue="match"
		C.COUNT:cue="counted"
		C.TURN:cue="match"
	_cue(cue,true,0)
	_spark(Vector2(1055,297))
	hub.cheer()
	if not known:
		# 完成反馈留在工地。如果记录暂时没写下，等下一次成功保存再发地图徽章。
		badge_pending=true
		try_preserve()

func _record(effect:String,hot:int=-1,geometry:bool=true) -> void:
	store.modified()
	hub.fx(effect)
	finished=false
	if geometry:scene.refresh(state,hub.motion,hot)
	if tool!=Layout.BIN and state.touchable() and state.stock.get(tool,0)<=0:_start_tool()
	_layout()
	if page==Layout.SITE and state.card.mode in [C.COPY,C.SHADOW] and state.correct():_award()
	else:_standard()

func _check() -> void:
	if state.correct():
		if state.card.mode==C.TURN and scene.lens.mode!=Lens.FACE:
			scene.orbit(Lens.FACE,state.side,hub.motion)
			_layout()
		_award()
		return
	hub.fx("soft")
	match state.card.mode:
		C.COUNT:_cue("short" if state.beads<state.card.request else "over")
		C.TURN:_cue("closer")
		_:
			var step:Dictionary=state.advice()
			_cue("less" if step.action=="take" else "test")
	_guide(false)

func mistake(reason:String,p:Vector2) -> void:
	if reason=="same":return
	# 只让手上那件回弹，工地上的原物直到合法松手才会改变。
	if hands.drag and hub.motion and hands.carry>=0 and hands.carry!=Layout.BIN:
		var kind:=hands.carry
		var color:int=hue if page==Layout.FREE else (state.stack.size()+world)%6
		var part:=B.make(kind,0,0,0,turns[kind],color)
		var home:=controls.at("tool/"+str(kind))
		if hands.source>=0:
			var original:Array=state.stack[hands.source]
			part[4]=original[4]
			part[5]=original[5]
			home=hands.origin
		rebound={"part":part,"start":p-Vector2(0,37),"home":home,"life":RETURN_TIME}
	nudge=p
	nudge_time=.47
	hub.fx("soft")
	_cue(reason)
	if page==Layout.SITE:_guide(false)

func drop(piece:Array,index:int,p:Vector2) -> void:
	if piece.is_empty():
		mistake("edge",p)
		return
	var reason:String=state.put(piece,index)
	if reason!="":
		mistake(reason,p)
		return
	if index<0:tool=piece[0]
	_record("block",state.stack.size()-1)
	_spark(scene.lens.aim(piece))

func take(index:int,p:Vector2) -> void:
	var reason:String=state.take(index)
	if reason!="":
		mistake(reason,p)
		return
	_record("tidy")

func _reset(key:String) -> void:
	if state.card.mode==C.TURN:
		state.set_side(state.card.start_face)
		scene.orbit(Lens.FACE,state.side,hub.motion)
		_record("toy",-1,false)
		return
	if state.empty():return
	if not _confirm(key,"reset"):return
	if state.reset():
		scene.layer=-1
		turns.fill(0)
		_start_tool()
		_record("tidy")

func _warn(force:bool=false) -> void:
	if warned and not force:return
	warned=true
	hub.note("新版作品会保留" if store.read_only else "作品尚未保存，请留些空间")

func _grant_saved() -> void:
	if not badge_pending or store.dirty or store.discarded:return
	badge_pending=false
	hub.exhibit()

func try_preserve() -> bool:
	var ok:=store.save()
	if not ok:_warn(true)
	else:
		warned=false
		_grant_saved()
	return ok

func abandon_changes() -> void:
	badge_pending=false
	store.discarded=true

func _showcase(key:String="shelf") -> void:
	if page not in [Layout.ALBUM,Layout.VIEW]:previous_page=page
	_cancel()
	scene.settle()
	page=Layout.ALBUM
	_layout()
	_cue(key,true,0)
	hub.fx("page")

func _display(slot:int) -> void:
	if store.shelf[slot].is_empty():
		_cue("no_art" if store.count()==0 else "show")
		return
	_cancel()
	display_id=slot
	shelf_page=floori(slot/float(Layout.SLOT_COUNT))
	var exhibit:Dictionary=store.shelf[slot]
	state=State.new(C.draft(exhibit.world))
	state.bring(exhibit.stack)
	state.set_side(exhibit.side)
	page=Layout.VIEW
	finished=false
	scene.load_site(state,Lens.TILT)
	_layout()
	_cue("angle")
	hub.fx("page")

func _browse(step:int) -> void:
	for i in range(1,store.CAPACITY+1):
		var pos:=posmod(display_id+step*i,store.CAPACITY)
		if not store.shelf[pos].is_empty():
			_display(pos)
			return

func _save_shelf(previous:Dictionary) -> bool:
	if try_preserve():return true
	store.undo_shelf(previous)
	_layout()
	_standard()
	hub.fx("soft")
	return false

func _pin() -> void:
	var before:=store.shelf_checkpoint()
	var result:=store.put_on_shelf(state)
	if result.key=="saved" and not _save_shelf(before):return
	display_id=result.slot
	if result.slot>=0:shelf_page=floori(result.slot/float(Layout.SLOT_COUNT))
	if result.key=="no_art":_cue(result.key)
	else:
		if result.key=="saved":hub.cheer()
		_showcase(result.key)

func _bring() -> void:
	var work=store.room(world,C.DRAFT)
	if not work.empty() and not _confirm("bring","replace"):return
	var changed:bool=work.bring(state.stack)
	if changed or work.side!=state.side:store.modified()
	work.set_side(state.side)
	_site(C.DRAFT,false)
	hub.fx("block")
	_cue("copy")

func _hide() -> void:
	if not _confirm("hide","hide"):return
	var before:=store.shelf_checkpoint()
	if store.hide_piece(display_id) and _save_shelf(before):
		display_id=-1
		_showcase()

func _guide(speak:bool) -> void:
	var cue:="drop"
	var key:=""
	var target:=Vector2.ZERO
	var step:Dictionary={}
	if page==Layout.ALBUM:
		cue="shelf"
		for i in Layout.SLOT_COUNT:
			var slot:=shelf_page*Layout.SLOT_COUNT+i
			if not store.shelf[slot].is_empty():
				key="display/"+str(slot)
				break
		if key=="":key="album_back"
	elif page==Layout.VIEW:
		cue="angle"
		key="turn_right"
	elif page==Layout.FREE:
		if state.stack.is_empty():
			cue="drop"
			key="tool/0"
			target=scene.lens.project(Vector3(1.5,0,1.5))
		else:
			cue="show"
			key="save"
	elif finished:
		cue="next"
		key="advance"
	else:
		step=state.advice()
		match step.action:
			"place":
				var p:Array=step.piece
				var kind:int=p[0]
				key="tool/"+str(kind)
				if tool!=kind:cue="part"
				elif turns[kind]!=p[4]:
					key="spin"
					cue="spin"
				else:
					if scene.lens.mode==Lens.FACE:_look(Lens.TILT,state.side,false)
					target=scene.lens.aim(p)
					cue="place"
			"take":
				if scene.lens.mode==Lens.FACE:_look(Lens.TILT,state.side,false)
				key="tool/"+str(Layout.BIN)
				cue="take"
				var piece:Array=state.stack[step.index]
				var pos:=scene.lens.take_aim(piece)
				if scene.lens.pick(pos,state.stack,state.cells)!=step.index:
					_look(Lens.TOP,state.side,false)
					pos=scene.lens.take_aim(piece)
				target=pos
			"turn":
				cue="angle"
				key="turn_right" if step.dir==1 else "turn_left"
			"plus","minus":
				if state.beads==0 and scene.layer<0 and state.card.stage>0:
					key="layer"
					cue="layer"
				else:
					cue="chip"
					key=step.action
			"check":
				cue="check"
				key="check"
	guide={"key":key,"step":step,"to":target}
	guide_left=4.6 if speak else 3.2
	if speak:_cue(cue,true,guide_left)

func hint() -> void:
	_cancel()
	scene.settle()
	_guide(true)

func _change_tool(id:int) -> void:
	if id!=Layout.BIN and state.stock.get(id,0)<=0:
		_cue("empty")
		_guide(false)
		return
	tool=id
	if scene.lens.mode==Lens.FACE:_look(Lens.TILT,state.side,false)
	_layout()
	hub.fx("tap")
	if id==Layout.BIN:_cue("take")
	elif page==Layout.SITE and not finished:
		var step:Dictionary=state.advice()
		if step.action=="place" and step.piece[0]==id and step.piece[4]!=turns[id]:
			_guide(false)
			_cue("spin")
		else:_standard()
	# 按引导先点工具再点工地时，第二次落指也要享有与拖放相同的宽容范围。
	if hands.assist.get("key","")=="tool/"+str(id):_guide(false)

func _spin() -> void:
	if tool==Layout.BIN:return
	turns[tool]=posmod(turns[tool]+1,B.TURNS[tool])
	hub.fx("toy")
	_layout()
	_standard()

func act(key:String) -> void:
	var action:=key.get_slice("/",0)
	var i:=int(key.get_slice("/",1)) if key.contains("/") else 0
	match action:
		"tool":_change_tool(i)
		"paint":
			hue=i
			# 刚用篮子拿回积木后再选颜色，接下来的点击意图是继续搭建。
			if tool==Layout.BIN:
				_start_tool()
				_layout()
			hub.fx("tap")
		"turn_left","turn_right","turn_more":_turn(-1 if action=="turn_left" else 1)
		"look":_look(Lens.FACE if scene.lens.mode==Lens.TILT else Lens.TILT,state.side)
		"overhead":_look(Lens.TILT if scene.lens.mode==Lens.TOP else Lens.TOP,state.side)
		"layer":_layer()
		"spin":_spin()
		"plan":_plan(i)
		"model","title","mascot":hint()
		"tray":_cue("chip")
		"plus","minus":
			if state.adjust(1 if action=="plus" else -1):_record("pop" if action=="plus" else "tidy",-1,false)
		"undo","redo":
			if state.reverse(action=="redo"):
				if not state.stock.is_empty() and tool!=Layout.BIN and state.stock.get(tool,0)<=0:_start_tool()
				_record("tidy" if action=="undo" else "block",-1,state.card.mode!=C.COUNT)
		"reset","again":_reset(action)
		"check":_check()
		"prev","next","advance":
			if action=="advance" and state.card.stage==C.TASKS-1:
				hub.exit_game()
				return
			_site(posmod(state.card.stage+(-1 if action=="prev" else 1),C.TASKS))
			hub.fx("page")
		"home":
			_site(store.position[world] if page==Layout.FREE else C.DRAFT)
			hub.fx("page")
		"album","to_album":_showcase()
		"save","star":_pin()
		"display":_display(i)
		"hide":_hide()
		"bring":_bring()
		"prior_item","next_item":_browse(-1 if action=="prior_item" else 1)
		"prev_page","next_page":
			shelf_page=posmod(shelf_page+(-1 if action=="prev_page" else 1),floori(store.CAPACITY/float(Layout.SLOT_COUNT)))
			_layout()
			hub.fx("page")
		"restore":
			var before:=store.shelf_checkpoint()
			if store.show_again() and _save_shelf(before):
				hub.fx("block")
				_layout()
				_cue("saved")
		"album_back":back()

func touch(kind:String,p:Vector2) -> void:
	if active:hands.touch(self,kind,p)

func tick(dt:float) -> void:
	if not active:return
	art.motion=hub.motion
	if art.motion:art.time+=dt
	if not store.tick(dt):_warn()
	elif not store.dirty:
		warned=false
		_grant_saved()
	hands.tick(self,dt)
	nudge_time=maxf(0,nudge_time-dt)
	if not rebound.is_empty():
		rebound.life-=dt
		if not hub.motion or rebound.life<=0:rebound={}
	if page!=Layout.ALBUM:scene.tick(dt,hub.motion)
	if message_left>0:
		message_left-=dt
		if message_left<=0:_standard()
	if ask_left>0:
		ask_left-=dt
		if ask_left<=0:
			ask=""
			_standard()
	if guide_left>0:
		guide_left-=dt
		if guide_left<=0:guide={}
	if page==Layout.SITE and hands.down=="" and not finished and ask=="":
		idle+=dt
		if idle>=9.0:
			# 让孩子安静地看平视图。自动提示只点亮回到工地的按键，不强制转动相机。
			if scene.lens.mode==Lens.FACE and state.touchable():
				guide={"key":"look","step":{},"to":Vector2.ZERO}
				guide_left=3.2
			else:_guide(false)
			idle=-2.0

func _draw() -> void:
	if not active or art==null:return
	paint.backdrop(self)
	if page!=Layout.ALBUM:scene.draw(self)
	paint.draw(self)

func suspend() -> void:
	var was_asking:=ask!=""
	_cancel()
	scene.settle()
	if was_asking:_standard()
	try_preserve()

func back() -> bool:
	if ask!="":
		_cancel()
		_standard()
		return true
	_cancel()
	if page==Layout.VIEW:
		_showcase()
		return true
	if page==Layout.ALBUM:
		_site(C.DRAFT if previous_page==Layout.FREE else store.position[world],false)
		return true
	if page==Layout.FREE:
		_site(store.position[world],false)
		return true
	return false

func leave() -> void:
	if not active:return
	active=false
	hands.cancel()
	try_preserve()
	scene.release()
