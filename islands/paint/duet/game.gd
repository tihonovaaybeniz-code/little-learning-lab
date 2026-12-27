extends "res://common/surface.gd"
const Meeting = preload("res://paint/duet/meeting.gd")
const Stage = preload("res://paint/duet/stage.gd")
## 光影小窗。合窗前两个人各有一本撤销记录，合窗后各自转一片真实的窗轮。
const Layout = preload("res://paint/duet/layout.gd")
const Lines = preload("res://paint/duet/lines.gd")
const Glass = preload("res://paint/duet/glass.gd")
const Fingers = preload("res://paint/duet/fingers.gd")
const Studio = preload("res://paint/duet/studio.gd")
const Vault = preload("res://paint/duet/vault.gd")
const Themes = preload("res://paint/duet/themes.gd")
const HOLDER := {"idea":"idea","ghost":"ghost","join":"over","shelf":"collection",
	"sun":"light","peek":"edge","edit":"edit","new":"new","prev":"prev","next":"next",
	"return":"return","repeat":"wheel","undo":"undo","redo":"redo"}
const TOOLS := [["ribbon","pearls"],["wire","gems"]]
const LIGHT := ["day","night","pink"]
const TOOL_FX := ["brush","bubble","stamp"]
var hub
var desk: Studio
var fingers := Fingers.new()
var world := 0
var page := "edit"
var first_visit := false
var resumed := false
var completed := false
var viewed := {}
var cards := []
var rank := 0
var joined := 0.0
var peeking := false
var lean := 0.0
var clock := 0.0
var cue := ""
var cue_age := 0.0
var pressed_time := [0.0,0.0]
var stage
var meeting: Meeting
var glint := {}
var encounters := 0
var _quiet := 0.0
var _idle := 0.0
var _tips := {}
var _left := false
var _turn_pair := false
var _last_hold := -10.0
var _speech_keys := {}

func setup(host, lesson: Dictionary) -> void:
	hub=host
	world=clampi(int(lesson.world_index),0,19)
	meeting=Meeting.new(world)
	desk=Studio.new(Vault.new(String(lesson.storage).path_join("duet"),world))
	first_visit=desk.vault.last()<0 and not desk.vault.blocked
	resumed=desk.resumed
	page="lit" if desk.lit else "edit"
	joined=1.0 if desk.lit else 0.0
	cards=desk.vault.shelf()
	_speech_keys=Lines.GUIDE.duplicate()
	_speech_keys.merge(Lines.HEART)
	if DisplayServer.get_name()!="headless":
		stage=Stage.new()
		add_child(stage)
		stage.mount(self)
	_prompt()
	if not desk.issue.is_empty():
		_notice(desk.issue)
	elif first_visit:
		hub.sequence([Lines.GUIDE.start,topic(3)])
		_demo("pair")
	elif desk.lit:
		_say("hello")
		_demo("turn")
	else:
		_say("again")
		_demo(_next_demo())
	_refresh()

func diagnostic() -> String:
	var view := current()
	return "%s_w%d_first%d_done%d_resume%d_l%d_r%d_n%d_a%d_b%d_light%d_side%d"%[
		page,world+1,int(first_visit),int(completed),int(resumed),
		view.marks[0].size(),view.marks[1].size(),cards.size(),
		view.angles[0],view.angles[1],view.light,int(peeking)]

func current() -> Dictionary:
	return viewed if page=="shelf" else desk.glass.work

func topic(index: int) -> String:
	return Lines.ISLANDS[world][index]

func angle_for(side: int) -> float:
	var fp := fingers.for_side(side,"turn")
	var delta: float=fp.delta if not fp.is_empty() and not fp.bad else 0.0
	return Glass.angle(current().angles[side])+delta

func motion() -> bool:return hub.motion

func _refresh() -> void:
	if stage!=null:stage.refresh()
	queue_redraw()

func _demo(tag: String) -> void:
	cue=tag
	cue_age=0
	_refresh()

func _next_demo() -> String:
	if page!="edit":return "turn"
	var ink_layers: Array=desk.glass.work.marks
	if ink_layers[0].is_empty():return "pair" if ink_layers[1].is_empty() else "left"
	return "right" if ink_layers[1].is_empty() else "join"

