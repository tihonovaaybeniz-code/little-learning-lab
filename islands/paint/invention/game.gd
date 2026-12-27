extends "res://common/inventions/bench.gd"
## 万花镜只在动作落定时交出作品。转动预览、欣赏花开和翻看收藏都不会悄悄修改画纸。
const Lines := preload("res://paint/invention/lines.gd")
const Layout := preload("res://paint/invention/layout.gd")
const Folio := preload("res://paint/invention/folio.gd")
const Hand := preload("res://paint/invention/hand.gd")
const Board := preload("res://paint/invention/board.gd")
const Stage := preload("res://paint/invention/stage.gd")
const Guide := preload("res://paint/invention/guide.gd")
const DURATION := 4.8
const RIPPLE := 0.56

var book := Folio.new()
var hand := Hand.new()
var page := "edit"
var viewing := 0
var cue := ""
var cue_time := 0.0
var loop_time := DURATION
var playing := false
var extra := 0.0
var twinkle := 0.0
var tip := "start"
var _under:Board
var _view:Stage
var _overlay:Guide
var _hint_index := 0
var _spoken := {}
var _quiet := 0.0
var _idle := 0.0
var _motion := false
var _swing := Vector2.ZERO
var _swing_left := 0.0
var _last_click := -1
var _visited := {}

func begin_play(draft:Dictionary) -> void:
	if not draft.is_empty() and not book.restore(draft):protect_draft()
	_motion=hub.motion
	_mount()
	if temporary_only:
		_teach("temporary",Lines.GUIDE.temporary,"first")
	elif book.current().marks.is_empty():
		_teach("start",Lines.OPEN[book.active],"first")
	else:
		_teach("resume",Lines.GUIDE.resume,"open")
	_refresh()

func _mount() -> void:
	if DisplayServer.get_name()=="headless":return
	_under=Board.new()
	add_child(_under)
	_view=Stage.new()
	add_child(_view)
	_view.mount()
	_overlay=Guide.new()
	add_child(_overlay)

func _refresh() -> void:
	if _view==null:return
	_under.refresh()
	_view.refresh()
	_overlay.queue_redraw()

func _panels() -> void:
	if _overlay!=null:_overlay.queue_redraw()

func visible_sheet() -> Dictionary:
	return book.kept[viewing] if page=="archive" else book.current()

func mirror_count() -> int:
	if hand.armed and hand.tag=="dial":return hand.folded_count()
	return visible_sheet().petals

func spin_progress() -> float:
	if hand.tag=="spin" and hand.moving:return 1.0
	return clampf(loop_time/1.65,0.0,1.0)

func turn() -> float:
	if hand.armed and hand.tag in ["tube","spin"] and hand.moving:return hand.turned()
	var angle:float=visible_sheet().angle
	if page in ["bloom","archive","ask"]:
		return angle+extra+32.0*pow(sin(PI*loop_time/DURATION),2.0)
	if _swing_left>0:
		return angle+_swing.x*pow(_swing_left,3.0)
	return angle

func dial_position() -> float:
	if hand.armed and hand.tag=="dial" and hand.moving:return hand.first+hand.delta
	var unit:=float(Layout.PETALS.find(book.current().petals))
	return unit+_swing.y*pow(_swing_left,3.0)

func selected() -> String:
	return hand.tag if hand.armed and not hand.from_tray else ""

func _speak(line:String,force:bool=true) -> void:
	if hub==null or line.is_empty() or not hub.user.pref.voice:return
	if not force and (hub.speaking() or _quiet>0.0):return
	hub.say(line)
	_quiet=1.6

func _discover(key:String,line:String) -> void:
	if _spoken.has(key) or hub.speaking() or _quiet>0.0 or not hub.user.pref.voice:return
	_spoken[key]=true
	_speak(line,false)

func _teach(key:String,line:String="",target:String="",force:bool=true) -> void:
	tip=key
	var prefix:String=Lines.NAMES[viewing if page=="archive" else book.active]
	if page=="book":prefix="灵感簿"
	elif page=="ask":prefix="收藏"
	if temporary_only:prefix="试画"
	hub.prompt(prefix+" · "+Lines.TIPS[key])
	cue=target
	cue_time=5.2 if not target.is_empty() else 0.0
	if not line.is_empty():_speak(line,force)
	_panels()

func _save() -> bool:
	if temporary_only:return false
	return keep_draft(book.snapshot())

func _after_change() -> void:
	_save()
	_hint_index=0

