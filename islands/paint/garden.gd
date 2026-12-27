extends "res://paint/sheet.gd"
## 点落在可以想象的位置，线连接两个看得见的端点。三岁的小手也可以不按顺序画。

func build(key: String) -> void:
	match key:
		"blossom":
			prepare(key,"field","sway")
			floor_shadow(432,482,177,19)
			thread(curve([432,199,428,285,445,360,428,469]),MOSS,20)
			thread(curve([430,200,426,285,443,360,426,469]),LIME,10)
			leaf(440,418,127,212,-60)
			leaf(443,448,135,216,58,MINT)
			for i in 8:
				var a := TAU*i/8.0
				var loc := Vector2(432,198)+Vector2.from_angle(a)*101.0
				shape(oval(loc.x,loc.y,57,47,rad_to_deg(a)),Color("#ffd7dd"),3,Color("#fca3a2"),4)
			shape(disc(432,198,67),Color("#ffe88a"),4,ORANGE,4)
			eyes(432,179,30,0.84)
			smile(432,219,0.83)
			flower(182,442,26,ROSE)
			flower(665,462,20,WHITE)
			decorate(213,243,GOLD)
			decorate(626,105,ROSE)
			dots([432,199],ORANGE,29)
			dots([432,97,503,127,533,198,503,269,432,299,361,269,331,198,361,127],ROSE,64,2)
			dots([311,351,584,363],BLUE,29,1)
		"berries":
			prepare(key,"picnic","bounce")
			floor_shadow(432,473,278,26)
			shape(oval(432,435,283,50),MINT,5,TEAL,6)
			shape(oval(432,432,244,41),WHITE,2,TEAL)
			shape(box(230,195,404,240,42),PEACH,5,EARTH,4)
			shape(box(231,318,402,55,13),PETAL,0)
			thread(pts([244,378,620,378]),LEMON,9)
			for x in [320,432,544]:
				shape(box(x-13,98,26,109,8),MINT,3,TEAL)
				for y in [123,151,179]:
					thread(pts([x-10,y,x+10,y-12]),PEARL,5)
				thread(pts([x,97,x,85]),EARTH,4)
			shape(box(215,181,434,92,40),PEARL,4,EARTH)
			for x in range(254,626,45):
				bead(x,258,22,PEARL,false)
			face(432,295,40,0.88)
			decorate(183,177,GOLD)
			decorate(674,269,ROSE)
			dots([280,217,380,217,480,217,580,217],RED,52,2)
			dots([265,344,320,344,375,344,430,344,485,344,540,344,595,344],BLUE,24,2)
			dots([320,66,432,66,544,66],ORANGE,40,2)
		"drizzle":
			prepare(key,"air","float")
			shape(oval(432,447,294,54),SKY,5,BLUE)
			shape(oval(441,448,223,35),Color("#bdf3f4"),0)
			thread(arc(432,445,255,41,191,259),WHITE,5)
			leaf(167,468,59,119,-18)
			leaf(185,472,58,93,36,MINT)
			leaf(697,478,62,133,12)
			flower(683,394,24,LEMON)
			shape(curve([273,195,225,164,239,111,286,101,333,59,404,70,473,34,545,91,613,93,639,155,598,195,506,197,426,199,340,196],true),WHITE,5,BLUE,6)
			smile(432,140,1.15)
			shape(oval(344,147,21,12),PETAL,0)
			shape(oval(519,147,21,12),PETAL,0)
			thread(arc(467,112,58,59,217,316),SKY,8)
			dots([381,131,483,131],NAVY,25,2)
			dots([273,270,360,329,445,254,508,323,595,277],BLUE,28,2)
			dots([284,434,368,458,474,427,568,457],WHITE,27,2)
		"beetle":
			prepare(key,"field","sway")
			shape(oval(444,356,277,126,-13),LIME,5,MOSS)
			thread(pts([135,429,714,293]),MOSS,9)
			for side in [-1,1]:
				for y in [252,327,396]:
					thread(curve([432+side*123,y,432+side*195,y+6,432+side*209,y+23]),INK,14)
				thread(curve([432+side*42,123,432+side*75,70,432+side*117,49]),INK,10)
			shape(oval(432,159,123,86),NAVY,5,INK,3)
			for x in [389,475]:
				bead(x,141,22,WHITE,false)
				bead(x,138,13,INK)
			thread(arc(432,150,20,13,18,162),WHITE,5)
			shape(oval(432,332,176,144),RED,6,INK,6)
			thread(pts([432,193,432,472]),INK,6)
			thread(arc(432,334,161,128,205,241),PETAL,10)
			flower(169,302,37,PEARL)
			decorate(648,152)
			dots([315,49,549,49],ORANGE,37,2)
			dots([371,263,310,332,374,398],NAVY,46,2)
			dots([493,263,554,332,490,398],PURPLE,46,2)
		"grapes":
			prepare(key,"field","sway")
			floor_shadow(432,484,136,16)
			thread(curve([431,190,426,130,462,74,500,43]),EARTH,17)
			leaf(432,133,125,202,-72)
			leaf(438,136,109,171,71,MINT)
			thread(curve([512,140,622,156,641,207,606,221,596,190,612,179]),MOSS,6)
			for i in 4:
				var count := 4-i
				for j in count:
					var x := 432 + (j-(count-1)*0.5)*85.0
					var y := 192+i*79
					shape(disc(x,y,49),LILAC,4,PURPLE,3)
			decorate(206,261)
			decorate(621,357,ROSE)
			dots([305,192,390,192,475,192,560,192],PURPLE,67,2)
			dots([347,271,432,271,517,271,390,350,475,350],ROSE,67,2)
			dots([432,429],BLUE,53)
		"fireflies":
			prepare(key,"night","float")
			shape(disc(670,120,64),LEMON,4,GOLD)
			bead(697,103,60,NIGHT,false)
			for i in 17:
				var x := 94+i*42
				var h := 68+posmod(i*53,105)
				leaf(x,495,39,h,posmod(i*23,40)-20,TEAL if i%2==0 else MINT)
			for pos in pts([198,376,402,408,643,374,275,212,499,254,394,135]):
				for sign_x in [-1,1]:
					shape(oval(pos.x+sign_x*23,pos.y-16,13,25,sign_x*42),Color("#b8f7ffbf"),2,SKY)
				bead(pos.x,pos.y-20,15,EARTH)
				bead(pos.x-5,pos.y-24,3,WHITE,false)
				bead(pos.x+5,pos.y-24,3,WHITE,false)
				bead(pos.x,pos.y+9,24,Color("#fff59d49"),false)
			dots([198,385,402,417,643,383],GOLD,37,2)
			dots([275,221,499,263,394,144],LIME,37,2)
			dots([138,103,303,61,497,108,552,193,741,245],LEMON,18,2)
		"bridge":
			prepare(key,"air","sway")
			shape(oval(432,404,337,79),SKY,0)
			for y in [368,404,440]:
				thread(wave(260,y,344,6,3,y),WHITE,5)
			for side in [-1,1]:
				var x: int = 432+side*276
				shape(oval(x,332,103,87),LIME,5,MOSS)
				shape(box(x-14,140,28,217,10),HONEY,4,EARTH)
				bead(x,140,26,GOLD)
				flower(x+side*53,285,29)
			shape(box(156,270,552,44,13),PEACH,0)
			shape(oval(442,396,51,24),GOLD,4,ORANGE)
			bead(407,368,23,GOLD)
			bead(396,366,5,INK)
			shape(pts([387,374,364,378,388,383]),ORANGE,2,EARTH)
			path(pts([156,284,708,284]),EARTH,20)
			path(pts([156,167,708,167]),RED,16)
			trace([pts([266,168,266,282]),pts([432,168,432,282]),pts([598,168,598,282])],ORANGE,14,2)
		"wind":
			prepare(key,"air","sway")
			shape(pts([396,52,583,152,466,327,246,222]),PETAL,5,EARTH,6)
			shape(pts([396,52,583,152,430,184]),GOLD,0)
			shape(pts([246,222,430,184,466,327]),MINT,0)
			shape(pts([466,327,430,184,583,152]),SKY,0)
			for point in pts([396,52,583,152,466,327,246,222]):
				bead(point.x,point.y,12,PEARL)
			thread(curve([627,117,731,111,754,131,729,153,711,134]),WHITE,9)
			thread(curve([92,286,156,292,201,263]),WHITE,9)
			decorate(251,108,GOLD)
			decorate(644,300,ORANGE)
			path(pts([246,222,583,152]),BLUE)
			path(pts([396,52,466,327]),RED)
			path(curve([466,327,510,391,436,440,306,424,214,482]),PURPLE,14)
		"hill":
			prepare(key,"field","bounce")
			shape(pts([122,365,278,135,428,365,578,135,733,365]),MINT,0)
			shape(pts([428,365,578,135,733,365]),SKY,0)
			shape(oval(429,384,347,57),LIME,0)
			bead(426,114,52,GOLD)
			face(425,111,20,0.58)
			for x in [142,704]:
				flower(x,400,19,PETAL)
			path(pts([122,365,278,135,428,365,578,135,733,365]),TEAL)
			path(zig(228,439,400,62,6),MOSS,13)
			trace([zig(214,230,124,33,2),zig(518,230,124,33,2)],WHITE,18)
		"surf":
			prepare(key,"air","sail")
			shape(oval(431,398,338,85),SKY,0)
			shape(pts([320,202,560,202,516,276,361,276]),ORANGE,4,EARTH,5)
			thread(pts([435,86,435,205]),EARTH,9)
			shape(pts([427,78,427,184,327,184]),RED,4,EARTH)
			shape(pts([447,87,447,184,531,184]),LEMON,4,EARTH)
			bead(388,234,16,WHITE)
			bead(493,234,16,WHITE)
			path(wave(160,314,540,22,3),TEAL)
			path(wave(115,408,635,41,3),BLUE,21)
			path(wave(562,257,174,11,2),PURPLE,11)
		"rainbow":
			prepare(key,"air","float")
			for x in [173,691]:
				for chord in [-1,1]:
					bead(x+chord*58,402,48,WHITE,false)
				bead(x,378,64,WHITE,false)
				shape(box(x-93,397,186,56,24),WHITE,0)
				face(x,403,27,0.78)
			for i in 3:
				thread(arc(432,362,310-i*55,280-i*55,180,360),Color("#fffaf2"),39)
			decorate(430,326,GOLD)
			path(arc(432,362,310,280,180,360),RED,38)
			path(arc(432,362,255,225,180,360),GOLD,38)
			path(arc(432,362,200,170,180,360),TEAL,38)
		"snail":
			prepare(key,"field","sail")
			floor_shadow(402,408,242,26)
			shape(curve([185,367,305,333,480,326,553,295,588,204,655,204,682,266,643,309,578,391,409,413,270,400],true),LIME,5,MOSS,6)
			shape(disc(384,242,140),PEACH,5,EARTH,5)
			face(620,248,27,0.93)
			thread(arc(386,243,121,122,193,245),PEARL,10)
			flower(704,404,29,ROSE)
			var spiral := PackedVector2Array()
			for i in 99:
				spiral.append(Vector2(384,242)+Vector2.from_angle(i*0.125)*(5.0+i*1.11))
			path(spiral,RED,17)
			trace([curve([595,205,578,151,553,125]),curve([648,206,674,154,708,124])],MOSS,15,2)
			path(wave(144,464,557,22,1.6),ORANGE,16)
