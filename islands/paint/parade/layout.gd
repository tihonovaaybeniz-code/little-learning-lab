extends RefCounted
## 托盘统一按按钮原位命中，按下的下沉效果不挪动热区。
const Trail := preload("res://paint/parade/trail.gd")
const TRAY := Rect2(20,540,1240,157)
const STAGE := Rect2(145,155,1090,375)
const ACTIONS := {
	"undo":Rect2(645,559,102,116),
	"redo":Rect2(757,559,102,116),
	"solo":Rect2(881,556,174,122),
	"all":Rect2(1068,556,172,122)
}

static func card(i:int) -> Rect2:
	return Rect2(39+148*i,556,138,122)

static func button(p:Vector2,edit:bool) -> String:
	for i in 4:
		if card(i).has_point(p):
			return "card"+str(i)
	for tag in ACTIONS:
		if ACTIONS[tag].has_point(p):
			if edit:
				return tag
			if tag=="solo":
				return "next"
			if tag=="all":
				return "close"
	return ""

static func rect(tag:String) -> Rect2:
	if tag.begins_with("card"):
		return card(int(tag.right(1)))
	if tag=="next":
		return ACTIONS.solo
	if tag=="close":
		return ACTIONS.all
	return ACTIONS.get(tag,Rect2())

static func actor(score,p:Vector2) -> int:
	for i in 4:
		var center:Vector2 = score.anchors[i]-Vector2(0,58)
		if ((p-center)/Vector2(96,86)).length_squared()<=1.0:
			return i
	return -1

static func body(foot:Vector2,k:float=1.0) -> Rect2:
	return Rect2(foot-Vector2(81,142)*k,Vector2(162,139)*k)

static func flag(score,p:Vector2) -> Vector2:
	# 线头进到玩具背后时，徽章挪到最近的空隙。可摸的位置和绘制位置共用此函数。
	for foot in score.anchors:
		if not body(foot).grow(32.0).has_point(p):
			continue
		var best := INF
		var result := p
		for q in [Vector2(p.x,foot.y-171),Vector2(p.x,foot.y+50),Vector2(foot.x-112,p.y),Vector2(foot.x+112,p.y)]:
			if q!=q.clamp(Trail.LO,Trail.HI):
				continue
			var cost := p.distance_squared_to(q)
			if cost<best:
				best = cost
				result = q
		return result
	return p

static func endpoint(score,p:Vector2) -> int:
	var nearest := -1
	var best := 43.0
	# 多条线头重合时，优先延续正在画的那件。也能点下面的色卡换一件。
	for j in 4:
		var i:int = (score.focus+j)%4
		if score.heads[i]==0:
			continue
		var distance := p.distance_to(flag(score,score.trails[i].points[-1]))
		if distance<best:
			nearest = i
			best = distance
	return nearest
