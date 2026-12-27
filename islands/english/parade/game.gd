extends RefCounted
## 听令秀。先试口令，再点任意玩具或一起演。示范、重听、排练与正式节目用同一个动作时钟。
const Lines=preload("res://english/parade/lines.gd")
const Book=preload("res://english/parade/book.gd")
const Hand=preload("res://english/parade/hand.gd")
const Dance=preload("res://english/parade/dance.gd")
const View=preload("res://english/parade/view.gd")
const DURATION:=1.72
var host
var book:=Book.new()
var hand:=Hand.new()
var view:=View.new()
var mode:="ready"
var verb:="jump"
var seat:=0
var cursor:=-1
var part:=0
var active:=false
var clock:=0.0
var cue:=""
var preview:=""
var _preview_actor:=-1
var _solo:=0
var _prior:=""
var _age:=0.0
var _line_time:=0.0
var _motion:=true
var _resume:=""
var _help_count:=0
var _edit_tip:=false

func setup(controller,draft:Dictionary) -> void:
	host=controller
	book.open(host.district,draft)
	_motion=host.hub.motion
	_first()
	_title()
	if book.source=="safe":
		host.hub.note("先在这里试演，原节目会保留")
		_speak([Lines.TEMP,Lines.key(verb)])
	elif not book.beats.is_empty():
		cue="play"
		_speak([Lines.RETURN])
	else:
		cue="actor"
		_speak([Lines.INTRO,Lines.key(verb)])

func _first() -> void:
	var first:Array=Lines.DEMOS[book.district][0]
	verb=first[0]
	seat=first[1]
	_solo=seat
	part=0
	cursor=-1

func showing() -> bool:
	return mode=="play" or mode=="demo"

func rows() -> Array:
	return Lines.DEMOS[book.district] if mode=="demo" or _resume=="demo" else book.beats

func _speak(keys:Array) -> void:
	if not host.hub.voice_enabled():return
	if keys.size()==1:host.hub.say(keys[0])
	else:host.hub.sequence(keys)

func _title() -> void:
	var text:="点玩具来接招"
	if mode=="paused":text="点继续，接着演"
	elif mode=="demo":text="玩具示范中"
	elif mode=="play":text="我的节目"
	elif mode=="done":text="再演一遍吧"
	elif book.source=="safe":text="这次先试演"
	elif book.full():text="点开演，或拖到小卡换一招"
	elif mode=="ready" and cue!="actor" and book.source=="load" and not book.beats.is_empty():text="点开演，看我的节目"
	elif mode=="try":text="喜欢这招就点玩具"
	elif not book.beats.is_empty():text="再选一招，或点开演"
	host.hub.prompt("听令秀 · "+text)

func _clear_preview() -> void:
	if _preview_actor<0:return
	host.reset_pose()
	_preview_actor=-1
	preview=""

func _preview_drop() -> void:
	if showing() or mode=="paused":return
	var actor:=hand.dest if hand.drop in ["give","assign"] else -1
	if actor==_preview_actor:return
	_clear_preview()
	if actor<0:return
	# 滑过不同演员时先让玩具定姿，手指移开即归位。只在真正松手后发声并编入。
	_clear_action()
	_preview_actor=actor
	var card:=hand.key=="card"
	preview=book.beats[hand.index][0] if card else book.verbs[hand.index]
	var prev:=hand.index-1 if card else book.beats.size()-1
	var prior:String=book.beats[prev][0] if prev>=0 else ""
	Dance.perform(host,preview,actor,0,true,prior)

func _clear_action() -> void:
	_clear_preview()
	if active:host.reset_pose()
	if host.hub.speaking():host.hub.sequence([])
	active=false
	part=0
	cue=""
	_age=0
	_line_time=0

func _standby(next:String="ready") -> void:
	_clear_action()
	mode=next
	cursor=-1
	_resume=""
	_title()

func _begin(next:String,action:String,actor:int,index:int=-1) -> void:
	_clear_action()
	mode=next
	_resume=""
	_motion=host.hub.motion
	verb=action
	seat=actor
	cursor=index
	if seat!=Lines.ALL:_solo=seat
	var cards:=rows()
	var before:=cursor-1 if cursor>=0 else cards.size()-1
	_prior=cards[before][0] if before>=0 else ""
	active=true
	_speak([Lines.key(verb)])
	host.hub.fx("snap" if mode in ["add","edit"] else ("soft" if mode=="try" else "tap"))
	Dance.perform(host,verb,seat,0,not _motion,_prior)
	_title()

func _screen(next:String,index:int) -> void:
	var reel:Array=Lines.DEMOS[book.district] if next=="demo" else book.beats
	var step:Array=reel[index]
	_begin(next,step[0],step[1],index)

func _finish() -> void:
	# 演出中即使语音很短或完全关闭，也为每一招保留独立的动作和接话时间。
	if showing() and cursor+1<rows().size():
		_screen(mode,cursor+1)
		return
	active=false
	host.reset_pose()
	if mode=="demo":
		_first()
		mode="ready"
		cue="actor" if not book.full() else "play"
		_speak([Lines.MINE,Lines.key(verb)] if not book.full() else [Lines.FULL])
	elif mode=="play":
		mode="done"
		cue="play"
		_speak([Lines.BOW])
	elif mode=="add" and book.full():
		cue="play"
		_speak([Lines.FULL])
	elif mode=="try":
		cue="card" if book.full() else "actor"
		if book.full() and not _edit_tip:
			_edit_tip=true
			_speak([Lines.EDIT])
	_title()

