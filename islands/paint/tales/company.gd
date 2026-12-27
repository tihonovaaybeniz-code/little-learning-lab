extends "res://paint/tales/friends.gd"

func acorn(x: float, y: float, k: float = 1, tilt: float = 0, c: Color = ORANGE) -> void:
	var a := art.size()
	shape(curve([-19,-9,-17,10,-1,25,16,10,19,-9,0,-16],true),c,3.2,EARTH,2)
	thread(pts([1,-15,5,-28]),EARTH,5)
	shape(curve([-23,-7,-18,-17,0,-23,18,-17,23,-7,13,-4,0,-6,-12,-3],true),HONEY,2.8,EARTH,2)
	thread(curve([-11,0,-9,7,-4,12]),LEMON,3)
	move_piece(a,x,y,k,tilt)

func squirrel(x: float, y: float, k: float = 1, flip: bool = false, nut: bool = false) -> void:
	var a := art.size()
	shape(curve([-14,47,-68,39,-91,5,-87,-39,-61,-58,-34,-52,-27,-23,-47,-13,-59,-26,-60,-6,-22,18],true),ORANGE,4,EARTH,4)
	thread(curve([-74,15,-81,-19,-67,-41,-49,-42]),PEACH,9)
	shape(oval(0,21,32,35),ORANGE,3.5,EARTH,3)
	shape(oval(10,27,20,22),PLASTER,0)
	for s in [-1,1]:
		shape(oval(s*14,54,15,7),HONEY,3,EARTH)
		shape(oval(7+s*27,-54,12,21,s*22),ORANGE,3,EARTH)
		shape(oval(7+s*27,-54,6,14,s*22),PEONY,0)
	shape(oval(8,-26,41,33),ORANGE,3.5,EARTH,3)
	shape(curve([-26,-16,-5,-21,7,-31,21,-20,44,-16,24,2,-3,3],true),PLASTER,0)
	looking(12,-26,16,1.0)
	if nut:acorn(33,20,1.03,14)
	shape(oval(7,21,16,9,20),ORANGE,3,EARTH)
	move_piece(a,x,y,k,0,flip)

func hedgehog(x: float, y: float, k: float = 1, spines: bool = false) -> void:
	var a := art.size()
	for dx in [-40,34]:shape(oval(dx,38,15,8),CLAY,3,EARTH)
	shape(curve([-64,20,-58,-14,-30,-40,10,-42,46,-25,55,0,78,15,61,32,18,40,-33,40],true),PEACH,3.4,EARTH,4)
	shape(curve([-64,19,-57,-15,-30,-40,10,-42,43,-26,20,0,4,33,-35,40],true),HONEY,3,EARTH)
	if spines:
		for i in 9:
			var p := Vector2(-11,3)+Vector2(cos(PI+i*.33)*52,sin(PI+i*.33)*45)
			shape(pts([p.x-9,p.y+4,p.x-9,p.y-14,p.x+10,p.y+6]),HONEY,2,EARTH)
	for i in 4:thread(pts([-48+i*16,1+(i%2)*13,-44+i*16,8+(i%2)*13]),PEACH,3.2)
	shape(disc(27,-10,10.5),PEACH,2.7,EARTH,2)
	bead(47,1,5.6,DEEP)
	bead(78,15,6.5,DEEP)
	shape(oval(42,15,7,4.5),PEONY,0)
	thread(arc(62,16,7,6,22,161),EDGE,2.7)
	move_piece(a,x,y,k)

func butterfly(x: float, y: float, k: float = 1, hue: Color = PETAL, ribboned: bool = false, decorated: bool = true, tilt: float = 0) -> void:
	var a := art.size()
	for s in [-1,1]:
		shape(curve([s*6,1,s*21,-36,s*55,-60,s*85,-52,s*92,-22,s*74,1,s*32,17],true),hue,3.3,PLUM,4)
		shape(curve([s*6,7,s*48,4,s*74,26,s*57,54,s*25,48],true),hue.lightened(.26),3.3,PLUM,3)
		thread(curve([s*17,-10,s*44,-36,s*71,-44]),Color(WHITE,.88),4)
		if decorated:
			flower(s*54,-16,16,PEONY,BUTTER)
			bead(s*43,27,11,MAUVE)
		thread(curve([s*7,-34,s*10,-56,s*21,-65]),EDGE,3)
		bead(s*21,-65,5,GOLD)
	shape(oval(0,12,12,38),BUTTER,3.1,EDGE,2)
	for i in 3:thread(pts([-9,8+i*11,9,8+i*11]),CLAY,3.6)
	shape(disc(0,-19,23),PLASTER,3,EDGE,3)
	looking(0,-21,9,.61)
	if ribboned:bow(-14,-43,.69,ROSE,-19)
	move_piece(a,x,y,k,tilt)

