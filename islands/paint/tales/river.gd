extends "res://paint/tales/company.gd"
## 第一到第五册，从近处的小露珠一路画到海底。

func build(world: int, page: int) -> void:
	match world*3+page:
		0:_cup()
		1:_bouquet()
		2:_coat()
		3:_bend()
		4:_thread()
		5:_invitation()
		6:_hat()
		7:_tiles()
		8:_float()
		9:_slice()
		10:_hooks()
		11:_picnic()
		12:_mail()
		13:_shell()
		14:_swing()

func _cup() -> void:
	meadow()
	blob(436,308,175,126,LEMON,.32)
	sun(323,236,31)
	cloud(749,213,.64)
	strip(curve([1024,295,1004,365,988,449]),SAGE,10,TEAL)
	shape(curve([552,353,658,299,786,276,932,286,1063,251,1019,352,924,420,788,438,650,409],true),Color("#94d56e"),4.5,SAGE,6)
	thread(curve([571,355,695,373,865,382,977,336,1046,270]),Color("#548858"),6)
	for s in [0,1,2]:
		var x: int=682+s*102
		thread(curve([x,374,x-23,388,x-44,389]),SAGE,3.2)
		thread(curve([x,371,x+42,342-s*6,x+50,306]),Color("#bcec91"),4)
	beetle(978,254,1.05,-14,true)
	floor_shadow(416,446,135,17)
	clay(358,399,1.02,"sleep",-6)
	seedling(484,387,1.32,"o",14)
	grass(516,449,1.22)
	flower(306,440,19,PETAL)
	paint_here()
	for s in [-1,1]:
		leaf(475,330,40,71,49*s,SAGE if s==-1 else LIME)
		place("grow",Vector2(475,330),Vector2.ZERO,false,.18 if s==1 else .03,.67)
	sparkles([395,292,514,247,566,300],GOLD)
	place("show",Vector2(481,312),Vector2.ZERO,false,.36,.48)
	scatter("dew",Rect2(562,263,494,168),[684,345,795,316,911,351],3,20,67,"bubble")
	swatches(BLUE,AQUA,MAUVE,ROSE)

func _bouquet() -> void:
	blob(680,360,409,129,MINT,.29)
	meadow(1)
	cloud(534,213,.61)
	cloud(1030,228,.72)
	place()
	floor_shadow(682,460,163,22)
	for pair in [[415,286,562],[710,235,677],[928,301,811]]:
		var center := Vector2(pair[0],pair[1])
		var x: int=pair[2]
		strip(curve([676,437,x,390,center.x+14,center.y+63,center.x,center.y]),LIME,10,SAGE)
		for s in [-1,1]:
			leaf(center.x,center.y+13,28,36,54*s,LIME)
		bead(center.x,center.y,20,BUTTER)
		bead(center.x-5,center.y-6,7,LEMON,false)
	for p in [Vector3(557,393,-74),Vector3(684,372,59),Vector3(685,334,-51),Vector3(821,388,73)]:
		leaf(p.x,p.y,50,87,p.z,LIME)
	clay(660,433,1.11,"happy")
	seedling(552,425,.98,"happy",-16)
	carry("sway",Vector2(676,449),Rect2(332,169,688,302))
	beetle(320,368,.95,-17)
	place("fly",Vector2(320,368),Vector2(610,-76),false,0,1.31)
	for j in 8:
		var p := Vector2(930,284)+Vector2.from_angle(j*PI*.25)*54
		bead(p.x,p.y,5+j%4,GOLD)
	place("grow",Vector2(930,284),Vector2.ZERO,false,1.08,.45)
	sockets("bloom",[415,286,710,235,928,301],59,84,3,"pop")
	swatches(PEONY,ORANGE,PURPLE,LAKE)

