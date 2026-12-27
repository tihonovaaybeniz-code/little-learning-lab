extends RefCounted
## 声音小屋的双词小剧场。先逐个听词，等整句开口时才开始表演。
## 两个角色各只有一份，位置同时用于绘制和点读，孩子可以点移动后的实物再听一遍。
const Colors:=preload("res://english/theatre_colors.gd")
const Sounds:=preload("res://english/sounds.gd")
const FIRST:=Vector2(504,309)
const SECOND:=Vector2(776,309)
const MID:=Vector2(640,307)
# 两件物品的落点与长边大小，以及放在较前面的那一件。字牌保持原位，遮挡时也能点读。
const GOALS:=[
	[Vector2(637,326),161,Vector2(635,254),68,1],
	[Vector2(574,303),158,Vector2(710,335),127,1],
	[Vector2(634,275),105,Vector2(641,333),191,1],
	[Vector2(570,311),160,Vector2(718,314),139,1],
	[Vector2(574,347),88,Vector2(702,307),159,0],
	[Vector2(544,330),123,Vector2(723,332),124,1],
	[Vector2(568,317),146,Vector2(704,329),111,1],
	[Vector2(638,259),143,Vector2(639,323),176,0],
	[Vector2(565,325),121,Vector2(695,306),99,1],
	[Vector2(578,302),137,Vector2(710,308),129,0],
	[Vector2(554,268),101,Vector2(715,314),154,0],
	[Vector2(606,312),151,Vector2(699,340),91,1],
	[Vector2(639,347),99,Vector2(642,248),94,0],
	[Vector2(643,331),148,Vector2(644,299),71,1],
	[Vector2(586,308),158,Vector2(694,333),83,1],
	[Vector2(568,312),146,Vector2(690,332),97,1],
	[Vector2(599,306),173,Vector2(707,290),90,1],
	[Vector2(640,293),177,Vector2(640,337),102,1],
	[Vector2(532,276),133,Vector2(694,311),145,1],
	[Vector2(561,333),126,Vector2(706,311),151,0],
	[Vector2(570,268),139,Vector2(714,304),114,0],
	[Vector2(565,309),152,Vector2(713,317),142,0],
	[Vector2(612,317),54,Vector2(640,308),161,0],
	[Vector2(641,291),122,Vector2(640,343),157,1],
	[Vector2(541,308),105,Vector2(690,318),145,1],
	[Vector2(628,303),167,Vector2(638,343),70,1]
]
var index:=0
var a:=FIRST
var b:=SECOND
var first_size:=151.0
var second_size:=151.0
var t:=0.0
var lift:=0.0
var colors:=Colors.new()

func pose(i:int,progress:float) -> void:
	index=i
	t=smoothstep(0.0,1.0,progress)
	lift=sin(PI*t)
	var goal:Array=GOALS[i]
	a=FIRST.lerp(goal[0],t)
	b=SECOND.lerp(goal[2],t)
	first_size=lerpf(151,goal[1],t)
	second_size=lerpf(151,goal[3],t)
	# 物件遵循各自的动作。弹球的两次落地按抛物线，第二跳略低。
	match i:
		0:
			b.y-=52*lift+absf(sin(t*PI*7))*7
		1:
			var z:=fmod(t*2,1.0)
			b.y-=4*z*(1-z)*(83 if t<0.5 else 61)
			a.y-=29*lift
		2:
			a.y-=52*lift
			b.x+=59*lift
		3:a.y+=25*lift
		4:b.y+=16*lift
		5:
			a.y-=88*lift
			b.y+=18*sin(2*PI*t)
		6,11,14,15:b.y-=54*lift
		7:a.y-=51*lift
		8:
			b.y-=48*lift
			b.x+=sin(t*TAU*1.5)*21
		9:a.y-=20*lift
		10:a.y-=41*lift
		12:b.y-=34*lift
		13:b.y-=71*lift
		16:b.y-=17*lift
		17:b.y-=12*lift
		18:b.x+=sin(t*TAU)*18
		19:
			a.y-=14*lift
			b.y-=27*lift
		20:a.y+=62*lift
		21:a.y-=17*lift
		22:a.y-=55*lift
		23:a.y-=65*lift
		24:b.y-=62*absf(sin(t*PI*2))
		25:b.y+=24*lift

func hit(p:Vector2) -> int:
	# 叠放时看归一化距离，尽量让小物件的中心也能命中。字牌另有等宽触区。
	var d1:=p.distance_to(a)/maxf(47,first_size*0.56)
	var d2:=p.distance_to(b)/maxf(47,second_size*0.56)
	if minf(d1,d2)>1.0:return -1
	return 2 if d1<d2 else 3

func paint(g) -> void:
	_base(g)
	if GOALS[index][4]==1:
		_draw_first(g)
		_draw_second(g)
	else:
		_draw_second(g)
		_draw_first(g)
	if t>0.03:_finish(g)

func _base(g) -> void:
	g.shadow(Vector2(641,382),460)
	if t<=0.03:return
	match index:
		5,14:
			g.oval(Vector2(639,358),Vector2(206,30)*t,Color("69dcec"))
			g.oval(Vector2(639,355),Vector2(185,20)*t,Color("9bf7ef"))
		9:
			g.thing("tray",MID+Vector2(0,60),315*t)
		10:
			g.draw_line(a+Vector2(0,17),b+Vector2(-29,33),Color("fffbe0"),5,true)
		12:
			g.oval(MID,Vector2(185,91)*t,Color("4b57a8ce"))
			for side in [-1,1]:
				g.star(MID+Vector2(side*101,-17),19*t,g.GOLD)
				g.star(MID+Vector2(side*82,31),11*t,g.SNOW)
		18:
			var rope:=b-Vector2(0,39)
			g.draw_line(rope-Vector2(87,0),rope+Vector2(88,0),g.ink,5,true)
			for side in [-1,1]:g.bead(rope+Vector2(side*88,0),8,g.SNOW)
		21:
			g.plate(Rect2(479,371,324,17),Color("e8b279"),8,3,Color.WHITE,2)

func _draw_first(g) -> void:
	g.thing(Sounds.PAIRS[index][0],a,first_size)

func _draw_second(g) -> void:
	if index==17 and t>0.35:
		colors.render(g,"coat","red",b,second_size)
	elif index==20:
		g.pic("res://english/icons/up.png",g.rect(b,Vector2.ONE*second_size))
	elif index==24 and t>0.35:
		colors.render(g,"yoyo","yellow",b,second_size)
	else:g.thing(Sounds.PAIRS[index][1],b,second_size)

func _finish(g) -> void:
	match index:
		3,4,6,11,14,15,19:
			var center:Vector2=(a+b)*0.5
			g.thing("thanks",Vector2(center.x,254-16*lift),54*t)
		5:
			for j in 6:
				var at:=Vector2(497+j*56,363+6*sin(t*TAU+j*0.73))
				g.draw_arc(at,13,0,PI,12,Color.WHITE,3,true)
		8:
			for sub in 4:
				var p:=b+Vector2(38+sub*14,-19+sin(t*TAU+sub)*13)
				g.draw_circle(p,4,g.SNOW,true,-1,true)
		18:
			for side in [-1,1]:
				g.plate(g.rect(b+Vector2(29*side,-39),Vector2(11,22)),g.GOLD,4,1,Color.WHITE,1)
		22:
			for j in 3:g.thing("water",b+Vector2(25+13*(j%2),-35+j*28+8*lift),31*t)
		25:
			g.star(b+Vector2(26,-28),11*t,g.GOLD)
