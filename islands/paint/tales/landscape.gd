extends "res://paint/tales/board.gd"

## 共用剪纸笔法。只在人和物背后留下水彩色团，页边、折缝和暖白底纸由书台透出。
func move_piece(start: int, x: float, y: float, k: float, tilt: float = 0.0, flip: bool = false) -> void:
	var transform := Transform2D(deg_to_rad(tilt),Vector2(x,y))
	transform.x*=(-k if flip else k)
	transform.y*=k
	for i in range(start,art.size()):
		var op: Dictionary=art[i]
		if op.kind=="bead":
			op.p=transform*op.p
			op.radius*=k
		else:
			op.path=transform*op.path
			op.width*=k
			if op.kind=="shape":
				op.poly=op.path.slice(0,-1)
				op.lift*=k

func blob(x: float, y: float, rx: float, ry: float, c: Color, strength: float = .60) -> void:
	var coords := []
	var seed_angle := x*.121+y*.017
	for i in 17:
		var a := TAU*i/17.0
		var scale := .94+.037*sin(a*4+seed_angle)+.024*sin(a*7-seed_angle)
		coords.append(x+rx*cos(a)*scale)
		coords.append(y+ry*sin(a)*scale)
	shape(curve(coords,true,4),Color(c,strength),0)

func sparkles(coords: Array, tint: Color = GOLD) -> void:
	var i := 0
	for p in pts(coords):
		gleam(p.x,p.y,8+3*(i%3),tint)
		bead(p.x+12,p.y-9,2.8,tint,false)
		i+=1

func strip(line: PackedVector2Array, c: Color, w: float = 8, rim: Color = EDGE) -> void:
	thread(line,rim,w+4)
	thread(line,c,w)

func sewn(line: PackedVector2Array, c: Color = WHITE, w: float = 2.4) -> void:
	var dash := 0.0
	for i in range(1,line.size()):
		var p := line[i-1]
		var q := line[i]
		var dist := p.distance_to(q)
		if dist<.01:continue
		var cursor := 0.0
		while cursor<dist:
			var take := minf(7-dash if dash<7 else 13-dash,dist-cursor)
			if dash<7 and take>.04:
				thread(PackedVector2Array([p.lerp(q,cursor/dist),p.lerp(q,(cursor+take)/dist)]),c,w)
			cursor+=maxf(.01,take)
			dash=fposmod(dash+maxf(.01,take),13)

func looking(x: float, y: float, gap: float, k: float, mood: String = "") -> void:
	for side in [-1,1]:
		var px: float=x+side*gap
		shape(oval(px+side*8*k,y+10*k,9*k,5*k),Color("#ff9897"),0)
		match mood:
			"sleep","happy":
				var a := 8 if mood=="sleep" else 188
				thread(arc(px,y,7*k,5*k,a,a+164),DEEP,3.8*k)
			_:
				bead(px,y,5.4*k,DEEP)
				bead(px-1.6*k,y-1.8*k,1.8*k,WHITE,false)
	match mood:
		"o","wow":shape(oval(x,y+10*k,4.7*k,6*k),PLUM,2*k,DEEP)
		"fret":thread(arc(x,y+13*k,6*k,4*k,199,341),DEEP,3*k)
		"happy":shape(arc(x,y+6*k,9*k,9*k,0,180),ROSE,2.5*k,DEEP)
		"eyes":pass
		_:thread(arc(x,y+5*k,7*k,6*k,12,168),DEEP,3*k)

func bow(x: float, y: float, k: float = 1.0, c: Color = ROSE, tilt: float = 0) -> void:
	var start := art.size()
	for side in [-1,1]:
		shape(curve([0,0,18*side,-12,23*side,-4,21*side,10,14*side,10],true),c,2.6,EDGE,2)
		thread(pts([6*side,0,14*side,-2]),c.darkened(.21),2.7)
	bead(0,0,7.5,GOLD)
	move_piece(start,x,y,k,tilt)

func sun(x: float, y: float, r: float, mood: String = "happy") -> void:
	for i in 12:
		var ray := Vector2.from_angle(TAU*i/12+.13)
		var center := Vector2(x,y)
		thread(PackedVector2Array([center+ray*r*1.24,center+ray*r*(1.51+.1*(i%2))]),GOLD,r*.16)
	shape(disc(x,y,r),LEMON,3,GOLD,2)
	if mood!="plain":looking(x,y-r*.06,r*.37,r*.021,mood)

