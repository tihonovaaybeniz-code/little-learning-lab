extends RefCounted
## 新版学习与投递页面绘制器：负责 read、choose、trace、award、review、send、prize 七页。
## 遵循 4 层夹心软糖 + 奶油儿童绘本审美，所有热区与数据均由主程控制器 v 与宿主 h/g 提供。

# 统一软糖绘本色板（避免蓝底黑影，全部使用暖焦糖阴影与高明度奶油纸面）
const INK: Color = Color("#4f2f29")
const BROWN: Color = Color("#8f5133")
const RED: Color = Color("#d9454b")
const JADE: Color = Color("#088576")
const CREAM: Color = Color("#fff8e2")
const PAPER: Color = Color("#fffdf3")
const ICING: Color = Color("#fffdf6")
const HONEY: Color = Color("#ffc845")
const HONEY_SOFT: Color = Color("#fff0c4")
const HONEY_LIGHT: Color = Color("#ffe594")
const CORAL: Color = Color("#f76a54")
const BERRY: Color = Color("#ee4b78")
const MINT: Color = Color("#20c4ac")
const WHITE: Color = Color.WHITE
const CARAMEL: Color = Color("#c88450")
const CARAMEL_DEEP: Color = Color("#ad693a")
const WOOD_FRAME: Color = Color("#d99a62")
const WOOD_LIGHT: Color = Color("#f2cf9e")
const WOOD_DEEP: Color = Color("#a86538")
const WARM_BEIGE: Color = Color("#eadbc5")
const TRACE_GROOVE: Color = Color("#d7c0a2")
const TRACE_DENSE_GROOVE: Color = Color("#cbb08e")
const TRACE_DENSE_BEIGE: Color = Color("#e0ccb0")
# trace 描写页专用三档清晰底稿与控件层级色板（不影响其他页面）
const TRACE_BASE_FILL: Color = Color("#dec4a3")
const TRACE_BASE_GROOVE: Color = Color("#c39f79")
const TRACE_MID_FILL: Color = Color("#d4b48e")
const TRACE_MID_GROOVE: Color = Color("#b58c63")
const TRACE_COMPLEX_FILL: Color = Color("#cba67c")
const TRACE_COMPLEX_GROOVE: Color = Color("#a87d54")
const TRACE_DEMO_BTN: Color = Color("#ef7d45")
const TRACE_DEMO_ACTIVE_BTN: Color = Color("#f39638")
const TRACE_PROG_BG: Color = Color(1.0, 0.985, 0.93, 0.74)
const TRACE_PROG_EDGE: Color = Color(0.83, 0.71, 0.57, 0.56)
const TRACE_PROG_TRACK: Color = Color(0.84, 0.75, 0.63, 0.66)
const TRACE_PROG_CUR: Color = Color(0.957, 0.682, 0.337, 0.62)
const WARM_LINE: Color = Color("#e3c5a6")
const TWIN_TRAY_FILL: Color = Color("#fff4d6")
const TWIN_TRAY_EDGE: Color = Color("#f0bd74")
const TWIN_DONE_FILL: Color = Color("#dff7f2")
const GRID_EDGE: Color = Color(0.86, 0.72, 0.59, 0.86)
const GRID_AXIS: Color = Color(0.84, 0.69, 0.56, 0.88)
const GRID_DIAG: Color = Color(0.91, 0.81, 0.70, 0.74)
const SLOT_GHOST: Color = Color(0.95, 0.90, 0.81, 0.72)
const PEACH_TRACK: Color = Color("#f4ae56")
const PEACH_HALO: Color = Color("#ffe9ac")
const DEMO_ORANGE: Color = Color("#ff8752")
const ARROW_OUTLINE: Color = Color("#7d4727")
const WRONG_EDGE: Color = Color("#e29f66")
const GHOST_TEXT: Color = Color("#bfa78e")
const HINT_TEXT: Color = Color("#c9ab88")
const POSTMARK_INK: Color = Color(0.68, 0.45, 0.30, 0.36)
const WAVE_MARK: Color = Color(0.14, 0.68, 0.61, 0.44)
const SHADOW_WARM: Color = Color(0.43, 0.23, 0.17, 0.16)
const TEXT_SHADE: Color = Color(0.43, 0.23, 0.17, 0.15)
const GLOSS_TOP: Color = Color(1.0, 0.99, 0.95, 0.58)
const GLOSS_DOT: Color = Color(1.0, 0.99, 0.96, 0.78)
const BASE_GLYPHS: String = "一二三口"

# 柔边圆帽纹理与 2D 网格抗锯齿参数（参考 story_hud.gd 成熟合批方案，零持久资源扩充）
const _SOFT_DOT_SIZE: int = 64
const _SOFT_DOT_RADIUS: float = 29.0
const _SOFT_DOT_FEATHER: float = 1.6
const _SOFT_DOT_SCALE: float = 32.0 / _SOFT_DOT_RADIUS

# trace 页面居中米字格缓存（对齐字范围 x=450..830, y=148..528，中心 640,338）
var _grid_ready: bool = false
var _grid_diagonals: PackedVector2Array = PackedVector2Array()
var _grid_axes: PackedVector2Array = PackedVector2Array()

# trace 页面私有实例级轻量化渲染缓存（仅保留当前单字单阶段，切字/尺寸变更自动失效，切页即清）
var _soft_dot_tex: ImageTexture = null
var _white_tex: ImageTexture = null
var _trace_board_mesh: ArrayMesh = null
var _trace_cache_active: bool = false
var _trace_cache_char: String = ""
var _trace_cache_index: int = -1
var _trace_cache_base_w: float = -1.0
var _trace_raw_paths: Array[PackedVector2Array] = []
var _trace_smooth_paths: Array[PackedVector2Array] = []
var _trace_lengths: PackedFloat32Array = PackedFloat32Array()
var _trace_cum_lens: Array[PackedFloat32Array] = []
var _trace_mesh_stroke: int = -999
var _trace_mesh_fill: Color = Color.TRANSPARENT
var _trace_mesh_groove: Color = Color.TRANSPARENT
var _trace_future_mesh: ArrayMesh = null
var _trace_done_mesh: ArrayMesh = null
var _trace_cur_track_mesh: ArrayMesh = null
var _trace_cur_full_mesh: ArrayMesh = null
var _trace_cur_end_mesh: ArrayMesh = null
var _trace_cur_arrows: Array[Dictionary] = []


func paint(h, g, v) -> void:
	var page: String = str(v.page)
	if page != "trace" and _trace_cache_active:
		_clear_trace_cache()
	match page:
		"read":
			_paint_read(h, g, v)
		"choose":
			_paint_choose(h, g, v)
		"trace":
			_paint_trace(h, g, v)
		"award":
			_paint_award(h, g, v)
		"review":
			_paint_review(h, g, v)
		"send":
			_paint_send(h, g, v)
		"prize":
			_paint_prize(h, g, v)


# ==============================================================================
# 1. read 认读页：立体双页儿童绘本（大字 216px + 拼音 + 例词 + 插画 + 情境短句）
# ==============================================================================

func _paint_read(h, g, v) -> void:
	var zone: int = int(v.zone)
	var group: int = int(v.group)
	var index: int = int(v.index)
	var tone: Color = _safe_tone(v, zone)
	var accent: Color = _safe_accent(v, zone)
	var card: Dictionary = _safe_card(v, index)
	var motion: bool = bool(g.state.motion)
	var t: float = float(h.time)

	h.title_chip(_group_name(v, group))

	var base_r: Rect2 = _get_rect(v, "card", Rect2(308.0, 124.0, 664.0, 415.0))
	var pressed: bool = str(g.pressed) == "card"
	var drop_y: float = 4.0 if pressed else 0.0
	var card_r: Rect2 = Rect2(base_r.position + Vector2(0.0, drop_y), base_r.size)
	var shell_shade: Color = _shell_dark(tone)
	var shell_face: Color = _shell_soft(tone)

	# 立体精装绘本底壳、桌面暖影与双层厚书页叠层（对齐 _paint_book_shell 实体纸书质感）
	var base_off: float = 4.0 if pressed else 8.0
	_draw_soft_ellipse(h, Vector2(card_r.get_center().x, card_r.end.y + 11.0), card_r.size.x * 0.46, 12.0, SHADOW_WARM)
	h.inkbox(Rect2(card_r.position + Vector2(0.0, base_off), card_r.size), shell_shade, 28, Color.TRANSPARENT, 0, true)
	h.inkbox(card_r, shell_face, 28, ICING, 4)

	# 两侧书页厚度叠层（立体厚书页感）
	var stack1: Rect2 = Rect2(card_r.position.x + 9.0, card_r.position.y + 9.0, card_r.size.x - 18.0, card_r.size.y - 16.0)
	var stack2: Rect2 = Rect2(card_r.position.x + 13.0, card_r.position.y + 8.0, card_r.size.x - 26.0, card_r.size.y - 18.0)
	h.inkbox(stack1, Color("#ecdab9"), 20)
	h.inkbox(stack2, Color("#f6e9cf"), 18)

	# 展开的左右独立亮奶油内页（与厚叠层错开露出书页厚度）
	var page_r: Rect2 = Rect2(card_r.position.x + 17.0, card_r.position.y + 7.0, card_r.size.x - 34.0, card_r.size.y - 22.0)
	var spine_x: float = card_r.position.x + card_r.size.x * 0.482
	var left_page: Rect2 = Rect2(page_r.position.x, page_r.position.y, spine_x - page_r.position.x - 1.5, page_r.size.y)
	var right_page: Rect2 = Rect2(spine_x + 1.5, page_r.position.y, page_r.end.x - spine_x - 1.5, page_r.size.y)
	h.inkbox(left_page, CREAM, 15, Color("#edd8b8"), 2)
	h.inkbox(right_page, CREAM, 15, Color("#edd8b8"), 2)

	# 顶部柔和书页果冻高光带与左上光泽点（不进入 inkbox 缓存）
	_draw_gloss_bar(h, Rect2(left_page.position.x + 18.0, left_page.position.y + 6.0, left_page.size.x - 36.0, 7.0))
	_draw_gloss_bar(h, Rect2(right_page.position.x + 18.0, right_page.position.y + 6.0, right_page.size.x - 36.0, 7.0))
	_draw_soft_ellipse(h, Vector2(card_r.position.x + 28.0, card_r.position.y + 18.0), 7.5, 3.5, GLOSS_DOT)

	# 中央双页书脊三层暖焦糖凹陷折影 + 两枚圆润软糖装订扣
	var spine_top: float = page_r.position.y + 4.0
	var spine_bot: float = page_r.end.y - 4.0
	for band in range(3):
		var bw: float = 24.0 - float(band) * 7.0
		var ba: float = 0.045 + float(band) * 0.04
		var bc: Color = Color(CARAMEL_DEEP, ba)
		h.draw_rect(Rect2(spine_x - bw, spine_top, bw, spine_bot - spine_top), bc, true)
		h.draw_rect(Rect2(spine_x, spine_top, bw, spine_bot - spine_top), bc, true)
	h.draw_line(Vector2(spine_x, spine_top), Vector2(spine_x, spine_bot), Color(CARAMEL_DEEP, 0.44), 2.2, true)
	var clasp_ys: Array = [page_r.position.y + 68.0, page_r.end.y - 68.0]
	for i in range(clasp_ys.size()):
		var ky: float = float(clasp_ys[i])
		h.draw_circle(Vector2(spine_x - 11.0, ky), 4.2, WARM_LINE, true, -1.0, true)
		h.draw_circle(Vector2(spine_x + 11.0, ky), 4.2, WARM_LINE, true, -1.0, true)
		_draw_round_poly(h, Rect2(spine_x - 13.0, ky - 3.5, 26.0, 10.0), 5.0, SHADOW_WARM)
		_draw_round_poly(h, Rect2(spine_x - 13.0, ky - 5.5, 26.0, 10.0), 5.0, accent)
		_draw_round_poly(h, Rect2(spine_x - 9.0, ky - 3.5, 18.0, 3.6), 1.8, GLOSS_DOT)

	# 顶部柔和丝带书签小尾（加暖底影，增添童话精装书感）
	var rib_x: float = spine_x - 11.0
	var rib_y: float = card_r.position.y - 1.0
	var ribbon_sh: PackedVector2Array = PackedVector2Array([
		Vector2(rib_x, rib_y + 3.0),
		Vector2(rib_x + 22.0, rib_y + 3.0),
		Vector2(rib_x + 22.0, rib_y + 25.0),
		Vector2(rib_x + 11.0, rib_y + 18.0),
		Vector2(rib_x, rib_y + 25.0)
	])
	var ribbon_pts: PackedVector2Array = PackedVector2Array([
		Vector2(rib_x, rib_y),
		Vector2(rib_x + 22.0, rib_y),
		Vector2(rib_x + 22.0, rib_y + 22.0),
		Vector2(rib_x + 11.0, rib_y + 15.5),
		Vector2(rib_x, rib_y + 22.0)
	])
	h.draw_colored_polygon(ribbon_sh, SHADOW_WARM)
	h.draw_colored_polygon(ribbon_pts, tone)

	# --- 左页：4:3 精装绘本插画窗 + 例词软糖牌 + 紧凑童话便签短句（74px） ---
	var left_left: float = left_page.position.x + 10.0
	var left_right: float = spine_x - 14.0
	var left_cx: float = (left_left + left_right) * 0.5
	var left_w: float = left_right - left_left

	# 严格 4:3 绘本画窗（默认 260×195，净图 252×189；全程优先真实 3D 绘本图，不使用扁平 Emoji）
	var frame_w: float = minf(260.0, left_w - 8.0)
	var frame_h: float = frame_w * 0.75
	var frame_r: Rect2 = Rect2(left_cx - frame_w * 0.5, page_r.position.y + 18.0, frame_w, frame_h)
	var illus_tex: Texture2D = _safe_illustration(v, index)
	var bob: float = sin(t * 2.4) * 2.5 if (motion and illus_tex == null) else 0.0
	_draw_illustration_frame(h, frame_r, illus_tex, tone, accent, 18, bob)

	# 例词软糖胶囊
	var word_str: String = str(card.get("word", ""))
	var word_y: float = frame_r.end.y + 34.0
	var word_w: float = clampf(float(word_str.length()) * 32.0 + 52.0, 124.0, left_w - 8.0)
	var word_r: Rect2 = h.center(left_cx, word_y, word_w, 40.0)
	h.inkbox(Rect2(word_r.position + Vector2(0.0, 4.0), word_r.size), WARM_BEIGE, 20)
	h.inkbox(word_r, PAPER, 20, _shell_soft(tone), 3)
	_draw_gloss_bar(h, Rect2(word_r.position.x + 18.0, word_r.position.y + 5.0, word_r.size.x - 36.0, 5.0))
	h.text_at(word_str, Vector2(left_cx, word_y - 1.0), 27, JADE, 730, word_w - 22.0)

	# 情境短句（高度收至 74px，并在句中高亮目标生字强化图—词—句—字联想）
	var ch: String = str(card.get("c", ""))
	var line_str: String = str(card.get("line", ""))
	var line_h: float = 74.0
	var line_avail_top: float = word_r.end.y + 10.0
	var line_avail_bot: float = page_r.end.y - 10.0
	var line_top: float = line_avail_top + maxf(0.0, (line_avail_bot - line_avail_top - line_h) * 0.5)
	var line_box: Rect2 = Rect2(left_cx - left_w * 0.48, line_top, left_w * 0.96, line_h)
	h.inkbox(Rect2(line_box.position + Vector2(0.0, 3.0), line_box.size), WARM_BEIGE, 16)
	h.inkbox(line_box, PAPER, 16, WARM_LINE, 2)
	_draw_round_poly(h, Rect2(line_box.position.x + 10.0, line_box.position.y + 13.0, 5.0, line_box.size.y - 26.0), 2.5, _shell_soft(accent))
	var note_cy: float = line_box.get_center().y
	_draw_highlighted_wrapped_text(h, line_str, ch, Vector2(line_box.get_center().x + 4.0, note_cy - 1.0), 22, INK, CORAL, 730, line_box.size.x - 30.0, 29.0)

	# --- 右页：带调拼音 + 216px 柔和圆体大字 + 非按钮轻声纹点听提示 ---
	var right_left: float = spine_x + 12.0
	var right_right: float = right_page.end.x - 10.0
	var right_cx: float = (right_left + right_right) * 0.5
	var right_w: float = right_right - right_left

	# 拼音与淡暖基线（拉开与下方大字的纵距，清晰呼吸不贴边）
	var py_str: String = str(card.get("py", ""))
	var py_y: float = page_r.position.y + 38.0
	var py_half: float = minf(114.0, right_w * 0.38)
	h.draw_dashed_line(Vector2(right_cx - py_half, py_y + 18.0), Vector2(right_cx + py_half, py_y + 18.0), WARM_LINE, 2.0, 7.0)
	h.text_at(py_str, Vector2(right_cx, py_y), 40, RED, 730, right_w - 44.0)

	# 右页大字软垫田字轻衬底（绝不喧宾夺主）
	var char_y: float = page_r.position.y + 202.0
	var pad_r: Rect2 = h.center(right_cx, char_y, minf(268.0, right_w - 24.0), 232.0)
	h.inkbox(Rect2(pad_r.position + Vector2(0.0, 3.0), pad_r.size), WARM_BEIGE, 26)
	h.inkbox(pad_r, PAPER, 26, WARM_LINE, 2)
	h.draw_dashed_line(Vector2(pad_r.position.x + 16.0, char_y), Vector2(pad_r.end.x - 16.0, char_y), Color(0.90, 0.80, 0.69, 0.62), 2.0, 9.0)
	h.draw_dashed_line(Vector2(right_cx, pad_r.position.y + 16.0), Vector2(right_cx, pad_r.end.y - 16.0), Color(0.90, 0.80, 0.69, 0.62), 2.0, 9.0)

	# 核心认读大字：216px 柔和清楚圆体（weight=730 避免过分粗黑挤窄镂空，保底影层次）
	_draw_text_gummy(h, ch, Vector2(right_cx, char_y), 216, INK, 730, minf(276.0, right_w - 16.0), 3.5)

	# 右页底部绘本点听提示条（改用柔和轻量声纹线，去掉小红圆按钮造型以免与顶栏大喇叭混淆）
	var tip_y: float = page_r.end.y - 25.0
	var tip_w: float = minf(248.0, right_w - 18.0)
	var tip_r: Rect2 = h.center(right_cx, tip_y, tip_w, 34.0)
	h.inkbox(tip_r, HONEY_SOFT, 17, WARM_LINE, 2)
	_draw_inline_wave_mark(h, Vector2(tip_r.position.x + 26.0, tip_y), BROWN, motion, t)
	h.text_at("点绘本，再听一次", Vector2(right_cx + 12.0, tip_y - 0.5), 19, INK, 730, tip_w - 48.0)

	# 闲置时在提示条旁柔和引导点击整本绘本重听
	if float(g.idle) > 4.0:
		var hint_p: Vector2 = Vector2(tip_r.end.x - 10.0, tip_y - 12.0)
		if motion:
			h.hint(hint_p, HONEY)
		else:
			_draw_static_hint(h, hint_p, HONEY)

	# 外缘克制微星芒点缀
	var sp_r1: float = 11.0 + (3.0 * sin(t * 2.8) if motion else 0.0)
	var sp_r2: float = 9.0 + (2.5 * sin(t * 2.8 + 2.1) if motion else 0.0)
	h.sparkle(Vector2(card_r.position.x - 16.0, card_r.position.y + 42.0), sp_r1, CREAM)
	h.sparkle(Vector2(card_r.end.x + 16.0, card_r.end.y - 54.0), sp_r2, HONEY)


# ==============================================================================
# 2. choose 听音找字页：真实绘本听音提示牌（无 Emoji、无指向答案提示）+ 2/3 张软糖字卡
# ==============================================================================

func _paint_choose(h, g, v) -> void:
	var zone: int = int(v.zone)
	var index: int = int(v.index)
	var tone: Color = _safe_tone(v, zone)
	var accent: Color = _safe_accent(v, zone)
	var card: Dictionary = _safe_card(v, index)
	var motion: bool = bool(g.state.motion)
	var voice_on: bool = bool(g.state.voice)
	var t: float = float(h.time)
	var hold: float = float(v.hold)
	var hit: int = int(v.hit)
	var errors: int = int(v.errors)
	var idle: float = float(g.idle)
	var wrong_idx: int = int(g.wrong)
	var shake: float = float(g.shake)

	h.title_chip("听音找字")

	# 上方听音情境提示牌（y=125..219，非按钮绘本挂牌质感，优先嵌 4:3 真实绘本图）
	var illus_tex: Texture2D = _safe_illustration(v, index)
	var has_pic: bool = illus_tex != null
	var cue_w: float = 492.0 if has_pic else 412.0
	var cue_r: Rect2 = h.center(640.0, 172.0, cue_w, 94.0)
	var cue_nudge: bool = (errors >= 2 or idle > 7.0) and hold <= 0.0 and voice_on
	if cue_nudge:
		var nudge_pad: float = 4.0 + (2.5 * sin(t * 4.2) if motion else 1.5)
		_draw_round_ring(h, cue_r.grow(nudge_pad), 31.0, Color(HONEY.r, HONEY.g, HONEY.b, 0.62), 4.5)
	_draw_gummy_panel(h, cue_r, 28, MINT if hold > 0.0 else tone, CREAM, false)

	var content_left: float = cue_r.position.x + 22.0
	if has_pic:
		# 严格 4:3 精装绘本小画窗（92×69），与认读页人物与画风完全统一，彻底取代扁平 Emoji
		var pic_r: Rect2 = Rect2(cue_r.position.x + 18.0, cue_r.get_center().y - 34.5, 92.0, 69.0)
		h.inkbox(Rect2(pic_r.position + Vector2(0.0, 2.5), pic_r.size), WARM_BEIGE, 12)
		h.inkbox(pic_r, PAPER, 12, _shell_soft(accent), 2)
		var art_r: Rect2 = pic_r.grow(-3.0)
		_draw_rounded_illustration(h, illus_tex, art_r, 9.0, WHITE)
		_draw_round_ring(h, art_r, 9.0, Color(1.0, 0.99, 0.95, 0.90), 1.8)
		content_left = pic_r.end.x + 14.0

	if voice_on:
		# 语音开启：严禁泄露正确答案，用柔和动态声纹传达“听声音”而非假红按钮
		var wave_p: Vector2 = Vector2(content_left + 28.0, cue_r.get_center().y)
		if hold > 0.0:
			h.draw_circle(wave_p, 20.0, MINT, true, -1.0, true)
			h.symbol("yes", wave_p, 11.0, WHITE)
		else:
			_draw_soft_sound_bars(h, wave_p, tone, motion, t)

		var msg_left: float = wave_p.x + 30.0
		var msg_right: float = cue_r.end.x - 62.0
		var msg_cx: float = (msg_left + msg_right) * 0.5
		var cue_msg: String = "找对啦，真棒！" if hold > 0.0 else "听声音，找字宝宝"
		h.text_at(cue_msg, Vector2(msg_cx, cue_r.get_center().y - 1.0), 25, JADE if hold > 0.0 else INK, 730, msg_right - msg_left)

		# 右侧俏皮矢量音符
		var note_bob: float = sin(t * 3.8) * 3.0 if motion else 0.0
		_draw_music_note(h, Vector2(cue_r.end.x - 36.0, cue_r.get_center().y + 4.0 + note_bob), 0.94, MINT if hold > 0.0 else tone)
	else:
		# 语音关闭：提供清晰参照字供视觉配对
		var ref_r: Rect2 = h.center(cue_r.end.x - 54.0, cue_r.get_center().y, 68.0, 68.0)
		var lbl_cx: float = (content_left + ref_r.position.x - 10.0) * 0.5
		h.text_at("找到这个字", Vector2(lbl_cx, cue_r.get_center().y - 1.0), 25, BROWN, 730, ref_r.position.x - content_left - 16.0)
		h.inkbox(ref_r, PAPER, 16, CORAL, 3)
		h.text_at(str(card.get("c", "")), ref_r.get_center(), 50, RED, 730, 56.0)

	# 选项字卡（严格匹配 v.rect("pick"+str(i))，所有选项视觉权重完全均等，不隐藏或指向答案）
	var order: Array = v.order
	var n: int = order.size()
	var step: float = 290.0 if n <= 2 else 235.0

	for i in range(n):
		var pick_id: String = "pick" + str(i)
		var fallback_cx: float = 640.0 + step * (float(i) - float(n - 1) * 0.5)
		var base_box: Rect2 = _get_rect(v, pick_id, h.center(fallback_cx, 360.0, 205.0, 225.0))
		var opt_idx: int = int(order[i])
		var opt_card: Dictionary = _safe_card(v, opt_idx)
		var opt_char: String = str(opt_card.get("c", ""))

		var is_pressed: bool = str(g.pressed) == pick_id
		var is_wrong: bool = wrong_idx == i and shake > 0.0
		var is_hit: bool = hold > 0.0 and hit == i

		var draw_r: Rect2 = base_box
		if is_wrong and motion:
			draw_r.position.x += sin(shake * 32.0) * 6.0
		if is_hit and motion:
			var lift: float = sin(clampf((0.6 - hold) / 0.6, 0.0, 1.0) * PI) * 8.0
			draw_r.position.y -= lift

		# 确定软糖卡边框色与底座色（未答对前不向正确答案倾斜任何高亮提示）
		var edge_c: Color = tone
		if is_hit:
			edge_c = MINT
		elif is_wrong:
			edge_c = WRONG_EDGE

		_draw_gummy_card(h, draw_r, 28, edge_c, is_pressed, is_hit, false)

		# 卡片内部轻淡十字米字暗纹 + 柔和圆体大字（weight=730）
		var card_center: Vector2 = draw_r.get_center()
		var grid_in: Rect2 = draw_r.grow(-24.0)
		h.draw_dashed_line(Vector2(grid_in.position.x, card_center.y), Vector2(grid_in.end.x, card_center.y), Color(0.90, 0.80, 0.69, 0.42), 1.6, 8.0)
		h.draw_dashed_line(Vector2(card_center.x, grid_in.position.y), Vector2(card_center.x, grid_in.end.y), Color(0.90, 0.80, 0.69, 0.42), 1.6, 8.0)
		var text_c: Color = JADE if is_hit else INK
		_draw_text_gummy(h, opt_char, card_center + Vector2(0.0, -3.0), 128, text_c, 730, draw_r.size.x - 42.0, 2.5)

		# 答对态：不压笔画的薄荷圈 + 右上薄荷对勾圆章 + 柔光星芒
		if is_hit:
			_draw_correct_badge(h, draw_r, motion, t)

	# 底部温暖操作引导条（与上方听音牌语义分工不重复）
	var foot_msg: String = "答对啦，去下一关吧！" if hold > 0.0 else ("点一点卡片，选出字宝宝" if voice_on else "看看上面，点出相同的字")
	h.foot(foot_msg, 642.0)


# ==============================================================================
# 3. trace 描画页：立体木糖书法画板 + 清晰净空米字格 + 领航起笔星箭 + 高对比方向箭 + 薄荷收笔点
# ==============================================================================

