extends "res://paint/duet/icons.gd"
const Guide = preload("res://paint/duet/guide.gd")
## 只在按钮状态改变时更新工具层。演示手势和按下的光环在独立前景刷新。
var _guide
var _last := -1

func _ready() -> void:
	_guide=Guide.new()
	_guide.game=game
	_guide.art=art
	add_child(_guide)

func refresh() -> void:
	var data: Dictionary=game.current()
	var presses := []
	for fp in game.fingers.active.values():
		if fp.kind in ["draw","turn"] or fp.heard or fp.bad:continue
		presses.append([fp.kind,fp.side,fp.index])
	var glass=game.desk.glass
	var key := hash([game.page,game.joined in [0.0,1.0],game.peeking,presses,data.tools,data.hues,data.repeat,
		data.angles,data.light,data.ghost,data.marks[0].size(),data.marks[1].size(),
		glass.redos[0].size(),glass.redos[1].size(),game.cards.size(),game.rank])
	if key!=_last:
		_last=key
		queue_redraw()
	_guide.queue_redraw()

func _round(at: Vector2, radius: float, fill: Color, down: bool, selected: bool = false, color: Color = SEA) -> Vector2:
	var dy := 4.0 if down else 0.0
	var p := at+Vector2(0,dy)
	if selected:
		blob(p,radius+4.5,WHITE)
		blob(p,radius+2.8,color)
	oblong(at+Vector2(3,8),radius+2,radius,Color("#4823322E"))
	blob(at+Vector2(0,5),radius,fill.lerp(BROWN,.45))
	blob(p,radius,WHITE if not selected else color)
	blob(p,radius-3,fill)
	curve(p,radius-6.3,PI*1.08,PI*1.67,Color(1,1,1,.67),2.9)
	return p

func _pen(p: Vector2, side: int, hue: Color) -> void:
	var lower := Vector2(7,14)
	var offset := p+lower
	var width := 10.0 if side==0 else 5.2
	var points := PackedVector2Array()
	for i in 17:
		points.append(offset+Vector2(i*2.3-18.4,4.25*sin(.39*i)))
	draw_polyline(points,HONEY if side==1 else hue.darkened(.09),width+3.0,true)
	draw_polyline(points,hue,width,true)
	glyph("paint",p+Vector2(1,-6),26,hue)

func _pearls(p: Vector2, side: int, c: Color) -> void:
	for i in 3:
		var q := p+Vector2(-16+16*i,-10 if i!=1 else 12)
		if side==0:bead(q,10.7,c)
		else:
			var path := PackedVector2Array([q-Vector2(0,13),q+Vector2(11,0),q+Vector2(0,13),q-Vector2(11,0)])
			draw_colored_polygon(path,c)
			draw_colored_polygon(PackedVector2Array([path[3],path[0],q]),c.lightened(.48))
			draw_colored_polygon(PackedVector2Array([path[1],path[2],q]),c.darkened(.23))
			path.append(path[0])
			draw_polyline(path,PUMPKIN,1.8,true)

func _petals(p: Vector2, c: Color) -> void:
	var parts := Themes.petals(game.world)
	for i in parts:
		var a := i*TAU/parts-.5*PI
		oblong(p+Vector2.from_angle(a)*16,11,6.1,c,a)
	blob(p,7.4,HONEY)
	blob(p-Vector2(2,2),2.9,WHITE)

func _tools(side: int) -> void:
	var data: Dictionary=game.current()
	var trim := Themes.lacquer(game.world,side)
	var hue: Color=Layout.SWATCH[data.hues[side]]
	for i in Layout.TOOLS.size():
		var key: String=Layout.TOOLS[i]
		var mid := Layout.center_of(side,key)
		var live: bool=data.tools[side]==i or (i==3 and data.repeat[side])
		var fill := WHITE.lerp(trim,.22) if live else MILK
		var p := _round(mid,37.4,fill,game.fingers.pressed(key,side),live,trim)
		match key:
			"line":_pen(p,side,hue)
			"bead":_pearls(p,side,hue)
			"stamp":motif(side,p,28,hue,1.0,game.angle_for(side))
			"repeat":_petals(p,trim if data.repeat[side] else trim.lerp(BROWN,.36))
			"undo":glyph("undo",p,26,DUST if data.marks[side].is_empty() else SEA)
		if live:
			var tick := p+Vector2(25 if side==0 else -25,25)
			blob(tick,12.3,WHITE)
			blob(tick,10.6,SEA)
			glyph("check",tick,10.1,WHITE)

