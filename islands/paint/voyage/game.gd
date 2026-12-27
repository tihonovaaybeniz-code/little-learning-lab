extends "res://common/surface.gd"
## 画游海湾。孩子的笔迹就是三维伙伴身上的花纹，不做配色、描线或笔数评分。
const Lines = preload("res://paint/voyage/lines.gd")
const Layout = preload("res://paint/voyage/layout.gd")
const Stage = preload("res://paint/voyage/stage.gd")
const Panels = preload("res://paint/voyage/panels.gd")
const Guide = preload("res://paint/voyage/guide.gd")
const Sketch = preload("res://paint/voyage/sketch.gd")
const Album = preload("res://paint/voyage/album.gd")
const Book = preload("res://paint/voyage/book.gd")
const Water = preload("res://paint/voyage/water.gd")
const Hand = preload("res://paint/voyage/hand.gd")
const Friends = preload("res://paint/voyage/friends.gd")
const Pigment = preload("res://paint/pigment.gd")

var hub
var lesson := {}
var archive
var book
var sketch
var stage := Stage.new()
var board := Panels.new()
var water := Water.new()
var demo := Guide.new()
var hand := Hand.new()
var first_visit := false
var resumed := false
var completed := false
var releases := 0
var last_release := -1
var page := "studio"
var previous := "studio"
var modal := ""
var closing := false
var clock := 0.0
var elapsed := 0.0
var idle := 0.0
var guide_step := 0
var sample_age := 0.0
var sample_time := 0.0
var cue := ""
var cue_age := 0.0
var turn := 0.0
var pitch := 0.0
var turning := false
var turn_left := 0.0
var viewer := {}
var nearby := []
var items := []
var bottled := false
var published_view := false
var current_index := 0
var total_works := 0
var effects := []
var problem := ""
var _requested := ""
var _start_angle := 0.0
var _warn := false
var _note_since := 0.0
var _hint_index := 0
var _remind := 0
var _next_sample := -1.0
var _said := -9.0
var _feedback := -9.0
var _pending_idea := false

func setup(host, data: Dictionary) -> void:
	hub=host
	lesson=data
	if archive==null:
		var folder: String=data.get("storage","") if data.get("storage") is String else ""
		archive=Album.new(folder.path_join("voyage") if not folder.is_empty() else "")
	book=Book.new(archive)
	sketch=book.sketch
	board.mount(self,stage)
	var ids: Array=archive.list()
	total_works=ids.size()
	first_visit=ids.is_empty() and archive.list(true).is_empty() and archive.locked.is_empty()
	if first_visit:
		_begin(-1,Sketch.fresh(0))
		sequence([Lines.GUIDE.hello,demo.spoken()])
	elif not ids.is_empty() and archive.known[ids[0]].water==0:
		var draft: Dictionary=archive.get_data(ids[0])
		if not draft.is_empty():
			resumed=true
			_begin(ids[0],draft.work)
			speak("continue")
		else:_bay()
	else:
		resumed=not ids.is_empty()
		_bay()
		speak("sea_again" if resumed else "empty")
	if archive.inaccessible:
		hub.note("画册暂时打不开，请大人帮忙")
		speak("blocked")
	elif archive.locked.has(Album.PROFILE):
		hub.note("本次珍珠和画笔偏好只在海湾内有效")
		speak("temporary")
	elif not archive.locked.is_empty():
		hub.note("暂时打不开的画已留在原处")
		speak("protected")
	elif archive.recovered:
		hub.note("已找回上次保存的内容")
		speak("recovered")
	_refresh()
	stage.tick(self,0.0)
	board.sync()

func current_work() -> Dictionary:
	if page in ["studio","spin"]:return sketch.data
	return viewer if page in ["choice","album"] else {}

func diagnostic() -> Dictionary:
	var work := current_work()
	return {"page":page,"modal":modal,"first":first_visit,"resumed":resumed,"completed":completed,
		"releases":releases,"last_release":last_release,"works":archive.list().size(),
		"kind":work.get("kind",-1),"marks":work.get("marks",[]).size(),"guide":guide_step,
		"crew":water.crew.size(),"mode":water.mode,"place":water.place,"fed":water.nibbles,
		"met":water.meetings,"routes":water.routes,"dirty":book.dirty or book.options_dirty}

