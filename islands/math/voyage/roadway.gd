extends RefCounted
## 地面采用 x、z 平面坐标，向右是零弧度，屏幕向下为正转角。
## 进站点在路口前，右侧留出站台。转弯时车头始终与行驶切线一致。
const Routes=preload("res://math/voyage/routes.gd")
const PORT:=Rect2(4,99,946,488)
const CENTER:=Vector2(477,360)
const GRID:=Vector2(175,197)
const YAW:=.093
const PITCH:=.691
const STOP:=41.0
const LANE:=20.0
const WIDTH:=46.0
const SHOULDER:=56.5
const HALF_SIZE:=Vector2(37.3,21.8)
const AXLES:=[Vector2(-21,17),Vector2(-21,-17),Vector2(21,17),Vector2(21,-17)]
const TIRE:=9.3
const DOOR:=Vector2(2,22.3)
const AXIS:=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const CURBS:=[Vector2(-68,63),Vector2(-57,79),Vector2(-78,79)]
var basis:=Basis(Vector3.UP,YAW)*Basis(Vector3.RIGHT,-PITCH)
var unit:=1.0
var origin:=Vector2.ZERO
var half:=Vector2.ZERO
var pads:={}
var road:Dictionary

func setup(map:Dictionary) -> void:
	road=map
	var lo:=Vector2i(4,2)
	var hi:=Vector2i.ZERO
	for id in road.points:
		var p:=Routes.grid(id)
		lo=lo.min(p)
		hi=hi.max(p)
	origin=Vector2(lo+hi)*.5
	var margin:float=[164.0,112.0,95.0][hi.y-lo.y]
	half=Vector2(hi-lo)*GRID*.5+Vector2(100,margin)
	var span:=Vector3(half.x*2,0,half.y*2)
	unit=minf(1.58,minf(920.0/basis.x.abs().dot(span),422.0/basis.y.abs().dot(span)))
	# 候车点靠近实际可驶来的路。换了进站方向，小伙伴会绕过车头走到车门边。
	pads.clear()
	for station in road.waits:
		var d:=0
		while d<4 and road.links[station][(d+2)%4]<0:d+=1
		pads[station]=d%4

static func world(p:Vector2,h:float=0) -> Vector3:
	return Vector3(p.x,h,p.y)

func pos(id:int) -> Vector2:
	return (Vector2(Routes.grid(id))-origin)*GRID

func station(id:int) -> Vector2:
	return project(pos(id))

func project(p:Vector2,h:float=0) -> Vector2:
	var v:=world(p,h)
	return CENTER+unit*Vector2(v.dot(basis.x),-v.dot(basis.y))

func pose() -> Transform3D:
	var delta:Vector2=(PORT.get_center()-CENTER)/unit
	return Transform3D(basis,basis.z*1520.0+delta.x*basis.x-delta.y*basis.y)

static func right(h:Vector2) -> Vector2:
	return Vector2(-h.y,h.x)

func stop(at:int,heading:int) -> Vector2:
	var h:Vector2=AXIS[heading]
	return pos(at)-h*STOP+right(h)*LANE

func waiting(at:int,k:int) -> Vector2:
	return pos(at)+CURBS[k].rotated(pads[at]*PI*.5)

func line(a:int,incoming:int,b:int) -> Dictionary:
	var out:=Routes.direction(a,b)
	if out<0 or incoming<0 or incoming>3 or b not in road.links[a]:return {}
	var start:=stop(a,incoming)
	var end:=stop(b,out)
	var delta:=posmod(out-incoming,4)
	# 掉头只在两条车道之间画左半圆；直行根本没有圆弧，不能除以零半径。
	var side:int=[0,1,-1,-1][delta]
	var angle:float=[0.0,PI*.5,-PI,-PI*.5][delta]
	var radius:=0.0
	if delta!=0:radius=LANE if delta==2 else STOP-side*LANE
	var pivot:=start+right(AXIS[incoming])*side*radius
	var join:=pivot+(start-pivot).rotated(angle)
	var length:=radius*absf(angle)
	return {"start":start,"join":join,"end":end,"pivot":pivot,"out":out,"in":incoming,
		"angle":angle,"side":side,"radius":radius,"arc":length,"total":length+end.distance_to(join)}

static func sample(line_:Dictionary,distance:float) -> Dictionary:
	var d:=clampf(distance,0,line_.total)
	var curved:bool=line_.arc>0 and d<line_.arc
	var point:Vector2
	var a:float
	if curved:
		var turned:float=line_.side*d/line_.radius
		point=line_.pivot+(line_.start-line_.pivot).rotated(turned)
		a=line_.in*PI*.5+turned
	else:
		point=line_.join+AXIS[line_.out]*(d-line_.arc)
		a=line_.out*PI*.5
	return {"at":point,"yaw":a,"d":d,"k":line_.side/float(line_.radius) if curved else 0.0}

# 玩具使用四轮转向。各轮距瞬时圆心不同，沿各自圆弧滚动，直线段的轮速相同。
static func wheel(line_:Dictionary,step:Dictionary,local:Vector2) -> Vector2:
	if line_.radius==0:return Vector2(0,-step.d/TIRE)
	var bend:float=line_.side/line_.radius
	var along:=Vector2(1.0-bend*local.y,bend*local.x)
	var spin:float=minf(step.d,line_.arc)*along.length()+maxf(0,step.d-line_.arc)
	return Vector2(along.angle() if step.k!=0 else 0.0,-spin/TIRE)

static func park(point:Vector2,heading:int) -> Dictionary:
	return {"at":point,"yaw":heading*PI*.5,"d":0.0,"k":0.0}

# 在小巴自身的坐标里安排步行路线。站台在背面时从车头前的斑马线绕过。
func walk(at:int,heading:int,order:int,board:bool) -> Dictionary:
	var base:=stop(at,heading)
	var angle:=heading*PI*.5
	var curb:Vector2
	if board:curb=(waiting(at,order)-base).rotated(-angle)
	else:curb=Vector2(-4+(order%3)*16,39+(order/3)*13)
	var path:=[curb]
	if curb.y<0:
		path.append(Vector2(50,-33))
		path.append(Vector2(50,34))
	path.append(Vector2(DOOR.x,31))
	path.append(DOOR)
	if not board:path.reverse()
	var length:=0.0
	for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
	return {"path":path,"length":length,"base":base,"yaw":angle}

static func pedestrian(route:Dictionary,fraction:float) -> Vector2:
	var dist:float=route.length*clampf(fraction,0,1)
	var local:Vector2=route.path.back()
	for i in range(1,route.path.size()):
		var a:Vector2=route.path[i-1]
		var b:Vector2=route.path[i]
		var length:=a.distance_to(b)
		if length>.001 and dist<=length:
			local=a.lerp(b,dist/length)
			break
		dist-=length
	return route.base+local.rotated(route.yaw)
