extends RefCounted
## 软陶道具以 100 为基准单位。阴影、糖衣、切面和亮边随形状一起缩放，触点不依赖美术尺寸。
const PALETTE := [Color("#f66768"),Color("#42a4e1"),Color("#ffbc39"),Color("#51bd89"),Color("#b984e6"),Color("#fa874d")]
const CREAM := Color("#fff5d7")
const INK := Color("#653d34")
const JAM := Color("#c95854")
const SKY := Color("#478edd")
const HONEY := Color("#ffc954")
const SEA := Color("#27af9a")
const WHITE := Color.WHITE
const SHADE := Color("#66371b36")
const CLEAR := Color.TRANSPARENT
var g
var time:=0.0
var sprites
var motion:=true
var ring:=PackedVector2Array()
var small_ring:=PackedVector2Array()

func _init(canvas) -> void:
	g=canvas
	for i in 32:ring.append(Vector2.from_angle(TAU*i/32.0))
	for i in 16:small_ring.append(Vector2.from_angle(TAU*i/16.0))

func color(index:int) -> Color:
	return PALETTE[posmod(index,PALETTE.size())] if index>=0 else Color("#9f9189")

func begin(p:Vector2,size:float=100.0,a:float=0.0) -> void:
	g.draw_set_transform(p,a,Vector2.ONE*size*.01)

func end() -> void:
	g.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func circle(p:Vector2,r:float,c:Color) -> void:
	if r>.01:g.draw_circle(p,r,c,true,-1.0,true)

func oval(p:Vector2,rx:float,ry:float,c:Color,angle:float=0.0) -> void:
	var x:=Vector2.from_angle(angle)*rx
	var y:=Vector2(-sin(angle),cos(angle))*ry
	var t:=Transform2D(x,y,p)
	var v:=t*(small_ring if maxf(rx,ry)<14 else ring)
	g.draw_colored_polygon(v,c)

func poly(points:Array,c:Color,w:float=0.0,rim:Color=CLEAR) -> void:
	var d:=PackedVector2Array(points)
	g.draw_colored_polygon(d,c)
	if w>0:
		d.append(d[0])
		var stroke:=rim if rim.a>0 else c
		g.draw_polyline(d,stroke,w,true)
		for p in points:circle(p,w*.5,stroke)

func line(p:Vector2,q:Vector2,c:Color,w:float=3.0) -> void:
	g.draw_line(p,q,c,w,true)
	circle(p,w*.5,c)
	circle(q,w*.5,c)

func arc(p:Vector2,r:float,a:float,b:float,c:Color,w:float=3.0) -> void:
	g.draw_arc(p,r,a,b,20,c,w,true)
	circle(p+Vector2.from_angle(a)*r,w*.5,c)
	circle(p+Vector2.from_angle(b)*r,w*.5,c)

func shine(p:Vector2,r:float=5.0) -> void:
	oval(p,r*.7,r*1.35,Color(1,1,1,.83),.66)
	circle(p+Vector2(r*1.55,-r*.92),r*.48,Color(1,1,1,.61))

func bead(p:Vector2,r:float,c:Color,highlight:bool=true) -> void:
	circle(p+Vector2(0,r*.058),r,c.darkened(.23))
	circle(p-Vector2(0,r*.054),r*.972,c)
	circle(p-Vector2(r*.054,r*.224),r*.768,c.lightened(.08))
	circle(p-Vector2(r*.128,r*.302),r*.638,c.lightened(.15))
	if highlight:shine(p+Vector2(-r*.5,-r*.52),r*.135)

func face(p:Vector2,r:float,joy:bool=false) -> void:
	var dark:=Color("#4e3032")
	for axis in [-1,1]:
		var e:=p+Vector2(r*.59*axis,-r*.17)
		oval(e+Vector2(axis*r*.15,r*.32),r*.235,r*.118,Color("#ff888797"))
		if joy:
			arc(e+Vector2(0,r*.05),r*.126,PI*1.09,PI*1.92,dark,r*.105)
		else:
			oval(e,r*.118,r*.161,dark)
			circle(e-Vector2(r*.035,r*.054),r*.05,WHITE)
	arc(p-Vector2(0,r*.018),r*.195,.25,PI-.25,dark,r*.082)

