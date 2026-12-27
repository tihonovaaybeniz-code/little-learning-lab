extends "res://paint/tales/company.gd"
## 第十一到第十五册，小镇街角的车、乐器、衣服、建筑和光影。

func build(world: int, page: int) -> void:
	match world*3+page:
		30:_water_car()
		31:_seat()
		32:_liftoff()
		33:_beats()
		34:_trumpet()
		35:_jump()
		36:_mend()
		37:_cape()
		38:_buttons()
		39:_windows()
		40:_arch()
		41:_beacon()
		42:_shade()
		43:_theatre()
		44:_puddle()

func _car(x: float, y: float, k: float, wheels: bool = true) -> void:
	var a := art.size()
	shape(curve([-114,-48,36,-47,42,-97,82,-97,99,-44,123,-33,121,-1,61,14,-92,14,-118,-5],true),PEONY,4,EDGE,5)
	shape(pts([49,-88,76,-88,89,-46,47,-46]),SKY,3,EDGE)
	thread(pts([55,-82,77,-61]),PEARL,4)
	thread(pts([-104,-34,32,-34]),PLASTER,6.2)
	shape(box(106,-25,25,17,6),LEMON,2.8,EDGE)
	shape(box(-131,-10,24,17,7),TEAL,3,EDGE)
	looking(-2,-16,17,1.02,"happy")
	for side in [-1,1]:
		if wheels:
			shape(disc(side*75,11,32),BLUEBERRY,3,DEEP,3)
			shape(disc(side*75,11,21),SKY,3,WHITE)
			for i in 4:
				var p := Vector2(side*75,11)
				thread(PackedVector2Array([p,p+Vector2.from_angle(i*PI*.5+.35)*19]),LAKE,5)
		bead(side*75,11,9,GOLD)
	move_piece(a,x,y,k)

func _water_car() -> void:
	sky_puffs(1)
	pond(433,64)
	bank(1001,407,87)
	place()
	duck(995,348,1.06,false,true)
	place("fly",Vector2(995,348),Vector2(-499,-108),false,.45,1.51)
	blob(425,441,175,42,PEACH,.67)
	for i in 3:thread(pts([288+i*32,421,301+i*32,430]),EARTH,5)
	_car(550,366,1.69,false)
	paint_here()
	for x in [423,677]:
		for i in 5:
			var p := Vector2(x,385)
			var v := Vector2.from_angle(i*TAU/5)
			thread(PackedVector2Array([p+v*15,p+v*38]),LAKE,12)
		place("spin",Vector2(x,385))
		respond(0 if x<500 else 1)
		for i in 3:
			var q := Vector2(x-64-i*12,421-i*8)
			shape(drop(q.x,q.y,14,21,-45),SKY,2,LAKE)
		place("grow",Vector2(x,409))
		respond(0 if x<500 else 1)
	contour(disc(423,385,61),73,"tube",17,"roll")
	contour(disc(677,385,61),73,"tube",17,"roll")
	swatches(TEAL,LAKE,BLUEBERRY,ORANGE)

func _seat() -> void:
	pond(437,59)
	for i in 3:thread(wave(291+i*246,393-i%2*23,203,10,1.7),LAKE,5)
	bank(1014,326,75,.94)
	duck(1010,263,1.08,true,true)
	_car(615,386,1.36)
	duck(529,269,1.35)
	for i in 2:
		thread(arc(531,267,108+14*i,77+9*i,167,213),LAKE,4)
		thread(arc(531,267,108+14*i,77+9*i,-27,14),LAKE,4)
	paint_here()
	shape(oval(832,425,101,35),Color("#e4b677"),3,HONEY,3)
	for i in 3:shape(oval(791+i*44,413-(i%2)*9,17,11),Color("#b1b3c4"),3,BLUEBERRY)
	place("grow",Vector2(826,449))
	contour(curve([430,239,441,306,523,338,607,312,630,243]),76,"tube",19,"basket")
	swatches(TEAL,ROSE,PURPLE,BLUE)

