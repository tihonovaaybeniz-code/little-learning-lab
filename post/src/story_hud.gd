extends RefCounted
## 故事舞台 2D 引导层与识字进度 HUD。
## 严格复用宿主绘制与常量色板：仅向 h.inkbox() 传入固定常量配色与圆角，零缓存污染、零外部资源加载。

# 固定绘本色板（仅此区块常量允许传给 h.inkbox）
const C_INK: Color = Color("#46271f")
const C_BROWN: Color = Color("#875237")
const C_RED: Color = Color("#d63f43")
const C_JADE: Color = Color("#0c8273")
const C_CREAM: Color = Color("#fff7e2")
const C_CREAM_HI: Color = Color("#fffdf6")
const C_PAPER: Color = Color("#fffef7")
const C_MINT_BG: Color = Color("#eafaf5")
const C_HONEY_BG: Color = Color("#fff0c2")
const C_HONEY: Color = Color("#ffc436")
const C_CORAL: Color = Color("#f5664c")
const C_CORAL_DEEP: Color = Color("#d94c34")
const C_MINT: Color = Color("#1cc4a9")
const C_CARAMEL: Color = Color("#7a4630")
const C_OUTLINE: Color = Color("#462216")
const C_WARM_RIM: Color = Color("#e8c89c")
const C_BASE_CREAM: Color = Color("#d8b080")
const C_BASE_MINT: Color = Color("#128f7c")
const C_BASE_CORAL: Color = Color("#c44632")
const C_SHADOW: Color = Color(0.32, 0.16, 0.10, 0.24)
const C_GLOSS: Color = Color(1.0, 0.99, 0.96, 0.56)
const C_GLOVE: Color = Color("#fffbf2")
const C_GLOVE_BLUSH: Color = Color("#ffe2cc")
const C_GLOVE_FOLD: Color = Color("#d69f7d")
const C_CUFF: Color = Color("#ff7252")

# 引导高对比色板（暖金核心 + 粗暖白反差衬 + 深暖棕外描边）
const C_GUIDE_GOLD: Color = Color("#ffd23f")
const C_GUIDE_CORAL: Color = Color("#f5664c")
const C_GUIDE_OUTLINE: Color = Color("#4a2515")
const C_GUIDE_WHITE: Color = Color("#fffef8")
const C_STAR_RIM: Color = Color("#de8d22")
const C_BTN_CREAM: Color = Color("#fff7dc")
const C_BTN_WALL_CREAM: Color = Color("#dba066")
const C_BTN_RIM: Color = Color("#fff8d8")
const C_BTN_BROWN: Color = Color("#955334")
const C_BTN_CORAL: Color = Color("#f56851")
const C_FINALE_PINK: Color = Color("#ff7ba3")
const C_FINALE_RIBBON_BG: Color = Color(0.35, 0.17, 0.11, 0.90)

# 与 lesson.gd / paper.gd 保持完全一致的前四字正笔画坐标（零外部脚本加载）
const BASE_GLYPHS: String = "一二三口"
const BASE_PATHS: Array = [
	[[[470.0, 340.0], [890.0, 340.0]]],
	[[[521.0, 249.0], [839.0, 249.0]], [[470.0, 437.0], [890.0, 437.0]]],
	[[[513.0, 202.0], [847.0, 202.0]], [[547.0, 336.0], [813.0, 336.0]], [[464.0, 472.0], [896.0, 472.0]]],
	[[[522.0, 185.0], [522.0, 487.0]], [[522.0, 185.0], [838.0, 185.0], [838.0, 487.0]], [[522.0, 487.0], [838.0, 487.0]]]
]

const OVERLAY_NODE_NAME: String = "_story_finale_top_hud"

const _SOFT_DOT_SIZE: int = 64
const _SOFT_DOT_RADIUS: float = 29.0
const _SOFT_DOT_FEATHER: float = 1.6
const _SOFT_DOT_SCALE: float = 32.0 / _SOFT_DOT_RADIUS

const _HAND_TEX_RECT: Rect2 = Rect2(-28.0, -8.0, 68.0, 72.0)
const _HAND_TEX_SPP: float = 2.0
const _RING_CACHE_MAX: int = 20
const _MINI_CHECK_SPP: float = 2.5
const _MINI_CHECK_CACHE_MAX: int = 8

var _overlay_node: _FinaleTopLayer = null
var _overlay_host_h: Variant = null
var _overlay_host_g: Variant = null
var _overlay_mount_queued: bool = false
var _soft_dot_tex: ImageTexture = null
var _hand_tex_cache: Dictionary = {}
var _ring_tex_cache: Dictionary = {}
var _mini_check_tex_cache: Dictionary = {}
# 只保留最近一次连划、拖动与推拉布局，首次进入时直接按空缓存绘制。
var _sweep_guide_cache: Dictionary = {}
var _drag_guide_cache: Dictionary = {}
var _slide_guide_cache: Dictionary = {}
var _ring_tex_order: Array[String] = []
var _mini_check_tex_order: Array[int] = []


## 挂载于宿主 HUD(h) 下的轻量前景护层：仅在故事收尾庆祝态且未暂停时显现，
## 将顶栏按钮、四字条、「故事完成」条与收尾主次按钮及文字置于 2D 庆祝粒子(confetti)之上。
class _FinaleTopLayer extends Node2D:
	var owner_hud: Variant = null
	var host_h: Variant = null
	var host_g: Variant = null
	var payload: Dictionary = {}

	func _ready() -> void:
		process_priority = 10
		visible = false
		# 默认停用每帧轮询，仅在收尾庆祝激活期开启，避免空闲与离场后持续空转
		set_process(false)

	func _exit_tree() -> void:
		_disconnect_host_draw()
		set_process(false)
		visible = false
		payload.clear()

	func _connect_host_draw() -> void:
		if host_h is CanvasItem and is_instance_valid(host_h):
			var ci: CanvasItem = host_h as CanvasItem
			if not ci.draw.is_connected(_on_host_draw):
				var _err: int = int(ci.draw.connect(_on_host_draw))

	func _disconnect_host_draw() -> void:
		if host_h is CanvasItem and is_instance_valid(host_h):
			var ci: CanvasItem = host_h as CanvasItem
			if ci.draw.is_connected(_on_host_draw):
				ci.draw.disconnect(_on_host_draw)

	func set_active(active: bool) -> void:
		if active:
			_connect_host_draw()
			if not visible:
				visible = true
			if not is_processing():
				set_process(true)
			queue_redraw()
		else:
			_disconnect_host_draw()
			if is_processing():
				set_process(false)
			if visible:
				visible = false
			if not payload.is_empty():
				payload.clear()
			if is_inside_tree():
				RenderingServer.canvas_item_clear(get_canvas_item())

	func _is_finale_active() -> bool:
		if host_g == null or not is_instance_valid(host_g):
			return false
		if host_h == null or not is_instance_valid(host_h):
			return false
		if str(host_g.mode) != "voyage" or bool(host_g.paused):
			return false
		if host_g.trip == null or str(host_g.trip.page) != "story":
			return false
		var st_ref: Variant = host_g.trip.story_stage
		if st_ref == null or not bool(st_ref.is_complete()):
			return false
		return bool(host_g.celebrating())

	func _process(_dt: float) -> void:
		if not _is_finale_active():
			set_active(false)
			return
		if host_g != null and is_instance_valid(host_g) and bool(host_g.backgrounded):
			return
		queue_redraw()

	func _on_host_draw() -> void:
		if not _is_finale_active():
			set_active(false)
			return
		queue_redraw()

	func _draw() -> void:
		if owner_hud == null or not _is_finale_active():
			return
		owner_hud._paint_finale_overlay(self, host_h, host_g, payload)


func paint(h, g, st) -> void:
	var motion: bool = bool(g.state.motion)
	var t: float = float(h.time)
	var phase: String = str(st.current_phase())
	var step_idx: int = int(st.current_step())
	var theme: Dictionary = _resolve_scene_theme(st, g)
	var chars: Array = _collect_story_chars(st, g)

	# 仅在收尾庆祝态且未暂停时按需挂载或复用前景护层，互动与暂停态不提前空挂
	var want_finale_overlay: bool = (
		phase == "finale"
		and not bool(g.paused)
		and bool(g.celebrating())
	)
	var mounted_ov: _FinaleTopLayer = _find_live_overlay(h)
	if want_finale_overlay and mounted_ov == null:
		_schedule_finale_overlay_mount(h, g)

	# 未来步骤 3D 槽位显隐已前移至 story_stage 各阶段切换时同步，避免在 2D 绘制阶段滞后触发

	# P0-1 HUD 护层开关：收尾庆祝态且未暂停时，把关键 HUD 与按钮提升至宿主 confetti() 粒子之上
	var use_finale_overlay: bool = want_finale_overlay and mounted_ov != null

	# 1. 顶部极轻护底（始终位于最底层）
	_paint_top_gradient(h, g, theme)

	if use_finale_overlay:
		# 底部极轻护底留在底层；按钮托垫、顶栏条、故事完成条与双钮全部交由前景护层置顶绘制
		_paint_finale_bottom_backdrop(h, g, theme)
		_update_finale_overlay(mounted_ov, h, g, st, chars, theme)
		return

	if not want_finale_overlay:
		_overlay_mount_queued = false
	_hide_finale_overlay(mounted_ov)

	# 2. 顶部按钮托垫 + 绘本标题 + 四汉字贯通进度条
	_paint_top_button_cushions(h, g, theme, false)
	_paint_top_story_bar(h, h, g, str(st.level_title), chars, phase, step_idx, theme, t, motion)

	# 3. 互动阶段：5 类高对比手势引导（暖金+粗白/深暖棕外描边、宿主色避让）
	if phase == "step":
		_paint_verb_guides(h, g, st, t, motion)

	# 4. 底部大号口令条 / 过渡态 / 收尾成就层（暂停或非庆祝态时回落至宿主层正常绘制）
	if phase == "finale":
		_paint_finale_bottom_backdrop(h, g, theme)
		_paint_finale_foreground(h, h, g, chars, t, motion)
	else:
		_paint_bottom_reading_bar(h, g, st, chars, phase, step_idx, theme, t, motion)


# ==============================================================================
# 一、收尾前景护层调度（P0-1：顶栏按钮、四字条、完成条与底部主次按钮置顶防粒子遮挡）
# ==============================================================================

func prepare_finale_overlay(h: Variant, g: Variant) -> void:
	if not (h is CanvasItem) or not is_instance_valid(h):
		return
	var host_node: Node = h as Node
	if not host_node.is_inside_tree():
		return
	_overlay_mount_queued = false
	_overlay_host_h = h
	_overlay_host_g = g
	var existing: _FinaleTopLayer = _find_live_overlay(h)
	if existing != null:
		_bind_overlay_host(existing, h, g)
		return
	var ov_new: _FinaleTopLayer = _FinaleTopLayer.new()
	ov_new.name = OVERLAY_NODE_NAME
	ov_new.visible = false
	ov_new.owner_hud = self
	ov_new.host_h = h
	ov_new.host_g = g
	host_node.add_child(ov_new)
	# 入树后默认休眠，仅在实际绘制终屏前景时再开启轮询与宿主重绘联动
	ov_new.set_process(false)
	_overlay_node = ov_new


func hide_finale_overlay(h: Variant = null) -> void:
	_overlay_mount_queued = false
	var host_ref: Variant = h if (h != null and is_instance_valid(h)) else _overlay_host_h
	var ov: _FinaleTopLayer = _find_live_overlay(host_ref)
	if ov != null:
		_hide_finale_overlay(ov)
	elif _overlay_node != null and is_instance_valid(_overlay_node):
		_hide_finale_overlay(_overlay_node)


func destroy_finale_overlay(h: Variant = null) -> void:
	_overlay_mount_queued = false
	var host_ref: Variant = h if (h != null and is_instance_valid(h)) else _overlay_host_h
	_overlay_host_h = null
	_overlay_host_g = null
	var live_ref: _FinaleTopLayer = _overlay_node
	_overlay_node = null
	if live_ref != null and is_instance_valid(live_ref):
		_dispose_overlay_node(live_ref)
	if host_ref is Node and is_instance_valid(host_ref):
		var found: Node = (host_ref as Node).get_node_or_null(OVERLAY_NODE_NAME)
		if found is _FinaleTopLayer and found != live_ref:
			_dispose_overlay_node(found as _FinaleTopLayer)


func _find_live_overlay(h: Variant) -> _FinaleTopLayer:
	if not (h is Node) or not is_instance_valid(h):
		return null
	var host_node: Node = h as Node
	var existing: Node = host_node.get_node_or_null(OVERLAY_NODE_NAME)
	if existing is _FinaleTopLayer and existing.is_inside_tree() and not existing.is_queued_for_deletion():
		var ov_live: _FinaleTopLayer = existing as _FinaleTopLayer
		_overlay_node = ov_live
		return ov_live
	if _overlay_node != null and is_instance_valid(_overlay_node):
		if _overlay_node.is_inside_tree() and not _overlay_node.is_queued_for_deletion() and _overlay_node.get_parent() == host_node:
			return _overlay_node
	return null


func _bind_overlay_host(ov: _FinaleTopLayer, h: Variant, g: Variant) -> void:
	if ov == null or not is_instance_valid(ov):
		return
	if ov.host_h != h:
		ov._disconnect_host_draw()
	ov.owner_hud = self
	ov.host_h = h
	ov.host_g = g
	_overlay_node = ov
	_overlay_host_h = h
	_overlay_host_g = g


func _schedule_finale_overlay_mount(h: Variant, g: Variant) -> void:
	if not (h is CanvasItem) or not is_instance_valid(h) or not (h as Node).is_inside_tree():
		return
	_overlay_host_h = h
	_overlay_host_g = g
	if _overlay_mount_queued:
		return
	_overlay_mount_queued = true
	_mount_pending_overlay.call_deferred()


func _mount_pending_overlay() -> void:
	if not _overlay_mount_queued:
		return
	_overlay_mount_queued = false
	var h: Variant = _overlay_host_h
	var g: Variant = _overlay_host_g
	if not (h is CanvasItem) or not is_instance_valid(h) or not (h as Node).is_inside_tree():
		return
	if g == null or not is_instance_valid(g):
		return
	if str(g.mode) != "voyage" or bool(g.paused) or g.trip == null or str(g.trip.page) != "story":
		return
	var st_ref: Variant = g.trip.story_stage
	if st_ref == null or not bool(st_ref.is_complete()) or not bool(g.celebrating()):
		return
	prepare_finale_overlay(h, g)
	(h as CanvasItem).queue_redraw()


func _dispose_overlay_node(ov: _FinaleTopLayer) -> void:
	if ov == null or not is_instance_valid(ov):
		return
	ov.set_active(false)
	ov.owner_hud = null
	ov.host_h = null
	ov.host_g = null
	var parent_n: Node = ov.get_parent()
	if parent_n != null and is_instance_valid(parent_n):
		parent_n.remove_child(ov)
	ov.queue_free()


func _update_finale_overlay(ov: _FinaleTopLayer, h, g, st, chars: Array, theme: Dictionary) -> void:
	if ov == null or not is_instance_valid(ov):
		return
	_bind_overlay_host(ov, h, g)
	ov.payload = {
		"title": str(st.level_title),
		"chars": chars,
		"theme": theme
	}
	ov.set_active(true)


func _hide_finale_overlay(ov: _FinaleTopLayer) -> void:
	if ov != null and is_instance_valid(ov):
		ov.set_active(false)


func _paint_finale_overlay(cv: CanvasItem, h, g, payload: Dictionary) -> void:
	if payload.is_empty():
		return
	var title: String = str(payload.get("title", ""))
	var chars_raw: Variant = payload.get("chars", [])
	var chars: Array = chars_raw if chars_raw is Array else []
	var theme_raw: Variant = payload.get("theme", {})
	var theme: Dictionary = theme_raw if theme_raw is Dictionary else {"primary": C_CORAL, "accent": C_HONEY, "mood": "sunny", "scrim": Color(0.26, 0.15, 0.10, 1.0), "scrim_a": 0.14}
	var t: float = float(h.time)
	var motion: bool = bool(g.state.motion)

	# 1. 顶栏按钮护区托盘（位于庆祝粒子之上，温柔隔离贴边粒子）
	_paint_top_button_cushions(cv, g, theme, true)

	# 2. 顶栏标题与四字已完成进度条（位于庆祝粒子之上）
	_paint_top_story_bar(cv, h, g, title, chars, "finale", 4, theme, t, motion)

	# 3. 收尾「故事完成」放大独立四字块条 + 主按钮呼吸金环（位于庆祝粒子之上）
	_paint_finale_foreground(cv, h, g, chars, t, motion)

	# 4. 顶栏 4 枚图标按钮 + 底栏双按钮实体与文字（像素级对齐宿主按钮，稳居粒子之上）
	_paint_overlay_controls(cv, h, g)

	# 5. 兼容宿主浮动提示条(g.note)与切页淡入遮罩：统一下移避开终屏顶栏，并由宿主跳过底层重复绘制
	var note_s: String = str(g.note)
	if note_s != "" and float(g.note_age) > 0.0:
		var bar_bot: float = _finale_top_bar_y(g) + 36.0
		var note_y: float = maxf(109.0, bar_bot + 34.0)
		var max_ny: float = float(g.layout.safe.end.y) - 60.0
		if max_ny >= 109.0:
			note_y = minf(note_y, max_ny)
		var max_nw: float = minf(850.0, maxf(260.0, float(g.layout.safe.size.x) - 32.0))
		var nw: float = minf(max_nw, 56.0 + float(note_s.length()) * 26.0)
		var nr: Rect2 = _center_rect(640.0, note_y, nw, 52.0)
		_draw_box(cv, h, nr, Color("#fff6df"), 26, Color("#f2b15e"), 2, true)
		_draw_text(cv, h, note_s, Vector2(640.0, note_y - 1.0), 24, C_INK, 730, nw - 26.0, 0)
	if motion and float(g.fade) > 0.001:
		cv.draw_rect(g.layout.bounds, Color(1.0, 0.97, 0.83, float(g.fade) * 0.7), true)


func _paint_overlay_controls(cv: CanvasItem, h, g) -> void:
	if g == null or not (g.controls is Dictionary):
		return
	var pressed_id: String = str(g.pressed)
	for id_raw in g.controls:
		var key: String = str(id_raw)
		if key.begins_with("pref"):
			continue
		var entry_raw: Variant = g.controls[id_raw]
		if not (entry_raw is Array):
			continue
		var b: Array = entry_raw
		if b.size() < 5 or not (b[0] is Rect2):
			continue
		var rect: Rect2 = b[0]
		var label_txt: String = str(b[1])
		var icon_name: String = str(b[2])
		var primary: bool = bool(b[3])
		var tint: Color = b[4] if b[4] is Color else C_BTN_CORAL
		var is_pressed: bool = pressed_id == key
		_draw_overlay_button(cv, h, rect, label_txt, icon_name, primary, is_pressed, tint)


func _draw_overlay_button(cv: CanvasItem, h, rect: Rect2, title: String, icon: String, primary: bool, pressed: bool, tint: Color) -> void:
	var r: Rect2 = rect.grow(-3.0)
	if pressed:
		r.position.y += 4.0
	var rad: float = r.size.y * 0.5
	var base: Color = tint if primary else C_BTN_CREAM
	var fg_col: Color = Color.WHITE if primary else C_BTN_BROWN
	var wall: Color = tint.darkened(0.23) if primary else C_BTN_WALL_CREAM

	# 不重复画投影以免阴影发黑，直接用不透明厚墙与主体完全覆盖压入按钮区的粒子
	var wall_r: Rect2 = Rect2(r.position + Vector2(0.0, 3.0 if pressed else 6.0), r.size)
	_draw_rrect_fill(cv, wall_r, rad, wall)
	_draw_rrect_fill(cv, r, rad, base)
	if primary and title != "" and r.size.x >= 120.0:
		_draw_rrect_fill(cv, Rect2(r.position.x + rad * 0.72, r.position.y + 4.5, maxf(18.0, r.size.x - rad * 1.44), 4.0), 2.0, Color(1.0, 0.99, 0.95, 0.30))
	_draw_rrect_stroke(cv, r.grow(-1.5), maxf(2.0, rad - 1.5), C_BTN_RIM, 3.0)

	var c: Vector2 = r.get_center()
	if title == "":
		_draw_symbol(cv, icon, c, r.size.y * 0.28, fg_col if primary else C_BTN_CORAL)
	else:
		var text_sz: int = mini(36, int(r.size.y * 0.42))
		if icon != "":
			var compact: bool = r.size.x < 192.0
			var icon_r: float = r.size.y * (0.205 if compact else 0.224)
			var icon_x: float = r.position.x + minf(r.size.y * 0.48, maxf(30.0, r.size.x * 0.195))
			_draw_symbol(cv, icon, Vector2(icon_x, c.y), icon_r, fg_col)
			var icon_right_pad: float = icon_r * (0.85 if icon == "play" else 0.96)
			var tx0: float = icon_x + icon_r * 0.1 + icon_right_pad + (8.0 if compact else 10.0)
			var tx1: float = r.end.x - (16.0 if compact else 20.0)
			var tx: float = (tx0 + tx1) * 0.5
			var max_w: float = maxf(40.0, tx1 - tx0)
			_draw_text(cv, h, title, Vector2(tx, c.y - 1.0), text_sz, fg_col, 880, max_w, 0)
		else:
			_draw_text(cv, h, title, c + Vector2(0.0, -1.0), text_sz, fg_col, 880, r.size.x - 34.0, 0)


# ==============================================================================
# 二、未来步骤 3D 槽位环显隐隔离（P1-3：首步绝不提前露出后续步骤的发光引导环）
# ==============================================================================

func sync_future_slot_visibility(st, phase: String, step_idx: int) -> void:
	if st == null or st.scene == null or not (st.steps is Array):
		return
	var scene_nodes: Dictionary = st.scene.nodes
	if scene_nodes.is_empty():
		return

	# 非步骤/过渡阶段（finale/idle）恢复所有 3D 网格节点可见性（由节点自身 pivot.visible 决定）；
	# transition 过渡期仍按当前步口径隔离后续槽位，防止换步瞬间提前闪亮未来槽位。
	if (phase != "step" and phase != "transition") or step_idx < 0:
		for nid_raw in scene_nodes:
			var nid: String = str(nid_raw)
			var rec: Dictionary = scene_nodes[nid]
			var vis_raw: Variant = rec.get("visual", null)
			if vis_raw is Node3D and is_instance_valid(vis_raw):
				var v3d: Node3D = vis_raw as Node3D
				if not v3d.visible:
					v3d.visible = true
					st.scene.refresh_node_glow_fx(nid)
		return

	var steps_arr: Array = st.steps
	var used_now_or_before: Dictionary = {}
	for i in range(mini(step_idx + 1, steps_arr.size())):
		if steps_arr[i] is Dictionary:
			_collect_step_referenced_ids(steps_arr[i], used_now_or_before)

	# 仅收集属于后续步骤 drag 目标槽位、且形态为无子件 torus 引导环的节点
	var hide_future_slots: Dictionary = {}
	for k in range(step_idx + 1, steps_arr.size()):
		if not (steps_arr[k] is Dictionary):
			continue
		var fstep: Dictionary = steps_arr[k]
		if str(fstep.get("verb", "")) != "drag":
			continue
		var goal_raw: Variant = fstep.get("goal", {})
		if not (goal_raw is Dictionary):
			continue
		var goal: Dictionary = goal_raw
		var items_raw: Variant = goal.get("items", [])
		if not (items_raw is Array):
			continue
		var items: Array = items_raw
		for item_raw in items:
			if not (item_raw is Dictionary):
				continue
			var to_raw: Variant = (item_raw as Dictionary).get("to", null)
			if not (to_raw is String):
				continue
			var slot_id: String = str(to_raw)
			if slot_id == "" or used_now_or_before.has(slot_id) or not scene_nodes.has(slot_id):
				continue
			var srec: Dictionary = scene_nodes[slot_id]
			if str(srec.get("shape", "")) != "torus":
				continue
			var kids_raw: Variant = srec.get("children", [])
			if kids_raw is Array and not (kids_raw as Array).is_empty():
				continue
			var mat_name: String = str(srec.get("mat", ""))
			var hidden_on_done: bool = _step_hides_target(fstep, slot_id)
			if mat_name in ["glow", "gold"] or hidden_on_done:
				hide_future_slots[slot_id] = true

	# 只切换 MeshInstance3D visual.visible，绝不改逻辑 rec["visible"] 与 pivot.visible，
	# 并即时同步对应 3D 光晕片显隐，防止首帧、重玩与换步闪烁或漏发光
	for nid_raw in scene_nodes:
		var nid: String = str(nid_raw)
		var rec: Dictionary = scene_nodes[nid]
		var vis_raw: Variant = rec.get("visual", null)
		if vis_raw is Node3D and is_instance_valid(vis_raw):
			var v3d: Node3D = vis_raw as Node3D
			var want_vis: bool = not hide_future_slots.has(nid)
			if v3d.visible != want_vis:
				v3d.visible = want_vis
				st.scene.refresh_node_glow_fx(nid)
			elif not want_vis:
				st.scene.refresh_node_glow_fx(nid)


func _collect_step_referenced_ids(step_d: Dictionary, out: Dictionary) -> void:
	var goal_raw: Variant = step_d.get("goal", {})
	if goal_raw is Dictionary:
		var goal: Dictionary = goal_raw
		for k in ["node"]:
			var v: Variant = goal.get(k, "")
			if v is String and str(v) != "":
				out[str(v)] = true
		for list_k in ["targets", "decoys"]:
			var arr_raw: Variant = goal.get(list_k, [])
			if arr_raw is Array:
				for el in (arr_raw as Array):
					if el is String and str(el) != "":
						out[str(el)] = true
		var items_raw: Variant = goal.get("items", [])
		if items_raw is Array:
			for it_raw in (items_raw as Array):
				if it_raw is Dictionary:
					var it: Dictionary = it_raw
					if it.get("node", null) is String:
						out[str(it["node"])] = true
					if it.get("to", null) is String:
						out[str(it["to"])] = true
		var follow_raw: Variant = goal.get("follow", [])
		if follow_raw is Array:
			for fl_raw in (follow_raw as Array):
				if fl_raw is Dictionary and (fl_raw as Dictionary).get("target", null) is String:
					out[str((fl_raw as Dictionary)["target"])] = true

	var effs_raw: Variant = step_d.get("effects", [])
	if effs_raw is Array:
		for ev_raw in (effs_raw as Array):
			if ev_raw is Dictionary and (ev_raw as Dictionary).get("target", null) is String:
				out[str((ev_raw as Dictionary)["target"])] = true

	var ee_raw: Variant = step_d.get("each_effects", null)
	if ee_raw is Array:
		for el in (ee_raw as Array):
			if el is Dictionary and (el as Dictionary).get("target", null) is String:
				out[str((el as Dictionary)["target"])] = true
			elif el is Array:
				for sub_ev in (el as Array):
					if sub_ev is Dictionary and (sub_ev as Dictionary).get("target", null) is String:
						out[str((sub_ev as Dictionary)["target"])] = true
	elif ee_raw is Dictionary:
		var ee_d: Dictionary = ee_raw
		for k_raw in ee_d:
			var v_raw: Variant = ee_d[k_raw]
			if v_raw is Dictionary and (v_raw as Dictionary).get("target", null) is String:
				out[str((v_raw as Dictionary)["target"])] = true
			elif v_raw is Array:
				for sub_ev2 in (v_raw as Array):
					if sub_ev2 is Dictionary and (sub_ev2 as Dictionary).get("target", null) is String:
						out[str((sub_ev2 as Dictionary)["target"])] = true


func _step_hides_target(step_d: Dictionary, nid: String) -> bool:
	var effs_raw: Variant = step_d.get("effects", [])
	if not (effs_raw is Array):
		return false
	for ev_raw in (effs_raw as Array):
		if ev_raw is Dictionary:
			var ev: Dictionary = ev_raw
			if str(ev.get("op", "")) == "hide" and str(ev.get("target", "")) == nid:
				return true
	return false


# ==============================================================================
# 三、场景配色融合与四汉字数据提取（全 300 关通用，零硬编码）
# ==============================================================================

func _resolve_scene_theme(st, g) -> Dictionary:
	var primary: Color = C_CORAL
	var accent: Color = C_HONEY
	var mood: String = "sunny"
	var has_pal_pri: bool = false
	var has_pal_acc: bool = false

	if st != null and st.scene != null:
		mood = str(st.scene.mood_id)
		var pal_raw: Variant = st.scene.palette
		if pal_raw is Dictionary:
			var pal: Dictionary = pal_raw
			if pal.has("primary") and pal["primary"] is Color:
				primary = pal["primary"]
				has_pal_pri = true
			if pal.has("accent") and pal["accent"] is Color:
				accent = pal["accent"]
				has_pal_acc = true

	if g != null and g.trip != null:
		var areas_n: int = int(g.trip.areas.size())
		if areas_n > 0:
			var z: int = clampi(int(st.area_id) - 1, 0, areas_n - 1)
			if not has_pal_pri:
				primary = g.trip.tone(z)
			if not has_pal_acc:
				accent = g.trip.accent(z)

	# 规范主题色明度，避免在白底或亮天上过浅发灰或过暗发黑
	var lum: float = primary.get_luminance()
	if lum > 0.72:
		primary = primary.darkened(0.28)
	elif lum < 0.14:
		primary = primary.lightened(0.26)

	var acc_lum: float = accent.get_luminance()
	if acc_lum > 0.78:
		accent = accent.darkened(0.22)
	elif acc_lum < 0.14:
		accent = accent.lightened(0.28)

	var scrim: Color = Color(0.26, 0.15, 0.10, 1.0)
	var scrim_a: float = 0.14
	match mood:
		"night":
			scrim = Color(0.08, 0.11, 0.25, 1.0)
			scrim_a = 0.22
		"cool":
			scrim = Color(0.11, 0.22, 0.34, 1.0)
			scrim_a = 0.15
		"sunset":
			scrim = Color(0.32, 0.14, 0.16, 1.0)
			scrim_a = 0.16

	return {
		"primary": primary,
		"accent": accent,
		"mood": mood,
		"scrim": scrim,
		"scrim_a": scrim_a
	}


func _collect_story_chars(st, g) -> Array:
	var out: Array = []
	var steps_arr: Array = st.steps if st.steps is Array else []
	var gid: int = int(st.group_id)
	var letters: String = str(st.level_letters)
	if letters == "" and g != null and g.trip != null and gid >= 0 and gid < int(g.trip.groups.size()):
		var grp_d: Dictionary = g.trip.groups[gid]
		letters = str(grp_d.get("letters", ""))

	for i in range(4):
		var ch: String = ""
		var cid: int = clampi(gid * 4 + i, 0, 1199)
		if i < steps_arr.size() and steps_arr[i] is Dictionary:
			var step_d: Dictionary = steps_arr[i]
			ch = str(step_d.get("char", ""))
			if step_d.has("card"):
				cid = clampi(int(step_d.get("card", cid)), 0, 1199)
		if ch == "" and i < letters.length():
			ch = letters.substr(i, 1)

		var py: String = ""
		var word: String = ""
		if g != null and g.trip != null and cid >= 0 and cid < int(g.trip.cards.size()):
			var card_d: Dictionary = g.trip.cards[cid]
			if ch == "":
				ch = str(card_d.get("c", ""))
			py = str(card_d.get("py", ""))
			word = str(card_d.get("word", ""))

		out.append({
			"char": ch,
			"py": py,
			"word": word,
			"card": cid
		})
	return out


func _top_safe_span(g) -> Vector2:
	var left_x: float = float(g.layout.left_edge) + 216.0
	var right_x: float = float(g.layout.right_edge) - 216.0
	if g != null and g.controls is Dictionary:
		for key_raw in g.controls:
			var entry_raw: Variant = g.controls[key_raw]
			if not entry_raw is Array:
				continue
			var arr: Array = entry_raw
			if arr.size() > 0 and arr[0] is Rect2:
				var r: Rect2 = arr[0]
				if r.get_center().y < 140.0:
					if r.get_center().x < 640.0:
						left_x = maxf(left_x, r.end.x + 12.0)
					else:
						right_x = minf(right_x, r.position.x - 12.0)
	var half_span: float = maxf(180.0, minf(640.0 - left_x, right_x - 640.0))
	return Vector2(640.0 - half_span, 640.0 + half_span)


func _control_rect(g, id: String, fallback: Rect2) -> Rect2:
	if g != null and g.controls is Dictionary and g.controls.has(id):
		var entry_raw: Variant = g.controls[id]
		if entry_raw is Array:
			var arr: Array = entry_raw
			if arr.size() > 0 and arr[0] is Rect2:
				return arr[0]
	return fallback


func _step_top_bar_y(g) -> float:
	# 互动顶栏常规对齐 top_y，仅在超大顶部安全区突破 layout 上限时再下让防裁切
	return maxf(float(g.layout.top_y), float(g.layout.safe.position.y) + 38.0)


func _finale_top_bar_y(g) -> float:
	# 终屏顶栏下界始终随安全区抬升，防止 safe_top > 26 时 clampf 上下界倒挂压出状态栏
	var min_y: float = float(g.layout.safe.position.y) + 42.0
	return clampf(float(g.layout.top_y) - 1.0, min_y, maxf(68.0, min_y))


func _top_toolbar_corner_rects(g) -> Array[Rect2]:
	# 仅收集真实注册的顶栏左右角按钮托盘矩形，供挖孔/窄安全区局部避让，不增加整屏顶部平移盲区
	var out: Array[Rect2] = []
	if g == null or not (g.controls is Dictionary):
		return out
	var left_r: Rect2 = Rect2()
	var right_r: Rect2 = Rect2()
	var has_l: bool = false
	var has_r: bool = false
	var top_btn_ids: Array[String] = ["back", "trip_story_restart", "trip_listen", "settings"]
	for cid in top_btn_ids:
		if not g.controls.has(cid):
			continue
		var entry_raw: Variant = g.controls[cid]
		if not (entry_raw is Array):
			continue
		var arr: Array = entry_raw
		if arr.size() > 0 and arr[0] is Rect2:
			var r: Rect2 = arr[0]
			if r.get_center().x < 640.0:
				left_r = r if not has_l else left_r.merge(r)
				has_l = true
			else:
				right_r = r if not has_r else right_r.merge(r)
				has_r = true
	if has_l:
		out.append(left_r.grow_individual(8.0, 5.0, 8.0, 7.0))
	if has_r:
		out.append(right_r.grow_individual(8.0, 5.0, 8.0, 7.0))
	return out


func _push_out_top_toolbar_corners(
	pt: Vector2, g, pad_x: float, pad_top: float, pad_bot: float,
	min_x: float, max_x: float, min_y: float, max_y: float
) -> Vector2:
	# 仅当点落入真实注册的左右角工具按钮托盘外扩区时，沿最短可行轴最小幅推出
	if g == null or not (g.controls is Dictionary):
		return pt
	var left_r: Rect2 = Rect2()
	var right_r: Rect2 = Rect2()
	var has_l: bool = false
	var has_r: bool = false
	var top_btn_ids: Array[String] = ["back", "trip_story_restart", "trip_listen", "settings"]
	for cid in top_btn_ids:
		if not g.controls.has(cid):
			continue
		var entry_raw: Variant = g.controls[cid]
		if not (entry_raw is Array):
			continue
		var arr: Array = entry_raw
		if arr.size() > 0 and arr[0] is Rect2:
			var r: Rect2 = arr[0]
			if r.get_center().x < 640.0:
				left_r = r if not has_l else left_r.merge(r)
				has_l = true
			else:
				right_r = r if not has_r else right_r.merge(r)
				has_r = true
	var out: Vector2 = pt
	if has_l:
		var gl: Rect2 = left_r.grow_individual(8.0 + pad_x, 5.0 + pad_top, 8.0 + pad_x, 7.0 + pad_bot)
		if gl.has_point(out):
			var dy_l: float = gl.end.y - out.y
			var dx_l: float = gl.end.x - out.x
			if dy_l <= dx_l and gl.end.y <= max_y:
				out.y = clampf(gl.end.y, min_y, max_y)
			elif gl.end.x <= max_x:
				out.x = clampf(gl.end.x, min_x, max_x)
			else:
				out.y = clampf(gl.end.y, min_y, max_y)
	if has_r:
		var gr: Rect2 = right_r.grow_individual(8.0 + pad_x, 5.0 + pad_top, 8.0 + pad_x, 7.0 + pad_bot)
		if gr.has_point(out):
			var dy_r: float = gr.end.y - out.y
			var dx_r: float = out.x - gr.position.x
			if dy_r <= dx_r and gr.end.y <= max_y:
				out.y = clampf(gr.end.y, min_y, max_y)
			elif gr.position.x >= min_x:
				out.x = clampf(gr.position.x, min_x, max_x)
			else:
				out.y = clampf(gr.end.y, min_y, max_y)
	return out


# ==============================================================================
# 四、顶栏轻护底 + 标题空心星徽章（P2-1）与四汉字贯通导航条
# ==============================================================================

func _paint_top_gradient(cv: CanvasItem, g, theme: Dictionary) -> void:
	var bounds: Rect2 = g.layout.bounds
	var top_ref: float = maxf(_step_top_bar_y(g), float(g.layout.toolbar_y))
	var scrim_c: Color = theme["scrim"]
	var scrim_a: float = float(theme["scrim_a"])

	# 极轻三段式顶部渐变护底，覆盖至工具栏按钮下沿以防截断按钮，且不压暗舞台主景
	var y_start: float = bounds.position.y
	var band_h: float = maxf(48.0, (top_ref + 44.0) - y_start)
	var s1: float = band_h * 0.42
	var s2: float = band_h * 0.34
	var s3: float = band_h * 0.24
	cv.draw_rect(Rect2(bounds.position.x, y_start, bounds.size.x, s1), Color(scrim_c, scrim_a), true)
	cv.draw_rect(Rect2(bounds.position.x, y_start + s1, bounds.size.x, s2), Color(scrim_c, scrim_a * 0.52), true)
	cv.draw_rect(Rect2(bounds.position.x, y_start + s1 + s2, bounds.size.x, s3), Color(scrim_c, scrim_a * 0.18), true)


func _paint_top_button_cushions(cv: CanvasItem, g, theme: Dictionary, finale_guard: bool) -> void:
	var scrim_c: Color = theme["scrim"]
	var scrim_a: float = float(theme["scrim_a"])
	var left_r: Rect2 = Rect2()
	var right_r: Rect2 = Rect2()
	var has_l: bool = false
	var has_r: bool = false
	var top_btn_ids: Array[String] = ["back", "trip_story_restart", "trip_listen", "settings"]
	for cid in top_btn_ids:
		if g.controls.has(cid):
			var entry_raw: Variant = g.controls[cid]
			if not entry_raw is Array:
				continue
			var arr: Array = entry_raw
			if arr.size() > 0 and arr[0] is Rect2:
				var r: Rect2 = arr[0]
				if r.get_center().x < 640.0:
					left_r = r if not has_l else left_r.merge(r)
					has_l = true
				else:
					right_r = r if not has_r else right_r.merge(r)
					has_r = true

	var fill_a: float = clampf(scrim_a + 0.32, 0.44, 0.56) if finale_guard else (scrim_a + 0.12)
	var gx: float = 12.0 if finale_guard else 8.0
	var gt: float = 8.0 if finale_guard else 5.0
	var gb: float = 10.0 if finale_guard else 7.0
	var rim_a: float = 0.42 if finale_guard else 0.24
	if has_l:
		var pad_l: Rect2 = left_r.grow_individual(gx, gt, gx, gb)
		_draw_rrect_fill(cv, pad_l, pad_l.size.y * 0.5, Color(scrim_c, fill_a))
		_draw_rrect_stroke(cv, pad_l, pad_l.size.y * 0.5, Color(C_CREAM_HI, rim_a), 2.0)
	if has_r:
		var pad_r: Rect2 = right_r.grow_individual(gx, gt, gx, gb)
		_draw_rrect_fill(cv, pad_r, pad_r.size.y * 0.5, Color(scrim_c, fill_a))
		_draw_rrect_stroke(cv, pad_r, pad_r.size.y * 0.5, Color(C_CREAM_HI, rim_a), 2.0)


func _paint_top_story_bar(cv: CanvasItem, h, g, title: String, chars: Array, phase: String, step_idx: int, theme: Dictionary, t: float, motion: bool) -> void:
	if phase == "finale" and bool(_finale_bottom_metrics(g)["compact_bottom"]):
		_paint_finale_compact_top_bar(cv, h, g, title, chars, t, motion)
		return

	var span: Vector2 = _top_safe_span(g)
	var avail_w: float = span.y - span.x
	var safe_top: float = float(g.layout.safe.position.y)
	var is_finale: bool = phase == "finale"
	var is_trans: bool = phase == "transition"
	var active_idx: int = clampi(step_idx, 0, 3)
	var theme_pri: Color = theme["primary"]

	# 互动阶段中心严格对齐 top_y，终屏兼容高顶部安全区，确保手机端顶部留足舒适边距且不抢舞台
	var bar_y: float = _finale_top_bar_y(g) if is_finale else _step_top_bar_y(g)
	var active_pop_h: float = 74.0
	if not is_finale:
		var view_sz: Vector2 = g.layout.view
		var bounds_top: float = float(g.layout.bounds.position.y)
		var eff_safe_top: float = safe_top
		if view_sz.y > 0.0 and (view_sz.x / view_sz.y) < 1.75:
			eff_safe_top = maxf(eff_safe_top, bounds_top + clampf(float(g.layout.origin.y), 0.0, 13.0))
		var avail_top: float = maxf(40.0, bar_y - eff_safe_top)
		# 预留 >= 16 设计单位（1080p 手机 24 物理像素）舒适顶边距 + 5.0 外发光峰值外扩
		active_pop_h = clampf((avail_top - 16.0 - 5.0) * 2.0, 64.0, 74.0)

	# 计算标题段与四字卡段布局，保证紧屏（654px）下也零裁切、零撞顶栏按钮
	var title_w: float = 0.0
	if title != "":
		title_w = clampf(float(title.length()) * 31.0 + 48.0, 150.0, 210.0)
	var compact: bool = avail_w < 580.0
	var gap: float = 8.0 if compact else 11.0
	var tile_ws: Array[float] = []
	var tiles_total_w: float = 0.0
	for i in range(4):
		var tw: float = 54.0 if compact else 58.0
		if is_finale:
			tw = 62.0 if compact else 68.0
		elif i == active_idx:
			tw = 68.0 if compact else 76.0
		elif i < active_idx:
			tw = 56.0 if compact else 60.0
		tile_ws.append(tw)
		tiles_total_w += tw
	tiles_total_w += gap * 3.0

	var sep_w: float = 20.0 if title_w > 0.0 else 0.0
	var pad_x: float = 18.0 if compact else 22.0
	var bar_w: float = title_w + sep_w + tiles_total_w + pad_x * 2.0
	var max_bar_w: float = maxf(220.0, avail_w - 8.0)
	if bar_w > max_bar_w and title_w > 0.0:
		var excess: float = bar_w - max_bar_w
		var min_tw: float = 96.0
		if title_w > min_tw:
			var shrink: float = minf(excess, title_w - min_tw)
			title_w -= shrink
			bar_w -= shrink
		if bar_w > max_bar_w:
			# 极窄安全区下优先保住四字进度链，避免顶栏压盖两侧工具按钮
			bar_w -= (title_w + sep_w)
			title_w = 0.0
			sep_w = 0.0
	if bar_w > max_bar_w:
		gap = 6.0
		pad_x = 12.0
		var avail_tiles: float = maxf(180.0, max_bar_w - pad_x * 2.0 - gap * 3.0)
		var raw_sum: float = 0.0
		for i in range(4):
			raw_sum += tile_ws[i]
		var scale_t: float = clampf(avail_tiles / maxf(1.0, raw_sum), 0.65, 1.0)
		tiles_total_w = gap * 3.0
		for i in range(4):
			tile_ws[i] = maxf(42.0, floorf(tile_ws[i] * scale_t))
			tiles_total_w += tile_ws[i]
		bar_w = pad_x * 2.0 + tiles_total_w

	var bar_h: float = 60.0 if is_finale else 54.0
	var bar_rad: int = 30 if is_finale else 27
	var bar_r: Rect2 = _center_rect(640.0, bar_y, bar_w, bar_h)

	if is_finale:
		var fin_pulse: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.78
		_paint_finale_sky_celebration(cv, bar_r, span, fin_pulse, t, motion)

	# 顶部绘本主框（固定常量色进 inkbox，前景护层走零缓存纯矢量）
	var base_drop: float = 4.0 if is_finale else 3.5
	_draw_box(cv, h, Rect2(bar_r.position + Vector2(0.0, base_drop), bar_r.size), C_BASE_CREAM, bar_rad, Color.TRANSPARENT, 0, true)
	_draw_box(cv, h, bar_r, C_CREAM, bar_rad, C_CREAM_HI, 3, false)
	_draw_rrect_fill(cv, Rect2(bar_r.position.x + 26.0, bar_r.position.y + 4.0, bar_r.size.x - 52.0, 4.5), 2.2, C_GLOSS)
	_draw_rrect_stroke(cv, bar_r.grow(-1.5), float(bar_rad) - 1.0, Color(theme_pri, 0.34), 2.2)

	var cur_x: float = bar_r.position.x + pad_x

	# 1) 左侧关卡标题区（P2-1：进行中用空心小星徽章，通关后点亮为实心金星，彻底消除误读 1/I）
	if title_w > 0.0:
		var star_c: Vector2 = Vector2(cur_x + 11.0, bar_y)
		_draw_title_star_badge(cv, star_c, is_finale)
		var txt_x0: float = cur_x + 25.0
		var txt_w: float = maxf(64.0, title_w - 27.0)
		_draw_text(cv, h, title, Vector2(txt_x0 + txt_w * 0.5, bar_y - 0.5), 30 if is_finale else 28, C_INK, 880, txt_w, 0)
		cur_x += title_w
		# 柔和虚线分隔
		var sep_x: float = cur_x + sep_w * 0.5
		var sep_half: float = 16.0 if is_finale else 14.0
		cv.draw_dashed_line(Vector2(sep_x, bar_y - sep_half), Vector2(sep_x, bar_y + sep_half), C_WARM_RIM, 2.2, 5.0)
		cur_x += sep_w

	# 2) 右侧四汉字贯通进度链（先绘连接线，再绘四枚字卡）
	var centers: Array[Vector2] = []
	var tx: float = cur_x
	for i in range(4):
		var tw: float = tile_ws[i]
		centers.append(Vector2(tx + tw * 0.5, bar_y))
		tx += tw + gap

	for i in range(3):
		var p0: Vector2 = centers[i]
		var p1: Vector2 = centers[i + 1]
		var seg_done: bool = is_finale or i < active_idx
		var line_col: Color = C_MINT if seg_done else C_WARM_RIM
		cv.draw_line(p0, p1, line_col, 4.0 if seg_done else 3.0, true)

	# 先绘非焦点字卡，最后置顶绘制当步焦点大字卡
	for i in range(4):
		if (not is_finale) and i == active_idx:
			continue
		var cinfo: Dictionary = chars[i]
		var is_done: bool = is_finale or i < active_idx
		_draw_top_hanzi_tile(cv, h, centers[i], tile_ws[i], cinfo, is_done, false, is_finale, theme_pri, t, motion, i, active_pop_h)

	if not is_finale and active_idx >= 0 and active_idx < chars.size():
		_draw_top_hanzi_tile(cv, h, centers[active_idx], tile_ws[active_idx], chars[active_idx], is_trans, true, false, theme_pri, t, motion, active_idx, active_pop_h)


func _paint_finale_compact_top_bar(cv: CanvasItem, h, g, title: String, chars: Array, t: float, motion: bool) -> void:
	# 长屏/紧凑手机终屏专属顶栏完成态：整合「故事完成」立体勋章、本关标题与清晰单行大四字，
	# 让底部双按钮摆脱 2×2 拥挤字格；全程受顶栏安全跨度约束，零截断、零撞按钮托盘。
	var span: Vector2 = _top_safe_span(g)
	var avail_w: float = span.y - span.x
	var max_bar_w: float = maxf(320.0, avail_w - 20.0)
	var bar_y: float = _finale_top_bar_y(g)
	var pulse: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.78
	var tile_n: int = mini(4, chars.size())

	var wide_bar: bool = max_bar_w >= 760.0
	var badge_txt: String = "故事完成"
	var badge_sz: int = 23 if wide_bar else 20
	var badge_h: float = 42.0 if wide_bar else 38.0
	var badge_rad_i: int = 21 if wide_bar else 19
	var badge_w: float = clampf(
		_measure_text_w(h, badge_txt, badge_sz, 880) + (48.0 if wide_bar else 42.0),
		144.0 if wide_bar else 122.0,
		162.0 if wide_bar else 140.0
	)

	var show_title: bool = title != ""
	var title_sz: int = 27 if wide_bar else 23
	var title_w: float = 0.0
	if show_title:
		title_w = clampf(
			_measure_text_w(h, title, title_sz, 880) + (12.0 if wide_bar else 10.0),
			96.0 if wide_bar else 82.0,
			168.0 if wide_bar else 134.0
		)
	var badge_title_gap: float = (14.0 if wide_bar else 10.0) if show_title else 0.0
	var sep_w: float = (20.0 if wide_bar else 14.0) if tile_n > 0 else 0.0
	var tile_w: float = 72.0 if wide_bar else 64.0
	var tile_h: float = 64.0 if wide_bar else 60.0
	var tile_font: int = 40 if wide_bar else 37
	var tile_gap: float = 12.0 if wide_bar else 9.0
	var pad_x: float = 18.0 if wide_bar else 14.0
	var tiles_total_w: float = (float(tile_n) * tile_w + float(maxi(0, tile_n - 1)) * tile_gap) if tile_n > 0 else 0.0

	var bar_w: float = pad_x * 2.0 + badge_w + badge_title_gap + title_w + sep_w + tiles_total_w
	if bar_w > max_bar_w and show_title:
		var excess_t: float = bar_w - max_bar_w
		var min_tw: float = 76.0
		if title_w > min_tw:
			var shrink_t: float = minf(excess_t, title_w - min_tw)
			title_w -= shrink_t
			bar_w -= shrink_t
		if bar_w > max_bar_w:
			# 极窄异形安全区下优先保住「故事完成」勋章与完整单行四字
			bar_w -= (title_w + badge_title_gap)
			title_w = 0.0
			badge_title_gap = 0.0
			show_title = false
	if bar_w > max_bar_w and tile_n > 0:
		tile_gap = 6.0
		var avail_tiles: float = maxf(float(tile_n) * 48.0, max_bar_w - (pad_x * 2.0 + badge_w + sep_w))
		tile_w = clampf((avail_tiles - float(maxi(0, tile_n - 1)) * tile_gap) / float(tile_n), 48.0, tile_w)
		tiles_total_w = float(tile_n) * tile_w + float(maxi(0, tile_n - 1)) * tile_gap
		bar_w = pad_x * 2.0 + badge_w + sep_w + tiles_total_w
		if bar_w > max_bar_w:
			# 极端窄安全区继续收紧内距与勋章宽，确保不撞左右工具按钮托盘
			pad_x = 10.0
			sep_w = 10.0
			badge_w = minf(badge_w, 112.0)
			var tight_tiles: float = maxf(float(tile_n) * 40.0, max_bar_w - (pad_x * 2.0 + badge_w + sep_w))
			tile_w = clampf((tight_tiles - float(maxi(0, tile_n - 1)) * tile_gap) / float(tile_n), 40.0, tile_w)
			tiles_total_w = float(tile_n) * tile_w + float(maxi(0, tile_n - 1)) * tile_gap
			bar_w = pad_x * 2.0 + badge_w + sep_w + tiles_total_w
		tile_font = mini(tile_font, int(roundf(tile_w * 0.58)))

	var bar_h: float = 62.0 if wide_bar else 58.0
	var bar_rad_i: int = 31 if wide_bar else 29
	var bar_rad: float = float(bar_rad_i)
	var bar_r: Rect2 = _center_rect(640.0, bar_y, bar_w, bar_h)

	# 0) 顶栏安全空域通关庆祝层（彩旗、飘带与星辉，稳居荣誉条后方且绝不遮挡伙伴、四字卡与舞台道具）
	_paint_finale_sky_celebration(cv, bar_r, span, pulse, t, motion)

	# 1) 薄荷金边软糖荣誉外框（与平板端「故事完成」条质感一脉相承，固定常量色与圆角入 inkbox）
	_draw_rrect_stroke(cv, bar_r.grow(3.0 + (1.5 * pulse if motion else 0.8)), bar_rad + 3.5, Color(C_HONEY, 0.34 + 0.24 * pulse), 3.4)
	_draw_box(cv, h, Rect2(bar_r.position + Vector2(0.0, 4.0), bar_r.size), C_BASE_MINT, bar_rad_i, Color.TRANSPARENT, 0, true)
	_draw_box(cv, h, bar_r, C_CREAM, bar_rad_i, C_MINT, 3, false)
	_draw_rrect_fill(cv, Rect2(bar_r.position.x + 26.0, bar_r.position.y + 4.5, maxf(24.0, bar_r.size.x - 52.0), 4.5), 2.2, C_GLOSS)
	_draw_rrect_stroke(cv, bar_r.grow(-3.5), maxf(4.0, bar_rad - 3.5), Color(C_HONEY, 0.36), 1.6)

	var cur_x: float = bar_r.position.x + pad_x

	# 2) 左段：立体蜜糖金「★ 故事完成」通关勋章
	var badge_r: Rect2 = _center_rect(cur_x + badge_w * 0.5, bar_y, badge_w, badge_h)
	_draw_rrect_fill(cv, Rect2(badge_r.position + Vector2(0.0, 2.5), badge_r.size), float(badge_rad_i), C_STAR_RIM)
	_draw_box(cv, h, badge_r, C_HONEY_BG, badge_rad_i, C_HONEY, 2, false)
	_draw_rrect_fill(cv, Rect2(badge_r.position.x + 14.0, badge_r.position.y + 3.0, maxf(16.0, badge_r.size.x - 28.0), 3.5), 1.7, C_GLOSS)
	var star_p: Vector2 = Vector2(badge_r.position.x + (19.0 if wide_bar else 16.5), bar_y)
	_draw_emblem(cv, star_p + Vector2(0.0, 1.0), 10.4 if wide_bar else 9.0, C_STAR_RIM, "star")
	_draw_emblem(cv, star_p, 10.2 if wide_bar else 8.8, C_CREAM_HI, "star")
	_draw_emblem(cv, star_p, 8.6 if wide_bar else 7.4, C_HONEY, "star")
	cv.draw_circle(star_p + Vector2(-2.2, -2.2), 1.8, C_CREAM_HI, true, -1.0, true)
	var btxt_x0: float = badge_r.position.x + (31.0 if wide_bar else 27.0)
	var btxt_x1: float = badge_r.end.x - (10.0 if wide_bar else 8.0)
	_draw_text(cv, h, badge_txt, Vector2((btxt_x0 + btxt_x1) * 0.5, bar_y - 0.5), badge_sz, C_INK, 880, maxf(40.0, btxt_x1 - btxt_x0), 0)
	cur_x += badge_w

	# 3) 中段：清晰关卡标题与柔和虚线分隔
	if show_title and title_w > 0.0:
		cur_x += badge_title_gap
		_draw_text(cv, h, title, Vector2(cur_x + title_w * 0.5, bar_y - 0.5), title_sz, C_INK, 880, title_w, 0)
		cur_x += title_w

	if tile_n > 0:
		var sep_x: float = cur_x + sep_w * 0.5
		cv.draw_dashed_line(Vector2(sep_x, bar_y - 16.0), Vector2(sep_x, bar_y + 16.0), C_WARM_RIM, 2.2, 5.0)
		cur_x += sep_w

		# 4) 右段：放大单行四字已完成字卡链（沿用原有 _draw_mini_check 与通用字形）
		var centers: Array[Vector2] = []
		var tx: float = cur_x
		for i in range(tile_n):
			centers.append(Vector2(tx + tile_w * 0.5, bar_y))
			tx += tile_w + tile_gap

		for i in range(tile_n - 1):
			cv.draw_line(centers[i], centers[i + 1], C_MINT, 4.2, true)

		for i in range(tile_n):
			var c_raw: Variant = chars[i]
			var cinfo: Dictionary = c_raw if c_raw is Dictionary else {}
			_draw_top_hanzi_tile(cv, h, centers[i], tile_w, cinfo, true, false, true, C_MINT, t, motion, i, 74.0, tile_h, tile_font, true)


func _paint_finale_sky_celebration(cv: CanvasItem, bar_r: Rect2, span: Vector2, pulse: float, t: float, motion: bool) -> void:
	# 通关上空绘本庆祝层：仅落于顶栏两侧开放天域（严格避开按钮托盘、四字荣誉条、两侧伙伴与中央舞台内容），
	# 开启动效时轻缓摇曳闪烁，无动效时同样饱满清晰。
	var bar_y: float = bar_r.get_center().y
	var bar_rad: float = bar_r.size.y * 0.5
	var left_gap: float = bar_r.position.x - span.x
	var right_gap: float = span.y - bar_r.end.x

	# 1) 荣誉条外围柔和暖金庆典光晕（底部仅外扩 4px，绝不下压舞台道具）
	_draw_rrect_fill(cv, bar_r.grow_individual(10.0, 5.0, 10.0, 4.0), bar_rad + 6.0, Color(C_HONEY, 0.14 + 0.06 * pulse))

	# 2) 两侧对称燕尾彩带飘尾（收于 bar_r 垂直高度内，紧贴荣誉条两端后方）
	var has_ribbons: bool = left_gap >= 40.0 and right_gap >= 40.0
	if has_ribbons:
		_draw_finale_ribbon_tails(cv, bar_r, t, motion)

	# 3) 两侧开放上空绘本小彩旗挂绳与安全区星心点缀
	var rib_pad: float = 28.0 if has_ribbons else 10.0
	var lx0: float = span.x + 12.0
	var lx1: float = bar_r.position.x - rib_pad
	var rx0: float = bar_r.end.x + rib_pad
	var rx1: float = span.y - 12.0
	var left_sky_w: float = lx1 - lx0
	var right_sky_w: float = rx1 - rx0

	if left_sky_w >= 68.0:
		_draw_finale_bunting(cv, lx0, lx1, bar_y, -1.0, t, motion)
		var lb0: float = sin(t * 2.7 + 0.4) * 3.0 if motion else 0.0
		var lb1: float = sin(t * 2.5 + 1.9) * 2.5 if motion else 0.0
		_draw_finale_sky_token(cv, Vector2(lerpf(lx0, lx1, 0.36), bar_y + 44.0 + lb0), 10.2, C_HONEY, "star")
		_draw_finale_sky_token(cv, Vector2(lerpf(lx0, lx1, 0.78), bar_y + 34.0 + lb1), 7.6, C_FINALE_PINK, "heart")
		_draw_sparkle(cv, Vector2(lerpf(lx0, lx1, 0.14), bar_y + 26.0), 6.8 + (1.6 * pulse if motion else 0.0), C_CREAM_HI)
		_draw_soft_dot(cv, Vector2(lerpf(lx0, lx1, 0.60), bar_y + 52.0 - lb1 * 0.5), 4.4, C_CREAM_HI)
		_draw_soft_dot(cv, Vector2(lerpf(lx0, lx1, 0.60), bar_y + 52.0 - lb1 * 0.5), 3.0, C_MINT)
	elif left_gap >= 24.0:
		var sp_l: float = 7.4 + (1.8 * pulse if motion else 0.0)
		_draw_sparkle(cv, Vector2(bar_r.position.x - 14.0, bar_y - 6.0), sp_l, C_HONEY)
		_draw_finale_sky_token(cv, Vector2(bar_r.position.x - 17.0, bar_y + 13.0), 5.6, C_CREAM_HI, "star")

	if right_sky_w >= 68.0:
		_draw_finale_bunting(cv, rx0, rx1, bar_y, 1.0, t, motion)
		var rb0: float = sin(t * 2.7 + 1.5) * 3.0 if motion else 0.0
		var rb1: float = sin(t * 2.5 + 3.0) * 2.5 if motion else 0.0
		_draw_finale_sky_token(cv, Vector2(lerpf(rx0, rx1, 0.64), bar_y + 44.0 + rb0), 10.2, C_HONEY, "star")
		_draw_finale_sky_token(cv, Vector2(lerpf(rx0, rx1, 0.22), bar_y + 34.0 + rb1), 7.6, C_MINT, "heart")
		_draw_sparkle(cv, Vector2(lerpf(rx0, rx1, 0.86), bar_y + 26.0), 6.8 + (1.6 * pulse if motion else 0.0), C_CREAM_HI)
		_draw_soft_dot(cv, Vector2(lerpf(rx0, rx1, 0.40), bar_y + 52.0 - rb1 * 0.5), 4.4, C_CREAM_HI)
		_draw_soft_dot(cv, Vector2(lerpf(rx0, rx1, 0.40), bar_y + 52.0 - rb1 * 0.5), 3.0, C_CORAL)
	elif right_gap >= 24.0:
		var sp_r: float = 7.4 + (1.8 * pulse if motion else 0.0)
		_draw_sparkle(cv, Vector2(bar_r.end.x + 14.0, bar_y - 6.0), sp_r, C_CREAM_HI)
		_draw_finale_sky_token(cv, Vector2(bar_r.end.x + 17.0, bar_y + 13.0), 5.6, C_HONEY, "star")


func _draw_finale_ribbon_tails(cv: CanvasItem, bar_r: Rect2, t: float, motion: bool) -> void:
	var bar_y: float = bar_r.get_center().y
	for s_idx in range(2):
		var sd: float = -1.0 if s_idx == 0 else 1.0
		var sway: float = sin(t * 2.8 + float(s_idx) * 1.4) * 1.4 if motion else 0.0
		var ax: float = (bar_r.position.x + 12.0) if s_idx == 0 else (bar_r.end.x - 12.0)
		var tip_x: float = ax + sd * 34.0
		var notch_x: float = ax + sd * 24.0
		var top_y: float = bar_y - 12.0
		var bot_y: float = bar_y + 14.0
		var mid_y: float = bar_y + 1.0 + sway
		var sh_pts: PackedVector2Array = PackedVector2Array([
			Vector2(ax, top_y + 3.0),
			Vector2(tip_x, top_y + 2.0 + sway),
			Vector2(notch_x, mid_y + 3.0),
			Vector2(tip_x, bot_y + 2.0 + sway),
			Vector2(ax, bot_y + 3.0)
		])
		cv.draw_colored_polygon(sh_pts, Color(C_OUTLINE, 0.24))
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(ax, top_y),
			Vector2(tip_x, top_y - 1.0 + sway),
			Vector2(notch_x, mid_y),
			Vector2(tip_x, bot_y - 1.0 + sway),
			Vector2(ax, bot_y)
		])
		cv.draw_colored_polygon(pts, C_CORAL)
		var rim_pts: PackedVector2Array = pts.duplicate()
		rim_pts.append(pts[0])
		cv.draw_polyline(rim_pts, C_CREAM_HI, 2.2, true)
		cv.draw_line(Vector2(ax, bar_y - 4.0), Vector2(notch_x - sd * 2.0, bar_y - 4.5 + sway * 0.7), Color(C_HONEY, 0.90), 2.6, true)


func _draw_finale_bunting(cv: CanvasItem, x0: float, x1: float, base_y: float, side_sign: float, t: float, motion: bool) -> void:
	var span_w: float = x1 - x0
	if span_w < 68.0:
		return
	var outer_y: float = base_y - 20.0
	var inner_y: float = base_y - 14.0
	var p0: Vector2 = Vector2(x0, outer_y if side_sign < 0.0 else inner_y)
	var p2: Vector2 = Vector2(x1, inner_y if side_sign < 0.0 else outer_y)
	var p1: Vector2 = Vector2((x0 + x1) * 0.5, base_y + 10.0)

	var cord_pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 12
	for s_i in range(segs + 1):
		cord_pts.append(_quad_bezier(p0, p1, p2, float(s_i) / float(segs)))
	cv.draw_polyline(cord_pts, Color(C_OUTLINE, 0.48), 3.8, true)
	cv.draw_polyline(cord_pts, C_HONEY, 2.0, true)

	var count_f: int = clampi(int(span_w / 42.0), 2, 4)
	var flag_hw: float = clampf(span_w / (float(count_f) * 2.9), 9.0, 13.5)
	var flag_h: float = clampf(flag_hw * 1.65, 16.0, 21.0)
	for i in range(count_f):
		var u_c: float = (float(i) + 0.5) / float(count_f)
		var u_a: float = clampf(u_c - flag_hw / maxf(span_w, 1.0), 0.04, 0.96)
		var u_b: float = clampf(u_c + flag_hw / maxf(span_w, 1.0), 0.04, 0.96)
		var pa: Vector2 = _quad_bezier(p0, p1, p2, u_a)
		var pb: Vector2 = _quad_bezier(p0, p1, p2, u_b)
		var top_mid: Vector2 = (pa + pb) * 0.5
		var sway_x: float = sin(t * 2.5 + float(i) * 1.15 + (0.0 if side_sign < 0.0 else 1.7)) * 2.0 if motion else 0.0
		var tip_p: Vector2 = top_mid + Vector2(sway_x, flag_h)
		var col_idx: int = (i + (0 if side_sign < 0.0 else 2)) % 4
		var flag_col: Color = C_CORAL
		match col_idx:
			1:
				flag_col = C_HONEY
			2:
				flag_col = C_MINT
			3:
				flag_col = C_FINALE_PINK

		var sh_tri: PackedVector2Array = PackedVector2Array([
			pa + Vector2(0.0, 2.2),
			pb + Vector2(0.0, 2.2),
			tip_p + Vector2(0.0, 2.4)
		])
		cv.draw_colored_polygon(sh_tri, Color(C_OUTLINE, 0.22))
		var tri: PackedVector2Array = PackedVector2Array([pa, pb, tip_p])
		cv.draw_colored_polygon(tri, flag_col)
		var rim: PackedVector2Array = PackedVector2Array([pa, pb, tip_p, pa])
		cv.draw_polyline(rim, Color(C_OUTLINE, 0.66), 1.8, true)
		cv.draw_line(pa.lerp(pb, 0.18) + Vector2(0.0, 2.2), pa.lerp(pb, 0.82) + Vector2(0.0, 2.2), Color(C_CREAM_HI, 0.72), 1.6, true)

	_draw_soft_dot(cv, p0, 4.2, C_CREAM_HI)
	_draw_soft_dot(cv, p0, 2.8, C_HONEY)
	_draw_soft_dot(cv, p2, 4.2, C_CREAM_HI)
	_draw_soft_dot(cv, p2, 2.8, C_HONEY)


func _draw_finale_sky_token(cv: CanvasItem, pos: Vector2, rad: float, fill_col: Color, kind: String) -> void:
	# 绘本双描边星/心徽（深暖棕轻托影 + 奶油白边 + 高饱和糖芯），亮暗场景与静态帧皆清晰可读
	_draw_emblem(cv, pos + Vector2(0.0, 1.8), rad + 1.8, Color(C_OUTLINE, 0.42), kind)
	_draw_emblem(cv, pos, rad + 1.4, C_CREAM_HI, kind)
	_draw_emblem(cv, pos, rad * 0.86, fill_col, kind)
	if rad >= 7.0:
		cv.draw_circle(pos + Vector2(-rad * 0.22, -rad * 0.22), maxf(1.4, rad * 0.17), C_CREAM_HI, true, -1.0, true)


func _draw_title_star_badge(cv: CanvasItem, center_p: Vector2, filled: bool) -> void:
	if filled:
		_draw_emblem(cv, center_p, 10.0, C_HONEY, "star")
		cv.draw_circle(center_p + Vector2(-2.2, -2.2), 2.0, C_CREAM_HI, true, -1.0, true)
		return
	# 进行中：圆润空心小星徽章（浅金柔底 + 清晰暖金轮廓，与通关实心金星首尾呼应）
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(10):
		var mult: float = 1.0 if i % 2 == 0 else 0.54
		pts.append(center_p + Vector2.UP.rotated(PI * 0.2 * float(i)) * 9.5 * mult)
	cv.draw_colored_polygon(pts, Color(C_HONEY, 0.20))
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	cv.draw_polyline(ring, C_STAR_RIM, 2.3, true)


func _draw_top_hanzi_tile(cv: CanvasItem, h, center_p: Vector2, w: float, cinfo: Dictionary, is_done: bool, is_active: bool, is_finale: bool, theme_pri: Color, t: float, motion: bool, idx: int, active_h: float = 74.0, finale_tile_h: float = 62.0, finale_font_sz: int = 38, expanded_finale: bool = false) -> void:
	var ch: String = str(cinfo.get("char", ""))
	var py: String = str(cinfo.get("py", ""))

	if is_active:
		# 当步焦点字卡：与工具栏齐平且保留顶部呼吸边距 + 紧凑呼吸金光 + 原比例大字与清晰拼音
		var pulse: float = (sin(t * 3.8) * 0.5 + 0.5) if motion else 0.78
		var pop_h: float = active_h
		var k_h: float = pop_h / 74.0
		var r: Rect2 = _center_rect(center_p.x, center_p.y, w, pop_h)
		var glow_col: Color = C_MINT if is_done else C_HONEY
		var glow_pad: float = 2.2 + (1.2 * pulse if motion else 0.6)
		_draw_rrect_stroke(cv, r.grow(glow_pad), 16.0 + glow_pad, Color(glow_col, 0.42 + 0.32 * pulse), 3.2)
		_draw_rrect_fill(cv, Rect2(r.position + Vector2(0.0, 3.8), r.size), 16.0, C_BASE_MINT if is_done else C_BASE_CORAL)
		_draw_box(cv, h, r, C_PAPER, 16, C_MINT if is_done else C_CORAL, 3, false)
		_draw_rrect_fill(cv, Rect2(r.position.x + 14.0, r.position.y + 2.5, r.size.x - 28.0, 3.0), 1.5, C_MINT if is_done else theme_pri)
		if py != "":
			# 保留 18px 清晰拼音与 42px 粗圆大字比例（>=40 走原生 700W 圆体），同时拉开声调、嵌条与大字净距
			var py_sz: int = maxi(15, int(roundf(18.0 * k_h)))
			var ch_sz: int = maxi(36, int(roundf(42.0 * k_h)))
			_draw_text(cv, h, py, Vector2(center_p.x, r.position.y + 16.5 * k_h), py_sz, C_JADE if is_done else C_RED, 730, w - 11.0, 0)
			_draw_text(cv, h, ch, Vector2(center_p.x, center_p.y + 11.2 * k_h), ch_sz, C_JADE if is_done else C_INK, 880, w - 12.0, 0)
		else:
			var ch_only_sz: int = maxi(40, int(roundf(46.0 * k_h)))
			_draw_text(cv, h, ch, Vector2(center_p.x, center_p.y + 1.0), ch_only_sz, C_JADE if is_done else C_INK, 880, w - 12.0, 0)

		if is_done:
			_draw_mini_check(cv, Vector2(r.end.x - 1.0, r.position.y + 4.5), 10.5)
		else:
			var sp_r: float = 5.0 + (1.5 * pulse if motion else 0.0)
			_draw_sparkle(cv, Vector2(r.end.x + 1.5, r.position.y + 5.5), sp_r, C_HONEY)
		return

	if is_done:
		var th: float = finale_tile_h if (is_finale and expanded_finale) else (62.0 if is_finale else 48.0)
		var rad_d: int = 15 if is_finale else 13
		var r: Rect2 = _center_rect(center_p.x, center_p.y, w, th)
		if is_finale:
			var f_pulse: float = (sin(t * 3.4 + float(idx) * 0.7) * 0.5 + 0.5) if motion else 0.76
			_draw_rrect_stroke(cv, r.grow(3.0), 18.0, Color(C_HONEY, 0.34 + 0.28 * f_pulse), 3.6)
		_draw_rrect_fill(cv, Rect2(r.position + Vector2(0.0, 3.0 if is_finale else 2.6), r.size), float(rad_d), C_BASE_MINT)
		_draw_box(cv, h, r, C_MINT_BG, rad_d, C_MINT, 2, false)
		if is_finale and expanded_finale:
			_draw_rrect_fill(cv, Rect2(r.position.x + 12.0, r.position.y + 3.5, maxf(12.0, r.size.x - 24.0), 4.0), 2.0, C_GLOSS)
		var done_sz: int = finale_font_sz if (is_finale and expanded_finale) else (38 if is_finale else 31)
		var done_weight: int = 730 if (is_finale and expanded_finale and done_sz >= 40) else 880
		_draw_text(cv, h, ch, Vector2(center_p.x, center_p.y + 1.0), done_sz, C_JADE, done_weight, w - 12.0, 0)
		_draw_mini_check(cv, Vector2(r.end.x - 2.0, r.position.y + (3.0 if is_finale else 3.5)), 10.0 if is_finale else 9.5)
		return

	# 待完成字卡：清晰展示目标汉字，保持柔和秩序感
	var wr: Rect2 = _center_rect(center_p.x, center_p.y, w, 44.0)
	_draw_box(cv, h, wr, C_PAPER, 12, C_WARM_RIM, 2, false)
	_draw_text(cv, h, ch, Vector2(center_p.x, center_p.y + 1.0), 28, C_BROWN, 880, w - 12.0, 0)


func _draw_mini_check(cv: CanvasItem, p: Vector2, rad: float) -> void:
	if rad <= 0.5:
		return
	# 复用贴图缓存一次绘出完整圆章与白色圆头对勾，避免每完成一项叠加多次抗锯齿 draw_circle 与变换切批。
	var entry: Dictionary = _get_mini_check_entry(rad)
	var tex: ImageTexture = entry["tex"]
	var half_l: float = float(entry["half"]) * (rad / float(entry["rad"]))
	cv.draw_texture_rect(tex, Rect2(p.x - half_l, p.y - half_l, half_l * 2.0, half_l * 2.0), false)


func _get_mini_check_entry(rad: float) -> Dictionary:
	var key: int = maxi(2, int(roundf(rad * 2.0)))
	if _mini_check_tex_cache.has(key):
		return _mini_check_tex_cache[key]
	if _mini_check_tex_order.size() >= _MINI_CHECK_CACHE_MAX:
		var old_key: int = int(_mini_check_tex_order.pop_front())
		_mini_check_tex_cache.erase(old_key)

	var rad_q: float = float(key) * 0.5
	var half_logic: float = ceilf(rad_q + 4.0)
	var half_px: int = maxi(12, int(roundf(half_logic * _MINI_CHECK_SPP)))
	var tex_size: int = half_px * 2
	var inv_spp: float = half_logic / float(half_px)
	var half_f: float = float(half_px)
	var aa: float = maxf(0.55, inv_spp * 1.25)
	var inv_aa: float = 1.0 / aa
	var aa_half: float = aa * 0.5

	# 透明区预填暖白 RGB，避免双线性采样与 mipmap 在奶油白外圈边缘发灰。
	var bytes: PackedByteArray = _make_filled_rgba8(
		tex_size, tex_size,
		int(roundf(C_CREAM_HI.r * 255.0)),
		int(roundf(C_CREAM_HI.g * 255.0)),
		int(roundf(C_CREAM_HI.b * 255.0)),
		0
	)

	var sc: float = (rad_q * 0.54) / 20.0
	var c0x: float = -16.0 * sc
	var c0y: float = 0.0
	var c1x: float = -4.0 * sc
	var c1y: float = 12.0 * sc
	var c2x: float = 16.0 * sc
	var c2y: float = -12.0 * sc
	var s1_abx: float = c1x - c0x
	var s1_aby: float = c1y - c0y
	var s1_inv: float = 1.0 / maxf(0.0001, s1_abx * s1_abx + s1_aby * s1_aby)
	var s2_abx: float = c2x - c1x
	var s2_aby: float = c2y - c1y
	var s2_inv: float = 1.0 / maxf(0.0001, s2_abx * s2_abx + s2_aby * s2_aby)
	var chk_r: float = 3.5 * sc
	var chk_bound: float = 16.0 * sc + chk_r + aa_half + 0.5

	var sh_r: float = C_SHADOW.r
	var sh_g: float = C_SHADOW.g
	var sh_b: float = C_SHADOW.b
	var sh_a: float = C_SHADOW.a
	var mt_r: float = C_MINT.r
	var mt_g: float = C_MINT.g
	var mt_b: float = C_MINT.b
	var cr_r: float = C_CREAM_HI.r
	var cr_g: float = C_CREAM_HI.g
	var cr_b: float = C_CREAM_HI.b
	var sh_r8: int = int(roundf(sh_r * 255.0))
	var sh_g8: int = int(roundf(sh_g * 255.0))
	var sh_b8: int = int(roundf(sh_b * 255.0))

	var r_outer_skip: float = rad_q + 1.0 + aa_half + 0.5
	var r_outer_skip2: float = r_outer_skip * r_outer_skip
	var r_sh_skip: float = rad_q + aa_half + 0.5
	var r_sh_skip2: float = r_sh_skip * r_sh_skip
	var r_sh_pad2: float = (rad_q + aa_half + 1.5) * (rad_q + aa_half + 1.5)

	for py in range(tex_size):
		var ly: float = (float(py) + 0.5 - half_f) * inv_spp
		var ly2: float = ly * ly
		var sy: float = ly - 1.8
		var sy2: float = sy * sy
		var row_o: int = py * tex_size * 4
		var in_chk_y: bool = absf(ly) <= chk_bound
		for px in range(tex_size):
			var lx: float = (float(px) + 0.5 - half_f) * inv_spp
			var lx2: float = lx * lx
			var d_c2: float = lx2 + ly2
			var d_sh2: float = lx2 + sy2
			if d_c2 > r_outer_skip2 and d_sh2 > r_sh_skip2:
				if d_sh2 <= r_sh_pad2 and ly > 0.0:
					var o_pad: int = row_o + px * 4
					bytes[o_pad] = sh_r8
					bytes[o_pad + 1] = sh_g8
					bytes[o_pad + 2] = sh_b8
				continue

			var pr: float = 0.0
			var pg: float = 0.0
			var pb: float = 0.0
			var pa: float = 0.0

			# 1. 柔和底影圆（下偏 1.8px）
			if d_sh2 <= r_sh_skip2:
				var d_sh: float = sqrt(d_sh2) - rad_q
				if d_sh < aa_half:
					var sa_sh: float = clampf(0.5 - d_sh * inv_aa, 0.0, 1.0) * sh_a
					if sa_sh > 0.001:
						pr = sh_r * sa_sh
						pg = sh_g * sa_sh
						pb = sh_b * sa_sh
						pa = sa_sh

			# 2. 薄荷绿实心圆 + 2px 奶油白描边
			if d_c2 <= r_outer_skip2:
				var d_c: float = sqrt(d_c2)
				var d_mint: float = d_c - rad_q
				if d_mint < aa_half:
					var sa_m: float = clampf(0.5 - d_mint * inv_aa, 0.0, 1.0)
					if sa_m > 0.001:
						var inv_m: float = 1.0 - sa_m
						pr = mt_r * sa_m + pr * inv_m
						pg = mt_g * sa_m + pg * inv_m
						pb = mt_b * sa_m + pb * inv_m
						pa = sa_m + pa * inv_m

				var d_rim: float = absf(d_c - rad_q) - 1.0
				if d_rim < aa_half:
					var sa_r: float = clampf(0.5 - d_rim * inv_aa, 0.0, 1.0)
					if sa_r > 0.001:
						var inv_r: float = 1.0 - sa_r
						pr = cr_r * sa_r + pr * inv_r
						pg = cr_g * sa_r + pg * inv_r
						pb = cr_b * sa_r + pb * inv_r
						pa = sa_r + pa * inv_r

			# 3. 白色圆头对勾（几何比例与线宽与 _draw_symbol("yes") 等价）
			if in_chk_y and absf(lx) <= chk_bound:
				var t1: float = clampf(((lx - c0x) * s1_abx + (ly - c0y) * s1_aby) * s1_inv, 0.0, 1.0)
				var dx1: float = lx - (c0x + s1_abx * t1)
				var dy1: float = ly - (c0y + s1_aby * t1)
				var d_chk: float = sqrt(dx1 * dx1 + dy1 * dy1) - chk_r

				var t2: float = clampf(((lx - c1x) * s2_abx + (ly - c1y) * s2_aby) * s2_inv, 0.0, 1.0)
				var dx2: float = lx - (c1x + s2_abx * t2)
				var dy2: float = ly - (c1y + s2_aby * t2)
				d_chk = minf(d_chk, sqrt(dx2 * dx2 + dy2 * dy2) - chk_r)

				if d_chk < aa_half:
					var sa_c: float = clampf(0.5 - d_chk * inv_aa, 0.0, 1.0)
					if sa_c > 0.001:
						var inv_c: float = 1.0 - sa_c
						pr = sa_c + pr * inv_c
						pg = sa_c + pg * inv_c
						pb = sa_c + pb * inv_c
						pa = sa_c + pa * inv_c

			if pa > 0.001:
				var inv_pa: float = 255.0 / pa
				var o: int = row_o + px * 4
				bytes[o] = clampi(int(roundf(pr * inv_pa)), 0, 255)
				bytes[o + 1] = clampi(int(roundf(pg * inv_pa)), 0, 255)
				bytes[o + 2] = clampi(int(roundf(pb * inv_pa)), 0, 255)
				bytes[o + 3] = clampi(int(roundf(pa * 255.0)), 0, 255)

	var img: Image = Image.create_from_data(tex_size, tex_size, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	var entry: Dictionary = {
		"tex": ImageTexture.create_from_image(img),
		"half": half_logic,
		"rad": rad_q
	}
	_mini_check_tex_cache[key] = entry
	_mini_check_tex_order.append(key)
	return entry


# ==============================================================================
# 五、底部大号口令阅读条 + 核心汉字大印章（P1-1：高亮语义 100% 统一、去断层小胶囊）
# ==============================================================================

func _paint_bottom_reading_bar(h, g, st, chars: Array, phase: String, step_idx: int, theme: Dictionary, t: float, motion: bool) -> void:
	var foot_shift: float = float(g.layout.foot_shift)
	var safe_bot: float = float(g.layout.safe.end.y)
	var safe_w: float = float(g.layout.safe.size.x)
	var active_idx: int = clampi(step_idx, 0, 3)
	var cinfo: Dictionary = chars[active_idx] if active_idx < chars.size() else {"char": "", "py": "", "word": ""}
	var target_ch: String = str(cinfo.get("char", ""))
	var target_py: String = str(cinfo.get("py", ""))
	var target_word: String = str(cinfo.get("word", ""))
	var is_trans: bool = phase == "transition"
	var theme_pri: Color = theme["primary"]
	var speaking: bool = g.audio != null and str(g.audio.current) != "" and bool(g.state.voice)

	var cue: String = str(st.current_cue())
	var display_cue: String = cue.strip_edges()
	var lead_word: String = ""
	if is_trans:
		if target_word != "":
			display_cue = "真棒！记住「" + target_word + "」"
		elif target_ch != "":
			display_cue = "真棒！记住「" + target_ch + "」"
		else:
			display_cue = "真棒！完成这一步啦"
	else:
		# 互动步骤口令缺少目标字时，借用已播报的 target_word 作为同行左侧词语引子
		lead_word = _bottom_cue_lead_word(phase, display_cue, target_ch, target_word)

	# 垂直位置：稳居主操作区 y<=575 下方，并避开平板/手机底部手势条
	var max_cy: float = safe_bot - 44.0
	var bar_cy: float = clampf(652.0 + foot_shift, 622.0, max_cy) if max_cy >= 622.0 else (safe_bot - 40.0)
	var pill_h: float = 62.0
	var hero_sz: float = 82.0
	var hero_h: float = 86.0

	# 去掉与口令语意断开的孤立小胶囊，让大号口令文本连贯完整（字号 33px 粗圆体）
	var font_sz: int = 33
	var safe_limit_w: float = maxf(290.0, safe_w - 36.0)
	var max_bar_w: float = minf(safe_limit_w, clampf(safe_w - 120.0, 420.0, 780.0))
	var cue_text_w: float = _bottom_cue_total_w(h, lead_word, display_cue, font_sz)
	var wave_pad: float = 34.0 if speaking else 0.0
	var left_hero_area: float = hero_sz + (22.0 if lead_word != "" else 18.0)
	var right_pad: float = 28.0 + wave_pad
	var want_w: float = left_hero_area + cue_text_w + right_pad
	var bar_w: float = clampf(want_w, 290.0, max_bar_w)

	var max_cue_w: float = maxf(136.0, bar_w - left_hero_area - right_pad)
	font_sz = _bottom_cue_fit_font_sz(h, lead_word, display_cue, font_sz, max_cue_w)

	var pill_r: Rect2 = _center_rect(640.0, bar_cy, bar_w, pill_h)

	# 底栏软糖胶囊本体（固定常量进 inkbox）
	h.inkbox(Rect2(pill_r.position + Vector2(0.0, 5.0), pill_r.size), C_BASE_MINT if is_trans else C_BASE_CREAM, 31, Color.TRANSPARENT, 0, true)
	h.inkbox(pill_r, C_MINT_BG if is_trans else C_CREAM, 31, C_MINT if is_trans else C_CREAM_HI, 3, false)
	_draw_rrect_fill(h, Rect2(pill_r.position.x + hero_sz + 8.0, pill_r.position.y + 4.5, maxf(24.0, pill_r.size.x - hero_sz - 34.0), 5.0), 2.5, C_GLOSS)
	if not is_trans:
		_draw_rrect_stroke(h, pill_r.grow(-1.5), 30.0, Color(theme_pri, 0.30), 2.0)

	# 1) 左侧核心汉字大印章（保留大字卡优势，绝不误导点击）
	var hero_cx: float = pill_r.position.x + hero_sz * 0.5 - 2.0
	var hero_cy: float = bar_cy - 4.0
	var hero_r: Rect2 = _center_rect(hero_cx, hero_cy, hero_sz, hero_h)
	var pulse: float = (sin(t * 4.2) * 0.5 + 0.5) if motion else 0.78
	if is_trans or speaking:
		var ring_c: Color = C_MINT if is_trans else C_HONEY
		_draw_rrect_stroke(h, hero_r.grow(4.0 + (2.5 * pulse if motion else 1.0)), 24.0, Color(ring_c, 0.44 + 0.36 * pulse), 5.0)
	_draw_rrect_fill(h, Rect2(hero_r.position + Vector2(0.0, 5.0), hero_r.size), 20.0, C_BASE_MINT if is_trans else C_BASE_CORAL)
	h.inkbox(hero_r, C_PAPER, 20, C_MINT if is_trans else C_CORAL, 3, false)
	var inner_pad: float = 11.0
	var h_dash_y: float = hero_cy + (10.5 if target_py != "" else 0.0)
	var v_dash_top: float = hero_r.position.y + (30.5 if target_py != "" else 10.0)
	h.draw_dashed_line(Vector2(hero_r.position.x + inner_pad, h_dash_y), Vector2(hero_r.end.x - inner_pad, h_dash_y), Color(C_WARM_RIM, 0.48), 1.6, 5.0)
	h.draw_dashed_line(Vector2(hero_cx, v_dash_top), Vector2(hero_cx, hero_r.end.y - 7.0), Color(C_WARM_RIM, 0.48), 1.6, 5.0)
	if target_py != "":
		# 放大拼音至 19px，为声调、降部与下方大汉字留出均衡间距，并保持底栏总宽与大汉字尺寸不变
		h.text_at(target_py, Vector2(hero_cx, hero_r.position.y + 18.0), 19, C_JADE if is_trans else C_RED, 730, hero_sz - 12.0)
		h.text_at(target_ch, Vector2(hero_cx, hero_cy + 12.5), 48, C_JADE if is_trans else C_INK, 880, hero_sz - 14.0)
	else:
		h.text_at(target_ch, Vector2(hero_cx, hero_cy + 1.0), 52, C_JADE if is_trans else C_INK, 880, hero_sz - 14.0)
	if is_trans:
		_draw_mini_check(h, Vector2(hero_r.end.x, hero_r.position.y + 2.0), 12.5)
		_draw_sparkle(h, Vector2(hero_r.position.x - 8.0, hero_r.position.y + 12.0), 8.5 + (2.5 * pulse if motion else 0.0), C_HONEY)
		_draw_sparkle(h, Vector2(hero_r.end.x + 10.0, hero_r.end.y - 10.0), 7.5 + (2.0 * pulse if motion else 0.0), C_MINT)

	# 2) 大号语义统一口令文本（红字+下划线仅作用于当前所学汉字/目标词）
	var content_x: float = pill_r.position.x + left_hero_area
	var cue_center_x: float = content_x + (pill_r.end.x - right_pad - content_x) * 0.5
	_draw_highlighted_cue(h, display_cue, Vector2(cue_center_x, bar_cy), font_sz, target_ch, target_word, is_trans, speaking, t, motion, lead_word)

	# 3) 仅播报语音时在右端显示轻柔动态声纹条（非按钮）
	if speaking:
		_draw_live_voice_bars(h, Vector2(pill_r.end.x - 26.0, bar_cy), theme_pri, t, motion)


func _draw_highlighted_cue(
	h, text: String, center_p: Vector2, font_sz: int,
	target_ch: String, target_word: String, is_trans: bool,
	speaking: bool, t: float, motion: bool, lead_word: String = ""
) -> void:
	if text == "":
		return
	var f: Font = h.faces[880] if h.faces.has(880) else null
	if f == null:
		var fallback_txt: String = (lead_word + "　" + text) if lead_word != "" else text
		h.text_at(fallback_txt, center_p, font_sz, C_JADE if is_trans else C_INK, 880, 620.0)
		return

	var base_y: float = center_p.y + (f.get_ascent(font_sz) - f.get_descent(font_sz)) * 0.5 - 1.0

	# 缺字步骤：同一行左侧以暖红+轻下划线提示目标词引子，以留白与柔和竖虚线隔开右侧动作句
	if lead_word != "":
		var lead_w: float = f.get_string_size(lead_word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var sep_w: float = _bottom_cue_sep_w(font_sz)
		var cue_w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var lead_start_x: float = center_p.x - (lead_w + sep_w + cue_w) * 0.5
		var sep_x: float = lead_start_x + lead_w + sep_w * 0.5
		var cue_x: float = lead_start_x + lead_w + sep_w

		var ul_y: float = center_p.y + float(font_sz) * 0.54
		var ul_inset: float = clampf(float(font_sz) * 0.06, 1.5, 2.5)
		var ul_w: float = clampf(float(font_sz) * 0.088, 2.2, 3.0)
		_draw_line(h, [Vector2(lead_start_x + ul_inset, ul_y), Vector2(lead_start_x + lead_w - ul_inset, ul_y)], Color(C_CORAL, 0.88), ul_w, true)

		var sep_dash: float = 5.0 if font_sz >= 30 else 4.0
		var sep_half_h: float = sep_dash * 2.5
		h.draw_dashed_line(
			Vector2(sep_x, center_p.y - sep_half_h),
			Vector2(sep_x, center_p.y + sep_half_h),
			C_WARM_RIM.darkened(0.08),
			2.2,
			sep_dash
		)

		_draw_bottom_cue_run(h, f, lead_word, lead_start_x, base_y, font_sz, C_RED, -1, -1, true, 0, speaking, t, motion)
		_draw_bottom_cue_run(h, f, text, cue_x, base_y, font_sz, C_INK, -1, -1, false, lead_word.length() + 1, speaking, t, motion)
		return

	var total_w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	var start_x: float = center_p.x - total_w * 0.5

	# P1-1 统一高亮语义：红字 + 下划线严格只用于当前所学汉字或包含该字的目标词，绝不高亮动作动词
	var hi_word_start: int = -1
	var hi_word_end: int = -1
	var target_idx: int = text.find(target_ch) if target_ch != "" else -1
	if target_idx >= 0:
		if target_word != "" and target_word.find(target_ch) >= 0:
			var wp: int = text.find(target_word)
			if wp >= 0:
				hi_word_start = wp
				hi_word_end = wp + target_word.length()
		if hi_word_start < 0:
			hi_word_start = target_idx
			hi_word_end = target_idx + target_ch.length()

	# 仅当命中所学汉字/目标词时，铺设柔和蜜糖亮底与珊瑚红下划线
	if hi_word_start >= 0 and hi_word_end > hi_word_start:
		var pre_w: float = f.get_string_size(text.substr(0, hi_word_start), HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x if hi_word_start > 0 else 0.0
		var seg_w: float = f.get_string_size(text.substr(hi_word_start, hi_word_end - hi_word_start), HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var bg_r: Rect2 = Rect2(start_x + pre_w - 4.0, center_p.y - float(font_sz) * 0.56, seg_w + 8.0, float(font_sz) * 1.14)
		_draw_rrect_fill(h, bg_r, 10.0, Color(C_HONEY, 0.36))
		h.draw_line(Vector2(bg_r.position.x + 4.0, bg_r.end.y - 1.0), Vector2(bg_r.end.x - 4.0, bg_r.end.y - 1.0), C_CORAL, 3.4, true)

	# 逐字绘制：仅目标字/目标词区间用红字高亮，其余动作/语境正文统一清晰墨色
	_draw_bottom_cue_run(h, f, text, start_x, base_y, font_sz, C_JADE if is_trans else C_INK, hi_word_start, hi_word_end, false, 0, speaking, t, motion)


func _bottom_cue_lead_word(phase: String, cue: String, target_ch: String, target_word: String) -> String:
	if phase != "step":
		return ""
	var clean_cue: String = cue.strip_edges()
	var clean_ch: String = target_ch.strip_edges()
	var clean_word: String = target_word.strip_edges()
	if clean_cue == "" or clean_ch == "" or clean_word == "":
		return ""
	if clean_cue.find(clean_ch) >= 0:
		return ""
	if clean_word.find(clean_ch) < 0:
		return ""
	return clean_word


func _bottom_cue_sep_w(font_sz: int) -> float:
	return clampf(float(font_sz) * 0.85, 18.0, 28.0)


func _bottom_cue_total_w(h, lead_word: String, cue_text: String, font_sz: int) -> float:
	var cue_w: float = _measure_text_w(h, cue_text, font_sz, 880)
	if lead_word == "":
		return cue_w
	return _measure_text_w(h, lead_word, font_sz, 880) + _bottom_cue_sep_w(font_sz) + cue_w


func _bottom_cue_fit_font_sz(h, lead_word: String, cue_text: String, base_sz: int, max_w: float) -> int:
	var cur_w: float = _bottom_cue_total_w(h, lead_word, cue_text, base_sz)
	if cur_w <= max_w or cur_w <= 1.0:
		return base_sz
	var min_sz: int = 20 if lead_word != "" else 25
	var fit_sz: int = clampi(int(floorf(float(base_sz) * max_w / cur_w)), min_sz, base_sz)
	while fit_sz > min_sz and _bottom_cue_total_w(h, lead_word, cue_text, fit_sz) > max_w:
		fit_sz -= 1
	return fit_sz


func _draw_bottom_cue_run(
	h, f: Font, text: String, start_x: float, base_y: float, font_sz: int,
	col: Color, hi_start: int, hi_end: int, is_hi_all: bool,
	wave_offset: int, speaking: bool, t: float, motion: bool
) -> void:
	var cur_x: float = start_x
	var outline_w: int = clampi(int(roundf(float(font_sz) * 0.11)), 2, 4)
	for i in range(text.length()):
		var ch: String = text.substr(i, 1)
		var cw: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var in_hi: bool = is_hi_all or (hi_start >= 0 and i >= hi_start and i < hi_end)
		var ch_col: Color = C_RED if in_hi else col

		var dy: float = 0.0
		if speaking and motion:
			var wave: float = sin(t * 7.2 - float(wave_offset + i) * 0.62)
			dy = -maxf(0.0, wave) * (3.2 if in_hi else 2.0)

		var pen: Vector2 = Vector2(cur_x, base_y + dy)
		if in_hi:
			h.draw_string_outline(f, pen, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, outline_w, C_CREAM_HI)
		h.draw_string(f, pen, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, ch_col)
		cur_x += cw


func _draw_live_voice_bars(cv: CanvasItem, center_p: Vector2, accent_col: Color, t: float, motion: bool) -> void:
	for k in range(3):
		var bx: float = center_p.x + (float(k) - 1.0) * 7.5
		var base_h: float = 14.0 if k == 1 else 9.0
		var amp: float = (sin(t * 10.0 + float(k) * 1.4) * 0.5 + 0.5) * 9.0 if motion else 4.0
		var half_h: float = (base_h + amp) * 0.5
		_draw_line(cv, [Vector2(bx, center_p.y - half_h), Vector2(bx, center_p.y + half_h)], accent_col, 4.2, true)


func _measure_text_w(h, text: String, font_sz: int, weight: int) -> float:
	if text == "":
		return 0.0
	if h.faces.has(weight):
		var f: Font = h.faces[weight]
		return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	return float(text.length()) * float(font_sz)


# ==============================================================================
# 六、收尾结算成就层（P1-1 四字放大为清晰独立暖白字块 + P0-1 按钮护区聚焦）
# ==============================================================================

func _finale_bottom_metrics(g) -> Dictionary:
	var foot_shift: float = float(g.layout.foot_shift)
	var is_compact_shift: bool = foot_shift < 0.0
	var again_fb: Rect2 = (
		Rect2(322.0, 642.0 + foot_shift + 41.5 - 66.0, 220.0, 66.0)
		if is_compact_shift
		else _center_rect(438.0, 642.0 + foot_shift, 244.0, 83.0)
	)
	var learn_fb: Rect2 = (
		Rect2(738.0, 642.0 + foot_shift + 43.0 - 68.0, 232.0, 68.0)
		if is_compact_shift
		else _center_rect(841.0, 642.0 + foot_shift, 258.0, 86.0)
	)
	var again_r: Rect2 = _control_rect(g, "trip_story_again", again_fb)
	var learn_r: Rect2 = _control_rect(g, "trip_story_learn", learn_fb)
	var btn_top: float = minf(again_r.position.y, learn_r.position.y)
	var btn_bot: float = maxf(again_r.end.y, learn_r.end.y)
	var btn_cy: float = (again_r.get_center().y + learn_r.get_center().y) * 0.5
	return {
		"again_r": again_r,
		"learn_r": learn_r,
		"btn_top": btn_top,
		"btn_bot": btn_bot,
		"btn_cy": btn_cy,
		# 非紧凑底部横幅需占 82px（64px 高 + 18px 间距），btn_top < 644 时转顶栏融合态以避开 556px 3D 展示底座
		"compact_bottom": is_compact_shift or btn_top < 644.0
	}


func _paint_finale_bottom_backdrop(cv: CanvasItem, g, theme: Dictionary) -> void:
	var bounds: Rect2 = g.layout.bounds
	var metrics: Dictionary = _finale_bottom_metrics(g)
	var btn_top: float = float(metrics["btn_top"])
	var compact_bottom: bool = bool(metrics["compact_bottom"])

	# 底部极轻柔和护底托层：平板保持宽裕分层，紧凑屏护底退至按钮顶边下方，避免压暗桌腿与地垫
	var dock_y: float = (btn_top + 10.0) if compact_bottom else maxf(564.0, btn_top - 58.0)
	var dock_h: float = maxf(24.0, bounds.end.y - dock_y)
	var scrim_c: Color = theme["scrim"]
	cv.draw_rect(Rect2(bounds.position.x, dock_y, bounds.size.x, dock_h * 0.35), Color(scrim_c, 0.05), true)
	cv.draw_rect(Rect2(bounds.position.x, dock_y + dock_h * 0.35, bounds.size.x, dock_h * 0.65), Color(scrim_c, 0.14), true)


func _paint_finale_foreground(cv: CanvasItem, h, g, chars: Array, t: float, motion: bool) -> void:
	var metrics: Dictionary = _finale_bottom_metrics(g)
	var again_r: Rect2 = metrics["again_r"]
	var learn_r: Rect2 = metrics["learn_r"]
	var btn_top: float = float(metrics["btn_top"])
	var btn_bot: float = float(metrics["btn_bot"])
	var btn_cy: float = float(metrics["btn_cy"])
	var compact_bottom: bool = bool(metrics["compact_bottom"])
	var pulse: float = (sin(t * 3.4) * 0.5 + 0.5) if motion else 0.78

	# 1. 双按钮护区外环与主按钮聚焦金环（严格对齐原有热区，紧凑屏顶部绝不向上外扩压盖桌腿）
	if not compact_bottom:
		var halo_pad: float = 4.0 + (2.4 * pulse if motion else 1.5)
		_draw_rrect_fill(cv, again_r.grow(6.0), again_r.size.y * 0.5 + 6.0, Color(C_CREAM_HI, 0.26))
		_draw_rrect_fill(cv, learn_r.grow(6.0), learn_r.size.y * 0.5 + 6.0, Color(C_HONEY, 0.24))
		_draw_rrect_stroke(cv, again_r.grow(3.0), again_r.size.y * 0.5 + 3.0, Color(C_CREAM_HI, 0.48), 3.0)
		_draw_rrect_stroke(cv, learn_r.grow(halo_pad), learn_r.size.y * 0.5 + halo_pad, Color(C_HONEY, 0.48 + 0.34 * pulse), 4.8)
	else:
		# 次按钮收紧顶部外缘、匀称勾勒本体与底壁，主按钮采用顶部不溢出的立体呼吸金环与两侧安全微星芒
		var again_ring: Rect2 = again_r.grow_individual(-0.5, -1.0, -0.5, 4.0)
		_draw_rrect_stroke(cv, again_ring, again_ring.size.y * 0.5, Color(C_CREAM_HI, 0.40), 2.4)
		var glow_x: float = 1.0 + (1.2 * pulse if motion else 0.6)
		var glow_b: float = 4.5 + (1.0 * pulse if motion else 0.5)
		var learn_soft: Rect2 = learn_r.grow_individual(glow_x + 1.5, -1.5, glow_x + 1.5, glow_b + 1.2)
		var learn_ring: Rect2 = learn_r.grow_individual(glow_x, -0.8, glow_x, glow_b)
		_draw_rrect_fill(cv, learn_soft, learn_soft.size.y * 0.5, Color(C_HONEY, 0.18 + 0.08 * pulse))
		_draw_rrect_stroke(cv, learn_ring, learn_ring.size.y * 0.5, Color(C_HONEY, 0.58 + 0.32 * pulse), 3.4)
		if again_r.position.x - 22.0 >= maxf(float(g.layout.safe.position.x), 280.0):
			_draw_sparkle(cv, Vector2(again_r.position.x - 14.0, btn_cy - 8.0), 6.4 + (1.6 * pulse if motion else 0.0), C_CREAM_HI)
			_draw_sparkle(cv, Vector2(again_r.position.x - 20.0, btn_cy + 12.0), 4.4 + (1.0 * pulse if motion else 0.0), C_HONEY)
		if learn_r.end.x + 22.0 <= minf(float(g.layout.safe.end.x), 1004.0):
			_draw_sparkle(cv, Vector2(learn_r.end.x + 14.0, btn_cy - 8.0), 7.2 + (2.0 * pulse if motion else 0.0), C_HONEY)
			_draw_sparkle(cv, Vector2(learn_r.end.x + 20.0, btn_cy + 12.0), 4.8 + (1.2 * pulse if motion else 0.0), C_CREAM_HI)

	# 2. 平板端维持原有双行「故事完成 + 四字块」横幅；紧凑屏取消拥挤 2×2 字格，仅于宽敞间距正中点缀非按钮完成提示
	if not compact_bottom:
		var ch_list: Array[String] = []
		for i in range(chars.size()):
			var ch: String = str(chars[i].get("char", ""))
			if ch != "":
				ch_list.append(ch)
		var roomy: bool = btn_top >= 610.0
		var tile_w: float = 52.0 if roomy else 48.0
		var tile_h: float = 50.0 if roomy else 47.0
		var tile_font: int = 34 if roomy else 31
		var tile_gap: float = 12.0 if roomy else 10.0
		var pill_h: float = 64.0 if roomy else 58.0
		var btn_gap: float = 18.0 if roomy else 14.0
		var pill_y: float = btn_top - btn_gap - pill_h * 0.5

		var lead_txt: String = "故事完成"
		var lead_sz: int = 26 if roomy else 24
		var lead_w: float = _measure_text_w(h, lead_txt, lead_sz, 880)
		var count_n: int = ch_list.size()
		var tiles_w: float = (float(count_n) * tile_w + float(maxi(0, count_n - 1)) * tile_gap) if count_n > 0 else 0.0
		var sep_w: float = 20.0 if count_n > 0 else 0.0
		var inner_w: float = 30.0 + lead_w + sep_w + tiles_w + 30.0
		var pill_w: float = clampf(inner_w + 26.0, 320.0, 620.0)
		var pill_r: Rect2 = _center_rect(640.0, pill_y, pill_w, pill_h)

		# 外框软糖条（薄荷边 + 奶油暖底，与顶栏四字完成条风格高度统一）
		_draw_box(cv, h, Rect2(pill_r.position + Vector2(0.0, 4.0), pill_r.size), C_BASE_MINT, int(pill_h * 0.5), Color.TRANSPARENT, 0, true)
		_draw_box(cv, h, pill_r, C_CREAM, int(pill_h * 0.5), C_MINT, 3, false)
		_draw_rrect_fill(cv, Rect2(pill_r.position.x + 26.0, pill_r.position.y + 4.0, pill_r.size.x - 52.0, 4.5), 2.2, C_GLOSS)

		# 左右实心金星点缀
		_draw_emblem(cv, Vector2(pill_r.position.x + 25.0, pill_y), 10.0, C_HONEY, "star")
		_draw_emblem(cv, Vector2(pill_r.end.x - 25.0, pill_y), 10.0, C_HONEY, "star")

		if count_n > 0:
			var content_w: float = lead_w + sep_w + tiles_w
			var cur_x: float = 640.0 - content_w * 0.5
			_draw_text(cv, h, lead_txt, Vector2(cur_x + lead_w * 0.5, pill_y - 0.5), lead_sz, C_INK, 880, lead_w + 10.0, 0)
			cur_x += lead_w
			var sep_x: float = cur_x + sep_w * 0.5
			cv.draw_dashed_line(Vector2(sep_x, pill_y - 18.0), Vector2(sep_x, pill_y + 18.0), C_WARM_RIM, 2.2, 5.0)
			cur_x += sep_w

			# 4 枚清晰独立暖白字块（拉开字距，圆体大字，零挤压）
			for i in range(count_n):
				var t_cx: float = cur_x + tile_w * 0.5
				var tr: Rect2 = _center_rect(t_cx, pill_y, tile_w, tile_h)
				_draw_rrect_fill(cv, Rect2(tr.position + Vector2(0.0, 2.8), tr.size), 13.0, C_BASE_CREAM)
				_draw_box(cv, h, tr, C_PAPER, 13, C_HONEY, 2, false)
				_draw_text(cv, h, ch_list[i], Vector2(t_cx, pill_y + 0.5), tile_font, C_RED, 880, tile_w - 8.0, 0)
				cur_x += tile_w + tile_gap
		else:
			_draw_text(cv, h, "故事完成啦！", Vector2(640.0, pill_y - 0.5), 26, C_INK, 880, pill_w - 72.0, 0)

		# 条外两侧克制微星芒，不碰按钮也不碰人物
		_draw_sparkle(cv, Vector2(pill_r.position.x - 14.0, pill_y - 4.0), 7.5 + (2.0 * pulse if motion else 0.0), C_HONEY)
		_draw_sparkle(cv, Vector2(pill_r.end.x + 14.0, pill_y - 4.0), 7.5 + (2.0 * pulse if motion else 0.0), C_CREAM_HI)
	else:
		_draw_finale_compact_center_cue(cv, h, again_r, learn_r, btn_top, btn_bot, btn_cy, pulse, motion)


func _draw_finale_compact_center_cue(cv: CanvasItem, h, again_r: Rect2, learn_r: Rect2, btn_top: float, btn_bot: float, btn_cy: float, pulse: float, motion: bool) -> void:
	# 长屏/紧凑手机双按钮净空中央：非按钮态金星徽章 + 高对比暖深咖丝带标牌，
	# 在亮木地板、晚霞、雪地与夜色下均保持高辨识度，且上下严格收在按钮外廓之内不压台脚。
	var gap_w: float = learn_r.position.x - again_r.end.x
	if gap_w < 112.0:
		return
	var mid_x: float = (again_r.end.x + learn_r.position.x) * 0.5
	var star_c: Vector2 = Vector2(mid_x, maxf(btn_top + 17.5, btn_cy - 16.0))

	# 1) 上半金星荣誉徽章与克制星芒（无动效下同样清晰闪亮，顶端严守 btn_top 之下）
	_draw_soft_dot(cv, star_c + Vector2(0.0, 1.0), 24.0 + (2.0 * pulse if motion else 0.0), Color(C_HONEY, 0.22 + 0.08 * pulse))
	var ray_a: float = 0.62 + 0.24 * pulse
	for k in range(4):
		var ang: float = -PI * 0.88
		match k:
			1:
				ang = -PI * 0.68
			2:
				ang = -PI * 0.32
			3:
				ang = -PI * 0.12
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var r_in: Vector2 = star_c + dir * 15.5
		var r_out: Vector2 = star_c + dir * (19.0 + (1.4 * pulse if motion else 0.5))
		cv.draw_line(r_in, r_out, Color(C_CREAM_HI, ray_a), 2.2, true)
	_draw_emblem(cv, star_c + Vector2(0.0, 2.2), 15.2, Color(C_OUTLINE, 0.52), "star")
	_draw_emblem(cv, star_c, 15.0, C_CREAM_HI, "star")
	_draw_emblem(cv, star_c + Vector2(0.0, 0.8), 13.0, C_STAR_RIM, "star")
	_draw_emblem(cv, star_c, 12.2, C_HONEY, "star")
	cv.draw_circle(star_c + Vector2(-3.0, -3.0), 2.4, C_CREAM_HI, true, -1.0, true)
	var flank_dx: float = minf(29.0, gap_w * 0.22)
	_draw_sparkle(cv, star_c + Vector2(-flank_dx, -1.0), 5.6 + (1.4 * pulse if motion else 0.0), C_CREAM_HI)
	_draw_sparkle(cv, star_c + Vector2(flank_dx, -1.0), 5.6 + (1.4 * pulse if motion else 0.0), C_HONEY)

	# 2) 下半高对比暖深咖细金边丝带标牌（无厚底壁，明确区分于两侧立体按钮，对比度 >= 9:1）
	var cap_y: float = minf(btn_bot - 15.5, btn_cy + 16.5)
	var cap_p: Vector2 = Vector2(mid_x, cap_y)
	var rib_w: float = clampf(gap_w - 52.0, 82.0, 124.0)
	var rib_h: float = 30.0
	var rib_r: Rect2 = _center_rect(mid_x, cap_y, rib_w, rib_h)
	var rib_rad: float = rib_h * 0.5
	_draw_rrect_fill(cv, Rect2(rib_r.position + Vector2(0.0, 2.0), rib_r.size), rib_rad, Color(C_OUTLINE, 0.26))
	_draw_rrect_fill(cv, rib_r, rib_rad, C_FINALE_RIBBON_BG)
	_draw_rrect_stroke(cv, rib_r.grow(-0.9), maxf(2.0, rib_rad - 0.9), Color(C_HONEY, 0.92), 1.8)
	_draw_outlined_caption(cv, h, "完成啦", cap_p + Vector2(0.0, -0.5), 22, C_CREAM_HI, C_OUTLINE, 2, rib_w - 28.0)
	if rib_w >= 106.0:
		var dot_dx: float = rib_w * 0.5 - 10.0
		_draw_soft_dot(cv, Vector2(mid_x - dot_dx, cap_y), 2.5, C_HONEY)
		_draw_soft_dot(cv, Vector2(mid_x + dot_dx, cap_y), 2.5, C_HONEY)


func _draw_outlined_caption(cv: CanvasItem, h, word: String, center_p: Vector2, font_sz: int, fill_col: Color, outline_col: Color, outline_w: int, max_width: float) -> void:
	if word == "":
		return
	if h == null or not (h.faces is Dictionary) or not h.faces.has(880):
		_draw_text(cv, h, word, center_p, font_sz, fill_col, 880, max_width, outline_w)
		return
	var f_raw: Variant = h.faces[880]
	if not (f_raw is Font):
		_draw_text(cv, h, word, center_p, font_sz, fill_col, 880, max_width, outline_w)
		return
	var f: Font = f_raw as Font
	var cur_sz: int = font_sz
	var width: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz).x
	if width > max_width and width > 0.1:
		cur_sz = maxi(12, int(float(cur_sz) * max_width / width))
		width = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz).x
	var pen: Vector2 = center_p + Vector2(-width * 0.5, (f.get_ascent(cur_sz) - f.get_descent(cur_sz)) * 0.5)
	if outline_w > 0:
		cv.draw_string_outline(f, pen + Vector2(0.0, 1.5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz, outline_w + 1, Color(C_SHADOW, 0.34))
		cv.draw_string_outline(f, pen, word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz, outline_w, outline_col)
	cv.draw_string(f, pen, word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz, fill_col)


# ==============================================================================
# 七、宿主道具尺寸/色彩采样与高对比避让（P1-2 全 300 关通用）
# ==============================================================================

func _sample_prop_color(st, nid: String) -> Color:
	if st == null or st.scene == null or not st.scene.nodes.has(nid):
		return Color("#8c7a6b")
	var nodes_d: Dictionary = st.scene.nodes
	var rec: Dictionary = nodes_d[nid]
	var shape: String = str(rec.get("shape", ""))

	# 若是附着在实体框上的小饰件（如方灯灯芯），优先采样其近距宿主框的主色以实现准确避让
	var pid: String = str(rec.get("parent", ""))
	if shape != "group" and pid != "" and nodes_d.has(pid):
		var prec: Dictionary = nodes_d[pid]
		var pshape: String = str(prec.get("shape", ""))
		var pmat: String = str(prec.get("mat", ""))
		if pshape != "group" and pshape != "card" and pmat != "slot":
			var prx: float = float(prec.get("bound_rx", 0.0))
			var pry: float = float(prec.get("bound_ry", 0.0))
			var crx: float = float(rec.get("bound_rx", 0.0))
			var cry: float = float(rec.get("bound_ry", 0.0))
			if prx <= 100.0 and pry <= 100.0 and (prx * pry) > (crx * cry) * 1.4:
				var pcol: Variant = prec.get("color", null)
				if pcol is Color:
					return pcol

	if shape != "group" and shape != "card" and str(rec.get("mat", "")) != "slot":
		var col_raw: Variant = rec.get("color", null)
		if col_raw is Color:
			return col_raw

	# group 容器：递归选取视觉面积最大的可见实体子件主色
	var best_col: Color = Color("#8c7a6b")
	var best_area: float = -1.0
	var stack: Array = [nid]
	var guard: int = 0
	while not stack.is_empty() and guard < 32:
		guard += 1
		var cur_id: String = str(stack.pop_back())
		if not nodes_d.has(cur_id):
			continue
		var crec: Dictionary = nodes_d[cur_id]
		var cshape: String = str(crec.get("shape", ""))
		if cshape != "group" and cshape != "card" and bool(crec.get("visible", true)) and str(crec.get("mat", "")) != "slot":
			var sc: Vector3 = crec.get("scale", Vector3.ONE)
			var area: float = float(crec.get("bound_rx", 16.0)) * absf(sc.x) * float(crec.get("bound_ry", 16.0)) * absf(sc.y)
			if area > best_area and crec.get("color", null) is Color:
				best_area = area
				best_col = crec["color"]
		var kids_raw: Variant = crec.get("children", [])
		if kids_raw is Array:
			for cid_raw in (kids_raw as Array):
				stack.append(str(cid_raw))
	return best_col


func _measure_prop_extents(st, nid: String) -> Vector2:
	if st == null or st.scene == null or not st.scene.nodes.has(nid):
		return Vector2(36.0, 36.0)
	var nodes_d: Dictionary = st.scene.nodes
	var rec: Dictionary = nodes_d[nid]
	var stage_sc: float = _guide_stage_scale(st)
	# 统一累乘祖先缩放与舞台缩放，确保输出与屏幕设计坐标尺度一致
	var sc2: Vector2 = _node_accum_scale_2d(nodes_d, nid, stage_sc)
	var rx: float = maxf(10.0, float(rec.get("bound_rx", 32.0)) * sc2.x)
	var ry: float = maxf(10.0, float(rec.get("bound_ry", 32.0)) * sc2.y)

	# group 节点聚合可见子件的实际半宽高（bound_ry 在 scene 中可能未聚合）
	if str(rec.get("shape", "")) == "group":
		var max_x: float = 16.0
		var max_y: float = 16.0
		var kids_raw: Variant = rec.get("children", [])
		if kids_raw is Array:
			for cid_raw in (kids_raw as Array):
				var cid: String = str(cid_raw)
				if not nodes_d.has(cid):
					continue
				var crec: Dictionary = nodes_d[cid]
				if not bool(crec.get("visible", true)):
					continue
				var cp: Vector3 = crec.get("pos", Vector3.ZERO)
				var csc: Vector3 = crec.get("scale", Vector3.ONE)
				max_x = maxf(max_x, absf(cp.x) + float(crec.get("bound_rx", 16.0)) * absf(csc.x))
				max_y = maxf(max_y, absf(cp.y) + float(crec.get("bound_ry", 16.0)) * absf(csc.y))
		rx = maxf(rx, max_x * sc2.x)
		ry = maxf(ry, max_y * sc2.y)

	# 若目标为小型嵌件（如灯框内爱心），且父节点为紧贴本体的实体宿主框，合并取宿主外观尺寸
	var pid: String = str(rec.get("parent", ""))
	if pid != "" and nodes_d.has(pid):
		var prec: Dictionary = nodes_d[pid]
		var pshape: String = str(prec.get("shape", ""))
		if pshape != "group":
			var psc2: Vector2 = _node_accum_scale_2d(nodes_d, pid, stage_sc)
			var prx: float = float(prec.get("bound_rx", 0.0)) * psc2.x
			var pry: float = float(prec.get("bound_ry", 0.0)) * psc2.y
			var dist_p: float = st.scene.node_screen_pos(nid).distance_to(st.scene.node_screen_pos(pid))
			if prx <= 95.0 and pry <= 95.0 and dist_p <= 24.0:
				rx = maxf(rx, prx)
				ry = maxf(ry, pry)

	return Vector2(rx, ry)


func _is_warm_yellow(c: Color) -> bool:
	return c.s >= 0.34 and c.v >= 0.62 and c.h >= 0.085 and c.h <= 0.195


func _is_coral_red(c: Color) -> bool:
	return c.s >= 0.32 and c.v >= 0.42 and (c.h <= 0.065 or c.h >= 0.90)


func _guide_main_color(prop_col: Color) -> Color:
	# 统一暖金为主色；宿主道具本身为亮黄/金色时自动避让为活力暖珊瑚，杜绝同色融底
	if _is_warm_yellow(prop_col):
		return C_GUIDE_CORAL
	return C_GUIDE_GOLD


func _guide_accent_color(prop_col: Color) -> Color:
	# 方向箭头与首标强调色：优先暖珊瑚，宿主本身为红/粉/珊瑚色时自动避让回亮暖金
	if _is_coral_red(prop_col):
		return C_GUIDE_GOLD
	return C_GUIDE_CORAL


func _guide_stage_scale(st) -> float:
	if st == null or st.scene == null:
		return 1.0
	var sc_raw: Variant = st.scene.get("_stage_scale")
	if sc_raw != null:
		return clampf(float(sc_raw), 0.5, 1.5)
	return 1.0


# 统一位移手势四段式循环节拍（零堆分配）：返回 Vector4(进度 u, 按压 press, 透明度 alpha, 起点抓稳脉冲 start_pulse)
# 起始停留占 30% 周期且快速满显，保证起点醒目清晰，随后完整保留起止移动全过程；禁动效时稳停起点。
func _guide_motion_cycle(t: float, motion: bool, demo_boost: bool, base_rate: float = 0.40, boost_rate: float = 0.46) -> Vector4:
	if not motion:
		return Vector4(0.0, 0.58, 1.0, 0.80)
	var rate: float = boost_rate if demo_boost else base_rate
	var cyc: float = fmod(t * rate, 1.0)
	if cyc < 0.30:
		var a_in: float = lerpf(0.76, 1.0, cyc / 0.04) if cyc < 0.04 else 1.0
		var pr: float = lerpf(0.20, 0.38, cyc / 0.12) if cyc < 0.12 else lerpf(0.38, 0.84, smoothstep(0.0, 1.0, (cyc - 0.12) / 0.18))
		var sp: float = smoothstep(0.0, 1.0, (cyc - 0.10) / 0.20) if cyc >= 0.10 else 0.0
		return Vector4(0.0, pr, a_in, sp)
	if cyc < 0.82:
		var u_move: float = smoothstep(0.0, 1.0, (cyc - 0.30) / 0.52)
		return Vector4(u_move, 0.84, 1.0, 0.0)
	if cyc < 0.92:
		var pr_rel: float = lerpf(0.84, 0.16, smoothstep(0.0, 1.0, (cyc - 0.82) / 0.10))
		return Vector4(1.0, pr_rel, 1.0, 0.0)
	var a_out: float = clampf(1.0 - (cyc - 0.92) / 0.08, 0.0, 1.0)
	return Vector4(1.0, 0.16, a_out, 0.0)


func _draw_secondary_dashed_circle(h, center_p: Vector2, radius: float, col: Color, alpha: float = 0.72) -> void:
	# 尚可互动的次级目标环：复用贴图缓存仅降不透明度与轻线宽，与主焦点拉开层级且不暗示禁止点击
	var segs: int = 12
	var step: float = TAU / float(segs)
	var half_arc: float = step * 0.25
	_draw_cached_ring(h, center_p, radius, radius, 6.2, 3.8, 2.0, 0.72, 0.90, col, alpha, segs, half_arc, half_arc)


func _draw_secondary_dashed_rrect(h, rect: Rect2, col: Color, alpha: float = 0.72) -> void:
	# 细长次级可互动虚线框：柔化描边透明度，清晰传达尚可操作且不与主焦点争抢视觉
	if rect.size.x < 4.0 or rect.size.y < 4.0 or alpha <= 0.02:
		return
	var rad: float = clampf(minf(rect.size.x, rect.size.y) * 0.44, 7.0, 22.0)
	var poly: PackedVector2Array = _safe_rrect_pts(rect, rad)
	var vn: int = poly.size()
	if vn < 3:
		return
	var cum_len: Array[float] = [0.0]
	var perim: float = 0.0
	for i in range(vn):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % vn]
		perim += a.distance_to(b)
		cum_len.append(perim)
	if perim < 16.0:
		return
	var seg_n: int = clampi(int(roundf(perim / 20.0)), 8, 18)
	var period: float = perim / float(seg_n)
	var dash_len: float = period * 0.50
	var dashes: Array = []
	for s in range(seg_n):
		var d0: float = float(s) * period
		var d1: float = minf(perim, d0 + dash_len)
		var seg_pts: Array = []
		seg_pts.append(_sample_closed_poly(poly, cum_len, d0))
		for vi in range(1, vn):
			var vdist: float = cum_len[vi]
			if vdist > d0 + 0.5 and vdist < d1 - 0.5:
				seg_pts.append(poly[vi])
		seg_pts.append(_sample_closed_poly(poly, cum_len, d1))
		dashes.append(seg_pts)
	var c_out: Color = Color(C_GUIDE_OUTLINE, 0.62 * alpha)
	var c_mid: Color = Color(C_GUIDE_WHITE, 0.86 * alpha)
	var c_in: Color = Color(col.r, col.g, col.b, col.a * alpha)
	for seg_raw in dashes:
		var seg_o: Array = seg_raw
		_draw_line(h, seg_o, c_out, 5.8, true)
	for seg_raw in dashes:
		var seg_w: Array = seg_raw
		_draw_line(h, seg_w, c_mid, 3.6, true)
	for seg_raw in dashes:
		var seg_c: Array = seg_raw
		_draw_line(h, seg_c, c_in, 2.0, true)


func _draw_done_target_feedback(h, center_p: Vector2, ring_r: float, is_bar: bool, box_r: Rect2, top_safe_y: float) -> Vector2:
	# 多目标步骤中已完成子目标的专属完成反馈：清透薄荷细环 + 复用对勾圆章，与待点暖金环截然区分
	var badge_p: Vector2 = center_p
	if is_bar:
		var rad: float = clampf(minf(box_r.size.x, box_r.size.y) * 0.44, 7.0, 20.0)
		_draw_rrect_stroke(h, box_r, rad, Color(C_CREAM_HI, 0.66), 4.6)
		_draw_rrect_stroke(h, box_r, rad, Color(C_MINT, 0.88), 2.4)
		badge_p = Vector2(box_r.end.x - 4.0, maxf(top_safe_y, box_r.position.y + 2.0))
	else:
		var r_done: float = clampf(ring_r, 16.0, 44.0)
		h.draw_arc(center_p, r_done, 0.0, TAU, 28, Color(C_CREAM_HI, 0.66), 4.6, true)
		h.draw_arc(center_p, r_done, 0.0, TAU, 28, Color(C_MINT, 0.88), 2.4, true)
		badge_p = Vector2(center_p.x + r_done * 0.68, maxf(top_safe_y, center_p.y - r_done * 0.68))
	_draw_mini_check(h, badge_p, 10.2)
	return badge_p


# ==============================================================================
# 八、5 类高对比手势引导与卡通小手示范（P1-2）
# ==============================================================================

func _paint_verb_guides(h, g, st, t: float, motion: bool) -> void:
	var verb: String = str(st.current_verb())
	var idle_s: float = float(g.idle)
	var demo_boost: bool = idle_s >= 2.5 or (not motion)
	var strong_hint: bool = idle_s >= 5.5 or (not motion)
	var targets: Array = st.valid_targets()
	if targets.is_empty():
		return

	match verb:
		"tap":
			_paint_tap(h, g, st, targets, t, motion, demo_boost, strong_hint)
		"drag":
			_paint_drag(h, g, st, targets, t, motion, demo_boost, strong_hint)
		"slide":
			_paint_slide(h, g, st, targets, t, motion, demo_boost, strong_hint)
		"sweep":
			_paint_sweep(h, g, st, targets, t, motion, demo_boost, strong_hint)
		"dial":
			_paint_dial(h, g, st, targets, t, motion, demo_boost, strong_hint)


# --- 1) tap：贴合本体轮廓的主次分层点按提示 + 外侧指向小手（防大圈/白手遮挡与多亮圈混淆） ---
func _paint_tap(h, g, st, targets: Array, t: float, motion: bool, demo_boost: bool, strong_hint: bool) -> void:
	var first_item: Dictionary = targets[0]
	var ord_mode: String = str(first_item.get("order", "any"))
	var n: int = targets.size()
	var hand_safe: Rect2 = _hand_safe_rect(g)
	var top_safe_y: float = maxf(_step_top_bar_y(g) + 52.0, 122.0)

	# 预先测量各目标的真实视觉外框，避免小件与细长物被大圆环切穿或盖住
	var vrects: Array[Rect2] = []
	var vcenters: Array[Vector2] = []
	for i in range(n):
		var item_m: Dictionary = targets[i]
		var nid_m: String = str(item_m.get("id", ""))
		var pos_m: Vector2 = item_m["pos"]
		var vr: Rect2 = _measure_target_visual_rect(st, nid_m, pos_m)
		vrects.append(vr)
		vcenters.append(vr.get_center())

	# 顺序点按：连接线按起止外框退让，次序后续点采用轻盈虚线环与安全位序号徽章
	if ord_mode == "seq":
		var seq_pts: Array = _collect_remaining_tap_seq(st)
		if seq_pts.size() >= 2:
			var seq_rects: Array[Rect2] = []
			var seq_rs: Array[float] = []
			for i in range(seq_pts.size()):
				var sp_d: Dictionary = seq_pts[i]
				var sp_id: String = str(sp_d.get("id", ""))
				var sp_raw: Vector2 = sp_d["pos"]
				var sr_rect: Rect2 = _measure_target_visual_rect(st, sp_id, sp_raw)
				seq_rects.append(sr_rect)
				var ext_s: float = maxf(sr_rect.size.x, sr_rect.size.y) * 0.5
				seq_rs.append(clampf(ext_s + 6.0, 22.0, 42.0))

			for i in range(seq_pts.size() - 1):
				var p0: Vector2 = seq_rects[i].get_center()
				var p1: Vector2 = seq_rects[i + 1].get_center()
				var seg_v: Vector2 = p1 - p0
				var seg_len: float = seg_v.length()
				if seg_len > seq_rs[i] + seq_rs[i + 1] + 18.0:
					var d_seq: Vector2 = seg_v / seg_len
					var a_seq: Vector2 = p0 + d_seq * (seq_rs[i] + 6.0)
					var b_seq: Vector2 = p1 - d_seq * (seq_rs[i + 1] + 6.0)
					_draw_double_dashed_line(h, a_seq, b_seq, C_GUIDE_GOLD, 3.6, 9.0)
					_draw_dir_chevron(h, a_seq.lerp(b_seq, 0.5), d_seq, 8.2, C_GUIDE_GOLD, 3.6)

			for i in range(1, seq_pts.size()):
				var sp_c: Vector2 = seq_rects[i].get_center()
				var sp_id2: String = str(seq_pts[i].get("id", ""))
				var sp_col: Color = _guide_main_color(_sample_prop_color(st, sp_id2))
				var sr: float = clampf(seq_rs[i] * 0.92, 20.0, 38.0)
				if _is_elongated_rect(seq_rects[i]):
					_draw_double_dashed_rrect(h, seq_rects[i].grow(5.0), sp_col, 2.6)
					_draw_order_badge(h, Vector2(sp_c.x, maxf(top_safe_y, seq_rects[i].position.y - 16.0)), i + 1, false)
				else:
					_draw_double_dashed_circle(h, sp_c, sr, sp_col, 2.6, 12)
					_draw_order_badge(h, Vector2(sp_c.x, maxf(top_safe_y, sp_c.y - sr - 13.0)), i + 1, false)

	var primary_rect: Rect2 = vrects[0]
	var primary_center: Vector2 = vcenters[0]
	var primary_is_bar: bool = _is_elongated_rect(primary_rect)
	var primary_ring_r: float = 32.0
	var primary_box: Rect2 = primary_rect.grow(7.0)
	var avoid_hand_circles: Array = []
	var avoid_hand_rects: Array[Rect2] = _top_toolbar_corner_rects(g)

	# 本步已完成但仍可见的子目标：绘制专属薄荷完成反馈，与待点目标和当前演示焦点清晰区分
	var done_tap_ids: Array[String] = _collect_done_tap_ids(st)
	for did in done_tap_ids:
		var dp_raw: Vector2 = st.scene.node_screen_pos(did)
		var dvr: Rect2 = _measure_target_visual_rect(st, did, dp_raw)
		var dvc: Vector2 = dvr.get_center()
		var d_bar: bool = _is_elongated_rect(dvr)
		var d_r: float = clampf(maxf(dvr.size.x, dvr.size.y) * 0.5 + 4.0, 18.0, 40.0)
		var d_badge: Vector2 = _draw_done_target_feedback(h, dvc, d_r, d_bar, dvr.grow(4.0), top_safe_y)
		avoid_hand_circles.append({"c": d_badge, "r": 14.0})

	for i in range(n):
		var item: Dictionary = targets[i]
		var nid: String = str(item.get("id", ""))
		var vr: Rect2 = vrects[i]
		var vc: Vector2 = vcenters[i]
		var prop_col: Color = _sample_prop_color(st, nid)
		var ring_col: Color = _guide_main_color(prop_col)
		var taps_left: int = int(item.get("taps_left", 1))
		var taps_total: int = int(item.get("taps_each", 1))
		var is_primary: bool = i == 0
		var is_bar: bool = _is_elongated_rect(vr)

		# 计算与最近同级目标间距，确保多目标并排时不互撞、不挤占彼此画面
		var min_peer_d: float = 1e9
		for j in range(n):
			if j != i:
				min_peer_d = minf(min_peer_d, vc.distance_to(vcenters[j]))

		var half_max: float = maxf(vr.size.x, vr.size.y) * 0.5
		var is_small: bool = half_max <= 30.0
		var max_r_peer: float = minf(52.0, min_peer_d * 0.42) if min_peer_d < 220.0 else 52.0
		var fit_r: float = clampf(half_max + (7.0 if is_small else 6.0), 22.0, maxf(24.0, max_r_peer))
		var fit_box: Rect2 = vr.grow(7.0 if is_primary else 5.0)
		var bottom_y: float = fit_box.end.y if is_bar else (vc.y + fit_r)
		var top_y_edge: float = fit_box.position.y if is_bar else (vc.y - fit_r)

		if is_primary:
			primary_ring_r = fit_r
			primary_box = fit_box
			if is_bar:
				_draw_guide_rrect_breath(h, fit_box, ring_col, t, motion, demo_boost or strong_hint, true)
			else:
				_draw_tap_fitted_ring(h, vc, fit_r, ring_col, t, motion, demo_boost or strong_hint, is_small)
			if ord_mode == "seq":
				_draw_order_badge(h, Vector2(vc.x, maxf(top_safe_y, top_y_edge - 15.0)), 1, true)
		else:
			# 任意顺序其余尚可点目标：柔和细虚环既表明可直接点击，又与当前演示焦点明显拉开层级
			var sec_a: float = (0.66 + 0.14 * (sin(t * 2.6 + float(i) * 0.9) * 0.5 + 0.5)) if motion else 0.74
			if is_bar:
				_draw_secondary_dashed_rrect(h, fit_box, ring_col, sec_a)
			else:
				var sec_r: float = clampf(fit_r * 0.90, 20.0, 42.0)
				_draw_secondary_dashed_circle(h, vc, sec_r, ring_col, sec_a)
				bottom_y = vc.y + sec_r

		if is_bar:
			avoid_hand_rects.append(fit_box.grow(2.0 if is_primary else 5.0))
		else:
			avoid_hand_circles.append({"c": vc, "r": fit_r + (1.0 if is_primary else 6.0)})

		# 多次点按进度点（避开主环边界）
		if taps_total > 1:
			var done_n: int = taps_total - taps_left
			var dots_y: float = bottom_y + 14.0
			for k in range(taps_total):
				var dp: Vector2 = Vector2(vc.x + (float(k) - float(taps_total - 1) * 0.5) * 19.0, dots_y)
				_draw_soft_dot(h, dp, 7.2, C_GUIDE_OUTLINE)
				_draw_soft_dot(h, dp, 5.4, C_MINT if k < done_n else C_PAPER)
				avoid_hand_circles.append({"c": dp, "r": 11.0})

	# 节奏轻点小手：站在主目标轮廓外侧，食指尖明确朝向目标本身轻点，绝不遮盖小件或细长物主体
	var tap_beat: float = 0.0
	if motion:
		var cyc: float = fmod(t * (1.35 if demo_boost else 1.05), 1.0)
		if cyc < 0.32:
			tap_beat = sin((cyc / 0.32) * PI * 0.5)
		elif cyc < 0.60:
			tap_beat = cos(((cyc - 0.32) / 0.28) * PI * 0.5)
	else:
		tap_beat = 0.30

	var half_primary: Vector2 = (primary_box.size * 0.5) if primary_is_bar else Vector2(primary_ring_r, primary_ring_r)
	var tap_cands: Array = [
		{"dir": Vector2(0.70, 0.72).normalized(), "tilt": -0.36, "flip": false, "bonus": 10.0},
		{"dir": Vector2(-0.70, 0.72).normalized(), "tilt": 0.36, "flip": true, "bonus": 8.0},
		{"dir": Vector2(0.86, 0.51).normalized(), "tilt": -0.52, "flip": false, "bonus": 4.5},
		{"dir": Vector2(-0.86, 0.51).normalized(), "tilt": 0.52, "flip": true, "bonus": 3.5},
		{"dir": Vector2(0.16, 0.98).normalized(), "tilt": -0.14, "flip": false, "bonus": 2.0}
	]
	var best_tap_score: float = -1e9
	var best_tap_dir: Vector2 = Vector2(0.70, 0.72).normalized()
	var best_tap_tilt: float = -0.36
	var best_tap_flip: bool = false
	var best_tap_edge: float = primary_ring_r

	for cand_raw in tap_cands:
		var cand: Dictionary = cand_raw
		var cdir: Vector2 = cand["dir"]
		var ctilt: float = float(cand["tilt"])
		var cflip: bool = bool(cand["flip"])
		var edge_d: float = _rect_dir_edge_dist(half_primary, cdir, 3.0) if primary_is_bar else (primary_ring_r + 3.0)
		var tip_try: Vector2 = primary_center + cdir * (edge_d + 6.0)
		var clr: float = _eval_hand_clearance(tip_try, ctilt, cflip, avoid_hand_circles, avoid_hand_rects, hand_safe)
		var score: float = clr + float(cand["bonus"])
		# 目标靠右时轻度鼓励站在左下方以远离右侧角色
		if primary_center.x > 860.0 and cdir.x < 0.0:
			score += 5.0
		if score > best_tap_score:
			best_tap_score = score
			best_tap_dir = cdir
			best_tap_tilt = ctilt
			best_tap_flip = cflip
			best_tap_edge = edge_d

	var tip_rest: Vector2 = primary_center + best_tap_dir * (best_tap_edge + 7.0)
	var tip_now: Vector2 = _clamp_hand_tip(tip_rest - best_tap_dir * (7.5 * tap_beat), g)
	if tap_beat > 0.50:
		var rip_u: float = (tap_beat - 0.50) / 0.50
		var rip_c: Vector2 = primary_center + best_tap_dir * maxf(10.0, best_tap_edge - 2.0)
		var rip_r: float = 8.0 + 15.0 * rip_u
		h.draw_circle(rip_c, rip_r + 2.0, Color(C_GUIDE_OUTLINE, 0.52 * (1.0 - rip_u * 0.55)), false, 4.6, true)
		h.draw_circle(rip_c, rip_r, Color(C_GUIDE_GOLD, 0.92 * (1.0 - rip_u * 0.45)), false, 2.8, true)
	if strong_hint:
		var sp_off: Vector2 = Vector2(-best_tap_dir.x * (half_primary.x + 8.0), -(half_primary.y + 8.0))
		_draw_sparkle(h, primary_center + sp_off, 9.5, C_GUIDE_WHITE)
	_draw_guide_hand(h, tip_now, "point", tap_beat, best_tap_tilt, 0.96 if demo_boost else 0.88, best_tap_flip)


func _collect_remaining_tap_seq(st) -> Array:
	var out: Array = []
	if st == null or st.scene == null or not (st.steps is Array):
		return out
	var sidx: int = int(st.step_idx)
	if sidx < 0 or sidx >= st.steps.size():
		return out
	var step_raw: Variant = st.steps[sidx]
	if not step_raw is Dictionary:
		return out
	var step_d: Dictionary = step_raw
	var goal_raw: Variant = step_d.get("goal", {})
	if not goal_raw is Dictionary:
		return out
	var goal: Dictionary = goal_raw
	var tgts_raw: Variant = goal.get("targets", [])
	if not tgts_raw is Array:
		return out
	var tgts: Array = tgts_raw
	var need: int = clampi(int(goal.get("taps_each", 1)), 1, 3)
	var hr: float = clampf(float(goal.get("hit_r", 78.0)), 48.0, 140.0)
	for tid_raw in tgts:
		var tid: String = str(tid_raw)
		if int(st.tap_counts.get(tid, 0)) < need and bool(st.scene.is_node_visible(tid)):
			out.append({
				"id": tid,
				"pos": st.scene.node_screen_pos(tid),
				"hit_r": hr
			})
	return out


func _collect_done_tap_ids(st) -> Array[String]:
	var out: Array[String] = []
	if st == null or st.scene == null or not (st.steps is Array):
		return out
	var sidx: int = int(st.step_idx)
	if sidx < 0 or sidx >= st.steps.size():
		return out
	var step_raw: Variant = st.steps[sidx]
	if not (step_raw is Dictionary):
		return out
	var goal_raw: Variant = (step_raw as Dictionary).get("goal", {})
	if not (goal_raw is Dictionary):
		return out
	var goal: Dictionary = goal_raw
	var tgts_raw: Variant = goal.get("targets", [])
	if not (tgts_raw is Array):
		return out
	var need: int = clampi(int(goal.get("taps_each", 1)), 1, 3)
	for tid_raw in (tgts_raw as Array):
		var tid: String = str(tid_raw)
		if tid != "" and int(st.tap_counts.get(tid, 0)) >= need and bool(st.scene.is_node_visible(tid)):
			out.append(tid)
	return out


# --- 2) drag：精确缩放贴合起点 + 柔和无准星落位 + 长短距防撞疏朗弧轨 + 真起止抓拖小手 + 布局缓存 ---
func _paint_drag(h, g, st, targets: Array, t: float, motion: bool, demo_boost: bool, strong_hint: bool) -> void:
	if targets.is_empty():
		return
	var active_idx: int = int(st.drag_active_idx)
	var sel_idx: int = int(st.drag_selected_idx)
	var pointer: Vector2 = g.pointer
	var hand_safe: Rect2 = _hand_safe_rect(g)

	# 多待拖物体时仅聚焦主目标（或当前拖动/选中项），其余给轻盈虚线提示，避免多亮圈和多弧线互抢
	var focus_i: int = 0
	for k in range(targets.size()):
		var t_item: Dictionary = targets[k]
		var k_idx: int = int(t_item.get("item_index", k))
		if k_idx == active_idx or k_idx == sel_idx:
			focus_i = k
			break

	var layout: Dictionary = _drag_get_or_build_layout(g, st, targets, focus_i, active_idx >= 0, hand_safe)
	var items_raw: Variant = layout.get("items", [])
	var items_arr: Array = items_raw if items_raw is Array else []
	if focus_i < 0 or focus_i >= items_arr.size():
		return

	# 1. 非焦点待拖项与已完成项：非焦点用柔和次级虚线拉开层级，已完成且仍可见项展示薄荷完成反馈
	var top_safe_d: float = maxf(_step_top_bar_y(g) + 52.0, 122.0)
	if st != null and st.scene != null and st.drag_items is Array and st.drag_done is Array:
		var d_items: Array = st.drag_items
		var d_done: Array = st.drag_done
		var dn_lim: int = mini(d_items.size(), d_done.size())
		for di in range(dn_lim):
			if not bool(d_done[di]) or not (d_items[di] is Dictionary):
				continue
			var ditem: Dictionary = d_items[di]
			if bool(ditem.get("hide_on_drop", false)):
				continue
			var dnid: String = str(ditem.get("node", ""))
			if dnid == "" or not bool(st.scene.is_node_visible(dnid)):
				continue
			var dpos: Vector2 = st.scene.node_screen_pos(dnid)
			var drect: Rect2 = _drag_measure_scaled_rect(st, dnid, dpos, 22.0)
			var d_bar: bool = _is_elongated_rect(drect)
			var drad: float = clampf(maxf(drect.size.x, drect.size.y) * 0.5 + 3.0, 16.0, 34.0)
			_draw_done_target_feedback(h, drect.get_center(), drad, d_bar, drect.grow(3.0), top_safe_d)

	if active_idx < 0:
		var sec_a: float = (0.64 + 0.12 * (sin(t * 2.6) * 0.5 + 0.5)) if motion else 0.72
		for i in range(items_arr.size()):
			if i == focus_i:
				continue
			var sec_d: Dictionary = items_arr[i]
			var sec_bar: bool = bool(sec_d["is_bar"])
			var sec_ring_col: Color = sec_d["ring_col"]
			if sec_bar:
				var sec_sb: Rect2 = sec_d["src_box"]
				var sec_db: Rect2 = sec_d["dst_box"]
				_draw_secondary_dashed_rrect(h, sec_sb.grow(-1.0), sec_ring_col, sec_a)
				_draw_secondary_dashed_rrect(h, sec_db.grow(-1.0), C_GUIDE_GOLD, sec_a * 0.80)
			else:
				var sec_sc: Vector2 = sec_d["src_c"]
				var sec_dc: Vector2 = sec_d["dst_c"]
				var sec_hr: float = float(sec_d["hr"])
				var sec_sr: float = float(sec_d["sr"])
				_draw_secondary_dashed_circle(h, sec_sc, maxf(16.0, sec_hr - 2.0), sec_ring_col, sec_a)
				_draw_secondary_dashed_circle(h, sec_dc, maxf(16.0, sec_sr - 2.0), C_GUIDE_GOLD, sec_a * 0.80)

	# 2. 主焦点项
	var foc_d: Dictionary = items_arr[focus_i]
	var item_idx: int = int(foc_d["item_index"])
	var is_dragging: bool = active_idx == item_idx
	var is_selected: bool = sel_idx == item_idx
	var src_c: Vector2 = foc_d["src_c"]
	var dst_c: Vector2 = foc_d["dst_c"]
	var dist: float = float(foc_d["dist"])
	var src_is_bar: bool = bool(foc_d["is_bar"])
	var hr: float = float(foc_d["hr"])
	var sr: float = float(foc_d["sr"])
	var src_box: Rect2 = foc_d["src_box"]
	var dst_box: Rect2 = foc_d["dst_box"]
	var snap_r: float = float(foc_d["snap_r"])
	var ring_col: Color = foc_d["ring_col"]
	var near_dst: bool = is_dragging and pointer.distance_to(dst_c) <= snap_r

	# 2.1 目标柔光落位（绘本风圆润虚位，保持 3D 槽位通透可见，与实线起点拉开虚实主次）
	var slot_col: Color = C_MINT if near_dst else C_GUIDE_GOLD
	_drag_draw_soft_target(h, dst_c, src_is_bar, dst_box, sr, slot_col, near_dst, t, motion)
	if is_dragging or is_selected:
		var bob: float = sin(t * 6.0) * 4.0 if motion else 0.0
		var dst_top_y: float = dst_box.position.y if src_is_bar else (dst_c.y - sr)
		_draw_dir_chevron(h, Vector2(dst_c.x, dst_top_y - 13.0 + bob), Vector2.DOWN, 9.6, slot_col, 3.8)
	if near_dst:
		var sp_x: float = (dst_box.size.x * 0.44) if src_is_bar else (sr * 0.66)
		var sp_y: float = (dst_box.size.y * 0.44) if src_is_bar else (sr * 0.66)
		_draw_sparkle(h, dst_c + Vector2(sp_x, -sp_y), 11.5, C_GUIDE_WHITE)

	# 拖动中保持引导开关语义：隐藏起点轮廓、弧轨与示范手，专注落位反馈
	if is_dragging:
		return

	# 预先计算循环节拍，供起点抓稳脉冲与示范小手同步呼应（移动时起点依然持续醒目）
	var cyc_v: Vector4 = _guide_motion_cycle(t, motion, demo_boost, 0.40, 0.46)
	var gu: float = cyc_v.x
	var press_h: float = cyc_v.y
	var alpha_h: float = (0.96 if demo_boost else 0.90) * cyc_v.z
	var start_pulse: float = cyc_v.w

	# 2.2 起点抓握实线轮廓（外涟漪 + 实环，手离开起点移动时起点依然一眼明确）
	var pick_col: Color = C_GUIDE_GOLD if is_selected else ring_col
	if src_is_bar:
		_draw_guide_rrect_breath(h, src_box, pick_col, t, motion, strong_hint or is_selected or start_pulse > 0.35, true)
	else:
		_drag_draw_src_ring(h, src_c, hr, pick_col, t, motion, strong_hint or is_selected, start_pulse)

	# 2.3 统一暖金防撞弧形指引轨与暖金实心箭头（长短距自适应，避免箭头堆叠）
	var has_arch: bool = bool(layout.get("has_arch", false))
	var arch_pts_raw: Variant = layout.get("arch_pts", [])
	var arch_pts: Array = arch_pts_raw if arch_pts_raw is Array else []
	var arch_len: float = float(layout.get("arch_len", 0.0))
	if has_arch and arch_pts.size() >= 2:
		_drag_draw_cached_arch(h, layout, C_GUIDE_GOLD, C_GUIDE_GOLD, t, motion)
	elif dist > 22.0:
		var short_dir: Vector2 = (dst_c - src_c).normalized()
		_draw_filled_arrow(h, src_c.lerp(dst_c, 0.56), short_dir, 9.6, C_GUIDE_GOLD)

	# 2.4 真起点到真终点示范小手（起始停留足够，完整保留抓拖全过程，禁动效稳锚起点）
	if active_idx >= 0:
		return

	if is_selected:
		var sb: float = (sin(t * 5.0) * 0.5 + 0.5) if motion else 0.4
		var sel_dir: Vector2 = layout["sel_out_dir"]
		var sel_base_tip: Vector2 = layout["sel_tip"]
		var sel_tip: Vector2 = _clamp_hand_tip(sel_base_tip - sel_dir * (5.0 * sb), g)
		_draw_guide_hand(h, sel_tip, "point", sb, float(layout["sel_tilt"]), 0.96, bool(layout["sel_flip"]))
		return

	var hand_p0: Vector2 = layout["hand_p0"]
	var hand_p1: Vector2 = layout["hand_p1"]
	var hand_p2: Vector2 = layout["hand_p2"]
	var hand_tilt: float = float(layout["hand_tilt"])
	var hand_flip: bool = bool(layout["hand_flip"])

	var tip_now: Vector2 = _clamp_hand_tip(_quad_bezier(hand_p0, hand_p1, hand_p2, gu), g)
	if motion and gu > 0.08 and gu < 0.94 and arch_len >= 34.0:
		for k in range(1, 3):
			var tu: float = maxf(0.0, gu - float(k) * 0.075)
			var tp: Vector2 = _quad_bezier(hand_p0, hand_p1, hand_p2, tu)
			if tp.distance_to(tip_now) < 8.0:
				continue
			var ta: float = (1.0 - float(k) * 0.30) * alpha_h
			_draw_soft_dot(h, tp, 4.6 - float(k) * 0.8, Color(C_GUIDE_OUTLINE, 0.38 * ta))
			_draw_soft_dot(h, tp, 3.0 - float(k) * 0.6, Color(C_GUIDE_WHITE, 0.88 * ta))
		if demo_boost:
			_draw_sparkle(h, tip_now + Vector2(0.0, -8.0), 7.6, C_GUIDE_WHITE)
	_draw_guide_hand(h, tip_now, "pinch", press_h, hand_tilt, alpha_h, hand_flip)


# --- drag 独立作用域私有辅助（绝不修改公用函数，含 O(1) 布局缓存） ---

func _drag_stage_scale(st) -> float:
	if st == null or st.scene == null:
		return 1.0
	var sc_raw: Variant = st.scene.get("_stage_scale")
	if sc_raw != null:
		return clampf(float(sc_raw), 0.5, 1.5)
	return 1.0


func _drag_node_chain_rz_scale(nodes_d: Dictionary, nid: String, stage_sc: float) -> Vector3:
	var rz_deg: float = 0.0
	var sx: float = stage_sc
	var sy: float = stage_sc
	var cur: String = nid
	var guard: int = 0
	while cur != "" and nodes_d.has(cur) and guard < 8:
		guard += 1
		var rec: Dictionary = nodes_d[cur]
		var rot_v: Vector3 = rec.get("rot_deg", Vector3.ZERO)
		var sc_v: Vector3 = rec.get("scale", Vector3.ONE)
		rz_deg += rot_v.z
		sx *= absf(sc_v.x)
		sy *= absf(sc_v.y)
		cur = str(rec.get("parent", ""))
	return Vector3(deg_to_rad(rz_deg), sx, sy)


func _drag_measure_scaled_rect(st, nid: String, fallback_pos: Vector2, max_center_shift: float) -> Rect2:
	if st == null or st.scene == null or not st.scene.nodes.has(nid):
		return Rect2(fallback_pos - Vector2(22.0, 22.0), Vector2(44.0, 44.0))
	var nodes_d: Dictionary = st.scene.nodes
	var stage_sc: float = _drag_stage_scale(st)
	var min_x: float = 1e9
	var min_y: float = 1e9
	var max_x: float = -1e9
	var max_y: float = -1e9
	var found: bool = false

	var stack: Array[String] = [nid]
	var guard: int = 0
	while not stack.is_empty() and guard < 16:
		guard += 1
		var cid: String = str(stack.pop_back())
		if not nodes_d.has(cid):
			continue
		var crec: Dictionary = nodes_d[cid]
		if not bool(st.scene.is_node_visible(cid)):
			continue
		var cshape: String = str(crec.get("shape", ""))
		var cmat: String = str(crec.get("mat", ""))
		var is_fx: bool = cmat == "slot" or bool(crec.get("is_beam", false)) or bool(crec.get("is_halo_orb", false)) or bool(crec.get("is_light_pool", false))
		var kids_raw: Variant = crec.get("children", [])
		var kids: Array = kids_raw if kids_raw is Array else []

		if cshape != "group" and not is_fx:
			var cp: Vector2 = st.scene.node_screen_pos(cid)
			if cid == nid or cp.distance_to(fallback_pos) <= 120.0:
				var rz_sc: Vector3 = _drag_node_chain_rz_scale(nodes_d, cid, stage_sc)
				var raw_ext: Vector2 = _raw_shape_half_extents(crec)
				var hx: float = raw_ext.x * rz_sc.y
				var hy: float = raw_ext.y * rz_sc.z
				var c_cos: float = absf(cos(rz_sc.x))
				var c_sin: float = absf(sin(rz_sc.x))
				var rx: float = clampf(c_cos * hx + c_sin * hy, 6.0, 82.0)
				var ry: float = clampf(c_sin * hx + c_cos * hy, 6.0, 82.0)
				min_x = minf(min_x, cp.x - rx)
				min_y = minf(min_y, cp.y - ry)
				max_x = maxf(max_x, cp.x + rx)
				max_y = maxf(max_y, cp.y + ry)
				found = true

		for k_raw in kids:
			stack.append(str(k_raw))

	if not found:
		# _measure_prop_extents 已包含祖先缩放与舞台缩放，避免重复乘 stage_sc
		var fb_ext: Vector2 = _measure_prop_extents(st, nid)
		var fhx: float = clampf(fb_ext.x, 12.0, 72.0)
		var fhy: float = clampf(fb_ext.y, 12.0, 72.0)
		return Rect2(fallback_pos - Vector2(fhx, fhy), Vector2(fhx * 2.0, fhy * 2.0))

	var raw_c: Vector2 = Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
	var off: Vector2 = raw_c - fallback_pos
	if off.length() > max_center_shift:
		off = off.normalized() * max_center_shift
	var c_final: Vector2 = fallback_pos + off
	var hw: float = clampf((max_x - min_x) * 0.5, 10.0, 76.0)
	var hh: float = clampf((max_y - min_y) * 0.5, 10.0, 76.0)
	return Rect2(c_final.x - hw, c_final.y - hh, hw * 2.0, hh * 2.0)


func _drag_get_or_build_layout(g, st, targets: Array, focus_i: int, is_active_drag: bool, hand_safe: Rect2) -> Dictionary:
	var min_arch_y: float = maxf(_step_top_bar_y(g) + 52.0, 122.0)
	var max_arch_y: float = minf(_bottom_bar_top_y(g) - 24.0, 562.0)
	var base_parts: PackedStringArray = PackedStringArray()
	base_parts.append(str(st.get_instance_id()) if st != null else "0")
	base_parts.append(str(int(st.group_id)) if st != null else "-1")
	base_parts.append(str(int(st.step_idx)) if st != null else "-1")
	base_parts.append(str(focus_i))
	base_parts.append("%d,%d,%d,%d,%d,%d,%d,%d" % [
		int(roundf(min_arch_y)),
		int(roundf(max_arch_y)),
		int(roundf(float(g.layout.toolbar_y))),
		int(roundf(float(g.layout.left_edge))),
		int(roundf(hand_safe.position.x)),
		int(roundf(hand_safe.position.y)),
		int(roundf(hand_safe.size.x)),
		int(roundf(hand_safe.size.y))
	])
	var idle_parts: PackedStringArray = base_parts.duplicate()
	var drag_parts: PackedStringArray = base_parts.duplicate()
	for i in range(targets.size()):
		var item: Dictionary = targets[i]
		var sp: Vector2 = item["pos"]
		var dp: Vector2 = item["to"]
		var id_s: String = str(item.get("id", ""))
		var to_s: String = str(item.get("to_id", ""))
		idle_parts.append("%s>%s:%d,%d>%d,%d" % [
			id_s, to_s,
			int(roundf(sp.x)), int(roundf(sp.y)),
			int(roundf(dp.x)), int(roundf(dp.y))
		])
		if i == focus_i:
			drag_parts.append("%s>%s:DRAG>%d,%d" % [
				id_s, to_s,
				int(roundf(dp.x)), int(roundf(dp.y))
			])
		else:
			drag_parts.append("%s>%s:%d,%d>%d,%d" % [
				id_s, to_s,
				int(roundf(sp.x)), int(roundf(sp.y)),
				int(roundf(dp.x)), int(roundf(dp.y))
			])
	var idle_key: String = "|".join(idle_parts)
	var drag_key: String = "|".join(drag_parts)
	if is_active_drag:
		if not _drag_guide_cache.is_empty() and str(_drag_guide_cache.get("drag_key", "")) == drag_key:
			return _drag_guide_cache
		_drag_guide_cache = _drag_build_layout(g, st, targets, focus_i, min_arch_y, max_arch_y, hand_safe, "", drag_key, true)
		return _drag_guide_cache
	if str(_drag_guide_cache.get("key", "")) != idle_key:
		_drag_guide_cache = _drag_build_layout(g, st, targets, focus_i, min_arch_y, max_arch_y, hand_safe, idle_key, drag_key, false)
	return _drag_guide_cache


func _drag_build_layout(g, st, targets: Array, focus_i: int, min_arch_y: float, max_arch_y: float, hand_safe: Rect2, cache_key: String, drag_key: String, skip_near_shrink: bool) -> Dictionary:
	var stage_sc: float = _drag_stage_scale(st)
	var items_out: Array = []
	for i in range(targets.size()):
		var item: Dictionary = targets[i]
		var nid: String = str(item.get("id", ""))
		var to_id: String = str(item.get("to_id", ""))
		var src_p: Vector2 = item["pos"]
		var dst_p: Vector2 = item["to"]
		var hit_r: float = clampf(float(item.get("hit_r", 80.0)), 52.0, 140.0)
		var snap_r: float = clampf(float(item.get("snap_r", 100.0)), 72.0, 140.0)
		var prop_col: Color = _sample_prop_color(st, nid)
		var ring_col: Color = _guide_main_color(prop_col)
		var arrow_col: Color = C_GUIDE_GOLD

		var max_shift: float = minf(hit_r * 0.40, 30.0)
		var src_rect: Rect2 = _drag_measure_scaled_rect(st, nid, src_p, max_shift)
		var src_c: Vector2 = src_rect.get_center()
		var dst_c: Vector2 = dst_p
		var dist: float = src_c.distance_to(dst_c)
		var is_bar: bool = _is_elongated_rect(src_rect)
		var src_half_max: float = maxf(src_rect.size.x, src_rect.size.y) * 0.5

		# 起点轮廓贴合实体外缘（对齐偶数像素提升圆环贴图缓存命中），终点保持柔和紧凑不压周边道具
		var hr: float = clampf(roundf((src_half_max + 4.5) * 0.5) * 2.0, 18.0, 38.0)
		var sr: float = clampf(roundf((minf(hr, 30.0)) * 0.5) * 2.0, 18.0, 30.0)
		var src_box: Rect2 = src_rect.grow(4.5)
		var dst_sz: Vector2 = Vector2(
			clampf(src_rect.size.x * 0.90 + 6.0, 32.0, 86.0),
			clampf(src_rect.size.y * 0.90 + 6.0, 26.0, 72.0)
		)
		var dst_box: Rect2 = Rect2(dst_c - dst_sz * 0.5, dst_sz)

		# 若存在实体槽位节点且非细长物，温和贴合但不膨胀遮挡周围结构
		if (not is_bar) and to_id != "" and st != null and st.scene != null and st.scene.nodes.has(to_id):
			var slot_rec: Dictionary = st.scene.nodes[to_id]
			if str(slot_rec.get("shape", "")) != "group":
				var slot_rz_sc: Vector3 = _drag_node_chain_rz_scale(st.scene.nodes, to_id, stage_sc)
				var slot_raw: Vector2 = _raw_shape_half_extents(slot_rec)
				var slot_ext: float = maxf(slot_raw.x * slot_rz_sc.y, slot_raw.y * slot_rz_sc.z)
				if slot_ext >= 12.0 and slot_ext <= 32.0:
					sr = clampf(roundf((slot_ext + 3.0) * 0.5) * 2.0, 18.0, 32.0)

		# 起终点较近时收紧双端轮廓，确保留出至少 34px 疏朗弧箭走廊，杜绝双圈挤压
		var dir_cd: Vector2 = (dst_c - src_c).normalized() if dist > 1.0 else Vector2.RIGHT
		var src_reach: float = _rect_dir_edge_dist(src_box.size * 0.5, dir_cd, 0.0) if is_bar else hr
		var dst_reach: float = _rect_dir_edge_dist(dst_box.size * 0.5, -dir_cd, 0.0) if is_bar else sr
		if (not skip_near_shrink) and dist > 36.0 and (src_reach + dst_reach) > (dist - 34.0):
			var sk: float = clampf((dist - 34.0) / maxf(1.0, src_reach + dst_reach), 0.58, 1.0)
			hr = clampf(roundf((hr * sk) * 0.5) * 2.0, 16.0, 38.0)
			sr = clampf(roundf((sr * sk) * 0.5) * 2.0, 16.0, 32.0)
			var s_sz: Vector2 = Vector2(maxf(28.0, src_box.size.x * sk), maxf(22.0, src_box.size.y * sk))
			var d_sz: Vector2 = Vector2(maxf(26.0, dst_box.size.x * sk), maxf(20.0, dst_box.size.y * sk))
			src_box = Rect2(src_c - s_sz * 0.5, s_sz)
			dst_box = Rect2(dst_c - d_sz * 0.5, d_sz)

		items_out.append({
			"id": nid,
			"to_id": to_id,
			"item_index": int(item.get("item_index", i)),
			"src_c": src_c,
			"dst_c": dst_c,
			"dist": dist,
			"is_bar": is_bar,
			"hr": hr,
			"sr": sr,
			"src_box": src_box,
			"dst_box": dst_box,
			"snap_r": snap_r,
			"ring_col": ring_col,
			"arrow_col": arrow_col
		})

	var foc: Dictionary = items_out[focus_i]
	var f_nid: String = str(foc["id"])
	var f_to_id: String = str(foc["to_id"])
	var f_src: Vector2 = foc["src_c"]
	var f_dst: Vector2 = foc["dst_c"]
	var f_dist: float = float(foc["dist"])
	var f_bar: bool = bool(foc["is_bar"])
	var f_hr: float = float(foc["hr"])
	var f_sr: float = float(foc["sr"])
	var f_sbox: Rect2 = foc["src_box"]
	var f_dbox: Rect2 = foc["dst_box"]

	var search_rect: Rect2 = Rect2(f_src, Vector2.ZERO).expand(f_dst).grow_individual(44.0, 140.0, 44.0, 96.0)
	var obs_rects: Array[Rect2] = _drag_collect_scaled_obstacles(st, f_nid, f_to_id, search_rect, stage_sc)
	for corner_r in _top_toolbar_corner_rects(g):
		obs_rects.append(corner_r)
	var mid_p: Vector2 = _drag_pick_arch_mid(f_src, f_dst, min_arch_y, max_arch_y, obs_rects)

	var u0: float = _drag_find_clear_u(f_src, mid_p, f_dst, f_bar, f_src, f_hr, f_sbox, 5.5, true)
	var u1: float = _drag_find_clear_u(f_src, mid_p, f_dst, f_bar, f_dst, f_sr, f_dbox, 16.5, false)
	var has_arch: bool = f_dist > 34.0 and (u1 > u0 + 0.06)

	var arch_pts: Array = []
	var arch_len: float = 0.0
	var chev_pts: Array[Vector2] = []
	var chev_dirs: Array[Vector2] = []
	var start_anchor_pt: Vector2 = f_src
	var arrow_tip: Vector2 = f_dst
	var arrow_dir: Vector2 = (f_dst - f_src).normalized() if f_dist > 1.0 else Vector2.RIGHT
	var arrow_sz: float = 10.0

	if has_arch:
		var segs: int = 16
		var prev_p: Vector2 = Vector2.ZERO
		for s_i in range(segs + 1):
			var u_val: float = lerpf(u0, u1, float(s_i) / float(segs))
			var pt: Vector2 = _quad_bezier(f_src, mid_p, f_dst, u_val)
			if s_i > 0:
				arch_len += prev_p.distance_to(pt)
			prev_p = pt
			arch_pts.append(pt)
		start_anchor_pt = arch_pts[0]
		arrow_sz = clampf(arch_len * 0.11, 9.0, 11.2)
		var end_pt: Vector2 = arch_pts[arch_pts.size() - 1]
		arrow_dir = _quad_bezier_tangent(f_src, mid_p, f_dst, u1)
		arrow_tip = end_pt + arrow_dir * 2.0

		# 按弧长严格疏朗排布中段小箭：短弧 0 枚、中弧 1 枚、长弧 2 枚，绝不拥挤堆叠
		var marks: Array[float] = []
		if arch_len >= 196.0:
			marks.append(0.34)
			marks.append(0.64)
		elif arch_len >= 108.0:
			marks.append(0.48)
		for m_frac in marks:
			var mu: float = lerpf(u0, u1, m_frac)
			chev_pts.append(_quad_bezier(f_src, mid_p, f_dst, mu))
			chev_dirs.append(_quad_bezier_tangent(f_src, mid_p, f_dst, mu))

	# 真起点到真终点的小手示范曲线：食指尖搭在源物体可抓下沿 -> 沿防撞弧掠过中段 -> 直达目标虚位
	var src_hy: float = (f_sbox.size.y * 0.5) if f_bar else f_hr
	var dst_hy: float = (f_dbox.size.y * 0.5) if f_bar else f_sr
	var going_right: bool = f_dst.x >= f_src.x
	var hand_p0: Vector2 = f_src + Vector2(0.0, clampf(src_hy * 0.34, 4.0, 8.0))
	var hand_p2: Vector2 = f_dst + Vector2(0.0, clampf(dst_hy * 0.34, 4.0, 8.0))
	var hand_p1: Vector2 = mid_p + Vector2(0.0, 2.0)
	if f_dist <= 34.0:
		hand_p1 = (hand_p0 + hand_p2) * 0.5 + Vector2(0.0, -14.0)
	var hand_tilt: float = -0.24 if going_right else 0.24
	var hand_flip: bool = not going_right

	# 选中源物体后引导轻点目标槽的外侧手势（缓存防撞结果）
	var avoid_sel: Array = [
		{"c": f_src, "r": f_hr + 6.0},
		{"c": f_dst, "r": f_sr + 7.0}
	]
	var dst_out_r: float = (maxf(f_dbox.size.x, f_dbox.size.y) * 0.5 + 12.0) if f_bar else (f_sr + 13.0)
	var sel_pose: Dictionary = _pick_ring_outside_hand_pose(f_dst, dst_out_r, f_src, avoid_sel, hand_safe)

	return {
		"key": cache_key,
		"drag_key": drag_key,
		"items": items_out,
		"has_arch": has_arch,
		"arch_pts": arch_pts,
		"arch_len": arch_len,
		"start_anchor_pt": start_anchor_pt,
		"chev_pts": chev_pts,
		"chev_dirs": chev_dirs,
		"arrow_tip": arrow_tip,
		"arrow_dir": arrow_dir,
		"arrow_sz": arrow_sz,
		"hand_p0": hand_p0,
		"hand_p1": hand_p1,
		"hand_p2": hand_p2,
		"hand_tilt": hand_tilt,
		"hand_flip": hand_flip,
		"sel_tip": sel_pose["tip"],
		"sel_tilt": float(sel_pose["tilt"]),
		"sel_flip": bool(sel_pose["flip_x"]),
		"sel_out_dir": sel_pose["out_dir"]
	}


func _drag_collect_scaled_obstacles(st, src_nid: String, dst_nid: String, search_rect: Rect2, stage_sc: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if st == null or st.scene == null or st.scene.nodes.is_empty():
		return out
	var nodes_d: Dictionary = st.scene.nodes
	var skip_ids: Dictionary = {}
	var roots: Array[String] = [src_nid, dst_nid]
	for root_id in roots:
		if root_id == "" or not nodes_d.has(root_id):
			continue
		var stack: Array[String] = [root_id]
		var guard: int = 0
		while not stack.is_empty() and guard < 16:
			guard += 1
			var cid: String = str(stack.pop_back())
			skip_ids[cid] = true
			if nodes_d.has(cid):
				var c_node: Dictionary = nodes_d[cid]
				var kids_raw: Variant = c_node.get("children", [])
				if kids_raw is Array:
					for kr in (kids_raw as Array):
						stack.append(str(kr))

	for oid_raw in nodes_d:
		var oid: String = str(oid_raw)
		if skip_ids.has(oid) or not bool(st.scene.is_node_visible(oid)):
			continue
		var orec: Dictionary = nodes_d[oid]
		var oshape: String = str(orec.get("shape", ""))
		var omat: String = str(orec.get("mat", ""))
		if oshape == "group" or omat == "slot" or bool(orec.get("is_beam", false)) or bool(orec.get("is_halo_orb", false)) or bool(orec.get("is_light_pool", false)):
			continue
		var op: Vector2 = st.scene.node_screen_pos(oid)
		if not search_rect.has_point(op):
			continue
		var rz_sc: Vector3 = _drag_node_chain_rz_scale(nodes_d, oid, stage_sc)
		var raw_ext: Vector2 = _raw_shape_half_extents(orec)
		var hx: float = raw_ext.x * rz_sc.y
		var hy: float = raw_ext.y * rz_sc.z
		var orx: float = absf(cos(rz_sc.x)) * hx + absf(sin(rz_sc.x)) * hy
		var ory: float = absf(sin(rz_sc.x)) * hx + absf(cos(rz_sc.x)) * hy
		if orx > 74.0 or ory > 74.0 or orx < 6.0 or ory < 6.0:
			continue
		out.append(Rect2(op.x - orx, op.y - ory, orx * 2.0, ory * 2.0))
		if out.size() >= 12:
			break
	return out


func _drag_pick_arch_mid(src_c: Vector2, dst_c: Vector2, min_arch_y: float, max_arch_y: float, obs_rects: Array[Rect2]) -> Vector2:
	var chord: Vector2 = dst_c - src_c
	var dist: float = chord.length()
	var mid_base: Vector2 = (src_c + dst_c) * 0.5
	var dir_c: Vector2 = chord.normalized() if dist > 1.0 else Vector2.RIGHT
	var normal_up: Vector2 = Vector2(dir_c.y, -dir_c.x)
	if normal_up.y > 0.0:
		normal_up = -normal_up
	if absf(normal_up.y) < 0.25:
		normal_up = Vector2(1.0 if mid_base.x < 640.0 else -1.0, -0.35).normalized()

	# 长短距离各自自然拱起：短距轻盈低弧，中长距舒展抛物弧（控制点抬升约为实际弧顶 2 倍）
	var base_lift: float = clampf(dist * 0.44, 38.0, 56.0) if dist < 115.0 else clampf(dist * 0.36, 56.0, 108.0)
	var lift_factors: Array[float] = [1.0, 1.32, 0.72, 0.46, -0.45]
	var best_mid: Vector2 = mid_base + normal_up * base_lift
	var best_score: float = -1e9

	for idx in range(lift_factors.size()):
		var lf: float = lift_factors[idx]
		var cand_mid: Vector2 = mid_base + normal_up * (base_lift * lf)
		var apex_y: float = mid_base.y * 0.5 + cand_mid.y * 0.5
		if apex_y < min_arch_y:
			cand_mid.y += (min_arch_y - apex_y) * 2.0
		elif apex_y > max_arch_y:
			cand_mid.y -= (apex_y - max_arch_y) * 2.0

		var worst_arc_clr: float = 48.0
		var worst_palm_clr: float = 48.0
		for k in range(1, 6):
			var u: float = float(k) / 6.0
			var pt: Vector2 = _quad_bezier(src_c, cand_mid, dst_c, u)
			worst_arc_clr = minf(worst_arc_clr, pt.y - min_arch_y)
			worst_arc_clr = minf(worst_arc_clr, max_arch_y - pt.y)
			# 同步评估弧线正下方手掌通过区，避免动态拖动小手掌心压盖盘中其他道具
			var palm_p: Vector2 = pt + Vector2(0.0, 24.0)
			for orect in obs_rects:
				worst_arc_clr = minf(worst_arc_clr, _point_rect_clearance(pt, orect) - 10.0)
				worst_palm_clr = minf(worst_palm_clr, _point_rect_clearance(palm_p, orect) - 14.0)

		var pref: float = 11.0 if idx == 0 else (9.5 if idx == 1 else (7.0 if idx == 2 else (3.5 if idx == 3 else -6.0)))
		var score: float = minf(worst_arc_clr, 26.0) * 3.2 + minf(worst_palm_clr, 20.0) * 2.0 + pref
		if worst_arc_clr < 0.0:
			score += worst_arc_clr * 6.0
		if worst_palm_clr < 0.0:
			score += worst_palm_clr * 3.5
		if score > best_score:
			best_score = score
			best_mid = cand_mid

	return best_mid


func _drag_find_clear_u(
	p0: Vector2, p1: Vector2, p2: Vector2,
	is_bar: bool, center_p: Vector2, rad: float, rect: Rect2, margin: float, from_start: bool
) -> float:
	var steps_n: int = 28
	if from_start:
		for k in range(steps_n + 1):
			var u: float = float(k) / float(steps_n)
			var pt: Vector2 = _quad_bezier(p0, p1, p2, u)
			var clr: float = _point_rect_clearance(pt, rect) if is_bar else (pt.distance_to(center_p) - rad)
			if clr >= margin:
				return clampf(u, 0.05, 0.46)
		return 0.30
	for k in range(steps_n, -1, -1):
		var u: float = float(k) / float(steps_n)
		var pt: Vector2 = _quad_bezier(p0, p1, p2, u)
		var clr: float = _point_rect_clearance(pt, rect) if is_bar else (pt.distance_to(center_p) - rad)
		if clr >= margin:
			return clampf(u, 0.54, 0.95)
	return 0.70


func _drag_draw_src_ring(h, center_p: Vector2, radius: float, col: Color, phase: float, motion: bool, strong: bool, start_pulse: float = 0.0) -> void:
	var pulse: float = (sin(phase * 3.6) * 0.5 + 0.5) if motion else 0.80
	var r: float = radius + (2.6 * pulse if motion else 1.2)
	var a: float = 0.94 + 0.06 * pulse if strong else 0.90 + 0.10 * pulse
	# 外扩暖金涟漪（无动画态保柔和外光环），确保小手滑向终点时起点轮廓依然醒目明确
	if motion:
		var rip_u: float = fmod(phase * 0.66, 1.0)
		var rip_r: float = radius + 3.5 + 13.0 * rip_u
		var rip_a: float = (1.0 - rip_u) * (0.72 if (strong or start_pulse > 0.30) else 0.52)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 32, Color(C_GUIDE_OUTLINE, 0.42 * rip_a), 4.6, true)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 32, Color(col, rip_a), 2.6, true)
	else:
		var halo_r: float = r + 5.0
		h.draw_arc(center_p, halo_r, 0.0, TAU, 32, Color(C_GUIDE_OUTLINE, 0.42), 4.4, true)
		h.draw_arc(center_p, halo_r, 0.0, TAU, 32, Color(col, 0.78), 2.4, true)
	_draw_cached_ring(h, center_p, r, radius, 9.6, 6.2, 3.4, 0.90, 0.98, col, a, 0, 0.0, 0.0)
	if strong or start_pulse > 0.35:
		_draw_sparkle(h, center_p + Vector2(r * 0.72, -r * 0.72), 8.2 + (2.0 * pulse if motion else 0.0), C_GUIDE_WHITE)


func _drag_draw_soft_target(h, center_p: Vector2, is_bar: bool, slot_rect: Rect2, slot_r: float, slot_col: Color, near_dst: bool, t: float, motion: bool) -> void:
	if is_bar:
		var inner_r: Rect2 = slot_rect.grow(-2.0)
		var rad: float = clampf(minf(inner_r.size.x, inner_r.size.y) * 0.44, 6.0, 20.0)
		_draw_rrect_fill(h, inner_r, rad, Color(C_GUIDE_WHITE, 0.20 if near_dst else 0.11))
		_draw_rrect_fill(h, inner_r.grow(-2.0), maxf(4.0, rad - 2.0), Color(slot_col, 0.22 if near_dst else 0.10))
		_draw_double_dashed_rrect(h, slot_rect, slot_col, 2.4)
		if near_dst:
			var pulse_b: float = (sin(t * 5.2) * 0.5 + 0.5) if motion else 0.78
			_draw_rrect_stroke(h, slot_rect.grow(3.0 + 1.8 * pulse_b), rad + 3.5, Color(slot_col, 0.52), 3.0)
	else:
		_draw_soft_dot(h, center_p, maxf(6.0, slot_r - 1.5), Color(C_GUIDE_WHITE, 0.20 if near_dst else 0.11))
		_draw_soft_dot(h, center_p, maxf(5.0, slot_r - 3.5), Color(slot_col, 0.22 if near_dst else 0.10))
		_draw_double_dashed_circle(h, center_p, slot_r, slot_col, 2.4, 12)
		if near_dst:
			var pulse_c: float = (sin(t * 5.2) * 0.5 + 0.5) if motion else 0.78
			h.draw_arc(center_p, slot_r + 3.5 + 1.8 * pulse_c, 0.0, TAU, 24, Color(slot_col, 0.52), 3.0, true)


func _drag_draw_cached_arch(h, layout: Dictionary, main_col: Color, arrow_col: Color, t: float, motion: bool) -> void:
	var pts: Array = layout["arch_pts"]
	var arch_len: float = float(layout["arch_len"])
	var start_pt: Vector2 = layout["start_anchor_pt"]
	var chev_pts: Array = layout["chev_pts"]
	var chev_dirs: Array = layout["chev_dirs"]
	var arrow_tip: Vector2 = layout["arrow_tip"]
	var arrow_dir: Vector2 = layout["arrow_dir"]
	var arrow_sz: float = maxf(10.0, float(layout["arrow_sz"]))

	# 统一暖金轨道三层描边（深暖棕外描边 + 暖白衬 + 饱满暖金芯）
	_draw_line(h, pts, Color(main_col, 0.14), 14.0, true)
	_draw_line(h, pts, Color(C_GUIDE_OUTLINE, 0.88), 10.6, true)
	_draw_line(h, pts, Color(C_GUIDE_WHITE, 0.96), 7.2, true)
	_draw_line(h, pts, Color(main_col, 0.98), 4.4, true)

	# 起点出口清晰暖金锚豆，强化「由此出发」视觉导向
	_draw_soft_dot(h, start_pt, 6.4, C_GUIDE_OUTLINE)
	_draw_soft_dot(h, start_pt, 4.6, C_GUIDE_WHITE)
	_draw_soft_dot(h, start_pt, 3.0, main_col)

	for k in range(chev_pts.size()):
		var mp: Vector2 = chev_pts[k]
		var tang: Vector2 = chev_dirs[k]
		var wave: float = (sin(t * 4.6 - float(k) * 1.1) * 0.5 + 0.5) if motion else 0.84
		_draw_dir_chevron(h, mp, tang, 8.2, main_col.lerp(C_GUIDE_WHITE, 0.12 * wave), 3.4)

	if motion and arch_len >= 38.0:
		var flow_u: float = fmod(t * 0.76, 1.0)
		var fp: Vector2 = _sample_chain(pts, flow_u)
		_draw_soft_dot(h, fp, 4.8, Color(C_GUIDE_OUTLINE, 0.48))
		_draw_soft_dot(h, fp, 3.0, C_GUIDE_WHITE)

	_draw_filled_arrow(h, arrow_tip, arrow_dir, arrow_sz, arrow_col)


# --- 3) slide：贴准可操作把手/中心 + 疏朗不挤压直线导轨 + 轻盈柔光停靠灯标 + 真起止推拉小手 + 布局缓存 ---
func _paint_slide(h, g, st, targets: Array, t: float, motion: bool, demo_boost: bool, strong_hint: bool) -> void:
	if targets.is_empty():
		return
	var item: Dictionary = targets[0]
	var prog: float = clampf(float(item.get("progress", 0.0)), 0.0, 1.0)
	var threshold: float = clampf(float(item.get("threshold", 0.55)), 0.25, 0.95)
	var is_dragging: bool = bool(st.slide_dragging)
	var near_end: bool = is_dragging and prog >= threshold * 0.88
	var hand_safe: Rect2 = _hand_safe_rect(g)

	var layout: Dictionary = _slide_get_or_build_layout(g, st, item, hand_safe)
	var cur_a: Vector2 = layout["cur_a"]
	var origin_a: Vector2 = layout["origin_a"]
	var end_a: Vector2 = layout["end_a"]
	var dir: Vector2 = layout["dir"]
	var perp: Vector2 = layout["perp"]
	var rem_len: float = float(layout["rem_len"])
	var grip_r: float = float(layout["grip_r"])
	var end_r: float = float(layout["end_r"])
	var has_handle: bool = bool(layout["has_handle"])
	var track_start: Vector2 = layout["track_start"]
	var track_end: Vector2 = layout["track_end"]
	var usable_len: float = float(layout["usable_len"])
	var arrow_sz: float = float(layout["arrow_sz"])
	var ring_col: Color = layout["ring_col"]
	var chev_pts: Array = layout["chev_pts"]

	# 1. 已推拉进度轨（仅绘于当前抓握点后方外缘之外，绝不切穿物体本体）
	var done_len: float = origin_a.distance_to(cur_a)
	if done_len > grip_r + 10.0:
		var done_end: Vector2 = cur_a - dir * (grip_r + 5.0)
		_draw_line(h, [origin_a, done_end], Color(C_GUIDE_OUTLINE, 0.70), 9.4, true)
		_draw_line(h, [origin_a, done_end], Color(C_GUIDE_WHITE, 0.92), 6.2, true)
		_draw_line(h, [origin_a, done_end], C_MINT, 3.4, true)

	# 2. 前导疏朗方向导轨（统一暖金三层描边与暖金箭头，短距不挤压、长距不堆叠）
	if usable_len > 10.0:
		_draw_line(h, [track_start, track_end], Color(C_GUIDE_GOLD, 0.14), 14.0, true)
		_draw_line(h, [track_start, track_end], Color(C_GUIDE_OUTLINE, 0.88), 10.6, true)
		_draw_line(h, [track_start, track_end], Color(C_GUIDE_WHITE, 0.96), 7.2, true)
		_draw_line(h, [track_start, track_end], Color(C_GUIDE_GOLD, 0.98), 4.4, true)

		# 起点出口清晰暖金锚豆，移动时仍一眼标明推拉起点
		_draw_soft_dot(h, track_start, 6.2, C_GUIDE_OUTLINE)
		_draw_soft_dot(h, track_start, 4.4, C_GUIDE_WHITE)
		_draw_soft_dot(h, track_start, 2.8, C_GUIDE_GOLD)

		for k in range(chev_pts.size()):
			var ap: Vector2 = chev_pts[k]
			var wave: float = (sin(t * 4.6 - float(k) * 1.0) * 0.5 + 0.5) if motion else 0.84
			var ac: Color = C_GUIDE_GOLD.lerp(C_GUIDE_WHITE, 0.12 * wave)
			_draw_dir_chevron(h, ap, dir, 8.2, ac, 3.4)

		if motion and usable_len >= 36.0:
			var flow_u: float = fmod(t * 0.80, 1.0)
			var fp: Vector2 = track_start.lerp(track_end, flow_u)
			_draw_soft_dot(h, fp, 4.8, Color(C_GUIDE_OUTLINE, 0.48))
			_draw_soft_dot(h, fp, 3.0, C_GUIDE_WHITE)

		_draw_filled_arrow(h, track_end + dir * 2.0, dir, maxf(10.0, arrow_sz), C_GUIDE_GOLD)
	elif rem_len > 20.0:
		var mid_short: Vector2 = cur_a.lerp(end_a, 0.56)
		_draw_filled_arrow(h, mid_short, dir, 9.6, C_GUIDE_GOLD)

	# 3. 终点圆润柔光停靠虚位（轻柔不抢起点风头，起止主次一眼分明）
	var end_col: Color = C_MINT if near_end else C_GUIDE_GOLD
	_slide_draw_end_beacon(h, end_a, end_r, end_col, near_end, t, motion)

	# 拖动中保持引导开关语义：隐藏起点静止抓握环与示范小手
	if is_dragging:
		return

	# 统一循环节拍：起始停留足够，随后保留真起止推拉全过程，禁动效稳停起点
	var cyc_s: Vector4 = _guide_motion_cycle(t, motion, demo_boost, 0.42, 0.48)
	var gu: float = cyc_s.x
	var press_s: float = cyc_s.y
	var alpha_h: float = (0.96 if demo_boost else 0.90) * cyc_s.z
	var start_pulse: float = cyc_s.w

	# 4. 起点醒目抓握光环（贴准把手/可操作中心，小手滑开后起点依然明确）
	_slide_draw_grip_ring(h, cur_a, grip_r, perp, ring_col, has_handle, t, motion, strong_hint, start_pulse)

	# 5. 真起点到真终点的推拉示范小手
	var hand_start: Vector2 = layout["hand_start"]
	var hand_end: Vector2 = layout["hand_end"]
	var hand_tilt: float = float(layout["hand_tilt"])
	var hand_flip: bool = bool(layout["hand_flip"])

	var tip_s: Vector2 = _clamp_hand_tip(hand_start.lerp(hand_end, gu), g)
	if motion and gu > 0.08 and gu < 0.94 and rem_len >= 34.0:
		for k in range(1, 3):
			var tu: float = maxf(0.0, gu - float(k) * 0.08)
			var tp: Vector2 = hand_start.lerp(hand_end, tu)
			if tp.distance_to(tip_s) < 8.0:
				continue
			var ta: float = (1.0 - float(k) * 0.30) * alpha_h
			_draw_soft_dot(h, tp, 4.6 - float(k) * 0.8, Color(C_GUIDE_OUTLINE, 0.38 * ta))
			_draw_soft_dot(h, tp, 3.0 - float(k) * 0.6, Color(C_GUIDE_WHITE, 0.88 * ta))
		if demo_boost:
			_draw_sparkle(h, tip_s - dir * 12.0, 7.6, C_GUIDE_WHITE)
	_draw_guide_hand(h, tip_s, "pinch", press_s, hand_tilt, alpha_h, hand_flip)


# --- slide 独立作用域私有辅助（绝不修改公用函数，含 O(1) 布局缓存） ---

func _slide_stage_scale(st) -> float:
	if st == null or st.scene == null:
		return 1.0
	var sc_raw: Variant = st.scene.get("_stage_scale")
	if sc_raw != null:
		return clampf(float(sc_raw), 0.5, 1.5)
	return 1.0


func _slide_node_chain_rz_scale(nodes_d: Dictionary, nid: String, stage_sc: float) -> Vector3:
	var rz_deg: float = 0.0
	var sx: float = stage_sc
	var sy: float = stage_sc
	var cur: String = nid
	var guard: int = 0
	while cur != "" and nodes_d.has(cur) and guard < 8:
		guard += 1
		var rec: Dictionary = nodes_d[cur]
		var rot_v: Vector3 = rec.get("rot_deg", Vector3.ZERO)
		var sc_v: Vector3 = rec.get("scale", Vector3.ONE)
		rz_deg += rot_v.z
		sx *= absf(sc_v.x)
		sy *= absf(sc_v.y)
		cur = str(rec.get("parent", ""))
	return Vector3(deg_to_rad(rz_deg), sx, sy)


func _slide_resolve_grip_anchor(st, nid: String, cur_p: Vector2, end_p: Vector2, dir: Vector2, hit_r: float, handle_end_bounds: Rect2) -> Dictionary:
	var fallback_res: Dictionary = {
		"anchor": cur_p,
		"grip_r": 20.0,
		"has_handle": false
	}
	if st == null or st.scene == null or not st.scene.nodes.has(nid):
		return fallback_res

	var nodes_d: Dictionary = st.scene.nodes
	var stage_sc: float = _slide_stage_scale(st)
	var root_wp: Vector3 = st.scene.node_world_design_pos(nid)
	var min_x: float = 1e9
	var min_y: float = 1e9
	var max_x: float = -1e9
	var max_y: float = -1e9
	var found_body: bool = false
	var part_list: Array = []

	var stack: Array[String] = [nid]
	var guard: int = 0
	while not stack.is_empty() and guard < 16:
		guard += 1
		var cid: String = str(stack.pop_back())
		if not nodes_d.has(cid):
			continue
		var crec: Dictionary = nodes_d[cid]
		if not bool(st.scene.is_node_visible(cid)):
			continue
		var cshape: String = str(crec.get("shape", ""))
		var cmat: String = str(crec.get("mat", ""))
		var is_fx: bool = cmat == "slot" or bool(crec.get("is_beam", false)) or bool(crec.get("is_halo_orb", false)) or bool(crec.get("is_light_pool", false))
		var kids_raw: Variant = crec.get("children", [])
		var kids: Array = kids_raw if kids_raw is Array else []

		if cshape != "group" and not is_fx:
			var cp: Vector2 = st.scene.node_screen_pos(cid)
			if cid == nid or cp.distance_to(cur_p) <= 125.0:
				var rz_sc: Vector3 = _slide_node_chain_rz_scale(nodes_d, cid, stage_sc)
				var raw_ext: Vector2 = _raw_shape_half_extents(crec)
				var hx: float = raw_ext.x * rz_sc.y
				var hy: float = raw_ext.y * rz_sc.z
				var c_cos: float = absf(cos(rz_sc.x))
				var c_sin: float = absf(sin(rz_sc.x))
				var rx: float = clampf(c_cos * hx + c_sin * hy, 5.0, 88.0)
				var ry: float = clampf(c_sin * hx + c_cos * hy, 5.0, 88.0)
				min_x = minf(min_x, cp.x - rx)
				min_y = minf(min_y, cp.y - ry)
				max_x = maxf(max_x, cp.x + rx)
				max_y = maxf(max_y, cp.y + ry)
				found_body = true
				var cwp: Vector3 = st.scene.node_world_design_pos(cid)
				part_list.append({
					"id": cid,
					"pos": cp,
					"rx": rx,
					"ry": ry,
					"shape": cshape,
					"mat": cmat,
					"z": cwp.z
				})

		for k_raw in kids:
			stack.append(str(k_raw))

	if not found_body:
		return fallback_res

	var body_w: float = maxf(12.0, max_x - min_x)
	var body_h: float = maxf(12.0, max_y - min_y)
	var body_max: float = maxf(body_w, body_h)
	var body_min: float = minf(body_w, body_h)
	var max_handle_dist: float = minf(hit_r * 0.72, 62.0)

	# 优先定位当前可操作的局部把手/拉环/木球（如窗扇拉手、水闸圆环、被沿小爱心），且严保位于真实触控热区及安全行程内
	var best_h_score: float = 21.9
	var best_h_pos: Vector2 = cur_p
	var best_h_r: float = 18.0
	var has_handle: bool = false
	var kw_list: Array[String] = [
		"handle", "knob", "grip", "pull", "latch", "ring", "ball",
		"heart", "star", "tab", "lock", "hook", "btn", "button", "clasp", "pin"
	]

	for p_raw in part_list:
		var pd: Dictionary = p_raw
		var pid_s: String = str(pd["id"])
		if pid_s == nid and part_list.size() > 1:
			continue
		var pp: Vector2 = pd["pos"]
		var d_cur: float = pp.distance_to(cur_p)
		if d_cur > max_handle_dist:
			continue
		var prx: float = float(pd["rx"])
		var pry: float = float(pd["ry"])
		var pmax: float = maxf(prx, pry)
		if pmax < 4.5 or pmax > 25.0:
			continue
		if part_list.size() > 1 and pmax > body_max * 0.38:
			continue

		var low_id: String = pid_s.to_lower()
		var hit_kw: bool = false
		for kw in kw_list:
			if low_id.find(kw) >= 0:
				hit_kw = true
				break
		var pshape: String = str(pd["shape"])
		var pmat: String = str(pd["mat"])
		# 较远边缘把手需同时确认平移终点在安全区内且具明确实体把手特征，避免截断推拉行程或误吸装饰点
		if d_cur > 42.0:
			var cand_end: Vector2 = end_p + (pp - cur_p)
			if not handle_end_bounds.has_point(cand_end):
				continue
			var strong_part: bool = (
				hit_kw
				or (pshape in ["torus", "heart", "star"])
				or ((pshape in ["oval", "cyl"]) and (pmat in ["wood", "gold", "glow"]) and float(pd["z"]) > root_wp.z + 1.5)
			)
			if not strong_part:
				continue

		var score: float = 0.0
		if hit_kw:
			score += 36.0
		if pshape in ["torus", "heart", "star"]:
			score += 24.0
		elif pshape in ["oval", "cyl"] and pmax <= 18.0:
			score += 14.0
		if pmat in ["gold", "glow"]:
			score += 16.0
		if float(pd["z"]) > root_wp.z + 1.5:
			score += 18.0
		if part_list.size() == 1 and pmax <= 18.0:
			score += 12.0
		score -= d_cur * 0.12
		if (pp - cur_p).dot(dir) > 2.0:
			score += 4.0

		if score > best_h_score:
			best_h_score = score
			best_h_pos = pp
			best_h_r = clampf(pmax + 5.0, 16.0, 22.0)
			has_handle = true

	if has_handle:
		return {
			"anchor": best_h_pos,
			"grip_r": roundf(best_h_r * 0.5) * 2.0,
			"has_handle": true
		}

	# 无明确局部把手（如整扇木门、整块滑板、角色主体）：紧凑贴合可推拉核心，不画巨环吞盖本体
	var raw_c: Vector2 = Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
	var off: Vector2 = raw_c - cur_p
	var max_body_shift: float = minf(hit_r * 0.26, 20.0)
	if off.length() > max_body_shift:
		off = off.normalized() * max_body_shift
	var body_half_max: float = body_max * 0.5
	var body_half_min: float = body_min * 0.5
	var grip_raw: float = clampf(body_half_max + 4.0, 16.0, 24.0) if body_half_max <= 22.0 else clampf(body_half_min * 0.48, 18.0, 24.0)
	return {
		"anchor": cur_p + off,
		"grip_r": roundf(grip_raw * 0.5) * 2.0,
		"has_handle": false
	}


func _slide_get_or_build_layout(g, st, item: Dictionary, hand_safe: Rect2) -> Dictionary:
	var nid: String = str(item.get("id", ""))
	var cur_p: Vector2 = item["pos"]
	var end_p: Vector2 = item["to"]
	var origin_p: Vector2 = st.slide_origin_screen
	var key: String = "%s|%d|%d|%s|%d,%d|%d,%d|%d,%d|%d,%d,%d,%d|%d,%d,%d" % [
		str(st.get_instance_id()) if st != null else "0",
		int(st.group_id) if st != null else -1,
		int(st.step_idx) if st != null else -1,
		nid,
		int(roundf(cur_p.x)), int(roundf(cur_p.y)),
		int(roundf(origin_p.x)), int(roundf(origin_p.y)),
		int(roundf(end_p.x)), int(roundf(end_p.y)),
		int(roundf(hand_safe.position.x)), int(roundf(hand_safe.position.y)),
		int(roundf(hand_safe.size.x)), int(roundf(hand_safe.size.y)),
		int(roundf(float(g.layout.toolbar_y))),
		int(roundf(float(g.layout.left_edge))),
		int(roundf(float(g.layout.right_edge)))
	]
	if str(_slide_guide_cache.get("key", "")) != key:
		_slide_guide_cache = _slide_build_layout(g, st, item, hand_safe, key)
	return _slide_guide_cache


func _slide_build_layout(g, st, item: Dictionary, hand_safe: Rect2, cache_key: String) -> Dictionary:
	var nid: String = str(item.get("id", ""))
	var cur_p: Vector2 = item["pos"]
	var end_p: Vector2 = item["to"]
	var origin_p: Vector2 = st.slide_origin_screen
	var hit_r: float = clampf(float(item.get("hit_r", 84.0)), 52.0, 140.0)
	var span_raw: Vector2 = end_p - origin_p
	var dir: Vector2 = span_raw.normalized() if span_raw.length() > 1.0 else Vector2.RIGHT
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	var prop_col: Color = _sample_prop_color(st, nid)
	var ring_col: Color = _guide_main_color(prop_col)
	var arrow_col: Color = C_GUIDE_GOLD

	var sf: Rect2 = g.layout.safe
	var end_min_x: float = maxf(218.0, sf.position.x + 22.0)
	var end_max_x: float = minf(1062.0, sf.end.x - 22.0)
	if end_max_x < end_min_x:
		end_min_x = sf.position.x + 16.0
		end_max_x = sf.end.x - 16.0
	var end_min_y: float = maxf(118.0, _step_top_bar_y(g) + 54.0)
	var end_max_y: float = minf(564.0, _bottom_bar_top_y(g) - 12.0)
	if end_max_y < end_min_y:
		end_max_y = end_min_y
	var handle_end_bounds: Rect2 = Rect2(
		end_min_x + 6.0,
		end_min_y + 4.0,
		maxf(1.0, (end_max_x - end_min_x) - 12.0),
		maxf(1.0, (end_max_y - end_min_y) - 8.0)
	)

	var grip_info: Dictionary = _slide_resolve_grip_anchor(st, nid, cur_p, end_p, dir, hit_r, handle_end_bounds)
	var cur_a: Vector2 = grip_info["anchor"]
	var grip_r: float = float(grip_info["grip_r"])
	var has_handle: bool = bool(grip_info["has_handle"])
	var anchor_off: Vector2 = cur_a - cur_p
	var origin_a: Vector2 = origin_p + anchor_off
	# 终点停靠柔光灯标保持精巧，先按安全区与顶栏角钮局部退让，再严格回拉至真实判定热区内
	var end_r: float = roundf(clampf(grip_r * 0.66, 12.0, 14.0) * 0.5) * 2.0
	var end_a: Vector2 = end_p + anchor_off
	end_a = Vector2(clampf(end_a.x, end_min_x, end_max_x), clampf(end_a.y, end_min_y, end_max_y))
	end_a = _push_out_top_toolbar_corners(end_a, g, end_r + 4.0, 4.0, end_r + 4.0, end_min_x, end_max_x, end_min_y, end_max_y)
	var max_end_off: float = maxf(0.0, minf(hit_r - end_r - 8.0, hit_r * 0.72 - 6.0))
	var end_off: Vector2 = end_a - end_p
	if end_off.length() > max_end_off:
		end_a = end_p + end_off.normalized() * max_end_off

	var rem_vec: Vector2 = end_a - cur_a
	var rem_len: float = rem_vec.length()
	if rem_len > 1.0:
		dir = rem_vec / rem_len
		perp = Vector2(-dir.y, dir.x)

	# 短距离时柔和再收一档，确保轨道与箭头始终疏朗清晰
	if rem_len > 28.0 and (grip_r + end_r + 22.0) > (rem_len - 24.0):
		var sk: float = clampf((rem_len - 24.0) / maxf(1.0, grip_r + end_r + 22.0), 0.72, 1.0)
		grip_r = maxf(14.0, roundf((grip_r * sk) * 0.5) * 2.0)
		end_r = maxf(10.0, roundf((end_r * sk) * 0.5) * 2.0)

	var arrow_sz: float = clampf(rem_len * 0.095, 8.6, 10.6)
	var track_start: Vector2 = cur_a + dir * (grip_r + 4.5)
	var track_end: Vector2 = end_a - dir * (end_r + arrow_sz * 1.15 + 5.0)
	var usable_len: float = (track_end - track_start).dot(dir)

	# 长短距疏朗节奏小箭：短距 0 枚（避免和主箭头挤碰）、中距 1 枚、长距 2 枚
	var chev_pts: Array[Vector2] = []
	if usable_len >= 162.0:
		chev_pts.append(track_start.lerp(track_end, 0.32))
		chev_pts.append(track_start.lerp(track_end, 0.64))
	elif usable_len >= 86.0:
		chev_pts.append(track_start.lerp(track_end, 0.48))

	# 真起点到真终点贴身小手姿态（水平贴抓握环下缘，垂直贴拉手侧下缘，不飘远、不倒立）
	var horiz: bool = absf(dir.x) >= absf(dir.y)
	var hand_off: Vector2 = Vector2.ZERO
	var hand_tilt: float = -0.24
	var hand_flip: bool = false
	if horiz:
		var going_right: bool = dir.x >= 0.0
		var dy_pref: float = clampf(grip_r * 0.38, 6.0, 9.0)
		hand_off = Vector2(0.0, dy_pref)
		hand_tilt = -0.24 if going_right else 0.24
		hand_flip = not going_right
		# 若极近底部口令条导致掌心压底栏，轻微收窄下偏而不翻转倒立
		var low_y: float = maxf(cur_a.y, end_a.y) + dy_pref + 48.0
		if low_y > hand_safe.end.y:
			hand_off = Vector2(0.0, maxf(-2.0, dy_pref - (low_y - hand_safe.end.y)))
	else:
		var dx_side: float = clampf(grip_r * 0.48, 8.0, 11.0)
		var right_ok: bool = maxf(cur_a.x, end_a.x) + dx_side + 36.0 <= hand_safe.end.x
		var left_ok: bool = minf(cur_a.x, end_a.x) - dx_side - 36.0 >= hand_safe.position.x
		var use_right: bool = right_ok or (not left_ok)
		hand_off = Vector2(dx_side if use_right else -dx_side, 4.0)
		hand_tilt = -0.28 if use_right else 0.28
		hand_flip = not use_right

	var hand_start: Vector2 = cur_a + hand_off
	var hand_end: Vector2 = end_a + hand_off

	return {
		"key": cache_key,
		"cur_a": cur_a,
		"origin_a": origin_a,
		"end_a": end_a,
		"dir": dir,
		"perp": perp,
		"rem_len": rem_len,
		"grip_r": grip_r,
		"end_r": end_r,
		"has_handle": has_handle,
		"track_start": track_start,
		"track_end": track_end,
		"usable_len": usable_len,
		"arrow_sz": arrow_sz,
		"ring_col": ring_col,
		"arrow_col": arrow_col,
		"chev_pts": chev_pts,
		"hand_start": hand_start,
		"hand_end": hand_end,
		"hand_tilt": hand_tilt,
		"hand_flip": hand_flip
	}


func _slide_draw_grip_ring(h, center_p: Vector2, radius: float, perp: Vector2, col: Color, has_handle: bool, phase: float, motion: bool, strong: bool, start_pulse: float = 0.0) -> void:
	var pulse: float = (sin(phase * 3.6) * 0.5 + 0.5) if motion else 0.80
	var r: float = radius + (2.2 * pulse if motion else 1.0)
	var a: float = 0.94 + 0.06 * pulse if strong else 0.90 + 0.10 * pulse

	if motion:
		var rip_u: float = fmod(phase * 0.64, 1.0)
		var rip_r: float = radius + 3.5 + 12.5 * rip_u
		var rip_a: float = (1.0 - rip_u) * (0.70 if (strong or start_pulse > 0.30) else 0.48)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 28, Color(C_GUIDE_OUTLINE, 0.42 * rip_a), 4.4, true)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 28, Color(col, rip_a), 2.6, true)
	else:
		# 无动画态保留柔和暖金外环，确保起手环明显醒目于终点虚位
		var halo_r: float = r + 4.8
		h.draw_arc(center_p, halo_r, 0.0, TAU, 28, Color(C_GUIDE_OUTLINE, 0.42), 4.4, true)
		h.draw_arc(center_p, halo_r, 0.0, TAU, 28, Color(col, 0.78), 2.4, true)

	_draw_cached_ring(h, center_p, r, radius, 9.2, 6.0, 3.2, 0.90, 0.98, col, a, 0, 0.0, 0.0)

	# 无独立实体把手时，轻点暖金通透握点强化“按住推拉”认知；已有把手保持中心全透
	if not has_handle:
		_draw_soft_dot(h, center_p, 6.4, Color(col, 0.24))
		_draw_soft_dot(h, center_p, 4.0, Color(C_GUIDE_OUTLINE, 0.76))
		_draw_soft_dot(h, center_p, 2.5, C_GUIDE_WHITE)

	# 两侧外置圆润小微珠耳（呼应实体玩具质感）
	var side_signs: Array[float] = [-1.0, 1.0]
	for sd in side_signs:
		var gp: Vector2 = center_p + perp * (r + 4.0) * sd
		_draw_soft_dot(h, gp, 3.8, Color(C_GUIDE_OUTLINE, 0.84))
		_draw_soft_dot(h, gp, 2.3, C_GUIDE_WHITE)

	if strong or start_pulse > 0.35:
		_draw_sparkle(h, center_p + Vector2(r * 0.72, -r * 0.72), 7.8 + (1.8 * pulse if motion else 0.0), C_GUIDE_WHITE)


func _slide_draw_end_beacon(h, center_p: Vector2, rad: float, col: Color, near_end: bool, t: float, motion: bool) -> void:
	# 柔和虚线落点（不画重黑心点），与实线起手抓握环形成清晰主次
	_draw_soft_dot(h, center_p, maxf(5.0, rad - 0.5), Color(C_GUIDE_WHITE, 0.22 if near_end else 0.12))
	_draw_soft_dot(h, center_p, maxf(4.0, rad - 2.2), Color(col, 0.26 if near_end else 0.14))
	_draw_secondary_dashed_circle(h, center_p, rad, col, 0.92 if near_end else 0.80)
	if near_end:
		var pulse: float = (sin(t * 5.2) * 0.5 + 0.5) if motion else 0.78
		h.draw_arc(center_p, rad + 3.2 + 1.6 * pulse, 0.0, TAU, 22, Color(col, 0.56), 2.8, true)
		_draw_sparkle(h, center_p + Vector2(rad * 0.76, -rad * 0.76), 9.0, C_GUIDE_WHITE)


# --- tap / drag / slide 专用轻量视觉包围盒、细长轮廓与防撞辅助 ---

# 默认 stage_sc = 1.0 仅累乘节点层级缩放；传入舞台缩放时再一并叠加，避免调用方重复相乘
func _node_accum_scale_2d(nodes_d: Dictionary, nid: String, stage_sc: float = 1.0) -> Vector2:
	var sx: float = stage_sc
	var sy: float = stage_sc
	var cur: String = nid
	var guard: int = 0
	while cur != "" and nodes_d.has(cur) and guard < 6:
		guard += 1
		var rec: Dictionary = nodes_d[cur]
		var sc: Vector3 = rec.get("scale", Vector3.ONE)
		sx *= absf(sc.x)
		sy *= absf(sc.y)
		cur = str(rec.get("parent", ""))
	return Vector2(sx, sy)


func _measure_target_visual_rect(st, nid: String, fallback_pos: Vector2) -> Rect2:
	if st == null or st.scene == null or not st.scene.nodes.has(nid):
		return Rect2(fallback_pos - Vector2(26.0, 26.0), Vector2(52.0, 52.0))
	var nodes_d: Dictionary = st.scene.nodes
	var stage_sc: float = _guide_stage_scale(st)
	var min_x: float = 1e9
	var min_y: float = 1e9
	var max_x: float = -1e9
	var max_y: float = -1e9
	var found: bool = false

	var stack: Array[String] = [nid]
	var guard: int = 0
	while not stack.is_empty() and guard < 16:
		guard += 1
		var cid: String = str(stack.pop_back())
		if not nodes_d.has(cid):
			continue
		var crec: Dictionary = nodes_d[cid]
		if not bool(st.scene.is_node_visible(cid)):
			continue
		var cshape: String = str(crec.get("shape", ""))
		var cmat: String = str(crec.get("mat", ""))
		var is_fx: bool = cmat == "slot" or bool(crec.get("is_beam", false)) or bool(crec.get("is_halo_orb", false)) or bool(crec.get("is_light_pool", false))
		var kids_raw: Variant = crec.get("children", [])
		var kids: Array = kids_raw if kids_raw is Array else []

		if cshape != "group" and not is_fx:
			var cp: Vector2 = st.scene.node_screen_pos(cid)
			if cid == nid or cp.distance_to(fallback_pos) <= 130.0:
				var sc2: Vector2 = _node_accum_scale_2d(nodes_d, cid, stage_sc)
				var raw_ext: Vector2 = Vector2(float(crec.get("bound_rx", 24.0)), float(crec.get("bound_ry", 24.0)))
				if not kids.is_empty():
					raw_ext = _raw_shape_half_extents(crec)
					var rot_v: Vector3 = crec.get("rot_deg", Vector3.ZERO)
					var rz_mod: float = absf(fmod(rot_v.z, 180.0))
					if rz_mod > 45.0 and rz_mod < 135.0:
						raw_ext = Vector2(raw_ext.y, raw_ext.x)
				var rx: float = clampf(raw_ext.x * sc2.x, 6.0, 92.0)
				var ry: float = clampf(raw_ext.y * sc2.y, 6.0, 92.0)
				min_x = minf(min_x, cp.x - rx)
				min_y = minf(min_y, cp.y - ry)
				max_x = maxf(max_x, cp.x + rx)
				max_y = maxf(max_y, cp.y + ry)
				found = true

		for k_raw in kids:
			stack.append(str(k_raw))

	# 小型嵌件若依附于紧贴自身的小尺寸实体宿主（如罩壳/灯框），合并宿主外观框
	var root_rec: Dictionary = nodes_d[nid]
	var pid: String = str(root_rec.get("parent", ""))
	if pid != "" and nodes_d.has(pid) and bool(st.scene.is_node_visible(pid)):
		var prec: Dictionary = nodes_d[pid]
		var pshape: String = str(prec.get("shape", ""))
		var pmat: String = str(prec.get("mat", ""))
		if pshape != "group" and pmat != "slot" and not bool(prec.get("is_beam", false)):
			var pp: Vector2 = st.scene.node_screen_pos(pid)
			var psc: Vector2 = _node_accum_scale_2d(nodes_d, pid, stage_sc)
			var pext: Vector2 = _raw_shape_half_extents(prec)
			var prx: float = pext.x * psc.x
			var pry: float = pext.y * psc.y
			if prx <= 88.0 and pry <= 88.0 and pp.distance_to(fallback_pos) <= 22.0:
				min_x = minf(min_x, pp.x - prx)
				min_y = minf(min_y, pp.y - pry)
				max_x = maxf(max_x, pp.x + prx)
				max_y = maxf(max_y, pp.y + pry)
				found = true

	if not found:
		var fb_ext: Vector2 = _measure_prop_extents(st, nid)
		var fhx: float = clampf(fb_ext.x, 12.0, 82.0)
		var fhy: float = clampf(fb_ext.y, 12.0, 82.0)
		return Rect2(fallback_pos - Vector2(fhx, fhy), Vector2(fhx * 2.0, fhy * 2.0))

	var cx: float = clampf((min_x + max_x) * 0.5, fallback_pos.x - 52.0, fallback_pos.x + 52.0)
	var cy: float = clampf((min_y + max_y) * 0.5, fallback_pos.y - 52.0, fallback_pos.y + 52.0)
	var hw: float = clampf((max_x - min_x) * 0.5, 10.0, 92.0)
	var hh: float = clampf((max_y - min_y) * 0.5, 10.0, 92.0)
	return Rect2(cx - hw, cy - hh, hw * 2.0, hh * 2.0)


func _is_elongated_rect(r: Rect2) -> bool:
	var hx: float = r.size.x * 0.5
	var hy: float = r.size.y * 0.5
	var long_s: float = maxf(hx, hy)
	var short_s: float = maxf(1.0, minf(hx, hy))
	return long_s >= 20.0 and short_s <= 36.0 and (long_s / short_s) >= 1.50


func _rect_dir_edge_dist(half_size: Vector2, dir: Vector2, pad: float) -> float:
	var d: Vector2 = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var ax: float = absf(d.x)
	var ay: float = absf(d.y)
	var tx: float = (half_size.x / ax) if ax > 0.02 else 1e9
	var ty: float = (half_size.y / ay) if ay > 0.02 else 1e9
	return minf(tx, ty) + pad


func _draw_tap_fitted_ring(h, center_p: Vector2, radius: float, main_col: Color, phase: float, motion: bool, boost: bool, compact: bool) -> void:
	var pulse: float = (sin(phase * 3.8) * 0.5 + 0.5) if motion else 0.78
	var r: float = radius + ((3.2 if compact else 4.0) * pulse if motion else 1.2)
	if motion:
		var rip_u: float = fmod(phase * 0.68, 1.0)
		var rip_r: float = radius + 5.0 + (14.0 if compact else 17.0) * rip_u
		var rip_a: float = (1.0 - rip_u) * (0.68 if boost else 0.46)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 32, Color(C_GUIDE_OUTLINE, 0.46 * rip_a), 4.6, true)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 32, Color(main_col, rip_a), 2.6, true)
	else:
		# 禁动效态亦保留清晰暖金外光环，与其余尚可点次级虚环拉开层级
		var halo_r: float = r + (4.5 if compact else 5.2)
		h.draw_arc(center_p, halo_r, 0.0, TAU, 32, Color(C_GUIDE_OUTLINE, 0.40), 4.4, true)
		h.draw_arc(center_p, halo_r, 0.0, TAU, 32, Color(main_col, 0.76), 2.4, true)

	# 复用静态几何圆环贴图缓存，小件用更轻盈环宽避免厚重压迫
	if compact:
		_draw_cached_ring(h, center_p, r, radius + 1.2, 8.2, 5.2, 2.8, 0.88, 0.98, main_col, 1.0, 0, 0.0, 0.0)
	else:
		_draw_cached_ring(h, center_p, r, radius + 2.0, 10.2, 6.6, 3.6, 0.90, 0.98, main_col, 1.0, 0, 0.0, 0.0)

	# 外置轻柔四角小短刻（完全向外延伸，不向内侵占道具本体）
	var tick_in: float = r + (3.2 if compact else 4.0)
	var tick_out: float = r + (7.8 if compact else 9.6)
	for k in range(4):
		var ang: float = PI * 0.25 + float(k) * PI * 0.5
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var p_in: Vector2 = center_p + dir * tick_in
		var p_out: Vector2 = center_p + dir * tick_out
		_draw_line(h, [p_in, p_out], Color(C_GUIDE_OUTLINE, 0.86), 5.4 if compact else 6.0, true)
		_draw_line(h, [p_in, p_out], C_GUIDE_WHITE, 2.6 if compact else 2.8, true)


func _draw_guide_rrect_breath(h, rect: Rect2, col: Color, phase: float, motion: bool, strong: bool, show_ripple: bool) -> void:
	var pulse: float = (sin(phase * 3.8) * 0.5 + 0.5) if motion else 0.78
	var grow_v: float = (2.8 * pulse) if motion else 1.0
	var r_now: Rect2 = rect.grow(grow_v)
	var rad: float = clampf(minf(r_now.size.x, r_now.size.y) * 0.44, 8.0, 22.0)

	if show_ripple and motion:
		var rip_u: float = fmod(phase * 0.68, 1.0)
		var rip_r: Rect2 = rect.grow(4.0 + 13.0 * rip_u)
		var rip_rad: float = clampf(minf(rip_r.size.x, rip_r.size.y) * 0.44, 8.0, 26.0)
		var rip_a: float = (1.0 - rip_u) * (0.68 if strong else 0.46)
		_draw_rrect_stroke(h, rip_r, rip_rad, Color(C_GUIDE_OUTLINE, 0.45 * rip_a), 4.6)
		_draw_rrect_stroke(h, rip_r, rip_rad, Color(col, rip_a), 2.4)
	elif show_ripple:
		# 禁动效态亦保留清晰暖金外框晕，确保起点/主目标醒目突出
		var halo_rect: Rect2 = r_now.grow(4.5)
		var halo_rad: float = clampf(minf(halo_rect.size.x, halo_rect.size.y) * 0.44, 8.0, 26.0)
		_draw_rrect_stroke(h, halo_rect, halo_rad, Color(C_GUIDE_OUTLINE, 0.40), 4.4)
		_draw_rrect_stroke(h, halo_rect, halo_rad, Color(col, 0.76), 2.2)

	var a_core: float = 0.92 + 0.08 * pulse if strong else 0.86 + 0.14 * pulse
	_draw_rrect_stroke(h, r_now, rad, Color(C_GUIDE_OUTLINE, 0.88), 9.2)
	_draw_rrect_stroke(h, r_now, rad, Color(C_GUIDE_WHITE, 0.98), 5.8)
	_draw_rrect_stroke(h, r_now, rad, Color(col.r, col.g, col.b, col.a * a_core), 3.2)

	if strong:
		_draw_sparkle(h, Vector2(r_now.end.x + 2.0, r_now.position.y - 2.0), 8.2 + (2.0 * pulse if motion else 0.0), C_GUIDE_WHITE)


func _draw_double_dashed_rrect(h, rect: Rect2, col: Color, width: float) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var rad: float = clampf(minf(rect.size.x, rect.size.y) * 0.44, 7.0, 22.0)
	var poly: PackedVector2Array = _safe_rrect_pts(rect, rad)
	var vn: int = poly.size()
	if vn < 3:
		return

	# 预计算闭合周长与均匀虚线段
	var cum_len: Array[float] = [0.0]
	var perim: float = 0.0
	for i in range(vn):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % vn]
		perim += a.distance_to(b)
		cum_len.append(perim)
	if perim < 16.0:
		return

	var seg_n: int = clampi(int(roundf(perim / 20.0)), 8, 18)
	var period: float = perim / float(seg_n)
	var dash_len: float = period * 0.54
	var dashes: Array = []

	for s in range(seg_n):
		var d0: float = float(s) * period
		var d1: float = minf(perim, d0 + dash_len)
		var seg_pts: Array = []
		seg_pts.append(_sample_closed_poly(poly, cum_len, d0))
		for vi in range(1, vn):
			var vdist: float = cum_len[vi]
			if vdist > d0 + 0.5 and vdist < d1 - 0.5:
				seg_pts.append(poly[vi])
		seg_pts.append(_sample_closed_poly(poly, cum_len, d1))
		dashes.append(seg_pts)

	for seg_raw in dashes:
		var seg_o: Array = seg_raw
		_draw_line(h, seg_o, Color(C_GUIDE_OUTLINE, 0.86), width + 4.4, true)
	for seg_raw in dashes:
		var seg_w: Array = seg_raw
		_draw_line(h, seg_w, Color(C_GUIDE_WHITE, 0.96), width + 2.0, true)
	for seg_raw in dashes:
		var seg_c: Array = seg_raw
		_draw_line(h, seg_c, col, width, true)


func _sample_closed_poly(poly: PackedVector2Array, cum_len: Array[float], dist: float) -> Vector2:
	var vn: int = poly.size()
	if vn == 0:
		return Vector2.ZERO
	var total: float = cum_len[vn]
	var d: float = clampf(dist, 0.0, total)
	for i in range(vn):
		var l0: float = cum_len[i]
		var l1: float = cum_len[i + 1]
		if d <= l1 or i == vn - 1:
			var span: float = maxf(0.001, l1 - l0)
			return poly[i].lerp(poly[(i + 1) % vn], clampf((d - l0) / span, 0.0, 1.0))
	return poly[0]


func _draw_rrect_slot_corners(h, rect: Rect2, col: Color) -> void:
	var arm: float = clampf(minf(rect.size.x, rect.size.y) * 0.22, 7.0, 12.0)
	var corners: Array = [
		[Vector2(rect.position.x, rect.position.y + arm), rect.position, Vector2(rect.position.x + arm, rect.position.y)],
		[Vector2(rect.end.x - arm, rect.position.y), Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.position.y + arm)],
		[Vector2(rect.end.x, rect.end.y - arm), rect.end, Vector2(rect.end.x - arm, rect.end.y)],
		[Vector2(rect.position.x + arm, rect.end.y), Vector2(rect.position.x, rect.end.y), Vector2(rect.position.x, rect.end.y - arm)]
	]
	for pts_raw in corners:
		var pts_o: Array = pts_raw
		_draw_line(h, pts_o, Color(C_GUIDE_OUTLINE, 0.86), 6.8, true)
	for pts_raw in corners:
		var pts_w: Array = pts_raw
		_draw_line(h, pts_w, Color(C_GUIDE_WHITE, 0.95), 4.4, true)
	for pts_raw in corners:
		var pts_c: Array = pts_raw
		_draw_line(h, pts_c, col, 2.4, true)


func _draw_soft_slot_pad(h, center_p: Vector2, is_bar: bool, slot_rect: Rect2, slot_r: float, slot_col: Color, near_dst: bool) -> void:
	# 柔和奶油+暖金双层虚位衬托与中心定位小星，拉大与实线起点的虚实辨识度
	if is_bar:
		var inner_r: Rect2 = slot_rect.grow(-2.5)
		var rad: float = clampf(minf(inner_r.size.x, inner_r.size.y) * 0.42, 6.0, 20.0)
		_draw_rrect_fill(h, inner_r, rad, Color(C_GUIDE_WHITE, 0.22 if near_dst else 0.14))
		_draw_rrect_fill(h, inner_r.grow(-2.0), maxf(4.0, rad - 2.0), Color(slot_col, 0.24 if near_dst else 0.13))
	else:
		_draw_soft_dot(h, center_p, maxf(6.0, slot_r - 2.0), Color(C_GUIDE_WHITE, 0.22 if near_dst else 0.14))
		_draw_soft_dot(h, center_p, maxf(5.0, slot_r - 4.0), Color(slot_col, 0.24 if near_dst else 0.13))

	var star_r: float = 8.2 if near_dst else 6.4
	_draw_sparkle(h, center_p, star_r + 1.8, Color(C_GUIDE_OUTLINE, 0.42))
	_draw_sparkle(h, center_p, star_r, C_GUIDE_WHITE if near_dst else Color(C_CREAM_HI, 0.90))


func _collect_drag_obstacles(st, src_nid: String, dst_nid: String, search_rect: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if st == null or st.scene == null or st.scene.nodes.is_empty():
		return out
	var nodes_d: Dictionary = st.scene.nodes
	var skip_ids: Dictionary = {}
	var root_ids: Array[String] = [src_nid, dst_nid]
	for root_id in root_ids:
		if root_id == "" or not nodes_d.has(root_id):
			continue
		var stack: Array[String] = [root_id]
		var g_cnt: int = 0
		while not stack.is_empty() and g_cnt < 16:
			g_cnt += 1
			var cid: String = str(stack.pop_back())
			skip_ids[cid] = true
			if nodes_d.has(cid):
				var kids_raw: Variant = nodes_d[cid].get("children", [])
				if kids_raw is Array:
					for kr in (kids_raw as Array):
						stack.append(str(kr))

	for oid_raw in nodes_d:
		var oid: String = str(oid_raw)
		if skip_ids.has(oid) or not bool(st.scene.is_node_visible(oid)):
			continue
		var orec: Dictionary = nodes_d[oid]
		var oshape: String = str(orec.get("shape", ""))
		var omat: String = str(orec.get("mat", ""))
		if oshape == "group" or omat == "slot" or bool(orec.get("is_beam", false)) or bool(orec.get("is_halo_orb", false)) or bool(orec.get("is_light_pool", false)):
			continue
		var op: Vector2 = st.scene.node_screen_pos(oid)
		if not search_rect.has_point(op):
			continue
		var osc: Vector2 = _node_accum_scale_2d(nodes_d, oid, _guide_stage_scale(st))
		var orx: float = float(orec.get("bound_rx", 16.0)) * osc.x
		var ory: float = float(orec.get("bound_ry", 16.0)) * osc.y
		# 过滤背景大面板与细长结构梁，仅保留可能被弧线/小手压盖的小中型前景道具
		if orx > 72.0 or ory > 72.0 or orx < 6.0 or ory < 6.0:
			continue
		out.append(Rect2(op.x - orx, op.y - ory, orx * 2.0, ory * 2.0))
		if out.size() >= 10:
			break
	return out


func _pick_drag_arch_mid(src_c: Vector2, dst_c: Vector2, min_arch_y: float, max_arch_y: float, obs_rects: Array[Rect2]) -> Vector2:
	var chord: Vector2 = dst_c - src_c
	var dist: float = chord.length()
	var mid_base: Vector2 = (src_c + dst_c) * 0.5
	var dir_c: Vector2 = chord.normalized() if dist > 1.0 else Vector2.RIGHT
	var normal_up: Vector2 = Vector2(dir_c.y, -dir_c.x)
	if normal_up.y > 0.0:
		normal_up = -normal_up
	# 当弦线接近竖直时，统一偏向上外侧保证弧线舒展自然
	if absf(normal_up.y) < 0.25:
		normal_up = Vector2(1.0 if mid_base.x < 640.0 else -1.0, -0.35).normalized()

	var base_lift: float = clampf(dist * 0.34, 52.0, 108.0)
	if dist < 165.0:
		base_lift = clampf(maxf(base_lift, 68.0), 62.0, 96.0)

	var lift_factors: Array[float] = [1.0, 0.62, 0.36, -0.45]
	var best_mid: Vector2 = mid_base + normal_up * base_lift
	var best_score: float = -1e9

	for idx in range(lift_factors.size()):
		var lf: float = lift_factors[idx]
		var cand_mid: Vector2 = mid_base + normal_up * (base_lift * lf)
		var apex_y: float = mid_base.y * 0.5 + cand_mid.y * 0.5
		if apex_y < min_arch_y:
			cand_mid.y += (min_arch_y - apex_y) * 2.0
		elif apex_y > max_arch_y:
			cand_mid.y -= (apex_y - max_arch_y) * 2.0

		var worst_clr: float = 48.0
		for k in range(1, 6):
			var u: float = float(k) / 6.0
			var pt: Vector2 = _quad_bezier(src_c, cand_mid, dst_c, u)
			worst_clr = minf(worst_clr, pt.y - min_arch_y)
			worst_clr = minf(worst_clr, max_arch_y - pt.y)
			for orect in obs_rects:
				worst_clr = minf(worst_clr, _point_rect_clearance(pt, orect) - 10.0)

		var pref: float = 0.0
		if idx == 0:
			pref = 10.0
		elif idx == 1:
			pref = 8.0
		elif idx == 2:
			pref = 4.0
		else:
			pref = -6.0
		var score: float = minf(worst_clr, 26.0) * 3.0 + pref
		if worst_clr < 0.0:
			score += worst_clr * 6.0
		if score > best_score:
			best_score = score
			best_mid = cand_mid

	return best_mid


func _find_bezier_clear_shape_u(
	p0: Vector2, p1: Vector2, p2: Vector2,
	is_bar: bool, center_p: Vector2, rad: float, rect: Rect2, margin: float, from_start: bool
) -> float:
	var steps_n: int = 28
	if from_start:
		for k in range(steps_n + 1):
			var u: float = float(k) / float(steps_n)
			var pt: Vector2 = _quad_bezier(p0, p1, p2, u)
			var clr: float = _point_rect_clearance(pt, rect) if is_bar else (pt.distance_to(center_p) - rad)
			if clr >= margin:
				return clampf(u, 0.06, 0.48)
		return 0.34
	for k in range(steps_n, -1, -1):
		var u: float = float(k) / float(steps_n)
		var pt: Vector2 = _quad_bezier(p0, p1, p2, u)
		var clr: float = _point_rect_clearance(pt, rect) if is_bar else (pt.distance_to(center_p) - rad)
		if clr >= margin:
			return clampf(u, 0.50, 0.94)
	return 0.66


func _draw_drag_clean_arch(
	h, p0: Vector2, mid_p: Vector2, p1: Vector2, u0: float, u1: float,
	main_col: Color, arrow_col: Color, t: float, motion: bool
) -> Vector2:
	var segs: int = 16
	var pts: Array = []
	var arch_len: float = 0.0
	var prev_pt: Vector2 = Vector2.ZERO
	for i in range(segs + 1):
		var u: float = lerpf(u0, u1, float(i) / float(segs))
		var pt: Vector2 = _quad_bezier(p0, mid_p, p1, u)
		if i > 0:
			arch_len += prev_pt.distance_to(pt)
		prev_pt = pt
		pts.append(pt)

	_draw_line(h, pts, Color(C_GUIDE_OUTLINE, 0.84), 12.8, true)
	_draw_line(h, pts, Color(C_GUIDE_WHITE, 0.96), 8.4, true)
	_draw_line(h, pts, Color(main_col, 0.94), 4.4, true)

	# 起点外缘锚豆，标明轨迹从源物体出发
	var start_pt: Vector2 = _quad_bezier(p0, mid_p, p1, u0)
	_draw_soft_dot(h, start_pt, 6.8, C_GUIDE_OUTLINE)
	_draw_soft_dot(h, start_pt, 4.8, C_GUIDE_WHITE)
	_draw_soft_dot(h, start_pt, 3.0, main_col)

	# 长弧段才在中段点缀波浪小箭，避免短弧箭头挤成一团
	var marks: Array[float] = []
	if arch_len >= 140.0:
		marks = [0.34, 0.64]
	elif arch_len >= 82.0:
		marks = [0.46]
	for k in range(marks.size()):
		var mu: float = lerpf(u0, u1, marks[k])
		var mp: Vector2 = _quad_bezier(p0, mid_p, p1, mu)
		var tang: Vector2 = _quad_bezier_tangent(p0, mid_p, p1, mu)
		var wave: float = (sin(t * 4.6 - float(k) * 1.1) * 0.5 + 0.5) if motion else 0.85
		_draw_dir_chevron(h, mp, tang, 8.6, arrow_col.lerp(main_col, 0.32 + 0.42 * wave), 3.6)

	# 动效流光珠强化“从起点到终点”的视觉流向
	if motion and arch_len >= 34.0:
		var flow_u: float = lerpf(u0, u1, fmod(t * 0.78, 1.0))
		var fp: Vector2 = _quad_bezier(p0, mid_p, p1, flow_u)
		_draw_soft_dot(h, fp, 5.4, Color(C_GUIDE_OUTLINE, 0.52))
		_draw_soft_dot(h, fp, 3.4, C_GUIDE_WHITE)

	var tip: Vector2 = _quad_bezier(p0, mid_p, p1, u1)
	var tip_dir: Vector2 = _quad_bezier_tangent(p0, mid_p, p1, u1)
	var arrow_tip: Vector2 = tip + tip_dir * 3.0
	_draw_filled_arrow(h, arrow_tip, tip_dir, 12.2, arrow_col)
	return arrow_tip


# --- 4) sweep：首点醒目 + 清晰时序 + 箭头避让窗框/障碍 + 全程正立指向小手 + 布局缓存 ---
func _paint_sweep(h, g, st, targets: Array, t: float, motion: bool, demo_boost: bool, strong_hint: bool) -> void:
	# 过滤已完成目标，确保局部完成或收尾切换帧不出现过期引导
	var live_targets: Array = []
	var hit_map: Dictionary = st.sweep_hit if (st != null and st.sweep_hit is Dictionary) else {}
	for i in range(targets.size()):
		var item_raw: Variant = targets[i]
		if not (item_raw is Dictionary):
			continue
		var item: Dictionary = item_raw
		var tid: String = str(item.get("id", ""))
		if tid != "" and bool(hit_map.get(tid, false)):
			continue
		live_targets.append(item)
	if live_targets.is_empty():
		return

	var first_item: Dictionary = live_targets[0]
	var is_seq: bool = str(first_item.get("order", "any")) == "seq"
	var hand_safe: Rect2 = _hand_safe_rect(g)
	var layout: Dictionary = _get_or_build_sweep_layout(g, st, live_targets, is_seq, hand_safe)

	var chain: Array = layout["chain"]
	var n: int = chain.size()
	if n == 0:
		return
	var ring_rs: Array = layout["ring_rs"]
	var prop_cols: Array = layout["prop_cols"]
	var ordinals: Array = layout["ordinals"]
	var use_offset: bool = bool(layout["use_offset"])
	var track_pts: Array = layout["track_pts"]
	var seg_a: Array = layout["seg_a"]
	var seg_b: Array = layout["seg_b"]
	var seg_has_chev: Array = layout["seg_has_chev"]
	var seg_chev_pts: Array = layout["seg_chev_pts"]
	var seg_chev_dirs: Array = layout["seg_chev_dirs"]
	var seg_chev_sizes: Array = layout["seg_chev_sizes"]
	var badge_pts: Array = layout["badge_pts"]
	var obstacles: Array[Rect2] = _sweep_to_rect_array(layout["obstacles"])

	# 0. 本步已划完且仍可见的子目标（如心灯、木板、牙齿）：展示薄荷绿完成反馈，与待划目标清晰区分
	var top_safe_sw: float = maxf(_step_top_bar_y(g) + 52.0, 122.0)
	if st != null and st.scene != null and st.sweep_targets is Array:
		for tid_raw in (st.sweep_targets as Array):
			var dtid: String = str(tid_raw)
			if dtid == "" or not bool(hit_map.get(dtid, false)) or not bool(st.scene.is_node_visible(dtid)):
				continue
			var dpos: Vector2 = st.scene.node_screen_pos(dtid)
			var dext: Vector2 = _measure_prop_extents(st, dtid)
			var drad: float = clampf(maxf(dext.x, dext.y) * 0.72, 16.0, 30.0)
			_draw_done_target_feedback(h, dpos, drad, false, Rect2(), top_safe_sw)

	# 1. 连接轨迹与方向箭头（依次连划为暖金实轨，自由扫过为同源暖金胶囊虚轨；统一暖金描边并避让障碍）
	if n >= 2:
		if is_seq:
			if use_offset:
				_draw_line(h, track_pts, Color(C_GUIDE_OUTLINE, 0.88), 9.4, true)
				_draw_line(h, track_pts, Color(C_GUIDE_WHITE, 0.96), 6.4, true)
				_draw_line(h, track_pts, Color(C_GUIDE_GOLD, 0.98), 3.8, true)
			else:
				for i in range(seg_a.size()):
					var sa: Vector2 = seg_a[i]
					var sb: Vector2 = seg_b[i]
					if sa.distance_to(sb) < 8.0:
						continue
					var seg_pts: Array = [sa, sb]
					_draw_line(h, seg_pts, Color(C_GUIDE_OUTLINE, 0.88), 9.4, true)
					_draw_line(h, seg_pts, Color(C_GUIDE_WHITE, 0.96), 6.4, true)
					_draw_line(h, seg_pts, Color(C_GUIDE_GOLD, 0.98), 3.8, true)

			for i in range(seg_a.size()):
				if i >= seg_has_chev.size() or not bool(seg_has_chev[i]):
					continue
				var cp: Vector2 = seg_chev_pts[i]
				var cd: Vector2 = seg_chev_dirs[i]
				var csz: float = float(seg_chev_sizes[i])
				var wave: float = (sin(t * 4.8 - float(i) * 0.95) * 0.5 + 0.5) if motion else 0.88
				var ac: Color = C_GUIDE_GOLD.lerp(C_GUIDE_WHITE, (0.16 if i == 0 else 0.10) * wave)
				_draw_dir_chevron(h, cp, cd, csz, ac, 3.6 if i == 0 else 3.2)
		else:
			# 自由扫过：统一暖金三层圆头胶囊虚轨 + 饱满暖金方向箭，避开窗棂障碍且不暗示仅限单序
			for i in range(seg_a.size()):
				var sa: Vector2 = seg_a[i]
				var sb: Vector2 = seg_b[i]
				var has_c: bool = i < seg_has_chev.size() and bool(seg_has_chev[i])
				var cp_f: Vector2 = seg_chev_pts[i] if i < seg_chev_pts.size() else sa.lerp(sb, 0.5)
				var cd_f: Vector2 = seg_chev_dirs[i] if i < seg_chev_dirs.size() else (sb - sa).normalized()
				var csz_f: float = float(seg_chev_sizes[i]) if i < seg_chev_sizes.size() else 7.8
				_draw_sweep_free_segment(h, sa, sb, cp_f, cd_f, csz_f, has_c, i, obstacles, t, motion)

		if use_offset:
			for i in range(n):
				var tp: Vector2 = track_pts[i]
				var is_head: bool = i == 0
				if is_head:
					var hp_pulse: float = (sin(t * 4.2) * 0.5 + 0.5) if motion else 0.84
					_draw_soft_dot(h, tp, 9.2 + (2.0 * hp_pulse if motion else 1.2), Color(C_GUIDE_GOLD, 0.36 + 0.22 * hp_pulse))
					_draw_soft_dot(h, tp, 7.2, C_GUIDE_OUTLINE)
					_draw_soft_dot(h, tp, 5.2, C_GUIDE_WHITE)
					_draw_soft_dot(h, tp, 3.5, C_GUIDE_GOLD)
				else:
					_draw_soft_dot(h, tp, 4.6, C_GUIDE_OUTLINE)
					_draw_soft_dot(h, tp, 3.2, C_GUIDE_WHITE)
					_draw_soft_dot(h, tp, 2.0, C_GUIDE_GOLD)
	elif n == 1:
		# 仅剩最后 1 个目标时，按前置已完成目标来向绘制短程引入提示，避免写死水平向右或越出画框
		var single_a: Vector2 = layout["single_a"]
		var single_b: Vector2 = layout["single_b"]
		var last_dir: Vector2 = layout["last_dir"]
		if single_a.distance_to(single_b) >= 12.0:
			var s_chev_p: Vector2 = layout["single_chev_pos"]
			var s_chev_sz: float = float(layout["single_chev_sz"])
			if is_seq:
				_draw_line(h, [single_a, single_b], Color(C_GUIDE_OUTLINE, 0.88), 9.4, true)
				_draw_line(h, [single_a, single_b], Color(C_GUIDE_WHITE, 0.96), 6.4, true)
				_draw_line(h, [single_a, single_b], Color(C_GUIDE_GOLD, 0.98), 3.8, true)
				var s_wave: float = (sin(t * 4.8) * 0.5 + 0.5) if motion else 0.88
				var s_col: Color = C_GUIDE_GOLD.lerp(C_GUIDE_WHITE, 0.14 * s_wave)
				_draw_dir_chevron(h, s_chev_p, last_dir, s_chev_sz, s_col, 3.4)
			else:
				_draw_sweep_free_segment(h, single_a, single_b, s_chev_p, last_dir, s_chev_sz, true, 0, obstacles, t, motion)

	# 预计算统一循环节拍，起点抓稳脉冲与起手环同步呼应（移动时起点依然清晰）
	var cyc_sw: Vector4 = _guide_motion_cycle(t, motion, demo_boost, 0.40, 0.46)
	var sw_start_pulse: float = cyc_sw.w

	# 2. 演示起点单独醒目 + 其余尚可划目标柔和次级环拉开层级（仅 seq 显示数字序号）
	var sec_sw_a: float = (0.68 + 0.12 * (sin(t * 2.6) * 0.5 + 0.5)) if motion else 0.74
	for i in range(n):
		var item: Dictionary = chain[i]
		var pos: Vector2 = item["pos"]
		var hr: float = float(ring_rs[i])
		var prop_c: Color = prop_cols[i]
		var main_c: Color = _guide_main_color(prop_c)
		if i == 0:
			_sweep_draw_start_ring(h, pos, hr, main_c, t, motion, strong_hint or sw_start_pulse > 0.35)
		else:
			_draw_secondary_dashed_circle(h, pos, hr * 0.92, main_c, sec_sw_a)
		if i < badge_pts.size():
			var ord_num: int = int(ordinals[i])
			var bp: Vector2 = badge_pts[i]
			_draw_order_badge(h, bp, ord_num, i == 0)

	# 3. 全程正立防翻转示范小手 + 沿线柔光尾迹（起始停留足够，完整保留划动全过程，禁动效稳指起点）
	if st != null and not bool(st.sweep_active):
		var hand_pts: Array = layout["hand_pts"]
		var static_u: float = float(layout["static_u"])
		var hand_off: Vector2 = layout["hand_off"]
		var hand_tilt: float = float(layout["hand_tilt"])
		var hand_flip: bool = bool(layout["hand_flip"])

		var su: float = cyc_sw.x if motion else static_u
		var press_h: float = cyc_sw.y if motion else 0.58
		var alpha_h: float = (0.96 if demo_boost else 0.90) * cyc_sw.z

		var hand_p: Vector2 = _sample_chain(hand_pts, su)
		var clamped_tip: Vector2 = _clamp_hand_tip(hand_p + hand_off, g)
		if motion and su > 0.04 and su < 0.96:
			var trail_step: float = minf(0.060, su * 0.30)
			for k in range(1, 4):
				var tu: float = maxf(0.0, su - float(k) * trail_step)
				var tp_trail: Vector2 = _sample_chain(hand_pts, tu)
				if tp_trail.distance_to(clamped_tip) < 8.0:
					continue
				var ta: float = (1.0 - float(k) * 0.25) * alpha_h
				_draw_soft_dot(h, tp_trail, 5.2 - float(k) * 0.9, Color(C_GUIDE_OUTLINE, 0.42 * ta))
				_draw_soft_dot(h, tp_trail, 3.4 - float(k) * 0.6, Color(C_GUIDE_WHITE, 0.92 * ta))

		if demo_boost and motion and su > 0.06 and su < 0.94:
			_draw_sparkle(h, hand_p + Vector2(-5.0, -5.0), 7.6, C_GUIDE_WHITE)
		_draw_guide_hand(h, clamped_tip, "point", press_h, hand_tilt, alpha_h, hand_flip)

	# 4. 实时手指划痕丝带（暖金三层高对比，纤细柔亮）
	if st != null and st.sweep_trail is Array:
		var trail: Array = st.sweep_trail
		if trail.size() >= 2:
			_draw_line(h, trail, Color(C_GUIDE_OUTLINE, 0.50), 13.6, true)
			_draw_line(h, trail, Color(C_GUIDE_GOLD, 0.94), 8.4, true)
			_draw_line(h, trail, Color(C_GUIDE_WHITE, 0.96), 3.8, true)
			var tip: Vector2 = trail[trail.size() - 1]
			_draw_sparkle(h, tip, 11.5, C_GUIDE_WHITE)


func _sweep_draw_start_ring(h, center_p: Vector2, radius: float, main_col: Color, phase: float, motion: bool, strong: bool) -> void:
	# 首点醒目环：统一暖金脉动/静帧外光环 + 复用的高对比三层实环，移动时起点始终一眼明确
	var pulse: float = (sin(phase * 3.8) * 0.5 + 0.5) if motion else 0.80
	var r_now: float = radius + (2.8 * pulse if motion else 1.2)
	if motion:
		var rip_u: float = fmod(phase * 0.70, 1.0)
		var rip_r: float = radius + 4.0 + 12.0 * rip_u
		var rip_a: float = (1.0 - rip_u) * (0.76 if strong else 0.56)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 32, Color(C_GUIDE_OUTLINE, 0.44 * rip_a), 4.6, true)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 32, Color(main_col, rip_a), 2.6, true)
	else:
		# 无动画态保留清晰的暖金起手外光环，与后续虚线环一眼拉开层级
		var halo_r: float = r_now + 4.8
		h.draw_arc(center_p, halo_r, 0.0, TAU, 32, Color(C_GUIDE_OUTLINE, 0.42), 4.4, true)
		h.draw_arc(center_p, halo_r, 0.0, TAU, 32, Color(main_col, 0.80), 2.4, true)

	var a_core: float = 0.94 + 0.06 * pulse if strong else 0.90 + 0.10 * pulse
	_draw_cached_ring(h, center_p, r_now, radius + 1.2, 9.6, 6.2, 3.4, 0.90, 0.98, main_col, a_core, 0, 0.0, 0.0)


func _draw_sweep_free_segment(
	h, s0: Vector2, s1: Vector2, chev_pos: Vector2, chev_dir: Vector2, chev_sz: float,
	has_chev: bool, seg_idx: int, obstacles: Array[Rect2], t: float, motion: bool
) -> void:
	# 自由连划：改用与拖推拨同源的暖金三层圆头胶囊虚轨，告别细小白点并保持虚实语义区分
	var seg_vec: Vector2 = s1 - s0
	var vis_len: float = seg_vec.length()
	if vis_len < 10.0:
		return
	var u_dir: Vector2 = seg_vec / vis_len
	var intervals: Array = []
	if has_chev:
		var chev_proj: float = clampf((chev_pos - s0).dot(u_dir), 0.0, vis_len)
		var gap_half: float = maxf(9.5, chev_sz * 1.12)
		var l_end: float = chev_proj - gap_half
		var r_start: float = chev_proj + gap_half
		if l_end >= 5.5:
			intervals.append(Vector2(0.0, l_end))
		if vis_len - r_start >= 5.5:
			intervals.append(Vector2(r_start, vis_len))
		if intervals.is_empty():
			intervals.append(Vector2(0.0, vis_len))
	else:
		intervals.append(Vector2(0.0, vis_len))

	var dashes: Array = []
	for iv_raw in intervals:
		var iv: Vector2 = iv_raw
		var sub_len: float = iv.y - iv.x
		if sub_len <= 24.0:
			var pa: Vector2 = s0 + u_dir * iv.x
			var pb: Vector2 = s0 + u_dir * iv.y
			var mid_s: Vector2 = pa.lerp(pb, 0.5)
			if obstacles.is_empty() or _sweep_point_obs_clearance(mid_s, obstacles) >= 2.0:
				dashes.append([pa, pb])
		else:
			var cnt: int = clampi(int(roundf((sub_len + 8.0) / 22.0)), 2, 6)
			var gap_d: float = 8.0
			var dash_l: float = maxf(8.0, (sub_len - gap_d * float(cnt - 1)) / float(cnt))
			for k in range(cnt):
				var d0: float = iv.x + float(k) * (dash_l + gap_d)
				var d1: float = minf(iv.y, d0 + dash_l)
				if d1 - d0 < 4.0:
					continue
				var pa2: Vector2 = s0 + u_dir * d0
				var pb2: Vector2 = s0 + u_dir * d1
				var mid_k: Vector2 = pa2.lerp(pb2, 0.5)
				if obstacles.is_empty() or _sweep_point_obs_clearance(mid_k, obstacles) >= 2.0:
					dashes.append([pa2, pb2])

	for seg_raw in dashes:
		var seg_o: Array = seg_raw
		_draw_line(h, seg_o, Color(C_GUIDE_OUTLINE, 0.86), 9.2, true)
	for seg_raw in dashes:
		var seg_w: Array = seg_raw
		_draw_line(h, seg_w, Color(C_GUIDE_WHITE, 0.96), 6.2, true)
	for seg_raw in dashes:
		var seg_c: Array = seg_raw
		_draw_line(h, seg_c, Color(C_GUIDE_GOLD, 0.96), 3.6, true)

	if has_chev:
		var wave: float = (sin(t * 4.6 - float(seg_idx) * 0.9) * 0.5 + 0.5) if motion else 0.86
		var is_first: bool = seg_idx == 0
		var ac: Color = C_GUIDE_GOLD.lerp(C_GUIDE_WHITE, (0.16 if is_first else 0.10) * wave)
		var lw: float = 3.5 if is_first else 3.2
		_draw_dir_chevron(h, chev_pos, chev_dir, chev_sz, ac, lw)


func _get_or_build_sweep_layout(g, st, live_targets: Array, is_seq: bool, hand_safe: Rect2) -> Dictionary:
	# 仅在关卡/步骤/剩余节点/坐标/安全区变更时重算几何与避让，其余帧 O(1) 复用，消除每帧全场景大循环
	var hit_count: int = 0
	if st != null and st.sweep_hit is Dictionary:
		for k_raw in st.sweep_hit:
			if bool(st.sweep_hit[k_raw]):
				hit_count += 1
	var key_parts: PackedStringArray = PackedStringArray()
	key_parts.append(str(st.get_instance_id()) if st != null else "0")
	key_parts.append(str(int(st.group_id)) if st != null else "-1")
	key_parts.append(str(int(st.step_idx)) if st != null else "-1")
	key_parts.append("1" if is_seq else "0")
	key_parts.append(str(hit_count))
	key_parts.append(str(int(roundf(_step_top_bar_y(g)))))
	key_parts.append(str(int(roundf(float(g.layout.toolbar_y)))))
	key_parts.append(str(int(roundf(float(g.layout.left_edge)))))
	key_parts.append("%d,%d,%d,%d" % [
		int(roundf(hand_safe.position.x)),
		int(roundf(hand_safe.position.y)),
		int(roundf(hand_safe.size.x)),
		int(roundf(hand_safe.size.y))
	])
	for i in range(live_targets.size()):
		var item: Dictionary = live_targets[i]
		var p: Vector2 = item["pos"]
		key_parts.append("%s:%d,%d" % [str(item.get("id", "")), int(roundf(p.x)), int(roundf(p.y))])
	var cache_key: String = "|".join(key_parts)

	if _sweep_guide_cache.get("key", "") != cache_key:
		_sweep_guide_cache = _build_sweep_layout(g, st, live_targets, is_seq, hit_count, hand_safe, cache_key)
	return _sweep_guide_cache


func _build_sweep_layout(g, st, live_targets: Array, is_seq: bool, hit_count: int, hand_safe: Rect2, cache_key: String) -> Dictionary:
	var chain: Array = _order_sweep_chain(live_targets, is_seq)
	var n: int = chain.size()

	# 读取本步完整目标序列（含已完成点），保持顺序编号、参考质心与收尾来向稳定
	var full_ids: Array[String] = []
	var full_pts: Array[Vector2] = []
	var full_ext_rs: Array[float] = []
	if st != null and st.sweep_targets is Array and st.scene != null:
		var raw_all: Array = st.sweep_targets
		for i in range(raw_all.size()):
			var aid: String = str(raw_all[i])
			if aid == "" or not st.scene.nodes.has(aid):
				continue
			full_ids.append(aid)
			full_pts.append(st.scene.node_screen_pos(aid))
			var aext: Vector2 = _measure_prop_extents(st, aid)
			full_ext_rs.append(maxf(aext.x, aext.y))

	var exts: Array[Vector2] = []
	var ring_rs: Array[float] = []
	var prop_cols: Array[Color] = []
	var ordinals: Array[int] = []
	var min_x: float = 1e9
	var max_x: float = -1e9
	var min_y: float = 1e9
	var max_y: float = -1e9
	var max_ext_x: float = 16.0
	var max_ext_y: float = 16.0
	var max_hr: float = 16.0

	for i in range(n):
		var item: Dictionary = chain[i]
		var nid: String = str(item.get("id", ""))
		var pos: Vector2 = item["pos"]
		min_x = minf(min_x, pos.x)
		max_x = maxf(max_x, pos.x)
		min_y = minf(min_y, pos.y)
		max_y = maxf(max_y, pos.y)

		var ext: Vector2 = _measure_prop_extents(st, nid)
		exts.append(ext)
		prop_cols.append(_sample_prop_color(st, nid))
		max_ext_x = maxf(max_ext_x, ext.x)
		max_ext_y = maxf(max_ext_y, ext.y)

		# 节点环径严格控制在道具宽度的 60%–70%，兼顾清晰外露与柔和小环质感
		var prop_w: float = ext.x * 2.0
		var prop_h: float = ext.y * 2.0
		var target_r: float = prop_w * 0.325
		if prop_h < prop_w * 0.55:
			target_r = minf(target_r, maxf(15.0, prop_h * 0.88))
		var hr: float = clampf(target_r, 14.5, 29.0)
		ring_rs.append(hr)
		max_hr = maxf(max_hr, hr)

		if is_seq:
			var orig_idx: int = full_ids.find(nid)
			ordinals.append((orig_idx + 1) if orig_idx >= 0 else (i + 1))
		else:
			# 自由扫过按推荐顺滑路径标出清晰顺序 1..N（已完成部分自动顺延，视觉不混乱）
			ordinals.append(hit_count + i + 1)

	if full_pts.is_empty():
		for i in range(n):
			var c_item: Dictionary = chain[i]
			full_ids.append(str(c_item.get("id", "")))
			var cp_f: Vector2 = c_item["pos"]
			full_pts.append(cp_f)
			full_ext_rs.append(maxf(exts[i].x, exts[i].y))

	var all_ctr: Vector2 = Vector2.ZERO
	var full_min_x: float = 1e9
	var full_max_x: float = -1e9
	var full_min_y: float = 1e9
	var full_max_y: float = -1e9
	for i in range(full_pts.size()):
		var fp: Vector2 = full_pts[i]
		all_ctr += fp
		full_min_x = minf(full_min_x, fp.x)
		full_max_x = maxf(full_max_x, fp.x)
		full_min_y = minf(full_min_y, fp.y)
		full_max_y = maxf(full_max_y, fp.y)
	all_ctr /= float(maxi(1, full_pts.size()))

	# 判断是否为严格一维单行/单列，以及相邻道具表面净空是否狭小（仅紧凑单行/单列贴沿外移，2D面域始终节点直连裁切）
	var span_x: float = max_x - min_x
	var span_y: float = max_y - min_y
	var is_collinear_h: bool = false
	var is_collinear_v: bool = false
	var min_edge_gap: float = 1e9

	if n >= 2:
		is_collinear_h = span_y <= 22.0 and span_x >= 50.0 and _sweep_is_monotonic(chain, true)
		is_collinear_v = (not is_collinear_h) and span_x <= 22.0 and span_y >= 50.0 and _sweep_is_monotonic(chain, false)
		for i in range(n - 1):
			var p0: Vector2 = chain[i]["pos"]
			var p1: Vector2 = chain[i + 1]["pos"]
			var seg_v: Vector2 = p1 - p0
			var d_len: float = seg_v.length()
			if d_len < 0.01:
				continue
			var udir: Vector2 = seg_v / d_len
			var reach0: float = maxf(ring_rs[i], _sweep_dir_reach(exts[i], udir))
			var reach1: float = maxf(ring_rs[i + 1], _sweep_dir_reach(exts[i + 1], udir))
			min_edge_gap = minf(min_edge_gap, d_len - reach0 - reach1)
	elif full_pts.size() >= 2:
		var f_sx: float = full_max_x - full_min_x
		var f_sy: float = full_max_y - full_min_y
		is_collinear_h = f_sy <= 22.0 and f_sx >= 50.0
		is_collinear_v = (not is_collinear_h) and f_sx <= 22.0 and f_sy >= 50.0
		var pos_only: Vector2 = chain[0]["pos"]
		var nearest_d: float = 1e9
		var nearest_ext: float = 16.0
		for i in range(full_pts.size()):
			var d_f: float = pos_only.distance_to(full_pts[i])
			if d_f > 6.0 and d_f < nearest_d:
				nearest_d = d_f
				nearest_ext = full_ext_rs[i]
		if nearest_d < 1e8:
			min_edge_gap = nearest_d - maxf(ring_rs[0], max_ext_x if is_collinear_h else max_ext_y) - nearest_ext

	var is_horiz_row: bool = is_collinear_h
	var use_offset: bool = (is_collinear_h or is_collinear_v) and min_edge_gap < 34.0
	var bot_safe_y: float = minf(558.0, float(g.layout.safe.end.y) - 96.0)
	var top_safe_y: float = maxf(_step_top_bar_y(g) + 50.0, 120.0)
	# 仅严格顺序连划显示数字 1..N 序号徽章；任意顺序自由连划不贴序号，避免暗示不允许先划其它目标
	var show_badges: bool = is_seq and full_pts.size() >= 2

	# 先单趟扫描场景上下文（宿主画框/窗玻璃、窗棂/木框横竖障碍、水平挂件），供箭头与徽章共同避障
	var ctx: Dictionary = _collect_sweep_scene_context(st, full_ids, full_pts, chain, exts, ring_rs, show_badges, is_horiz_row, top_safe_y)
	var obstacle_rects: Array[Rect2] = _sweep_to_rect_array(ctx["obstacles"])
	for corner_r in _top_toolbar_corner_rects(g):
		obstacle_rects.append(corner_r)
	ctx["obstacles"] = obstacle_rects
	var has_host_frame: bool = bool(ctx["has_host_frame"])
	var host_frame_rect: Rect2 = ctx["host_frame"]

	var track_pts: Array = []
	for i in range(n):
		var pos: Vector2 = chain[i]["pos"]
		var tp: Vector2 = pos
		if use_offset:
			if is_collinear_h:
				var off_y: float = clampf(max_ext_y + 7.0, max_hr + 4.0, 32.0)
				if pos.y + off_y <= bot_safe_y:
					tp = Vector2(pos.x, pos.y + off_y)
				elif pos.y - off_y >= top_safe_y:
					tp = Vector2(pos.x, pos.y - off_y)
			else:
				var side_sign: float = 1.0 if all_ctr.x < 640.0 else -1.0
				var off_x: float = clampf(max_ext_x + 7.0, max_hr + 4.0, 32.0)
				tp = Vector2(clampf(pos.x + side_sign * off_x, hand_safe.position.x + 14.0, hand_safe.end.x - 14.0), pos.y)
		track_pts.append(tp)

	# 裁切渲染线段并按窗框/障碍物避让求解每段方向箭头位置与尺寸（彻底杜绝箭头压窗棂）
	var seg_a: Array = []
	var seg_b: Array = []
	var seg_has_chev: Array[bool] = []
	var seg_chev_pts: Array[Vector2] = []
	var seg_chev_dirs: Array[Vector2] = []
	var seg_chev_sizes: Array[float] = []
	var chev_pts_only: Array[Vector2] = []
	if n >= 2:
		for i in range(n - 1):
			var p0: Vector2 = track_pts[i]
			var p1: Vector2 = track_pts[i + 1]
			var sv: Vector2 = p1 - p0
			var slen: float = sv.length()
			if slen < 12.0:
				continue
			var sdir: Vector2 = sv / slen
			var a_pt: Vector2 = p0
			var b_pt: Vector2 = p1
			if use_offset:
				var pad_o: float = minf(10.0, slen * 0.22)
				a_pt = p0 + sdir * pad_o
				b_pt = p1 - sdir * pad_o
			else:
				var pad0: float = 6.2 if i == 0 else 5.5
				var r0: float = maxf(ring_rs[i] + pad0, _sweep_dir_reach(exts[i], sdir) + 3.5)
				var r1: float = maxf(ring_rs[i + 1] + 5.5, _sweep_dir_reach(exts[i + 1], sdir) + 3.5)
				var t0: float = minf(r0, slen * 0.36)
				var t1: float = minf(r1, slen * 0.36)
				a_pt = p0 + sdir * t0
				b_pt = p1 - sdir * t1
			seg_a.append(a_pt)
			seg_b.append(b_pt)

			var vis_len: float = a_pt.distance_to(b_pt)
			var base_sz: float = (8.4 if is_seq else 8.2) if i == 0 else (7.5 if is_seq else 7.4)
			if vis_len >= 12.0:
				var slot: Dictionary = _sweep_pick_chevron_slot(a_pt, b_pt, base_sz, obstacle_rects, use_offset)
				var cp_sel: Vector2 = slot["pos"]
				var sz_sel: float = float(slot["size"])
				seg_has_chev.append(true)
				seg_chev_pts.append(cp_sel)
				seg_chev_dirs.append(sdir)
				seg_chev_sizes.append(sz_sel)
				chev_pts_only.append(cp_sel)
			else:
				seg_has_chev.append(false)
				seg_chev_pts.append(a_pt.lerp(b_pt, 0.5))
				seg_chev_dirs.append(sdir)
				seg_chev_sizes.append(base_sz)

	# 仅剩 1 个目标时，根据前置已完成目标方位计算自然引入方向与短程滑轨
	var last_dir: Vector2 = Vector2.RIGHT
	var single_a: Vector2 = Vector2.ZERO
	var single_b: Vector2 = Vector2.ZERO
	var single_chev_pos: Vector2 = Vector2.ZERO
	var single_chev_sz: float = 8.0
	if n == 1:
		var only_pos: Vector2 = chain[0]["pos"]
		var only_id: String = str(chain[0].get("id", ""))
		last_dir = _resolve_sweep_last_dir(st, only_id, only_pos, full_ids, full_pts, is_seq)
		if use_offset:
			var lp: Vector2 = track_pts[0]
			var half_span: float = 28.0
			single_a = _clamp_point_in_rect(lp - last_dir * half_span, hand_safe.grow(-8.0))
			single_b = _clamp_point_in_rect(lp + last_dir * half_span, hand_safe.grow(-8.0))
		else:
			var hr0: float = ring_rs[0]
			var reach0: float = maxf(hr0 + 6.5, _sweep_dir_reach(exts[0], last_dir) + 4.0)
			single_a = _clamp_point_in_rect(only_pos - last_dir * (reach0 + 38.0), hand_safe.grow(-10.0))
			single_b = _clamp_point_in_rect(only_pos - last_dir * reach0, hand_safe.grow(-10.0))
			if single_a.distance_to(single_b) < 16.0:
				var perp_l: Vector2 = Vector2(-last_dir.y, last_dir.x)
				single_a = _clamp_point_in_rect(only_pos + perp_l * (reach0 + 8.0) - last_dir * 26.0, hand_safe.grow(-10.0))
				single_b = _clamp_point_in_rect(only_pos + perp_l * (reach0 + 8.0) + last_dir * 26.0, hand_safe.grow(-10.0))
		if single_a.distance_to(single_b) >= 12.0:
			var s_slot: Dictionary = _sweep_pick_chevron_slot(single_a, single_b, 8.0, obstacle_rects, use_offset)
			single_chev_pos = s_slot["pos"]
			single_chev_sz = float(s_slot["size"])
			chev_pts_only.append(single_chev_pos)

	# 顺序徽章求解（仅严格顺序连划标清 1..N 序号，稳居框内并避让箭头、窗框与前景物）
	var badge_pts: Array[Vector2] = []
	if show_badges:
		badge_pts = _resolve_sweep_badge_positions(
			g, chain, exts, ring_rs, full_pts, full_ext_rs, all_ctr,
			is_horiz_row, top_safe_y, bot_safe_y, hand_safe,
			seg_a, seg_b, chev_pts_only, ctx
		)

	# 构建示范小手轨迹与静态起步位（禁动效时稳停首点起点，不偏至中段）
	var hand_pts: Array = []
	if n >= 2:
		for i in range(n):
			hand_pts.append(track_pts[i])
	else:
		if use_offset:
			hand_pts.append(single_a)
			hand_pts.append(single_b)
		else:
			hand_pts.append(single_a)
			hand_pts.append(chain[0]["pos"])

	var static_u: float = 0.0
	if n == 1 and hand_pts.size() >= 2:
		static_u = 0.24

	# 求解全程正立防压挡示范小手姿态（覆盖全部顶点与中点相位，尖端直指路线且绝不翻转倒置）
	var hand_sol: Dictionary = _solve_sweep_hand_pose(
		hand_pts, static_u, chain, ring_rs, badge_pts, chev_pts_only,
		use_offset, is_collinear_v, obstacle_rects, hand_safe, has_host_frame, host_frame_rect
	)

	return {
		"key": cache_key,
		"chain": chain,
		"ring_rs": ring_rs,
		"prop_cols": prop_cols,
		"ordinals": ordinals,
		"use_offset": use_offset,
		"track_pts": track_pts,
		"seg_a": seg_a,
		"seg_b": seg_b,
		"seg_has_chev": seg_has_chev,
		"seg_chev_pts": seg_chev_pts,
		"seg_chev_dirs": seg_chev_dirs,
		"seg_chev_sizes": seg_chev_sizes,
		"badge_pts": badge_pts,
		"obstacles": obstacle_rects,
		"hand_pts": hand_pts,
		"static_u": static_u,
		"hand_off": hand_sol["off"],
		"hand_tilt": float(hand_sol["tilt"]),
		"hand_flip": bool(hand_sol["flip"]),
		"last_dir": last_dir,
		"single_a": single_a,
		"single_b": single_b,
		"single_chev_pos": single_chev_pos,
		"single_chev_sz": single_chev_sz
	}


func _sweep_point_obs_clearance(pt: Vector2, obstacles: Array[Rect2]) -> float:
	var min_c: float = 1e9
	for i in range(obstacles.size()):
		min_c = minf(min_c, _point_rect_clearance(pt, obstacles[i]))
	return min_c


func _sweep_pick_chevron_slot(
	sa: Vector2, sb: Vector2, base_sz: float, obstacles: Array[Rect2], use_offset: bool
) -> Dictionary:
	var vis_len: float = sa.distance_to(sb)
	var mid: Vector2 = sa.lerp(sb, 0.5)
	var cap_sz: float = clampf(minf(base_sz, vis_len * 0.36), 6.2, base_sz)
	if use_offset or obstacles.is_empty():
		return {"pos": mid, "size": cap_sz}

	var mid_clr: float = _sweep_point_obs_clearance(mid, obstacles)
	if mid_clr >= cap_sz + 1.5:
		return {"pos": mid, "size": cap_sz}

	# 中点被窗棂/木框遮挡时，沿同一条动作连线自动滑移到净空最大的玻璃/留白侧，避免箭头压窗框
	var fracs: Array[float] = [0.22, 0.78, 0.16, 0.84, 0.30, 0.70, 0.38, 0.62, 0.50]
	var best_pos: Vector2 = mid
	var best_obs_clr: float = mid_clr
	var best_end_clr: float = vis_len * 0.5
	var best_score: float = -1e9

	for i in range(fracs.size()):
		var f: float = fracs[i]
		var cp: Vector2 = sa.lerp(sb, f)
		var end_clr: float = minf(cp.distance_to(sa), cp.distance_to(sb))
		if end_clr < 4.0 and vis_len >= 18.0:
			continue
		var obs_clr: float = _sweep_point_obs_clearance(cp, obstacles)
		# 稍微偏向离出发点近的一侧，方便孩子顺着刚离开的目标读出前进方向
		var start_pref: float = 1.2 if f < 0.45 else 0.0
		var clear_bonus: float = 40.0 if obs_clr >= 6.2 else (16.0 if obs_clr >= 3.5 else 0.0)
		var score: float = clear_bonus + minf(obs_clr, 12.0) * 5.2 + minf(end_clr, 12.0) * 2.0 + start_pref
		if score > best_score:
			best_score = score
			best_pos = cp
			best_obs_clr = obs_clr
			best_end_clr = end_clr

	var pocket_sz: float = cap_sz
	if best_obs_clr < cap_sz + 0.5 or best_end_clr < cap_sz * 0.9:
		var avail: float = maxf(5.8, minf(maxf(best_obs_clr, 5.8), best_end_clr + 2.8))
		pocket_sz = clampf(avail * 0.96, 6.2, cap_sz)
	return {"pos": best_pos, "size": pocket_sz}


func _sweep_dir_reach(ext: Vector2, unit_dir: Vector2) -> float:
	var rx: float = unit_dir.x * ext.x
	var ry: float = unit_dir.y * ext.y
	return sqrt(rx * rx + ry * ry)


func _sweep_to_rect_array(raw_val: Variant) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if raw_val is Array:
		var src: Array = raw_val
		for i in range(src.size()):
			var r_val: Variant = src[i]
			if r_val is Rect2:
				out.append(r_val as Rect2)
	return out


func _sweep_to_bool_array(raw_val: Variant) -> Array[bool]:
	var out: Array[bool] = []
	if raw_val is Array:
		var src: Array = raw_val
		for i in range(src.size()):
			out.append(bool(src[i]))
	return out


func _sweep_is_monotonic(chain: Array, check_x: bool) -> bool:
	var n: int = chain.size()
	if n <= 2:
		return true
	var sign_d: float = 0.0
	for i in range(n - 1):
		var a: Vector2 = chain[i]["pos"]
		var b: Vector2 = chain[i + 1]["pos"]
		var diff: float = (b.x - a.x) if check_x else (b.y - a.y)
		if absf(diff) < 2.0:
			continue
		var cur_s: float = 1.0 if diff > 0.0 else -1.0
		if sign_d == 0.0:
			sign_d = cur_s
		elif cur_s != sign_d:
			return false
	return true


func _sweep_chain_length(pts: Array) -> float:
	var total: float = 0.0
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		total += a.distance_to(b)
	return total


func _clamp_point_in_rect(p: Vector2, rect: Rect2) -> Vector2:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return p
	return Vector2(
		clampf(p.x, rect.position.x, rect.end.x),
		clampf(p.y, rect.position.y, rect.end.y)
	)


func _resolve_sweep_last_dir(st, only_id: String, only_pos: Vector2, full_ids: Array[String], full_pts: Array[Vector2], is_seq: bool) -> Vector2:
	var idx: int = full_ids.find(only_id)
	if is_seq and idx > 0 and idx - 1 < full_pts.size():
		var prev_p: Vector2 = full_pts[idx - 1]
		if only_pos.distance_to(prev_p) > 8.0:
			return (only_pos - prev_p).normalized()
	# 自由扫过或前序点重合时，优先沿最近一个已完成目标指向当前最后目标
	var best_d: float = 1e9
	var best_prev: Vector2 = Vector2.ZERO
	var found: bool = false
	for i in range(full_ids.size()):
		if full_ids[i] == only_id:
			continue
		var d: float = only_pos.distance_to(full_pts[i])
		if d > 8.0 and d < best_d:
			best_d = d
			best_prev = full_pts[i]
			found = true
	if found:
		return (only_pos - best_prev).normalized()
	if st != null and st.sweep_trail is Array and st.sweep_trail.size() >= 2:
		var t_arr: Array = st.sweep_trail
		var t0: Vector2 = t_arr[t_arr.size() - 2]
		var t1: Vector2 = t_arr[t_arr.size() - 1]
		if t1.distance_to(t0) > 6.0:
			return (t1 - t0).normalized()
	return Vector2.RIGHT if only_pos.x <= 640.0 else Vector2.LEFT


func _collect_sweep_scene_context(
	st, full_ids: Array[String], full_pts: Array[Vector2], chain: Array,
	exts: Array[Vector2], ring_rs: Array[float], show_badges: bool, is_horiz_row: bool, top_safe_y: float
) -> Dictionary:
	var n: int = chain.size()
	var obstacles: Array[Rect2] = []
	var hanger_rects: Array[Rect2] = []
	var beam_rects: Array[Rect2] = []
	var has_hanger: Array[bool] = []
	var has_beam: Array[bool] = []
	var best_beam_gaps: Array[float] = []
	var defaults_top: Array[Vector2] = []
	for i in range(n):
		var pos: Vector2 = chain[i]["pos"]
		hanger_rects.append(Rect2())
		beam_rects.append(Rect2())
		has_hanger.append(false)
		has_beam.append(false)
		best_beam_gaps.append(1e9)
		defaults_top.append(Vector2(pos.x, maxf(top_safe_y - 2.0, pos.y - maxf(exts[i].y, ring_rs[i]) - 13.5)))

	var res: Dictionary = {
		"obstacles": obstacles,
		"has_host_frame": false,
		"host_frame": Rect2(),
		"hanger_rects": hanger_rects,
		"beam_rects": beam_rects,
		"has_hanger": has_hanger,
		"has_beam": has_beam,
		"any_hanger": false
	}
	if st == null or st.scene == null or st.scene.nodes.is_empty():
		return res

	var stage_sc: float = _guide_stage_scale(st)

	var nodes_d: Dictionary = st.scene.nodes
	var own_ids: Dictionary = {}
	var min_tz: float = 1e9
	var bbox_min: Vector2 = Vector2(1e9, 1e9)
	var bbox_max: Vector2 = Vector2(-1e9, -1e9)

	for i in range(full_ids.size()):
		var aid: String = full_ids[i]
		own_ids[aid] = true
		var ap: Vector2 = full_pts[i]
		bbox_min.x = minf(bbox_min.x, ap.x)
		bbox_min.y = minf(bbox_min.y, ap.y)
		bbox_max.x = maxf(bbox_max.x, ap.x)
		bbox_max.y = maxf(bbox_max.y, ap.y)
		if nodes_d.has(aid):
			var awp: Vector3 = st.scene.node_world_design_pos(aid)
			min_tz = minf(min_tz, awp.z)
			var pid: String = str(nodes_d[aid].get("parent", ""))
			if pid != "" and nodes_d.has(pid) and str(nodes_d[pid].get("shape", "")) != "group":
				var psc2: Vector2 = _node_accum_scale_2d(nodes_d, pid, stage_sc)
				var prx: float = float(nodes_d[pid].get("bound_rx", 0.0)) * psc2.x
				var pry: float = float(nodes_d[pid].get("bound_ry", 0.0)) * psc2.y
				if prx <= 95.0 and pry <= 95.0 and st.scene.node_screen_pos(pid).distance_to(ap) <= 24.0:
					own_ids[pid] = true

	var targets_bbox: Rect2 = Rect2(bbox_min, Vector2(maxf(2.0, bbox_max.x - bbox_min.x), maxf(2.0, bbox_max.y - bbox_min.y)))
	var near_bbox: Rect2 = targets_bbox.grow(135.0)
	var best_host_area: float = 1e9
	var best_host_has_pad: bool = false
	var best_host_rect: Rect2 = Rect2()
	var has_host: bool = false
	var any_hanger: bool = false
	var hanger_or_beam_ids: Dictionary = {}
	var cand_obs_ids: Array[String] = []
	var cand_obs_rects: Array[Rect2] = []

	# 单趟遍历场景可见节点，同时提取宿主画框、挂件横梁、窗棂细条与近距前景障碍
	for oid_raw in nodes_d:
		var oid: String = str(oid_raw)
		if own_ids.has(oid) or not bool(st.scene.is_node_visible(oid)):
			continue
		var orec: Dictionary = nodes_d[oid]
		var oshape: String = str(orec.get("shape", ""))
		if oshape == "group" or str(orec.get("mat", "")) == "slot":
			continue
		if bool(orec.get("is_beam", false)) or bool(orec.get("is_halo_orb", false)) or bool(orec.get("is_light_pool", false)):
			continue
		var osc2: Vector2 = _node_accum_scale_2d(nodes_d, oid, stage_sc)
		var orx: float = float(orec.get("bound_rx", 12.0)) * osc2.x
		var ory: float = float(orec.get("bound_ry", 12.0)) * osc2.y
		if orx < 1.5 or ory < 1.5:
			continue
		var owp: Vector3 = st.scene.node_world_design_pos(oid)
		var orect: Rect2 = Rect2(owp.x - orx, owp.y - ory, orx * 2.0, ory * 2.0)

		var encloses_all: bool = orect.encloses(targets_bbox.grow(2.0))
		if oshape == "box" and encloses_all and owp.z <= min_tz + 6.0 and orx <= 220.0 and ory <= 180.0:
			var margin_m: float = minf(
				minf(targets_bbox.position.x - orect.position.x, orect.end.x - targets_bbox.end.x),
				minf(targets_bbox.position.y - orect.position.y, orect.end.y - targets_bbox.end.y)
			)
			var good_pad: bool = margin_m >= 22.0
			var area: float = orect.size.x * orect.size.y
			if (not has_host) or (good_pad and not best_host_has_pad) or (good_pad == best_host_has_pad and area < best_host_area):
				has_host = true
				best_host_has_pad = good_pad
				best_host_area = area
				best_host_rect = orect

		if show_badges and is_horiz_row and oshape != "card":
			var is_hanger_shape: bool = orx <= 18.0 and ory >= 8.0 and ory >= orx * 0.9
			var is_beam_shape: bool = orx >= 56.0 and ory <= 26.0 and orx >= ory * 2.5
			if is_hanger_shape or is_beam_shape:
				for i in range(n):
					var pos_i: Vector2 = chain[i]["pos"]
					var ext_i: Vector2 = exts[i]
					var badge_r: float = 14.0 if i == 0 else 12.0
					if is_hanger_shape and owp.y < pos_i.y - ext_i.y * 0.35 and absf(owp.x - pos_i.x) <= maxf(ext_i.x * 0.75, 22.0):
						if orect.grow(badge_r + 3.0).has_point(defaults_top[i]):
							hanger_rects[i] = orect if not has_hanger[i] else hanger_rects[i].merge(orect)
							has_hanger[i] = true
							any_hanger = true
							hanger_or_beam_ids[oid] = true
					if is_beam_shape and orect.position.x <= pos_i.x and orect.end.x >= pos_i.x:
						var gap_b: float = (pos_i.y - ext_i.y) - orect.end.y
						if gap_b >= -6.0 and gap_b <= 96.0 and gap_b < best_beam_gaps[i]:
							best_beam_gaps[i] = gap_b
							beam_rects[i] = orect
							has_beam[i] = true
							hanger_or_beam_ids[oid] = true

		# 近距前景道具 + 窗棂/画框横竖细梁（不含包裹全目标的背景玻璃/画布面板）
		var is_bar_obs: bool = (not encloses_all) and minf(orx, ory) <= 24.0 and maxf(orx, ory) <= 240.0 and owp.z >= min_tz - 64.0 and near_bbox.intersects(orect)
		var is_prop_obs: bool = (not encloses_all) and orx <= 145.0 and ory <= 125.0 and owp.z >= min_tz - 36.0 and near_bbox.intersects(orect)
		if is_bar_obs or is_prop_obs:
			cand_obs_ids.append(oid)
			cand_obs_rects.append(orect)

	for i in range(cand_obs_ids.size()):
		if not hanger_or_beam_ids.has(cand_obs_ids[i]):
			obstacles.append(cand_obs_rects[i])

	res["obstacles"] = obstacles
	res["has_host_frame"] = has_host
	res["host_frame"] = best_host_rect
	res["hanger_rects"] = hanger_rects
	res["beam_rects"] = beam_rects
	res["has_hanger"] = has_hanger
	res["has_beam"] = has_beam
	res["any_hanger"] = any_hanger
	return res


func _resolve_sweep_badge_positions(
	g, chain: Array, exts: Array[Vector2], ring_rs: Array[float],
	full_pts: Array[Vector2], full_ext_rs: Array[float], all_ctr: Vector2,
	is_horiz_row: bool, top_safe_y: float, bot_safe_y: float, hand_safe: Rect2,
	seg_a: Array, seg_b: Array, chev_pts: Array, ctx: Dictionary
) -> Array[Vector2]:
	var n: int = chain.size()
	var defaults: Array[Vector2] = []
	for i in range(n):
		var pos: Vector2 = chain[i]["pos"]
		var top_pad: float = 15.5 if i == 0 else 14.0
		var def_y: float = maxf(top_safe_y - 2.0, pos.y - maxf(exts[i].y, ring_rs[i]) - top_pad)
		defaults.append(Vector2(pos.x, def_y))

	var obstacles: Array[Rect2] = _sweep_to_rect_array(ctx["obstacles"])
	var safe_l: float = maxf(float(g.layout.safe.position.x) + 196.0, 224.0)
	var safe_r: float = minf(float(g.layout.safe.end.x) - 196.0, 1056.0)
	if safe_r < safe_l + 120.0:
		safe_l = float(g.layout.safe.position.x) + 20.0
		safe_r = float(g.layout.safe.end.x) - 20.0
	var safe_t: float = top_safe_y - 4.0
	var safe_b: float = minf(bot_safe_y + 10.0, hand_safe.end.y - 6.0)

	# 分支 A：水平单行队列（如刷牙、木板桥、挂灯），优先保持顶置整齐一行；遇挂绳则统一避让横梁或挂绳侧方
	if is_horiz_row:
		var any_hanger: bool = bool(ctx["any_hanger"])
		if not any_hanger:
			var top_row_clear: bool = true
			for i in range(n):
				var badge_outer_chk: float = 16.5 if i == 0 else 14.5
				var pos_chk: Vector2 = chain[i]["pos"]
				if defaults[i].y + badge_outer_chk > pos_chk.y - ring_rs[i] + 2.5:
					top_row_clear = false
					break
				if _eval_badge_clearance(defaults[i], badge_outer_chk, i, chain, exts, obstacles, safe_l, safe_r, safe_t) < 0.0:
					top_row_clear = false
					break
			if top_row_clear:
				return defaults
		else:
			var hanger_rects: Array[Rect2] = _sweep_to_rect_array(ctx["hanger_rects"])
			var beam_rects: Array[Rect2] = _sweep_to_rect_array(ctx["beam_rects"])
			var has_hanger: Array[bool] = _sweep_to_bool_array(ctx["has_hanger"])
			var has_beam: Array[bool] = _sweep_to_bool_array(ctx["has_beam"])
			var mode_names: Array[String] = ["beam", "left", "right"]
			var best_mode_score: float = -1e9
			var best_mode_pts: Array[Vector2] = defaults
			var row_side_y: float = 1e9
			for i in range(n):
				if has_hanger[i]:
					var pos_i: Vector2 = chain[i]["pos"]
					var target_top_i: float = pos_i.y - maxf(exts[i].y, ring_rs[i])
					row_side_y = minf(row_side_y, maxf(top_safe_y - 2.0, target_top_i - 19.0))

			for m_idx in range(mode_names.size()):
				var mode: String = mode_names[m_idx]
				var cand_pts: Array[Vector2] = []
				var mode_valid: bool = true
				var worst_clr: float = 1e9
				for i in range(n):
					if not has_hanger[i]:
						cand_pts.append(defaults[i])
						continue
					var pos_i: Vector2 = chain[i]["pos"]
					var badge_outer: float = 16.5 if i == 0 else 14.5
					var hrect: Rect2 = hanger_rects[i]
					var p_cand: Vector2 = defaults[i]
					if mode == "beam":
						if not has_beam[i] or beam_rects[i].size.y < 20.0:
							mode_valid = false
							break
						var brect: Rect2 = beam_rects[i]
						var by_beam: float = clampf(brect.get_center().y, top_safe_y - 2.0, brect.end.y - badge_outer + 2.0)
						if by_beam + badge_outer > brect.end.y + 3.0:
							mode_valid = false
							break
						p_cand = Vector2(pos_i.x, by_beam)
					elif mode == "left":
						p_cand = Vector2(hrect.position.x - 24.0, row_side_y)
					else:
						p_cand = Vector2(hrect.end.x + 24.0, row_side_y)

					var clr: float = _eval_badge_clearance(p_cand, badge_outer, i, chain, exts, obstacles, safe_l, safe_r, safe_t)
					if mode != "beam":
						clr = minf(clr, _point_rect_clearance(p_cand, hrect) - badge_outer)
					worst_clr = minf(worst_clr, clr)
					cand_pts.append(p_cand)

				if not mode_valid:
					continue
				var score: float = worst_clr
				if mode == "beam" and worst_clr >= 6.0:
					score += 2.5
				elif mode == "left" and worst_clr >= 4.0:
					score += 1.0
				if score > best_mode_score:
					best_mode_score = score
					best_mode_pts = cand_pts

			if best_mode_score >= 2.0:
				return best_mode_pts

	# 分支 B：2D 布局或纵向队列（如白霜窗格、画花四/五瓣、竖列）——逐目标贴身 12 向优选，确保框内、归属明确且零压挡
	var has_host_frame: bool = bool(ctx["has_host_frame"])
	var host_frame: Rect2 = ctx["host_frame"]
	var angles: Array[float] = [
		-PI * 0.5, -2.0 * PI / 3.0, -PI / 3.0, -5.0 * PI / 6.0, -PI / 6.0,
		PI, 0.0, 5.0 * PI / 6.0, PI / 6.0, 2.0 * PI / 3.0, PI / 3.0, PI * 0.5
	]
	var pad_opts: Array[float] = [3.5, 1.5]
	var placed: Array[Vector2] = []
	var placed_rs: Array[float] = []

	for i in range(n):
		var pos_i: Vector2 = chain[i]["pos"]
		var ext_i: Vector2 = exts[i]
		var hr_i: float = ring_rs[i]
		var badge_r: float = 14.0 if i == 0 else 12.0
		var badge_outer: float = badge_r + 2.5
		var out_v: Vector2 = pos_i - all_ctr
		var has_out: bool = out_v.length_squared() > 16.0
		var out_u: Vector2 = out_v.normalized() if has_out else Vector2.UP

		var best_p: Vector2 = defaults[i]
		var best_score: float = -1e9
		for a_idx in range(angles.size()):
			var ang: float = angles[a_idx]
			var da: Vector2 = Vector2(cos(ang), sin(ang))
			var reach_a: float = maxf(hr_i, _sweep_dir_reach(ext_i, da))
			for pad_idx in range(pad_opts.size()):
				var cp: Vector2 = pos_i + da * (reach_a + badge_r + pad_opts[pad_idx])
				var own_d: float = cp.distance_to(pos_i)

				var hard_clr: float = minf(
					minf(cp.x - badge_outer - safe_l, safe_r - (cp.x + badge_outer)),
					minf(cp.y - badge_outer - safe_t, safe_b - (cp.y + badge_outer))
				)
				var owner_pen: float = 0.0

				# 避让本步全部目标点（含已完成目标），且严格保证离自身显著近于邻近目标，杜绝归属歧义
				for j in range(full_pts.size()):
					var op: Vector2 = full_pts[j]
					if op.distance_squared_to(pos_i) <= 4.0:
						continue
					var dist_o: float = cp.distance_to(op)
					hard_clr = minf(hard_clr, dist_o - (badge_outer + full_ext_rs[j] + 2.0))
					if dist_o < own_d * 1.35:
						owner_pen -= 42.0

				# 避让连接线段与方向箭头
				for s_idx in range(seg_a.size()):
					var sa: Vector2 = seg_a[s_idx]
					var sb: Vector2 = seg_b[s_idx]
					var q_seg: Vector2 = Geometry2D.get_closest_point_to_segment(cp, sa, sb)
					hard_clr = minf(hard_clr, cp.distance_to(q_seg) - (badge_outer + 5.5))
				for c_idx in range(chev_pts.size()):
					var ch_p: Vector2 = chev_pts[c_idx]
					hard_clr = minf(hard_clr, cp.distance_to(ch_p) - (badge_outer + 9.5))

				# 避让窗棂、画框及近距前景道具（如花芯、花茎、画架顶柱）
				for o_idx in range(obstacles.size()):
					hard_clr = minf(hard_clr, _point_rect_clearance(cp, obstacles[o_idx]) - badge_outer)

				# 避让已摆放的序号徽章
				for p_idx in range(placed.size()):
					hard_clr = minf(hard_clr, cp.distance_to(placed[p_idx]) - (badge_outer + placed_rs[p_idx] + 3.0))

				# 若存在宿主画板/窗玻璃，优先稳居框内不外溢
				var frame_score: float = 0.0
				if has_host_frame:
					var in_x: float = minf(cp.x - badge_outer - host_frame.position.x, host_frame.end.x - (cp.x + badge_outer))
					var in_y: float = minf(cp.y - badge_outer - host_frame.position.y, host_frame.end.y - (cp.y + badge_outer))
					var f_margin: float = minf(in_x, in_y)
					frame_score = 26.0 if f_margin >= 0.0 else maxf(-52.0, f_margin * 2.8)

				var out_bonus: float = (da.dot(out_u) * 8.0) if has_out else 0.0
				var top_pref: float = -da.y * 2.5
				# 轻度避让下方正立示范小手常经过的右下侧区域，减少小手与底部数字徽章互相挤压
				var palm_avoid: float = -3.8 if (da.y > 0.45 and da.x > 0.20) else 0.0
				var pad_pref: float = 1.5 if pad_idx == 0 else 0.0
				var score: float = minf(hard_clr, 18.0) * 6.0 + (200.0 if hard_clr >= 2.0 else 0.0) + frame_score + out_bonus + top_pref + palm_avoid + pad_pref + owner_pen
				if score > best_score:
					best_score = score
					best_p = cp

		placed.append(best_p)
		placed_rs.append(badge_outer)
	return placed


func _eval_badge_clearance(p: Vector2, rad: float, self_idx: int, chain: Array, exts: Array[Vector2], other_props: Array[Rect2], safe_l: float, safe_r: float, safe_t: float) -> float:
	var clr: float = minf(minf(p.x - rad - safe_l, safe_r - (p.x + rad)), p.y - rad - safe_t)
	for j in range(chain.size()):
		var op: Vector2 = chain[j]["pos"]
		var oext: Vector2 = exts[j]
		var orect: Rect2 = Rect2(op.x - oext.x, op.y - oext.y, oext.x * 2.0, oext.y * 2.0)
		var d_t: float = _point_rect_clearance(p, orect) - rad
		if j == self_idx:
			clr = minf(clr, d_t + 1.0)
		else:
			clr = minf(clr, d_t)
	for i in range(other_props.size()):
		clr = minf(clr, _point_rect_clearance(p, other_props[i]) - rad)
	return clr


func _sweep_eval_hand_sample(
	route_pt: Vector2, tip_pos: Vector2, tilt: float, flip_x: bool,
	chain: Array, ring_rs: Array[float], badge_pts: Array[Vector2], chev_pts: Array[Vector2],
	avoid_r: Array[Rect2], hand_safe: Rect2, has_host_frame: bool, host_frame: Rect2
) -> Dictionary:
	# 以 4 枚手部包络圆精细评估：食指尖允许紧贴当前动作路线，掌心/拇指/袖口避让徽章、箭头与画框边界
	var sx: float = -1.0 if flip_x else 1.0
	var discs_pos: Array[Vector2] = [
		tip_pos + Vector2(0.0 * sx, 6.0).rotated(tilt),
		tip_pos + Vector2(-11.0 * sx, 25.0).rotated(tilt),
		tip_pos + Vector2(13.0 * sx, 33.0).rotated(tilt),
		tip_pos + Vector2(11.0 * sx, 47.0).rotated(tilt)
	]
	var discs_r: Array[float] = [8.5, 9.0, 18.5, 12.5]

	var hard_clr: float = 1e9
	var soft_clr: float = 1e9
	var frame_pen: float = 0.0

	for i in range(4):
		var dp: Vector2 = discs_pos[i]
		var dr: float = discs_r[i]
		# 1. 全局安全区（顶栏、底栏、左右角色）为硬约束
		hard_clr = minf(hard_clr, dp.x - dr - hand_safe.position.x)
		hard_clr = minf(hard_clr, hand_safe.end.x - (dp.x + dr))
		hard_clr = minf(hard_clr, dp.y - dr - hand_safe.position.y)
		hard_clr = minf(hard_clr, hand_safe.end.y - (dp.y + dr))

		# 2. 序号徽章为硬约束，绝不遮盖数字 1..N
		for b_idx in range(badge_pts.size()):
			var br: float = (16.5 if b_idx == 0 else 14.5) + 2.5
			hard_clr = minf(hard_clr, dp.distance_to(badge_pts[b_idx]) - (dr + br))

		# 3. 方向箭头：掌心/拇指/袖口避让箭头，食指尖尽量不压住箭头
		for c_idx in range(chev_pts.size()):
			var cd: float = dp.distance_to(chev_pts[c_idx]) - (dr + (7.5 if i == 0 else 10.5))
			if i == 0:
				soft_clr = minf(soft_clr, cd)
			else:
				hard_clr = minf(hard_clr, cd)

		# 4. 其他目标节点环：当前指尖所指目标允许贴近，其余节点避免被掌心/袖口大面积压盖
		for n_idx in range(chain.size()):
			var np: Vector2 = chain[n_idx]["pos"]
			var is_cur_node: bool = route_pt.distance_to(np) <= ring_rs[n_idx] + 10.0
			if is_cur_node and i == 0:
				continue
			var n_pad: float = 2.0 if is_cur_node else 4.0
			soft_clr = minf(soft_clr, dp.distance_to(np) - (dr + ring_rs[n_idx] + n_pad))

		# 5. 前景障碍（画框外条/窗框/近距道具）
		for r_idx in range(avoid_r.size()):
			var rc: float = _point_rect_clearance(dp, avoid_r[r_idx]) - dr
			soft_clr = minf(soft_clr, rc)

		# 6. 若存在宿主画板/窗框，强烈偏好整只手稳落框内或轻微贴下沿，杜绝手腕跨出左右木框
		if has_host_frame and host_frame.has_area():
			var mx: float = minf(dp.x - dr - (host_frame.position.x - 6.0), (host_frame.end.x + 6.0) - (dp.x + dr))
			var my_top: float = dp.y - dr - (host_frame.position.y - 6.0)
			var my_bot: float = (host_frame.end.y + 26.0) - (dp.y + dr)
			var fm: float = minf(mx, minf(my_top, my_bot))
			if fm < 0.0:
				frame_pen += fm * (1.8 if i >= 2 else 1.2)

	return {
		"hard": hard_clr,
		"soft": soft_clr,
		"frame_pen": frame_pen
	}


func _solve_sweep_hand_pose(
	hand_pts: Array, static_u: float, chain: Array, ring_rs: Array[float],
	badge_pts: Array[Vector2], chev_pts: Array[Vector2], use_offset: bool, is_vert: bool,
	avoid_r: Array[Rect2], hand_safe: Rect2, has_host_frame: bool, host_frame: Rect2
) -> Dictionary:
	# 采样静态起步点 + 全部路径顶点 + 全部段中点，确保动画每一相位都无倒置、无压徽章与无越框
	var sample_pts: Array[Vector2] = []
	sample_pts.append(_sample_chain(hand_pts, static_u))
	for i in range(hand_pts.size()):
		var vp: Vector2 = hand_pts[i]
		sample_pts.append(vp)
		if i + 1 < hand_pts.size():
			var vp_next: Vector2 = hand_pts[i + 1]
			sample_pts.append(vp.lerp(vp_next, 0.5))

	var p_first: Vector2 = hand_pts[0]
	var p_last: Vector2 = hand_pts[hand_pts.size() - 1]
	var going_right: bool = p_last.x >= p_first.x

	# 所有候选均为严格正立手势（|tilt| <= 0.78，手腕始终在指尖下方），且位移沿食指反方向确保尖端直指路线
	var tilt_specs: Array = []
	if is_vert:
		tilt_specs = [
			{"tilt": -0.46, "flip": false, "gap": 13.0, "bonus": 9.0},
			{"tilt": 0.46, "flip": true, "gap": 13.0, "bonus": 8.5},
			{"tilt": -0.68, "flip": false, "gap": 14.0, "bonus": 7.0},
			{"tilt": 0.68, "flip": true, "gap": 14.0, "bonus": 6.5},
			{"tilt": -0.46, "flip": false, "gap": 19.0, "bonus": 4.5},
			{"tilt": 0.46, "flip": true, "gap": 19.0, "bonus": 4.0}
		]
	else:
		var ring0_r: float = ring_rs[0] if not ring_rs.is_empty() else 20.0
		var base_gap: float = 11.0 if use_offset else clampf(ring0_r * 0.72, 13.0, 19.0)
		var mid_gap: float = base_gap + 4.0
		var wide_gap: float = base_gap + 9.0
		var r_pref: float = 1.5 if going_right else 0.0
		var l_pref: float = 0.0 if going_right else 1.5
		tilt_specs = [
			{"tilt": -0.28, "flip": false, "gap": base_gap, "bonus": 9.5 + r_pref},
			{"tilt": 0.28, "flip": true, "gap": base_gap, "bonus": 9.0 + l_pref},
			{"tilt": -0.46, "flip": false, "gap": base_gap, "bonus": 8.2 + r_pref},
			{"tilt": 0.46, "flip": true, "gap": base_gap, "bonus": 7.8 + l_pref},
			{"tilt": -0.28, "flip": false, "gap": mid_gap, "bonus": 7.0 + r_pref},
			{"tilt": 0.28, "flip": true, "gap": mid_gap, "bonus": 6.6 + l_pref},
			{"tilt": -0.64, "flip": false, "gap": mid_gap, "bonus": 5.8 + r_pref},
			{"tilt": 0.64, "flip": true, "gap": mid_gap, "bonus": 5.4 + l_pref},
			{"tilt": -0.26, "flip": false, "gap": wide_gap, "bonus": 3.5 + r_pref},
			{"tilt": 0.26, "flip": true, "gap": wide_gap, "bonus": 3.2 + l_pref}
		]

	var def_tilt: float = -0.28 if going_right else 0.28
	var def_dir: Vector2 = Vector2(sin(def_tilt), -cos(def_tilt))
	var best_res: Dictionary = {
		"off": -def_dir * 14.0,
		"tilt": def_tilt,
		"flip": not going_right
	}
	var best_score: float = -1e9

	for c_idx in range(tilt_specs.size()):
		var spec: Dictionary = tilt_specs[c_idx]
		var tilt: float = float(spec["tilt"])
		var flip: bool = bool(spec["flip"])
		var gap: float = float(spec["gap"])
		var finger_dir: Vector2 = Vector2(sin(tilt), -cos(tilt))
		var off: Vector2 = -finger_dir * gap

		var worst_hard: float = 1e9
		var static_hard: float = 1e9
		var sum_soft: float = 0.0
		var worst_frame_pen: float = 0.0
		for s_idx in range(sample_pts.size()):
			var sp: Vector2 = sample_pts[s_idx]
			var ev: Dictionary = _sweep_eval_hand_sample(
				sp, sp + off, tilt, flip,
				chain, ring_rs, badge_pts, chev_pts,
				avoid_r, hand_safe, has_host_frame, host_frame
			)
			var h_c: float = float(ev["hard"])
			var s_c: float = float(ev["soft"])
			var f_p: float = float(ev["frame_pen"])
			worst_hard = minf(worst_hard, h_c)
			if s_idx == 0:
				static_hard = h_c
			sum_soft += clampf(s_c, -26.0, 14.0)
			worst_frame_pen = minf(worst_frame_pen, f_p)

		var avg_soft: float = sum_soft / float(maxi(1, sample_pts.size()))
		var hard_bonus: float = 180.0 if worst_hard >= 0.0 else (worst_hard * 4.5)
		var sc: float = hard_bonus + minf(worst_hard, 16.0) * 3.0 + minf(static_hard, 16.0) * 1.4 + avg_soft * 1.3 + worst_frame_pen + float(spec["bonus"])
		if sc > best_score:
			best_score = sc
			best_res = {"off": off, "tilt": tilt, "flip": flip}

	return best_res


func _order_sweep_chain(targets: Array, is_seq: bool) -> Array:
	var n: int = targets.size()
	var out: Array = []
	for i in range(n):
		out.append(targets[i])
	if is_seq or n <= 1:
		return out

	var pts: Array[Vector2] = []
	var min_x: float = 1e9
	var min_y: float = 1e9
	for i in range(n):
		var item: Dictionary = out[i]
		var p: Vector2 = item["pos"]
		pts.append(p)
		min_x = minf(min_x, p.x)
		min_y = minf(min_y, p.y)

	var best_perm: Array[int] = []
	for i in range(n):
		best_perm.append(i)
	var best_cost: float = _eval_sweep_order_cost(pts, best_perm, min_x, min_y)

	if n <= 4:
		# 2..4 点穷举最优无交叉短顺滑路径（最多 24 种且走缓存，杜绝 N 字折返与穿心竖划）
		if n == 2:
			var rev2: Array[int] = [1, 0]
			if _eval_sweep_order_cost(pts, rev2, min_x, min_y) < best_cost:
				best_perm = rev2
		elif n == 3:
			var perm3: Array[int] = [0, 0, 0]
			for a in range(3):
				for b in range(3):
					if b == a:
						continue
					var c: int = 3 - a - b
					perm3[0] = a
					perm3[1] = b
					perm3[2] = c
					var cost3: float = _eval_sweep_order_cost(pts, perm3, min_x, min_y)
					if cost3 < best_cost:
						best_cost = cost3
						best_perm[0] = a
						best_perm[1] = b
						best_perm[2] = c
		else:
			var perm4: Array[int] = [0, 0, 0, 0]
			for a in range(4):
				for b in range(4):
					if b == a:
						continue
					for c in range(4):
						if c == a or c == b:
							continue
						var d: int = 6 - a - b - c
						perm4[0] = a
						perm4[1] = b
						perm4[2] = c
						perm4[3] = d
						var cost4: float = _eval_sweep_order_cost(pts, perm4, min_x, min_y)
						if cost4 < best_cost:
							best_cost = cost4
							best_perm[0] = a
							best_perm[1] = b
							best_perm[2] = c
							best_perm[3] = d
	else:
		# 5+ 点使用多起点最近邻 + 2-opt 解交叉，兼顾质量与低开销
		var rev_orig: Array[int] = []
		for i in range(n - 1, -1, -1):
			rev_orig.append(i)
		var c_rev: float = _eval_sweep_order_cost(pts, rev_orig, min_x, min_y)
		if c_rev < best_cost:
			best_cost = c_rev
			best_perm = rev_orig

		for start_i in range(n):
			for mode_i in range(2):
				var cand: Array[int] = _sweep_greedy_order(pts, start_i, mode_i == 0)
				cand = _sweep_two_opt_polish(pts, cand, min_x, min_y)
				var cc: float = _eval_sweep_order_cost(pts, cand, min_x, min_y)
				if cc < best_cost:
					best_cost = cc
					best_perm = cand

	var ordered: Array = []
	for i in range(best_perm.size()):
		ordered.append(out[best_perm[i]])
	return ordered


func _sweep_copy_int_array(src: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for i in range(src.size()):
		out.append(src[i])
	return out


func _sweep_greedy_order(pts: Array[Vector2], start_i: int, prefer_horiz: bool) -> Array[int]:
	var n: int = pts.size()
	var used: Array[bool] = []
	for _i in range(n):
		used.append(false)
	var perm: Array[int] = [start_i]
	used[start_i] = true
	var cur: int = start_i
	for _step in range(n - 1):
		var best_j: int = -1
		var best_score: float = 1e9
		for j in range(n):
			if used[j]:
				continue
			var dv: Vector2 = pts[j] - pts[cur]
			var d: float = dv.length()
			var tie: float = 0.0
			if prefer_horiz and absf(dv.x) >= absf(dv.y):
				tie -= 2.0
				if dv.x > 0.0:
					tie -= 1.0
			elif (not prefer_horiz) and absf(dv.y) > absf(dv.x):
				tie -= 2.0
			if d + tie < best_score:
				best_score = d + tie
				best_j = j
		if best_j < 0:
			break
		used[best_j] = true
		perm.append(best_j)
		cur = best_j
	return perm


func _sweep_two_opt_polish(pts: Array[Vector2], perm: Array[int], min_x: float, min_y: float) -> Array[int]:
	var best: Array[int] = _sweep_copy_int_array(perm)
	var best_c: float = _eval_sweep_order_cost(pts, best, min_x, min_y)
	var n: int = best.size()
	for i in range(n - 1):
		for j in range(i + 1, n):
			var trial: Array[int] = _sweep_copy_int_array(best)
			var lo: int = i
			var hi: int = j
			while lo < hi:
				var tmp: int = trial[lo]
				trial[lo] = trial[hi]
				trial[hi] = tmp
				lo += 1
				hi -= 1
			var tc: float = _eval_sweep_order_cost(pts, trial, min_x, min_y)
			if tc < best_c:
				best_c = tc
				best = trial
	return best


func _eval_sweep_order_cost(pts: Array[Vector2], perm: Array[int], min_x: float, min_y: float) -> float:
	var n: int = perm.size()
	if n <= 1:
		return 0.0
	var total_len: float = 0.0
	var turn_pen: float = 0.0
	var cross_pen: float = 0.0
	var cw_cnt: int = 0
	var ccw_cnt: int = 0
	var prev_dir: Vector2 = Vector2.ZERO
	var has_prev: bool = false

	for i in range(n - 1):
		var a: Vector2 = pts[perm[i]]
		var b: Vector2 = pts[perm[i + 1]]
		var v: Vector2 = b - a
		var d: float = v.length()
		total_len += d
		if d > 0.01:
			var cur_dir: Vector2 = v / d
			if has_prev:
				var cos_a: float = clampf(prev_dir.dot(cur_dir), -1.0, 1.0)
				turn_pen += (1.0 - cos_a) * 28.0
				if cos_a < -0.05:
					turn_pen += (-0.05 - cos_a) * 140.0
				var cz: float = prev_dir.x * cur_dir.y - prev_dir.y * cur_dir.x
				if cz > 0.12:
					cw_cnt += 1
				elif cz < -0.12:
					ccw_cnt += 1
			prev_dir = cur_dir
			has_prev = true

	# 检测非相邻线段自交叉（强制避免 8 字或穿心折线）
	for i in range(n - 3):
		var a0: Vector2 = pts[perm[i]]
		var a1: Vector2 = pts[perm[i + 1]]
		for j in range(i + 2, n - 1):
			var b0: Vector2 = pts[perm[j]]
			var b1: Vector2 = pts[perm[j + 1]]
			if _sweep_segs_cross(a0, a1, b0, b1):
				cross_pen += 600.0

	var p_start: Vector2 = pts[perm[0]]
	var p_end: Vector2 = pts[perm[n - 1]]
	var p_next: Vector2 = pts[perm[1]]
	var seg0: Vector2 = p_next - p_start

	var flow_bias: float = (p_start.x - min_x) * 0.03 + (p_start.y - min_y) * 0.03
	if p_start.x + 8.0 < p_end.x:
		flow_bias -= 8.0
	elif absf(p_start.x - p_end.x) <= 12.0 and p_start.y < p_end.y:
		flow_bias -= 6.0
	if seg0.x > 6.0 and absf(seg0.x) >= absf(seg0.y) * 0.85:
		flow_bias -= 6.0
	if cw_cnt >= 2 and ccw_cnt == 0:
		flow_bias -= 4.0

	return total_len + turn_pen + cross_pen + flow_bias


func _sweep_segs_cross(a0: Vector2, a1: Vector2, b0: Vector2, b1: Vector2) -> bool:
	var ab: Vector2 = a1 - a0
	var cd: Vector2 = b1 - b0
	var c1: float = ab.x * (b0.y - a0.y) - ab.y * (b0.x - a0.x)
	var c2: float = ab.x * (b1.y - a0.y) - ab.y * (b1.x - a0.x)
	if c1 * c2 >= -0.01:
		return false
	var c3: float = cd.x * (a0.y - b0.y) - cd.y * (a0.x - b0.x)
	var c4: float = cd.x * (a1.y - b0.y) - cd.y * (a1.x - b0.x)
	return c3 * c4 < -0.01


# --- 5) dial：真实转轴锚定 + 独立触摸抓手区 + 按允许角度伸展高对比弧线 + 防倒立防压盖小手 ---
func _paint_dial(h, g, st, targets: Array, t: float, motion: bool, demo_boost: bool, strong_hint: bool) -> void:
	var item: Dictionary = targets[0]
	var nid: String = str(item.get("id", ""))
	var center_p: Vector2 = item["pos"]
	var axis: String = str(item.get("axis", "z"))
	var from_deg: float = float(item.get("from_deg", 0.0))
	var to_deg: float = float(item.get("to_deg", 90.0))
	var hit_r: float = clampf(float(item.get("hit_r", 86.0)), 56.0, 140.0)
	var prog: float = clampf(float(item.get("progress", 0.0)), 0.0, 1.0)
	var cur_deg: float = lerpf(from_deg, to_deg, prog)

	var prop_col: Color = _sample_prop_color(st, nid)
	var main_col: Color = _guide_main_color(prop_col)

	var hand_safe: Rect2 = _hand_safe_rect(g)
	var top_limit: float = maxf(_step_top_bar_y(g) + 46.0, 114.0)
	var bot_limit: float = minf(_bottom_bar_top_y(g) - 10.0, 566.0)
	var left_limit: float = maxf(float(g.layout.safe.position.x) + 194.0, 218.0)
	var right_limit: float = minf(float(g.layout.safe.end.x) - 194.0, 1062.0)
	if right_limit < left_limit + 160.0:
		left_limit = float(g.layout.safe.position.x) + 20.0
		right_limit = float(g.layout.safe.end.x) - 20.0
	var arc_bounds: Rect2 = Rect2(left_limit, top_limit, maxf(160.0, right_limit - left_limit), maxf(140.0, bot_limit - top_limit))

	# 一次扫描旋转节点子树、舞台缩放、表盘/外框与邻近障碍物（减少每帧重复遍历，全部使用强类型数组传递）
	var corner_rects: Array[Rect2] = _top_toolbar_corner_rects(g)
	var arc_obstacles: Array[Rect2] = []
	var hand_obstacles: Array[Rect2] = []
	for corner_r in corner_rects:
		arc_obstacles.append(corner_r)
		hand_obstacles.append(corner_r)
	var sym_angles: Array[float] = []
	var hit_offsets_from: Array[Vector2] = [Vector2.ZERO]
	var ctx: Dictionary = _analyze_dial_context(
		st, nid, center_p, axis, from_deg, cur_deg,
		arc_obstacles, hand_obstacles, sym_angles, hit_offsets_from
	)
	var sub_circles: Array = ctx["sub_circles"]

	# 统一拨动循环节拍，起手抓握环抓稳脉冲与示范小手完全同步
	var cyc_d: Vector4 = _guide_motion_cycle(t, motion, demo_boost, 0.42, 0.48)

	# 情况 A：绕 Y 轴水平拨转（如地球仪）——贴合前景赤道的透视水平椭圆弧 + 暖金起手抓握环，方向与真实左右拖拽一致
	if axis == "y":
		var y_cfg: Dictionary = _resolve_dial_y_arc(center_p, from_deg, to_deg, hit_r, ctx, arc_bounds)
		var y_geom: Dictionary = _draw_dial_y_arc(h, y_cfg, prog, main_col, t, motion, strong_hint, cyc_d.w)
		if not bool(st.dial_dragging):
			_paint_dial_y_hand(h, g, y_cfg, y_geom, sub_circles, hand_obstacles, hand_safe, motion, demo_boost, cyc_d)
		return

	# 情况 B：绕 Z 轴平面旋转——环绕真实转轴、暖金起手抓握环与清晰伸展圆弧，严格落于有效输入热区内
	var dial_cfg: Dictionary = _resolve_dial_functional_arc(
		center_p, from_deg, to_deg, hit_r, ctx,
		sym_angles, hit_offsets_from, arc_obstacles, arc_bounds
	)
	var rad: float = float(dial_cfg["rad"])
	var a_start: float = float(dial_cfg["a0"])
	var a_end: float = float(dial_cfg["a1"])
	var a_cur: float = lerpf(a_start, a_end, prog)
	var prop_body_r: float = float(dial_cfg["body_r"])
	var is_asym: bool = bool(dial_cfg["is_asym"])
	var end_reach: float = float(dial_cfg["end_reach"])

	var arc_geom: Dictionary = _draw_dial_clean_arc(
		h, center_p, rad, a_start, a_end, a_cur,
		is_asym, end_reach, main_col, t, motion, strong_hint, cyc_d.w
	)

	if not bool(st.dial_dragging):
		_paint_dial_z_hand(
			h, g, center_p, rad, a_start, a_end, prop_body_r,
			arc_geom, sub_circles, hand_obstacles, hand_safe, motion, demo_boost, cyc_d
		)


func _analyze_dial_context(
	st, dial_nid: String, center_p: Vector2, axis: String, from_deg: float, cur_deg: float,
	arc_obstacles: Array[Rect2], hand_obstacles: Array[Rect2],
	sym_angles: Array[float], hit_offsets_from: Array[Vector2]
) -> Dictionary:
	var feat_entries: Array = []
	var sub_circles: Array = []
	var max_prop_r: float = 24.0
	var max_prop_rx: float = 24.0
	var max_prop_ry: float = 24.0
	var outer_frame_r: float = 0.0
	var face_plate_r: float = 0.0

	if st == null or st.scene == null or not st.scene.nodes.has(dial_nid):
		return {
			"feat_entries": feat_entries,
			"sub_circles": sub_circles,
			"max_prop_r": max_prop_r,
			"max_prop_rx": max_prop_rx,
			"max_prop_ry": max_prop_ry,
			"outer_frame_r": outer_frame_r,
			"face_plate_r": face_plate_r
		}

	var stage_sc: float = _guide_stage_scale(st)

	var nodes_d: Dictionary = st.scene.nodes
	var dial_wp: Vector3 = st.scene.node_world_design_pos(dial_nid)
	var dial_pid: String = str(nodes_d[dial_nid].get("parent", ""))

	# 1. 遍历旋转节点自身及其可见子孙节点
	var own_sub: Dictionary = {}
	var sub_ids: Array[String] = []
	var stack: Array[String] = [dial_nid]
	var guard: int = 0
	while not stack.is_empty() and guard < 40:
		guard += 1
		var sid: String = str(stack.pop_back())
		own_sub[sid] = true
		if not nodes_d.has(sid) or not bool(st.scene.is_node_visible(sid)):
			continue
		var srec: Dictionary = nodes_d[sid]
		var sshape: String = str(srec.get("shape", ""))
		var is_fx: bool = bool(srec.get("is_beam", false)) or bool(srec.get("is_halo_orb", false)) or bool(srec.get("is_light_pool", false))
		if sshape != "group" and str(srec.get("mat", "")) != "slot" and not is_fx:
			sub_ids.append(sid)
		var kids_raw: Variant = srec.get("children", [])
		if kids_raw is Array:
			for cid_raw in (kids_raw as Array):
				stack.append(str(cid_raw))

	# 2. 精确计算旋转子树几何轮廓、操作功能端及真实当前防遮挡包络圆
	var delta_to_from: float = deg_to_rad(from_deg - cur_deg)
	var signs_2: Array[float] = [-1.0, 1.0]
	for cid in sub_ids:
		var crec: Dictionary = nodes_d[cid]
		var cshape: String = str(crec.get("shape", ""))
		var cmat: String = str(crec.get("mat", ""))
		var v_now: Vector2 = st.scene.node_screen_pos(cid) - center_p
		var v_from: Vector2 = v_now.rotated(delta_to_from) if axis == "z" else v_now
		if v_from.length_squared() > 1.0:
			hit_offsets_from.append(v_from)

		var rz_sc: Vector3 = _dial_chain_rz_scale(nodes_d, cid, dial_nid, from_deg, stage_sc)
		var acc_rz: float = rz_sc.x
		var raw_ext: Vector2 = _raw_shape_half_extents(crec)
		var hx: float = raw_ext.x * rz_sc.y
		var hy: float = raw_ext.y * rz_sc.z
		var ax_x: Vector2 = Vector2(cos(acc_rz), sin(acc_rz)) * hx
		var ax_y: Vector2 = Vector2(-sin(acc_rz), cos(acc_rz)) * hy

		var rot_v: Vector3 = crec.get("rot_deg", Vector3.ZERO)
		var is_round_proj: bool = (
			cshape in ["oval", "torus", "heart", "star"]
			or (cshape == "cyl" and absf(sin(deg_to_rad(rot_v.x))) > 0.72)
		)

		var v_len: float = v_from.length()
		var node_reach: float = 0.0
		if is_round_proj:
			if v_len >= 1.0:
				var d_rad: Vector2 = v_from / v_len
				node_reach = v_len + _dial_dir_extent(true, d_rad, ax_x, ax_y)
			else:
				node_reach = maxf(hx, hy)
		else:
			for sx_i in signs_2:
				for sy_i in signs_2:
					var corner_d: float = (v_from + ax_x * sx_i + ax_y * sy_i).length()
					node_reach = maxf(node_reach, corner_d)

		max_prop_r = maxf(max_prop_r, node_reach)
		max_prop_rx = maxf(max_prop_rx, absf(v_from.x) + absf(ax_x.x) + absf(ax_y.x))
		max_prop_ry = maxf(max_prop_ry, absf(v_from.y) + absf(ax_x.y) + absf(ax_y.y))

		# 记录子件当前屏幕位置与尖端紧凑防遮挡包络（保证小手绝不压盖指针、拨杆、叶片与镜头，且不虚胖吞弧）
		var compact_r: float = clampf(minf(hx, hy) + 2.0, 7.0, 18.0)
		var v_now_len: float = v_now.length()
		if v_now_len >= 6.0:
			var now_dir: Vector2 = v_now / v_now_len
			var cur_rz_sc: Vector3 = _dial_chain_rz_scale(nodes_d, cid, dial_nid, cur_deg, stage_sc)
			var cur_rz: float = cur_rz_sc.x
			var cur_ax_x: Vector2 = Vector2(cos(cur_rz), sin(cur_rz)) * hx
			var cur_ax_y: Vector2 = Vector2(-sin(cur_rz), cos(cur_rz)) * hy
			var cur_ext: float = _dial_dir_extent(is_round_proj, now_dir, cur_ax_x, cur_ax_y)
			sub_circles.append({"c": center_p + v_now, "r": compact_r})
			if cur_ext >= 10.0:
				sub_circles.append({
					"c": center_p + now_dir * (v_now_len + cur_ext * 0.62),
					"r": clampf(minf(hx, hy) + 2.0, 7.0, 15.0)
				})

		if axis == "z":
			if v_len >= 8.0:
				var dir_v: Vector2 = v_from / v_len
				var proj_ext: float = _dial_dir_extent(is_round_proj, dir_v, ax_x, ax_y)
				# 取轴向投影与真实角点外延的较大值，避免折扇扇角或望远镜镜头外沿被低估
				var tip_reach: float = maxf(v_len + proj_ext, node_reach)
				var feat_w: float = 1.0
				if cshape in ["cone", "star", "heart", "capsule"]:
					feat_w *= 1.48
				if cmat in ["frost", "glow", "gold"]:
					feat_w *= 1.25
				feat_entries.append({
					"ang": atan2(dir_v.y, dir_v.x),
					"dir": dir_v,
					"reach": tip_reach,
					"weight": feat_w * v_len * maxf(14.0, tip_reach)
				})
			elif cshape == "cone" and hy >= 12.0:
				# 单个圆锥（如小型旋转灯罩）沿局部 -Y 指向尖端，具有天然方向特征
				var cone_dir: Vector2 = Vector2(sin(acc_rz), -cos(acc_rz))
				var cone_reach: float = maxf(hy, node_reach)
				feat_entries.append({
					"ang": atan2(cone_dir.y, cone_dir.x),
					"dir": cone_dir,
					"reach": cone_reach,
					"weight": cone_reach * cone_reach
				})
			elif maxf(hx, hy) >= minf(hx, hy) * 1.45 and maxf(hx, hy) >= 16.0:
				var major_v: Vector2 = ax_x if hx >= hy else ax_y
				if major_v.length_squared() > 0.01:
					var ma: float = atan2(major_v.y, major_v.x)
					sym_angles.append(ma)
					sym_angles.append(ma + PI)

	# 3. 单遍扫描外部可见节点：区分同心表盘面、同心外框环与邻近支架/画框横梁/视觉障碍
	for nid_raw in nodes_d:
		var oid: String = str(nid_raw)
		if own_sub.has(oid) or not bool(st.scene.is_node_visible(oid)):
			continue
		var rec: Dictionary = nodes_d[oid]
		var shape: String = str(rec.get("shape", ""))
		if shape == "group" or shape == "card":
			continue
		if bool(rec.get("is_beam", false)) or bool(rec.get("is_halo_orb", false)) or bool(rec.get("is_light_pool", false)):
			continue

		var owp: Vector3 = st.scene.node_world_design_pos(oid)
		var o_raw: Vector2 = _raw_shape_half_extents(rec)
		var o_rot: Vector3 = rec.get("rot_deg", Vector3.ZERO)
		var o_rz_sc: Vector3 = _dial_chain_rz_scale(nodes_d, oid, "", 0.0, stage_sc)
		var o_rz: float = o_rz_sc.x
		var ohx: float = o_raw.x * o_rz_sc.y
		var ohy: float = o_raw.y * o_rz_sc.z
		var rx: float = absf(cos(o_rz)) * ohx + absf(sin(o_rz)) * ohy
		var ry: float = absf(sin(o_rz)) * ohx + absf(cos(o_rz)) * ohy
		if rx < 3.0 or ry < 3.0:
			continue

		var op2: Vector2 = Vector2(owp.x, owp.y)
		var dist_2d: float = op2.distance_to(center_p)

		# 同心表盘面（静态背景圆盘）与真正同心外弧框（正对镜头 torus 如地球仪金框）分开统计
		if dist_2d <= 8.0 and (shape in ["torus", "cyl", "oval"]):
			var orad: float = maxf(rx, ry)
			if orad <= 112.0:
				if shape == "torus" and absf(cos(deg_to_rad(o_rot.x))) >= 0.60:
					outer_frame_r = maxf(outer_frame_r, orad)
				elif owp.z <= dial_wp.z + 6.0:
					face_plate_r = maxf(face_plate_r, orad)
			continue

		var rect: Rect2 = Rect2(owp.x - rx, owp.y - ry, rx * 2.0, ry * 2.0)
		var encloses_center: bool = rect.has_point(center_p)
		if encloses_center:
			continue

		var is_sibling: bool = dial_pid != "" and str(rec.get("parent", "")) == dial_pid
		var is_near_lower_stand: bool = owp.y > center_p.y + 12.0 and absf(owp.x - center_p.x) <= 130.0 and rect.size.x <= 240.0
		var is_near_prop: bool = dist_2d <= 220.0 and rect.size.x <= 180.0 and rect.size.y <= 180.0
		var is_near_frame_bar: bool = dist_2d <= 260.0 and minf(rect.size.x, rect.size.y) <= 34.0 and maxf(rect.size.x, rect.size.y) <= 340.0
		var is_mid_accent: bool = dist_2d <= 210.0 and rect.size.x <= 115.0 and rect.size.y <= 115.0

		# 弧线避让考虑与转动件同深度或偏前的支架、邻近道具与画框木梁，防止箭头盖住实体物件
		if owp.z >= dial_wp.z - 52.0 and (is_sibling or is_near_lower_stand or is_near_prop or is_near_frame_bar):
			arc_obstacles.append(rect)
			hand_obstacles.append(rect)
		# 小手额外避开紧邻的中小型可见装饰物（如机壳顶红球、屋顶铃铛、悬空小红云、邻近太阳球）
		elif owp.z >= dial_wp.z - 108.0 and is_mid_accent:
			hand_obstacles.append(rect)

	return {
		"feat_entries": feat_entries,
		"sub_circles": sub_circles,
		"max_prop_r": max_prop_r,
		"max_prop_rx": max_prop_rx,
		"max_prop_ry": max_prop_ry,
		"outer_frame_r": outer_frame_r,
		"face_plate_r": face_plate_r
	}


func _dial_dir_extent(is_round: bool, dir_v: Vector2, ax_x: Vector2, ax_y: Vector2) -> float:
	var dx: float = dir_v.dot(ax_x)
	var dy: float = dir_v.dot(ax_y)
	if is_round:
		return sqrt(dx * dx + dy * dy)
	return absf(dx) + absf(dy)


func _dial_max_input_radius(hit_offsets_from: Array[Vector2], dir_v: Vector2, hit_r: float) -> float:
	# 核对 story_stage._press_dial 真实有效触控热区，保证整个抓手区视觉中心与主体都在可点击范围内
	var max_r: float = maxf(36.0, hit_r * 1.1 - 10.0)
	for off in hit_offsets_from:
		var along: float = off.dot(dir_v)
		var perp: float = absf(off.x * (-dir_v.y) + off.y * dir_v.x)
		if along > 0.0 and perp < hit_r * 0.80:
			var reach_here: float = along + sqrt(maxf(0.0, hit_r * hit_r - perp * perp)) - 10.0
			max_r = maxf(max_r, reach_here)
	return max_r


func _resolve_dial_y_arc(center_p: Vector2, from_deg: float, to_deg: float, hit_r: float, ctx: Dictionary, arc_bounds: Rect2) -> Dictionary:
	var raw_span_deg: float = to_deg - from_deg
	var sgn: float = 1.0 if raw_span_deg >= 0.0 else -1.0
	var max_rx: float = float(ctx["max_prop_rx"])
	var max_ry: float = float(ctx["max_prop_ry"])
	var outer_r: float = float(ctx["outer_frame_r"])
	var body_r: float = maxf(maxf(max_rx, max_ry), outer_r)

	# 透视水平椭圆弧：环绕竖直 Y 轴包裹物体前景腰部，确保 100% 处于有效输入范围且零遮挡中心主景
	var rx: float = clampf(maxf(max_rx * 0.96, outer_r * 0.88), 44.0, minf(hit_r * 0.96, 86.0))
	var max_bound_rx: float = minf(center_p.x - (arc_bounds.position.x + 20.0), arc_bounds.end.x - 20.0 - center_p.x)
	rx = clampf(minf(rx, max_bound_rx), 36.0, 86.0)
	var ry: float = clampf(rx * 0.25, 11.0, 21.0)

	# 默认落于前景中下赤道，正立小手从下方顺向拨动；若贴近底栏则优雅移至顶部上拱
	var lower_cy: float = center_p.y + clampf(max_ry * 0.30, 12.0, 26.0)
	var use_top: bool = (lower_cy + ry + 56.0) > arc_bounds.end.y and (center_p.y - body_r - 22.0) >= arc_bounds.position.y
	var half_th: float = clampf(deg_to_rad(absf(raw_span_deg)) * 0.56, 0.72, 1.18)

	# 校对 story_stage._press_dial 真实有效热区（hit_r * 1.1），避免上拱或小热区抓手落出可点击范围
	var max_in_r: float = maxf(36.0, hit_r * 1.1 - 12.0)
	var off_y: float = minf(body_r * 0.72, max_in_r * 0.62) if use_top else minf(lower_cy - center_p.y, max_in_r * 0.62)
	var sin_h: float = sin(half_th)
	var cos_h: float = cos(half_th)
	var end_y: float = off_y + ry * cos_h
	var end_x: float = rx * sin_h
	if (end_x * end_x + end_y * end_y) > (max_in_r * max_in_r):
		var max_dx: float = sqrt(maxf(0.0, max_in_r * max_in_r - end_y * end_y))
		var rx_cap: float = max_dx / maxf(sin_h, 0.01)
		rx = minf(rx, clampf(rx_cap, 24.0, 86.0))
		ry = clampf(rx * 0.25, 9.0, 21.0)
		end_y = off_y + ry * cos_h
		if (rx * sin_h) * (rx * sin_h) + end_y * end_y > (max_in_r * max_in_r):
			var max_end_y: float = sqrt(maxf(0.0, max_in_r * max_in_r - (rx * sin_h) * (rx * sin_h)))
			off_y = minf(off_y, maxf(0.0, max_end_y - ry * cos_h))
	if off_y + ry > max_in_r:
		off_y = maxf(0.0, max_in_r - ry)
	var ell_c: Vector2 = Vector2(center_p.x, center_p.y - off_y if use_top else center_p.y + off_y)

	# 下凸前景弧（use_top == false）：角 PI*0.5 为正前最低点，左前为 PI*0.5 + half_th，右前为 PI*0.5 - half_th
	# 上拱前景弧（use_top == true）：角 -PI*0.5 为正顶最高点，左为 -PI*0.5 - half_th，右为 -PI*0.5 + half_th
	var a0: float = 0.0
	var a1: float = 0.0
	if use_top:
		a0 = (-PI * 0.5 - half_th) if sgn >= 0.0 else (-PI * 0.5 + half_th)
		a1 = (-PI * 0.5 + half_th) if sgn >= 0.0 else (-PI * 0.5 - half_th)
	else:
		a0 = (PI * 0.5 + half_th) if sgn >= 0.0 else (PI * 0.5 - half_th)
		a1 = (PI * 0.5 - half_th) if sgn >= 0.0 else (PI * 0.5 + half_th)

	return {
		"ell_c": ell_c,
		"rx": rx,
		"ry": ry,
		"a0": a0,
		"a1": a1,
		"sgn": sgn,
		"use_top": use_top,
		"body_r": body_r
	}


func _dial_pick_best_radius(
	center_p: Vector2, a0: float, a1: float,
	min_clear_r: float, want_stretch_r: float, max_allowed_r: float, target_arc_len: float,
	arc_obstacles: Array[Rect2], arc_bounds: Rect2
) -> float:
	var bound_max_r: float = _fit_dial_radius_in_bounds(center_p, a0, a1, max_allowed_r, arc_bounds)
	var hi_r: float = maxf(32.0, bound_max_r)
	var lo_r: float = clampf(min_clear_r, 32.0, hi_r)
	var target_r: float = clampf(want_stretch_r, lo_r, hi_r)
	if hi_r - lo_r <= 2.0:
		return target_r

	var cands: Array[float] = [target_r, lo_r, hi_r]
	for k in range(1, 4):
		cands.append(lerpf(lo_r, hi_r, float(k) / 4.0))

	var abs_span: float = absf(a1 - a0)
	var sgn: float = 1.0 if a1 >= a0 else -1.0
	var best_r: float = target_r
	var best_score: float = -1e9

	for i in range(cands.size()):
		var cr: float = cands[i]
		var arc_len: float = cr * abs_span
		var bound_clr: float = _eval_dial_arc_bounds_clearance(center_p, cr, a0, a1, arc_bounds)
		var sup_clr: float = _eval_dial_arc_supports_clearance(center_p, cr, a0, a1, arc_obstacles)

		# 重点校验起点抓手区与终点箭头区对邻近障碍物的净空，防止箭头或抓手盖住木框/支架/道具
		var start_p: Vector2 = center_p + Vector2(cos(a0), sin(a0)) * cr
		var end_p: Vector2 = center_p + Vector2(cos(a1), sin(a1)) * cr
		var arr_mid_a: float = a1 - sgn * minf(9.0 / maxf(cr, 32.0), abs_span * 0.20)
		var arr_mid_p: Vector2 = center_p + Vector2(cos(arr_mid_a), sin(arr_mid_a)) * cr
		var start_obs: float = 64.0
		var arrow_obs: float = 64.0
		for o_idx in range(arc_obstacles.size()):
			var orect: Rect2 = arc_obstacles[o_idx]
			start_obs = minf(start_obs, _point_rect_clearance(start_p, orect) - 14.0)
			arrow_obs = minf(arrow_obs, _point_rect_clearance(end_p, orect) - 12.0)
			arrow_obs = minf(arrow_obs, _point_rect_clearance(arr_mid_p, orect) - 12.0)

		var stretch_score: float = minf(arc_len, target_arc_len) * 1.15 - absf(cr - target_r) * 0.55
		var arrow_bonus: float = 140.0 if arrow_obs >= 2.0 else (arrow_obs * 5.2)
		var start_bonus: float = 120.0 if start_obs >= 2.0 else (start_obs * 4.8)
		var bound_bonus: float = 80.0 if bound_clr >= 2.0 else (bound_clr * 4.0)
		var score: float = arrow_bonus + start_bonus + bound_bonus + minf(sup_clr, 24.0) * 2.4 + minf(arrow_obs, 24.0) * 3.0 + stretch_score
		if score > best_score:
			best_score = score
			best_r = cr

	return best_r


func _resolve_dial_functional_arc(
	center_p: Vector2, from_deg: float, to_deg: float, hit_r: float, ctx: Dictionary,
	sym_angles: Array[float], hit_offsets_from: Array[Vector2],
	arc_obstacles: Array[Rect2], arc_bounds: Rect2
) -> Dictionary:
	# 严格按动作允许角度绘制（单周超大幅度旋转仅在 225° 处止口，避免起止头尾自撞）
	var raw_span_deg: float = to_deg - from_deg
	var sgn: float = 1.0 if raw_span_deg >= 0.0 else -1.0
	var abs_span_deg: float = clampf(absf(raw_span_deg), 26.0, 225.0)
	var abs_span: float = deg_to_rad(abs_span_deg)
	var span_rad: float = sgn * abs_span
	# 适度舒展目标弧长（仍严受真实触控热区与边界约束），让中小角度拨动圆弧弯曲度一目了然
	var target_arc_len: float = clampf(92.0 + abs_span_deg * 0.34, 100.0, 134.0)

	var feat_entries: Array = ctx["feat_entries"]
	var max_prop_r: float = float(ctx["max_prop_r"])
	var outer_frame_r: float = float(ctx["outer_frame_r"])
	var face_plate_r: float = float(ctx["face_plate_r"])

	# 判断转动件是否具有明确非对称操作功能端（折扇扇面、时钟/表盘指针、拨杆、望远镜镜筒、小灯罩等）
	var vec_sum: Vector2 = Vector2.ZERO
	var w_sum: float = 0.0
	var max_reach: float = 0.0
	var max_reach_ang: float = 0.0
	var max_reach_dir: Vector2 = Vector2.RIGHT
	for ent_raw in feat_entries:
		var ent: Dictionary = ent_raw
		var ed: Vector2 = ent["dir"]
		var ew: float = float(ent["weight"])
		var er: float = float(ent["reach"])
		vec_sum += ed * ew
		w_sum += ew
		if er > max_reach:
			max_reach = er
			max_reach_ang = float(ent["ang"])
			max_reach_dir = ed

	var opp_reach: float = 0.0
	for ent_raw in feat_entries:
		var ent: Dictionary = ent_raw
		var ent_dir: Vector2 = ent["dir"]
		if ent_dir.dot(max_reach_dir) < -0.35:
			opp_reach = maxf(opp_reach, float(ent["reach"]))

	var coh: float = (vec_sum.length() / w_sum) if w_sum > 0.001 else 0.0
	var is_asymmetric: bool = (not feat_entries.is_empty()) and (coh >= 0.42 or (max_reach >= 14.0 and max_reach >= opp_reach * 1.25))

	if is_asymmetric:
		var anchor_ang: float = atan2(vec_sum.y, vec_sum.x) if coh >= 0.42 else max_reach_ang
		var anchor_dir: Vector2 = Vector2(cos(anchor_ang), sin(anchor_ang))
		var mid_arc_ang: float = anchor_ang + span_rad * 0.5
		var mid_arc_dir: Vector2 = Vector2(cos(mid_arc_ang), sin(mid_arc_ang))
		var end_reach: float = 0.0
		for ent_raw in feat_entries:
			var ent: Dictionary = ent_raw
			var ent_dir2: Vector2 = ent["dir"]
			if ent_dir2.dot(anchor_dir) >= 0.35 or ent_dir2.dot(mid_arc_dir) >= 0.35:
				end_reach = maxf(end_reach, float(ent["reach"]))
		if end_reach < 14.0:
			end_reach = max_prop_r

		# 为抓手区与高对比弧线留出清晰外沿净空（不盖住望远镜镜口、折扇扇叶与灯罩），并按角度自然伸展弧长
		var min_clear_r: float = end_reach + 19.0
		if face_plate_r > 0.0 and end_reach <= face_plate_r + 6.0:
			min_clear_r = maxf(end_reach + 15.0, face_plate_r + 12.0)
		if outer_frame_r > 0.0:
			min_clear_r = maxf(min_clear_r, outer_frame_r + 16.0)

		var stretch_r: float = target_arc_len / maxf(abs_span, 0.44)
		var max_detach_r: float = maxf(end_reach + 46.0, end_reach * 1.65)
		var max_in_r: float = _dial_max_input_radius(hit_offsets_from, anchor_dir, hit_r)
		var max_allowed_r: float = clampf(minf(minf(max_in_r, max_detach_r), 156.0), 32.0, 156.0)
		var want_r: float = clampf(maxf(min_clear_r, stretch_r), 32.0, max_allowed_r)
		var a0: float = anchor_ang
		var a1: float = anchor_ang + span_rad
		var fit_r: float = _dial_pick_best_radius(
			center_p, a0, a1, min_clear_r, want_r, max_allowed_r, target_arc_len, arc_obstacles, arc_bounds
		)
		return {
			"rad": fit_r,
			"a0": a0,
			"a1": a1,
			"body_r": maxf(end_reach, outer_frame_r),
			"end_reach": end_reach,
			"is_asym": true
		}

	# 对称轮盘/风车/船舵/双端花盘/窗钮：优先锚定真实叶片/端头，伸展弧线并避开支架、边框与障碍
	var cand_list: Array = []
	for ent_raw in feat_entries:
		var ent: Dictionary = ent_raw
		cand_list.append({"a0": float(ent["ang"]), "is_feat": true})
	for sa in sym_angles:
		cand_list.append({"a0": sa, "is_feat": true})
	cand_list.append({"a0": -PI * 0.5 - span_rad * 0.5, "is_feat": false})
	cand_list.append({"a0": 0.0 - span_rad * 0.5, "is_feat": false})
	cand_list.append({"a0": PI - span_rad * 0.5, "is_feat": false})

	var sym_clear_r: float = max_prop_r + 18.0
	if face_plate_r > 0.0 and max_prop_r <= face_plate_r + 6.0:
		sym_clear_r = maxf(max_prop_r + 15.0, face_plate_r + 12.0)
	if outer_frame_r > 0.0:
		sym_clear_r = maxf(sym_clear_r, outer_frame_r + 16.0)
	var sym_stretch_r: float = target_arc_len / maxf(abs_span, 0.44)
	var sym_detach_r: float = maxf(max_prop_r + 44.0, max_prop_r * 1.62)

	var best_sym_score: float = -1e9
	var best_a0: float = -PI * 0.5 - span_rad * 0.5
	var best_rad: float = clampf(sym_clear_r, 34.0, 152.0)

	for c_raw in cand_list:
		var cd: Dictionary = c_raw
		var ca0: float = float(cd["a0"])
		var ca1: float = ca0 + span_rad
		var c_dir: Vector2 = Vector2(cos(ca0), sin(ca0))
		var c_max_in: float = _dial_max_input_radius(hit_offsets_from, c_dir, hit_r)
		var c_max_r: float = clampf(minf(minf(c_max_in, sym_detach_r), 152.0), 34.0, 152.0)
		var c_want_r: float = clampf(maxf(sym_clear_r, sym_stretch_r), 34.0, c_max_r)
		var c_rad: float = _dial_pick_best_radius(
			center_p, ca0, ca1, sym_clear_r, c_want_r, c_max_r, target_arc_len, arc_obstacles, arc_bounds
		)
		var bound_clr: float = _eval_dial_arc_bounds_clearance(center_p, c_rad, ca0, ca1, arc_bounds)
		var sup_clr: float = _eval_dial_arc_supports_clearance(center_p, c_rad, ca0, ca1, arc_obstacles)
		var end_p: Vector2 = center_p + Vector2(cos(ca1), sin(ca1)) * c_rad
		var end_obs: float = 64.0
		for o_idx in range(arc_obstacles.size()):
			end_obs = minf(end_obs, _point_rect_clearance(end_p, arc_obstacles[o_idx]) - 12.0)
		var mid_a: float = (ca0 + ca1) * 0.5
		var up_pref: float = -sin(mid_a) * 16.0
		# 明显偏好真实突出端头（叶片、星标、拨杆端），建立弧线起点与转动件的直观绑定
		var feat_pref: float = 14.0 if bool(cd["is_feat"]) else 0.0
		var rad_pref: float = (c_rad - c_want_r) * 1.4
		var ok_bonus: float = 400.0 if (bound_clr >= 4.0 and sup_clr >= 6.0 and end_obs >= 2.0) else 0.0
		var score: float = ok_bonus + minf(bound_clr, 34.0) * 5.0 + minf(sup_clr, 34.0) * 5.0 + minf(end_obs, 24.0) * 3.5 + up_pref + feat_pref + rad_pref
		if score > best_sym_score:
			best_sym_score = score
			best_a0 = ca0
			best_rad = c_rad

	return {
		"rad": best_rad,
		"a0": best_a0,
		"a1": best_a0 + span_rad,
		"body_r": maxf(max_prop_r, outer_frame_r),
		"end_reach": max_prop_r,
		"is_asym": false
	}


func _dial_chain_rz_scale(nodes_d: Dictionary, cid: String, dial_nid: String, replace_dial_rz_deg: float, stage_sc: float) -> Vector3:
	var rz_deg: float = 0.0
	var sx: float = stage_sc
	var sy: float = stage_sc
	var cur: String = cid
	var guard: int = 0
	while cur != "" and nodes_d.has(cur) and guard < 8:
		guard += 1
		var rec: Dictionary = nodes_d[cur]
		var rot_v: Vector3 = rec.get("rot_deg", Vector3.ZERO)
		var sc_v: Vector3 = rec.get("scale", Vector3.ONE)
		rz_deg += replace_dial_rz_deg if cur == dial_nid else rot_v.z
		sx *= absf(sc_v.x)
		sy *= absf(sc_v.y)
		cur = str(rec.get("parent", ""))
	return Vector3(deg_to_rad(rz_deg), sx, sy)


func _raw_shape_half_extents(rec: Dictionary) -> Vector2:
	var shape: String = str(rec.get("shape", "box"))
	var sz_raw: Variant = rec.get("size", [])
	var sz: Array = sz_raw if sz_raw is Array else []
	var rot_v: Vector3 = rec.get("rot_deg", Vector3.ZERO)
	match shape:
		"box":
			return Vector2(_arr_f(sz, 0, 48.0) * 0.5, _arr_f(sz, 1, 48.0) * 0.5)
		"oval":
			return Vector2(_arr_f(sz, 0, 24.0), _arr_f(sz, 1, 24.0))
		"cyl":
			var cr: float = maxf(_arr_f(sz, 0, 18.0), _arr_f(sz, 1, 18.0))
			var ch: float = _arr_f(sz, 2, 48.0) * 0.5
			var rx_rad: float = deg_to_rad(rot_v.x)
			var proj_y: float = cr * absf(sin(rx_rad)) + ch * absf(cos(rx_rad))
			return Vector2(cr, maxf(proj_y, minf(cr, ch)))
		"cone":
			return Vector2(_arr_f(sz, 0, 24.0), _arr_f(sz, 1, 48.0) * 0.5)
		"capsule":
			return Vector2(_arr_f(sz, 0, 12.0), _arr_f(sz, 1, 48.0) * 0.5)
		"torus":
			var in_r: float = _arr_f(sz, 0, 14.0)
			var out_r: float = _arr_f(sz, 1, 36.0)
			var tube_r: float = maxf(4.0, (out_r - in_r) * 0.52)
			return Vector2(out_r, maxf(tube_r, out_r * absf(cos(deg_to_rad(rot_v.x)))))
		"heart":
			var u: float = _arr_f(sz, 0, 24.0) * 0.92
			return Vector2(u, u)
		"star":
			return Vector2(_arr_f(sz, 0, 24.0), _arr_f(sz, 1, 24.0))
		"card":
			return Vector2(_arr_f(sz, 0, 80.0) * 0.5, _arr_f(sz, 1, 60.0) * 0.5)
	return Vector2(20.0, 20.0)


func _arr_f(arr: Array, idx: int, fallback: float) -> float:
	if idx >= 0 and idx < arr.size():
		return float(arr[idx])
	return fallback


func _fit_dial_radius_in_bounds(center_p: Vector2, a0: float, a1: float, want_r: float, bounds: Rect2) -> float:
	var pad: float = 18.0
	var max_r: float = want_r
	for k in range(11):
		var ang: float = lerpf(a0, a1, float(k) / 10.0)
		var cx: float = cos(ang)
		var sy: float = sin(ang)
		if cx > 0.05:
			max_r = minf(max_r, (bounds.end.x - pad - center_p.x) / cx)
		elif cx < -0.05:
			max_r = minf(max_r, (center_p.x - (bounds.position.x + pad)) / (-cx))
		if sy > 0.05:
			max_r = minf(max_r, (bounds.end.y - pad - center_p.y) / sy)
		elif sy < -0.05:
			max_r = minf(max_r, (center_p.y - (bounds.position.y + pad)) / (-sy))
	return clampf(max_r, 32.0, want_r)


func _eval_dial_arc_bounds_clearance(center_p: Vector2, rad: float, a0: float, a1: float, bounds: Rect2) -> float:
	var min_c: float = 1e9
	for k in range(9):
		var ang: float = lerpf(a0, a1, float(k) / 8.0)
		var pt: Vector2 = center_p + Vector2(cos(ang), sin(ang)) * rad
		min_c = minf(min_c, pt.x - 16.0 - bounds.position.x)
		min_c = minf(min_c, bounds.end.x - (pt.x + 16.0))
		min_c = minf(min_c, pt.y - 16.0 - bounds.position.y)
		min_c = minf(min_c, bounds.end.y - (pt.y + 16.0))
	return min_c


func _eval_dial_arc_supports_clearance(center_p: Vector2, rad: float, a0: float, a1: float, supports: Array[Rect2]) -> float:
	if supports.is_empty():
		return 64.0
	var min_c: float = 1e9
	for k in range(9):
		var ang: float = lerpf(a0, a1, float(k) / 8.0)
		var pt: Vector2 = center_p + Vector2(cos(ang), sin(ang)) * rad
		for rect in supports:
			min_c = minf(min_c, _point_rect_clearance(pt, rect) - 9.0)
	return min_c


func _dial_draw_grasp_handle(
	h, pos: Vector2, rad_h: float, ring_col: Color,
	t: float, motion: bool, strong: bool, start_pulse: float = 0.0
) -> void:
	# 统一暖金起手抓握环（摒弃旧红白靶心）：与拖/推/连同源三层描边 + 外扩暖金涟漪，移动时起点始终明确
	var pulse: float = (sin(t * 3.8) * 0.5 + 0.5) if motion else 0.82
	var r_now: float = rad_h + (1.8 * pulse if motion else 0.8)
	if motion:
		var rip_u: float = fmod(t * 0.70, 1.0)
		var rip_r: float = rad_h + 3.0 + 11.5 * rip_u
		var rip_a: float = (1.0 - rip_u) * (0.78 if (strong or start_pulse > 0.30) else 0.56)
		h.draw_arc(pos, rip_r, 0.0, TAU, 28, Color(C_GUIDE_OUTLINE, 0.44 * rip_a), 4.6, true)
		h.draw_arc(pos, rip_r, 0.0, TAU, 28, Color(ring_col, rip_a), 2.6, true)
	else:
		# 禁动效态保留清晰暖金外光环，确保起手位置一眼锁定
		var static_r: float = r_now + 4.8
		h.draw_arc(pos, static_r, 0.0, TAU, 28, Color(C_GUIDE_OUTLINE, 0.44), 4.4, true)
		h.draw_arc(pos, static_r, 0.0, TAU, 28, Color(ring_col, 0.82), 2.4, true)

	_draw_soft_dot(h, pos, maxf(6.0, rad_h - 1.0), Color(C_GUIDE_WHITE, 0.24))
	_draw_soft_dot(h, pos, maxf(5.0, rad_h - 2.5), Color(ring_col, 0.28 + 0.14 * pulse))
	_draw_cached_ring(h, pos, r_now, rad_h, 9.2, 6.0, 3.4, 0.90, 0.98, ring_col, 1.0, 0, 0.0, 0.0)
	_draw_soft_dot(h, pos, maxf(3.8, rad_h * 0.33), Color(C_GUIDE_OUTLINE, 0.78))
	_draw_soft_dot(h, pos, maxf(2.5, rad_h * 0.22), C_GUIDE_WHITE)
	if strong or start_pulse > 0.35:
		_draw_sparkle(h, pos + Vector2(r_now * 0.72, -r_now * 0.72), 7.6 + (1.8 * pulse if motion else 0.0), C_GUIDE_WHITE)


func _draw_dial_clean_arc(
	h, center_p: Vector2, rad: float, a0: float, a1: float, a_cur: float,
	is_asym: bool, end_reach: float, main_col: Color,
	t: float, motion: bool, strong: bool, start_pulse: float = 0.0
) -> Dictionary:
	var segs: int = 32
	var a_span: float = a1 - a0
	var abs_span: float = absf(a_span)
	var sgn: float = 1.0 if a_span >= 0.0 else -1.0
	var pulse: float = (sin(t * 3.8) * 0.5 + 0.5) if motion else 0.78

	# 与拖/推/连统一的暖金三层轨道粗细比例，饱满清晰不发糊
	var size_k: float = clampf((rad - 44.0) / 56.0, 0.0, 1.0)
	var w_out: float = lerpf(10.8, 11.8, size_k)
	var w_mid: float = lerpf(7.2, 7.8, size_k)
	var w_core: float = lerpf(4.4, 4.8, size_k)
	var arr_sz: float = lerpf(11.0, 12.6, size_k)
	var handle_r: float = lerpf(13.0, 14.8, size_k)

	var start_pt: Vector2 = center_p + Vector2(cos(a0), sin(a0)) * rad
	var end_pt: Vector2 = center_p + Vector2(cos(a1), sin(a1)) * rad
	var turned_past_start: bool = absf(a_cur - a0) > minf(0.10, abs_span * 0.14)
	var handle_ang: float = a_cur if turned_past_start else a0
	var handle_pt: Vector2 = center_p + Vector2(cos(handle_ang), sin(handle_ang)) * rad

	# 仅扣除抓握环半宽与箭头所需弧度，让弧身充分舒展且严格落在 [a0, a1]
	var start_trim: float = minf(maxf(4.0, handle_r - 1.0) / maxf(rad, 32.0), abs_span * 0.20)
	var end_trim: float = minf((arr_sz * 1.02) / maxf(rad, 32.0), abs_span * 0.24)
	var a_arc0: float = a0 + sgn * start_trim
	var a_arc1: float = a1 - sgn * end_trim

	# 0. 非对称操作端暖金径向牵引小耳（从镜口/指针尖端外缘牵向起手抓握环，一眼看清拨这里可带动目标）
	if abs_span > 0.12 and is_asym:
		var cur_dir: Vector2 = Vector2(cos(handle_ang), sin(handle_ang))
		var ear_in: float = end_reach + 3.5
		var ear_out: float = rad - handle_r - 1.5
		if (ear_out - ear_in) >= 4.0:
			var ep0: Vector2 = center_p + cur_dir * ear_in
			var ep1: Vector2 = center_p + cur_dir * ear_out
			_draw_line(h, [ep0, ep1], Color(C_GUIDE_OUTLINE, 0.80), 6.2, true)
			_draw_line(h, [ep0, ep1], Color(C_GUIDE_WHITE, 0.96), 3.6, true)
			_draw_line(h, [ep0, ep1], Color(C_GUIDE_GOLD, 0.96), 1.8, true)
			_draw_soft_dot(h, ep0, 4.4, Color(C_GUIDE_OUTLINE, 0.84))
			_draw_soft_dot(h, ep0, 2.8, C_GUIDE_WHITE)

	# 1. 清晰利落的统一暖金三层圆弧（去除发糊内带，深暖棕外描边 + 暖白衬 + 饱满暖金芯）
	if absf(a_arc1 - a_arc0) > 0.04:
		h.draw_arc(center_p, rad, a_arc0, a_arc1, segs, Color(C_GUIDE_GOLD, 0.14), w_out + 3.2, true)
		h.draw_arc(center_p, rad, a_arc0, a_arc1, segs, Color(C_GUIDE_OUTLINE, 0.90), w_out, true)
		h.draw_arc(center_p, rad, a_arc0, a_arc1, segs, Color(C_GUIDE_WHITE, 0.96), w_mid, true)
		h.draw_arc(center_p, rad, a_arc0, a_arc1, segs, Color(C_GUIDE_GOLD, 0.98), w_core, true)

		# 已转进度薄荷亮弧
		if absf(a_cur - a0) > start_trim + 0.02:
			var a_prog_end: float = a_cur if absf(a_cur - a0) <= absf(a_arc1 - a0) else a_arc1
			h.draw_arc(center_p, rad, a_arc0, a_prog_end, segs, C_MINT, w_core + 0.8, true)

		# 动静双态均在中段绘制切向暖金小箭，与末端大箭头呼应，强化圆弧旋转走向识别
		var stem_len: float = absf(a_arc1 - a_arc0) * rad
		if stem_len >= 46.0:
			var mid_a: float = lerpf(a_arc0, a_arc1, 0.50)
			var mid_p: Vector2 = center_p + Vector2(cos(mid_a), sin(mid_a)) * rad
			var mid_t: Vector2 = Vector2(-sin(mid_a) * sgn, cos(mid_a) * sgn).normalized()
			_draw_dir_chevron(h, mid_p, mid_t, 8.2, C_GUIDE_GOLD.lerp(C_GUIDE_WHITE, 0.12 * pulse), 3.4)

	# 2. 末端实心暖金方向大箭头（尖端精准落于允许终角 a1，无缝衔接弧身）
	var arr_dir_ang: float = lerpf(a_arc1, a1, 0.5)
	var tangent: Vector2 = Vector2(-sin(arr_dir_ang) * sgn, cos(arr_dir_ang) * sgn).normalized()
	var arr_call_tip: Vector2 = end_pt - tangent * (arr_sz * 0.25)
	_draw_filled_arrow(h, arr_call_tip, tangent, arr_sz, C_GUIDE_GOLD)

	# 3. 沿弧柔光流珠（动态态强化顺弧方向感）
	if motion and absf(a_arc1 - a_arc0) > 0.10:
		var flow_u: float = fmod(t * 0.74, 1.0)
		var fa_start: float = a_cur if turned_past_start else a_arc0
		if (a_arc1 - fa_start) * sgn > 0.08:
			var fa: float = lerpf(fa_start, a_arc1, flow_u)
			var fp: Vector2 = center_p + Vector2(cos(fa), sin(fa)) * rad
			_draw_soft_dot(h, fp, 5.2, Color(C_GUIDE_OUTLINE, 0.54))
			_draw_soft_dot(h, fp, 3.2, C_GUIDE_WHITE)

	# 4. 醒目暖金起手抓握环（最后置顶绘制，视觉重心一眼锁定起点且移动时持续保留）
	if turned_past_start:
		_draw_soft_dot(h, start_pt, 6.8, C_GUIDE_OUTLINE)
		_draw_soft_dot(h, start_pt, 5.0, C_GUIDE_WHITE)
		_draw_soft_dot(h, start_pt, 3.3, C_MINT)
	_dial_draw_grasp_handle(h, handle_pt, handle_r, main_col, t, motion, strong, start_pulse)

	return {
		"a_arc0": a_arc0,
		"a_arc1": a_arc1,
		"start_pt": start_pt,
		"handle_ang": handle_ang,
		"handle_pt": handle_pt,
		"handle_r": handle_r,
		"end_pt": end_pt,
		"arrow_tip": end_pt,
		"arc_half_w": w_out * 0.5
	}


func _eval_ellipse_pt(ell_c: Vector2, rx: float, ry: float, ang: float) -> Vector2:
	return ell_c + Vector2(cos(ang) * rx, sin(ang) * ry)


func _eval_ellipse_tangent(rx: float, ry: float, ang: float, da_sgn: float) -> Vector2:
	var tv: Vector2 = Vector2(-sin(ang) * rx * da_sgn, cos(ang) * ry * da_sgn)
	if tv.length_squared() < 0.0001:
		return Vector2(da_sgn, 0.0)
	return tv.normalized()


func _draw_dial_y_arc(h, y_cfg: Dictionary, prog: float, main_col: Color, t: float, motion: bool, strong: bool, start_pulse: float = 0.0) -> Dictionary:
	var ell_c: Vector2 = y_cfg["ell_c"]
	var rx: float = float(y_cfg["rx"])
	var ry: float = float(y_cfg["ry"])
	var a0: float = float(y_cfg["a0"])
	var a1: float = float(y_cfg["a1"])
	var a_cur: float = lerpf(a0, a1, prog)
	var da: float = a1 - a0
	var da_sgn: float = 1.0 if da >= 0.0 else -1.0
	var abs_da: float = absf(da)
	var pulse: float = (sin(t * 3.8) * 0.5 + 0.5) if motion else 0.78

	var handle_r: float = 13.4
	var arr_sz: float = 11.4
	var start_pt: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, a0)
	var end_pt: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, a1)
	var turned_past_start: bool = absf(a_cur - a0) > minf(0.10, abs_da * 0.14)
	var handle_ang: float = a_cur if turned_past_start else a0
	var handle_pt: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, handle_ang)

	var start_trim: float = minf(maxf(4.0, handle_r - 1.0) / maxf(rx, 34.0), abs_da * 0.20)
	var end_trim: float = minf((arr_sz * 1.02) / maxf(rx, 34.0), abs_da * 0.24)
	var a_arc0: float = a0 + da_sgn * start_trim
	var a_arc1: float = a1 - da_sgn * end_trim

	var segs: int = 22
	var arc_pts: Array = []
	for k in range(segs + 1):
		var ang: float = lerpf(a_arc0, a_arc1, float(k) / float(segs))
		arc_pts.append(_eval_ellipse_pt(ell_c, rx, ry, ang))

	if arc_pts.size() >= 2:
		_draw_line(h, arc_pts, Color(C_GUIDE_GOLD, 0.14), 14.2, true)
		_draw_line(h, arc_pts, Color(C_GUIDE_OUTLINE, 0.90), 11.0, true)
		_draw_line(h, arc_pts, Color(C_GUIDE_WHITE, 0.96), 7.4, true)
		_draw_line(h, arc_pts, Color(C_GUIDE_GOLD, 0.98), 4.6, true)

		if absf(a_cur - a0) > start_trim + 0.02:
			var a_prog_end: float = a_cur if absf(a_cur - a0) <= absf(a_arc1 - a0) else a_arc1
			var prog_pts: Array = []
			for pk in range(13):
				var pang: float = lerpf(a_arc0, a_prog_end, float(pk) / 12.0)
				prog_pts.append(_eval_ellipse_pt(ell_c, rx, ry, pang))
			_draw_line(h, prog_pts, C_MINT, 5.4, true)

		if absf(a_arc1 - a_arc0) * rx >= 44.0:
			var mid_ay: float = lerpf(a_arc0, a_arc1, 0.50)
			var mid_py: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, mid_ay)
			var mid_ty: Vector2 = _eval_ellipse_tangent(rx, ry, mid_ay, da_sgn)
			_draw_dir_chevron(h, mid_py, mid_ty, 8.0, C_GUIDE_GOLD.lerp(C_GUIDE_WHITE, 0.12 * pulse), 3.4)

	var tang: Vector2 = _eval_ellipse_tangent(rx, ry, lerpf(a_arc1, a1, 0.5), da_sgn)
	var arr_call_tip: Vector2 = end_pt - tang * (arr_sz * 0.25)
	_draw_filled_arrow(h, arr_call_tip, tang, arr_sz, C_GUIDE_GOLD)

	if motion and absf(a_arc1 - a_arc0) > 0.10:
		var flow_u: float = fmod(t * 0.74, 1.0)
		var fa_start: float = a_cur if turned_past_start else a_arc0
		if (a_arc1 - fa_start) * da_sgn > 0.08:
			var fa: float = lerpf(fa_start, a_arc1, flow_u)
			var fp: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, fa)
			_draw_soft_dot(h, fp, 5.2, Color(C_GUIDE_OUTLINE, 0.54))
			_draw_soft_dot(h, fp, 3.2, C_GUIDE_WHITE)

	if turned_past_start:
		_draw_soft_dot(h, start_pt, 6.6, C_GUIDE_OUTLINE)
		_draw_soft_dot(h, start_pt, 4.8, C_GUIDE_WHITE)
		_draw_soft_dot(h, start_pt, 3.2, C_MINT)
	_dial_draw_grasp_handle(h, handle_pt, handle_r, main_col, t, motion, strong, start_pulse)

	return {
		"a_arc0": a_arc0,
		"a_arc1": a_arc1,
		"start_pt": start_pt,
		"handle_ang": handle_ang,
		"handle_pt": handle_pt,
		"handle_r": handle_r,
		"end_pt": end_pt,
		"arrow_tip": end_pt,
		"a_cur": a_cur
	}


func _dial_wrist_tilt(wrist_dir: Vector2, flip_x: bool) -> float:
	# 按小手纹理实际掌心/袖口局部质心（偏 +X 约 16°）反推精准旋转角，杜绝掌心意外擦撞弧线
	var sx: float = -1.0 if flip_x else 1.0
	var local_w_ang: float = atan2(0.96, 0.28 * sx)
	return wrapf(atan2(wrist_dir.y, wrist_dir.x) - local_w_ang, -PI, PI)


func _dial_tilt_posture_bonus(tilt: float) -> float:
	# 严格偏好自然正立与平缓侧指，杜绝倒置白手套
	var abs_t: float = absf(wrapf(tilt, -PI, PI))
	if abs_t <= 0.72:
		return 10.0
	if abs_t <= 1.08:
		return 6.5
	if abs_t <= 1.28:
		return 2.5
	return -40.0


func _build_dial_z_hand_candidates(out_n: Vector2, tang: Vector2, base_pad: float) -> Array:
	# 仅生成严格不倒置的自然手势候选（手腕 y >= 0.08，|tilt| <= 1.28），兼顾食指尖直指与圆弧外侧避让
	var cands: Array = []
	var push_low: Vector2 = (out_n * 0.30 - tang * 0.80 + Vector2(0.0, 0.52)).normalized()
	var lead_low: Vector2 = (out_n * 0.30 + tang * 0.80 + Vector2(0.0, 0.52)).normalized()
	var dir_specs: Array = [
		{"dir": Vector2(0.44, 0.90).normalized(), "bonus": 9.5},
		{"dir": Vector2(-0.44, 0.90).normalized(), "bonus": 9.0},
		{"dir": Vector2(0.76, 0.65).normalized(), "bonus": 8.2},
		{"dir": Vector2(-0.76, 0.65).normalized(), "bonus": 7.8},
		{"dir": Vector2(0.93, 0.36).normalized(), "bonus": 6.4},
		{"dir": Vector2(-0.93, 0.36).normalized(), "bonus": 6.0},
		{"dir": Vector2(0.99, 0.14).normalized(), "bonus": 4.2},
		{"dir": Vector2(-0.99, 0.14).normalized(), "bonus": 3.8}
	]
	if push_low.y >= 0.10:
		dir_specs.append({"dir": push_low, "bonus": 8.8})
	if lead_low.y >= 0.10:
		dir_specs.append({"dir": lead_low, "bonus": 6.8})

	var pad_opts: Array[float] = [base_pad, base_pad + 4.5]
	var flip_opts: Array[bool] = [false, true]
	var out_ang: float = atan2(out_n.y, out_n.x)

	for spec_raw in dir_specs:
		var spec: Dictionary = spec_raw
		var wd: Vector2 = spec["dir"]
		var base_b: float = float(spec["bonus"])
		for fx in flip_opts:
			var tilt_v: float = _dial_wrist_tilt(wd, fx)
			if absf(tilt_v) > 1.28:
				continue
			# 食指指向向量与弧外偏移：优先沿食指反方向（尖端直指抓手/弧线），高顶弧补充外法向偏移防侵弧
			var finger_dir: Vector2 = Vector2(sin(tilt_v), -cos(tilt_v))
			var back_dir: Vector2 = -finger_dir
			var aim_dirs: Array[Vector2] = [back_dir]
			if back_dir.dot(out_n) < 0.25:
				aim_dirs.append((out_n * 0.72 + back_dir * 0.28).normalized())
			var rel_tilt: float = wrapf(tilt_v - (out_ang - PI * 0.5), -PI, PI)
			for p_idx in range(pad_opts.size()):
				var pv: float = pad_opts[p_idx]
				var p_pen: float = 0.0 if p_idx == 0 else -1.8
				for a_idx in range(aim_dirs.size()):
					var adir: Vector2 = aim_dirs[a_idx]
					var aim_b: float = 2.0 if a_idx == 0 else 0.0
					cands.append({
						"pad": pv,
						"off_dir": adir,
						"use_out_n": a_idx > 0,
						"tilt": tilt_v,
						"rel_tilt": rel_tilt,
						"flip": fx,
						"base_bonus": base_b + p_pen + aim_b,
						"bonus": base_b + p_pen + aim_b + _dial_tilt_posture_bonus(tilt_v)
					})
	return cands


func _paint_dial_z_hand(
	h, g, center_p: Vector2, rad: float, a_start: float, a_end: float, prop_body_r: float,
	arc_geom: Dictionary, sub_circles: Array, hand_obstacles: Array[Rect2], hand_safe: Rect2,
	motion: bool, demo_boost: bool, cyc_d: Vector4
) -> void:
	var a_arc1: float = float(arc_geom["a_arc1"])
	var handle_ang: float = float(arc_geom["handle_ang"])
	var handle_pt: Vector2 = arc_geom["handle_pt"]
	var handle_r: float = float(arc_geom["handle_r"])
	var arrow_tip: Vector2 = arc_geom["arrow_tip"]
	var arc_hw: float = float(arc_geom["arc_half_w"])
	var sgn: float = 1.0 if a_end >= a_start else -1.0

	var u_span_start: float = handle_ang
	var u_span_end: float = lerpf(handle_ang, a_arc1, 0.86) if (a_arc1 - handle_ang) * sgn > 0.04 else handle_ang

	# 保护目标本体、末端箭头与圆弧，同时放宽起手抓手边缘避让让食指尖自然搭在起手环外缘
	var avoid_d: Array = [
		{"c": handle_pt, "r": handle_r * 0.55},
		{"c": arrow_tip, "r": 13.5},
		{"c": center_p, "r": minf(prop_body_r, maxf(18.0, rad - 8.0))}
	]
	for sc_raw in sub_circles:
		avoid_d.append(sc_raw)
	for k in range(9):
		var ka: float = lerpf(a_start, a_end, float(k) / 8.0)
		avoid_d.append({"c": center_p + Vector2(cos(ka), sin(ka)) * rad, "r": arc_hw})

	var alpha_h: float = (0.96 if demo_boost else 0.90) * cyc_d.z
	var handle_pad: float = handle_r + 1.5

	if not motion:
		# 禁动效静帧：优先直指暖金起手抓握环，一眼锁定拨动起点与弧线走向
		var static_us: Array[float] = [0.0, 0.12, 0.24, 0.38]
		var best_score: float = -1e9
		var best_tip: Vector2 = _clamp_hand_tip(handle_pt + Vector2(handle_pad, handle_pad * 0.5), g)
		var best_tilt: float = -0.45
		var best_flip: bool = false
		for si in range(static_us.size()):
			var su: float = static_us[si]
			var sa: float = lerpf(u_span_start, u_span_end, su)
			var arc_p: Vector2 = center_p + Vector2(cos(sa), sin(sa)) * rad
			var out_n: Vector2 = Vector2(cos(sa), sin(sa))
			var tang: Vector2 = Vector2(-sin(sa) * sgn, cos(sa) * sgn).normalized()
			var base_p: float = handle_pad if si == 0 else maxf(12.0, arc_hw + 6.0)
			var cands: Array = _build_dial_z_hand_candidates(out_n, tang, base_p)
			var pos_pref: float = 10.0 if si == 0 else (3.5 if si == 1 else (1.5 if si == 2 else 0.0))
			for cand_raw in cands:
				var cand: Dictionary = cand_raw
				var c_pad: float = float(cand["pad"])
				var c_off_dir: Vector2 = cand["off_dir"]
				var c_tilt: float = float(cand["tilt"])
				var c_flip: bool = bool(cand["flip"])
				var tp: Vector2 = arc_p + c_off_dir * c_pad
				var clr: float = _eval_hand_clearance(tp, c_tilt, c_flip, avoid_d, hand_obstacles, hand_safe)
				var sc_val: float = minf(clr, 18.0) * 3.0 + (220.0 if clr >= 0.0 else (clr * 4.5)) + float(cand["bonus"]) + pos_pref
				if sc_val > best_score:
					best_score = sc_val
					best_tip = tp
					best_tilt = c_tilt
					best_flip = c_flip
		_draw_guide_hand(h, _clamp_hand_tip(best_tip, g), "turn", 0.58, best_tilt, alpha_h, best_flip)
		return

	# 动态示范：统一 30% 起始清晰停留按下，再顺沿圆弧平滑拨向箭头并带轻柔弧轨尾迹
	var du: float = cyc_d.x
	var press_d: float = cyc_d.y

	var ha_mid: float = (u_span_start + u_span_end) * 0.5
	var mid_out: Vector2 = Vector2(cos(ha_mid), sin(ha_mid))
	var mid_tang: Vector2 = Vector2(-sin(ha_mid) * sgn, cos(ha_mid) * sgn).normalized()
	var dyn_cands: Array = _build_dial_z_hand_candidates(mid_out, mid_tang, handle_pad)
	var sample_angles: Array[float] = [u_span_start, ha_mid, u_span_end]
	# 优先评估稳态正立滑行（永不翻转）；较大弧度再补充受控随弧微转，且任一相位超 ±73° 一律拒绝
	var follow_modes: Array[bool] = [false]
	if absf(u_span_end - u_span_start) >= deg_to_rad(55.0):
		follow_modes.append(true)

	var best_dyn_score: float = -1e9
	var best_pad: float = handle_pad
	var best_off_dir: Vector2 = Vector2(0.75, 0.66).normalized()
	var best_use_out: bool = false
	var best_rel_tilt: float = 0.0
	var best_fixed_tilt: float = -0.45
	var best_follow_ang: bool = false
	var best_dyn_flip: bool = false

	for cand_raw in dyn_cands:
		var cand: Dictionary = cand_raw
		var c_pad: float = float(cand["pad"])
		var c_off_dir: Vector2 = cand["off_dir"]
		var c_use_out: bool = bool(cand["use_out_n"])
		var c_rel: float = float(cand["rel_tilt"])
		var c_fix: float = float(cand["tilt"])
		var c_flip: bool = bool(cand["flip"])
		var c_base_b: float = float(cand["base_bonus"])
		for fmode in follow_modes:
			var worst_c: float = 1e9
			var worst_posture: float = 1e9
			var inverted: bool = false
			for sa in sample_angles:
				var sa_tilt: float = wrapf((sa - PI * 0.5) + c_rel, -PI, PI) if fmode else c_fix
				if absf(sa_tilt) > 1.28:
					inverted = true
					break
				var sa_out: Vector2 = Vector2(cos(sa), sin(sa))
				var sa_fdir: Vector2 = Vector2(sin(sa_tilt), -cos(sa_tilt))
				var sa_dir: Vector2 = (sa_out * 0.72 - sa_fdir * 0.28).normalized() if c_use_out else (-sa_fdir if fmode else c_off_dir)
				var sp: Vector2 = center_p + sa_out * rad + sa_dir * c_pad
				var clr: float = _eval_hand_clearance(sp, sa_tilt, c_flip, avoid_d, hand_obstacles, hand_safe)
				worst_c = minf(worst_c, clr)
				worst_posture = minf(worst_posture, _dial_tilt_posture_bonus(sa_tilt))
			if inverted:
				continue
			var mode_b: float = 2.5 if not fmode else 0.0
			var sc_val: float = minf(worst_c, 16.0) * 3.0 + (200.0 if worst_c >= 0.0 else (worst_c * 4.5)) + c_base_b + worst_posture + mode_b
			if sc_val > best_dyn_score:
				best_dyn_score = sc_val
				best_pad = c_pad
				best_off_dir = c_off_dir
				best_use_out = c_use_out
				best_rel_tilt = c_rel
				best_fixed_tilt = c_fix
				best_follow_ang = fmode
				best_dyn_flip = c_flip

	var ha_now: float = lerpf(u_span_start, u_span_end, du)
	var tilt_now: float = wrapf((ha_now - PI * 0.5) + best_rel_tilt, -PI, PI) if best_follow_ang else best_fixed_tilt
	var now_out: Vector2 = Vector2(cos(ha_now), sin(ha_now))
	var now_fdir: Vector2 = Vector2(sin(tilt_now), -cos(tilt_now))
	var now_dir: Vector2 = (now_out * 0.72 - now_fdir * 0.28).normalized() if best_use_out else (-now_fdir if best_follow_ang else best_off_dir)
	var hand_tip: Vector2 = _clamp_hand_tip(center_p + now_out * rad + now_dir * best_pad, g)
	if du > 0.08 and du < 0.94 and absf(u_span_end - u_span_start) * rad >= 26.0:
		for tk in range(1, 3):
			var tu: float = maxf(0.0, du - float(tk) * 0.09)
			var ta_ang: float = lerpf(u_span_start, u_span_end, tu)
			var tp: Vector2 = center_p + Vector2(cos(ta_ang), sin(ta_ang)) * rad
			var ta: float = (1.0 - float(tk) * 0.30) * alpha_h
			_draw_soft_dot(h, tp, 4.6 - float(tk) * 0.8, Color(C_GUIDE_OUTLINE, 0.38 * ta))
			_draw_soft_dot(h, tp, 3.0 - float(tk) * 0.6, Color(C_GUIDE_WHITE, 0.90 * ta))
	_draw_guide_hand(h, hand_tip, "turn", press_d, tilt_now, alpha_h, best_dyn_flip)


func _paint_dial_y_hand(
	h, g, y_cfg: Dictionary, y_geom: Dictionary, sub_circles: Array,
	hand_obstacles: Array[Rect2], hand_safe: Rect2, motion: bool, demo_boost: bool, cyc_d: Vector4
) -> void:
	var ell_c: Vector2 = y_cfg["ell_c"]
	var rx: float = float(y_cfg["rx"])
	var ry: float = float(y_cfg["ry"])
	var sgn: float = float(y_cfg["sgn"])
	var use_top: bool = bool(y_cfg["use_top"])
	var a_arc0: float = float(y_geom["a_arc0"])
	var a_arc1: float = float(y_geom["a_arc1"])
	var handle_ang: float = float(y_geom["handle_ang"])
	var handle_pt: Vector2 = y_geom["handle_pt"]
	var handle_r: float = float(y_geom["handle_r"])
	var arrow_tip: Vector2 = y_geom["arrow_tip"]

	var du: float = cyc_d.x
	var press_y: float = cyc_d.y
	var alpha_h: float = (0.96 if demo_boost else 0.90) * cyc_d.z

	var da_sgn_y: float = 1.0 if a_arc1 >= a_arc0 else -1.0
	var ua0: float = handle_ang
	var ua1: float = lerpf(handle_ang, a_arc1, 0.86) if (a_arc1 - handle_ang) * da_sgn_y > 0.04 else handle_ang
	var stroke_pts: Array = [
		_eval_ellipse_pt(ell_c, rx, ry, ua0),
		_eval_ellipse_pt(ell_c, rx, ry, (ua0 + ua1) * 0.5),
		_eval_ellipse_pt(ell_c, rx, ry, ua1)
	]

	var avoid_y: Array = [
		{"c": handle_pt, "r": handle_r * 0.55},
		{"c": arrow_tip, "r": 13.5}
	]
	for k in range(7):
		var ka: float = lerpf(a_arc0, a_arc1, float(k) / 6.0)
		avoid_y.append({"c": _eval_ellipse_pt(ell_c, rx, ry, ka), "r": 6.2})
	if use_top:
		for sc_raw in sub_circles:
			avoid_y.append(sc_raw)

	var right_dir: bool = sgn >= 0.0
	var y_cands: Array = []
	if use_top:
		# 顶部弧也使用水平/微下斜自然手势（手腕绝不高于指尖），防止倒立小手
		var side_r: Vector2 = Vector2(0.95, 0.31).normalized()
		var side_l: Vector2 = Vector2(-0.95, 0.31).normalized()
		var flip_opts_y: Array[bool] = [false, true]
		for fx in flip_opts_y:
			var tr: float = _dial_wrist_tilt(side_r, fx)
			if absf(tr) <= 1.28:
				y_cands.append({"off": Vector2(18.0, -4.0), "tilt": tr, "flip": fx, "bonus": 7.0 if not right_dir else 5.0, "need": 0.0})
			var tl: float = _dial_wrist_tilt(side_l, fx)
			if absf(tl) <= 1.28:
				y_cands.append({"off": Vector2(-18.0, -4.0), "tilt": tl, "flip": fx, "bonus": 7.0 if right_dir else 5.0, "need": 0.0})
	if y_cands.is_empty():
		var t_main: float = -0.26 if right_dir else 0.26
		var f_main: Vector2 = Vector2(sin(t_main), -cos(t_main))
		var t_wide: float = -0.52 if right_dir else 0.52
		var f_wide: Vector2 = Vector2(sin(t_wide), -cos(t_wide))
		var y_pad: float = handle_r + 2.0
		y_cands = [
			{"off": -f_main * y_pad, "tilt": t_main, "flip": not right_dir, "bonus": 9.0, "need": 0.0},
			{"off": -f_main * y_pad, "tilt": t_main, "flip": right_dir, "bonus": 6.5, "need": 0.0},
			{"off": -f_main * (y_pad + 4.5), "tilt": t_main, "flip": not right_dir, "bonus": 5.0, "need": 0.0},
			{"off": -f_wide * y_pad, "tilt": t_wide, "flip": not right_dir, "bonus": 4.2, "need": 0.0},
			{"off": -Vector2(sin(-t_wide), -cos(-t_wide)) * y_pad, "tilt": -t_wide, "flip": right_dir, "bonus": 3.0, "need": 0.0}
		]

	var best_y: Dictionary = _pick_stroke_hand_pose(stroke_pts, y_cands, avoid_y, hand_obstacles, hand_safe)
	var hand_p: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, lerpf(ua0, ua1, du))
	var best_off: Vector2 = best_y["off"]
	if motion and du > 0.08 and du < 0.94:
		for tk in range(1, 3):
			var tu: float = maxf(0.0, du - float(tk) * 0.09)
			var tp: Vector2 = _eval_ellipse_pt(ell_c, rx, ry, lerpf(ua0, ua1, tu))
			var ta: float = (1.0 - float(tk) * 0.30) * alpha_h
			_draw_soft_dot(h, tp, 4.6 - float(tk) * 0.8, Color(C_GUIDE_OUTLINE, 0.38 * ta))
			_draw_soft_dot(h, tp, 3.0 - float(tk) * 0.6, Color(C_GUIDE_WHITE, 0.90 * ta))
	_draw_guide_hand(h, _clamp_hand_tip(hand_p + best_off, g), "turn", press_y, float(best_y["tilt"]), alpha_h, bool(best_y["flip"]))


# ==============================================================================
# 九、亲切圆润矢量卡通「引导小手」、通用防压挡求解器与高对比双描边绘图基元
# ==============================================================================

func _bottom_bar_top_y(g) -> float:
	var foot_shift: float = float(g.layout.foot_shift)
	var safe_bot: float = float(g.layout.safe.end.y)
	var max_cy: float = safe_bot - 44.0
	var bar_cy: float = clampf(652.0 + foot_shift, 622.0, max_cy) if max_cy >= 622.0 else (safe_bot - 40.0)
	return bar_cy - 46.0


func _hand_safe_rect(g) -> Rect2:
	var sf: Rect2 = g.layout.safe
	var min_x: float = maxf(sf.position.x + 196.0, 218.0)
	var max_x: float = minf(sf.end.x - 196.0, 1062.0)
	if max_x < min_x + 120.0:
		min_x = sf.position.x + 16.0
		max_x = sf.end.x - 16.0
	var min_y: float = maxf(_step_top_bar_y(g) + 46.0, 110.0)
	var max_y: float = minf(_bottom_bar_top_y(g) - 10.0, 586.0)
	if max_y < min_y + 120.0:
		max_y = min_y + 120.0
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)


func _point_rect_clearance(pt: Vector2, rect: Rect2) -> float:
	var dx: float = maxf(rect.position.x - pt.x, maxf(0.0, pt.x - rect.end.x))
	var dy: float = maxf(rect.position.y - pt.y, maxf(0.0, pt.y - rect.end.y))
	if dx > 0.0 or dy > 0.0:
		return sqrt(dx * dx + dy * dy)
	return -minf(minf(pt.x - rect.position.x, rect.end.x - pt.x), minf(pt.y - rect.position.y, rect.end.y - pt.y))


func _eval_hand_clearance(tip_pos: Vector2, tilt: float, flip_x: bool, avoid_circles: Array, avoid_rects: Array[Rect2], safe_rect: Rect2) -> float:
	# 以 4 枚包络圆精确覆盖食指尖、拇指、掌心与袖口，杜绝任何局部压盖圆圈/箭头/底栏
	var sx: float = -1.0 if flip_x else 1.0
	var discs_pos: Array[Vector2] = [
		tip_pos + Vector2(0.0 * sx, 6.0).rotated(tilt),
		tip_pos + Vector2(-11.0 * sx, 25.0).rotated(tilt),
		tip_pos + Vector2(13.0 * sx, 33.0).rotated(tilt),
		tip_pos + Vector2(11.0 * sx, 47.0).rotated(tilt)
	]
	var discs_r: Array[float] = [8.5, 9.0, 18.5, 12.5]

	var min_clr: float = 1e9
	for i in range(4):
		var dp: Vector2 = discs_pos[i]
		var dr: float = discs_r[i]
		min_clr = minf(min_clr, dp.x - dr - safe_rect.position.x)
		min_clr = minf(min_clr, safe_rect.end.x - (dp.x + dr))
		min_clr = minf(min_clr, dp.y - dr - safe_rect.position.y)
		min_clr = minf(min_clr, safe_rect.end.y - (dp.y + dr))
		for c_raw in avoid_circles:
			var cd: Dictionary = c_raw
			var cc: Vector2 = cd["c"]
			var cr: float = float(cd["r"])
			min_clr = minf(min_clr, dp.distance_to(cc) - (dr + cr))
		for rr in avoid_rects:
			min_clr = minf(min_clr, _point_rect_clearance(dp, rr) - dr)
	return min_clr


func _pick_stroke_hand_pose(stroke_pts: Array, candidates: Array, avoid_circles: Array, avoid_rects: Array[Rect2], safe_rect: Rect2) -> Dictionary:
	var best_score: float = -1e9
	var best_cand: Dictionary = candidates[0]
	for cand_raw in candidates:
		var cand: Dictionary = cand_raw
		var off: Vector2 = cand["off"]
		var tilt: float = float(cand["tilt"])
		var flip: bool = bool(cand["flip"])
		var worst_c: float = 1e9
		for sp_raw in stroke_pts:
			var sp: Vector2 = sp_raw
			var clr: float = _eval_hand_clearance(sp + off, tilt, flip, avoid_circles, avoid_rects, safe_rect)
			worst_c = minf(worst_c, clr)
		var score: float = worst_c
		if worst_c >= float(cand["need"]):
			score += float(cand["bonus"])
		if score > best_score:
			best_score = score
			best_cand = cand
	return best_cand


func _pick_ring_outside_hand_pose(ring_c: Vector2, out_rad: float, away_from: Vector2, avoid_circles: Array, safe_rect: Rect2) -> Dictionary:
	var angles: Array[float] = [
		deg_to_rad(42.0), deg_to_rad(138.0),
		deg_to_rad(-42.0), deg_to_rad(-138.0),
		0.0, PI
	]
	var empty_rects: Array[Rect2] = []
	var best_score: float = -1e9
	var best_res: Dictionary = {
		"tip": ring_c + Vector2(out_rad * 0.74, out_rad * 0.67),
		"tilt": -0.32,
		"flip_x": false,
		"out_dir": Vector2(0.74, 0.67)
	}
	for ang in angles:
		var odir: Vector2 = Vector2(cos(ang), sin(ang))
		var tip_p: Vector2 = ring_c + odir * out_rad
		var rad_tilt: float = ang - PI * 0.5
		var flip_opts: Array[bool] = [false, true]
		for fx in flip_opts:
			var tilt_try: float = (-0.32 if not fx else 0.32) if sin(ang) > 0.35 else rad_tilt
			var clr: float = _eval_hand_clearance(tip_p, tilt_try, fx, avoid_circles, empty_rects, safe_rect)
			var away_bonus: float = minf(tip_p.distance_to(away_from) * 0.06, 12.0)
			var score: float = clr + away_bonus
			if score > best_score:
				best_score = score
				best_res = {"tip": tip_p, "tilt": tilt_try, "flip_x": fx, "out_dir": odir}
	return best_res


func _find_bezier_clear_u(p0: Vector2, p1: Vector2, p2: Vector2, ref_c: Vector2, min_dist: float, from_start: bool) -> float:
	var steps_n: int = 28
	if from_start:
		for k in range(steps_n + 1):
			var u: float = float(k) / float(steps_n)
			if _quad_bezier(p0, p1, p2, u).distance_to(ref_c) >= min_dist:
				return clampf(u, 0.08, 0.45)
		return 0.35
	for k in range(steps_n, -1, -1):
		var u: float = float(k) / float(steps_n)
		if _quad_bezier(p0, p1, p2, u).distance_to(ref_c) >= min_dist:
			return clampf(u, 0.52, 0.92)
	return 0.65


func _clamp_hand_tip(p: Vector2, g) -> Vector2:
	var sf: Rect2 = g.layout.safe
	var min_x: float = maxf(228.0, sf.position.x + 32.0)
	var max_x: float = minf(1042.0, sf.end.x - 32.0)
	if max_x < min_x:
		min_x = sf.position.x + 24.0
		max_x = sf.end.x - 24.0
	var min_y: float = maxf(_step_top_bar_y(g) + 54.0, 114.0)
	var max_y: float = minf(564.0, _bottom_bar_top_y(g) - 46.0)
	if max_y < min_y:
		max_y = min_y
	var out: Vector2 = Vector2(clampf(p.x, min_x, max_x), clampf(p.y, min_y, max_y))
	return _push_out_top_toolbar_corners(out, g, 24.0, 8.0, 10.0, min_x, max_x, min_y, max_y)


func _draw_guide_hand(h, tip_pos: Vector2, posture: String, press_01: float, tilt: float, alpha: float, flip_x: bool = false) -> void:
	if alpha <= 0.05:
		return
	var sc: float = 1.0 - 0.06 * clampf(press_01, 0.0, 1.0)
	var pkey: String = posture if (posture == "pinch" or posture == "turn") else "default"
	var tex: ImageTexture = _get_hand_tex(pkey, flip_x)
	h.draw_set_transform(tip_pos, tilt, Vector2(-sc if flip_x else sc, sc))
	h.draw_texture_rect(tex, _HAND_TEX_RECT, false, Color(1.0, 1.0, 1.0, alpha))
	h.draw_set_transform(Vector2.ZERO)


func _hand_sdf_base(
	px: float, py: float,
	i0x: float, i0y: float, i_abx: float, i_aby: float, i_inv: float,
	t0x: float, t0y: float, t_abx: float, t_aby: float, t_inv: float,
	p4_abx: float, p4_aby: float, p4_inv: float
) -> float:
	var ti: float = clampf(((px - i0x) * i_abx + (py - i0y) * i_aby) * i_inv, 0.0, 1.0)
	var dx: float = px - (i0x + i_abx * ti)
	var dy: float = py - (i0y + i_aby * ti)
	var d: float = sqrt(dx * dx + dy * dy) - 5.8

	var tt: float = clampf(((px - t0x) * t_abx + (py - t0y) * t_aby) * t_inv, 0.0, 1.0)
	dx = px - (t0x + t_abx * tt)
	dy = py - (t0y + t_aby * tt)
	d = minf(d, sqrt(dx * dx + dy * dy) - 5.3)

	dx = px - 10.2
	dy = py - clampf(py, 18.8, 27.0)
	d = minf(d, sqrt(dx * dx + dy * dy) - 5.2)

	dx = px - 18.6
	dy = py - clampf(py, 21.2, 29.0)
	d = minf(d, sqrt(dx * dx + dy * dy) - 4.9)

	var tp: float = clampf(((px - 25.4) * p4_abx + (py - 25.2) * p4_aby) * p4_inv, 0.0, 1.0)
	dx = px - (25.4 + p4_abx * tp)
	dy = py - (25.2 + p4_aby * tp)
	d = minf(d, sqrt(dx * dx + dy * dy) - 4.4)

	dx = px - 10.5
	dy = py - 32.5
	d = minf(d, sqrt(dx * dx + dy * dy) - 14.2)

	dx = px - 15.5
	dy = py - 34.5
	d = minf(d, sqrt(dx * dx + dy * dy) - 11.6)

	dx = px - 11.0
	dy = py - 40.5
	return minf(d, sqrt(dx * dx + dy * dy) - 10.5)


func _get_hand_tex(posture_key: String, flip_x: bool) -> ImageTexture:
	var key: String = "%s_%d" % [posture_key, 1 if flip_x else 0]
	if _hand_tex_cache.has(key):
		return _hand_tex_cache[key]

	var idx_tip: Vector2 = Vector2(0.0, 5.0)
	var thumb_tip: Vector2 = Vector2(-12.5, 25.5)
	if posture_key == "pinch":
		idx_tip = Vector2(1.5, 8.5)
		thumb_tip = Vector2(-8.8, 18.8)
	elif posture_key == "turn":
		idx_tip = Vector2(-1.5, 5.5)
		thumb_tip = Vector2(-11.5, 23.0)

	var i0x: float = idx_tip.x
	var i0y: float = idx_tip.y
	var i_abx: float = 0.5 - i0x
	var i_aby: float = 24.0 - i0y
	var i_inv: float = 1.0 / maxf(0.001, i_abx * i_abx + i_aby * i_aby)

	var t0x: float = thumb_tip.x
	var t0y: float = thumb_tip.y
	var t_abx: float = -1.0 - t0x
	var t_aby: float = 34.5 - t0y
	var t_inv: float = 1.0 / maxf(0.001, t_abx * t_abx + t_aby * t_aby)

	var p4_abx: float = 24.6 - 25.4
	var p4_aby: float = 32.5 - 25.2
	var p4_inv: float = 1.0 / (p4_abx * p4_abx + p4_aby * p4_aby)

	var sh_ox: float = -2.6 if flip_x else 2.6
	var sh_oy: float = 4.4
	var hi_x: float = idx_tip.x - 1.8
	var hi_y: float = idx_tip.y + 2.2

	var w: int = int(roundf(_HAND_TEX_RECT.size.x * _HAND_TEX_SPP))
	var hh: int = int(roundf(_HAND_TEX_RECT.size.y * _HAND_TEX_SPP))
	var inv_spp: float = 1.0 / _HAND_TEX_SPP
	var ox: float = _HAND_TEX_RECT.position.x
	var oy: float = _HAND_TEX_RECT.position.y
	var aa: float = 0.65
	var inv_aa: float = 1.0 / aa
	var aa_half: float = aa * 0.5

	# 透明区预填深暖棕 RGB，避免双线性采样和 mipmap 边缘发黑或发白
	var bytes: PackedByteArray = _make_filled_rgba8(w, hh, 61, 28, 15, 0)

	var sh_r: float = 0.24
	var sh_g: float = 0.11
	var sh_b: float = 0.06
	var out_r: float = C_GUIDE_OUTLINE.r
	var out_g: float = C_GUIDE_OUTLINE.g
	var out_b: float = C_GUIDE_OUTLINE.b
	var fil_r: float = C_GLOVE.r
	var fil_g: float = C_GLOVE.g
	var fil_b: float = C_GLOVE.b
	var bl_r: float = C_GLOVE_BLUSH.r
	var bl_g: float = C_GLOVE_BLUSH.g
	var bl_b: float = C_GLOVE_BLUSH.b
	var fd_r: float = C_GLOVE_FOLD.r
	var fd_g: float = C_GLOVE_FOLD.g
	var fd_b: float = C_GLOVE_FOLD.b
	var cf_r: float = C_CUFF.r
	var cf_g: float = C_CUFF.g
	var cf_b: float = C_CUFF.b
	var ch_r: float = C_CREAM_HI.r
	var ch_g: float = C_CREAM_HI.g
	var ch_b: float = C_CREAM_HI.b
	var hn_r: float = C_HONEY.r
	var hn_g: float = C_HONEY.g
	var hn_b: float = C_HONEY.b

	for py in range(hh):
		var ly: float = oy + (float(py) + 0.5) * inv_spp
		if ly < -6.5 or ly > 61.5:
			continue
		var row_o: int = py * w * 4
		var in_blush_y: bool = absf(ly - 34.0) < 9.2
		var in_fold_y: bool = ly >= 18.5 and ly <= 33.2
		var in_hi_y: bool = absf(ly - hi_y) < 3.1
		var in_cuff_y: bool = ly >= 39.2 and ly <= 54.8
		for px in range(w):
			var lx: float = ox + (float(px) + 0.5) * inv_spp
			if lx < -26.5 or lx > 38.5:
				continue

			var d_base: float = _hand_sdf_base(lx, ly, i0x, i0y, i_abx, i_aby, i_inv, t0x, t0y, t_abx, t_aby, t_inv, p4_abx, p4_aby, p4_inv)
			var d_out: float = d_base - 3.6
			var pr: float = 0.0
			var pg: float = 0.0
			var pb: float = 0.0
			var pa: float = 0.0

			# 1. 柔和投影层（被实心手套完全遮盖时跳过计算）
			if d_base > -aa_half:
				var d_sh: float = _hand_sdf_base(lx - sh_ox, ly - sh_oy, i0x, i0y, i_abx, i_aby, i_inv, t0x, t0y, t_abx, t_aby, t_inv, p4_abx, p4_aby, p4_inv) - 3.2
				if d_sh < aa_half:
					var sa_sh: float = clampf(0.5 - d_sh * inv_aa, 0.0, 1.0) * 0.32
					if sa_sh > 0.001:
						pr = sh_r * sa_sh
						pg = sh_g * sa_sh
						pb = sh_b * sa_sh
						pa = sa_sh

			# 2. 深暖棕外描边 + 奶油白手套主体
			if d_out < aa_half:
				var sa_o: float = clampf(0.5 - d_out * inv_aa, 0.0, 1.0) * 0.94
				if sa_o > 0.001:
					var inv_o: float = 1.0 - sa_o
					pr = out_r * sa_o + pr * inv_o
					pg = out_g * sa_o + pg * inv_o
					pb = out_b * sa_o + pb * inv_o
					pa = sa_o + pa * inv_o

			if d_base < aa_half:
				var sa_f: float = clampf(0.5 - d_base * inv_aa, 0.0, 1.0)
				if sa_f > 0.001:
					var inv_f: float = 1.0 - sa_f
					pr = fil_r * sa_f + pr * inv_f
					pg = fil_g * sa_f + pg * inv_f
					pb = fil_b * sa_f + pb * inv_f
					pa = sa_f + pa * inv_f

			# 3. 掌心腮红
			if in_blush_y and absf(lx - 10.5) < 9.2:
				var d_bl: float = sqrt((lx - 10.5) * (lx - 10.5) + (ly - 34.0) * (ly - 34.0)) - 8.2
				if d_bl < aa_half:
					var sa_bl: float = clampf(0.5 - d_bl * inv_aa, 0.0, 1.0) * 0.75
					if sa_bl > 0.001:
						var inv_bl: float = 1.0 - sa_bl
						pr = bl_r * sa_bl + pr * inv_bl
						pg = bl_g * sa_bl + pg * inv_bl
						pb = bl_b * sa_bl + pb * inv_bl
						pa = sa_bl + pa * inv_bl

			# 4. 三条指缝折痕
			if in_fold_y and lx >= 3.6 and lx <= 24.2:
				var f1x: float = lx - 5.6
				var f1y: float = ly - clampf(ly, 20.5, 28.5)
				var d_fd: float = sqrt(f1x * f1x + f1y * f1y) - 1.0
				var f2x: float = lx - 14.5
				var f2y: float = ly - clampf(ly, 22.0, 29.8)
				d_fd = minf(d_fd, sqrt(f2x * f2x + f2y * f2y) - 1.0)
				var f3x: float = lx - 22.2
				var f3y: float = ly - clampf(ly, 25.2, 31.2)
				d_fd = minf(d_fd, sqrt(f3x * f3x + f3y * f3y) - 0.95)
				if d_fd < aa_half:
					var sa_fd: float = clampf(0.5 - d_fd * inv_aa, 0.0, 1.0) * 0.85
					if sa_fd > 0.001:
						var inv_fd: float = 1.0 - sa_fd
						pr = fd_r * sa_fd + pr * inv_fd
						pg = fd_g * sa_fd + pg * inv_fd
						pb = fd_b * sa_fd + pb * inv_fd
						pa = sa_fd + pa * inv_fd

			# 5. 指尖高光圆点
			if in_hi_y and absf(lx - hi_x) < 3.1:
				var d_hi: float = sqrt((lx - hi_x) * (lx - hi_x) + (ly - hi_y) * (ly - hi_y)) - 2.1
				if d_hi < aa_half:
					var sa_hi: float = clampf(0.5 - d_hi * inv_aa, 0.0, 1.0) * 0.92
					if sa_hi > 0.001:
						var inv_hi: float = 1.0 - sa_hi
						pr = sa_hi + pr * inv_hi
						pg = sa_hi + pg * inv_hi
						pb = sa_hi + pb * inv_hi
						pa = sa_hi + pa * inv_hi

			# 6. 袖口外框 + 珊瑚内填 + 奶油高光 + 蜂蜜金扣
			if in_cuff_y and lx >= -5.8 and lx <= 28.3:
				var cfx: float = lx - clampf(lx, 2.0, 20.5)
				var cfy: float = ly - 47.0
				var cd: float = sqrt(cfx * cfx + cfy * cfy)
				var d_co: float = cd - 6.75
				if d_co < aa_half:
					var sa_co: float = clampf(0.5 - d_co * inv_aa, 0.0, 1.0) * 0.94
					if sa_co > 0.001:
						var inv_co: float = 1.0 - sa_co
						pr = out_r * sa_co + pr * inv_co
						pg = out_g * sa_co + pg * inv_co
						pb = out_b * sa_co + pb * inv_co
						pa = sa_co + pa * inv_co
				var d_cf: float = cd - 4.1
				if d_cf < aa_half:
					var sa_cf: float = clampf(0.5 - d_cf * inv_aa, 0.0, 1.0)
					if sa_cf > 0.001:
						var inv_cf: float = 1.0 - sa_cf
						pr = cf_r * sa_cf + pr * inv_cf
						pg = cf_g * sa_cf + pg * inv_cf
						pb = cf_b * sa_cf + pb * inv_cf
						pa = sa_cf + pa * inv_cf
				var hfx: float = lx - clampf(lx, 4.0, 14.0)
				var hfy: float = ly - 45.2
				var d_ch: float = sqrt(hfx * hfx + hfy * hfy) - 1.1
				if d_ch < aa_half:
					var sa_ch: float = clampf(0.5 - d_ch * inv_aa, 0.0, 1.0) * 0.55
					if sa_ch > 0.001:
						var inv_ch: float = 1.0 - sa_ch
						pr = ch_r * sa_ch + pr * inv_ch
						pg = ch_g * sa_ch + pg * inv_ch
						pb = ch_b * sa_ch + pb * inv_ch
						pa = sa_ch + pa * inv_ch
				var d_bt: float = sqrt((lx - 17.5) * (lx - 17.5) + (ly - 47.2) * (ly - 47.2)) - 2.3
				if d_bt < aa_half:
					var sa_bt: float = clampf(0.5 - d_bt * inv_aa, 0.0, 1.0)
					if sa_bt > 0.001:
						var inv_bt: float = 1.0 - sa_bt
						pr = hn_r * sa_bt + pr * inv_bt
						pg = hn_g * sa_bt + pg * inv_bt
						pb = hn_b * sa_bt + pb * inv_bt
						pa = sa_bt + pa * inv_bt

			if pa > 0.001:
				var inv_pa: float = 255.0 / pa
				var o: int = row_o + px * 4
				bytes[o] = clampi(int(roundf(pr * inv_pa)), 0, 255)
				bytes[o + 1] = clampi(int(roundf(pg * inv_pa)), 0, 255)
				bytes[o + 2] = clampi(int(roundf(pb * inv_pa)), 0, 255)
				bytes[o + 3] = clampi(int(roundf(pa * 255.0)), 0, 255)

	var img: Image = Image.create_from_data(w, hh, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_hand_tex_cache[key] = tex
	return tex


func _draw_tap_target_ring(h, center_p: Vector2, radius: float, main_col: Color, phase: float, motion: bool, boost: bool) -> void:
	var pulse: float = (sin(phase * 3.8) * 0.5 + 0.5) if motion else 0.78
	var r: float = radius + (4.2 * pulse if motion else 1.5)
	if motion:
		var rip_u: float = fmod(phase * 0.68, 1.0)
		var rip_r: float = radius + 6.0 + 18.0 * rip_u
		var rip_a: float = (1.0 - rip_u) * (0.70 if boost else 0.46)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 36, Color(C_GUIDE_OUTLINE, 0.50 * rip_a), 5.6, true)
		h.draw_arc(center_p, rip_r, 0.0, TAU, 36, Color(main_col, rip_a), 3.0, true)

	# 明暗三层高对比点按靶环：深暖棕外框 + 粗暖白衬 + 避让暖金主环（复用双层圆环贴图）
	_draw_cached_ring(h, center_p, r, radius + 2.0, 11.4, 7.6, 4.0, 0.90, 0.98, main_col, 1.0, 0, 0.0, 0.0)

	for k in range(4):
		var ang: float = PI * 0.25 + float(k) * PI * 0.5
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var p_out: Vector2 = center_p + dir * (r + 7.5)
		var p_in: Vector2 = center_p + dir * (r - 2.0)
		_draw_line(h, [p_out, p_in], Color(C_GUIDE_OUTLINE, 0.90), 6.4, true)
		_draw_line(h, [p_out, p_in], C_GUIDE_WHITE, 3.0, true)


func _draw_double_breath_ring(h, center_p: Vector2, radius: float, col: Color, phase: float, motion: bool, strong: bool) -> void:
	var pulse: float = (sin(phase * 3.6) * 0.5 + 0.5) if motion else 0.78
	var r: float = radius + (3.8 * pulse if motion else 1.5)
	var a: float = 0.88 + 0.12 * pulse if strong else 0.82 + 0.16 * pulse
	_draw_cached_ring(h, center_p, r, radius + 2.0, 10.8, 7.0, 3.8, 0.88, 0.98, col, a, 0, 0.0, 0.0)
	if strong:
		_draw_sparkle(h, center_p + Vector2(r * 0.74, -r * 0.74), 9.0 + (2.4 * pulse if motion else 0.0), C_GUIDE_WHITE)


func _draw_compact_breath_ring(h, center_p: Vector2, radius: float, col: Color, phase: float, motion: bool, strong: bool) -> void:
	# 精巧低遮挡高对比环（专用于 sweep 与 dial 中心，保留道具本体最大清晰外露面积）
	var pulse: float = (sin(phase * 3.6) * 0.5 + 0.5) if motion else 0.76
	var r: float = radius + (2.4 * pulse if motion else 1.0)
	var a: float = 0.90 + 0.10 * pulse if strong else 0.84 + 0.14 * pulse
	_draw_cached_ring(h, center_p, r, radius + 1.2, 8.2, 5.2, 2.8, 0.88, 0.98, col, a, 0, 0.0, 0.0)


func _draw_double_dashed_circle(h, center_p: Vector2, radius: float, col: Color, width: float, segs: int) -> void:
	var step: float = TAU / float(maxi(1, segs))
	var half_arc: float = step * 0.27
	_draw_cached_ring(h, center_p, radius, radius, width + 5.0, width + 2.2, width, 0.88, 0.96, col, 1.0, segs, half_arc, half_arc)


func _draw_double_dashed_line(h, a: Vector2, b: Vector2, col: Color, width: float, dash: float) -> void:
	h.draw_dashed_line(a, b, Color(C_GUIDE_OUTLINE, 0.84), width + 4.8, dash)
	h.draw_dashed_line(a, b, Color(C_GUIDE_WHITE, 0.95), width + 2.0, dash)
	h.draw_dashed_line(a, b, col, width, dash)


func _draw_slot_corners(h, center_p: Vector2, rad: float, col: Color) -> void:
	_draw_cached_ring(h, center_p, rad, rad, 7.8, 5.4, 3.2, 0.88, 0.95, col, 1.0, 4, 0.24, PI * 0.25)


func _draw_order_badge(h, pos: Vector2, num: int, active: bool) -> void:
	var r: float = 14.0 if active else 12.0
	_draw_soft_dot(h, pos + Vector2(0.0, 2.0), r + 1.5, C_SHADOW)
	_draw_soft_dot(h, pos, r + 2.2, C_GUIDE_OUTLINE)
	_draw_soft_dot(h, pos, r, C_CORAL if active else C_CREAM)
	h.draw_circle(pos, r, C_GUIDE_WHITE, false, 2.2, true)
	h.text_at(str(num), pos + Vector2(0.0, -0.5), 17 if active else 14, Color.WHITE if active else C_INK, 880, 22.0)


func _draw_drag_arch_track(h, p0: Vector2, mid_p: Vector2, p1: Vector2, u0: float, u1: float, main_col: Color, arrow_col: Color, t: float, motion: bool) -> void:
	var segs: int = 16
	var pts: Array = []
	var arch_len: float = 0.0
	var prev_pt: Vector2 = Vector2.ZERO
	for i in range(segs + 1):
		var u: float = lerpf(u0, u1, float(i) / float(segs))
		var pt: Vector2 = _quad_bezier(p0, mid_p, p1, u)
		if i > 0:
			arch_len += prev_pt.distance_to(pt)
		prev_pt = pt
		pts.append(pt)

	_draw_line(h, pts, Color(C_GUIDE_OUTLINE, 0.84), 14.0, true)
	_draw_line(h, pts, Color(C_GUIDE_WHITE, 0.96), 9.2, true)
	_draw_line(h, pts, Color(main_col, 0.94), 4.8, true)

	# 按实际弧长自适应中段小箭数量，起终点较近时不堆叠多个小箭与主箭头互压
	var marks: Array[float] = []
	if arch_len >= 132.0:
		marks = [0.34, 0.64]
	elif arch_len >= 72.0:
		marks = [0.44]
	for k in range(marks.size()):
		var mu: float = lerpf(u0, u1, marks[k])
		var mp: Vector2 = _quad_bezier(p0, mid_p, p1, mu)
		var tang: Vector2 = _quad_bezier_tangent(p0, mid_p, p1, mu)
		var wave: float = (sin(t * 4.6 - float(k) * 1.1) * 0.5 + 0.5) if motion else 0.85
		_draw_dir_chevron(h, mp, tang, 9.5, arrow_col.lerp(main_col, 0.32 + 0.42 * wave), 4.0)

	var tip: Vector2 = _quad_bezier(p0, mid_p, p1, u1)
	var tip_dir: Vector2 = _quad_bezier_tangent(p0, mid_p, p1, u1)
	_draw_filled_arrow(h, tip + tip_dir * 4.0, tip_dir, 13.5, arrow_col)


func _draw_dir_chevron(h, center_p: Vector2, dir: Vector2, size: float, col: Color, line_w: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var d: Vector2 = dir.normalized()
	var perp: Vector2 = Vector2(-d.y, d.x)
	var w1: Vector2 = center_p - d * (size * 0.72) + perp * size
	var w2: Vector2 = center_p - d * (size * 0.72) - perp * size
	var pts: Array = [w1, center_p + d * (size * 0.46), w2]
	_draw_line(h, pts, Color(C_GUIDE_OUTLINE, 0.90 * col.a), line_w + 5.2, true)
	_draw_line(h, pts, Color(C_GUIDE_WHITE, 0.98 * col.a), line_w + 2.2, true)
	_draw_line(h, pts, col, line_w, true)


func _draw_filled_arrow(h, tip: Vector2, dir: Vector2, size: float, fill_col: Color) -> void:
	if dir.length_squared() < 0.0001:
		return
	var d: Vector2 = dir.normalized()
	var perp: Vector2 = Vector2(-d.y, d.x)
	var base: Vector2 = tip - d * (size * 1.15)
	var p_tip: Vector2 = tip + d * (size * 0.25)
	var p_l: Vector2 = base + perp * (size * 0.82)
	var p_r: Vector2 = base - perp * (size * 0.82)
	var p_notch: Vector2 = base + d * (size * 0.28)
	var tri_l: PackedVector2Array = PackedVector2Array([p_tip, p_l, p_notch])
	var tri_r: PackedVector2Array = PackedVector2Array([p_tip, p_notch, p_r])
	var ring: Array = [p_tip, p_l, p_notch, p_r, p_tip]
	_draw_line(h, ring, Color(C_GUIDE_OUTLINE, 0.92), 7.4, true)
	_draw_line(h, ring, C_GUIDE_WHITE, 3.6, true)
	h.draw_colored_polygon(tri_l, fill_col)
	h.draw_colored_polygon(tri_r, fill_col)


# ==============================================================================
# 十、通用 CanvasItem 绘图包装（同时支持宿主 h 与前景护层 _FinaleTopLayer）
# ==============================================================================

func _center_rect(x: float, y: float, w: float, h_val: float) -> Rect2:
	return Rect2(x - w * 0.5, y - h_val * 0.5, w, h_val)


func _draw_box(cv: CanvasItem, h, r: Rect2, fill: Color, rad: int, edge: Color = Color.TRANSPARENT, stroke: int = 0, shade: bool = false) -> void:
	if cv == h:
		h.inkbox(r, fill, rad, edge, stroke, shade)
		return
	var rf: float = float(rad)
	if shade:
		_draw_rrect_fill(cv, Rect2(r.position + Vector2(2.0, 5.0), r.size), rf, Color(0.19, 0.08, 0.04, 0.16))
	_draw_rrect_fill(cv, r, rf, fill)
	if stroke > 0 and edge.a > 0.01:
		var sw: float = float(stroke)
		_draw_rrect_stroke(cv, r.grow(-sw * 0.5), maxf(1.0, rf - sw * 0.5), edge, sw)


func _draw_text(cv: CanvasItem, h, word: String, p: Vector2, size: int, col: Color, weight: int, max_width: float, outline: int) -> void:
	if cv == h:
		h.text_at(word, p, size, col, weight, max_width, outline)
		return
	if word == "":
		return
	if word.length() == 1:
		var g_idx: int = BASE_GLYPHS.find(word)
		if g_idx >= 0:
			_draw_learning_letter(cv, g_idx, p, minf(float(size), max_width), col, outline)
			return
	if h == null or not (h.faces is Dictionary) or not h.faces.has(weight):
		return
	var f: Font = h.faces[weight]
	var cur_sz: int = size
	var width: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz).x
	if width > max_width and width > 0.1:
		cur_sz = maxi(10, int(float(cur_sz) * max_width / width))
		width = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz).x
	var pen: Vector2 = p + Vector2(-width * 0.5, (f.get_ascent(cur_sz) - f.get_descent(cur_sz)) * 0.5)
	if outline > 0:
		cv.draw_string_outline(f, pen, word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz, outline, C_CREAM)
	cv.draw_string(f, pen, word, HORIZONTAL_ALIGNMENT_LEFT, -1, cur_sz, col)


func _draw_learning_letter(cv: CanvasItem, index: int, p: Vector2, size: float, col: Color, outline: int) -> void:
	var thickness: float = maxf(3.0, size * 0.111)
	var routes: Array = []
	var strokes: Array = BASE_PATHS[index]
	for stroke_raw in strokes:
		var stroke_pts: Array = stroke_raw
		var coords: Array = []
		for pt_raw in stroke_pts:
			var pt_arr: Array = pt_raw
			coords.append(p + (Vector2(float(pt_arr[0]), float(pt_arr[1])) - Vector2(680.0, 338.0)) * size * 0.00189)
		routes.append(coords)
	if outline > 0:
		for route_raw in routes:
			_draw_line(cv, route_raw, Color(C_CREAM, col.a), thickness + 2.0 * float(outline), true)
	for route_raw in routes:
		_draw_line(cv, route_raw, col, thickness, true)


func _make_filled_rgba8(w: int, hh: int, r: int, g: int, b: int, a: int) -> PackedByteArray:
	var row: PackedByteArray = PackedByteArray()
	row.resize(w * 4)
	for x in range(w):
		var o: int = x * 4
		row[o] = r
		row[o + 1] = g
		row[o + 2] = b
		row[o + 3] = a
	var out: PackedByteArray = PackedByteArray()
	for _y in range(hh):
		out.append_array(row)
	return out


func _draw_cached_ring(
	cv: CanvasItem, center_p: Vector2, draw_r: float, base_r: float,
	w_out: float, w_mid: float, w_core: float, out_a: float, mid_a: float,
	col: Color, alpha: float, segs: int, half_arc: float, center_off: float
) -> void:
	if draw_r <= 0.5 or alpha <= 0.004:
		return
	var r_q: float = maxf(8.0, roundf(base_r * 0.5) * 2.0)
	var key: String = "%d|%.1f|%.1f|%.1f|%.2f|%.2f|%d|%.3f|%.3f" % [
		int(r_q), w_out, w_mid, w_core, out_a, mid_a, segs, half_arc, center_off
	]
	var entry: Dictionary = _get_ring_tex_pair(key, r_q, w_out, w_mid, w_core, out_a, mid_a, segs, half_arc, center_off)
	var half_logic: float = float(entry["half"]) * (draw_r / r_q)
	var rect: Rect2 = Rect2(center_p.x - half_logic, center_p.y - half_logic, half_logic * 2.0, half_logic * 2.0)
	var frame_tex: ImageTexture = entry["frame"]
	var core_tex: ImageTexture = entry["core"]
	cv.draw_texture_rect(frame_tex, rect, false, Color(1.0, 1.0, 1.0, alpha))
	cv.draw_texture_rect(core_tex, rect, false, Color(col.r, col.g, col.b, col.a * alpha))


func _get_ring_tex_pair(
	key: String, r_q: float, w_out: float, w_mid: float, w_core: float,
	out_a: float, mid_a: float, segs: int, half_arc: float, center_off: float
) -> Dictionary:
	if _ring_tex_cache.has(key):
		return _ring_tex_cache[key]
	if _ring_tex_order.size() >= _RING_CACHE_MAX:
		var old_key: String = str(_ring_tex_order.pop_front())
		_ring_tex_cache.erase(old_key)

	var hw_out: float = w_out * 0.5
	var hw_mid: float = w_mid * 0.5
	var hw_core: float = w_core * 0.5
	var half_logic: float = ceilf(r_q + hw_out + 3.0)
	var spp: float = clampf(150.0 / half_logic, 1.25, 2.0)
	var half_px: int = maxi(12, int(roundf(half_logic * spp)))
	var tex_size: int = half_px * 2
	var inv_spp: float = half_logic / float(half_px)
	var aa: float = maxf(0.65, inv_spp * 1.25)
	var inv_aa: float = 1.0 / aa
	var aa_half: float = aa * 0.5

	var r_min: float = maxf(0.0, r_q - hw_out - aa_half - 0.5)
	var r_max: float = r_q + hw_out + aa_half + 0.5
	var r_min2: float = r_min * r_min
	var r_max2: float = r_max * r_max

	# 外框层透明区填深暖棕 RGB，主色核层透明区填纯白 RGB，防线性采样与 mipmap 溢边
	var f_bytes: PackedByteArray = _make_filled_rgba8(tex_size, tex_size, 74, 37, 21, 0)
	var c_bytes: PackedByteArray = _make_filled_rgba8(tex_size, tex_size, 255, 255, 255, 0)

	var out_r: float = C_GUIDE_OUTLINE.r
	var out_g: float = C_GUIDE_OUTLINE.g
	var out_b: float = C_GUIDE_OUTLINE.b
	var mid_r: float = C_GUIDE_WHITE.r
	var mid_g: float = C_GUIDE_WHITE.g
	var mid_b: float = C_GUIDE_WHITE.b
	var half_f: float = float(half_px)
	var last_i: int = tex_size - 1

	if segs <= 0:
		# 整圆环利用 8 路全对称，仅计算 1/8 扇区环带像素（原地写 PackedByteArray，零写时拷贝）
		for y in range(half_px):
			var dy: float = (float(y) + 0.5 - half_f) * inv_spp
			var dy2: float = dy * dy
			var my: int = last_i - y
			var y_row: int = y * tex_size
			var my_row: int = my * tex_size
			for x in range(y, half_px):
				var dx: float = (float(x) + 0.5 - half_f) * inv_spp
				var d2: float = dx * dx + dy2
				if d2 < r_min2 or d2 > r_max2:
					continue
				var dr: float = absf(sqrt(d2) - r_q)
				var sa_o: float = clampf(0.5 - (dr - hw_out) * inv_aa, 0.0, 1.0) * out_a
				var sa_m: float = clampf(0.5 - (dr - hw_mid) * inv_aa, 0.0, 1.0) * mid_a
				var pa: float = sa_m + sa_o * (1.0 - sa_m)
				var mx: int = last_i - x
				var o0: int = (y_row + x) * 4
				var o1: int = (y_row + mx) * 4
				var o2: int = (my_row + x) * 4
				var o3: int = (my_row + mx) * 4
				if pa > 0.001:
					var inv_m: float = 1.0 - sa_m
					var inv_pa: float = 255.0 / pa
					var fr: int = clampi(int(roundf((mid_r * sa_m + out_r * sa_o * inv_m) * inv_pa)), 0, 255)
					var fg: int = clampi(int(roundf((mid_g * sa_m + out_g * sa_o * inv_m) * inv_pa)), 0, 255)
					var fb: int = clampi(int(roundf((mid_b * sa_m + out_b * sa_o * inv_m) * inv_pa)), 0, 255)
					var fa: int = clampi(int(roundf(pa * 255.0)), 0, 255)
					f_bytes[o0] = fr; f_bytes[o0 + 1] = fg; f_bytes[o0 + 2] = fb; f_bytes[o0 + 3] = fa
					f_bytes[o1] = fr; f_bytes[o1 + 1] = fg; f_bytes[o1 + 2] = fb; f_bytes[o1 + 3] = fa
					f_bytes[o2] = fr; f_bytes[o2 + 1] = fg; f_bytes[o2 + 2] = fb; f_bytes[o2 + 3] = fa
					f_bytes[o3] = fr; f_bytes[o3 + 1] = fg; f_bytes[o3 + 2] = fb; f_bytes[o3 + 3] = fa
					if x != y:
						var o4: int = (x * tex_size + y) * 4
						var o5: int = (x * tex_size + my) * 4
						var o6: int = (mx * tex_size + y) * 4
						var o7: int = (mx * tex_size + my) * 4
						f_bytes[o4] = fr; f_bytes[o4 + 1] = fg; f_bytes[o4 + 2] = fb; f_bytes[o4 + 3] = fa
						f_bytes[o5] = fr; f_bytes[o5 + 1] = fg; f_bytes[o5 + 2] = fb; f_bytes[o5 + 3] = fa
						f_bytes[o6] = fr; f_bytes[o6 + 1] = fg; f_bytes[o6 + 2] = fb; f_bytes[o6 + 3] = fa
						f_bytes[o7] = fr; f_bytes[o7 + 1] = fg; f_bytes[o7 + 2] = fb; f_bytes[o7 + 3] = fa
				var ca: int = clampi(int(roundf(clampf(0.5 - (dr - hw_core) * inv_aa, 0.0, 1.0) * 255.0)), 0, 255)
				if ca > 0:
					c_bytes[o0 + 3] = ca
					c_bytes[o1 + 3] = ca
					c_bytes[o2 + 3] = ca
					c_bytes[o3 + 3] = ca
					if x != y:
						c_bytes[(x * tex_size + y) * 4 + 3] = ca
						c_bytes[(x * tex_size + my) * 4 + 3] = ca
						c_bytes[(mx * tex_size + y) * 4 + 3] = ca
						c_bytes[(mx * tex_size + my) * 4 + 3] = ca
	else:
		# 虚线环与四角括弧利用 4 重/2 重旋转对称减少像素计算
		var step: float = TAU / float(segs)
		var half_step: float = step * 0.5
		var sym_mode: int = 4 if (segs % 4 == 0) else (2 if (segs % 2 == 0) else 1)
		var y_end: int = half_px if sym_mode >= 2 else tex_size
		var x_end: int = half_px if sym_mode == 4 else tex_size
		for y in range(y_end):
			var dy: float = (float(y) + 0.5 - half_f) * inv_spp
			var dy2: float = dy * dy
			var my: int = last_i - y
			var y_row: int = y * tex_size
			var my_row: int = my * tex_size
			for x in range(x_end):
				var dx: float = (float(x) + 0.5 - half_f) * inv_spp
				var d2: float = dx * dx + dy2
				if d2 < r_min2 or d2 > r_max2:
					continue
				var d: float = sqrt(d2)
				var ang: float = atan2(dy, dx)
				var rel_a: float = fposmod(ang - center_off + half_step, step) - half_step
				var s_ang: float = (absf(rel_a) - half_arc) * d
				if s_ang >= aa_half:
					continue
				var dr: float = absf(d - r_q)
				var sd_o: float = maxf(dr - hw_out, s_ang)
				if sd_o >= aa_half:
					continue
				var sa_o: float = clampf(0.5 - sd_o * inv_aa, 0.0, 1.0) * out_a
				var sa_m: float = clampf(0.5 - maxf(dr - hw_mid, s_ang) * inv_aa, 0.0, 1.0) * mid_a
				var pa: float = sa_m + sa_o * (1.0 - sa_m)
				var mx: int = last_i - x
				var q0: int = (y_row + x) * 4
				var q1: int = (x * tex_size + my) * 4
				var q2: int = (my_row + mx) * 4
				var q3: int = (mx * tex_size + y) * 4
				if pa > 0.001:
					var inv_m: float = 1.0 - sa_m
					var inv_pa: float = 255.0 / pa
					var fr: int = clampi(int(roundf((mid_r * sa_m + out_r * sa_o * inv_m) * inv_pa)), 0, 255)
					var fg: int = clampi(int(roundf((mid_g * sa_m + out_g * sa_o * inv_m) * inv_pa)), 0, 255)
					var fb: int = clampi(int(roundf((mid_b * sa_m + out_b * sa_o * inv_m) * inv_pa)), 0, 255)
					var fa: int = clampi(int(roundf(pa * 255.0)), 0, 255)
					f_bytes[q0] = fr; f_bytes[q0 + 1] = fg; f_bytes[q0 + 2] = fb; f_bytes[q0 + 3] = fa
					if sym_mode == 4:
						f_bytes[q1] = fr; f_bytes[q1 + 1] = fg; f_bytes[q1 + 2] = fb; f_bytes[q1 + 3] = fa
						f_bytes[q2] = fr; f_bytes[q2 + 1] = fg; f_bytes[q2 + 2] = fb; f_bytes[q2 + 3] = fa
						f_bytes[q3] = fr; f_bytes[q3 + 1] = fg; f_bytes[q3 + 2] = fb; f_bytes[q3 + 3] = fa
					elif sym_mode == 2:
						f_bytes[q2] = fr; f_bytes[q2 + 1] = fg; f_bytes[q2 + 2] = fb; f_bytes[q2 + 3] = fa
				var ca: int = clampi(int(roundf(clampf(0.5 - maxf(dr - hw_core, s_ang) * inv_aa, 0.0, 1.0) * 255.0)), 0, 255)
				if ca > 0:
					c_bytes[q0 + 3] = ca
					if sym_mode == 4:
						c_bytes[q1 + 3] = ca
						c_bytes[q2 + 3] = ca
						c_bytes[q3 + 3] = ca
					elif sym_mode == 2:
						c_bytes[q2 + 3] = ca

	var f_img: Image = Image.create_from_data(tex_size, tex_size, false, Image.FORMAT_RGBA8, f_bytes)
	f_img.generate_mipmaps()
	var c_img: Image = Image.create_from_data(tex_size, tex_size, false, Image.FORMAT_RGBA8, c_bytes)
	c_img.generate_mipmaps()
	var entry: Dictionary = {
		"frame": ImageTexture.create_from_image(f_img),
		"core": ImageTexture.create_from_image(c_img),
		"half": half_logic
	}
	_ring_tex_cache[key] = entry
	_ring_tex_order.append(key)
	return entry


func _get_soft_dot_tex() -> ImageTexture:
	if _soft_dot_tex != null:
		return _soft_dot_tex
	var size: int = _SOFT_DOT_SIZE
	var half: int = size / 2
	var center: float = float(size) * 0.5
	var r_in: float = _SOFT_DOT_RADIUS - _SOFT_DOT_FEATHER * 0.5
	var r_out: float = _SOFT_DOT_RADIUS + _SOFT_DOT_FEATHER * 0.5
	var inv_span: float = 1.0 / maxf(0.001, r_out - r_in)
	var bytes: PackedByteArray = _make_filled_rgba8(size, size, 255, 255, 255, 0)
	for y in range(half):
		var dy: float = float(y) + 0.5 - center
		var my: int = size - 1 - y
		for x in range(y, half):
			var dx: float = float(x) + 0.5 - center
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist >= r_out:
				continue
			var a: int = 255 if dist <= r_in else clampi(int(roundf((r_out - dist) * inv_span * 255.0)), 0, 255)
			var mx: int = size - 1 - x
			bytes[(y * size + x) * 4 + 3] = a
			bytes[(y * size + mx) * 4 + 3] = a
			bytes[(my * size + x) * 4 + 3] = a
			bytes[(my * size + mx) * 4 + 3] = a
			if x != y:
				bytes[(x * size + y) * 4 + 3] = a
				bytes[(x * size + my) * 4 + 3] = a
				bytes[(mx * size + y) * 4 + 3] = a
				bytes[(mx * size + my) * 4 + 3] = a
	var img: Image = Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	_soft_dot_tex = ImageTexture.create_from_image(img)
	return _soft_dot_tex


func _draw_soft_dot(cv: CanvasItem, pos: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.05 or col.a <= 0.003:
		return
	var half_r: float = radius * _SOFT_DOT_SCALE
	cv.draw_texture_rect(_get_soft_dot_tex(), Rect2(pos.x - half_r, pos.y - half_r, half_r * 2.0, half_r * 2.0), false, col)


func _draw_line(cv: CanvasItem, pts: Array, col: Color, width: float, round_caps: bool = true) -> void:
	var clean: PackedVector2Array = PackedVector2Array()
	for raw in pts:
		var pt: Vector2 = raw
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(pt) > 0.01:
			clean.append(pt)
	var n: int = clean.size()
	if n == 0:
		return
	if n >= 2:
		cv.draw_polyline(clean, col, width, true)
	if not round_caps:
		return
	var cap_r: float = width * 0.49
	if n == 1:
		_draw_soft_dot(cv, clean[0], cap_r, col)
		return
	var closed: bool = n >= 3 and clean[0].distance_squared_to(clean[n - 1]) <= 0.25
	_draw_soft_dot(cv, clean[0], cap_r, col)
	if not closed:
		_draw_soft_dot(cv, clean[n - 1], cap_r, col)
	for i in range(1, n - 1):
		var v0: Vector2 = clean[i] - clean[i - 1]
		var v1: Vector2 = clean[i + 1] - clean[i]
		var d0: float = v0.length_squared()
		var d1: float = v1.length_squared()
		if d0 <= 0.0001 or d1 <= 0.0001:
			continue
		# 平滑折线小转角由 polyline 斜接无缝衔接，仅在明显拐角补柔边圆头
		if v0.dot(v1) < 0.92 * sqrt(d0 * d1):
			_draw_soft_dot(cv, clean[i], cap_r, col)


func _draw_emblem(cv: CanvasItem, p: Vector2, r: float, col: Color, shape: String = "star") -> void:
	if r <= 0.5:
		return
	var points: PackedVector2Array = PackedVector2Array()
	if shape == "heart":
		for j in range(36):
			var a: float = TAU * float(j) / 36.0
			var pt: Vector2 = p + (r / 17.0) * Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)))
			if points.is_empty() or points[points.size() - 1].distance_squared_to(pt) > 0.01:
				points.append(pt)
	else:
		for i in range(10):
			var mult: float = 1.0 if i % 2 == 0 else 0.56
			points.append(p + Vector2.UP.rotated(PI * 0.2 * float(i)) * r * mult)
	if points.size() < 3:
		return
	cv.draw_colored_polygon(points, col)
	var ring: PackedVector2Array = points.duplicate()
	ring.append(points[0])
	cv.draw_polyline(ring, col, 1.2, true)


func _draw_sparkle(cv: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	if r <= 0.5:
		return
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(8):
		var mult: float = 1.0 if i % 2 == 0 else 0.29
		pts.append(p + Vector2.UP.rotated(PI * float(i) / 4.0) * r * mult)
	cv.draw_colored_polygon(pts, col)


func _draw_symbol(cv: CanvasItem, name_: String, p: Vector2, r: float, col: Color) -> void:
	cv.draw_set_transform(p, 0.0, Vector2.ONE * (r / 20.0))
	match name_:
		"back", "next":
			var d: float = 1.0 if name_ == "next" else -1.0
			_draw_line(cv, [Vector2(-6.0 * d, -14.0), Vector2(8.0 * d, 0.0), Vector2(-6.0 * d, 14.0)], col, 8.0, true)
		"yes":
			_draw_line(cv, [Vector2(-16.0, 0.0), Vector2(-4.0, 12.0), Vector2(16.0, -12.0)], col, 7.0, true)
		"repeat":
			cv.draw_arc(Vector2.ZERO, 14.0, -PI * 0.78, PI * 0.98, 36, col, 5.0, true)
			_draw_line(cv, [Vector2(-12.0, -17.0), Vector2(-12.0, -7.0), Vector2(-2.0, -7.0)], col, 5.0, true)
		"speaker":
			cv.draw_colored_polygon(PackedVector2Array([
				Vector2(-18.0, -6.0), Vector2(-11.0, -6.0), Vector2(0.0, -16.0),
				Vector2(0.0, 16.0), Vector2(-11.0, 6.0), Vector2(-18.0, 6.0)
			]), col)
			cv.draw_arc(Vector2(-3.0, 0.0), 12.0, -0.78, 0.78, 20, col, 4.0, true)
			cv.draw_arc(Vector2(-3.0, 0.0), 20.0, -0.76, 0.76, 20, col, 4.0, true)
		"pause":
			for k in [-1.0, 1.0]:
				var kf: float = float(k)
				_draw_line(cv, [Vector2(kf * 7.0, -12.0), Vector2(kf * 7.0, 12.0)], col, 8.0, true)
		"gear":
			for i in range(8):
				cv.draw_circle(Vector2.UP.rotated(PI * float(i) / 4.0) * 14.0, 5.0, col, true, -1.0, true)
			cv.draw_circle(Vector2.ZERO, 15.0, col, true, -1.0, true)
			cv.draw_circle(Vector2.ZERO, 6.0, C_BTN_CREAM, true, -1.0, true)
		"play":
			cv.draw_colored_polygon(PackedVector2Array([Vector2(-9.0, -15.0), Vector2(16.0, 0.0), Vector2(-9.0, 15.0)]), col)
		"mail":
			var cut_col: Color = C_BTN_CORAL if col.get_luminance() > 0.85 else C_BTN_CREAM
			_draw_rrect_fill(cv, Rect2(-19.0, -13.0, 38.0, 26.0), 5.0, col)
			_draw_line(cv, [Vector2(-15.0, -8.5), Vector2(0.0, 2.5), Vector2(15.0, -8.5)], cut_col, 3.4, true)
		"map":
			_draw_line(cv, [
				Vector2(-16.0, 11.0), Vector2(-16.0, -10.0), Vector2(-5.0, -15.0),
				Vector2(6.0, -9.0), Vector2(16.0, -14.0), Vector2(16.0, 9.0),
				Vector2(6.0, 15.0), Vector2(-5.0, 9.0), Vector2(-16.0, 13.0)
			], col, 4.0, true)
			cv.draw_line(Vector2(-5.0, -14.0), Vector2(-5.0, 8.0), col, 3.0, true)
			cv.draw_line(Vector2(6.0, -8.0), Vector2(6.0, 13.0), col, 3.0, true)
		"star", "heart":
			_draw_emblem(cv, Vector2.ZERO, 19.0, col, name_)
	cv.draw_set_transform(Vector2.ZERO)


# ==============================================================================
# 十一、数学曲线与安全圆角多边形辅助（零 inkbox 缓存增长）
# ==============================================================================

func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var inv: float = 1.0 - u
	return p0 * (inv * inv) + p1 * (2.0 * inv * u) + p2 * (u * u)


func _quad_bezier_tangent(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var deriv: Vector2 = (p1 - p0) * (2.0 * (1.0 - u)) + (p2 - p1) * (2.0 * u)
	if deriv.length_squared() < 0.0001:
		return (p2 - p0).normalized()
	return deriv.normalized()


func _sample_chain(pts: Array, u: float) -> Vector2:
	var n: int = pts.size()
	if n == 0:
		return Vector2.ZERO
	if n == 1:
		return pts[0]
	var total_len: float = 0.0
	for i in range(n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		total_len += a.distance_to(b)
	if total_len < 0.01:
		return pts[0]
	var target: float = clampf(u, 0.0, 1.0) * total_len
	var acc: float = 0.0
	for i in range(n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg: float = a.distance_to(b)
		if acc + seg >= target or i == n - 2:
			var lf: float = clampf((target - acc) / maxf(seg, 0.001), 0.0, 1.0)
			return a.lerp(b, lf)
		acc += seg
	return pts[n - 1]


func _safe_rrect_pts(r: Rect2, rad: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if r.size.x < 2.0 or r.size.y < 2.0:
		return pts
	var min_side: float = minf(r.size.x, r.size.y)
	var rr: float = clampf(rad, 0.0, min_side * (0.40 if min_side < 8.0 else 0.46))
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
	var steps: int = 3 if min_side < 8.0 else 5
	for ci in range(4):
		var cp: Vector2 = centers[ci]
		var a0: float = starts[ci]
		for k in range(steps + 1):
			var ang: float = a0 + (PI * 0.5) * float(k) / float(steps)
			var pt: Vector2 = cp + Vector2(cos(ang) * rr, sin(ang) * rr)
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pt) > 0.04:
				pts.append(pt)
	if pts.size() > 1 and pts[pts.size() - 1].distance_squared_to(pts[0]) <= 0.04:
		pts.remove_at(pts.size() - 1)
	return pts


func _draw_rrect_fill(cv: CanvasItem, r: Rect2, rad: float, col: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if r.size.x < 4.0 or r.size.y < 4.0:
		cv.draw_rect(r, col, true)
		return
	var pts: PackedVector2Array = _safe_rrect_pts(r, rad)
	if pts.size() >= 3:
		cv.draw_colored_polygon(pts, col)


func _draw_rrect_stroke(cv: CanvasItem, r: Rect2, rad: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = _safe_rrect_pts(r, rad)
	if pts.size() >= 3:
		pts.append(pts[0])
		cv.draw_polyline(pts, col, width, true)
