extends RefCounted
## 故事舞台主控引擎：负责 JSON 解析、4 步因果推进、5 种互动及少儿宽松点选替代、
## 离线语音/音效编排、低动态兼容与只读 QA 查询接口（不提供任何跳关/自动过关捷径）。

const StoryScene = preload("res://src/story_scene.gd")
const StoryFaces = preload("res://src/story_faces.gd")
const StoryHud = preload("res://src/story_hud.gd")

# 关卡契约白名单（与 关卡契约.md / 检查关卡.py 一致，用于解析入口校验与运行期受控解析）
const ALLOWED_TOP_KEYS: Array = [
	"schema", "area", "group", "title", "letters", "backdrop",
	"mood", "cast", "palette", "stage", "steps", "finale", "summary"
]
const REQUIRED_TOP_KEYS: Array = [
	"schema", "area", "group", "title", "letters", "backdrop",
	"mood", "cast", "palette", "stage", "steps", "finale"
]
const ALLOWED_NAMED_BACKDROPS: Array = [
	"room", "desk", "stream", "meadow", "village", "map"
]
const ALLOWED_MOODS: Array = [
	"sunny", "warm", "night", "cool", "sunset", "festival"
]
const ALLOWED_CAST_LEFT: Array = ["heart", "flower", "puff"]
const ALLOWED_CAST_RIGHT: Array = ["sprout", "heart", "flower", "puff", "none"]
const ALLOWED_PALETTE_KEYS: Array = ["primary", "secondary", "accent", "ground", "sky"]
const REQUIRED_PALETTE_KEYS: Array = ["primary", "secondary", "accent"]
const ALLOWED_NODE_KEYS: Array = [
	"id", "shape", "parent", "pos", "size", "rot", "scale",
	"bevel", "face", "mat", "color", "tex", "card", "visible", "shadow"
]
const ALLOWED_SHAPES: Array = [
	"group", "box", "oval", "cyl", "cone", "capsule", "torus", "heart", "star", "card"
]
const ALLOWED_MATS: Array = [
	"gummy", "wood", "biscuit", "gold", "frost", "leaf", "glow", "slot"
]
const ALLOWED_CARD_MATS: Array = ["biscuit", "glow"]
const ALLOWED_CARD_TEX: Array = ["icon", "illus"]
const ALLOWED_STEP_KEYS: Array = [
	"card", "char", "voice", "cue", "verb", "goal", "effects", "each_effects"
]
const ALLOWED_VOICE_FIELDS: Array = ["intro", "hint", "done"]
const ALLOWED_VERBS: Array = ["tap", "drag", "slide", "sweep", "dial"]
const ALLOWED_SLIDE_AXES: Array = ["right", "left", "up", "down"]
const ALLOWED_SWEEP_MARKS: Array = ["glow", "hide", "pop", "tint"]
const ALLOWED_DIAL_AXES: Array = ["z", "y"]
const ALLOWED_FOLLOW_PROPS: Array = ["move", "rotate", "scale", "glow"]
const ALLOWED_OPS: Array = [
	"move", "rotate", "scale", "show", "hide", "swap_tex", "anim", "tint", "burst", "actor"
]
const ALLOWED_LOOPS: Array = ["bob", "spin", "sway", "pulse", "flutter", "none"]
const ALLOWED_BURST_STYLES: Array = [
	"star", "spark", "flower", "heart", "bubble", "drop", "leaf", "snow", "steam"
]
const ALLOWED_ACTOR_TARGETS: Array = ["left", "right", "both"]
const ALLOWED_ACTOR_POSES: Array = ["cheer", "wave", "nod", "look"]
const ALLOWED_FX_KEYS: Array = ["tap", "snap", "pop", "soft"]
const ALLOWED_VOICE_ABSTRACT: Array = ["word", "line", "word_line", "char_word"]
const ALLOWED_VOICE_GLOBALS: Array = [
	"far_win", "far_help", "far_again", "far_send",
	"far_stamp0", "far_stamp1", "far_stamp2", "far_stamp3",
	"great", "yes", "open", "pinned", "bridge", "mouth",
	"num0", "num1", "num2", "hello", "welcome", "wish", "complete"
]
const ALLOWED_FINALE_KEYS: Array = ["voice", "effects", "next_action"]
const ALLOWED_NEXT_ACTIONS: Array = ["learn_next"]

var scene = StoryScene.new()
var hud = StoryHud.new()
var trip = null
var g = null

var level_data: Dictionary = {}
var steps: Array = []
var finale_data: Dictionary = {}
var group_id: int = -1
var area_id: int = 0
var level_title: String = ""
var level_letters: String = ""

var phase: String = "idle" # "idle" | "step" | "transition" | "finale"
var step_idx: int = -1
var transition_left: float = 0.0
var down_pos: Vector2 = Vector2.ZERO
var last_pos: Vector2 = Vector2.ZERO

# tap 状态
var tap_counts: Dictionary = {}
var tap_down_id: String = ""
var tap_down_is_decoy: bool = false

# drag 状态
var drag_items: Array = []
var drag_done: Array = []
var drag_origins: Array = []
var drag_active_idx: int = -1
var drag_selected_idx: int = -1
var drag_tapped_slot_idx: int = -1
var drag_moved: bool = false

# slide 状态
var slide_node_id: String = ""
var slide_axis: String = "right"
var slide_axis_2d: Vector2 = Vector2.RIGHT
var slide_dist: float = 160.0
var slide_threshold: float = 0.55
var slide_hit_r: float = 84.0
var slide_u: float = 0.0
var slide_start_u: float = 0.0
var slide_origin_world: Vector3 = Vector3.ZERO
var slide_origin_screen: Vector2 = Vector2.ZERO
var slide_end_screen: Vector2 = Vector2.ZERO
var slide_dragging: bool = false
var slide_tapped_end: bool = false
var slide_auto: int = 0 # 0=静, 1=滑向终点, -1=回弹起点
var follow_bases: Array = []

# sweep 状态
var sweep_targets: Array = []
var sweep_order: String = "any"
var sweep_hit_r: float = 76.0
var sweep_mark: String = "glow"
var sweep_mark_color: String = "#ffe169"
var sweep_hit: Dictionary = {}
var sweep_active: bool = false
var sweep_engaged: bool = false # 仅在命中目标或已拖动形成扫动时置 true，避免边缘空白握持阻塞换手
var sweep_trail: Array = []
var sweep_trail_timer: float = 0.0

# dial 状态
var dial_node_id: String = ""
var dial_axis: String = "z"
var dial_from_deg: float = 0.0
var dial_to_deg: float = 90.0
var dial_steps: int = 2
var dial_hit_r: float = 86.0
var dial_base_rot_deg: Vector3 = Vector3.ZERO
var dial_u: float = 0.0
var dial_start_u: float = 0.0
var dial_target_u: float = 0.0
var dial_taps_done: int = 0
var dial_accum_deg: float = 0.0
var dial_dragging: bool = false
var dial_animating: bool = false


# ==============================================================================
# 关卡路径、存在性检测与装载（严格仅读 res://groups/a%02d/g%03d.json）
# ==============================================================================

func level_path(k: int) -> String:
	if k < 0 or k > 299:
		return ""
	var area_num: int = floori(float(k) / 10.0) + 1
	return "res://groups/a%02d/g%03d.json" % [area_num, k]


func has_level(k: int) -> bool:
	var path: String = level_path(k)
	return path != "" and FileAccess.file_exists(path)


func load_level(trip_ref, game_ref, k: int) -> bool:
	var path: String = level_path(k)
	if path == "" or not FileAccess.file_exists(path):
		return false
	var raw_text: String = FileAccess.get_file_as_string(path)
	if raw_text.is_empty():
		return false
	var parser: JSON = JSON.new()
	if parser.parse(raw_text) != OK:
		push_warning("故事关卡 JSON 解析失败: " + path)
		return false
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		push_warning("故事关卡顶层非 JSON 对象: " + path)
		return false
	var data: Dictionary = parsed
	if not _validate_level_data(data, k, path, trip_ref, game_ref):
		return false

	var steps_arr: Array = data["steps"]
	var fin_dict: Dictionary = data["finale"]
	var expected_area: int = floori(float(k) / 10.0) + 1

	# 切关或直接重入时先清理旧过关顶层，防止旧护层与步骤态跨关残留
	hud.destroy_finale_overlay(_host_hud(game_ref))
	trip = trip_ref
	g = game_ref
	level_data = data
	steps = steps_arr
	finale_data = fin_dict
	group_id = k
	area_id = expected_area
	level_title = str(data["title"])
	level_letters = str(data["letters"])

	scene.prepare(data, trip)
	phase = "step"
	step_idx = 0
	transition_left = 0.0
	_clear_step_state()
	return true


func enter() -> void:
	if level_data.is_empty() or g == null:
		return
	hud.destroy_finale_overlay(_host_hud())
	phase = "step"
	step_idx = 0
	transition_left = 0.0
	_begin_step(0)


func restart() -> void:
	if level_data.is_empty() or g == null:
		return
	g.reset_moment()
	hud.destroy_finale_overlay(_host_hud())
	_clear_step_state()
	scene.reset_to_initial(trip)
	if scene.built_group != group_id:
		g.stage.current_scene = ""
	phase = "step"
	step_idx = 0
	transition_left = 0.0
	_begin_step(0)
	g.refresh()


func leave() -> void:
	cancel_input()
	_clear_step_state()
	hud.destroy_finale_overlay(_host_hud())
	phase = "idle"
	step_idx = -1
	transition_left = 0.0
	scene.clear_scene_refs()


func make(stage) -> void:
	if level_data.is_empty():
		return
	# 运行期兜底护栏：防止越出白名单的背景、色温或角色透传给 stage.bg / stage.cast
	if not _is_valid_backdrop(str(scene.backdrop_id)):
		scene.backdrop_id = "land%02d" % clampi(area_id, 1, 30)
	if not ALLOWED_MOODS.has(str(scene.mood_id)):
		scene.mood_id = "sunny"
	if not ALLOWED_CAST_LEFT.has(str(scene.cast_left)):
		scene.cast_left = "heart"
	if not ALLOWED_CAST_RIGHT.has(str(scene.cast_right)) or str(scene.cast_right) == str(scene.cast_left):
		scene.cast_right = "sprout" if str(scene.cast_left) != "sprout" else "none"
	scene.build_3d(stage, trip, group_id)
	_sync_future_slots()


func pose(stage) -> void:
	if level_data.is_empty() or g == null:
		return
	var focus_x: float = _active_focus_x()
	scene.pose_frame(stage, g, _dt(), bool(g.state.motion), focus_x)


func paint(h) -> void:
	if level_data.is_empty() or g == null:
		return
	hud.paint(h, g, self)


func listen() -> void:
	if g == null or level_data.is_empty():
		return
	if not bool(g.state.voice):
		g.flash("打开语音引导就能听到啦")
		return
	if phase == "finale":
		var fkeys: Array = _resolve_voice(finale_data.get("voice", "far_win"), group_id * 4, false)
		if fkeys.is_empty():
			fkeys = _resolve_voice("far_win", group_id * 4, false)
		if not fkeys.is_empty():
			g.say(fkeys)
		return
	if step_idx >= 0 and step_idx < steps.size():
		var step: Dictionary = steps[step_idx]
		var card_id: int = _step_card(step)
		var vdict: Dictionary = _step_voice(step)
		var keys: Array = _resolve_voice(vdict.get("intro", "word_line"), card_id, true)
		if keys.is_empty():
			keys = _resolve_voice("word_line", card_id, true)
		g.say(keys)