func shadow(p:Vector2,w:float,h:float=14) -> void:
	oval(p,w*.54,h,Color("#5e382814"))
	oval(p,w*.43,h*.70,Color("#67383024"))

func dots(p:Vector2,n:int,diameter:float,c:Color,span:int=5,capacity:int=0) -> void:
	var total:=maxi(n,capacity)
	var h:=ceili(total/float(span))
	for i in total:
		var row:=floori(i/float(span))
		var cols:=mini(span,total-row*span)
		var q:=p+Vector2((i%span-(cols-1)*.5)*diameter*1.23,(row-(h-1)*.5)*diameter*1.22)
		if i<n:bead(q,diameter*.45,c,false)
		else:circle(q,diameter*.45,Color("#64361927"))

func check(p:Vector2,r:float=30,c:Color=SEA) -> void:
	circle(p+Vector2(0,3.5),r+2,Color("#6846324f"))
	circle(p,r+2.0,WHITE)
	bead(p,r-1.5,c,false)
	line(p+Vector2(-.42,-.03)*r,p+Vector2(-.11,.28)*r,WHITE,r*.195)
	line(p+Vector2(-.11,.28)*r,p+Vector2(.42,-.35)*r,WHITE,r*.195)

func return_arrow(p:Vector2,backward:bool) -> void:
	var sign_x:=1 if backward else -1
	var tip:=p+Vector2(-13*sign_x,-6)
	line(tip,p+Vector2(1*sign_x,-6),WHITE,5)
	for side in [-1,1]:line(tip,tip+Vector2(9*sign_x,side*9),WHITE,5)
	arc(p+Vector2(sign_x,4),10,-PI*.5,PI*.5 if backward else -PI*1.5,WHITE,5)

func symbol(shape:String,p:Vector2,d:float,c:Color) -> void:
	var r:=d*.5
	match shape:
		"square":
			var dim:=Vector2.ONE*d*.875
			g.plate(Rect2(p-dim*.5,dim),c,d*.16,d*.052,c.lightened(.18),d*.035)
			g.plate(Rect2(p+Vector2(-r*.77,-r*.76),Vector2(r*1.54,r*.61)),Color(1,1,1,.15),d*.136,0,CLEAR,0)
			shine(p-r*Vector2(.47,.49),r*.112)
		"triangle":
			var v:=[Vector2(0,-.86),Vector2(.83,.63),Vector2(-.83,.63)]
			var a:Array=[]
			for point in v:a.append(p+r*point)
			poly([a[0]+Vector2(0,r*.1),a[1]+Vector2(0,r*.1),a[2]+Vector2(0,r*.1)],c.darkened(.22),r*.26)
			poly(a,c,r*.25)
			line(a[0]+Vector2(2,4),a[2]+Vector2(r*.15,-r*.21),c.lightened(.35),r*.095)
			shine(p+Vector2(-.25,-.29)*r,d*.052)
		"paint":
			oval(p,r*.91,r*.66,c.darkened(.2),-.18)
			oval(p+Vector2(0,-r*.11),r*.89,r*.62,c,-.18)
			shine(p+Vector2(-r*.44,-r*.27),r*.127)
		_:bead(p,r*.90,c)

func leaf(p:Vector2,r:float,a:float,c:Color=Color("#62bf68")) -> void:
	oval(p+Vector2(0,.07*r),r,r*.5,c.darkened(.2),a)
	oval(p,r*.99,r*.47,c,a)
	var v:=Vector2.from_angle(a)
	line(p-v*r*.84,p+v*r*.65,c.lightened(.31),r*.1)