func _refresh() -> void:
	stage.changed()

func _page(name: String) -> void:
	page=name
	previous=previous if name=="choice" else name
	modal=""
	elapsed=0
	_hint_index=0
	_remind=0
	effects.clear()
	busy()
	_prompt()
	_refresh()

func _prompt() -> void:
	if modal=="store":hub.prompt("请大人帮忙  ·  按住收起来");return
	if modal=="failed":hub.prompt("画还没存好  ·  可以重试");return
	match page:
		"studio":
			var who: String=Lines.NAMES[sketch.data.kind]
			if sketch.painting_base:hub.prompt("点下面的颜色，给"+who+"换底色")
			elif book.meta.teaching and guide_step<3:hub.prompt(who+"  ·  "+demo.label,guide_step+1,3)
			elif sketch.changed():hub.prompt(who+"  ·  还想画什么？画好就去游泳")
			else:hub.prompt("在"+who+"身上点一点，画一画")
		"spin":hub.prompt("左右转一转  ·  上下拨一拨")
		"choice":hub.prompt("左右滑一滑  ·  今天想画谁？")
		"album":
			if bottled:hub.prompt("漂流瓶  ·  可以找回收起来的画")
			elif items.is_empty():hub.prompt("我的画册  ·  画一位新伙伴吧")
			else:hub.prompt("我的画册  ·  左右滑一滑找伙伴")
		"sea":
			if water.crew.is_empty():hub.prompt("画一位新伙伴，带它来海湾吧")
			elif water.mode=="feed":hub.prompt("点水面喂泡泡，滑一滑可以喂一串")
			elif water.mode=="pair":
				if water.crew.size()<2:hub.prompt("再画一位新伙伴，就能一起玩")
				elif water.first<0:hub.prompt("找朋友  ·  点两位伙伴一起游")
				else:hub.prompt("再点一位不同的伙伴")
			else:hub.prompt("画条水路带它游  ·  点伙伴接着画")

func say(line: String) -> void:
	if line.is_empty():return
	hub.say(line)
	_said=clock

func speak(key: String) -> void:
	say(Lines.GUIDE[key] if Lines.GUIDE.has(key) else Lines.HEART[key])

func sequence(lines: Array) -> void:
	hub.sequence(lines)
	_said=clock

func point(tag: String, duration: float = 2.75) -> void:
	cue=tag
	cue_age=duration

func busy() -> void:
	idle=0
	sample_time=0
	cue_age=0
	cue=""
	_next_sample=-1
	_pending_idea=false

func guide_active() -> bool:
	return page=="studio" and modal.is_empty() and hand.pressed.is_empty() and sample_age<sample_time

func _teach(with_voice: bool = true) -> void:
	if guide_step<3:
		sample_age=0
		sample_time=clampf(demo.time+1.01,2.5,4.8)
		var key := demo.control
		if key=="mirror" and sketch.mirror:key=""
		if key=="single":key="mirror" if sketch.mirror else ""
		if key=="width":key="width/0" if sketch.data.kind==4 else "width/2"
		if not key.is_empty():point(key,sample_time)
	if with_voice:say(demo.spoken())

func _teach_at(step: int) -> void:
	guide_step=clampi(step,0,3)
	demo.show(sketch.data.kind,guide_step)
	_prompt()

func _progress() -> int:
	return mini(3,sketch.data.marks.size()+(1 if sketch.data.coat!=Friends.BASE[sketch.data.kind] else 0))

func _begin(id: int, record: Dictionary, copy: bool = false) -> void:
	book.attach(id,record,copy)
	viewer={}
	nearby=[]
	turn=0.0
	pitch=0.0
	turning=false
	turn_left=0.0
	guide_step=_progress()
	demo.show(record.kind,guide_step)
	_page("studio")
	if book.meta.teaching and guide_step<3:_teach(false)

