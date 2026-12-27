extends RefCounted
## 只在画板上方演示，永远不进作品。小手可以画得完全不一样，也能随时重看任意一步。
const Sheet = preload("res://paint/sheet.gd")
const Friends = preload("res://paint/voyage/friends.gd")
const Lines = preload("res://paint/voyage/lines.gd")
const LABELS := [
	["点个泡泡","画条水波","绕一个圈"],
	["画个小圆圈","往外画短线","对称的花纹"],
	["点一滴雨","弯弯的彩虹","一排短线"],
	["画横线","画竖线","对称的手环"],
	["点大点","点小点","大小排排队"],
	["朝一个角画","换个方向画","围个三角形"],
	["画一道弧线","换粗一点的笔","添条亮边"],
	["画一个弯","绕进小漩涡","沿着背画珠子"],
	["画风筝骨架","对称的小星星","只画一边"],
	["刷上深底色","点颗亮星星","添上光芒"]
]
const SPECIAL := {
	12:"mirror",32:"mirror",41:"width",61:"width",72:"tool/2",81:"mirror",82:"single",90:"ground"
}
var paths := []
var control := ""
var radius := 12.0
var both := false
var hue := 6
var label := ""
var id := 0
var at := 0
var time := 0.0
var _sheet := Sheet.new()

func _line(points: PackedVector2Array, r: float = 10.0) -> void:
	var length := 0.0
	for i in range(1,points.size()):length+=points[i].distance_to(points[i-1])
	var duration := clampf(length/175.0,0.42,2.65)
	paths.append({"points":points,"r":r,"start":time,"end":time+duration,"length":length})
	time+=duration+0.18

func _point(x: float, y: float, r: float) -> void:
	_line(PackedVector2Array([Vector2(x,y)]),r)

func _path(a: Array, r: float = 10.0) -> void:
	_line(_sheet.pts(a),r)

func _smooth(a: Array, r: float = 10.0) -> void:
	_line(_sheet.curve(a),r)

func show(species: int, step: int) -> void:
	paths=[]
	time=0.0
	id=species
	at=clampi(step,0,3)
	label="我的小设计" if at==3 else LABELS[id][at]
	hue=Friends.FIRST_INK[id]
	control=SPECIAL.get(10*id+at,"")
	both=control=="mirror"
	if at==3:return
	match 10*id+at:
		0:_point(12,-10,17)
		1:_line(_sheet.wave(-119,42,224,20,1.5),11)
		2:_line(_sheet.disc(12,-10,57),8)
		10:_line(_sheet.disc(-51,0,36),10)
		11:_path([-16,0,75,0],11)
		12:_path([-35,-30,12,-96],11)
		20:_point(-59,-118,16)
		21:_smooth([-137,-90,-94,-117,-22,-134,56,-128,128,-98],12)
		22:
			for i in 3:_path([-30+i*30,-112,-30+i*30,-80],7)
		30:_path([-96,-6,96,-6],12)
		31:_path([0,-61,0,22],12)
		32:_smooth([-188,-5,-174,-19,-160,-36],9)
		40:_point(-49,-107,25)
		41:_point(1,-107,9)
		42:
			_point(48,-107,21)
			_point(90,-107,8)
		50:_path([0,-15,0,-142],12)
		51:_path([0,-15,138,-34],12)
		52:_path([-48,-14,0,-80,48,-14,-48,-14],7)
		60:_smooth([-112,10,-41,-31,52,-71,123,-80,185,-64],8)
		61:_smooth([-105,44,-21,6,59,-31,117,-45,161,-37],17)
		62:
			hue=11
			_smooth([-101,24,-23,-11,55,-50,111,-61,167,-53],6.5)
		70:_smooth([68,47,74,6,38,-23,-7,-17,-31,14,-27,55],9)
		71:_smooth([-27,55,2,77,40,62,45,27,23,12,6,31],9)
		72:_smooth([-26,-100,-62,-51,-68,0,-60,46,-83,101,-142,154],10)
		80:_path([0,0,-3,-149],11)
		81:_line(_sheet.burst(12,-102,38,17,5),7)
		82:
			for i in 3:_point(-31+i*27,76+20*i,10)
		90:hue=10
		91:_point(-30,-26,16)
		92:
			for i in 6:
				var v := Vector2.from_angle(i*PI/3.0)
				_line(PackedVector2Array([Vector2(-30,-26)+v*27,Vector2(-30,-26)+v*63]),6.5)
	time+=0.63

func spoken() -> String:
	return Lines.IDEA[id] if at==3 else Lines.LESSONS[id][at]

static func trace(path: Dictionary, t: float) -> PackedVector2Array:
	var p: PackedVector2Array=path.points
	if t>=path.end:return p
	var trail := PackedVector2Array()
	if t<path.start:return trail
	trail.append(p[0])
	var left: float=path.length*inverse_lerp(path.start,path.end,t)
	for j in range(1,p.size()):
		var distance := p[j-1].distance_to(p[j])
		if left<0.001:break
		if left<distance:
			trail.append(p[j-1].lerp(p[j],left/maxf(distance,0.001)))
			break
		trail.append(p[j])
		left-=distance
	return trail
