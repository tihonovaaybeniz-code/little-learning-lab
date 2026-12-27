extends "res://english/voyage/playthings.gd"

func fruit_dip() -> void:
	egg(v(0,-27),50,32,41,TEAL)
	disk(v(0,-19),54,5,44,WAVE)
	disk(v(0,-14),49,4,39,GLAZE)
	disk(v(0,-10),44,2,36,MILK)
	flower(v(0,-35,38),11,GOLD,Basis.IDENTITY)
	hinge("dip",v(-4,18,3))
	begin(v(-4,18,3),roll(.18))
	egg(v(0,4),22,22,21,CHERRY)
	cone(v(0,-13),20,19,19,CHERRY,roll(PI))
	for i in 3:
		for j in 3:
			var x:=float(j-1)*9
			var y:=14.0-10*i
			egg(v(x,y,20-(x*x)*.022-absf(y-5)*.1),1.5,2.7,1.4,LEMON)
	for side in [-1,1]:egg(v(11*side,24),14,6,9,LEAF,roll(.31*side))
	rod(v(0,24),v(4,37),3,FERN,true)
	hinge("cream",v(0,-24))
	egg(v(0,-18),16,12,14,GLAZE)
	latch()
	end()
	latch()

func juice() -> void:
	disk(v(0,-13),36,42,31,SKY)
	disk(v(0,-20),33,31,33,PAPAYA)
	disk(v(0,28),39,5,34,TEAL)
	disk(v(0,32),35,3,31,GLAZE)
	coin(v(-6,-20,33),20,4,GLAZE)
	coin(v(-6,-20,36),17,3,GOLD)
	for n in 4:
		var ray:=roll(PI*n/4.0).y*15
		rod(v(-6,-20,39)-ray,v(-6,-20,39)+ray,1.3,GLAZE)
	twig(v(-8,-7,41),.53,LEAF)
	rod(v(6,31,8),v(16,55,8),5,CHERRY,true)
	rod(v(16,55,8),v(43,60,8),5,CHERRY,true)
	for i in 3:
		var p:=v(8+i*5,35+i*10,15)
		hinge("juice",p,i)
		bubble(p,4.4,LEMON)
		latch()
	for j in 3:
		var p:=v(-36-j*5,40+j*5)
		hinge("sip",p,j)
		sparkle(p,5+j*1.45)
		latch()

func knapsack() -> void:
	hoop(v(0,46,-4),20,15,ROAST,Basis.IDENTITY)
	box(v(0,-6),46,50,26,BLUE)
	for side in [-1,1]:
		box(v(48*side,-25,3),10,22,17,WAVE)
		box(v(48*side,-8,3),11,5,18,TEAL)
		box(v(19*side,-6,25),18,43,6,SKY)
	hinge("zip_seam",v(0,-46,30))
	box(v(0,-4,32),4.3,41,2.4,MARINE)
	for j in 10:box(v(0,-42+8*j,35),6,2,2,GLAZE)
	latch()
	hinge("zip",v(0,34,39))
	coin(v(0,34,39),9,4,GOLD)
	hoop(v(0,21,40),7,11,GOLD,Basis.IDENTITY)
	latch()
	painted_heart(v(-23,5,32),11,CHERRY)

func soft_mop() -> void:
	hinge("puddle",v(0,-49))
	egg(v(0,-51),65,4,33,SKY)
	egg(v(-35,-47,13),18,2.4,7,MILK)
	latch()
	hinge("mop",v(0,-34))
	rod(v(0,-31),v(31,54),5.7,TOAST,true)
	rod(v(27,44),v(32,59),6.9,TEAL,true)
	box(v(0,-32),33,9,16,MARINE)
	for i in 9:
		var k:=float(i-4)
		egg(v(8.8*k,-43,8+4*sin(i)),6,17,10,GLAZE if i%2==0 else CHALK,roll(k*.18))
	latch()
	for side in [-1,1]:
		hinge("clean",v(48*side,-19),side)
		sparkle(v(48*side,-19),9,LEMON)
		latch()

func turning_top() -> void:
	hinge("top",v(0,-56))
	cone(v(0,-23),46,34,40,TEAL,roll(PI))
	disk(v(0,-6),48,7,43,LEMON)
	egg(v(0,2),49,21,43,CHERRY)
	disk(v(0,4),52,4,45,GOLD)
	disk(v(0,17),36,5,32,IRIS)
	disk(v(0,33),9,17,9,TOAST)
	bead(v(0,48),13,PEACH)
	for i in 10:
		var b:=yaw(i*TAU/10)
		bead(v(0,10)+b.z*39,4,GLAZE if i%2==0 else TEAL)
	latch()

