extends "res://math/clay.gd"
## 书中道具沿用数学小镇的软陶笔触。角色、窗扇、船、钟等用相互独立的厚纸片组合。
const ClockPage=preload("res://math/tales/festival.gd")
const INHERITED:=["apple","carrot","cookie","rabbit","bear","cat","squirrel","mushroom","flower",
	"wing","leaf","firefly","number","crate","flake","bubble","star_cookie","mold","ship","tower",
	"shell","rock","bread","arrow"]
const ROSE:=Color("#ed6870")
const MINT:=Color("#28b69d")
const PLUM:=Color("#9564c0")
const SUGAR:=Color("#fff9e9")
const WALNUT:=Color("#784432")
const COCOA:=Color("#59384a")
const TEAL:=Color("#247d8d")
const WOOD:=Color("#c88245")

func paint(mark:Dictionary,p:Vector2,previous:Dictionary,progress:float) -> void:
	var k:String=mark.kind
	var d:float=mark.d
	var hue:int=mark.hue
	var n:int=mark.n
	var m:Dictionary=mark.meta
	if k.begins_with("_"):
		match k:
			"_plate":g.plate(Rect2(p-m.size*.5,m.size),m.c,m.r,m.depth,m.rim,m.b)
			"_oval":oval(p,d,m.y,m.c,m.angle)
			"_disk":circle(p,d,m.c)
			"_line":line(p,m.to,m.c,d)
			"_arc":arc(p,d,m.a,m.b,m.c,m.w)
			"_text":g.label(m.s,p,roundi(d),m.c,m.limit)
			"_dots":dots(p,n,d,m.c,m.span,m.cap)
			"_shadow":shadow(p,d,m.depth)
		return
	var a:float=m.get("angle",0.0)
	if m.get("sway",false) and motion:
		a+=.027*sin(time*2.7+p.x*.016)
		p.y+=2.2*cos(time*2+p.x*.026)
	if k in INHERITED:
		sprite(k,p,d,hue,n,a,m.get("used",false),m)
		return
	if k=="snow_friend":
		var tilt:=.10*sin(time*2.8+n) if motion else 0.0
		var scale:=Vector2(-1 if m.mirror==1 else 1,-1 if m.mirror==0 else 1)
		g.draw_set_transform(p,-tilt if m.mirror>=0 else tilt,scale*d*.01)
		flake(color(hue))
		circle(Vector2.ZERO,18,SUGAR)
		face(Vector2.ZERO,17,m.joy)
		end()
		return
	if k=="patch":
		_patch(p,m.size,color(hue),n)
		return
	if k=="piece":
		block({"angle":0.0,"hue":hue,"flip":m.flip,"kind":m.kind,"w":m.size.x,"h":m.size.y},p,1,m.ghost)
		return
	if k=="board":
		var size:=Vector2(d*n,52)
		timber(Rect2(p-size*.5,size),n,[Color("#eb9652"),Color("#eeb14b"),Color("#dd8147")][hue])
		return
	if k=="clock":
		var minutes:float=n
		if not previous.is_empty():minutes=lerpf(previous.n,n,progress)
		_clock(p,d,minutes,m.hour_only)
		return
	if k=="boat_trip":
		if m.has("voyage") and not previous.is_empty() and progress<1:
			var route:Array=m.voyage
			var t:=progress*(route.size()-1)
			var i:=mini(floori(t),route.size()-2)
			p=route[i].lerp(route[i+1],t-i)
		sprite("ship",p,d,hue,n,a)
		return
	begin(p,d,a)
	var c:=color(hue)
	match k:
		"oak":_oak()
		"basket_back":_basket(false)
		"basket_front":_basket(true)
		"cart":_cart(false)
		"cart_lip":_cart(true)
		"hedgehog":_hedgehog(m.get("used",false))
		"person_star":_person_star(m.get("used",false))
		"wind":_wind()
		"badge":_badge(n)
		"cup":_cup(n)
		"mat":_mat(hue)
		"glass_hint":_glass_hint(n,m.texture)
		"glass":_glass(n,m.get("ghost",false))
		"sun":_sun()
		"ladybug":_ladybug()
		"folded":_folded(c)
		"drop":_drop(c)
		"bud":_bud()
		"star":_star()
		"moon":_moon()
		"plus","minus":_button(k,c)
		"undo":
			bead(Vector2.ZERO,44,c,false)
			return_arrow(Vector2.ZERO,true)
		"fish":_fish(c,m.get("used",false))
		"lily":_lily()
		"lamp":_lamp(m.lit)
		"pony":_pony(m.get("used",false))
		"flag":_flag(c)
		"engine":_engine()
		"wagon":_wagon(c,n,m.get("doubled",false))
		"gems":_gems(c,n)
		"lights":_lights(n,m.lit)
		"bow":_bow(c)
		"hippo":_hippo(m.get("used",false))
		"hull":_hull(c)
		"house":_house(n,m.lit)
		"pinecone":_pinecone()
		"sack":_sack(c,m.closed)
		"veil":_veil(c)
		"seal":_seal(m.used)
		"money":_money(n)
		"helm":_helm()
		"stamp_blank":_stamp_blank()
		"invite":_invite(n)
		"bird":_bird(c)
		"floor":_floor(c)
		"roof":_roof(c)
		"scoop":_scoop(n)
		"weight_tower":_weight_tower(n)
		"weight":_weight(n)
		"snips":_snips()
		"bell":_bell()
		"time_arrow":_time_arrow()
		"pie":_pie()
		"portion":_portion(n)
		"slice":_portion(4)
		"weather":_weather(n)
		"radio":_radio(m.lit)
	end()

