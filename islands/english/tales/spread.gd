extends "res://common/surface.gd"
## 一次按下到抬起是一笔。擦雾、跳荷叶等允许一笔经过多处，取消时整笔都不落档。
const Moves := preload("res://english/tales/moves.gd")
const Layout := preload("res://english/tales/layout.gd")
const Paper := preload("res://english/tales/paper.gd")
const Stack := preload("res://common/tales/stack.gd")
# 实时眨眼、摆动、流光和齿轮不进入静态纸片。
const LIVE := ["bunny","bear","radio","train","house","drizzle","crab","gear",
	"bell","bird","tail","lotus","pad","frog","drumsticks","cake","dozing_sun","bee",
	"water","bloomer","pearl","fish","boat","heart","pennant","ball","cat","sailboat","moon"]

var host
var island := 0
var page_number := 0
var script_data := {}
var scene := ""
var actions := []
var taken := []
var layout := Layout.new()
var paper := Paper.new()
var layers:Stack

# progress 仅控制美术运动。完成条件始终由已经提交的 taken 判断。
var progress := []
var flights := {}
var clock := 0.0
var idle := 0.0
var guide_left := 0.0
var blank_taps := 0
var _blank_down := false
var echo_time := 0.0
var echo_word := ""
var echo_pos := Vector2.ZERO
var grab := -1
var origin := Vector2.ZERO
var finger := Vector2.ZERO
var travel := 0.0
var hold := 0.0
var started_right := false
var held_word := ""
var staged := []

func setup(reader, world:int, page:int, data:Dictionary, saved:Dictionary) -> void:
	host = reader
	island = world
	page_number = page
	script_data = data
	scene = data.scene
	actions = Moves.for_scene(scene)
	taken = Moves.restore(saved,scene,actions)
	progress.resize(actions.size())
	for i in actions.size():
		progress[i] = 1.0 if i in taken else 0.0
	flights.clear()
	cancel()
	clock = 0
	idle = 0
	guide_left = 0
	blank_taps = 0
	echo_time = 0
	echo_word = ""
	layout.setup(self)
	paper.setup(self)
	if is_inside_tree():
		layers=Stack.new()
		layers.setup(self,_paper)
		_layers()
	queue_redraw()

func finished() -> bool:
	return not actions.is_empty() and taken.size() == actions.size()

func snapshot() -> Dictionary:
	return {"version":1, "scene":scene, "taken":taken.duplicate()}

func tick(dt:float) -> void:
	if not is_finite(dt) or dt <= 0.0:
		return
	if host.motion:
		clock += dt
	guide_left = maxf(0.0, guide_left-dt)
	echo_time = maxf(0.0, echo_time-dt)
	if grab >= 0:
		hold += dt
	elif not finished() and not host.speaking():
		idle += dt
	for i in taken:
		if progress[i] < 1.0:
			var duration := .64 if actions[i].kind in Moves.MOVABLE else .46
			if scene in ["pour","sled","ferry","yo_mail"]:
				duration = .84
			if not host.motion:
				duration = .12
			progress[i] = minf(1.0,progress[i]+dt/duration)
			if progress[i] >= 1.0:
				flights.erase(i)
	if layers!=null:_layers()

func choices() -> Array:
	return Moves.available(scene,actions,taken)

func hint() -> void:
	if finished():
		return
	blank_taps = 0
	guide_left = 2.8
	idle = 0.0

func cancel() -> void:
	grab = -1
	held_word = ""
	hold = 0.0
	travel = 0.0
	started_right = false
	_blank_down = false
	staged.clear()