func tick(dt:float) -> void:
	if not is_finite(dt) or dt<=0:return
	# 后台恢复带来的大步长不能跳过当前孩子还没看到的一拍。
	var delta:=minf(dt,.2)
	clock+=delta
	var changed:bool=_motion!=host.hub.motion
	_motion=host.hub.motion
	if not active:return
	_age+=delta
	_line_time+=delta
	if changed or (_motion and _age-delta<DURATION):
		Dance.perform(host,verb,seat,clampf(_age/DURATION,0,1),not _motion,_prior)
	# 先听完整口令，再接单复数的整句。离线语音缺失或意外卡住也可继续看图和动作。
	if host.hub.voice_enabled() and host.hub.speaking():
		if _line_time<4.5:return
		host.hub.sequence([])
	if part==0 and mode!="try":
		if _age<.66:return
		part=2 if seat==Lines.ALL else 1
		_line_time=0
		_speak([Lines.key(verb,part)])
		return
	if _age>=DURATION and _line_time>=1.12 and hand.key.is_empty():_finish()

func _remember(changed:bool) -> void:
	if not changed:return
	_help_count=0
	if not book.full():_edit_tip=false
	if book.source!="safe":host.remember(book.record())
	else:host.hub.note("这次先试演，原节目会保留")

func _give(action:String,actor:int) -> void:
	if book.full():
		# 满五招仍能自由试演，绝不悄悄顶掉最早的一张。
		_begin("try",action,actor)
		return
	_remember(book.add(action,actor))
	_screen("add",book.beats.size()-1)
	if _motion:host.hub.spark(Hand.card(cursor).get_center())

func _edit(index:int,changed:bool) -> void:
	_remember(changed)
	_screen("edit" if changed else "spot",index)
	if changed and _motion:host.hub.spark(Hand.card(index).get_center())

func _undo() -> void:
	if book.beats.is_empty():return
	_remember(book.undo())
	_standby("undo")
	host.hub.fx("book")
	if book.beats.is_empty():_first()
	else:
		verb=book.beats[-1][0]
		seat=book.beats[-1][1]
		if seat!=Lines.ALL:_solo=seat
	_speak([Lines.key(verb)])

func _dispatch(key:String,i:int,j:int) -> void:
	match key:
		"cue":
			if cursor>=0:_screen("spot",cursor)
			else:_begin("try",verb,seat)
		"demo":
			if showing():_standby()
			else:_screen("demo",0)
		"play":
			if showing():_standby()
			elif mode=="paused":_screen(_resume,cursor)
			elif book.beats.is_empty():_begin("try",verb,_solo)
			else:_screen("play",0)
		"undo":_undo()
		"card":_screen("spot",i)
		"pad":_begin("try",book.verbs[i],_solo)
		"actor":_give(verb,i)
		"give":_give(book.verbs[i],j)
		"change":_edit(j,book.replace(j,book.verbs[i],book.beats[j][1]))
		"assign":_edit(i,book.replace(i,book.beats[i][0],j))
		"swap":_edit(j,book.swap(i,j))

func touch(kind:String,p:Vector2) -> void:
	var n:=rows().size()
	match kind:
		"cancel":
			hand.clear()
			_clear_preview()
		"down":
			_clear_preview()
			hand.down(p,n)
		"move":
			hand.update(p,n)
			_preview_drop()
		"up":
			_clear_preview()
			var event:=hand.release(p,n)
			if event.is_empty():return
			var key:String=event[0]
			# 示例临时借用节目栏。点一张可从这招重看，但不能让示例的下标写到孩子的作品。
			if showing() or mode=="paused":
				var reel:=mode if showing() else _resume
				if key=="card":_screen(reel,event[1])
				elif key=="cue":_screen(reel,cursor)
				elif key in ["play","demo"]:_dispatch(key,-1,-1)
				elif key=="pad":_begin("try",book.verbs[event[1]],_solo)
				elif key=="actor":_begin("try",verb,event[1])
				elif key=="give":_begin("try",book.verbs[event[1]],event[2])
				return
			_dispatch(key,event[1],event[2])

func hint() -> void:
	hand.clear()
	if showing():
		_screen(mode,cursor)
		return
	if mode=="paused":
		_screen(_resume,cursor)
		return
	if active:
		if cursor>=0:_screen("spot",cursor)
		else:_begin("try",verb,seat)
		return
	_standby()
	var count:=book.beats.size()
	var tip:String=[Lines.INTRO,Lines.TRY,Lines.GROUP,Lines.SPOT,Lines.SEND,Lines.FULL][count]
	var brief:String=["点玩具来接招","点下方口令试演","点一起演，大家接招","点小卡重演一招","把口令拖给玩具","点开演，看我的节目"][count]
	cue=["actor","pad","group","card","actor","play"][count]
	if _help_count%2==1:
		tip=Lines.EDIT if book.full() else Lines.DEMO
		brief="拖到小卡换一招" if book.full() else "点看示范，跟着学"
		cue="card" if book.full() else "demo"
	host.hub.prompt("听令秀 · "+brief)
	_help_count+=1
	_speak([tip,Lines.key(verb)] if cue=="actor" else [tip])

func suspend() -> void:
	hand.clear()
	if showing():_resume=mode
	_clear_action()
	mode="paused" if _resume!="" else "ready"
	if mode!="paused":cursor=-1
	cue="play" if mode=="paused" else ""
	_title()

func back() -> bool:
	if hand.key!="":
		hand.clear()
		_clear_preview()
		return true
	var was_showing:=showing() or mode=="paused"
	_standby()
	return was_showing

func changed_cast() -> void:
	# 演员名称绘制时向主控读取，保留待演站位以及中断前所在的小卡。
	suspend()

func diagnostic() -> String:
	return "en%d_%s_%d_%s_%d_%s"%[book.district,mode,book.beats.size(),verb,seat,book.source]

func draw(surface) -> void:
	view.draw(surface,self)
