extends "res://english/tales/cutouts.gd"
## 每边一小片有毛边和折痕的纸景。留出书脊、页角和暖色纸张，不再叠一块通栏底板。
const PAPER := [
	["f9d7ac","fde9c9"], ["a8daa1","d7edb5"], ["ecc191","ffe0ae"],
	["bae09a","e0efb8"], ["b7c8d8","dfebec"], ["b2d989","e0efb1"],
	["aed8da","d8f0e7"], ["b7dceb","edf7fd"], ["afdbed","d9f3f4"],
	["a2d99a","d3ecb9"], ["f2c984","ffe4aa"], ["9ad9e8","cfebee"],
	["edc7a2","fee7bd"], ["dfb4c5","f8d9d3"], ["91cd91","cae9a3"],
	["a6cf80","cbe4a5"], ["85cada","bee8e9"], ["a899d1","d8c6eb"]
]

## 纸景依次为远景、风雪、地毯。保留原来遮挡顺序，让云、雪花和星星一直活动。
func scenery() -> void:
	for part in 3:backdrop(part)

func backdrop(part:int) -> void:
	reset()
	match part:
		0:_distance(book.island)
		1:_weather(book.island)
		2:_ground(book.island)

func _distance(island:int) -> void:
	match island:
		0:
			_flags(203,565,193,6)
			_fence(728,392,322)
			_bush(1008,393,65)
			_bush(731,389,53)
		1:
			_scallop(365,370,186,86,Color("d8edc0"))
			_scallop(897,366,191,95,Color("e2edc4"))
			_fence(217,373,346)
		2:
			_awning(219,581,198)
			_awning(706,1060,198)
			_counter(380,427,349)
			_counter(895,428,332)
		3:
			_bush(390,386,108)
			_bush(868,390,81)
		4:
			_flags(201,583,197,7)
			_flags(686,1076,197,7)
			_roofs(201,362,5)
			_roofs(726,363,5)
		5:
			_scallop(388,376,181,82,Color("d9ebb6"))
			_scallop(898,377,193,91,Color("d7eac3"))
		6:
			_shelf(354,246,253)
			_shelf(947,248,167)
			for pin_x in [213,516,906,1072]:
				bead(pin_x,298,6,Color("d6beb8"))
		7:
			_peaks(198,313)
			_peaks(687,309)
		9:
			_bush(264,379,61)
			_bush(932,374,109)
			_grasses(445,414,157)
			_grasses(840,416,168)
		10:
			_sea(389,388)
			_sea(891,389)
		11:
			_peaks(193,329)
			_peaks(688,329)
		12:
			_shelf(377,234,318)
			_flags(753,1054,196,5)
			_floorplanks(405,414)
			_floorplanks(882,414)
		14:
			_flags(207,606,190,7)
			_flags(687,1075,190,7)
			_fence(253,371,311)
			_fence(726,370,291)
		15:
			_bush(319,374,104)
			_bush(915,380,87)
			_grasses(504,411,136)
		16:
			_sea(388,389)
			_sea(891,391)

func _weather(island:int) -> void:
	var offset := sin(book.clock*1.4)*3.0
	match island:
		1:
			_sky_cloud(414+offset,234,94)
			_sky_cloud(872+offset,202,78)
		3:
			_sky_cloud(373+offset,220,95)
			_sky_cloud(907-offset,226,114)
		5:
			_sky_cloud(401+offset,211,102)
			_sky_cloud(868-offset,227,93)
		7:
			for i in 16:
				var x := 200+(i*153)%868
				var y := 186+fposmod(i*65.0+book.clock*16,183.0)
				_snow(x,y,5+i%4)
		8:
			_sky_cloud(330+offset,238,142)
			_sky_cloud(942+offset,229,115)
		9:
			_sky_cloud(348-offset,227,97)
		10:
			_sky_cloud(309+offset,218,108)
			_gulls(925+offset,220)
		11:
			_gulls(505+offset,206)
		13:
			_sky_cloud(875+offset,203,87)
		15:
			_sky_cloud(417+offset,212,99)
			_sky_cloud(986-offset,233,96)
		16:
			_gulls(292+offset,223)
			_sky_cloud(971-offset,213,94)
		17:
			for cx in [391,883]:
				_scallop(cx,305,182,114,Color("dad7ef"))
				for i in 9:
					var p := Vector2(cx-164+(i*103)%318,213+(i*59)%148)
					star(p.x,p.y,5+i%3+1.8*sin(book.clock*1.8+i),IVORY)
			_sky_cloud(289+offset,297,101)
			_sky_cloud(979-offset,265,89)

