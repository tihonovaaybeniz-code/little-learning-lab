extends "res://common/inventions/bench.gd"
## 彩带滑翔场只收下抬手时确定的一笔。风门、手势示范和飞行表演都不写课程进度。
const Lines := preload("res://paint/warmup/lines.gd")
const Route := preload("res://paint/warmup/route.gd")
const Layout := preload("res://paint/warmup/layout.gd")
const Book := preload("res://paint/warmup/logbook.gd")
const Page := preload("res://paint/warmup/page.gd")
const Hand := preload("res://paint/warmup/hand.gd")
const Film := preload("res://paint/warmup/film.gd")
const Stage := preload("res://paint/warmup/stage.gd")
const HINT_LENGTH := 5.6

var book := Book.new()
var hand := Hand.new()
var film := Film.new()
var mode := "fly"
var section := 0
var motion := true
var cue := ""
var cue_left := 0.0
var flash := 0.0
var bloom_at := Vector2.ZERO
var turn := 0.0
var bank := 0.0
var _view: Stage
var _candidate := {}
var _quiet := 0.0
var _idle := 0.0
var _idle_shown := false
var _hint_index := 0
var _last_free := Route.BASIC
var _seek_origin := 0.0
var _seek_running := false
var _fx_gap := 0.0

func begin_play(draft:Dictionary) -> void:
	if not draft.is_empty() and not book.restore(draft):protect_draft()
	motion=hub.motion
	if book.active>=Route.BASIC:_last_free=Route.base(book.active)
	if DisplayServer.get_name()!="headless":
		_view=Stage.new()
		add_child(_view)
		_view.mount()
	_align()
	if temporary_only:
		_message("先试着飞，离开后不保留",Lines.GUIDE.temporary,"start")
	else:_welcome()
	_redraw(true)

func _redraw(ink_changed:bool=false) -> void:
	if _view!=null:_view.refresh(ink_changed)

func current() -> Page:
	return book.current()

func visible_page() -> Page:
	return film.page if mode=="watch" else current()

func selected() -> String:
	return hand.tag if hand.armed else ""

func drawing() -> bool:
	return hand.tag=="sky" and hand.armed and hand.wet!=null

func head() -> Vector2:
	if mode=="watch":return film.at
	return hand.wet.points[-1] if drawing() else current().head()

func passed() -> int:
	if mode=="watch":return film.passed
	return hand.wet.passed if drawing() else current().passed()

func _heading() -> Vector2:
	if mode=="watch":return film.heading
	if drawing() and hand.wet.length>1.0:return hand.wet.tangent(hand.wet.length)
	var page:=current()
	if page.free_draw:
		if page.strokes.is_empty():return Vector2.RIGHT
		var stroke:=page.strokes[-1]
		return stroke.tangent(stroke.length)
	if page.strokes.is_empty():
		return (page.route.along(38.0)-page.head()).normalized()
	if not page.done():return page.head().direction_to(page.route.gates[page.passed()])
	var last:=page.strokes[-1]
	return last.tangent(last.length)

func _align() -> void:
	turn=_heading().angle()
	bank=0.0

func _steer() -> void:
	var angle:=_heading().angle()
	if motion:bank=clampf(wrapf(angle-turn,-PI,PI)*0.65,-0.46,0.46)
	else:bank=0.0
	turn=angle

func _voice(text:String,interrupt:bool=true) -> void:
	if text.is_empty() or not hub.user.pref.voice:return
	if not interrupt and (_quiet>0.0 or hub.speaking()):return
	hub.say(text)
	_quiet=1.3

func _fx(key:String) -> void:
	if hub.user.pref.get("effects",true):hub.fx(key)

func _message(text:String,line:String="",target:String="",interrupt:bool=true) -> void:
	var name:=Route.name_at(book.active)
	if mode=="chart":name="飞行图"
	elif mode=="watch":name="飞行示范" if film.demo else "飞行表演"
	elif temporary_only:name="试飞"
	hub.prompt(name+" · "+text)
	cue=target
	cue_left=HINT_LENGTH if not target.is_empty() else 0.0
	_voice(line,interrupt)

