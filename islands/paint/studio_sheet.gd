extends "res://paint/sheet.gd"
## 创作课只布置舞台和小道具。easel 的路径是按下示范才播放的想法，绝不写入孩子的成品。

func easel(x1: float, y1: float, x2: float, y2: float, ideas: Array, color: Color, width: float = 13.0, detail: bool = false) -> void:
	steps.append({"kind":"create","paths":ideas,"zone":Rect2(x1,y1,x2-x1,y2-y1),"color":color,
		"width":width, "need":1, "strict_zone":false,"span":6.0 if detail else 19.0,"allow_stamp":detail})

func panel(x: float, ideas: Array, color: Color, number: int) -> void:
	var rect := Rect2(x,66,248,410)
	shape(box(x,66,248,410,16),WHITE,4,PEACH,5)
	for i in number:
		bead(x+124+(i-(number-1)*0.5)*26,36,8,color)
	steps.append({"kind":"create","paths":ideas,"zone":rect,"color":color,"width":10.0,
		"need":1,"strict_zone":true,"span":16.0,"allow_stamp":false})

func road() -> void:
	shape(box(71,426,722,57,22),Color("#90a0b7"),0)
	for x in range(105,775,94):
		thread(pts([x,458,x+43,458]),PEARL,6)

func audience() -> void:
	for i in 8:
		var p := Vector2(111+i*92,465+sin(i*2.0)*20)
		var colors := [SKY,GOLD,MINT,PETAL,PEACH,LILAC]
		bead(p.x,p.y,23,colors[i%6],false)
		face(p.x,p.y-4,9,0.36)

func notes(x: float, y: float) -> void:
	var paper := pts([x,y,x+16,y-62,x+50,y-42])
	thread(paper,TEAL,7)
	shape(oval(x-8,y,17,11,-32),TEAL,0)
	gleam(x+43,y-4,13,ORANGE)

func swatches() -> void:
	# 服装设计台边缘的布样，不替孩子画成衣。
	for i in 4:
		var x := 51+i*36
		shape(box(x,451,30,42,6),[MINT,PETAL,LEMON,SKY][i],2,HONEY,3)
		bead(x+15,462,3,WHITE,false)
	thread(pts([49,463,190,463]),EARTH,2)
	thread(arc(734,472,58,22,0,338),ROSE,7)
	bead(714,451,13,ORANGE)

func lights() -> void:
	for i in 12:
		var x := 92+i*62
		bead(x,47+17*sin(i*0.62),7,[ORANGE,ROSE,GOLD,MINT][i%4])
		if i%3==1:gleam(x,47+17*sin(i*0.62),15,Color("#fff6cfbd"))

func shadow_box() -> void:
	shape(box(47,49,770,432,31),LEMON,5,HONEY,6)
	shape(box(61,65,742,399,24),PEARL,0)
	for x in [44,819]:
		for y in [87,180,274,367,456]:
			bead(x,y,11,GOLD)

func dream_stars() -> void:
	for p in pts([103,112,739,86,789,232,100,439]):
		gleam(p.x,p.y,17,LEMON)
		bead(p.x+22,p.y-19,5,SKY)

func bench() -> void:
	thread(pts([111,487,751,487]),PEACH,11)
	for x in range(123,751,29):thread(pts([x,487,x,478]),HONEY,3)
	shape(box(72,434,35,39,9),MINT,3,TEAL,3)
	bead(786,453,19,GOLD)
	gleam(741,86,13,ORANGE)
	gleam(769,119,9,ROSE)

func boxface(cx: float, cy: float, r: float) -> Array:
	return [disc(cx,cy,r),disc(cx-0.34*r,cy-0.11*r,0.09*r),disc(cx+0.34*r,cy-0.11*r,0.09*r),arc(cx,cy+0.16*r,0.35*r,0.23*r,0,180)]

func tree_tip(x: float, y: float, r: float) -> PackedVector2Array:
	return pts([x,y-r,x+r*0.8,y+r*0.5,x+r*0.17,y+r*0.5,x+r*0.17,y+r,x-r*0.17,y+r,x-r*0.17,y+r*0.5,x-r*0.8,y+r*0.5,x,y-r])

func sparkle(x: float, y: float, r: float) -> PackedVector2Array:
	return burst(x,y,r,r*0.54,5,-90)
