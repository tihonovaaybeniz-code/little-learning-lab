extends "res://paint/tales/company.gd"
## 第六到第十册，林间故事带出花纹、倒影、星星和季节。

func build(world: int, page: int) -> void:
	match world*3+page:
		15:_mud_path()
		16:_garden_gate()
		17:_backpack()
		18:_rails()
		19:_border()
		20:_fringe()
		21:_sisters()
		22:_fountain()
		23:_crown()
		24:_comet()
		25:_cradle()
		26:_rocket()
		27:_summer()
		28:_autumn()
		29:_winter()

func _mud_path() -> void:
	blob(450,349,191,123,MINT,.35)
	meadow(1)
	tree(335,355,.79)
	tree(730,337,.72)
	shape(box(923,242,139,119,19),HONEY,4,EARTH,4)
	for i in 4:
		thread(pts([942+i*32,249,942+i*32,351]),EARTH,3.5)
	flower(935,267,19,PETAL)
	bead(1002,308,10,GOLD)
	squirrel(877,281,.98,true)
	shape(curve([323,441,476,387,589,367,750,381,914,314,1014,358,868,429,728,461,560,446,398,480],true),Color("#d99b6d"),3.5,HONEY)
	for i in 9:
		var x := 406+i*64
		var y := 429-i*6+27*sin(i*1.1)
		bead(x,y,4+(i%3),PEACH,false)
	grass(466,372)
	flower(739,364,17,PETAL)
	paint_here()
	hedgehog(347,412,.91)
	place("follow",Vector2(347,412))
	acorn(998,310,.78)
	place("grow",Vector2(995,309),Vector2.ZERO,false,.72,.45)
	sockets("paw",[442,417,555,403,698,425,815,397,915,358],24,69,5,"stamp")
	swatches(EDGE,PLUM,TEAL,RED)

func _garden_gate() -> void:
	meadow(0)
	blob(774,313,284,138,LEMON,.44)
	for x in [530,1020]:
		strip(pts([x,232,x,458]),HONEY,36,EARTH)
		flower(x,224,32,PEONY)
	thread(arc(775,250,241,52,180,360),SAGE,16)
	for i in 4:
		var x := 620+i*106
		leaf(x,224,29,41,53,SAGE)
		flower(x,220,18,[PEONY,ORANGE,PETAL,LEMON][i])
	for i in 4:
		var x := 569+i*40
		strip(pts([x,441,x,306+i%2*25]),SAGE,5,TEAL)
		flower(x,306+i%2*25,23,[PETAL,ROSE,ORANGE,LEMON][i])
	for i in 3:acorn(563+i*53,400+i%2*22,.83,-14)
	place()
	shape(box(546,256,184,195,14),PEACH,3.8,EARTH,5)
	for i in 3:thread(pts([583+i*54,263,583+i*54,446]),HONEY,3.4)
	strip(pts([557,424,716,277]),CLAY,14,EARTH)
	place("move",Vector2(614,359),Vector2(-156,0),false,.06,.92)
	shape(box(729,247,268,204,14),PEACH,4,EARTH,5)
	for i in 4:thread(pts([764+i*60,255,764+i*60,439]),HONEY,3.4)
	shape(oval(854,340,101,91),GOLD,3.6,EARTH,4)
	shape(curve([782,319,803,286,855,273,911,290,930,319,909,339,901,369,854,410,805,369,798,337],true),BLUEBERRY,3,EARTH)
	squirrel(358,373,1.25)
	shape(oval(436,394,22,12),PLASTER,3,EARTH)
	paint_here()
	acorn(605,418,1.13,-22)
	place("roll_out",Vector2(605,418),Vector2(-135,28),false,.79,.85)
	contour(curve([799,330,811,367,855,401,899,365,909,330]),53,"jelly",19,"snap")
	contour(curve([788,322,806,291,852,280,905,293,922,322,852,329,788,322]),53,"jelly",17,"door")
	swatches(ORANGE,LEMON,MINT,PETAL)