func _colors(side: int) -> void:
	var strip := Rect2(12 if side==0 else 704,605,564,84)
	var trim := Themes.lacquer(game.world,side)
	plate(strip,PEACH,42,6,WHITE,3)
	plate(strip.grow(-5),MILK.lerp(trim,.15),37,0,Color("#E3B480"),2)
	for i in 6:
		var p := Layout.center_of(side,"hue",i)
		var picked: bool=game.current().hues[side]==i
		p.y+=4 if game.fingers.pressed("hue",side,i) else 0
		var active: Color=Layout.SWATCH[i]
		if picked:
			blob(p,36.8,BROWN)
			blob(p,34.7,WHITE)
		bead(p,30 if picked else 26.3,active)
		if picked:
			var tick := p+Vector2(22,-19)
			blob(tick,11.3,WHITE)
			glyph("check",tick,11,SEA)
	var q := Layout.center_of(side,"redo")
	q=_round(q,29,WHITE,game.fingers.pressed("redo",side))
	glyph("redo",q,24,DUST if game.desk.glass.redos[side].is_empty() else SEA)

func _idea(p: Vector2) -> void:
	for d in [-1,1]:
		var page := PackedVector2Array()
		for off in [Vector2(0,14),Vector2(30,-4),Vector2(26,-23),Vector2(0,-12)]:
			page.append(p+Vector2(d*off.x,off.y))
		draw_colored_polygon(page,Themes.lacquer(game.world,0 if d<0 else 1))
		page.append(page[0])
		draw_polyline(page,BROWN,2.2,true)
	shimmer(p-Vector2(0,12),17,HONEY)
	shimmer(p-Vector2(0,12),9,WHITE)

func _ghost(p: Vector2) -> void:
	var see: bool=game.current().ghost
	var edge := SEA if see else DUST
	var pts := PackedVector2Array()
	for i in 22:
		pts.append(p+Vector2.from_angle(i*TAU/22)*Vector2(31,18))
	draw_colored_polygon(pts,edge)
	oblong(p,26,14,WHITE)
	blob(p,13,edge)
	blob(p,8,ink)
	blob(p-Vector2(3,4),3.7,WHITE)
	if not see:stroke(p-Vector2(19,19),p+Vector2(19,19),accent,5.3)

func _shelf(p: Vector2) -> void:
	var count: int=game.cards.size()
	for i in 3:
		var c: Color=[Themes.lacquer(game.world,0),HONEY,Themes.lacquer(game.world,1)][i]
		var point := p+Vector2((i-1)*21,-3 if i==1 else 3)
		var r := 13 if i==1 else 9
		blob(point,r+2,BROWN)
		blob(point,r,c if i<count else PEACH)
		shimmer(point,r*.72,WHITE)
		stroke(point+Vector2(0,r),point+Vector2(0,r+4),BROWN,4.6)
	stroke(p+Vector2(-34,18),p+Vector2(34,18),BROWN,7)
	stroke(p+Vector2(-33,16),p+Vector2(33,16),HONEY,4)
	if count>0:
		var at := p+Vector2(39,-10)
		blob(at,18,WHITE)
		blob(at,16.3,SEA)
		label(str(count),at,22,WHITE,27)

func _mid(id: String, txt: String) -> void:
	var r: Rect2=Layout.BUTTONS[id].grow(-4)
	var on: bool=game.fingers.pressed(id)
	if on:r.position.y+=4
	plate(r,MILK,29.0,1.0 if on else 5.0,WHITE,3.0)
	var p := r.get_center()
	match id:
		"shelf":_shelf(p-Vector2(0,15))
		"idea":_idea(p-Vector2(0,10))
		"ghost":_ghost(p-Vector2(0,14))
	label(txt,p+Vector2(0,21),25,ink,r.size.x-12)

func _join() -> void:
	var center: Vector2=Layout.BUTTONS.join.get_center()
	var done := [not game.current().marks[0].is_empty(),not game.current().marks[1].is_empty()]
	var ready: bool=done[0] and done[1]
	var p := _round(center,59.0,Color("#FFF4C9") if ready else MILK,game.fingers.pressed("join"))
	for i in 2:
		var start := -.5*PI+.15+(PI if i==0 else 0.0)
		var tint := Themes.lacquer(game.world,i) if done[i] else Color("#E4CAAC")
		curve(p,53,start,start+PI-.30,tint,7.5)
		bead(p+Vector2(-53 if i==0 else 53,0),8.0,tint)
	lamp(p+Vector2(0,-8),HONEY,ready,29)
	label("点亮" if ready else "合窗",p+Vector2(0,32),25,BROWN,74)

