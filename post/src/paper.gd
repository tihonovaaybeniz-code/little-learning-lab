extends Node2D
## 所有图标、邮戳、字卡按设计坐标画出。识字和练写保持正向笔画，不把文字烘在图里。
const INK=Color("#56352f")
const RED=Color("#d64248")
const JADE=Color("#088576")
const CREAM=Color("#fff7dc")
const HONEY=Color("#ffc542")
const CORAL=Color("#f56851")
const BERRY=Color("#e74673")
const MINT=Color("#1bbca5")
const WHITE=Color.WHITE
const BROWN=Color("#955334")
const FONT=preload("res://fonts/WishRound.ttf")
const GlyphBook=preload("res://src/lesson.gd")
const _SOFT_GLYPH_TILE: int = 64
const _SOFT_GLYPH_RADIUS: float = 22.0
const _SOFT_GLYPH_FEATHER: float = 1.6
const _SOFT_GLYPH_SCALE: float = 32.0 / _SOFT_GLYPH_RADIUS
const _SOFT_GLYPH_SRC_CAP_L: Rect2 = Rect2(0.0, 0.0, 32.0, 64.0)
const _SOFT_GLYPH_SRC_CAP_R: Rect2 = Rect2(32.0, 0.0, 32.0, 64.0)
const _SOFT_GLYPH_SRC_CAP_T: Rect2 = Rect2(0.0, 0.0, 64.0, 32.0)
const _SOFT_GLYPH_SRC_CAP_B: Rect2 = Rect2(0.0, 32.0, 64.0, 32.0)
const _SOFT_GLYPH_SRC_QTL: Rect2 = Rect2(0.0, 0.0, 32.0, 32.0)
const _SOFT_GLYPH_SRC_QTR: Rect2 = Rect2(32.0, 0.0, 32.0, 32.0)
const _SOFT_GLYPH_SRC_QBL: Rect2 = Rect2(0.0, 32.0, 32.0, 32.0)
const _SOFT_GLYPH_SRC_QBR: Rect2 = Rect2(32.0, 32.0, 32.0, 32.0)
const _SOFT_GLYPH_SRC_HBAR: Rect2 = Rect2(95.0, 0.0, 2.0, 64.0)
const _SOFT_GLYPH_SRC_VBAR: Rect2 = Rect2(0.0, 95.0, 64.0, 2.0)
var faces:Dictionary={}
var styles:Dictionary={}
var stamps:Array=[]
var logo:Texture2D
var time:=0.0
var _soft_stroke_tex: ImageTexture = null

func _ready() -> void:
	logo=load("res://art/title.svg")
	for i in 4:stamps.append(load("res://art/stamp%d.jpg"%i))
	# WishRound 底库本身已是 700W 圆体：常规与大字零合成加粗，仅小号标题/按钮极轻提厚，保持圆润清爽不糊细缝。
	for weight in [550,730,880]:
		var f:=FontVariation.new()
		f.base_font=FONT
		f.variation_embolden=0.035 if weight==880 else 0.0
		faces[weight]=f

func _font_for(weight:int,size:int,word:String) -> Font:
	# 教学大字及中大号单字（如「爸」等）一律使用原生 700W 零额外粗化字面，避免笔画粘连。
	var clean:Font=faces.get(550,FONT)
	if size>=44 or (word.length()==1 and size>=40):
		return clean
	return faces.get(weight,faces.get(730,clean))

func _soft_outline(size:int,outline:int) -> int:
	if outline<=0:
		return 0
	# 统筹收束额外描边：教学大字最多 2px 轻边，中小字号按字号封顶，防止厚边吃掉字内细缝。
	var cap:int=2 if size>=64 else clampi(int(roundf(float(size)*0.14)),2,4)
	return mini(outline,cap)

func center(x:float,y:float,w:float,h:float) -> Rect2:
	return Rect2(x-w*.5,y-h*.5,w,h)

func inkbox(r:Rect2,c:Color,rad:int,edge:=Color.TRANSPARENT,stroke:=0,shade:=false) -> void:
	var k:=[c,rad,edge,stroke,shade]
	if not styles.has(k):
		# 主题翻页和选中态会产生不同色板。只保留最近使用的一批画笔。
		if styles.size()>=256:styles.erase(styles.keys()[0])
		var b:=StyleBoxFlat.new()
		b.bg_color=c
		b.set_corner_radius_all(rad)
		b.corner_detail=10
		b.set_border_width_all(stroke)
		b.border_color=edge
		b.anti_aliasing=true
		if shade:
			b.shadow_color=Color(.19,.08,.04,.21)
			b.shadow_size=11
			b.shadow_offset=Vector2(2,6)
		styles[k]=b
	draw_style_box(styles[k],r)

