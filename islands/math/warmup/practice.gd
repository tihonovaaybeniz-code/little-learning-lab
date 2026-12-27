extends RefCounted
## 练习册与游戏共用真实笔画、顺序和读音。所有坐标都是 1280×720 画布中的屏幕坐标。
const Rails=preload("res://math/warmup/rails.gd")
const Lines=preload("res://math/warmup/lines.gd")

static func cards() -> Array:
	var entries:=[]
	for n in 11:
		var model:=Rails.new(n)
		var paths:=[]
		for stroke in model.strokes:paths.append(stroke.path.duplicate())
		entries.append({"title":str(n),"tracks":paths,
			"voices":[Lines.NUMBERS[n],Lines.TRACE[n],Lines.PONDS[n]]})
	return entries