func _backpack() -> void:
	meadow(2)
	tree(362,422,1.03,Color("#ddbd68"))
	acorn(313,307,1.04,-16)
	squirrel(425,401,1.09)
	floor_shadow(789,470,211,18)
	hedgehog(785,363,2.55)
	grass(1000,457)
	paint_here()
	for i in 3:
		var x := 679+i*73
		var y := 236+(i-1)*(i-1)*13
		shape(disc(x,y,23),[RED,ORANGE,ROSE][i],2.5,EDGE,3)
		leaf(x,y-19,15,23,31,LIME)
		place("grow",Vector2(x,y+16),Vector2.ZERO,false,.04*i,.46)
		respond(i)
	acorn(574,290,1.42,25)
	place("tumble",Vector2(574,290),Vector2(-77,114),false,.33,1.05)
	var path_ink := PackedVector2Array()
	for i in 17:
		var r := Vector2(146,108)+(Vector2(27,34) if i%2 else Vector2.ZERO)
		path_ink.append(Vector2(757,363)+Vector2.from_angle(PI+.165*i)*r)
	journey(path_ink,3,72,"twig",14,"chalk")
	swatches(EDGE,PLUM,CLAY,TEAL)

func _scarf(x: float, y: float, w: float, h: float, c: Color) -> void:
	ribbon(x,y,w,h,c)
	for i in 9:
		var yy := y+22+(h-44)*i/8
		thread(pts([x+10,yy,x+w-10,yy]),Color(WHITE,.24),2.4)
	for i in 12:
		var xx := x+29+(w-58)*i/11
		thread(pts([xx,y+4,xx,y+h-5]),Color(WHITE,.18),2.8)

func _happy_blossom(x: float, y: float, k: float = 1) -> void:
	var a := art.size()
	flower(0,0,52,PEONY,LEMON,6)
	shape(disc(0,0,25),BUTTER,2,EARTH)
	looking(0,-4,11,.76,"happy")
	for s in [-1,1]:
		thread(curve([s*22,38,s*29,56,s*41,54]),EDGE,4)
		bead(s*42,53,6.8,AQUA)
	move_piece(a,x,y,k)

func _rails() -> void:
	blob(395,308,128,123,PETAL,.36)
	stage_floor(687,448,361,BUTTER)
	_scarf(340,253,685,179,Color("#f6b687"))
	_happy_blossom(397,343,.97)
	for i in 5:
		var x := 525+i*103
		var y := 341+sin(i*2.1)*13
		bead(x,y,26,[TEAL,ROSE,MAUVE,LAKE,GOLD][i])
		looking(x,y-3,10,.62)
	paint_here()
	for pair in [Vector2(533,215),Vector2(868,451)]:
		bead(pair.x,pair.y,24,TEAL if pair.x<600 else MAUVE)
		looking(pair.x,pair.y-3,10,.62)
		place("move",pair,Vector2(43,111) if pair.y<300 else Vector2(12,-117))
		respond(0 if pair.y<300 else 1)
	sparkles([307,300,339,254,319,395],ORANGE)
	place("show")
	contour(pts([370,287,997,287]),61,"jelly",13,"cloth")
	contour(pts([370,402,997,402]),61,"jelly",13,"cloth")
	swatches(TEAL,PURPLE,RED,BLUE)

func _border() -> void:
	blob(735,313,327,118,BUTTER,.47)
	stage_floor(677,445,368,PEACH)
	_scarf(283,267,754,139,Color("#ffe1be"))
	strip(pts([306,296,1012,296]),AQUA,8,TEAL)
	strip(pts([306,382,1012,382]),AQUA,8,TEAL)
	_happy_blossom(346,340,.58)
	bead(432,342,19,ROSE)
	for i in 3:
		shape(oval(381+i*125,222,54,24,-7),[PETAL,LILAC,SKY][i],2.7,EDGE,3)
		for j in 3:
			thread(arc(368+i*125+j*12,222,12,20,109,249,-6),WHITE,2.3)
	thread(curve([733,217,803,203,979,247,1037,218]),LAKE,4)
	thread(pts([809,199,1001,245]),EDGE,7)
	bead(809,199,8,TEAL)
	paint_here()
	for i in 3:
		thread(curve([375+i*65,440,383+i*65,419,392+i*65,428]),PEONY,4)
		place("flourish",Vector2(375+i*65,440),Vector2.ZERO,false,.11*i,.71)
	sockets("border",[520,341,608,341,696,341,784,341,872,341,960,341],28,56,6,"cloth")
	swatches(PEONY,MAUVE,TEAL,ORANGE)

