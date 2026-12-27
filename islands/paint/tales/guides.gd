extends Node2D
## 视觉邀请留在纸上，不依赖文字。让下一处动作可见，笔落下时手势示范退场。
const Imprint=preload("res://common/tales/imprint.gd")
const Sheet = preload("res://paint/sheet.gd")
const Pigment = preload("res://paint/pigment.gd")
const Brush = preload("res://paint/tales/brush.gd")
const Marks = preload("res://paint/tales/marks.gd")
const EDGE := Color("#704554")
const HALO := Color("#FFCE46")
const INK := Color("#75507c")
const WHITE := Color.WHITE
const TOOL_X := 198
var sheet
var brush
var press := -1
var inking := false
var phase := 0.0
var attention := -1.0
var dynamic := true
var pen := Sheet.new()
var legends := []
var pointer := Sheet.new()
var dots := []
var palette := Sheet.new()
var tools:Imprint

func arrange() -> void:
	for i in 4:
		var icon := Marks.new()
		var glyph: String=sheet.stamp
		if glyph=="border":glyph="flower" if i%2==0 else "bead"
		if glyph!="":icon.build(glyph,sheet.palette[i],i)
		legends.append(icon)
	for task in sheet.goals:
		var path: PackedVector2Array=task.guide
		dots.append(Brush.sample(path,22,76))
	# 露出圆润的笔尖，笔尾有小花记号。画面靠边时让笔身朝向纸内。
	pointer.shape(pointer.pts([-5,-6,7,-8,7,-37,-5,-37]),Color("#f58079"),2.1,EDGE,2)
	pointer.shape(pointer.pts([-5,-8,1,1,7,-8]),Sheet.LEMON,1.8,EDGE)
	pointer.bead(1,0,3.8,EDGE,false)
	pointer.thread(pointer.pts([-1,-14,-1,-30]),Color("#ffd6b4"),2)
	pointer.flower(1,-36,10.3,Sheet.PETAL,Sheet.GOLD)
	update_tools()

static func button(p: Vector2) -> int:
	if p.x<160 or p.x>=238 or p.y<166 or p.y>=509:return -1
	return clampi(floori((p.y-166)/57),0,5)

func update_tools() -> void:
	palette.art.clear()
	var p := palette
	for i in 4:
		var active: bool=i==brush.tool%4
		var c: Color=sheet.palette[i]
		var x := 171.0+(5 if active else 0)+(2 if press==i else 0)
		var y := 194.0+i*57
		if active:
			p.shape(p.oval(198,y,34.2,25.4),Color("#ffea97"),2.6,Color("#f4aa39"))
		p.shape(p.box(x,y-14,37,28,6),c,2.6,EDGE,2.7)
		p.shape(p.pts([x+33,y-14,x+52,y,x+33,y+14]),Sheet.PEACH,2.4,EDGE,2)
		p.shape(p.pts([x+43,y-6,x+52,y,x+43,y+6]),c,1.8,EDGE)
		p.thread(p.pts([x+4,y-9,x+28,y-9]),c.lightened(.6),2.7)
		p.thread(p.pts([x+7,y+10,x+7,y-9]),c.darkened(.28),2.1)
	for i in 2:
		var y := 422+i*57
		var c := Sheet.LEMON if i==0 and brush.tool>=4 else Sheet.PEARL
		if press==i+4:c=Sheet.PEACH
		p.shape(p.disc(TOOL_X,y,24),c,2.5,EDGE,2.7)
	if brush.tool>=4:
		p.thread(p.pts([186,433,209,410]),EDGE,11)
		p.thread(p.pts([186,433,209,410]),sheet.palette[brush.tool%4],7)
		p.bead(185,434,4.5,EDGE,false)
	else:
		p.shape(p.burst(197,422,15,6.5,5),sheet.palette[brush.tool%4],2.2,EDGE)
		p.gleam(211,410,6,Sheet.ORANGE)
	var undo_color := EDGE if brush.can_undo() else Color("#cbb9ae")
	p.thread(p.arc(198,481,12,10,-125,76),undo_color,4.4)
	p.shape(p.pts([185,474,197,465,197,480]),undo_color,0)
	if tools!=null:tools.refresh()
	queue_redraw()