func _focus(mark:String) -> void:
	match mark:
		"first":_teach("start",Lines.OPEN[book.active],"first")
		"idea":_teach("place" if book.active in [1,2] else "draw",Lines.IDEA[book.active],"idea")
		"move":_teach("move",Lines.GUIDE.move,"move")
		"tube":_teach("turn",Lines.GUIDE.turn,"tube")
		"dial":_teach("petals",Lines.GUIDE.petals,"dial")
		"lamp":_teach("lamp",Lines.GUIDE.lamp,"lamp")
		"open":_teach("show",Lines.GUIDE.show,"open")
		"full":_teach("full",Lines.GUIDE.full,"undo")

func hint() -> void:
	if hub==null:return
	match page:
		"book":_teach("book",Lines.GUIDE.book,"page"+str(book.active))
		"ask":_teach("replace",Lines.GUIDE.replace)
		"archive":_teach("archived",Lines.GUIDE.archive,"spin")
		"bloom":
			if temporary_only:_teach("temporary",Lines.GUIDE.temporary,"spin")
			elif _motion:_teach("bloom",Lines.GUIDE.bloom,"save")
			else:_teach("still",Lines.GUIDE.still,"spin")
		"edit":
			if book.full():_focus("full")
			elif book.current().marks.is_empty():
				if _hint_index%2==0 and book.current().tool==Folio.START[book.active][0]:
					_focus("first")
				else:
					var is_brush:bool=book.current().tool<2
					_teach("draw" if is_brush else "place",Lines.TOOL[book.current().tool],"draw" if is_brush else "first")
			else:
				var choices:=["idea","dial","tube","lamp","open"]
				if book.current().tool>=2 and _can_move():choices.push_front("move")
				_focus(choices[_hint_index%choices.size()])
	_hint_index+=1

func _can_move() -> bool:
	var data:=book.current()
	for item in data.marks:
		if item.tool==data.tool:return true
	return false

func _pick_tool(i:int) -> void:
	if book.setting("tool",i):_after_change()
	hub.fx("tap")
	_teach("place" if i>=2 else "draw",Lines.TOOL[i],"first" if i>=2 else "draw")

func _paint() -> void:
	if not hand.valid_ink():
		if hand.limited:_focus("full")
		elif hand.picked>=0 and hand.armed and not hand.moving:
			if hand.hue!=book.current().hue:
				var path:PackedVector2Array=book.current().marks[hand.picked].path
				if book.put(hand.tool,book.current().hue,path,hand.picked):
					_after_change()
					hub.fx("stamp")
			_teach("move",Lines.GUIDE.move,"move",false)
		return
	var mark:=hand.wet
	var points:=Hand.simplify(mark.path)
	if not book.put(mark.tool,mark.hue,points,hand.picked):
		if hand.picked<0:_focus("full")
		return
	_after_change()
	var stamp:bool=mark.tool>=2
	hub.fx("stamp" if stamp else ("bubble" if points.size()==1 else "brush"))
	if _motion:twinkle=RIPPLE
	if hand.limited or book.full():
		_focus("full")
		return
	var amount:int=book.current().marks.size()
	if amount==1 and book.active!=0:
		_teach("place" if book.active!=3 else "draw",Lines.IDEA[book.active],"idea",false)
	elif amount==1 and points.size()==1 and points[0].length()<=24:
		# 位于正中心的点和所有倒影重合。先邀请孩子到花心旁落笔，变化会更清楚。
		_teach("center","","first")
	elif amount==1:
		_teach("petals","","dial")
	elif amount==2 and book.active==1 and mark.tool==3:
		_teach("place",Lines.TOOL[2],"dew",false)
	elif amount==2:
		_teach("turn","","tube")
	else:
		_teach("resume")
	if hand.picked>=0:return
	if points.size()>1:_discover("line",Lines.HEART.line)
	elif points[0].length()<=13:_discover("center",Lines.HEART.center)
	elif points[0].length()>35:
		if stamp:_discover("place",Lines.HEART.place)
		else:_discover("dot",Lines.HEART.dot)

func _turn_tube() -> void:
	var result:=posmod(roundi(hand.turned(true)),360)
	if not book.setting("angle",result):return
	if not hand.moving:_ease(-15.0,0.0)
	_after_change()
	hub.fx("roll")
	_teach("resume")
	_discover("turn",Lines.HEART.turn)