func star_child(x: float, y: float, r: float, mood: String = "", c: Color = GOLD, tilt: float = 0.0) -> void:
	var a := art.size()
	shape(curve([0,-55,17,-25,51,-18,35,9,32,43,0,34,-32,43,-35,9,-51,-18,-17,-25],true,5),c,3.6,EARTH,4)
	thread(curve([-37,-13,-14,-19,-6,-34]),LEMON,4)
	looking(0,0,18,1.14,mood)
	move_piece(a,x,y,r/54,tilt)

func moon(x: float, y: float, k: float = 1.0, face_mode: String = "sleep", tilt: float = 0) -> void:
	var a := art.size()
	shape(curve([-105,-39,-61,-3,-15,11,46,5,102,-40,88,17,44,52,-3,63,-60,46,-90,13],true),LEMON,3.6,ORANGE,4)
	looking(-8,31,25,1.04,face_mode)
	for p in [Vector2(-62,10),Vector2(53,23),Vector2(67,10)]:bead(p.x,p.y,4,BUTTER,false)
	move_piece(a,x,y,k,tilt)

func duck(x: float, y: float, k: float = 1, mother: bool = false, flip: bool = false) -> void:
	var a := art.size()
	var body := PEARL if mother else LEMON
	shape(curve([-52,-7,-31,1,12,-8,40,6,30,32,0,42,-34,31],true),body,3,EARTH,3)
	shape(disc(20,-20,32),body,3.2,EARTH,3)
	shape(curve([35,-17,66,-15,66,-7,42,-5,34,-10],true),ORANGE,2.7,EARTH)
	bead(26,-24,5.3,DEEP)
	shape(oval(14,-11,7.5,4),PEONY,0)
	shape(oval(-11,16,24,13,13),BUTTER,2.4,ORANGE)
	if mother:bow(11,-49,.7,AQUA,-8)
	else:thread(curve([10,-48,6,-54,1,-55]),GOLD,4)
	move_piece(a,x,y,k,0,flip)

func teddy(x: float, y: float, k: float = 1.0, mood: String = "", sticks: bool = false) -> void:
	var a := art.size()
	shape(oval(0,17,39,47),HONEY,3.8,EDGE,4)
	shape(oval(0,30,23,26),PLASTER,0)
	for s in [-1,1]:
		shape(disc(32*s,-52,19),HONEY,3.2,EDGE)
		shape(disc(32*s,-52,11),PEACH,0)
		shape(oval(26*s,57,17,12,-s*19),HONEY,3.1,EDGE,2)
		if sticks:
			strip(pts([37*s,16,75*s,-24]),PEACH,6,EDGE)
			bead(75*s,-24,9,ROSE)
		shape(oval(39*s,16,13,19,32*s),HONEY,3.1,EDGE)
	shape(oval(0,-27,47,38),HONEY,3.6,EDGE,3)
	shape(oval(0,-16,17,14),PLASTER,0)
	looking(0,-29,19,1.15,mood)
	shape(oval(0,-22,6,4),EDGE,0)
	bow(0,14,.86,TEAL)
	move_piece(a,x,y,k)

func firefly(x: float, y: float, k: float = 1.0, grandma: bool = false, tilt: float = 0.0, flip: bool = false) -> void:
	var a := art.size()
	for i in 3:
		bead(-26,19,47-i*8,Color(GOLD,.12+.05*i),false)
	shape(oval(-19,13,29,25,-34),LEMON,3,ORANGE,2)
	shape(oval(0,2,18,27,-30),BLUEBERRY,3,DEEP,2)
	for i in 2:shape(oval(-19-i*9,-23+i*8,13,29,-31-i*31),Color(SKY,.83),2.7,LAKE)
	for s in [-1,1]:
		thread(curve([21+s*8,-27,20+s*13,-44,21+s*21,-47]),DEEP,3)
		bead(21+s*21,-47,4,BUTTER)
	shape(disc(21,-14,25),PLASTER,3.4,EDGE,3)
	looking(23,-18,10,.75)
	if grandma:
		for side in [-1,1]:thread(disc(23+10*side,-18,9.6),PLUM,2.1)
		bow(11,-36,.56,MAUVE,-20)
	else:bow(13,8,.51,PEONY,25)
	move_piece(a,x,y,k,tilt,flip)

