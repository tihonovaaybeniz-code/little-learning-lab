extends RefCounted
## 故事玩具人物与小动物头部立体微浮雕五官生成器。
## 仅对显式标注 "face" 的 oval 节点挂载 1 个共享 ArrayMesh + 1 个轻量 StandardMaterial3D（每头仅 1 次 draw call）。
## 所有面饰采用纯 3D 球面贴合几何与顶点色合批，不依赖外部贴图/文字，不改变原节点体积与碰撞热区。

const FACE_EYES: String = "eyes"
const FACE_SMILE: String = "smile"
const FACE_MUZZLE: String = "muzzle"
const FACE_SLEEP: String = "sleep"
const FACE_BEAK: String = "beak"

const VALID_FACES: Dictionary = {
	FACE_EYES: true,
	FACE_SMILE: true,
	FACE_MUZZLE: true,
	FACE_SLEEP: true,
	FACE_BEAK: true
}

# 有界缓存上限：5 种表情 × 3 档宽高比桶 = 15 个轻量 ArrayMesh，固定常驻复用。
const MAX_MESH_CACHE_KEYS: int = 16
const CACHE_MESH_PREFIX: String = "_sface_m1_"
const CACHE_MAT_KEY: String = "_sface_mat_v1"

# 温润绘本玩具五官色板（所有通道严格收束在 [0, 1]，深棕眼睛避免死黑，远近清晰协调）。
const C_EYE_CORE: Color = Color("#391f15")
const C_EYE_LOWER: Color = Color("#613825")
const C_HIGHLIGHT_CORE: Color = Color("#fffdf8")
const C_HIGHLIGHT_RIM: Color = Color("#efe7da")
const C_CHEEK_CORE: Color = Color("#f58391")
const C_CHEEK_RIM: Color = Color("#e26a7a")
const C_SMILE_CORE: Color = Color("#873a34")
const C_SMILE_RIM: Color = Color("#682924")
const C_SLEEP_EYE_CORE: Color = Color("#45271d")
const C_SLEEP_EYE_RIM: Color = Color("#5d3728")
const C_SLEEP_SMILE_CORE: Color = Color("#89413a")
const C_SLEEP_SMILE_RIM: Color = Color("#6c2f29")
const C_MUZZLE_CORE: Color = Color("#fff3df")
const C_MUZZLE_RIM: Color = Color("#e8d2b5")
const C_NOSE_CORE: Color = Color("#522c21")
const C_NOSE_TOP: Color = Color("#6f4133")
const C_NOSE_RIM: Color = Color("#3d1f16")
const C_MUZZLE_SMILE_CORE: Color = Color("#5e3429")
const C_MUZZLE_SMILE_RIM: Color = Color("#46231a")
const C_BEAK_TOP_CORE: Color = Color("#ffd83d")
const C_BEAK_TOP_RIM: Color = Color("#e38f17")
const C_BEAK_BOT_CORE: Color = Color("#f4a120")
const C_BEAK_BOT_RIM: Color = Color("#d47514")


## 轻量网格构建缓冲，确保 PackedArray 原地追加而不触发字典取值的写时拷贝分离。
class _FaceBuf extends RefCounted:
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	func push_vert(p: Vector3, n: Vector3, c: Color) -> void:
		pts.append(p)
		nrms.append(n)
		cols.append(c)

	func push_tri(a: int, b: int, c: int) -> void:
		idx.append(a)
		idx.append(b)
		idx.append(c)

	func to_array_mesh() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		if not pts.is_empty() and not idx.is_empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return am


## 严格校验 JSON 中的 "face" 字段；仅接受 5 个约定值，缺失或非法一律返回空串，禁止自动猜测补脸。
static func parse_face_kind(raw: Variant) -> String:
	if not (raw is String):
		return ""
	var s: String = (raw as String).strip_edges()
	if VALID_FACES.has(s):
		return s
	return ""


