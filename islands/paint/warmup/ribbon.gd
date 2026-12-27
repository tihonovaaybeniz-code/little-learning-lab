extends RefCounted
## 同一条笔迹既是飞行记录也是彩带。颜色和装饰按实际长度取样，快划的一段也能开出花来。
const Mark := preload("res://paint/warmup/mark.gd")
const Route := preload("res://paint/warmup/route.gd")
const PALE := Color("#FFFDF2")
const GOLD := Color("#FFCA48")
const POPPY := Color("#EB426B")
const DEEP := Color("#226487")
const AQUA := Color("#2BC7C6")
const BANDS := [
	[Color("#FF4D76"),Color("#FF9241"),Color("#FFCC3B"),Color("#69CE6E"),Color("#15C8C6"),Color("#4F93F6"),Color("#A26CEB"),Color("#F370C2")],
	[Color("#36BDDF"),Color("#6FE6C1"),Color("#42A4EF")],
	[Color("#FF8098"),Color("#FCAD67"),Color("#E563B5")],
	[Color("#8662D9"),Color("#608DF1"),Color("#C069DB")]
]

static func tone(brush:int,value:float) -> Color:
	var sequence:Array=BANDS[brush]
	var t:=value/(76.0 if brush==0 else 104.0)
	var i:=floori(t)%sequence.size()
	return sequence[i].lerp(sequence[(i+1)%sequence.size()],fposmod(t,1.0))

static func flower(n,p:Vector2,r:float,tint:Color,angle:float=0.0) -> void:
	for j in 5:
		var a:=j*TAU/5.0+angle
		var q:=p+Vector2.from_angle(a)*(r*0.56)
		n.blob(q+Vector2(0,r*0.11),r*0.47,tint.darkened(0.18))
		n.blob(q,r*0.47,tint)
		n.blob(q-Vector2(0.06,0.13)*r,r*0.29,tint.lightened(0.24))
	n.blob(p,r*0.39,PALE)
	n.blob(p,r*0.31,GOLD)

static func stamp(n,k:int,p:Vector2,r:float,value:float) -> void:
	var color:=tone(k,value)
	match k:
		0:
			for j in 4:
				n.curve(p+Vector2(0,r*0.25),r*(0.98-j*0.19),PI,TAU,BANDS[0][j*2],r*0.23)
			for d in [-1,1]:
				n.blob(p+Vector2(0.8*d,0.27)*r,r*0.33,PALE)
				n.blob(p+Vector2(0.54*d,0.36)*r,r*0.21,PALE)
		1:
			n.blob(p,r*1.07,Color("#FFFFFFFF"))
			n.blob(p,r,color.darkened(0.07))
			n.blob(p-Vector2.ONE*r*0.04,r*0.84,color.lightened(0.35))
			n.curve(p,r*0.68,3.45,4.55,PALE,r*0.16)
			n.curve(p,r*0.74,0.49,1.39,Color("#AEFFDB"),r*0.12)
			n.blob(p+Vector2(0.33,-0.38)*r,r*0.12,Color.WHITE)
		2:flower(n,p,r,color,0.009*value)
		3:
			n.star(p+Vector2(0,r*0.12),r*1.07,Color("#B96661"))
			n.star(p,r*1.06,PALE)
			n.star(p,r*0.87,GOLD)
			n.shimmer(p-Vector2(0.11,0.15)*r,r*0.30,PALE)

static func _strip(n,points:PackedVector2Array,colors:PackedColorArray,width:float) -> void:
	if points.size()<2:return
	var lower:=Color("#51285338")
	n.draw_polyline(points,lower,width+6.0,true)
	n.draw_polyline(points,PALE,width+3.0,true)
	n.draw_polyline_colors(points,colors,width,true)
	n.draw_polyline(points,Color(1,1,1,0.29),width*0.34,true)
	for i in [0,points.size()-1]:
		n.blob(points[i],0.5*width+1.3,PALE)
		n.blob(points[i],0.5*width,colors[i])
		n.blob(points[i],0.13*width,Color(1,1,1,0.45))