func paw(p:Vector2,scale:float) -> void:
	begin(p,scale*100,-.51)
	for t in [1,0]:
		var rim:=Color("#814d42") if t else Color("#fff2d2")
		oval(Vector2(2,4),17+t*3,17+t*3,rim)
		line(Vector2(-10,1),Vector2(-10,-22),rim,11+t*5)
		line(Vector2(-2,1),Vector2(-2,-9),rim,9+t*5)
		line(Vector2(7,2),Vector2(7,-7),rim,9+t*5)
		line(Vector2(13,4),Vector2(15,-1),rim,8+t*5)
		line(Vector2(-11,11),Vector2(-23,3),rim,10+t*5)
	line(Vector2(-7,20),Vector2(12,20),TEAL,10)
	line(Vector2(-6,18),Vector2(10,18),MINT,4)
	end()

func _oak() -> void:
	for i in [-1,1]:
		line(Vector2(0,18),Vector2(28*i,-11),WALNUT,9)
		line(Vector2(0,18),Vector2(28*i,-11),WOOD,6.5)
	line(Vector2(0,44),Vector2(0,1),WALNUT,15)
	line(Vector2(-1,43),Vector2(-1,1),WOOD,12)
	line(Vector2(-3,37),Vector2(-3,18),Color("#ebb060"),2)
	for j in [-1,1]:
		line(Vector2(-1,38),Vector2(j*13,45),WOOD,6)
	for pos in [Vector2(-25,-5),Vector2(26,-6),Vector2(-5,-26),Vector2(9,-19),Vector2(0,-2)]:
		var size:=23 if pos.x==-5 else 22
		oval(pos+Vector2(0,2),size+1,size*.91,Color("#318866"))
		oval(pos,size,size*.94,Color("#6db864"))
		oval(pos-Vector2(2,4),size-2,size*.72,Color("#8ccd65"))
	for pos in [Vector2(-19,-31),Vector2(-39,-16),Vector2(-11,10),Vector2(27,-26),Vector2(38,-2)]:
		leaf(pos,7,.7 if pos.x<0 else -.7,Color("#b8de68"))
		oval(pos-Vector2(3,5),1.7,2.4,Color("#fff8ac"),.5)

func _basket(front:bool) -> void:
	if not front:
		arc(Vector2(0,-1),32,PI,TAU,WALNUT,4.5)
		arc(Vector2(0,-2),32,PI,TAU,Color("#e7a052"),3.4)
		oval(Vector2(0,7),46,16,Color("#995032"))
		oval(Vector2(0,5),45,14,Color("#bd713f"))
		return
	poly([Vector2(-43,7),Vector2(43,7),Vector2(35,25),Vector2(-35,25)],WALNUT,3)
	poly([Vector2(-43,6),Vector2(43,6),Vector2(35,23),Vector2(-35,23)],WOOD,3)
	for i in range(-4,5):
		line(Vector2(i*9.4,9),Vector2(i*8.3,23),Color("#edab5b"),4)
	line(Vector2(-37,15),Vector2(37,15),Color("#f3bd6b"),2)
	line(Vector2(-43,7),Vector2(43,7),Color("#ad5c37"),5)
	line(Vector2(-43,5),Vector2(43,5),Color("#ffd378"),4)
	line(Vector2(-31,4),Vector2(-17,4),Color("#fff0bd"),1.5)

func _cart(lip:bool) -> void:
	if not lip:
		for x in [-26,26]:
			bead(Vector2(x,23),10,COCOA,false)
			bead(Vector2(x,23),6,HONEY,false)
			circle(Vector2(x,23),2,WALNUT)
		g.plate(Rect2(-43,-29,86,47),Color("#72bde0"),10,2,TEAL,2)
		return
	g.plate(Rect2(-44,2,88,16),Color("#ef635f"),5,2,Color("#ffa072"),1)
	line(Vector2(-37,6),Vector2(37,6),Color("#ffd393"),1.6)
	for x in [-37,37]:circle(Vector2(x,12),1.9,WALNUT)

func _hedgehog(joy:bool) -> void:
	var z:=Vector2(0,-2)
	for j in 13:
		var a:=PI*.84+j*PI*1.32/12
		var axis:=Vector2.from_angle(a)
		var p:=z+axis*32
		oval(p,18,9,WALNUT,a)
		oval(p-Vector2(0,3),16,8,Color("#b86b40"),a)
	oval(z,44,38,WALNUT)
	oval(z,41,36,Color("#ad603a"))
	for s in [-1,1]:
		circle(Vector2(28*s,-9),11,Color("#e7a06e"))
		circle(Vector2(28*s,-10),7,Color("#f3c7a4"))
	oval(Vector2(0,11),36,29,Color("#d98758"))
	oval(Vector2(0,7),36,29,Color("#ffddb0"))
	oval(Vector2(0,15),18,14,SUGAR)
	face(Vector2(0,8),25,joy)
	bead(Vector2(0,9),5,COCOA,false)
	for s in [-1,1]:oval(Vector2(s*20,32),10,6,Color("#f4b373"))

func _person_star(joy:bool) -> void:
	g.star(Vector2(0,4),46,Color("#d57c3d"))
	g.star(Vector2.ZERO,46,HONEY)
	g.star(Vector2(0,-3),39,Color("#ffe182"))
	shine(Vector2(-19,-8),4)
	face(Vector2(0,4),26,joy)
	for x in [-14,14]:bead(Vector2(x,34),8,ROSE,false)
	bead(Vector2(0,1),4,Color("#ed8f60"),false)

