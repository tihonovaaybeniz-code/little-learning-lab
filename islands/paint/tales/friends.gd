extends "res://paint/tales/landscape.gd"

## 连续三幕中的纸偶保持同一剪影和随身物件，远景和近景用同一套局部坐标。
func clay(x: float, y: float, k: float = 1, mood: String = "", tilt: float = 0) -> void:
	var a := art.size()
	for side in [-1,1]:
		shape(oval(29*side,38,17,9),CLAY,3,EARTH,2)
		shape(oval(53*side,8,12,21,side*28),CLAY,3,EARTH,2)
	shape(curve([-56,21,-51,-7,-34,-24,-22,-41,-3,-43,8,-58,14,-45,32,-34,50,-7,57,19,41,36,1,40,-37,37],true),CLAY,4,EARTH,4)
	thread(curve([-32,-20,-8,-19,13,-23,22,-31]),EARTH,3.1)
	thread(curve([-20,-30,-15,-35,-7,-35]),PEACH,4)
	looking(2,0,23,1.26,mood)
	for i in 3:bead(-33+i*6,25+2*sin(i),2.2,PEACH,false)
	move_piece(a,x,y,k,tilt)

func seedling(x: float, y: float, k: float = 1, mood: String = "", tilt: float = 0) -> void:
	var a := art.size()
	shape(curve([0,-51,14,-37,31,-20,37,5,26,34,-1,42,-27,34,-38,7,-31,-19,-12,-36],true),BUTTER,3.6,EARTH,4)
	thread(curve([-5,-37,-19,-23,-26,-11]),PEARL,6)
	thread(curve([7,-33,17,-19,20,-12]),ORANGE,2.4)
	looking(0,6,16,1.02,mood)
	move_piece(a,x,y,k,tilt)

func beetle(x: float, y: float, k: float = 1, tilt: float = 0, flip: bool = false) -> void:
	var a := art.size()
	for i in 3:
		thread(pts([-27+i*22,21,-32+i*24,34,-24+i*24,35]),DEEP,4.8)
	for i in 2:
		var px := 23+i*19
		thread(curve([px,-15,px+i*5,-31,px+3+i*8,-36]),DEEP,3.2)
		bead(px+3+i*8,-36,5,GOLD)
	shape(disc(30,-1,24),BLUEBERRY,3,DEEP,3)
	shape(oval(38,-1,18,17),PLASTER,2,DEEP)
	looking(42,-4,8,.62)
	shape(curve([-48,14,-40,-10,-22,-27,0,-28,16,-18,23,6,18,21,-5,26,-35,24],true),RED,4,DEEP,3)
	thread(curve([-36,-6,-19,-18,-7,-20]),PEACH,4)
	for p in [Vector2(-29,10),Vector2(-9,-7),Vector2(5,12)]:bead(p.x,p.y,7.8,DEEP)
	move_piece(a,x,y,k,tilt,flip)

func snail(x: float, y: float, k: float = 1, flip: bool = false) -> void:
	var a := art.size()
	shape(curve([-64,35,-34,17,14,10,22,-14,53,-19,63,4,54,30,34,38,-18,42],true),LEMON,4,EARTH,4)
	for i in 2:
		var p := Vector2(29+i*28,-46-i*6)
		strip(PackedVector2Array([Vector2(35+i*12,-11),p]),LEMON,6,EARTH)
		shape(disc(p.x,p.y,10.8),PEARL,3,EARTH)
		bead(p.x+3,p.y-1,5,DEEP)
	thread(arc(46,0,9,8,16,165),EDGE,3)
	shape(oval(30,0,7,4),PEONY,0)
	shape(disc(-17,-9,43),ORANGE,4,EARTH,4)
	var loop := PackedVector2Array()
	for i in 68:loop.append(Vector2(-17,-9)+Vector2.from_angle(i*.18)*i*.51)
	thread(loop,PLASTER,6)
	flower(-49,-36,12,ROSE)
	move_piece(a,x,y,k,0,flip)

func frog(x: float, y: float, k: float = 1, mood: String = "happy") -> void:
	var a := art.size()
	for side in [-1,1]:
		shape(oval(side*37,31,15,22,side*46),LIME,3,SAGE,2)
		shape(oval(side*38,44,19,8),LIME,3,SAGE,2)
	shape(oval(0,18,37,33),LIME,3.5,SAGE)
	shape(oval(0,26,26,21),LEMON,0)
	shape(curve([-50,-2,-41,-29,-37,-54,-18,-59,-3,-42,11,-49,29,-59,44,-43,48,-23,49,1,32,14,-17,18],true),LIME,3.7,SAGE,3)
	for side in [-1,1]:
		shape(disc(26*side,-36,14),WHITE,0)
		bead(26*side-2,-35,7.5,DEEP)
		shape(oval(32*side,-11,9,5),PEONY,0)
	if mood=="happy":shape(arc(0,-12,15,14,0,180),ROSE,3,EDGE)
	else:thread(arc(0,-14,14,9,15,165),EDGE,3)
	move_piece(a,x,y,k)

func spider(x: float, y: float, k: float = 1) -> void:
	var a := art.size()
	for s in [-1,1]:
		for j in 4:
			thread(curve([s*20,-13+j*9,s*(39+j*3),-36+j*19,s*(57-j),-22+j*18]),PLUM,5.8)
	shape(oval(0,0,32,29),MAUVE,3,PLUM,3)
	looking(0,-4,14,1)
	bow(17,-25,.56)
	move_piece(a,x,y,k)

