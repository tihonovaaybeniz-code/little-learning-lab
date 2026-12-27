extends RefCounted
## 导航与贴纸册页面（world / path / group / book）主美绘制模块。
## 四页共用3D软糖微缩模型视觉组件，所有绘制均经由宿主视图 h 输出。

const INK: Color = Color("#4f2f29")
const CREAM: Color = Color("#fff8e2")
const CREAM_HI: Color = Color("#fffdf4")
const CREAM_WARM: Color = Color("#f3e5c9")
const PAPER_PAGE: Color = Color("#fffaf0")
const PAPER_EDGE: Color = Color("#ecdab9")
const PAPER_SLOT: Color = Color("#f2e4ca")
const PAPER_INDENT: Color = Color("#d8c09c")
const PAPER_GHOST: Color = Color("#c4a883")
const CORAL: Color = Color("#f76a54")
const MINT: Color = Color("#20c4ac")
const HONEY: Color = Color("#ffc845")
const HONEY_DEEP: Color = Color("#d58a22")
const BERRY: Color = Color("#ee4b78")
const BROWN: Color = Color("#8f5133")
const CARAMEL: Color = Color("#c88450")
const CARAMEL_DARK: Color = Color("#9b5d35")
const LEAF: Color = Color("#54c778")
const LEAF_DARK: Color = Color("#2a8f52")
const WHITE: Color = Color.WHITE

const SHADOW_WARM: Color = Color(0.431, 0.227, 0.173, 0.19)
const SHADOW_SOFT: Color = Color(0.431, 0.227, 0.173, 0.10)
const GLOSS_BAND: Color = Color(1.0, 0.99, 0.95, 0.42)
const GLOSS_DOT: Color = Color(1.0, 0.99, 0.96, 0.78)
const STORY_HI_PILL: Color = Color("#ffe8ad")
const STORY_HI_INK: Color = Color("#df4636")

# 步道小屋代表格偏移（少数首格不够点题的组改取最能表示本组主题的单格，其余默认第 0 格）
const HUT_REP_SLOT: Dictionary = {
	1: 2,
	4: 1,
	297: 1,
	299: 3
}


func paint(h, g, v) -> void:
	var page: String = str(v.page)
	match page:
		"world":
			_paint_world(h, g, v)
		"path":
			_paint_path(h, g, v)
		"group":
			_paint_group(h, g, v)
		"book":
			_paint_book(h, g, v)


# ==============================================================================
# 第一页：world（小镇浮岛选区，10页×3岛=30主题区）
# 立体浮岛主体、圆拱景窗、微缩建筑、云海与云桥均由3D舞台承载，
# 本层只绘制高清名牌、代表徽章、星花、嫩芽与页码豆，彻底避免遮挡3D爱心团子。
# ==============================================================================

func _paint_world(h, g, v) -> void:
	var t: float = float(h.time)
	var motion: bool = bool(g.state.motion)
	var sheet: int = clampi(int(v.sheet), 0, 9)
	var areas_count: int = int(v.areas.size())
	var cards_count: int = int(v.cards.size())
	var current_zone: int = clampi(int(v.zone), 0, maxi(0, areas_count - 1))
	var suggest_idx: int = int(v.suggest)
	var suggest_zone: int = _zone_of_char(suggest_idx, areas_count) if (suggest_idx >= 0 and suggest_idx < cards_count) else -1
	var foot_y: float = 642.0 + float(g.layout.foot_shift)

	# 顶部标题（严格保留 x=255..1025）
	_paint_header(h, g, "心愿小镇", CORAL, HONEY)

	# 收集本页三座岛的实际热区并绘制前景高可读层
	for i in 3:
		var z: int = sheet * 3 + i
		if z < 0 or z >= areas_count:
			continue
		var def_x: float = 300.0 + float(i) * 340.0
		var def_y: float = 374.0 if i == 1 else 302.0
		var r: Rect2 = _safe_rect(v, "isle" + str(i), h.center(def_x, def_y, 288.0, 326.0))
		var pressed: bool = str(g.pressed) == ("isle" + str(i))
		var is_current: bool = z == current_zone
		var is_suggest: bool = z == suggest_zone
		_paint_island(h, g, v, r, z, i, pressed, is_current, is_suggest, t, motion)

	# 底部中间10颗非按钮装饰页豆（避开左右双箭头 332 与 948）
	_paint_world_beans(h, v, sheet, suggest_zone, foot_y, t, motion)


func _paint_island(h, g, v, r: Rect2, z: int, slot: int, pressed: bool, is_current: bool, is_suggest: bool, t: float, motion: bool) -> void:
	var tone: Color = v.tone(z)
	var acc: Color = v.accent(z)
	var area_name: String = _area_name(v, z)
	var cx: float = r.get_center().x
	var cy: float = r.get_center().y
	# 静态缓存帧（t=0）稳居中正基线避免单槽偏移，实时绘制与 3D 浮岛抬升/按压保持刚体同步
	var lift_y: float = -7.0 if (is_suggest and not pressed) else 0.0
	var bob_amp: float = 2.6 if is_suggest else 1.8
	var bob: float = sin(t * 1.85 + float(slot) * 1.75) * bob_amp if (motion and not pressed and absf(t) > 0.0001) else 0.0
	var press_y: float = 5.0 if pressed else 0.0
	var y0: float = r.position.y + lift_y + bob + press_y

	# 统计本区成长进度（仅用于点亮3颗星花与全通关彩旗，绝不展示数字报表）
	var groups_count: int = int(v.groups.size())
	var delivered_cnt: int = 0
	var touched_cnt: int = 0
	for k in 10:
		var grp: int = z * 10 + k
		if grp >= groups_count:
			break
		var done_grp: bool = bool(v.delivered(grp))
		var cnt: int = int(v.total(grp))
		if done_grp:
			delivered_cnt += 1
		if cnt > 0 or done_grp:
			touched_cnt += 1
	var stars: int = 3 if delivered_cnt >= 10 else (2 if delivered_cnt >= 4 else (1 if touched_cnt > 0 else 0))

	# 1. 推荐岛拱顶悬空大指引标与柔光星芒（绝不压名牌，自动避让顶部标题与左上漂流信按钮）
	if is_suggest:
		var pulse: float = (sin(t * 3.0) * 0.5 + 0.5) if (motion and absf(t) > 0.0001) else 0.72
		var top_floor_y: float = float(g.layout.top_y) + 28.0
		var tip_y: float = maxf(top_floor_y + 26.0, cy - (180.0 if slot == 1 else 174.0) + bob + press_y)
		var bx: float = cx
		if slot == 0 and g.controls.has("trip_mixed"):
			var mix_entry: Array = g.controls["trip_mixed"]
			if mix_entry.size() > 0 and mix_entry[0] is Rect2:
				var mix_r: Rect2 = mix_entry[0] as Rect2
				if tip_y - 26.0 < mix_r.end.y + 4.0 and bx - 20.0 < mix_r.end.x + 6.0:
					bx = maxf(bx, mix_r.end.x + 22.0)
		_draw_world_suggest_beacon(h, Vector2(bx, tip_y), pulse, t, motion)
		h.sparkle(Vector2(cx + 124.0, y0 + 50.0), 8.2 + 2.4 * pulse, CREAM_HI)
		h.sparkle(Vector2(cx + 116.0, y0 + 228.0), 6.8 + 2.0 * pulse, HONEY)

	# 2. 岛屿木糖立体名牌（推荐岛更大更醒目并配暖金+珊瑚双框，稳嵌 3D 岩崖正面）
	var plaque_w: float = 222.0 if is_suggest else 204.0
	var plaque_h: float = 49.0 if is_suggest else 43.0
	var plaque_r: Rect2 = h.center(cx, y0 + 231.0, plaque_w, plaque_h)
	if is_suggest:
		var p_glow: float = (sin(t * 3.0) * 0.5 + 0.5) if (motion and absf(t) > 0.0001) else 0.78
		_draw_rrect_outline(h, plaque_r.grow(6.5), 29.0, Color(HONEY, 0.34 + 0.22 * p_glow), 7.0)
		_draw_rrect_outline(h, plaque_r.grow(2.8), 26.5, Color(HONEY, 0.80 + 0.16 * p_glow), 3.6)
	var plaque_fill: Color = CREAM_HI if is_suggest else CREAM
	var plaque_rim: Color = CORAL if is_suggest else (MINT if is_current else acc.lerp(CARAMEL, 0.22))
	_draw_gummy_box(h, plaque_r, plaque_fill, plaque_rim, 24 if is_suggest else 21, 6.2 if is_suggest else 5.2, pressed, true)
	var p_cy: float = plaque_r.get_center().y

	# 全通关彩旗与当前区嫩芽稳坐名牌顶沿右肩（绝不悬空于拱圈外侧天空，零遮挡展品）
	var shoulder_y: float = plaque_r.position.y + 1.5
	if delivered_cnt >= 10:
		var flag_x: float = plaque_r.end.x - (50.0 if is_current else 30.0)
		_draw_ribbon_flag(h, Vector2(flag_x, shoulder_y), 23.0, HONEY, BERRY, t, motion)
	if is_current:
		_draw_sprout(h, Vector2(plaque_r.end.x - 28.0, shoulder_y), 0.72, t, motion)

	# 左侧状态标志（推荐岛配饱满双层立体金星，其余配柔和色点）
	if is_suggest:
		var ls_p: Vector2 = Vector2(plaque_r.position.x + 23.0, p_cy)
		h.draw_circle(ls_p, 11.2, Color("#ffefc2"), true, -1.0, true)
		h.emblem(ls_p + Vector2(0.0, 1.2), 8.2, HONEY_DEEP, "star")
		h.emblem(ls_p, 7.6, HONEY, "star")
		h.draw_circle(ls_p + Vector2(-1.8, -2.0), 1.8, CREAM_HI, true, -1.0, true)
	else:
		h.draw_circle(Vector2(plaque_r.position.x + 18.0, p_cy), 4.2, plaque_rim, true, -1.0, true)

	# 右侧进入指示圆章（推荐岛加大加亮并配奶油亮圈，强化可点击推进指向）
	var enter_r: float = 13.0 if is_suggest else 10.8
	var enter_c: Vector2 = Vector2(plaque_r.end.x - (23.0 if is_suggest else 20.0), p_cy)
	var enter_col: Color = CORAL if is_suggest else (MINT if is_current else tone.lerp(CARAMEL, 0.30))
	h.draw_circle(enter_c + Vector2(0.0, 1.8), enter_r, enter_col.darkened(0.28) if is_suggest else SHADOW_SOFT, true, -1.0, true)
	h.draw_circle(enter_c, enter_r, enter_col, true, -1.0, true)
	if is_suggest:
		h.draw_circle(enter_c, enter_r, CREAM_HI, false, 1.8, true)
	h.symbol("next", enter_c + Vector2(0.5, 0.0), 7.2 if is_suggest else 6.0, WHITE)
	h.text_at(area_name, Vector2(cx - 1.0, p_cy - 1.0), 25 if is_suggest else 23, INK, 880 if is_suggest else 730, 144.0 if is_suggest else 134.0)

	# 3. 高辨识立体星槽木托条（深暖棕立体凹槽空星 vs 饱满蜜金实星，手机端一眼分明）
	var star_cy: float = plaque_r.end.y + 15.5
	_draw_world_star_tray(h, cx, star_cy, stars, is_suggest)


func _draw_world_suggest_beacon(h, tip_pos: Vector2, pulse: float, t: float, motion: bool) -> void:
	# 推荐浮岛顶冠上方大号立体指向标：暖金柔晕 + 珊瑚红白边水滴箭标 + 中央亮金星 + 对称星芒
	var dy: float = -absf(sin(t * 3.6)) * 5.0 if (motion and absf(t) > 0.0001) else -3.0
	var tip: Vector2 = tip_pos + Vector2(0.0, dy)
	var head_c: Vector2 = tip + Vector2(0.0, -17.0)
	var tri_l: Vector2 = tip + Vector2(-13.5, -15.5)
	var tri_r: Vector2 = tip + Vector2(13.5, -15.5)
	h.draw_circle(head_c, 20.5 + 2.5 * pulse, Color(HONEY, 0.28 + 0.16 * pulse), true, -1.0, true)
	h.draw_circle(head_c, 15.5, Color(HONEY, 0.42 + 0.14 * pulse), true, -1.0, true)
	var sh_off: Vector2 = Vector2(0.0, 3.0)
	h.draw_colored_polygon(PackedVector2Array([tri_l + sh_off, tri_r + sh_off, tip + sh_off]), SHADOW_WARM)
	h.draw_circle(head_c + sh_off, 12.8, SHADOW_WARM, true, -1.0, true)
	h.line([tri_l, tri_r, tip, tri_l], CREAM_HI, 5.4, true)
	h.draw_circle(head_c, 13.8, CREAM_HI, true, -1.0, true)
	h.draw_colored_polygon(PackedVector2Array([tri_l, tri_r, tip]), CORAL)
	h.draw_circle(head_c, 11.4, CORAL, true, -1.0, true)
	h.emblem(head_c + Vector2(0.0, 0.8), 6.8, HONEY_DEEP, "star")
	h.emblem(head_c, 6.4, HONEY, "star")
	h.draw_circle(head_c + Vector2(-3.6, -4.4), 2.0, GLOSS_DOT, true, -1.0, true)
	h.sparkle(head_c + Vector2(-29.0, 1.0), 7.0 + 2.0 * pulse, HONEY)
	h.sparkle(head_c + Vector2(29.0, 1.0), 6.6 + 1.8 * pulse, CREAM_HI)


func _draw_world_star_tray(h, cx: float, cy: float, stars: int, is_suggest: bool) -> void:
	# 岛底高对比立体星槽条：深暖棕雕刻凹槽空星配亮奶油底反光，已得星为饱满立体蜜金星
	var tray_w: float = 118.0 if is_suggest else 112.0
	var tray_h: float = 29.0 if is_suggest else 27.0
	var tray_r: Rect2 = h.center(cx, cy, tray_w, tray_h)
	var tray_rad: float = tray_h * 0.5
	var rim_col: Color = HONEY_DEEP if is_suggest else Color("#c2925e")
	_draw_round_poly(h, Rect2(tray_r.position + Vector2(0.0, 2.8), tray_r.size), tray_rad, Color("#ad7844"))
	h.inkbox(tray_r, Color("#f2e3c6"), int(tray_rad), rim_col, 2)
	var step_x: float = 30.0 if is_suggest else 28.5
	for s_i in 3:
		var sp: Vector2 = Vector2(cx + float(s_i - 1) * step_x, cy)
		var lit: bool = s_i < stars
		if lit:
			h.emblem(sp + Vector2(0.0, 2.2), 10.2, SHADOW_WARM, "star")
			h.emblem(sp + Vector2(0.0, 0.9), 10.2, HONEY_DEEP, "star")
			h.emblem(sp, 9.6, HONEY, "star")
			h.draw_circle(sp + Vector2(-2.1, -2.3), 2.3, CREAM_HI, true, -1.0, true)
		else:
			# 雕刻凹槽未得星位：下缘受光高光 + 深暖棕凹槽壁 + 中暖焦糖凹心
			h.emblem(sp + Vector2(0.0, 1.3), 9.4, Color("#fff9ea"), "star")
			h.emblem(sp + Vector2(0.0, -0.5), 9.6, Color("#8b5d39"), "star")
			h.emblem(sp + Vector2(0.0, 0.3), 8.2, Color("#b88c61"), "star")