func _liftoff() -> void:
	cloud(843,222,.89)
	cloud(306,255,.76)
	pond(439,54)
	bank(962,434,127,.85)
	duck(991,378,1.17,true,true)
	shape(oval(514,457,170,29),Color("#e4b677"),3,HONEY)
	for i in 3:
		var x := 407+i*158
		thread(curve([x,264-i%2*29,486+i*41,328,571,377]),HONEY,3.2)
		shape(pts([x,258-i%2*29,x-8,278-i%2*29,x+8,278-i%2*29]),PEONY,2,EARTH)
	_car(553,407,1.15)
	paint_here()
	duck(502,319,.83)
	place("leap",Vector2(502,319),Vector2(399,62),false,.07,1.53)
	shape(heart(935,293,21),ROSE,2.5,EDGE)
	place("grow",Vector2(935,292),Vector2.ZERO,false,1.38,.58)
	sockets("balloon",[407,250,565,220,723,250],50,78,3,"wing")
	swatches(PEONY,ORANGE,AQUA,PURPLE)

func _drum(x: float, y: float, k: float = 1.0) -> void:
	var a := art.size()
	shape(curve([-105,-41,-98,55,-72,68,0,78,72,68,99,55,105,-41],true),RED,4,EDGE,4)
	thread(arc(0,48,97,17,3,177),BUTTER,8)
	for i in 4:
		var left := -92+i*46
		thread(pts([left,7,left+23,49,left+46,7]),BUTTER,4)
		bead(left+23,49,5,TEAL)
	shape(oval(0,-39,107,46),BUTTER,4,EDGE,5)
	shape(oval(0,-40,98,39),PLASTER,2.4,HONEY)
	sewn(oval(0,-40,91,33),HONEY,1.8)
	move_piece(a,x,y,k)

func _horn(x: float, y: float, k: float = 1) -> void:
	var a := art.size()
	strip(curve([-153,-34,-124,-31,32,-34,46,-6,24,34,-82,35,-96,8,-79,-6,30,-6]),GOLD,19,EARTH)
	for i in 3:
		var xx := -99+i*31
		strip(pts([xx,9,xx,-53]),BUTTER,13,EARTH)
		bead(xx,-56,10,PEONY)
	shape(curve([3,-13,50,-23,119,-73,125,68,49,26,4,11],true),GOLD,4,EARTH,3)
	shape(oval(119,-1,31,76),ORANGE,4,EARTH,3)
	shape(oval(121,-1,21,62),CLAY,2.6,EARTH)
	looking(74,-4,13,.85,"o")
	shape(box(-164,-47,15,31,5),PEACH,3,EARTH)
	move_piece(a,x,y,k)

func _beats() -> void:
	stage_floor()
	festoon(271,622,190,21,5)
	teddy(413,315,1.21,"o",true)
	clay(469,429,.89,"happy")
	_drum(804,350,1.69)
	paint_here()
	_horn(813,231,.54)
	flower(892,228,23,PEONY)
	place("grow",Vector2(805,245))
	for x in [691,899]:
		for j in 2:thread(arc(x,278,28+j*13,18+j*10,191,337),ORANGE,4)
		place("flutter",Vector2(x,292),Vector2(0,9),false,0,.42)
		respond(0,1 if x<800 else 2)
	scatter("beat",Rect2(625,215,361,138),[720,280,887,289],2,24,92,"block")
	swatches(ROSE,TEAL,PURPLE,ORANGE)

func _trumpet() -> void:
	blob(436,319,180,106,BUTTER,.4)
	stage_floor(689,455,385,PETAL)
	_horn(457,338,1.14)
	clay(986,402,1.25,"o")
	for i in 3:
		var x := 308+i*136
		gleam(x,213+sin(i)*13,11,PEONY)
	paint_here()
	flower(607,331,46,PEONY,BUTTER,7)
	place("fly",Vector2(607,331),Vector2(381,-15),false,.05,1.12)
	for i in 3:
		var y := 220+i*103
		contour(curve([653,292+i*35,756,286+i*40,816,y+8,902,y]),58,"candy",12,"pop")
	need=2
	swatches(ROSE,ORANGE,TEAL,BLUE)