func tick(dt: float) -> void:
	if g == null or level_data.is_empty() or phase == "idle":
		return
	var fdt: float = float(g.frame_time) if float(g.frame_time) > 0.0 else minf(dt, 0.1)
	var motion: bool = bool(g.state.motion)

	if phase == "transition":
		if not motion:
			scene.flush_effects(g.audio)
		transition_left -= fdt
		if transition_left <= 0.0:
			scene.flush_effects(g.audio)
			step_idx += 1
			if step_idx < steps.size():
				phase = "step"
				_begin_step(step_idx)
				g.refresh()
			else:
				_enter_finale()
		return

	if phase != "step":
		return

	# 处理少儿点选替代后的顺滑推拉/拨转/拖尾收尾动画
	if slide_auto != 0:
		if slide_auto > 0:
			slide_u = 1.0 if not motion else minf(1.0, slide_u + fdt * 3.6)
			_apply_slide_u(slide_u)
			if slide_u >= 0.999:
				slide_u = 1.0
				slide_auto = 0
				_apply_slide_u(1.0)
				_complete_step()
				return
		else:
			slide_u = 0.0 if not motion else maxf(0.0, slide_u - fdt * 4.2)
			_apply_slide_u(slide_u)
			if slide_u <= 0.001:
				slide_u = 0.0
				slide_auto = 0

	if dial_animating:
		var spd: float = 3.8 * fdt
		dial_u = dial_target_u if not motion else move_toward(dial_u, dial_target_u, spd)
		_apply_dial_u(dial_u)
		if absf(dial_u - dial_target_u) <= 0.002:
			dial_u = dial_target_u
			dial_animating = false
			_apply_dial_u(dial_u)
			if dial_target_u >= 0.999:
				_complete_step()
				return

	if not sweep_active and not sweep_trail.is_empty():
		sweep_trail_timer -= fdt
		if sweep_trail_timer <= 0.0:
			sweep_trail.clear()

	# 闲置 7 秒语音温和提示（6 秒起 HUD 自动点亮强呼吸光环）
	if not bool(g.hint_spoken) and float(g.idle) > 7.0 and str(g.audio.current) == "":
		g.hint_spoken = true
		_speak_step_hint()


# ==============================================================================
# 触摸输入处理（设计坐标 1280×720）
# ==============================================================================

func cancel_input() -> void:
	if drag_active_idx >= 0 and drag_active_idx < drag_items.size():
		var item: Dictionary = drag_items[drag_active_idx]
		var nid: String = str(item.get("node", ""))
		scene.set_node_lift(nid, 0.0)
		if drag_active_idx < drag_origins.size() and drag_active_idx < drag_done.size() and not bool(drag_done[drag_active_idx]):
			scene.set_node_design_pos(nid, drag_origins[drag_active_idx])
	drag_active_idx = -1
	drag_tapped_slot_idx = -1
	drag_moved = false

	if slide_dragging:
		slide_dragging = false
		if slide_auto == 0:
			slide_u = 0.0
			_apply_slide_u(0.0)
	slide_tapped_end = false

	if dial_dragging:
		dial_dragging = false
		dial_animating = false
		dial_u = dial_target_u
		_apply_dial_u(dial_u)

	sweep_active = false
	sweep_engaged = false
	sweep_trail.clear()
	sweep_trail_timer = 0.0
	tap_down_id = ""
	tap_down_is_decoy = false


func press(p: Vector2) -> void:
	if phase != "step" or step_idx < 0 or step_idx >= steps.size():
		return
	if slide_auto > 0 or (dial_animating and dial_target_u >= 0.999):
		return
	down_pos = p
	last_pos = p
	var verb: String = current_verb()
	match verb:
		"tap":
			_press_tap(p)
		"drag":
			_press_drag(p)
		"slide":
			_press_slide(p)
		"sweep":
			_press_sweep(p)
		"dial":
			_press_dial(p)


func drag(p: Vector2) -> void:
	if phase != "step" or step_idx < 0 or step_idx >= steps.size():
		return
	var prev: Vector2 = last_pos
	last_pos = p
	var verb: String = current_verb()
	match verb:
		"drag":
			_drag_drag(p)
		"slide":
			_drag_slide(p)
		"sweep":
			_drag_sweep(prev, p)
		"dial":
			_drag_dial(prev, p)


func release(p: Vector2) -> void:
	if phase != "step" or step_idx < 0 or step_idx >= steps.size():
		cancel_input()
		return
	var verb: String = current_verb()
	match verb:
		"tap":
			_release_tap(p)
		"drag":
			_release_drag(p)
		"slide":
			_release_slide(p)
		"sweep":
			_release_sweep(p)
		"dial":
			_release_dial(p)


# ==============================================================================
# 5 种基本操作实现（均内置 3-6 岁宽松点选兜底）
# ==============================================================================

func _press_tap(p: Vector2) -> void:
	tap_down_id = ""
	tap_down_is_decoy = false
	var goal: Dictionary = _step_goal()
	var hr: float = clampf(float(goal.get("hit_r", 78.0)), 48.0, 140.0)
	var hit_t: String = _pick_nearest_node(_tap_active_ids(), p, hr)
	if hit_t != "":
		tap_down_id = hit_t
		return
	# 若顺序点按点中了后续目标，记录以给予温柔提示；否则检查干扰项
	var all_tgts: Array = _array_of(goal.get("targets", []))
	var later_hit: String = _pick_nearest_node(all_tgts, p, hr)
	if later_hit != "":
		tap_down_id = later_hit
		return
	var decoys: Array = _array_of(goal.get("decoys", []))
	var hit_d: String = _pick_nearest_node(decoys, p, hr)
	if hit_d != "":
		tap_down_id = hit_d
		tap_down_is_decoy = true


func _release_tap(p: Vector2) -> void:
	var goal: Dictionary = _step_goal()
	var hr: float = clampf(float(goal.get("hit_r", 78.0)), 48.0, 140.0)
	var down_id: String = tap_down_id
	var was_decoy: bool = tap_down_is_decoy
	tap_down_id = ""
	tap_down_is_decoy = false
	if p.distance_to(down_pos) > 84.0:
		return

	var active: Array = _tap_active_ids()
	var hit_id: String = _pick_nearest_node(active, p, hr)
	if hit_id == "" and down_id != "" and active.has(down_id) and _dist_to_node(down_id, p) <= hr * 1.2:
		hit_id = down_id

	if hit_id != "":
		var cur_n: int = int(tap_counts.get(hit_id, 0)) + 1
		tap_counts[hit_id] = cur_n
		var need: int = clampi(int(goal.get("taps_each", 1)), 1, 3)
		scene.trigger_tap_pulse(hit_id)
		g.audio.fx("snap" if cur_n >= need else "tap")
		var all_tgts: Array = _array_of(goal.get("targets", []))
		var sub_idx: int = all_tgts.find(hit_id)
		_run_each_effects(sub_idx, hit_id)
		if _tap_all_done():
			_complete_step()
		return

	# 点错干扰项或非当前顺序项：零惩罚，柔和晃动 + 轻柔音效 + 重播提示句
	var decoys: Array = _array_of(goal.get("decoys", []))
	var decoy_id: String = down_id if was_decoy else _pick_nearest_node(decoys, p, hr)
	if decoy_id != "":
		scene.trigger_decoy_shake(decoy_id)
		g.audio.fx("soft")
		_speak_step_hint()
	elif down_id != "":
		scene.trigger_decoy_shake(down_id)
		g.audio.fx("soft")


func _press_drag(p: Vector2) -> void:
	drag_active_idx = -1
	drag_tapped_slot_idx = -1
	drag_moved = false
	var goal: Dictionary = _step_goal()
	var hr: float = clampf(float(goal.get("hit_r", 80.0)), 52.0, 140.0)

	# 优先命中最近的未放置源节点
	var best_i: int = -1
	var best_d: float = hr + 1.0
	for i in range(drag_items.size()):
		if bool(drag_done[i]):
			continue
		var item: Dictionary = drag_items[i]
		var nid: String = str(item.get("node", ""))
		if not scene.is_node_visible(nid):
			continue
		var d: float = _dist_to_node(nid, p)
		if d <= hr and d < best_d:
			best_d = d
			best_i = i
	if best_i >= 0:
		drag_active_idx = best_i
		drag_selected_idx = best_i
		var hit_item: Dictionary = drag_items[best_i]
		scene.cancel_node_effects(str(hit_item.get("node", "")))
		return

	# 兜底：若点了目标槽位，支持“先点源再点槽”或“仅剩一项时直点目标槽”
	var remaining: Array[int] = []
	for i in range(drag_items.size()):
		if not bool(drag_done[i]):
			remaining.append(i)
	var candidate: int = drag_selected_idx if (drag_selected_idx >= 0 and drag_selected_idx < drag_done.size() and not bool(drag_done[drag_selected_idx])) else (remaining[0] if remaining.size() == 1 else -1)
	if candidate >= 0:
		var item: Dictionary = drag_items[candidate]
		var snap_r: float = clampf(float(item.get("snap_r", 100.0)), 72.0, 140.0)
		if p.distance_to(_drag_target_2d(candidate)) <= snap_r:
			drag_tapped_slot_idx = candidate


func _drag_drag(p: Vector2) -> void:
	if drag_active_idx < 0 or drag_active_idx >= drag_items.size():
		return
	if p.distance_to(down_pos) > 14.0:
		drag_moved = true
	if not drag_moved:
		return
	var item: Dictionary = drag_items[drag_active_idx]
	var nid: String = str(item.get("node", ""))
	var cur_wp: Vector3 = scene.node_world_design_pos(nid)
	var clamped_x: float = clampf(p.x, 180.0, 1100.0)
	var clamped_y: float = clampf(p.y, 120.0, 585.0)
	scene.set_node_lift(nid, 32.0)
	scene.set_node_world_design_pos(nid, Vector3(clamped_x, clamped_y, cur_wp.z))


func _release_drag(p: Vector2) -> void:
	var idx: int = drag_active_idx
	var slot_idx: int = drag_tapped_slot_idx
	drag_active_idx = -1
	drag_tapped_slot_idx = -1
	drag_moved = false

	if idx >= 0 and idx < drag_items.size():
		var item: Dictionary = drag_items[idx]
		var nid: String = str(item.get("node", ""))
		scene.set_node_lift(nid, 0.0)
		var snap_r: float = clampf(float(item.get("snap_r", 100.0)), 72.0, 140.0)
		var dst_2d: Vector2 = _drag_target_2d(idx)
		var travel: float = p.distance_to(down_pos)
		# 宽松判定：拖入 snap_r 吸附，或轻点源节点（位移 <= 56px）自动飞入唯一对应槽
		if p.distance_to(dst_2d) <= snap_r or travel <= 56.0:
			_place_drag_item(idx)
		else:
			# 未到目标位置则柔和回弹，保留选中态供下次点目标槽完成
			var motion: bool = bool(g.state.motion)
			if motion:
				var orig: Vector3 = drag_origins[idx]
				scene.run_effects([{"op": "move", "target": nid, "to": [orig.x, orig.y, orig.z], "dur": 0.22, "ease": "out"}], true, g.audio)
			else:
				scene.set_node_design_pos(nid, drag_origins[idx])
			g.audio.fx("soft")
		return

	if slot_idx >= 0 and slot_idx < drag_items.size() and p.distance_to(down_pos) <= 56.0:
		_place_drag_item(slot_idx)


