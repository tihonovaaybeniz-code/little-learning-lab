extends RefCounted

## 一张小画纸永远只有 864 × 544 个设计单位。插图、笔迹、动画和画册共用同一坐标系。
const SIZE := Vector2(864, 544)
const CENTER := SIZE * 0.5
const INK := Color("#674041")
const PEARL := Color("#fffbec")
const RED := Color("#ef584d")
const ROSE := Color("#ed5d8e")
const PETAL := Color("#ffc3cf")
const PEACH := Color("#ffc791")
const ORANGE := Color("#f89735")
const GOLD := Color("#ffcd44")
const LEMON := Color("#ffec8b")
const MINT := Color("#76dac3")
const MOSS := Color("#5faa5e")
const LIME := Color("#a7d966")
const TEAL := Color("#159e9f")
const SKY := Color("#8ddff1")
const BLUE := Color("#408eda")
const NAVY := Color("#425480")
const PURPLE := Color("#9664cc")
const LILAC := Color("#c8bbf2")
const HONEY := Color("#c68252")
const EARTH := Color("#975644")
const NIGHT := Color("#263a62")
const WHITE := Color.WHITE

var art: Array = []
var steps: Array = []
var scenery := "plain"
var dance := "bounce"
var paper_color := PEARL
var mirror := false
var code := ""
var decor_seed := 0

func prepare(key: String, scene_name: String, motion: String = "bounce") -> void:
	code = key
	scenery = scene_name
	dance = motion
	decor_seed = absi(key.hash()) % 4093
	match scenery:
		"night": paper_color = NIGHT
		"deep": paper_color = Color("#244872")
		"pool": paper_color = Color("#d9f7fa")
		"field": paper_color = Color("#fff9e4")
		"air": paper_color = Color("#e4f6ff")
		"picnic": paper_color = Color("#fff5dd")
		"snow": paper_color = Color("#e4f2fe")
		"loom": paper_color = Color("#fff4e6")
		"pearl": paper_color = Color("#fff2fc")
		_: paper_color = PEARL

func pts(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2):
		p.append(Vector2(a[i], a[i + 1]))
	return p

func arc(x: float, y: float, rx: float, ry: float, start: float, finish: float, rotation: float = 0.0, n: int = 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(start,finish,float(i)/n))
		p.append(Vector2(x,y) + Vector2(rx*cos(a),ry*sin(a)).rotated(deg_to_rad(rotation)))
	return p

func oval(x: float, y: float, rx: float, ry: float, rotation: float = 0.0) -> PackedVector2Array:
	return arc(x,y,rx,ry,0,360,rotation,44)

func disc(x: float, y: float, r: float) -> PackedVector2Array:
	return oval(x,y,r,r)