func stew(word:String) -> void:
	for side in [-1,1]:
		hoop(v(55*side,-17),17,13,ROAST,Basis.IDENTITY)
	disk(v(0,-23),52,30,41,CHERRY)
	disk(v(0,4),55,5,43,PAPAYA)
	disk(v(0,8),49,3,39,CURRY)
	for i in 7:
		var p:=yaw(i*TAU/7)
		egg(v(0,11)+p.z*23,7,3.6,5,VANILLA if i%2==0 else LEAF)
	if word=="pot":
		hinge("lid",v(0,12))
		egg(v(0,14),56,13,44,TEAL)
		disk(v(0,12),57,4,45,WAVE)
		bead(v(0,29),9,ROAST)
		latch()
	if word=="dot":
		hinge("dot",v(0,-23,42))
		coin(v(0,-23,42),17,3,LEMON)
		latch()
		hinge("dauber",v(0,-21,50))
		rod(v(0,-21,50),v(39,35,51),7,IRIS,true)
		bead(v(0,-21,50),13,LEMON)
		rod(v(30,22,51),v(40,36,51),8,ROAST,true)
		latch()
	if word=="hot":
		hinge("cool",v(47,4,41))
		begin(v(47,4,41),roll(.22))
		rod(v(0,-16),v(0,29),3.8,TOAST,true)
		egg(v(0,37),25,23,5,WAVE)
		for i in 5:
			rod(v(0,15,6),v(-19+9.5*i,51-2*(i-2)*(i-2),6),1.2,VANILLA,true)
		end()
		latch()
	if word!="dot":
		for i in 3:
			var p:=v((i-1)*18,33+3*i,4)
			hinge("steam",p,i)
			egg(p,6,12,6,VANILLA,roll(.17))
			latch()

func clean_rug() -> void:
	hinge("blanket")
	box(v(0,0),60,45,7,IRIS)
	box(v(0,0,7),55,40,3,VANILLA)
	box(v(0,0,9),48,32,4,0xc096f1)
	for side in [-1,1]:
		for j in 8:
			var y:=j*11-38
			rod(v(58*side,y),v(70*side,y),2.7,LEMON,true)
		for s in [-1,1]:flower(v(32*side,s*18,13),8,PINK,Basis.IDENTITY)
	flower(v(0,0,13),23,GOLD,Basis.IDENTITY,CHERRY)
	latch()
	for i in 5:
		hinge("dust",v(18*(i-2),-7,25),i)
		bead(v(18*(i-2),-7,25),4.6,HONEY)
		latch()

func milk_mug() -> void:
	hoop(v(39,-13),26,24,TEAL,Basis.IDENTITY)
	disk(v(-7,-14),41,39,36,WAVE)
	disk(v(-7,24),43,4.5,38,TEAL)
	disk(v(-7,26),38,3,34,GLAZE)
	painted_heart(v(-7,-12,36),17,CHERRY)
	hinge("spoon",v(-7,25,0))
	rod(v(11,24),v(26,58),4,STEEL,true)
	egg(v(26,56),6.4,10.5,4,CHALK,roll(-.36))
	latch()
	for i in 3:
		hinge("swirl",v(-7,27),i)
		bead(v(-21+14*i,29,13),4,0xc3dfef)
		latch()

func little_sun() -> void:
	hinge("sun",v(0,8))
	hinge("rays",v(0,8))
	for i in 11:
		var b:=roll(TAU*i/11.0)
		egg(v(0,8)+b.y*46,5.6,11,6,CURRY,b)
	latch()
	coin(v(0,8),36,15,GOLD)
	coin(v(0,8,12),31,8,LEMON)
	merry(v(0,9,20),11)
	latch()
	cloud(v(-29,-40,32),.98,GLAZE)
	cloud(v(29,-37,33),.83,CHALK)

func bread_box() -> void:
	box(v(0,-35),58,20,39,TOAST)
	box(v(0,-37,38),55,11,4,PEACH)
	box(v(0,-34,43),18,4.5,5,BROWN)
	hinge("bread_lid",v(0,-19,-32))
	box(v(0,-11),60,9,41,TEAL)
	rod(v(-12,-1),v(12,-1),4.8,GOLD,true)
	latch()
	hinge("bun",v(0,7))
	egg(v(0,4,4),37,25,32,PEACH)
	disk(v(0,-8,4),34,5,29,HONEY)
	for j in 7:
		var x:=float(j%4-1)*12-6
		var y:=23.0-7*int(j/4)-absf(x)*.22
		egg(v(x,y,22-absf(x)*.2),1.8,4,1.6,VANILLA,roll(j*.9))
	latch()