func _place_drag_item(idx: int) -> void:
	if idx < 0 or idx >= drag_items.size() or bool(drag_done[idx]):
		return
	var item: Dictionary = drag_items[idx]
	var nid: String = str(item.get("node", ""))
	drag_done[idx] = true
	drag_selected_idx = -1
	scene.set_node_lift(nid, 0.0)

	var all_done: bool = true
	for flag_raw in drag_done:
		if not bool(flag_raw):
			all_done = false
			break

	var hide_drop: bool = bool(item.get("hide_on_drop", false))
	var motion: bool = bool(g.state.motion)
	var step_moves_node: bool = all_done and _step_effects_move_target(nid)

	if hide_drop:
		if motion:
			scene.run_effects([{"op": "hide", "target": nid, "pop": true, "dur": 0.22}], true, g.audio)
		else:
			scene.set_node_visible(nid, false)
	elif not step_moves_node:
		var dst_w: Vector3 = _drag_target_world(idx)
		if motion and scene.node_screen_pos(nid).distance_to(Vector2(dst_w.x, dst_w.y)) > 8.0:
			var local_dst: Vector3 = _world_to_local_design(nid, dst_w)
			scene.run_effects([{"op": "move", "target": nid, "to": [local_dst.x, local_dst.y, local_dst.z], "arc": 36.0, "dur": 0.26, "ease": "bounce"}], true, g.audio)
		else:
			scene.set_node_world_design_pos(nid, dst_w)

	_run_each_effects(idx, nid)
	if all_done:
		_complete_step()
	else:
		g.audio.fx("snap")


func _press_slide(p: Vector2) -> void:
	slide_dragging = false
	slide_tapped_end = false
	if slide_node_id == "":
		return
	var d_node: float = _dist_to_node(slide_node_id, p)
	var d_end: float = p.distance_to(slide_end_screen)
	var seg_pt: Vector2 = Geometry2D.get_closest_point_to_segment(p, slide_origin_screen, slide_end_screen)
	var d_seg: float = p.distance_to(seg_pt)
	if d_node <= slide_hit_r:
		slide_dragging = true
		slide_start_u = slide_u
		slide_auto = 0
	elif d_end <= slide_hit_r:
		slide_tapped_end = true
		slide_auto = 0
	elif d_seg <= slide_hit_r * 0.72:
		slide_dragging = true
		slide_start_u = slide_u
		slide_auto = 0


func _drag_slide(p: Vector2) -> void:
	if not slide_dragging:
		return
	var proj: float = (p - down_pos).dot(slide_axis_2d)
	var next_u: float = clampf(slide_start_u + proj / maxf(slide_dist, 1.0), 0.0, 1.0)
	slide_u = next_u
	_apply_slide_u(slide_u)


func _release_slide(p: Vector2) -> void:
	var travel: float = p.distance_to(down_pos)
	if slide_dragging:
		slide_dragging = false
		if slide_u >= slide_threshold or travel <= 48.0:
			g.audio.fx("snap")
			if not bool(g.state.motion) or slide_u >= 0.98:
				slide_u = 1.0
				slide_auto = 0
				_apply_slide_u(1.0)
				_complete_step()
			else:
				slide_auto = 1
		else:
			slide_auto = -1
			g.audio.fx("soft")
	elif slide_tapped_end:
		slide_tapped_end = false
		if travel <= 48.0 and p.distance_to(slide_end_screen) <= slide_hit_r * 1.25:
			slide_auto = 1
			g.audio.fx("snap")
			if not bool(g.state.motion):
				slide_u = 1.0
				slide_auto = 0
				_apply_slide_u(1.0)
				_complete_step()


func _apply_slide_u(u: float) -> void:
	var f: float = clampf(u, 0.0, 1.0)
	var delta_design: Vector3 = Vector3(slide_axis_2d.x * slide_dist * f, slide_axis_2d.y * slide_dist * f, 0.0)
	scene.set_node_world_design_pos(slide_node_id, slide_origin_world + delta_design)
	scene.apply_follow_bases(follow_bases, f)


func _press_sweep(p: Vector2) -> void:
	sweep_active = true
	sweep_engaged = false
	sweep_trail = [p]
	sweep_trail_timer = 0.28
	var near_target: bool = _hits_remaining_sweep_target(p)
	var hit_now: bool = _sweep_segment(p, p)
	# 边缘空白处静置接触不标记为已占用手势，允许主手接管；命中目标（含顺序扫任意未完成目标）立即锁定优先权。
	if sweep_active and (near_target or hit_now):
		sweep_engaged = true


func _drag_sweep(a: Vector2, b: Vector2) -> void:
	if not sweep_active:
		return
	var add_pt: bool = sweep_trail.is_empty()
	if not add_pt:
		var tail_pt: Vector2 = sweep_trail[sweep_trail.size() - 1]
		add_pt = tail_pt.distance_to(b) >= 10.0
	if add_pt:
		sweep_trail.append(b)
		if sweep_trail.size() > 24:
			sweep_trail.pop_front()
	var hit_now: bool = _sweep_segment(a, b)
	# 命中目标或有效拖动超过握持微抖阈值(22px)后，视为正在扫动的有效手势并阻止抢占。
	if sweep_active and (hit_now or b.distance_to(down_pos) > 22.0):
		sweep_engaged = true


func _release_sweep(p: Vector2) -> void:
	if sweep_active:
		_sweep_segment(last_pos, p)
	sweep_active = false
	sweep_engaged = false
	sweep_trail_timer = 0.24


func _hits_remaining_sweep_target(p: Vector2) -> bool:
	for t_raw in sweep_targets:
		var tid: String = str(t_raw)
		if bool(sweep_hit.get(tid, false)):
			continue
		if _segment_hits_node(tid, p, p, sweep_hit_r):
			return true
	return false


func _sweep_segment(a: Vector2, b: Vector2) -> bool:
	if phase != "step":
		return false
	var hit_any: bool = false
	var motion: bool = bool(g.state.motion)
	if sweep_order == "seq":
		# 顺次检查，一笔连划跨过相邻两点也能全部命中
		var progressed: bool = true
		while progressed and phase == "step":
			progressed = false
			for i in range(sweep_targets.size()):
				var tid: String = str(sweep_targets[i])
				if bool(sweep_hit.get(tid, false)):
					continue
				if _segment_hits_node(tid, a, b, sweep_hit_r):
					_mark_sweep_hit(i, tid, motion)
					hit_any = true
					progressed = true
				break
	else:
		for i in range(sweep_targets.size()):
			if phase != "step":
				break
			var tid: String = str(sweep_targets[i])
			if bool(sweep_hit.get(tid, false)):
				continue
			if _segment_hits_node(tid, a, b, sweep_hit_r):
				_mark_sweep_hit(i, tid, motion)
				hit_any = true
	return hit_any


func _mark_sweep_hit(sub_idx: int, tid: String, motion: bool) -> void:
	sweep_hit[tid] = true
	g.audio.fx("snap")
	scene.apply_sweep_mark(tid, sweep_mark, sweep_mark_color, motion)
	_run_each_effects(sub_idx, tid)
	var all_hit: bool = true
	for t_raw in sweep_targets:
		if not bool(sweep_hit.get(str(t_raw), false)):
			all_hit = false
			break
	if all_hit:
		_complete_step()


func _press_dial(p: Vector2) -> void:
	dial_dragging = false
	if dial_node_id == "":
		return
	var c: Vector2 = scene.node_screen_pos(dial_node_id)
	var hit_any: bool = _dist_to_node(dial_node_id, p) <= dial_hit_r or p.distance_to(c) <= dial_hit_r * 1.1
	if hit_any:
		dial_dragging = true
		dial_animating = false
		dial_start_u = dial_u
		dial_accum_deg = 0.0


func _drag_dial(prev: Vector2, p: Vector2) -> void:
	if not dial_dragging:
		return
	var span: float = dial_to_deg - dial_from_deg
	if absf(span) < 1.0:
		return
	if dial_axis == "y":
		var dx: float = p.x - down_pos.x
		var sgn: float = 1.0 if span >= 0.0 else -1.0
		var drag_span: float = maxf(110.0, absf(span) * 1.4)
		dial_u = clampf(dial_start_u + (dx * sgn) / drag_span, 0.0, 1.0)
	else:
		var c: Vector2 = scene.node_screen_pos(dial_node_id)
		var v0: Vector2 = prev - c
		var v1: Vector2 = p - c
		if v0.length() >= 18.0 and v1.length() >= 18.0:
			var a0: float = atan2(v0.y, v0.x)
			var a1: float = atan2(v1.y, v1.x)
			dial_accum_deg += rad_to_deg(angle_difference(a0, a1))
			dial_u = clampf(dial_start_u + dial_accum_deg / span, 0.0, 1.0)
		else:
			# 手指贴近转轴中心时，沿目标切线方向辅助换算，避免转不动
			var mid_a: float = deg_to_rad(lerpf(dial_from_deg, dial_to_deg, 0.5))
			var sgn: float = 1.0 if span >= 0.0 else -1.0
			var tang: Vector2 = Vector2(-sin(mid_a) * sgn, cos(mid_a) * sgn)
			var proj: float = (p - down_pos).dot(tang)
			dial_u = clampf(dial_start_u + proj / maxf(95.0, absf(span) * 1.25), 0.0, 1.0)
	_apply_dial_u(dial_u)


func _release_dial(p: Vector2) -> void:
	if not dial_dragging:
		return
	dial_dragging = false
	var travel: float = p.distance_to(down_pos)
	if dial_u >= 0.60:
		dial_target_u = 1.0
		dial_animating = true
		g.audio.fx("snap")
	elif travel <= 48.0:
		# 少儿轻点替代：每次轻点稳步转过 1/steps 行程，点满即稳稳到位
		dial_taps_done += 1
		var step_frac: float = 1.0 / float(maxi(1, dial_steps))
		dial_target_u = minf(1.0, maxf(dial_u + step_frac, float(dial_taps_done) * step_frac))
		dial_animating = true
		g.audio.fx("snap" if dial_target_u >= 0.999 else "tap")
	else:
		dial_animating = true
		g.audio.fx("soft")

	if dial_animating and (not bool(g.state.motion) or absf(dial_u - dial_target_u) <= 0.02):
		dial_u = dial_target_u
		dial_animating = false
		_apply_dial_u(dial_u)
		if dial_target_u >= 0.999:
			_complete_step()


func _apply_dial_u(u: float) -> void:
	var f: float = clampf(u, 0.0, 1.0)
	var deg_now: float = lerpf(dial_from_deg, dial_to_deg, f)
	var rot_now: Vector3 = dial_base_rot_deg
	if dial_axis == "y":
		rot_now.y = deg_now
	else:
		rot_now.z = deg_now
	scene.set_node_rot_deg(dial_node_id, rot_now)
	scene.apply_follow_bases(follow_bases, f)


# ==============================================================================
# 步骤初始化、收尾、语音解析与 each_effects
# ==============================================================================

