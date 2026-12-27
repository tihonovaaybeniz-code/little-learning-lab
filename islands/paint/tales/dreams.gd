extends "res://paint/tales/company.gd"
## 最后五册，把线条变成心情和玩具，把自己的小主人画进故事里。

func build(world: int, page: int) -> void:
	match world*3+page:
		45:_yawn()
		46:_hug()
		47:_close_eyes()
		48:_spin()
		49:_blades()
		50:_blocks()
		51:_pillow()
		52:_train()
		53:_dream()
		54:_egg()
		55:_run()
		56:_friend()
		57:_drops()
		58:_pipe()
		59:_rainbow()

func _sleepcap(x: float, y: float, k: float, tilt: float = 0) -> void:
	var a := art.size()
	shape(curve([-69,2,-45,-32,-7,-56,49,-52,79,-19,75,-2,54,-19,21,4],true),MAUVE,3.6,PLUM,4)
	for i in 3:gleam(-24+i*33,-22-(i%2)*14,7,LEMON)
	shape(box(-74,-9,119,21,9),PETAL,3.3,PLUM,3)
	bead(80,-1,15,LEMON)
	move_piece(a,x,y,k,tilt)

func _yawn() -> void:
	blob(407,352,153,126,LILAC,.51)
	cloud(388,277,1.0)
	moon(382,253,.76,"sleep",-6)
	clay(433,401,1.41,"sleep",-9)
	floor_shadow(789,465,162,22)
	shape(disc(794,337,135),BUTTER,4.7,EARTH,6)
	_sleepcap(796,251,1.21,4)
	for s in [-1,1]:
		var x: int=794+s*61
		thread(arc(x,310,22,16,8,172),BLUEBERRY,7)
		shape(oval(x+19*s,356,26,13),PEONY,0)
	bead(794,342,9,ORANGE)
	paint_here()
	for i in 3:
		var x := 856+i*18
		var y := 380-i*22
		shape(arc(x,y,16,13,0,180),ROSE,2.4,EDGE)
		place("fly",Vector2(x,y),Vector2(123+i*29,-47-i*18),false,.18*i,1.13)
	contour(oval(794,403,40,43),77,"jelly",17,"pop")
	swatches(PLUM,ROSE,EDGE,TEAL)

func _hug() -> void:
	stage_floor(670,454,377,PEACH)
	blob(540,303,240,116,PETAL,.35)
	shape(oval(763,356,142,106),BUTTER,4,EARTH,4)
	shape(disc(763,273,82),BUTTER,4.2,EARTH,4)
	_sleepcap(772,224,.83,7)
	looking(765,272,34,1.94,"fret")
	place()
	shape(drop(805,311,13,21,9),SKY,2,LAKE)
	place("fade")
	shape(oval(766,293,22,12),BUTTER,0)
	thread(arc(765,282,14,12,17,163),EDGE,5)
	place("show")
	clay(440,383,1.55,"",12)
	strip(curve([518,392,540,368,599,361]),CLAY,19,EARTH)
	bead(596,362,14,PEACH)
	for s in [-1,1]:
		var x: int=763+s*139
		shape(oval(x,385,26,47,s*21),BUTTER,4,EARTH,3)
	paint_here()
	for i in 3:
		var x := 886+i*50
		shape(heart(x,308-i*34,14+i*4),PEONY,2.5,EDGE)
		place("grow",Vector2(x,310-i*34),Vector2.ZERO,false,.22*i,.54)
	invent(Rect2(627,323,277,128),heart(762,383,51),"gift",36)
	swatches(ROSE,ORANGE,TEAL,PURPLE)

