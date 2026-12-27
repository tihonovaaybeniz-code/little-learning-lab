extends "res://common/surface.gd"
## 同一套图元分别放在纸板、按钮和指尖反馈层。分层顺序与各自的更新条件在 panels.gd。
const Layout = preload("res://paint/voyage/layout.gd")
const Icons = preload("res://paint/voyage/icons.gd")
const Pigment = preload("res://paint/pigment.gd")
const Sheet = preload("res://paint/sheet.gd")
const Friends = preload("res://paint/voyage/friends.gd")
const Lines = preload("res://paint/voyage/lines.gd")
const Guide = preload("res://paint/voyage/guide.gd")
const Water = preload("res://paint/voyage/water.gd")
const Reef = preload("res://paint/voyage/reef.gd")
const MILK := Color("#fff9e5")
const WARM := Color("#fff0c6")
const SOFT := Color("#d7f6ea")
const WOOD := Color("#e19257")
const ORANGE := Color("#ff9743")
const GOLD := Color("#ffc63b")
const LEMON := Color("#ffe583")
const ROSE := Color("#ea526c")
const DEEP := Color("#164e62")
const BLUE := Color("#28799f")
const TEAL := Color("#0b8b81")
const BERRY := Color("#cd4767")
const LIGHT := Color("#f7fdf7")
const NAVY := Color("#264d75")
const PALE := Color("#8bdcd9")
const WHITE := Color.WHITE
const ACTION_NAME := ["画水路","喂泡泡","找朋友"]
const TOOL_NAME := ["圆头笔","彩虹笔","珍珠笔","橡皮"]
const PLACE_ICON := ["coral","grass","shell","moon"]
var g
var role := ""
var sheet := Sheet.new()
var _symbols := {}
var _keys := {}
var _guide_axis := PackedVector2Array()
var _axis_id := -1

func _icon(key: String, p: Vector2, r: float, color: Color = TEAL, option: int = 0) -> void:
	if r<0.6:return
	var tag := [key,color.to_rgba32(),option]
	if not _symbols.has(tag):
		if _symbols.size()>160:_symbols.clear()
		_symbols[tag]=Icons.new().draw_item(key,color,option)
	draw_set_transform(p,0.0,Vector2.ONE*r/31.0)
	Pigment.plot(self,_symbols[tag])
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _shine(node, p: Vector2, r: float, opacity: float) -> void:
	if r<1.0 or opacity<0.01:return
	node.draw_colored_polygon(sheet.burst(p.x,p.y,r,r*0.31,4),Color(1,1,0.89,opacity))

func _bubble(node, p: Vector2, r: float, alpha: float) -> void:
	if r<1 or alpha<=0:return
	node.draw_circle(p,r,Color(0.83,0.99,1.0,alpha*0.19),true,-1,true)
	node.draw_arc(p,r,0,TAU,20,Color(0.9,1,1,alpha*0.80),maxf(1.2,r*0.13),true)
	node.draw_arc(p,r*0.71,3.66,4.62,8,Color(1,1,1,alpha),maxf(1.2,r*0.22),true)

func _panel(node, rect: Rect2, top: Color, bottom: Color, corner: float) -> void:
	var p := sheet.box(rect.position.x,rect.position.y,rect.size.x,rect.size.y,corner).slice(0,-1)
	var colors := PackedColorArray()
	for v in p:colors.append(top.lerp(bottom,(v.y-rect.position.y)/rect.size.y))
	node.draw_polygon(p,colors)

func _pin(node, p: Vector2) -> void:
	node.draw_circle(p+Vector2(1,2),8,Color("#994f38"),true,-1,true)
	Pigment.dot(node,p,7,LEMON)
	node.draw_line(p-Vector2(3,2),p+Vector2(3,2),WOOD,2.6,true)

