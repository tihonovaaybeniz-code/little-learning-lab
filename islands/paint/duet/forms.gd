extends RefCounted
## 四十个原创珐琅图样。坐标朝向与手指一致，一组闭合轮廓同时用于印模、控件和三维浮雕。
## 每一小片是有层次的实心色块，空隙自然透出另一片窗的颜色。
enum { BODY, HONEY, PEARL, SHADE, BLUSH, INK, LEAF, GLINT }
var pieces := []
var key: int

func _init(island: int, side: int) -> void:
	key=island*2+side
	match key:
		0:_flower()
		1:_dew()
		2:_river()
		3:_leaf()
		4:_cottage()
		5:_window()
		6:_citrus()
		7:_crown()
		8:_shell()
		9:_pearl()
		10:_pine()
		11:_paw()
		12:_bands(false)
		13:_bands(true)
		14:_petal()
		15:_butterfly()
		16:_moon()
		17:_star()
		18:_maple()
		19:_snow()
		20:_cloud()
		21:_plane()
		22:_drum()
		23:_note()
		24:_dress()
		25:_bow()
		26:_tower()
		27:_windmill()
		28:_sun()
		29:_umbrella()
		30:_heart()
		31:_smile()
		32:_gear()
		33:_key()
		34:_pillow()
		35:_cap()
		36:_egg()
		37:_chick()
		38:_sprout()
		39:_can()
	_fit()

static func tint(kind: int, c: Color) -> Color:
	match kind:
		HONEY:return Color("#FFCE44")
		PEARL:return Color("#FFF2C9")
		SHADE:return c.lerp(Color("#562D50"),.38)
		BLUSH:return Color("#FF8791")
		INK:return Color("#583949")
		LEAF:return Color("#61B758")
		GLINT:return c.lerp(Color.WHITE,.48)
		_:return c

func _fit() -> void:
	var bounds := Rect2(pieces[0][1][0],Vector2.ZERO)
	for piece in pieces:
		for p in piece[1]:bounds=bounds.expand(p)
	var middle := bounds.get_center()
	var extent := 0.0
	for piece in pieces:
		for p in piece[1]:extent=maxf(extent,middle.distance_to(p))
	for piece in pieces:
		var line: PackedVector2Array=piece[1]
		for i in line.size():line[i]=(line[i]-middle)*30.0/extent
		piece[1]=line

func _add(poly: PackedVector2Array, shade: int) -> void:
	pieces.append([shade,poly])

func _poly(coords: Array, shade: int = BODY, angle: float = 0.0) -> void:
	var out := PackedVector2Array()
	for i in range(0,coords.size(),2):out.append(Vector2(coords[i],coords[i+1]).rotated(angle))
	_add(out,shade)

func _oval(x: float, y: float, w: float, h: float, shade: int = BODY,
		turn: float = 0.0, n: int = 18) -> void:
	var out := PackedVector2Array()
	for i in n:
		var pt := Vector2.from_angle(i*TAU/n)*Vector2(w,h)
		out.append(Vector2(x,y)+pt.rotated(turn))
	_add(out,shade)

func _circle(x: float, y: float, r: float, shade: int = BODY) -> void:
	_oval(x,y,r,r,shade,0,12 if r<4 else 24)

func _rod(a: Vector2, b: Vector2, r: float, shade: int = BODY, turn: float = 0.0) -> void:
	var out := PackedVector2Array()
	var axis := (b-a).angle()
	for i in 8:
		out.append((b+r*Vector2.from_angle(axis-PI*.5+PI*i/7.0)).rotated(turn))
	for i in 8:
		out.append((a+r*Vector2.from_angle(axis+PI*.5+PI*i/7.0)).rotated(turn))
	_add(out,shade)

func _bar(ax: float, ay: float, bx: float, by: float, r: float, shade: int = BODY) -> void:
	_rod(Vector2(ax,ay),Vector2(bx,by),r,shade)

func _arc(x: float, y: float, r: float, thick: float, start: float, end: float, shade: int) -> void:
	var out := PackedVector2Array()
	for i in 15:
		out.append(Vector2(x,y)+(r+thick)*Vector2.from_angle(lerpf(start,end,i/14.0)))
	for i in range(14,-1,-1):
		out.append(Vector2(x,y)+(r-thick)*Vector2.from_angle(lerpf(start,end,i/14.0)))
	_add(out,shade)

