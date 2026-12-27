extends RefCounted
## 一套中心线同时决定描画、点线引导、数字键和小鸭的实际滑行。每一笔独立量长度。
const CENTER:=Vector2(560,340)
const CELL:=10.0
const PEN_RADIUS:=43.0

class Stroke:
	var path:=PackedVector2Array()
	var arc:=PackedFloat32Array([0.0])
	var segment:=PackedVector2Array()
	var anchors:=PackedVector2Array()
	var span:=0.0
	var count:=0
	var step:=0.0
	var closed:=false

	func _init(p:Vector2) -> void:
		path.append(p)

	func add(p:Vector2) -> void:
		var v:=p-path[-1]
		if v.length_squared()<.0001:return
		span+=v.length()
		segment.append(v.normalized())
		arc.append(span)
		path.append(p)

	func finish() -> void:
		closed=path[0].distance_squared_to(path[-1])<.01
		count=maxi(1,roundi(span/CELL))
		step=span/float(count)
		for i in range(count*2+(0 if closed else 1)):anchors.append(point(i*step*.5))

	func point(s:float) -> Vector2:
		if s<=0:return path[0]
		if s>=span:return path[-1]
		var j:=clampi(arc.bsearch(s)-1,0,segment.size()-1)
		return path[j]+segment[j]*(s-arc[j])

	func direction(s:float) -> Vector2:
		return (point(s+9)-point(s-9)).normalized()

	# 小手在末端提前抬起、急弯处漏过少量短格，保留足量连续轨迹后吸附收口。
	func normalize(marks:String) -> String:
		if marks.count("1")<ceili(count*.82):return marks
		if not marks.contains("0000"):return "1".repeat(count)
		var edge_cap:=mini(8,roundi(count*.14))
		var first:=marks.find("1")
		var last:=marks.rfind("1")
		if first<0:return marks
		if closed:
			var ring:=marks.substr(first)+marks.left(first)
			var run:=0
			var large:=0
			for i in count:
				if ring[i]=="0":run+=1
				else:
					if run>edge_cap:return marks
					if run>=4:large+=1
					run=0
			if run>edge_cap or (run>=4 and large>0) or large>1:return marks
			return "1".repeat(count)
		if first+(count-1-last)>edge_cap:return marks
		if marks.substr(first,last-first+1).contains("0000"):return marks
		return "1".repeat(count)

	# 合法的最短拖动至少跨过两个格心。闭合圈的第一格与末格相邻，不能当成孤立点。
	# 兼容 v1.11–v1.15 原落盘语义：带 "0000" 的旧半途笔迹可正常回读，其余未收口与畸形串仍严拒。
	func valid_marks(marks:String) -> bool:
		if marks.length()!=count or marks.count("0")+marks.count("1")!=count:return false
		if marks.contains("0") and marks.count("1")>=ceili(count*.82) and not marks.contains("0000"):return false
		var padded:=(marks[-1] if closed else "0")+marks+(marks[0] if closed else "0")
		return not padded.contains("010")

	func gap(marks:String) -> Vector2i:
		var best:=Vector2i(-1,0)
		var run:=0
		for i in count:
			run=run+1 if marks[i]=="0" else 0
			if run>best.y:best=Vector2i(i+1-run,run)
		return best

var number:int
var strokes:Array[Stroke]=[]
var length:=0.0

func _begin(x:float,y:float) -> void:
	strokes.append(Stroke.new(Vector2(x,y)))

func _line(x:float,y:float) -> void:
	strokes[-1].add(Vector2(x,y))

func _bend(a:Vector2,b:Vector2,c:Vector2) -> void:
	var pen:=strokes[-1]
	var p:=pen.path[-1]
	var samples:=maxi(8,ceili((p.distance_to(a)+a.distance_to(b)+b.distance_to(c))/9.0))
	for i in range(1,samples+1):
		pen.add(p.bezier_interpolate(a,b,c,float(i)/samples))

