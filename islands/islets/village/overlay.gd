extends "res://common/surface.gd"
## 玩具上方只放选择标记。操作板靠两侧，标签始终留在底部抽屉中。
const Board := preload("res://islets/village/board.gd")
const AQUA := Color("#16A694")
const SKY := Color("#339ED1")
const CORAL := Color("#F46561")
const GOLD := Color("#FFBB34")
const VIOLET := Color("#9570DC")
const WHITE := Color("#FFFDF6")
const MUTE := Color("#AFA591")
var h

# 三层只保存各自的绘制命令，共用原画布坐标。节目离场时清空两层，避免残留在小镇。
class ProgramLayer extends "res://common/surface.gd":
	var front := false

	func _draw() -> void:
		var village = get_parent().h
		if village==null or not village._loaded or village.program==null:
			return
		if front:
			village.program.draw_front(self)
		else:
			village.program.draw_middle(self)

var middle_layer := ProgramLayer.new()
var front := ProgramLayer.new()

func _ready() -> void:
	front.front = true
	add_child(middle_layer)
	add_child(front)

func redraw_program(back:=true,middle:=true,top:=true) -> void:
	if back:queue_redraw()
	if middle:middle_layer.queue_redraw()
	if top:front.queue_redraw()

func _draw() -> void:
	if h==null or not h._loaded:
		return
	if h.program!=null:
		h.program.draw_back(self)
		return
	for key in h.BUTTONS:
		_control(key,h.BUTTONS[key])
	_tray()
	_markers()
	_visitor_badge()
	# 与货架和最后排玩具的触摸范围分开。排练从已有小镇进入。
	var q:Vector2=h.INVITE+Vector2(0,3 if h.held==h.WRITE else 0)
	plate(Rect2(q-Vector2(94,27),Vector2(188,54)),Color("#974AA4"),26,3,WHITE,3)
	draw_circle(q+Vector2(-61,0),20,Color("#FFF7D9"))
	star(q+Vector2(-61,0),16,CORAL)
	label("编节目",q+Vector2(20,0),27,WHITE,112)
	var p := Vector2(640,512)
	var patch:Color = [AQUA,SKY,VIOLET,Color("#4782AF")][h.plan.district]
	plate(Rect2(p-Vector2(100,20),Vector2(200,40)),patch,20,3,WHITE,3)
	label(h.GROUNDS[h.plan.district],p-Vector2(27,0),23,WHITE,104)
	for i in 4:
		draw_circle(p+Vector2(38+i*14,0),5.3 if i==h.plan.district else 3.9,
				Color("#FFE14D") if i==h.plan.district else Color(1,1,1,0.59),true,-1,true)

func _markers() -> void:
	for i in Board.SLOTS.size():
		var p:Vector2 = Board.SLOTS[i]-Vector2(0,6)
		var active:bool = i==h.hover and h.drag
		var focus:bool = i==h.chosen and not h.drag
		var empty:bool = not h.plan.has_toy(i)
		var kept:bool = not h.plan.reserved_id(i).is_empty()
		if kept:
			_lock(p)
		if not (active or focus):
			if empty and not kept and (not h.picked.is_empty() or h.drag or h.plan.has_toy(h.chosen)):
				var t:float = 0.5+0.5*sin(h.time*3.0+i*0.39) if h.hub.motion else 0.5
				_arc(p,Vector2(52,24),0,TAU,Color(1.0,0.89,0.32,0.57+t*0.4),4.0)
			continue
		var disabled:bool = active and (kept or (h.held>=Board.TRAY_FIRST and not empty))
		var c := CORAL if disabled else (AQUA if active else GOLD)
		var dim := Vector2(58,27) if empty else Vector2(75,33)
		_arc(p,dim,-0.29,PI+0.29,WHITE,9)
		_arc(p,dim,-0.29,PI+0.29,c,5)
		if empty:
			_arc(p,dim,PI,TAU,WHITE,9)
			_arc(p,dim,PI,TAU,c,5)
		for s in [-1.0,1.0]:
			var tip := p+Vector2(dim.x*s,-8.0)
			draw_circle(tip,10,WHITE,true,-1,true)
			draw_circle(tip,7,c,true,-1,true)
		if focus and not empty:
			star(p+Vector2(65,-50),13.7,GOLD)
	if h.drag and h.hover>=0:
		var p := Board.model_center(h.hover)+Vector2(48,-11)
		var blocked:bool = not h.plan.reserved_id(h.hover).is_empty() or (h.plan.has_toy(h.hover) and h.held>=Board.TRAY_FIRST)
		draw_circle(p,18,WHITE,true,-1,true)
		if blocked:
			_line([p-Vector2(7,0),p+Vector2(7,0)],CORAL,5)
		elif h.plan.has_toy(h.hover) and h.held!=h.hover:
			_curve_arrow(p,AQUA,9.0,1.0)
		else:
			_line([p+Vector2(-8,0),p+Vector2(-2,6),p+Vector2(8,-6)],AQUA,5.0)