func text_at(word:String,p:Vector2,size:int,c:=INK,weight:=730,max_width:=1000.0,outline:=0) -> void:
	if word.is_empty():
		return
	var letter:int=GlyphBook.LETTERS.find(word) if word.length()==1 else -1
	if letter>=0:
		learning_letter(letter,p,minf(float(size),max_width),c,outline)
		return
	var draw_size:int=maxi(1,size)
	var f:Font=_font_for(weight,draw_size,word)
	var width:float=f.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,draw_size).x
	if width>max_width and width>0.01:
		draw_size=maxi(1,int(float(draw_size)*max_width/width))
		f=_font_for(weight,draw_size,word)
		width=f.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,draw_size).x
	var pen:Vector2=p+Vector2(-width*0.5,(f.get_ascent(draw_size)-f.get_descent(draw_size))*0.5)
	var eff_outline:int=_soft_outline(draw_size,outline)
	if eff_outline>0:
		draw_string_outline(f,pen,word,HORIZONTAL_ALIGNMENT_LEFT,-1,draw_size,eff_outline,CREAM)
	draw_string(f,pen,word,HORIZONTAL_ALIGNMENT_LEFT,-1,draw_size,c)

func learning_letter(index: int, p: Vector2, size: float, color: Color, outline: int) -> void:
	# 字卡、印章、邮票共用描写板的笔顺与长短。圆头保留横折和中空，阴影与描边保持轻柔清爽。
	var thickness: float = maxf(3.0, size * 0.104)
	var routes: Array = []
	var strokes: Array = GlyphBook.PATHS[index]
	for stroke in strokes:
		var stroke_pts: Array = stroke
		var coords: Array = []
		for pt in stroke_pts:
			var pt_arr: Array = pt
			coords.append(p + (Vector2(float(pt_arr[0]), float(pt_arr[1])) - Vector2(680.0, 338.0)) * size * 0.00189)
		routes.append(coords)
	var eff_outline: float = float(_soft_outline(int(roundf(size)), outline))
	if size < 84.0:
		# 小尺寸专用字形（如顶栏进度格、底栏印章、邮票）改用缓存柔边笔画图集等价合批，不改变大字与全局 line 语义。
		if eff_outline > 0.0:
			_draw_soft_learning_pass(index, routes, Color(CREAM, color.a), thickness + 2.0 * eff_outline)
		_draw_soft_learning_pass(index, routes, color, thickness)
		return
	if eff_outline > 0.0:
		for route in routes:
			var route_arr: Array = route
			line(route_arr, Color(CREAM, color.a), thickness + 2.0 * eff_outline)
	for route in routes:
		var route_arr: Array = route
		var shade: Array = []
		for v in route_arr:
			var vec: Vector2 = v
			shade.append(vec + Vector2(0.0, thickness * 0.14))
		line(shade, Color(color.darkened(0.32), color.a * 0.30), thickness)
	for route in routes:
		var route_arr: Array = route
		line(route_arr, color, thickness)

