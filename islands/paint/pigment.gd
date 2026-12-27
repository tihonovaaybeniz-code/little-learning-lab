extends RefCounted

const Sheet = preload("res://paint/sheet.gd")
const Session = preload("res://paint/session.gd")
const Colors = preload("res://paint/colors.gd")
const BLACK := Color("#282637")
const PALETTE := [
	Sheet.RED, Sheet.ORANGE, Sheet.GOLD, Sheet.LIME,
	Sheet.TEAL, Sheet.SKY, Sheet.BLUE, Sheet.PURPLE,
	Sheet.ROSE, Sheet.EARTH, BLACK, Sheet.WHITE
]
const TOOL_NAMES := ["彩笔","蜡笔","彩虹","星光","果冻"]
const SWATCH := [Sheet.RED, Sheet.ORANGE, Sheet.GOLD, Sheet.LIME, Sheet.TEAL, Sheet.BLUE, Sheet.PURPLE, Sheet.ROSE]
const PAPER_NAMES := ["奶油","草地","海水","天空","花瓣","星夜"]

static func blend(a: Color, b: Color) -> Color:
	# 三组常见颜料按幼儿熟悉的混色结果呈现，其余颜色先转换到红黄蓝颜料空间。
	if a == b:return a
	var key := Colors.key(PALETTE.find(a),PALETTE.find(b))
	if Colors.MIXES.has(key):return Colors.MIXES[key][1]
	if a in [BLACK,Sheet.WHITE] or b in [BLACK,Sheet.WHITE]:return a.lerp(b,0.5)
	var mixed := _ryb(a).lerp(_ryb(b),0.5)
	var red := mixed.x
	var yellow := mixed.y
	var blue := mixed.z
	var white := minf(red,minf(yellow,blue))
	red -= white
	yellow -= white
	blue -= white
	var high := maxf(red,maxf(yellow,blue))
	var green := minf(yellow,blue)
	yellow -= green
	blue -= green
	if blue>0.0 and green>0.0:
		blue *= 2.0
		green *= 2.0
	red += yellow
	green += yellow
	var scale := high / maxf(0.001,maxf(red,maxf(green,blue)))
	return Color(red*scale+white,green*scale+white,blue*scale+white).clamp()

static func _ryb(c: Color) -> Vector3:
	var white := minf(c.r,minf(c.g,c.b))
	var r := c.r-white
	var g := c.g-white
	var b := c.b-white
	var high := maxf(r,maxf(g,b))
	var y := minf(r,g)
	r -= y
	g -= y
	if b>0.0 and g>0.0:
		b *= 0.5
		g *= 0.5
	y += g
	b += g
	var ratio := high / maxf(0.001,maxf(r,maxf(y,b)))
	return Vector3(r,y,b)*ratio+Vector3.ONE*white

static func dot(node: CanvasItem, p: Vector2, r: float, color: Color, gloss: bool = true) -> void:
	if gloss and r>5.0:
		node.draw_circle(p+Vector2(0,r*0.11),r,color.darkened(0.17),true,-1,true)
	node.draw_circle(p,r,color,true,-1,true)
	if gloss:
		node.draw_circle(p+Vector2(-0.29,-0.36)*r,r*0.26,Color(1,1,1,0.73*color.a),true,-1,true)
		if r>14.0:
			node.draw_arc(p,r*0.79,0.25,1.21,10,Color(1,1,1,0.24*color.a),r*0.09,true)