func _begin_step(idx: int) -> void:
	_clear_step_state()
	if idx < 0 or idx >= steps.size():
		return
	var step: Dictionary = steps[idx]
	var verb: String = str(step.get("verb", "tap"))
	var goal: Dictionary = _step_goal()
	g.idle = 0.0
	g.hint_spoken = false

	match verb:
		"tap":
			tap_counts.clear()
			var tgts: Array = _array_of(goal.get("targets", []))
			for t_raw in tgts:
				tap_counts[str(t_raw)] = 0
		"drag":
			drag_items = _array_of(goal.get("items", []))
			drag_done.clear()
			drag_origins.clear()
			for item_raw in drag_items:
				var item: Dictionary = item_raw if item_raw is Dictionary else {}
				var nid: String = str(item.get("node", ""))
				drag_done.append(false)
				var orig: Vector3 = scene.nodes[nid]["pos"] if scene.nodes.has(nid) else Vector3.ZERO
				drag_origins.append(orig)
		"slide":
			slide_node_id = str(goal.get("node", ""))
			slide_axis = str(goal.get("axis", "right"))
			slide_axis_2d = _axis_vec2(slide_axis)
			var slide_stage_scale: float = clampf(float(scene._stage_scale), 0.5, 1.5)
			# 舞台等比缩放时同步缩放屏幕推拉行程，使终点、局部反算位移与 follow 联动严格对齐
			slide_dist = clampf(float(goal.get("dist", 160.0)), 60.0, 420.0) * slide_stage_scale
			slide_threshold = clampf(float(goal.get("threshold", 0.55)), 0.35, 0.80)
			slide_hit_r = clampf(float(goal.get("hit_r", 84.0)), 52.0, 140.0)
			slide_u = 0.0
			slide_start_u = 0.0
			slide_auto = 0
			if scene.nodes.has(slide_node_id):
				slide_origin_world = scene.node_world_design_pos(slide_node_id)
				slide_origin_screen = Vector2(slide_origin_world.x, slide_origin_world.y)
				slide_end_screen = slide_origin_screen + slide_axis_2d * slide_dist
			follow_bases = scene.capture_follow_bases(_array_of(goal.get("follow", [])))
		"sweep":
			sweep_targets = _array_of(goal.get("targets", []))
			sweep_order = str(goal.get("order", "any"))
			sweep_hit_r = clampf(float(goal.get("hit_r", 76.0)), 52.0, 130.0)
			sweep_mark = str(goal.get("mark", "glow"))
			sweep_mark_color = str(goal.get("mark_color", "#ffe169"))
			sweep_hit.clear()
			for t_raw in sweep_targets:
				sweep_hit[str(t_raw)] = false
		"dial":
			dial_node_id = str(goal.get("node", ""))
			dial_axis = str(goal.get("axis", "z"))
			dial_from_deg = float(goal.get("from_deg", 0.0))
			dial_to_deg = float(goal.get("to_deg", 90.0))
			dial_steps = clampi(int(goal.get("steps", 2)), 1, 3)
			dial_hit_r = clampf(float(goal.get("hit_r", 86.0)), 56.0, 140.0)
			dial_u = 0.0
			dial_start_u = 0.0
			dial_target_u = 0.0
			dial_taps_done = 0
			if scene.nodes.has(dial_node_id):
				dial_base_rot_deg = scene.nodes[dial_node_id]["rot_deg"]
				_apply_dial_u(0.0)
			follow_bases = scene.capture_follow_bases(_array_of(goal.get("follow", [])))

	_sync_future_slots()
	g.focus_x = _active_focus_x()
	# 播放本步情境语音（先听后动，不强迫先识字）
	var card_id: int = _step_card(step)
	var vdict: Dictionary = _step_voice(step)
	var intro_keys: Array = _resolve_voice(vdict.get("intro", "word_line"), card_id, true)
	if intro_keys.is_empty():
		intro_keys = _resolve_voice("word_line", card_id, true)
	g.say(intro_keys)


func _complete_step() -> void:
	if phase != "step" or step_idx < 0 or step_idx >= steps.size():
		return
	var step: Dictionary = steps[step_idx]
	var motion: bool = bool(g.state.motion)
	phase = "transition"
	_clear_gesture_state()
	_sync_future_slots()
	g.idle = 0.0
	g.hint_spoken = false
	g.cheer = 0.55

	# 完成反馈同时兼容契约允许的内置音效（如 pop/snap/fx:pop）与白名单语音
	var vdict: Dictionary = _step_voice(step)
	var done_voice: Array = []
	var done_fx: Array = []
	if vdict.has("done"):
		var done_res: Dictionary = _resolve_audio_spec(vdict.get("done", ""), _step_card(step), true, true)
		done_voice = done_res["voice"]
		done_fx = done_res["fx"]

	if done_fx.is_empty():
		g.audio.fx("snap")
	else:
		for fk_raw in done_fx:
			g.audio.fx(str(fk_raw))

	var effects_list: Array = _array_of(step.get("effects", []))
	var eff_dur: float = scene.run_effects(effects_list, motion, g.audio)

	if not done_voice.is_empty():
		g.say(done_voice)

	transition_left = clampf(eff_dur + 0.22, 0.55, 1.45) if motion else 0.22
	g.refresh()


func _enter_finale() -> void:
	phase = "finale"
	step_idx = steps.size()
	transition_left = 0.0
	_clear_step_state()
	_sync_future_slots()
	# 终屏前同步预挂休眠护层，确保首帧即可置顶绘制且互动期零空挂
	var host_h: Variant = _host_hud()
	if host_h != null:
		hud.prepare_finale_overlay(host_h, g)
	g.idle = 0.0
	g.cheer = 1.0
	if trip != null:
		trip.mark_story_done(group_id)

	var motion: bool = bool(g.state.motion)
	var fin_effects: Array = _array_of(finale_data.get("effects", []))
	scene.run_effects(fin_effects, motion, g.audio)
	g.audio.fx("pop")
	var fkeys: Array = _resolve_voice(finale_data.get("voice", "far_win"), group_id * 4, false)
	if fkeys.is_empty():
		fkeys = _resolve_voice("far_win", group_id * 4, false)
	g.say(fkeys)
	g.refresh()


func _speak_step_hint() -> void:
	if g == null or step_idx < 0 or step_idx >= steps.size():
		return
	var step: Dictionary = steps[step_idx]
	var card_id: int = _step_card(step)
	var vdict: Dictionary = _step_voice(step)
	var keys: Array = _resolve_voice(vdict.get("hint", "line"), card_id, true)
	if keys.is_empty():
		keys = _resolve_voice("line", card_id, true)
	if keys.is_empty():
		keys = _resolve_voice("far_help", card_id, false)
	g.say(keys)


func _resolve_voice(spec: Variant, card_id: int, allow_abstract: bool = true) -> Array:
	var res: Dictionary = _resolve_audio_spec(spec, card_id, allow_abstract, false)
	return res["voice"]


func _resolve_audio_spec(spec: Variant, card_id: int, allow_abstract: bool, allow_fx: bool) -> Dictionary:
	var voice_out: Array = []
	var fx_out: Array = []
	var tokens: Array = []
	if spec is String:
		var s: String = str(spec)
		if not s.is_empty():
			tokens.append(s)
	elif spec is Array:
		var arr: Array = spec
		if arr.size() >= 1 and arr.size() <= 3:
			for item in arr:
				if item is String and not str(item).is_empty():
					tokens.append(str(item))

	for tok_raw in tokens:
		var tok: String = str(tok_raw)
		var expanded: Dictionary = _expand_single_audio_token(tok, group_id, card_id, allow_abstract, allow_fx, trip)
		if not bool(expanded["ok"]):
			push_warning("故事关卡忽略越出白名单的音频键: " + tok)
			continue
		var vlist: Array = expanded["voice"]
		for vk_raw in vlist:
			_append_valid_voice(voice_out, str(vk_raw))
		var flist: Array = expanded["fx"]
		for fk_raw in flist:
			var fk: String = str(fk_raw)
			if ALLOWED_FX_KEYS.has(fk):
				fx_out.append(fk)
	return {"voice": voice_out, "fx": fx_out}


func _append_valid_voice(out: Array, key: String) -> void:
	if key != "" and g != null and g.audio != null and g.audio.lines.has(key):
		out.append(key)


# ==============================================================================
# 关卡契约解析白名单校验（严禁透传任意路径、非本关卡号或越界音画资源）
# ==============================================================================

