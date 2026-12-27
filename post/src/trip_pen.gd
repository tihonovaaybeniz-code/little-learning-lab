extends RefCounted
## 把多折、弧形笔画按长度跟踪。断笔留墨，重新落笔可以从星星或整笔起点接上。
var path:=PackedVector2Array()
var ink:=PackedVector2Array()
var lengths:=PackedFloat32Array()
var length:=0.0
var progress:=0.0
var active:=false
var misses:=0
var start_at:=0.0
var last:=Vector2.ZERO
var down:=Vector2.ZERO
var reach:=0.0
var returning:=false

func prepare(points:PackedVector2Array) -> void:
	path=points
	lengths.clear()
	lengths.append(0)
	length=0
	for i in range(1,path.size()):
		length+=path[i].distance_to(path[i-1])
		lengths.append(length)
	ink.clear()
	progress=0
	misses=0
	pause()

func sample(f:float) -> Vector2:
	if path.is_empty():return Vector2.ZERO
	var d:=clampf(f,0,1)*length
	for k in range(1,path.size()):
		if d<=lengths[k]:
			return path[k-1].lerp(path[k],clampf((d-lengths[k-1])/maxf(.001,lengths[k]-lengths[k-1]),0,1))
	return path[-1]

func head() -> Vector2:
	return sample(progress/maxf(length,.001))

func pause() -> void:
	active=false
	returning=false
	reach=0

func start(p:Vector2) -> void:
	pause()
	if path.size()<2:return
	var radius:=98.0 if misses>=2 else 78.0
	returning=progress>0 and p.distance_to(path[0])<=radius and p.distance_to(head())>radius
	if not returning and p.distance_to(head())>radius:return
	active=true
	start_at=progress
	down=p
	last=p

func add(p:Vector2) -> void:
	if not active:return
	var distance:=last.distance_to(p)
	if distance<.3:return
	# 低帧设备收到的连续事件可能相隔整条长横，沿手指连线细分，避免跳过折角。
	var steps:=clampi(ceili(distance/9),1,160)
	for k in steps:
		var at:=last.lerp(p,float(k+1)/steps)
		if returning:
			if at.distance_to(head())<=56:
				returning=false
				down=at
			continue
		reach=maxf(reach,at.distance_to(down))
		_advance(at,distance/steps)
	last=p

func _advance(p:Vector2,travel:float) -> void:
	var allowance:=82.0 if misses>=2 else 62.0
	var span:=minf(length,progress+minf(80.0,travel*2+20))
	var best:=progress
	var score:=head().distance_squared_to(p)
	for i in range(1,path.size()):
		if lengths[i]<=progress:continue
		if lengths[i-1]>span:break
		var a:=path[i-1]
		var b:=path[i]
		var delta:=b-a
		var f:=clampf(delta.dot(p-a)/maxf(.001,delta.length_squared()),0,1)
		var d:=lerpf(lengths[i-1],lengths[i],f)
		if d<=progress:continue
		var point:=a+delta*f
		var error:=p.distance_squared_to(point)
		if error<=allowance*allowance and error<score:
			best=minf(span,d)
			score=error
	if best<=progress:return
	# 必须确实向书写方向移动。落在末端、反向回擦、长按均不能当作整笔。
	if reach<minf(8,length*.17):return
	if (p-down).dot(sample(best/length)-sample(start_at/length))<=0 and progress<=start_at:return
	progress=best
	ink.clear()
	for i in path.size():
		if lengths[i]>=progress:break
		ink.append(path[i])
	ink.append(head())

func finish(p:Vector2) -> bool:
	if not active:return false
	add(p)
	var advanced:=progress-start_at
	var need:=minf(25,length*.21)
	var covered:=progress>=length*(.58 if misses>=2 else .71)
	# 确实顺着笔画写到末尾后，允许小手继续滑出格子再抬起。
	# 只写了部分时仍需接近终点。反向、原地轻触、斜穿折角沿用原判定。
	var end_ok:=progress>=length*.90 or p.distance_to(path[-1])<=clampf(length*.32,46,105)
	var ok:=advanced>0 and reach>=minf(need,maxf(1.5,(length-start_at)*.3)) and covered and end_ok
	if not ok and progress>=length-.01:
		# 若尾部是一次短促抖动，保留可再次接笔的末段。
		progress=maxf(0,length-need)
	if not ok:misses+=1
	pause()
	return ok
