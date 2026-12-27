extends "res://paint/duet/icons.gd"
## 镜筒收在绒布托架，颜色和工具分开放。按钮按下时只压低面板，原触区保持不变。
const Desk := preload("res://paint/invention/layout.gd")
const Lines := preload("res://paint/invention/lines.gd")
const JADE := Color("#16797B")
const POPPY := Color("#D94162")
const ROSE := Color("#FF8791")
const MIST := Color("#DEF7E9")
const TRAY := Color("#FFD399")
const BOARD := Color("#FFF0CE")
const PALE := Color("#FFF9EB")
const TONES := [Color("#FFE6BA"),Color("#D8F2D3"),Color("#D4EDF8"),Color("#E7DEFA")]
var _signature := []

func refresh() -> void:
	var g=get_parent()
	var data:Dictionary=g.book.current()
	var state:=[g.page,g.selected(),g.book.active,data.tool,data.hue,data.light,
		g.book.available(false),g.book.available(true),g.playing,g.hub.motion,g.loop_time>=g.DURATION,
		g.book.archived().size(),g.book.remembered(),g.invention_log.dirty,g.temporary_only]
	for i in 4:
		state.append(g.book.works[i].marks.is_empty())
		state.append(g.book.kept[i].is_empty())
	if state==_signature:return
	_signature=state
	queue_redraw()

func _shadow(p:Vector2,w:float,h:float,strength:float) -> void:
	for j in 7:
		var k:=1.0-j*0.094
		oblong(p,w*k,h*k,Color(0.28,0.12,0.25,strength*(0.09+j*0.009)))

func _pad(rect:Rect2,down:bool,fill:Color,r:float=28.0,edge:Color=WHITE) -> Vector2:
	var panel:=rect.grow(-3.0)
	if down:panel.position.y+=4
	plate(panel,fill,r,1.5 if down else 5.5,edge,3)
	return panel.get_center()

func _badge(p:Vector2,c:Color) -> void:
	blob(p,14.3,Color.WHITE)
	blob(p,12.1,c)
	glyph("check",p,11.5,WHITE)

func _flower(p:Vector2,r:float,c:Color) -> void:
	for j in 6:
		var a:=j*TAU/6.0
		oblong(p+Vector2.from_angle(a)*r*0.58,r*0.49,r*0.29,c,a)
	bead(p,r*0.33,HONEY)

func _book(p:Vector2,r:float) -> void:
	for d in [-1,1]:
		var pts:=PackedVector2Array()
		for q in [Vector2(0,0.75),Vector2(1,0.47),Vector2(1,-0.65),Vector2(0.72,-0.74),Vector2(0,-0.46)]:
			pts.append(p+Vector2(d*q.x,q.y)*r)
		draw_colored_polygon(pts,JADE if d==-1 else Color("#4AC6AC"))
		pts.append(pts[0])
		draw_polyline(pts,JADE,2.5,true)
		stroke(p+Vector2(d*0.26,0.24)*r,p+Vector2(d*0.76,0.1)*r,WHITE,2.2)
	star(p-Vector2(0,0.48*r),0.53*r,HONEY)

func _tool_tray(g) -> void:
	plate(Rect2(20,107,248,469),TRAY,42,6,WHITE,4)
	plate(Rect2(28,114,232,454),BOARD,37,0,Color("#F0B478"),2)
	var data:Dictionary=g.book.current()
	for i in 6:
		var selected:bool=data.tool==i
		var down:bool=g.selected()=="tool"+str(i)
		var rect:=Desk.box(Desk.brush(i),Vector2(109,134))
		var p:=_pad(rect,down,Color("#FFF2AC") if selected else PALE,31,POPPY if selected else WHITE)
		_shadow(p+Vector2(1,14),37,7,0.21)
		label(Lines.TOOLS[i],p+Vector2(0,39),24,ink,94)
		if selected:_badge(p+Vector2(36,-45),POPPY)

func _colors(g) -> void:
	plate(Rect2(272,608,518,88),TRAY,44,6,WHITE,3)
	plate(Rect2(279,615,504,74),PALE,37,0,Color("#EDBC86"),2)
	for i in 6:
		var selected:bool=g.book.current().hue==i
		var down:bool=g.selected()=="hue"+str(i)
		var p:=Desk.color_at(i)+Vector2(0,3 if down else 0)
		var tint:Color=Desk.SWATCH[i]
		if selected:
			blob(p,37.5,ink)
			blob(p,34.7,WHITE)
		bead(p,31.0 if selected else 27.9,tint)
		if selected:_badge(p+Vector2(24,-22),JADE)
	for key in ["undo","redo"]:
		var ready:bool=g.book.available(key=="redo")
		var point:=_pad(Desk.EDIT[key],g.selected()==key,PALE if ready else Color("#F4E4CE"),26)
		glyph(key,point-Vector2(0,14),24,JADE if ready else DUST)
		label("撤销" if key=="undo" else "重做",point+Vector2(0,21),22,ink if ready else BROWN,88)

