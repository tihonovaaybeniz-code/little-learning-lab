extends "res://paint/sheet.gd"
## 纸戏的布景与前景幕布。使用舞台局部坐标，留出中部活动空间。
const SIZE_ON_STAGE := Vector2(880,388)
const COLORS := [
	[Color("#8ad8f3"),Color("#fff1b5"),Color("#bee77f"),Color("#79b962")],
	[Color("#373b78"),Color("#797fc1"),Color("#8baedb"),Color("#466ca5")],
	[Color("#64dbea"),Color("#2a93bb"),Color("#ffe196"),Color("#d4ac6a")],
	[Color("#ffaec5"),Color("#fff0d9"),Color("#ffddad"),Color("#e89877")],
	[Color("#7caff3"),Color("#ffefca"),Color("#efedff"),Color("#ac9ee0")],
	[Color("#8dbde3"),Color("#ffdedb"),Color("#fffdf3"),Color("#acd5ea")],
	[Color("#ffd98c"),Color("#fff6eb"),Color("#edbe82"),Color("#bc7743")]
]
var picture := {}

func build(place: Dictionary, miniature: bool = false) -> void:
	art.clear()
	picture = place if place.has("ink") else {}
	var id: int = place.get("id",6)
	var tones: Array = COLORS[id]
	var sky := pts([0,0,880,0,880,388,0,388])
	shape(sky,tones[0],0)
	art[-1].tones = PackedColorArray([tones[0],tones[0],tones[1],tones[1]])
	match id:
		0:_meadow()
		1:_night()
		2:_sea()
		3:_sweets()
		4:_bridge()
		5:_frost()
		6:
			for i in 11:
				var c := Color("#ffaa6140") if i%2 else Color("#fff9ea40")
				shape(pts([i*80,0,i*80+80,0,i*80+80,388,i*80,388]),c,0)
	_floor(tones,miniature)
	match id:
		0:
			for i in 8:
				var x := [41,68,101,138,744,776,810,846][i] as int
				flower(x,209+15*(i%2),17+3*(i%3),[ROSE,WHITE,ORANGE][i%3])
			_bush(5,193)
			_bush(751,178)
		1:
			for i in 4:
				var x := 147+i*156
				thread(wave(x,214+11*(i%2),84,2,1.5),Color("#f9f1f199"),3)
			_boat(94,193,1.0)
			_boat(790,216,0.75)
		2:
			_coral(48,229,1.22,ROSE)
			_coral(750,203,1.12,ORANGE)
			for i in 3:shape(burst(107+i*343,251-i*17,23,11,5),[SALMON,GOLD,ROSE][i],2,EARTH,3)
		3:
			_cupcake(101,211,1.0)
			_cupcake(789,190,0.86)
			for i in 8:bead(188+i*73,191+(i%2)*7,6,[MINT,ROSE,LEMON][i%3])
		4:
			_cloud(41,207,1.1)
			_cloud(736,235,1.36)
		5:
			_tree(56,238,1.2)
			_tree(822,222,1.32)
			_snowkid(139,228)
			for i in 4:bead(732+i*26,249-i*6,16+i*3,WHITE,false)
		6:
			shape(box(153,9,574,358,28),NIGHT if place.night else PEARL,6,WHITE,5)
			for x in [180,700]:bead(x,24,8,GOLD)
	if not miniature and id!=6:
		for side in [0,1]:
			for i in 5:
				var px: float = 40.0+side*692.0+i*23
				var py := 350.0+sin(i*1.7+id)*12.0
				bead(px,py,7.0+3*(i%2),tones[2].lightened(0.4),false)
				if i%2==0:gleam(px+9,py-14,6,WHITE)

const SALMON := Color("#ed7561")

func _floor(tones: Array, miniature: bool) -> void:
	var path := pts([0,183,880,183,880,388,0,388])
	shape(path,tones[2],0)
	art[-1].tones = PackedColorArray([tones[2].lightened(0.2),tones[2].lightened(0.2),tones[2],tones[2]])
	thread(pts([1,185,879,185]),Color(tones[3],0.62),5)
	if miniature:return
	for i in range(-6,7):
		var a := Vector2(440+i*69,186)
		var b := Vector2(440+i*103,388)
		if b.x<0 or b.x>880:b=a.lerp(b,(clampf(b.x,0,880)-a.x)/(b.x-a.x))
		thread(PackedVector2Array([a,b]),Color(tones[3],0.22),2)
	for y in [216,259,313,379]:
		thread(pts([1,y,879,y]),Color(tones[3],0.15),2)
		thread(pts([1,y+2,879,y+2]),Color(WHITE,0.28),2)

