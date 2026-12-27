extends RefCounted
## 画纸两边的工具。按钮几何和命中共用，拖笔扫过时不会误触。
const Sheet = preload("res://paint/sheet.gd")
const Pigment = preload("res://paint/pigment.gd")
const PuppetIcons = preload("res://paint/puppet/icons.gd")
const ORIGIN := Vector2(208,128)
const CANVAS := Rect2(ORIGIN,Sheet.SIZE)
const VIEW := Rect2(0.0,0.0,1280.0,720.0)
# 仅对紧贴屏幕外沿的工具提供外侧点按容差，且严格限制在实际可见屏幕 bounds 内。
const EDGE_PAD := 20.0
const THEATRE := Rect2(1178,390,76,76)
const FREE_STAMP := Rect2(1094,390,76,76)
const FREE_MIX := Rect2(28,597,75,78)
const FREE_IDEAS := Rect2(107,597,75,78)
const AREAS := {
	"undo":Rect2(1094,116,76,74),
	"redo":Rect2(1178,116,76,74),
	"brush":Rect2(1094,208,160,76),
	"erase":Rect2(1094,299,160,76),
	"stamp":Rect2(1094,390,160,76),
	"album":Rect2(1094,481,160,76),
	"action":Rect2(1094,578,160,97),
	"mix":Rect2(28,597,154,78)
}
const MILK := Color("#fff9df")
const WOOD := Color("#dc9059")
const ROSE := Color("#ef5c69")
const TEAL := Color("#169e9b")
const VIOLET := Color("#9061c2")

static func swatch(i: int) -> Vector2:
	return Vector2(66+78*(i%2),157+78*(i>>1))

static func _visible_bounds(bounds: Rect2) -> Rect2:
	if not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.x<=0.0 or bounds.size.y<=0.0:
		return VIEW
	return bounds

static func _in_closed(area: Rect2, p: Vector2) -> bool:
	return p.x>=area.position.x and p.x<=area.end.x and p.y>=area.position.y and p.y<=area.end.y

static func hit(p: Vector2, free: bool = false, bounds: Rect2 = VIEW, protect_action: bool = false) -> String:
	if not p.is_finite():return ""
	# 第一段：原有直接命中始终优先，不改变 1280×720 内的既有点按边界与热区优先级。
	if CANVAS.has_point(p):return "canvas"
	if free and Rect2(FREE_IDEAS.position.x,FREE_IDEAS.position.y-2.0,FREE_IDEAS.size.x+2.0,FREE_IDEAS.size.y+4.0).has_point(p):
		return "ideas"
	if free and THEATRE.grow(2.0).has_point(p):return "theatre"
	for i in Pigment.PALETTE.size():
		if Rect2(swatch(i)-Vector2(39,39),Vector2(78,78)).has_point(p):return "tone/"+str(i)
	for key in AREAS:
		if AREAS[key].grow(2.0).has_point(p):return key
	# 第二段：仅向外侧扩展且裁剪到实际可见屏幕内，避免串触相邻按钮或侵占画纸/顶栏。
	var visible := _visible_bounds(bounds)
	if not _in_closed(visible,p):return ""
	var left_limit := maxf(visible.position.x,VIEW.position.x-EDGE_PAD)
	var right_limit := minf(visible.end.x,VIEW.end.x+EDGE_PAD)
	var bottom_limit := minf(visible.end.y,VIEW.end.y+EDGE_PAD)
	# 左色盘仅左列（偶索引）靠屏幕左沿，仅向左扩，纵向严格对齐原行边界防串色。
	if p.x>=left_limit and p.x<27.0:
		for i in range(0,Pigment.PALETTE.size(),2):
			var top := swatch(i).y-39.0
			if p.y>=top and p.y<top+78.0:return "tone/"+str(i)
	# 左下调色（及自由画室灵感键）向外侧扩到底/左安全上限，严守与色盘、画纸及相邻键的净空。
	if p.y>=597.0 and p.y<=bottom_limit:
		if free:
			if p.x>=left_limit and p.x<=FREE_MIX.end.x:return "mix"
			if p.x>=FREE_IDEAS.position.x and p.x<=FREE_IDEAS.end.x and p.y>677.0:return "ideas"
		elif p.x>=left_limit and p.x<=AREAS.mix.end.x:
			return "mix"
	# 右侧贴边工具仅向右外侧扩，纵向严守各自视觉高度；内侧 undo 与自由印章不扩。
	if p.x>1256.0 and p.x<=right_limit:
		for key in ["redo","brush","erase","stamp","album"]:
			var r: Rect2 = THEATRE if (free and key=="stamp") else AREAS[key]
			if p.y>=r.position.y and p.y<=r.end.y:
				return "theatre" if (free and key=="stamp") else key
	# 完成/收好/领星星态（protect_action=true）严禁向屏外扩展，仅示范/下一步允许外侧容差。
	if not protect_action and p.x>=AREAS.action.position.x and p.x<=right_limit and p.y>=AREAS.action.position.y and p.y<=bottom_limit:
		return "action"
	return ""