func _get_soft_stroke_tex() -> ImageTexture:
	if _soft_stroke_tex != null:
		return _soft_stroke_tex
	var tile: int = _SOFT_GLYPH_TILE
	var atlas: int = tile * 2
	var row: PackedByteArray = PackedByteArray()
	row.resize(atlas * 4)
	for x in range(atlas):
		var o: int = x * 4
		row[o] = 255
		row[o + 1] = 255
		row[o + 2] = 255
		row[o + 3] = 0
	var bytes: PackedByteArray = PackedByteArray()
	for _y in range(atlas):
		bytes.append_array(row)
	var half: int = tile >> 1
	var center: float = float(tile) * 0.5
	var r_in: float = _SOFT_GLYPH_RADIUS - _SOFT_GLYPH_FEATHER * 0.5
	var r_out: float = _SOFT_GLYPH_RADIUS + _SOFT_GLYPH_FEATHER * 0.5
	var inv_span: float = 1.0 / maxf(0.001, r_out - r_in)
	# 象限 (0,0)：柔边圆点（8 路对称），四周预留透明边距供低级 mipmap 保持柔和抗锯齿。
	for y in range(half):
		var dy: float = float(y) + 0.5 - center
		var my: int = tile - 1 - y
		for x in range(y, half):
			var dx: float = float(x) + 0.5 - center
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist >= r_out:
				continue
			var a: int = 255 if dist <= r_in else clampi(int(roundf((r_out - dist) * inv_span * 255.0)), 0, 255)
			var mx: int = tile - 1 - x
			bytes[(y * atlas + x) * 4 + 3] = a
			bytes[(y * atlas + mx) * 4 + 3] = a
			bytes[(my * atlas + x) * 4 + 3] = a
			bytes[(my * atlas + mx) * 4 + 3] = a
			if x != y:
				bytes[(x * atlas + y) * 4 + 3] = a
				bytes[(x * atlas + my) * 4 + 3] = a
				bytes[(mx * atlas + y) * 4 + 3] = a
				bytes[(mx * atlas + my) * 4 + 3] = a
	# 象限 (1,0) 水平笔画条与 (0,1) 竖直笔画条：两端留 16px 透明隔离区，避免 mipmap 跨象限串色。
	var bar_lo: int = tile + 16
	var bar_hi: int = tile + tile - 16
	for y in range(half):
		var dy: float = absf(float(y) + 0.5 - center)
		if dy >= r_out:
			continue
		var a: int = 255 if dy <= r_in else clampi(int(roundf((r_out - dy) * inv_span * 255.0)), 0, 255)
		var my: int = tile - 1 - y
		var row_top: int = y * atlas
		var row_bot: int = my * atlas
		for x in range(bar_lo, bar_hi):
			bytes[(row_top + x) * 4 + 3] = a
			bytes[(row_bot + x) * 4 + 3] = a
	for x in range(half):
		var dx: float = absf(float(x) + 0.5 - center)
		if dx >= r_out:
			continue
		var a: int = 255 if dx <= r_in else clampi(int(roundf((r_out - dx) * inv_span * 255.0)), 0, 255)
		var mx: int = tile - 1 - x
		for y in range(bar_lo, bar_hi):
			var row_off: int = y * atlas
			bytes[(row_off + x) * 4 + 3] = a
			bytes[(row_off + mx) * 4 + 3] = a
	var img: Image = Image.create_from_data(atlas, atlas, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	_soft_stroke_tex = ImageTexture.create_from_image(img)
	return _soft_stroke_tex

func _draw_soft_learning_pass(index: int, routes: Array, c: Color, w: float) -> void:
	if c.a <= 0.003 or w <= 0.05:
		return
	var tex: ImageTexture = _get_soft_stroke_tex()
	var half_r: float = w * 0.5 * _SOFT_GLYPH_SCALE
	var span_r: float = half_r * 2.0
	# 「口」的四条正交边共享四角，用 4 条柔边笔画 + 4 枚外四分之一圆角无缝拼接，保持中空与圆润外折角。
	if index == 3 and routes.size() == 3:
		var s0: Array = routes[0]
		var s1: Array = routes[1]
		var s2: Array = routes[2]
		if s0.size() == 2 and s1.size() == 3 and s2.size() == 2:
			var tl: Vector2 = s0[0]
			var bl: Vector2 = s0[1]
			var p10: Vector2 = s1[0]
			var tr: Vector2 = s1[1]
			var br: Vector2 = s1[2]
			var p20: Vector2 = s2[0]
			var p21: Vector2 = s2[1]
			if (
				tl.distance_squared_to(p10) <= 0.01
				and bl.distance_squared_to(p20) <= 0.01
				and br.distance_squared_to(p21) <= 0.01
				and absf(tl.x - bl.x) <= 0.05
				and absf(tr.x - br.x) <= 0.05
				and absf(tl.y - tr.y) <= 0.05
				and absf(bl.y - br.y) <= 0.05
				and tr.x > tl.x
				and bl.y > tl.y
			):
				var x0: float = tl.x
				var x1: float = tr.x
				var y0: float = tl.y
				var y1: float = bl.y
				var bw: float = x1 - x0
				var bh: float = y1 - y0
				draw_texture_rect_region(tex, Rect2(x0, y0 - half_r, bw, span_r), _SOFT_GLYPH_SRC_HBAR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x0, y1 - half_r, bw, span_r), _SOFT_GLYPH_SRC_HBAR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x0 - half_r, y0, span_r, bh), _SOFT_GLYPH_SRC_VBAR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x1 - half_r, y0, span_r, bh), _SOFT_GLYPH_SRC_VBAR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x0 - half_r, y0 - half_r, half_r, half_r), _SOFT_GLYPH_SRC_QTL, c, false, false)
				draw_texture_rect_region(tex, Rect2(x1, y0 - half_r, half_r, half_r), _SOFT_GLYPH_SRC_QTR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x0 - half_r, y1, half_r, half_r), _SOFT_GLYPH_SRC_QBL, c, false, false)
				draw_texture_rect_region(tex, Rect2(x1, y1, half_r, half_r), _SOFT_GLYPH_SRC_QBR, c, false, false)
				return
	for route_raw in routes:
		var route_arr: Array = route_raw
		if route_arr.size() == 2:
			var a: Vector2 = route_arr[0]
			var b: Vector2 = route_arr[1]
			if absf(a.y - b.y) <= 0.05:
				var x0: float = minf(a.x, b.x)
				var x1: float = maxf(a.x, b.x)
				var y: float = (a.y + b.y) * 0.5
				draw_texture_rect_region(tex, Rect2(x0 - half_r, y - half_r, half_r, span_r), _SOFT_GLYPH_SRC_CAP_L, c, false, false)
				if x1 > x0 + 0.01:
					draw_texture_rect_region(tex, Rect2(x0, y - half_r, x1 - x0, span_r), _SOFT_GLYPH_SRC_HBAR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x1, y - half_r, half_r, span_r), _SOFT_GLYPH_SRC_CAP_R, c, false, false)
				continue
			if absf(a.x - b.x) <= 0.05:
				var y0: float = minf(a.y, b.y)
				var y1: float = maxf(a.y, b.y)
				var x: float = (a.x + b.x) * 0.5
				draw_texture_rect_region(tex, Rect2(x - half_r, y0 - half_r, span_r, half_r), _SOFT_GLYPH_SRC_CAP_T, c, false, false)
				if y1 > y0 + 0.01:
					draw_texture_rect_region(tex, Rect2(x - half_r, y0, span_r, y1 - y0), _SOFT_GLYPH_SRC_VBAR, c, false, false)
				draw_texture_rect_region(tex, Rect2(x - half_r, y1, span_r, half_r), _SOFT_GLYPH_SRC_CAP_B, c, false, false)
				continue
		line(route_arr, c, w)