func _desk_back(node) -> void:
	node.plate(Rect2(217,108,803,480),Color("#eca864"),89,9,Color("#fff0bc"),4)
	node.plate(Rect2(228,118,781,459),Color("#fff9df"),82,3,Color("#c78555"),3)
	_panel(node,Rect2(235,124,767,446),Color("#fff9e2"),Color("#d7f3e8"),76)
	# 木板上的贝母扣、蜡痕和波纹都避开中央落笔区。
	for i in [-1,1]:
		_pin(node,Vector2(618+340*i,144))
		for j in 3:
			var x: float=618+i*(319+12*j)
			var y := 419+j*15
			_bubble(node,Vector2(x,y),6.0+2.2*j,0.75)
	for i in 3:
		node.draw_polyline(sheet.wave(435,536+8*i,368,4,3.0,i*0.38),Color(0.29,0.73,0.72,0.12),2.6,true)

func _tray(node) -> void:
	node.plate(Rect2(17,608,1246,95),Color("#e8a665"),48,7,Color("#ffebac"),4)
	_panel(node,Rect2(26,614,1228,79),Color("#ffe4aa"),Color("#f2c181"),39)

func _window(node, p: Vector2, r: float, opacity: float) -> void:
	node.draw_circle(p+Vector2(0,9),r+3,Color(0.07,0.21,0.31,0.21*opacity),true,-1,true)
	node.draw_circle(p,r,Color(0.96,1,0.95,opacity*0.76),true,-1,true)
	node.draw_arc(p,r,0,TAU,78,Color(1,0.94,0.78,opacity),9.0,true)
	node.draw_arc(p,r-8,0,TAU,78,Color(0.27,0.67,0.72,0.53*opacity),3.2,true)
	node.draw_arc(p,r-20,3.75,4.66,19,Color(1,1,1,opacity*0.88),8,true)
	node.draw_arc(p,r-18,0.33,0.94,16,Color(1,1,1,opacity*0.77),6,true)

func _carousel_back(node) -> void:
	node.draw_rect(Water.VIEW,Color("#03516938"))
	var center := Water.PICKER
	for i in 4:
		node.draw_colored_polygon(sheet.oval(center.x,center.y,354-10*i,246-8*i),Color("#fffbea45"))
	node.draw_arc(center+Vector2(0,202),315,3.64,5.78,80,Color("#fff4bd4d"),2.0,true)
	if g.page!="spin" and g.items.size()>1:
		for x in [203,1077]:
			_window(node,Vector2(x,366),127,0.88)
	if g.page=="spin":
		node.draw_colored_polygon(sheet.oval(640,558,292,41),Color("#f1bf7e"))
		node.draw_colored_polygon(sheet.oval(640,550,289,39),Color("#ffedbe"))

func _water_back(node) -> void:
	var site: int=g.water.place
	node.draw_rect(Water.VIEW,Reef.WASH[site])
	var t: float=g.water.clock
	for i in 6:
		var x := 60.0+i*234.0+11.0*sin(t*0.58+i)
		var half := 15.0+i*4
		var path := PackedVector2Array([Vector2(x-half,100),Vector2(x+half,100),Vector2(x+half+303,612),Vector2(x-half+123,612)])
		var beam := Color(1,1,0.86,0.13 if site!=3 else 0.08)
		node.draw_polygon(path,PackedColorArray([beam,beam,Color(beam,0),Color(beam,0)]))
	for i in 28:
		var x := 19.0+fposmod(153.5*i+25.0*sin(t*0.63+i),1242.0)
		var h := fposmod(37.8*i+t*(9.0+3*(i%5)),439.0)
		var p := Vector2(x,559.0-h)
		var a := smoothstep(0,48,h)*smoothstep(0,40,439-h)
		if i%4==0:_bubble(node,p,4+i%11,a*0.61)
		elif site==3:_shine(node,p,3+i%4,a*0.67)
		else:node.draw_circle(p,1.8+i%3,Color(1,1,0.95,a*0.56),true,-1,true)