func _coat() -> void:
	blob(760,337,310,154,SKY,.35)
	blob(394,391,131,85,LIME,.56)
	strip(curve([337,426,326,352,348,258]),LIME,8,SAGE)
	leaf(331,351,45,76,58)
	flower(343,246,59,PEONY,LEMON,7)
	seedling(395,398,1.1,"happy",14)
	clay(299,428,.83,"happy")
	place()
	for s in [-1,1]:
		for j in 3:
			var p := Vector2(751+s*187,311+j*54)
			var foot := p+Vector2(49*s,(j-1)*23)
			strip(PackedVector2Array([p,foot]),BLUEBERRY,8,DEEP)
			bead(foot.x,foot.y,8,DEEP)
		thread(curve([751+s*25,222,751+s*49,196,751+s*74,190]),DEEP,5)
		bead(751+s*74,190,9.6,GOLD)
	shape(oval(751,250,89,58),BLUEBERRY,4,DEEP,5)
	shape(oval(751,245,62,37),PLASTER,3,DEEP)
	looking(751,235,28,1.55,"happy")
	for s in [-1,1]:
		shape(curve([751,285,751+70*s,269,751+152*s,283,751+207*s,343,751+196*s,414,751+112*s,456,751+35*s,447,751+8*s,388],true),PEONY,5,DEEP,5)
		thread(curve([751+44*s,288,751+103*s,284,751+157*s,312]),Color(PEARL,.57),6)
		for j in 4:
			bead(751+(37+j*37)*s,361+sin(j*1.41)*53,5+j%3,Color(GOLD,.73),false)
	carry("flight",Vector2(751,336),Rect2(494,226,520,258))
	for s in [-1,1]:
		for i in 3:
			thread(arc(751+s*(211+i*15),347,21,48,-60 if s==1 else 120,54 if s==1 else 234),LAKE,4)
		place("flutter",Vector2(751+s*196,348),Vector2(14*s,0),false)
		respond(0 if s<0 else 1,2)
	sparkles([553,234,896,219,1016,289,956,455,556,444],GOLD)
	place("show")
	scatter("spots",Rect2(521,266,230,194),[577,343,675,408],2,25,51,"stamp")
	scatter("spots",Rect2(751,266,230,194),[831,340,912,404],2,25,51,"stamp")
	swatches(BLUEBERRY,BUTTER,TEAL,PURPLE)

func _bend() -> void:
	sky_puffs(1)
	meadow(1)
	bank(365,419,91)
	bank(1000,399,88)
	blob(347,358,100,39,SKY,.83)
	blob(1000,326,101,45,SKY,.83)
	shape(curve([536,389,557,319,602,301,679,287,724,311,757,393],true),Color("#94aec0"),4,BLUEBERRY,6)
	thread(curve([570,334,609,316,665,303]),Color(WHITE,.55),7)
	grass(757,404)
	frog(1000,273,.81)
	paint_here()
	leaf(404,340,75,140,-89,LIME)
	snail(339,305,.79)
	envelope(297,312,.44,-11)
	place("follow",Vector2(340,345),Vector2.ZERO,false,.06,1.66)
	journey(curve([340,345,454,362,520,420,672,439,795,420,874,338,962,340]),4,91,"glow",26,"splash")
	swatches(LAKE,TEAL,MAUVE,ROSE)

func _thread() -> void:
	pond(445,51)
	for x in [348,1010]:
		shape(box(x-48,237,96,202,14),PEACH,3.6,EARTH,4)
		for j in 4:thread(pts([x-44,272+j*43,x+44,272+j*43]),EARTH,2.6)
	shape(box(275,199,810,48,14),HONEY,4,EDGE,5)
	for i in 9:
		var x := 298+i*94
		bead(x,224,6,PLASTER)
		thread(pts([x+19,207,x+19,240]),EARTH,3)
	leaf(592,434,65,184,-89)
	snail(493,394,.84)
	paint_here()
	for i in 5:
		thread(curve([797,397,857+i*8,326+i*10,955,256+i*35]),Color(LAKE,.52),2.2)
	for j in 3:
		thread(curve([817+j*39,371-j*39,842+j*28,387-j*22,877+j*29,384-j*6]),Color(LAKE,.57),2.2)
	place("fade")
	spider(787,280,.78)
	place("move",Vector2(787,280),Vector2(0,88),false,0,.68)
	envelope(790,400,.91,-11)
	place("move",Vector2(790,400),Vector2(-210,-14),false,.56,.8)
	contour(curve([785,284,774,334,783,405]),71,"glow",11,"peel")
	swatches(BLUEBERRY,TEAL,ROSE,ORANGE)

func _invitation() -> void:
	meadow()
	blob(636,318,340,140,PEACH,.46)
	shape(curve([463,227,514,209,841,214,887,240,881,415,843,452,505,442,459,420],true),PEARL,4,HONEY,7)
	sewn(pts([482,247,493,232,845,234,864,251,860,414,833,433,491,418,480,403,482,247]),PEONY,2.7)
	for i in 3:
		shape(oval(565+i*23,291+i*35,32,13,-14),Color(SKY,.43),0)
	leaf(545,392,32,48,-34)
	flower(562,393,19,ROSE)
	thread(curve([513,253,550,263,590,254]),AQUA,4)
	snail(356,388,1.21)
	frog(985,374,1.35)
	paint_here()
	for side in [-1,1]:
		shape(heart(697+side*308,274,24),ROSE,2.6,EDGE,3)
		place("grow",Vector2(697+side*308,284),Vector2.ZERO,false,.13 if side==1 else 0,.64)
	var spiral := PackedVector2Array()
	for i in 83:spiral.append(Vector2(729,330)+Vector2.from_angle(i*.147)*i*1.05)
	contour(spiral,81,"jelly",14)
	swatches(ORANGE,ROSE,TEAL,PURPLE)