func _paint_world_beans(h, v, sheet: int, suggest_zone: int, foot_y: float, t: float, motion: bool) -> void:
	var areas_count: int = int(v.areas.size())
	# 只读玩具滑轨标尺：移除重复小箭头与杂色按钮豆，严守 10 页中心 640+(k-4.5)*30 对齐动态柔环
	var tray_r: Rect2 = h.center(640.0, foot_y, 326.0, 32.0)
	_draw_pager_track(h, tray_r)

	var rail_l: Vector2 = Vector2(640.0 - 4.5 * 30.0, foot_y)
	var rail_r: Vector2 = Vector2(640.0 + 4.5 * 30.0, foot_y)
	_draw_capsule(h, rail_l, rail_r, 4.0, Color("#ead8b8"))

	var suggest_sheet: int = _sheet_of_zone(suggest_zone)
	for k in 10:
		var bx: float = 640.0 + (float(k) - 4.5) * 30.0
		var bp: Vector2 = Vector2(bx, foot_y)
		if k == sheet:
			var sample_z: int = mini(k * 3, maxi(0, areas_count - 1))
			var raw_col: Color = v.tone(sample_z) if areas_count > 0 else CORAL
			var cur_col: Color = raw_col.darkened(0.12) if raw_col.get_luminance() > 0.72 else raw_col
			var glow_r: float = 13.4 + (sin(t * 3.4) * 1.2 if motion else 0.0)
			h.draw_circle(bp, glow_r, Color(HONEY, 0.36), true, -1.0, true)
			_draw_sugar_bean(h, bp, 10.4, cur_col, true, false)
		elif k == suggest_sheet:
			# 推荐岛所在非当前页：柔和暖金小刻度提示，安静不抢当前页滑块
			h.draw_circle(bp, 7.2, Color(HONEY, 0.28), true, -1.0, true)
			h.draw_circle(bp, 4.8, HONEY, true, -1.0, true)
			h.draw_circle(bp, 4.8, HONEY_DEEP, false, 1.4, true)
		else:
			# 其余页统一安静浅木刻度点，消除杂色密集触控误导
			h.draw_circle(bp, 3.8, Color("#d4b98d"), true, -1.0, true)


# ==============================================================================
# 第二页：path（主题生活步道，2页×5小屋=本区10组）
# ==============================================================================

func _paint_path(h, g, v) -> void:
	var t: float = float(h.time)
	var motion: bool = bool(g.state.motion)
	var areas_count: int = int(v.areas.size())
	var groups_count: int = int(v.groups.size())
	var cards_count: int = int(v.cards.size())
	var z: int = clampi(int(v.zone), 0, maxi(0, areas_count - 1))
	var sheet: int = clampi(int(v.sheet), 0, 1)
	var tone: Color = v.tone(z) if areas_count > 0 else CORAL
	var acc: Color = v.accent(z) if areas_count > 0 else HONEY
	var area_name: String = _area_name(v, z)
	var current_grp: int = clampi(int(v.group), 0, maxi(0, groups_count - 1))
	var suggest_idx: int = int(v.suggest)
	var suggest_grp: int = _group_of_char(suggest_idx, groups_count) if (suggest_idx >= 0 and suggest_idx < cards_count) else -1
	var foot_y: float = 642.0 + float(g.layout.foot_shift)

	# 顶部标题：当前主题区名
	_paint_header(h, g, area_name, tone, acc)

	# 收集5座小屋热区（小屋间路径由底层3D立体奶油踏石自然承接，绝不在此层叠线碾压3D台基）
	var rects: Array = []
	for i in 5:
		var def_x: float = 214.0 + float(i) * 213.0
		var def_y: float = 273.0 if (i % 2 == 0) else 397.0
		var r: Rect2 = _safe_rect(v, "hut" + str(i), h.center(def_x, def_y, 192.0, 259.0))
		rects.append(r)

	# 绘制5座立体童话小屋摊位
	for i in 5:
		var grp: int = z * 10 + sheet * 5 + i
		if grp < 0 or grp >= groups_count:
			continue
		var r: Rect2 = rects[i]
		var pressed: bool = str(g.pressed) == ("hut" + str(i))
		var play_pressed: bool = str(g.pressed) == ("play_hut" + str(i))
		var is_cur: bool = grp == current_grp
		var is_sug: bool = grp == suggest_grp
		_paint_hut(h, v, r, grp, i, tone, acc, pressed, play_pressed, is_cur, is_sug, t, motion)

	# 底部正中2个非按钮装饰页豆
	_paint_path_beans(h, sheet, z, suggest_grp, tone, foot_y, t, motion)


func _paint_hut(h, v, r: Rect2, grp: int, slot: int, tone: Color, acc: Color, pressed: bool, play_pressed: bool, is_cur: bool, is_sug: bool, t: float, motion: bool) -> void:
	var earned_cnt: int = clampi(int(v.total(grp)), 0, 4)
	var is_done: bool = bool(v.delivered(grp))
	var grp_name: String = _group_name(v, grp)
	var cx: float = r.get_center().x
	# 推荐小屋微微抬升强化视觉焦点，按压时与底层 3D 台基同步下沉，保持稳固落地感
	var lift_y: float = -3.0 if (is_sug and not pressed) else 0.0
	var press_y: float = 3.5 if pressed else 0.0
	var y0: float = r.position.y + press_y + lift_y
	var pulse: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.78

	# 推荐小屋底座暖金聚焦光盘 + 双层顺光桌面接触暖影（紧贴底层 3D 圆台基顶面）
	if is_sug:
		_draw_ellipse(h, Vector2(cx, r.end.y - 6.0 + press_y), 88.0, 14.5, Color(HONEY, 0.34 + 0.16 * pulse), 24)
		_draw_ellipse(h, Vector2(cx, r.end.y - 6.5 + press_y), 80.0, 10.2, Color(CREAM_HI, 0.42 + 0.16 * pulse), 24)
	_draw_ellipse(h, Vector2(cx + 6.0, r.end.y - 4.5 + press_y), 84.0, 11.5, Color(0.32, 0.16, 0.08, 0.17), 22)
	_draw_ellipse(h, Vector2(cx + 2.0, r.end.y - 6.8 + press_y), 74.0, 7.2, Color(0.28, 0.13, 0.06, 0.31), 22)

	# 1. 小屋主体立体厚壳（推荐态略宽并配双层高对比暖金珊瑚聚焦框，严格兼容动态叠层外环）
	var wall_inset: float = 9.5 if is_sug else 13.0
	var wall_r: Rect2 = Rect2(r.position.x + wall_inset, y0 + 49.0, r.size.x - wall_inset * 2.0, r.size.y - 59.0)
	if is_sug:
		_draw_rrect_outline(h, wall_r.grow(5.0), 25.0, Color(HONEY, 0.34 + 0.24 * pulse), 8.0)
		_draw_rrect_outline(h, wall_r.grow(1.8), 22.0, Color(CORAL.lerp(HONEY, 0.35), 0.72 + 0.20 * pulse), 3.6)
		h.sparkle(Vector2(cx - 42.0, y0 + 1.0), 8.5 + 2.6 * pulse, HONEY)
		h.sparkle(Vector2(cx + 38.0, y0 + 3.0), 6.8 + 2.0 * pulse, CREAM_HI)
	elif is_cur:
		_draw_rrect_outline(h, wall_r.grow(4.0), 24.0, Color(MINT, 0.28 + 0.16 * pulse), 5.5)

	var wall_fill: Color = CREAM_HI if is_sug else CREAM
	var wall_rim: Color = CORAL.lerp(HONEY, 0.28) if is_sug else (MINT if is_done else tone.lightened(0.14))
	var wall_side: Color = Color("#d28a2e") if is_sug else (Color("#199482") if is_done else tone.lerp(CARAMEL_DARK, 0.56))
	_draw_plaque_shell(h, wall_r, wall_fill, wall_rim, wall_side, 20, 10.5 if is_sug else 9.5, pressed, false)
	var pillar_col: Color = HONEY.lerp(CREAM_HI, 0.56) if is_sug else tone.lightened(0.70)
	_draw_capsule(h, Vector2(wall_r.position.x + 6.5, wall_r.position.y + 22.0), Vector2(wall_r.position.x + 6.5, wall_r.end.y - 22.0), 3.6, pillar_col)
	_draw_capsule(h, Vector2(wall_r.end.x - 6.5, wall_r.position.y + 22.0), Vector2(wall_r.end.x - 6.5, wall_r.end.y - 22.0), 3.6, pillar_col)

	# 2. 3D立体感童话斜屋顶 + 软糖波浪遮阳篷（补足顺光斜顶软影与檐下投影，增强探出层次）
	var roof_main: Color = MINT if is_done else tone
	var roof_deep: Color = roof_main.darkened(0.26)
	var roof_light: Color = roof_main.lightened(0.18)
	# 屋顶向右下投落的立体斜影与檐下软投影
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 28.0, y0 + 11.5),
		Vector2(cx + 34.0, y0 + 11.5),
		Vector2(r.end.x - 1.5, y0 + 58.0),
		Vector2(r.position.x + 7.5, y0 + 58.0)
	]), Color(0.32, 0.16, 0.08, 0.15))
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(wall_r.position.x + 2.0, y0 + 54.5),
		Vector2(wall_r.end.x - 2.0, y0 + 54.5),
		Vector2(wall_r.end.x - 4.0, y0 + 68.0),
		Vector2(wall_r.position.x + 4.0, y0 + 68.0)
	]), Color(0.32, 0.16, 0.08, 0.17))
	# 屋顶厚缘底片
	var roof_base_poly: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 32.0, y0 + 7.5),
		Vector2(cx + 32.0, y0 + 7.5),
		Vector2(r.end.x - 4.0, y0 + 54.5),
		Vector2(r.position.x + 4.0, y0 + 54.5)
	])
	h.draw_colored_polygon(roof_base_poly, roof_deep)
	# 屋顶受光正面
	var roof_top_poly: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 29.0, y0 + 4.5),
		Vector2(cx + 29.0, y0 + 4.5),
		Vector2(r.end.x - 7.0, y0 + 49.5),
		Vector2(r.position.x + 7.0, y0 + 49.5)
	])
	h.draw_colored_polygon(roof_top_poly, roof_main)
	# 屋顶柔和分块瓦楞高光
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 11.0, y0 + 5.5),
		Vector2(cx + 11.0, y0 + 5.5),
		Vector2(cx + 22.0, y0 + 49.5),
		Vector2(cx - 22.0, y0 + 49.5)
	]), roof_light)
	# 屋顶亮白糖霜脊线
	_draw_capsule(h, Vector2(cx - 24.0, y0 + 9.5), Vector2(cx + 24.0, y0 + 9.5), 5.0, GLOSS_BAND)
	# 屋檐5瓣饱满波浪遮阳篷（对齐墙身宽度并增配贴墙柔和垂影，与下方橱窗顶边留足净距）
	var sc_count: int = 5
	var sc_span: float = wall_r.size.x
	var sc_step: float = sc_span / float(sc_count)
	for s_i in sc_count:
		var sx: float = wall_r.position.x + sc_step * (float(s_i) + 0.5)
		var sc_col: Color = CREAM_HI if (s_i % 2 == 1) else roof_main
		var sc_rim: Color = Color("#e3caa3") if (s_i % 2 == 1) else roof_deep
		h.draw_circle(Vector2(sx + 1.2, y0 + 56.5), sc_step * 0.49, Color(0.32, 0.16, 0.08, 0.14), true, -1.0, true)
		h.draw_circle(Vector2(sx, y0 + 54.0), sc_step * 0.51, sc_rim, true, -1.0, true)
		h.draw_circle(Vector2(sx, y0 + 51.0), sc_step * 0.48, sc_col, true, -1.0, true)
	# 屋顶中央冠饰：推荐小屋用放大跳动指引箭标并留足呼吸间距，当前小屋长小嫩芽，其余为糖果顶珠
	if is_sug:
		_draw_guide_pointer(h, Vector2(cx, y0 - 4.0), CORAL, t, motion, 1.24)
	elif is_cur:
		_draw_sprout(h, Vector2(cx, y0 + 5.5), 0.80, t, motion)
	else:
		_draw_sugar_bean(h, Vector2(cx, y0 + 4.5), 7.6, HONEY if is_done else acc, true, false)

	# 3. 投递旗（有右上故事入口牌时让到左屋坡，避免遮挡）
	var play_r: Rect2 = v.rect("play_hut" + str(slot))
	var has_play: bool = play_r.size.x > 1.0
	var pole_base: Vector2 = Vector2(r.position.x + 36.0 if has_play else r.end.x - 36.0, y0 + 28.5)
	if is_done:
		_draw_ribbon_flag(h, pole_base, 32.0, BERRY, HONEY, t, motion)
	elif earned_cnt >= 4:
		_draw_ribbon_flag(h, pole_base, 30.0, HONEY, CORAL, t, motion)

	# 4. 严格 4:3 绘本橱窗（外框 144×109 / 净图 140×105），完整露出顶部白框与圆角
	var win_r: Rect2 = h.center(cx, y0 + 132.0, 144.0, 109.0)
	var hut_illus: Texture2D = _group_illustration(v, grp)
	if hut_illus != null:
		h.inkbox(win_r, PAPER_PAGE, 16, Color("#e8d2ad"), 2)
		var art_r: Rect2 = Rect2(win_r.position.x + 2.0, win_r.position.y + 2.0, 140.0, 105.0)
		_draw_rounded_illustration(h, hut_illus, art_r, 14.0, WHITE)
		_draw_rrect_outline(h, art_r, 14.0, Color("#ebd6b0"), 2.0)
		_draw_capsule(h, Vector2(art_r.position.x + 16.0, art_r.position.y + 4.5), Vector2(art_r.end.x - 16.0, art_r.position.y + 4.5), 2.4, Color(1.0, 0.99, 0.96, 0.22))
	else:
		h.inkbox(win_r, tone.lightened(0.84), 18, Color("#e8d2ad"), 2)
		h.draw_circle(Vector2(cx, win_r.get_center().y - 1.0), 42.0, Color(WHITE, 0.70), true, -1.0, true)
		h.draw_circle(Vector2(cx, win_r.get_center().y - 1.0), 29.0, Color(CREAM, 0.72), true, -1.0, true)
		_draw_ellipse(h, Vector2(cx, win_r.end.y - 11.0), 34.0, 7.0, SHADOW_SOFT, 16)
		var badge_tex: Texture2D = v.badge(grp)
		_draw_tex_fit(h, badge_tex, h.center(cx, win_r.get_center().y - 2.0, 88.0, 86.0))
		_draw_capsule(h, Vector2(win_r.position.x + 20.0, win_r.position.y + 8.0), Vector2(win_r.position.x + 56.0, win_r.position.y + 8.0), 3.6, Color(WHITE, 0.60))
	# 底部立体暖木窗台条与窗台下柔和投影
	var sill_r: Rect2 = Rect2(win_r.position.x - 3.0, win_r.end.y - 1.0, win_r.size.x + 6.0, 6.0)
	_draw_round_poly(h, Rect2(sill_r.position + Vector2(1.0, 3.0), sill_r.size), 3.0, Color(0.32, 0.16, 0.08, 0.14))
	h.inkbox(sill_r, Color("#e8b87e"), 3, CARAMEL, 1)
	_draw_capsule(h, Vector2(sill_r.position.x + 10.0, sill_r.position.y + 1.8), Vector2(sill_r.end.x - 10.0, sill_r.position.y + 1.8), 1.6, Color(1.0, 0.96, 0.86, 0.55))

	# 5. 小屋故事标题木牌（推荐小屋升级暖蜜立体牌面与珊瑚进入圆章，清晰拉开视觉主次）
	var sign_w: float = 152.0 if is_sug else 148.0
	var sign_r: Rect2 = h.center(cx, y0 + 207.0, sign_w, 29.0)
	var sign_cy: float = sign_r.get_center().y
	if is_sug:
		_draw_round_poly(h, Rect2(sign_r.position + Vector2(0.0, 2.5), sign_r.size), 14.5, Color("#e4b36a"))
		h.inkbox(sign_r, Color("#fff2ca"), 14, CORAL.lerp(HONEY, 0.25), 2)
		var go_c: Vector2 = Vector2(sign_r.end.x - 14.5, sign_cy)
		h.draw_circle(go_c + Vector2(0.0, 1.2), 9.5, SHADOW_SOFT, true, -1.0, true)
		h.draw_circle(go_c, 9.5, CORAL, true, -1.0, true)
		h.symbol("next", go_c + Vector2(0.5, 0.0), 4.8, WHITE)
		h.text_at(grp_name, Vector2(cx - 8.5, sign_cy - 1.0), 19, INK, 880, 110.0)
	else:
		_draw_round_poly(h, Rect2(sign_r.position + Vector2(0.0, 2.0), sign_r.size), 14.5, Color("#e5cca5"))
		h.inkbox(sign_r, PAPER_PAGE, 14, Color("#e2c596"), 2)
		h.text_at(grp_name, Vector2(cx - 5.0, sign_cy - 1.0), 19, INK, 730, 114.0)
		h.symbol("next", Vector2(sign_r.end.x - 13.0, sign_cy), 5.2, CARAMEL)

	# 6. 四颗立体收集糖豆（加深凹槽阴影对比度，在手机屏上一眼可读收集进度）
	var bean_y: float = y0 + 235.5
	for b_i in 4:
		var bx: float = cx + (float(b_i) - 1.5) * 27.0
		var got: bool = b_i < earned_cnt
		if got:
			_draw_sugar_bean(h, Vector2(bx, bean_y), 8.2, MINT if is_done else acc, true, false)
		else:
			h.draw_circle(Vector2(bx, bean_y + 1.2), 8.0, Color("#fffdf6"), true, -1.0, true)
			h.draw_circle(Vector2(bx, bean_y), 7.6, Color("#c7a677"), true, -1.0, true)
			h.draw_circle(Vector2(bx, bean_y + 1.0), 5.7, Color("#e3cca6"), true, -1.0, true)

	# 7. 小屋屋顶右上「玩故事」独立可点击立体按键（严格居中对齐 play_hut 固定热区）
	if has_play:
		var badge_c: Vector2 = play_r.get_center() + Vector2(0.0, 2.5 if play_pressed else 0.0)
		var story_cleared: bool = bool(v.story_done(grp))
		_draw_hut_story_badge(h, badge_c, story_cleared, play_pressed)


