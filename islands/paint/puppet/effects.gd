extends RefCounted
## 每个效果来自孩子点亮的拍子，用相对故事时间重放，不在两次重演之间引入随机差异。
const Sheet = preload("res://paint/sheet.gd")
const Story = preload("res://paint/puppet/story.gd")
const Pigment = preload("res://paint/pigment.gd")
const HUES := [Sheet.ROSE,Sheet.GOLD,Sheet.MINT,Sheet.LILAC,Sheet.PEACH,Sheet.SKY]
const STAY := 1.24
var heart: PackedVector2Array = Sheet.new().heart(0,0,12).slice(0,-1)

static func sparks(events: Array, seconds: float, beats: int, actors: Array) -> Array:
	var notes := []
	for beat in mini(beats,events.size()):
		var effect: int = events[beat]
		if effect==0:continue
		var elapsed := seconds-beat*Story.BEAT
		if elapsed<0.0 or elapsed>STAY:continue
		var u := elapsed/STAY
		for j in 14:
			var seed := j*8.317+beat*1.93
			var spot: Vector2 = actors[(j+beat)%actors.size()] if not actors.is_empty() else Vector2(640,350)
			var direction := Vector2.from_angle(seed)
			var size := (0.54+0.38*absf(sin(seed*2.0)))*maxf(0.0,sin(u*PI))
			match effect:
				1:spot += direction*(47.0+132.0*u)+Vector2(0,63.0*u*u-52.0*u)
				2:spot += Vector2(sin(seed)*95.0+sin(u*TAU+seed)*19.0,-128.0*u+cos(seed)*49.0)
				3,5:spot = Vector2(259+j*58.0+sin(u*TAU+seed)*(30 if effect==3 else 15),155+u*285.0+sin(seed)*39.0)
				4:spot = Vector2(253+j*59.0+cos(seed+u*7.0)*23.0,481.0-u*236.0+sin(seed)*31.0)
				6:spot = Vector2(267.0 if j%2==0 else 1013.0,465.0)+Vector2((1.0 if j%2==0 else -1.0)*(94.0+float(j%7)*64.0)*u,-(631.0+97.0*sin(seed))*u+591.0*u*u)
			if size<0.1 or not Rect2(224,167,832,333).has_point(spot):continue
			notes.append([effect,spot,size,seed+u*5.5,HUES[(j+beat)%HUES.size()]])
	return notes

func paint(node, entries: Array) -> void:
	for values in entries:
		node.draw_set_transform(values[1],values[3] if values[0] not in [2,4] else 0.0,Vector2.ONE*values[2])
		glyph(node,values[0],values[4])
	node.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func glyph(node, which: int, tone: Color = Sheet.ROSE) -> void:
	match which:
		1:
			Pigment._shine(node,Vector2.ZERO,15.5,Color("#dc873e"))
			Pigment._shine(node,Vector2.ZERO,12.5,Sheet.LEMON)
		2:
			node.draw_colored_polygon(heart,Sheet.ROSE)
			node.draw_circle(Vector2(-5,-4),2.3,Sheet.PETAL,true,-1,true)
		3:
			for j in 5:
				var tip := Vector2.from_angle(j*TAU/5.0)*7.2
				node.draw_circle(tip,5,tone,true,-1,true)
			Pigment.dot(node,Vector2.ZERO,4.7,Sheet.GOLD)
		4:
			node.draw_circle(Vector2.ZERO,11,Color("#85e2efa8"),true,-1,true)
			node.draw_circle(Vector2.ZERO,11,Color("#efffff"),false,2,true)
			node.draw_circle(Vector2(-4,-4),2.7,Color.WHITE,true,-1,true)
		5:
			for j in 6:
				var ray := Vector2.from_angle(j*TAU/6.0)
				node.draw_line(Vector2.ZERO,ray*13.0,Color("#e7ffff"),3.4,true)
				Pigment.dot(node,ray*11,2.4,Sheet.SKY,false)
		6:
			Pigment.stroke(node,PackedVector2Array([Vector2(-3,-11),Vector2(4,-6),Vector2(-2,2),Vector2(4,9)]),tone,5)