func apple(c:Color,smile:bool=true) -> void:
	line(Vector2(0,-19),Vector2(5,-39),Color("#8c5739"),6.3)
	leaf(Vector2(17,-36),16,-.41)
	oval(Vector2(0,8),40,36,c.darkened(.23))
	oval(Vector2(-13,4),28,36,c.darkened(.14),-.25)
	oval(Vector2(13,4),28,36,c.darkened(.14),.25)
	oval(Vector2(0,1),39,35,c)
	oval(Vector2(-12,-4),29,29,c.lightened(.07))
	oval(Vector2(12,-6),28,26,c.lightened(.07))
	oval(Vector2(-6,-12),28,19,c.lightened(.14))
	shine(Vector2(-23,-16),6)
	if smile:face(Vector2(0,11),21)

func carrot() -> void:
	for a in [-.24,-.78,-1.31]:
		leaf(Vector2(13,-13)+Vector2.from_angle(a)*22,23,a,Color("#66c951"))
	poly([Vector2(-34,34),Vector2(-11,-26),Vector2(26,12)],Color("#d76a29"),10)
	poly([Vector2(-34,31),Vector2(-11,-28),Vector2(26,9)],Color("#ff963e"),9)
	oval(Vector2(8,-12),29,22,Color("#ffa844"),.79)
	for i in 3:
		var p:=Vector2(-9-8*i,-17+16*i)
		line(p,p+Vector2(7,6),Color("#e67b32"),3.2)
	shine(Vector2(3,-24),4.5)

func cookie() -> void:
	bead(Vector2.ZERO,42,Color("#efad5e"))
	for i in 6:
		var p:=Vector2.from_angle(i*PI/3+.16)*30
		bead(p,5,Color("#a35536"),false)
	face(Vector2(0,0),21)

func animal(kind:String,joy:bool=false) -> void:
	var fur:Color={"rabbit":Color("#fff4df"),"bear":Color("#dda168"),"cat":Color("#ffbc66"),"squirrel":Color("#dd8955")}[kind]
	for a in [-1,1]:
		var p:=Vector2(a*26,-21)
		if kind=="rabbit":
			oval(p+Vector2(-5*a,-6),13,28,fur.darkened(.16),a*.18)
			oval(p+Vector2(-5*a,-8),12.5,27,fur,a*.18)
			oval(p+Vector2(-5*a,-10),6.6,18,Color("#ffb6b6"),a*.18)
		elif kind=="cat":
			poly([p+Vector2(-11*a,3),p+Vector2(9*a,-17),p+Vector2(14*a,17)],fur,9)
			poly([p+Vector2(-5*a,4),p+Vector2(7*a,-10),p+Vector2(9*a,8)],Color("#ff9291"),3)
		else:
			bead(p,15.5,fur)
			circle(p,9.0,Color("#efa9a0"))
	oval(Vector2(0,7),44,36,fur.darkened(.2))
	oval(Vector2(0,4),43,35,fur)
	oval(Vector2(-1,1),39,32,fur.lightened(.13))
	if kind=="cat":
		for i in [-1,0,1]:line(Vector2(i*11,-26),Vector2(i*9,-16+abs(i)*3),Color("#d98545"),4)
	oval(Vector2(0,13),21,16,Color("#fff3db"))
	face(Vector2(0,11),27,joy)
	oval(Vector2(0,6),4.8,3.0,JAM if kind=="rabbit" else INK)
	for a in [-1,1]:
		oval(Vector2(29*a,33),10,9,fur.darkened(.23),a*.12)
		oval(Vector2(29*a,31),10,9,fur.lightened(.1),a*.12)

func flower(f:Color,joy:bool=true) -> void:
	for i in 7:
		var angle:=TAU*i/7
		var p:=Vector2.from_angle(angle)*28
		oval(p+Vector2(0,3),20,16,f.darkened(.2),angle)
		oval(p,20,16,f,angle)
		oval(p-Vector2(1,3),16,13,f.lightened(.17),angle)
	bead(Vector2.ZERO,23,HONEY,false)
	if joy:face(Vector2(0,2),15)
	shine(Vector2(-29,-21),4)