func _draw_hut_story_badge(h, c: Vector2, cleared: bool, pressed: bool) -> void:
	# 精致独立可点击立体小按键（56×48 严格居中落于 60×60 play_hut 热区内）：
	# 常态与组页「玩故事」统一暖奶油按键语汇，已通关转清爽薄荷勋章并内嵌暖金星，避免高饱和抢主焦与角外气泡感
	var badge_r: Rect2 = h.center(c.x, c.y, 56.0, 48.0)
	var face_col: Color = Color("#e4fbf4") if cleared else CREAM_HI
	var rim_col: Color = MINT if cleared else Color("#e4ae60")
	var base_col: Color = Color("#149280") if cleared else Color("#c68b48")
	var icon_col: Color = Color("#0d7466") if cleared else BROWN
	var txt_col: Color = Color("#0d7466") if cleared else INK
	var depth: float = 1.6 if pressed else 4.2

	_draw_round_poly(h, Rect2(badge_r.position + Vector2(1.8, depth + 2.4), badge_r.size), 15.0, Color(0.32, 0.16, 0.08, 0.22))
	_draw_round_poly(h, Rect2(badge_r.position + Vector2(1.0, depth), badge_r.size), 15.0, base_col)
	h.inkbox(badge_r, face_col, 15, rim_col, 2)
	_draw_capsule(h, Vector2(badge_r.position.x + 14.0, badge_r.position.y + 4.5), Vector2(badge_r.end.x - 14.0, badge_r.position.y + 4.5), 2.4, GLOSS_BAND)
	h.draw_circle(Vector2(badge_r.position.x + 9.5, badge_r.position.y + 5.8), 1.7, GLOSS_DOT, true, -1.0, true)

	# 上半拼图图形（已通关时与内嵌金星并排均衡排布，零角外浮泡）
	var icon_c: Vector2 = Vector2(c.x - 7.0 if cleared else c.x, c.y - 7.5)
	_draw_nav_puzzle_icon(h, icon_c, 11.6 if cleared else 12.6, icon_col, face_col)
	if cleared:
		var sp: Vector2 = Vector2(c.x + 12.5, c.y - 8.0)
		h.emblem(sp + Vector2(0.0, 0.9), 6.2, HONEY_DEEP, "star")
		h.emblem(sp, 6.2, HONEY, "star")
		h.draw_circle(sp + Vector2(-1.6, -2.0), 1.4, GLOSS_DOT, true, -1.0, true)

	# 下半居中清晰「玩故事」圆体文字（稳收章面内，保持独立可点击入口辨识度）
	h.text_at("玩故事", Vector2(c.x, c.y + 12.2), 14, txt_col, 880, 48.0)


func _paint_path_beans(h, sheet: int, z: int, suggest_grp: int, tone: Color, foot_y: float, t: float, motion: bool) -> void:
	# 2 段清晰滑块页码标尺：移除重复小箭头与 5+5 微型杂点，拉宽与下排小屋的底部留白
	var tray_r: Rect2 = h.center(640.0, foot_y, 172.0, 32.0)
	_draw_pager_track(h, tray_r)

	var sug_sheet: int = -1
	if suggest_grp >= z * 10 and suggest_grp < z * 10 + 10:
		sug_sheet = 0 if (suggest_grp - z * 10) < 5 else 1

	var cur_col: Color = tone.darkened(0.12) if tone.get_luminance() > 0.72 else tone
	for k in 2:
		var cap_cx: float = 640.0 + (float(k) - 0.5) * 76.0
		var is_cur: bool = k == sheet
		if is_cur:
			var cap_r: Rect2 = h.center(cap_cx, foot_y, 68.0, 20.0)
			var pulse: float = (sin(t * 3.4) * 0.5 + 0.5) if motion else 0.72
			_draw_rrect_outline(h, cap_r.grow(2.5), 12.5, Color(HONEY, 0.30 + 0.24 * pulse), 2.6)
			_draw_round_poly(h, Rect2(cap_r.position + Vector2(0.0, 2.2), cap_r.size), 10.0, cur_col.darkened(0.26))
			h.inkbox(cap_r, cur_col, 10, CREAM_HI, 2)
			_draw_capsule(h, Vector2(cap_r.position.x + 14.0, cap_r.position.y + 4.5), Vector2(cap_r.end.x - 14.0, cap_r.position.y + 4.5), 2.2, GLOSS_BAND)
		else:
			var idle_r: Rect2 = h.center(cap_cx, foot_y, 58.0, 14.0)
			var idle_fill: Color = Color("#ecd9b8") if k == sug_sheet else Color("#e6d5b7")
			var idle_rim: Color = HONEY if k == sug_sheet else Color("#d9c39e")
			h.inkbox(idle_r, idle_fill, 7, idle_rim, 2 if k == sug_sheet else 1)


# ==============================================================================
# 第三页：group（本组四枚字玩具游乐场 + 顺序讲读气泡）
# 底层由3D圆鼓展台与奶油踏石承托，去除违和的扁平半透绿椭圆色块，保留透气草坡。
# ==============================================================================

func _paint_group(h, g, v) -> void:
	var t: float = float(h.time)
	var motion: bool = bool(g.state.motion)
	var areas_count: int = int(v.areas.size())
	var groups_count: int = int(v.groups.size())
	var cards_count: int = int(v.cards.size())
	var z: int = clampi(int(v.zone), 0, maxi(0, areas_count - 1))
	var grp: int = clampi(int(v.group), 0, maxi(0, groups_count - 1))
	var tone: Color = v.tone(z) if areas_count > 0 else CORAL
	var acc: Color = v.accent(z) if areas_count > 0 else HONEY
	var grp_name: String = _group_name(v, grp)
	var suggest_idx: int = int(v.suggest)
	var story: int = int(v.story)
	var foot_y: float = 642.0 + float(g.layout.foot_shift)

	# 顶部标题：本组故事名
	_paint_header(h, g, grp_name, tone, acc)

	# 收集4枚玩具热区（展台间路径由底层3D奶油踏石自然承托，彻底根除顶层白线穿切3D圆鼓展台）
	var rects: Array = []
	for i in 4:
		var def_x: float = 264.0 + float(i) * 250.0
		var def_y: float = 308.0 if (i % 2 == 0) else 362.0
		var r: Rect2 = _safe_rect(v, "bud" + str(i), h.center(def_x, def_y, 211.0, 296.0))
		rects.append(r)

	# 空中轻星光氛围点缀（不叠半透明块破坏真实地貌，不压3D展台）
	_paint_group_meadow(h, t, motion)

	# 绘制四枚立体字玩具：组内四字全部获得时关闭单字多余引导，听故事时先绘配角卡再置顶聚焦卡
	var earned_cnt: int = clampi(int(v.total(grp)), 0, 4)
	var all_earned: bool = earned_cnt >= 4
	var story_on: bool = story >= 0 and story < 4
	if story_on:
		for i in 4:
			if i == story:
				continue
			var ch_idx: int = grp * 4 + i
			if ch_idx < 0 or ch_idx >= cards_count:
				continue
			var r: Rect2 = rects[i]
			var pressed: bool = str(g.pressed) == ("bud" + str(i))
			var is_sug: bool = (not all_earned) and (ch_idx == suggest_idx)
			_paint_bud(h, v, r, ch_idx, i, tone, acc, pressed, is_sug, false, true, story, t, motion)
		var cur_idx: int = grp * 4 + story
		if cur_idx >= 0 and cur_idx < cards_count:
			var cur_r: Rect2 = rects[story]
			var cur_pressed: bool = str(g.pressed) == ("bud" + str(story))
			var cur_sug: bool = (not all_earned) and (cur_idx == suggest_idx)
			_paint_bud(h, v, cur_r, cur_idx, story, tone, acc, cur_pressed, cur_sug, true, true, story, t, motion)
	else:
		for i in 4:
			var ch_idx: int = grp * 4 + i
			if ch_idx < 0 or ch_idx >= cards_count:
				continue
			var r: Rect2 = rects[i]
			var pressed: bool = str(g.pressed) == ("bud" + str(i))
			var is_sug: bool = (not all_earned) and (ch_idx == suggest_idx)
			_paint_bud(h, v, r, ch_idx, i, tone, acc, pressed, is_sug, false, false, story, t, motion)

	# 正在讲读时：在安全区内绘制水平跟随、尖角回指当前卡的紧凑短句气泡
	if story_on:
		var s_idx: int = grp * 4 + story
		if s_idx >= 0 and s_idx < cards_count:
			var active_r: Rect2 = rects[story]
			_paint_story_bubble(h, g, v, s_idx, active_r.get_center().x, foot_y, tone, t, motion)
		# 底栏正中紧凑4颗讲读节奏轨道（与 world/path 统一高度 32，避开左右按钮）
		var tray_r: Rect2 = h.center(640.0, foot_y, 168.0, 32.0)
		_draw_pager_track(h, tray_r)
		_draw_capsule(h, Vector2(640.0 - 1.5 * 34.0, foot_y), Vector2(640.0 + 1.5 * 34.0, foot_y), 3.5, Color("#ead8b8"))
		for k in 4:
			var bp: Vector2 = Vector2(640.0 + (float(k) - 1.5) * 34.0, foot_y)
			var active_b: bool = k == story
			var passed_b: bool = k < story
			if active_b:
				_draw_sugar_bean(h, bp, 9.2, CORAL, true, false)
			elif passed_b:
				_draw_sugar_bean(h, bp, 6.2, MINT, true, false)
			else:
				h.draw_circle(bp, 4.4, Color("#d4b98d"), true, -1.0, true)
		# 讲读态右侧「去认字/去投递」仅在第 4 句柔和金晕预告衔接，第 1~3 句保持清爽无杂绿边
		if story == 3 and g.controls.has("trip_next"):
			var next_entry_s: Array = g.controls["trip_next"]
			if next_entry_s.size() > 0 and next_entry_s[0] is Rect2:
				var next_rs: Rect2 = next_entry_s[0]
				var next_rads: float = next_rs.size.y * 0.5
				var end_pulse: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.72
				_draw_rrect_outline(h, next_rs.grow(4.0), next_rads + 4.0, Color(HONEY, 0.44 + 0.28 * end_pulse), 4.0)
				_draw_rrect_outline(h, next_rs.grow(1.5), next_rads + 1.5, Color(CORAL, 0.40), 2.2)
				h.sparkle(Vector2(next_rs.end.x + 8.0, next_rs.position.y + 2.0), 6.4 + 1.8 * end_pulse, HONEY)
	else:
		var is_done: bool = bool(v.delivered(grp))
		var pulse_btn: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.76
		# 底栏正中「玩故事」保持干净次入口：通关后在按钮顶沿居中点缀对称荣誉金星冠，避免右上角气泡误导为未读提醒
		if g.controls.has("trip_story_play"):
			var play_entry: Array = g.controls["trip_story_play"]
			if play_entry.size() > 0 and play_entry[0] is Rect2:
				var play_r: Rect2 = play_entry[0]
				var story_done_now: bool = bool(v.story_done(grp))
				if story_done_now:
					_draw_story_done_crest(h, play_r)
		else:
			var tip: String = "集齐啦，去投递吧" if (all_earned and not is_done) else ("点字宝宝再玩玩" if is_done else "选一个字宝宝玩")
			h.foot(tip, 642.0)
		# 四字集齐待投递时给「去投递」按钮补唯一主指引（柔和金光晕 + 全站统一的珊瑚红 ▼ 与右肩星芒）
		if all_earned and not is_done and g.controls.has("trip_next"):
			var next_entry: Array = g.controls["trip_next"]
			if next_entry.size() > 0 and next_entry[0] is Rect2:
				var next_r: Rect2 = next_entry[0]
				var next_rad: float = next_r.size.y * 0.5
				_draw_rrect_outline(h, next_r.grow(5.5), next_rad + 5.5, Color(HONEY, 0.44 + 0.34 * pulse_btn), 5.5)
				_draw_guide_pointer(h, Vector2(next_r.get_center().x, next_r.position.y - 3.0), CORAL, t, motion)
				h.sparkle(Vector2(next_r.end.x + 9.0, next_r.position.y - 3.0), 7.8 + 2.2 * pulse_btn, HONEY)


func _paint_group_meadow(h, t: float, motion: bool) -> void:
	# 空中漂浮微光点增添童趣氛围（踏石路径由底层3D舞台绘制，遮挡层次真实干净）
	for i in 4:
		var phase: float = float(i) * 1.7
		var sx: float = 230.0 + float(i) * 265.0 + (sin(t * 1.4 + phase) * 8.0 if motion else 0.0)
		var sy: float = 148.0 + float(i % 2) * 34.0 + (cos(t * 1.8 + phase) * 5.0 if motion else 0.0)
		h.sparkle(Vector2(sx, sy), 6.5 + (sin(t * 2.8 + phase) * 2.0 if motion else 0.0), Color(CREAM_HI, 0.78))


