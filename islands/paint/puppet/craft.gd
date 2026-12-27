extends "res://paint/sheet.gd"
## 纸偶都由独立硬纸片、描边和铆钉组合。孩子的笔迹按原比例安装在剪影上。
const Session = preload("res://paint/session.gd")
const SALMON := Color("#ee6b67")
const AQUA := Color("#22a5a7")
const BRASS := Color("#d28a41")
const DEEP := Color("#634258")
var marks := []
var offset := Vector2.ZERO
var zoom := 1.0

func prepare_actor(person: Dictionary) -> void:
	art.clear()
	marks = []
	if person.has("ink"):
		_cut(person)
		return
	match person.get("id",-1):
		0:_rabbit()
		1:_lion()
		2:_whale()
		3:_starry()

func _cut(photo: Dictionary) -> void:
	marks = photo.ink
	var regions := []
	var brightness := 0.0
	for m in marks:
		var pad: float = m.get("radius",35.0)*1.09 if m.tool=="stamp" else m.width*0.73
		var r := Session._bounds(m.points).grow(pad)
		regions.append(r)
		if m.mirror:regions.append(Rect2(Vector2(SIZE.x-r.end.x,r.position.y),r.size))
		brightness += m.color.get_luminance()
	var area: Rect2 = regions[0]
	for r in regions:area = area.expand(r.position).expand(r.end)
	zoom = minf(109.0/maxf(0.01,area.size.x),101.0/maxf(0.01,area.size.y))
	offset = Vector2(0,-4)-area.get_center()*zoom
	# 用各方向的外切线剪白边。短线和单个小点也有能固定手脚的圆纸芯。
	var rim := pts([-86,-86,86,-86,86,86,-86,86])
	for j in 32:
		var axis := Vector2.from_angle(TAU*j/32.0)
		var distance := 41.0
		for r in regions:
			var outer := Vector2(r.end.x if axis.x>0 else r.position.x,r.end.y if axis.y>0 else r.position.y)
			distance = maxf(distance,(outer*zoom+offset).dot(axis)+6.5)
		rim = _cut_edge(rim,axis,distance)
	if rim.size()<3 or Geometry2D.triangulate_polygon(rim).is_empty():rim = oval(0,-4,78,75)
	var night: bool = (photo.night and brightness/marks.size()>0.20) or brightness/marks.size()>0.80
	shape(rim,Color("#384269") if night else PEARL,6,WHITE,4)
	thread(close(rim),Color("#d7995b"),1.6)

static func _cut_edge(points: PackedVector2Array, axis: Vector2, distance: float) -> PackedVector2Array:
	var clipped := PackedVector2Array()
	if points.is_empty():return clipped
	var prev := points[-1]
	var before := prev.dot(axis)-distance
	for now in points:
		var after := now.dot(axis)-distance
		if (before>0.0)!=(after>0.0):
			var cross := prev.lerp(now,before/(before-after))
			if clipped.is_empty() or clipped[-1].distance_squared_to(cross)>0.03:clipped.append(cross)
		if after<=0.0 and (clipped.is_empty() or clipped[-1].distance_squared_to(now)>0.03):clipped.append(now)
		prev = now
		before = after
	if clipped.size()>2 and clipped[0].distance_squared_to(clipped[-1])<=0.03:clipped.remove_at(clipped.size()-1)
	return clipped

func _rabbit() -> void:
	for side in [-1,1]:
		shape(oval(side*23,-33,16,34,side*13),PEARL,4,SALMON,3)
		shape(oval(side*24,-36,7,23,side*13),PETAL,0)
	shape(oval(0,6,51,44),PEARL,4,SALMON,5)
	eyes(0,2,20,0.82)
	shape(heart(0,9,6),ROSE,1.6,SALMON)
	thread(curve([-11,15,-7,19,0,15,7,19,11,15]),INK,3.4)
	for side in [-1,1]:
		shape(oval(side*12,42,14,9,side*20),ROSE,2,SALMON,2)
	bead(0,42,7,GOLD)
	flower(32,-28,13,ORANGE,LEMON)

func _lion() -> void:
	for j in 12:
		var p := Vector2.from_angle(j*TAU/12.0)*42.0
		shape(disc(p.x,p.y,20),ORANGE if j%2 else GOLD,2.5,HONEY,3)
	for side in [-1,1]:
		shape(disc(side*32,-25,15),LEMON,3,HONEY)
		bead(side*32,-25,8,PEACH,false)
	shape(oval(0,1,41,39),LEMON,3,BRASS,3)
	for side in [-1,1]:
		shape(oval(side*9,11,14,11),PEARL,0)
		for i in 2:thread(pts([side*20,13+i*4,side*33,11+i*8]),EARTH,1.8)
	eyes(0,-5,16,0.72,false)
	shape(pts([-7,7,7,7,0,14]),BRASS,2,INK)
	smile(0,16,0.55)
	thread(curve([-9,-34,-13,-26,-3,-22,7,-28,2,-31,-3,-28]),HONEY,3)

func _whale() -> void:
	shape(curve([31,13,46,-2,58,-31,43,-27,34,-19,27,-37,22,-22,23,-7],true),TEAL,3,NAVY,3)
	shape(oval(-6,7,51,40),SKY,4,NAVY,5)
	shape(curve([-50,20,-32,23,-12,23,2,18,33,19,18,36,-14,44,-38,36],true),PEARL,1.7,BLUE)
	face(-12,0,18,0.77)
	shape(oval(24,25,9,17,-47),BLUE,2,NAVY)
	thread(curve([-12,-30,-23,-48,-34,-45]),TEAL,5)
	thread(curve([-12,-30,0,-48,7,-41]),TEAL,5)
	bead(-9,-54,6,SKY)
	bead(-32,-40,3,WHITE)

func _starry() -> void:
	shape(burst(0,-1,63,39,5),GOLD,4,BRASS,5)
	shape(burst(0,-1,53,33,5),LEMON,2,PEARL)
	face(0,-4,15,0.75)
	shape(heart(0,27,8),ROSE,1.5,SALMON)
	gleam(-24,-21,8)

func rivet(p: Vector2) -> void:
	bead(p.x,p.y,5.8,BRASS,false)
	bead(p.x,p.y,4.3,GOLD)
	thread(pts([p.x-1.5,p.y+1.3,p.x+1.5,p.y-1.3]),HONEY,1.2)
