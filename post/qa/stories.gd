extends "res://qa/routes.gd"
## 故事舞台独立逻辑验收脚本，仅在 --audit --stories 运行。
## 全程通过真实屏幕触摸/拖动事件驱动并由真实引擎判定，严禁跳关或直接修改关卡状态，不使用玩家正式存档。

const VoyageScript = preload("res://src/voyage.gd")
const TEMP_SAVE_PATH: String = "user://audit-stories.json"
const MAX_STEP_ATTEMPTS: int = 24
const BATCH_YIELD_EVERY: int = 5

var trip_ref = null
var st_ref = null
var mic_stub: TestMic = TestMic.new()

var base_physical: Vector2 = Vector2(1280.0, 720.0)
var base_available: Rect2 = Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
var use_cutout: bool = false
var run_all: bool = false
var tap_only_mode: bool = false
var target_groups: Array[int] = []

var groups_passed: int = 0
var actions_passed: int = 0


func run(game: Node) -> void:
	g = game
	s = g.state
	trip_ref = g.trip
	st_ref = trip_ref.story_stage
	g.reader.backend = mic_stub

	_parse_cli_args()
	_apply_panel(base_physical, base_available)
	print("PANEL ", base_physical, " SAFE ", g.layout.safe, " origin=", g.layout.origin, " tap_only=", tap_only_mode, " targets=", target_groups.size())

	_reset_clean_session()
	g.go("home")
	tick(0.15)
	await get_tree().process_frame

	# 1. 主验收队列：默认 g000/g001/g299，--groups 指定子集，--all 逐组跑完 300 关 1200 动作
	await _run_main_queue()

	# 2. 缓存与内存预算核验
	_verify_runtime_budgets()

	# 3. 三处入口、热区防抢占与精确回原页验收
	await _verify_entries_and_returns()

	# 4. 结尾再玩、顶栏重玩、暂停防护、低动态、静音切换与宽松点按替代抽测
	await _verify_replay_motion_audio_and_fallback()

	# 5. 结尾主按钮按去向语义全分支、旧存档兼容与绝不乱发奖验收
	await _verify_learn_and_legacy_save()

	# 分屏和旋转的额外情景通过独立参数运行，常规检查只使用逻辑输入。
	if "--screen-profiles" in OS.get_cmdline_user_args():
		await _verify_screen_profiles()

	# 收尾还原现场并输出稳定可解析汇总行
	_apply_panel(base_physical, base_available)
	_cleanup_temp_save_files()
	trip_ref.save_path = ""
	g.audio.muted_test = true
	g.audio.apply_settings()
	g.go("home")
	tick(0.15)
	await get_tree().process_frame

	print("STORIES checks=%d failures=%d groups=%d actions=%d" % [checks, errors, groups_passed, actions_passed])
	get_tree().quit(0 if errors == 0 else 1)


# ==============================================================================
# 参数解析与测试环境初始化
# ==============================================================================

func _parse_cli_args() -> void:
	base_physical = Vector2(1280.0, 720.0)
	use_cutout = false
	run_all = false
	tap_only_mode = false
	target_groups.clear()

	var has_groups_arg: bool = false
	var groups_raw: String = ""
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	for arg_raw in user_args:
		var arg: String = str(arg_raw)
		if arg == "--cutout":
			use_cutout = true
		elif arg == "--all":
			run_all = true
		elif arg == "--tap-only":
			tap_only_mode = true
		elif arg.begins_with("--panel="):
			var wh_str: String = arg.trim_prefix("--panel=")
			var wh: PackedStringArray = wh_str.split("x")
			if wh.size() == 2 and wh[0].is_valid_int() and wh[1].is_valid_int():
				var pw: int = int(wh[0])
				var ph: int = int(wh[1])
				if pw >= 320 and ph >= 240:
					base_physical = Vector2(float(pw), float(ph))
				else:
					check(false, "无效的 --panel 尺寸: " + wh_str)
			else:
				check(false, "无效的 --panel 参数格式: " + wh_str)
		elif arg.begins_with("--groups="):
			has_groups_arg = true
			groups_raw = arg.trim_prefix("--groups=")

	base_available = Rect2(Vector2.ZERO, base_physical)
	if use_cutout:
		base_available = base_available.grow_individual(-96.0, -6.0, -18.0, -48.0)

	if run_all:
		for k in range(300):
			target_groups.append(k)
	elif has_groups_arg:
		var parts: PackedStringArray = groups_raw.split(",")
		for tok_raw in parts:
			var tok: String = str(tok_raw).strip_edges()
			if tok == "":
				continue
			if tok.begins_with("g") or tok.begins_with("G"):
				tok = tok.substr(1)
			if not tok.is_valid_int():
				check(false, "无效的 --groups 组号: " + str(tok_raw))
				continue
			var gid: int = int(tok)
			if gid < 0 or gid > 299:
				check(false, "越界的 --groups 组号(应为 0..299): " + str(gid))
				continue
			if not target_groups.has(gid):
				target_groups.append(gid)
		check(not target_groups.is_empty(), "--groups 参数未解析出有效组号")
	else:
		target_groups.append(0)
		target_groups.append(1)
		target_groups.append(299)


func _apply_panel(physical: Vector2, available: Rect2) -> void:
	var ratio: float = minf(physical.x / 1280.0, physical.y / 720.0)
	g.configure_frame(physical / ratio, physical, available)


func _reset_clean_session() -> void:
	s.slots = {}
	s.marks = 0
	s.recent = 0
	s.voice = true
	s.sound = true
	s.motion = true
	s.music = true
	s.intro_seen = true
	trip_ref.stamps.clear()
	trip_ref.sent.clear()
	trip_ref.stories.clear()
	trip_ref.visits.clear()
	trip_ref.schedules.clear()
	trip_ref.reviews.clear()
	trip_ref.last = 0
	trip_ref.suggest = 0
	trip_ref.book_page = 0
	trip_ref.story_return = {}
	trip_ref.save_path = ""
	g.audio.muted_test = true
	g.audio.apply_settings()


# ==============================================================================
# 问责日志与通用界面安全断言
# ==============================================================================

func _ctx(grp: int, step_no: int, verb_name: String) -> String:
	var path: String = str(st_ref.level_path(grp)) if st_ref != null else ("g%03d" % grp)
	var step_s: String = str(step_no) if step_no >= 0 else "-"
	var verb_s: String = verb_name if verb_name != "" else "-"
	return "[g%03d %s step=%s verb=%s]" % [grp, path, step_s, verb_s]


func _check_lvl(ok: bool, grp: int, step_no: int, verb_name: String, reason: String) -> void:
	check(ok, "%s %s" % [_ctx(grp, step_no, verb_name), reason])


func _assert_lvl(ok: bool, grp: int, step_no: int, verb_name: String, reason: String) -> bool:
	check(ok, "%s %s" % [_ctx(grp, step_no, verb_name), reason])
	return ok


func _verify_controls_safe(tag: String) -> void:
	var ctrl_keys: Array = g.controls.keys()
	for i in range(ctrl_keys.size()):
		var k1: String = str(ctrl_keys[i])
		var arr1: Array = g.controls[k1]
		var r1: Rect2 = arr1[0]
		check(g.layout.safe.encloses(r1), tag + " 控件超出安全区 " + k1)
		check(g.hit_control(r1.get_center()) == k1, tag + " 控件中心命中异常 " + k1)
		for j in range(i + 1, ctrl_keys.size()):
			var k2: String = str(ctrl_keys[j])
			var arr2: Array = g.controls[k2]
			var r2: Rect2 = arr2[0]
			check(not r1.intersects(r2), tag + " 控件重叠 " + k1 + "/" + k2)


func _tap_custom_rect(rect_id: String, tag: String) -> bool:
	var has_r: bool = trip_ref.rects.has(rect_id)
	check(has_r, tag + " 缺少自绘热区 " + rect_id)
	if not has_r:
		return false
	var r: Rect2 = trip_ref.rect(rect_id)
	check(g.layout.safe.encloses(r), tag + " 热区超出安全区 " + rect_id)
	check(g.hit_control(r.get_center()) == "", tag + " 热区被顶层按钮抢占 " + rect_id)
	tap(r.get_center())
	return true


# ==============================================================================
# 真实 UI 导航（不走跳关或直接改页后门）
# ==============================================================================

func _ensure_world() -> bool:
	for _guard in range(8):
		if str(g.mode) == "voyage" and str(trip_ref.page) == "world":
			return true
		if bool(g.paused) and g.controls.has("continue"):
			press("continue")
			tick(0.05)
			continue
		if str(g.mode) == "home":
			press("voyage")
			tick(0.08)
		elif str(g.mode) == "map":
			press("voyage")
			tick(0.08)
		elif str(g.mode) == "voyage":
			if g.controls.has("trip_world"):
				press("trip_world")
				tick(0.08)
			elif g.controls.has("back"):
				press("back")
				tick(0.08)
			else:
				break
		elif g.controls.has("back"):
			press("back")
			tick(0.08)
		else:
			g.go("home")
			tick(0.08)
	return str(g.mode) == "voyage" and str(trip_ref.page) == "world"


