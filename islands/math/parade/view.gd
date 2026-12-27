extends RefCounted
## 场景和脚灯由主控绘制。牌留在演员上方，彩带和号码贴着前沿，给玩具动作让出舞台。
const Score = preload("res://math/parade/score.gd")
const C = preload("res://math/parade/controls.gd")
const Art = preload("res://math/parade/badges.gd")
const INK := Art.INK
const PAPER := Art.PAPER
const GOLD := Art.SUN
const JAM := Color("#D45863")
const JADE := Color("#168E7C")
const SKY := Color("#398CC4")
const GRAY := Color("#B2A594")
const TAGS := ["跳一跳","摇一摇","转一圈"]
const LINKS := [Color("#906CC4"),Color("#2993B7")]
var art := Art.new()

func layer_state(g) -> Array:
	var finger:Vector2 = g.hand.finger if g.hand.dragging else Vector2.ZERO
	# 无效移动也会取消按压，不依赖后续的松手事件恢复按钮。
	var controls := [g.assist,g.dance.kind,g.dance.playing,g.dance.step,g.dance.active.duplicate(),
			g.hand.held,g.hand.dragging,g.hand.hover,finger]
	return [controls,[controls,g.clock if g.assist and not g.dance.playing else 0.0],controls]

func draw(s,g) -> void:
	draw_back(s,g)
	draw_middle(s,g)
	draw_front(s,g)

func draw_back(s,g) -> void:
	var row:Array = g.score.row()
	var rule:int = Score.pattern_of(row) if g.score.free else g.score.rule()
	var focus:int = g.chosen
	if g.swapping:
		focus = g.first
	if g.hand.dragging:
		focus = g.hand.hover
	elif g.dance.playing or g.dance.kind == "swap":
		focus = -1
	var partner := -1
	if not g.score.free and g.assist and focus >= 0:
		partner = Score.partner(rule,focus)
	_links(s,g,rule,focus)
	for i in 4:
		var x:float = g.host.origin(i).x
		var active:bool = i in g.dance.active
		_card(s,g,Vector2(x,169),i,row[i],i == focus,i == partner,active)
		if active or i == focus or i == partner:
			_feet(s,g,Vector2(x,422),active,i == focus)
		if i < 3 and (not row.has(-1) or g.dance.playing):
			var arrow := Vector2(x+120,170)
			art.dot(s,arrow,15.5,Color("#FFF9EAD9"))
			art.line(s,[arrow+Vector2(-3,-7),arrow+Vector2(4,0),arrow+Vector2(-3,7)],JAM if active else INK,4.0)
	_tray(s,g,row,0)

func draw_middle(s,g) -> void:
	_tray(s,g,g.score.row(),1)

func draw_front(s,g) -> void:
	_tray(s,g,g.score.row(),2)
	_side(s,g,C.UNDO)
	_side(s,g,C.EXTRA)
	if g.hand.dragging:
		_floating(s,g)

func _card(s,g,p:Vector2,i:int,step:int,focus:bool,mate:bool,active:bool) -> void:
	var selected:bool = focus or active or mate or g.hand.held == i
	var color:Color = Art.PASTELS[step] if step >= 0 else PAPER
	var border := GOLD if selected else PAPER
	var rect := Rect2(p-Vector2(72,45),Vector2(144,90))
	if selected:
		s.plate(rect.grow(5),PAPER,31,0,PAPER,0)
	if focus or active:
		var tip := p+Vector2(0,43)
		s.draw_colored_polygon(PackedVector2Array([tip+Vector2(-19,0),tip+Vector2(0,18),tip+Vector2(19,0)]),GOLD)
	s.plate(rect,color,28,5,border,5 if selected else 3)
	if step >= 0:
		art.symbol(s,step,p,1.07)
		if mate:
			s.star(p+Vector2(-49,-22),11,GOLD)
	else:
		for n in 10:
			var angle := n*TAU/10.0
			s.draw_arc(p,31,angle,angle+0.37,6,Color("#D59045"),3.2,true)
		s.label("？",p+Vector2(3,-1),44,INK,56)
	if focus:
		art.crown(s,p+Vector2(44,-40))
	elif active:
		s.star(p+Vector2(52,-33),14,GOLD)