func touch(kind:String, p:Vector2) -> void:
	# 越过书页边界就放下物件，手指从字幕或翻页按钮折返也不会误交一笔。
	if kind == "cancel" or not p.is_finite() or not Moves.PAGE.has_point(p):
		cancel()
		return
	match kind:
		"down":
			cancel()
			origin = p
			finger = p
			grab = Moves.nearest(actions,choices(),p)
			if grab < 0:
				held_word = layout.listen(p)
				if not finished() and held_word.is_empty():
					# 纸内空白轻点不重置静置计时，连续点空 2 次无声点亮手势指引。
					_blank_down = true
					return
				blank_taps = 0
				idle = 0
				guide_left = 0
				return
			blank_taps = 0
			idle = 0
			guide_left = 0
			var a:Dictionary = actions[grab]
			started_right = a.kind == "join" and p.distance_to(a.b) < p.distance_to(a.a)
			if a.kind == "sweep":
				staged.append(grab)
			# 快速重复点同一机关时，前一次动作直接收尾，下一次不必等待动画。
			for done in taken:
				progress[done] = 1.0
			flights.clear()
		"move":
			if _blank_down:
				travel += finger.distance_to(p)
				finger = p
				return
			_track(p)
		"up":
			if _blank_down:
				travel += finger.distance_to(p)
				finger = p
				var blank_tap := travel < 42.0 and not finished()
				cancel()
				if blank_tap:
					blank_taps += 1
					if blank_taps >= 2:
						blank_taps = 0
						guide_left = 2.8
						host.fx("soft")
				return
			_track(p)
			if grab >= 0:
				_release()
			elif not held_word.is_empty() and travel < 42:
				_echo(held_word,p)
			cancel()

func _track(p:Vector2) -> void:
	if grab < 0 and held_word.is_empty():
		return
	var last := finger
	travel += last.distance_to(p)
	finger = p
	if grab < 0:
		return
	# 支持触屏低采样率。一笔横擦按整个线段判定，经过的雾片不会被漏掉。
	if actions[grab].kind == "sweep":
		for i in choices():
			var a:Dictionary = actions[i]
			var near := Geometry2D.get_closest_point_to_segment(a.a,last,p)
			if i not in staged and near.distance_to(a.a) <= a.r * .86:
				staged.append(i)
	elif actions[grab].kind == "path":
		while grab+1 < actions.size() and actions[grab+1].kind == "path":
			var a:Dictionary = actions[grab]
			if not _arrived(a,p):
				break
			staged.append(grab)
			grab += 1
			origin = actions[grab].a

func _arrived(a:Dictionary, p:Vector2) -> bool:
	var along := Moves.along(a,p)
	if along < .42:
		return false
	if p.distance_to(a.b) <= a.reach:
		return true
	var direction:Vector2 = (a.b - a.a).normalized()
	return along >= .71 and absf((p-a.a).cross(direction)) < a.reach

func _accept(a:Dictionary) -> bool:
	# 简单点按与手势等价，颤抖的小手也能玩。明显拖往别处的物件会放回原处。
	var delta := finger - origin
	if travel < 35.0:
		return true
	match a.kind:
		"carry":
			return finger.distance_to(a.b) <= a.reach or _drag_point(a).distance_to(a.b) <= a.reach
		"lift":
			var axis:Vector2 = (a.b - a.a).normalized()
			return delta.dot(axis) >= 29 and absf(delta.cross(axis)) < 125
		"path":
			return _arrived(a,finger)
		"join":
			return delta.x * (-1 if started_right else 1) > 39 and absf(delta.y) < 130
		"spin","shake":
			return finger.distance_to(a.a) < a.r + 82
		"press","beat","squeeze":
			return finger.distance_to(a.a) <= a.r * 1.35
	return false