func _fringe() -> void:
	blob(682,316,358,136,SKY,.38)
	cloud(660,267,2.18,PEARL,"happy")
	for i in 3:
		var x := 331+i*287
		thread(curve([x,228,x+63,209,x+145,236,x+121,255,x+115,241]),Color(LAKE,.59),4)
	_scarf(425,320,519,113,Color("#ffe0b5"))
	for i in 7:
		if i%2==0:flower(470+i*72,379,23,PEONY)
		else:bead(470+i*72,379,15,TEAL)
	for x in [426,941]:
		thread(pts([x,328,x,423]),TEAL,9)
	paint_here()
	for i in 4:
		var x := 368+i*196
		shape(burst(x,460,14,6,6),PEARL,2,LAKE)
		place("flutter",Vector2(x,460),Vector2(21,-7),false,.05*i,.42)
	for side in [-1,1]:
		var x: int=425 if side==-1 else 944
		for i in 2:
			contour(curve([x,344+i*48,x+side*52,352+i*52,x+side*104,332+i*79]),49,"jelly",13,"cloth")
	swatches(PEONY,TEAL,MAUVE,ORANGE)

func _sisters() -> void:
	blob(461,338,190,144,PETAL,.39)
	blob(899,338,190,144,LILAC,.42)
	for i in 3:
		var x := 372+i*307
		strip(curve([x,481,x+11,433,x+7,410]),LIME,6,SAGE)
		leaf(x+3,460,27,44,-59)
		flower(x+7,418,27,[PEONY,MAUVE,ORANGE][i])
	butterfly(461,329,1.93,PETAL,true,false)
	butterfly(899,329,1.93,PETAL,false,false)
	pot(680,429,.66)
	paint_here()
	for i in 2:
		var x := 461+i*438
		shape(heart(x,208,16),ROSE,2.4,EDGE)
		place("grow",Vector2(x,208))
	scatter("gem",Rect2(277,208,354,126),[355,283,552,249],2,21,65,"wing")
	scatter("gem",Rect2(289,334,339,114),[366,383,536,369],2,21,65,"wing")
	reflect(680,Rect2(268,192,824,273))
	swatches(PURPLE,TEAL,ORANGE,ROSE)

func _fountain() -> void:
	pond(433,65)
	cloud(833,232,.78)
	clay(680,433,1.0,"o")
	butterfly(354,282,1.0,PETAL,false,true,-9)
	butterfly(999,273,.97,PETAL,false,true,10)
	paint_here()
	for side in [-1,1]:
		for i in 3:
			var x: int=680+side*(155+19*i)
			shape(drop(x,320+28*i,20,35,side*16),SKY,2.4,LAKE)
		place("grow",Vector2(680+side*177,377))
	bow(332,241,.85,ROSE,-16)
	place("tumble",Vector2(332,241),Vector2(123,162),false,.54,1.17)
	contour(curve([680,408,591,254,520,242,456,290,427,403]),79,"glow",17,"splash")
	reflect(680,Rect2(269,193,823,292))
	swatches(LAKE,AQUA,MAUVE,ROSE)

func _crown() -> void:
	meadow()
	blob(472,333,177,144,LEMON,.41)
	place()
	butterfly(476,359,1.51,PETAL)
	carry("flight",Vector2(476,343),Rect2(331,177,305,291))
	butterfly(922,325,1.49,PETAL,false,true,10)
	shape(drop(918,260,32,47,0),SKY,3,LAKE)
	bead(914,243,5,WHITE,false)
	pot(706,420,.73)
	looking(706,410,17,1)
	place()
	sparkles([332,213,594,209,886,209,991,233],GOLD)
	place("echo")
	contour(pts([474,273,412,273,385,214,435,240,476,194]),76,"jelly",15,"stamp")
	reflect(476,Rect2(274,188,405,119))
	swatches(ORANGE,ROSE,TEAL,PURPLE)

func _comet() -> void:
	night(676,326,410,151)
	blob(853,315,209,88,LILAC,.34)
	thread(curve([363,388,476,315,587,362,725,297,919,287]),Color(PEARL,.28),31)
	thread(curve([351,402,478,331,586,378,727,313,914,304]),Color(PEARL,.56),4)
	star_child(957,272,74,"fret",GOLD,11)
	pot(1015,421,.71,PETAL)
	looking(1015,410,17,1)
	paint_here()
	moon(431,395,1.17)
	place("grow",Vector2(436,414))
	scatter("dust",Rect2(330,236,579,181),[869,281,740,307,573,354,421,340],4,20,59,"pop")
	swatches(LEMON,PETAL,MINT,SKY)

func _cradle() -> void:
	night(678,331,403,150)
	moon(759,342,1.93)
	pot(382,391,1.01,PETAL)
	looking(382,379,21,1.11)
	cloud(981,417,.98)
	paint_here()
	star_child(754,248,63,"sleep")
	place("move",Vector2(754,248),Vector2(0,66),false,.09,.85)
	for i in 3:bead(647-i*38,282-i*18,5+i*3,Color(WHITE,.82),false)
	cloud(458,239,1.14)
	star_child(457,230,36,"fret",PEONY)
	place("show",Vector2(454,244),Vector2.ZERO,false,.77,.7)
	contour(curve([568,271,633,323,766,359,863,335,946,274]),77,"jelly",25,"cloth")
	swatches(PETAL,MINT,LILAC,SKY)