func _bay(arrival: int = -1, record: Dictionary = {}) -> void:
	book.close()
	viewer={}
	nearby=[]
	items=[]
	var rows := []
	for id in archive.list(false,true):
		var value: Dictionary=record if arrival==id and not record.is_empty() else archive.get_data(id).get("work",{})
		if not value.is_empty():rows.append({"id":id,"work":value})
	total_works=archive.list().size()
	water.fill(rows,book.meta.place,arrival)
	if not hub.motion:water.tick(0,false)
	_page("sea")

func _release() -> void:
	if not sketch.changed():
		speak("first")
		if page=="studio":_teach(false)
		else:point("resume")
		return
	if not _keep("send",true):return
	var work: Dictionary=sketch.data
	completed=true
	releases+=1
	last_release=book.slot
	_bay(last_release,work)
	hub.fx("splash")
	hub.cheer()
	hub.spark(Water.BOARD,Pigment.PALETTE[work.coat])
	_effect("splash",Water.BOARD,1.15)
	sequence([Lines.SPLASH[work.kind],Lines.GUIDE.sea])

func _possible() -> bool:
	if archive.inaccessible:archive.refresh()
	if archive.available()>=0:return true
	hub.note("画册装满了，还可以修改以前的画" if not archive.inaccessible else "画册暂时打不开，请大人帮忙")
	speak("blocked" if archive.inaccessible else "full")
	return false

func _choice() -> void:
	if not _keep("change"):return
	if not _possible():return
	previous=page
	items=range(Lines.NAMES.size())
	var start := 0
	if page=="studio":start=(sketch.data.kind+1)%items.size()
	elif not water.crew.is_empty():start=(water.crew[0].kind+1)%items.size()
	_page("choice")
	show_index(start,false)
	sequence([Lines.GUIDE.choose,Lines.PICK[current_index]])

func _album(selected: int = -1, in_bottle: bool = false) -> void:
	if not _keep("album"):return
	bottled=in_bottle
	items=archive.list(bottled)
	_page("album")
	show_index(maxi(0,items.find(selected)),false)
	if items.is_empty():speak("none" if bottled else "no_work")
	elif selected>=0:describe_view()
	else:speak("bottle" if bottled else "album")

func _sample(index: int) -> Dictionary:
	if items.is_empty():return {}
	var id: int=items[posmod(index,items.size())]
	return Sketch.fresh(id) if page=="choice" else archive.get_data(id).get("work",{})

func show_index(index: int, audio: bool = true) -> void:
	nearby=[]
	if items.is_empty():
		current_index=0
		viewer={}
		published_view=false
	else:
		current_index=posmod(index,items.size())
		viewer=_sample(current_index)
		if viewer.is_empty() and page=="album":
			# 进入画册后文件仍可能变化。不能给上一幅画挂上失效位置的按钮。
			archive.refresh()
			items=archive.list(bottled)
			total_works=archive.list().size()
			current_index=clampi(current_index,0,maxi(0,items.size()-1))
			viewer=_sample(current_index)
			if viewer.is_empty():items=[]
			hub.note("这幅画暂时打不开，原件还在")
			speak("protected")
			audio=false
		published_view=not items.is_empty() and page=="album" and archive.known[items[current_index]].water>0
		if items.size()>1:
			nearby=[_sample(current_index-1),_sample(current_index+1)]
		if audio and not viewer.is_empty():describe_view()
	_prompt()
	_refresh()

func describe_view() -> void:
	if viewer.is_empty():return
	if page=="choice":say(Lines.PICK[viewer.kind])
	elif page=="album":
		if bottled:speak("bottle")
		elif published_view:sequence([Lines.PICK[viewer.kind],Lines.GUIDE.edit])
		else:speak("draft")

func slide(by: int) -> void:
	if items.size()<2:return
	hub.fx("page")
	show_index(current_index+by)