func imprint() -> void:
	tools=Imprint.new()
	tools.install(self,Rect2(150,149,105,376),_palette)
	tools.show_behind_parent=true

func _palette(canvas:Node2D) -> void:
	Pigment.plot(canvas,palette)
	if not sheet.stamp.is_empty() and brush.tool<4:
		for i in 4:
			var x := 191+(5 if i==brush.tool%4 else 0)+(2 if press==i else 0)
			var y := 194+i*57
			canvas.draw_circle(Vector2(x,y),10,Color(WHITE,.85),true,-1,true)
			canvas.draw_set_transform(Vector2(x,y),0,Vector2.ONE*.4)
			Pigment.plot(canvas,legends[i])
			canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw() -> void:
	if tools==null:_palette(self)
	if brush.full():
		draw_arc(Vector2(198,479),26,0,TAU,36,HALO,3.25,true)
		return
	if brush.is_done():return
	var next: int=brush.next_goal()
	if next<0:return
	var demo := attention>=0.0 and not inking
	for i in sheet.goals.size():
		if brush.progress[i]>=sheet.goals[i].count:continue
		var guide: PackedVector2Array=sheet.goals[i].guide
		var glow: bool=i==next and not inking
		match sheet.rule:
			"dots":
				var left: PackedVector2Array=brush.unpainted(i)
				for j in left.size():_ring(left[j],glow and j==0,14)
			"sockets":_ring(guide[0],glow,minf(26,sheet.stamp_size*.67))
			"free":
				var area: Rect2=sheet.goals[i].zone
				for corner in [area.position,area.end,Vector2(area.end.x,area.position.y),Vector2(area.position.x,area.end.y)]:
					var p: Vector2=corner.lerp(area.get_center(),.12)
					_glint(p,8)
				if demo:_trail(i,true)
			_:_trail(i,glow)
	if demo:_demonstrate(next)

func _trail(i: int, lit: bool) -> void:
	var path: PackedVector2Array=dots[i]
	var color := Color(INK,.66 if lit else .41)
	for j in path.size():
		draw_circle(path[j],4.1,Color(WHITE,.8),true,-1,true)
		draw_circle(path[j],2.8,color,true,-1,true)
	if lit:_ring(sheet.target(i) if sheet.rule=="road" else path[0],true,12)

func _ring(p: Vector2, lit: bool, size: float) -> void:
	var alpha := .95 if lit else .63
	var r := maxf(11.0,size)+(sin(phase*3)*1.5 if lit and dynamic else 0.0)
	draw_circle(p,r+2,Color(WHITE,.22),true,-1,true)
	draw_arc(p,r,0,TAU,40,Color(WHITE,alpha),5,true)
	draw_arc(p,r,0,TAU,40,Color(INK,alpha*.92),2,true)
	if lit:_glint(p,7.25)
	else:draw_circle(p,4.3,Color(WHITE,.84),true,-1,true)

func _glint(p: Vector2, r: float) -> void:
	draw_colored_polygon(Pigment.shine_shape(p,r+2.2),Color(EDGE,.75))
	draw_colored_polygon(Pigment.shine_shape(p,r),HALO)

func _demonstrate(index: int) -> void:
	var t := minf(1,fposmod(attention,1.83)/1.44) if dynamic else .65
	var p: Vector2=sheet.target(index,brush.progress[index])
	if sheet.rule=="dots":
		var left: PackedVector2Array=brush.unpainted(index)
		if not left.is_empty():p=left[0]
	if sheet.rule in ["free","lines","road"]:
		var path: PackedVector2Array=dots[index]
		var d := t*(path.size()-1)
		var i := floori(d)
		p=path[i].lerp(path[mini(path.size()-1,i+1)],d-i)
		var visible_line := path.slice(0,i+1)
		if visible_line[-1].distance_squared_to(p)>.1:visible_line.append(p)
		if visible_line.size()>1:Pigment.stroke(self,visible_line,Color(HALO,.66),7)
	else:
		draw_arc(p,21+7*t,0,TAU,36,Color(HALO,.84),3.0,true)
	var tilt := -.65 if p.x>1020 else .65
	if p.y<214:tilt=PI-tilt
	draw_set_transform(p,tilt,Vector2.ONE)
	Pigment.plot(self,pointer)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