func wing(c:Color) -> void:
	for side in [-1,1]:
		var wing_scale:float=1.0+.067*sin(time*5.1) if motion else 1.0
		var p:=Vector2(25*side,-13)
		oval(p,19*wing_scale,28,c.darkened(.17),side*.47)
		oval(p,17*wing_scale,25,c,side*.47)
		oval(p+Vector2(3*side,-8),10,14,c.lightened(.3),side*.47)
		bead(Vector2(21*side,19),17.5,c,false)
		circle(Vector2(22*side,19),6.4,CREAM)
		line(Vector2(0,-11),Vector2(11*side,-37),INK,2.4)
		circle(Vector2(11*side,-37),3.5,INK)
	oval(Vector2(0,9),8.4,21,Color("#79483f"))
	bead(Vector2(0,-8),12,HONEY,false)
	face(Vector2(0,-7),9)

func firefly(lit:bool) -> void:
	var c:=HONEY if lit else Color("#7995bd")
	if lit:
		circle(Vector2(0,11),61,Color("#fff47b32"))
		circle(Vector2(0,11),48,Color("#ffff9f54"))
	for side in [-1,1]:
		var a:float=side*(.86+sin(time*6.0)*.12)
		oval(Vector2(26*side,-10),11,23,Color("#dff7ffde"),a)
		oval(Vector2(26*side,-12),6,20,Color("#ffffffe2"),a)
		line(Vector2(0,-17),Vector2(17*side,-38),Color("#462f43"),3.5)
		circle(Vector2(17*side,-38),5,c)
	bead(Vector2(0,15),27,c)
	if lit:bead(Vector2(0,15),22.1,Color("#fff386"),false)
	else:
		for k in [12,25]:line(Vector2(-21,k),Vector2(21,k),Color("#39304f46"),6)
	bead(Vector2(0,-13),21,Color("#60436d"),false)
	for side in [-1,1]:
		circle(Vector2(8*side,-13),4.2,WHITE)
		circle(Vector2(8*side,-12),2.5,Color("#382733"))
	if lit:arc(Vector2(0,-10),5,.22,PI-.22,WHITE,2.2)

func mushroom(c:Color) -> void:
	oval(Vector2(0,15),25,30,Color("#d99d73"))
	oval(Vector2(0,13),24,29,CREAM)
	face(Vector2(0,23),19)
	oval(Vector2(0,-6),45,23,c.darkened(.21))
	oval(Vector2(0,-11),44,31,c)
	oval(Vector2(-4,-17),38,24,c.lightened(.12))
	for i in [-1,0,1]:
		oval(Vector2(i*26,-12 if i else -28),8.5,7,CREAM,i*.25)
	shine(Vector2(-19,-29),4.4)

func flake(c:Color) -> void:
	for i in 6:
		var v:=Vector2.from_angle(i*PI/3)
		line(Vector2.ZERO,v*39,c.darkened(.12),8)
		line(Vector2.ZERO,v*39,c,5)
		for d in [-1,1]:line(v*22,v*22+v.rotated(d*.8)*17,c,5)
		circle(v*40,5.5,c)
	bead(Vector2.ZERO,13,c)
	shine(Vector2(-6,-6),3)

func crate(pos:Vector2,d:float) -> void:
	var rect:=Rect2(pos-Vector2.ONE*d*.46,Vector2.ONE*d*.92)
	g.plate(rect,Color("#da8a47"),d*.135,d*.045,Color("#ffcd78"),d*.093)
	for s in [-1,1]:
		line(pos+Vector2(-.32,.32*s)*d,pos+Vector2(.32,-.32*s)*d,Color("#a66236"),d*.14)
		line(pos+Vector2(-.32,.32*s)*d-Vector2(0,2),pos+Vector2(.32,-.32*s)*d-Vector2(0,2),Color("#fbb45e"),d*.11)
		for t in [-1,1]:circle(pos+Vector2(t,s)*d*.34,d*.034,Color("#8c502c"))