func _paint_trace(h, g, v) -> void:
	_ensure_trace_grid()
	var zone: int = int(v.zone)
	var index: int = int(v.index)
	var tone: Color = _safe_tone(v, zone)
	var card: Dictionary = _safe_card(v, index)
	var ch: String = str(card.get("c", ""))
	var py_str: String = str(card.get("py", ""))
	var motion: bool = bool(g.state.motion)
	var t: float = float(h.time)

	var trace_title: String = "描一描　" + ch
	if py_str != "":
		trace_title += "　" + py_str

	# 立体木糖书法画板（顶微提 8px 保持顶栏净空，下缘 y=550+4.5=554.5 在手机 20:9 极端 -46 foot_shift 下仍不碰底栏）
	var board_r: Rect2 = Rect2(348.0, 102.0, 584.0, 448.0)
	var frame_in: Rect2 = Rect2(356.0, 109.0, 568.0, 436.0)
	var paper_r: Rect2 = Rect2(364.0, 115.0, 552.0, 426.0)

	# 描写页专用安全区标题胶囊（严守顶部安全区与左右顶栏圆钮净空，且绝不压盖画板上缘）
	_draw_trace_title_chip(h, g, trace_title, board_r.position.y)

	# 4 层木糖立体画板：柔影 -> 厚木底托 -> 暖木糖边框 -> 奶油宣纸面
	_draw_soft_ellipse(h, Vector2(640.0, board_r.end.y + 4.5), 266.0, 7.5, SHADOW_WARM)
	h.inkbox(Rect2(board_r.position + Vector2(0.0, 4.5), board_r.size), WOOD_DEEP, 30, Color.TRANSPARENT, 0, true)
	h.inkbox(board_r, WOOD_FRAME, 30, WOOD_LIGHT, 4)
	h.inkbox(frame_in, CREAM, 24, _shell_soft(tone), 3)
	h.inkbox(paper_r, PAPER, 18, WARM_LINE, 2)
	_draw_gloss_bar(h, Rect2(board_r.position.x + 36.0, board_r.position.y + 5.5, board_r.size.x - 72.0, 5.5))

	# 四角木糖铆钉 + 居中规范米字格合并为单次静态网格绘制（仅首次构建，大幅减少抗锯齿圆与虚线开销）
	var white_tex: ImageTexture = _get_white_tex()
	_ensure_trace_board_mesh()
	if _trace_board_mesh != null:
		h.draw_mesh(_trace_board_mesh, white_tex)

	# 读取笔画数据与笔状态（严禁修改实际笔顺路径与判定，所有绘制严格绑定 v.paths 与 v.pen）
	var paths: Array = v.paths
	var total_strokes: int = paths.size()
	var cur_stroke: int = int(v.stroke)
	var base_w: float = _trace_width_for_count(total_strokes)
	var future_fill: Color = _trace_future_fill_for_count(total_strokes)
	var future_groove: Color = _trace_future_groove_for_count(total_strokes)

	# 按当前字、原始几何与笔宽做安全键缓存（切字、坐标缩放或笔宽变化时自动重建，绝不无界累积）
	_ensure_trace_stroke_cache(ch, index, paths, base_w)
	_ensure_trace_meshes(cur_stroke, base_w, future_fill, future_groove)

	# 第一遍：画尚未描到的未来笔画（整字凹槽 + 笔芯 + 柔和中脊合并为单个抗锯齿网格，1 次 draw call）
	if _trace_future_mesh != null:
		h.draw_mesh(_trace_future_mesh, white_tex)

	# 第二遍：画已经描完的笔画（逐笔薄荷软糖描边 + 主笔 + 连续高光合并为单个抗锯齿网格，1 次 draw call）
	if _trace_done_mesh != null:
		h.draw_mesh(_trace_done_mesh, white_tex)

	var demo_t: float = float(g.demo)
	var demo_on: bool = demo_t >= 0.0

	# 第三遍：画当前待描笔画（明确直观：暖金蜜桃轨 + 沿轨方向中轴 + 克制高对比方向箭 + 保底清晰薄荷终点 + 领航起笔星箭）
	if cur_stroke >= 0 and cur_stroke < total_strokes:
		var s_cur: PackedVector2Array = _trace_smooth_paths[cur_stroke]
		var cur_cum: PackedFloat32Array = _trace_cum_lens[cur_stroke]
		var stroke_len: float = _trace_lengths[cur_stroke]

		var pen_active: bool = bool(v.pen.active)
		var ink: PackedVector2Array = v.pen.ink
		var pen_len: float = float(v.pen.length)
		var pen_prog: float = float(v.pen.progress)
		var prog_f: float = clampf(pen_prog / maxf(pen_len, 0.001), 0.0, 1.0) if pen_len > 0.001 else 0.0
		var has_ink: bool = ink.size() > 1 or prog_f > 0.005
		var head_pt: Vector2 = _sample_polyline_cached(s_cur, cur_cum, prog_f) if (s_cur.size() >= 2 and pen_len > 0.001) else v.pen.head()
		var end_pt: Vector2 = s_cur[s_cur.size() - 1] if s_cur.size() >= 1 else head_pt
		var start_dir: Vector2 = _trace_tangent_at_cached(s_cur, cur_cum, stroke_len, prog_f)
		var show_end: bool = _trace_should_show_end(s_cur, head_pt, end_pt, stroke_len, base_w)

		# 未落笔且起笔对齐原起点（静止等待与示范期间）：底槽+蜜桃轨+虚线+终点+箭标合为 1 次 draw call
		var use_full_cur: bool = (
			not has_ink
			and prog_f <= 0.0001
			and s_cur.size() >= 2
			and pen_len > 0.001
			and head_pt.distance_squared_to(s_cur[0]) <= 0.25
			and _trace_cur_full_mesh != null
		)
		if use_full_cur:
			h.draw_mesh(_trace_cur_full_mesh, white_tex)
		else:
			# 当前笔柔光底槽与清晰温暖的蜜桃主轨
			if _trace_cur_track_mesh != null:
				h.draw_mesh(_trace_cur_track_mesh, white_tex)
			# 温和轨道虚线中轴（超短笔画省去杂碎虚线，合并为单次 draw_multiline）
			if stroke_len >= 72.0:
				_draw_track_guide_dashes_cached(h, s_cur, cur_cum, stroke_len, prog_f, base_w)
			# 终点中空靶环（去绿勾防未完成误导；超短点用紧凑微靶环，避免与起点红星拥挤）
			if show_end and _trace_cur_end_mesh != null:
				h.draw_mesh(_trace_cur_end_mesh, white_tex)
			elif s_cur.size() >= 2 and not show_end and head_pt.distance_to(end_pt) >= 20.0:
				_draw_soft_dot(h, end_pt, 5.2, PAPER)
				h.draw_circle(end_pt, 5.2, MINT, false, 2.0, true)
				_draw_soft_dot(h, end_pt, 1.7, MINT)
			# 沿平滑弧线的克制高对比方向箭标
			_draw_stroke_arrows_cached(h, _trace_cur_arrows, base_w, head_pt, end_pt, show_end, stroke_len)

		# 示范动效（g.demo 从 -1 至 1.98 秒，非负时沿平滑路径播示范）
		if demo_on:
			var demo_f: float = _trace_demo_progress(demo_t, stroke_len)
			_draw_demo_stroke_cached(h, s_cur, cur_cum, demo_f, base_w, motion)

		# 孩子已跟笔轨迹（与当前平滑底轨严丝合缝，细笔宽亦严格窄于主轨，收笔零跳变）
		var ink_w: float = maxf(9.5, base_w * 0.92)
		if has_ink and s_cur.size() >= 2 and prog_f > 0.005:
			var ink_pts: PackedVector2Array = _slice_polyline_cached(s_cur, cur_cum, prog_f)
			if ink_pts.size() >= 2:
				_draw_gummy_stroke(h, ink_pts, MINT, ink_w)
			elif ink_pts.size() == 1:
				_draw_soft_dot(h, ink_pts[0], ink_w * 0.48, MINT)
		elif ink.size() >= 2:
			_draw_gummy_stroke(h, ink, MINT, ink_w)
		elif ink.size() == 1:
			_draw_soft_dot(h, ink[0], ink_w * 0.48, MINT)

		# 起笔 / 续写领航星与高动态温和暖白流光
		if pen_active:
			var follow_r: float = clampf(base_w * 0.54, 10.5, 20.0)
			h.draw_circle(head_pt, follow_r, Color(1.0, 1.0, 1.0, 0.92), false, 3.0, true)
			_draw_soft_dot(h, head_pt, follow_r * 0.44, MINT)
		elif not demo_on:
			# 高动态时沿轨道轻滑暖白光滴（覆盖短笔画，避让起点与终点，强化行笔方向感）
			if motion and not has_ink and stroke_len >= 42.0:
				var flow_rate: float = 0.58 if stroke_len < 86.0 else 0.48
				var flow_f: float = fmod(t * flow_rate, 1.0)
				_draw_flow_runner_cached(h, s_cur, cur_cum, stroke_len, flow_f, base_w)

			# 唯一朱红起笔领航锚点：与语音“从星星开始”一致，按剩余跨度收敛指向避免撞终点
			_draw_trace_start_hint(h, head_pt, start_dir, stroke_len, base_w, motion, t, head_pt.distance_to(end_pt))
	elif total_strokes > 0:
		# 全部笔画描完时的温柔庆祝星辉（同步对齐新米字格四角内缩 24px）
		var done_corners: Array = [
			Vector2(460.0, 148.0),
			Vector2(820.0, 148.0),
			Vector2(460.0, 508.0),
			Vector2(820.0, 508.0)
		]
		for ci in range(done_corners.size()):
			var corner: Vector2 = done_corners[ci]
			var sr: float = 12.0 + (3.0 * sin(t * 4.0) if motion else 0.0)
			h.sparkle(corner, sr, HONEY)

	# 底部控件层级与非按钮进度条（暂停弹窗打开时隐藏，避免在弹窗底边外露）
	if not bool(g.paused):
		_sync_trace_bottom_controls(h, g, v, demo_on, motion, t)
		_draw_trace_progress_indicator(h, g, total_strokes, cur_stroke)


# ==============================================================================
# 4. award 奖励页：1.35 秒单字立体邮票绽放并飞入右上邮袋，低动态为静态
# ==============================================================================

func _paint_award(h, g, v) -> void:
	var zone: int = int(v.zone)
	var index: int = int(v.index)
	var tone: Color = _safe_tone(v, zone)
	var accent: Color = _safe_accent(v, zone)
	var card: Dictionary = _safe_card(v, index)
	var ch: String = str(card.get("c", ""))
	var motion: bool = bool(g.state.motion)
	var t: float = float(h.time)
	var raw_elapsed: float = maxf(0.0, float(g.elapsed))
	var elapsed: float = clampf(raw_elapsed, 0.0, 1.35)
	var foot_y: float = 642.0 + float(g.layout.foot_shift)

	h.title_chip("收获新邮票" if v.new_look=="" else "第一枚邮票　玫瑰队长来啦")

	var center_pos: Vector2 = Vector2(640.0, 326.0)
	var bag_pos: Vector2 = Vector2(916.0, 178.0)

	if not motion:
		# 低动态模式：优雅静态居中展示，零位移零闪烁，明确为自动收章过场
		h.draw_circle(center_pos, 198.0, Color(1.0, 0.94, 0.72, 0.32), true, -1.0, true)
		h.draw_circle(center_pos, 166.0, Color(1.0, 0.98, 0.90, 0.45), true, -1.0, true)
		_draw_single_sticker(h, center_pos, 0.0, 1.0, v, index, card, tone, accent, true)
		for k in range(6):
			var ang: float = TAU * float(k) / 6.0 - 0.4
			var sp: Vector2 = center_pos + Vector2(cos(ang) * 204.0, sin(ang) * 188.0)
			h.sparkle(sp, 12.0 if k % 2 == 0 else 9.0, HONEY if k % 2 == 0 else CREAM)
		_draw_auto_cutscene_pill(h, g, "“" + ch + "”字邮票已自动收好！", foot_y, tone, true, false, t, false, elapsed)
		return

	# 高动态模式（保持原 1.35 秒三段式：0..0.32 绽放 -> 0.32..0.82 展示 -> 0.82..1.35 抛物线飞入邮袋）
	var pop_t: float = clampf(elapsed / 0.32, 0.0, 1.0)
	var fly_t: float = clampf((elapsed - 0.82) / 0.45, 0.0, 1.0)
	var bag_t: float = clampf((elapsed - 0.72) / 0.20, 0.0, 1.0)
	var land_t: float = clampf((elapsed - 1.22) / 0.13, 0.0, 1.0)
	var burst_t: float = clampf((raw_elapsed - 1.22) / 0.42, 0.0, 1.0)

	# 背景绽放柔和光环与星芒（严格收在中央安全区，远离左右两侧角色）
	var aura_a: float = sin(pop_t * PI * 0.5) * (1.0 - fly_t)
	if aura_a > 0.02:
		h.draw_circle(center_pos, 140.0 + 72.0 * pop_t, Color(1.0, 0.91, 0.62, 0.30 * aura_a), true, -1.0, true)
		h.draw_circle(center_pos, 118.0 + 48.0 * pop_t, Color(1.0, 0.98, 0.90, 0.42 * aura_a), true, -1.0, true)
		for k in range(8):
			var ang: float = TAU * float(k) / 8.0 + elapsed * 0.5
			var dist: float = 152.0 + 58.0 * pop_t
			var sp: Vector2 = center_pos + Vector2(cos(ang), sin(ang)) * dist
			var sr: float = (13.0 if k % 2 == 0 else 9.0) * aura_a
			h.sparkle(sp, sr, HONEY if k % 2 == 0 else CREAM)

	# 右上小贴纸邮袋在 0.72 秒后俏皮浮现，飞入阶段配暖金迎袋光环，入袋后亮起收好对勾章
	if bag_t > 0.01:
		var bag_bump: float = 1.0 + sin(land_t * PI) * 0.16
		var bag_scale: float = smoothstep(0.0, 1.0, bag_t) * bag_bump
		if fly_t > 0.05 and land_t < 0.85:
			var bag_pulse: float = sin(t * 7.0) * 0.5 + 0.5
			h.draw_circle(bag_pos, 54.0 + 7.0 * bag_pulse, Color(HONEY.r, HONEY.g, HONEY.b, (0.34 + 0.24 * bag_pulse) * bag_t), false, 3.4, true)
		_draw_sticker_pouch(h, bag_pos, bag_scale, tone, accent)
		if land_t >= 0.75:
			var pouch_ck: Vector2 = bag_pos + Vector2(36.0, -26.0)
			h.draw_circle(pouch_ck + Vector2(0.0, 1.8), 13.0, SHADOW_WARM, true, -1.0, true)
			h.draw_circle(pouch_ck, 13.0, ICING, true, -1.0, true)
			h.draw_circle(pouch_ck, 10.4, MINT, true, -1.0, true)
			h.symbol("yes", pouch_ck, 6.2, WHITE)

	# 计算贴纸当前位置、旋转与缩放
	var sticker_pos: Vector2 = center_pos
	var sticker_rot: float = 0.0
	var sticker_scale: float = 1.0
	var ctrl: Vector2 = Vector2(792.0, 152.0)

	if elapsed < 0.32:
		# Q 弹放大过冲
		var s_ease: float = smoothstep(0.0, 1.0, pop_t)
		sticker_scale = lerpf(0.32, 1.0, s_ease) + sin(pop_t * PI) * 0.14
		sticker_rot = -0.10 * (1.0 - s_ease)
	elif elapsed < 0.82:
		# 中央闪耀悬停
		var hover_t: float = elapsed - 0.32
		sticker_pos.y += sin(hover_t * 6.5) * 4.0
		sticker_rot = sin(hover_t * 4.0) * 0.025
		sticker_scale = 1.0
	else:
		# 抛物线轻盈飞入右上贴纸袋，绘制清晰不压邮票正面的流光拖尾与前进方向箭
		var f: float = smoothstep(0.0, 1.0, fly_t)
		sticker_pos = _quad_bezier_point(center_pos, ctrl, bag_pos, f)
		sticker_scale = lerpf(1.0, 0.24, f)
		sticker_rot = lerpf(0.0, 0.24, f)
		var trail_a: float = 1.0 - smoothstep(0.86, 1.0, fly_t)
		var clear_r: float = (146.0 * sticker_scale) if land_t < 0.85 else 0.0
		_draw_flight_comet(h, center_pos, ctrl, bag_pos, f, 0.62, sticker_pos, clear_r, tone, trail_a)
		if fly_t < 0.62:
			var f_ahead: float = clampf(f + 0.28, 0.0, 0.86)
			var pt_ahead: Vector2 = _quad_bezier_point(center_pos, ctrl, bag_pos, f_ahead)
			if pt_ahead.distance_to(sticker_pos) >= clear_r + 14.0 and pt_ahead.distance_to(bag_pos) >= 54.0:
				var dir_ahead: Vector2 = _quad_bezier_tangent(center_pos, ctrl, bag_pos, f_ahead)
				_draw_flight_chevron(h, pt_ahead, dir_ahead, 7.8, HONEY, 0.88 * (1.0 - fly_t * 0.5))

	# 绘制飞入贴纸（使用 transform 缩放，位于拖尾之上确保层次清楚，绝不污染 h.inkbox 缓存）
	if land_t < 0.85:
		_draw_single_sticker(h, sticker_pos, sticker_rot, sticker_scale, v, index, card, tone, accent, elapsed >= 0.26)

	# 入袋瞬间在邮袋口上方炸开 5 颗可爱小星芒（语音拖尾期间自然淡出不僵直，且远离右侧少女头部）
	if raw_elapsed > 1.22 and burst_t < 1.0:
		var burst_a: float = 1.0 - burst_t * 0.82
		for k in range(5):
			var ang: float = -PI * 0.85 + float(k) * (PI * 0.7 / 4.0)
			var burst_p: Vector2 = bag_pos + Vector2(cos(ang), sin(ang)) * (34.0 + 34.0 * burst_t)
			var bcol: Color = HONEY if k % 2 == 0 else MINT
			h.sparkle(burst_p, 11.0 * (1.0 - burst_t * 0.45), Color(bcol.r, bcol.g, bcol.b, burst_a))

	var award_done: bool = land_t >= 0.75
	var award_msg: String = "获得“" + ch + "”字邮票，自动收好中…"
	if award_done:
		award_msg = "“" + ch + "”字邮票收进袋子啦！"
	elif fly_t > 0.02:
		award_msg = "正在把“" + ch + "”字邮票收进袋子…"
	_draw_auto_cutscene_pill(h, g, award_msg, foot_y, tone, award_done, motion, t, false, elapsed)


# ==============================================================================
# 5. review 语境复习页：配词缺口信封 + 四选一可拖拽邮票 + 四颗进度糖豆
# ==============================================================================

func _paint_review(h, g, v) -> void:
	var zone: int = int(v.zone)
	var group: int = int(v.group)
	var index: int = int(v.index)
	var mixed: bool = bool(v.mixed)
	var tone: Color = _safe_tone(v, zone)
	var accent: Color = _safe_accent(v, zone)
	var card: Dictionary = _safe_card(v, index)
	var motion: bool = bool(g.state.motion)
	var voice_on: bool = bool(g.state.voice)
	var t: float = float(h.time)
	var hold: float = float(v.hold)
	var hit: int = int(v.hit)
	var errors: int = int(v.errors)
	var idle: float = float(g.idle)
	var wrong_idx: int = int(g.wrong)
	var shake: float = float(g.shake)
	var dragging: bool = bool(g.dragging)
	var selected: int = int(g.selected)
	var pointer: Vector2 = g.pointer

	var title_str: String = "漂流来信" if mixed else _group_name(v, group)
	h.title_chip(title_str)

	# --- 上方童话配词信封（严格对齐 v.rect("mail") = Rect2(344, 119, 592, 150)） ---
	var mail_r: Rect2 = _get_rect(v, "mail", Rect2(344.0, 119.0, 592.0, 150.0))
	var mail_pressed: bool = str(g.pressed) == "mail"
	var stripe_a: Color = MINT if mixed else tone
	var stripe_b: Color = HONEY if mixed else CORAL
	var hovering_mail: bool = dragging and selected >= 0 and mail_r.grow(38.0).has_point(pointer)
	var mail_nudge: bool = (errors >= 2 or idle > 7.0) and hold <= 0.0 and not dragging and selected < 0

	var draw_mail: Rect2 = Rect2(mail_r.position + Vector2(0.0, 3.0 if mail_pressed else 0.0), mail_r.size)
	if mail_nudge:
		var nudge_pad: float = 4.0 + (2.4 * sin(t * 4.2) if motion else 1.5)
		_draw_round_ring(h, draw_mail.grow(nudge_pad), 27.0, Color(HONEY.r, HONEY.g, HONEY.b, 0.58), 4.2)
	h.inkbox(Rect2(draw_mail.position + Vector2(0.0, 4.0 if mail_pressed else 8.0), draw_mail.size), CARAMEL, 24, Color.TRANSPARENT, 0, true)
	h.inkbox(draw_mail, CREAM, 24, MINT if hovering_mail else (HONEY if mixed else accent), 5 if hovering_mail else 4)

	# 立体信封顶盖微折痕与右上邮戳纹（呼应投递仪式信封语言，不读字也能一眼认出是信封）
	var flap_y0: float = draw_mail.position.y + 18.0
	var flap_mid: Vector2 = Vector2(draw_mail.get_center().x, draw_mail.position.y + 42.0)
	var flap_col: Color = Color(0.76, 0.54, 0.36, 0.24)
	h.draw_line(Vector2(draw_mail.position.x + 26.0, flap_y0), flap_mid, flap_col, 2.0, true)
	h.draw_line(Vector2(draw_mail.end.x - 26.0, flap_y0), flap_mid, flap_col, 2.0, true)

	# 信封上下航空装饰彩条（右上避让邮戳与火漆印，避免压叠）
	var right_margin: float = 78.0
	var seg_span: float = maxf(30.0, draw_mail.size.x - 28.0 - right_margin)
	var seg_count: int = int(seg_span / 30.0)
	for j in range(seg_count):
		var sx: float = draw_mail.position.x + 28.0 + float(j) * 30.0
		var seg_c: Color = stripe_a if j % 2 == 0 else stripe_b
		h.draw_line(Vector2(sx, draw_mail.position.y + 10.0), Vector2(sx + 15.0, draw_mail.position.y + 10.0), seg_c, 4.2, true)
		h.draw_line(Vector2(sx, draw_mail.end.y - 10.0), Vector2(sx + 15.0, draw_mail.end.y - 10.0), seg_c, 4.2, true)

	# 信封右上邮戳波浪与火漆小印（普通组用暖红爱心火漆，漂流来信用金星薄荷波浪邮戳）
	_draw_envelope_postmark(h, Vector2(draw_mail.end.x - 42.0, draw_mail.position.y + 44.0), mixed, tone, accent)

	# 信封内部“放大 4:3 真实绘本插画窗 + 竖虚线 + 唯一清晰空槽”按满词宽居中平衡，答对瞬间配图不横跳
	var target_c: String = str(card.get("c", ""))
	var word_s: String = str(card.get("word", ""))
	var py_str: String = str(card.get("py", ""))
	var answered: bool = hold > 0.0
	var illus_tex: Texture2D = _safe_illustration(v, index)
	var has_illus: bool = illus_tex != null
	var pic_w: float = 152.0 if has_illus else 0.0
	var pic_h: float = 114.0
	var div_gap: float = 28.0 if has_illus else 0.0

	var avail_left: float = draw_mail.position.x + 22.0
	var avail_right: float = draw_mail.end.x - 74.0
	var avail_w: float = maxf(240.0, avail_right - avail_left)
	var est_span: float = _measure_review_word_span(h, word_s, target_c, voice_on)
	var combo_w: float = pic_w + div_gap + est_span
	var left_inset: float = clampf((avail_w - combo_w) * 0.5, 0.0, 88.0)

	var word_x: float = avail_left + left_inset
	if has_illus:
		var illu_r: Rect2 = Rect2(avail_left + left_inset, draw_mail.get_center().y - pic_h * 0.5, pic_w, pic_h)
		h.inkbox(Rect2(illu_r.position + Vector2(0.0, 2.5), illu_r.size), WARM_BEIGE, 14)
		h.inkbox(illu_r, PAPER, 14, _shell_soft(tone), 2)
		var art_r: Rect2 = illu_r.grow(-3.0)
		_draw_rounded_illustration(h, illus_tex, art_r, 11.0, WHITE)
		_draw_round_ring(h, art_r, 11.0, Color(1.0, 0.99, 0.95, 0.92), 2.0)
		var div_x: float = illu_r.end.x + div_gap * 0.5
		h.draw_dashed_line(Vector2(div_x, draw_mail.position.y + 24.0), Vector2(div_x, draw_mail.end.y - 24.0), WARM_LINE, 2.0, 7.0)
		word_x = div_x + div_gap * 0.5

	# 无声模式优先靠配图、词义语境与唯一拼音解题，避免起手泄字；出错或久停后再显浅色参照字保底可解
	var silent_fallback: bool = (not voice_on) and (errors >= 1 or idle > 6.5 or (not has_illus and py_str == ""))
	var word_right: float = maxf(word_x + est_span, avail_right - left_inset)
	var word_area_w: float = clampf(word_right - word_x, 96.0, maxf(96.0, avail_right - word_x))
	var word_area: Rect2 = Rect2(word_x, draw_mail.position.y + 16.0, word_area_w, draw_mail.size.y - 32.0)
	var slot_rect: Rect2 = _draw_review_word_slots(
		h,
		word_area,
		word_s,
		target_c,
		py_str,
		voice_on,
		silent_fallback,
		answered,
		hovering_mail or (selected >= 0 and not dragging),
		motion,
		t
	)

	# 拖拽或按住字卡时，在唯一空槽右上角轻柔引导落印（严守信封内净空，不压顶彩条与无声拼音）
	if (dragging or selected >= 0) and not answered and slot_rect.size.x > 1.0:
		var drop_tint: Color = MINT if hovering_mail else HONEY
		var drop_y_off: float = 8.0 if ((not voice_on) and py_str != "") else 2.0
		var h_pt: Vector2 = Vector2(
			minf(avail_right - 14.0, slot_rect.end.x + 2.0),
			maxf(draw_mail.position.y + 32.0, slot_rect.position.y + drop_y_off)
		)
		_draw_review_drop_hint(h, h_pt, drop_tint, motion, t)

	# --- 中部四枚可点按 / 拖拽邮票印章（四卡视觉权重完全均等，不向正确答案或任一选项倾斜指向） ---
	var order: Array = v.order
	var n: int = order.size()
	var card_top_y: float = 319.0
	if n > 0:
		card_top_y = _review_card_rect(h, v, 0, n).position.y
	if not answered:
		_draw_review_lift_cue(h, draw_mail, card_top_y, hovering_mail, dragging, motion, t)

	for i in range(n):
		var pick_id: String = "pick" + str(i)
		var base_box: Rect2 = _review_card_rect(h, v, i, n)
		var opt_idx: int = int(order[i])
		var opt_card: Dictionary = _safe_card(v, opt_idx)
		var opt_char: String = str(opt_card.get("c", ""))

		var is_dragged: bool = dragging and selected == i
		var is_selected: bool = (not dragging) and selected == i
		var is_pressed: bool = str(g.pressed) == pick_id
		var is_wrong: bool = wrong_idx == i and shake > 0.0
		var is_hit: bool = hold > 0.0 and hit == i

		var draw_r: Rect2 = base_box
		if is_wrong and motion:
			draw_r.position.x += sin(shake * 32.0) * 6.0
		if is_selected and hold <= 0.0:
			draw_r.position.y -= 6.0
		if is_hit and motion:
			var lift: float = sin(clampf((0.6 - hold) / 0.6, 0.0, 1.0) * PI) * 7.0
			draw_r.position.y -= lift

		if is_dragged:
			# 原位呈温柔压痕凹槽，表达已被手指捏起
			h.inkbox(draw_r, SLOT_GHOST, 24, WARM_LINE, 3)
			h.text_at(opt_char, draw_r.get_center(), 102, GHOST_TEXT, 730, draw_r.size.x - 30.0)
		else:
			var edge_c: Color = tone
			if is_hit:
				edge_c = MINT
			elif is_wrong:
				edge_c = WRONG_EDGE
			elif is_selected:
				edge_c = CORAL

			_draw_gummy_card(h, draw_r, 24, edge_c, is_pressed, is_hit, is_selected)
			# 精致邮票内虚线压边 + 柔和圆体大字（weight=730）
			_draw_sticker_trim(h, draw_r.grow(-10.0), WARM_LINE)
			_draw_text_gummy(h, opt_char, draw_r.get_center() + Vector2(0.0, -2.0), 104, JADE if is_hit else INK, 730, draw_r.size.x - 30.0, 2.5)

			if is_selected and hold <= 0.0:
				var up_y: float = draw_r.position.y - 10.0 - (sin(t * 5.0) * 2.5 if motion else 0.0)
				var up_x: float = draw_r.get_center().x
				h.line([Vector2(up_x - 8.0, up_y + 4.0), Vector2(up_x, up_y - 4.0), Vector2(up_x + 8.0, up_y + 4.0)], CORAL, 4.0)

			if is_hit:
				_draw_correct_badge(h, draw_r, motion, t)

	# --- 四颗进度糖豆（y=536 高 40，兼容手机极端 -46 foot_shift 屏幕零压叠） ---
	var round_no: int = clampi(int(v.round_no), 0, 4)
	_draw_progress_beans(h, Vector2(640.0, 536.0), 4, round_no, answered, tone, motion, t)

	# --- 底部通用图文引导条（低干扰小图解表达“点选/拖入”，零泄题、不指向任一真实选项） ---
	_draw_review_guide_bar(
		h,
		g,
		tone,
		mixed,
		voice_on,
		answered,
		dragging,
		selected,
		hovering_mail,
		word_s,
		motion,
		t
	)

	# --- 跟手拖拽浮空印章（最顶层渲染，视觉紧贴手指上方） ---
	if dragging and selected >= 0 and selected < n:
		var sel_idx: int = int(order[selected])
		var sel_char: String = str(_safe_card(v, sel_idx).get("c", ""))
		var at: Vector2 = pointer + Vector2(0.0, -34.0)
		var seal_r: Rect2 = h.center(at.x, at.y, 122.0, 122.0)
		_draw_soft_ellipse(h, at + Vector2(0.0, 62.0), 46.0, 12.0, SHADOW_WARM)
		h.inkbox(seal_r, CREAM, 20, MINT if hovering_mail else RED, 6, true)
		h.inkbox(seal_r.grow(-11.0), PAPER, 12, MINT if hovering_mail else RED, 2)
		h.text_at(sel_char, at, 82, JADE if hovering_mail else RED, 730, 96.0)


# ==============================================================================
# 6. send 投递演出页：通透 3D 主舞台 + 投递方向动态拖尾 + 非按钮自动过场字幕
# ==============================================================================

func _paint_send(h, g, v) -> void:
	var zone: int = int(v.zone)
	var group: int = int(v.group)
	var mixed: bool = bool(v.mixed)
	var tone: Color = _safe_tone(v, zone)
	var accent: Color = _safe_accent(v, zone)
	var motion: bool = bool(g.state.motion)
	var t: float = float(h.time)
	var elapsed: float = float(g.elapsed)
	var arrived: bool = (not motion) or elapsed >= 2.24

	var grp_str: String = _group_name(v, group)
	var title_str: String = "漂流信出发" if mixed else ((grp_str + "　投递") if grp_str != "" else "心愿投递")
	h.title_chip(title_str)

	# 顶部天幕开阔区柔和彩光星辉（避开中央 3D 邮筒 x=460..820 与两侧 3D 角色，增强投递仪式感）
	var arch_pts: Array[Vector2] = [
		Vector2(256.0, 148.0),
		Vector2(382.0, 126.0),
		Vector2(898.0, 126.0),
		Vector2(1024.0, 148.0),
		Vector2(276.0, 466.0),
		Vector2(1004.0, 466.0)
	]
	for i in range(arch_pts.size()):
		var pt: Vector2 = arch_pts[i]
		var bob: float = sin(t * 3.2 + float(i) * 1.3) * 4.0 if motion else 0.0
		var sr: float = (12.0 if arrived else 9.5) + (3.2 * sin(t * 3.8 + float(i) * 1.4) if motion else 0.0)
		var col: Color = HONEY if i % 2 == 0 else CREAM
		h.sparkle(pt + Vector2(0.0, bob), sr, col)

	# 4 封 3D 信封入筒动效的动态拖尾、方向箭、入槽迎光与入筒后欢庆小星尾迹（严守层次，不压信封正面与角色）
	if motion and elapsed < 2.60:
		_draw_send_delivery_effects(h, elapsed, t)

	# 送达瞬间（与 3D 邮筒小旗升起及花星绽放同步，低动态直接呈圆满态）：内收于开阔区，远离两侧角色手脸
	if arrived:
		var bloom_f: float = clampf((elapsed - 2.24) / 0.52, 0.0, 1.0) if motion else 1.0
		var fest_items: Array = [
			[Vector2(342.0, 214.0), "heart", CORAL],
			[Vector2(938.0, 214.0), "heart", BERRY],
			[Vector2(340.0, 336.0), "star", HONEY],
			[Vector2(940.0, 336.0), "star", MINT],
			[Vector2(448.0, 152.0), "star", accent],
			[Vector2(832.0, 152.0), "star", tone]
		]
		for fi in range(fest_items.size()):
			var item: Array = fest_items[fi]
			var fp: Vector2 = item[0]
			var fshape: String = str(item[1])
			var fcol: Color = item[2]
			var drift: float = sin(t * 4.0 + float(fi) * 1.1) * 5.0 if motion else 0.0
			var fsz: float = (9.5 if fshape == "star" else 8.8) * bloom_f
			if fsz > 1.2:
				h.emblem(fp + Vector2(0.0, drift - 8.0 * bloom_f), fsz, Color(fcol.r, fcol.g, fcol.b, 0.88 * bloom_f), fshape)

	# 底部非按钮自动投递进度字幕条（去假按钮厚底托与红圆钮，配 4 封信实时进筒进度珠，随 layout.foot_shift 联动）
	var msg: String = "漂流心愿信送达啦！" if mixed else "4封心愿信送达啦！"
	if motion:
		if elapsed < 0.30:
			msg = "漂流心愿信自动出发…" if mixed else "4封心愿信自动出发…"
		elif elapsed < 2.24:
			msg = "漂流信正在飞进邮筒…" if mixed else "心愿信自动飞进邮筒…"

	var foot_y: float = 642.0 + float(g.layout.foot_shift)
	_draw_auto_cutscene_pill(h, g, msg, foot_y, tone, arrived, motion, t, true, elapsed)


# ==============================================================================
# 7. prize 收官奖励页：精装立体大邮票册（组图/星光 + 组名/漂流来信 + 四枚邮票）
# ==============================================================================