static func draw_all(node, s, pointer: String, reveal: bool = false) -> void:
	# 木质框的内槽与纸下阴影分开，亮边不覆盖画纸本身。
	node.plate(CANVAS.grow(14),WOOD,19,8,Color("#ffe09d"),4)
	node.plate(CANVAS.grow(5),Color("#945137"),6,0,Color("#c97740"),2)
	for p in [Vector2(246,119),Vector2(1034,119),Vector2(246,681),Vector2(1034,681)]:
		Pigment.dot(node,p,5.0,Sheet.GOLD)
	node.plate(Rect2(21,110,168,576),MILK,38,7,Color.WHITE,4)
	for i in Pigment.PALETTE.size():
		var center := swatch(i)
		var color: Color = Pigment.PALETTE[i]
		var picked: bool = color.is_equal_approx(s.selected) and not s.erasing
		var radius := 32.0 if picked else 27.0
		if pointer=="tone/"+str(i):radius -= 2
		node.draw_circle(center,36.0 if picked else 32.0,TEAL if picked else Color("#e6c998"),true,-1,true)
		node.draw_circle(center,33.0 if picked else 30.0,Color.WHITE if picked else Color("#fff4cc"),true,-1,true)
		Pigment.dot(node,center,radius-2,color)
		if picked:check(node,center,Sheet.INK if color.get_luminance()>.6 else Color.WHITE)
	for key in AREAS:
		if key=="stamp" and s.free:
			# 画纸尺寸、课程印章按钮和其他工具位置均保持原样。
			for id in ["stamp","theatre"]:
				var split: Rect2 = FREE_STAMP if id=="stamp" else THEATRE
				var active: bool = pointer==id
				if active:split.position.y += 3.0
				var tint: Color = Color("#ffe29a") if id=="theatre" else (Sheet.MINT if s.tool=="stamp" else MILK)
				node.plate(split,tint,23,3 if active else 6,Color.WHITE,3)
				var pos := split.get_center()-Vector2(0,11)
				if id=="stamp":Pigment.sticker(node,pos,s.stamp,18.5,s.selected if s.tool=="stamp" else Sheet.ROSE)
				else:PuppetIcons.new().glyph(node,"curtain",pos,25.0)
				node.label("印章" if id=="stamp" else "剧场",split.get_center()+Vector2(0,22),22,Sheet.INK,66)
			continue
		if key=="mix" and s.free:
			# 自由画室多一个轻提示入口，不挤占绘画区域。
			for i in 2:
				var r2 := FREE_MIX if i==0 else FREE_IDEAS
				var chosen := ("mix" if i==0 else "ideas") == pointer
				if chosen:r2.position.y += 4
				node.plate(r2,Color("#ffdf87") if i==0 else Color("#cdf5e3"),23,3 if chosen else 6,Color.WHITE,3)
				var loc := r2.get_center()-Vector2(0,13)
				if i==0:
					for j in 3:Pigment.dot(node,loc+Vector2.from_angle(j*TAU/3.0-PI*0.5)*10.0,10,[Sheet.RED,Sheet.BLUE,Sheet.GOLD][j])
				else:
					Pigment.dot(node,loc-Vector2(0,3),14,Sheet.GOLD)
					Pigment.stroke(node,PackedVector2Array([loc+Vector2(-6,12),loc+Vector2(6,12)]),Sheet.HONEY,5)
					Pigment._shine(node,loc-Vector2(0,3),8,Color.WHITE)
				node.label("调色" if i==0 else "灵感",r2.get_center()+Vector2(0,20),23,Sheet.INK,65)
			continue
		var r: Rect2 = AREAS[key]
		var pushed: bool = pointer==key
		if pushed:r.position.y += 4
		var center := r.get_center()
		var enabled: bool = not (key=="undo" and s.past.is_empty() or key=="redo" and s.future.is_empty())
		var choose: bool = key=="erase" and s.erasing or key=="stamp" and s.tool=="stamp" and not s.erasing or key=="brush" and s.tool!="stamp" and not s.erasing
		var finish: bool = key=="action" and s.is_open()
		var turn: bool = key=="action" and s.can_turn()
		var fill := MILK if enabled else Color("#eee2d1")
		if choose:fill = Color("#b7f1de")
		if key=="action":fill = ROSE if finish else VIOLET if turn else TEAL
		if key=="mix":fill = Color("#ffdf87")
		node.plate(r,fill,31.0 if key!="action" else 40.0,3.0 if pushed else 7.0,TEAL if choose else Color.WHITE,4.0)
		var icon := center-Vector2(40,0)
		var name := ""
		match key:
			"undo","redo":
				arrow(node,center,key=="redo",TEAL if enabled else Color("#baa897"))
			"mix":
				for i in 3:
					Pigment.dot(node,icon+Vector2.from_angle(i*TAU/3.0-PI*0.5)*12.0,13,[Sheet.RED,Sheet.BLUE,Sheet.GOLD][i])
				Pigment._shine(node,icon,7,Color.WHITE)
				name = "调色"
			"brush":
				pen(node,icon,s.selected)
				name = "画笔"
			"erase":
				rubber(node,icon)
				name = "橡皮"
			"stamp":
				Pigment.sticker(node,icon,s.stamp,24.0,s.selected if s.tool=="stamp" else Sheet.ROSE)
				name = "印章"
			"album":
				album(node,icon)
				name = "画册"
			"action":
				if finish:
					node.star(icon,25,Sheet.GOLD)
					Pigment._shine(node,icon+Vector2(-6,-5),7.0,Color.WHITE)
					name = "收好" if s.free else "完成"
				elif turn:
					Pigment.stroke(node,PackedVector2Array([icon+Vector2(-20,0),icon+Vector2(12,0)]),Color.WHITE,8)
					Pigment.stroke(node,PackedVector2Array([icon+Vector2(0,-14),icon+Vector2(15,0),icon+Vector2(0,14)]),Color.WHITE,8)
					name = "下一步"
				elif reveal:
					node.draw_circle(icon,22,Color.WHITE)
					node.draw_rect(Rect2(icon-Vector2(9,9),Vector2(18,18)),TEAL)
					name = "停下"
				else:
					node.draw_circle(icon,22,Color.WHITE,true,-1,true)
					node.draw_colored_polygon(PackedVector2Array([icon+Vector2(-7,-12),icon+Vector2(13,0),icon+Vector2(-7,12)]),TEAL)
					name = "示范"
		if not name.is_empty():
			node.label(name,center+Vector2(26,0),32,Color.WHITE if key=="action" else Sheet.INK,80)