func line(pts: Array, c: Color, w: float, round_caps: bool = true) -> void:
	var clean: PackedVector2Array = PackedVector2Array()
	for raw in pts:
		var pt: Vector2 = raw
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(pt) > 0.01:
			clean.append(pt)
	if clean.is_empty():
		return
	if clean.size() >= 2:
		draw_polyline(clean, c, w, true)
	if round_caps:
		for pt in clean:
			draw_circle(pt, w * 0.49, c, true, -1.0, true)

func emblem(p: Vector2, r: float, color: Color, shape: String = "star") -> void:
	if r <= 0.5:
		return
	var points: PackedVector2Array = PackedVector2Array()
	if shape == "heart":
		for j in 42:
			var a: float = TAU * float(j) / 42.0
			var pt: Vector2 = p + (r / 17.0) * Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)))
			if points.is_empty() or points[points.size() - 1].distance_squared_to(pt) > 0.01:
				points.append(pt)
	else:
		for i in 10:
			var mult: float = 1.0 if i % 2 == 0 else 0.56
			points.append(p + Vector2.UP.rotated(PI * 0.2 * float(i)) * r * mult)
	if points.size() < 3:
		return
	draw_colored_polygon(points, color)
	var ring: PackedVector2Array = points.duplicate()
	ring.append(points[0])
	draw_polyline(ring, color, 1.2, true)

