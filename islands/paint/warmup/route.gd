extends RefCounted
## 虚线只给方向。滑翔机按顺序掠过宽风门就可以，门与门之间鼓励自己画。
const NAMES := [
	"晨风跑道","追风筝","小叶子","小山尖","云楼梯","连绵山",
	"彩虹桥","月牙船","大回弯","双拱桥","绕湖一周","爱心信",
	"小河漂流","小鱼游","大小浪","云滑梯","弯弯河","燕子点水",
	"翻跟头","蝴蝶结","蜗牛壳","卷卷风","大星星","飞行庆典",
	"桃子云","薄荷云","葡萄云"
]
const GROUPS := ["直线转角","圆圆的弯","起伏波浪","回环花样","随心飞"]
const BASIC := 24
const FREE := 3
const TRIAL := BASIC+FREE
const COUNT := TRIAL+FREE
const MAX_GATES := 10
const HOME := Vector2(218,354)
const LO := Vector2(68,162)
const HI := Vector2(1212,532)

var path := PackedVector2Array()
var gates := PackedVector2Array()
var marks := PackedInt32Array()
var reach := PackedFloat32Array()
var distance := PackedFloat32Array()
var length := 0.0

static func lock(p:Vector2) -> Vector2:
	return p.clamp(LO,HI).round()

static func free_page(i:int) -> bool:
	return i>=BASIC and i<TRIAL

static func base(i:int) -> int:
	return i-FREE if i>=TRIAL else i

static func name_at(i:int) -> String:
	return NAMES[base(i)]+("试飞" if i>=TRIAL else "")

func start() -> Vector2:
	return HOME if path.is_empty() else lock(path[0])

func _put(p:Vector2,gate:bool=false) -> void:
	if not path.is_empty():
		if p.distance_squared_to(path[-1])<0.01:return
		length+=path[-1].distance_to(p)
	path.append(p)
	distance.append(length)
	if gate:
		gates.append(p)
		marks.append(path.size()-1)

func _lines(points:Array) -> void:
	for p in points:_put(p,not path.is_empty())

func _bend(a:Vector2,b:Vector2,end:Vector2) -> void:
	var begin:=path[-1]
	for k in range(1,17):
		_put(begin.bezier_interpolate(a,b,end,k/16.0),k==16)

func _arc(origin:Vector2,r:Vector2,first:float,turn:float,parts:int) -> void:
	for k in range(parts*10+1):
		_put(origin+Vector2.from_angle(first+turn*k/(parts*10.0))*r,k>0 and k%10==0)

func _wave(id:int,parts:int) -> void:
	for k in range(parts*10+1):
		var t:=k/(parts*10.0)
		var x:=156.0+968.0*t
		var y:=350.0
		match id:
			6:y=486.0-298.0*sin(PI*t)
			7:
				x=1280.0-x
				y=198.0+302.0*sin(PI*t)
			9:y=468.0-258.0*absf(sin(TAU*t))
			12:y-=145.0*sin(3.0*PI*t)
			13:y+=63.0*sin(4.0*PI*t)
			14:y-=lerpf(171.0,47.0,t)*sin(3.0*PI*t)
			17:y=490.0-265.0*absf(cos(3.0*PI*t))
		_put(Vector2(x,y),k>0 and k%10==0)

func _coil(outward:bool) -> void:
	for k in 101:
		var t:=(100-k if outward else k)*0.01
		var r:=Vector2(446,172).lerp(Vector2(113,69),t)
		var a:=0.12+TAU*1.35*t
		if outward:a=PI-a
		var stop:=k in ([16,30,42,54,64,74,84,92,100] if outward else [8,16,26,36,46,58,70,84,100])
		_put(Vector2(640,350)+r*Vector2.from_angle(a),stop)

func _finish() -> void:
	# 相邻风门的感应区留一道缝。交叉航迹上只点亮眼前一扇。
	for i in gates.size():
		var before:=start() if i==0 else gates[i-1]
		var gap:=before.distance_to(gates[i])
		if i+1<gates.size():gap=minf(gap,gates[i].distance_to(gates[i+1]))
		reach.append(clampf(gap*0.445,54.0,78.0))

