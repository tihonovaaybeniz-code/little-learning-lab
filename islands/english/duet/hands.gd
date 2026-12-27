extends RefCounted
## 触点的角色、命中和起始时间在按下时一次确定。跨区拖拽不能变身为对面的另一次挑选。
const Layout=preload("res://english/duet/layout.gd")
const Scene=Layout.Scene
const HOLD:=0.56
const SLOP:=25.0
var live:={}

func clear() -> void:
	live.clear()

func find(id:String) -> Dictionary:
	for finger in live.values():
		if finger.id==id and not finger.out:return finger
	return {}

func busy() -> bool:
	return not live.is_empty()

func down(m,key:int,p:Vector2) -> bool:
	if live.has(key) or live.size()>=2:return false
	var id:=Layout.hit(m,p)
	if id.is_empty():return false
	var owner:=Layout.owner(id)
	for old in live.values():
		if old.owner==owner or old.owner<0 or owner<0:return false
	var kind:="tap"
	if id.left(-1) in ["wish","offer","trim"]:kind="carry"
	if id=="tool" and not m.row.worked:kind="handle"
	if id=="center" and m.state() in [Scene.DONE,Scene.ALBUM]:kind="spin"
	live[key]={"id":id,"owner":owner,"from":p,"p":p,"kind":kind,"start":Time.get_ticks_msec(),
		"span":0.0,"out":false,"heard":false,"drag":false,"fraction":0.0,"sweep":0.0,
		"hi":0.0,"lo":0.0,"reversed":false,"turn":0.0}
	return true

func _held(finger:Dictionary,dt:float) -> bool:
	finger.span=maxf(finger.span+dt,(Time.get_ticks_msec()-finger.start)*.001)
	if finger.span<HOLD or finger.out or finger.drag or finger.heard:return false
	finger.heard=true
	return true

func tick(g,dt:float) -> void:
	for finger in live.values():
		if _held(finger,dt):g.preview(finger.id)

func _handle(m,f:Dictionary,p:Vector2) -> void:
	var travel:Vector2=p-f.from
	match m.shop[4]:
		"turn":
			# 圆盘转过约七十度即可，无需精细地画完一整圈。穿过轴心的横扫不计为旋转。
			var was:Vector2=f.p-Layout.machine(m)
			var now:=p-Layout.machine(m)
			if was.length()>25.0 and now.length()>25.0:
				var angle:=was.angle_to(now)
				if absf(angle)<2.26:f.sweep+=angle
			f.fraction=clampf(absf(f.sweep)/1.22,0.0,1.0)
		"shake":
			f.hi=maxf(f.hi,travel.x)
			f.lo=minf(f.lo,travel.x)
			if (f.hi>34 and f.hi-travel.x>32) or (f.lo< -34 and travel.x-f.lo>32):f.reversed=true
			f.fraction=1.0 if f.reversed else minf(0.64,absf(travel.x)*.013)
			f.sweep=clampf(travel.x/65.0,-1.0,1.0)
		_:
			var direction:=Layout.direction(m)
			var amount:=travel.dot(direction)
			f.fraction=clampf(amount/69.0,0,1)
			if absf(travel.cross(direction))>maxf(70,amount*1.24):f.fraction=0

func route(g,key:int,kind:String,p:Vector2) -> void:
	if not live.has(key):return
	var f:Dictionary=live[key]
	if kind=="cancel":
		live.erase(key)
		return
	if kind not in ["move","up"]:return
	var m=g.m
	var distance:float=p.distance_to(f.from)
	if not Layout.AREA.has_point(p):f.out=true
	if f.owner>=0:
		var own_left:=Layout.seat(m,f.owner)==0
		if (own_left and p.x>799) or (not own_left and p.x<481):f.out=true
	if not f.out and _held(f,0.0):g.preview(f.id)
	if distance>SLOP and not f.heard and not f.out:
		# 只有真实 move 才开始拖动，孤立的远距离抬手不能成为投递或机关操作。
		if f.kind=="tap" or (kind=="up" and not f.drag):f.out=true
		else:f.drag=true
	if f.drag and not f.out:
		if f.kind=="handle":_handle(m,f,p)
		elif f.kind=="spin":
			var delta:float=p.x-f.p.x
			f.turn+=delta
			g.turn_product(delta)
	f.p=p
	if kind=="move":return
	live.erase(key)
	if f.out or f.heard:return
	if f.drag:
		match f.kind:
			"carry":
				if not Layout.CORE.has_point(p) or distance<62:return
			"handle":
				if f.fraction<.95:return
			_:return
	elif not Layout.area(m,f.id).grow(10).has_point(p):return
	g.act(f.id,f)