func _arrow(p: Vector2, d: float, tint: Color) -> void:
	stroke(p-Vector2(20*d,0),p+Vector2(18*d,0),tint,7)
	stroke(p+Vector2(7*d,-12),p+Vector2(20*d,0),tint,7)
	stroke(p+Vector2(7*d,12),p+Vector2(20*d,0),tint,7)

func _icon(key: String, p: Vector2) -> void:
	match key:
		"peek":
			for s in 2:
				var tint := Themes.lacquer(game.world,s)
				if not game.peeking:
					var c := p+Vector2(12*s-6,-4*s+2)
					oblong(c,14,26,tint,-.25)
					oblong(c,9,19,Color(1,1,.96,.8),-.25)
				else:
					blob(p,26-s*6,tint)
					blob(p,21-s*6,MILK)
			shimmer(p+Vector2(7,-8),9,HONEY)
		"sun":
			var light: int=game.current().light
			match light:
				1:
					blob(p,24,Color("#6D85E0"))
					blob(p+Vector2(10,-8),19,MILK)
					shimmer(p+Vector2(10,-4),10,HONEY)
				_:
					for i in 8:
						var d := Vector2.from_angle(i*PI/4)
						stroke(p+d*22,p+d*27,PUMPKIN if light==0 else accent,4.3)
					bead(p,18,Themes.LAMPS[light])
		"edit":glyph("paint",p,32,SEA)
		"new":
			blob(p,25,SEA)
			blob(p,21,MILK)
			blob(p+Vector2(15,10),17,SEA)
			glyph("add",p+Vector2(15,10),19,WHITE)
		"return":
			glyph("undo",p,30,SEA)
		"prev","next":_arrow(p,1 if key=="next" else -1,SEA)

func _wide(id: String, txt: String) -> void:
	var r: Rect2=Layout.BUTTONS[id].grow(-5)
	var down: bool=game.fingers.pressed(id)
	if down:r.position.y+=4
	plate(r,MILK,r.size.y*.48,1.2 if down else 5.5,WHITE,3)
	var mid := r.get_center()
	var image := mid-Vector2(r.size.x*.263,0)
	_icon(id,image)
	label(txt,mid+Vector2(31,0),30,ink,r.size.x-89)

func _arrowhead(p: Vector2, tangent: Vector2, size: float, c: Color) -> void:
	var back := p-tangent*size
	var n := Vector2(-tangent.y,tangent.x)*size*.68
	draw_colored_polygon(PackedVector2Array([p,back+n,back-n]),c)

func _turner(side: int) -> void:
	var p: Vector2=Layout.WHEELS[side]
	var dir := 1.0 if side==0 else -1.0
	var frame := Themes.lacquer(game.world,side)
	var a := -PI*.5-.62*dir
	var b := -PI*.5+.57*dir
	for k in 2:
		var c := WHITE if k==0 else frame
		curve(p,124,a,b,c,10 if k==0 else 5.3)
		var tip := p+Vector2.from_angle(b+.115*dir)*124
		_arrowhead(tip,Vector2.from_angle(b+PI*.5*dir),19 if k==0 else 14,c)
	var r := Rect2(p+Vector2(-77,131),Vector2(154,50))
	plate(r,frame.lerp(BROWN,.25),25,3,WHITE,2)
	label("转彩光" if side==0 else "转花纹",r.get_center(),26,WHITE,130)

func _draw() -> void:
	if game==null or game.joined not in [0.0,1.0]:return
	if game.page=="edit":
		for side in 2:
			_tools(side)
			_colors(side)
		_mid("idea","小主意")
		_mid("ghost","看对面" if game.current().ghost else "看自己")
		_mid("shelf","灯架")
		_join()
		return
	_wide("peek","正面看" if game.peeking else "侧面看")
	_wide("sun","换光")
	for s in 2:_turner(s)
	if game.page=="lit":
		_mid("shelf","灯架")
		_wide("edit","接着画")
		_wide("new","新窗")
	else:
		if game.cards.size()>1:
			_wide("prev","上一盏")
			_wide("next","下一盏")
		_wide("return","回作品")