func acorn() -> void:
	line(Vector2(-2,-30),Vector2(7,-41),INK,6)
	leaf(Vector2(19,-35),13,.24,Color("#98c842"))
	oval(Vector2(0,8),31,35,Color("#a95832"))
	oval(Vector2(-1,5),30,33,Color("#db8b3e"))
	oval(Vector2(-3,3),25,29,Color("#efa446"))
	face(Vector2(0,15),22)
	oval(Vector2(0,-14),37,17,Color("#844231"))
	oval(Vector2(0,-19),36,18,Color("#ab613b"))
	for i in 5:
		var p:=Vector2((i-2)*12,-19)
		line(p+Vector2(-2,-3),p+Vector2(2,3),Color("#da87533f"),5.0)
	shine(Vector2(-15,-27),4)

func bubble(c:Color,popped:bool) -> void:
	if popped:
		for i in 12:arc(Vector2.ZERO,39,i*PI/6,i*PI/6+.27,Color("#f3fdff9b"),3)
		circle(Vector2.ZERO,20,Color("#327e9cd2"))
		line(Vector2(-10,0),Vector2(10,0),Color("#f2ffff"),4)
		line(Vector2(0,-10),Vector2(0,10),Color("#f2ffff"),4)
		return
	circle(Vector2(0,2),45,Color("#3a91d538"))
	circle(Vector2.ZERO,44,c.lightened(.43))
	circle(Vector2(0,-3),41.5,c.lightened(.15))
	circle(Vector2(3,-5),38,c.lightened(.33))
	circle(Vector2(6,-8),32,Color("#ffffff29"))
	arc(Vector2.ZERO,41,.48,2.02,Color("#fff6bc9c"),3)
	arc(Vector2.ZERO,41,3.27,5.13,Color("#ffffffb8"),3)
	shine(Vector2(-20,-23),6.6)
	face(Vector2(1,7),24)

func coin(v:int) -> void:
	var c:Color={1:Color("#e69a5c"),2:Color("#719dc1"),5:Color("#ffbe31")}[v]
	bead(Vector2.ZERO,46,c)
	circle(Vector2(0,-1),37,c.darkened(.19))
	circle(Vector2(0,1),35,c.lightened(.43))
	arc(Vector2.ZERO,40,3.52,4.82,Color("#fff7b9d8"),2)
	g.label(str(v),Vector2(0,0),53,INK,64)

func gem(v:int,c:Color) -> void:
	var points:=[Vector2(-29,-38),Vector2(29,-38),Vector2(44,-16),Vector2(37,26),Vector2(20,39),Vector2(-20,39),Vector2(-37,26),Vector2(-44,-16)]
	poly(points,c.darkened(.21),7)
	for i in points.size():
		poly([points[i],points[(i+1)%points.size()],Vector2.ZERO],c.lightened([.6,.35,.2,.15,.11,.14,.25,.46][i]))
	var cut:=[]
	for p in points:cut.append(p*.78)
	poly(cut,c,3)
	shine(Vector2(-25,-25),4)
	circle(Vector2.ZERO,29,c.lightened(.79))
	g.label(str(v),Vector2(0,-1),40,INK,51)

func star_cookie() -> void:
	g.star(Vector2(0,4),46,Color("#c67536"))
	g.star(Vector2.ZERO,45,Color("#fca94e"))
	g.star(Vector2(0,-3),39,Color("#ffdc76"))
	face(Vector2(0,1),21)
	shine(Vector2(-20,-9),4.7)

func mold() -> void:
	g.plate(Rect2(-47,-46,94,91),JAM,23,6,Color("#ffdb9f"),3)
	g.plate(Rect2(-42,-42,84,74),Color("#ff8474"),19,0,CLEAR,0)
	g.star(Vector2.ZERO,34,Color("#b94847"))
	g.star(Vector2(0,3),30,Color("#ffd15b"))
	line(Vector2(-9,1),Vector2(9,1),WHITE,4.5)
	line(Vector2(0,-8),Vector2(0,10),WHITE,4.5)
	shine(Vector2(-32,-32),3.6)