func _paint_bud(h, v, r: Rect2, ch_idx: int, slot: int, tone: Color, acc: Color, pressed: bool, is_sug: bool, is_story_now: bool, story_on: bool, story_idx: int, t: float, motion: bool) -> void:
	var card: Dictionary = v.cards[ch_idx]
	var ch: String = str(card.get("c", ""))
	var is_earned: bool = bool(v.earned(ch_idx))
	var illus_tex: Texture2D = _safe_illustration(v, ch_idx)
	var cx: float = r.get_center().x
	var press_y: float = 5.0 if pressed else 0.0

	# 与底层3D圆鼓展台的柔和接触暗影（听故事态与3D底座共享抬升，顺应左上主光微向右下偏移）
	var story_tight: float = _story_tight_lift(h) if story_on else 0.0
	var story_lift: float = _story_slot_lift(slot, is_story_now, story_tight) if story_on else 0.0
	if story_on:
		var sh_y: float = r.end.y - 23.0 + story_lift + press_y * 0.5
		_draw_ellipse(h, Vector2(cx + 6.0, sh_y + 2.5), 84.0 if is_story_now else 68.0, 10.5 if is_story_now else 8.5, SHADOW_SOFT, 20)
		_draw_ellipse(h, Vector2(cx + 2.0, sh_y), 70.0 if is_story_now else 56.0, 7.2 if is_story_now else 6.2, SHADOW_WARM, 20)
	else:
		# 常规选字态：推荐字底座叠加暖金聚光盘，所有字卡配双层顺光桌面接触影
		if is_sug:
			var sug_base_p: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.78
			_draw_ellipse(h, Vector2(cx, r.end.y - 21.0 + press_y * 0.5), 90.0, 13.5, Color(HONEY, 0.36 + 0.16 * sug_base_p), 24)
			_draw_ellipse(h, Vector2(cx, r.end.y - 22.0 + press_y * 0.5), 81.0, 9.8, Color(CREAM_HI, 0.44 + 0.14 * sug_base_p), 24)
		_draw_ellipse(h, Vector2(cx + 8.0, r.end.y - 20.5 + press_y * 0.5), 86.0 if is_sug else 80.0, 12.0, Color(0.32, 0.16, 0.08, 0.16), 22)
		_draw_ellipse(h, Vector2(cx + 2.5, r.end.y - 23.5 + press_y * 0.5), 74.0 if is_sug else 69.0, 8.2, Color(0.28, 0.14, 0.06, 0.30), 22)

	# ------------------------------------------------------------------
	# 状态 A：听故事・当前讲读聚焦大绘本卡（256×264，内 232×174 严格4:3，与 168 邻卡净距 >=38px）
	# ------------------------------------------------------------------
	if is_story_now:
		# 稳坐 3D 圆台去除垂直弹跳，高亮仅作慢速轻柔呼吸且保持高底限，任意静帧皆清晰稳定
		var body_bot: float = r.end.y - 26.0 + story_lift + press_y
		var body_r: Rect2 = Rect2(cx - 128.0, body_bot - 264.0, 256.0, 264.0)
		var sp: float = (sin(t * 2.4) * 0.5 + 0.5) if motion else 0.78

		# 顺应左上主光的柔和右下斜投暖影（纯几何圆角绘制，不污染 inkbox 缓存）
		_draw_round_poly(h, Rect2(body_r.position + Vector2(5.5, 10.5), body_r.size), 25.0, Color(0.36, 0.18, 0.10, 0.15))

		# 多层稳定暖金绘本聚光外晕（外扩收至 6px，与邻卡保留 >=28px 呼吸净缝，不污染 inkbox 缓存）
		_draw_rrect_outline(h, body_r.grow(6.0), 30.0, Color(HONEY, 0.34 + 0.10 * sp), 6.5)
		_draw_rrect_outline(h, body_r.grow(3.0), 27.5, Color(HONEY, 0.80 + 0.14 * sp), 4.5)
		_draw_rrect_outline(h, body_r.grow(0.8), 25.5, Color(CORAL, 0.56 + 0.12 * sp), 2.6)

		# 顶部精装珊瑚糖果弧檐与左上顺光亮斑（不向左右外探避免逼近邻卡）
		_draw_ellipse(h, Vector2(cx, body_r.position.y + 2.0), 62.0, 12.0, CORAL.darkened(0.24), 20)
		_draw_ellipse(h, Vector2(cx, body_r.position.y - 1.0), 59.0, 10.0, CORAL, 20)
		_draw_capsule(h, Vector2(cx - 24.0, body_r.position.y - 5.0), Vector2(cx + 16.0, body_r.position.y - 5.0), 3.4, GLOSS_BAND)
		h.draw_circle(Vector2(cx - 30.0, body_r.position.y - 4.0), 2.4, GLOSS_DOT, true, -1.0, true)
		h.sparkle(Vector2(body_r.position.x + 22.0, body_r.position.y - 8.0), 6.8 + 1.2 * sp, HONEY)
		h.sparkle(Vector2(body_r.end.x - 22.0, body_r.position.y - 8.0), 6.2 + 1.0 * sp, CREAM_HI)

		# 立体精装玩具厚壳（暖焦糖厚壁 + 亮奶油正面 + 珊瑚框 + 左上顺光高光带 + 右下轻暖背光边）
		var box_depth: float = 3.0 if pressed else 8.5
		h.inkbox(Rect2(body_r.position + Vector2(1.5, box_depth), body_r.size), Color("#dfa872"), 25, Color.TRANSPARENT, 0, true)
		h.inkbox(body_r, CREAM_HI, 25, CORAL, 3, false)
		_draw_rrect_outline(h, body_r.grow(-3.5), 22.0, Color(1.0, 0.96, 0.86, 0.65), 1.8)
		_draw_capsule(h, Vector2(body_r.position.x + 24.0, body_r.position.y + 6.5), Vector2(body_r.end.x - 36.0, body_r.position.y + 6.5), 4.2, GLOSS_BAND)
		_draw_capsule(h, Vector2(body_r.position.x + 15.0, body_r.position.y + 7.2), Vector2(body_r.position.x + 21.0, body_r.position.y + 7.2), 3.6, GLOSS_DOT)

		# 严格 4:3 大绘本画窗（236×178 外框 / 232×174 净图，增加精装微凹暖框与底沿亮丝）
		var dome_r: Rect2 = Rect2(body_r.position.x + 10.0, body_r.position.y + 10.0, 236.0, 178.0)
		if illus_tex != null:
			var art_r: Rect2 = Rect2(dome_r.position.x + 2.0, dome_r.position.y + 2.0, 232.0, 174.0)
			h.inkbox(dome_r, Color("#f2d7aa"), 17)
			_draw_rounded_illustration(h, illus_tex, art_r, 16.0, WHITE)
			_draw_rrect_outline(h, art_r, 16.0, HONEY.lerp(CREAM, 0.32), 2.6)
			_draw_capsule(h, Vector2(art_r.position.x + 20.0, art_r.position.y + 5.0), Vector2(art_r.end.x - 24.0, art_r.position.y + 5.0), 2.8, Color(1.0, 0.99, 0.96, 0.28))
			_draw_capsule(h, Vector2(art_r.position.x + 26.0, art_r.end.y + 1.2), Vector2(art_r.end.x - 26.0, art_r.end.y + 1.2), 1.8, Color(1.0, 0.99, 0.96, 0.58))
		else:
			h.inkbox(dome_r, Color("#fff4cf"), 18, Color("#efe0be"), 2)
			h.draw_circle(dome_r.get_center(), 64.0, Color(WHITE, 0.72), true, -1.0, true)
			h.draw_circle(dome_r.get_center(), 44.0, Color(CREAM, 0.76), true, -1.0, true)
			_draw_tex_fit(h, v.icon(ch_idx), h.center(cx, dome_r.get_center().y - 2.0, 142.0, 142.0))
			_draw_capsule(h, Vector2(dome_r.position.x + 20.0, dome_r.position.y + 8.5), Vector2(dome_r.position.x + 68.0, dome_r.position.y + 8.5), 3.8, Color(WHITE, 0.56))

		# 下方饱满立体大字枕（58px 高配 50px 珊瑚红大字 + 两侧稳态声波弧，舒展零拥挤）
		var char_r: Rect2 = Rect2(body_r.position.x + 16.0, dome_r.end.y + 7.0, body_r.size.x - 32.0, 58.0)
		h.inkbox(Rect2(char_r.position + Vector2(0.0, 2.2), char_r.size), Color("#ebd0a2"), 17)
		h.inkbox(char_r, PAPER_PAGE, 17, HONEY, 2)
		var char_cy: float = char_r.get_center().y
		for side in [-1.0, 1.0]:
			var s_dir: float = float(side)
			var wc: Vector2 = Vector2(cx + s_dir * 60.0, char_cy)
			var a0: float = -0.58 if s_dir > 0.0 else (PI - 0.58)
			var a1: float = 0.58 if s_dir > 0.0 else (PI + 0.58)
			h.draw_arc(wc, 9.5 + 1.4 * sp, a0, a1, 12, Color(CORAL, 0.92), 3.2, true)
			h.draw_arc(wc, 15.5 + 2.0 * sp, a0, a1, 12, Color(HONEY_DEEP, 0.78), 2.8, true)
		h.text_at(ch, Vector2(cx, char_cy - 1.0), 50, CORAL, 730, 108.0)

		if is_earned:
			_draw_check_medal(h, Vector2(body_r.end.x - 3.0, body_r.position.y + 4.0), 17.0, t, motion)
		return

	# ------------------------------------------------------------------
	# 状态 B：听故事・非当前配角卡（168×218，内 148×111 严格4:3，区分已读清亮彩色与待读柔雾）
	# ------------------------------------------------------------------
	if story_on:
		var is_passed: bool = slot < story_idx
		var body_bot: float = r.end.y - 20.0 + story_lift + press_y
		var body_r: Rect2 = Rect2(cx - 84.0, body_bot - 218.0, 168.0, 218.0)
		var cap_soft: Color = HONEY.lerp(tone, 0.34) if is_passed else tone.lerp(CREAM_WARM, 0.44)
		var rim_soft: Color = HONEY.lerp(CREAM_WARM, 0.22) if is_passed else tone.lerp(CREAM_WARM, 0.40)
		var fill_soft: Color = Color("#fff7e2") if is_passed else Color("#f8eed8")
		var wall_soft: Color = Color("#dcb680") if is_passed else Color("#d8bb92")

		_draw_round_poly(h, Rect2(body_r.position + Vector2(4.0, 7.5), body_r.size), 23.0, Color(0.36, 0.18, 0.10, 0.11))
		_draw_ellipse(h, Vector2(cx, body_r.position.y + 2.0), 52.0, 11.0, cap_soft.darkened(0.20), 18)
		_draw_ellipse(h, Vector2(cx, body_r.position.y - 0.5), 50.0, 9.5, cap_soft, 18)
		_draw_capsule(h, Vector2(cx - 19.0, body_r.position.y - 4.5), Vector2(cx + 13.0, body_r.position.y - 4.5), 2.8, GLOSS_BAND)
		var p_depth: float = 2.5 if pressed else 6.5
		h.inkbox(Rect2(body_r.position + Vector2(1.0, p_depth), body_r.size), wall_soft, 23, Color.TRANSPARENT, 0, true)
		h.inkbox(body_r, fill_soft, 23, rim_soft, 3, false)
		_draw_capsule(h, Vector2(body_r.position.x + 18.0, body_r.position.y + 5.5), Vector2(body_r.end.x - 28.0, body_r.position.y + 5.5), 3.4, Color(1.0, 0.99, 0.95, 0.34 if is_passed else 0.24))

		# 严格 4:3 绘本画窗：已读卡去灰蒙层显明快彩色强化成就感，未读卡保留柔和暖奶油薄雾退居配角
		var dome_r: Rect2 = Rect2(body_r.position.x + 8.0, body_r.position.y + 9.0, 152.0, 115.0)
		if illus_tex != null:
			var art_r: Rect2 = Rect2(dome_r.position.x + 2.0, dome_r.position.y + 2.0, 148.0, 111.0)
			if is_passed:
				_draw_rounded_illustration(h, illus_tex, art_r, 13.0, Color(1.0, 0.995, 0.98, 0.98))
				_draw_round_poly(h, art_r, 13.0, Color(1.0, 0.98, 0.92, 0.08))
				_draw_rrect_outline(h, art_r, 13.0, HONEY.lerp(CREAM_WARM, 0.35), 2.2)
			else:
				_draw_rounded_illustration(h, illus_tex, art_r, 13.0, Color(1.0, 0.99, 0.96, 0.92))
				_draw_round_poly(h, art_r, 13.0, Color(1.0, 0.97, 0.90, 0.22))
				_draw_rrect_outline(h, art_r, 13.0, Color("#e8d9bd"), 2.0)
		else:
			h.inkbox(dome_r, Color("#fbf2dc") if is_passed else Color("#f5ebd4"), 15, Color("#ecd8b4") if is_passed else Color("#e8d9bd"), 2)
			_draw_tex_fit(h, v.icon(ch_idx), h.center(cx, dome_r.get_center().y - 1.0, 88.0, 88.0), Color(1.0, 0.99, 0.96, 0.92 if is_passed else 0.76))

		# 完整保留清晰大字（已读暖深棕、待读柔和可可棕，与聚焦卡珊瑚红拉开清晰三态层次）
		var char_r: Rect2 = Rect2(body_r.position.x + 12.0, dome_r.end.y + 7.0, body_r.size.x - 24.0, 75.0)
		h.inkbox(char_r, PAPER_PAGE if is_passed else Color("#faf1dd"), 15, Color("#eed7ac") if is_passed else Color("#eadbc0"), 2)
		h.text_at(ch, char_r.get_center() + Vector2(0.0, -1.0), 50, Color("#684336") if is_passed else Color("#7d5846"), 730, 96.0)

		# 已讲完一幕在左上外角骑角点一枚饱满立体金星徽章（外收避让 4:3 绘本画窗圆角）
		if is_passed:
			var done_p: Vector2 = Vector2(body_r.position.x + 1.0, body_r.position.y + 1.0)
			h.draw_circle(done_p + Vector2(1.0, 2.8), 12.5, SHADOW_WARM, true, -1.0, true)
			h.draw_circle(done_p + Vector2(0.0, 1.6), 12.5, HONEY_DEEP, true, -1.0, true)
			h.draw_circle(done_p, 12.5, CREAM_HI, true, -1.0, true)
			h.draw_circle(done_p, 12.5, HONEY, false, 2.2, true)
			h.emblem(done_p + Vector2(0.0, 0.7), 8.2, HONEY_DEEP, "star")
			h.emblem(done_p, 8.2, HONEY, "star")
			h.draw_circle(done_p + Vector2(-3.0, -3.2), 2.0, GLOSS_DOT, true, -1.0, true)
		if is_earned:
			_draw_check_medal(h, Vector2(body_r.end.x - 2.0, body_r.position.y + 3.0), 14.5, t, false)
		return

	# ------------------------------------------------------------------
	# 状态 C：常规选字态（推荐卡 212×246 微抬聚焦，常规卡 204×244，立体厚壁 + 严格4:3精装绘本窗）
	# ------------------------------------------------------------------
	var card_w: float = 212.0 if is_sug else 204.0
	var card_h: float = 246.0 if is_sug else 244.0
	var body_bot: float = r.end.y - (21.0 if (is_sug and not pressed) else 18.0) + press_y
	var body_r: Rect2 = Rect2(cx - card_w * 0.5, body_bot - card_h, card_w, card_h)

	# 推荐引导双层高对比暖金珊瑚呼吸光环（严守动态叠层内侧不穿切卡身）
	if is_sug:
		var pulse: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.78
		_draw_rrect_outline(h, body_r.grow(5.5), 30.5, Color(HONEY, 0.36 + 0.24 * pulse), 8.0)
		_draw_rrect_outline(h, body_r.grow(2.0), 27.5, Color(CORAL.lerp(HONEY, 0.32), 0.72 + 0.20 * pulse), 3.8)

	# 顶部糖果小弧檐饰（推荐卡改用高辨识珊瑚暖顶与其余卡拉开主次）
	var cap_col: Color = CORAL if is_sug else (MINT if is_earned else tone)
	var cap_rx: float = 68.0 if is_sug else 64.0
	_draw_ellipse(h, Vector2(cx, body_r.position.y + 2.0), cap_rx + 2.0, 14.5, cap_col.darkened(0.24), 20)
	_draw_ellipse(h, Vector2(cx, body_r.position.y - 1.0), cap_rx, 12.5, cap_col, 20)
	_draw_capsule(h, Vector2(cx - 26.0, body_r.position.y - 6.5), Vector2(cx + 26.0, body_r.position.y - 6.5), 3.8, GLOSS_BAND)

	# 3D 立体精装玩具厚壳（增强侧壁厚度与桌面阴影）
	var box_fill: Color = CREAM_HI if is_sug else CREAM
	var rim_col: Color = CORAL.lerp(HONEY, 0.26) if is_sug else (MINT if is_earned else tone.lightened(0.14))
	var side_col: Color = Color("#d28a2e") if is_sug else (Color("#179886") if is_earned else tone.lerp(CARAMEL_DARK, 0.54))
	_draw_plaque_shell(h, body_r, box_fill, rim_col, side_col, 26, 11.0 if is_sug else 9.5, pressed, true)

	# 上方严格 4:3 独立精装绘本大画窗（推荐 192×145 / 净图 188×141，常规 184×139 / 净图 180×135）
	var art_w: float = 188.0 if is_sug else 180.0
	var art_h: float = 141.0 if is_sug else 135.0
	var dome_r: Rect2 = Rect2(cx - (art_w + 4.0) * 0.5, body_r.position.y + 10.0, art_w + 4.0, art_h + 4.0)
	if illus_tex != null:
		var dome_well: Color = Color("#f2d7aa") if is_sug else (Color("#c9f0e7") if is_earned else Color("#ecd7b4"))
		h.inkbox(dome_r, dome_well, 16)
		var art_r: Rect2 = Rect2(dome_r.position.x + 2.0, dome_r.position.y + 2.0, art_w, art_h)
		_draw_rounded_illustration(h, illus_tex, art_r, 15.0, WHITE)
		_draw_rrect_outline(h, art_r, 15.0, HONEY.lerp(CREAM, 0.25) if is_sug else Color("#ebd6b0"), 2.4)
		_draw_capsule(h, Vector2(art_r.position.x + 18.0, art_r.position.y + 5.0), Vector2(art_r.end.x - 18.0, art_r.position.y + 5.0), 2.8, Color(1.0, 0.99, 0.96, 0.24))
		_draw_capsule(h, Vector2(art_r.position.x + 22.0, art_r.end.y + 1.0), Vector2(art_r.end.x - 22.0, art_r.end.y + 1.0), 1.6, Color(1.0, 0.99, 0.96, 0.52))
	else:
		h.inkbox(dome_r, tone.lightened(0.84), 22, Color("#efe0be"), 2)
		h.draw_circle(Vector2(cx, dome_r.get_center().y - 1.0), 50.0, Color(WHITE, 0.66), true, -1.0, true)
		h.draw_circle(Vector2(cx, dome_r.get_center().y - 1.0), 35.0, Color(CREAM, 0.70), true, -1.0, true)
		_draw_ellipse(h, Vector2(cx, dome_r.end.y - 15.0), 40.0, 8.5, SHADOW_SOFT, 18)
		_draw_tex_fit(h, v.icon(ch_idx), h.center(cx, dome_r.get_center().y - 3.0, 114.0, 112.0))
		_draw_capsule(h, Vector2(dome_r.position.x + 20.0, dome_r.position.y + 9.0), Vector2(dome_r.position.x + 62.0, dome_r.position.y + 9.0), 4.2, Color(WHITE, 0.58))

	# 下方立体软糖字枕（微凸琴键底托强化全卡可按质感）+ 柔和清楚圆体大字 + 推荐星饰/辅色铆钉
	var char_y: float = dome_r.end.y + 8.0
	var char_h: float = body_r.end.y - char_y - 11.0
	var char_r: Rect2 = Rect2(body_r.position.x + 14.0, char_y, body_r.size.x - 28.0, char_h)
	var char_rim: Color = CORAL.lerp(HONEY, 0.36) if is_sug else (Color("#7cdbc9") if is_earned else Color("#e5c493"))
	var char_base: Color = Color("#e7b972") if is_sug else (Color("#9edcd0") if is_earned else Color("#dfc08e"))
	_draw_round_poly(h, Rect2(char_r.position + Vector2(1.2, 3.6), char_r.size), 18.0, char_base)
	h.inkbox(char_r, PAPER_PAGE, 18, char_rim, 2)
	_draw_capsule(h, Vector2(char_r.position.x + 18.0, char_r.position.y + 4.0), Vector2(char_r.end.x - 18.0, char_r.position.y + 4.0), 1.8, GLOSS_BAND)
	var char_cy: float = char_r.get_center().y
	if is_sug:
		for side in [-1.0, 1.0]:
			var s_dir: float = float(side)
			var sp_dot: Vector2 = Vector2(cx + s_dir * 65.0, char_cy)
			h.emblem(sp_dot + Vector2(0.0, 0.8), 5.6, HONEY_DEEP, "star")
			h.emblem(sp_dot, 5.6, HONEY, "star")
	else:
		var rivet_col: Color = MINT if is_earned else acc
		for side in [-1.0, 1.0]:
			var s_dir: float = float(side)
			h.draw_circle(Vector2(cx + s_dir * 62.0, char_cy), 3.6, rivet_col, true, -1.0, true)
	h.text_at(ch, Vector2(cx, char_cy - 1.0), 60, INK, 730, 112.0)

	# 已得绿色立体勾徽章（外移骑角，绝不裁切4:3绘本画窗）
	if is_earned:
		_draw_check_medal(h, Vector2(body_r.end.x - 2.0, body_r.position.y + 3.0), 17.5, t, motion)

	# 推荐下一字清晰视觉引导（放大跳动珊瑚金指引箭标稳悬弧檐之上，绝不遮挡字卡）
	if is_sug:
		_draw_guide_pointer(h, Vector2(cx, body_r.position.y - 13.0), CORAL, t, motion, 1.22)
		var g_pulse: float = (sin(t * 3.6) * 0.5 + 0.5) if motion else 0.72
		h.sparkle(Vector2(cx - 38.0, body_r.position.y - 20.0), 7.5 + 2.2 * g_pulse, HONEY)
		h.sparkle(Vector2(cx + 38.0, body_r.position.y - 20.0), 7.0 + 1.8 * g_pulse, CREAM_HI)


