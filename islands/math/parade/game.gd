extends RefCounted
## 规律舞会。学舞与自己编各用一份节目，四个位置始终指向主控交来的真实玩具。
const Score = preload("res://math/parade/score.gd")
const Controls = preload("res://math/parade/controls.gd")
const Dance = preload("res://math/parade/dance.gd")
const Lines = preload("res://math/parade/lines.gd")
const View = preload("res://math/parade/view.gd")
var host
var score := Score.new()
var hand := Controls.new()
var dance := Dance.new()
var view := View.new()
var chosen := -1
var swapping := false
var first := -1
var assist := false
var retry := false
var clock := 0.0
var idle := 0.0
var finished := false

func setup(owner,draft:Dictionary) -> void:
	host = owner
	score.open(host.district,draft)
	_open_page()
	if score.protected:
		host.hub.note("先试跳一支，原来的舞会留着")

func _open_page() -> void:
	dance.settle(host,score)
	chosen = score.row().find(-1)
	_prompt()
	host.hub.say(_question())

func _question() -> String:
	if score.free:
		if score.steps == Score.BLANK:
			return Lines.GUIDE.compose
		return Lines.GUIDE.show if chosen < 0 else Lines.GUIDE.edit
	if chosen < 0:
		return Lines.GUIDE.replay
	if score.district == 0 and score.page == 0:
		return Lines.GUIDE.start
	if score.district == 3:
		return Lines.INVENT[score.rule()]
	return Lines.ASK[score.rule()]

func _prompt() -> void:
	var title := "规律舞会 · "+str(Score.TITLES[score.rule()])
	if swapping:
		title = "点两个玩具换位置" if first < 0 else "再点一个玩具换位置"
	elif dance.playing:
		title = "舞伴一起跳" if dance.kind == "pair" else "从左往右，一个接一个"
	elif finished:
		var pattern := Score.pattern_of(score.row())
		title = ["两个动作轮流来","两个一对，找到舞伴啦","从两边看都一样","四个玩具一起跳"][pattern] if pattern >= 0 else "我的舞会 · 再跳一次"
	elif score.free:
		title = "点玩具改动作，点三角开演" if chosen < 0 else "自己编 · 选一个动作"
	elif chosen < 0:
		title = "再演一次，或换支舞"
	elif assist:
		title = "给戴皇冠的玩具选动作"
	host.hub.prompt(title)

func _remember() -> void:
	# 无法识别的旧节目只允许临时试跳，主控不接收替代数据。
	if not score.protected:
		host.remember(score.encode())

func hint() -> void:
	if swapping:
		host.hub.say(Lines.GUIDE.change if first < 0 else Lines.GUIDE.other)
	elif dance.playing:
		host.hub.say(Lines.GUIDE.join if dance.kind == "pair" else Lines.GUIDE.watch)
	elif chosen < 0 or score.free:
		assist = true
		host.hub.say(_question())
	else:
		assist = true
		var mate := Score.partner(score.rule(),chosen)
		host.hub.sequence([Lines.GUIDE.match if score.row()[mate] >= 0 else _question(),Lines.GUIDE.choose])
		_prompt()

func suspend() -> void:
	hand.cancel()
	_leave_swap()
	dance.settle(host,score)
	host.hub.sequence([])
	_prompt()

func changed_cast() -> void:
	suspend()
	host.hub.say(Lines.FRIEND.ready)

func back() -> bool:
	var consumed := dance.playing or swapping or hand.held >= 0
	suspend()
	return consumed

func _leave_swap() -> void:
	swapping = false
	first = -1

func tick(dt:float) -> void:
	if host.hub.motion:
		clock += dt
	if not dance.active.is_empty():
		var phase := dance.tick(host,score,dt)
		if phase == "pair":
			_prompt()
		elif phase == "finish":
			finished = dance.complete
			if finished:
				var pattern := Score.pattern_of(score.row())
				if not host.hub.speaking():
					if pattern in [0,1,2]:
						host.hub.say(Lines.FOUND[pattern])
					else:
						host.hub.say(Lines.FRIEND.together if pattern == 3 else Lines.FRIEND.ours)
			else:
				assist = true
				host.hub.say(Lines.FRIEND.turn)
			_prompt()
		return
	if hand.held < 0 and not swapping:
		idle += dt
		if idle >= 5.5 and not assist:
			assist = true
			_prompt()

func _prepare() -> void:
	if not dance.active.is_empty():
		dance.settle(host,score)
	assist = false
	retry = false
	finished = false
	idle = 0.0

