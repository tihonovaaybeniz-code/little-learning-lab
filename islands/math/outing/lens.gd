extends RefCounted
## 正交相机的度量以一格为一单位。投影、射线选取、拖动吸附和辅助指示来自同一变换。
const B=preload("res://math/outing/brick.gd")
const PORT:=Rect2(8,102,834,506)
const AREA:=Rect2(123,106,715,496)
const TILT:=0
const FACE:=1
const TOP:=2
const ORBIT:=.55357436
const LIFT:=.626
const HOME:=Vector2(480.5,354)
const EMPTY:=Vector3i(-1,-1,-1)
var size:=Vector3i(3,3,3)
var unit:=94.0
var basis:=Basis.IDENTITY
var focus:=Vector3.ZERO
var spin:=0.0
var pitch:=0.0
var mode:=TILT
var side:=0

static func yaw_for(look:int,which:int) -> float:
	return 0.0 if look==TOP else (which*PI*.5+(ORBIT if look==TILT else 0.0))

static func pitch_for(look:int) -> float:return [LIFT,0.0,PI*.5][look]

static func axes(yaw:float,elevation:float) -> Basis:
	# 右手坐标系。第三轴从场景指向眼睛，正面朝前，右面朝右。
	return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-elevation)

func setup(bounds:Vector3i,look:int,which:int) -> void:
	size=bounds
	mode=look
	side=posmod(which,4)
	orient(yaw_for(mode,side),pitch_for(mode))

func orient(yaw:float,elevation:float) -> void:
	spin=yaw
	pitch=elevation
	basis=axes(spin,pitch)
	focus=Vector3(size)*.5-Vector3.UP*.14
	var span:=Vector3(size)+Vector3(.59,.61,.59)
	var w:=basis.x.abs().dot(span)
	var h:=basis.y.abs().dot(span)
	unit=minf(173.0,minf((AREA.size.x-24.0)/w,(AREA.size.y-24.0)/h))

func project(p:Vector3) -> Vector2:
	var relative:=p-focus
	return HOME+Vector2(relative.dot(basis.x),-relative.dot(basis.y))*unit

func plane(p:Vector2,depth:float=0) -> Vector3:
	var offset:Vector2=(p-HOME)/unit
	return focus+offset.x*basis.x-offset.y*basis.y+depth*basis.z

func corner(at:Vector3i) -> Vector2:return project(Vector3(at))
func aim(piece:Array) -> Vector2:return project(B.floor_point(piece))

func take_aim(piece:Array) -> Vector2:
	var t:=B.floor_point(piece)
	var high:=B.size_of(piece[0],piece[4]).y
	if piece[0]==B.ELBOW:
		# 凹角的质心可能落在几何边界上，取弯角内支点的中心。
		t=Vector3(B.origin(piece)+B.offsets(piece)[0])+Vector3(.5,0,.5)
	return project(t+Vector3.UP*high)

func mark(face:int) -> Vector2:
	var p:=Vector3(size.x*.5,-.08,size.z*.5)
	match face:
		B.FRONT:p.z=size.z+.17
		B.RIGHT:p.x=size.x+.17
		B.BACK:p.z=-.17
		B.LEFT:p.x=-.17
	return project(p)

# 一条射线可能穿过多个格子。返回距观察者最近的实物，后排不能穿透前排被误拿。
func _front(ray:Vector3,anchor:Vector3) -> float:
	var high:=INF
	var low:=-INF
	for axis in 3:
		var step:float=basis.z[axis]
		var offset:float=anchor[axis]-ray[axis]
		if absf(step)<.000001:
			if offset>.001 or offset< -1.001:return -INF
		else:
			var a:=offset/step
			var b:=(offset+1.0)/step
			low=maxf(low,minf(a,b))
			high=minf(high,maxf(a,b))
			if high<low-.0001:return -INF
	return high

func hit(p:Vector2,grid:Array) -> Dictionary:
	var ray:=plane(p)
	var t:=EMPTY
	var which:=-1
	var depth:=-INF
	for i in grid.size():
		if grid[i]<0:continue
		var pos:=B.point(i)
		var contact:=_front(ray,Vector3(pos))
		if contact>depth:
			depth=contact
			t=pos
			which=grid[i]
	if which>=0:return {"id":which,"cell":t,"point":ray+basis.z*depth}
	if basis.z.y>.0001:
		var ground:=ray-basis.z*(ray.y/basis.z.y)
		var square:=Vector3i(floori(ground.x),0,floori(ground.z))
		if B.inside(square,size):return {"id":-1,"cell":square,"point":ground}
	return {"id":-1,"cell":EMPTY,"point":Vector3.ZERO}

func pick(p:Vector2,stack:Array,grid:Array) -> int:
	var contact:=hit(p,grid)
	if contact.id>=0:return contact.id
	var nearest:=-1
	var limit:=clampf(unit*.49,32.0,53.0)
	for i in stack.size():
		var d:=p.distance_to(take_aim(stack[i]))
		if d<limit:
			nearest=i
			limit=d
	return nearest

# 拖的是整块零件，吸附的是朝下的接触面。宽梁可以按中间或靠近两端的位置放下。
func find_drop(p:Vector2,kind:int,turn:int,hue:int,pieces:Array,grid:Array) -> Dictionary:
	var empty:={"piece":[],"reason":"edge","at":p}
	if mode==FACE or not AREA.grow(43).has_point(p):return empty
	var extent:=B.size_of(kind,turn)
	if extent.x>size.x or extent.z>size.z:return empty
	var hit_cell:Vector3i=hit(p,grid).cell
	var best:=INF
	var result:=empty
	for z in size.z-extent.z+1:
		for x in size.x-extent.x+1:
			var part:=B.drop_piece(kind,x,z,turn,hue,grid)
			var at:=aim(part)
			var dist:=p.distance_to(at)
			var over:=false
			var end_dist:=dist
			for d in B.offsets(part):
				if d.y>0:continue
				if hit_cell.x==x+d.x and hit_cell.z==z+d.z:over=true
				var pin:=project(Vector3(x+d.x+.5,part[2],z+d.z+.5))
				end_dist=minf(end_dist,p.distance_to(pin))
			if not over and end_dist>maxf(50.0,unit*.74):continue
			var reason:=B.conflict(part,size,pieces,grid)
			var rank:=minf(dist,end_dist+unit*.42)
			if over:rank-=unit*.23
			if reason!="" and dist>unit*.32:rank+=unit*.33
			if rank<best:
				best=rank
				result={"piece":part,"reason":reason,"at":at}
	return result

func pose() -> Transform3D:
	# 主工地给左侧的工具留空，物理相机仍需落在整个视口的中心线上。
	var target:=plane(PORT.get_center())
	return Transform3D(basis,target*100.0+basis.z*1480.0)