func _story_tight_lift(h) -> float:
	if h != null and h.g != null and h.g.layout != null:
		return clampf(float(h.g.layout.foot_shift) * 0.65, -30.0, 0.0)
	return 0.0


func _story_slot_lift(slot: int, _is_story_now: bool, tight_lift: float) -> float:
	# 听故事态将奇偶卡统一拉齐到同一水平展台基线（高/低卡差 54px），消除聚焦切换跳动并稳含中心点击区
	var align_lift: float = -48.0 if (slot % 2 == 1) else 6.0
	return align_lift + tight_lift


func _measure_story_line(line_txt: String, target_ch: String, f_base: Font, f_hi: Font, font_sz: int) -> float:
	var n: int = line_txt.length()
	if n == 0:
		return 0.0
	if target_ch == "" or line_txt.find(target_ch) < 0:
		return f_base.get_string_size(line_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	var total_w: float = 0.0
	var i: int = 0
	while i < n:
		var is_hi: bool = line_txt.substr(i, 1) == target_ch
		var j: int = i + 1
		while j < n and (line_txt.substr(j, 1) == target_ch) == is_hi:
			j += 1
		var seg: String = line_txt.substr(i, j - i)
		var f_use: Font = f_hi if is_hi else f_base
		total_w += f_use.get_string_size(seg, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		i = j
	return total_w


func _draw_story_line(h, line_txt: String, target_ch: String, center_p: Vector2, font_sz: int, max_w: float) -> void:
	if line_txt == "":
		return
	var has_base: bool = (h.faces is Dictionary) and h.faces.has(730) and (h.faces[730] is Font)
	if not has_base:
		h.text_at(line_txt, center_p, font_sz, INK, 730, max_w)
		return
	var f_base: Font = h.faces[730] as Font
	var f_hi: Font = (h.faces[880] as Font) if (h.faces.has(880) and (h.faces[880] is Font)) else f_base
	var use_sz: int = maxi(14, font_sz)
	var total_w: float = _measure_story_line(line_txt, target_ch, f_base, f_hi, use_sz)
	if total_w > max_w and total_w > 1.0:
		use_sz = maxi(14, int(floorf(float(use_sz) * max_w / total_w)))
		total_w = _measure_story_line(line_txt, target_ch, f_base, f_hi, use_sz)
		while use_sz > 14 and total_w > max_w:
			use_sz -= 1
			total_w = _measure_story_line(line_txt, target_ch, f_base, f_hi, use_sz)
	var base_y: float = center_p.y + (f_base.get_ascent(use_sz) - f_base.get_descent(use_sz)) * 0.5
	var cur_x: float = center_p.x - total_w * 0.5
	if target_ch == "" or line_txt.find(target_ch) < 0:
		h.draw_string(f_base, Vector2(cur_x, base_y), line_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz, INK)
		return
	var n: int = line_txt.length()
	var i: int = 0
	var pad_h: float = float(use_sz) * 1.18
	while i < n:
		var is_hi: bool = line_txt.substr(i, 1) == target_ch
		var j: int = i + 1
		while j < n and (line_txt.substr(j, 1) == target_ch) == is_hi:
			j += 1
		var seg: String = line_txt.substr(i, j - i)
		var f_use: Font = f_hi if is_hi else f_base
		var seg_w: float = f_use.get_string_size(seg, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz).x
		if is_hi:
			# 柔和蜜黄底垫紧贴正在学的字，不插入额外字距，保持句子连续自然且不溢出内框
			var pad_r: Rect2 = Rect2(cur_x - 2.0, center_p.y - pad_h * 0.5, seg_w + 4.0, pad_h)
			_draw_round_poly(h, pad_r, 7.0, STORY_HI_PILL)
			h.draw_string(f_use, Vector2(cur_x, base_y), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz, STORY_HI_INK)
		else:
			h.draw_string(f_use, Vector2(cur_x, base_y), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz, INK)
		cur_x += seg_w
		i = j


func _paint_story_bubble(h, g, v, s_idx: int, target_x: float, foot_y: float, tone: Color, t: float, motion: bool) -> void:
	var card: Dictionary = v.cards[s_idx]
	var target_ch: String = str(card.get("c", ""))
	var line_txt: String = str(card.get("line", ""))
	if line_txt == "":
		line_txt = str(card.get("word", "")) + "　" + target_ch
	# 同步左下 3D 团子与右下 3D 邮筒站位，留足左右草地呼吸缝，杜绝首末句贴近团子或邮筒
	var safe_r: Rect2 = g.layout.safe
	var raw_helper_x: float = minf(150.0, maxf(106.0, safe_r.position.x + 56.0))
	var helper_x: float = maxf(raw_helper_x, minf(120.0, safe_r.position.x + 120.0))
	var mb_x: float = maxf(1136.0, minf(1188.0, safe_r.end.x - 44.0))
	var left_lim: float = maxf(228.0, helper_x + 114.0)
	var right_lim: float = minf(mb_x - 94.0, safe_r.end.x - 118.0)
	var avail_w: float = maxf(220.0, right_lim - left_lim)

	# 提升至 28px 圆体单行精确测宽（与目标字高亮同口径），确保全句舒展清晰且绝不溢出
	var base_font_sz: int = 28
	var txt_w: float = float(line_txt.length()) * 28.5
	if (h.faces is Dictionary) and h.faces.has(730) and (h.faces[730] is Font):
		var f_base: Font = h.faces[730] as Font
		var f_hi: Font = (h.faces[880] as Font) if (h.faces.has(880) and (h.faces[880] is Font)) else f_base
		var measured_w: float = _measure_story_line(line_txt, target_ch, f_base, f_hi, base_font_sz)
		if measured_w > 1.0:
			txt_w = measured_w
	var min_w: float = minf(256.0, avail_w)
	var max_w: float = minf(680.0, avail_w)
	var w: float = clampf(txt_w + 92.0, min_w, max_w)

	# 气泡水平跟随当前讲读卡，纵向与齐平展台底缘保持恒定清晰间距，远离底栏按钮
	var min_bx: float = left_lim + w * 0.5
	var max_bx: float = right_lim - w * 0.5
	var bx: float = (left_lim + right_lim) * 0.5 if min_bx > max_bx else clampf(target_x, min_bx, max_bx)

	var slot: int = clampi(int(v.story), 0, 3)
	var tight_lift: float = _story_tight_lift(h)
	var def_y: float = 308.0 if (slot % 2 == 0) else 362.0
	var active_r: Rect2 = _safe_rect(v, "bud" + str(slot), h.center(target_x, def_y, 211.0, 296.0))
	var cur_stand_bot: float = active_r.end.y - 20.0 + _story_slot_lift(slot, true, tight_lift) + 15.0
	var low_peer_r: Rect2 = _safe_rect(v, "bud1", h.center(514.0, 362.0, 211.0, 296.0))
	var low_peer_bot: float = low_peer_r.end.y - 20.0 + _story_slot_lift(1, false, tight_lift) + 15.0

	var bar_top: float = foot_y - 41.5
	for ctrl_id in ["trip_story", "trip_next"]:
		if g.controls.has(ctrl_id):
			var c_entry: Array = g.controls[ctrl_id]
			if c_entry.size() > 0 and c_entry[0] is Rect2:
				var c_rect: Rect2 = c_entry[0]
				bar_top = minf(bar_top, c_rect.position.y)
	var bar_clear_y: float = bar_top - 6.0

	var bubble_h: float = 56.0
	var bubble_rad: int = 28
	var bubble_depth: float = 5.0
	var tip_h: float = 13.0
	var min_by_cur: float = cur_stand_bot + 17.0 + tip_h + bubble_h * 0.5
	var min_by_peer: float = low_peer_bot + 15.0 + bubble_h * 0.5
	var min_by: float = maxf(min_by_cur, min_by_peer)
	var max_by: float = bar_clear_y - 18.0 - bubble_depth - bubble_h * 0.5
	var by: float = (min_by + max_by) * 0.5
	if min_by <= max_by:
		var ideal_by: float = cur_stand_bot + 19.0 + tip_h + bubble_h * 0.5
		by = clampf(ideal_by, min_by, max_by)
	var r: Rect2 = h.center(bx, by, w, bubble_h)

	# 顺应左上主光的柔和右下暖影 + 饱满立体短句气泡主体
	_draw_round_poly(h, Rect2(r.position + Vector2(3.5, 8.0), r.size), float(bubble_rad), Color(0.36, 0.18, 0.10, 0.14))
	_draw_gummy_box(h, r, CREAM_HI, HONEY, bubble_rad, bubble_depth, false, true)

	# 指向当前讲读卡正中的无缝蜜金尖角（严守直顶边范围内，与气泡蜜金描边和奶油内壁一体贯通）
	var tip_pad: float = float(bubble_rad) + 14.0
	var tip_x: float = clampf(target_x, r.position.x + tip_pad, r.end.x - tip_pad)
	var tip_l: Vector2 = Vector2(tip_x - 13.0, r.position.y + 1.5)
	var tip_top: Vector2 = Vector2(tip_x, r.position.y - tip_h)
	var tip_r: Vector2 = Vector2(tip_x + 13.0, r.position.y + 1.5)
	var tip_edge: Color = Color(HONEY_DEEP, 0.50)
	h.line([tip_l, tip_top, tip_r], tip_edge, 4.8, false)
	h.draw_circle(tip_top, 2.4, tip_edge, true, -1.0, true)
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x - 12.5, r.position.y + 3.2),
		Vector2(tip_x + 12.5, r.position.y + 3.2),
		tip_top
	]), HONEY)
	h.line([Vector2(tip_x - 11.5, r.position.y + 1.8), tip_top, Vector2(tip_x + 11.5, r.position.y + 1.8)], HONEY, 2.6, false)
	h.draw_circle(tip_top, 1.4, HONEY, true, -1.0, true)
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x - 9.4, r.position.y + 5.2),
		Vector2(tip_x + 9.4, r.position.y + 5.2),
		Vector2(tip_x, r.position.y - tip_h + 4.4)
	]), CREAM_HI)

	# 左侧非按钮朗读状态小喇叭（比例舒展、微幅轻柔呼吸，不伪装成可点凸钮）
	var sp_p: Vector2 = Vector2(r.position.x + 31.0, by)
	var sp_r: float = 16.5 + (sin(t * 3.2) * 0.6 if motion else 0.0)
	h.draw_circle(sp_p, sp_r, tone.lerp(CREAM_HI, 0.74), true, -1.0, true)
	h.draw_circle(sp_p, sp_r, Color(HONEY, 0.68), false, 1.8, true)
	h.symbol("speaker", sp_p, 12.2, CORAL)

	# 单行短句文案（连续居中排版并高亮当前正在学的字，严守气泡左右内距绝不溢出）
	var txt_max_w: float = maxf(60.0, w - 82.0)
	var txt_cx: float = r.position.x + 58.0 + txt_max_w * 0.5
	_draw_story_line(h, line_txt, target_ch, Vector2(txt_cx, by - 1.0), base_font_sz, txt_max_w)


