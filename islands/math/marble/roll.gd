extends RefCounted
## 把动能按实心球滚动分给平动与自转。按弧长分段积分，不让帧率、暂停和慢放改变落点。
const Track=preload("res://math/marble/track.gd")
const Kit=preload("res://math/marble/catalog.gd")
const G:=1320.0
const FRICTION:=.011
const DRAG:=.00021
const REST_TIME:=.34
const GUIDE:=22.0
const R:=Track.RADIUS

static func _mark(samples:Array,point:Vector3,up:Vector3) -> void:
	if samples.is_empty():
		samples.append({"time":0.0,"p":point,"up":up,"speed":0.0,"spin":Basis.IDENTITY,"s":0.0})
		return
	var prev:Dictionary=samples.back()
	var delta:=point-Vector3(prev.p)
	var ds:=delta.length()
	if ds<.0005:return
	# I = 2/5 mr²，所以 v² 增量为 10/7 gΔh，再扣除滚动阻力和随速度增加的损耗。
	var gain:=10.0/7.0*G*(-delta.y)
	var sq:=maxf(.001,prev.speed*prev.speed+gain-2.0*FRICTION*G*ds)
	var speed:=sqrt(sq*exp(-2.0*DRAG*ds))
	var dt:float=2.0*ds/(speed+prev.speed)
	var axis:Vector3=(up+prev.up).cross(delta).normalized()
	var spin:Basis=(Basis(axis,ds/R)*prev.spin).orthonormalized()
	samples.append({"time":prev.time+dt,"p":point,"up":up,"speed":speed,
		"axis":axis,"spin":spin,"s":prev.s+ds,"ds":ds})

static func _lane(samples:Array,origin:Vector3,lane:int,from:float=0.0) -> void:
	var n:=18 if lane>=3 else 3
	for i in n+1:
		var f:=Track.frame(lane,lerpf(from,1.0,float(i)/n))
		_mark(samples,origin+f.origin+f.basis.y*R,f.basis.y)

static func _pocket(cup:int,index:int,count:int) -> Vector3:
	if count<=1:return Track.cup(cup)
	# 从远端往近端依次占位，空中接近下一处落点时也与已落稳的球错开。
	var radius:float=(R+2.0)/sin(PI/count)
	var n:=floori((index+count%2)*.5)
	var offset:=2*n+(1 if count%2==0 else 0)
	var angle:=PI*.5+(1 if index%2==0 else -1)*offset*PI/count
	return Track.cup(cup)+Vector3(cos(angle)*radius,0,sin(angle)*radius)

static func _deflect(path:Dictionary) -> void:
	# 同一只小碗收多颗球时，轨道末端的导流环把球拨到各自的软垫。
	# 触环前保持切向离轨，触环后保持速率，取命中该落点的低抛轨迹。
	var s:float=GUIDE/path.v.z
	var origin:Vector3=path.samples.back().p+path.v*s+Vector3.DOWN*.5*G*s*s
	var speed:float=(path.v+Vector3.DOWN*G*s).length()
	var delta:Vector3=path.pocket-origin
	var b:=speed*speed-G*delta.y
	var discriminant:=b*b-G*G*delta.length_squared()
	assert(discriminant>0.0,"导流环没有足够的下落动能")
	var dt:=sqrt(2.0*delta.length_squared()/(b+sqrt(maxf(0,discriminant))))
	path.guide_at=s
	path.guide_origin=origin
	path.guide_v=delta/dt+Vector3.UP*.5*G*dt
	path.impact=path.edge+s+dt
	path.end=path.impact+REST_TIME
	path.land=origin+path.guide_v*dt+Vector3.DOWN*.5*G*dt*dt

