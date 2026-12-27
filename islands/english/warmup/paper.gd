extends RefCounted
## 纸张、字迹和手势的平面部分。大小写分别沿用大写糖条和小写练笔的同一套骨架。
const Layout=preload("res://english/warmup/layout.gd")
const Book=preload("res://english/warmup/book.gd")
const Lines=preload("res://english/warmup/lines.gd")
const Capitals=preload("res://english/outing/letters.gd")
const WHITE:=Color("fffef9")
const IVORY:=Color("fff8e4")
const BUTTER:=Color("ffe4a4")
const SAFFRON:=Color("ffbe39")
const SUN:=Color("ffdf5a")
const ROSE:=Color("d94252")
const CORAL:=Color("ef6555")
const PEACH:=Color("ffdbbb")
const BLUE:=Color("4778ae")
const SEA:=Color("105f6b")
const LEAF:=Color("117c73")
const MINT:=Color("29bda7")
const FOAM:=Color("d3f5e6")
const PALE:=Color("f2fbfb")
const PENCIL:=Color("613f37")
const BROWN:=Color("8a4b30")
const SHADOW:=Color("64303235")
const STEP=Book.Forms.UNIT
const EDGE:=[Color("b0ccc9"),Color("91bdc7"),Color("e5a287"),Color("a7c7c2")]
var wave:=0.0
var caps:={}

static func dot(g,p:Vector2,r:float,color:Color) -> void:
	g.draw_circle(p,r,color,true,-1,true)

static func ring(g,p:Vector2,r:float,color:Color,w:float) -> void:
	g.draw_arc(p,r,0,TAU,56,color,w,true)

static func oval(g,p:Vector2,w:float,h:float,color:Color) -> void:
	g.draw_set_transform(p,0,Vector2(1,h/w))
	dot(g,Vector2.ZERO,w,color)
	g.draw_set_transform(Vector2.ZERO)

static func stroke(g,a:Vector2,b:Vector2,w:float,color:Color) -> void:
	g.draw_line(a,b,color,w,true)
	dot(g,a,w*.5,color)
	dot(g,b,w*.5,color)

static func bead(g,p:Vector2,r:float,color:Color) -> void:
	dot(g,p+Vector2.DOWN*r*.17,r,SHADOW)
	dot(g,p,r,color.darkened(.19))
	dot(g,p+Vector2.UP*r*.10,r*.94,color)
	dot(g,p+Vector2(-.3,-.48)*r,r*.23,Color(1,1,1,.81))

static func speaker(g,p:Vector2,tint:Color) -> void:
	var polygon:=PackedVector2Array()
	for v in [Vector2(-16,-6),Vector2(-10,-6),Vector2(-1,-14),Vector2(-1,14),Vector2(-10,6),Vector2(-16,6)]:
		polygon.append(p+v)
	g.draw_colored_polygon(polygon,tint)
	for r in [8,15]:g.draw_arc(p,r,-.95,.95,12,tint,3.5,true)

static func arrow(g,p:Vector2,side:float,tint:Color,size:=1.0) -> void:
	var head:=p+Vector2(16*side,0)*size
	stroke(g,p-Vector2(16*side,0)*size,head,6.5*size,tint)
	for s in [-1,1]:stroke(g,head,head+Vector2(-14*side,13*s)*size,6.5*size,tint)

static func restart(g,p:Vector2,tint:Color) -> void:
	g.draw_arc(p,16,-2.82,2.37,28,tint,5.2,true)
	for s in [Vector2(-4,-13),Vector2(12,-5)]:stroke(g,p-Vector2(15,4),p-Vector2(15,4)+s,5.2,tint)

static func mini_mail(g,p:Vector2,k:float,tint:Color) -> void:
	g.plate(Rect2(p-Vector2(21,15)*k,Vector2(42,30)*k),WHITE,6*k,0,tint,3*k)
	for s in [-1,1]:stroke(g,p+Vector2(19*s,-11)*k,p+Vector2.DOWN*3*k,3*k,tint)
	dot(g,p+Vector2.DOWN*4*k,4*k,SAFFRON)

static func finger(g,p:Vector2) -> void:
	var c:=Vector2(clampf(p.x+25,40,1240),clampf(p.y+32,126,557))
	dot(g,c+Vector2.DOWN*3,27,SHADOW)
	dot(g,c,27,Color("ffffffee"))
	g.pic("res://english/icons/point.png",Rect2(c-Vector2.ONE*23,Vector2.ONE*46))

static func trail(g,path:PackedVector2Array,width:float,tint:Color) -> void:
	if path.size()==1:
		dot(g,path[0],width*.62,tint)
		return
	if path.size()<8:
		# v、w、z 等折角按圆头糖条逐段拼接，避免锐角伸出四线格。
		for i in range(1,path.size()):stroke(g,path[i-1],path[i],width,tint)
		return
	g.draw_polyline(path,tint,width,true)
	dot(g,path[0],width*.5,tint)
	dot(g,path[-1],width*.5,tint)

static func letters(g,paths:Array,origin:Vector2,k:float,width:float,tint:Color) -> void:
	g.draw_set_transform(origin,0,Vector2.ONE*k)
	for line in paths:trail(g,line,width/k,tint)
	g.draw_set_transform(Vector2.ZERO)

func capital(g,i:int,center:Vector2,k:float,tint:Color) -> void:
	if not caps.has(i):
		var lines:=[]
		for coords in Capitals.STROKES[Lines.name_of(i)]:
			var path:=PackedVector2Array()
			for n in range(0,coords.size(),2):path.append(Vector2(coords[n],-coords[n+1]))
			lines.append(path)
		caps[i]=lines
	letters(g,caps[i],center,k,9*k,tint)

static func rules(g,origin:Vector2,k:float,half:float,weight:float) -> void:
	# 第三线始终为暖色实线。其余格线用更轻的笔触，提示圆圈、高个子和长尾的区别。
	for i in 4:
		var center:=origin+Vector2.DOWN*(i-1)*STEP*k
		var w:=weight*1.33 if i==2 else weight
		var a:=center-Vector2.RIGHT*half
		var b:=center+Vector2.RIGHT*half
		if i==1 and k>.41:
			var n:=maxi(3,roundi(half/14))
			for j in n:g.draw_line(a.lerp(b,float(j)/n),a.lerp(b,(j+.63)/n),EDGE[i],w,true)
		else:g.draw_line(a,b,EDGE[i],w,true)

func plaque(g,p:Vector2,text:String,width:float=436.0,tone:Color=SEA) -> void:
	var box:=Rect2(p-Vector2(width*.5,32),Vector2(width,64))
	g.plate(box,IVORY,30,6,WHITE,4)
	for side in [-1,1]:bead(g,p+Vector2((width*.5-26)*side,0),6,SAFFRON)
	g.label(text,p,29,tone,width-72)
