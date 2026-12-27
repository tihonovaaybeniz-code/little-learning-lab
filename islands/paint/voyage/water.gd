extends RefCounted
## 伙伴先游到目标，再吃到泡泡、游完水路或和朋友碰面。移动与触摸在同一个投影平面计算。
const Friends = preload("res://paint/voyage/friends.gd")
const VIEW := Rect2(0,100,1280,620)
const CENTER := Vector2(640,410)
const BOARD := Vector2(628,350)
const PICKER := Vector2(640,365)
const GIFT := Vector2(1125,532)
const FIELD := Rect2(32,112,1216,486)
const SEATS := [
	Vector2(610,330),Vector2(324,419),Vector2(870,452),Vector2(873,265),
	Vector2(413,240),Vector2(559,511),Vector2(169,284),Vector2(1084,340)
]
const DEPTH := [146.0,70.0,103.0,-62.0,-105.0,54.0,-114.0,-78.0]
const SNOUT := [74.0,51.0,103.0,86.0,100.0,64.0,71.0,25.0,43.0,73.0]
const MAX_POINTS := 168
const MAX_FOOD := 9
const INTRO := 1.38
var crew := []
var members := {}
var lead := -1
var place := 0
var mode := "route"
var first := -1
var partner := {}
var intro := -1
var intro_age := 0.0
var clock := 0.0
var events := []
var trail := PackedVector2Array()
var cursor := 0
var food := []
var ripple := 0.0
var fade := 0.0
var pending := PackedVector2Array()
var origin := Vector2.ZERO
var touched := -1
var dragging := false
var flow := false
var spoken := false
var nibbles := 0
var meetings := 0
var routes := 0
var _before := -1

func fill(rows: Array, site: int, launch: int = -1) -> void:
	var old := members
	members={}
	crew=[]
	place=site
	mode="route"
	_reset()
	events.clear()
	for i in rows.size():
		var data: Dictionary=rows[i]
		var id: int=data.id
		var kind: int=data.work.kind
		var seat: Vector2=SEATS[i]
		if kind in [Friends.Who.STAR,Friends.Who.CRAB]:
			seat.y=clampf(430.0+(i%3)*48,430,515)
		var phase := fposmod(id*2.399+0.67,TAU)
		var row := {"id":id,"work":data.work,"seat":seat,"p":seat,"v":Vector2.ZERO,
			"depth":DEPTH[i],"z":DEPTH[i],"kind":kind,"seed":phase,"beat":phase,"roll":0.0,
			"yaw":-PI if kind in Friends.PROFILE and seat.x>640 else 0.0,
			"pitch":0.0,"bounce":0.0,"munch":0.0,"blink":0.0,"rest":0.0,"tilt":0.0}
		if old.has(id):
			for key in ["p","v","yaw","roll","pitch","beat","z"]:row[key]=old[id][key]
		crew.append(row)
		members[id]=row
	lead=launch if members.has(launch) else (-1 if crew.is_empty() else crew[0].id)
	intro=launch if members.has(launch) else -1
	intro_age=0.0
	if intro>=0:
		members[intro].p=SEATS[0]
		members[intro].v=Vector2.ZERO
		members[intro].yaw=0.0
		members[intro].roll=0.0

func _reset() -> void:
	first=-1
	partner={}
	food.clear()
	trail=PackedVector2Array()
	pending=PackedVector2Array()
	cursor=0
	fade=0.0
	ripple=0.0
	touched=-1
	dragging=false
	flow=false
	spoken=false

func choose(next: String) -> void:
	_reset()
	mode=next
	intro=-1

func travel(id: int) -> void:
	choose("route")
	place=id
	ripple=0.74
	for row in crew:row.bounce=0.55

func reveal() -> void:
	ripple=1.62
	for row in crew:row.bounce=0.72

func _safe(p: Vector2) -> Vector2:
	var q := p.clamp(Vector2(107,184),Vector2(1173,539))
	if q.x<310 or q.x>980:q.y=maxf(q.y,250.0)
	if q.x>998:q.y=minf(q.y,402.0)
	return q