func backdrop(node) -> void:
	if g==null:return
	match g.page:
		"studio":node.draw_rect(Water.VIEW,Color("#156e8b23"))
		"sea":_water_back(node)
		_:_carousel_back(node)

func _down(tag: String) -> bool:
	return g.hand.pressed==tag and not g.hand.slipped and _keys.has(tag) and _keys[tag].has_point(g.hand.finger)

func _cap(tag: String, color: Color, selected: bool = false) -> Rect2:
	var area: Rect2=_keys[tag]
	var down := _down(tag)
	if down:
		area.position.y+=3.7
		color=color.darkened(0.045)
	var outline := LEMON if selected else WHITE
	var r := minf(area.size.y*0.48,35.0)
	if selected:
		_round_panel(area.grow(3),DEEP,r+3,DEEP,0)
	plate(area,color,r,1.0 if down else 5.0,outline,4.0 if selected else 3.0)
	_round_panel(Rect2(area.position+Vector2(12,5),Vector2(area.size.x-24,area.size.y*0.26)),Color(1,1,1,0.12),17,Color.TRANSPARENT,0)
	return area

func _words(s: String, p: Vector2, size: int, c: Color, w: float) -> void:
	if c==WHITE:label(s,p+Vector2(0,2),size,Color("#69282d4f"),w)
	label(s,p,size,c,w)

func _wide(tag: String, words: String, pict: String, fill: Color = MILK,
		fg: Color = DEEP, color: Color = TEAL, point: int = 29, selected: bool = false, option: int = 0) -> void:
	var area := _cap(tag,fill,selected)
	var p := area.get_center()
	if pict.is_empty():
		_words(words,p,point,fg,area.size.x-20)
		return
	var icon_size := 29.0 if area.size.x<214 else 34.0
	var gap := 7.0 if area.size.x<218 else 13.0
	var body := minf(words.length()*point,area.size.x-2.0*icon_size-21.0-gap)
	_icon(pict,p-Vector2((body+gap)*0.5,0),icon_size,color,option)
	_words(words,p+Vector2(icon_size+gap*0.5,0),point,fg,body+4.0)
	if selected:
		var mark := area.position+Vector2(area.size.x-12,11)
		Pigment.dot(self,mark,14.5,TEAL)
		_icon("check",mark,12.2,WHITE)

func _tool(tag: String, words: String, pict: String, c: Color, on: bool, option: int = 0) -> void:
	var area := _cap(tag,SOFT if on else MILK,on)
	var p := area.get_center()
	_icon(pict,p-Vector2(0,13),24.5,c,option)
	label(words,p+Vector2(0,21),24,DEEP,area.size.x-10)
	if on:
		Pigment.dot(self,p+Vector2(34,-26),10.5,TEAL)
		_icon("check",p+Vector2(34,-26),9.7,WHITE)

func _badge(tag: String, icon: String, fg: Color = TEAL) -> void:
	var area: Rect2=_keys[tag]
	var p := area.get_center()+Vector2(0,3 if _down(tag) else 0)
	Pigment.dot(self,p,29.5,Color("#c8eee1") if _down(tag) else LIGHT)
	draw_arc(p,30,0,TAU,30,WHITE,3.5,true)
	_icon(icon,p,23,fg)

func _palette() -> void:
	var pen=g.sketch
	for i in Pigment.PALETTE.size():
		var tag := "color/"+str(i)
		var area: Rect2=_keys[tag]
		var p := area.get_center()
		var on: bool=pen.data.coat==i if pen.painting_base else pen.hue==i and pen.tool!=3
		var c: Color=Pigment.PALETTE[i]
		if _down(tag):p.y+=4
		elif on:p.y-=5
		draw_circle(p+Vector2(0,3),39.5,Color("#99523c"),true,-1,true)
		draw_circle(p,39.5,DEEP if on else Color("#fff9e4"),true,-1,true)
		if on:draw_circle(p,35,LEMON,true,-1,true)
		Pigment.dot(self,p,31.0 if on else 32.0,c)
		if on:
			var contrast := DEEP if c.get_luminance()>0.51 else WHITE
			_icon("check",p+Vector2(1,1),18.0,contrast)

