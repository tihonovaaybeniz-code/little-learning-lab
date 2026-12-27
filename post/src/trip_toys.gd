extends RefCounted
## 小芽识字邮局 3D 机关与投递演出模块
## 负责 play（6 套立体机关与 HUD 融合）及 send（3.15 秒主题邮筒投递演出）。
## 采用程序化实木/棉纸/烤漆/拉丝黄铜/清透玻璃微纹理与顶点烘焙 AO，零新增着色器变体。

const MAX_TOY_BOX_CACHE: int = 72

const C_CREAM: Color = Color("#fff8e6")
const C_PAPER: Color = Color("#fffdf5")
const C_IVORY_3D: Color = Color("#f6ebd5")
const C_BISCUIT: Color = Color("#f0dcc0")
const C_CUSTARD: Color = Color("#e4c9a2")
const C_HONEY: Color = Color("#ffcb47")
const C_GOLD_DEEP: Color = Color("#d48729")
const C_BRASS: Color = Color("#eab54c")
const C_WOOD: Color = Color("#cf8348")
const C_WOOD_DEEP: Color = Color("#8f4d28")
const C_WOOD_LIGHT: Color = Color("#e7b680")
const C_CARAMEL: Color = Color("#7a4630")
const C_SLOT_DARK: Color = Color("#4d2a22")
const C_BERRY_DARK: Color = Color("#461e29")
const C_CORAL: Color = Color("#f66457")
const C_PINK: Color = Color("#ff88a8")
const C_MINT: Color = Color("#46cbb5")
const C_LEAF: Color = Color("#4fc27e")
const C_LEAF_DEEP: Color = Color("#2d8e5c")
const C_MEADOW_LIT: Color = Color("#6fc23b")
const C_MEADOW_SHADE: Color = Color("#4e9428")
const C_DEW_SLEEP: Color = Color("#54b3ea")
const C_DEW_CORE: Color = Color("#3690cf")
const C_GLASS_TINT: Color = Color("#a8dbf5")
const C_GLASS_RIM: Color = Color("#6aa9d4")
const C_ROPE: Color = Color("#d8a66a")
const C_ROPE_DEEP: Color = Color("#a7733f")
const C_SHELL: Color = Color("#fbe9d8")
const C_SNOW_PUFF: Color = Color("#eef6ff")
const C_MOON_PETAL: Color = Color("#b8c4ff")
const C_INK_SOFT: Color = Color("#56342c")
const C_HIGHLIGHT: Color = Color("#fffef6")
const C_CHECK: Color = Color("#24b87c")

# 按 30 张实机主题底图（land01..land30）精确划分地貌，彻底杜绝海港/室内/沙滩/雪地/石板长草
const GRASS_ZONES: Array[int] = [0, 4, 5, 7, 8, 9, 16, 17, 24]
const HARBOR_ZONES: Array[int] = [29]
const BEACH_ZONES: Array[int] = [11]
const SNOW_ZONES: Array[int] = [13]
const MOON_ZONES: Array[int] = [6]

# 玩法 3 三选一展示台垂直构图基准（保持 v.play_pos(i) = y 420 落于玻璃罩画卡核心点击区，同时释放顶栏胶囊净空）
const EGG_REF_Y: float = 210.0
const EGG_VIS_DY: float = 10.0

# 玩法 5 两片拼图错缝切分参数（向右轻错 10px 避开人物面部正中，标准蘑菇头凹凸咬合）
const PUZZLE_ART_W: float = 252.0
const PUZZLE_ART_H: float = 189.0
const PUZZLE_SEAM_OFF: float = 10.0
const PUZZLE_TAB_DY: float = 26.0
const PUZZLE_TAB_R: float = 14.5
const PUZZLE_TAB_NECK_HALF: float = 7.5
const PUZZLE_TAB_CX_OFF: float = 16.0


# ==============================================================================
# 公共契约入口
# ==============================================================================

func make(stage, v) -> void:
	var kit: Dictionary = stage.kit
	var page_name: String = str(v.page)
	var pal: Dictionary = _pal(v)
	kit["pal"] = pal
	kit["zone"] = int(v.zone)
	if page_name == "send":
		kit["kind"] = "send"
		_make_send(stage, v, pal)
		return
	var card: Dictionary = v.card()
	var toy: int = int(card.get("toy", 0))
	kit["kind"] = "play"
	kit["toy"] = toy
	match toy:
		0:
			_make_box(stage, v, pal)
		1:
			_make_badge(stage, v, pal)
		2:
			_make_dews(stage, v, pal)
		3:
			_make_eggs(stage, v, pal)
		4:
			_make_mail(stage, v, pal)
		5:
			_make_puzzle(stage, v, pal)
		_:
			_make_box(stage, v, pal)


func pose(stage, g, v) -> void:
	var kit: Dictionary = stage.kit
	if not kit.has("kind"):
		return
	var kind: String = str(kit["kind"])
	var motion: bool = bool(g.state.motion)
	var elapsed: float = float(g.elapsed)
	var t: float = elapsed if motion else 0.0
	if kind == "send":
		_pose_send(stage, g, v, t, elapsed, motion)
		return
	var toy: int = int(kit["toy"])
	match toy:
		0:
			_pose_box(stage, g, v, t, motion)
		1:
			_pose_badge(stage, g, v, t, motion)
		2:
			_pose_dews(stage, g, v, t, motion)
		3:
			_pose_eggs(stage, g, v, t, motion)
		4:
			_pose_mail(stage, g, v, t, motion)
		5:
			_pose_puzzle(stage, g, v, t, motion)


func paint(h, g, v) -> void:
	if str(v.page) != "play":
		return
	var pal: Dictionary = _pal(v)
	var card: Dictionary = v.card()
	var toy: int = int(card.get("toy", 0))
	_draw_title(h, g, v, pal)
	match toy:
		0:
			_paint_box(h, g, v, pal)
		1:
			_paint_badge(h, g, v, pal)
		2:
			_paint_dews(h, g, v, pal)
		3:
			_paint_eggs(h, g, v, pal)
		4:
			_paint_mail(h, g, v, pal)
		5:
			_paint_puzzle(h, g, v, pal)
	var tip: String = str(v.play_tip())
	if tip != "":
		h.foot(tip)


# ==============================================================================
# 色彩派生、程序化材质纹理与 UV+AO 立体网格工厂（仅用 2 套固定着色器变体）
# ==============================================================================

func _pal(v) -> Dictionary:
	var z: int = int(v.zone)
	var base: Color = v.tone(z)
	var acc: Color = v.accent(z)
	# 向暖奶油与暖可可柔和派生，确保各主题区在亮草地与木栈道下立体分明不发白
	var tone_main: Color = base.lerp(C_CREAM, 0.10)
	var tone_light: Color = base.lerp(C_BISCUIT, 0.44)
	var tone_pale: Color = base.lerp(C_IVORY_3D, 0.70)
	var tone_deep: Color = base.lerp(C_WOOD_DEEP, 0.40)
	var acc_main: Color = acc.lerp(C_CREAM, 0.08)
	var acc_light: Color = acc.lerp(C_BISCUIT, 0.42)
	var acc_deep: Color = acc.lerp(C_WOOD_DEEP, 0.38)
	return {
		"tone": tone_main,
		"tone_light": tone_light,
		"tone_pale": tone_pale,
		"tone_deep": tone_deep,
		"accent": acc_main,
		"accent_light": acc_light,
		"accent_deep": acc_deep
	}


func _zone_ground_kind(zone: int) -> String:
	if GRASS_ZONES.has(zone):
		return "grass"
	if HARBOR_ZONES.has(zone):
		return "harbor"
	if BEACH_ZONES.has(zone):
		return "beach"
	if SNOW_ZONES.has(zone):
		return "snow"
	if MOON_ZONES.has(zone):
		return "moon"
	return "floor"


func _warm_sss(c: Color) -> Color:
	var target: Color = Color("#ffb875") if (c.r >= c.b) else Color("#9cf5d6")
	var shifted: Color = c.lerp(target, 0.30)
	return Color(minf(shifted.r * 1.06, 1.0), minf(shifted.g * 1.05, 1.0), minf(shifted.b * 1.03, 1.0), 1.0)


func _ao_vertex_color(ny: float, nz: float, edge_shade: float = 0.0, bottom_ao: float = 0.0) -> Color:
	# 顶部柔和受暖阳、底部扎实暖焦糖接触暗部（AO），彻底告别正交视角的扁平单色块
	var up_t: float = clampf(ny * 0.5 + 0.5, 0.0, 1.0)
	var base_r: float = lerpf(0.75, 1.05, up_t)
	var base_g: float = lerpf(0.69, 1.03, up_t)
	var base_b: float = lerpf(0.65, 1.00, up_t)
	var rim_k: float = 1.0 - edge_shade * 1.24 * (1.0 - clampf(absf(nz), 0.0, 1.0))
	var bot_k: float = 1.0 - clampf(bottom_ao, 0.0, 0.32)
	return Color(
		clampf(base_r * rim_k * lerpf(1.0, bot_k, 0.88), 0.54, 1.05),
		clampf(base_g * rim_k * bot_k, 0.49, 1.03),
		clampf(base_b * rim_k * lerpf(1.0, bot_k, 1.06), 0.45, 1.01),
		1.0
	)


func _get_proc_tex(stage, kind: String) -> ImageTexture:
	# 轻量程序化实物微纹理，挂载在 stage.toys.meshes 永久复用，零外部素材、零每帧分配
	var mdict: Dictionary = stage.toys.meshes
	var key: String = "tt_tex_" + kind
	if mdict.has(key):
		return mdict[key]
	var sz: int = 64
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(sz * sz * 4)
	var idx: int = 0
	for y in range(sz):
		var fy: float = float(y) / float(sz)
		for x in range(sz):
			var fx: float = float(x) / float(sz)
			var micro: float = (
				sin((fx * 5.0 + fy * 3.0) * TAU) * 0.34
				+ cos((fx * 7.0 - fy * 6.0) * TAU) * 0.33
				+ sin((fx * 11.0 + fy * 9.0) * TAU) * 0.33
			)
			var r_f: float = 1.0
			var g_f: float = 1.0
			var b_f: float = 1.0
			var a_f: float = 1.0
			match kind:
				"wood":
					var warp: float = sin(fx * TAU) * 0.052 + cos(fx * TAU * 2.0 + fy * TAU) * 0.024
					var ring_w: float = sin((fy * 5.0 + warp) * TAU) * 0.5 + 0.5
					var fiber1: float = sin((fy * 11.0 + warp * 1.4) * TAU) * 0.5 + 0.5
					var fiber2: float = sin((fy * 21.0 + warp * 1.7) * TAU) * 0.5 + 0.5
					var tone: float = 0.835 + ring_w * 0.072 + fiber1 * 0.050 + fiber2 * 0.026 + micro * 0.008
					var dark_k: float = clampf(1.0 - tone, 0.0, 0.24)
					r_f = clampf(tone * (1.015 + dark_k * 0.06), 0.80, 1.0)
					g_f = clampf(tone * (0.986 - dark_k * 0.04), 0.76, 1.0)
					b_f = clampf(tone * (0.942 - dark_k * 0.14), 0.70, 1.0)
				"biscuit":
					var twill1: float = sin((fx * 12.0 + fy * 12.0) * TAU) * 0.5 + 0.5
					var twill2: float = cos((fx * 9.0 - fy * 9.0) * TAU) * 0.5 + 0.5
					var cloud_f: float = sin((fx * 3.0 + fy * 2.0) * TAU) * 0.5 + 0.5
					var sf: float = 0.905 + (twill1 * 0.55 + twill2 * 0.45) * 0.046 + cloud_f * 0.030 + micro * 0.012
					r_f = clampf(sf * 1.006, 0.88, 1.0)
					g_f = clampf(sf * 0.996, 0.87, 1.0)
					b_f = clampf(sf * 0.980, 0.85, 1.0)
				"gummy":
					var sheen_band: float = exp(-pow((fmod(fx + fy * 0.72, 1.0) - 0.28) / 0.22, 2.0))
					var soft_g: float = sin((fx + fy) * TAU) * 0.5 + 0.5
					var sv: float = 0.916 + soft_g * 0.036 + sheen_band * 0.046 + micro * 0.005
					r_f = clampf(sv, 0.90, 1.0)
					g_f = clampf(sv, 0.90, 1.0)
					b_f = clampf(sv, 0.90, 1.0)
				"gold":
					var brush: float = sin(fy * TAU * 28.0 + sin(fx * TAU) * 0.26) * 0.5 + 0.5
					var hi_b: float = exp(-pow((fmod(fx + fy * 0.65, 1.0) - 0.32) / 0.13, 2.0))
					var lo_b: float = exp(-pow((fmod(fx + fy * 0.65, 1.0) - 0.72) / 0.16, 2.0))
					var mv: float = 0.825 + brush * 0.055 + hi_b * 0.095 - lo_b * 0.045
					r_f = clampf(mv * 1.020, 0.76, 1.0)
					g_f = clampf(mv * 0.992, 0.74, 1.0)
					b_f = clampf(mv * 0.935, 0.68, 1.0)
				"leaf":
					var vein: float = sin((fx * 4.0 + absf(fy - 0.5) * 6.0) * TAU) * 0.5 + 0.5
					var dapple: float = sin((fx * 6.0 - fy * 5.0) * TAU) * 0.5 + 0.5
					var lv: float = 0.845 + vein * 0.072 + dapple * 0.046 + micro * 0.014
					r_f = clampf(lv * 0.978, 0.81, 1.0)
					g_f = clampf(lv * 1.018, 0.84, 1.0)
					b_f = clampf(lv * 0.962, 0.79, 1.0)
				"frost":
					var diag: float = fmod(fx + fy, 1.0)
					var g1: float = exp(-pow((diag - 0.24) / 0.072, 2.0))
					var g2: float = exp(-pow((diag - 0.39) / 0.028, 2.0)) * 0.85
					var sp: float = clampf(g1 * 0.30 + g2 * 0.24, 0.0, 0.44)
					var bf: float = 0.84 + sp + micro * 0.006
					r_f = clampf(bf, 0.82, 1.0)
					g_f = clampf(bf * 1.012, 0.84, 1.0)
					b_f = clampf(bf * 1.024, 0.86, 1.0)
					a_f = clampf(0.66 + sp * 0.68, 0.62, 1.0)
			bytes[idx] = clampi(roundi(r_f * 255.0), 0, 255)
			bytes[idx + 1] = clampi(roundi(g_f * 255.0), 0, 255)
			bytes[idx + 2] = clampi(roundi(b_f * 255.0), 0, 255)
			bytes[idx + 3] = clampi(roundi(a_f * 255.0), 0, 255)
			idx += 4
	var img: Image = Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
	var _mip_err: Error = img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	mdict[key] = tex
	return tex


func _mat(stage, kit: Dictionary, c: Color, style: String) -> StandardMaterial3D:
	if not kit.has("_mats"):
		kit["_mats"] = {}
	var cache: Dictionary = kit["_mats"]
	var key: String = "%s_%02x%02x%02x%02x" % [
		style,
		clampi(roundi(c.r * 255.0), 0, 255),
		clampi(roundi(c.g * 255.0), 0, 255),
		clampi(roundi(c.b * 255.0), 0, 255),
		clampi(roundi(c.a * 255.0), 0, 255)
	]
	if cache.has(key):
		return cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	# 与 story_scene.gd 共享完全一致的 2 组着色器特征开关（不透明/半透明），零新增变体
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.clearcoat_enabled = true
	mat.rim_enabled = true
	mat.emission_enabled = true
	mat.albedo_color = c
	mat.emission = _warm_sss(c)
	match style:
		"gummy":
			mat.albedo_texture = _get_proc_tex(stage, "gummy")
			mat.roughness = 0.19
			mat.metallic = 0.0
			mat.metallic_specular = 0.84
			mat.clearcoat = 0.88
			mat.clearcoat_roughness = 0.09
			mat.rim = 0.36
			mat.rim_tint = 0.34
			mat.emission_energy_multiplier = 0.11
		"gold":
			mat.albedo_texture = _get_proc_tex(stage, "gold")
			mat.roughness = 0.15
			mat.metallic = 0.42
			mat.metallic_specular = 0.94
			mat.clearcoat = 0.92
			mat.clearcoat_roughness = 0.07
			mat.rim = 0.56
			mat.rim_tint = 0.22
			mat.emission = c.lerp(Color("#ffd984"), 0.26)
			mat.emission_energy_multiplier = 0.16
		"biscuit":
			mat.albedo_texture = _get_proc_tex(stage, "biscuit")
			mat.roughness = 0.82
			mat.metallic = 0.0
			mat.metallic_specular = 0.12
			mat.clearcoat = 0.0
			mat.clearcoat_roughness = 0.85
			mat.rim = 0.22
			mat.rim_tint = 0.72
			mat.emission = Color(c.r, c.g, c.b, 1.0)
			mat.emission_energy_multiplier = 0.03
		"wood":
			mat.albedo_texture = _get_proc_tex(stage, "wood")
			mat.roughness = 0.60
			mat.metallic = 0.0
			mat.metallic_specular = 0.26
			mat.clearcoat = 0.14
			mat.clearcoat_roughness = 0.46
			mat.rim = 0.18
			mat.rim_tint = 0.58
			mat.emission_energy_multiplier = 0.04
		"leaf":
			mat.albedo_texture = _get_proc_tex(stage, "leaf")
			mat.roughness = 0.46
			mat.metallic = 0.0
			mat.metallic_specular = 0.32
			mat.clearcoat = 0.18
			mat.clearcoat_roughness = 0.38
			mat.rim = 0.28
			mat.rim_tint = 0.48
			mat.emission = c.lerp(Color("#c6f28a"), 0.18)
			mat.emission_energy_multiplier = 0.08
		"frost":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.render_priority = 1
			mat.albedo_color = Color(c.r, c.g, c.b, c.a if c.a < 0.99 else 0.50)
			mat.albedo_texture = _get_proc_tex(stage, "frost")
			mat.roughness = 0.09
			mat.metallic = 0.04
			mat.metallic_specular = 0.92
			mat.clearcoat = 0.94
			mat.clearcoat_roughness = 0.05
			mat.rim = 0.46
			mat.rim_tint = 0.24
			mat.emission = c.lerp(Color("#d8f0ff"), 0.20)
			mat.emission_energy_multiplier = 0.08
		"gloss":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.render_priority = 2
			mat.albedo_color = Color(c.r, c.g, c.b, 0.72)
			mat.albedo_texture = _get_proc_tex(stage, "gummy")
			mat.roughness = 0.08
			mat.metallic = 0.0
			mat.metallic_specular = 0.92
			mat.clearcoat = 0.95
			mat.clearcoat_roughness = 0.05
			mat.rim = 0.18
			mat.rim_tint = 0.18
			mat.emission = Color(c.r, c.g, c.b, 1.0)
			mat.emission_energy_multiplier = 0.22
		"slot":
			mat.albedo_texture = _get_proc_tex(stage, "biscuit")
			mat.roughness = 0.88
			mat.metallic = 0.0
			mat.metallic_specular = 0.06
			mat.clearcoat = 0.0
			mat.clearcoat_roughness = 0.90
			mat.rim = 0.0
			mat.rim_tint = 0.50
			mat.emission_energy_multiplier = 0.0
		_:
			mat.albedo_texture = _get_proc_tex(stage, "gummy")
			mat.roughness = 0.34
			mat.clearcoat = 0.40
			mat.rim = 0.24
			mat.emission_energy_multiplier = 0.08
	cache[key] = mat
	return mat


func _dyn_mat(stage, c: Color, rough: float, emit_energy: float, tex_kind: String = "gummy", rim_amt: float = 0.22) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.clearcoat_enabled = true
	mat.rim_enabled = true
	mat.emission_enabled = true
	mat.albedo_texture = _get_proc_tex(stage, tex_kind)
	mat.albedo_color = Color(c.r, c.g, c.b, 1.0)
	mat.roughness = rough
	mat.metallic = 0.0
	mat.metallic_specular = 0.88
	mat.clearcoat = 0.92
	mat.clearcoat_roughness = 0.07
	# 压低边缘光并向本色靠拢，彻底杜绝浅蓝露珠外轮廓产生白边锯齿晕边
	mat.rim = rim_amt
	mat.rim_tint = 0.72
	mat.emission = _warm_sss(c)
	mat.emission_energy_multiplier = emit_energy
	return mat


func _q(v: float) -> float:
	return roundf(v * 2.0) * 0.5


func _cached_box_mesh(stage, sz: Vector3, bevel: float) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	var qw: float = _q(sz.x)
	var qh: float = _q(sz.y)
	var qd: float = _q(sz.z)
	var min_dim: float = minf(minf(qw, qh), qd)
	var qb: float = _q(clampf(bevel, 0.6, maxf(0.6, min_dim * 0.40)))
	var key: String = "tt_box_%.1f_%.1f_%.1f_%.1f" % [qw, qh, qd, qb]
	if not mdict.has(key):
		mdict[key] = _build_beveled_box_mesh(Vector3(qw, qh, qd), qb)
	if not mdict.has("_tt_box_lru"):
		mdict["_tt_box_lru"] = []
	var lru: Array = mdict["_tt_box_lru"]
	var old_i: int = lru.find(key)
	if old_i >= 0:
		lru.remove_at(old_i)
	lru.append(key)
	while lru.size() > MAX_TOY_BOX_CACHE:
		var evict_key: Variant = lru.pop_front()
		if mdict.has(evict_key):
			mdict.erase(evict_key)
	return mdict[key]


func _build_beveled_box_mesh(size: Vector3, r_in: float) -> ArrayMesh:
	var half: Vector3 = size * 0.5
	var min_h: float = minf(minf(half.x, half.y), half.z)
	var r: float = clampf(r_in, 0.3, maxf(0.3, min_h - 0.05))
	var inner: Vector3 = half - Vector3.ONE * r
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var inv_uv: float = 1.0 / clampf(maxf(size.x, size.y) * 0.36, 54.0, 160.0)
	var inv_hy: float = 1.0 / maxf(half.y, 1.0)
	var inv_h: float = 1.0 / maxf(size.y, 1.0)
	var tall_box: bool = size.y > size.x * 1.35

	for axis in range(3):
		var a: int = (axis + 1) % 3
		var b: int = (axis + 2) % 3
		var ha: float = half[a]
		var hb: float = half[b]
		var stops_a: Array[float] = [
			-ha, -ha + r * 0.16, -ha + r * 0.52, -ha + r,
			ha - r, ha - r * 0.52, ha - r * 0.16, ha
		]
		var stops_b: Array[float] = [
			-hb, -hb + r * 0.16, -hb + r * 0.52, -hb + r,
			hb - r, hb - r * 0.52, hb - r * 0.16, hb
		]
		for side in [-1, 1]:
			var s_f: float = float(side)
			var start: int = pts.size()
			for j in range(8):
				for i in range(8):
					var v: Vector3 = Vector3.ZERO
					v[axis] = half[axis] * s_f
					v[a] = stops_a[i] * s_f
					v[b] = stops_b[j]
					var center: Vector3 = v.clamp(-inner, inner)
					var diff: Vector3 = v - center
					var n: Vector3 = diff.normalized() if diff.length_squared() > 0.00001 else Vector3(
						s_f if axis == 0 else 0.0,
						s_f if axis == 1 else 0.0,
						s_f if axis == 2 else 0.0
					)
					var p: Vector3 = center + n * r
					pts.append(p)
					nrms.append(n)
					var uv: Vector2
					if axis == 2:
						uv = Vector2(-p.y * inv_uv, p.x * inv_uv) if tall_box else Vector2(p.x * inv_uv, -p.y * inv_uv)
					elif axis == 0:
						uv = Vector2(-p.y * inv_uv, p.z * inv_uv) if tall_box else Vector2(p.z * inv_uv, -p.y * inv_uv)
					else:
						uv = Vector2(p.x * inv_uv, p.z * inv_uv)
					uvs.append(uv)
					var ny_mix: float = clampf(p.y * inv_hy * 0.65 + n.y * 0.35, -1.0, 1.0)
					var y_frac: float = clampf((p.y + half.y) * inv_h, 0.0, 1.0)
					var bottom_ao: float = (1.0 - smoothstep(0.0, 0.30, y_frac)) * 0.22
					var bevel_edge: float = 0.09 if (i <= 2 or i >= 5 or j <= 2 or j >= 5) else 0.04
					cols.append(_ao_vertex_color(ny_mix, n.z, bevel_edge, bottom_ao))
					if i < 7 and j < 7:
						var k: int = start + i + j * 8
						idx.append_array(PackedInt32Array([k, k + 8, k + 1, k + 1, k + 8, k + 9]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _build_lathe_mesh(profile: Array, segs: int, uv_around: float, edge_shade: float = 0.07, along_axis_u: bool = true) -> ArrayMesh:
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var rings: int = profile.size()
	var stride: int = segs + 1
	var min_y: float = 1e9
	var max_y: float = -1e9
	for p_raw in profile:
		var pr: Array = p_raw
		var yy: float = float(pr[1])
		min_y = minf(min_y, yy)
		max_y = maxf(max_y, yy)
	var span_y: float = maxf(0.01, max_y - min_y)
	for j in range(rings):
		var pr: Array = profile[j]
		var rad: float = float(pr[0])
		var py: float = float(pr[1])
		var nr: float = float(pr[2])
		var ny: float = float(pr[3])
		var v_uv: float = float(pr[4])
		var y_frac: float = clampf((py - min_y) / span_y, 0.0, 1.0)
		var ny_norm: float = clampf((y_frac * 2.0 - 1.0) * 0.65 + ny * 0.35, -1.0, 1.0)
		var bot_ao: float = (1.0 - smoothstep(0.0, 0.26, y_frac)) * 0.16
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var st: float = sin(theta)
			var ct: float = cos(theta)
			pts.append(Vector3(rad * st, py, rad * ct))
			var n_vec: Vector3 = Vector3(nr * st, ny, nr * ct).normalized()
			nrms.append(n_vec)
			if along_axis_u:
				uvs.append(Vector2(v_uv, u_f * uv_around))
			else:
				uvs.append(Vector2(u_f * uv_around, v_uv))
			cols.append(_ao_vertex_color(ny_norm, n_vec.z, edge_shade, bot_ao))
	for j in range(rings - 1):
		for i in range(segs):
			var k: int = j * stride + i
			idx.append_array(PackedInt32Array([k, k + stride, k + 1, k + 1, k + stride, k + stride + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _ensure_ball_mesh(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_ball"):
		return mdict["tt_ball"]
	var segs: int = 28
	var rings: int = 16
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	for j in range(rings + 1):
		var v_f: float = float(j) / float(rings)
		var phi: float = -PI * 0.5 + PI * v_f
		var cy: float = sin(phi)
		var cr: float = cos(phi)
		var bot_ao: float = (1.0 - smoothstep(-1.0, -0.15, cy)) * 0.16
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var n: Vector3 = Vector3(cr * sin(theta), cy, cr * cos(theta))
			pts.append(n)
			nrms.append(n)
			uvs.append(Vector2(u_f * 2.0, 1.0 - v_f))
			cols.append(_ao_vertex_color(n.y, n.z, 0.08, bot_ao))
	var stride: int = segs + 1
	for j in range(rings):
		for i in range(segs):
			var k: int = j * stride + i
			idx.append_array(PackedInt32Array([k, k + stride, k + 1, k + 1, k + stride, k + stride + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict["tt_ball"] = am
	return am


func _ensure_cyl_mesh(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_cyl"):
		return mdict["tt_cyl"]
	var profile: Array = [
		[0.0, -0.5, 0.0, -1.0, 1.0],
		[0.84, -0.5, 0.0, -1.0, 1.0],
		[0.96, -0.43, 0.707, -0.707, 0.92],
		[1.0, -0.34, 1.0, 0.0, 0.84],
		[1.0, 0.34, 1.0, 0.0, 0.16],
		[0.96, 0.43, 0.707, 0.707, 0.08],
		[0.84, 0.5, 0.0, 1.0, 0.0],
		[0.0, 0.5, 0.0, 1.0, 0.0]
	]
	mdict["tt_cyl"] = _build_lathe_mesh(profile, 24, 1.4, 0.07, true)
	return mdict["tt_cyl"]


func _ensure_torus_mesh(stage) -> ArrayMesh:
	# 单位正对 XY 平面的圆润立环（主半径 0.5，管半径 0.11）
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_torus"):
		return mdict["tt_torus"]
	var maj_r: float = 0.5
	var min_r: float = 0.11
	var maj_segs: int = 28
	var min_segs: int = 12
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var stride: int = min_segs + 1
	for i in range(maj_segs + 1):
		var u_f: float = float(i) / float(maj_segs)
		var u_a: float = TAU * u_f
		var cu: float = cos(u_a)
		var su: float = sin(u_a)
		for j in range(min_segs + 1):
			var v_f: float = float(j) / float(min_segs)
			var v_a: float = TAU * v_f
			var cv: float = cos(v_a)
			var sv: float = sin(v_a)
			var rr: float = maj_r + min_r * cv
			pts.append(Vector3(rr * cu, rr * su, min_r * sv))
			var n_v: Vector3 = Vector3(cv * cu, cv * su, sv).normalized()
			nrms.append(n_v)
			uvs.append(Vector2(u_f * 2.5, v_f))
			var hole_ao: float = lerpf(0.82, 1.02, cv * 0.5 + 0.5)
			var vc: Color = _ao_vertex_color(n_v.y, n_v.z, 0.07)
			cols.append(Color(vc.r * hole_ao, vc.g * hole_ao, vc.b * hole_ao, 1.0))
	for i in range(maj_segs):
		for j in range(min_segs):
			var k: int = i * stride + j
			idx.append_array(PackedInt32Array([k, k + stride, k + 1, k + 1, k + stride, k + stride + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict["tt_torus"] = am
	return am


func _ensure_teardrop_mesh(stage) -> ArrayMesh:
	# 一体成型高平滑度立体水滴旋转体（36×26 细分，最大腹径归一化为 1.0，绝无三球拼接中缝与顶部锯齿）
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_teardrop"):
		return mdict["tt_teardrop"]
	var steps: int = 26
	var raw_r: Array[float] = []
	var raw_y: Array[float] = []
	var max_r: float = 0.001
	for j in range(steps + 1):
		var u: float = float(j) / float(steps)
		var theta: float = u * PI
		# 饱满水滴参数曲线：底圆润（y=-1.04），腰顺滑收窄，顶柔圆收尖（y=+1.28）
		var s: float = sin(theta)
		var c: float = cos(theta)
		var taper: float = 1.0 - 0.36 * u
		var r: float = maxf(0.0, s * pow(maxf(0.0001, 0.5 * (1.0 + c)), 0.34) * 1.12 * taper)
		if j == 0 or j == steps:
			r = 0.0
		var y: float = -c * 1.04 + 0.24 * u * u
		raw_r.append(r)
		raw_y.append(y)
		if r > max_r:
			max_r = r
	for j in range(steps + 1):
		raw_r[j] = raw_r[j] / max_r
	var profile: Array = []
	for j in range(steps + 1):
		var r: float = raw_r[j]
		var y: float = raw_y[j]
		var nr: float = 0.0
		var ny: float = -1.0 if j == 0 else 1.0
		if j > 0 and j < steps:
			var dr: float = raw_r[j + 1] - raw_r[j - 1]
			var dy: float = raw_y[j + 1] - raw_y[j - 1]
			var n2: Vector2 = Vector2(dy, -dr).normalized()
			nr = n2.x
			ny = n2.y
		profile.append([r, y, nr, ny, 1.0 - float(j) / float(steps)])
	mdict["tt_teardrop"] = _build_lathe_mesh(profile, 36, 1.6, 0.05, false)
	return mdict["tt_teardrop"]


func _ensure_dome_mesh(stage) -> ArrayMesh:
	# 玩法 3 晶莹钟形玻璃罩（下半直弧立壁 + 上半圆拱穹顶，完整包覆内部 4:3 绘本四角不穿帮）
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_glass_dome"):
		return mdict["tt_glass_dome"]
	var wall_top: float = 0.45
	var arch_h: float = 1.0 - wall_top
	var profile: Array = []
	for j in range(5):
		var w_u: float = float(j) / 4.0
		var py: float = w_u * wall_top
		var rad: float = lerpf(1.0, 0.985, w_u)
		profile.append([rad, py, 0.999, 0.03, 1.0 - py])
	var dome_steps: int = 14
	for j in range(1, dome_steps + 1):
		var d_u: float = float(j) / float(dome_steps)
		var phi: float = d_u * PI * 0.5
		var rad: float = 0.985 * cos(phi) if j < dome_steps else 0.0
		var py: float = wall_top + arch_h * sin(phi)
		var nr: float = cos(phi) if j < dome_steps else 0.0
		var ny: float = sin(phi) if j < dome_steps else 1.0
		profile.append([rad, py, nr, ny, 1.0 - py])
	mdict["tt_glass_dome"] = _build_lathe_mesh(profile, 36, 1.5, 0.03, false)
	return mdict["tt_glass_dome"]


func _ensure_heart_mesh(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_heart"):
		return mdict["tt_heart"]
	var segs: int = 40
	var outline: Array[Vector2] = []
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		var hx: float = (16.0 * pow(sin(a), 3.0)) / 18.0
		var hy: float = (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 18.0 + 0.08
		outline.append(Vector2(hx, hy))
	var r_steps: Array[float] = [0.24, 0.50, 0.74, 0.90, 1.0]
	var z_steps: Array[float] = [0.50, 0.44, 0.32, 0.16, 0.0]
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	for side_i in [1, -1]:
		var sd: float = float(side_i)
		var center_idx: int = pts.size()
		pts.append(Vector3(0.0, 0.06, 0.54 * sd))
		nrms.append(Vector3(0.0, 0.08, sd).normalized())
		uvs.append(Vector2(0.5, 0.46))
		cols.append(Color(1.05, 1.03, 1.00, 1.0))
		var ring_starts: Array[int] = []
		for ri in range(r_steps.size()):
			ring_starts.append(pts.size())
			var rf: float = r_steps[ri]
			var zf: float = z_steps[ri] * sd
			var slope_xy: float = float(ri + 1) / float(r_steps.size())
			for i in range(segs):
				var p2: Vector2 = outline[i] * rf
				var py: float = p2.y + (1.0 - rf) * 0.06
				pts.append(Vector3(p2.x, py, zf))
				var out_raw: Vector2 = outline[i] - Vector2(0.0, 0.04)
				var out_dir: Vector2 = out_raw.normalized() if out_raw.length_squared() > 0.0001 else Vector2.UP
				var n_vec: Vector3 = Vector3(out_dir.x * slope_xy * 0.74, out_dir.y * slope_xy * 0.74, sd * maxf(0.18, 1.0 - slope_xy * 0.74)).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(0.5 + p2.x * 0.5, 0.5 - py * 0.5))
				var bot_ao: float = (1.0 - smoothstep(-0.9, 0.1, py)) * 0.12
				cols.append(_ao_vertex_color(py, n_vec.z, 0.13 * pow(rf, 1.7), bot_ao))
		var r0: int = ring_starts[0]
		for i in range(segs):
			var a_i: int = r0 + i
			var b_i: int = r0 + ((i + 1) % segs)
			if sd > 0.0:
				idx.append_array(PackedInt32Array([center_idx, a_i, b_i]))
			else:
				idx.append_array(PackedInt32Array([center_idx, b_i, a_i]))
		for ri in range(r_steps.size() - 1):
			var s0: int = ring_starts[ri]
			var s1: int = ring_starts[ri + 1]
			for i in range(segs):
				var ni: int = (i + 1) % segs
				var v00: int = s0 + i
				var v01: int = s0 + ni
				var v10: int = s1 + i
				var v11: int = s1 + ni
				if sd > 0.0:
					idx.append_array(PackedInt32Array([v00, v10, v01, v01, v10, v11]))
				else:
					idx.append_array(PackedInt32Array([v00, v01, v10, v01, v11, v10]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict["tt_heart"] = am
	return am


func _ensure_star_mesh(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_star"):
		return mdict["tt_star"]
	var segs: int = 40
	var outline: Array[Vector2] = []
	var tip_w: Array[float] = []
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		var wave: float = cos(a * 5.0)
		var tw: float = pow(clampf(wave * 0.5 + 0.5, 0.0, 1.0), 1.45)
		var rad: float = lerpf(0.50, 1.0, tw)
		outline.append(Vector2(sin(a) * rad, cos(a) * rad))
		tip_w.append(tw)
	var r_steps: Array[float] = [0.28, 0.60, 0.86, 1.0]
	var z_steps: Array[float] = [0.56, 0.42, 0.22, 0.0]
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	for side_i in [1, -1]:
		var sd: float = float(side_i)
		var center_idx: int = pts.size()
		pts.append(Vector3(0.0, 0.0, 0.64 * sd))
		nrms.append(Vector3(0.0, 0.0, sd))
		uvs.append(Vector2(0.5, 0.5))
		cols.append(Color(1.06, 1.04, 1.00, 1.0))
		var ring_starts: Array[int] = []
		for ri in range(r_steps.size()):
			ring_starts.append(pts.size())
			var rf: float = r_steps[ri]
			var slope_k: float = float(ri + 1) / float(r_steps.size())
			for i in range(segs):
				var p2: Vector2 = outline[i] * rf
				var tw: float = tip_w[i]
				var zf: float = z_steps[ri] * (0.90 + 0.22 * tw) * sd
				pts.append(Vector3(p2.x, p2.y, zf))
				var out_d: Vector2 = outline[i].normalized()
				var n_vec: Vector3 = Vector3(out_d.x * slope_k * 0.72, out_d.y * slope_k * 0.72, sd * maxf(0.18, 1.0 - slope_k * 0.72)).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(0.5 + p2.x * 0.5, 0.5 - p2.y * 0.5))
				cols.append(_ao_vertex_color(p2.y, n_vec.z, 0.12 * pow(rf, 1.6), (1.0 - tw) * 0.08 * rf))
		var r0: int = ring_starts[0]
		for i in range(segs):
			var a_i: int = r0 + i
			var b_i: int = r0 + ((i + 1) % segs)
			if sd > 0.0:
				idx.append_array(PackedInt32Array([center_idx, a_i, b_i]))
			else:
				idx.append_array(PackedInt32Array([center_idx, b_i, a_i]))
		for ri in range(r_steps.size() - 1):
			var s0: int = ring_starts[ri]
			var s1: int = ring_starts[ri + 1]
			for i in range(segs):
				var ni: int = (i + 1) % segs
				var v00: int = s0 + i
				var v01: int = s0 + ni
				var v10: int = s1 + i
				var v11: int = s1 + ni
				if sd > 0.0:
					idx.append_array(PackedInt32Array([v00, v10, v01, v01, v10, v11]))
				else:
					idx.append_array(PackedInt32Array([v00, v01, v10, v01, v11, v10]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict["tt_star"] = am
	return am


func _add_part(parent: Node3D, mesh: Mesh, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


func _sblock(stage, kit: Dictionary, parent: Node3D, at: Vector3, sz: Vector3, c: Color, bevel: float, style: String = "gummy") -> MeshInstance3D:
	var mesh: ArrayMesh = _cached_box_mesh(stage, sz, bevel)
	return _add_part(parent, mesh, at, _mat(stage, kit, c, style))


func _soval(stage, kit: Dictionary, parent: Node3D, at: Vector3, rad: Vector3, c: Color, style: String = "gummy", rot_z: float = 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = _add_part(parent, _ensure_ball_mesh(stage), at, _mat(stage, kit, c, style))
	mi.scale = rad
	mi.rotation.z = rot_z
	return mi


func _scyl(stage, kit: Dictionary, parent: Node3D, at: Vector3, rad_xz: float, height: float, c: Color, style: String = "wood", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = _add_part(parent, _ensure_cyl_mesh(stage), at, _mat(stage, kit, c, style))
	mi.scale = Vector3(rad_xz, height, rad_xz)
	mi.rotation = rot
	return mi


func _storus(stage, kit: Dictionary, parent: Node3D, at: Vector3, diam: float, thick: float, c: Color, style: String = "gold", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = _add_part(parent, _ensure_torus_mesh(stage), at, _mat(stage, kit, c, style))
	mi.scale = Vector3(diam, diam, thick)
	mi.rotation = rot
	return mi


func _sheart(stage, kit: Dictionary, parent: Node3D, at: Vector3, sz: float, c: Color, style: String = "gummy") -> MeshInstance3D:
	var mi: MeshInstance3D = _add_part(parent, _ensure_heart_mesh(stage), at, _mat(stage, kit, c, style))
	mi.scale = Vector3.ONE * sz
	return mi


func _sstar(stage, kit: Dictionary, parent: Node3D, at: Vector3, sz: float, c: Color, style: String = "gold") -> MeshInstance3D:
	var mi: MeshInstance3D = _add_part(parent, _ensure_star_mesh(stage), at, _mat(stage, kit, c, style))
	mi.scale = Vector3(sz, sz, sz * 0.62)
	return mi


func _icing_dot(stage, kit: Dictionary, parent: Node3D, at: Vector3, rad: Vector3, rot_z: float = 0.45) -> MeshInstance3D:
	return _soval(stage, kit, parent, at, rad, C_HIGHLIGHT, "gloss", rot_z)


func _ground_shadow(stage, cx: float, cy: float, rx: float, ry: float, core_a: float = 0.38, soft_a: float = 0.22) -> void:
	# 顺应 stage.gd 左上暖阳主光，采用双层 single 软影（外漫射 + 紧贴接触核），与左右 3D 角色脚影浓度与方向完全统一
	stage.shadows.append([cx + 8.0, cy + 3.0, rx * 1.16, ry * 1.24, soft_a, true])
	stage.shadows.append([cx + 2.0, cy, rx * 0.78, ry * 0.62, core_a, true])


func _add_ground_accent(stage, kit: Dictionary, parent: Node3D, at: Vector3, sc: float, flower_c: Color, zone: int, side_sign: float = 1.0) -> Node3D:
	# 按 30 主题真实地貌分流底座角饰：海港木栈道/室内/沙滩/雪地绝不长绿草
	var toys = stage.toys
	var kind: String = _zone_ground_kind(zone)
	var node: Node3D = toys.group(parent, at)
	match kind:
		"grass":
			# 仅真正绿草坪主题出现带叶脉纹理与 AO 的立体小草与花朵
			_soval(stage, kit, node, Vector3(-11.0, 2.0, -3.0), Vector3(13.0, 9.0, 8.0), C_MEADOW_SHADE, "leaf", 0.40)
			_soval(stage, kit, node, Vector3(11.0, 2.0, -2.0), Vector3(13.0, 9.0, 8.0), C_MEADOW_SHADE, "leaf", -0.40)
			_soval(stage, kit, node, Vector3(0.0, 6.0, 3.0), Vector3(14.0, 10.0, 9.0), C_MEADOW_LIT, "leaf", 0.08)
			_soval(stage, kit, node, Vector3(-7.0 * side_sign, 12.0, 8.0), Vector3(6.2, 6.2, 5.0), flower_c, "gummy")
			_soval(stage, kit, node, Vector3(-7.0 * side_sign, 12.0, 12.0), Vector3(2.8, 2.8, 2.5), C_CREAM, "gold")
			_soval(stage, kit, node, Vector3(9.0 * side_sign, 9.5, 7.0), Vector3(4.2, 4.2, 3.8), C_CREAM, "gummy")
		"harbor":
			# 海港木甲板（心愿远航）：精致盘绳结 + 小贝壳/迷你海星 + 黄铜甲板角钉，绝无绿草
			_storus(stage, kit, node, Vector3(-3.0 * side_sign, 2.0, 2.0), 22.0, 12.0, C_ROPE, "wood", Vector3(1.15, 0.0, 0.12))
			_storus(stage, kit, node, Vector3(-3.0 * side_sign, 6.5, 3.5), 16.0, 9.0, C_ROPE_DEEP, "wood", Vector3(1.15, 0.0, -0.10))
			if side_sign < 0.0:
				var st_m: MeshInstance3D = _sstar(stage, kit, node, Vector3(10.0, 6.5, 9.0), 9.5, C_CORAL.lerp(C_HONEY, 0.35), "gummy")
				st_m.rotation = Vector3(-0.35, 0.18, 0.25)
			else:
				_soval(stage, kit, node, Vector3(-9.0, 5.5, 8.5), Vector3(9.0, 7.0, 6.5), C_SHELL, "biscuit", -0.22)
				_soval(stage, kit, node, Vector3(-9.0, 1.5, 12.0), Vector3(4.5, 3.2, 3.5), C_PINK.lerp(C_SHELL, 0.55), "gummy")
		"beach":
			# 夏日海湾沙滩：温暖贝壳、海星与圆润浅海石
			_soval(stage, kit, node, Vector3(-8.0, 1.5, 0.0), Vector3(12.0, 6.5, 9.0), C_CUSTARD, "biscuit", 0.12)
			var star_b: MeshInstance3D = _sstar(stage, kit, node, Vector3(6.0 * side_sign, 6.5, 8.0), 10.5, C_CORAL.lerp(C_HONEY, 0.28), "gummy")
			star_b.rotation = Vector3(-0.32, 0.0, -0.22 * side_sign)
			_soval(stage, kit, node, Vector3(-8.0 * side_sign, 7.0, 7.0), Vector3(7.5, 6.0, 5.5), C_SHELL, "biscuit", 0.28)
		"snow":
			# 冬雪小镇：柔和圆润小雪团与浅冰晶卵石
			_soval(stage, kit, node, Vector3(-7.0, 3.0, 0.0), Vector3(13.0, 8.5, 9.0), C_SNOW_PUFF, "biscuit", 0.14)
			_soval(stage, kit, node, Vector3(8.0, 4.5, 4.0), Vector3(10.5, 7.5, 8.0), C_SNOW_PUFF.lerp(C_GLASS_TINT, 0.22), "biscuit", -0.18)
			_soval(stage, kit, node, Vector3(0.0, 9.0, 8.0), Vector3(6.5, 5.5, 5.5), C_SNOW_PUFF, "biscuit")
		"moon":
			# 月亮山谷蓝紫草地：星光淡紫小花与月光晶石
			_soval(stage, kit, node, Vector3(-9.0, 2.5, -2.0), Vector3(12.0, 8.0, 8.0), Color("#7886c9"), "leaf", 0.34)
			_soval(stage, kit, node, Vector3(9.0, 2.5, -1.0), Vector3(12.0, 8.0, 8.0), Color("#8a98da"), "leaf", -0.34)
			_sstar(stage, kit, node, Vector3(0.0, 10.0, 8.0), 8.2, C_HONEY, "gold")
			_soval(stage, kit, node, Vector3(-7.0 * side_sign, 9.0, 7.0), Vector3(5.0, 5.0, 4.5), C_MOON_PETAL, "gummy")
		_:
			# 室内木地板 / 瓷砖 / 石板广场：精致圆润黄铜木质角护脚，不生任何杂草
			_scyl(stage, kit, node, Vector3(0.0, 3.0, 0.0), 10.5, 7.5, C_WOOD_DEEP, "wood")
			_scyl(stage, kit, node, Vector3(0.0, 7.0, 1.5), 7.2, 4.5, C_BRASS, "gold")
	node.scale = Vector3.ONE * sc
	return node


func _add_flower(stage, kit: Dictionary, parent: Node3D, at: Vector3, petal_c: Color, core_c: Color, sc: float) -> Node3D:
	var fl: Node3D = stage.toys.group(parent, at)
	for i in range(6):
		var a: float = float(i) * TAU / 6.0
		_soval(stage, kit, fl, Vector3(sin(a) * 19.0, cos(a) * 19.0, 0.0), Vector3(13.5, 17.5, 10.5), petal_c, "gummy", -a)
	_soval(stage, kit, fl, Vector3(0.0, 0.0, 9.0), Vector3(13.5, 13.5, 10.5), core_c, "gold")
	_icing_dot(stage, kit, fl, Vector3(-4.0, 5.0, 18.0), Vector3(4.0, 2.8, 2.0), 0.4)
	fl.scale = Vector3.ONE * sc
	return fl


func _add_spark_star(stage, kit: Dictionary, parent: Node3D, at: Vector3, c: Color, sc: float) -> Node3D:
	var st: Node3D = stage.toys.group(parent, at)
	_sstar(stage, kit, st, Vector3.ZERO, 36.0, c, "gold")
	_icing_dot(stage, kit, st, Vector3(-5.0, 6.0, 19.0), Vector3(5.5, 3.6, 2.8), 0.45)
	st.scale = Vector3.ONE * sc
	return st


func _add_mail_envelope(stage, kit: Dictionary, parent: Node3D, wax_c: Color, trim_c: Color, body_c: Color, card_mode: int = 0) -> Node3D:
	# card_mode: 0 = 投递演出信封背面；1 = 降级邮票明信片；2 = 玩法 4 4:3 绘本明信片
	var mail: Node3D = stage.toys.group(parent)
	if card_mode == 2:
		# 立体厚边绘本明信片：实木背托 + 奶酥纸卡 + 内凹铜线画窗 + 右侧航空小邮票与立体火漆红心
		_sblock(stage, kit, mail, Vector3(0.0, -5.0, -9.0), Vector3(212.0, 154.0, 22.0), C_WOOD, 16.0, "wood")
		_sblock(stage, kit, mail, Vector3(0.0, -2.0, -3.0), Vector3(206.0, 148.0, 18.0), C_WOOD_LIGHT, 14.0, "wood")
		_sblock(stage, kit, mail, Vector3(0.0, 1.0, 4.0), Vector3(198.0, 140.0, 14.0), body_c, 12.0, "biscuit")
		# 左中微微下凹的 4:3 绘本装裱画窗
		_sblock(stage, kit, mail, Vector3(-10.0, 0.0, 10.0), Vector3(156.0, 119.0, 5.5), C_BRASS, 9.0, "gold")
		_sblock(stage, kit, mail, Vector3(-10.0, 0.0, 12.0), Vector3(150.0, 113.0, 3.2), C_IVORY_3D, 7.0, "biscuit")
		# 右侧独立明信片副栏：上方航空小邮票饰条 + 中下立体红心火漆印
		_sblock(stage, kit, mail, Vector3(81.0, 36.0, 12.0), Vector3(19.0, 25.0, 4.5), trim_c, 4.0, "gummy")
		_sblock(stage, kit, mail, Vector3(81.0, 36.0, 14.5), Vector3(13.0, 18.0, 2.8), C_CREAM, 2.5, "biscuit")
		_sblock(stage, kit, mail, Vector3(81.0, 10.0, 12.0), Vector3(18.0, 4.5, 2.6), C_BRASS, 1.8, "gold")
		_sblock(stage, kit, mail, Vector3(81.0, 1.0, 12.0), Vector3(14.0, 3.5, 2.4), C_WOOD_LIGHT, 1.4, "wood")
		_sheart(stage, kit, mail, Vector3(81.0, -25.0, 16.0), 13.5, wax_c, "gummy")
		_icing_dot(stage, kit, mail, Vector3(77.5, -20.5, 22.0), Vector3(3.0, 2.0, 1.6), 0.4)
		return mail

	_sblock(stage, kit, mail, Vector3(0.0, -4.0, -8.0), Vector3(194.0, 136.0, 24.0), C_WOOD, 15.0, "wood")
	_sblock(stage, kit, mail, Vector3(0.0, 1.0, 3.0), Vector3(186.0, 126.0, 15.0), body_c, 12.0, "biscuit")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_sblock(stage, kit, mail, Vector3(sx * 68.0, 49.0, 12.0), Vector3(26.0, 7.0, 4.5), trim_c, 3.0, "gummy")
		_sblock(stage, kit, mail, Vector3(sx * 68.0, -49.0, 12.0), Vector3(26.0, 7.0, 4.5), C_HONEY, 3.0, "gold")
	if card_mode == 1:
		_sblock(stage, kit, mail, Vector3(0.0, 4.0, 10.0), Vector3(96.0, 92.0, 5.0), C_CUSTARD, 12.0, "biscuit")
		_sblock(stage, kit, mail, Vector3(0.0, 4.0, 12.0), Vector3(88.0, 84.0, 3.5), C_IVORY_3D, 9.0, "biscuit")
		_sheart(stage, kit, mail, Vector3(67.0, -24.0, 16.0), 14.0, wax_c, "gummy")
		_icing_dot(stage, kit, mail, Vector3(63.0, -19.0, 22.0), Vector3(3.5, 2.2, 1.8), 0.4)
	else:
		# 投递演出信封背面：经典 V 形翻盖折痕 + 立体红心火漆印
		for s_idx in range(2):
			var sx: float = -1.0 if s_idx == 0 else 1.0
			var crease: MeshInstance3D = _sblock(stage, kit, mail, Vector3(sx * 43.0, 22.0, 12.0), Vector3(98.0, 5.0, 4.5), C_WOOD_LIGHT, 2.2, "wood")
			crease.rotation.z = sx * 0.50
		_sheart(stage, kit, mail, Vector3(0.0, -26.0, 18.0), 19.0, wax_c, "gummy")
		_icing_dot(stage, kit, mail, Vector3(-5.0, -20.0, 25.0), Vector3(4.2, 2.6, 2.0), 0.4)
	_icing_dot(stage, kit, mail, Vector3(-58.0, 36.0, 13.0), Vector3(13.0, 4.2, 2.4), 0.15)
	return mail


func _make_burst_items(stage, kit: Dictionary, parent: Node3D, pal: Dictionary, count: int) -> Array:
	var items: Array = []
	var colors: Array = [C_HONEY, pal["tone"], pal["accent"], C_PINK, C_MINT, C_BISCUIT]
	for i in range(count):
		var c: Color = colors[i % colors.size()]
		var node: Node3D
		if i % 3 == 0:
			node = _add_spark_star(stage, kit, parent, Vector3.ZERO, c, 0.54)
		elif i % 3 == 1:
			node = _add_flower(stage, kit, parent, Vector3.ZERO, c, C_HONEY, 0.70)
		else:
			var h_grp: Node3D = stage.toys.group(parent)
			_sheart(stage, kit, h_grp, Vector3.ZERO, 22.0, c, "gummy")
			node = h_grp
		node.visible = false
		items.append(node)
	return items


func _pose_burst_items(items: Array, center_pos: Vector3, prog: float, t: float, rx: float, ry: float, motion: bool) -> void:
	var n: int = items.size()
	if n <= 0:
		return
	var show: bool = prog > 0.01
	var spread: float = smoothstep(0.0, 0.75, prog) if motion else 1.0
	var pop: float = sin(minf(prog * 1.4, 1.0) * PI * 0.5) if motion else 1.0
	for i in range(n):
		var node: Node3D = items[i]
		node.visible = show
		if not show:
			continue
		var base_a: float = float(i) * TAU / float(n) - PI * 0.5
		var angle: float = base_a + (t * 0.45 if motion else 0.0)
		var r_wave: float = 1.0 + (0.06 * sin(t * 4.0 + float(i) * 1.3) if motion else 0.0)
		var ox: float = cos(angle) * rx * spread * r_wave
		var oy: float = sin(angle) * ry * spread * r_wave
		node.position = center_pos + Vector3(ox, oy, 110.0 + float(i % 3) * 14.0)
		var sc: float = (0.45 + 0.45 * pop) * (0.92 + 0.14 * sin(t * 5.0 + float(i)) if motion else 1.0)
		node.scale = Vector3.ONE * sc
		node.rotation.z = sin(t * 3.0 + float(i)) * 0.28 if motion else 0.15 * sin(float(i))
		node.rotation.y = sin(t * 2.4 + float(i) * 0.9) * 0.35 if motion else 0.0


# ==============================================================================
# 统一邮筒躯干构建器（玩法 4 与 send 投递演出共用同一主题设计语言，消除割裂）
# ==============================================================================

func _mb_ensure_barrel_mesh(stage) -> ArrayMesh:
	# 邮筒专属弧面圆角柱体（超椭圆截面 p=2.8，正交镜头下自然呈现圆柱烤漆明暗转折与上下接触 AO）
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_mb_barrel"):
		return mdict["tt_mb_barrel"]
	var segs: int = 36
	var p_exp: float = 2.8
	var inv_e: float = 2.0 / p_exp
	var grad_e: float = 2.0 - inv_e
	var rings_data: Array = [
		[0.0, -0.50, 0.0, -1.0, 1.0, 0.24],
		[0.86, -0.50, 0.0, -1.0, 0.96, 0.24],
		[0.97, -0.46, 0.64, -0.77, 0.90, 0.22],
		[1.00, -0.38, 1.0, 0.0, 0.80, 0.16],
		[1.015, 0.00, 1.0, 0.0, 0.50, 0.02],
		[1.00, 0.38, 1.0, 0.0, 0.20, 0.06],
		[0.97, 0.46, 0.64, 0.77, 0.10, 0.14],
		[0.86, 0.50, 0.0, 1.0, 0.04, 0.16],
		[0.0, 0.50, 0.0, 1.0, 0.0, 0.16]
	]
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var rings: int = rings_data.size()
	var stride: int = segs + 1
	for j in range(rings):
		var rd: Array = rings_data[j]
		var r_mul: float = float(rd[0])
		var py: float = float(rd[1])
		var nr_v: float = float(rd[2])
		var ny_v: float = float(rd[3])
		var v_uv: float = float(rd[4])
		var ring_ao: float = float(rd[5])
		var ny_mix: float = clampf(py * 1.15 + ny_v * 0.35, -1.0, 1.0)
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var st: float = sin(theta)
			var ct: float = cos(theta)
			var sx: float = signf(st) * pow(absf(st), inv_e)
			var sz: float = signf(ct) * pow(absf(ct), inv_e)
			pts.append(Vector3(0.5 * r_mul * sx, py, 0.5 * r_mul * sz))
			var gx: float = signf(st) * pow(absf(st), grad_e)
			var gz: float = signf(ct) * pow(absf(ct), grad_e)
			var g_len: float = sqrt(gx * gx + gz * gz)
			var nxh: float = (gx / g_len) if g_len > 0.0001 else st
			var nzh: float = (gz / g_len) if g_len > 0.0001 else ct
			var n_vec: Vector3 = Vector3(nxh * nr_v, ny_v, nzh * nr_v).normalized()
			nrms.append(n_vec)
			uvs.append(Vector2(u_f * 1.6, v_uv))
			# 顺应左上主暖阳微烘弧面受光与右侧柔影，强化圆柱实感
			var side_shade: float = clampf(-n_vec.x * 0.055, -0.055, 0.045)
			var base_c: Color = _ao_vertex_color(ny_mix, n_vec.z, 0.09, ring_ao)
			cols.append(Color(
				clampf(base_c.r + side_shade, 0.52, 1.06),
				clampf(base_c.g + side_shade * 0.90, 0.47, 1.04),
				clampf(base_c.b + side_shade * 0.72, 0.43, 1.01),
				1.0
			))
	for j in range(rings - 1):
		for i in range(segs):
			var k: int = j * stride + i
			idx.append_array(PackedInt32Array([k, k + stride, k + 1, k + 1, k + stride, k + stride + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict["tt_mb_barrel"] = am
	return am


func _mb_ensure_dome_mesh(stage) -> ArrayMesh:
	# 邮筒专属圆拱烤漆穹顶（带底沿微卷金属檐唇，靠真实曲面法线自然受光，告别假高光贴片）
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("tt_mb_dome"):
		return mdict["tt_mb_dome"]
	var profile: Array = [
		[0.0, 0.0, 0.0, -1.0, 1.0],
		[0.98, 0.0, 0.0, -1.0, 0.98],
		[1.035, 0.045, 0.96, -0.28, 0.94],
		[1.025, 0.105, 0.98, 0.18, 0.89]
	]
	var dome_steps: int = 16
	for j in range(1, dome_steps + 1):
		var u: float = float(j) / float(dome_steps)
		var phi: float = u * PI * 0.5
		var rad: float = cos(phi) if j < dome_steps else 0.0
		var py: float = 0.105 + 0.895 * sin(phi)
		var nr: float = cos(phi) if j < dome_steps else 0.0
		var ny: float = sin(phi) if j < dome_steps else 1.0
		profile.append([rad, py, nr, ny, 1.0 - py])
	mdict["tt_mb_dome"] = _build_lathe_mesh(profile, 36, 1.6, 0.06, false)
	return mdict["tt_mb_dome"]


func _mb_ground_shadow(stage, cx: float, cy: float, rx: float, ry: float, scale_a: float = 1.0) -> void:
	# 与角色三层脚影方向及浓度对齐的邮筒/底座专属接地软影（偏右下暖阳投影 + 中层柔聚 + 紧贴接触核）
	var a_k: float = clampf(scale_a, 0.0, 1.2)
	if a_k <= 0.01:
		return
	stage.shadows.append([cx + 12.0, cy + 4.5, rx * 1.20, ry * 1.28, 0.24 * a_k, true, 1])
	stage.shadows.append([cx + 4.0, cy + 1.5, rx * 0.94, ry * 0.86, 0.30 * a_k, true, 2])
	stage.shadows.append([cx + 1.5, cy, rx * 0.78, ry * 0.56, 0.44 * a_k, true, 3])


func _build_unified_mailbox(stage, kit: Dictionary, parent: Node3D, pal: Dictionary, scale_f: float, for_send: bool, zone: int) -> Dictionary:
	# 邮筒统一语言：三阶实木黄铜基座 + 立体弧面烤漆筒身 + 精工圆拱顶与波浪铜檐 + 宽深防雨投递槽 + 双轴翻盖门 + 工整侧旗
	var toys = stage.toys
	var barrel_mesh: ArrayMesh = _mb_ensure_barrel_mesh(stage)
	var dome_mesh: ArrayMesh = _mb_ensure_dome_mesh(stage)
	var pal_tone: Color = pal["tone"]
	var pal_accent: Color = pal["accent"]
	var box_main: Color = pal_tone.lerp(C_CORAL, 0.18) if not for_send else pal_tone
	var box_rib: Color = box_main.lerp(C_BISCUIT, 0.30)
	# play4 与 send 保持清亮同款双拼烤漆配色（避免补色混出脏泥棕顶盖）
	var roof_c: Color = pal_accent.lerp(C_CREAM, 0.04)
	var flag_face_c: Color = C_CORAL.lerp(pal_tone, 0.28)
	var body_base_y: float = -114.0 * scale_f

	var base_grp: Node3D = toys.group(parent, Vector3(0.0, -134.0 * scale_f, -4.0 * scale_f))
	# 三阶实木与拉丝黄铜接地基座（底沿收在 -154 * scale_f，稳稳扎根草地并预留手机底栏安全净空）
	_sblock(stage, kit, base_grp, Vector3(0.0, -8.0 * scale_f, -4.0 * scale_f), Vector3(222.0 * scale_f, 24.0 * scale_f, 124.0 * scale_f), C_WOOD_DEEP, 11.0 * scale_f, "wood")
	_sblock(stage, kit, base_grp, Vector3(0.0, 8.5 * scale_f, -1.0 * scale_f), Vector3(206.0 * scale_f, 18.0 * scale_f, 114.0 * scale_f), C_WOOD_LIGHT, 8.5 * scale_f, "wood")
	_sblock(stage, kit, base_grp, Vector3(0.0, -4.0 * scale_f, 54.0 * scale_f), Vector3(168.0 * scale_f, 12.0 * scale_f, 14.0 * scale_f), C_WOOD, 5.0 * scale_f, "wood")
	_sblock(stage, kit, base_grp, Vector3(0.0, 18.0 * scale_f, 1.0 * scale_f), Vector3(196.0 * scale_f, 7.0 * scale_f, 106.0 * scale_f), C_BRASS, 3.0 * scale_f, "gold")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_soval(stage, kit, base_grp, Vector3(sx * 82.0 * scale_f, -4.0 * scale_f, 58.0 * scale_f), Vector3(4.6 * scale_f, 4.6 * scale_f, 3.4 * scale_f), C_BRASS, "gold")

	# 按真实地貌配底座角饰（草坪才长花草，海港用绳结/海星，室内/石板用黄铜护脚）
	var bushes: Array = []
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		if for_send:
			var deco: Node3D = _build_send_side_ornament(stage, kit, base_grp, Vector3(sx * 124.0 * scale_f, 8.0 * scale_f, 20.0 * scale_f), sx, pal, zone)
			bushes.append(deco)
		else:
			_add_ground_accent(stage, kit, base_grp, Vector3(sx * 116.0 * scale_f, -14.0 * scale_f, 24.0 * scale_f), 0.84 * scale_f, C_HONEY if s_idx == 0 else pal["accent"], zone, sx)

	# 邮筒本体枢轴挂在底座顶面（y = -114 * scale_f），便于落地挤压弹跳不脱脚
	var body_grp: Node3D = toys.group(parent, Vector3(0.0, body_base_y, 0.0))

	# 弧面立体烤漆筒身 + 底部包绕式黄铜防撞裙箍 + 贴合弧面的左右立柱饰筋与铆钉
	var barrel_mi: MeshInstance3D = _add_part(body_grp, barrel_mesh, Vector3(0.0, 99.0 * scale_f, 0.0), _mat(stage, kit, box_main, "gummy"))
	barrel_mi.scale = Vector3(204.0 * scale_f, 198.0 * scale_f, 114.0 * scale_f)
	var skirt_wood: MeshInstance3D = _add_part(body_grp, barrel_mesh, Vector3(0.0, 7.5 * scale_f, 0.0), _mat(stage, kit, C_WOOD, "wood"))
	skirt_wood.scale = Vector3(211.0 * scale_f, 15.0 * scale_f, 120.0 * scale_f)
	var skirt_brass: MeshInstance3D = _add_part(body_grp, barrel_mesh, Vector3(0.0, 16.5 * scale_f, 0.0), _mat(stage, kit, C_BRASS, "gold"))
	skirt_brass.scale = Vector3(208.0 * scale_f, 5.5 * scale_f, 117.0 * scale_f)
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var rib_mi: MeshInstance3D = _sblock(stage, kit, body_grp, Vector3(sx * 82.0 * scale_f, 96.0 * scale_f, 43.0 * scale_f), Vector3(10.0 * scale_f, 146.0 * scale_f, 10.0 * scale_f), box_rib, 4.5 * scale_f, "gummy")
		rib_mi.rotation.y = sx * 0.42
		_soval(stage, kit, body_grp, Vector3(sx * 82.0 * scale_f, 30.0 * scale_f, 49.5 * scale_f), Vector3(4.2 * scale_f, 4.2 * scale_f, 3.2 * scale_f), C_BRASS, "gold")
		_soval(stage, kit, body_grp, Vector3(sx * 82.0 * scale_f, 164.0 * scale_f, 49.5 * scale_f), Vector3(4.2 * scale_f, 4.2 * scale_f, 3.2 * scale_f), C_BRASS, "gold")

	# 精工圆拱烤漆穹顶（真实三维曲面高光，零假高光贴片）
	var dome_mi: MeshInstance3D = _add_part(body_grp, dome_mesh, Vector3(0.0, 195.0 * scale_f, -2.0 * scale_f), _mat(stage, kit, roof_c, "gummy"))
	dome_mi.scale = Vector3(106.0 * scale_f, 70.0 * scale_f, 62.0 * scale_f)

	# 沿筒肩弧面完整包绕的立体波浪檐 + 拉丝黄铜腰箍 + 弧面镶嵌黄铜铆钉珠（严格在投递槽上方，零遮槽）
	var eave_wood: MeshInstance3D = _add_part(body_grp, barrel_mesh, Vector3(0.0, 194.0 * scale_f, 0.0), _mat(stage, kit, C_WOOD_LIGHT, "wood"))
	eave_wood.scale = Vector3(216.0 * scale_f, 14.0 * scale_f, 126.0 * scale_f)
	var eave_cream: MeshInstance3D = _add_part(body_grp, barrel_mesh, Vector3(0.0, 197.5 * scale_f, 0.0), _mat(stage, kit, C_BISCUIT, "biscuit"))
	eave_cream.scale = Vector3(212.0 * scale_f, 8.5 * scale_f, 122.0 * scale_f)
	var eave_brass: MeshInstance3D = _add_part(body_grp, barrel_mesh, Vector3(0.0, 186.8 * scale_f, 0.0), _mat(stage, kit, C_BRASS, "gold"))
	eave_brass.scale = Vector3(210.0 * scale_f, 6.0 * scale_f, 120.0 * scale_f)
	for k in range(5):
		var ex_norm: float = (float(k) - 2.0) * 0.36
		var ex: float = ex_norm * 105.0 * scale_f
		var ez: float = 61.5 * scale_f * pow(maxf(0.0, 1.0 - pow(absf(ex_norm), 2.8)), 1.0 / 2.8)
		_soval(stage, kit, body_grp, Vector3(ex, 187.5 * scale_f, ez), Vector3(7.4 * scale_f, 5.8 * scale_f, 5.4 * scale_f), C_HONEY if k % 2 == 0 else C_BISCUIT, "gold" if k % 2 == 0 else "biscuit")

	# 顶冠饰件（send 放旋转大金星配精雕黄铜座，play4 放双阶黄铜顶冠珠，风格一脉相承）
	var topper: Node3D
	if for_send:
		_scyl(stage, kit, body_grp, Vector3(0.0, 265.0 * scale_f, 0.0), 17.0 * scale_f, 7.0 * scale_f, C_GOLD_DEEP, "gold")
		topper = _add_spark_star(stage, kit, body_grp, Vector3(0.0, 284.0 * scale_f, 4.0 * scale_f), C_HONEY, 0.66 * scale_f)
	else:
		topper = toys.group(body_grp, Vector3(0.0, 265.0 * scale_f, 0.0))
		_scyl(stage, kit, topper, Vector3(0.0, -1.5 * scale_f, 0.0), 18.0 * scale_f, 6.5 * scale_f, C_GOLD_DEEP, "gold")
		_scyl(stage, kit, topper, Vector3(0.0, 3.5 * scale_f, 0.0), 12.5 * scale_f, 6.5 * scale_f, C_BRASS, "gold")
		_soval(stage, kit, topper, Vector3(0.0, 13.5 * scale_f, 0.0), Vector3(15.5 * scale_f, 15.5 * scale_f, 15.5 * scale_f), C_HONEY, "gold")

	# 下方立体黄铜包边铭牌（紧贴前鼓弧面，带四角小铜钉与浮雕爱心）
	_sblock(stage, kit, body_grp, Vector3(0.0, 50.0 * scale_f, 53.5 * scale_f), Vector3(132.0 * scale_f, 42.0 * scale_f, 18.0 * scale_f), C_WOOD_DEEP, 10.0 * scale_f, "wood")
	_sblock(stage, kit, body_grp, Vector3(0.0, 50.0 * scale_f, 56.5 * scale_f), Vector3(126.0 * scale_f, 38.0 * scale_f, 14.0 * scale_f), C_BRASS, 9.0 * scale_f, "gold")
	_sblock(stage, kit, body_grp, Vector3(0.0, 50.0 * scale_f, 61.0 * scale_f), Vector3(112.0 * scale_f, 28.0 * scale_f, 8.0 * scale_f), C_BISCUIT, 7.0 * scale_f, "biscuit")
	_sheart(stage, kit, body_grp, Vector3(0.0, 50.0 * scale_f, 66.0 * scale_f), 11.2 * scale_f, pal["accent"] if for_send else C_HONEY, "gummy" if for_send else "gold")
	for sx_i in range(2):
		var sx: float = -1.0 if sx_i == 0 else 1.0
		for sy_i in range(2):
			var sy: float = -1.0 if sy_i == 0 else 1.0
			_soval(stage, kit, body_grp, Vector3(sx * 54.0 * scale_f, (50.0 + sy * 11.5) * scale_f, 64.5 * scale_f), Vector3(2.8 * scale_f, 2.8 * scale_f, 2.2 * scale_f), C_HONEY, "gold")

	# 宽阔立体的防雨投递口深槽（槽宽 152，匹配信封宽度比例；带外探遮雨眉檐、深黑内腔、槽框铆钉与暖金导光条）
	var slot_y: float = 154.0 * scale_f
	_sblock(stage, kit, body_grp, Vector3(0.0, slot_y, 50.5 * scale_f), Vector3(172.0 * scale_f, 54.0 * scale_f, 24.0 * scale_f), C_WOOD_DEEP, 12.0 * scale_f, "wood")
	_sblock(stage, kit, body_grp, Vector3(0.0, slot_y, 55.0 * scale_f), Vector3(166.0 * scale_f, 49.0 * scale_f, 18.0 * scale_f), C_BRASS, 10.5 * scale_f, "gold")
	_sblock(stage, kit, body_grp, Vector3(0.0, slot_y, 57.5 * scale_f), Vector3(154.0 * scale_f, 40.0 * scale_f, 16.0 * scale_f), C_BERRY_DARK, 8.5 * scale_f, "slot")
	# 槽口顶部前探立体金属遮雨小檐（营造真实深槽上缘立体阴影）
	_sblock(stage, kit, body_grp, Vector3(0.0, slot_y + 25.5 * scale_f, 62.5 * scale_f), Vector3(172.0 * scale_f, 9.5 * scale_f, 18.0 * scale_f), C_BRASS, 4.2 * scale_f, "gold")
	_sblock(stage, kit, body_grp, Vector3(0.0, slot_y + 21.5 * scale_f, 63.0 * scale_f), Vector3(162.0 * scale_f, 4.0 * scale_f, 14.0 * scale_f), C_WOOD_DEEP, 1.8 * scale_f, "wood")
	var slot_glow_mat: StandardMaterial3D = _dyn_mat(stage, C_HONEY, 0.22, 0.28, "gold", 0.26)
	var slot_glow: MeshInstance3D = _add_part(body_grp, _cached_box_mesh(stage, Vector3(136.0 * scale_f, 7.5 * scale_f, 4.0), 3.0), Vector3(0.0, slot_y - 11.5 * scale_f, 65.5 * scale_f), slot_glow_mat)
	slot_glow.visible = true

	# 左右双侧拉丝黄铜圆柱合页转轴（将翻盖门机械铰接在投递口下唇外沿）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_scyl(stage, kit, body_grp, Vector3(sx * 60.0 * scale_f, slot_y - 24.5 * scale_f, 65.5 * scale_f), 5.2 * scale_f, 22.0 * scale_f, C_GOLD_DEEP, "gold", Vector3(0.0, 0.0, PI * 0.5))
		_soval(stage, kit, body_grp, Vector3(sx * 72.0 * scale_f, slot_y - 24.5 * scale_f, 65.5 * scale_f), Vector3(4.5 * scale_f, 4.5 * scale_f, 4.5 * scale_f), C_HONEY, "gold")

	# 可翻转立体邮筒门板（黄铜外框 + 烤漆正面 + 奶油衬里内滑板，打开呈金属托信舌板、关闭显精致金心门）
	var door: Node3D = toys.group(body_grp, Vector3(0.0, slot_y - 24.5 * scale_f, 66.0 * scale_f))
	_sblock(stage, kit, door, Vector3(0.0, 24.5 * scale_f, -1.0 * scale_f), Vector3(158.0 * scale_f, 47.0 * scale_f, 11.0 * scale_f), C_BRASS, 9.5 * scale_f, "gold")
	_sblock(stage, kit, door, Vector3(0.0, 24.5 * scale_f, 2.5 * scale_f), Vector3(148.0 * scale_f, 39.0 * scale_f, 8.0 * scale_f), roof_c, 8.0 * scale_f, "gummy")
	_sblock(stage, kit, door, Vector3(0.0, 24.5 * scale_f, -5.0 * scale_f), Vector3(146.0 * scale_f, 37.0 * scale_f, 4.5 * scale_f), C_BISCUIT, 6.5 * scale_f, "biscuit")
	_sblock(stage, kit, door, Vector3(0.0, 24.5 * scale_f, 5.8 * scale_f), Vector3(132.0 * scale_f, 30.0 * scale_f, 5.0 * scale_f), C_BISCUIT, 6.5 * scale_f, "biscuit")
	var door_heart: MeshInstance3D = _sheart(stage, kit, door, Vector3(0.0, 24.5 * scale_f, 10.5 * scale_f), 15.5 * scale_f, C_HONEY, "gold")
	var door_heart_hl: MeshInstance3D = _icing_dot(stage, kit, door, Vector3(-4.5 * scale_f, 29.5 * scale_f, 16.5 * scale_f), Vector3(3.8 * scale_f, 2.4 * scale_f, 1.6 * scale_f), 0.4)

	# 右侧精修黄铜邮递信号小旗（带紧贴弧壁的法兰安装座 + 球顶旗杆 + 双夹环 + 铜框烤漆旗牌 + 端正对称金星徽）
	_scyl(stage, kit, body_grp, Vector3(101.0 * scale_f, 108.0 * scale_f, 4.0 * scale_f), 14.5 * scale_f, 10.0 * scale_f, C_GOLD_DEEP, "gold", Vector3(PI * 0.5, 0.0, 0.0))
	_scyl(stage, kit, body_grp, Vector3(101.0 * scale_f, 108.0 * scale_f, 9.0 * scale_f), 10.5 * scale_f, 7.0 * scale_f, C_BRASS, "gold", Vector3(PI * 0.5, 0.0, 0.0))
	var flag: Node3D = toys.group(body_grp, Vector3(104.0 * scale_f, 108.0 * scale_f, 11.0 * scale_f))
	_soval(stage, kit, flag, Vector3(0.0, 0.0, 3.0 * scale_f), Vector3(8.2 * scale_f, 8.2 * scale_f, 7.2 * scale_f), C_HONEY, "gold")
	_scyl(stage, kit, flag, Vector3(0.0, 37.0 * scale_f, 0.0), 4.4 * scale_f, 74.0 * scale_f, C_BRASS, "gold")
	_soval(stage, kit, flag, Vector3(0.0, 75.5 * scale_f, 0.0), Vector3(7.4 * scale_f, 7.4 * scale_f, 7.4 * scale_f), C_HONEY, "gold")
	# 两枚紧扣旗杆与旗牌的黄铜连接套环
	_scyl(stage, kit, flag, Vector3(0.0, 44.0 * scale_f, 0.0), 6.2 * scale_f, 6.0 * scale_f, C_GOLD_DEEP, "gold")
	_scyl(stage, kit, flag, Vector3(0.0, 62.0 * scale_f, 0.0), 6.2 * scale_f, 6.0 * scale_f, C_GOLD_DEEP, "gold")
	# 立体双层铜边烤漆旗牌 + 旋转对称圆托金星徽（水平收起 -1.57 与竖直举起 0.0 均端正工整）
	_sblock(stage, kit, flag, Vector3(24.0 * scale_f, 53.0 * scale_f, 0.0), Vector3(46.0 * scale_f, 34.0 * scale_f, 8.5 * scale_f), C_BRASS, 7.0 * scale_f, "gold")
	_sblock(stage, kit, flag, Vector3(24.0 * scale_f, 53.0 * scale_f, 0.0), Vector3(38.0 * scale_f, 26.0 * scale_f, 10.5 * scale_f), flag_face_c, 5.5 * scale_f, "gummy")
	for side_z in [-1.0, 1.0]:
		var sz_f: float = float(side_z)
		_scyl(stage, kit, flag, Vector3(24.0 * scale_f, 53.0 * scale_f, sz_f * 5.6 * scale_f), 9.6 * scale_f, 2.4 * scale_f, C_IVORY_3D, "biscuit", Vector3(PI * 0.5, 0.0, 0.0))
		_sstar(stage, kit, flag, Vector3(24.0 * scale_f, 53.0 * scale_f, sz_f * 7.4 * scale_f), 7.8 * scale_f, C_HONEY, "gold")

	return {
		"body_grp": body_grp,
		"body_base_y": body_base_y,
		"door": door,
		"door_heart": door_heart,
		"door_heart_hl": door_heart_hl,
		"flag": flag,
		"topper": topper,
		"slot_glow_mat": slot_glow_mat,
		"bushes": bushes
	}


func _build_send_side_ornament(stage, kit: Dictionary, parent: Node3D, at: Vector3, sx: float, pal: Dictionary, zone: int) -> Node3D:
	var grp: Node3D = stage.toys.group(parent, at)
	var kind: String = _zone_ground_kind(zone)
	var fl_tone: Color = pal["tone"]
	var fl_acc: Color = pal["accent"]
	var petal_main: Color = fl_acc if sx < 0.0 else C_PINK
	match kind:
		"grass":
			_soval(stage, kit, grp, Vector3(0.0, 0.0, 0.0), Vector3(34.0, 22.0, 22.0), C_LEAF, "leaf")
			_soval(stage, kit, grp, Vector3(sx * 20.0, -4.0, -4.0), Vector3(24.0, 17.0, 17.0), C_LEAF_DEEP, "leaf")
			_add_flower(stage, kit, grp, Vector3(-sx * 6.0, 17.0, 16.0), petal_main, C_HONEY, 0.60)
			_add_flower(stage, kit, grp, Vector3(sx * 16.0, 9.0, 13.0), C_BISCUIT, fl_tone, 0.46)
		"harbor":
			# 海港木系泊小桩 + 盘绳 + 立体海星，与木栈道无缝融合
			_scyl(stage, kit, grp, Vector3(0.0, 6.0, 0.0), 16.0, 32.0, C_WOOD, "wood")
			_scyl(stage, kit, grp, Vector3(0.0, 21.0, 0.0), 20.0, 8.0, C_WOOD_LIGHT, "wood")
			_storus(stage, kit, grp, Vector3(0.0, 2.0, 4.0), 34.0, 14.0, C_ROPE, "wood", Vector3(1.18, 0.0, 0.0))
			var st_h: MeshInstance3D = _sstar(stage, kit, grp, Vector3(sx * 14.0, 16.0, 14.0), 13.0, C_HONEY if sx < 0.0 else C_CORAL, "gummy")
			st_h.rotation = Vector3(-0.25, 0.0, -0.20 * sx)
		"beach":
			# 沙滩贝壳与海星小礼堆
			_soval(stage, kit, grp, Vector3(0.0, -2.0, 0.0), Vector3(26.0, 14.0, 18.0), C_SHELL, "biscuit")
			_sstar(stage, kit, grp, Vector3(-sx * 4.0, 12.0, 14.0), 14.0, C_CORAL.lerp(C_HONEY, 0.30), "gummy")
		"snow":
			# 冬雪精致小雪堆与松果金星
			_soval(stage, kit, grp, Vector3(0.0, 0.0, 0.0), Vector3(28.0, 18.0, 20.0), C_SNOW_PUFF, "biscuit")
			_soval(stage, kit, grp, Vector3(sx * 12.0, 10.0, 8.0), Vector3(14.0, 12.0, 12.0), C_SNOW_PUFF, "biscuit")
			_sstar(stage, kit, grp, Vector3(-sx * 4.0, 16.0, 14.0), 12.0, C_HONEY, "gold")
		"moon":
			_soval(stage, kit, grp, Vector3(0.0, 0.0, 0.0), Vector3(28.0, 18.0, 20.0), Color("#7a88cc"), "leaf")
			_add_flower(stage, kit, grp, Vector3(-sx * 4.0, 15.0, 14.0), C_MOON_PETAL, C_HONEY, 0.56)
		_:
			# 室内/石板区：精致圆润奶油陶土花盆（装小花礼，不直接在地板长野草）
			_scyl(stage, kit, grp, Vector3(0.0, 2.0, 0.0), 19.0, 24.0, C_WOOD_LIGHT, "wood")
			_scyl(stage, kit, grp, Vector3(0.0, 13.0, 0.0), 22.0, 7.0, C_BISCUIT, "biscuit")
			_add_flower(stage, kit, grp, Vector3(0.0, 24.0, 10.0), petal_main, C_HONEY, 0.56)
	return grp


# ==============================================================================
# 玩法 0：推开精灵宝匣（立体滚球推钮 + 木纹烤漆精雕双门柜 + 4:3 绘本藏画）
# ==============================================================================

func _make_box(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)
	var has_illus: bool = _get_illustration(v, int(v.index)) != null
	kit["has_illus"] = has_illus
	var root: Node3D = toys.group(stage.objects, stage.pos(640.0, 326.0, -20.0))
	kit["root"] = root

	# 宝箱底部厚实承重横梁 + 前凸暖木脚线 + 双阶实木圆润墩脚 + 黄铜脚箍 + 地貌匹配角饰
	_sblock(stage, kit, root, Vector3(0.0, -172.0, -34.0), Vector3(488.0, 18.0, 62.0), C_WOOD_DEEP, 8.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -163.0, 12.0), Vector3(468.0, 11.0, 18.0), C_WOOD_LIGHT, 5.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -171.0, 11.0), Vector3(476.0, 6.5, 14.0), C_WOOD_DEEP, 3.0, "wood")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_sblock(stage, kit, root, Vector3(sx * 192.0, -184.0, -22.0), Vector3(88.0, 26.0, 74.0), C_WOOD_DEEP, 11.0, "wood")
		_sblock(stage, kit, root, Vector3(sx * 192.0, -172.0, -14.0), Vector3(74.0, 18.0, 60.0), C_WOOD_LIGHT, 8.0, "wood")
		_sblock(stage, kit, root, Vector3(sx * 192.0, -176.0, 18.0), Vector3(58.0, 8.0, 8.0), C_BRASS, 3.5, "gold")
		_soval(stage, kit, root, Vector3(sx * 192.0, -176.0, 23.0), Vector3(5.5, 5.5, 4.0), C_HONEY, "gold")
		_add_ground_accent(stage, kit, root, Vector3(sx * 246.0, -188.0, 8.0), 0.90, pal["accent"] if s_idx == 0 else C_HONEY, zone, sx)

	# 宝箱主箱体三层纵深立体结构（厚背壳 + 烤漆箱身 + 实木立体围框 + 暖奶酥内嵌板 + 腰线横隔条）
	_sblock(stage, kit, root, Vector3(0.0, -12.0, -58.0), Vector3(566.0, 342.0, 82.0), pal["tone_deep"], 28.0, "gummy")
	_sblock(stage, kit, root, Vector3(0.0, -2.0, -30.0), Vector3(548.0, 324.0, 62.0), pal["tone"], 24.0, "gummy")
	_sblock(stage, kit, root, Vector3(0.0, -3.0, -4.0), Vector3(512.0, 294.0, 26.0), C_WOOD, 18.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -3.0, 3.0), Vector3(484.0, 268.0, 14.0), C_BISCUIT, 14.0, "biscuit")
	# 上下分区腰线实木横隔条（清晰剥离上部藏画宝箱双门与下部圆球滑轨）
	_sblock(stage, kit, root, Vector3(0.0, -52.0, 12.0), Vector3(494.0, 14.0, 16.0), C_WOOD_LIGHT, 6.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -58.0, 11.0), Vector3(490.0, 4.5, 12.0), C_WOOD_DEEP, 2.0, "wood")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_soval(stage, kit, root, Vector3(sx * 228.0, -52.0, 21.0), Vector3(5.0, 5.0, 3.8), C_BRASS, "gold")

	# 顶部立体挑出宝箱拱盖（檐下阴影压条 + 宽厚拱形箱盖 + 受光弧顶亮面 + 双道黄铜包带 + 居中提环宝石扣）
	_sblock(stage, kit, root, Vector3(0.0, 148.0, -8.0), Vector3(558.0, 12.0, 66.0), C_WOOD_DEEP, 5.5, "wood")
	_sblock(stage, kit, root, Vector3(0.0, 162.0, -14.0), Vector3(572.0, 28.0, 76.0), pal["tone_deep"], 13.0, "gummy")
	_sblock(stage, kit, root, Vector3(0.0, 171.0, -10.0), Vector3(540.0, 18.0, 64.0), pal["tone_light"], 9.0, "gummy")
	_sblock(stage, kit, root, Vector3(0.0, 175.0, 6.0), Vector3(512.0, 7.5, 24.0), pal["tone_pale"], 3.5, "gummy")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		# 宝箱顶盖黄铜包带与檐口卡扣
		_sblock(stage, kit, root, Vector3(sx * 196.0, 166.0, 22.0), Vector3(30.0, 34.0, 14.0), C_BRASS, 6.5, "gold")
		_sblock(stage, kit, root, Vector3(sx * 196.0, 148.0, 26.0), Vector3(34.0, 12.0, 14.0), C_GOLD_DEEP, 5.0, "gold")
		_soval(stage, kit, root, Vector3(sx * 196.0, 168.0, 30.0), Vector3(5.5, 5.5, 4.0), C_HONEY, "gold")
		# 箱体左右竖向实木立柱筋（增强立体箱角厚度）
		_sblock(stage, kit, root, Vector3(sx * 252.0, -3.0, 6.0), Vector3(22.0, 276.0, 22.0), pal["tone_deep"], 9.0, "gummy")
		# 提把左右黄铜立柱
		_scyl(stage, kit, root, Vector3(sx * 58.0, 181.0, -6.0), 10.0, 16.0, C_GOLD_DEEP, "gold")
	# 顶部拱形提把（顶沿控制在 local_y <= 195，为顶部安全区留足净空）
	_sblock(stage, kit, root, Vector3(0.0, 187.0, -6.0), Vector3(138.0, 15.0, 24.0), C_BRASS, 7.0, "gold")
	_sblock(stage, kit, root, Vector3(0.0, 188.0, 2.0), Vector3(96.0, 9.0, 12.0), C_HONEY, 4.2, "gold")
	# 宝箱顶盖正中雕花黄铜宝石锁饰
	_soval(stage, kit, root, Vector3(0.0, 164.0, 23.0), Vector3(22.0, 15.0, 11.0), C_GOLD_DEEP, "gold")
	_soval(stage, kit, root, Vector3(0.0, 165.0, 28.0), Vector3(14.5, 11.5, 10.0), pal["accent"], "gummy")

	# 四角叠层立体制金包角与圆润铆钉（去除发灰假高光贴片）
	for sx_i in range(2):
		var sx: float = -1.0 if sx_i == 0 else 1.0
		for sy_i in range(2):
			var sy: float = -1.0 if sy_i == 0 else 1.0
			var cy_c: float = 128.0 if sy > 0.0 else -140.0
			_sblock(stage, kit, root, Vector3(sx * 246.0, cy_c, 12.0), Vector3(36.0, 34.0, 14.0), C_GOLD_DEEP, 8.5, "gold")
			_sblock(stage, kit, root, Vector3(sx * 246.0, cy_c, 18.0), Vector3(26.0, 24.0, 8.0), C_BRASS, 6.0, "gold")
			_soval(stage, kit, root, Vector3(sx * 246.0, cy_c, 24.0), Vector3(7.8, 7.8, 6.2), C_HONEY, "gold")

	# 上部深雕实木凹窗（中心相对 root 为 (0, 60)，严格对应屏幕 (640, 266)）
	_sblock(stage, kit, root, Vector3(0.0, 58.0, 6.0), Vector3(366.0, 216.0, 24.0), C_WOOD_DEEP, 16.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, 58.0, 13.0), Vector3(348.0, 200.0, 16.0), C_WOOD, 13.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, 58.0, 16.0), Vector3(326.0, 186.0, 10.0), C_SLOT_DARK, 10.0, "slot")
	_sblock(stage, kit, root, Vector3(0.0, 58.0, 19.0), Vector3(318.0, 178.0, 6.0), C_CUSTARD, 9.0, "biscuit")

	# 内窗绘本托盘（随宝箱双门推开轻柔前推）
	var stage_pad: Node3D = toys.group(root, Vector3(0.0, 60.0, 22.0))
	kit["pad"] = stage_pad
	if has_illus:
		_sblock(stage, kit, stage_pad, Vector3(0.0, 0.0, 0.0), Vector3(244.0, 188.0, 12.0), C_BRASS, 13.0, "gold")
		_sblock(stage, kit, stage_pad, Vector3(0.0, 0.0, 5.0), Vector3(232.0, 176.0, 8.0), C_IVORY_3D, 9.0, "biscuit")
	else:
		_soval(stage, kit, stage_pad, Vector3(0.0, 0.0, 0.0), Vector3(110.0, 86.0, 12.0), C_BRASS, "gold")
		_soval(stage, kit, stage_pad, Vector3(0.0, 0.0, 6.0), Vector3(100.0, 77.0, 10.0), C_IVORY_3D, "biscuit")

	# 左右两扇 3D 精工宝箱雕花对开门（立体内凹门芯 + 横向黄铜门箍 + 外沿合页铰链 + 居中对接金锁，告别平盖板与假白条）
	var doors: Array = []
	for s_idx in range(2):
		var side: float = -1.0 if s_idx == 0 else 1.0
		var door: Node3D = toys.group(root, Vector3(side * 78.0, 60.0, 42.0))
		# 门扇厚实背体与主烤漆外框
		_sblock(stage, kit, door, Vector3(0.0, -2.0, -4.0), Vector3(156.0, 186.0, 26.0), pal["accent_deep"], 12.0, "gummy")
		_sblock(stage, kit, door, Vector3(0.0, 1.0, 7.0), Vector3(148.0, 178.0, 18.0), pal["accent"], 10.0, "gummy")
		# 内凹深色门芯槽 + 浮雕浅色芯板 + 立体奶油爱心与小金托
		_sblock(stage, kit, door, Vector3(side * 3.0, 1.0, 15.0), Vector3(106.0, 134.0, 8.0), pal["accent_deep"], 8.5, "gummy")
		_sblock(stage, kit, door, Vector3(side * 3.0, 1.0, 17.5), Vector3(94.0, 122.0, 5.5), pal["accent_light"], 7.5, "gummy")
		_soval(stage, kit, door, Vector3(side * 3.0, 3.0, 21.0), Vector3(24.0, 24.0, 5.0), C_BRASS, "gold")
		_sheart(stage, kit, door, Vector3(side * 3.0, 4.0, 25.0), 17.5, C_IVORY_3D, "biscuit")
		# 上下两道横向黄铜宝箱门箍 + 外侧立体合页铰链
		for hy_i in range(2):
			var hy: float = 57.0 if hy_i == 0 else -55.0
			_sblock(stage, kit, door, Vector3(side * 6.0, hy, 19.0), Vector3(122.0, 10.5, 8.0), C_BRASS, 4.2, "gold")
			_scyl(stage, kit, door, Vector3(side * 68.0, hy, 22.0), 7.5, 22.0, C_GOLD_DEEP, "gold")
			_soval(stage, kit, door, Vector3(side * 68.0, hy, 29.0), Vector3(4.5, 4.5, 3.5), C_HONEY, "gold")
		# 内门缝黄铜压条与对接宝箱半圆锁扣（两扇门合拢时拼成完整立体金锁）
		_sblock(stage, kit, door, Vector3(-side * 66.0, 1.0, 19.0), Vector3(13.0, 160.0, 12.0), C_BRASS, 5.0, "gold")
		_sblock(stage, kit, door, Vector3(-side * 62.0, 1.0, 26.0), Vector3(20.0, 34.0, 11.0), C_GOLD_DEEP, 8.0, "gold")
		_soval(stage, kit, door, Vector3(-side * 64.0, 1.0, 31.0), Vector3(11.0, 15.0, 9.0), C_HONEY, "gold")
		doors.append(door)
	kit["doors"] = doors

	# 下部实木立体嵌入式圆球滑轨（对应屏幕 y = 430，相对 root y = -104）
	_sblock(stage, kit, root, Vector3(0.0, -106.0, 10.0), Vector3(454.0, 74.0, 32.0), C_WOOD_DEEP, 28.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -104.0, 18.0), Vector3(440.0, 62.0, 22.0), C_WOOD_LIGHT, 24.0, "wood")
	# 上下双道微凸轨道护沿 + 上槽檐暗影压条与下槽沿受光亮坡（增强真实深嵌滑槽立体夹持感）
	for ry_i in range(2):
		var ry: float = -78.0 if ry_i == 0 else -130.0
		_sblock(stage, kit, root, Vector3(0.0, ry, 27.0), Vector3(388.0, 8.0, 9.0), C_WOOD, 3.5, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -83.5, 28.0), Vector3(394.0, 5.0, 6.0), C_WOOD_DEEP, 2.0, "wood")
	_sblock(stage, kit, root, Vector3(0.0, -125.0, 29.0), Vector3(392.0, 5.5, 6.5), C_BISCUIT, 2.2, "biscuit")
	# 深凹圆角轨道槽底与槽内隐约中心导向槽筋（位于圆球背后深处，绝不穿球）
	_sblock(stage, kit, root, Vector3(0.0, -104.0, 24.0), Vector3(414.0, 42.0, 14.0), C_SLOT_DARK, 19.0, "slot")
	_sblock(stage, kit, root, Vector3(0.0, -104.0, 27.0), Vector3(336.0, 7.0, 4.0), C_WOOD_DEEP, 3.0, "wood")
	# 滑槽内动态金光能量嵌条
	var fill_bar: Node3D = toys.group(root, Vector3(-168.0, -104.0, 30.0))
	_sblock(stage, kit, fill_bar, Vector3(168.0, 0.0, 0.0), Vector3(336.0, 24.0, 10.0), C_HONEY, 11.0, "gold")
	kit["fill_bar"] = fill_bar
	# 右端黄铜深凹锁定星巢（严格对齐屏幕 (808, 430)）
	var lock_ring: Node3D = toys.group(root, Vector3(168.0, -104.0, 32.0))
	_scyl(stage, kit, lock_ring, Vector3(0.0, 0.0, 1.0), 35.0, 14.0, C_GOLD_DEEP, "gold", Vector3(PI * 0.5, 0.0, 0.0))
	_storus(stage, kit, lock_ring, Vector3(0.0, 0.0, 6.5), 62.0, 24.0, C_BRASS, "gold")
	_storus(stage, kit, lock_ring, Vector3(0.0, 0.0, 9.5), 52.0, 12.0, C_HONEY, "gold")
	_scyl(stage, kit, lock_ring, Vector3(0.0, 0.0, 4.0), 24.5, 8.0, C_SLOT_DARK, "slot", Vector3(PI * 0.5, 0.0, 0.0))
	_sstar(stage, kit, lock_ring, Vector3(0.0, 0.0, 10.5), 16.8, C_HONEY, "gold")
	_soval(stage, kit, lock_ring, Vector3(0.0, 0.0, 14.5), Vector3(4.5, 4.5, 2.5), C_CREAM, "biscuit")
	kit["lock_ring"] = lock_ring

	# 立体糖果樱桃红推钮大圆球（明亮纯净球体 + 奶白浮雕星扣托底配暖金五角星，消除暗闷与番茄蒂错觉，增强抓握推动感）
	var knob: Node3D = toys.group(stage.objects, stage.pos(472.0, 430.0, 74.0))
	var ball_spin: Node3D = toys.group(knob)
	_soval(stage, kit, ball_spin, Vector3.ZERO, Vector3(38.5, 38.5, 38.5), Color("#ff5b54"), "gummy")
	# 正背双面奶白立体圆扣 + 高对比暖金五角星浮雕 + 奶油星心，清晰明快绝不混色发绿
	for face_i in range(2):
		var fz: float = 1.0 if face_i == 0 else -1.0
		_soval(stage, kit, ball_spin, Vector3(0.0, 1.5, fz * 35.0), Vector3(17.5, 17.5, 5.2), C_CREAM, "biscuit")
		var star_m: MeshInstance3D = _sstar(stage, kit, ball_spin, Vector3(0.0, 1.5, fz * 39.2), 12.6, C_HONEY, "gold")
		star_m.scale = Vector3(12.6, 12.6, 4.8)
		_soval(stage, kit, ball_spin, Vector3(0.0, 1.5, fz * 42.4), Vector3(4.0, 4.0, 2.4), C_PAPER, "biscuit")
	# 赤道周圈 4 颗奶油暖金滚珠 + 左右双侧立体小握点（滚动立体反馈清晰且绝不穿球）
	for dot_i in range(4):
		var ang: float = float(dot_i) * PI * 0.5 + PI * 0.25
		var dx: float = cos(ang) * 35.8
		var dy: float = sin(ang) * 35.8
		var dot_m: MeshInstance3D = _soval(stage, kit, ball_spin, Vector3(dx, dy, 0.0), Vector3(5.8, 5.8, 5.8), C_CREAM, "biscuit")
		dot_m.rotation.z = ang
	for grip_i in range(2):
		var gx: float = -1.0 if grip_i == 0 else 1.0
		_soval(stage, kit, ball_spin, Vector3(gx * 36.2, 0.0, 4.0), Vector3(4.6, 7.6, 5.2), C_HONEY, "gold")
	kit["knob"] = knob
	kit["ball_spin"] = ball_spin

	kit["burst"] = _make_burst_items(stage, kit, stage.objects, pal, 6)


func _pose_box(stage, g, v, t: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var hold: float = float(v.hold)
	var slide: float = clampf(float(v.slide), 0.0, 1.0)
	if hold > 0.0:
		slide = 1.0
	var open_e: float = smoothstep(0.0, 1.0, slide)
	var root: Node3D = kit["root"]
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0

	var bounce: float = sin(minf(win_prog * 2.2, 1.0) * PI) * 0.05 if (hold > 0.0 and motion) else 0.0
	root.scale = Vector3(1.0 + bounce, 1.0 - bounce * 0.4 + bounce, 1.0)
	root.position = stage.pos(640.0, 326.0, -20.0)

	var doors: Array = kit["doors"]
	for s_idx in range(2):
		var side: float = -1.0 if s_idx == 0 else 1.0
		var door: Node3D = doors[s_idx]
		var slide_x: float = lerpf(78.0, 198.0, open_e)
		door.position = Vector3(side * slide_x, 60.0, 42.0 + open_e * 12.0)
		door.rotation.y = -side * open_e * 0.40

	var pad: Node3D = kit["pad"]
	pad.position = Vector3(0.0, 60.0, 22.0 + open_e * 28.0)
	var pad_sc: float = 0.88 + 0.16 * open_e + (0.04 * sin(t * 6.0) if (hold > 0.0 and motion) else 0.0)
	pad.scale = Vector3.ONE * pad_sc

	var fill_bar: Node3D = kit["fill_bar"]
	fill_bar.visible = slide > 0.015
	fill_bar.scale = Vector3(maxf(0.02, slide), 1.0, 1.0)

	var lock_ring: Node3D = kit["lock_ring"]
	var lock_sc: float = 1.0 + (0.10 * sin(t * 4.2) if (motion and slide < 0.99) else 0.0)
	lock_ring.scale = Vector3.ONE * lock_sc

	var ball_p: Vector2 = v.play_pos(0)
	var dragging: bool = bool(g.dragging)
	var knob: Node3D = kit["knob"]
	var ball_spin: Node3D = kit["ball_spin"]
	knob.position = stage.pos(ball_p.x, ball_p.y, 86.0 if dragging else 74.0)
	var k_sc: float = 1.09 if dragging else (1.0 + (0.042 * sin(t * 3.6) if (motion and slide < 0.98) else 0.0))
	if hold > 0.0:
		k_sc = 1.06 + (0.08 * sin(win_prog * PI) if motion else 0.0)
	knob.scale = Vector3.ONE * k_sc
	# 圆球微微仰面迎向左上暖阳主光，推动时绕 Z 轴真实顺时针滚动，星徽始终明亮清晰
	var idle_tilt: float = sin(t * 2.0) * 0.10 if (motion and slide < 0.05) else 0.0
	ball_spin.rotation = Vector3(-0.10, slide * 0.72 + idle_tilt, -slide * 4.6)

	var burst: Array = kit["burst"]
	_pose_burst_items(burst, stage.pos(640.0, 266.0, 44.0), win_prog, t, 215.0, 132.0, motion)

	# 扎实贴地双层投影与左右木脚接触核影，与场景角色脚影方向及浓度一致
	_ground_shadow(stage, 640.0, 526.0, 294.0, 28.0, 0.46, 0.28)
	stage.shadows.append([452.0, 524.0, 62.0, 15.0, 0.48, true])
	stage.shadows.append([836.0, 524.0, 62.0, 15.0, 0.48, true])
	stage.shadows.append([ball_p.x + 5.0, ball_p.y + 34.0, 36.0, 11.0, 0.20 if dragging else 0.30, true])


func _box_draw_push_hint(h, ball_p: Vector2, k_sc: float, ht: float, motion: bool) -> void:
	# 玩法 0 专属：围绕圆球的柔和立体可推动手柄光环与右侧轻推导向弧，绝不遮挡球心星扣
	var pulse: float = (sin(ht * 3.4) + 1.0) * 0.5 if motion else 0.76
	var r_ring: float = (44.0 + (3.2 * pulse if motion else 1.2)) * k_sc
	var ring_a: float = 0.62 + 0.32 * pulse
	h.draw_arc(ball_p, r_ring + 2.5, 0.0, TAU, 44, Color(C_HONEY, 0.20 * ring_a), 9.0, true)
	h.draw_arc(ball_p, r_ring, 0.0, TAU, 44, Color(C_CARAMEL, 0.42 * ring_a), 7.6, true)
	h.draw_arc(ball_p, r_ring, 0.0, TAU, 44, Color(C_HONEY.lerp(C_CREAM, 0.32), 0.94 * ring_a), 4.0, true)
	# 右侧轻盈双推弧，直觉暗示把圆球往右推
	var push_shift: float = (5.0 * pulse if motion else 2.0) * k_sc
	var push_r: float = r_ring + 7.5 * k_sc + push_shift
	h.draw_arc(ball_p, push_r, -PI * 0.20, PI * 0.20, 14, Color(C_CREAM, 0.88 * ring_a), 3.4, true)


func _paint_box(h, g, v, pal: Dictionary) -> void:
	var hold: float = float(v.hold)
	var slide: float = clampf(float(v.slide), 0.0, 1.0)
	if hold > 0.0:
		slide = 1.0
	var open_e: float = smoothstep(0.0, 1.0, slide)
	var motion: bool = bool(g.state.motion)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var ht: float = float(h.time)
	var et: float = float(g.elapsed) if motion else 0.0

	var door_center_offset: float = lerpf(78.0, 198.0, open_e)
	var door_half_proj: float = 77.0 * cos(open_e * 0.40)
	var door_inner_half: float = maxf(0.0, door_center_offset - door_half_proj)
	var illus: Texture2D = _get_illustration(v, int(v.index))
	var use_illus: bool = illus != null
	var tex: Texture2D = illus if use_illus else v.icon(int(v.index))
	var art_w: float = lerpf(208.0, 228.0, open_e) if use_illus else lerpf(156.0, 186.0, open_e)
	var art_h: float = art_w * 0.75 if use_illus else art_w
	var icon_box: Rect2 = Rect2(640.0 - art_w * 0.5, 266.0 - art_h * 0.5, art_w, art_h)

	if door_inner_half > 8.0:
		var visible_half: float = minf(door_inner_half, art_w * 0.5)
		var frac: float = visible_half / maxf(1.0, art_w)
		var u0: float = 0.5 - frac
		var u1: float = 0.5 + frac
		h.draw_circle(Vector2(640.0, 266.0), 34.0 + 68.0 * open_e, Color(1.0, 0.94, 0.72, 0.16 + 0.14 * open_e), true, -1.0, true)
		if use_illus:
			if u0 <= 0.01 and u1 >= 0.99:
				_draw_tex_rrect(h, tex, icon_box, 10.0, Color(1.0, 1.0, 1.0, 0.84 + 0.16 * open_e))
			else:
				_draw_cover_hslice(h, tex, icon_box, u0, u1, 0.84 + 0.16 * open_e)
		else:
			_draw_icon_hslice(h, tex, icon_box, u0, u1, 0.80 + 0.20 * open_e)
		if open_e > 0.85:
			var ring_a: float = (open_e - 0.85) / 0.15
			if use_illus:
				_draw_rounded_halo(h, icon_box.grow(3.0), 10.0, Color(C_HONEY, 0.82 * ring_a), ht, false)
			else:
				h.draw_arc(Vector2(640.0, 266.0), 96.0, 0.0, TAU, 48, Color(C_HONEY, 0.62 * ring_a), 4.5, true)
	else:
		var pulse: float = 0.58 + 0.36 * sin(ht * 3.4) if motion else 0.78
		h.draw_circle(Vector2(640.0, 266.0), 20.0, Color(C_HONEY, 0.20 * pulse), true, -1.0, true)
		h.sparkle(Vector2(640.0, 266.0), 15.0 * (0.9 + 0.15 * pulse), Color(C_CREAM, 0.90 * pulse))

	var ball_p: Vector2 = v.play_pos(0)
	var dragging: bool = bool(g.dragging)
	var k_sc: float = 1.09 if dragging else (1.0 + (0.042 * sin(et * 3.6) if (motion and slide < 0.98) else 0.0))
	if hold > 0.0:
		k_sc = 1.06 + (0.08 * sin(win_prog * PI) if motion else 0.0)
	# 纯净晶莹的糖果球面釉光弧与左上高光珠（保留圆润通透三维按压球感）
	var hl_r: float = 29.0 * k_sc
	h.draw_arc(ball_p, hl_r, PI * 1.12, PI * 1.44, 14, Color(1.0, 0.99, 0.96, 0.76), 5.0 * k_sc, true)
	h.draw_circle(ball_p + Vector2(-17.5, -19.0) * k_sc, 4.6 * k_sc, Color(1.0, 1.0, 1.0, 0.92), true, -1.0, true)
	h.draw_circle(ball_p + Vector2(-23.5, -9.5) * k_sc, 2.4 * k_sc, Color(1.0, 0.99, 0.95, 0.78), true, -1.0, true)

	if slide < 0.92 and hold <= 0.0:
		if not dragging:
			_box_draw_push_hint(h, ball_p, k_sc, ht, motion)
		var t_pulse: float = 0.60 + 0.35 * sin(ht * 3.8 + 1.1) if motion else 0.80
		h.draw_arc(Vector2(808.0, 430.0), 35.0 + (3.0 * t_pulse if motion else 0.0), 0.0, TAU, 36, Color(C_HONEY, 0.72 * t_pulse), 4.2, true)
		var arrow_xs: Array = [548.0, 610.0, 672.0, 734.0]
		for k in range(arrow_xs.size()):
			var ax: float = float(arrow_xs[k])
			if ax > ball_p.x + 50.0:
				var wave: float = (sin(ht * 4.5 - float(k) * 0.85) + 1.0) * 0.5 if motion else 0.78
				var ac: Color = Color(C_HONEY.lerp(C_CREAM, 0.52), 0.62 + 0.36 * wave)
				_draw_chevron_arrow(h, Vector2(ax, 430.0), 10.2, ac, 5.4)
		if float(g.idle) > 2.8:
			h.hint(ball_p, C_HONEY)
			var guide_u: float = fmod(ht * 0.75, 1.0) if motion else 0.5
			var gx: float = lerpf(ball_p.x + 38.0, 804.0, guide_u)
			h.sparkle(Vector2(gx, 430.0), 13.5, Color(C_CREAM, 0.95))

	if hold > 0.0:
		_draw_win_burst(h, Vector2(640.0, 266.0), 118.0, win_prog, pal)


# ==============================================================================
# 玩法 1：送徽章回凹槽（轻盈首饰圆托碟 + 悬停微倾徽章 + 深凹阴刻虚线影子空槽）
# ==============================================================================

func _make_badge(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)
	var sock: Vector2 = v.socket(0)
	var start_p: Vector2 = Vector2(416.0, 381.0)
	var has_illus: bool = _get_illustration(v, int(v.index)) != null
	kit["start_p"] = start_p
	kit["sock"] = sock
	kit["has_illus"] = has_illus
	var x90: Vector3 = Vector3(PI * 0.5, 0.0, 0.0)
	var cyl_mesh: ArrayMesh = _ensure_cyl_mesh(stage)
	var ribbon_c: Color = C_CORAL.lerp(pal["accent"], 0.14)
	var ribbon_deep: Color = ribbon_c.lerp(C_BERRY_DARK, 0.30)

	# 左侧轻盈首饰圆碟托盘（低矮微俯视圆盘落于草地 y = 500，底沿齐平 y = 514 与上方悬停徽章留足净空且远离左角色）
	var pad: Node3D = toys.group(stage.objects, stage.pos(start_p.x, 500.0, -34.0))
	var tilt_x: Vector3 = Vector3(0.24, 0.0, 0.0)
	var dish_base: MeshInstance3D = _add_part(pad, cyl_mesh, Vector3(0.0, -3.5, 0.0), _mat(stage, kit, C_WOOD_DEEP, "wood"))
	dish_base.scale = Vector3(64.0, 12.0, 24.0)
	dish_base.rotation = tilt_x
	var dish_mid: MeshInstance3D = _add_part(pad, cyl_mesh, Vector3(0.0, 2.0, 1.0), _mat(stage, kit, C_WOOD_LIGHT, "wood"))
	dish_mid.scale = Vector3(60.0, 7.5, 22.0)
	dish_mid.rotation = tilt_x
	var dish_rim: MeshInstance3D = _add_part(pad, cyl_mesh, Vector3(0.0, 5.2, 2.0), _mat(stage, kit, C_BRASS, "gold"))
	dish_rim.scale = Vector3(56.0, 5.0, 20.5)
	dish_rim.rotation = tilt_x
	var dish_felt: MeshInstance3D = _add_part(pad, cyl_mesh, Vector3(0.0, 7.2, 2.6), _mat(stage, kit, C_CREAM, "biscuit"))
	dish_felt.scale = Vector3(48.0, 3.6, 17.5)
	dish_felt.rotation = tilt_x
	var dish_well: MeshInstance3D = _add_part(pad, cyl_mesh, Vector3(0.0, 8.6, 3.0), _mat(stage, kit, Color("#b68b63"), "biscuit"))
	dish_well.scale = Vector3(36.0, 1.8, 13.5)
	dish_well.rotation = tilt_x
	kit["pad"] = pad

	# 右侧精雕实木荣誉展台与深凹木雕影子空槽（中心严格对齐 sock = (826, 334)，底沿落在 y = 512）
	var board: Node3D = toys.group(stage.objects, stage.pos(sock.x, sock.y, -36.0))
	kit["board"] = board
	# 实木双阶落地底座 + 黄铜镶条 + 地貌匹配角饰
	_sblock(stage, kit, board, Vector3(0.0, -165.0, -18.0), Vector3(258.0, 28.0, 78.0), C_WOOD_DEEP, 13.0, "wood")
	_sblock(stage, kit, board, Vector3(0.0, -151.0, -10.0), Vector3(234.0, 18.0, 62.0), C_WOOD_LIGHT, 8.5, "wood")
	_sblock(stage, kit, board, Vector3(0.0, -142.0, -2.0), Vector3(218.0, 5.5, 50.0), C_BRASS, 2.5, "gold")
	_add_ground_accent(stage, kit, board, Vector3(-136.0, -172.0, 14.0), 0.84, C_HONEY, zone, -1.0)
	_add_ground_accent(stage, kit, board, Vector3(136.0, -172.0, 14.0), 0.84, pal["accent"], zone, 1.0)

	# 立体荣誉徽章展板（完整容纳圆形金边徽章 + 顶部吊扣 + 底部双燕尾丝带影子凹槽）
	_sblock(stage, kit, board, Vector3(0.0, -2.0, -28.0), Vector3(280.0, 294.0, 50.0), pal["tone_deep"], 44.0, "gummy")
	_sblock(stage, kit, board, Vector3(0.0, 4.0, -10.0), Vector3(266.0, 282.0, 34.0), pal["tone"], 40.0, "gummy")
	_sblock(stage, kit, board, Vector3(0.0, 4.0, 3.0), Vector3(238.0, 254.0, 18.0), C_WOOD_LIGHT, 32.0, "wood")
	_sblock(stage, kit, board, Vector3(0.0, 4.0, 9.0), Vector3(224.0, 240.0, 12.0), C_BISCUIT, 28.0, "biscuit")

	# 顶部立体蝴蝶结饰冠
	_soval(stage, kit, board, Vector3(-28.0, 152.0, 4.0), Vector3(27.0, 16.0, 15.0), pal["accent"], "gummy", 0.26)
	_soval(stage, kit, board, Vector3(28.0, 152.0, 4.0), Vector3(27.0, 16.0, 15.0), pal["accent"], "gummy", -0.26)
	_soval(stage, kit, board, Vector3(0.0, 150.0, 14.0), Vector3(14.5, 14.5, 13.5), C_HONEY, "gold")

	# 右侧同形状深凹木雕徽章空槽（温暖深可可阴刻影底，明确呈现等待嵌合的立体空槽）
	var slot_deep_c: Color = Color("#513527")
	var slot_shadow_c: Color = Color("#674635")
	var slot_base_c: Color = Color("#76533f")
	var slot_bevel_c: Color = Color("#c8a886")
	# 1) 底部双燕尾丝带深凹阴刻槽（暗壁+柔底，直观体现空槽凹陷）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var s_rib: Node3D = toys.group(board, Vector3(sx * 24.0, -79.0, 14.2))
		s_rib.rotation.z = sx * 0.24
		_sblock(stage, kit, s_rib, Vector3(0.0, 5.5, -0.4), Vector3(31.0, 46.0, 4.0), slot_deep_c, 5.0, "slot")
		_sblock(stage, kit, s_rib, Vector3(0.0, 3.5, 0.8), Vector3(26.5, 42.0, 3.6), slot_shadow_c, 4.2, "slot")
		_sblock(stage, kit, s_rib, Vector3(-7.0, -18.0, 0.4), Vector3(12.2, 17.5, 4.0), slot_shadow_c, 3.2, "slot")
		_sblock(stage, kit, s_rib, Vector3(7.0, -18.0, 0.4), Vector3(12.2, 17.5, 4.0), slot_shadow_c, 3.2, "slot")
	# 2) 顶部吊扣与挂环立体阴刻槽（自然木雕下陷感，彻底告别突兀纯白线框圆圈）
	_sblock(stage, kit, board, Vector3(0.0, 89.5, 14.0), Vector3(36.0, 15.0, 4.6), slot_deep_c, 4.8, "slot")
	_sblock(stage, kit, board, Vector3(0.0, 88.5, 15.2), Vector3(31.0, 11.5, 3.6), slot_shadow_c, 4.0, "slot")
	_scyl(stage, kit, board, Vector3(0.0, 102.0, 13.6), 16.0, 4.5, slot_bevel_c, "biscuit", x90)
	_storus(stage, kit, board, Vector3(0.0, 102.0, 14.8), 26.5, 9.0, slot_deep_c, "slot")
	_scyl(stage, kit, board, Vector3(0.0, 102.0, 15.6), 9.2, 4.0, C_BISCUIT, "biscuit", x90)
	# 3) 12 瓣花边同形状深凹影坑与靠近渐亮暖金导引珠
	var ring_dots: Node3D = toys.group(board, Vector3(0.0, 0.0, 15.0))
	var glow_mat: StandardMaterial3D = _dyn_mat(stage, C_HONEY, 0.16, 0.24, "gold", 0.32)
	kit["glow_mat"] = glow_mat
	for k in range(12):
		var ang: float = float(k) * TAU / 12.0
		var px: float = cos(ang) * 82.5
		var py: float = sin(ang) * 82.5
		_soval(stage, kit, board, Vector3(px, py, 13.6), Vector3(14.5, 14.5, 4.2), slot_deep_c, "slot")
		_soval(stage, kit, board, Vector3(px, py - 0.8, 15.0), Vector3(12.2, 12.2, 3.0), slot_shadow_c, "slot")
		var bead: MeshInstance3D = _add_part(ring_dots, _ensure_ball_mesh(stage), Vector3(cos(ang) * 90.0, sin(ang) * 90.0, 2.8), glow_mat)
		bead.scale = Vector3(4.8, 4.8, 3.6)
	kit["ring_dots"] = ring_dots
	# 4) 中央深陷圆槽斜壁（上方暗影、下方受光暖木斜沿 + 深沉暖可可凹槽底盘）
	_scyl(stage, kit, board, Vector3(0.0, -1.5, 13.2), 83.0, 7.0, slot_bevel_c, "wood", x90)
	_scyl(stage, kit, board, Vector3(0.0, 0.5, 14.8), 80.0, 6.2, slot_deep_c, "slot", x90)
	_scyl(stage, kit, board, Vector3(0.0, -1.2, 16.8), 75.0, 4.6, slot_shadow_c, "slot", x90)
	_scyl(stage, kit, board, Vector3(0.0, -1.8, 18.2), 69.5, 3.2, slot_base_c, "slot", x90)

	# 左侧可拖拽 3D 镶嵌金边小徽章/奖章（12 瓣金花边圆章 + 珐琅彩环 + 顶扣金星 + 清晰可见的双燕尾彩带）
	var medal: Node3D = toys.group(stage.objects, stage.pos(start_p.x, start_p.y - 2.8, 56.0))
	kit["medal"] = medal
	# 底部经典双燕尾立体奖章彩带（明快珊瑚红烤漆主带 + 暖金中心压条 + 清晰燕尾双尖，完全露出无遮挡）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var rib: Node3D = toys.group(medal, Vector3(sx * 24.0, -79.0, -4.0))
		rib.rotation.z = sx * 0.24
		_sblock(stage, kit, rib, Vector3(0.0, 3.0, -2.5), Vector3(28.5, 44.0, 10.0), ribbon_deep, 4.5, "gummy")
		_sblock(stage, kit, rib, Vector3(0.0, 4.0, 2.0), Vector3(24.5, 42.0, 7.5), ribbon_c, 3.8, "gummy")
		_sblock(stage, kit, rib, Vector3(0.0, 4.0, 5.4), Vector3(6.4, 38.0, 3.2), C_HONEY, 1.8, "gold")
		# 燕尾左右小尖脚，自然留出经典倒 V 燕尾缺口
		_sblock(stage, kit, rib, Vector3(-6.8, -17.5, 1.2), Vector3(11.8, 17.5, 8.0), ribbon_c, 3.5, "gummy")
		_sblock(stage, kit, rib, Vector3(6.8, -17.5, 1.2), Vector3(11.8, 17.5, 8.0), ribbon_c, 3.5, "gummy")
	# 顶部奖章挂扣、立体圆金环与小金星徽饰
	_sblock(stage, kit, medal, Vector3(0.0, 89.0, 2.0), Vector3(34.0, 14.0, 14.0), C_GOLD_DEEP, 5.5, "gold")
	_storus(stage, kit, medal, Vector3(0.0, 102.0, -1.0), 26.0, 15.0, C_HONEY, "gold")
	_sstar(stage, kit, medal, Vector3(0.0, 88.0, 13.0), 11.0, C_HONEY, "gold")
	# 背面厚金底盘 + 12 瓣圆润金花边波浪齿 + 拉丝金镶嵌外环 + 主题色烤漆珐琅圈 + 内金圈 + 奶油画芯底托
	_scyl(stage, kit, medal, Vector3(0.0, -3.0, -8.0), 86.0, 18.0, C_GOLD_DEEP, "gold", x90)
	for k in range(12):
		var ang: float = float(k) * TAU / 12.0
		var fx: float = cos(ang) * 82.5
		var fy: float = sin(ang) * 82.5
		_soval(stage, kit, medal, Vector3(fx, fy, -2.0), Vector3(14.5, 14.5, 10.5), C_BRASS, "gold")
		_soval(stage, kit, medal, Vector3(cos(ang) * 87.0, sin(ang) * 87.0, 4.5), Vector3(4.2, 4.2, 3.8), C_HONEY, "gold")
	_scyl(stage, kit, medal, Vector3(0.0, 0.0, 1.5), 82.0, 13.0, C_BRASS, "gold", x90)
	_scyl(stage, kit, medal, Vector3(0.0, 0.0, 6.5), 76.0, 8.0, pal["accent"], "gummy", x90)
	_scyl(stage, kit, medal, Vector3(0.0, 0.0, 9.5), 72.0, 5.5, C_HONEY, "gold", x90)
	_scyl(stage, kit, medal, Vector3(0.0, 0.0, 11.5), 68.5, 3.6, C_IVORY_3D, "biscuit", x90)

	kit["burst"] = _make_burst_items(stage, kit, stage.objects, pal, 6)


func _pose_badge(stage, g, v, t: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var hold: float = float(v.hold)
	var done: bool = bool(v.done_piece(0)) or hold > 0.0
	var p: Vector2 = v.play_pos(0)
	var sock: Vector2 = kit["sock"]
	var start_p: Vector2 = kit["start_p"]
	var dragging: bool = bool(g.dragging)
	var dist: float = p.distance_to(sock)
	var near: float = clampf(1.0 - dist / 180.0, 0.0, 1.0)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0

	var medal: Node3D = kit["medal"]
	var is_idle_home: bool = (not dragging) and (not done) and p.distance_to(start_p) < 8.0
	var hover_y: float = (2.8 + (sin(t * 2.8) * 2.4 if motion else 0.0)) if is_idle_home else 0.0
	var lift_z: float = 114.0 if dragging else (24.0 if done else 58.0)
	medal.position = stage.pos(p.x, p.y - hover_y, lift_z)
	var m_sc: float = 1.06 if dragging else 1.0
	if done:
		m_sc = 1.0 + (sin(minf(win_prog * 2.4, 1.0) * PI) * 0.12 if motion else 0.0)
	medal.scale = Vector3.ONE * m_sc
	# 待机态轻盈微倾展现实体厚金边与可拿取姿态，拖拽与入槽后回正贴合
	medal.rotation.y = (0.08 + (sin(t * 2.2) * 0.05 if motion else 0.0)) if is_idle_home else 0.0
	medal.rotation.z = clampf((start_p.x - p.x) * 0.00035, -0.09, 0.09) if dragging else 0.0

	var glow_mat: StandardMaterial3D = kit["glow_mat"]
	var idle_glow: float = 0.08 * sin(t * 3.2) if motion else 0.04
	glow_mat.emission_energy_multiplier = 0.22 + idle_glow + near * 0.48 + (0.36 if done else 0.0)

	var board: Node3D = kit["board"]
	var b_sc: float = 1.0 + (sin(minf(win_prog * 2.0, 1.0) * PI) * 0.05 if (done and motion) else 0.0)
	board.scale = Vector3.ONE * b_sc
	var burst: Array = kit["burst"]
	_pose_burst_items(burst, stage.pos(sock.x, sock.y, 45.0), win_prog, t, 152.0, 138.0, motion)

	# 左侧首饰圆托碟与右侧展台同落草地地平面（y ≈ 514），圆碟影轻盈不拥挤
	_ground_shadow(stage, start_p.x, 514.0, 72.0, 15.5, 0.38, 0.22)
	_ground_shadow(stage, sock.x, 514.0, 144.0, 24.0, 0.46, 0.26)
	if not done and dragging:
		var drag_h: float = clampf((515.0 - p.y) / 220.0, 0.15, 1.0)
		stage.shadows.append([p.x + 12.0, 518.0, 74.0 + drag_h * 14.0, 16.0, 0.22 * (1.15 - drag_h * 0.45), true])


func _badge_draw_dashed_arc(h, center: Vector2, rad: float, a0: float, a1: float, dashes: int, col: Color, width: float) -> void:
	# 玩法 1 专属：绘制柔和均匀的圆头虚线弧，用于刻画右侧空槽轮廓而不显生硬线框
	var count: int = maxi(2, dashes)
	var span: float = a1 - a0
	var step_a: float = span / float(count)
	var fill_a: float = step_a * 0.56
	for k in range(count):
		var sa: float = a0 + float(k) * step_a
		var ea: float = sa + fill_a
		h.draw_arc(center, rad, sa, ea, 6, col, width, true)


func _badge_draw_pickup_arc(h, center: Vector2, rad: float, ht: float, motion: bool) -> void:
	# 玩法 1 专属：围绕徽章上/左/右外缘的开放式暖金可拿取呼吸弧，首帧与低动态均清晰可辨，严格避开底部双丝带与托碟
	var pulse: float = (cos(ht * 3.2) + 1.0) * 0.5 if motion else 0.85
	var r: float = rad + (3.2 * pulse if motion else 1.4)
	var a: float = 0.68 + 0.28 * pulse
	var start_ang: float = PI * 0.74
	var end_ang: float = PI * 2.26
	h.draw_arc(center, r + 2.0, start_ang, end_ang, 36, Color(C_HONEY, 0.20 * a), 9.5, true)
	h.draw_arc(center, r, start_ang, end_ang, 36, Color(C_SLOT_DARK, 0.56 * a), 7.8, true)
	h.draw_arc(center, r, start_ang, end_ang, 36, Color(C_HONEY.lerp(C_CREAM, 0.24), 0.96 * a), 4.0, true)
	# 两端圆滑收口点与顶部挂环旁轻盈星光，凸显立即可拿起的手感
	var end_angles: Array[float] = [start_ang, end_ang]
	for end_a in end_angles:
		var ep: Vector2 = center + Vector2(cos(end_a) * r, sin(end_a) * r)
		h.draw_circle(ep, 2.5, Color(C_CREAM, 0.92 * a), true, -1.0, true)
	var sp_sc: float = 9.0 + (2.4 * pulse if motion else 1.0)
	h.sparkle(center + Vector2(-46.0, -90.0), sp_sc, Color(C_CREAM, 0.94 * a))
	h.sparkle(center + Vector2(46.0, -90.0), sp_sc * 0.82, Color(C_HONEY.lerp(C_CREAM, 0.40), 0.90 * a))


func _paint_badge(h, g, v, pal: Dictionary) -> void:
	var hold: float = float(v.hold)
	var done: bool = bool(v.done_piece(0)) or hold > 0.0
	var p: Vector2 = v.play_pos(0)
	var sock: Vector2 = v.socket(0)
	var start_p: Vector2 = Vector2(416.0, 381.0)
	var illus: Texture2D = _get_illustration(v, int(v.index))
	var use_illus: bool = illus != null
	var tex: Texture2D = illus if use_illus else v.icon(int(v.index))
	var dragging: bool = bool(g.dragging)
	var motion: bool = bool(g.state.motion)
	var et: float = float(g.elapsed) if motion else 0.0
	var ht: float = float(h.time)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var art_r: float = 67.5

	# 未完成时绘制干净留白的高对比引导弧线 + 右侧深凹剪影空槽与柔和虚线轮廓（无突兀白圈）
	if not done:
		_draw_guide_arc(h, start_p + Vector2(106.0, -20.0), sock + Vector2(-108.0, -6.0), 46.0, C_HONEY, 6.2, ht, motion, true)
		var dist: float = p.distance_to(sock)
		var near: float = clampf(1.0 - dist / 180.0, 0.0, 1.0)
		var slot_pulse: float = (cos(ht * 3.0) + 1.0) * 0.5 if motion else 0.85
		# 1) 沉入深槽底面的暗色剪影压印水印（低饱和低透明，既保留影子对照辨识，又一眼看清是等待放入的空槽）
		if use_illus:
			_draw_tex_circle(h, tex, sock, art_r, Color(0.38, 0.27, 0.20, 0.34 + near * 0.26))
		else:
			_draw_icon_fit(h, tex, Rect2(sock.x - 52.0, sock.y - 52.0, 104.0, 104.0), 0.30 + near * 0.26)
		# 2) 深凹木雕内壁立体光影弧（上沿深沉内阴影弧 + 下沿柔和木质斜坡受光弧）
		h.draw_arc(sock, art_r - 1.5, PI * 1.08, PI * 1.92, 28, Color(0.18, 0.10, 0.05, 0.56), 5.6, true)
		h.draw_arc(sock, art_r + 1.5, PI * 0.10, PI * 0.90, 28, Color(C_CREAM, 0.46), 2.6, true)
		# 3) 柔和暖金虚线空槽轮廓（圆槽虚线环 + 底部双燕尾丝带柔虚线，绝不用刺眼白实线圆圈）
		var rim_a: float = clampf(0.56 + 0.24 * slot_pulse + near * 0.28, 0.0, 1.0)
		var dash_col: Color = Color(C_HONEY.lerp(C_CREAM, 0.38), rim_a)
		_badge_draw_dashed_arc(h, sock, art_r + 4.5, 0.0, TAU, 18, dash_col, 3.2)
		_draw_badge_ribbon_outline(h, sock, Color(C_HONEY.lerp(C_CREAM, 0.32), 0.68 * rim_a), 2.4)

	# 左侧/拖拽中小徽章上的清晰全彩圆形绘本画芯（与 3D 徽章严格同频悬停与缩放）
	var is_idle_home: bool = (not dragging) and (not done) and p.distance_to(start_p) < 8.0
	var hover_y: float = (2.8 + (sin(et * 2.8) * 2.4 if motion else 0.0)) if is_idle_home else 0.0
	var m_sc: float = 1.06 if dragging else 1.0
	if done and motion:
		m_sc = 1.0 + sin(minf(win_prog * 2.4, 1.0) * PI) * 0.12
	var icon_pos: Vector2 = Vector2(p.x, p.y - hover_y)
	if not done and not dragging:
		_badge_draw_pickup_arc(h, icon_pos, 96.0 * m_sc, ht, motion)
	if use_illus:
		var cur_r: float = art_r * m_sc
		_draw_tex_circle(h, tex, icon_pos, cur_r, Color.WHITE)
		# 镶嵌金边细内描边 + 左上极柔和的玻璃封釉光弧，增强精致珐琅徽章质感
		h.draw_arc(icon_pos, cur_r + 1.2, 0.0, TAU, 44, Color(C_HONEY, 0.94), 3.0 * m_sc, true)
		h.draw_arc(icon_pos, cur_r - 5.0 * m_sc, PI * 1.15, PI * 1.42, 16, Color(1.0, 1.0, 1.0, 0.42), 2.8 * m_sc, true)
	else:
		var draw_size: float = 104.0 * m_sc
		_draw_icon_fit(h, tex, Rect2(icon_pos.x - draw_size * 0.5, icon_pos.y - draw_size * 0.5, draw_size, draw_size), 1.0)

	if not done and float(g.idle) > 2.8:
		h.hint(icon_pos + Vector2(0.0, 68.0), C_HONEY)
		var u: float = fmod(ht * 0.72, 1.0) if motion else 0.5
		var guide_p: Vector2 = _quad_bezier(start_p, (start_p + sock) * 0.5 + Vector2(0.0, -95.0), sock, u)
		h.sparkle(guide_p, 14.0, Color(C_CREAM, 0.95))

	if hold > 0.0:
		_draw_win_burst(h, sock, 112.0, win_prog, pal)


func _draw_tex_circle(h, tex: Texture2D, center: Vector2, radius: float, tint: Color) -> void:
	if tex == null or radius <= 1.0 or tint.a <= 0.005:
		return
	var segs: int = 36
	var pts: PackedVector2Array = PackedVector2Array()
	pts.resize(segs)
	for i in range(segs):
		var ang: float = TAU * float(i) / float(segs)
		pts[i] = center + Vector2(cos(ang) * radius, sin(ang) * radius)
	var box: Rect2 = Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0)
	var uv_info: Dictionary = _tex_uv_rect(tex, box)
	_draw_convex_tex_poly(h, pts, box, uv_info, tint)


func _draw_badge_ribbon_outline(h, center: Vector2, col: Color, width: float) -> void:
	# 沿 3D 底部双燕尾丝带凹槽边缘绘制轻柔短虚线轮廓，与圆槽虚线统一为"空槽虚线"视觉语言
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var piv: Vector2 = center + Vector2(sx * 24.0, 79.0)
		var ang: float = -sx * 0.24
		var cs: float = cos(ang)
		var sn: float = sin(ang)
		var local_pts: Array = [
			Vector2(-13.5, -10.0),
			Vector2(-13.5, 26.5),
			Vector2(-6.5, 26.5),
			Vector2(0.0, 17.8),
			Vector2(6.5, 26.5),
			Vector2(13.5, 26.5),
			Vector2(13.5, -10.0)
		]
		var world_pts: Array[Vector2] = []
		for lp_raw in local_pts:
			var lp: Vector2 = lp_raw
			var rx: float = lp.x * cs - lp.y * sn
			var ry: float = lp.x * sn + lp.y * cs
			world_pts.append(piv + Vector2(rx, ry))
		var seg_count: int = world_pts.size() - 1
		for seg_i in range(seg_count):
			var a_p: Vector2 = world_pts[seg_i]
			var b_p: Vector2 = world_pts[seg_i + 1]
			var seg_len: float = a_p.distance_to(b_p)
			if seg_len < 1.0:
				continue
			var pieces: int = maxi(1, int(roundf(seg_len / 11.0)))
			for p_i in range(pieces):
				var u0: float = float(p_i) / float(pieces)
				var u1: float = minf(1.0, u0 + 0.56 / float(pieces))
				h.draw_line(a_p.lerp(b_p, u0), a_p.lerp(b_p, u1), col, width, true)


# ==============================================================================
# 玩法 2：点亮三颗可爱的露珠（一体平滑 3D 水滴零白边 + 下移 4:3 绘本花盘留足净空）
# ==============================================================================

func _make_dews(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)
	var pts: Array = []
	var def_pts: Array = [Vector2(427.0, 394.0), Vector2(640.0, 294.0), Vector2(853.0, 394.0)]
	for i in range(3):
		var pp: Vector2 = v.play_pos(i)
		if pp.length_squared() < 1.0:
			pp = def_pts[i]
		pts.append(pp)
	kit["pts"] = pts
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1]
	var p2: Vector2 = pts[2]
	var acc_c: Color = pal["accent"]
	var is_grass: bool = _zone_ground_kind(zone) == "grass"

	# 整体落地式宽大实木台基（横跨左中右三组结构，稳稳扎根草地 y = 536，彻底排除悬空感）
	var pedestal: Node3D = toys.group(stage.objects, stage.pos(640.0, 514.0, -28.0))
	kit["pedestal"] = pedestal
	_sblock(stage, kit, pedestal, Vector3(0.0, -10.0, -14.0), Vector3(548.0, 28.0, 82.0), C_WOOD_DEEP, 13.0, "wood")
	_sblock(stage, kit, pedestal, Vector3(0.0, 4.0, -4.0), Vector3(514.0, 18.0, 66.0), C_WOOD_LIGHT, 8.5, "wood")
	_sblock(stage, kit, pedestal, Vector3(0.0, 12.5, 4.0), Vector3(492.0, 5.5, 54.0), C_BRASS, 2.5, "gold")

	# 左右实木承露台墩与立柱（实心连接大台基 y = 514 与左右荷叶杯 y = 432，零悬空）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var col_x: float = (p0.x - 640.0) if s_idx == 0 else (p2.x - 640.0)
		_scyl(stage, kit, pedestal, Vector3(col_x, -8.0, 6.0), 62.0, 28.0, C_WOOD_DEEP, "wood")
		_scyl(stage, kit, pedestal, Vector3(col_x, 9.0, 8.0), 54.0, 14.0, C_BISCUIT, "biscuit")
		_scyl(stage, kit, pedestal, Vector3(col_x, 44.0, -4.0), 21.0, 66.0, C_WOOD, "wood")
		_scyl(stage, kit, pedestal, Vector3(col_x, 43.0, -2.0), 25.5, 10.0, C_BRASS, "gold")
		_scyl(stage, kit, pedestal, Vector3(col_x, 74.0, -2.0), 34.0, 13.0, C_WOOD_LIGHT, "wood")
		_add_ground_accent(stage, kit, pedestal, Vector3(col_x + sx * 66.0, -14.0, 16.0), 0.92, C_PINK if s_idx == 0 else acc_c, zone, sx)
		if is_grass:
			_add_flower(stage, kit, pedestal, Vector3(col_x + sx * 38.0, 20.0, 22.0), C_PINK if s_idx == 0 else acc_c, C_HONEY, 0.46)

	# 底台正中前方三颗联动充能水晶灯（未点亮统一呈沉稳暗槽态，划亮一颗点亮一颗，消除初态色差误导）
	_sblock(stage, kit, pedestal, Vector3(0.0, -8.0, 28.0), Vector3(138.0, 22.0, 12.0), C_WOOD_DEEP, 9.0, "wood")
	_sblock(stage, kit, pedestal, Vector3(0.0, -8.0, 32.0), Vector3(124.0, 14.0, 7.0), C_BRASS, 6.0, "gold")
	var gem_mats: Array = []
	for i in range(3):
		var gx: float = (float(i) - 1.0) * 38.0
		_soval(stage, kit, pedestal, Vector3(gx, -8.0, 34.0), Vector3(10.5, 10.5, 6.0), C_WOOD_DEEP, "wood")
		var g_mat: StandardMaterial3D = _dyn_mat(stage, Color("#6e5446"), 0.36, 0.04, "gummy", 0.16)
		g_mat.rim_tint = 0.28
		var g_mesh: MeshInstance3D = _add_part(pedestal, _ensure_ball_mesh(stage), Vector3(gx, -8.0, 38.0), g_mat)
		g_mesh.scale = Vector3(7.8, 7.8, 6.6)
		gem_mats.append(g_mat)
	kit["gem_mats"] = gem_mats

	# 连续一体木叶拱廊桥（左柱顶 -> 中荷叶承托 -> 右柱顶，实木拱梁 + 青翠嫩叶 + 黄铜钉）
	var arch: Node3D = toys.group(stage.objects)
	var a0: Vector2 = p0 + Vector2(0.0, 42.0)
	var a2: Vector2 = p2 + Vector2(0.0, 42.0)
	var ctrl: Vector2 = (p1 + Vector2(0.0, 42.0)) * 2.0 - (a0 + a2) * 0.5
	for k in range(15):
		var u: float = float(k) / 14.0
		var bp: Vector2 = _quad_bezier(a0, ctrl, a2, u)
		var seg_c: Color = Color("#4fd684") if k % 2 == 0 else Color("#3dc9a8")
		_soval(stage, kit, arch, stage.pos(bp.x, bp.y + 7.0, -48.0), Vector3(28.0, 15.0, 17.0), C_WOOD_DEEP, "wood")
		_soval(stage, kit, arch, stage.pos(bp.x, bp.y + 1.0, -40.0), Vector3(24.0, 13.0, 14.0), C_WOOD_LIGHT, "wood")
		_soval(stage, kit, arch, stage.pos(bp.x, bp.y - 3.0, -33.0), Vector3(21.0, 11.5, 12.0), seg_c, "leaf")
		if k % 3 == 1:
			_soval(stage, kit, arch, stage.pos(bp.x, bp.y + 4.0, -24.0), Vector3(5.8, 5.8, 4.8), C_BRASS, "gold")

	# 中央下方 4:3 精装绘本展示窗（稳坐大台基中央 y = 443，顶部一体弧形木金莲台托冠自然承接中露珠荷叶杯）
	var medallion: Node3D = toys.group(stage.objects, stage.pos(640.0, 443.0, -12.0))
	kit["medallion"] = medallion
	# 顶部与绿叶拱桥融为一体的对称弧形木金托冠（替代突兀双短腿，自然托举中露珠荷叶底）
	_sblock(stage, kit, medallion, Vector3(0.0, 71.0, -18.0), Vector3(112.0, 20.0, 20.0), C_WOOD_DEEP, 9.0, "wood")
	_sblock(stage, kit, medallion, Vector3(0.0, 76.0, -13.0), Vector3(90.0, 15.0, 16.0), C_WOOD_LIGHT, 7.0, "wood")
	_soval(stage, kit, medallion, Vector3(0.0, 85.0, -11.0), Vector3(36.0, 14.0, 14.0), C_BRASS, "gold")
	_soval(stage, kit, medallion, Vector3(0.0, 93.0, -13.0), Vector3(44.0, 10.0, 14.0), C_WOOD, "wood")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_soval(stage, kit, medallion, Vector3(sx * 45.0, 74.0, -8.0), Vector3(11.0, 9.5, 8.0), C_BRASS, "gold", -sx * 0.25)
		_soval(stage, kit, medallion, Vector3(sx * 45.0, 74.5, -1.5), Vector3(4.5, 4.5, 3.8), C_HONEY, "gold")
	# 舒展清晰略放大的 4:3 木金双层绘本故事画框（上沿距中露珠荷叶底、下沿距前排水晶灯均留足净空）
	_sblock(stage, kit, medallion, Vector3(0.0, -2.0, -10.0), Vector3(186.0, 142.0, 24.0), pal["tone_deep"], 18.0, "gummy")
	_sblock(stage, kit, medallion, Vector3(0.0, 0.0, 0.0), Vector3(178.0, 134.0, 16.0), pal["tone"], 16.0, "gummy")
	_sblock(stage, kit, medallion, Vector3(0.0, 0.0, 6.0), Vector3(164.0, 122.0, 10.0), C_BRASS, 12.0, "gold")
	_sblock(stage, kit, medallion, Vector3(0.0, 0.0, 9.0), Vector3(156.0, 116.0, 6.0), C_IVORY_3D, 9.0, "biscuit")

	# 贯穿三颗露珠中心拱弧的 3D 立体水光连线珠链（位于水滴背后 z = 8、绿叶拱桥前方，立体连贯绝不挡脸）
	var trail_ctrl: Vector2 = p1 * 2.0 - (p0 + p2) * 0.5
	var seg_mats: Array[StandardMaterial3D] = []
	for seg_i in range(2):
		var s_mat: StandardMaterial3D = _dyn_mat(stage, C_HONEY.lerp(C_CREAM, 0.36), 0.10, 0.34, "gold", 0.32)
		s_mat.emission = Color("#ffe99a")
		seg_mats.append(s_mat)
	var trail_us: Array[float] = [0.16, 0.20, 0.25, 0.30, 0.34, 0.66, 0.70, 0.75, 0.80, 0.84]
	var ball_mesh: ArrayMesh = _ensure_ball_mesh(stage)
	for b_idx in range(trail_us.size()):
		var bu: float = trail_us[b_idx]
		var bp2: Vector2 = _quad_bezier(p0, trail_ctrl, p2, bu)
		var seg_idx: int = 0 if bu < 0.5 else 1
		var cur_seg_mat: StandardMaterial3D = seg_mats[seg_idx]
		var bead_m: MeshInstance3D = _add_part(stage.objects, ball_mesh, stage.pos(bp2.x, bp2.y, 8.0), cur_seg_mat)
		var mid_boost: float = 1.0 - absf(fmod(bu, 0.5) - 0.25) * 2.2
		var b_rad: float = 5.4 + 2.0 * clampf(mid_boost, 0.0, 1.0)
		bead_m.scale = Vector3(b_rad, b_rad, b_rad * 0.85)
	kit["seg_mats"] = seg_mats

	# 三颗晶莹剔透、鲜艳高光泽的 3D 水晶果冻露珠与鲜嫩立体荷叶托杯
	var drops: Array = []
	var drop_mats: Array = []
	var crowns: Array = []
	var lit_colors: Array = [Color("#ffd23d"), acc_c.lerp(Color("#47efc6"), 0.30), Color("#ff7cb4")]
	kit["lit_colors"] = lit_colors
	var tear_mesh: ArrayMesh = _ensure_teardrop_mesh(stage)
	var leaf_lit: Color = Color("#54da86")
	var leaf_mid: Color = Color("#34a868")
	var leaf_edge: Color = Color("#7ae89b")
	var eye_c: Color = Color("#2c233a")
	var cheek_c: Color = Color("#ff8fb6")
	for i in range(3):
		var dp: Vector2 = pts[i]
		# 鲜嫩立体荷叶承露杯（去除发灰高光贴片）
		var cup: Node3D = toys.group(stage.objects, stage.pos(dp.x, dp.y + 38.0, -18.0))
		_soval(stage, kit, cup, Vector3(0.0, -5.0, -8.0), Vector3(58.0, 18.0, 30.0), leaf_mid, "leaf")
		_soval(stage, kit, cup, Vector3(0.0, 2.0, 4.0), Vector3(52.0, 14.0, 24.0), leaf_lit, "leaf")
		_soval(stage, kit, cup, Vector3(-35.0, 7.0, 6.0), Vector3(19.0, 10.0, 10.0), leaf_edge, "leaf", 0.38)
		_soval(stage, kit, cup, Vector3(35.0, 7.0, 6.0), Vector3(19.0, 10.0, 10.0), leaf_edge, "leaf", -0.38)

		# 晶莹高光水滴本体（极低粗糙度 + 满分清漆 + 冰白水润边缘光 + 内部水蓝透光）
		var drop: Node3D = toys.group(stage.objects, stage.pos(dp.x, dp.y, 26.0))
		var mat: StandardMaterial3D = _dyn_mat(stage, Color("#3dd4ff"), 0.05, 0.24, "gummy", 0.44)
		mat.metallic_specular = 0.98
		mat.clearcoat = 1.0
		mat.clearcoat_roughness = 0.03
		mat.rim_tint = 0.14
		mat.emission = Color("#6beaff")
		drop_mats.append(mat)
		var drop_mesh_node: MeshInstance3D = _add_part(drop, tear_mesh, Vector3(0.0, 4.0, 0.0), mat)
		drop_mesh_node.scale = Vector3(46.0, 50.0, 42.0)
		# 灵动有神豆豆眼（纯亮白小珠眼神光，绝无发灰污斑）与蜜桃粉腮红
		for s_idx in range(2):
			var sx: float = -1.0 if s_idx == 0 else 1.0
			_soval(stage, kit, drop, Vector3(sx * 13.5, -7.0, 39.2), Vector3(4.6, 6.2, 3.0), eye_c, "slot")
			_soval(stage, kit, drop, Vector3(sx * 13.5 - 1.5, -4.6, 42.0), Vector3(1.8, 2.0, 1.5), C_PAPER, "gold")
			_soval(stage, kit, drop, Vector3(sx * 23.0, -14.8, 35.8), Vector3(6.8, 4.2, 3.0), cheek_c, "gummy")
		var crown: Node3D = _add_spark_star(stage, kit, drop, Vector3(0.0, 82.0, 14.0), C_HONEY, 0.50)
		crown.visible = false
		crowns.append(crown)
		drops.append(drop)
	kit["drops"] = drops
	kit["drop_mats"] = drop_mats
	kit["crowns"] = crowns

	# 3D 起手悬停星冠标（浮于首颗待划露珠尖顶正上方干净空隙，配合 2D 高对比外轮廓避免在亮草地隐没）
	var start_star: Node3D = toys.group(stage.objects, stage.pos(p0.x, p0.y - 88.0, 32.0))
	var start_star_mat: StandardMaterial3D = _dyn_mat(stage, C_HONEY, 0.12, 0.42, "gold", 0.36)
	start_star_mat.emission = Color("#fff0a8")
	var s_star_mi: MeshInstance3D = _add_part(start_star, _ensure_star_mesh(stage), Vector3.ZERO, start_star_mat)
	s_star_mi.scale = Vector3(18.5, 18.5, 10.0)
	_soval(stage, kit, start_star, Vector3(0.0, 0.0, 8.0), Vector3(5.2, 5.2, 3.2), C_PAPER, "biscuit")
	kit["start_star"] = start_star
	kit["start_star_mat"] = start_star_mat

	kit["burst"] = _make_burst_items(stage, kit, stage.objects, pal, 6)


func _pose_dews(stage, _g, v, t: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var hold: float = float(v.hold)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var pts: Array = kit["pts"]
	var drops: Array = kit["drops"]
	var drop_mats: Array = kit["drop_mats"]
	var crowns: Array = kit["crowns"]
	var lit_colors: Array = kit["lit_colors"]
	var gem_mats: Array = kit["gem_mats"]
	var lit_count: int = 0
	var first_unlit: int = -1

	for i in range(3):
		var dp: Vector2 = v.play_pos(i)
		pts[i] = dp
		var lit: bool = bool(v.done_piece(i)) or hold > 0.0
		if lit:
			lit_count += 1
		elif first_unlit < 0:
			first_unlit = i
		var drop: Node3D = drops[i]
		var mat: StandardMaterial3D = drop_mats[i]
		var crown: Node3D = crowns[i]
		var phase: float = float(i) * 1.4
		if lit:
			var lc: Color = lit_colors[i]
			mat.albedo_color = Color(lc.r, lc.g, lc.b, 1.0)
			mat.emission = lc.lerp(Color("#fff9d6"), 0.40)
			mat.emission_energy_multiplier = 0.38 + (0.12 * sin(t * 4.5 + phase) if motion else 0.0)
			var hop: float = absf(sin(t * 3.8 + phase)) * 8.5 if motion else 4.0
			drop.position = stage.pos(dp.x, dp.y - hop - 5.0, 36.0)
			var sq: float = 0.035 * sin(t * 7.6 + phase) if motion else 0.0
			drop.scale = Vector3(1.06 - sq, 1.06 + sq, 1.06)
			drop.rotation.z = sin(t * 3.2 + phase) * 0.07 if motion else 0.0
			crown.visible = true
			crown.rotation.z = sin(t * 4.0 + phase) * 0.24 if motion else 0.0
			var gm: StandardMaterial3D = gem_mats[i]
			gm.albedo_color = lc
			gm.emission = lc.lerp(Color("#fff7cf"), 0.36)
			gm.emission_energy_multiplier = 0.52
			gm.roughness = 0.08
		else:
			var is_first: bool = i == first_unlit
			var sleep_c: Color = Color("#4be0ff") if is_first else Color("#38cfff")
			mat.albedo_color = sleep_c
			mat.emission = Color("#86f3ff") if is_first else Color("#5ce4ff")
			mat.emission_energy_multiplier = (0.34 + (0.10 * cos(t * 3.8) if motion else 0.06)) if is_first else 0.22
			var breath: float = sin(t * 2.4 + phase) * 0.035 if motion else 0.0
			var base_sc: float = 1.03 if is_first else 0.97
			drop.position = stage.pos(dp.x, dp.y, 26.0)
			drop.scale = Vector3(base_sc + breath, base_sc - breath, base_sc)
			drop.rotation.z = sin(t * 1.6 + phase) * 0.035 if motion else 0.0
			crown.visible = false
			var gm: StandardMaterial3D = gem_mats[i]
			# 未点亮进度珠统一呈沉稳未激活暗槽色，避免青蓝与浅黄混出灰白造成右侧已亮错觉
			gm.albedo_color = Color("#6e5446")
			gm.emission = Color("#7c6252")
			gm.emission_energy_multiplier = 0.04
			gm.roughness = 0.36

	# 两段 3D 水光连线珠链与划亮进度实时同步
	var seg_mats: Array = kit["seg_mats"]
	for seg_i in range(2):
		var s_mat: StandardMaterial3D = seg_mats[seg_i]
		var seg_lit: bool = (bool(v.done_piece(seg_i)) and bool(v.done_piece(seg_i + 1))) or hold > 0.0
		if seg_lit:
			s_mat.albedo_color = C_HONEY.lerp(C_CREAM, 0.42)
			s_mat.emission = Color("#fff4ba")
			s_mat.emission_energy_multiplier = 0.56 + (0.12 * sin(t * 4.2 + float(seg_i)) if motion else 0.0)
		else:
			var sp_seg: float = (cos(t * 3.4 - float(seg_i) * 1.1) + 1.0) * 0.5 if motion else 0.85
			s_mat.albedo_color = C_HONEY.lerp(C_CREAM, 0.22)
			s_mat.emission = Color("#ffe596")
			s_mat.emission_energy_multiplier = 0.32 + 0.20 * sp_seg

	# 3D 顶部起手星冠随首颗未点亮露珠轻柔呼吸悬停，首帧与低动态保持饱满亮态且完全不碰叶片
	var start_star: Node3D = kit["start_star"]
	var start_star_mat: StandardMaterial3D = kit["start_star_mat"]
	if first_unlit >= 0 and hold <= 0.0:
		var fp: Vector2 = pts[first_unlit]
		var sp: float = (cos(t * 3.6) + 1.0) * 0.5 if motion else 0.88
		start_star.visible = true
		start_star.position = stage.pos(fp.x, fp.y - 88.0 - (4.0 * sp if motion else 0.0), 34.0)
		start_star.scale = Vector3.ONE * (0.96 + 0.14 * sp)
		start_star.rotation.z = sin(t * 2.8) * 0.16 if motion else 0.0
		start_star_mat.emission_energy_multiplier = 0.40 + 0.24 * sp
	else:
		start_star.visible = false

	var medallion: Node3D = kit["medallion"]
	var m_sc: float = 0.99 + float(lit_count) * 0.022 + (sin(minf(win_prog * 2.2, 1.0) * PI) * 0.06 if (hold > 0.0 and motion) else 0.0)
	medallion.scale = Vector3.ONE * m_sc

	# 整座落地大台基统一扎实草地投影 + 左右圆台墩加强接触核影（零半空悬浮影）
	var p0: Vector2 = pts[0]
	var p2: Vector2 = pts[2]
	_ground_shadow(stage, 640.0, 540.0, 290.0, 26.0, 0.45, 0.26)
	stage.shadows.append([p0.x + 6.0, 537.0, 68.0, 16.0, 0.40, true])
	stage.shadows.append([p2.x + 6.0, 537.0, 68.0, 16.0, 0.40, true])

	var burst: Array = kit["burst"]
	_pose_burst_items(burst, stage.pos(640.0, 384.0, 50.0), win_prog, t, 248.0, 140.0, motion)


func _dews_draw_swipe_path(h, p0: Vector2, p1: Vector2, p2: Vector2, v, hold: float, first_unlit: int, ht: float, motion: bool) -> void:
	# 玩法 2 专属：贯穿三颗露珠的高对比连划轨道、引导珠与实心方向箭头（过露珠面部自动退让不遮笑脸，首帧与低动态均醒目）
	var ctrl: Vector2 = p1 * 2.0 - (p0 + p2) * 0.5
	var centers: Array[Vector2] = [p0, p1, p2]
	var steps: int = 36
	for k in range(steps):
		var u0: float = float(k) / float(steps)
		var u1: float = float(k + 1) / float(steps)
		var um: float = (u0 + u1) * 0.5
		var a_pt: Vector2 = _quad_bezier(p0, ctrl, p2, u0)
		var b_pt: Vector2 = _quad_bezier(p0, ctrl, p2, u1)
		var m_pt: Vector2 = (a_pt + b_pt) * 0.5
		var min_d: float = 999.0
		for c_pt in centers:
			min_d = minf(min_d, m_pt.distance_to(c_pt))
		# 在三颗露珠净空间保持深边蜜金实感连轨，进入露珠面部轮廓内完全退让不遮挡眼睛与腮红
		var alpha_k: float = smoothstep(40.0, 54.0, min_d)
		if alpha_k <= 0.01:
			continue
		var seg_idx: int = 0 if um < 0.5 else 1
		var seg_lit: bool = (bool(v.done_piece(seg_idx)) and bool(v.done_piece(seg_idx + 1))) or hold > 0.0
		if seg_lit:
			h.draw_line(a_pt, b_pt, Color(C_SLOT_DARK, 0.72 * alpha_k), 17.6, true)
			h.draw_line(a_pt, b_pt, Color(C_HONEY, 0.98 * alpha_k), 11.4, true)
			h.draw_line(a_pt, b_pt, Color(C_PAPER, 0.96 * alpha_k), 5.0, true)
		else:
			var wave: float = (cos(ht * 3.8 - um * 7.0) + 1.0) * 0.5 if motion else 0.88
			var boost: float = 1.0 if seg_idx == first_unlit else 0.92
			h.draw_line(a_pt + Vector2(0.0, 2.0), b_pt + Vector2(0.0, 2.0), Color(0.24, 0.12, 0.06, 0.28 * alpha_k * boost), 17.4, true)
			h.draw_line(a_pt, b_pt, Color(C_SLOT_DARK, 0.86 * alpha_k * boost), 16.0, true)
			h.draw_line(a_pt, b_pt, Color(C_HONEY, (0.90 + 0.10 * wave) * alpha_k * boost), 10.2, true)
			h.draw_line(a_pt, b_pt, Color(C_CREAM, (0.86 + 0.14 * wave) * alpha_k * boost), 3.8, true)

	# 两段未划连线均配高对比深边引导珠与居中实心方向箭头，直观传达“从左向右连续弧划”手势
	var seg_beads: Array = [[0.145, 0.205, 0.35], [0.65, 0.705, 0.85]]
	var arrow_us: Array[float] = [0.285, 0.785]
	for seg_i in range(2):
		var seg_lit: bool = (bool(v.done_piece(seg_i)) and bool(v.done_piece(seg_i + 1))) or hold > 0.0
		var au: float = arrow_us[seg_i]
		if seg_lit:
			if motion:
				var su: float = lerpf(0.16 if seg_i == 0 else 0.66, 0.34 if seg_i == 0 else 0.84, fmod(ht * 0.9 + float(seg_i) * 0.45, 1.0))
				h.sparkle(_quad_bezier(p0, ctrl, p2, su), 13.0, C_CREAM)
		else:
			var active_seg: bool = seg_i == first_unlit
			var b_list: Array = seg_beads[seg_i]
			for bi in range(b_list.size()):
				var bu: float = float(b_list[bi])
				var bp: Vector2 = _quad_bezier(p0, ctrl, p2, bu)
				var b_wave: float = (cos(ht * 4.0 - bu * 8.0) + 1.0) * 0.5 if motion else 0.88
				var b_rad: float = (5.4 if bi == 1 else 4.8) if active_seg else 4.6
				_draw_contrast_bead(h, bp, b_rad, (0.90 + 0.10 * b_wave) if active_seg else (0.82 + 0.12 * b_wave))
			var tip_p: Vector2 = _quad_bezier(p0, ctrl, p2, au + 0.018)
			var prev_p: Vector2 = _quad_bezier(p0, ctrl, p2, au - 0.036)
			var d_vec: Vector2 = tip_p - prev_p
			if d_vec.length_squared() > 0.01:
				var a_pulse: float = (cos(ht * 4.0 - float(seg_i) * 1.1) + 1.0) * 0.5 if motion else 0.88
				var a_alpha: float = (0.94 + 0.06 * a_pulse) if active_seg else (0.88 + 0.10 * a_pulse)
				_draw_solid_guide_arrow(h, tip_p, d_vec.normalized(), 17.5 if active_seg else 15.8, 11.8 if active_seg else 10.6, a_alpha)

	# 一笔连续滑动流光星珠（首帧起于首段出发净空 u=0.17 避免藏进露珠面部，低动态同样稳停于出发净空段）
	if first_unlit >= 0 and hold <= 0.0:
		var static_u: float = 0.17 if first_unlit == 0 else 0.67
		var flow_u: float = fmod(ht * 0.45 + static_u, 1.0) if motion else static_u
		var flow_pt: Vector2 = _quad_bezier(p0, ctrl, p2, flow_u)
		var min_fd: float = 999.0
		for c_pt in centers:
			min_fd = minf(min_fd, flow_pt.distance_to(c_pt))
		var vis_f: float = smoothstep(34.0, 50.0, min_fd)
		if vis_f > 0.05:
			h.draw_circle(flow_pt, 13.5, Color(C_SLOT_DARK, 0.34 * vis_f), true, -1.0, true)
			h.draw_circle(flow_pt, 11.5, Color(C_HONEY, 0.52 * vis_f), true, -1.0, true)
			h.sparkle(flow_pt, 13.0 * (0.84 + 0.16 * vis_f), Color(C_PAPER, 0.98 * vis_f))


func _dews_draw_start_halo(h, dp: Vector2, ht: float, motion: bool) -> void:
	# 玩法 2 起手露珠贴形暖金光弧：沿水滴上半轮廓包绕，止于绿叶托杯上方（y <= dp.y + 14），绝不切叶片且首帧醒目
	var fp: float = (cos(ht * 3.6) + 1.0) * 0.5 if motion else 0.88
	var expand: float = (2.2 * fp) if motion else 1.2
	var a: float = 0.82 + 0.18 * fp
	var arc_pts: PackedVector2Array = PackedVector2Array([
		dp + Vector2(-52.0 - expand, 14.0),
		dp + Vector2(-52.5 - expand, -2.0),
		dp + Vector2(-46.0 - expand * 0.9, -20.0),
		dp + Vector2(-34.5 - expand * 0.8, -38.0),
		dp + Vector2(-20.5 - expand * 0.7, -55.0 - expand * 0.3),
		dp + Vector2(-9.5 - expand * 0.4, -67.0 - expand * 0.7),
		dp + Vector2(0.0, -72.5 - expand),
		dp + Vector2(9.5 + expand * 0.4, -67.0 - expand * 0.7),
		dp + Vector2(20.5 + expand * 0.7, -55.0 - expand * 0.3),
		dp + Vector2(34.5 + expand * 0.8, -38.0),
		dp + Vector2(46.0 + expand * 0.9, -20.0),
		dp + Vector2(52.5 + expand, -2.0),
		dp + Vector2(52.0 + expand, 14.0)
	])
	h.draw_polyline(arc_pts, Color(C_HONEY, 0.26 * a), 14.0, true)
	h.draw_polyline(arc_pts, Color(C_SLOT_DARK, 0.82 * a), 9.4, true)
	h.draw_polyline(arc_pts, Color(C_HONEY.lerp(C_CREAM, 0.18), 0.98 * a), 4.8, true)
	h.draw_polyline(arc_pts, Color(C_CREAM, 0.88 * a), 1.8, true)
	# 两端圆润收口珠 + 尖顶高对比暗边起手金星（亮草地上第一眼锁定起点）
	var end_indices: Array[int] = [0, arc_pts.size() - 1]
	for end_i: int in end_indices:
		var ep: Vector2 = arc_pts[end_i]
		h.draw_circle(ep, 4.6, Color(C_SLOT_DARK, 0.82 * a), true, -1.0, true)
		h.draw_circle(ep, 2.8, Color(C_CREAM, 0.96 * a), true, -1.0, true)
	var star_p: Vector2 = dp + Vector2(0.0, -88.0 - (4.0 * fp if motion else 0.0))
	h.draw_circle(star_p, 18.5 + 2.5 * fp, Color(C_HONEY, 0.28 * a), true, -1.0, true)
	h.emblem(star_p + Vector2(0.0, 1.5), 16.5 + 1.5 * fp, Color(C_SLOT_DARK, 0.82 * a), "star")
	h.emblem(star_p, 12.6 + 1.2 * fp, Color(C_HONEY, 0.98 * a), "star")
	h.sparkle(star_p, 10.0 + 1.4 * fp, Color(C_PAPER, 0.98 * a))


func _paint_dews(h, g, v, pal: Dictionary) -> void:
	var hold: float = float(v.hold)
	var motion: bool = bool(g.state.motion)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var ht: float = float(h.time)
	var et: float = float(g.elapsed) if motion else 0.0
	var p0: Vector2 = v.play_pos(0)
	var p1: Vector2 = v.play_pos(1)
	var p2: Vector2 = v.play_pos(2)
	var pts: Array = [p0, p1, p2]
	var lit_count: int = 0
	var first_unlit: int = -1
	for i in range(3):
		var lit: bool = bool(v.done_piece(i)) or hold > 0.0
		if lit:
			lit_count += 1
		elif first_unlit < 0:
			first_unlit = i

	# 一笔连划柔和光带、居中单箭头与流光导引星珠（串联三颗露珠中心，绝不切绿叶或遮笑脸）
	_dews_draw_swipe_path(h, p0, p1, p2, v, hold, first_unlit, ht, motion)

	# 三颗露珠的晶莹玻璃釉面高光、底部透光折射月牙与轻柔无硬边起手微光（移除切叶片土星环与铁丝圈）
	for i in range(3):
		var dp: Vector2 = pts[i]
		var lit: bool = bool(v.done_piece(i)) or hold > 0.0
		var phase: float = float(i) * 1.4
		var hop: float = (absf(sin(et * 3.8 + phase)) * 8.5 if motion else 4.0) if lit else 0.0
		var drop_c: Vector2 = Vector2(dp.x, dp.y - (hop + 5.0 if lit else 0.0))
		var sc: float = 1.06 if lit else (1.02 if i == first_unlit else 0.97)
		_draw_dew_gloss(h, drop_c, sc, lit)
		if lit:
			var pulse: float = 0.72 + 0.25 * sin(ht * 4.0 + float(i)) if motion else 0.85
			h.draw_circle(drop_c + Vector2(0.0, -4.0), 58.0, Color(1.0, 0.94, 0.66, 0.24 * pulse), true, -1.0, true)
			h.sparkle(drop_c + Vector2(36.0, -46.0), 12.0 * pulse, C_CREAM)
		elif i == first_unlit and hold <= 0.0:
			# 贴合露珠上半轮廓的高对比暖金起手光弧 + 暗边顶部金星，自然标示起点且绝不切绿叶边缘
			_dews_draw_start_halo(h, dp, ht, motion)

	# 中央下方 4:3 舒展放大绘本画芯（居中于 y = 443，与中露珠荷叶底沿及前排水晶灯均留足呼吸空间）
	var m_sc: float = 0.99 + float(lit_count) * 0.022 + (sin(minf(win_prog * 2.2, 1.0) * PI) * 0.06 if (hold > 0.0 and motion) else 0.0)
	var illus: Texture2D = _get_illustration(v, int(v.index))
	var art_w: float = 150.0 * m_sc
	var art_h: float = 112.5 * m_sc
	var art_box: Rect2 = Rect2(640.0 - art_w * 0.5, 443.0 - art_h * 0.5, art_w, art_h)
	if lit_count > 0:
		h.draw_circle(Vector2(640.0, 443.0), 82.0 * m_sc, Color(1.0, 0.95, 0.72, 0.14 * float(lit_count)), true, -1.0, true)
	if illus != null:
		var a_val: float = 0.90 + float(lit_count) * 0.033
		_draw_tex_rrect(h, illus, art_box, 8.5 * m_sc, Color(1.0, 1.0, 1.0, clampf(a_val, 0.0, 1.0)))
		_draw_rrect_stroke(h, art_box.grow(1.2), 9.2 * m_sc, Color(C_WOOD_LIGHT, 0.84), 2.0)
	else:
		var icon_sz: float = 102.0 * m_sc
		_draw_icon_fit(h, v.icon(int(v.index)), Rect2(640.0 - icon_sz * 0.5, 443.0 - icon_sz * 0.5, icon_sz, icon_sz), 0.88 + float(lit_count) * 0.04)

	if first_unlit >= 0 and float(g.idle) > 2.8:
		h.hint(pts[first_unlit] + Vector2(0.0, 38.0), C_HONEY)
		var gu: float = fmod(ht * 0.65, 1.0) if motion else 0.5
		var ctrl_p: Vector2 = p1 * 2.0 - (p0 + p2) * 0.5
		h.sparkle(_quad_bezier(p0, ctrl_p, p2, gu), 15.0, C_CREAM)

	if hold > 0.0:
		_draw_win_burst(h, Vector2(640.0, 446.0), 102.0, win_prog, pal)


func _draw_dew_gloss(h, center: Vector2, sc: float, lit: bool) -> void:
	# 顺应水滴 3D 曲率的双层柔边纯净玻璃釉光弧 + 顶部露珠亮点 + 底部柔和折射焦散反光（绝不遮挡双眼与腮红）
	var gloss_pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(-10.5, -36.5) * sc,
		center + Vector2(-18.5, -24.0) * sc,
		center + Vector2(-24.5, -10.5) * sc,
		center + Vector2(-27.0, 2.0) * sc
	])
	h.draw_polyline(gloss_pts, Color(1.0, 1.0, 1.0, 0.28 if lit else 0.34), 9.2 * sc, true)
	h.draw_polyline(gloss_pts, Color(1.0, 1.0, 1.0, 0.80 if lit else 0.88), 4.2 * sc, true)
	h.draw_circle(center + Vector2(-18.5, -24.0) * sc, 3.8 * sc, Color(1.0, 1.0, 1.0, 0.94), true, -1.0, true)
	h.draw_circle(center + Vector2(-9.5, -42.5) * sc, 2.6 * sc, Color(1.0, 1.0, 1.0, 0.84), true, -1.0, true)
	# 水滴腹底弯月透光折射光（让水晶露珠清澈鲜润有通透体积感）
	var caust_col: Color = Color(1.0, 0.98, 0.84, 0.56) if lit else Color(0.76, 0.98, 1.0, 0.62)
	h.draw_arc(center + Vector2(0.0, 10.0) * sc, 31.0 * sc, PI * 0.14, PI * 0.74, 18, caust_col, 4.4 * sc, true)


func _draw_dir_chevron(h, tip: Vector2, dir: Vector2, size: float, col: Color, line_w: float) -> void:
	# 沿任意切线方向绘制双层焦糖描边方向箭头，确保连划方向一目了然
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var w1: Vector2 = tip - dir * size + perp * (size * 0.76)
	var w2: Vector2 = tip - dir * size - perp * (size * 0.76)
	var pts: Array = [w1, tip, w2]
	h.line(pts, Color(C_CARAMEL, 0.70 * col.a), line_w + 3.4)
	h.line(pts, col, line_w)


# ==============================================================================
# 玩法 3：三枚玻璃罩配对（目标框立体支撑拱架 + 弧面透视玻璃罩与圆台底托 + 三项 100% 均等可点提示）
# ==============================================================================

func _make_eggs(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)
	var cyl_mesh: ArrayMesh = _ensure_cyl_mesh(stage)
	var tilt_x: Vector3 = Vector3(0.24, 0.0, 0.0)

	# 上方目标精装木金相框（居中于 EGG_REF_Y = 210，为顶栏胶囊及状态栏安全区预留充裕净空，四角铜钉强化“固定参照窗”身份）
	var ref_box: Node3D = toys.group(stage.objects, stage.pos(640.0, EGG_REF_Y, 12.0))
	kit["ref_box"] = ref_box
	_sblock(stage, kit, ref_box, Vector3(0.0, -4.0, -22.0), Vector3(170.0, 130.0, 22.0), C_WOOD_DEEP.lerp(C_WOOD, 0.24), 18.5, "wood")
	_sblock(stage, kit, ref_box, Vector3(0.0, -1.5, -14.0), Vector3(166.0, 126.0, 20.0), C_WOOD, 17.0, "wood")
	_sblock(stage, kit, ref_box, Vector3(0.0, 0.0, -5.0), Vector3(156.0, 118.0, 15.0), C_BRASS, 15.0, "gold")
	_sblock(stage, kit, ref_box, Vector3(0.0, 0.0, 4.0), Vector3(146.0, 109.0, 10.0), C_IVORY_3D, 12.0, "biscuit")
	# 四角对称黄铜固定铆钉（区分上方不可点样本画框与下方三枚可点按玻璃展罩）
	for rx_i in range(2):
		var rx_s: float = -1.0 if rx_i == 0 else 1.0
		for ry_i in range(2):
			var ry_s: float = -1.0 if ry_i == 0 else 1.0
			_soval(stage, kit, ref_box, Vector3(rx_s * 75.5, ry_s * 54.5, 7.0), Vector3(3.8, 3.8, 3.0), C_BRASS, "gold")
	# 目标框底部圆润承托木台与黄铜压条（严丝合缝坐于后方双柱横梁上）
	_sblock(stage, kit, ref_box, Vector3(0.0, -66.5, -22.0), Vector3(192.0, 13.0, 52.0), C_WOOD_DEEP, 6.0, "wood")
	_sblock(stage, kit, ref_box, Vector3(0.0, -62.5, -10.0), Vector3(180.0, 7.0, 28.0), C_WOOD_LIGHT, 3.4, "wood")
	_sblock(stage, kit, ref_box, Vector3(0.0, -60.0, 3.0), Vector3(164.0, 4.0, 8.0), C_BRASS, 1.8, "gold")
	# 左右对称小星徽章（纯视觉平衡，无方向暗示）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_soval(stage, kit, ref_box, Vector3(sx * 89.0, 0.0, 2.0), Vector3(13.0, 13.0, 9.5), C_IVORY_3D, "biscuit")
		_sstar(stage, kit, ref_box, Vector3(sx * 89.0, 0.0, 10.5), 9.2, C_HONEY, "gold")

	# 下方精雕暖木展示台（温和下移至 y=530 并微收底脚至 y<=556，兼顾顶部安全区与手机底栏呼吸空间）
	var counter: Node3D = toys.group(stage.objects, stage.pos(640.0, 530.0, -28.0))
	var counter_deep: Color = C_WOOD_DEEP.lerp(C_WOOD, 0.22)
	_sblock(stage, kit, counter, Vector3(0.0, -5.0, -16.0), Vector3(612.0, 32.0, 96.0), counter_deep, 14.0, "wood")
	_sblock(stage, kit, counter, Vector3(0.0, 5.0, -4.0), Vector3(600.0, 22.0, 86.0), C_WOOD, 11.0, "wood")
	_sblock(stage, kit, counter, Vector3(0.0, 14.0, 4.0), Vector3(584.0, 14.0, 74.0), C_WOOD_LIGHT, 6.5, "wood")
	# 展台正面凹缝与对称黄铜钉
	_sblock(stage, kit, counter, Vector3(0.0, 3.0, 40.0), Vector3(564.0, 4.0, 4.0), C_WOOD_DEEP, 1.5, "wood")
	var brass_xs: Array[float] = [-254.0, -116.0, 116.0, 254.0]
	for bx in brass_xs:
		_soval(stage, kit, counter, Vector3(bx, 3.0, 43.0), Vector3(4.2, 4.2, 3.2), C_BRASS, "gold")
	# 展台底部三只厚实圆木脚座（与三座玻璃罩中心严格对齐）
	for f_idx in range(3):
		var fx: float = (float(f_idx) - 1.0) * 232.0
		_sblock(stage, kit, counter, Vector3(fx, -18.0, -12.0), Vector3(58.0, 16.0, 56.0), C_WOOD_DEEP.lerp(C_WOOD, 0.15), 7.5, "wood")
		_sblock(stage, kit, counter, Vector3(fx, -14.5, -4.0), Vector3(46.0, 10.0, 44.0), C_WOOD, 4.5, "wood")
	# 上方目标框实体展示支撑架（位于后景 z = -18，去除横梁正中下垂小坠以拉清与中罩顶钮的净空）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var px: float = sx * 116.0
		_scyl(stage, kit, counter, Vector3(px, 21.0, -18.0), 11.5, 11.0, C_WOOD_DEEP, "wood")
		_scyl(stage, kit, counter, Vector3(px, 27.0, -18.0), 9.5, 6.0, C_BRASS, "gold")
		_scyl(stage, kit, counter, Vector3(px, 136.0, -18.0), 6.8, 220.0, C_WOOD, "wood")
		_scyl(stage, kit, counter, Vector3(px, 138.0, -18.0), 8.6, 8.0, C_BRASS, "gold")
		_scyl(stage, kit, counter, Vector3(px, 243.0, -18.0), 10.5, 10.0, C_GOLD_DEEP, "gold")
		_soval(stage, kit, counter, Vector3(sx * 125.0, 250.0, -18.0), Vector3(7.5, 7.5, 7.5), C_HONEY, "gold")
	# 顶部横向雕花实木承托梁（底沿利落平整，与下方三座玻璃罩顶钮保持 31px 舒朗净空）
	_sblock(stage, kit, counter, Vector3(0.0, 249.0, -18.0), Vector3(246.0, 13.0, 24.0), C_WOOD_DEEP, 6.0, "wood")
	_sblock(stage, kit, counter, Vector3(0.0, 252.0, -14.0), Vector3(234.0, 6.5, 16.0), C_WOOD_LIGHT, 3.0, "wood")
	# 地貌角饰置于台脚外前侧并适度内收，避免平板端逼近左右角色
	_add_ground_accent(stage, kit, counter, Vector3(-298.0, -21.0, 34.0), 0.66, C_HONEY, zone, -1.0)
	_add_ground_accent(stage, kit, counter, Vector3(298.0, -21.0, 34.0), 0.66, pal["accent"], zone, 1.0)

	# 三座权重 100% 均等的 3D 弧面纵深玻璃钟罩与立体微俯视圆台可按底座（共用同一发光底环材质，绝不泄密）
	var eggs: Array = []
	var caps: Array = []
	var glow_rings: Array = []
	var pad_glow_mat: StandardMaterial3D = _dyn_mat(stage, C_HONEY, 0.14, 0.36, "gold", 0.38)
	pad_glow_mat.emission = Color("#ffe792")
	kit["pad_glow_mat"] = pad_glow_mat
	var base_pts: Array = [Vector2(408.0, 420.0), Vector2(640.0, 420.0), Vector2(872.0, 420.0)]
	var dome_mesh: ArrayMesh = _ensure_dome_mesh(stage)
	var glass_c: Color = C_GLASS_TINT.lerp(C_PAPER, 0.24)
	glass_c.a = 0.26
	var tone_light_c: Color = pal["tone_light"]
	var pad_main: Color = C_CREAM.lerp(tone_light_c, 0.24)
	var pad_lip: Color = C_PAPER.lerp(C_CREAM, 0.45)
	var pad_deep: Color = C_WOOD_LIGHT.lerp(tone_light_c, 0.22)
	for i in range(3):
		var ep: Vector2 = v.play_pos(i)
		if ep.length_squared() < 1.0:
			ep = base_pts[i]
		var cup_x: float = ep.x - 640.0
		# 展台顶面微俯视椭圆黄铜嵌杯座（展现清晰弧面承托纵深）
		var sock_wood: MeshInstance3D = _add_part(counter, cyl_mesh, Vector3(cup_x, 21.0, 14.0), _mat(stage, kit, counter_deep, "wood"))
		sock_wood.scale = Vector3(85.0, 8.0, 38.0)
		sock_wood.rotation = tilt_x
		var sock_brass: MeshInstance3D = _add_part(counter, cyl_mesh, Vector3(cup_x, 23.5, 15.0), _mat(stage, kit, C_BRASS, "gold"))
		sock_brass.scale = Vector3(79.5, 6.0, 35.5)
		sock_brass.rotation = tilt_x

		var egg: Node3D = toys.group(stage.objects, stage.pos(ep.x, ep.y + EGG_VIS_DY, 28.0))
		# 上半清透钟形玻璃罩（微收罩高至 144，四角留足通透余量并下收至海港海平线之下）
		var cap: Node3D = toys.group(egg)
		var dome_out: MeshInstance3D = _add_part(cap, dome_mesh, Vector3(0.0, -48.0, -8.0), _mat(stage, kit, glass_c, "frost"))
		dome_out.scale = Vector3(95.0, 144.0, 44.0)
		# 微俯视贴合罩口的精工黄铜圆环领（呈现立体椭圆弧面底沿，告别平直切割感）
		var rim_collar: MeshInstance3D = _add_part(cap, cyl_mesh, Vector3(0.0, -48.0, -8.0), _mat(stage, kit, C_BRASS, "gold"))
		rim_collar.scale = Vector3(96.0, 7.2, 44.5)
		rim_collar.rotation = tilt_x
		_scyl(stage, kit, cap, Vector3(0.0, 97.5, -8.0), 8.5, 5.5, C_GOLD_DEEP, "gold")
		_soval(stage, kit, cap, Vector3(0.0, 103.5, -8.0), Vector3(9.5, 8.0, 8.0), C_HONEY, "gold")
		_icing_dot(stage, kit, cap, Vector3(-2.6, 105.8, -0.2), Vector3(2.8, 1.9, 1.5), 0.35)
		caps.append(cap)

		# 罩内精装 4:3 画卡托框（视觉中心落在 y=424 紧扣 v.play_pos(i) 点击心，四角距穹壁留足清晰玻璃空隙）
		_sblock(stage, kit, egg, Vector3(0.0, 6.0, -21.0), Vector3(138.0, 106.0, 12.0), C_WOOD, 11.5, "wood")
		_sblock(stage, kit, egg, Vector3(0.0, 6.0, -15.0), Vector3(133.0, 101.0, 8.0), C_BRASS, 10.5, "gold")
		_sblock(stage, kit, egg, Vector3(0.0, 6.0, -11.5), Vector3(129.0, 97.0, 5.0), C_IVORY_3D, 9.5, "biscuit")
		var slot_bar: MeshInstance3D = _sblock(stage, kit, egg, Vector3(0.0, -45.0, -11.0), Vector3(110.0, 9.0, 18.0), C_WOOD_DEEP, 3.6, "wood")
		slot_bar.rotation = tilt_x
		var slot_trim: MeshInstance3D = _sblock(stage, kit, egg, Vector3(0.0, -43.0, -8.0), Vector3(102.0, 4.5, 13.0), C_BRASS, 2.0, "gold")
		slot_trim.rotation = tilt_x

		# 下半微俯视三层立体奶油搪瓷可按圆台底托（共享暖金底座光盘 + 深框亮金星形按压钮，三座完全一致）
		var pad_top_m: MeshInstance3D = _add_part(egg, cyl_mesh, Vector3(0.0, -53.0, -8.0), _mat(stage, kit, pad_lip, "gummy"))
		pad_top_m.scale = Vector3(93.5, 6.0, 44.0)
		pad_top_m.rotation = tilt_x
		var pad_body_m: MeshInstance3D = _add_part(egg, cyl_mesh, Vector3(0.0, -61.5, -8.0), _mat(stage, kit, pad_main, "gummy"))
		pad_body_m.scale = Vector3(90.0, 16.0, 42.0)
		pad_body_m.rotation = tilt_x
		var pad_skirt_m: MeshInstance3D = _add_part(egg, cyl_mesh, Vector3(0.0, -70.5, -8.0), _mat(stage, kit, pad_deep, "wood"))
		pad_skirt_m.scale = Vector3(83.0, 9.0, 38.5)
		pad_skirt_m.rotation = tilt_x
		# 3D 底座纤薄立体暖金呼吸光盘（严密收在玻璃罩直径内，三座完全同款同频，一眼明示三个均等可点区域）
		var g_ring: MeshInstance3D = _add_part(egg, cyl_mesh, Vector3(0.0, -72.8, -8.0), pad_glow_mat)
		g_ring.rotation = tilt_x
		g_ring.scale = Vector3(93.5, 4.8, 44.0)
		glow_rings.append(g_ring)
		# 圆台前弧高对比立体可按按钮（深可可嵌框 + 奶油圈 + 饱满蜜金凸键 + 亮白星标，三项完全均等）
		_soval(stage, kit, egg, Vector3(0.0, -62.5, 32.5), Vector3(19.5, 13.0, 6.2), C_SLOT_DARK, "wood")
		_soval(stage, kit, egg, Vector3(0.0, -62.5, 35.8), Vector3(16.2, 10.6, 5.2), C_CREAM, "biscuit")
		_soval(stage, kit, egg, Vector3(0.0, -62.5, 38.4), Vector3(13.6, 8.8, 4.8), C_HONEY, "gold")
		var btn_star: MeshInstance3D = _sstar(stage, kit, egg, Vector3(0.0, -62.5, 42.0), 7.8, C_PAPER, "biscuit")
		btn_star.scale = Vector3(7.8, 7.8, 3.2)
		_icing_dot(stage, kit, egg, Vector3(-40.0, -59.0, 29.0), Vector3(9.5, 3.4, 3.0), 0.25)
		eggs.append(egg)

	kit["eggs"] = eggs
	kit["caps"] = caps
	kit["glow_rings"] = glow_rings
	kit["burst"] = _make_burst_items(stage, kit, stage.objects, pal, 6)


func _pose_eggs(stage, g, v, t: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var hold: float = float(v.hold)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var target: int = int(v.target)
	var wrong: int = int(g.wrong)
	var shake: float = float(g.shake)
	var sel: int = int(g.selected)
	var eggs: Array = kit["eggs"]
	var caps: Array = kit["caps"]
	var glow_rings: Array = kit["glow_rings"]
	var pad_glow_mat: StandardMaterial3D = kit["pad_glow_mat"]
	var target_pos: Vector2 = Vector2(640.0, 420.0)

	# 上方目标框稳稳坐于双立柱承托横梁之上（视觉中心 EGG_REF_Y = 210，为顶部胶囊留足安全净空）
	var ref_box: Node3D = kit["ref_box"]
	ref_box.position = stage.pos(640.0, EGG_REF_Y, 12.0)

	# 三座玻璃罩底座共享的柔和呼吸暖金底光（首帧与低动态保持饱满亮态，待机 100% 同步均等零泄密）
	var glow_p: float = (cos(t * 2.6) + 1.0) * 0.5 if motion else 0.88
	pad_glow_mat.emission_energy_multiplier = 0.34 + 0.22 * glow_p

	var idle_bob: float = sin(t * 2.2) * 1.4 if motion else 0.0
	for i in range(3):
		var ep: Vector2 = v.play_pos(i)
		var egg: Node3D = eggs[i]
		var cap: Node3D = caps[i]
		var g_ring: MeshInstance3D = glow_rings[i]
		var dx: float = 0.0
		# 三座玻璃罩待机同频轻呼吸、零倾斜偏差，确保 3D 罩壁与 2D 画卡/轮廓严格锁合且权重 100% 均等
		var dy: float = -idle_bob
		var rot_z: float = 0.0
		var sc: float = 1.0
		var is_pressed: bool = hold <= 0.0 and sel == i

		if is_pressed:
			dy = 5.0
			sc = 0.965
		if i == wrong and shake > 0.0:
			dx = sin(shake * 36.0) * minf(shake, 1.0) * 14.0
			rot_z = sin(shake * 36.0) * minf(shake, 1.0) * 0.11
		if hold > 0.0:
			if i == target:
				target_pos = ep
				var jump: float = sin(minf(win_prog * 2.0, 1.0) * PI) * 18.0 if motion else 10.0
				dy = -jump
				sc = 1.07
				rot_z = sin(t * 7.0) * 0.035 if motion else 0.0
				cap.position = Vector3(0.0, 34.0 * smoothstep(0.0, 0.5, win_prog), 14.0)
				g_ring.visible = true
			else:
				dy = 0.0
				sc = 0.94
				cap.position = Vector3.ZERO
				g_ring.visible = false
		else:
			cap.position = Vector3.ZERO
			g_ring.visible = true

		var vis_y: float = ep.y + EGG_VIS_DY
		egg.position = stage.pos(ep.x + dx, vis_y + dy, 46.0 if (hold > 0.0 and i == target) else 28.0)
		egg.scale = Vector3.ONE * sc
		egg.rotation.z = rot_z
		stage.shadows.append([ep.x + dx + 4.0, vis_y + 80.0, 72.0 * sc, 14.0, 0.28])

	# 展台与三只木脚扎实接地软影（底沿位于 y <= 556，手机底栏与挖孔安全无压）
	_ground_shadow(stage, 640.0, 556.0, 308.0, 19.0, 0.36, 0.19)
	for f_idx in range(3):
		var fx: float = 640.0 + (float(f_idx) - 1.0) * 232.0
		stage.shadows.append([fx + 3.0, 554.0, 42.0, 10.0, 0.28])
	var burst: Array = kit["burst"]
	_pose_burst_items(burst, stage.pos(target_pos.x, target_pos.y + EGG_VIS_DY - 16.0, 60.0), win_prog, t, 128.0, 124.0, motion)


func _build_bell_jar_pts(cx: float, bot_y: float, spring_y: float, wall_rx: float, arch_rx: float, arch_ry: float, bot_arc_ry: float) -> PackedVector2Array:
	# 闭合的钟形玻璃罩+微俯视弧底圆台外廓点列，严密贴合立体底托，用于均等可点击提示、按压与对错描边
	var pts: PackedVector2Array = PackedVector2Array()
	var dome_c: Vector2 = Vector2(cx, spring_y)
	var arch_steps: int = 28
	for k in range(arch_steps + 1):
		var ang: float = lerpf(PI, TAU, float(k) / float(arch_steps))
		pts.append(dome_c + Vector2(cos(ang) * arch_rx, sin(ang) * arch_ry))
	# 沿右壁直下并平滑包绕圆台前弯椭圆底沿（与 0.24 rad 微俯视底托完全贴合）
	var rim_y: float = bot_y - bot_arc_ry
	pts.append(Vector2(cx + wall_rx, rim_y))
	var bot_steps: int = 20
	for k in range(1, bot_steps + 1):
		var ang: float = lerpf(0.0, PI, float(k) / float(bot_steps))
		pts.append(Vector2(cx + cos(ang) * wall_rx, rim_y + sin(ang) * bot_arc_ry))
	pts.append(pts[0])
	return pts


func _eggs_draw_match_sparks(h, v, ht: float, motion: bool) -> void:
	# 玩法 3 专属：位于三座玻璃罩正上方净空的三枚 100% 均等向下实心金箭头（明确“看上面、点下面三选一”，绝不指向答案）
	var pulse: float = (cos(ht * 2.8) + 1.0) * 0.5 if motion else 0.88
	var bob: float = (sin(ht * 2.8) * 1.6) if motion else 0.0
	var base_xs: Array[float] = [408.0, 640.0, 872.0]
	for t_idx in range(3):
		var ep: Vector2 = v.play_pos(t_idx)
		var cx: float = ep.x if ep.length_squared() >= 1.0 else base_xs[t_idx]
		var tip: Vector2 = Vector2(cx, 309.5 + bob)
		_draw_solid_guide_arrow(h, tip, Vector2.DOWN, 12.2, 8.8, 0.88 + 0.12 * pulse)


func _paint_eggs(h, g, v, pal: Dictionary) -> void:
	var hold: float = float(v.hold)
	var motion: bool = bool(g.state.motion)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var et: float = float(g.elapsed) if motion else 0.0
	var ht: float = float(h.time)
	var target: int = int(v.target)
	var wrong: int = int(g.wrong)
	var shake: float = float(g.shake)
	var sel: int = int(g.selected)

	# 上方目标 4:3 精装样本画卡（居中于 (640, EGG_REF_Y)，稳坐实体托架，与顶部标题胶囊保持充裕净空）
	var ref_center: Vector2 = Vector2(640.0, EGG_REF_Y)
	var ref_illus: Texture2D = _get_illustration(v, int(v.index))
	if ref_illus != null:
		var ref_box: Rect2 = Rect2(ref_center.x - 70.0, ref_center.y - 52.5, 140.0, 105.0)
		_draw_tex_rrect(h, ref_illus, ref_box, 10.0, Color.WHITE)
		_draw_rrect_stroke(h, ref_box.grow(1.4), 10.8, Color(C_IVORY_3D, 0.92), 2.2)
	else:
		var ref_tex: Texture2D = v.icon(int(v.index))
		h.draw_circle(ref_center, 44.0, Color(0.45, 0.30, 0.18, 0.10), true, -1.0, true)
		_draw_icon_fit(h, ref_tex, Rect2(ref_center.x - 43.0, ref_center.y - 43.0, 86.0, 86.0), 1.0)
	h.sparkle(ref_center + Vector2(-74.0, -45.0), 7.2, C_HONEY)
	h.sparkle(ref_center + Vector2(74.0, -45.0), 7.2, C_HONEY)

	# 待机时绘制三座玻璃罩上方 100% 均等对称的向下引导标（建立“上对照→下点选”联想，零泄密）
	if hold <= 0.0:
		_eggs_draw_match_sparks(h, v, ht, motion)

	# 下方三枚均等钟形玻璃罩按钮：高对比一致可点外廓 + 立体透视弧面罩口 + 4:3 画芯 + 醒目底座按压钮
	var order: Array = v.order
	var order_len: int = int(order.size())
	var count: int = mini(3, order_len)
	var target_p: Vector2 = Vector2(640.0, 420.0)
	var idle_bob: float = sin(et * 2.2) * 1.4 if motion else 0.0
	var idle_pulse: float = (cos(et * 2.6) + 1.0) * 0.5 if motion else 0.88
	for i in range(count):
		var ep: Vector2 = v.play_pos(i)
		var dx: float = 0.0
		var dy: float = -idle_bob
		var sc: float = 1.0
		var alpha: float = 1.0
		var is_pressed: bool = hold <= 0.0 and sel == i
		if is_pressed:
			dy = 5.0
			sc = 0.965
		if i == wrong and shake > 0.0:
			dx = sin(shake * 36.0) * minf(shake, 1.0) * 14.0
		if hold > 0.0:
			if i == target:
				target_p = ep
				var jump: float = sin(minf(win_prog * 2.0, 1.0) * PI) * 18.0 if motion else 10.0
				dy = -jump
				sc = 1.07
			else:
				dy = 0.0
				sc = 0.94
				alpha = 0.54

		var vis_y: float = ep.y + EGG_VIS_DY
		var dome_lift: float = (34.0 * smoothstep(0.0, 0.5, win_prog)) if (hold > 0.0 and i == target) else 0.0
		var cx_d: float = ep.x + dx
		var base_y: float = vis_y + dy + 48.0 * sc - dome_lift
		var ped_bot_y: float = vis_y + dy + 85.5 * sc
		var spring_y: float = vis_y + dy - 16.8 * sc - dome_lift
		var dome_c: Vector2 = Vector2(cx_d, spring_y)
		var wall_rx: float = 95.0 * sc
		var arch_rx: float = 93.575 * sc
		var arch_ry: float = 79.2 * sc
		var rim_arc_ry: float = 10.2 * sc

		# 三项 100% 均等的高对比可点击外廓提示（草地与亮木甲板均清晰可辨，绝不指向任何单个选项）
		if hold <= 0.0:
			if i == wrong and shake > 0.0:
				var w_pts: PackedVector2Array = _build_bell_jar_pts(cx_d, ped_bot_y + 3.0 * sc, spring_y, wall_rx + 4.5 * sc, arch_rx + 4.5 * sc, arch_ry + 4.5 * sc, 11.5 * sc)
				h.draw_polyline(w_pts, Color(C_CORAL, 0.84 * minf(shake, 1.0)), 6.0, true)
			elif is_pressed:
				var p_pts: PackedVector2Array = _build_bell_jar_pts(cx_d, ped_bot_y + 2.5 * sc, spring_y, wall_rx + 3.6 * sc, arch_rx + 3.6 * sc, arch_ry + 3.6 * sc, 11.2 * sc)
				h.draw_polyline(p_pts, Color(C_SLOT_DARK, 0.62), 8.2, true)
				h.draw_polyline(p_pts, Color(C_HONEY, 0.98), 4.4, true)
			else:
				var o_pts: PackedVector2Array = _build_bell_jar_pts(cx_d, ped_bot_y + 3.2 * sc, spring_y, wall_rx + 3.8 * sc, arch_rx + 3.8 * sc, arch_ry + 3.8 * sc, 11.2 * sc)
				h.draw_polyline(o_pts, Color(C_SLOT_DARK, 0.58 + 0.16 * idle_pulse), 7.6, true)
				h.draw_polyline(o_pts, Color(C_HONEY.lerp(C_CREAM, 0.18), 0.86 + 0.14 * idle_pulse), 3.8, true)
				# 底座正面星钮均等柔和光环与外框勾边，强化三座圆台均可点击的交互信号
				var btn_c: Vector2 = Vector2(cx_d, vis_y + dy + 62.5 * sc)
				h.draw_circle(btn_c, 21.0 * sc, Color(C_HONEY, 0.18 + 0.12 * idle_pulse), true, -1.0, true)
				_draw_ellipse_arc(h, btn_c, 18.8 * sc, 12.2 * sc, 0.0, TAU, Color(C_CREAM, 0.72 + 0.22 * idle_pulse), 2.0, 20)

		# 罩内 4:3 绘本画芯（居中于 vis_y - 6 紧贴 v.play_pos(i).y = 420，四角距穹壁余量充裕）
		var card_idx: int = int(order[i])
		var card_illus: Texture2D = _get_illustration(v, card_idx)
		var ic_center: Vector2 = Vector2(cx_d, vis_y + dy - 6.0 * sc)
		if card_illus != null:
			var aw: float = 126.0 * sc
			var ah: float = 94.5 * sc
			var abox: Rect2 = Rect2(ic_center.x - aw * 0.5, ic_center.y - ah * 0.5, aw, ah)
			_draw_tex_rrect(h, card_illus, abox, 9.5 * sc, Color(1.0, 1.0, 1.0, alpha))
			_draw_rrect_stroke(h, abox.grow(1.4 * sc), 10.3 * sc, Color(C_IVORY_3D, 0.92 * alpha), 2.2)
		else:
			var ic_sz: float = 84.0 * sc
			_draw_icon_fit(h, v.icon(card_idx), Rect2(ic_center.x - ic_sz * 0.5, ic_center.y - ic_sz * 0.5, ic_sz, ic_sz), alpha)

		# 清透钟形玻璃罩外缘、微俯视前弯椭圆罩口透视弧与内壁折射反光（严避画芯绝不压糊画面）
		var glass_rim_c: Color = Color(C_GLASS_RIM.r, C_GLASS_RIM.g, C_GLASS_RIM.b, 0.58 * alpha)
		var glass_hi_c: Color = Color(1.0, 1.0, 1.0, 0.62 * alpha)
		h.draw_line(Vector2(cx_d - wall_rx, base_y), Vector2(cx_d - arch_rx, spring_y), glass_rim_c, 3.6, true)
		h.draw_line(Vector2(cx_d + wall_rx, base_y), Vector2(cx_d + arch_rx, spring_y), glass_rim_c, 3.6, true)
		_draw_ellipse_arc(h, dome_c, arch_rx, arch_ry, PI, TAU, glass_rim_c, 3.8, 30)
		_draw_ellipse_arc(h, dome_c, arch_rx - 2.6 * sc, arch_ry - 2.6 * sc, PI * 1.02, PI * 1.98, glass_hi_c, 1.8, 30)
		# 微俯视玻璃罩底口前弧（彻底消除拉直底边，呈现玻璃圆筒包裹弧面纵深）
		var rim_c: Vector2 = Vector2(cx_d, base_y)
		_draw_ellipse_arc(h, rim_c, wall_rx, rim_arc_ry, PI * 0.04, PI * 0.96, Color(C_GLASS_RIM.r, C_GLASS_RIM.g, C_GLASS_RIM.b, 0.44 * alpha), 3.0, 24)
		_draw_ellipse_arc(h, rim_c + Vector2(0.0, -2.0 * sc), wall_rx - 3.5 * sc, rim_arc_ry * 0.86, PI * 0.08, PI * 0.92, Color(1.0, 1.0, 1.0, 0.52 * alpha), 1.8, 22)
		# 左右玻璃壁极轻的垂直内折射弧（位于画卡两侧外缘空腔内）
		h.draw_line(Vector2(cx_d - wall_rx + 5.5 * sc, base_y - 4.0 * sc), Vector2(cx_d - arch_rx + 5.5 * sc, spring_y + 4.0 * sc), Color(1.0, 1.0, 1.0, 0.34 * alpha), 2.4, true)
		h.draw_line(Vector2(cx_d + wall_rx - 5.5 * sc, base_y - 4.0 * sc), Vector2(cx_d + arch_rx - 5.5 * sc, spring_y + 4.0 * sc), Color(1.0, 1.0, 1.0, 0.24 * alpha), 2.0, true)
		# 顶部穹腔高光弧与反光珠（落在画卡上沿上方空腔内，绝不压图）
		var hl_rx: float = arch_rx - 7.5 * sc
		var hl_ry: float = arch_ry - 7.5 * sc
		_draw_ellipse_arc(h, dome_c, hl_rx, hl_ry, PI * 1.24, PI * 1.43, Color(1.0, 1.0, 1.0, 0.60 * alpha), 3.4, 14)
		var dot_ang: float = PI * 1.20
		h.draw_circle(dome_c + Vector2(cos(dot_ang) * hl_rx, sin(dot_ang) * hl_ry), 2.6 * sc, Color(1.0, 1.0, 1.0, 0.74 * alpha), true, -1.0, true)
		_draw_ellipse_arc(h, dome_c, hl_rx, hl_ry, PI * 1.65, PI * 1.76, Color(1.0, 1.0, 1.0, 0.36 * alpha), 2.2, 10)

		if hold > 0.0 and i == target:
			var win_pts: PackedVector2Array = _build_bell_jar_pts(cx_d, ped_bot_y + 4.0 * sc, spring_y, wall_rx + 5.2 * sc, arch_rx + 5.2 * sc, arch_ry + 5.2 * sc, 12.0 * sc)
			h.draw_polyline(win_pts, Color(C_CHECK, 0.90), 6.0, true)
			h.draw_circle(Vector2(ep.x + 72.0, vis_y + dy - 74.0), 22.0, C_CHECK, true, -1.0, true)
			h.symbol("yes", Vector2(ep.x + 72.0, vis_y + dy - 74.0), 15.0, C_PAPER)

	# 仅在孩子闲置超过 5 秒时兜底温柔提示，常态静态画面三项 100% 均等零暗示
	if hold <= 0.0 and float(g.idle) > 5.0 and target >= 0 and target < count:
		h.hint(v.play_pos(target) + Vector2(0.0, 56.0), C_HONEY)

	if hold > 0.0:
		_draw_win_burst(h, target_p + Vector2(0.0, EGG_VIS_DY - 16.0), 114.0, win_prog, pal)


# ==============================================================================
# 玩法 4：把心愿信拖进小邮筒（与 send 统一主题邮筒语言 + 4:3 圆角绘本明信片）
# ==============================================================================

func _make_mail(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)
	var start_p: Vector2 = Vector2(422.0, 395.0)
	var sock: Vector2 = v.socket(0)
	var has_illus: bool = _get_illustration(v, int(v.index)) != null
	kit["start_p"] = start_p
	kit["sock"] = sock
	kit["has_illus"] = has_illus

	# 右侧统一主题 3D 小邮筒（投递槽精准对齐 sock = (836, 314)，底座严控在 y <= 506 避让手机底栏）
	var box_root: Node3D = toys.group(stage.objects, stage.pos(sock.x, sock.y + 42.0, -24.0))
	kit["box_root"] = box_root
	var mb: Dictionary = _build_unified_mailbox(stage, kit, box_root, pal, 0.96, false, zone)
	var mb_body: Node3D = mb["body_grp"]
	var door_node: Node3D = mb["door"]

	kit["mb_body"] = mb_body
	kit["door"] = door_node
	kit["door_heart"] = mb["door_heart"]
	kit["door_heart_hl"] = mb["door_heart_hl"]
	kit["flag"] = mb["flag"]
	kit["slot_glow_mat"] = mb["slot_glow_mat"]

	# 左侧固定落地的实木黄铜明信片浅托座（与邮筒同接地平面 y ≈ 506，卡片拖起后原地留空槽）
	var stand: Node3D = _mail_build_stand(stage, kit, stage.objects, start_p)
	kit["mail_stand"] = stand

	# 左侧 3D 暖白厚边心愿明信片（立体三层纸板厚边 + 微露内信笺角 + 立体红心火漆印）
	var mail: Node3D = _mail_build_card(stage, kit, stage.objects, pal)
	mail.position = stage.pos(start_p.x, start_p.y, 64.0)
	kit["mail"] = mail

	kit["burst"] = _make_burst_items(stage, kit, stage.objects, pal, 6)


func _mail_build_stand(stage, kit: Dictionary, parent: Node3D, start_p: Vector2) -> Node3D:
	# 轻巧敞口实木黄铜明信片展示托座：底盘扎根于 y=506 与邮筒齐平，铜饰条位于卡片底沿亮框之下零遮挡
	var stand: Node3D = stage.toys.group(parent, stage.pos(start_p.x, start_p.y + 84.0, 26.0))
	_sblock(stage, kit, stand, Vector3(0.0, -18.0, -4.0), Vector3(166.0, 18.0, 74.0), C_WOOD_DEEP, 8.5, "wood")
	_sblock(stage, kit, stand, Vector3(0.0, -4.5, -2.0), Vector3(154.0, 13.0, 58.0), C_WOOD_LIGHT, 6.0, "wood")
	# 托座后侧稳固靠背短梁与中间浅凹槽垫（卡片拖走时清楚显出空托槽，强化实体交互感）
	_sblock(stage, kit, stand, Vector3(0.0, 7.5, -14.0), Vector3(144.0, 14.0, 14.0), C_WOOD, 5.5, "wood")
	_sblock(stage, kit, stand, Vector3(0.0, 2.0, 4.0), Vector3(144.0, 5.0, 22.0), C_SLOT_DARK, 2.2, "slot")
	# 中层浅木台正面拉丝黄铜精致嵌条 + 左右圆润铜钉扣（严控于 y=480..486，绝不与卡片亮框重叠）
	_sblock(stage, kit, stand, Vector3(0.0, -4.5, 25.0), Vector3(136.0, 5.8, 7.5), C_BRASS, 2.6, "gold")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_soval(stage, kit, stand, Vector3(sx * 63.0, -4.5, 30.0), Vector3(3.6, 3.6, 2.8), C_HONEY, "gold")
		_soval(stage, kit, stand, Vector3(sx * 72.0, -16.0, 32.0), Vector3(3.8, 3.8, 2.8), C_BRASS, "gold")
	return stand


func _mail_build_card(stage, kit: Dictionary, parent: Node3D, _pal: Dictionary) -> Node3D:
	# 专用暖白厚边航空明信片（202×142 协调比例）：三层实心棉纸板厚度，复用既有 _dyn_mat 着色器特征
	var mail: Node3D = stage.toys.group(parent)

	var mat_back_edge: StandardMaterial3D = _dyn_mat(stage, Color("#c9945e"), 0.62, 0.14, "wood", 0.18)
	mat_back_edge.clearcoat = 0.10
	mat_back_edge.clearcoat_roughness = 0.56
	mat_back_edge.emission = Color("#d9a975")

	var mat_edge: StandardMaterial3D = _dyn_mat(stage, Color("#ecd0a6"), 0.54, 0.26, "biscuit", 0.24)
	mat_edge.clearcoat = 0.16
	mat_edge.clearcoat_roughness = 0.44
	mat_edge.emission = Color("#f6dfb9")

	var mat_paper: StandardMaterial3D = _dyn_mat(stage, Color("#fffef9"), 0.56, 0.44, "biscuit", 0.24)
	mat_paper.clearcoat = 0.16
	mat_paper.clearcoat_roughness = 0.42
	mat_paper.emission = Color("#fffbf2")

	var mat_liner: StandardMaterial3D = _dyn_mat(stage, Color("#fff4d8"), 0.58, 0.36, "biscuit", 0.22)
	mat_liner.clearcoat = 0.12
	mat_liner.clearcoat_roughness = 0.48
	mat_liner.emission = Color("#fff0cc")

	var mat_air_red: StandardMaterial3D = _dyn_mat(stage, Color("#f05c58"), 0.26, 0.20, "gummy", 0.28)
	var mat_air_blue: StandardMaterial3D = _dyn_mat(stage, Color("#4a99e8"), 0.26, 0.20, "gummy", 0.28)
	var mat_wax_base: StandardMaterial3D = _dyn_mat(stage, Color("#d63d4a"), 0.24, 0.18, "gummy", 0.26)
	var mat_wax_heart: StandardMaterial3D = _dyn_mat(stage, Color("#f5565e"), 0.16, 0.24, "gummy", 0.36)
	var mat_wax_rim: StandardMaterial3D = _dyn_mat(stage, Color("#ffe29a"), 0.20, 0.24, "gold", 0.38)

	# 背面轻斜探出的暖奶内信笺一角，建立真实信笺叠纸层次
	var liner_mi: MeshInstance3D = _add_part(mail, _cached_box_mesh(stage, Vector3(190.0, 126.0, 6.5), 13.0), Vector3(5.5, 6.0, -10.5), mat_liner)
	liner_mi.rotation.z = -0.052

	# 三明治立体厚卡片板边：底层向右下微推的厚卡纸切面 + 中层暖杏金弧边 + 表层明亮暖白圆边棉纸
	_add_part(mail, _cached_box_mesh(stage, Vector3(208.0, 148.0, 12.0), 17.0), Vector3(3.0, -4.4, -7.2), mat_back_edge)
	_add_part(mail, _cached_box_mesh(stage, Vector3(208.0, 148.0, 12.0), 17.0), Vector3(0.0, -1.8, -3.4), mat_edge)
	_add_part(mail, _cached_box_mesh(stage, Vector3(202.0, 142.0, 12.5), 15.0), Vector3(0.0, 0.0, 2.6), mat_paper)

	# 上下缘轻薄 3D 红蓝航空镶边嵌条（与 2D 8 段步距精确对齐，入槽 3D 旋转时无缝接棒）
	var stripe_mesh: ArrayMesh = _cached_box_mesh(stage, Vector3(8.4, 2.8, 2.0), 1.1)
	for i in range(8):
		var sx: float = -73.5 + float(i) * 21.0
		var m_top: StandardMaterial3D = mat_air_red if i % 2 == 0 else mat_air_blue
		var m_bot: StandardMaterial3D = mat_air_blue if i % 2 == 0 else mat_air_red
		_add_part(mail, stripe_mesh, Vector3(sx, 63.8, 8.2), m_top)
		_add_part(mail, stripe_mesh, Vector3(sx, -63.8, 8.2), m_bot)

	# 右上微凸立体邮票承托块（略内缩于 2D 齿孔邮票之内）
	_add_part(mail, _cached_box_mesh(stage, Vector3(29.0, 35.0, 2.4), 2.0), Vector3(68.0, 26.5, 8.5), mat_liner)

	# 右下精致双层 3D 压印封蜡小红心（2D 留白透出实体糖果光泽）
	var wax_disk: MeshInstance3D = _add_part(mail, _ensure_cyl_mesh(stage), Vector3(68.0, -37.0, 9.6), mat_wax_base)
	wax_disk.scale = Vector3(12.8, 3.4, 12.8)
	wax_disk.rotation.x = PI * 0.5
	var wax_ring: MeshInstance3D = _add_part(mail, _ensure_torus_mesh(stage), Vector3(68.0, -37.0, 10.9), mat_wax_rim)
	wax_ring.scale = Vector3(23.5, 23.5, 3.2)
	var wax_heart: MeshInstance3D = _add_part(mail, _ensure_heart_mesh(stage), Vector3(68.0, -36.5, 12.6), mat_wax_heart)
	wax_heart.scale = Vector3.ONE * 10.6
	_icing_dot(stage, kit, mail, Vector3(65.0, -33.4, 17.0), Vector3(2.3, 1.5, 1.2), 0.42)

	return mail


func _pose_mail(stage, g, v, t: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var hold: float = float(v.hold)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var p: Vector2 = v.play_pos(0)
	var sock: Vector2 = kit["sock"]
	var start_p: Vector2 = kit["start_p"]
	var dragging: bool = bool(g.dragging)
	var dist: float = p.distance_to(sock)
	var near: float = clampf(1.0 - dist / 240.0, 0.0, 1.0)

	var mail: Node3D = kit["mail"]
	var mb_body: Node3D = kit["mb_body"]
	var door: Node3D = kit["door"]
	var flag: Node3D = kit["flag"]
	var slot_glow_mat: StandardMaterial3D = kit["slot_glow_mat"]

	var swallow: float = 0.0
	var door_open: float = 1.52 + near * 0.14
	var flag_rot: float = -1.57

	if hold > 0.0:
		if motion:
			swallow = clampf(win_prog / 0.30, 0.0, 1.0)
			door_open = 1.64 * (1.0 - smoothstep(0.26, 0.60, win_prog))
			flag_rot = lerpf(-1.57, 0.0, smoothstep(0.45, 0.80, win_prog)) + sin(t * 14.0) * 0.08 * smoothstep(0.75, 1.0, win_prog)
		else:
			swallow = 1.0
			door_open = 0.0
			flag_rot = 0.0
		var eat_bounce: float = sin(clampf((win_prog - 0.22) / 0.45, 0.0, 1.0) * PI) * 0.08 if motion else 0.0
		mb_body.scale = Vector3(1.0 + eat_bounce, 1.0 - eat_bounce * 0.55, 1.0)
	else:
		var excite: float = near * 0.04 * (1.0 + sin(t * 7.0) * 0.4 if motion else 1.0)
		mb_body.scale = Vector3(1.0 + excite, 1.0 - excite * 0.4, 1.0)

	door.rotation.x = door_open
	flag.rotation.z = flag_rot
	var show_door_heart: bool = door_open <= 1.05
	(kit["door_heart"] as Node3D).visible = show_door_heart
	(kit["door_heart_hl"] as Node3D).visible = show_door_heart
	slot_glow_mat.emission_energy_multiplier = 0.32 + near * 0.52

	if swallow >= 0.92:
		mail.visible = false
	else:
		mail.visible = true
		# 置于托座上时仅做极克制呼吸微抬（2.4px），杜绝漂浮离座感
		var at_rest: bool = (not dragging) and hold <= 0.0 and p.distance_to(start_p) < 8.0
		var bob: float = (sin(t * 2.6) * 0.5 + 0.5) * 2.4 if (motion and at_rest) else 0.0
		var align_t: float = smoothstep(0.0, 0.50, swallow)
		var tuck_t: float = smoothstep(0.38, 0.92, swallow)
		var cur_p: Vector2 = p.lerp(sock, smoothstep(0.0, 0.85, swallow))
		var m_sc: float = (1.06 if dragging else 1.0) * lerpf(1.0, 0.58, align_t) * lerpf(1.0, 0.42, tuck_t)
		var cur_z: float = lerpf(104.0 if dragging else 64.0, 44.0, align_t)
		cur_z = lerpf(cur_z, 24.0, tuck_t)
		mail.position = stage.pos(cur_p.x, cur_p.y - bob, cur_z)
		mail.scale = Vector3.ONE * maxf(0.05, m_sc)
		var drag_tilt: float = clampf((start_p.x - p.x) * 0.00045, -0.14, 0.14) if dragging else 0.0
		mail.rotation.z = drag_tilt * (1.0 - align_t)
		mail.rotation.x = lerpf(0.0, 1.24, align_t)

	# 顺应左上暖阳统一铺设三层真实接地投影：右侧邮筒与左侧实木托座严密落在同一草地地平面（y ≈ 508）
	_mb_ground_shadow(stage, sock.x, sock.y + 193.0, 128.0, 24.0, 1.0)
	_mb_ground_shadow(stage, start_p.x, start_p.y + 112.0, 96.0, 17.5, 0.92)
	if mail.visible and dragging:
		var sh_fade: float = 1.0 - smoothstep(0.0, 0.75, swallow)
		var drag_h: float = clampf((508.0 - p.y) / 210.0, 0.15, 1.0)
		stage.shadows.append([p.x + 14.0, 512.0, (78.0 + drag_h * 16.0) * sh_fade, 16.0, 0.20 * (1.15 - drag_h * 0.45) * sh_fade, true, 1])

	var burst_p: float = clampf((win_prog - 0.25) / 0.75, 0.0, 1.0) if (hold > 0.0 and motion) else (1.0 if hold > 0.0 else 0.0)
	var burst: Array = kit["burst"]
	_pose_burst_items(burst, stage.pos(sock.x, sock.y - 36.0, 58.0), burst_p, t, 142.0, 118.0, motion)


func _mail_draw_card_halo(h, rect: Rect2, corner_r: float, phase: float, motion: bool) -> void:
	# 玩法 4 明信片专属高对比抓握高亮：深可可分离细边 + 饱和向日葵金框 + 奶油内光，首帧与向阳亮草地均清晰可辨
	var pulse: float = (cos(phase * 3.2) + 1.0) * 0.5 if motion else 0.85
	var pad: float = (3.0 * pulse) if motion else 1.8
	var r_box: Rect2 = rect.grow(pad)
	var cr: float = clampf(corner_r + pad * 0.45, 4.0, minf(r_box.size.x, r_box.size.y) * 0.45)
	var a: float = 0.78 + 0.22 * pulse
	_draw_rrect_stroke(h, r_box.grow(1.2), cr + 1.2, Color(C_SLOT_DARK, 0.54 * a), 7.2)
	_draw_rrect_stroke(h, r_box, cr, Color(C_HONEY, 0.98 * a), 3.8)
	_draw_rrect_stroke(h, r_box.grow(-1.6), maxf(2.0, cr - 1.6), Color(1.0, 1.0, 0.96, 0.80 * a), 1.5)
	var sp_r: float = 7.4 + 2.2 * pulse
	h.sparkle(Vector2(r_box.position.x + 8.0, r_box.position.y + 8.0), sp_r, Color(1.0, 0.99, 0.90, 0.94 * a))
	h.sparkle(Vector2(r_box.end.x - 8.0, r_box.end.y - 8.0), sp_r * 0.78, Color(1.0, 0.92, 0.56, 0.90 * a))


func _mail_draw_guide_arc(h, p0: Vector2, p1: Vector2, lift: float, phase: float, motion: bool) -> void:
	# 玩法 4 专属高对比弧线引导：深可可描边金珠与实心箭尖在亮草地上轮廓分明，首帧与低动态均清晰指向邮筒投递槽
	var mid: Vector2 = (p0 + p1) * 0.5 + Vector2(0.0, -lift)
	var dot_count: int = 6
	for i in range(dot_count):
		var u: float = lerpf(0.08, 0.78, float(i) / float(dot_count - 1))
		var pt: Vector2 = _quad_bezier(p0, mid, p1, u)
		var pulse01: float = (cos(phase * 4.0 - float(i) * 0.65) + 1.0) * 0.5 if motion else 0.85
		var wave: float = 0.84 + 0.16 * pulse01
		var rad: float = lerpf(5.0, 6.8, float(i) / float(dot_count - 1))
		_draw_contrast_bead(h, pt, rad, wave)
	# 终点实心圆润高对比指向箭头，精准收口在 p1，指向邮筒投递槽中线
	var tip: Vector2 = _quad_bezier(p0, mid, p1, 0.99)
	var prev: Vector2 = _quad_bezier(p0, mid, p1, 0.84)
	var d: Vector2 = tip - prev
	if d.length_squared() > 0.01:
		_draw_solid_guide_arrow(h, tip, d.normalized(), 16.5, 11.2, 0.98)
	var cu: float = lerpf(0.08, 0.82, fmod(phase * 0.55 + 0.36, 1.0)) if motion else 0.46
	var cp: Vector2 = _quad_bezier(p0, mid, p1, cu)
	h.draw_circle(cp, 10.0, Color(C_SLOT_DARK, 0.26), true, -1.0, true)
	h.sparkle(cp, 10.0, Color(1.0, 0.99, 0.92, 0.96))


func _paint_mail(h, g, v, pal: Dictionary) -> void:
	var hold: float = float(v.hold)
	var motion: bool = bool(g.state.motion)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var et: float = float(g.elapsed) if motion else 0.0
	var ht: float = float(h.time)
	var start_p: Vector2 = Vector2(422.0, 395.0)
	var sock: Vector2 = v.socket(0)
	var p: Vector2 = v.play_pos(0)
	var dragging: bool = bool(g.dragging)
	var dist: float = p.distance_to(sock)
	var near: float = clampf(1.0 - dist / 240.0, 0.0, 1.0)
	var illus: Texture2D = _get_illustration(v, int(v.index))
	var use_illus: bool = illus != null

	if hold <= 0.0:
		# 引导弧线从暖白明信片右侧清晰出发，终点干净收口在邮筒左外缘之外（x = sock.x - 110），绝不骑压槽框
		var arc_p0: Vector2 = start_p + Vector2(114.0, -22.0)
		var arc_p1: Vector2 = Vector2(sock.x - 110.0, sock.y - 1.0)
		_mail_draw_guide_arc(h, arc_p0, arc_p1, 46.0, ht, motion)
		# 投递口内发光引导框与星芒：收束在黑槽内腔中，首帧与低动态均明显标示投递落点
		var slot_pulse: float = (cos(ht * 3.4) + 1.0) * 0.5 if motion else 0.85
		var slot_a: float = clampf(0.72 + 0.24 * slot_pulse + near * 0.14, 0.0, 1.0)
		var slot_inner: Rect2 = Rect2(sock.x - 67.0, sock.y - 14.0, 134.0, 30.0)
		_draw_rrect_stroke(h, slot_inner.grow(1.6), 8.6, Color(C_HONEY, 0.44 * slot_a), 5.2)
		_draw_rrect_stroke(h, slot_inner, 7.5, Color(1.0, 0.96, 0.78, 0.96 * slot_a), 2.8)
		var slot_star_p: Vector2 = Vector2(sock.x + 28.0, sock.y + 0.5)
		h.draw_circle(slot_star_p, 11.0, Color(C_HONEY, 0.26 * slot_a), true, -1.0, true)
		h.sparkle(slot_star_p, 8.2 + 2.4 * slot_pulse, Color(C_PAPER, 0.96 * slot_a))

	var swallow: float = (clampf(win_prog / 0.30, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var card_a: float = clampf(1.0 - swallow * 2.1, 0.0, 1.0)
	if card_a > 0.01:
		var at_rest: bool = (not dragging) and hold <= 0.0 and p.distance_to(start_p) < 8.0
		var bob: float = (sin(et * 2.6) * 0.5 + 0.5) * 2.4 if (motion and at_rest) else 0.0
		var align_t: float = smoothstep(0.0, 0.50, swallow)
		var tuck_t: float = smoothstep(0.38, 0.92, swallow)
		var cur_p: Vector2 = p.lerp(sock, smoothstep(0.0, 0.85, swallow))
		var m_sc: float = (1.06 if dragging else 1.0) * lerpf(1.0, 0.58, align_t) * lerpf(1.0, 0.42, tuck_t)
		var drag_tilt: float = clampf((start_p.x - p.x) * 0.00045, -0.14, 0.14) if dragging else 0.0
		var rot_z: float = drag_tilt * (1.0 - align_t)
		var card_center: Vector2 = Vector2(cur_p.x, cur_p.y - bob)
		if hold <= 0.0 and not dragging:
			var halo_rect: Rect2 = Rect2(card_center.x - 107.0 * m_sc, card_center.y - 75.5 * m_sc, 214.0 * m_sc, 151.0 * m_sc)
			_mail_draw_card_halo(h, halo_rect, 18.0 * m_sc, ht, motion)
		_mail_draw_card_2d(h, card_center, -rot_z, m_sc, card_a, illus, use_illus, v, pal)

	if hold <= 0.0 and float(g.idle) > 2.8:
		h.hint(p + Vector2(0.0, 62.0), C_HONEY)
		var u: float = fmod(ht * 0.72, 1.0) if motion else 0.5
		h.sparkle(_quad_bezier(start_p, (start_p + sock) * 0.5 + Vector2(0.0, -104.0), sock, u), 14.0, C_CREAM)

	if hold > 0.0:
		var bp: float = clampf((win_prog - 0.25) / 0.75, 0.0, 1.0) if motion else 1.0
		_draw_win_burst(h, sock + Vector2(0.0, -34.0), 104.0, bp, pal)


func _mail_draw_card_2d(h, center: Vector2, rot_2d: float, sc: float, alpha: float, illus: Texture2D, use_illus: bool, v, _pal: Dictionary) -> void:
	# 与 3D 暖白厚边明信片（202×142）同轴同步绘制：板边倒角高光 + 红蓝航空斜条 + 4:3 绘本图画 + 齿孔邮票 + 波浪邮戳
	h.draw_set_transform(center, rot_2d, Vector2(sc, sc))

	var card_r: Rect2 = Rect2(-101.0, -71.0, 202.0, 142.0)
	# 精致纸卡外沿双层倒角线（左上清亮受光棱 + 整体柔和杏褐精装滚边，增强实体厚明信片手感）
	_draw_rrect_stroke(h, card_r.grow(-0.6), 14.5, Color(0.84, 0.70, 0.52, 0.62 * alpha), 1.6)
	h.draw_line(Vector2(-84.0, -69.6), Vector2(84.0, -69.6), Color(1.0, 1.0, 0.98, 0.85 * alpha), 1.6, true)

	var air_red: Color = Color(0.94, 0.36, 0.35, 0.94 * alpha)
	var air_blue: Color = Color(0.29, 0.60, 0.91, 0.94 * alpha)

	# 1. 四周红蓝相间经典航空斜条镶边（圆角处干净留白，与 3D 嵌条 8 段步距严密同步）
	var h_w: float = 12.2
	var h_th: float = 4.3
	var h_skew: float = 2.4
	for i in range(8):
		var bx: float = -73.5 + float(i) * 21.0
		var c_top: Color = air_red if i % 2 == 0 else air_blue
		var c_bot: Color = air_blue if i % 2 == 0 else air_red
		var top_pts: PackedVector2Array = PackedVector2Array([
			Vector2(bx - h_w * 0.5 + h_skew, -66.0),
			Vector2(bx + h_w * 0.5 + h_skew, -66.0),
			Vector2(bx + h_w * 0.5 - h_skew, -66.0 + h_th),
			Vector2(bx - h_w * 0.5 - h_skew, -66.0 + h_th)
		])
		h.draw_colored_polygon(top_pts, c_top)
		var bot_pts: PackedVector2Array = PackedVector2Array([
			Vector2(bx - h_w * 0.5 + h_skew, 66.0 - h_th),
			Vector2(bx + h_w * 0.5 + h_skew, 66.0 - h_th),
			Vector2(bx + h_w * 0.5 - h_skew, 66.0),
			Vector2(bx - h_w * 0.5 - h_skew, 66.0)
		])
		h.draw_colored_polygon(bot_pts, c_bot)
	var v_h: float = 11.8
	var v_th: float = 4.2
	var v_skew: float = 2.4
	for j in range(4):
		var by: float = -31.5 + float(j) * 21.0
		var c_l: Color = air_blue if j % 2 == 0 else air_red
		var c_r: Color = air_red if j % 2 == 0 else air_blue
		var left_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-95.8, by - v_h * 0.5 + v_skew),
			Vector2(-95.8 + v_th, by - v_h * 0.5 - v_skew),
			Vector2(-95.8 + v_th, by + v_h * 0.5 - v_skew),
			Vector2(-95.8, by + v_h * 0.5 + v_skew)
		])
		h.draw_colored_polygon(left_pts, c_l)
		var right_pts: PackedVector2Array = PackedVector2Array([
			Vector2(95.8 - v_th, by - v_h * 0.5 + v_skew),
			Vector2(95.8, by - v_h * 0.5 - v_skew),
			Vector2(95.8, by + v_h * 0.5 - v_skew),
			Vector2(95.8 - v_th, by + v_h * 0.5 + v_skew)
		])
		h.draw_colored_polygon(right_pts, c_r)

	# 2. 左侧完整保留 4:3 绘本图画（配细腻相片压凹槽双边光影，强化实体装裱卡片真实感）
	var art_box: Rect2 = Rect2(-85.0, -44.25, 118.0, 88.5)
	if use_illus:
		var mat_pad: PackedVector2Array = _build_rrect_pts(art_box.grow(2.6), 9.4, true, true)
		h.draw_colored_polygon(mat_pad, Color(0.95, 0.90, 0.80, 0.92 * alpha))
		_draw_tex_rrect(h, illus, art_box, 7.6, Color(1.0, 1.0, 1.0, alpha))
		# 左上微凹纸沿阴影 + 外圈暖金细装裱线
		h.draw_line(Vector2(art_box.position.x + 8.0, art_box.position.y + 0.8), Vector2(art_box.end.x - 8.0, art_box.position.y + 0.8), Color(0.45, 0.28, 0.14, 0.24 * alpha), 1.6, true)
		_draw_rrect_stroke(h, art_box.grow(0.9), 8.2, Color(0.84, 0.69, 0.50, 0.86 * alpha), 1.8)
	else:
		var icon_box: Rect2 = Rect2(-60.0, -34.0, 68.0, 68.0)
		_draw_icon_fit(h, v.icon(int(v.index)), icon_box, alpha)

	# 3. 经典明信片竖向分隔虚线
	h.draw_dashed_line(Vector2(40.0, -44.0), Vector2(40.0, 45.0), Color(0.82, 0.69, 0.54, 0.72 * alpha), 1.7, 5.0)

	# 4. 右上齿孔小邮票（暖杏柔影衬底 + 浅奶黄邮票纸 + 四周咬白圆齿孔 + 晴蓝画框与金星）
	var st_r: Rect2 = Rect2(52.0, -45.5, 32.0, 38.0)
	h.draw_colored_polygon(_build_rrect_pts(Rect2(st_r.position + Vector2(1.2, 1.6), st_r.size), 3.0, true, true), Color(0.78, 0.63, 0.46, 0.36 * alpha))
	h.draw_colored_polygon(_build_rrect_pts(st_r, 2.4, true, true), Color(1.0, 0.95, 0.82, 0.98 * alpha))
	_draw_rrect_stroke(h, st_r, 2.4, Color(0.86, 0.71, 0.52, 0.74 * alpha), 1.2)
	var perf_bite: Color = Color(1.0, 0.995, 0.97, alpha)
	for pk in range(5):
		var px: float = lerpf(st_r.position.x + 3.2, st_r.end.x - 3.2, float(pk) / 4.0)
		h.draw_circle(Vector2(px, st_r.position.y), 1.9, perf_bite, true, -1.0, true)
		h.draw_circle(Vector2(px, st_r.end.y), 1.9, perf_bite, true, -1.0, true)
	for pk in range(6):
		var py: float = lerpf(st_r.position.y + 3.2, st_r.end.y - 3.2, float(pk) / 5.0)
		h.draw_circle(Vector2(st_r.position.x, py), 1.9, perf_bite, true, -1.0, true)
		h.draw_circle(Vector2(st_r.end.x, py), 1.9, perf_bite, true, -1.0, true)
	var st_in: Rect2 = st_r.grow(-4.4)
	h.draw_colored_polygon(_build_rrect_pts(st_in, 2.4, true, true), Color(0.83, 0.94, 0.99, 0.98 * alpha))
	_draw_rrect_stroke(h, st_in, 2.4, Color(0.92, 0.42, 0.41, 0.88 * alpha), 1.4)
	var star_c: Vector2 = st_in.get_center()
	var star_pts: PackedVector2Array = PackedVector2Array()
	for si in range(10):
		var ang: float = -PI * 0.5 + float(si) * PI / 5.0
		var rad: float = 7.8 if si % 2 == 0 else 3.7
		star_pts.append(star_c + Vector2(cos(ang) * rad, sin(ang) * rad))
	h.draw_colored_polygon(star_pts, Color(1.0, 0.78, 0.25, 0.98 * alpha))

	# 5. 蓝灰印泥圆形波浪小邮戳（轻叠邮票左下角，不压分隔线、不遮图画、不碰右航空边）
	var pm_c: Vector2 = Vector2(52.5, -12.0)
	var pm_ink: Color = Color(0.32, 0.44, 0.62, 0.68 * alpha)
	var pm_soft: Color = Color(0.32, 0.44, 0.62, 0.50 * alpha)
	h.draw_arc(pm_c, 11.8, 0.0, TAU, 24, pm_ink, 1.6, true)
	h.draw_arc(pm_c, 8.2, 0.0, TAU, 20, pm_soft, 1.2, true)
	h.draw_line(pm_c + Vector2(-6.2, -2.0), pm_c + Vector2(6.2, -2.0), pm_soft, 1.2, true)
	h.draw_line(pm_c + Vector2(-6.2, 2.0), pm_c + Vector2(6.2, 2.0), pm_soft, 1.2, true)
	h.draw_circle(pm_c, 1.6, pm_ink, true, -1.0, true)
	for wi in range(3):
		var wy: float = pm_c.y - 4.0 + float(wi) * 4.0
		var wpts: PackedVector2Array = PackedVector2Array()
		for ws in range(7):
			var wu: float = float(ws) / 6.0
			var wx: float = pm_c.x + 12.8 + wu * 20.0
			var wdy: float = sin(wu * TAU * 1.5) * 1.5
			wpts.append(Vector2(wx, wy + wdy))
		h.draw_polyline(wpts, pm_soft, 1.2, true)

	# 6. 右侧手写心愿短横线 + 封蜡下方纸面柔和接触微影
	var line_c: Color = Color(0.81, 0.66, 0.50, 0.76 * alpha)
	h.draw_line(Vector2(48.0, 6.5), Vector2(86.0, 6.5), line_c, 2.0, true)
	h.draw_line(Vector2(48.0, 15.5), Vector2(78.0, 15.5), line_c, 2.0, true)
	h.draw_circle(Vector2(69.2, 38.6), 13.8, Color(0.54, 0.34, 0.18, 0.18 * alpha), true, -1.0, true)

	h.draw_set_transform(Vector2.ZERO)


# ==============================================================================
# 玩法 5：两片错缝凹凸咬合立体木拼图（避开人物面部切缝，移除外侧门栓点，严禁旋转）
# ==============================================================================

func _puzzle_build_stand(stage, kit: Dictionary, parent: Node3D, cx: float, base_y: float, width: float) -> Node3D:
	# 玩法 5 左右拼块专属实木落地浅托架：稳托于 2D 拼块厚底沿（y≈518）正下方，底盘扎根草地 y=536 清晰可见
	var stand: Node3D = stage.toys.group(parent, stage.pos(cx, base_y, 8.0))
	var inner_w: float = maxf(64.0, width - 12.0)
	_sblock(stage, kit, stand, Vector3(0.0, -2.0, -6.0), Vector3(width + 8.0, 14.0, 62.0), C_WOOD_DEEP, 6.5, "wood")
	_sblock(stage, kit, stand, Vector3(0.0, 7.0, -2.0), Vector3(width, 10.0, 48.0), C_WOOD_LIGHT, 4.8, "wood")
	# 后侧轻盈木靠背与浅卡槽底垫（拼块离开时呈现明确空槽）
	_sblock(stage, kit, stand, Vector3(0.0, 16.0, -14.0), Vector3(inner_w, 14.0, 12.0), C_WOOD, 4.5, "wood")
	_sblock(stage, kit, stand, Vector3(0.0, 11.5, 2.0), Vector3(inner_w, 4.5, 18.0), C_SLOT_DARK, 2.0, "slot")
	# 上台前正面拉丝黄铜精致嵌条 + 左右圆头小铜钉（位于 y≈519..524，完整露在拼块厚底之下）
	_sblock(stage, kit, stand, Vector3(0.0, 5.5, 21.0), Vector3(inner_w - 4.0, 4.6, 7.0), C_BRASS, 2.1, "gold")
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_soval(stage, kit, stand, Vector3(sx * (inner_w * 0.5 - 6.0), 5.5, 25.5), Vector3(3.2, 3.2, 2.5), C_HONEY, "gold")
	return stand


func _make_puzzle(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)
	var s0: Vector2 = v.socket(0)
	var s1: Vector2 = v.socket(1)
	var center: Vector2 = (s0 + s1) * 0.5
	var gap: float = maxf(110.0, absf(s1.x - s0.x))
	kit["center"] = center
	kit["gap"] = gap
	kit["sockets"] = [s0, s1]

	# 中央精雕实木拼图展示画架（外框 292×232 居中于 center=(640,309)，加实木双腿与落地阶梯基座扎根草地 y=481）
	var box_w: float = 292.0
	var box_h: float = 232.0
	var tray: Node3D = toys.group(stage.objects, stage.pos(center.x, center.y, -46.0))
	kit["tray"] = tray
	# 画架双柱实木支腿 + 拉丝黄铜腿箍 + 稳重阶梯实木落地底盘（严控总宽 258，绝不侵入左右拼块空档）
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		_sblock(stage, kit, tray, Vector3(sx * 84.0, -box_h * 0.5 - 18.0, -14.0), Vector3(34.0, 46.0, 38.0), C_WOOD_DEEP, 8.0, "wood")
		_sblock(stage, kit, tray, Vector3(sx * 84.0, -box_h * 0.5 - 18.0, -8.0), Vector3(26.0, 42.0, 28.0), C_WOOD, 6.5, "wood")
		_sblock(stage, kit, tray, Vector3(sx * 84.0, -box_h * 0.5 - 16.0, -5.0), Vector3(36.0, 8.0, 34.0), C_BRASS, 3.2, "gold")
		_add_ground_accent(stage, kit, tray, Vector3(sx * 116.0, -box_h * 0.5 - 50.0, 14.0), 0.72, pal["accent"] if s_idx == 0 else C_HONEY, zone, sx)
	_sblock(stage, kit, tray, Vector3(0.0, -box_h * 0.5 - 46.0, -14.0), Vector3(258.0, 20.0, 64.0), C_WOOD_DEEP, 9.5, "wood")
	_sblock(stage, kit, tray, Vector3(0.0, -box_h * 0.5 - 34.0, -8.0), Vector3(236.0, 13.0, 52.0), C_WOOD_LIGHT, 6.0, "wood")
	_sblock(stage, kit, tray, Vector3(0.0, -box_h * 0.5 - 27.0, -4.0), Vector3(222.0, 4.8, 44.0), C_BRASS, 2.2, "gold")

	# 外层烤漆木盒 + 实木立体凹槽围框 + 温润浅橡木拼图槽床（较浅色拼块略深以强化真实凹槽下陷感）
	_sblock(stage, kit, tray, Vector3(0.0, -5.0, -22.0), Vector3(box_w + 10.0, box_h + 10.0, 42.0), C_WOOD_DEEP, 20.0, "wood")
	_sblock(stage, kit, tray, Vector3(0.0, 0.0, -4.0), Vector3(box_w, box_h, 26.0), pal["tone"], 17.0, "gummy")
	_sblock(stage, kit, tray, Vector3(0.0, 0.0, 8.0), Vector3(270.0, 208.0, 14.0), C_WOOD_LIGHT, 12.0, "wood")
	_sblock(stage, kit, tray, Vector3(0.0, 0.0, 12.0), Vector3(260.0, 197.0, 10.0), C_WOOD_DEEP, 9.5, "wood")
	_sblock(stage, kit, tray, Vector3(0.0, 0.0, 15.0), Vector3(254.0, 191.0, 6.0), Color("#cfa87c"), 8.5, "wood")
	# 四角小黄铜钉点缀
	for sx_i in range(2):
		var sx: float = -1.0 if sx_i == 0 else 1.0
		for sy_i in range(2):
			var sy: float = -1.0 if sy_i == 0 else 1.0
			_soval(stage, kit, tray, Vector3(sx * 134.0, sy * 104.0, 15.0), Vector3(4.8, 4.8, 3.8), C_BRASS, "gold")
	# 顶部立体蝴蝶结饰顶
	_soval(stage, kit, tray, Vector3(-24.0, box_h * 0.5 + 10.0, 4.0), Vector3(24.0, 14.5, 12.5), pal["accent"], "gummy", 0.28)
	_soval(stage, kit, tray, Vector3(24.0, box_h * 0.5 + 10.0, 4.0), Vector3(24.0, 14.5, 12.5), pal["accent"], "gummy", -0.28)
	_icing_dot(stage, kit, tray, Vector3(-29.0, box_h * 0.5 + 15.0, 13.5), Vector3(7.0, 3.0, 2.2), 0.30)
	_soval(stage, kit, tray, Vector3(0.0, box_h * 0.5 + 9.0, 11.0), Vector3(13.0, 13.0, 12.5), C_HONEY, "gold")

	# 左右实木拼图落地浅托架（左托架微向左收 12px 平衡凸耳间距并贴近点击心 x=365，底盘落地 y=536）
	var stand_l: Node3D = _puzzle_build_stand(stage, kit, stage.objects, 368.0, 527.0, 128.0)
	var stand_r: Node3D = _puzzle_build_stand(stage, kit, stage.objects, 910.0, 527.0, 110.0)
	kit["puzzle_stands"] = [stand_l, stand_r]

	# 两片拼块相对各自 socket 中心的真实几何跨度（左右统一采用厚实双阶暖实木芯，严密配合 2D 木切面）
	var art_left: float = center.x - PUZZLE_ART_W * 0.5
	var art_right: float = center.x + PUZZLE_ART_W * 0.5
	var seam_x: float = center.x + PUZZLE_SEAM_OFF
	var pieces: Array = []

	# 拼块 0（左片 3D 暖木芯，微内收于 2D 异形拼图轮廓内，与 2D 三层立体木板厚度层严丝合缝）
	var p0_init: Vector2 = v.play_pos(0)
	var p0_init_shift: float = _puzzle_left_rest_shift(p0_init, s0, bool(v.done_piece(0)))
	var p0_node: Node3D = toys.group(stage.objects, stage.pos(p0_init.x + p0_init_shift, p0_init.y, 32.0))
	var l_x0: float = art_left - s0.x + 1.5
	var l_x1: float = seam_x - s0.x - 1.0
	var l_w: float = maxf(20.0, l_x1 - l_x0)
	var l_cx: float = (l_x0 + l_x1) * 0.5
	var tab_3d_y: float = -PUZZLE_TAB_DY
	_sblock(stage, kit, p0_node, Vector3(l_cx + 2.2, -5.0, -8.0), Vector3(l_w, PUZZLE_ART_H - 1.5, 20.0), C_WOOD_DEEP, 6.5, "wood")
	_sblock(stage, kit, p0_node, Vector3(l_cx, 0.0, 2.0), Vector3(l_w, PUZZLE_ART_H - 3.0, 13.0), C_WOOD, 5.5, "wood")
	# 拼块 0 右缘凸榫 3D 暖木芯
	_sblock(stage, kit, p0_node, Vector3(seam_x - s0.x + PUZZLE_TAB_CX_OFF * 0.5 + 1.0, tab_3d_y - 3.5, -4.0), Vector3(PUZZLE_TAB_CX_OFF, PUZZLE_TAB_NECK_HALF * 2.0 - 1.5, 16.0), C_WOOD_DEEP, 2.5, "wood")
	_sblock(stage, kit, p0_node, Vector3(seam_x - s0.x + PUZZLE_TAB_CX_OFF * 0.5, tab_3d_y - 1.0, 1.5), Vector3(PUZZLE_TAB_CX_OFF, PUZZLE_TAB_NECK_HALF * 2.0 - 2.0, 12.0), C_WOOD, 2.5, "wood")
	_scyl(stage, kit, p0_node, Vector3(seam_x - s0.x + PUZZLE_TAB_CX_OFF + 2.2, tab_3d_y - 5.0, -4.5), PUZZLE_TAB_R - 1.0, 16.0, C_WOOD_DEEP, "wood", Vector3(PI * 0.5, 0.0, 0.0))
	_scyl(stage, kit, p0_node, Vector3(seam_x - s0.x + PUZZLE_TAB_CX_OFF, tab_3d_y, 2.0), PUZZLE_TAB_R - 1.4, 12.0, C_WOOD, "wood", Vector3(PI * 0.5, 0.0, 0.0))
	pieces.append(p0_node)

	# 拼块 1（右片 3D 暖木芯，同色暖木且严格退让凹槽圆弧，零杂色漏边）
	var p1_node: Node3D = toys.group(stage.objects, stage.pos(v.play_pos(1).x, v.play_pos(1).y, 32.0))
	var r_x0: float = seam_x - s1.x + 1.0
	var r_x1: float = art_right - s1.x - 1.5
	var r_w: float = maxf(20.0, r_x1 - r_x0)
	var notch_top_y: float = tab_3d_y + PUZZLE_TAB_R + 3.0
	var notch_bot_y: float = tab_3d_y - PUZZLE_TAB_R - 3.0
	var top_h: float = maxf(16.0, (PUZZLE_ART_H * 0.5 - 1.5) - notch_top_y)
	var top_cy: float = notch_top_y + top_h * 0.5
	var bot_h: float = maxf(16.0, notch_bot_y - (-PUZZLE_ART_H * 0.5 + 1.5))
	var bot_cy: float = notch_bot_y - bot_h * 0.5
	var mid_left: float = (seam_x - s1.x) + PUZZLE_TAB_CX_OFF + PUZZLE_TAB_R + 4.0
	var mid_w: float = maxf(20.0, r_x1 - mid_left)
	var mid_cx: float = mid_left + mid_w * 0.5
	var mid_h: float = notch_top_y - notch_bot_y + 8.0
	_sblock(stage, kit, p1_node, Vector3((r_x0 + r_x1) * 0.5 + 2.2, top_cy - 4.5, -8.0), Vector3(r_w, top_h, 20.0), C_WOOD_DEEP, 5.5, "wood")
	_sblock(stage, kit, p1_node, Vector3((r_x0 + r_x1) * 0.5, top_cy, 2.0), Vector3(r_w, top_h - 1.0, 13.0), C_WOOD, 4.5, "wood")
	_sblock(stage, kit, p1_node, Vector3((r_x0 + r_x1) * 0.5 + 2.2, bot_cy - 4.5, -8.0), Vector3(r_w, bot_h, 20.0), C_WOOD_DEEP, 5.5, "wood")
	_sblock(stage, kit, p1_node, Vector3((r_x0 + r_x1) * 0.5, bot_cy, 2.0), Vector3(r_w, bot_h - 1.0, 13.0), C_WOOD, 4.5, "wood")
	_sblock(stage, kit, p1_node, Vector3(mid_cx + 2.2, tab_3d_y - 4.5, -8.3), Vector3(mid_w, mid_h, 19.2), C_WOOD_DEEP, 4.5, "wood")
	_sblock(stage, kit, p1_node, Vector3(mid_cx, tab_3d_y, 1.7), Vector3(mid_w, mid_h, 12.2), C_WOOD, 4.0, "wood")
	pieces.append(p1_node)
	kit["pieces"] = pieces

	kit["burst"] = _make_burst_items(stage, kit, stage.objects, pal, 6)


func _puzzle_left_rest_shift(p: Vector2, s0: Vector2, done: bool) -> float:
	# 左片因带右侧凸耳，在待机处平滑左移 12px 均衡与中央画架的视觉间隙并贴合点击心，靠近卡槽时平滑归零对齐
	if done:
		return 0.0
	return -12.0 * smoothstep(36.0, 170.0, p.distance_to(s0))


func _pose_puzzle(stage, g, v, t: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var hold: float = float(v.hold)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var center: Vector2 = kit["center"]
	var sockets: Array = kit["sockets"]
	var s0: Vector2 = sockets[0]
	var pieces: Array = kit["pieces"]
	var dragging: bool = bool(g.dragging)
	var selected: int = int(g.selected)
	var all_done: bool = (bool(v.done_piece(0)) and bool(v.done_piece(1))) or hold > 0.0

	var tray: Node3D = kit["tray"]
	var tray_sc: float = 1.0 + (sin(minf(win_prog * 2.2, 1.0) * PI) * 0.05 if (hold > 0.0 and motion) else 0.0)
	tray.scale = Vector3.ONE * tray_sc
	# 中央画架底盘扎实三层接地影（落地 y=483）+ 左右实木托架扎实三层接地影（落地 y=537），层次与左右角色统一
	_mb_ground_shadow(stage, center.x, center.y + 174.0, 144.0, 21.0, 1.0)
	_mb_ground_shadow(stage, 368.0, 537.0, 78.0, 14.5, 0.92)
	_mb_ground_shadow(stage, 910.0, 537.0, 70.0, 14.0, 0.92)

	for i in range(2):
		var done: bool = bool(v.done_piece(i)) or hold > 0.0
		var p: Vector2 = v.play_pos(i)
		var is_drag: bool = dragging and selected == i and not done
		var p_node: Node3D = pieces[i]
		# 置于木托架上仅做极克制呼吸微抬（2.0px），消除半空漂浮感
		var bob: float = (sin(t * 2.5 + float(i) * 1.6) * 0.5 + 0.5) * 2.0 if (motion and not done and not is_drag) else 0.0
		var shift_x: float = _puzzle_left_rest_shift(p, s0, done) if i == 0 else 0.0
		var z_val: float = 96.0 if is_drag else (-14.0 if done else 34.0)
		p_node.position = stage.pos(p.x + shift_x, p.y - bob, z_val)
		# 拼图契约明确不旋转
		p_node.rotation = Vector3.ZERO
		var sc: float = 1.04 if is_drag else (tray_sc if all_done else 1.0)
		p_node.scale = Vector3.ONE * sc
		if is_drag:
			var sh_x: float = p.x + shift_x + (15.0 if i == 0 else -5.0) + 12.0
			var drag_h: float = clampf((526.0 - p.y) / 220.0, 0.15, 1.0)
			stage.shadows.append([sh_x, 528.0, 62.0 + drag_h * 14.0, 14.0, 0.20 * (1.15 - drag_h * 0.45), true, 1])

	var burst: Array = kit["burst"]
	_pose_burst_items(burst, stage.pos(center.x, center.y, 48.0), win_prog, t, 188.0, 154.0, motion)


func _build_jigsaw_outline_pts(full_box: Rect2, seam_x: float, tab_y: float, is_left: bool, sc: float, outset: float) -> PackedVector2Array:
	# 严格贴合真实凹凸拼图轮廓的闭合多段线（左片包绕凸榫、右片探入凹槽，零外扩矩形空框）
	var pts: PackedVector2Array = PackedVector2Array()
	var x0: float = full_box.position.x - outset
	var y0: float = full_box.position.y - outset
	var x1: float = full_box.end.x + outset
	var y1: float = full_box.end.y + outset
	var rad_o: float = clampf(8.5 * sc + maxf(0.0, outset), 1.0, minf(full_box.size.x, full_box.size.y) * 0.35)
	var rad_s: float = maxf(0.0, outset)
	var tab_r: float = PUZZLE_TAB_R * sc
	var tab_cx: float = seam_x + PUZZLE_TAB_CX_OFF * sc
	var neck_h: float = PUZZLE_TAB_NECK_HALF * sc

	if is_left:
		var sx_out: float = seam_x + outset
		# 左上外圆角 -> 上沿
		var tl_c: Vector2 = Vector2(x0 + rad_o, y0 + rad_o)
		for k in range(6):
			var ang: float = lerpf(PI, PI * 1.5, float(k) / 5.0)
			pts.append(tl_c + Vector2(cos(ang) * rad_o, sin(ang) * rad_o))
		# 右上接缝角
		if rad_s > 0.6:
			var tr_c: Vector2 = Vector2(sx_out - rad_s, y0 + rad_s)
			for k in range(5):
				var ang: float = lerpf(-PI * 0.5, 0.0, float(k) / 4.0)
				pts.append(tr_c + Vector2(cos(ang) * rad_s, sin(ang) * rad_s))
		else:
			pts.append(Vector2(sx_out, y0))
		# 右缘切缝顺滑外扩包绕蘑菇头凸榫（大外扩时自动切圆弧，绝不自交打结）
		var r_tab: float = tab_r + outset
		var nh_tab: float = neck_h + outset
		var x_join: float = tab_cx - sqrt(maxf(0.0, r_tab * r_tab - nh_tab * nh_tab))
		if r_tab > nh_tab + 0.5 and x_join > sx_out + 0.5:
			pts.append(Vector2(sx_out, tab_y - nh_tab))
			var a_j: float = asin(clampf(nh_tab / maxf(1.0, r_tab), 0.08, 0.96))
			for k in range(21):
				var ang: float = lerpf(-PI + a_j, PI - a_j, float(k) / 20.0)
				pts.append(Vector2(tab_cx + cos(ang) * r_tab, tab_y + sin(ang) * r_tab))
			pts.append(Vector2(sx_out, tab_y + nh_tab))
		else:
			var dx_c: float = clampf(tab_cx - sx_out, -r_tab * 0.96, r_tab * 0.96)
			var a_hit: float = acos(clampf(dx_c / maxf(1.0, r_tab), -0.96, 0.96))
			for k in range(21):
				var ang: float = lerpf(-PI + a_hit, PI - a_hit, float(k) / 20.0)
				pts.append(Vector2(tab_cx + cos(ang) * r_tab, tab_y + sin(ang) * r_tab))
		# 右下接缝角
		if rad_s > 0.6:
			var br_c: Vector2 = Vector2(sx_out - rad_s, y1 - rad_s)
			for k in range(5):
				var ang: float = lerpf(0.0, PI * 0.5, float(k) / 4.0)
				pts.append(br_c + Vector2(cos(ang) * rad_s, sin(ang) * rad_s))
		else:
			pts.append(Vector2(sx_out, y1))
		# 左下外圆角并闭合左沿
		var bl_c: Vector2 = Vector2(x0 + rad_o, y1 - rad_o)
		for k in range(6):
			var ang: float = lerpf(PI * 0.5, PI, float(k) / 5.0)
			pts.append(bl_c + Vector2(cos(ang) * rad_o, sin(ang) * rad_o))
	else:
		var sx_out: float = seam_x - outset
		# 左上接缝角
		if rad_s > 0.6:
			var tl_c: Vector2 = Vector2(sx_out + rad_s, y0 + rad_s)
			for k in range(5):
				var ang: float = lerpf(PI, PI * 1.5, float(k) / 4.0)
				pts.append(tl_c + Vector2(cos(ang) * rad_s, sin(ang) * rad_s))
		else:
			pts.append(Vector2(sx_out, y0))
		# 右上外圆角 -> 右沿 -> 右下外圆角
		var tr_c: Vector2 = Vector2(x1 - rad_o, y0 + rad_o)
		for k in range(6):
			var ang: float = lerpf(-PI * 0.5, 0.0, float(k) / 5.0)
			pts.append(tr_c + Vector2(cos(ang) * rad_o, sin(ang) * rad_o))
		var br_c: Vector2 = Vector2(x1 - rad_o, y1 - rad_o)
		for k in range(6):
			var ang: float = lerpf(0.0, PI * 0.5, float(k) / 5.0)
			pts.append(br_c + Vector2(cos(ang) * rad_o, sin(ang) * rad_o))
		# 左下接缝角
		if rad_s > 0.6:
			var bl_c: Vector2 = Vector2(sx_out + rad_s, y1 - rad_s)
			for k in range(5):
				var ang: float = lerpf(PI * 0.5, PI, float(k) / 4.0)
				pts.append(bl_c + Vector2(cos(ang) * rad_s, sin(ang) * rad_s))
		else:
			pts.append(Vector2(sx_out, y1))
		# 左缘切缝向内顺滑贴合锁孔凹槽（外扩时限幅内缩防窄颈粘连，内缩时向右侧等距退让避免压盖中缝）
		if outset < 0.0:
			var r_exp: float = tab_r - outset
			var dx_in: float = clampf(tab_cx - sx_out, -r_exp * 0.96, r_exp * 0.96)
			var a_hit: float = acos(clampf(dx_in / maxf(1.0, r_exp), -0.96, 0.96))
			for k in range(21):
				var ang: float = lerpf(PI - a_hit, -PI + a_hit, float(k) / 20.0)
				pts.append(Vector2(tab_cx + cos(ang) * r_exp, tab_y + sin(ang) * r_exp))
		else:
			var in_d: float = minf(outset * 0.55, 3.3 * sc)
			var r_in: float = maxf(6.5 * sc, tab_r - in_d)
			var nh_in: float = maxf(3.2 * sc, neck_h - in_d)
			var a_in: float = asin(clampf(nh_in / maxf(1.0, r_in), 0.08, 0.94))
			pts.append(Vector2(sx_out, tab_y + nh_in))
			for k in range(21):
				var ang: float = lerpf(PI - a_in, -PI + a_in, float(k) / 20.0)
				pts.append(Vector2(tab_cx + cos(ang) * r_in, tab_y + sin(ang) * r_in))
			pts.append(Vector2(sx_out, tab_y - nh_in))

	if pts.size() >= 3:
		pts.append(pts[0])
	return pts


func _draw_jigsaw_piece_fill(h, full_box: Rect2, seam_x: float, tab_y: float, is_left: bool, sc: float, col: Color) -> void:
	# 复用标准凹凸拼图纯凸多边形切分绘制实心暖木板厚度层，左凸榫与右凹槽内弧均有真实木板厚度
	if col.a <= 0.005:
		return
	var col_arr: PackedColorArray = PackedColorArray([col])
	var rad: float = 8.5 * sc
	var tab_r: float = PUZZLE_TAB_R * sc
	var tab_cx: float = seam_x + PUZZLE_TAB_CX_OFF * sc
	var neck_h: float = PUZZLE_TAB_NECK_HALF * sc
	var y0: float = full_box.position.y
	var y1: float = full_box.end.y
	var x0: float = full_box.position.x
	var x1: float = full_box.end.x

	if is_left:
		var main_r: Rect2 = Rect2(x0, y0, maxf(2.0, seam_x - x0), y1 - y0)
		var main_pts: PackedVector2Array = _build_rrect_pts(main_r, rad, true, false)
		if main_pts.size() >= 3:
			h.draw_polygon(main_pts, col_arr)
		var x_join: float = tab_cx - sqrt(maxf(0.0, tab_r * tab_r - neck_h * neck_h))
		var neck_pts: PackedVector2Array = PackedVector2Array([
			Vector2(seam_x - 0.5, tab_y - neck_h),
			Vector2(x_join + 0.5, tab_y - neck_h),
			Vector2(x_join + 0.5, tab_y + neck_h),
			Vector2(seam_x - 0.5, tab_y + neck_h)
		])
		h.draw_polygon(neck_pts, col_arr)
		var knob_pts: PackedVector2Array = PackedVector2Array()
		for k in range(24):
			var ang: float = TAU * float(k) / 24.0
			knob_pts.append(Vector2(tab_cx + cos(ang) * tab_r, tab_y + sin(ang) * tab_r))
		h.draw_polygon(knob_pts, col_arr)
	else:
		var band_top: float = maxf(y0 + 1.0, tab_y - tab_r)
		var band_bot: float = minf(y1 - 1.0, tab_y + tab_r)
		var top_r: Rect2 = Rect2(seam_x, y0, maxf(2.0, x1 - seam_x), maxf(2.0, band_top - y0))
		var top_pts: PackedVector2Array = _build_rrect_pts(top_r, minf(rad, top_r.size.y * 0.4), false, true)
		if top_pts.size() >= 3:
			h.draw_polygon(top_pts, col_arr)
		var bot_r: Rect2 = Rect2(seam_x, band_bot, maxf(2.0, x1 - seam_x), maxf(2.0, y1 - band_bot))
		var bot_pts: PackedVector2Array = _build_rrect_pts(bot_r, minf(rad, bot_r.size.y * 0.4), false, true)
		if bot_pts.size() >= 3:
			h.draw_polygon(bot_pts, col_arr)
		var slices: int = 16
		for s in range(slices):
			var ya: float = lerpf(band_top, band_bot, float(s) / float(slices))
			var yb: float = lerpf(band_top, band_bot, float(s + 1) / float(slices))
			var dya: float = clampf((ya - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
			var dyb: float = clampf((yb - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
			var xra: float = maxf(seam_x, tab_cx + sqrt(maxf(0.0, 1.0 - dya * dya)) * tab_r)
			var xrb: float = maxf(seam_x, tab_cx + sqrt(maxf(0.0, 1.0 - dyb * dyb)) * tab_r)
			var quad_pts: PackedVector2Array = PackedVector2Array([
				Vector2(xra, ya - 0.35),
				Vector2(x1, ya - 0.35),
				Vector2(x1, yb + 0.35),
				Vector2(xrb, yb + 0.35)
			])
			h.draw_polygon(quad_pts, col_arr)
		var lip_slices: int = 6
		for lip_i in range(2):
			var ly0: float = band_top if lip_i == 0 else (tab_y + neck_h)
			var ly1: float = (tab_y - neck_h) if lip_i == 0 else band_bot
			if ly1 <= ly0 + 0.3:
				continue
			for s in range(lip_slices):
				var ya: float = lerpf(ly0, ly1, float(s) / float(lip_slices))
				var yb: float = lerpf(ly0, ly1, float(s + 1) / float(lip_slices))
				var dya: float = clampf((ya - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
				var dyb: float = clampf((yb - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
				var xla: float = tab_cx - sqrt(maxf(0.0, 1.0 - dya * dya)) * tab_r
				var xlb: float = tab_cx - sqrt(maxf(0.0, 1.0 - dyb * dyb)) * tab_r
				if maxf(xla, xlb) > seam_x + 0.2:
					var lip_pts: PackedVector2Array = PackedVector2Array([
						Vector2(seam_x, ya - 0.3),
						Vector2(maxf(seam_x + 0.2, xla), ya - 0.3),
						Vector2(maxf(seam_x + 0.2, xlb), yb + 0.3),
						Vector2(seam_x, yb + 0.3)
					])
					h.draw_polygon(lip_pts, col_arr)


func _draw_jigsaw_contour_halo(h, full_box: Rect2, seam_x: float, tab_y: float, is_left: bool, sc: float, col: Color, phase: float, motion: bool) -> void:
	# 玩法 5 专属高对比凹凸轮廓抓握高亮：深可可分离边 + 饱和蜜金线 + 奶油细光，首帧与向阳亮草地均清晰可辨
	var pulse: float = (cos(phase * 3.2) + 1.0) * 0.5 if motion else 0.85
	var outset: float = (3.4 + 1.6 * pulse) * sc
	var a: float = (0.76 + 0.24 * pulse) * col.a
	var gold_c: Color = col.lerp(Color("#ffe26a"), 0.30)
	var shift: Vector2 = Vector2(1.4, 3.2) * sc
	var halo_box: Rect2 = Rect2(full_box.position + shift, full_box.size)
	var pts: PackedVector2Array = _build_jigsaw_outline_pts(halo_box, seam_x + shift.x, tab_y + shift.y, is_left, sc, outset)
	if pts.size() < 4:
		return
	h.draw_polyline(pts, Color(C_SLOT_DARK, 0.52 * a), 7.0 * sc, true)
	h.draw_polyline(pts, Color(gold_c.r, gold_c.g, gold_c.b, 0.98 * a), 3.6 * sc, true)
	h.draw_polyline(pts, Color(1.0, 1.0, 0.96, 0.76 * a), 1.4 * sc, true)


func _puzzle_draw_dashed_polyline(h, pts: PackedVector2Array, col: Color, width: float, dash_len: float, gap_len: float) -> void:
	# 沿任意拼图凹槽多段线绘制规整柔和的虚线槽界，清晰界定左右两块凹凸槽位
	if pts.size() < 2 or col.a <= 0.005:
		return
	var step: float = maxf(4.0, dash_len + gap_len)
	var acc: float = 0.0
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg_len: float = a.distance_to(b)
		if seg_len < 0.4:
			continue
		var dir: Vector2 = (b - a) / seg_len
		var pos_d: float = 0.0
		while pos_d < seg_len:
			var ph: float = fmod(acc, step)
			if ph < dash_len:
				var take: float = minf(dash_len - ph, seg_len - pos_d)
				if take > 0.8:
					h.draw_line(a + dir * pos_d, a + dir * (pos_d + take), col, width, true)
				var adv: float = maxf(take, minf(0.5, seg_len - pos_d))
				pos_d += adv
				acc += adv
			else:
				var skip: float = minf(step - ph, seg_len - pos_d)
				var adv: float = maxf(skip, minf(0.5, seg_len - pos_d))
				pos_d += adv
				acc += adv


func _puzzle_draw_tray_seam(h, seam_x: float, y0: float, y1: float, tab_y: float, sc: float) -> void:
	# 立体木雕凹凸拼图拼接缝：左上凹陷深影 + 清晰暗缝芯 + 右下受光暖金木棱，一眼看懂拼接咬合结构
	_draw_jigsaw_seam_line(h, seam_x - 1.2 * sc, y0, y1, tab_y - 1.0 * sc, sc, Color(0.30, 0.15, 0.07, 0.44), 6.4 * sc)
	_draw_jigsaw_seam_line(h, seam_x, y0, y1, tab_y, sc, Color(0.42, 0.22, 0.11, 0.84), 2.8 * sc)
	_draw_jigsaw_seam_line(h, seam_x + 1.5 * sc, y0, y1, tab_y + 1.4 * sc, sc, Color(1.0, 0.93, 0.72, 0.94), 2.0 * sc)


func _puzzle_draw_guide_arc(h, p0: Vector2, p1: Vector2, lift: float, phase: float, motion: bool) -> void:
	# 玩法 5 专属高对比引导弧线：深可可描边金珠与实心箭尖在亮草地与红木框上均清晰可辨，首帧与低动态保持醒目
	var mid: Vector2 = (p0 + p1) * 0.5 + Vector2(0.0, -lift)
	var dot_count: int = 5
	for i in range(dot_count):
		var u: float = lerpf(0.08, 0.75, float(i) / float(dot_count - 1))
		var pt: Vector2 = _quad_bezier(p0, mid, p1, u)
		var pulse01: float = (cos(phase * 4.0 - float(i) * 0.65) + 1.0) * 0.5 if motion else 0.85
		var wave: float = 0.84 + 0.16 * pulse01
		var rad: float = lerpf(4.6, 6.0, float(i) / float(dot_count - 1))
		_draw_contrast_bead(h, pt, rad, wave)
	var tip: Vector2 = _quad_bezier(p0, mid, p1, 0.99)
	var prev: Vector2 = _quad_bezier(p0, mid, p1, 0.83)
	var d: Vector2 = tip - prev
	if d.length_squared() > 0.01:
		_draw_solid_guide_arrow(h, tip, d.normalized(), 15.2, 10.2, 0.98)
	var cu: float = lerpf(0.08, 0.80, fmod(phase * 0.55 + 0.36, 1.0)) if motion else 0.45
	var cp: Vector2 = _quad_bezier(p0, mid, p1, cu)
	h.draw_circle(cp, 9.2, Color(C_SLOT_DARK, 0.26), true, -1.0, true)
	h.sparkle(cp, 9.2, Color(1.0, 0.99, 0.92, 0.96))


func _paint_puzzle(h, g, v, pal: Dictionary) -> void:
	var hold: float = float(v.hold)
	var motion: bool = bool(g.state.motion)
	var win_prog: float = (clampf(1.0 - hold / 0.65, 0.0, 1.0) if motion else 1.0) if hold > 0.0 else 0.0
	var et: float = float(g.elapsed) if motion else 0.0
	var ht: float = float(h.time)
	var s0: Vector2 = v.socket(0)
	var s1: Vector2 = v.socket(1)
	var center: Vector2 = (s0 + s1) * 0.5
	var dragging: bool = bool(g.dragging)
	var selected: int = int(g.selected)
	var done0: bool = bool(v.done_piece(0)) or hold > 0.0
	var done1: bool = bool(v.done_piece(1)) or hold > 0.0
	var all_done: bool = done0 and done1
	var illus: Texture2D = _get_illustration(v, int(v.index))
	var use_illus: bool = illus != null
	var tex: Texture2D = illus if use_illus else v.icon(int(v.index))
	if tex == null:
		return

	var full_w: float = PUZZLE_ART_W
	var full_h: float = PUZZLE_ART_H
	var seam_x_tray: float = center.x + PUZZLE_SEAM_OFF
	var tray_art_box: Rect2 = Rect2(center.x - full_w * 0.5, center.y - full_h * 0.5, full_w, full_h)

	# 中央木底盒内未归位拼槽：真实下陷凹槽内影 + 轻透参考底图 + 清晰分片虚线轮廓 + 立体双色凹凸拼接缝
	if not all_done:
		var slot_tint_l: Color = Color(0.95, 0.90, 0.84, 0.22)
		var slot_tint_r: Color = Color(0.92, 0.87, 0.82, 0.22)
		for i in range(2):
			var is_done: bool = done0 if i == 0 else done1
			if not is_done:
				# 凹槽底轻微木色区分（左略暖、右略深），增强“左右两块待拼槽”的直观结构感
				var bed_c: Color = Color(0.48, 0.29, 0.16, 0.14) if i == 0 else Color(0.42, 0.24, 0.13, 0.18)
				_draw_jigsaw_piece_fill(h, tray_art_box, seam_x_tray, center.y + PUZZLE_TAB_DY, i == 0, 1.0, bed_c)
				_draw_jigsaw_piece_tex(h, tex, tray_art_box, seam_x_tray, center.y + PUZZLE_TAB_DY, i == 0, 1.0, slot_tint_l if i == 0 else slot_tint_r, use_illus)
		# 木框上左内凹投射暗带 + 下右受光浅木斜边，营造深邃真实木雕槽感
		h.draw_line(
			Vector2(tray_art_box.position.x + 8.0, tray_art_box.position.y + 2.6),
			Vector2(tray_art_box.end.x - 8.0, tray_art_box.position.y + 2.6),
			Color(0.30, 0.15, 0.07, 0.34), 5.2, true
		)
		h.draw_line(
			Vector2(tray_art_box.position.x + 2.6, tray_art_box.position.y + 8.0),
			Vector2(tray_art_box.position.x + 2.6, tray_art_box.end.y - 8.0),
			Color(0.30, 0.15, 0.07, 0.30), 5.0, true
		)
		h.draw_line(
			Vector2(tray_art_box.position.x + 10.0, tray_art_box.end.y - 1.5),
			Vector2(tray_art_box.end.x - 10.0, tray_art_box.end.y - 1.5),
			Color(1.0, 0.94, 0.78, 0.48), 2.2, true
		)
		h.draw_line(
			Vector2(tray_art_box.end.x - 1.5, tray_art_box.position.y + 10.0),
			Vector2(tray_art_box.end.x - 1.5, tray_art_box.end.y - 10.0),
			Color(1.0, 0.94, 0.78, 0.42), 2.0, true
		)
		# 为未归位槽绘制清晰柔和的凹凸内虚线框（各内缩 3.2px，与立体木雕拼接中缝分离不重叠）
		var dash_pulse: float = (sin(ht * 2.8) + 1.0) * 0.5 if motion else 0.78
		var dash_col: Color = Color(1.0, 0.94, 0.72, 0.66 + 0.22 * dash_pulse)
		for i in range(2):
			var is_done: bool = done0 if i == 0 else done1
			if not is_done:
				var slot_pts: PackedVector2Array = _build_jigsaw_outline_pts(tray_art_box, seam_x_tray, center.y + PUZZLE_TAB_DY, i == 0, 1.0, -3.2)
				_puzzle_draw_dashed_polyline(h, slot_pts, dash_col, 2.2, 8.0, 6.0)
		# 核心凹凸咬合拼接缝：双色木雕暗缝 + 暖金受光切棱，立体分明绝不似杂线
		_puzzle_draw_tray_seam(h, seam_x_tray, tray_art_box.position.y, tray_art_box.end.y, center.y + PUZZLE_TAB_DY, 1.0)
		_draw_rrect_stroke(h, tray_art_box.grow(1.8), 9.0, Color(C_WOOD_DEEP, 0.52), 2.8)
		if not dragging:
			for i in range(2):
				var is_done: bool = done0 if i == 0 else done1
				if not is_done:
					var hp: Vector2 = v.play_pos(i)
					var hs: Vector2 = s0 if i == 0 else s1
					var h_shift: float = _puzzle_left_rest_shift(hp, s0, is_done) if i == 0 else 0.0
					# 引导弧起点清爽落在拼块外轮廓高光外侧，箭尖干净收口指向对应槽中心且完全避开中缝凸榫
					var from_p: Vector2 = hp + Vector2((104.0 + h_shift) if i == 0 else -84.0, -68.0)
					var to_p: Vector2 = hs + Vector2((-14.0 if i == 0 else 16.0), -2.0)
					_puzzle_draw_guide_arc(h, from_p, to_p, 48.0, ht, motion)

	var tray_sc: float = 1.0 + (sin(minf(win_prog * 2.2, 1.0) * PI) * 0.05 if (hold > 0.0 and motion) else 0.0)
	if all_done:
		# 拼合完成时呈现完整无缝 4:3 圆角精装绘本画面
		var done_box: Rect2 = Rect2(
			center.x - full_w * 0.5 * tray_sc,
			center.y - full_h * 0.5 * tray_sc,
			full_w * tray_sc,
			full_h * tray_sc
		)
		if use_illus:
			_draw_tex_rrect(h, tex, done_box, 9.0 * tray_sc, Color.WHITE)
		else:
			_draw_icon_fit(h, tex, done_box, 1.0)
		_draw_rrect_stroke(h, done_box.grow(1.5), 10.0 * tray_sc, Color(C_HONEY, 0.86), 2.8)
	else:
		var draw_order: Array = [0, 1]
		if (dragging and selected == 0 and not done0) or (done1 and not done0):
			draw_order = [1, 0]
		for ord_idx in range(2):
			var i: int = int(draw_order[ord_idx])
			var is_done: bool = done0 if i == 0 else done1
			var is_drag: bool = dragging and selected == i and not is_done
			var p: Vector2 = v.play_pos(i)
			var sp: Vector2 = s0 if i == 0 else s1
			var bob: float = (sin(et * 2.5 + float(i) * 1.6) * 0.5 + 0.5) * 2.0 if (motion and not is_done and not is_drag) else 0.0
			var shift_x: float = _puzzle_left_rest_shift(p, s0, is_done) if i == 0 else 0.0
			var sc: float = 1.04 if is_drag else 1.0
			var anchor: Vector2 = Vector2(p.x + shift_x, p.y - bob)
			var piece_center: Vector2 = anchor + (center - sp) * sc
			var piece_full_box: Rect2 = Rect2(
				piece_center.x - full_w * 0.5 * sc,
				piece_center.y - full_h * 0.5 * sc,
				full_w * sc,
				full_h * sc
			)
			var piece_seam_x: float = piece_center.x + PUZZLE_SEAM_OFF * sc
			var piece_tab_y: float = piece_center.y + PUZZLE_TAB_DY * sc

			if not is_done:
				# 贴合真实凹凸轮廓的高对比暖金拾取高亮（首帧与亮草地均清晰可辨）
				if not is_drag:
					_draw_jigsaw_contour_halo(h, piece_full_box, piece_seam_x, piece_tab_y, i == 0, sc, C_HONEY, ht + float(i) * 0.8, motion)
				else:
					var drag_shift: Vector2 = Vector2(1.4, 3.0) * sc
					var drag_box: Rect2 = Rect2(piece_full_box.position + drag_shift, piece_full_box.size)
					var drag_pts: PackedVector2Array = _build_jigsaw_outline_pts(drag_box, piece_seam_x + drag_shift.x, piece_tab_y + drag_shift.y, i == 0, sc, 3.2 * sc)
					if drag_pts.size() >= 4:
						h.draw_polyline(drag_pts, Color(C_SLOT_DARK, 0.50), 7.0 * sc, true)
						h.draw_polyline(drag_pts, Color(C_HONEY, 0.98), 3.4 * sc, true)
				# 三层递进真实实木拼图板切面厚度（顺应左上暖阳向右下推出，凸榫外弧与凹槽锁孔内壁均有立体木厚）
				var off_deep: Vector2 = Vector2(3.2, 7.2) * sc
				var off_mid: Vector2 = Vector2(1.8, 4.2) * sc
				var off_bevel: Vector2 = Vector2(0.8, 1.8) * sc
				_draw_jigsaw_piece_fill(h, Rect2(piece_full_box.position + off_deep, piece_full_box.size), piece_seam_x + off_deep.x, piece_tab_y + off_deep.y, i == 0, sc, C_WOOD_DEEP)
				_draw_jigsaw_piece_fill(h, Rect2(piece_full_box.position + off_mid, piece_full_box.size), piece_seam_x + off_mid.x, piece_tab_y + off_mid.y, i == 0, sc, C_WOOD)
				_draw_jigsaw_piece_fill(h, Rect2(piece_full_box.position + off_bevel, piece_full_box.size), piece_seam_x + off_bevel.x, piece_tab_y + off_bevel.y, i == 0, sc, C_WOOD_LIGHT)
				# 左右两片统一的精致实木外倒角边（略收细线宽避免挤占凸耳局部图案）
				var rim_pts: PackedVector2Array = _build_jigsaw_outline_pts(piece_full_box, piece_seam_x, piece_tab_y, i == 0, sc, 1.0 * sc)
				if rim_pts.size() >= 4:
					h.draw_polyline(rim_pts, Color(C_WOOD_DEEP, 0.78), 3.0 * sc, true)
					h.draw_polyline(rim_pts, Color(C_WOOD_LIGHT, 0.94), 1.6 * sc, true)

			if not use_illus:
				_draw_jigsaw_piece_fill(h, piece_full_box, piece_seam_x, piece_tab_y, i == 0, sc, C_IVORY_3D)
			_draw_jigsaw_piece_tex(h, tex, piece_full_box, piece_seam_x, piece_tab_y, i == 0, sc, Color.WHITE, use_illus)
			if not is_done:
				var edge_pts: PackedVector2Array = _build_jigsaw_outline_pts(piece_full_box, piece_seam_x, piece_tab_y, i == 0, sc, 0.0)
				if edge_pts.size() >= 4:
					h.draw_polyline(edge_pts, Color(1.0, 0.99, 0.94, 0.46), 1.0 * sc, true)
			# 拼块拼接切边立体双线（收细描边以清晰保留凸耳内绘本图案）
			_draw_jigsaw_seam_line(h, piece_seam_x, piece_full_box.position.y, piece_full_box.end.y, piece_tab_y, sc, Color(C_CARAMEL, 0.56), 2.1 * sc)
			_draw_jigsaw_seam_line(h, piece_seam_x, piece_full_box.position.y, piece_full_box.end.y, piece_tab_y, sc, Color(1.0, 0.95, 0.80, 0.92), 1.1 * sc)

	if not all_done and float(g.idle) > 2.8:
		var idx_hint: int = 0 if not done0 else 1
		var hp: Vector2 = v.play_pos(idx_hint)
		var hs: Vector2 = s0 if idx_hint == 0 else s1
		h.hint(hp + Vector2(0.0, 82.0), C_HONEY)
		var u: float = fmod(ht * 0.72, 1.0) if motion else 0.5
		h.sparkle(_quad_bezier(hp, (hp + hs) * 0.5 + Vector2(0.0, -78.0), hs, u), 14.0, C_CREAM)

	if hold > 0.0:
		var seam_a: float = sin(minf(win_prog * 1.6, 1.0) * PI) if motion else 0.65
		_draw_jigsaw_seam_line(h, seam_x_tray, tray_art_box.position.y - 4.0, tray_art_box.end.y + 4.0, center.y + PUZZLE_TAB_DY, tray_sc, Color(C_HONEY, 0.86 * seam_a), 9.0)
		_draw_jigsaw_seam_line(h, seam_x_tray, tray_art_box.position.y, tray_art_box.end.y, center.y + PUZZLE_TAB_DY, tray_sc, Color(C_PAPER, 0.96 * seam_a), 3.6)
		_draw_win_burst(h, center, 134.0, win_prog, pal)


# ==============================================================================
# send 投递演出（约 3.15 秒主题邮筒与四封实体信件弧线送达，与玩法 4 邮筒造型完全统一）
# ==============================================================================

func _make_send(stage, v, pal: Dictionary) -> void:
	var toys = stage.toys
	var kit: Dictionary = stage.kit
	var zone: int = int(v.zone)

	# 舞台中央统一主题心愿邮筒（底落 y <= 532，投递口 y ≈ 346，留足两侧欢呼角色与手机底栏空间）
	var stage_root: Node3D = toys.group(stage.objects, stage.pos(640.0, 392.0, -10.0))
	kit["stage_root"] = stage_root

	var mb: Dictionary = _build_unified_mailbox(stage, kit, stage_root, pal, 1.04, true, zone)
	var body_grp: Node3D = mb["body_grp"]
	var door_node: Node3D = mb["door"]

	kit["body_grp"] = body_grp
	kit["body_base_y"] = float(mb["body_base_y"])
	kit["door"] = door_node
	kit["send_door_heart"] = mb["door_heart"]
	kit["send_door_heart_hl"] = mb["door_heart_hl"]
	kit["flag"] = mb["flag"]
	kit["topper"] = mb["topper"]
	kit["send_glow_mat"] = mb["slot_glow_mat"]
	kit["bushes"] = mb["bushes"]

	# 四封明亮奶油白 3D 立体心愿信封（共享纸面与厚边材质，四枚高饱和通透糖果封蜡爱心）
	var env_mats: Dictionary = _send_envelope_mats(stage)
	var mails: Array = []
	var wax_list: Array = [C_CORAL, C_MINT, C_PINK, C_HONEY]
	for i in range(4):
		var wc: Color = wax_list[i]
		var m_node: Node3D = _send_build_envelope(stage, kit, stage.objects, env_mats, wc)
		m_node.visible = false
		mails.append(m_node)
	kit["mails"] = mails

	var pops: Array = []
	for i in range(4):
		var pc: Color = wax_list[i]
		var st: Node3D = _add_spark_star(stage, kit, stage.objects, Vector3.ZERO, pc, 0.45)
		st.visible = false
		pops.append(st)
	kit["pops"] = pops
	kit["celebrate"] = _make_burst_items(stage, kit, stage.objects, pal, 12)


func _send_envelope_mats(stage) -> Dictionary:
	# 仅在 _make_send 建一次并由四封信复用，严格沿用 _dyn_mat 同套着色器特征、零新增变体
	var m_back_edge: StandardMaterial3D = _dyn_mat(stage, Color("#c9945e"), 0.58, 0.16, "wood", 0.18)
	m_back_edge.clearcoat = 0.10
	m_back_edge.clearcoat_roughness = 0.54
	m_back_edge.emission = Color("#d8a774")

	var m_shell: StandardMaterial3D = _dyn_mat(stage, Color("#edd1a7"), 0.50, 0.28, "biscuit", 0.24)
	m_shell.clearcoat = 0.16
	m_shell.clearcoat_roughness = 0.42
	m_shell.emission = Color("#f8e1bc")

	var m_cream: StandardMaterial3D = _dyn_mat(stage, Color("#fffefa"), 0.54, 0.48, "biscuit", 0.26)
	m_cream.clearcoat = 0.18
	m_cream.clearcoat_roughness = 0.40
	m_cream.emission = Color("#fffcf4")

	var m_flap: StandardMaterial3D = _dyn_mat(stage, Color("#fff7e2"), 0.54, 0.40, "biscuit", 0.26)
	m_flap.clearcoat = 0.16
	m_flap.clearcoat_roughness = 0.42
	m_flap.emission = Color("#fff4da")

	var m_crease: StandardMaterial3D = _dyn_mat(stage, Color("#d8a670"), 0.48, 0.22, "wood", 0.24)
	m_crease.clearcoat = 0.18
	m_crease.clearcoat_roughness = 0.36

	var m_air_red: StandardMaterial3D = _dyn_mat(stage, Color("#f25e59"), 0.24, 0.22, "gummy", 0.30)
	var m_air_blue: StandardMaterial3D = _dyn_mat(stage, Color("#4c9ce8"), 0.24, 0.22, "gummy", 0.30)
	var m_wax_rim: StandardMaterial3D = _dyn_mat(stage, Color("#ffe39e"), 0.20, 0.26, "gold", 0.38)

	return {
		"back_edge": m_back_edge,
		"shell": m_shell,
		"cream": m_cream,
		"flap": m_flap,
		"crease": m_crease,
		"air_red": m_air_red,
		"air_blue": m_air_blue,
		"wax_rim": m_wax_rim
	}


func _send_build_envelope(stage, kit: Dictionary, parent: Node3D, mats: Dictionary, wax_c: Color) -> Node3D:
	# 明亮奶油白立体厚边心愿信封：三层棉纸板厚度 + 立体分层翻盖折痕 + 红蓝航空边饰 + 双层糖果封蜡爱心
	var mail: Node3D = stage.toys.group(parent)
	var m_back_edge: StandardMaterial3D = mats["back_edge"]
	var m_shell: StandardMaterial3D = mats["shell"]
	var m_cream: StandardMaterial3D = mats["cream"]
	var m_flap: StandardMaterial3D = mats["flap"]
	var m_crease: StandardMaterial3D = mats["crease"]
	var m_air_red: StandardMaterial3D = mats["air_red"]
	var m_air_blue: StandardMaterial3D = mats["air_blue"]
	var m_wax_rim: StandardMaterial3D = mats["wax_rim"]

	# 三明治立体厚边：暖木切面底厚 + 浅杏金弧边 + 高明度奶油白棉纸主信袋
	_add_part(mail, _cached_box_mesh(stage, Vector3(198.0, 138.0, 15.0), 17.5), Vector3(2.4, -4.0, -8.2), m_back_edge)
	_add_part(mail, _cached_box_mesh(stage, Vector3(198.0, 138.0, 15.0), 17.5), Vector3(0.0, -1.8, -4.5), m_shell)
	_add_part(mail, _cached_box_mesh(stage, Vector3(190.0, 130.0, 15.0), 15.0), Vector3(0.0, 0.5, 2.0), m_cream)

	# 立体分层上翻信封折盖（实体微凸上盖片 + 折缝暗线 + 亮白折脊，打破单面贴条感）
	_add_part(mail, _cached_box_mesh(stage, Vector3(166.0, 44.0, 4.5), 8.0), Vector3(0.0, 32.0, 9.4), m_flap)
	var top_crease_mesh: ArrayMesh = _cached_box_mesh(stage, Vector3(96.0, 4.6, 3.6), 1.6)
	var top_ridge_mesh: ArrayMesh = _cached_box_mesh(stage, Vector3(94.0, 4.8, 3.4), 1.6)
	var bot_crease_mesh: ArrayMesh = _cached_box_mesh(stage, Vector3(68.0, 3.4, 2.4), 1.2)
	for s_idx in range(2):
		var sx: float = -1.0 if s_idx == 0 else 1.0
		var c_top: MeshInstance3D = _add_part(mail, top_crease_mesh, Vector3(sx * 42.0, 21.0, 10.6), m_crease)
		c_top.rotation.z = sx * 0.50
		var r_top: MeshInstance3D = _add_part(mail, top_ridge_mesh, Vector3(sx * 41.0, 24.0, 12.2), m_cream)
		r_top.rotation.z = sx * 0.50
		var c_bot: MeshInstance3D = _add_part(mail, bot_crease_mesh, Vector3(sx * 54.0, -34.0, 9.8), m_crease)
		c_bot.rotation.z = -sx * 0.45

	# 上下直边精致红蓝航空短条（严格避开圆角与折线，与玩法 4 统一视觉语言）
	var air_mesh: ArrayMesh = _cached_box_mesh(stage, Vector3(16.0, 4.2, 2.4), 1.6)
	for k in range(5):
		var ax: float = (float(k) - 2.0) * 28.0
		var m_top: StandardMaterial3D = m_air_red if k % 2 == 0 else m_air_blue
		var m_bot: StandardMaterial3D = m_air_blue if k % 2 == 0 else m_air_red
		_add_part(mail, air_mesh, Vector3(ax, 58.0, 11.4), m_top)
		_add_part(mail, air_mesh, Vector3(ax, -57.0, 10.6), m_bot)

	# 精致双层立体封蜡爱心：压印圆章底座 + 暖金压边环 + 晶莹立体糖果爱心 + 双高光珠
	var wax_base_c: Color = wax_c.lerp(C_BERRY_DARK, 0.12)
	var m_wax_base: StandardMaterial3D = _dyn_mat(stage, wax_base_c, 0.22, 0.20, "gummy", 0.28)
	var m_wax_heart: StandardMaterial3D = _dyn_mat(stage, wax_c, 0.16, 0.26, "gummy", 0.36)

	var wax_disk: MeshInstance3D = _add_part(mail, _ensure_cyl_mesh(stage), Vector3(0.0, -10.0, 12.4), m_wax_base)
	wax_disk.scale = Vector3(22.0, 5.5, 22.0)
	wax_disk.rotation.x = PI * 0.5
	var wax_ring: MeshInstance3D = _add_part(mail, _ensure_torus_mesh(stage), Vector3(0.0, -10.0, 14.2), m_wax_rim)
	wax_ring.scale = Vector3(40.0, 40.0, 5.0)
	var wax_heart: MeshInstance3D = _add_part(mail, _ensure_heart_mesh(stage), Vector3(0.0, -9.5, 16.7), m_wax_heart)
	wax_heart.scale = Vector3.ONE * 16.5
	_icing_dot(stage, kit, mail, Vector3(-5.0, -4.5, 24.0), Vector3(3.8, 2.4, 1.8), 0.42)
	_icing_dot(stage, kit, mail, Vector3(-1.0, -7.2, 24.2), Vector3(1.8, 1.3, 1.2), 0.35)

	return mail


func _pose_send(stage, _g, _v, t: float, elapsed: float, motion: bool) -> void:
	var kit: Dictionary = stage.kit
	var e: float = elapsed if motion else 2.95
	var slot_2d: Vector2 = Vector2(640.0, 348.0)

	var body_grp: Node3D = kit["body_grp"]
	var body_base_y: float = float(kit.get("body_base_y", -118.56))
	var door: Node3D = kit["door"]
	var flag: Node3D = kit["flag"]
	var topper: Node3D = kit["topper"]
	var send_glow_mat: StandardMaterial3D = kit["send_glow_mat"]
	var mails: Array = kit["mails"]
	var pops: Array = kit["pops"]
	var bushes: Array = kit["bushes"]

	var open_in: float = smoothstep(0.02, 0.42, e)
	var close_out: float = smoothstep(2.14, 2.50, e)
	var door_rot: float = 1.62 * (open_in - close_out)
	door.rotation.x = door_rot
	var show_send_heart: bool = door_rot <= 1.05
	(kit["send_door_heart"] as Node3D).visible = show_send_heart
	(kit["send_door_heart_hl"] as Node3D).visible = show_send_heart
	send_glow_mat.emission_energy_multiplier = 0.26 + 0.56 * (open_in - close_out)

	var starts: Array = [
		Vector2(316.0, 224.0),
		Vector2(964.0, 224.0),
		Vector2(336.0, 396.0),
		Vector2(944.0, 396.0)
	]
	var eat_pulse: float = 0.0
	for i in range(4):
		var t_start: float = 0.24 + float(i) * 0.36
		var dur: float = 0.78
		var m_node: Node3D = mails[i]
		var pop_st: Node3D = pops[i]
		var start_p: Vector2 = starts[i]
		var side_sign: float = -1.0 if i % 2 == 0 else 1.0
		var base_z: float = 76.0 if i < 2 else 104.0

		if e < t_start:
			var appear: float = smoothstep(0.05 + float(i) * 0.06, t_start, e)
			m_node.visible = appear > 0.02
			var wait_bob: float = sin(t * 3.5 + float(i) * 1.3) * 6.0 if motion else 0.0
			m_node.position = stage.pos(start_p.x, start_p.y + wait_bob, base_z)
			m_node.scale = Vector3.ONE * (0.62 * appear)
			m_node.rotation = Vector3(-0.10, side_sign * 0.22, -side_sign * 0.10)
			pop_st.visible = false
			if m_node.visible:
				stage.shadows.append([start_p.x + 10.0, 542.0, 48.0 * appear, 10.0, 0.18 * appear, true, 1])
		elif e <= t_start + dur:
			var u: float = (e - t_start) / dur
			var ease_u: float = smoothstep(0.0, 1.0, u)
			# 外侧舒展滑翔并平切入槽：避开邮筒顶冠金星、青顶、波浪檐、侧旗与底座花丛，绝不遮挡入口
			var mid_y: float = (slot_2d.y - 26.0) if i < 2 else (slot_2d.y - 4.0)
			var mid_p: Vector2 = Vector2(lerpf(start_p.x, slot_2d.x, 0.28), mid_y)
			var cur_2d: Vector2 = _quad_bezier(start_p, mid_p, slot_2d, ease_u)
			var dive: float = smoothstep(0.52, 0.96, u)
			m_node.visible = dive < 0.94
			var m_sc: float = lerpf(0.62, 0.56, ease_u) * (1.0 - dive * 0.66)
			var arc_z: float = base_z + sin(clampf(u / 0.62, 0.0, 1.0) * PI) * 26.0
			var cur_z: float = lerpf(arc_z, 42.0, dive)
			m_node.position = stage.pos(cur_2d.x, cur_2d.y, cur_z)
			m_node.scale = Vector3.ONE * maxf(0.04, m_sc)
			m_node.rotation.x = lerpf(-0.10, 1.24, dive)
			m_node.rotation.y = side_sign * (0.22 + 0.34 * sin(u * PI)) * (1.0 - dive * 0.68)
			m_node.rotation.z = -side_sign * (0.10 + 0.24 * sin(u * PI) - 0.14 * ease_u) * (1.0 - dive * 0.75)
			if m_node.visible:
				stage.shadows.append([cur_2d.x + 10.0, 542.0, 44.0 * m_sc, 9.5, 0.18 * (1.0 - dive), true, 1])
			if u > 0.78:
				var ep_u: float = (u - 0.78) / 0.22
				eat_pulse = maxf(eat_pulse, sin(ep_u * PI))
			pop_st.visible = false
		else:
			m_node.visible = false
			var after_u: float = (e - (t_start + dur)) / 0.46
			if after_u >= 0.0 and after_u < 1.0 and motion:
				pop_st.visible = true
				var px: float = slot_2d.x + side_sign * (56.0 + after_u * 86.0)
				var py: float = slot_2d.y - 30.0 - sin(after_u * PI) * 86.0
				pop_st.position = stage.pos(px, py, 96.0)
				pop_st.scale = Vector3.ONE * (0.48 * (1.0 - after_u * 0.45))
				pop_st.rotation.z = after_u * 4.2
			else:
				pop_st.visible = false

	# 旗杆从工整水平收起（-1.57）在送达后干脆竖直举起（0.0）并欢快轻摇
	var flag_up: float = smoothstep(2.26, 2.60, e)
	var flag_wag: float = sin(t * 12.0) * 0.11 * flag_up if motion else 0.0
	flag.rotation.z = lerpf(-1.57, 0.0, flag_up) + flag_wag

	var win_jump: float = sin(clampf((e - 2.34) / 0.50, 0.0, 1.0) * PI) if (e > 2.34 and motion) else 0.0
	var idle_bob: float = sin(t * 4.2) * 0.025 if (e > 2.75 and motion) else 0.0
	var sq: float = eat_pulse * 0.09
	body_grp.position = Vector3(0.0, body_base_y + win_jump * 28.0, 0.0)
	body_grp.scale = Vector3(1.0 + sq - win_jump * 0.05, 1.0 - sq * 0.65 + win_jump * 0.09 + idle_bob, 1.0 + sq * 0.4)
	body_grp.rotation.z = sin(t * 4.0) * 0.03 * flag_up if motion else 0.0

	topper.rotation.z = t * 1.4 if motion else 0.0
	topper.scale = Vector3.ONE * (0.68 + 0.16 * flag_up)

	for s_idx in range(bushes.size()):
		var bush: Node3D = bushes[s_idx]
		bush.rotation.z = sin(t * 3.6 + float(s_idx) * 1.8) * (0.04 + 0.05 * flag_up) if motion else 0.0

	var bloom: float = clampf((e - 2.30) / 0.72, 0.0, 1.0)
	var celebrate: Array = kit["celebrate"]
	_pose_burst_items(celebrate, stage.pos(640.0, 326.0, 48.0), bloom, t, 232.0, 168.0, motion)

	_mb_ground_shadow(stage, 640.0, 548.0, 148.0 - win_jump * 14.0, 24.0, 1.0 - win_jump * 0.22)


# ==============================================================================
# 2D HUD、4:3 圆角绘本裁剪、凹凸拼图绘制与引导辅助
# ==============================================================================

func _draw_title(h, g, v, pal: Dictionary) -> void:
	var g_idx: int = int(v.group)
	var title: String = ""
	if g_idx >= 0 and g_idx < v.groups.size():
		var grp: Dictionary = v.groups[g_idx]
		title = str(grp.get("name", ""))
	if title == "":
		title = "心愿机关"
	# 双端安全区与上缘呼吸感自适应定位（兼容手机 20:9、平板 16:10 与 4:3，不遮挡状态栏与下方 6 套机关）
	var pill_h: float = 54.0
	var half_h: float = pill_h * 0.5
	var cy: float = 74.0
	var max_w: float = 440.0
	if g != null and g.layout != null:
		var screen_top: float = float(g.layout.bounds.position.y)
		var safe_top: float = float(g.layout.safe.position.y)
		var effective_top: float = maxf(screen_top, safe_top)
		var view_h: float = maxf(720.0, float(g.layout.view.y))
		var top_y_ref: float = float(g.layout.top_y)
		# 上缘留足约视口高 7.2% 呼吸带（手机约 49.5px、平板约 62px），兼顾状态栏与顶部云天留白
		var breath_gap: float = clampf(view_h * 0.072, 48.0, 68.0)
		var desired_cy: float = maxf(effective_top + breath_gap + half_h, top_y_ref + 18.0)
		# 严守 6 套机关顶部安全界（play0 提把最高点 y ≈ 131.5，play3 目标框顶沿已下收至 y ≈ 148.5，胶囊底沿含托影 <= 108.5）
		var stage_cap_cy: float = 76.5
		var safe_floor_cy: float = effective_top + 28.0 + half_h
		cy = maxf(safe_floor_cy, minf(desired_cy, stage_cap_cy))
		var side_span: float = float(g.layout.right_edge) - float(g.layout.left_edge)
		max_w = clampf(side_span - 440.0, 224.0, 440.0)
	var w: float = clampf(float(title.length()) * 42.0 + 132.0, 224.0, max_w)
	var rect: Rect2 = Rect2(640.0 - w * 0.5, cy - half_h, w, pill_h)
	# 柔和暖色浮影 + 厚润圆角底托 + 奶油本体 + 细暖金内描边与顶部釉光
	var sh_pts: PackedVector2Array = _build_rrect_pts(Rect2(rect.position + Vector2(0.0, 8.0), rect.size).grow(2.0), half_h + 2.0, true, true)
	if sh_pts.size() >= 3:
		h.draw_colored_polygon(sh_pts, Color(0.42, 0.24, 0.14, 0.16))
	h.inkbox(Rect2(rect.position + Vector2(0.0, 5.0), rect.size), pal["tone_deep"], 27, Color.TRANSPARENT, 0, true)
	h.inkbox(rect, C_CREAM, 27, pal["tone"], 4, false)
	_draw_rrect_stroke(h, rect.grow(-4.2), maxf(6.0, half_h - 4.2), Color(C_HONEY, 0.42), 1.6)
	var hl_y: float = rect.position.y + 8.0
	var hl_l: float = rect.position.x + 48.0
	var hl_r: float = rect.end.x - 48.0
	if hl_r > hl_l + 8.0:
		h.draw_line(Vector2(hl_l, hl_y), Vector2(hl_r, hl_y), Color(1.0, 1.0, 1.0, 0.62), 3.4, true)
		h.draw_circle(Vector2(hl_l, hl_y), 1.7, Color(1.0, 1.0, 1.0, 0.62), true, -1.0, true)
		h.draw_circle(Vector2(hl_r, hl_y), 1.7, Color(1.0, 1.0, 1.0, 0.62), true, -1.0, true)
	h.draw_circle(Vector2(rect.position.x + 28.0, rect.position.y + 12.5), 3.0, Color(1.0, 1.0, 1.0, 0.74), true, -1.0, true)
	h.emblem(Vector2(rect.position.x + 34.0, cy), 12.0, C_HONEY, "star")
	h.emblem(Vector2(rect.end.x - 34.0, cy), 12.0, pal["accent"], "star")
	h.text_at(title, Vector2(640.0, cy - 1.0), 30, h.INK, 730, w - 104.0)


func _get_illustration(v, idx: int) -> Texture2D:
	if v != null and v.has_method("illustration"):
		var raw: Variant = v.call("illustration", idx)
		if raw is Texture2D:
			return raw as Texture2D
	return null


func _tex_uv_rect(tex: Texture2D, box: Rect2) -> Dictionary:
	# 兼容 AtlasTexture（4:3 绘本图集单格）与普通 Texture2D，内缩 0.5 像素防跨格渗色
	var base_tex: Texture2D = tex
	var full_sz: Vector2 = tex.get_size()
	var reg: Rect2 = Rect2(Vector2.ZERO, full_sz)
	if tex is AtlasTexture:
		var at: AtlasTexture = tex as AtlasTexture
		if at.atlas != null:
			base_tex = at.atlas
			full_sz = base_tex.get_size()
			reg = at.region
	var rw: float = maxf(1.0, reg.size.x)
	var rh: float = maxf(1.0, reg.size.y)
	var fw: float = maxf(1.0, full_sz.x)
	var fh: float = maxf(1.0, full_sz.y)
	var box_ar: float = maxf(0.01, box.size.x) / maxf(0.01, box.size.y)
	var tex_ar: float = rw / rh
	var crop: Rect2 = reg
	if tex_ar > box_ar:
		var sw: float = rh * box_ar
		crop = Rect2(reg.position.x + (rw - sw) * 0.5, reg.position.y, sw, rh)
	else:
		var sh: float = rw / box_ar
		crop = Rect2(reg.position.x, reg.position.y + (rh - sh) * 0.5, rw, sh)
	var inset_x: float = minf(0.6, crop.size.x * 0.015)
	var inset_y: float = minf(0.6, crop.size.y * 0.015)
	return {
		"tex": base_tex,
		"uv_pos": Vector2((crop.position.x + inset_x) / fw, (crop.position.y + inset_y) / fh),
		"uv_sz": Vector2((crop.size.x - inset_x * 2.0) / fw, (crop.size.y - inset_y * 2.0) / fh)
	}


func _build_rrect_pts(box: Rect2, rad: float, round_left: bool = true, round_right: bool = true) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var r: float = clampf(rad, 0.0, minf(box.size.x, box.size.y) * 0.45)
	var x0: float = box.position.x
	var y0: float = box.position.y
	var x1: float = box.end.x
	var y1: float = box.end.y
	var rl: float = r if round_left else 0.0
	var rr: float = r if round_right else 0.0
	var corners: Array = [
		[Vector2(x1 - rr, y0 + rr), rr, -PI * 0.5, 0.0],
		[Vector2(x1 - rr, y1 - rr), rr, 0.0, PI * 0.5],
		[Vector2(x0 + rl, y1 - rl), rl, PI * 0.5, PI],
		[Vector2(x0 + rl, y0 + rl), rl, PI, PI * 1.5]
	]
	for c_raw in corners:
		var c_info: Array = c_raw
		var cp: Vector2 = c_info[0]
		var cr: float = float(c_info[1])
		if cr < 0.8:
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(cp) > 0.04:
				pts.append(cp)
		else:
			var a0: float = float(c_info[2])
			var a1: float = float(c_info[3])
			for k in range(6):
				var ang: float = lerpf(a0, a1, float(k) / 5.0)
				var pt: Vector2 = cp + Vector2(cos(ang) * cr, sin(ang) * cr)
				if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pt) > 0.04:
					pts.append(pt)
	if pts.size() > 1 and pts[pts.size() - 1].distance_squared_to(pts[0]) <= 0.04:
		pts.remove_at(pts.size() - 1)
	return pts


func _draw_convex_tex_poly(h, pts: PackedVector2Array, full_box: Rect2, uv_info: Dictionary, tint: Color) -> void:
	if pts.size() < 3 or tint.a <= 0.005:
		return
	var base_tex: Texture2D = uv_info["tex"]
	var uv_pos: Vector2 = uv_info["uv_pos"]
	var uv_sz: Vector2 = uv_info["uv_sz"]
	var inv_w: float = 1.0 / maxf(1.0, full_box.size.x)
	var inv_h: float = 1.0 / maxf(1.0, full_box.size.y)
	var uvs: PackedVector2Array = PackedVector2Array()
	uvs.resize(pts.size())
	for i in range(pts.size()):
		var pt: Vector2 = pts[i]
		var u: float = clampf((pt.x - full_box.position.x) * inv_w, 0.0, 1.0)
		var vv: float = clampf((pt.y - full_box.position.y) * inv_h, 0.0, 1.0)
		uvs[i] = uv_pos + Vector2(u * uv_sz.x, vv * uv_sz.y)
	h.draw_polygon(pts, PackedColorArray([tint]), uvs, base_tex)


func _draw_tex_rrect(h, tex: Texture2D, box: Rect2, rad: float, tint: Color) -> void:
	if tex == null or tint.a <= 0.005:
		return
	var pts: PackedVector2Array = _build_rrect_pts(box, rad, true, true)
	var uv_info: Dictionary = _tex_uv_rect(tex, box)
	_draw_convex_tex_poly(h, pts, box, uv_info, tint)


func _draw_rrect_stroke(h, box: Rect2, rad: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = _build_rrect_pts(box, rad, true, true)
	if pts.size() < 3:
		return
	pts.append(pts[0])
	h.draw_polyline(pts, col, width, true)


func _draw_jigsaw_piece_tex(h, tex: Texture2D, full_box: Rect2, seam_x: float, tab_y: float, is_left: bool, sc: float, tint: Color, use_illus: bool) -> void:
	# 纯凸多边形分片绘制标准凹凸咬合拼图（左凸舌 + 右凹槽），零凹多边形三角化风险
	if tex == null or tint.a <= 0.005:
		return
	if not use_illus:
		if is_left:
			_draw_icon_hslice(h, tex, full_box, 0.0, 0.55, tint.a)
		else:
			_draw_icon_hslice(h, tex, full_box, 0.55, 1.0, tint.a)
		return
	var uv_info: Dictionary = _tex_uv_rect(tex, full_box)
	var rad: float = 8.5 * sc
	var tab_r: float = PUZZLE_TAB_R * sc
	var tab_cx: float = seam_x + PUZZLE_TAB_CX_OFF * sc
	var neck_h: float = PUZZLE_TAB_NECK_HALF * sc
	var y0: float = full_box.position.y
	var y1: float = full_box.end.y
	var x0: float = full_box.position.x
	var x1: float = full_box.end.x

	if is_left:
		# 左片：左圆角右直切主体 + 凸颈矩形（止于圆弧交点 x_join）+ 凸圆舌（全部严格凸多边形）
		var main_r: Rect2 = Rect2(x0, y0, maxf(2.0, seam_x - x0), y1 - y0)
		_draw_convex_tex_poly(h, _build_rrect_pts(main_r, rad, true, false), full_box, uv_info, tint)
		var x_join: float = tab_cx - sqrt(maxf(0.0, tab_r * tab_r - neck_h * neck_h))
		var neck_pts: PackedVector2Array = PackedVector2Array([
			Vector2(seam_x - 0.5, tab_y - neck_h),
			Vector2(x_join + 0.5, tab_y - neck_h),
			Vector2(x_join + 0.5, tab_y + neck_h),
			Vector2(seam_x - 0.5, tab_y + neck_h)
		])
		_draw_convex_tex_poly(h, neck_pts, full_box, uv_info, tint)
		var knob_pts: PackedVector2Array = PackedVector2Array()
		for k in range(24):
			var ang: float = TAU * float(k) / 24.0
			knob_pts.append(Vector2(tab_cx + cos(ang) * tab_r, tab_y + sin(ang) * tab_r))
		_draw_convex_tex_poly(h, knob_pts, full_box, uv_info, tint)
	else:
		# 右片：顶部带右圆角矩形 + 底部带右圆角矩形 + 凹槽右侧条带 + 凹槽上下弧肩，与左片 100% 严密互补零缺口
		var band_top: float = maxf(y0 + 1.0, tab_y - tab_r)
		var band_bot: float = minf(y1 - 1.0, tab_y + tab_r)
		var top_r: Rect2 = Rect2(seam_x, y0, maxf(2.0, x1 - seam_x), maxf(2.0, band_top - y0))
		_draw_convex_tex_poly(h, _build_rrect_pts(top_r, minf(rad, top_r.size.y * 0.4), false, true), full_box, uv_info, tint)
		var bot_r: Rect2 = Rect2(seam_x, band_bot, maxf(2.0, x1 - seam_x), maxf(2.0, y1 - band_bot))
		_draw_convex_tex_poly(h, _build_rrect_pts(bot_r, minf(rad, bot_r.size.y * 0.4), false, true), full_box, uv_info, tint)
		# 右侧圆弧外条带（x_right .. x1）
		var slices: int = 16
		for s in range(slices):
			var ya: float = lerpf(band_top, band_bot, float(s) / float(slices))
			var yb: float = lerpf(band_top, band_bot, float(s + 1) / float(slices))
			var dya: float = clampf((ya - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
			var dyb: float = clampf((yb - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
			var xra: float = maxf(seam_x, tab_cx + sqrt(maxf(0.0, 1.0 - dya * dya)) * tab_r)
			var xrb: float = maxf(seam_x, tab_cx + sqrt(maxf(0.0, 1.0 - dyb * dyb)) * tab_r)
			var quad_pts: PackedVector2Array = PackedVector2Array([
				Vector2(xra, ya - 0.35),
				Vector2(x1, ya - 0.35),
				Vector2(x1, yb + 0.35),
				Vector2(xrb, yb + 0.35)
			])
			_draw_convex_tex_poly(h, quad_pts, full_box, uv_info, tint)
		# 上下两片锁孔弯肩（seam_x .. x_left，紧扣凸舌颈部上下弧面）
		var lip_slices: int = 6
		for lip_i in range(2):
			var ly0: float = band_top if lip_i == 0 else (tab_y + neck_h)
			var ly1: float = (tab_y - neck_h) if lip_i == 0 else band_bot
			if ly1 <= ly0 + 0.3:
				continue
			for s in range(lip_slices):
				var ya: float = lerpf(ly0, ly1, float(s) / float(lip_slices))
				var yb: float = lerpf(ly0, ly1, float(s + 1) / float(lip_slices))
				var dya: float = clampf((ya - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
				var dyb: float = clampf((yb - tab_y) / maxf(0.5, tab_r), -1.0, 1.0)
				var xla: float = tab_cx - sqrt(maxf(0.0, 1.0 - dya * dya)) * tab_r
				var xlb: float = tab_cx - sqrt(maxf(0.0, 1.0 - dyb * dyb)) * tab_r
				if maxf(xla, xlb) > seam_x + 0.2:
					var lip_pts: PackedVector2Array = PackedVector2Array([
						Vector2(seam_x, ya - 0.3),
						Vector2(maxf(seam_x + 0.2, xla), ya - 0.3),
						Vector2(maxf(seam_x + 0.2, xlb), yb + 0.3),
						Vector2(seam_x, yb + 0.3)
					])
					_draw_convex_tex_poly(h, lip_pts, full_box, uv_info, tint)


func _draw_jigsaw_seam_line(h, seam_x: float, y0: float, y1: float, tab_y: float, sc: float, col: Color, width: float) -> void:
	# 沿标准蘑菇头凹凸拼图切缝绘出顺滑单线轮廓，让孩子一眼读出凹凸咬合形状
	var tab_r: float = PUZZLE_TAB_R * sc
	var tab_cx: float = seam_x + PUZZLE_TAB_CX_OFF * sc
	var neck_h: float = PUZZLE_TAB_NECK_HALF * sc
	var a_join: float = asin(clampf(neck_h / maxf(1.0, tab_r), 0.1, 0.92))
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(seam_x, y0))
	pts.append(Vector2(seam_x, tab_y - neck_h))
	var arc_steps: int = 20
	for k in range(arc_steps + 1):
		var ang: float = lerpf(-PI + a_join, PI - a_join, float(k) / float(arc_steps))
		pts.append(Vector2(tab_cx + cos(ang) * tab_r, tab_y + sin(ang) * tab_r))
	pts.append(Vector2(seam_x, tab_y + neck_h))
	pts.append(Vector2(seam_x, y1))
	h.draw_polyline(pts, col, width, true)


func _cover_src_rect(tex: Texture2D, box: Rect2) -> Rect2:
	var sz: Vector2 = tex.get_size()
	var tw: float = maxf(1.0, sz.x)
	var th: float = maxf(1.0, sz.y)
	var box_ar: float = maxf(0.01, box.size.x) / maxf(0.01, box.size.y)
	var tex_ar: float = tw / th
	if tex_ar > box_ar:
		var sw: float = th * box_ar
		return Rect2((tw - sw) * 0.5, 0.0, sw, th)
	var sh: float = tw / box_ar
	return Rect2(0.0, (th - sh) * 0.5, tw, sh)


func _draw_cover_hslice(h, tex: Texture2D, box: Rect2, u0: float, u1: float, alpha: float) -> void:
	var a0: float = clampf(u0, 0.0, 1.0)
	var a1: float = clampf(u1, 0.0, 1.0)
	if tex == null or a1 <= a0 + 0.004 or alpha <= 0.005:
		return
	var base_src: Rect2 = _cover_src_rect(tex, box)
	var dst: Rect2 = Rect2(box.position.x + box.size.x * a0, box.position.y, box.size.x * (a1 - a0), box.size.y)
	var src: Rect2 = Rect2(base_src.position.x + base_src.size.x * a0, base_src.position.y, base_src.size.x * (a1 - a0), base_src.size.y)
	h.draw_texture_rect_region(tex, dst, src, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))


func _draw_icon_fit(h, tex: Texture2D, box: Rect2, alpha: float) -> void:
	if tex == null or alpha <= 0.005:
		return
	var sz: Vector2 = tex.get_size()
	var tw: float = maxf(1.0, sz.x)
	var th: float = maxf(1.0, sz.y)
	var sc: float = minf(box.size.x / tw, box.size.y / th)
	var w: float = tw * sc
	var hh: float = th * sc
	var c: Vector2 = box.get_center()
	var dst: Rect2 = Rect2(c.x - w * 0.5, c.y - hh * 0.5, w, hh)
	h.draw_texture_rect(tex, dst, false, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))


func _draw_icon_hslice(h, tex: Texture2D, box: Rect2, u0: float, u1: float, alpha: float) -> void:
	var a0: float = clampf(u0, 0.0, 1.0)
	var a1: float = clampf(u1, 0.0, 1.0)
	if tex == null or a1 <= a0 + 0.004 or alpha <= 0.005:
		return
	var sz: Vector2 = tex.get_size()
	var tw: float = maxf(1.0, sz.x)
	var th: float = maxf(1.0, sz.y)
	var sc: float = minf(box.size.x / tw, box.size.y / th)
	var w: float = tw * sc
	var hh: float = th * sc
	var c: Vector2 = box.get_center()
	var left: float = c.x - w * 0.5
	var top: float = c.y - hh * 0.5
	var dst: Rect2 = Rect2(left + w * a0, top, w * (a1 - a0), hh)
	var src: Rect2 = Rect2(tw * a0, 0.0, tw * (a1 - a0), th)
	h.draw_texture_rect_region(tex, dst, src, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))


func _draw_ellipse_arc(h, center: Vector2, rx: float, ry: float, a0: float, a1: float, col: Color, width: float, segs: int = 24) -> void:
	var n: int = maxi(6, segs)
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(n + 1):
		var a: float = lerpf(a0, a1, float(i) / float(n))
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	h.draw_polyline(pts, col, width, true)


func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var inv: float = 1.0 - u
	return p0 * (inv * inv) + p1 * (2.0 * inv * u) + p2 * (u * u)


func _draw_contrast_bead(h, pt: Vector2, rad: float, alpha: float) -> void:
	# 统一高对比引导珠：暖褐软影 + 深可可居中描边 + 奶油细环 + 蜜金珠芯 + 晶莹高光，亮草地与亮木板均清晰可辨
	var a: float = clampf(alpha, 0.0, 1.0)
	if a <= 0.01 or rad <= 0.5:
		return
	h.draw_circle(pt + Vector2(0.8, 2.0), rad + 2.4, Color(0.24, 0.12, 0.06, 0.30 * a), true, -1.0, true)
	h.draw_circle(pt, rad + 2.2, Color(C_SLOT_DARK, 0.86 * a), true, -1.0, true)
	h.draw_circle(pt, rad + 0.6, Color(C_CREAM, 0.95 * a), true, -1.0, true)
	h.draw_circle(pt, rad * 0.82, Color(C_HONEY, 0.98 * a), true, -1.0, true)
	h.draw_circle(pt + Vector2(-rad * 0.25, -rad * 0.26), rad * 0.30, Color(1.0, 1.0, 1.0, 0.92 * a), true, -1.0, true)


func _draw_solid_guide_arrow(h, tip: Vector2, dir: Vector2, length: float, half_w: float, alpha: float) -> void:
	# 统一高对比实心引导箭头：深可可圆润外框 + 奶油细内沿 + 饱和蜜金实心体，杜绝亮草地褪色发白
	var a: float = clampf(alpha, 0.0, 1.0)
	if a <= 0.01 or dir.length_squared() <= 0.0001:
		return
	var d: Vector2 = dir.normalized()
	var perp: Vector2 = Vector2(-d.y, d.x)
	var w1: Vector2 = tip - d * length + perp * half_w
	var w2: Vector2 = tip - d * length - perp * half_w
	var back_mid: Vector2 = tip - d * (length * 0.68)
	var sh_off: Vector2 = Vector2(0.9, 2.1)
	var sh_pts: PackedVector2Array = PackedVector2Array([
		w1 + sh_off, tip + sh_off, w2 + sh_off, back_mid + sh_off
	])
	var fill_pts: PackedVector2Array = PackedVector2Array([w1, tip, w2, back_mid])
	var rim_loop: Array = [w1, tip, w2, back_mid, w1]
	h.draw_colored_polygon(sh_pts, Color(0.24, 0.12, 0.06, 0.32 * a))
	h.line(rim_loop, Color(C_SLOT_DARK, 0.88 * a), 5.6)
	h.line(rim_loop, Color(C_CREAM, 0.94 * a), 2.2)
	h.draw_colored_polygon(fill_pts, Color(C_HONEY, 0.98 * a))
	h.line([w1.lerp(tip, 0.26), tip.lerp(back_mid, 0.24)], Color(1.0, 1.0, 0.96, 0.86 * a), 1.8)


func _draw_guide_arc(h, p0: Vector2, p1: Vector2, lift: float, _col: Color, width: float, phase: float, motion: bool = true, with_arrow: bool = true) -> void:
	var mid: Vector2 = (p0 + p1) * 0.5 + Vector2(0.0, -lift)
	var steps: int = 7
	for i in range(steps):
		var u: float = lerpf(0.08, 0.78, float(i) / float(steps - 1))
		var pt: Vector2 = _quad_bezier(p0, mid, p1, u)
		var pulse01: float = (cos(phase * 4.0 - float(i) * 0.65) + 1.0) * 0.5 if motion else 0.85
		var wave: float = 0.84 + 0.16 * pulse01
		var rad: float = lerpf(width * 0.80, width * 1.05, float(i) / float(steps - 1))
		_draw_contrast_bead(h, pt, rad, wave)
	if with_arrow:
		var tip: Vector2 = _quad_bezier(p0, mid, p1, 0.98)
		var prev: Vector2 = _quad_bezier(p0, mid, p1, 0.83)
		var d: Vector2 = tip - prev
		if d.length_squared() > 0.01:
			_draw_solid_guide_arrow(h, tip, d.normalized(), 16.0, 10.8, 0.98)
	var cu: float = lerpf(0.08, 0.82, fmod(phase * 0.55 + 0.36, 1.0)) if motion else 0.46
	var cp: Vector2 = _quad_bezier(p0, mid, p1, cu)
	h.draw_circle(cp, 10.5, Color(C_SLOT_DARK, 0.26), true, -1.0, true)
	h.sparkle(cp, 10.5, Color(C_PAPER, 0.96))


func _draw_pickup_halo(h, center: Vector2, radius: float, col: Color, phase: float, motion: bool) -> void:
	var pulse: float = (sin(phase * 3.2) + 1.0) * 0.5 if motion else 0.72
	var r: float = radius + (4.5 * pulse if motion else 1.5)
	var a: float = (0.54 + 0.36 * pulse) * col.a
	h.draw_arc(center, r, 0.0, TAU, 40, Color(C_CARAMEL, 0.46 * a), 8.0, true)
	h.draw_arc(center, r, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.92 * a), 4.2, true)


func _draw_rounded_halo(h, rect: Rect2, corner_r: float, col: Color, phase: float, motion: bool) -> void:
	var pulse: float = (sin(phase * 3.2) + 1.0) * 0.5 if motion else 0.72
	var pad: float = 4.0 * pulse if motion else 1.5
	var r_box: Rect2 = rect.grow(pad)
	var cr: float = clampf(corner_r + pad * 0.5, 4.0, minf(r_box.size.x, r_box.size.y) * 0.45)
	var a: float = (0.54 + 0.36 * pulse) * col.a
	var x0: float = r_box.position.x
	var y0: float = r_box.position.y
	var x1: float = r_box.end.x
	var y1: float = r_box.end.y
	for pass_i in range(2):
		var c: Color = Color(C_CARAMEL, 0.46 * a) if pass_i == 0 else Color(col.r, col.g, col.b, 0.92 * a)
		var lw: float = 8.0 if pass_i == 0 else 4.2
		h.draw_line(Vector2(x0 + cr, y0), Vector2(x1 - cr, y0), c, lw, true)
		h.draw_line(Vector2(x0 + cr, y1), Vector2(x1 - cr, y1), c, lw, true)
		h.draw_line(Vector2(x0, y0 + cr), Vector2(x0, y1 - cr), c, lw, true)
		h.draw_line(Vector2(x1, y0 + cr), Vector2(x1, y1 - cr), c, lw, true)
		h.draw_arc(Vector2(x0 + cr, y0 + cr), cr, PI, PI * 1.5, 10, c, lw, true)
		h.draw_arc(Vector2(x1 - cr, y0 + cr), cr, PI * 1.5, TAU, 10, c, lw, true)
		h.draw_arc(Vector2(x1 - cr, y1 - cr), cr, 0.0, PI * 0.5, 10, c, lw, true)
		h.draw_arc(Vector2(x0 + cr, y1 - cr), cr, PI * 0.5, PI, 10, c, lw, true)


func _draw_chevron_arrow(h, center: Vector2, size: float, col: Color, line_w: float) -> void:
	var pts: Array = [
		Vector2(center.x - size * 0.65, center.y - size),
		Vector2(center.x + size * 0.55, center.y),
		Vector2(center.x - size * 0.65, center.y + size)
	]
	h.line(pts, Color(C_CARAMEL, 0.42 * col.a), line_w + 3.2)
	h.line(pts, col, line_w)


func _draw_win_burst(h, center: Vector2, radius: float, prog: float, pal: Dictionary) -> void:
	var p: float = clampf(prog, 0.0, 1.0)
	var fade: float = sin(p * PI) if p > 0.0 else 0.75
	if fade <= 0.05:
		fade = 0.65
	var ring_r: float = radius * (0.72 + 0.38 * p)
	h.draw_arc(center, ring_r, 0.0, TAU, 44, Color(C_HONEY, 0.55 * fade), 5.0, true)
	for i in range(6):
		var a: float = float(i) * TAU / 6.0 + p * 0.5
		var sp: Vector2 = center + Vector2(cos(a), sin(a)) * (radius * (0.78 + 0.32 * p))
		var sc_col: Color = C_HONEY if i % 2 == 0 else pal["accent"]
		h.sparkle(sp, 9.0 + 7.0 * fade, Color(sc_col.r, sc_col.g, sc_col.b, 0.9 * fade))