func _welcome(speak:bool=true) -> void:
	var page:=current()
	if page.done():
		_message("风门开花啦，点三角看表演",Lines.GUIDE.play if speak else "","show")
	elif page.full():
		_message("退一笔，或换条航线",Lines.GUIDE.full if speak else "","undo")
	elif not page.strokes.is_empty():
		if not page.free_draw:_message("从小飞机接着飞",Lines.GUIDE.resume if speak else "","start")
		elif book.proposal().is_empty():_message("画一条长长的线",Lines.GUIDE.longer if speak else "","start")
		else:_message("接着画，或把长线变风门",Lines.GUIDE.design if speak else "","next")
	elif page.free_draw:
		_message("点一点，画出自己的飞行路",Lines.FREE[book.active-Route.BASIC] if speak else "","start")
	elif book.active>=Route.TRIAL:
		_message("带小飞机穿过自己的风门",Lines.GUIDE.trial if speak else "","start")
	else:
		_message("按住小飞机，穿过亮圈圈",Lines.COURSE[book.active] if speak else "","start")

func hint() -> void:
	if hub==null or not hand.tag.is_empty():return
	match mode:
		"chart":_message("选个图案，再选一条航线",Lines.GUIDE.map)
		"reset":_message("要换一张空白画纸吗？",Lines.GUIDE.reset)
		"swap":_message("换成新画的试飞路线吗？",Lines.GUIDE.swap)
		"watch":_watch_tip(true)
		_:
			if current().done() or current().full():_welcome()
			elif current().free_draw:
				if book.proposal().is_empty() or _hint_index%2==0:_welcome()
				else:_message("画好长线，点变风门",Lines.GUIDE.design,"next")
			elif _hint_index%3==0:
				_message("按住小飞机，向亮圈圈滑",Lines.GUIDE.hold,"start")
			elif _hint_index%3==1:
				var line:String=Lines.COURSE[book.active] if book.active<Route.BASIC else Lines.GUIDE.trial
				_message("小手跟着亮圈圈走",line,"start")
			else:_message("松手后，能从小飞机接着飞",Lines.GUIDE.join,"start")
	_hint_index+=1
	_redraw()

func _save() -> void:
	if not temporary_only:keep_draft(book.snapshot())

func _mode(next:String) -> void:
	if mode=="watch":film.close()
	mode=next
	cue=""
	cue_left=0.0
	flash=0.0
	_idle=0.0
	_idle_shown=false
	_hint_index=0

func _open(id:int) -> void:
	var changed:=id!=book.active
	_mode("fly")
	book.active=id
	if id>=Route.BASIC:_last_free=Route.base(id)
	if changed:_save()
	_align()
	_fx("page")
	_welcome()
	_redraw(true)

func _map() -> void:
	_mode("chart")
	section=Route.base(book.active)/6
	_fx("book")
	_message("选个图案，再选一条航线",Lines.GUIDE.map)

func _card(i:int) -> void:
	var id:=Layout.slot(section,i)
	if id>=Route.TRIAL and book.designs[id-Route.TRIAL].is_empty():
		_open(Route.base(id))
		_message("画好长线，点变风门",Lines.GUIDE.design,"next")
	else:_open(id)

func _begin_trial() -> void:
	var proposed:=book.proposal()
	if proposed.is_empty():
		_fx("soft")
		_message("画一条长长的线",Lines.GUIDE.longer,"start")
		return
	_candidate=proposed
	var slot:int=proposed.slot
	if not book.designs[slot].is_empty() and book.designs[slot]!=proposed.code:
		_mode("swap")
		_message("换成新画的试飞路线吗？",Lines.GUIDE.swap)
		return
	_trial()

func _trial() -> void:
	var same:bool=book.designs[_candidate.slot]==_candidate.code
	book.accept(_candidate)
	_candidate={}
	_mode("fly")
	_save()
	_align()
	_fx("wing")
	if same:_welcome()
	else:_message("你的风门长出来啦",Lines.HEART.own,"start")
	_redraw(true)

func _next() -> void:
	if current().free_draw:_begin_trial()
	elif book.active>=Route.TRIAL:_open(Route.base(book.active))
	elif current().done():_open((book.active+1)%Route.BASIC)
	else:_open(_last_free)

func _ask_reset() -> void:
	if not current().has_art():
		_welcome()
		return
	_mode("reset")
	_message("要换一张空白画纸吗？",Lines.GUIDE.reset)

func _close_panel() -> void:
	_candidate={}
	_mode("fly")
	_align()
	_welcome(false)
	_redraw(true)

func _reset_page() -> void:
	current().clear()
	_save()
	_close_panel()
	_fx("paper")
	_welcome()

