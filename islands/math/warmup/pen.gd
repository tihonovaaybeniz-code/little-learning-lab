extends RefCounted
## 一次落指只跟一笔。按下和移动仅形成预览，取消不会留下半笔或写盘。
const Rails=preload("res://math/warmup/rails.gd")
const STEP:=5.0
const MIN_TRAVEL:=22.0
const LIMIT:=Rails.PEN_RADIUS*Rails.PEN_RADIUS

# 每格取两个锚点。保留拐角、交叉口附近的候选位置，下一小段走向明确后自然选出成本最低的连续路径。
# 只可在同一笔上走相邻几格，闭合圈可跨越首尾，换方向、倒着走均可。两组数值缓冲轮流使用。
class Row:
	var cost:=PackedFloat32Array()
	var pos:=PackedInt32Array()
	var low:=PackedInt32Array()
	var high:=PackedInt32Array()
	var error:=PackedFloat32Array()

	func _init(size:int) -> void:
		cost.resize(size)
		cost.fill(INF)
		pos.resize(size)
		low.resize(size)
		high.resize(size)
		error.resize(size)

class Follower:
	var stroke:Rails.Stroke
	var prior:Row
	var next:Row
	var best:=-1
	var score:=INF

	func _init(model:Rails.Stroke,p:Vector2) -> void:
		stroke=model
		var size:=model.anchors.size()
		prior=Row.new(size)
		next=Row.new(size)
		for i in size:
			var d:=p.distance_squared_to(model.anchors[i])
			if d>LIMIT and not _near_end(i,p,d):continue
			prior.cost[i]=d/LIMIT
			prior.pos[i]=i
			prior.low[i]=i
			prior.high[i]=i
			score=minf(score,prior.cost[i])

	# 滑过尽头一点很常见。只沿端点切线多留空间，不能从侧面斜穿进来。
	func _near_end(i:int,p:Vector2,d2:float) -> bool:
		if stroke.closed or d2>68.0*68.0:return false
		var last:=stroke.anchors.size()-1
		if i!=0 and i!=last:return false
		var end:=stroke.anchors[i]
		var axis:=(end-stroke.anchors[1 if i==0 else last-1]).normalized()
		var extra:=p-end
		return extra.dot(axis)>0 and absf(extra.cross(axis))<=31.0

	func walk(p:Vector2,delta:Vector2) -> void:
		if score==INF:return
		var points:=stroke.anchors
		var size:=points.size()
		var reach:=2 if delta.length()<6 else 3
		best=-1
		score=INF
		next.cost.fill(INF)
		for i in size:
			var d:=p.distance_squared_to(points[i])
			if d>LIMIT and not _near_end(i,p,d):continue
			var winner:=-1
			var value:=INF
			var shift:=0
			var mismatch:=0.0
			for step in range(-reach,reach+1):
				var j:=i-step
				if stroke.closed:j=posmod(j,size)
				elif j<0 or j>=size:continue
				if prior.cost[j]==INF:continue
				var diff:=(points[i]-points[j]-delta).length_squared()
				var sum:=prior.cost[j]+diff/32.0
				if sum<value:
					winner=j
					value=sum
					shift=step
					mismatch=diff
			if winner<0:continue
			var position:=prior.pos[winner]+shift
			next.pos[i]=position
			next.low[i]=mini(prior.low[winner],position)
			next.high[i]=maxi(prior.high[winner],position)
			next.error[i]=prior.error[winner]+mismatch
			next.cost[i]=value+d/LIMIT
			if next.cost[i]<score:
				score=next.cost[i]
				best=i
		var exchange:=prior
		prior=next
		next=exchange

	func coverage() -> float:
		return (prior.high[best]-prior.low[best])*stroke.step*.5

	func marked(old:String) -> String:
		var raw:=old.to_ascii_buffer()
		for i in range(prior.low[best],prior.high[best]+1):
			# 两端之间每经过一个格心才涂亮一格。路径跨度很大时也只走完整一圈。
			if i%2!=0:raw[posmod(i,stroke.count*2)/2]=49
			if i-prior.low[best]>=stroke.count*2:break
		return raw.get_string_from_ascii()

var track:Rails
var active:=-1
var last:=Vector2.ZERO
var origin:=Vector2.ZERO
var prior:=[]
var preview:=[]
var _followers:Array[Follower]=[]
var _power:=0.0
var _marker:=0
var _reach:=0.0

func start(model:Rails,marks:Array,p:Vector2) -> void:
	clear()
	track=model
	prior=marks
	preview=marks.duplicate()
	origin=p
	last=p
	_power=0
	_marker=0
	_reach=0
	for stroke in track.strokes:_followers.append(Follower.new(stroke,p))

func clear() -> void:
	track=null
	prior=[]
	preview=[]
	active=-1
	_followers.clear()

func move(p:Vector2) -> void:
	if track==null or not p.is_finite():return
	var d:=last.distance_to(p)
	if d<3.2:return
	# 稀疏触摸事件也要逐段过弯，不能仅凭按下和抬起都在圈上就补整圈。
	var steps:=maxi(1,roundi(d/STEP))
	var previous:=last
	for i in range(1,steps+1):
		var q:=last.lerp(p,float(i)/steps)
		_power+=previous.distance_squared_to(q)
		_reach=maxf(_reach,origin.distance_to(q))
		for f in _followers:f.walk(q,q-previous)
		previous=q
	last=p
	active=-1
	var score:=INF
	for i in _followers.size():
		if _followers[i].score<score:
			active=i
			score=_followers[i].score
	preview=prior.duplicate()
	if active>=0:preview[active]=_followers[active].marked(prior[active])

# 只在沿轨迹经过新的一段时响一下，来回摩擦同一格不会连续发声。
func checkpoint() -> bool:
	if active<0:return false
	var added:int=preview[active].count("1")-prior[active].count("1")
	var phase:=floori(4.0*added/track.strokes[active].count)
	if phase<=_marker:return false
	_marker=phase
	return phase<4

func finish() -> Array:
	if active<0 or _reach<MIN_TRAVEL:return prior
	var f:=_followers[active]
	# 垂直穿过笔画、在原地抖动、胡乱涂抹，不能靠一个碰巧相交的落点盖完滑梯。
	var limit:=_power*(.74 if f.stroke.span<=340.0 else .60)
	if f.coverage()<MIN_TRAVEL or f.prior.error[f.best]>limit:return prior
	preview[active]=f.stroke.normalize(preview[active])
	return preview