func _navigate_path(target_zone: int, target_sheet: int) -> bool:
	if str(g.mode) == "voyage" and str(trip_ref.page) == "path" and int(trip_ref.zone) == target_zone:
		if int(trip_ref.sheet) != target_sheet:
			press("trip_page_right")
			tick(0.05)
		return str(g.mode) == "voyage" and str(trip_ref.page) == "path" and int(trip_ref.zone) == target_zone and int(trip_ref.sheet) == target_sheet

	if not _ensure_world():
		return false

	var want_w_sheet: int = floori(float(target_zone) / 3.0)
	var cur_w_sheet: int = int(trip_ref.sheet)
	var cw_steps: int = posmod(want_w_sheet - cur_w_sheet, 10)
	var ccw_steps: int = posmod(cur_w_sheet - want_w_sheet, 10)
	var dir_btn: String = "trip_page_right" if cw_steps <= ccw_steps else "trip_page_left"
	var turn_n: int = mini(cw_steps, ccw_steps)
	for _t in range(turn_n):
		press(dir_btn)
		tick(0.05)

	if int(trip_ref.sheet) != want_w_sheet:
		return false

	var isle_id: String = "isle" + str(target_zone % 3)
	if not _tap_custom_rect(isle_id, "world_z%02d" % target_zone):
		return false
	tick(0.08)

	if str(g.mode) != "voyage" or str(trip_ref.page) != "path" or int(trip_ref.zone) != target_zone:
		return false

	if int(trip_ref.sheet) != target_sheet:
		press("trip_page_right")
		tick(0.05)

	return str(g.mode) == "voyage" and str(trip_ref.page) == "path" and int(trip_ref.zone) == target_zone and int(trip_ref.sheet) == target_sheet


func _enter_story_via_path(grp: int) -> bool:
	var z: int = floori(float(grp) / 10.0)
	var sh: int = 1 if (grp % 10) >= 5 else 0
	var slot: int = grp % 5
	if not _assert_lvl(_navigate_path(z, sh), grp, -1, "enter", "未能通过真实路径页导航到 zone=%d sheet=%d" % [z, sh]):
		return false

	if not _assert_lvl(bool(trip_ref.has_story(grp)), grp, -1, "load", "关卡 JSON 缺失或不可读"):
		return false

	var play_id: String = "play_hut" + str(slot)
	var hut_id: String = "hut" + str(slot)
	if not _assert_lvl(trip_ref.rects.has(play_id), grp, -1, "enter", "路径页缺少故事入口热区 " + play_id):
		return false

	var play_r: Rect2 = trip_ref.rect(play_id)
	var hut_r: Rect2 = trip_ref.rect(hut_id)
	_check_lvl(g.layout.safe.encloses(play_r), grp, -1, "enter", "故事入口热区超出安全区 " + play_id)
	_check_lvl(g.hit_control(play_r.get_center()) == "", grp, -1, "enter", "故事入口热区被顶层按钮抢占 " + play_id)
	_check_lvl(not play_r.has_point(hut_r.get_center()), grp, -1, "enter", "故事圆章遮挡了小屋中心 " + hut_id)

	tap(play_r.get_center())
	tick(0.1)

	var entered: bool = (
		str(g.mode) == "voyage"
		and str(trip_ref.page) == "story"
		and bool(st_ref.is_active())
		and int(st_ref.current_group()) == grp
	)
	return _assert_lvl(entered, grp, -1, "enter", "点击 " + play_id + " 后未能进入对应故事舞台")


# ==============================================================================
# 主队列验收（支持 --all 300 关 1200 动作与 --groups 子集）
# ==============================================================================

func _run_main_queue() -> void:
	for idx in range(target_groups.size()):
		var grp: int = target_groups[idx]
		var z: int = floori(float(grp) / 10.0)
		var sh: int = 1 if (grp % 10) >= 5 else 0
		if _enter_story_via_path(grp):
			var deep: bool = (idx < 3) or (idx == target_groups.size() - 1)
			var ok: bool = _play_loaded_story(grp, tap_only_mode, true, deep)
			if ok:
				groups_passed += 1
			# 无论单关成功或失败，均通过真实 back 退出回原 path 页继续后续关卡
			if str(g.mode) == "voyage" and str(trip_ref.page) == "story" and g.controls.has("back"):
				press("back")
				tick(0.08)
				_check_lvl(
					str(g.mode) == "voyage"
					and str(trip_ref.page) == "path"
					and int(trip_ref.zone) == z
					and int(trip_ref.sheet) == sh,
					grp,
					-1,
					"return",
					"从故事页返回后未回到原 path(zone=%d, sheet=%d)，实际 page=%s zone=%d sheet=%d" % [z, sh, str(trip_ref.page), int(trip_ref.zone), int(trip_ref.sheet)]
				)
		if (idx + 1) % BATCH_YIELD_EVERY == 0:
			await get_tree().process_frame
	await get_tree().process_frame


# ==============================================================================
# 单关 4 步状态机、3D 生效、目标安全与因果转变验收
# ==============================================================================

func _play_loaded_story(grp: int, use_tap_only: bool, count_actions: bool, deep_checks: bool) -> bool:
	# 确保至少推进一次渲染帧，完成 stage.rebuild() -> story_stage.make() -> build_3d()
	tick(0.05)

	var ok_all: bool = true
	var expect_area: int = floori(float(grp) / 10.0) + 1
	ok_all = _assert_lvl(bool(st_ref.is_active()), grp, 0, "init", "故事舞台未激活") and ok_all
	ok_all = _assert_lvl(int(st_ref.current_group()) == grp, grp, 0, "init", "关卡号不匹配") and ok_all
	ok_all = _assert_lvl(int(st_ref.current_area()) == expect_area, grp, 0, "init", "主题岛编号不匹配，期望 %d 实际 %d" % [expect_area, int(st_ref.current_area())]) and ok_all
	ok_all = _assert_lvl(str(st_ref.current_phase()) == "step" and int(st_ref.current_step()) == 0, grp, 0, "init", "初始阶段异常 phase=%s step=%d" % [str(st_ref.current_phase()), int(st_ref.current_step())]) and ok_all
	ok_all = _assert_lvl(not bool(st_ref.is_complete()), grp, 0, "init", "初始状态不应为已完成") and ok_all
	ok_all = _assert_lvl(not bool(g.audio.scenic), grp, 0, "init", "故事互动期不应开启背景乐") and ok_all

	# 运行时 3D 场景与引擎公开状态校验
	ok_all = _assert_lvl(int(st_ref.node_count()) >= 8, grp, 0, "init", "3D 节点数不足 8 个，实际 %d" % int(st_ref.node_count())) and ok_all
	ok_all = _assert_lvl(int(st_ref.material_count()) > 0, grp, 0, "init", "3D 材质实例数为 0") and ok_all
	ok_all = _assert_lvl(str(g.stage.kit.get("story_kind", "")) == "story" and int(g.stage.kit.get("story_group", -1)) == grp, grp, 0, "init", "stage.kit 未记录当前故事场景") and ok_all
	var root_valid: bool = st_ref.scene.root_node != null and is_instance_valid(st_ref.scene.root_node) and st_ref.scene.root_node.is_inside_tree()
	ok_all = _assert_lvl(root_valid and int(st_ref.scene.built_group) == grp, grp, 0, "init", "3D 根节点未挂入场景树或组号不符") and ok_all
	ok_all = _assert_lvl(st_ref.scene.burst_pool.size() == 16, grp, 0, "init", "3D 粒子池槽位数不是 16") and ok_all
	ok_all = _assert_lvl(str(g.stage.background_id) == str(st_ref.scene.backdrop_id), grp, 0, "init", "舞台背景与关卡声明不一致") and ok_all

	var dbg_state: Dictionary = st_ref.debug_state()
	ok_all = _assert_lvl(str(dbg_state.get("page", "")) == "story" and int(dbg_state.get("group", -1)) == grp, grp, 0, "init", "debug_state 异常") and ok_all
	ok_all = _assert_lvl(str(st_ref.debug_status()).find("story_group=%d story_step=0 story_phase=step" % grp) >= 0, grp, 0, "init", "debug_status 格式不符: " + str(st_ref.debug_status())) and ok_all

	ok_all = _assert_lvl(g.controls.has("back") and g.controls.has("trip_story_restart") and g.controls.has("trip_listen") and g.controls.has("settings"), grp, 0, "init", "顶栏常驻按钮缺失") and ok_all
	ok_all = _assert_lvl(not g.controls.has("trip_story_again") and not g.controls.has("trip_story_learn"), grp, 0, "init", "未通关前不应露出底栏收尾双钮") and ok_all
	if deep_checks:
		_verify_controls_safe("story_g%03d_init" % grp)

	var node_ids: Array[String] = _collect_node_ids()
	var level_changed: Dictionary = {}

	for step_no in range(4):
		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			_check_lvl(false, grp, step_no, str(st_ref.current_verb()), "未处于预期步骤，实际 phase=%s step=%d" % [str(st_ref.current_phase()), int(st_ref.current_step())])
			return false

		var verb: String = str(st_ref.current_verb())
		var valid_verb: bool = verb in ["tap", "drag", "slide", "sweep", "dial"]
		if not _assert_lvl(valid_verb, grp, step_no, verb, "非法动作类型"):
			return false

		_check_lvl(not bool(g.audio.scenic), grp, step_no, verb, "步骤互动期间背景乐应保持关闭")
		_check_lvl(int(st_ref.current_card()) == grp * 4 + step_no, grp, step_no, verb, "步骤字卡号与组号不符，实际 %d" % int(st_ref.current_card()))
		_check_lvl(str(st_ref.current_char()) != "" and str(st_ref.current_cue()) != "", grp, step_no, verb, "单字或口语提示为空")

		var targets: Array = st_ref.valid_targets()
		if not _assert_lvl(not targets.is_empty(), grp, step_no, verb, "valid_targets() 为空，无法驱动交互"):
			return false

		# 校验全部当前目标的可见性、3D 节点同步与屏幕安全区
		if not _verify_targets_visible_and_safe(grp, step_no, verb, targets):
			ok_all = false

		# 步前全节点快照，用于验证本步完成后的持久 3D 因果改变
		var before_snap: Dictionary = _snapshot_nodes(node_ids)

		# 若为 tap 且存在干扰项，先点击干扰项确认不报错、不推进步骤
		if verb == "tap":
			var decoys: Array = st_ref.decoy_targets()
			if not decoys.is_empty():
				_verify_decoy_tap(grp, step_no, targets, decoys)

		# 深度校验时，在 sweep 步测试平板边缘手掌同时握持不阻断连划
		var palm_held: bool = false
		var palm_pos: Vector2 = Vector2(g.layout.safe.position.x + 22.0, 367.0)
		if deep_checks and not use_tap_only and verb == "sweep":
			touch(palm_pos, true, 4)
			palm_held = true

		var step_driven: bool = _drive_step_input(grp, step_no, verb, use_tap_only)

		if palm_held:
			touch(palm_pos, false, 4)

		if not step_driven:
			return false

		# 等待单步完成后的 transition 过渡收束（有界等待，严禁无限循环）
		if str(st_ref.current_phase()) == "transition":
			var wait_limit: float = 2.6 if bool(s.motion) else 0.8
			var settled: bool = _wait_leave_phase("transition", wait_limit)
			if not _assert_lvl(settled, grp, step_no, verb, "等待 transition 过渡超时（>%.1fs）" % wait_limit):
				return false

		# 核验步骤确实由引擎推进到下一步或 finale
		if step_no < 3:
			var next_ok: bool = str(st_ref.current_phase()) == "step" and int(st_ref.current_step()) == step_no + 1
			if not _assert_lvl(next_ok, grp, step_no, verb, "过渡后未推进至 step=%d，实际 phase=%s step=%d" % [step_no + 1, str(st_ref.current_phase()), int(st_ref.current_step())]):
				return false
		else:
			var fin_ok: bool = str(st_ref.current_phase()) == "finale" and int(st_ref.current_step()) == 4 and bool(st_ref.is_complete())
			if not _assert_lvl(fin_ok, grp, step_no, verb, "第 4 步完成后未进入 finale，实际 phase=%s step=%d" % [str(st_ref.current_phase()), int(st_ref.current_step())]):
				return false

		# 推一帧同步 3D 变换后校验本步真实持久 3D 因果改变
		tick(0.05)
		var after_snap: Dictionary = _snapshot_nodes(node_ids)
		var step_changed: Array[String] = _diff_causal_nodes(before_snap, after_snap)
		if step_changed.is_empty():
			var glow_only: Array[String] = _diff_glow_nodes(before_snap, after_snap)
			var causal_msg: String = "本步完成后仅发生发光变化(%s)，缺少实质 3D 几何/显隐/动画/贴图转变" % str(glow_only) if not glow_only.is_empty() else "本步完成后未检测到任何持久 3D 状态改变（位置/旋转/缩放/显隐/动画/贴图均未变）"
			ok_all = _assert_lvl(false, grp, step_no, verb, causal_msg) and ok_all
		else:
			ok_all = _assert_lvl(true, grp, step_no, verb, "本步已触发持久 3D 因果改变") and ok_all
		for cid in step_changed:
			level_changed[cid] = true
			_verify_3d_pivot_synced(grp, step_no, verb, cid, after_snap[cid])

		if count_actions:
			actions_passed += 1

	# 通关 finale 完整校验
	tick(0.1)
	ok_all = _assert_lvl(bool(st_ref.is_complete()) and str(st_ref.current_phase()) == "finale" and int(st_ref.current_step()) == 4, grp, 4, "finale", "未正确停留在 finale 庆祝态") and ok_all
	ok_all = _assert_lvl(bool(g.audio.scenic), grp, 4, "finale", "通关 finale 应开启背景乐标志 scenic") and ok_all
	ok_all = _assert_lvl(bool(trip_ref.story_done(grp)), grp, 4, "finale", "通关后未记录 stories 完成标记") and ok_all
	ok_all = _assert_lvl(g.controls.has("trip_story_again") and g.controls.has("trip_story_learn"), grp, 4, "finale", "通关底栏缺少再玩一次或主去向按钮") and ok_all
	if g.controls.has("trip_story_learn"):
		var learn_arr: Array = g.controls["trip_story_learn"]
		var expect_meta: Dictionary = _expected_story_next_meta(grp)
		var expect_label: String = str(expect_meta["label"])
		var expect_icon: String = str(expect_meta["icon"])
		var actual_label: String = str(learn_arr[1]) if learn_arr.size() > 1 else ""
		var actual_icon: String = str(learn_arr[2]) if learn_arr.size() > 2 else ""
		ok_all = _assert_lvl(actual_label == expect_label, grp, 4, "finale", "右按钮文案异常，期望 %s 实际 %s" % [expect_label, actual_label]) and ok_all
		ok_all = _assert_lvl(actual_icon == expect_icon, grp, 4, "finale", "右按钮图标异常，期望 %s 实际 %s" % [expect_icon, actual_icon]) and ok_all
	ok_all = _assert_lvl(level_changed.size() >= 4, grp, 4, "finale", "整关 4 步累计实质改变的 3D 节点数不足 4 个，实际 %d" % level_changed.size()) and ok_all
	if deep_checks:
		_verify_controls_safe("story_g%03d_finale" % grp)

	return ok_all


