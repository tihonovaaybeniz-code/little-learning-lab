extends RefCounted
## 手下的预演和已完成的画纸分开。抬手前不改变任意一张作品。
const Layout := preload("res://paint/invention/layout.gd")
const Folio := preload("res://paint/invention/folio.gd")
const TAP := 9.0
const WHEEL_TAP := 17.0
var tag := ""
var start := Vector2.ZERO
var last := Vector2.ZERO
var moving := false
var armed := false
var from_tray := false
var closed := false
var limited := false
var picked := -1
var first := 0.0
var delta := 0.0
var base := []
var wet := {}
var tool := 0
var hue := 0
var rim := false

func reset() -> void:
	tag=""
	moving=false
	armed=false
	from_tray=false
	closed=false
	limited=false
	picked=-1
	first=0.0
	delta=0.0
	base=[]
	wet={}
	rim=false

static func _nearest(data:Dictionary,p:Vector2) -> int:
	var pos:=Layout.folded(Layout.loose(p,data.angle,data.tool),data.petals)
	# 从最上面的玻璃片开始找。摸到任何一份镜像，都能拿起同一件小物。
	for i in range(data.marks.size()-1,-1,-1):
		var mark:Dictionary=data.marks[i]
		if mark.tool<2:continue
		var center:=Layout.folded(Layout.loose(mark.path[0],data.angle,mark.tool),data.petals)
		if center.distance_to(pos)<=Layout.RADIUS[mark.tool]+3:return i if mark.tool==data.tool else -1
	return -1

func begin(action:String,p:Vector2,book:Folio,view_angle:float=0.0) -> void:
	reset()
	if action.is_empty():return
	start=p
	last=p
	tag=action
	armed=true
	var data:=book.current()
	tool=data.tool
	hue=data.hue
	first=data.angle
	match tag:
		"draw":
			if tool>=2:
				picked=_nearest(data,Layout.local(p,first,tool))
				if picked>=0:
					hue=data.marks[picked].hue
					return
			_seed(book,p)
		"dial":
			first=Layout.PETALS.find(data.petals)
			rim=p.distance_to(Layout.DIAL)>34
		"spin":
			first=view_angle
			rim=p.distance_to(Layout.STAGE)>48
		_:
			if tag.begins_with("tool"):tool=Layout.index(tag)

func _seed(book:Folio,p:Vector2) -> void:
	if book.full() and picked<0:
		limited=true
		return
	base=book.current().marks
	if picked>=0:
		base=base.duplicate()
		base.remove_at(picked)
	var path:=PackedVector2Array([Layout.local(p,first,tool)])
	wet={"tool":tool,"hue":hue,"path":path}

static func simplify(path:PackedVector2Array) -> PackedVector2Array:
	if path.size()<3:return path
	var result:=PackedVector2Array([path[0]])
	for i in range(1,path.size()-1):
		var a:=result[-1]
		var b:=path[i]
		var c:=path[i+1]
		var line:=c-a
		var ratio:=(b-a).dot(line)/maxf(1.0,line.length_squared())
		# 只合并顺着同一方向走的相邻短线，折返的尖角和小圈特意留住。
		if ratio<=0 or ratio>=1 or line.length_squared()>2500 or b.distance_squared_to(a+ratio*line)>0.6:
			if b!=a:result.append(b)
	if result[-1]!=path[-1]:result.append(path[-1])
	return result

func _trace(book:Folio,p:Vector2,end:bool) -> void:
	if closed or limited:return
	if not Layout.inside(p):
		# 滑出画面时珠子会回到手上，画笔则在边界收笔，不把回程横穿到镜子的另一边。
		if tool>=2:wet={}
		elif not wet.is_empty():closed=true
		return
	if wet.is_empty():
		if picked<0 or moving:_seed(book,p)
		return
	var q:=Layout.local(p,first,tool)
	if tool>=2:
		if wet.path[0]!=q:wet={"tool":tool,"hue":hue,"path":PackedVector2Array([q])}
		return
	var d:float=wet.path[-1].distance_squared_to(q)
	# 起笔给小手留一点晃动余量。确定在拉线以后，再用更密的采样保留弯角。
	if wet.path.size()==1 and d<=TAP*TAP:return
	if d<16.0 and (not end or d<2.0):return
	var path:PackedVector2Array=wet.path
	if path.size()>=Folio.MAX_SINGLE or book.total.x+path.size()>=Folio.MAX_POINTS:
		path=simplify(path)
		if path.size()<wet.path.size():wet={"tool":tool,"hue":hue,"path":path}
	path.append(q)
	if not book.room_for(path):
		limited=true
		return
	wet.path=path

func _rotate(p:Vector2,center:Vector2,knob:bool) -> void:
	if rim:
		var here:=p-center
		var before:=last-center
		if here.length_squared()>625 and before.length_squared()>625:
			var step:=angle_difference(before.angle(),here.angle())
			delta+=step*Layout.PETALS.size()/TAU if knob else rad_to_deg(step)
	else:
		var move:=p-start
		delta=move.x/52.0-move.y/67.0 if knob else move.x*0.66-move.y*0.28

func follow(p:Vector2,page:String,book:Folio,end:bool=false) -> void:
	if not armed or tag.is_empty():return
	if not Layout.PAPER.has_point(p):
		armed=false
		wet={}
		return
	var offset:=p-start
	var threshold:=WHEEL_TAP if tag=="dial" else TAP
	if offset.length_squared()>threshold*threshold:moving=true
	if tag.begins_with("tool"):
		# 从图标边缘抓起时，第一帧可能只移动两像素就离开按钮，仍要允许拖进镜中。
		if from_tray or offset.length()>42 or Layout.hit(page,p)!=tag:
			from_tray=true
			_trace(book,p,end)
	elif tag=="draw":
		_trace(book,p,end)
	elif tag in ["tube","dial","spin"]:
		match tag:
			"tube":delta=offset.x*0.83+offset.y*1.17
			"dial":_rotate(p,Layout.DIAL,true)
			"spin":_rotate(p,Layout.STAGE,false)
		if tag=="spin":
			if p.distance_to(Layout.STAGE)>346:armed=false
		elif not Layout.EDIT[tag].grow(42).has_point(p):armed=false
		var other:=Layout.hit(page,p)
		if not other.is_empty() and other!=tag:armed=false
		if end and not moving and other!=tag:armed=false
	elif Layout.hit(page,p)!=tag or offset.length_squared()>42.0*42.0:
		armed=false
	last=p

func index_now(tapped:bool=false) -> int:
	return posmod(roundi(first)+(1 if tapped and not moving else roundi(delta)),Layout.PETALS.size())

func folded_count(tapped:bool=false) -> int:
	return Layout.PETALS[index_now(tapped)]

func turned(tapped:bool=false) -> float:
	return first+(15.0 if tapped and not moving else delta)

func valid_ink() -> bool:
	if wet.is_empty() or not armed:return false
	if tool>=2:return Layout.inside(last)
	if closed and wet.path.size()==1:return false
	return Layout.inside(last) or (wet.path.size()>1 and last.distance_to(Layout.EYE)<=Layout.REACH+20.0)