func _mirror() -> void:
	var pen=g.sketch
	var id: int=pen.data.kind
	if not pen.mirror and not (g.guide_active() and g.demo.both):return
	if id!=_axis_id:
		_axis_id=id
		_guide_axis=PackedVector2Array()
		for j in range(-345,346,22):
			var q := Vector2(j,Friends.CENTER_LINE[id]) if Friends.HORIZONTAL[id] else Vector2(0,j)
			if pen.pattern.covers(q):_guide_axis.append(Water.BOARD+q)
	for point in _guide_axis:
		draw_circle(point,3.4,Color("#25505c7d"),true,-1,true)
		draw_circle(point,2.0,Color("#fffceded"),true,-1,true)

func _paint_help() -> void:
	var pen=g.sketch
	_mirror()
	if not pen.live.is_empty():
		var p: Vector2=Water.BOARD+pen.live.path[-1]
		var r: float=pen.live.radius
		var c: Color=WHITE if pen.tool==3 else Pigment.PALETTE[pen.hue]
		draw_arc(p,r+3.5,0,TAU,26,Color(DEEP,0.73),3.2,true)
		draw_arc(p,r+2,0,TAU,26,WHITE,2,true)
		draw_circle(p+Vector2(0,-r-15),6.5,c,true,-1,true)
		return
	if not g.guide_active():return
	var steps=g.demo
	var time: float=g.sample_age
	var current := Vector2.INF
	for op in steps.paths:
		if time<op.start and g.hub.motion:continue
		var pts: PackedVector2Array=Guide.trace(op,time) if g.hub.motion else op.points
		if pts.is_empty():continue
		current=Water.BOARD+pts[-1]
		for side in 2 if steps.both else 1:
			var path := PackedVector2Array()
			for q in pts:path.append(Water.BOARD+(Friends.reflect(steps.id,q) if side==1 else q))
			var tip: Color=Pigment.PALETTE[steps.hue]
			Pigment.stroke(self,path,Color(DEEP,0.28),2*op.r+6.0)
			Pigment.stroke(self,path,Color(WHITE,0.66),2*op.r+3.0)
			Pigment.stroke(self,path,Color(tip,0.64),op.r*1.72)
	if current.is_finite():
		draw_arc(current,21,0,TAU,24,Color(1,1,1,0.86),3.5,true)
		_icon("guide_mark",current+Vector2(13,26),32.0,TEAL)

func _studio_left() -> void:
	var pen=g.sketch
	var guided: bool=g.book.meta.teaching
	_wide("change","换伙伴","change")
	_wide("teaching","跟着画" if guided else "自己画","teaching",SOFT if guided else MILK,DEEP,TEAL,28,guided,1 if guided else 0)
	_wide("spin","转着看","spin")
	_tool("undo","撤销","undo",TEAL if not pen.past.is_empty() else Color("#839b97"),false)
	_tool("redo","重做","redo",TEAL if not pen.future.is_empty() else Color("#839b97"),false)
	_wide("sea","看海湾","sea",SOFT)

func _studio_right() -> void:
	var pen=g.sketch
	var c: Color=Pigment.PALETTE[pen.hue]
	for i in 4:_tool("tool/"+str(i),TOOL_NAME[i],"tool",c,not pen.painting_base and pen.tool==i,i)
	_tool("mirror","对称","mirror",TEAL,pen.mirror)
	_tool("ground","底色","glaze",Pigment.PALETTE[pen.data.coat],pen.painting_base)
	for i in 3:
		var key := "width/"+str(i)
		var area := _cap(key,SOFT if pen.width==i else MILK,pen.width==i)
		var p := area.get_center()
		draw_circle(p,12.5+8*i,Color("#d1d4bc"),true,-1,true)
		_icon("dot",p,31,TEAL if pen.tool==3 else c,i)
	_wide("send","去游泳","send",ROSE,WHITE,WHITE,35)

