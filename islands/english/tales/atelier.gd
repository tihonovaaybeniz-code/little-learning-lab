extends RefCounted
## 纸模按一百单位宽的局部坐标制作。光源在左上方，斜边、圆边和缝线共用一套颜色。
const Clay := preload("res://english/props.gd")
const INK := Color("543948")
const WOOD := Color("ad684c")
const OAK := Color("dd9052")
const HONEY := Color("f6b744")
const GOLD := Color("ffda65")
const OAT := Color("fff2d4")
const IVORY := Color("fffdf3")
const TOMATO := Color("ef6656")
const BERRY := Color("c64558")
const BLUSH := Color("fb98a6")
const PLUM := Color("ab82da")
const LILAC := Color("dac4fa")
const SEA := Color("478bc7")
const SKY := Color("8ad6e9")
const LAGOON := Color("278f95")
const JADE := Color("4bc5af")
const MINT := Color("8fe2c4")
const GRASS := Color("7dbc5f")
const LIME := Color("b6dc70")
const SHADE := Color("5a352733")
const PAINTS := {"blue":SEA,"red":TOMATO,"yellow":GOLD,"green":GRASS,"purple":PLUM,"pink":BLUSH}
var g
var book
var base := Transform2D.IDENTITY

func setup(surface) -> void:
	g = surface
	book = surface

func reset(p:Vector2=Vector2.ZERO, size:float=100.0, angle:float=0.0) -> void:
	base = Transform2D(angle,Vector2.ONE*size*.01,0.0,p)
	g.draw_set_transform_matrix(base)

func dot(x:float, y:float, r:float, tint:Color) -> void:
	if r > .01:
		g.draw_circle(Vector2(x,y),r,tint,true,-1,true)

func oval(x:float, y:float, rx:float, ry:float, tint:Color, angle:float=0.0) -> void:
	if rx < .01 or ry < .01:
		return
	g.draw_set_transform_matrix(base * Transform2D(angle,Vector2(rx,ry)/36.0,0,Vector2(x,y)))
	g.draw_circle(Vector2.ZERO,36.0,tint,true,-1,true)
	g.draw_set_transform_matrix(base)

func bead(x:float, y:float, r:float, tint:Color) -> void:
	dot(x,y+r*.10,r,tint.darkened(.19))
	dot(x,y,r,tint)
	oval(x-r*.30,y-r*.39,r*.33,r*.14,Color(1,1,1,.67),-.47)

func rect(x:float, y:float, w:float, h:float, curve:float, tint:Color, rim:Color=Color.TRANSPARENT, edge:float=0.0) -> void:
	g.plate(Rect2(x-w*.5,y-h*.5,w,h),tint,curve,0.0,rim,edge)

func stroke(x:float,y:float,tx:float,ty:float,width:float,tint:Color) -> void:
	if width < .01:
		return
	g.draw_line(Vector2(x,y),Vector2(tx,ty),tint,width,true)
	dot(x,y,width*.5,tint)
	dot(tx,ty,width*.5,tint)

func arc(x:float, y:float, radius:float, start:float, finish:float, width:float, tint:Color) -> void:
	if radius > .01 and width > .01:
		g.draw_arc(Vector2(x,y),radius,start,finish,23,tint,width,true)

func curve(x:float,y:float,cx:float,cy:float,tx:float,ty:float,width:float,tint:Color) -> void:
	var a := Vector2(x,y)
	var b := Vector2(cx,cy)
	var c := Vector2(tx,ty)
	var points := PackedVector2Array()
	for i in 17:
		var t := float(i)/16.0
		points.append(a.lerp(b,t).lerp(b.lerp(c,t),t))
	g.draw_polyline(points,tint,width,true)
	dot(x,y,width*.5,tint)
	dot(tx,ty,width*.5,tint)

func poly(coords:Array,tint:Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	g.draw_colored_polygon(points,tint)

func glint(x:float,y:float,r:float=1.0) -> void:
	oval(x,y,r*3.8,r*1.7,Color(1,1,1,.77),-.42)
	dot(x+5.5*r,y-2.2*r,1.1*r,Color(1,1,1,.81))

func star(x:float,y:float,r:float,tint:Color=GOLD) -> void:
	g.star(Vector2(x,y),r,tint)

func heart(x:float,y:float,r:float,tint:Color=TOMATO) -> void:
	oval(x-.36*r,y-.25*r,.54*r,.56*r,tint)
	oval(x+.36*r,y-.25*r,.54*r,.56*r,tint)
	poly([x-.82*r,y+.04*r,x,y-.41*r,x+.82*r,y+.04*r,x,y+.88*r],tint)
	glint(x-.39*r,y-.46*r,r*.068)

func eye(x:float,y:float,r:float=2.6) -> void:
	oval(x,y,r,r*1.27,INK)
	dot(x-r*.36,y-r*.43,r*.36,IVORY)

func smile(x:float,y:float,d:float,blink:float=0.0) -> void:
	for k in [-1.0,1.0]:
		var dx:float = x+k*d
		if blink > .5:
			curve(dx-.23*d,y,dx,y+.27*d,dx+.23*d,y,.13*d,INK)
		else:
			eye(dx,y,.20*d)
		oval(x+1.44*k*d,y+.38*d,.35*d,.18*d,BLUSH)
	curve(x-.31*d,y+.40*d,x,y+.9*d,x+.31*d,y+.40*d,.15*d,INK)

func flower(x:float,y:float,r:float,tint:Color=IVORY) -> void:
	for i in 6:
		var off := Vector2.UP.rotated(i*TAU/6)*r*.6
		dot(x+off.x,y+off.y,r*.42,tint)
	dot(x,y,r*.43,HONEY)
	dot(x-r*.09,y-r*.09,r*.18,GOLD)

func seam(x:float,y:float,tx:float,ty:float,tint:Color=IVORY,count:int=10,width:float=1.4) -> void:
	var start := Vector2(x,y)
	var end := Vector2(tx,ty)
	for i in count:
		var p := start.lerp(end,float(i)/count)
		var q := start.lerp(end,(i+.47)/count)
		g.draw_line(p,q,tint,width,true)

func native(id:String,x:float,y:float,size:float) -> void:
	Clay.draw(g,id,Vector2(x,y),size,book.clock)
