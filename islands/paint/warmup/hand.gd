extends RefCounted
## 手指抬起前的试画独立于画页。切后台、取消、移出或误触都可整笔撤走。
const Route := preload("res://paint/warmup/route.gd")
const Page := preload("res://paint/warmup/page.gd")
const Mark := preload("res://paint/warmup/mark.gd")
const PICKUP := 104.0
const JITTER := 6.0

var tag := ""
var armed := false
var down := Vector2.ZERO
var farthest := 0.0
var offset := Vector2.ZERO
var points := PackedVector2Array()
var wet: Mark
var room := 0

func clear() -> void:
	tag=""
	armed=false
	farthest=0.0
	offset=Vector2.ZERO
	points=PackedVector2Array()
	wet=null

func begin(target:String,p:Vector2) -> void:
	tag=target
	down=p
	armed=true

func grab(page:Page,brush:int) -> void:
	var start:=Route.lock(down) if page.free_draw else page.head()
	if not page.free_draw and start.distance_to(down)>PICKUP:
		tag="near"
		return
	offset=start-down
	points.append(start)
	room=mini(page.room(),Mark.MAX_POINTS)
	wet=Mark.new()
	wet.trace(brush,points,page.route,page.passed())

static func _gap(a:Vector2,b:Vector2,c:Vector2) -> float:
	var axis:=c-a
	var t:=clampf((b-a).dot(axis)/maxf(1.0,axis.length_squared()),0.0,1.0)
	return b.distance_squared_to(a+t*axis)

func _thin(route:Route) -> void:
	# 长笔优先合并近似共线的点。若某点见证了穿门，就保留它与两侧的转向。
	var loss:=INF
	var drop:=-1
	for i in range(1,points.size()-1):
		if points[i-1]==points[i+1]:continue
		var d:=_gap(points[i-1],points[i],points[i+1])
		if d>=loss:continue
		if route.advance(wet.hits[i-1],points[i-1],points[i+1])!=wet.hits[i+1]:continue
		loss=d
		drop=i
	if drop<0:
		# 剩余空间太少，优先保留已经飞过的门，等抬手后提示换纸。
		points.resize(room)
	else:points.remove_at(drop)

func draw(p:Vector2,page:Page,last:bool) -> bool:
	farthest=maxf(farthest,p.distance_to(down))
	# 抓住机翼边缘也从机身中心起飞，滑动一小段后自然回到手指下。
	var q:=Route.lock(p+offset*maxf(0.0,1.0-farthest/360.0))
	if q==points[-1] or (not last and q.distance_to(points[-1])<JITTER):return false
	if room<2:return false
	var n:=points.size()
	var route:=page.route
	if n>=2 and points[-2]!=q and _gap(points[-2],points[-1],q)<1.8 and \
			route.advance(wet.hits[-2],points[-2],q)==route.advance(wet.passed,points[-1],q):
		points[-1]=q
	else:points.append(q)
	wet.trace(wet.brush,points,route,page.passed())
	if points.size()>room:
		_thin(route)
		wet.trace(wet.brush,points,route,page.passed())
	return true

func ready(page:Page) -> bool:
	if not armed or wet==null:return false
	return page.free_draw or (farthest>=12.0 and wet.extent>=Mark.MIN_MOVE)