static func _one(trace:Dictionary,start:float,place:int,count:int) -> Dictionary:
	var samples:=[]
	_lane(samples,Track.xyz(-1,0),1,.5)
	for step in trace.steps:
		step.begin=start+samples.back().time
		_lane(samples,Track.center(step.k),step.lane)
		step.end=start+samples.back().time
	var last:Dictionary=samples.back()
	var result:={"steps":trace.steps,"color":trace.color,"cup":trace.cup,
		"samples":samples,"start":start,"edge":start+last.time,"impact":start+last.time,
		"end":start+last.time+REST_TIME,"land":last.p,"pocket":last.p}
	if trace.cup>=0:
		# 最后一段一定朝前。离开轨道后按出口瞬时速度抛落，落到杯底时由软垫吸收动能。
		var v:Vector3=Track.frame(2,1.0).basis.x*last.speed
		var dy:float=last.p.y-Track.CUP_Y
		var time:float=(v.y+sqrt(v.y*v.y+2.0*G*dy))/G
		result.v=v
		result.impact+=time
		result.end+=time
		result.land=last.p+v*time+Vector3.DOWN*.5*G*time*time
		result.pocket=_pocket(trace.cup,place,count)
		if count>1:_deflect(result)
	return result

static func schedule(grid:Array,balls:Array) -> Dictionary:
	var plan:=Track.walk(grid,balls)
	var slots:=[]
	var pockets:=[0,0,0,0,0,0]
	var duration:=0.0
	for trace in plan.traces:
		var c:int=trace.cup
		var count:int=plan.bins[c][0]+plan.bins[c][1] if c>=0 else 0
		var path:=_one(trace,slots.size()*Track.SWITCH_GAP,pockets[c] if c>=0 else 0,count)
		slots.append(path)
		if c>=0:pockets[c]+=1
		duration=maxf(duration,path.end)
	plan.paths=slots
	plan.duration=duration
	return plan

static func _in_lane(path:Dictionary,t:float) -> Transform3D:
	var pts:Array=path.samples
	var i:=0
	var high:=pts.size()-1
	while high>i+1:
		var mid:=(high+i)>>1
		if pts[mid].time<=t:i=mid
		else:high=mid
	var a:Dictionary=pts[i]
	var b:Dictionary=pts[high]
	var u:float=clampf((t-a.time)/(b.time-a.time),0,1)
	# 同段用匀加速公式插值距离，取相同弧长增量计算转角，避免球面打滑。
	var ratio:float=u*(2.0*a.speed+(b.speed-a.speed)*u)/(a.speed+b.speed)
	var rot:Basis=Basis(b.axis,b.ds*ratio/R)*a.spin
	return Transform3D(rot,a.p.lerp(b.p,ratio))

static func pose(path:Dictionary,at:float) -> Transform3D:
	var t:=clampf(at,path.start,path.end)
	if t<=path.edge:return _in_lane(path,t-path.start)
	var last:Dictionary=path.samples.back()
	if path.cup<0:
		var u:float=(t-path.edge)/REST_TIME
		var dir:Vector3=(last.p-path.samples[-2].p).normalized()
		# 缺口前的橡胶挡片将球轻轻弹回，保持停球位置可观察。
		return Transform3D(last.spin,last.p-dir*(R*.84+R*.12*sin(u*PI))*smoothstep(0,.38,u))
	var flight:float=minf(t,path.impact)-path.edge
	var spin:Basis=Basis(last.axis,flight*last.speed/R)*last.spin
	if t<path.impact:
		var position:Vector3
		if path.has("guide_at") and flight>=path.guide_at:
			var dt:float=flight-path.guide_at
			position=path.guide_origin+path.guide_v*dt+Vector3.DOWN*.5*G*dt*dt
		else:position=last.p+path.v*flight+Vector3.DOWN*.5*G*flight*flight
		return Transform3D(spin,position)
	var k:float=clampf((t-path.impact)/REST_TIME,0,1)
	var p:Vector3=path.land.lerp(path.pocket,smoothstep(0,1,k))
	p.y+=5.0*absf(sin(k*TAU))*(1.0-k)
	return Transform3D(spin,p)

# 关闭动态时逐格展示同一条轨迹，保留分支切换与落点，中间不连续晃动。
static func sample(path:Dictionary,at:float,motion:bool) -> Transform3D:
	if motion:return pose(path,at)
	if at>=path.impact:return pose(path,path.end)
	for step in path.steps:
		if at>=step.begin and at<step.end:return pose(path,(step.begin+step.end)*.5)
	if at>=path.edge:return pose(path,path.edge)
	return pose(path,path.start)