func _studio_caption() -> void:
	var pen=g.sketch
	if g.book.meta.teaching:
		_badge("step_back","prev")
		_badge("step_next","next")
	var bottom := Vector2(624,564)
	var title: String=Lines.COLOR[pen.data.coat if pen.painting_base else pen.hue].trim_suffix("。")
	if pen.painting_base:title="选一种底色"
	elif pen.tool==3:title="橡皮"
	elif pen.tool==1:title="彩虹笔"
	else:title+="  ·  "+["细笔","中笔","粗笔"][pen.width]
	if pen.mirror:title+="  ·  对称"
	_round_panel(Rect2(bottom-Vector2(194,18),Vector2(388,36)),Color("#fffbedc7"),18,Color.TRANSPARENT,0)
	label(title,bottom,24,DEEP,365)

func _slider() -> void:
	var track := Layout.RACK
	var p := track.get_center()
	var count: int=g.items.size()
	var ratio := float(g.current_index)/maxi(1,count-1)
	plate(Rect2(track.position+Vector2(0,7),track.size-Vector2(0,14)),Color("#fff8dfed"),31,4,WHITE,3)
	var start := Vector2(track.position.x+37,p.y)
	var stop := Vector2(track.end.x-171,p.y)
	draw_line(start,stop,Color("#b9dcd2"),12,true)
	for i in mini(count,17):
		var q := start.lerp(stop,i/float(mini(count,17)-1))
		draw_circle(q,4.3,BLUE,true,-1,true)
	Pigment.dot(self,start.lerp(stop,ratio),17.0,ORANGE)
	label("%d / %d"%[g.current_index+1,count],p+Vector2(248,0),26,DEEP,141)

func _carousel() -> void:
	var making: bool=g.page=="choice"
	_wide("close","返回" if making else "回海湾","prev")
	if not making:
		_wide("bottle","看画册" if g.bottled else "漂流瓶","album" if g.bottled else "bottle",
			SOFT if g.bottled else MILK,DEEP,TEAL,29,g.bottled)
	if g.items.is_empty():
		var pos := Water.PICKER
		_icon("bottle" if g.bottled else "new",pos-Vector2(0,32),83)
		plate(Rect2(412,422,456,69),MILK,32,4)
		label("瓶子里还没有画" if g.bottled else "画册等你添第一幅画",Vector2(640,456),30,DEEP,430)
		if not g.bottled:_wide("new","画新伙伴","new",ROSE,WHITE,WHITE,33)
		return
	if g.items.size()>1:
		for j in 2:
			var key := "before" if j==0 else "after"
			var p := Vector2(203+874*j,492)
			if _down(key):p.y+=4
			Pigment.dot(self,p,35,TEAL)
			draw_arc(p,35,0,TAU,30,WHITE,3.5,true)
			_icon("prev" if j==0 else "next",p,25,WHITE)
	if _keys.has("seek"):_slider()
	else:
		var text := "%d / %d"%[g.current_index+1,g.items.size()]
		var r := Rect2(441,118,398,62)
		plate(r,MILK,31,4,WHITE,3)
		label(Lines.NAMES[g.viewer.kind],r.get_center()-Vector2(54,0),32,DEEP,210)
		label(text,r.get_center()+Vector2(116,0),26,TEAL,114)
	var base := Vector2(640,558)
	if making:
		_wide("pick","画"+Lines.NAMES[g.viewer.kind],"paint",ROSE,WHITE,Sheet.BLUE,36)
		for i in g.items.size():
			var p := base+Vector2(25*i-112.5,0)
			draw_circle(p,9.5,WHITE,true,-1,true)
			Pigment.dot(self,p,8 if i==g.current_index else 5,ORANGE if i==g.current_index else PALE)
	else:
		var status: String="漂流瓶里的画" if g.bottled else ("已经入海" if g.published_view else "还可以接着画")
		if _keys.has("seek"):status=Lines.NAMES[g.viewer.kind]+"  ·  "+status
		plate(Rect2(base-Vector2(201,24),Vector2(402,48)),MILK,24,3,WHITE,2)
		label(status,base,26,DEEP,375)
		if g.bottled:_wide("recover","找回这幅画","recover",TEAL,WHITE,WHITE,33)
		else:
			_wide("put","收起来","bottle",MILK,DEEP,TEAL,29)
			_wide("copy","画副本","copy",WARM,DEEP,TEAL,31)
			_wide("edit","接着画","paint",SOFT,DEEP,ROSE,32)
			_wide("call","去游泳","send",ROSE,WHITE,WHITE,34)