func _close_eyes() -> void:
	night(675,335,379,143)
	shape(curve([510,234,608,229,965,234,1032,254,1014,427,954,442,631,452,501,435],true),PLASTER,4,HONEY,4)
	shape(oval(768,339,169,126),BUTTER,4,EARTH,5)
	_sleepcap(781,244,1.03,10)
	for s in [-1,1]:
		shape(oval(768+s*102,353,25,12),PEONY,0)
	thread(arc(766,373,37,26,8,172),EDGE,6)
	shape(curve([504,395,735,412,902,410,1037,395,1026,469,907,476,565,477,494,460],true),MAUVE,3.4,PLUM,3)
	for i in 6:gleam(551+i*85,440,10,BUTTER)
	clay(390,369,1.17,"sleep")
	paint_here()
	for i in 3:
		var p := Vector2(401+i*44,271-i*17)
		gleam(p.x,p.y,15+i*2,LEMON)
		place("echo",p,Vector2.ZERO,false,i*.08,.62)
		respond(0 if i==0 else 1)
	contour(arc(691,307,34,19,15,165),64,"jelly",14,"cloth")
	contour(arc(842,307,34,19,15,165),64,"jelly",14,"cloth")
	swatches(BLUEBERRY,EDGE,PLUM,TEAL)

func _spin() -> void:
	stage_floor(690,448,382,PEACH)
	blob(518,311,200,128,SKY,.39)
	strip(pts([955,255,955,439]),HONEY,10,EDGE)
	floor_shadow(548,397,83,12)
	place()
	top(551,325,1.35,-10)
	place("wave",Vector2(556,396))
	windmill(955,266,84,-12)
	place("fade",Vector2(955,266),Vector2.ZERO,false,.17,.77)
	bead(955,266,12,GOLD)
	paint_here()
	for i in 3:
		var x := 834+i*74
		var y := 276+i*19
		shape(pts([x,y,x+39,y-18,x+22,y+23]),[PEONY,AQUA,GOLD][i],2.8,EDGE,3)
		place("flourish",Vector2(x,y),Vector2(-90,26*i),false,.35+i*.09,.85)
	contour(oval(551,335,154,70,-12),56,"jelly",12,"roll")
	contour(oval(551,330,235,116,9),51,"candy",12,"roll")
	swatches(TEAL,ROSE,ORANGE,PURPLE)

func _blades() -> void:
	blob(779,322,233,141,SKY,.45)
	stage_floor()
	strip(pts([780,324,780,463]),PEACH,12,EDGE)
	for i in 3:
		var x := 325+i*46
		shape(pts([x,266,x+91,242,x+104,298,x+29,322]),[PEONY,GOLD,MAUVE][i],3,EDGE,2)
	place()
	top(472,405,1.06,-12)
	place("tumble",Vector2(472,405),Vector2(-144,0),false,.2,1.14)
	carry("rotor",Vector2(780,323),Rect2(635,178,290,290))
	bead(780,323,18,GOLD)
	bead(780,323,8,PEARL)
	for i in 4:
		var center := Vector2(780,323)
		var v := Vector2.from_angle(i*PI*.5+.21)
		var n := v.orthogonal()
		contour(PackedVector2Array([center,center+v*98-n*59,center+v*96+n*34,center]),54,"jelly",16,"paper")
	place()
	for i in 3:
		thread(curve([643,292+i*33,591,272+i*51,521,295+i*35]),LAKE,4)
	place("flutter",Vector2(635,335),Vector2(-18,0))
	need=4
	swatches(ROSE,ORANGE,TEAL,PURPLE)

func _blocks() -> void:
	festoon(274,1058,200,24,9)
	stage_floor(687,465,398,PEACH)
	strip(pts([788,313,788,397]),HONEY,11,EARTH)
	clay(336,411,1.0,"happy")
	strip(pts([416,397,980,397]),PEACH,11,EARTH)
	for i in 7:
		var x := 461+i*79
		sewn(box(x-35,403,70,45,5),HONEY)
	place()
	top(581,345,1.02,-11)
	place("wave",Vector2(581,395))
	windmill(788,315,71)
	place("spin",Vector2(788,315))
	paint_here()
	sparkles([288,328,368,280,439,295,951,289,1001,373],GOLD)
	place("echo")
	sockets("block",[461,425,540,425,619,425,698,425,777,425,856,425,935,425],40,58,7,"block")
	swatches(TEAL,ROSE,ORANGE,MAUVE)