func _validate_level_data(data: Dictionary, k: int, path: String, trip_ref, game_ref) -> bool:
	for top_k_raw in data.keys():
		if not (top_k_raw is String) or not ALLOWED_TOP_KEYS.has(str(top_k_raw)):
			push_warning("故事关卡包含契约未定义顶层键 '%s': %s" % [str(top_k_raw), path])
			return false
	for req_k_raw in REQUIRED_TOP_KEYS:
		if not data.has(str(req_k_raw)):
			push_warning("故事关卡缺少必填顶层键 '%s': %s" % [str(req_k_raw), path])
			return false

	if not _is_int_in(data["schema"], 1, 1):
		push_warning("故事关卡 schema 非法: " + path)
		return false

	var expected_area: int = floori(float(k) / 10.0) + 1
	if not _is_int_in(data["group"], k, k):
		push_warning("故事关卡 group 与请求组号 %d 不一致: %s" % [k, path])
		return false
	if not _is_int_in(data["area"], expected_area, expected_area):
		push_warning("故事关卡 area 与所属主题岛 %d 不一致: %s" % [expected_area, path])
		return false

	if not (data["title"] is String) or str(data["title"]).strip_edges().is_empty():
		push_warning("故事关卡 title 非法: " + path)
		return false
	if not (data["letters"] is String) or str(data["letters"]).length() != 4:
		push_warning("故事关卡 letters 须为 4 字字符串: " + path)
		return false
	if data.has("summary") and not (data["summary"] is String):
		push_warning("故事关卡 summary 必须为字符串: " + path)
		return false

	var title_s: String = str(data["title"])
	var letters_s: String = str(data["letters"])
	if trip_ref != null and k >= 0 and k < int(trip_ref.groups.size()):
		var grp_meta: Dictionary = trip_ref.groups[k]
		if title_s != str(grp_meta.get("name", "")) or letters_s != str(grp_meta.get("letters", "")):
			push_warning("故事关卡标题或四字与真源不一致: " + path)
			return false

	# 背景景片与光照色温白名单
	if not (data["backdrop"] is String) or not _is_valid_backdrop(str(data["backdrop"])):
		push_warning("故事关卡 backdrop 越出景片白名单: " + path)
		return false
	if not (data["mood"] is String) or not ALLOWED_MOODS.has(str(data["mood"])):
		push_warning("故事关卡 mood 越出白名单: " + path)
		return false

	# 左右角色模型白名单
	if not (data["cast"] is Dictionary):
		push_warning("故事关卡 cast 必须为对象: " + path)
		return false
	var cast_dict: Dictionary = data["cast"]
	for ck_raw in cast_dict.keys():
		var ck: String = str(ck_raw)
		if ck != "left" and ck != "right":
			push_warning("故事关卡 cast 含非法键 '%s': %s" % [ck, path])
			return false
	if not (cast_dict.get("left", null) is String) or not (cast_dict.get("right", null) is String):
		push_warning("故事关卡 cast.left/right 必须为字符串: " + path)
		return false
	var cast_l: String = str(cast_dict["left"])
	var cast_r: String = str(cast_dict["right"])
	if not ALLOWED_CAST_LEFT.has(cast_l) or not ALLOWED_CAST_RIGHT.has(cast_r) or cast_l == cast_r:
		push_warning("故事关卡 cast 角色越出白名单(%s/%s): %s" % [cast_l, cast_r, path])
		return false

	# 色板白名单
	if not (data["palette"] is Dictionary):
		push_warning("故事关卡 palette 必须为对象: " + path)
		return false
	var pal_dict: Dictionary = data["palette"]
	for pk_raw in pal_dict.keys():
		if not (pk_raw is String) or not ALLOWED_PALETTE_KEYS.has(str(pk_raw)):
			push_warning("故事关卡 palette 含未定义色槽: " + path)
			return false
		var pv: Variant = pal_dict[pk_raw]
		if not (pv is String) or not _is_hex_color(str(pv)):
			push_warning("故事关卡 palette 色值非法: " + path)
			return false
	for req_pk_raw in REQUIRED_PALETTE_KEYS:
		if not pal_dict.has(str(req_pk_raw)):
			push_warning("故事关卡 palette 缺少必填色槽: " + path)
			return false

	# 舞台节点白名单与卡片贴图校验
	var node_shapes: Dictionary = {}
	if not _validate_stage_nodes(data["stage"], node_shapes, trip_ref, path):
		return false

	# 四步骤与本组 4 张卡、语音/内置 fx、事件白名单校验
	if not (data["steps"] is Array):
		push_warning("故事关卡 steps 必须为数组: " + path)
		return false
	var steps_arr: Array = data["steps"]
	if steps_arr.size() != 4:
		push_warning("故事关卡 steps 长度须为 4: " + path)
		return false

	for slot in range(4):
		var step_raw: Variant = steps_arr[slot]
		if not (step_raw is Dictionary):
			push_warning("故事关卡第 %d 步不是对象: %s" % [slot, path])
			return false
		var step_dict: Dictionary = step_raw
		for sk_raw in step_dict.keys():
			if not (sk_raw is String) or not ALLOWED_STEP_KEYS.has(str(sk_raw)):
				push_warning("故事关卡第 %d 步含未定义字段 '%s': %s" % [slot, str(sk_raw), path])
				return false

		var exp_card: int = k * 4 + slot
		if not _is_int_in(step_dict.get("card", null), exp_card, exp_card):
			push_warning("故事关卡第 %d 步卡号不匹配(期望 %d): %s" % [slot, exp_card, path])
			return false
		var exp_char: String = letters_s.substr(slot, 1)
		if not (step_dict.get("char", null) is String) or str(step_dict["char"]) != exp_char:
			push_warning("故事关卡第 %d 步汉字不匹配: %s" % [slot, path])
			return false
		if trip_ref != null and exp_card < int(trip_ref.cards.size()):
			if str(trip_ref.cards[exp_card].get("c", "")) != exp_char:
				push_warning("故事关卡第 %d 步汉字与真源不一致: %s" % [slot, path])
				return false

		if not (step_dict.get("cue", null) is String):
			push_warning("故事关卡第 %d 步缺少合法 cue: %s" % [slot, path])
			return false
		var cue_len: int = str(step_dict["cue"]).strip_edges().length()
		if cue_len < 2 or cue_len > 12:
			push_warning("故事关卡第 %d 步 cue 长度越界: %s" % [slot, path])
			return false

		var verb_raw: Variant = step_dict.get("verb", null)
		if not (verb_raw is String) or not ALLOWED_VERBS.has(str(verb_raw)):
			push_warning("故事关卡第 %d 步 verb 非法: %s" % [slot, path])
			return false
		var verb_s: String = str(verb_raw)
		if not _validate_step_goal(verb_s, step_dict.get("goal", null), node_shapes, path):
			return false

		var voice_raw: Variant = step_dict.get("voice", null)
		if not (voice_raw is Dictionary):
			push_warning("故事关卡第 %d 步 voice 必须为对象: %s" % [slot, path])
			return false
		var voice_dict: Dictionary = voice_raw
		for vk_raw in voice_dict.keys():
			if not (vk_raw is String) or not ALLOWED_VOICE_FIELDS.has(str(vk_raw)):
				push_warning("故事关卡第 %d 步 voice 含未定义字段 '%s': %s" % [slot, str(vk_raw), path])
				return false
		if not voice_dict.has("intro"):
			push_warning("故事关卡第 %d 步缺少 voice.intro: %s" % [slot, path])
			return false
		if not _validate_voice_field(voice_dict["intro"], k, exp_card, true, false, true, trip_ref, game_ref, path):
			return false
		if voice_dict.has("hint"):
			if not _validate_voice_field(voice_dict["hint"], k, exp_card, true, false, false, trip_ref, game_ref, path):
				return false
		if voice_dict.has("done"):
			if not _validate_voice_field(voice_dict["done"], k, exp_card, true, true, false, trip_ref, game_ref, path):
				return false

		var eff_raw: Variant = step_dict.get("effects", null)
		if not (eff_raw is Array) or (eff_raw as Array).size() < 2:
			push_warning("故事关卡第 %d 步 effects 须为至少 2 条事件的数组: %s" % [slot, path])
			return false
		for ev_raw in (eff_raw as Array):
			if not _validate_event(ev_raw, node_shapes, trip_ref, path):
				return false

		if step_dict.has("each_effects"):
			var ee_raw: Variant = step_dict["each_effects"]
			if not (ee_raw is Array) or (ee_raw as Array).size() > 4:
				push_warning("故事关卡第 %d 步 each_effects 须为长度 0..4 数组: %s" % [slot, path])
				return false
			for ee_ev in (ee_raw as Array):
				if not _validate_event(ee_ev, node_shapes, trip_ref, path):
					return false

	# 收尾演出 finale 白名单校验
	if not (data["finale"] is Dictionary):
		push_warning("故事关卡 finale 必须为对象: " + path)
		return false
	var fin_dict: Dictionary = data["finale"]
	for fk_raw in fin_dict.keys():
		if not (fk_raw is String) or not ALLOWED_FINALE_KEYS.has(str(fk_raw)):
			push_warning("故事关卡 finale 含未定义字段 '%s': %s" % [str(fk_raw), path])
			return false
	if not fin_dict.has("voice"):
		push_warning("故事关卡缺少 finale.voice: " + path)
		return false
	if not _validate_voice_field(fin_dict["voice"], k, -1, false, false, false, trip_ref, game_ref, path):
		return false
	var next_act: Variant = fin_dict.get("next_action", null)
	if not (next_act is String) or not ALLOWED_NEXT_ACTIONS.has(str(next_act)):
		push_warning("故事关卡 finale.next_action 非法: " + path)
		return false
	var fin_eff_raw: Variant = fin_dict.get("effects", null)
	if not (fin_eff_raw is Array) or (fin_eff_raw as Array).is_empty():
		push_warning("故事关卡 finale.effects 须为非空数组: " + path)
		return false
	for fev in (fin_eff_raw as Array):
		if not _validate_event(fev, node_shapes, trip_ref, path):
			return false

	return true


func _validate_stage_nodes(stage_raw: Variant, node_shapes: Dictionary, trip_ref, path: String) -> bool:
	if not (stage_raw is Dictionary):
		push_warning("故事关卡 stage 必须为对象: " + path)
		return false
	var stage_dict: Dictionary = stage_raw
	for sk_raw in stage_dict.keys():
		if str(sk_raw) != "nodes":
			push_warning("故事关卡 stage 含未定义字段: " + path)
			return false
	var nodes_raw: Variant = stage_dict.get("nodes", null)
	if not (nodes_raw is Array):
		push_warning("故事关卡 stage.nodes 必须为数组: " + path)
		return false
	var nodes_arr: Array = nodes_raw
	if nodes_arr.size() < 8 or nodes_arr.size() > 42:
		push_warning("故事关卡节点数越界(%d): %s" % [nodes_arr.size(), path])
		return false

	var node_parents: Dictionary = {}
	for item_raw in nodes_arr:
		if not (item_raw is Dictionary):
			push_warning("故事关卡节点必须为对象: " + path)
			return false
		var item: Dictionary = item_raw
		for nk_raw in item.keys():
			if not (nk_raw is String) or not ALLOWED_NODE_KEYS.has(str(nk_raw)):
				push_warning("故事关卡节点含未定义字段 '%s': %s" % [str(nk_raw), path])
				return false
		var nid_raw: Variant = item.get("id", null)
		if not (nid_raw is String) or not _is_valid_node_id(str(nid_raw)):
			push_warning("故事关卡节点 id 非法: " + path)
			return false
		var nid: String = str(nid_raw)
		if node_shapes.has(nid):
			push_warning("故事关卡节点 id 重复 '%s': %s" % [nid, path])
			return false
		var shape_raw: Variant = item.get("shape", null)
		if not (shape_raw is String) or not ALLOWED_SHAPES.has(str(shape_raw)):
			push_warning("故事关卡节点 '%s' 形状非法: %s" % [nid, path])
			return false
		var shape_s: String = str(shape_raw)
		# 与离线检查器共用相同的五官边界，非椭球或未知值仍拒绝载入。
		if item.has("face") and (shape_s != "oval" or not (item["face"] is String) or not StoryFaces.VALID_FACES.has(item["face"])):
			push_warning("故事关卡节点 '%s' 立体五官配置非法: %s" % [nid, path])
			return false
		if not _is_vec3_num(item.get("pos", null)):
			push_warning("故事关卡节点 '%s' 缺少合法三维 pos: %s" % [nid, path])
			return false
		if item.has("parent"):
			if not (item["parent"] is String):
				push_warning("故事关卡节点 '%s' parent 必须为字符串: %s" % [nid, path])
				return false
			node_parents[nid] = str(item["parent"])

		if shape_s == "group":
			for dis_k in ["size", "mat", "color", "tex", "card", "bevel"]:
				if item.has(dis_k):
					push_warning("故事关卡 group 节点 '%s' 不应包含 '%s': %s" % [nid, dis_k, path])
					return false
		elif shape_s == "card":
			if not _validate_card_ref(item.get("tex", null), item.get("card", null), trip_ref, path):
				return false
			if item.has("mat"):
				if not (item["mat"] is String) or not ALLOWED_CARD_MATS.has(str(item["mat"])):
					push_warning("故事关卡 card 节点 '%s' 材质非法: %s" % [nid, path])
					return false
		else:
			if item.has("tex") or item.has("card"):
				push_warning("故事关卡非 card 节点 '%s' 不应设置 tex/card: %s" % [nid, path])
				return false
			var mat_raw: Variant = item.get("mat", null)
			if not (mat_raw is String) or not ALLOWED_MATS.has(str(mat_raw)):
				push_warning("故事关卡节点 '%s' 材质越出白名单: %s" % [nid, path])
				return false

		node_shapes[nid] = shape_s

	# 校对父子引用存在性、防自环及 3 层嵌套上限
	for child_raw in node_parents.keys():
		var child_id: String = str(child_raw)
		var cur_p: String = str(node_parents[child_id])
		var depth: int = 0
		while cur_p != "":
			depth += 1
			if depth > 2 or cur_p == child_id or not node_shapes.has(cur_p):
				push_warning("故事关卡节点 '%s' 父级引用非法或嵌套超限: %s" % [child_id, path])
				return false
			cur_p = str(node_parents.get(cur_p, ""))

	return true