func _expected_story_next_meta(grp: int) -> Dictionary:
	# 所有小屋都只看对应四枚邮票与本组投递。不要用被测方法推算预期值。
	var base_card: int = grp * 4
	var got_cnt: int = 0
	for j in range(4):
		var ch_key: String = str(trip_ref.cards[base_card + j].c)
		if trip_ref.stamps.has(ch_key):
			got_cnt += 1
	if got_cnt < 4:
		return {"label": "去认字", "icon": "next"}
	var grp_key: String = str(trip_ref.groups[grp].letters)
	if not trip_ref.sent.has(grp_key):
		return {"label": "去投递", "icon": "mail"}
	return {"label": "回选字", "icon": "next"}


func _verify_targets_visible_and_safe(grp: int, step_no: int, verb: String, targets: Array) -> bool:
	var ok: bool = true
	for t_raw in targets:
		var tgt: Dictionary = t_raw
		var nid: String = str(tgt.get("id", ""))
		var info: Dictionary = st_ref.node_info(nid)
		ok = _assert_lvl(bool(info.get("exists", false)), grp, step_no, verb, "目标节点不存在: " + nid) and ok
		ok = _assert_lvl(bool(info.get("visible", false)), grp, step_no, verb, "目标节点不可见: " + nid) and ok
		if st_ref.scene.nodes.has(nid):
			var rec: Dictionary = st_ref.scene.nodes[nid]
			var piv_raw: Variant = rec.get("pivot", null)
			var piv_ok: bool = piv_raw is Node3D and is_instance_valid(piv_raw) and (piv_raw as Node3D).is_visible_in_tree()
			ok = _assert_lvl(piv_ok, grp, step_no, verb, "目标 3D 枢轴在场景树中不可见: " + nid) and ok

		var pos: Vector2 = tgt["pos"]
		ok = _assert_lvl(g.layout.safe.has_point(pos), grp, step_no, verb, "目标 %s 位置 %s 超出屏幕安全区 %s" % [nid, str(pos), str(g.layout.safe)]) and ok
		ok = _assert_lvl(g.hit_control(pos) == "", grp, step_no, verb, "目标 %s 位置 %s 被顶层控件 %s 抢占" % [nid, str(pos), str(g.hit_control(pos))]) and ok
		var in_play_zone: bool = pos.x >= 220.0 and pos.x <= 1060.0 and pos.y >= 120.0 and pos.y <= 575.0
		ok = _assert_lvl(in_play_zone, grp, step_no, verb, "目标 %s 位置 %s 落入禁区(顶栏/底栏/角色区)" % [nid, str(pos)]) and ok

		if verb in ["drag", "slide"] and tgt.has("to") and tgt["to"] is Vector2:
			var dst: Vector2 = tgt["to"]
			ok = _assert_lvl(g.layout.safe.has_point(dst), grp, step_no, verb, "目标 %s 落点 %s 超出屏幕安全区" % [nid, str(dst)]) and ok
			var dst_in_zone: bool = dst.x >= 220.0 and dst.x <= 1060.0 and dst.y >= 120.0 and dst.y <= 575.0
			ok = _assert_lvl(dst_in_zone, grp, step_no, verb, "目标 %s 落点 %s 落入禁区" % [nid, str(dst)]) and ok
	return ok


func _verify_decoy_tap(grp: int, step_no: int, targets: Array, decoys: Array) -> void:
	var decoy: Dictionary = decoys[0]
	var did: String = str(decoy.get("id", ""))
	var dpos: Vector2 = decoy["pos"]
	var hr: float = float(decoy.get("hit_r", 78.0))
	var dinfo: Dictionary = st_ref.node_info(did)
	_check_lvl(bool(dinfo.get("visible", false)), grp, step_no, "tap", "干扰项不可见: " + did)
	_check_lvl(g.layout.safe.has_point(dpos), grp, step_no, "tap", "干扰项超出安全区: " + did)

	# 寻找不会落入任何有效目标命中半径内的安全干扰点击点
	var tap_pt: Vector2 = dpos
	var clear_of_targets: bool = _point_far_from_targets(tap_pt, targets, hr + 2.0)
	if not clear_of_targets:
		var nearest_t: Vector2 = targets[0]["pos"]
		var best_d: float = 1e9
		for t_raw in targets:
			var td: Dictionary = t_raw
			var tp: Vector2 = td["pos"]
			var dist_t: float = dpos.distance_to(tp)
			if dist_t < best_d:
				best_d = dist_t
				nearest_t = tp
		var away: Vector2 = (dpos - nearest_t).normalized()
		if away.length_squared() < 0.1:
			away = Vector2.RIGHT
		var shifted: Vector2 = dpos + away * minf(hr * 0.55, 36.0)
		if g.layout.safe.has_point(shifted) and g.hit_control(shifted) == "" and _point_far_from_targets(shifted, targets, hr + 2.0):
			tap_pt = shifted
			clear_of_targets = true

	if clear_of_targets and g.layout.safe.has_point(tap_pt) and g.hit_control(tap_pt) == "":
		tap(tap_pt)
		tick(0.05)
		_check_lvl(
			str(st_ref.current_phase()) == "step" and int(st_ref.current_step()) == step_no,
			grp,
			step_no,
			"tap",
			"点击干扰项 %s 后意外推进了步骤" % did
		)


