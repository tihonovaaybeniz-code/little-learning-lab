extends RefCounted
## 画布坐标以 1440 × 810 为基准。所有交互用触摸面积，绝不依赖贴纸的透明度判断。
const SANS = preload("res://assets/fonts/noto.ttf")
const STORY = preload("res://assets/fonts/lxgw.ttf")
const INK = Color("62344b")
const PINK = Color("ed597d")
const PEACH = Color("fff1db")
const BLUE = Color("57accd")
const MINT = Color("57c9b5")
const GOLD = Color("ffca64")
const LILAC = Color("a880d8")
const PAPER = Color("fff9ed")
const PALE = Color("fffdf8")
const SHADE = Color(.30,.13,.24,.21)
const BUTTON_SIZE = 94.0

static func place(item: Control, bounds: Rect2) -> void:
	item.position=bounds.position
	item.size=bounds.size

static func style(fill: Color, r:=36, line:=Color.TRANSPARENT, weight:=0, depth:=0, blur:=0) -> StyleBoxFlat:
	var b=StyleBoxFlat.new()
	b.bg_color=fill
	b.set_corner_radius_all(r)
	b.set_border_width_all(weight)
	b.border_color=line
	b.shadow_size=blur
	b.shadow_color=SHADE
	b.shadow_offset=Vector2(0,depth+3)
	b.corner_detail=12
	b.anti_aliasing=true
	b.set_content_margin_all(0)
	return b

static func panel(parent: Node,bounds: Rect2,fill:=PAPER,r:=42,stroke:=Color.WHITE,w:=4,drop:=10) -> Panel:
	var p=Panel.new()
	place(p,bounds)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style(fill,r,stroke,w,3,drop))
	parent.add_child(p)
	return p

static func label(parent: Node, txt: String, bounds: Rect2, px:=36, color:=INK, align:=HORIZONTAL_ALIGNMENT_CENTER, handwriting:=false, wrap:=false) -> Label:
	var t=Label.new()
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.clip_text=true
	t.horizontal_alignment=align
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var font:Font=STORY if handwriting else SANS
	var fs:=px
	if wrap:
		t.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
		# 以真实字体的测量值控制中文和数字混排，保留句末标点。
		while fs>19 and font.get_multiline_string_size(txt,align,bounds.size.x-.5,fs).y>bounds.size.y-2.0:
			fs-=1
	else:
		while fs>16 and font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>bounds.size.x-2.0:
			fs-=1
	t.add_theme_font_override("font",font)
	t.add_theme_font_size_override("font_size",fs)
	t.add_theme_color_override("font_color",color)
	t.add_theme_constant_override("line_spacing",2)
	t.text=txt
	place(t,bounds)
	parent.add_child(t)
	return t

static func outlined(t: Label, width:=7, clr:=Color.WHITE, y:=3) -> Label:
	t.add_theme_color_override("font_outline_color",clr)
	t.add_theme_constant_override("outline_size",width)
	t.add_theme_color_override("font_shadow_color",Color(.36,.09,.19,.37))
	t.add_theme_constant_override("shadow_offset_y",width*.5+y)
	t.add_theme_constant_override("shadow_offset_x",.0)
	t.add_theme_constant_override("shadow_outline_size",width)
	return t

static func texture(tag: String) -> Texture2D:
	if tag in ["icon","post"]: return load("res://assets/icons/post.png")
	if tag in ["wingpic","bridgepic"]:return load("res://assets/backdrops/"+tag.trim_suffix("pic")+".webp")
	return load("res://assets/icons/"+tag+".svg")

static func picture(parent: Node, tex: Texture2D, bounds: Rect2, color:=Color.WHITE, cover:=false) -> TextureRect:
	var t=TextureRect.new()
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture=tex
	t.modulate=color
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(t,bounds)
	t.pivot_offset=bounds.size*.5
	parent.add_child(t)
	return t

static func icon(parent: Node, tag: String, center: Vector2, extent: float, color:=Color.WHITE) -> TextureRect:
	return picture(parent,texture(tag),Rect2(center-Vector2.ONE*extent*.5,Vector2.ONE*extent),color)

static func key(parent: Node, rect: Rect2, name: String, pressed: Callable) -> Button:
	var b=Button.new()
	b.name=name
	b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.set_meta("action",name)
	place(b,rect)
	b.pivot_offset=rect.size*.5
	var clear:=StyleBoxEmpty.new()
	for state in ["normal","pressed","hover","focus","disabled","hover_pressed"]:
		b.add_theme_stylebox_override(state,clear)
	if pressed.is_valid(): b.pressed.connect(pressed)
	parent.add_child(b)
	return b

