extends RefCounted
## 一笔的坐标、笔型和距离。表演按实际走过的路程取位置，不受触屏上报频率影响。
const Route := preload("res://paint/warmup/route.gd")
const MAX_POINTS := 192
const MIN_MOVE := 10.0
const ALPHABET := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"

var brush := 0
var points := PackedVector2Array()
var spans := PackedFloat32Array()
var hits := PackedInt32Array()
var length := 0.0
var extent := 0.0
var before := 0
var passed := 0
var code := ""

func trace(ink:int,path:PackedVector2Array,route:Route,start:int) -> void:
	brush=ink
	code=""
	points=path
	before=start
	passed=start
	spans.resize(points.size())
	hits.resize(points.size())
	length=0.0
	extent=0.0
	for i in points.size():
		if i>0:
			length+=points[i-1].distance_to(points[i])
			extent=maxf(extent,points[0].distance_to(points[i]))
			passed=route.advance(passed,points[i-1],points[i])
		spans[i]=length
		hits[i]=passed

func along(value:float) -> Vector2:
	if value<=0.0:return points[0]
	if value>=length:return points[-1]
	var i:=clampi(spans.bsearch(value),1,points.size()-1)
	return points[i-1].lerp(points[i],inverse_lerp(spans[i-1],spans[i],value))

func tangent(value:float) -> Vector2:
	var axis:=along(value+16.0)-along(value-16.0)
	if axis.length_squared()<1.0:axis=along(value+16.0)-along(value)
	return Vector2.RIGHT if axis.length_squared()<1.0 else axis.normalized()

func prefix(value:float) -> PackedVector2Array:
	if value>=length:return points
	var result:=points.slice(0,maxi(1,spans.bsearch(value)))
	var end:=along(value)
	if result[-1].distance_squared_to(end)>0.001:result.append(end)
	return result

func gates_at(value:float,route:Route) -> int:
	if value>=length:return passed
	var i:=clampi(spans.bsearch(value)-1,0,points.size()-1)
	return route.advance(hits[i],points[i],along(value))

func encode() -> String:
	# 每个坐标固定四个可打印字符。首位标记抬笔，两个位记笔型，其余是 11 位横坐标、10 位纵坐标。
	if not code.is_empty():return code
	for k in points.size():
		var p:=points[k]
		var value:=((4 if k==0 else 0)|brush)<<21 | int(p.x)<<10 | int(p.y)
		for n in [18,12,6,0]:code+=ALPHABET[(value>>n)&63]
	return code

static func decode(text:String) -> Array:
	# 先返回临时笔画，整页的起笔连续性和门序另由画页核对。
	var strokes:=[]
	var ink:=-1
	var path:=PackedVector2Array()
	if text.is_empty() or text.length()%4!=0:return []
	for k in range(0,text.length(),4):
		var value:=0
		for n in range(k,k+4):
			var digit:=ALPHABET.find(text[n])
			if digit<0:return []
			value=value<<6 | digit
		var p:=Vector2((value>>10)&2047,value&1023)
		if p!=Route.lock(p):return []
		var style:=(value>>21)&3
		if (value>>23)==1:
			if ink>=0:strokes.append([ink,path])
			ink=style
			path=PackedVector2Array()
		if ink!=style or path.size()>=MAX_POINTS or (not path.is_empty() and path[-1]==p):return []
		path.append(p)
	strokes.append([ink,path])
	return strokes
