extends "res://paint/duet/icons.gd"
## 飞行图直接缩放真实路线和孩子的笔迹，翻页可以随时回到上次停下的位置。
const Desk := preload("res://paint/warmup/layout.gd")
const Route := preload("res://paint/warmup/route.gd")
const Page := preload("res://paint/warmup/page.gd")
const Ribbon := preload("res://paint/warmup/ribbon.gd")
const JADE := Color("#137D84")
const MINT := Color("#C6F4E4")
const CANDY := Color("#DE4567")
const SUN := Color("#FFEA91")
const BOARD := Color("#FCD198")
const PAPER := Color("#FFFAE9")
const LILAC := Color("#E5DEFD")
const DUSK := Color("#3826416B")
const TINT := [Color("#FFE1BF"),Color("#CCE9FF"),Color("#C4F0E6"),LILAC,Color("#FFE1EA")]
var _state := []

func refresh(g,dirty:bool) -> void:
	var page:Page=g.current()
	var state:=[g.mode,g.section,g.book.active,g.book.brush,g.selected(),page.done(),
		page.strokes.is_empty(),page.undone.is_empty(),g.motion,g.film.running,g.film.ratio]
	if state==_state and not dirty:return
	_state=state
	queue_redraw()

func _button(rect:Rect2,down:bool,tint:Color,border:Color=WHITE,radius:float=28.0) -> Vector2:
	var box:=rect.grow(-2.0)
	if down:box.position.y+=4.0
	plate(box,tint,radius,1.5 if down else 5.5,border,3.0)
	_round_panel(Rect2(box.position+Vector2(10,6),Vector2(box.size.x-20,box.size.y*0.32)),Color("#FFFFFF32"),19,Color.TRANSPARENT,0)
	return box.get_center()

func _triangle(p:Vector2,r:float,c:Color=WHITE) -> void:
	var tri:=PackedVector2Array([p+Vector2(-0.61,-0.84)*r,p+Vector2(0.91,0)*r,p+Vector2(-0.61,0.84)*r])
	draw_colored_polygon(tri,c)
	for q in tri:blob(q,r*0.085,c)

func _fly_icon(p:Vector2,size:float,c:Color) -> void:
	var direction:=Vector2.from_angle(-0.28)
	oblong(p,0.20*size,size,c,-0.28)
	oblong(p-direction*0.65*size,0.15*size,0.46*size,c,-0.28)
	oblong(p,size,0.25*size,c,-0.28)
	oblong(p+direction*0.22*size,size*0.33,size*0.17,JADE,-0.28)

func _loop_icon(p:Vector2,finish:bool=false) -> void:
	blob(p,26.0,Color("#FFE695"))
	blob(p,22.2,CANDY if finish else JADE)
	blob(p,15.7,PAPER)
	shimmer(p,10.2,HONEY)
	for s in [-1,1]:oblong(p+Vector2(24*s,-3),8.8,5.4,WHITE,-s*0.28)

func _deck(g) -> void:
	var active:String=g.selected()
	var page:Page=g.current()
	var id:int=g.book.active
	var p:=_button(Desk.FLY.chart,active=="chart",MINT)
	glyph("map",p-Vector2(0,15),30.0,JADE)
	label("飞行图",p+Vector2(0,28),25,ink)
	for key in ["undo","redo"]:
		var enabled:=not (page.strokes.is_empty() if key=="undo" else page.undone.is_empty())
		p=_button(Desk.FLY[key],active==key,PAPER if enabled else Color("#F7E8D6"))
		glyph(key,p-Vector2(0,16),24.0,JADE if enabled else DUST)
		label("退一笔" if key=="undo" else "放回来",p+Vector2(0,25),22,ink if enabled else BROWN)
	for i in 4:
		var key:="pen"+str(i)
		var chosen:bool=i==g.book.brush
		var color:Color=Desk.COLORS[i]
		p=_button(Desk.FLY[key],active==key,SUN if chosen else PAPER,CANDY if chosen else WHITE)
		var q:=p+Vector2(0,-15)
		blob(q+Vector2(0,3),27.4,color.darkened(0.13))
		blob(q,27.4,color.lightened(0.06))
		Ribbon.stamp(self,i,q,19.0,0.0)
		label(Desk.DASH[i],p+Vector2(0,27),23,ink)
		if chosen:
			bead(p+Vector2(29,-34),13.8,CANDY)
			glyph("check",p+Vector2(29,-34),12.4,WHITE)
	p=_button(Desk.FLY.fresh,active=="fresh",PAPER)
	glyph("retry",p-Vector2(0,16),25.0,CANDY if not page.strokes.is_empty() else DUST)
	label("换张纸" if page.free_draw else "重飞",p+Vector2(0,26),23,ink)
	var empty:=page.strokes.is_empty()
	var disabled:=empty and page.free_draw
	p=_button(Desk.FLY.show,active=="show",Color("#D9EDE4") if disabled else JADE)
	var mark:=p-Vector2(0,16)
	bead(mark,24.5,MINT if disabled else SUN)
	_triangle(mark,15.6,JADE)
	label("看示范" if empty and not disabled else "看表演",p+Vector2(0,27),25,ink if disabled else WHITE)
	p=_button(Desk.FLY.next,active=="next",CANDY)
	var q:=p-Vector2(0,16)
	var title:="随心飞"
	if page.free_draw:
		_loop_icon(q)
		title="变风门"
	elif id>=Route.TRIAL:
		glyph("paint",q,27.0,HONEY)
		title="回画纸"
	elif page.done():
		glyph("next",q,27.0,WHITE)
		title="下一条"
	else:_fly_icon(q,26,WHITE)
	label(title,p+Vector2(0,27),25,WHITE)