func pick(p: Vector2) -> int:
	var result := -1
	var score := INF
	for row in crew:
		var at := position(row)
		var size := maxf(0.84,factor(row)/0.30)
		var radius := Vector2(85,65)*size
		if row.kind in [Friends.Who.STAR,Friends.Who.HORSE,Friends.Who.JELLY]:radius.x*=0.86
		if row.kind in Friends.TOP:radius.y*=1.13
		var d := ((p-at)/radius).length_squared()
		if d>1.0:continue
		d-=float(row.z)*0.00065
		if d<score:result=row.id;score=d
	return result

func position(row: Dictionary) -> Vector2:
	if row.id!=intro:return row.p
	var t := smoothstep(0.0,INTRO,intro_age)
	return BOARD.lerp(row.p,t)+Vector2(93,-44)*sin(PI*t)

func factor(row: Dictionary) -> float:
	var scale: float=Friends.SIZE_IN_WATER[row.kind]*(1.0+0.00092*row.z)
	scale*=1.0+sin(clampf(row.bounce/0.72,0.0,1.0)*PI)*0.12
	if row.id==intro:scale=lerpf(1.0,scale,smoothstep(0.0,INTRO*0.88,intro_age))
	return scale

static func stage_at(p: Vector2, z: float = 0.0) -> Vector3:
	return Vector3(p.x-CENTER.x,CENTER.y-p.y,z)

static func projected(p: Vector3) -> Vector2:
	return CENTER+Vector2(p.x,-p.y)

static func frame(p: Vector2, size: float, yaw: float = 0, roll: float = 0, pitch: float = 0, z: float = 0) -> Transform3D:
	var basis := Basis(Vector3.BACK,roll)*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	return Transform3D(basis.scaled(Vector3.ONE*size),stage_at(p,z))

func pose(row: Dictionary) -> Transform3D:
	var roll: float=row.roll
	if row.id==intro:roll+=0.21*sin(PI*2.0*intro_age/INTRO)
	return frame(position(row),factor(row),row.yaw,roll,row.pitch,row.z)

func mouth(row: Dictionary) -> Vector2:
	var where: Vector2=Friends.FACE[row.kind]
	var z: float=SNOUT[row.kind]
	if row.kind in Friends.PROFILE and cos(row.yaw)<0:z=-z
	return projected(pose(row)*Vector3(where.x,-where.y,z))

func down(p: Vector2) -> void:
	cancel()
	if crew.is_empty():return
	touched=pick(p)
	_before=lead
	pending=PackedVector2Array([p])
	origin=p
	if intro>=0:intro=-1

func move(p: Vector2) -> void:
	if pending.is_empty() or not p.is_finite():return
	if not dragging and origin.distance_squared_to(p)<100:return
	if not dragging:
		dragging=true
		if mode=="route":
			if touched>=0:lead=touched
			trail=PackedVector2Array()
			cursor=0
			flow=false
			fade=0
	var tip := p.clamp(FIELD.position,FIELD.end)
	if pending[-1].distance_squared_to(tip)<49:return
	# 长时间在水里绕圈也限制轨迹长度。跟随游动只使用最近的一段。
	if pending.size()==MAX_POINTS:pending.remove_at(0)
	pending.append(tip)

func cancel() -> void:
	if dragging and mode=="route" and members.has(_before):lead=_before
	pending=PackedVector2Array()
	touched=-1
	dragging=false
	_before=-1

func up(p: Vector2) -> Dictionary:
	if pending.is_empty():return {}
	move(p)
	var result := {}
	if mode=="feed":
		_scatter(pending)
		result={"kind":"fed"}
	elif mode=="pair":
		var end := pick(p)
		if dragging and touched>=0 and end>=0 and touched!=end:
			first=touched
			result=_pair(end)
		elif not dragging and touched>=0 and touched==end:
			result=_pair(end)
		else:result={"kind":"choose"}
	elif not dragging and touched>=0:
		lead=touched
		result={"kind":"look","id":touched}
	else:
		route(pending)
		result={"kind":"route"}
	_before=-1
	cancel()
	return result