# ==============================================================================
# 第四页：book（精装立体邮票册，150页×8枚=1200字）
# ==============================================================================

func _paint_book(h, g, v) -> void:
	var t: float = float(h.time)
	var motion: bool = bool(g.state.motion)
	var areas_count: int = int(v.areas.size())
	var groups_count: int = int(v.groups.size())
	var cards_count: int = int(v.cards.size())
	var book_page: int = clampi(int(v.book_page), 0, 149)
	var spread_zone: int = clampi(int(float(book_page) / 5.0 + 0.0001), 0, maxi(0, areas_count - 1))
	var page_in_zone: int = book_page % 5
	var tone: Color = v.tone(spread_zone) if areas_count > 0 else CORAL
	var acc: Color = v.accent(spread_zone) if areas_count > 0 else HONEY
	var area_name: String = _area_name(v, spread_zone)
	var focus_idx: int = int(v.focus)
	var bm: Dictionary = v.book_metrics()
	var cover_r: Rect2 = bm["cover"]
	var sc: float = float(bm["scale"])
	var foot_y: float = float(bm["foot_y"])
	var fallback_stamps: Array = bm["stamps"]

	# 顶部标题：当前区名搭配邮票册名（统一邮票设定，对齐已有语音）
	var header_title: String = (area_name + "　心愿邮票册") if area_name != "" else "心愿邮票册"
	_paint_header(h, g, header_title, tone, acc)

	# 1. 立体精装对开手账本本体（按可用纵高连续自适配，留足书底进度标尺与底栏呼吸草地）
	_paint_book_shell(h, v, cover_r, sc, book_page, tone, acc, groups_count)

	# 2. 左右页各2×2共8枚贴纸位（全局 index = book_page*8 + i）
	for i in 8:
		var idx: int = book_page * 8 + i
		if idx < 0 or idx >= cards_count:
			continue
		var col_i: int = i % 2
		var row_i: int = (i >> 1) % 2
		var is_right: bool = i >= 4
		var def_x: float = (781.0 if col_i == 0 else 991.0) if is_right else (289.0 if col_i == 0 else 499.0)
		var def_y: float = 246.0 if row_i == 0 else 455.0
		var fb_r: Rect2 = fallback_stamps[i] if i < fallback_stamps.size() else h.center(def_x, def_y, 184.0, 186.0)
		var r: Rect2 = _safe_rect(v, "stamp" + str(i), fb_r)
		var pressed: bool = str(g.pressed) == ("stamp" + str(i))
		var focused: bool = idx == focus_idx
		_paint_book_stamp(h, v, r, sc, idx, tone, acc, pressed, focused, t, motion)

	# 3. 书底居中只读五页进度标尺（清晰交代当前主题岛内第几页/共五页，与顶栏跨岛、底栏逐页自然区分）
	_paint_book_page_progress(h, v, cover_r, sc, spread_zone, page_in_zone, tone, foot_y, groups_count)

	# 4. 底部正中选中朗读条（严控宽度472px，安全嵌在左右翻页胶囊之间，带可点按压质感）
	var bar_pressed: bool = str(g.pressed) == "bar"
	_paint_book_reading_bar(h, v, focus_idx, tone, acc, foot_y, bar_pressed, t, motion)


func _paint_book_shell(h, v, cover_r: Rect2, sc: float, book_page: int, tone: Color, acc: Color, groups_count: int) -> void:
	# 桌面暖焦糖大投影（收紧纵向半轴，稳托书底且不压脏下方五页进度标尺）
	_draw_ellipse(h, Vector2(640.0, cover_r.end.y + 9.0 * sc), 484.0 * sc, 13.0 * sc, SHADOW_WARM, 36)
	_draw_ellipse(h, Vector2(640.0, cover_r.end.y + 10.5 * sc), 506.0 * sc, 16.5 * sc, SHADOW_SOFT, 36)

	# 精装硬壳封面（主题色厚底 + 暖奶白缝线边）
	_draw_gummy_box(h, cover_r, tone, CREAM_HI, 28, 10.0 * sc, false, false)

	# 左右书页厚度叠层（立体厚书感）
	h.inkbox(Rect2(cover_r.position.x + 12.0 * sc, cover_r.position.y + 10.0 * sc, cover_r.size.x - 24.0 * sc, cover_r.size.y - 18.0 * sc), PAPER_EDGE, 20)
	h.inkbox(Rect2(cover_r.position.x + 18.0 * sc, cover_r.position.y + 8.0 * sc, cover_r.size.x - 36.0 * sc, cover_r.size.y - 18.0 * sc), Color("#f6e9cf"), 18)

	# 左右两张亮奶油手账内页
	var page_y: float = cover_r.position.y + 6.0 * sc
	var page_h: float = cover_r.size.y - 18.0 * sc
	var page_w: float = (cover_r.size.x - 48.0 * sc) * 0.5 - 2.0 * sc
	var left_page: Rect2 = Rect2(640.0 - 2.0 * sc - page_w, page_y, page_w, page_h)
	var right_page: Rect2 = Rect2(640.0 + 2.0 * sc, page_y, page_w, page_h)
	h.inkbox(left_page, PAPER_PAGE, 16, Color("#edd8b8"), 2)
	h.inkbox(right_page, PAPER_PAGE, 16, Color("#edd8b8"), 2)

	# 左右书页底外角立体微卷书页角（严避下方邮票，与底部翻书按钮形成直觉呼应）
	_draw_book_page_corner(h, Vector2(left_page.position.x + 1.0, left_page.end.y - 1.0), 1.0, sc)
	_draw_book_page_corner(h, Vector2(right_page.end.x - 1.0, right_page.end.y - 1.0), -1.0, sc)

	# 中缝凹陷立体折影（三层半透暖影，绝非黑影）
	var spine_y: float = page_y + 2.0 * sc
	var spine_h: float = page_h - 4.0 * sc
	for band in 3:
		var bw: float = (28.0 - float(band) * 8.0) * sc
		var ba: float = 0.045 + float(band) * 0.04
		var bc: Color = Color(CARAMEL_DARK, ba)
		h.draw_rect(Rect2(640.0 - bw, spine_y, bw, spine_h), bc, true)
		h.draw_rect(Rect2(640.0, spine_y, bw, spine_h), bc, true)
	h.draw_line(Vector2(640.0, spine_y), Vector2(640.0, spine_y + spine_h), Color(CARAMEL_DARK, 0.46), 2.2, true)

	# 书脊底端轻巧短燕尾丝带书签（贴合书壳底沿收口，与下方五页进度标尺留足清晰绿草带）
	var rib_x: float = 640.0
	var rib_col: Color = BERRY if acc == tone else acc
	var rib_top: float = left_page.end.y - 2.0 * sc
	var rib_bot: float = cover_r.end.y + 13.0 * sc
	var rib_notch: float = rib_bot - 6.0 * sc
	var rib_hw: float = 9.0 * sc
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(rib_x - rib_hw, rib_top),
		Vector2(rib_x + rib_hw, rib_top),
		Vector2(rib_x + rib_hw, rib_bot),
		Vector2(rib_x, rib_notch),
		Vector2(rib_x - rib_hw, rib_bot)
	]), rib_col.darkened(0.22))
	var rib_in_hw: float = 7.6 * sc
	var rib_in_bot: float = rib_bot - 2.4 * sc
	var rib_in_notch: float = rib_notch - 2.0 * sc
	h.draw_colored_polygon(PackedVector2Array([
		Vector2(rib_x - rib_in_hw, rib_top),
		Vector2(rib_x + rib_in_hw, rib_top),
		Vector2(rib_x + rib_in_hw, rib_in_bot),
		Vector2(rib_x, rib_in_notch),
		Vector2(rib_x - rib_in_hw, rib_in_bot)
	]), rib_col)
	h.draw_line(
		Vector2(rib_x - 3.4 * sc, rib_top + 2.0 * sc),
		Vector2(rib_x - 3.4 * sc, rib_in_bot - 4.0 * sc),
		Color(1.0, 0.99, 0.96, 0.30),
		maxf(1.5, 1.8 * sc),
		true
	)

	# 4枚金奶油立体活页装订环
	for r_i in 4:
		var ry: float = cover_r.position.y + (74.0 + float(r_i) * 102.0) * sc
		var half_span: float = 13.0 * sc
		_draw_capsule(h, Vector2(640.0 - half_span, ry + 3.0 * sc), Vector2(640.0 + half_span, ry + 3.0 * sc), 8.5 * sc, SHADOW_WARM)
		_draw_capsule(h, Vector2(640.0 - half_span, ry), Vector2(640.0 + half_span, ry), 8.0 * sc, HONEY_DEEP)
		_draw_capsule(h, Vector2(640.0 - 12.0 * sc, ry - 1.0 * sc), Vector2(640.0 + 12.0 * sc, ry - 1.0 * sc), 6.0 * sc, HONEY)
		_draw_capsule(h, Vector2(640.0 - 8.0 * sc, ry - 2.5 * sc), Vector2(640.0 + 4.0 * sc, ry - 2.5 * sc), 2.5 * sc, CREAM_HI)

	# 左右页顶部本组小缎带标题与外角页码
	var rib_y: float = cover_r.position.y + 22.0 * sc
	var title_sz: int = clampi(int(roundf(17.0 * sc)), 15, 17)
	var num_sz: int = clampi(int(roundf(15.0 * sc)), 13, 15)
	for side in 2:
		var grp: int = book_page * 2 + side
		if grp < 0 or grp >= groups_count:
			continue
		var gx: float = 640.0 + (-246.0 if side == 0 else 246.0) * sc
		var gname: String = _group_name(v, grp)
		var gdone: bool = bool(v.delivered(grp))
		var rib_w: float = clampf(float(gname.length()) * 22.0 + 70.0, 128.0, 240.0) * sc
		var rib_r: Rect2 = h.center(gx, rib_y, rib_w, 25.0 * sc)
		h.inkbox(rib_r, tone.lightened(0.80), 12, tone.lightened(0.45), 1)
		h.text_at(gname, rib_r.get_center() + Vector2(0.0, -0.5), title_sz, BROWN, 880, rib_w - 42.0 * sc)
		if gdone:
			h.emblem(Vector2(rib_r.end.x - 14.0 * sc, rib_r.get_center().y), 6.8 * sc, HONEY, "star")
		var page_num: String = str(grp + 1)
		var px: float = 640.0 + (-436.0 if side == 0 else 436.0) * sc
		h.text_at(page_num, Vector2(px, rib_y), num_sz, PAPER_GHOST, 550, 44.0 * sc)


func _draw_book_page_corner(h, corner: Vector2, dir_x: float, sc: float) -> void:
	# 书页底外角微卷折角：沿内页圆角收口绝不外突，且与底部邮票留足安全净距
	var curl_s: float = 25.0 * sc
	var rr: float = 14.5
	var p_h: Vector2 = corner + Vector2(dir_x * curl_s, 0.0)
	var p_v: Vector2 = corner + Vector2(0.0, -curl_s)
	var arc_c: Vector2 = corner + Vector2(dir_x * rr, -rr)
	var under_pts: PackedVector2Array = PackedVector2Array()
	if dir_x > 0.0:
		under_pts.append(p_h)
		for k in 6:
			var ang: float = lerpf(PI * 0.5, PI, float(k) / 5.0)
			under_pts.append(arc_c + Vector2(cos(ang) * rr, sin(ang) * rr))
		under_pts.append(p_v)
	else:
		under_pts.append(p_v)
		for k in 6:
			var ang: float = lerpf(0.0, PI * 0.5, float(k) / 5.0)
			under_pts.append(arc_c + Vector2(cos(ang) * rr, sin(ang) * rr))
		under_pts.append(p_h)
	# 露出下层奶油纸页与柔和折影
	h.draw_colored_polygon(under_pts, Color("#e8d4b2"))
	var p_tip: Vector2 = corner + Vector2(dir_x * curl_s * 0.72, -curl_s * 0.72)
	var sh_pts: PackedVector2Array = PackedVector2Array([
		p_h,
		p_tip + Vector2(dir_x * 3.0 * sc, -3.0 * sc),
		p_v
	])
	h.draw_colored_polygon(sh_pts, SHADOW_SOFT)
	# 向上卷起的纸页翻角主体与暖焦糖折痕
	var flap_pts: PackedVector2Array = PackedVector2Array([p_h, p_tip, p_v])
	h.draw_colored_polygon(flap_pts, Color("#fff3d6"))
	var hi_tip: Vector2 = p_tip.lerp(p_h.lerp(p_v, 0.5), 0.28)
	h.draw_colored_polygon(PackedVector2Array([p_h, hi_tip, p_v]), CREAM_HI)
	h.draw_polyline(PackedVector2Array([p_h, p_tip, p_v]), Color("#d9b47e"), maxf(1.5, 1.8 * sc), true)
	h.draw_line(p_h.lerp(p_v, 0.12), p_h.lerp(p_v, 0.88), Color("#e6c99b"), maxf(1.2, 1.4 * sc), true)


func _paint_book_page_progress(h, v, cover_r: Rect2, sc: float, spread_zone: int, page_in_zone: int, tone: Color, foot_y: float, groups_count: int) -> void:
	# 复用全站只读滑轨标尺语言，在书底与朗读条之间的绿草带清晰展示当前岛内 5 跨页位置与收集状态（无额外点击热区）
	var cover_bot: float = cover_r.end.y + 10.0 * sc
	var bar_top: float = foot_y - 27.0
	var prog_y: float = minf((cover_bot + bar_top) * 0.5, cover_bot + 30.0)
	var tray_r: Rect2 = h.center(640.0, prog_y, 244.0, 26.0)
	_draw_pager_track(h, tray_r)

	var dot_x0: float = 542.0
	var dot_step: float = 33.0
	_draw_capsule(h, Vector2(dot_x0, prog_y), Vector2(dot_x0 + dot_step * 4.0, prog_y), 3.6, Color("#ead8b8"))

	var cur_col: Color = tone.darkened(0.14) if tone.get_luminance() > 0.68 else tone
	for k in 5:
		var bp: Vector2 = Vector2(dot_x0 + float(k) * dot_step, prog_y)
		if k == page_in_zone:
			h.draw_circle(bp, 10.6, Color(HONEY, 0.34), true, -1.0, true)
			_draw_sugar_bean(h, bp, 8.0, cur_col, true, false)
			continue
		var g0: int = spread_zone * 10 + k * 2
		var g1: int = g0 + 1
		var g0_ok: bool = g0 >= 0 and g0 < groups_count
		var g1_ok: bool = g1 >= 0 and g1 < groups_count
		var page_done: bool = g0_ok and g1_ok and bool(v.delivered(g0)) and bool(v.delivered(g1))
		var page_touched: bool = (g0_ok and (bool(v.delivered(g0)) or int(v.total(g0)) > 0)) or (g1_ok and (bool(v.delivered(g1)) or int(v.total(g1)) > 0))
		if page_done:
			h.draw_circle(bp, 5.2, MINT, true, -1.0, true)
			h.draw_circle(bp, 5.2, CREAM_HI, false, 1.3, true)
		elif page_touched:
			h.draw_circle(bp, 4.8, HONEY, true, -1.0, true)
			h.draw_circle(bp, 4.8, HONEY_DEEP, false, 1.2, true)
		else:
			h.draw_circle(bp, 3.8, Color("#d4b98d"), true, -1.0, true)

	h.draw_line(Vector2(697.0, prog_y - 6.5), Vector2(697.0, prog_y + 6.5), Color("#e2ca9f"), 1.6, true)
	var idx_label: String = "%d/5" % (page_in_zone + 1)
	h.text_at(idx_label, Vector2(728.0, prog_y - 0.5), 16, BROWN, 880, 48.0)


