extends RefCounted
## 纸偶在一块有纵深的舞台上行走。笔迹固定在硬纸上，运动来自路径、抬升、刚体转角和独立关节。
const Story = preload("res://paint/puppet/story.gd")
const CENTER := 640.0
const WIDTH := 294.0
const HEIGHT := 82.0
const STAGE := Rect2(201,137,878,386)

static func scale_at(depth: float) -> float:
	return 1.0/(1.22-0.302*depth)

static func project(spot: Vector2, height: float = HEIGHT) -> Vector2:
	var scale := scale_at(spot.y)
	return Vector2(CENTER+WIDTH*spot.x*scale,-178.0+(532.0+HEIGHT-height)*scale)

static func ground(p: Vector2) -> Vector2:
	var k := clampf((p.y+178.0)/532.0,scale_at(0.0),scale_at(1.0))
	return Vector2(clampf((p.x-CENTER)/(WIDTH*k),-1.0,1.0),clampf((1.22-1.0/k)/0.302,0.0,1.0))

static func append(points: PackedVector2Array, spot: Vector2, last: bool = false) -> void:
	if not points.is_empty():
		var distance := project(spot).distance_to(project(points[-1]))
		if distance<4.0:
			if last:points[-1] = spot
			return
	# 一直不抬手也只存有限个点，超过时稀疏较早的部分并保留两端。
	if points.size()>=Story.ROUTE_LIMIT:
		for i in range((Story.ROUTE_LIMIT>>1)-1):
			points[i+1] = points[2*i+2]
		points[Story.ROUTE_LIMIT>>1] = points[-1]
		points.resize((Story.ROUTE_LIMIT>>1)+1)
	points.append(spot)

static func smooth(points: PackedVector2Array) -> PackedVector2Array:
	var eased := points.duplicate()
	for i in range(1,points.size()-1):
		eased[i] = (points[i]*0.6+(points[i-1]+points[i+1])*0.2).clamp(Vector2(-1,0),Vector2(1,1))
	return eased

static func path(points: PackedVector2Array) -> Dictionary:
	var spans := PackedFloat32Array([0.0])
	for i in range(1,points.size()):
		var step := (points[i]-points[i-1])*Vector2(WIDTH,163.0)
		spans.append(spans[-1]+step.length())
	return {"points":points,"spans":spans,"length":spans[-1]}

static func point(curve: Dictionary, progress: float) -> Vector2:
	var points: PackedVector2Array = curve.points
	if progress<=0.0:return points[0]
	if progress>=1.0 or curve.length<=0.001:return points[-1]
	var t: float = progress*curve.length
	for i in range(1,points.size()):
		if curve.spans[i]>=t:
			var span: float = curve.spans[i]-curve.spans[i-1]
			return points[i-1].lerp(points[i],clampf((t-curve.spans[i-1])/maxf(0.0001,span),0,1))
	return points[-1]

static func _joint(start: Vector2, end: Vector2, reach: float, side: float) -> Vector2:
	var delta := end-start
	var length := maxf(0.01,delta.length())
	var bend := sqrt(maxf(0.0,reach*reach-length*length*0.25))
	return start.lerp(end,0.5)+delta.orthogonal()*(side*bend/length)

static func choreograph(curve: Dictionary, track: Dictionary, beats: int, progress: float) -> Dictionary:
	# 在每次停顿前先落脚。未停顿的同伴仍按自己的拍子走，两个角色同步抵达下一段。
	var mask: int = track.get("rests",0)
	if mask==0:return pose(curve,track.move,beats,progress)
	var elapsed := clampf(progress,0,1)*beats
	var beat := mini(floori(elapsed),beats-1)
	var live := 0
	var passed := 0
	for i in beats:
		if (mask&(1<<i))==0:
			live += 1
			if i<beat:passed += 1
	if live==0:return neutral(curve.points[0])
	if (mask&(1<<beat))!=0:return neutral(point(curve,float(passed)/live))
	var first := beat
	var last := beat+1
	while first>0 and (mask&(1<<(first-1)))==0:first-=1
	while last<beats and (mask&(1<<last))==0:last+=1
	var start := passed-(beat-first)
	return pose(curve,track.move,last-first,(elapsed-first)/(last-first),float(start)/live,float(start+last-first)/live)

static func pose(curve: Dictionary, action: int, beats: int, progress: float, from: float = 0.0, to: float = 1.0) -> Dictionary:
	var t := clampf(progress,0,1)
	var step := lerpf(from,to,t*t*(3.0-2.0*t))
	var spot := point(curve,step)
	var k := scale_at(spot.y)
	var heading := point(curve,minf(1.0,step+0.018))-point(curve,maxf(0.0,step-0.018))
	var vx := clampf(heading.x*14.0,-1.0,1.0)
	var phase := t*beats*PI
	var fading := minf(1.0,minf(t,1.0-t)*9.0)
	var walking := minf(1.0,float(curve.length)/60.0)*fading
	var rhythm := sin(phase)
	var bounce := absf(rhythm)*3.7*walking
	var lean := 0.065*rhythm*walking + vx*0.08*fading
	var lift := 0.0
	var reach := 0.0
	var bow := 0.0
	var toss := 0.0
	match action:
		1:
			# 抛物线起跳和落地，脚踏实地才会再次离地。
			var u := fposmod(t*ceili(beats*0.5),1.0)
			lift = 4.0*u*(1.0-u)*52.0
			reach = lift/52.0
			lean += sin(phase)*0.14
		2:toss = sin(PI*t)*1.25
		3:
			lift = 26.0*4.0*t*(1.0-t)
			lean += TAU*step
			reach = sin(PI*t)
		4:
			bow = sin(PI*t)
			lean += bow*0.60
		5:
			reach = sin(PI*t)
			lift = (43.0+5.0*sin(phase))*reach
			lean += vx*0.12*reach
	var floor_pos := project(spot,0.0)
	var center := project(spot,HEIGHT+lift+bounce-12.0*bow)
	var arms := []
	var legs := []
	for side in [-1.0,1.0]:
		var pin := Vector2(side*33.0,15.0).rotated(lean)
		var swing: float = side*rhythm*walking
		var hand := Vector2(side*(65.0+23.0*reach)+swing*10.0,43.0-48.0*reach)
		if action==2 and side>0:
			var wave := minf(toss,1.0)
			hand = hand.lerp(Vector2(64.0+13.0*sin(phase*2.0),-28.0+4.0*cos(phase)),wave)
		if action==5:hand.y += 13.0*sin(phase*2.0)*reach
		if action==4:hand.y += 10.0*bow
		if action==3:hand = hand.rotated(lean)
		var elbow := _joint(pin,hand,32.0,side)
		arms.append(PackedVector2Array([pin,elbow,hand]))
		var hip := Vector2(side*17.0,35.0).rotated(lean)
		var stride: float = side*cos(phase)*14.0*walking
		var rise := maxf(0.0,swing)*13.0
		var boot := Vector2(side*24.0+stride,HEIGHT-6.0+bounce-rise-12.0*bow)
		if action==1:boot.y-=11.0*reach
		if action==3:boot = boot.rotated(lean)
		if action==5:boot += Vector2(-vx*15.0,-9.0)*reach
		legs.append(PackedVector2Array([hip,_joint(hip,boot,24.5,side),boot]))
	return {"center":center,"floor":floor_pos,"z":spot.y,"k":k,"lean":lean,"lift":lift,"arms":arms,"legs":legs}

static func neutral(spot: Vector2) -> Dictionary:
	return pose(path(PackedVector2Array([spot])),0,4,0.0)
