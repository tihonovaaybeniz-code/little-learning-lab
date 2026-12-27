extends "res://paint/voyage/mold.gd"
## 伙伴的编号同时写进存档。侧身的伙伴转身会露出另一只眼睛，俯看的伙伴沿水路转向。
enum Who { FISH, TURTLE, JELLY, CRAB, OCTOPUS, STAR, WHALE, HORSE, RAY, LAMP }
const PROFILE := [Who.FISH,Who.WHALE,Who.HORSE,Who.LAMP]
const TOP := [Who.TURTLE,Who.RAY]
const BASE := [1,4,8,0,7,2,5,3,6,7]
const FIRST_INK := [6,2,6,11,2,0,7,6,2,2]
const HORIZONTAL := [true,true,false,false,false,false,true,false,true,true]
const CENTER_LINE := [0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,26.0]
const FACE := [
	Vector2(214,16),Vector2(246,0),Vector2(0,-31),Vector2(0,43),Vector2(0,-9),
	Vector2(0,49),Vector2(236,38),Vector2(156,-84),Vector2(160,0),Vector2(174,64)
]
const SIZE_IN_WATER := [0.30,0.32,0.32,0.29,0.31,0.34,0.38,0.35,0.33,0.30]
const SPEED := [101.0,68.0,38.0,65.0,78.0,28.0,71.0,48.0,88.0,82.0]
const BEAT := [4.8,2.2,2.3,5.0,3.1,1.9,2.2,2.8,2.4,4.2]
const DARK := 0x37243c
const CREAM := 0xfff4d2
const CORAL := 0xff6461
const ROSE := 0xf05486
const SUN := 0xffc638
const LEMON := 0xffea77
const SKY := 0x72d4f7
const TEAL := 0x18b6a7
const LIME := 0xc8e953
const LILAC := 0xd29af8
const OCEAN := 0x3570c3
var body := paintable(0xffffff)

static func reflect(id: int, p: Vector2) -> Vector2:
	var c: float = CENTER_LINE[id]
	return Vector2(p.x,2.0*c-p.y) if HORIZONTAL[id] else Vector2(2.0*c-p.x,p.y)

func make(id: int, geometry: bool = true, little: bool = false) -> void:
	species=id
	build_mesh=geometry
	small=little
	match species:
		Who.FISH:_fish()
		Who.TURTLE:_turtle()
		Who.JELLY:_jelly()
		Who.CRAB:_crab()
		Who.OCTOPUS:_octopus()
		Who.STAR:_starfish()
		Who.WHALE:_whale()
		Who.HORSE:_seahorse()
		Who.RAY:_ray()
		Who.LAMP:_lampfish()

func _eye(x: float, y: float, r: float) -> void:
	safe_eyes.append(Vector3(x,y,r+5.0))
	if not build_mesh:return
	var front := tangent(Vector2(x,y))
	var plane := slope
	hinge=-y
	for face in [1.0,-1.0] if species in PROFILE else [1.0]:
		slope=plane*face
		var z: float=face*front
		oval(x,y,1.09*r,1.14*r,r*0.53,paintable(CREAM,0),z,0,EYELID,12)
		oval(x+0.07*r,y-0.05*r,0.91*r,1.01*r,r*0.51,paintable(DARK,0),z+face*r*0.26,0,EYELID,12)
		oval(x+0.08*r,y+0.37*r,0.57*r,0.39*r,r*0.17,paintable(0x875064,0),z+face*r*0.6,0,EYELID,8)
		oval(x-0.24*r,y-0.41*r,0.29*r,0.28*r,r*0.15,paintable(0xfffef9,0),z+face*r*0.73,0,EYELID,8)
		if not small:
			oval(x+0.41*r,y+0.36*r,0.12*r,0.12*r,0.09*r,paintable(0xffead8,0),z+face*r*0.76,0,EYELID,6)
	slope=Vector2.ZERO

func _mouth(width: float, rotation: float = 0.0) -> void:
	if not build_mesh:return
	var at: Vector2=FACE[species]
	var front := tangent(at)
	var plane := slope
	var knots := []
	for q in [[-1.04,-0.15,0],[-0.86,-0.03,0.14],[-0.5,0.26,0.135],[0,0.36,0.135],[0.5,0.26,0.135],[0.86,-0.03,0.14],[1.04,-0.15,0]]:
		var p := at+Vector2(q[0],q[1]).rotated(rotation)*width
		knots.append([p.x,p.y,q[2]*width,q[2]*width])
	hinge=-at.y
	for face in [1.0,-1.0] if species in PROFILE else [1.0]:
		slope=plane*face
		tube(knots,paintable(DARK,0),face*(front+0.9),SMILE,2,8)
	slope=Vector2.ZERO