func _rocket() -> void:
	blob(580,306,314,124,SKY,.36)
	sun(988,235,37)
	cloud(896,395,1.05)
	cloud(366,336,.84)
	place()
	star_child(916,308,63,"happy",PEONY,-12)
	place("fly",Vector2(916,308),Vector2(-256,-27),false,.27,1.37)
	shape(curve([494,337,483,276,510,218,545,194,583,220,611,281,597,339],true),CLAY,4,EARTH,4)
	shape(pts([487,280,454,339,501,323]),RED,3.2,EDGE)
	shape(pts([605,275,640,339,594,323]),RED,3.2,EDGE)
	shape(oval(548,333,55,12),PEACH,3.5,EDGE)
	shape(disc(547,265,42),SKY,5,PLASTER,2)
	star_child(547,267,36,"happy")
	for i in 4:bead(510+i*24,317,4,GOLD)
	carry("flight",Vector2(546,309),Rect2(448,193,193,302))
	shape(heart(614,206,19),ROSE,2.4,EDGE)
	place("grow",Vector2(614,206),Vector2.ZERO,false,1.41,.61)
	for i in 3:
		var x := 513+i*35
		contour(curve([x,344,x-13,384,x+8,403,x+3,445+(i%2)*29]),44,"glow",19,"wing")
	need=2
	swatches(ORANGE,ROSE,PURPLE,BLUE)

func _summer() -> void:
	meadow(1)
	blob(796,284,265,106,SKY,.31)
	cloud(773,253,2.10,Color("#def4ff"),"happy")
	clay(760,432,1.22,"happy")
	leaf(743,396,40,65,-46)
	leaf(744,396,44,64,55,SAGE)
	sun(366,235,34)
	for i in 3:flower(375+i*55,409+12*(i%2),16+i*3,[PETAL,PEONY,GOLD][i])
	paint_here()
	tree(742,407,.93,LIME,true)
	place("grow",Vector2(742,407),Vector2.ZERO,false,.13,1.26)
	for i in 3:
		var x := 674+i*96
		contour(pts([x,312,x-26,374+12*(i%2)]),51,"glow",11,"splash")
	swatches(LAKE,AQUA,PURPLE,ROSE)

func _autumn() -> void:
	meadow(2)
	blob(663,308,236,110,LEMON,.43)
	tree(681,444,1.28,HONEY,true)
	clay(430,427,1.06,"sleep",9)
	shape(curve([938,340,924,292,940,236,975,211,1017,232,1013,298,992,336],true),ORANGE,4,EARTH,4)
	thread(pts([941,335,992,252]),EARTH,3.8)
	looking(975,282,16,1.04,"happy")
	shape(box(915,339,116,76,14),PEACH,3,EARTH,4)
	for i in 4:bead(931+i*28,353,13,[ROSE,GOLD,TEAL,RED][i])
	paint_here()
	for i in 6:
		var x := 345+i*32
		leaf(x,446,48,61,42 if i%2 else -46,ORANGE if i%2 else GOLD)
		place("grow",Vector2(x,443),Vector2.ZERO,false,.14*i,.53)
	scatter("leaf",Rect2(499,199,363,163),[566,299,605,232,738,234,813,308],4,24,59,"paper")
	swatches(ORANGE,RED,GOLD,HONEY)

func _winter() -> void:
	meadow(3)
	blob(639,313,288,132,SKY,.34)
	tree(819,443,1.08,HONEY,true)
	cloud(536,248,1.55,PLASTER,"fret")
	sparkles([285,250,355,343,758,246,946,276,1019,348],LAKE)
	clay(556,399,.98,"sleep")
	for i in 14:
		var x := 387+i*38
		leaf(x,445+12*sin(i*1.2),48,61,45 if i%2 else -45,ORANGE if i%3==0 else GOLD)
	paint_here()
	strip(curve([735,417,722,369,733,327]),LIME,9,TEAL)
	leaf(732,349,41,56,-65,SAGE)
	leaf(732,333,48,58,42,LIME)
	place("grow",Vector2(735,417),Vector2.ZERO,false,.35,1.23)
	scatter("snow",Rect2(345,356,588,116),[414,397,528,427,673,390,772,414,878,392],5,23,44,"stamp")
	swatches(LAKE,TEAL,MAUVE,BLUEBERRY)
