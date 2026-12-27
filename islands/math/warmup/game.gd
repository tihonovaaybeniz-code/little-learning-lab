extends "res://common/inventions/bench.gd"
## 数字滑梯。画过的每一笔、池塘里的数量、听数时的选择各自独立，没有通关门槛。
const Lines=preload("res://math/warmup/lines.gd")
const Book=preload("res://math/warmup/book.gd")
const Layout=preload("res://math/warmup/layout.gd")
const Hands=preload("res://math/warmup/hands.gd")
const Ride=preload("res://math/warmup/ride.gd")
const Stage=preload("res://math/warmup/stage.gd")
const Ink=preload("res://math/warmup/ink.gd")
const Panels=preload("res://math/warmup/panels.gd")
const EDGE_BOTTOM:=748.0
var panels:Panels
var book:=Book.new()
var hands:=Hands.new()
var ride:=Ride.new()
var stage:=Stage.new()
var art:=Ink.new()
var alive:=false
var time:=0.0
var idle:=0.0
var cue:=0.0
var demo:=Vector3(-1,0,0)
var demo_time:=0.0
var demo_span:=0.0
var _settle_only:=false
var _motion:=true
var _help_wait:=0.0
var _next_strokes:Array[Vector3]=[]

func begin_play(draft:Dictionary) -> void:
	if not book.read(draft):protect_draft()
	alive=true
	_motion=hub.motion
	stage.setup(self)
	art.setup(book)
	if is_inside_tree():
		panels=Panels.new()
		panels.mount(self)
	_show_page(not draft.is_empty() and not temporary_only)
	_refresh()

func _save() -> void:
	if not temporary_only:keep_draft(book.snapshot())

func _speak(lines:Array) -> void:
	if not hub.user.pref.voice or lines.is_empty():return
	if lines.size()==1:hub.say(lines[0])
	else:hub.sequence(lines)

func _prompt() -> void:
	var text:=""
	if book.listening:
		if book.trial<0:text="有几只小鸭？点数字，送泡泡"
		elif book.trial==book.pond():text="一样多！还可以点画笔，画这个数字"
		elif book.trial<book.pond():text="泡泡比小鸭少，换个数字试试看"
		else:text="泡泡比小鸭多，换个数字试试看"
	elif not book.ready():
		text="从亮点出发，沿着滑梯画 %d"%book.number
		if book.number==0:text="绕一圈，给小鸭画一条回家的路"
	elif book.done():
		text="池塘里有 %d 只小鸭，点数字换滑梯"%book.number
		if book.number==0:text="池塘空空的，零只小鸭"
	elif book.number==0:text="送最后一只小鸭回家，池塘就空啦"
	elif book.pond()>0:text="池里有 %d 只，再滑 %d 只就有 %d 只"%[book.pond(),book.number-book.pond(),book.number]
	else:text="点小屋滑一只，点三角一起滑"
	hub.prompt(text)

func _refresh() -> void:
	if not alive:return
	stage.update(book,hands,ride)
	if panels!=null:panels.sync()
	queue_redraw()

func _rest() -> void:
	hands.clear()
	ride.stop()
	demo.x=-1
	_next_strokes.clear()
	_help_wait=0
	cue=0
	idle=0
	_settle_only=false

func _show_page(resumed:bool=false) -> void:
	_rest()
	_prompt()
	cue=3.6
	if book.listening:
		if book.trial<0:_speak([Lines.TALK.listen,Lines.PONDS[book.pond()]])
		else:_compare()
	elif book.done():_speak([Lines.PONDS[book.pond()]])
	elif book.ready():_speak([Lines.TALK.zero if book.number==0 else Lines.TALK.choose])
	elif resumed and book.page().marks!=book.track().blank():_speak([Lines.TALK.resume])
	else:_speak([Lines.TRACE[book.number]])

func _next_demo() -> void:
	demo=_next_strokes.pop_front()
	demo_time=0
	demo_span=clampf((demo.z-demo.y)/193.0,1.1,5.9)
	cue=demo_span+.52
	idle=0

