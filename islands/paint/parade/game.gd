extends RefCounted
## 光迹舞台。四件立体玩具共用一块透明画布，谱里只保存孩子自己画下的路线。
const Lines := preload("res://paint/parade/lines.gd")
const Score := preload("res://paint/parade/score.gd")
const Show := preload("res://paint/parade/show.gd")
const Hand := preload("res://paint/parade/hand.gd")
const View := preload("res://paint/parade/view.gd")
const NAMES := ["搭座彩虹桥","画一排海浪","画尖尖的折线","绕个雪花旋涡"]
const TIPS := {
	"solo":"点绿按钮 · 看它独演",
	"dots":"点亮圈圈 · 连成小路",
	"more":"从亮亮的线头接着画",
	"choose":"点另一个玩具",
	"all":"点红按钮 · 一起跳舞",
	"idea":"再试一条不同的小路"
}
var host
var score := Score.new()
var show := Show.new()
var hand := Hand.new()
var view := View.new()
var clock := 0.0
var cue := ""
var picked := false
var _hint_index := 0

func setup(owner,draft:Dictionary) -> void:
	host = owner
	score.prepare(host,draft)
	show.stop(host,score)
	_prompt()
	if score.temporary:
		host.hub.note("这里可以试画，原来的节目会保留")
		_say(Lines.GUIDE.temporary)
	elif score.restored and score.count()>0:
		_say(Lines.GUIDE.resume)
	elif host.hub.voice_enabled():
		host.hub.sequence([Lines.GUIDE.start,Lines.INVITE[host.district]])

func _say(line:String) -> void:
	if host.hub.voice_enabled():
		host.hub.say(line)

func _prompt() -> void:
	var title := ""
	match show.mode:
		"solo":title = host.actor_name(score.focus)+" · 独演"
		"all":title = "玩具们一起跳舞"
		"pause":title = "停一停 · 点小三角继续"
		"step":title = "点下一站 · 一站一站看"
		"end":title = "再演一遍，或回去画"
		_:
			if score.temporary:
				title = "试画只留到离开前"
			elif score.full(score.focus):
				title = "撤回一笔，或换个玩具"
			elif score.heads[score.focus]>0:
				title = "接着画，或点小三角"
			else:
				title = NAMES[host.district]
	host.hub.prompt("光迹舞台 · "+title)

func _edited() -> void:
	picked = false
	if not score.temporary:
		host.remember(score.snapshot())
	_prompt()

func _point_at(toy:int) -> void:
	if host.hub.motion:
		host.greet(toy)

func select(toy:int) -> void:
	if show.mode!="edit":
		show.stop(host,score)
	score.focus = toy
	picked = true
	host.hub.fx("tap")
	_point_at(toy)
	_prompt()
	_say(host.actor_name(toy))

func complete(toy:int,stroke:PackedVector2Array,tap:bool) -> void:
	score.focus = toy
	if score.full(toy):
		_prompt()
		cue = "undo"
		_say(Lines.GUIDE.full)
		return
	if not score.add(toy,stroke):
		_prompt()
		cue = "sample"
		_say(Lines.GUIDE.far)
		return
	host.hub.fx("pop")
	if host.hub.motion:
		host.hub.spark(stroke[-1])
	_point_at(toy)
	_edited()
	if not host.hub.speaking():
		if score.heads[toy]==1:
			_say(Lines.HEART.first)
		elif score.heads[toy]==2:
			_say(Lines.HEART.link if tap else Lines.HEART.bend)

func _rewind(redo:bool) -> void:
	if score.rewind(redo):
		host.hub.fx("book")
		cue = "" if redo else "redo"
		_edited()
		_say(Lines.GUIDE.redo if redo else Lines.GUIDE.undo)
	else:
		cue = "sample" if not redo else ""
		_say(Lines.GUIDE.all_here if redo else Lines.GUIDE.empty)

func _play(group:bool) -> void:
	picked = false
	if not show.start(host,score,group):
		cue = "sample"
		_say(Lines.GUIDE.empty)
		return
	if show.mode=="end":
		_finish()
		return
	host.hub.fx("snap")
	_prompt()
	if show.mode=="step":
		_say(Lines.GUIDE.step)
	else:
		_say(Lines.HEART.together if group else Lines.HEART.solo)

func _next() -> void:
	if show.mode=="end":
		_play(show.together)
		return
	if show.mode=="step":
		show.advance(host,score)
	elif show.mode in ["solo","all","pause"]:
		show.toggle_pause()
	else:
		return
	if show.mode=="end":
		_finish()
	else:
		host.hub.fx("tap")
		_prompt()

func _finish() -> void:
	_prompt()
	host.hub.fx("pop")
	if host.hub.motion:
		for i in show.crew:
			host.hub.spark(show.markers[i])
	if not host.hub.speaking():
		_say(Lines.HEART.dance if show.together else Lines.HEART.arrived)

func action(tag:String) -> void:
	if tag.begins_with("card"):
		select(int(tag.right(1)))
	elif tag=="close":
		host.hub.fx("soft")
		suspend()
	elif tag=="next":
		_next()
	elif show.mode=="edit":
		match tag:
			"undo","redo":_rewind(tag=="redo")
			"solo","all":_play(tag=="all")

func touch(kind:String,p:Vector2) -> void:
	if kind=="down":
		if cue!="":
			_prompt()
		cue = ""
		_hint_index = 0
	hand.touch(self,kind,p)

func tick(dt:float) -> void:
	if not is_finite(dt) or dt<=0.0:
		return
	if host.hub.motion:
		clock = fposmod(clock+dt,120.0)
	var was := show.mode
	show.tick(host,score,dt)
	if was!=show.mode:
		if show.mode=="end":
			_finish()
		else:
			_prompt()

func draw(surface) -> void:
	view.paint(surface,self)

func hint() -> void:
	if show.mode!="edit":
		cue = "next"
		var key:String = {"pause":"pause","step":"step","end":"finish"}.get(show.mode,"playing")
		_say(Lines.GUIDE[key])
		return
	if score.full(score.focus):
		cue = "undo"
		_say(Lines.GUIDE.full)
		return
	var tags := ["sample","dots","choose"] if score.heads[score.focus]==0 else ["solo","more","dots","choose","all","idea"]
	cue = tags[_hint_index%tags.size()]
	_hint_index += 1
	if not score.temporary:
		host.hub.prompt("光迹舞台 · "+str(TIPS.get(cue,NAMES[host.district])))
	match cue:
		"sample":_say(Lines.INVITE[host.district])
		"idea":_say(Lines.ANOTHER[host.district])
		"all":_say(Lines.GUIDE.together)
		_:
			_say(Lines.GUIDE[cue])

func suspend() -> void:
	hand.cancel(self)
	show.stop(host,score)
	picked = false
	cue = ""
	_hint_index = 0
	_prompt()

func back() -> bool:
	if hand.pressed!="":
		hand.cancel(self)
		return true
	if show.mode!="edit":
		suspend()
		return true
	return false

func changed_cast() -> void:
	suspend()
	_say(Lines.GUIDE.cast)

func diagnostic() -> String:
	var phase := "ink" if hand.dragged else show.mode
	var suffix := "_t" if score.temporary else ("_r" if score.restored else "")
	return "paint_%s_%d_%d_%d%s" % [phase,score.focus,score.heads[score.focus],score.count(),suffix]
