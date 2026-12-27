extends RefCounted
## 一段行车和随后的车门、步行、放桥共用时钟；倒回时沿原来轨迹逆向取样。
const Lane=preload("res://math/voyage/roadway.gd")
const DURATION:=.17
const DELAY:=.135
var event:={}
var route:={}
var people:=[]
var wheels:=[]
var reverse:=false
var duration:=0.0
var drive:=0.0
var walk_end:=0.0
var elapsed:=0.0
var pace:=1.0
var phase:={}
var at_door:=false

func busy() -> bool:
	return not event.is_empty()

func begin(lens,e:Dictionary,back:bool,spin:Array,movie:bool=false) -> void:
	event=e
	reverse=back
	pace=1.33 if movie else 1.0
	elapsed=0
	at_door=false
	route=lens.line(e.from.at,e.from.head,e.to.at)
	wheels=spin.duplicate()
	if back:
		var end:=Lane.sample(route,route.total)
		for i in 4:wheels[i]-=Lane.wheel(route,end,Lane.AXLES[i]).y
	# 先加速，再匀速通过路口，进站前减速。弯道会因转弯半径多花一点时间。
	drive=.16+route.total/304.0+absf(route.angle)*.044
	duration=drive
	walk_end=drive
	people=[]
	var mask:int=e.on|e.off
	if mask!=0:
		var entering:bool=e.on!=0
		var order:=0
		for i in e.from.seats.size():
			if not mask&(1<<i):continue
			var team:int=e.to.seats[i] if entering else e.from.seats[i]
			var way:Dictionary=lens.walk(e.to.at,e.to.head,order,entering)
			var start:=drive+DURATION+DELAY*order
			var end:=maxf(walk_end+DELAY,start+maxf(.38,way.length/191.0))
			people.append({"path":way,"seat":i,"team":team,"start":start,"end":end})
			walk_end=maxf(walk_end,end)
			order+=1
		duration=walk_end+DURATION
	elif e.tag=="open":duration+=.62
	phase=sample(0)

func clear() -> void:
	event={}
	phase={}
	route={}
	people=[]
	elapsed=0

func advance(dt:float,motion:bool) -> bool:
	if not busy():return false
	# 关动态时仍依次呈现抵达和座位变化。不依赖音频时长或手机帧率。
	elapsed=minf(duration,elapsed+dt*pace*(1.0 if motion else 4.7))
	phase=sample(elapsed)
	return elapsed>=duration

static func speed_curve(t:float) -> float:
	const FLANK:=.23
	const TOP:=1.0/(1.0-FLANK)
	if t<FLANK:return .5*TOP*t*t/FLANK
	if t>1.0-FLANK:return 1.0-.5*TOP*(1.0-t)*(1.0-t)/FLANK
	return TOP*(t-.5*FLANK)

func sample(seconds:float) -> Dictionary:
	var now:=clampf(duration-seconds if reverse else seconds,0,duration)
	var t:=clampf(now/drive,0,1)
	var car:=Lane.sample(route,speed_curve(t)*route.total)
	var turn:=[]
	var spin:=[]
	for i in 4:
		var value:=Lane.wheel(route,car,Lane.AXLES[i])
		turn.append(value.x)
		spin.append(wheels[i]+value.y)
	car.steering=turn
	car.spins=spin
	car.pitch=.025*sin(TAU*t)
	car.bank=clampf(car.k*1.8,-.044,.044)*sin(PI*t)
	car.door=0.0
	var frame:Dictionary=event.from if now<drive else event.to
	car.bridge=1.0 if frame.open else 0.0
	if event.tag=="open":car.bridge=smoothstep(drive,duration,now)
	var riders:Array=event.from.seats.duplicate()
	var walking:={}
	if not people.is_empty():
		car.door=smoothstep(drive,drive+DURATION,now)*(1.0-smoothstep(walk_end,duration,now))
		for person in people:
			var u:=clampf((now-person.start)/(person.end-person.start),0,1)
			var board:bool=event.on!=0
			if u>=1.0 or (not board and u>0.0):riders[person.seat]=event.to.seats[person.seat]
			if u<=0 or u>=1:continue
			var p:=Lane.pedestrian(person.path,u)
			var back:=Lane.pedestrian(person.path,maxf(0,u-.02))
			var forward:=Lane.pedestrian(person.path,minf(1,u+.02))
			var hop:=absf(sin(PI*u*3.0))
			var shrink:=1.0-smoothstep(.80,1.0,u)
			if not board:shrink*=smoothstep(0,.17,u)
			var height:=smoothstep(.77,1,u) if board else 1.0-smoothstep(0,.27,u)
			walking[person.seat]={"at":p,"angle":atan2(forward.x-back.x,forward.y-back.y),
				"height":height*8+hop*3,"size":maxf(.01,shrink),"team":person.team}
	car.seats=riders
	car.walking=walking
	car.docked=now>=drive
	return car
