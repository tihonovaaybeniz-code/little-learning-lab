extends RefCounted
## 单指手势只在松开时提交。选另一个玩具的过程中，中断操作也不会夺走原来的画笔。
const Layout := preload("res://paint/parade/layout.gd")
const Trail := preload("res://paint/parade/trail.gd")
const DRAG := 18.0
var pressed := ""
var start := Vector2.ZERO
var mode := ""
var owner := -1
var from_blank := false
var dragged := false
var slipped := false
var wet := PackedVector2Array()
var preview

func cancel(g) -> void:
	if pressed=="ink" and dragged:
		g.host.reset_pose()
	pressed = ""
	dragged = false
	slipped = false
	wet = PackedVector2Array()
	preview = null
	owner = -1

func touch(g,kind:String,p:Vector2) -> void:
	if kind=="cancel" or not p.is_finite():
		cancel(g)
	elif kind=="down":
		if pressed!="":
			# 重复分发同一落指时沿用原手势。不同落指冲突时，两边都不能提交。
			if dragged or p.distance_to(start)>10.0:
				cancel(g)
			return
		_begin(g,p)
	elif pressed!="" and kind in ["move","up"]:
		_slide(g,p,kind=="up")
		if kind=="up":
			_release(g,p)

func _begin(g,p:Vector2) -> void:
	start = p
	mode = g.show.mode
	var editing := mode=="edit"
	pressed = Layout.button(p,editing)
	if pressed!="" or not Layout.STAGE.has_point(p):
		return
	if not editing:
		pressed = "watch"
		return
	pressed = "ink"
	# 从玩具背后经过的线头可能恰好停在身体上，优先响应孩子能摸到的玩具。
	owner = Layout.actor(g.score,p)
	if owner<0:
		owner = Layout.endpoint(g.score,p)
		# 刚选好一件玩具，可以点另一条路的终点让两位伙伴会合。
		if g.picked and owner!=g.score.focus:
			owner = -1
	from_blank = owner<0
	if from_blank:
		owner = g.score.focus
	wet.append(g.score.trails[owner].points[-1])

func _slide(g,p:Vector2,last:bool) -> void:
	var delta := p.distance_to(start)
	if pressed!="ink":
		if delta>35.0 or (pressed!="watch" and not Layout.rect(pressed).grow(10).has_point(p)):
			slipped = true
		return
	if not dragged:
		if delta<DRAG:
			return
		dragged = true
		if from_blank:
			Trail.sample(wet,start)
		g.host.hub.fx("soft")
	if g.score.full(owner):
		return
	Trail.sample(wet,p,last)
	if not last and wet.size()>1:
		preview = Trail.new()
		preview.begin(wet[0])
		preview.append_piece(wet)
		if g.host.hub.motion:
			var home:Vector2 = g.score.anchors[owner]
			var turn := clampf((wet[-1].x-home.x)/160.0,-1.0,1.0)
			g.host.pose(owner,home,1.0,turn*0.055,turn*0.24)

func _release(g,p:Vector2) -> void:
	var tag := pressed
	var toy := owner
	var tap := not dragged
	var blank := from_blank
	var stroke := wet
	var clean := not slipped
	cancel(g)
	if tag=="ink":
		# 纸外抬手不会按到托盘。短点按用落指处，抖动不会变成额外的一笔。
		if not Rect2(-20,80,1320,670).has_point(p):
			return
		if tap and not blank:
			g.select(toy)
			return
		if tap:
			Trail.sample(stroke,start,true)
		g.complete(toy,stroke,tap)
		return
	# 按住暂停时恰好谢幕，松手不能误点刚出现的“再演”。
	if not clean or (tag in ["watch","next"] and mode!=g.show.mode):
		return
	if tag=="watch":
		if Layout.STAGE.has_point(p):
			g.action("close" if g.show.mode=="end" else "next")
		return
	var released := Layout.button(p,g.show.mode=="edit")
	if tag==released or (released=="" and Layout.rect(tag).grow(10).has_point(p)):
		g.action(tag)
