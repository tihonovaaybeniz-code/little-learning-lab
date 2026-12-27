extends RefCounted
## 空白页在灵感簿里给出一个小样。样品和指路用的线都不混入孩子的笔迹。
const Folio := preload("res://paint/invention/folio.gd")
const START := [Vector2(48,-124),Vector2(34,-127),Vector2(-15,-98),Vector2(31,-154)]
const DEW := Vector2(0,-65)
const NEXT := [Vector2(31,-28),Vector2(47,-69),Vector2(16,-147),Vector2(31,-154)]
const TOOL := [0,3,2,1]
const TINT := [4,2,3,1]

static func path(index:int,next:bool) -> PackedVector2Array:
	var path_:=PackedVector2Array()
	var here:Vector2=NEXT[index] if next else START[index]
	var arc:=index==2 and not next
	var ribbon:=index in [0,3] and next
	if not arc and not ribbon:return PackedVector2Array([here])
	for i in 31:
		var t:=i/30.0
		if arc:path_.append((here+Vector2(127*t,-29*sin(PI*t)+28*t)).round())
		elif index==3:path_.append((here+Vector2(21*sin(TAU*t)-26*t,122*t)).round())
		else:path_.append((here+Vector2(15*sin(PI*t)+11*t,-136*t)).round())
	return path_

static func sample(index:int) -> Dictionary:
	var work:=Folio.blank(index)
	var first:=path(index,false)
	var next:=path(index,true)
	work.marks.append(Folio.pack(work.tool,work.hue,first))
	work.marks.append(Folio.pack(TOOL[index],TINT[index],next))
	match index:
		0:
			work.marks.append(Folio.pack(2,1,PackedVector2Array([Vector2(27,-72)])))
			work.marks.append(Folio.pack(4,0,PackedVector2Array([Vector2(0,-182)])))
		1:
			work.marks.append(Folio.pack(2,3,PackedVector2Array([DEW])))
			work.marks.append(Folio.pack(2,1,PackedVector2Array([Vector2(43,-170)])))
		2:
			work.marks.append(Folio.pack(2,3,PackedVector2Array([Vector2(54,-45)])))
			work.marks.append(Folio.pack(3,0,PackedVector2Array([Vector2(88,-142)])))
		3:
			work.marks.append(Folio.pack(5,1,first))
			work.marks.append(Folio.pack(2,5,PackedVector2Array([Vector2(38,-106)])))
	return work