## 为已建好的 oval 头部 MeshInstance3D 挂载立体五官子节点（随父球显隐/位移/旋转/缩放）。
static func attach_face(stage: Object, head_mi: MeshInstance3D, face_kind: String, dims: Vector3) -> MeshInstance3D:
	var kind: String = parse_face_kind(face_kind)
	if kind == "" or head_mi == null or not is_instance_valid(head_mi):
		return null
	var bucket: Dictionary = _resolve_aspect_bucket(dims)
	var mesh: ArrayMesh = _get_or_build_mesh(stage, kind, bucket)
	var mat: StandardMaterial3D = _get_or_build_material(stage)
	var face_mi: MeshInstance3D = MeshInstance3D.new()
	face_mi.name = "story_face_" + kind
	face_mi.mesh = mesh
	face_mi.material_override = mat
	# 关闭阴影投射，杜绝微浮雕在球面产生阴影穿模、自影粉刺及额外阴影通道开销。
	face_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_mi.add_child(face_mi)
	return face_mi


static func _resolve_aspect_bucket(dims: Vector3) -> Dictionary:
	# 按头部横纵比 rx/ry 归入 3 档，使椭圆头上的圆眼、高光与小鼻依然圆润不拉扁。
	var rx: float = maxf(dims.x, 1.0)
	var ry: float = maxf(dims.y, 1.0)
	var ratio: float = rx / ry
	if ratio > 1.18:
		return {"tag": "w", "kx": 1.28, "pos_kx": 1.10}
	if ratio < 0.85:
		return {"tag": "t", "kx": 0.80, "pos_kx": 0.92}
	return {"tag": "s", "kx": 1.0, "pos_kx": 1.0}


static func _has_toys_dict(stage: Object, field_name: String) -> bool:
	if stage == null:
		return false
	var toys_raw: Variant = stage.get("toys")
	if not (toys_raw is Object):
		return false
	return (toys_raw as Object).get(field_name) is Dictionary


static func _get_toys_dict(stage: Object, field_name: String) -> Dictionary:
	if stage == null:
		return {}
	var toys_raw: Variant = stage.get("toys")
	if not (toys_raw is Object):
		return {}
	var dict_raw: Variant = (toys_raw as Object).get(field_name)
	if dict_raw is Dictionary:
		return dict_raw as Dictionary
	return {}


static func _get_or_build_material(stage: Object) -> StandardMaterial3D:
	var has_cache: bool = _has_toys_dict(stage, "materials")
	var mat_cache: Dictionary = _get_toys_dict(stage, "materials") if has_cache else {}
	if has_cache and mat_cache.has(CACHE_MAT_KEY):
		var cached: Variant = mat_cache[CACHE_MAT_KEY]
		if cached is StandardMaterial3D:
			return cached as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	# 柔和半哑光质感：接收舞台三点暖光与氛围色温，既不过曝泛白也不发闷。
	mat.roughness = 0.36
	mat.metallic = 0.0
	mat.metallic_specular = 0.42
	# 允许负缩放镜像头部正常渲染，避免翻转节点导致五官被背面剔除。
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if has_cache:
		mat_cache[CACHE_MAT_KEY] = mat
	return mat


static func _get_or_build_mesh(stage: Object, kind: String, bucket: Dictionary) -> ArrayMesh:
	var key: String = CACHE_MESH_PREFIX + kind + "_" + str(bucket["tag"])
	var has_cache: bool = _has_toys_dict(stage, "meshes")
	var mesh_cache: Dictionary = _get_toys_dict(stage, "meshes") if has_cache else {}
	if has_cache and mesh_cache.has(key):
		var cached: Variant = mesh_cache[key]
		if cached is ArrayMesh:
			return cached as ArrayMesh
	var mesh: ArrayMesh = _build_face_mesh(kind, float(bucket["kx"]), float(bucket["pos_kx"]))
	if has_cache:
		# 有界缓存保护：统计已有面饰缓存条数，防止异常键无限增长。
		var count: int = 0
		for k_raw in mesh_cache:
			if str(k_raw).begins_with(CACHE_MESH_PREFIX):
				count += 1
		if count < MAX_MESH_CACHE_KEYS:
			mesh_cache[key] = mesh
	return mesh