func _spark(x: float, y: float, long: float, short: float, n: int, shade: int) -> void:
	var out := PackedVector2Array()
	for i in 2*n:
		out.append(Vector2(x,y)+Vector2.from_angle(-PI*.5+i*PI/n)*(long if i%2==0 else short))
	_add(out,shade)

func _grin(x: float, y: float, w: float) -> void:
	for d in [-1,1]:
		_oval(x+d*w,y,1.9,2.7,INK)
		_oval(x+d*w*1.49,y+4.2,3,1.85,BLUSH)
	_arc(x,y+1.5,4.4,1.25,.14*PI,.86*PI,INK)

func _flower() -> void:
	for i in 5:
		var a := -PI*.5+TAU*i/5.0
		var p := 15.0*Vector2.from_angle(a)
		_oval(p.x,p.y,13,10,BODY,a)
		_oval(p.x*1.08,p.y*1.08,6.6,2.7,GLINT,a)
	_circle(0,0,10,PEARL)
	_circle(0,0,8,HONEY)
	_circle(-2,-3,2.3,PEARL)

func _dew() -> void:
	_poly([0,-29,8,-15,15,-5,19,4,18,14,13,21,6,25,0,26,-9,24,-16,18,-20,8,-18,-2,-12,-11,-5,-18])
	_arc(0,6,14,2.8,.14,1.45,GLINT)
	_oval(-8,0,3.4,7.5,PEARL,.35)
	_circle(-9,11,2.35,PEARL)

func _river() -> void:
	for i in 2:
		var wave := PackedVector2Array()
		for t in range(-28,29,2):
			wave.append(Vector2(t,6*sin(t*.132)-11+15*i))
		for t in range(28,-29,-2):
			wave.append(Vector2(t,6*sin(t*.132)-3+15*i))
		_add(wave,BODY if i==0 else GLINT)
	_circle(-21,-21,3,PEARL)
	_circle(7,-16,3.6,BODY)

func _leaf() -> void:
	_poly([-22,21,-25,7,-22,-6,-15,-14,-4,-19,10,-20,26,-25,23,-10,22,2,16,12,6,19,-5,22])
	_poly([-22,21,-25,7,-22,-6,-15,-14,-4,-19,10,-20,26,-25],GLINT)
	_bar(-26,26,16,-15,1.8,SHADE)
	_bar(0,1,1,-12,1.5,SHADE)
	_bar(-10,11,7,9,1.5,SHADE)

func _cottage() -> void:
	_poly([-20,-3,0,-19,20,-3,20,22,-20,22])
	_bar(13,-18,13,-7,4,SHADE)
	_poly([-29,-1,0,-26,29,-1],HONEY)
	_bar(-25,-1,25,-1,2.4,SHADE)
	_bar(0,12,0,22,6,PEARL)
	_circle(2,17,1.8,INK)

func _window() -> void:
	_poly([-23,-23,23,-23,23,23,-23,23])
	for d in [-1,1]:
		for e in [-1,1]:
			_poly([d*3,e*3,d*18,e*3,d*18,e*18,d*3,e*18],GLINT if d==e else PEARL)
	_bar(-26,23,26,23,3,HONEY)
	_bar(-11,-14,-14,-10,1.65,PEARL)

func _citrus() -> void:
	_circle(0,0,28)
	_circle(0,0,24,PEARL)
	for i in 8:
		var a := i*PI*.25
		_poly([4,0,20,-6,21,0,20,6],BODY if i%2==0 else HONEY,a)
	_oval(0,-14,1.5,3.3,PEARL)
	_oval(-13,0,2.8,1.5,PEARL)

func _crown() -> void:
	_oval(-12,-3,10,18,BODY,-.82)
	_oval(12,-9,10.5,21,BODY,.73)
	_bar(0,10,-15,-5,1.6,GLINT)
	_bar(0,10,17,-16,1.6,GLINT)
	_bar(0,10,0,21,3,SHADE)