func _step(redo:bool) -> void:
	if not current().step(redo):
		_fx("soft")
		_welcome(false)
		return
	_save()
	_align()
	_fx("snap" if redo else "erase")
	_welcome(false)
	_voice(Lines.GUIDE.redo if redo else Lines.GUIDE.undo,false)
	_redraw(true)

func _style(index:int) -> void:
	if book.brush!=index:
		book.brush=index
		_save()
	_fx("paint")
	_voice(Lines.BRUSH[index])
	_welcome(false)

func _watch_tip(voice:bool=false) -> void:
	var tip:="playing" if film.running else "pause"
	var text:="点两根小竖线暂停" if film.running else "点小三角，接着飞"
	if film.ratio>=1.0:
		tip="end"
		text="再演一次，或回去画"
	elif not motion:
		tip="step"
		text="点一下飞一段，或拨动圆钮"
	elif voice and _hint_index%2==1:
		tip="scrub"
		text="拨动圆钮，挑一段来看"
	_message(text,Lines.GUIDE[tip] if voice else "","toggle" if voice else "")

func _play() -> void:
	if current().strokes.is_empty() and current().free_draw:
		_fx("soft")
		_message("先飞一小段吧",Lines.GUIDE.empty,"start")
		return
	_mode("watch")
	film.open(current(),motion,book.brush)
	_align()
	_fx("wing" if motion else "tap")
	_watch_tip()
	if not motion:_voice(Lines.GUIDE.step)
	elif film.demo:_voice(Lines.COURSE[book.active] if book.active<Route.BASIC else Lines.GUIDE.trial)
	else:_voice(Lines.HEART.show)
	_redraw(true)

func _button(tag:String) -> void:
	if tag.begins_with("pen"):_style(Layout.tail(tag))
	elif tag.begins_with("tab"):
		section=Layout.tail(tag)
		_fx("tap")
		if section==4:_message("上面画彩带，下面试飞",Lines.GUIDE.free)
		else:_message("点一张喜欢的飞行图")
	elif tag.begins_with("card"):_card(Layout.tail(tag))
	else:
		match tag:
			"chart":_map()
			"next":_next()
			"fresh":_ask_reset()
			"close","shade","stay","edit":
				_fx("tap")
				_close_panel()
			"apply":
				if mode=="swap":_trial()
				elif mode=="reset":_reset_page()
			"undo","redo":_step(tag=="redo")
			"show","again":_play()
			"toggle":
				film.toggle(motion)
				_steer()
				_watch_tip()
				_fx("tap")
			"near":
				_message("从小飞机出发",Lines.GUIDE.hold,"start",false)
			"full":_welcome()
			"arrived":_play()

func _gate_fx(at:int) -> void:
	if _fx_gap>0.0:return
	_fx(["bubble","coin","snap","pop"][at%4])
	_fx_gap=0.11
	if motion:
		flash=0.42
		bloom_at=current().route.gates[at-1]
		hub.spark(bloom_at)

func _commit() -> void:
	var page:=current()
	if not hand.ready(page) or not page.put(hand.wet):
		_message("按住小飞机，向亮圈圈滑",Lines.GUIDE.hold,"start",false)
		return
	_save()
	_hint_index=0
	_idle_shown=false
	var mark:=hand.wet
	if page.done():
		_fx("yes")
		if motion:
			flash=0.84
			bloom_at=page.route.gates[-1]
			hub.spark(page.head())
		_message("风门开花啦，点三角看表演",Lines.HEART.home,"show")
	elif page.full():_welcome()
	elif page.free_draw:
		_fx("stamp" if mark.points.size()==1 else "brush")
		if motion and mark.points.size()==1:hub.spark(page.head())
		if not book.proposal().is_empty():
			_message("继续画，或把长线变风门",Lines.GUIDE.design,"next",false)
		else:_message("点一点，画出自己的飞行路",Lines.HEART.draw,"",false)
	else:
		_fx("brush" if mark.before==mark.passed else "pop")
		var text:String=Lines.GUIDE.next
		if mark.before==0 and mark.passed>0:text=Lines.HEART.gate
		elif mark.points.size()>3 and mark.length>mark.extent*1.22:text=Lines.HEART.turn
		elif page.strokes.size()==2:text=Lines.HEART.join
		_message("从小飞机接着飞",text,"start",false)
	_redraw(true)