func _point_far_from_targets(pt: Vector2, targets: Array, min_dist: float) -> bool:
	for t_raw in targets:
		var td: Dictionary = t_raw
		var tp: Vector2 = td["pos"]
		if pt.distance_to(tp) <= min_dist:
			return false
	return true


# ==============================================================================
# 5 种动作真实屏幕手势计算与宽松点按替代驱动（完全按引擎公开状态计算，零硬编码）
# ==============================================================================

func _drive_step_input(grp: int, step_no: int, verb: String, use_tap_only: bool) -> bool:
	match verb:
		"tap":
			return _drive_tap(grp, step_no)
		"drag":
			return _drive_drag(grp, step_no, use_tap_only)
		"slide":
			return _drive_slide(grp, step_no, use_tap_only)
		"sweep":
			return _drive_sweep(grp, step_no, use_tap_only)
		"dial":
			return _drive_dial(grp, step_no, use_tap_only)
	return _assert_lvl(false, grp, step_no, verb, "未知动作类型")


func _drive_tap(grp: int, step_no: int) -> bool:
	for _attempt in range(MAX_STEP_ATTEMPTS):
		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		var tgts: Array = st_ref.valid_targets()
		if tgts.is_empty():
			break
		var tgt: Dictionary = tgts[0]
		var nid: String = str(tgt.get("id", ""))
		var pos: Vector2 = tgt["pos"]
		var before_left: int = int(tgt.get("taps_left", 1))
		var before_cnt: int = tgts.size()

		tap(pos)
		tick(0.05)

		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		var after_tgts: Array = st_ref.valid_targets()
		var progressed: bool = after_tgts.size() < before_cnt
		if not progressed and not after_tgts.is_empty():
			var first_after: Dictionary = after_tgts[0]
			if str(first_after.get("id", "")) != nid or int(first_after.get("taps_left", before_left)) < before_left:
				progressed = true
		if not progressed:
			return _assert_lvl(false, grp, step_no, "tap", "轻点目标 %s(%s) 未减少剩余次数，可能未命中" % [nid, str(pos)])

	return _assert_lvl(
		str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no,
		grp,
		step_no,
		"tap",
		"超过最大点按次数上限(%d)仍未完成本步" % MAX_STEP_ATTEMPTS
	)


func _drive_drag(grp: int, step_no: int, use_tap_only: bool) -> bool:
	for _attempt in range(MAX_STEP_ATTEMPTS):
		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		var tgts: Array = st_ref.valid_targets()
		if tgts.is_empty():
			break
		var tgt: Dictionary = tgts[0]
		var nid: String = str(tgt.get("id", ""))
		var src: Vector2 = tgt["pos"]
		var dst: Vector2 = tgt["to"]
		var before_cnt: int = tgts.size()

		if use_tap_only:
			# 少儿宽松点选替代：轻点源物体自动沿弧线飞入目标槽
			tap(src)
			tick(0.32 if bool(s.motion) else 0.05)
		else:
			# 真实多段屏幕拖放手势
			touch(src, true)
			move(src.lerp(dst, 0.25))
			move(src.lerp(dst, 0.55))
			move(src.lerp(dst, 0.85))
			move(dst)
			touch(dst, false)
			tick(0.05)

		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		var after_tgts: Array = st_ref.valid_targets()
		if after_tgts.size() >= before_cnt:
			return _assert_lvl(false, grp, step_no, "drag", "拖放目标 %s(%s -> %s, tap_only=%s) 后未完成吸附" % [nid, str(src), str(dst), str(use_tap_only)])

	return _assert_lvl(
		str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no,
		grp,
		step_no,
		"drag",
		"超过最大拖放次数上限(%d)仍未完成本步" % MAX_STEP_ATTEMPTS
	)


func _drive_slide(grp: int, step_no: int, use_tap_only: bool) -> bool:
	var tgts: Array = st_ref.valid_targets()
	if tgts.is_empty():
		return _assert_lvl(false, grp, step_no, "slide", "无有效滑动目标")
	var tgt: Dictionary = tgts[0]
	var nid: String = str(tgt.get("id", ""))
	var src: Vector2 = tgt["pos"]
	var dst: Vector2 = tgt["to"]
	var thresh: float = float(tgt.get("threshold", 0.55))

	if use_tap_only:
		# 少儿宽松点选替代：交替验证轻点推拉物体与轻点终点信标自动顺滑到位
		var tap_end_ok: bool = ((grp + step_no) % 2 == 1) and g.layout.safe.has_point(dst) and g.hit_control(dst) == ""
		tap(dst if tap_end_ok else src)
	else:
		# 真实屏幕推拉手势：滑过阈值(>= max(0.88, thresh + 0.12))，不依赖短位移点击兜底
		var frac: float = clampf(maxf(0.88, thresh + 0.14), 0.85, 0.96)
		var end_pt: Vector2 = _clamp_to_safe(src.lerp(dst, frac))
		touch(src, true)
		move(_clamp_to_safe(src.lerp(end_pt, 0.45)))
		move(_clamp_to_safe(src.lerp(end_pt, 0.80)))
		move(end_pt)
		touch(end_pt, false)

	var done: bool = _wait_leave_step(step_no, 1.2)
	return _assert_lvl(done, grp, step_no, "slide", "滑动目标 %s(%s -> %s, tap_only=%s) 未触发过关，progress=%.2f" % [nid, str(src), str(dst), str(use_tap_only), float(st_ref.slide_u)])


func _drive_sweep(grp: int, step_no: int, use_tap_only: bool) -> bool:
	if use_tap_only:
		# 少儿宽松点选替代：逐个轻点每个连划目标
		for _attempt in range(MAX_STEP_ATTEMPTS):
			if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
				return true
			var tap_tgts: Array = st_ref.valid_targets()
			if tap_tgts.is_empty():
				break
			var tap_before_cnt: int = tap_tgts.size()
			var tap_tgt: Dictionary = tap_tgts[0]
			var tap_nid: String = str(tap_tgt.get("id", ""))
			var tap_pos: Vector2 = tap_tgt["pos"]
			tap(tap_pos)
			tick(0.05)
			if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
				return true
			if st_ref.valid_targets().size() >= tap_before_cnt:
				return _assert_lvl(false, grp, step_no, "sweep", "宽松点按连划目标 %s(%s) 未命中" % [tap_nid, str(tap_pos)])
		return _assert_lvl(str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no, grp, step_no, "sweep", "宽松点按连划超限未完成")

	# 真实一笔连划手势（按 valid_targets 顺序连续划过，天然兼容 order == "seq" 与 "any"）
	for _pass in range(4):
		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		var tgts: Array = st_ref.valid_targets()
		if tgts.is_empty():
			break
		var before_cnt: int = tgts.size()
		var p0: Vector2 = tgts[0]["pos"]
		touch(p0, true)
		var prev_p: Vector2 = p0
		for i in range(1, tgts.size()):
			var cur_p: Vector2 = tgts[i]["pos"]
			move(prev_p.lerp(cur_p, 0.5))
			move(cur_p)
			prev_p = cur_p
		touch(prev_p, false)
		tick(0.05)

		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		if st_ref.valid_targets().size() >= before_cnt:
			return _assert_lvl(false, grp, step_no, "sweep", "一笔连划未命中任何目标，剩余 %d 个" % before_cnt)

	return _assert_lvl(str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no, grp, step_no, "sweep", "连划后仍有未命中目标")