func _paint_book_stamp(h, v, r: Rect2, sc: float, idx: int, tone: Color, acc: Color, pressed: bool, focused: bool, t: float, motion: bool) -> void:
	var card: Dictionary = v.cards[idx]
	var ch: String = str(card.get("c", ""))
	var unlocked: bool = bool(v.earned(idx))
	var cx: float = r.get_center().x
	var pad: float = 6.0 * sc
	var lift: float = (-2.0 if focused else 0.0) + (3.5 if pressed else 0.0)
	var tile: Rect2 = Rect2(r.position.x + pad, r.position.y + pad + lift, r.size.x - pad * 2.0, r.size.y - pad * 2.0)

	if not unlocked:
		# 未得：纸面压痕凹槽 + 压印预告字（无冰冷锁头）
		var s_pad: float = 9.0 * sc
		var slot_r: Rect2 = Rect2(r.position.x + s_pad, r.position.y + s_pad, r.size.x - s_pad * 2.0, r.size.y - s_pad * 2.0)
		h.inkbox(Rect2(slot_r.position + Vector2(1.5, 2.0), slot_r.size), CREAM_HI, 18)
		h.inkbox(slot_r, PAPER_SLOT, 18, PAPER_INDENT, 2)
		_draw_dashed_rrect(h, slot_r.grow(-10.5 * sc), PAPER_INDENT, 2.0, 9.0 * sc)
		if focused:
			_draw_rrect_outline(h, slot_r.grow(3.0), 21.0, Color(CARAMEL, 0.52), 3.0)
		var cp: Vector2 = slot_r.get_center() + Vector2(0.0, 2.0 * sc)
		var lock_sz: int = clampi(int(roundf(66.0 * sc)), 54, 66)
		h.text_at(ch, cp + Vector2(1.6, 1.8), lock_sz, Color("#fffdf6"), 730, slot_r.size.x - 24.0 * sc)
		h.text_at(ch, cp, lock_sz, PAPER_GHOST, 730, slot_r.size.x - 24.0 * sc)
		return

	# 已得：细腻齿孔立体绘本邮票（选中态改用同形齿孔暖金发光底托，绝不横切齿孔边缘）
	var illus_tex: Texture2D = _safe_illustration(v, idx)
	var tooth_r: float = 3.4 * sc
	var tooth_step: float = 16.0 * sc
	var stamp_depth: float = 6.0 * sc
	if focused:
		var pulse: float = (sin(t * 3.6) * 0.5 + 0.5) if motion else 0.78
		var glow_outer: Color = PAPER_PAGE.lerp(HONEY, 0.40 + 0.16 * pulse)
		var glow_inner: Color = PAPER_PAGE.lerp(HONEY, 0.84 + 0.14 * pulse)
		h.stamp_glow(tile, glow_outer, 16, 4.6 * sc, stamp_depth, tooth_r, tooth_step, pressed)
		h.stamp_glow(tile, glow_inner, 16, 2.6 * sc, stamp_depth, tooth_r, tooth_step, pressed)

	var stamp_fill: Color = CREAM_HI if focused else CREAM
	var stamp_base: Color = Color("#e0be78") if focused else stamp_fill.darkened(0.24)
	h.stamp_box(tile, stamp_fill, CREAM_HI, stamp_base, 16, stamp_depth, tooth_r, tooth_step, pressed)

	var char_y: float = tile.end.y - 26.0 * sc
	if illus_tex != null:
		# 严格 4:3 绘本画窗（按实际邮票缩放等比计算，杜绝窄高屏偏移裁切）
		var art_pad_x: float = maxf(8.0, tile.size.x * 0.058)
		var max_art_w: float = tile.size.x - art_pad_x * 2.0
		var max_art_h: float = tile.size.y * 0.655
		var art_w: float = minf(max_art_w, max_art_h * (4.0 / 3.0))
		var art_h: float = art_w * 0.75
		var art_r: Rect2 = Rect2(cx - art_w * 0.5, tile.position.y + tile.size.y * 0.052, art_w, art_h)
		var pic_r: Rect2 = art_r.grow(-2.0)
		_draw_rounded_illustration(h, illus_tex, pic_r, 12.0 * sc, WHITE)
		_draw_rrect_outline(h, pic_r, 12.0 * sc, HONEY if focused else Color("#ebd6b0"), 2.6 if focused else 2.2)
		_draw_capsule(h, Vector2(pic_r.position.x + 15.0 * sc, pic_r.position.y + 4.5 * sc), Vector2(pic_r.end.x - 15.0 * sc, pic_r.position.y + 4.5 * sc), 2.5 * sc, Color(1.0, 0.99, 0.96, 0.22))
		char_y = (art_r.end.y + tile.end.y) * 0.5
		var ch_sz: int = clampi(int(roundf(40.0 * sc)), 34, 40)
		h.text_at(ch, Vector2(cx, char_y - 1.0), ch_sz, INK, 880, tile.size.x - 54.0 * sc)
		h.emblem(Vector2(tile.end.x - 20.0 * sc, char_y), 5.6 * sc, acc, "star")
		# 选中朗读态：左下内侧独立珊瑚红小喇叭圆章，对比度清晰且绝不挤占相邻邮票缝隙
		if focused:
			var sp_badge: Vector2 = Vector2(tile.position.x + 21.0 * sc, char_y)
			var sp_rad: float = 10.8 * sc
			h.draw_circle(sp_badge + Vector2(0.0, 1.6 * sc), sp_rad, CORAL.darkened(0.24), true, -1.0, true)
			h.draw_circle(sp_badge, sp_rad, CORAL, true, -1.0, true)
			h.draw_circle(sp_badge, sp_rad, CREAM_HI, false, 1.8, true)
			h.symbol("speaker", sp_badge, 6.2 * sc, WHITE)
	else:
		# 无图降级：沿用邮票装饰微珠 + 柔和光晕 + 立体小图标
		var pip_col: Color = HONEY if focused else tone.lightened(0.45)
		for side in [-1.0, 1.0]:
			var s_dir: float = float(side)
			h.draw_circle(Vector2(cx + s_dir * 66.0 * sc, tile.position.y + 8.0 * sc), 2.8 * sc, pip_col, true, -1.0, true)
			h.draw_circle(Vector2(cx + s_dir * 66.0 * sc, tile.end.y - 8.0 * sc), 2.8 * sc, pip_col, true, -1.0, true)
		var art_r: Rect2 = Rect2(tile.position.x + 12.0 * sc, tile.position.y + 11.0 * sc, tile.size.x - 24.0 * sc, 102.0 * sc)
		h.inkbox(art_r, tone.lightened(0.84), 14, HONEY if focused else Color("#f0dec0"), 2)
		h.draw_circle(art_r.get_center(), 36.0 * sc, Color(WHITE, 0.55), true, -1.0, true)
		_draw_ellipse(h, Vector2(cx, art_r.end.y - 11.0 * sc), 34.0 * sc, 7.0 * sc, SHADOW_SOFT, 16)
		var icon_tex: Texture2D = v.icon(idx)
		_draw_tex_fit(h, icon_tex, h.center(cx, art_r.get_center().y - 1.0, 94.0 * sc, 92.0 * sc))
		var ch_sz_fb: int = clampi(int(roundf(42.0 * sc)), 35, 42)
		h.text_at(ch, Vector2(cx, tile.end.y - 29.0 * sc), ch_sz_fb, INK, 880, tile.size.x - 40.0 * sc)
		h.emblem(Vector2(tile.end.x - 17.0 * sc, tile.position.y + 18.0 * sc), 6.2 * sc, acc, "star")
		if focused:
			var sp_fb: Vector2 = Vector2(tile.position.x + 19.0 * sc, tile.position.y + 18.0 * sc)
			h.draw_circle(sp_fb, 9.8 * sc, CORAL, true, -1.0, true)
			h.draw_circle(sp_fb, 9.8 * sc, CREAM_HI, false, 1.8, true)
			h.symbol("speaker", sp_fb, 5.6 * sc, WHITE)

	# 选中态右上外缘柔和星芒点缀（与 views.gd 实时星芒位置对齐）
	if focused:
		var sp_r: float = 7.5 + (sin(t * 4.2) * 1.8 if motion else 0.0)
		h.sparkle(Vector2(tile.end.x + 4.0, tile.position.y + 2.0), sp_r, HONEY)


func _paint_book_reading_bar(h, v, focus_idx: int, tone: Color, acc: Color, foot_y: float, bar_pressed: bool, t: float, motion: bool) -> void:
	var cards_count: int = int(v.cards.size())
	var has_focus: bool = focus_idx >= 0 and focus_idx < cards_count
	var bar_txt: String = "点一枚邮票听故事"
	var lead_char: String = ""
	var lead_unlocked: bool = false

	if has_focus:
		var card: Dictionary = v.cards[focus_idx]
		lead_char = str(card.get("c", ""))
		lead_unlocked = bool(v.earned(focus_idx))
		if lead_unlocked:
			var wd: String = str(card.get("word", ""))
			var ln: String = str(card.get("line", ""))
			if ln != "" and wd != "":
				bar_txt = wd + "　" + ln
			elif ln != "":
				bar_txt = ln
			elif wd != "":
				bar_txt = str(card.get("py", "")) + "　" + wd
			else:
				bar_txt = lead_char
		else:
			bar_txt = "还没收集到“" + lead_char + "”，去玩玩吧"

	# 严控宽度在 312..472 之间，安全嵌在左右翻书胶囊 [220..380] 与 [900..1060] 之间
	var bar_w: float = clampf(float(bar_txt.length()) * 24.0 + (134.0 if lead_unlocked else 92.0), 312.0, 472.0)
	var active_press: bool = bar_pressed and has_focus
	var press_dy: float = 2.5 if active_press else 0.0
	var cy: float = foot_y + press_dy
	var bar_r: Rect2 = h.center(640.0, cy, bar_w, 54.0)
	var bar_rim: Color = HONEY if lead_unlocked else Color("#ffe2b0")
	_draw_gummy_box(h, bar_r, CREAM, bar_rim, 27, 5.0, active_press, true)

	if lead_unlocked:
		# 左侧立体主题字章圆丸（优先取选中字所属主题区色）
		var areas_count: int = int(v.areas.size())
		var f_zone: int = _zone_of_char(focus_idx, areas_count)
		var f_tone: Color = v.tone(f_zone) if (f_zone >= 0 and areas_count > 0) else tone
		var badge_p: Vector2 = Vector2(bar_r.position.x + 31.0, cy)
		h.draw_circle(badge_p + Vector2(0.0, 2.0), 19.0, f_tone.darkened(0.24), true, -1.0, true)
		h.draw_circle(badge_p, 19.0, f_tone, true, -1.0, true)
		h.draw_circle(badge_p, 19.0, CREAM_HI, false, 2.0, true)
		h.text_at(lead_char, badge_p + Vector2(0.0, -1.0), 22, WHITE, 880, 30.0)
		# 右侧立体珊瑚红小喇叭圆钮（明确表达整条朗读胶囊可点击重听）
		var sp_p: Vector2 = Vector2(bar_r.end.x - 31.0, cy)
		var sp_s: float = 10.0 + (sin(t * 4.5) * 0.8 if motion else 0.0)
		h.draw_circle(sp_p + Vector2(0.0, 2.2), 18.5, CORAL.darkened(0.26), true, -1.0, true)
		h.draw_circle(sp_p, 18.5, CORAL, true, -1.0, true)
		h.draw_circle(sp_p, 18.5, CREAM_HI, false, 2.0, true)
		h.draw_circle(sp_p + Vector2(-6.5, -7.0), 2.4, GLOSS_DOT, true, -1.0, true)
		h.symbol("speaker", sp_p, sp_s, WHITE)
		h.text_at(bar_txt, Vector2(bar_r.get_center().x, cy - 1.0), 22, INK, 730, bar_w - 126.0)
	else:
		# 初始提示或未收集提示
		var ic_p: Vector2 = Vector2(bar_r.position.x + 30.0, cy)
		h.draw_circle(ic_p, 15.0, tone.lightened(0.78), true, -1.0, true)
		h.symbol("speaker" if not has_focus else "star", ic_p, 10.5, acc if has_focus else CORAL)
		h.text_at(bar_txt, Vector2(bar_r.get_center().x + 12.0, cy - 1.0), 22, INK if has_focus else BROWN, 730, bar_w - 78.0)


# ==============================================================================
# 共用3D软糖视觉组件库（四页统一材质语言，零缓存污染）
# ==============================================================================

func _paint_header(h, g, title: String, tone: Color, acc: Color) -> void:
	# 优先调用宿主 h.title_chip 保证严格遵守契约，再在 x=255..1025 内点缀主题糖果耳饰
	var y: float = float(g.layout.top_y) - 3.0
	var w: float = clampf(float(title.length()) * 31.0 + 83.0, 171.0, 740.0)
	var half_w: float = minf(w * 0.5, 368.0)
	# 标题下方轻微主题彩带衬托
	_draw_capsule(h, Vector2(640.0 - half_w + 26.0, y + 26.0), Vector2(640.0 + half_w - 26.0, y + 26.0), 9.0, tone.darkened(0.10))
	h.title_chip(title)
	# 两侧主题糖果耳豆（严格落在 255..1025 安全带内）
	for side in [-1.0, 1.0]:
		var s_dir: float = float(side)
		var gx: float = clampf(640.0 + s_dir * (half_w - 4.0), 268.0, 1012.0)
		_draw_sugar_bean(h, Vector2(gx, y), 9.0, tone if s_dir < 0.0 else acc, true, false)


func _draw_gummy_box(h, r: Rect2, fill: Color, rim: Color, rad: int, depth: float, pressed: bool, glossy: bool) -> void:
	var actual_depth: float = maxf(2.0, depth * 0.35) if pressed else depth
	var base_col: Color = fill.darkened(0.24)
	# 层1：立体厚糖座与暖焦糖影
	h.inkbox(Rect2(r.position + Vector2(0.0, actual_depth), r.size), base_col, rad, Color.TRANSPARENT, 0, true)
	# 层2：高明度糖体与3px糖霜亮边
	h.inkbox(r, fill, rad, rim, 3, false)
	# 层3：顶部内缩弧形糖霜高光带与左上果冻高光点（不经由 h.inkbox，零缓存污染）
	if glossy and r.size.x > 48.0 and r.size.y > 26.0:
		var inset_x: float = maxf(float(rad) * 0.72, 14.0)
		var hi_y: float = r.position.y + 8.5
		if r.size.x > inset_x * 2.0 + 18.0:
			_draw_capsule(h, Vector2(r.position.x + inset_x, hi_y), Vector2(r.end.x - inset_x, hi_y), 5.0, GLOSS_BAND)
		_draw_capsule(h, Vector2(r.position.x + inset_x * 0.65, hi_y + 1.0), Vector2(r.position.x + inset_x * 0.65 + 7.0, hi_y + 1.0), 4.2, GLOSS_DOT)


func _draw_plaque_shell(h, r: Rect2, fill: Color, rim: Color, side_col: Color, rad: int, depth: float, pressed: bool, glossy: bool) -> void:
	# 立体微缩木牌厚壳：顺应左上主光投向右下软影与双面厚壁，显著增强立牌体积感且不污染缓存
	var actual_depth: float = maxf(2.5, depth * 0.36) if pressed else depth
	var side_shift: Vector2 = Vector2(1.2 if pressed else 2.5, actual_depth)
	var shadow_shift: Vector2 = Vector2(3.0 if pressed else 6.0, actual_depth + (2.5 if pressed else 5.5))
	var rad_f: float = float(rad)
	_draw_round_poly(h, Rect2(r.position + shadow_shift, r.size), rad_f, Color(0.32, 0.16, 0.08, 0.16))
	_draw_round_poly(h, Rect2(r.position + side_shift, r.size), rad_f, side_col.darkened(0.14))
	h.inkbox(Rect2(r.position + Vector2(side_shift.x * 0.55, actual_depth * 0.88), r.size), side_col, rad, Color.TRANSPARENT, 0, true)
	h.inkbox(r, fill, rad, rim, 3, false)
	if r.size.x > 40.0 and r.size.y > 40.0:
		_draw_rrect_outline(h, r.grow(-3.2), maxf(4.0, rad_f - 3.2), Color(1.0, 0.99, 0.95, 0.70), 1.6)
	if glossy and r.size.x > 48.0 and r.size.y > 26.0:
		var inset_x: float = maxf(rad_f * 0.72, 14.0)
		var hi_y: float = r.position.y + 8.0
		if r.size.x > inset_x * 2.0 + 18.0:
			_draw_capsule(h, Vector2(r.position.x + inset_x, hi_y), Vector2(r.end.x - inset_x, hi_y), 4.6, GLOSS_BAND)
		_draw_capsule(h, Vector2(r.position.x + inset_x * 0.62, hi_y + 1.0), Vector2(r.position.x + inset_x * 0.62 + 6.5, hi_y + 1.0), 3.8, GLOSS_DOT)