func _turn_dial() -> void:
	var petals:=hand.folded_count(true)
	var index:=hand.index_now(true)
	var offset:=hand.first+hand.delta-float(index)
	if not hand.moving:offset=-1.0
	_ease(0.0,wrapf(offset,-2.5,2.5))
	if not book.setting("petals",petals):return
	_after_change()
	hub.fx("snap")
	_teach("turn",Lines.PETAL[index],"tube")

func _ease(angle:float,units:float) -> void:
	if not _motion:return
	_swing=Vector2(angle,units)
	_swing_left=1.0

func _lamp() -> void:
	var i:int=(book.current().light+1)%3
	book.setting("light",i)
	_after_change()
	hub.fx("pop")
	_teach("resume" if not book.current().marks.is_empty() else "touch",Lines.LIGHT[i])

func _step(redo:bool) -> void:
	if not book.rewind(redo):
		hub.fx("soft")
		if book.current().marks.is_empty():_teach("empty",Lines.GUIDE.empty,"first",false)
		else:_teach("resume")
		return
	_after_change()
	hub.fx("paper" if redo else "erase")
	_teach("undo" if redo else "redo",Lines.GUIDE.redo if redo else Lines.GUIDE.undo,"undo" if redo else "redo",false)

func _mode(next:String) -> void:
	page=next
	playing=false
	loop_time=DURATION
	extra=0.0
	_hint_index=0
	_swing_left=0.0
	twinkle=0.0
	_idle=0.0
	cue=""
	cue_time=0.0

func _album() -> void:
	_mode("book")
	hub.fx("book")
	_teach("book",Lines.GUIDE.book,"page"+str(book.active))

func _editor(index:int) -> void:
	_mode("edit")
	hub.fx("page")
	if index!=book.active:
		book.choose(index)
		_save()
	if book.current().marks.is_empty():
		if book.current().tool==Folio.START[index][0]:_focus("first")
		else:_pick_tool(book.current().tool)
	else:_teach("resume",Lines.GUIDE.resume,"open",false)

func _display(index:int=-1) -> void:
	if index>=0:
		if book.kept[index].is_empty():
			hub.fx("soft")
			_teach("book",Lines.GUIDE.book,"page"+str(index),false)
			return
		viewing=index
		_mode("archive")
		_teach("archived",Lines.GUIDE.archive,"spin")
	else:
		if book.current().marks.is_empty():
			_teach("empty",Lines.GUIDE.empty,"first")
			return
		_mode("bloom")
		if temporary_only:_teach("temporary",Lines.GUIDE.temporary)
		elif _motion:_teach("bloom",Lines.HEART.open)
		else:_teach("still",Lines.GUIDE.still,"spin")
	hub.fx("wing" if _motion else "pop")
	loop_time=0.0 if _motion else DURATION
	playing=_motion

func _browse(direction:int) -> void:
	var options:=book.archived()
	if options.size()<2:return
	var at:=posmod(options.find(viewing)+direction,options.size())
	_display(options[at])

func _spin() -> void:
	# 欣赏时的旋转只作用于这一场演出，返回后画纸和收藏都保持原朝向。
	if hand.moving:
		extra=wrapf(hand.turned()-float(visible_sheet().angle),-180.0,180.0)
		loop_time=DURATION
		playing=false
		hub.fx("roll")
	else:_play()

func _play() -> void:
	if not _motion:
		extra=wrapf(extra+15.0,-180.0,180.0)
		hub.fx("snap")
		return
	if not playing and loop_time>=DURATION:loop_time=0.0
	playing=not playing
	hub.fx("tap")

func _collect(confirm:bool=false) -> void:
	if temporary_only:
		_teach("temporary",Lines.GUIDE.temporary)
		return
	if not confirm and not book.kept[book.active].is_empty() and not book.remembered():
		_mode("ask")
		_teach("replace",Lines.GUIDE.replace)
		return
	if confirm:_mode("bloom")
	book.collect()
	if _save():
		hub.fx("yes")
		if _motion:hub.spark(Layout.SHOW.save.get_center())
		_teach("kept",Lines.HEART.kept)
	else:_teach("retry",Lines.GUIDE.retry,"save")

func _fresh() -> void:
	if temporary_only:
		_teach("temporary",Lines.GUIDE.temporary)
		return
	if not book.remembered():
		_teach("first",Lines.GUIDE.save_first,"save")
		return
	if not try_preserve():
		_teach("retry",Lines.GUIDE.retry,"save")
		return
	if not book.fresh():return
	_after_change()
	_mode("edit")
	hub.fx("paper")
	_teach("start",Lines.HEART.fresh,"first")