func cloud(x: float, y: float, k: float = 1.0, c: Color = WHITE, mood: String = "plain") -> void:
	var start := art.size()
	shape(curve([-53,16,-63,0,-53,-15,-37,-16,-27,-35,-3,-39,14,-25,34,-27,45,-12,61,-6,64,10,49,21,12,21,-19,23],true),c,2.5,Color("#97cddd"),3)
	thread(curve([-30,-21,-20,-31,-5,-32]),Color(WHITE,.88),4)
	if mood!="plain":looking(1,-2,19,.9,mood)
	move_piece(start,x,y,k)

func sky_puffs(variant: int = 0) -> void:
	var x := 325+variant%3*230
	blob(x,275,83,91,SKY,.26)
	cloud(x,237,.79)
	cloud(1030-variant%3*164,209,.57)
	for p in [Vector2(398,219),Vector2(918,258)]:
		thread(arc(p.x-9,p.y,10,8,202,342,0,12),Color(LAKE,.65),2.7)
		thread(arc(p.x+9,p.y,10,8,198,340,0,12),Color(LAKE,.65),2.7)

func grass(x: float, y: float, k: float = 1, c: Color = SAGE) -> void:
	var start := art.size()
	for side in [-1,1]:
		thread(curve([0,0,side*7,-13,side*14,-16]),c,5)
	thread(curve([0,0,-2,-15,2,-24]),c,5.2)
	move_piece(start,x,y,k)

func meadow(variant: int = 0) -> void:
	var bright: Color=[Color("#bee480"),Color("#bbdfab"),Color("#efce83"),Color("#acc9ec")][variant%4]
	var far: Color=[MINT,LIME,PEACH,LILAC][variant%4]
	blob(488,423,235,64,far,.46)
	blob(881,411,230,79,far,.41)
	shape(curve([251,458,337,427,451,439,556,411,707,433,824,426,955,438,1070,425,1100,460,991,479,786,491,575,480,370,486],true),Color(bright,.86),0)
	for i in 7:
		var x := 268+(i*177+variant*29)%820
		var y := 452+(i*41+variant*8)%29
		if i%3==0:grass(x,y,.68,SAGE)
		else:flower(x,y,8+i%3*2,[PEARL,ROSE,GOLD][i%3])
		bead(x+15,y-3,3,WHITE,false)

func pond(y: float = 418, depth: float = 63, c: Color = SKY) -> void:
	blob(687,y,422,depth,c,.56)
	for i in 7:
		var px := 315+i*108
		var py := y+sin(i*3.9+depth)*depth*.43
		thread(wave(px,py,65+9*(i%3),2.7,1.3),Color(WHITE,.86),4)
		thread(wave(px+18,py+11,34,1.6,.8),Color(LAKE,.38),3)

func night(x: float = 700, y: float = 328, width: float = 384, height: float = 149) -> void:
	blob(x,y,width,height,Color("#6664ab"),.86)
	blob(x-8,y+4,width*.91,height*.85,Color("#425693"),.6)
	for j in 19:
		var q := Vector2.from_angle(j*2.404)
		var r := sqrt((j+1.0)/20.0)*.87
		var p := Vector2(x,y)+q*Vector2(width,height)*r
		if j%3==0:gleam(p.x,p.y,6+j%4,LEMON)
		else:bead(p.x,p.y,1.8+(j%4)*.65,Color(WHITE,.9),false)

func festoon(x1: float, x2: float, y: float, sag: float = 32, count: int = 7) -> void:
	var line := PackedVector2Array()
	for i in count*5+1:
		var t := i/(count*5.0)
		line.append(Vector2(lerpf(x1,x2,t),y+sin(t*PI)*sag))
	thread(line,EARTH,3.2)
	for i in count:
		var a := line[i*5+1]
		var b := line[i*5+4]
		var tip := a.lerp(b,.5)+Vector2(3,19+6*(i%2))
		shape(PackedVector2Array([a,b,tip]),[PEONY,BUTTER,AQUA,MAUVE][i%4],1.8,WHITE,2)

func stage_floor(x: float = 690, y: float = 446, rx: float = 390, c: Color = PEACH) -> void:
	shape(oval(x,y,rx,43),Color(c,.72),0)
	thread(arc(x,y,rx-12,34,12,165),Color(WHITE,.90),3)
	for i in 7:
		var dx := (float(i)-3)*rx*.237
		var h := 31*sqrt(1.0-pow(dx/rx,2))
		thread(pts([x+dx*.88,y-h,x+dx*1.04,y+h]),Color(HONEY,.22),2.5)