func _spin() -> void:
	_wide("resume","接着画","paint",MILK,DEEP,ROSE,31)
	_wide("half","转半圈","half",SOFT,DEEP,TEAL,32)
	_wide("send","去游泳","send",ROSE,WHITE,WHITE,34)
	for side in [-1,1]:
		var p := Vector2(640+side*410,365)
		draw_arc(p,41,0,TAU,32,Color("#fffad898"),3,true)
		_icon("prev" if side<0 else "next",p,31,WHITE)

func _trail(path: PackedVector2Array, alpha: float, color: Color) -> void:
	if path.is_empty() or alpha<=0.0:return
	if path.size()>1:
		draw_polyline(path,Color(DEEP,alpha*0.22),13,true)
		draw_polyline(path,Color(WHITE,alpha*0.92),9.4,true)
		draw_polyline(path,Color(color,alpha*0.85),5.2,true)
	var space := 0.0
	var prev := path[0]
	for p in path:
		space+=p.distance_to(prev)
		if space>=41:
			_bubble(self,p,5.3,alpha)
			space=0
		prev=p
	draw_circle(path[-1],13,Color(WHITE,alpha*0.77),true,-1,true)
	draw_circle(path[-1],9.4,Color(color,alpha),true,-1,true)

func _water_help() -> void:
	var water=g.water
	if water.mode=="route":
		if not water.pending.is_empty():_trail(water.pending,0.90,GOLD)
		elif not water.trail.is_empty():_trail(water.trail,0.82 if water.flow else water.fade,GOLD)
	elif water.mode=="pair":
		if water.members.has(water.first):
			var actor: Dictionary=water.members[water.first]
			var p: Vector2=water.position(actor)
			var r := float(water.factor(actor))*282.0
			draw_arc(p,r,0,TAU,42,Color("#ffef9bd3"),4.2,true)
			draw_colored_polygon(sheet.heart(p.x,p.y-r,16),ROSE)
		if water.dragging:_trail(water.pending,0.76,ROSE)
	elif not water.pending.is_empty():_trail(water.pending,0.63,ROSE)
	for crumb in water.food:
		var p: Vector2=crumb.at
		draw_circle(p,17,Color("#fffbe2bb"),true,-1,true)
		Pigment.dot(self,p,12.4,Pigment.SWATCH[crumb.tone])
		_bubble(self,p,18.2,0.95)
	var gift: Vector2=Water.GIFT
	var score: int=g.book.meta.pearls[water.place]
	for i in 3:
		var p := gift+Vector2(40*(i-1),-82+8*absi(i-1))
		var active: bool=(score&(1<<i))!=0
		draw_circle(p,13,Color("#28607595"),true,-1,true)
		Pigment.dot(self,p,11 if active else 8,LEMON if active else Color("#9ddfdf"))
		if active:_shine(self,p+Vector2(6,-8),7,0.94)
	if score==7:
		var factor: float=sin(water.clock*2.1)*0.25+0.68
		_shine(self,gift+Vector2(78,-38),17,factor)
		_shine(self,gift-Vector2(81,22),12,factor)

