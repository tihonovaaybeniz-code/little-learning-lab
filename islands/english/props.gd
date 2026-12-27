extends RefCounted
## 小镇物件以 100 × 100 的本地坐标建模。软陶的亮面、暗边、缝线和装饰只制作一次，
## 缓存成一组带顶点色的二维网格。拖动、缩放与动效无需逐帧细分贝塞尔曲线。

const KEYS := [
	"bunny", "bear", "radio", "basket", "door", "crate", "tray", "box", "train",
	"cloud", "leaf", "tent", "tub", "stage", "house",
	"xray", "queen", "violin", "umbrella", "yoyo", "zebra", "apple", "banana",
	"strawberry", "dog", "cat", "fish", "rabbit", "bird", "frog", "cow",
	"ball", "kite", "teddy", "doll", "car", "drum",
	"pear", "orange", "grapes", "lion",
	"milk", "water", "juice", "bread", "egg", "cake", "icecream",
	"hat", "shirt", "coat", "shoes", "socks", "scarf",
	"tree", "flower", "bee", "butterfly", "snail", "sun", "shell",
	"bus", "truck", "boat", "plane", "rocket"
]
const BROWN := 0x633C36
const DARK := 0x442C36
const MILK := 0xFFF6D9
const RED := 0xFA6159
const PINK := 0xFA8B99
const HONEY := 0xFFBD3A
const GOLD := 0xFFD660
const TEAL := 0x37C4B3
const MINT := 0x71E1BD
const SEA := 0x389BDC
const SKY := 0x7DD5FA
const BLUE := 0x4679B8
const GRASS := 0x80CE57
const WOOD := 0xD78C53
const WHITE := 0xFFFFFF
const PLUM := 0x9261BA
static var _cache := {}

static func has_prop(key: String) -> bool:
	return key in KEYS

static func draw(canvas: CanvasItem, key: String, center: Vector2, size: float, time: float = 0.0) -> void:
	if size <= 0.0 or not has_prop(key):
		return
	var k := size * 0.01
	var tx := Transform2D(0.0, Vector2(k, k), 0.0, center)
	canvas.draw_mesh(_mesh(key), null, tx)
	# 互动角色的脸和手脚必须落在活动预设锚点上。眨眼只替换眼睛图层。
	if key == "bunny" or key == "bear":
		var blink := fposmod(time + (0.97 if key == "bear" else 0.0), 3.7) > 3.55
		canvas.draw_mesh(_mesh("_blink" if blink else "_eyes"), null, tx)
	elif key == "radio" or key == "train" or key == "house":
		var t := sin(time * 4.3) * 0.5 + 0.5
		canvas.draw_mesh(_mesh("_" + key), null, tx, Color(1.0, 1.0, 1.0, 0.42 + 0.58 * t))

static func draw_bye(canvas: CanvasItem, center: Vector2, size: float, time: float = 0.0) -> void:
	if size <= 0.0:
		return
	var k := size * 0.01
	var tx := Transform2D(0.0, Vector2(k, k), 0.0, center)
	canvas.draw_mesh(_mesh("_bye"), null, tx)
	var alpha := 0.88 if time <= 0.0 else 0.45 + 0.50 * (sin(time * 4.6) * 0.5 + 0.5)
	canvas.draw_mesh(_mesh("_bye_wave"), null, tx, Color(1.0, 1.0, 1.0, alpha))

static func _mesh(key: String) -> ArrayMesh:
	if not _cache.has(key):
		var artist = new()
		artist._compose(key)
		_cache[key] = artist._bake()
	return _cache[key]

var _verts := PackedVector2Array()
var _colors := PackedColorArray()
var _tris := PackedInt32Array()
var _local := Transform2D.IDENTITY

func _bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _tris
	var item := ArrayMesh.new()
	item.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return item

func _rgb(hex: int, opacity: float = 1.0) -> Color:
	return Color(Color.hex(hex * 256 + 255), opacity)

func _vertex(p: Vector2, color: Color) -> void:
	_verts.append(_local * p)
	_colors.append(color)

func _join(a: int, b: int, n: int) -> void:
	for i in n:
		var j := (i + 1) % n
		_tris.append_array(PackedInt32Array([a + i, a + j, b + i, b + i, a + j, b + j]))

func _fan(c: int, n: int) -> void:
	for i in n:
		_tris.append_array(PackedInt32Array([c, c + i + 1, c + (i + 1) % n + 1]))

func _rim(p: Vector2, last: int, n: int, softness: float) -> void:
	var first := _verts.size()
	var origin := _local * p
	for i in n:
		var v := _verts[last + i]
		_verts.append(v + (v - origin).normalized() * softness)
		_colors.append(Color(_colors[last + i], 0.0))
	_join(last, first, n)