static func stroke(node: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	if points.is_empty():return
	if points.size()>1:
		node.draw_polyline(points,color,width,true)
		if points[0].distance_squared_to(points[-1])>0.03:
			node.draw_circle(points[-1],width*0.5,color,true,-1,true)
	node.draw_circle(points[0],width*0.5,color,true,-1,true)

static func plot(node: CanvasItem, sheet) -> void:
	for op in sheet.art:
		match op.kind:
			"shape":
				if op.lift>0.0:
					var shadow := PackedVector2Array()
					for v in op.poly:shadow.append(v+Vector2(0,op.lift))
					node.draw_colored_polygon(shadow,Color("#74342b24"))
				node.draw_polygon(op.poly,op.tones)
				if op.width>0.0:stroke(node,op.path,op.color,op.width)
			"line":
				stroke(node,op.path,op.color,op.width)
			"bead":
				dot(node,op.p,op.radius,op.color,op.gloss)

static func paint(node: CanvasItem, mark: Dictionary, simplified: bool = false) -> void:
	var line: PackedVector2Array = mark.points
	if line.is_empty():return
	if mark.has("fill") and not mark.fill.is_empty():
		node.draw_colored_polygon(mark.fill,Color(mark.color,0.47))
		if mark.mirror:
			var other := PackedVector2Array()
			for point in mark.fill:other.append(Session.flip(point))
			node.draw_colored_polygon(other,Color(mark.color,0.47))
	_one_side(node,line,mark,simplified)
	if mark.mirror:
		var reflected := PackedVector2Array()
		for p in line:reflected.append(Session.flip(p))
		_one_side(node,reflected,mark,simplified)

static func _one_side(node: CanvasItem, path: PackedVector2Array, m: Dictionary, simple: bool) -> void:
	var color: Color = m.color
	var width: float = m.width
	if m.tool=="stamp":
		sticker(node,path[0],m.stamp,m.get("radius",35.0),color)
		return
	if path.size()==1 or _tiny(path,width):
		var p: Vector2 = path[0]
		if m.tool=="glow":
			node.draw_circle(p,width*0.62,Color(color,0.22),true,-1,true)
			dot(node,p,width*0.47,color)
			_shine(node,p,width*0.31,Color.WHITE)
		elif m.tool=="candy":
			dot(node,p,width*0.54,Sheet.ROSE)
			dot(node,p,width*0.40,Sheet.GOLD)
			dot(node,p,width*0.25,Sheet.TEAL)
		else:
			dot(node,p,width*0.5,color,m.tool!="chalk")
		return
	match m.tool:
		"jelly":
			stroke(node,path,color,width)
			stroke(node,path,color.lightened(0.3),width*0.53)
		"glow":
			stroke(node,path,Color(color,0.25),width*1.28)
			stroke(node,path,color,width*0.88)
			stroke(node,path,color.lightened(0.61),width*0.35)
			if not simple:
				var sparks := Session.sample(path,47.0)
				for q in sparks:
					_shine(node,q,minf(width*0.48,8.5),Color.WHITE)
		"candy":
			var points := Session.sample(path,10.0)
			var colors := PackedColorArray()
			var offset := maxi(0,SWATCH.find(color))
			for i in points.size():
				var progress := float(i)/3.6
				var k := (floori(progress)+offset)%SWATCH.size()
				colors.append(SWATCH[k].lerp(SWATCH[(k+1)%SWATCH.size()],fposmod(progress,1)))
			if points.size()>1:node.draw_polyline_colors(points,colors,width,true)
			node.draw_circle(points[0],width*0.5,colors[0],true,-1,true)
			node.draw_circle(points[-1],width*0.5,colors[-1],true,-1,true)
			if not simple:stroke(node,points,Color(1,1,1,0.23),width*0.25)
		"chalk":
			stroke(node,path,Color(color,0.85),width)
			if simple:return
			var hatch := PackedVector2Array()
			var points := Session.sample(path,6.0)
			for i in range(1,points.size()):
				var p := points[i]
				var q := points[i-1]
				var cross := (p-q).normalized().orthogonal()*width*0.4
				var offset := cross*sin(73.0*i+1.0)
				hatch.append(p+offset)
				hatch.append(q+offset)
			if not hatch.is_empty():node.draw_multiline(hatch,Color(1,1,1,0.31),1.6,true)
		_:
			stroke(node,path,color,width)

static func _tiny(points: PackedVector2Array, width: float) -> bool:
	var distance := minf(width*0.21,5.0)
	for p in points:
		if p.distance_squared_to(points[0])>distance*distance:return false
	return true

static func _shine(node: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var rays := shine_shape(center,r)
	if not rays.is_empty():node.draw_colored_polygon(rays,color)

static func shine_shape(center: Vector2, r: float) -> PackedVector2Array:
	# 庆祝粒子出生和消失时半径趋近零，8 个顶点会重合，不能交给 GLES 做三角剖分。
	var rays := PackedVector2Array()
	if not is_finite(r) or r<0.75:return rays
	for i in 8:
		rays.append(center+Vector2.from_angle(i*PI*0.25)*r*(1.0 if i%2==0 else 0.32))
	return rays

static func _badge(node: CanvasItem, path: PackedVector2Array, color: Color, r: float) -> void:
	var fill := path.slice(0,-1)
	var shadow := PackedVector2Array()
	for v in fill:shadow.append(v+Vector2(0,r*0.12))
	node.draw_colored_polygon(shadow,color.darkened(0.24))
	node.draw_colored_polygon(fill,color)
	node.draw_polyline(path,Color.WHITE,maxf(2,r*0.083),true)

static func sticker(node: CanvasItem, p: Vector2, index: int, radius: float, color: Color) -> void:
	var r := radius
	var x := p.x
	var y := p.y
	var pen := Sheet.new()
	match index:
		0:
			_badge(node,pen.heart(x,y-0.08*r,r*0.91),color,r)
			dot(node,p+Vector2(-0.38,-0.37)*r,r*0.14,Color(1,1,1,0.82),false)
		1:
			_badge(node,pen.burst(x,y,r,r*0.54,5),color,r)
			_shine(node,p+Vector2(-0.2,-0.18)*r,r*0.22,Color.WHITE)
		2:
			for i in 5:
				var offset := Vector2.from_angle(TAU*i/5.0-PI*0.5)*r*0.57
				dot(node,p+offset,r*0.415,color)
			dot(node,p,r*0.36,Sheet.GOLD)
		3:
			for i in [1.0,-1.0]:
				var side := Vector2(r*i,0)
				dot(node,p+side*0.49-Vector2(0,r*0.31),r*0.47,color)
				dot(node,p+side*0.42+Vector2(0,r*0.42),r*0.34,color.lightened(0.34))
			stroke(node,PackedVector2Array([p-Vector2(0,r*0.52),p+Vector2(0,r*0.58)]),Sheet.INK,r*0.24)
			dot(node,p-Vector2(0,r*0.6),r*0.24,Sheet.GOLD)
		4:
			for i in 3:
				var a := pen.arc(x,y+r*0.26,r*(0.86-i*0.22),r*(0.86-i*0.22),180,360)
				stroke(node,a,[color,Sheet.GOLD,Sheet.MINT][i],r*0.24)
			for dx in [-0.72,0.72]:
				dot(node,p+Vector2(dx,0.3)*r,r*0.29,Color.WHITE)
		5:
			dot(node,p,r*0.91,color)
			for dx in [-0.32,0.32]:dot(node,p+Vector2(dx,-0.17)*r,r*0.11,Sheet.INK)
			stroke(node,pen.arc(x,y+r*0.06,r*0.35,r*0.31,8,172),Sheet.INK,r*0.1)
		6:
			for i in 4:
				var a := -2.64+float(i)*0.70
				var pos := p+Vector2.from_angle(a)*r*0.76
				dot(node,pos,r*0.228,color)
			dot(node,p+Vector2(0,r*0.34),r*0.54,color)
		7:
			_shine(node,p,r,color)
			_shine(node,p+Vector2(0.57,-0.57)*r,r*0.41,Sheet.GOLD)
			_shine(node,p+Vector2(-0.62,0.57)*r,r*0.29,Sheet.SKY)