func _wind() -> void:
	for p in [Vector2(-19,4),Vector2(0,-9),Vector2(23,8)]:
		circle(p+Vector2(0,4),21,Color("#7fc9d8"))
	for p in [Vector2(-19,4),Vector2(0,-9),Vector2(23,8)]:circle(p,21,Color("#d6f4eb"))
	face(Vector2(1,5),22,true)
	line(Vector2(-46,22),Vector2(-14,22),TEAL,3)
	arc(Vector2(-14,14),8,PI*1.1,PI*2.5,TEAL,3)
	line(Vector2(-30,33),Vector2(19,33),Color("#6fc0cf"),3)
	arc(Vector2(20,26),7,PI*1.4,PI*2.5,Color("#6fc0cf"),3)

func _badge(n:int) -> void:
	match n:
		0:symbol("triangle",Vector2.ZERO,81,ROSE)
		1:symbol("square",Vector2.ZERO,82,SKY)
		2:symbol("ball",Vector2.ZERO,80,MINT)
		3:g.star(Vector2.ZERO,43,PLUM)

func _cup(n:int) -> void:
	var trim:Color=[ROSE,SKY,MINT,PLUM][n]
	arc(Vector2(31,0),13,-PI*.59,PI*.59,COCOA,10)
	arc(Vector2(31,-2),13,-PI*.59,PI*.59,trim,7)
	g.plate(Rect2(-36,-24,68,54),Color("#ffecc5"),15,5,trim,4)
	oval(Vector2(-2,-23),34,11,trim)
	oval(Vector2(-2,-24),28,8,Color("#ac5935"))
	oval(Vector2(-5,-25),20,5,Color("#cb8453"))
	var p:=Vector2(-2,7)
	if n==3:g.star(p,17,PLUM)
	else:symbol(["triangle","square","ball"][n],p,35,[ROSE,SKY,MINT][n])
	shine(Vector2(-24,-8),3.5)

func _mat(hue:int) -> void:
	var c:Color=[Color("#70b852"),MINT,Color("#9ed554"),Color("#4dba88")][hue]
	leaf(Vector2.ZERO,48,-.31,c)
	for i in [-1,1]:
		for j in [-1,0,1]:
			var p:=Vector2(j*16,-j*5)
			line(p,p+Vector2(8,i*12),c.lightened(.44),2.2)

func _glass_hint(n:int,pattern:bool) -> void:
	if pattern:
		g.plate(Rect2(-41,-40,82,80),SUGAR,20,1,WALNUT,4)
		_pattern(n,COCOA)
	elif n==0:
		circle(Vector2.ZERO,42,WALNUT)
		circle(Vector2.ZERO,37,SUGAR)
	else:g.plate(Rect2(-39,-39,78,78),SUGAR,8,1,WALNUT,4)

func _pattern(n:int,c:Color) -> void:
	if n==0:
		for x in [-15,15]:
			for y in [-15,15]:circle(Vector2(x,y),7,c)
	else:
		for j in [-17,0,17]:line(Vector2(-22,j),Vector2(22,j),c,7)

func _glass(n:int,ghost:bool) -> void:
	var c:Color=ROSE if n%2==0 else Color("#317ec4")
	if ghost:c=Color("#f5e8c0")
	if n<2:
		circle(Vector2(0,3),45,WALNUT)
		bead(Vector2.ZERO,43,c)
	else:
		g.plate(Rect2(-41,-41,82,82),c,8,5,WALNUT,3)
		shine(Vector2(-31,-30),3.5)
	_pattern(n%2,WALNUT if ghost else SUGAR)

func _sun() -> void:
	for i in 11:
		var ray:=Vector2.from_angle(TAU*i/11)
		line(ray*35,ray*44,Color("#efa942"),7)
	bead(Vector2.ZERO,31,HONEY)
	face(Vector2.ZERO,21,true)

func _ladybug() -> void:
	oval(Vector2.ZERO,40,39,COCOA)
	oval(Vector2(-6,0),35,38,ROSE)
	arc(Vector2(-36,-3),35,-.8,.8,WALNUT,4)
	for i in [-1,1]:
		circle(Vector2(-19,i*16),7,COCOA)
		circle(Vector2(4,i*20),6,COCOA)
		line(Vector2(29,i*10),Vector2(42,i*25),COCOA,3)
	bead(Vector2(22,0),22,COCOA)
	circle(Vector2(32,-7),5,SUGAR)
	circle(Vector2(33,-6),2,COCOA)
	shine(Vector2(-22,-25),6)

func _drop(c:Color) -> void:
	poly([Vector2(-29,-2),Vector2(0,-42),Vector2(29,-2)],c.darkened(.18),5)
	circle(Vector2(0,10),32,c.darkened(.18))
	poly([Vector2(-28,0),Vector2(0,-42),Vector2(26,0)],c,4)
	circle(Vector2(0,7),31,c)
	circle(Vector2(-4,6),24,c.lightened(.18))
	shine(Vector2(-14,-6),7)

func _folded(c:Color) -> void:
	oval(Vector2(0,16),19,29,WOOD)
	oval(Vector2(0,14),18,28,SUGAR)
	face(Vector2(0,22),15)
	oval(Vector2(0,-13),28,30,c.darkened(.22))
	oval(Vector2(-2,-16),26,27,c)
	for x in [-14,0,14]:
		oval(Vector2(x,-12 if x else -24),5.5,7,SUGAR)
	shine(Vector2(-13,-28),4)

func _bud() -> void:
	oval(Vector2.ZERO,24,37,ROSE)
	oval(Vector2(-6,-4),16,31,ROSE.lightened(.24))
	for a in [-1,1]:leaf(Vector2(15*a,19),28,a*-.76,Color("#6ab762"))

func _star() -> void:
	g.star(Vector2(0,3),44,Color("#d68036"))
	g.star(Vector2.ZERO,44,HONEY)
	g.star(Vector2(0,-3),36,Color("#fff3a0"))
	shine(Vector2(-13,-10),4)

