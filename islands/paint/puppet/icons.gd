extends RefCounted
## 有动作指向的图示和文字并行，识字前也可以靠路线、拍点、脚印和摆动姿势操作。
const Pigment = preload("res://paint/pigment.gd")
const Sheet = preload("res://paint/sheet.gd")
const Craft = preload("res://paint/puppet/craft.gd")
const Effects = preload("res://paint/puppet/effects.gd")
const INK := Color("#674254")
const RED := Color("#ed655e")
const TEAL := Color("#1a9d9b")
const VIOLET := Color("#8965b5")
const LEMON := Color("#ffdb76")
const MILK := Color("#fff8e2")
const BLUE := Color("#5798d6")
var sheet := Sheet.new()
var fx := Effects.new()

func _line(node, coords: Array, c: Color, w: float) -> void:
	Pigment.stroke(node,sheet.pts(coords),c,w)

func _chip(node, x: float, y: float, rx: float, ry: float, color: Color) -> void:
	node.draw_colored_polygon(sheet.oval(x,y,rx,ry).slice(0,-1),color)

func glyph(node, key: String, p: Vector2, size: float = 26.0, choice: int = 0, c: Color = TEAL) -> void:
	node.draw_set_transform(p,0.0,Vector2.ONE*size/30.0)
	match key:
		"plus":
			_line(node,[-18,0,18,0],c,10)
			_line(node,[0,-18,0,18],c,10)
		"close":
			_line(node,[-13,-13,13,13],c,8)
			_line(node,[-13,13,13,-13],c,8)
		"check":_line(node,[-20,0,-6,13,20,-13],c,8)
		"prev","next":
			var s := -1 if key=="prev" else 1
			_line(node,[-7*s,-19,12*s,0,-7*s,19],c,9)
		"undo","redo","again":
			var d := -1 if key=="redo" else 1
			var curve := sheet.curve([-18,-8,3,-12,18,-4,18,12,2,18])
			for j in curve.size():curve[j].x *= d
			Pigment.stroke(node,curve,c,7)
			_line(node,[-10*d,-22,-24*d,-8,-10*d,3],c,7)
		"play","pause","segment":
			if key=="pause":
				for x in [-8,8]:_line(node,[x,-16,x,16],c,9)
			else:
				var path := sheet.pts([-12,-19,18,0,-12,19])
				node.draw_colored_polygon(path,c)
				Pigment.stroke(node,sheet.close(path),c,6)
				if key=="segment":_line(node,[25,-17,25,17],c,4)
		"save":node.star(Vector2.ZERO,25,Sheet.GOLD)
		"step":
			for side in [-1,1]:
				var x: int = side*12
				var y: int = -side*7
				_chip(node,x,y+1,8,12,c)
				for j in 3:Pigment.dot(node,Vector2(x+(j-1)*7,y-13-2*(j%2)),3.2,c,false)
		"beat":
			_line(node,[0,-5,0,-23,17,-26,17,-11],c,6)
			_chip(node,-8,-4,10,7,c)
			_chip(node,10,-9,9,6,c)
			for j in 4:Pigment.dot(node,Vector2(-18+12*j,15),4.6,c if j<choice else Sheet.PEACH)
		"effect":fx.glyph(node,choice+1,RED)
		"fx":
			for j in 3:
				var q := Vector2.from_angle(j*TAU/3.0-PI*0.5)*15.0
				Pigment._shine(node,q,12,[Sheet.GOLD,RED,TEAL][j])
		"actor","move":_motion(node,choice)
		"scene":
			node.plate(Rect2(-27,-20,54,40),Sheet.SKY,8,3,Sheet.WHITE,2)
			Pigment.dot(node,Vector2(12,-7),7,Sheet.LEMON)
			node.draw_colored_polygon(sheet.pts([-24,15,-8,-9,2,4,8,-1,24,15]),Sheet.MOSS)
			_line(node,[-25,17,25,17],Sheet.LIME,4)
		"curtain":
			node.plate(Rect2(-27,-21,54,43),INK,6,2,Sheet.GOLD,3)
			for side in [-1,1]:
				var curtain := sheet.pts([25*side,-19,7*side,-19,15*side,-2,21*side,2,12*side,19,25*side,19])
				node.draw_colored_polygon(curtain,RED)
			for j in 3:_chip(node,-16+16*j,-17,10,6,Sheet.ROSE)
			node.star(Vector2(0,4),9,Sheet.GOLD)
		"book","shelf":
			for i in 3:
				var x := -25+i*18
				var y := -21+absi(1-i)*6
				var tone: Color = [TEAL,RED,VIOLET][i]
				node.plate(Rect2(x,y,14,20-y),tone,4,2,Color.WHITE,1)
				_line(node,[x+3,11,x+11,11],Sheet.LEMON,3)
			_line(node,[-27,22,27,22],Sheet.HONEY,6)
		"paper","copy","new":
			if key=="copy":node.plate(Rect2(-24,-22,35,39),Sheet.SKY,7,3,Sheet.BLUE,2)
			node.plate(Rect2(-18,-18,39,41),MILK,6,3,Sheet.HONEY,2.5)
			if key=="paper":
				_line(node,[-10,11,-4,4,2,9,13,-1],Sheet.ROSE,3)
				_line(node,[7,1,22,-19],INK,9)
				_line(node,[9,-2,22,-19],Sheet.ORANGE,7)
			else:
				_line(node,[-9,2,12,2],c,5)
				_line(node,[2,-9,2,13],c,5)
		"album":
			node.plate(Rect2(-23,-22,46,44),RED,6,3,Sheet.HONEY,2)
			_line(node,[-14,-19,-14,19],Sheet.LEMON,3)
			node.star(Vector2(4,0),13,MILK)
		"clip":
			node.plate(Rect2(-24,-16,48,38),INK,7,3,Color.WHITE,2)
			_line(node,[-23,-18,20,-27],INK,8)
			for j in 4:_line(node,[-20+10*j,-16-j*2,-17+10*j,-22-j*2],Color.WHITE,4)
			for j in 3:Pigment.dot(node,Vector2(-12+j*12,5),3.7,Sheet.LEMON)
		"visibility":
			var eye := sheet.curve([-24,0,0,-15,24,0,0,15],true)
			node.draw_colored_polygon(eye.slice(0,-1),MILK)
			Pigment.stroke(node,eye,c,3)
			Pigment.dot(node,Vector2.ZERO,9,c)
			if choice==0:_line(node,[-18,-21,18,21],RED,6)
		"clear":
			node.draw_dashed_line(Vector2(-22,-11),Vector2(20,12),TEAL,5,7)
			Pigment.dot(node,Vector2(-22,-11),5,TEAL)
			Pigment.dot(node,Vector2(20,12),5,TEAL)
			_line(node,[-14,20,14,-20],RED,6)
		"drop":
			node.plate(Rect2(-16,-13,32,35),RED,6,2,Sheet.WHITE,2)
			_line(node,[-21,-15,21,-15],RED,6)
			_line(node,[-5,-22,5,-22],RED,6)
			for x in [-6,6]:_line(node,[x,-6,x,13],MILK,3)
	node.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _motion(node, which: int) -> void:
	var head := Vector2(0,-10)
	var hands := [Vector2(-17,6),Vector2(17,3)]
	var shoes := [Vector2(-13,21),Vector2(12,20)]
	match which:
		1:
			head = Vector2(0,-13)
			hands = [Vector2(-19,-15),Vector2(19,-15)]
			shoes = [Vector2(-14,11),Vector2(13,7)]
			_chip(node,0,23,14,3,Color("#c3957f"))
		2:
			hands[1] = Vector2(17,-20)
			Pigment.stroke(node,sheet.arc(16,-14,11,11,-108,-16),Sheet.GOLD,4)
		3:
			Pigment.stroke(node,sheet.arc(0,1,26,23,33,288),VIOLET,4)
			_line(node,[5,-27,14,-20,4,-17],VIOLET,4)
		4:
			head = Vector2(10,-6)
			hands = [Vector2(10,12),Vector2(16,11)]
			_line(node,[-12,-20,0,-17],TEAL,4)
		5:
			head = Vector2(3,-7)
			hands = [Vector2(-25,-14),Vector2(25,-13)]
			shoes = [Vector2(-20,12),Vector2(-8,16)]
			Pigment._shine(node,Vector2(19,9),8,Sheet.GOLD)
	for i in 2:
		Pigment.stroke(node,PackedVector2Array([Vector2(0,1),hands[i]]),INK,5)
		Pigment.dot(node,hands[i],4,Sheet.HONEY)
		Pigment.stroke(node,PackedVector2Array([Vector2(0,8),shoes[i]]),INK,5)
		Pigment.dot(node,shoes[i],4,TEAL)
	_chip(node,0,4,9,10,RED)
	Pigment.dot(node,head,10,Sheet.LEMON)
	for x in [-3,3]:Pigment.dot(node,head+Vector2(x,1),1.8,INK,false)