func _drive_dial(grp: int, step_no: int, use_tap_only: bool) -> bool:
	var tgts: Array = st_ref.valid_targets()
	if tgts.is_empty():
		return _assert_lvl(false, grp, step_no, "dial", "无有效拨转目标")
	var tgt: Dictionary = tgts[0]
	var nid: String = str(tgt.get("id", ""))
	var center_p: Vector2 = tgt["pos"]
	var axis: String = str(tgt.get("axis", "z"))
	var from_deg: float = float(tgt.get("from_deg", 0.0))
	var to_deg: float = float(tgt.get("to_deg", 90.0))
	var steps_n: int = maxi(1, int(tgt.get("steps", 2)))
	var hit_r: float = float(tgt.get("hit_r", 86.0))

	if use_tap_only:
		# 少儿宽松点选替代：分段轻点 steps_n 次到位
		for _k in range(steps_n + 2):
			if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
				return true
			tap(center_p)
			var wait_each: float = 0.45 if bool(s.motion) else 0.05
			var elapsed_w: float = 0.0
			while elapsed_w < wait_each:
				tick(0.05)
				elapsed_w += 0.05
				if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
					return true
				if not bool(st_ref.dial_animating):
					break
		return _assert_lvl(
			str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no,
			grp,
			step_no,
			"dial",
			"宽松点按拨转目标 %s 未完成，progress=%.2f" % [nid, float(st_ref.dial_u)]
		)

	var span: float = to_deg - from_deg
	if axis == "y":
		# 绕 Y 轴水平拨转：按引擎真实公式 drag_span = max(110, |span| * 1.4) 计算超过 0.60 阈值的水平位移
		var sgn: float = 1.0 if span >= 0.0 else -1.0
		var drag_span: float = maxf(110.0, absf(span) * 1.4)
		var need_dx: float = drag_span * 0.88
		var start_p: Vector2 = center_p
		if not g.layout.safe.has_point(start_p + Vector2(sgn * need_dx, 0.0)):
			var back_off: float = minf(hit_r * 0.55, 42.0)
			var cand_start: Vector2 = center_p - Vector2(sgn * back_off, 0.0)
			if g.layout.safe.has_point(cand_start) and g.hit_control(cand_start) == "":
				start_p = cand_start
		var end_p: Vector2 = _clamp_to_safe(start_p + Vector2(sgn * need_dx, 0.0))
		touch(start_p, true)
		for seg_y in range(1, 7):
			move(start_p.lerp(end_p, float(seg_y) / 6.0))
		touch(end_p, false)
	else:
		# 绕 Z 轴沿圆弧分段旋转，自动选安全半径与起始相位避开顶栏/安全区边界
		var arc_cfg: Dictionary = _pick_safe_dial_arc(center_p, hit_r, from_deg, to_deg)
		var rad: float = float(arc_cfg["rad"])
		var a_start: float = float(arc_cfg["a0"])
		var a_span: float = deg_to_rad(span) * 0.92
		var p_start: Vector2 = center_p + Vector2(cos(a_start), sin(a_start)) * rad
		touch(p_start, true)
		var seg_count: int = 14
		var last_pt: Vector2 = p_start
		for seg_z in range(1, seg_count + 1):
			var ang: float = a_start + a_span * (float(seg_z) / float(seg_count))
			last_pt = _clamp_to_safe(center_p + Vector2(cos(ang), sin(ang)) * rad)
			move(last_pt)
		touch(last_pt, false)

	var done: bool = _wait_leave_step(step_no, 1.2)
	return _assert_lvl(done, grp, step_no, "dial", "拨转目标 %s(axis=%s %.1f->%.1f) 未触发过关，progress=%.2f" % [nid, axis, from_deg, to_deg, float(st_ref.dial_u)])


func _pick_safe_dial_arc(center_p: Vector2, hit_r: float, from_deg: float, to_deg: float) -> Dictionary:
	var a_span: float = deg_to_rad(to_deg - from_deg) * 0.92
	var radii: Array[float] = []
	radii.append(clampf(hit_r * 0.65, 36.0, 62.0))
	radii.append(clampf(hit_r * 0.48, 28.0, 44.0))
	radii.append(26.0)
	var offsets: Array[float] = []
	offsets.append(0.0)
	offsets.append(PI * 0.5)
	offsets.append(PI)
	offsets.append(-PI * 0.5)
	offsets.append(PI * 0.25)
	offsets.append(-PI * 0.25)
	var base_a0: float = deg_to_rad(from_deg)
	for rad in radii:
		for off in offsets:
			var a0: float = base_a0 + off
			var p0: Vector2 = center_p + Vector2(cos(a0), sin(a0)) * rad
			if not g.layout.safe.has_point(p0) or g.hit_control(p0) != "":
				continue
			var all_inside: bool = true
			for k in range(1, 9):
				var ak: float = a0 + a_span * (float(k) / 8.0)
				var pk: Vector2 = center_p + Vector2(cos(ak), sin(ak)) * rad
				if not g.layout.safe.has_point(pk):
					all_inside = false
					break
			if all_inside:
				return {"rad": rad, "a0": a0}
	return {"rad": 26.0, "a0": base_a0}


func _clamp_to_safe(p: Vector2) -> Vector2:
	var sf: Rect2 = g.layout.safe
	return Vector2(
		clampf(p.x, sf.position.x + 2.0, sf.end.x - 2.0),
		clampf(p.y, sf.position.y + 2.0, sf.end.y - 2.0)
	)


func _wait_leave_phase(phase_name: String, max_secs: float) -> bool:
	var loops: int = ceili(max_secs / 0.05)
	for _i in range(loops):
		if str(st_ref.current_phase()) != phase_name:
			return true
		tick(0.05)
	return str(st_ref.current_phase()) != phase_name


func _wait_leave_step(step_no: int, max_secs: float) -> bool:
	var loops: int = ceili(max_secs / 0.05)
	for _i in range(loops):
		if str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no:
			return true
		tick(0.05)
	return str(st_ref.current_phase()) != "step" or int(st_ref.current_step()) != step_no


# ==============================================================================
# 3D 因果快照与运行时场景树同步核验
# ==============================================================================

func _collect_node_ids() -> Array[String]:
	var ids: Array[String] = []
	var stage_raw: Variant = st_ref.level_data.get("stage", {})
	if stage_raw is Dictionary:
		var stage_dict: Dictionary = stage_raw
		var list_raw: Variant = stage_dict.get("nodes", [])
		if list_raw is Array:
			var list: Array = list_raw
			for item_raw in list:
				if item_raw is Dictionary:
					var item: Dictionary = item_raw
					var nid: String = str(item.get("id", ""))
					if nid != "" and not ids.has(nid):
						ids.append(nid)
	return ids


func _snapshot_nodes(node_ids: Array[String]) -> Dictionary:
	var snap: Dictionary = {}
	for nid in node_ids:
		snap[nid] = st_ref.node_info(nid)
	return snap


func _diff_causal_nodes(before_snap: Dictionary, after_snap: Dictionary) -> Array[String]:
	var changed: Array[String] = []
	for nid_raw in before_snap:
		var nid: String = str(nid_raw)
		if not after_snap.has(nid):
			continue
		var b: Dictionary = before_snap[nid]
		var a: Dictionary = after_snap[nid]
		var b_pos: Vector3 = b["pos"]
		var a_pos: Vector3 = a["pos"]
		var b_wpos: Vector3 = b["world_pos"]
		var a_wpos: Vector3 = a["world_pos"]
		var b_rot: Vector3 = b["rot_deg"]
		var a_rot: Vector3 = a["rot_deg"]
		var b_sc: Vector3 = b["scale"]
		var a_sc: Vector3 = a["scale"]

		var pos_diff: bool = a_pos.distance_to(b_pos) > 0.5 or a_wpos.distance_to(b_wpos) > 0.5
		var rot_diff: bool = a_rot.distance_to(b_rot) > 0.5
		var sc_diff: bool = a_sc.distance_to(b_sc) > 0.01
		var vis_diff: bool = bool(a["visible"]) != bool(b["visible"]) or bool(a["self_visible"]) != bool(b["self_visible"])
		var loop_diff: bool = str(a["loop"]) != str(b["loop"])
		var tex_diff: bool = str(a["tex"]) != str(b["tex"]) or int(a["card"]) != int(b["card"])

		if pos_diff or rot_diff or sc_diff or vis_diff or loop_diff or tex_diff:
			changed.append(nid)
	return changed


func _diff_glow_nodes(before_snap: Dictionary, after_snap: Dictionary) -> Array[String]:
	var changed: Array[String] = []
	for nid_raw in before_snap:
		var nid: String = str(nid_raw)
		if not after_snap.has(nid):
			continue
		var b: Dictionary = before_snap[nid]
		var a: Dictionary = after_snap[nid]
		if absf(float(a["glow"]) - float(b["glow"])) > 0.05:
			changed.append(nid)
	return changed


func _verify_3d_pivot_synced(grp: int, step_no: int, verb: String, nid: String, info: Dictionary) -> void:
	if not st_ref.scene.nodes.has(nid):
		return
	var rec: Dictionary = st_ref.scene.nodes[nid]
	var piv_raw: Variant = rec.get("pivot", null)
	if not (piv_raw is Node3D and is_instance_valid(piv_raw)):
		_check_lvl(false, grp, step_no, verb, "节点 %s 缺少有效 3D 枢轴" % nid)
		return
	var piv: Node3D = piv_raw
	_check_lvl(piv.is_inside_tree(), grp, step_no, verb, "节点 %s 3D 枢轴未挂在场景树中" % nid)
	_check_lvl(piv.visible == bool(info["self_visible"]), grp, step_no, verb, "节点 %s 3D 枢轴显隐与逻辑状态不同步" % nid)


func _snapshots_match_initial(init_snap: Dictionary, cur_snap: Dictionary) -> bool:
	for nid_raw in init_snap:
		var nid: String = str(nid_raw)
		if not cur_snap.has(nid):
			return false
		var a: Dictionary = init_snap[nid]
		var b: Dictionary = cur_snap[nid]
		var ap: Vector3 = a["pos"]
		var bp: Vector3 = b["pos"]
		var ar: Vector3 = a["rot_deg"]
		var br: Vector3 = b["rot_deg"]
		var asc: Vector3 = a["scale"]
		var bsc: Vector3 = b["scale"]
		if ap.distance_to(bp) > 0.5 or ar.distance_to(br) > 0.5 or asc.distance_to(bsc) > 0.01:
			return false
		if bool(a["self_visible"]) != bool(b["self_visible"]) or str(a["loop"]) != str(b["loop"]):
			return false
	return true


# ==============================================================================
# 运行期缓存有界检查
# ==============================================================================

func _verify_runtime_budgets() -> void:
	check(st_ref.scene._mesh_lru.size() <= 96, "故事 3D 网格 LRU 缓存超限: %d" % st_ref.scene._mesh_lru.size())
	check(g.hud.styles.size() <= 256, "HUD inkbox 样式缓存超限: %d" % g.hud.styles.size())
	check(trip_ref.sheet_cache.size() <= 6, "绘本整图缓存超限: %d" % trip_ref.sheet_cache.size())
	check(trip_ref.pictures.size() <= 32, "图标贴图缓存超限: %d" % trip_ref.pictures.size())
	check(g.audio.voyage_cache.size() <= 48, "远行语音分卷缓存超限: %d" % g.audio.voyage_cache.size())
	check(g.stage.material_examples.size() <= 24, "着色器材质示例缓存超限: %d" % g.stage.material_examples.size())


