extends RefCounted
## 指尖练习册沿用游戏的起点、弧线和风门。保留每扇门的中心，弯道按固定间隔收点。
const Route := preload("res://paint/warmup/route.gd")
const Lines := preload("res://paint/warmup/lines.gd")

static func cards() -> Array:
	var rows:=[]
	for i in Route.BASIC:
		var route:=Route.new()
		route.make(i)
		var trace:=PackedVector2Array([route.path[0]])
		var previous:=0
		for end in route.marks:
			var stride:=2 if end-previous>=8 else 1
			for j in range(previous+stride,end,stride):trace.append(route.path[j])
			trace.append(route.path[end])
			previous=end
		rows.append({
			"title":Route.NAMES[i],"tracks":[trace],"voices":[Lines.COURSE[i],Lines.GUIDE.join],
			"group":Route.GROUPS[i/6],"gates":route.gates
		})
	return rows