func _cloud(x: float, y: float, k: float) -> void:
	for p in [Vector3(13,0,18),Vector3(37,-9,24),Vector3(65,-5,20),Vector3(82,1,13)]:
		var r: float = p.z*k
		shape(disc(x+p.x*k,y+p.y*k,r),WHITE,0)

func _bush(x: float, y: float) -> void:
	for j in 3:shape(oval(x+23+j*33,y+8-j%2*9,24+j*3,29+j%2*12),LIME,3,MOSS,4)
	for j in 6:bead(x+9+j*18,y+sin(j*2)*14,5,LEMON)

func _hills(y: float, one: Color, two: Color) -> void:
	for j in 5:shape(oval(144+148*j,y+26*(j%2),144,71),one if j%2==0 else two,0)

func _meadow() -> void:
	shape(disc(643,80,38),LEMON,4,GOLD)
	for i in 12:
		var a := Vector2.from_angle(i*TAU/12.0)
		thread(PackedVector2Array([Vector2(643,80)+a*47,Vector2(643,80)+a*57]),GOLD,5)
	_cloud(286,81,0.94)
	_cloud(523,104,0.66)
	_hills(201,Color("#b5da81"),Color("#8fca7a"))
	shape(pts([106,182,122,83,166,83,187,182]),PEARL,3,HONEY,5)
	shape(pts([100,97,143,48,188,97]),SALMON,3,EARTH,4)
	shape(box(131,148,26,42,12),HONEY,3,EARTH)
	for i in 4:
		var v := Vector2.from_angle(i*TAU/4.0+0.47)
		var o := Vector2(143,88)
		var q := v.orthogonal()
		shape(PackedVector2Array([o+v*7,o+v*63-q*4,o+v*63+q*14,o+v*21+q*9]),WHITE,2.5,EARTH,2)
	bead(143,88,9,GOLD)

func _night() -> void:
	shape(disc(663,79,53),LEMON,0)
	shape(disc(681,57,51),Color("#50528e"),0)
	for i in 21:
		var x := 25.0+fposmod(i*137.0,824.0)
		var y := 27.0+fposmod(i*83.0,113.0)
		if Vector2(x,y).distance_to(Vector2(663,79))>69:gleam(x,y,4.0+float(i%4)*2.4,PEARL)
	_hills(209,Color("#6866a6"),Color("#7c78b5"))
	for i in 4:
		var x := 64+i*46
		shape(box(x,148-(i%2)*22,37,57,6),NAVY,2,DEEP)
		shape(pts([x-3,150-(i%2)*22,x+19,127-(i%2)*22,x+40,150-(i%2)*22]),PURPLE,2,NAVY)
		bead(x+18,165-(i%2)*22,7,LEMON)

const DEEP := Color("#343052")

func _boat(x: float, y: float, k: float) -> void:
	shape(pts([x-44*k,y,x+44*k,y,x+27*k,y+22*k,x-23*k,y+22*k]),SALMON,3,PEARL,4)
	thread(pts([x,y-61*k,x,y]),HONEY,4)
	shape(pts([x+4*k,y-56*k,x+36*k,y-6*k,x+4*k,y-6*k]),LEMON,2,WHITE)
	shape(pts([x-4*k,y-46*k,x-31*k,y-6*k,x-4*k,y-6*k]),PEARL,2,WHITE)

func _sea() -> void:
	for i in 6:
		var x := 160+i*132
		shape(pts([x,0,x+40,0,x-39,183,x-140,183]),Color("#e8fff841"),0)
	for i in 22:
		var x := 48.0+fposmod(i*119.0,796.0)
		var y := 27.0+fposmod(i*47.0,143.0)
		var r := 4.0+float(i%5)*2.8
		shape(disc(x,y,r),Color("#e4ffff42"),2,Color("#efffffc2"))
		bead(x-r*0.36,y-r*0.34,r*0.18,WHITE,false)
	for i in 3:
		var x := 262+i*62
		var y := 80+i%2*33
		shape(pts([x-7,y,x-28,y-13,x-28,y+13]),ORANGE,2,HONEY)
		shape(oval(x,y,19,11),GOLD,2,HONEY)
		bead(x+11,y-2,3,INK)
	for i in 7:shape(oval(105+i*117,178+i%2*8,67,25),TEAL,0)