static func check(node: CanvasItem, p: Vector2, color: Color) -> void:
	Pigment.stroke(node,PackedVector2Array([p+Vector2(-11,-1),p+Vector2(-3,8),p+Vector2(13,-9)]),color,5.5)

static func arrow(node: CanvasItem, p: Vector2, right: bool, color: Color) -> void:
	var dir := -1 if right else 1
	var pen_ := Sheet.new()
	var line := pen_.curve([-14,-10,1,-10,14,-5,19,9,11,18,2,17])
	for i in line.size():line[i] = p+Vector2(line[i].x*dir,line[i].y)
	Pigment.stroke(node,line,color,7)
	Pigment.stroke(node,PackedVector2Array([p+Vector2(-7*dir,-21),p+Vector2(-20*dir,-10),p+Vector2(-7*dir,1)]),color,7)

static func pen(node: CanvasItem, p: Vector2, color: Color) -> void:
	var a := p+Vector2(-13,14)
	var b := p+Vector2(13,-15)
	Pigment.stroke(node,PackedVector2Array([a,b]),Sheet.INK,20)
	Pigment.stroke(node,PackedVector2Array([a,b]),color,15)
	Pigment.stroke(node,PackedVector2Array([a+Vector2(-1,-4),b+Vector2(-1,-4)]),Color("#ffffff85"),4)
	node.draw_colored_polygon(PackedVector2Array([a+Vector2(-5,-6),a+Vector2(6,4),a+Vector2(-11,11)]),Sheet.PEACH)
	Pigment.dot(node,a+Vector2(-9,9),4,Sheet.INK,false)

static func rubber(node: CanvasItem, p: Vector2) -> void:
	var a := p+Vector2(-10,9)
	var b := p+Vector2(10,-11)
	Pigment.stroke(node,PackedVector2Array([a,b]),Sheet.INK,31)
	Pigment.stroke(node,PackedVector2Array([a,b]),Sheet.PETAL,26)
	Pigment.stroke(node,PackedVector2Array([p+Vector2(-6,-8),p+Vector2(8,6)]),TEAL,12)
	node.draw_line(p+Vector2(-18,24),p+Vector2(21,24),Sheet.HONEY,4,true)

static func album(node, p: Vector2) -> void:
	var r := Rect2(p-Vector2(22,22),Vector2(44,44))
	node.plate(r,Sheet.LILAC,9,3,VIOLET,3)
	node.star(p+Vector2(4,0),12,Color.WHITE)
	for y in [-9,9]:
		Pigment.stroke(node,PackedVector2Array([p+Vector2(-25,y),p+Vector2(-14,y)]),VIOLET,5)