func _pillow() -> void:
	night(678,339,411,149)
	moon(394,278,1.06,"sleep",-13)
	floor_shadow(761,462,225,19)
	shape(curve([559,417,602,384,688,391,783,373,913,382,973,425,897,444,735,451,629,448],true),PLASTER,3.2,LAKE,4)
	thread(curve([577,420,677,427,761,426,920,418]),Color(LAKE,.44),3)
	paint_here()
	clay(730,340,1.08,"sleep",-11)
	place("move",Vector2(730,340),Vector2(0,-73),false,.1,.9)
	for j in 3:
		thread(pts([742+j*87,461,740+j*87,487]),WHITE,4)
		place("flutter",Vector2(740,469),Vector2(3,-6))
	contour(curve([564,409,572,352,614,330,667,369]),65,"glow",20,"bubble")
	contour(curve([665,366,731,318,794,324,831,367]),64,"glow",20,"bubble")
	contour(curve([829,366,862,313,923,322,967,409]),62,"glow",20,"bubble")
	swatches(PEARL,SKY,PETAL,LEMON)

func _locomotive(x: float, y: float, k: float) -> void:
	var a := art.size()
	shape(box(-60,-41,125,41,10),PEONY,3,EDGE,3)
	shape(box(-57,-72,56,47,6),AQUA,3.2,EDGE)
	shape(box(-49,-63,38,25,4),LEMON,2.7,EDGE)
	strip(pts([-62,-72,3,-72]),BUTTER,7,EDGE)
	shape(pts([26,-41,19,-67,54,-67,46,-41]),PEONY,3,EDGE)
	gleam(36,-21,12,BUTTER)
	for i in 3:
		bead(-39+i*41,1,13,BLUEBERRY)
		bead(-39+i*41,1,6,GOLD)
	move_piece(a,x,y,k)

func _train() -> void:
	night(681,334,420,151)
	shape(box(900,209,169,220,21),PEACH,4.4,EARTH,4)
	shape(box(918,227,134,187,16),BLUEBERRY,3.5,EARTH)
	thread(pts([918,278,1052,278]),PEACH,8)
	kitten(985,342,.98,"o")
	strip(pts([891,416,1079,416]),PLASTER,10,EARTH)
	place()
	for i in 3:gleam(631+i*61,265-i%2*34,13,BUTTER)
	place("echo")
	paint_here()
	cloud(355,302,1.14)
	clay(356,247,.78,"sleep")
	_locomotive(361,377,.88)
	place("follow",Vector2(361,387),Vector2.ZERO,false,.18,1.96)
	journey(curve([362,388,492,417,660,366,770,350,891,429]),4,85,"glow",19,"roll")
	swatches(LEMON,MINT,PETAL,SKY)

func _dream() -> void:
	night(705,328,385,141)
	moon(1008,234,.69)
	cloud(551,306,1.7)
	cloud(797,298,1.7)
	clay(550,269,1.13,"sleep",-7)
	kitten(796,283,.92,"sleep",12)
	shape(curve([365,308,574,332,757,319,949,301,992,345,1022,453,951,480,714,475,388,481,319,448],true),Color("#a9aedf"),4,PLUM,5)
	sewn(curve([354,335,571,348,775,335,948,323,990,441,932,461,390,464,343,440,354,335]),PEARL,3.3)
	for i in 5:thread(pts([400+i*131,349,380+i*141,455]),Color(WHITE,.27),2.6)
	paint_here()
	for i in 3:
		shape(heart(604+i*62,233-20*(i%2),15+7*(i%2)),PEONY,2,PEARL)
		place("grow",Vector2(668,259),Vector2.ZERO,false,.21*i,.54)
	invent(Rect2(361,332,621,131),curve([455,392,539,353,664,421,769,356,863,401]),"dream",30,"candy",13)
	swatches(ROSE,GOLD,TEAL,PURPLE)

func _panel(x: float, w: float, c: Color) -> void:
	shape(box(x,207,w,263,18),Color(c,.44),3.2,BLUEBERRY,3.5)
	sewn(pts([x+9,224,x+9,447,x+23,461,x+w-13,461]),Color(WHITE,.91),2.6)
	shape(pts([x+w-41,209,x+w-8,231,x+w-42,238]),PLASTER,2.6,BLUEBERRY,2)

