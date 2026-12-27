extends "res://common/surface.gd"
## 控件和示范共用轮廓。画笔、小手、弯箭头沿用画室的图形语言。
const Layout = preload("res://paint/duet/layout.gd")
const Form = preload("res://paint/duet/forms.gd")
const Themes = preload("res://paint/duet/themes.gd")
const Glyph = preload("res://paint/outing/glyph.gd")
const Pigment = preload("res://paint/pigment.gd")
const WHITE := Color("#FFFDF5")
const HONEY := Color("#FFCA47")
const PEACH := Color("#FFE6B0")
const BROWN := Color("#814336")
const PUMPKIN := Color("#DE732F")
const SEA := Color("#218D90")
const DUST := Color("#B99C89")
const GLINT := Color("#FFFFFFAD")
const MILK := Color("#FFF5DF")
var game
var art
var _icons := {}

func glyph(id: String, p: Vector2, size: float, c: Color) -> void:
	var key := [id,c.to_rgba32()]
	if not _icons.has(key):_icons[key]=Glyph.new().build(id,c)
	draw_set_transform(p,0,Vector2.ONE*size/30.0)
	Pigment.plot(self,_icons[key])
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func blob(p: Vector2, r: float, c: Color) -> void:
	draw_circle(p,r,c,true,-1,true)

func oblong(p: Vector2, w: float, h: float, c: Color, a: float = 0.0) -> void:
	draw_set_transform(p,a,Vector2(1,h/w))
	draw_circle(Vector2.ZERO,w,c,true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func stroke(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	draw_line(a,b,c,w,true)
	blob(a,w*.5,c)
	blob(b,w*.5,c)

func curve(p: Vector2, r: float, a: float, b: float, c: Color, width: float) -> void:
	draw_arc(p,r,a,b,32,c,width,true)
	blob(p+Vector2.from_angle(a)*r,width*.5,c)
	blob(p+Vector2.from_angle(b)*r,width*.5,c)

func bead(p: Vector2, r: float, c: Color) -> void:
	blob(p,r,c.lerp(BROWN,.38))
	blob(p-Vector2(0,r*.11),r*.91,c)
	blob(p-Vector2(r*.13,r*.24),r*.68,c.lerp(Color.WHITE,.16))
	oblong(p-Vector2(.29,.47)*r,r*.33,r*.15,GLINT,-.5)
	blob(p+Vector2(.32,.46)*r,r*.105,GLINT)

func motif(side: int, p: Vector2, r: float, color: Color, alpha: float = 1.0, phi: float = 0.0) -> void:
	var form: Form=art.forms[side]
	draw_set_transform(p,phi,Vector2.ONE*r/30.0)
	for bit in form.pieces:
		var c := Form.tint(bit[0],color)
		c.a=alpha
		draw_colored_polygon(bit[1],c)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func shimmer(p: Vector2, size: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:pts.append(p+Vector2.from_angle(i*PI/4.0)*size*(1.0 if i%2==0 else .29))
	draw_colored_polygon(pts,c)

func lamp(p: Vector2, color: Color, on: bool, radius: float) -> void:
	draw_set_transform(p,0,Vector2.ONE*radius/32.0)
	var glow := color if on else Color("#C7C6BC")
	var wire := PUMPKIN if on else DUST
	var top := Vector2(0,-7)
	if on:
		for i in range(-3,4):
			var vec := Vector2.from_angle(-PI*.5+i*.55)
			stroke(top+vec*28,top+vec*34,wire,3.8)
	blob(top,24,wire)
	blob(top,21.1,glow)
	stroke(Vector2(-6,18),Vector2(-8,-9),WHITE,3.5)
	stroke(Vector2(6,18),Vector2(8,-9),WHITE,3.5)
	stroke(Vector2(-8,-9),Vector2(0,-3),WHITE,3.5)
	stroke(Vector2(8,-9),Vector2(0,-3),WHITE,3.5)
	curve(top,15,PI*1.13,PI*1.47,GLINT,4)
	stroke(Vector2(-8,18),Vector2(8,18),BROWN,8)
	stroke(Vector2(-7,25),Vector2(7,25),BROWN,7)
	stroke(Vector2(-6,17),Vector2(3,17),PEACH,2.8)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