static func _build_face_mesh(kind: String, kx: float, pos_kx: float) -> ArrayMesh:
	var buf: _FaceBuf = _FaceBuf.new()
	var inv_kx: float = 1.0 / kx
	var inv_pos_kx: float = 1.0 / pos_kx

	match kind:
		FACE_EYES:
			_add_bright_eyes(buf, 0.35 * inv_pos_kx, 0.11, 0.140 * inv_kx, 0.154, inv_kx)
			_add_cheeks(buf, 0.50 * inv_pos_kx, -0.14, 0.136 * inv_kx, 0.082)
		FACE_SMILE:
			_add_bright_eyes(buf, 0.33 * inv_pos_kx, 0.12, 0.138 * inv_kx, 0.152, inv_kx)
			_add_cheeks(buf, 0.49 * inv_pos_kx, -0.13, 0.136 * inv_kx, 0.082)
			var smile_pts: Array[Vector2] = _sample_quad_bezier(
				Vector2(-0.21 * inv_pos_kx, -0.19),
				Vector2(0.0, -0.41),
				Vector2(0.21 * inv_pos_kx, -0.19),
				8
			)
			_append_sphere_tube(buf, smile_pts, 0.042, 0.042, -0.018, kx, C_SMILE_CORE, C_SMILE_RIM, {})
		FACE_MUZZLE:
			_add_bright_eyes(buf, 0.34 * inv_pos_kx, 0.18, 0.134 * inv_kx, 0.148, inv_kx)
			_add_cheeks(buf, 0.53 * inv_pos_kx, -0.09, 0.122 * inv_kx, 0.076)
			# 浅色立体圆润口鼻枕垫，并保留其解析表面参数供小鼻与 ω 微笑精确贴合。
			var muzzle_rx: float = 0.35 * inv_pos_kx
			var muzzle_ry: float = 0.26
			var muzzle_host: Dictionary = _make_dome_host(
				0.0, -0.18, muzzle_rx, muzzle_ry, 0.115, -0.018,
				PackedFloat32Array([0.0, 0.44, 0.78, 0.96, 1.0]),
				PackedFloat32Array([1.0, 0.92, 0.68, 0.30, 0.0])
			)
			_append_sphere_dome(buf, muzzle_host, 16, C_MUZZLE_CORE, C_MUZZLE_RIM, C_MUZZLE_CORE, C_MUZZLE_RIM, {})
			# 贴合口鼻部上缘的圆润巧克力小鼻。
			var nose_host: Dictionary = _make_dome_host(
				0.0, -0.075, 0.105 * inv_kx, 0.072, 0.062, -0.020,
				PackedFloat32Array([0.0, 0.45, 0.80, 0.96, 1.0]),
				PackedFloat32Array([1.0, 0.90, 0.64, 0.28, 0.0])
			)
			_append_sphere_dome(buf, nose_host, 12, C_NOSE_CORE, C_NOSE_RIM, C_NOSE_TOP, C_NOSE_RIM, muzzle_host)
			# 口鼻部中心短人中与连续 ω 可爱动物微笑（与口鼻曲面严格贴合，零穿模零闪烁）。
			var stem_pts: Array[Vector2] = [
				Vector2(0.0, -0.105),
				Vector2(0.0, -0.148),
				Vector2(0.0, -0.186)
			]
			_append_sphere_tube(buf, stem_pts, 0.030, 0.034, -0.016, kx, C_MUZZLE_SMILE_CORE, C_MUZZLE_SMILE_RIM, muzzle_host)
			var w_left: Array[Vector2] = _sample_quad_bezier(
				Vector2(-0.210 * inv_pos_kx, -0.220),
				Vector2(-0.115 * inv_pos_kx, -0.345),
				Vector2(0.0, -0.212),
				6
			)
			var w_right: Array[Vector2] = _sample_quad_bezier(
				Vector2(0.0, -0.212),
				Vector2(0.115 * inv_pos_kx, -0.345),
				Vector2(0.210 * inv_pos_kx, -0.220),
				6
			)
			var w_pts: Array[Vector2] = []
			for p_l in w_left:
				w_pts.append(p_l)
			for wi in range(1, w_right.size()):
				w_pts.append(w_right[wi])
			_append_sphere_tube(buf, w_pts, 0.033, 0.038, -0.016, kx, C_MUZZLE_SMILE_CORE, C_MUZZLE_SMILE_RIM, muzzle_host)
		FACE_SLEEP:
			# 恬静闭合弧眼（柔和微垂闭眼曲线，呈现安睡神态）。
			var l_eye: Array[Vector2] = _sample_quad_bezier(
				Vector2(-0.485 * inv_pos_kx, 0.130),
				Vector2(-0.340 * inv_pos_kx, -0.005),
				Vector2(-0.195 * inv_pos_kx, 0.120),
				7
			)
			var r_eye: Array[Vector2] = _sample_quad_bezier(
				Vector2(0.195 * inv_pos_kx, 0.120),
				Vector2(0.340 * inv_pos_kx, -0.005),
				Vector2(0.485 * inv_pos_kx, 0.130),
				7
			)
			_append_sphere_tube(buf, l_eye, 0.042, 0.044, -0.018, kx, C_SLEEP_EYE_CORE, C_SLEEP_EYE_RIM, {})
			_append_sphere_tube(buf, r_eye, 0.042, 0.044, -0.018, kx, C_SLEEP_EYE_CORE, C_SLEEP_EYE_RIM, {})
			_add_cheeks(buf, 0.49 * inv_pos_kx, -0.12, 0.145 * inv_kx, 0.086)
			var sleep_smile: Array[Vector2] = _sample_quad_bezier(
				Vector2(-0.165 * inv_pos_kx, -0.210),
				Vector2(0.0, -0.340),
				Vector2(0.165 * inv_pos_kx, -0.210),
				7
			)
			_append_sphere_tube(buf, sleep_smile, 0.037, 0.040, -0.018, kx, C_SLEEP_SMILE_CORE, C_SLEEP_SMILE_RIM, {})
		FACE_BEAK:
			_add_bright_eyes(buf, 0.37 * inv_pos_kx, 0.13, 0.134 * inv_kx, 0.144, inv_kx)
			_add_cheeks(buf, 0.52 * inv_pos_kx, -0.12, 0.130 * inv_kx, 0.078)
			# 小小扁圆明黄立体鸟喙：饱满明黄上喙 + 暖橘金下喙，自然形成可爱微笑喙缝。
			var upper_beak: Dictionary = _make_dome_host(
				0.0, -0.065, 0.195 * inv_pos_kx, 0.092, 0.210, -0.020,
				PackedFloat32Array([0.0, 0.38, 0.72, 0.94, 1.0]),
				PackedFloat32Array([1.0, 0.88, 0.58, 0.24, 0.0])
			)
			_append_sphere_dome(buf, upper_beak, 14, C_BEAK_TOP_CORE, C_BEAK_TOP_RIM, C_BEAK_TOP_CORE, C_BEAK_TOP_RIM, {})
			var lower_beak: Dictionary = _make_dome_host(
				0.0, -0.140, 0.138 * inv_pos_kx, 0.062, 0.148, -0.020,
				PackedFloat32Array([0.0, 0.45, 0.82, 1.0]),
				PackedFloat32Array([1.0, 0.84, 0.44, 0.0])
			)
			_append_sphere_dome(buf, lower_beak, 12, C_BEAK_BOT_CORE, C_BEAK_BOT_RIM, C_BEAK_BOT_CORE, C_BEAK_BOT_RIM, {})

	return buf.to_array_mesh()