# ==============================================================================
# 专项回归 1：三处入口与原页精确返回
# ==============================================================================

func _verify_entries_and_returns() -> void:
	# 首页只有识字远行，首座小屋与另外 299 组走同一个故事入口。
	g.go("home")
	tick(0.08)
	check(g.controls.has("voyage") and not g.controls.has("start"), "首页唯一学习入口")
	press("voyage")
	tick(0.08)
	check(g.mode == "voyage" and trip_ref.page == "world", "首页进入主题岛")
	if _enter_story_via_path(0):
		check(st_ref.return_target().get("mode", "") == "path", "首章故事的返回目标为所在路径")
		press("back")
		tick(0.08)
		check(g.mode == "voyage" and trip_ref.page == "path" and trip_ref.zone == 0 and not st_ref.is_active(), "首章返回原岛")

	# 入口 B：path 页小屋中心仍命中 hut（不误触发 play_hut），play_hut 进入后精确回原 zone/sheet
	var path_probe: int = _pick_existing_group([0, 1, 299])
	if path_probe >= 0:
		var pz: int = floori(float(path_probe) / 10.0)
		var psh: int = 1 if (path_probe % 10) >= 5 else 0
		var pslot: int = path_probe % 5
		if _navigate_path(pz, psh):
			_verify_controls_safe("entry_path_z%02d_s%d" % [pz, psh])
			var hut_r: Rect2 = trip_ref.rect("hut" + str(pslot))
			var play_r: Rect2 = trip_ref.rect("play_hut" + str(pslot))
			check(not play_r.has_point(hut_r.get_center()), "path 小屋中心不能落入 play_hut 热区")
			# 小屋中心选择该组四个字，独立的故事按钮直接进入剧情。
			tap(hut_r.get_center())
			tick(0.08)
			check(g.mode == "voyage" and trip_ref.page == "group" and trip_ref.group == path_probe, "小屋中心进入统一选字页")
			press("back")
			tick(0.08)
			check(str(g.mode) == "voyage" and str(trip_ref.page) == "path" and int(trip_ref.zone) == pz and int(trip_ref.sheet) == psh, "原页返回应回到 path 原 zone/sheet")

	# 入口 C：group 页 trip_story_play（含听故事期间隐藏检查）-> story -> back -> 原 group
	var grp_probe: int = _pick_existing_group([1, 299, 2, 3, 4, 5])
	if grp_probe >= 1:
		var gz: int = floori(float(grp_probe) / 10.0)
		var gsh: int = 1 if (grp_probe % 10) >= 5 else 0
		var gslot: int = grp_probe % 5
		if _navigate_path(gz, gsh):
			var ok_hut: bool = _tap_custom_rect("hut" + str(gslot), "entry_group_hut")
			check(ok_hut, "从 path 点击小屋进入 group")
			tick(0.08)
			check(str(g.mode) == "voyage" and str(trip_ref.page) == "group" and int(trip_ref.group) == grp_probe, "成功进入 group 页")
			_verify_controls_safe("entry_group")
			check(g.controls.has("trip_story_play"), "group 页未串讲时应显示 trip_story_play")
			# 开启串讲后 trip_story_play 隐藏，停讲后重新显示
			press("trip_story")
			tick(0.05)
			check(int(trip_ref.story) >= 0 and not g.controls.has("trip_story_play"), "串讲期间应隐藏 trip_story_play")
			press("trip_story")
			tick(0.05)
			check(int(trip_ref.story) < 0 and g.controls.has("trip_story_play"), "停止串讲后应恢复 trip_story_play")
			press("trip_story_play")
			tick(0.1)
			check(str(g.mode) == "voyage" and str(trip_ref.page) == "story" and int(st_ref.current_group()) == grp_probe, "group 入口成功进入故事舞台")
			check(str(st_ref.return_target().get("mode", "")) == "group" and int(st_ref.return_target().get("group", -1)) == grp_probe, "group 入口返回目标应指向原 group")
			press("back")
			tick(0.08)
			check(str(g.mode) == "voyage" and str(trip_ref.page) == "group" and int(trip_ref.group) == grp_probe, "故事页返回应精确回到原 group")

	await get_tree().process_frame


# ==============================================================================
# 专项回归 2：结尾再玩、顶栏重玩、暂停、低动态、静音与宽松点按替代
# ==============================================================================

func _verify_replay_motion_audio_and_fallback() -> void:
	var probe: int = _pick_existing_group([1, 0, 299])
	if probe < 0:
		return
	if not _enter_story_via_path(probe):
		return

	tick(0.05)
	var node_ids: Array[String] = _collect_node_ids()
	var init_snap: Dictionary = _snapshot_nodes(node_ids)

	# 1. 暂停防护与语音静音提示检查
	press("settings")
	tick(0.05)
	check(bool(g.paused), "故事舞台打开暂停菜单")
	var step_before_pause: int = int(st_ref.current_step())
	var tgts_paused: Array = st_ref.valid_targets()
	if not tgts_paused.is_empty():
		var p_blocked: Vector2 = tgts_paused[0]["pos"]
		if g.hit_control(p_blocked) == "":
			tap(p_blocked)
			tick(0.05)
			check(int(st_ref.current_step()) == step_before_pause and bool(g.paused), "暂停期间点击舞台目标不得触发步骤")

	# 关闭语音引导(pref0)与音效(pref2)并验证
	press("pref0")
	press("pref2")
	press("continue")
	tick(0.05)
	check(not bool(s.voice) and not bool(s.sound) and not bool(g.paused), "通过暂停菜单关闭语音与音效")
	press("trip_listen")
	tick(0.05)
	check(str(g.note) != "" and not bool(g.audio.speech.playing), "语音静音时点喇叭应给温柔提示且不放音")

	# 恢复语音与音效
	press("settings")
	press("pref0")
	press("pref2")
	press("continue")
	tick(0.05)
	check(bool(s.voice) and bool(s.sound), "通过暂停菜单恢复语音与音效")
	press("trip_listen")
	tick(0.05)
	check(not g.audio.original.is_empty(), "语音开启时点喇叭应正常排入语音队列")

	# 2. 完成第 0 步后验证顶栏 trip_story_restart 复位能力
	var v0: String = str(st_ref.current_verb())
	var drove_0: bool = _drive_step_input(probe, 0, v0, tap_only_mode)
	check(drove_0, "顶栏重玩前完成第 0 步")
	if str(st_ref.current_phase()) == "transition":
		var left_t: bool = _wait_leave_phase("transition", 2.4)
		check(left_t, "第 0 步过渡完成")
	check(int(st_ref.current_step()) == 1, "推进到第 1 步")
	press("trip_story_restart")
	tick(0.08)
	check(int(st_ref.current_step()) == 0 and str(st_ref.current_phase()) == "step" and not bool(g.audio.scenic), "顶栏重玩应重置到第 0 步且保持安静")
	check(_snapshots_match_initial(init_snap, _snapshot_nodes(node_ids)), "顶栏重玩后全部 3D 节点应还原到初始状态")

	# 3. 完整走完本关进入 finale，验证配乐启停与结尾再玩一次(trip_story_again)
	var headless_audio: bool = DisplayServer.get_name() == "headless" and g.audio.music.stream != null
	if headless_audio:
		g.audio.muted_test = false
		g.audio.apply_settings()
		check(not bool(g.audio.music.playing), "无头核验：故事互动期不播放背景乐")

	var cleared_normal: bool = _play_loaded_story(probe, tap_only_mode, false, false)
	check(cleared_normal, "正常动态通关代表关 g%03d" % probe)

	if headless_audio and cleared_normal:
		check(bool(g.audio.music.playing), "无头核验：进入 finale 自动开启背景乐")
		# 通过暂停菜单 pref1 开关音乐
		press("settings")
		press("pref1")
		press("continue")
		tick(0.05)
		check(not bool(s.music) and not bool(g.audio.music.playing), "无头核验：关闭音乐后 finale 立刻静音")
		press("settings")
		press("pref1")
		press("continue")
		tick(0.05)
		check(bool(s.music) and bool(g.audio.music.playing), "无头核验：重新开启音乐后 finale 恢复配乐")

	# 点击结尾「再玩一次」
	if g.controls.has("trip_story_again"):
		press("trip_story_again")
		tick(0.08)
		check(int(st_ref.current_step()) == 0 and str(st_ref.current_phase()) == "step" and not bool(st_ref.is_complete()), "结尾再玩一次应重置到第 0 步")
		check(not bool(g.audio.scenic), "再玩一次立刻关闭背景乐标志")
		if headless_audio:
			check(not bool(g.audio.music.playing), "无头核验：再玩一次立刻停止背景乐")
		check(_snapshots_match_initial(init_snap, _snapshot_nodes(node_ids)), "结尾再玩一次后 3D 节点应完整复位")
	if headless_audio:
		g.audio.muted_test = true
		g.audio.apply_settings()

	# 4. 切换低动态模式(pref3) + 宽松点按替代全流程（含 drag 半途松手回弹再点槽测试）
	press("settings")
	press("pref3")
	press("continue")
	tick(0.05)
	check(not bool(s.motion), "通过暂停菜单关闭动态效果")

	# 若第 0 步是 drag，先测半途松手回弹 + 先选后点目标槽替代路径
	if str(st_ref.current_verb()) == "drag":
		_verify_drag_rebound_and_slot_tap(probe, 0)

	# 走完剩余步骤（低动态 + 宽松点按替代）
	var low_motion_ok: bool = _finish_remaining_steps(probe, true)
	check(low_motion_ok and bool(st_ref.is_complete()), "低动态 + 宽松点按替代应无卡死进入 finale")
	check(g.controls.has("trip_story_again") and g.controls.has("trip_story_learn"), "低动态 finale 应展示双钮")

	# 恢复动态模式并退出
	press("settings")
	press("pref3")
	press("continue")
	tick(0.05)
	check(bool(s.motion), "通过暂停菜单恢复动态效果")
	press("back")
	tick(0.08)

	# 5. 若代表关不含全部 5 种动作，再抽测另一存在关（如 g000 补齐 tap/slide/drag/sweep）验证宽松点按全覆盖
	var second_probe: int = 0 if probe != 0 and bool(trip_ref.has_story(0)) else (299 if probe != 299 and bool(trip_ref.has_story(299)) else -1)
	if second_probe >= 0 and not tap_only_mode:
		if _enter_story_via_path(second_probe):
			var fb_ok: bool = _play_loaded_story(second_probe, true, false, false)
			check(fb_ok, "补充抽测 g%03d 宽松点按替代全通" % second_probe)
			press("back")
			tick(0.08)

	await get_tree().process_frame