func symbol(name_:String,p:Vector2,r:float,c:Color) -> void:
	draw_set_transform(p,0,Vector2.ONE*r/20)
	match name_:
		"back","next":
			var d: int = 1 if name_ == "next" else -1
			line([Vector2(-6 * d, -14), Vector2(8 * d, 0), Vector2(-6 * d, 14)], c, 8)
		"double_back","double_next":
			_draw_double_chevron(1 if name_ == "double_next" else -1, c)
		"pencil":
			_draw_pencil_icon(c)
		"toy":
			_draw_toy_icon(c)
		"play":draw_colored_polygon(PackedVector2Array([Vector2(-9,-15),Vector2(16,0),Vector2(-9,15)]),c)
		"yes":line([Vector2(-16,0),Vector2(-4,12),Vector2(16,-12)],c,7)
		"close":
			line([Vector2(-11,-11),Vector2(11,11)],c,6)
			line([Vector2(-11,11),Vector2(11,-11)],c,6)
		"repeat":
			draw_arc(Vector2.ZERO,14,-PI*.78,PI*.98,36,c,5,true)
			line([Vector2(-12,-17),Vector2(-12,-7),Vector2(-2,-7)],c,5)
		"speaker":
			draw_colored_polygon(PackedVector2Array([Vector2(-18,-6),Vector2(-11,-6),Vector2(0,-16),Vector2(0,16),Vector2(-11,6),Vector2(-18,6)]),c)
			draw_arc(Vector2(-3,0),12,-.78,.78,20,c,4,true)
			draw_arc(Vector2(-3,0),20,-.76,.76,20,c,4,true)
		"quote":
			var inner_c: Color = BROWN if c.get_luminance() > 0.85 else CREAM
			inkbox(Rect2(-17.0, -15.0, 34.0, 24.0), c, 9)
			var tail_pts: PackedVector2Array = PackedVector2Array([
				Vector2(-10.0, 6.0),
				Vector2(-14.0, 16.0),
				Vector2(-1.0, 6.0)
			])
			draw_colored_polygon(tail_pts, c)
			line([Vector2(-9.0, -6.5), Vector2(9.0, -6.5)], inner_c, 3.6)
			line([Vector2(-9.0, 1.5), Vector2(3.5, 1.5)], inner_c, 3.6)
		"mic":
			line([Vector2(0,-13),Vector2(0,-3)],c,14)
			draw_arc(Vector2(0,-3),13,0,PI,26,c,4,true)
			line([Vector2(0,10),Vector2(0,18)],c,4)
			line([Vector2(-7,18),Vector2(7,18)],c,4)
		"pause":
			for k in [-1,1]:line([Vector2(k*7,-12),Vector2(k*7,12)],c,8)
		"gear":
			for i in 8:draw_circle(Vector2.UP.rotated(PI*i/4)*14,5,c,true,-1,true)
			draw_circle(Vector2.ZERO,15,c,true,-1,true)
			draw_circle(Vector2.ZERO,6,CREAM,true,-1,true)
		"album":
			inkbox(Rect2(-18,-15,35,30),c,5)
			draw_line(Vector2(0,-13),Vector2(0,14),CREAM,2)
			emblem(Vector2(8,0),6,CREAM,"heart")
		"mail":
			inkbox(Rect2(-19,-13,38,26),c,5)
			line([Vector2(-16,-9),Vector2(0,2),Vector2(16,-9)],CREAM,3)
		"lock":
			draw_arc(Vector2(0,-2),10,PI,TAU,24,c,5,true)
			inkbox(Rect2(-14,-4,28,21),c,5)
			draw_circle(Vector2(0,5),3,CREAM)
		"map":
			line([Vector2(-16,11),Vector2(-16,-10),Vector2(-5,-15),Vector2(6,-9),Vector2(16,-14),Vector2(16,9),Vector2(6,15),Vector2(-5,9),Vector2(-16,13)],c,4)
			draw_line(Vector2(-5,-14),Vector2(-5,8),c,3)
			draw_line(Vector2(6,-8),Vector2(6,13),c,3)
		"home":
			line([Vector2(-17,0),Vector2(0,-15),Vector2(17,0)],c,6)
			inkbox(Rect2(-12,-2,24,18),c,2)
			draw_rect(Rect2(-3,6,6,11),CREAM)
		"heart","star":emblem(Vector2.ZERO,19,c,name_)
		"skip":
			line([Vector2(-12,-13),Vector2(1,0),Vector2(-12,13)],c,5)
			line([Vector2(11,-13),Vector2(11,13)],c,5)
	draw_set_transform(Vector2.ZERO)

func _draw_double_chevron(dir: int, c: Color) -> void:
	# 跳整区双箭头 << / >>，与单箭头返回/翻页在轮廓上彻底区分
	var d: float = float(dir)
	for offset in [-7.0, 7.0]:
		var ox: float = float(offset)
		var x_tail: float = ox - 5.5 * d
		var x_tip: float = ox + 5.5 * d
		line([Vector2(x_tail, -11.0), Vector2(x_tip, 0.0), Vector2(x_tail, 11.0)], c, 5.6)

