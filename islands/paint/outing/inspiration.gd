extends RefCounted
## 二十个独立的示例，全部由和孩子相同的笔迹、圆环和印章组成。
## 周向坐标 0.5 是正面，0.0 与 1.0 在背面相接；纵向从口沿到底足。
const Clay = preload("res://paint/outing/clay.gd")
const Brush = preload("res://paint/outing/brush.gd")
const Lines = preload("res://paint/outing/lines.gd")
const Pigment = preload("res://paint/pigment.gd")
const GOLD := Color("#ffcd44")
const PEARL := Color("#fffae7")
const MINT := Color("#7fdfbe")
const LIME := Color("#a7d966")
const TEAL := Color("#159e9f")
const GREEN := Color("#388753")
const BLUE := Color("#408eda")
const SKY := Color("#8ddff1")
const INK := Color("#4f3942")
const PLUM := Color("#8860c8")
const PURPLE := Color("#9664cc")
const NAVY := Color("#384e91")
const PINK := Color("#ec6994")
const RED := Color("#ef584d")
const CORAL := Color("#ff8b66")
const ORANGE := Color("#f89735")
const CLAY := Color("#9a573d")
var pot := {}
var tint := Color.WHITE

func make(world: int) -> Dictionary:
	var row: Array=Lines.ORDERS[world]
	pot={"body":Clay.form(row[4]),"glaze":Pigment.PALETTE[row[5]],"finish":row[8],"marks":[]}
	tint=Pigment.PALETTE[row[7]]
	match world:
		0:_sprouts()
		1:_river()
		2:_geometry()
		3:_melon()
		4:_fish()
		5:_tracks()
		6:_pattern()
		7:_butterfly()
		8:_sky()
		9:_seasons()
		10:_road()
		11:_rhythm()
		12:_skirt()
		13:_house()
		14:_day_night()
		15:_faces()
		16:_spinner()
		17:_clouds()
		18:_comic()
		19:_invent()
	return pot

func _q(u: float, v: float, r: float) -> Vector4:
	var h: float=pot.body.h
	var radius := Clay.radius(pot.body,1.0-v)
	return Vector4(fposmod(u,1.0),clampf(v,0.0,1.0),clampf(r/(TAU*radius),0.0014,0.16),clampf(r/h,0.006,0.245))

func line(points: Array, color: Color, r: float = 4.0) -> void:
	var m := Brush.stroke(Brush.PEN,color)
	for i in range(0,points.size(),2):m.path.append(_q(points[i],points[i+1],r))
	pot.marks.append(m)

func wave(v: float, lift: float, n: int, color: Color, r: float, phase: float = 0.0) -> void:
	var xy := []
	for j in n*14+1:
		var u := j/(n*14.0)
		xy.append(u)
		xy.append(v+lift*sin(u*TAU*n+phase))
	line(xy,color,r)

func band(v: float, width: float, color: Color) -> void:
	var m := Brush.stroke(Brush.BAND,color)
	m.path.append(_q(0.5,v,width))
	pot.marks.append(m)

func dot(u: float, v: float, r: float, color: Color) -> void:
	line([u,v],color,r)

func stamp(id: int, u: float, v: float, r: float, color: Color) -> void:
	var m := Brush.stroke(Brush.STAMP,color,id)
	m.path.append(_q(u,v,r))
	pot.marks.append(m)

func _sprouts() -> void:
	band(0.085,6.0,PEARL)
	wave(0.819,0.035,4,CLAY,9)
	for i in 6:
		var u := i/6.0
		var level := 0.45+0.12*(i%2)
		line([u,0.79,u-0.009,level+0.13,u+0.006,level],GREEN,4.3)
		stamp(9,u+0.021,level,24.0 if i%2 else 18.0,GREEN)
		stamp(0,u-0.021,level-0.055,22.0 if i%2 else 32.0,tint)
		dot(u+0.081,0.72,7.5 if i%2 else 12.0,PEARL)
		dot(u+0.067,0.24,4.5,TEAL)

func _river() -> void:
	wave(0.5,0.19,2,tint,23)
	wave(0.5,0.19,2,TEAL,14)
	wave(0.5,0.19,2,PEARL,4.0)
	for i in 4:
		var u := 0.12+i*0.25
		var up := 0.30 if i%2==0 else 0.74
		stamp(1,u,up,23,tint)
		dot(u-0.053,up,7,PEARL)
		dot(u-0.076,up-0.05,4,PEARL)
	band(0.93,4,TEAL)

func _geometry() -> void:
	band(0.21,9,GOLD)
	band(0.86,7,tint)
	for i in 5:
		var u := i/5.0
		stamp(2,u+0.1,0.50,33,tint)
		line([u-0.049,0.65,u,0.41,u+0.049,0.65,u-0.049,0.65],PINK,5)
		dot(u,0.58,8,GOLD)
		dot(u+0.1,0.729,7.5,BLUE)