func _verify_drag_rebound_and_slot_tap(grp: int, step_no: int) -> void:
	var tgts: Array = st_ref.valid_targets()
	if tgts.is_empty():
		return
	var tgt: Dictionary = tgts[0]
	var src: Vector2 = tgt["pos"]
	var dst: Vector2 = tgt["to"]
	var snap_r: float = float(tgt.get("snap_r", 100.0))
	var before_cnt: int = tgts.size()

	var dir_to: Vector2 = (dst - src).normalized()
	if dir_to.length_squared() < 0.1:
		dir_to = Vector2.RIGHT
	var perp: Vector2 = Vector2(-dir_to.y, dir_to.x)
	var cands: Array[Vector2] = []
	cands.append(src - dir_to * 76.0)
	cands.append(src + perp * 76.0)
	cands.append(src - perp * 76.0)
	var drop_pt: Vector2 = Vector2.ZERO
	var found_pt: bool = false
	for cand in cands:
		if g.layout.safe.has_point(cand) and cand.distance_to(src) > 64.0 and cand.distance_to(dst) > snap_r + 12.0:
			drop_pt = cand
			found_pt = true
			break
	if not found_pt:
		return

	touch(src, true)
	move(src.lerp(drop_pt, 0.5))
	move(drop_pt)
	touch(drop_pt, false)
	tick(0.28 if bool(s.motion) else 0.05)

	_check_lvl(
		str(st_ref.current_phase()) == "step" and int(st_ref.current_step()) == step_no and st_ref.valid_targets().size() == before_cnt,
		grp,
		step_no,
		"drag",
		"半途松手应回弹，不能误判放置成功"
	)

	# 随后点击目标槽位（先选源后点槽的少儿兜底）
	tap(dst)
	tick(0.32 if bool(s.motion) else 0.05)
	var after_ok: bool = (
		str(st_ref.current_phase()) != "step"
		or int(st_ref.current_step()) != step_no
		or st_ref.valid_targets().size() < before_cnt
	)
	_check_lvl(after_ok, grp, step_no, "drag", "回弹后点击目标槽应完成吸附放置")


func _finish_remaining_steps(grp: int, use_tap_only: bool) -> bool:
	for _guard in range(16):
		if bool(st_ref.is_complete()) and str(st_ref.current_phase()) == "finale":
			return true
		if str(st_ref.current_phase()) == "transition":
			var wait_l: float = 2.6 if bool(s.motion) else 0.8
			if not _wait_leave_phase("transition", wait_l):
				return false
			continue
		if str(st_ref.current_phase()) != "step":
			return false
		var cur_s: int = int(st_ref.current_step())
		var verb: String = str(st_ref.current_verb())
		if not _drive_step_input(grp, cur_s, verb, use_tap_only):
			return false
		if str(st_ref.current_phase()) == "transition":
			var wait_after: float = 2.6 if bool(s.motion) else 0.8
			if not _wait_leave_phase("transition", wait_after):
				return false
	return bool(st_ref.is_complete()) and str(st_ref.current_phase()) == "finale"


# ==============================================================================
# 专项回归 3：结尾主按钮全状态语义、旧存档兼容与绝不乱发奖
# ==============================================================================

func _verify_learn_and_legacy_save() -> void:
	_cleanup_temp_save_files()
	_reset_clean_session()

	# 旧邮局曾另存五枚标记。现在先迁移，再核对首组故事的去向和发奖条件。
	for marks in [0, 3, 15, 31]:
		_reset_clean_session()
		s.marks = marks
		s.intro_seen = marks > 0
		trip_ref._import_postoffice()
		var earned: int = 0 if marks == 0 else (2 if marks == 3 else 4)
		check(trip_ref.total(0) == earned and trip_ref.delivered(0) == (marks == 31), "迁移后首封信保留原有邮票和投递")
		if not _enter_story_via_path(0):
			continue
		check(_play_loaded_story(0, true, false, false), "以不同旧进度完成第一组故事")
		press("trip_story_learn")
		tick(0.1)
		check(g.mode == "voyage" and trip_ref.group == 0, "所有旧进度都留在统一的首组流程")
		if earned < 4:
			check(trip_ref.page == "play" and trip_ref.index == earned and not g.audio.scenic, "从首个未完成的字接着学")
		elif marks == 15:
			check(trip_ref.page == "review" and not g.audio.scenic, "四枚邮票集齐后进行投递复习")
		else:
			check(trip_ref.page == "group", "已投递的小屋返回选字")
		check(s.marks == marks and trip_ref.total(0) == earned and trip_ref.delivered(0) == (marks == 31), "故事不能替代学习或投递")
		g.go("home")
		tick(0.08)
	_reset_clean_session()

	# B. 构造旧版无 stories 字段的 format=2 存档，验证加载兼容、不乱发奖与持久化
	var probe_k: int = _pick_existing_group([1, 299, 2, 3, 4, 5])
	if probe_k < 1:
		return

	var base_card: int = probe_k * 4
	var c0: String = str(trip_ref.cards[base_card].c)
	var c1: String = str(trip_ref.cards[base_card + 1].c)
	var c2: String = str(trip_ref.cards[base_card + 2].c)
	var c3: String = str(trip_ref.cards[base_card + 3].c)
	var grp_letters: String = str(trip_ref.groups[probe_k].letters)

	var legacy_partial: Dictionary = {
		"format": 2,
		"stamps": {c0: true, c1: true},
		"sent": {},
		"visits": {},
		"schedules": {},
		"reviews": {},
		"last": c2,
		"book": 0
	}
	check(_write_json_file(TEMP_SAVE_PATH, legacy_partial), "写入临时旧版存档（无 stories 字段）")
	trip_ref.save_path = TEMP_SAVE_PATH
	trip_ref.restore()

	check(trip_ref.stamps.size() == 2 and trip_ref.sent.is_empty() and trip_ref.stories.is_empty(), "旧版无 stories 存档可完整兼容载入")

	var marks_snap: int = int(s.marks)
	var stamps_snap: Dictionary = trip_ref.stamps.duplicate(true)
	var sent_snap: Dictionary = trip_ref.sent.duplicate(true)
	var visits_snap: Dictionary = trip_ref.visits.duplicate(true)
	var sched_snap: Dictionary = trip_ref.schedules.duplicate(true)
	var rev_snap: Dictionary = trip_ref.reviews.duplicate(true)

	if _enter_story_via_path(probe_k):
		var cleared_k: bool = _play_loaded_story(probe_k, true, false, false)
		check(cleared_k, "旧存档下通关 g%03d" % probe_k)

		# 严格核对：绝不修改 stamps / sent / marks / visits / schedules / reviews
		check(int(s.marks) == marks_snap, "故事通关不得修改邮局 marks")
		check(_dict_keys_bool_equal(trip_ref.stamps, stamps_snap), "故事通关不得乱发远行单字邮票 stamps")
		check(_dict_keys_bool_equal(trip_ref.sent, sent_snap), "故事通关不得乱发整组投递标记 sent")
		check(trip_ref.visits.size() == visits_snap.size(), "故事通关不得污染单字学习现场 visits")
		check(trip_ref.schedules.size() == sched_snap.size(), "故事通关不得修改复习计划 schedules")
		check(trip_ref.reviews.size() == rev_snap.size(), "故事通关不得修改复习现场 reviews")
		check(bool(trip_ref.story_done(probe_k)), "故事通关记录应写入 stories")

		# 独立实例读盘 roundtrip 检验 format==2 且旧数据完好
		var raw_saved: String = FileAccess.get_file_as_string(TEMP_SAVE_PATH)
		var jp: JSON = JSON.new()
		check(jp.parse(raw_saved) == OK and jp.data is Dictionary and int((jp.data as Dictionary).get("format", 0)) == 2, "保存后仍保持 format == 2")
		var other_v = VoyageScript.new()
		other_v.setup(g)
		other_v.save_path = TEMP_SAVE_PATH
		other_v.restore()
		check(_dict_keys_bool_equal(other_v.stamps, stamps_snap), "重读存档后原邮票不增不减")
		check(_dict_keys_bool_equal(other_v.sent, sent_snap), "重读存档后原投递不增不减")
		check(bool(other_v.story_done(probe_k)), "重读存档后 stories 通关记录保留")

		# 分支 1：4 字未集齐时点「去认字」-> 打开本组下一个未学字 play
		press("trip_story_learn")
		tick(0.1)
		check(
			str(g.mode) == "voyage"
			and str(trip_ref.page) == "play"
			and int(trip_ref.index) == base_card + 2
			and not bool(g.audio.scenic),
			"4 字未集齐时点去认字应进入下一个未学字 play 并关闭背景乐"
		)
		check(_dict_keys_bool_equal(trip_ref.stamps, stamps_snap), "点击去认字本身不得发邮票")

	# 分支 2：4 字已集齐未投递时点「去投递」-> 进入本组 review 投递复习
	_cleanup_temp_save_files()
	var legacy_full_unsent: Dictionary = {
		"format": 2,
		"stamps": {c0: true, c1: true, c2: true, c3: true},
		"sent": {},
		"visits": {},
		"schedules": {},
		"reviews": {},
		"last": c3,
		"book": 0
	}
	check(_write_json_file(TEMP_SAVE_PATH, legacy_full_unsent), "写入 4 字已集齐未投递旧存档")
	trip_ref.save_path = TEMP_SAVE_PATH
	trip_ref.restore()
	if _enter_story_via_path(probe_k):
		var ok_unsent: bool = _play_loaded_story(probe_k, true, false, false)
		check(ok_unsent, "4 字集齐未投递态通关 g%03d" % probe_k)
		check(trip_ref.sent.is_empty(), "4 字集齐未投递态通关故事绝不自动标记已投递")
		press("trip_story_learn")
		tick(0.1)
		check(
			str(g.mode) == "voyage"
			and str(trip_ref.page) == "review"
			and not bool(trip_ref.mixed)
			and int(trip_ref.group) == probe_k
			and not bool(g.audio.scenic),
			"4 字集齐未投递时点去投递应进入本组 review 且静音"
		)

	# 分支 3：4 字已集齐且已投递时点「回选字」-> 返回原 group 页
	_cleanup_temp_save_files()
	var legacy_delivered: Dictionary = {
		"format": 2,
		"stamps": {c0: true, c1: true, c2: true, c3: true},
		"sent": {grp_letters: true},
		"visits": {},
		"schedules": {},
		"reviews": {},
		"last": c3,
		"book": 0
	}
	check(_write_json_file(TEMP_SAVE_PATH, legacy_delivered), "写入已投递旧存档")
	trip_ref.save_path = TEMP_SAVE_PATH
	trip_ref.restore()
	if _enter_story_via_path(probe_k):
		var ok_deliv: bool = _play_loaded_story(probe_k, true, false, false)
		check(ok_deliv, "已投递态通关 g%03d" % probe_k)
		check(FileAccess.file_exists(TEMP_SAVE_PATH + ".bak"), "写入 stories 时应生成原子备份 .bak 文件")
		# 再顺带验证损坏存档 .bak 恢复能力
		var bad_f: FileAccess = FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
		if bad_f != null:
			var bad_wrote: bool = bad_f.store_string("{")
			check(bad_wrote, "写入损坏测试存档")
			bad_f.close()
		var rec_v = VoyageScript.new()
		rec_v.setup(g)
		rec_v.save_path = TEMP_SAVE_PATH
		rec_v.restore()
		check(rec_v.stamps.size() == 4 and rec_v.sent.size() == 1, "主存档损坏时能从 .bak 安全恢复")

		press("trip_story_learn")
		tick(0.1)
		check(str(g.mode) == "voyage" and str(trip_ref.page) == "group" and int(trip_ref.group) == probe_k, "已投递组点回选字应回到原 group 页")

	trip_ref.save_path = ""
	_cleanup_temp_save_files()
	_reset_clean_session()
	await get_tree().process_frame