static func _add_bright_eyes(buf: _FaceBuf, cx: float, cy: float, rx: float, ry: float, inv_kx: float) -> void:
	# 双眼深棕圆润拱面（下半弧带温润栗棕微光避免死黑），左上角各嵌 1 颗清晰纯白眼神光珠。
	var eye_rhos: PackedFloat32Array = PackedFloat32Array([0.0, 0.42, 0.76, 0.96, 1.0])
	var eye_hs: PackedFloat32Array = PackedFloat32Array([1.0, 0.91, 0.68, 0.30, 0.0])
	var hl_rhos: PackedFloat32Array = PackedFloat32Array([0.0, 0.50, 0.88, 1.0])
	var hl_hs: PackedFloat32Array = PackedFloat32Array([1.0, 0.86, 0.48, 0.0])
	var hl_r: float = 0.056
	for side_i in [-1, 1]:
		var ex: float = cx * float(side_i)
		var eye_host: Dictionary = _make_dome_host(ex, cy, rx, ry, 0.068, -0.018, eye_rhos, eye_hs)
		_append_sphere_dome(buf, eye_host, 14, C_EYE_CORE, C_EYE_CORE, C_EYE_CORE, C_EYE_LOWER, {})
		# 在眼球自身切向坐标系内定位左上眼神光，保证左右眼高光比例一致且精确贴合眼球穹顶。
		var eye_n0: Vector3 = eye_host["n0"]
		var eye_u: Vector3 = eye_host["u"]
		var eye_v: Vector3 = eye_host["v"]
		var hl_dir: Vector3 = _exp_map_sphere(eye_n0, eye_u, eye_v, -0.31 * rx, 0.30 * ry)
		var hl_host: Dictionary = _make_dome_host_at_dir(
			hl_dir, hl_r * inv_kx, hl_r,
			0.034, -0.015,
			hl_rhos, hl_hs
		)
		_append_sphere_dome(buf, hl_host, 10, C_HIGHLIGHT_CORE, C_HIGHLIGHT_RIM, C_HIGHLIGHT_CORE, C_HIGHLIGHT_RIM, eye_host)