func _hat() -> void:
	stage_floor()
	festoon(272,659,198,35,6)
	shape(box(692,191,365,283,34),PLASTER,5,HONEY,4)
	shape(box(712,202,325,270,27),Color("#fad1b8"),3,CLAY)
	shape(curve([1020,196,1052,216,1050,464,1019,461,986,322],true),PEONY,3.4,EDGE,3)
	bow(1007,328,.98,GOLD)
	dancer(378,356,0,1.21,-12,true)
	dancer(563,364,1,1.13,9,true)
	dancer(857,369,2,1.47)
	paint_here()
	for j in 3:
		gleam(756+j*102,247+sin(j*2.2)*43,13,GOLD)
	place("show")
	for s in [-1,1]:
		thread(curve([857+s*70,450,857+s*95,439,857+s*113,421]),ORANGE,6)
	place("grow",Vector2(857,449))
	contour(pts([793,296,854,204,916,296,793,296]),65,"candy",17,"paper")
	swatches(ROSE,ORANGE,TEAL,PURPLE)

func _tiles() -> void:
	festoon(300,1040,191,26,9)
	stage_floor(681,446,390,BUTTER)
	dancer(406,294,0,.91,-18,true)
	dancer(736,295,2,.93,14,true)
	dancer(971,300,1,.93,-6,true)
	var holes := []
	for i in 9:
		var x := 336+i*87
		var y := 400+i%2*17
		shape(box(x-39,y-39,78,78,8),BLUEBERRY,2.4,EDGE)
		if i in [1,3,5,7]:
			holes.append_array([x,y])
			sewn(box(x-31,y-31,62,62,7),BUTTER,2.6)
		else:
			shape(box(x-37,y-37,74,74,7),[PEONY,MAUVE,AQUA,PEACH,ROSE][i/2],2.6,PEARL,4)
			gleam(x,y,15,PEARL)
	paint_here()
	for i in 4:
		var p := Vector2(holes[i*2],holes[i*2+1])
		gleam_ball(p.x,p.y,24+4*(i%3),AQUA)
		place("rise_bubble",p,Vector2(11,-124-i%2*36),false,0,.94)
		respond(i)
	sockets("tile",holes,39.5,74,4,"block")
	swatches(AQUA,ORANGE,PURPLE,ROSE)

func _float() -> void:
	blob(656,308,385,134,SKY,.36)
	for i in 3:cloud(378+i*297,437+(i%2)*24,1.07)
	for i in 2:
		var p := Vector2(383+i*569,302-i*36)
		gleam_ball(p.x,p.y,95,LAKE)
		dancer(p.x,p.y,i,1.00,-17+31*i,true)
	place()
	dancer(697,326,2,1.22,-6,true)
	carry("flight",Vector2(697,314),Rect2(553,179,288,282))
	for j in 5:
		var p := Vector2(541+j*75,414-18*(j%2))
		gleam_ball(p.x,p.y,11+j%3*5,AQUA)
		place("fly",p,Vector2(-20+j*8,-135-j%2*31),false,j*.1,.82)
	contour(disc(697,314,119),94,"glow",15,"bubble")
	swatches(AQUA,ROSE,PURPLE,ORANGE)

func _slice() -> void:
	pond(436,55)
	cloud(461,238,.86)
	sun(340,241,34)
	cloud(1002,211,.55)
	vessel(391,391,1.18)
	seedling(391,342,1.16,"fret")
	place()
	melon(814,249,1.88)
	carry("sway",Vector2(814,344),Rect2(551,219,520,248))
	for i in 3:
		thread(wave(568+i*149,449-i%2*7,136,7,1.3),LAKE,5)
	place("flutter",Vector2(802,438),Vector2(11,0))
	for p in [Vector2(580,373),Vector2(1049,357)]:
		shape(drop(p.x,p.y,25,46,20 if p.x>800 else -20),SKY,2.6,LAKE)
		place("grow",p)
	contour(arc(814,249,233,190,180,0),74,"jelly",20,"splash")
	swatches(TEAL,LIME,BLUE,ROSE)