func _start(p:Vector2) -> void:
	var target:=Layout.hit(mode,p)
	if target.is_empty():return
	_idle=0.0
	cue=""
	cue_left=0.0
	hand.begin(target,p)
	if target=="sky":
		if current().done():hand.tag="arrived"
		elif current().full():hand.tag="full"
		else:hand.grab(current(),book.brush)
	elif target=="seek":
		_seek_origin=film.ratio
		_seek_running=film.running
		film.running=false
		film.seek(Layout.seek_ratio(p))
		_align()
	_redraw()

func _cancel() -> void:
	if hand.tag=="seek" and mode=="watch":
		film.seek(_seek_origin)
		film.running=_seek_running and motion
	hand.clear()
	flash=0.0
	_align()
	_redraw()

func touch(kind:String,p:Vector2) -> void:
	if hub==null:return
	if kind=="cancel" or not p.is_finite():
		_cancel()
		return
	if kind=="down":
		if hand.tag.is_empty():_start(p)
		return
	if kind not in ["move","up"] or hand.tag.is_empty():return
	var end:=kind=="up"
	var tag:=hand.tag
	# 小手在空中落偏时，滑到机翼上也可以重新抓住；接触飞机之前的路程不算飞行。
	if tag=="near" and not Layout.KEEP.has_point(p):
		_cancel()
		return
	if tag=="near" and not end and Layout.SKY.has_point(p) and p.distance_to(current().head())<=Hand.PICKUP:
		hand.clear()
		_start(p)
		return
	if tag=="sky":
		var draw_at:=p
		if not Layout.KEEP.has_point(p):
			if not end and p.y>=592.0:
				_cancel()
				return
			draw_at=p.clamp(Layout.SKY.position+Vector2(2,2),Layout.SKY.end-Vector2(2,2))
		var before:=passed()
		if hand.draw(draw_at,current(),end):
			_steer()
			if passed()>before:_gate_fx(passed())
		if end:_commit()
	elif tag=="seek":
		if not Layout.WATCH.seek.grow(38.0).has_point(p):
			_cancel()
			return
		film.seek(Layout.seek_ratio(p))
		_steer()
		if end:_watch_tip()
	else:
		var same:=Layout.hit(mode,p)==("sky" if tag in ["near","full","arrived"] else tag)
		if not same or p.distance_to(hand.down)>56.0:hand.armed=false
		if end and hand.armed:_button(tag)
	if end:
		hand.clear()
		_align()
	_redraw()

func tick(dt:float) -> void:
	if hub==null or not is_finite(dt) or dt<0.0:return
	var changed:=false
	if motion!=hub.motion:
		motion=hub.motion
		flash=0.0
		bank=0.0
		if mode=="watch":
			film.running=false
			_watch_tip()
		changed=true
	_quiet=maxf(0.0,_quiet-dt)
	_fx_gap=maxf(0.0,_fx_gap-dt)
	if mode=="watch" and film.running and hand.tag.is_empty():
		var before:=film.passed
		film.tick(dt)
		_steer()
		if film.passed>before:_gate_fx(film.passed)
		if not film.running:
			_fx("pop")
			_watch_tip()
			_voice(Lines.GUIDE.hold if film.demo else Lines.HEART.again,false)
		changed=true
	if cue_left>0.0:
		cue_left=maxf(0.0,cue_left-dt)
		if cue_left<=0.0:cue=""
		if motion or cue.is_empty():changed=true
	if flash>0.0 or absf(bank)>0.001:
		flash=maxf(0.0,flash-dt)
		bank=move_toward(bank,0.0,dt*1.6)
		changed=true
	if mode=="fly" and hand.tag.is_empty() and cue.is_empty():
		_idle+=dt
		if _idle>=8.5:
			_idle=0.0
			_idle_shown=true
			_welcome(false)
			changed=true
	if changed:_redraw()
	if _view!=null:_view.tick(dt)

func back() -> bool:
	if hub==null or mode not in ["chart","reset","swap"]:return false
	_cancel()
	_close_panel()
	return true

func pause_play() -> void:
	_cancel()
	if mode=="watch":
		film.running=false
		_watch_tip()
	if _view!=null:_view.pause()

func close_play() -> void:
	hand.clear()
	film.close()
	_candidate={}
	if _view!=null:
		_view.dispose()
		_view=null

func diagnostic() -> String:
	var page:=current()
	var state:="ribbon_c%02d_g%d_b%d_s%d"%[book.active,page.passed(),book.brush,page.strokes.size()]
	return state if mode=="fly" else state+"_"+mode