func _egg_body(x: float, y: float, k: float = 1) -> void:
	var start := art.size()
	shape(curve([-74,8,-51,-59,-16,-90,19,-87,56,-47,73,14,56,65,10,86,-41,76],true),PLASTER,4,EARTH,4)
	for p in [Vector3(-32,-41,13),Vector3(36,15,16),Vector3(-33,42,12),Vector3(9,-59,8)]:
		shape(oval(p.x,p.y,p.z*.91,p.z,13),PEACH,0)
	thread(curve([-54,-2,-46,-23,-35,-32]),WHITE,6)
	move_piece(start,x,y,k)

func _feet(x: float, y: float, k: float = 1, walking: bool = false) -> void:
	var start := art.size()
	for s in [-1,1]:
		var y0 := -17 if walking and s==1 else 0
		strip(pts([s*26,-43,s*31,y0]),GOLD,11,EARTH)
		shape(oval(s*45,y0,32,15,12*s),ORANGE,3.6,EARTH,3)
		for i in 3:bead(s*(58+i*7),y0-5+i*5,5.2,GOLD,false)
	move_piece(start,x,y,k)

func _egg() -> void:
	_panel(278,326,PETAL)
	_panel(742,326,SKY)
	pot(675,377,.65)
	looking(675,368,15,.93,"o")
	floor_shadow(443,436,103,14)
	_egg_body(440,316,1.1)
	_feet(907,391,1.38,true)
	for i in 3:
		thread(pts([811+i*33,301-i*10,793+i*33,277-i*12]),ORANGE,5)
	place()
	_feet(440,417,.91)
	place("grow",Vector2(437,391))
	paint_here()
	journey(pts([432,226,402,269,469,290,420,324,464,349,429,398]),3,51,"jelly",11,"snap")
	swatches(EDGE,BLUEBERRY,TEAL,PURPLE)

func _run() -> void:
	_panel(264,165,PETAL)
	_panel(457,419,BUTTER)
	_panel(908,171,SKY)
	for i in 3:grass(492+i*153,430-i%2*15,.73)
	for i in 2:
		var x := 558+i*225
		shape(oval(x,365-i*62,36,16),Color(SKY,.67),0)
		thread(pts([x-29,365-i*62,x+28,365-i*62]),WHITE,3)
	place()
	_feet(993,412,.91,true)
	place("fade",Vector2(993,412),Vector2.ZERO,false,1.55,.34)
	paint_here()
	_feet(349,399,.72,true)
	_egg_body(349,330,.72)
	place("follow",Vector2(349,396),Vector2(644,16),false,.07,1.96)
	journey(curve([473,392,548,287,693,385,752,345,856,369]),3,96,"jelly",14,"roll")
	swatches(PEONY,TEAL,PURPLE,BLUE)

func _friend() -> void:
	_panel(273,224,PETAL)
	_panel(530,532,SKY)
	clay(395,376,1.14,"happy")
	strip(pts([455,368,476,302,529,273]),CLAY,13,EDGE)
	bead(531,274,16,PEACH)
	place()
	_feet(795,424,1.08)
	carry("sway",Vector2(795,429),Rect2(613,209,382,241))
	shape(curve([543,278,570,226,635,208,699,224,736,270,690,258,658,280,618,257,579,277],true),PLASTER,4,EARTH,4)
	bead(589,243,7,PEACH)
	bead(648,234,9,PEACH)
	place("turn",Vector2(641,249),Vector2(150,163),false,.09,1.23)
	for i in 3:thread(wave(577+i*137,445,128,5,1.51),LAKE,4)
	place("show",Vector2(784,440),Vector2.ZERO,false,.89,.57)
	invent(Rect2(668,264,278,137),oval(795,329,68,56),"friend",39)
	swatches(ORANGE,ROSE,TEAL,PURPLE)