# ==============================================================================
# 专项回归 4：小屏与不同挖孔安全区适配
# ==============================================================================

func _verify_screen_profiles() -> void:
	var probe_grp: int = _pick_existing_group([1, 0, 299])
	if probe_grp < 0:
		return

	var profiles: Array = [
		{
			"tag": "phone_20_9_left_cutout",
			"phys": Vector2(2400.0, 1080.0),
			"avail": Rect2(Vector2.ZERO, Vector2(2400.0, 1080.0)).grow_individual(-108.0, -12.0, -24.0, -54.0),
			"flip": Rect2(Vector2.ZERO, Vector2(2400.0, 1080.0)).grow_individual(-24.0, -12.0, -108.0, -54.0),
			"play_through": true
		},
		{
			"tag": "compact_16_9_cutout",
			"phys": Vector2(1280.0, 720.0),
			"avail": Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)).grow_individual(-96.0, -6.0, -18.0, -48.0),
			"flip": Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)).grow_individual(-18.0, -6.0, -96.0, -48.0),
			"play_through": false
		},
		{
			"tag": "tablet_4_3_gesture",
			"phys": Vector2(1024.0, 768.0),
			"avail": Rect2(Vector2.ZERO, Vector2(1024.0, 768.0)).grow_individual(-24.0, -12.0, -24.0, -48.0),
			"flip": Rect2(),
			"play_through": false
		},
		{
			"tag": "tablet_2560x1600_cutout",
			"phys": Vector2(2560.0, 1600.0),
			"avail": Rect2(Vector2.ZERO, Vector2(2560.0, 1600.0)).grow_individual(-96.0, -6.0, -18.0, -48.0),
			"flip": Rect2(),
			"play_through": false
		}
	]

	for prof_raw in profiles:
		var prof: Dictionary = prof_raw
		var tag: String = str(prof["tag"])
		var phys: Vector2 = prof["phys"]
		var avail: Rect2 = prof["avail"]
		var flip_r: Rect2 = prof["flip"]
		var do_play: bool = bool(prof["play_through"])

		_apply_panel(phys, avail)

		# 检查 map 入口安全区
		g.go("map")
		tick(0.05)
		_verify_controls_safe(tag + "_map")

		# 检查 path 与 story 入口安全区
		var z: int = floori(float(probe_grp) / 10.0)
		var sh: int = 1 if (probe_grp % 10) >= 5 else 0
		if _navigate_path(z, sh):
			_verify_controls_safe(tag + "_path")
			for slot in range(5):
				var pid: String = "play_hut" + str(slot)
				if trip_ref.rects.has(pid):
					var pr: Rect2 = trip_ref.rect(pid)
					var hr: Rect2 = trip_ref.rect("hut" + str(slot))
					check(g.layout.safe.encloses(pr), tag + " path 热区越界 " + pid)
					check(not pr.has_point(hr.get_center()), tag + " path 热区遮挡小屋中心 " + pid)

			# 检查 group 页（trip_story_play 按钮安全区与不重叠）
			if probe_grp >= 1:
				var probe_slot: int = probe_grp % 5
				if _tap_custom_rect("hut" + str(probe_slot), tag + "_to_group"):
					tick(0.08)
					_verify_controls_safe(tag + "_group")
					check(g.controls.has("trip_story_play"), tag + " group 页应显示 trip_story_play")
					press("back")
					tick(0.08)

			# 进入故事舞台检查顶栏与首步目标安全区，以及翻转横屏顶栏稳定性
			if _enter_story_via_path(probe_grp):
				_verify_controls_safe(tag + "_story_step")
				var tgts: Array = st_ref.valid_targets()
				check(not tgts.is_empty(), tag + " 故事首步目标非空")
				if not tgts.is_empty():
					var p0: Vector2 = tgts[0]["pos"]
					check(g.layout.safe.has_point(p0) and g.hit_control(p0) == "", tag + " 故事目标在安全区且不被遮挡")

				if flip_r.has_area():
					var before_back: Vector2 = g.layout.toolbar(63.0)
					var before_restart: Vector2 = g.layout.toolbar(151.0)
					var before_listen: Vector2 = g.layout.toolbar(1126.0)
					var before_set: Vector2 = g.layout.toolbar(1213.0)
					_apply_panel(phys, flip_r)
					check(g.layout.toolbar(63.0).is_equal_approx(before_back), tag + " 翻转后返回键不偏移")
					check(g.layout.toolbar(151.0).is_equal_approx(before_restart), tag + " 翻转后重玩键不偏移")
					check(g.layout.toolbar(1126.0).is_equal_approx(before_listen), tag + " 翻转后喇叭键不偏移")
					check(g.layout.toolbar(1213.0).is_equal_approx(before_set), tag + " 翻转后设置键不偏移")
					_apply_panel(phys, avail)

				# 在 20:9 小屏挖孔下完整真实通关 4 步并校验 finale 双钮安全区
				if do_play:
					var ok_small: bool = _play_loaded_story(probe_grp, tap_only_mode, false, true)
					check(ok_small, tag + " 小屏挖孔下完整通关 4 步及 finale 校验")

				press("back")
				tick(0.08)

		await get_tree().process_frame


# ==============================================================================
# 工具函数
# ==============================================================================

func _pick_existing_group(preferred: Array) -> int:
	for k_raw in preferred:
		var k: int = int(k_raw)
		if bool(trip_ref.has_story(k)):
			return k
	for k in target_groups:
		if bool(trip_ref.has_story(k)):
			return k
	return -1


func _dict_keys_bool_equal(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k in a:
		if not b.has(k) or bool(a[k]) != bool(b[k]):
			return false
	return true


func _write_json_file(path: String, payload: Dictionary) -> bool:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var wrote: bool = f.store_string(JSON.stringify(payload))
	f.flush()
	var ok: bool = wrote and f.get_error() == OK
	f.close()
	return ok


func _cleanup_temp_save_files() -> void:
	for suffix in ["", ".new", ".bak"]:
		var user_p: String = TEMP_SAVE_PATH + suffix
		if FileAccess.file_exists(user_p):
			var abs_p: String = ProjectSettings.globalize_path(user_p)
			var err: Error = DirAccess.remove_absolute(abs_p)
			if err != OK:
				push_warning("清理临时验收存档失败: " + user_p)