func _draw_pencil_icon(c: Color) -> void:
	# 圆润童趣粗铅笔（右上橡皮 -> 中段笔杆 -> 左下原木笔尖与铅芯）
	var cut_c: Color = CORAL if c.get_luminance() > 0.85 else CREAM
	var u: Vector2 = Vector2(-0.70710678, 0.70710678)
	var n: Vector2 = Vector2(-0.70710678, -0.70710678)
	# 右上圆润橡皮尾帽（自然留出金属箍间隔缝）
	line([u * -12.2 - n * 2.5, u * -12.2 + n * 2.5], c, 5.2)
	# 中段凸四边形实心笔杆 + 圆柱高光细纹
	var body_pts: PackedVector2Array = PackedVector2Array([
		u * -8.0 - n * 5.2,
		u * -8.0 + n * 5.2,
		u * 7.5 + n * 5.2,
		u * 7.5 - n * 5.2
	])
	draw_colored_polygon(body_pts, c)
	line([u * -5.2 - n * 1.9, u * 4.8 - n * 1.9], cut_c, 1.9)
	# 左下锥形木削笔尖外廓 + 实心铅芯尖端
	var tip: Vector2 = u * 17.5
	line([u * 7.5 - n * 4.6, tip, u * 7.5 + n * 4.6], c, 2.8)
	var lead_pts: PackedVector2Array = PackedVector2Array([
		u * 12.6 - n * 2.4,
		u * 12.6 + n * 2.4,
		tip
	])
	draw_colored_polygon(lead_pts, c)

func _draw_toy_icon(c: Color) -> void:
	# 经典圆润拼图玩具块，表达“回去再玩本字机关”，避免与返回箭头或重听喇叭混淆
	var cut_c: Color = CORAL if c.get_luminance() > 0.85 else CREAM
	inkbox(Rect2(-14.0, -6.0, 20.0, 20.0), c, 4)
	draw_circle(Vector2(-4.0, -9.0), 5.0, c, true, -1.0, true)
	draw_circle(Vector2(9.0, 4.0), 5.0, c, true, -1.0, true)
	draw_circle(Vector2(-14.0, 4.0), 4.8, cut_c, true, -1.0, true)

func _stamp_teeth(r: Rect2, rad: int, tooth_r: float, tooth_step: float) -> Array:
	var margin: float = float(rad) + tooth_r * 0.5
	var span_x: float = r.size.x - margin * 2.0
	var span_y: float = r.size.y - margin * 2.0
	var xs: Array[float] = []
	if tooth_r > 0.5 and span_x >= tooth_step * 0.5:
		var nx: int = maxi(2, int(floorf(span_x / tooth_step)) + 1)
		for i in range(nx):
			var fx: float = float(i) / float(nx - 1)
			xs.append(lerpf(r.position.x + margin, r.end.x - margin, fx))
	var ys: Array[float] = []
	if tooth_r > 0.5 and span_y >= tooth_step * 0.5:
		var ny: int = maxi(2, int(floorf(span_y / tooth_step)) + 1)
		for j in range(ny):
			var fy: float = float(j) / float(ny - 1)
			ys.append(lerpf(r.position.y + margin, r.end.y - margin, fy))
	return [xs, ys]

func _stamp_round_rect(r: Rect2, rad: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if r.size.x < 2.0 or r.size.y < 2.0:
		return pts
	var rr: float = clampf(rad, 0.0, minf(r.size.x, r.size.y) * 0.46)
	if rr < 0.8:
		return PackedVector2Array([
			r.position,
			Vector2(r.end.x, r.position.y),
			r.end,
			Vector2(r.position.x, r.end.y)
		])
	var centers: Array[Vector2] = [
		Vector2(r.end.x - rr, r.position.y + rr),
		Vector2(r.end.x - rr, r.end.y - rr),
		Vector2(r.position.x + rr, r.end.y - rr),
		Vector2(r.position.x + rr, r.position.y + rr)
	]
	var starts: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for ci in range(4):
		var cp: Vector2 = centers[ci]
		var a0: float = starts[ci]
		for k in range(6):
			var ang: float = a0 + (PI * 0.5) * float(k) / 5.0
			var pt: Vector2 = cp + Vector2(cos(ang) * rr, sin(ang) * rr)
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pt) > 0.04:
				pts.append(pt)
	if pts.size() > 1 and pts[pts.size() - 1].distance_squared_to(pts[0]) <= 0.04:
		pts.remove_at(pts.size() - 1)
	return pts