func _jump() -> void:
	festoon(265,1073,191,24,9)
	stage_floor(681,455,388,PEACH)
	teddy(374,341,1.07,"happy",true)
	_drum(363,418,.78)
	floor_shadow(565,451,71,12)
	floor_shadow(999,451,63,12)
	paint_here()
	clay(567,395,.91,"happy")
	flower(562,346,32,PEONY,BUTTER,7)
	place("follow",Vector2(561,448),Vector2.ZERO,false,.43,1.19)
	for i in 3:
		var x := [324,405,993][i] as int
		var y := 270+i%2*24
		thread(pts([x,y,x,y-27,x+13,y-23]),BLUEBERRY,5)
		shape(oval(x-7,y,10,7,-20),[TEAL,MAUVE,PEONY][i],2.5,EDGE)
		place("grow",Vector2(x,y),Vector2.ZERO,false,.37*i,.44)
	journey(curve([555,444,672,311,774,261,903,307,1003,443]),3,89,"glow",15,"toy")
	swatches(ORANGE,TEAL,ROSE,PURPLE)

func _skirt(x: float, y: float, k: float, torn: bool = false) -> void:
	var a := art.size()
	shape(curve([-41,-76,-71,-16,-133,56,-86,80,-35,70,1,84,50,70,83,77,137,52,71,-23,41,-76],true),PETAL,4,EDGE,5)
	for i in 4:
		var xx := -36+i*24
		thread(curve([xx,-55,xx*1.51,-4,xx*2.5,49]),PEONY,4)
	thread(curve([-111,51,-75,63,-31,55,1,68,48,57,84,63,115,48]),WHITE,6.5)
	shape(box(-49,-83,98,24,8),PEONY,3,EDGE,3)
	bow(0,-70,1.03,ROSE)
	if torn:shape(pts([58,38,67,6,97,2,89,18,106,27,86,42]),PLASTER,3.3,EDGE)
	move_piece(a,x,y,k)

func _mend() -> void:
	meadow(2)
	cloud(358,266,1.04,PEACH,"fret")
	tree(1016,447,.77,HONEY,true)
	strip(curve([1003,369,944,348,854,378]),HONEY,10,EARTH)
	leaf(948,350,26,45,-21,ORANGE)
	place()
	clay(701,248,1.11,"fret")
	_skirt(701,364,1.32,true)
	carry("sway",Vector2(701,285),Rect2(705,286,223,198))
	bow(371,215,.92,PEONY)
	place("grow",Vector2(376,227))
	sparkles([500,371,550,263,907,285],GOLD)
	place("echo")
	invent(Rect2(728,336,170,124),heart(808,392,42),"patch",44)
	goals[0].count=1
	swatches(AQUA,PEONY,ORANGE,MAUVE)

func _cape() -> void:
	blob(705,318,390,139,Color("#ffc69a"),.43)
	place()
	shape(curve([458,301,623,253,789,270,1016,231,972,302,1043,365,883,395,692,377,570,419,468,373],true),Color("#ffd0d2"),3.4,PEONY,3)
	for j in 3:
		thread(curve([516,333,690,289+j*32,868,301+j*31,970,264+j*44]),Color(WHITE,.59),5.5)
	clay(389,397,1.09,"happy")
	cloud(463,276,1.35,PEACH,"happy")
	carry("sway",Vector2(482,335),Rect2(457,192,620,270))
	bow(506,324,.96,ROSE)
	place("tumble",Vector2(506,324),Vector2(82,56),false,.12,1.1)
	for i in 3:
		thread(curve([783,210+i*13,927,195+i*13,1037,212+i*13]),Color(ROSE,.69),3)
	place("flutter",Vector2(933,222),Vector2(8,-5))
	journey(curve([496,323,643,260,796,259,1014,228,980,302,1041,363,887,400,682,387,543,423]),4,76,"jelly",16,"cloth")
	swatches(PURPLE,TEAL,ROSE,ORANGE)