func _review(tag: String) -> void:
	if items.is_empty() or viewer.is_empty():return
	var id: int=items[current_index]
	if tag=="put":
		modal="store"
		speak("store")
		_prompt()
		return
	# 确认页和详情页可能相隔很久。重新核对眼前的作品，不能对已经换过内容的位置操作。
	if not archive.matches(id,viewer):
		_fail("reopen","protected")
		return
	if not _keep("reopen" if tag=="hold" else tag):return
	match tag:
		"edit":
			_begin(id,viewer)
			speak("continue")
		"copy":
			if not _possible():return
			_begin(-1,viewer,true)
			if _keep(""):speak("copied")
		"call":
			if viewer.marks.is_empty() and viewer.coat==Friends.BASE[viewer.kind]:
				speak("draft")
				point("edit")
				return
			if archive.keep(id,viewer,true)<0:_fail(tag,archive.issue);return
			_bay(id,viewer)
			hub.fx("splash")
			speak("here")
		"hold","recover":
			var hiding := tag=="hold"
			if not archive.move(id,hiding,viewer):
				_fail("put" if hiding else "recover",archive.issue)
				return
			hub.fx("tidy" if hiding else "pop")
			modal=""
			total_works=archive.list().size()
			bottled=false
			items=archive.list()
			show_index(mini(current_index,maxi(0,items.size()-1)) if hiding else maxi(0,items.find(id)),false)
			speak("back" if hiding else "found")
			point("bottle" if hiding else "call")

func _spin() -> void:
	turn=0.0
	pitch=0
	turn_left=0.0
	turning=hub.motion
	_page("spin")
	speak("turn")

func _flip() -> void:
	turning=false
	pitch=0.0
	if turn_left>0:turn=fposmod(_start_angle+PI,TAU)
	_start_angle=turn
	if hub.motion:turn_left=0.68
	else:turn=fposmod(turn+PI,TAU)
	stage.changed()
	hub.fx("roll")

func _keep(tag: String, send: bool = false) -> bool:
	if book.try_keep(send):
		_warn=false
		return true
	_fail(tag,book.issue)
	return false

func _fail(tag: String, code: String) -> void:
	problem=code
	_requested=tag
	modal="failed"
	speak(code if code in ["protected","blocked","full"] else "retry")
	_prompt()
	_refresh()

func _close_modal() -> void:
	modal=""
	problem=""
	_requested=""
	_prompt()
	_refresh()

func _retry() -> void:
	var tag := _requested
	_close_modal()
	if tag=="reopen":
		archive.refresh()
		_album(-1,bottled)
		return
	if tag.is_empty():
		if _keep(""):hub.note("已经保存")
		return
	action(tag)

func changed_picture(silent: bool = false) -> void:
	book.modified()
	if book.meta.teaching:
		_teach_at(guide_step+1)
		if not silent:
			_next_sample=0.62
			_pending_idea=guide_step<3 or sketch.data.marks.size()<=3
	_prompt()
	_refresh()

func finished_mark(mark: Dictionary, too_long: bool) -> void:
	var erase: bool=mark.tool==Sketch.ERASER
	if erase:
		book.modified()
		_refresh()
	else:changed_picture()
	if too_long or sketch.full():
		speak("limit" if sketch.full() else "edge")
		return
	if clock-_feedback<1.38:return
	_feedback=clock
	var key := "dot" if mark.path.size()==1 else "line"
	if erase:key="rub"
	elif mark.both:key="both"
	elif mark.tool==Sketch.PEARL:key="beads"
	elif mark.tool==Sketch.RAINBOW and mark.path.size()>1:key="rainbow"
	speak(key)

func missed() -> void:
	if sketch.painting_base:speak("ground");point("color/6");return
	if sketch.full():speak("limit");point("send");return
	if sketch.tool==Sketch.ERASER and sketch.data.marks.is_empty():speak("nothing");point("tool/0");return
	speak("outside")
	_teach(false)