func _watch(g) -> void:
	var tag:String=g.selected()
	var p:=_button(Desk.WATCH.edit,tag=="edit",MINT)
	glyph("paint",p-Vector2(46,0),26.0,CANDY)
	label("我来飞" if g.film.demo else "回去画",p+Vector2(29,0),26,ink)
	p=_button(Desk.WATCH.toggle,tag=="toggle",JADE)
	var title:="接着飞"
	if g.film.running:
		glyph("pause",p-Vector2(0,16),24.0,WHITE)
		title="停一停"
	else:
		_triangle(p-Vector2(0,16),22.0,WHITE)
		if not g.motion:title="飞一段"
		elif g.film.ratio>=1.0:title="再演"
	label(title,p+Vector2(0,25),24,WHITE)
	plate(Desk.WATCH.seek,PAPER,36,4,WHITE,3)
	var a:=Desk.TRACK.position+Vector2(0,6)
	var b:=a+Vector2(Desk.TRACK.size.x,0)
	stroke(a,b,Color("#DBC6B5"),18.0)
	var q:=a.lerp(b,g.film.ratio)
	if q.distance_to(a)>0.8:stroke(a,q,JADE,14.0)
	for i in range(1,8):blob(a.lerp(b,i/8.0),3.4,PAPER)
	bead(q,29.0 if tag=="seek" else 26.0,CANDY)
	_fly_icon(q,15,WHITE)
	p=_button(Desk.WATCH.again,tag=="again",CANDY)
	glyph("retry",p-Vector2(45,0),26,WHITE)
	label("从头看",p+Vector2(30,0),26,WHITE)

func _tab_icon(i:int,p:Vector2,c:Color) -> void:
	var points:=PackedVector2Array()
	for k in 33:
		var t:=k/32.0
		var q:=Vector2(46*t-23,0)
		match i:
			0:q.y=13-26*t
			1:q.y=12-26*sin(PI*t)
			2:q.y=-11*sin(TAU*t)
			3:q=Vector2(22*sin(TAU*t),11*sin(TAU*2*t))
			4:q.y=-8*sin(PI*t)
		points.append(p+q)
	draw_polyline(points,c,5.4,true)
	blob(points[0],4.2,HONEY)
	if i==4:glyph("paint",p+Vector2(5,1),18,CANDY)

static func _tiny(path:PackedVector2Array,center:Vector2) -> PackedVector2Array:
	var mapped:=PackedVector2Array()
	for point in path:mapped.append(center+(point-Vector2(640,347))*0.278)
	return mapped