func little_hut() -> void:
	box(v(0,-16),55,39,32,PEACH)
	box(v(-35,25,-15),9,28,10,SPICE)
	for s in [-1,1]:
		box(v(31*s,33),39,8,42,CHERRY,roll(-s*.58))
		box(v(31*s,32,39),39,6.5,5,PAPAYA,roll(-s*.58))
	box(v(-10,-11,32),31,28,5,BROWN)
	box(v(-10,-11,37),26,23,3,MARINE)
	squirrel(v(-10,-12,40),.41)
	hinge("shutter",v(-10,-11,61))
	box(v(-10,-11,61),27,24,3,TEAL)
	for j in 4:box(v(-10,-26+j*10,65),23,3,2,WAVE)
	latch()
	box(v(-10,-38,43),37,4,9,ROAST)
	for s in [-1,1]:flower(v(43*s,-44,46),11,GOLD,Basis.IDENTITY)
	star(v(0,34,44),11,LEMON,Basis.IDENTITY)

func hazelnut() -> void:
	squirrel(v(40,-9,-3),.85)
	hinge("nut",v(-35,-21,24))
	begin(v(-35,-21,24),roll(.16))
	egg(v(0,-7),25,28,22,TOAST)
	disk(v(0,8),27,9,25,ROAST)
	egg(v(0,13),26,10,23,BROWN)
	rod(v(0,16),v(-5,29),3.7,ROAST,true)
	egg(v(6,25),11,5,6,LEAF,roll(.52))
	egg(v(-12,-12,18),3,8,3,CREAM,roll(.3))
	end()
	latch()

func star_punch() -> void:
	box(v(0,-39),62,15,40,IRIS)
	box(v(-40,2,-21),18,40,17,VIOLET)
	box(v(-4,-20),72,3,22,LEMON)
	hinge("punch",v(0,26))
	box(v(0,23),58,16,35,IRIS)
	disk(v(10,42),27,7,24,CHERRY)
	star(v(9,23,36),13,LEMON,Basis.IDENTITY)
	disk(v(8,2),20,9,19,VIOLET)
	latch()
	hinge("paper_star",v(8,-10,42))
	token(v(8,-12,44),.84)
	latch()

func bubble_tub() -> void:
	for side in [-1,1]:bead(v(39*side,-49),10,ROAST)
	egg(v(0,-20),64,33,42,TEAL)
	disk(v(0,0),68,7,43,WAVE)
	disk(v(0,5),60,4,38,SKY)
	hoop(v(-50,21,-14),11,20,STEEL,Basis.IDENTITY)
	rod(v(-60,25,-14),v(-60,-4,-14),5.1,STEEL,true)
	for j in 13:
		var p:=v((j%6-2.5)*16,15+13*(j/6)+5*cos(j),-4+8*sin(j*.22))
		hinge("foam",p,j)
		bubble(p,8+4*(j%3),GLAZE if j%2==0 else CHALK)
		latch()
	for j in 3:
		var p:=v(19*j,32+9*j,8)
		hinge("float",p,j)
		bubble(p,9+j*2,SKY)
		latch()
	painted_heart(v(0,-23,41),12,VANILLA)

func dry_off() -> void:
	teddy(v(0,0),.93,"cub")
	for n in 5:
		var p:=v((n-2)*16,7+6*cos(n),33)
		hinge("drips",p,n)
		spritz(p,5.5)
		latch()
	hinge("towel",v(0,-22,40))
	box(v(0,-22,40),41,16,6,WAVE)
	for side in [-1,1]:box(v(side*31,-22,46),3.8,16,1.9,GLAZE)
	star(v(0,-22,47),9,VANILLA,Basis.IDENTITY)
	latch()

func sculpt(word:String) -> void:
	match word:
		"cat":kitten()
		"hat":straw_hat()
		"mat":rolled_mat()
		"fan":pinwheel_fan()
		"pan":griddle()
		"van":picnic_van()
		"map":travel_map()
		"cap":baseball_cap()
		"nap":sunshade()
		"hen":little_hen()
		"pen":fountain_pen()
		"ten":ten_chicks()
		"jet":jump_jet()
		"wet":wet_day()
		"net":catch_star()
		"pig":piglet()
		"dig":digging()
		"big":garden_flower()
		"sit":small_stool()
		"fit":star_socket()
		"hit":snare()
		"dip":fruit_dip()
		"sip":juice()
		"zip":knapsack()
		"mop":soft_mop()
		"top":turning_top()
		"hop":bunny(Vector3.ZERO,1.0,"hop")
		"pot","dot","hot":stew(word)
		"bug":ladybug()
		"rug":clean_rug()
		"mug":milk_mug()
		"sun":little_sun()
		"bun":bread_box()
		"run":running_dog()
		"hut":little_hut()
		"nut":hazelnut()
		"cut":star_punch()
		"cub":teddy(Vector3.ZERO,1.0,"cub")
		"tub":bubble_tub()
		"rub":dry_off()