func _moon() -> void:
	arc(Vector2(5,-6),34,PI*.38,PI*1.42,Color("#cb873a"),23)
	arc(Vector2(5,-9),34,PI*.38,PI*1.42,HONEY,21)
	arc(Vector2(5,-10),34,PI*.41,PI*1.37,Color("#ffed85"),13)
	shine(Vector2(-33,-14),5)

func _button(k:String,c:Color) -> void:
	bead(Vector2.ZERO,43,c,false)
	line(Vector2(-20,0),Vector2(20,0),WHITE,9)
	if k=="plus":line(Vector2(0,-20),Vector2(0,20),WHITE,9)

func _clock(p:Vector2,d:float,minutes:float,hour_only:bool) -> void:
	var r:=d*.5
	circle(p+Vector2(0,5),r,WALNUT)
	circle(p,r,WOOD)
	circle(p,r-7,HONEY)
	circle(p,r-13,WALNUT)
	circle(p,r-16,SUGAR)
	for i in 60:
		var axis:=ClockPage.direction(i,60.0)
		var major:=i%5==0
		line(p+axis*(r-19),p+axis*(r-25 if major else r-21),COCOA if major else WOOD,4 if major else 1.8)
		if major:g.label(str(12 if i==0 else i/5),p+axis*ClockPage.RIM,26,COCOA,41)
	# 分针、时针共用总分钟数，每一分钟分别前进六度、半度。
	# 第一幕练习单独摆放短针，长针始终留在十二。
	var minute_dir:=Vector2.UP if hour_only else ClockPage.direction(minutes,60.0)
	var hour_dir:=ClockPage.direction(minutes,720.0)
	line(p-minute_dir*17,p+minute_dir*103,TEAL,10)
	line(p-minute_dir*16,p+minute_dir*102,SKY,6)
	var nose:=p+minute_dir*103
	for s in [-1,1]:line(nose,nose-minute_dir.rotated(.48*s)*13,TEAL,5)
	line(p-hour_dir*12,p+hour_dir*71,WALNUT,17)
	line(p-hour_dir*11,p+hour_dir*70,ROSE,13)
	circle(p+hour_dir*67,4,SUGAR)
	bead(p,14,HONEY)

func _fish(c:Color,sleeping:bool) -> void:
	for s in [-1,1]:
		oval(Vector2(-32,s*12),20,11,c.darkened(.15),s*-.85)
		oval(Vector2(-34,s*13),17,9,c.lightened(.12),s*-.85)
		oval(Vector2(2,s*22),15,11,c.darkened(.05),s*.46)
	oval(Vector2(6,2),37,30,c.darkened(.2))
	oval(Vector2(6,-1),36,29,c)
	oval(Vector2(13,-1),28,26,c.lightened(.3))
	oval(Vector2(-8,12),12,8,c.darkened(.14),-.42)
	if sleeping:
		arc(Vector2(23,-4),5,.12,PI-.12,COCOA,3)
		circle(Vector2(39,10),4,COCOA)
	else:
		circle(Vector2(23,-5),7,SUGAR)
		circle(Vector2(25,-5),4,COCOA)
		circle(Vector2(24,-7),1.7,WHITE)
		arc(Vector2(37,3),7,.58,PI-.26,COCOA,2.5)
	shine(Vector2(-3,-17),5)

func _lily() -> void:
	var points:=[Vector2(3,2)]
	for i in 27:
		var a:=.68+(TAU-.83)*i/26
		points.append(Vector2(48*cos(a),28*sin(a)))
	var shade:=[]
	for v in points:shade.append(v+Vector2(0,3))
	poly(shade,Color("#287c66"),1.8)
	poly(points,Color("#61ba6b"),1.4)
	for i in 6:
		var a:=.88+.93*i
		line(Vector2.ZERO,Vector2(41*cos(a),22*sin(a)),Color("#a0d56a"),2)
	oval(Vector2(-27,-12),7,3,Color("#d6f193"),-.54)

func _lamp(lit:bool) -> void:
	var fill:=Color("#ffda57") if lit else Color("#7c759c")
	if lit:circle(Vector2.ZERO,51,Color("#ffde752a"))
	g.plate(Rect2(-14,-42,28,83),COCOA,8,3,WALNUT,1)
	g.plate(Rect2(-32,-34,64,65),fill,21,4,COCOA,4)
	oval(Vector2(0,-1),23,30,fill.lightened(.28))
	for s in [-1,1]:
		line(Vector2(-22,s*34),Vector2(22,s*34),HONEY,8)
	if not lit:shine(Vector2(-16,-17),5)

func _pony(joy:bool) -> void:
	oval(Vector2(-16,9),30,28,WALNUT)
	for n in 5:
		oval(Vector2(-20-6*sin(n),-21+n*12),17,13,Color("#b85d3e"),-.4)
	for s in [-1,1]:
		oval(Vector2(16*s,-34),9,17,WALNUT,s*.34)
		oval(Vector2(16*s,-33),6,12,Color("#efb479"),s*.34)
	oval(Vector2(3,2),33,38,WALNUT)
	oval(Vector2(3,-2),32,37,Color("#e29560"))
	oval(Vector2(4,-7),10,29,Color("#ffce91"))
	oval(Vector2(7,17),34,23,Color("#db825d"))
	oval(Vector2(7,14),34,21,Color("#ffeac0"))
	face(Vector2(4,0),32,joy)
	for s in [-1,1]:
		oval(Vector2(7+14*s,11),3,5,WALNUT,s*-.36)
		oval(Vector2(4+s*24,36),9,7,COCOA)
	for j in 3:oval(Vector2(-14+j*12,-32),9,15,Color("#98492e"),.71)
	line(Vector2(-19,27),Vector2(-23,36),MINT,6)
	bead(Vector2(-21,33),5,HONEY)

