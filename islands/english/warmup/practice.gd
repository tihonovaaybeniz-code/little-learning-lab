extends RefCounted
## 练习册直接取信纸上的真实笔画和四条格线，坐标向右、向下递增。独立点保留为单点笔画。
const Forms=preload("res://english/warmup/forms.gd")
const Layout=preload("res://english/warmup/layout.gd")
const Lines=preload("res://english/warmup/lines.gd")

static func cards() -> Array:
	var result:=[]
	for i in Forms.ABC.length():
		var letter:=Forms.ABC[i]
		var shape:=Forms.new(letter)
		var tracks:=[]
		for path in shape.lines:
			var points:=PackedVector2Array()
			for p in path:points.append(Layout.MID+p)
			tracks.append(points)
		var rules:=[]
		for n in range(-1,3):rules.append(Layout.MID.y+Forms.UNIT*n)
		result.append({"title":letter,"tracks":tracks,
			"voices":[Lines.name_of(i),Lines.word(i),Lines.example(i),Lines.SHAPES[i]],"rules":rules})
	return result