func _buttons() -> void:
	stage_floor()
	festoon(277,1026,190,20,9)
	place()
	clay(385,315,.88,"happy")
	_skirt(382,392,.77)
	shape(heart(447,413,15),AQUA,2,EDGE)
	place("wave",Vector2(384,418))
	shape(curve([707,271,614,319,555,435,681,413,784,459,898,409,1039,431,978,319,878,269],true),PETAL,4,EDGE,4)
	thread(curve([584,416,666,393,780,438,885,391,1011,410]),PEARL,8)
	shape(curve([676,277,744,288,791,337,731,386,660,329],true),PEONY,4,EDGE,3)
	shape(curve([893,275,823,281,791,337,851,384,906,335],true),PEONY,4,EDGE,3)
	cloud(790,261,1.42,PEACH,"happy")
	carry("sway",Vector2(792,360),Rect2(588,252,384,189))
	for i in 4:
		var p := Vector2(497+i*164,232+i%2*41)
		gleam(p.x,p.y,17,GOLD)
		place("echo",p,Vector2.ZERO,false,i*.08,.36)
		respond(0,mini(3,i+1))
	scatter("button",Rect2(653,295,274,112),[715,330,792,356,872,327],3,24,56,"snap")
	swatches(AQUA,PURPLE,GOLD,BLUEBERRY)

func _windows() -> void:
	night(651,338,391,153)
	hill_town(450,true)
	shape(box(657,229,322,246,16),PLASTER,4.5,EDGE,4)
	shape(pts([630,245,815,178,1009,245]),PEONY,4.3,EDGE,5)
	for i in 2:
		strip(pts([649,311+i*74,989,311+i*74]),PEACH,8,EARTH)
	shape(box(789,402,54,68,18),HONEY,3.6,EDGE)
	bead(829,439,5,GOLD)
	thread(curve([366,368,477,305,553,337,503,380,456,363,539,255,648,237]),Color(LEMON,.62),3)
	place()
	firefly(358,364,1.37)
	place("fly",Vector2(358,364),Vector2(228,-79),false,.38,1.27)
	paint_here()
	firefly(822,280,.62,true,0,true)
	place("grow",Vector2(821,294))
	sparkles([774,262,864,262],GOLD)
	place("echo")
	sockets("window",[721,424,905,424,736,345,887,345,815,276],34,63,5,"door")
	swatches(TEAL,ROSE,PURPLE,BLUEBERRY)

func _arch() -> void:
	blob(683,392,377,99,SKY,.59)
	house(1006,323,1.0,ROSE,true)
	bank(357,354,99,.79)
	bank(1003,355,92,.82)
	for i in 4:
		strip(pts([382+i*23,330,382+i*23,283]),PEACH,6,EARTH)
		strip(pts([898+i*23,330,898+i*23,283]),PEACH,6,EARTH)
	for i in 4:
		thread(wave(436+i*149,399+i%2*36,105,4,2.3),Color(WHITE,.86),4)
	firefly(1010,249,.78,true,0,true)
	paint_here()
	firefly(358,280,.89)
	place("follow",Vector2(358,320),Vector2.ZERO,false,.17,1.73)
	journey(curve([409,325,523,251,699,218,838,241,964,327]),3,82,"tube",18,"block")
	reflect(-344,Rect2(301,200,777,144))
	swatches(ROSE,TEAL,ORANGE,PURPLE)

func _lighthouse(x: float, y: float, k: float = 1.0) -> void:
	var a := art.size()
	shape(pts([-57,0,-29,-170,29,-170,57,0]),PLASTER,4,EDGE,4)
	for i in 2:
		var w := 36+i*10
		var h := -130+i*60
		shape(pts([-w,h,w,h,w+4,h+31,-w-4,h+31]),PEONY,0)
	shape(box(-35,-221,70,53,8),LEMON,4,EDGE,3)
	shape(pts([-46,-221,0,-255,46,-221]),RED,3.4,EDGE,3)
	strip(pts([-44,-171,44,-171]),TEAL,8,EDGE)
	shape(box(-15,-39,30,38,11),HONEY,3,EDGE)
	bead(0,-197,16,GOLD)
	move_piece(a,x,y,k)

