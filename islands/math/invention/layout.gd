extends RefCounted
## 立体底板、触点、机关、提示和投影共用一个局部坐标系。倾角只影响投影，不改轴距。
const Plans=preload("res://math/invention/plans.gd")
const Train=preload("res://math/invention/train.gd")
const Clay=preload("res://islets/pottery.gd")
const PORT:=Rect2(0,96,1280,624)
const BOARD:=Rect2(35,108,938,430)
const CENTER:=Vector2(504,324)
const TILT:=.14
const BUTTONS:=["map","free","pick/1","pick/2","pick/3","reverse","undo","next"]
const X:=[87,226,386,546,706,860,1003,1168]
const WIDTH:=[132,128,152,152,152,137,133,182]
const TINY:=.50
var card:Plans
var scale:=1.0
var origin:=Vector2.ZERO
var centers:=[]
var axis_spacing:=[]
var limits:=[]
var pipes:=[]

func _init(data:Plans) -> void:
	card=data
	# 把每个轴上能合法放入的最大齿顶算进去，以免装满后被底板边缘或工具栏切断。
	var low:=Vector2.ZERO
	var high:=Vector2.ZERO
	for i in card.points.size():
		var biggest:=0
		if i<card.fixed.size():biggest=card.fixed[i]
		else:
			var trial:=card.blank()
			for size in [3,2,1]:
				trial[i-card.fixed.size()]=size
				if Train.assemble(card,trial).issue=="":
					biggest=size
					break
		limits.append(biggest)
		var extra:Vector2=Vector2.ONE*(Train.RADII[biggest]+Train.ADDENDUM+3)
		low=low.min(card.points[i]-extra)
		high=high.max(card.points[i]+extra)
	var bounds:=high-low
	scale=minf(1.25,minf(861.0/bounds.x,380.0/bounds.y))
	origin=(high+low)*.5
	for i in card.points.size():
		var delta:Vector2=(card.points[i]-origin)*scale
		centers.append(CENTER+Vector2(delta.x,delta.y*cos(TILT)))
	for i in centers.size():
		var space:=9999.0
		for j in centers.size():
			if i!=j:space=minf(space,centers[i].distance_to(centers[j]))
		axis_spacing.append(space)
	for i in card.gates.size():pipes.append(_pipe(i))

static func frame() -> Basis:
	return Clay.FACE*Basis(Vector3.RIGHT,TILT)

static func surface(p:Vector2,depth:float=0) -> Vector3:
	return Clay.FACE*Vector3(p.x-Clay.FOCUS.x,Clay.FOCUS.y-p.y,depth)

func axle(i:int) -> Vector3:
	var local:Vector2=(card.points[i]-origin)*scale
	return surface(CENTER)+frame()*Vector3(local.x,-local.y,0)

static func camera() -> Transform3D:
	return Transform3D(Clay.FACE,surface(PORT.get_center(),1550.0))

static func button(i:int) -> Rect2:
	return Rect2(X[i]-WIDTH[i]*.5,549,WIDTH[i],148)

static func supply(kind:int) -> Vector2:
	return Vector2(X[kind+1],608)

static func paper(i:int) -> Rect2:
	return Rect2(214+170*(i%6),203+114*(i/6),156,103)

static func atlas_tool(id:String) -> Rect2:
	return Rect2(55,111,184,81) if id=="close" else Rect2(1008,111,207,81)

func bed(k:int) -> Vector2:
	return Vector2(1135,300) if card.gates.size()==1 else Vector2(1135,210+206*k)

func plant_scale() -> float:
	return 1.32 if card.gates.size()==1 else .79

func spout(k:int) -> Vector2:
	return bed(k)-Vector2(18,94)*plant_scale()

func _pipe(k:int) -> PackedVector2Array:
	var start:Vector2=centers[k+1]
	var end:=spout(k)
	var r:=plant_scale()
	var corner:=Vector2(987+16*k,end.y-18*r)
	return PackedVector2Array([start,Vector2(corner.x,start.y),corner,Vector2(end.x,corner.y),end])

func droplet(k:int,u:float) -> Vector2:
	var start:=spout(k)
	var finish:=bed(k)-Vector2(0,25)*plant_scale()
	return Vector2(lerpf(start.x,finish.x,u),lerpf(start.y,finish.y,u*u))

func in_pipe(k:int,u:float) -> Vector2:
	var tube:PackedVector2Array=pipes[k]
	var length:=0.0
	for j in range(1,tube.size()):length+=tube[j].distance_to(tube[j-1])
	var d:=length*clampf(u,0,1)
	for j in range(1,tube.size()):
		var interval:=tube[j].distance_to(tube[j-1])
		if interval>.001 and d<interval:return tube[j-1].lerp(tube[j],d/interval)
		d-=interval
	return tube[-1]

func radius(node:int,kind:int) -> float:
	if kind==0:return minf(47,.49*axis_spacing[node])
	return minf(.83*axis_spacing[node],maxf(42,(Train.RADII[kind]+Train.ADDENDUM)*scale+5))

func _nearest(p:Vector2,first:int,sizes:Array,drag:bool) -> int:
	var best:=-1
	var best_d:=1.0
	for i in range(first,centers.size()):
		var r:=radius(i,sizes[i])
		if drag:r=maxf(r,minf(68,axis_spacing[i]*.49))
		var d:float=p.distance_to(centers[i])
		# 相邻大齿轮可向外扩展命中范围，但必须先给每个圆窝留足 80 像素直径。
		if d<=minf(40.3,axis_spacing[i]*.49):return i
		if d/r<best_d:
			best_d=d/r
			best=i
	return best

func target(p:Vector2,sizes:Array) -> int:
	if not p.is_finite() or not BOARD.has_point(p):return -1
	var i:=_nearest(p,card.fixed.size(),sizes,true)
	return i-card.fixed.size() if i>=0 else -1

func hit(p:Vector2,sizes:Array,atlas:bool) -> String:
	if not p.is_finite() or not PORT.has_point(p):return ""
	if atlas:
		for id in ["close","create"]:
			if atlas_tool(id).has_point(p):return id
		for i in Plans.COUNT:
			if paper(i).has_point(p):return "page/"+str(i)
		return ""
	for i in BUTTONS.size():
		if button(i).has_point(p):return BUTTONS[i]
	if BOARD.has_point(p):
		var node:=_nearest(p,0,sizes,false)
		if node==0:return "crank"
		if node>0 and node<card.fixed.size():return "pump/"+str(node-1)
		if node>=card.fixed.size():return "slot/"+str(node-card.fixed.size())
	for k in card.gates.size():
		var pt:=bed(k)
		var r:=plant_scale()
		if Rect2(pt.x-110,pt.y-59*r,220,205*r).has_point(p):return "pot/"+str(k)
	return ""

func position(id:String) -> Vector2:
	if id=="crank":return centers[0]
	if id=="close" or id=="create":return atlas_tool(id).get_center()
	if id.begins_with("page/"):return paper(int(id.get_slice("/",1))).get_center()
	if id.begins_with("slot/"):return centers[card.fixed.size()+int(id.get_slice("/",1))]
	if id.begins_with("pot/"):return bed(int(id.get_slice("/",1)))
	if id.begins_with("pump/"):return centers[1+int(id.get_slice("/",1))]
	var index:=BUTTONS.find(id)
	if index>=0:return button(index).get_center()
	return Vector2.ZERO