func _action() -> void:
	var target:=hand.tag
	if target=="draw" or hand.from_tray:_paint()
	elif target.begins_with("tool"):_pick_tool(Layout.index(target))
	elif target.begins_with("hue"):
		if book.setting("hue",Layout.index(target)):_after_change()
		hub.fx("paint")
		_teach("touch" if book.current().tool<2 else "place")
	elif target.begins_with("page"):_editor(Layout.index(target))
	elif target.begins_with("kept"):_display(Layout.index(target))
	else:
		match target:
			"tube":_turn_tube()
			"dial":_turn_dial()
			"lamp":_lamp()
			"undo","redo":_step(target=="redo")
			"book":_album()
			"close":_editor(book.active)
			"open":_display()
			"play":_play()
			"spin":_spin()
			"return":
				if page=="archive":_album()
				else:_editor(book.active)
			"save":_collect()
			"replace":_collect(true)
			"stay":
				_mode("bloom")
				_teach("bloom")
			"fresh":_fresh()
			"prev":_browse(-1)
			"next":_browse(1)

func _cancel_touch() -> void:
	hand.reset()
	_refresh()

func touch(kind:String,p:Vector2) -> void:
	if hub==null:return
	_synchronise_motion()
	if kind=="cancel" or not p.is_finite():
		_cancel_touch()
		return
	if kind=="down":
		if not hand.tag.is_empty():return
		var target:=Layout.hit(page,p,book.archived().size()>1)
		if target.is_empty():return
		_swing_left=0.0
		twinkle=0.0
		cue=""
		cue_time=0.0
		_idle=0.0
		hand.begin(target,p,book,turn())
		_last_click=mirror_count()
		_refresh()
		return
	if kind not in ["move","up"] or hand.tag.is_empty():return
	hand.follow(p,page,book,kind=="up")
	if kind=="up":
		if hand.armed:_action()
		hand.reset()
	elif hand.armed and hand.tag=="dial" and _last_click!=mirror_count():
		_last_click=mirror_count()
		hub.fx("block")
	_refresh()

func _synchronise_motion() -> void:
	if _motion==hub.motion:return
	_motion=hub.motion
	if not _motion:
		_swing_left=0.0
		twinkle=0.0
		playing=false
		loop_time=DURATION
		if page=="bloom" and not temporary_only:_teach("still","","spin")
	_refresh()

func tick(dt:float) -> void:
	if hub==null or not is_finite(dt) or dt<0.0:return
	_synchronise_motion()
	_quiet=maxf(0.0,_quiet-dt)
	var redraw:=false
	if playing and _motion and hand.tag.is_empty():
		loop_time=minf(DURATION,loop_time+dt)
		if loop_time>=DURATION:
			playing=false
			if page=="bloom" and not temporary_only:
				if book.remembered() and not invention_log.dirty:_teach("kept")
				else:_teach("bloom","","save")
		redraw=true
	if _swing_left>0.0 or twinkle>0.0:
		_swing_left=maxf(0.0,_swing_left-dt/0.25)
		twinkle=maxf(0.0,twinkle-dt)
		redraw=true
	if cue_time>0.0:
		cue_time=maxf(0.0,cue_time-dt)
		if cue_time<=0.0:cue=""
		if _motion or cue.is_empty():_panels()
	if page=="edit" and hand.tag.is_empty() and cue.is_empty():
		_idle+=dt
		if _idle>=8.5:
			_idle=0.0
			_visited[book.active]=true
			if book.current().marks.is_empty():_teach("touch","","first")
			elif book.full():_teach("full","","undo")
			else:_teach("turn","","tube")
	if redraw:_refresh()
	if _view!=null:_view.tick(dt)

func back() -> bool:
	if not hand.tag.is_empty():
		_cancel_touch()
		return true
	match page:
		"book","bloom":_editor(book.active)
		"archive":_album()
		"ask":
			_mode("bloom")
			_teach("bloom")
		_:return false
	_refresh()
	return true

func pause_play() -> void:
	_cancel_touch()
	if _view!=null:_view.pause()

func close_play() -> void:
	hand.reset()
	if _view!=null:_view.pause()
	_view=null
	_overlay=null
	_under=null

func diagnostic() -> String:
	var data:=visible_sheet()
	var slot:int=viewing if page=="archive" else book.active
	return "mirror_%s_s%d_p%d_m%d_a%d_l%d_k%d"%[page,slot,data.petals,data.marks.size(),data.angle,data.light,book.archived().size()]