static func _add_cheeks(buf: _FaceBuf, cx: float, cy: float, rx: float, ry: float) -> void:
	var rhos: PackedFloat32Array = PackedFloat32Array([0.0, 0.50, 0.88, 1.0])
	var hs: PackedFloat32Array = PackedFloat32Array([1.0, 0.92, 0.62, 0.0])
	for side_i in [-1, 1]:
		var cheek_host: Dictionary = _make_dome_host(cx * float(side_i), cy, rx, ry, 0.026, -0.016, rhos, hs)
		_append_sphere_dome(buf, cheek_host, 12, C_CHEEK_CORE, C_CHEEK_RIM, C_CHEEK_CORE, C_CHEEK_RIM, {})


static func _sphere_dir_from_xy(x: float, y: float) -> Vector3:
	var r2: float = x * x + y * y
	var max_r2: float = 0.92
	var fx: float = x
	var fy: float = y
	if r2 > max_r2:
		var s: float = sqrt(max_r2 / r2)
		fx *= s
		fy *= s
		r2 = max_r2
	var fz: float = sqrt(maxf(0.01, 1.0 - r2))
	return Vector3(fx, fy, fz).normalized()


static func _make_dome_host(
	cx: float, cy: float, rx: float, ry: float,
	h_peak: float, h_tuck: float,
	profile_rhos: PackedFloat32Array, profile_hs: PackedFloat32Array
) -> Dictionary:
	return _make_dome_host_at_dir(_sphere_dir_from_xy(cx, cy), rx, ry, h_peak, h_tuck, profile_rhos, profile_hs)


static func _make_dome_host_at_dir(
	n0: Vector3, rx: float, ry: float,
	h_peak: float, h_tuck: float,
	profile_rhos: PackedFloat32Array, profile_hs: PackedFloat32Array
) -> Dictionary:
	var dir_n: Vector3 = n0.normalized()
	var u_raw: Vector3 = Vector3.UP.cross(dir_n)
	var u_axis: Vector3 = u_raw.normalized() if u_raw.length_squared() > 0.000001 else Vector3.RIGHT
	var v_axis: Vector3 = dir_n.cross(u_axis).normalized()
	return {
		"n0": dir_n,
		"u": u_axis,
		"v": v_axis,
		"rx": maxf(rx, 0.005),
		"ry": maxf(ry, 0.005),
		"h_peak": h_peak,
		"h_tuck": h_tuck,
		"rhos": profile_rhos,
		"hs": profile_hs
	}


