extends "res://islets/pottery.gd"
## 同一位小伙伴从站台走进小巴，在自己的座位上露出脑袋，抵达后从车门走出去。
const Bus=preload("res://math/voyage/bus.gd")
const Lane=preload("res://math/voyage/roadway.gd")
const Routes=preload("res://math/voyage/routes.gd")
const COATS:=[0xfff1d7,0xb76a3e,0xffcf4c,0xf99958]
const BIBS:=[0xed5481,0x71cce3,0x49bd94,0xab79cb]
var asleep:=Transform3D(Basis.from_scale(Vector3.ONE*.008),Vector3(0,-18,0))
var family:=[]
var map:Dictionary

func make(lens) -> void:
	reset()
	family=[]
	map=lens.road
	for i in map.groups.size():
		var team:Dictionary=map.groups[i]
		for k in team.size:
			moving(Motion.TOY)
			var location:=Vector2.ZERO
			if team.at>=0:location=lens.waiting(team.at,k)
			family.append({"id":motion,"team":i,"order":k,"wait":location})
			_friend(team.kind,k)
			fixed()

func _friend(kind:int,order:int) -> void:
	var hue:int=COATS[kind]
	var cloth:=mix_color(BIBS[kind],MILK,order*.17)
	shade(Vector3(0,.7,0),9,7,.42)
	for s in [-1,1]:
		egg(Vector3(s*3,1.64,1.35),2.7,1.72,3.3,TOAST if kind==Routes.CHICK else hue)
		egg(Vector3(s*5.49,7.2,0),1.74,2.95,2.48,hue,roll(.52*s))
	egg(Vector3(0,6.21,0),5.43,5.7,4.65,cloth)
	egg(Vector3(0,14.1,0),8.06,7.3,7.12,hue)
	for s in [-1,1]:
		match kind:
			Routes.RABBIT:
				egg(Vector3(s*3.58,23.4,0),2.42,6.1,2.23,hue,roll(-s*.13))
				egg(Vector3(s*3.58,24,1.58),1.17,4.17,.65,PINK,roll(-s*.13))
			Routes.BEAR:
				bead(Vector3(s*5.48,19.33,0),3.1,hue)
				bead(Vector3(s*5.48,19.33,1.51),1.9,TOAST)
			Routes.CAT:
				cone(Vector3(s*4.88,20,0),3.1,3.44,2.4,hue,roll(-s*.16))
				egg(Vector3(s*4.83,20,1.6),1.12,1.5,.53,PINK)
			Routes.CHICK:
				egg(Vector3(s*1.38,21.36,0),1.64,2.3,1.7,CORAL,roll(-s*.56))
		egg(Vector3(s*3.21,15.66,6.16),1.09,1.42,1.08,DARK)
		bead(Vector3(s*3.35,16.23,7.01),.43,MILK)
		egg(Vector3(s*4.84,13.11,5.42),1.49,.84,.63,PINK)
	if kind==Routes.CHICK:
		egg(Vector3(0,13.41,7.08),2.46,1.18,1.85,HONEY)
	else:
		egg(Vector3(0,12.63,6.41),2.67,1.83,1.32,CREAM)
		egg(Vector3(0,13.29,7.69),1.15,.77,.65,DARK)

static func _seat(reference:Array,team:int,order:int) -> int:
	var seen:=0
	for k in reference.size():
		if reference[k]==team:
			if seen==order:return k
			seen+=1
	return -1

func position_for(person:Dictionary,step:Dictionary,frame:Dictionary,event:Dictionary,time:float,alive:bool) -> Transform3D:
	# 下车期间沿用原座号，不因前一个人刚离开而把后一个人挪到前排。
	var reference:Array=step.seats
	if not event.is_empty():reference=event.to.seats if event.on else event.from.seats
	var k:=_seat(reference,person.team,person.order)
	var wiggle:=sin(time*5.8+person.id) if alive else 0.0
	if k>=0 and step.walking.has(k):
		var gait:Dictionary=step.walking[k]
		return Transform3D((yaw(gait.angle)*roll(wiggle*.086)).scaled(Vector3.ONE*gait.size),Lane.world(gait.at,gait.height))
	if k>=0 and step.seats[k]==person.team:
		var local:=Transform3D(yaw(PI*.42)*roll(wiggle*.073),Bus.seat(k,map.capacity)+Vector3.UP*.6)
		local.basis=local.basis.scaled(Vector3.ONE*.73)
		return Bus.chassis(step)*Bus.suspension(step)*local
	if not (frame.took&(1<<person.team)):
		var pose_:Basis=yaw(.28*wiggle)*roll(wiggle*.063)
		return Transform3D(pose_,Lane.world(person.wait,maxf(0.0,wiggle*2.1)-.82))
	return asleep

func set_pose(step:Dictionary,frame:Dictionary,event:Dictionary,time:float,alive:bool) -> void:
	if _base==null:return
	for person in family:
		var display:=position_for(person,step,frame,event,time,alive)
		if _transforms[person.id]!=display:_set_motion(person.id,display)