func _place() -> void:
	var site: int=g.water.place
	_wide("place",Lines.PLACES[site],PLACE_ICON[site],MILK,DEEP,TEAL,30)
	_icon("next",Vector2(270,153),13,TEAL)

func _album() -> void:
	_wide("album","我的画","album",MILK,DEEP,TEAL,30)
	var n: int=g.total_works
	if n>0:
		var p := Vector2(1237,132)
		Pigment.dot(self,p,20,ROSE)
		label(str(n),p,19,WHITE,33)

func _modes() -> void:
	var water=g.water
	var site: int=water.place
	for i in 3:
		var tag: String=Layout.ACTIVE[i]
		var active: bool=water.mode==tag
		_wide(tag,ACTION_NAME[i],tag,SOFT if active else MILK,DEEP,TEAL,31,active)
		if g.book.meta.pearls[site]&(1<<i):
			Pigment.dot(self,_keys[tag].position+Vector2(18,15),10.0,GOLD)
	_wide("new","画新伙伴","new",ROSE,WHITE,WHITE,32)

func _empty_bay() -> void:
	if g.water.crew.is_empty():
		var p := Vector2(640,325)
		_bubble(self,p,102,0.79)
		_icon("new",p,68,BLUE)
		plate(Rect2(426,454,428,70),MILK,35,5)
		label("画个小伙伴来游泳吧",Vector2(640,489),30,DEEP,398)

func _effects() -> void:
	for e in g.effects:
		var p: Vector2=e.at
		var u: float=e.age/e.life
		var a := 1.0-clampf(u,0,1)
		var rise := 74*u
		if e.kind in ["met","eat"]:
			var r := (22.0 if e.kind=="met" else 14.0)*(1.0+0.19*sin(PI*u))
			if p.y-rise<125:rise=maxf(0,p.y-125)
			draw_colored_polygon(sheet.heart(p.x,p.y-rise,r+3),Color(WHITE,a))
			draw_colored_polygon(sheet.heart(p.x,p.y-rise,r),Color(ROSE,a))
		elif e.kind=="reveal":
			for i in 8:
				var q := p+Vector2.from_angle(TAU*i/8.0)*(42+103*u)-Vector2(0,rise*0.67)
				q=q.clamp(Vector2(21,128),Vector2(1259,591))
				match g.water.place:
					0:
						for k in 5:
							draw_circle(q+Vector2.from_angle(k*TAU/5)*6,4.8,Color(ROSE,a))
						draw_circle(q,4.5,Color(LEMON,a))
					1:draw_colored_polygon(sheet.drop(q.x,q.y,14,29,i*45),Color(Sheet.LIME,a))
					2:_bubble(self,q,14,a)
					3:_shine(self,q,19,a)
		else:
			draw_arc(p,18+67*u,0,TAU,44,Color(1,1,1,0.74*a),3.2,true)
			for i in 5:
				var q := p+Vector2.from_angle(TAU*i/5)*(12+68*u)-Vector2(0,rise*0.44)
				if q.y>117:_bubble(self,q,5+4*i/3.0,a)

func _pointer() -> void:
	if g.cue.is_empty() or g.cue_age<=0:return
	if g.cue.ends_with("_here"):
		_demonstrate()
		return
	if not _keys.has(g.cue):return
	var rect: Rect2=_keys[g.cue]
	var r := minf(39.0,rect.size.y*0.49)
	var lift: float=4.5*sin(g.cue_age*5.7) if g.hub.motion else 0.0
	var center := rect.get_center()
	draw_arc(center,r,0,TAU,28,Color("#fff165de"),4.0,true)
	var p := (center+Vector2(r*0.62,40+lift)).clamp(Vector2(36,139),Vector2(1244,673))
	_icon("guide_mark",p,31,DEEP)