func _demonstrate(full:bool=false) -> void:
	if book.listening or book.ready():return
	_next_strokes.clear()
	var rail:=book.track()
	if full and hub.motion:
		# 主动点“看一遍”会逐笔示范全部字形。停下来时只带着孩子接上缺口。
		for i in rail.strokes.size():_next_strokes.append(Vector3(i,0,rail.strokes[i].span))
	else:
		var gap:=rail.first_gap(book.page().marks)
		if gap.z-gap.y<45:
			var span:=rail.strokes[int(gap.x)].span
			gap.y=clampf((gap.y+gap.z)*.5-23,0,span-46)
			gap.z=gap.y+46
		_next_strokes.append(gap)
	_next_demo()

func hint() -> void:
	if not alive:return
	_rest()
	_prompt()
	cue=4.3
	if book.listening:
		if book.trial<0:_speak([Lines.PONDS[book.pond()],Lines.TALK.pair])
		else:_speak([Lines.TALK.pick])
	elif not book.ready():
		_demonstrate()
		_speak([Lines.TRACE[book.number]])
	elif book.done():_speak([Lines.PONDS[book.number],Lines.TALK.again])
	elif book.number==0:_speak([Lines.TALK.zero])
	else:_speak([Lines.TALK.single])
	_refresh()

func _pick(n:int) -> void:
	book.pick(n)
	_save()
	hub.fx("page")
	_show_page()

func _relation() -> String:
	if book.trial<book.pond():return Lines.TALK.less
	if book.trial>book.pond():return Lines.TALK.more
	return Lines.TALK.equal if book.trial>0 else Lines.TALK.none

func _compare() -> void:
	_speak([Lines.NUMBERS[book.trial],_relation()])

func _visit() -> void:
	book.choose_visit()
	_save()
	_show_page()
	hub.fx("book")

func _leave_listen() -> void:
	book.pick(book.number)
	_save()
	_show_page()
	hub.fx("book")

func _try_bubbles(n:int) -> void:
	_rest()
	book.trial=n
	_save()
	_prompt()
	_compare()
	cue=3.4
	hub.fx("bubble")
	if n==book.pond() and hub.motion:hub.spark(Layout.PICK.get_center())

func _reset_page() -> void:
	_rest()
	var back_to_old:=book.reset()
	_save()
	_prompt()
	cue=3.2
	if back_to_old:
		hub.fx("tidy")
		_speak([Lines.TALK.undo])
	else:
		hub.fx("erase")
		_speak([Lines.TRACE[book.number]])

func _paint(marks:Array) -> void:
	var changed:bool=book.page().marks!=marks
	if not changed:
		_demonstrate()
		if _help_wait<=0 and not hub.speaking():
			_speak([Lines.TALK.trace if book.page().marks==book.track().blank() else Lines.TALK.gap])
			_help_wait=2.6
		hub.fx("soft")
		return
	_help_wait=0
	var stroke_finished:=false
	for i in marks.size():
		if marks[i]!=book.page().marks[i] and not marks[i].contains("0"):stroke_finished=true
	book.paint(marks)
	_save()
	_prompt()
	cue=4.0
	if book.ready():
		hub.fx("pop")
		if hub.motion:hub.spark(hands.point)
		_speak([Lines.TALK.zero if book.number==0 else Lines.TALK.ready])
	elif stroke_finished:
		hub.fx("snap")
		_speak([Lines.TALK.another])
	else:hub.fx("brush")

func _summary(kind:String,total:int) -> Array:
	if kind=="bubbles":return [_relation()]
	if kind=="visit":return [Lines.TALK.visit]
	if kind=="return" and total>0:return [Lines.TALK.fewer,Lines.PONDS[total]]
	if kind=="count":
		if total==5:return [Lines.TALK.row]
		if total==10:return [Lines.TALK.two_rows]
	return [Lines.PONDS[total]]