func stamp_glow(r: Rect2, col: Color, rad: int = 16, expand: float = 3.5, depth: float = 6.0, tooth_r: float = 3.4, tooth_step: float = 16.0, pressed: bool = false) -> void:
	# 沿 stamp_box 齿孔轮廓外扩同形实心发光底托，纯几何绘制零缓存污染，绝不横切齿孔边缘
	var actual_depth: float = maxf(2.0, depth * 0.35) if pressed else depth
	var teeth: Array = _stamp_teeth(r, rad, tooth_r, tooth_step)
	var xs: Array = teeth[0]
	var ys: Array = teeth[1]
	var bg_r: Rect2 = Rect2(
		r.position.x - expand,
		r.position.y - expand,
		r.size.x + expand * 2.0,
		r.size.y + actual_depth + expand * 2.0
	)
	var pts: PackedVector2Array = _stamp_round_rect(bg_r, float(rad) + expand)
	if pts.size() >= 3:
		draw_colored_polygon(pts, col)
	var top_tr: float = tooth_r + 1.9 + expand
	var base_tr: float = tooth_r + 1.4 + expand
	for px_v in xs:
		var px: float = float(px_v)
		draw_circle(Vector2(px, r.position.y), top_tr, col, true, -1.0, true)
		draw_circle(Vector2(px, r.end.y + actual_depth), base_tr, col, true, -1.0, true)
	for py_v in ys:
		var py: float = float(py_v)
		draw_circle(Vector2(r.position.x, py), top_tr, col, true, -1.0, true)
		draw_circle(Vector2(r.end.x, py), top_tr, col, true, -1.0, true)
		draw_circle(Vector2(r.position.x, py + actual_depth), base_tr, col, true, -1.0, true)
		draw_circle(Vector2(r.end.x, py + actual_depth), base_tr, col, true, -1.0, true)

func stamp_box(r: Rect2, fill: Color, rim: Color, base_col: Color, rad: int = 16, depth: float = 6.0, tooth_r: float = 3.6, tooth_step: float = 16.0, pressed: bool = false) -> void:
	# 统一立体邮票齿孔底盒（支持旋转/缩放变换，仅使用常量色与圆角，零缓存污染）
	var actual_depth: float = maxf(2.0, depth * 0.35) if pressed else depth
	var teeth: Array = _stamp_teeth(r, rad, tooth_r, tooth_step)
	var xs: Array = teeth[0]
	var ys: Array = teeth[1]

	# 层1：立体厚邮票底座（下/左/右外露齿托 + 主底框）
	var base_r: Rect2 = Rect2(r.position + Vector2(0.0, actual_depth), r.size)
	inkbox(base_r, base_col, rad, Color.TRANSPARENT, 0, true)
	var base_tr: float = tooth_r + 1.4
	for px_v in xs:
		var px: float = float(px_v)
		draw_circle(Vector2(px, base_r.end.y), base_tr, base_col, true, -1.0, true)
	for py_v in ys:
		var py: float = float(py_v)
		draw_circle(Vector2(base_r.position.x, py), base_tr, base_col, true, -1.0, true)
		draw_circle(Vector2(base_r.end.x, py), base_tr, base_col, true, -1.0, true)

	# 层2：四边邮票齿孔糖霜描边外廓
	var rim_tr: float = tooth_r + 1.9
	for px_v in xs:
		var px: float = float(px_v)
		draw_circle(Vector2(px, r.position.y), rim_tr, rim, true, -1.0, true)
		draw_circle(Vector2(px, r.end.y), rim_tr, rim, true, -1.0, true)
	for py_v in ys:
		var py: float = float(py_v)
		draw_circle(Vector2(r.position.x, py), rim_tr, rim, true, -1.0, true)
		draw_circle(Vector2(r.end.x, py), rim_tr, rim, true, -1.0, true)

	# 层3：邮票主体面与无缝融边内齿圆
	inkbox(r, fill, rad, rim, 3, false)
	for px_v in xs:
		var px: float = float(px_v)
		draw_circle(Vector2(px, r.position.y), tooth_r, fill, true, -1.0, true)
		draw_circle(Vector2(px, r.end.y), tooth_r, fill, true, -1.0, true)
	for py_v in ys:
		var py: float = float(py_v)
		draw_circle(Vector2(r.position.x, py), tooth_r, fill, true, -1.0, true)
		draw_circle(Vector2(r.end.x, py), tooth_r, fill, true, -1.0, true)