func _tank(x: float, y: float, k: float, filled: bool = false) -> void:
	var start := art.size()
	shape(box(-94,-106,188,209,34),Color("#dcf6fa"),4.2,BLUEBERRY,5)
	shape(box(-67,-121,134,29,10),AQUA,4,BLUEBERRY,3)
	for i in 6:thread(pts([-49+i*20,-111,-49+i*20,-101]),MINT,3.3)
	thread(curve([-80,-54,-77,-71,-59,-80]),WHITE,6)
	shape(box(-101,84,202,28,11),AQUA,3.6,BLUEBERRY,3)
	shape(box(88,-15,31,36,6),BUTTER,3.5,EDGE,3)
	for j in 5:thread(pts([-81,-36+j*22,-70,-36+j*22]),LAKE,2.6)
	if filled:
		for j in 9:
			var p := Vector2(-40+(j%3)*48,-50+floori(j/3.0)*49)
			bead(p.x,p.y,16+4*(j%3),[PEONY,LAKE,GOLD,TEAL][j%4])
	move_piece(start,x,y,k)

func _spout(x: float, y: float, k: float) -> void:
	var start := art.size()
	shape(curve([-79,-19,-19,-29,53,-70,61,62,-17,30,-79,16],true),ORANGE,4,EARTH,4)
	shape(oval(56,-4,23,71),GOLD,4,EARTH,3)
	shape(oval(59,-4,14,54),CLAY,2.8,EARTH)
	shape(box(-93,-27,38,53,11),AQUA,3.6,BLUEBERRY)
	thread(pts([-83,-17,-83,12]),MINT,4)
	move_piece(start,x,y,k)

func _drops() -> void:
	stage_floor()
	blob(746,326,188,134,MINT,.47)
	_tank(785,345,1.29)
	bead(788,414,15,LAKE)
	clay(379,399,1,"happy")
	strip(pts([392,342,415,289,511,289,522,400,639,400]),AQUA,14,BLUEBERRY)
	place()
	cog(436,286,65,GOLD,true)
	place("spin",Vector2(436,286))
	respond(0,2)
	cog(526,366,49,PEONY)
	place("spin",Vector2(526,366))
	respond(0,3)
	paint_here()
	sparkles([939,231,1009,279,1018,412],GOLD)
	place("echo")
	scatter("water",Rect2(682,240,211,202),[725,289,846,271,773,337,844,386],4,21,44,"bubble")
	swatches(ROSE,ORANGE,TEAL,PURPLE)

func _pipe() -> void:
	stage_floor(687,458,381,PEACH)
	_tank(389,337,1.03,true)
	_spout(891,303,1.12)
	strip(pts([878,337,878,438]),TEAL,19,BLUEBERRY)
	shape(box(805,428,147,29,10),PEACH,3.2,EDGE,3)
	cog(871,406,40,GOLD,true)
	paint_here()
	gleam_ball(1022,271,58,AQUA)
	place("grow",Vector2(968,302),Vector2.ZERO,false,1.12,.8)
	for i in 3:
		bead(512,339,8,[PEONY,LEMON,AQUA][i])
		place("follow",Vector2(512,339),Vector2.ZERO,false,i*.18,.98)
	journey(curve([511,340,576,337,612,404,690,405,716,309,792,298]),3,79,"tube",25,"pour")
	swatches(TEAL,ROSE,PURPLE,ORANGE)

func _rainbow() -> void:
	blob(692,318,383,134,SKY,.42)
	meadow(0)
	hill_town(437)
	clay(332,401,.81,"happy")
	_spout(431,347,1.01)
	gleam_ball(1007,335,82,AQUA)
	looking(1013,336,28,1.32,"happy")
	cog(445,419,46,GOLD,true)
	paint_here()
	for i in 6:
		var x := 529+i*95
		gleam(x,359+16*sin(i*1.1),12,[PEONY,ORANGE,TEAL,PURPLE][i%4])
		place("grow",Vector2(x,373),Vector2.ZERO,false,.04*i,.48)
		respond(mini(3,i*2/3))
	cloud(586,352,.71)
	cloud(943,400,.79)
	place("show")
	journey(curve([490,345,573,257,724,210,882,242,950,332,989,364]),4,76,"rainbow",36,"bubble")
	swatches(ROSE,RED,ORANGE,AQUA)