func _hooks() -> void:
	pond(426,69)
	cloud(312,254,.74)
	for i in 3:
		thread(curve([285,220+i*28,464,213+i*30,553,232+i*31,546,246+i*31,535,239+i*31]),Color(AQUA,.56),4)
	vessel(440,396,1.33)
	seedling(389,340,1.08,"o")
	melon(931,328,1.17)
	for i in 2:
		var x := 523+i*290
		var y := 333-i*10
		thread(pts([x,y+16,x,y+51]),EARTH,6)
		shape(disc(x,y,38),RED,3.7,EDGE,4)
		looking(x,y,16,.89,"happy")
		thread(arc(x,y,30,30,205,263),PETAL,5.4)
	paint_here()
	bow(695,222,1.22,ROSE)
	place("grow",Vector2(695,222))
	sparkles([568,270,788,221,741,267],GOLD)
	place("show")
	contour(curve([523,300,571,252,648,219,695,222]),66,"jelly",14,"snap")
	contour(curve([813,291,766,240,695,222]),66,"jelly",14,"snap")
	swatches(TEAL,SAGE,HONEY,PURPLE)

func _picnic() -> void:
	meadow(2)
	blob(493,299,188,98,LIME,.41)
	melon(413,260,1.07,-8)
	vessel(957,408,1.19)
	seedling(976,346,1.16,"happy",7)
	for i in 2:
		var x := 821+i*83
		thread(curve([x,260,860,209,872,191]),SAGE,6)
		shape(disc(x,258,36),RED,3,EDGE,2)
		looking(x,255,14,.87,"happy")
	shape(pts([491,297,841,297,904,462,395,462]),PEARL,3.4,CLAY,5)
	for i in 6:
		var x1 := 495+i*58
		var x2 := 411+i*83
		shape(pts([x1,302,x1+25,302,x2+40,457,x2,457]),Color(PEONY,.31),0)
	for j in 3:
		var y := 315+j*51
		var x := 483-j*29
		shape(pts([x,y,844+j*20,y,854+j*20,y+21,x-11,y+21]),Color(PEONY,.29),0)
	paint_here()
	for i in 3:
		bead(895+i*37,399-i%2*16,14,[ORANGE,ROSE,PURPLE][i])
		place("grow",Vector2(959,407),Vector2.ZERO,false,.03*i,.44)
		respond(0,i+1)
	scatter("fruit",Rect2(436,302,427,156),[529,373,685,346,779,407],3,32,78,"basket")
	swatches(RED,ORANGE,TEAL,PURPLE)

func _mail() -> void:
	underwater()
	fish(340,359,1.17)
	crab(988,334,1.14,-9)
	paint_here()
	gleam_ball(453,334,56,AQUA)
	envelope(453,334,.68,-12)
	place("move",Vector2(453,334),Vector2(448,-93),false,0,1.18)
	pot(794,408,.71)
	place("grow",Vector2(794,449),Vector2.ZERO,false,.8,.66)
	scatter("bubble",Rect2(426,215,494,191),[497,364,589,283,734,299,846,253],4,26,69,"bubble")
	swatches(BLUE,AQUA,PURPLE,ROSE)

func _shell() -> void:
	underwater()
	pot(806,339,1.50)
	crab(341,413,.67)
	shape(oval(805,324,105,78),BLUEBERRY,3.7,EARTH)
	place()
	shape(oval(805,324,101,74),LEMON,3.8,ORANGE)
	sparkles([720,313,828,268,870,358],WHITE)
	place("show",Vector2(805,324),Vector2.ZERO,false,0,.39)
	paint_here()
	fish(475,335,1.4)
	place("glide",Vector2(475,335),Vector2(337,-8),false,.22,1.11)
	contour(curve([799,384,739,352,707,311,735,289,749,260,781,266,804,245,828,268,857,261,873,288,904,308,871,351,809,384]),72,"glow",12,"door")
	swatches(SKY,LEMON,PETAL,MINT)

func _swing() -> void:
	underwater()
	pot(413,355,.97)
	shape(disc(413,345,51),LEMON,3,EARTH)
	fish(421,344,.81)
	for side in [-1,1]:
		var x: float=798+side*171
		strip(wave(x,452,242,12,1.6,0,-90),LIME,11,SAGE)
		for i in 3:leaf(x,399-i*77,29,60,53*side,LIME)
		bead(x,228,16,GOLD)
	paint_here()
	crab(802,401,1.11)
	place("swing",Vector2(802,401),Vector2(0,-78),false,0,.86)
	for i in 3:thread(arc(807,290,155+i*12,115+i*8,51,133),Color(WHITE,.88),3.4)
	place("show")
	journey(curve([627,228,687,327,783,370,872,356,935,308,969,228]),3,88,"jelly",19,"splash")
	swatches(TEAL,ROSE,BLUE,PURPLE)