func _shell() -> void:
	_poly([-5,22,-25,4,-28,-6,-23,-15,-14,-19,0,-23,14,-19,23,-15,28,-6,25,4,5,22])
	for i in range(-2,3):
		var angle := PI*.14*i
		var target := Vector2(0,-36).rotated(angle)
		_bar(i*1.7,16,target.x,target.y+15,2.1,GLINT)
	_oval(0,22,12,5,HONEY)

func _pearl() -> void:
	_circle(0,2,24,SHADE)
	_circle(0,0,23)
	_circle(-3,-3,18,GLINT)
	_circle(-7,-7,8,PEARL)
	_spark(20,-17,9,3,4,HONEY)

func _pine() -> void:
	_bar(0,10,0,26,4.8,SHADE)
	for j in 3:
		var w := 16+j*5
		var y := -29+j*12
		_poly([0,y,-w,y+22,w,y+22],GLINT if j==0 else BODY)
		_bar(-w+6,y+21,w-6,y+21,1.6,SHADE)
	_circle(-7,-2,2.8,PEARL)
	_circle(11,13,2.7,HONEY)

func _paw() -> void:
	_poly([0,20,-10,23,-16,21,-19,16,-17,9,-8,0,0,-3,8,0,17,9,19,16,16,21,10,23])
	for d in [-1,1]:
		_oval(d*21,-7,6,8,BODY,d*.38)
		_oval(d*8,-17,6,9,BODY,d*.15)
	_oval(-6,9,3,6,GLINT,.68)

func _bands(vertical: bool) -> void:
	var a := PI*.5 if vertical else 0.0
	for j in range(-1,2):
		_rod(Vector2(-22,j*15),Vector2(22,j*15),5.2,BODY,a)
		_rod(Vector2(-18,j*15-1),Vector2(16,j*15-1),1.6,GLINT,a)
		if vertical:_rod(Vector2(-9,j*15-1),Vector2(0,j*15-1),2.6,HONEY,a)

func _petal() -> void:
	_poly([0,29,-7,15,-17,4,-20,-9,-17,-20,-9,-25,0,-18,9,-25,17,-20,20,-9,17,4,7,15])
	_poly([0,23,-6,7,-10,-7,0,1,10,-7,6,7],GLINT)
	_circle(0,0,3.4,HONEY)

func _butterfly() -> void:
	for d in [-1,1]:
		_oval(d*12,-9,11,19,BODY,d*.84)
		_oval(d*11,11,9.5,14,BODY,-d*.7)
		_circle(d*15,-10,5.6,GLINT)
		_circle(d*13,13,3.8,HONEY)
		_bar(0,-10,d*7,-23,1.7,SHADE)
	_bar(0,-9,0,13,4,SHADE)
	_circle(0,-10,4.4,HONEY)

func _moon() -> void:
	_poly([9,-28,0,-26,-10,-21,-19,-12,-23,0,-21,11,-13,21,-3,26,8,26,19,21,26,11,15,15,5,14,-3,9,-8,0,-7,-11,-2,-20])
	_spark(13,-8,10,4,5,HONEY)
	_circle(-14,6,3,GLINT)
	_circle(-8,17,2,GLINT)

func _star() -> void:
	_spark(0,0,30,15,5,BODY)
	_spark(0,0,18,9,5,GLINT)
	_spark(0,0,10,4.5,5,PEARL)

func _maple() -> void:
	_poly([0,-29,7,-14,14,-18,11,-3,21,-10,21,-4,29,-4,23,6,26,9,10,16,13,21,0,18,-13,21,-10,16,-26,9,-23,6,-29,-4,-21,-4,-21,-10,-11,-3,-14,-18,-7,-14])
	_bar(0,28,0,-12,2.2,SHADE)
	for d in [-1,1]:_bar(0,10,d*16,2,1.45,GLINT)

func _snow() -> void:
	for j in 6:
		var a := j*PI/3.0
		_rod(Vector2.ZERO,Vector2(0,-27),2.8,BODY,a)
		for d in [-1,1]:_rod(Vector2(0,-14),Vector2(d*8,-21),2.2,BODY,a)
	_spark(0,0,14,7,6,GLINT)
	_circle(0,0,4,PEARL)