func _demonstrate() -> void:
	# 提示手势只在前景移动，不触发点击，不写入水路和作品。
	var t := clampf((2.75-float(g.cue_age))/1.94,0.0,1.0) if g.hub.motion else 1.0
	var tip := Water.BOARD
	var path := PackedVector2Array()
	match g.cue:
		"swim_here","feed_here":
			var route := sheet.wave(441,328,368,54,1.12)
			if g.cue=="swim_here":
				match g.water.place:
					0:route=sheet.curve([399,391,508,302,661,404,752,272,859,355])
					1:route=sheet.curve([608,481,672,393,599,294,651,215])
					3:route=sheet.arc(636,360,135,105,-75,284)
			path=route.slice(0,1+floori((route.size()-1)*t))
		"turn_here":path=sheet.arc(640,337,244,149,25,25+127*t)
		"slide_here":path=PackedVector2Array([Vector2(800,386),Vector2(800-320*t,386)])
		"pair_here":
			var first: int=g.water.first
			var points := []
			for row in g.water.crew:
				if row.id!=first:points.append(g.water.position(row))
			if not points.is_empty():tip=points[0 if t<0.54 or first>=0 or points.size()==1 else 1]
		"pen_here":tip=Water.BOARD+Vector2(5,0)
	if not path.is_empty():
		_trail(path,0.68,LEMON)
		tip=path[-1]
	draw_arc(tip,22,0,TAU,24,WHITE,3.5,true)
	_icon("guide_mark",tip+Vector2(14,24),35,TEAL)

func _dialog() -> void:
	draw_rect(Water.VIEW,Color("#1533538f"))
	plate(Rect2(184,154,912,487),MILK,60,8,WHITE,5)
	var holding: bool=g.modal=="store"
	_icon("bottle" if holding else "retry",Vector2(640,248),72,TEAL)
	var headline := "把画收进漂流瓶？" if holding else "这次还没存好"
	var help := "随时可以从漂流瓶里找回来" if holding else "请大人帮忙留出一些空间，再试一次"
	if not holding and g.problem in ["blocked","protected"]:
		headline="原来的画需要保护"
		help="这幅画暂时打不开，原文件已保留"
	if not holding and g.problem=="full":
		headline="画册装满啦"
		help="收起来的画也会留着，还能继续改以前的画"
	label(headline,Vector2(640,351),41,DEEP,800)
	label(help,Vector2(640,417),29,ink,820)
	_wide("cancel","先不收" if holding else "继续玩","prev",SOFT,DEEP,TEAL,32)
	if holding:
		_wide("hold","松手收好" if g.hand.held>=Layout.HOLD and not g.hand.slipped else "按住收起来","bottle",WARM,ink,TEAL,30)
		var fraction: float=minf(1.0,g.hand.held/Layout.HOLD) if _down("hold") else 0.0
		draw_line(Vector2(675,609),Vector2(969,609),Color("#c7e9dc"),9,true)
		if fraction>0.001:draw_line(Vector2(675,609),Vector2(675+294*fraction,609),TEAL,9,true)
	else:_wide("retry",g.retry_title(),"retry",TEAL,WHITE,WHITE,32)

func _draw() -> void:
	if g==null or g.closing:return
	match role:
		"back":backdrop(self)
		"paper":_desk_back(self)
		"help":
			if g.page=="studio":_paint_help()
			elif g.page=="sea":_water_help()
		"left":
			if g.page=="studio":_studio_left()
			else:_place()
		"right":
			if g.page=="studio":_studio_right()
			else:_album()
		"bottom":
			if g.page=="studio":
				_tray(self)
				_palette()
			else:_modes()
		"caption":
			match g.page:
				"studio":_studio_caption()
				"choice","album":_carousel()
				"spin":_spin()
				"sea":_empty_bay()
		"feedback":
			_effects()
			if not g.modal.is_empty():_dialog()
			_pointer()
