extends RefCounted
## 编排只读路线。动态表演和逐站定格使用同一条曲线，退场无需恢复或重写作品。
const Trail := preload("res://paint/parade/trail.gd")
const LAND := 0.42
const WAIT := 0.48
var mode := "edit"
var together := false
var crew := []
var stations := []
var station := 0
var last := 0
var elapsed := 0.0
var flight := 0.0
var markers := PackedVector2Array()
var feet := PackedVector2Array()
var scales := [1.0,1.0,1.0,1.0]
var distances := [0.0,0.0,0.0,0.0]

func stop(host,score) -> void:
	mode = "edit"
	crew.clear()
	feet = score.anchors.duplicate()
	markers = feet.duplicate()
	scales = [1.0,1.0,1.0,1.0]
	host.reset_pose()

func start(host,score,group:bool) -> bool:
	stop(host,score)
	together = group
	station = -1
	last = -1
	elapsed = 0.0
	stations.clear()
	var longest := 0.0
	for i in 4:
		if score.heads[i]>0 and (group or i==score.focus):
			crew.append(i)
			var stops:PackedFloat32Array = score.trails[i].stations()
			stations.append(stops)
			last = maxi(last,stops.size()-1)
			longest = maxf(longest,score.trails[i].length)
		else:
			stations.append(PackedFloat32Array())
		distances[i] = 0.0
	if crew.is_empty():
		return false
	if host.hub.motion:
		flight = clampf(1.45+longest/245.0,2.35,15.0)
		mode = "all" if group else "solo"
		_pose(host,score,0.0,0.0)
	else:
		mode = "step"
		advance(host,score)
	return true

func advance(host,score) -> void:
	if mode!="step":
		return
	station += 1
	for i in crew:
		distances[i] = stations[i][mini(station,stations[i].size()-1)]
	if station>=last:
		mode = "end"
	_pose(host,score,0.0,1.0)

func toggle_pause() -> void:
	if mode=="pause":
		mode = "all" if together else "solo"
	elif mode in ["solo","all"]:
		mode = "pause"

func tick(host,score,dt:float) -> void:
	if mode not in ["solo","all"]:
		return
	if not host.hub.motion:
		stop(host,score)
		return
	elapsed = minf(flight+LAND+WAIT,elapsed+dt)
	var t := clampf(elapsed/flight,0.0,1.0)
	var travel := smoothstep(0.0,1.0,t)
	for i in crew:
		distances[i] = score.trails[i].length*travel
	if elapsed>=flight+LAND+WAIT:
		mode = "end"
	_pose(host,score,sin(PI*t),smoothstep(flight,flight+LAND,elapsed))

func _pose(host,score,energy:float,settled:float) -> void:
	for i in 4:
		if i in crew:
			markers[i] = score.trails[i].point(distances[i])
		else:
			markers[i] = score.anchors[i]
		feet[i] = markers[i]
		var height := clampf((422.0-markers[i].y)/180.0,0,1)
		scales[i] = 1.0-0.25*height
	if settled>0.0:
		_make_room(settled)
	for i in 4:
		var tilt := 0.0
		var yaw := 0.0
		if energy>0.0001:
			var swing := sin(elapsed*4.3+i*0.74)
			if i in crew:
				var tangent:Vector2 = score.trails[i].direction(distances[i])
				tilt = energy*(tangent.x*0.14+swing*0.032)
				yaw = energy*(tangent.x*0.27-tangent.y*0.08)
			elif together:
				# 没有画线的玩具留在脚灯上伴舞，不替孩子生成飞行路线。
				tilt = energy*swing*0.09
				yaw = energy*swing*0.14
		host.pose(i,feet[i],scales[i],tilt,yaw)

func _make_room(amount:float) -> void:
	# 先保留主角的落点。其他玩具只在谢幕或静态停靠时挪开，笔迹和到达标记留在原位。
	var order := crew.duplicate()
	for i in 4:
		if i not in crew:
			order.append(i)
	var target := markers.duplicate()
	var near := [false,false,false,false]
	for rank in order.size():
		var i:int = order[rank]
		var choices := [markers[i].x,Trail.LO.x,Trail.HI.x]
		var neighbors := []
		for prev in rank:
			var j:int = order[prev]
			if absf(markers[i].y-markers[j].y)<122.0:
				neighbors.append(j)
				choices.append(target[j].x-104.0)
				choices.append(target[j].x+104.0)
		var best := INF
		for x in choices:
			if x<Trail.LO.x or x>Trail.HI.x:
				continue
			var cost := absf(x-markers[i].x)
			for j in neighbors:
				if absf(x-target[j].x)<103.99:
					cost = INF
					break
			if cost<best:
				target[i].x = x
				best = cost
		for j in neighbors:
			if absf(target[j].x-target[i].x)<150.0:
				near[i] = true
				near[j] = true
	for i in 4:
		feet[i] = markers[i].lerp(target[i],amount)
		if near[i]:
			scales[i] = lerpf(scales[i],0.64,amount)