static func _eval_profile_h(rho: float, host: Dictionary) -> float:
	var rhos: PackedFloat32Array = host["rhos"]
	var hs: PackedFloat32Array = host["hs"]
	var h_peak: float = float(host["h_peak"])
	var h_tuck: float = float(host["h_tuck"])
	if rho <= 0.0:
		return h_peak
	var cnt: int = rhos.size()
	if rho >= rhos[cnt - 1]:
		return h_tuck
	for i in range(cnt - 1):
		var r0: float = rhos[i]
		var r1: float = rhos[i + 1]
		if rho <= r1:
			var t: float = clampf((rho - r0) / maxf(r1 - r0, 0.0001), 0.0, 1.0)
			var f: float = lerpf(hs[i], hs[i + 1], t)
			return lerpf(h_tuck, h_peak, f)
	return h_tuck


static func _eval_host_r(dir_n: Vector3, host: Dictionary) -> float:
	if host.is_empty():
		return 1.0
	var n0: Vector3 = host["n0"]
	var cos_a: float = clampf(dir_n.dot(n0), -1.0, 1.0)
	var ang: float = acos(cos_a)
	var rho: float = 0.0
	if ang > 0.00001:
		var t_vec: Vector3 = dir_n - n0 * cos_a
		var t_len: float = t_vec.length()
		if t_len > 0.00001:
			var t_dir: Vector3 = t_vec / t_len
			var u_axis: Vector3 = host["u"]
			var v_axis: Vector3 = host["v"]
			var u_arc: float = t_dir.dot(u_axis) * ang
			var v_arc: float = t_dir.dot(v_axis) * ang
			var nx: float = u_arc / float(host["rx"])
			var ny: float = v_arc / float(host["ry"])
			rho = sqrt(nx * nx + ny * ny)
	return 1.0 + _eval_profile_h(rho, host)


static func _exp_map_sphere(n0: Vector3, u_axis: Vector3, v_axis: Vector3, u_arc: float, v_arc: float) -> Vector3:
	var t_vec: Vector3 = u_axis * u_arc + v_axis * v_arc
	var ang: float = t_vec.length()
	if ang < 0.00001:
		return n0
	return (n0 * cos(ang) + (t_vec / ang) * sin(ang)).normalized()