func _prompt() -> void:
	var name_: String=topic(1)
	match page:
		"edit":
			match _next_demo():
				"pair":hub.prompt(name_+" · 两边各画一笔",1,3)
				"left":hub.prompt(name_+" · 左边也画一笔",2,3)
				"right":hub.prompt(name_+" · 右边也画一笔",2,3)
				_:hub.prompt(name_+" · 点小灯合窗",3,3)
		"lit":hub.prompt(name_+" · 拨动两边的小轮")
		"shelf":hub.prompt("%s · 灯架 %d / %d"%[name_,rank+1,cards.size()])

func _say(key: String) -> void:
	hub.say(_speech_keys[key])

func _notice(key: String) -> void:
	var notes := {"protected":"已保护暂时打不开的小窗","retry":"还没存好，请留点空间再试",
		"full":"本岛灯架已满，可以接着画","recovered":"已从备用记录找回小窗"}
	hub.note(notes.get(key,notes.retry))
	_say(key if notes.has(key) else "retry")
	_refresh()

func hint() -> void:
	_idle=0
	if page!="edit":
		_demo("turn")
		hub.sequence([Lines.GUIDE.turn,topic(7)])
		return
	var goal := _next_demo()
	_demo(goal)
	match goal:
		"pair":hub.sequence([topic(4),topic(5)])
		"left":hub.sequence([Lines.GUIDE.left,topic(4)])
		"right":hub.sequence([Lines.GUIDE.right,topic(5)])
		"join":_say("ready")

func _tell(fp: Dictionary) -> void:
	# 两人同时长按也只抢占一次语音通道；两个按键松手都不会执行。
	if clock-_last_hold<.28:return
	_last_hold=clock
	match fp.kind:
		"turn":_say("turn_left" if fp.side==0 else "turn_right")
		"line","bead":_say(TOOLS[fp.side][Layout.TOOLS.find(fp.kind)])
		"stamp":hub.say(topic(4+fp.side))
		"hue":hub.say(Lines.COLORS[fp.index])
		_:
			if HOLDER.has(fp.kind):_say(HOLDER[fp.kind])
	hub.fx("soft")

func _begin(id: int, p: Vector2) -> void:
	if not p.is_finite() or fingers.active.has(id):return
	# 合窗演出时没有可点的新窗，避免画完后一串残余触摸翻页。
	if joined>0.0 and joined<1.0:return
	var hit := Layout.hit(page,p,cards.size()>1)
	if hit.is_empty():return
	if hit.kind=="join" and fingers.any("draw"):
		if _quiet<=0:
			_say("wait")
			_quiet=1.0
		return
	var fp := fingers.start(id,hit,p)
	if fp.is_empty():return
	glint={}
	cue=""
	_idle=0
	if fp.kind=="draw":
		if not desk.glass.begin(fp.side,p):
			fingers.remove(id)
			_say("limit")
			_demo("undo"+str(fp.side))
			return
		hub.fx(TOOL_FX[desk.glass.work.tools[fp.side]])
	elif fp.kind=="turn":
		hub.fx("roll")
	if fp.side>=0:pressed_time[fp.side]=.18
	_refresh()

func contact(id: int, kind: String, p: Vector2) -> void:
	if _left or desk.abandoned:return
	if kind=="down":
		_begin(id,p)
		return
	if not fingers.active.has(id) or kind not in ["up","move","cancel"]:return
	var fp: Dictionary=fingers.active[id]
	_idle=0
	if kind=="cancel" or not p.is_finite():
		_cancel(id)
		return
	# 丢帧后只收到抬手，先补判停留时间，避免抖动把试听误认成拨动。
	if kind=="up" and fp.kind=="turn" and fp.seed.distance_to(p)<29 and Fingers.check_hold(fp,0.0):
		_tell(fp)
	Fingers.advance(page,fp,p,cards.size()>1)
	if fp.kind=="draw":
		if desk.glass.move(fp.side,p):
			if _quiet<=0 and fp.far>18:
				hub.fx(TOOL_FX[desk.glass.work.tools[fp.side]])
				_quiet=.32
	elif Fingers.check_hold(fp,0.0):_tell(fp)
	if kind=="up":
		fingers.remove(id)
		if fp.kind=="draw":_commit(fp)
		elif not fp.bad and not fp.heard:
			if fp.kind=="turn":_turn(fp)
			else:_tap(fp)
	_refresh()

func _cancel(id: int) -> void:
	var fp: Dictionary=fingers.active[id]
	if fp.kind=="draw":desk.glass.end(fp.side,false)
	fingers.remove(id)
	_refresh()