func _ground(island:int) -> void:
	var low := Color(PAPER[island][0])
	var tint := Color(PAPER[island][1])
	match island:
		1:
			if book.page_number > 0:
				oval(497,414,126,29,SKY)
				oval(780,415,124,33,SKY)
		3:
			for i in 3:
				arc(734,397,190+i*9,-1.8,-.9,8,[Color("f8c4b8"),Color("ffe5a6"),Color("c0e5c6")][i])
		5:
			_bush(305,397,62)
		8:
			_scallop(394,397,154,59,Color("bddfbb"))
			_scallop(924,397,155,54,Color("d3e8b4"))
		11:
			if book.page_number == 1:
				_sea(390,410)
				_sea(890,408)
		13:
			_bush(273,385,65)
			_bush(890,391,98)
			_scallop(429,387,173,51,Color("ebd0d3"))
			_heart_branch(216,212,75)
			_heart_branch(1042,218,54)
	for cx in [396,884]:
		oval(cx,451,220,40,Color("75473724"))
		oval(cx,444,222,41,low)
		oval(cx,438,222,40,tint)
		seam(cx-139,465,cx+144,465,Color(1,1,1,.78),17,2.2)
		if island in [0,1,3,5,9,14,15]:
			for side in [-1.0,1.0]:
				flower(cx+184*side,444,8,IVORY)
				flower(cx+160*side,454,6,BLUSH)
		elif island in [8,10,11,16,17]:
			for j in 3:
				var x:float = cx-122+j*109
				curve(x,447,x+15,454,x+33,447,2.5,Color(1,1,1,.68))

func _scallop(x:float, y:float, width:float, height:float, tint:Color) -> void:
	oval(x,y,width,height,tint)
	oval(x+width*.23,y-height*.55,width*.59,height*.58,tint)
	oval(x-width*.36,y-height*.40,width*.48,height*.63,tint)

func _flags(left:float, right:float, y:float, count:int) -> void:
	curve(left,y,(left+right)*.5,y+42,right,y,3,Color("c69272"))
	var palette := [Color("fd9c89"),Color("ffd477"),Color("91d2c4"),Color("e3acd8")]
	for i in count:
		var t := (i+.5)/count
		var x := lerpf(left,right,t)
		var ty := y+84*t*(1-t)
		poly([x-15,ty,x+15,ty,x+3,ty+24],palette[i%4])
		dot(x,ty+6,3,IVORY)
	bead(left,y,5,HONEY)
	bead(right,y,5,HONEY)

func _fence(left:float, bottom:float, width:float) -> void:
	for i in 8:
		var x := left + i*width/7
		rect(x,bottom-19,17,75,7,Color("f4d09e"))
		rect(x,bottom-22,12,74,6,Color("ffe7bf"))
	for i in 2:
		rect(left+width*.5,bottom-40+i*26,width+32,11,4,Color("f5cd99"))

func _bush(x:float, y:float, size:float) -> void:
	for i in 3:
		oval(x+(i-1)*size*.47,y+8*abs(i-1),size*.48,size*.56,[Color("a6d99a"),Color("bde5ad"),Color("a3d69d")][i])
	for i in 5:
		flower(x+(i-2)*size*.33,y+sin(i*1.7)*size*.31,size*.11,IVORY)

