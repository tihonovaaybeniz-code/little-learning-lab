extends RefCounted
## 只在脚下能到达的区域落笔。左上还要给换演员按钮和玩具的上半身留出位置。
const LO := Vector2(216,242)
const HI := Vector2(1140,483)
const SAMPLES := 48
const MIN_MARK := 12.0
const JITTER := 6.0

var points := PackedVector2Array()
var spans := PackedFloat32Array()
var joints := PackedFloat32Array()
var length := 0.0

static func lock_point(p:Vector2) -> Vector2:
	return p.clamp(LO,HI).round()

static func _error(a:Vector2,b:Vector2,c:Vector2) -> float:
	# 使用点到线段的距离。掉头的尖角即使刚好共线，仍然有保留价值。
	var d := c-a
	var t := clampf((b-a).dot(d)/maxf(1.0,d.length_squared()),0.0,1.0)
	return b.distance_squared_to(a+d*t)

static func sample(wet:PackedVector2Array,p:Vector2,last:bool=false) -> void:
	var tip := lock_point(p)
	if tip==wet[-1] or (not last and tip.distance_to(wet[-1])<JITTER):
		return
	if wet.size()>1 and _error(wet[-2],wet[-1],tip)<1.1:
		wet[-1] = tip
	else:
		wet.append(tip)
	if wet.size()<=SAMPLES+1:
		return
	# 一直不抬手时优先舍掉接近直线的内点，首尾始终跟孩子的动作一致。
	var best := INF
	var remove := 1
	for i in range(1,wet.size()-1):
		var loss := _error(wet[i-1],wet[i],wet[i+1])
		if loss<best:
			best = loss
			remove = i
	wet.remove_at(remove)
	if wet[remove]==wet[remove-1]:
		wet.remove_at(remove)

func _push(p:Vector2) -> void:
	if not points.is_empty():
		var distance := points[-1].distance_to(p)
		if distance<0.01:
			return
		length += distance
	points.append(p)
	spans.append(length)

func _round_turn(a:Vector2,b:Vector2,c:Vector2) -> void:
	# 只收圆笔画内部的拐角。连点形成的每个落点、每次抬笔的位置都原样经过。
	var ab := b-a
	var bc := c-b
	var bend := ab.normalized().dot(bc.normalized())
	var trim := minf(13.0,minf(ab.length(),bc.length())*0.26)
	if bend>0.98 or bend< -0.91 or trim<1.0:
		_push(b)
		return
	var left := b-ab.normalized()*trim
	var right := b+bc.normalized()*trim
	_push(left)
	_push(b*0.5+(left+right)*0.25)
	_push(right)

func begin(anchor:Vector2) -> void:
	_push(anchor)

func append_piece(piece:PackedVector2Array) -> void:
	for i in range(1,piece.size()-1):
		_round_turn(piece[i-1],piece[i],piece[i+1])
	_push(piece[-1])
	joints.append(length)

func point(distance:float) -> Vector2:
	if distance<=0.0 or length<=0.0:
		return points[0]
	if distance>=minf(length,spans[-1]):
		return points[-1]
	# 按实际路程匀速取点，同样一条线不会因为某处手指采样密就突然慢下来。
	var low := 0
	var high := spans.size()-1
	while low+1<high:
		var middle := (low+high)>>1
		if spans[middle]<distance:
			low = middle
		else:
			high = middle
	return points[low].lerp(points[high],inverse_lerp(spans[low],spans[high],distance))

func direction(distance:float) -> Vector2:
	return (point(distance+12.0)-point(distance-12.0)).normalized()

func stations() -> PackedFloat32Array:
	# 每笔至少有一站，长笔画再分几站，静态玩法可以自己决定何时前进。
	var stops := PackedFloat32Array()
	var spare := 16-joints.size()
	var previous := 0.0
	for joint in joints:
		var extra := mini(spare,clampi(ceili((joint-previous)/240.0)-1,0,3))
		for i in extra:
			stops.append(lerpf(previous,joint,float(i+1)/(extra+1)))
		stops.append(joint)
		spare -= extra
		previous = joint
	return stops