func _clear() -> void:
	for id in fingers.active.keys():_cancel(id)
	glint={}
	cue=""
	_idle=0

func _page(next: String, animate: bool = false) -> void:
	_clear()
	page=next
	peeking=false
	lean=0.0
	var aim := 0.0 if page=="edit" else 1.0
	if not animate or not motion():joined=aim
	elif aim!=joined:joined=.001 if aim>0 else .999
	_prompt()
	_refresh()

func _met(side: int, mark: Dictionary) -> bool:
	# 只对明确相交的两根线报“碰面”，不把圆形外包框当成镂空图案的实心部分。
	if mark.tool!=0 or not current().ghost:return false
	var tip: Vector2=mark.points[-1].rotated(angle_for(side))
	var other := 1-side
	var phi := angle_for(other)
	for prior in current().marks[other]:
		if prior.tool!=0:continue
		for k in prior.copies:
			var seek := tip.rotated(-phi-TAU*k/prior.copies)
			var last: Vector2=prior.points[0]
			for now in prior.points:
				var nearest: Vector2=Geometry2D.get_closest_point_to_segment(seek,last,now) if now!=last else now
				if seek.distance_squared_to(nearest)<169.0:return true
				last=now
	return false

func _commit(fp: Dictionary) -> void:
	var side: int=fp.side
	var ready := Glass.ready(current())
	var longer: bool=desk.glass.long_line[side]
	var mark := desk.glass.end(side,true)
	if mark.is_empty():return
	fingers.acknowledge(fp)
	desk.change()
	_prompt()
	var end: Vector2=Layout.CENTERS[side]+mark.points[-1].rotated(angle_for(side))
	if motion():hub.spark(end,Layout.SWATCH[mark.hue])
	pressed_time[side]=.36
	if longer:
		_say("length")
		return
	if not ready and Glass.ready(current()):
		if fp.peer_done:hub.sequence([Lines.HEART.both,Lines.GUIDE.ready])
		else:_say("ready")
		_demo("join")
	elif not ready and current().marks[side].size()==1 and not fingers.any("draw"):
		var needed := _next_demo()
		_demo(needed)
		if mark.points.size()==1 and mark.tool!=2:hub.sequence([Lines.HEART.dot,Lines.GUIDE[needed]])
		else:_say(needed)
	elif mark.copies>1 and not _tips.has("repeat"):
		_tips.repeat=true
		_say("repeat")
	elif not _tips.has("met") and _met(side,mark):
		_tips.met=true
		_say("touch")

func _turn(fp: Dictionary) -> void:
	var side: int=fp.side
	var jump := roundi(fp.delta*Glass.SPINS/TAU) if fp.drag else (10 if side==0 else -10)
	if jump==0:return
	fingers.acknowledge(fp)
	var data := current()
	var old: int=data.angles[side]
	data.angles[side]=posmod(old+jump,Glass.SPINS)
	if page=="lit":desk.change()
	pressed_time[side]=.30
	var met := false
	if not peeking and lean==0.0 and not fingers.any("turn"):
		glint=meeting.find(data,side,old)
		if not glint.is_empty():
			glint.t=0.0
			encounters+=1
			met=true
			if motion():hub.spark(Layout.TOY+glint.p,glint.color)
	hub.fx("yes" if met else "toy")
	if fp.peer_done and not _turn_pair and not fingers.any("turn"):
		_say("match")
		_turn_pair=true
	elif met and not _tips.has("touch"):
		_tips.touch=true
		_say("touch")
	elif not _tips.has("turn") and not fingers.any("turn"):
		_tips.turn=true
		hub.say(topic(7))