func _blush(x: float, y: float, r: float, angle: float = 0.0) -> void:
	if not build_mesh:return
	var front := tangent(Vector2(x,y))
	var plane := slope
	for face in [1.0,-1.0] if species in PROFILE else [1.0]:
		slope=plane*face
		oval(x,y,r,0.51*r,0.18*r,paintable(0xff8e91,0.16),front*face,angle,STILL,9)
	slope=Vector2.ZERO

func _face(x: float, y: float, r: float, smile: float) -> void:
	for s in [-1,1]:
		_eye(x*s,y,r)
		_blush((x+r*1.38)*s,y+r*1.31,r*0.98,0.09*s)
	_mouth(smile)

func _fish() -> void:
	# 双叶尾鳍和背鳍长在身体里，尾梢与鳍根的摆幅不同。
	for d in [-1,1]:
		tube([[-148,0,0,0],[-205,20*d,36,28],[-255,56*d,49,23],[-292,87*d,31,16],[-303,108*d,0,0]],paintable(CORAL,0.32),0,FIN)
	oval(-98,-117,114,56,33,paintable(SUN,0.28),0,-0.32,FIN)
	oval(-77,103,86,43,24,paintable(CORAL,0.42),0,0.37,FIN)
	tube([[-205,0,0,0],[-166,0,49,40],[-96,0,103,79],[-8,0,140,101],[87,0,147,111],
		[171,0,124,93],[236,1,81,64],[263,3,36,25],[269,4,0,0]],body,0,STILL,5,32)
	for d in [-1,1]:
		tube([[-96,84,0,0],[-68,73,24,12],[-15,49,33,13],[31,35,0,0]],paintable(0xffa052,0.41),d*91.0,FIN)
	_eye(171,-26,25)
	_blush(137,12,24,-0.14)
	_mouth(22,0.1)

func _turtle() -> void:
	for d in [-1,1]:
		tube([[41,54*d,0,0],[80,103*d,43,35],[121,151*d,42,24],[176,174*d,25,14],[211,177*d,0,0]],paintable(LIME,0.48),0,FIN)
		tube([[-126,46*d,0,0],[-181,101*d,39,25],[-220,136*d,36,18],[-269,151*d,0,0]],paintable(TEAL,0.54),0,FIN)
	tube([[-156,0,0,0],[-211,0,26,20],[-280,0,0,0]],paintable(LIME,0.42))
	oval(135,0,99,62,50,paintable(LIME,0.43))
	oval(207,0,84,75,66,paintable(LIME,0.42))
	oval(-51,0,205,149,67,paintable(0xffe986,0.21))
	oval(-51,0,190,135,111,body)
	for s in [-1,1]:
		_eye(217,35*s,14)
		_blush(236,49*s,10,0.0)
	_mouth(15,-PI*0.5)

func _jelly() -> void:
	for i in 7:
		var x := (i-3)*48
		var tip := 169.0+20.0*cos(i*2.15)
		var bend := 16.0 if i%2==0 else -16.0
		tube([[x,-52,0,0],[x-5,8,17,14],[x+bend,53,13,13],[x-bend*0.38,94,12,11],
			[x+3,tip-14,10,8],[x+14,tip,0,0]],paintable(LILAC if i%2==0 else CREAM,0.45),-36.0+22.0*(i%3),TENDRIL,5,12)
	tube([[0,-187,0,0],[0,-168,91,53],[0,-111,162,91],[0,-52,195,112],[0,-15,192,109],
		[0,8,155,88],[0,21,0,0]],body,0,STILL,5,32)
	for i in 5:
		oval((i-2)*75,-7-4*absi(i-2),48,46,65+15*(2-absi(i-2)),paintable(0xffcada,0.59),5)
	_face(61,-61,18,20)

func _crab() -> void:
	for d in [-1,1]:
		for i in 4:
			var x := 147-i*18
			var y := 18+i*23
			tube([[x*d,y,0,0],[(x+45)*d,y-1,20,17],[(x+85-i*3)*d,y+14,16,15],
				[(x+101-i*5)*d,y+47,12,12],[(x+102-i*5)*d,y+69,0,0]],paintable(CORAL,0.63),-18,LEG,3,12)
		oval(d*178,-29,89,30,26,paintable(0xff9b43,0.52),0,-0.77*d,PINCER)
		oval(d*227,-78,63,59,45,paintable(CORAL,0.78),0,0,PINCER)
		oval(d*268,-117,72,34,36,paintable(0xff7234,0.49),0,-0.75*d,PINCER)
		oval(d*204,-130,53,25,26,paintable(0xff8a43,0.55),0,-1.52*d,PINCER)
		oval(d*82,-83,29,68,30,body,0,0.03*d)
		oval(d*82,-123,39,40,34,paintable(0xff9949,0.72))
	oval(0,22,170,111,88,body)
	for d in [-1,1]:
		_eye(82*d,-124,22)
		_blush(113*d,33,21)
	_mouth(32)