func envelope(x: float, y: float, k: float = 1, tilt: float = 0) -> void:
	var a := art.size()
	shape(box(-51,-32,102,64,7),PLASTER,3.6,EARTH,4)
	thread(pts([-46,26,0,-8,46,26]),CLAY,2.7)
	shape(curve([-47,-28,0,-32,48,-28,27,-7,2,10,-15,3],true),PEARL,3,HONEY)
	shape(heart(0,7,12),PEONY,2,EDGE)
	move_piece(a,x,y,k,tilt)

func dancer(x: float, y: float, kind: int, k: float = 1, tilt: float = 0, hat: bool = false) -> void:
	var a := art.size()
	var hue: Color=[AQUA,PEONY,BUTTER][kind]
	for s in [-1,1]:
		thread(pts([s*17,26,s*23,51,s*33,51]),EDGE,5)
		shape(oval(s*28,53,13,7),hue,3,EDGE)
		thread(curve([s*27,5,s*49,4,s*59,-12]),EDGE,5)
		bead(s*59,-12,7,GOLD)
	match kind:
		0:shape(box(-38,-38,76,76,10),hue,4,EDGE,4)
		1:shape(disc(0,0,41),hue,4,EDGE,4)
		2:shape(pts([-48,35,0,-49,48,35]),hue,4,EDGE,4)
	looking(0,9 if kind==2 else -3,15,1,"happy" if hat else "")
	if hat:
		shape(pts([-23,-34,0,-75,22,-34]),PURPLE,2.8,EDGE,2)
		thread(pts([-15,-41,10,-53]),LEMON,5)
		bead(0,-74,7,ROSE)
	move_piece(a,x,y,k,tilt)

func melon(x: float, y: float, k: float = 1, tilt: float = 0) -> void:
	var a := art.size()
	shape(arc(0,0,118,93,0,180),LIME,4,TEAL,4)
	shape(arc(0,0,107,81,0,180),PEARL,0)
	shape(arc(0,0,99,72,0,180),Color("#fb6e6b"),0)
	for i in 7:
		var angle := .39+i*.39
		var p := Vector2(cos(angle)*82,sin(angle)*59)
		shape(oval(p.x,p.y,3.1,6.4,rad_to_deg(angle)-90),DEEP,0)
	looking(0,22,28,1.37,"happy")
	move_piece(a,x,y,k,tilt)

func vessel(x: float, y: float, k: float = 1, c: Color = CLAY, tilt: float = 0) -> void:
	var a := art.size()
	shape(curve([-97,-7,-48,-1,21,0,97,-8,79,25,54,41,-43,43,-69,34],true),c,4,EARTH,4)
	thread(curve([-90,3,-52,11,8,12,73,7,90,2]),PLASTER,6)
	for i in 4:bead(-44+i*28,26,4.5,GOLD)
	move_piece(a,x,y,k,tilt)

func fish(x: float, y: float, k: float = 1, flip: bool = false, tilt: float = 0) -> void:
	var a := art.size()
	shape(curve([-35,0,-71,-29,-67,-2,-71,29],true),ORANGE,3.5,EARTH,3)
	shape(curve([-30,-18,-13,-43,6,-44,18,-28],true),GOLD,3,EARTH)
	shape(oval(3,0,47,33),ORANGE,3.7,EARTH,4)
	thread(curve([-7,-26,-15,-1,-8,27]),PLASTER,10)
	shape(oval(-20,10,16,8,-15),GOLD,2.8,EARTH)
	shape(disc(27,-6,10),WHITE,0)
	bead(29,-6,6.7,DEEP)
	shape(oval(18,11,8,5),ROSE,0)
	thread(arc(41,4,6,6,13,151),EDGE,3)
	move_piece(a,x,y,k,tilt,flip)

func crab(x: float, y: float, k: float = 1, tilt: float = 0) -> void:
	var a := art.size()
	for s in [-1,1]:
		for i in 3:thread(pts([s*28,7+6*i,s*(47+i*7),11+i*8,s*(48+8*i),19+i*10]),RED,6)
		strip(pts([s*41,0,s*62,-13,s*66,-32]),RED,7,EDGE)
		shape(curve([s*65,-23,s*49,-32,s*49,-55,s*66,-41,s*81,-60,s*85,-33],true),PEONY,3.4,EDGE,3)
		strip(pts([s*21,-12,s*23,-32]),RED,7,EDGE)
		shape(disc(s*23,-35,12),WHITE,3,EDGE)
		bead(s*23-2,-35,6,DEEP)
	shape(oval(0,4,49,31),PEONY,4,EDGE,3)
	thread(arc(0,3,14,12,13,167),EDGE,4)
	for s in [-1,1]:shape(oval(s*27,4,9,5),PETAL,0)
	move_piece(a,x,y,k,tilt)

func pot(x: float, y: float, k: float = 1, c: Color = CLAY) -> void:
	var a := art.size()
	for s in [-1,1]:
		thread(arc(s*70,-5,29,34,-75 if s==1 else 102,77 if s==1 else 258),EARTH,14)
		thread(arc(s*70,-5,29,34,-75 if s==1 else 102,77 if s==1 else 258),PEACH,7)
	shape(curve([-60,-80,-72,-47,-92,-14,-86,39,-63,74,-5,81,63,74,86,39,92,-14,72,-47,60,-80],true),c,4,EARTH,5)
	shape(oval(0,-76,69,16),PEACH,4,EARTH,3)
	shape(oval(0,-76,54,8),EARTH,0)
	thread(curve([-72,44,-48,54,0,58,51,54,72,44]),BUTTER,6)
	for j in 7:bead(-54+j*18,62+6*sin(j*PI/6.0),3.5,PEARL,false)
	move_piece(a,x,y,k)