static func _append_sphere_dome(
	buf: _FaceBuf,
	dome: Dictionary,
	segs: int,
	c_center: Color,
	c_rim: Color,
	c_upper: Color,
	c_lower: Color,
	parent_host: Dictionary
) -> void:
	var n0: Vector3 = dome["n0"]
	var u_axis: Vector3 = dome["u"]
	var v_axis: Vector3 = dome["v"]
	var rx: float = float(dome["rx"])
	var ry: float = float(dome["ry"])
	var h_peak: float = float(dome["h_peak"])
	var h_tuck: float = float(dome["h_tuck"])
	var rhos: PackedFloat32Array = dome["rhos"]
	var hs: PackedFloat32Array = dome["hs"]
	var ring_cnt: int = rhos.size() - 1

	var center_r: float = _eval_host_r(n0, parent_host) + h_peak
	var center_idx: int = buf.pts.size()
	buf.push_vert(n0 * center_r, n0, c_center)

	var ring_starts: Array[int] = []
	for ri in range(1, ring_cnt + 1):
		ring_starts.append(buf.pts.size())
		var rho: float = rhos[ri]
		var h_cur: float = lerpf(h_tuck, h_peak, hs[ri])
		var rho_prev: float = rhos[ri - 1]
		var h_prev: float = lerpf(h_tuck, h_peak, hs[ri - 1])
		var rho_next: float = rhos[mini(ri + 1, ring_cnt)]
		var h_next: float = lerpf(h_tuck, h_peak, hs[mini(ri + 1, ring_cnt)])
		var d_rho: float = maxf(rho_next - rho_prev, 0.001)
		var d_h: float = h_next - h_prev
		var rim_t: float = clampf(pow(rho, 1.35), 0.0, 1.0)

		for i in range(segs):
			var a: float = TAU * float(i) / float(segs)
			var ca: float = cos(a)
			var sa: float = sin(a)
			var u_arc: float = rx * rho * ca
			var v_arc: float = ry * rho * sa
			var d_vec: Vector3 = _exp_map_sphere(n0, u_axis, v_axis, u_arc, v_arc)
			var surf_r: float = _eval_host_r(d_vec, parent_host) + h_cur

			# 解析平滑法线：沿球面切向按截面真实坡度外倾，确保柔和三点光转折。
			var rad_len: float = sqrt((rx * ca) * (rx * ca) + (ry * sa) * (ry * sa))
			var tan_raw: Vector3 = u_axis * (rx * ca) + v_axis * (ry * sa)
			var tan_orth: Vector3 = tan_raw - d_vec * tan_raw.dot(d_vec)
			var n_vec: Vector3 = d_vec
			if tan_orth.length_squared() > 0.000001:
				var dr_eff: float = d_rho * rad_len
				n_vec = (tan_orth.normalized() * (-d_h) + d_vec * dr_eff).normalized()

			var base_c: Color = c_center.lerp(c_rim, rim_t)
			var vert_c: Color = c_upper if sa >= 0.0 else c_lower
			var vert_k: float = absf(sa) * clampf(rho * 0.92, 0.0, 1.0)
			var out_c: Color = base_c.lerp(vert_c, vert_k * 0.65)
			var safe_c: Color = Color(clampf(out_c.r, 0.0, 1.0), clampf(out_c.g, 0.0, 1.0), clampf(out_c.b, 0.0, 1.0), 1.0)
			buf.push_vert(d_vec * surf_r, n_vec, safe_c)

	# 中心扇面（Godot 正面顺时针绕序：a 随 i 逆时针递增，故取 [center, ni, i]）。
	var r0: int = ring_starts[0]
	for i in range(segs):
		var ni: int = (i + 1) % segs
		buf.push_tri(center_idx, r0 + ni, r0 + i)

	# 同心环过渡带（严格顺时针正面绕序）。
	for ri in range(ring_starts.size() - 1):
		var s0: int = ring_starts[ri]
		var s1: int = ring_starts[ri + 1]
		for i in range(segs):
			var ni: int = (i + 1) % segs
			var v00: int = s0 + i
			var v01: int = s0 + ni
			var v10: int = s1 + i
			var v11: int = s1 + ni
			buf.push_tri(v00, v01, v10)
			buf.push_tri(v01, v11, v10)


static func _sample_quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, segs: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in range(segs + 1):
		var t: float = float(i) / float(segs)
		var it: float = 1.0 - t
		out.append(p0 * (it * it) + p1 * (2.0 * it * t) + p2 * (t * t))
	return out