func make(id:int) -> void:
	match id:
		0:_lines([Vector2(180,350),Vector2(410,350),Vector2(640,350),Vector2(870,350),Vector2(1100,350)])
		1:_lines([Vector2(188,494),Vector2(414,420),Vector2(640,346),Vector2(866,272),Vector2(1092,198)])
		2:_lines([Vector2(1092,198),Vector2(866,272),Vector2(640,346),Vector2(414,420),Vector2(188,494)])
		3:_lines([Vector2(164,490),Vector2(402,340),Vector2(640,190),Vector2(878,340),Vector2(1116,490)])
		4:_lines([Vector2(176,506),Vector2(418,506),Vector2(418,348),Vector2(688,348),Vector2(688,190),Vector2(910,190),Vector2(1114,190)])
		5:_lines([Vector2(144,475),Vector2(392,200),Vector2(640,475),Vector2(888,200),Vector2(1136,475)])
		6,7,9:_wave(id,4)
		8:
			_lines([Vector2(188,192),Vector2(506,192),Vector2(879,192)])
			_arc(Vector2(879,348),Vector2(174,156),-PI*0.5,PI,2)
			_lines([Vector2(506,504),Vector2(188,504)])
		10:_arc(Vector2(640,350),Vector2(435,166),PI*0.5,TAU,8)
		11:
			_put(Vector2(640,518))
			_bend(Vector2(542,470),Vector2(298,386),Vector2(298,277))
			_bend(Vector2(298,166),Vector2(525,140),Vector2(640,259))
			_bend(Vector2(755,140),Vector2(982,166),Vector2(982,277))
			_bend(Vector2(982,386),Vector2(738,470),Vector2(640,518))
		12,14,17:_wave(id,6)
		13:_wave(id,8)
		15:
			_put(Vector2(144,186))
			_bend(Vector2(348,186),Vector2(361,211),Vector2(416,339))
			_bend(Vector2(465,455),Vector2(469,502),Vector2(640,502))
			_bend(Vector2(789,502),Vector2(858,489),Vector2(918,343))
			_bend(Vector2(968,219),Vector2(1014,205),Vector2(1136,205))
		16:
			_put(Vector2(354,181))
			_bend(Vector2(591,153),Vector2(969,181),Vector2(969,256))
			_bend(Vector2(969,313),Vector2(847,329),Vector2(640,350))
			_bend(Vector2(433,371),Vector2(311,387),Vector2(311,444))
			_bend(Vector2(311,519),Vector2(689,547),Vector2(926,519))
		18:
			_lines([Vector2(150,490),Vector2(394,490),Vector2(640,490)])
			_arc(Vector2(640,337),Vector2(200,153),PI*0.5,-TAU,4)
			_lines([Vector2(886,490),Vector2(1130,490)])
		19:
			for k in 97:
				var a:=TAU*k/96.0
				_put(Vector2(640+433*sin(a),350+153*sin(2.0*a)),k>0 and k%12==0)
		20,21:_coil(id==21)
		22:
			for k in 6:
				var a:=k*TAU*0.4-PI*0.5
				_put(Vector2(640,362)+Vector2(467,185)*Vector2.from_angle(a),k>0)
		23:
			_lines([Vector2(117,466),Vector2(282,198),Vector2(444,466),Vector2(598,466)])
			_arc(Vector2(598,334),Vector2(137,132),PI*0.5,-TAU,4)
			_bend(Vector2(755,466),Vector2(774,237),Vector2(927,237))
			_bend(Vector2(1080,237),Vector2(1078,466),Vector2(1163,466))
	_finish()

func along(value:float) -> Vector2:
	if path.is_empty():return HOME
	if value<=0.0:return path[0]
	if value>=length:return path[-1]
	var i:=clampi(distance.bsearch(value),1,path.size()-1)
	return path[i-1].lerp(path[i],inverse_lerp(distance[i-1],distance[i],value))

func design(source:PackedVector2Array) -> bool:
	# 只把最长的一笔做成试飞路线。按弧长放门，密集的小圈也留出重新起笔的空间。
	for p in source:_put(p)
	if length<165.0:return false
	var gap:=maxf(171.0,length/9.0)
	var last:=path[0]
	var next:=gap*0.88
	var stations:=PackedFloat32Array()
	for k in range(1,181):
		var value:=length*k/180.0
		if value<next or value>length-95.0:continue
		var p:=along(value)
		if p.distance_to(last)<123.0:continue
		stations.append(value)
		last=p
		next=value+gap
	if path[-1].distance_to(last)>=117.0:
		stations.append(length)
	elif not stations.is_empty() and length-stations[-1]<gap:
		var prior:=path[0] if stations.size()==1 else along(stations[-2])
		if prior.distance_to(path[-1])>=117.0:stations[-1]=length
	if stations.is_empty():return false
	# 把新风门插回折线，保留孩子原来的拐点和抬笔位置。
	var route:=path
	var sizes:=distance
	path=PackedVector2Array()
	distance=PackedFloat32Array()
	length=0.0
	var i:=0
	for j in route.size():
		while i<stations.size() and stations[i]<=sizes[j]+0.01:
			var t:=clampf(inverse_lerp(sizes[j-1],sizes[j],stations[i]),0.0,1.0)
			_put(route[j-1].lerp(route[j],t),true)
			i+=1
		_put(route[j])
		if i>=stations.size():break
	_finish()
	return gates.size()>0 and gates.size()<=MAX_GATES

func advance(index:int,a:Vector2,b:Vector2) -> int:
	# 风门看整段笔迹，不只看系统最后一次报来的点。稀疏触屏也能一笔穿过多扇门。
	var delta:=b-a
	var squared:=delta.length_squared()
	if squared<0.01:return index
	var previous:=0.0
	while index<gates.size():
		var gate:=gates[index]
		var t:=clampf((gate-a).dot(delta)/squared,previous,1.0)
		if gate.distance_squared_to(a+t*delta)>reach[index]*reach[index]:break
		index+=1
		previous=t
	return index

func scan(index:int,points:PackedVector2Array) -> int:
	for k in range(1,points.size()):index=advance(index,points[k-1],points[k])
	return index