func box(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var p := arc(x+w-r,y+r,r,r,-90,0,0,6)
	p.append_array(arc(x+w-r,y+h-r,r,r,0,90,0,6))
	p.append_array(arc(x+r,y+h-r,r,r,90,180,0,6))
	p.append_array(arc(x+r,y+r,r,r,180,270,0,6))
	return close(p)

func close(path: PackedVector2Array) -> PackedVector2Array:
	var p := path.duplicate()
	if p[0].distance_squared_to(p[-1]) > 0.01:
		p.append(p[0])
	else:
		p[-1] = p[0]
	return p

func curve(coords: Array, loop: bool = false, smooth: int = 8) -> PackedVector2Array:
	# 曲线穿过每个控制点，示范笔尖会准确经过画面上的连接点。
	var control := pts(coords)
	var n := control.size()
	var p := PackedVector2Array()
	var count := n if loop else n - 1
	for i in count:
		var a := control[posmod(i-1,n) if loop else maxi(i-1,0)]
		var b := control[i]
		var c := control[(i+1)%n]
		var d := control[(i+2)%n if loop else mini(i+2,n-1)]
		for j in smooth:
			var t := float(j)/smooth
			p.append(b.cubic_interpolate(c,a,d,t))
	p.append(control[0] if loop else control[-1])
	return p

func zig(x: float, y: float, w: float, rise: float, count: int, soft: bool = false) -> PackedVector2Array:
	var a := []
	for i in 2*count+1:
		a.append(x+w*i/(2.0*count))
		a.append(y-rise*(i%2))
	return curve(a) if soft else pts(a)

func wave(x: float, y: float, w: float, amplitude: float, count: float, phase: float = 0.0, angle: float = 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	var n := maxi(18,ceili(absf(count)*24))
	for i in n+1:
		var t := float(i)/n
		p.append(Vector2(x,y)+Vector2(t*w,sin(phase+TAU*count*t)*amplitude).rotated(deg_to_rad(angle)))
	return p

func drop(x: float, y: float, width: float, length: float, rotation: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 37:
		var a := i*TAU/36
		var size := 0.5+0.5*sin(a)
		p.append(Vector2(x,y)+Vector2(width*(0.54+0.50*size)*cos(a)*0.55,-length*size).rotated(deg_to_rad(rotation)))
	return p

func burst(x: float, y: float, outer: float, inner: float, count: int, start: float = -90.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 2*count:
		p.append(Vector2(x,y)+Vector2.from_angle(deg_to_rad(start)+i*PI/count)*(outer if i%2==0 else inner))
	return close(p)

func heart(x: float, y: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 49:
		var a := i*TAU/48
		p.append(Vector2(x,y)+Vector2(16.0*pow(sin(a),3.0),-(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)))*r/16.0)
	return p

func shape(path: PackedVector2Array, color: Color, edge: float = 4.0, rim: Color = INK, lift: float = 0.0) -> void:
	# 填充只保留一份首尾点，描边保留闭合路径。绘制时复用定位与渐变色。
	var outline := close(path)
	var polygon := outline.slice(0,-1)
	var low := INF
	var high := -INF
	for v in polygon:
		var d := v.y+v.x*0.3
		low = minf(low,d)
		high = maxf(high,d)
	var colors := PackedColorArray()
	for v in polygon:
		var t := (v.y+v.x*0.3-low)/maxf(high-low,0.01)
		colors.append(color.lightened(0.18).lerp(color.darkened(0.075),t))
	art.append({"kind":"shape", "path":outline, "poly":polygon, "tones":colors, "width":edge, "color":rim, "lift":lift})

func thread(path: PackedVector2Array, color: Color = INK, width: float = 6.0) -> void:
	art.append({"kind":"line", "path":path, "width":width, "color":color})

func bead(x: float, y: float, r: float, color: Color, gloss: bool = true) -> void:
	art.append({"kind":"bead", "p":Vector2(x,y), "radius":r, "color":color, "gloss":gloss})

func wash(path: PackedVector2Array, color: Color) -> void:
	# 浅淡色块留给孩子勾轮廓，示范路径单独画，保存时不把虚线或示范笔写进作品。
	shape(path,Color(color.lightened(0.35),0.84),0.0)

func leaf(x: float, y: float, w: float, h: float, rot: float, color: Color = LIME) -> void:
	shape(drop(x,y,w,h,rot),color,3,MOSS)
	thread(PackedVector2Array([Vector2(x,y),Vector2(x,y)+Vector2(0,-h*0.68).rotated(deg_to_rad(rot))]),color.darkened(0.21),3.8)

func flower(x: float, y: float, r: float, color: Color = ROSE, core: Color = GOLD, count: int = 5) -> void:
	for i in count:
		var c := Vector2(x,y)+Vector2.from_angle(i*TAU/count-PI/2)*r*0.59
		bead(c.x,c.y,r*0.43,color,false)
	bead(x,y,r*0.40,core)

func eyes(x: float, y: float, gap: float, scale: float = 1.0, cheek: bool = true) -> void:
	for side in [-1.0,1.0]:
		var cx: float = x+side*gap
		if cheek: shape(oval(cx+side*12*scale,y+14*scale,15*scale,8*scale),Color("#ff9f99"),0)
		bead(cx,y,8*scale,INK)
		bead(cx-2*scale,y-2*scale,2.5*scale,WHITE,false)

func smile(x: float, y: float, scale: float = 1.0) -> void:
	thread(arc(x,y,16*scale,13*scale,15,165),INK,5*scale)

func face(x: float, y: float, gap: float, scale: float = 1.0) -> void:
	eyes(x,y,gap,scale)
	smile(x,y+6*scale,scale)

func floor_shadow(x: float, y: float, w: float, h: float) -> void:
	shape(oval(x,y,w,h),Color("#69423722"),0)
	shape(oval(x,y,w*0.72,h*0.63),Color("#69423714"),0)

func gleam(cx: float, cy: float, radius: float, color: Color = WHITE) -> void:
	shape(burst(cx,cy,radius,radius*0.36,4),color,0)

func decorate(x: float, y: float, color: Color = GOLD) -> void:
	gleam(x,y,17,color)
	bead(x+21,y-23,6,color)
	gleam(x-26,y+21,8,color)

func trace(paths: Array, color: Color, width: float = 15.0, need: int = 1) -> void:
	steps.append({"kind":"trace","paths":paths,"color":color,"width":width,"need":mini(need,paths.size())})

func path(points: PackedVector2Array, color: Color, width: float = 15.0) -> void:
	trace([points],color,width)

func dots(coords: Array, color: Color, width: float = 35.0, need: int = 2) -> void:
	var paths := []
	for pos in pts(coords):
		paths.append(PackedVector2Array([pos]))
	steps.append({"kind":"dot","paths":paths,"color":color,"width":width,"need":mini(need,paths.size())})

func imagine(x: float, y: float, rx: float, ry: float, color: Color, example: PackedVector2Array = PackedVector2Array()) -> void:
	# 自由步骤只有创作区域。孩子想看示范时才出现参考形状。
	var sample := oval(x,y,rx*0.6,ry*0.6) if example.is_empty() else example
	steps.append({"kind":"imagine","paths":[sample],"color":color,"width":14.0,"need":1,
		"zone":Rect2(x-rx,y-ry,rx*2,ry*2)})