func _arrow(p:Vector2,tilt:float,r:float,c:Color) -> void:
	var d:=Vector2.from_angle(tilt)
	var n:=Vector2(-d.y,d.x)
	stroke(p-d*r,p+d*r,c,r*0.35)
	for s in [-1.0,1.0]:
		stroke(p+d*r,p+(d*0.26+n*s*0.73)*r,c,r*0.35)

func _turn_arrow(p:Vector2,k:int) -> void:
	var a:=0.0 if k==1 else PI
	for i in 2:
		var c:=JADE if i==1 else WHITE
		curve(p,43.0,a-0.83,a+0.63,c,4 if i==1 else 8)
		var tip:=p+Vector2.from_angle(a+0.89)*43.0
		var tail:=Vector2.from_angle(a-0.86)
		var normal:=Vector2(-tail.y,tail.x)
		var n:=12.0 if i==1 else 16.0
		draw_colored_polygon(PackedVector2Array([tip,tip+tail*n+normal*n*0.76,tip+tail*n-normal*n*0.76]),c)

func _tray(g) -> void:
	plate(Rect2(811,107,437,482),TRAY,47,6,WHITE,4)
	plate(Rect2(820,115,419,465),BOARD,40,0,Color("#EEB072"),2)
	var pressed:String=g.selected()
	var top:=Rect2(827,122,405,236)
	plate(top,MIST if pressed=="tube" else PALE,36,0,JADE if pressed=="tube" else WHITE,3)
	_shadow(Desk.TUBE+Vector2(0,86),154,15,0.34)
	_turn_arrow(Desk.TUBE+Vector2(-134,-13),-1)
	_turn_arrow(Desk.TUBE+Vector2(134,0),1)
	label("转镜筒",Desk.TUBE+Vector2(0,115),25,ink,178)
	for key in ["dial","lamp"]:
		var p:Vector2=Desk.DIAL if key=="dial" else Desk.LAMP
		var push:bool=pressed==key
		blob(p+Vector2(0,2),94.5,JADE if push else Color("#EDBC86"))
		blob(p,92,MIST if push else PALE)
		_shadow(p+Vector2(1,81),72,10,0.21)
		label("换花瓣" if key=="dial" else "换灯光",p+Vector2(0,105),25,ink,178)
	var left:=_pad(Desk.EDIT.book,pressed=="book",PALE,37)
	_book(left-Vector2(52,0),22)
	label("灵感簿",left+Vector2(27,0),28,ink,95)
	var right:=_pad(Desk.EDIT.open,pressed=="open",POPPY,37)
	_flower(right-Vector2(56,0),22,WHITE)
	label("看花开",right+Vector2(27,0),29,WHITE,99)

func _edit(g) -> void:
	_shadow(Desk.EYE+Vector2(0,233),199,17,0.31)
	for k in 4:
		blob(Desk.EYE+Vector2(1.5,6.5),245.0-0.8*k,Color(0.26,0.10,0.2,0.046))
	_tool_tray(g)
	_colors(g)
	_tray(g)

func _album(g) -> void:
	plate(Rect2(40,111,1200,567),Color("#47A799"),45,9,WHITE,4)
	plate(Rect2(49,120,1182,548),PALE,38,0,Color("#D7F1D6"),3)
	_book(Vector2(111,166),28)
	label("灵感簿",Vector2(216,166),33,ink,160)
	var close:=_pad(Desk.ALBUM.close,g.selected()=="close",MIST,35)
	_arrow(close-Vector2(57,0),PI,14,JADE)
	label("回去画",close+Vector2(23,0),27,ink,98)
	for i in 4:
		var hot:bool=g.book.active==i
		var fill:Color=TONES[i]
		var p:=_pad(Desk.card(i),g.selected()=="page"+str(i),fill,36,POPPY if hot else WHITE)
		_shadow(Desk.slot(i)+Vector2(0,102),91,11,0.25)
		if hot:_badge(Desk.card(i).position+Vector2(28,27),POPPY)
		var empty:bool=g.book.works[i].marks.is_empty()
		var symbol:=Desk.card(i).position+Vector2(229,32)
		if empty:lamp(symbol,HONEY,true,17)
		else:glyph("paint",symbol,20,JADE)
		label(Lines.NAMES[i]+(" · 灵感" if empty else " · 接着画"),p+Vector2(0,114),25,ink,241)
		var stored:bool=not g.book.kept[i].is_empty()
		var point:=_pad(Desk.collection(i),g.selected()=="kept"+str(i),fill.lightened(0.34) if stored else BOARD,32)
		if stored:
			star(point+Vector2(3,0),15,PUMPKIN)
			star(point+Vector2(3,0),12,HONEY)
			label("看收藏",point+Vector2(62,0),25,ink,92)
		else:
			var s:=point-Vector2(71,0)
			star(s,27,DUST)
			star(s,21,MILK)
			label("还没收藏",point+Vector2(27,0),24,BROWN,130)