func _lock(pos:Vector2) -> void:
	draw_circle(pos,24,Color("#516D8BE8"),true,-1,true)
	_arc(pos-Vector2(0,4),Vector2(8,10),PI,TAU,WHITE,4)
	plate(Rect2(pos-Vector2(12,4),Vector2(24,16)),WHITE,5,0,Color.TRANSPARENT,0)
	draw_circle(pos+Vector2(0,3),3.0,Color("#516D8B"))

func _tray() -> void:
	for i in h.plan.PAGE_SIZE:
		var card:Dictionary = h.plan.shelf(i)
		if card.is_empty():
			continue
		var p := Board.shelf_pos(i)
		var locked:bool = card.lock!=0
		if locked:
			plate(Rect2(p.x-82,558,164,99),Color("#E1EAFE9C"),23,0,Color.TRANSPARENT,0)
			_lock(p+Vector2(0,-37))
			var edge := p+Vector2(48,-67)
			plate(Rect2(edge-Vector2(26,13),Vector2(52,26)),Color("#526F89"),13,0,WHITE,2)
			label(str(card.earned)+"/"+str(card.goal),edge,17,WHITE,42)
		elif card.tier>0:
			var q := p+Vector2(65,-69)
			if card.tier==2:
				star(q-Vector2(17,0),8.5,GOLD)
			star(q,10.4,GOLD)
			if card.get("fresh",false):
				var gift := p+Vector2(-62,-65)
				draw_circle(gift,16,CORAL,true,-1,true)
				label("新",gift,20,WHITE,25)
		if h.held==i+Board.TRAY_FIRST or h.picked==card.id:
			_line([p+Vector2(-68,16),p+Vector2(-61,23),p+Vector2(-52,12)],AQUA,4.8)
		label(card.name,p+Vector2(0,28),25,Color("#4A5E72") if locked else ink,148)
	var page_text := str(h.plan.page+1)+" / "+str(h.plan.page_count())
	plate(Rect2(592,533,96,29),Color("#AA6E42"),14,0,WHITE,2)
	label(page_text,Vector2(640,547),19,WHITE,81)