func _validate_step_goal(verb: String, goal_raw: Variant, node_shapes: Dictionary, path: String) -> bool:
	if not (goal_raw is Dictionary):
		push_warning("故事关卡 goal 必须为对象: " + path)
		return false
	var goal: Dictionary = goal_raw
	match verb:
		"tap":
			for gk_raw in goal.keys():
				if not (gk_raw is String) or str(gk_raw) not in ["targets", "order", "taps_each", "decoys", "hit_r"]:
					push_warning("故事关卡 tap.goal 含未定义字段: " + path)
					return false
			var tgts_raw: Variant = goal.get("targets", null)
			if not (tgts_raw is Array) or (tgts_raw as Array).is_empty() or (tgts_raw as Array).size() > 4:
				push_warning("故事关卡 tap.targets 非法: " + path)
				return false
			for tid_raw in (tgts_raw as Array):
				if not (tid_raw is String) or not node_shapes.has(str(tid_raw)):
					push_warning("故事关卡 tap.targets 引用不存在节点: " + path)
					return false
			if goal.has("decoys"):
				var dec_raw: Variant = goal["decoys"]
				if not (dec_raw is Array) or (dec_raw as Array).size() > 2:
					push_warning("故事关卡 tap.decoys 非法: " + path)
					return false
				for did_raw in (dec_raw as Array):
					if not (did_raw is String) or not node_shapes.has(str(did_raw)):
						push_warning("故事关卡 tap.decoys 引用不存在节点: " + path)
						return false
			if goal.has("order") and (not (goal["order"] is String) or str(goal["order"]) not in ["any", "seq"]):
				push_warning("故事关卡 tap.order 非法: " + path)
				return false
		"drag":
			for gk_raw in goal.keys():
				if not (gk_raw is String) or str(gk_raw) not in ["items", "hit_r"]:
					push_warning("故事关卡 drag.goal 含未定义字段: " + path)
					return false
			var items_raw: Variant = goal.get("items", null)
			if not (items_raw is Array) or (items_raw as Array).is_empty() or (items_raw as Array).size() > 3:
				push_warning("故事关卡 drag.items 非法: " + path)
				return false
			for item_raw in (items_raw as Array):
				if not (item_raw is Dictionary):
					push_warning("故事关卡 drag.items 项必须为对象: " + path)
					return false
				var item: Dictionary = item_raw
				for ik_raw in item.keys():
					if not (ik_raw is String) or str(ik_raw) not in ["node", "to", "snap_r", "hide_on_drop", "drop_offset"]:
						push_warning("故事关卡 drag 项含未定义字段: " + path)
						return false
				var src_raw: Variant = item.get("node", null)
				if not (src_raw is String) or not node_shapes.has(str(src_raw)):
					push_warning("故事关卡 drag 源节点不存在: " + path)
					return false
				var to_raw: Variant = item.get("to", null)
				if to_raw is String:
					if not node_shapes.has(str(to_raw)):
						push_warning("故事关卡 drag 目标槽不存在: " + path)
						return false
				elif not _is_vec3_num(to_raw):
					push_warning("故事关卡 drag.to 非法: " + path)
					return false
		"slide":
			for gk_raw in goal.keys():
				if not (gk_raw is String) or str(gk_raw) not in ["node", "axis", "dist", "threshold", "hit_r", "follow"]:
					push_warning("故事关卡 slide.goal 含未定义字段: " + path)
					return false
			var sn_raw: Variant = goal.get("node", null)
			if not (sn_raw is String) or not node_shapes.has(str(sn_raw)):
				push_warning("故事关卡 slide.node 不存在: " + path)
				return false
			var sax_raw: Variant = goal.get("axis", null)
			if not (sax_raw is String) or not ALLOWED_SLIDE_AXES.has(str(sax_raw)):
				push_warning("故事关卡 slide.axis 非法: " + path)
				return false
			if goal.has("follow") and goal["follow"] != null:
				if not _validate_follow(goal["follow"], node_shapes, path):
					return false
		"sweep":
			for gk_raw in goal.keys():
				if not (gk_raw is String) or str(gk_raw) not in ["targets", "order", "hit_r", "mark", "mark_color"]:
					push_warning("故事关卡 sweep.goal 含未定义字段: " + path)
					return false
			var st_raw: Variant = goal.get("targets", null)
			if not (st_raw is Array) or (st_raw as Array).size() < 2 or (st_raw as Array).size() > 5:
				push_warning("故事关卡 sweep.targets 非法: " + path)
				return false
			for tid_raw in (st_raw as Array):
				if not (tid_raw is String) or not node_shapes.has(str(tid_raw)):
					push_warning("故事关卡 sweep.targets 引用不存在节点: " + path)
					return false
			if goal.has("order") and (not (goal["order"] is String) or str(goal["order"]) not in ["any", "seq"]):
				push_warning("故事关卡 sweep.order 非法: " + path)
				return false
			if goal.has("mark") and (not (goal["mark"] is String) or not ALLOWED_SWEEP_MARKS.has(str(goal["mark"]))):
				push_warning("故事关卡 sweep.mark 非法: " + path)
				return false
		"dial":
			for gk_raw in goal.keys():
				if not (gk_raw is String) or str(gk_raw) not in ["node", "axis", "from_deg", "to_deg", "steps", "hit_r", "follow"]:
					push_warning("故事关卡 dial.goal 含未定义字段: " + path)
					return false
			var dn_raw: Variant = goal.get("node", null)
			if not (dn_raw is String) or not node_shapes.has(str(dn_raw)):
				push_warning("故事关卡 dial.node 不存在: " + path)
				return false
			if goal.has("axis") and (not (goal["axis"] is String) or not ALLOWED_DIAL_AXES.has(str(goal["axis"]))):
				push_warning("故事关卡 dial.axis 非法: " + path)
				return false
			if goal.has("follow") and goal["follow"] != null:
				if not _validate_follow(goal["follow"], node_shapes, path):
					return false
		_:
			return false
	return true


func _validate_follow(follow_raw: Variant, node_shapes: Dictionary, path: String) -> bool:
	if not (follow_raw is Array) or (follow_raw as Array).size() > 3:
		push_warning("故事关卡 follow 须为长度 0..3 数组: " + path)
		return false
	for item_raw in (follow_raw as Array):
		if not (item_raw is Dictionary):
			push_warning("故事关卡 follow 项必须为对象: " + path)
			return false
		var item: Dictionary = item_raw
		for fk_raw in item.keys():
			if not (fk_raw is String) or str(fk_raw) not in ["target", "prop", "to"]:
				push_warning("故事关卡 follow 项含未定义字段: " + path)
				return false
		var tgt_raw: Variant = item.get("target", null)
		if not (tgt_raw is String) or not node_shapes.has(str(tgt_raw)):
			push_warning("故事关卡 follow.target 不存在: " + path)
			return false
		var prop_raw: Variant = item.get("prop", null)
		if not (prop_raw is String) or not ALLOWED_FOLLOW_PROPS.has(str(prop_raw)):
			push_warning("故事关卡 follow.prop 非法: " + path)
			return false
	return true


func _validate_event(ev_raw: Variant, node_shapes: Dictionary, trip_ref, path: String) -> bool:
	if not (ev_raw is Dictionary):
		push_warning("故事关卡事件必须为对象: " + path)
		return false
	var ev: Dictionary = ev_raw
	var op_raw: Variant = ev.get("op", null)
	if not (op_raw is String) or not ALLOWED_OPS.has(str(op_raw)):
		push_warning("故事关卡事件 op 越出白名单: " + path)
		return false
	var op: String = str(op_raw)
	var allowed_ev_keys: Array = _allowed_event_keys(op)
	for ek_raw in ev.keys():
		if not (ek_raw is String) or not allowed_ev_keys.has(str(ek_raw)):
			push_warning("故事关卡事件 %s 含未定义字段 '%s': %s" % [op, str(ek_raw), path])
			return false

	if op == "actor":
		var who_raw: Variant = ev.get("target", null)
		var pose_raw: Variant = ev.get("pose", null)
		if not (who_raw is String) or not ALLOWED_ACTOR_TARGETS.has(str(who_raw)):
			push_warning("故事关卡 actor.target 非法: " + path)
			return false
		if not (pose_raw is String) or not ALLOWED_ACTOR_POSES.has(str(pose_raw)):
			push_warning("故事关卡 actor.pose 非法: " + path)
			return false
		if ev.has("fx"):
			var fx_raw: Variant = ev["fx"]
			if not (fx_raw is String) or not ALLOWED_FX_KEYS.has(str(fx_raw)):
				push_warning("故事关卡 actor.fx 越出内置音效白名单: " + path)
				return false
		return true

	if op == "burst":
		var style_raw: Variant = ev.get("style", null)
		if not (style_raw is String) or not ALLOWED_BURST_STYLES.has(str(style_raw)):
			push_warning("故事关卡 burst.style 非法: " + path)
			return false
		if ev.has("target") and ev["target"] != null:
			if not (ev["target"] is String) or not node_shapes.has(str(ev["target"])):
				push_warning("故事关卡 burst.target 不存在: " + path)
				return false
		elif not _is_vec3_num(ev.get("at", null)):
			push_warning("故事关卡 burst 缺少有效 target 或 at: " + path)
			return false
		return true

	var tid_raw: Variant = ev.get("target", null)
	if not (tid_raw is String) or not node_shapes.has(str(tid_raw)):
		push_warning("故事关卡事件 %s 引用不存在节点: %s" % [op, path])
		return false
	var tid: String = str(tid_raw)

	if op == "swap_tex":
		if str(node_shapes[tid]) != "card":
			push_warning("故事关卡 swap_tex 仅可作用于 card 节点: " + path)
			return false
		if not _validate_card_ref(ev.get("tex", null), ev.get("card", null), trip_ref, path):
			return false
	elif op == "anim":
		var lp_raw: Variant = ev.get("loop", null)
		if not (lp_raw is String) or not ALLOWED_LOOPS.has(str(lp_raw)):
			push_warning("故事关卡 anim.loop 非法: " + path)
			return false

	return true


func _allowed_event_keys(op: String) -> Array:
	match op:
		"move":
			return ["op", "dur", "delay", "target", "to", "by", "arc", "ease"]
		"rotate":
			return ["op", "dur", "delay", "target", "to", "by", "ease"]
		"scale":
			return ["op", "dur", "delay", "target", "to", "ease"]
		"show", "hide":
			return ["op", "dur", "delay", "target", "pop"]
		"swap_tex":
			return ["op", "dur", "delay", "target", "tex", "card"]
		"anim":
			return ["op", "dur", "delay", "target", "loop", "amp", "speed"]
		"tint":
			return ["op", "dur", "delay", "target", "color", "glow"]
		"burst":
			return ["op", "dur", "delay", "target", "at", "style"]
		"actor":
			return ["op", "dur", "delay", "target", "pose", "fx"]
	return []


func _validate_card_ref(tex_raw: Variant, card_raw: Variant, trip_ref, path: String) -> bool:
	if not (tex_raw is String) or not ALLOWED_CARD_TEX.has(str(tex_raw)):
		push_warning("故事关卡 card.tex 越出白名单: " + path)
		return false
	if not _is_int_in(card_raw, 0, 1199):
		push_warning("故事关卡 card 编号越界: " + path)
		return false
	var tex_s: String = str(tex_raw)
	var cid: int = int(card_raw)
	if trip_ref != null:
		if tex_s == "icon" and cid < int(trip_ref.cards.size()):
			var icon_name: String = str(trip_ref.cards[cid].get("icon", ""))
			if icon_name.is_empty() or icon_name == "i2753":
				push_warning("故事关卡禁止引用占位问号图标卡 %d: %s" % [cid, path])
				return false
		elif tex_s == "illus" and cid < int(trip_ref.frames.size()):
			if trip_ref.frames[cid] == null:
				push_warning("故事关卡引用的绘本卡 %d 为空: %s" % [cid, path])
				return false
	return true