# 先以一次操作保存最后的池塘数量。暂停、交给家长或切换减动时不依赖动画回调补写。
func _change(kind:String,first:int,last:int,index:int=-1,source:Vector2=Ride.NONE) -> void:
	var counting:=kind in ["count","bubbles"]
	if not counting and book.page().pond!=last:
		book.page().pond=last
		_save()
	if not hub.motion or (counting and last==0):
		ride.stop()
		var lines:=[]
		if kind=="count" and last>0:lines.append(Lines.TALK.count)
		if kind=="bubbles" and last==0:lines.append(Lines.NUMBERS[0])
		if counting or kind=="slide":
			for i in range(1 if counting else first+1,last+1):lines.append(Lines.NUMBERS[i])
		if kind!="slide" or book.done():lines.append_array(_summary(kind,last))
		_speak(lines)
		hub.fx("splash" if last>0 else "bubble")
		_prompt()
		return
	if kind=="slide" and ride.kind=="slide" and ride.source==Ride.NONE and ride.target==first and last>first:
		ride.extend(last)
	else:
		# 已经改变数量时停掉上轮口述，避免小鸭离开时仍听到原先的总数。
		if not counting and hub.user.pref.voice and hub.speaking():hub.sequence([])
		ride.start(kind,book.track(),first,last,index,source)
	if counting:
		_feedback()
		hub.fx("tap")
		hub.prompt("一个一个数泡泡，看看和小鸭怎样配对" if kind=="bubbles" else "一只一只数，看看池塘里有几只")
	elif kind=="return":
		hub.fx("wing")
		hub.prompt("小鸭游回家，看看还剩几只")
	elif kind=="visit":
		hub.fx("wing")
		hub.prompt("一只小鸭来做客")
	else:
		hub.fx("roll")
		hub.prompt("扑通！数数滑下来几只小鸭")

func _feedback() -> void:
	if not ride.active():return
	if ride.counting() or ride.kind=="slide":
		var next:=ride.next_word()
		if next>ride.called:
			var lines:=[]
			for i in range(ride.called+1,next+1):lines.append(Lines.NUMBERS[i])
			ride.called=next
			if ride.kind=="slide":hub.fx("splash")
			if next==ride.target and (ride.counting() or book.done()):
				lines.append_array(_summary(ride.kind,next))
				if ride.kind=="slide" and hub.motion:hub.spark(Layout.duck(next-1))
			_speak(lines)
	if ride.elapsed<ride.duration:return
	if ride.kind in ["return","visit"]:
		hub.fx("bubble")
		_speak(_summary(ride.kind,ride.target))
		if hub.motion:hub.spark(Layout.GATE if ride.kind=="return" else Layout.duck(0))
	ride.stop()
	_prompt()
	cue=2.7

func _finish_ride() -> void:
	var bubbles:=ride.kind=="bubbles"
	ride.stop()
	if bubbles:_compare()
	else:_speak([Lines.PONDS[book.pond()]])
	_prompt()
	cue=2.7

func _single(from:Vector2=Ride.NONE) -> void:
	var current:=book.pond()
	if not book.ready():
		_demonstrate()
		_speak([Lines.TALK.trace])
	elif book.number==0 and current==0:_change("visit",0,1,-1,from)
	elif current>=book.number:_change("return",current,current-1,current-1)
	else:_change("slide",current,current+1,-1,from)

func _all() -> void:
	if not book.ready():
		_demonstrate(true)
		_speak([Lines.TALK.demo,Lines.TRACE[book.number]])
		hub.fx("tap")
	elif book.number==0:_change("return",1,0,0)
	else:_change("slide",0 if book.done() else book.pond(),book.number)

func _tap(id:String,from:Vector2) -> void:
	if _settle_only:
		_finish_ride()
		return
	var key:=id.get_slice("/",0)
	var index:=int(id.get_slice("/",1))
	match key:
		"digit":
			if book.listening:_try_bubbles(index)
			else:_pick(index)
		"listen":
			if book.listening:_leave_listen()
			else:_visit()
		"reset":
			if book.listening:_visit()
			else:_reset_page()
		"pick":_pick(book.trial)
		"play":
			if book.listening:_change("count",0,book.pond())
			else:_all()
		"house":
			if book.listening:
				ride.stop()
				_prompt()
				_speak([Lines.PONDS[book.pond()],Lines.TALK.pair])
				cue=3.0
			else:_single(from)
		"speaker":_change("count",0,book.pond())
		"bubbles":_change("bubbles",book.pond(),book.trial)
		"help":hint()
		"slide":
			if book.done():_all()
			else:_single()
		"duck":_change("return",book.pond(),book.pond()-1,index,from)

# 读取实际可见视口逻辑范围；无主控边界时回退到 1280×720 设计画布，不越界扩展。
func _visible_bounds() -> Rect2:
	if hub!=null:
		var rect=hub.get("bounds")
		if rect is Rect2 and rect.size.x>0 and rect.size.y>0:return rect
	return Rect2(Vector2.ZERO,Vector2(1280,720))

