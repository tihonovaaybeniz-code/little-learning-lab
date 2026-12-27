extends "res://paint/studio_sheet.gd"

func build(key: String) -> void:
	if key in ["pillow","nighttrain","storyboat","catwindow","blanket","nightwalk"]:
		prepare(key,"night","float")
		dream_stars()
	match key:
		"blocks":
			prepare(key,"loom","bounce")
			bench()
			easel(136,323,719,481,[box(207,365,451,97,13)],TEAL,19)
			easel(201,126,684,384,[box(281,270,296,91,10),box(341,177,178,89,9)],RED,17)
			easel(262,36,629,248,[pts([301,162,428,51,569,162,301,162])],ORANGE,16,true)
		"duck":
			prepare(key,"pool","sail")
			thread(wave(119,394,614,14,3.5),SKY,13)
			easel(81,69,500,348,[disc(314,199,108),disc(275,174,11)],ORANGE,16)
			easel(204,181,771,447,[curve([267,277,497,266,668,207,633,348,523,404,329,390,267,277])],GOLD,24)
			easel(44,109,319,320,[pts([214,191,121,239,237,249,214,191])],RED,13)
		"windup":
			prepare(key,"loom","sail")
			bench()
			easel(123,103,676,462,[box(204,190,310,213,43),disc(258,417,40),disc(457,417,40),arc(353,291,65,48,12,168)],BLUE,17)
			easel(411,63,783,423,[pts([497,258,636,224]),disc(655,184,45),disc(677,257,47)],HONEY,15)
			easel(171,51,798,438,[arc(645,217,131,144,196,358),pts([736,192,774,217,798,176])],PURPLE,12)
		"puppet":
			prepare(key,"pearl","sway")
			shape(box(345,450,184,50,18),PETAL,4,ROSE)
			easel(99,51,741,483,[curve([329,452,263,303,175,198,245,172,319,223,347,99,433,72,529,122,548,236,640,182,695,238,555,323,518,455])],ORANGE,16)
			easel(216,136,651,369,[close(arc(430,247,74,49,0,180))],ROSE,14)
			easel(43,44,818,478,[heart(690,113,75)],PURPLE,12,true)
		"pinwheel":
			prepare(key,"air","sway")
			floor_shadow(433,470,98,20)
			easel(290,176,582,487,[pts([432,457,432,199])],HONEY,21)
			var blades := []
			for i in 4:
				var c := Vector2(432,210)
				var arm := Vector2(152,0).rotated(i*PI*0.5)
				blades.append(PackedVector2Array([c,c+arm,c+arm+arm.orthogonal()*0.61,c]))
			easel(173,46,691,410,blades,ROSE,15)
			easel(113,32,783,433,[arc(435,235,245,194,191,266),arc(433,223,241,181,9,86)],TEAL,13)
		"shop":
			prepare(key,"field","bounce")
			bench()
			easel(101,77,768,471,[box(194,110,478,331,24)],ORANGE,18)
			easel(174,83,696,453,[disc(420,249,92),disc(351,177,31),disc(489,177,31),disc(420,262,15)],HONEY,13,true)
			easel(88,42,787,468,[sparkle(616,161,49)],TEAL,12,true)
		"pillow":
			easel(113,194,747,469,[curve([136,236,280,251,693,226,691,345,718,429,488,416,150,441,173,351],true)],LILAC,18)
			easel(153,128,679,419,[disc(362,285,105),arc(328,263,26,17,0,180),arc(403,263,26,17,0,180)],LEMON,13)
			easel(344,41,800,344,[arc(588,157,101,77,0,360),sparkle(592,162,50)],PETAL,13,true)
		"nighttrain":
			easel(65,136,783,469,[curve([74,392,256,300,526,334,794,229])],SKY,16)
			easel(180,103,671,394,[box(283,203,237,94,12),disc(323,309,26),disc(481,313,26),box(489,162,68,122,9)],PETAL,16)
			easel(456,41,812,320,[disc(682,141,75),oval(682,140,118,31,-22)],LEMON,13,true)
		"storyboat":
			easel(111,155,692,465,[curve([163,213,258,359,406,404,581,365,648,228,553,303,397,323,249,301,163,213])],LEMON,19)
			easel(176,56,633,362,[disc(369,193,69),pts([331,254,313,318]),pts([416,252,436,320])],MINT,15)
			easel(56,49,814,473,[pts([557,434,787,434]),pts([739,432,739,264,666,311,739,329])],PETAL,13,true)
		"catwindow":
			easel(104,56,749,471,[box(177,112,514,314,17),pts([432,113,432,426])],LILAC,18)
			easel(124,157,606,497,[pts([255,313,250,207,311,245,383,208,376,313,255,313]),oval(321,393,68,83),curve([362,458,443,411,487,445])],PEACH,17)
			easel(216,47,724,356,[sparkle(575,208,68)],LEMON,12,true)
		"blanket":
			easel(94,160,772,506,[box(169,227,519,223,46)],MINT,17)
			easel(138,191,736,484,[heart(281,346,58),heart(438,347,58),heart(582,347,58)],ROSE,13,true)
			easel(224,33,645,280,[disc(429,153,83),arc(394,154,21,15,6,172),arc(469,154,21,15,6,172)],LEMON,13)
		"nightwalk":
			easel(89,143,728,502,[curve([135,467,366,395,415,270,631,224])],LILAC,16)
			easel(88,106,595,451,[disc(293,238,52),pts([292,288,292,381,261,423]),pts([292,381,342,399]),pts([226,300,293,324,372,273])],MINT,13)
			easel(425,43,798,323,[box(526,155,170,115,7),pts([510,153,604,75,724,154]),box(596,179,48,45,3)],GOLD,14,true)