func route(path: PackedVector2Array) -> void:
	trail=path.duplicate()
	cursor=0
	# 拖动过程中伙伴已游到手边，松手后从最近的路段接着游，避免先退回起点。
	if dragging and members.has(lead):
		var here: Vector2=members[lead].p
		var best := INF
		for i in trail.size():
			var d := trail[i].distance_squared_to(here)
			if d<=best:
				cursor=i
				best=d
	flow=not trail.is_empty() and members.has(lead)
	fade=0
	if flow:members[lead].rest=0.0

func _scatter(path: PackedVector2Array) -> void:
	var samples := PackedVector2Array([path[0]])
	var previous := path[0]
	var remaining := 96.0
	for i in range(1,path.size()):
		var next := path[i]
		var delta := previous.distance_to(next)
		while delta>=remaining and samples.size()<MAX_FOOD:
			previous=previous.lerp(next,remaining/maxf(0.001,delta))
			samples.append(previous)
			remaining=96.0
			delta=previous.distance_to(next)
		if samples.size()>=MAX_FOOD:break
		remaining-=delta
		previous=next
	for p in samples:
		if food.size()==MAX_FOOD:break
		var score := INF
		var owner := -1
		for row in crew:
			var d := p.distance_to(row.p)
			for crumb in food:
				if crumb.id==row.id:d+=422.0
			if d<score:score=d;owner=row.id
		if owner>=0:
			var q := p.clamp(Vector2(66,177),Vector2(1214,556))
			food.append({"id":owner,"at":p,"target":q,"age":0.0,"tone":(food.size()+nibbles)%8,"close":false})

func _pair(id: int) -> Dictionary:
	if crew.size()<2:return {"kind":"alone"}
	if first<0 or first==id:
		first=id
		partner={}
		var row: Dictionary=members[id]
		row.bounce=0.52
		row.rest=0.88
		return {"kind":"first"}
	var c: Vector2=members[id].p.lerp(members[first].p,0.5)
	c=c.clamp(Vector2(336,295),Vector2(900,451))
	partner={"a":first,"b":id,"center":c,"phase":-1.0}
	first=-1
	return {"kind":"pair"}

func _lane(row: Dictionary) -> Vector2:
	var seed: float=row.seed
	var t := clock*(0.37+0.08*place)
	var phase := t+seed
	var v := Vector2(cos(phase)*152.0,sin(phase*1.38)*49.0)
	match row.kind:
		Friends.Who.TURTLE:v=Vector2(124*cos(phase*0.79),59*sin(phase*0.79))
		Friends.Who.JELLY:v=Vector2(sin(phase)*55.0,67.0*cos(phase*1.15)-11.0*sin(row.beat))
		Friends.Who.CRAB:v=Vector2(107.0*cos(phase),9.0*sin(phase*1.2))
		Friends.Who.OCTOPUS:v=Vector2(83*sin(phase*1.3),50*cos(phase*1.34))
		Friends.Who.STAR:v=Vector2(66*sin(phase*0.62),13*sin(phase*0.90))
		Friends.Who.WHALE:v=Vector2(157*cos(phase*0.83),48*sin(phase*1.18))
		Friends.Who.HORSE:v=Vector2(42*sin(phase*1.35),72*sin(phase*1.15))
		Friends.Who.RAY:v=Vector2(150*sin(phase*0.84),61*sin(phase*1.68))
		Friends.Who.LAMP:v=Vector2(119*cos(phase),45*sin(phase*1.7))
	return _safe(row.seat+v)