func timber(rect:Rect2,n:int,c:Color=Color("#f3b461")) -> void:
	var d:=rect.size.x/float(n)
	g.plate(rect,c,14,7,Color("#ffde92"),3)
	for i in n:
		var center:=rect.position+Vector2((i+.5)*d,rect.size.y*.5)
		oval(center,d*.22,rect.size.y*.21,c.darkened(.085),-.15)
		oval(center,d*.14,rect.size.y*.14,c.lightened(.08),-.15)
		for a in [-1,1]:
			var pin:=center+Vector2(a*d*.335,-rect.size.y*.265)
			circle(pin,3.4,Color("#b06738"))
			circle(pin-Vector2(0,1),2.2,Color("#ffc678"))
		if i>0:
			var p:=rect.position+Vector2(i*d,5)
			line(p,p+Vector2(0,rect.size.y-10),c.darkened(.215),2.9)

func letter(mark:String,hue:Color,stamp:bool=false) -> void:
	if stamp:
		g.plate(Rect2(-40,-40,80,80),CREAM,8,4,WHITE,3)
		for q in 6:
			for a in [-1,1]:
				for p in [Vector2((q-2.5)*13,a*38),Vector2(a*38,(q-2.5)*13)]:circle(p,6,WHITE)
		g.plate(Rect2(-34,-34,68,68),Color("#f9efde"),9,0,hue.lightened(.55),3)
	else:
		g.plate(Rect2(-46,-33,92,66),Color("#ffe3ab"),9,5,WHITE,3)
		for a in [-1,1]:line(Vector2(43*a,29),Vector2(0,-3),Color("#e6b579"),2.6)
		poly([Vector2(-41,-28),Vector2(41,-28),Vector2(0,6)],Color("#fff3cf"),4)
	symbol(mark,Vector2(0,2),52,hue)

func shape_mask(kind:String,w:float,h:float) -> Array:
	var x:=w*.5
	var y:=h*.5
	match kind:
		"triangle":return [Vector2(-x,y),Vector2.ZERO-Vector2(0,y),Vector2(x,y)]
		"sail":return [Vector2(-x,y),Vector2(x,-y),Vector2(x,y)]
		"hull":return [Vector2(-x,-y),Vector2(x,-y),Vector2(x*.62,y),Vector2(-x*.62,y)]
		"arch":
			var ar:=[Vector2(-x,y)]
			for i in 17:ar.append(Vector2(0,-y+x)+Vector2.from_angle(PI+i*PI/16.0)*x)
			ar.append(Vector2(x,y))
			return ar
	return [Vector2(-x,-y),Vector2(x,-y),Vector2(x,y),Vector2(-x,y)]

func block(info:Dictionary,p:Vector2,factor:float=1.0,ghost:bool=false) -> void:
	g.draw_set_transform(p,info.angle,Vector2(-factor if info.flip else factor,factor))
	var c:=color(info.hue) if not ghost else Color("#68636c")
	var w:float=maxf(info.w-6,9)
	var h:float=maxf(info.h-6,9)
	if info.kind=="round":
		if ghost:circle(Vector2.ZERO,w*.5,c)
		else:bead(Vector2.ZERO,w*.5,c)
	else:
		var v:=shape_mask(info.kind,w,h)
		var depth:=[]
		for point in v:depth.append(point+Vector2(0,4))
		poly(depth,c.darkened(.22),5)
		poly(v,c,5)
		var glint:=[]
		for point in v:glint.append(point*.92)
		poly(glint,c.lightened(.12 if not ghost else .04),2)
		if not ghost:
			var side:Vector2=v[0].lerp(v[1],.5)
			if info.kind=="square":side=Vector2(0,-h*.49)
			line(side*.88+Vector2(-2,0),side*.83+Vector2(2,0),Color("#ffffff75"),3)
	end()

