extends "res://common/surface.gd"
## 操作层只读会话。陶器和陶轮由独立三维节点绘制，前后两层在此提供托台与触摸引导。
const Lines = preload("res://paint/outing/lines.gd")
const Layout = preload("res://paint/outing/layout.gd")
const Clay = preload("res://paint/outing/clay.gd")
const Vessel = preload("res://paint/outing/vessel.gd")
const Glyph = preload("res://paint/outing/glyph.gd")
const Pattern = preload("res://paint/outing/patterns.gd")
const Pigment = preload("res://paint/pigment.gd")
const PALETTE := Pigment.PALETTE
const ORANGE := Color("#ed8651")
const HONEY := Color("#f8b447")
const LEMON := Color("#ffdf7a")
const TEAL := Color("#209e9a")
const MINT := Color("#bcf0d8")
const BLUE := Color("#4488c6")
const LILAC := Color("#baa9ef")
const PLUM := Color("#8259ac")
const RED := Color("#e95e4c")
const BRICK := Color("#b84d37")
const WARM := Color("#fffae8")
const TOAST := Color("#f9dbb4")
const LIGHT := Color("#fff1cb")
const MILK := Color("#fffdf4")
const BROWN := Color("#92573f")
const WHITE := Color.WHITE
const LAYER_COLORS := [ORANGE,TEAL,BLUE,PLUM]
const DIM := Color("#532b3675")
var symbols := {}
var shapes := {}
var sheet := Glyph.new()
var forms := []
var modal_buttons := {}
var buttons := {}
var g

func _ready() -> void:
	g=get_parent()
	for i in Lines.FORMS.size():forms.append(Clay.form(i))