func _draw_story_done_crest(h, play_r: Rect2) -> void:
	# 组页「玩故事」顶沿居中对称荣誉星冠：明示故事已通关得星，避免角外小圆泡误导为未读提醒
	var cx: float = play_r.get_center().x
	var btn_top_y: float = play_r.position.y + 3.0
	var crest_p: Vector2 = Vector2(cx, btn_top_y - 5.0)
	var neck_r: Rect2 = Rect2(cx - 14.0, btn_top_y - 3.0, 28.0, 11.0)
	_draw_round_poly(h, neck_r, 5.0, Color("#149280"))

	var wing_r: Rect2 = Rect2(cx - 24.0, btn_top_y - 6.0, 48.0, 12.0)
	_draw_round_poly(h, Rect2(wing_r.position + Vector2(1.0, 2.2), wing_r.size), 6.0, SHADOW_WARM)
	_draw_round_poly(h, Rect2(wing_r.position + Vector2(0.0, 1.4), wing_r.size), 6.0, Color("#149280"))
	_draw_round_poly(h, wing_r, 6.0, MINT)
	_draw_rrect_outline(h, wing_r, 6.0, CREAM_HI, 1.8)

	h.draw_circle(crest_p + Vector2(1.0, 2.5), 12.5, SHADOW_WARM, true, -1.0, true)
	h.draw_circle(crest_p + Vector2(0.0, 1.8), 12.5, Color("#149280"), true, -1.0, true)
	h.draw_circle(crest_p, 12.0, CREAM_HI, true, -1.0, true)
	h.draw_circle(crest_p, 12.0, MINT, false, 2.2, true)
	h.emblem(crest_p + Vector2(0.0, 0.9), 7.4, HONEY_DEEP, "star")
	h.emblem(crest_p, 7.4, HONEY, "star")
	h.draw_circle(crest_p + Vector2(-2.6, -3.0), 1.9, GLOSS_DOT, true, -1.0, true)


func _draw_sugar_bean(h, p: Vector2, radius: float, fill: Color, active: bool, checked: bool) -> void:
	h.draw_circle(p + Vector2(0.0, radius * 0.28), radius, SHADOW_WARM, true, -1.0, true)
	h.draw_circle(p + Vector2(0.0, radius * 0.16), radius, fill.darkened(0.28), true, -1.0, true)
	h.draw_circle(p, radius, fill, true, -1.0, true)
	if active:
		h.draw_circle(p, radius, CREAM_HI, false, maxf(1.8, radius * 0.22), true)
	h.draw_circle(p + Vector2(-radius * 0.30, -radius * 0.32), radius * 0.30, GLOSS_DOT, true, -1.0, true)
	if checked:
		h.symbol("yes", p, radius * 0.56, WHITE)


func _draw_pager_track(h, r: Rect2) -> void:
	# 导航底栏只读标尺底座：薄于实体按钮、弱化凸起高光，避免诱导儿童点击页码条本身
	var rad: int = int(r.size.y * 0.5)
	var rad_f: float = float(rad)
	_draw_round_poly(h, Rect2(r.position + Vector2(0.0, 3.8), r.size), rad_f, SHADOW_SOFT)
	_draw_round_poly(h, Rect2(r.position + Vector2(0.0, 2.2), r.size), rad_f, Color("#dfc59c"))
	h.inkbox(r, CREAM, rad, Color("#ecd5ae"), 2)


func _draw_nav_puzzle_icon(h, c: Vector2, rad: float, fill: Color, cut_fill: Color) -> void:
	# 复刻 paper.gd 组页拼图造型，按当前章面底色精准扣出左凹槽，零 transform 副作用与缓存污染
	var sc: float = rad / 20.0
	var body_r: Rect2 = Rect2(c.x - 14.0 * sc, c.y - 6.0 * sc, 20.0 * sc, 20.0 * sc)
	_draw_round_poly(h, body_r, 4.0 * sc, fill)
	h.draw_circle(c + Vector2(-4.0 * sc, -9.0 * sc), 5.0 * sc, fill, true, -1.0, true)
	h.draw_circle(c + Vector2(9.0 * sc, 4.0 * sc), 5.0 * sc, fill, true, -1.0, true)
	h.draw_circle(c + Vector2(-14.0 * sc, 4.0 * sc), 4.8 * sc, cut_fill, true, -1.0, true)


func _draw_check_medal(h, p: Vector2, radius: float, t: float, motion: bool) -> void:
	h.draw_circle(p + Vector2(0.0, 4.0), radius, SHADOW_WARM, true, -1.0, true)
	h.draw_circle(p + Vector2(0.0, 3.0), radius, MINT.darkened(0.28), true, -1.0, true)
	h.draw_circle(p, radius, MINT, true, -1.0, true)
	h.draw_circle(p, radius, CREAM_HI, false, 3.2, true)
	h.draw_circle(p + Vector2(-radius * 0.34, -radius * 0.36), radius * 0.22, GLOSS_DOT, true, -1.0, true)
	h.symbol("yes", p + Vector2(0.0, 1.0), radius * 0.56, WHITE)
	if motion:
		var sp: float = 5.0 + sin(t * 3.4) * 1.8
		h.sparkle(p + Vector2(radius * 0.88, -radius * 0.85), sp, CREAM_HI)


func _draw_guide_pointer(h, tip_pos: Vector2, col: Color, t: float, motion: bool, scale_f: float = 1.0) -> void:
	# 温柔跳动向下指引小水滴箭标（纯基础图元绘制，零 inkbox 缓存污染，低动态优雅静止）
	var dy: float = -absf(sin(t * 3.8)) * 5.0 if motion else -1.5
	var tip: Vector2 = tip_pos + Vector2(0.0, dy)
	var tri_l: Vector2 = tip + Vector2(-10.5 * scale_f, -13.0 * scale_f)
	var tri_r: Vector2 = tip + Vector2(10.5 * scale_f, -13.0 * scale_f)
	var sh_pts: PackedVector2Array = PackedVector2Array([
		tri_l + Vector2(0.0, 2.5 * scale_f),
		tri_r + Vector2(0.0, 2.5 * scale_f),
		tip + Vector2(0.0, 2.5 * scale_f)
	])
	h.draw_colored_polygon(sh_pts, SHADOW_WARM)
	h.line([tri_l, tri_r, tip, tri_l], CREAM_HI, 4.6 * scale_f, true)
	h.draw_colored_polygon(PackedVector2Array([tri_l, tri_r, tip]), col)
	h.draw_circle(tip + Vector2(0.0, -9.2 * scale_f), 3.4 * scale_f, HONEY, true, -1.0, true)
	h.draw_circle(tip + Vector2(-1.2 * scale_f, -10.2 * scale_f), 1.3 * scale_f, GLOSS_DOT, true, -1.0, true)


func _draw_sprout(h, base: Vector2, s: float, t: float, motion: bool) -> void:
	var sway: float = sin(t * 2.6) * 4.5 * s if motion else 0.0
	var top: Vector2 = base + Vector2(sway, -24.0 * s)
	var mid: Vector2 = base + Vector2(sway * 0.45, -12.0 * s)
	# 嫩土糖丘底座
	_draw_ellipse(h, base + Vector2(0.0, 2.0 * s), 12.0 * s, 5.0 * s, HONEY_DEEP, 14)
	_draw_ellipse(h, base, 10.5 * s, 4.2 * s, HONEY, 14)
	# 弹性嫩茎
	h.line([base, mid, top], LEAF_DARK, 5.2 * s, true)
	h.line([base, mid, top], LEAF, 3.2 * s, true)
	# 左嫩叶
	_draw_leaf(h, top + Vector2(-1.0 * s, 2.0 * s), Vector2(-17.0 * s + sway * 0.3, -10.0 * s), 9.5 * s)
	# 右嫩叶（略大更有生命感）
	_draw_leaf(h, top + Vector2(1.0 * s, 1.0 * s), Vector2(19.0 * s + sway * 0.35, -13.0 * s), 10.5 * s)


func _draw_leaf(h, root: Vector2, tip_off: Vector2, width: float) -> void:
	var tip: Vector2 = root + tip_off
	var mid: Vector2 = root.lerp(tip, 0.52)
	var n: Vector2 = tip_off.normalized().orthogonal()
	var back_poly: PackedVector2Array = PackedVector2Array([
		root + Vector2(0.0, 2.0),
		mid + n * width + Vector2(0.0, 2.0),
		tip + Vector2(0.0, 2.0),
		mid - n * (width * 0.72) + Vector2(0.0, 2.0)
	])
	h.draw_colored_polygon(back_poly, LEAF_DARK)
	var front_poly: PackedVector2Array = PackedVector2Array([
		root,
		mid + n * width,
		tip,
		mid - n * (width * 0.70)
	])
	h.draw_colored_polygon(front_poly, LEAF)
	h.draw_line(root.lerp(tip, 0.16), root.lerp(tip, 0.78), Color("#a8f4b8"), 2.0, true)
	h.draw_circle(mid + n * (width * 0.28), width * 0.22, GLOSS_DOT, true, -1.0, true)


func _draw_ribbon_flag(h, pole_base: Vector2, pole_h: float, col: Color, accent: Color, t: float, motion: bool) -> void:
	var top: Vector2 = pole_base + Vector2(0.0, -pole_h)
	var wave: float = sin(t * 4.0) * 3.2 if motion else 1.2
	# 旗杆与顶珠
	_draw_capsule(h, pole_base + Vector2(1.5, 0.0), top + Vector2(1.5, 0.0), 5.0, CARAMEL_DARK)
	_draw_capsule(h, pole_base, top, 4.2, CARAMEL)
	# 立体燕尾小旗
	var flag_pts: PackedVector2Array = PackedVector2Array([
		top + Vector2(2.0, 3.0),
		top + Vector2(31.0, 5.5 + wave),
		top + Vector2(24.0, 12.5 + wave * 0.6),
		top + Vector2(31.0, 19.5 + wave),
		top + Vector2(2.0, 20.5)
	])
	var flag_sh: PackedVector2Array = PackedVector2Array()
	for pt in flag_pts:
		flag_sh.append(pt + Vector2(0.0, 2.5))
	h.draw_colored_polygon(flag_sh, col.darkened(0.28))
	h.draw_colored_polygon(flag_pts, col)
	h.emblem(top + Vector2(13.0, 11.5 + wave * 0.35), 4.6, CREAM_HI, "star")
	_draw_sugar_bean(h, top, 4.8, accent, true, false)


func _draw_capsule(h, a: Vector2, b: Vector2, thickness: float, col: Color) -> void:
	h.line([a, b], col, thickness, true)


func _draw_ellipse(h, center: Vector2, rx: float, ry: float, col: Color, segments: int) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var n: int = maxi(8, segments)
	for i in n:
		var ang: float = TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	h.draw_colored_polygon(pts, col)


func _safe_round_rect_points(r: Rect2, rad: float, segs: int = 5) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if r.size.x < 2.0 or r.size.y < 2.0:
		return pts
	# 圆角上限锁定短边 0.46（极窄矩形进一步压至 0.40），杜绝相邻圆弧切点重合造成三角化失败
	var min_side: float = minf(r.size.x, r.size.y)
	var cap_ratio: float = 0.40 if min_side < 8.0 else 0.46
	var rr: float = clampf(rad, 0.0, min_side * cap_ratio)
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
	var steps: int = 3 if min_side < 8.0 else maxi(2, segs)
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


func _draw_round_poly(h, r: Rect2, rad: float, col: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if r.size.x < 4.0 or r.size.y < 4.0:
		h.draw_rect(r, col, true)
		return
	var pts: PackedVector2Array = _safe_round_rect_points(r, rad, 5)
	if pts.size() >= 3:
		h.draw_colored_polygon(pts, col)


func _draw_rrect_outline(h, r: Rect2, rad: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = _safe_round_rect_points(r, rad, 5)
	if pts.size() >= 3:
		pts.append(pts[0])
		h.draw_polyline(pts, col, width, true)


func _draw_rounded_illustration(h, tex: Texture2D, box: Rect2, rad: float, tint: Color = Color.WHITE) -> void:
	# 圆角裁剪绘本单格：兼容 AtlasTexture 子区域，按目标框等比 Cover 居中，避免拉伸与串边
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
	var pts: PackedVector2Array = _safe_round_rect_points(box, cr, 5)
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


func _safe_illustration(v, idx: int) -> Texture2D:
	var cards_count: int = int(v.cards.size())
	if idx < 0 or idx >= cards_count:
		return null
	return v.illustration(idx)


func _group_illustration(v, grp: int) -> Texture2D:
	# 为 path 小屋取本组代表绘本单格：每组仅触碰 1 张有效图，一页 5 组严格 <= sheet_cache 容量 6
	var base: int = grp * 4
	var cards_count: int = int(v.cards.size())
	if base < 0 or base >= cards_count:
		return null
	var pref: int = clampi(int(HUT_REP_SLOT.get(grp, 0)), 0, 3)
	var tex: Texture2D = _safe_illustration(v, base + pref)
	if tex != null:
		return tex
	for k in 4:
		if k == pref:
			continue
		tex = _safe_illustration(v, base + k)
		if tex != null:
			return tex
	return null


func _draw_dashed_rrect(h, r: Rect2, col: Color, width: float, dash: float) -> void:
	var x0: float = r.position.x
	var y0: float = r.position.y
	var x1: float = r.end.x
	var y1: float = r.end.y
	h.draw_dashed_line(Vector2(x0, y0), Vector2(x1, y0), col, width, dash)
	h.draw_dashed_line(Vector2(x1, y0), Vector2(x1, y1), col, width, dash)
	h.draw_dashed_line(Vector2(x1, y1), Vector2(x0, y1), col, width, dash)
	h.draw_dashed_line(Vector2(x0, y1), Vector2(x0, y0), col, width, dash)


func _draw_tex_fit(h, tex: Texture2D, box: Rect2, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0 or box.size.x <= 0.0 or box.size.y <= 0.0:
		return
	var sc: float = minf(box.size.x / ts.x, box.size.y / ts.y)
	var draw_sz: Vector2 = ts * sc
	var dst: Rect2 = Rect2(box.get_center() - draw_sz * 0.5, draw_sz)
	h.draw_texture_rect(tex, dst, false, tint)


# ==============================================================================
# 数据安全访问与几何工具
# ==============================================================================

func _safe_rect(v, id: String, fallback: Rect2) -> Rect2:
	var r: Rect2 = v.rect(id)
	if r.size.x > 1.0 and r.size.y > 1.0:
		return r
	return fallback


func _area_name(v, z: int) -> String:
	if z < 0 or z >= int(v.areas.size()):
		return ""
	var d: Dictionary = v.areas[z]
	return str(d.get("name", ""))


func _group_name(v, grp: int) -> String:
	if grp < 0 or grp >= int(v.groups.size()):
		return ""
	var d: Dictionary = v.groups[grp]
	return str(d.get("name", ""))


func _zone_of_char(idx: int, areas_count: int) -> int:
	if idx < 0 or areas_count <= 0:
		return -1
	return clampi(int(float(idx) / 40.0 + 0.0001), 0, areas_count - 1)


func _group_of_char(idx: int, groups_count: int) -> int:
	if idx < 0 or groups_count <= 0:
		return -1
	return clampi(idx >> 2, 0, groups_count - 1)


func _sheet_of_zone(z: int) -> int:
	if z < 0:
		return -1
	return clampi(int(float(z) / 3.0 + 0.0001), 0, 9)