func _control(key:int, p:Vector2) -> void:
	var down:bool = h.held==key
	if key==h.LEFT or key==h.RIGHT:
		var c := p+Vector2(0,4 if down else 0)
		plate(Rect2(c-Vector2(35,42),Vector2(70,84)),accent,32,2 if down else 5,WHITE,3)
		var sign_x := 1 if key==h.RIGHT else -1
		_line([c+Vector2(-7*sign_x,-13),c+Vector2(6*sign_x,0),c+Vector2(-7*sign_x,13)],WHITE,8.0)
		return
	var offset:int = key-h.AREA
	var text:String = ["换场地","撤回","重做","停一停" if h.party else "开派对","转一转","收起来"][offset]
	var base:Color = [AQUA,SKY,VIOLET,CORAL,AQUA,Color("#D67B39")][offset]
	var enabled := true
	if key==h.UNDO or key==h.REDO:
		enabled = h.plan.can_undo(key==h.REDO)
	elif key==h.TURN or key==h.PACK:
		enabled = h.plan.has_toy(h.chosen)
	if not enabled:
		base = MUTE
	var center := p+Vector2(0,4 if down else 0)
	plate(Rect2(center-Vector2(51,51),Vector2(102,102)),cream,32,3 if down else 7,WHITE,3)
	var q := center-Vector2(0,15)
	draw_circle(q+Vector2(0,2),29,base.darkened(0.17),true,-1,true)
	draw_circle(q,28,base,true,-1,true)
	label(text,center+Vector2(0,28),26,ink if enabled else MUTE,85)
	if key==h.AREA:
		draw_circle(q+Vector2(8,-8),8.4,Color("#FFE383"),true,-1,true)
		_poly([q+Vector2(-22,12),q+Vector2(-7,-11),q+Vector2(3,2),q+Vector2(11,-4),q+Vector2(21,12)],WHITE)
		_line([q+Vector2(-15,16),q+Vector2(15,16)],WHITE,3.4)
	elif key==h.TURN:
		_curve_arrow(q,WHITE,15.4,1)
		star(q,7.4,GOLD)
	elif key==h.UNDO or key==h.REDO:
		_curve_arrow(q,WHITE,13.8,1 if key==h.REDO else -1)
	elif key==h.PACK:
		plate(Rect2(q-Vector2(16,3),Vector2(32,18)),WHITE,4,0,Color.TRANSPARENT,0)
		_line([q+Vector2(-16,-13),q+Vector2(15,-8)],WHITE,6)
		star(q+Vector2(0,5),6.5,base)
	else:
		if h.party:
			for s in [-1.0,1.0]:
				_line([q+Vector2(s*6,-11),q+Vector2(s*6,11)],WHITE,6.2)
		else:
			_poly([q+Vector2(-15,18),q+Vector2(-11,-7),q+Vector2(6,8)],WHITE)
			star(q+Vector2(7,-9),9,GOLD)
			draw_circle(q+Vector2(-5,-14),3,WHITE)
			draw_circle(q+Vector2(13,4),3,WHITE)

func _curve_arrow(p:Vector2,c:Color,r:float,side:float) -> void:
	var pts := []
	for i in 22:
		var a := lerpf(0.38*PI,1.77*PI,i/21.0)
		pts.append(p+Vector2(side*cos(a),sin(a))*r)
	_line(pts,c,r*0.36)
	var tip := p+Vector2(side*1.23,0)*r
	_poly([tip,p+Vector2(side*0.31,-0.42)*r,p+Vector2(side*1.12,-1.04)*r],c)

func _poly(points:Array,c:Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),c)

func _line(points:Array,c:Color,width:float) -> void:
	draw_polyline(PackedVector2Array(points),c,width,true)
	for p in points:
		draw_circle(p,width*0.5,c,true,-1,true)

func _arc(p:Vector2,dim:Vector2,a:float,b:float,c:Color,width:float) -> void:
	var points := PackedVector2Array()
	for i in 33:
		points.append(p+Vector2.from_angle(lerpf(a,b,i/32.0))*dim)
	draw_polyline(points,c,width,true)

func _visitor_badge() -> void:
	if not h.has_visitor():
		return
	var foot:Vector2 = h.visitor_pos()
	# 脚下名牌紧贴左右安全角，不侵入 13 个摆位和侧边按钮。
	var pill_pos := foot+Vector2(0.0,12.0)
	plate(Rect2(pill_pos-Vector2(58.0,12.0),Vector2(116.0,24.0)),cream,12.0,2.0,GOLD if h.party else WHITE,2.0)
	label(h.visitor_name(),pill_pos,17,ink,104.0)
	var glint:float = h.visitor_glint()
	if glint<=0.0 and not h.party:
		return
	# 减动模式或派对期间保持静态金星光点，不额外请求三维刷新。
	var k := 1.0 if (not h.hub.motion or h.party) else (0.55+0.45*sin(PI*glint))
	star(foot+Vector2(-42.0,-76.0),9.2*k,GOLD)
	star(foot+Vector2(42.0,-64.0),7.4*k,Color("#FFF3B0"))
	star(foot+Vector2(-32.0,-32.0),5.8*k,WHITE)