func touch(kind:String,p:Vector2) -> void:
	if kind == "cancel" or not is_finite(p.x) or not is_finite(p.y):
		hand.cancel()
		return
	if kind == "down":
		idle = 0.0
		hand.press(p,dance.playing)
		return
	if hand.held < 0 or kind not in ["move","up"]:
		return
	# 某些手机同帧只有按下和松开，松开时仍用最终坐标检查一次拖放。
	hand.move(p,score.free)
	if kind != "up":
		return
	var key := hand.held
	var target := hand.hover
	var stop := hand.stopping
	var tap := hand.tapped()
	hand.cancel()
	if target >= 0 and target != key:
		_prepare()
		if Controls.tile(key):
			_leave_swap()
			_place(target,key-Controls.ACTION)
		else:
			_swap(key,target)
	elif tap:
		_prepare()
		if key < 4:
			_visit(key)
		elif Controls.tile(key):
			_leave_swap()
			_place(chosen,key-Controls.ACTION)
		else:
			_command(key,stop)

func _command(key:int,stop:bool) -> void:
	var was_swapping := swapping
	_leave_swap()
	match key:
		Controls.MODE:
			score.free = not score.free
			host.hub.fx("book")
			_open_page()
		Controls.EXTRA:
			host.hub.fx("tap")
			if score.free:
				swapping = not was_swapping
				_prompt()
				hint()
			else:
				score.page = (score.page+1)%3
				_open_page()
		Controls.UNDO:
			if score.undo():
				_remember()
				chosen = score.row().find(-1)
				dance.settle(host,score)
				host.hub.fx("soft")
				host.hub.say(Lines.FRIEND.undo)
			else:
				host.hub.say(_question())
			_prompt()
		Controls.PLAY:
			if stop:
				host.hub.say(Lines.FRIEND.cancel)
				_prompt()
			else:
				_play(-1)

func _visit(slot:int) -> void:
	if swapping:
		if first >= 0 and first != slot:
			_swap(first,slot)
			return
		first = slot if first < 0 else -1
		dance.try_move(host,score,[slot],-1)
		_prompt()
		hint()
		return
	var step:int = score.row()[slot]
	if step < 0 or score.free:
		chosen = slot
	if step < 0:
		host.hub.say(Lines.GUIDE.choose)
	else:
		host.hub.say(Lines.MOVES[step])
	dance.try_move(host,score,[slot],step)
	_prompt()

func _swap(a:int,b:int) -> void:
	_leave_swap()
	if not score.swap_slots(a,b):
		return
	if chosen == a or chosen == b:
		chosen = b if chosen == a else a
	_remember()
	dance.exchange(host,score,a,b)
	host.hub.say(Lines.FRIEND.swapped)
	_prompt()

func _place(slot:int,step:int) -> void:
	# 作品完整后没有待填位置，轻点下方图案可以临时指挥齐舞，不改节目。
	if slot < 0:
		dance.try_move(host,score,[0,1,2,3],step)
		host.hub.say(Lines.MOVES[step])
		_prompt()
		return
	if not score.free and score.row()[slot] >= 0:
		_visit(slot)
		return
	var changed := score.set_step(slot,step)
	if changed:
		_remember()
		if host.hub.motion:
			host.hub.spark(host.origin(slot)+Vector2(0,-15))
	if score.free:
		chosen = score.steps.find(-1)
		dance.try_move(host,score,[slot],step)
		host.hub.say(Lines.GUIDE.show if changed and chosen < 0 else Lines.MOVES[step])
	elif changed:
		chosen = score.row().find(-1)
		if chosen < 0:
			_play(slot)
			return
		dance.try_move(host,score,[slot],step)
		host.hub.say(Lines.GUIDE.next)
	else:
		# 先让孩子看到自己选的动作，再沿彩带对照舞伴。错误尝试永远不占格。
		assist = true
		retry = true
		chosen = slot
		dance.try_move(host,score,[slot],step)
		var buddy := Score.partner(score.rule(),slot)
		host.hub.say(Lines.GUIDE.match if score.row()[buddy] >= 0 else Lines.GUIDE.different)
	_prompt()

func _play(last:int) -> void:
	if score.row() == Score.BLANK:
		assist = true
		host.hub.say(Lines.GUIDE.choose)
	else:
		# 试听结束后继续填空，避免之前试听过的已填玩具抢走皇冠。
		if score.free and chosen >= 0 and score.steps[chosen] >= 0:
			chosen = score.steps.find(-1)
		dance.start(host,score,last)
		if last >= 0:
			host.hub.say(Lines.FRIEND.found)
		else:
			host.hub.say(Lines.GUIDE.watch if dance.complete else Lines.GUIDE.demo)
	_prompt()

func diagnostic() -> String:
	var code := ""
	for step in score.row():
		code += "x" if step < 0 else str(step)
	var mode := "g"+str(score.page)
	if score.free:
		mode = "f"
		for actor in score.order:
			mode += str(actor)
	var phase := "edit" if chosen >= 0 else "ready"
	if swapping:
		phase = "swap" if first < 0 else "other"
	elif dance.playing:
		phase = dance.kind
	elif finished:
		phase = "done"
	elif retry:
		phase = "retry"
	elif hand.dragging:
		phase = "drag"
	var suffix := "_safe" if score.protected else ("_r" if score.restored else "")
	return "dance%d_%s_%s_%s%s"%[score.district,mode,code,phase,suffix]

func draw(surface) -> void:
	view.draw(surface,self)