func _confirm(g) -> void:
	draw_rect(Desk.PAPER,Color(0.13,0.12,0.25,0.49))
	plate(Rect2(308,136,664,500),BOARD,52,7,WHITE,4)
	label("把收藏换成新画吗？",Vector2(640,184),32,ink,566)
	for key in ["stay","replace"]:
		var old:bool=key=="stay"
		var rect:Rect2=Desk.ASK[key]
		_shadow(Vector2(rect.get_center().x,438),90,12,0.24)
		label("原来的画" if old else "这次的画",Vector2(rect.get_center().x,468),24,ink,190)
		var p:=_pad(rect,g.selected()==key,JADE if old else POPPY,36)
		glyph("undo" if old else "check",p-Vector2(73,0),23,WHITE)
		label("保留原画" if old else "换成新画",p+Vector2(21,0),26,WHITE,157)

func _play_symbol(p:Vector2,playing:bool) -> void:
	bead(p,30,JADE)
	if playing:
		for k in [-1,1]:
			stroke(p+Vector2(k*7,-12),p+Vector2(k*7,12),WHITE,7)
	else:
		draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-15),p+Vector2(16,0),p+Vector2(-9,15)]),WHITE)

func _show(g) -> void:
	var archive:bool=g.page=="archive"
	var many:bool=g.book.archived().size()>1
	_shadow(Desk.STAGE+Vector2(0,278),230,22,0.43)
	blob(Desk.STAGE,298,Color(1,0.91,0.62,0.37))
	blob(Desk.STAGE,291,Color(1,0.99,0.91,0.75))
	for i in 16:
		var a:=i*TAU/16.0
		var q:=Desk.STAGE+Vector2.from_angle(a)*Vector2(342,294)
		if absf(q.x-640)>180.0:shimmer(q,7.0+4.0*(i%3),PALE)
	var targets:Dictionary=Desk.ARCHIVE if archive else Desk.SHOW
	for key in targets:
		if not many and key in ["next","prev"]:continue
		var fill:=MIST if key in ["play","return","prev"] else PALE
		if key=="save":fill=Color("#FFF0A5")
		if g.temporary_only and key in ["save","fresh"]:fill=BOARD
		var p:=_pad(targets[key],g.selected()==key,fill,42)
		var center:=p-Vector2(0,17)
		var title:=""
		match key:
			"play":
				if not g.hub.motion:
					glyph("redo",center,34,JADE)
					title="转一转"
				else:
					_play_symbol(center,g.playing)
					title="停一停" if g.playing else ("接着开" if g.loop_time<g.DURATION else "再开一次")
			"return":
				if archive:_book(center,30)
				else:glyph("paint",center,33,POPPY)
				title="回画册" if archive else "回去画"
			"save":
				var remembered:bool=g.book.remembered()
				star(center,34,PUMPKIN)
				star(center,29,HONEY)
				if remembered and not g.invention_log.dirty:_badge(center+Vector2(24,12),JADE)
				title=("重试收藏" if g.invention_log.dirty else "已收藏") if remembered else "收藏"
			"fresh":
				blob(center,28,JADE)
				blob(center,23,WHITE)
				blob(center+Vector2(16,13),16,JADE)
				glyph("add",center+Vector2(16,13),16,WHITE)
				title="再画一张"
			"prev","next":
				_arrow(center,PI if key=="prev" else 0.0,28,JADE)
				title="上一幅" if key=="prev" else "下一幅"
		if g.temporary_only and key=="save":title="仅试画"
		label(title,p+Vector2(0,37),27,ink,172)

func _draw() -> void:
	var g=get_parent()
	if g==null or g.hub==null:return
	match g.page:
		"edit":_edit(g)
		"book":_album(g)
		"bloom","archive":_show(g)
		"ask":_confirm(g)