func ship() -> void:
	line(Vector2(0,-40),Vector2(0,23),INK,5)
	poly([Vector2(-4,-38),Vector2(-30,4),Vector2(-4,4)],CREAM,3)
	poly([Vector2(5,-31),Vector2(34,4),Vector2(5,4)],Color("#ffb63c"),3)
	poly([Vector2(0,-45),Vector2(21,-39),Vector2(0,-34)],Color("#fa6964"),2)
	poly([Vector2(-42,12),Vector2(42,12),Vector2(25,37),Vector2(-25,37)],JAM,6)
	line(Vector2(-40,14),Vector2(40,14),Color("#ff8c75"),8)
	for i in [-1,0,1]:circle(Vector2(i*17,24),4,CREAM)

func tower() -> void:
	oval(Vector2(0,31),46,13,Color("#f2cf8b"))
	poly([Vector2(-15,-25),Vector2(15,-25),Vector2(23,31),Vector2(-23,31)],CREAM,4)
	for i in 2:
		var y:=i*23-10
		line(Vector2(-14-i*3,y),Vector2(14+i*3,y-4),JAM,11)
	g.plate(Rect2(-15,-34,30,20),HONEY,4,0,Color("#683e3b"),3)
	poly([Vector2(-22,-35),Vector2(22,-35),Vector2(0,-49)],JAM,4)
	line(Vector2(-22,29),Vector2(22,29),INK,5)
	line(Vector2(0,29),Vector2(0,21),INK,7)
	for a in [-1,1]:line(Vector2(a*23,-24),Vector2(a*37,-22),Color("#ffefaa"),4)

func shell() -> void:
	for i in [-2,-1,0,1,2]:
		var v:=Vector2(0,22)+Vector2.from_angle(-PI*.5+i*.49)*28
		oval(v,14,28,JAM,-i*-.49)
		oval(v+Vector2(0,-1),12.5,26,Color("#ffb59c"),i*.49)
		line(Vector2(0,24),v+Vector2(0,-8),Color("#fff2b9"),2.5)
	oval(Vector2(0,28),21.0,9.5,Color("#f68d8a"))
	bead(Vector2(0,23),10,CREAM)

func stone() -> void:
	oval(Vector2(0,11),46,28,Color("#4f566e"))
	oval(Vector2(-9,0),33,29,Color("#7786a4"))
	oval(Vector2(19,7),22,23,Color("#667795"))
	oval(Vector2(-12,-12),22,10,Color("#a9b5c9"),-.31)
	for i in 3:circle(Vector2(-11+i*7,11-i*3),2.6,Color("#586882"))

func bread(v:int) -> void:
	match v%3:
		0:
			oval(Vector2(0,3),46,34,Color("#ae562e"))
			oval(Vector2(0,-2),46,33,Color("#ee903e"))
			oval(Vector2(0,-8),43,27,Color("#ffbd62"))
			for i in [-1,0,1]:oval(Vector2(15*i,-17),4.3,12,CREAM,.5)
			face(Vector2(0,7),22)
		1:
			bead(Vector2.ZERO,43,Color("#dc813e"))
			circle(Vector2(0,-3),38,Color("#fe99b6"))
			for i in 12:
				var p:=Vector2.from_angle(i*PI/6)*27
				line(p,p+Vector2.from_angle(i*4.2)*4,color(i%6).lightened(.4),3)
			circle(Vector2.ZERO,15,Color("#a1532f"))
			circle(Vector2(0,2),11,CREAM)
		_:
			poly([Vector2(-33,-4),Vector2(33,-4),Vector2(25,35),Vector2(-25,35)],Color("#9f5c35"),5)
			for i in 5:line(Vector2((i-2)*12,-5),Vector2((i-2)*10,32),Color("#e49a5e"),5)
			for i in 3:oval(Vector2(0,-4-i*11),38-i*8,13,Color("#fff1dd"))
			bead(Vector2(0,-39),10,Color("#e85a5b"))