func _zero(x:float,w:float) -> void:
	_begin(x,180)
	var v:=.552285
	_bend(Vector2(x-w*v,180),Vector2(x-w,340-160*v),Vector2(x-w,340))
	_bend(Vector2(x-w,340+160*v),Vector2(x-w*v,500),Vector2(x,500))
	_bend(Vector2(x+w*v,500),Vector2(x+w,340+160*v),Vector2(x+w,340))
	_bend(Vector2(x+w,340-160*v),Vector2(x+w*v,180),Vector2(x,180))

func _init(n:int) -> void:
	number=n
	match n:
		0:_zero(560,114)
		1:
			_begin(560,180)
			_line(560,500)
		2:
			_begin(452,251)
			_bend(Vector2(478,151),Vector2(650,157),Vector2(666,251))
			_bend(Vector2(680,333),Vector2(579,363),Vector2(450,500))
			_line(678,500)
		3:
			_begin(457,220)
			_bend(Vector2(525,147),Vector2(656,178),Vector2(655,254))
			_bend(Vector2(654,301),Vector2(612,328),Vector2(549,330))
			_bend(Vector2(624,330),Vector2(671,360),Vector2(671,415))
			_bend(Vector2(671,506),Vector2(526,533),Vector2(449,451))
		4:
			_begin(542,180)
			_line(431,394)
			_line(689,394)
			_begin(627,180)
			_line(627,500)
		5:
			_begin(477,180)
			_line(460,331)
			_bend(Vector2(540,278),Vector2(668,302),Vector2(668,403))
			_bend(Vector2(668,508),Vector2(523,535),Vector2(449,459))
			_begin(477,180)
			_line(657,180)
		6:
			_begin(639,180)
			_bend(Vector2(529,199),Vector2(449,290),Vector2(449,400))
			_bend(Vector2(449,457),Vector2(500,500),Vector2(560,500))
			_bend(Vector2(622,500),Vector2(671,457),Vector2(671,400))
			_bend(Vector2(671,343),Vector2(624,303),Vector2(563,303))
			_bend(Vector2(503,303),Vector2(452,344),Vector2(449,400))
		7:
			_begin(442,180)
			_line(678,180)
			_line(510,500)
		8:
			_begin(560,180)
			_bend(Vector2(458,180),Vector2(408,277),Vector2(560,331))
			_bend(Vector2(726,390),Vector2(681,500),Vector2(560,500))
			_bend(Vector2(439,500),Vector2(394,390),Vector2(560,331))
			_bend(Vector2(712,277),Vector2(662,180),Vector2(560,180))
		9:
			_begin(671,279)
			_bend(Vector2(671,220),Vector2(623,180),Vector2(560,180))
			_bend(Vector2(497,180),Vector2(449,222),Vector2(449,279))
			_bend(Vector2(449,336),Vector2(497,378),Vector2(558,378))
			_bend(Vector2(620,378),Vector2(671,336),Vector2(671,279))
			_bend(Vector2(671,366),Vector2(625,455),Vector2(526,500))
		10:
			_begin(414,180)
			_line(414,500)
			_zero(612,96)
	for stroke in strokes:
		stroke.finish()
		length+=stroke.span

func blank() -> Array:
	var result:=[]
	for stroke in strokes:result.append("0".repeat(stroke.count))
	return result

func touches(p:Vector2,radius:float=PEN_RADIUS) -> bool:
	for stroke in strokes:
		for a in stroke.anchors:
			if p.distance_squared_to(a)<=radius*radius:return true
	return false

func first_gap(marks:Array) -> Vector3:
	for i in strokes.size():
		var stroke:=strokes[i]
		var gap:=stroke.gap(marks[i])
		if gap.y>0:return Vector3(i,gap.x*stroke.step,(gap.x+gap.y)*stroke.step)
	return Vector3(-1,0,0)