func button(rect: Rect2, title: String, icon: String, primary: bool, pressed: bool, tint: Color = CORAL) -> void:
	var r: Rect2 = rect.grow(-3.0)
	if pressed:
		r.position.y += 4.0
	var rad: int = int(r.size.y * 0.5)
	var base: Color = tint if primary else CREAM
	var color: Color = WHITE if primary else BROWN
	var wall: Color = tint.darkened(0.23) if primary else Color("#dba066")
	inkbox(Rect2(r.position + Vector2(0.0, 3.0 if pressed else 6.0), r.size), wall, rad, Color.TRANSPARENT, 0, true)
	inkbox(r, base, rad, Color("#fff8d8"), 3)
	var center_: Vector2 = r.get_center()
	if title == "":
		symbol(icon, center_, r.size.y * 0.28, color if primary else CORAL)
	else:
		var text_sz: int = mini(36, int(r.size.y * 0.42))
		if icon != "":
			var compact: bool = r.size.x < 192.0
			var icon_r: float = r.size.y * (0.205 if compact else 0.224)
			var icon_x: float = r.position.x + minf(r.size.y * 0.48, maxf(30.0, r.size.x * 0.195))
			symbol(icon, Vector2(icon_x, center_.y), icon_r, color)
			var icon_right_pad: float = icon_r * (0.85 if icon == "play" else 0.96)
			var tx0: float = icon_x + icon_r * 0.1 + icon_right_pad + (8.0 if compact else 10.0)
			var tx1: float = r.end.x - (16.0 if compact else 20.0)
			var tx: float = (tx0 + tx1) * 0.5
			var max_w: float = maxf(40.0, tx1 - tx0)
			text_at(title, Vector2(tx, center_.y - 1.0), text_sz, color, 880, max_w)
		else:
			text_at(title, center_ + Vector2(0.0, -1.0), text_sz, color, 880, r.size.x - 34.0)

func stamp(r:Rect2,index:int,unlocked:bool,selected:=false) -> void:
	var x:=r.position.x
	var y:=r.position.y
	var w:=r.size.x
	var h:=r.size.y
	var tone:=Color("#fff6d7") if unlocked else Color("#efdfc6")
	var edge:=Color("#fac03a") if selected else Color("#fff4d0")
	inkbox(r,tone,15,edge,5,true)
	for side in [0,1]:
		for k in range(12,int(w)-5,17):draw_circle(Vector2(x+k,y+h*side),5.2,tone,true,-1,true)
		for k in range(12,int(h)-5,17):draw_circle(Vector2(x+w*side,y+k),5.2,tone,true,-1,true)
	if unlocked:
		draw_texture_rect(stamps[index],Rect2(x+12,y+12,w-24,w-24),false)
		text_at(["一","二","三","口"][index],Vector2(x+w*.5,y+w+(h-w)*.40),int((h-w)*.89),INK,880)
	else:
		inkbox(Rect2(x+12,y+12,w-24,w-24),Color("#dac4a8"),7)
		symbol("lock",Vector2(x+w*.5,y+w*.5),30,CREAM)
		text_at("待收集",Vector2(x+w*.5,y+w+(h-w)*.42),20,BROWN)

func sparkle(p: Vector2, r: float, c: Color) -> void:
	if r <= 0.5:
		return
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 8:
		var mult: float = 1.0 if i % 2 == 0 else 0.29
		pts.append(p + Vector2.UP.rotated(PI * float(i) / 4.0) * r * mult)
	draw_colored_polygon(pts, c)

func hint(p:Vector2,tint:=HONEY) -> void:
	var k:=(sin(time*4)+1)*.5
	draw_circle(p,21+10*k,Color(tint,.82-.4*k),false,4,true)
	draw_circle(p,13,Color.WHITE,true,-1,true)
	draw_circle(p,9,tint,true,-1,true)
	sparkle(p+Vector2(16,-16),7+6*k,CREAM)
