extends RefCounted
## 棋盘每格有相同落差。点按、立体轨道、滚动和回放共用坐标，防止拐弯处球与槽分开。
const Kit=preload("res://math/marble/catalog.gd")
const RECT:=Rect2(0,99,968,518)
const CENTER:=Vector2(484,358)
const FACE:=Basis(Vector3.RIGHT,-0.643501109)
const VIEW:=Vector3(0,.6,.8)
const CELL:=132.0
const DROP:=12.0
const TOP:=144.0
const RADIUS:=17.0
const CUP_Z:=4.13
const CUP_Y:=23.0
const LOCAL:=Vector3(-289,144,-146.333333)
const SWITCH_GAP:=1.45

static func xyz(col:float,row:float) -> Vector3:
	return LOCAL+Vector3(col*CELL,-DROP*(col+row),row*CELL)

static func center(k:int) -> Vector3:
	return xyz(k%Kit.COLS,floori(k/float(Kit.COLS)))

static func project(p:Vector3) -> Vector2:
	return CENTER+Vector2(p.x,.6*p.z-.8*p.y)

static func cup(column:int) -> Vector3:
	var p:=xyz(column,CUP_Z)
	p.y=CUP_Y
	return p

static func cell_at(pos:Vector2,expanded:bool=false,allowed:Array=[]) -> int:
	var best:=-1
	var size:=Vector2(75,56) if expanded else Vector2(66,44.5)
	var score:=INF
	for i in Kit.SIZE:
		if not allowed.is_empty() and i not in allowed:continue
		var delta:Vector2=(pos-project(center(i)))/size
		if absf(delta.x)>1 or absf(delta.y)>1:continue
		var d:=delta.length_squared()
		if d<score:
			best=i
			score=d
	return best

static func cup_at(pos:Vector2) -> int:
	for col in Kit.COLS:
		var dif:=pos-project(cup(col))
		if absf(dif.x)<=64 and dif.y>=-48 and dif.y<=45:return col
	return -1

# X 轴是行进切向，Y 轴为球心到接触点的反向，Z 轴沿轨道横截面。
# 直轨与四分之一圆弧在格子边界拥有同位置、同切向。
static func frame(lane:int,t:float) -> Transform3D:
	var x:=t-.5
	var z:=0.0
	var dx:=1.0
	var dz:=0.0
	match lane:
		2:
			x=0
			z=t-.5
			dx=0
			dz=1
		3:
			var a:=t*PI*.5
			x=.5*sin(a)-.5
			z=.5-.5*cos(a)
			dx=cos(a)
			dz=sin(a)
		4:
			var a:=t*PI*.5
			x=.5-.5*cos(a)
			z=.5*sin(a)-.5
			dx=sin(a)
			dz=cos(a)
	var dir:=Vector3(dx*CELL,-(dx+dz)*DROP,dz*CELL).normalized()
	var side:=Vector3(-dz,0,dx)
	var up:=side.cross(dir).normalized()
	return Transform3D(Basis(dir,up,side),Vector3(x*CELL,-(x+z)*DROP,z*CELL))

static func ball_center(origin:Vector3,lane:int,t:float) -> Vector3:
	var f:=frame(lane,t)
	return origin+f.origin+f.basis.y*RADIUS

static func ready() -> Vector3:
	return ball_center(xyz(-1,0),1,.5)

static func ledger() -> Array:
	var bins:=[]
	for _i in Kit.COLS:bins.append([0,0])
	return bins

# 每颗球独立走过关节。拨片只在有球经过时翻转，按颜色分路始终按红心与蓝星的固定方向。
static func walk(layout:Array,balls:Array) -> Dictionary:
	var visits:=Kit.empty()
	var results:=[]
	var bins:=ledger()
	var reason:=""
	var issue:=-1
	for color in balls:
		var k:=0
		var intake:=Kit.EAST
		var steps:=[]
		var cup_no:=-1
		while k>=0 and k<Kit.SIZE:
			var code:int=layout[k]
			if code==0 or Kit.entry(code)!=intake:
				reason="gap" if code==0 else "join"
				issue=k
				break
			var out:=Kit.exit_for(code,visits[k],color)
			var lane:=Kit.lane(intake,out)
			steps.append({"k":k,"lane":lane,"code":code,"out":out,"entry":intake,"visit":visits[k]})
			visits[k]+=1
			var next:=Kit.next_cell(k,out)
			if next<0:
				issue=k
				reason="edge"
				break
			k=next
			intake=out
		if k>=Kit.SIZE:
			cup_no=k-Kit.SIZE
			bins[cup_no][color]+=1
		results.append({"color":color,"steps":steps,"cup":cup_no,"intake":intake})
		if reason!="":break
	return {"traces":results,"bins":bins,"issue":issue,"reason":reason}

static func goals(card:Dictionary) -> Array:
	var bins:=ledger()
	if card.group not in [Kit.GUESS,Kit.FREE]:
		for i in card.targets.size():bins[card.targets[i]][card.balls[i]]+=1
	return bins

static func matches(card:Dictionary,route:Dictionary,prediction:int) -> bool:
	if route.reason!="":return false
	match card.group:
		Kit.FREE:return true
		Kit.GUESS:return prediction==route.traces[0].cup
	return route.bins==goals(card)

# 只采用已经连到此格的实际入口。如果从末尾倒着搭，可以转向后再试。
static func intake_at(layout:Array,balls:Array,k:int) -> int:
	var route:=walk(layout,balls)
	for trace in route.traces:
		for step in trace.steps:
			if step.k==k:return step.entry
	if route.issue==k and route.reason!="edge":return route.traces.back().intake
	if k%Kit.COLS!=0 and layout[k-1]!=0 and Kit.exit_for(layout[k-1],0,0)==Kit.EAST:return Kit.EAST
	if k>=Kit.COLS and layout[k-Kit.COLS]!=0 and Kit.exit_for(layout[k-Kit.COLS],0,0)==Kit.SOUTH:return Kit.SOUTH
	return Kit.EAST