func _validate_voice_field(val: Variant, grp: int, step_card: int, allow_abstract: bool, allow_fx: bool, require_wl: bool, trip_ref, game_ref, path: String) -> bool:
	var items: Array = []
	if val is String:
		if str(val).is_empty():
			push_warning("故事关卡音频配置为空字符串: " + path)
			return false
		items.append(str(val))
	elif val is Array:
		var arr: Array = val
		if arr.is_empty() or arr.size() > 3:
			push_warning("故事关卡音频列表长度须在 1..3: " + path)
			return false
		for el in arr:
			if not (el is String) or str(el).is_empty():
				push_warning("故事关卡音频列表含非法项: " + path)
				return false
			items.append(str(el))
	else:
		push_warning("故事关卡音频配置须为字符串或长度 1..3 数组: " + path)
		return false

	var has_wl: bool = false
	for tok_raw in items:
		var tok: String = str(tok_raw)
		var expanded: Dictionary = _expand_single_audio_token(tok, grp, step_card, allow_abstract, allow_fx, trip_ref)
		if not bool(expanded["ok"]):
			push_warning("故事关卡音频键 '%s' 越出白名单或跨组引用: %s" % [tok, path])
			return false
		if bool(expanded["is_wl"]):
			has_wl = true
		var vkeys: Array = expanded["voice"]
		for vk_raw in vkeys:
			if not _has_audio_line(game_ref, str(vk_raw)):
				push_warning("故事关卡离线语音键 '%s' 不存在: %s" % [str(vk_raw), path])
				return false
	if require_wl and not has_wl:
		push_warning("故事关卡 voice.intro 缺少本组词或短句原声: " + path)
		return false
	return true


func _expand_single_audio_token(tok: String, grp: int, step_card: int, allow_abstract: bool, allow_fx: bool, trip_ref) -> Dictionary:
	if tok.is_empty():
		return {"ok": false, "is_wl": false, "voice": [], "fx": []}
	if ALLOWED_VOICE_ABSTRACT.has(tok):
		var min_c: int = grp * 4
		var max_c: int = min_c + 3
		if not allow_abstract or grp < 0 or step_card < min_c or step_card > max_c or step_card < 0 or step_card > 1199:
			return {"ok": false, "is_wl": false, "voice": [], "fx": []}
		var vlist: Array = []
		match tok:
			"word":
				vlist.append(_card_word_voice_key(step_card, trip_ref))
			"line":
				vlist.append(_card_line_voice_key(step_card, trip_ref))
			"word_line":
				vlist.append(_card_word_voice_key(step_card, trip_ref))
				vlist.append(_card_line_voice_key(step_card, trip_ref))
			"char_word":
				# 初始组 0 四卡(0..3)走 say0..say3，其余走 vc4..vc1199，不丢字音
				vlist.append(_card_char_voice_key(step_card, trip_ref))
				vlist.append(_card_word_voice_key(step_card, trip_ref))
		return {"ok": true, "is_wl": true, "voice": vlist, "fx": []}
	if _is_valid_global_voice(tok):
		return {"ok": true, "is_wl": false, "voice": [tok], "fx": []}
	var card_tok: Dictionary = _parse_card_voice_token(tok, grp)
	if not card_tok.is_empty():
		var cid: int = int(card_tok["card"])
		var ck: String = _card_word_voice_key(cid, trip_ref) if str(card_tok["kind"]) == "word" else _card_line_voice_key(cid, trip_ref)
		return {"ok": true, "is_wl": true, "voice": [ck], "fx": []}
	if allow_fx:
		var fx_key: String = _extract_fx_key(tok)
		if fx_key != "":
			return {"ok": true, "is_wl": false, "voice": [], "fx": [fx_key]}
	return {"ok": false, "is_wl": false, "voice": [], "fx": []}


func _is_valid_backdrop(bg_id: String) -> bool:
	if ALLOWED_NAMED_BACKDROPS.has(bg_id):
		return true
	if bg_id.length() == 6 and bg_id.begins_with("land"):
		var num_s: String = bg_id.substr(4, 2)
		if _is_ascii_digits(num_s):
			var n: int = int(num_s)
			return n >= 1 and n <= 30
	return false


func _is_valid_global_voice(tok: String) -> bool:
	if ALLOWED_VOICE_GLOBALS.has(tok):
		return true
	if tok.length() == 10 and tok.begins_with("far_area"):
		var num_s: String = tok.substr(8, 2)
		if _is_ascii_digits(num_s):
			var n: int = int(num_s)
			return n >= 0 and n <= 29
	return false


func _extract_fx_key(tok: String) -> String:
	if ALLOWED_FX_KEYS.has(tok):
		return tok
	if tok.begins_with("fx:"):
		var raw_fx: String = tok.substr(3)
		if ALLOWED_FX_KEYS.has(raw_fx):
			return raw_fx
	return ""


func _parse_card_voice_token(tok: String, grp: int) -> Dictionary:
	if grp < 0 or grp > 299:
		return {}
	var kind: String = ""
	var num_s: String = ""
	if tok.begins_with("card_word:"):
		kind = "word"
		num_s = tok.substr(10)
	elif tok.begins_with("card_line:"):
		kind = "line"
		num_s = tok.substr(10)
	else:
		return {}
	if not _is_ascii_digits(num_s) or num_s.length() > 6:
		return {}
	var cid: int = int(num_s)
	var min_card: int = grp * 4
	var max_card: int = min_card + 3
	if cid < min_card or cid > max_card or cid < 0 or cid > 1199:
		return {}
	return {"kind": kind, "card": cid}


func _card_char_voice_key(cid: int, trip_ref) -> String:
	if trip_ref != null:
		return str(trip_ref.char_key(cid))
	return ("say%d" % cid) if cid < 4 else ("vc%d" % cid)


func _card_word_voice_key(cid: int, trip_ref) -> String:
	if trip_ref != null:
		return str(trip_ref.word_key(cid))
	return "vw%d" % cid


func _card_line_voice_key(cid: int, trip_ref) -> String:
	if trip_ref != null:
		return str(trip_ref.line_key(cid))
	return "vs%d" % cid


func _has_audio_line(game_ref, key: String) -> bool:
	if key.is_empty():
		return false
	if game_ref == null or game_ref.audio == null:
		return true
	var lines_raw: Variant = game_ref.audio.lines
	if not (lines_raw is Dictionary) or (lines_raw as Dictionary).is_empty():
		return true
	return (lines_raw as Dictionary).has(key)


func _is_int_in(val: Variant, lo: int, hi: int) -> bool:
	if typeof(val) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var f: float = float(val)
	if is_nan(f) or is_inf(f) or f != floorf(f):
		return false
	return f >= float(lo) and f <= float(hi)


func _is_vec3_num(val: Variant) -> bool:
	if not (val is Array):
		return false
	var arr: Array = val
	if arr.size() != 3:
		return false
	for item in arr:
		if typeof(item) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		var f: float = float(item)
		if is_nan(f) or is_inf(f):
			return false
	return true


func _is_ascii_digits(s: String) -> bool:
	if s.is_empty():
		return false
	for i in range(s.length()):
		var code: int = s.unicode_at(i)
		if code < 48 or code > 57:
			return false
	return true