func _paint_prize(h, g, v) -> void:
	var zone: int = int(v.zone)
	var group: int = int(v.group)
	var mixed: bool = bool(v.mixed)
	var tone: Color = _safe_tone(v, zone)
	var accent: Color = _safe_accent(v, zone)
	var motion: bool = bool(g.state.motion)
	var t: float = float(h.time)

	var grp_name: String = "漂流来信" if mixed else _group_name(v, group)
	var prize_title: String = "漂流来信" if mixed else ((grp_name + "　集齐啦") if grp_name != "" else "邮票集齐啦")
	h.title_chip(prize_title if v.new_look=="" else str(v.new_look)+"来啦")

	# 精装立体大贴纸册（x=316..964, y=110..534，底影 542 在极端 -46 foot_shift 下距底栏按钮顶 553 留足 11px）
	var book_r: Rect2 = Rect2(316.0, 110.0, 648.0, 424.0)
	var cover_tone: Color = HONEY if mixed else tone
	var cover_dark: Color = CARAMEL_DEEP if mixed else _shell_dark(tone)
	var cover_soft: Color = HONEY_LIGHT if mixed else _shell_soft(tone)

	# 接地暖影 + 精装硬壳 + 叠层厚书页边缘 + 内衬纪念纸框（增强实体绘本展台层次）
	_draw_soft_ellipse(h, Vector2(640.0, book_r.end.y + 13.0), book_r.size.x * 0.45, 11.0, SHADOW_WARM)
	h.inkbox(Rect2(book_r.position + Vector2(0.0, 8.0), book_r.size), cover_dark, 34, Color.TRANSPARENT, 0, true)
	h.inkbox(book_r, cover_soft, 34, ICING, 5)
	h.inkbox(book_r.grow(-9.0), Color("#f6ead0"), 28)
	var inner_r: Rect2 = book_r.grow(-14.0)
	h.inkbox(Rect2(inner_r.position + Vector2(0.0, 4.0), inner_r.size), WARM_BEIGE, 24)
	h.inkbox(inner_r, CREAM, 24, ICING, 2)
	_draw_round_ring(h, inner_r.grow(-8.0), 18.0, Color(WARM_LINE.r, WARM_LINE.g, WARM_LINE.b, 0.56), 1.6)
	_draw_gloss_bar(h, Rect2(inner_r.position.x + 34.0, inner_r.position.y + 7.0, inner_r.size.x - 68.0, 9.0))

	# 纪念册四角温柔圆点花边护角（取代尖角三角形）
	_draw_album_corners(h, inner_r, accent if not mixed else MINT)

	# 读取本组/本题四字索引并直读 3D 绘本插图缓存（全程零扁平 Emoji）
	var four_ids: Array = _prize_char_indices(v, group, mixed)
	var letters_fallback: String = _group_letters(v, group)
	var cards_arr: Array = v.cards
	var four_illus: Array[Texture2D] = []
	for i in range(4):
		var cid: int = int(four_ids[i]) if i < four_ids.size() else -1
		four_illus.append(_safe_illustration(v, cid))

	# --- 上半部：精装纪念勋章 + 组名丝带（收紧上中纵向留白，给下方邮票与底角留足呼吸空间） ---
	var crest_cx: float = 640.0
	var crest_cy: float = 186.0 + (sin(t * 2.2) * 2.2 if motion else 0.0)
	var crest_r: Rect2 = h.center(crest_cx, crest_cy, 134.0, 108.0)

	# 勋章两侧对称立体软糖彩带翼与浮雕小爱心
	var wing_inner: float = 42.0
	var wing_outer: float = 152.0
	var wing_base: Color = accent if not mixed else MINT
	var wing_face: Color = wing_base.lerp(CREAM, 0.22)
	var wing_dark: Color = _shell_dark(wing_base)
	for side_i in range(2):
		var dir: float = -1.0 if side_i == 0 else 1.0
		var wing_pts: PackedVector2Array = PackedVector2Array([
			Vector2(crest_cx + dir * wing_inner, crest_cy - 15.0),
			Vector2(crest_cx + dir * wing_outer, crest_cy - 19.0),
			Vector2(crest_cx + dir * (wing_outer - 13.0), crest_cy + 1.0),
			Vector2(crest_cx + dir * wing_outer, crest_cy + 21.0),
			Vector2(crest_cx + dir * wing_inner, crest_cy + 17.0)
		])
		var wing_sh: PackedVector2Array = PackedVector2Array()
		for wpt in wing_pts:
			wing_sh.append(wpt + Vector2(0.0, 4.5))
		h.draw_colored_polygon(wing_sh, wing_dark)
		h.draw_colored_polygon(wing_pts, wing_face)
		var hi_a: Vector2 = Vector2(crest_cx + dir * (wing_inner + 12.0), crest_cy - 8.5)
		var hi_b: Vector2 = Vector2(crest_cx + dir * (wing_outer - 14.0), crest_cy - 11.5)
		h.line([hi_a, hi_b], Color(1.0, 0.99, 0.95, 0.48), 4.0)
		var wing_ring: PackedVector2Array = wing_pts.duplicate()
		wing_ring.append(wing_pts[0])
		h.draw_polyline(wing_ring, ICING, 2.2, true)
		var emb_p: Vector2 = Vector2(crest_cx + dir * (wing_outer - 34.0), crest_cy + 1.0)
		h.emblem(emb_p + Vector2(0.0, 2.2), 10.0, wing_dark, "heart" if not mixed else "star")
		h.emblem(emb_p, 10.0, WHITE, "heart" if not mixed else "star")

	# 勋章主体：精装心愿星冠印章（杜绝扁平 Emoji 徽章，与下方四格 3D 绘本邮票风格统一）
	h.draw_circle(Vector2(crest_cx, crest_cy), 70.0, Color(1.0, 0.93, 0.68, 0.34), true, -1.0, true)
	if mixed:
		h.inkbox(Rect2(crest_r.position + Vector2(0.0, 5.0), crest_r.size), WARM_BEIGE, 24)
		h.inkbox(crest_r, PAPER, 24, cover_tone, 4)
		_draw_starlight_emblem(h, Vector2(crest_cx, crest_cy), motion, t, 0.88)
	else:
		_draw_group_seal_emblem(h, Vector2(crest_cx, crest_cy), tone, accent, motion, t)

	# 勋章正下方组名彩色铭牌
	var ribbon_y: float = 266.0
	var ribbon_w: float = clampf(float(grp_name.length()) * 34.0 + 76.0, 196.0, 340.0)
	var ribbon_r: Rect2 = h.center(640.0, ribbon_y, ribbon_w, 40.0)
	h.inkbox(Rect2(ribbon_r.position + Vector2(0.0, 4.0), ribbon_r.size), cover_dark, 20)
	h.inkbox(ribbon_r, CORAL if mixed else tone, 20, ICING, 3)
	_draw_gloss_bar(h, Rect2(ribbon_r.position.x + 22.0, ribbon_r.position.y + 5.0, ribbon_r.size.x - 44.0, 5.0))
	h.text_at(grp_name, Vector2(640.0, ribbon_y - 1.0), 24, WHITE, 730, ribbon_w - 26.0)
	var rib_sr: float = 8.5 + (2.0 * sin(t * 3.5) if motion else 0.0)
	h.sparkle(Vector2(ribbon_r.position.x - 18.0, ribbon_y), rib_sr, HONEY)
	h.sparkle(Vector2(ribbon_r.end.x + 18.0, ribbon_y), rib_sr, HONEY)

	# --- 下半部：内嵌浅杏陈列托槽 + 四枚奶油白齿孔纪念字邮票（128×158，柔和圆体大字 + 4:3 真实绘本窗） ---
	var tray_r: Rect2 = Rect2(344.0, 308.0, 592.0, 178.0)
	h.inkbox(tray_r, Color("#f7ebd4"), 18, WARM_LINE, 2)

	for i in range(4):
		var sx: float = 412.0 + float(i) * 152.0
		var sy: float = 394.0 + (sin(t * 2.5 + float(i) * 0.9) * 2.4 if motion else 0.0)
		var st_r: Rect2 = h.center(sx, sy, 128.0, 158.0)

		h.stamp_box(st_r, PAPER, ICING, Color("#d8c09c"), 14, 4.5, 2.8, 19.0, false)

		var char_idx: int = int(four_ids[i]) if i < four_ids.size() else -1
		var itex: Texture2D = four_illus[i]
		var ch_str: String = ""
		if char_idx >= 0 and char_idx < cards_arr.size():
			var c_dict: Dictionary = cards_arr[char_idx]
			ch_str = str(c_dict.get("c", ""))
			# 严格 4:3 精装绘本画窗（112×85 外框 / 108×81 净绘本图，无 Emoji 降级）
			var pic_r: Rect2 = Rect2(st_r.position.x + 8.0, st_r.position.y + 12.0, 112.0, 85.0)
			if itex != null:
				var art_r: Rect2 = pic_r.grow(-2.0)
				_draw_rounded_illustration(h, itex, art_r, 10.0, WHITE)
				_draw_round_ring(h, art_r, 10.0, WARM_LINE, 2.0)
				h.line([Vector2(art_r.position.x + 14.0, art_r.position.y + 4.5), Vector2(art_r.end.x - 14.0, art_r.position.y + 4.5)], Color(1.0, 0.99, 0.96, 0.22), 2.4)
			else:
				h.inkbox(pic_r, CREAM, 12, WARM_LINE, 2)
				h.emblem(pic_r.get_center(), 20.0, HONEY, "star")
		elif i < letters_fallback.length():
			ch_str = letters_fallback.substr(i, 1)

		_draw_text_gummy(h, ch_str, Vector2(sx, st_r.end.y - 31.5), 42, INK, 730, 102.0, 1.5)

		# 右上角迷你薄荷绿完成勾圆章：微外扩对齐齿孔外角，彻底避免压盖内部插画角落
		var chk_p: Vector2 = Vector2(st_r.end.x + 2.0, st_r.position.y - 2.0)
		h.draw_circle(chk_p + Vector2(0.0, 2.0), 10.5, SHADOW_WARM, true, -1.0, true)
		h.draw_circle(chk_p, 10.5, ICING, true, -1.0, true)
		h.draw_circle(chk_p, 8.4, MINT, true, -1.0, true)
		h.symbol("yes", chk_p, 5.2, WHITE)

	# 同步右下主按钮语义图标（“下一封信”用信封、“去小岛”用地图，仅改视觉图标、绝不改动热区坐标）
	if not bool(g.paused) and g.controls is Dictionary:
		var fwd_raw: Variant = g.controls.get("trip_forward", null)
		if fwd_raw is Array:
			var fwd_arr: Array = fwd_raw
			if fwd_arr.size() >= 3 and str(fwd_arr[2]) == "next":
				fwd_arr[2] = "map" if (mixed or group == 299) else "mail"
			if fwd_arr.size() >= 1 and fwd_arr[0] is Rect2 and str(g.pressed) != "trip_forward":
				var fwd_r: Rect2 = (fwd_arr[0] as Rect2).grow(-3.0)
				var fwd_pulse: float = (sin(t * 3.6) * 0.5 + 0.5) if motion else 0.72
				var fwd_pad: float = 3.5 + (2.5 * fwd_pulse if motion else 1.2)
				_draw_round_ring(h, fwd_r.grow(fwd_pad), fwd_r.size.y * 0.5 + fwd_pad, Color(HONEY.r, HONEY.g, HONEY.b, 0.34 + 0.28 * fwd_pulse), 3.6)

	# 纪念册外缘对称星芒点缀（贴近册角上下净空，远离两侧角色头面与挥动小手）
	for i in range(4):
		var px: float = book_r.position.x - 16.0 if i < 2 else book_r.end.x + 16.0
		var py: float = (book_r.position.y + 42.0) if i % 2 == 0 else (book_r.end.y - 44.0)
		var sr: float = 11.0 + (3.0 * sin(t * 3.0 + float(i)) if motion else 0.0)
		h.sparkle(Vector2(px, py), sr, HONEY if i % 2 == 0 else CREAM)


# ==============================================================================
# 投递与收章过场专用：二次贝塞尔动态拖尾、方向导引与非按钮自动字幕条
# ==============================================================================