func _flag(c:Color) -> void:
	line(Vector2(-26,44),Vector2(-26,-41),WALNUT,7)
	bead(Vector2(-26,-40),7,HONEY)
	poly([Vector2(-22,-31),Vector2(39,-10),Vector2(-22,13)],c,6)
	line(Vector2(-15,-26),Vector2(15,-16),c.lightened(.33),4)

func _engine() -> void:
	for x in [-29,-6,21]:
		bead(Vector2(x,28),13,COCOA)
		bead(Vector2(x,28),7,HONEY)
	g.plate(Rect2(-43,-31,40,51),MINT,7,3,TEAL,3)
	g.plate(Rect2(-37,-26,27,27),Color("#c5f3f2"),6,2,TEAL,2)
	line(Vector2(-47,-33),Vector2(0,-33),ROSE,9)
	g.plate(Rect2(16,-31,15,31),PLUM,3,0,COCOA,2)
	line(Vector2(13,-30),Vector2(34,-30),HONEY,8)
	g.plate(Rect2(-10,-14,52,33),ROSE,14,4,WALNUT,2)
	bead(Vector2(34,-1),11,HONEY)
	line(Vector2(-43,20),Vector2(43,20),WALNUT,7)
	line(Vector2(-44,18),Vector2(44,18),HONEY,5)
	face(Vector2(-22,-10),13,true)

func _wagon(c:Color,n:int,doubled:bool) -> void:
	for x in [-27,27]:
		bead(Vector2(x,29),10,COCOA,false)
		bead(Vector2(x,29),5,HONEY,false)
	line(Vector2(-47,21),Vector2(47,21),WALNUT,5)
	g.plate(Rect2(-43,-27,86,48),c,8,4,c.darkened(.24),2)
	line(Vector2(-43,-27),Vector2(43,-27),c.lightened(.4),5)
	for i in n:
		var x:float=(i-(n-1)*.5)*15
		if doubled:
			for y in [-17,-8]:circle(Vector2(x,y),3.7,SUGAR)
		else:
			g.plate(Rect2(x-5.5,-21,11,14),SUGAR,3,1,c.darkened(.22),1)
	oval(Vector2(0,8),21,12,SUGAR)
	g.label(str(n*2 if doubled else n),Vector2(0,7),20,COCOA,36)

func _gems(c:Color,n:int) -> void:
	g.plate(Rect2(-43,-55,86,110),Color("#ffce83"),11,4,WOOD,4)
	for j in n:
		for x in [-14,14]:
			var p:=Vector2(x,38-j*19)
			poly([p+Vector2(-10,0),p+Vector2(0,-8),p+Vector2(10,0),p+Vector2(0,8)],c.darkened(.18),2)
			poly([p+Vector2(-9,-1),p+Vector2(0,-8),p+Vector2(9,-1),p+Vector2(0,5)],c,1)
			line(p+Vector2(-5,-2),p+Vector2(-1,-5),WHITE,2)

func _lights(n:int,lit:bool) -> void:
	g.plate(Rect2(-67,-42,134,84),Color("#453c65"),18,4,HONEY if lit else PLUM,5)
	g.label(str(n),Vector2(0,-15),35,SUGAR,45)
	for i in n:bead(Vector2((i-(n-1)*.5)*19,17),8,HONEY if lit else Color("#b6b9d7"),true)

func _bow(c:Color) -> void:
	for a in [-1,1]:
		var p:=Vector2(21*a,-7)
		line(Vector2.ZERO,Vector2(16*a,31),c.darkened(.18),15)
		oval(p,23,16,c.darkened(.21),-.49*a)
		oval(p-Vector2(0,4),23,15,c,-.49*a)
		oval(p-Vector2(0,5),12,7,c.lightened(.32),-.49*a)
	bead(Vector2.ZERO,12,HONEY)

func _hippo(joy:bool) -> void:
	var skin:=Color("#82a5cd")
	for x in [-29,29]:
		bead(Vector2(x,-30),11,skin)
		circle(Vector2(x,-31),6,ROSE.lightened(.48))
	oval(Vector2(0,-4),39,35,Color("#517ea7"))
	oval(Vector2(0,-8),38,32,skin)
	for x in [-15,15]:
		if joy:arc(Vector2(x,-16),5,PI,TAU,COCOA,3)
		else:
			circle(Vector2(x,-17),5,COCOA)
			circle(Vector2(x-1,-18),1.8,SUGAR)
	oval(Vector2(0,14),44,23,Color("#466d9b"))
	oval(Vector2(0,11),44,24,skin.lightened(.36))
	for x in [-14,14]:
		oval(Vector2(x,6),4,6,Color("#5c7795"))
		g.plate(Rect2(x-5,23,10,13),SUGAR,4,2,WHITE,1)
	arc(Vector2(0,18),11,.25,PI-.25,COCOA,3)
	shine(Vector2(-28,-3),4)

func _hull(c:Color) -> void:
	var shape:=[Vector2(-49,-10),Vector2(49,-10),Vector2(37,9),Vector2(-37,9)]
	poly(shape,c.darkened(.3),2)
	poly([Vector2(-47,-10),Vector2(47,-10),Vector2(36,6),Vector2(-36,6)],c,2)
	line(Vector2(-48,-10),Vector2(48,-10),WALNUT,3.8)
	line(Vector2(-48,-11),Vector2(48,-11),Color("#ffcf7e"),2.8)
	for x in [-30,-15,0,15,30]:
		circle(Vector2(x,-2),4.5,WALNUT)
		circle(Vector2(x,-2),3.4,Color("#d8f4fa"))
		circle(Vector2(x-1,-3),1.2,WHITE)
	line(Vector2(-34,5),Vector2(34,5),c.lightened(.42),1.4)