static func _append_sphere_tube(
	buf: _FaceBuf,
	pts_2d: Array[Vector2],
	tube_r: float,
	lift_h: float,
	tuck_h: float,
	kx: float,
	c_ridge: Color,
	c_edge: Color,
	parent_host: Dictionary
) -> void:
	if pts_2d.size() < 2:
		return

	var inv_kx: float = 1.0 / kx
	var n_pts: int = pts_2d.size()
	var tangents: Array[Vector2] = []
	for i in range(n_pts):
		var prev_p: Vector2 = pts_2d[maxi(0, i - 1)]
		var next_p: Vector2 = pts_2d[mini(n_pts - 1, i + 1)]
		# 在屏幕等比空间计算切向，确保椭圆头上横竖笔画粗细一致。
		var diff_iso: Vector2 = Vector2((next_p.x - prev_p.x) * kx, next_p.y - prev_p.y)
		if diff_iso.length_squared() < 0.000001:
			diff_iso = Vector2.RIGHT
		tangents.append(diff_iso.normalized())

	# 首尾各补 2 圈收口圆头，消除生硬切面并贴合球面收进表皮内。
	var slices: Array = []
	var t_start: Vector2 = tangents[0]
	var t_end: Vector2 = tangents[n_pts - 1]
	var step_s: Vector2 = Vector2(t_start.x * inv_kx, t_start.y)
	var step_e: Vector2 = Vector2(t_end.x * inv_kx, t_end.y)
	slices.append([pts_2d[0] - step_s * (tube_r * 0.86), t_start, 0.24, 0.0, -0.82])
	slices.append([pts_2d[0] - step_s * (tube_r * 0.44), t_start, 0.76, 0.74, -0.40])
	for i in range(n_pts):
		slices.append([pts_2d[i], tangents[i], 1.0, 1.0, 0.0])
	slices.append([pts_2d[n_pts - 1] + step_e * (tube_r * 0.44), t_end, 0.76, 0.74, 0.40])
	slices.append([pts_2d[n_pts - 1] + step_e * (tube_r * 0.86), t_end, 0.24, 0.0, 0.82])

	# 5 点平滑圆拱截面（两端贴入宿主球皮内部，中脊圆润鼓起）。
	var c_sides: PackedFloat32Array = PackedFloat32Array([-1.0, -0.68, 0.0, 0.68, 1.0])
	var c_hs: PackedFloat32Array = PackedFloat32Array([0.0, 0.78, 1.0, 0.78, 0.0])
	var c_nside: PackedFloat32Array = PackedFloat32Array([-0.92, -0.58, 0.0, 0.58, 0.92])
	var c_nout: PackedFloat32Array = PackedFloat32Array([0.39, 0.81, 1.0, 0.81, 0.39])
	var c_cnt: int = c_sides.size()
	var base_v: int = buf.pts.size()

	for sl_raw in slices:
		var sl: Array = sl_raw
		var p_base: Vector2 = sl[0]
		var t_iso: Vector2 = sl[1]
		var w_scale: float = float(sl[2])
		var h_scale: float = float(sl[3])
		var cap_tilt: float = float(sl[4])
		var n_iso: Vector2 = Vector2(-t_iso.y, t_iso.x)

		var d_center: Vector3 = _sphere_dir_from_xy(p_base.x, p_base.y)
		var t_3d_raw: Vector3 = Vector3(t_iso.x * inv_kx, t_iso.y, 0.0)
		var t_proj: Vector3 = t_3d_raw - d_center * t_3d_raw.dot(d_center)
		var t_3d: Vector3 = t_proj.normalized() if t_proj.length_squared() > 0.000001 else Vector3.RIGHT
		var b_raw: Vector3 = d_center.cross(t_3d)
		var b_3d: Vector3 = b_raw.normalized() if b_raw.length_squared() > 0.000001 else Vector3.UP

		for k in range(c_cnt):
			var off_s: float = c_sides[k] * tube_r * w_scale
			var px: float = p_base.x + n_iso.x * off_s * inv_kx
			var py: float = p_base.y + n_iso.y * off_s
			var d_v: Vector3 = _sphere_dir_from_xy(px, py)
			var h_v: float = lerpf(tuck_h, lift_h, c_hs[k] * h_scale)
			var r_v: float = _eval_host_r(d_v, parent_host) + h_v

			var n_v: Vector3 = (b_3d * c_nside[k] + d_v * c_nout[k] + t_3d * cap_tilt).normalized()
			var edge_k: float = absf(c_sides[k])
			var col_v: Color = c_ridge.lerp(c_edge, edge_k * 0.85)
			var safe_c: Color = Color(clampf(col_v.r, 0.0, 1.0), clampf(col_v.g, 0.0, 1.0), clampf(col_v.b, 0.0, 1.0), 1.0)
			buf.push_vert(d_v * r_v, n_v, safe_c)

	var sl_cnt: int = slices.size()
	for si in range(sl_cnt - 1):
		var row0: int = base_v + si * c_cnt
		var row1: int = base_v + (si + 1) * c_cnt
		for k in range(c_cnt - 1):
			var v00: int = row0 + k
			var v01: int = row0 + k + 1
			var v10: int = row1 + k
			var v11: int = row1 + k + 1
			buf.push_tri(v00, v01, v10)
			buf.push_tri(v01, v11, v10)
