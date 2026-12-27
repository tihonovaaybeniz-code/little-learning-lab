extends RefCounted
## 只记录沿目标笔画向前的路程。每段最多两个端点，抬手、回蹭或短暂滑出不擦掉已写的部分。
var points:=PackedVector2Array()
var path:=PackedVector2Array()
var piece:=0
var progress:=0.0
var active:=false
var tries:=0
var moved:=false
var anchor:=0.0
var furthest:=0.0
var crossed:=false
var retracing:=false

func clear() -> void:
	pause()
	points.clear()
	path.clear()
	piece=0
	progress=0
	tries=0

func pause() -> void:
	active=false
	moved=false
	crossed=false
	retracing=false
	anchor=0
	furthest=0

func has_ink() -> bool:
	return piece>0 or progress>8

func tip() -> Vector2:
	return points[-1] if not points.is_empty() else Vector2.ZERO

func guided() -> bool:
	return tries>=2

func start(p:Vector2,coords:PackedVector2Array) -> bool:
	if path!=coords:
		clear()
		path=coords.duplicate()
	pause()
	if path.size()<2:return false
	if points.is_empty():points.append(path[0])
	# 孩子写到拐角后可能习惯从头重描。保留已有进度，手指回到拐角后继续接竖。
	if piece>0 and p.distance_to(path[0])<106:
		retracing=true
		active=true
		return true
	var a:=path[piece]
	var b:=path[piece+1]
	var d:=a.direction_to(b)
	var length:=a.distance_to(b)
	var along:float=d.dot(p-a)
	var reach:=128.0 if guided() else 103.0
	# 可以重新从头描，也可以接着最后的亮点，避免在终点点一下就算写完。
	if absf(d.cross(p-a))>reach or along < -reach:return false
	if along>minf(length*.91,progress+minf(reach,length*.35)):return false
	active=true
	anchor=clampf(along,0,length)
	furthest=anchor
	return true

func add(p:Vector2) -> void:
	if not active:return
	var a:=path[piece]
	if retracing:
		if p.distance_to(a)<104:retracing=false
		return
	var b:=path[piece+1]
	var length:=a.distance_to(b)
	var d:=a.direction_to(b)
	var along:float=d.dot(p-a)
	var offset:=absf(d.cross(p-a))
	# 在“三”的三横间保持区分。飞出去的离群点忽略，回到路线后继续。
	var width:=114.0 if guided() else 94.0
	if offset>width or along<0 or along>length+145:return
	var dist:=minf(length,along)
	furthest=maxf(furthest,dist)
	if furthest-anchor<minf(32,length*.10):return
	moved=true
	if dist<=progress:return
	progress=dist
	var head:=a+d*progress
	if points.size()==piece+1:points.append(head)
	else:points[piece+1]=head
	if piece>=path.size()-2:return
	# 横折允许在拐角附近分两次完成，仍须先向右写过大半，不能直接斜穿。
	var corner:=minf(108.0 if guided() else 96.0,length*(.32 if guided() else .30))
	if p.distance_to(b)>corner:return
	points[piece+1]=b
	piece+=1
	progress=0
	anchor=0
	furthest=0
	crossed=true

func finish(p:Vector2) -> bool:
	if not active:return false
	add(p)
	var length:=path[-2].distance_to(path[-1])
	var target:=length*(.55 if guided() else .66)
	var ok:=moved and piece==path.size()-2 and progress>=target
	if ok:
		clear()
	else:
		if not crossed:tries+=1
		pause()
	return ok