func _house(n:int,lit:bool) -> void:
	var fill:=Color("#ee9d49") if n==0 else Color("#e0a263")
	var width:=44 if n==0 else 34
	g.plate(Rect2(-width,-27,width*2,63),fill,10,3,WALNUT,2)
	for i in 5:
		line(Vector2(-width+4,-15+i*10),Vector2(width-4,-15+i*10),Color("#c27c42"),1.6)
	g.plate(Rect2(-25,-10,50,45),Color("#ffde78") if lit else WALNUT,16,2,PALETTE[0] if n==0 else TEAL,2)
	g.plate(Rect2(-22,-19,44,14),SUGAR,6,1,WOOD,1)
	if n==0:
		poly([Vector2(-49,-25),Vector2(49,-25),Vector2(0,-48)],WALNUT,4)
		poly([Vector2(-49,-28),Vector2(49,-28),Vector2(0,-51)],ROSE,4)
		line(Vector2(-44,-28),Vector2(-1,-48),ROSE.lightened(.34),3)
	else:
		for i in [-1,0,1]:g.plate(Rect2(i*24-9,-48,18,24),TEAL,4,3,WALNUT,1)
		line(Vector2(-37,-27),Vector2(37,-27),MINT,8)
		if lit:bead(Vector2(0,-36),6,HONEY)
	line(Vector2(-39,35),Vector2(39,35),WALNUT,5)
	line(Vector2(-39,33),Vector2(39,33),Color("#ffd487"),3)

func _pinecone() -> void:
	line(Vector2(0,-24),Vector2(4,-41),WALNUT,6)
	leaf(Vector2(17,-38),15,-.37,Color("#92c956"))
	oval(Vector2(0,3),33,39,WALNUT)
	for row in 4:
		var count:int=[2,3,3,2][row]
		var width:float=[11.0,12.0,12.0,11.0][row]
		for j in count:
			var p:=Vector2((j-(count-1)*.5)*20,-20+row*15)
			var tint:Color=Color("#ce7040") if (j+row)%2 else Color("#eb9252")
			oval(p,width,14,WALNUT)
			oval(p-Vector2(0,3),width-1,12,tint)
			arc(p,8,PI*1.1,PI*1.84,tint.lightened(.46),2.4)

func _sack(c:Color,closed:bool) -> void:
	oval(Vector2(0,8),46,37,c.darkened(.25))
	oval(Vector2(0,5),45,36,c)
	oval(Vector2(-4,3),36,31,c.lightened(.23))
	if closed:
		poly([Vector2(-23,-41),Vector2(22,-42),Vector2(9,-22),Vector2(-10,-22)],c,4)
		line(Vector2(-17,-25),Vector2(17,-25),HONEY,5)
		for a in [-1,1]:
			oval(Vector2(a*8,-26),8,5,SUGAR,-a*.5)
			oval(Vector2(a*8,-26),5,3,WOOD,-a*.5)
		bead(Vector2(0,-26),5,ROSE,false)
		face(Vector2(0,0),18,true)
	else:
		oval(Vector2(0,-17),41,20,c.darkened(.25))
		oval(Vector2(0,-20),40,19,c.lightened(.48))
		oval(Vector2(0,-19),35,15,WALNUT)
		for x in [-32,32]:
			line(Vector2(x,-8),Vector2(x,21),HONEY,3)
			bead(Vector2(x,23),4,Color("#fff2aa"))

func _veil(c:Color) -> void:
	animal("cat",false)
	circle(Vector2.ZERO,45,Color("#89d7f079"))
	arc(Vector2.ZERO,45,0,TAU,c,4)
	arc(Vector2.ZERO,41,PI*.91,PI*1.49,SUGAR,4.1)
	arc(Vector2.ZERO,41,PI*.04,PI*.54,Color("#d5ffef"),5.5)
	shine(Vector2(-24,-23),6)

func _seal(joy:bool) -> void:
	for s in [-1,1]:
		oval(Vector2(30*s,28),21,9,Color("#5689bb"),s*.63)
		oval(Vector2(31*s,25),20,8,Color("#95b6de"),s*.63)
	oval(Vector2(0,12),31,35,Color("#4a74a8"))
	oval(Vector2(0,9),30,33,Color("#82accd"))
	oval(Vector2(0,19),20,22,Color("#e6f5f1"))
	oval(Vector2(0,-16),32,26,Color("#6392be"))
	oval(Vector2(0,-19),32,26,Color("#a4c9ea"))
	oval(Vector2(0,-10),21,15,SUGAR)
	face(Vector2(0,-18),25,joy)
	oval(Vector2(0,-18),6,4,COCOA)
	for x in [-1,1]:
		for j in 3:
			line(Vector2(x*14,-12+3*j),Vector2(x*36,-16+7*j),WALNUT,1.8)
	shine(Vector2(-14,-34),3.2)

func _money(n:int) -> void:
	coin(n)
	# 圆底的凸点和面值一一对应，即使看不懂数字，也能数出一枚硬币值多少。
	dots(Vector2(0,29),n,8.8,COCOA)

func _helm() -> void:
	for j in 8:
		var dir:=Vector2.from_angle(TAU*j/8.0)
		line(dir*7,dir*43,WALNUT,8)
		line(dir*7,dir*41,WOOD,5)
		bead(dir*44,5.3,HONEY,false)
	arc(Vector2.ZERO,31,0,TAU,WALNUT,11)
	arc(Vector2(0,-1),31,0,TAU,Color("#dd9355"),8)
	bead(Vector2.ZERO,21,MINT,false)
	poly([Vector2(-5,-10),Vector2(10,0),Vector2(-5,10)],SUGAR,3)