func _release() -> void:
	var action:Dictionary = actions[grab]
	if action.kind != "sweep" and _accept(action):
		staged.append(grab)
		if action.kind == "carry" and travel >= 35:
			flights[grab] = _drag_point(action)
	if staged.is_empty():
		hint()
		host.fx("soft")
		return
	for i in staged:
		if i in taken:
			continue
		progress[i] = minf(.87,_preview(i)) if i == grab and action.kind not in ["carry","sweep"] else 0.0
		# 中间几步已被手指走过，保留最后一次动作的落点动画。
		if action.kind == "path" and i != grab:
			progress[i] = 1.0
		taken.append(i)
	if layers!=null:layers.dirty=true
	var last:Dictionary = actions[staged[-1]]
	var landing:Vector2 = last.a.lerp(last.b,.5) if last.kind == "join" else last.b
	host.fx(last.fx)
	if host.motion:
		host.spark(landing,Color("ffcf63"))
	if finished():
		# solved 由主控连同保存和两句回应一起处理；这里不能抢先播放点听词。
		host.solved()
	else:
		host.changed()
		var word:String = last.word
		if scene in ["castle","shells"]:
			word = ["one","two","three"][taken.size()-1]
		if not word.is_empty() and not host.speaking():
			host.say(word)

func _echo(word:String, p:Vector2) -> void:
	echo_word = word
	echo_pos = p
	echo_time = .55
	host.fx("soft")
	if host.motion:
		host.spark(p,Color("91dfda"))
	if not host.speaking():
		host.say(word)

func _drag_point(a:Dictionary) -> Vector2:
	var p:Vector2 = a.a + (finger-origin)
	return p.clamp(Vector2(246,251),Vector2(1034,425))

func _preview(i:int) -> float:
	var a:Dictionary = actions[i]
	if a.kind == "sweep" or i != grab:
		return .94 if i in staged else 0.0
	var delta := finger - origin
	match a.kind:
		"lift":
			return .94 * Moves.along(a,a.a + delta)
		"path":
			return .97 * Moves.along(a,finger) if travel >= 12 else 0.0
		"join":
			return clampf(delta.x * (-1 if started_right else 1) / 118.0,0,.94)
		"spin","shake":
			return minf(.9,travel / 165.0)
		"squeeze":
			return minf(.48,hold * 1.3 + travel * .003)
		"press","beat":
			return minf(.17,hold * 1.8)
	return 0.0

func value(i:int=0) -> float:
	if i in taken:
		return smoothstep(0,1,progress[i])
	if i == grab or i in staged:
		return _preview(i)
	return 0.0

func point(i:int=0) -> Vector2:
	var a:Dictionary = actions[i]
	if a.kind == "carry":
		if grab == i and travel >= 8:
			return _drag_point(a)
		if flights.has(i):
			var released:Vector2 = flights[i]
			return released.lerp(a.b,value(i))
	return Moves.arc(a,value(i))

# 同一只青蛙或小兔跑完一串落点，抬手、恢复、继续时都沿用同一条路线。
func traveler() -> Vector2:
	for i in actions.size():
		if value(i) < 1.0 and i not in staged:
			return point(i)
	return actions[-1].b

func _layers() -> void:
	# 跟手、机关过渡和点听回应沿用原画法，动作结束才把停下的物件重新收进纸片。
	var active:bool=grab>=0 or (host.motion and echo_time>0)
	for i in taken:
		if progress[i]<1.0:active=true
	layers.visible=not active
	if active:return
	var items:=layout.frame()
	if layers.dirty or layers.mobile!=host.motion:
		layers.arrange(weights(items,island,host.motion),host.motion)
	else:layers.advance()

static func weights(items:Array,world:int,motion:bool) -> Array:
	var wind:=motion and world in [1,3,5,7,8,9,10,11,13,15,16,17]
	var costs:=[0 if world in [8,13,17] else 110,-1 if wind else 0,72]
	for item in items:
		if motion and item.id in LIVE:costs.append(-1)
		elif item.id=="spot":costs.append(0)
		else:costs.append(3 if Paper.Clay.has_prop(item.id) else 16)
	return costs

func _paper(surface,start_at:int,stop:int) -> void:
	if layers.dirty or not layers.visible:return
	paper.g=surface
	for i in range(start_at,stop):
		if i<3:paper.backdrop(i)
		else:paper.pose(layout.pieces[i-3])
	paper.g=self

func _draw() -> void:
	if host == null or scene.is_empty():
		return
	if layers==null or not layers.visible:paper.paint(layout.frame())
	else:paper.foreground()