static func paint(n,mark:Mark,offset:float,travel:float,space:float) -> void:
	var k:=mark.brush
	var path:=mark.prefix(travel)
	if path.size()<2 or travel<2.0:
		if mark.points.size()==1:stamp(n,k,path[0],19.0,offset)
		return
	var width:float=[24.0,13.0,12.0,16.0][k]
	var band:=PackedVector2Array([path[0]])
	var colors:=PackedColorArray([tone(k,offset)])
	var distance:=0.0
	for i in range(1,path.size()):
		var d:=path[i-1].distance_to(path[i])
		if d<0.01:continue
		var count:=maxi(1,ceili(d/space))
		for j in range(1,count+1):
			var part:=float(j)/count
			band.append(path[i-1].lerp(path[i],part))
			colors.append(tone(k,offset+distance+d*part))
		distance+=d
		# 很急的回头弯分成两个圆头，避免粗线连接处长出尖刺。
		if i+1<path.size() and path[i-1].direction_to(path[i]).dot(path[i].direction_to(path[i+1]))< -0.34:
			_strip(n,band,colors,width)
			band=PackedVector2Array([path[i]])
			colors=PackedColorArray([tone(k,offset+distance)])
	_strip(n,band,colors,width)
	var gap:=maxf(space*2.65,70.0 if k==0 else 43.0)
	var station:=fposmod(0.48*gap-offset,gap)
	while station<=travel:
		var q:=mark.along(station)
		var t:=station+offset
		# 拐弯时装饰向弯外展开。用实际笔迹的切线算，慢慢回放也能看到同一个花样。
		var bend:=mark.tangent(station-22.0).cross(mark.tangent(station+22.0))
		var turn:=absf(bend)
		var r:=11.8+2.2*sin(t*0.05)+turn*4.6
		var normal:=mark.tangent(station).orthogonal()
		var side:=1.0 if floori(t/gap)%2 else -1.0
		if turn>0.22:side=signf(bend)
		if k==0:
			n.shimmer(q+normal*side*(5.0+turn*4.0),5.5+turn*3.2,PALE)
		else:
			q+=normal*side*(3.1+turn*6.0)
			stamp(n,k,q,r,t)
			if k==1:n.blob(q-normal*side*r*1.17,r*0.34,PALE)
			if k==3:n.shimmer(q+normal*side*r*1.37,5.0+turn*2.2,PALE)
		station+=gap

static func chevron(n,p:Vector2,dir:Vector2,tint:Color,size:float) -> void:
	if dir.length_squared()<0.4:return
	var x:=dir*size
	var y:=Vector2(-x.y,x.x)
	for side in [-1.0,1.0]:
		n.stroke(p-x*0.44+y*(0.62*side),p+x*0.48,PALE,size*0.74)
	for side in [-1.0,1.0]:
		n.stroke(p-x*0.44+y*(0.62*side),p+x*0.48,tint,size*0.37)

static func route_hint(n,route:Route,start:int) -> void:
	if route.gates.is_empty() or start>=route.gates.size():return
	var from:=0 if start==0 else route.marks[start-1]
	var line:=route.path.slice(from)
	if line.size()<2:return
	n.draw_polyline(line,Color("#22597236"),21.0,true)
	n.draw_polyline(line,Color("#FFFEF1C7"),16.0,true)
	var begin:=route.distance[from]
	var next:=route.distance[route.marks[start]]
	var s:=begin+10.0
	# 即使来回涂满整片天空，试飞时也只生成有限数量的引导点。
	var hop:=maxf(23.0,(route.length-begin)/160.0)
	while s<=route.length:
		var p:=route.along(s)
		n.blob(p,4.8 if s<next else 3.5,Color("#1DA09F") if s<next else Color("#6B96B4CC"))
		s+=hop
	var middle:=(begin+next)*0.5
	chevron(n,route.along(middle),route.along(middle-7).direction_to(route.along(middle+7)),POPPY,16.0)

static func guide_point(route:Route,head:Vector2,passed:int,t:float) -> Vector2:
	if route.gates.is_empty():return Vector2(292.0+627.0*t,354.0-106.0*sin(TAU*t))
	if passed>=route.gates.size():return head
	var start:=0 if passed==0 else route.marks[passed-1]
	var stop:=route.marks[passed]
	var best:=INF
	var begin:=route.distance[start]
	for i in range(start,stop):
		var a:=route.path[i]
		var b:=route.path[i+1]
		var d:=b-a
		var u:=clampf((head-a).dot(d)/maxf(0.01,d.length_squared()),0,1)
		var gap:=head.distance_squared_to(a+u*d)
		if gap>=best:continue
		best=gap
		begin=lerpf(route.distance[i],route.distance[i+1],u)
	if best>115.0*115.0:return head.lerp(route.gates[passed],t)
	var ideal:=route.along(lerpf(begin,route.distance[stop],t))
	return ideal+(head-route.along(begin))*pow(1.0-t,2.0)