func _separate(row: Dictionary, goal: Vector2) -> Vector2:
	var offset := Vector2.ZERO
	for other in crew:
		if other.id==row.id:continue
		var delta: Vector2=row.p-other.p
		var d := delta.length()
		if d<0.5:delta=Vector2.RIGHT if row.id>other.id else Vector2.LEFT
		if d<158:offset+=delta.normalized()*(158-d)
	return _safe(goal+offset*1.72)

func _toward(row: Dictionary, target: Vector2, pace: float, dt: float, active: bool) -> bool:
	var delta: Vector2=target-row.p
	var dist := delta.length()
	var v := delta.normalized()*minf(pace,dist*(8.7 if active else 2.2))
	row.v=row.v.lerp(v,1.0-exp(-(14.0 if active else 4.8)*dt))
	if dist<2.0 or row.v.length()*dt>=dist:
		row.p=target
		row.v=Vector2.ZERO
	else:row.p=_safe(row.p+row.v*dt)
	return row.p.distance_squared_to(target)<64.0

func _swim(row: Dictionary, dt: float, animate: bool) -> void:
	var v: Vector2=row.v
	var effort := minf(1.0,v.length()/166.0)
	if animate:
		row.beat=fposmod(row.beat+dt*Friends.BEAT[row.kind]*(0.70+1.1*effort),TAU*24.0)
		var blink := fposmod(clock+row.seed,4.35)
		row.blink=smoothstep(0,1,1.0-absf(blink-0.115)/0.115)
	else:
		row.blink=0.0
		row.pitch=0.0
	var yaw := 0.0
	var roll := 0.0
	var pitch := 0.0
	if row.kind in Friends.PROFILE:
		var right: bool=cos(row.yaw)>=0.0
		if absf(v.x)>9.0:right=v.x>=0.0
		yaw=-0.09 if right else -PI+0.09
		if row.kind==Friends.Who.HORSE:roll=clampf(-v.x/470.0,-0.18,0.18)
		else:roll=clampf(-v.y/270.0,-0.36,0.36)*(1 if right else -1)
		if animate:pitch=0.08*sin(row.beat*0.5)
	elif row.kind in Friends.TOP:
		roll=atan2(-v.y,v.x) if v.length_squared()>36 else row.roll
		if animate:yaw=0.12*sin(row.beat)
	else:
		yaw=clampf(v.x/260.0,-0.54,0.54)
		roll=clampf(-v.x/520.0,-0.25,0.25)
		if row.kind==Friends.Who.STAR:roll+=0.53*sin(clock*0.32+row.seed)
		if animate:pitch=0.087*cos(row.beat)
	var k := 1.0-exp(-5.5*dt) if animate else 1.0
	row.yaw=lerpf(row.yaw,yaw,k)
	row.roll=lerp_angle(row.roll,roll,k)
	row.pitch=lerpf(row.pitch,pitch,k)

func _greet(row: Dictionary, dt: float, animate: bool) -> void:
	var phase: float=partner.phase
	var side := -1.0 if partner.a==row.id else 1.0
	var midpoint: Vector2=partner.center
	if phase<0.0:
		var goal := midpoint+Vector2(93.0*side,0)
		if animate:_toward(row,goal,420.0,dt,true)
		else:row.p=goal;row.v=Vector2.ZERO
	else:
		# 两条轨道同时前后错开。平面上交叉时，一条朝前，一条从后面绕过去。
		var angle := TAU*smoothstep(0.0,2.78,phase)
		var p := midpoint+Vector2(cos(angle)*93.0,sin(angle)*52.0)*side
		row.v=(p-row.p)/maxf(0.001,dt)
		row.p=p
		row.z=72.0+side*sin(angle)*112.0

func _pair_tick(dt: float, animate: bool) -> void:
	if partner.is_empty():return
	var a: Dictionary=members[partner.a]
	var b: Dictionary=members[partner.b]
	if partner.phase<0.0:
		if a.p.distance_to(partner.center-Vector2(93,0))>14 or b.p.distance_to(partner.center+Vector2(93,0))>14:return
		meetings+=1
		partner.phase=0.0
		a.bounce=0.72
		b.bounce=0.72
		events.append({"kind":"met","id":a.id,"other":b.id,"at":partner.center})
	else:partner.phase+=dt
	if partner.phase>=2.78 or not animate:
		partner={}
		a.rest=0.78
		b.rest=0.78
		a.v=Vector2.ZERO
		b.v=Vector2.ZERO