func _tap(fp: Dictionary) -> void:
	var side: int=fp.side
	var data := current()
	hub.fx("tap")
	match fp.kind:
		"line","bead","stamp":
			var tool := Layout.TOOLS.find(fp.kind)
			data.tools[side]=tool
			desk.change()
			if tool==2:
				hub.say(topic(4+side))
				_demo("left" if side==0 else "right")
			else:_say(TOOLS[side][tool])
		"hue":
			data.hues[side]=fp.index
			desk.change()
			hub.fx("mix")
			hub.say(Lines.COLORS[fp.index])
		"repeat":
			data.repeat[side]=not data.repeat[side]
			desk.change()
			_say("wheel" if data.repeat[side] else "single")
		"ghost":
			data.ghost=not data.ghost
			desk.change()
			_say("see" if data.ghost else "self")
		"undo","redo":
			if not desk.glass.undo(side,fp.kind=="redo"):
				_say("empty_"+fp.kind)
				return
			desk.change()
			hub.fx("page")
			_prompt()
		"idea":
			_demo("idea")
			hub.sequence([topic(4),topic(5)])
		"join":
			if not Glass.ready(data):
				hint()
				return
			if not desk.light_up():
				_notice(desk.issue)
				return
			completed=true
			cards=desk.vault.shelf()
			_page("lit",true)
			hub.cheer()
			hub.fx("win")
			hub.sequence([topic(6),Lines.GUIDE.turn])
			_demo("turn")
		"edit":
			if not desk.split():
				_notice(desk.issue)
				return
			_page("edit",true)
			hub.fx("door")
			_say("again")
		"new":
			if not desk.next():
				_notice(desk.issue)
				return
			_page("edit",true)
			hub.fx("door")
			_say("fresh")
			_demo("pair")
		"peek":
			peeking=not peeking
			if not motion():lean=1.0 if peeking else 0.0
			_say("edge" if peeking else "face")
		"sun":
			data.light=(data.light+1)%3
			if page=="lit":desk.change()
			hub.fx("soft")
			_say(LIGHT[data.light])
		"shelf":
			if not desk.preserve():
				_notice(desk.issue)
				return
			cards=desk.vault.shelf()
			if cards.is_empty():
				_say("empty")
				_demo(_next_demo())
				return
			if _show(0):_say("only" if cards.size()==1 else "browse")
		"prev","next":
			var delta := -1 if fp.kind=="prev" else 1
			_show(posmod(rank+delta,cards.size()))
		"return":back()

func _show(index: int) -> bool:
	# 回顾时转动的是独立读出的副本。离开灯架，之前的画和转角保持不变。
	var view := desk.visit(cards[index])
	if view.is_empty():
		_notice("protected")
		return false
	viewed=view
	rank=index
	_page("shelf")
	hub.fx("page")
	return true

func tick(dt: float) -> void:
	if _left or desk.abandoned:return
	if not is_finite(dt) or dt<0:return
	clock+=dt
	_quiet=maxf(0,_quiet-dt)
	var frame := false
	for fp in fingers.active.values():
		if Fingers.check_hold(fp,dt):
			_tell(fp)
			frame=true
	# 机关运动可以省略，灯架、角度和光色的切换不依赖动画结束或配音播完。
	var aim := 0.0 if page=="edit" else 1.0
	var side_aim := 1.0 if peeking else 0.0
	if joined!=aim:
		joined=move_toward(joined,aim,dt/.72) if motion() else aim
		if joined==1.0 and motion():
			hub.spark(Layout.TOY+Vector2(142,-139),Themes.lacquer(world,0))
			hub.spark(Layout.TOY+Vector2(-142,-139),Themes.lacquer(world,1))
		frame=true
	if lean!=side_aim:
		lean=move_toward(lean,side_aim,dt/.48) if motion() else side_aim
		frame=true
	for i in 2:
		if pressed_time[i]>0:
			pressed_time[i]=maxf(pressed_time[i]-dt,0.0)
			frame=true
	if not glint.is_empty():
		glint.t+=dt
		if glint.t>.68:glint={}
		frame=true
	if not cue.is_empty() and joined==aim:
		cue_age+=dt
		if cue_age>4.1:
			cue=""
			frame=true
		elif motion():frame=true
	if fingers.active.is_empty() and not hub.speaking() and cue.is_empty() and joined==aim:
		_idle+=dt
		if _idle>=8.0:
			_demo(_next_demo())
			_idle=0.0
	if not desk.tick(dt):_notice(desk.issue)
	if frame:_refresh()
	if stage!=null:stage.tick(dt)

func back() -> bool:
	_clear()
	if page=="shelf":
		viewed={}
		_page("lit" if desk.lit else "edit")
		hub.fx("page")
		return true
	return false

func suspend() -> void:
	_clear()
	if not desk.preserve():_notice(desk.issue)

func try_preserve() -> bool:
	return desk.preserve()

func abandon_changes() -> void:
	_clear()
	desk.abandon()

func leave() -> void:
	if _left:return
	_clear()
	if not desk.abandoned:desk.preserve()
	_left=true
	if stage!=null:stage.stop()
