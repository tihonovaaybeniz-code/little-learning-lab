extends "res://paint/coach/ink.gd"
## 淡色动作只是提议。第二笔的起点跟着第一笔走，换位后也不会把旧玩具的坐标当答案。
const START_COLORS := [
	[3,1],[3,4],[0,3],[2,4],[4,3],[0,1],[0,3],[3,0],[4,1],[0,3],
	[3,1],[4,0],[3,0],[0,3],[4,1],[4,0],[0,1],[4,1],[3,0],[3,2]
]

static func use_wide(world: int, which: int) -> bool:
	if which==0:return world in [0,3,5,8,9,11,14,16,17]
	return world in [6,9,12,14,19]

static func first(world: int) -> PackedVector2Array:
	match world:
		0:return through([-82,-24])
		1:return arc(Vector2(-146,0),Vector2(-46,-101),Vector2(120,-32))
		2:return oval(Vector2.ZERO,Vector2(117,88))
		3:return arc(Vector2(-145,-15),Vector2(0,176),Vector2(145,-15))
		4:return through([0,75,-32,38,-74,-21,-117,-70])
		5:return arc(Vector2(-65,68),Vector2(-89,-45),Vector2(-20,-73))
		6:return through([-113,36,-69,-48,-27,36,-113,36])
		7:return arc(Vector2(-82,46),Vector2(-113,-87),Vector2(27,-31))
		8:return through([-97,0,-71,-49,-36,7,-98,-23,-34,-26,-97,0])
		9:return through([-131,7,-89,-52,-98,49,-40,-13])
		10:return through([-130,-34,-75,-58,0,-23,67,-41,142,-25])
		11:return through([-66,37])
		12:return arc(Vector2(-138,-5),Vector2(0,120),Vector2(138,-5))
		13:return arc(Vector2(-150,-21),Vector2(0,-128),Vector2(150,-21))
		14:return through([-57,45,-12,-51,29,41,-57,45])
		15:return arc(Vector2(-101,-22),Vector2(-67,-80),Vector2(-34,-22))
		16:return through([-39,30,-45,-50,56,-62,6,22,-39,30])
		17:return through([-122,32,-85,-38,-52,43,0,-37,53,21,100,-25])
		18:return oval(Vector2(-21,5),Vector2(42,55))
		_:return through([-135,47,-84,47,-84,-14,12,-14])

static func second(world: int, mark: Dictionary) -> PackedVector2Array:
	var p:=middle(mark)
	var start: Vector2=mark.path[0]
	var end: Vector2=mark.path[-1]
	match world:
		0:return through([p.x+(-136 if p.x>0 else 136),p.y+(-56 if p.y>0 else 56)])
		1:return shifted(mark.path,Vector2(0,-69 if p.y>0 else 69))
		2:return through([p.x-30,p.y-23,p.x+30,p.y-23,p.x+30,p.y+23,p.x-30,p.y+23,p.x-30,p.y-23])
		3:return PackedVector2Array([p+Vector2(0,-31 if p.y>=0 else 31)])
		4:return segment(start,start+Vector2(120,-128))
		5:return arc(start+Vector2(58,0),start+Vector2(49,-57),start+Vector2(104,-76))
		6:return oval(p+Vector2(-121 if p.x>0 else 121,0),Vector2(30,35))
		7:return oval(p+Vector2(40,44),Vector2(22,31))
		8:return PackedVector2Array([p+Vector2(-157 if p.x>0 else 157,-41)])
		9:return shifted(through([-38,31,-2,-28,14,48,44,-4]),p+Vector2(-151 if p.x>0 else 151,0))
		10:return shifted(mark.path,Vector2(-10,-72 if p.y>0 else 72))
		11:return PackedVector2Array([p+Vector2(-138 if p.x>0 else 138,-86 if p.y>0 else 86)])
		12:return oval(p+Vector2(0,-53),Vector2(24,28))
		13:
			var peak:=evenly(mark.path,3)[1]
			return segment(peak,peak+Vector2(0,123))
		14:return PackedVector2Array([p+Vector2(-114 if p.x>0 else 114,-65)])
		15:
			var mouth:=Vector2(0,p.y+88)
			return arc(mouth+Vector2(-65,-13),mouth+Vector2(0,57),mouth+Vector2(65,-13))
		16:return segment(p+Vector2(-13,19),p+Vector2(19,-22))
		17:return oval(p,Vector2(28,30))
		18:return arc(p+Vector2(41,7),p+Vector2(92,-12),p+Vector2(90,-55))
		_:return oval(end+Vector2(64,-13),Vector2(26,26))

static func trail(world: int) -> PackedVector2Array:
	match world:
		0:return arc(Vector2(-153,40),Vector2(-30,-122),Vector2(145,23))
		1:return through([-143,32,-83,-22,-28,-31,52,21,90,22,146,-17])
		2:return segment(Vector2(-86,59),Vector2(89,-58))
		3:return arc(Vector2(-148,-12),Vector2(12,172),Vector2(143,-19))
		4:return segment(Vector2(0,75),Vector2(11,-70))
		5:return arc(Vector2(-148,33),Vector2(24,64),Vector2(119,-55))
		6:return segment(Vector2(-145,0),Vector2(145,0))
		7:return segment(Vector2(0,-100),Vector2(0,103))
		8:return segment(Vector2(-126,43),Vector2(143,-55))
		9:return arc(Vector2(-152,22),Vector2(0,-102),Vector2(152,26))
		10:return through([-146,25,-55,25,-26,-47,89,-45,136,0])
		11:return segment(Vector2(-153,0),Vector2(153,0))
		12:return arc(Vector2(-135,-29),Vector2(-20,124),Vector2(132,-37))
		13:return arc(Vector2(-142,-23),Vector2(-27,-130),Vector2(146,-37))
		14:return segment(Vector2(-113,-51),Vector2(123,-46))
		15:return segment(Vector2(-48,28),Vector2(14,65))
		16:return segment(Vector2.ZERO,Vector2(77,-48))
		17:return arc(Vector2(-146,5),Vector2(0,-44),Vector2(146,5))
		18:return through([-130,45,-4,-84,135,47])
		_:return through([-146,30,-42,40,-25,-18,63,-25,137,-56])

# 轻点也能指路。用落点给路线定位置，按住拖动时立即切回孩子实际画的路径。
static func route(world: int, gesture: PackedVector2Array) -> PackedVector2Array:
	if along(gesture)>=12.0:
		if world in [2,4,7,14,15,16]:return gesture.duplicate()
		# 幼儿常只肯挪一小段。保留实际轨迹的方向与拐点，把过短的路展开，
		# 给并排的小图形留出位置，避免把所有花纹挤成一个点。
		var box:=bounds(gesture)
		var extent:=maxf(box.size.x,box.size.y)
		if extent>=13.0:
			var stretch:=maxf(1.0,163.0/extent)
			var copy:=PackedVector2Array()
			for p in gesture:copy.append(box.get_center()+(p-box.get_center())*stretch)
			return copy
	var path:=trail(world)
	if world in [4,16]:return shifted(path,gesture[0]-path[0])
	if world in [14,15]:return shifted(path,gesture[0]-path[-1])
	return shifted(path,gesture[0]-bounds(path).get_center())

static func demo(world: int, marks: Array, toy: int) -> PackedVector2Array:
	var path: PackedVector2Array
	match marks.size():
		0:path=first(world)
		1:path=second(world,marks[0])
		_:path=trail(world)
	for i in path.size():path[i]/=maxf(1,Table.extent(path[i],toy,14))
	return path