func _cloud() -> void:
	_bar(-17,6,17,6,12)
	_circle(-5,-3,15)
	_circle(10,-1,11)
	_arc(-5,-3,10,2.5,PI*1.08,PI*1.57,PEARL)
	_bar(-16,11,9,11,1.8,GLINT)

func _plane() -> void:
	_poly([-29,9,-3,-3,-18,-20,-9,-23,10,-8,22,-13,28,-11,26,-5,14,2,8,21,1,23,2,5,-16,12,-23,23,-29,21,-25,13])
	_bar(-18,7,18,-8,1.7,GLINT)
	_oval(21,-8,4,2.6,HONEY,-.34)
	_poly([-21,14,-29,4,-25,3,-15,10],HONEY)

func _drum() -> void:
	_oval(0,14,25,9,SHADE)
	_poly([-25,-12,25,-12,25,14,-25,14])
	_oval(0,14,25,7)
	for i in 4:
		var x := -22+11*i
		_bar(x,-5 if i%2==0 else 13,x+11,13 if i%2==0 else -5,1.9,HONEY)
	_oval(0,-13,26.5,10,SHADE)
	_oval(0,-14,23,7,PEARL)
	_circle(0,13,3.6,GLINT)

func _note() -> void:
	_poly([-14,-19,21,-27,21,-14,-14,-7])
	for d in 2:
		var x := -11+29*d
		var y := 16-8*d
		_bar(x,y,x,y-31,3.1)
		_oval(x-6,y,11,8,BODY,-.35)
		_oval(x-9,y-2,4.1,2.1,GLINT,-.35)

func _dress() -> void:
	_poly([-8,-26,-21,-18,-16,-7,-11,-10,-9,-1,-26,20,-12,25,0,26,12,25,26,20,9,-1,11,-10,16,-7,21,-18,8,-26,5,-20,0,-18,-5,-20])
	_bar(-8,0,8,0,2.7,HONEY)
	for d in [-1,1]:_bar(d*4,7,d*10,20,1.7,GLINT)
	_circle(0,-8,2,PEARL)

func _bow() -> void:
	for d in [-1,1]:
		_poly([0,1,d*8,-10,d*20,-15,d*26,-13,d*29,-3,d*27,10,d*20,14,d*10,10])
		_poly([d*3,2,d*17,24,d*10,22,d*7,28,0,6],SHADE)
		_bar(d*6,1,d*18,-5,1.9,GLINT)
	_oval(0,1,7.5,9,HONEY)

func _tower() -> void:
	_poly([-12,-8,12,-8,19,25,-19,25])
	_poly([-20,-6,0,-28,20,-6],SHADE)
	_bar(-17,-6,17,-6,2.2,GLINT)
	_bar(0,16,0,24,5.1,PEARL)
	_circle(0,2,3.8,HONEY)
	_bar(-20,26,20,26,2.2,SHADE)

func _windmill() -> void:
	for i in 4:
		_poly([1,0,2,-25,21,-25,15,-9],BODY if i%2==0 else GLINT,PI*.5*i)
		_poly([2,0,4,-22,9,-12],SHADE,PI*.5*i)
	_circle(0,0,6,HONEY)
	_circle(-1,-1,2,PEARL)

func _sun() -> void:
	for i in 10:
		_rod(Vector2(0,-21),Vector2(0,-26),2.4,BODY,i*TAU/10)
	_circle(0,0,17)
	_arc(0,0,12,2.2,PI*1.05,PI*1.5,GLINT)
	_grin(0,0,7.1)

func _umbrella() -> void:
	_bar(0,-24,0,19,2.6,SHADE)
	_arc(-6,19,6,2.5,0,PI,SHADE)
	_poly([-29,2,-25,-9,-17,-16,-8,-20,0,-21,8,-20,17,-16,25,-9,29,2,20,-1,12,2,0,-1,-12,2,-20,-1])
	_poly([-12,2,-9,-10,0,-21,9,-10,12,2,0,-1],GLINT)
	_circle(0,-21,3.3,HONEY)