func _coral(x: float, y: float, k: float, c: Color) -> void:
	for i in 4:
		var v := Vector2.from_angle(-PI+0.53+i*0.63)
		var p := Vector2(x+25*k,y-12*k)
		var tip := p+v*(63+i%2*24)*k
		thread(PackedVector2Array([p,tip]),c,11.0*k)
		thread(PackedVector2Array([p.lerp(tip,0.62),tip+Vector2(17,-4)*k]),c,8.0*k)
		bead(tip.x,tip.y,5.4*k,c,false)
	shape(oval(x+21*k,y,44*k,19*k),MINT,2,NAVY,4)

func _sweets() -> void:
	_cloud(249,68,0.85)
	_cloud(648,66,0.73)
	_hills(200,Color("#fcb2b1"),Color("#eba3bc"))
	for i in 5:
		var x := 116+i*159
		var y := 101+(i*19)%41
		thread(pts([x,y,x,181]),PEARL,11)
		shape(disc(x,y,39),[ROSE,MINT,ORANGE,LILAC,SALMON][i],4,WHITE,4)
		var spiral := PackedVector2Array()
		for j in 45:spiral.append(Vector2(x,y)+Vector2.from_angle(j*0.29)*j*0.71)
		thread(spiral,WHITE,5)

func _cupcake(x: float, y: float, k: float) -> void:
	shape(pts([x-38*k,y,x+38*k,y,x+28*k,y+47*k,x-28*k,y+47*k]),ROSE,3,SALMON,3)
	for i in range(-2,3):thread(pts([x+i*12*k,y+8*k,x+i*8*k,y+40*k]),PETAL,4)
	for i in 3:shape(oval(x,y-i*14*k,43*k-i*10*k,17*k),PEARL,1.8,PEACH,2)
	bead(x,y-47*k,11*k,RED)

func _bridge() -> void:
	for i in 5:thread(arc(440,215,252-i*15,184-i*13,191,349),[ROSE,ORANGE,LEMON,MINT,LILAC][i],15)
	for i in 3:_cloud(107+i*288,124+i%2*19,1.18)
	for j in 2:
		thread(curve([81,125+j*46,255,154+j*34,440,167+j*25,651,149+j*43,798,122+j*48]),HONEY,6)
	for i in 13:
		var x := 81+i*59.7
		var y := 123+41*sin(i*PI/12.0)
		thread(pts([x,y-8,x,y+64]),HONEY,5)
		bead(x,y-10,7,GOLD)

func _frost() -> void:
	shape(disc(263,70,38),PEARL,3,WHITE)
	for i in 24:gleam(57+fposmod(i*139,775),34+fposmod(i*47,133),4+i%3*2,WHITE)
	for i in 6:shape(oval(99+i*136,184+(i%2)*18,98,50),PEARL,0)
	for i in 5:_tree(91+i*173,194,0.72+0.13*float(i%3))

func _tree(x: float, y: float, k: float) -> void:
	thread(pts([x,y-94*k,x,y]),HONEY,12*k)
	for i in 3:
		var width := (44.0-i*8)*k
		var base := y-(22+i*26)*k
		shape(pts([x-width,base,x,base-55*k,x+width,base]),TEAL,2,NAVY,4)
		shape(pts([x-width*0.61,base-22*k,x,base-55*k,x+width*0.61,base-22*k]),WHITE,0)

func _snowkid(x: float, y: float) -> void:
	shape(disc(x,y-18,30),WHITE,3,SKY,3)
	shape(disc(x,y-59,22),WHITE,3,SKY,3)
	eyes(x,y-63,9,0.45)
	shape(pts([x,y-58,x+14,y-56,x,y-53]),ORANGE,1.4,HONEY)
	thread(pts([x-20,y-40,x+18,y-40,x+25,y-15]),ROSE,10)
	bead(x,y-84,10,ROSE)