static func button(parent: Node, rect: Rect2, title: String, tag: String, on_press: Callable, fill:=PAPER, name:="Go",px:=34) -> Button:
	var b=key(parent,rect,name,on_press)
	var w:=rect.size.x
	var h:=rect.size.y
	var radius=roundi(minf(h*.5,52.0))
	var dark=fill.darkened(.18)
	dark=dark.lerp(INK,.07)
	var white_text=fill in [PINK,LILAC,BLUE] or fill.get_luminance()<.32
	var face=Control.new()
	face.size=rect.size
	face.pivot_offset=face.size*.5
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(face)
	panel(face,Rect2(0,3,w,h-3),dark,radius,Color("fffcf5"),3,8)
	panel(face,Rect2(0,0,w,h-7),fill,radius,Color("fffdf6"),4,0)
	panel(face,Rect2(w*.25,7,w*.5,maxf(h*.055,3.5)),Color(1.,1.,1.,.31),8,Color.TRANSPARENT,0,0)
	var inset=12.
	if tag!="":
		var extent:=minf(h*.63,w*.60)
		var cx:=w*.5 if not title else extent*.5+maxf(17.,w*.084)
		icon(face,tag,Vector2(cx,h*.5-3),extent)
		if title:inset=cx+extent*.61
	if title:
		var txt=label(face,title,Rect2(inset,1,w-inset-(inset if tag=="" else w*.09),h-8),px,Color.WHITE if white_text else INK)
		if white_text:outlined(txt,2,fill.darkened(.17),1)
	b.button_down.connect(func():face.position.y=5;face.scale=Vector2(.968,.968))
	b.button_up.connect(func():face.position.y=0;face.scale=Vector2.ONE)
	b.mouse_exited.connect(func():face.position.y=0;face.scale=Vector2.ONE)
	return b

static func circle(parent: Node, tag: String, center: Vector2, cb: Callable, fill:=PAPER, name:="Action", diameter:=BUTTON_SIZE) -> Button:
	return button(parent,Rect2(center-Vector2.ONE*diameter*.5,Vector2.ONE*diameter),"",tag,cb,fill,name)

static func badge(parent: Node, txt: String, r: Rect2, fill:=PAPER, px:=28) -> Panel:
	# 底板和字一起显隐，避免正常存档时画面残留一条空色块。
	var plate=panel(parent,r,fill,roundi(r.size.y*.5),Color("fffdf0"),3,6)
	label(plate,txt,Rect2(Vector2.ZERO,r.size).grow(-4),px,INK)
	return plate

static func pulse(object: Control, amount:=.045, period:=.95) -> Tween:
	object.pivot_offset=object.size*.5
	var t:=object.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(object,"scale",Vector2.ONE*(1.0+amount),period)
	t.tween_property(object,"scale",Vector2.ONE,period)
	return t

static func enter(node: Control, calm: bool) -> void:
	if calm:return
	node.pivot_offset=node.size*.5
	node.scale=Vector2(.90,.9)
	node.modulate.a=0.
	var t=node.create_tween().set_parallel()
	t.tween_property(node,"scale",Vector2.ONE,.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(node,"modulate:a",1.,.18)

static func nudge(node: Control) -> void:
	if node.has_meta("nudge"): return
	node.set_meta("nudge",true)
	var x=node.position.x
	var t=node.create_tween()
	t.tween_property(node,"position:x",x-5,.07)
	t.tween_property(node,"position:x",x+5,.10)
	t.tween_property(node,"position:x",x,.06)
	t.tween_callback(func():node.remove_meta("nudge"))

static func guide(parent: Control,pos: Vector2,radius: float) -> void:
	# 只圈出比较位置，提示不拦截触摸，真正的操作始终由孩子完成。
	var r:=radius+6.
	var badge=panel(parent,Rect2(pos-Vector2.ONE*r,Vector2.ONE*r*2.),Color.TRANSPARENT,ceili(r),Color.TRANSPARENT,0,0)
	badge.add_theme_stylebox_override("panel",style(Color(1.,.95,.68,.08),ceili(r),Color("ff8356"),7,3,4))
	badge.z_index=9
	icon(badge,"hand",Vector2(r*1.70,r*1.68),68.)
	var tween=badge.create_tween()
	tween.tween_interval(1.8)
	tween.tween_property(badge,"modulate:a",0.,.38)
	tween.tween_callback(badge.queue_free)

static func gleam(parent: Node, pos: Vector2, count:=8, distance:=84.0) -> void:
	for i in count:
		var a:=TAU*i/count+.245
		var star=icon(parent,"spark" if i%3 else "flower",pos,30.0+i%3*9)
		star.z_index=12
		var goal=star.position+Vector2.from_angle(a)*(distance+14*(i%3))
		var t:=star.create_tween()
		t.set_parallel(true)
		t.tween_property(star,"position",goal,.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(star,"rotation",a*.45,.6)
		t.tween_property(star,"modulate:a",0.,.31).set_delay(.29)
		t.chain().tween_callback(star.queue_free)