func _brush(tag: String) -> void:
	var k := int(tag.get_slice("/",1))
	match tag.get_slice("/",0):
		"tool":
			sketch.tool=k
			sketch.painting_base=false
			say(Lines.TOOL[k])
		"color":
			var base: bool=sketch.painting_base
			if sketch.tint(k):
				changed_picture()
				hub.fx("pour")
				sequence([Lines.COLOR[k],Lines.HEART.repaint])
			else:
				hub.fx("mix")
				say(Lines.COLOR[k])
				if base:point("tool/0")
		"width":
			sketch.width=k
			sketch.painting_base=false
			say(Lines.WIDTH[k])
		"mirror":
			sketch.mirror=not sketch.mirror
			sketch.painting_base=false
			speak("mirror" if sketch.mirror else "single")
		"ground":
			sketch.painting_base=not sketch.painting_base
			speak("ground" if sketch.painting_base else "pen")
			if sketch.painting_base:point("color/10" if sketch.data.kind==9 else "color/4")
		"undo","redo":
			if sketch.step(tag=="redo"):
				_teach_at(_progress())
				book.modified()
				hub.fx("erase" if tag=="undo" else "paper")
			else:speak("nothing" if tag=="undo" else "no_redo")
		"teaching":
			book.meta.teaching=not book.meta.teaching
			book.preference()
			sketch.painting_base=false
			if book.meta.teaching:
				_teach_at(0)
				sequence([Lines.GUIDE.guide,demo.spoken()])
				_teach(false)
			else:speak("free")
		"step_back","step_next":
			sketch.painting_base=false
			_teach_at(posmod(guide_step+(-1 if tag=="step_back" else 1),4))
			_teach()
	_prompt()

func water_input(result: Dictionary) -> void:
	if result.is_empty():
		if water.crew.is_empty():hint()
		return
	match result.kind:
		"look":_album(result.id)
		"route":hub.fx("bubble")
		"fed":hub.fx("pour")
		"alone":speak("alone");point("new")
		"first":speak("other");hub.fx("pop")
		"pair":hub.fx("wing")
		"choose":speak("other" if water.first>=0 else "pair")
	_prompt()
	_refresh()

func _activity(tag: String) -> void:
	if tag=="place":
		water.travel((water.place+1)%Lines.PLACES.size())
		book.meta.place=water.place
		book.preference()
		hub.fx("splash")
		say(Lines.TRAVEL[water.place])
	elif tag=="reveal":
		water.reveal()
		hub.fx("bubble")
		_effect("reveal",Water.GIFT,1.42)
		hub.spark(Water.GIFT,_gift_color())
		say(Lines.REVEAL[water.place])
	elif water.crew.is_empty():
		speak("empty")
		point("new")
	else:
		water.choose(tag)
		if tag=="pair" and water.crew.size()<2:speak("alone");point("new")
		else:speak({"route":"sea","feed":"food","pair":"pair"}[tag])
	_prompt()
	_hint_index=0
	_remind=0

func _gift_color() -> Color:
	return [Color("#ff857e"),Color("#8fda72"),Color("#fff0ce"),Color("#ffe187")][water.place]

func _effect(key: String, p: Vector2, life: float) -> void:
	if not hub.motion:return
	effects.append({"kind":key,"at":p,"age":0.0,"life":life})
	if effects.size()>14:effects.pop_front()

func _water_event(event: Dictionary) -> void:
	var n: int={"path":0,"eat":1,"met":2}[event.kind]
	var key := ""
	match event.kind:
		"path":
			hub.fx("bubble")
			key="path" if event.long else "here"
		"eat":
			hub.fx("pop")
			key="fed" if water.nibbles%2==0 else "eaten"
		"met":
			hub.fx("yes")
			key="met" if water.meetings%2 else "near"
	_effect(event.kind,event.at,1.03)
	if book.award(n):
		hub.spark(Water.GIFT,_gift_color())
		var all: bool=book.meta.pearls[water.place]==7
		if all:
			hub.cheer()
			point("reveal",3.8)
		sequence([Lines.HEART[key],Lines.HEART.all if all else Lines.HEART.flower])
		_feedback=clock
	elif clock-_feedback>1.85 and not hub.speaking():
		speak(key)
		_feedback=clock