# 仅向下放宽底部 11 数字键的纵向容错至实际可见底边内（上限 752），保留原横向间距防串触。
func _edge_digit(p:Vector2) -> String:
	if not p.is_finite():return ""
	var rect:=_visible_bounds()
	if p.x<rect.position.x or p.x>=rect.end.x:return ""
	var bottom:=minf(rect.end.y,EDGE_BOTTOM)
	var in_edge:=(rect.end.y>720.0 and p.y>=698.0 and p.y<=bottom) or (rect.end.y<=720.0 and p.y>=698.0 and p.y<minf(rect.end.y,720.0))
	if not in_edge:return ""
	for i in 11:
		var box:=Layout.digit(i)
		if p.x>=box.position.x and p.x<box.end.x:return "digit/"+str(i)
	return ""

func touch(kind:String,p:Vector2) -> void:
	if not alive:return
	if kind=="cancel" or not p.is_finite():
		hands.clear()
		_settle_only=false
		_refresh()
		return
	if kind=="down":
		if not hands.id.is_empty():return
		hands.down(book,p,not ride.active())
		if hands.id.is_empty():
			var edge:=_edge_digit(p)
			if not edge.is_empty():
				hands.id=edge
				hands.origin=p
				hands.point=p
				hands.valid=true
		if hands.id.is_empty():return
		demo.x=-1
		_next_strokes.clear()
		cue=0
		idle=0
		# 小鸭尚在路上时，点击池塘只让它们先落座，不会误拿走一只还没看清的小鸭。
		_settle_only=ride.active() and (hands.id in ["play","slide"] or hands.id.begins_with("duck/") or
			(hands.id=="house" and book.done()))
		if hands.id=="draw" and ride.active():
			ride.stop()
			_prompt()
	elif hands.id.is_empty() or kind not in ["move","up"]:return
	else:
		if hands.id.begins_with("digit/"):
			hands.point=p
			var hit_id:=Layout.hit(p,book)
			if hit_id.is_empty():hit_id=_edge_digit(p)
			hands.valid=hands.valid and p.distance_to(hands.origin)<=51.0 and hit_id==hands.id
		else:
			hands.move(book,p)
			if kind=="move" and hands.id=="draw" and hands.pen.checkpoint():hub.fx("brush")
		if kind=="up":
			if hands.valid:
				if hands.id=="draw":_paint(hands.pen.finish())
				else:_tap(hands.id,p if hands.dragging else Ride.NONE)
			hands.clear()
			_settle_only=false
	_refresh()

func tick(dt:float) -> void:
	if not alive or not is_finite(dt) or dt<=0:return
	var changed:bool=_motion!=hub.motion
	_motion=hub.motion
	if _motion:time+=dt
	if ride.active():
		if not _motion:_finish_ride()
		else:
			ride.advance(dt)
			_feedback()
		stage.tick(dt,book,hands,ride)
	elif changed:_refresh()
	cue=maxf(0,cue-dt)
	_help_wait=maxf(0,_help_wait-dt)
	if demo.x>=0:
		if _motion:demo_time+=dt
		if cue<=0:
			if _motion and not _next_strokes.is_empty():_next_demo()
			else:demo.x=-1
	if hands.id.is_empty() and not ride.active() and demo.x<0:
		idle+=dt
		if idle>=8.0:
			idle=0
			if not book.listening and not book.ready():_demonstrate()
			else:cue=3.1
	if panels!=null:panels.sync()

func back() -> bool:
	if not alive or not book.listening:return false
	_leave_listen()
	_refresh()
	return true

func pause_play() -> void:
	if not alive:return
	_rest()
	_prompt()
	_refresh()

func close_play() -> void:
	if not alive:return
	alive=false
	_rest()
	stage.release()
	if panels!=null:
		panels.queue_free()
		panels=null
	art=null
	book=null

func diagnostic() -> String:
	if not alive:return "slide_closed"
	if book.listening:
		return "slide_listen_%02d_%s"%[book.pond(),"pick" if book.trial<0 else str(book.trial)]
	var key:="slide_%02d_"%book.number
	if book.done():return key+"done"
	if book.ready():return key+("ready" if book.number==0 or book.pond()==0 else "pond_%02d"%book.pond())
	var marks:=0
	for row in book.page().marks:marks+=row.count("1")
	return key+("draw" if marks==0 else "part_%03d"%marks)

func _draw() -> void:
	if alive:art.draw(self)
