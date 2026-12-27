extends RefCounted
## 几何以两个铰链为基准，桥宽沿 z 轴，河道从镜头远端流向近端。
## 试装先在两条平行导轨上比较长度。过长时保留两条轨，避免两片桥面穿在一起。
const Bridge=preload("res://math/duet/bridge.gd")
const Pottery=preload("res://islets/pottery.gd")
const HALF:=272.0
const DECK:=64.0
const LEVEL:=22.0
const WATER:=-111.0
const START:=414.0
const TIRE:=17.0
const AXLE:=39.0
const DURATION:=3.8
const QUIET_DURATION:=1.2
const TRACK:=77.0

static func direction(side:int) -> int:
	return 1-2*side

static func hinge(side:int) -> Vector3:
	return Vector3(-direction(side)*HALF,0,0)

static func span(run:Bridge) -> int:
	if run.free_build():
		return maxi(1,run.card.value(0,run.pick[0]))+maxi(1,run.card.value(1,run.pick[1]))
	return run.card.target if run.card.kind=="gap" else 6

static func wing(run:Bridge,side:int) -> Dictionary:
	var slot:int=run.pick[side]
	if slot<0:return {}
	var cells:=3
	if run.card.kind in ["gap","free"]:cells=run.card.value(side,slot)
	var width:=2.0*HALF*cells/span(run)
	var rise:=LEVEL*run.card.meter(side,slot) if run.card.kind=="raise" else LEVEL*run.arch
	var length:=Vector2(width,rise).length()
	var angle:=direction(side)*atan2(rise,width)
	var over:=run.reason()=="long" or cells>span(run)
	var wait:bool=not run.latch[side]
	var offset:=Vector3(0,31.0 if wait else 0.0,-direction(side)*TRACK if over else 0.0)
	if cells>span(run):
		# 长布片本身已超出整把尺，留在前侧的量布轨，避免遮住出发点。
		offset.z=-direction(side)*(TRACK+46.0)
		offset.y+=24.0
	return {"side":side,"cells":cells,"width":width,"length":length,"rise":rise,
		"angle":angle,"offset":offset,"over":over,"slot":slot,
		"stamp":[slot,roundi(length*100),run.paints[side],run.decor[side]]}

static func pose(info:Dictionary,offset:Vector3,extent:float=1.0,high:float=-1) -> Transform3D:
	var angle:float=info.angle
	if high>=0 and high!=info.rise:
		angle=direction(info.side)*atan2(high,info.width)
		extent*=Vector2(info.width,high).length()/info.length
	var basis:=Basis(Vector3.BACK,angle)*Basis.from_scale(Vector3(maxf(.01,extent),1,1))
	return Transform3D(basis,hinge(info.side)+offset)

static func tip(info:Dictionary) -> Vector3:
	return pose(info,info.offset)*Vector3(direction(info.side)*info.length,0,0)

static func lane(run:Bridge) -> Array:
	var h:=0.0
	var seam:=0.0
	if run.card.kind=="raise" and run.ready():h=run.card.meter(0,run.pick[0])*LEVEL
	if run.free_build() and run.ready():
		h=run.arch*LEVEL
		# 自由桥可以长短不一。桥顶跟着接缝移动，两侧坡度各自由真实长度决定。
		seam=2*HALF*run.card.value(0,run.pick[0])/span(run)-HALF
	# 每段依次为起点、终点、左端高度和斜率。只有两端锁好且达标时才有可走的坡道。
	return [Vector4(-670,-HALF,0,0),Vector4(-HALF,seam,0,h/(HALF+seam)),
		Vector4(seam,HALF,h,-h/(HALF-seam)),Vector4(HALF,670,0,0)]

static func surface(road:Array,x:float) -> float:
	for line in road:
		if x>=line.x and x<=line.y:return line.z+line.w*(x-line.x)
	return 0

# 求与圆轮相切的路面最高支撑点。接缝处同时考虑棱角和两边的斜面。
static func axle_y(road:Array,x:float) -> float:
	var top:=-INF
	for line in road:
		if x<line.x-TIRE or x>line.y+TIRE:continue
		var hit:=clampf(x+TIRE*line.w/sqrt(1.0+line.w*line.w),line.x,line.y)
		var height:float=line.z+line.w*(hit-line.x)
		top=maxf(top,height+sqrt(maxf(0,TIRE*TIRE-(x-hit)*(x-hit))))
	return top

static func odometer(road:Array,x:float) -> float:
	var travelled:=x+START
	for line in road:
		var section:=clampf(x-line.x,0,line.y-line.x)
		travelled+=section*(sqrt(1.0+line.w*line.w)-1.0)
	return travelled

static func cart(road:Array,x:float) -> Dictionary:
	# 轴距固定。坡脚或桥顶附近，用两轴的实际接触高度修正车身俯仰。
	var pitch:=0.0
	var a:=Vector2.ZERO
	var b:=Vector2.ZERO
	for i in 7:
		var arm:=AXLE*cos(pitch)
		a.x=x-arm
		b.x=x+arm
		a.y=axle_y(road,a.x)
		b.y=axle_y(road,b.x)
		var next:=atan2(b.y-a.y,b.x-a.x)
		if absf(pitch-next)<.000001:
			pitch=next
			break
		pitch=next
	var center:=Vector3(x,(a.y+b.y)*.5,0)
	var spin:=[-(odometer(road,a.x)+AXLE)/TIRE-pitch,-(odometer(road,b.x)-AXLE)/TIRE-pitch]
	return {"body":Transform3D(Basis(Vector3.BACK,pitch),center),"spin":spin,"axles":[a,b]}

static func unit(u:float) -> float:
	var t:=clampf(u,0,1)
	return t*t*(3-2*t)

static func travel(t:float) -> float:
	return unit((t-.08)/.84)

static func sample(run:Bridge) -> Dictionary:
	var moving:=run.ready() and run.rolling>=0
	var t:=clampf(run.rolling,0,1) if moving else (1.0 if run.crossed and run.ready() else 0.0)
	var progress:=travel(t)
	var road:=lane(run)
	var data:=cart(road,lerpf(-START,START,progress))
	data.gate=unit(t/.105)*(1.0-unit((t-.92)/.08))
	data.t=t
	data.progress=progress
	data.water=unit((t-.035)/.93)
	data.moving=moving
	return data

static func boat_position(phase:float) -> Vector3:
	var bend:=unit((phase-.7)/.3)
	return Vector3(-102*bend,WATER,lerpf(-286,137,phase))

static func mast(run:Bridge) -> float:
	return 113.0 if run.card.kind=="raise" and run.card.extra>0 else 55.0

static func sail(run:Bridge) -> bool:
	return run.card.kind in ["beacon","raise"]