func action(tag: String) -> void:
	if closing:return
	if tag not in ["hold","undo","redo","before","after","send","place","half","call","recover","reveal"] and not tag.begins_with("color/"):
		hub.fx("tap")
	match tag:
		"cancel":_close_modal()
		"retry":_retry()
		"hold","put","edit","copy","recover","call":_review(tag)
		"change","new":_choice()
		"pick":
			if not viewer.is_empty():
				_begin(-1,viewer)
				if book.meta.teaching:_teach()
				else:speak("free")
		"send":_release()
		"sea":
			var kept: bool=book.editing and sketch.changed()
			if _keep("sea"):
				_bay()
				if kept:speak("kept")
				elif water.crew.is_empty():speak("empty")
				else:speak("sea")
		"close":back()
		"spin":_spin()
		"resume":_page("studio");speak("front")
		"half":_flip()
		"before":slide(-1)
		"after":slide(1)
		"album":_album()
		"bottle":_album(-1,not bottled)
		"route","feed","pair","place","reveal":_activity(tag)
		_:_brush(tag)
	_refresh()

func touch(kind: String, p: Vector2) -> void:
	if closing:return
	hand.touch(self,kind,p)
	_refresh()

func listen(tag: String) -> void:
	var n := int(tag.get_slice("/",1))
	match tag.get_slice("/",0):
		"tool":say(Lines.TOOL[n])
		"width":say(Lines.WIDTH[n])
		"color":say(Lines.COLOR[n])
		"before","after":
			var at := 0 if tag=="before" else 1
			if nearby.size()>at and not nearby[at].is_empty():say(Lines.PICK[nearby[at].kind])
		"teaching","step_back","step_next":say(demo.spoken())
		"ground":speak("pen" if sketch.painting_base else "ground")
		"mirror":speak("single" if sketch.mirror else "mirror")
		"reveal":say(Lines.DISCOVER[water.place])
		"bottle":speak("album" if bottled else "bottle")
		"pick":say(Lines.PICK[viewer.kind])
		"close","cancel","recover":hub.fx("soft")
		_:
			var help := {
				"change":"choose","spin":"turn","undo":"undo","redo":"redo","send":"ready",
				"sea":"sea","new":"new","place":"visit","album":"album","call":"show",
				"route":"sea","feed":"food","pair":"pair","resume":"front","half":"turn",
				"put":"store","copy":"copy","edit":"edit","retry":"retry"
			}
			if help.has(tag):speak(help[tag])

func _sea_hint() -> void:
	if water.crew.is_empty():speak("empty");point("new");return
	match water.mode:
		"feed":
			speak("food" if _hint_index%2==0 else "sprinkle")
			point("feed_here")
		"pair":
			if water.crew.size()<2:
				speak("alone")
				point("new")
			else:
				speak("pair" if water.first<0 else "other")
				point("pair_here")
		_:
			match _hint_index%6:
				0:say(Lines.ROUTES[water.place]);point("swim_here")
				1:speak("follow");point("swim_here")
				2:speak("water");point("swim_here")
				3:say(Lines.DISCOVER[water.place]);point("reveal")
				4:speak("visit");point("place")
				5:speak("new");point("new")

func hint() -> void:
	if closing:return
	busy()
	if not modal.is_empty():
		if modal=="store":speak("store");point("hold")
		else:speak(problem if problem in ["blocked","protected","full"] else "retry");point("retry")
		return
	match page:
		"studio":
			if sketch.painting_base:
				speak("ground")
				point("color/10" if sketch.data.kind==9 else "color/5")
			elif sketch.full():speak("limit");point("send")
			elif not book.meta.teaching:
				if _hint_index%3==0:say(Lines.TOOL[sketch.tool]);point("pen_here")
				elif _hint_index%3==1:speak("hold");point("pen_here")
				else:speak("guide");point("teaching")
			elif _hint_index%3==1 and sketch.changed():speak("ready");point("send")
			elif _hint_index%3==2:speak("hold");point("pen_here")
			else:_teach()
		"choice":
			if _hint_index%2==0:speak("choose");point("slide_here")
			else:speak("pick");point("pick")
		"spin":speak("turn");point("turn_here")
		"album":
			if items.is_empty():
				speak("none" if bottled else "no_work")
				point("bottle" if bottled else "new")
			elif bottled:speak("bottle");point("recover")
			elif _hint_index%3==0:
				speak("show" if published_view else "draft")
				point("call" if published_view else "edit")
			elif _hint_index%3==1:speak("copy");point("copy")
			else:speak("album");point("slide_here")
		"sea":_sea_hint()
	_hint_index+=1