func _sky_cloud(x:float,y:float,size:float) -> void:
	oval(x,y,size*.53,size*.16,Color("cfe6ec"))
	oval(x-size*.22,y-6,size*.22,size*.16,Color("cfe6ec"))
	oval(x+size*.07,y-6,size*.22,size*.21,Color("cfe6ec"))
	oval(x,y-2,size*.48,size*.13,Color("e0f1f5"))
	stroke(x-size*.18,y+size*.26,x+size*.26,y+size*.26,3.2,Color("cfe6ec"))

func _awning(left:float,right:float,y:float) -> void:
	var width := (right-left)/9.0
	for i in 9:
		var tint := Color("ffd9c7") if i%2 else Color("ed9b7d")
		rect(left+(i+.5)*width,y+12,width+1,33,6,tint)
		oval(left+(i+.5)*width,y+25,width*.5,13,tint)
	rect((left+right)*.5,y,right-left+11,12,6,Color("dda479"))

func _counter(x:float,y:float,width:float) -> void:
	rect(x,y,width,47,13,Color("d69763"))
	rect(x,y-20,width+15,18,7,Color("f6bc7c"))
	seam(x-width*.45,y,x+width*.45,y,OAT,13,2)

func _roofs(x:float,y:float,count:int) -> void:
	for i in count:
		var dx := x+i*73
		var h := 62+i*17%42
		rect(dx+31,y-h*.44,61,h,6,Color("f3ddbf"))
		poly([dx-2,y-h+5,dx+31,y-h-15,dx+64,y-h+5],Color("deb7a2"))
		rect(dx+31,y-h+19,21,20,5,Color("c2dedf"))

func _shelf(x:float,y:float,width:float) -> void:
	rect(x,y,width,11,5,Color("e8b796"))
	for i in 4:
		rect(x+(i-1.5)*26,y-24,18,39+i%2*9,4,[Color("93d7c9"),Color("facd8b"),Color("f5b59d"),Color("bfc4e9")][i])

func _peaks(x:float,y:float) -> void:
	for i in 3:
		var dx := x+i*122
		var h := 73+(i%2)*43
		poly([dx,y+46,dx+76,y-h,dx+154,y+46],Color("c0dfeb") if i%2 else Color("d6eaf2"))
		poly([dx+50,y-h+49,dx+76,y-h,dx+103,y-h+49,dx+83,y-h+39,dx+68,y-h+54],IVORY)

func _snow(x:float,y:float,r:float) -> void:
	for i in 3:
		var p := Vector2.from_angle(PI*i/3)*r
		stroke(x-p.x,y-p.y,x+p.x,y+p.y,2.1,Color("a1d7ed"))

func _grasses(x:float,y:float,width:float) -> void:
	for i in 8:
		var dx := x-width*.45+i*width*.13
		oval(dx,y-19,8,26+i%3*13,Color("91ca76"),.37*(i%3-1))

func _sea(x:float,y:float) -> void:
	oval(x,y,209,46,Color("abe2e8"))
	for i in 6:
		var dx := x-168+i*68
		oval(dx,y-28,36,27,Color("abe2e8"))
		curve(dx-29,y-22,dx,y+1,dx+29,y-22,4,Color("e2f6ee"))

func _gulls(x:float,y:float) -> void:
	for i in 3:
		var dx := x+(i-1)*39
		var dy := y+i%2*17
		for side in [-1.0,1.0]:
			curve(dx,dy,dx+side*5,dy-11,dx+side*16,dy-8,3.3,Color("80afbe"))

func _floorplanks(x:float,y:float) -> void:
	for i in 3:
		rect(x,y+i*14,326-i*21,12,5,Color("eac39b"))

func _heart_branch(x:float,y:float,length:float) -> void:
	stroke(x,y,x,y+length,2.8,Color("d5a395"))
	bead(x,y,5,HONEY)
	heart(x,y+length,14,BLUSH)