func _feet(s,g,p:Vector2,active:bool,selected:bool) -> void:
	if g.dance.kind == "swap":
		return
	var arc := PackedVector2Array()
	for i in 31:
		var angle := 0.14+i*(PI-0.28)/30.0
		arc.append(p+Vector2(83*cos(angle),19*sin(angle)))
	s.draw_polyline(arc,PAPER,8,true)
	s.draw_polyline(arc,GOLD if selected or active else SKY,4.5,true)
	if not active or g.dance.step < 0:
		return
	var step:int = g.dance.step
	for sign_x in [-1,1]:
		var q := p+Vector2(91*sign_x,-37)
		var color:Color = Art.COLORS[step]
		if step == 0:
			art.line(s,[q+Vector2(7*sign_x,2),q+Vector2(7*sign_x,-13)],PAPER,7.5)
			art.line(s,[q+Vector2(7*sign_x,2),q+Vector2(7*sign_x,-13)],color,4)
			art.line(s,[q,q+Vector2(0,11)],PAPER,6)
		elif step == 1:
			var points := [q+Vector2(0,-8),q+Vector2(10*sign_x,0),q+Vector2(0,8)]
			art.line(s,points,PAPER,9.0)
			art.line(s,points,color,4.5)
		else:
			s.star(q+Vector2(0,24),10,GOLD)
			s.star(q+Vector2(10,5),6,PAPER)

func _links(s,g,rule:int,focus:int) -> void:
	var partners := rule in [0,1,2]
	var row := []
	# 交替用两条平行带，镜像用一长一短两条带，不交叉。每个号码都可直接点。
	for i in 4:
		var lane := 486
		if rule == 0:
			lane = 469 if i%2 == 0 else 507
		elif rule == 2:
			lane = 507 if i in [0,3] else 469
		row.append(Vector2(g.host.origin(i).x,lane))
	if partners:
		for i in 4:
			var j := Score.partner(rule,i)
			if j <= i:
				continue
			var hue:Color = LINKS[0 if i == 0 else 1]
			var lit:bool = focus in [i,j] or (g.dance.kind == "pair" and i in g.dance.active)
			_ribbon(s,row[i],row[j],hue,lit)
	else:
		_ribbon(s,row[0],row[3],JADE,rule == 3)
	for i in 4:
		var p:Vector2 = row[i]
		var active:bool = i in g.dance.active or i == focus
		var border := JADE
		if partners:
			border = LINKS[0 if i == 0 or Score.partner(rule,i) == 0 else 1]
		art.dot(s,p+Vector2(0,2),22.8,border.darkened(0.26))
		art.dot(s,p,22.5,PAPER)
		art.dot(s,p,19.2,GOLD if active else border)
		s.label(str(i+1),p,27,INK if active else PAPER,30)

func _ribbon(s,a:Vector2,b:Vector2,hue:Color,lit:bool) -> void:
	var span := [a,b]
	art.line(s,span,PAPER,17 if lit else 14)
	art.line(s,span,hue,12 if lit else 9)
	for i in range(34,int(b.x-a.x)-28,22):
		var p := a+Vector2(i,0)
		s.draw_line(p,p+Vector2(8,0),Color("#FFF6DFCC"),2.7,true)

func _side(s,g,key:int) -> void:
	var rect:Rect2 = C.BUTTONS[key]
	var down:bool = g.hand.held == key
	if down:
		rect.position.y += 3
	var center := rect.get_center()
	var p := center-Vector2(0,14)
	var active:bool = key != C.UNDO or g.score.can_undo()
	var hue:Color = SKY if key == C.UNDO else Art.GRAPE
	var title := "撤一步"
	var lit:bool = key == C.EXTRA and (g.swapping or (not g.score.free and g.chosen < 0))
	s.plate(rect,PAPER,30,3 if down else 6,GOLD if lit else PAPER,4)
	art.dot(s,p,29,hue if active else GRAY)
	if key == C.UNDO:
		art.undo(s,p)
	elif g.score.free:
		title = "取消" if g.swapping else "换位置"
		art.arrows(s,p)
	else:
		title = "换支舞"
		for i in 3:
			art.dot(s,p+Vector2(13*(i-1),13),4.4 if i == g.score.page else 3.1,GOLD if i == g.score.page else PAPER)
		art.line(s,[p+Vector2(-16,-6),p+Vector2(14,-6),p+Vector2(5,-15)],PAPER,5.2)
		art.line(s,[p+Vector2(14,-6),p+Vector2(5,3)],PAPER,5.2)
	s.label(title,center+Vector2(0,29),25,INK if active else GRAY,92)