func _circle_points(x: float, y: float, rx: float, ry: float, angle: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	var n := clampi(roundi(maxf(rx, ry) * 0.8) + 9, 12, 36)
	for i in n:
		var t := TAU * i / n
		ring.append(Vector2(x, y) + Vector2(rx * cos(t), ry * sin(t)).rotated(angle))
	return ring

func _dot(x: float, y: float, rx: float, ry: float, hex: int, opacity: float = 1.0, angle: float = 0.0) -> void:
	var ring := _circle_points(x, y, rx, ry, angle)
	var center := Vector2(x, y)
	var c := _verts.size()
	var color := _rgb(hex, opacity)
	_vertex(center, color)
	for p in ring:
		_vertex(p, color)
	_fan(c, ring.size())
	_rim(center, c + 1, ring.size(), minf(0.55, minf(rx, ry) * 0.35))

# 侧面渐暗，受光点偏左上，最外圈轻微透边。直接为表面上色，不使用屏幕空间模糊。
func _clay(center: Vector2, ring: PackedVector2Array, hex: int, bulge: float = 1.0) -> void:
	var base := _rgb(hex)
	var shade := Color(base.r * 0.73, base.g * 0.62, base.b * 0.69)
	var honey := base.lerp(Color(1.0, 0.78, 0.42), 0.14)
	var c := _verts.size()
	_vertex(center, base.lerp(Color.WHITE, 0.18 * bulge))
	var n := ring.size()
	for f in [0.62, 0.89, 1.0]:
		var start := _verts.size()
		for point in ring:
			var side := (point - center).normalized().dot(Vector2(-0.46, -0.888))
			var color: Color
			if f < 0.8:
				color = base.lerp(Color.WHITE, (0.1 + 0.11 * side) * bulge)
			elif f < 1.0:
				color = base.lerp(Color.WHITE, maxf(0, side) * 0.28)
				color = color.lerp(shade, maxf(0, -side) * 0.52)
			else:
				color = shade.lerp(honey, 0.4 + 0.32 * side)
			_vertex(center.lerp(point, f), color)
		if start == c + 1:
			_fan(c, n)
		else:
			_join(start - n, start, n)
	_rim(center, _verts.size() - n, n, 0.55)

func _orb(x: float, y: float, rx: float, ry: float, hex: int, angle: float = 0.0) -> void:
	_clay(Vector2(x,y), _circle_points(x,y,rx,ry,angle), hex)

func _rect(x: float, y: float, w: float, h: float, r: float, hex: int, angle: float = 0.0) -> void:
	var center := Vector2(x,y)
	var ring := PackedVector2Array()
	r = minf(r, minf(w, h) * 0.5 - 0.007)
	for i in 4:
		var u := PI * 0.5 * i
		var q := Vector2.RIGHT.rotated(u + PI * 0.25).sign()
		var corner := Vector2(w * 0.5 - r, h * 0.5 - r) * q
		for j in 6:
			var pt := corner + Vector2.from_angle(u + PI * 0.1 * j) * r
			ring.append(center + pt.rotated(angle))
	_clay(center, ring, hex, 0.7)

func _points(coords: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		pts.append(Vector2(coords[i], coords[i+1]))
	return pts

# 对自由轮廓作保角圆角。三角化允许凹角，避免叶片、爱心和皇冠中心出现多余色块。
func _poly(coords: Array, hex: int, roundness: float = 0.17, opacity: float = 1.0) -> void:
	var raw := _points(coords)
	var pts := PackedVector2Array()
	var top := INF
	var bottom := -INF
	for i in raw.size():
		var p := raw[i]
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
		if roundness < 0.001:
			pts.append(p)
		else:
			var a := p.lerp(raw[i-1], roundness)
			var b := p.lerp(raw[(i+1) % raw.size()], roundness)
			for j in 4:
				var f := j / 3.0
				pts.append(a.lerp(p, f).lerp(p.lerp(b, f), f))
	var tris := Geometry2D.triangulate_polygon(pts)
	assert(not tris.is_empty(), "物件轮廓不能自交")
	var c := _verts.size()
	var base := _rgb(hex)
	for p in pts:
		var k := (p.y - top) / maxf(0.001, bottom - top)
		var tone := base.lerp(Color.WHITE, maxf(0, 0.22 - 0.38 * k)).darkened(maxf(0, k - 0.55) * 0.27)
		_vertex(p, Color(tone, opacity))
	for i in tris:
		_tris.append(c + i)

func _stroke(path: PackedVector2Array, width: float, hex: int, alpha: float = 1.0) -> void:
	var color := _rgb(hex, alpha)
	var start := _verts.size()
	var half := width * 0.5
	for i in path.size():
		var dir := (path[mini(i+1, path.size()-1)] - path[maxi(i-1,0)]).normalized().orthogonal()
		_vertex(path[i] + dir * half, color)
		_vertex(path[i] - dir * half, color)
		if i > 0:
			var k := start + i * 2
			_tris.append_array(PackedInt32Array([k-2,k-1,k,k-1,k+1,k]))
	for p in [path[0], path[-1]]:
		_dot(p.x, p.y, half, half, hex, alpha)

func _line(x: float, y: float, bx: float, by: float, width: float, hex: int, alpha: float = 1.0) -> void:
	_stroke(PackedVector2Array([Vector2(x,y),Vector2(bx,by)]), width, hex, alpha)

func _arc(x: float, y: float, mx: float, my: float, bx: float, by: float, width: float, hex: int, alpha: float = 1.0) -> void:
	var a := Vector2(x,y)
	var m := Vector2(mx,my)
	var b := Vector2(bx,by)
	var path := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		path.append(a.lerp(m,t).lerp(m.lerp(b,t),t))
	_stroke(path, width, hex, alpha)

func _heart(x: float, y: float, scale: float, hex: int) -> void:
	var old := _local
	_local = old * Transform2D(0.0, Vector2.ONE * scale, 0.0, Vector2(x,y))
	_poly([0,-4, 3,-7, 7,-6, 9,-2, 7,2, 0,8, -7,2, -9,-2, -7,-6, -3,-7],hex,0.32)
	_dot(-4,-3,1.8,0.9,WHITE,0.64,-0.5)
	_local = old

func _star(x: float, y: float, radius: float, hex: int) -> void:
	var coords := []
	for i in 10:
		var p := Vector2(x,y) + Vector2.UP.rotated(i * TAU * 0.1) * radius * (1.0 if i % 2 == 0 else 0.56)
		coords.append(p.x)
		coords.append(p.y)
	_poly(coords,hex,0.21)

func _glint(x: float, y: float, scale: float = 1.0) -> void:
	_dot(x,y,4.2*scale,1.9*scale,WHITE,0.73,-0.35)
	_dot(x+5.9*scale,y-2*scale,1.0*scale,1.0*scale,WHITE,0.86)

func _eye(x: float, y: float, s: float = 1.0) -> void:
	_dot(x,y+0.55*s,3.2*s,4.0*s,WHITE,0.66)
	_dot(x,y,3.1*s,3.9*s,DARK)
	_dot(x,y+1.8*s,1.95*s,1.32*s,0xAF6250,0.85)
	_dot(x-0.9*s,y-1.55*s,1.15*s,1.15*s,WHITE)
	_dot(x+1.1*s,y+0.1*s,0.48*s,0.48*s,WHITE,0.86)

# 角色手脚及眼口位置与互动热区共享同一参照系，整体坐标保持不动。
func _pal(bunny: bool) -> void:
	var fur := 0xFFF3D6 if bunny else 0xB9734B
	var ear := 0xFFAFB4 if bunny else 0x754635
	var bib := TEAL if bunny else 0xF07156
	for sign_x in [-1,1]:
		var side := float(sign_x)
		if bunny:
			_orb(side*12,-30,8.7,18.5,fur,side*0.19)
			_orb(side*12,-31,4.6,12.9,ear,side*0.19)
			_dot(side*12,-34,2.0,6.3,0xFB8A95,0.7,side*0.19)
		else:
			_orb(side*24,-32,12.4,13.5,0xA76447,side*0.18)
			_orb(side*24,-32,7.9,8.6,ear)
			_dot(side*24,-32,5.5,6.5,0xE39568,0.9)
		_orb(side*12,36,9,10,fur,side*0.15)
		_orb(side*20,18,7.4,12.3,fur,-side*0.37)
	_orb(0,21,18.3,19.6,fur)
	_orb(0,23,15.5,16.4,bib)
	_orb(0,23,10.2,12.9,MILK)
	_heart(0,24,0.66,RED if bunny else HONEY)
	for sign_x in [-1,1]:
		var side := float(sign_x)
		_orb(side*12,40,9.0,7.7,fur,-side*0.2)
		_dot(side*12,41.5,5.3,3.8,ear,0.88,-side*0.2)
		_orb(side*21,22,6.7,7.5,fur)
		_dot(side*22,22,3.4,3.4,ear,0.74)
		_orb(side*8,12,7,5.4,PINK if bunny else GOLD,side*0.12)
	_orb(0,13,4.3,4.5,RED if bunny else HONEY)
	_orb(0,-9,30 if bunny else 32.7,21.7 if bunny else 23.2,fur)
	if not bunny:
		_orb(0,-1.8,11.9,9.2,0xFFD6A2)
	for sign_x in [-1,1]:
		_dot(sign_x*18,-2.8,4.3,2.4,PINK if bunny else 0xF48E74,0.80)
		_dot(sign_x*17.3,-3.7,1.1,0.53,MILK,0.92)
	_orb(0,-4.5,3.4,2.35,0xE17E74 if bunny else DARK)
	_dot(-0.8,-5.4,1.15,0.65,WHITE,0.7)
	_line(0,-2.9,0,-1.3,1.3,BROWN)
	_arc(-4,0,-2.1,2.4,0,-1.4,1.3,BROWN)
	_arc(0,-1.4,2.1,2.4,4,0,1.3,BROWN)
	_glint(-17.5,-22,0.72)

func _radio() -> void:
	_line(24,-27,38,-44,3.1,BLUE)
	_line(24,-28,37.2,-44,1.1,SKY)
	_orb(38,-44,3.9,3.9,RED)
	_rect(0,-24,55,35,8.8,HONEY)
	_rect(0,-24,43,24,5.8,0xFFEEB0)
	_rect(0,-23,39,23,4.7,0xAC7957)
	# 手柄的内挡板是奶油色凹槽，上面两颗透气铆钉。
	_rect(-32,-26,12,9,3.6,RED)
	for x in [16,25,34]:
		_rect(x,-26,7,8,2.1,GOLD)
	_rect(-29,35,14,8,3.5,BLUE)
	_rect(29,35,14,8,3.5,BLUE)
	_rect(0,5,94,62,14.5,0x189F9C)
	_rect(0,2.5,94,62,14.5,TEAL)
	_rect(0,3,85.5,52.5,11.6,MILK)
	_orb(-19,3,23.6,23.6,0xDDA95D)
	_orb(-19,2.3,22.2,22.2,GOLD)
	_orb(-19,2.3,19.3,19.3,BLUE)
	_orb(-19,2.3,16.6,16.6,0x4276A0)
	for i in range(-2,3):
		var r := 14.5 - absf(i) * absf(i) * 1.15
		_line(-19-r,2+i*5,-19+r,2+i*5,2.5,0x294877)
		_line(-19-r,3.2+i*5,-19+r,3.2+i*5,0.8,SKY,0.55)
	_rect(22,-8,32,14,4.8,0xA9D6C7)
	_rect(22,-8,29,11,3.3,0x37698C)
	for i in 8:
		_line(11+i*3,-10,11+i*3,-8+(i%2)*2,0.8,MILK)
	_line(24,-12,24,-4,1.7,RED)
	for x in [13,30]:
		_orb(x,13.5,7.8,7.8,0xCC8957)
		_orb(x,12.4,7.3,7.3,RED if x == 13 else HONEY)
		_line(x,12,x+2,8,1.9,MILK)
	_glint(-32,-16,0.78)

func _basket() -> void:
	# 弧拱双层提梁。
	_arc(-36,-11,-33,-45,0,-45,5.5,0xEBA959)
	_arc(0,-45,33,-45,36,-11,5.5,0xEBA959)
	_arc(-36,-11,-33,-46,0,-46,1.4,0xFFDC90)
	_arc(0,-46,33,-46,36,-11,1.4,0xFFDC90)
	_poly([-44,-11,44,-11,35,32,25,39,-25,39,-35,32],0xB26B39,0.3)
	_orb(0,32,33.5,8.7,0xB26B39)
	for i in 4:
		var y := 2+i*8.3
		var w := 42-i*2.25
		_arc(-w,y,0,y+15,w,y,7.7,0xE8A450 if i%2 == 0 else 0xF9C371)
		_arc(-w,y-2,0,y+12,w,y-2,1.5,0xFFE49A,0.85)
	for col in range(-3,4):
		for row in 4:
			if (col + row) % 2 != 0:
				continue
			var x := float(col) * (11.5 - row*0.6)
			var y := 8.8+row*8.3-absf(col)*1.65
			_rect(x,y,6.7,9.6,2.1,0xD89150 if col % 2 == 0 else 0xEEA551,0.07*col)
	_orb(0,-9,47.5,14.0,0xE9973F)
	_orb(0,-10,47.3,12.7,GOLD)
	_orb(0,-10,41.8,9.5,0x995127)
	_orb(0,-8.5,38.1,7.0,0xBD733E)
	_orb(1,6,10.0,10.0,MILK)
	_heart(1,6,0.85,RED)
	_glint(-31,-17)

func _door() -> void:
	_rect(0,5,68.8,83.5,16.5,0xB97548)
	_orb(0,-17,34.4,31.3,0xCB8048)
	_rect(0,12,63.5,67.8,6.6,0xFFCE8B)
	_orb(0,-17,31.8,28.5,0xFFCE8B)
	_rect(0,11,54.5,62,3.4,0x8E493F)
	_orb(0,-17,27.5,24.1,0x8E493F)
	_rect(0,11.8,51.8,60,3.1,RED)
	_orb(0,-16,26,23,RED)
	for x in [-18,-6,6,18]:
		_line(x,-8,x,38,1.4,0xB34137,0.84)
		_line(x+1.2,-8,x+1.2,38,0.8,0xFFB883,0.78)
	_orb(0,-19,16.5,16.5,HONEY)
	_orb(0,-19,13.4,13.4,BLUE)
	_orb(0,-18.3,12.6,12.6,SKY)
	_line(-13,-19,13,-19,2.8,MILK)
	_line(0,-32,0,-6,2.8,MILK)
	_glint(-7,-25,0.62)
	_orb(17,13,6.8,6.8,0xA83C38)
	_orb(16,11,5.9,5.9,HONEY)
	_glint(14,8,0.52)
	for y in [5,30]:
		_rect(-25,y,8,6,1.5,0x956346)
		_dot(-24,y,1.4,1.4,GOLD)
	_rect(0,43,76,8,3.5,0xB77952)
	_rect(0,41,76,6,2.7,0xF6BE7A)

func _crate() -> void:
	_rect(0,4,88,57,6.4,0xA86540)
	_poly([-43,-22,-35,-35,35,-35,43,-22],0xDF9B52)
	_poly([-39,-23,-32,-31,32,-31,39,-23],0x895137)
	for y in [-12,5,22]:
		_rect(0,y,85,15.5,3.1,0xEBA45F if y==5 else 0xF8BD79)
		_arc(-24,y-2,-14,y+1,1,y-2,0.95,0xD9894A,0.78)
		_arc(6,y+1.5,21,y-1,32,y+1.5,1.15,0xD9894A,0.76)
	for x in [-39,39]:
		_rect(x,5,12,58,2.8,WOOD)
		for y in [-16,26]:
			_orb(x,y,2.2,2.2,0x876857)
			_dot(x-0.6,y-0.6,0.7,0.7,MILK)
	_rect(0,-21,92,7,2.5,0xFFCE85)
	_rect(0,31,92,7,2.5,0xD28248)
	_rect(0,5,33,26,4.8,MILK,-0.12)
	_star(0,4.5,11,RED)

func _tray() -> void:
	_orb(0,2.8,44,11.8,0x427AA2)
	_orb(0,0.5,47.5,12.9,TEAL)
	_orb(0,-2,47.5,13.4,0xA5EDDA)
	_orb(0,-3,41.5,10.3,0x52B8BB)
	_orb(0,-2,39.2,8.5,0xF3FFF5)
	_arc(-28,7,-8,11,16,9,1.5,WHITE,0.92)
	_glint(-34,-10,0.58)

func _box() -> void:
	_rect(0,-19,78,41,7.6,0x306BC3)
	_rect(0,-21,77,39,7.2,SKY)
	_rect(0,-21,67,30,6.1,BLUE)
	_rect(0,-21,60,25,6.1,0x5399D7)
	for x in [-23,22]:
		_star(x,-26,4.8,0xFFDB75)
	_rect(0,12,87,53,7,0xC64E4C)
	_rect(0,10,87,51,7.1,RED)
	_rect(0,-9,91,21,5.1,HONEY)
	_rect(0,-10,82,15,4.5,0x8F4235)
	_rect(0,-8,77,10.6,3,0xC75E3F)
	_rect(0,3,90.9,7,3.5,GOLD)
	for x in [-37,37]:
		_rect(x,21,9,34,3.1,0xFFBF4F)
		for y in [10,31]:
			_dot(x,y,1.8,1.8,0xDA793A)
	_rect(0,11,18,16,3.2,MILK)
	_heart(0,11,0.72,RED)
	for x in [-21,21]:
		_star(x,22,6.7,0xFFDC72)

func _wheel(x: float, y: float, radius: float, rail: bool = true) -> void:
	_orb(x,y,radius,radius,0x36455F)
	_orb(x,y,radius*0.78,radius*0.78,0xC84B43 if rail else MILK)
	if rail:
		for n in 3:
			var p := Vector2.from_angle(n*PI/3)*radius*0.67
			_line(x-p.x,y-p.y,x+p.x,y+p.y,radius*0.18,0xFFB86A)
	_orb(x,y,radius*0.39,radius*0.39,HONEY if rail else SKY)
	_dot(x-radius*0.1,y-radius*0.1,radius*0.12,radius*0.12,WHITE,0.88)

func _train() -> void:
	_rect(-23,-4,36,53,3,TEAL)
	_rect(-23,-13,26,23,5,0x2D8493)
	_rect(-23,-13,22,20,4,MILK)
	_rect(-23,-13,18,16,3,SKY)
	_line(-28,-11,-21,-18,2.6,WHITE,0.72)
	_rect(-23,-30,44,9.5,4.2,RED)
	_rect(-23,-34,36,4.9,2.3,0xFF9970)
	_rect(19,-11,11,22,2.8,0x345775)
	_rect(19,-21,17,7,2.8,BLUE)
	_rect(1,-8,12,13,5.2,GOLD)
	_rect(11,5,48,27,6.8,SEA)
	for x in [-4,16]:
		_rect(x,5,5,28,1.5,GOLD)
	_orb(34,5,7.2,13.8,BLUE)
	_orb(39,2,5.7,6.9,HONEY)
	_rect(0,19,89,8.8,3.8,RED)
	_poly([32,20,40,20,48,32,29,32],0xD74F42)
	_wheel(-23,21,14.7)
	_wheel(5,23,11.1)
	_wheel(29,23,10.8)
	_line(-23,21,29,23,3.5,MILK)
	for x in [-23,5,29]:
		_orb(x,21.94+x*0.04,2.65,2.65,RED)
	_star(-23,3.5,5.3,GOLD)

func _cloud() -> void:
	for v in [[-25,8,22,18],[-5,-6,23,23],[18,-2,19,19],[30,10,17,15],[0,15,34,12]]:
		_orb(v[0],v[1],v[2],v[3],0xBBE0F5)
	_dot(-25,6,21,16,0xF6FAFF)
	_dot(-5,-8,22,21,0xF6FAFF)
	_dot(18,-4,18,17,0xF6FAFF)
	_dot(30,8,15,13,0xF6FAFF)
	_dot(0,9,34,15,0xF6FAFF)
	_arc(-37,3,-34,-4,-29,-4,3.1,WHITE)
	_arc(-20,-15,-16,-25,-5,-25,3.4,WHITE)
	_dot(33,1,4.3,1.5,WHITE,0.88,0.4)

func _leaf() -> void:
	_poly([-33,31,-40,6,-36,-12,-26,-25,-12,-32,8,-35,41,-38,38,-6,35,8,27,22,10,33,-16,36],0x51A95E,0.36)
	_poly([-33,27,-38,6,-34,-13,-24,-24,-8,-31,41,-38,12,-6,-12,13],0x9DDE58,0.26)
	_arc(-43,42,-16,10,34,-32,4.6,0x5E9E43)
	_arc(-43,41,-16,9,34,-33,2.5,0xE3F58C)
	for i in 3:
		var x := -22.0 + i*16
		var y := 17.0 - i*14.7
		_arc(x,y,x-4,y-10,x-2,y-22+2*i,2.7,0xD9F36C)
		_arc(x+2,y-2,x+11,y+0.5,x+24,y-6,2.6,0xC6E868)
	_glint(-21,-21,1.18)

func _tent() -> void:
	_rect(0,33,94,8.5,4,0xB77341)
	_poly([-46,33,0,-33,46,33],0x5BAEA8,0.06)
	_poly([-42,28,0,-32,42,28],0x326C7E,0.04)
	_poly([-47,27,-2,-35,-9,9,-20,31,-41,34],0xFF9174,0.15)
	_poly([47,27,2,-35,9,9,20,31,41,34],0xFF9570,0.15)
	_line(-45,30,0,-32,4.8,HONEY)
	_line(0,-32,45,30,4.8,HONEY)
	_line(0,-27,0,-45,3.0,WOOD)
	_poly([1,-46,24,-40,1,-34],RED,0.09)
	_arc(-30,15,-23,17,-10,10,4,GOLD)
	_arc(30,15,23,17,10,10,4,GOLD)
	_star(0,-23,7.4,0xFFDA6D)
	_orb(0,28,18,3.9,0xFDE4B4)
	_arc(-10,28,0,31,10,28,1.4,RED)

func _tub() -> void:
	for x in [-27,27]:
		_orb(x,24,7,6.8,HONEY)
	_rect(31,-11,7,31,3.4,BLUE)
	_arc(31,-20,31,-35,19,-28,6,SKY)
	_line(19,-28,19,-24,6,SKY)
	_rect(19,-23,10,4,1.6,MILK)
	_rect(32,-19,17,5,2.5,RED)
	_poly([-43,-11,43,-11,39,8,30,22,15,25,-15,25,-30,22,-39,8],0x60BEE7,0.32)
	_orb(0,-10,47,13.8,0x3D8CC2)
	_orb(0,-12,47.8,12.2,0xFFFBDF)
	_orb(0,-12,42.6,9.2,0x629ACD)
	_orb(0,-10,40.5,7.5,0x88EEE1)
	_arc(-33,4,-22,13,-11,14,2.6,WHITE,0.69)
	for v in [[-24,-15,7],[-34,-15,4.2],[-17,-12,4.7],[-28,-26,3.9],[-14,-25,3]]:
		_orb(v[0],v[1],v[2],v[2],0xE8FFFF)
		_dot(v[0]-0.33*v[2],v[1]-0.32*v[2],v[2]*0.32,v[2]*0.27,WHITE)
	_heart(10,13,0.93,MILK)

func _stage() -> void:
	_orb(0,9,45.4,12.4,0xBB5D4D)
	_rect(0,1,90.8,17.4,3,RED)
	_orb(0,8,45.4,10.9,RED)
	_orb(0,-5,48,13.6,HONEY)
	_orb(0,-7,48,13.2,GOLD)
	_orb(0,-7,42,10.7,0xFFEAAF)
	for i in range(-3,4):
		_orb(i*12.5,12-i*i*0.55,2.1,2.1,MILK)
	_arc(-27,0,-10,4,13,2,1.7,WHITE,0.86)

func _house() -> void:
	_rect(25,-20,11,29,2.3,0xDF714B)
	_rect(25,-34,15,6,2.4,RED)
	_poly([-36,32,-36,-8,0,-36,36,-8,36,33],0xE2A05C,0.1)
	_rect(0,13,70,51,5.7,0xFFDA8A)
	_poly([-34,-7,0,-34,34,-7],0xFFDC90,0.1)
	_line(-41,-6,0,-37,11,0xB84B3E)
	_line(0,-37,41,-6,11,0xB84B3E)
	_line(-41,-9,0,-40,10,RED)
	_line(0,-40,41,-9,10,RED)
	_line(-38,-13,-4,-39,2,0xFFB499)
	_line(4,-39,37,-14,2,0xFF8C70)
	_orb(0,-18,7,7,MILK)
	_heart(0,-18,0.6,RED)
	_rect(11,17,22,42,10,WOOD)
	_rect(11,18,17,38,8,TEAL)
	_rect(11,27,17,19,2,TEAL)
	_orb(16,20,2.6,2.6,HONEY)
	_rect(-18,10,22,23,5.8,MILK)
	_rect(-18,10,17,18,4,SKY)
	_line(-26,10,-10,10,2.1,MILK)
	_line(-18,1,-18,19,2.1,MILK)
	_rect(-18,22,26,4.3,2.1,WOOD)
	_rect(0,37,82,9,4.4,0x93C85E)
	for x in [-32,-25,29,36]:
		_orb(x,31,7,7.7,GRASS)
		_dot(x-1,29,2.4,2.3,RED)
		_dot(x,28,0.8,0.8,GOLD)
	_rect(11,38,24,6.2,2.9,0xF0AF76)

# 独立软陶矢量「门前挥手告别」，彻底脱离月亮原图；不改动 KEYS 以保持既有图标资产校验兼容。
func _bye() -> void:
	_rect(-17,37,50,7.5,3.4,WOOD)
	_rect(-17,4,46,60,8.0,0xC97D45)
	_orb(-17,-18,23.0,20.5,0xD98B4C)
	_rect(-17,5,40,56,6.2,0xFFCE8B)
	_orb(-17,-17,20.0,18.0,0xFFCE8B)
	_rect(-17,6,33,52,4.5,0x5B6FB8)
	_orb(-17,-16,16.5,15.0,0x5B6FB8)
	_rect(-17,17,32,22,4.0,0xFFAE7A)
	_rect(-17,24,32,12,3.0,0xFFE29A)
	_poly([-24,33,-10,33,-6,23,-20,23],0xF5D29A,0.12)
	_star(-10,-18,4.6,GOLD)
	_dot(-22,-23,1.5,1.5,MILK,0.9)
	_poly([-33,-24,-18,-19,-18,28,-33,33],TEAL,0.08)
	_poly([-30,-16,-21,-13,-21,18,-30,21],MINT,0.08,0.72)
	_orb(-21.5,6.5,2.7,2.7,GOLD)
	_dot(-22.2,5.8,0.9,0.9,WHITE,0.88)
	_heart(-5,-34,0.56,PINK)
	var old := _local
	_local = old * Transform2D(0.16, Vector2(18, 12))
	_rect(0,23,19,13,5.2,RED)
	_rect(0,17,21,5.5,2.6,MILK)
	_orb(0,5,14.5,13.8,0xFFD9AE)
	_orb(-9.5,-12,4.1,10.8,0xFFE0BA,-0.22)
	_orb(-2.5,-16,4.2,12.2,0xFFE3BE,-0.06)
	_orb(5.2,-14.5,4.0,11.4,0xFFE0BA,0.10)
	_orb(11.8,-9.5,3.6,9.2,0xFFD9AE,0.28)
	_orb(-14.2,3.5,4.3,9.2,0xFFE0BA,-0.78)
	_orb(0,5.5,13.5,12.2,0xFFE0BA)
	_arc(-5.5,6.5,0.0,10.5,5.5,6.5,1.7,0xE29E70,0.72)
	_glint(-5,-2,0.78)
	_local = old

func _compose(key: String) -> void:
	match key:
		"bunny", "bear":
			_pal(key == "bunny")
		"_blink":
			for x in [-11,11]:
				_arc(x-3.5,-9,x,-6,x+3.5,-9,1.85,DARK)
		"_eyes":
			_eye(-11,-9)
			_eye(11,-9)
		"_radio":
			_dot(24,-8,1.1,3.4,WHITE,0.85)
			_dot(13,10,2,1.5,WHITE,0.94)
		"_train":
			_dot(39,2,4,5,0xFFF7BF,0.9)
		"_house":
			for x in [-22,-14]:
				for y in [5.5,14.5]:
					_rect(x,y,5.9,6.2,1.7,0xFFE08C)
		"_bye": _bye()
		"_bye_wave":
			_arc(32,-24,41,-16,39,-4,3.4,GOLD)
			_arc(26,-28,34,-22,33,-13,2.8,RED)
			_arc(-1,-24,-4,-17,-1,-10,2.6,GOLD)
		"radio": _radio()
		"basket": _basket()
		"door": _door()
		"crate": _crate()
		"tray": _tray()
		"box": _box()
		"train": _train()
		"cloud": _cloud()
		"leaf": _leaf()
		"tent": _tent()
		"tub": _tub()
		"stage": _stage()
		"house": _house()
		_: _vocab(key)

func _vocab(key: String) -> void:
	match key:
		"xray": _xray()
		"queen": _queen()
		"violin": _violin()
		"umbrella": _umbrella()
		"yoyo": _yoyo()
		"zebra", "dog", "cat", "rabbit", "frog", "cow", "lion": _pet(key)
		"bird": _bird()
		"fish": _fish()
		"apple", "banana", "pear", "orange", "strawberry", "grapes": _fruit(key)
		"ball", "kite", "teddy", "doll", "car", "drum": _toy(key)
		"milk", "water", "juice", "bread", "egg", "cake", "icecream": _food(key)
		"hat", "shirt", "coat", "shoes", "socks", "scarf": _clothes(key)
		"tree", "flower", "bee", "butterfly", "snail", "sun", "shell": _garden(key)
		"bus", "truck", "boat", "plane", "rocket": _ride(key)
		_: push_error("未定义：" + key)

func _xray() -> void:
	_rect(0,0,74,92,7,0x42536F)
	_rect(0,-2,70,86,6,0xAECBE6)
	_rect(0,-2,63,79,4,0x223757)
	_rect(0,-4,58,71,3,0x295079)
	# 透光底片上的指骨、掌骨和两条前臂骨。
	for pass_id in 2:
		var halo := pass_id == 0
		var tint := 0x4EBFDC if halo else 0xDAFAFF
		var width := 6.1 if halo else 3.6
		for finger in [[-24,-9,-10,13],[-16,-27,-6,11],[-4,-34,-2,10],[8,-31,3,11],[19,-23,8,12]]:
			var a := Vector2(finger[0],finger[1])
			var b := Vector2(finger[2],finger[3])
			for pair in [[0.0,0.19],[0.31,0.50],[0.64,1.0]]:
				var p := a.lerp(b,pair[0])
				var q := a.lerp(b,pair[1])
				_line(p.x,p.y,q.x,q.y,width,tint,0.54 if halo else 0.94)
		for x in [-6,2]:
			_line(x,19,x+1,29,width+1.2,tint)
		for x in [-9,-3,3,8]:
			_dot(x,15.2,2.0,1.55,tint)
	_line(-20,40,-7,40,2.4,MILK)
	_orb(24,39,2.7,2.7,TEAL)

func _queen() -> void:
	_orb(0,37,30,8.8,0xBA6E2D)
	_orb(0,34,30,8,GOLD)
	_orb(0,32,25,5.8,0xFFE48F)
	_poly([-25,31,-12,15,-8,-5,8,-5,12,15,25,31,0,36],HONEY,0.27)
	_poly([-13,31,-6,5,6,5,13,31,0,33],RED,0.18)
	_line(-12,29,-5,8,1.85,MILK)
	_line(12,29,5,8,1.85,MILK)
	for x in [-1,1]:
		_orb(x*16,3,6.3,11.4,HONEY,-x*0.38)
		_orb(x*19,10,4.0,4.1,0xFFE3BC)
	_orb(0,-9,20,19.5,0xC97D35)
	for x in [-18,18]:
		_orb(x,-3,7.6,11.9,0xC97D35)
		_orb(x,1,3.7,4.2,MILK)
	_orb(0,-8,16.5,15.2,0xFFE0B1)
	_orb(-7,-20,11.8,5.3,0xC97D35,-0.4)
	_orb(8,-20,10.7,5.4,0xC97D35,0.38)
	for x in [-1,1]:
		_eye(x*6,-8,0.69)
		_dot(x*10,-3,2.6,1.3,PINK)
	_arc(-3,-1,0,3,3,-1,1.6,BROWN)
	_poly([-16,-23,-21,-40,-10,-33,0,-45,10,-33,21,-40,16,-23],HONEY,0.12)
	_rect(0,-23,35,6,2.6,GOLD)
	for x in [-20,0,20]:
		_orb(x,-44 if x==0 else -39,3.5,3.5,GOLD)
	_orb(0,-30,4,5,RED)
	_orb(0,8,8,4.2,MILK)
	_heart(0,9,0.52,TEAL)

func _violin() -> void:
	_local = Transform2D(0.48, Vector2(-4,0))
	# 琴身上下两腔、腮托、双 f 孔、弦轴与弓。
	for x in [-1,1]:
		_orb(x*5.3,-35,3.4,2.7,BROWN)
		_orb(x*5.3,-40,3.4,2.7,BROWN)
	_rect(0,-21,7.1,42,3.5,BROWN)
	_orb(0,-44,5.4,5.2,WOOD)
	_orb(0,-44,2.9,2.6,0x99582C)
	for d in [1.8,0.0]:
		var body := 0xBB552A if d>0 else 0xF19739
		_orb(0,4+d,16,14.5,body)
		_rect(0,15+d,23,26,8,body)
		_orb(0,28+d,20,16.8,body)
	_rect(0,-12,8,42,2.2,DARK)
	_poly([-6,41,-8,24,8,24,6,41],DARK,0.23)
	_rect(0,19,16,3.9,1.4,MILK)
	for x in [-2.5,0,2.5]:
		_line(x,-31,x,33,0.78,0xFFF1CF)
	for x in [-1,1]:
		_arc(x*11,6,x*7,6,x*8,14,1.65,BROWN)
		_arc(x*8,14,x*10,22,x*12,21,1.65,BROWN)
		_dot(x*11,6,1.5,1.3,DARK)
		_dot(x*12,21,1.5,1.3,DARK)
	_glint(-10,26,0.8)
	_local = Transform2D(-0.25,Vector2(27,0))
	_arc(0,-35,-6,-3,-1,37,2.4,0x965B3F)
	_line(1,-35,2,33,1.6,0xFFF5CF)
	_rect(0,29,6.4,12.3,1.7,DARK)
	_local = Transform2D.IDENTITY

func _umbrella() -> void:
	_line(0,-43,0,35,4.2,0x746098)
	_arc(0,34,1,45,11,45,5.6,HONEY)
	_arc(11,45,22,45,21,34,5.6,HONEY)
	_line(0,22,0,34,5.6,HONEY)
	_line(-0.9,23,-0.9,35,1.3,0xFFE5A6)
	_poly([-46,1,-42,-15,-31,-27,-18,-34,0,-38,18,-34,31,-27,42,-15,46,1,
			32,-5,21,1,11,-6,0,1,-11,-6,-21,1,-32,-5],0xFA6967,0.23)
	for x in [-1,1]:
		_poly([0,-37,x*11,-34,x*21,-25,x*27,-14,x*21,1,x*11,-6,0,1],0xFFD360,0.16)
		_arc(0,-37,x*25,-29,x*21,1,1.7,0xE78949)
		_arc(x*21,1,x*33,-9,x*46,1,2.1,0xCA4844)
		_arc(0,1,x*10,-10,x*21,1,2.1,0xCE7933)
		for k in [21,46]:
			_orb(x*k,1,2.2,2.2,HONEY)
	_line(0,-35,0,0,1.6,0xEB9450)
	_orb(0,0,2.6,2.6,HONEY)
	_orb(0,-40,3.6,4.4,RED)
	_glint(-23,-25,1.28)

func _yoyo() -> void:
	_arc(-6,0,-48,-14,-31,-32,2.9,BLUE)
	_arc(-31,-32,-20,-45,0,-37,2.9,BLUE)
	_arc(0,-37,24,-28,32,-36,2.9,BLUE)
	_arc(32,-36,43,-48,26,-46,2.9,BLUE)
	_arc(26,-46,17,-43,24,-36,2.9,BLUE)
	_orb(4,10,35,32,0xC93E47,-0.26)
	_orb(0,13,33,30,0x704F85,-0.26)
	_orb(-5,16,35,30,RED,-0.26)
	_orb(-5,16,28.6,24,GOLD,-0.26)
	_orb(-5,16,22.6,19,TEAL,-0.26)
	_star(-5,16,16,MILK)
	_glint(-20,-2,1.0)

func _pet(key: String) -> void:
	var animal_color := {"dog":0xFBBE79, "cat":0xF6A55C, "rabbit":0xFFF7E3, "cow":MILK,
			"zebra":0xF4F4EB, "frog":GRASS, "lion":GOLD}
	var fur: int = animal_color[key]
	# 耳朵、鬃毛、斑纹和口鼻是幼儿区分动物的关键轮廓。
	if key == "lion":
		_orb(0,2,42,41,0xC86632)
		for i in 12:
			var p := Vector2.from_angle(i * TAU/12) * 35
			_orb(p.x,p.y,12.6,12.8,0xDB7837 if i%2==0 else 0xE5833B)
	if key == "zebra":
		for i in range(-1,2):
			_orb(i*5,-32,6.4,11.7,DARK,i*0.26)
	for s in [-1,1]:
		match key:
			"dog":
				_orb(s*30,0,13.8,27.6,0xA05F3E,s*0.32)
				_dot(s*34,6,7.8,16,0x804731,0.67,s*0.3)
			"rabbit":
				_orb(s*15,-21,10.4,25,fur,s*0.24)
				_orb(s*15,-22,5.5,17.3,PINK,s*0.24)
			"cat":
				_poly([s*32,0,s*35,-37,s*6,-24],fur,0.15)
				_poly([s*28,-10,s*30,-29,s*13,-20],0xED8175,0.17)
			"cow":
				_poly([s*13,-19,s*14,-30,s*27,-40,s*24,-21],HONEY,0.27)
				_orb(s*33,-14,13.2,8.7,DARK,s*0.35)
				_dot(s*36,-13,7.9,4.4,PINK,0.9,s*0.35)
			"zebra":
				_orb(s*24,-24,9.4,16.7,DARK,s*0.45)
				_orb(s*24,-24,6.5,12.6,MILK,s*0.45)
				_dot(s*24,-24,4.3,9,0xFEA0A3,1.0,s*0.45)
			"lion":
				_orb(s*23,-20,9.4,10,fur)
				_dot(s*23,-20,6.3,6,WOOD)
	var cy := 13.0 if key=="rabbit" else 3.0
	_orb(0,cy,39.0 if key=="frog" else 32.2,29.4,fur)
	if key=="frog":
		_orb(0,16,31,16,0xD6E997)
		for s in [-1,1]:
			_orb(s*18,-16,15.9,16.9,GRASS)
			_orb(s*18,-17,11.1,11.7,MILK)
			_eye(s*18,-17,1.78)
			_dot(s*27,3,5.0,3.2,PINK)
		_arc(-15,9,0,23,15,9,3,DARK)
		_glint(-7,-9,0.8)
		return
	if key=="cow" or key=="dog":
		_orb(-13,-4,12.4,14.6,DARK if key=="cow" else 0xAA6942,0.32)
		_orb(-13,-3,8.3,9.8,MILK)
	if key=="cat" or key=="zebra":
		var stripe := DARK if key=="zebra" else 0xCE652F
		for i in range(-1,2):
			_poly([i*9-4,-23+abs(i)*1.5,i*9+4,-23+abs(i)*1.5,i*7,-9-abs(i)*3.4],stripe,0.2)
		for s in [-1,1]:
			for i in 2:
				_poly([s*30,-4+i*10,s*31,3+i*10,s*18,3+i*7],stripe,0.22)
	if key=="cow" or key=="zebra":
		var muzzle := 0xFB9E9F if key=="cow" else 0x5E4A4B
		_orb(0,21,24.5,16.3,muzzle)
		for s in [-1,1]:
			_dot(s*8,17,3.1,4.5,DARK,0.87,-s*0.32)
		_arc(-7,26,0,31,7,26,2.0,DARK if key=="cow" else MILK)
	else:
		if key == "dog":
			_orb(0,18,7,11,PINK)
			_line(0,18,0,23,1.4,0xDA6369)
		for s in [-1,1]:
			_orb(s*6,cy+9,9.6,7.9,MILK)
			_arc(0,cy+8,s*4,cy+16,s*9,cy+10,1.8,BROWN)
			_dot(s*20,cy+5,4.3,2.7,PINK,0.85)
			if key=="cat":
				for j in range(-1,2):
					_line(s*20,cy+9+j*3,s*42,cy+10+j*8,1.6,BROWN)
		_orb(0,cy+4,5.2,3.6,0xEF7A84 if key=="rabbit" or key=="cat" else DARK)
		_dot(-1.2,cy+3,1.6,0.8,WHITE,0.82)
	for s in [-1,1]:
		_eye(s*12,cy-5,1.31)
	_glint(-8,cy-17,0.66)

func _fish() -> void:
	_poly([-19,0,-45,-25,-43,-5,-46,23],0xE77835,0.23)
	for i in range(-1,2):
		_line(-27,0,-40,i*11,1.72,0xFFD159)
	_poly([-11,-19,7,-35,22,-16],0xE87835,0.28)
	_poly([-14,18,4,33,17,15],0xE87835,0.28)
	_orb(7,0,37,25,0xFF9543)
	_orb(10,9,30,14,0xFFCE78)
	_arc(10,-22,0,0,10,21,6.7,MILK)
	_arc(-10,-20,-18,0,-10,19,5.8,MILK)
	_orb(-6,6,12.6,7.5,0xF2883C,-0.49)
	_arc(-12,8,-5,4,2,4,1.8,HONEY)
	_eye(26,-5,1.58)
	_dot(21,5,5.0,2.8,PINK)
	_arc(30,6,35,12,40,7,1.9,BROWN)
	_glint(16,-17)

func _bird() -> void:
	_poly([-14,14,-46,1,-31,22,-42,23,-18,29],BLUE,0.25)
	for x in [-9,13]:
		_line(x,26,x,39,3.7,HONEY)
		_line(x-4,39,x+7,39,3.5,0xEC9437)
	_orb(-2,6,31.5,27.7,SEA)
	_orb(7,14,21.7,17.8,MILK)
	_orb(10,-13,24.8,23.5,SKY)
	_orb(1,-32,4.4,10.3,SKY,-0.67)
	_orb(10,-32,4.3,9.7,SKY,0.2)
	_poly([31,-15,47,-6,31,0],HONEY,0.17)
	_line(33,-6,43,-6,1.4,0xAD693E)
	_eye(18,-14,1.51)
	_dot(13,-4,5.1,3.2,PINK)
	_orb(-17,8,19.1,12.1,0x3389CD,-0.43)
	_arc(-26,10,-20,13,-7,4,2.3,SKY)
	_arc(-20,14,-14,16,-5,9,1.5,SKY)
	_glint(-2,-26,0.88)

func _sprig(x: float,y: float) -> void:
	_arc(x,y+7,x-1,y-5,x+8,y-12,4.4,0x895134)
	_orb(x-10,y-6,12.6,6.9,0x63B954,0.43)
	_arc(x-18,y-9,x-11,y-7,x-1,y-1,1.1,0xB4DE77)

func _fruit(key: String) -> void:
	match key:
		"apple":
			_orb(-12,4,24,31,0xE64D39,-0.14)
			_orb(12,4,24,31,0xE64D39,0.14)
			_orb(0,8,32.4,24.5,0xF44F3C)
			_dot(-11,-3,21.5,20.5,0xFB5B51,0.95)
			_dot(10,-4,21,20,0xFB5B51,0.95)
			_arc(-8,-18,-2,-14,8,-18,3,0xCA4734)
			_sprig(1,-23)
			_glint(-19,-12,1.53)
			_dot(-25,-5,1.5,2.9,WHITE,0.48,0.3)
		"banana":
			_poly([-45,-22,-36,-23,-26,-10,-10,-2,6,-3,18,-9,27,-24,29,-35,39,-34,44,-19,41,0,32,18,17,30,-6,33,-24,26,-36,11,-42,-6],0xF1A122,0.35)
			_poly([-44,-22,-36,-23,-24,-9,-5,0,12,-3,28,-25,31,-33,38,-32,39,-19,34,-4,24,10,5,18,-19,17,-35,7],GOLD,0.29)
			_arc(-31,7,-2,39,29,6,3.4,0xFFDD5D)
			_arc(-18,2,2,14,23,-5,3.3,0xFFF0A2)
			_rect(35,-35,11,11,3,0xABB049,0.14)
			_rect(35,-39,11,4,1.4,BROWN,0.14)
			_rect(-41,-21,9.8,6,2.2,WOOD,-0.32)
		"strawberry":
			_poly([0,44,-17,33,-31,13,-36,-7,-31,-24,-15,-31,14,-31,31,-24,36,-7,30,13,16,33],0xF34B51,0.35)
			_orb(0,-3,32,24.5,0xFA5759)
			_poly([-25,-21,-9,-28,-16,-40,-1,-32,13,-41,10,-29,28,-23,10,-20,3,-10,-7,-21],0x58AE49,0.16)
			_arc(0,-30,4,-37,9,-42,4.3,0x5F9F33)
			for row in 4:
				var count := 5-row
				for i in count:
					var x := (i - (count - 1)*0.5) * 11
					var y := -6 + row * 11 - absf(x)*0.12
					_dot(x,y,2.1,3.5,0xC83244,0.72,x*0.014)
					_dot(x,y-0.4,1.45,2.47,0xFFDA87,1.0,x*0.014)
			_glint(-18,-15,1.1)
		"orange":
			_orb(0,5,36.5,35,0xFF9228)
			_sprig(0,-29)
			_glint(-16,-17,1.42)
			for i in 13:
				var x := (i%4)*6.2 + 1.5
				var y := 10 + (i>>2)*6.2 - x*0.2 + (i%2)*2.5
				_dot(x,y,1.4,1.4,0xD0731E,0.58)
				_dot(x+1,y+1,0.88,0.83,GOLD,0.7)
		"pear":
			_poly([-31,7,-17,-12,-10,-28,2,-30,13,-23,17,-10,30,8,27,31,-28,31],0x9DBF42,0.3)
			_orb(0,13,31.5,25.7,0xBAD154)
			_orb(0,-10,17.7,20.8,0xBAD154)
			_dot(0,2,17.2,18,0xC5D961)
			_sprig(1,-29)
			_glint(-16,6,1.28)
			for p in [[12,17],[16,23],[9,25],[20,13],[21,20]]:
				_dot(p[0],p[1],1.3,1.5,0x869B38)
		"grapes":
			_sprig(2,-30)
			for row in 4:
				var count := row+1
				for i in count:
					var x := (i-(count-1)*0.5)*17.7
					var y := 34 - row*16.7 - absf(x)*0.15
					_orb(x,y,11.7,12.0,0x9156B4 if (row+i)%2==0 else 0xAC71D4)
					_dot(x-3.2,y-5,3.1,1.55,WHITE,0.74,-0.32)

func _toy(key: String) -> void:
	match key:
		"ball":
			_orb(0,0,39,39,MILK)
			# 沙滩球的拼片沿球面汇聚到气阀，红黄蓝使小尺寸仍容易辨认。
			_poly([-29,-25,-20,-33,-9,-37,5,-38,21,-32,7,-32,-9,-27,-15,-19,-27,-21],0xF05248,0.23)
			_poly([-16,-20,-2,-29,14,-30,23,-30,34,-17,38,-3,30,-10,10,-14,-7,-13],GOLD,0.23)
			_poly([-9,-14,20,-9,35,-1,38,3,33,18,20,32,10,35,11,23,5,7],SEA,0.22)
			_poly([-11,-11,-1,9,4,23,4,38,-12,36,-27,27,-20,15,-18,3],RED,0.22)
			_poly([-21,-11,-24,6,-30,22,-36,12,-38,0,-34,-14],TEAL,0.26)
			_orb(-15,-17,9.1,7.1,MILK,-0.39)
			_glint(1,-25,1.24)
			_dot(10,-26,1.9,1.9,WHITE,0.82)
		"kite":
			_arc(-1,13,-35,30,-3,35,2.1,BLUE)
			_arc(-3,35,25,37,18,46,2.1,BLUE)
			for v in [[-13,27,RED], [9,38,TEAL]]:
				var px := float(v[0])
				var py := float(v[1])
				_poly([px,py,px-7,py-5,px-6,py+4],v[2],0.13)
				_poly([px,py,px+6,py-4,px+7,py+4],v[2],0.13)
				_dot(px,py,2.1,2.1,GOLD)
			_local = Transform2D(0.2,Vector2(1,-9))
			_poly([0,-37,34,-10,0,33,-34,-10],0xCE6640,0.045)
			_poly([0,-35,32,-10,0,-10],RED,0.05)
			_poly([0,-35,-32,-10,0,-10],GOLD,0.05)
			_poly([32,-10,0,-10,0,30],SKY,0.05)
			_poly([-32,-10,0,-10,0,30],TEAL,0.05)
			_line(0,-35,0,31,1.8,MILK)
			_line(-32,-10,32,-10,1.8,MILK)
			_orb(0,-10,5,5,HONEY)
			_star(-11,0,5.2,MILK)
			_local = Transform2D.IDENTITY
		"teddy":
			# 低饱和绒毛、扣眼和补丁，与互动角色小熊区分开。
			var fur := 0xD98B50
			for s in [-1,1]:
				_orb(s*19,-33,11,11,fur)
				_orb(s*19,-33,6.4,6.4,0xA45034)
				_orb(s*21,12,8.7,15.5,fur,-s*0.78)
			_orb(0,17,23,23,fur)
			_orb(0,19,16,15,0xFFDDAB)
			for s in [-1,1]:
				_orb(s*19,31,12,13.8,fur,-s*0.26)
				_orb(s*19,33,7.2,9.4,0xF9C486,-s*0.26)
				_line(s*19-2,32,s*19+2,35,1.4,BROWN)
				_line(s*19+2,32,s*19-2,35,1.4,BROWN)
			_orb(0,-17,26.8,21.5,fur)
			_orb(0,-10,13.5,10.5,0xFFE0AD)
			for x in [-11,11]:
				_eye(x,-20,1.13)
				_dot(x*1.55,-12,3.8,2.1,PINK)
			_orb(0,-13,4.6,3.4,BROWN)
			_dot(-1.5,-14.2,1.3,0.75,MILK)
			_arc(-4,-9,0,-5,4,-9,1.55,BROWN)
			for x in [-6,6]:
				_orb(x,6,7.5,5.4,RED,0.1*x)
			_orb(0,6,4.1,4.4,0xC73D47)
			_rect(0,21,10.5,10.5,2.2,SKY,-0.17)
			_line(-3,19,2.5,23,1.5,BLUE)
			_line(-1.5,24,2,18,1.5,BLUE)
		"doll":
			for s in [-1,1]:
				_orb(s*21,-17,10.6,15.3,0xAC593E,s*0.3)
				_orb(s*23,-26,6.5,5.7,RED)
				_orb(s*25,3,5.7,14,0xFFD4AE,s*0.87)
				_rect(s*9,30,9.4,22,4.1,MILK)
				_orb(s*11,40,9.3,5.4,RED)
			_orb(0,25,23,6.4,MILK)
			_poly([-10,-4,-22,11,-28,3,-17,-7,17,-7,28,3,22,11,10,-4,25,24,0,29,-25,24],0xF06484,0.19)
			_orb(0,-18,23,23.2,0xBB6644)
			_orb(0,-14,19.4,17,0xFFDAAF)
			_orb(-9,-28,13.9,6.4,0xAB533A,-0.41)
			_orb(11,-28,11.9,6.1,0xAB533A,0.57)
			for x in [-8,8]:
				_eye(x,-15,0.98)
				_dot(x*1.6,-9,3.7,2,PINK)
				_orb(x*0.7,3,6.9,4.7,MILK)
			_arc(-4,-8,0,-4,4,-8,1.65,BROWN)
			_heart(0,15,0.89,MILK)
			_heart(11,-37,1.18,PINK)
			for x in [-16,16]:
				_dot(x,20,2.5,2.5,0xFFD4CD)
		"car":
			_poly([-40,2,-23,-20,-14,-25,7,-25,18,-20,32,0],0xE0473E,0.25)
			_rect(0,9,88,32,12,RED)
			_poly([-29,-2,-18,-19,-5,-19,-5,-2],0xA4E6FE,0.17)
			_poly([0,-19,12,-19,24,-2,0,-2],0xA4E6FE,0.17)
			_line(-21,-8,-14,-16,2.4,WHITE)
			_line(5,-9,10,-15,2.4,WHITE)
			_line(-1,0,-1,15,1.8,0xBE4140)
			_rect(-9,5,8,2.9,1.3,0xFFE1AC)
			_rect(0,20,91,7,3.2,0xBC5146)
			_orb(38,6,6.6,6.8,GOLD)
			_rect(-40,6,8,8,2.8,0xA53946)
			_wheel(-23,21,12.6,false)
			_wheel(25,21,12.6,false)
			_star(12,9,6.8,MILK)
			_glint(29,-2,0.65)
		"drum":
			_orb(0,27,37.6,12.5,0xA94C40)
			_rect(0,9,74,38,4.2,RED)
			_orb(0,24,36.6,11.0,RED)
			for i in 6:
				var x := -34.0 + i*11.3
				var y := 3.0 if i%2==0 else 29.0
				var xx := x+11.3
				var yy := 29.0 if i%2==0 else 3.0
				_line(x,y-absf(x)*0.1,xx,yy-absf(xx)*0.1,2.7,0xFFE89B)
				_orb(x,y-absf(x)*0.1,2.9,2.9,HONEY)
			_arc(-36,26,0,41,36,26,5.0,BLUE)
			_orb(0,-8,39,14,BLUE)
			_orb(0,-10,39,13.3,SKY)
			_orb(0,-11,34.6,10.5,MILK)
			_line(-37,-36,8,-10,3.3,WOOD)
			_line(37,-37,-9,-14,3.3,WOOD)
			_orb(8,-10,5.5,5.5,HONEY)
			_orb(-9,-14,5.5,5.5,HONEY)

func _food(key: String) -> void:
	match key:
		"milk":
			# 蓝色玻璃牛奶瓶，中央用奶牛纹牛头作图形标记，避免依赖字母。
			_poly([-26,36,-26,-7,-14,-23,-14,-35,14,-35,14,-23,26,-7,26,36,21,42,-21,42],0x94CEDE,0.22)
			_poly([-23,35,-23,-6,-13,-19,13,-19,23,-6,23,35,19,39,-19,39],0xFFFDF1,0.21)
			_rect(0,-36,35,11,3.6,BLUE)
			_rect(0,-38,35,7,2.8,SKY)
			for x in [-12,-6,0,6,12]:
				_line(x,-40,x,-36,1.7,MILK,0.7)
			_line(-20,-2,-20,28,2.6,WHITE,0.74)
			_orb(0,12,19.3,19.4,0x68BFE9)
			_local = Transform2D(0,Vector2.ONE*0.35,0,Vector2(0,12))
			_pet("cow")
			_local = Transform2D.IDENTITY
			_glint(-8,-27,0.81)
		"water":
			_poly([0,-46,8,-30,29,0,32,12,29,25,20,37,9,42,-9,42,-20,37,-29,25,-32,12,-29,0,-8,-30],0x2A9DDC,0.32)
			_orb(0,12,30.8,28.9,0x57C4EF)
			_poly([0,-41,18,-12,25,1,0,-3,-25,3,-17,-12],0x75D6FA,0.29)
			_arc(-20,13,-23,3,-13,-8,4.6,WHITE,0.75)
			_dot(-9,-13,2.8,2.8,WHITE,0.78)
			_arc(-9,32,8,39,21,22,3.2,0xB7EBFE,0.85)
			_orb(11,10,5.8,5.8,0xAEE7FA)
			_orb(14,21,3.2,3.2,0xAEECFD)
		"juice":
			_line(7,-17,14,-40,4.1,TEAL)
			_line(14,-40,30,-44,4.1,TEAL)
			_rect(0,6,54,69,6.4,0xE37B34)
			_rect(-4,7,47,65,5.5,0xFFB432)
			_poly([18,-24,27,-22,27,35,18,40],0xF28A23,0.12)
			_line(-22,-17,-22,31,2.6,0xFFE993)
			_rect(0,-25,55,7,3.1,0xFFD668)
			_rect(0,37,54,7,3.1,0xFFDF77)
			_orb(-3,10,19,19,MILK)
			_orb(-3,10,15.7,15.7,0xFF8717)
			for i in 8:
				var v := Vector2.from_angle(i*TAU/8)*15
				_line(-3,10,-3+v.x,10+v.y,1.5,MILK)
			_orb(-3,10,3.5,3.5,MILK)
			_orb(4,-9,8.7,4.5,GRASS,-0.48)
			_line(-3,-5,7,-10,1.3,0xD7F294)
		"bread":
			# 切片吐司，金色外皮包裹柔软内瓤。
			_local = Transform2D(0.1, Vector2.ZERO)
			for i in [1,0]:
				var dx := 6.8*float(i) - 3.4
				var dy := -4.3*float(i) + 2.2
				var crust := 0xA65629 if i == 1 else 0xED973F
				_rect(dx,dy+11,61,50,8,crust)
				_orb(dx,dy-16,36.5,20.5,crust)
				if i==0:
					_rect(dx,dy+10,52,42,6,0xFFDD90)
					_orb(dx,dy-16,31.5,16.5,0xFFDD90)
					_dot(dx,dy-4,24.4,16.3,0xFFE9AD)
					for v in [[-18,-13,2.2], [-6,-22,2.6], [12,-18,1.6], [-8,5,1.7],[17,3,1.4],[8,22,2.1],[-16,21,1.9],[14,17,1.4]]:
						_dot(dx+v[0],dy+v[1],v[2],v[2],0xDD8D4B,0.65)
			_local = Transform2D.IDENTITY
		"egg":
			_poly([-41,5,-36,-13,-20,-19,-10,-32,14,-31,26,-15,43,-3,42,18,23,28,4,29,-11,35,-28,31,-37,18],0xDBA562,0.37)
			_poly([-41,2,-36,-16,-20,-22,-10,-35,14,-34,26,-18,43,-6,42,15,23,25,4,26,-11,32,-28,28,-37,15],0xFFFBE5,0.37)
			_orb(1,0,21,19,0xFFA724)
			_dot(0,-3,17.5,13.5,0xFFCD3A)
			_glint(-7,-10,1.32)
			_dot(-11,-3,1.6,2.2,WHITE,0.57)
		"cake":
			_poly([-40,1,1,-20,39,-7,39,23,-40,35],0xD9854A,0.09)
			_poly([-40,0,39,-10,39,17,-40,30],0xFFCF7D,0.09)
			_poly([-40,10,39,-1,39,9,-40,20],0xFFF1D2,0.09)
			for i in 5:
				_orb(-31+i*15,14.4-i*2.1,4.8,3.3,RED,-0.08)
			_poly([-43,2,16,-24,32,-19,43,-11,40,-4,-40,6],0xFF9AA8,0.17)
			_poly([-43,-2,16,-28,32,-23,43,-15,40,-8,-40,2],0xFFF4DC,0.17)
			for i in 4:
				_orb(15+i*6,-25+3*i,6.3,5.4,MILK)
			_orb(4,-22,13,13.9,0xE54141)
			_arc(4,-34,5,-44,14,-45,2.9,0x7A9B45)
			_glint(-1,-28,0.89)
		"icecream":
			_poly([-21,-4,21,-4,2,45,-2,45],0xE8A055,0.09)
			for i in 4:
				var x := 17.2-i*3.3
				var y := 3+i*8.1
				_line(-x,y,x*0.6,y+x*0.8,1.7,0xFFC775)
				_line(x,y,-x*0.6,y+x*0.8,1.7,0xBD733A)
			_rect(0,-2,46,9,4,0xF1B768)
			_orb(0,-19,24.9,24.8,0xFF99B0)
			_orb(-13,-8,14.2,10.3,PINK)
			_orb(12,-8,14,9.4,PINK)
			_orb(1,-5,7.6,10,PINK)
			for v in [[-15,-17,TEAL],[7,-11,GOLD],[13,-26,RED],[-4,-25,WHITE],[3,-35,SEA],[-6,-10,PLUM]]:
				_rect(v[0],v[1],6.3,2.6,1.1,v[2],0.07*v[0])
			_glint(-12,-31,1.23)

# 正面服饰同时用于换装，鞋和袜子是独立一只，由穿衣逻辑分别放到两只脚。
func _clothes(key: String) -> void:
	match key:
		"hat":
			_orb(0,15,46,14.7,0xE3A045)
			_orb(0,12,46,14.7,GOLD)
			_orb(0,-5,30,28.6,0xFFDA6D)
			_arc(-28,1,0,10,28,1,9,0xDE6659)
			_arc(-27,1,0,8,27,1,5.9,RED)
			_arc(-37,15,0,31,37,15,1.5,0xBF7441,0.7)
			_petal(21,5,10.3,MILK)
			_glint(-14,-24,1.18)
		"shirt":
			_poly([-13,-34,-28,-30,-45,-11,-30,4,-23,-2,-23,31,23,31,23,-2,30,4,45,-11,28,-30,13,-34,0,-25],0x3EABD9,0.12)
			_line(-22,27,22,27,3.3,0x9EE7FC)
			for s in [-1,1]:
				_line(s*41,-9,s*30,1,3.2,0xAEE7FB)
			_arc(-12,-31,0,-14,12,-31,5.1,0xD6F5FF)
			_star(0,4,15,HONEY)
			_star(0,4,8,GOLD)
			_glint(-20,-26,0.77)
		"coat":
			for s in [-1,1]:
				_rect(s*31,-4,18,50,8.6,0xE14E44,-s*0.39)
				_rect(s*39,15,17.6,9.2,4.1,MILK,-s*0.39)
			_rect(0,1,52,65,9.8,RED)
			for s in [-1,1]:
				_rect(s*10,-28,23,13.4,6.5,0xFFF2CC,-s*0.45)
				_rect(s*14,17,15,12.7,3.2,0xDC4941,-s*0.14)
				_rect(s*14,13,15.8,4.2,2.1,0xFFE1B0,-s*0.14)
			_line(0,-18,0,31,2.4,0xB53F3B)
			for y in [-11,2,15,26]:
				_orb(0,y,3.4,3.4,GOLD)
				_dot(-0.8,y-0.9,1.1,0.8,WHITE)
		"shoes":
			_rect(-9,-9,48,43,12.8,0xE24640)
			_rect(-6,-27,43,12.4,5.3,0xC5443F)
			_orb(-7,-28,18,4.7,0x773842)
			_poly([-33,-13,-7,-24,12,-22,27,-5,38,0,41,22,-32,23],RED,0.22)
			_orb(24,12,18.7,13.8,0xFFF1D5)
			_rect(4,25,81,13,6.4,0xE1B879)
			_rect(4,22,81,11,5.1,MILK)
			_line(-30,25,38,25,1.7,0xCFA472)
			for i in 3:
				_line(-4+5*i,-12+i*6,9+6*i,-18+i*6,3.6,MILK)
			_star(-19,4,8.8,GOLD)
		"socks":
			_rect(-11,-8,39,68,12,0x53BCD2)
			_rect(3,22,68,35,16.7,TEAL,-0.18)
			_orb(25,18,14,16.4,0xFFD65F)
			_orb(-20,28,11.7,12.3,0xFFD65F)
			for y in [-20,-12]:
				_rect(-11,y,39.3,5.8,2.7,MILK)
			_rect(-11,-36,44,16,5.5,MILK)
			for i in 6:
				_line(-26+i*6,-40,-26+i*6,-32,1.9,0xDEC689)
			_heart(-9,4,0.93,PINK)
		"scarf":
			_rect(17,9,23,48,6.2,0xCE4357,-0.29)
			for i in 5:
				_line(15+i*4.5,28-i,18+i*4.5,37-i,2.4,RED)
			for i in 2:
				_rect(20+i*2,17+i*7,23.5,5.5,2.4,MILK,-0.29)
			_rect(0,-13,89,28,13.5,RED)
			_arc(-38,-7,0,2,38,-7,4.3,0xD84A4F)
			for x in [-28,-16,10,22,34]:
				_rect(x,-14,5.8,22,2.8,HONEY,0.21)
			_rect(-1,-11,22,30,8.5,0xEC5960,-0.14)
			_heart(-1,-11,0.83,MILK)

func _petal(x: float, y: float, radius: float, color: int) -> void:
	for i in 6:
		var v := Vector2.UP.rotated(i * TAU / 6.0) * radius * 0.6
		_orb(x+v.x,y+v.y,radius*0.335,radius*0.435,color,i * TAU / 6.0)
	_orb(x,y,radius*0.4,radius*0.4,HONEY)
	_dot(x-radius*0.12,y-radius*0.14,radius*0.13,radius*0.09,WHITE,0.83)

func _garden(key: String) -> void:
	match key:
		"tree":
			_poly([-15,43,-6,24,-8,-7,8,-7,6,24,16,43],0x985634,0.22)
			_line(-2,25,-20,5,5.8,WOOD)
			_line(2,19,18,4,5.6,WOOD)
			_arc(-2,17,-5,28,-5,37,2.6,0xEFA96A)
			for v in [[-20,-6,20,20,0x57AD48],[18,-8,21,21,0x41994E],[0,-22,24,23,0x7ECC57],
					[0,-6,19,19,0x7CCB52],[-22,-13,16,15,0x8ED35A],[19,-15,14,13,0x76C54E]]:
				_orb(v[0],v[1],v[2],v[3],v[4])
			for v in [[-22,-10],[1,-27],[21,-7],[-3,-2]]:
				_orb(v[0],v[1],4.6,4.9,RED)
				_dot(v[0]-1.1,v[1]-1.9,1.2,1.1,WHITE)
				_orb(v[0]+1.8,v[1]-4.7,2.8,1.5,0x28835B,-0.45)
			_glint(-11,-35,1.39)
			for s in [-1,1]:
				_orb(s*13,40,10.6,4.8,GRASS,s*0.11)
		"flower":
			_arc(-4,41,3,22,0,-12,5.8,0x52AB53)
			_orb(-16,22,19.6,8.8,GRASS,0.61)
			_orb(15,17,18,8.8,GRASS,-0.63)
			_arc(-1,31,-13,21,-25,17,1.9,0xC0E76D)
			_arc(0,27,13,17,24,12,1.8,0xBBE372)
			_petal(0,-18,29,0xFD7291)
			for i in 6:
				var v := Vector2.from_angle(i*TAU/6)*7.3
				_dot(v.x,-18+v.y,1.35,1.35,0xD68531)
			_glint(-13,-32,0.97)
		"bee":
			_poly([-47,4,-31,0,-30,17],DARK,0.1)
			_orb(-11,5,27,22.6,GOLD)
			_arc(-25,-12,-34,8,-24,21,7.3,0x633B33)
			_arc(-7,-14,-14,7,-6,24,7.5,0x633B33)
			_orb(-23,-17,11.2,20,0xA7E5F4,-0.64)
			_orb(-4,-20,10.8,20.2,0xC4F0FF,0.4)
			_arc(-26,-29,-28,-26,-20,-17,2.3,WHITE,0.84)
			_arc(-5,-29,-9,-23,-8,-16,2.1,WHITE,0.84)
			for i in 2:
				var x := 15+14*i
				_arc(x,-9,x-8,-27,x+2,-28,2.5,BROWN)
				_orb(x+2,-28,3.7,3.7,BROWN)
			_orb(20,6.5,22.2,21.5,0xFEBE3F)
			_eye(14,4,1.13)
			_eye(30,4,1.13)
			_dot(8,12,4.2,2.4,PINK)
			_dot(35,12,4.2,2.4,PINK)
			_arc(18,12,23,18,27,12,1.9,BROWN)
			_orb(-12,26,3,5,BROWN,0.16)
			_orb(4,26,3,5,BROWN,-0.18)
			_glint(12,-8,0.74)
		"butterfly":
			for s in [-1,1]:
				_orb(s*23,-13,17.8,29.4,0x895BCD,s*0.78)
				_orb(s*24,-14,13.6,23.8,0xF58DD2,s*0.78)
				_orb(s*18,18,17.7,19.9,0x9453B9,s*0.64)
				_orb(s*18,18,14.1,15.7,0xEA7AAA,s*0.64)
				_orb(s*25,-15,8.2,13.2,GOLD,s*0.76)
				_orb(s*19,19,9.2,9.6,SKY)
				_dot(s*19,19,4.9,5.1,MILK)
				_arc(s*4,-13,s*7,-31,s*16,-33,2.6,0x603D7C)
				_orb(s*16,-33,4.3,4.3,HONEY)
				for j in 3:
					_dot(s*(31-j*6),-27+j*5,1.8,1.7,WHITE)
			for i in 4:
				_orb(0,24-i*7,4.3+i*0.85,6.3,0x5C4687 if i%2 else PLUM)
			_orb(0,-9,11.6,11.8,0xFFE5AE)
			_eye(-4.6,-10,0.64)
			_eye(4.6,-10,0.64)
			_arc(-2.1,-5,0,-3,2.1,-5,1.05,BROWN)
		"snail":
			_orb(0,23,43,10.8,0xD0D751)
			_orb(25,7,13.6,22.7,GRASS,-0.38)
			for x in [21,38]:
				_line(x-3,-11,x,-26,4.9,0x72C054)
				_orb(x,-26,7.7,8,GRASS)
				_orb(x,-26,5.5,5.8,MILK)
				_eye(x+0.5,-26,0.94)
			_orb(29,-6,14.6,13.4,0xA2D354)
			_arc(29,-5,33,1,38,-5,1.95,BROWN)
			_dot(23,-5,3.4,2.1,PINK)
			_orb(-11,-6,29.6,28,0xD16F3C)
			_orb(-11,-7,27.4,25.8,HONEY)
			var spiral := PackedVector2Array()
			for i in 49:
				var a := i * PI / 12.0
				spiral.append(Vector2(-11,-6) + Vector2.from_angle(a)*(1.7+i*0.43))
			_stroke(spiral,3.7,0xC76836)
			_glint(-25,-23,1.01)
		"sun":
			for i in 12:
				var t := TAU*i / 12.0
				var p := Vector2.from_angle(t)*38.7
				_rect(p.x,p.y,14.7,7,3.5,0xFFA635 if i%2==0 else HONEY,t)
			_orb(0,0,29.6,29.6,0xFFBC31)
			_eye(-11,0,1.38)
			_eye(11,0,1.38)
			_arc(-6,8,0,16,6,8,2.3,BROWN)
			_dot(-19,7,4.1,2.7,PINK)
			_dot(19,7,4.1,2.7,PINK)
			_glint(-14,-18,1.22)
		"shell":
			_poly([-10,38,-38,5,-42,-12,-34,-23,-25,-24,-17,-33,-6,-34,0,-38,11,-36,20,-30,32,-25,42,-12,41,2,10,38],0xD75C64,0.22)
			var old := _local
			for i in range(-3,4):
				_local = old * Transform2D(i*0.241,Vector2(0,33))
				_orb(0,-33,9.5,35-abs(i)*1.4,0xF99885 if i%2 else 0xFFB99C)
				_arc(-2.6,-59,-6.1,-44,-2.7,-27,1.9,0xFFDAC7)
			_local = old
			_rect(0,33,27,11,4.7,0xF58979)
			_orb(0,21,10.8,10.6,MILK)
			_glint(-3.4,17,0.72)

func _glass(x: float, y: float, w: float, h: float) -> void:
	_rect(x,y,w,h,4.1,BLUE)
	_rect(x,y-0.4,w-3.5,h-3.5,3.4,SKY)
	_line(x-w*0.22,y+h*0.14,x+w*0.12,y-h*0.21,1.9,WHITE,0.8)

func _ride(key: String) -> void:
	# 陆上交通工具统一朝右，便于与车站方向和乘客上车动画配合。
	match key:
		"bus":
			_rect(0,0,89,48,9.5,0xE9772D)
			_rect(-1,-2,88,47.5,9.3,0xFFBD3B)
			_rect(-1,-24,78,6,3,0xF39933)
			for x in [-32,-14,4]:
				_glass(x,-9,15.5,20)
			_rect(28,1,23,40,3.1,BLUE)
			for x in [22.5,33.5]:
				_rect(x,-2,8.6,29,2.7,SKY)
				_line(x-2,-2,x+2,-9,1.3,WHITE,0.8)
			_line(-42,5,14,5,3.5,RED)
			_rect(-16,14,55,4.3,1.6,MILK)
			_rect(1,20,92,7.6,3.7,0xDA6534)
			_rect(-42,13,6,9,2.9,RED)
			_rect(43,11,6,8,2.6,MILK)
			_wheel(-26,22,10,false)
			_wheel(27,22,10,false)
			_star(2,12,5.9,MILK)
		"truck":
			_rect(-14,0,62,45,4.6,0x3581AD)
			_rect(-15,-3,61,44.8,4.4,SEA)
			for i in 5:
				_rect(-39+i*12,-4,4.5,32,2.2,0x54B5E0)
			_rect(-14,-23,62,6.4,3,SKY)
			_rect(-14,14,62,6,2.8,SKY)
			_poly([13,-17,33,-17,42,-3,45,4,45,21,13,21],RED,0.1)
			_poly([18,-13,31,-13,39,0,18,0],0x9CE3F8,0.14)
			_line(22,-5,27,-10,2,WHITE,0.86)
			_rect(0,19,93.5,8.9,4.2,0x3A4B68)
			_rect(43,9,6.6,6.7,2.2,GOLD)
			_rect(22,5,9,2.8,1.3,MILK)
			_star(-15,-4,13.7,GOLD)
			_wheel(-30,21,10.4,false)
			_wheel(-7,21,10.4,false)
			_wheel(27,21,10.4,false)
		"boat":
			_arc(-42,33,-29,41,-16,34,5.7,SEA)
			_arc(-16,34,-3,41,10,34,5.7,SEA)
			_arc(10,34,25,41,42,33,5.7,SEA)
			_poly([-45,10,45,10,33,27,18,35,-27,35,-40,26],0xE65A40,0.15)
			_poly([-40,20,38,20,32,26,-38,26],MILK,0.1)
			for x in [-24,0,24]:
				_orb(x,22,4.9,4.9,HONEY)
				_orb(x,22,3,3,BLUE)
			_line(-6,-43,-6,12,4.1,WOOD)
			_poly([-3,-33,36,5,-3,5],MILK,0.06)
			_poly([-10,-25,-10,5,-36,5],TEAL,0.08)
			_poly([-5,-45,18,-39,-5,-34],RED,0.1)
			_star(9,-7,7.5,HONEY)
			_rect(0,11,93,7,3,0xFFBC5C)
		"plane":
			_poly([-35,0,-44,-24,-31,-24,-16,-5],0x419BCB,0.17)
			_poly([-8,-6,-25,-35,-12,-35,17,-6],SEA,0.14)
			_poly([-44,-2,-32,-6,11,-12,29,-10,45,0,47,8,37,14,-21,11,-39,6],0xF3D49E,0.21)
			_poly([-44,-4,-31,-8,11,-14,29,-12,45,-2,47,4,37,10,-21,7,-39,3],0xFFF9E7,0.21)
			_poly([24,-11,33,-9,42,-2,23,-2],BLUE,0.13)
			for i in 5:
				_orb(-19+i*8.4,-2,2.7,3.5,BLUE)
			_poly([-9,5,-23,35,-8,35,20,5],0x358ABC,0.12)
			_poly([-9,3,-23,32,-8,32,20,3],SKY,0.12)
			_poly([-18,24,-2,24,-8,32,-22,32],RED,0.15)
			_star(-33,-15,5,GOLD)
		"rocket":
			_local=Transform2D(0.55, Vector2(0,-1))
			_poly([-10,21,-9,36,0,49,10,36,11,21],0xFF693D,0.21)
			_poly([-6,24,-4,35,0,43,5,35,6,24],GOLD,0.2)
			for s in [-1,1]:
				_poly([s*9,-4,s*24,12,s*27,33,s*18,24,s*8,22],RED,0.17)
			_orb(0,-5,17.7,34.5,MILK)
			_poly([-14,-24,-8,-36,0,-46,9,-36,14,-24,0,-20],RED,0.17)
			_rect(0,24,24,10,4.7,BLUE)
			_orb(0,-6,12,12,HONEY)
			_orb(0,-6,9.2,9.2,BLUE)
			_orb(0,-6,7.2,7.2,SKY)
			_dot(-2,-9,3.1,1.6,WHITE,0.83,-0.5)
			_rect(0,15,30,6,2.7,RED)
			_glint(-5,-31,0.73)
			_local=Transform2D.IDENTITY