func _melon() -> void:
	for i in 11:
		var u := i/11.0
		line([u,0.52,u+0.012,0.67,u-0.004,0.75,u+0.008,0.92],GREEN,9)
	band(0.35,41,PEARL)
	band(0.211,40,RED)
	for i in 15:
		stamp(3,i/15.0,0.21+(i%2)*0.085,13.5,tint)

func _fish() -> void:
	wave(0.158,0.036,5,PEARL,6)
	wave(0.86,0.043,3,BLUE,10)
	for i in 4:
		var u := i*0.25
		var y := 0.53 if i%2==0 else 0.65
		stamp(4,u,y,39 if i%2==0 else 28,tint if i%2==0 else CORAL)
		for j in 3:
			dot(u+0.052+(j%2)*0.02,y-0.075*(j+1),5.5+1.3*j,PEARL)
		line([u-0.084,0.83,u-0.078,0.76,u-0.093,0.68],TEAL,5)
		stamp(9,u-0.061,0.73,17,GREEN)

func _tracks() -> void:
	band(0.087,8,PEARL)
	for i in 6:
		var u := 0.5+i/6.0
		stamp(5,u,0.57-0.08*sin(TAU*u),31,tint)
		stamp(5,u+0.062,0.40-0.07*sin(TAU*u),18,PEARL)
		if i%2==0:stamp(9,u+0.063,0.775,21,LIME)

func _pattern() -> void:
	band(0.095,4,LIME)
	band(0.841,6,TEAL)
	for i in 10:
		var u := i/10.0
		stamp(6,u,0.45,28.5,tint)
		dot(u+0.05,0.445,10.5,GOLD)
		dot(u+0.05,0.449,4,ORANGE)

func _butterfly() -> void:
	band(0.113,6,GOLD)
	for i in 2:
		var u := i*0.5
		stamp(7,u,0.56,44,tint if i==1 else TEAL)
		for j in 14:
			var s := j/13.0
			dot(u+0.062+s*0.377,0.625+0.098*sin(TAU*s),7.1 if j%3==0 else 3.3,PEARL)
		stamp(8,u+0.11,0.33,17,GOLD)
		stamp(6,u+0.255,0.675,32,PEARL)
	wave(0.867,0.015,6,PLUM,5)

func _sky() -> void:
	band(0.926,6,GOLD)
	for i in 2:
		var u := i/2.0
		line([u-0.126,0.61,u-0.07,0.425,u+0.032,0.51,u+0.115,0.327],SKY,2.5)
		for p in [Vector2(-0.126,0.61),Vector2(-0.07,0.425),Vector2(0.032,0.51),Vector2(0.115,0.327)]:
			stamp(8,u+p.x,p.y,13.5 if p.y>0.5 else 21.0,tint)
		stamp(17,u-0.016,0.735,30,GOLD)
		for j in 10:dot(u+0.17+j*0.015,0.25+0.52*fposmod(0.63*j,1.0),3.8,PEARL)

func _seasons() -> void:
	wave(0.779,0.04,4,PEARL,8)
	for i in 4:
		var u := 0.5+i*0.25
		for j in 3:dot(u-0.045+j*0.045,0.17,6.5,[LIME,GOLD,CORAL,PEARL][i])
		if i==1:
			stamp(14,u,0.372,31,GOLD)
			stamp(6,u-0.06,0.623,23,RED)
		elif i==3:
			stamp(8,u,0.45,29,PEARL)
			for k in 6:dot(u-0.085+0.031*k,0.64+0.08*sin(2.0*k),5,PEARL)
		else:
			line([u,0.738,u,0.34],CLAY,7.2)
			var leaf: Color=tint if i==0 else ORANGE
			stamp(9,u+0.015,0.34,36,leaf)
			stamp(9,u-0.022,0.485,27,leaf)

func _road() -> void:
	band(0.744,14,INK)
	for i in 20:
		var u := i/20.0
		line([u,0.75,u+0.023,0.75],PEARL,3.6)
	for i in 3:
		var u := 0.5+i/3.0
		line([u-0.088,0.546,u+0.087,0.546],RED,20)
		line([u-0.061,0.515,u-0.032,0.374,u+0.012,0.374,u+0.051,0.515],RED,9)
		for side in [-1,1]:stamp(10,u+side*0.063,0.636,22,tint)
		dot(u+0.094,0.516,7,PEARL)
		stamp(14,u+0.157,0.245,18,ORANGE)

func _rhythm() -> void:
	band(0.115,11,INK)
	band(0.878,11,INK)
	for i in 8:
		var u := i/8.0
		line([u,0.167,u+0.067,0.79,u+0.125,0.167],TEAL,5.2)
		stamp(11,u+0.063,0.343,24 if i%3==2 else 17,tint)
		dot(u,0.677,14 if i%3==2 else 7.5,GOLD)