func _stamp_blank() -> void:
	g.plate(Rect2(-40,-40,80,80),SUGAR,9,3,WOOD,3)
	for i in 6:
		for s in [-1,1]:
			for p in [Vector2((i-2.5)*13,s*38),Vector2(s*38,(i-2.5)*13)]:circle(p,5,SUGAR)
	g.plate(Rect2(-34,-34,68,68),Color("#fef4d6"),8,0,Color("#eab079"),2.5)

func _invite(n:int) -> void:
	g.plate(Rect2(-46,-32,92,66),Color("#ffdf9c"),10,4,WOOD,3)
	for s in [-1,1]:line(Vector2(s*40,28),Vector2(0,-7),WOOD,2)
	poly([Vector2(-42,-28),Vector2(42,-28),Vector2(0,4)],SUGAR,3)
	var tint:=ROSE if n%2==0 else Color("#3e8dc8")
	bead(Vector2.ZERO,23,tint)
	if n%2==0:
		for x in [-8,8]:
			for y in [-8,8]:circle(Vector2(x,y),4,SUGAR)
	else:
		for i in [-9,0,9]:line(Vector2(-12,i),Vector2(12,i),SUGAR,4)

func _patch(p:Vector2,size:Vector2,c:Color,n:int) -> void:
	var box:=Rect2(p-size*.5,size)
	g.plate(box,c,8,3,c.darkened(.15),2)
	var inner:=box.grow(-8)
	# 每块布只绣一圈针脚。长片中间没有接缝，孩子能看出整片与两片短布的差别。
	for side in 2:
		var x:float=inner.position.x+inner.size.x*side
		var y:float=inner.position.y+inner.size.y*side
		for j in floori(inner.size.x/12.0):
			var pt:=Vector2(inner.position.x+12*j+2,y)
			line(pt,pt+Vector2(6,0),SUGAR,2)
		for j in floori(inner.size.y/12.0):
			var pt:=Vector2(x,inner.position.y+12*j+2)
			line(pt,pt+Vector2(0,6),SUGAR,2)
	if size.x>190:return
	if n==0:
		bead(p,13,c.lightened(.46),false)
		for a in [Vector2(-4,-3),Vector2(4,3)]:circle(p+a,2.6,c.darkened(.19))
	elif n==1:
		for dx in [-39,-13,13,39]:
			var pt:=p+Vector2(dx,0)
			line(pt+Vector2(-7,13),pt+Vector2(7,-13),c.lightened(.57),7)
	else:
		for y in [-50,0,50]:
			g.star(p+Vector2(0,y),17,SUGAR)

func _bird(c:Color) -> void:
	for x in [-11,11]:
		line(Vector2(x,21),Vector2(x,42),WOOD,5)
		line(Vector2(x-7,42),Vector2(x+7,42),WOOD,5)
	oval(Vector2(-31,12),20,9,c.darkened(.21),.66)
	oval(Vector2(-30,9),20,8,c,.66)
	oval(Vector2(0,3),35,32,c.darkened(.22))
	oval(Vector2(0,0),34,30,c)
	oval(Vector2(8,6),23,23,c.lightened(.68))
	oval(Vector2(-19,7),18,12,c.lightened(.34),-.63)
	oval(Vector2(3,-26),6,13,c,-.4)
	bead(Vector2(18,-9),6,COCOA,false)
	circle(Vector2(16,-10),2,SUGAR)
	poly([Vector2(29,-6),Vector2(46,0),Vector2(29,6)],HONEY,3)
	shine(Vector2(-10,-14),4)

func _floor(c:Color) -> void:
	g.plate(Rect2(-49,-15,98,29),c,6,2,c.darkened(.2),1)
	for x in [-31,0,31]:
		g.plate(Rect2(x-9,-9,18,16),SUGAR,4,2,c.darkened(.2),1)
		line(Vector2(x,-7),Vector2(x,6),c.lightened(.38),2)
	line(Vector2(-42,-12),Vector2(42,-12),c.lightened(.35),2.5)

func _roof(c:Color) -> void:
	poly([Vector2(-49,13),Vector2(49,13),Vector2(0,-16)],c.darkened(.24),5)
	poly([Vector2(-49,10),Vector2(49,10),Vector2(0,-19)],c.lightened(.2),5)
	line(Vector2(-38,8),Vector2(0,-14),SUGAR,2)
	bead(Vector2(0,1),7,HONEY,false)

func _scoop(n:int) -> void:
	var rx:=22 if n==1 else 33
	line(Vector2(3,5),Vector2(40,-33),WALNUT,12)
	line(Vector2(2,1),Vector2(40,-36),WOOD,10)
	line(Vector2(25,-25),Vector2(36,-35),Color("#ffcb84"),3)
	var p:=Vector2(-10,13)
	oval(p+Vector2(0,6),rx,rx*.59,TEAL)
	oval(p,rx,rx*.59,SUGAR)
	oval(p-Vector2(0,1),rx*.87,rx*.45,SKY)
	for i in n:
		var spot:=p+Vector2((i-(n-1)*.5)*19,-2)
		oval(spot,6,5,SUGAR)
		shine(spot-Vector2(1,2),1.7)

func _weight_tower(n:int) -> void:
	var c:=WOOD if n==0 else Color("#7380a2")
	for j in 3:
		var y:=13+j*19-21
		if n==0:
			g.plate(Rect2(-35,y-6,70,18),c,3,2,c.darkened(.27),2)
			line(Vector2(-24,y+1),Vector2(24,y+1),c.lightened(.47),2)
		else:
			for i in [-1,1]:
				g.plate(Rect2(17*i-16,y-6,32,18),c,3,2,c.darkened(.3),2)
				line(Vector2(17*i-10,y-2),Vector2(17*i+1,y-2),c.lightened(.34),2)
	for x in [-26,0,26]:g.plate(Rect2(x-9,-36,18,24),c,3,2,c.darkened(.35),2)
	line(Vector2(-37,-16),Vector2(37,-16),c.lightened(.33),7)
	g.plate(Rect2(-9,20,18,21),WALNUT,8,1,c.lightened(.31),1)