func _beacon() -> void:
	night(677,332,401,148)
	pond(449,53)
	strip(arc(504,456,204,99,185,352),PEACH,13,EARTH)
	bank(966,446,111)
	_lighthouse(952,430,.95)
	firefly(451,310,.89)
	place()
	for i in 3:cloud(567+i*114,258+i%2*58,1.61,Color("#ddebfa"))
	place("fade",Vector2.ZERO,Vector2.ZERO,false,0,.73)
	paint_here()
	firefly(900,237,.86,true,0,true)
	place("glide",Vector2(900,237),Vector2(-395,79),false,.55,1.28)
	shape(heart(487,258,16),PEONY,2,PLASTER)
	place("grow",Vector2(487,258),Vector2.ZERO,false,1.52,.51)
	journey(pts([952,242,459,357]),3,85,"beam",27,"pop")
	swatches(LEMON,MINT,PETAL,SKY)

func _shade() -> void:
	blob(772,418,313,73,Color("#f8ca92"),.64)
	blob(502,364,244,120,BUTTER,.43)
	sun(328,237,38)
	tree(532,395,.91,LIME)
	pot(324,383,.8,PETAL)
	looking(324,378,18,.94)
	shape(oval(463,422,75,18,12),Color(BLUEBERRY,.56),0)
	moon(985,250,.72,"o")
	place()
	shape(oval(895,458,121,32,5),Color(BLUEBERRY,.49),0)
	place("grow",Vector2(808,433))
	paint_here()
	shape(oval(461,423,58,15,10),Color(BLUEBERRY,.63),0)
	place("move",Vector2(463,424),Vector2(382,25),false,.04,1.26)
	journey(curve([532,395,654,419,807,440,918,458]),3,66,"chalk",26,"chalk")
	swatches(BLUEBERRY,PLUM,EDGE,TEAL)

func _theatre() -> void:
	stage_floor(708,454,370,PETAL)
	shape(box(497,193,518,264,18),Color("#fff4bf"),4,HONEY,5)
	strip(pts([468,197,1044,197]),HONEY,11,EARTH)
	for x in [510,1006]:
		shape(curve([x-29,202,x+32,202,x+22,267,x+12,321,x+36,456,x-35,454,x-15,325],true),PEONY,3,EDGE,3)
		bow(x,326,.84,GOLD)
	moon(347,250,.74,"happy")
	clay(356,423,.95,"happy")
	rabbit(765,380,1.36,false)
	paint_here()
	shape(oval(591,459,77,22),SKY,2.6,AQUA)
	place("show")
	rabbit(750,354,.59,true,BLUEBERRY,-9)
	place("shadow_leap",Vector2(750,354),Vector2(-159,68),false,.18,1.28)
	contour(curve([735,341,701,270,706,229,737,254,755,333]),64,"jelly",19,"chalk")
	contour(curve([778,333,798,251,835,232,832,280,795,344]),64,"jelly",19,"chalk")
	swatches(BLUEBERRY,PLUM,EDGE,TEAL)

func _puddle() -> void:
	night(680,329,398,149)
	moon(449,234,.88,"happy")
	rabbit(389,349,1.19,true,DEEP,13)
	shape(curve([464,368,550,311,743,300,872,279,1057,350,1004,445,825,475,645,457,481,437],true),Color("#81ccde"),4,AQUA)
	moon(775,364,1.01,"happy",178)
	for i in 4:gleam(509+i*139,358+sin(i*2.12)*42,11,LEMON)
	paint_here()
	for i in 2:
		thread(arc(750,384,173+i*48,46+i*23,10,167),Color(WHITE,.86),3)
		place("flutter",Vector2(759,381),Vector2(13,5),false,i*.14,.56)
	shape(heart(389,264,13),ROSE,2,PLASTER)
	place("grow",Vector2(389,264))
	contour(wave(497,371,176,6,1.87),70,"glow",10,"splash")
	contour(wave(698,423,204,4,2.15),69,"glow",10,"splash")
	contour(wave(856,337,132,5,1.36),70,"glow",10,"splash")
	need=2
	swatches(WHITE,LEMON,PURPLE,BLUE)