func _thumbnail(page:Page,at:Vector2,imagined:bool) -> void:
	if imagined:
		_loop_icon(at)
		for i in 2:
			var p:=at+Vector2(-89+i*178,0)
			shimmer(p,13.5,JADE)
		return
	if page.free_draw and page.strokes.is_empty():
		glyph("paint",at+Vector2(0,4),41.0,CANDY)
		for i in 4:blob(at+Vector2((i-1.5)*39,35-9*i),4.5,Desk.COLORS[i])
		return
	if not page.route.path.is_empty():
		var path:=_tiny(page.route.path,at)
		draw_polyline(path,WHITE,12.0,true)
		draw_polyline(path,Color("#5689A4"),5.3,true)
		for j in page.route.gates.size():
			var q:=at+(page.route.gates[j]-Vector2(640,347))*0.278
			if j<page.passed():Ribbon.flower(self,q,9.5,CANDY)
			else:
				blob(q,8.0,HONEY if j==page.passed() else JADE)
				blob(q,4.2,WHITE)
		blob(path[0],8.0,WHITE)
		blob(path[0],5.3,CANDY)
	for stroke_mark in page.strokes:
		var path:=_tiny(stroke_mark.points,at)
		var shade:=Ribbon.tone(stroke_mark.brush,0.0)
		if path.size()>1:
			draw_polyline(path,WHITE,9.1,true)
			draw_polyline(path,shade,6.3,true)
		else:blob(path[0],5.8,shade)
	if not page.strokes.is_empty():
		var p:Vector2=at+(page.head()-Vector2(640,347))*0.278
		blob(p,11.3,WHITE)
		_fly_icon(p,10.4,CANDY)

func _chart(g) -> void:
	draw_rect(Desk.SCREEN,Color("#32668961"))
	var tag:String=g.selected()
	for i in 5:
		var on:bool=g.section==i
		var p:=_button(Desk.tab(i),tag=="tab"+str(i),JADE if on else PAPER,SUN if on else WHITE,36.0)
		_tab_icon(i,p-Vector2(61,0),WHITE if on else JADE)
		label(Route.GROUPS[i],p+Vector2(25,0),25,WHITE if on else ink)
	var exit_at:=_button(Desk.DISMISS,tag=="close",CANDY,WHITE,40.0)
	glyph("close",exit_at,26.0,WHITE)
	for i in 6:
		var id:=Desk.slot(g.section,i)
		var page:Page=g.book.sheets[id]
		var same:bool=id==g.book.active
		var empty_trial:bool=id>=Route.TRIAL and g.book.designs[id-Route.TRIAL].is_empty()
		var p:=_button(Desk.card(i),tag=="card"+str(i),SUN if same else PAPER,CANDY if same else WHITE,34.0)
		var tint:Color=TINT[g.section] if g.section!=4 else [TINT[4],TINT[2],TINT[3]][i%3]
		var center:=p-Vector2(0,25)
		plate(Rect2(center-Vector2(173,67),Vector2(346,134)),tint,25.0,0.0,WHITE,2.0)
		_thumbnail(page,center,empty_trial)
		var title:=Route.name_at(id)
		if empty_trial:title="先画一条线"
		elif page.free_draw:title+=" · 画彩带"
		elif not page.strokes.is_empty():title+=" · 风门开花" if page.done() else " · 接着飞"
		if page.done():Ribbon.flower(self,p+Vector2(141,72),15.0,CANDY)
		if same:bead(p-Vector2(153,75),12.0,CANDY)
		label(title,p+Vector2(0,72),25,ink,284.0)

func _dialog(g) -> void:
	var swap:bool=g.mode=="swap"
	draw_rect(Desk.SCREEN,DUSK)
	plate(Desk.DIALOG,PAPER,48,7,WHITE,4)
	var heading:="把试飞换成这条新路线吗？" if swap else "换一张空白画纸吗？"
	label(heading,Vector2(640,261),34,ink)
	var description:="上次的试飞会换掉，原画会保留" if swap else "只清掉这张画上的彩带"
	if not swap and not g.current().undone.is_empty():description="这张画上退回去的笔迹也会清掉"
	label(description,Vector2(640,339),26,JADE)
	for tag in ["stay","apply"]:
		var keep:bool=tag=="stay"
		var p:=_button(Desk.ASK[tag],g.selected()==tag,JADE if keep else CANDY,WHITE,40)
		glyph("undo" if keep else "check",p-Vector2(65,0),23.0,WHITE)
		label("先保留" if keep else ("换路线" if swap else "换一张"),p+Vector2(22,0),28,WHITE)

func _draw() -> void:
	var g=get_parent().get_parent()
	if g==null or g.hub==null:return
	if g.mode=="chart":
		_chart(g)
		return
	plate(Rect2(12,579,1256,127),BOARD,42,5,WHITE,3)
	if g.mode=="watch":_watch(g)
	else:_deck(g)
	if g.mode in ["reset","swap"]:_dialog(g)
