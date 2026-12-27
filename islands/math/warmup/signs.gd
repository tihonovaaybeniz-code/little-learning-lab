extends RefCounted
## 图标全部用公共表面的线条和圆角形状绘制，静音时仍可凭画笔、喇叭和三角辨认动作。
const PLUM:=Color("#5B3445")
const DEEP:=Color("#174E65")
const FOAM:=Color("#FFF8E0")
const CORAL:=Color("#EC5D62")
const SUN:=Color("#FFC447")
const AQUA:=Color("#187E88")
const MINT:=Color("#8BE1C4")
const WHITE:=Color.WHITE

static func pill(g,r:Rect2,tint:Color,down:bool=false,glow:bool=false) -> Rect2:
	var rect:=r
	if down:rect.position.y+=4
	if glow:g.plate(rect.grow(6),SUN,42,2,FOAM,3)
	g.plate(rect,tint,minf(39,rect.size.y*.43),2 if down else 7,WHITE,3.5)
	g.plate(Rect2(rect.position+Vector2(14,7),Vector2(rect.size.x-28,rect.size.y*.31)),Color(1,1,1,.20),21,0,WHITE,0)
	return rect

static func line(g,a:Vector2,b:Vector2,w:float,c:Color) -> void:
	g.draw_line(a,b,c,w,true)
	g.draw_circle(a,w*.5,c,true,-1,true)
	g.draw_circle(b,w*.5,c,true,-1,true)

static func triangle(g,p:Vector2,s:float,c:Color) -> void:
	var pts:=PackedVector2Array([p+Vector2(-.6,-.91)*s,p+Vector2(.88,0)*s,p+Vector2(-.6,.91)*s])
	g.draw_colored_polygon(pts,c)
	for k in 3:line(g,pts[k],pts[(k+1)%3],s*.25,c)

static func speaker(g,p:Vector2,s:float,c:Color) -> void:
	var pts:=PackedVector2Array()
	for v in [Vector2(-.95,-.33),Vector2(-.58,-.33),Vector2(-.09,-.8),Vector2(-.09,.8),Vector2(-.58,.33),Vector2(-.95,.33)]:
		pts.append(p+v*s)
	g.draw_colored_polygon(pts,c)
	for r in [.52,.88]:
		g.draw_arc(p,s*r,-.86,.86,21,c,s*.16,true)

static func arrow(g,p:Vector2,r:float,color:Color) -> void:
	g.draw_arc(p,r,-2.64,2.41,42,color,r*.35,true)
	var a:=p+Vector2.from_angle(-2.64)*r
	line(g,a,a+Vector2(-.09,-.66)*r,r*.35,color)
	line(g,a,a+Vector2(.63,.08)*r,r*.35,color)

static func pencil(g,p:Vector2,s:float) -> void:
	var d:=Vector2(.72,-.70)*s
	line(g,p-d*.65,p+d*.68,s*.56,PLUM)
	line(g,p-d*.60,p+d*.62,s*.38,SUN)
	line(g,p+d*.50,p+d*.76,s*.42,CORAL)
	var a:=p-d*.65
	g.draw_colored_polygon(PackedVector2Array([a+Vector2(-.18,-.18)*s,a+Vector2(.18,.18)*s,p-d*1.16]),PLUM)

static func home(g,p:Vector2,s:float) -> void:
	g.plate(Rect2(p+Vector2(-.64,-.3)*s,Vector2(1.28,1.10)*s),FOAM,s*.2,0,PLUM,2)
	line(g,p+Vector2(-.87,-.22)*s,p-Vector2(0,.92)*s,.28*s,CORAL)
	line(g,p+Vector2(.87,-.22)*s,p-Vector2(0,.92)*s,.28*s,CORAL)
	line(g,p+Vector2(0,.29)*s,p+Vector2(0,.71)*s,.43*s,PLUM)

static func dice(g,p:Vector2,s:float) -> void:
	g.plate(Rect2(p-Vector2.ONE*s*.83,Vector2.ONE*s*1.66),FOAM,s*.49,2,PLUM,2)
	for d in [-.42,0,.42]:g.draw_circle(p+Vector2(d,d)*s,s*.17,CORAL,true,-1,true)

static func hand(g,p:Vector2,s:float=1.0) -> void:
	# 提示小手的指尖精确落在下一格，掌心始终偏向右下，不遮挡将要走的路线。
	var palm:=p+Vector2(13,34)*s
	for k in 2:
		var c:=PLUM if k==0 else Color("#FFE1AB")
		var w:=15.0 if k==0 else 10.0
		g.draw_circle(palm,(21 if k==0 else 18)*s,c,true,-1,true)
		line(g,p+Vector2(0,5)*s,palm+Vector2(-7,1)*s,w*s,c)
		line(g,palm-Vector2(10,2)*s,palm-Vector2(25,10)*s,w*s,c)
		for j in 3:
			var q:=palm+Vector2(-3+j*9,0)*s
			line(g,q,q+Vector2(-3,-19+4*j)*s,w*s,c)
	g.plate(Rect2(palm+Vector2(-14,12)*s,Vector2(33,14)*s),CORAL,6,2,PLUM,2)

static func icon(g,id:String,p:Vector2,s:float) -> void:
	match id:
		"sound":speaker(g,p,s,DEEP)
		"again":arrow(g,p,s*.77,PLUM)
		"undo":arrow(g,p,s*.77,AQUA)
		"home":home(g,p,s)
		"look":hand(g,p-Vector2(.48,1.13)*s,s/26.0)
		"dice":dice(g,p,s)
		"paint":pencil(g,p,s)
		"play":
			g.draw_circle(p,1.13*s,WHITE,true,-1,true)
			triangle(g,p,s*.76,AQUA)
		"fast":
			triangle(g,p-Vector2(s*.40,0),s*.65,AQUA)
			triangle(g,p+Vector2(s*.41,0),s*.65,AQUA)
		"duck":
			g.draw_circle(p-Vector2(1,3),s*.77,SUN,true,-1,true)
			line(g,p+Vector2(0,1),p+Vector2(.71,.09)*s,s*.29,CORAL)
			g.draw_circle(p+Vector2(.15,-.40)*s,s*.125,PLUM,true,-1,true)

static func button(g,r:Rect2,title:String,id:String,tint:Color,down:bool,glow:bool=false,size:int=31) -> void:
	var rect:=pill(g,r,tint,down,glow)
	var p:=rect.get_center()
	var w:float=g.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var s:=minf(28,rect.size.y*.26)
	icon(g,id,p-Vector2(w*.5+10,0),s)
	g.label(title,p+Vector2(s+9,0),size,PLUM,rect.size.x-s*2-35)
