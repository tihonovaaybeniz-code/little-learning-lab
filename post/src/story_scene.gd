extends RefCounted
## 故事舞台三维构建、材质缓存、场景转变动画、粒子池与接地软影模块。
## 所有节点在 build_3d 之前即维护完整逻辑坐标，确保首帧触摸与 QA 查询零延迟对齐。

const StoryFaces = preload("res://src/story_faces.gd")
const MAX_STORY_MESHES: int = 96
const BURST_POOL_SIZE: int = 16
const BURST_PER_OP: int = 8
const BURST_GUARD_PAD: float = 28.0
const BURST_MAX_Z: float = 92.0
const MAX_GLOW_SPILLS: int = 8
const STAGE_TARGET_MAX_BOTTOM_Y: float = 508.0
const STAGE_TARGET_MIN_TOP_Y: float = 122.0
const STAGE_CENTER_X: float = 640.0

const C_CREAM: Color = Color("#fff8e6")
const C_HONEY: Color = Color("#ffc845")
const C_CORAL: Color = Color("#f66457")
const C_PINK: Color = Color("#ff88a8")
const C_MINT: Color = Color("#4fd1bc")
const C_LEAF: Color = Color("#54c778")
const C_SKY: Color = Color("#7fd4ff")
const C_SNOW: Color = Color("#f3f9ff")
const C_STEAM: Color = Color("#fff7ea")
const C_COCOA_MIN: Color = Color("#2e1e1b")

const DEFAULT_GLOW: Dictionary = {
	"gummy": 0.14,
	"wood": 0.05,
	"biscuit": 0.07,
	"gold": 0.14,
	"frost": 0.10,
	"leaf": 0.09,
	"glow": 0.62,
	"slot": 0.0
}

var level_data: Dictionary = {}
var palette: Dictionary = {}
var nodes_order: Array[String] = []
var nodes: Dictionary = {}
var dynamic_ids: Dictionary = {}
var _card_illus_ids: Dictionary = {}
var active_effects: Array = []
var burst_pool: Array = []
var burst_cursor: int = 0
var cast_left: String = "heart"
var cast_right: String = "sprout"
var backdrop_id: String = "land01"
var mood_id: String = "sunny"
var actor_left_pose: String = ""
var actor_left_time: float = 0.0
var actor_left_dur: float = 0.0
var actor_right_pose: String = ""
var actor_right_time: float = 0.0
var actor_right_dur: float = 0.0
var actor_look_timer: float = 0.0
var built_group: int = -1
var root_node: Node3D = null
var _stage_pivot: Node3D = null
var _stage_scale: float = 1.0
var _stage_shift_y: float = 0.0
var _stage_ref_y: float = STAGE_TARGET_MIN_TOP_Y
var _has_raw_drag_target: bool = false
var _compress_base_y: float = 0.0
var _mesh_lru: Array = []
var _last_mat_count: int = 0
var _stage_ref = null
var _trip_ref = null
var _g_ref = null
var _atmos_overlay: TextureRect = null
var _atmos_stage_ref = null
var _atmos_last_rect: Rect2 = Rect2()
var _night_stars_node: MeshInstance3D = null
var _night_stars_mat: StandardMaterial3D = null
var _contact_shadows: Dictionary = {}
var _glow_halos: Dictionary = {}
var _glow_spills: Dictionary = {}


func clear_scene_refs() -> void:
	if root_node != null and is_instance_valid(root_node) and root_node.tree_exiting.is_connected(_restore_stage_atmosphere):
		root_node.tree_exiting.disconnect(_restore_stage_atmosphere)
	_restore_stage_atmosphere()
	root_node = null
	_stage_pivot = null
	built_group = -1
	burst_pool.clear()
	_contact_shadows.clear()
	_glow_halos.clear()
	_glow_spills.clear()
	_night_stars_node = null
	_night_stars_mat = null
	_stage_ref = null
	_g_ref = null
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		rec["pivot"] = null
		rec["visual"] = null
		rec["dyn_mats"] = []
		rec["card_face"] = null
		rec["card_frame"] = null


func prepare(data: Dictionary, trip_ref) -> void:
	_trip_ref = trip_ref
	level_data = data
	nodes_order.clear()
	nodes.clear()
	dynamic_ids.clear()
	_card_illus_ids.clear()
	active_effects.clear()
	actor_left_pose = ""
	actor_left_time = 0.0
	actor_left_dur = 0.0
	actor_right_pose = ""
	actor_right_time = 0.0
	actor_right_dur = 0.0
	actor_look_timer = 0.0

	backdrop_id = str(data.get("backdrop", "land01"))
	mood_id = str(data.get("mood", "sunny"))
	var cast_raw: Variant = data.get("cast", {})
	var cast_dict: Dictionary = cast_raw if cast_raw is Dictionary else {}
	cast_left = str(cast_dict.get("left", "heart"))
	cast_right = str(cast_dict.get("right", "sprout"))

	_stage_scale = 1.0
	_stage_shift_y = 0.0
	_stage_ref_y = STAGE_TARGET_MIN_TOP_Y
	_has_raw_drag_target = false
	_compress_base_y = 0.0

	_parse_palette(data.get("palette", {}))
	_scan_dynamic_targets(data)
	_parse_nodes(data.get("stage", {}))
	_compute_stage_vertical_fit(data)


func reset_to_initial(trip_ref) -> void:
	_trip_ref = trip_ref
	active_effects.clear()
	actor_left_pose = ""
	actor_left_time = 0.0
	actor_left_dur = 0.0
	actor_right_pose = ""
	actor_right_time = 0.0
	actor_right_dur = 0.0
	actor_look_timer = 0.0
	for slot_raw in burst_pool:
		var slot: Dictionary = slot_raw
		slot["active"] = false
		var bnode: MeshInstance3D = slot["node"]
		if is_instance_valid(bnode):
			bnode.visible = false
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		rec["pos"] = rec["init_pos"]
		rec["rot_deg"] = rec["init_rot_deg"]
		rec["scale"] = rec["init_scale"]
		rec["visible"] = bool(rec["init_visible"])
		rec["color"] = rec["init_color"]
		rec["glow"] = float(rec["init_glow"])
		rec["tex"] = str(rec["init_tex"])
		rec["card"] = int(rec["init_card"])
		rec["loop"] = "none"
		rec["loop_amp"] = 0.0
		rec["loop_speed"] = 2.4
		rec["loop_phase"] = 0.0
		rec["pop_scale"] = 1.0
		rec["shake_timer"] = 0.0
		rec["pulse_timer"] = 0.0
		rec["land_timer"] = 0.0
		rec["lift_z"] = 0.0
		_sync_node_visual(rec, 0.0, false)
		_sync_node_material(rec)
		if str(rec["shape"]) == "card":
			_sync_card_texture(rec)
	_compute_rest_bounds()
	_sync_contact_shadows(0.0, false)
	_sync_all_glow_fx(0.0, false)


func build_3d(stage, trip_ref, group_id: int) -> void:
	if root_node != null and is_instance_valid(root_node) and root_node.tree_exiting.is_connected(_restore_stage_atmosphere):
		root_node.tree_exiting.disconnect(_restore_stage_atmosphere)
	_restore_stage_atmosphere()
	_stage_ref = stage
	_trip_ref = trip_ref
	if trip_ref != null and trip_ref.g != null:
		_g_ref = trip_ref.g
	stage.bg(backdrop_id)
	stage.apply_mood(mood_id)
	var kit: Dictionary = stage.kit
	kit["story_kind"] = "story"
	kit["story_group"] = group_id
	if not kit.has("_mats"):
		kit["_mats"] = {}

	root_node = stage.toys.group(stage.objects)
	var _conn_err: Error = root_node.tree_exiting.connect(_restore_stage_atmosphere)
	_stage_pivot = Node3D.new()
	_stage_pivot.name = "story_stage_pivot"
	root_node.add_child(_stage_pivot)
	_apply_stage_pivot_transform()
	built_group = group_id
	burst_pool.clear()
	burst_cursor = 0
	_contact_shadows.clear()
	_glow_halos.clear()
	_glow_spills.clear()
	_night_stars_node = null
	_night_stars_mat = null

	# 应用全局氛围转色、空气透视景深叠层与夜间星辰融合（切页自动还原）
	_apply_stage_atmosphere(stage)

	# 第一遍：创建所有节点的 3D 枢轴（Node3D），按声明顺序建立节点映射
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var piv: Node3D = Node3D.new()
		piv.name = "sn_" + nid
		rec["pivot"] = piv
		rec["visual"] = null
		rec["dyn_mats"] = []
		rec["card_face"] = null
		rec["card_frame"] = null

	# 第二遍：挂载父子层级（顶层道具统一挂在 _stage_pivot 下以享受垂直安全留白，防止子节点先于父节点声明时找不到父节点）
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var piv: Node3D = rec["pivot"]
		var pid: String = str(rec["parent"])
		if pid != "" and nodes.has(pid):
			var p_rec: Dictionary = nodes[pid]
			var p_piv: Node3D = p_rec["pivot"]
			p_piv.add_child(piv)
		else:
			_stage_pivot.add_child(piv)

	# 第三遍：构建几何实体与共享/动态材质，并为支撑面道具配置 3D 贴脚接触影与统一发光光晕
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		_build_node_geometry(stage, kit, rec)
		_sync_node_visual(rec, 0.0, false)
		_sync_node_material(rec)
	_build_contact_shadows(stage, kit)
	_sync_contact_shadows(0.0, false)
	_build_glow_fx(stage)
	_sync_all_glow_fx(0.0, false)
	preload("res://src/story_display.gd").new().build(stage, self, kit)

	# 第四遍：预建 16 槽位轻量 3D 氛围粒子池（运行期零节点/零材质分配）
	_build_burst_pool(stage)

	var mats_cache: Dictionary = kit["_mats"]
	_last_mat_count = mats_cache.size()
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var dm: Array = rec["dyn_mats"]
		_last_mat_count += dm.size()


func pose_frame(stage, g, dt: float, motion: bool, active_focus_x: float) -> void:
	_g_ref = g
	var t: float = float(stage.t)
	_sync_atmos_overlay_rect(stage)
	_tick_night_stars(t, motion)
	_tick_effects(dt, motion, g.audio)
	_tick_bursts(dt, motion)
	_tick_actors(dt, motion)

	# 同步全部 3D 节点当前姿态（含循环动画、果冻弹性脉冲、落地缓冲、干扰晃动）
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var sh: float = float(rec["shake_timer"])
		if sh > 0.0:
			rec["shake_timer"] = maxf(0.0, sh - dt)
		var pt: float = float(rec["pulse_timer"])
		if pt > 0.0:
			rec["pulse_timer"] = maxf(0.0, pt - dt)
		var lt: float = float(rec["land_timer"])
		if lt > 0.0:
			rec["land_timer"] = maxf(0.0, lt - dt)
		_sync_node_visual(rec, t, motion)

	# 同步 3D 贴脚接触影、发光暖晕及台面局部暖光，并投射暖棕双层接地软影
	_sync_contact_shadows(t, motion)
	_tick_glow_fx(t, motion)
	_emit_shadows(stage)

	# 驱动左右 3D 陪伴角色与演出动作
	if actor_look_timer > 0.0:
		g.focus_x = active_focus_x
	_pose_cast_actors(stage, g, t, motion)


func run_effects(list: Array, motion: bool, audio_ref) -> float:
	var max_end: float = 0.0
	for raw_eff in list:
		if not raw_eff is Dictionary:
			continue
		var eff: Dictionary = raw_eff
		var op: String = str(eff.get("op", ""))
		if op == "":
			continue
		var raw_dur: float = clampf(float(eff.get("dur", 0.35)), 0.05, 1.5)
		var raw_delay: float = clampf(float(eff.get("delay", 0.0)), 0.0, 1.2)
		var dur: float = raw_dur if motion else minf(raw_dur, 0.05)
		var delay: float = raw_delay if motion else minf(raw_delay, 0.02)
		if op in ["swap_tex", "anim", "burst", "actor"]:
			dur = 0.01 if not motion else maxf(0.05, raw_dur)
		var entry: Dictionary = {
			"op": op,
			"spec": eff,
			"delay": delay,
			"dur": dur,
			"elapsed": 0.0,
			"started": false,
			"done": false
		}
		active_effects.append(entry)
		var end_t: float = delay + (0.08 if op in ["swap_tex", "anim", "burst", "actor"] else dur)
		if end_t > max_end:
			max_end = end_t
	# 若低动态或零延时瞬发效果，立刻推进一次确保首帧状态可见
	if not motion:
		flush_effects(audio_ref)
	return max_end


func flush_effects(audio_ref) -> void:
	for entry_raw in active_effects:
		var entry: Dictionary = entry_raw
		if bool(entry["done"]):
			continue
		if not bool(entry["started"]):
			_start_effect(entry, false, audio_ref)
		_apply_effect_progress(entry, 1.0, false)
		entry["done"] = true
	active_effects.clear()


func has_running_effects() -> bool:
	for entry_raw in active_effects:
		var entry: Dictionary = entry_raw
		if not bool(entry["done"]):
			return true
	return false


func trigger_decoy_shake(nid: String) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["shake_timer"] = 0.44


func trigger_tap_pulse(nid: String) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["pulse_timer"] = 0.28


func apply_sweep_mark(nid: String, mark: String, mark_color_str: String, motion: bool) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	var col: Color = resolve_color(mark_color_str, C_HONEY) if mark_color_str != "" else C_HONEY
	match mark:
		"glow":
			var has_mark_c: bool = mark_color_str != ""
			var target_c: Color = _boost_lit_tint(col) if has_mark_c else rec["color"]
			_apply_tint_subtree(nid, target_c, has_mark_c, 0.96, true)
			trigger_tap_pulse(nid)
			spawn_burst(node_world_design_pos(nid), "spark", motion)
		"tint":
			var boosted_c: Color = _boost_lit_tint(col)
			_apply_tint_subtree(nid, boosted_c, true, maxf(float(rec["glow"]), 0.48), true)
			trigger_tap_pulse(nid)
		"hide":
			if motion:
				run_effects([{"op": "hide", "target": nid, "pop": true, "dur": 0.22}], true, null)
			else:
				rec["visible"] = false
				_sync_node_visual(rec, 0.0, false)
			spawn_burst(node_world_design_pos(nid), "spark", motion)
		"pop":
			var sc: Vector3 = rec["scale"]
			rec["scale"] = Vector3(minf(3.0, sc.x * 1.12), minf(3.0, sc.y * 1.12), minf(3.0, sc.z * 1.12))
			trigger_tap_pulse(nid)
			spawn_burst(node_world_design_pos(nid), "star", motion)


func set_node_lift(nid: String, lift_z: float) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	var prev_lift: float = float(rec["lift_z"])
	rec["lift_z"] = lift_z
	if prev_lift > 2.0 and lift_z <= 0.1:
		rec["land_timer"] = 0.24


func set_node_design_pos(nid: String, local_design_pos: Vector3) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["pos"] = local_design_pos
	_sync_node_visual(rec, 0.0, false)


func set_node_world_design_pos(nid: String, world_design: Vector3) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["pos"] = world_to_local_design(nid, world_design)
	_sync_node_visual(rec, 0.0, false)


func world_to_local_design(nid: String, world_design: Vector3) -> Vector3:
	if not nodes.has(nid):
		return world_design
	var rec: Dictionary = nodes[nid]
	var pid: String = str(rec["parent"])
	var world_3d: Vector3 = Vector3(world_design.x, 720.0 - world_design.y, world_design.z)
	if pid == "" or not nodes.has(pid):
		var stage_xf: Transform3D = _stage_fit_xf()
		var local_top_3d: Vector3 = stage_xf.affine_inverse() * world_3d
		return Vector3(local_top_3d.x, 720.0 - local_top_3d.y, local_top_3d.z)
	var parent_xf: Transform3D = _compute_world_xf(pid)
	var local_3d: Vector3 = parent_xf.affine_inverse() * world_3d
	return Vector3(local_3d.x, -local_3d.y, local_3d.z)


func cancel_node_effects(nid: String) -> void:
	for entry_raw in active_effects:
		var entry: Dictionary = entry_raw
		var spec: Dictionary = entry["spec"]
		if str(spec.get("target", "")) == nid:
			entry["done"] = true


func set_node_rot_deg(nid: String, rot_deg: Vector3) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["rot_deg"] = rot_deg
	_sync_node_visual(rec, 0.0, false)


func set_node_scale(nid: String, sc: Vector3) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["scale"] = sc
	_sync_node_visual(rec, 0.0, false)


func set_node_glow(nid: String, glow_val: float) -> void:
	if not nodes.has(nid):
		return
	var g_clamped: float = clampf(glow_val, 0.0, 1.8)
	_apply_tint_subtree(nid, C_CREAM, false, g_clamped, true)


func set_node_visible(nid: String, vis: bool) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	rec["visible"] = vis
	_sync_node_visual(rec, 0.0, false)


func is_node_visible(nid: String) -> bool:
	if not nodes.has(nid):
		return false
	var cur: String = nid
	var guard: int = 0
	while cur != "" and nodes.has(cur) and guard < 8:
		guard += 1
		var rec: Dictionary = nodes[cur]
		if not bool(rec["visible"]):
			return false
		cur = str(rec["parent"])
	return true


func node_world_design_pos(nid: String) -> Vector3:
	if not nodes.has(nid):
		return Vector3(640.0, 360.0, 0.0)
	var xf: Transform3D = _compute_world_xf(nid)
	return Vector3(xf.origin.x, 720.0 - xf.origin.y, xf.origin.z)


func node_screen_pos(nid: String) -> Vector2:
	var wp: Vector3 = node_world_design_pos(nid)
	return Vector2(wp.x, wp.y)


func node_hit_points(nid: String) -> Array:
	var pts: Array = []
	if not nodes.has(nid):
		return pts
	pts.append(node_screen_pos(nid))
	var stack: Array = [nid]
	var guard: int = 0
	while not stack.is_empty() and guard < 32:
		guard += 1
		var cur: String = str(stack.pop_back())
		var rec: Dictionary = nodes[cur]
		var children: Array = rec["children"]
		for cid_raw in children:
			var cid: String = str(cid_raw)
			if nodes.has(cid) and is_node_visible(cid):
				pts.append(node_screen_pos(cid))
				stack.append(cid)
	return pts


func node_info(nid: String) -> Dictionary:
	if not nodes.has(nid):
		return {"exists": false}
	var rec: Dictionary = nodes[nid]
	var wp: Vector3 = node_world_design_pos(nid)
	return {
		"exists": true,
		"id": nid,
		"parent": str(rec["parent"]),
		"shape": str(rec["shape"]),
		"mat": str(rec["mat"]),
		"visible": is_node_visible(nid),
		"self_visible": bool(rec["visible"]),
		"pos": rec["pos"],
		"world_pos": wp,
		"screen_pos": Vector2(wp.x, wp.y),
		"rot_deg": rec["rot_deg"],
		"scale": rec["scale"],
		"glow": float(rec["glow"]),
		"loop": str(rec["loop"]),
		"tex": str(rec["tex"]),
		"card": int(rec["card"])
	}


func node_count() -> int:
	return nodes_order.size()


func material_count() -> int:
	return _last_mat_count


func capture_follow_bases(follow_list: Array) -> Array:
	var bases: Array = []
	for item_raw in follow_list:
		if not item_raw is Dictionary:
			continue
		var item: Dictionary = item_raw
		var tid: String = str(item.get("target", ""))
		var prop: String = str(item.get("prop", ""))
		if tid == "" or not nodes.has(tid):
			continue
		var rec: Dictionary = nodes[tid]
		var base_entry: Dictionary = {
			"target": tid,
			"prop": prop,
			"to": item.get("to", null),
			"from_pos": rec["pos"],
			"from_rot": rec["rot_deg"],
			"from_scale": rec["scale"],
			"from_glow": float(rec["glow"])
		}
		bases.append(base_entry)
	return bases


func apply_follow_bases(bases: Array, u: float) -> void:
	var f: float = clampf(u, 0.0, 1.0)
	for entry_raw in bases:
		var entry: Dictionary = entry_raw
		var tid: String = str(entry["target"])
		var prop: String = str(entry["prop"])
		var to_raw: Variant = entry["to"]
		match prop:
			"move":
				var from_p: Vector3 = entry["from_pos"]
				var to_p: Vector3 = _vec3_from(to_raw, from_p)
				set_node_design_pos(tid, from_p.lerp(to_p, f))
			"rotate":
				var from_r: Vector3 = entry["from_rot"]
				var to_r: Vector3 = _vec3_from(to_raw, from_r)
				set_node_rot_deg(tid, from_r.lerp(to_r, f))
			"scale":
				var from_s: Vector3 = entry["from_scale"]
				var to_s: Vector3 = _scale_from(to_raw, from_s)
				set_node_scale(tid, from_s.lerp(to_s, f))
			"glow":
				var from_g: float = float(entry["from_glow"])
				var to_g: float = clampf(float(to_raw), 0.0, 1.5)
				set_node_glow(tid, lerpf(from_g, to_g, f))


func resolve_color(raw: Variant, fallback: Color = C_HONEY) -> Color:
	if raw is Color:
		return raw
	var s: String = str(raw).strip_edges()
	if s == "":
		return fallback
	if s.begins_with("$"):
		var key: String = s.substr(1)
		if palette.has(key):
			return palette[key]
		return fallback
	if Color.html_is_valid(s):
		return Color(s)
	return fallback


func design_to_local3d(p: Vector3, is_child: bool) -> Vector3:
	if is_child:
		return Vector3(p.x, -p.y, p.z)
	return Vector3(p.x, 720.0 - p.y, p.z)


func rot_deg_to_godot(deg: Vector3) -> Vector3:
	return Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), -deg_to_rad(deg.z))


func _is_story_finale() -> bool:
	if _trip_ref != null and _trip_ref.story_stage != null:
		return bool(_trip_ref.story_stage.is_complete())
	return false


func spawn_burst(world_design: Vector3, style: String, motion: bool) -> void:
	if burst_pool.is_empty():
		return
	var is_finale: bool = _is_story_finale()
	var guards: Dictionary = _compute_burst_guards()
	var spawn_hint: Vector2 = Vector2(world_design.x, world_design.y)
	if is_finale:
		# 收尾阶段将漂浮小爱心与星引导至背景外围留白区，避免穿过角色身体与压挡中央成果
		spawn_hint = _pick_finale_outer_anchor(spawn_hint, guards)
	var safe_p2: Vector2 = _clamp_point_to_burst_safe(spawn_hint, 22.0, guards)
	var safe_z: float = clampf(world_design.z + 18.0, -24.0, BURST_MAX_Z)
	var origin_3d: Vector3 = Vector3(safe_p2.x, 720.0 - safe_p2.y, safe_z)
	var colors: Array = _burst_palette(style)
	var count: int = BURST_PER_OP if motion else 4
	for i in range(count):
		var slot: Dictionary = burst_pool[burst_cursor]
		burst_cursor = (burst_cursor + 1) % burst_pool.size()
		var ang: float = TAU * float(i) / float(count) + (0.28 if i % 2 == 1 else 0.0)
		var spd: float = (64.0 if is_finale else 82.0) + float(i % 3) * 18.0
		var vel: Vector3 = Vector3(cos(ang) * spd, sin(ang) * spd, 6.0)
		var grav: float = -150.0
		var dur: float = 0.68 if motion else 0.20
		var base_sc: Vector3 = Vector3(10.5, 10.5, 7.5)
		var spin: float = 4.2 if i % 2 == 0 else -4.2
		var kind_mesh: String = "ball"

		match style:
			"star":
				kind_mesh = "star"
				vel = Vector3(cos(ang) * (92.0 + float(i % 2) * 22.0), sin(ang) * 78.0 + 36.0, 8.0)
				grav = -105.0
				base_sc = Vector3(11.8, 11.8, 7.2)
				dur = 0.76 if motion else 0.22
			"spark":
				kind_mesh = "star"
				vel = Vector3(cos(ang) * 112.0, sin(ang) * 96.0, 8.0)
				grav = -60.0
				base_sc = Vector3(9.0, 9.0, 6.0)
				dur = 0.54 if motion else 0.18
			"flower":
				kind_mesh = "ball"
				vel = Vector3(cos(ang) * 84.0, sin(ang) * 68.0 + 46.0, 8.0)
				grav = -115.0
				base_sc = Vector3(9.5, 11.4, 6.0)
				dur = 0.80 if motion else 0.22
			"heart":
				kind_mesh = "heart"
				vel = Vector3(cos(ang) * 62.0, absf(sin(ang)) * 66.0 + 34.0, 8.0)
				grav = -44.0
				base_sc = Vector3(10.0, 10.0, 6.8)
				dur = 0.78 if motion else 0.22
			"bubble":
				kind_mesh = "ball"
				vel = Vector3(cos(ang) * 46.0, 52.0 + float(i % 3) * 18.0, 7.0)
				grav = 14.0
				base_sc = Vector3(10.0, 10.0, 10.0)
				dur = 0.82 if motion else 0.22
			"drop":
				kind_mesh = "ball"
				vel = Vector3(cos(ang) * 72.0, absf(sin(ang)) * 88.0 + 36.0, 7.0)
				grav = -270.0
				base_sc = Vector3(6.8, 10.6, 6.8)
				dur = 0.64 if motion else 0.20
			"leaf":
				kind_mesh = "ball"
				vel = Vector3(cos(ang) * 74.0, 46.0 + sin(ang) * 32.0, 6.0)
				grav = -76.0
				base_sc = Vector3(11.0, 6.2, 5.0)
				dur = 0.84 if motion else 0.22
			"snow":
				kind_mesh = "ball"
				vel = Vector3(cos(ang) * 52.0, 22.0 + sin(ang) * 26.0, 6.0)
				grav = -62.0
				base_sc = Vector3(7.8, 7.8, 5.8)
				dur = 0.86 if motion else 0.22
			"steam":
				kind_mesh = "ball"
				vel = Vector3(cos(ang) * 34.0, 60.0 + float(i % 3) * 16.0, 6.0)
				grav = 18.0
				base_sc = Vector3(11.8, 10.0, 8.0)
				dur = 0.78 if motion else 0.22

		var bnode: MeshInstance3D = slot["node"]
		var bmat: StandardMaterial3D = slot["mat"]
		if not is_instance_valid(bnode):
			continue
		var r_pad: float = maxf(base_sc.x, base_sc.y) + 2.0
		var init_p: Vector3 = origin_3d + (vel * 0.20 if not motion else Vector3.ZERO)
		init_p.z = clampf(init_p.z, -24.0, BURST_MAX_Z)
		var init_p2: Vector2 = Vector2(init_p.x, 720.0 - init_p.y)
		var init_clr: float = _burst_clearance(init_p2, r_pad, guards)
		if init_clr <= 0.0:
			init_p2 = _clamp_point_to_burst_safe(init_p2, r_pad + 4.0, guards)
			init_p = Vector3(init_p2.x, 720.0 - init_p2.y, clampf(origin_3d.z, -24.0, BURST_MAX_Z))
			init_clr = _burst_clearance(init_p2, r_pad, guards)
		if init_clr <= 0.0:
			slot["active"] = false
			bnode.visible = false
			continue

		var raw_c: Color = colors[i % colors.size()]
		var c: Color = _boost_lit_tint(raw_c)
		var is_soft: bool = style in ["bubble", "steam"]
		var base_alpha: float = (0.70 if is_soft else 0.96) * smoothstep(0.0, 24.0, init_clr)
		bmat.albedo_color = Color(c.r, c.g, c.b, base_alpha)
		bmat.emission = c.lerp(C_CREAM, 0.24)
		bmat.emission_energy_multiplier = 0.44 if style in ["star", "spark"] else 0.24
		bnode.mesh = _burst_mesh(kind_mesh)
		bnode.visible = true
		bnode.position = init_p
		bnode.scale = base_sc
		bnode.rotation = Vector3(0.0, 0.0, ang)

		slot["active"] = true
		slot["style"] = style
		slot["age"] = 0.0
		slot["dur"] = dur
		slot["origin"] = origin_3d
		slot["vel"] = vel
		slot["grav"] = grav
		slot["base_scale"] = base_sc
		slot["radius"] = r_pad
		slot["spin"] = spin
		slot["phase"] = float(i) * 1.1


func _resolve_game_ref() -> Variant:
	if _g_ref != null and is_instance_valid(_g_ref):
		return _g_ref
	if _trip_ref != null and _trip_ref.g != null and is_instance_valid(_trip_ref.g):
		_g_ref = _trip_ref.g
		return _g_ref
	return null


func _compute_burst_guards() -> Dictionary:
	var g_ref: Variant = _resolve_game_ref()
	var safe: Rect2 = Rect2(0.0, 0.0, 1280.0, 720.0)
	var top_y: float = 58.0
	var foot_shift: float = 0.0
	var left_edge: float = 0.0
	var right_edge: float = 1280.0
	if g_ref != null and g_ref.layout != null:
		safe = g_ref.layout.safe
		top_y = float(g_ref.layout.top_y)
		foot_shift = float(g_ref.layout.foot_shift)
		left_edge = float(g_ref.layout.left_edge)
		right_edge = float(g_ref.layout.right_edge)

	var forbidden: Array[Rect2] = []
	var pad: float = BURST_GUARD_PAD

	# 1. 顶栏整带与左右按钮组护区（含 28px 外扩，覆盖返回/重玩/四字条/喇叭/暂停）
	var top_bar_bot: float = maxf(safe.position.y + 112.0, top_y + 46.0 + pad)
	forbidden.append(Rect2(left_edge - 40.0, top_y - 72.0, 268.0, 148.0))
	forbidden.append(Rect2(right_edge - 228.0, top_y - 72.0, 268.0, 148.0))

	# 2. 底栏双按钮、文字及「故事完成！」条/底栏大字卡护区
	var est_btn_top: float = 642.0 + foot_shift - 44.0
	var has_above_banner: bool = est_btn_top >= 596.0
	var bot_bar_top: float = minf(safe.end.y - 118.0, est_btn_top - (76.0 if has_above_banner else 32.0))
	forbidden.append(Rect2(280.0, est_btn_top - pad, 720.0, 152.0))
	if has_above_banner:
		forbidden.append(Rect2(350.0, est_btn_top - 78.0, 580.0, 82.0))

	# 3. 读取运行期实时注册控件矩形，精确匹配 20:9 / 16:10 / 4:3 / 刘海屏真实按钮位置
	if g_ref != null and g_ref.controls is Dictionary:
		for k_raw in g_ref.controls:
			var entry_raw: Variant = g_ref.controls[k_raw]
			if not (entry_raw is Array):
				continue
			var entry: Array = entry_raw
			if entry.is_empty() or not (entry[0] is Rect2):
				continue
			var cr: Rect2 = entry[0]
			var expanded: Rect2 = cr.grow(pad)
			forbidden.append(expanded)
			var cy: float = cr.get_center().y
			if cy < 180.0:
				top_bar_bot = maxf(top_bar_bot, expanded.end.y)
			elif cy > 480.0:
				var extra_banner: float = 48.0 if cr.position.y >= 596.0 else 0.0
				bot_bar_top = minf(bot_bar_top, cr.position.y - pad - extra_banner)

	# 4. 读取当前可见 3D 角色包围盒（含头脸、双马尾、伸展手臂、裙摆与宽护边），彻底杜绝粒子贴脸或经过角色身体
	var is_finale: bool = _is_story_finale()
	var play_left: float = maxf(safe.position.x + (32.0 if is_finale else 196.0), 32.0 if is_finale else 224.0)
	var play_right: float = minf(safe.end.x - (32.0 if is_finale else 196.0), 1248.0 if is_finale else 1056.0)
	if _stage_ref != null and is_instance_valid(_stage_ref) and _stage_ref.actors is Dictionary:
		for aid_raw in _stage_ref.actors:
			var actor: Variant = _stage_ref.actors[aid_raw]
			if actor == null or not is_instance_valid(actor) or not bool(actor.visible):
				continue
			var home: Vector2 = actor.home
			var ah: float = maxf(120.0, float(actor.extent))
			var akey: String = str(actor.key)
			var rx_ratio: float = 0.44 if akey == "sprout" else (0.66 if akey in ["heart", "flower"] else 0.54)
			var arx: float = ah * rx_ratio + (44.0 if is_finale else 34.0)
			var top_extra: float = 46.0 if is_finale else 36.0
			var bot_extra: float = 34.0 if is_finale else 22.0
			var actor_box: Rect2 = Rect2(home.x - arx, home.y - ah - top_extra, arx * 2.0, ah + top_extra + bot_extra)
			forbidden.append(actor_box)

	# 5. 收尾庆祝态下额外保护中央舞台主结构区，让漂浮小爱心与星优雅限制在背景外围留白区
	if is_finale:
		var stage_rect: Rect2 = _compute_visible_stage_rect()
		if stage_rect.has_area():
			forbidden.append(stage_rect.grow(18.0))

	var play_top: float = clampf(top_bar_bot, 92.0, 240.0)
	var play_bot: float = clampf(bot_bar_top, play_top + 140.0, 562.0)
	if play_right < play_left + 200.0:
		play_left = 236.0
		play_right = 1044.0
	var play_rect: Rect2 = Rect2(play_left, play_top, play_right - play_left, play_bot - play_top)
	return {
		"play_rect": play_rect,
		"forbidden": forbidden
	}


func _compute_visible_stage_rect() -> Rect2:
	var min_x: float = 1e9
	var max_x: float = -1e9
	var min_y: float = 1e9
	var max_y: float = -1e9
	var found_any: bool = false
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var shape: String = str(rec["shape"])
		if shape == "group" or bool(rec["is_beam"]) or bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"]):
			continue
		if not is_node_visible(nid):
			continue
		var wp: Vector3 = node_world_design_pos(nid)
		var sc: Vector3 = rec["scale"]
		var rx: float = float(rec["bound_rx"]) * absf(sc.x) * _stage_scale
		var ry: float = float(rec["bound_ry"]) * absf(sc.y) * _stage_scale
		min_x = minf(min_x, wp.x - rx)
		max_x = maxf(max_x, wp.x + rx)
		min_y = minf(min_y, wp.y - ry)
		max_y = maxf(max_y, wp.y + ry)
		found_any = true
	if not found_any:
		return Rect2()
	return Rect2(min_x, min_y, maxf(1.0, max_x - min_x), maxf(1.0, max_y - min_y))


func _pick_finale_outer_anchor(hint_p: Vector2, guards: Dictionary) -> Vector2:
	var pr: Rect2 = guards["play_rect"]
	var top_band_y: float = clampf(pr.position.y + 34.0, 118.0, 178.0)
	var mid_band_y: float = clampf(pr.position.y + pr.size.y * 0.34, 152.0, 265.0)
	var cands: Array[Vector2] = [
		Vector2(clampf(pr.position.x + 115.0, 88.0, 290.0), top_band_y),
		Vector2(clampf(pr.end.x - 115.0, 990.0, 1192.0), top_band_y),
		Vector2(clampf(pr.position.x + 250.0, 210.0, 340.0), mid_band_y),
		Vector2(clampf(pr.end.x - 250.0, 940.0, 1070.0), mid_band_y),
		Vector2(640.0, top_band_y)
	]
	var best_p: Vector2 = hint_p
	var best_score: float = -1e9
	for cand in cands:
		var clr: float = _burst_clearance(cand, 22.0, guards)
		if clr > 0.0:
			var sc: float = minf(clr, 60.0) * 3.0 - cand.distance_to(hint_p) * 0.08
			if sc > best_score:
				best_score = sc
				best_p = cand
	return best_p


func _burst_clearance(p2: Vector2, r_pad: float, guards: Dictionary) -> float:
	var pr: Rect2 = guards["play_rect"]
	var min_d: float = minf(
		minf(p2.x - r_pad - pr.position.x, pr.end.x - (p2.x + r_pad)),
		minf(p2.y - r_pad - pr.position.y, pr.end.y - (p2.y + r_pad))
	)
	if min_d <= 0.0:
		return min_d
	var forbidden: Array = guards["forbidden"]
	for fr_raw in forbidden:
		var fr: Rect2 = fr_raw
		var dx: float = maxf(maxf(fr.position.x - p2.x, p2.x - fr.end.x), 0.0)
		var dy: float = maxf(maxf(fr.position.y - p2.y, p2.y - fr.end.y), 0.0)
		var dist: float = sqrt(dx * dx + dy * dy) - r_pad
		if dist < min_d:
			min_d = dist
			if min_d <= 0.0:
				return min_d
	return min_d


func _clamp_point_to_burst_safe(p2: Vector2, r_pad: float, guards: Dictionary) -> Vector2:
	var pr: Rect2 = guards["play_rect"]
	var margin_x: float = minf(r_pad + 6.0, pr.size.x * 0.40)
	var margin_y: float = minf(r_pad + 6.0, pr.size.y * 0.40)
	var clamped: Vector2 = Vector2(
		clampf(p2.x, pr.position.x + margin_x, pr.end.x - margin_x),
		clampf(p2.y, pr.position.y + margin_y, pr.end.y - margin_y)
	)
	if _burst_clearance(clamped, r_pad, guards) > 0.0:
		return clamped
	var center_p: Vector2 = pr.get_center()
	for k in range(1, 7):
		var cand: Vector2 = clamped.lerp(center_p, float(k) / 6.0)
		if _burst_clearance(cand, r_pad, guards) > 0.0:
			return cand
	var fallback_pts: Array[Vector2] = [
		Vector2(pr.position.x + margin_x + 48.0, pr.position.y + margin_y + 18.0),
		Vector2(pr.end.x - margin_x - 48.0, pr.position.y + margin_y + 18.0),
		Vector2(640.0, pr.position.y + margin_y + 16.0)
	]
	for fp in fallback_pts:
		if _burst_clearance(fp, r_pad, guards) > 0.0:
			return fp
	return center_p


# ==============================================================================
# 内部：JSON 解析、动态材质预扫与边界预估
# ==============================================================================

func _parse_palette(raw: Variant) -> void:
	palette.clear()
	var d: Dictionary = raw if raw is Dictionary else {}
	palette["primary"] = _parse_hex(str(d.get("primary", "#f56851")), Color("#f56851"))
	palette["secondary"] = _parse_hex(str(d.get("secondary", "#4e5ca8")), Color("#4e5ca8"))
	palette["accent"] = _parse_hex(str(d.get("accent", "#ffc845")), Color("#ffc845"))
	palette["ground"] = _parse_hex(str(d.get("ground", "#d4874d")), Color("#d4874d"))
	palette["sky"] = _parse_hex(str(d.get("sky", "#8ecae6")), Color("#8ecae6"))


func _parse_hex(s: String, fallback: Color) -> Color:
	var clean: String = s.strip_edges()
	if Color.html_is_valid(clean):
		return Color(clean)
	return fallback


func _scan_dynamic_targets(data: Dictionary) -> void:
	var steps_raw: Variant = data.get("steps", [])
	var steps: Array = steps_raw if steps_raw is Array else []
	for step_raw in steps:
		if not step_raw is Dictionary:
			continue
		var step: Dictionary = step_raw
		var verb: String = str(step.get("verb", ""))
		var goal_raw: Variant = step.get("goal", {})
		var goal: Dictionary = goal_raw if goal_raw is Dictionary else {}
		if verb == "sweep":
			var tgts_raw: Variant = goal.get("targets", [])
			var tgts: Array = tgts_raw if tgts_raw is Array else []
			for t_raw in tgts:
				dynamic_ids[str(t_raw)] = true
		elif verb == "drag":
			var items_raw: Variant = goal.get("items", [])
			var items_arr: Array = items_raw if items_raw is Array else []
			for it_raw in items_arr:
				if it_raw is Dictionary:
					var it_d: Dictionary = it_raw
					if it_d.get("to", null) is Array:
						_has_raw_drag_target = true
		if goal.has("follow") and goal["follow"] is Array:
			var flist: Array = goal["follow"]
			for f_raw in flist:
				if f_raw is Dictionary:
					var fd: Dictionary = f_raw
					if str(fd.get("prop", "")) == "glow":
						dynamic_ids[str(fd.get("target", ""))] = true
		_scan_effects_for_dyn(step.get("effects", []))
		_scan_each_effects_for_dyn(step.get("each_effects", null))
	var fin_raw: Variant = data.get("finale", {})
	var fin: Dictionary = fin_raw if fin_raw is Dictionary else {}
	_scan_effects_for_dyn(fin.get("effects", []))


func _scan_each_effects_for_dyn(raw: Variant) -> void:
	if raw is Array:
		var arr: Array = raw
		for el in arr:
			if el is Dictionary:
				_scan_effects_for_dyn([el])
			elif el is Array:
				_scan_effects_for_dyn(el)
	elif raw is Dictionary:
		var dict: Dictionary = raw
		for k in dict:
			var v_raw: Variant = dict[k]
			if v_raw is Array:
				_scan_effects_for_dyn(v_raw)
			elif v_raw is Dictionary:
				_scan_effects_for_dyn([v_raw])


func _scan_effects_for_dyn(raw: Variant) -> void:
	if not raw is Array:
		return
	var arr: Array = raw
	for eff_raw in arr:
		if not eff_raw is Dictionary:
			continue
		var eff: Dictionary = eff_raw
		var op: String = str(eff.get("op", ""))
		if op in ["tint", "swap_tex"]:
			var tid: String = str(eff.get("target", ""))
			if tid != "":
				dynamic_ids[tid] = true
				if op == "swap_tex" and str(eff.get("tex", "")) == "illus":
					_card_illus_ids[tid] = true


func _parse_nodes(stage_raw: Variant) -> void:
	var stage_dict: Dictionary = stage_raw if stage_raw is Dictionary else {}
	var raw_list: Variant = stage_dict.get("nodes", [])
	var list: Array = raw_list if raw_list is Array else []

	for item_raw in list:
		if not item_raw is Dictionary:
			continue
		var item: Dictionary = item_raw
		var nid: String = str(item.get("id", ""))
		if nid == "" or nodes.has(nid):
			continue
		var shape: String = str(item.get("shape", "box"))
		var pid: String = str(item.get("parent", ""))
		var pos: Vector3 = _vec3_from(item.get("pos", [640.0, 360.0, 0.0]), Vector3(640.0, 360.0, 0.0))
		var rot_deg: Vector3 = _vec3_from(item.get("rot", [0.0, 0.0, 0.0]), Vector3.ZERO)
		var sc: Vector3 = _scale_from(item.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
		var sz_raw: Variant = item.get("size", [])
		var sz: Array = sz_raw if sz_raw is Array else []
		var bevel: float = clampf(float(item.get("bevel", 10.0)), 0.0, 120.0)
		var mat_name: String = str(item.get("mat", "biscuit" if shape == "card" else "gummy"))
		var col: Color = resolve_color(item.get("color", "#fff8e6"), C_CREAM)
		if mat_name != "slot" and maxf(col.r, maxf(col.g, col.b)) < 0.16:
			col = C_COCOA_MIN
		var init_glow: float = (0.46 if mat_name == "glow" else 0.22) if shape == "card" else float(DEFAULT_GLOW.get(mat_name, 0.08))
		var tex_kind: String = str(item.get("tex", ""))
		var card_id: int = clampi(int(item.get("card", 0)), 0, 1199)
		var face_kind: String = StoryFaces.parse_face_kind(item.get("face", "")) if shape == "oval" else ""
		if shape == "card" and tex_kind == "illus":
			_card_illus_ids[nid] = true
		var is_beam: bool = _detect_beam_node(nid, shape, mat_name, sz, col)
		var is_pool: bool = _detect_light_pool_node(nid, shape, mat_name, sz)
		var vis: bool = bool(item.get("visible", true))
		var has_sh: bool = item.has("shadow")
		var sh_flag: bool = bool(item.get("shadow", false))

		var rec: Dictionary = {
			"id": nid,
			"parent": pid,
			"children": [],
			"shape": shape,
			"size": sz,
			"bevel": bevel,
			"mat": mat_name,
			"sub_mat": "",
			"color": col,
			"init_color": col,
			"glow": init_glow,
			"init_glow": init_glow,
			"tex": tex_kind,
			"init_tex": tex_kind,
			"card": card_id,
			"init_card": card_id,
			"face": face_kind,
			"is_beam": is_beam,
			"is_halo_orb": false,
			"is_light_pool": is_pool,
			"is_lamp_shell": false,
			"has_glow_child": false,
			"pos": pos,
			"init_pos": pos,
			"rot_deg": rot_deg,
			"init_rot_deg": rot_deg,
			"torus_rot_x_comp": 0.0,
			"scale": sc,
			"init_scale": sc,
			"visible": vis,
			"init_visible": vis,
			"has_shadow_flag": has_sh,
			"shadow_flag": sh_flag,
			"shadow_auto": false,
			"wall_shadow_auto": false,
			"bound_rx": 36.0,
			"bound_ry": 36.0,
			"bound_bottom": 28.0,
			"bottom_trim": 0.0,
			"bound_depth": 24.0,
			"rest_screen_y": pos.y,
			"loop": "none",
			"loop_amp": 0.0,
			"loop_speed": 2.4,
			"loop_phase": 0.0,
			"pop_scale": 1.0,
			"shake_timer": 0.0,
			"pulse_timer": 0.0,
			"land_timer": 0.0,
			"lift_z": 0.0,
			"pivot": null,
			"visual": null,
			"card_face": null,
			"card_frame": null,
			"card_size": Vector2(100.0, 75.0),
			"dyn_mats": []
		}
		nodes_order.append(nid)
		nodes[nid] = rec

	# 建立父子索引，并将父节点的动态材质需求向下传递到所有子孙节点
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var pid: String = str(rec["parent"])
		if pid != "" and nodes.has(pid):
			var p_rec: Dictionary = nodes[pid]
			var kids: Array = p_rec["children"]
			kids.append(nid)

	for nid in nodes_order:
		if dynamic_ids.has(nid):
			_mark_subtree_dynamic(nid)

	_compute_torus_rot_compat()
	_classify_node_roles()
	_compute_rest_bounds()


func _compute_ancestor_init_rot_basis(nid: String) -> Basis:
	var chain: Array[String] = []
	var cur: String = str(nodes[nid]["parent"]) if nodes.has(nid) else ""
	var guard: int = 0
	while cur != "" and nodes.has(cur) and guard < 8:
		guard += 1
		chain.append(cur)
		cur = str(nodes[cur]["parent"])
	var b: Basis = Basis.IDENTITY
	for i in range(chain.size() - 1, -1, -1):
		var anc_rec: Dictionary = nodes[chain[i]]
		b = b * Basis.from_euler(rot_deg_to_godot(anc_rec["init_rot_deg"]))
	return b


func _compute_torus_rot_compat() -> void:
	# 兼容初始 JSON 按默认 XZ 平面书写 rot=[90, 0, z] 的圆环，避免与网格自带 +90° X 预旋转叠加成侧视细棍。
	# 仅以初始局部姿态为准并核验祖先初始旋转，确保已有正常圆环不受影响且后续旋转动画保持连续。
	var mesh_pre: Basis = Basis(Vector3.RIGHT, PI * 0.5)
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		rec["torus_rot_x_comp"] = 0.0
		if str(rec["shape"]) != "torus":
			continue
		var init_r: Vector3 = rec["init_rot_deg"]
		if absf(init_r.x - 90.0) > 0.5 or absf(init_r.y) > 0.5:
			continue
		var anc_b: Basis = _compute_ancestor_init_rot_basis(nid)
		var old_self_b: Basis = Basis.from_euler(rot_deg_to_godot(init_r))
		var fixed_self_b: Basis = Basis.from_euler(rot_deg_to_godot(Vector3(init_r.x - 90.0, init_r.y, init_r.z)))
		# _cached_torus 孔轴默认沿局部 +Y；比较去重翻前后在世界空间面向镜头（Z 轴）的分量
		var old_axis: Vector3 = (anc_b * old_self_b * mesh_pre).y
		var new_axis: Vector3 = (anc_b * fixed_self_b * mesh_pre).y
		if absf(old_axis.z) < 0.55 and absf(new_axis.z) >= absf(old_axis.z) - 0.001:
			rec["torus_rot_x_comp"] = -90.0


func _detect_light_pool_node(nid: String, shape: String, mat_name: String, sz: Array) -> bool:
	if shape != "cyl" or not (mat_name in ["glow", "frost"]):
		return false
	var tr: float = _sz_at(sz, 0, 18.0)
	var br: float = _sz_at(sz, 1, 18.0)
	var ch: float = _sz_at(sz, 2, 48.0)
	if ch > 9.0 or maxf(tr, br) < 16.0:
		return false
	var low_id: String = nid.to_lower()
	for kw in ["lamp_pool", "light_pool", "glow_pool", "glow_pad", "light_pad", "light_spot", "lamp_spot", "glow_spot", "pool"]:
		if low_id.find(kw) >= 0:
			return true
	return false


func _is_solid_prop_id(low_id: String) -> bool:
	for kw in [
		"lens", "glass", "window", "bubble", "drop", "ice", "water", "bowl", "jar",
		"dome", "crystal", "snow", "cloud", "egg", "pearl", "gem", "bell", "cup",
		"pot", "bottle", "bulb", "flame", "fire", "sun", "moon", "core", "head",
		"eye", "ball", "steam", "smoke", "fruit", "berry", "apple", "orange", "body"
	]:
		if low_id.find(kw) >= 0:
			return true
	return false


func _classify_node_roles() -> void:
	# 第一遍：识别带有发光子件的父壳体（如约定灯壳 lamp_frame + lamp_core，未来星托盘 future_s + fs_star）
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var kids: Array = rec["children"]
		for cid_raw in kids:
			var cid: String = str(cid_raw)
			if not nodes.has(cid):
				continue
			var crec: Dictionary = nodes[cid]
			var cmat: String = str(crec["mat"])
			if cmat == "glow" or (dynamic_ids.has(cid) and str(crec["shape"]) in ["heart", "star", "oval"]):
				rec["has_glow_child"] = true
				break

	# 第二遍：识别彩色灯壳、硬边光晕球与细分子材质（零新增着色器变体）
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var shape: String = str(rec["shape"])
		var mat_name: String = str(rec["mat"])
		var low_id: String = nid.to_lower()

		# 1. 识别半透明彩色灯壳（需保留固有色、限制自发光防冲白并增加实体外框线）
		var lamp_shell: bool = false
		if mat_name == "frost" and shape != "group":
			if bool(rec["has_glow_child"]):
				lamp_shell = true
			else:
				for lkw in ["lamp_frame", "lantern_frame", "lamp_shell", "lamp_shade", "lantern_shade", "lamp_case", "lamp_box", "lamp_cover", "lantern_case"]:
					if low_id.find(lkw) >= 0:
						lamp_shell = true
						break
				if not lamp_shell and dynamic_ids.has(nid) and shape == "box":
					if low_id.find("lamp") >= 0 or low_id.find("lantern") >= 0:
						lamp_shell = true
		rec["is_lamp_shell"] = lamp_shell

		# 2. 识别硬边半透明大球体光晕（如 lamp_halo），改为贴合柔光渐隐片
		var halo_orb: bool = false
		if shape == "oval" and (mat_name == "frost" or mat_name == "glow") and not lamp_shell:
			var is_explicit_halo: bool = false
			for hkw in ["halo", "aura", "bloom", "glare", "flare", "radiance", "glow_ring", "light_ring", "light_orb", "glow_sphere", "glow_orb"]:
				if low_id.find(hkw) >= 0:
					is_explicit_halo = true
					break
			var is_core_like: bool = low_id.find("core") >= 0 or low_id.find("bulb") >= 0 or low_id.find("flame") >= 0 or low_id.find("body") >= 0
			if is_explicit_halo and not is_core_like:
				halo_orb = true
			elif mat_name == "frost" and not _is_solid_prop_id(low_id):
				var col: Color = rec["init_color"]
				var rx: float = _sz_at(rec["size"], 0, 24.0)
				var ry: float = _sz_at(rec["size"], 1, 24.0)
				if col.v >= 0.78 and col.get_luminance() >= 0.66 and rx >= 28.0 and ry >= 28.0:
					var my_wp: Vector3 = node_world_design_pos(nid)
					for oid in nodes_order:
						if oid == nid:
							continue
						var orec: Dictionary = nodes[oid]
						var oshape: String = str(orec["shape"])
						if oshape == "group" or oshape == "card":
							continue
						var omat: String = str(orec["mat"])
						var olow: String = oid.to_lower()
						var o_is_emitter: bool = omat == "glow" or olow.find("lamp") >= 0 or olow.find("lantern") >= 0 or olow.find("bulb") >= 0 or olow.find("flame") >= 0 or olow.find("candle") >= 0
						if not o_is_emitter:
							continue
						var owp: Vector3 = node_world_design_pos(oid)
						if Vector2(my_wp.x, my_wp.y).distance_to(Vector2(owp.x, owp.y)) <= 26.0:
							var oext: Vector2 = _shape_half_extents(oshape, orec["size"], orec["rot_deg"])
							if rx >= oext.x * 1.32 and ry >= oext.y * 1.32:
								halo_orb = true
								break
		rec["is_halo_orb"] = halo_orb
		rec["sub_mat"] = _resolve_sub_material(rec)


func _id_has_any(text: String, keywords: Array) -> bool:
	if text == "":
		return false
	for kw_raw in keywords:
		var kw: String = str(kw_raw)
		if text.find(kw) >= 0:
			return true
	return false


func _resolve_sub_material(rec: Dictionary) -> String:
	var mat_name: String = str(rec["mat"])
	var shape: String = str(rec["shape"])
	var low_id: String = str(rec["id"]).to_lower()
	var low_pid: String = str(rec["parent"]).to_lower()
	var init_col: Color = rec.get("init_color", C_CREAM)

	if mat_name == "biscuit":
		if _id_has_any(low_id, ["cup", "mug", "milk", "tea", "bowl", "dish", "plate", "pot", "vase", "jar", "kettle", "bottle", "ceramic", "porcelain", "basin", "sink"]):
			return "ceramic"
		# 画纸、画卷、墙面、台面与板面优先保持洁净温润纸/墙面肌理，避免误入布纹或石纹
		if _id_has_any(low_id, ["paper", "scroll", "sketch", "canvas", "page", "letter", "note", "card", "book", "wall", "board", "frame", "counter", "barn_", "fan_p", "grid_line", "sign", "label", "menu", "diary"]):
			return "biscuit"
		if _id_has_any(low_id, ["cloud", "puff", "wool", "steam", "smoke", "cotton", "foam", "snow", "sheep", "lamb", "bunny", "rabbit", "fluff", "frost_"]) or _id_has_any(low_pid, ["cloud", "puff", "sheep", "bunny", "rabbit", "snow"]):
			return "cloud_soft"
		# 冬日冷色场景中的雪白圆岸/雪圈（如冰池雪岸）走柔绒雪质而非发灰素泥
		if mood_id == "cool" and shape == "oval" and init_col.v >= 0.90 and init_col.s <= 0.12:
			return "cloud_soft"
		if _id_has_any(low_id, ["curtain", "drape", "quilt", "blanket", "towel", "cloth", "pillow", "cushion", "mattress", "rug", "carpet", "sail", "tent", "apron", "scarf", "flag", "banner", "napkin", "bedsheet", "sleeve", "sock", "mitten", "glove", "ribbon"]) and not _id_has_any(low_id, ["rod", "rail", "bar", "pole", "rack", "hook", "ring", "clip", "frame", "mast"]):
			return "fabric"
		if _id_has_any(low_id, ["pebble", "stone", "rock", "earth", "soil", "mound", "dirt", "mud", "sand", "path", "road", "brick", "nest", "hay", "straw", "shell", "egg", "bread", "bun", "toast", "cookie", "cake", "dough", "crust"]):
			return "stone_earth"
		return "biscuit"
	if mat_name == "wood":
		if _id_has_any(low_id, ["trunk", "branch", "twig", "bark", "stump", "root", "log"]):
			return "bark"
		return "wood"
	if mat_name == "leaf":
		var is_tree_parent: bool = _id_has_any(low_pid, ["tree", "willow", "poplar", "pine", "oak", "bush", "crown", "shrub"])
		var is_small_bud_or_fruit: bool = _id_has_any(low_id, ["bud", "fruit", "berry", "apple", "peach", "flower", "petal"])
		if shape == "oval" and not is_small_bud_or_fruit and (_id_has_any(low_id, ["crown", "canopy", "tree_puff", "bush", "shrub", "hedge", "foliage", "treetop", "leaf_top"]) or is_tree_parent):
			return "foliage"
		if _id_has_any(low_id, ["hill", "slope", "bank", "grass", "meadow", "lawn", "field", "turf", "moss", "pasture", "yard", "ground"]):
			return "grass"
		return "leaf"
	if mat_name == "frost":
		if bool(rec["is_lamp_shell"]):
			return "lamp_shell"
		if _id_has_any(low_id, ["water", "stream", "river", "pond", "lake", "sea", "wave", "brook", "creek", "pool", "puddle", "ripple", "splash", "spray", "fountain"]):
			return "water"
		return "frost"
	if mat_name == "gummy":
		if _id_has_any(low_id, ["pot", "cup", "mug", "bowl", "vase", "jar", "kettle", "teapot"]):
			return "ceramic"
		if _id_has_any(low_id, ["barrel", "scope", "telescope", "pipe", "bell", "wheel", "ferrule", "boiler", "chimney", "cannon", "metal", "brass"]) or low_pid.find("scope") >= 0:
			return "lacquer_metal"
		return "gummy"
	return mat_name


func _stage_fit_xf() -> Transform3D:
	if absf(_stage_scale - 1.0) <= 0.0005 and absf(_stage_shift_y) <= 0.05:
		return Transform3D.IDENTITY
	var s: float = _stage_scale
	var off_x: float = STAGE_CENTER_X * (1.0 - s)
	var off_y: float = (720.0 - _stage_ref_y) * (1.0 - s) - _stage_shift_y
	return Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(off_x, off_y, 0.0))


func _apply_stage_pivot_transform() -> void:
	if _stage_pivot == null or not is_instance_valid(_stage_pivot):
		return
	_stage_pivot.transform = _stage_fit_xf()


func _map_stage_point_2d(p: Vector2, s: float, shift_y: float, ref_y: float) -> Vector2:
	return Vector2(
		STAGE_CENTER_X + (p.x - STAGE_CENTER_X) * s,
		ref_y + (p.y - ref_y) * s + shift_y
	)


func _compute_stage_vertical_fit(data: Dictionary) -> void:
	# 统一全局底部垂直安全留白：测量无变换下的舞台最高点与中央横幅带最低底缘（参照 000-end 的舒适留白比例）
	_stage_scale = 1.0
	_stage_shift_y = 0.0
	_stage_ref_y = STAGE_TARGET_MIN_TOP_Y
	_compress_base_y = 0.0

	var min_top_y: float = 1e9
	var center_max_bot_y: float = -1e9
	var found_any: bool = false

	# 预估步骤中放大的极限系数（如未来星 scale 到 1.12），避免通关后顶部逼近顶栏
	var max_scale_y_map: Dictionary = {}
	var steps_raw: Variant = data.get("steps", [])
	var steps_arr: Array = steps_raw if steps_raw is Array else []
	for st_raw in steps_arr:
		if not (st_raw is Dictionary):
			continue
		var effs_raw: Variant = (st_raw as Dictionary).get("effects", [])
		if effs_raw is Array:
			for ev_raw in (effs_raw as Array):
				if ev_raw is Dictionary:
					var ev: Dictionary = ev_raw
					if str(ev.get("op", "")) == "scale":
						var tid: String = str(ev.get("target", ""))
						var to_s: Vector3 = _scale_from(ev.get("to", [1.0, 1.0, 1.0]), Vector3.ONE)
						max_scale_y_map[tid] = maxf(float(max_scale_y_map.get(tid, 1.0)), absf(to_s.y))

	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var shape: String = str(rec["shape"])
		if shape == "group" or bool(rec["is_beam"]) or bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"]):
			continue
		var wp: Vector3 = node_world_design_pos(nid)
		var sc: Vector3 = rec["scale"]
		var future_sy: float = maxf(absf(sc.y), float(max_scale_y_map.get(nid, absf(sc.y))))
		var rx: float = float(rec["bound_rx"]) * absf(sc.x)
		var ry: float = float(rec["bound_ry"]) * future_sy
		var bot_ext: float = float(rec["bound_bottom"]) * absf(sc.y)
		var top_y: float = wp.y - ry
		var bot_y: float = wp.y + bot_ext
		min_top_y = minf(min_top_y, top_y)
		found_any = true

		# 识别会进入或紧贴底部「故事完成」横幅中央水平带（x∈[400, 880]）的舞台底缘；
		# 两侧窄桌腿（如 000 桌腿位于 x=358/894）自然跨过横幅两侧，不计入底框压迫
		var is_side_leg: bool = rx <= 26.0 and absf(wp.x - STAGE_CENTER_X) >= 215.0
		var overlaps_banner_band: bool = (wp.x + rx > 400.0) and (wp.x - rx < 880.0)
		if overlaps_banner_band and not is_side_leg:
			center_max_bot_y = maxf(center_max_bot_y, bot_y)

	if not found_any or center_max_bot_y <= STAGE_TARGET_MAX_BOTTOM_Y + 1.0:
		return

	var overflow: float = center_max_bot_y - STAGE_TARGET_MAX_BOTTOM_Y
	if _has_raw_drag_target:
		# 含裸数组 drag.to 坐标的关卡不整体移动舞台以保 100% 落点零偏差，改由底板视觉下缘压缩释放净空
		_compress_base_y = clampf(overflow, 0.0, 24.0)
		return

	var ref_y: float = STAGE_TARGET_MIN_TOP_Y
	var headroom: float = maxf(0.0, min_top_y - ref_y)
	var cand_scale: float = 1.0
	var cand_shift: float = 0.0
	if headroom >= overflow:
		cand_scale = 1.0
		cand_shift = -minf(overflow, 54.0)
	else:
		var span_h: float = maxf(120.0, center_max_bot_y - min_top_y)
		var avail_h: float = STAGE_TARGET_MAX_BOTTOM_Y - ref_y
		cand_scale = clampf(avail_h / span_h, 0.86, 1.0)
		var shift_for_top: float = -(min_top_y - ref_y) * cand_scale
		var shift_for_bot: float = STAGE_TARGET_MAX_BOTTOM_Y - (ref_y + (center_max_bot_y - ref_y) * cand_scale)
		cand_shift = clampf(maxf(shift_for_top, shift_for_bot), -68.0, 0.0)

	var safe_fit: Vector2 = _clamp_stage_fit_for_targets(data, cand_scale, cand_shift, ref_y, min_top_y)
	_stage_scale = safe_fit.x
	_stage_shift_y = safe_fit.y
	_stage_ref_y = ref_y
	_compute_rest_bounds()


func _clamp_stage_fit_for_targets(data: Dictionary, cand_scale: float, cand_shift: float, ref_y: float, stage_min_top_y: float = 1e9) -> Vector2:
	# 校对本关所有交互目标及四轴推拉终点，确保变换后严格停留在 [232,1048] × [134,562]（留足 QA 断言余量）
	var s: float = cand_scale
	var shift: float = cand_shift
	var steps_raw: Variant = data.get("steps", [])
	var steps_arr: Array = steps_raw if steps_raw is Array else []
	var check_pts: Array[Vector2] = []

	for st_raw in steps_arr:
		if not (st_raw is Dictionary):
			continue
		var st_d: Dictionary = st_raw
		var verb: String = str(st_d.get("verb", ""))
		var goal_raw: Variant = st_d.get("goal", {})
		if not (goal_raw is Dictionary):
			continue
		var goal: Dictionary = goal_raw
		match verb:
			"tap", "sweep":
				for lk in ["targets", "decoys"]:
					var arr_raw: Variant = goal.get(lk, [])
					if arr_raw is Array:
						for tid_raw in (arr_raw as Array):
							var tid: String = str(tid_raw)
							if nodes.has(tid):
								check_pts.append(node_screen_pos(tid))
			"drag":
				var items_raw: Variant = goal.get("items", [])
				if items_raw is Array:
					for it_raw in (items_raw as Array):
						if it_raw is Dictionary:
							var it_d: Dictionary = it_raw
							var sn: String = str(it_d.get("node", ""))
							if nodes.has(sn):
								check_pts.append(node_screen_pos(sn))
							var to_v: Variant = it_d.get("to", "")
							if to_v is String and nodes.has(str(to_v)):
								var to_p: Vector2 = node_screen_pos(str(to_v))
								if it_d.has("drop_offset") and it_d["drop_offset"] is Array:
									var off: Array = it_d["drop_offset"]
									if off.size() >= 2:
										to_p += Vector2(float(off[0]), float(off[1]))
								check_pts.append(to_p)
			"slide":
				var sn2: String = str(goal.get("node", ""))
				if nodes.has(sn2):
					var sp: Vector2 = node_screen_pos(sn2)
					check_pts.append(sp)
					var axis_s: String = str(goal.get("axis", "right"))
					var dist_v: float = clampf(float(goal.get("dist", 160.0)), 60.0, 420.0)
					var axis_v: Vector2 = Vector2.RIGHT
					match axis_s:
						"left":
							axis_v = Vector2.LEFT
						"up":
							axis_v = Vector2.UP
						"down":
							axis_v = Vector2.DOWN
					# 推拉行程按 _stage_scale 等比缩放，四轴缩放后终点等价于原始终点经舞台变换映射
					check_pts.append(sp + axis_v * dist_v)
			"dial":
				var dn: String = str(goal.get("node", ""))
				if nodes.has(dn):
					check_pts.append(node_screen_pos(dn))

	if check_pts.is_empty():
		return Vector2(s, shift)

	# 先校验全部目标及四轴终点的左右安全界；若回退为 s=1.0，后续 Y 界基于最终 s 统一重算
	var allow_scale: bool = true
	for pt: Vector2 in check_pts:
		var mx: float = STAGE_CENTER_X + (pt.x - STAGE_CENTER_X) * s
		if mx < 232.0 or mx > 1048.0:
			s = 1.0
			allow_scale = false
			break

	var min_mapped_y: float = 1e9
	var max_mapped_y: float = -1e9
	var min_raw_y: float = 1e9
	var max_raw_y: float = -1e9
	for pt: Vector2 in check_pts:
		var my: float = _map_stage_point_2d(pt, s, shift, ref_y).y
		min_mapped_y = minf(min_mapped_y, my)
		max_mapped_y = maxf(max_mapped_y, my)
		min_raw_y = minf(min_raw_y, pt.y)
		max_raw_y = maxf(max_raw_y, pt.y)

	if min_mapped_y < 134.0:
		var next_shift: float = minf(0.0, shift + (134.0 - min_mapped_y))
		var delta_y: float = next_shift - shift
		shift = next_shift
		min_mapped_y += delta_y
		max_mapped_y += delta_y

	# 仅当目标或向下推拉终点仍超过底栏界（y > 562）时，在顶界余量与安全缩放范围内收进底界
	if max_mapped_y > 562.0:
		var need_up: float = max_mapped_y - 562.0
		var top_slack: float = maxf(0.0, min_mapped_y - 134.0)
		var shift_slack: float = maxf(0.0, shift - (-68.0))
		var stage_top_y: float = ref_y + (stage_min_top_y - ref_y) * s + shift
		var stage_slack: float = maxf(0.0, stage_top_y - ref_y)
		var up_adj: float = minf(need_up, minf(top_slack, minf(shift_slack, stage_slack)))
		if up_adj > 0.0:
			shift -= up_adj
			min_mapped_y -= up_adj
			max_mapped_y -= up_adj

		if max_mapped_y > 562.0 and allow_scale and s > 0.86 and max_raw_y > ref_y + 1.0:
			var s_by_bot: float = (562.0 - shift - ref_y) / (max_raw_y - ref_y)
			var raw_span: float = max_raw_y - min_raw_y
			var s_by_span: float = (428.0 / raw_span) if raw_span > 428.0 else s
			var max_stage_span: float = 562.0 - ref_y
			var stage_span: float = (max_raw_y - stage_min_top_y) if (stage_min_top_y < 1e8 and stage_min_top_y > ref_y) else 0.0
			var s_by_stage: float = (max_stage_span / stage_span) if stage_span > max_stage_span else s
			var s_need: float = clampf(minf(s_by_bot, minf(s_by_span, s_by_stage)), 0.86, s)
			if s_need < s - 0.0005:
				var re_min_y: float = 1e9
				var x_ok: bool = true
				for pt: Vector2 in check_pts:
					var mp2: Vector2 = _map_stage_point_2d(pt, s_need, shift, ref_y)
					if mp2.x < 232.0 or mp2.x > 1048.0:
						x_ok = false
						break
					re_min_y = minf(re_min_y, mp2.y)
				if x_ok:
					s = s_need
					if re_min_y < 134.0:
						shift = minf(0.0, shift + (134.0 - re_min_y))
					if stage_min_top_y < 1e8 and stage_min_top_y > ref_y:
						var min_shift_for_top: float = -(stage_min_top_y - ref_y) * s
						if shift < min_shift_for_top:
							shift = minf(0.0, min_shift_for_top)
	return Vector2(s, shift)


func _detect_beam_node(nid: String, shape: String, mat_name: String, sz: Array, col: Color) -> bool:
	if not (shape in ["cone", "cyl"]):
		return false
	if not (mat_name in ["frost", "glow"]):
		return false
	var low_id: String = nid.to_lower()
	for kw in ["beam", "ray", "light_cone", "cone_light", "spotlight", "shaft", "searchlight", "glow_cone"]:
		if low_id.find(kw) >= 0:
			return true
	var bright: bool = col.v >= 0.76 and col.get_luminance() >= 0.68
	if not bright:
		return false
	if shape == "cone":
		var r: float = _sz_at(sz, 0, 24.0)
		var ch: float = _sz_at(sz, 1, 48.0)
		return ch >= 64.0 and r >= 24.0
	var tr: float = _sz_at(sz, 0, 18.0)
	var br: float = _sz_at(sz, 1, 18.0)
	var ch2: float = _sz_at(sz, 2, 48.0)
	var max_r: float = maxf(tr, br)
	return max_r >= 24.0 and ch2 >= 64.0 and absf(tr - br) >= max_r * 0.42


func _mark_subtree_dynamic(nid: String) -> void:
	dynamic_ids[nid] = true
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	var kids: Array = rec["children"]
	for cid_raw in kids:
		_mark_subtree_dynamic(str(cid_raw))


func _compute_rest_bounds() -> void:
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var shape: String = str(rec["shape"])
		var sz: Array = rec["size"]
		var ext: Vector2 = _shape_half_extents(shape, sz, rec["rot_deg"])
		rec["bound_rx"] = ext.x
		rec["bound_ry"] = ext.y
		rec["bound_bottom"] = ext.y
		rec["bound_depth"] = _shape_depth_extent(shape, sz)

	# 聚合 group 父节点对其子节点的水平/底部/厚度外接范围，用于真实接地影
	for i in range(nodes_order.size() - 1, -1, -1):
		var nid: String = nodes_order[i]
		var rec: Dictionary = nodes[nid]
		var kids: Array = rec["children"]
		if not kids.is_empty():
			var max_rx: float = float(rec["bound_rx"]) if str(rec["shape"]) != "group" else 18.0
			var max_bot: float = float(rec["bound_bottom"]) if str(rec["shape"]) != "group" else 12.0
			var max_dep: float = float(rec["bound_depth"]) if str(rec["shape"]) != "group" else 18.0
			for cid_raw in kids:
				var cid: String = str(cid_raw)
				if not nodes.has(cid):
					continue
				var crec: Dictionary = nodes[cid]
				var cpos: Vector3 = crec["pos"]
				var csc: Vector3 = crec["scale"]
				max_rx = maxf(max_rx, absf(cpos.x) + float(crec["bound_rx"]) * absf(csc.x))
				max_bot = maxf(max_bot, cpos.y + float(crec["bound_bottom"]) * absf(csc.y))
				max_dep = maxf(max_dep, absf(cpos.z) + float(crec["bound_depth"]) * absf(csc.z))
			rec["bound_rx"] = max_rx
			rec["bound_bottom"] = max_bot
			rec["bound_depth"] = max_dep

	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		var wp: Vector3 = node_world_design_pos(nid)
		rec["rest_screen_y"] = wp.y
		var is_top: bool = str(rec["parent"]) == ""
		var shape: String = str(rec["shape"])
		var mat_name: String = str(rec["mat"])
		var is_beam: bool = bool(rec["is_beam"])
		var is_fx_only: bool = is_beam or bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"])
		var sc_v: Vector3 = rec["scale"]
		var bottom_y: float = wp.y + float(rec["bound_bottom"]) * absf(sc_v.y) * _stage_scale
		var eff_rx: float = float(rec["bound_rx"]) * absf(sc_v.x) * _stage_scale
		var eff_ry: float = float(rec["bound_ry"]) * absf(sc_v.y) * _stage_scale
		var auto_sh: bool = is_top and shape != "card" and not is_fx_only and mat_name != "glow" and mat_name != "frost" and bottom_y >= 360.0 and wp.z >= -65.0
		var wall_sh: bool = is_top and shape == "box" and not is_fx_only and mat_name != "glow" and mat_name != "frost" and mat_name != "slot" and bottom_y < 360.0 and eff_rx >= 42.0 and eff_ry >= 28.0
		rec["shadow_auto"] = auto_sh
		rec["wall_shadow_auto"] = wall_sh


func _shape_depth_extent(shape: String, sz: Array) -> float:
	match shape:
		"box":
			return _sz_at(sz, 2, 32.0) * 0.5
		"oval":
			return _sz_at(sz, 2, 24.0)
		"cyl":
			return maxf(_sz_at(sz, 0, 18.0), _sz_at(sz, 1, 18.0))
		"cone":
			return _sz_at(sz, 0, 24.0)
		"capsule":
			return _sz_at(sz, 0, 10.0)
		"torus":
			return maxf(4.0, (_sz_at(sz, 1, 36.0) - _sz_at(sz, 0, 14.0)) * 0.5)
		"heart":
			return _sz_at(sz, 0, 24.0) * 0.46
		"star":
			return _sz_at(sz, 2, 14.0)
		"card":
			return 10.0
	return 16.0


func _shape_half_extents(shape: String, sz: Array, rot_deg: Vector3) -> Vector2:
	var rx: float = 24.0
	var ry: float = 24.0
	match shape:
		"group":
			return Vector2(20.0, 20.0)
		"box":
			rx = _sz_at(sz, 0, 48.0) * 0.5
			ry = _sz_at(sz, 1, 48.0) * 0.5
		"oval":
			rx = _sz_at(sz, 0, 24.0)
			ry = _sz_at(sz, 1, 24.0)
		"cyl":
			rx = maxf(_sz_at(sz, 0, 18.0), _sz_at(sz, 1, 18.0))
			ry = _sz_at(sz, 2, 48.0) * 0.5
		"cone":
			rx = _sz_at(sz, 0, 24.0)
			ry = _sz_at(sz, 1, 48.0) * 0.5
		"capsule":
			rx = _sz_at(sz, 0, 12.0)
			ry = _sz_at(sz, 1, 48.0) * 0.5
		"torus":
			var out_r: float = _sz_at(sz, 1, 36.0)
			rx = out_r
			ry = out_r * maxf(0.28, absf(cos(deg_to_rad(rot_deg.x))))
		"heart":
			var u: float = _sz_at(sz, 0, 24.0)
			rx = u * 0.92
			ry = u * 0.92
		"star":
			rx = _sz_at(sz, 0, 24.0)
			ry = _sz_at(sz, 1, 24.0)
		"card":
			rx = _sz_at(sz, 0, 80.0) * 0.5
			ry = _sz_at(sz, 1, 60.0) * 0.5
	# 若在屏幕上接近水平横放（|rz| 约 90°），交换近似宽高
	var rz_mod: float = absf(fmod(rot_deg.z, 180.0))
	if rz_mod > 45.0 and rz_mod < 135.0:
		var tmp: float = rx
		rx = ry
		ry = tmp
	return Vector2(rx, ry)


# ==============================================================================
# 内部：全局氛围转色、空气透视景深融合与夜间星辰（切页双保险自动还原）
# ==============================================================================

func _restore_stage_atmosphere() -> void:
	if _atmos_stage_ref != null and is_instance_valid(_atmos_stage_ref):
		if _atmos_stage_ref.back != null and is_instance_valid(_atmos_stage_ref.back):
			_atmos_stage_ref.back.modulate = Color.WHITE
			_atmos_stage_ref.back.self_modulate = Color.WHITE
	if _atmos_overlay != null and is_instance_valid(_atmos_overlay):
		var parent_n: Node = _atmos_overlay.get_parent()
		if parent_n != null:
			parent_n.remove_child(_atmos_overlay)
		_atmos_overlay.queue_free()
	_atmos_overlay = null
	_atmos_stage_ref = null
	_atmos_last_rect = Rect2()


func _apply_stage_atmosphere(stage) -> void:
	if stage == null or not is_instance_valid(stage):
		return
	_atmos_stage_ref = stage
	var back_tint: Color = _mood_back_modulate(mood_id)
	if stage.back != null and is_instance_valid(stage.back):
		stage.back.modulate = back_tint
		stage.back.self_modulate = Color.WHITE
		var back_parent: Node = stage.back.get_parent()
		if back_parent != null:
			var overlay: TextureRect = TextureRect.new()
			overlay.name = "story_atmos_overlay"
			overlay.texture = _get_mood_overlay_tex(stage, mood_id)
			overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			overlay.stretch_mode = TextureRect.STRETCH_SCALE
			overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			back_parent.add_child(overlay)
			back_parent.move_child(overlay, stage.back.get_index() + 1)
			_atmos_overlay = overlay
			_atmos_last_rect = Rect2()
			_sync_atmos_overlay_rect(stage)

	# 细调三点光与环境光色温，拉开前景精模玩具与背景的冷暖/明暗层次（切页由 stage.reset_mood 自动恢复）
	if stage.world_env != null and stage.lights.size() >= 3:
		match mood_id:
			"night":
				stage.world_env.ambient_light_color = Color("#a4b8e6")
				stage.world_env.ambient_light_energy = 0.34
				stage.lights[0].light_color = Color("#cfe2ff")
				stage.lights[0].light_energy = 0.66
				stage.lights[1].light_color = Color("#ffd982")
				stage.lights[1].light_energy = 0.60
				stage.lights[2].light_color = Color("#8fb6ff")
				stage.lights[2].light_energy = 0.26
			"sunset":
				stage.world_env.ambient_light_color = Color("#ffdcc8")
				stage.world_env.ambient_light_energy = 0.40
				stage.lights[0].light_color = Color("#ffc896")
				stage.lights[0].light_energy = 0.80
				stage.lights[1].light_color = Color("#ff9e6e")
				stage.lights[1].light_energy = 0.56
				stage.lights[2].light_color = Color("#f2c8e0")
				stage.lights[2].light_energy = 0.24
			"festival":
				stage.world_env.ambient_light_color = Color("#f5d6c8")
				stage.world_env.ambient_light_energy = 0.40
				stage.lights[0].light_color = Color("#ffd7a0")
				stage.lights[0].light_energy = 0.82
				stage.lights[1].light_color = Color("#ffaa70")
				stage.lights[1].light_energy = 0.58
				stage.lights[2].light_color = Color("#e8c4e4")
				stage.lights[2].light_energy = 0.24
			"sunny":
				stage.world_env.ambient_light_energy = 0.42
				stage.lights[0].light_energy = 0.80

	# 室外夜间/灯会背景补充极轻量远景星辰层（单网格 1 draw call，随 root_node 自动释放）
	var is_indoor: bool = backdrop_id in ["room", "desk"]
	if not is_indoor and mood_id in ["night", "festival"]:
		_build_night_stars(stage)


func _mood_back_modulate(mood: String) -> Color:
	match mood:
		"night":
			return Color("#465a96")
		"sunset":
			return Color("#e4aa93")
		"festival":
			return Color("#ba8ca6")
		"warm":
			return Color("#f6ece0")
		"cool":
			return Color("#dcebf8")
		_:
			return Color("#f2eee6")


func _get_mood_overlay_tex(stage, mood: String) -> GradientTexture2D:
	var mdict: Dictionary = stage.toys.meshes
	var key: String = "_satmos_" + mood
	if mdict.has(key):
		return mdict[key]
	var grad: Gradient = Gradient.new()
	match mood:
		"night":
			grad.offsets = PackedFloat32Array([0.0, 0.36, 0.68, 1.0])
			grad.colors = PackedColorArray([
				Color("#111a44", 0.76),
				Color("#1d2c66", 0.60),
				Color("#203160", 0.40),
				Color("#172348", 0.44)
			])
		"sunset":
			grad.offsets = PackedFloat32Array([0.0, 0.36, 0.70, 1.0])
			grad.colors = PackedColorArray([
				Color("#6d4785", 0.36),
				Color("#e07a6d", 0.30),
				Color("#f2aa6c", 0.18),
				Color("#7f4a44", 0.16)
			])
		"festival":
			grad.offsets = PackedFloat32Array([0.0, 0.40, 0.75, 1.0])
			grad.colors = PackedColorArray([
				Color("#351d54", 0.46),
				Color("#8f3b5c", 0.26),
				Color("#b86654", 0.18),
				Color("#4c2338", 0.22)
			])
		"warm":
			grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
			grad.colors = PackedColorArray([
				Color("#ffe4b8", 0.14),
				Color("#fff3e0", 0.08),
				Color("#8c5c3e", 0.09)
			])
		"cool":
			grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
			grad.colors = PackedColorArray([
				Color("#6faee2", 0.20),
				Color("#dff1ff", 0.09),
				Color("#5179a6", 0.11)
			])
		_:
			grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
			grad.colors = PackedColorArray([
				Color("#9fd0f5", 0.12),
				Color("#fff8eb", 0.07),
				Color("#6b5438", 0.06)
			])
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 16
	gtex.height = 64
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	mdict[key] = gtex
	return gtex


func _sync_atmos_overlay_rect(stage) -> void:
	if _atmos_overlay == null or not is_instance_valid(_atmos_overlay):
		return
	if stage == null or not is_instance_valid(stage):
		return
	var r: Rect2 = Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	var vp: Viewport = stage.get_viewport()
	if vp != null:
		r = Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	if stage.back != null and is_instance_valid(stage.back) and stage.back.size.x > 1.0 and stage.back.size.y > 1.0:
		var br: Rect2 = Rect2(stage.back.position, stage.back.size)
		r = r.merge(br)
	if not r.is_equal_approx(_atmos_last_rect):
		_atmos_last_rect = r
		_atmos_overlay.position = r.position
		_atmos_overlay.size = r.size


func _build_night_stars(stage) -> void:
	if root_node == null:
		return
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_snight_stars"):
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var star_specs: Array = [
			[258.0, 142.0, 5.4, 0.88], [326.0, 126.0, 4.4, 0.76], [392.0, 148.0, 5.2, 0.86],
			[512.0, 128.0, 4.2, 0.74], [614.0, 136.0, 5.4, 0.90], [748.0, 124.0, 4.5, 0.80],
			[868.0, 142.0, 5.6, 0.90], [964.0, 132.0, 4.6, 0.78], [1024.0, 156.0, 5.0, 0.84],
			[248.0, 208.0, 3.8, 0.62], [344.0, 224.0, 4.2, 0.65], [472.0, 188.0, 3.6, 0.58],
			[812.0, 194.0, 3.8, 0.64], [936.0, 218.0, 4.4, 0.68], [1032.0, 206.0, 3.8, 0.58],
			[682.0, 168.0, 4.0, 0.66]
		]
		for spec_raw in star_specs:
			var sp: Array = spec_raw
			var sx: float = float(sp[0])
			var sy: float = 720.0 - float(sp[1])
			var rad: float = float(sp[2])
			var alpha: float = float(sp[3])
			var base: int = pts.size()
			var c_center: Color = Color(1.0, 0.97, 0.84, alpha)
			var c_edge: Color = Color(0.86, 0.92, 1.0, 0.0)
			pts.append(Vector3(sx, sy, 0.0))
			nrms.append(Vector3(0.0, 0.0, 1.0))
			cols.append(c_center)
			for k in range(8):
				var ang: float = float(k) * PI * 0.25
				var r_k: float = rad * (1.28 if k % 2 == 0 else 0.42)
				pts.append(Vector3(sx + cos(ang) * r_k, sy - sin(ang) * r_k, 0.0))
				nrms.append(Vector3(0.0, 0.0, 1.0))
				cols.append(c_edge)
			for k in range(8):
				var a_i: int = base + 1 + k
				var b_i: int = base + 1 + ((k + 1) % 8)
				idx.append_array(PackedInt32Array([base, a_i, b_i]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_snight_stars"] = am
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.97, 0.88, 0.82 if mood_id == "night" else 0.42)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.vertex_color_use_as_albedo = true
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.render_priority = -2
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mdict["_snight_stars"]
	mi.material_override = smat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.0, -260.0)
	root_node.add_child(mi)
	_night_stars_node = mi
	_night_stars_mat = smat


func _tick_night_stars(t: float, motion: bool) -> void:
	if _night_stars_mat == null or _night_stars_node == null or not is_instance_valid(_night_stars_node):
		return
	var base_a: float = 0.84 if mood_id == "night" else 0.40
	var tw: float = (0.86 + 0.14 * sin(t * 2.1)) if motion else 0.92
	_night_stars_mat.albedo_color = Color(1.0, 0.97, 0.88, base_a * tw)


# ==============================================================================
# 内部：程序化微缩绘本 PBR 纹理工厂（零外部加载、总内存 < 90KB、永久复用）
# ==============================================================================

func _get_proc_tex(stage, kind: String) -> ImageTexture:
	var mdict: Dictionary = stage.toys.meshes
	var key: String = "_stex4_" + kind
	if mdict.has(key):
		return mdict[key]
	var is_halo: bool = kind in ["halo", "halo_star"]
	var sz: int = 64 if (is_halo or kind == "beam") else 128
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(sz * sz * 4)
	var idx: int = 0
	for y in range(sz):
		var fy: float = float(y) / float(sz)
		for x in range(sz):
			var fx: float = float(x) / float(sz)
			var r_f: float = 1.0
			var g_f: float = 1.0
			var b_f: float = 1.0
			var a_f: float = 1.0
			# 多方向非正交周期微颗粒（无网格痕迹、无缝平铺）
			var micro: float = (
				sin((fx * 5.0 + fy * 3.0) * TAU) * 0.34
				+ cos((fx * 7.0 - fy * 6.0) * TAU) * 0.33
				+ sin((fx * 11.0 + fy * 9.0) * TAU) * 0.33
			)
			match kind:
				"wood":
					# 温润手作实木纹：清晰舒展年轮带 + 细腻木纤维 + 暖焦糖色偏，正交视角清晰有层次
					var warp: float = sin(fx * TAU) * 0.068 + cos(fx * TAU * 2.0 + fy * TAU) * 0.028 + sin((fx * 3.0 - fy) * TAU) * 0.012
					var ring_w: float = sin((fy * 4.0 + warp) * TAU) * 0.5 + 0.5
					var ring_crisp: float = pow(sin((fy * 4.0 + warp) * TAU + 0.35) * 0.5 + 0.5, 2.2)
					var fiber1: float = sin((fy * 12.0 + warp * 1.5) * TAU) * 0.5 + 0.5
					var fiber2: float = sin((fy * 26.0 + warp * 1.9) * TAU) * 0.5 + 0.5
					var pore: float = pow(sin((fx * 4.0 + fy * 32.0 + warp * 1.8) * TAU) * 0.5 + 0.5, 4.0)
					var tone: float = 0.785 + ring_w * 0.095 + ring_crisp * 0.048 + fiber1 * 0.044 + fiber2 * 0.020 - pore * 0.018 + micro * 0.008
					var dark_k: float = clampf(1.0 - tone, 0.0, 0.28)
					r_f = clampf(tone * (1.028 + dark_k * 0.10), 0.74, 1.0)
					g_f = clampf(tone * (0.986 - dark_k * 0.07), 0.68, 1.0)
					b_f = clampf(tone * (0.930 - dark_k * 0.19), 0.58, 1.0)
				"bark":
					# 树干有机纵裂树皮肌理（沿轴向柔和起伏 + 温暖焦糖树皮沟，与家具漆木清晰区分）
					var b_warp: float = sin(fx * TAU * 2.0 + fy * TAU) * 0.055 + cos(fx * TAU * 3.0) * 0.026
					var ridge1: float = sin((fy * 7.0 + b_warp) * TAU) * 0.5 + 0.5
					var ridge2: float = pow(sin((fy * 14.0 - b_warp * 1.4) * TAU) * 0.5 + 0.5, 1.8)
					var knot: float = sin((fx * 3.0 + fy * 5.0) * TAU) * 0.5 + 0.5
					var bt: float = 0.775 + ridge1 * 0.105 + ridge2 * 0.068 + knot * 0.032 + micro * 0.012
					var bdk: float = clampf(1.0 - bt, 0.0, 0.28)
					r_f = clampf(bt * (1.024 + bdk * 0.08), 0.72, 1.0)
					g_f = clampf(bt * (0.982 - bdk * 0.06), 0.66, 1.0)
					b_f = clampf(bt * (0.924 - bdk * 0.16), 0.58, 1.0)
				"biscuit":
					# 洁净明亮的水彩画纸/绘本粉墙细肌理（彻底去除斜向灰脏网纹，仅留柔和纸纤维云雾与微纸齿）
					var p_cloud1: float = sin((fx * 2.0 + fy * 3.0) * TAU) * 0.5 + 0.5
					var p_cloud2: float = cos((fx * 3.0 - fy * 2.0) * TAU) * 0.5 + 0.5
					var tooth: float = sin((fx * 19.0 + fy * 7.0) * TAU) * 0.5 + 0.5
					var soft_f: float = 0.956 + p_cloud1 * 0.016 + p_cloud2 * 0.014 + tooth * 0.008 + micro * 0.007
					r_f = clampf(soft_f * 1.004, 0.94, 1.0)
					g_f = clampf(soft_f * 1.000, 0.93, 1.0)
					b_f = clampf(soft_f * 0.992, 0.92, 1.0)
				"fabric":
					# 温柔绘本棉麻织物肌理（细密正交经纬细纱 + 柔和布面垂褶起伏，零灰脏斜格子）
					var warp_f: float = sin(fx * 22.0 * TAU) * 0.5 + 0.5
					var weft_f: float = sin(fy * 22.0 * TAU) * 0.5 + 0.5
					var drape: float = sin((fx * 2.0 + sin(fy * TAU) * 0.16) * TAU) * 0.5 + 0.5
					var slub: float = cos((fx * 5.0 + fy * 3.0) * TAU) * 0.5 + 0.5
					var fv: float = 0.926 + (warp_f * 0.5 + weft_f * 0.5) * 0.022 + drape * 0.028 + slub * 0.014 + micro * 0.008
					r_f = clampf(fv * 1.006, 0.90, 1.0)
					g_f = clampf(fv * 0.997, 0.89, 1.0)
					b_f = clampf(fv * 0.986, 0.88, 1.0)
				"stone_earth":
					# 柔和手绘陶土/鹅卵石/暖砂土微肌理（自然有机斑驳，无任何格子条纹）
					var blot1: float = sin((fx * 3.0 + fy * 2.0) * TAU) * 0.5 + 0.5
					var blot2: float = cos((fx * 5.0 - fy * 4.0 + 0.7) * TAU) * 0.5 + 0.5
					var grit: float = pow(sin((fx * 13.0 + fy * 17.0) * TAU) * 0.5 + 0.5, 3.0)
					var sv: float = 0.898 + blot1 * 0.044 + blot2 * 0.032 - grit * 0.020 + micro * 0.012
					r_f = clampf(sv * 1.010, 0.85, 1.0)
					g_f = clampf(sv * 0.994, 0.84, 1.0)
					b_f = clampf(sv * 0.970, 0.81, 1.0)
				"cloud_soft":
					# 极洁净蓬松绘本绒云/冬雪/羊毛柔肌理（明亮通透不发灰）
					var plush1: float = sin((fx * 3.0 + fy * 2.0) * TAU) * 0.5 + 0.5
					var plush2: float = cos((fx * 5.0 - fy * 4.0) * TAU) * 0.5 + 0.5
					var sf: float = 0.962 + plush1 * 0.018 + plush2 * 0.014 + micro * 0.006
					r_f = clampf(sf * 1.002, 0.95, 1.0)
					g_f = clampf(sf * 1.000, 0.94, 1.0)
					b_f = clampf(sf * 0.996, 0.94, 1.0)
				"ceramic":
					# 温润釉面陶瓷微纹理（柔和顶部釉光过渡 + 极细腻手绘陶瓷微斑）
					var glaze_y: float = 0.5 + 0.5 * cos((fy - 0.22) * TAU)
					var glaze_hi: float = exp(-pow((fmod(fx * 1.0 + fy * 0.25, 1.0) - 0.30) / 0.16, 2.0))
					var speck: float = pow(sin((fx * 17.0 + fy * 23.0) * TAU) * 0.5 + 0.5, 6.0)
					var cer_v: float = 0.922 + glaze_y * 0.038 + glaze_hi * 0.042 - speck * 0.024 + micro * 0.005
					r_f = clampf(cer_v * 1.005, 0.89, 1.0)
					g_f = clampf(cer_v * 0.998, 0.88, 1.0)
					b_f = clampf(cer_v * 0.988, 0.87, 1.0)
				"gummy":
					# 精致糖果烤漆珐琅：柔润匀亮陶瓷烤漆感，去廉价硬塑料灰带
					var gloss_band: float = exp(-pow((fmod(fx + fy * 0.65, 1.0) - 0.28) / 0.26, 2.0))
					var soft_grad: float = sin((fx + fy * 0.8) * TAU) * 0.5 + 0.5
					var sheen: float = 0.944 + soft_grad * 0.026 + gloss_band * 0.028 + micro * 0.004
					r_f = clampf(sheen, 0.93, 1.0)
					g_f = clampf(sheen, 0.93, 1.0)
					b_f = clampf(sheen, 0.93, 1.0)
				"lacquer_metal":
					# 金属烤漆器物（望远镜/铁盒/金属漆件）：细腻微拉丝 + 清晰金属光泽过渡
					var brush_m: float = sin(fy * TAU * 28.0 + sin(fx * TAU) * 0.22) * 0.5 + 0.5
					var spec_band: float = exp(-pow((fmod(fx + fy * 0.55, 1.0) - 0.32) / 0.14, 2.0))
					var lm: float = 0.865 + brush_m * 0.046 + spec_band * 0.086 + micro * 0.005
					r_f = clampf(lm, 0.84, 1.0)
					g_f = clampf(lm * 1.002, 0.84, 1.0)
					b_f = clampf(lm * 1.008, 0.84, 1.0)
				"gold":
					# 高对比细腻拉丝黄铜/香槟金金属纹理（明暗反差鲜明不发暗褐）
					var brush: float = sin(fy * TAU * 34.0 + sin(fx * TAU) * 0.28) * 0.5 + 0.5
					var sheen_g: float = sin((fx * 1.0 + fy * 0.5) * TAU) * 0.5 + 0.5
					var hi_band: float = exp(-pow((fmod(fx + fy * 0.65, 1.0) - 0.32) / 0.13, 2.0))
					var dark_band: float = exp(-pow((fmod(fx + fy * 0.65, 1.0) - 0.72) / 0.18, 2.0))
					var m_val: float = 0.845 + brush * 0.050 + sheen_g * 0.048 + hi_band * 0.078 - dark_band * 0.036
					r_f = clampf(m_val * 1.020, 0.80, 1.0)
					g_f = clampf(m_val * 0.994, 0.78, 1.0)
					b_f = clampf(m_val * 0.942, 0.72, 1.0)
				"grass":
					# 绒感绘本草坡肌理（柔和暖阳斑驳与细草绒感，彻底告别西瓜竖条纹）
					var patch1: float = sin((fx * 2.0 + fy * 3.0) * TAU) * 0.5 + 0.5
					var patch2: float = cos((fx * 4.0 - fy * 3.0 + 0.9) * TAU) * 0.5 + 0.5
					var tuft_m: float = sin((fx * 11.0 + fy * 13.0) * TAU) * 0.5 + 0.5
					var gv: float = 0.892 + patch1 * 0.044 + patch2 * 0.036 + tuft_m * 0.020 + micro * 0.012
					var sun_k: float = clampf((patch1 * 0.6 + patch2 * 0.4), 0.0, 1.0)
					r_f = clampf(gv * lerpf(0.955, 1.020, sun_k), 0.84, 1.0)
					g_f = clampf(gv * 1.016, 0.88, 1.0)
					b_f = clampf(gv * lerpf(0.960, 0.915, sun_k), 0.80, 1.0)
				"foliage":
					# 树冠/灌木簇叶斑驳层次（错落圆润叶团受光斑 + 绿影层次，告别光滑绿球）
					var cl_a: float = sin((fx * 3.0 + fy * 4.0) * TAU) * 0.5 + 0.5
					var cl_b: float = cos((fx * 5.0 - fy * 5.0 + 0.6) * TAU) * 0.5 + 0.5
					var cl_c: float = sin((fx * 8.0 + fy * 7.0 + 1.2) * TAU) * 0.5 + 0.5
					var dapple_f: float = cl_a * 0.42 + cl_b * 0.36 + cl_c * 0.22
					var flv: float = 0.835 + dapple_f * 0.145 + micro * 0.016
					r_f = clampf(flv * lerpf(0.925, 1.028, dapple_f), 0.78, 1.0)
					g_f = clampf(flv * 1.022, 0.84, 1.0)
					b_f = clampf(flv * lerpf(0.970, 0.900, dapple_f), 0.76, 1.0)
				"leaf":
					# 精致植物叶片纹理（细腻人字叶脉与柔和叶面微斑，零竖条纹）
					var midrib: float = exp(-pow((fx - 0.5) / 0.055, 2.0)) * 0.055
					var feather: float = sin((absf(fx - 0.5) * 10.0 + fy * 6.0) * TAU) * 0.5 + 0.5
					var lamina: float = sin((fx * 3.0 - fy * 4.0) * TAU) * 0.5 + 0.5
					var lv: float = 0.885 + feather * 0.044 + lamina * 0.042 + midrib + micro * 0.012
					r_f = clampf(lv * 0.985, 0.84, 1.0)
					g_f = clampf(lv * 1.018, 0.88, 1.0)
					b_f = clampf(lv * 0.955, 0.82, 1.0)
				"frost":
					# 晶莹清透绘本玻璃：双条柔美 45° 斜反光带 + 边缘细腻玻璃折光亮边
					var diag: float = fmod(fx + fy, 1.0)
					var glint1: float = exp(-pow((diag - 0.25) / 0.068, 2.0))
					var glint2: float = exp(-pow((diag - 0.40) / 0.026, 2.0)) * 0.88
					var edge_d: float = minf(minf(fx, 1.0 - fx), minf(fy, 1.0 - fy))
					var edge_rim: float = (1.0 - smoothstep(0.0, 0.085, edge_d)) * 0.22
					var spark: float = clampf(glint1 * 0.30 + glint2 * 0.26 + edge_rim, 0.0, 0.48)
					var base_f: float = 0.82 + spark + micro * 0.008
					r_f = clampf(base_f, 0.80, 1.0)
					g_f = clampf(base_f * 1.014, 0.82, 1.0)
					b_f = clampf(base_f * 1.028, 0.84, 1.0)
					a_f = clampf(0.68 + spark * 0.72, 0.64, 1.0)
				"water":
					# 清透绘本小溪水面：错落柔和水平波纹高光 + 岸边微亮水花
					var w_warp: float = sin(fx * TAU * 2.0 + fy * TAU) * 0.08
					var rip1: float = exp(-pow((fmod(fy * 4.0 + w_warp + 1.0, 1.0) - 0.32) / 0.11, 2.0)) * (0.5 + 0.5 * sin(fx * TAU * 3.0))
					var rip2: float = exp(-pow((fmod(fy * 6.0 - w_warp + 1.0, 1.0) - 0.68) / 0.09, 2.0)) * (0.5 + 0.5 * cos(fx * TAU * 5.0 + 1.1))
					var foam: float = (1.0 - smoothstep(0.0, 0.14, minf(fy, 1.0 - fy))) * 0.22
					var shimmer_w: float = clampf(rip1 * 0.28 + rip2 * 0.22 + foam, 0.0, 0.44)
					var wb: float = 0.80 + shimmer_w + micro * 0.010
					r_f = clampf(wb * 0.94, 0.74, 1.0)
					g_f = clampf(wb * 1.01, 0.80, 1.0)
					b_f = clampf(wb * 1.05, 0.84, 1.0)
					a_f = clampf(0.76 + shimmer_w * 0.52, 0.74, 1.0)
				"beam":
					# 轴向柔和渐隐体积光束：V=0 为光源端，V=1 为远端完全羽化消失
					var start_soft: float = smoothstep(0.0, 0.14, fy)
					var end_fade: float = pow(clampf(1.0 - fy, 0.0, 1.0), 1.65)
					var shimmer: float = 0.92 + 0.08 * sin(fx * TAU * 3.0)
					r_f = 1.0
					g_f = 0.99
					b_f = 0.95
					a_f = clampf(start_soft * end_fade * shimmer, 0.0, 1.0)
				"halo", "halo_star":
					# 屏幕友好超柔和径向衰减暖光晕（边缘四次方自然归零，绝无圆圈硬边与冲白核心）
					var dx: float = (fx - 0.5) * 2.0
					var dy: float = (fy - 0.5) * 2.0
					var dist2: float = dx * dx + dy * dy
					var dist: float = sqrt(dist2)
					var r_n: float = clampf(dist, 0.0, 1.0)
					var falloff: float = pow(maxf(0.0, 1.0 - r_n * r_n), 2.6)
					var core: float = exp(-dist2 / 0.075) * 0.52
					var mid: float = exp(-dist2 / 0.24) * 0.36
					var outer: float = exp(-dist2 / 0.46) * 0.14
					var glow_v: float = clampf((core + mid + outer) * falloff, 0.0, 1.0)
					if kind == "halo_star":
						var ray_h: float = exp(-absf(dy) * 10.5) * exp(-absf(dx) * 2.8)
						var ray_v: float = exp(-absf(dx) * 10.5) * exp(-absf(dy) * 2.8)
						var ray_mix: float = (ray_h + ray_v) * 0.34 * falloff
						glow_v = clampf(glow_v + ray_mix, 0.0, 1.0)
					# 温暖奶油金过渡，降低蓝通道避免 Additive 叠加冲成惨白
					var core_k: float = clampf(core * 1.6, 0.0, 1.0)
					r_f = 1.0
					g_f = lerpf(0.88, 0.97, core_k)
					b_f = lerpf(0.66, 0.85, core_k)
					a_f = glow_v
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


# ==============================================================================
# 内部：10 种高品质三维玩具几何与 8 种材质构建（带 LRU 上限与 AtlasTexture 裁切）
# ==============================================================================

func _build_node_geometry(stage, kit: Dictionary, rec: Dictionary) -> void:
	var shape: String = str(rec["shape"])
	var piv: Node3D = rec["pivot"]
	if shape == "group":
		return

	var nid: String = str(rec["id"])
	var sz: Array = rec["size"]
	var mat_name: String = str(rec["mat"])
	var col: Color = rec["color"]
	var is_dyn: bool = dynamic_ids.has(nid)

	if shape == "card":
		_build_card_node(stage, kit, rec)
		return

	var is_beam: bool = bool(rec["is_beam"])
	var is_halo_orb: bool = bool(rec["is_halo_orb"])
	var is_pool: bool = bool(rec["is_light_pool"])
	var sub_mat: String = str(rec.get("sub_mat", mat_name))

	if is_halo_orb:
		# P0-2：彻底废弃硬边透明大球体光晕，改为贴合发光体形状、边缘四次方归零的屏幕友好软光晕片（零新增变体）
		var hmat: StandardMaterial3D = _make_glow_halo_mat(stage, false)
		hmat.render_priority = 0
		var hc: Color = _boost_lit_tint(col).lerp(Color("#ffd672"), 0.30)
		var ha: float = clampf(0.24 + clampf(float(rec["glow"]), 0.0, 1.2) * 0.12, 0.22, 0.38)
		hmat.albedo_color = Color(hc.r, hc.g, hc.b, ha)
		var wp_h: Vector3 = node_world_design_pos(nid)
		var host_info: Dictionary = _find_nearby_lamp_host(nid, wp_h)
		var rx_h: float = clampf(_sz_at(sz, 0, 34.0) * _stage_scale * 0.88, 18.0, 56.0)
		var ry_h: float = clampf(_sz_at(sz, 1, rx_h) * _stage_scale * 0.88, 18.0, 62.0)
		var back_off_z: float = 10.0
		if not host_info.is_empty():
			var h_rx: float = float(host_info["rx"])
			var h_ry: float = float(host_info["ry"])
			var h_dep: float = float(host_info["depth"])
			rx_h = clampf(h_rx * 1.72, 22.0, 54.0)
			ry_h = clampf(h_ry * 1.68, 22.0, 62.0)
			back_off_z = clampf(h_dep + 2.5, 8.0, 22.0)
		var safe_ext: Vector2 = _halo_neighbor_clearance(nid, wp_h, rx_h, ry_h, true)
		var inv_s: float = 1.0 / maxf(_stage_scale, 0.5)
		var target_world_z: float = _clamp_halo_behind_z(nid, wp_h, wp_h.z - back_off_z)
		var hmi: MeshInstance3D = MeshInstance3D.new()
		hmi.mesh = _ensure_unit_quad(stage)
		hmi.material_override = hmat
		hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hmi.position = Vector3(0.0, 0.0, (target_world_z - wp_h.z) * inv_s)
		hmi.scale = Vector3(safe_ext.x * 2.0 * inv_s, safe_ext.y * 2.0 * inv_s, 1.0)
		piv.add_child(hmi)
		rec["visual"] = hmi
		rec["dyn_mats"] = [hmat]
		return

	if is_pool:
		# P0-2：极扁台面/地面光斑改为柔和衰减暖光椭圆片，杜绝硬圆饼与底边过曝白团
		var pmat: StandardMaterial3D = _make_glow_halo_mat(stage, false)
		pmat.render_priority = 1
		var pc: Color = _boost_lit_tint(col).lerp(Color("#ffcf68"), 0.40)
		var pa: float = clampf(0.18 + clampf(float(rec["glow"]), 0.0, 1.4) * 0.11, 0.16, 0.32)
		pmat.albedo_color = Color(pc.r, pc.g, pc.b, pa)
		var r_p: float = clampf(maxf(_sz_at(sz, 0, 28.0), _sz_at(sz, 1, 28.0)), 14.0, 64.0)
		var pmi: MeshInstance3D = MeshInstance3D.new()
		pmi.mesh = _ensure_unit_quad(stage)
		pmi.material_override = pmat
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.scale = Vector3(r_p * 2.15, maxf(12.0, r_p * 0.56), 1.0)
		piv.add_child(pmi)
		rec["visual"] = pmi
		rec["dyn_mats"] = [pmat]
		return

	var mat: StandardMaterial3D
	var need_unique_mat: bool = is_dyn or bool(rec["is_lamp_shell"]) or bool(rec["has_glow_child"])
	if is_beam:
		mat = _make_beam_material(stage, col, float(rec["glow"])) if is_dyn else _get_static_beam_mat(stage, kit, col, float(rec["glow"]))
	else:
		mat = _make_material(stage, mat_name, col, float(rec["glow"]), sub_mat, rec) if need_unique_mat else _get_static_mat(stage, kit, mat_name, col, sub_mat)
	if is_dyn:
		rec["dyn_mats"] = [mat]

	match shape:
		"box":
			var w: float = clampf(_sz_at(sz, 0, 48.0), 4.0, 640.0)
			var h: float = clampf(_sz_at(sz, 1, 48.0), 4.0, 640.0)
			var d: float = clampf(_sz_at(sz, 2, 32.0), 4.0, 640.0)
			var y_comp_off: float = 0.0
			if _compress_base_y > 0.5 and str(rec["parent"]) == "" and w >= 260.0 and h >= 34.0 and not is_dyn:
				var wp_b: Vector3 = node_world_design_pos(nid)
				if wp_b.y + h * 0.5 > STAGE_TARGET_MAX_BOTTOM_Y + 1.0:
					var trim_y: float = minf(_compress_base_y, maxf(0.0, h - 24.0))
					if trim_y > 1.0:
						h -= trim_y
						y_comp_off = trim_y * 0.5
						rec["bottom_trim"] = trim_y
			var min_xy: float = minf(w, h)
			var raw_b: float = float(rec["bevel"])
			var is_plush_box: bool = sub_mat in ["fabric", "cloud_soft"]
			var is_crisp_panel: bool = (mat_name == "biscuit" and sub_mat == "biscuit" and w >= 160.0 and h >= 110.0 and d <= 38.0)
			# 按材质语义控制 XY 倒角与正面柔鼓度：纸墙利落圆润、实木挺括温润、织物/雪檐与糖果烤漆饱满柔软
			var max_ratio_xy: float = 0.40 if is_plush_box else (0.16 if is_crisp_panel else (0.28 if mat_name in ["wood", "slot"] else 0.38))
			var min_b_xy: float = minf(min_xy * 0.14, 4.0 if is_crisp_panel else (5.5 if mat_name == "wood" else (11.0 if is_plush_box else 7.5)))
			var soft_b: float = clampf(maxf(raw_b, min_b_xy), 1.0, maxf(1.0, min_xy * max_ratio_xy))
			var pillow_k: float = 0.035 if is_crisp_panel else (0.135 if is_plush_box else (0.105 if mat_name in ["gummy", "gold"] else 0.080))
			var bmesh: Mesh = _cached_box(stage, w, h, d, soft_b, pillow_k)
			var mi: MeshInstance3D = _add_mesh(piv, bmesh, mat)
			if y_comp_off > 0.01:
				mi.position.y = y_comp_off
			_decorate_node_details(stage, kit, rec, mi, is_dyn, Vector3(w, h, d))
			rec["visual"] = mi
		"oval":
			var rx: float = clampf(_sz_at(sz, 0, 24.0), 2.0, 320.0)
			var ry: float = clampf(_sz_at(sz, 1, 24.0), 2.0, 320.0)
			var rz: float = clampf(_sz_at(sz, 2, 24.0), 2.0, 320.0)
			var oval_mesh: Mesh = _pick_oval_mesh(stage, rec)
			var mi: MeshInstance3D = _add_mesh(piv, oval_mesh, mat)
			mi.scale = Vector3(rx, ry, rz)
			_decorate_node_details(stage, kit, rec, mi, is_dyn, Vector3(rx, ry, rz))
			var face_kind: String = str(rec.get("face", ""))
			if face_kind != "":
				StoryFaces.attach_face(stage, mi, face_kind, Vector3(rx, ry, rz))
			rec["visual"] = mi
		"cyl":
			var tr: float = clampf(_sz_at(sz, 0, 18.0), 2.0, 220.0)
			var br: float = clampf(_sz_at(sz, 1, 18.0), 2.0, 220.0)
			var ch: float = clampf(_sz_at(sz, 2, 48.0), 4.0, 480.0)
			var cmesh: Mesh = _cached_beam(stage, tr, br, ch) if is_beam else _cached_cyl(stage, tr, br, ch)
			var mi: MeshInstance3D = _add_mesh(piv, cmesh, mat)
			if is_beam:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				_decorate_node_details(stage, kit, rec, mi, is_dyn, Vector3(tr, br, ch))
			rec["visual"] = mi
		"cone":
			var r: float = clampf(_sz_at(sz, 0, 24.0), 2.0, 240.0)
			var ch: float = clampf(_sz_at(sz, 1, 48.0), 4.0, 420.0)
			var kmesh: Mesh = _cached_beam(stage, 2.5, r, ch) if is_beam else _cached_cone(stage, r, ch)
			var mi: MeshInstance3D = _add_mesh(piv, kmesh, mat)
			if is_beam:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				_decorate_node_details(stage, kit, rec, mi, is_dyn, Vector3(r, ch, 0.0))
			rec["visual"] = mi
		"capsule":
			var r: float = clampf(_sz_at(sz, 0, 10.0), 2.0, 120.0)
			var ch: float = clampf(_sz_at(sz, 1, 48.0), r * 2.0 + 0.5, 640.0)
			var cap_mesh: Mesh = _cached_capsule(stage, r, ch)
			var mi: MeshInstance3D = _add_mesh(piv, cap_mesh, mat)
			_decorate_node_details(stage, kit, rec, mi, is_dyn, Vector3(r, ch, 0.0))
			rec["visual"] = mi
		"torus":
			var ir: float = clampf(_sz_at(sz, 0, 14.0), 2.0, 178.0)
			var orad: float = clampf(_sz_at(sz, 1, 36.0), ir + 2.0, 200.0)
			var tmesh: Mesh = _cached_torus(stage, ir, orad)
			var mi: MeshInstance3D = _add_mesh(piv, tmesh, mat)
			# 与原 TorusMesh 坐标一致（默认平躺于 XZ 平面），绕 X 翻 90° 使其正对镜头（XY 平面）
			mi.rotation.x = PI * 0.5
			rec["visual"] = mi
		"heart":
			var unit: float = clampf(_sz_at(sz, 0, 24.0), 6.0, 140.0)
			var mi: MeshInstance3D = _add_mesh(piv, _ensure_story_heart(stage), mat)
			mi.scale = Vector3.ONE * unit
			rec["visual"] = mi
		"star":
			var rx: float = clampf(_sz_at(sz, 0, 24.0), 8.0, 120.0)
			var ry: float = clampf(_sz_at(sz, 1, rx), 8.0, 120.0)
			var rz: float = clampf(_sz_at(sz, 2, minf(rx, ry) * 0.55), 4.0, 120.0)
			var mi: MeshInstance3D = _add_mesh(piv, _ensure_story_star(stage), mat)
			mi.scale = Vector3(rx, ry, rz)
			rec["visual"] = mi
		_:
			var fallback_m: Mesh = _cached_box(stage, 48.0, 48.0, 32.0, 8.0)
			rec["visual"] = _add_mesh(piv, fallback_m, mat)


func _build_card_node(stage, kit: Dictionary, rec: Dictionary) -> void:
	var piv: Node3D = rec["pivot"]
	var nid: String = str(rec["id"])
	var sz: Array = rec["size"]
	var mat_name: String = str(rec["mat"])
	var cw: float = clampf(_sz_at(sz, 0, 100.0), 12.0, 640.0)
	var ch: float = clampf(_sz_at(sz, 1, 75.0), 12.0, 640.0)
	var is_illus: bool = str(rec["tex"]) == "illus"
	var need_frame: bool = is_illus or _card_illus_ids.has(nid)
	var tex: Texture2D = _fetch_card_texture(str(rec["tex"]), int(rec["card"]))
	var cmat: StandardMaterial3D = _make_card_material(mat_name, tex, is_illus)

	var holder: Node3D = Node3D.new()
	piv.add_child(holder)

	var frame_grp: Node3D = null
	if need_frame:
		# 5 层实体厚度的精装绘本拍立得故事相框卡（原画中心严格对齐 pivot 零偏移）
		frame_grp = Node3D.new()
		frame_grp.visible = is_illus
		holder.add_child(frame_grp)

		var pad_x: float = clampf(minf(cw, ch) * 0.10, 7.5, 14.0)
		var pad_top: float = pad_x
		var pad_bot: float = clampf(ch * 0.16, 12.0, 22.0)
		var fw: float = cw + pad_x * 2.0
		var fh: float = ch + pad_top + pad_bot
		var fy: float = (pad_top - pad_bot) * 0.5
		var ground_col: Color = palette.get("ground", Color("#d4874d"))
		var wood_col: Color = Color("#c88450").lerp(ground_col, 0.25)
		var accent_col: Color = palette.get("accent", C_HONEY)
		var primary_col: Color = palette.get("primary", C_CORAL)

		# 层 1：卡背柔和 3D 浮雕投影（复用宿主 shadow_tex，消除贴片悬浮感）
		if stage.shadow_tex != null:
			var sh_mat: StandardMaterial3D = _get_card_shadow_mat(stage, kit)
			var sh_mi: MeshInstance3D = MeshInstance3D.new()
			sh_mi.mesh = _ensure_unit_quad(stage)
			sh_mi.material_override = sh_mat
			sh_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sh_mi.position = Vector3(4.0, fy - 6.0, -10.5)
			sh_mi.scale = Vector3(fw + 36.0, fh + 36.0, 1.0)
			frame_grp.add_child(sh_mi)

		# 层 2：厚实暖木底托壳（真实 Z 厚度 + 柔和外框边）
		var back_mesh: Mesh = _cached_box(stage, fw + 6.0, fh + 6.0, 11.0, minf(14.0, pad_x * 1.15))
		var back_mi: MeshInstance3D = _add_mesh(frame_grp, back_mesh, _get_static_mat(stage, kit, "wood", wood_col))
		back_mi.position = Vector3(0.0, fy - 2.5, -4.0)

		# 层 3：奶油绘本厚卡纸主框（拍立得宽底边装帧感）
		var card_mesh: Mesh = _cached_box(stage, fw, fh, 8.0, minf(11.5, pad_x * 0.95))
		var card_mi: MeshInstance3D = _add_mesh(frame_grp, card_mesh, _get_static_mat(stage, kit, "biscuit", Color("#fff8ea")))
		card_mi.position = Vector3(0.0, fy, 1.0)

		# 层 4：精致暖金内嵌镶边画窗（充足 Z 厚度使四角圆润柔和并与画芯贴合）
		var rim_mesh: Mesh = _cached_box(stage, cw + 5.5, ch + 5.5, 5.2, 2.4)
		var rim_mi: MeshInstance3D = _add_mesh(frame_grp, rim_mesh, _get_static_mat(stage, kit, "gold", Color("#f5bf58")))
		rim_mi.position = Vector3(0.0, 0.0, 3.2)

		# 层 5a：顶部主题软糖书签挂扣 + 底白边三颗小金珠装饰
		var tab_w: float = clampf(cw * 0.24, 24.0, 46.0)
		var tab_mesh: Mesh = _cached_box(stage, tab_w, 8.5, 4.5, 3.2)
		var tab_mi: MeshInstance3D = _add_mesh(frame_grp, tab_mesh, _get_static_mat(stage, kit, "gummy", accent_col))
		tab_mi.position = Vector3(0.0, fy + fh * 0.5 - 1.5, 5.8)

		var bead_mesh: Mesh = _ensure_story_ball(stage)
		var gold_mat: StandardMaterial3D = _get_static_mat(stage, kit, "gold", C_HONEY)
		var pri_mat: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", primary_col)
		var bead_y: float = -ch * 0.5 - pad_bot * 0.52
		var bead_sp: float = clampf(cw * 0.09, 10.0, 16.0)
		for bi in [-1, 0, 1]:
			var b_mi: MeshInstance3D = _add_mesh(frame_grp, bead_mesh, pri_mat if bi == 0 else gold_mat)
			b_mi.position = Vector3(float(bi) * bead_sp, bead_y, 5.6)
			var br: float = 3.0 if bi == 0 else 2.2
			b_mi.scale = Vector3(br, br, br * 0.65)

	# 层 5b：圆角裁切原画画面层（非 illus 图标自动切回透明 QuadMesh）
	var face_mi: MeshInstance3D = MeshInstance3D.new()
	face_mi.mesh = _ensure_card_rrect(stage) if is_illus else _ensure_unit_quad(stage)
	face_mi.material_override = cmat
	face_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face_mi.position = Vector3(0.0, 0.0, 6.2 if is_illus else 0.0)
	face_mi.scale = Vector3(cw, ch, 1.0)
	holder.add_child(face_mi)

	rec["visual"] = holder
	rec["card_face"] = face_mi
	rec["card_frame"] = frame_grp
	rec["card_size"] = Vector2(cw, ch)
	rec["dyn_mats"] = [cmat]


func _add_mesh(parent: Node3D, mesh: Mesh, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _ensure_ball(stage) -> SphereMesh:
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("ball"):
		var s: SphereMesh = SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 24
		s.rings = 12
		mdict["ball"] = s
	return mdict["ball"]


func _ensure_unit_quad(stage) -> QuadMesh:
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("nav_unit_quad"):
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		mdict["nav_unit_quad"] = q
	return mdict["nav_unit_quad"]


func _ensure_unit_bevel_box(stage) -> ArrayMesh:
	# 单位共享细微装饰条（用于极细凹槽阴线，零占用 _mesh_lru）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("story_unit_trim_box"):
		mdict["story_unit_trim_box"] = _build_beveled_box_mesh(Vector3(1.0, 1.0, 1.0), 0.04, 1.0, 0.0)
	return mdict["story_unit_trim_box"]


func _ensure_unit_cyl(stage) -> ArrayMesh:
	# 单位共享装饰平滑柱（供木柱柱箍、蝴蝶触角杆、金属箍复用，零占用 _mesh_lru）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("story_unit_trim_cyl"):
		var profile: Array = [
			[0.0, -0.5, 0.0, -1.0, 1.0, 1.0],
			[0.84, -0.5, 0.0, -1.0, 1.0, 1.0],
			[0.96, -0.42, 0.707, -0.707, 0.92, 1.0],
			[1.0, -0.32, 1.0, 0.0, 0.84, 1.0],
			[1.0, 0.32, 1.0, 0.0, 0.16, 1.0],
			[0.96, 0.42, 0.707, 0.707, 0.08, 1.0],
			[0.84, 0.5, 0.0, 1.0, 0.0, 1.0],
			[0.0, 0.5, 0.0, 1.0, 0.0, 1.0]
		]
		mdict["story_unit_trim_cyl"] = _build_lathe_mesh(profile, 20, 1.0, 0.08, true)
	return mdict["story_unit_trim_cyl"]


func _ensure_unit_torus(stage) -> ArrayMesh:
	# 单位共享轻量圆环（主半径 0.5、管半径 0.10，默认正对 XY 平面，零占用 _mesh_lru）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("story_unit_trim_torus"):
		var maj_r: float = 0.5
		var min_r: float = 0.10
		var maj_segs: int = 20
		var min_segs: int = 10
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
				uvs.append(Vector2(u_f * 2.0, v_f))
				var hole_ao: float = lerpf(0.82, 1.02, cv * 0.5 + 0.5)
				var vc: Color = _ao_vertex_color(n_v.y, n_v.z, 0.08)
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
		mdict["story_unit_trim_torus"] = am
	return mdict["story_unit_trim_torus"]


func _ensure_unit_rim_frame(stage) -> ArrayMesh:
	# 单位中空四边立体镶边框（外径 1.0×1.0×1.0、框厚 0.075，单 draw call 零遮挡中心，零占用 _mesh_lru）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("story_unit_rim_frame"):
		var t_bar: float = 0.075
		var bars: Array = [
			[Vector3(0.0, 0.5 - t_bar * 0.5, 0.0), Vector3(1.0, t_bar, 1.0)],
			[Vector3(0.0, -0.5 + t_bar * 0.5, 0.0), Vector3(1.0, t_bar, 1.0)],
			[Vector3(-0.5 + t_bar * 0.5, 0.0, 0.0), Vector3(t_bar, 1.0 - t_bar * 2.0, 1.0)],
			[Vector3(0.5 - t_bar * 0.5, 0.0, 0.0), Vector3(t_bar, 1.0 - t_bar * 2.0, 1.0)]
		]
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var faces: Array = [
			[Vector3(0, 0, 1), Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
			[Vector3(0, 0, -1), Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)],
			[Vector3(0, 1, 0), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)],
			[Vector3(0, -1, 0), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1)],
			[Vector3(-1, 0, 0), Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)],
			[Vector3(1, 0, 0), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1)]
		]
		for bar_raw in bars:
			var bar: Array = bar_raw
			var bc: Vector3 = bar[0]
			var bs: Vector3 = bar[1]
			var bh: Vector3 = bs * 0.5
			for f_raw in faces:
				var f: Array = f_raw
				var fn: Vector3 = f[0]
				var base_i: int = pts.size()
				var u_coords: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)]
				for vi in range(4):
					var c_sign: Vector3 = f[vi + 1]
					var vp: Vector3 = bc + Vector3(c_sign.x * bh.x, c_sign.y * bh.y, c_sign.z * bh.z)
					pts.append(vp)
					nrms.append(fn)
					uvs.append(u_coords[vi])
					var bot_ao: float = (1.0 - smoothstep(-0.5, 0.05, vp.y)) * 0.16
					cols.append(_ao_vertex_color(clampf(vp.y * 1.4 + fn.y * 0.35, -1.0, 1.0), fn.z, 0.09, bot_ao))
				idx.append_array(PackedInt32Array([base_i, base_i + 1, base_i + 2, base_i, base_i + 2, base_i + 3]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["story_unit_rim_frame"] = am
	return mdict["story_unit_rim_frame"]


func _pick_oval_mesh(stage, rec: Dictionary) -> Mesh:
	# 带立体五官的头部必须严格使用标准单位球，确保 StoryFaces 球面贴合零偏移
	if str(rec.get("face", "")) != "":
		return _ensure_story_ball(stage)
	var low_id: String = str(rec["id"]).to_lower()
	var low_pid: String = str(rec["parent"]).to_lower()
	var mat_name: String = str(rec["mat"])
	var sub_mat: String = str(rec.get("sub_mat", mat_name))
	if low_id.find("wing") >= 0 and (low_pid.find("butterfly") >= 0 or low_pid.find("bf") >= 0 or low_id.begins_with("bf_") or low_id.find("butterfly") >= 0):
		var pos_v: Vector3 = rec["pos"]
		var is_left: bool = low_id.ends_with("_l") or low_id.find("left") >= 0 or pos_v.x < -1.0
		return _ensure_story_wing_mesh(stage, is_left)
	if mat_name == "leaf":
		if sub_mat == "foliage":
			return _ensure_story_foliage_puff(stage)
		var rx_o: float = _sz_at(rec["size"], 0, 24.0)
		var ry_o: float = _sz_at(rec["size"], 1, 24.0)
		if sub_mat == "grass" and rx_o >= 55.0:
			return _ensure_story_hill_mound(stage)
		if sub_mat == "leaf" and _id_has_any(low_id, ["leaf", "bud", "sprout", "mint", "petal", "blade"]):
			if rx_o > ry_o * 1.25:
				return _ensure_story_leaf_blade(stage, true)
			if ry_o > rx_o * 1.25:
				return _ensure_story_leaf_blade(stage, false)
	if mat_name != "slot" and (low_id.find("cloud") >= 0 or low_pid.find("cloud") >= 0 or low_id.find("puff") >= 0):
		var is_face_part: bool = low_id.find("eye") >= 0 or low_id.find("mouth") >= 0 or low_id.find("nose") >= 0 or low_id.find("cheek") >= 0
		if not is_face_part:
			return _ensure_story_cloud_puff(stage)
	return _ensure_story_ball(stage)


func _decorate_node_details(stage, kit: Dictionary, rec: Dictionary, mi: MeshInstance3D, is_dyn: bool, dims: Vector3) -> void:
	# 全局程序化次级结构细节增强（300 关通用、零关卡硬编码、全部复用共享单位网格与静态材质缓存）
	var shape: String = str(rec["shape"])
	var mat_name: String = str(rec["mat"])
	var sub_mat: String = str(rec.get("sub_mat", mat_name))
	var col: Color = rec["init_color"]
	var rot_v: Vector3 = rec["rot_deg"]
	var low_id: String = str(rec["id"]).to_lower()
	var low_pid: String = str(rec["parent"]).to_lower()
	var u_box: ArrayMesh = _ensure_unit_bevel_box(stage)
	var u_cyl: ArrayMesh = _ensure_unit_cyl(stage)
	var u_tor: ArrayMesh = _ensure_unit_torus(stage)
	var u_rim: ArrayMesh = _ensure_unit_rim_frame(stage)
	var u_ball: ArrayMesh = _ensure_story_ball(stage)

	if shape == "box":
		var w: float = dims.x
		var h: float = dims.y
		var d: float = dims.z
		var is_clip: bool = low_id.find("clip") >= 0 or low_id.find("pin") >= 0 or low_id.find("clasp") >= 0

		# 1. 彩色玻璃灯壳（如约定灯四色框）：外围实体烤漆细边框 + 顶部小金挂环，点亮后依然四色立体清晰
		if bool(rec["is_lamp_shell"]) and w >= 24.0 and h >= 24.0:
			var rim_c: Color = col.darkened(0.14)
			var rim_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", rim_c)
			var rim_mi: MeshInstance3D = _add_mesh(mi, u_rim, rim_m)
			rim_mi.position = Vector3(0.0, 0.0, d * 0.24)
			rim_mi.scale = Vector3(w + 2.5, h + 2.5, maxf(6.0, d * 0.56))
			var gold_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f2be52"))
			var ring_mi: MeshInstance3D = _add_mesh(mi, u_tor, gold_m)
			ring_mi.position = Vector3(0.0, h * 0.5 + 2.2, 0.0)
			ring_mi.scale = Vector3(11.0, 11.0, 10.0)
			return

		# 2. 彩夹/木夹（含动态夹子）：夹口凹缝 + 中腰暖金弹簧横条 + 奶油暖白立体小爱心徽标
		if is_clip and w >= 20.0 and w <= 56.0 and h >= 22.0 and h <= 58.0:
			var spring_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f2be52"))
			var slit_m: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.36))
			var heart_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", Color("#fff6e4"))
			var band: MeshInstance3D = _add_mesh(mi, u_box, spring_m)
			band.position = Vector3(0.0, h * 0.05, 0.4)
			band.scale = Vector3(w + 2.4, 4.4, d + 2.0)
			var grip: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "gummy", col.lightened(0.18)))
			grip.position = Vector3(0.0, h * 0.34, d * 0.5 + 0.6)
			grip.scale = Vector3(w * 0.66, 3.2, 2.0)
			var slit: MeshInstance3D = _add_mesh(mi, u_box, slit_m)
			slit.position = Vector3(0.0, -h * 0.36, d * 0.5 + 0.6)
			slit.scale = Vector3(w * 0.72, 2.8, 2.2)
			var emblem: MeshInstance3D = _add_mesh(mi, _ensure_story_heart(stage), heart_m)
			emblem.position = Vector3(0.0, -h * 0.02, d * 0.5 + 2.4)
			emblem.scale = Vector3.ONE * clampf(minf(w, h) * 0.22, 5.2, 8.2)
			return

		# 3. 推拉窗玻璃与清透流水面
		if mat_name == "frost":
			if sub_mat == "water" and w >= 72.0 and h <= 26.0:
				# 柔和圆润贴水光波纹（替代原先凸出的白塑料方块条，保留通透水感）
				var foam_m: StandardMaterial3D = _get_static_mat(stage, kit, "frost", col.lerp(Color("#e8fcff"), 0.55), "water")
				var rip_xs: Array[float] = [-0.30, 0.02, 0.32]
				var rip_ws: Array[float] = [22.0, 26.0, 20.0]
				for ri in range(3):
					var rmi: MeshInstance3D = _add_mesh(mi, u_ball, foam_m)
					var ry_off: float = h * 0.24 if ri == 1 else h * 0.14
					var rz_off: float = d * 0.44
					rmi.position = Vector3(w * rip_xs[ri], ry_off, rz_off)
					rmi.scale = Vector3(minf(rip_ws[ri], w * 0.13), 1.6, 2.0)
			elif sub_mat == "frost" and d <= 16.0 and w >= 46.0 and h >= 46.0:
				var sash_m: StandardMaterial3D = _get_static_mat(stage, kit, "wood", Color("#f2dec0"))
				var frame_mi: MeshInstance3D = _add_mesh(mi, u_rim, sash_m)
				frame_mi.position = Vector3(0.0, 0.0, 0.5)
				frame_mi.scale = Vector3(w + 1.0, h + 1.0, d + 1.6)
				var mbar_v: MeshInstance3D = _add_mesh(mi, u_box, sash_m)
				mbar_v.position = Vector3(0.0, 0.0, d * 0.5 + 0.4)
				mbar_v.scale = Vector3(2.8, h - 8.0, 2.0)
				var mbar_h: MeshInstance3D = _add_mesh(mi, u_box, sash_m)
				mbar_h.position = Vector3(0.0, 0.0, d * 0.5 + 0.4)
				mbar_h.scale = Vector3(w - 8.0, 2.8, 2.0)
			return

		if mat_name == "wood":
			# 4. 木板桥/木条板（含动态木板如 plank_1..3）：圆润铜木榫钉 + 木板暗缝 + 底托边
			if w >= 56.0 and w <= 148.0 and h >= 10.0 and h <= 26.0 and d >= 22.0:
				var peg_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#e2ab54"))
				var seam_m: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.30))
				var peg_x: float = maxf(12.0, w * 0.37)
				for sx in [-1.0, 1.0]:
					var pmi: MeshInstance3D = _add_mesh(mi, u_ball, peg_m)
					pmi.position = Vector3(peg_x * float(sx), h * 0.5 + 0.6, d * 0.24)
					pmi.scale = Vector3(3.0, 1.8, 3.0)
					var pmi_f: MeshInstance3D = _add_mesh(mi, u_ball, peg_m)
					pmi_f.position = Vector3(peg_x * float(sx), 0.0, d * 0.5 + 0.6)
					pmi_f.scale = Vector3(2.4, 2.4, 1.2)
				var seam_mi: MeshInstance3D = _add_mesh(mi, u_box, seam_m)
				seam_mi.position = Vector3(0.0, -h * 0.28, d * 0.5 + 0.5)
				seam_mi.scale = Vector3(maxf(16.0, w - 10.0), 2.0, 1.6)
			elif not is_dyn and absf(rot_v.z) < 12.0:
				# 5. 大型水平木桌/长台/地板/门廊横梁（顶压边+细暗槽+底收边；仅对明确桌台类家具添加细腻木榫钉，不误给屋檐/窗框打黑点）
				if w >= 130.0 and h >= 18.0 and h <= 98.0 and d >= 30.0:
					var cap_h: float = clampf(h * 0.25, 4.5, 10.0)
					var cap_col: Color = col.lerp(Color("#f4cfa0"), 0.24)
					var cap_mi: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "wood", cap_col))
					cap_mi.position = Vector3(0.0, h * 0.5 - cap_h * 0.38, 1.0)
					cap_mi.scale = Vector3(minf(646.0, w + 4.5), cap_h, minf(246.0, d + 4.0))
					var groove_col: Color = col.darkened(0.28)
					var groove_mi: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "wood", groove_col))
					groove_mi.position = Vector3(0.0, h * 0.5 - cap_h * 0.96, d * 0.5 + 0.5)
					groove_mi.scale = Vector3(maxf(20.0, w - 10.0), 2.2, 1.6)
					var bot_trim: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "wood", col.darkened(0.22)))
					bot_trim.position = Vector3(0.0, -h * 0.5 + 2.0, d * 0.5 + 0.4)
					bot_trim.scale = Vector3(maxf(20.0, w - 6.0), 3.2, 1.6)
					var is_furniture_slab: bool = _id_has_any(low_id, ["desk", "table", "base", "terrace", "bench", "shelf", "ledge", "floor", "stage", "ranch", "counter"]) and not _id_has_any(low_id, ["eave", "roof", "win_", "sill", "beam", "frame", "hill_"])
					if is_furniture_slab:
						var peg_mat: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.22))
						var peg_xs: Array[float] = [-w * 0.44, w * 0.44]
						if w >= 380.0:
							peg_xs.append(-w * 0.19)
							peg_xs.append(w * 0.19)
						for px in peg_xs:
							var peg: MeshInstance3D = _add_mesh(mi, u_ball, peg_mat)
							peg.position = Vector3(px, -h * 0.08, d * 0.5 + 0.7)
							peg.scale = Vector3(2.2, 2.2, 1.1)
				# 6. 竖立木桌腿/方柱：上下接合暗箍与脚垫 + 纵向饰槽
				elif h >= 48.0 and w <= 52.0 and d >= 24.0:
					var dark_w: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.26))
					var top_collar: MeshInstance3D = _add_mesh(mi, u_box, dark_w)
					top_collar.position = Vector3(0.0, h * 0.5 - 3.5, 0.4)
					top_collar.scale = Vector3(w + 2.5, 6.0, d + 2.5)
					var foot_pad: MeshInstance3D = _add_mesh(mi, u_box, dark_w)
					foot_pad.position = Vector3(0.0, -h * 0.5 + 4.0, 0.4)
					foot_pad.scale = Vector3(w + 3.2, 7.2, d + 3.2)
					var vline: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "wood", col.darkened(0.20)))
					vline.position = Vector3(0.0, 0.0, d * 0.5 + 0.5)
					vline.scale = Vector3(2.4, h - 22.0, 1.6)
				# 7. 大型木质窗框/画板：中空立体内嵌镶边 + 四角圆润铜木榫角钉
				elif w >= 120.0 and h >= 85.0 and d <= 38.0:
					var rim_w: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.24))
					var f_mi: MeshInstance3D = _add_mesh(mi, u_rim, rim_w)
					f_mi.position = Vector3(0.0, 0.0, d * 0.5 + 0.5)
					f_mi.scale = Vector3(w - 2.0, h - 2.0, 3.4)
					var nail_mat: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#e4ae56"))
					var ox: float = maxf(8.0, w * 0.5 - 6.5)
					var oy: float = maxf(8.0, h * 0.5 - 6.5)
					for sx in [-1.0, 1.0]:
						for sy in [-1.0, 1.0]:
							var nmi: MeshInstance3D = _add_mesh(mi, u_ball, nail_mat)
							nmi.position = Vector3(ox * float(sx), oy * float(sy), d * 0.5 + 1.8)
							nmi.scale = Vector3(3.0, 3.0, 1.5)
		elif mat_name == "gummy" and absf(rot_v.z) < 12.0:
			# 8. 烤漆盒/邮筒/底座箱/储物箱/长款洗漱柜：底托收口 + 顶暗槽/镶边 + 立体边框（零挡中心）
			if w >= 44.0 and w <= 185.0 and h >= 34.0 and h <= 145.0 and d >= 20.0:
				var trim_h: float = clampf(h * 0.13, 4.5, 8.5)
				var dark_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", col.darkened(0.22))
				var trim_mi: MeshInstance3D = _add_mesh(mi, u_box, dark_m)
				trim_mi.position = Vector3(0.0, -h * 0.5 + trim_h * 0.46, 0.4)
				trim_mi.scale = Vector3(w + 3.2, trim_h, d + 3.0)
				var top_lip: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "gummy", col.lightened(0.14)))
				top_lip.position = Vector3(0.0, h * 0.5 - 2.4, d * 0.42)
				top_lip.scale = Vector3(maxf(16.0, w - 16.0), 3.0, 3.2)
				var rim_accent: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f0be5c")) if (low_id.find("box") >= 0 or low_id.find("crate") >= 0 or low_id.find("mb_") >= 0 or low_id.find("chest") >= 0) else _get_static_mat(stage, kit, "gummy", col.darkened(0.15))
				var box_rim: MeshInstance3D = _add_mesh(mi, u_rim, rim_accent)
				box_rim.position = Vector3(0.0, 0.0, d * 0.5 + 0.4)
				box_rim.scale = Vector3(w - 6.0, h - 6.0, 2.4)
				var is_chest: bool = low_id.find("box") >= 0 or low_id.find("crate") >= 0 or low_id.find("chest") >= 0 or low_id.find("case") >= 0
				if is_chest and low_id.find("lid") < 0:
					var clasp: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "gold", Color("#f6c558")))
					clasp.position = Vector3(0.0, h * 0.30, d * 0.5 + 1.8)
					clasp.scale = Vector3(clampf(w * 0.18, 12.0, 20.0), 8.5, 4.2)
			elif _id_has_any(low_id, ["cabinet", "dresser", "cupboard", "drawer"]) and w >= 240.0 and h >= 44.0 and h <= 130.0 and d >= 40.0:
				var base_trim_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", col.darkened(0.18))
				var groove_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", col.darkened(0.24))
				var knob_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f4c45c"))
				var top_g: MeshInstance3D = _add_mesh(mi, u_box, groove_m)
				top_g.position = Vector3(0.0, h * 0.5 - 3.2, d * 0.5 + 0.4)
				top_g.scale = Vector3(w - 12.0, 2.6, 1.8)
				var toe_k: MeshInstance3D = _add_mesh(mi, u_box, base_trim_m)
				toe_k.position = Vector3(0.0, -h * 0.5 + 4.5, 0.4)
				toe_k.scale = Vector3(w + 2.4, 7.2, d + 2.0)
				var split_l: MeshInstance3D = _add_mesh(mi, u_box, groove_m)
				split_l.position = Vector3(0.0, 0.0, d * 0.5 + 0.5)
				split_l.scale = Vector3(2.4, h - 18.0, 1.6)
				for kx in [-0.26, 0.26]:
					var k_mi: MeshInstance3D = _add_mesh(mi, u_ball, knob_m)
					k_mi.position = Vector3(w * float(kx), 2.0, d * 0.5 + 2.2)
					k_mi.scale = Vector3(5.2, 5.2, 3.2)
		elif mat_name == "biscuit" and sub_mat == "fabric" and absf(rot_v.z) < 16.0:
			# 9. 布料织物细分静态细节（仅限明确布料语义：窗帘软褶、被毯毛巾压边与针脚、靠垫滚边与扣眼）
			if _id_has_any(low_id, ["curtain", "drape"]) and w >= 90.0 and h >= 80.0:
				var pleat_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", col.lightened(0.05), "fabric")
				var hem_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", col.darkened(0.11), "fabric")
				for px_f in [-0.34, -0.12, 0.12, 0.34]:
					var fold_mi: MeshInstance3D = _add_mesh(mi, u_cyl, pleat_m)
					fold_mi.position = Vector3(w * float(px_f), 0.0, d * 0.5 + 0.8)
					fold_mi.scale = Vector3(clampf(w * 0.042, 4.5, 9.5), h - 10.0, 2.6)
				var bot_hem: MeshInstance3D = _add_mesh(mi, u_box, hem_m)
				bot_hem.position = Vector3(0.0, -h * 0.5 + 5.0, d * 0.5 + 1.0)
				bot_hem.scale = Vector3(w - 6.0, 3.6, 2.0)
			elif _id_has_any(low_id, ["quilt", "blanket", "towel"]) and w >= 52.0 and h >= 12.0:
				var hem_c: Color = col.lerp(Color("#fff8ec"), 0.55) if col.get_luminance() < 0.72 else col.darkened(0.14)
				var stitch_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", hem_c, "fabric")
				if h >= 24.0:
					var piping_q: MeshInstance3D = _add_mesh(mi, u_box, _get_static_mat(stage, kit, "biscuit", col.darkened(0.14), "fabric"))
					piping_q.position = Vector3(0.0, -h * 0.5 + 3.2, d * 0.5 + 0.5)
					piping_q.scale = Vector3(w - 10.0, 2.4, 1.8)
				var st_cnt: int = clampi(floori(w / 26.0), 3, 6)
				var st_span: float = maxf(24.0, w - 26.0)
				var st_y: float = (-h * 0.5 + 7.2) if h >= 24.0 else 0.0
				for si in range(st_cnt):
					var sf_u: float = lerpf(-0.5, 0.5, float(si) / float(maxi(1, st_cnt - 1)))
					var dash: MeshInstance3D = _add_mesh(mi, u_box, stitch_m)
					dash.position = Vector3(sf_u * st_span, st_y, d * 0.5 + 0.7)
					dash.scale = Vector3(8.5, 2.2, 1.5)
			elif _id_has_any(low_id, ["cushion", "pillow", "mattress", "pad", "bench"]) and w >= 64.0 and h <= 68.0 and d >= 20.0:
				var piping_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", col.darkened(0.15), "fabric")
				var piping: MeshInstance3D = _add_mesh(mi, u_box, piping_m)
				piping.position = Vector3(0.0, -h * 0.28, d * 0.5 + 0.5)
				piping.scale = Vector3(w - 8.0, 2.6, 2.0)
				if h <= 34.0 and not _id_has_any(low_id, ["pillow", "mattress"]):
					var btn_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#e8ba68"))
					for b_off in [-0.28, 0.0, 0.28]:
						var bm: MeshInstance3D = _add_mesh(mi, u_ball, btn_m)
						bm.position = Vector3(w * float(b_off), h * 0.5 + 0.5, 0.0)
						bm.scale = Vector3(2.8, 1.6, 2.8)
		return

	if shape == "cyl":
		var tr: float = dims.x
		var br: float = dims.y
		var ch: float = dims.z
		var max_r: float = maxf(tr, br)

		# 10. 望远镜镜筒：三段香槟金金属箍环 + 后端目镜圈 + 侧面调焦旋钮轮
		var is_scope_tube: bool = low_id.find("barrel") >= 0 or low_id.find("tube") >= 0 or low_pid.find("scope") >= 0 or low_id.find("telescope") >= 0
		if is_scope_tube and low_id.find("ring") < 0 and ch >= 46.0:
			var brass_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#efc05a"))
			var dark_m2: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", Color("#4e5c78"), "lacquer_metal")
			for frac in [-0.36, 0.02, 0.34]:
				var f_v: float = float(frac)
				var rr_f: float = lerpf(br, tr, f_v + 0.5)
				var ring_c: MeshInstance3D = _add_mesh(mi, u_cyl, brass_m)
				ring_c.position = Vector3(0.0, ch * f_v, 0.0)
				ring_c.scale = Vector3(rr_f + 2.0, 6.2, rr_f + 2.0)
			# 后端细目镜圈（靠近 br 端即 -Y 端）
			var eye_c: MeshInstance3D = _add_mesh(mi, u_cyl, dark_m2)
			eye_c.position = Vector3(0.0, -ch * 0.5 - 3.5, 0.0)
			eye_c.scale = Vector3(br * 0.78, 8.0, br * 0.78)
			# 侧面可爱圆润调焦旋钮轮
			var knob: MeshInstance3D = _add_mesh(mi, u_cyl, brass_m)
			knob.position = Vector3(0.0, -ch * 0.16, lerpf(br, tr, 0.34) + 3.8)
			knob.rotation.x = PI * 0.5
			knob.scale = Vector3(6.2, 4.6, 6.2)
			return

		# 11. 三脚架云台：顶部承托鞍座与侧面锁紧小旋钮
		if low_id.find("tripod_head") >= 0 or low_id.find("gimbal") >= 0:
			var dark_g: StandardMaterial3D = _get_static_mat(stage, kit, "gold", col.darkened(0.22))
			var saddle: MeshInstance3D = _add_mesh(mi, u_box, dark_g)
			saddle.position = Vector3(0.0, ch * 0.38, 0.0)
			saddle.scale = Vector3(max_r * 2.4, 7.0, max_r * 1.9)
			var screw: MeshInstance3D = _add_mesh(mi, u_ball, _get_static_mat(stage, kit, "gummy", Color("#f06452")))
			screw.position = Vector3(0.0, ch * 0.18, max_r + 3.2)
			screw.scale = Vector3(4.2, 4.2, 3.0)
			return

		# 12. 陶瓷奶杯/茶杯/漱口杯：杯口圆润釉环 + 内腔（漱口杯走洁净深内釉，饮品杯走乳白液面）+ 弧形杯耳 + 装饰腰带与星标
		var is_cup: bool = low_id.find("cup") >= 0 or low_id.find("mug") >= 0 or low_id.find("milk") >= 0 or low_id.find("tea") >= 0
		if is_cup and ch >= 14.0 and ch <= 70.0 and max_r <= 42.0:
			var glaze_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", Color("#fffdf6"), "ceramic")
			var is_wash_cup: bool = low_id.find("tooth") >= 0 or low_id.find("brush") >= 0 or low_id.find("wash") >= 0
			var inner_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", col.darkened(0.24), "ceramic") if is_wash_cup else _get_static_mat(stage, kit, "biscuit", Color("#fff4da"), "ceramic")
			var stripe_c: Color = palette.get("sky", Color("#6dc4f2"))
			if stripe_c.v < 0.45 or stripe_c.s < 0.16:
				stripe_c = Color("#6dc4f2")
			var stripe_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", stripe_c, "ceramic")
			var rim_ring: MeshInstance3D = _add_mesh(mi, u_tor, glaze_m)
			rim_ring.position = Vector3(0.0, ch * 0.5 - 1.2, 0.0)
			rim_ring.rotation.x = PI * 0.5
			rim_ring.scale = Vector3(tr * 2.02, tr * 2.02, clampf(tr * 1.15, 16.0, 28.0))
			var liquid: MeshInstance3D = _add_mesh(mi, u_cyl, inner_m)
			liquid.position = Vector3(0.0, ch * 0.5 - (1.4 if is_wash_cup else 0.5), 0.0)
			liquid.scale = Vector3(tr * 0.84, 1.8, tr * 0.84)
			var ear: MeshInstance3D = _add_mesh(mi, u_tor, glaze_m)
			ear.position = Vector3(max_r + 2.2, 0.0, 0.0)
			ear.scale = Vector3(clampf(ch * 0.46, 9.0, 18.0), clampf(ch * 0.52, 10.0, 20.0), clampf(ch * 0.42, 14.0, 22.0))
			var belt: MeshInstance3D = _add_mesh(mi, u_cyl, stripe_m)
			belt.position = Vector3(0.0, -ch * 0.06, 0.0)
			belt.scale = Vector3(lerpf(br, tr, 0.44) + 0.9, clampf(ch * 0.22, 4.2, 8.0), lerpf(br, tr, 0.44) + 0.9)
			var star_dot: MeshInstance3D = _add_mesh(mi, _ensure_story_star(stage), _get_static_mat(stage, kit, "gold", Color("#ffd052")))
			star_dot.position = Vector3(0.0, -ch * 0.06, lerpf(br, tr, 0.44) + 2.2)
			star_dot.scale = Vector3(4.2, 4.2, 2.2)
			return

		# 13. 花盆/陶罐/笔筒：外翻陶土卷沿 + 盆身细饰线
		var is_pot: bool = low_id.find("pot") >= 0 or low_id.find("jar") >= 0 or low_id.find("vase") >= 0
		if is_pot and ch >= 14.0 and ch <= 115.0:
			var lip_m: StandardMaterial3D = _get_static_mat(stage, kit, mat_name, col.lightened(0.12), "ceramic")
			var lip: MeshInstance3D = _add_mesh(mi, u_cyl, lip_m)
			lip.position = Vector3(0.0, ch * 0.5 - 2.6, 0.0)
			lip.scale = Vector3(tr + 2.6, 5.4, tr + 2.6)
			var band_p: MeshInstance3D = _add_mesh(mi, u_cyl, _get_static_mat(stage, kit, "biscuit", Color("#fff1d6"), "ceramic"))
			band_p.position = Vector3(0.0, 0.0, 0.0)
			band_p.scale = Vector3(lerpf(br, tr, 0.5) + 0.9, 3.2, lerpf(br, tr, 0.5) + 0.9)
			return

		# 13b. 蜡笔/彩铅：两圈经典纸套饰环，提升画具辨识度
		if _id_has_any(low_id, ["crayon", "pencil"]) and ch >= 44.0 and max_r <= 24.0:
			var wrap_m: StandardMaterial3D = _get_static_mat(stage, kit, "biscuit", Color("#fff7e4"), "biscuit")
			var acc_c: Color = palette.get("primary", C_CORAL)
			var stripe_w: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", acc_c)
			for wy in [-0.26, 0.26]:
				var w_r: float = lerpf(br, tr, float(wy) + 0.5)
				var band_c: MeshInstance3D = _add_mesh(mi, u_cyl, wrap_m)
				band_c.position = Vector3(0.0, ch * float(wy), 0.0)
				band_c.scale = Vector3(w_r + 0.8, 7.5, w_r + 0.8)
				var accent_c: MeshInstance3D = _add_mesh(mi, u_cyl, stripe_w)
				accent_c.position = Vector3(0.0, ch * float(wy), 0.0)
				accent_c.scale = Vector3(w_r + 1.0, 2.8, w_r + 1.0)
			return

		if mat_name == "wood" and not is_dyn and absf(rot_v.z) < 28.0:
			# 14a. 树干：严禁套建筑黄铜柱箍与柱础，仅在直立粗树干底端加柔和自然树根过渡环
			if sub_mat == "bark":
				if low_id.find("trunk") >= 0 and ch >= 60.0 and max_r <= 40.0:
					var root_m: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.16), "bark")
					var root_base: MeshInstance3D = _add_mesh(mi, u_cyl, root_m)
					root_base.position = Vector3(0.0, -ch * 0.5 + 4.5, 0.0)
					root_base.scale = Vector3(br * 1.24, 8.5, br * 1.24)
				return
			# 14b. 画卷卷轴木杆：两端配温润香槟金卷轴端帽，而非建筑柱础
			if _id_has_any(low_id, ["scroll", "roller"]) and ch >= 60.0 and max_r <= 24.0:
				var finial_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#ecc05e"))
				for sy_e in [-1.0, 1.0]:
					var cap_r: float = tr if float(sy_e) > 0.0 else br
					var cap_e: MeshInstance3D = _add_mesh(mi, u_cyl, finial_m)
					cap_e.position = Vector3(0.0, float(sy_e) * (ch * 0.5 - 3.5), 0.0)
					cap_e.scale = Vector3(cap_r + 2.0, 7.5, cap_r + 2.0)
				return
			# 14c. 建筑木柱/亭柱/护栏柱/灯柱：严格按语义匹配，避免误给树干或无关零件加金箍
			if ch >= 68.0 and max_r <= 34.0 and _id_has_any(low_id, ["post", "pillar", "column", "pole", "stand", "rail", "pavilion", "porch", "arch", "fence", "gate"]):
				var band_mat: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#e2aa54"))
				var base_wood: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.24))
				var top_band: MeshInstance3D = _add_mesh(mi, u_cyl, band_mat)
				top_band.position = Vector3(0.0, ch * 0.5 - 12.0, 0.0)
				top_band.scale = Vector3(tr + 2.0, 6.0, tr + 2.0)
				var bot_band: MeshInstance3D = _add_mesh(mi, u_cyl, band_mat)
				bot_band.position = Vector3(0.0, -ch * 0.5 + 14.0, 0.0)
				bot_band.scale = Vector3(br + 2.0, 6.0, br + 2.0)
				var plinth: MeshInstance3D = _add_mesh(mi, u_cyl, base_wood)
				plinth.position = Vector3(0.0, -ch * 0.5 + 4.0, 0.0)
				plinth.scale = Vector3(br + 4.4, 8.0, br + 4.4)
				if _id_has_any(low_id, ["post", "pillar", "rail"]) and low_id.find("pavilion") < 0:
					var cap_b: MeshInstance3D = _add_mesh(mi, u_ball, _get_static_mat(stage, kit, "wood", col.lightened(0.12)))
					cap_b.position = Vector3(0.0, ch * 0.5 + 2.2, 0.0)
					cap_b.scale = Vector3(tr + 2.2, tr * 0.58 + 2.0, tr + 2.2)
			# 15. 矮粗圆木凳/小圆边桌/奖台底座：顶沿亮木叠盘 + 底沿深木托圈 + 暖铜细腰箍
			elif max_r >= 20.0 and ch >= 10.0 and ch <= 105.0:
				var top_rim: MeshInstance3D = _add_mesh(mi, u_cyl, _get_static_mat(stage, kit, "wood", col.lightened(0.16)))
				top_rim.position = Vector3(0.0, ch * 0.5 - 2.2, 0.0)
				top_rim.scale = Vector3(tr + 2.4, 4.8, tr + 2.4)
				var bot_rim: MeshInstance3D = _add_mesh(mi, u_cyl, _get_static_mat(stage, kit, "wood", col.darkened(0.24)))
				bot_rim.position = Vector3(0.0, -ch * 0.5 + 2.6, 0.0)
				bot_rim.scale = Vector3(br + 2.6, 5.2, br + 2.6)
				if ch >= 36.0:
					var waist_r: float = lerpf(br, tr, 0.52)
					var waist: MeshInstance3D = _add_mesh(mi, u_cyl, _get_static_mat(stage, kit, "gold", Color("#dfa752")))
					waist.position = Vector3(0.0, 0.0, 0.0)
					waist.scale = Vector3(waist_r + 1.4, 3.6, waist_r + 1.4)
		return

	if shape == "cone":
		var r_cone: float = dims.x
		var h_cone: float = dims.y
		# 15b. 屋顶/凉亭顶：圆润檐口压边圈 + 小巧圆顶宝珠，告别生硬三角锥
		if low_id.find("roof") >= 0 and r_cone >= 48.0 and h_cone >= 32.0:
			var eave_m: StandardMaterial3D = _get_static_mat(stage, kit, mat_name, col.darkened(0.18))
			var eave_ring: MeshInstance3D = _add_mesh(mi, u_cyl, eave_m)
			eave_ring.position = Vector3(0.0, -h_cone * 0.5 + 2.6, 0.0)
			eave_ring.scale = Vector3(r_cone + 2.8, 5.6, r_cone + 2.8)
			var top_kn_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f2c258")) if mat_name == "gummy" else _get_static_mat(stage, kit, "wood", col.lightened(0.16))
			var top_kn: MeshInstance3D = _add_mesh(mi, u_ball, top_kn_m)
			top_kn.position = Vector3(0.0, h_cone * 0.5 + 1.2, 0.0)
			top_kn.scale = Vector3(clampf(r_cone * 0.068, 5.2, 8.5), clampf(r_cone * 0.056, 4.4, 7.2), clampf(r_cone * 0.068, 5.2, 8.5))
		# 15c. 锥形灯罩：开口边缘加暖金黄铜口环与灯座顶帽，清晰标示灯罩光口与朝向
		elif low_id.find("shade") >= 0 and low_id.find("tree") < 0 and r_cone >= 16.0 and h_cone >= 24.0:
			var brass_s: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f4c85c"))
			var mouth_r: MeshInstance3D = _add_mesh(mi, u_cyl, brass_s)
			mouth_r.position = Vector3(0.0, -h_cone * 0.5 + 2.4, 0.0)
			mouth_r.scale = Vector3(r_cone + 1.8, 5.0, r_cone + 1.8)
			var cap_s: MeshInstance3D = _add_mesh(mi, u_cyl, brass_s)
			cap_s.position = Vector3(0.0, h_cone * 0.5 - 2.0, 0.0)
			cap_s.scale = Vector3(maxf(4.5, r_cone * 0.30), 5.0, maxf(4.5, r_cone * 0.30))
		return

	if shape == "capsule":
		var r_cap: float = dims.x
		var h_cap: float = dims.y

		# 16. 蝴蝶躯干：小圆头 + 纤巧圆头小触角
		if low_pid.find("butterfly") >= 0 or low_pid.find("bf") >= 0 or low_id == "bf_body":
			var has_ant: bool = false
			var pid_s: String = str(rec["parent"])
			if pid_s != "" and nodes.has(pid_s):
				var p_rec: Dictionary = nodes[pid_s]
				var kids: Array = p_rec["children"]
				for kid_raw in kids:
					var lk: String = str(kid_raw).to_lower()
					if lk.find("antenna") >= 0 or lk.find("feeler") >= 0:
						has_ant = true
						break
			if not has_ant:
				var stem_mat: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.18))
				var tip_mat: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#ffd464"))
				var top_y: float = h_cap * 0.5 - r_cap * 0.25
				var head_mi: MeshInstance3D = _add_mesh(mi, u_ball, _get_static_mat(stage, kit, "gummy", Color("#ffdf78")))
				head_mi.position = Vector3(0.0, top_y + 1.2, 1.0)
				head_mi.scale = Vector3(r_cap * 1.15, r_cap * 1.10, r_cap * 1.05)
				for side_i in [-1.0, 1.0]:
					var sd: float = float(side_i)
					var stem: MeshInstance3D = _add_mesh(mi, u_cyl, stem_mat)
					stem.position = Vector3(sd * 4.4, top_y + 6.4, 0.8)
					stem.rotation.z = -sd * 0.42
					stem.scale = Vector3(1.15, 11.5, 1.15)
					var tip: MeshInstance3D = _add_mesh(mi, u_ball, tip_mat)
					tip.position = Vector3(sd * 7.2, top_y + 11.8, 1.2)
					tip.scale = Vector3(2.4, 2.4, 2.0)
			return

		# 17. 大型胶囊邮筒/罐体/复古储物箱（如 g299 的 post_body）：底部底座盘 + 顶帽香槟金腰箍 + 顶冠金珠
		if mat_name == "gummy" and r_cap >= 24.0 and h_cap >= 64.0 and absf(rot_v.z) < 20.0:
			var dark_base: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", col.darkened(0.24))
			var gold_trim: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#f2be52"))
			var base_disc: MeshInstance3D = _add_mesh(mi, u_cyl, dark_base)
			base_disc.position = Vector3(0.0, -h_cap * 0.5 + 8.0, 0.0)
			base_disc.scale = Vector3(r_cap + 3.2, 14.0, r_cap + 3.2)
			var bot_line: MeshInstance3D = _add_mesh(mi, u_cyl, gold_trim)
			bot_line.position = Vector3(0.0, -h_cap * 0.5 + 16.5, 0.0)
			bot_line.scale = Vector3(r_cap + 1.4, 3.6, r_cap + 1.4)
			var crown_y: float = maxf(6.0, h_cap * 0.5 - r_cap)
			var crown_band: MeshInstance3D = _add_mesh(mi, u_cyl, gold_trim)
			crown_band.position = Vector3(0.0, crown_y, 0.0)
			crown_band.scale = Vector3(r_cap + 1.8, 5.4, r_cap + 1.8)
			var finial: MeshInstance3D = _add_mesh(mi, u_ball, gold_trim)
			finial.position = Vector3(0.0, h_cap * 0.5 + 2.8, 0.0)
			finial.scale = Vector3(6.2, 5.2, 6.2)
			return

		# 18. 三脚架腿/凳腿：底部防滑深棕脚垫 + 中段精致金属套箍
		if (low_id.find("tripod") >= 0 or low_id.find("leg") >= 0) and h_cap >= 32.0 and r_cap <= 12.0:
			var pad_m: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.36))
			var ferrule_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#e5b55a"))
			var fpad: MeshInstance3D = _add_mesh(mi, u_cyl, pad_m)
			fpad.position = Vector3(0.0, -h_cap * 0.5 + 3.6, 0.0)
			fpad.scale = Vector3(r_cap + 1.8, 6.4, r_cap + 1.8)
			var mid_fer: MeshInstance3D = _add_mesh(mi, u_cyl, ferrule_m)
			mid_fer.position = Vector3(0.0, -h_cap * 0.14, 0.0)
			mid_fer.scale = Vector3(r_cap + 1.4, 4.6, r_cap + 1.4)
			return

		# 19. 横向木栏杆/木杆：两端暖铜套箍 + 长杆中段分段接合木箍（告别光滑塑料管）
		if mat_name == "wood" and not is_dyn and absf(rot_v.z) > 70.0 and h_cap >= 110.0 and r_cap <= 16.0:
			var collar_m: StandardMaterial3D = _get_static_mat(stage, kit, "gold", Color("#dfa650"))
			var joint_m: StandardMaterial3D = _get_static_mat(stage, kit, "wood", col.darkened(0.24))
			var end_off: float = h_cap * 0.5 - maxf(10.0, r_cap * 1.4)
			for sgn_e in [-1.0, 1.0]:
				var ec: MeshInstance3D = _add_mesh(mi, u_cyl, collar_m)
				ec.position = Vector3(0.0, end_off * float(sgn_e), 0.0)
				ec.scale = Vector3(r_cap + 1.8, 5.2, r_cap + 1.8)
			if h_cap >= 280.0:
				for j_f in [-0.26, 0.0, 0.26]:
					var jc: MeshInstance3D = _add_mesh(mi, u_cyl, joint_m)
					jc.position = Vector3(0.0, h_cap * float(j_f), 0.0)
					jc.scale = Vector3(r_cap + 1.2, 4.2, r_cap + 1.2)
		return

	if shape == "oval":
		var rx_o: float = maxf(dims.x, 2.0)
		var ry_o: float = maxf(dims.y, 2.0)
		var rz_o: float = maxf(dims.z, 2.0)
		# 20. 绿河岸/矮草丘（仅限明确草地语义且扁平贴地，严禁误给树冠或大山坡加顶饰点）
		if mat_name == "leaf" and sub_mat == "grass" and not is_dyn and rx_o >= 36.0 and ry_o <= rx_o * 0.42:
			var inv_x: float = 1.0 / rx_o
			var inv_y: float = 1.0 / ry_o
			var inv_z: float = 1.0 / rz_o
			var sprout_m: StandardMaterial3D = _get_static_mat(stage, kit, "leaf", col.lightened(0.18), "grass")
			var flower_m: StandardMaterial3D = _get_static_mat(stage, kit, "gummy", Color("#fff4c4"))
			for gx in [-0.34, 0.08, 0.36]:
				var g_f: float = float(gx)
				var blade_mi: MeshInstance3D = _add_mesh(mi, u_ball, sprout_m)
				blade_mi.position = Vector3(g_f, 0.72, 0.28)
				blade_mi.scale = Vector3(4.2 * inv_x, 5.2 * inv_y, 3.2 * inv_z)
			var fl_mi: MeshInstance3D = _add_mesh(mi, u_ball, flower_m)
			fl_mi.position = Vector3(-0.14, 0.78, 0.36)
			fl_mi.scale = Vector3(3.2 * inv_x, 3.0 * inv_y, 2.6 * inv_z)


func _ao_vertex_color(ny: float, nz: float, edge_shade: float = 0.0, bottom_ao: float = 0.0, nx: float = 0.0) -> Color:
	# 明亮温润的绘本手办体积着色：避免正交正面中下部发灰发脏，同时强化侧缘遮蔽与左上主光体积转折
	var up_t: float = clampf(ny * 0.5 + 0.5, 0.0, 1.0)
	var base_r: float = lerpf(0.87, 1.04, up_t)
	var base_g: float = lerpf(0.83, 1.03, up_t)
	var base_b: float = lerpf(0.81, 1.01, up_t)
	# 顺应舞台左上暖阳主光，微幅拉开左右侧面立体过渡
	var key_lr: float = clampf(-nx * 0.045, -0.045, 0.045)
	var turn: float = 1.0 - clampf(absf(nz), 0.0, 1.0)
	var rim_k: float = 1.0 - edge_shade * 1.45 * pow(turn, 1.15)
	var bot_k: float = 1.0 - clampf(bottom_ao, 0.0, 0.24)
	var r_out: float = clampf((base_r + key_lr) * rim_k * lerpf(1.0, bot_k, 0.86), 0.64, 1.05)
	var g_out: float = clampf((base_g + key_lr * 0.88) * rim_k * bot_k, 0.60, 1.04)
	var b_out: float = clampf((base_b + key_lr * 0.65) * rim_k * lerpf(1.0, bot_k, 1.04), 0.58, 1.02)
	return Color(r_out, g_out, b_out, 1.0)


func _ensure_story_ball(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_ball"):
		return mdict["story_ball"]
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
		var bot_ao: float = (1.0 - smoothstep(-1.0, -0.35, cy)) * 0.11
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var n: Vector3 = Vector3(cr * sin(theta), cy, cr * cos(theta))
			pts.append(n)
			nrms.append(n)
			uvs.append(Vector2(u_f * 2.0, 1.0 - v_f))
			cols.append(_ao_vertex_color(n.y, n.z, 0.11, bot_ao, n.x))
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
	mdict["story_ball"] = am
	return am


func _eval_cloud_puff_point(theta: float, phi: float) -> Vector3:
	var cy: float = sin(phi)
	var cr: float = maxf(cos(phi), 0.0)
	var lobe: float = 1.0 + 0.068 * cos(theta * 5.0 + 0.5) * pow(cr, 1.20) + 0.038 * sin(phi * 3.0 + 0.3)
	var py: float = cy * (0.84 if cy < 0.0 else 1.03)
	var px: float = cr * sin(theta) * lobe
	var pz: float = cr * cos(theta) * lerpf(1.0, lobe, 0.62)
	return Vector3(px, py, pz)


func _ensure_story_cloud_puff(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_cloud_puff"):
		return mdict["story_cloud_puff"]
	# 蓬松柔绒绘本云团/羊毛网格（真实差分法线凸显多瓣云团体积 + 轻平云底 + 洁净暖亮过渡）
	var segs: int = 32
	var rings: int = 16
	var eps: float = 0.03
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
		var bot_ao: float = (1.0 - smoothstep(-0.85, -0.15, cy)) * 0.10
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var p: Vector3 = _eval_cloud_puff_point(theta, phi)
			var n: Vector3
			if cr < 0.04:
				n = Vector3(0.0, 1.0 if cy >= 0.0 else -1.0, 0.0)
			else:
				var dp_t: Vector3 = _eval_cloud_puff_point(theta + eps, phi) - _eval_cloud_puff_point(theta - eps, phi)
				var dp_p: Vector3 = _eval_cloud_puff_point(theta, minf(PI * 0.5, phi + eps)) - _eval_cloud_puff_point(theta, maxf(-PI * 0.5, phi - eps))
				var raw_n: Vector3 = dp_t.cross(dp_p)
				n = raw_n.normalized() if raw_n.length_squared() > 0.000001 else p.normalized()
			pts.append(p)
			nrms.append(n)
			uvs.append(Vector2(u_f * 1.5, 1.0 - v_f))
			cols.append(_ao_vertex_color(n.y, n.z, 0.09, bot_ao, n.x))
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
	mdict["story_cloud_puff"] = am
	return am


func _eval_foliage_puff_sample(theta: float, phi: float) -> Vector4:
	# 返回 Vector4(px, py, pz, rad_scale)，构造 5~7 瓣错落有致的绘本微缩簇叶树冠
	var cy: float = sin(phi)
	var cr: float = cos(phi)
	var mid_band: float = pow(maxf(cr, 0.0), 1.08)
	var cl1: float = cos(theta * 5.0 + 0.4) * 0.072 * mid_band
	var cl2: float = sin(theta * 3.0 - phi * 2.2 + 0.9) * 0.056 * mid_band
	var cl3: float = cos(theta * 7.0 + phi * 3.0) * 0.030 * pow(maxf(cr, 0.0), 1.35)
	var crown_lift: float = 0.044 * exp(-pow((phi - 0.56) / 0.44, 2.0)) * (0.5 + 0.5 * cos(theta * 4.0 + 0.6))
	var rad_s: float = clampf(0.955 + cl1 + cl2 + cl3 + crown_lift, 0.84, 1.06)
	var py_base: float = cy * (0.84 if cy < 0.0 else 1.02)
	var px: float = cr * sin(theta) * rad_s
	var py: float = py_base * (0.96 + (cl2 + crown_lift) * 0.44)
	var pz: float = cr * cos(theta) * lerpf(0.96, rad_s, 0.72)
	return Vector4(px, py, pz, rad_s)


func _ensure_story_foliage_puff(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_foliage_puff"):
		return mdict["story_foliage_puff"]
	# 单网格多瓣立体簇叶树冠（真实曲面法线 + 叶团沟壑自然遮蔽 + 顶部暖阳嫩绿提亮，零新增批次数）
	var segs: int = 32
	var rings: int = 18
	var eps: float = 0.03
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
		var bot_ao: float = (1.0 - smoothstep(-0.92, -0.18, cy)) * 0.16
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var samp: Vector4 = _eval_foliage_puff_sample(theta, phi)
			var p: Vector3 = Vector3(samp.x, samp.y, samp.z)
			var rad_s: float = samp.w
			var n: Vector3
			if cr < 0.04:
				n = Vector3(0.0, 1.0 if cy >= 0.0 else -1.0, 0.0)
			else:
				var s_tp: Vector4 = _eval_foliage_puff_sample(theta + eps, phi)
				var s_tm: Vector4 = _eval_foliage_puff_sample(theta - eps, phi)
				var s_pp: Vector4 = _eval_foliage_puff_sample(theta, minf(PI * 0.5, phi + eps))
				var s_pm: Vector4 = _eval_foliage_puff_sample(theta, maxf(-PI * 0.5, phi - eps))
				var dp_t: Vector3 = Vector3(s_tp.x - s_tm.x, s_tp.y - s_tm.y, s_tp.z - s_tm.z)
				var dp_p: Vector3 = Vector3(s_pp.x - s_pm.x, s_pp.y - s_pm.y, s_pp.z - s_pm.z)
				var raw_n: Vector3 = dp_t.cross(dp_p)
				n = raw_n.normalized() if raw_n.length_squared() > 0.000001 else p.normalized()
			pts.append(p)
			nrms.append(n)
			uvs.append(Vector2(u_f * 2.0, 1.0 - v_f))
			var valley_ao: float = clampf((0.975 - rad_s) / 0.13, 0.0, 1.0) * 0.15
			var vc: Color = _ao_vertex_color(n.y, n.z, 0.13, clampf(bot_ao + valley_ao, 0.0, 0.24), n.x)
			var crest_hi: float = clampf((rad_s - 0.99) / 0.07, 0.0, 1.0) * maxf(0.0, cy) * 0.055
			cols.append(Color(minf(vc.r + crest_hi * 1.1, 1.05), minf(vc.g + crest_hi, 1.05), minf(vc.b + crest_hi * 0.45, 1.02), 1.0))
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
	mdict["story_foliage_puff"] = am
	return am


func _eval_hill_mound_point(theta: float, phi: float) -> Vector3:
	# 柔和层叠草坡起伏：微平底部稳接地 + 柔和横向山坡台地轮廓，彻底摆脱气球/西瓜质感
	var cy: float = sin(phi)
	var cr: float = cos(phi)
	var contour: float = 0.028 * sin(phi * 5.0 - 0.3) * pow(maxf(cr, 0.0), 1.1) + 0.032 * sin(theta * 2.0 + 0.7) * cr
	var rad_s: float = clampf(0.985 + contour, 0.92, 1.03)
	var py: float = cy * (0.76 if cy < 0.0 else 1.00)
	var px: float = cr * sin(theta) * rad_s
	var pz: float = cr * cos(theta) * lerpf(0.98, rad_s, 0.65)
	return Vector3(px, py, pz)


func _ensure_story_hill_mound(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_hill_mound"):
		return mdict["story_hill_mound"]
	var segs: int = 32
	var rings: int = 16
	var eps: float = 0.03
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
		var bot_ao: float = (1.0 - smoothstep(-0.90, -0.20, cy)) * 0.16
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var p: Vector3 = _eval_hill_mound_point(theta, phi)
			var n: Vector3
			if cr < 0.04:
				n = Vector3(0.0, 1.0 if cy >= 0.0 else -1.0, 0.0)
			else:
				var dp_t: Vector3 = _eval_hill_mound_point(theta + eps, phi) - _eval_hill_mound_point(theta - eps, phi)
				var dp_p: Vector3 = _eval_hill_mound_point(theta, minf(PI * 0.5, phi + eps)) - _eval_hill_mound_point(theta, maxf(-PI * 0.5, phi - eps))
				var raw_n: Vector3 = dp_t.cross(dp_p)
				n = raw_n.normalized() if raw_n.length_squared() > 0.000001 else p.normalized()
			pts.append(p)
			nrms.append(n)
			uvs.append(Vector2(u_f * 2.0, 1.0 - v_f))
			cols.append(_ao_vertex_color(n.y, n.z, 0.12, bot_ao, n.x))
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
	mdict["story_hill_mound"] = am
	return am


func _eval_leaf_blade_point(theta: float, phi: float, horiz: bool) -> Vector3:
	# 对称柔尖单叶片：优雅微收叶尖 + 中央主叶脉隆脊 + 细腻人字侧脉微起伏
	var cy: float = sin(phi)
	var cr: float = cos(phi)
	var ux: float = cr * sin(theta)
	var uz: float = cr * cos(theta)
	var abs_x: float = absf(ux)
	var taper: float = clampf(1.0 - 0.24 * pow(absf(cy), 1.65), 0.68, 1.0)
	var midrib: float = exp(-pow(abs_x / 0.18, 2.0)) * 0.14 * cr
	var vein: float = sin((abs_x * 4.5 - cy * 3.2) * PI) * 0.035 * cr * smoothstep(0.08, 0.45, abs_x)
	var px: float = ux * taper
	var py: float = cy * 1.02
	var pz: float = uz * (0.92 + midrib + vein) - 0.08 * abs_x * abs_x * cr * (1.0 if uz >= 0.0 else -0.35)
	if horiz:
		return Vector3(py, -px, pz)
	return Vector3(px, py, pz)


func _ensure_story_leaf_blade(stage, horiz: bool) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	var key: String = "story_leaf_h" if horiz else "story_leaf_v"
	if mdict.has(key):
		return mdict[key]
	var segs: int = 24
	var rings: int = 12
	var eps: float = 0.03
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
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var p: Vector3 = _eval_leaf_blade_point(theta, phi, horiz)
			var n: Vector3
			if cr < 0.04:
				n = Vector3(1.0 if cy >= 0.0 else -1.0, 0.0, 0.0) if horiz else Vector3(0.0, 1.0 if cy >= 0.0 else -1.0, 0.0)
			else:
				var dp_t: Vector3 = _eval_leaf_blade_point(theta + eps, phi, horiz) - _eval_leaf_blade_point(theta - eps, phi, horiz)
				var dp_p: Vector3 = _eval_leaf_blade_point(theta, minf(PI * 0.5, phi + eps), horiz) - _eval_leaf_blade_point(theta, maxf(-PI * 0.5, phi - eps), horiz)
				var raw_n: Vector3 = dp_t.cross(dp_p)
				n = raw_n.normalized() if raw_n.length_squared() > 0.000001 else p.normalized()
			pts.append(p)
			nrms.append(n)
			uvs.append(Vector2(u_f, 1.0 - v_f))
			var rib_k: float = exp(-pow(absf(cr * sin(theta)) / 0.18, 2.0)) * 0.055 * cr
			var vc: Color = _ao_vertex_color(n.y, n.z, 0.11, 0.06, n.x)
			cols.append(Color(minf(vc.r + rib_k, 1.05), minf(vc.g + rib_k * 1.1, 1.05), minf(vc.b + rib_k * 0.5, 1.02), 1.0))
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
	mdict[key] = am
	return am


func _ensure_story_wing_mesh(stage, is_left: bool) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	var key: String = "story_wing_l" if is_left else "story_wing_r"
	if mdict.has(key):
		return mdict[key]
	# 绘本双瓣立体蝴蝶翼网格（前大后小优雅弧轮廓 + 翅心奶油斑 + 暖深翅缘）
	var sx: float = -1.0 if is_left else 1.0
	var segs: int = 44
	var outline: Array[Vector2] = []
	for i in range(segs):
		var ang: float = TAU * float(i) / float(segs)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var fore_d: float = absf(angle_difference(ang, 0.56))
		var hind_d: float = absf(angle_difference(ang, -0.82))
		var waist_d: float = absf(angle_difference(ang, -0.16))
		var fore_lobe: float = exp(-pow(fore_d / 0.64, 2.0)) * 0.38
		var hind_lobe: float = exp(-pow(hind_d / 0.54, 2.0)) * 0.22
		var waist_dip: float = exp(-pow(waist_d / 0.20, 2.0)) * 0.28
		var inner_k: float = 0.68 if ca < 0.0 else 1.0
		var rx_p: float = clampf((0.66 + fore_lobe + hind_lobe - waist_dip) * inner_k, 0.30, 1.0)
		var ry_p: float = clampf(0.76 + fore_lobe * 0.52 + hind_lobe * 0.30, 0.46, 1.0)
		outline.append(Vector2(sx * ca * rx_p, sa * ry_p))

	var r_steps: Array[float] = [0.30, 0.64, 0.88, 1.0]
	var z_steps: Array[float] = [0.82, 0.60, 0.28, 0.0]
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var spot_top: Vector2 = Vector2(sx * 0.24, 0.30)
	var spot_bot: Vector2 = Vector2(sx * 0.16, -0.36)

	for side_i in [1, -1]:
		var sd: float = float(side_i)
		var center_idx: int = pts.size()
		pts.append(Vector3(sx * 0.04, 0.02, 0.94 * sd))
		nrms.append(Vector3(0.0, 0.0, sd))
		uvs.append(Vector2(0.5, 0.5))
		cols.append(Color(0.98, 0.96, 0.91, 1.0))

		var ring_starts: Array[int] = []
		for ri in range(r_steps.size()):
			ring_starts.append(pts.size())
			var rf: float = r_steps[ri]
			var zf: float = z_steps[ri] * sd
			var slope_k: float = float(ri + 1) / float(r_steps.size())
			for i in range(segs):
				var p2: Vector2 = outline[i] * rf
				pts.append(Vector3(p2.x, p2.y, zf))
				var out_d: Vector2 = p2.normalized() if p2.length_squared() > 0.0001 else Vector2.UP
				var n_vec: Vector3 = Vector3(out_d.x * slope_k * 0.62, out_d.y * slope_k * 0.62, sd * maxf(0.24, 1.0 - slope_k * 0.68)).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(0.5 + p2.x * 0.5, 0.5 - p2.y * 0.5))
				var vc: Color = _ao_vertex_color(p2.y, n_vec.z, 0.12 * pow(rf, 1.6), 0.06 * maxf(0.0, -p2.y))
				# 前后双翅清晰奶油亮斑 + 暖深翅脉与焦糖翅缘描边（严格收束至 [0.42, 1.00] 兼容全移动端 GPU）
				var d_top: float = p2.distance_to(spot_top)
				var d_bot: float = p2.distance_to(spot_bot)
				var spot_k: float = clampf(exp(-pow(d_top / 0.26, 2.0)) * 0.96 + exp(-pow(d_bot / 0.20, 2.0)) * 0.78, 0.0, 1.0)
				var vein_k: float = pow(absf(sin(atan2(p2.y, p2.x * sx) * 5.0)), 6.0) * smoothstep(0.18, 0.78, rf) * 0.24
				var rim_dark: float = smoothstep(0.68, 1.0, rf) * 0.38
				var base_k: float = lerpf(0.84, 1.02, spot_k) * (1.0 - rim_dark - vein_k)
				var r_c: float = clampf(lerpf(vc.r * base_k, 1.00, spot_k * 0.58), 0.44, 1.00)
				var g_c: float = clampf(lerpf(vc.g * base_k, 0.99, spot_k * 0.54), 0.40, 1.00)
				var b_c: float = clampf(lerpf(vc.b * base_k, 0.90, spot_k * 0.46), 0.36, 0.98)
				cols.append(Color(r_c, g_c, b_c, 1.0))

		var r0: int = ring_starts[0]
		for i in range(segs):
			var a_i: int = r0 + i
			var b_i: int = r0 + ((i + 1) % segs)
			if (sd > 0.0 and not is_left) or (sd < 0.0 and is_left):
				idx.append_array(PackedInt32Array([center_idx, b_i, a_i]))
			else:
				idx.append_array(PackedInt32Array([center_idx, a_i, b_i]))

		for ri in range(r_steps.size() - 1):
			var s0: int = ring_starts[ri]
			var s1: int = ring_starts[ri + 1]
			for i in range(segs):
				var ni: int = (i + 1) % segs
				var v00: int = s0 + i
				var v01: int = s0 + ni
				var v10: int = s1 + i
				var v11: int = s1 + ni
				if (sd > 0.0 and not is_left) or (sd < 0.0 and is_left):
					idx.append_array(PackedInt32Array([v00, v01, v10, v01, v11, v10]))
				else:
					idx.append_array(PackedInt32Array([v00, v10, v01, v01, v10, v11]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict[key] = am
	return am


func _ensure_story_heart(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_heart"):
		return mdict["story_heart"]
	# 单网格精雕饱满 3D 软糖浮雕立体爱心（6 层柔弧拱起 + 顶部柔高光 + 暖深边缘勾勒）
	var segs: int = 44
	var outline: Array[Vector2] = []
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		var hx: float = (16.0 * pow(sin(a), 3.0)) / 18.0
		var hy: float = (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 18.0 + 0.08
		outline.append(Vector2(hx, hy))

	var r_steps: Array[float] = [0.22, 0.46, 0.68, 0.85, 0.96, 1.0]
	var z_steps: Array[float] = [0.49, 0.44, 0.35, 0.22, 0.10, 0.0]
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	for side_i in [1, -1]:
		var sd: float = float(side_i)
		var center_idx: int = pts.size()
		pts.append(Vector3(0.0, 0.06, 0.52 * sd))
		nrms.append(Vector3(0.0, 0.08, sd).normalized())
		uvs.append(Vector2(0.5, 0.46))
		cols.append(Color(1.06, 1.04, 1.01, 1.0))

		var ring_starts: Array[int] = []
		for ri in range(r_steps.size()):
			ring_starts.append(pts.size())
			var rf: float = r_steps[ri]
			var zf: float = z_steps[ri] * sd
			var slope_xy: float = float(ri + 1) / float(r_steps.size())
			for i in range(segs):
				var p2: Vector2 = outline[i] * rf
				var py: float = p2.y + (1.0 - rf) * 0.06
				# 双叶上部饱满微拱，心谷轻柔收敛，立体层次更柔美
				var lobe_puff: float = 1.0 + 0.09 * maxf(0.0, p2.y) * (1.0 - slope_xy * 0.65)
				pts.append(Vector3(p2.x, py, zf * lobe_puff))
				var out_raw: Vector2 = outline[i] - Vector2(0.0, 0.04)
				var out_dir: Vector2 = out_raw.normalized() if out_raw.length_squared() > 0.0001 else Vector2.UP
				var n_vec: Vector3 = Vector3(out_dir.x * slope_xy * 0.76, out_dir.y * slope_xy * 0.76, sd * maxf(0.16, 1.0 - slope_xy * 0.78)).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(0.5 + p2.x * 0.5, 0.5 - py * 0.5))
				var edge_s: float = 0.14 * pow(rf, 1.8)
				var bot_ao: float = (1.0 - smoothstep(-0.9, 0.1, py)) * 0.10
				cols.append(_ao_vertex_color(py, n_vec.z, edge_s, bot_ao))

		# 中心扇面（outline 随 a 递增为顺时针，正面 sd>0 用 [c, a, b]）
		var r0: int = ring_starts[0]
		for i in range(segs):
			var a_i: int = r0 + i
			var b_i: int = r0 + ((i + 1) % segs)
			if sd > 0.0:
				idx.append_array(PackedInt32Array([center_idx, a_i, b_i]))
			else:
				idx.append_array(PackedInt32Array([center_idx, b_i, a_i]))

		# 同心过渡带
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
	mdict["story_heart"] = am
	return am


func _ensure_story_star(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_star"):
		return mdict["story_star"]
	# 单网格精雕宝石感立体五角星（清晰星脊折光面 + 圆润不扎手星尖 + 舒展童话比例）
	var segs: int = 60
	var outline: Array[Vector2] = []
	var tip_weight: Array[float] = []
	var facet_slope: Array[float] = []
	for i in range(segs):
		# 从顶部尖角 (+Y) 顺时针绕行一圈
		var ang: float = TAU * float(i) / float(segs)
		var lobe_phase: float = cos(5.0 * ang)
		var w: float = pow(clampf(lobe_phase * 0.5 + 0.5, 0.0, 1.0), 1.48)
		var rad: float = lerpf(0.49, 1.0, w)
		outline.append(Vector2(sin(ang) * rad, cos(ang) * rad))
		tip_weight.append(w)
		# 星脊左右两侧切向坡度，营造宝石般细腻折光面
		facet_slope.append(sin(5.0 * ang))

	var r_steps: Array[float] = [0.24, 0.52, 0.78, 0.94, 1.0]
	var z_steps: Array[float] = [0.90, 0.68, 0.42, 0.17, 0.0]
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	for side_i in [1, -1]:
		var sd: float = float(side_i)
		var center_idx: int = pts.size()
		pts.append(Vector3(0.0, 0.0, 1.04 * sd))
		nrms.append(Vector3(0.0, 0.0, sd))
		uvs.append(Vector2(0.5, 0.5))
		cols.append(Color(1.08, 1.05, 1.00, 1.0))

		var ring_starts: Array[int] = []
		for ri in range(r_steps.size()):
			ring_starts.append(pts.size())
			var rf: float = r_steps[ri]
			var z_base: float = z_steps[ri]
			var slope_k: float = float(ri + 1) / float(r_steps.size())
			for i in range(segs):
				var p2: Vector2 = outline[i] * rf
				var tw: float = tip_weight[i]
				# 星尖脊线饱满隆起，星谷轻柔下沉，形成立体五棱星脊
				var ridge: float = 0.88 + 0.28 * tw * (1.0 - slope_k * 0.55)
				var zf: float = z_base * ridge * sd
				pts.append(Vector3(p2.x, p2.y, zf))
				var out_d: Vector2 = outline[i].normalized()
				var tang_d: Vector2 = Vector2(out_d.y, -out_d.x)
				var fs: float = facet_slope[i] * 0.24 * (1.0 - slope_k * 0.5)
				var n_vec: Vector3 = Vector3(
					out_d.x * slope_k * 0.72 + tang_d.x * fs,
					out_d.y * slope_k * 0.72 + tang_d.y * fs,
					sd * maxf(0.18, 1.0 - slope_k * 0.74)
				).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(0.5 + p2.x * 0.5, 0.5 - p2.y * 0.5))
				var edge_s: float = 0.14 * pow(rf, 1.7)
				var valley_ao: float = (1.0 - tw) * 0.09 * rf
				var vc: Color = _ao_vertex_color(p2.y, n_vec.z, edge_s, valley_ao)
				var ridge_hi: float = 1.0 + 0.05 * tw * (1.0 - rf * 0.5)
				cols.append(Color(minf(vc.r * ridge_hi, 1.08), minf(vc.g * ridge_hi, 1.06), minf(vc.b * ridge_hi, 1.02), 1.0))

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
	mdict["story_star"] = am
	return am


func _ensure_card_rrect(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if mdict.has("story_card_rrect"):
		return mdict["story_card_rrect"]
	# 圆角矩形单位原画片（[-0.5, 0.5] x [-0.5, 0.5]，UV 严格对齐 QuadMesh：上 v=0、下 v=1）
	var rad: float = 0.048
	var h: float = 0.5
	var corners: Array = [
		[Vector2(h - rad, h - rad), PI * 0.5, 0.0],
		[Vector2(h - rad, -h + rad), 0.0, -PI * 0.5],
		[Vector2(-h + rad, -h + rad), -PI * 0.5, -PI],
		[Vector2(-h + rad, h - rad), PI, PI * 0.5]
	]
	var ring: Array[Vector2] = []
	for c_raw in corners:
		var c_info: Array = c_raw
		var cp: Vector2 = c_info[0]
		var a0: float = float(c_info[1])
		var a1: float = float(c_info[2])
		for k in range(5):
			var ang: float = lerpf(a0, a1, float(k) / 4.0)
			ring.append(cp + Vector2(cos(ang) * rad, sin(ang) * rad))

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var idx: PackedInt32Array = PackedInt32Array()
	pts.append(Vector3.ZERO)
	nrms.append(Vector3(0.0, 0.0, 1.0))
	uvs.append(Vector2(0.5, 0.5))
	var cnt: int = ring.size()
	for i in range(cnt):
		var p2: Vector2 = ring[i]
		pts.append(Vector3(p2.x, p2.y, 0.0))
		nrms.append(Vector3(0.0, 0.0, 1.0))
		uvs.append(Vector2(0.5 + p2.x, 0.5 - p2.y))
	for i in range(cnt):
		var a_i: int = i + 1
		var b_i: int = ((i + 1) % cnt) + 1
		idx.append_array(PackedInt32Array([0, a_i, b_i]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mdict["story_card_rrect"] = am
	return am


func _q(v: float) -> float:
	return roundf(v * 2.0) * 0.5


func _track_story_mesh(stage, key: Variant) -> void:
	var idx: int = _mesh_lru.find(key)
	if idx >= 0:
		_mesh_lru.remove_at(idx)
	_mesh_lru.append(key)
	if _mesh_lru.size() > MAX_STORY_MESHES:
		var evict: Variant = _mesh_lru.pop_front()
		var mdict: Dictionary = stage.toys.meshes
		if mdict.has(evict):
			mdict.erase(evict)


func _cached_box(stage, w: float, h: float, d: float, bevel: float, pillow_k: float = 0.085) -> Mesh:
	var qw: float = _q(w)
	var qh: float = _q(h)
	var qd: float = _q(d)
	var qb: float = _q(bevel)
	var qp: int = roundi(clampf(pillow_k, 0.0, 0.2) * 20.0)
	var key: String = "sbox2_%.1f_%.1f_%.1f_%.1f_%d" % [qw, qh, qd, qb, qp]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_beveled_box_mesh(Vector3(qw, qh, qd), qb, 156.0, float(qp) * 0.05)
	_track_story_mesh(stage, key)
	return mdict[key]


func _build_beveled_box_mesh(size: Vector3, r_in: float, uv_scale_ref: float = 156.0, pillow_k: float = 0.085) -> ArrayMesh:
	var half: Vector3 = size * 0.5
	# 各向异性圆润倒角：薄板（如门板/画纸/被子）也能在 XY 平面保持圆润玩具圆角，同时安全收束 Z 向倒角并兼容单位细装饰条
	var rx: float = clampf(r_in, 0.02, maxf(0.02, half.x - 0.01))
	var ry: float = clampf(r_in, 0.02, maxf(0.02, half.y - 0.01))
	var rz: float = clampf(minf(r_in, half.z * 0.84), 0.02, maxf(0.02, half.z - 0.01))
	var bvec: Vector3 = Vector3(rx, ry, rz)
	var inner: Vector3 = half - bvec
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var inv_uv: float = (1.0 / maxf(uv_scale_ref, 0.01)) if uv_scale_ref <= 4.0 else (1.0 / clampf(maxf(size.x, size.y) * 0.34, 52.0, uv_scale_ref))
	var inv_hx: float = 1.0 / maxf(half.x, 0.01)
	var inv_hy: float = 1.0 / maxf(half.y, 0.01)
	var inv_h: float = 1.0 / maxf(size.y, 0.01)
	var tall_box: bool = size.y > size.x * 1.35
	var crisp_panel: bool = pillow_k <= 0.05

	# 8×8 精细切角柔面盒：零新增面数下融入正交正面柔鼓法线、圆润倒角高光、侧缘遮蔽与紧实底缘接触暗部
	for axis in range(3):
		var a: int = (axis + 1) % 3
		var b: int = (axis + 2) % 3
		var ha: float = half[a]
		var hb: float = half[b]
		var ra: float = bvec[a]
		var rb: float = bvec[b]
		var stops_a: Array[float] = [
			-ha, -ha + ra * 0.14, -ha + ra * 0.48, -ha + ra,
			ha - ra, ha - ra * 0.48, ha - ra * 0.14, ha
		]
		var stops_b: Array[float] = [
			-hb, -hb + rb * 0.14, -hb + rb * 0.48, -hb + rb,
			hb - rb, hb - rb * 0.48, hb - rb * 0.14, hb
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
					var u: Vector3 = Vector3(diff.x / rx, diff.y / ry, diff.z / rz)
					var n: Vector3
					var p: Vector3
					if u.length_squared() > 0.000001:
						var u_dir: Vector3 = u.normalized()
						p = center + Vector3(u_dir.x * rx, u_dir.y * ry, u_dir.z * rz)
						var n_geo: Vector3 = Vector3(u_dir.x / rx, u_dir.y / ry, u_dir.z / rz).normalized()
						n = (n_geo * 0.45 + u_dir * 0.55).normalized()
					else:
						p = v
						n = Vector3(
							s_f if axis == 0 else 0.0,
							s_f if axis == 1 else 0.0,
							s_f if axis == 2 else 0.0
						)
					# 正交镜头正面柔鼓法线：仅作用于正面内圈（接缝 i/j∈{0,1,6,7} 严格为零，保证六面严丝合缝）
					if axis == 2 and side == 1 and pillow_k > 0.001 and i >= 2 and i <= 5 and j >= 2 and j <= 5:
						var wi: float = 1.0 if (i == 3 or i == 4) else 0.45
						var wj: float = 1.0 if (j == 3 or j == 4) else 0.45
						var flat_x: float = clampf(inner.x * inv_hx, 0.0, 1.0)
						var flat_y: float = clampf(inner.y * inv_hy, 0.0, 1.0)
						var pw: float = wi * wj * pillow_k
						n = Vector3(
							n.x + clampf(p.x * inv_hx, -1.0, 1.0) * pw * flat_x,
							n.y + clampf(p.y * inv_hy, -1.0, 1.0) * pw * flat_y,
							n.z
						).normalized()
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
					var ny_mix: float = clampf(n.y * 0.72 + p.y * inv_hy * 0.28, -1.0, 1.0)
					var y_frac: float = clampf((p.y + half.y) * inv_h, 0.0, 1.0)
					var bottom_ao: float = ((1.0 - smoothstep(0.0, 0.14, y_frac)) * 0.10) if crisp_panel else ((1.0 - smoothstep(0.0, 0.20, y_frac)) * 0.16)
					var bevel_edge: float = 0.14 if (i <= 2 or i >= 5 or j <= 2 or j >= 5) else 0.04
					cols.append(_ao_vertex_color(ny_mix, n.z, bevel_edge, bottom_ao, n.x))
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


func _build_lathe_mesh(profile: Array, segs: int, uv_len: float, edge_shade: float = 0.10, along_axis_u: bool = true) -> ArrayMesh:
	# 通用旋转体网格生成器（profile 元素为 [radius, y, nr, ny, v_uv, alpha]）
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var rings: int = profile.size()
	var stride: int = segs + 1
	var max_y: float = 1.0
	for p_raw in profile:
		var pr: Array = p_raw
		max_y = maxf(max_y, absf(float(pr[1])))
	for j in range(rings):
		var pr: Array = profile[j]
		var rad: float = float(pr[0])
		var py: float = float(pr[1])
		var nr: float = float(pr[2])
		var ny: float = float(pr[3])
		var v_uv: float = float(pr[4])
		var alpha: float = float(pr[5])
		var ny_norm: float = clampf(ny * 0.68 + py / max_y * 0.32, -1.0, 1.0)
		var y_frac: float = clampf((py + max_y) / (max_y * 2.0), 0.0, 1.0)
		var bot_ao: float = (1.0 - smoothstep(0.0, 0.18, y_frac)) * 0.14
		for i in range(segs + 1):
			var u_f: float = float(i) / float(segs)
			var theta: float = TAU * u_f
			var st: float = sin(theta)
			var ct: float = cos(theta)
			pts.append(Vector3(rad * st, py, rad * ct))
			var n_vec: Vector3 = Vector3(nr * st, ny, nr * ct).normalized()
			nrms.append(n_vec)
			if along_axis_u:
				# 顺柱轴映射 U，使木纹丝与金属拉丝自然纵向流淌，杜绝横向螺圈纹
				uvs.append(Vector2(v_uv, u_f * uv_len))
			else:
				uvs.append(Vector2(u_f * uv_len, v_uv))
			var vc: Color = _ao_vertex_color(ny_norm, n_vec.z, edge_shade, bot_ao, n_vec.x)
			vc.a = alpha
			cols.append(vc)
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


func _cached_cyl(stage, tr: float, br: float, ch: float) -> Mesh:
	var qtr: float = _q(tr)
	var qbr: float = _q(br)
	var qh: float = _q(ch)
	var key: String = "scyl3_%.1f_%.1f_%.1f" % [qtr, qbr, qh]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		var hh: float = qh * 0.5
		var b_bot_min: float = minf(0.8, minf(qh * 0.22, qbr * 0.35))
		var b_top_min: float = minf(0.8, minf(qh * 0.22, qtr * 0.35))
		var b_bot: float = clampf(minf(qh * 0.14, qbr * 0.26), b_bot_min, 6.8)
		var b_top: float = clampf(minf(qh * 0.14, qtr * 0.26), b_top_min, 6.8)
		var side_n: Vector2 = Vector2(qh, qbr - qtr).normalized()
		var v_span: float = maxf(0.45, qh / 148.0)
		var y_lo: float = -hh + b_bot
		var y_hi: float = hh - b_top
		var y_m1: float = lerpf(y_lo, y_hi, 0.22)
		var y_m2: float = lerpf(y_lo, y_hi, 0.72)
		var r_m1: float = lerpf(qbr, qtr, 0.22)
		var r_m2: float = lerpf(qbr, qtr, 0.72)
		var profile: Array = [
			[0.0, -hh, 0.0, -1.0, v_span, 1.0],
			[maxf(0.2, qbr - b_bot), -hh, 0.0, -1.0, v_span, 1.0],
			[qbr - b_bot * 0.29, -hh + b_bot * 0.29, 0.707, -0.707, v_span * 0.96, 1.0],
			[qbr, y_lo, side_n.x, side_n.y, v_span * 0.90, 1.0],
			[r_m1, y_m1, side_n.x, side_n.y, v_span * 0.72, 1.0],
			[r_m2, y_m2, side_n.x, side_n.y, v_span * 0.28, 1.0],
			[qtr, y_hi, side_n.x, side_n.y, v_span * 0.10, 1.0],
			[qtr - b_top * 0.29, hh - b_top * 0.29, 0.707, 0.707, v_span * 0.04, 1.0],
			[maxf(0.2, qtr - b_top), hh, 0.0, 1.0, 0.0, 1.0],
			[0.0, hh, 0.0, 1.0, 0.0, 1.0]
		]
		var uv_around: float = clampf(TAU * maxf(qtr, qbr) / 148.0, 1.0, 3.0)
		mdict[key] = _build_lathe_mesh(profile, 24, uv_around, 0.11, true)
	_track_story_mesh(stage, key)
	return mdict[key]


func _cached_cone(stage, r: float, ch: float) -> Mesh:
	var qr: float = _q(r)
	var qh: float = _q(ch)
	var key: String = "scone3_%.1f_%.1f" % [qr, qh]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		var hh: float = qh * 0.5
		var b_bot_min: float = minf(0.8, minf(qh * 0.20, qr * 0.32))
		var b_bot: float = clampf(minf(qh * 0.14, qr * 0.24), b_bot_min, 6.5)
		var tip_r: float = clampf(minf(qr * 0.14, qh * 0.085), minf(0.8, qr * 0.30), 5.8)
		var side_n: Vector2 = Vector2(qh, qr).normalized()
		var v_span: float = maxf(0.45, qh / 148.0)
		var y_lo: float = -hh + b_bot
		var y_hi: float = hh - tip_r * 0.92
		var y_m1: float = lerpf(y_lo, y_hi, 0.24)
		var y_m2: float = lerpf(y_lo, y_hi, 0.66)
		var r_m1: float = lerpf(qr, tip_r, 0.24)
		var r_m2: float = lerpf(qr, tip_r, 0.66)
		var profile: Array = [
			[0.0, -hh, 0.0, -1.0, v_span, 1.0],
			[maxf(0.2, qr - b_bot), -hh, 0.0, -1.0, v_span, 1.0],
			[qr - b_bot * 0.29, -hh + b_bot * 0.29, 0.707, -0.707, v_span * 0.96, 1.0],
			[qr, y_lo, side_n.x, side_n.y, v_span * 0.90, 1.0],
			[r_m1, y_m1, side_n.x, side_n.y, v_span * 0.70, 1.0],
			[r_m2, y_m2, side_n.x, side_n.y, v_span * 0.34, 1.0],
			[tip_r, y_hi, side_n.x, side_n.y, v_span * 0.10, 1.0],
			[tip_r * 0.72, hh - tip_r * 0.38, 0.68, 0.73, v_span * 0.04, 1.0],
			[tip_r * 0.36, hh - tip_r * 0.10, 0.34, 0.94, v_span * 0.015, 1.0],
			[0.0, hh, 0.0, 1.0, 0.0, 1.0]
		]
		var uv_around: float = clampf(TAU * qr / 148.0, 1.0, 3.0)
		mdict[key] = _build_lathe_mesh(profile, 24, uv_around, 0.12, true)
	_track_story_mesh(stage, key)
	return mdict[key]


func _cached_beam(stage, tr: float, br: float, ch: float) -> Mesh:
	# 柔和体积光束网格：无封底硬面，轴向末端与左右轮廓缘均丝滑羽化为 0 透明
	var qtr: float = _q(tr)
	var qbr: float = _q(br)
	var qh: float = _q(ch)
	var key: String = "sbeam_%.1f_%.1f_%.1f" % [qtr, qbr, qh]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		var hh: float = qh * 0.5
		var segs: int = 24
		var rings: int = 9
		var top_is_src: bool = qtr <= qbr
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var stride: int = segs + 1
		var side_n: Vector2 = Vector2(qh, qbr - qtr).normalized()
		for j in range(rings + 1):
			var t_y: float = float(j) / float(rings)
			var py: float = lerpf(-hh, hh, t_y)
			var rad: float = lerpf(qbr, qtr, t_y)
			# dist_from_src: 0 为光源端，1 为发散端
			var dist_u: float = (1.0 - t_y) if top_is_src else t_y
			var axial_a: float = smoothstep(0.0, 0.14, dist_u) * pow(clampf(1.0 - dist_u, 0.0, 1.0), 1.55)
			for i in range(segs + 1):
				var u_f: float = float(i) / float(segs)
				var theta: float = TAU * u_f
				var st: float = sin(theta)
				var ct: float = cos(theta)
				pts.append(Vector3(rad * st, py, rad * ct))
				var n_vec: Vector3 = Vector3(side_n.x * st, side_n.y, side_n.x * ct).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(u_f, dist_u))
				# 正交镜头下左右轮廓边缘 |n.z|->0，自动形成柔美体积羽化边缘
				var edge_soft: float = pow(clampf(absf(n_vec.z), 0.0, 1.0), 0.72)
				cols.append(Color(1.0, 0.99, 0.94, axial_a * edge_soft))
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
		mdict[key] = am
	_track_story_mesh(stage, key)
	return mdict[key]


func _cached_capsule(stage, r: float, ch: float) -> Mesh:
	var qr: float = _q(r)
	var qh: float = maxf(_q(ch), qr * 2.0 + 0.5)
	var key: String = "scap3_%.1f_%.1f" % [qr, qh]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		var mid_h: float = maxf(0.1, qh * 0.5 - qr)
		var v_span: float = maxf(0.45, qh / 148.0)
		var cap_rings: int = 5
		var profile: Array = []
		for j in range(cap_rings + 1):
			var a: float = -PI * 0.5 + (PI * 0.5) * float(j) / float(cap_rings)
			var py: float = -mid_h + sin(a) * qr
			var vv: float = (qh * 0.5 - py) / maxf(qh, 1.0) * v_span
			profile.append([cos(a) * qr, py, cos(a), sin(a), vv, 1.0])
		if mid_h > 4.0:
			for frac in [-0.35, 0.35]:
				var pym: float = mid_h * float(frac)
				var vvm: float = (qh * 0.5 - pym) / maxf(qh, 1.0) * v_span
				profile.append([qr, pym, 1.0, 0.0, vvm, 1.0])
		for j in range(cap_rings + 1):
			var a2: float = (PI * 0.5) * float(j) / float(cap_rings)
			var py2: float = mid_h + sin(a2) * qr
			var vv2: float = (qh * 0.5 - py2) / maxf(qh, 1.0) * v_span
			profile.append([cos(a2) * qr, py2, cos(a2), sin(a2), vv2, 1.0])
		var uv_around: float = clampf(TAU * qr / 148.0, 1.0, 3.0)
		mdict[key] = _build_lathe_mesh(profile, 20, uv_around, 0.11, true)
	_track_story_mesh(stage, key)
	return mdict[key]


func _cached_torus(stage, ir: float, orad: float) -> Mesh:
	var qir: float = _q(ir)
	var qor: float = maxf(_q(orad), qir + 2.0)
	var key: String = "stor3_%.1f_%.1f" % [qir, qor]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		var major_r: float = (qir + qor) * 0.5
		var minor_r: float = maxf(1.0, (qor - qir) * 0.5)
		var maj_segs: int = 32
		var min_segs: int = 16
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var stride: int = min_segs + 1
		for i in range(maj_segs + 1):
			var u_f: float = float(i) / float(maj_segs)
			var u_ang: float = TAU * u_f
			var cu: float = cos(u_ang)
			var su: float = sin(u_ang)
			for j in range(min_segs + 1):
				var v_f: float = float(j) / float(min_segs)
				var v_ang: float = TAU * v_f
				var cv: float = cos(v_ang)
				var sv: float = sin(v_ang)
				var rr: float = major_r + minor_r * cv
				pts.append(Vector3(rr * cu, minor_r * sv, rr * su))
				var n_vec: Vector3 = Vector3(cv * cu, sv, cv * su).normalized()
				nrms.append(n_vec)
				uvs.append(Vector2(u_f * 3.0, v_f))
				# 内环轻暗遮蔽 AO，外环明润
				var hole_ao: float = lerpf(0.84, 1.02, cv * 0.5 + 0.5)
				var vc: Color = _ao_vertex_color(sv, n_vec.z, 0.09, 0.0, n_vec.x)
				cols.append(Color(vc.r * hole_ao, vc.g * hole_ao, vc.b * hole_ao, 1.0))
		for i in range(maj_segs):
			for j in range(min_segs):
				var k: int = i * stride + j
				idx.append_array(PackedInt32Array([k, k + 1, k + stride, k + 1, k + stride + 1, k + stride]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict[key] = am
	_track_story_mesh(stage, key)
	return mdict[key]


func _warm_sss(c: Color) -> Color:
	var target: Color = Color("#ffb875") if (c.r >= c.b) else Color("#8eeed2")
	var shifted: Color = c.lerp(target, 0.30)
	return Color(minf(shifted.r * 1.06, 1.0), minf(shifted.g * 1.05, 1.0), minf(shifted.b * 1.03, 1.0), 1.0)


func _refine_toy_color(style: String, c: Color) -> Color:
	var h: float = c.h
	var s: float = c.s
	var v: float = c.v
	if style == "slot":
		# 避免目标凹槽呈现浑浊暗绿或死黑，向温润焦糖木微调
		var warmed: Color = c.lerp(Color("#a87b58"), 0.24)
		return Color(warmed.r, warmed.g, warmed.b, 1.0)
	# 防止极亮纯白在三点阳光下过曝成死白平面
	if v > 0.94 and s < 0.20 and style != "frost":
		v = 0.925
		s = maxf(s, 0.045)
	elif style in ["gummy", "gold", "leaf"] and s > 0.08:
		# 温和提升糖果与漆木玩具饱和度层次，避免灰白廉价感
		s = clampf(s * 1.06, 0.0, 0.96)
		v = minf(v, 0.95)
	elif style == "wood":
		s = clampf(s * 1.05, 0.0, 0.90)
		v = clampf(v, 0.26, 0.92)
	return Color.from_hsv(h, s, v, 1.0)


func _boost_lit_tint(c: Color) -> Color:
	# 亮起态反溶底护色：防止浅粉/淡黄在白云或米黄墙前泛白隐身
	var h: float = c.h
	var s: float = c.s
	var v: float = c.v
	if v > 0.80 and s < 0.56:
		s = clampf(maxf(s * 1.45, 0.56), 0.56, 0.94)
		v = clampf(v, 0.78, 0.93)
	elif s > 0.05:
		s = clampf(s * 1.12, 0.0, 0.96)
		v = clampf(v, 0.65, 0.94)
	return Color.from_hsv(h, s, v, 1.0)


func _compute_lit_colors(style: String, raw_c: Color, glow_e: float, rec: Dictionary = {}) -> Dictionary:
	var rc: Color = _refine_toy_color(style, raw_c)
	var lit_k: float = clampf((glow_e - 0.20) / 0.90, 0.0, 1.0)
	var alb: Color = rc
	var em: Color = _warm_sss(rc)
	var em_energy: float = clampf(glow_e, 0.0, 1.8)
	var is_shell: bool = bool(rec.get("is_lamp_shell", false))
	var has_glow_kid: bool = bool(rec.get("has_glow_child", false))
	var shape: String = str(rec.get("shape", ""))
	var eff_r: float = maxf(float(rec.get("bound_rx", 24.0)), float(rec.get("bound_ry", 24.0)))
	var is_small_core: bool = (style == "glow" or shape in ["heart", "star"]) and eff_r <= 28.0 and not has_glow_kid

	if style == "frost":
		if is_shell or lit_k > 0.10:
			# 彩色半透明灯壳（如约定灯四色灯框）：锚定初始固有色相与饱和度，严控明度与自发光上限，绝不冲白
			var init_c: Color = rec.get("init_color", rc)
			var keep_c: Color = rc.lerp(init_c, 0.62 if is_shell else 0.42)
			var sh_s: float = clampf(maxf(keep_c.s, init_c.s * 0.92), 0.36, 0.84)
			var sh_v: float = clampf(keep_c.v, 0.58, 0.82)
			alb = Color.from_hsv(keep_c.h, sh_s, sh_v, 1.0)
			em = Color.from_hsv(keep_c.h, clampf(sh_s * 1.04, 0.38, 0.86), clampf(sh_v * 0.96, 0.56, 0.82), 1.0)
			em_energy = clampf(glow_e * 0.20, 0.04, 0.24)
		else:
			em = rc.lerp(Color("#d8f0ff"), 0.18)
			em_energy = clampf(glow_e * 0.38, 0.0, 0.22)
	elif style == "gold" and lit_k < 0.25:
		# 金属度提升后保留柔和暖金底托反射，防止无环境贴图时暗面发黑
		em = rc.lerp(Color("#ffd984"), 0.24)
		em_energy = minf(maxf(glow_e, 0.16), 0.24)
	elif style == "leaf" and lit_k < 0.25:
		em = rc.lerp(Color("#c6f28a"), 0.18)
		em_energy = minf(glow_e, 0.16)
	elif lit_k > 0.01:
		# 点亮/自发光态：亮度与饱和度双封顶防过曝冲白，同时保持太阳与暖灯芯通透暖亮不发暗土
		var is_glow_mat: bool = style == "glow"
		var boosted: Color = _boost_lit_tint(rc)
		var mix_c: Color = rc.lerp(boosted, lit_k * 0.82)
		var damp: float = lerpf(1.0, 0.92 if is_glow_mat else (0.82 if is_small_core else 0.86), lit_k)
		var max_v: float = 0.94 if is_glow_mat else 0.86
		var alb_hsv: Color = Color.from_hsv(mix_c.h, clampf(mix_c.s, 0.26, 0.90), clampf(mix_c.v * damp, 0.48, max_v), 1.0)
		alb = alb_hsv
		var em_s: float = clampf(maxf(mix_c.s * 1.06, 0.48), 0.0, 0.92)
		var em_v: float = clampf(mix_c.v, 0.74, 0.92 if is_glow_mat else 0.88)
		var vivid_em: Color = Color.from_hsv(mix_c.h, em_s, em_v, 1.0)
		em = vivid_em.lerp(Color("#ffd870"), (0.18 if is_glow_mat else 0.12) * lit_k)
		var mood_boost: float = 1.12 if mood_id in ["night", "sunset", "festival"] else 1.0
		var energy_cap: float = 0.34 if has_glow_kid else (0.62 if is_glow_mat else (0.54 if is_small_core else 0.38))
		em_energy = minf(energy_cap * mood_boost, glow_e * (0.48 if is_glow_mat else 0.38) + (0.16 if is_glow_mat else 0.12) * lit_k)
	else:
		em_energy = minf(0.22, glow_e)
	return {"albedo": alb, "emission": em, "energy": em_energy}


func _get_static_mat(stage, kit: Dictionary, style: String, c: Color, sub_mat: String = "") -> StandardMaterial3D:
	var cache: Dictionary = kit["_mats"]
	var eff_sub: String = sub_mat if sub_mat != "" else style
	var key: String = "st_%s_%s_%02x%02x%02x" % [style, eff_sub, roundi(c.r * 255.0), roundi(c.g * 255.0), roundi(c.b * 255.0)]
	if cache.has(key):
		return cache[key]
	var def_g: float = float(DEFAULT_GLOW.get(style, 0.08))
	var mat: StandardMaterial3D = _make_material(stage, style, c, def_g, eff_sub, {})
	cache[key] = mat
	return mat


func _get_static_beam_mat(stage, kit: Dictionary, c: Color, glow_e: float) -> StandardMaterial3D:
	var cache: Dictionary = kit["_mats"]
	var key: String = "st_beam_%02x%02x%02x" % [roundi(c.r * 255.0), roundi(c.g * 255.0), roundi(c.b * 255.0)]
	if cache.has(key):
		return cache[key]
	var mat: StandardMaterial3D = _make_beam_material(stage, c, glow_e)
	cache[key] = mat
	return mat


func _make_beam_material(stage, c: Color, glow_e: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var soft_c: Color = c.lerp(Color("#fff2b8"), 0.25)
	var alpha: float = clampf(0.32 + glow_e * 0.10, 0.22, 0.44)
	mat.albedo_color = Color(soft_c.r, soft_c.g, soft_c.b, alpha)
	mat.albedo_texture = _get_proc_tex(stage, "beam")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = 1
	return mat


func _make_material(stage, style: String, c: Color, init_glow: float = -1.0, sub_mat: String = "", rec: Dictionary = {}) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var glow_val: float = float(DEFAULT_GLOW.get(style, 0.08)) if init_glow < 0.0 else init_glow
	var eff_sub: String = sub_mat if sub_mat != "" else str(rec.get("sub_mat", style))
	var lit: Dictionary = _compute_lit_colors(style, c, glow_val, rec)
	var alb: Color = lit["albedo"]
	var em: Color = lit["emission"]
	var em_e: float = float(lit["energy"])

	# 统一不透明玩具与半透明材质的着色器开关，将 GLSL 变体数压至极低（0 新增着色器变体，保障 Android 性能）
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.clearcoat_enabled = true
	mat.rim_enabled = true
	mat.emission_enabled = true
	mat.albedo_color = alb
	mat.emission = em
	mat.emission_energy_multiplier = em_e

	match style:
		"gummy":
			if eff_sub == "ceramic":
				# 釉面陶瓷：温润细腻反光，区别于硬塑料
				mat.albedo_texture = _get_proc_tex(stage, "ceramic")
				mat.roughness = 0.22
				mat.metallic = 0.0
				mat.metallic_specular = 0.78
				mat.clearcoat = 0.84
				mat.clearcoat_roughness = 0.12
				mat.rim = 0.38
				mat.rim_tint = 0.26
			elif eff_sub == "lacquer_metal":
				# 金属烤漆器物（望远镜筒/铁器等）：高光更锐利、带细腻金属丝
				mat.albedo_texture = _get_proc_tex(stage, "lacquer_metal")
				mat.roughness = 0.17
				mat.metallic = 0.26
				mat.metallic_specular = 0.90
				mat.clearcoat = 0.94
				mat.clearcoat_roughness = 0.07
				mat.rim = 0.54
				mat.rim_tint = 0.22
			else:
				# 精致糖果烤漆：柔和丝滑的釉面清漆反光（去除尖锐硬塑料反光点），温润有实体玩具感
				mat.albedo_texture = _get_proc_tex(stage, "gummy")
				mat.roughness = 0.24
				mat.metallic = 0.0
				mat.metallic_specular = 0.72
				mat.clearcoat = 0.82
				mat.clearcoat_roughness = 0.16
				mat.rim = 0.48
				mat.rim_tint = 0.36
		"wood":
			if eff_sub == "bark":
				# 自然树皮：低反光温润哑光木皮，与精作家具实木清晰区分
				mat.albedo_texture = _get_proc_tex(stage, "bark")
				mat.roughness = 0.76
				mat.metallic = 0.0
				mat.metallic_specular = 0.16
				mat.clearcoat = 0.05
				mat.clearcoat_roughness = 0.68
				mat.rim = 0.22
				mat.rim_tint = 0.56
			else:
				# 温润蜂蜡打磨实木：清晰木纹 + 温和丝光，告别扁平塑料棕
				mat.albedo_texture = _get_proc_tex(stage, "wood")
				mat.roughness = 0.52
				mat.metallic = 0.0
				mat.metallic_specular = 0.34
				mat.clearcoat = 0.26
				mat.clearcoat_roughness = 0.34
				mat.rim = 0.26
				mat.rim_tint = 0.52
		"biscuit":
			if eff_sub == "ceramic":
				# 温润陶瓷杯/瓷盘/奶杯：柔和光泽与陶瓷釉面微纹理
				mat.albedo_texture = _get_proc_tex(stage, "ceramic")
				mat.roughness = 0.20
				mat.metallic = 0.0
				mat.metallic_specular = 0.80
				mat.clearcoat = 0.86
				mat.clearcoat_roughness = 0.11
				mat.rim = 0.40
				mat.rim_tint = 0.24
			elif eff_sub == "cloud_soft":
				# 洁净绒云/冬雪/羊毛：极柔哑光零反光 + 温柔绒边光
				mat.albedo_texture = _get_proc_tex(stage, "cloud_soft")
				mat.roughness = 0.86
				mat.metallic = 0.0
				mat.metallic_specular = 0.08
				mat.clearcoat = 0.0
				mat.clearcoat_roughness = 0.90
				mat.rim = 0.48
				mat.rim_tint = 0.72
			elif eff_sub == "fabric":
				# 柔软织物/棉布/被毯/窗帘：细密经纬肌理 + 丝绒边缘轮廓光
				mat.albedo_texture = _get_proc_tex(stage, "fabric")
				mat.roughness = 0.85
				mat.metallic = 0.0
				mat.metallic_specular = 0.10
				mat.clearcoat = 0.0
				mat.clearcoat_roughness = 0.88
				mat.rim = 0.54
				mat.rim_tint = 0.74
			elif eff_sub == "stone_earth":
				# 手绘陶土/泥岸/鹅卵石：温和自然哑光微粒肌理
				mat.albedo_texture = _get_proc_tex(stage, "stone_earth")
				mat.roughness = 0.80
				mat.metallic = 0.0
				mat.metallic_specular = 0.14
				mat.clearcoat = 0.05
				mat.clearcoat_roughness = 0.74
				mat.rim = 0.24
				mat.rim_tint = 0.58
			else:
				# 洁净明亮绘本画纸/奶油墙面：无斜网纹、通透微蛋壳柔和光感
				mat.albedo_texture = _get_proc_tex(stage, "biscuit")
				mat.roughness = 0.78
				mat.metallic = 0.0
				mat.metallic_specular = 0.14
				mat.clearcoat = 0.04
				mat.clearcoat_roughness = 0.76
				mat.rim = 0.34
				mat.rim_tint = 0.62
		"gold":
			# 拉丝黄铜/香槟金金属：高金属度与锐利高光反差
			mat.albedo_texture = _get_proc_tex(stage, "gold")
			mat.roughness = 0.14
			mat.metallic = 0.48
			mat.metallic_specular = 0.96
			mat.clearcoat = 0.95
			mat.clearcoat_roughness = 0.06
			mat.rim = 0.68
			mat.rim_tint = 0.18
		"frost":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.render_priority = 1
			if eff_sub == "water":
				# 绘本清透流水面：柔和波纹高光 + 镜面清漆水光
				mat.albedo_color = Color(alb.r, alb.g, alb.b, 0.74)
				mat.albedo_texture = _get_proc_tex(stage, "water")
				mat.roughness = 0.08
				mat.metallic = 0.04
				mat.metallic_specular = 0.94
				mat.clearcoat = 0.96
				mat.clearcoat_roughness = 0.05
				mat.rim = 0.56
				mat.rim_tint = 0.18
			elif eff_sub == "lamp_shell":
				# 彩玻璃灯壳：柔雾透彩 + 控制高光/边缘光避免点亮后过曝冲白
				mat.albedo_color = Color(alb.r, alb.g, alb.b, 0.68)
				mat.albedo_texture = _get_proc_tex(stage, "gummy")
				mat.roughness = 0.26
				mat.metallic = 0.0
				mat.metallic_specular = 0.56
				mat.clearcoat = 0.54
				mat.clearcoat_roughness = 0.18
				mat.rim = 0.24
				mat.rim_tint = 0.34
			else:
				# 晶莹清透玻璃窗/镜片：双斜反光带 + 折光亮边
				mat.albedo_color = Color(alb.r, alb.g, alb.b, 0.56)
				mat.albedo_texture = _get_proc_tex(stage, "frost")
				mat.roughness = 0.08
				mat.metallic = 0.05
				mat.metallic_specular = 0.92
				mat.clearcoat = 0.96
				mat.clearcoat_roughness = 0.05
				mat.rim = 0.72
				mat.rim_tint = 0.16
		"leaf":
			if eff_sub == "grass":
				# 绒感草坡/山丘：低反光自然草绒质感 + 柔和暖阳边缘光，告别打蜡塑料西瓜球
				mat.albedo_texture = _get_proc_tex(stage, "grass")
				mat.roughness = 0.74
				mat.metallic = 0.0
				mat.metallic_specular = 0.14
				mat.clearcoat = 0.04
				mat.clearcoat_roughness = 0.72
				mat.rim = 0.36
				mat.rim_tint = 0.56
			elif eff_sub == "foliage":
				# 树冠簇叶/灌木：层次感叶团斑驳受光 + 温润轮廓边缘光
				mat.albedo_texture = _get_proc_tex(stage, "foliage")
				mat.roughness = 0.58
				mat.metallic = 0.0
				mat.metallic_specular = 0.22
				mat.clearcoat = 0.10
				mat.clearcoat_roughness = 0.54
				mat.rim = 0.42
				mat.rim_tint = 0.48
			else:
				# 单叶/嫩芽/竹帘：细腻植物叶脉光泽
				mat.albedo_texture = _get_proc_tex(stage, "leaf")
				mat.roughness = 0.48
				mat.metallic = 0.0
				mat.metallic_specular = 0.30
				mat.clearcoat = 0.20
				mat.clearcoat_roughness = 0.36
				mat.rim = 0.38
				mat.rim_tint = 0.44
		"glow":
			# 发光灯芯/星体：饱满浓郁自发光核心 + 独立背后柔光晕
			mat.albedo_texture = _get_proc_tex(stage, "gummy")
			mat.roughness = 0.26
			mat.metallic = 0.0
			mat.metallic_specular = 0.52
			mat.clearcoat = 0.50
			mat.clearcoat_roughness = 0.20
			mat.rim = 0.44
			mat.rim_tint = 0.24
		"slot":
			mat.albedo_texture = _get_proc_tex(stage, "wood")
			mat.roughness = 0.84
			mat.metallic = 0.0
			mat.metallic_specular = 0.08
			mat.clearcoat = 0.0
			mat.clearcoat_roughness = 0.82
			mat.rim = 0.06
			mat.rim_tint = 0.55
			mat.emission = Color.BLACK
			mat.emission_energy_multiplier = 0.0
		_:
			mat.albedo_texture = _get_proc_tex(stage, "gummy")
			mat.roughness = 0.34
			mat.clearcoat = 0.36
			mat.clearcoat_roughness = 0.22
			mat.rim = 0.32
			mat.rim_tint = 0.45
	return mat


func _make_card_material(mat_style: String, tex: Texture2D, is_illus: bool) -> StandardMaterial3D:
	# 沿用 voyage.gd _nav_prop_mat 方案：关闭镜面片高光，防止透明图标边缘泛出方片反光。
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.94, 0.92, 1.0)
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.44 if mat_style == "glow" else 0.22
	mat.render_priority = 2
	_apply_card_texture(mat, tex, is_illus)
	return mat


func _apply_card_texture(mat: StandardMaterial3D, tex: Texture2D, is_illus: bool) -> void:
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if is_illus else BaseMaterial3D.TRANSPARENCY_ALPHA
	if tex == null:
		mat.albedo_texture = null
		mat.emission_texture = null
		mat.uv1_scale = Vector3.ONE
		mat.uv1_offset = Vector3.ZERO
		return
	# AtlasTexture 在 3D StandardMaterial3D 上不会自动裁切 region，须换算 uv1_scale / uv1_offset。
	if tex is AtlasTexture:
		var at: AtlasTexture = tex as AtlasTexture
		if at.atlas != null:
			var asz: Vector2 = at.atlas.get_size()
			if asz.x > 1.0 and asz.y > 1.0 and at.region.size.x > 1.0 and at.region.size.y > 1.0:
				var pad_x: float = 0.5 / asz.x
				var pad_y: float = 0.5 / asz.y
				var u0: float = at.region.position.x / asz.x + pad_x
				var v0: float = at.region.position.y / asz.y + pad_y
				var uw: float = maxf(0.001, at.region.size.x / asz.x - pad_x * 2.0)
				var vh: float = maxf(0.001, at.region.size.y / asz.y - pad_y * 2.0)
				mat.albedo_texture = at.atlas
				mat.emission_texture = at.atlas
				mat.uv1_scale = Vector3(uw, vh, 1.0)
				mat.uv1_offset = Vector3(u0, v0, 0.0)
				return
	mat.albedo_texture = tex
	mat.emission_texture = tex
	mat.uv1_scale = Vector3.ONE
	mat.uv1_offset = Vector3.ZERO


func _fetch_card_texture(tex_kind: String, card_id: int) -> Texture2D:
	if _trip_ref == null:
		return null
	var cid: int = clampi(card_id, 0, maxi(0, int(_trip_ref.cards.size()) - 1))
	if tex_kind == "illus":
		var ill: Texture2D = _trip_ref.illustration(cid)
		if ill != null:
			return ill
	return _trip_ref.icon(cid)


func _sync_node_material(rec: Dictionary) -> void:
	var dm: Array = rec["dyn_mats"]
	if not dm.is_empty():
		var shape: String = str(rec["shape"])
		var style: String = str(rec["mat"])
		var sub_mat: String = str(rec.get("sub_mat", style))
		var col: Color = rec["color"]
		var glow_e: float = float(rec["glow"])
		var is_beam: bool = bool(rec["is_beam"])
		var is_halo_orb: bool = bool(rec["is_halo_orb"])
		var is_pool: bool = bool(rec["is_light_pool"])
		for mat_raw in dm:
			var mat: StandardMaterial3D = mat_raw
			if mat == null:
				continue
			if shape == "card":
				mat.emission_energy_multiplier = clampf(glow_e * 0.85, 0.14, 0.92)
				continue
			if is_beam:
				var sc: Color = col.lerp(Color("#fff2b8"), 0.25)
				var ba: float = clampf(0.28 + glow_e * 0.12, 0.18, 0.44)
				mat.albedo_color = Color(sc.r, sc.g, sc.b, ba)
				continue
			if is_halo_orb:
				var hc: Color = _boost_lit_tint(col).lerp(Color("#ffd672"), 0.30)
				var ha: float = clampf(0.24 + clampf(glow_e, 0.0, 1.2) * 0.12, 0.22, 0.38)
				mat.albedo_color = Color(hc.r, hc.g, hc.b, ha)
				continue
			if is_pool:
				var pc: Color = _boost_lit_tint(col).lerp(Color("#ffcf68"), 0.40)
				var pa: float = clampf(0.18 + clampf(glow_e, 0.0, 1.4) * 0.11, 0.16, 0.32)
				mat.albedo_color = Color(pc.r, pc.g, pc.b, pa)
				continue
			var lit: Dictionary = _compute_lit_colors(style, col, glow_e, rec)
			var alb: Color = lit["albedo"]
			var em: Color = lit["emission"]
			var em_e: float = float(lit["energy"])
			var alpha: float = 1.0
			if style == "frost":
				if sub_mat == "water":
					alpha = 0.74
				elif sub_mat == "lamp_shell":
					alpha = 0.68
				else:
					alpha = 0.56
			mat.albedo_color = Color(alb.r, alb.g, alb.b, alpha)
			mat.emission_enabled = true
			if style == "slot" and glow_e <= 0.005:
				mat.emission = Color.BLACK
				mat.emission_energy_multiplier = 0.0
			else:
				mat.emission = em
				mat.emission_energy_multiplier = em_e
	_sync_node_glow_fx(rec, 0.0, false)


func _sync_card_texture(rec: Dictionary) -> void:
	var dm: Array = rec["dyn_mats"]
	if dm.is_empty():
		return
	var mat: StandardMaterial3D = dm[0]
	var tex_kind: String = str(rec["tex"])
	var is_illus: bool = tex_kind == "illus"
	var tex: Texture2D = _fetch_card_texture(tex_kind, int(rec["card"]))
	_apply_card_texture(mat, tex, is_illus)
	var f_raw: Variant = rec.get("card_frame", null)
	if f_raw is Node3D and is_instance_valid(f_raw):
		(f_raw as Node3D).visible = is_illus
	var face_raw: Variant = rec.get("card_face", null)
	if face_raw is MeshInstance3D and is_instance_valid(face_raw) and _stage_ref != null:
		var face_mi: MeshInstance3D = face_raw as MeshInstance3D
		face_mi.mesh = _ensure_card_rrect(_stage_ref) if is_illus else _ensure_unit_quad(_stage_ref)
		face_mi.position.z = 6.2 if is_illus else 0.0


# ==============================================================================
# 内部：节点变换、果冻弹性动效、3D/2D 双层接触阴影、粒子池与角色驱动
# ==============================================================================

func _sync_node_visual(rec: Dictionary, t: float, motion: bool) -> void:
	var piv_raw: Variant = rec["pivot"]
	if piv_raw == null or not is_instance_valid(piv_raw):
		return
	var piv: Node3D = piv_raw
	piv.visible = bool(rec["visible"])

	var is_child: bool = str(rec["parent"]) != ""
	var base_p3: Vector3 = design_to_local3d(rec["pos"], is_child)
	var lift_v: float = float(rec["lift_z"])
	base_p3.z += lift_v
	var rot_deg_v: Vector3 = rec["rot_deg"]
	var torus_x_comp: float = float(rec.get("torus_rot_x_comp", 0.0))
	var kids: Array = rec["children"]
	var has_kids: bool = not kids.is_empty()
	var piv_rot_deg: Vector3 = rot_deg_v
	if absf(torus_x_comp) > 0.01 and not has_kids:
		# 无子节点的双翻圆环在视觉枢轴扣减多余的 X90°，保持后续 Z 旋转、摇摆与弹性缩放均位于屏幕 XY 平面
		piv_rot_deg = Vector3(rot_deg_v.x + torus_x_comp, rot_deg_v.y, rot_deg_v.z)
	var base_rot: Vector3 = rot_deg_to_godot(piv_rot_deg)
	var base_sc: Vector3 = rec["scale"]
	var pop_s: float = float(rec["pop_scale"])

	# 温和循环动画（低动态模式保持静止零偏移）
	var loop_kind: String = str(rec["loop"])
	var off_p: Vector3 = Vector3.ZERO
	var off_rot: Vector3 = Vector3.ZERO
	var sc_fx: Vector3 = Vector3.ONE
	if motion and loop_kind != "none":
		var spd: float = float(rec["loop_speed"])
		var amp: float = float(rec["loop_amp"])
		var ph: float = float(rec["loop_phase"])
		var wt: float = t * spd + ph
		match loop_kind:
			"bob":
				off_p.y += sin(wt) * clampf(amp, 1.0, 40.0)
			"spin":
				off_rot.z -= wt
			"sway":
				off_rot.z += deg_to_rad(sin(wt) * clampf(amp, 2.0, 32.0))
			"pulse":
				var ps: float = 1.0 + sin(wt) * clampf(amp, 0.02, 0.35)
				sc_fx *= Vector3(ps, ps, ps)
			"flutter":
				off_p.y += sin(wt * 1.35) * clampf(amp, 2.0, 22.0)
				off_rot.z += deg_to_rad(sin(wt * 2.1) * clampf(amp * 0.85, 3.0, 22.0))

	# 干扰物点错轻柔摇头晃动（零惩罚视觉反馈）
	var sh: float = float(rec["shake_timer"])
	if sh > 0.0 and motion:
		var decay: float = sh / 0.44
		var wave: float = sin(sh * 38.0)
		off_p.x += wave * 7.5 * decay
		off_rot.z += wave * 0.065 * decay

	# 轻点反馈：体积守恒果冻弹性形变（Squash & Stretch）
	var pt: float = float(rec["pulse_timer"])
	if pt > 0.0 and motion:
		var pu: float = clampf(1.0 - pt / 0.28, 0.0, 1.0)
		var env: float = sin(pu * PI)
		var osc: float = cos(pu * PI * 1.65)
		var stretch_x: float = 1.0 + env * (0.11 + 0.06 * osc)
		var stretch_y: float = 1.0 + env * (0.11 - 0.07 * osc)
		sc_fx *= Vector3(stretch_x, stretch_y, 1.0 + env * 0.06)

	# 放下/移动到位时的轻柔落地缓冲弹性
	var lt: float = float(rec["land_timer"])
	if lt > 0.0 and motion:
		var lu: float = clampf(1.0 - lt / 0.24, 0.0, 1.0)
		var l_env: float = sin(lu * PI) * (1.0 - lu * 0.45)
		sc_fx *= Vector3(1.0 + l_env * 0.10, 1.0 - l_env * 0.09, 1.0 + l_env * 0.04)

	# 拖拽拾起轻柔微放大手感（仅视觉层，不修改逻辑 scale）
	if lift_v > 2.0 and motion:
		var lift_k: float = clampf(lift_v / 36.0, 0.0, 1.0)
		var up_s: float = 1.0 + 0.055 * lift_k
		sc_fx *= Vector3(up_s, up_s, 1.0)

	piv.position = base_p3 + off_p
	piv.rotation = base_rot + off_rot
	piv.scale = Vector3(base_sc.x * pop_s * sc_fx.x, base_sc.y * pop_s * sc_fx.y, base_sc.z * pop_s * sc_fx.z)
	if absf(torus_x_comp) > 0.01 and has_kids:
		# 若该圆环本身挂有子节点，保持枢轴旋转不动以免偏移子节点坐标，仅对可见网格做反向补偿
		var vis_raw: Variant = rec.get("visual", null)
		if vis_raw is Node3D and is_instance_valid(vis_raw):
			var eff_rot_deg: Vector3 = Vector3(rot_deg_v.x + torus_x_comp, rot_deg_v.y, rot_deg_v.z)
			var piv_b: Basis = Basis.from_euler(base_rot + off_rot)
			var eff_b: Basis = Basis.from_euler(rot_deg_to_godot(eff_rot_deg) + off_rot)
			(vis_raw as Node3D).basis = piv_b.inverse() * eff_b * Basis(Vector3.RIGHT, PI * 0.5)


func _compute_world_xf(nid: String) -> Transform3D:
	var chain: Array[String] = []
	var cur: String = nid
	var guard: int = 0
	while cur != "" and nodes.has(cur) and guard < 8:
		guard += 1
		chain.append(cur)
		cur = str(nodes[cur]["parent"])
	var xf: Transform3D = _stage_fit_xf()
	for i in range(chain.size() - 1, -1, -1):
		var rec: Dictionary = nodes[chain[i]]
		var is_child: bool = str(rec["parent"]) != ""
		var local_p: Vector3 = design_to_local3d(rec["pos"], is_child)
		var local_b: Basis = Basis.from_euler(rot_deg_to_godot(rec["rot_deg"])).scaled(rec["scale"])
		xf = xf * Transform3D(local_b, local_p)
	return xf


func _get_card_shadow_mat(stage, kit: Dictionary) -> StandardMaterial3D:
	if kit.has("_card_shadow_mat"):
		return kit["_card_shadow_mat"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = stage.shadow_tex
	var tone: Color = Color("#181f38", 0.44) if mood_id == "night" else Color("#3c2214", 0.36)
	mat.albedo_color = tone
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = 0
	kit["_card_shadow_mat"] = mat
	return mat


func _get_contact_shadow_mat(stage, kit: Dictionary) -> StandardMaterial3D:
	if kit.has("_contact_shadow_mat"):
		return kit["_contact_shadow_mat"]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = stage.shadow_tex
	var tone: Color = Color("#3e2414", 0.31)
	match mood_id:
		"night":
			tone = Color("#121b38", 0.36)
		"cool":
			tone = Color("#1f3552", 0.30)
		"sunset", "festival":
			tone = Color("#4a2018", 0.32)
	mat.albedo_color = tone
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = -1
	kit["_contact_shadow_mat"] = mat
	return mat


func _build_contact_shadows(stage, kit: Dictionary) -> void:
	# 为摆放在 3D 底座/桌面/台面上的中小型落地道具补充 3D 贴脚接触影（水平稳定，不随物体旋转歪斜）
	if root_node == null or stage.shadow_tex == null:
		return
	var quad: QuadMesh = _ensure_unit_quad(stage)
	var mat: StandardMaterial3D = _get_contact_shadow_mat(stage, kit)
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		if str(rec["parent"]) != "":
			continue
		var shape: String = str(rec["shape"])
		if shape == "card" or bool(rec["is_beam"]) or bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"]):
			continue
		var mat_name: String = str(rec["mat"])
		if mat_name in ["glow", "frost", "slot"]:
			continue
		var wp: Vector3 = node_world_design_pos(nid)
		var sc: Vector3 = rec["scale"]
		var eff_rx: float = float(rec["bound_rx"]) * absf(sc.x) * _stage_scale
		var eff_bot: float = maxf(12.0, float(rec["bound_bottom"]) - float(rec.get("bottom_trim", 0.0)))
		var bottom_y: float = wp.y + eff_bot * absf(sc.y) * _stage_scale
		# 聚焦台面/地面上的独立中小型立件（含后排坐落于宽木台上的亭柱、树干与案几件；大底座仍走背景双层大软影）
		if eff_rx >= 12.0 and eff_rx <= 175.0 and bottom_y >= 340.0 and wp.z >= -45.0:
			var smi: MeshInstance3D = MeshInstance3D.new()
			smi.mesh = quad
			smi.material_override = mat
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_node.add_child(smi)
			_contact_shadows[nid] = smi


func _find_contact_support_surface(nid: String, wp: Vector3, foot_y: float, prop_front_z: float) -> Dictionary:
	# 检测正下方是否存在厚台面/木桌/底座，避免贴脚接触影沉入厚台面 Z 深度内部而被遮挡；同时避让前景遮挡物
	var best_gap: float = 26.0
	var best_oid: String = ""
	var out: Dictionary = {}
	for oid in nodes_order:
		if _same_node_family(nid, oid):
			continue
		if not is_node_visible(oid):
			continue
		var orec: Dictionary = nodes[oid]
		var oshape: String = str(orec["shape"])
		if oshape != "box" and oshape != "oval":
			continue
		if bool(orec["is_beam"]) or bool(orec["is_halo_orb"]) or bool(orec["is_light_pool"]):
			continue
		var omat: String = str(orec["mat"])
		if not (omat in ["wood", "biscuit", "gummy", "leaf"]):
			continue
		var osc: Vector3 = orec["scale"]
		var orx: float = float(orec["bound_rx"]) * absf(osc.x) * _stage_scale
		var ory: float = float(orec["bound_ry"]) * absf(osc.y) * _stage_scale
		if orx < 56.0 or ory > 82.0:
			continue
		var owp: Vector3 = node_world_design_pos(oid)
		if wp.x < owp.x - orx + 4.0 or wp.x > owp.x + orx - 4.0:
			continue
		var surf_top_y: float = owp.y - ory
		var gap: float = absf(foot_y - surf_top_y)
		if gap <= best_gap:
			var surf_front_z: float = owp.z + float(orec["bound_depth"]) * absf(osc.z) * _stage_scale
			if surf_front_z >= wp.z - 8.0 and (surf_front_z - prop_front_z) <= 88.0:
				best_gap = gap
				best_oid = oid
				out = {
					"top_y": surf_top_y,
					"front_z": surf_front_z
				}
	if out.is_empty():
		return out
	# 若物体脚底前方已有独立实心前景道具遮挡，则不将接触影前移，防止影子错画到前排道具表面
	var sup_top_y: float = float(out["top_y"])
	for fid in nodes_order:
		if _same_node_family(nid, fid) or _same_node_family(best_oid, fid):
			continue
		if not is_node_visible(fid):
			continue
		var frec: Dictionary = nodes[fid]
		var fshape: String = str(frec["shape"])
		if fshape == "group" or fshape == "card":
			continue
		if bool(frec["is_beam"]) or bool(frec["is_halo_orb"]) or bool(frec["is_light_pool"]):
			continue
		var fmat: String = str(frec["mat"])
		if fmat in ["glow", "frost", "slot"]:
			continue
		var fsc: Vector3 = frec["scale"]
		var fwp: Vector3 = node_world_design_pos(fid)
		var f_front_z: float = fwp.z + float(frec["bound_depth"]) * absf(fsc.z) * _stage_scale
		if f_front_z <= prop_front_z + 2.0:
			continue
		var frx: float = float(frec["bound_rx"]) * absf(fsc.x) * _stage_scale
		var fry: float = float(frec["bound_ry"]) * absf(fsc.y) * _stage_scale
		if absf(wp.x - fwp.x) <= frx + 6.0 and sup_top_y >= fwp.y - fry - 6.0 and sup_top_y <= fwp.y + fry + 6.0:
			return {}
	return out


func _sync_contact_shadows(_t: float, _motion: bool) -> void:
	if _contact_shadows.is_empty():
		return
	for nid_raw in _contact_shadows:
		var nid: String = str(nid_raw)
		var smi: MeshInstance3D = _contact_shadows[nid]
		if not is_instance_valid(smi) or not nodes.has(nid):
			continue
		var rec: Dictionary = nodes[nid]
		if not is_node_visible(nid):
			smi.visible = false
			continue
		var wp: Vector3 = node_world_design_pos(nid)
		var sc: Vector3 = rec["scale"]
		var rest_y: float = float(rec["rest_screen_y"])
		var lift: float = maxf(0.0, rest_y - wp.y) + maxf(0.0, float(rec["lift_z"])) * 0.8
		if lift > 95.0:
			smi.visible = false
			continue
		var fade: float = clampf(1.0 - lift / 95.0, 0.25, 1.0)
		var rx: float = clampf(float(rec["bound_rx"]) * absf(sc.x) * _stage_scale * 1.18 * fade, 16.0, 195.0)
		var ry: float = clampf(rx * 0.24, 6.0, 20.0)
		var eff_bot: float = maxf(12.0, float(rec["bound_bottom"]) - float(rec.get("bottom_trim", 0.0)))
		var foot_y: float = wp.y + eff_bot * absf(sc.y) * _stage_scale
		var sy: float = foot_y + 2.0
		var prop_dep: float = float(rec["bound_depth"]) * absf(sc.z) * _stage_scale
		var sh_z: float = wp.z - clampf(prop_dep * 0.45, 4.0, 16.0)
		# 若立于厚台面/木桌之上，将贴脚接触影精准贴附于台面前缘之上并收紧纵向高度，避免沉入台面内部消失
		var sup: Dictionary = _find_contact_support_surface(nid, wp, foot_y, wp.z + prop_dep)
		if not sup.is_empty():
			var sup_front_z: float = float(sup["front_z"])
			if sup_front_z + 0.6 > sh_z:
				sh_z = minf(sup_front_z + 0.6, BURST_MAX_Z)
				ry = clampf(rx * 0.14, 4.2, 9.2)
				sy = float(sup["top_y"]) + clampf(ry * 0.44, 1.8, 4.5)
		smi.visible = true
		smi.position = Vector3(wp.x + 2.0, 720.0 - sy, sh_z)
		smi.scale = Vector3(rx * 2.0, ry * 2.0, 1.0)


func _root_ancestor_id(nid: String) -> String:
	var cur: String = nid
	var guard: int = 0
	while cur != "" and nodes.has(cur) and guard < 8:
		guard += 1
		var pid: String = str(nodes[cur]["parent"])
		if pid == "" or not nodes.has(pid):
			return cur
		cur = pid
	return cur


func _same_node_family(a_id: String, b_id: String) -> bool:
	if a_id == b_id:
		return true
	return _root_ancestor_id(a_id) == _root_ancestor_id(b_id)


func _find_nearby_lamp_host(nid: String, wp: Vector3) -> Dictionary:
	# 查找与显式光晕球同坐标的实体灯体/灯笼外壳，使柔光片精确贴合灯体比例并退至灯背
	var best_d2: float = 28.0 * 28.0
	var out: Dictionary = {}
	for oid in nodes_order:
		if oid == nid:
			continue
		var orec: Dictionary = nodes[oid]
		var oshape: String = str(orec["shape"])
		if oshape in ["group", "card"]:
			continue
		if bool(orec["is_beam"]) or bool(orec["is_halo_orb"]) or bool(orec["is_light_pool"]):
			continue
		var owp: Vector3 = node_world_design_pos(oid)
		var dx: float = owp.x - wp.x
		var dy: float = owp.y - wp.y
		var d2: float = dx * dx + dy * dy
		if d2 > best_d2:
			continue
		var osc: Vector3 = orec["scale"]
		var orx: float = float(orec["bound_rx"]) * absf(osc.x) * _stage_scale
		var ory: float = float(orec["bound_ry"]) * absf(osc.y) * _stage_scale
		var odep: float = float(orec["bound_depth"]) * absf(osc.z) * _stage_scale
		if orx < 10.0 and ory < 10.0:
			continue
		if out.is_empty() or (orx * ory > float(out["rx"]) * float(out["ry"]) and d2 <= best_d2):
			best_d2 = d2 + 16.0
			out = {"rx": orx, "ry": ory, "depth": odep}
	return out


func _halo_neighbor_clearance(nid: String, wp: Vector3, want_rx: float, want_ry: float, include_hidden_cards: bool = false) -> Vector2:
	# 避开相邻故事画框与并排独立灯具，防止光晕压切画框或相邻灯晕粘连冲白
	var out_rx: float = want_rx
	var out_ry: float = want_ry
	var rec: Dictionary = nodes[nid] if nodes.has(nid) else {}
	var rec_is_halo: bool = bool(rec.get("is_halo_orb", false))
	for oid in nodes_order:
		if _same_node_family(nid, oid):
			continue
		var orec: Dictionary = nodes[oid]
		var oshape: String = str(orec["shape"])
		if oshape == "group" or bool(orec["is_beam"]) or bool(orec["is_light_pool"]):
			continue
		var is_card: bool = oshape == "card"
		if not is_node_visible(oid):
			if not (include_hidden_cards and is_card):
				continue
		var owp: Vector3 = node_world_design_pos(oid)
		var osc: Vector3 = orec["scale"]
		var orx: float = float(orec["bound_rx"]) * absf(osc.x) * _stage_scale
		var ory: float = float(orec["bound_ry"]) * absf(osc.y) * _stage_scale
		if is_card:
			# 故事画框含外框约 12px，优先禁止任何光晕外缘侵入画框边界
			var crx: float = orx + 12.0
			var cry: float = ory + 12.0
			var dx_c: float = absf(owp.x - wp.x)
			var dy_c: float = absf(owp.y - wp.y)
			if dy_c < cry + out_ry * 0.65 and dx_c > crx * 0.72:
				var gap_x: float = dx_c - crx
				if gap_x > 4.0:
					out_rx = minf(out_rx, maxf(18.0, gap_x / 0.76))
				elif gap_x > -8.0:
					out_rx = minf(out_rx, 20.0)
			if dx_c < crx + out_rx * 0.65 and dy_c > cry * 0.72:
				var gap_y: float = dy_c - cry
				if gap_y > 4.0:
					out_ry = minf(out_ry, maxf(18.0, gap_y / 0.76))
		elif not rec_is_halo and (bool(orec["is_lamp_shell"]) or str(orec["mat"]) == "glow"):
			# 并排相邻发光灯体各自收敛在半间距内，避免光晕重叠洗白
			var dx_l: float = absf(owp.x - wp.x)
			var dy_l: float = absf(owp.y - wp.y)
			if dx_l > 30.0 and dx_l < 190.0 and dy_l < maxf(ory, out_ry) * 0.9:
				out_rx = minf(out_rx, maxf(20.0, dx_l * 0.48))
	return Vector2(clampf(out_rx, 16.0, 72.0), clampf(out_ry, 16.0, 76.0))


func _clamp_halo_behind_z(nid: String, wp: Vector3, desired_z: float) -> float:
	# 光晕退至发光体背面，但不可沉入其后方实心大背板（画板/天空板/桌面挡板）之后
	var out_z: float = desired_z
	for oid in nodes_order:
		if _same_node_family(nid, oid):
			continue
		if not is_node_visible(oid):
			continue
		var orec: Dictionary = nodes[oid]
		if str(orec["shape"]) != "box":
			continue
		if bool(orec["is_beam"]) or bool(orec["is_halo_orb"]) or bool(orec["is_light_pool"]) or bool(orec["is_lamp_shell"]):
			continue
		var osc: Vector3 = orec["scale"]
		var orx: float = float(orec["bound_rx"]) * absf(osc.x) * _stage_scale
		var ory: float = float(orec["bound_ry"]) * absf(osc.y) * _stage_scale
		if orx < 60.0 or ory < 32.0:
			continue
		var owp: Vector3 = node_world_design_pos(oid)
		if absf(wp.x - owp.x) > orx + 12.0 or absf(wp.y - owp.y) > ory + 12.0:
			continue
		var front_z: float = owp.z + float(orec["bound_depth"]) * absf(osc.z) * _stage_scale
		if front_z <= wp.z + 1.0:
			out_z = maxf(out_z, front_z + 1.4)
	return minf(out_z, wp.z - 1.0)


func _has_explicit_halo_nearby(nid: String, wp: Vector3) -> bool:
	for oid in nodes_order:
		if oid == nid:
			continue
		var orec: Dictionary = nodes[oid]
		if not bool(orec["is_halo_orb"]):
			continue
		if not is_node_visible(oid):
			continue
		var owp: Vector3 = node_world_design_pos(oid)
		var dx: float = owp.x - wp.x
		var dy: float = owp.y - wp.y
		if dx * dx + dy * dy <= 28.0 * 28.0:
			return true
	return false


func _wants_glow_fx(rec: Dictionary) -> bool:
	var shape: String = str(rec["shape"])
	if shape == "group" or shape == "card" or bool(rec["is_beam"]):
		return false
	if bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"]) or bool(rec["is_lamp_shell"]):
		return false
	var mat_name: String = str(rec["mat"])
	if mat_name == "slot" or mat_name == "frost":
		return false
	var nid: String = str(rec["id"])
	if mat_name != "glow" and not dynamic_ids.has(nid):
		return false
	var sc: Vector3 = rec["scale"]
	var max_r: float = maxf(float(rec["bound_rx"]) * absf(sc.x), float(rec["bound_ry"]) * absf(sc.y))
	return max_r >= 4.0 and max_r <= 135.0


func _make_glow_halo_mat(stage, is_star: bool) -> StandardMaterial3D:
	# Additive 柔和径向光晕片（与阴影片共享 Unshaded Alpha 管线，零增加 shader 变体表槽位；默认置于道具背后）
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = _get_proc_tex(stage, "halo_star" if is_star else "halo")
	mat.albedo_color = Color(1.0, 0.92, 0.72, 0.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = 0
	return mat


func _build_glow_fx(stage) -> void:
	if root_node == null:
		return
	var quad: QuadMesh = _ensure_unit_quad(stage)
	var spill_count: int = 0
	var idx_i: int = 0
	for nid in nodes_order:
		idx_i += 1
		var rec: Dictionary = nodes[nid]
		if not _wants_glow_fx(rec):
			continue
		var shape: String = str(rec["shape"])
		var is_star: bool = shape == "star"
		var hmat: StandardMaterial3D = _make_glow_halo_mat(stage, is_star)
		var hmi: MeshInstance3D = MeshInstance3D.new()
		hmi.mesh = quad
		hmi.material_override = hmat
		hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hmi.visible = false
		root_node.add_child(hmi)
		_glow_halos[nid] = {
			"node": hmi,
			"mat": hmat,
			"is_star": is_star,
			"phase": float(idx_i) * 0.85
		}

		# 为灯具、灯笼、心灯与低位发光体配置邻近台面/横梁局部暖光反射斑（上限 MAX_GLOW_SPILLS）
		var is_thin_line: bool = shape == "capsule" and maxf(float(rec["bound_rx"]), float(rec["bound_ry"])) >= 36.0
		if spill_count < MAX_GLOW_SPILLS and shape != "torus" and not is_thin_line:
			var smat: StandardMaterial3D = _make_glow_halo_mat(stage, false)
			smat.render_priority = 1
			var smi: MeshInstance3D = MeshInstance3D.new()
			smi.mesh = quad
			smi.material_override = smat
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			smi.visible = false
			root_node.add_child(smi)
			_glow_spills[nid] = {
				"node": smi,
				"mat": smat
			}
			spill_count += 1


func _find_nearby_surface(nid: String, wp: Vector3, bot_y: float) -> Dictionary:
	# 查找紧邻当前发光体的下方木台/书案或上方横梁，让点亮光源真实染暖周边结构面
	var rec: Dictionary = nodes[nid]
	var pid: String = str(rec["parent"])
	var best_gap: float = 120.0
	var found: Dictionary = {}

	for other_id in nodes_order:
		if other_id == nid or other_id == pid:
			continue
		if not is_node_visible(other_id):
			continue
		var orec: Dictionary = nodes[other_id]
		if str(orec["parent"]) == nid or bool(orec["is_halo_orb"]) or bool(orec["is_light_pool"]):
			continue
		if str(orec["shape"]) != "box":
			continue
		var omat: String = str(orec["mat"])
		if not (omat in ["wood", "biscuit", "gummy"]):
			continue
		var osc: Vector3 = orec["scale"]
		var orx: float = float(orec["bound_rx"]) * absf(osc.x) * _stage_scale
		var ory: float = float(orec["bound_ry"]) * absf(osc.y) * _stage_scale
		if orx < 48.0 or ory > 95.0:
			continue
		var owp: Vector3 = node_world_design_pos(other_id)
		if wp.x < owp.x - orx - 16.0 or wp.x > owp.x + orx + 16.0:
			continue
		var surf_top_y: float = owp.y - ory
		var surf_bot_y: float = owp.y + ory
		var surf_front_z: float = owp.z + float(orec["bound_depth"]) * absf(osc.z) * _stage_scale

		# 情形 A：台面位于发光体下方（如夜灯照亮桌面/长台）
		var down_gap: float = surf_top_y - wp.y
		if down_gap >= -18.0 and down_gap <= 118.0 and absf(down_gap) < best_gap:
			best_gap = absf(down_gap)
			found = {
				"y": surf_top_y + minf(ory * 0.45, 10.0),
				"z": minf(surf_front_z + 2.2, BURST_MAX_Z),
				"scale_y": 0.42
			}
		# 情形 B：横梁位于发光体上方（如约定灯向上染暖门梁底沿）
		var up_gap: float = wp.y - surf_bot_y
		if up_gap >= 0.0 and up_gap <= 72.0 and up_gap < best_gap:
			best_gap = up_gap
			found = {
				"y": surf_bot_y - minf(ory * 0.35, 6.0),
				"z": minf(surf_front_z + 2.2, BURST_MAX_Z),
				"scale_y": 0.34
			}

	if found.is_empty() and bot_y >= 375.0 and wp.z >= -45.0:
		# 情形 C：低位落地发光件向脚下地面投射柔和暖光圈
		found = {
			"y": bot_y + 6.0,
			"z": minf(wp.z - 6.0, BURST_MAX_Z),
			"scale_y": 0.36
		}
	return found


func _sync_node_glow_fx(rec: Dictionary, t: float, motion: bool) -> void:
	var nid: String = str(rec["id"])
	var has_halo: bool = _glow_halos.has(nid)
	var has_spill: bool = _glow_spills.has(nid)
	if not has_halo and not has_spill:
		return

	var glow_e: float = float(rec["glow"])
	var style: String = str(rec["mat"])
	var vis_raw: Variant = rec.get("visual", null)
	var visual_ok: bool = not (vis_raw is Node3D and is_instance_valid(vis_raw)) or (vis_raw as Node3D).visible
	var visible_ok: bool = is_node_visible(nid) and visual_ok and glow_e >= 0.34
	if not visible_ok:
		if has_halo:
			var he_off: Dictionary = _glow_halos[nid]
			var hmi_off: MeshInstance3D = he_off["node"]
			if is_instance_valid(hmi_off):
				hmi_off.visible = false
		if has_spill:
			var se_off: Dictionary = _glow_spills[nid]
			var smi_off: MeshInstance3D = se_off["node"]
			if is_instance_valid(smi_off):
				smi_off.visible = false
		return

	var wp: Vector3 = node_world_design_pos(nid)
	var piv_raw: Variant = rec.get("pivot", null)
	if piv_raw is Node3D and is_instance_valid(piv_raw) and (piv_raw as Node3D).is_inside_tree():
		var gpos: Vector3 = (piv_raw as Node3D).global_position
		wp = Vector3(gpos.x, 720.0 - gpos.y, gpos.z)
	var sc: Vector3 = rec["scale"]
	var shape: String = str(rec["shape"])
	var col: Color = rec["color"]
	var eff_rx: float = float(rec["bound_rx"]) * absf(sc.x) * _stage_scale
	var eff_ry: float = float(rec["bound_ry"]) * absf(sc.y) * _stage_scale
	var eff_depth: float = float(rec["bound_depth"]) * absf(sc.z) * _stage_scale
	var base_r: float = clampf(maxf(eff_rx, eff_ry), 10.0, 64.0)

	# 若位于半透明彩灯壳内部（如约定灯 lamp_core -> lamp_frame），将柔光贴合灯壳外形并后置在灯壳背面
	var pid: String = str(rec["parent"])
	var shell_parent: Dictionary = {}
	var parent_glowing: bool = false
	if pid != "" and nodes.has(pid):
		var prec: Dictionary = nodes[pid]
		if bool(prec["is_lamp_shell"]) and is_node_visible(pid):
			shell_parent = prec
		elif float(prec["glow"]) >= 0.34 and is_node_visible(pid):
			parent_glowing = true

	var lit_k: float = clampf((glow_e - 0.32) / 0.78, 0.0, 1.0)
	var warmth: float = clampf(col.r * 0.56 + col.g * 0.38 - col.b * 0.24 + 0.36, 0.48, 1.04)
	var mood_gain: float = 1.16 if mood_id in ["night", "sunset", "festival"] else 0.96
	var style_k: float = 0.44 if style == "wood" else (0.58 if shape == "torus" else 1.0)
	var halo_col: Color = _boost_lit_tint(col).lerp(Color("#ffd97a"), 0.24)
	var halo_center: Vector3 = wp
	var back_z: float = wp.z - clampf(eff_depth, 6.0, 20.0) - 2.0

	if not shell_parent.is_empty():
		var p_id: String = str(shell_parent["id"])
		var p_wp: Vector3 = node_world_design_pos(p_id)
		var p_sc: Vector3 = shell_parent["scale"]
		var p_col: Color = shell_parent["init_color"]
		var p_dep: float = float(shell_parent["bound_depth"]) * absf(p_sc.z) * _stage_scale
		halo_center = p_wp
		back_z = p_wp.z - clampf(p_dep, 8.0, 24.0) - 2.2
		halo_col = _boost_lit_tint(p_col.lerp(col, 0.28))

	if has_halo:
		var he: Dictionary = _glow_halos[nid]
		var hmi: MeshInstance3D = he["node"]
		var hmat: StandardMaterial3D = he["mat"]
		if is_instance_valid(hmi) and hmat != null:
			var ph: float = float(he["phase"])
			var breath: float = (1.0 + 0.045 * sin(t * 2.6 + ph)) if motion else 1.0
			var halo_rx: float = 24.0
			var halo_ry: float = 24.0
			if not shell_parent.is_empty():
				var p_sc2: Vector3 = shell_parent["scale"]
				var prx: float = float(shell_parent["bound_rx"]) * absf(p_sc2.x) * _stage_scale
				var pry: float = float(shell_parent["bound_ry"]) * absf(p_sc2.y) * _stage_scale
				halo_rx = clampf(prx * (1.50 + 0.16 * lit_k) * breath, 22.0, 56.0)
				halo_ry = clampf(pry * (1.46 + 0.16 * lit_k) * breath, 22.0, 66.0)
			elif shape == "capsule" and eff_rx > eff_ry * 1.65:
				halo_rx = clampf(eff_rx * 1.28 * breath, 24.0, 72.0)
				halo_ry = clampf(eff_ry * 1.85 * breath, 18.0, 40.0)
			elif shape == "capsule" and eff_ry > eff_rx * 1.65:
				halo_rx = clampf(eff_rx * 1.85 * breath, 18.0, 40.0)
				halo_ry = clampf(eff_ry * 1.28 * breath, 24.0, 72.0)
			else:
				var rad_mul: float = (1.38 if shape == "torus" else 1.54) + 0.34 * lit_k
				halo_rx = clampf(maxf(eff_rx, base_r * 0.72) * rad_mul * breath, 18.0, 64.0)
				halo_ry = clampf(maxf(eff_ry, base_r * 0.72) * rad_mul * breath, 18.0, 68.0)

			var overlap_k: float = 1.0
			if _has_explicit_halo_nearby(nid, halo_center):
				# 同坐标已有显式柔和光晕片（如 lamp_halo）时大幅收敛，杜绝双倍叠曝
				overlap_k = 0.32
				halo_rx *= 0.80
				halo_ry *= 0.80
			elif parent_glowing:
				# 父节点已在发光时抑制子节点叠晕（如发光星体上的叠星），保留主体锐度
				overlap_k = 0.28
				halo_rx *= 0.78
				halo_ry *= 0.78

			var safe_ext: Vector2 = _halo_neighbor_clearance(nid, halo_center, halo_rx, halo_ry, false)
			var safe_z: float = _clamp_halo_behind_z(nid, halo_center, back_z)
			var max_a: float = 0.42 if not shell_parent.is_empty() else (0.54 if shape == "star" else 0.48)
			var halo_a: float = clampf((0.14 + 0.34 * lit_k) * warmth * mood_gain * style_k * overlap_k, 0.0, max_a)
			hmat.albedo_color = Color(halo_col.r, halo_col.g, halo_col.b, halo_a)
			hmi.position = Vector3(halo_center.x, 720.0 - halo_center.y, minf(safe_z, BURST_MAX_Z))
			hmi.scale = Vector3(safe_ext.x * 2.0, safe_ext.y * 2.0, 1.0)
			hmi.visible = halo_a > 0.035

	if has_spill:
		var se: Dictionary = _glow_spills[nid]
		var smi: MeshInstance3D = se["node"]
		var smat: StandardMaterial3D = se["mat"]
		if is_instance_valid(smi) and smat != null:
			var bot_y: float = wp.y + float(rec["bound_bottom"]) * absf(sc.y) * _stage_scale
			var surf: Dictionary = _find_nearby_surface(nid, wp, bot_y)
			if surf.is_empty() or lit_k < 0.20 or parent_glowing:
				smi.visible = false
			else:
				var sy: float = float(surf["y"])
				var sz: float = float(surf["z"])
				var sy_ratio: float = float(surf["scale_y"])
				var spill_rx: float = clampf(base_r * (2.0 + 0.62 * lit_k), 38.0, 114.0)
				var spill_ry: float = clampf(spill_rx * sy_ratio, 14.0, 38.0)
				var spill_c: Color = halo_col.lerp(Color("#ffc862"), 0.45)
				var spill_a: float = clampf((0.11 + 0.22 * lit_k) * warmth * mood_gain * style_k, 0.0, 0.34)
				smat.albedo_color = Color(spill_c.r, spill_c.g, spill_c.b, spill_a)
				smi.position = Vector3(wp.x, 720.0 - sy, sz)
				smi.scale = Vector3(spill_rx * 2.0, spill_ry * 2.0, 1.0)
				smi.visible = spill_a > 0.035


func _sync_all_glow_fx(t: float, motion: bool) -> void:
	if _glow_halos.is_empty() and _glow_spills.is_empty():
		return
	for nid_raw in _glow_halos:
		var nid: String = str(nid_raw)
		if nodes.has(nid):
			_sync_node_glow_fx(nodes[nid], t, motion)


func refresh_node_glow_fx(nid: String) -> void:
	# 供舞台阶段切换即时同步单个节点光晕片显隐，消除首帧、重玩与换步残影
	if not nodes.has(nid):
		return
	if not _glow_halos.has(nid) and not _glow_spills.has(nid):
		return
	var t: float = float(_stage_ref.t) if (_stage_ref != null and is_instance_valid(_stage_ref)) else 0.0
	var g_ref: Variant = _resolve_game_ref()
	var motion: bool = bool(g_ref.state.motion) if (g_ref != null and g_ref.state != null) else false
	_sync_node_glow_fx(nodes[nid], t, motion)


func _tick_glow_fx(t: float, motion: bool) -> void:
	_sync_all_glow_fx(t, motion)


func _emit_shadows(stage) -> void:
	var mood_k: float = 1.18 if mood_id in ["night", "sunset", "festival"] else 1.0
	for nid in nodes_order:
		var rec: Dictionary = nodes[nid]
		if str(rec["parent"]) != "":
			continue
		if not bool(rec["visible"]):
			continue
		if bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"]):
			continue
		var wp: Vector3 = node_world_design_pos(nid)
		var sc: Vector3 = rec["scale"]

		# 1. 地面/台面落地物件：双层暖棕软影（外层柔和环境遮蔽 + 内层紧贴底座接触核心影）
		var want: bool = bool(rec["shadow_flag"]) if bool(rec["has_shadow_flag"]) else bool(rec["shadow_auto"])
		if want:
			var rest_y: float = float(rec["rest_screen_y"])
			var lift: float = maxf(0.0, rest_y - wp.y) + maxf(0.0, float(rec["lift_z"])) * 0.65
			var fade: float = clampf(1.0 - lift / 220.0, 0.28, 1.0)
			var rx: float = clampf(float(rec["bound_rx"]) * absf(sc.x) * _stage_scale * (0.98 + (1.0 - fade) * 0.14), 22.0, 355.0)
			var ry: float = clampf(rx * 0.21, 8.0, 28.0)
			var eff_bot: float = maxf(12.0, float(rec["bound_bottom"]) - float(rec.get("bottom_trim", 0.0)))
			var sy: float = maxf(wp.y, rest_y) + eff_bot * absf(sc.y) * _stage_scale + 5.0
			var cx: float = wp.x + lift * 0.12
			stage.shadows.append([cx, sy + 2.0, rx * 1.18, ry * 1.28, clampf(0.20 * fade * mood_k, 0.0, 0.36)])
			stage.shadows.append([cx, sy, rx * 0.86, ry * 0.66, clampf(0.32 * fade * fade * mood_k, 0.0, 0.44)])
		elif bool(rec["wall_shadow_auto"]):
			# 2. 墙面挂件/窗框/画板：柔和壁面偏移背影，消除墙上物件悬浮感
			var wrx: float = clampf(float(rec["bound_rx"]) * absf(sc.x) * _stage_scale * 1.08, 40.0, 340.0)
			var wry: float = clampf(float(rec["bound_ry"]) * absf(sc.y) * _stage_scale * 1.06, 28.0, 220.0)
			stage.shadows.append([wp.x + 8.0, wp.y + 12.0, wrx, wry, clampf(0.18 * mood_k, 0.0, 0.28)])


func _build_burst_pool(stage) -> void:
	if root_node == null:
		return
	var ball: SphereMesh = _ensure_ball(stage)
	for i in range(BURST_POOL_SIZE):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = ball
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = C_HONEY
		mat.roughness = 0.24
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.emission_enabled = true
		mat.emission = C_CREAM
		mat.emission_energy_multiplier = 0.38
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		root_node.add_child(mi)
		burst_pool.append({
			"node": mi,
			"mat": mat,
			"active": false,
			"style": "star",
			"age": 0.0,
			"dur": 0.7,
			"origin": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"grav": -140.0,
			"base_scale": Vector3.ONE * 10.0,
			"radius": 12.0,
			"spin": 4.0,
			"phase": float(i)
		})


func _burst_mesh(kind: String) -> Mesh:
	if _stage_ref == null:
		return SphereMesh.new()
	var mdict: Dictionary = _stage_ref.toys.meshes
	if kind == "star":
		if not mdict.has("story_burst_star"):
			mdict["story_burst_star"] = _make_star_poly_mesh()
		return mdict["story_burst_star"]
	if kind == "heart":
		if not mdict.has("story_burst_heart"):
			mdict["story_burst_heart"] = _make_heart_poly_mesh()
		return mdict["story_burst_heart"]
	return _ensure_ball(_stage_ref)


func _make_star_poly_mesh() -> ArrayMesh:
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var idx: PackedInt32Array = PackedInt32Array()
	# 双面饱满立体五角星粒子
	pts.append(Vector3(0.0, 0.0, 0.36))
	nrms.append(Vector3(0.0, 0.0, 1.0))
	pts.append(Vector3(0.0, 0.0, -0.36))
	nrms.append(Vector3(0.0, 0.0, -1.0))
	for i in range(10):
		var ang: float = float(i) * PI * 0.2 - PI * 0.5
		var rad: float = 1.0 if i % 2 == 0 else 0.50
		pts.append(Vector3(cos(ang) * rad, -sin(ang) * rad, 0.0))
		nrms.append(Vector3(cos(ang) * 0.42, -sin(ang) * 0.42, 0.90).normalized())
	for i in range(10):
		var a: int = i + 2
		var b: int = ((i + 1) % 10) + 2
		idx.append_array(PackedInt32Array([0, a, b, 1, b, a]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _make_heart_poly_mesh() -> ArrayMesh:
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var idx: PackedInt32Array = PackedInt32Array()
	# 双面饱满立体爱心粒子
	pts.append(Vector3(0.0, 0.0, 0.34))
	nrms.append(Vector3(0.0, 0.0, 1.0))
	pts.append(Vector3(0.0, 0.0, -0.34))
	nrms.append(Vector3(0.0, 0.0, -1.0))
	var segs: int = 20
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		var x: float = (16.0 * pow(sin(a), 3.0)) / 17.0
		var y: float = (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 17.0
		pts.append(Vector3(x, y, 0.0))
		nrms.append(Vector3(x * 0.42, y * 0.42, 0.90).normalized())
	for i in range(segs):
		var a_i: int = i + 2
		var b_i: int = ((i + 1) % segs) + 2
		idx.append_array(PackedInt32Array([0, a_i, b_i, 1, b_i, a_i]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _burst_palette(style: String) -> Array:
	match style:
		"star":
			return [C_HONEY, Color("#ffdf6b"), palette.get("accent", C_HONEY)]
		"spark":
			return [Color("#ffe37d"), C_HONEY, Color("#ffad48")]
		"flower":
			return [C_PINK, C_HONEY, palette.get("primary", C_CORAL), Color("#ffd68a")]
		"heart":
			return [Color("#ff5884"), C_CORAL, Color("#ff7ba3")]
		"bubble":
			return [Color("#a2e2ff"), Color("#d2f2ff"), C_CREAM]
		"drop":
			return [C_SKY, Color("#4db4f0"), Color("#a8e4ff")]
		"leaf":
			return [C_LEAF, Color("#7cd86b"), Color("#4ec48b")]
		"snow":
			return [Color("#e6f4ff"), Color("#cce8ff"), C_SNOW]
		"steam":
			return [C_STEAM, Color("#ffefd4"), Color("#fff8ec")]
	return [C_HONEY, C_CORAL, C_MINT]


func _tick_bursts(dt: float, motion: bool) -> void:
	var has_active: bool = false
	for slot_raw in burst_pool:
		var chk_slot: Dictionary = slot_raw
		if bool(chk_slot["active"]):
			has_active = true
			break
	if not has_active:
		return

	var guards: Dictionary = _compute_burst_guards()
	for slot_raw in burst_pool:
		var slot: Dictionary = slot_raw
		if not bool(slot["active"]):
			continue
		var bnode: MeshInstance3D = slot["node"]
		var bmat: StandardMaterial3D = slot["mat"]
		if not is_instance_valid(bnode):
			slot["active"] = false
			continue
		var age: float = float(slot["age"]) + dt
		var dur: float = maxf(0.05, float(slot["dur"]))
		slot["age"] = age
		if age >= dur:
			slot["active"] = false
			bnode.visible = false
			continue
		var u: float = clampf(age / dur, 0.0, 1.0)
		var origin_3d: Vector3 = slot["origin"]
		var vel: Vector3 = slot["vel"]
		var grav: float = float(slot["grav"])
		var base_sc: Vector3 = slot["base_scale"]
		var style: String = str(slot["style"])
		var phase: float = float(slot["phase"])
		var sc_f: float = (0.7 + 0.5 * u) * (1.0 - smoothstep(0.62, 1.0, u)) if style == "steam" else sin(minf(u * 1.35, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.55, 1.0, u))
		var pos_now: Vector3 = bnode.position
		if motion:
			pos_now = origin_3d + vel * age + Vector3(0.0, 0.5 * grav * age * age, 0.0)
			if style in ["bubble", "leaf", "snow", "steam"]:
				pos_now.x += sin(age * 7.0 + phase) * 9.0
			pos_now.z = clampf(pos_now.z, -24.0, BURST_MAX_Z)
			bnode.rotation.z += float(slot["spin"]) * dt

		# 按当前 layout 与实时控件/角色包围盒检验：触及护区立刻剔除，临近边缘平滑消融
		var cur_r: float = float(slot.get("radius", 12.0)) * maxf(0.35, sc_f)
		var screen_p: Vector2 = Vector2(pos_now.x, 720.0 - pos_now.y)
		var clr: float = _burst_clearance(screen_p, cur_r, guards)
		if clr <= 0.0:
			slot["active"] = false
			bnode.visible = false
			continue
		var edge_fade: float = smoothstep(0.0, 24.0, clr)
		bnode.position = pos_now
		bnode.scale = base_sc * maxf(0.05, sc_f)
		var c: Color = bmat.albedo_color
		var max_a: float = 0.70 if style in ["bubble", "steam"] else 0.96
		bmat.albedo_color = Color(c.r, c.g, c.b, max_a * (1.0 - smoothstep(0.55, 1.0, u)) * edge_fade)


func _tick_effects(dt: float, motion: bool, audio_ref) -> void:
	if active_effects.is_empty():
		return
	var remain: Array = []
	for entry_raw in active_effects:
		var entry: Dictionary = entry_raw
		if bool(entry["done"]):
			continue
		var delay: float = float(entry["delay"])
		if delay > 0.0:
			delay -= dt
			entry["delay"] = delay
			if delay > 0.0:
				remain.append(entry)
				continue
		if not bool(entry["started"]):
			_start_effect(entry, motion, audio_ref)
		var dur: float = maxf(0.001, float(entry["dur"]))
		var el: float = float(entry["elapsed"]) + dt
		entry["elapsed"] = el
		var u: float = 1.0 if (not motion or el >= dur) else clampf(el / dur, 0.0, 1.0)
		_apply_effect_progress(entry, u, motion)
		if u >= 1.0:
			entry["done"] = true
		else:
			remain.append(entry)
	active_effects = remain


func _start_effect(entry: Dictionary, motion: bool, audio_ref) -> void:
	entry["started"] = true
	var op: String = str(entry["op"])
	var spec: Dictionary = entry["spec"]
	var tid: String = str(spec.get("target", ""))

	match op:
		"move":
			if not nodes.has(tid):
				entry["done"] = true
				return
			var rec: Dictionary = nodes[tid]
			var from_p: Vector3 = rec["pos"]
			var to_p: Vector3 = from_p
			if spec.has("to"):
				to_p = _vec3_from(spec["to"], from_p)
			elif spec.has("by"):
				to_p = from_p + _vec3_from(spec["by"], Vector3.ZERO)
			entry["from_pos"] = from_p
			entry["to_pos"] = to_p
			entry["arc"] = clampf(float(spec.get("arc", 0.0)), 0.0, 160.0)
			entry["ease"] = str(spec.get("ease", "out"))
		"rotate":
			if not nodes.has(tid):
				entry["done"] = true
				return
			var rec: Dictionary = nodes[tid]
			var from_r: Vector3 = rec["rot_deg"]
			var to_r: Vector3 = from_r
			if spec.has("to"):
				to_r = _vec3_from(spec["to"], from_r)
			elif spec.has("by"):
				to_r = from_r + _vec3_from(spec["by"], Vector3.ZERO)
			entry["from_rot"] = from_r
			entry["to_rot"] = to_r
			entry["ease"] = str(spec.get("ease", "out"))
		"scale":
			if not nodes.has(tid):
				entry["done"] = true
				return
			var rec: Dictionary = nodes[tid]
			var from_s: Vector3 = rec["scale"]
			var to_s: Vector3 = _scale_from(spec.get("to", [1.0, 1.0, 1.0]), from_s)
			entry["from_scale"] = from_s
			entry["to_scale"] = to_s
			entry["ease"] = str(spec.get("ease", "out"))
		"show":
			if not nodes.has(tid):
				entry["done"] = true
				return
			var rec: Dictionary = nodes[tid]
			rec["visible"] = true
			entry["pop"] = bool(spec.get("pop", false))
			if bool(entry["pop"]) and motion:
				rec["pop_scale"] = 0.12
			else:
				rec["pop_scale"] = 1.0
		"hide":
			if not nodes.has(tid):
				entry["done"] = true
				return
			entry["pop"] = bool(spec.get("pop", false))
			if not bool(entry["pop"]) or not motion:
				var rec: Dictionary = nodes[tid]
				rec["visible"] = false
				rec["pop_scale"] = 1.0
		"swap_tex":
			if nodes.has(tid):
				var rec: Dictionary = nodes[tid]
				rec["tex"] = str(spec.get("tex", rec["tex"]))
				rec["card"] = clampi(int(spec.get("card", rec["card"])), 0, 1199)
				_sync_card_texture(rec)
				if motion:
					trigger_tap_pulse(tid)
			entry["done"] = true
		"anim":
			if nodes.has(tid):
				var rec: Dictionary = nodes[tid]
				var lp: String = str(spec.get("loop", "none"))
				rec["loop"] = lp
				var def_amp: float = 6.0 if lp == "bob" else (8.0 if lp == "sway" else (0.12 if lp == "pulse" else (10.0 if lp == "flutter" else 1.5)))
				rec["loop_amp"] = float(spec.get("amp", def_amp))
				rec["loop_speed"] = clampf(float(spec.get("speed", 2.4)), 0.3, 8.0)
			entry["done"] = true
		"tint":
			if not nodes.has(tid):
				entry["done"] = true
				return
			var rec: Dictionary = nodes[tid]
			var has_col: bool = spec.has("color")
			var has_glw: bool = spec.has("glow")
			var from_c: Color = rec["color"]
			var to_c: Color = resolve_color(spec["color"], from_c) if has_col else from_c
			var from_g: float = float(rec["glow"])
			var to_g: float = clampf(float(spec["glow"]), 0.0, 1.5) if has_glw else from_g
			entry["has_color"] = has_col
			entry["has_glow"] = has_glw
			entry["from_color"] = from_c
			entry["to_color"] = to_c
			entry["from_glow"] = from_g
			entry["to_glow"] = to_g
		"burst":
			var at_pos: Vector3 = Vector3(640.0, 340.0, 20.0)
			if tid != "" and nodes.has(tid):
				at_pos = node_world_design_pos(tid)
			elif spec.has("at"):
				at_pos = _vec3_from(spec["at"], at_pos)
			var bstyle: String = str(spec.get("style", "star"))
			spawn_burst(at_pos, bstyle, motion)
			entry["done"] = true
		"actor":
			var who: String = str(spec.get("target", "both"))
			var pose_name: String = str(spec.get("pose", "cheer"))
			var act_dur: float = 1.05 if pose_name == "cheer" else 0.85
			if who == "left" or who == "both":
				actor_left_pose = pose_name
				actor_left_time = 0.0
				actor_left_dur = act_dur
			if who == "right" or who == "both":
				actor_right_pose = pose_name
				actor_right_time = 0.0
				actor_right_dur = act_dur
			if pose_name == "look":
				actor_look_timer = 1.1
			if spec.has("fx") and audio_ref != null:
				var fx_key: String = str(spec.get("fx", ""))
				if fx_key in ["tap", "snap", "pop", "soft"]:
					audio_ref.fx(fx_key)
			entry["done"] = true


func _apply_effect_progress(entry: Dictionary, u: float, motion: bool) -> void:
	if bool(entry["done"]):
		return
	var op: String = str(entry["op"])
	var spec: Dictionary = entry["spec"]
	var tid: String = str(spec.get("target", ""))
	if not nodes.has(tid):
		return
	var rec: Dictionary = nodes[tid]
	var ease_kind: String = str(entry.get("ease", "out"))
	var e: float = _ease_val(u, ease_kind) if motion else 1.0

	match op:
		"move":
			var from_p: Vector3 = entry["from_pos"]
			var to_p: Vector3 = entry["to_pos"]
			var arc_h: float = float(entry["arc"])
			var cur_p: Vector3 = from_p.lerp(to_p, e)
			if motion and arc_h > 0.1 and u < 1.0:
				# 设计坐标 +Y 向下，向上抛物线拱起即 -Y
				cur_p.y -= sin(PI * u) * arc_h
			rec["pos"] = cur_p
			if u >= 1.0:
				rec["pos"] = to_p
				rec["rest_screen_y"] = node_world_design_pos(tid).y
				if motion and from_p.distance_to(to_p) > 24.0:
					rec["land_timer"] = 0.22
		"rotate":
			var from_r: Vector3 = entry["from_rot"]
			var to_r: Vector3 = entry["to_rot"]
			rec["rot_deg"] = from_r.lerp(to_r, e)
			if u >= 1.0:
				rec["rot_deg"] = to_r
		"scale":
			var from_s: Vector3 = entry["from_scale"]
			var to_s: Vector3 = entry["to_scale"]
			var cur_s: Vector3 = from_s.lerp(to_s, e)
			rec["scale"] = Vector3(clampf(cur_s.x, 0.05, 3.0), clampf(cur_s.y, 0.05, 3.0), clampf(cur_s.z, 0.05, 3.0))
			if u >= 1.0:
				rec["scale"] = to_s
		"show":
			rec["visible"] = true
			if bool(entry["pop"]) and motion and u < 1.0:
				var s_pop: float = lerpf(0.12, 1.0, _ease_val(u, "bounce"))
				rec["pop_scale"] = maxf(0.08, s_pop)
			else:
				rec["pop_scale"] = 1.0
		"hide":
			if bool(entry["pop"]) and motion and u < 1.0:
				var s_h: float = 1.08 if u < 0.25 else lerpf(1.08, 0.06, (u - 0.25) / 0.75)
				rec["pop_scale"] = maxf(0.05, s_h)
			else:
				rec["visible"] = false
				rec["pop_scale"] = 1.0
		"tint":
			var has_col: bool = bool(entry.get("has_color", true))
			var has_glw: bool = bool(entry.get("has_glow", true))
			var from_c: Color = entry["from_color"]
			var to_c: Color = entry["to_color"]
			var from_g: float = float(entry["from_glow"])
			var to_g: float = float(entry["to_glow"])
			var cur_c: Color = from_c.lerp(to_c, u)
			var cur_g: float = lerpf(from_g, to_g, u)
			_apply_tint_subtree(tid, cur_c, has_col, cur_g, has_glw)


func _apply_tint_subtree(nid: String, col: Color, apply_col: bool, glow_e: float, apply_glow: bool) -> void:
	if not nodes.has(nid):
		return
	var rec: Dictionary = nodes[nid]
	if apply_col:
		rec["color"] = col
	if apply_glow:
		rec["glow"] = glow_e
	_sync_node_material(rec)
	if str(rec["shape"]) == "group":
		var kids: Array = rec["children"]
		for cid_raw in kids:
			_apply_tint_subtree(str(cid_raw), col, apply_col, glow_e, apply_glow)


func _ease_val(u: float, kind: String) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	match kind:
		"in_out":
			return smoothstep(0.0, 1.0, x)
		"bounce":
			if x < 0.72:
				var t1: float = x / 0.72
				return (1.0 - pow(1.0 - t1, 3.0)) * 1.07
			var t2: float = (x - 0.72) / 0.28
			return lerpf(1.07, 1.0, smoothstep(0.0, 1.0, t2))
		_:
			return 1.0 - pow(1.0 - x, 3.0)


func _tick_actors(dt: float, motion: bool) -> void:
	if actor_left_pose != "":
		actor_left_time += dt
		if actor_left_time >= actor_left_dur or not motion:
			actor_left_pose = ""
	if actor_right_pose != "":
		actor_right_time += dt
		if actor_right_time >= actor_right_dur or not motion:
			actor_right_pose = ""
	if actor_look_timer > 0.0:
		actor_look_timer = maxf(0.0, actor_look_timer - dt)


func _pose_cast_actors(stage, g, t: float, motion: bool) -> void:
	var dt: float = float(g.frame_time) if float(g.frame_time) > 0.0 else 0.016
	var cue: Dictionary = _actor_stage_cue(g, t, motion)
	var prof: Dictionary = _actor_bg_profile(backdrop_id)
	var aim: Vector2 = cue["aim"]
	var phase: String = str(cue["phase"])
	var step_idx: int = int(cue["step_idx"])

	# 持续同步舞台真实视线焦点，打破全程呆板正视镜头
	g.focus_x = aim.x

	var left_id: String = cast_left if stage.actors.has(cast_left) else "heart"
	var left_h: float = _actor_base_height(left_id)
	var left_actor: Variant = stage.actors[left_id]
	var active_targets: Array = cue["targets"]
	var left_target: Vector2 = _actor_safe_spot(true, left_id, left_h, g, prof, active_targets)
	var left_pos: Vector2 = left_actor.smooth_story_pos(left_target, built_group, dt, motion)
	var left_step_pulse: float = left_actor.tick_story_step(step_idx, dt, motion)
	var left_hop: float = _actor_hop_px(actor_left_pose, actor_left_time, actor_left_dur, phase, left_id, true, t, motion, left_step_pulse, g)
	var left_yaw: float = _actor_facing_yaw(true, left_pos, aim, phase, left_id, t, motion)
	var left_walk: float = clampf(left_pos.distance_to(left_target) / 36.0, 0.0, 0.45) if motion else 0.0

	var left_sh_mark: int = stage.shadows.size()
	stage.cast(left_id, left_pos.x, left_pos.y, left_h, left_yaw, left_walk, false, left_hop)
	_actor_apply_env_lighting(left_actor, left_pos, left_h, true, dt, motion)
	_actor_emit_ground_shadow(stage, left_actor, left_id, left_pos, left_h, left_yaw, float(left_actor.lift), left_hop, prof, left_sh_mark)
	cue["actor_pos"] = left_pos
	cue["actor_h"] = left_h
	cue["dt"] = dt
	cue["step_pulse"] = left_step_pulse
	_apply_actor_pose_detail(left_actor, actor_left_pose, actor_left_time, actor_left_dur, true, t, motion, left_hop, cue)

	if cast_right != "none" and stage.actors.has(cast_right) and cast_right != left_id:
		var right_h: float = _actor_base_height(cast_right)
		var right_actor: Variant = stage.actors[cast_right]
		var right_target: Vector2 = _actor_safe_spot(false, cast_right, right_h, g, prof, active_targets)
		var right_pos: Vector2 = right_actor.smooth_story_pos(right_target, built_group, dt, motion)
		var right_step_pulse: float = right_actor.tick_story_step(step_idx, dt, motion)
		var right_hop: float = _actor_hop_px(actor_right_pose, actor_right_time, actor_right_dur, phase, cast_right, false, t, motion, right_step_pulse, g)
		var right_yaw: float = _actor_facing_yaw(false, right_pos, aim, phase, cast_right, t, motion)
		var right_walk: float = clampf(right_pos.distance_to(right_target) / 36.0, 0.0, 0.45) if motion else 0.0

		var right_sh_mark: int = stage.shadows.size()
		stage.cast(cast_right, right_pos.x, right_pos.y, right_h, right_yaw, right_walk, false, right_hop)
		_actor_apply_env_lighting(right_actor, right_pos, right_h, false, dt, motion)
		_actor_emit_ground_shadow(stage, right_actor, cast_right, right_pos, right_h, right_yaw, float(right_actor.lift), right_hop, prof, right_sh_mark)
		cue["actor_pos"] = right_pos
		cue["actor_h"] = right_h
		cue["dt"] = dt
		cue["step_pulse"] = right_step_pulse
		_apply_actor_pose_detail(right_actor, actor_right_pose, actor_right_time, actor_right_dur, false, t, motion, right_hop, cue)


func _apply_actor_pose_detail(actor, pose_name: String, el: float, dur: float, is_left: bool, t: float, motion: bool, hop_px: float, cue: Dictionary = {}) -> void:
	if actor == null:
		return
	if motion and hop_px > 0.0:
		actor.position.y += hop_px

	var actor_key: String = str(actor.key)
	var is_heart: bool = actor_key == "heart"
	var is_sprout: bool = actor_key == "sprout"
	var near_prefix: String = "Left" if is_left else "Right"
	var far_prefix: String = "Right" if is_left else "Left"
	var near_sd: float = 1.0 if is_left else -1.0
	var far_sd: float = -near_sd

	# 1. 阶段联动：实时二维目光追踪 + 分步指引手势 + 过渡/收尾表演（动静帧均有效）
	if not cue.is_empty():
		var phase: String = str(cue.get("phase", "step"))
		var step_idx: int = int(cue.get("step_idx", 0))
		var aim: Vector2 = cue.get("aim", Vector2(640.0, 340.0))
		var actor_pos: Vector2 = cue.get("actor_pos", Vector2(145.0 if is_left else 1132.0, 588.0))
		var actor_h: float = float(cue.get("actor_h", 224.0 if is_left else 356.0))
		var dt: float = float(cue.get("dt", 0.016))
		var lead_side: int = int(cue.get("lead_side", 0))
		var is_lead: bool = (lead_side == -1 and is_left) or (lead_side == 1 and not is_left)
		var is_guiding: bool = bool(cue.get("is_guiding", false))
		var is_acting: bool = bool(cue.get("is_acting", false))
		var step_pulse: float = float(cue.get("step_pulse", 0.0))

		# 以角色脚底反推眼位与肩位，计算精确水平/垂直目光夹角与目标相对肩高
		var eye_pos: Vector2 = Vector2(actor_pos.x, actor_pos.y - actor_h * (0.83 if is_sprout else 0.72))
		var shoulder_y: float = actor_pos.y - actor_h * (0.71 if is_sprout else 0.56)
		var raw_lx: float = clampf((aim.x - eye_pos.x) / 520.0, -1.0, 1.0)
		var raw_ly: float = clampf((aim.y - eye_pos.y) / 280.0, -1.0, 1.0)
		if phase == "finale":
			# 收尾阶段柔和回望观众并斜看舞台成果，强化庆祝陪伴感
			raw_lx *= 0.42
			raw_ly = clampf(raw_ly * 0.45 - 0.16, -0.55, 0.18)
		var smooth_look: Vector2 = actor.smooth_story_look(raw_lx, raw_ly, dt, motion)
		var lx: float = smooth_look.x
		var ly: float = smooth_look.y
		var aim_y_smooth: float = eye_pos.y + ly * 280.0
		var elev_n: float = clampf((shoulder_y - aim_y_smooth) / 125.0, -1.0, 1.0)
		var elev_u: float = elev_n * 0.5 + 0.5

		var step_sign: float = 1.0 if (step_idx % 2 == 0) else -1.0
		var head_tilt: float = 0.0
		var head_nod: float = 0.0
		var spine_lean: float = 0.0

		if phase == "step":
			var pulse_w: float = sin(step_pulse * PI) if (motion and step_pulse > 0.0) else 0.0
			var idle_wave: float = sin(t * 2.8 + (0.0 if is_left else 1.4)) if motion else 0.0
			var guide_w: float = (0.95 if is_guiding else 0.66) if is_lead else 0.34
			spine_lean = (0.032 if is_lead else 0.014) + (0.020 if is_acting else 0.0) + maxf(0.0, ly) * (0.022 if is_sprout else 0.036)
			head_tilt = (-near_sd * (0.068 if is_lead else 0.044) * step_sign) + (0.032 * idle_wave if motion else 0.0)
			if is_heart:
				# 爱心团子用活泼歪头与轻快点探传递引导热情，避免大角度抬臂拉裂裙摆
				head_tilt += -near_sd * (0.055 * guide_w + 0.045 * pulse_w)
				head_nod = 0.055 * pulse_w + (0.024 * sin(t * 4.2) * guide_w if motion else 0.0)
			else:
				head_nod = 0.042 * pulse_w
				var beckon: float = sin(t * 4.4) * (0.055 if is_guiding else 0.025) if motion else 0.0
				if is_sprout:
					# 按目标相对肩高连续映射抬臂与前臂仰俯角（高窗/顶星上举、中位平指、低位道具斜下指）
					var left_locked_arm: bool = cast_left == "heart"
					var point_w: float = 0.92 if (is_lead or left_locked_arm) else (0.82 if is_guiding else 0.74)
					var arm_lift: float = lerpf(-0.18, 0.64, elev_u) + beckon
					var arm_tgt: Vector3 = Vector3(
						lerpf(-0.18, -0.34, elev_u),
						-near_sd * lerpf(0.18, 0.24, elev_u),
						near_sd * arm_lift
					)
					var fore_tgt: Vector3 = Vector3(
						lerpf(-0.24, -0.46, elev_u),
						-near_sd * 0.22,
						near_sd * (lerpf(-0.08, 0.36, elev_u) + beckon * 0.65)
					)
					var hand_tgt: Vector3 = Vector3(
						-0.04,
						-near_sd * 0.04,
						near_sd * (lerpf(-0.04, 0.14, elev_u) + beckon * 0.70)
					)
					_blend_actor_bone(actor, near_prefix + "Arm", arm_tgt, point_w)
					_blend_actor_bone(actor, near_prefix + "ForeArm", fore_tgt, point_w)
					_blend_actor_bone(actor, near_prefix + "Hand", hand_tgt, point_w)
					if step_idx % 2 == 1:
						actor.pose_add(far_prefix + "ForeArm", -0.14, -far_sd * 0.06, far_sd * 0.04)
				elif is_lead:
					# 左侧非爱心伙伴同样按目标相对肩高区分抬臂高度
					var lift_s: float = lerpf(-0.08, 0.54, elev_u) * guide_w
					actor.pose_add(near_prefix + "Arm", (-0.16 + ly * 0.10) * guide_w, -near_sd * 0.10 * guide_w, near_sd * (lift_s + beckon))
					actor.pose_add(near_prefix + "ForeArm", (-0.22 + ly * 0.08) * guide_w, -near_sd * 0.06 * guide_w, near_sd * (lerpf(-0.04, 0.28, elev_u) * guide_w + beckon * 0.6))
			if is_sprout:
				var prog_smile: float = clampf(0.50 + float(clampi(step_idx, 0, 3)) * 0.06 + (0.10 if is_acting else 0.0) + (0.06 if is_lead else 0.0), 0.50, 0.84)
				var prog_tender: float = clampf(0.34 + float(clampi(step_idx, 0, 3)) * 0.05 + (0.12 if is_lead else 0.0), 0.34, 0.68)
				actor.expression("Smile", prog_smile)
				actor.expression("Tender", prog_tender)
		elif phase == "transition":
			# 单步完成 0.8~1.2 秒开心点头、雀跃与微笑反馈
			var joy_nod: float = sin(t * 9.5 + (0.0 if is_left else 0.9)) * 0.11 if motion else 0.05
			var joy_sway: float = sin(t * 6.2 + (0.0 if is_left else 1.2)) * 0.08 if motion else (-near_sd * 0.06)
			head_nod = joy_nod
			head_tilt = joy_sway
			spine_lean = 0.032
			if is_sprout:
				actor.expression("Smile", 0.86)
				actor.expression("Tender", 0.72)
				var clap_w: float = sin(t * 10.5) * 0.10 if motion else 0.05
				actor.pose_add(near_prefix + "Arm", -0.16, -near_sd * 0.16, near_sd * (0.28 + clap_w))
				actor.pose_add(near_prefix + "ForeArm", -0.26, -near_sd * 0.12, near_sd * (0.20 + clap_w * 0.8))
			elif not is_heart:
				var cheer_w: float = sin(t * 9.0) * 0.10 if motion else 0.04
				actor.pose_add(near_prefix + "Arm", -0.10, -near_sd * 0.08, near_sd * (0.26 + cheer_w))
				actor.pose_add(near_prefix + "ForeArm", -0.18, -near_sd * 0.06, near_sd * (0.22 + cheer_w * 0.7))
		elif phase == "finale":
			# 收尾阶段层次化真欢庆（爱心团子以零穿模俏皮歪头+弹跳+小旋身欢呼）
			var fin_sway: float = sin(t * 4.6 + (0.0 if is_left else 1.5)) if motion else (1.0 if is_left else -1.0)
			if is_heart:
				head_tilt = 0.085 * fin_sway
				head_nod = -0.045 + (0.040 * absf(sin(t * 6.2)) if motion else 0.0)
				spine_lean = 0.025
				if motion:
					var hop_frac: float = clampf((float(actor.lift) + hop_px / maxf(actor_h, 1.0)) * 0.45, 0.0, 0.045)
					actor.apply_story_squash(hop_frac - 0.012)
			elif is_sprout:
				head_tilt = -near_sd * 0.055 + (0.035 * fin_sway if motion else 0.0)
				actor.expression("Smile", 0.92)
				actor.expression("Tender", 0.78)
				# 收尾欢呼时远侧手柔和屈肘上扬，既显欢庆又避免平伸压入右侧柜台
				actor.pose_add(far_prefix + "Arm", -0.10, -far_sd * 0.20, far_sd * 0.26)
				actor.pose_add(far_prefix + "ForeArm", -0.34, -far_sd * 0.14, far_sd * 0.24)
			else:
				head_tilt = 0.065 * fin_sway
				if motion:
					var hop_f2: float = clampf((float(actor.lift) + hop_px / maxf(actor_h, 1.0)) * 0.38, 0.0, 0.038)
					actor.apply_story_squash(hop_f2 - 0.010)

		# 将二维 LookAt 与阶段姿态丝滑叠加在基础呼吸动画之上（高目标适度抬头、低目标克制低头保面照）
		var look_ry_gain: float = 0.23 if is_sprout else 0.21
		var look_rx_delta: float = (ly * 0.32 - 0.035) if (is_sprout and ly < -0.05) else (ly * (0.14 if is_sprout else 0.17))
		actor.pose_add("Spine", spine_lean, lx * 0.095, -near_sd * 0.025 * (1.0 if is_lead else 0.4))
		actor.pose_add("Head", look_rx_delta + head_nod, lx * look_ry_gain, head_tilt)

	# 2. 兼容关卡 JSON 显式触发的 actor 演出指令（nod / wave / cheer / look）
	if not motion or pose_name == "" or dur <= 0.01:
		return
	var u: float = clampf(el / dur, 0.0, 1.0)
	var env: float = sin(u * PI)
	match pose_name:
		"nod":
			actor.pose_add("Head", 0.19 * sin(u * TAU * 2.0) * env, 0.0, 0.0)
		"wave":
			if is_heart:
				# 爱心团子用俏皮歪头与轻快摇身响应 wave 指令，杜绝举臂撕裂裙摆
				actor.pose_add("Head", -0.05 * env, 0.06 * sin(t * 7.2) * env, near_sd * (0.11 * sin(t * 8.4)) * env)
				actor.pose_add("Spine", 0.03 * env, 0.05 * sin(t * 7.2) * env, near_sd * 0.06 * sin(t * 8.4) * env)
			elif is_sprout:
				actor.pose_add(near_prefix + "Arm", -0.22 * env, -near_sd * 0.10 * env, near_sd * (0.58 + 0.14 * sin(t * 11.0)) * env)
				actor.pose_add(near_prefix + "ForeArm", -0.36 * env, -near_sd * 0.12 * env, near_sd * (0.34 + 0.16 * sin(t * 11.0)) * env)
			else:
				actor.pose_add(near_prefix + "Arm", -0.18 * env, -near_sd * 0.10 * env, near_sd * (0.48 + 0.12 * sin(t * 11.0)) * env)
				actor.pose_add(near_prefix + "ForeArm", -0.32 * env, -near_sd * 0.10 * env, near_sd * (0.32 + 0.14 * sin(t * 11.0)) * env)


func _blend_actor_bone(actor, bone: String, target_rot: Vector3, weight: float) -> void:
	if actor == null or not bool(actor.basis_rest.has(bone)):
		return
	var w: float = clampf(weight, 0.0, 1.0)
	var cur_raw: Variant = actor.last_pose.get(bone, Vector3.ZERO)
	var cur: Vector3 = cur_raw if cur_raw is Vector3 else Vector3.ZERO
	var blended: Vector3 = cur.lerp(target_rot, w)
	actor.pose(bone, blended.x, blended.y, blended.z)


func _actor_base_height(actor_id: String) -> float:
	if actor_id == "sprout":
		return 358.0
	if actor_id == "heart":
		return 220.0
	if actor_id == "flower":
		return 224.0
	return 222.0


func _actor_half_width(actor_id: String) -> float:
	if actor_id == "sprout":
		return 64.0
	if actor_id == "heart":
		return 96.0
	if actor_id == "flower":
		return 90.0
	return 72.0


func _actor_stage_cue(g, t: float, motion: bool) -> Dictionary:
	var phase: String = "step"
	var step_idx: int = 0
	var verb: String = ""
	var is_acting: bool = false
	var aim: Vector2 = Vector2(640.0, 340.0)
	var has_aim: bool = false
	var idle_s: float = float(g.idle)
	var active_targets: Array = []

	if _trip_ref != null:
		var st: Variant = _trip_ref.story_stage
		if st != null:
			phase = str(st.current_phase())
			step_idx = int(st.current_step())
			verb = str(st.current_verb())
			is_acting = bool(st.is_gesture_active())
			if phase == "step":
				active_targets = st.valid_targets()
			if is_acting:
				var ptr: Vector2 = g.pointer
				aim = ptr
				has_aim = true
			elif phase == "step":
				if not active_targets.is_empty():
					var t0: Dictionary = active_targets[0]
					var p0: Vector2 = t0["pos"]
					aim = p0
					has_aim = true
					if (verb == "drag" or verb == "slide") and t0.has("to"):
						var p1: Vector2 = t0["to"]
						var scan_u: float = smoothstep(0.0, 1.0, sin(t * 2.1) * 0.5 + 0.5) if motion else 0.28
						if idle_s < 2.6 or idle_s >= 3.2:
							aim = p0.lerp(p1, scan_u * 0.72)
						else:
							aim = p0.lerp(p1, 0.22)
					elif verb == "sweep" and active_targets.size() >= 2:
						var t_last: Dictionary = active_targets[active_targets.size() - 1]
						var p_last: Vector2 = t_last["pos"]
						var sweep_u: float = (sin(t * 1.9) * 0.5 + 0.5) if motion else 0.30
						aim = p0.lerp(p_last, sweep_u * 0.75)

	if not has_aim:
		if phase == "finale":
			aim = Vector2(640.0, 305.0)
		else:
			aim = Vector2(640.0, 340.0)

	var lead_side: int = 0
	if phase == "step":
		if aim.x < 575.0:
			lead_side = -1
		elif aim.x > 705.0:
			lead_side = 1
		else:
			lead_side = 1 if (step_idx % 2 == 0) else -1

	var is_guiding: bool = phase == "step" and (not is_acting) and (idle_s < 2.6 or idle_s >= 3.2)
	return {
		"phase": phase,
		"step_idx": step_idx,
		"verb": verb,
		"aim": aim,
		"targets": active_targets,
		"lead_side": lead_side,
		"is_guiding": is_guiding,
		"is_acting": is_acting,
		"idle_s": idle_s
	}


func _actor_bg_profile(bg_id: String) -> Dictionary:
	# 按背景美术构图标定前景可站立地面安全区（原图归一化坐标，自动经 cover 适配 20:9/16:10/4:3）
	var prof: Dictionary = {
		"floor_v": 0.788,
		"left_v_min": 0.755,
		"right_v_min": 0.755,
		"left_u_pad": 0.075,
		"right_u_max": 0.925,
		"right_edge_pad": 0.0,
		"right_min_x": 1080.0,
		"left_dx": 0.0,
		"right_dx": 0.0,
		"max_y_v": 0.940,
		"shadow_mul": 1.00
	}
	match bg_id:
		"room":
			# 避开左窗帘与右侧抽屉柜左缘（u≈0.793），结合角色半宽留出净空，防止站立与收尾挥手压柜
			prof["floor_v"] = 0.805
			prof["left_v_min"] = 0.788
			prof["right_v_min"] = 0.816
			prof["left_u_pad"] = 0.088
			prof["right_u_max"] = 0.788
			prof["right_edge_pad"] = 1.15
			prof["right_min_x"] = 1024.0
			prof["right_dx"] = -52.0
			prof["shadow_mul"] = 1.08
		"desk":
			# 避开左上花盆、右上笔筒与右下粉色丝带卷
			prof["floor_v"] = 0.742
			prof["left_v_min"] = 0.720
			prof["right_v_min"] = 0.720
			prof["right_u_max"] = 0.830
			prof["right_dx"] = -42.0
			prof["max_y_v"] = 0.795
			prof["shadow_mul"] = 1.06
		"meadow":
			# 避开左下与右下前景大丛蓝绣球花
			prof["floor_v"] = 0.768
			prof["left_u_pad"] = 0.125
			prof["right_u_max"] = 0.865
			prof["left_dx"] = 12.0
			prof["right_dx"] = -20.0
			prof["max_y_v"] = 0.808
		"village":
			prof["floor_v"] = 0.795
			prof["right_v_min"] = 0.785
			prof["right_dx"] = -16.0
			prof["max_y_v"] = 0.855
		"stream":
			prof["floor_v"] = 0.832
			prof["left_v_min"] = 0.818
			prof["right_v_min"] = 0.818
		"land02":
			# 右侧有暖光壁炉与矮柜
			prof["floor_v"] = 0.790
			prof["right_v_min"] = 0.768
			prof["right_dx"] = -14.0
			prof["shadow_mul"] = 1.06
		"land03":
			# 右侧有发光红烤炉
			prof["floor_v"] = 0.796
			prof["right_v_min"] = 0.782
			prof["right_dx"] = -18.0
			prof["shadow_mul"] = 1.08
		"land04":
			# 左侧有玩具积木架与球篮
			prof["floor_v"] = 0.796
			prof["left_v_min"] = 0.774
			prof["left_dx"] = 10.0
			prof["shadow_mul"] = 1.06
		"land07":
			# 月亮山谷（左水晶发光区、右月光湖）
			prof["floor_v"] = 0.792
			prof["left_v_min"] = 0.750
			prof["right_v_min"] = 0.750
			prof["shadow_mul"] = 0.84
		"land11":
			# 春日花市（左溪花坡、右花车）
			prof["floor_v"] = 0.796
			prof["left_v_min"] = 0.772
			prof["right_v_min"] = 0.765
			prof["shadow_mul"] = 1.06
		"land12":
			prof["floor_v"] = 0.790
			prof["shadow_mul"] = 1.06
		"land13":
			# 秋天田野（左石墙菊花丛、右花丛，需前移内收立于石板路）
			prof["floor_v"] = 0.816
			prof["left_v_min"] = 0.805
			prof["right_v_min"] = 0.796
			prof["left_u_pad"] = 0.135
			prof["right_u_max"] = 0.860
			prof["left_dx"] = 22.0
			prof["right_dx"] = -24.0
			prof["shadow_mul"] = 1.04
		"land14":
			# 冬雪小镇（四角雪堆，稳立中央暖石板）
			prof["floor_v"] = 0.776
			prof["left_u_pad"] = 0.125
			prof["right_u_max"] = 0.865
			prof["left_dx"] = 18.0
			prof["right_dx"] = -22.0
			prof["max_y_v"] = 0.812
			prof["shadow_mul"] = 0.92
		"land15", "land21":
			prof["floor_v"] = 0.792
			prof["shadow_mul"] = 1.06
		"land16":
			# 音乐剧场（左石阶竖琴草坪边界、右贝壳花丛）
			prof["floor_v"] = 0.812
			prof["left_v_min"] = 0.800
			prof["right_v_min"] = 0.775
			prof["left_u_pad"] = 0.132
			prof["left_dx"] = 20.0
			prof["right_dx"] = -16.0
			prof["shadow_mul"] = 1.05
		"land18":
			# 朋友乐园（左溪水绣球花、右野餐篮）
			prof["floor_v"] = 0.806
			prof["left_v_min"] = 0.788
			prof["right_v_min"] = 0.782
			prof["left_u_pad"] = 0.120
			prof["right_u_max"] = 0.865
			prof["left_dx"] = 12.0
			prof["right_dx"] = -20.0
		"land19":
			prof["floor_v"] = 0.796
			prof["left_v_min"] = 0.764
			prof["right_v_min"] = 0.764
			prof["shadow_mul"] = 1.04
		"land26":
			prof["floor_v"] = 0.796
			prof["shadow_mul"] = 0.86
		"land29":
			# 星光舞台（避开左侧三根暖黄发光灯柱与地面光斑）
			prof["floor_v"] = 0.808
			prof["left_v_min"] = 0.796
			prof["right_v_min"] = 0.785
			prof["left_u_pad"] = 0.085
			prof["left_dx"] = -6.0
			prof["shadow_mul"] = 1.04
		"land30":
			# 心愿远航木栈道
			prof["floor_v"] = 0.792
			prof["left_v_min"] = 0.766
			prof["right_v_min"] = 0.766
			prof["shadow_mul"] = 1.06
	return prof


func _actor_safe_spot(is_left: bool, actor_id: String, height: float, g, prof: Dictionary, active_targets: Array = []) -> Vector2:
	var safe_rect: Rect2 = g.layout.safe
	var cover_rect: Rect2 = g.layout.cover
	var foot_shift: float = float(g.layout.foot_shift)
	var top_y: float = float(g.layout.top_y)
	var half_w: float = _actor_half_width(actor_id)
	if _stage_ref!=null and _stage_ref.actors.has(actor_id):
		# 原有位置按角色槽位预留。宽裙、翅膀和长耳额外按实际网格宽度让位。
		half_w=maxf(half_w,height*float(_stage_ref.actors[actor_id].silhouette))

	# 1. 将背景归一化前景地面线映射到当前屏幕比例（16:9 / 20:9 / 16:10 / 4:3）
	var floor_y: float = cover_rect.position.y + cover_rect.size.y * float(prof["floor_v"])
	var obs_v: float = float(prof["left_v_min"]) if is_left else float(prof["right_v_min"])
	var obs_y: float = cover_rect.position.y + cover_rect.size.y * obs_v
	var max_bg_y: float = cover_rect.position.y + cover_rect.size.y * float(prof["max_y_v"])

	# 右侧高个角色稍前半步营造自然前后纵深
	var y_pref: float = maxf(floor_y, obs_y) + (0.0 if is_left else (8.0 if actor_id == "sprout" else 4.0))
	var min_y: float = maxf(top_y + height + 46.0, 500.0)
	var max_y: float = minf(safe_rect.end.y - 34.0, 628.0 + foot_shift)
	if max_bg_y > min_y + 18.0:
		max_y = minf(max_y, max_bg_y)
	if max_y < min_y:
		max_y = min_y
	var y: float = clampf(y_pref, min_y, max_y)

	# 2. 计算兼容刘海与宽/方屏的水平安全范围
	var wide_extra: float = clampf((safe_rect.size.x - 1280.0) * 0.24, 0.0, 56.0)
	var min_x: float = clampf(safe_rect.position.x + half_w + 10.0, 62.0, 156.0)
	var max_x: float = clampf(safe_rect.end.x - half_w - 10.0, 1124.0, 1218.0)
	var x: float = (134.0 - wide_extra + float(prof["left_dx"])) if is_left else (1136.0 + wide_extra + float(prof["right_dx"]))

	# 避开背景左右边缘家具/窗帘/花坛（限制不侵入中央交互区）
	if is_left:
		var bg_left_x: float = cover_rect.position.x + cover_rect.size.x * float(prof["left_u_pad"])
		x = maxf(x, bg_left_x + half_w * 0.20)
		x = clampf(x, min_x, 184.0)
	else:
		var bg_right_x: float = cover_rect.position.x + cover_rect.size.x * float(prof["right_u_max"]) - half_w * float(prof.get("right_edge_pad", 0.0))
		x = minf(x, bg_right_x)
		var right_min_x: float = float(prof.get("right_min_x", 1080.0))
		x = clampf(x, right_min_x, max_x)

	# 3. 动态避让本关可见前景 3D 舞台道具、发光区与当前交互目标
	return _actor_avoid_stage_props(Vector2(x, y), is_left, half_w, height, min_x, max_x, min_y, max_y, active_targets)


func _actor_avoid_stage_props(base_pos: Vector2, is_left: bool, half_w: float, height: float, min_x: float, max_x: float, min_y: float, max_y: float, active_targets: Array = []) -> Vector2:
	var x: float = base_pos.x
	var y: float = base_pos.y
	var pad: float = 16.0
	var pushed_depth: bool = false

	for nid: String in nodes_order:
		var rec: Dictionary = nodes[nid]
		var shape: String = str(rec["shape"])
		if shape == "group":
			continue
		if not is_node_visible(nid):
			continue
		# 跳过正在被手势拖起的节点，避免玩家拖动时角色随之抖动
		if float(rec["lift_z"]) > 1.0:
			continue
		var wp: Vector3 = node_world_design_pos(nid)
		var sc: Vector3 = rec["scale"]
		var rx: float = float(rec["bound_rx"]) * absf(sc.x)
		var ry: float = float(rec["bound_ry"]) * absf(sc.y)
		var bot: float = float(rec["bound_bottom"]) * absf(sc.y)
		var mat_name: String = str(rec["mat"])
		var vert_overlap: bool = (wp.y + bot >= y - height * 0.90) and (wp.y - ry <= y + 16.0)

		# 居中宽桌台按实际左右边界拦阻角色内收，同时忽略超大背景板（rx > 360）与底槽
		if rx > 210.0 and absf(wp.x - 640.0) < 180.0:
			if rx <= 360.0 and vert_overlap and mat_name != "slot" and not bool(rec["is_beam"]) and not bool(rec["is_halo_orb"]) and not bool(rec["is_light_pool"]):
				if is_left and (wp.x - rx) > 220.0:
					var slab_left_x: float = wp.x - rx - half_w * 0.78 - 12.0
					if x > slab_left_x:
						x = slab_left_x
				elif (not is_left) and (wp.x + rx) < 1060.0:
					var slab_right_x: float = wp.x + rx + half_w * 0.78 + 12.0
					if x < slab_right_x:
						x = slab_right_x
			continue

		if not vert_overlap:
			continue

		# 优先避离发光区域，杜绝人物浮在发光面上
		if mat_name == "glow":
			var glow_reach: float = rx + half_w * 0.72
			if absf(x - wp.x) < glow_reach and (wp.y + bot >= y - height * 0.52):
				if is_left:
					x = minf(x, wp.x - glow_reach - 8.0)
				else:
					x = maxf(x, wp.x + glow_reach + 8.0)
				if absf(clampf(x, min_x, max_x) - wp.x) < glow_reach * 0.85:
					y = maxf(y, wp.y + bot + 18.0)
				continue

		# 避让左右侧近边前景道具（柱子、木凳、灯塔、收尾卡等）
		if is_left and wp.x < 460.0:
			var prop_left: float = wp.x - rx
			var want_x: float = prop_left - half_w - pad
			if x > want_x:
				x = want_x
				if x < min_x + 4.0:
					pushed_depth = true
		elif (not is_left) and wp.x > 820.0:
			var prop_right: float = wp.x + rx
			var want_rx: float = prop_right + half_w + pad
			if x < want_rx:
				x = want_rx
				if x > max_x - 4.0:
					pushed_depth = true

	# 避让当前步骤有效交互目标及推拉终点，严防角色穿入玩法热区（复用 cue 缓存，零额外分配）
	for t_raw in active_targets:
		if not (t_raw is Dictionary):
			continue
		var td: Dictionary = t_raw
		var hit_r: float = clampf(float(td.get("hit_r", 76.0)) * 0.65, 36.0, 56.0)
		var pos_raw: Variant = td.get("pos", null)
		if pos_raw is Vector2:
			var tp0: Vector2 = pos_raw
			if tp0.y >= y - height * 0.92 and tp0.y <= y + 24.0:
				if is_left and tp0.x < 460.0:
					x = minf(x, tp0.x - hit_r - half_w)
				elif (not is_left) and tp0.x > 820.0:
					x = maxf(x, tp0.x + hit_r + half_w)
		var to_raw: Variant = td.get("to", null)
		if to_raw is Vector2:
			var tp1: Vector2 = to_raw
			if tp1.y >= y - height * 0.92 and tp1.y <= y + 24.0:
				if is_left and tp1.x < 460.0:
					x = minf(x, tp1.x - hit_r - half_w)
				elif (not is_left) and tp1.x > 820.0:
					x = maxf(x, tp1.x + hit_r + half_w)

	x = clampf(x, min_x, max_x)
	if pushed_depth:
		y = minf(max_y, y + 12.0)
	y = clampf(y, min_y, max_y)
	return Vector2(x, y)


func _actor_facing_yaw(is_left: bool, pos: Vector2, aim: Vector2, phase: String, actor_id: String, t: float, motion: bool) -> float:
	var base_yaw: float = 0.28 if is_left else -0.28
	var dx_n: float = clampf((aim.x - pos.x) / 680.0, -1.0, 1.0)
	var yaw: float = base_yaw + dx_n * 0.14
	if phase == "finale":
		# 收尾阶段转向观众与同伴欢呼呼应，爱心团子叠加轻快小旋身
		yaw = 0.20 if is_left else -0.20
		if motion and actor_id == "heart":
			yaw += sin(t * 4.2) * 0.085
	elif phase == "transition":
		yaw = (0.24 if is_left else -0.24) + dx_n * 0.08
	return clampf(yaw, -0.44, 0.44)


func _actor_hop_px(pose_name: String, el: float, dur: float, phase: String, actor_id: String, is_left: bool, t: float, motion: bool, step_pulse: float, g) -> float:
	if not motion:
		return 0.0
	var hop: float = 0.0
	if pose_name == "cheer" and dur > 0.01:
		var u: float = clampf(el / dur, 0.0, 1.0)
		var h_amp: float = 18.0 if actor_id == "sprout" else 16.0
		hop = maxf(hop, maxf(0.0, sin(u * PI * 2.0) * h_amp))
		g.cheer = maxf(float(g.cheer), 0.25)
	if phase == "transition":
		# 当 actor.act 自带的 cheer 弹跳衰减后平滑衔接过渡小跳，避免异频双跳悬空
		var cheer_tail: float = clampf(1.0 - float(g.cheer) * 1.8, 0.0, 1.0)
		if cheer_tail > 0.02:
			var ph: float = 0.0 if is_left else 0.75
			var trans_amp: float = (12.0 if actor_id == "heart" else (8.0 if actor_id == "sprout" else 10.0)) * cheer_tail
			hop = maxf(hop, maxf(0.0, sin(t * 6.2 + ph)) * trans_amp)
	elif phase == "step" and step_pulse > 0.35 and actor_id != "sprout":
		var sp_u: float = clampf((step_pulse - 0.35) / 0.65, 0.0, 1.0)
		hop = maxf(hop, sin(sp_u * PI) * 6.5)
	return hop


func _actor_key_light_x() -> float:
	# 与全局主方向光、室内窗光、夜空月光及海边左侧落日统一主光水平来向（-1.0 表示左侧/左上来光）
	return -1.0


func _actor_env_fill_light(is_left: bool, is_sprout: bool) -> Dictionary:
	# 补充与场景主光同向、同色温的环境融光与柔面照，改善右侧角色面部偏暗并统一夜景/海边受光方向
	var key_x: float = _actor_key_light_x()
	var dir_v: Vector3 = Vector3(key_x * 0.50, -0.10, 0.86).normalized() if (not is_left) else Vector3(key_x * 0.48, 0.12, 0.87).normalized()
	var col_v: Color = Color("#ffe5c4")
	var energy_v: float = 0.15 if is_sprout else (0.08 if not is_left else 0.03)
	match mood_id:
		"night":
			# 夜景柔和冷月面照与舞台回光，搭配角色内置暖正面补光提亮右角色面庞且保留暗侧夜色
			col_v = Color("#d8e4ff") if not is_left else Color("#b8d4ff")
			energy_v = 0.16 if is_sprout else (0.10 if not is_left else 0.05)
		"sunset":
			# 海边/黄昏左侧暖金夕阳方向光，使右角色受光面与海面日落、灯塔朝向一致
			dir_v = Vector3(key_x * 0.56, -0.08, 0.82).normalized() if (not is_left) else Vector3(key_x * 0.44, 0.06, 0.90).normalized()
			col_v = Color("#ffb878") if not is_left else Color("#ffb472")
			energy_v = 0.22 if is_sprout else (0.14 if not is_left else 0.08)
		"festival":
			col_v = Color("#ffc888") if not is_left else Color("#ffc482")
			energy_v = 0.16 if is_sprout else (0.10 if not is_left else 0.05)
		"warm":
			col_v = Color("#ffdfb8") if not is_left else Color("#ffe2be")
			energy_v = 0.14 if is_sprout else (0.08 if not is_left else 0.04)
		"cool":
			col_v = Color("#d8ecff")
			energy_v = 0.14 if is_sprout else (0.08 if not is_left else 0.04)
	if backdrop_id == "land30" and mood_id == "sunset" and not is_left:
		col_v = Color("#ffba78")
		energy_v = maxf(energy_v, 0.23 if is_sprout else 0.15)
	return {"dir": dir_v, "color": col_v, "energy": energy_v}


func _actor_apply_env_lighting(actor, actor_pos: Vector2, actor_h: float, is_left: bool, dt: float, motion: bool) -> void:
	if actor == null:
		return
	var is_sprout: bool = str(actor.key) == "sprout"
	var prop_light: Dictionary = _actor_sample_prop_side_light(actor_pos, actor_h, is_left)
	var env_light: Dictionary = _actor_env_fill_light(is_left, is_sprout)
	var prop_dir: Vector3 = prop_light["dir"]
	var prop_col: Color = prop_light["color"]
	var prop_e: float = float(prop_light["energy"])
	var env_dir: Vector3 = env_light["dir"]
	var env_col: Color = env_light["color"]
	var env_e: float = float(env_light["energy"])

	var side_dir: Vector3 = env_dir
	var side_col: Color = env_col
	var side_energy: float = env_e
	if prop_e > 0.002:
		var w_prop: float = prop_e * 1.45
		var w_env: float = env_e
		var w_tot: float = w_prop + w_env
		if w_tot > 0.001:
			var mix_dir: Vector3 = prop_dir * (w_prop / w_tot) + env_dir * (w_env / w_tot)
			side_dir = mix_dir.normalized() if mix_dir.length_squared() > 0.0001 else prop_dir
			side_col = env_col.lerp(prop_col, w_prop / w_tot)
		side_energy = clampf(maxf(prop_e, env_e) + minf(prop_e, env_e) * 0.52, 0.0, 0.34)

	# 夜景/灯会月光轮廓光统一对齐场景主光来向，避免左右伙伴月光互逆或与地面影反向
	var key_x: float = _actor_key_light_x()
	var stage_side: float = key_x * 0.85 if mood_id in ["night", "festival"] else (1.0 if is_left else -1.0)
	actor.apply_story_lighting(mood_id, side_dir, side_col, side_energy, dt, motion, root_node, stage_side)


func _actor_sample_prop_side_light(actor_pos: Vector2, actor_h: float, is_left: bool) -> Dictionary:
	var fallback_dir: Vector3 = Vector3(0.85 if is_left else -0.85, 0.16, 0.48).normalized()
	var fallback_col: Color = Color("#ffc46e")
	var mood_side_mul: float = 0.22
	match mood_id:
		"night":
			mood_side_mul = 1.00
		"festival":
			mood_side_mul = 0.80
		"sunset":
			mood_side_mul = 0.68
		"cool":
			mood_side_mul = 0.42
		"warm":
			mood_side_mul = 0.28

	var center: Vector2 = Vector2(actor_pos.x, actor_pos.y - actor_h * 0.50)
	var actor_z: float = 160.0 + maxf(0.0, actor_pos.y - 550.0) * 0.3
	var dir_acc: Vector3 = Vector3.ZERO
	var col_r: float = 0.0
	var col_g: float = 0.0
	var col_b: float = 0.0
	var w_sum: float = 0.0
	var reach: float = 540.0

	for nid: String in nodes_order:
		var rec: Dictionary = nodes[nid]
		var shape: String = str(rec["shape"])
		if shape == "group" or shape == "card" or bool(rec["is_beam"]):
			continue
		if not is_node_visible(nid):
			continue
		var glow_v: float = float(rec["glow"])
		var init_g: float = float(rec["init_glow"])
		var mat_name: String = str(rec["mat"])
		var init_vis: bool = bool(rec["init_visible"])
		# 仅在发光道具处于点亮状态（被互动调亮、新出现发光体或常亮灯具）时贡献邻近侧光
		var lit_up: bool = glow_v >= 0.36 and glow_v > init_g + 0.12
		var newly_lit: bool = (not init_vis) and (mat_name == "glow" or glow_v >= 0.45)
		var steady_lamp: bool = mat_name == "glow" and glow_v >= 0.52
		if not (lit_up or newly_lit or steady_lamp):
			continue

		var wp: Vector3 = node_world_design_pos(nid)
		var dist: float = center.distance_to(Vector2(wp.x, wp.y))
		if dist >= reach:
			continue
		var att: float = pow(clampf(1.0 - dist / reach, 0.0, 1.0), 1.35)
		var g_k: float = clampf((glow_v - 0.30) / 0.65, 0.30, 1.15)
		# 互动新点亮的道具给完整侧光权重，开局常亮装饰灯具给轻权重以凸显点亮因果
		var act_mul: float = 1.0 if (lit_up or newly_lit) else 0.45
		var w: float = att * g_k * act_mul
		if w <= 0.002:
			continue

		var dz: float = clampf(wp.z - actor_z, -140.0, 60.0) * 0.25 + 68.0
		var d3: Vector3 = Vector3(wp.x - center.x, -(wp.y - center.y), dz).normalized()
		var raw_c: Color = rec["color"]
		var light_c: Color = raw_c.lerp(fallback_col, 0.54)
		var lc_v: float = maxf(light_c.v, 0.90)
		light_c = Color.from_hsv(light_c.h, clampf(light_c.s, 0.24, 0.72), lc_v, 1.0)
		dir_acc += d3 * w
		col_r += light_c.r * w
		col_g += light_c.g * w
		col_b += light_c.b * w
		w_sum += w

	if w_sum <= 0.001:
		return {"dir": fallback_dir, "color": fallback_col, "energy": 0.0}

	var dir_out: Vector3 = dir_acc.normalized() if dir_acc.length_squared() > 0.0001 else fallback_dir
	var col_out: Color = Color(col_r / w_sum, col_g / w_sum, col_b / w_sum, 1.0)
	var energy_out: float = (1.0 - exp(-w_sum * 1.15)) * 0.30 * mood_side_mul
	return {"dir": dir_out, "color": col_out, "energy": energy_out}


func _actor_shadow_theme(mood: String) -> Dictionary:
	var sh_col: Color = Color("#342014")
	var alpha_mul: float = 1.04
	var dir_x_mul: float = 0.96
	var spread_mul: float = 1.00
	match mood:
		"night":
			# 深靛夜影增强深蓝石板地面的脚底接触反差
			sh_col = Color("#050a1e")
			alpha_mul = 1.28
			dir_x_mul = 0.88
			spread_mul = 1.06
		"cool":
			sh_col = Color("#162b46")
			alpha_mul = 1.08
			dir_x_mul = 0.96
			spread_mul = 1.00
		"sunset":
			# 深暖棕红暮影避免在橙木栈道溶底，收束偏距贴紧双脚
			sh_col = Color("#36141a")
			alpha_mul = 1.22
			dir_x_mul = 1.06
			spread_mul = 1.06
		"festival":
			sh_col = Color("#281022")
			alpha_mul = 1.20
			dir_x_mul = 0.96
			spread_mul = 1.04
		"warm":
			sh_col = Color("#3a1e10")
			alpha_mul = 1.08
			dir_x_mul = 0.98
			spread_mul = 1.00
	if backdrop_id == "stream":
		sh_col = sh_col.lerp(Color("#0e2e32"), 0.36)
	return {
		"color": sh_col,
		"alpha_mul": alpha_mul,
		"dir_x_mul": dir_x_mul,
		"spread_mul": spread_mul
	}


func _actor_emit_ground_shadow(stage, actor, actor_id: String, pos: Vector2, h: float, yaw: float, actor_lift: float, hop_px: float, prof: Dictionary, stage_shadow_mark: int = -1) -> void:
	# 角色接地软影与关卡环境色温、主光方向同步（优先走挂于 root_node 的 3D 软影并剥离固定棕色 2D 影，缺宿图时自动回退）。
	var stheme: Dictionary = _actor_shadow_theme(mood_id)
	var sh_col: Color = stheme["color"]
	var tone_mul: float = float(prof["shadow_mul"]) * float(stheme["alpha_mul"])
	var dir_x_mul: float = float(stheme["dir_x_mul"])
	var spread_mul: float = float(stheme["spread_mul"])
	var shadow_sign: float = -_actor_key_light_x()
	var is_sprout: bool = actor_id == "sprout"
	var air: float = clampf(actor_lift + hop_px / maxf(h, 1.0), 0.0, 0.38)
	var grounding: float = clampf(1.0 - air * 2.2, 0.26, 1.0)
	var contact: float = grounding * grounding
	var spread: float = (1.0 + air * 0.26) * spread_mul
	var tight: float = 1.0 - air * 0.28

	# 1. 顺应场景统一主光方向的外层柔和扩散影
	var dir_ox: float = shadow_sign * h * (0.036 + air * 0.12) * dir_x_mul
	var dir_oy: float = h * (0.011 + air * 0.042)
	var wide_rx: float = h * (0.245 if is_sprout else 0.285) * spread
	var wide_ry: float = h * 0.056 * spread
	var wide_a: float = clampf((0.46 if is_sprout else 0.39) * grounding * tone_mul, 0.06, 0.64)

	# 2. 紧贴脚下的中层落地锚影（加强右角色脚底锚定，消除夜景与木板飘浮感）
	var mid_rx: float = h * (0.162 if is_sprout else 0.175) * tight
	var mid_ry: float = h * (0.038 if is_sprout else 0.035) * tight
	var mid_a: float = clampf((0.44 if is_sprout else 0.35) * grounding * tone_mul, 0.05, 0.62)

	# 3. 双足鞋底硬接触芯影（紧贴双脚鞋底，离地跳跃时随 contact 迅速淡出）
	var foot_span: float = h * (0.052 if is_sprout else 0.088) * cos(yaw)
	var foot_dy: float = h * (0.008 if is_sprout else 0.014) * sin(yaw)
	var foot_rx: float = h * (0.056 if is_sprout else 0.064) * tight
	var foot_ry: float = h * (0.021 if is_sprout else 0.020) * tight
	var foot_base: float = 0.54 if is_sprout else (0.45 if actor_id == "heart" else 0.43)
	var foot_a: float = clampf(foot_base * contact * tone_mul, 0.03, 0.72)
	var foot_y_off: float = 2.2 if is_sprout else 1.5

	var layers: Array = [
		[pos.x + dir_ox, pos.y + dir_oy, wide_rx, wide_ry, wide_a],
		[pos.x + shadow_sign * h * 0.010, pos.y + h * 0.007, mid_rx, mid_ry, mid_a],
		[pos.x - foot_span + shadow_sign * h * 0.005, pos.y + foot_dy + foot_y_off, foot_rx, foot_ry, foot_a],
		[pos.x + foot_span + shadow_sign * h * 0.005, pos.y - foot_dy + foot_y_off, foot_rx, foot_ry, foot_a]
	]

	if root_node != null and is_instance_valid(root_node) and stage.shadow_tex != null and actor != null:
		if stage_shadow_mark >= 0 and stage.shadows.size() > stage_shadow_mark:
			stage.shadows.resize(stage_shadow_mark)
		var depth_z: float = 160.0 + maxf(0.0, pos.y - 550.0) * 0.3 - 34.0
		actor.sync_story_ground_shadow(root_node, stage.shadow_tex, _ensure_unit_quad(stage), sh_col, layers, depth_z)
		return

	# 兜底回退：若无 3D 舞台根节点，仍通过 2D shadows 保持角色稳妥落地
	for entry_raw in layers:
		var e: Array = entry_raw
		stage.shadows.append([float(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]) * 0.55, true])


func _vec3_from(raw: Variant, fallback: Vector3) -> Vector3:
	if raw is Vector3:
		return raw
	if raw is Array:
		var a: Array = raw
		if a.size() >= 3:
			return Vector3(float(a[0]), float(a[1]), float(a[2]))
		if a.size() == 2:
			return Vector3(float(a[0]), float(a[1]), fallback.z)
	return fallback


func _scale_from(raw: Variant, fallback: Vector3) -> Vector3:
	if raw is Vector3:
		return raw
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT]:
		var u: float = clampf(float(raw), 0.05, 3.0)
		return Vector3(u, u, u)
	if raw is Array:
		var a: Array = raw
		if a.size() >= 3:
			return Vector3(clampf(float(a[0]), 0.05, 3.0), clampf(float(a[1]), 0.05, 3.0), clampf(float(a[2]), 0.05, 3.0))
		if a.size() == 1:
			var u1: float = clampf(float(a[0]), 0.05, 3.0)
			return Vector3(u1, u1, u1)
	return fallback


func _sz_at(sz: Array, idx: int, fallback: float) -> float:
	if idx >= 0 and idx < sz.size():
		return float(sz[idx])
	return fallback
