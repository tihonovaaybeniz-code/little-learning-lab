extends RefCounted
## 表演按动作逐段推进，孩子不必踩点。停下只归位，不会更改编排或演员。
const Score = preload("res://math/parade/score.gd")
const LENGTH := [0.94,1.13,1.22]
const SOUND := ["pop","soft","snap"]
var playing := false
var complete := false
var active := []
var step := -1
var kind := ""
var pending := []
var time := 0.0
var length := 0.0

func settle(host,score:Score) -> void:
	active = []
	pending.clear()
	kind = ""
	playing = false
	host.reset_pose()
	if score.free:
		for i in 4:
			if score.actor(i) != i:
				host.pose(score.actor(i),host.origin(i))

func try_move(host,score:Score,slots:Array,move:int) -> void:
	pending.append(["try",slots,move])
	_next(host,score)

func exchange(host,score:Score,a:int,b:int) -> void:
	pending.append(["swap",[a,b],-1])
	_next(host,score)

func start(host,score:Score,chosen:int) -> void:
	var row := score.row()
	playing = true
	complete = not row.has(-1)
	# 最后一次点击先由刚拿到动作的玩具回应，接着再从头排演。
	if chosen >= 0:
		pending.append(["picked",[chosen],row[chosen]])
	for i in 4:
		if row[i] >= 0:
			pending.append(["solo",[i],row[i]])
	if complete:
		# 按首次出现的顺序合舞。同一个动作即便出现四次也只合一次。
		for i in 4:
			if row.find(row[i]) != i or row.count(row[i]) < 2:
				continue
			var same := []
			for j in 4:
				if row[i] == row[j]:
					same.append(j)
			pending.append(["pair",same,row[i]])
	_next(host,score)

func _next(host,score:Score) -> void:
	var beat:Array = pending.pop_front()
	kind = beat[0]
	active = beat[1]
	step = beat[2]
	time = 0.0
	length = LENGTH[step] if step >= 0 else 0.56
	if kind == "pair":
		length += 0.23
	elif kind == "try":
		length *= 0.76
	host.hub.fx(SOUND[step] if step >= 0 else ("book" if kind == "swap" else "tap"))
	_pose(host,score)

func tick(host,score:Score,dt:float) -> String:
	if active.is_empty():
		return ""
	# 卡顿和切去后台都不能跳过某一个演员。
	time += minf(dt,0.2)
	if time < length:
		if host.hub.motion:
			_pose(host,score)
		return ""
	for i in active:
		host.pose(score.actor(i),host.origin(i))
		if kind == "pair" and host.hub.motion:
			host.hub.spark(host.origin(i)+Vector2(0,-24))
	if not pending.is_empty():
		_next(host,score)
		return kind
	var ending := "finish" if playing else "idle"
	kind = ""
	active = []
	playing = false
	return ending

func _pose(host,score:Score) -> void:
	var u := clampf(time/length,0,1)
	var moving:bool = host.hub.motion
	for slot in active:
		var foot:Vector2 = host.origin(slot)
		var size := 1.0
		var tilt := 0.0
		var yaw := 0.0
		if kind == "swap":
			if moving:
				# 两个玩具一前一后绕过对方，起点取自交换前的位置。
				var start:Vector2 = host.origin(active[1] if slot == active[0] else active[0])
				var front:bool = slot == active[0]
				var depth := sin(PI*u)
				foot = start.lerp(foot,smoothstep(0,1,u))+Vector2(0,(16 if front else -58)*depth)
				size = 1+(0.06 if front else -0.10)*depth
		elif not moving:
			# 减少动态保留一张可辨认的静态姿势，整段只落位一次。
			match step:
				0:foot.y -= 17.0
				1:tilt = 0.17
				2:yaw = 0.79
				_:size = 1.04
		else:
			match step:
				0:
					# 先蓄力再离地，抛物线落地后压低一点再站稳。
					var t := clampf((u-0.14)/0.69,0,1)
					var height := 4*t*(1-t)
					foot.y -= 46.0*height
					var prepare := sin(PI*clampf(u/0.14,0,1))
					var land := sin(PI*clampf((u-0.83)/0.17,0,1))
					size = 1+0.032*height-0.08*prepare-0.07*land
					tilt = sin(TAU*t)*0.062
				1:
					var sway := sin(TAU*u)*sin(PI*u)*1.29
					foot.x += 9*sway
					tilt = 0.24*sway
					yaw = -0.19*sway
				2:
					yaw = TAU*smoothstep(0,1,u)
					foot.y -= 5*sin(PI*u)
					tilt = 0.06*sin(TAU*u)
				_:
					size = 1+0.06*sin(PI*u)
		host.pose(score.actor(slot),foot,size,tilt,yaw)