func _is_valid_node_id(s: String) -> bool:
	var n: int = s.length()
	if n < 2 or n > 28:
		return false
	var c0: int = s.unicode_at(0)
	if c0 < 97 or c0 > 122:
		return false
	for i in range(1, n):
		var c: int = s.unicode_at(i)
		if not ((c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95):
			return false
	return true


func _is_hex_color(s: String) -> bool:
	if s.length() != 7 or s.unicode_at(0) != 35:
		return false
	for i in range(1, 7):
		var c: int = s.unicode_at(i)
		if not ((c >= 48 and c <= 57) or (c >= 65 and c <= 70) or (c >= 97 and c <= 102)):
			return false
	return true


func _run_each_effects(sub_idx: int, hit_nid: String) -> void:
	if step_idx < 0 or step_idx >= steps.size():
		return
	var step: Dictionary = steps[step_idx]
	if not step.has("each_effects"):
		return
	var raw: Variant = step["each_effects"]
	var to_run: Array = []
	if raw is Array:
		var arr: Array = raw
		if sub_idx >= 0 and sub_idx < arr.size() and arr[sub_idx] is Array:
			to_run = arr[sub_idx]
		else:
			for el in arr:
				if el is Dictionary:
					var el_d: Dictionary = el
					var ed: Dictionary = el_d.duplicate()
					if str(ed.get("target", "")) in ["", "$item"]:
						ed["target"] = hit_nid
					to_run.append(ed)
	elif raw is Dictionary:
		var d: Dictionary = raw
		var picked: Variant = null
		if d.has(hit_nid):
			picked = d[hit_nid]
		elif d.has(str(sub_idx)):
			picked = d[str(sub_idx)]
		if picked is Array:
			to_run = picked
		elif picked is Dictionary:
			to_run = [picked]
	if not to_run.is_empty():
		scene.run_effects(to_run, bool(g.state.motion), g.audio)


func _sync_future_slots() -> void:
	# 统一由阶段入口/结束触发未来步骤槽位与光晕同步，避免首帧、重玩及换步闪烁
	if hud != null:
		hud.sync_future_slot_visibility(self, phase, step_idx)


func _host_hud(game_ref: Variant = null) -> Variant:
	var target_g: Variant = game_ref if game_ref != null else g
	if target_g != null and is_instance_valid(target_g):
		return target_g.get("hud")
	return null


func _clear_gesture_state() -> void:
	down_pos = Vector2.ZERO
	last_pos = Vector2.ZERO
	tap_down_id = ""
	tap_down_is_decoy = false
	drag_active_idx = -1
	drag_selected_idx = -1
	drag_tapped_slot_idx = -1
	drag_moved = false
	slide_start_u = 0.0
	slide_dragging = false
	slide_tapped_end = false
	slide_auto = 0
	sweep_active = false
	sweep_engaged = false
	sweep_trail.clear()
	sweep_trail_timer = 0.0
	dial_start_u = 0.0
	dial_accum_deg = 0.0
	dial_dragging = false
	dial_animating = false


func _clear_step_state() -> void:
	_clear_gesture_state()
	tap_counts.clear()
	# drag_items 与 sweep_targets 指向 level_data 内部数组，只重置引用避免清空原关卡配置
	drag_items = []
	drag_done.clear()
	drag_origins.clear()
	slide_node_id = ""
	slide_axis = "right"
	slide_axis_2d = Vector2.RIGHT
	slide_dist = 160.0
	slide_threshold = 0.55
	slide_hit_r = 84.0
	slide_u = 0.0
	slide_origin_world = Vector3.ZERO
	slide_origin_screen = Vector2.ZERO
	slide_end_screen = Vector2.ZERO
	follow_bases = []
	sweep_targets = []
	sweep_order = "any"
	sweep_hit_r = 76.0
	sweep_mark = "glow"
	sweep_mark_color = "#ffe169"
	sweep_hit.clear()
	dial_node_id = ""
	dial_axis = "z"
	dial_from_deg = 0.0
	dial_to_deg = 90.0
	dial_steps = 2
	dial_hit_r = 86.0
	dial_base_rot_deg = Vector3.ZERO
	dial_u = 0.0
	dial_target_u = 0.0
	dial_taps_done = 0


# ==============================================================================
# 公共只读查询接口（供独立验证人员编写 QA 与 adb 状态日志核验）
# ==============================================================================

func is_active() -> bool:
	return trip != null and str(trip.page) == "story" and phase != "idle"


func is_complete() -> bool:
	return phase == "finale"


func is_transitioning() -> bool:
	return phase == "transition"


func is_sweeping() -> bool:
	return phase == "step" and current_verb() == "sweep"


func is_gesture_active() -> bool:
	return (
		tap_down_id != ""
		or drag_active_idx >= 0
		or drag_tapped_slot_idx >= 0
		or slide_dragging
		or slide_tapped_end
		or dial_dragging
		or sweep_engaged
	)


func current_group() -> int:
	return group_id


func current_area() -> int:
	return area_id


func current_step() -> int:
	return step_idx


func current_phase() -> String:
	return phase


func current_verb() -> String:
	if phase != "step" or step_idx < 0 or step_idx >= steps.size():
		return ""
	var step: Dictionary = steps[step_idx]
	return str(step.get("verb", ""))


func current_cue() -> String:
	if phase == "finale":
		return level_title
	if step_idx < 0 or step_idx >= steps.size():
		return ""
	var step: Dictionary = steps[step_idx]
	return str(step.get("cue", ""))


func current_card() -> int:
	if step_idx < 0 or step_idx >= steps.size():
		return -1
	return _step_card(steps[step_idx])


func current_char() -> String:
	if step_idx < 0 or step_idx >= steps.size():
		return ""
	var step: Dictionary = steps[step_idx]
	return str(step.get("char", ""))


func valid_targets() -> Array:
	var out: Array = []
	if phase != "step" or step_idx < 0 or step_idx >= steps.size():
		return out
	var verb: String = current_verb()
	var goal: Dictionary = _step_goal()
	match verb:
		"tap":
			var hr: float = clampf(float(goal.get("hit_r", 78.0)), 48.0, 140.0)
			var need: int = clampi(int(goal.get("taps_each", 1)), 1, 3)
			var ord_mode: String = str(goal.get("order", "any"))
			for tid_raw in _tap_active_ids():
				var tid: String = str(tid_raw)
				var done_n: int = int(tap_counts.get(tid, 0))
				out.append({
					"id": tid,
					"verb": "tap",
					"pos": scene.node_screen_pos(tid),
					"hit_r": hr,
					"taps_each": need,
					"taps_left": maxi(0, need - done_n),
					"order": ord_mode
				})
		"drag":
			var hr: float = clampf(float(goal.get("hit_r", 80.0)), 52.0, 140.0)
			for i in range(drag_items.size()):
				if bool(drag_done[i]):
					continue
				var item: Dictionary = drag_items[i]
				var nid: String = str(item.get("node", ""))
				var sr: float = clampf(float(item.get("snap_r", 100.0)), 72.0, 140.0)
				var to_val: Variant = item.get("to", "")
				out.append({
					"id": nid,
					"item_index": i,
					"verb": "drag",
					"pos": scene.node_screen_pos(nid),
					"to": _drag_target_2d(i),
					"to_id": str(to_val) if to_val is String else "",
					"hit_r": hr,
					"snap_r": sr
				})
		"slide":
			if slide_node_id != "":
				out.append({
					"id": slide_node_id,
					"verb": "slide",
					"pos": scene.node_screen_pos(slide_node_id),
					"to": slide_end_screen,
					"axis": slide_axis,
					"dist": slide_dist,
					"threshold": slide_threshold,
					"progress": slide_u,
					"hit_r": slide_hit_r
				})
		"sweep":
			for t_raw in sweep_targets:
				var tid: String = str(t_raw)
				if bool(sweep_hit.get(tid, false)):
					continue
				out.append({
					"id": tid,
					"verb": "sweep",
					"pos": scene.node_screen_pos(tid),
					"hit_r": sweep_hit_r,
					"order": sweep_order
				})
		"dial":
			if dial_node_id != "":
				out.append({
					"id": dial_node_id,
					"verb": "dial",
					"pos": scene.node_screen_pos(dial_node_id),
					"axis": dial_axis,
					"from_deg": dial_from_deg,
					"to_deg": dial_to_deg,
					"steps": dial_steps,
					"taps_done": dial_taps_done,
					"progress": dial_u,
					"hit_r": dial_hit_r
				})
	return out


func decoy_targets() -> Array:
	var out: Array = []
	if phase != "step" or current_verb() != "tap":
		return out
	var goal: Dictionary = _step_goal()
	var hr: float = clampf(float(goal.get("hit_r", 78.0)), 48.0, 140.0)
	var decoys: Array = _array_of(goal.get("decoys", []))
	for d_raw in decoys:
		var did: String = str(d_raw)
		if scene.is_node_visible(did):
			out.append({
				"id": did,
				"pos": scene.node_screen_pos(did),
				"hit_r": hr
			})
	return out


func node_info(nid: String) -> Dictionary:
	return scene.node_info(nid)


func node_count() -> int:
	return scene.node_count()


func material_count() -> int:
	return scene.material_count()


func return_target() -> Dictionary:
	if trip == null:
		return {}
	return trip.story_return.duplicate(true)


func debug_state() -> Dictionary:
	return {
		"page": str(trip.page) if trip != null else "",
		"phase": phase,
		"area": area_id,
		"group": group_id,
		"step": step_idx,
		"verb": current_verb(),
		"card": current_card(),
		"char": current_char(),
		"cue": current_cue(),
		"complete": is_complete(),
		"targets": valid_targets(),
		"decoys": decoy_targets(),
		"nodes": node_count(),
		"materials": material_count(),
		"scenic": bool(g.audio.scenic) if g != null and g.audio != null else false,
		"return_to": return_target()
	}


func debug_status() -> String:
	var vname: String = current_verb()
	if vname == "":
		vname = "none"
	return "story_group=%d story_step=%d story_phase=%s story_verb=%s" % [group_id, step_idx, phase, vname]


# ==============================================================================
# 内部几何与数据辅助
# ==============================================================================

func _dt() -> float:
	if g != null and float(g.frame_time) > 0.0:
		return float(g.frame_time)
	return 0.016


func _step_goal() -> Dictionary:
	if step_idx < 0 or step_idx >= steps.size():
		return {}
	var step: Dictionary = steps[step_idx]
	var raw: Variant = step.get("goal", {})
	return raw if raw is Dictionary else {}


func _step_voice(step: Dictionary) -> Dictionary:
	var raw: Variant = step.get("voice", {})
	return raw if raw is Dictionary else {}


func _step_card(step: Dictionary) -> int:
	var min_card: int = maxi(0, group_id * 4)
	var max_card: int = mini(1199, min_card + 3)
	var fallback: int = clampi(min_card + clampi(step_idx, 0, 3), min_card, max_card)
	var raw_card: Variant = step.get("card", fallback)
	if _is_int_in(raw_card, min_card, max_card):
		return int(raw_card)
	return fallback


func _array_of(raw: Variant) -> Array:
	return raw if raw is Array else []


func _tap_active_ids() -> Array:
	var goal: Dictionary = _step_goal()
	var tgts: Array = _array_of(goal.get("targets", []))
	var need: int = clampi(int(goal.get("taps_each", 1)), 1, 3)
	var ord_mode: String = str(goal.get("order", "any"))
	var out: Array = []
	for t_raw in tgts:
		var tid: String = str(t_raw)
		if int(tap_counts.get(tid, 0)) < need and scene.is_node_visible(tid):
			out.append(tid)
			if ord_mode == "seq":
				break
	return out


func _tap_all_done() -> bool:
	var goal: Dictionary = _step_goal()
	var tgts: Array = _array_of(goal.get("targets", []))
	var need: int = clampi(int(goal.get("taps_each", 1)), 1, 3)
	for t_raw in tgts:
		if int(tap_counts.get(str(t_raw), 0)) < need:
			return false
	return true


func _dist_to_node(nid: String, p: Vector2) -> float:
	var pts: Array = scene.node_hit_points(nid)
	var best: float = 1e9
	for pt_raw in pts:
		var pt: Vector2 = pt_raw
		var d: float = p.distance_to(pt)
		if d < best:
			best = d
	return best


func _segment_hits_node(nid: String, a: Vector2, b: Vector2, hit_r: float) -> bool:
	if not scene.is_node_visible(nid):
		return false
	var pts: Array = scene.node_hit_points(nid)
	for pt_raw in pts:
		var pt: Vector2 = pt_raw
		var q: Vector2 = a if a == b else Geometry2D.get_closest_point_to_segment(pt, a, b)
		if q.distance_to(pt) <= hit_r:
			return true
	return false


func _pick_nearest_node(id_list: Array, p: Vector2, hit_r: float) -> String:
	var best_id: String = ""
	var best_d: float = hit_r + 1.0
	for id_raw in id_list:
		var nid: String = str(id_raw)
		if not scene.is_node_visible(nid):
			continue
		var d: float = _dist_to_node(nid, p)
		if d <= hit_r and d < best_d:
			best_d = d
			best_id = nid
	return best_id


func _drag_target_world(idx: int) -> Vector3:
	if idx < 0 or idx >= drag_items.size():
		return Vector3(640.0, 360.0, 0.0)
	var item: Dictionary = drag_items[idx]
	var to_raw: Variant = item.get("to", [640.0, 360.0, 0.0])
	var base_w: Vector3 = Vector3(640.0, 360.0, 0.0)
	var off_scale: float = 1.0
	if to_raw is String:
		var to_id: String = str(to_raw)
		if scene.nodes.has(to_id):
			base_w = scene.node_world_design_pos(to_id)
			# 节点目标已包含舞台等比缩放，偏移量按同比例缩放以保持局部落点零偏差
			off_scale = clampf(float(scene._stage_scale), 0.5, 1.5)
	elif to_raw is Array:
		var a: Array = to_raw
		if a.size() >= 3:
			base_w = Vector3(float(a[0]), float(a[1]), float(a[2]))
		elif a.size() == 2:
			base_w = Vector3(float(a[0]), float(a[1]), 0.0)
	if item.has("drop_offset") and item["drop_offset"] is Array:
		var off: Array = item["drop_offset"]
		if off.size() >= 3:
			base_w += Vector3(float(off[0]), float(off[1]), float(off[2])) * off_scale
		elif off.size() == 2:
			base_w += Vector3(float(off[0]), float(off[1]), 0.0) * off_scale
	return base_w


func _drag_target_2d(idx: int) -> Vector2:
	var w: Vector3 = _drag_target_world(idx)
	return Vector2(w.x, w.y)


func _world_to_local_design(nid: String, world_design: Vector3) -> Vector3:
	return scene.world_to_local_design(nid, world_design)


func _step_effects_move_target(nid: String) -> bool:
	if step_idx < 0 or step_idx >= steps.size():
		return false
	var step: Dictionary = steps[step_idx]
	var effs: Array = _array_of(step.get("effects", []))
	for eff_raw in effs:
		if not eff_raw is Dictionary:
			continue
		var eff: Dictionary = eff_raw
		if str(eff.get("op", "")) == "move" and str(eff.get("target", "")) == nid:
			return true
	return false


func _axis_vec2(axis_name: String) -> Vector2:
	match axis_name:
		"left":
			return Vector2.LEFT
		"up":
			return Vector2.UP
		"down":
			return Vector2.DOWN
		_:
			return Vector2.RIGHT


func _active_focus_x() -> float:
	var targets: Array = valid_targets()
	if not targets.is_empty():
		var first: Dictionary = targets[0]
		var pos: Vector2 = first["pos"]
		return pos.x
	return 640.0