func _skirt() -> void:
	for i in 12:
		var u := i/12.0
		line([u,0.462,u+0.014,0.68,u-0.003,0.847],PEARL if i%2 else CORAL,6)
	band(0.422,13,PURPLE)
	for u in [0.0,0.5]:
		stamp(12,u,0.425,35,tint)
		for j in 3:dot(u,0.2+j*0.054,5,PEARL)
	wave(0.85,0.036,12,PURPLE,6)

func _house() -> void:
	for i in 4:
		var u := 0.5+i*0.25
		line([u-0.104,0.278,u,0.098,u+0.104,0.278],CORAL,7.4)
		for j in 2:
			stamp(13,u+(j-0.5)*0.109,0.408,21,tint)
		if i%2==0:
			line([u-0.051,0.88,u-0.051,0.643,u+0.051,0.643,u+0.051,0.88],PEARL,6.5)
			dot(u+0.019,0.788,5,GOLD)
		else:stamp(13,u,0.7,29,PEARL)
	band(0.9,8,TEAL)

func _day_night() -> void:
	for i in 16:
		var u := -0.225+i*0.03
		line([u,0.0,u,1.0],NAVY,15.5)
	stamp(14,0.5,0.373,37,tint)
	stamp(17,0.0,0.426,40,PEARL)
	for i in 5:
		var u := 0.319+i*0.089
		stamp(6,u,0.718+0.055*(i%2),21,RED if i%2 else GOLD)
		stamp(8,u-0.5,0.175+0.40*(i%2),12 if i%2 else 15,GOLD)
	for i in 8:dot(i*0.047-0.174,0.708+0.1*sin(2*i),4.5,PEARL)
	wave(0.872,0.026,5,MINT,7)

func _faces() -> void:
	for i in 2:
		var u := i*0.5
		for s in [-1,1]:
			var x: float=u+0.058*s
			if i==1:
				dot(x,0.442,13.8,INK)
				dot(x-0.004,0.426,4.3,PEARL)
			else:
				line([x-0.016,0.463,x,0.42,x+0.016,0.463],INK,6)
			dot(u+0.096*s,0.55,12,CORAL)
		if i==1:
			line([u-0.037,0.57,u-0.021,0.643,u,0.668,u+0.021,0.643,u+0.037,0.57],tint,6.8)
		else:
			dot(u,0.61,18,tint)
			dot(u,0.611,9.5,PEARL)
		stamp(15,u+0.25,0.46,38,tint)
	band(0.114,6,PEARL)

func _spinner() -> void:
	for i in 8:
		var u := i/8.0
		var c: Color=[MINT,PEARL,GOLD,RED][i%4]
		line([u,0.11,u+0.042,0.214,u+0.115,0.34],c,11)
		line([u+0.23,0.85,u+0.193,0.785,u+0.114,0.658],c,11)
		stamp(16,u,0.495,32,tint if i%2==0 else PEARL)
	band(0.916,7,PLUM)

func _clouds() -> void:
	for i in 3:
		var u := 0.5+i/3.0
		stamp(17,u,0.378,34,tint)
		line([u-0.067,0.662,u+0.072,0.662],SKY,13.5)
		for j in 4:
			dot(u+0.034*(j-1.5),0.604-0.026*(j%2),16.0+(j%2)*3.0,SKY)
		stamp(8,u+0.107,0.312,13,GOLD)
		dot(u-0.078,0.284,5.2,GOLD)
	band(0.855,4.2,PEARL)

func _comic() -> void:
	band(0.081,7,NAVY)
	band(0.914,7,NAVY)
	for i in 3:
		var u := 0.5-i/3.0
		var level := 0.607-0.164*i
		line([u-0.166,0.088,u-0.166,0.91],NAVY,4.5)
		stamp(18,u,level,29,tint)
		line([u,level+0.096,u+0.014,level+0.147,u,level+0.215],TEAL,3)
		for j in i+1:dot(u-0.104+0.024*j,0.183,5,GOLD)
		line([u-0.141,0.834,u-0.075,0.749,u+0.041,0.846,u+0.139,0.788],LIME,7)
		if i>0:stamp(8,u+0.088,level-0.047,15,GOLD)

func _invent() -> void:
	band(0.157,8,INK)
	band(0.84,8,INK)
	for i in 3:
		var u := 0.5+i/3.0
		stamp(19,u,0.456,39,tint)
		stamp(19,u+0.067,0.601,27,PEARL)
		line([u-0.077,0.708,u-0.078,0.493,u-0.106,0.358],INK,6.0)
		dot(u-0.106,0.358,14.5,RED)
		dot(u-0.108,0.342,4.5,PEARL)
		for j in 3:dot(u+0.149,0.34+j*0.143,9,[RED,GOLD,LIME][j])