func _heart() -> void:
	_poly([0,26,-23,4,-28,-7,-27,-16,-20,-23,-10,-24,0,-16,10,-24,20,-23,27,-16,28,-7,23,4])
	_oval(-15,-13,6,3.4,PEARL,-.67)
	_spark(9,2,8,3,4,GLINT)

func _smile() -> void:
	_circle(0,0,25)
	_arc(0,0,20,1.9,PI*1.13,PI*1.56,GLINT)
	for d in [-1,1]:
		_arc(d*9,-1,4,1.9,PI,TAU,INK)
		_oval(d*14,5,4.5,2.8,BLUSH)
	_arc(0,4,8,2.3,PI*.08,PI*.92,INK)

func _gear() -> void:
	_circle(0,0,20)
	for i in 8:_poly([-5,-26,5,-26,7,-18,-7,-18],BODY,PI*.25*i)
	_circle(0,0,14,GLINT)
	_circle(0,0,8,SHADE)
	_circle(0,0,4,HONEY)

func _key() -> void:
	for d in [-1,1]:
		_circle(d*11,-10,13)
		_circle(d*12,-10,7,PEARL)
	_bar(0,-4,0,24,4.8)
	_bar(0,14,10,14,3,HONEY)
	_bar(0,23,8,23,3,HONEY)
	_circle(0,1,6,SHADE)
	_circle(-1,0,2,HONEY)

func _pillow() -> void:
	_poly([-28,-21,-14,-18,-1,-20,12,-18,27,-21,23,-8,24,6,27,21,13,17,0,20,-15,18,-28,21,-24,8,-25,-9])
	_bar(-19,-12,15,-12,1.8,GLINT)
	_bar(-17,14,16,14,1.7,SHADE)
	_spark(0,1,11,5,5,HONEY)
	_circle(13,-4,2.7,PEARL)

func _cap() -> void:
	_poly([-26,18,-24,2,-18,-13,-6,-22,8,-24,19,-19,26,-7,26,4,16,-4,11,-3,10,6,15,18])
	_bar(-24,18,14,18,5.5,PEARL)
	_circle(25,4,6.8,HONEY)
	_spark(-7,-5,8,4,5,GLINT)
	_circle(6,-17,2.5,PEARL)

func _egg() -> void:
	_poly([-26,-15,-15,-7,-7,-19,1,-8,12,-19,17,-9,26,-15,25,-1,21,12,12,20,0,23,-12,20,-21,12,-25,-1])
	_circle(-13,2,5.3,GLINT)
	_oval(6,9,6,4,HONEY)
	_circle(17,0,3,GLINT)
	_arc(0,-1,21,1.7,.9,2.34,SHADE)

func _chick() -> void:
	_oval(0,5,22,21)
	_oval(-4,-15,4.6,11,BODY,-.34)
	_oval(4,-16,4.1,10,BODY,.53)
	for d in [-1,1]:
		_oval(d*20,11,7,10,GLINT,-d*.7)
		_oval(d*8,0,2.6,3.6,INK)
		_oval(d*12,6,3.6,2.2,BLUSH)
	_poly([-7,6,0,2,7,6,0,12],HONEY)

func _sprout() -> void:
	_bar(-17,23,17,23,4.5,SHADE)
	_bar(0,19,0,-5,3.1)
	_poly([1,2,-15,1,-25,-9,-29,-20,-15,-19,-4,-12])
	_poly([-2,-2,3,-15,14,-23,29,-25,26,-11,18,-4,5,1])
	_bar(-3,-1,-18,-12,1.7,GLINT)
	_bar(2,-3,18,-16,1.7,GLINT)

func _can() -> void:
	_arc(14,0,12,3.5,-2.5,1.34,SHADE)
	_poly([-6,4,-24,-10,-26,-4,-6,18])
	_poly([-9,-9,16,-9,21,15,17,21,-9,21,-13,15])
	_bar(-26,-5,-21,-12,2.7,HONEY)
	_bar(-11,-9,17,-9,2.5,GLINT)
	_circle(5,6,7,GLINT)
	_spark(5,6,6,2.7,5,PEARL)
	_oval(-28,-16,2.2,3.3,BODY,-.56)