func bank(x: float, y: float, w: float, k: float = 1) -> void:
	shape(oval(x,y,w,37*k),Color("#b07d56"),3,EARTH,3)
	shape(oval(x,y-13*k,w+3,31*k),LIME,3,SAGE,1.5)
	for i in 3:
		grass(x+(i-1)*w*.55,y-(21+6*(i%2))*k,.73*k)
		bead(x+6+(i-1)*w*.59,y-8*k,4*k,LEMON)

func tree(x: float, y: float, k: float = 1, c: Color = LIME, bare: bool = false) -> void:
	var start := art.size()
	shape(curve([-24,0,-11,-28,-7,-102,-11,-155,10,-159,13,-88,17,-28,26,0],true),HONEY,4,EARTH,3)
	for s in [-1,1]:
		strip(curve([0,-65,42*s,-86,69*s,-141]),HONEY,12,EARTH)
		strip(curve([0,-112,29*s,-142,38*s,-178]),HONEY,8,EARTH)
		strip(curve([35*s,-85,64*s,-91,87*s,-113]),HONEY,7,EARTH)
	thread(curve([-3,-32,2,-48,-3,-56]),EARTH,3)
	if not bare:
		for p in [Vector3(-57,-116,44),Vector3(47,-117,54),Vector3(-22,-159,60),Vector3(29,-174,38)]:
			shape(disc(p.x,p.y,p.z),c,3,c.darkened(.22),3)
		for i in 10:
			var px := -69+(i*31)%145
			var py := -177+(i*47)%68
			thread(arc(px,py,7,6,18,162),c.darkened(.17),3)
	move_piece(start,x,y,k)

func house(x: float, y: float, k: float = 1, c: Color = PEONY, lit: bool = false) -> void:
	var start := art.size()
	shape(box(-48,-78,96,78,10),PLASTER,3.5,EARTH,3)
	shape(box(22,-112,16,39,3),HONEY,3,EARTH)
	shape(curve([-60,-75,-39,-101,1,-127,38,-101,60,-75,32,-71,-34,-71],true),c,4,EDGE,4)
	thread(curve([-42,-89,-9,-114,0,-117]),Color(WHITE,.55),4)
	shape(box(-12,-45,25,44,10),HONEY,3,EARTH)
	bead(5,-21,3,GOLD)
	for side in [-1,1]:
		shape(disc(side*30,-49,10.5),LEMON if lit else SKY,3,EARTH)
		thread(pts([side*30,-58,side*30,-40]),EARTH,2)
	move_piece(start,x,y,k)

func hill_town(y: float = 456, lit: bool = false) -> void:
	for i in 5:
		house(322+i*171,y-(i*31)%28,.49+.12*(i%3),[PEONY,MAUVE,AQUA,ORANGE,ROSE][i],lit)

func underwater() -> void:
	blob(492,343,239,140,SKY,.53)
	blob(851,333,259,151,MINT,.38)
	for i in 10:
		var p := Vector2(274+(i*113)%791,195+(i*67)%198)
		var r := 5.0+i%4*3.7
		shape(disc(p.x,p.y,r),Color(SKY,.27),1.8,Color(WHITE,.96))
		bead(p.x-r*.31,p.y-r*.4,r*.19,WHITE,false)
	blob(679,462,419,39,Color("#f6cb85"),.81)
	for side in [-1,1]:
		var x: float=679+side*366
		for i in 4:
			var h := 56+i*21
			var px: float=x+(i-1.5)*18
			thread(wave(px,454,h,6.5,1.5,i,-90),[SAGE,TEAL,AQUA,LIME][i],11)
		shape(oval(x,458,31,13),LILAC,2.6,PLUM,3)
	for i in 9:
		bead(364+i*81,465+11*sin(i*2.3),3+i%4,[WHITE,PEACH,ORANGE][i%3])

func ribbon(x: float, y: float, w: float, h: float, c: Color = PEACH) -> void:
	shape(box(x,y,w,h,15),c,3.6,EDGE,5)
	sewn(pts([x+9,y+12,x+w-9,y+12]),PEARL,2.8)
	sewn(pts([x+9,y+h-12,x+w-9,y+h-12]),PEARL,2.8)

func gleam_ball(x: float, y: float, r: float, c: Color = SKY) -> void:
	shape(disc(x,y,r),Color(c,.34),3.5,c.darkened(.18),3)
	thread(arc(x,y,r*.86,r*.86,199,246),WHITE,maxf(2,r*.09))
	thread(arc(x,y,r*.85,r*.85,21,99),Color(WHITE,.71),maxf(2,r*.054))
	bead(x-r*.15,y-r*.71,r*.073,WHITE,false)