func rabbit(x: float, y: float, k: float = 1, ears: bool = true, c: Color = BLUEBERRY, tilt: float = 0.0) -> void:
	var a := art.size()
	for s in [-1,1]:
		shape(oval(s*17,45,15,8,s*16),c,0)
		if ears:shape(oval(s*13,-51,11,31,s*15),c,0)
	shape(disc(-26,31,10),c,0)
	shape(oval(0,22,24,28),c,0)
	shape(oval(22,15,20,8,-19),c,0)
	shape(oval(0,-9,35,31),c,0)
	bead(15,-15,3.7,PEARL,false)
	thread(arc(25,-3,7,6,27,178),PEARL,2)
	move_piece(a,x,y,k,tilt)

func kitten(x: float, y: float, k: float = 1.0, mood: String = "", tilt: float = 0.0) -> void:
	var a := art.size()
	strip(curve([19,30,54,28,66,6,56,-1]),PEACH,14,EDGE)
	shape(oval(0,21,33,35),PEACH,3.7,EDGE,2)
	shape(oval(0,30,19,23),PLASTER,0)
	for s in [-1,1]:
		shape(oval(s*21,48,13,8),PEACH,3,EDGE)
		shape(pts([s*5,-44,s*38,-67,s*43,-22]),PEACH,3.7,EDGE)
		shape(pts([s*15,-42,s*34,-56,s*37,-33]),PEONY,0)
	shape(oval(0,-17,48,34),PEACH,3.6,EDGE,3)
	for i in 3:thread(pts([-11+i*10,-44,-10+i*10,-35]),HONEY,4)
	looking(0,-20,19,1.15,mood)
	shape(oval(0,-14,5,3.5),EDGE,0)
	for s in [-1,1]:
		for i in 2:thread(pts([s*32,-6+i*5,s*55,-9+i*12]),EDGE,2.5)
	bow(0,18,.74,PEONY)
	move_piece(a,x,y,k,tilt)

func windmill(x: float, y: float, r: float, tilt: float = 0) -> void:
	var start := art.size()
	for i in 4:
		var v := Vector2.from_angle(PI*.5*i)
		var n := v.orthogonal()
		var a := v*31-n*29
		var b := v*27+n*21
		shape(PackedVector2Array([Vector2.ZERO,a,b]),[ROSE,GOLD,MINT,MAUVE][i],2.7,EDGE,2)
		shape(PackedVector2Array([Vector2.ZERO,a,v*25-n*4]),Color(WHITE,.46),0)
	bead(0,0,8,GOLD)
	move_piece(start,x,y,r/42,tilt)

func top(x: float, y: float, k: float = 1.0, tilt: float = 0.0) -> void:
	var a := art.size()
	shape(pts([-48,-5,0,53,48,-5]),LAKE,3.8,EDGE,3)
	shape(oval(0,-6,51,23),PEONY,4,EDGE,4)
	shape(oval(0,-9,42,15),BUTTER,2.8,EDGE)
	thread(arc(0,-7,25,8,4,177),ORANGE,3)
	shape(box(-8,-38,16,33,5),HONEY,3.5,EDGE)
	shape(oval(0,-38,10,6),PEACH,3,EDGE)
	thread(pts([-13,28,13,28]),LEMON,4)
	move_piece(a,x,y,k,tilt)

func cog(x: float, y: float, r: float, c: Color = GOLD, face_on: bool = false) -> void:
	var a := art.size()
	var outer := PackedVector2Array()
	for i in 10:
		for j in 4:
			var angle: float=TAU*(i+[.0,.12,.52,.64][j])/10.0
			outer.append(Vector2.from_angle(angle)*(52 if j in [1,2] else 41))
	shape(outer,c,3.6,EDGE,4)
	shape(disc(0,0,31),PLASTER,3.4,EARTH)
	if face_on:looking(0,-3,13,.93,"happy")
	else:
		for i in 6:
			var p := Vector2.from_angle(i*TAU/6)*20.0
			bead(p.x,p.y,4.4,c.darkened(.21),false)
		bead(0,0,10,AQUA)
	move_piece(a,x,y,r/52)