func _quad_bezier_point(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var cu: float = clampf(u, 0.0, 1.0)
	var inv: float = 1.0 - cu
	return p0 * (inv * inv) + p1 * (2.0 * inv * cu) + p2 * (cu * cu)


func _quad_bezier_tangent(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var cu: float = clampf(u, 0.0, 1.0)
	var d: Vector2 = (p1 - p0) * (2.0 * (1.0 - cu)) + (p2 - p1) * (2.0 * cu)
	if d.length_squared() <= 0.0001:
		var fb: Vector2 = p2 - p0
		return fb.normalized() if fb.length_squared() > 0.0001 else Vector2.RIGHT
	return d.normalized()


func _draw_flight_chevron(h, pos: Vector2, dir: Vector2, sz: float, col: Color, alpha: float) -> void:
	if alpha <= 0.03 or sz <= 1.0 or dir.length_squared() <= 0.01:
		return
	var d: Vector2 = dir.normalized()
	var n: Vector2 = d.orthogonal()
	var tip: Vector2 = pos + d * (sz * 0.65)
	var wa: Vector2 = pos - d * (sz * 0.55) + n * sz
	var wb: Vector2 = pos - d * (sz * 0.55) - n * sz
	h.line([wa, tip, wb], Color(CARAMEL_DEEP.r, CARAMEL_DEEP.g, CARAMEL_DEEP.b, 0.58 * alpha), 6.2)
	h.line([wa, tip, wb], Color(col.r, col.g, col.b, 0.96 * alpha), 3.2)


func _draw_flight_comet(
	h,
	p0: Vector2,
	p1: Vector2,
	p2: Vector2,
	u_head: float,
	tail_span: float,
	clear_pos: Vector2,
	clear_r: float,
	tint: Color,
	alpha: float
) -> void:
	# 沿真实二次贝塞尔飞行轨迹绘出渐细流光彗尾，二分裁切在物体后缘外，层次清楚绝不压盖信封/邮票正面
	if alpha <= 0.03:
		return
	var u_tail: float = maxf(0.0, u_head - tail_span)
	if u_head - u_tail < 0.025:
		return
	var u_stop: float = u_head
	if clear_r > 0.5:
		var pt_tail: Vector2 = _quad_bezier_point(p0, p1, p2, u_tail)
		if pt_tail.distance_to(clear_pos) <= clear_r:
			return
		var lo: float = u_tail
		var hi: float = u_head
		for _step in range(6):
			var mid: float = (lo + hi) * 0.5
			if _quad_bezier_point(p0, p1, p2, mid).distance_to(clear_pos) >= clear_r:
				lo = mid
			else:
				hi = mid
		u_stop = lo
	if u_stop - u_tail < 0.015:
		return

	var segs: int = 8
	for s in range(segs):
		var f0: float = float(s) / float(segs)
		var f1: float = float(s + 1) / float(segs)
		var qa: Vector2 = _quad_bezier_point(p0, p1, p2, lerpf(u_tail, u_stop, f0))
		var qb: Vector2 = _quad_bezier_point(p0, p1, p2, lerpf(u_tail, u_stop, f1))
		var w_t: float = f1
		var seg_a: float = alpha * (w_t * w_t * 0.72 + w_t * 0.28)
		h.draw_line(qa, qb, Color(HONEY.r, HONEY.g, HONEY.b, 0.36 * seg_a), lerpf(2.8, 13.0, w_t), true)
		h.draw_line(qa, qb, Color(tint.r, tint.g, tint.b, 0.46 * seg_a), lerpf(1.8, 6.8, w_t), true)
		h.draw_line(qa, qb, Color(1.0, 0.99, 0.94, 0.88 * seg_a), lerpf(1.1, 3.4, w_t), true)

	var q_end: Vector2 = _quad_bezier_point(p0, p1, p2, u_stop)
	_draw_soft_dot(h, q_end, 4.8, Color(1.0, 0.99, 0.94, 0.72 * alpha))

	# 尾迹旁点缀轻盈星尘微珠，单帧静图也能一眼读出飞行方向
	var u_mid: float = lerpf(u_tail, u_stop, 0.56)
	var mid_pt: Vector2 = _quad_bezier_point(p0, p1, p2, u_mid)
	var mid_n: Vector2 = _quad_bezier_tangent(p0, p1, p2, u_mid).orthogonal()
	h.sparkle(mid_pt + mid_n * 5.0, 6.8 * alpha, Color(CREAM.r, CREAM.g, CREAM.b, 0.88 * alpha))
	var u_q1: float = lerpf(u_tail, u_stop, 0.28)
	var q1_pt: Vector2 = _quad_bezier_point(p0, p1, p2, u_q1)
	_draw_soft_dot(h, q1_pt - mid_n * 4.0, 3.4, Color(HONEY.r, HONEY.g, HONEY.b, 0.62 * alpha))
	var u_q3: float = lerpf(u_tail, u_stop, 0.80)
	var q3_pt: Vector2 = _quad_bezier_point(p0, p1, p2, u_q3)
	_draw_soft_dot(h, q3_pt - mid_n * 3.5, 3.0, Color(tint.r, tint.g, tint.b, 0.56 * alpha))


func _draw_send_forward_guide(
	h,
	p0: Vector2,
	p1: Vector2,
	p2: Vector2,
	u_from: float,
	clear_pos: Vector2,
	clear_r: float,
	slot_center: Vector2,
	slot_clear_x: float,
	tint: Color,
	alpha: float,
	phase: float
) -> void:
	# 仅在信封前缘与邮筒外壁之间的开阔空隙绘流动光珠与指向邮筒的小箭，不压信封也不压邮筒
	if alpha <= 0.03:
		return
	var samples: int = 5
	var valid_us: PackedFloat32Array = PackedFloat32Array()
	var valid_pts: PackedVector2Array = PackedVector2Array()
	for k in range(samples):
		var u_s: float = lerpf(u_from, 0.90, float(k + 1) / float(samples + 1))
		var pt: Vector2 = _quad_bezier_point(p0, p1, p2, u_s)
		if pt.distance_to(clear_pos) < clear_r:
			continue
		if absf(pt.x - slot_center.x) < slot_clear_x:
			continue
		valid_us.append(u_s)
		valid_pts.append(pt)
	var count: int = valid_pts.size()
	if count == 0:
		return
	var last_i: int = count - 1
	for i in range(last_i):
		var pt_b: Vector2 = valid_pts[i]
		var wave: float = 0.52 + 0.48 * (sin(phase * TAU - float(i) * 1.15) * 0.5 + 0.5)
		var dot_a: float = alpha * wave
		_draw_soft_dot(h, pt_b, 5.4, Color(CARAMEL_DEEP.r, CARAMEL_DEEP.g, CARAMEL_DEEP.b, 0.28 * dot_a))
		_draw_soft_dot(h, pt_b, 3.8, Color(HONEY.r, HONEY.g, HONEY.b, 0.78 * dot_a))
		_draw_soft_dot(h, pt_b, 2.0, Color(1.0, 0.99, 0.95, 0.92 * dot_a))
	var tip_pt: Vector2 = valid_pts[last_i]
	var tip_dir: Vector2 = _quad_bezier_tangent(p0, p1, p2, valid_us[last_i])
	var arrow_c: Color = tint.lerp(CREAM, 0.55)
	_draw_flight_chevron(h, tip_pt, tip_dir, 7.6, arrow_c, alpha)


func _draw_send_delivery_effects(h, elapsed: float, t: float) -> void:
	# 严格同步 trip_toys.gd::_pose_send 的 4 封信起止时序与贝塞尔轨迹，只补方向拖尾与入槽光感，不改时序
	var slot_2d: Vector2 = Vector2(640.0, 348.0)
	var starts: Array[Vector2] = [
		Vector2(316.0, 224.0),
		Vector2(964.0, 224.0),
		Vector2(336.0, 396.0),
		Vector2(944.0, 396.0)
	]
	var wax_cols: Array[Color] = [CORAL, MINT, BERRY, HONEY]
	var open_in: float = smoothstep(0.02, 0.42, elapsed)
	var close_out: float = smoothstep(2.14, 2.50, elapsed)
	var slot_open: float = clampf(open_in - close_out, 0.0, 1.0)

	# 检测是否有信封正在入槽，用于增强槽口接信光波
	var eat_pulse: float = 0.0
	var next_queued: int = -1
	for i in range(4):
		var t_s: float = 0.24 + float(i) * 0.36
		var t_e: float = t_s + 0.78
		if elapsed < t_s and next_queued < 0:
			next_queued = i
		elif elapsed >= t_s and elapsed <= t_e:
			var u_chk: float = (elapsed - t_s) / 0.78
			if u_chk > 0.68:
				eat_pulse = maxf(eat_pulse, sin(clampf((u_chk - 0.68) / 0.32, 0.0, 1.0) * PI))

	# 投递口外缘迎信柔光框（仅贴槽口外沿，保留 3D 内腔深槽质感）
	if slot_open > 0.05:
		var pulse: float = sin(t * 5.2) * 0.5 + 0.5
		var slot_r: Rect2 = Rect2(552.0, 322.0, 176.0, 52.0)
		var ring_a: float = (0.24 + 0.16 * pulse + 0.36 * eat_pulse) * slot_open
		_draw_round_ring(h, slot_r.grow(eat_pulse * 4.0), 12.0, Color(HONEY.r, HONEY.g, HONEY.b, ring_a), 3.0 + eat_pulse * 1.4)
		if eat_pulse > 0.08:
			var sp_r: float = 8.5 * eat_pulse
			h.sparkle(Vector2(548.0, 344.0), sp_r, Color(CREAM.r, CREAM.g, CREAM.b, 0.90 * eat_pulse))
			h.sparkle(Vector2(732.0, 344.0), sp_r, Color(CREAM.r, CREAM.g, CREAM.b, 0.90 * eat_pulse))

	for i in range(4):
		var t_start: float = 0.24 + float(i) * 0.36
		var dur: float = 0.78
		var t_end: float = t_start + dur
		var start_p: Vector2 = starts[i]
		var side_sign: float = -1.0 if i % 2 == 0 else 1.0
		var mid_y: float = (slot_2d.y - 26.0) if i < 2 else (slot_2d.y - 4.0)
		var mid_p: Vector2 = Vector2(lerpf(start_p.x, slot_2d.x, 0.28), mid_y)
		var letter_col: Color = wax_cols[i]

		if elapsed < t_start:
			# 待发信封：在信封与邮筒空隙绘轻柔流向指示，预告马上自动飞入邮筒
			var appear: float = smoothstep(0.05 + float(i) * 0.06, t_start, elapsed)
			if appear > 0.30:
				var wait_a: float = (0.76 if i == next_queued else 0.42) * appear
				_draw_send_forward_guide(h, start_p, mid_p, slot_2d, 0.0, start_p, 66.0, slot_2d, 102.0, letter_col, wait_a, t * 1.35 + float(i) * 0.25)
		elif elapsed <= t_end:
			# 飞行中信封：后方渐细彗尾拖尾 + 前方指向邮筒流向箭标，明确传达飞行轨迹
			var u: float = (elapsed - t_start) / dur
			var ease_u: float = smoothstep(0.0, 1.0, u)
			var dive: float = smoothstep(0.52, 0.96, u)
			var cur_2d: Vector2 = _quad_bezier_point(start_p, mid_p, slot_2d, ease_u)
			var env_clear: float = 0.0 if dive >= 0.94 else lerpf(56.0, 18.0, dive)
			var comet_a: float = 1.0 - smoothstep(0.84, 1.0, u)
			_draw_flight_comet(h, start_p, mid_p, slot_2d, ease_u, 0.58, cur_2d, env_clear, letter_col, comet_a)
			var fwd_a: float = 0.92 * (1.0 - dive * 0.78)
			_draw_send_forward_guide(h, start_p, mid_p, slot_2d, ease_u, cur_2d, env_clear + 14.0, slot_2d, 102.0, letter_col, fwd_a, t * 1.85)
		else:
			# 入筒后弹出的 3D 欢庆小星（pops[i]）：在后方补 3 颗弧线微星尘连回邮筒口，消除静态截图中“孤立漂浮星”观感
			var after_u: float = (elapsed - t_end) / 0.46
			if after_u >= 0.0 and after_u < 1.0:
				var pop_fade: float = 1.0 - after_u * 0.85
				for k in range(1, 4):
					var ta: float = after_u - float(k) * 0.12
					if ta < 0.02:
						continue
					var px: float = slot_2d.x + side_sign * (56.0 + ta * 86.0)
					var py: float = slot_2d.y - 30.0 - sin(ta * PI) * 86.0
					var dot_r: float = 4.6 - float(k) * 0.9
					var dot_a: float = (0.78 - float(k) * 0.18) * pop_fade
					_draw_soft_dot(h, Vector2(px, py), dot_r + 1.4, Color(HONEY.r, HONEY.g, HONEY.b, 0.42 * dot_a))
					_draw_soft_dot(h, Vector2(px, py), dot_r, Color(1.0, 0.99, 0.94, dot_a))


func _draw_auto_cutscene_pill(
	h,
	g,
	msg: String,
	foot_y: float,
	tone: Color,
	arrived: bool,
	motion: bool,
	t: float,
	send_progress: bool,
	elapsed: float
) -> void:
	# 统一非按钮化自动过场字幕条（暂停弹窗打开时隐藏；零立体按钮底座、零红圆按钮徽章，避免误导点击）
	if bool(g.paused):
		return
	var left_zone: float = 88.0 if send_progress else 42.0
	var right_zone: float = 52.0
	var text_est: float = float(msg.length()) * 23.0 + 18.0
	var foot_w: float = clampf(left_zone + text_est + right_zone, 260.0, 560.0)
	var foot_h: float = 48.0
	var foot_r: Rect2 = h.center(640.0, foot_y, foot_w, foot_h)

	# 扁平半透明暖奶油轻衬底与柔和细边，与真实可点立体按钮形成明确材质隔离
	var bg_col: Color = Color(0.95, 0.995, 0.975, 0.90) if arrived else Color(1.0, 0.985, 0.92, 0.88)
	var rim_col: Color = Color(MINT.r, MINT.g, MINT.b, 0.74) if arrived else Color(CARAMEL.r, CARAMEL.g, CARAMEL.b, 0.44)
	_draw_round_poly(h, foot_r, foot_h * 0.5, bg_col)
	_draw_round_ring(h, foot_r, foot_h * 0.5, rim_col, 1.8)

	# 左侧状态进度：投递页展示 4 封信实时入筒进度珠，收章页展示柔和单点状态珠
	if send_progress:
		var bx0: float = foot_r.position.x + 24.0
		var b_step: float = 16.0
		h.draw_dashed_line(Vector2(bx0, foot_y), Vector2(bx0 + b_step * 3.0, foot_y), WARM_LINE, 2.0, 4.0)
		for k in range(4):
			var bp: Vector2 = Vector2(bx0 + float(k) * b_step, foot_y)
			var k_start: float = 0.24 + float(k) * 0.36
			var k_end: float = k_start + 0.78
			var k_done: bool = (not motion) or elapsed >= k_end
			var k_fly: bool = motion and elapsed >= k_start and elapsed < k_end
			if k_done:
				h.draw_circle(bp, 6.2, MINT, true, -1.0, true)
				h.line([bp + Vector2(-2.6, 0.1), bp + Vector2(-0.6, 2.2), bp + Vector2(3.0, -2.0)], WHITE, 1.8)
			elif k_fly:
				var fly_p: float = sin(t * 7.0 + float(k)) * 0.5 + 0.5
				h.draw_circle(bp, 8.2 + 1.6 * fly_p, Color(HONEY.r, HONEY.g, HONEY.b, 0.42), true, -1.0, true)
				h.draw_circle(bp, 5.8, HONEY, true, -1.0, true)
				h.draw_circle(bp, 2.4, WHITE, true, -1.0, true)
			else:
				h.draw_circle(bp, 4.6, WARM_BEIGE, true, -1.0, true)
				h.draw_circle(bp, 4.6, CARAMEL, false, 1.3, true)
	else:
		var dot_p: Vector2 = Vector2(foot_r.position.x + 24.0, foot_y)
		if arrived:
			h.draw_circle(dot_p, 7.2, MINT, true, -1.0, true)
			h.line([dot_p + Vector2(-3.0, 0.2), dot_p + Vector2(-0.7, 2.6), dot_p + Vector2(3.4, -2.2)], WHITE, 2.0)
		else:
			var sp_pulse: float = (sin(t * 5.2) * 0.5 + 0.5) if motion else 0.7
			h.draw_circle(dot_p, 7.6 + 2.0 * sp_pulse, Color(tone.r, tone.g, tone.b, 0.24), true, -1.0, true)
			h.emblem(dot_p, 6.8, HONEY, "star")

	# 中间进度文案
	var txt_avail_w: float = maxf(80.0, foot_w - left_zone - right_zone)
	var txt_cx: float = foot_r.position.x + left_zone + txt_avail_w * 0.5
	h.text_at(msg, Vector2(txt_cx, foot_y - 0.5), 22, JADE if arrived else INK, 730, txt_avail_w - 6.0)

	# 右侧自动播放律动点（传达“自动播放中，无需点击”），送达后转为薄荷轻星芒
	if arrived:
		h.sparkle(Vector2(foot_r.end.x - 24.0, foot_y), 8.2, MINT)
	else:
		for d_i in range(3):
			var dp: Vector2 = Vector2(foot_r.end.x - 36.0 + float(d_i) * 10.0, foot_y)
			var dy: float = sin(t * 5.4 - float(d_i) * 0.9) * 2.8 if motion else 0.0
			var dc: Color = MINT if d_i == 2 else HONEY
			h.draw_circle(dp + Vector2(0.0, dy), 3.2, dc, true, -1.0, true)


# ==============================================================================
# 通用软糖视觉原语（严格不向 h.inkbox 传入动态颜色或动态圆角）
# ==============================================================================

func _draw_gummy_panel(h, r: Rect2, rad: int, edge_c: Color, fill_c: Color, pressed: bool) -> void:
	var dy: float = 3.0 if pressed else 0.0
	var rr: Rect2 = Rect2(r.position + Vector2(0.0, dy), r.size)
	var base_off: float = 3.0 if pressed else 7.0
	h.inkbox(Rect2(rr.position + Vector2(0.0, base_off), rr.size), _shell_dark(edge_c), rad, Color.TRANSPARENT, 0, true)
	h.inkbox(rr, fill_c, rad, ICING, 4)
	h.inkbox(rr.grow(-6.0), fill_c, maxi(8, rad - 6), edge_c, 2)
	_draw_gloss_bar(h, Rect2(rr.position.x + 22.0, rr.position.y + 7.0, rr.size.x - 44.0, 8.0))


func _draw_gummy_card(h, r: Rect2, rad: int, edge_c: Color, pressed: bool, is_hit: bool, is_guided: bool) -> void:
	var dy: float = 5.0 if pressed else 0.0
	var rr: Rect2 = Rect2(r.position + Vector2(0.0, dy), r.size)
	var base_off: float = 3.0 if pressed else 9.0

	# 引导态或答对态：外围柔和光环（纯几何绘制，零缓存开销）
	if is_hit:
		_draw_round_ring(h, rr.grow(6.0), float(rad + 6), Color(0.13, 0.77, 0.67, 0.58), 6.0)
	elif is_guided:
		_draw_round_ring(h, rr.grow(6.0), float(rad + 6), Color(1.0, 0.78, 0.27, 0.68), 6.0)

	# 4 层夹心软糖盒：暖厚底座 -> 糖霜亮外边奶油体 -> 柔润内纸垫 -> 果冻高光与光泽点
	h.inkbox(Rect2(rr.position + Vector2(0.0, base_off), rr.size), _shell_dark(edge_c), rad, Color.TRANSPARENT, 0, true)
	h.inkbox(rr, _shell_soft(edge_c), rad, ICING, 4)
	var inner_r: Rect2 = rr.grow(-8.0)
	h.inkbox(inner_r, PAPER, maxi(8, rad - 8), ICING, 2)
	_draw_gloss_bar(h, Rect2(rr.position.x + 22.0, rr.position.y + 7.0, rr.size.x - 44.0, 7.0))
	_draw_soft_ellipse(h, Vector2(inner_r.position.x + 18.0, inner_r.position.y + 14.0), 7.5, 3.6, GLOSS_DOT)


func _draw_correct_badge(h, r: Rect2, motion: bool, t: float) -> void:
	# 契约“正确用圈和勾”：沿内纸垫绕清晰薄荷柔光圈（不压汉字笔画）+ 右上立体薄荷对勾圆章
	var inner_ring: Rect2 = r.grow(-12.0)
	_draw_round_ring(h, inner_ring, 16.0, Color(0.13, 0.77, 0.67, 0.72), 4.5)

	var badge_p: Vector2 = Vector2(r.end.x - 18.0, r.position.y + 18.0)
	h.draw_circle(badge_p + Vector2(0.0, 3.0), 22.0, JADE, true, -1.0, true)
	h.draw_circle(badge_p, 22.0, MINT, true, -1.0, true)
	h.draw_circle(badge_p, 22.0, ICING, false, 3.0, true)
	h.draw_circle(badge_p + Vector2(-7.0, -8.0), 3.0, GLOSS_DOT, true, -1.0, true)
	h.symbol("yes", badge_p, 11.5, WHITE)

	var sr: float = 11.0 + (3.0 * sin(t * 7.0) if motion else 0.0)
	h.sparkle(Vector2(r.position.x + 18.0, r.position.y + 18.0), sr, HONEY)
	h.sparkle(Vector2(r.end.x - 16.0, r.end.y - 18.0), sr * 0.85, CREAM)


func _draw_static_hint(h, p: Vector2, tint: Color) -> void:
	# 低动态模式下的静态引导圆标，零循环闪烁
	h.draw_circle(p, 22.0, Color(tint.r, tint.g, tint.b, 0.55), false, 3.5, true)
	h.draw_circle(p, 12.0, WHITE, true, -1.0, true)
	h.draw_circle(p, 8.5, tint, true, -1.0, true)


func _draw_single_sticker(h, pos: Vector2, rot: float, sc: float, v, index: int, card: Dictionary, tone: Color, accent: Color, show_check: bool) -> void:
	if sc <= 0.02:
		return
	# 固定局部坐标系 Rect2(-142, -167, 284, 334)，通过 transform 缩放旋转，绝不污染 inkbox 缓存
	# 注意：h.symbol 内部会重置 draw_set_transform，故局部坐标系内所有图标均用原生矢量绘制
	h.draw_set_transform(pos, rot, Vector2(sc, sc))
	var r: Rect2 = Rect2(-142.0, -167.0, 284.0, 334.0)
	h.stamp_box(r, CREAM, ICING, _shell_dark(tone), 18, 10.0, 4.6, 18.0, false)
	_draw_sticker_trim(h, r.grow(-9.0), HONEY)
	_draw_gloss_bar(h, Rect2(r.position.x + 26.0, r.position.y + 8.0, r.size.x - 52.0, 7.0))

	# 邮票内严格 4:3 绘本画窗（全程优先 3D 绘本，零扁平 Emoji）
	var pic_r: Rect2 = Rect2(-116.0, -138.0, 232.0, 174.0)
	var illus_tex: Texture2D = _safe_illustration(v, index)
	_draw_illustration_frame(h, pic_r, illus_tex, tone, accent, 18, 0.0)

	# 邮票下方：左柔和圆体大字 + 右侧拼音与奶油小胶囊例词
	var ch: String = str(card.get("c", ""))
	var py: String = str(card.get("py", ""))
	var word: String = str(card.get("word", ""))
	_draw_text_gummy(h, ch, Vector2(-54.0, 96.0), 90, INK, 730, 112.0, 2.5)
	h.text_at(py, Vector2(54.0, 70.0), 28, RED, 730, 118.0)
	var wd_r: Rect2 = Rect2(0.0, 96.0, 108.0, 36.0)
	h.inkbox(wd_r, PAPER, 18, WARM_LINE, 2)
	h.text_at(word, wd_r.get_center() + Vector2(0.0, -0.5), 24, JADE, 730, 96.0)

	if show_check:
		var ck: Vector2 = Vector2(132.0, -156.0)
		h.draw_circle(ck + Vector2(0.0, 3.0), 22.0, JADE, true, -1.0, true)
		h.draw_circle(ck, 22.0, MINT, true, -1.0, true)
		h.draw_circle(ck, 22.0, ICING, false, 3.0, true)
		h.draw_circle(ck + Vector2(-7.0, -8.0), 3.0, GLOSS_DOT, true, -1.0, true)
		# 直接在局部变换内绘制白对勾，彻底避免 h.symbol 重置 transform 导致对勾偏移消失
		h.line([ck + Vector2(-8.8, 0.5), ck + Vector2(-2.0, 7.4), ck + Vector2(9.8, -6.5)], WHITE, 4.2)

	h.draw_set_transform(Vector2.ZERO)


func _draw_sticker_pouch(h, pos: Vector2, sc: float, tone: Color, accent: Color) -> void:
	if sc <= 0.02:
		return
	h.draw_set_transform(pos, 0.0, Vector2(sc, sc))
	var r: Rect2 = Rect2(-46.0, -34.0, 92.0, 70.0)
	# 袋口背衬
	var flap: PackedVector2Array = PackedVector2Array([
		Vector2(-40.0, -32.0),
		Vector2(0.0, -48.0),
		Vector2(40.0, -32.0)
	])
	h.draw_colored_polygon(flap, _shell_dark(tone))
	h.inkbox(Rect2(r.position + Vector2(0.0, 6.0), r.size), CARAMEL, 18, Color.TRANSPARENT, 0, true)
	h.inkbox(r, CREAM, 18, tone, 4)
	# 信袋前折线与小星扣
	h.line([Vector2(-38.0, -24.0), Vector2(0.0, 2.0), Vector2(38.0, -24.0)], accent, 4.0)
	h.emblem(Vector2(0.0, 6.0), 13.0, HONEY, "star")
	h.draw_set_transform(Vector2.ZERO)


func _draw_review_word_slots(
	h,
	area: Rect2,
	word_s: String,
	target_c: String,
	py_str: String,
	voice_on: bool,
	silent_fallback: bool,
	answered: bool,
	active_target: bool,
	motion: bool,
	t: float
) -> Rect2:
	# 统一单卡单空槽方案：未答时有且仅有 1 处明确空缺；叠词在答对后展现完整叠词，非叠词保持词义完整
	var plan: Dictionary = _review_slot_plan(word_s, target_c, answered)
	var items: Array = plan["items"]
	var is_reduplicated: bool = bool(plan["is_reduplicated"])
	var layout_info: Dictionary = _layout_review_items(h, items, voice_on, answered, is_reduplicated)

	var raw_total_w: float = float(layout_info["total_w"])
	var tray_pad: float = float(layout_info["tray_pad"])
	var avail_span: float = maxf(64.0, area.size.x - tray_pad * 2.0)
	var fit_scale: float = minf(1.0, avail_span / maxf(1.0, raw_total_w))

	var widths: Array = layout_info["widths"]
	var slot_sz: float = float(layout_info["slot_sz"]) * fit_scale
	var echo_sz: float = float(layout_info["echo_sz"]) * fit_scale
	var gap: float = float(layout_info["gap"]) * fit_scale
	var text_font_sz: int = maxi(24, int(roundf(float(layout_info["font_sz"]) * fit_scale)))
	var total_w: float = raw_total_w * fit_scale
	var show_py: bool = (not voice_on) and (not answered) and py_str != ""

	var cy: float = area.get_center().y + (9.0 if show_py else 0.0)
	var cursor_x: float = area.get_center().x - total_w * 0.5
	var count: int = items.size()
	var item_rects: Array[Rect2] = []
	var done_rects: Array[Rect2] = []
	var echo_rects: Array[Rect2] = []
	var active_slot_rect: Rect2 = Rect2()

	for i in range(count):
		var it: Dictionary = items[i]
		var kind: String = str(it["kind"])
		var item_w: float = float(widths[i]) * fit_scale
		var item_h: float = echo_sz if kind == "echo" else slot_sz
		var r_item: Rect2 = h.center(cursor_x + item_w * 0.5, cy, item_w, item_h)
		item_rects.append(r_item)
		if kind == "slot":
			active_slot_rect = r_item
		elif kind == "done_slot":
			done_rects.append(r_item)
		elif kind == "echo":
			echo_rects.append(r_item)
		cursor_x += item_w + (gap if i < count - 1 else 0.0)

	# 叠词答对后用温和薄荷底托框起完整叠词，清晰反馈“单卡补全完整叠词”
	if answered and is_reduplicated and done_rects.size() >= 2:
		var first_dr: Rect2 = done_rects[0]
		var last_dr: Rect2 = done_rects[done_rects.size() - 1]
		var done_tray: Rect2 = Rect2(
			first_dr.position.x - 8.0,
			first_dr.position.y - 7.0,
			(last_dr.end.x - first_dr.position.x) + 16.0,
			first_dr.size.y + 14.0
		)
		h.inkbox(done_tray, TWIN_DONE_FILL, 18, MINT, 2)

	# 非叠词若出现重复目标字，用轻柔虚线将被动联动位连向唯一空槽（无声显示拼音签时移至下沿避让）
	if not answered and active_slot_rect.size.x > 1.0 and not echo_rects.is_empty():
		var link_y: float = (
			minf(area.end.y - 4.0, active_slot_rect.end.y + 5.0)
			if show_py
			else maxf(area.position.y + 6.0, active_slot_rect.position.y - 6.0)
		)
		var slot_cx: float = active_slot_rect.get_center().x
		var link_c: Color = MINT if active_target else TWIN_TRAY_EDGE
		for er in echo_rects:
			var echo_cx: float = er.get_center().x
			h.draw_dashed_line(Vector2(slot_cx, link_y), Vector2(echo_cx, link_y), link_c, 2.0, 5.0)
			h.draw_circle(Vector2(echo_cx, link_y), 3.2, link_c, true, -1.0, true)

	# 无声模式在唯一空槽正上方提供轻盈拼音签（四选项读音互异，可解且不提前泄露汉字）
	if show_py and active_slot_rect.size.x > 1.0:
		var py_text_w: float = _measure_review_text_width(h, py_str, 21, 730)
		var py_w: float = clampf(py_text_w + 22.0, 54.0, maxf(64.0, area.size.x - 4.0))
		var py_h: float = 24.0
		var py_cx: float = clampf(
			active_slot_rect.get_center().x,
			area.position.x + py_w * 0.5,
			area.end.x - py_w * 0.5
		)
		var py_y: float = maxf(area.position.y + py_h * 0.5 + 1.0, active_slot_rect.position.y - 16.0)
		var py_r: Rect2 = h.center(py_cx, py_y, py_w, py_h)
		_draw_round_poly(h, py_r, 12.0, HONEY_SOFT)
		_draw_round_ring(h, py_r, 12.0, WARM_LINE, 1.6)
		h.text_at(py_str, Vector2(py_cx, py_y - 0.5), 21, BROWN, 730, py_w - 14.0)

	# 逐格绘制唯一空槽、被动联动位、已完成字与语境已知字
	var star_pulse: float = (1.0 * sin(t * 4.0)) if (motion and not answered) else 0.0
	for i in range(count):
		var it: Dictionary = items[i]
		var kind: String = str(it["kind"])
		var ch: String = str(it["ch"])
		var r_box: Rect2 = item_rects[i]
		if kind == "slot":
			var edge_c: Color = MINT if active_target else CORAL
			var pulse_pad: float = (4.0 + 2.2 * sin(t * 4.4)) if motion else 4.2
			var halo_c: Color = Color(0.13, 0.77, 0.67, 0.52) if active_target else Color(1.0, 0.78, 0.27, 0.46)
			_draw_round_ring(h, r_box.grow(pulse_pad), 18.0, halo_c, 3.8 if active_target else 3.0)
			h.inkbox(r_box, PAPER, 14, edge_c, 3)

			var sc_pt: Vector2 = r_box.get_center()
			var pad_in: float = clampf(r_box.size.x * 0.13, 7.0, 11.0)
			h.draw_dashed_line(Vector2(r_box.position.x + pad_in, sc_pt.y), Vector2(r_box.end.x - pad_in, sc_pt.y), Color(0.88, 0.77, 0.64, 0.72), 1.8, 6.0)
			h.draw_dashed_line(Vector2(sc_pt.x, r_box.position.y + pad_in), Vector2(sc_pt.x, r_box.end.y - pad_in), Color(0.88, 0.77, 0.64, 0.72), 1.8, 6.0)
			if silent_fallback:
				# 无声模式出错或久停后的保底参照字（浅暖色不刺眼）
				h.text_at(target_c, sc_pt, maxi(18, int(r_box.size.y * 0.62)), HINT_TEXT, 730, r_box.size.x - 16.0)
			else:
				h.emblem(sc_pt, clampf(r_box.size.y * 0.135, 8.5, 11.2) + star_pulse, Color(0.93, 0.78, 0.56, 0.82), "star")
		elif kind == "done_slot":
			h.inkbox(r_box, PAPER, 14, MINT, 3)
			h.inkbox(r_box.grow(-5.0), CREAM, 9, MINT, 2)
			h.text_at(ch, r_box.get_center(), maxi(18, int(r_box.size.y * 0.66)), JADE, 730, r_box.size.x - 14.0)
		elif kind == "echo":
			# 非叠词重复位的被动占位块：视觉明显弱于唯一空槽，不泄字也不诱发“需拖两张卡”误解
			_draw_round_poly(h, r_box, 12.0, SLOT_GHOST)
			_draw_round_ring(h, r_box, 12.0, WARM_LINE, 2.0)
			var ec: Vector2 = r_box.get_center()
			for dot_i in range(-1, 2):
				h.draw_circle(ec + Vector2(float(dot_i) * 7.0, 0.0), 2.4, GHOST_TEXT, true, -1.0, true)
		else:
			h.text_at(ch, r_box.get_center() + Vector2(0.0, -1.0), text_font_sz, INK, 730, r_box.size.x)

	if active_slot_rect.size.x > 1.0:
		return active_slot_rect
	return h.center(area.get_center().x, area.get_center().y, 1.0, 1.0)


func _draw_progress_beans(h, center_p: Vector2, total: int, round_no: int, holding_hit: bool, tone: Color, motion: bool, t: float) -> void:
	var n: int = clampi(total, 1, 6)
	var span: float = 48.0
	var pill_w: float = float(n - 1) * span + 74.0
	var pill_r: Rect2 = h.center(center_p.x, center_p.y, pill_w, 40.0)
	h.inkbox(Rect2(pill_r.position + Vector2(0.0, 3.0), pill_r.size), WARM_BEIGE, 20)
	h.inkbox(pill_r, CREAM, 20, ICING, 3)

	var start_x: float = center_p.x - float(n - 1) * span * 0.5
	if n >= 2:
		h.draw_dashed_line(Vector2(start_x, center_p.y), Vector2(start_x + float(n - 1) * span, center_p.y), WARM_LINE, 3.0, 6.0)

	for k in range(n):
		var bp: Vector2 = Vector2(start_x + float(k) * span, center_p.y)
		var done: bool = k < round_no or (k == round_no and holding_hit)
		var current: bool = k == round_no and not holding_hit
		if done:
			h.draw_circle(bp + Vector2(0.0, 2.0), 13.0, JADE, true, -1.0, true)
			h.draw_circle(bp, 13.0, MINT, true, -1.0, true)
			h.symbol("yes", bp, 7.5, WHITE)
		elif current:
			var cur_r: float = 14.0 + (1.4 * sin(t * 4.5) if motion else 0.0)
			h.draw_circle(bp, cur_r + 3.0, Color(1.0, 0.78, 0.27, 0.45), true, -1.0, true)
			h.draw_circle(bp + Vector2(0.0, 2.0), cur_r, _shell_dark(tone), true, -1.0, true)
			h.draw_circle(bp, cur_r, HONEY, true, -1.0, true)
			h.draw_circle(bp, cur_r, ICING, false, 2.5, true)
			h.draw_circle(bp + Vector2(-3.5, -3.5), 2.8, GLOSS_DOT, true, -1.0, true)
		else:
			h.draw_circle(bp, 10.0, WARM_BEIGE, true, -1.0, true)
			h.draw_circle(bp, 10.0, CARAMEL, false, 2.0, true)


func _draw_sticker_trim(h, r: Rect2, line_c: Color) -> void:
	# 精致低开销的贴纸内虚线装订边（4 条虚线，比逐点画圆更干净且帧率友好）
	var m: float = 12.0
	if r.size.x <= m * 2.0 or r.size.y <= m * 2.0:
		return
	var col: Color = Color(line_c.r, line_c.g, line_c.b, 0.72)
	h.draw_dashed_line(Vector2(r.position.x + m, r.position.y), Vector2(r.end.x - m, r.position.y), col, 2.0, 7.0)
	h.draw_dashed_line(Vector2(r.position.x + m, r.end.y), Vector2(r.end.x - m, r.end.y), col, 2.0, 7.0)
	h.draw_dashed_line(Vector2(r.position.x, r.position.y + m), Vector2(r.position.x, r.end.y - m), col, 2.0, 7.0)
	h.draw_dashed_line(Vector2(r.end.x, r.position.y + m), Vector2(r.end.x, r.end.y - m), col, 2.0, 7.0)


func _draw_illustration_frame(h, frame_r: Rect2, illus_tex: Texture2D, tone: Color, accent: Color, rad: int, bob: float) -> void:
	# 温暖精装绘本画窗：满幅圆角呈现真实 3D 绘本图，暂缺时绘绘本星光印记，绝不使用扁平 Emoji
	h.inkbox(Rect2(frame_r.position + Vector2(0.0, 4.5), frame_r.size), WARM_BEIGE, rad)
	if illus_tex != null:
		h.inkbox(frame_r, PAPER, rad, _shell_soft(tone), 3)
		var art_box: Rect2 = frame_r.grow(-4.0)
		var art_rad: float = maxf(6.0, float(rad - 4))
		_draw_rounded_illustration(h, illus_tex, art_box, art_rad, WHITE)
		# 细腻奶白抗锯齿内框线压平圆角接缝 + 极克制顶部糖霜柔光丝（线条绘制避免极窄多边形）
		_draw_round_ring(h, art_box, art_rad, Color(1.0, 0.99, 0.95, 0.92), 2.4)
		h.line([Vector2(art_box.position.x + 20.0, art_box.position.y + 5.5), Vector2(art_box.end.x - 20.0, art_box.position.y + 5.5)], Color(1.0, 0.99, 0.96, 0.22), 3.0)
		return
	# 无图兜底：绘温柔奶油星光徽章，杜绝扁平 Emoji 穿帮
	h.inkbox(frame_r, PAPER, rad, _shell_soft(accent), 3)
	var fc: Vector2 = frame_r.get_center() + Vector2(0.0, bob)
	var halo_r: float = minf(frame_r.size.x, frame_r.size.y) * 0.34
	h.draw_circle(fc, halo_r, Color(1.0, 0.96, 0.84, 0.88), true, -1.0, true)
	h.emblem(fc, halo_r * 0.56, HONEY, "star")
	h.emblem(fc, halo_r * 0.30, CREAM, "star")
	_draw_gloss_bar(h, Rect2(frame_r.position.x + 22.0, frame_r.position.y + 6.0, frame_r.size.x - 44.0, 4.5))


func _draw_rounded_illustration(h, tex: Texture2D, box: Rect2, rad: float, tint: Color = WHITE) -> void:
	# 圆角裁剪绘本单格：兼容 AtlasTexture 子区域，按目标框等比 Cover 居中，杜绝拉伸与串边
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0 or box.size.x < 4.0 or box.size.y < 4.0:
		return
	var box_ratio: float = box.size.x / box.size.y
	var tex_ratio: float = ts.x / ts.y
	var uv_min: Vector2 = Vector2.ZERO
	var uv_max: Vector2 = Vector2.ONE
	if tex_ratio > box_ratio + 0.001:
		var keep_u: float = box_ratio / tex_ratio
		var pad_u: float = (1.0 - keep_u) * 0.5
		uv_min.x = pad_u
		uv_max.x = 1.0 - pad_u
	elif tex_ratio < box_ratio - 0.001:
		var keep_v: float = tex_ratio / box_ratio
		var pad_v: float = (1.0 - keep_v) * 0.5
		uv_min.y = pad_v
		uv_max.y = 1.0 - pad_v

	# 解包 AtlasTexture，确保 draw_polygon 采样准确落在切好的单格区域内
	var draw_tex: Texture2D = tex
	var guard: int = 0
	while draw_tex is AtlasTexture and guard < 4:
		guard += 1
		var at: AtlasTexture = draw_tex as AtlasTexture
		if at.atlas == null:
			return
		var asz: Vector2 = at.atlas.get_size()
		if asz.x <= 0.0 or asz.y <= 0.0 or at.region.size.x <= 0.0 or at.region.size.y <= 0.0:
			return
		var reg_origin: Vector2 = at.region.position / asz
		var reg_span: Vector2 = at.region.size / asz
		uv_min = reg_origin + uv_min * reg_span
		uv_max = reg_origin + uv_max * reg_span
		draw_tex = at.atlas

	var base_sz: Vector2 = draw_tex.get_size()
	if base_sz.x <= 0.0 or base_sz.y <= 0.0:
		return
	var cr: float = clampf(rad, 0.0, minf(box.size.x, box.size.y) * 0.48)
	if cr < 1.0:
		var src_r: Rect2 = Rect2(uv_min * base_sz, (uv_max - uv_min) * base_sz)
		h.draw_texture_rect_region(draw_tex, box, src_r, tint)
		return
	var pts: PackedVector2Array = _round_rect_points(box, cr)
	if pts.size() < 3:
		var src_fb: Rect2 = Rect2(uv_min * base_sz, (uv_max - uv_min) * base_sz)
		h.draw_texture_rect_region(draw_tex, box, src_fb, tint)
		return
	var uvs: PackedVector2Array = PackedVector2Array()
	uvs.resize(pts.size())
	for i in range(pts.size()):
		var pt: Vector2 = pts[i]
		var nx: float = clampf((pt.x - box.position.x) / box.size.x, 0.0, 1.0)
		var ny: float = clampf((pt.y - box.position.y) / box.size.y, 0.0, 1.0)
		uvs[i] = Vector2(lerpf(uv_min.x, uv_max.x, nx), lerpf(uv_min.y, uv_max.y, ny))
	var cols: PackedColorArray = PackedColorArray([tint])
	h.draw_polygon(pts, cols, uvs, draw_tex)


func _draw_group_seal_emblem(h, c: Vector2, tone: Color, accent: Color, motion: bool, t: float) -> void:
	# 精装心愿星冠印章：与下方四格 3D 绘本邮票风格统一，无塑料 Emoji 割裂
	var glow_r: float = 54.0 + (3.0 * sin(t * 2.8) if motion else 0.0)
	h.draw_circle(c, glow_r, Color(1.0, 0.90, 0.56, 0.36), true, -1.0, true)
	h.draw_circle(c + Vector2(0.0, 4.0), 46.0, _shell_dark(tone), true, -1.0, true)
	h.draw_circle(c, 46.0, PAPER, true, -1.0, true)
	h.draw_circle(c, 46.0, _shell_soft(tone), false, 4.0, true)
	h.draw_circle(c, 37.0, HONEY_SOFT, true, -1.0, true)
	h.draw_circle(c, 37.0, _shell_soft(accent), false, 2.0, true)
	h.emblem(c + Vector2(0.0, 2.5), 29.0, CARAMEL, "star")
	h.emblem(c, 29.0, HONEY, "star")
	h.emblem(c, 16.5, CREAM, "star")
	h.draw_circle(c + Vector2(-15.0, -24.0), 3.6, GLOSS_DOT, true, -1.0, true)
	var offs: Array[Vector2] = [Vector2(-44.0, -26.0), Vector2(44.0, -24.0), Vector2(0.0, -52.0)]
	for i in range(offs.size()):
		var op: Vector2 = c + offs[i]
		var sr: float = (8.5 if i == 2 else 6.8) + (2.0 * sin(t * 3.6 + float(i) * 1.4) if motion else 0.0)
		h.sparkle(op, sr, HONEY if i == 2 else CREAM)


func _safe_illustration(v, idx: int) -> Texture2D:
	var cards: Array = v.cards
	if idx < 0 or idx >= cards.size():
		return null
	return v.illustration(idx)


func _draw_text_gummy(h, word_s: String, p: Vector2, sz: int, col: Color, weight: int, max_w: float, depth: float) -> void:
	# 为圆体汉字增加柔和暖焦糖浮雕底影（避开“一二三口”自带阴影的折线字，防双影）
	if word_s == "":
		return
	var is_legacy_glyph: bool = word_s.length() == 1 and BASE_GLYPHS.find(word_s) >= 0
	if not is_legacy_glyph and depth > 0.5:
		h.text_at(word_s, p + Vector2(0.0, depth), sz, TEXT_SHADE, weight, max_w)
	h.text_at(word_s, p, sz, col, weight, max_w)


func _draw_inline_wave_mark(h, p: Vector2, col: Color, motion: bool, t: float) -> void:
	# 绘本内轻量三根暖声纹指示标（非红按钮形态，避免与顶栏喇叭按钮混淆）
	var hs: Array = [7.0, 12.5, 8.5]
	for i in range(3):
		var bx: float = p.x + float(i - 1) * 5.2
		var anim: float = (0.82 + 0.22 * sin(t * 4.6 + float(i) * 1.1)) if motion else 1.0
		var hh: float = float(hs[i]) * anim * 0.5
		h.line([Vector2(bx, p.y - hh), Vector2(bx, p.y + hh)], col, 2.8)


func _draw_envelope_postmark(h, c: Vector2, mixed: bool, tone: Color, accent: Color) -> void:
	# 信封右上邮戳细浪与火漆小印（建立与投递信封一致的实体邮信识别）
	var wave_c: Color = WAVE_MARK if mixed else POSTMARK_INK
	for row in range(3):
		var wy: float = c.y + 22.0 + float(row) * 7.5
		var pts: PackedVector2Array = PackedVector2Array()
		for k in range(7):
			var px: float = c.x - 20.0 + float(k) * 6.5
			var py: float = wy + (2.0 if k % 2 == 0 else -2.0)
			pts.append(Vector2(px, py))
		h.draw_polyline(pts, wave_c, 1.8, true)

	# 顶部圆润火漆小章（漂流来信为蜂蜜星光印，普通组复习为暖珊瑚心愿印）
	var seal_p: Vector2 = c + Vector2(6.0, -8.0)
	var seal_c: Color = HONEY if mixed else tone
	var ring_c: Color = MINT if mixed else _shell_soft(accent)
	h.draw_circle(seal_p + Vector2(0.0, 2.2), 16.0, SHADOW_WARM, true, -1.0, true)
	h.draw_circle(seal_p, 16.0, seal_c, true, -1.0, true)
	h.draw_circle(seal_p, 16.0, ICING, false, 2.2, true)
	h.draw_circle(seal_p, 19.5, Color(ring_c.r, ring_c.g, ring_c.b, 0.48), false, 1.6, true)
	h.emblem(seal_p, 9.2, WHITE, "star" if mixed else "heart")


func _draw_soft_sound_bars(h, p: Vector2, col: Color, motion: bool, t: float) -> void:
	# 听音指示台的柔和声纹徽标（非按钮质感，清晰传达“正在听声音”）
	h.draw_circle(p, 22.0, HONEY_SOFT, true, -1.0, true)
	h.draw_circle(p, 22.0, WARM_LINE, false, 2.0, true)
	var heights: Array = [10.0, 18.0, 24.0, 16.0, 10.0]
	for i in range(5):
		var bx: float = p.x + float(i - 2) * 6.5
		var base_h: float = float(heights[i])
		var anim: float = (0.78 + 0.28 * sin(t * 5.2 + float(i) * 1.15)) if motion else 1.0
		var hh: float = base_h * anim * 0.5
		h.line([Vector2(bx, p.y - hh), Vector2(bx, p.y + hh)], col, 3.6)


func _draw_album_corners(h, r: Rect2, c: Color) -> void:
	# 圆润绘本花边护角（取代尖角三角形，贴合软糖柔和调性）
	var soft_c: Color = _shell_soft(c)
	var corners: Array = [
		[Vector2(r.position.x + 18.0, r.position.y + 18.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(r.end.x - 18.0, r.position.y + 18.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(r.position.x + 18.0, r.end.y - 18.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[Vector2(r.end.x - 18.0, r.end.y - 18.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
	]
	for item in corners:
		var o: Vector2 = item[0]
		var dx: Vector2 = item[1]
		var dy: Vector2 = item[2]
		h.draw_circle(o, 6.5, soft_c, true, -1.0, true)
		h.draw_circle(o + dx * 12.0, 3.6, c, true, -1.0, true)
		h.draw_circle(o + dy * 12.0, 3.6, c, true, -1.0, true)


func _draw_starlight_emblem(h, c: Vector2, motion: bool, t: float, sc: float = 1.0) -> void:
	var glow_r: float = (52.0 + (4.0 * sin(t * 3.0) if motion else 0.0)) * sc
	h.draw_circle(c, glow_r, Color(1.0, 0.87, 0.45, 0.35), true, -1.0, true)
	h.emblem(c + Vector2(0.0, 4.0 * sc), 46.0 * sc, CARAMEL, "star")
	h.emblem(c, 46.0 * sc, HONEY, "star")
	h.emblem(c, 28.0 * sc, CREAM, "star")
	var offs: Array[Vector2] = [Vector2(-44.0, -34.0), Vector2(46.0, -28.0), Vector2(-42.0, 36.0), Vector2(42.0, 34.0)]
	for i in range(offs.size()):
		var op: Vector2 = c + offs[i] * sc
		var sr: float = (9.0 + (2.5 * sin(t * 4.0 + float(i) * 1.4) if motion else 0.0)) * sc
		h.sparkle(op, sr, MINT if i % 2 == 0 else BERRY)


func _draw_music_note(h, p: Vector2, sc: float, c: Color) -> void:
	# 纯矢量双八分音符，不使用特殊 Unicode 字符
	var left_head: Vector2 = p + Vector2(-9.0, 9.0) * sc
	var right_head: Vector2 = p + Vector2(9.0, 5.0) * sc
	var left_top: Vector2 = left_head + Vector2(4.0, -22.0) * sc
	var right_top: Vector2 = right_head + Vector2(4.0, -22.0) * sc
	h.draw_line(left_head + Vector2(4.0, -2.0) * sc, left_top, c, 3.2 * sc, true)
	h.draw_line(right_head + Vector2(4.0, -2.0) * sc, right_top, c, 3.2 * sc, true)
	h.draw_line(left_top, right_top, c, 5.5 * sc, true)
	h.draw_circle(left_head, 5.8 * sc, c, true, -1.0, true)
	h.draw_circle(right_head, 5.8 * sc, c, true, -1.0, true)
	h.draw_circle(left_head + Vector2(-1.5, -1.5) * sc, 1.8 * sc, GLOSS_DOT, true, -1.0, true)
	h.draw_circle(right_head + Vector2(-1.5, -1.5) * sc, 1.8 * sc, GLOSS_DOT, true, -1.0, true)


func _draw_gloss_bar(h, r: Rect2) -> void:
	if r.size.x < 12.0 or r.size.y < 2.0:
		return
	var rad: float = minf(r.size.y * 0.5, r.size.x * 0.25)
	_draw_round_poly(h, r, rad, GLOSS_TOP)


func _draw_soft_ellipse(h, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 20
	for i in range(steps):
		var a: float = TAU * float(i) / float(steps)
		pts.append(Vector2(c.x + cos(a) * rx, c.y + sin(a) * ry))
	h.draw_colored_polygon(pts, col)


func _draw_round_poly(h, r: Rect2, rad: float, col: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if r.size.x < 4.0 or r.size.y < 4.0:
		h.draw_rect(r, col, true)
		return
	var pts: PackedVector2Array = _round_rect_points(r, rad)
	if pts.size() >= 3:
		h.draw_colored_polygon(pts, col)


func _draw_round_ring(h, r: Rect2, rad: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = _round_rect_points(r, rad)
	if pts.size() >= 3:
		pts.append(pts[0])
		h.draw_polyline(pts, col, width, true)


func _round_rect_points(r: Rect2, rad: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if r.size.x < 2.0 or r.size.y < 2.0:
		return pts
	# 限制圆角上限为短边的 0.44（极窄矩形进一步压至 0.40），防止相邻圆弧切点重合导致三角化失败
	var min_side: float = minf(r.size.x, r.size.y)
	var cap_ratio: float = 0.40 if min_side < 8.0 else 0.46
	var cr: float = clampf(rad, 0.0, min_side * cap_ratio)
	if cr < 0.8:
		return PackedVector2Array([
			r.position,
			Vector2(r.end.x, r.position.y),
			r.end,
			Vector2(r.position.x, r.end.y)
		])
	var centers: Array[Vector2] = [
		Vector2(r.end.x - cr, r.position.y + cr),
		Vector2(r.end.x - cr, r.end.y - cr),
		Vector2(r.position.x + cr, r.end.y - cr),
		Vector2(r.position.x + cr, r.position.y + cr)
	]
	var starts: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	var segs: int = 3 if min_side < 8.0 else 5
	for ci in range(4):
		var cc: Vector2 = centers[ci]
		var a0: float = starts[ci]
		for s in range(segs + 1):
			var a: float = a0 + (PI * 0.5) * float(s) / float(segs)
			var point: Vector2 = Vector2(cc.x + cos(a) * cr, cc.y + sin(a) * cr)
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(point) > 0.04:
				pts.append(point)
	if pts.size() > 1 and pts[pts.size() - 1].distance_squared_to(pts[0]) <= 0.04:
		pts.remove_at(pts.size() - 1)
	return pts


# ==============================================================================
# trace 笔画几何、弧线方向与示范工具函数
# ==============================================================================

func _ensure_trace_grid() -> void:
	if _grid_ready:
		return
	_grid_ready = true
	# 精确居中对齐米字格 Rect2(436, 124, 408, 408)（中心 640,328，上下左右各留 9px 宣纸边）
	_append_dashes(_grid_diagonals, Vector2(442.0, 130.0), Vector2(838.0, 526.0), 18.0, 9.0)
	_append_dashes(_grid_diagonals, Vector2(442.0, 526.0), Vector2(838.0, 130.0), 18.0, 9.0)
	_append_dashes(_grid_axes, Vector2(440.0, 328.0), Vector2(840.0, 328.0), 16.0, 8.0)
	_append_dashes(_grid_axes, Vector2(640.0, 128.0), Vector2(640.0, 528.0), 16.0, 8.0)


func _append_dashes(target: PackedVector2Array, a: Vector2, b: Vector2, pitch: float, seg: float) -> void:
	var dist: float = a.distance_to(b)
	if dist <= 1.0:
		return
	var dir: Vector2 = a.direction_to(b)
	var cur: float = 0.0
	while cur < dist:
		target.append(a + dir * cur)
		target.append(a + dir * minf(cur + seg, dist))
		cur += pitch


func _trace_width_for_count(stroke_count: int) -> float:
	# 短笔画保持饱满大字不退化，中高笔画逐档收精，让“蘸”等 20+ 画汉字内部镂空清晰不粘连
	if stroke_count <= 3:
		return 40.0
	if stroke_count <= 6:
		return 31.0
	if stroke_count <= 10:
		return 24.0
	if stroke_count <= 13:
		return 18.5
	if stroke_count <= 16:
		return 15.0
	if stroke_count <= 19:
		return 13.0
	return 11.5


func _trace_groove_pad(base_w: float, stroke_count: int) -> float:
	if stroke_count >= 16:
		return 1.6
	if stroke_count >= 12:
		return 2.0
	return clampf(base_w * 0.13, 2.4, 3.8)


func trace_raw_center() -> Vector2:
	return Vector2(640.0, 338.0)


func trace_safe_rect(stroke_count: int) -> Rect2:
	# 供 voyage.gd::get_paths 与本绘制器共享的米字格内安全框，扣除笔身外槽半宽与四边呼吸留白
	var base_w: float = _trace_width_for_count(stroke_count)
	var ink_r: float = (base_w + _trace_groove_pad(base_w, stroke_count)) * 0.5
	var margin: float = 16.0 if stroke_count >= 14 else 14.0
	var half: float = maxf(120.0, 204.0 - ink_r - margin)
	return Rect2(640.0 - half, 328.0 - half, half * 2.0, half * 2.0)


func _path_length(pts: PackedVector2Array) -> float:
	var total: float = 0.0
	var count: int = pts.size()
	for i in range(count - 1):
		total += pts[i].distance_to(pts[i + 1])
	return total


func _is_degenerate_path(pts: PackedVector2Array) -> bool:
	var count: int = pts.size()
	if count <= 1:
		return true
	var acc: float = 0.0
	for i in range(count - 1):
		acc += pts[i].distance_to(pts[i + 1])
		if acc >= 0.5:
			return false
	return true


func _draw_stroke_path(h, pts: PackedVector2Array, c: Color, w: float) -> void:
	var count: int = pts.size()
	if count == 0:
		return
	if _is_degenerate_path(pts):
		_draw_soft_dot(h, pts[0], w * 0.49, c)
		return
	h.draw_polyline(pts, c, w, true)
	# 在首尾及明显拐角用柔边圆帽纹理合批补帽，大幅减少 draw calls 并保持转角圆润（仅用于不透明实色层）
	var cap_r: float = w * 0.49
	_draw_soft_dot(h, pts[0], cap_r, c)
	_draw_soft_dot(h, pts[count - 1], cap_r, c)
	for i in range(1, count - 1):
		var v0: Vector2 = pts[i] - pts[i - 1]
		var v1: Vector2 = pts[i + 1] - pts[i]
		var d0: float = v0.length_squared()
		var d1: float = v1.length_squared()
		if d0 <= 0.0001 or d1 <= 0.0001:
			continue
		if v0.dot(v1) < 0.95 * sqrt(d0 * d1):
			_draw_soft_dot(h, pts[i], cap_r, c)


func _draw_trace_guide_batch(h, strokes: Array[PackedVector2Array], fill_c: Color, groove_c: Color, w: float, stroke_count: int) -> void:
	# 分层统画未描底字：先整字凹槽底边、再整字奶咖笔芯、最后柔和中脊，消除交叉处暗色割裂线
	if strokes.is_empty():
		return
	var groove_w: float = w + _trace_groove_pad(w, stroke_count)
	for pts in strokes:
		if pts.size() > 0:
			_draw_stroke_path(h, pts, groove_c, groove_w)
	for pts in strokes:
		if pts.size() > 0:
			_draw_stroke_path(h, pts, fill_c, w)
	var ridge_w: float = clampf(w * 0.22, 2.2, 5.2)
	var ridge_col: Color = Color(1.0, 0.99, 0.95, 0.20 if stroke_count >= 16 else 0.26)
	for pts in strokes:
		if pts.size() >= 2 and _path_length(pts) >= 24.0:
			h.draw_polyline(pts, ridge_col, ridge_w, true)


func _draw_trace_guide_stroke(h, pts: PackedVector2Array, fill_c: Color, groove_c: Color, w: float) -> void:
	# 单笔底字凹槽回退入口
	var count: int = pts.size()
	if count == 0:
		return
	var groove_w: float = w + clampf(w * 0.13, 1.8, 3.8)
	_draw_stroke_path(h, pts, groove_c, groove_w)
	_draw_stroke_path(h, pts, fill_c, w)
	if count >= 2 and _path_length(pts) >= 24.0:
		var ridge_w: float = clampf(w * 0.22, 2.2, 5.2)
		h.draw_polyline(pts, Color(1.0, 0.99, 0.95, 0.26), ridge_w, true)


func _draw_gummy_stroke(h, pts: PackedVector2Array, c: Color, w: float) -> void:
	# Q 弹丝滑软糖笔迹：边衬随细笔宽自适应收敛防高笔画粘连，保留短笔画饱满高光质感
	var count: int = pts.size()
	if count == 0:
		return
	if _is_degenerate_path(pts):
		_draw_soft_dot(h, pts[0], w * 0.50, c)
		return
	var edge_pad: float = clampf(w * 0.12, 1.6, 2.6)
	_draw_stroke_path(h, pts, c.darkened(0.18), w + edge_pad)
	_draw_stroke_path(h, pts, c, w)
	var hi_w: float = clampf(w * 0.22, 2.0, 5.8)
	h.draw_polyline(pts, Color(1.0, 0.99, 0.95, 0.38), hi_w, true)


func _trace_future_fill_for_count(stroke_count: int) -> Color:
	# 按笔画密度分三档提升未描底稿对比度，复杂多笔画字清晰不发虚且不抢高亮轨
	if stroke_count >= 18:
		return TRACE_COMPLEX_FILL
	if stroke_count >= 12:
		return TRACE_MID_FILL
	return TRACE_BASE_FILL


func _trace_future_groove_for_count(stroke_count: int) -> Color:
	if stroke_count >= 18:
		return TRACE_COMPLEX_GROOVE
	if stroke_count >= 12:
		return TRACE_MID_GROOVE
	return TRACE_BASE_GROOVE


func _trace_start_badge_metrics(base_w: float, stroke_len: float) -> Vector2:
	# 返回 Vector2(star_r, pad_r)：兼顾手机端红星起笔辨识度与短笔画/多笔画净空，不吞没笔画形态
	if stroke_len < 96.0:
		var short_t: float = clampf((stroke_len - 28.0) / 68.0, 0.0, 1.0)
		var star_s: float = lerpf(9.4, clampf(base_w * 0.48, 11.0, 14.6), short_t)
		var pad_s: float = lerpf(2.6, clampf(base_w * 0.15, 3.1, 3.8), short_t)
		return Vector2(star_s, pad_s)
	var star_r: float = clampf(base_w * 0.49, 11.4, 15.6)
	var pad_r: float = clampf(base_w * 0.16, 3.2, 4.0)
	return Vector2(star_r, pad_r)


func _trace_start_badge_radius(base_w: float, stroke_len: float) -> float:
	var m: Vector2 = _trace_start_badge_metrics(base_w, stroke_len)
	return m.x + m.y


func _trace_end_badge_radius(base_w: float, stroke_len: float) -> float:
	# 终点靶环体量弱于起笔红星，短笔画按净空适度收敛以留出方向箭与轨道长度辨识空间
	var ideal_r: float = clampf(base_w * 0.40, 8.8, 11.8)
	var max_short_r: float = maxf(6.6, stroke_len * 0.125)
	return clampf(minf(ideal_r, max_short_r), 6.6, 11.8)


func _trace_should_show_end(pts: PackedVector2Array, head_pt: Vector2, end_pt: Vector2, stroke_len: float, base_w: float) -> bool:
	if pts.size() < 2 or stroke_len < 38.0:
		return false
	var start_r: float = _trace_start_badge_radius(base_w, stroke_len)
	var end_r: float = _trace_end_badge_radius(base_w, stroke_len)
	var min_span: float = maxf(30.0, start_r + end_r + 10.0)
	return head_pt.distance_to(end_pt) >= min_span


func _trace_arrow_clearances(base_w: float, stroke_len: float) -> Vector2:
	# 返回 Vector2(min_head_d, min_end_d)：短笔画紧贴起止徽章净空放行方向箭，长笔画保留宽松间距
	var start_r: float = _trace_start_badge_radius(base_w, stroke_len)
	var end_r: float = _trace_end_badge_radius(base_w, stroke_len)
	if stroke_len < 110.0:
		return Vector2(start_r + 12.5, end_r + 10.0)
	var head_d: float = minf(maxf(start_r + 20.0, base_w * 1.35), stroke_len * 0.44)
	var end_d: float = minf(maxf(end_r + 16.0, base_w * 1.05), stroke_len * 0.36)
	return Vector2(head_d, end_d)


func _trace_demo_progress(demo_t: float, stroke_len: float) -> float:
	# 短笔画留出起笔定格与收笔停顿，让起点、行笔方向与终点落位一眼可读
	if stroke_len < 96.0:
		return smoothstep(0.16, 1.24, demo_t)
	return smoothstep(0.08, 1.50, demo_t)


func _draw_trace_title_chip(h, g, title: String, board_top: float) -> void:
	# 描写页专用标题安全区适配：同时避开顶部状态栏/挖孔、左右顶栏圆钮以及下方画板上缘
	var safe_r: Rect2 = g.layout.safe
	var safe_top: float = safe_r.position.y
	var avail_h: float = board_top - safe_top
	var chip_h: float = 56.0 if avail_h >= 76.0 else clampf(avail_h - 14.0, 42.0, 56.0)
	var half_h: float = chip_h * 0.5
	var ideal_y: float = float(g.layout.top_y) - 3.0
	var min_cy: float = safe_top + half_h + 6.0
	var max_cy: float = board_top - half_h - 8.0
	var cy: float = clampf(ideal_y, min_cy, max_cy) if min_cy <= max_cy else (safe_top + board_top) * 0.5

	var avail_left: float = safe_r.position.x + 12.0
	var avail_right: float = safe_r.end.x - 12.0
	if g.controls is Dictionary:
		var ctrl_keys: Array = g.controls.keys()
		for ki in range(ctrl_keys.size()):
			var ctrl_raw: Variant = g.controls[ctrl_keys[ki]]
			if not (ctrl_raw is Array):
				continue
			var ctrl_arr: Array = ctrl_raw
			if ctrl_arr.is_empty() or not (ctrl_arr[0] is Rect2):
				continue
			var cr: Rect2 = ctrl_arr[0]
			var cc: Vector2 = cr.get_center()
			if cc.y >= board_top:
				continue
			if cc.x < 640.0:
				avail_left = maxf(avail_left, cr.end.x + 14.0)
			else:
				avail_right = minf(avail_right, cr.position.x - 14.0)

	var raw_w: float = clampf(float(title.length()) * 31.0 + 83.0, 171.0, 780.0)
	var total_avail_w: float = maxf(140.0, avail_right - avail_left)
	var sym_half: float = minf(640.0 - avail_left, avail_right - 640.0)
	var cx: float = 640.0
	var chip_w: float = raw_w
	if sym_half * 2.0 >= minf(raw_w, 171.0):
		chip_w = minf(raw_w, sym_half * 2.0)
	else:
		chip_w = minf(raw_w, total_avail_w)
		cx = (avail_left + avail_right) * 0.5

	var rad: int = int(roundf(chip_h * 0.5))
	var chip_r: Rect2 = h.center(cx, cy, chip_w, chip_h)
	h.inkbox(chip_r, CREAM, rad, Color("#fffdf0"), 3, true)
	var font_sz: int = clampi(int(roundf(chip_h * 0.50)), 22, 28)
	h.text_at(title, Vector2(cx, cy - 1.0), font_sz, BROWN, 880, chip_w - 24.0)


func _sync_trace_bottom_controls(h, g, v, demo_on: bool, motion: bool, t: float) -> void:
	# 完善描写页底部控件层级：仅调整视觉强调参数，绝不改动 Rect2 坐标与点击响应语义
	if not (g.controls is Dictionary):
		return
	var demo_raw: Variant = g.controls.get("trip_demo", null)
	if demo_raw is Array:
		var demo_arr: Array = demo_raw
		if demo_arr.size() >= 5 and demo_arr[0] is Rect2:
			demo_arr[3] = true
			demo_arr[4] = TRACE_DEMO_ACTIVE_BTN if demo_on else TRACE_DEMO_BTN
			var demo_r: Rect2 = demo_arr[0]
			var demo_pressed: bool = str(g.pressed) == "trip_demo"
			var need_nudge: bool = demo_on or (not bool(v.pen.active) and (int(v.pen.misses) >= 1 or float(g.idle) >= 4.5))
			if need_nudge and not demo_pressed:
				var btn_r: Rect2 = demo_r.grow(-3.0)
				var pulse: float = (sin(t * 4.2) * 0.5 + 0.5) if motion else 0.72
				var ring_pad: float = 3.5 + (2.5 * pulse if motion else 1.2)
				var ring_c: Color = Color(HONEY.r, HONEY.g, HONEY.b, (0.48 + 0.34 * pulse) if demo_on else (0.30 + 0.28 * pulse))
				_draw_round_ring(h, btn_r.grow(ring_pad), btn_r.size.y * 0.5 + ring_pad, ring_c, 4.2 if demo_on else 3.4)
				if demo_on:
					var sp_r: float = 7.5 + (2.2 * pulse if motion else 0.0)
					h.sparkle(Vector2(btn_r.position.x - 10.0, btn_r.position.y + 8.0), sp_r, HONEY)
					h.sparkle(Vector2(btn_r.end.x + 10.0, btn_r.position.y + 10.0), sp_r * 0.85, CREAM)
	# 右侧跳过/切步入口保持次级奶油样式，不抢描红主任务与示范入口权重
	var pass_raw: Variant = g.controls.get("trip_pass", null)
	if pass_raw is Array:
		var pass_arr: Array = pass_raw
		if pass_arr.size() >= 5:
			pass_arr[3] = false


func _draw_trace_progress_indicator(h, g, total_strokes: int, cur_stroke: int) -> void:
	# 明确非按钮化进度指示：扁平半透明轻衬底、零厚底托与零阴影，与左右立体按钮彻底区分
	var foot_shift: float = float(g.layout.foot_shift)
	var foot_y: float = 642.0 + foot_shift
	var cx: float = 640.0
	var max_w: float = 200.0

	if g.controls is Dictionary:
		var demo_raw: Variant = g.controls.get("trip_demo", null)
		var pass_raw: Variant = g.controls.get("trip_pass", null)
		var left_lim: float = 472.0
		var right_lim: float = 808.0
		if demo_raw is Array:
			var demo_arr: Array = demo_raw
			if demo_arr.size() > 0 and demo_arr[0] is Rect2:
				var dr: Rect2 = demo_arr[0]
				left_lim = dr.end.x + 14.0
				foot_y = dr.get_center().y
		if pass_raw is Array:
			var pass_arr: Array = pass_raw
			if pass_arr.size() > 0 and pass_arr[0] is Rect2:
				var pr: Rect2 = pass_arr[0]
				right_lim = pr.position.x - 14.0
		if right_lim > left_lim + 80.0:
			max_w = minf(200.0, right_lim - left_lim)
			cx = clampf(640.0, left_lim + max_w * 0.5, right_lim - max_w * 0.5)

	var box_w: float = maxf(132.0, max_w)
	var box_h: float = 42.0 if foot_shift < -10.0 else 46.0
	var box_r: Rect2 = h.center(cx, foot_y, box_w, box_h)
	_draw_round_poly(h, box_r, 12.0, TRACE_PROG_BG)
	_draw_round_ring(h, box_r, 12.0, TRACE_PROG_EDGE, 1.4)

	var is_done: bool = total_strokes > 0 and cur_stroke >= total_strokes
	var badge_text: String = "写好啦！" if is_done else (
		("第 %d / %d 笔" % [cur_stroke + 1, total_strokes]) if total_strokes > 0 else "写好啦"
	)
	var txt_y: float = foot_y - (7.5 if foot_shift < -10.0 else 8.5)
	h.text_at(badge_text, Vector2(cx, txt_y), 20, JADE if is_done else BROWN, 730, box_w - 22.0)

	if total_strokes > 0:
		var bar_w: float = clampf(box_w - 38.0, 92.0, 146.0)
		var bar_h: float = 7.0
		var bar_y: float = foot_y + (7.0 if foot_shift < -10.0 else 8.0)
		var bar_r: Rect2 = Rect2(cx - bar_w * 0.5, bar_y, bar_w, bar_h)
		_draw_safe_capsule(h, bar_r, TRACE_PROG_TRACK)
		if cur_stroke < total_strokes:
			var cur_ratio: float = clampf(float(cur_stroke + 1) / float(total_strokes), 0.0, 1.0)
			var cur_w: float = maxf(bar_h + 2.0, bar_w * cur_ratio)
			_draw_safe_capsule(h, Rect2(bar_r.position, Vector2(cur_w, bar_h)), TRACE_PROG_CUR)
		var done_ratio: float = clampf(float(cur_stroke) / float(total_strokes), 0.0, 1.0)
		if done_ratio > 0.01:
			var done_w: float = maxf(bar_h + 1.0, bar_w * done_ratio)
			_draw_safe_capsule(h, Rect2(bar_r.position, Vector2(done_w, bar_h)), MINT)
		if total_strokes >= 2 and total_strokes <= 10:
			var tick_col: Color = Color(1.0, 0.99, 0.95, 0.72)
			for k in range(1, total_strokes):
				var tx: float = bar_r.position.x + bar_w * float(k) / float(total_strokes)
				h.draw_line(Vector2(tx, bar_r.position.y + 0.8), Vector2(tx, bar_r.end.y - 0.8), tick_col, 1.4, true)


func _trace_soften_head_stub(cleaned: PackedVector2Array, base_w: float) -> PackedVector2Array:
	# 轻度消除起笔短顿笔歪头与温和起笔折角：微调严格限幅在触点误差内，保留所有 90° 横折/竖折
	var n: int = cleaned.size()
	if n < 3:
		return cleaned
	var total_len: float = _path_length(cleaned)
	var d0: float = cleaned[0].distance_to(cleaned[1])
	var d1: float = cleaned[1].distance_to(cleaned[2])
	var rem_len: float = maxf(0.0, total_len - d0)
	if total_len < 48.0 or d0 <= 1.0 or d1 <= 1.0 or rem_len <= 1.0:
		return cleaned
	var v0: Vector2 = cleaned[0].direction_to(cleaned[1])
	var v1: Vector2 = cleaned[1].direction_to(cleaned[2])
	var dot0: float = clampf(v0.dot(v1), -1.0, 1.0)
	var is_stub_noise: bool = d0 <= 24.0 and d0 < d1 * 0.60 and d0 < total_len * 0.22 and dot0 >= 0.18 and dot0 < 0.93
	var max_soft_d0: float = clampf(base_w * 1.55, 24.0, 44.0)
	var tiny_hook: bool = d0 <= 22.0 and d0 < rem_len * 0.34 and d0 < total_len * 0.24 and dot0 > -0.65 and dot0 < 0.94
	var soft_lead: bool = d0 <= max_soft_d0 and d0 < rem_len * 0.48 and d0 < total_len * 0.34 and dot0 >= 0.22 and dot0 < 0.94
	if not (is_stub_noise or tiny_hook or soft_lead):
		return cleaned

	var p0: Vector2 = cleaned[0]
	var p1: Vector2 = cleaned[1]
	var p2: Vector2 = cleaned[2]
	if is_stub_noise:
		# 将楷体起笔歪出的短顿尖向主干轴线柔和收正，单端最大位移严格 <= 10px（远小于 78px 起点半径）
		var p0_proj: Vector2 = p1 + v1 * (p0 - p1).dot(v1)
		var shift_cap: float = minf(10.0, minf(base_w * 0.52, d0 * 0.58))
		p0 = p0 + ((p0_proj - p0) * 0.62).limit_length(shift_cap)

	var blend_dist: float = minf(d1 * 0.55, maxf(d0 * 1.18, 16.0))
	var q: Vector2 = p1.lerp(p2, clampf(blend_dist / maxf(d1, 0.001), 0.0, 0.62))
	var proj_t: float = clampf(d0 / maxf(d0 + blend_dist, 0.001), 0.25, 0.55)
	var chord_pt: Vector2 = p0.lerp(q, proj_t)
	var pull: float = 0.74 if is_stub_noise else (0.70 if d0 <= 22.0 else 0.58)
	var ctrl: Vector2 = p1.lerp(chord_pt, pull)
	var out: PackedVector2Array = PackedVector2Array()
	var segs: int = 6
	for s in range(segs + 1):
		var u: float = float(s) / float(segs)
		var inv: float = 1.0 - u
		var pt: Vector2 = p0 * (inv * inv) + ctrl * (2.0 * inv * u) + q * (u * u)
		if out.is_empty() or out[out.size() - 1].distance_squared_to(pt) > 0.25:
			out.append(pt)
	if q.distance_squared_to(p2) > 0.25:
		out.append(p2)
	for i in range(3, n):
		out.append(cleaned[i])
	return out


func _trace_soften_press_tail(pts: PackedVector2Array) -> PackedVector2Array:
	# 专门柔化捺画末端生硬折出的水平横尾（如“爸”捺画）：仅作用于右下斜行后突折近水平的尾部，
	# 终点及曲线偏移严格限幅 <= 16px，绝不误伤横折、竖弯、竖弯钩、斜钩与卧钩。
	var n: int = pts.size()
	if n < 3:
		return pts
	var total_len: float = _path_length(pts)
	if total_len < 84.0:
		return pts

	# 从终点回溯连续的近水平向右末段
	var tail_idx: int = n - 1
	var tail_arc: float = 0.0
	while tail_idx > 1:
		var seg_a: Vector2 = pts[tail_idx - 1]
		var seg_b: Vector2 = pts[tail_idx]
		var seg_l: float = seg_a.distance_to(seg_b)
		if seg_l < 0.5:
			tail_idx -= 1
			continue
		var seg_d: Vector2 = (seg_b - seg_a) / seg_l
		if seg_d.x < 0.78 or absf(seg_d.y) > 0.36:
			break
		if total_len - (tail_arc + seg_l) < maxf(40.0, total_len * 0.42):
			break
		tail_arc += seg_l
		tail_idx -= 1

	if tail_idx >= n - 1 or tail_idx < 1:
		return pts

	var p_knee: Vector2 = pts[tail_idx]
	var p_end: Vector2 = pts[n - 1]
	var tail_vec: Vector2 = p_end - p_knee
	var tail_dist: float = tail_vec.length()
	if tail_dist < 14.0 or tail_dist > total_len * 0.48:
		return pts
	var v_tail: Vector2 = tail_vec / tail_dist
	if v_tail.x < 0.78 or absf(v_tail.y) > 0.36:
		return pts

	# 沿拐点之前回溯斜下主干方向，防止受单个近邻小点扰动
	var pre_idx: int = tail_idx - 1
	var pre_acc: float = pts[pre_idx].distance_to(p_knee)
	while pre_idx > 0 and pre_acc < 48.0:
		var step_a: Vector2 = pts[pre_idx - 1]
		var step_b: Vector2 = pts[pre_idx]
		var step_l: float = step_a.distance_to(step_b)
		if step_l < 0.5:
			pre_idx -= 1
			continue
		var step_d: Vector2 = (step_b - step_a) / step_l
		if step_d.x < 0.32 or step_d.y < 0.28:
			break
		pre_acc += step_l
		pre_idx -= 1

	var pre_vec: Vector2 = p_knee - pts[pre_idx]
	var pre_dist: float = pre_vec.length()
	if pre_dist < 36.0:
		return pts
	var v_prev: Vector2 = pre_vec / pre_dist
	if v_prev.x < 0.40 or v_prev.y < 0.36:
		return pts
	# 必须是从右下斜行逆时针向上折平的钝角转向，绝不触碰 90° 折与锐角钩
	var cross_v: float = v_prev.cross(v_tail)
	var dot_v: float = clampf(v_prev.dot(v_tail), -1.0, 1.0)
	if cross_v > -0.18 or dot_v < 0.42 or dot_v > 0.96:
		return pts

	var seg_prev: Vector2 = p_knee - pts[tail_idx - 1]
	var d_prev: float = seg_prev.length()
	if d_prev < 2.0:
		return pts
	var seg_prev_dir: Vector2 = seg_prev / d_prev

	var soft_dir: Vector2 = v_prev.lerp(v_tail, 0.40).normalized()
	var ideal_end: Vector2 = p_knee + soft_dir * (tail_dist * 0.84)
	var max_end_shift: float = minf(16.0, minf(tail_dist * 0.42, total_len * 0.12))
	var p_end_new: Vector2 = p_end + (ideal_end - p_end).limit_length(max_end_shift)

	var cut_in: float = minf(d_prev * 0.55, maxf(24.0, tail_dist * 0.55))
	var a_pt: Vector2 = p_knee - seg_prev_dir * cut_in
	var chord_mid: Vector2 = a_pt.lerp(p_end_new, 0.46)
	var ctrl_shift: float = minf(12.0, p_knee.distance_to(chord_mid) * 0.45)
	var ctrl: Vector2 = p_knee + (chord_mid - p_knee).limit_length(ctrl_shift)

	var out: PackedVector2Array = PackedVector2Array()
	for i in range(tail_idx):
		out.append(pts[i])
	var segs: int = 6
	for s in range(segs + 1):
		var u: float = float(s) / float(segs)
		var inv: float = 1.0 - u
		var pt: Vector2 = a_pt * (inv * inv) + ctrl * (2.0 * inv * u) + p_end_new * (u * u)
		if out.is_empty() or out[out.size() - 1].distance_squared_to(pt) > 0.25:
			out.append(pt)
	return out


func _trace_soften_tail_stub(pts: PackedVector2Array, base_w: float) -> PackedVector2Array:
	# 轻度抚平非捺画的收笔小回锋垂尾（转向角 21°~61°），严格排除全部 90° 折笔与一切钩/提
	var n: int = pts.size()
	if n < 3:
		return pts
	var total_len: float = _path_length(pts)
	if total_len < 52.0:
		return pts
	var p_a: Vector2 = pts[n - 3]
	var p_b: Vector2 = pts[n - 2]
	var p_c: Vector2 = pts[n - 1]
	var d_prev: float = p_a.distance_to(p_b)
	var d_last: float = p_b.distance_to(p_c)
	if d_prev <= 1.0 or d_last <= 1.0:
		return pts
	if d_last > minf(22.0, total_len * 0.20) or d_last >= d_prev * 0.55:
		return pts
	var v_prev: Vector2 = p_a.direction_to(p_b)
	var v_last: Vector2 = p_b.direction_to(p_c)
	var dot_last: float = clampf(v_prev.dot(v_last), -1.0, 1.0)
	if dot_last < 0.48 or dot_last > 0.93:
		return pts

	var pc_proj: Vector2 = p_b + v_prev * (p_c - p_b).dot(v_prev)
	var shift_cap: float = minf(10.0, minf(base_w * 0.50, d_last * 0.58))
	var pc_new: Vector2 = p_c + ((pc_proj - p_c) * 0.62).limit_length(shift_cap)
	var cut_in: float = minf(d_prev * 0.45, maxf(d_last * 1.15, 14.0))
	var start_pt: Vector2 = p_b - v_prev * cut_in
	var chord_pt: Vector2 = start_pt.lerp(pc_new, 0.55)
	var ctrl: Vector2 = p_b.lerp(chord_pt, 0.68)

	var out: PackedVector2Array = PackedVector2Array()
	for i in range(n - 2):
		out.append(pts[i])
	var segs: int = 5
	for s in range(segs + 1):
		var u: float = float(s) / float(segs)
		var inv: float = 1.0 - u
		var pt: Vector2 = start_pt * (inv * inv) + ctrl * (2.0 * inv * u) + pc_new * (u * u)
		if out.is_empty() or out[out.size() - 1].distance_squared_to(pt) > 0.25:
			out.append(pt)
	return out


func _trace_mild_mid_smooth(pts: PackedVector2Array, base_w: float) -> PackedVector2Array:
	# 仅对近直线小波浪抖动（dot >= 0.72）做极轻单轮保端点微平滑，绝不改真实折角与弧线结构
	var n: int = pts.size()
	if n < 4:
		return pts
	var max_shift: float = minf(4.5, base_w * 0.24)
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(n)
	out[0] = pts[0]
	out[n - 1] = pts[n - 1]
	for i in range(1, n - 1):
		var prev_p: Vector2 = pts[i - 1]
		var cur_p: Vector2 = pts[i]
		var next_p: Vector2 = pts[i + 1]
		var la: float = prev_p.distance_to(cur_p)
		var lb: float = cur_p.distance_to(next_p)
		if la > 1.0 and lb > 1.0:
			var da: Vector2 = (cur_p - prev_p) / la
			var db: Vector2 = (next_p - cur_p) / lb
			if da.dot(db) >= 0.72:
				var avg: Vector2 = prev_p * 0.22 + cur_p * 0.56 + next_p * 0.22
				out[i] = cur_p + (avg - cur_p).limit_length(max_shift)
				continue
		out[i] = cur_p
	return out


func _smooth_trace_points(pts: PackedVector2Array, base_w: float) -> PackedVector2Array:
	# 轻度消除手写中线端部噪声（起笔短顿、捺画折横尾、收笔微垂尾）与近直线微抖动：
	# 不改有效笔数/笔顺与原始交互路径，所有微调严格控制在触点既有误差内，保留全部 90° 折与锐角钩。
	var n: int = pts.size()
	if n < 3:
		return pts
	var cleaned: PackedVector2Array = PackedVector2Array()
	cleaned.append(pts[0])
	for i in range(1, n):
		if cleaned[cleaned.size() - 1].distance_squared_to(pts[i]) > 0.25:
			cleaned.append(pts[i])
	if cleaned.size() < 3:
		return cleaned

	var stage1: PackedVector2Array = _trace_soften_head_stub(cleaned, base_w)
	var stage2: PackedVector2Array = _trace_soften_press_tail(stage1)
	if stage2.size() == stage1.size() and stage2[stage2.size() - 1].distance_squared_to(stage1[stage1.size() - 1]) <= 0.01:
		stage2 = _trace_soften_tail_stub(stage1, base_w)
	var stage3: PackedVector2Array = _trace_mild_mid_smooth(stage2, base_w)

	var m: int = stage3.size()
	if m < 3:
		return stage3
	var out: PackedVector2Array = PackedVector2Array()
	out.append(stage3[0])
	for i in range(1, m - 1):
		var prev_p: Vector2 = stage3[i - 1]
		var cur_p: Vector2 = stage3[i]
		var next_p: Vector2 = stage3[i + 1]
		var len_a: float = prev_p.distance_to(cur_p)
		var len_b: float = cur_p.distance_to(next_p)
		if len_a < 1.0 or len_b < 1.0:
			continue
		var dir_a: Vector2 = prev_p.direction_to(cur_p)
		var dir_b: Vector2 = cur_p.direction_to(next_p)
		var dot_mid: float = clampf(dir_a.dot(dir_b), -1.0, 1.0)
		if dot_mid >= 0.35 and dot_mid < 0.985:
			var cut_cap: float = 13.0 if dot_mid >= 0.55 else 10.0
			var cut: float = minf(cut_cap, minf(len_a, len_b) * 0.30)
			if cut >= 1.5:
				var a_pt: Vector2 = cur_p - dir_a * cut
				var b_pt: Vector2 = cur_p + dir_b * cut
				var mid_pt: Vector2 = a_pt * 0.25 + cur_p * 0.50 + b_pt * 0.25
				if out[out.size() - 1].distance_squared_to(a_pt) > 0.25:
					out.append(a_pt)
				if out[out.size() - 1].distance_squared_to(mid_pt) > 0.25:
					out.append(mid_pt)
				if out[out.size() - 1].distance_squared_to(b_pt) > 0.25:
					out.append(b_pt)
				continue
		if out[out.size() - 1].distance_squared_to(cur_p) > 0.25:
			out.append(cur_p)
	if out[out.size() - 1].distance_squared_to(stage3[m - 1]) > 0.25:
		out.append(stage3[m - 1])
	return out


func _sample_polyline(pts: PackedVector2Array, f: float) -> Vector2:
	var count: int = pts.size()
	if count == 0:
		return Vector2.ZERO
	if count == 1:
		return pts[0]
	var total: float = _path_length(pts)
	if total <= 0.001:
		return pts[0]
	var target_d: float = clampf(f, 0.0, 1.0) * total
	var acc: float = 0.0
	for i in range(count - 1):
		var seg: float = pts[i].distance_to(pts[i + 1])
		if acc + seg >= target_d and seg > 0.001:
			var local_f: float = clampf((target_d - acc) / seg, 0.0, 1.0)
			return pts[i].lerp(pts[i + 1], local_f)
		acc += seg
	return pts[count - 1]


func _slice_polyline(pts: PackedVector2Array, f: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var count: int = pts.size()
	if count == 0:
		return out
	out.append(pts[0])
	if count == 1:
		return out
	var total: float = _path_length(pts)
	if total <= 0.001:
		return out
	var target_d: float = clampf(f, 0.0, 1.0) * total
	var acc: float = 0.0
	for i in range(count - 1):
		var seg: float = pts[i].distance_to(pts[i + 1])
		if acc + seg >= target_d:
			var local_f: float = clampf((target_d - acc) / maxf(seg, 0.001), 0.0, 1.0)
			var end_p: Vector2 = pts[i].lerp(pts[i + 1], local_f)
			if out[out.size() - 1].distance_squared_to(end_p) > 0.04:
				out.append(end_p)
			return out
		acc += seg
		if out[out.size() - 1].distance_squared_to(pts[i + 1]) > 0.04:
			out.append(pts[i + 1])
	return out


func _trace_tangent_at(pts: PackedVector2Array, prog_f: float, stroke_len: float) -> Vector2:
	if pts.size() < 2 or stroke_len <= 1.0:
		return Vector2.RIGHT
	var look_f: float = clampf(16.0 / maxf(stroke_len, 1.0), 0.05, 0.32)
	var f0: float = clampf(prog_f, 0.0, 0.92)
	var f1: float = minf(1.0, f0 + look_f)
	var p0: Vector2 = _sample_polyline(pts, f0)
	var p1: Vector2 = _sample_polyline(pts, f1)
	if p0.distance_squared_to(p1) <= 0.25:
		p1 = pts[pts.size() - 1]
	if p0.distance_squared_to(p1) <= 0.25:
		return Vector2.RIGHT
	return p0.direction_to(p1)


func _draw_track_guide_dashes(h, pts: PackedVector2Array, stroke_len: float, prog_f: float, base_w: float) -> void:
	# 轨道内温和虚线中轴，直观串联起笔星、方向箭与收笔点（短笔画省略防拥挤）
	if stroke_len < 92.0:
		return
	var start_f: float = clampf(prog_f + maxf(32.0, base_w * 1.25) / maxf(stroke_len, 1.0), 0.10, 0.85)
	var end_f: float = clampf(1.0 - maxf(22.0, base_w * 0.95) / maxf(stroke_len, 1.0), 0.16, 0.93)
	if end_f - start_f < 0.14:
		return
	var steps: int = clampi(int(stroke_len / 20.0), 4, 22)
	var dash_col: Color = Color(1.0, 0.98, 0.92, 0.56)
	for k in range(steps):
		if k % 2 == 1:
			continue
		var fa: float = lerpf(start_f, end_f, float(k) / float(steps))
		var fb: float = lerpf(start_f, end_f, float(k + 1) / float(steps))
		var pa: Vector2 = _sample_polyline(pts, fa)
		var pb: Vector2 = _sample_polyline(pts, fb)
		if pa.distance_squared_to(pb) > 1.0:
			h.draw_line(pa, pb, dash_col, 2.2, true)


func _draw_trace_start_hint(h, p: Vector2, dir: Vector2, stroke_len: float, base_w: float, motion: bool, t: float, rem_span: float = -1.0) -> void:
	# 起笔领航星章：与配音“从星星开始”严格一致，奶白包边朱红指向尖角在暖橘轨上高对比可见
	var is_short: bool = stroke_len < 96.0
	var metrics: Vector2 = _trace_start_badge_metrics(base_w, stroke_len)
	var star_r: float = metrics.x
	var badge_r: float = metrics.x + metrics.y
	var eff_span: float = rem_span if rem_span >= 0.0 else stroke_len

	var ring_min: float = badge_r + (1.8 if is_short else 2.4)
	var ring_max: float = badge_r + (4.6 if is_short else 7.0)
	var ring_w: float = clampf(base_w * 0.11, 2.2, 3.2)
	if motion:
		var k: float = (sin(t * 4.0) + 1.0) * 0.5
		var ring_r: float = lerpf(ring_min, ring_max, k)
		var ring_a: float = lerpf(0.68, 0.24, k)
		h.draw_circle(p, ring_r, Color(CORAL.r, CORAL.g, CORAL.b, ring_a), false, ring_w, true)
	else:
		var static_r: float = (ring_min + ring_max) * 0.5
		h.draw_circle(p, static_r, Color(CORAL.r, CORAL.g, CORAL.b, 0.56), false, ring_w, true)

	# 计算起笔领航指向尖角（按剩余起止净空限幅，超短点亦可稳健指向终点靶环而不碰撞）
	var draw_nose: bool = false
	var d: Vector2 = Vector2.RIGHT
	var n: Vector2 = Vector2.DOWN
	var nose_len: float = 0.0
	var out_a: Vector2 = Vector2.ZERO
	var out_b: Vector2 = Vector2.ZERO
	var tip_out: Vector2 = Vector2.ZERO
	if stroke_len >= 22.0 and dir.length_squared() > 0.25:
		var end_outer: float = (_trace_end_badge_radius(base_w, stroke_len) + 1.5) if stroke_len >= 38.0 else 6.2
		var avail_nose: float = eff_span - badge_r - end_outer - 3.6
		if avail_nose >= 4.2:
			draw_nose = true
			d = dir.normalized()
			n = d.orthogonal()
			nose_len = clampf(base_w * 0.44, 9.0, 12.4)
			if stroke_len < 50.0:
				nose_len = clampf(base_w * 0.40, 8.2, 10.6)
			elif is_short:
				var mid_t: float = clampf((stroke_len - 50.0) / 46.0, 0.0, 1.0)
				nose_len = lerpf(7.0, 9.6, mid_t)
			nose_len = minf(nose_len, avail_nose)
			var casing_span: float = badge_r * 0.68
			tip_out = p + d * (badge_r + nose_len + 1.6)
			out_a = p + d * (badge_r * 0.48) + n * casing_span
			out_b = p + d * (badge_r * 0.48) - n * casing_span

	# 统一底层暖影，避免圆形阴影压暗向下伸出的方向尖角
	var sh_off: Vector2 = Vector2(0.0, 1.8)
	if draw_nose:
		h.draw_colored_polygon(PackedVector2Array([out_a + sh_off, tip_out + sh_off, out_b + sh_off]), SHADOW_WARM)
	_draw_soft_dot(h, p + Vector2(0.0, 2.0), badge_r, SHADOW_WARM)

	# 奶白包边 + 朱红方向箭头（在橙黄引导轨与珊瑚呼吸环上仍一眼可辨）
	if draw_nose:
		h.draw_colored_polygon(PackedVector2Array([out_a, tip_out, out_b]), ICING)
		var red_span: float = badge_r * 0.54
		var tip_red: Vector2 = p + d * (badge_r + nose_len - 0.5)
		var red_a: Vector2 = p + d * (badge_r * 0.56) + n * red_span
		var red_b: Vector2 = p + d * (badge_r * 0.56) - n * red_span
		h.draw_colored_polygon(PackedVector2Array([red_a, tip_red, red_b]), RED)
		if nose_len >= 5.5:
			var hi_span: float = badge_r * 0.24
			var tip_hi: Vector2 = p + d * (badge_r + nose_len * 0.52)
			var hi_a: Vector2 = p + d * (badge_r * 0.78) + n * hi_span
			var hi_b: Vector2 = p + d * (badge_r * 0.78) - n * hi_span
			h.draw_colored_polygon(PackedVector2Array([hi_a, tip_hi, hi_b]), WHITE)

	_draw_soft_dot(h, p, badge_r, ICING)
	h.draw_circle(p, badge_r - 1.1, CORAL, false, 2.2, true)
	h.emblem(p, star_r, RED, "star")


func _draw_safe_capsule(h, r: Rect2, col: Color) -> void:
	# 仅用于不透明实色窄胶囊（进度条等），避免窄区域 draw_colored_polygon 三角化失败
	if r.size.x <= 0.5 or r.size.y <= 0.5:
		return
	if r.size.x >= r.size.y:
		var rad: float = r.size.y * 0.5
		if r.size.x <= r.size.y + 0.5:
			h.draw_circle(r.get_center(), rad, col, true, -1.0, true)
			return
		var cy: float = r.position.y + rad
		h.draw_circle(Vector2(r.position.x + rad, cy), rad, col, true, -1.0, true)
		h.draw_circle(Vector2(r.end.x - rad, cy), rad, col, true, -1.0, true)
		h.draw_rect(Rect2(r.position.x + rad, r.position.y, r.size.x - r.size.y, r.size.y), col, true)
	else:
		var rad: float = r.size.x * 0.5
		if r.size.y <= r.size.x + 0.5:
			h.draw_circle(r.get_center(), rad, col, true, -1.0, true)
			return
		var cx: float = r.position.x + rad
		h.draw_circle(Vector2(cx, r.position.y + rad), rad, col, true, -1.0, true)
		h.draw_circle(Vector2(cx, r.end.y - rad), rad, col, true, -1.0, true)
		h.draw_rect(Rect2(r.position.x, r.position.y + rad, r.size.x, r.size.y - r.size.x), col, true)


func _draw_stroke_arrows(h, pts: PackedVector2Array, stroke_len: float, base_w: float, head_pt: Vector2, end_pt: Vector2, has_end: bool) -> void:
	# 克制高对比方向箭标：短笔画靠起笔尖角导引不塞中箭，中长笔画疏朗避让起终点
	var min_arrow_len: float = maxf(104.0, base_w * 3.8)
	if pts.size() < 2 or stroke_len < min_arrow_len:
		return
	var fracs: Array = []
	if stroke_len < 200.0:
		fracs = [0.55]
	elif stroke_len < 310.0:
		fracs = [0.40, 0.70]
	else:
		fracs = [0.28, 0.54, 0.78]

	var arrow_sz: float = clampf(base_w * 0.36, 6.8, 10.5)
	var arrow_w: float = clampf(base_w * 0.15, 3.0, 4.4)
	var min_head_d: float = maxf(46.0, base_w * 1.75)
	var min_end_d: float = maxf(34.0, base_w * 1.35)
	var min_pair_d: float = maxf(68.0, base_w * 2.40)
	var delta_f: float = clampf(10.0 / maxf(stroke_len, 1.0), 0.02, 0.08)
	var placed: Array = []

	for f_raw in fracs:
		var f: float = float(f_raw)
		var mid: Vector2 = _sample_polyline(pts, f)
		if mid.distance_to(head_pt) < min_head_d:
			continue
		if has_end and mid.distance_to(end_pt) < min_end_d:
			continue
		var too_close: bool = false
		for prev_raw in placed:
			var prev_pt: Vector2 = prev_raw
			if mid.distance_to(prev_pt) < min_pair_d:
				too_close = true
				break
		if too_close:
			continue
		var p0: Vector2 = _sample_polyline(pts, maxf(0.0, f - delta_f))
		var p1: Vector2 = _sample_polyline(pts, minf(1.0, f + delta_f))
		if p0.distance_to(p1) < 1.0:
			continue
		var dir: Vector2 = p0.direction_to(p1)
		var ortho: Vector2 = dir.orthogonal()
		var tip: Vector2 = mid + dir * (arrow_sz * 0.60)
		var wing_a: Vector2 = mid - dir * (arrow_sz * 0.62) + ortho * arrow_sz
		var wing_b: Vector2 = mid - dir * (arrow_sz * 0.62) - ortho * arrow_sz
		h.line([wing_a, tip, wing_b], Color(ARROW_OUTLINE.r, ARROW_OUTLINE.g, ARROW_OUTLINE.b, 0.78), arrow_w + 2.8)
		h.line([wing_a, tip, wing_b], WHITE, arrow_w)
		placed.append(mid)


func _draw_demo_stroke(h, pts: PackedVector2Array, demo_f: float, base_w: float, motion: bool) -> void:
	if pts.is_empty():
		return
	var cum: PackedFloat32Array = _build_cum_lengths(pts)
	_draw_demo_stroke_cached(h, pts, cum, demo_f, base_w, motion)


func _draw_demo_stroke_cached(h, pts: PackedVector2Array, cum: PackedFloat32Array, demo_f: float, base_w: float, motion: bool) -> void:
	if pts.is_empty():
		return
	var stroke_len: float = cum[cum.size() - 1] if (cum.size() == pts.size() and cum.size() > 0) else _path_length(pts)
	var demo_w: float = maxf(8.5, base_w * 0.80)
	var tip: Vector2 = _sample_polyline_cached(pts, cum, demo_f)

	# 示范离场后保留起笔锚点，短笔画亦能一眼看清“从哪里出发、滑向哪里”
	if pts.size() >= 2 and demo_f > 0.04:
		var origin_r: float = clampf(base_w * 0.28, 6.2, 9.4)
		_draw_soft_dot(h, pts[0], origin_r, Color(ICING.r, ICING.g, ICING.b, 0.90))
		h.draw_circle(pts[0], origin_r - 1.0, Color(CORAL.r, CORAL.g, CORAL.b, 0.78), false, 2.0, true)
		_draw_soft_dot(h, pts[0], origin_r * 0.42, RED)

	# 使用高区分度珊瑚红示范轨迹，避免与暖橘底轨融色
	if demo_f > 0.01 and pts.size() >= 2:
		var trail: PackedVector2Array = _slice_polyline_cached(pts, cum, demo_f)
		if trail.size() >= 2:
			_draw_gummy_stroke(h, trail, CORAL, demo_w)
		else:
			_draw_soft_dot(h, tip, demo_w * 0.48, CORAL)
	else:
		_draw_soft_dot(h, tip, demo_w * 0.48, CORAL)

	var demo_metrics: Vector2 = _trace_start_badge_metrics(base_w, stroke_len)
	var tip_r: float = demo_metrics.x
	var tip_badge_r: float = demo_metrics.x + demo_metrics.y

	# 到达终点靶环时在示范星外缘绽放一圈轻薄荷落位提示环，避免被星标遮挡
	if pts.size() >= 2 and demo_f >= 0.96:
		var end_pt: Vector2 = pts[pts.size() - 1]
		var arr_r: float = maxf(_trace_end_badge_radius(base_w, stroke_len) + 4.2, tip_badge_r + 3.6)
		h.draw_circle(end_pt, arr_r, Color(MINT.r, MINT.g, MINT.b, 0.78), false, 3.0, true)

	# 行进中附带前方朱红方向尖角（临近终点时自然收敛不越界），静帧截图亦能清晰辨认行笔方向
	var rem_demo_d: float = stroke_len * (1.0 - demo_f)
	if pts.size() >= 2 and demo_f < 0.96 and stroke_len >= 22.0 and rem_demo_d >= 6.0:
		var demo_dir: Vector2 = _trace_tangent_at_cached(pts, cum, stroke_len, demo_f)
		if demo_dir.length_squared() > 0.25:
			var dd: Vector2 = demo_dir.normalized()
			var dn: Vector2 = dd.orthogonal()
			var d_nose: float = minf(clampf(base_w * 0.34, 6.4, 9.4), maxf(4.2, rem_demo_d - 2.0))
			var c_span: float = tip_badge_r * 0.62
			var dt_out: Vector2 = tip + dd * (tip_badge_r + d_nose + 1.4)
			var do_a: Vector2 = tip + dd * (tip_badge_r * 0.48) + dn * c_span
			var do_b: Vector2 = tip + dd * (tip_badge_r * 0.48) - dn * c_span
			h.draw_colored_polygon(PackedVector2Array([do_a, dt_out, do_b]), ICING)
			var r_span: float = tip_badge_r * 0.48
			var dt_red: Vector2 = tip + dd * (tip_badge_r + d_nose - 0.5)
			var dr_a: Vector2 = tip + dd * (tip_badge_r * 0.56) + dn * r_span
			var dr_b: Vector2 = tip + dd * (tip_badge_r * 0.56) - dn * r_span
			h.draw_colored_polygon(PackedVector2Array([dr_a, dt_red, dr_b]), RED)

	_draw_soft_dot(h, tip, tip_badge_r, ICING)
	h.draw_circle(tip, tip_badge_r - 1.1, CORAL, false, 2.0, true)
	h.emblem(tip, tip_r, RED, "star")
	if motion:
		h.sparkle(tip + Vector2(12.0, -12.0), 7.5, CREAM)


func _draw_flow_runner(h, pts: PackedVector2Array, stroke_len: float, flow_f: float, base_w: float) -> void:
	if pts.size() < 2 or stroke_len < 42.0:
		return
	var cum: PackedFloat32Array = _build_cum_lengths(pts)
	_draw_flow_runner_cached(h, pts, cum, stroke_len, flow_f, base_w)


func _draw_flow_runner_cached(h, pts: PackedVector2Array, cum: PackedFloat32Array, stroke_len: float, flow_f: float, base_w: float) -> void:
	# 高动态专用暖白柔和行进光滴（覆盖短笔画，自动避让起笔红星环与终点靶环，零逐帧分配）
	if pts.size() < 2 or stroke_len < 42.0:
		return
	var start_r: float = _trace_start_badge_radius(base_w, stroke_len)
	var end_r: float = _trace_end_badge_radius(base_w, stroke_len)
	var start_clear: float = start_r + (5.0 if stroke_len < 86.0 else maxf(14.0, base_w * 0.65))
	var end_clear: float = end_r + (3.0 if stroke_len < 86.0 else maxf(10.0, base_w * 0.45))
	var f_lo: float = clampf(start_clear / maxf(stroke_len, 1.0), 0.12, 0.46)
	var f_hi: float = clampf(1.0 - end_clear / maxf(stroke_len, 1.0), 0.56, 0.92)
	if f_hi - f_lo < 0.12:
		return
	var f_pos: float = lerpf(f_lo, f_hi, flow_f)
	var edge_fade: float = sin(clampf(flow_f, 0.0, 1.0) * PI)
	if edge_fade <= 0.04:
		return
	var r_main: float = clampf(base_w * 0.21, 3.6, 6.8)
	if stroke_len < 68.0:
		r_main = minf(r_main, 4.6)
	for k in range(2, 0, -1):
		var tf: float = f_pos - float(k) * 0.05
		if tf < f_lo:
			continue
		var tp: Vector2 = _sample_polyline_cached(pts, cum, tf)
		var alpha: float = (0.44 - float(k) * 0.14) * edge_fade
		_draw_soft_dot(h, tp, r_main * (1.0 - float(k) * 0.20), Color(1.0, 0.99, 0.92, alpha))
	var head: Vector2 = _sample_polyline_cached(pts, cum, f_pos)
	_draw_soft_dot(h, head, r_main + 1.2, Color(1.0, 0.98, 0.88, 0.78 * edge_fade))
	_draw_soft_dot(h, head, r_main * 0.60, Color(1.0, 0.82, 0.34, 0.86 * edge_fade))


# ==============================================================================
# trace 缓存管理、弧长采样、柔边圆帽纹理与抗锯齿 2D 网格合批器
# ==============================================================================

## 轻量 2D 抗锯齿三角网格构建器：把整层多笔画折线、圆帽、圆环与高光带合批为单个 ArrayMesh。
class _MeshBuf:
	const AA_HALF: float = 0.45
	const UV_CENTER: Vector2 = Vector2(0.5, 0.5)

	var verts: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()

	func add_v(p: Vector2, c: Color) -> int:
		var idx: int = verts.size()
		verts.append(p)
		cols.append(c)
		uvs.append(UV_CENTER)
		return idx

	func add_tri(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func add_quad(a: int, b: int, c: int, d: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)
		indices.append(a)
		indices.append(c)
		indices.append(d)

	func _disk_segs(r: float) -> int:
		return clampi(int(ceilf(r * 1.5)), 14, 28)

	func add_disk_fringe(c: Vector2, r: float, col: Color, segs: int) -> void:
		if r <= 0.05 or col.a <= 0.002:
			return
		var r_in: float = maxf(0.0, r - AA_HALF)
		var r_out: float = r + AA_HALF
		var col_out: Color = Color(col.r, col.g, col.b, 0.0)
		if r_in <= 0.01:
			var center_idx: int = add_v(c, col)
			for i in range(segs):
				var ang: float = TAU * float(i) / float(segs)
				add_v(Vector2(c.x + cos(ang) * r_out, c.y + sin(ang) * r_out), col_out)
			for i in range(segs):
				var ni: int = (i + 1) % segs
				add_tri(center_idx, center_idx + 1 + i, center_idx + 1 + ni)
			return
		var base: int = verts.size()
		for i in range(segs):
			var ang: float = TAU * float(i) / float(segs)
			var dx: float = cos(ang)
			var dy: float = sin(ang)
			add_v(Vector2(c.x + dx * r_in, c.y + dy * r_in), col)
			add_v(Vector2(c.x + dx * r_out, c.y + dy * r_out), col_out)
		for i in range(segs):
			var ni: int = (i + 1) % segs
			var i0: int = base + i * 2
			var i1: int = base + ni * 2
			add_quad(i0, i0 + 1, i1 + 1, i1)

	func add_disk_core(c: Vector2, r: float, col: Color, segs: int) -> void:
		var r_in: float = r - AA_HALF
		if r_in <= 0.01 or col.a <= 0.002:
			return
		var center_idx: int = add_v(c, col)
		for i in range(segs):
			var ang: float = TAU * float(i) / float(segs)
			add_v(Vector2(c.x + cos(ang) * r_in, c.y + sin(ang) * r_in), col)
		for i in range(segs):
			var ni: int = (i + 1) % segs
			add_tri(center_idx, center_idx + 1 + i, center_idx + 1 + ni)

	func add_disk(c: Vector2, r: float, col: Color) -> void:
		if r <= 0.05 or col.a <= 0.002:
			return
		var segs: int = _disk_segs(r)
		add_disk_fringe(c, r, col, segs)
		add_disk_core(c, r, col, segs)

	func add_ring(c: Vector2, radius: float, width: float, col: Color) -> void:
		if radius <= 0.05 or width <= 0.05 or col.a <= 0.002:
			return
		var hw: float = width * 0.5
		var core_hw: float = maxf(0.0, hw - AA_HALF)
		var ri_out: float = maxf(0.0, radius - hw - AA_HALF)
		var ri_in: float = maxf(0.0, radius - core_hw)
		var ro_in: float = radius + core_hw
		var ro_out: float = radius + hw + AA_HALF
		var col_out: Color = Color(col.r, col.g, col.b, 0.0)
		var segs: int = _disk_segs(ro_out)
		var base: int = verts.size()
		for i in range(segs):
			var ang: float = TAU * float(i) / float(segs)
			var dx: float = cos(ang)
			var dy: float = sin(ang)
			add_v(Vector2(c.x + dx * ri_out, c.y + dy * ri_out), col_out)
			add_v(Vector2(c.x + dx * ri_in, c.y + dy * ri_in), col)
			add_v(Vector2(c.x + dx * ro_in, c.y + dy * ro_in), col)
			add_v(Vector2(c.x + dx * ro_out, c.y + dy * ro_out), col_out)
		for i in range(segs):
			var ni: int = (i + 1) % segs
			var a: int = base + i * 4
			var b: int = base + ni * 4
			add_quad(a, a + 1, b + 1, b)
			add_quad(a + 1, a + 2, b + 2, b + 1)
			add_quad(a + 2, a + 3, b + 3, b + 2)

	func add_seg_fringe(a: Vector2, b: Vector2, r: float, col: Color) -> void:
		var d: Vector2 = b - a
		var len_sq: float = d.length_squared()
		if len_sq <= 0.0001:
			return
		var inv_l: float = 1.0 / sqrt(len_sq)
		var nrm: Vector2 = Vector2(-d.y * inv_l, d.x * inv_l)
		var r_in: float = maxf(0.0, r - AA_HALF)
		var r_out: float = r + AA_HALF
		var col_out: Color = Color(col.r, col.g, col.b, 0.0)
		var l0: int = add_v(a + nrm * r_in, col)
		var l1: int = add_v(a + nrm * r_out, col_out)
		var l2: int = add_v(b + nrm * r_in, col)
		var l3: int = add_v(b + nrm * r_out, col_out)
		add_quad(l0, l1, l3, l2)
		var r0: int = add_v(a - nrm * r_in, col)
		var r1: int = add_v(a - nrm * r_out, col_out)
		var r2: int = add_v(b - nrm * r_in, col)
		var r3: int = add_v(b - nrm * r_out, col_out)
		add_quad(r0, r2, r3, r1)

	func add_seg_core(a: Vector2, b: Vector2, r: float, col: Color) -> void:
		var r_in: float = r - AA_HALF
		if r_in <= 0.01:
			return
		var d: Vector2 = b - a
		var len_sq: float = d.length_squared()
		if len_sq <= 0.0001:
			return
		var inv_l: float = 1.0 / sqrt(len_sq)
		var nrm: Vector2 = Vector2(-d.y * inv_l, d.x * inv_l)
		var v0: int = add_v(a + nrm * r_in, col)
		var v1: int = add_v(a - nrm * r_in, col)
		var v2: int = add_v(b + nrm * r_in, col)
		var v3: int = add_v(b - nrm * r_in, col)
		add_quad(v0, v1, v3, v2)

	func _add_stroke_pass(pts: PackedVector2Array, s_len: float, col: Color, width: float, segs: int, is_core: bool) -> void:
		var count: int = pts.size()
		if count == 0:
			return
		if count == 1 or s_len < 0.5:
			var dot_r: float = width * 0.49
			if is_core:
				add_disk_core(pts[0], dot_r, col, segs)
			else:
				add_disk_fringe(pts[0], dot_r, col, segs)
			return
		var r: float = width * 0.5
		for j in range(count - 1):
			if is_core:
				add_seg_core(pts[j], pts[j + 1], r, col)
			else:
				add_seg_fringe(pts[j], pts[j + 1], r, col)
		if is_core:
			add_disk_core(pts[0], r, col, segs)
			add_disk_core(pts[count - 1], r, col, segs)
		else:
			add_disk_fringe(pts[0], r, col, segs)
			add_disk_fringe(pts[count - 1], r, col, segs)
		for j in range(1, count - 1):
			var v0: Vector2 = pts[j] - pts[j - 1]
			var v1: Vector2 = pts[j + 1] - pts[j]
			var d0: float = v0.length_squared()
			var d1: float = v1.length_squared()
			if d0 <= 0.0001 or d1 <= 0.0001:
				continue
			# 高分屏上小角度的外弯也会露出底色，只略过几乎同向共线的接点。
			if v0.dot(v1) < 0.0 or absf(v0.cross(v1)) > 0.00001 * sqrt(d0 * d1):
				if is_core:
					add_disk_core(pts[j], r, col, segs)
				else:
					add_disk_fringe(pts[j], r, col, segs)

	func add_opaque_strokes_layer(strokes: Array[PackedVector2Array], lengths: PackedFloat32Array, col: Color, width: float) -> void:
		# 先统绘整层 AA 羽化外裙，再统绘整层实心内芯，确保所有交叉与折角零接缝零暗斑
		if width <= 0.05 or col.a <= 0.002:
			return
		var segs: int = _disk_segs(width * 0.5)
		var count: int = mini(strokes.size(), lengths.size())
		for i in range(count):
			_add_stroke_pass(strokes[i], lengths[i], col, width, segs, false)
		for i in range(count):
			_add_stroke_pass(strokes[i], lengths[i], col, width, segs, true)

	func add_opaque_single_stroke(pts: PackedVector2Array, s_len: float, col: Color, width: float) -> void:
		if pts.is_empty() or width <= 0.05 or col.a <= 0.002:
			return
		var segs: int = _disk_segs(width * 0.5)
		_add_stroke_pass(pts, s_len, col, width, segs, false)
		_add_stroke_pass(pts, s_len, col, width, segs, true)

	func add_ribbon_segment(a: Vector2, b: Vector2, col: Color, width: float) -> void:
		if width <= 0.05 or col.a <= 0.002:
			return
		var d: Vector2 = b - a
		var d_len: float = d.length()
		if d_len <= 0.001:
			return
		var nrm: Vector2 = Vector2(-d.y / d_len, d.x / d_len)
		var r: float = width * 0.5
		var r_in: float = maxf(0.0, r - AA_HALF)
		var r_out: float = r + AA_HALF
		var col_out: Color = Color(col.r, col.g, col.b, 0.0)
		var p0: int = _emit_ribbon_cross(a, nrm, 1.0, r_in, r_out, col, col_out)
		var p1: int = _emit_ribbon_cross(b, nrm, 1.0, r_in, r_out, col, col_out)
		_link_ribbon_cross(p0, p1)

	func _emit_ribbon_cross(pt: Vector2, m_dir: Vector2, m_scale: float, r_in: float, r_out: float, col: Color, col_out: Color) -> int:
		var base: int = add_v(pt + m_dir * (r_out * m_scale), col_out)
		add_v(pt + m_dir * (r_in * m_scale), col)
		add_v(pt - m_dir * (r_in * m_scale), col)
		add_v(pt - m_dir * (r_out * m_scale), col_out)
		return base

	func _link_ribbon_cross(a: int, b: int) -> void:
		add_quad(a, a + 1, b + 1, b)
		add_quad(a + 1, a + 2, b + 2, b + 1)
		add_quad(a + 2, a + 3, b + 3, b + 2)

	func add_ribbon_polyline(pts: PackedVector2Array, col: Color, width: float, closed: bool = false) -> void:
		# 连续无自交抗锯齿条带：专为半透明高光中脊与圆角格框设计，绝不产生拐角重叠亮斑
		if width <= 0.05 or col.a <= 0.002:
			return
		var clean: PackedVector2Array = PackedVector2Array()
		for i in range(pts.size()):
			var pt: Vector2 = pts[i]
			if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(pt) > 0.04:
				clean.append(pt)
		if closed and clean.size() >= 2 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.04:
			clean.remove_at(clean.size() - 1)
		var n: int = clean.size()
		if n < 2 or (closed and n < 3):
			return
		if n == 2 and not closed:
			add_ribbon_segment(clean[0], clean[1], col, width)
			return

		var r: float = width * 0.5
		var r_in: float = maxf(0.0, r - AA_HALF)
		var r_out: float = r + AA_HALF
		var col_out: Color = Color(col.r, col.g, col.b, 0.0)
		var edge_count: int = n if closed else (n - 1)
		var dirs: PackedVector2Array = PackedVector2Array()
		var norms: PackedVector2Array = PackedVector2Array()
		var seg_lens: PackedFloat32Array = PackedFloat32Array()
		dirs.resize(edge_count)
		norms.resize(edge_count)
		seg_lens.resize(edge_count)
		for i in range(edge_count):
			var pa: Vector2 = clean[i]
			var pb: Vector2 = clean[(i + 1) % n]
			var d: Vector2 = pb - pa
			var dl: float = d.length()
			seg_lens[i] = dl
			if dl > 0.0001:
				var dir: Vector2 = d / dl
				dirs[i] = dir
				norms[i] = Vector2(-dir.y, dir.x)
			else:
				dirs[i] = Vector2.RIGHT
				norms[i] = Vector2.DOWN

		var has_prev: bool = false
		var prev_base: int = -1
		var first_base: int = -1
		var loop_closed_ok: bool = closed

		for i in range(n):
			var pt: Vector2 = clean[i]
			var has_e0: bool = closed or i > 0
			var has_e1: bool = closed or i < n - 1
			if has_e0 and has_e1:
				var e0: int = (i - 1 + edge_count) % edge_count
				var e1: int = i % edge_count
				var dot_v: float = dirs[e0].dot(dirs[e1])
				if dot_v < -0.25:
					if has_prev:
						var end_base: int = _emit_ribbon_cross(pt, norms[e0], 1.0, r_in, r_out, col, col_out)
						_link_ribbon_cross(prev_base, end_base)
					if i == 0 and closed:
						loop_closed_ok = false
					prev_base = _emit_ribbon_cross(pt, norms[e1], 1.0, r_in, r_out, col, col_out)
					has_prev = true
					if first_base < 0:
						first_base = prev_base
					continue
				var bis: Vector2 = norms[e0] + norms[e1]
				var m_dir: Vector2 = norms[e1]
				var m_scale: float = 1.0
				if bis.length_squared() > 0.0001:
					m_dir = bis.normalized()
					var cos_h: float = maxf(0.55, m_dir.dot(norms[e0]))
					m_scale = minf(1.0 / cos_h, 1.8)
					var min_l: float = minf(seg_lens[e0], seg_lens[e1])
					var proj: float = r_out * sqrt(maxf(0.0, m_scale * m_scale - 1.0))
					if proj > min_l * 0.45 and r_out > 0.001:
						var max_tan: float = (min_l * 0.45) / r_out
						m_scale = minf(m_scale, sqrt(1.0 + max_tan * max_tan))
				var cur_base: int = _emit_ribbon_cross(pt, m_dir, m_scale, r_in, r_out, col, col_out)
				if has_prev:
					_link_ribbon_cross(prev_base, cur_base)
				if first_base < 0:
					first_base = cur_base
				prev_base = cur_base
				has_prev = true
			elif has_e1:
				var cur_base: int = _emit_ribbon_cross(pt, norms[0], 1.0, r_in, r_out, col, col_out)
				first_base = cur_base
				prev_base = cur_base
				has_prev = true
			elif has_e0:
				var cur_base: int = _emit_ribbon_cross(pt, norms[edge_count - 1], 1.0, r_in, r_out, col, col_out)
				if has_prev:
					_link_ribbon_cross(prev_base, cur_base)
				prev_base = cur_base
				has_prev = true

		if closed and has_prev:
			if loop_closed_ok and first_base >= 0:
				_link_ribbon_cross(prev_base, first_base)
			else:
				var close_base: int = _emit_ribbon_cross(clean[0], norms[edge_count - 1], 1.0, r_in, r_out, col, col_out)
				_link_ribbon_cross(prev_base, close_base)

	func build() -> ArrayMesh:
		if verts.size() < 3 or indices.size() < 3:
			return null
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


func _clear_trace_cache() -> void:
	_trace_cache_active = false
	_trace_cache_char = ""
	_trace_cache_index = -1
	_trace_cache_base_w = -1.0
	_trace_raw_paths.clear()
	_trace_smooth_paths.clear()
	_trace_lengths = PackedFloat32Array()
	_trace_cum_lens.clear()
	_trace_mesh_stroke = -999
	_trace_mesh_fill = Color.TRANSPARENT
	_trace_mesh_groove = Color.TRANSPARENT
	_trace_future_mesh = null
	_trace_done_mesh = null
	_trace_cur_track_mesh = null
	_trace_cur_full_mesh = null
	_trace_cur_end_mesh = null
	_trace_cur_arrows.clear()


func _ensure_trace_board_mesh() -> void:
	if _trace_board_mesh != null:
		return
	_ensure_trace_grid()
	var mb: _MeshBuf = _MeshBuf.new()
	# 四角对称木糖铆钉
	var pin_xs: Array[float] = [400.0, 880.0]
	var pin_ys: Array[float] = [150.0, 506.0]
	for px_v in pin_xs:
		for py_v in pin_ys:
			var pp: Vector2 = Vector2(px_v, py_v)
			mb.add_disk(pp + Vector2(0.0, 1.8), 6.0, WARM_BEIGE)
			mb.add_disk(pp, 5.5, WOOD_LIGHT)
			mb.add_ring(pp, 5.5, 1.5, CARAMEL)
			mb.add_disk(pp + Vector2(-1.6, -1.8), 1.8, GLOSS_DOT)
	# 居中规范米字格圆角外框 + 对角虚线 + 十字轴虚线
	var grid_r: Rect2 = Rect2(436.0, 124.0, 408.0, 408.0)
	var grid_pts: PackedVector2Array = _round_rect_points(grid_r, 16.0)
	if grid_pts.size() >= 3:
		mb.add_ribbon_polyline(grid_pts, GRID_EDGE, 2.8, true)
	var diag_n: int = _grid_diagonals.size()
	var di: int = 0
	while di + 1 < diag_n:
		mb.add_ribbon_segment(_grid_diagonals[di], _grid_diagonals[di + 1], GRID_DIAG, 1.8)
		di += 2
	var axis_n: int = _grid_axes.size()
	var ai: int = 0
	while ai + 1 < axis_n:
		mb.add_ribbon_segment(_grid_axes[ai], _grid_axes[ai + 1], GRID_AXIS, 2.4)
		ai += 2
	_trace_board_mesh = mb.build()


func _ensure_trace_stroke_cache(ch: String, index: int, paths: Array, base_w: float) -> void:
	var total: int = paths.size()
	var valid: bool = (
		_trace_cache_active
		and _trace_cache_char == ch
		and _trace_cache_index == index
		and absf(_trace_cache_base_w - base_w) <= 0.001
		and _trace_raw_paths.size() == total
	)
	if valid:
		for i in range(total):
			var raw_pts: PackedVector2Array = paths[i]
			if raw_pts != _trace_raw_paths[i]:
				valid = false
				break
	if valid:
		return

	# 切字、路径坐标变更或笔宽变化时重建单字平滑与弧长缓存，并令阶段网格失效
	_trace_cache_active = true
	_trace_cache_char = ch
	_trace_cache_index = index
	_trace_cache_base_w = base_w
	_trace_raw_paths.clear()
	_trace_smooth_paths.clear()
	_trace_cum_lens.clear()
	_trace_lengths = PackedFloat32Array()
	_trace_lengths.resize(total)

	for i in range(total):
		var raw_pts: PackedVector2Array = paths[i]
		_trace_raw_paths.append(raw_pts.duplicate())
		var sm: PackedVector2Array = _smooth_trace_points(raw_pts, base_w)
		var cum: PackedFloat32Array = _build_cum_lengths(sm)
		var total_len: float = cum[cum.size() - 1] if cum.size() > 0 else 0.0
		_trace_smooth_paths.append(sm)
		_trace_cum_lens.append(cum)
		_trace_lengths[i] = total_len

	_trace_mesh_stroke = -999
	_trace_future_mesh = null
	_trace_done_mesh = null
	_trace_cur_track_mesh = null
	_trace_cur_full_mesh = null
	_trace_cur_end_mesh = null
	_trace_cur_arrows.clear()


func _ensure_trace_meshes(cur_stroke: int, base_w: float, future_fill: Color, future_groove: Color) -> void:
	if (
		_trace_mesh_stroke == cur_stroke
		and _trace_mesh_fill == future_fill
		and _trace_mesh_groove == future_groove
	):
		return

	_trace_mesh_stroke = cur_stroke
	_trace_mesh_fill = future_fill
	_trace_mesh_groove = future_groove
	_trace_future_mesh = null
	_trace_done_mesh = null
	_trace_cur_track_mesh = null
	_trace_cur_full_mesh = null
	_trace_cur_end_mesh = null
	_trace_cur_arrows.clear()

	var total_strokes: int = _trace_smooth_paths.size()
	if total_strokes == 0:
		return

	# 1. 未来笔画整字合并网格：先全部凹槽层 -> 再全部笔芯层 -> 最后全部半透明柔和中脊
	var future_strokes: Array[PackedVector2Array] = []
	var future_lens: PackedFloat32Array = PackedFloat32Array()
	for i in range(total_strokes):
		if i > cur_stroke:
			var pts_f: PackedVector2Array = _trace_smooth_paths[i]
			if pts_f.size() > 0:
				future_strokes.append(pts_f)
				future_lens.append(_trace_lengths[i])
	if not future_strokes.is_empty():
		var f_mb: _MeshBuf = _MeshBuf.new()
		# 仅在渲染层微增复杂多笔画凹槽外沿（不改 trace_safe_rect），提升字模立体辨识度且不粘连
		var groove_w: float = base_w + maxf(_trace_groove_pad(base_w, total_strokes), 2.2)
		f_mb.add_opaque_strokes_layer(future_strokes, future_lens, future_groove, groove_w)
		f_mb.add_opaque_strokes_layer(future_strokes, future_lens, future_fill, base_w)
		var ridge_w: float = clampf(base_w * 0.19, 1.8, 4.4)
		var ridge_col: Color = Color(1.0, 0.99, 0.95, 0.15 if total_strokes >= 16 else 0.21)
		for fi in range(future_strokes.size()):
			var f_pts: PackedVector2Array = future_strokes[fi]
			if f_pts.size() >= 2 and future_lens[fi] >= 24.0:
				f_mb.add_ribbon_polyline(f_pts, ridge_col, ridge_w, false)
		_trace_future_mesh = f_mb.build()

	# 2. 已完成笔画合并网格：严格按笔顺逐笔叠画软糖描边 + 薄荷主笔 + 连续奶白高光
	if cur_stroke > 0:
		var d_mb: _MeshBuf = _MeshBuf.new()
		var edge_pad: float = clampf(base_w * 0.12, 1.6, 2.6)
		var edge_col: Color = MINT.darkened(0.18)
		var hi_w: float = clampf(base_w * 0.22, 2.0, 5.8)
		var hi_col: Color = Color(1.0, 0.99, 0.95, 0.38)
		var done_limit: int = mini(cur_stroke, total_strokes)
		for i in range(done_limit):
			var d_pts: PackedVector2Array = _trace_smooth_paths[i]
			var d_len: float = _trace_lengths[i]
			if d_pts.size() == 0:
				continue
			if d_pts.size() == 1 or d_len < 0.5:
				d_mb.add_disk(d_pts[0], base_w * 0.50, MINT)
				continue
			d_mb.add_opaque_single_stroke(d_pts, d_len, edge_col, base_w + edge_pad)
			d_mb.add_opaque_single_stroke(d_pts, d_len, MINT, base_w)
			d_mb.add_ribbon_polyline(d_pts, hi_col, hi_w, false)
		_trace_done_mesh = d_mb.build()

	# 3. 当前待描笔画静态网格（分离纯底轨版 + 未落笔全合批版 + 终点对勾小网格 + 候选箭标）
	if cur_stroke >= 0 and cur_stroke < total_strokes:
		var s_cur: PackedVector2Array = _trace_smooth_paths[cur_stroke]
		var cur_cum: PackedFloat32Array = _trace_cum_lens[cur_stroke]
		var stroke_len: float = _trace_lengths[cur_stroke]
		if s_cur.size() > 0:
			var is_short: bool = stroke_len < 68.0
			var halo_pad: float = 7.5 if total_strokes >= 16 else (11.0 if total_strokes >= 12 else 16.0)
			var halo_w: float = minf(base_w + halo_pad, maxf(base_w + 6.5, stroke_len * 0.95 + base_w * 0.50)) if is_short else (base_w + halo_pad)

			var track_mb: _MeshBuf = _MeshBuf.new()
			track_mb.add_opaque_single_stroke(s_cur, stroke_len, PEACH_HALO, halo_w)
			track_mb.add_opaque_single_stroke(s_cur, stroke_len, PEACH_TRACK, base_w)
			_trace_cur_track_mesh = track_mb.build()

			if s_cur.size() >= 2:
				var end_pt: Vector2 = s_cur[s_cur.size() - 1]
				var target_r: float = _trace_end_badge_radius(base_w, stroke_len)
				if stroke_len >= 38.0:
					var end_mb: _MeshBuf = _MeshBuf.new()
					_append_end_badge_mesh(end_mb, end_pt, target_r)
					_trace_cur_end_mesh = end_mb.build()

				_trace_cur_arrows = _build_cur_arrow_candidates(s_cur, cur_cum, stroke_len, base_w)

				# 未落笔静态全合批版：底槽 + 蜜桃主轨 + 虚线中轴 + 终点中空靶环 + 方向箭标 = 1 个 draw call
				var full_mb: _MeshBuf = _MeshBuf.new()
				full_mb.add_opaque_single_stroke(s_cur, stroke_len, PEACH_HALO, halo_w)
				full_mb.add_opaque_single_stroke(s_cur, stroke_len, PEACH_TRACK, base_w)
				if stroke_len >= 72.0:
					var dash_segs: PackedVector2Array = _collect_track_dash_segments(s_cur, cur_cum, stroke_len, 0.0, base_w)
					var dash_col: Color = Color(1.0, 0.98, 0.92, 0.56)
					var dn: int = dash_segs.size()
					var di: int = 0
					while di + 1 < dn:
						full_mb.add_ribbon_segment(dash_segs[di], dash_segs[di + 1], dash_col, 2.2)
						di += 2
				var head_pt0: Vector2 = s_cur[0]
				var show_end0: bool = _trace_should_show_end(s_cur, head_pt0, end_pt, stroke_len, base_w)
				if show_end0:
					_append_end_badge_mesh(full_mb, end_pt, target_r)
				elif head_pt0.distance_to(end_pt) >= 20.0:
					full_mb.add_disk(end_pt, 5.2, PAPER)
					full_mb.add_ring(end_pt, 5.2, 2.0, MINT)
					full_mb.add_disk(end_pt, 1.7, MINT)
				_append_arrows_mesh(full_mb, _trace_cur_arrows, base_w, head_pt0, end_pt, show_end0, stroke_len)
				_trace_cur_full_mesh = full_mb.build()


func _append_end_badge_mesh(mb: _MeshBuf, end_pt: Vector2, target_r: float) -> void:
	# 终点中空薄荷靶环（去绿勾，避免未写完便产生“已完成”误导，与原篇描写靶心统一）
	var ring_w: float = clampf(target_r * 0.27, 2.2, 3.0)
	var dot_r: float = clampf(target_r * 0.30, 2.2, 3.5)
	mb.add_disk(end_pt + Vector2(0.0, 1.4), target_r + 1.0, Color(0.43, 0.23, 0.17, 0.20))
	mb.add_disk(end_pt, target_r, PAPER)
	mb.add_ring(end_pt, target_r, ring_w, MINT)
	mb.add_disk(end_pt, dot_r, MINT)


func _build_cur_arrow_candidates(pts: PackedVector2Array, cum: PackedFloat32Array, stroke_len: float, base_w: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if pts.size() < 2 or stroke_len < 50.0:
		return out
	var fracs: PackedFloat32Array
	if stroke_len < 110.0:
		# 短笔画将唯一中段方向箭居中摆放在起笔红星与终点靶环之间的净空中点
		var start_r: float = _trace_start_badge_radius(base_w, stroke_len)
		var end_r: float = _trace_end_badge_radius(base_w, stroke_len)
		var gap_mid: float = ((start_r + 5.0) + (stroke_len - end_r - 2.0)) * 0.5 / stroke_len
		fracs = PackedFloat32Array([clampf(gap_mid, 0.52, 0.62)])
	elif stroke_len < 200.0:
		fracs = PackedFloat32Array([0.54])
	elif stroke_len < 310.0:
		fracs = PackedFloat32Array([0.38, 0.70])
	else:
		fracs = PackedFloat32Array([0.28, 0.54, 0.78])
	var arrow_sz: float = clampf(base_w * 0.36, 7.2, 10.6)
	if stroke_len < 96.0:
		var short_t: float = clampf((stroke_len - 50.0) / 46.0, 0.0, 1.0)
		arrow_sz = lerpf(5.8, clampf(base_w * 0.36, 7.2, 10.2), short_t)
	var delta_f: float = clampf(10.0 / maxf(stroke_len, 1.0), 0.02, 0.08)
	for f in fracs:
		var mid: Vector2 = _sample_polyline_cached(pts, cum, f)
		var p0: Vector2 = _sample_polyline_cached(pts, cum, maxf(0.0, f - delta_f))
		var p1: Vector2 = _sample_polyline_cached(pts, cum, minf(1.0, f + delta_f))
		if p0.distance_to(p1) < 1.0:
			continue
		var dir: Vector2 = p0.direction_to(p1)
		var ortho: Vector2 = dir.orthogonal()
		var tip: Vector2 = mid + dir * (arrow_sz * 0.60)
		var wing_a: Vector2 = mid - dir * (arrow_sz * 0.62) + ortho * arrow_sz
		var wing_b: Vector2 = mid - dir * (arrow_sz * 0.62) - ortho * arrow_sz
		var chev_pts: PackedVector2Array = PackedVector2Array([wing_a, tip, wing_b])
		out.append({
			"mid": mid,
			"pts": chev_pts,
			"len": _path_length(chev_pts)
		})
	return out


func _append_arrows_mesh(mb: _MeshBuf, candidates: Array[Dictionary], base_w: float, head_pt: Vector2, end_pt: Vector2, has_end: bool, stroke_len: float = 120.0) -> void:
	if candidates.is_empty():
		return
	var arrow_w: float = clampf(base_w * 0.16, 3.2, 4.5)
	if stroke_len < 96.0:
		var short_t: float = clampf((stroke_len - 50.0) / 46.0, 0.0, 1.0)
		arrow_w = lerpf(2.8, clampf(base_w * 0.16, 3.2, 4.2), short_t)
	var clearances: Vector2 = _trace_arrow_clearances(base_w, stroke_len)
	var min_head_d: float = clearances.x
	var min_end_d: float = clearances.y
	var min_pair_d: float = maxf(68.0, base_w * 2.40)
	var outline_c: Color = Color(ARROW_OUTLINE.r, ARROW_OUTLINE.g, ARROW_OUTLINE.b, 0.84)
	var placed: Array[Vector2] = []
	for item in candidates:
		var mid: Vector2 = item["mid"]
		if mid.distance_to(head_pt) < min_head_d:
			continue
		if has_end and mid.distance_to(end_pt) < min_end_d:
			continue
		var too_close: bool = false
		for prev_pt in placed:
			if mid.distance_to(prev_pt) < min_pair_d:
				too_close = true
				break
		if too_close:
			continue
		var chev_pts: PackedVector2Array = item["pts"]
		var chev_len: float = float(item["len"])
		mb.add_opaque_single_stroke(chev_pts, chev_len, outline_c, arrow_w + 2.8)
		mb.add_opaque_single_stroke(chev_pts, chev_len, WHITE, arrow_w)
		placed.append(mid)


func _draw_stroke_arrows_cached(h, candidates: Array[Dictionary], base_w: float, head_pt: Vector2, end_pt: Vector2, has_end: bool, stroke_len: float = 120.0) -> void:
	if candidates.is_empty():
		return
	var arrow_w: float = clampf(base_w * 0.16, 3.2, 4.5)
	if stroke_len < 96.0:
		var short_t: float = clampf((stroke_len - 50.0) / 46.0, 0.0, 1.0)
		arrow_w = lerpf(2.8, clampf(base_w * 0.16, 3.2, 4.2), short_t)
	var clearances: Vector2 = _trace_arrow_clearances(base_w, stroke_len)
	var min_head_d: float = clearances.x
	var min_end_d: float = clearances.y
	var min_pair_d: float = maxf(68.0, base_w * 2.40)
	var outline_c: Color = Color(ARROW_OUTLINE.r, ARROW_OUTLINE.g, ARROW_OUTLINE.b, 0.84)
	var placed: Array[Vector2] = []
	for item in candidates:
		var mid: Vector2 = item["mid"]
		if mid.distance_to(head_pt) < min_head_d:
			continue
		if has_end and mid.distance_to(end_pt) < min_end_d:
			continue
		var too_close: bool = false
		for prev_pt in placed:
			if mid.distance_to(prev_pt) < min_pair_d:
				too_close = true
				break
		if too_close:
			continue
		var chev_pts: PackedVector2Array = item["pts"]
		_draw_stroke_path(h, chev_pts, outline_c, arrow_w + 2.8)
		_draw_stroke_path(h, chev_pts, WHITE, arrow_w)
		placed.append(mid)


func _collect_track_dash_segments(pts: PackedVector2Array, cum: PackedFloat32Array, stroke_len: float, prog_f: float, base_w: float) -> PackedVector2Array:
	var segs: PackedVector2Array = PackedVector2Array()
	if stroke_len < 72.0:
		return segs
	var start_r: float = _trace_start_badge_radius(base_w, stroke_len)
	var end_r: float = _trace_end_badge_radius(base_w, stroke_len)
	var start_clear: float = start_r + (11.0 if stroke_len < 96.0 else maxf(14.0, base_w * 0.65))
	var end_clear: float = end_r + (6.0 if stroke_len < 96.0 else maxf(10.0, base_w * 0.45))
	var start_f: float = clampf(prog_f + start_clear / maxf(stroke_len, 1.0), 0.10, 0.85)
	var end_f: float = clampf(1.0 - end_clear / maxf(stroke_len, 1.0), 0.16, 0.93)
	if end_f - start_f < 0.14:
		return segs
	var steps: int = clampi(int(stroke_len / 18.0), 3, 22)
	for k in range(steps):
		if k % 2 == 1:
			continue
		var fa: float = lerpf(start_f, end_f, float(k) / float(steps))
		var fb: float = lerpf(start_f, end_f, float(k + 1) / float(steps))
		var pa: Vector2 = _sample_polyline_cached(pts, cum, fa)
		var pb: Vector2 = _sample_polyline_cached(pts, cum, fb)
		if pa.distance_squared_to(pb) > 1.0:
			segs.append(pa)
			segs.append(pb)
	return segs


func _draw_track_guide_dashes_cached(h, pts: PackedVector2Array, cum: PackedFloat32Array, stroke_len: float, prog_f: float, base_w: float) -> void:
	var segs: PackedVector2Array = _collect_track_dash_segments(pts, cum, stroke_len, prog_f, base_w)
	if segs.size() >= 2:
		h.draw_multiline(segs, Color(1.0, 0.98, 0.92, 0.56), 2.2, true)


func _build_cum_lengths(pts: PackedVector2Array) -> PackedFloat32Array:
	var count: int = pts.size()
	var cum: PackedFloat32Array = PackedFloat32Array()
	if count == 0:
		return cum
	cum.resize(count)
	cum[0] = 0.0
	var acc: float = 0.0
	for i in range(1, count):
		acc += pts[i - 1].distance_to(pts[i])
		cum[i] = acc
	return cum


func _sample_polyline_cached(pts: PackedVector2Array, cum: PackedFloat32Array, f: float) -> Vector2:
	var count: int = pts.size()
	if count == 0:
		return Vector2.ZERO
	if count == 1 or cum.size() != count:
		return _sample_polyline(pts, f)
	var total: float = cum[count - 1]
	if total <= 0.001:
		return pts[0]
	var target_d: float = clampf(f, 0.0, 1.0) * total
	if target_d <= 0.0:
		return pts[0]
	if target_d >= total:
		return pts[count - 1]
	var lo: int = 0
	var hi: int = count - 1
	while lo + 1 < hi:
		var mid: int = (lo + hi) >> 1
		if cum[mid] < target_d:
			lo = mid
		else:
			hi = mid
	var seg: float = cum[hi] - cum[lo]
	if seg <= 0.001:
		return pts[lo]
	var local_f: float = clampf((target_d - cum[lo]) / seg, 0.0, 1.0)
	return pts[lo].lerp(pts[hi], local_f)


func _slice_polyline_cached(pts: PackedVector2Array, cum: PackedFloat32Array, f: float) -> PackedVector2Array:
	var count: int = pts.size()
	if count == 0:
		return PackedVector2Array()
	if count == 1 or cum.size() != count:
		return _slice_polyline(pts, f)
	var total: float = cum[count - 1]
	var out: PackedVector2Array = PackedVector2Array()
	out.append(pts[0])
	if total <= 0.001:
		return out
	var target_d: float = clampf(f, 0.0, 1.0) * total
	if target_d <= 0.0:
		return out
	for i in range(count - 1):
		var seg_end: float = cum[i + 1]
		if seg_end >= target_d:
			var seg: float = seg_end - cum[i]
			var local_f: float = clampf((target_d - cum[i]) / maxf(seg, 0.001), 0.0, 1.0)
			var end_p: Vector2 = pts[i].lerp(pts[i + 1], local_f)
			if out[out.size() - 1].distance_squared_to(end_p) > 0.04:
				out.append(end_p)
			return out
		if out[out.size() - 1].distance_squared_to(pts[i + 1]) > 0.04:
			out.append(pts[i + 1])
	return out


func _trace_tangent_at_cached(pts: PackedVector2Array, cum: PackedFloat32Array, stroke_len: float, prog_f: float) -> Vector2:
	if pts.size() < 2 or stroke_len <= 1.0:
		return Vector2.RIGHT
	var look_f: float = clampf(16.0 / maxf(stroke_len, 1.0), 0.05, 0.32)
	var f0: float = clampf(prog_f, 0.0, 0.92)
	var f1: float = minf(1.0, f0 + look_f)
	var p0: Vector2 = _sample_polyline_cached(pts, cum, f0)
	var p1: Vector2 = _sample_polyline_cached(pts, cum, f1)
	if p0.distance_squared_to(p1) <= 0.25:
		p1 = pts[pts.size() - 1]
	if p0.distance_squared_to(p1) <= 0.25:
		return Vector2.RIGHT
	return p0.direction_to(p1)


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


func _get_soft_dot_tex() -> ImageTexture:
	if _soft_dot_tex != null:
		return _soft_dot_tex
	var size: int = _SOFT_DOT_SIZE
	var half: int = size >> 1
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


func _draw_soft_dot(h, pos: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.05 or col.a <= 0.003:
		return
	var half_r: float = radius * _SOFT_DOT_SCALE
	h.draw_texture_rect(_get_soft_dot_tex(), Rect2(pos.x - half_r, pos.y - half_r, half_r * 2.0, half_r * 2.0), false, col)


func _get_white_tex() -> ImageTexture:
	if _white_tex != null:
		return _white_tex
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(64)
	bytes.fill(255)
	var img: Image = Image.create_from_data(4, 4, false, Image.FORMAT_RGBA8, bytes)
	_white_tex = ImageTexture.create_from_image(img)
	return _white_tex


# ==============================================================================
# review 复习页专属布局与叠词联动工具函数
# ==============================================================================

func _review_card_rect(h, v, i: int, n: int) -> Rect2:
	# 优先跟随已收紧的控制器热区；若控制器仍为旧宽跨度（x0 < 228），使用紧凑布局避免紧贴两侧角色
	var pick_id: String = "pick" + str(i)
	if n == 4:
		var r0: Rect2 = v.rect("pick0")
		var r3: Rect2 = v.rect("pick3")
		if r0.size.x > 1.0 and r3.size.x > 1.0 and r0.position.x >= 228.0 and r3.end.x <= 1052.0:
			return _get_rect(v, pick_id, h.center(322.0 + float(i) * 212.0, 410.0, 164.0, 182.0))
		return h.center(322.0 + float(i) * 212.0, 410.0, 164.0, 182.0)
	var def_x: float = 322.0 + float(i) * 212.0
	return _get_rect(v, pick_id, h.center(def_x, 410.0, 164.0, 182.0))


func _count_word_target_hits(word_s: String, target_c: String) -> int:
	if target_c == "" or word_s == "":
		return 0
	var hits: int = 0
	for i in range(word_s.length()):
		if word_s.substr(i, 1) == target_c:
			hits += 1
	return hits


func _review_slot_plan(word_s: String, target_c: String, answered: bool) -> Dictionary:
	# 构建复习词槽布局计划：未答时严格保证仅 1 处明确空槽，答对后展现完整目标词（含完整叠词）
	var n_ch: int = word_s.length()
	var hits: int = _count_word_target_hits(word_s, target_c)
	var is_reduplicated: bool = n_ch >= 2 and hits == n_ch
	var items: Array[Dictionary] = []

	if n_ch == 0 or hits == 0:
		for i in range(n_ch):
			items.append({"kind": "text", "ch": word_s.substr(i, 1)})
		items.append({"kind": "done_slot" if answered else "slot", "ch": target_c})
		return {"items": items, "is_reduplicated": false}

	if is_reduplicated:
		if answered:
			for _i in range(n_ch):
				items.append({"kind": "done_slot", "ch": target_c})
		else:
			# 叠词未答时仅呈唯一单槽配清晰插图，避免“一张卡对应两个空槽”的认知冲突
			items.append({"kind": "slot", "ch": target_c})
		return {"items": items, "is_reduplicated": true}

	var used_active_slot: bool = false
	for i in range(n_ch):
		var ch: String = word_s.substr(i, 1)
		if ch == target_c:
			if answered:
				items.append({"kind": "done_slot", "ch": target_c})
			elif not used_active_slot:
				used_active_slot = true
				items.append({"kind": "slot", "ch": target_c})
			else:
				# 非叠词含重复目标字时，保留唯一主空槽，其余同字位作被动占位且不泄字
				items.append({"kind": "echo", "ch": target_c})
		else:
			items.append({"kind": "text", "ch": ch})
	return {"items": items, "is_reduplicated": false}


func _measure_review_text_width(h, text_s: String, font_sz: int, weight: int) -> float:
	# 对齐 paper.gd::_font_for 与 BASE_GLYPHS 规则做精确文字宽度测量，避免估算偏差导致裁切或错位
	if text_s == "":
		return 0.0
	var sz: int = maxi(1, font_sz)
	if text_s.length() == 1 and BASE_GLYPHS.find(text_s) >= 0:
		return float(sz)
	if h.faces is Dictionary:
		var faces_dict: Dictionary = h.faces
		var font_key: int = 550 if (sz >= 44 or (text_s.length() == 1 and sz >= 40)) else weight
		var f_raw: Variant = faces_dict.get(font_key, faces_dict.get(weight, faces_dict.get(730, null)))
		if f_raw is Font:
			var f: Font = f_raw as Font
			var measured: float = f.get_string_size(text_s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			if measured > 0.5:
				return measured
	return float(text_s.length()) * float(sz)


func _layout_review_items(h, items: Array, voice_on: bool, answered: bool, is_reduplicated: bool) -> Dictionary:
	# 测量与绘制共享同一套字槽与实测字宽计算，确保信封内部居中与防裁切完全一致
	var count: int = items.size()
	var compact_silent: bool = (not voice_on) and (not answered)
	var slot_sz: float = 72.0 if compact_silent else (84.0 if count == 1 else (76.0 if count <= 3 else 66.0))
	if answered and is_reduplicated:
		slot_sz = 74.0 if count <= 2 else 64.0
	var echo_sz: float = slot_sz * 0.72
	var font_sz: int = 44 if count <= 2 else (40 if count == 3 else 34)
	var gap: float = 10.0 if (answered and is_reduplicated) else (12.0 if count <= 2 else (10.0 if count == 3 else 8.0))
	var tray_pad: float = 8.0 if (answered and is_reduplicated and count >= 2) else 0.0

	var widths: Array[float] = []
	var total_w: float = 0.0
	for i in range(count):
		var it: Dictionary = items[i]
		var kind: String = str(it["kind"])
		var ch: String = str(it["ch"])
		var item_w: float = slot_sz
		if kind == "echo":
			item_w = echo_sz
		elif kind == "text":
			var glyph_w: float = _measure_review_text_width(h, ch, font_sz, 730)
			item_w = maxf(float(font_sz) + 6.0, glyph_w + 8.0)
		widths.append(item_w)
		total_w += item_w
		if i < count - 1:
			total_w += gap

	return {
		"slot_sz": slot_sz,
		"echo_sz": echo_sz,
		"font_sz": font_sz,
		"gap": gap,
		"tray_pad": tray_pad,
		"widths": widths,
		"total_w": total_w
	}


func _measure_review_word_span(h, word_s: String, target_c: String, voice_on: bool) -> float:
	# 取未答与完整答对两种状态的较大宽幅，使叠词答对展全词时左侧绘本配图保持绝对稳定
	var ask_plan: Dictionary = _review_slot_plan(word_s, target_c, false)
	var ask_items: Array = ask_plan["items"]
	var ask_info: Dictionary = _layout_review_items(h, ask_items, voice_on, false, bool(ask_plan["is_reduplicated"]))
	var ask_span: float = float(ask_info["total_w"]) + float(ask_info["tray_pad"]) * 2.0

	var done_plan: Dictionary = _review_slot_plan(word_s, target_c, true)
	var done_items: Array = done_plan["items"]
	var done_info: Dictionary = _layout_review_items(h, done_items, voice_on, true, bool(done_plan["is_reduplicated"]))
	var done_span: float = float(done_info["total_w"]) + float(done_info["tray_pad"]) * 2.0
	return maxf(ask_span, done_span)


func _draw_review_lift_cue(
	h,
	draw_mail: Rect2,
	card_top_y: float,
	hovering_mail: bool,
	dragging: bool,
	motion: bool,
	t: float
) -> void:
	# 位于四张字卡正中对称轴（严禁偏向任一选项）的轻柔上指双人字纹，表达“由下方字卡填入上方信封”
	var gap_top: float = draw_mail.end.y + 10.0
	var gap_bot: float = card_top_y - 6.0
	if gap_bot - gap_top < 20.0:
		return
	var cx: float = draw_mail.get_center().x
	var mid_y: float = (gap_top + gap_bot) * 0.5
	var core_base: Color = MINT if hovering_mail else (HONEY if dragging else CREAM)
	for ci in range(2):
		var offset_y: float = 5.5 if ci == 0 else -5.5
		var wave: float = (sin(t * 3.6 - float(ci) * 1.1) + 1.0) * 0.5 if motion else (0.28 if ci == 0 else 0.88)
		var bob: float = (sin(t * 3.6 - float(ci) * 1.1) * 1.6) if motion else 0.0
		var alpha: float = (0.64 + 0.32 * wave) if (dragging or hovering_mail) else (0.46 + 0.36 * wave)
		var py: float = mid_y + offset_y + bob
		var pts: Array = [Vector2(cx - 9.0, py + 3.2), Vector2(cx, py - 2.8), Vector2(cx + 9.0, py + 3.2)]
		h.line(pts, Color(BROWN.r, BROWN.g, BROWN.b, 0.50 * alpha), 5.0)
		h.line(pts, Color(core_base.r, core_base.g, core_base.b, alpha), 2.6)


func _draw_review_guide_bar(
	h,
	g,
	tone: Color,
	mixed: bool,
	voice_on: bool,
	answered: bool,
	dragging: bool,
	selected: int,
	hovering_mail: bool,
	word_s: String,
	motion: bool,
	t: float
) -> void:
	# 暂停弹窗打开时不绘制底层引导条，与 views.gd::foot 行为严格一致
	if g != null and bool(g.paused):
		return
	var foot_y: float = 642.0 + float(g.layout.foot_shift)
	var foot_msg: String = ""
	if answered:
		foot_msg = word_s + "，贴好啦！" if word_s != "" else "贴好啦！"
	elif dragging and selected >= 0:
		foot_msg = "松开小手，放进信封里"
	elif selected >= 0:
		foot_msg = "松开选字，或拖进信封"
	elif voice_on:
		foot_msg = "点一下字卡，或拖到信封里"
	else:
		foot_msg = "看信封提示，点字或拖上去"

	var font_sz: int = 22
	var text_w: float = _measure_review_text_width(h, foot_msg, font_sz, 730)
	var show_picto: bool = (not answered) and not (dragging and selected >= 0)
	var left_w: float = 106.0 if show_picto else 32.0
	var inner_gap: float = 12.0 if show_picto else 10.0
	var pad_l: float = 10.0 if show_picto else 14.0
	var pad_r: float = 20.0
	var pill_w: float = clampf(pad_l + left_w + inner_gap + text_w + pad_r, 240.0, 655.0)
	var pill_r: Rect2 = h.center(640.0, foot_y, pill_w, 54.0)

	var edge_c: Color = Color("#ffe7bc")
	var edge_w: int = 2
	if answered or (dragging and hovering_mail):
		edge_c = MINT
		edge_w = 3
	elif dragging:
		edge_c = HONEY
		edge_w = 3
	elif selected >= 0:
		edge_c = CORAL
		edge_w = 3

	h.inkbox(Rect2(pill_r.position + Vector2(0.0, 3.0), pill_r.size), WARM_BEIGE, 27, Color.TRANSPARENT, 0, true)
	h.inkbox(pill_r, CREAM, 27, edge_c, edge_w)

	var content_left: float = pill_r.position.x + pad_l
	if show_picto:
		var picto_r: Rect2 = Rect2(content_left, foot_y - 19.0, left_w, 38.0)
		_draw_review_gesture_pictogram(h, picto_r, tone, mixed, selected >= 0, motion, t)
	elif answered:
		var ok_p: Vector2 = Vector2(content_left + left_w * 0.5, foot_y)
		h.draw_circle(ok_p, 15.0, MINT, true, -1.0, true)
		h.symbol("yes", ok_p, 8.2, WHITE)
	else:
		var drop_p: Vector2 = Vector2(content_left + left_w * 0.5, foot_y)
		h.draw_circle(drop_p, 15.0, MINT if hovering_mail else HONEY, true, -1.0, true)
		h.symbol("mail", drop_p, 8.2, WHITE)

	var text_left: float = content_left + left_w + inner_gap
	var text_right: float = pill_r.end.x - pad_r
	var text_cx: float = (text_left + text_right) * 0.5
	var text_max_w: float = maxf(60.0, text_right - text_left)
	var text_c: Color = JADE if (answered or (dragging and hovering_mail)) else INK
	h.text_at(foot_msg, Vector2(text_cx, foot_y - 0.5), font_sz, text_c, 730, text_max_w)


func _draw_review_gesture_pictogram(
	h,
	picto_r: Rect2,
	tone: Color,
	mixed: bool,
	active_pick: bool,
	motion: bool,
	t: float
) -> void:
	# 底部图解小徽章：用无字空白微卡 + 指向小手 + 虚线弧箭 + 单槽微信封，无字也能秒懂点选与拖入
	_draw_round_poly(h, picto_r, 19.0, HONEY_SOFT)
	_draw_round_ring(h, picto_r, 19.0, CORAL if active_pick else WARM_LINE, 1.8)

	var cy: float = picto_r.get_center().y
	var card_c: Vector2 = Vector2(picto_r.position.x + 21.0, cy)
	var card_r: Rect2 = h.center(card_c.x, card_c.y, 18.0, 22.0)
	_draw_round_poly(h, Rect2(card_r.position + Vector2(0.0, 1.8), card_r.size), 4.0, WARM_BEIGE)
	_draw_round_poly(h, card_r, 4.0, PAPER)
	_draw_round_ring(h, card_r, 4.0, CORAL if active_pick else tone, 1.8)
	h.draw_circle(card_c + Vector2(0.0, -2.0), 2.6, WARM_LINE, true, -1.0, true)

	var env_c: Vector2 = Vector2(picto_r.end.x - 23.0, cy)
	var env_r: Rect2 = h.center(env_c.x, env_c.y, 28.0, 20.0)
	_draw_round_poly(h, Rect2(env_r.position + Vector2(0.0, 1.8), env_r.size), 4.0, WARM_BEIGE)
	_draw_round_poly(h, env_r, 4.0, CREAM)
	_draw_round_ring(h, env_r, 4.0, MINT if mixed else CORAL, 1.8)
	h.line(
		[
			Vector2(env_r.position.x + 2.5, env_r.position.y + 3.0),
			Vector2(env_c.x, env_c.y + 1.5),
			Vector2(env_r.end.x - 2.5, env_r.position.y + 3.0)
		],
		WARM_LINE,
		1.6
	)
	var mini_slot: Rect2 = h.center(env_c.x, env_c.y + 2.5, 7.2, 7.2)
	_draw_round_poly(h, mini_slot, 1.8, PAPER)
	_draw_round_ring(h, mini_slot, 1.8, HONEY, 1.4)

	# 空白微卡到微信封的温和弧形虚点轨迹与小箭头
	var arc_a: Vector2 = Vector2(card_r.end.x + 3.5, cy - 2.0)
	var arc_b: Vector2 = Vector2(env_r.position.x - 4.0, cy - 2.0)
	var arc_ctrl: Vector2 = Vector2((arc_a.x + arc_b.x) * 0.5, picto_r.position.y + 5.0)
	var trail_c: Color = Color(BROWN.r, BROWN.g, BROWN.b, 0.72)
	for di in range(3):
		var u: float = 0.18 + float(di) * 0.28
		var inv: float = 1.0 - u
		var dp: Vector2 = arc_a * (inv * inv) + arc_ctrl * (2.0 * inv * u) + arc_b * (u * u)
		h.draw_circle(dp, 1.8, trail_c, true, -1.0, true)
	var tip_dir: Vector2 = (arc_b - arc_ctrl).normalized()
	var tip_nrm: Vector2 = tip_dir.orthogonal()
	h.line(
		[
			arc_b - tip_dir * 4.8 + tip_nrm * 3.6,
			arc_b,
			arc_b - tip_dir * 4.8 - tip_nrm * 3.6
		],
		CORAL,
		2.0
	)

	# 微型奶油小手：低动态呈稳态点按涟漪，高动态柔和轮播“轻点空白微卡 -> 沿弧滑入微信封”
	var tap_pt: Vector2 = Vector2(card_c.x + 3.0, card_c.y + 2.5)
	var land_pt: Vector2 = Vector2(env_c.x - 2.0, env_c.y + 1.5)
	if not motion:
		h.draw_circle(tap_pt, 6.2, Color(CORAL.r, CORAL.g, CORAL.b, 0.54), false, 1.8, true)
		_draw_review_mini_hand(h, tap_pt, 0.45, 0.96)
		return

	var cyc: float = fmod(t, 2.8) / 2.8
	if cyc < 0.34:
		var tap_u: float = smoothstep(0.0, 0.34, cyc)
		var rip_r: float = 3.5 + 5.0 * tap_u
		var rip_a: float = 0.72 * (1.0 - tap_u * 0.65)
		h.draw_circle(tap_pt, rip_r, Color(CORAL.r, CORAL.g, CORAL.b, rip_a), false, 1.8, true)
		var dip_y: float = sin(tap_u * PI) * 1.4
		_draw_review_mini_hand(h, tap_pt + Vector2(0.0, dip_y), 0.45, 0.96)
	elif cyc < 0.80:
		var glide_u: float = smoothstep(0.34, 0.80, cyc)
		var inv_g: float = 1.0 - glide_u
		var hand_ctrl: Vector2 = Vector2((tap_pt.x + land_pt.x) * 0.5, picto_r.position.y + 9.0)
		var hand_p: Vector2 = tap_pt * (inv_g * inv_g) + hand_ctrl * (2.0 * inv_g * glide_u) + land_pt * (glide_u * glide_u)
		h.draw_circle(hand_p + Vector2(-1.0, -1.0), 3.0, Color(HONEY.r, HONEY.g, HONEY.b, 0.85), true, -1.0, true)
		_draw_review_mini_hand(h, hand_p, 0.45, 0.96)
	else:
		var out_u: float = smoothstep(0.80, 1.0, cyc)
		_draw_round_ring(h, env_r.grow(1.2 + 2.2 * out_u), 5.5, Color(MINT.r, MINT.g, MINT.b, 0.74 * (1.0 - out_u)), 2.0)
		_draw_review_mini_hand(h, land_pt, 0.45, 0.96 * (1.0 - out_u))


func _draw_review_mini_hand(h, tip: Vector2, sc: float, alpha: float) -> void:
	# 仅用于复习底部通用图解的微型奶油指向小手（食指尖为原点，绝不指向真实字卡选项）
	if alpha <= 0.02 or sc <= 0.05:
		return
	var a: float = clampf(alpha, 0.0, 1.0)
	var sh_col: Color = Color(0.38, 0.20, 0.12, 0.24 * a)
	var rim_col: Color = Color(0.56, 0.31, 0.18, a)
	var fill_col: Color = Color(1.0, 0.99, 0.96, a)
	var cuff_col: Color = Color(CORAL.r, CORAL.g, CORAL.b, a)
	h.draw_set_transform(tip, -0.18, Vector2(sc, sc))
	var sh: Vector2 = Vector2(1.6, 2.6)
	h.line([Vector2(0.0, 2.0) + sh, Vector2(2.6, 15.5) + sh], sh_col, 9.4)
	h.draw_circle(Vector2(7.4, 20.5) + sh, 10.4, sh_col, true, -1.0, true)
	h.line([Vector2(0.0, 2.0), Vector2(2.6, 15.5)], rim_col, 9.8)
	h.line([Vector2(-4.4, 15.5), Vector2(2.6, 20.5)], rim_col, 7.6)
	h.draw_circle(Vector2(8.6, 13.0), 4.6, rim_col, true, -1.0, true)
	h.draw_circle(Vector2(12.8, 15.0), 4.3, rim_col, true, -1.0, true)
	h.draw_circle(Vector2(15.6, 18.0), 3.9, rim_col, true, -1.0, true)
	h.draw_circle(Vector2(7.4, 20.5), 10.4, rim_col, true, -1.0, true)
	h.line([Vector2(0.0, 2.0), Vector2(2.6, 15.5)], fill_col, 5.8)
	h.line([Vector2(-4.4, 15.5), Vector2(2.6, 20.5)], fill_col, 4.2)
	h.draw_circle(Vector2(8.6, 13.0), 2.9, fill_col, true, -1.0, true)
	h.draw_circle(Vector2(12.8, 15.0), 2.7, fill_col, true, -1.0, true)
	h.draw_circle(Vector2(15.6, 18.0), 2.4, fill_col, true, -1.0, true)
	h.draw_circle(Vector2(7.4, 20.5), 8.4, fill_col, true, -1.0, true)
	h.line([Vector2(3.6, 29.0), Vector2(14.0, 27.4)], rim_col, 5.8)
	h.line([Vector2(3.6, 29.0), Vector2(14.0, 27.4)], cuff_col, 3.2)
	h.draw_set_transform(Vector2.ZERO)


func _draw_review_drop_hint(h, p: Vector2, tint: Color, motion: bool, t: float) -> void:
	# 信封内部克制落印引导圆标（尺寸适配 150px 信封高度，绝不探出信封上沿）
	var ring_r: float = (13.0 + 4.5 * ((sin(t * 4.5) + 1.0) * 0.5)) if motion else 15.0
	var ring_a: float = (0.76 - 0.34 * ((sin(t * 4.5) + 1.0) * 0.5)) if motion else 0.60
	h.draw_circle(p, ring_r, Color(tint.r, tint.g, tint.b, ring_a), false, 3.0, true)
	h.draw_circle(p, 8.5, ICING, true, -1.0, true)
	h.draw_circle(p, 5.8, tint, true, -1.0, true)


# ==============================================================================
# 数据安全访问、文本折行与等比图片绘制工具
# ==============================================================================

func _get_rect(v, id: String, fallback: Rect2) -> Rect2:
	var r: Rect2 = v.rect(id)
	if r.size.x > 1.0 and r.size.y > 1.0:
		return r
	var rects: Dictionary = v.rects
	if rects.has(id):
		var from_dict: Rect2 = rects[id]
		if from_dict.size.x > 1.0 and from_dict.size.y > 1.0:
			return from_dict
	return fallback


func _draw_tex_fit(h, tex: Texture2D, box: Rect2, modulate: Color) -> Rect2:
	if tex == null:
		return box
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0 or box.size.x <= 0.0 or box.size.y <= 0.0:
		return box
	var sc: float = minf(box.size.x / ts.x, box.size.y / ts.y)
	var dst_sz: Vector2 = ts * sc
	var dst_pos: Vector2 = box.position + (box.size - dst_sz) * 0.5
	var dst: Rect2 = Rect2(dst_pos, dst_sz)
	h.draw_texture_rect(tex, dst, false, modulate)
	return dst


func _draw_tex_cover(h, tex: Texture2D, box: Rect2, modulate: Color) -> void:
	# 按目标框宽高比居中裁剪景片贴图，铺满画窗消除 16:9 上下留白边
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0 or box.size.x <= 0.0 or box.size.y <= 0.0:
		return
	var box_ratio: float = box.size.x / box.size.y
	var tex_ratio: float = ts.x / ts.y
	var src: Rect2 = Rect2(Vector2.ZERO, ts)
	if tex_ratio > box_ratio:
		var crop_w: float = ts.y * box_ratio
		src = Rect2((ts.x - crop_w) * 0.5, 0.0, crop_w, ts.y)
	else:
		var crop_h: float = ts.x / box_ratio
		src = Rect2(0.0, (ts.y - crop_h) * 0.5, ts.x, crop_h)
	h.draw_texture_rect_region(tex, box, src, modulate)


func _draw_wrapped_text(h, text_s: String, center_p: Vector2, font_sz: int, col: Color, weight: int, max_w: float, line_step: float) -> void:
	if text_s == "":
		return
	var max_chars: int = maxi(6, int(floorf(max_w / float(font_sz))))
	if text_s.length() <= max_chars:
		h.text_at(text_s, center_p, font_sz, col, weight, max_w)
		return
	# 优先在标点或中点附近平分为两行，避免孤字折行
	var split_at: int = _best_split_index(text_s, max_chars)
	var line1: String = text_s.substr(0, split_at)
	var line2: String = text_s.substr(split_at)
	h.text_at(line1, center_p + Vector2(0.0, -line_step * 0.5), font_sz, col, weight, max_w)
	h.text_at(line2, center_p + Vector2(0.0, line_step * 0.5), font_sz, col, weight, max_w)


func _draw_highlighted_wrapped_text(h, text_s: String, target_c: String, center_p: Vector2, font_sz: int, col: Color, hi_col: Color, weight: int, max_w: float, line_step: float) -> void:
	# 认读例句高亮目标生字：保留原字表文案不改动，用柔和暖珊瑚色突出本课生字，且不拆散“一二三口”进折线绘制
	if text_s == "":
		return
	if target_c == "" or text_s.find(target_c) < 0 or not (h.faces is Dictionary) or not h.faces.has(weight):
		_draw_wrapped_text(h, text_s, center_p, font_sz, col, weight, max_w, line_step)
		return
	var max_chars: int = maxi(6, int(floorf(max_w / float(font_sz))))
	if text_s.length() <= max_chars:
		_draw_highlighted_line(h, text_s, target_c, center_p, font_sz, col, hi_col, weight, max_w)
		return
	var split_at: int = _best_split_index(text_s, max_chars)
	var line1: String = text_s.substr(0, split_at)
	var line2: String = text_s.substr(split_at)
	_draw_highlighted_line(h, line1, target_c, center_p + Vector2(0.0, -line_step * 0.5), font_sz, col, hi_col, weight, max_w)
	_draw_highlighted_line(h, line2, target_c, center_p + Vector2(0.0, line_step * 0.5), font_sz, col, hi_col, weight, max_w)


func _draw_highlighted_line(h, line_s: String, target_c: String, center_p: Vector2, font_sz: int, col: Color, hi_col: Color, weight: int, max_w: float) -> void:
	var f: Font = h.faces[weight] as Font
	if f == null:
		h.text_at(line_s, center_p, font_sz, col, weight, max_w)
		return
	var sz: int = font_sz
	var total_w: float = f.get_string_size(line_s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if total_w > max_w and total_w > 1.0:
		sz = maxi(12, int(float(sz) * max_w / total_w))
		total_w = f.get_string_size(line_s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var base_y: float = center_p.y + (f.get_ascent(sz) - f.get_descent(sz)) * 0.5
	var cur_x: float = center_p.x - total_w * 0.5
	var n: int = line_s.length()
	var i: int = 0
	while i < n:
		var ch: String = line_s.substr(i, 1)
		var is_hi: bool = ch == target_c
		var j: int = i + 1
		while j < n and (line_s.substr(j, 1) == target_c) == is_hi:
			j += 1
		var seg: String = line_s.substr(i, j - i)
		var seg_w: float = f.get_string_size(seg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		if is_hi:
			# 淡暖蜂蜜胶囊轻垫底，让幼童一眼在短句中定位本课生字
			var pad_r: Rect2 = Rect2(cur_x - 2.0, center_p.y - float(sz) * 0.56, seg_w + 4.0, float(sz) * 1.12)
			_draw_round_poly(h, pad_r, 6.0, HONEY_SOFT)
			h.draw_string(f, Vector2(cur_x, base_y), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, hi_col)
		else:
			h.draw_string(f, Vector2(cur_x, base_y), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		cur_x += seg_w
		i = j


func _best_split_index(s: String, max_chars: int) -> int:
	var n: int = s.length()
	var mid: int = int(ceilf(float(n) * 0.5))
	var target: int = mini(mid, max_chars)
	var puncts: String = "，。！？、；"
	# 在中点附近寻找标点断句
	var lo: int = maxi(2, target - 3)
	var hi: int = mini(n - 2, max_chars)
	for i in range(lo, hi + 1):
		var ch: String = s.substr(i - 1, 1)
		if puncts.find(ch) >= 0:
			return i
	return clampi(target, 1, n - 1)


func _safe_card(v, idx: int) -> Dictionary:
	var cards: Array = v.cards
	if idx >= 0 and idx < cards.size():
		return cards[idx]
	return v.card()


func _safe_tone(v, zone: int) -> Color:
	var areas: Array = v.areas
	if zone >= 0 and zone < areas.size():
		return v.tone(zone)
	return CORAL


func _safe_accent(v, zone: int) -> Color:
	var areas: Array = v.areas
	if zone >= 0 and zone < areas.size():
		return v.accent(zone)
	return HONEY


func _group_name(v, group: int) -> String:
	var groups: Array = v.groups
	if group >= 0 and group < groups.size():
		var g_dict: Dictionary = groups[group]
		return str(g_dict.get("name", ""))
	return ""


func _group_letters(v, group: int) -> String:
	var groups: Array = v.groups
	if group >= 0 and group < groups.size():
		var g_dict: Dictionary = groups[group]
		return str(g_dict.get("letters", ""))
	return ""


func _prize_char_indices(v, group: int, mixed: bool) -> Array:
	var out: Array = []
	if mixed:
		var qs: Array = v.questions
		for i in range(mini(4, qs.size())):
			out.append(int(qs[i]))
		return out
	var base_idx: int = group * 4
	var cards: Array = v.cards
	for i in range(4):
		var idx: int = base_idx + i
		if idx >= 0 and idx < cards.size():
			out.append(idx)
	return out


func _shell_dark(c: Color) -> Color:
	# 固定档位衍生暖深糖座色，仅由 30 区主题色决定，不随时间波动
	return c.darkened(0.26)


func _shell_soft(c: Color) -> Color:
	# 固定档位衍生奶油柔糖色，保证高明度童趣感
	return c.lerp(CREAM, 0.36)
