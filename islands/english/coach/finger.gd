extends RefCounted
## 捕获一次按下，先带动道具，松手才交付。移出舞台或被系统中断时，松手不会补交。
const Plan=preload("res://english/coach/plan.gd")
const Reel=preload("res://english/coach/reel.gd")
const Way=Plan.Way
var key:=""
var slot:=-1
var start:=Vector2.ZERO
var p:=Vector2.ZERO
var travel:=0.0
var side:=-1
var progress:=0.0
var accepted:=false
var left_ear:=true

func clear() -> void:
	key=""
	slot=-1
	side=-1
	progress=0
	accepted=false
	travel=0
	left_ear=true

func _locate(plan:Plan,m:Reel,point:Vector2) -> Array:
	if not Plan.AREA.has_point(point):return ["",-1]
	var id:=plan.thumb(point,m.last)
	if id>=0:return ["prop",id]
	for i in 2:
		if Plan.ROLE_BOX[i].has_point(point):return ["actor",i]
		if i<m.order.size() and Plan.around(Plan.FRAMES[i],176,153).has_point(point):return ["frame",i]
	if Plan.around(Plan.PROJECTOR,172,150).has_point(point):return ["projector",-1]
	if Plan.around(Plan.LISTEN,235,131).has_point(point):return ["listen",-1]
	if Plan.around(Plan.AGAIN,235,131).has_point(point):return ["again",-1]
	return ["",-1]

func down(plan:Plan,m:Reel,point:Vector2) -> void:
	clear()
	var located:=_locate(plan,m,point)
	key=located[0]
	slot=located[1]
	start=point
	p=point
	if key=="prop":_preview(plan,m)

func moving() -> bool:
	return travel>24

func update(plan:Plan,m:Reel,point:Vector2) -> void:
	if key.is_empty():return
	if not Plan.AREA.has_point(point):
		clear()
		return
	p=point
	travel=maxf(travel,start.distance_to(p))
	if key=="prop":_preview(plan,m)

func _preview(plan:Plan,m:Reel) -> void:
	var d:=p-start
	accepted=false
	progress=0
	side=slot if slot<2 else (m.last if m.last>=0 else m.hint_side())
	left_ear=p.x<=640
	if not moving():
		accepted=true
		return
	if p.y<145 or p.y>525:return
	if not plan.shared():
		var motion:Vector2=plan.target[slot]-plan.source[slot]
		var along:=d.dot(motion.normalized())
		var off:=absf(d.cross(motion.normalized()))
		progress=clampf(along/motion.length(),0,1)
		if plan.way==Way.CARRY:
			var distance:=p.distance_to(plan.target[slot])
			accepted=distance<105 or (plan.world in [2,7,13] and distance<145 and absf(p.x-plan.target[slot].x)<95)
			if accepted:progress=1
		elif plan.way==Way.ROUTE:
			accepted=absf(d.x)>=65 and absf(d.y)<86
			progress=clampf(absf(d.x)/motion.length(),0,1)
		else:
			accepted=along>=31 and off<maxf(76,along)
		return
	var near:=plan.nearest(p,plan.target)
	if plan.way==Way.SLIDE:
		var axis:Vector2=(plan.target[1]-plan.target[0]).normalized()
		var along:=d.dot(axis)
		var off:=absf(d.cross(axis))
		side=0 if along<0 else 1
		progress=clampf(absf(along)/maxf(55,plan.origin(m.last).distance_to(plan.target[side])),0,1)
		accepted=absf(along)>=36 and off<maxf(51,absf(along)*.87) and Plan.STAGE.grow(25).has_point(p)
	elif plan.way in [Way.BALL,Way.JUMP]:
		var up:bool=-d.y>absf(d.x)
		side=1 if (plan.way==Way.BALL)==up else 0
		accepted=(up or absf(d.x)>=absf(d.y)) and d.length()>=36 and Plan.STAGE.grow(22).has_point(p)
		progress=clampf((-d.y if up else absf(d.x))/122.0,0,1)
	else:
		side=near
		var radius:=82 if plan.way==Way.FACE else 104
		accepted=plan.distance(p,side)<=radius and d.length()>27
		progress=clampf(1-plan.distance(p,side)/maxf(68,plan.distance(start,side)),0,1)

func release(plan:Plan,m:Reel) -> Array:
	var result:=[]
	if key=="prop":
		if accepted:result=["prop",side]
		elif moving():result=["guide",-1]
	elif key=="frame" and moving() and m.part==Reel.Part.EDIT:
		if Plan.around(Plan.PROJECTOR,218,180).has_point(p) or Plan.STAGE.has_point(p):result=[key,slot]
		else:result=["guide",-1]
	elif key!="" and not moving() and _locate(plan,m,p)==[key,slot]:
		result=[key,slot]
	clear()
	return result