func _weight(n:int) -> void:
	var c:Color=Color("#cf8c54") if n==1 else Color("#7798bd") if n==2 else Color("#e4a633")
	arc(Vector2(0,-21),16,PI*1.02,PI*1.98,COCOA,11)
	arc(Vector2(0,-23),16,PI*1.02,PI*1.98,c.lightened(.18),7)
	poly([Vector2(-28,-19),Vector2(28,-19),Vector2(39,36),Vector2(-39,36)],c.darkened(.32),8)
	poly([Vector2(-27,-22),Vector2(27,-22),Vector2(37,31),Vector2(-37,31)],c,6)
	g.label(str(n),Vector2(0,-2),36,COCOA,52)
	dots(Vector2(0,22),n,9.4,SUGAR)
	shine(Vector2(-21,-13),3)

func _snips() -> void:
	for side in [-1,1]:
		var dir:=Vector2(side*16,-43)
		var handle:=Vector2(-side*18,27)
		line(handle,dir,COCOA,9)
		line(handle,dir,Color("#cfe2ef"),6)
		arc(handle,14,0,TAU,ROSE,9)
	bead(Vector2.ZERO,8,HONEY)

func _bell() -> void:
	arc(Vector2(0,-26),13,PI,TAU,WALNUT,7)
	bead(Vector2(0,29),13,ROSE)
	oval(Vector2(0,-2),30,30,WOOD)
	oval(Vector2(0,-4),29,30,HONEY)
	poly([Vector2(-28,-8),Vector2(28,-8),Vector2(35,21),Vector2(-35,21)],HONEY,4)
	line(Vector2(-36,25),Vector2(36,25),WOOD,9)
	line(Vector2(-36,21),Vector2(36,21),Color("#ffe684"),8)
	shine(Vector2(-15,-17),6)
	face(Vector2(0,-1),20,true)

func _time_arrow() -> void:
	bead(Vector2.ZERO,46,MINT,false)
	arc(Vector2.ZERO,28,-PI*.37,PI*1.45,SUGAR,7)
	line(Vector2(-4,-28),Vector2(-12,-37),SUGAR,5)
	line(Vector2(-4,-28),Vector2(-15,-20),SUGAR,5)
	g.label("+1",Vector2(0,1),23,SUGAR,42)

func _pie() -> void:
	circle(Vector2(0,2),50,WOOD)
	circle(Vector2.ZERO,50,Color("#f0a74c"))
	circle(Vector2.ZERO,45,Color("#ffdf9b"))
	circle(Vector2.ZERO,41,Color("#fff2d5"))
	for i in 12:
		var axis:=Vector2.from_angle(TAU*(i+.5)/12)
		oval(axis*32,5.6,3.4,Color("#e7b072"),axis.angle())
		oval(axis*31,5,3,SUGAR,axis.angle())
	for i in 4:
		var pos:=Vector2.from_angle(PI*(.25+i*.5))*20
		bead(pos,6,ROSE)

func _portion(n:int) -> void:
	var sweep:=TAU/n
	var middle:=Vector2.from_angle(sweep*.5)
	var origin:=-middle*(21 if n==2 else 29)
	for i in 3:
		var r:=49-i*4
		var shift:=origin+Vector2(0,4 if i==0 else 0)
		var fan:=[] if n==2 else [shift]
		for j in 21:fan.append(shift+Vector2.from_angle(sweep*j/20)*r)
		poly(fan,[WOOD,Color("#efb055"),Color("#fff1cd")][i],1)
	for j in (2 if n==2 else 1):
		bead(origin+Vector2.from_angle(PI*(.25+j*.5))*24,7,ROSE)

func _weather(n:int) -> void:
	if n==0:
		_sun()
		return
	var shift:=Vector2(0,-13 if n==2 else -2)
	var c:=Color("#a2b9cd") if n==1 else Color("#8e9dbc")
	for i in 2:
		var p:=shift-Vector2(0,5*i)
		var fill:=c.darkened(.24) if i==0 else c
		oval(p+Vector2(1,8),41,17,fill)
		circle(p+Vector2(-23,3),19,fill)
		circle(p+Vector2(20,1),20,fill)
		circle(p-Vector2(0,10),24,fill)
	shine(shift-Vector2(10,26),4)
	if n==2:
		for x in [-24,0,24]:
			line(Vector2(x+4,19),Vector2(x-5,39),TEAL,8)
			line(Vector2(x+4,19),Vector2(x-5,39),SKY,4)

func _radio(lit:bool) -> void:
	for x in [17,32]:
		var p:=Vector2(x+8,-56 if x==17 else -39)
		line(Vector2(x,-17),p,COCOA,3)
		bead(p,4,ROSE,false)
		if lit:
			arc(p,8,PI*1.35,PI*1.99,SKY,1.7)
			arc(p,13,PI*1.35,PI*1.99,SKY,1.7)
	g.plate(Rect2(-44,-23,88,54),MINT,10,3,TEAL,2)
	circle(Vector2(-14,2),20,TEAL)
	circle(Vector2(-14,2),16,SUGAR)
	for y in [-8,-3,2,7,12]:
		line(Vector2(-22,y),Vector2(-6,y),TEAL,2)
	g.plate(Rect2(10,-15,26,9),SUGAR,3,1,COCOA,1)
	line(Vector2(18,-15),Vector2(18,-7),ROSE,2)
	for x in [15,30]:bead(Vector2(x,10),6,HONEY if lit else SKY)