func _oval(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	var key := Vector4(x,y,w,h)
	if not shapes.has(key):
		if shapes.size()>=130:shapes.clear()
		shapes[key]=sheet.oval(x,y,w,h).slice(0,-1)
	return shapes[key]

func backdrop(owner_game) -> void:
	# 从父画布绘制，保证托台在真实立体作品的后方。
	var n = owner_game
	n.draw_rect(Rect2(0,96,1280,624),Color("#75453216"))
	if n.page=="shelf":
		n.plate(Rect2(24,100,1232,601),Color("#fff1d2f5"),44,5,WHITE,4)
		for row in 2:
			var y := 378+row*221
			n.plate(Rect2(93,y,1094,21),Color("#e9ad76"),11,5,Color("#ffe8b9"),3)
			n.draw_line(Vector2(135,y+14),Vector2(1140,y+14),Color("#b46d5150"),3)
		for i in Layout.SLOT_COUNT:
			var box := Layout.card(i)
			var mid := box.get_center()
			var fill := Color("#fffaed86")
			if i<n.items.size():fill=Color("#fffbee" if n.items[i].get("fired",false) else "#f2f9eb")
			n.plate(box.grow(-3),fill,31,0,Color("#f7d9ab"),2.0)
			if i<n.items.size():
				n.draw_colored_polygon(_oval(mid.x,box.position.y+151,93,18),Color("#6b3d2a21"))
		return
	for i in 5:
		n.draw_colored_polygon(_oval(640,361,376-14*i,259-10*i),Color("#fffade27"))
	var base := Vector2(640,569)
	if n.top:base.y=514
	if not n.top:
		n.plate(Rect2(285,540,710,59),Color("#eeaa6a"),30,8,Color("#ffdc9b"),4)
		n.plate(Rect2(295,527,690,53),Color("#ffdf9f"),27,5,Color("#fff0c2"),3)
		for s in [-1,1]:
			for i in 3:
				n.draw_circle(Vector2(640+s*(293+11*i),585),3.0,Color("#c58050"))
	n.draw_colored_polygon(_oval(base.x,base.y,246 if not n.top else 207,42 if not n.top else 73),Color("#682f2e2c"))
	n.draw_colored_polygon(_oval(base.x,base.y,208 if not n.top else 168,38 if not n.top else 54),Color("#4c2a241d"))

func icon(name: String, p: Vector2, r: float = 27, color: Color = TEAL, choice: int = 0) -> void:
	var key := [name,color.to_rgba32(),choice]
	if not symbols.has(key):
		if symbols.size()>=186:symbols.clear()
		symbols[key]=Pattern.new().make(choice,color) if name=="motif" else Glyph.new().build(name,color,choice)
	if name=="motif" and color.get_luminance()>0.75:
		draw_circle(p,r+1.7,Color("#77668d"),true,-1,true)
	draw_set_transform(p,0.0,Vector2.ONE*r/31.0)
	Pigment.plot(self,symbols[key])
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _down(key: String) -> bool:
	return g.pressed==key and (g.modal.is_empty() or modal_buttons.has(key))

func _cap(key: String, fill: Color = WARM, outline: Color = WHITE, width: float = 3.0, roundness: float = 27.0) -> Rect2:
	var r: Rect2 = modal_buttons[key] if modal_buttons.has(key) else buttons[key]
	var down := _down(key)
	if down:
		r.position.y+=4.0
		fill=fill.darkened(0.06)
	plate(r,fill,roundness,1.5 if down else 5.0,outline,width)
	return r

func _text(text: String, p: Vector2, point: int, color: Color, width: float) -> void:
	if color==WHITE:label(text,p+Vector2(0,2.1),point,Color("#73352550"),width)
	label(text,p,point,color,width)

func _button(key: String, text: String, image: String, fill: Color = WARM, fg: Color = ink,
		tint: Color = TEAL, font_size: int = 26, selected: bool = false, choice: int = 0) -> void:
	var r := _cap(key,fill,LEMON if selected else WHITE,4.5 if selected else 3.0,35)
	var mid := r.get_center()
	if text.is_empty():
		icon(image,mid,minf(r.size.y,r.size.x)*0.39,tint,choice)
		return
	if image.is_empty():
		_text(text,mid,font_size,fg,r.size.x-25)
		return
	var h := minf(29.0,r.size.y*0.365)
	var width := minf(text.length()*font_size*1.0,r.size.x-h*2.0-24.0)
	var x := mid.x-width*0.5-5
	var symbol_pos := Vector2(x,mid.y)
	if fg==WHITE:
		draw_circle(symbol_pos,h+0.5,Color("#fff6df"),true,-1,true)
		h*=0.82
	icon(image,symbol_pos,h,tint,choice)
	_text(text,mid+Vector2(h+6,0),font_size,fg,width)

func _chip(key: String, name: String, image: String, tint: Color, choice: int, selected: bool = false) -> void:
	var r := _cap(key,LIGHT if selected else WARM,TEAL if selected else WHITE,4 if selected else 2.5,25)
	var c := r.get_center()
	icon(image,c-Vector2(0,12),minf(r.size.x*0.38,r.size.y*0.313),tint,choice)
	label(name,c+Vector2(0,r.size.y*0.294),20,ink,r.size.x-9)
	if selected:
		var tick := r.position+Vector2(r.size.x-11,11)
		Pigment.dot(self,tick,11,TEAL,false)
		icon("check",tick,10,WHITE)

func _swatch(i: int, box: Rect2, large: bool, selected: bool) -> void:
	var c := box.get_center()
	var radius := 38 if large else 22
	if _down("color/"+str(i)):radius-=3
	if selected:
		draw_circle(c,radius+6.5,TEAL,true,-1,true)
		draw_circle(c,radius+4.0,WHITE,true,-1,true)
	else:draw_circle(c,radius+2.7,Color("#e5c696"),true,-1,true)
	Pigment.dot(self,c,radius,PALETTE[i])
	if selected:icon("check",c,0.70*radius,ink if PALETTE[i].get_luminance()>0.57 else WHITE)

func _studio() -> void:
	var c = g.clay
	var order: Array = g.order
	var sample := _cap("sample",Color("#fff4c6"),WHITE,3.5,32)
	var y := sample.get_center().y
	plate(Rect2(32,y-43,72,86),PALETTE[order[5]].lightened(0.35),25,2,WHITE,2)
	icon("motif",Vector2(68,y),30,PALETTE[order[7]],order[6])
	label(order[1],Vector2(165,y-17),28,ink,116)
	icon("idea",Vector2(131,y+20),17,HONEY)
	label("灵感卡",Vector2(183,y+20),20,BROWN,71)
	for i in 4:
		var k: String=Layout.LAYERS[i]
		var on: bool=c.layer==k
		var fill: Color=LAYER_COLORS[i]
		var names := ["捏一捏","上釉色","画花纹","盖印章"]
		_button(k,names[i],k,fill if on else WARM,WHITE if on else ink,fill,29,on)
	_button("shelf","我的展台","shelf",LIGHT,ink,TEAL,26)
	_button("undo","","undo",WARM,ink,TEAL if not c.past.is_empty() else TOAST)
	_button("redo","","redo",WARM,ink,TEAL if not c.future.is_empty() else TOAST)
	_turn_buttons()
	_button("kiln","去烧制","fire",RED,WHITE,ORANGE,32)
	if c.full():
		var pulse := (0.65+0.35*sin(g.clock*4.2)) if g.hub.motion else 0.9
		for key in ["kiln","undo"]:
			if buttons.has(key):
				var glow_box: Rect2 = buttons[key]
				plate(glow_box.grow(3.5),Color.TRANSPARENT,38,0,Color(LEMON,pulse),4.5)
				plate(glow_box.grow(6.0),Color.TRANSPARENT,40,0,Color(HONEY,pulse*0.75),2.5)
	if buttons.has("rescue"):_button("rescue","重试保存","retry",RED,WHITE,BRICK,21)
	plate(Rect2(1035,106,231,509),Color("#ffefcfed"),35,3,Color("#fffde8"),3)
	match c.layer:
		"shape":
			label("从这里开始",Vector2(1151,129),23,BROWN,183)
			for i in 8:
				_chip("form/"+str(i),Lines.FORMS[i],"form",Color("#e9986c"),i,c.active_body()==forms[i])
			_button("soften","抹一抹","soften",WARM,ink,BLUE)
			_button("new","新泥巴","new",WARM,ink,ORANGE)
			_shape_guides()
		"glaze":
			label("选一选底色",Vector2(1151,129),23,BROWN,183)
			for i in 12:_swatch(i,buttons["color/"+str(i)],false,c.data.glaze==PALETTE[i])
			_button("finish",Lines.FINISH[c.data.finish],"finish",WARM,ink,c.data.glaze,25,false,c.data.finish)
			_button("blend","调颜色","blend",WARM)
		"paint","stamp":
			if c.layer=="paint":
				label("选一支笔",Vector2(1151,129),23,BROWN,175)
				for i in 4:_chip("brush/"+str(i),Lines.BRUSH[i],"brush",c.selected,i,c.brush==i)
			else:
				var box := _cap("motifs",WARM)
				var mid := box.get_center()
				icon("motif",mid+Vector2(-44,-9),44,c.selected,c.motif)
				label(Lines.MOTIFS[c.motif],mid+Vector2(44,-21),25,ink,90)
				label("换一个",mid+Vector2(37,21),21,TEAL,70)
				icon("next",mid+Vector2(78,20),14,TEAL)
				for i in 3:
					var active: bool=c.copies==Vessel.COPIES[i]
					var pos := _cap("copies/"+str(i),LIGHT if active else WARM,TEAL if active else WHITE,3.5,24).get_center()
					_copies(pos-Vector2(0,11),Vessel.COPIES[i],c.selected)
					label(["一个","两面","一圈"][i],pos+Vector2(0,24),19,ink,57)
			label("大小",Vector2(1150,390),23,BROWN,100)
			for i in 3:
				var on: bool=c.pen_size==i
				var key := "size/"+str(i)
				var p := _cap(key,LIGHT if on else WARM,TEAL if on else WHITE,3.5,24).get_center()
				if c.layer=="stamp":icon("motif",p,[11,17,26][i],c.selected,c.motif)
				else:
					var radius: float=[6.5,12.0,21.5][i]
					draw_circle(p,radius+1.6,Color("#d3a171"),true,-1,true)
					Pigment.dot(self,p,radius,c.selected if c.brush!=Vessel.ERASER else Color("#efa9ba"))
			_button("colors","换颜色","colors",WARM,ink,c.selected,26)
			_button("blend","调颜色","blend",WARM,ink,ORANGE,26)
			if not c.live.is_empty():_cursor(c)
	_arrow_pair()
	if demo_visible():_demonstrate(c)

func _turn_buttons() -> void:
	_button("half","转半圈","half",WARM,ink,TEAL,24)
	_button("spin","停一停" if g.spinning else "转起来","pause" if g.spinning else "spin",TEAL if g.spinning else WARM,
		WHITE if g.spinning else ink,TEAL,24,g.spinning)

func _copies(p: Vector2, count: int, c: Color) -> void:
	if c.get_luminance()>0.75:draw_circle(p,26,Color("#77668d"),true,-1,true)
	if count==1:
		Pigment.dot(self,p,12,c)
		return
	draw_arc(p,17,0,TAU,24,HONEY,2.3,true)
	for i in count:Pigment.dot(self,p+Vector2.from_angle(i*TAU/count)*17,7.4 if count==2 else 5.1,c)

func _shape_guides() -> void:
	var profile: Dictionary=g.clay.active_body()
	var active: bool=g.pressed=="surface"
	for s in [-1,1]:
		for t in [0.1,0.52,1.0]:
			var p := Clay.edge(profile,t,s)
			var on: bool=active and absf(g.clay.location-t)<0.13 and g.clay.drag_mode=="waist"
			draw_circle(p,13.0 if on else 10.0,WHITE,true,-1,true)
			Pigment.dot(self,p,9.0 if on else 6.9,TEAL if on else HONEY)
	var at := Layout.GAUGE.get_center().x
	var top: float=Clay.BASE-Clay.COS*profile.h
	plate(Rect2(at-33,149,66,302),Color("#fff7dfd9"),32,3,WHITE,3)
	for j in 11:
		var y := 184+j*20
		draw_line(Vector2(at-13 if j%2==0 else at-9,y),Vector2(at+12,y),Color("#d2a678"),3,true)
	Pigment.stroke(self,PackedVector2Array([Vector2(at,181),Vector2(at,392)]),Color("#d7ad88"),5)
	for dy in [-1,1]:
		var p := Vector2(at,165 if dy==-1 else 424)
		Pigment.stroke(self,PackedVector2Array([p+Vector2(-11,-dy*5),p+Vector2(0,dy*6),p+Vector2(11,-dy*5)]),TEAL,5.5)
	draw_line(Vector2(at-25,top),Vector2(at+25,top),WHITE,9,true)
	Pigment.dot(self,Vector2(at,top),18,TEAL)
	for dx in [-6,0,6]:draw_circle(Vector2(at+dx,top+2),1.9,WHITE)
	if active and g.clay.drag_mode in ["gauge","height"]:
		draw_dashed_line(Clay.edge(profile,1,1)+Vector2(15,0),Vector2(at-32,top),Color("#fffaf2e8"),3,7,true,true)

func _arrow_pair() -> void:
	for s in [-1,1]:
		var p := Vector2(640+s*267,574)
		draw_circle(p,24,Color("#fffcdfdb"),true,-1,true)
		icon("prev" if s<0 else "next",p,20,BROWN)

func _cursor(c) -> void:
	var p := g.finger as Vector2
	if not Layout.STAGE.has_point(p):return
	var marker: Color=c.selected
	if c.live.kind==Vessel.ERASER:marker=Color("#fba5c1")
	draw_arc(p,20,0,TAU,32,Color("#fffdf6b0"),2.1,true)
	var offset := Vector2(-34,-43) if p.x>650 else Vector2(34,-43)
	var tip := p+offset
	if tip.y<130:tip.y=p.y+43
	Pigment.dot(self,tip,17,WHITE,false)
	Pigment.dot(self,tip,13,marker)

func demo_visible() -> bool:
	if g==null or g.page!="studio" or not g.pressed.is_empty() or not g.modal.is_empty():return false
	return (g.idle>=10.0 and g.idle<13.0) if g.hub.motion else g.idle>=10.0

func demo_target(c) -> Dictionary:
	var front_u := fposmod(0.5-c.turn/TAU,1.0)
	var center := Clay.map_uv(c.data.body,Vector2(front_u,0.5),c.turn)
	match c.layer:
		"shape":
			var waist := Clay.edge(c.data.body,0.52,1.0)
			return {"layer":"shape","kind":"drag","from":waist,"to":waist+Vector2(58.0,0.0)}
		"glaze":
			var choice := 1
			for i in PALETTE.size():
				if not c.data.glaze.is_equal_approx(PALETTE[i]):
					choice=i
					break
			var key := "color/"+str(choice)
			var box: Rect2 = buttons.get(key,Layout.page(g).get(key,Rect2(1054,154,92,60)))
			return {"layer":"glaze","kind":"tap","key":key,"at":box.get_center()}
		"paint":
			var span := minf(48.0,Clay.radius(c.data.body,0.5)*0.55)
			return {"layer":"paint","kind":"arc","from":center+Vector2(-span,6.0),"mid":center+Vector2(0.0,-14.0),"to":center+Vector2(span,6.0)}
		_:
			return {"layer":"stamp","kind":"tap","at":center}

func _demonstrate(c) -> void:
	var t := clampf((g.idle-10.0)/2.98,0.0,1.0)
	var phase := sin(PI*t) if g.hub.motion else 0.65
	var spec := demo_target(c)
	match spec.kind:
		"drag":
			var p: Vector2 = spec.from
			var q: Vector2 = p.lerp(spec.to,phase)
			Pigment.stroke(self,PackedVector2Array([p,q+Vector2(0.5,0)]),Color("#fff3acb3"),9.5)
			icon("hand",q+Vector2(10,25),28,ORANGE)
		"arc":
			var a: Vector2 = spec.from
			var m: Vector2 = spec.mid
			var b: Vector2 = spec.to
			var trail := PackedVector2Array()
			var steps := 12
			var limit := maxf(0.15,phase)
			for i in steps+1:
				var u := limit*(float(i)/float(steps))
				var pt := a.lerp(m,u).lerp(m.lerp(b,u),u)
				trail.append(pt)
			Pigment.stroke(self,trail,Color("#fff3acb3"),9.0)
			var tip: Vector2 = trail[-1]
			draw_arc(tip,13.0,0,TAU,24,LEMON,3.0,true)
			icon("hand",tip+Vector2(10,24),28,ORANGE)
		_:
			var at: Vector2 = spec.at
			var radius := 24.0+6.0*phase
			draw_arc(at,radius+2.5,0,TAU,32,Color("#fffdf3d8"),5.0,true)
			draw_arc(at,radius,0,TAU,32,LEMON,3.5,true)
			icon("hand",at+Vector2(12,24-4.0*phase),28,ORANGE)