func _tray(s,g,row:Array,layer:int) -> void:
	if layer==0:
		s.plate(Rect2(18,541,1244,156),Color("#FFF1CD"),40,6,PAPER,4)
	var candidates := []
	if g.assist and not g.hand.dragging and g.chosen >= 0 and not g.dance.playing:
		for step in 3:
			if g.score.free or Score.fits(row,g.score.rule(),g.chosen,step):
				candidates.append(step)
	# 按原来从左到右的次序分层，指引手势前后的按钮留在各自的静止层。
	var pointer:int = C.PLAY if g.assist and g.chosen<0 and not g.dance.playing else -1
	if candidates.size()==1:
		pointer = C.ACTION+candidates[0]
	var group := 0
	for key in [C.MODE,C.ACTION,C.ACTION+1,C.ACTION+2,C.PLAY]:
		var current := group
		if key==pointer:
			group = 2
		if current!=layer and not (layer==1 and key==pointer):
			continue
		var rect:Rect2 = C.BUTTONS[key]
		var down:bool = g.hand.held == key
		if down:
			rect.position.y += 4
		var center := rect.get_center()
		var p := center+Vector2(0,-18)
		var depth := 2 if down else 6
		if layer==1:
			if key==C.PLAY:
				var mark := center-Vector2(77,0)
				art.point(s,mark+Vector2(20,12+sin(g.clock*3.0)*4))
			else:
				art.point(s,p+Vector2(41,3+sin(g.clock*3.0)*4))
			continue
		if key == C.PLAY:
			var hue := JAM if g.dance.playing else JADE
			var text := "停一下" if g.dance.playing else ("看一看" if row.has(-1) else "开演")
			s.plate(rect,hue,43,depth,PAPER,4)
			s.plate(Rect2(rect.position+Vector2(12,8),Vector2(272,38)),Color(1,1,1,0.12),22,0,Color.TRANSPARENT,0)
			var mark := center-Vector2(77,0)
			art.dot(s,mark,39,PAPER)
			if g.dance.playing:
				s.plate(Rect2(mark-Vector2(14,14),Vector2(28,28)),hue,6,0,Color.TRANSPARENT,0)
			else:
				s.draw_colored_polygon(PackedVector2Array([mark+Vector2(-10,-19),mark+Vector2(21,0),mark+Vector2(-10,19)]),hue)
			if pointer!=C.PLAY:
				s.label(text,center+Vector2(38,0),42,PAPER,145)
		elif key == C.MODE:
			s.plate(rect,Color("#FFDF90"),35,depth,PAPER,4)
			if not g.score.free:
				art.pencil(s,p)
			else:
				for i in 3:
					art.dot(s,p+Vector2(36*(i-1),0),14,Art.COLORS[i%2])
				art.line(s,[p+Vector2(-36,23),p+Vector2(36,23)],INK,3.5)
			s.label("找规律" if g.score.free else "自己编",center+Vector2(0,39),28,INK,142)
		else:
			var step:int = key-C.ACTION
			var highlight:bool = step in candidates or down or (g.dance.step == step and not g.dance.active.is_empty())
			s.plate(rect,Art.PASTELS[step],34,depth,GOLD if highlight else PAPER,6 if highlight else 3)
			art.dot(s,p+Vector2(-70,-21),5,PAPER)
			art.dot(s,p+Vector2(-59,-27),3,PAPER)
			art.symbol(s,step,p,1.13)
			s.label(TAGS[step],center+Vector2(0,39),29,INK,166)
			if step in candidates and candidates.size()!=1:
				s.star(p+Vector2(61,-13),11,GOLD)
	if layer==2 and pointer==C.PLAY:
		var center:Vector2 = C.BUTTONS[C.PLAY].get_center()
		if g.hand.held==C.PLAY:
			center.y += 4
		s.label("看一看" if row.has(-1) else "开演",center+Vector2(38,0),42,PAPER,145)

func _floating(s,g) -> void:
	var p:Vector2 = g.hand.finger-Vector2(0,58)
	# 进了演员区，手里的牌吸附到上方，露出目标玩具的身体。
	if g.hand.hover >= 0:
		p = Vector2(g.host.origin(g.hand.hover).x+82,169)
	p.x = clampf(p.x,62,1218)
	p.y = clampf(p.y,145,660)
	if p.y < 270:
		p.x = clampf(p.x,190,1090)
	art.dot(s,p,39,PAPER)
	art.dot(s,p,35,Color("#FFE39B"))
	if C.tile(g.hand.held):
		art.symbol(s,g.hand.held-C.ACTION,p,0.90)
	else:
		s.label(str(g.hand.held+1),p,38,INK)