func _octopus() -> void:
	for d in [-1,1]:
		for i in 4:
			var x := 30+52*i
			var dx := 43+13*i
			var y := 161-12*i
			var b := 26+i*3
			tube([[(20+i*26)*d,-46,0,0],[(21+i*33)*d,19,42,35],[d*x,74,37,32],
				[d*(x+dx*0.55),y-34,26,24],[d*(x+dx),y-15,17,17],[d*(x+dx+32),y-b,13,14],
				[d*(x+dx+42),y-b-26,0,0]],paintable(0xb57aed,0.79),27.0-19*i,TENDRIL,4,16)
	oval(0,-55,154,135,107,body)
	oval(0,31,143,51,79,paintable(0xc483ef,0.62))
	_face(66,-40,19,22)

func _starfish() -> void:
	for i in 5:
		var ray := Vector2.from_angle((i*0.4-0.5)*PI)
		var axis := []
		for q in [[-39,0,0],[20,74,53],[83,61,45],[149,33,27],[189,21,18],[205,0,0]]:
			var pos: Vector2=Vector2(0,11)+ray*float(q[0])
			axis.append([pos.x,pos.y,q[1],q[2]])
		tube(axis,paintable(0xffb041,0.81),0,FIN,4,20)
	oval(0,11,107,102,71,body)
	_face(43,16,14,15)

func _whale() -> void:
	for d in [-1,1]:
		tube([[-179,-4,0,0],[-216,-22+16*d,29,24],[-254,-28+66*d,39,21],[-289,-48+94*d,23,14],
			[-318,-67+108*d,0,0]],paintable(OCEAN,0.54),0,FIN)
	oval(-61,-85,86,45,32,paintable(OCEAN,0.56),0,0.78,FIN)
	tube([[-234,-15,0,0],[-186,1,39,33],[-92,20,77,60],[19,15,121,101],[115,3,142,115],
		[211,4,123,93],[265,8,79,66],[285,11,48,34],[291,12,0,0]],body,0,STILL,5,32)
	for d in [-1,1]:
		tube([[74,66,0,0],[31,89,37,28],[-16,127,35,20],[-73,155,0,0]],paintable(OCEAN,0.43),81*d,FIN)
	_eye(191,13,20)
	_blush(162,42,19,-0.09)
	_mouth(24)

func _seahorse() -> void:
	tube([[-16,41,0,0],[-44,97,45,41],[-106,153,36,30],[-174,148,26,24],[-204,95,23,19],
		[-188,61,19,18],[-152,54,17,16],[-125,78,14,13],[-129,104,11,10],[-151,113,0,0]],paintable(SUN,0.69),0,TENDRIL,6,16)
	for i in 3:
		oval(-99,-42+32*i,59,21,20,paintable(TEAL,0.36),0,0.5-0.41*i,FIN)
		oval(6+i*30,-148+i*4,20,42-i*3,18,paintable(SUN,0.46),0,-0.39+i*0.4,FIN)
	oval(-26,-7,77,133,67,body,0,-0.12)
	oval(18,27,96,97,81,body)
	oval(44,-101,97,76,75,body,0,0.12)
	tube([[81,-104,0,0],[116,-92,34,32],[158,-80,24,25],[192,-80,33,28],[208,-83,0,0]],paintable(SUN,0.62))
	_eye(73,-118,20)
	_blush(51,-85,16)
	_mouth(12,0.09)

func _ray() -> void:
	tube([[-48,0,0,0],[-122,0,24,26],[-197,0,14,12],[-284,0,9,8],[-335,0,0,0]],paintable(OCEAN,0.56),0,TENDRIL)
	tube([[-137,0,0,0],[-89,0,66,21],[-53,0,157,23],[-6,0,191,28],[74,0,131,39],
		[147,0,70,34],[208,0,39,19],[223,0,0,0]],paintable(SKY,0.61),0,FIN,5,32)
	oval(42,0,167,85,60,body)
	for d in [-1,1]:
		_eye(127,38*d,14)
		_blush(141,56*d,12)
	_mouth(17,-PI*0.5)

func _lampfish() -> void:
	tube([[-113,26,0,0],[-162,26,33,27],[-220,26,85,23],[-257,26,112,16],[-278,26,0,0]],paintable(TEAL,0.47),0,FIN,5,20)
	oval(-43,-76,106,55,26,paintable(LILAC,0.5),0,-0.16,FIN)
	oval(-44,111,92,52,31,paintable(OCEAN,0.5),0,0.39,FIN)
	tube([[53,-24,0,0],[55,-108,12,12],[90,-164,10,10],[154,-184,10,10],[218,-157,10,10],
		[236,-104,0,0]],paintable(TEAL,0.39),0,LANTERN,6,12)
	oval(235,-111,35,40,33,paintable(LEMON,0.06),0,0,LANTERN)
	oval(33,26,194,152,114,body,0,0,STILL,24)
	for d in [-1,1]:
		oval(-42,63,62,34,23,paintable(LILAC,0.48),89*d,-0.28,FIN)
	_eye(136,7,25)
	_blush(102,46,22)
	_mouth(24,0.23)