func sprite(icon:String,at:Vector2,d:float,hue:int=0,value:int=0,angle:float=0.0,used:bool=false,meta:Dictionary={}) -> void:
	if d<=.1:return
	if sprites!=null and sprites.place(self,icon,at,d,hue,angle,used):return
	var c:=color(hue)
	begin(at,d,angle)
	match icon:
		"apple":apple(Color("#ef4c3c") if hue==0 else Color("#fa6851"))
		"carrot":carrot()
		"cookie":cookie()
		"rabbit","bear","cat","squirrel":animal(icon,used)
		"ball","triangle","square","paint":symbol(icon,Vector2.ZERO,91,c)
		"mushroom":mushroom(c)
		"flower":flower(c)
		"wing":wing(c)
		"leaf":leaf(Vector2.ZERO,46,-.66,c)
		"firefly":firefly(used)
		"number":
			bead(Vector2.ZERO,46,Color("#fff0c1") if not used else Color("#8cdbab"))
			g.label(str(value),Vector2(0,-1),53,INK,72)
		"gem":gem(value,c)
		"crate":crate(Vector2.ZERO,96)
		"acorn":acorn()
		"flake":flake(c)
		"bubble":bubble(c,used)
		"star_cookie":star_cookie()
		"mold":mold()
		"coin":coin(value)
		"ship":ship()
		"tower":tower()
		"shell":shell()
		"rock":stone()
		"letter","stamp":letter(meta.mark,c,icon=="stamp")
		"bread":bread(value)
		"pumpkin":pumpkin()
		"hamper":hamper()
		"package":package_box()
		"arrow":
			bead(Vector2.ZERO,46,SKY,false)
			line(Vector2(0,-20),Vector2(0,21),WHITE,9)
			line(Vector2(0,-20),Vector2(-17,-4),WHITE,9)
			line(Vector2(0,-20),Vector2(17,-4),WHITE,9)
	end()

func pumpkin() -> void:
	line(Vector2(-3,-21),Vector2(5,-41),Color("#78853c"),8)
	leaf(Vector2(17,-32),15,-.3,Color("#75ac4c"))
	oval(Vector2(0,6),45,33,Color("#bc532d"))
	for side in [-1,1]:
		oval(Vector2(23*side,3),21,30,Color("#f78031"),.18*side)
		oval(Vector2(14*side,3),18,32,Color("#d5682d"),.09*side)
		oval(Vector2(12*side,2),17,30,Color("#ff9f36"),.08*side)
	oval(Vector2.ZERO,13,33,Color("#ffb745"))
	shine(Vector2(-22,-15),4)
	face(Vector2(0,12),22)

func hamper() -> void:
	arc(Vector2(0,-4),33,PI,TAU,Color("#a7602d"),7)
	for i in 3:
		var p:=Vector2((i-1)*25,-10-(i%2)*9)
		bead(p,16,[JAM,Color("#83c354"),Color("#f4a140")][i])
		leaf(p+Vector2(4,-14),7,-.44)
	poly([Vector2(-40,0),Vector2(40,0),Vector2(30,34),Vector2(-30,34)],Color("#c47937"),8)
	for i in 5:
		var dx:=float(i-2)
		line(Vector2(dx*14,3),Vector2(dx*12,31),Color("#efa95b"),9)
	line(Vector2(-39,1),Vector2(39,1),Color("#ffd270"),10)
	line(Vector2(-30,31),Vector2(30,31),Color("#eaa457"),6)

func package_box() -> void:
	g.plate(Rect2(-34,-21,68,58),Color("#de6053"),9,3,Color("#ffc7a5"),2)
	g.plate(Rect2(-41,-24,82,20),Color("#ff8373"),8,3,Color("#ffa89b"),2)
	line(Vector2(0,-22),Vector2(0,32),HONEY,12)
	for d in [-1,1]:
		oval(Vector2(15*d,-30),16,10,HONEY,-d*.48)
		oval(Vector2(15*d,-30),10,5,Color("#de7832"),-d*.48)
	bead(Vector2(0,-24),8,HONEY)