func _idle(dt: float) -> void:
	idle+=dt
	if _next_sample>=0:
		_next_sample-=dt
		if _next_sample<=0:
			_next_sample=-1.0
			if page=="studio" and book.meta.teaching:_teach(false)
	if hub.speaking():return
	if _pending_idea and idle>1.35 and page=="studio":
		_pending_idea=false
		if book.meta.teaching:_teach()
		return
	if idle<6.8 or _remind>0 or clock-_said<3.4:return
	_remind=1
	if page=="studio":
		if sketch.changed():speak("ready");point("send")
		elif book.meta.teaching:_teach()
		else:point("pen_here")
	elif page=="sea":
		var mask: int=book.meta.pearls[water.place]
		if water.crew.is_empty():point("new")
		elif water.mode=="pair" and water.first>=0:point("pair_here")
		elif mask==7:say(Lines.DISCOVER[water.place]);point("reveal")
		elif not mask&1:point("swim_here")
		elif not mask&2:point("feed")
		elif water.crew.size()<2:point("new")
		else:point("pair")
	elif page=="choice":point("pick")
	elif page=="spin":point("half")

func _spin_tick(dt: float) -> void:
	if turn_left>0:
		turn_left=maxf(0.0,turn_left-dt) if hub.motion else 0.0
		turn=fposmod(_start_angle+PI*smoothstep(0.0,1.0,1.0-turn_left/0.68),TAU)
		stage.changed()
	elif turning and hub.motion:turn=fposmod(turn+dt*0.79,TAU)

func retry_title() -> String:
	if _requested=="reopen":return "重新打开"
	if _requested=="put":return "重新确认"
	return "重试保存"

func _warn_once() -> void:
	if not _warn or clock-_note_since>8.0:
		hub.note("暂时没存好，离开前还会再试")
		_note_since=clock
	_warn=true

func tick(dt: float) -> void:
	if closing or not is_finite(dt):return
	dt=clampf(dt,0,0.1)
	clock+=dt
	hand.tick(self,dt)
	cue_age=maxf(0,cue_age-dt)
	if modal.is_empty():
		elapsed+=dt
		sample_age+=dt
		if page=="sea":
			water.tick(dt,hub.motion)
			for event in water.events:_water_event(event)
			if not water.events.is_empty():stage.changed()
			water.events.clear()
		elif page=="spin":_spin_tick(dt)
		if not hub.motion:effects.clear()
		for i in range(effects.size()-1,-1,-1):
			effects[i].age+=dt
			if effects[i].age>=effects[i].life:effects.remove_at(i)
		if hand.pressed.is_empty():_idle(dt)
		if not book.tick(dt):_warn_once()
		elif not book.dirty and not book.options_dirty:_warn=false
	stage.tick(self,dt)
	board.sync()

func back() -> bool:
	if closing:return false
	hand.cancel(self)
	if not modal.is_empty():
		_close_modal()
		return true
	match page:
		"spin":_page("studio")
		"choice":
			nearby=[]
			viewer={}
			items=[]
			_page(previous)
		"album":_bay()
		"studio":
			# 主控的返回流程会在收到 false 后再次调用 try_preserve，必要时弹出明确的保存询问。
			if not book.try_keep():return false
			_bay()
		_:return false
	return true

func try_preserve() -> bool:
	if book==null or book.abandoned:return true
	hand.cancel(self)
	return book.try_keep()

func abandon_changes() -> void:
	hand.cancel(self)
	book.discard()

func suspend() -> void:
	if closing:return
	hand.cancel(self)
	# Android 重新获得窗口时尺寸可能相同，仍需重建曾经留在离屏纹理里的内容。
	board.invalidate()
	stage.invalidate()
	if not book.try_keep():_warn_once()

func leave() -> void:
	if closing:return
	if book!=null and not book.abandoned:try_preserve()
	closing=true