func _eat(row: Dictionary, piece: Dictionary, dt: float, animate: bool) -> void:
	if not piece.close:
		var goal := _safe(piece.target)
		if animate:_toward(row,goal,339,dt,true)
		else:row.p=goal;row.v=Vector2.ZERO
		# 泡泡接近嘴边才被吸入。先追目标，再让最后一小段移动跟上嘴巴的真实投影。
		if row.p.distance_squared_to(goal)<1796.0 or piece.at.distance_squared_to(mouth(row))<1900.0:
			piece.close=true
			row.v=Vector2.ZERO
	if not piece.close:return
	var where := mouth(row)
	piece.at=piece.at.move_toward(where,438.0*dt) if animate else where
	if piece.at.distance_squared_to(where)>60:return
	food.erase(piece)
	nibbles+=1
	row.munch=0.51
	row.bounce=0.64
	row.rest=0.62
	events.append({"kind":"eat","id":row.id,"at":where})

func _draw_path(row: Dictionary, dt: float, animate: bool) -> void:
	if dragging:
		var end := _safe(pending[-1])
		if animate:_toward(row,end,700,dt,true)
		else:row.p=end;row.v=Vector2.ZERO
		return
	var goal := _safe(trail[cursor])
	if animate:
		_toward(row,goal,520,dt,true)
		while cursor+1<trail.size() and row.p.distance_to(goal)<27:
			cursor+=1
			goal=_safe(trail[cursor])
	else:
		cursor=trail.size()-1
		goal=_safe(trail[cursor])
		row.p=goal
		row.v=Vector2.ZERO
	if cursor<trail.size()-1 or row.p.distance_squared_to(goal)>144:return
	flow=false
	fade=0.87 if animate else 0.33
	row.rest=0.94
	row.bounce=0.47
	row.v=Vector2.ZERO
	routes+=1
	events.append({"kind":"path","id":row.id,"at":row.p,"long":trail.size()>1})

func tick(dt: float, animate: bool) -> void:
	if animate:clock+=dt
	if intro>=0:
		intro_age+=dt
		if not animate or intro_age>=INTRO:intro=-1
	ripple=maxf(ripple-dt,0)
	if fade>0:
		fade=maxf(0,fade-dt)
		if fade<=0:trail=PackedVector2Array()
	for piece in food:
		if piece.close:continue
		piece.age+=dt
		var drop: Vector2=piece.target+Vector2(6*sin(piece.age*2.7),8*sin(piece.age*1.9))
		piece.at=piece.at.lerp(drop,minf(1.0,dt*7)) if animate else piece.target
	for row in crew:
		row.bounce=maxf(0,row.bounce-dt)
		row.munch=maxf(0,row.munch-dt)
		row.rest=maxf(0,row.rest-dt)
		var feeding := {}
		if mode=="feed":
			for food_item in food:
				if food_item.id==row.id:feeding=food_item;break
		if animate:
			row.z=lerpf(row.z,row.depth+31.0*sin(clock*0.61+row.seed),minf(1,dt*1.8))
		if row.id==intro:continue
		if not partner.is_empty() and row.id in [partner.a,partner.b]:_greet(row,dt,animate)
		elif not feeding.is_empty():_eat(row,feeding,dt,animate)
		elif mode=="route" and row.id==lead and (dragging or flow):_draw_path(row,dt,animate)
		elif row.rest<=0 and animate:
			_toward(row,_separate(row,_lane(row)),Friends.SPEED[row.kind],dt,false)
		else:row.v=Vector2.ZERO
		_swim(row,dt,animate)
	_pair_tick(dt,animate)
