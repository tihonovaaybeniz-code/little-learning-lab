extends "res://src/paper.gd"
const L=preload("res://src/lesson.gd")
var g
var s
var diagonals:=PackedVector2Array()
var centerlines:=PackedVector2Array()
# 有限叶节点缓存："" 为主 HUD，"nav" 承载导航静态主体，"ctrl" 承载导航前景控件
var _leaf_role: String = ""
var _nav_layer: Node2D = null
var _ctrl_layer: Node2D = null
var _nav_queued_key: Array = []
var _ctrl_queued_key: Array = []
const SPARKS=[Color("#ff6593"),Color("#ffcf3c"),Color("#6edbc3"),Color("#fff2b5")]

const UI_CREAM_HI: Color = Color("#fffdf4")
const UI_CORAL_BASE: Color = Color("#c64432")
const UI_CORAL_TEXT_SH: Color = Color("#b23a2a")
const UI_CREAM_BASE: Color = Color("#d59b62")
const UI_HONEY_RIM: Color = Color("#f4bc68")
const UI_TOOLBAR_WALL: Color = Color("#cc8d52")
const UI_TOOLBAR_RIM: Color = Color("#dfa76a")
const UI_WOOD_DARK: Color = Color("#9b5d35")
const UI_WOOD_MID: Color = Color("#c88450")
const UI_WOOD_HI: Color = Color("#e8b47c")
const UI_LEAF: Color = Color("#54c778")
const UI_LEAF_DARK: Color = Color("#2a8f52")
const UI_SAIL_GOLD: Color = Color("#ffe08a")
const UI_WAVE_LIGHT: Color = Color("#6be2cf")
const UI_STAMP_EMPTY: Color = Color("#e6d1b0")
const UI_SHADOW_WARM: Color = Color(0.431, 0.227, 0.173, 0.20)
const UI_SHADOW_LAWN: Color = Color(0.310, 0.250, 0.110, 0.18)
const UI_GLOSS_BAND: Color = Color(1.0, 0.99, 0.95, 0.38)
const UI_GLOSS_DOT: Color = Color(1.0, 0.99, 0.96, 0.76)
const UI_PAPER_CARD: Color = Color("#fffdf3")
const UI_PAPER_LINE: Color = Color("#ead4b5")
const UI_HI_PILL: Color = Color("#ffefc2")
const UI_HI_RIM: Color = Color("#f3be72")
const UI_DEMO_FILL: Color = Color("#ffea9e")
const UI_DEMO_BASE: Color = Color("#d9993c")
const UI_SKIP_FILL: Color = Color("#fff8e4")
const UI_SKIP_BASE: Color = Color("#d8b07b")
const UI_SKIP_RIM: Color = Color("#efc47d")
const UI_SKIP_BADGE: Color = Color("#e3f7f2")
const UI_SKIP_ICON: Color = Color("#0c8c7c")
const UI_PAUSE_ROW_FILL: Color = Color("#fff6e1")
const UI_PAUSE_ROW_RIM: Color = Color("#f2dfb8")
const UI_PAUSE_ICON_RIM: Color = Color("#efd7af")
const UI_PAUSE_PANEL_BASE: Color = Color("#c8814a")
const UI_PAUSE_PANEL_RIM: Color = Color("#ffc875")
const UI_PAUSE_INNER_FILL: Color = Color("#fffdf4")
const UI_PAUSE_INNER_RIM: Color = Color("#f5d79e")
const UI_PAUSE_ON_TRACK: Color = Color("#65bf6e")
const UI_PAUSE_ON_RIM: Color = Color("#4da358")
const UI_PAUSE_ON_GLOSS: Color = Color(0.96, 1.0, 0.90, 0.28)
const UI_PAUSE_OFF_TRACK: Color = Color("#c8b296")
const UI_PAUSE_OFF_RIM: Color = Color("#ac9478")
const UI_PAUSE_FOOT_TEXT: Color = Color("#8f5a3c")
const UI_READ_TAP_FILL: Color = Color("#ffefe6")
const UI_READ_TAP_RIM: Color = Color("#f5a68e")
const UI_READ_TAP_TEXT: Color = Color("#b53c34")
const UI_LOCK_FILL: Color = Color("#a87d63")
const UI_LOCK_BASE: Color = Color("#7d5843")
const UI_MAP_PLAQUE_RIM: Color = Color("#e7bc82")
const UI_MAP_DONE_RIM: Color = Color("#6fd2bf")
const UI_MAP_LOCK_FILL: Color = Color("#f7edd3")
const UI_MAP_LOCK_BASE: Color = Color("#cfa779")
const UI_MAP_LOCK_RIM: Color = Color("#e4c395")
const UI_MAP_HERO_GLOSS: Color = Color(1.0, 0.92, 0.72, 0.36)
const UI_MAP_STORY_BADGE: Color = Color("#f08a4b")
const UI_MAP_SUB_TEXT: Color = Color("#7e4a32")
const UI_HOME_SUB_INK: Color = Color("#5d3826")
const UI_HOME_SUB_JADE: Color = Color("#0b7064")
const UI_HOME_PILL_RIM: Color = Color("#f0cc8b")
const UI_HOME_SPARKS: Array = [
	Vector2(116.0, 146.0),
	Vector2(288.0, 96.0),
	Vector2(578.0, 88.0),
	Vector2(734.0, 148.0)
]

func _ready() -> void:
	# 叶节点直接复用主 HUD 已创建的字体与纹理资源，避免重复加载纹理或创建 FontVariation
	if _leaf_role != "":
		set_process(false)
		return
	super._ready()
	_sync_leaf_resources()

func _notification(what: int) -> void:
	if _leaf_role != "":
		return
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_invalidate_nav_layers()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_invalidate_nav_layers()

func _exit_tree() -> void:
	_nav_queued_key.clear()
	_ctrl_queued_key.clear()

func _process(_dt: float) -> void:
	if _leaf_role != "":
		return
	_sync_nav_layers()

func setup(game:Node) -> void:
	if _leaf_role != "":
		return
	g=game
	s=g.state
	# 米字格不随手指变化。提前计算虚线段，滑动时只提交两组静态线条。
	diagonals.clear()
	centerlines.clear()
	for j in [-1,1]:
		add_dashes(diagonals,Vector2(469,336+j*173),Vector2(891,336-j*173))
	add_dashes(centerlines,Vector2(390,336),Vector2(970,336))
	add_dashes(centerlines,Vector2(680,131),Vector2(680,535))
	# 提前建立固定叶节点，避免在 _draw 中修改节点树
	_ensure_nav_layers()

func add_dashes(target:PackedVector2Array,a:Vector2,b:Vector2) -> void:
	var length:=a.distance_to(b)
	var direction:=a.direction_to(b)
	for n in range(0,ceili(length),20):
		target.append(a+direction*n)
		target.append(a+direction*minf(n+10,length))

func _draw() -> void:
	if g == null or s == null:
		return
	# 叶节点仅绘制自身静态层，不进入主 HUD 流程，避免递归
	if _leaf_role == "nav":
		if not visible or not _should_cache_nav():
			return
		time = 0.0
		g.trip.paint(self)
		return
	if _leaf_role == "ctrl":
		if not visible or not _should_cache_ctrl():
			return
		time = 0.0
		draw_controls()
		return

	time=g.clock if s.motion else .0
	var nav_cached: bool = false
	if _should_cache_nav() and _nav_layer != null and _nav_layer.visible and not _nav_queued_key.is_empty():
		var want_nav: Array = _build_nav_key()
		if want_nav == _nav_queued_key:
			nav_cached = true
		else:
			# 绕过 _process 直接重绘时的安全兜底：隐藏旧缓存防残影，本帧直画不漏画
			_hide_leaf(_nav_layer)
			_nav_queued_key.clear()
	elif _nav_layer != null and _nav_layer.visible:
		_hide_leaf(_nav_layer)
		_nav_queued_key.clear()

	if nav_cached:
		_draw_nav_live_overlay()
	else:
		match g.mode:
			"home":home()
			"voyage":g.trip.paint(self)
			"map":map()
			"lesson":lesson()
			"album":album()
			"movie":
				var caption:String="我想给云朵寄一封信。你能帮帮我吗？" if g.movie_name=="intro" else "我的心愿是和你们交朋友！下次还能一起玩吗？"
				foot(caption,648)
			"final":finale()

	if not g.paused:
		var ctrl_cached: bool = false
		if _should_cache_ctrl() and _ctrl_layer != null and _ctrl_layer.visible and not _ctrl_queued_key.is_empty():
			var want_ctrl: Array = _build_ctrl_key()
			if want_ctrl == _ctrl_queued_key:
				ctrl_cached = true
			else:
				_hide_leaf(_ctrl_layer)
				_ctrl_queued_key.clear()
		elif _ctrl_layer != null and _ctrl_layer.visible:
			_hide_leaf(_ctrl_layer)
			_ctrl_queued_key.clear()
		if not ctrl_cached:
			draw_controls()
	elif _ctrl_layer != null and _ctrl_layer.visible:
		_hide_leaf(_ctrl_layer)
		_ctrl_queued_key.clear()

	if g.celebrating():confetti()
	if g.confirming_exit:exit_dialog()
	elif g.paused:settings()
	var story_finale_ov: bool = _story_finale_overlay_active()
	if not story_finale_ov and not bool(g.paused) and g.note != "" and g.note_age > 0:
		var note_y: float = _toast_note_y()
		var max_nw: float = minf(850.0, maxf(260.0, float(g.layout.safe.size.x) - 32.0))
		var w: float = minf(max_nw, 56.0 + float(g.note.length()) * 26.0)
		inkbox(center(640.0, note_y, w, 52.0), Color("#fff6df"), 26, Color("#f2b15e"), 2, true)
		text_at(g.note, Vector2(640.0, note_y - 1.0), 24, INK, 730, w - 26.0)
	if not s.saves_ok or not g.trip.saves_ok:
		text_at("存档暂时无法写入",Vector2(640,703),18,RED,730,760,4)
	if not story_finale_ov and s.motion and g.fade > 0:draw_rect(g.layout.bounds, Color(1.0, 0.97, 0.83, float(g.fade) * 0.7))

func _story_finale_overlay_active() -> bool:
	# 故事终屏前景护层启用时已置顶绘制提示条与切页淡幕，底层跳过以避免文字与阴影双绘
	if g == null or bool(g.paused) or str(g.mode) != "voyage" or g.trip == null:
		return false
	if str(g.trip.page) != "story":
		return false
	var st_ref: Variant = g.trip.story_stage
	if st_ref == null or not bool(st_ref.is_complete()) or not bool(g.celebrating()):
		return false
	var ov: Node = get_node_or_null("_story_finale_top_hud")
	return ov is CanvasItem and (ov as CanvasItem).visible

func _toast_note_y() -> float:
	# 按当前页面顶栏下沿动态避让浮动提示条，防止高顶部安全区或故事主字卡被压盖
	var top_y: float = float(g.layout.top_y)
	var safe_top: float = float(g.layout.safe.position.y)
	var min_y: float = maxf(109.0, top_y + 51.0)
	if str(g.mode) == "voyage" and g.trip != null and str(g.trip.page) == "story":
		var st_ref: Variant = g.trip.story_stage
		if st_ref != null and bool(st_ref.is_complete()):
			var fin_min: float = safe_top + 42.0
			var fin_y: float = clampf(top_y - 1.0, fin_min, maxf(68.0, fin_min))
			min_y = maxf(min_y, fin_y + 70.0)
		else:
			var step_y: float = maxf(top_y, safe_top + 38.0)
			min_y = maxf(min_y, step_y + 75.0)
	var max_y: float = float(g.layout.safe.end.y) - 60.0
	return minf(min_y, max_y) if max_y >= 109.0 else min_y

func draw_controls() -> void:
	var cur_mode: String = str(g.mode)
	var is_paused: bool = bool(g.paused)
	for id in g.controls:
		var key: String = str(id)
		if key.begins_with("pref"):
			continue
		var b: Array = g.controls[id]
		var rect: Rect2 = b[0]
		var label_txt: String = str(b[1])
		var icon_name: String = str(b[2])
		if not is_paused and (key == "example" or key == "trip_example") and icon_name == "speaker":
			icon_name = "quote"
		var primary: bool = bool(b[3])
		var tint: Color = b[4]
		var is_pressed: bool = str(g.pressed) == key
		if is_paused and key in ["return","continue","exit_yes","exit_no","exit_ask"]:
			_pause_draw_action_button(rect, label_txt, icon_name, primary, is_pressed)
		elif not is_paused and key == "voyage" and cur_mode in ["home", "map", "final"]:
			draw_voyage_button(rect, label_txt, primary, is_pressed, cur_mode)
		elif not is_paused and cur_mode == "map" and key == "story_zero":
			_draw_map_story_button(rect, label_txt, is_pressed)
		elif not is_paused and cur_mode == "lesson" and str(s.phase) == "trace" and key == "demo":
			_draw_trace_demo_button(rect, label_txt, is_pressed)
		elif not is_paused and cur_mode == "lesson" and str(s.phase) == "trace" and key == "skip_trace":
			_draw_trace_skip_button(rect, label_txt, is_pressed)
		elif not is_paused and cur_mode == "voyage" and key == "trip_next" and g.trip != null and str(g.trip.page) == "group" and int(g.trip.story) >= 0:
			var is_story_cta: bool = int(g.trip.story) >= 3 or int(g.trip.total(int(g.trip.group))) >= 4
			_draw_story_next_button(rect, label_txt, icon_name, tint, is_pressed, is_story_cta)
		elif not is_paused and not primary and rect.get_center().y <= 140.0:
			_draw_toolbar_button(rect, label_txt, icon_name, is_pressed)
		else:
			button(rect, label_txt, icon_name, primary, is_pressed, tint)


func _draw_toolbar_button(rect: Rect2, label_txt: String, icon_name: String, pressed: bool) -> void:
	# 顶栏共用浅色工具按钮补强与厚壁同系的暖焦糖外描边，确保在白帆、白云等亮背景上轮廓清晰
	var r: Rect2 = rect.grow(-3.0)
	if pressed:
		r.position.y += 4.0
	var rad: int = int(r.size.y * 0.5)
	inkbox(Rect2(r.position + Vector2(0.0, 3.0 if pressed else 6.0), r.size), UI_TOOLBAR_WALL, rad, Color.TRANSPARENT, 0, true)
	inkbox(r, CREAM, rad, UI_TOOLBAR_RIM, 3)
	var center_: Vector2 = r.get_center()
	if label_txt == "":
		symbol(icon_name, center_, r.size.y * 0.28, CORAL)
	else:
		var text_sz: int = mini(36, int(r.size.y * 0.42))
		if icon_name != "":
			var compact: bool = r.size.x < 192.0
			var icon_r: float = r.size.y * (0.205 if compact else 0.224)
			var icon_x: float = r.position.x + minf(r.size.y * 0.48, maxf(30.0, r.size.x * 0.195))
			symbol(icon_name, Vector2(icon_x, center_.y), icon_r, BROWN)
			var icon_right_pad: float = icon_r * (0.85 if icon_name == "play" else 0.96)
			var tx0: float = icon_x + icon_r * 0.1 + icon_right_pad + (8.0 if compact else 10.0)
			var tx1: float = r.end.x - (16.0 if compact else 20.0)
			var tx: float = (tx0 + tx1) * 0.5
			var max_w: float = maxf(40.0, tx1 - tx0)
			text_at(label_txt, Vector2(tx, center_.y - 1.0), text_sz, BROWN, 880, max_w)
		else:
			text_at(label_txt, center_ + Vector2(0.0, -1.0), text_sz, BROWN, 880, r.size.x - 34.0)

func title_chip(title:String,y:=52.0) -> void:
	y+=g.layout.top_y-55
	var w:=clampf(title.length()*31+83,171,780)
	inkbox(center(640,y,w,56),CREAM,28,Color("#fffdf0"),3,true)
	text_at(title,Vector2(640,y-1),28,BROWN,880,w-22)

func foot(title:String,y:=648.0) -> void:
	# 暂停弹窗打开时不绘制底层操作提示，避免被弹窗底边拦腰截断
	if g != null and bool(g.paused):
		return
	if y>=600:y+=g.layout.foot_shift
	var w:=clampf(title.length()*27+57,168,655)
	inkbox(center(640,y,w,52),Color("#fff9e9f5"),27,Color("#ffe7bc"),2,true)
	text_at(title,Vector2(640,y),24,INK,730,w-30)

func home() -> void:
	var motion_on: bool = bool(s.motion)
	var bob: float = sin(time * 1.8) * 3.5 if motion_on else 0.0
	draw_texture_rect(logo, Rect2(118.0, 94.0 + bob, 611.0, 204.0), false)
	# 仅在主标题外缘点缀星光，避免遮挡字面并保持标题清爽
	for i in UI_HOME_SPARKS.size():
		var base_sp: Vector2 = UI_HOME_SPARKS[i]
		var sp: Vector2 = base_sp + Vector2(0.0, bob * 0.5)
		var rad: float = (7.2 + 2.8 * sin(time * 3.0 + float(i) * 1.4)) if motion_on else 7.5
		sparkle(sp, rad, WHITE)
	draw_home_signpost()

func map() -> void:
	title_chip("心愿邮局")
	var motion_on: bool = bool(s.motion)
	var pulse: float = (sin(time * 3.8) * 0.5 + 0.5) if motion_on else 0.76
	var compact_h: bool = float(g.layout.foot_shift) < 0.0
	var base_map_y: float = 646.0 if compact_h else 656.0
	var story_fb_pos: Vector2 = g.layout.map_dock_pos(Vector2(580.0, base_map_y))
	var voyage_fb_pos: Vector2 = g.layout.map_dock_pos(Vector2(870.0, base_map_y))
	var story_fb: Rect2 = center(story_fb_pos.x, story_fb_pos.y, 224.0, 83.0)
	var voyage_fb: Rect2 = center(voyage_fb_pos.x, voyage_fb_pos.y, 230.0, 83.0)
	# 底部双入口上沿基线，确保站 2（心愿桥）在长屏与安全区下与底栏保持清晰防误触隔离带
	var btn_top: float = minf(story_fb.position.y, voyage_fb.position.y)
	if g.controls.has("story_zero"):
		var sr: Rect2 = _control_rect("story_zero", story_fb)
		btn_top = minf(btn_top, sr.position.y)
	if g.controls.has("voyage"):
		var vr: Rect2 = _control_rect("voyage", voyage_fb)
		btn_top = minf(btn_top, vr.position.y)

	var plaque0_bot: float = 0.0
	for i in 5:
		var allow: bool = bool(s.allowed(i))
		var done: bool = bool(s.earned(i))
		var current: bool = i == int(s.next_stop()) and int(s.marks) != 31
		var playable: bool = allow and not done
		var title_s: String = str(L.TITLES[i])
		var pill_sz: Vector2 = _map_plaque_size(title_s, current, compact_h)
		var pill_w: float = pill_sz.x
		var pill_h: float = pill_sz.y
		var half_w: float = pill_w * 0.5
		var c_pos: Vector2 = g.layout.map_plaque_center(i, pill_w, pill_h, btn_top)
		var cx: float = c_pos.x
		var cy: float = c_pos.y
		var plaque_r: Rect2 = center(cx, cy, pill_w, pill_h)
		if i == 0:
			plaque0_bot = plaque_r.end.y
		var stamp_w: float = 46.0 if current else 42.0
		var stamp_h: float = 52.0 if current else 48.0
		var stamp_c: Vector2 = Vector2(plaque_r.position.x + (31.0 if current else 28.0), cy - 1.0)
		var stamp_r: Rect2 = center(stamp_c.x, stamp_c.y, stamp_w, stamp_h)

		# 1. 石板路落地暖阴影
		draw_oval(Vector2(cx, plaque_r.end.y + (5.0 if current else 4.0)), half_w * 0.84, 7.5 if current else 6.5, UI_SHADOW_LAWN, 18)

		# 2. 唯一强视觉呼吸焦点留给当前待学主线站（如左下清晨开窗），明确引导主线方向
		if current:
			var ring_pad1: float = 5.0 + (2.2 * pulse if motion_on else 1.0)
			var ring_pad2: float = 9.8 + (3.2 * pulse if motion_on else 1.4)
			draw_rrect_ring(plaque_r.grow(ring_pad1), pill_h * 0.5 + ring_pad1, Color(HONEY, 0.48 + 0.34 * pulse), 5.0)
			draw_rrect_ring(plaque_r.grow(ring_pad2), pill_h * 0.5 + ring_pad2, Color(1.0, 0.95, 0.62, 0.28 + 0.22 * pulse), 3.0)
			_map_draw_current_pointer(cx, plaque_r.position.y, pulse, motion_on)
			sparkle(Vector2(plaque_r.end.x - 4.0, plaque_r.position.y - 3.0), 7.2 + 2.4 * pulse, HONEY)
			sparkle(Vector2(plaque_r.position.x - 7.0, plaque_r.end.y - 4.0), 5.8 + 2.0 * pulse, UI_CREAM_HI)

		# 3. 路牌主体：当前主线站升级为高饱和珊瑚暖红立体糖牌；已完成奶油薄荷边；未解锁轻柔和暖羊皮退居次位
		var rad: int = int(pill_h * 0.5)
		if current:
			draw_gummy_card(plaque_r, CORAL, UI_CORAL_BASE, UI_CREAM_HI, rad, 6.5, false)
			draw_rrect_ring(plaque_r.grow(-4.5), maxf(8.0, float(rad) - 4.5), UI_MAP_HERO_GLOSS, 1.8)
		elif done:
			draw_gummy_card(plaque_r, CREAM, Color("#73ad9d"), UI_MAP_DONE_RIM, rad, 5.0, false)
		else:
			draw_gummy_card(plaque_r, UI_MAP_LOCK_FILL, UI_MAP_LOCK_BASE, UI_MAP_LOCK_RIM, rad, 4.5, false)

		# 4. 左侧迷你立体齿孔邮票徽章
		if playable:
			var st_rim: Color = UI_HONEY_RIM if current else CORAL
			var st_base: Color = Color("#c47f35") if current else UI_CORAL_BASE
			stamp_box(stamp_r, UI_PAPER_CARD, st_rim, st_base, 7, 3.5, 2.1, 10.0, false)
			inkbox(stamp_r.grow(-4.0), Color("#fff5d8"), 4, Color("#f2c982"), 1)
			if i < 4:
				_draw_warm_glyph(i, stamp_c + Vector2(0.0, 1.0), 28.0 if current else 26.0, INK, false)
			else:
				symbol("mail", stamp_c, 13.5 if current else 12.5, CORAL)
		elif done:
			stamp_box(stamp_r, UI_PAPER_CARD, MINT, Color("#138f7e"), 7, 3.5, 2.1, 10.0, false)
			if i < 4:
				var art_r: Rect2 = stamp_r.grow(-5.0)
				draw_texture_rect(stamps[i], art_r, false)
				draw_rrect_ring(art_r, 3.0, UI_CREAM_HI, 1.4)
			else:
				inkbox(stamp_r.grow(-4.0), Color("#e5faf5"), 4, Color("#9fe4d6"), 1)
				symbol("mail", stamp_c, 12.5, JADE)
			var ck_p: Vector2 = Vector2(stamp_r.end.x - 2.0, stamp_r.position.y + 2.0)
			draw_circle(ck_p + Vector2(0.0, 1.5), 9.5, UI_SHADOW_WARM, true, -1.0, true)
			draw_circle(ck_p, 9.5, MINT, true, -1.0, true)
			draw_circle(ck_p, 9.5, UI_CREAM_HI, false, 1.8, true)
			symbol("yes", ck_p, 5.5, WHITE)
		else:
			stamp_box(stamp_r, UI_LOCK_FILL, UI_CREAM_HI, UI_LOCK_BASE, 7, 3.5, 2.1, 10.0, false)
			symbol("lock", stamp_c, 11.5, CREAM)

		# 5. 右侧站名（按字数留足与左齿孔及右缘的内距，当前主线站增配圆润播放轻徽指示可立刻进入）
		if current:
			var play_c: Vector2 = Vector2(plaque_r.end.x - 22.0, cy)
			draw_circle(play_c + Vector2(0.0, 1.6), 13.0, UI_SHADOW_WARM, true, -1.0, true)
			draw_circle(play_c, 13.0, Color("#fff7e2"), true, -1.0, true)
			draw_circle(play_c, 13.0, UI_HONEY_RIM, false, 1.6, true)
			symbol("play", play_c + Vector2(1.0, 0.0), 6.2, CORAL)
			var tx0_c: float = stamp_r.end.x + 12.0
			var tx1_c: float = play_c.x - 16.0
			var tx_c: float = (tx0_c + tx1_c) * 0.5
			var tw_c: float = maxf(60.0, tx1_c - tx0_c)
			text_at(title_s, Vector2(tx_c, cy + 1.2), 22, UI_CORAL_TEXT_SH, 880, tw_c)
			text_at(title_s, Vector2(tx_c, cy - 0.5), 22, WHITE, 880, tw_c)
		else:
			var tx0: float = stamp_r.end.x + 12.0
			var tx1: float = plaque_r.end.x - 14.0
			var title_col: Color = JADE if done else BROWN
			text_at(title_s, Vector2((tx0 + tx1) * 0.5, cy - 0.5), 20, title_col, 730, maxf(54.0, tx1 - tx0))

	if int(s.marks) == 31:
		var left_lim: float = float(g.layout.left_edge) + 14.0
		var dock_r: Rect2 = (
			_control_rect("story_zero", story_fb)
			if g.controls.has("story_zero")
			else _control_rect("voyage", voyage_fb)
		)
		var right_lim: float = dock_r.position.x - 14.0
		var max_pill_w: float = maxf(180.0, right_lim - left_lim)
		var desired_x: float = 210.0 if g.controls.has("story_zero") else 494.0
		var pill_hint_w: float = minf(336.0, max_pill_w)
		var lo_x: float = left_lim + pill_hint_w * 0.5
		var hi_x: float = right_lim - pill_hint_w * 0.5
		var clamped_x: float = clampf(desired_x, lo_x, hi_x) if lo_x <= hi_x else (left_lim + right_lim) * 0.5
		var hint_y: float = minf(maxf(dock_r.get_center().y, plaque0_bot + 28.0), float(g.layout.safe.end.y) - 32.0)
		draw_map_hint_pill("邮票集齐啦，点任意站重玩", clamped_x, hint_y, pill_hint_w)


func _map_plaque_size(title: String, is_current: bool, compact_h: bool) -> Vector2:
	# 按站名字数自适应牌宽，避免 6 字站名贴近左侧齿孔，同时保持短站名（心愿桥）紧凑轻盈
	var char_n: int = title.length()
	if is_current:
		var cw: float = clampf(142.0 + float(char_n) * 20.5, 204.0, 268.0)
		return Vector2(cw, 58.0 if compact_h else 60.0)
	var nw: float = clampf(114.0 + float(char_n) * 19.0, 174.0, 232.0)
	return Vector2(nw, 48.0 if compact_h else 52.0)


func _map_draw_current_pointer(tip_x: float, plaque_top_y: float, pulse: float, motion_on: bool) -> void:
	# 当前主线站顶部的圆润立体暖金指向标（纯基础图元绘制，零缓存污染）
	var bob: float = (sin(time * 4.2) * 0.5 + 0.5) * 4.5 if motion_on else 0.0
	var ptr_c: Vector2 = Vector2(tip_x, plaque_top_y - 16.5 - bob)
	var tri_l: Vector2 = ptr_c + Vector2(-11.0, -5.5)
	var tri_r: Vector2 = ptr_c + Vector2(11.0, -5.5)
	var tri_b: Vector2 = ptr_c + Vector2(0.0, 8.5)
	var sh_off: Vector2 = Vector2(0.0, 3.0)
	draw_colored_polygon(PackedVector2Array([tri_l + sh_off, tri_r + sh_off, tri_b + sh_off]), UI_SHADOW_WARM)
	line([tri_l, tri_r, tri_b, tri_l], UI_CREAM_HI, 6.0, true)
	draw_colored_polygon(PackedVector2Array([tri_l, tri_r, tri_b]), HONEY)
	line([ptr_c + Vector2(-4.5, -2.5), ptr_c + Vector2(0.0, 2.5), ptr_c + Vector2(4.5, -2.5)], CORAL, 2.8, true)
	draw_circle(ptr_c + Vector2(-3.8, -4.2), 1.8 + 0.4 * pulse, UI_GLOSS_DOT, true, -1.0, true)

func strip() -> void:
	var idx: int = 0 if bool(g.reveal) else (2 if str(g.pending) != "" else L.PHASES.find(str(s.phase)))
	var labels: Array[String] = ["玩", "认", "练", "写", "说"]
	if int(s.level) == 4:
		title_chip("回信里的礼物" if str(s.phase) == "play" else "最后一个字")
		return
	var bar_y: float = float(g.layout.top_y) - 2.0
	inkbox(center(640.0, bar_y, 320.0, 56.0), Color("#fff8e7f5"), 30, Color("#fff9eb"), 2, true)
	for k in 5:
		var p: Vector2 = Vector2(516.0 + float(k) * 62.0, bar_y)
		if k == idx:
			draw_circle(p, 23.0, CORAL, true, -1.0, true)
		if k < idx:
			symbol("yes", p, 15.0, JADE)
		else:
			text_at(labels[k], p, 23, WHITE if k == idx else BROWN, 880)

func lesson() -> void:
	if s.phase=="prize":
		if g.crossing():
			foot("心愿信，出发！")
			if g.elapsed>4.08:
				var k:=smoothstep(4.08,4.46,g.elapsed)
				for j in 7:
					var point:Vector2=g.layout.mailbox+Vector2.RIGHT.rotated(j*TAU/7.0)*(38+47*k)
					sparkle(point,8+5*sin(PI*k),CREAM)
		else:
			title_chip("邮票到手啦！" if s.level<4 else "回信拆开啦！")
			if s.level<4:
				# 手机底栏上移时将第 2 站领奖语与邮票整体上移，避免下方按钮遮挡提示胶囊。
				var prize_shift:float=clampf(float(g.layout.foot_shift),-42.0,0.0) if s.level==1 else 0.0
				var r:=center(640,328+prize_shift+sin(time*2.4)*5,289,353)
				stamp(r,s.level,true,true)
				emblem(Vector2(794,164+prize_shift),41,BERRY,"heart")
				sparkle(Vector2(784,151+prize_shift),11,WHITE)
				if s.level==1:foot("云朵，你愿意和我做朋友吗？",552+prize_shift)
			else:
				for i in 4:stamp(center(420+146*i,325+sin(time*2+i)*13,123,174),i,true)
				text_at("朋友的心愿，是和你一起玩！",Vector2(640,502),32,INK,880,618,7)
		return
	strip()
	if g.reveal:
		from_object()
		_reveal_caption(["一只蝴蝶，一张信纸","两枚夹子，夹好啦","三块木板，桥搭好啦","谢谢你，花芽！"][s.level])
		return
	if g.pending!="":
		sealed()
		return
	match s.phase:
		"play":play_view()
		"read":read_view()
		"choose":quiz_view()
		"trace":trace_view()
		"say":speak_view()

func play_view() -> void:
	# 暂停时保留底层 3D 场景与角色，跳过 2D 操作提示、引导光环与幽灵红点
	if bool(g.paused):
		return
	var idle_f: float = float(g.idle)
	var motion_on: bool = bool(s.motion)
	var pulse: bool = idle_f > 3.1 or not motion_on
	match int(s.level):
		0:
			foot("向右推开小木闩")
			var bolt_f: float = float(g.bolt)
			var is_dragging: bool = bool(g.dragging)
			var bar_x: float = 716.0 + lerpf(-58.0, 112.0, bolt_f)
			var knob_x: float = bar_x - 74.0
			var goal_x: float = 716.0 + 174.0
			var latch_y: float = 334.0
			var k_p: float = (sin(time * 4.0) + 1.0) * 0.5 if motion_on else 0.72
			if bolt_f < 0.88:
				# 滑槽右侧空道上的高对比暖金向右指引流光箭头（清晰连接插销右端与发光终点槽口）
				var arrow_start: float = maxf(bar_x + 122.0, knob_x + 124.0)
				var arrow_end: float = goal_x - 40.0
				if arrow_start < arrow_end - 12.0:
					for k in 3:
						var kf: float = float(k)
						var ax: float = lerpf(arrow_start, arrow_end, kf / 2.0) + (sin(time * 4.6 - kf * 0.75) * 4.0 if motion_on else 0.0)
						if ax > goal_x - 28.0 or ax < knob_x + 42.0:
							continue
						var wave: float = (sin(time * 4.8 - kf * 0.90) + 1.0) * 0.5 if motion_on else 0.84
						var col_a: float = 0.62 + 0.36 * wave
						var pt: Vector2 = Vector2(ax, latch_y)
						line([pt + Vector2(-7.0, -11.5), pt + Vector2(5.0, 0.0), pt + Vector2(-7.0, 11.5)], Color(BROWN, col_a * 0.82), 8.2)
						line([pt + Vector2(-7.0, -11.5), pt + Vector2(5.0, 0.0), pt + Vector2(-7.0, 11.5)], Color("#fff6c4", col_a), 4.2)
				# 右端滑出终点槽口柔和呼吸金环与星芒，静态画面即可直觉识别终点
				draw_circle(Vector2(goal_x, latch_y), 26.0 + (4.5 * k_p if motion_on else 2.2), Color(HONEY, 0.54 + 0.34 * k_p), false, 3.8, true)
				draw_circle(Vector2(goal_x, latch_y), 33.0 + (5.5 * k_p if motion_on else 2.6), Color(CREAM, 0.24 + 0.20 * k_p), false, 2.2, true)
				sparkle(Vector2(goal_x + 19.0, latch_y - 21.0), 8.5 + (2.5 * k_p if motion_on else 0.0), CREAM)
				# 未拖动时给出清晰“按住红心向右滑”触控环 + 底部虚光轨 + 童趣小手滑动示范
				if not is_dragging:
					var ring_boost: float = 1.0 if pulse else 0.78
					draw_circle(Vector2(knob_x, latch_y), 32.0 + (5.5 * k_p if motion_on else 2.5), Color(CREAM, (0.50 + 0.34 * k_p) * ring_boost), false, 3.6, true)
					if pulse:
						draw_circle(Vector2(knob_x, latch_y), 40.0 + (6.0 * k_p if motion_on else 3.0), Color(HONEY, 0.32 + 0.28 * k_p), false, 2.6, true)
					var guide_y: float = latch_y + 22.0
					var slide_x0: float = knob_x + 6.0
					var slide_x1: float = goal_x - 10.0
					# 柔和暖奶油虚线轨迹（静态画面也能一眼连结起点与终点）
					draw_dashed_line(Vector2(slide_x0 + 12.0, guide_y), Vector2(slide_x1 - 8.0, guide_y), Color("#fff3c2", 0.52), 3.2, 10.0)
					var hand_x: float = slide_x0 + 22.0
					var hand_y: float = latch_y + 16.0
					var hand_a: float = 0.95
					var press_rip: float = 0.0
					if motion_on:
						var cyc: float = fmod(time + 0.42, 2.3) / 2.3
						if cyc < 0.14:
							var in_k: float = smoothstep(0.0, 0.10, cyc)
							hand_x = slide_x0
							hand_y = latch_y + 18.0 - 4.0 * in_k
							hand_a = 0.35 + 0.65 * in_k
							press_rip = in_k
						elif cyc < 0.78:
							var sl_u: float = smoothstep(0.14, 0.78, cyc)
							hand_x = lerpf(slide_x0, slide_x1, sl_u)
							hand_y = latch_y + 14.0
							hand_a = 0.98
							# 跟随滑动小手的柔和暖金拖动尾迹
							var tail_x0: float = maxf(slide_x0, hand_x - 76.0)
							if hand_x - tail_x0 > 8.0:
								line([Vector2(tail_x0, guide_y), Vector2(hand_x - 4.0, guide_y)], Color(HONEY, 0.42 * (1.0 - sl_u * 0.25)), 6.5, true)
								line([Vector2(tail_x0 + 6.0, guide_y), Vector2(hand_x - 4.0, guide_y)], Color("#fff9dc", 0.68), 3.0, true)
						else:
							var out_k: float = smoothstep(0.84, 1.0, cyc)
							hand_x = slide_x1
							hand_y = latch_y + 14.0 + 4.0 * out_k
							hand_a = 0.98 * (1.0 - out_k * 0.45)
							draw_circle(Vector2(goal_x, latch_y), 30.0 + 8.0 * (1.0 - out_k), Color(CREAM, 0.48 * (1.0 - out_k)), false, 3.0, true)
					else:
						# 减动或静态态：小手在红心推钮旁配清晰拖尾箭，直接传达向右推
						line([Vector2(slide_x0 + 4.0, guide_y), Vector2(slide_x0 + 78.0, guide_y)], Color(HONEY, 0.56), 6.0, true)
						line([Vector2(slide_x0 + 8.0, guide_y), Vector2(slide_x0 + 76.0, guide_y)], Color("#fff9dc", 0.80), 2.8, true)
						var tip_a: Vector2 = Vector2(slide_x0 + 80.0, guide_y)
						line([tip_a + Vector2(-8.0, -7.0), tip_a + Vector2(2.0, 0.0), tip_a + Vector2(-8.0, 7.0)], Color("#fff9dc", 0.85), 3.4, true)
					if press_rip > 0.05:
						draw_circle(Vector2(knob_x, latch_y), 16.0 + 16.0 * press_rip, Color(CREAM, 0.68 * (1.0 - press_rip * 0.45)), false, 3.0, true)
					_draw_play_hand(Vector2(hand_x, hand_y), 1.15, -0.10, hand_a)
		1:
			foot("上短，下长，帮我夹住信纸")
			for i in 2:
				if int(s.found) & (1 << i):
					continue
				var p: Vector2 = L.SLOTS[i]
				for j in [-1, 1]:
					draw_dashed_line(p + Vector2(-91.0 - float(i) * 45.0, float(j) * 22.0), p + Vector2(91.0 + float(i) * 45.0, float(j) * 22.0), CREAM, 3.0, 10.0)
				if int(g.selected) == i:
					hint(p)
				elif pulse and int(g.selected) < 0 and i == (1 if int(s.found) == 1 else 0):
					hint(L.CLIPS[i] + Vector2(57.0, 0.0))
		2:
			foot("点亮三块木板，帮花芽过河")
			var k_pulse: float = (sin(time * 4.2) + 1.0) * 0.5 if motion_on else 0.68
			var first_unlit: int = -1
			for i in 3:
				if (int(s.found) & (1 << i)) == 0:
					first_unlit = i
					break
			for i in 3:
				var p: Vector2 = L.DECKS[i]
				var w: float = float(L.WIDTHS[i])
				var is_lit: bool = (int(s.found) & (1 << i)) != 0
				var u: float = float(g.floats[i])
				var cy: float = p.y - 4.0 + 6.0 * (1.0 - u) + (1.0 - u) * (sin(time * 2.5 + float(i)) * 3.2 if motion_on else 0.0)
				if is_lit:
					# 已点亮实木桥板只缀轻盈星芒，充分展现 3D 暖阳蜂蜜木纹质感
					sparkle(Vector2(p.x - w * 0.38, cy - 16.0), 9.5 + (2.8 * sin(time * 4.0 + float(i)) if motion_on else 0.0), CREAM)
					sparkle(Vector2(p.x + w * 0.36, cy - 12.0), 7.5 + (2.2 * sin(time * 4.0 + float(i) + 1.5) if motion_on else 0.0), HONEY)
				else:
					# 所有未激活虚影木板均带轻柔可点轮廓提示，当前首选板略亮并配清晰点击涟漪与小手，杜绝语义歧义
					var is_first: bool = i == first_unlit
					var outline_r: Rect2 = center(p.x, cy, w + 10.0, 50.0)
					if is_first:
						_draw_dashed_rrect(outline_r, 16.0, Color("#fff2b2", 0.58 + 0.30 * k_pulse), 3.2, 13.0, 8.0)
						var tap_c: Vector2 = Vector2(p.x, cy)
						draw_circle(tap_c, 16.0 + 11.0 * k_pulse, Color("#fff8d6", 0.78 - 0.36 * k_pulse), false, 3.4, true)
						draw_circle(tap_c, 8.0 + 6.0 * k_pulse, Color(HONEY, 0.85 - 0.32 * k_pulse), false, 2.8, true)
						if pulse:
							draw_circle(tap_c, 26.0 + 12.0 * k_pulse, Color(CREAM, 0.46 - 0.24 * k_pulse), false, 2.4, true)
						var tap_dy: float = (-4.5 * sin(time * 4.6)) if motion_on else 0.0
						_draw_play_hand(tap_c + Vector2(3.0, 5.0 + tap_dy), 1.12, -0.08, 0.96)
						sparkle(Vector2(p.x + w * 0.34, cy - 16.0), 8.5 + (2.4 * sin(time * 4.0 + 1.4) if motion_on else 0.0), CREAM)
					else:
						_draw_dashed_rrect(outline_r, 16.0, Color("#e8fbff", 0.34 + 0.14 * k_pulse), 2.4, 12.0, 9.0)
		3:
			foot("点一点，哪里能说话？", 658.0)
			# 与 stage.gd 同源的安全区计算云朵五官整体可探索区域：首帧即显柔和范围与探索小手，绝不直接标出嘴巴泄露答案。
			var ui_top: float = float(g.layout.top_y) + 26.0
			var ui_bot: float = 658.0 + float(g.layout.foot_shift) - 26.0
			var puff_y: float = clampf(ui_bot - 28.0, 562.0, 602.0)
			var puff_h: float = clampf(minf((puff_y - 365.0) / 0.476, puff_y - (ui_top + 48.0)), 426.0, 476.0)
			var face_c: Vector2 = Vector2(650.0, puff_y - puff_h * 0.522)
			var rx: float = puff_h * 0.345
			var ry: float = puff_h * 0.190
			var k_breath: float = (sin(time * 3.0) + 1.0) * 0.5 if motion_on else 0.70
			var idle_boost: float = 1.22 if pulse else 1.0
			# 柔和的五官整体可探索椭圆虚光框（平等包裹双眼、鼻子与张开的小嘴，不遮面部质感且让小嘴清晰易见）
			_draw_play_dashed_oval(face_c, rx + 2.0, ry + 2.0, Color(HONEY, minf(0.32, (0.14 + 0.10 * k_breath) * idle_boost)), 6.2, 16, time * 0.22 if motion_on else 0.0)
			_draw_play_dashed_oval(face_c, rx, ry, Color("#fff7d6", minf(0.84, (0.48 + 0.22 * k_breath) * idle_boost)), 3.0, 16, time * 0.22 if motion_on else 0.0)
			# 探索环外围三处对称轻柔星芒，将视线自然凝聚到五官且绝不偏心标示嘴部
			var sp_r1: float = 8.5 + (2.6 * sin(time * 3.4) if motion_on else 0.0)
			var sp_r2: float = 7.5 + (2.2 * sin(time * 3.4 + 1.8) if motion_on else 0.0)
			sparkle(face_c + Vector2(-(rx + 18.0), -12.0), sp_r1, HONEY)
			sparkle(face_c + Vector2(rx + 18.0, -24.0), sp_r2, CREAM)
			sparkle(face_c + Vector2(0.0, ry + 14.0), sp_r2 * 0.88, CREAM)
			# 探索环右侧外缘柔和巡游的“点一点”探索小手（沿五官高度柔和巡游并指向整片面部区，零剧透）
			var wander_y: float = sin(time * 2.0) * (ry * 0.36) if motion_on else 8.0
			var tap_k: float = (sin(time * 4.2) + 1.0) * 0.5 if motion_on else 0.65
			var tip_p: Vector2 = Vector2(face_c.x + rx + 14.0 - tap_k * 5.0, face_c.y + wander_y)
			draw_circle(tip_p, 11.0 + 7.5 * tap_k, Color("#fff6d4", 0.64 - 0.30 * tap_k), false, 2.8, true)
			draw_circle(tip_p, 5.5 + 3.5 * tap_k, Color(HONEY, 0.72 - 0.28 * tap_k), false, 2.2, true)
			_draw_play_hand(tip_p + Vector2(2.0, 2.0), 1.08, -0.78, 0.94)
		4:
			var n: int = int(s.round_no)
			requested_gifts(n)
			var gift_names: Array[String] = ["装进一朵花", "装进两颗爱心", "装进三颗星星"]
			foot(gift_names[n] + "，再点对勾")
			if pulse:
				var total: int = int(s.count(s.gift_bits))
				if total == n + 1:
					hint(Vector2(1053.0, 599.0 + float(g.layout.foot_shift)))
				elif total > n + 1:
					hint(Vector2(467.0 + 120.0 * float(total - 1), 471.0))
				else:
					for i in 4:
						if not (int(s.gift_bits) & (1 << i)):
							hint(Vector2(391.0 + float(i) * 170.0, 277.0))
							break
			for i in 4:
				if int(s.gift_bits) & (1 << i):
					draw_circle(Vector2(391.0 + float(i) * 170.0, 277.0), 39.0, Color(1.0, 1.0, 0.83, 0.55), false, 3.0, true)

## 仅限 play_view 使用：绘本风圆润 Q 版奶油小手（以食指指尖为原点，零 inkbox 缓存污染）。
func _draw_play_hand(p: Vector2, scale_k: float, tilt: float, alpha: float) -> void:
	if alpha <= 0.02:
		return
	var a: float = clampf(alpha, 0.0, 1.0)
	var sh_col: Color = Color(0.38, 0.20, 0.12, 0.26 * a)
	var rim_col: Color = Color(0.56, 0.31, 0.18, a)
	var fill_col: Color = Color(1.0, 0.99, 0.96, a)
	var cuff_col: Color = Color(0.97, 0.51, 0.44, a)
	draw_set_transform(p, tilt, Vector2.ONE * scale_k)
	# 1. 柔和暖底影
	var sh: Vector2 = Vector2(2.0, 3.2)
	line([Vector2(0.0, 2.0) + sh, Vector2(3.5, 16.5) + sh], sh_col, 10.2, true)
	draw_circle(Vector2(8.0, 21.5) + sh, 11.4, sh_col, true, -1.0, true)
	draw_circle(Vector2(14.5, 16.5) + sh, 5.2, sh_col, true, -1.0, true)
	# 2. 圆润暖棕外廓
	line([Vector2(0.0, 2.0), Vector2(3.5, 16.5)], rim_col, 10.4, true)
	line([Vector2(-4.5, 16.0), Vector2(3.0, 21.5)], rim_col, 8.4, true)
	draw_circle(Vector2(9.2, 13.5), 5.0, rim_col, true, -1.0, true)
	draw_circle(Vector2(13.8, 15.5), 4.8, rim_col, true, -1.0, true)
	draw_circle(Vector2(17.2, 18.6), 4.4, rim_col, true, -1.0, true)
	draw_circle(Vector2(8.0, 21.5), 11.4, rim_col, true, -1.0, true)
	# 3. 奶油白小手套内芯
	line([Vector2(0.0, 2.0), Vector2(3.5, 16.5)], fill_col, 6.4, true)
	line([Vector2(-4.5, 16.0), Vector2(3.0, 21.5)], fill_col, 4.8, true)
	draw_circle(Vector2(9.2, 13.5), 3.3, fill_col, true, -1.0, true)
	draw_circle(Vector2(13.8, 15.5), 3.1, fill_col, true, -1.0, true)
	draw_circle(Vector2(17.2, 18.6), 2.8, fill_col, true, -1.0, true)
	draw_circle(Vector2(8.0, 21.5), 9.4, fill_col, true, -1.0, true)
	# 4. 温暖蜜桃小袖口饰条与掌心轻高光
	line([Vector2(4.0, 30.8), Vector2(15.5, 29.0)], rim_col, 6.4, true)
	line([Vector2(4.0, 30.8), Vector2(15.5, 29.0)], cuff_col, 3.8, true)
	draw_circle(Vector2(6.0, 19.2), 2.4, Color(1.0, 0.95, 0.84, 0.72 * a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

## 仅限 play_view 使用：绘制柔和圆润虚线椭圆，呈现平等可探索区域而不遮挡 3D 主角细节。
func _draw_play_dashed_oval(c: Vector2, rx: float, ry: float, col: Color, width: float, count: int, phase: float) -> void:
	if col.a <= 0.01 or rx < 4.0 or ry < 4.0:
		return
	var n: int = maxi(8, count)
	var step: float = TAU / float(n)
	for i in n:
		var a0: float = float(i) * step + phase
		var a1: float = a0 + step * 0.56
		var seg_pts: PackedVector2Array = PackedVector2Array()
		for k in 6:
			var ang: float = lerpf(a0, a1, float(k) / 5.0)
			seg_pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
		draw_polyline(seg_pts, col, width, true)

func requested_gifts(n:int) -> void:
	# 目标数量由汉字和图案共同表达。托盘里实际摆的礼物仍可拿回来。
	var left:=603-n*25
	inkbox(center(640,141,205+n*50,80),CREAM,34,Color("#ffce80"),4,true)
	text_at(L.LETTERS[n],Vector2(left,139),49,INK,880)
	for j in n+1:
		var q:=Vector2(left+78+j*50,140)
		if n==0:
			for i in 6:draw_circle(q+Vector2.UP.rotated(i*TAU/6)*13,10,Color("#f7809f"),true,-1,true)
			draw_circle(q,9,HONEY,true,-1,true)
		else:emblem(q,22,BERRY if n==1 else Color("#eea329"),"heart" if n==1 else "star")

func board(r:Rect2) -> void:
	inkbox(Rect2(r.position+Vector2(0,10),r.size),Color("#c57a49"),34,Color.TRANSPARENT,0,true)
	inkbox(r,CREAM,34,Color("#ffcc80"),7)
	inkbox(r.grow(-17),Color("#fffbef"),22,Color("#f8d89c"),2)

# 演出过场（reveal）底部播音胶囊：保留原自动过场节奏，去红圆假按钮底，改用纯声纹指示。
func _reveal_caption(title:String) -> void:
	if g != null and bool(g.paused):
		return
	var y:float=648.0+float(g.layout.foot_shift)
	var motion_on:bool=bool(s.motion)
	var w:float=clampf(float(title.length())*27.0+136.0,256.0,680.0)
	var r:Rect2=center(640.0,y,w,54.0)
	inkbox(r,Color("#fff9e9f5"),27,HONEY,2,true)
	# 左侧轻量动态声纹（无红色按钮圆底，避免误导幼儿以为可点）
	var wave_x:float=r.position.x+26.0
	var bar_hs:Array[float]=[10.0,17.0,12.0]
	for b_i in 3:
		var bh:float=bar_hs[b_i]
		if motion_on and bool(s.voice):
			bh*=0.62+0.48*(sin(time*6.2+float(b_i)*1.3)*0.5+0.5)
		var bx:float=wave_x+float(b_i)*7.5
		line([Vector2(bx,y-bh*0.5),Vector2(bx,y+bh*0.5)],CORAL if b_i==1 else HONEY,3.8,true)
	text_at(title,Vector2(640.0+2.0,y),24,INK,730,w-126.0)
	for k in 3:
		var dp:Vector2=Vector2(r.end.x-42.0+float(k)*11.0,y)
		var dy:float=sin(time*5.2-float(k)*0.9)*3.0 if motion_on else 0.0
		draw_circle(dp+Vector2(0.0,dy),3.6,MINT if k==2 else HONEY,true,-1.0,true)

func _draw_dashed_rrect(r:Rect2,rad:float,col:Color,width:float,dash:float,gap:float) -> void:
	var rr:float=minf(rad,minf(r.size.x*0.5,r.size.y*0.5))
	var pts:PackedVector2Array=PackedVector2Array()
	var corners:Array=[
		[Vector2(r.end.x-rr,r.position.y+rr),-PI*0.5,0.0],
		[Vector2(r.end.x-rr,r.end.y-rr),0.0,PI*0.5],
		[Vector2(r.position.x+rr,r.end.y-rr),PI*0.5,PI],
		[Vector2(r.position.x+rr,r.position.y+rr),PI,PI*1.5]
	]
	for item in corners:
		var c_info:Array=item
		var cp:Vector2=c_info[0]
		var a0:float=float(c_info[1])
		var a1:float=float(c_info[2])
		for k in 6:
			var ang:float=lerpf(a0,a1,float(k)/5.0)
			var pt:Vector2=cp+Vector2(cos(ang)*rr,sin(ang)*rr)
			if pts.is_empty() or pts[pts.size()-1].distance_squared_to(pt)>0.01:
				pts.append(pt)
	if pts.size()<2:return
	pts.append(pts[0])
	var step:float=maxf(4.0,dash+gap)
	var acc:float=0.0
	for i in pts.size()-1:
		var a:Vector2=pts[i]
		var b:Vector2=pts[i+1]
		var seg_len:float=a.distance_to(b)
		if seg_len<0.5:continue
		var dir:Vector2=(b-a)/seg_len
		var pos:float=0.0
		while pos<seg_len:
			var phase_pos:float=fmod(acc,step)
			if phase_pos<dash:
				var take:float=minf(dash-phase_pos,seg_len-pos)
				if take>1.0:
					draw_line(a+dir*pos,a+dir*(pos+take),col,width,true)
				var adv:float=maxf(take,minf(0.5,seg_len-pos))
				pos+=adv
				acc+=adv
			else:
				var skip:float=minf(step-phase_pos,seg_len-pos)
				var adv:float=maxf(skip,minf(0.5,seg_len-pos))
				pos+=adv
				acc+=adv

# 让孩子先看见自己改变的实物，再把对应的横收拢到快要读出的字上。
# “口”只提示指认嘴巴，汉字单独出现，避免暗示圆形是正确笔画。
func from_object() -> void:
	if not s.motion:return
	var f:float=smoothstep(0.0,0.86,float(g.gather))
	if f>0.0:
		draw_rect(g.layout.bounds,Color(0.16,0.08,0.04,0.21*f))
		var card_r:Rect2=center(640.0,336.0,468.0,438.0)
		_draw_round_fill(card_r,32.0,Color(CREAM.r,CREAM.g,CREAM.b,f))
		draw_rrect_ring(card_r,32.0,Color(1.0,0.80,0.50,f),6.0)
	if int(s.level)==3:
		if f<0.4:
			var mark:Vector2=L.MOUTH
			for side in [-1,1]:sparkle(mark+Vector2(57.0*float(side),12.0*sin(time*3.0)),13.0,CREAM)
		else:
			_draw_warm_glyph(3,Vector2(640.0,334.0),112.0+120.0*f,Color(INK.r,INK.g,INK.b,f),false)
		return
	for i in int(s.level)+1:
		var p:Vector2=Vector2(708.0,318.0)
		var w:float=187.0
		if int(s.level)==1:
			p=L.SLOTS[i]+Vector2(0.0,-2.0)
			w=187.0+float(i)*95.0
		elif int(s.level)==2:
			p=L.DECKS[i]+Vector2(0.0,-7.0)
			w=float(L.WIDTHS[i])-72.0
		var onset:float=1.24 if int(s.level)==0 else 0.42+0.24*float(i)
		var part:float=1.0 if float(g.gather)>0.0 else smoothstep(onset,onset+0.47,float(g.elapsed))
		if part<=0.0:continue
		var stroke:PackedVector2Array=s.stroke(i)
		var a:Vector2=(p-Vector2(w*0.5,0.0)).lerp((stroke[0]-Vector2(680.0,336.0))*0.41+Vector2(640.0,342.0),f)
		var b:Vector2=(p+Vector2(w*0.5,0.0)).lerp((stroke[1]-Vector2(680.0,336.0))*0.41+Vector2(640.0,342.0),f)
		var end:Vector2=a.lerp(b,part)
		line([a,end],Color(RED.r,RED.g,RED.b,0.6*(1.0-f)),19.0)
		line([a,end],Color("#fff9c2").lerp(INK,f),10.0+10.0*f)
		if f<0.94:sparkle(end,14.0+4.0*sin(time*6.0),WHITE)

func read_view() -> void:
	var lv: int = int(s.level)
	var motion_on: bool = bool(s.motion)
	var is_paused: bool = bool(g.paused)
	var pulse: float = (sin(time * 3.6) * 0.5 + 0.5) if (motion_on and not is_paused) else 0.72
	var idle_em: bool = (not is_paused) and float(g.idle) > 3.2
	# 只读检测卡片热区按压态（不改变 town.gd 热区范围），按压时整卡立体下沉强化整卡可点手感
	var hit_rect: Rect2 = Rect2(394.0, 101.0, 493.0, 478.0)
	var orig_pt: Vector2 = g.origin
	var ptr_pt: Vector2 = g.pointer
	var card_pressed: bool = (
		not is_paused
		and int(g.input_id) != -100
		and str(g.pressed) == ""
		and hit_rect.has_point(orig_pt)
		and hit_rect.has_point(ptr_pt)
	)
	var press_dy: float = 4.0 if card_pressed else 0.0
	var p: Vector2 = Vector2(640.0, 333.0 + press_dy)
	# 严格位于 town.gd 的认读热区 Rect2(394, 101, 493, 478) 内，升级为整卡可按的立体童话明信片
	var r: Rect2 = center(p.x, p.y, 476.0, 442.0)

	# 整张卡片外围柔和呼吸光环（非暂停且未按下时显现，让幼童一眼识别整张卡皆可点压盖章）
	if not is_paused and not card_pressed:
		var outer_pad: float = 4.5 + (2.0 * pulse if motion_on else 1.0)
		var ring_a: float = (0.48 + 0.32 * pulse) if idle_em else (0.32 + 0.24 * pulse)
		draw_rrect_ring(r.grow(outer_pad), 32.0 + outer_pad, Color(HONEY, ring_a), 4.6)
		var halo_pad: float = 9.0 + (2.8 * pulse if motion_on else 1.4)
		var halo_col: Color = CORAL if idle_em else HONEY
		var halo_a: float = (0.24 + 0.20 * pulse) if idle_em else (0.14 + 0.12 * pulse)
		draw_rrect_ring(r.grow(halo_pad), 32.0 + halo_pad, Color(halo_col, halo_a), 2.8)

	# 4 层立体可按明信片信纸基底（加厚玩具糖座，按压时底座同步压缩）
	inkbox(Rect2(r.position + Vector2(0.0, 5.0 if card_pressed else 10.0), r.size), Color("#c57a49"), 32, Color.TRANSPARENT, 0, true)
	inkbox(r, CREAM, 32, UI_HONEY_RIM if card_pressed else UI_CREAM_HI, 4)
	var inner_r: Rect2 = r.grow(-11.0)
	inkbox(inner_r, UI_PAPER_CARD, 22, Color("#f2c683"), 3)
	draw_pill_gloss(r, 32.0)

	# 上下边轻巧航空明信片红/薄荷短斜条装饰，明确“给信盖章”信纸载体
	for side_y in [inner_r.position.y + 8.0, inner_r.end.y - 8.0]:
		var sy: float = float(side_y)
		for k in 14:
			var sx: float = inner_r.position.x + 26.0 + float(k) * 29.0
			if sx + 14.0 > inner_r.end.x - 24.0:
				break
			var stripe_c: Color = Color(CORAL, 0.45) if k % 2 == 0 else Color(MINT, 0.42)
			line([Vector2(sx, sy), Vector2(sx + 12.0, sy)], stripe_c, 3.6, true)

	# 左上角：同一字卡的高清 3D 绘本小邮票图（向内留足边距，与右上印章对称平衡）
	if lv >= 0 and lv < stamps.size():
		var illu_c: Vector2 = Vector2(inner_r.position.x + 60.0, inner_r.position.y + 64.0)
		draw_set_transform(illu_c, -0.055, Vector2.ONE)
		var mini_r: Rect2 = center(0.0, 0.0, 70.0, 70.0)
		stamp_box(mini_r, UI_PAPER_CARD, UI_PAPER_LINE, Color("#d8bd96"), 7, 3.0, 2.0, 11.0, false)
		draw_texture_rect(stamps[lv], mini_r.grow(-6.0), false)
		draw_set_transform(Vector2.ZERO)
		# 右侧极淡邮戳波浪细丝，自然融进明信片肌理
		for w_i in 2:
			var wy: float = illu_c.y - 8.0 + float(w_i) * 13.0
			var wx0: float = illu_c.x + 41.0
			line([
				Vector2(wx0, wy),
				Vector2(wx0 + 8.0, wy - 2.8),
				Vector2(wx0 + 16.0, wy + 2.0),
				Vector2(wx0 + 24.0, wy - 1.2)
			], Color("#dfc39c", 0.65), 1.8, true)

	# 右上角：向内收稳的大号虚线邮戳框（绝不挤到圆角，所有光环严格居中于圆心且收在花边内）
	var seal_c: Vector2 = Vector2(inner_r.end.x - 66.0, inner_r.position.y + 64.0)
	var seal_rad: float = 34.0
	if not is_paused:
		var inner_glow_r: float = seal_rad + 4.0 + (2.0 * pulse if motion_on else 1.0)
		var glow_a: float = (0.42 + 0.32 * pulse) if idle_em else (0.20 + 0.16 * pulse)
		draw_circle(seal_c, inner_glow_r, Color(CORAL, glow_a), false, 3.2, true)
		if idle_em:
			var outer_glow_r: float = seal_rad + 7.5 + (2.0 * pulse if motion_on else 1.0)
			draw_circle(seal_c, outer_glow_r, Color(HONEY, 0.34 + 0.28 * pulse), false, 2.4, true)
	draw_circle(seal_c, seal_rad, Color("#fff1e3"), true, -1.0, true)
	_draw_dashed_circle(seal_c, seal_rad, CORAL, 3.0, 14)
	_draw_dashed_circle(seal_c, seal_rad - 6.5, Color(CORAL, 0.45), 1.6, 12)
	symbol("mail", seal_c + Vector2(0.0, -7.0), 11.5, CORAL)
	text_at("盖章", seal_c + Vector2(0.0, 14.0), 16, CORAL, 880, 56.0)

	# 拼音与淡暖基线（留足与大字的呼吸纵距）
	var pin: String = str(L.PINYIN[lv])
	text_at(pin, Vector2(p.x, r.position.y + 52.0), 38, RED, 730, 180.0)
	draw_dashed_line(Vector2(p.x - 62.0, r.position.y + 75.0), Vector2(p.x + 62.0, r.position.y + 75.0), UI_PAPER_LINE, 2.0, 7.0)

	# 中央轻柔田字暖纸衬垫 + 活泼亲切圆体大字（保持原字形与笔画不变）
	var glyph_c: Vector2 = Vector2(p.x, p.y - 7.0)
	var pad_r: Rect2 = center(glyph_c.x, glyph_c.y, 244.0, 186.0)
	inkbox(pad_r, Color("#fffaf0"), 22, Color("#f0ddc0"), 2)
	draw_dashed_line(Vector2(pad_r.position.x + 18.0, glyph_c.y), Vector2(pad_r.end.x - 18.0, glyph_c.y), Color(0.89, 0.78, 0.67, 0.52), 1.8, 8.0)
	draw_dashed_line(Vector2(glyph_c.x, pad_r.position.y + 14.0), Vector2(glyph_c.x, pad_r.end.y - 14.0), Color(0.89, 0.78, 0.67, 0.52), 1.8, 8.0)
	_draw_warm_glyph(lv, glyph_c, 210.0, INK, true)

	# 词组软糖底条：目标字以与拼音一致的珊瑚红高亮，非目标字用柔和圆体
	var w_phrase: String = ["一张信纸", "两个夹子", "三块木板", "开口说话"][lv]
	var phrase_c: Vector2 = Vector2(p.x, r.end.y - 103.0)
	var phrase_r: Rect2 = center(phrase_c.x, phrase_c.y, 236.0, 44.0)
	inkbox(phrase_r, Color("#fff7e2"), 22, UI_PAPER_LINE, 2)
	_draw_highlighted_phrase(w_phrase, str(s.letter()), phrase_c, 29, JADE, RED, 208.0)

	# 卡内底部明确可点暗示带：柔和触控小手波纹 + 清晰文案，直觉传达整张卡片皆可点击盖章
	var tap_c: Vector2 = Vector2(p.x, r.end.y - 51.0)
	var tap_r: Rect2 = center(tap_c.x, tap_c.y, 256.0, 38.0)
	if idle_em and not card_pressed:
		var tap_pad: float = 2.5 + (1.5 * pulse if motion_on else 0.8)
		draw_rrect_ring(tap_r.grow(tap_pad), 19.0 + tap_pad, Color(CORAL, 0.34 + 0.30 * pulse), 2.5)
	inkbox(tap_r, UI_READ_TAP_FILL, 19, UI_READ_TAP_RIM, 2)
	_draw_read_tap_cue(Vector2(tap_r.position.x + 28.0, tap_c.y), pulse, motion_on and not is_paused, idle_em)
	text_at("点卡片都能盖章", Vector2(tap_c.x + 15.0, tap_c.y - 0.5), 20, UI_READ_TAP_TEXT, 880, 198.0)

	foot("碰一碰，给信盖章")
	for j in [-1, 1]:
		sparkle(p + Vector2(float(j) * 258.0, 74.0 * float(j)), 12.5 + (4.0 * sin(time * 3.0 + 2.0 * float(j)) if (motion_on and not is_paused) else 0.0), CREAM)


func _draw_read_tap_cue(p: Vector2, pulse: float, motion_on: bool, emphasized: bool) -> void:
	# 卡片底部触摸涟漪 + Q 版轻点小手图标（纯基础图元绘制，零 inkbox 缓存污染，低动态静止清晰）
	var tp: Vector2 = p + Vector2(-3.0, -3.5)
	var wave_r: float = 9.0 + (2.2 * pulse if motion_on else 1.0)
	var wave_a: float = (0.62 + 0.30 * pulse) if emphasized else (0.45 + 0.25 * pulse)
	draw_arc(tp, wave_r, PI * 0.82, PI * 2.18, 16, Color(CORAL, wave_a), 2.2, true)
	draw_arc(tp, 5.2, PI * 0.88, PI * 2.12, 12, Color(CORAL, 0.85), 2.0, true)
	draw_circle(tp, 2.6, CORAL, true, -1.0, true)
	var tap_bob: float = (-1.8 * pulse) if motion_on else 0.0
	var hp: Vector2 = tp + Vector2(3.5, 4.5 + tap_bob)
	var tip_pt: Vector2 = hp + Vector2(-2.2, -3.6)
	var mid_pt: Vector2 = hp + Vector2(2.2, 3.6)
	var palm_pt: Vector2 = hp + Vector2(4.0, 6.0)
	var thumb_pt: Vector2 = hp + Vector2(-0.6, 5.2)
	# 暖棕轻外描边 + 奶油白手套填充，小尺寸清晰不糊
	line([tip_pt, mid_pt], BROWN, 7.0, true)
	draw_circle(palm_pt, 6.8, BROWN, true, -1.0, true)
	draw_circle(thumb_pt, 3.8, BROWN, true, -1.0, true)
	line([tip_pt, mid_pt], UI_CREAM_HI, 4.4, true)
	draw_circle(palm_pt, 5.2, UI_CREAM_HI, true, -1.0, true)
	draw_circle(thumb_pt, 2.5, UI_CREAM_HI, true, -1.0, true)

func envelope() -> void:
	var lv: int = int(s.level)
	var r: Rect2 = L.LETTER_BOX
	inkbox(r, CREAM, 21, Color("#ffcd7e"), 5, true)
	for j in 17:
		for dy in [-1, 1]:
			var start: Vector2 = Vector2(404.0 + float(j) * 28.0, 173.0 + 63.0 * float(dy))
			line([start, start + Vector2(14.0, 0.0)], MINT if j % 2 == 0 else CORAL, 5.0)
	var art_box: Rect2 = center(464.0, 173.0, 106.0, 106.0)
	inkbox(art_box.grow(3.0), UI_PAPER_CARD, 12, Color("#ebd3ae"), 2)
	draw_texture_rect(stamps[lv], art_box, false)
	var phrase: String = ["几只蝴蝶？", "几个夹子？", "几块木板？", "张（　）笑一笑"][lv]
	text_at(phrase, Vector2(629.0, 171.0), 31, INK, 880, 205.0)
	inkbox(center(806.0, 173.0, 107.0, 102.0), Color("#fffdf1"), 14, CORAL, 3)
	if not s.voice or s.assisted:
		_draw_warm_glyph(mini(3, lv), L.SEAL_CENTER, 66.0, Color("#cbab88"), false)
	elif g.pending == "":
		symbol("mail", L.SEAL_CENTER, 30.0, Color("#e8ba86"))
	if g.dragging and g.selected >= 0:
		hint(L.SEAL_CENTER + Vector2(46.0, -39.0))

func seal(p: Vector2, w: float, tint: Color) -> void:
	inkbox(center(p.x, p.y, w, w), CREAM, 14, tint, 6, true)
	inkbox(center(p.x, p.y, w - 19.0, w - 19.0), Color("#fffdf6"), 9, tint, 2)
	var lv: int = int(s.level)
	if lv >= 0 and lv < 4:
		_draw_warm_glyph(lv, p, w * 0.72, tint, false)
	else:
		text_at(s.letter(), p, int(w * 0.7), tint, 880, w - 20.0)

func sealed() -> void:
	var sending:bool=g.pending=="seal"
	if sending:envelope()
	var f:=smoothstep(0,.39,g.seal_age) if s.motion else 1.0
	var dest:Vector2=L.SEAL_CENTER if sending else Vector2(640,337)
	var p:Vector2=g.seal_from.lerp(dest,f)
	p.y-=sin(PI*f)*57
	var width:=lerpf(178,99 if sending else 202,f)
	var bump:=sin(PI*clampf((g.seal_age-.38)/.28,0,1)) if s.motion else .0
	seal(p,width*(1.0-.13*bump),RED if sending else JADE)
	if f>.94:
		for j in 6:
			var angle:=TAU*j/6
			var offset:=Vector2(cos(angle),sin(angle))*(width*.74+21*bump)
			sparkle(dest+offset,10+8*bump,WHITE)
	foot(L.WORDS[s.level] if sending else "找对啦！",466 if sending else 535)

func quiz_view() -> void:
	var label_: String = "选一枚邮票" if int(s.level) == 2 else "选一枚印章"
	if int(s.level) == 4:
		label_ = "开（　）说话"
	if not s.voice or s.assisted:
		label_ += "　“" + L.LETTERS[mini(3, int(s.level))] + "”"
	if g.mailing():
		envelope()
	else:
		foot(label_, 173.0)
	for i in s.order.size():
		var r: Rect2 = g.choice_box(i)
		var wrong: bool = int(g.wrong) == i and float(g.shake) > 0.0
		if wrong and s.motion:
			r.position.x += sin(float(g.shake) * 35.0) * 6.0
		var cho: String = str(s.order[i])
		var marked: bool = bool(s.assisted) and cho == L.LETTERS[mini(int(s.level), 3)]
		var base: Color = MINT if marked else (CORAL if not wrong else Color("#de9a69"))
		inkbox(Rect2(r.position + Vector2(0.0, 12.0), r.size), base.darkened(0.22), 28, Color.TRANSPARENT, 0, true)
		inkbox(r, CREAM, 28, base, 6)
		inkbox(r.grow(-17.0), Color("#fffcf0"), 16, Color("#e1ac67"), 2)
		if int(s.level) == 2 or g.mailing():
			for off in [-1, 1]:
				for j in range(21, int(r.size.x - 10.0), 17):
					draw_circle(Vector2(r.position.x + float(j), r.get_center().y + float(off) * r.size.y * 0.5), 4.0, CREAM)
		var glyph_col: Color = Color("#bca38b") if (g.dragging and int(g.selected) == i) else INK
		var letter_idx: int = L.LETTERS.find(cho)
		if letter_idx >= 0:
			_draw_warm_glyph(letter_idx, r.get_center(), 138.0, glyph_col, not (g.dragging and int(g.selected) == i))
		else:
			text_at(cho, r.get_center(), 135, glyph_col, 730, 168.0)
		if marked and not bool(g.paused):
			hint(r.get_center() + Vector2(67.0, -82.0))
	if int(s.level) != 4:
		var dot_y: float = minf(554.0, 642.0 + float(g.layout.foot_shift) - 46.0)
		for i in 2:
			var c: Vector2 = Vector2(616.0 + 48.0 * float(i), dot_y)
			draw_circle(c, 14.0, MINT if i < int(s.round_no) else CREAM, true, -1.0, true)
			if i < int(s.round_no):
				symbol("yes", c, 9.0, WHITE)
	if g.mailing():
		foot("点一下，或者拖到信上", 642.0)
		if g.dragging and int(g.selected) >= 0:
			var at: Vector2 = g.pointer + Vector2(0.0, -34.0)
			inkbox(center(at.x, at.y, 128.0, 128.0), CREAM, 18, RED, 6, true)
			var drag_ch: String = str(s.order[int(g.selected)])
			var drag_idx: int = L.LETTERS.find(drag_ch)
			if drag_idx >= 0:
				_draw_warm_glyph(drag_idx, at, 92.0, RED, false)
			else:
				text_at(drag_ch, at, 89, RED, 880, 105.0)
	else:
		foot("听一听，再点字" if s.voice else "找到相同的字", 642.0)

func trace_view() -> void:
	var lv: int = int(s.level)
	var cur_w: int = int(s.writing)
	var total_s: int = L.PATHS[lv].size()
	var motion_on: bool = bool(s.motion)
	var demo_t: float = float(g.demo)
	var demo_on: bool = demo_t >= 0.0
	var foot_s: float = float(g.layout.foot_shift)
	var stroke_w: float = 42.0

	# 依据实际底栏按钮顶边与顶部五步条底边自适应画板高度，防止长屏手机底部描红滑出误触按钮
	var def_trace_y: float = (642.0 if foot_s < 0.0 else 635.0) + foot_s
	var demo_r: Rect2 = _control_rect("demo", center(398.0, def_trace_y, 208.0, 83.0))
	var skip_r: Rect2 = _control_rect("skip_trace", center(946.0, def_trace_y, 200.0, 83.0))
	var btn_vis_top: float = minf(demo_r.position.y, skip_r.position.y) + 3.0
	var strip_bot: float = float(g.layout.top_y) + 26.0
	var board_bot: float = clampf(btn_vis_top - 40.0, 495.0, 569.0)
	var squeeze: float = maxf(0.0, 569.0 - board_bot)
	var min_board_top: float = minf(103.0, strip_bot + 11.0)
	var board_top: float = clampf(103.0 - squeeze * 0.25, min_board_top, 103.0)
	var board_r: Rect2 = Rect2(365.0, board_top, 630.0, board_bot - board_top)
	var y_shift: float = clampf(board_r.get_center().y - 336.0, -18.0, 0.0)

	board(board_r)
	if absf(board_top - 103.0) < 0.5 and absf(board_bot - 569.0) < 0.5:
		draw_multiline(diagonals, Color("#f2dec5"), 2.0, true)
		draw_multiline(centerlines, Color("#e5bea8"), 2.0, true)
	else:
		var inner_r: Rect2 = board_r.grow(-17.0)
		var grid_cy: float = 336.0 + y_shift
		var diag_hy: float = maxf(20.0, minf(173.0, minf(grid_cy - inner_r.position.y, inner_r.end.y - grid_cy) - 14.0))
		var diag_hx: float = 211.0 * (diag_hy / 173.0)
		draw_dashed_line(Vector2(680.0 - diag_hx, grid_cy - diag_hy), Vector2(680.0 + diag_hx, grid_cy + diag_hy), Color("#f2dec5"), 2.0, 10.0)
		draw_dashed_line(Vector2(680.0 - diag_hx, grid_cy + diag_hy), Vector2(680.0 + diag_hx, grid_cy - diag_hy), Color("#f2dec5"), 2.0, 10.0)
		draw_dashed_line(Vector2(390.0, grid_cy), Vector2(970.0, grid_cy), Color("#e5bea8"), 2.0, 10.0)
		draw_dashed_line(Vector2(680.0, inner_r.position.y + 11.0), Vector2(680.0, inner_r.end.y - 11.0), Color("#e5bea8"), 2.0, 10.0)

	# 右上净空区补精巧拼音 + 示范小字章，随画板顶边保持一致内边距
	var ref_r: Rect2 = Rect2(894.0, board_top + 27.0, 74.0, 88.0)
	inkbox(Rect2(ref_r.position + Vector2(0.0, 3.0), ref_r.size), Color("#ead8be"), 16)
	inkbox(ref_r, Color("#fff8e4"), 16, Color("#f2c482"), 2)
	text_at(str(L.PINYIN[lv]), Vector2(ref_r.get_center().x, ref_r.position.y + 21.0), 19, RED, 730, 64.0)
	draw_dashed_line(
		Vector2(ref_r.position.x + 12.0, ref_r.position.y + 36.0),
		Vector2(ref_r.end.x - 12.0, ref_r.position.y + 36.0),
		Color("#ebd2b2"),
		1.6,
		5.0
	)
	_draw_warm_glyph(lv, Vector2(ref_r.get_center().x, ref_r.position.y + 62.0), 38.0, INK, false)

	# 第一遍（底层）：尚未描到的未来笔画（分段圆角绘制，消除“口”右上直角与右下圆角失调）
	for i in total_s:
		if i <= cur_w:
			continue
		var future_path: PackedVector2Array = _trace_visual_stroke(lv, i, y_shift)
		_draw_trace_stroke(future_path, Color("#e6d5be"), stroke_w)

	# 第二遍（中层）：已完成的薄荷软糖笔画
	for i in total_s:
		if i >= cur_w:
			continue
		var done_path: PackedVector2Array = _trace_visual_stroke(lv, i, y_shift)
		_draw_trace_stroke(done_path, MINT, stroke_w)
		_draw_trace_stroke(done_path, Color(1.0, 0.99, 0.94, 0.28), 10.0)

	# 第三遍（顶层）：当前笔严丝合缝高亮轨道、流光、高对比方向箭、孩子笔迹与方向感起笔亮点
	if cur_w >= 0 and cur_w < total_s:
		var logic_path: PackedVector2Array = s.stroke(cur_w)
		var path: PackedVector2Array = _trace_visual_stroke(lv, cur_w, y_shift)
		var seg_count: int = path.size() - 1

		# 先铺与未来笔画等宽的柔光内衬，再铺等宽蜜桃主轨，严丝合缝贴合底模绝不上下溢出
		var halo_w: float = (stroke_w + 18.0) if bool(g.pen.guided()) else (stroke_w + 12.0)
		_draw_trace_stroke(path, Color(1.0, 0.91, 0.68, 0.72), halo_w)
		_draw_trace_stroke(path, Color("#f7c882"), stroke_w)

		var continuing: bool = bool(g.pen.has_ink()) and not demo_on
		var pen_active: bool = bool(g.pen.active)
		var vis_ink: PackedVector2Array = _trace_visual_ink(logic_path, path)
		var head: Vector2 = vis_ink[vis_ink.size() - 1] if (continuing and vis_ink.size() > 0) else path[0]
		var end_pt: Vector2 = path[path.size() - 1]
		var head_dir: Vector2 = _trace_head_dir(path, continuing)

		# 非示范且未起笔时，先画下层柔和流光点（置于方向箭头下层，绝不遮挡箭头轮廓）
		if motion_on and not demo_on and not continuing and not pen_active and seg_count > 0:
			var flow_f: float = fmod(time * 0.46, 1.0)
			var flow_sample: Dictionary = _trace_sample_path(path, flow_f)
			var flow_pt: Vector2 = flow_sample["pos"]
			var dist_head: float = flow_pt.distance_to(head)
			var edge_a: float = smoothstep(0.0, 0.14, flow_f) * smoothstep(1.0, 0.86, flow_f)
			var flow_a: float = edge_a * smoothstep(32.0, 62.0, dist_head)
			if flow_a > 0.05:
				draw_circle(flow_pt, 16.0, Color(1.0, 0.96, 0.76, 0.48 * flow_a), true, -1.0, true)
				draw_circle(flow_pt, 9.0, Color(1.0, 1.0, 0.96, 0.78 * flow_a), true, -1.0, true)

		# 沿各段绘制醒目高对比度方向箭（避开起笔亮点与终点圈，长段放 2 枚更直觉）
		for j in seg_count:
			var p0: Vector2 = path[j]
			var p1: Vector2 = path[j + 1]
			var seg_len: float = p0.distance_to(p1)
			if seg_len < 60.0:
				continue
			var d: Vector2 = p0.direction_to(p1)
			var fracs := PackedFloat32Array([0.38, 0.68]) if seg_len >= 240.0 else PackedFloat32Array([0.52])
			for frac_v in fracs:
				var loc: Vector2 = p0.lerp(p1, float(frac_v))
				if loc.distance_to(head) < 46.0 or loc.distance_to(end_pt) < 40.0:
					continue
				_draw_trace_arrow(loc, d)

		# 横折拐角轻巧柔和圆点提示（仅在两段折笔处指示“先向右再向下拐”）
		if seg_count >= 2:
			var corner_pt: Vector2 = path[1]
			if head.distance_to(corner_pt) >= 34.0:
				draw_circle(corner_pt, 8.0, Color("#fff8e4"), true, -1.0, true)
				draw_circle(corner_pt, 4.4, BROWN, true, -1.0, true)

		# 柔和淡薄荷终点收笔圈（不与起笔亮点争焦点）
		if head.distance_to(end_pt) >= 44.0:
			draw_circle(end_pt, 11.0, Color("#fffdf3"), true, -1.0, true)
			draw_circle(end_pt, 11.0, MINT, false, 2.8, true)
			draw_circle(end_pt, 4.0, MINT, true, -1.0, true)

		# 示范进度轨迹（浅橘示范线 + 暖金领跑光点）
		if demo_on and seg_count > 0:
			var demo_f: float = clampf(demo_t / 1.6, 0.0, 1.0)
			var demo_sample: Dictionary = _trace_sample_path(path, demo_f)
			var demo_seg: int = int(demo_sample["seg"])
			var demo_pt: Vector2 = demo_sample["pos"]
			var sofar: PackedVector2Array = PackedVector2Array()
			for k in demo_seg + 1:
				sofar.append(path[k])
			if sofar.is_empty() or sofar[sofar.size() - 1].distance_squared_to(demo_pt) > 0.25:
				sofar.append(demo_pt)
			_draw_trace_stroke(sofar, Color("#ff9563"), 28.0)
			draw_circle(demo_pt, 19.0, Color(HONEY, 0.44), true, -1.0, true)
			draw_circle(demo_pt, 12.5, WHITE, true, -1.0, true)
			draw_circle(demo_pt, 8.2, HONEY, true, -1.0, true)

		# 孩子已描薄荷笔迹（精确映射至视觉路径，零偏移）
		if vis_ink.size() > 1:
			_draw_trace_stroke(vis_ink, MINT, 36.0)
			_draw_trace_stroke(vis_ink, Color(1.0, 0.99, 0.94, 0.25), 9.0)

		# 最顶层：清晰带行笔指向的起笔亮点章（呼应语音“从亮点出发/小星星”，杜绝倒笔误解）
		if pen_active:
			draw_circle(head, 20.0, Color(1.0, 1.0, 1.0, 0.92), false, 3.6, true)
			draw_circle(head, 9.0, MINT, true, -1.0, true)
		elif demo_on:
			var demo_dir: Vector2 = path[0].direction_to(path[1]) if path.size() >= 2 else Vector2.RIGHT
			_draw_trace_start_marker(path[0], demo_dir, false, true)
		else:
			_draw_trace_start_marker(head, head_dir, motion_on, false)

	# 底部居中奶油软糖进度胶囊（对齐画板中轴 x=680 并避开左右按钮，暂停时隐藏以免被弹窗底边横切）
	if not bool(g.paused):
		var pill_w: float = 224.0
		var pill_h: float = 56.0
		var pill_y: float = demo_r.get_center().y
		var min_cx: float = demo_r.end.x + pill_w * 0.5 + 16.0
		var max_cx: float = skip_r.position.x - pill_w * 0.5 - 16.0
		var pill_cx: float = clampf(680.0, min_cx, max_cx) if min_cx <= max_cx else (demo_r.end.x + skip_r.position.x) * 0.5
		var pill_r: Rect2 = center(pill_cx, pill_y, pill_w, pill_h)
		inkbox(Rect2(pill_r.position + Vector2(0.0, 5.0), pill_r.size), Color("#d8b992"), 27, Color.TRANSPARENT, 0, true)
		inkbox(pill_r, CREAM, 27, Color("#f2c482"), 3)
		var stroke_txt: String = "第 %d 笔 / 共 %d 笔" % [mini(cur_w + 1, total_s), total_s]
		text_at(stroke_txt, Vector2(pill_cx, pill_y - 6.0), 22, INK, 880, pill_w - 28.0)
		if total_s > 0:
			var bar_w: float = 132.0
			var bar_y: float = pill_y + 13.5
			line([Vector2(pill_cx - bar_w * 0.5, bar_y), Vector2(pill_cx + bar_w * 0.5, bar_y)], Color("#eadbc5"), 6.0, true)
			var ratio: float = clampf(float(cur_w) / float(total_s), 0.0, 1.0)
			if ratio > 0.01:
				var fill_w: float = maxf(10.0, bar_w * ratio)
				line([Vector2(pill_cx - bar_w * 0.5, bar_y), Vector2(pill_cx - bar_w * 0.5 + fill_w, bar_y)], MINT, 6.0, true)


func _trace_sample_path(path: PackedVector2Array, frac: float) -> Dictionary:
	var n: int = path.size()
	if n <= 1:
		return {"seg": 0, "pos": path[0] if n == 1 else Vector2.ZERO}
	var total_len: float = 0.0
	for i in n - 1:
		total_len += path[i].distance_to(path[i + 1])
	if total_len <= 0.01:
		return {"seg": 0, "pos": path[0]}
	var target: float = clampf(frac, 0.0, 1.0) * total_len
	var acc: float = 0.0
	for i in n - 1:
		var seg_len: float = path[i].distance_to(path[i + 1])
		if acc + seg_len >= target or i == n - 2:
			var local_f: float = clampf((target - acc) / maxf(seg_len, 0.001), 0.0, 1.0)
			return {"seg": i, "pos": path[i].lerp(path[i + 1], local_f)}
		acc += seg_len
	return {"seg": n - 2, "pos": path[n - 1]}

func speak_view() -> void:
	var step: String = str(g.reader.status)
	var motion_on: bool = bool(s.motion)
	var voyaging: bool = str(g.mode) == "voyage"

	if bool(g.reader.dialog()):
		_speak_parent_dialog(step, motion_on)
		return

	var on: bool = step == "listening"
	var arming: bool = step == "arming" or step == "starting"
	var checking: bool = step == "checking"
	var need_retry: bool = step == "quiet" or step == "retry"
	var blocked: bool = step == "unavailable" or step == "settings"

	# 远行模式下补齐顶栏标题胶囊（原篇 lesson 已有顶部五步条 strip，避免重绘冲突）
	if voyaging:
		var top_title: String = "认真听你读" if on else ("正在听清啦" if checking else "大声读一读")
		title_chip(top_title)

	# 读取主题色（远行取当前区色，原篇沿用暖蜂蜜色）
	var zone_tone: Color = HONEY
	var zone_acc: Color = MINT
	var py: String = ""
	var glyph: String = ""
	var illus_tex: Texture2D = null
	var cur_card: Dictionary = {}
	if voyaging:
		var z_idx: int = int(g.trip.zone)
		cur_card = g.trip.card()
		zone_tone = g.trip.tone(z_idx)
		zone_acc = g.trip.accent(z_idx)
		py = str(cur_card.get("py", ""))
		glyph = str(cur_card.get("c", ""))
		illus_tex = g.trip.illustration(int(g.trip.index))
	else:
		py = str(L.PINYIN[int(s.level)])
		glyph = str(s.letter())

	# 中央 4 层软糖发声大字卡（依据底栏麦克风按钮顶边在紧凑横屏下等比微收，稳留在原点击热区内且为下方线索留足呼吸距）
	var foot_s: float = float(g.layout.foot_shift)
	var def_y: float = 641.0 + foot_s
	var mic_base_r: Rect2 = _control_rect("mic", center(640.0, def_y, 307.0, 95.0))
	var mic_vis_top: float = mic_base_r.position.y + 3.0
	var top_bar_bot: float = float(g.layout.top_y) + 26.0
	var card_bot: float = clampf(mic_vis_top - 129.0, 390.0, 465.5)
	var min_card_top: float = minf(112.5, top_bar_bot + 18.0)
	var card_top: float = clampf(112.5 - maxf(0.0, 465.5 - card_bot) * 0.25, min_card_top, 112.5)
	var card_h: float = card_bot - card_top
	var card_scale: float = card_h / 353.0
	var card_w: float = 391.0 * lerpf(1.0, card_scale, 0.5)
	var r: Rect2 = Rect2(640.0 - card_w * 0.5, card_top, card_w, card_h)
	var card_rim: Color = UI_HONEY_RIM
	var card_base: Color = UI_CREAM_BASE
	if on:
		card_rim = MINT
		card_base = Color("#138f7e")
	elif checking:
		card_rim = HONEY
		card_base = Color("#cf9129")
	elif need_retry:
		card_rim = CORAL
		card_base = Color("#c86649")
	elif voyaging:
		card_rim = zone_tone.lerp(CREAM, 0.30)
		card_base = zone_tone.darkened(0.24)

	# 收音中或识别中：卡外柔和呼吸光环（纯折线绘制，绝不污染 inkbox 缓存）
	var pulse: float = (sin(time * 4.2) * 0.5 + 0.5) if motion_on else 0.72
	if on:
		var pad_out: float = 6.0 + (3.0 * pulse if motion_on else 1.5)
		draw_rrect_ring(r.grow(pad_out), 36.0 + pad_out, Color(MINT, 0.34 + 0.28 * pulse), 5.5)
	elif checking:
		draw_rrect_ring(r.grow(7.0), 41.0, Color(HONEY, 0.62), 5.5)

	# 4 层夹心软糖主体：厚糖座 -> 奶油糖体 -> 内嵌纸垫 -> 顶部果冻高光
	inkbox(Rect2(r.position + Vector2(0.0, 9.0), r.size), card_base, 34, Color.TRANSPARENT, 0, true)
	inkbox(r, CREAM, 34, UI_CREAM_HI, 4)
	inkbox(r.grow(-8.0), Color("#fffdf3"), 26, card_rim, 4 if on else 3)
	draw_pill_gloss(r, 34.0)

	# 内垫极轻田字虚线，稳住大字视觉重心并与上方拼音虚线留足呼吸距
	var glyph_y: float = r.position.y + 205.5 * card_scale
	var pad_in: Rect2 = r.grow(-24.0)
	draw_dashed_line(Vector2(pad_in.position.x + 28.0, glyph_y), Vector2(pad_in.end.x - 28.0, glyph_y), Color(0.91, 0.83, 0.73, 0.45), 1.8, 9.0)
	draw_dashed_line(Vector2(640.0, r.position.y + 101.5 * card_scale), Vector2(640.0, r.end.y - 43.5 * card_scale), Color(0.91, 0.83, 0.73, 0.45), 1.8, 9.0)

	# 远行模式左上角精装 4:3 真实绘本小画窗，彻底取代系统扁平 Emoji，维系图字记忆联结
	if voyaging and illus_tex != null:
		var pic_w: float = 76.0 * card_scale
		var pic_h: float = 57.0 * card_scale
		var pic_r: Rect2 = Rect2(r.position.x + 22.0 * card_scale, r.position.y + 20.0 * card_scale, pic_w, pic_h)
		inkbox(Rect2(pic_r.position + Vector2(0.0, 2.0), pic_r.size), Color("#eadbc5"), 10)
		inkbox(pic_r, Color("#fffdf3"), 10, zone_acc.lerp(CREAM, 0.35), 2)
		var art_r: Rect2 = pic_r.grow(-2.5)
		_speak_rounded_illustration(illus_tex, art_r, 8.0)
		draw_rrect_ring(art_r, 8.0, Color(1.0, 0.99, 0.95, 0.90), 1.6)

	# 右上角柔和收音状态小灯（收音中亮薄荷呼吸光点，准备中亮暖金点）
	if on or arming or checking:
		var dot_p: Vector2 = Vector2(r.end.x - 42.0 * card_scale, r.position.y + 42.0 * card_scale)
		var dot_c: Color = MINT if on else HONEY
		draw_circle(dot_p, 13.0 + (3.0 * pulse if motion_on else 1.5), Color(dot_c, 0.28), true, -1.0, true)
		draw_circle(dot_p, 8.5, dot_c, true, -1.0, true)
		draw_circle(dot_p + Vector2(-2.2, -2.5), 2.2, UI_GLOSS_DOT, true, -1.0, true)

	# 拼音与淡暖基线（上提并拉开与大字顶端的纵距，双端均不贴边、不碰左上绘本小窗）
	var py_y: float = r.position.y + 43.5 * card_scale
	var py_line_y: float = r.position.y + 67.5 * card_scale
	draw_dashed_line(Vector2(566.0, py_line_y), Vector2(714.0, py_line_y), Color("#e6cbb0"), 2.0, 7.0)
	text_at(py, Vector2(640.0, py_y), int(roundf(38.0 * lerpf(1.0, card_scale, 0.5))), RED, 730, 190.0)

	# 核心跟读大字（柔和清楚圆体 weight=730，避免过分粗黑，非前四字加轻暖焦糖底影）
	var glyph_sz: int = int(roundf(204.0 * card_scale))
	var is_legacy_glyph: bool = glyph.length() == 1 and "一二三口".find(glyph) >= 0
	if not is_legacy_glyph:
		text_at(glyph, Vector2(640.0, glyph_y + 3.0), glyph_sz, Color(0.43, 0.23, 0.17, 0.14), 730, card_w - 79.0)
	text_at(glyph, Vector2(640.0, glyph_y), glyph_sz, JADE if on else INK, 730, card_w - 79.0)

	# 识别中四角清脆星芒给予即刻鼓励
	if checking:
		var sr: float = 11.0 + (2.5 * sin(time * 6.0) if motion_on else 0.0)
		sparkle(Vector2(r.position.x - 14.0, r.position.y + 36.0), sr, HONEY)
		sparkle(Vector2(r.end.x + 14.0, r.position.y + 42.0), sr * 0.9, MINT)

	# 暂停弹窗覆盖时保留中央字卡，跳过底部状态提示与底栏按钮聚焦光环，防止在弹窗底边外绘出幽灵光环
	if bool(g.paused):
		return

	# --- 状态提示条与软糖音波条（与卡底和下方麦克风按钮环均留清朗呼吸距） ---
	var bar_y: float = minf(518.0, minf(r.end.y + 54.0, mic_vis_top - 75.0))
	var msg: String = "点下面麦克风，读出这个字"
	var chip_kind: String = "ready"
	if bool(g.example):
		if voyaging:
			msg = str(g.trip.card().get("line", ""))
		else:
			msg = str(g.audio.lines["example" + str(int(s.level))][1])
		chip_kind = "example"
	elif on:
		msg = "轮到你啦"
		chip_kind = "listening"
		_speak_wave_bars(bar_y, float(g.reader.volume), motion_on)
	elif arming:
		msg = "麦克风准备中..."
		chip_kind = "arming"
	elif checking:
		msg = "听到啦，正在确认"
		chip_kind = "checking"
	elif step == "quiet":
		msg = "没听清，靠近一点再读吧"
		chip_kind = "retry"
	elif step == "retry":
		msg = "再听一次，读这个字就好"
		chip_kind = "retry"
	elif g.reader.family_mode():
		msg = "跟着读一读，再请家长确认"
	elif step == "unavailable":
		msg = "麦克风暂时不可用，请家长检查"
		chip_kind = "warn"
	elif step == "settings":
		msg = "请家长在权限中打开麦克风"
		chip_kind = "warn"

	_speak_status_chip(msg, bar_y, chip_kind, motion_on)

	# --- 底栏三钮聚焦联动：播例句亮「听例句」、重播字音亮「听读音」、播完聚焦「我来读 / 再试一次」 ---
	if not bool(g.reader.busy()) and not blocked:
		var cur_audio: String = str(g.audio.current)
		var replaying_word: bool = false
		if not bool(g.example) and cur_audio != "":
			if voyaging:
				var word_k: String = str(g.trip.char_key(int(g.trip.index)))
				replaying_word = cur_audio == word_k or cur_audio == "far_retry"
			else:
				var legacy_k: String = "say" + str(int(s.level))
				replaying_word = cur_audio == legacy_k or cur_audio == "mic_retry"

		if bool(g.example):
			var ex_id: String = "trip_example" if voyaging else "example"
			var ex_r: Rect2 = _control_rect(ex_id, center(320.0, def_y, 214.0, 83.0))
			var ex_pad: float = 2.0 + (2.5 * pulse if motion_on else 1.5)
			draw_rrect_ring(ex_r.grow(ex_pad), ex_r.size.y * 0.5 + ex_pad, Color(HONEY, 0.38 + 0.34 * pulse), 4.5)
		elif replaying_word:
			var pro_id: String = "trip_pronounce" if voyaging else "pronounce"
			var pro_r: Rect2 = _control_rect(pro_id, center(960.0, def_y, 214.0, 83.0))
			var pro_pad: float = 2.0 + (2.5 * pulse if motion_on else 1.5)
			draw_rrect_ring(pro_r.grow(pro_pad), pro_r.size.y * 0.5 + pro_pad, Color(HONEY, 0.42 + 0.36 * pulse), 4.8)
			_speak_audio_waves(Vector2(pro_r.end.x + 8.0, pro_r.get_center().y), pulse, motion_on)
			var mic_idle_r: Rect2 = _control_rect("mic", center(640.0, def_y, 307.0, 95.0))
			draw_rrect_ring(mic_idle_r.grow(2.0), mic_idle_r.size.y * 0.5 + 2.0, Color(BERRY, 0.18), 3.5)
		else:
			var mic_r: Rect2 = _control_rect("mic", center(640.0, def_y, 307.0, 95.0))
			var emphasize: bool = need_retry or float(g.idle) > 4.0
			var ring_col: Color = HONEY if need_retry else BERRY
			var inner_a: float = (0.36 + 0.34 * pulse) if emphasize else (0.24 + 0.24 * pulse)
			draw_rrect_ring(mic_r.grow(2.5), mic_r.size.y * 0.5 + 2.5, Color(ring_col, inner_a), 4.8 if emphasize else 4.5)
			if emphasize:
				var out_pad: float = 6.5 + (3.5 * pulse if motion_on else 1.5)
				draw_rrect_ring(mic_r.grow(out_pad), mic_r.size.y * 0.5 + out_pad, Color(HONEY, 0.24 + 0.26 * pulse), 3.2)
				var sp_r: float = 7.5 + (2.5 * pulse if motion_on else 0.0)
				sparkle(Vector2(mic_r.position.x - 14.0, mic_r.get_center().y - 12.0), sp_r, HONEY)
				sparkle(Vector2(mic_r.end.x + 14.0, mic_r.get_center().y - 12.0), sp_r, HONEY)


func _speak_parent_dialog(step: String, motion_on: bool) -> void:
	# 柔和暖莓紫全屏遮罩（严禁死黑灰）
	draw_rect(g.layout.bounds, Color(0.14, 0.08, 0.12, 0.50))

	# 4 层夹心软糖大弹窗（保持 center(640, 347, 724, 461)，完整容纳底部双按钮）
	var dlg_r: Rect2 = center(640.0, 347.0, 724.0, 461.0)
	inkbox(Rect2(dlg_r.position + Vector2(0.0, 10.0), dlg_r.size), Color("#c27d49"), 34, Color.TRANSPARENT, 0, true)
	inkbox(dlg_r, CREAM, 34, UI_CREAM_HI, 5)
	inkbox(dlg_r.grow(-14.0), Color("#fffdf5"), 24, UI_HONEY_RIM, 2)
	draw_pill_gloss(dlg_r, 34.0)

	# 顶部柔和软糖麦克风圆徽章 + 清晰大标题（y=172..210，整体留白均衡）
	var badge_p: Vector2 = Vector2(464.0, 184.0)
	draw_circle(badge_p + Vector2(0.0, 3.0), 25.0, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(badge_p, 25.0, CORAL, true, -1.0, true)
	draw_circle(badge_p, 25.0, UI_CREAM_HI, false, 3.0, true)
	draw_circle(badge_p + Vector2(-8.0, -9.0), 3.0, UI_GLOSS_DOT, true, -1.0, true)
	symbol("mic", badge_p, 13.0, WHITE)
	text_at("请家长听一听" if step=="family" else "请家长开启麦克风", Vector2(656.0, 184.0), 36, INK, 880, 380.0)

	# 分割装饰虚线
	draw_dashed_line(Vector2(374.0, 226.0), Vector2(906.0, 226.0), Color("#ebd2b2"), 2.0, 8.0)

	# 第一段说明：单次触发机制
	text_at("请听孩子读完，再帮忙确认" if step=="family" else "点麦克风后，只听这一次跟读", Vector2(640.0, 260.0), 26, BROWN, 730, 620.0)

	# 核心隐私保障安心胶囊（薄荷奶油底 + 对勾圆章，让家长一眼安心）
	var safe_r: Rect2 = center(640.0, 318.0, 566.0, 56.0)
	inkbox(safe_r, Color("#eafaf6"), 28, Color("#99e3d5"), 2)
	var ck_p: Vector2 = Vector2(safe_r.position.x + 34.0, 318.0)
	draw_circle(ck_p, 15.0, MINT, true, -1.0, true)
	symbol("yes", ck_p, 8.5, WHITE)
	text_at("桌面陪读不使用麦克风" if step=="family" else "声音只在本机识别，不保存、不上传", Vector2(654.0, 317.5), 24, JADE, 880, 488.0)

	# 状态引导条（严格在 y=386，距下方宿主按钮顶边 y=451 留足 42px+ 安全距离）
	if step == "denied":
		var warn_r: Rect2 = center(640.0, 388.0, 500.0, 48.0)
		inkbox(warn_r, Color("#fff1ea"), 24, Color("#f2a88c"), 2)
		text_at("请在应用权限中允许使用麦克风", Vector2(640.0, 387.5), 23, RED, 880, 466.0)
	elif step == "request":
		var wait_r: Rect2 = center(640.0, 388.0, 320.0, 48.0)
		inkbox(wait_r, Color("#fff6d9"), 24, HONEY, 2)
		text_at("等待系统授权", Vector2(624.0, 387.5), 24, BROWN, 880, 240.0)
		for k in 3:
			var dp: Vector2 = Vector2(720.0 + float(k) * 14.0, 388.0)
			var dy: float = sin(time * 5.0 + float(k) * 1.1) * 3.0 if motion_on else 0.0
			draw_circle(dp + Vector2(0.0, dy), 3.8, CORAL, true, -1.0, true)
	else:
		text_at("读出大字，就能收到邮票", Vector2(640.0, 388.0), 24, INK, 730, 580.0)


func _speak_status_chip(msg: String, y: float, kind: String, motion_on: bool) -> void:
	# 非按钮形态的状态提示条：彻底移除与下方主按钮雷同的玫红/珊瑚圆形按钮图标，改用轻巧向下导引箭头防误触
	var bg_c: Color = Color("#fff9ea")
	var edge_c: Color = Color("#edd1a8")
	var txt_c: Color = INK
	var dot_c: Color = MINT
	var show_live_dot: bool = false
	var show_down_cue: bool = false

	match kind:
		"ready":
			show_down_cue = true
		"listening":
			bg_c = Color("#eafaf6")
			edge_c = MINT
			txt_c = JADE
			dot_c = MINT
			show_live_dot = true
		"checking":
			bg_c = Color("#eafaf6")
			edge_c = HONEY
			txt_c = JADE
			dot_c = MINT
			show_live_dot = true
		"arming":
			bg_c = Color("#fff5d8")
			edge_c = HONEY
			txt_c = BROWN
			dot_c = HONEY
			show_live_dot = true
		"retry":
			bg_c = Color("#fff2e6")
			edge_c = Color("#f2a673")
			txt_c = Color("#a84b2c")
			show_down_cue = true
		"example":
			bg_c = Color("#fff8e4")
			edge_c = HONEY
			txt_c = INK
		"warn":
			bg_c = Color("#fff2ec")
			edge_c = Color("#e8a88c")
			txt_c = BROWN

	var extra_w: float = 72.0 if show_live_dot else (64.0 if kind == "example" else 54.0)
	var max_w: float = 200.0 if kind == "listening" else 660.0
	var w: float = clampf(float(msg.length()) * 24.5 + extra_w, 174.0, max_w)
	var chip_r: Rect2 = center(640.0, y, w, 46.0)
	inkbox(chip_r, bg_c, 23, edge_c, 3 if kind == "listening" else 2, false)

	if show_live_dot:
		# 收音/识别/准备中：纯状态小光点（绝不做成大号圆按钮）
		var ic_p: Vector2 = Vector2(chip_r.position.x + 24.0, y)
		var pulse_r: float = 8.5 + (2.5 * sin(time * 6.0) if motion_on else 1.0)
		draw_circle(ic_p, pulse_r, Color(dot_c.r, dot_c.g, dot_c.b, 0.28), true, -1.0, true)
		draw_circle(ic_p, 5.5, dot_c, true, -1.0, true)
		text_at(msg, Vector2(640.0 + 10.0, y - 0.5), 22, txt_c, 730, w - 56.0)
	elif kind == "example":
		# 播例句字幕：左侧轻量焦糖竖条标示，明确是非点击文本字幕
		var bar_x: float = chip_r.position.x + 22.0
		line([Vector2(bar_x, y - 9.0), Vector2(bar_x, y + 9.0)], HONEY, 4.0, true)
		text_at(msg, Vector2(640.0 + 6.0, y - 0.5), 22, txt_c, 730, w - 52.0)
	else:
		text_at(msg, Vector2(640.0, y - 0.5), 22, txt_c, 730, w - 34.0)

	# 待跟读/需重试时：在提示条正下方绘轻盈向下小箭头，直观把视线引向下方真实「我来读」大按钮
	if show_down_cue:
		var cue_bob: float = (sin(time * 4.4) * 0.5 + 0.5) * 3.5 if motion_on else 1.5
		var cue_y: float = chip_r.end.y + 6.0 + cue_bob
		var cue_c: Color = CORAL if kind == "retry" else Color("#d98b54")
		line([Vector2(631.0, cue_y), Vector2(640.0, cue_y + 7.5), Vector2(649.0, cue_y)], CREAM, 6.2, true)
		line([Vector2(631.0, cue_y), Vector2(640.0, cue_y + 7.5), Vector2(649.0, cue_y)], cue_c, 3.2, true)


func _speak_wave_bars(y: float, vol: float, motion_on: bool) -> void:
	# 左右对称 5 根 Q 弹软糖音波柱（收于 x=454..826，绝不碰两侧 3D 角色与中央胶囊）
	var clamped_v: float = clampf(vol, 0.0, 1.0)
	var base_profile: Array = [12.0, 18.0, 22.0, 16.0, 11.0]
	for side_val in [-1, 1]:
		var side: float = float(side_val)
		for i in 5:
			var prof: float = float(base_profile[i])
			var ripple: float = (0.76 + 0.24 * cos(12.0 * time + float(i) * 1.05)) if motion_on else 1.0
			var idle_h: float = prof * (0.75 + 0.25 * ripple)
			var voice_boost: float = (34.0 - 4.5 * absf(2.0 - float(i))) * clamped_v * ripple
			var h_bar: float = clampf(idle_h + voice_boost, 10.0, 48.0)
			var cx: float = 640.0 + side * (122.0 + 16.0 * float(i))
			var p_top: Vector2 = Vector2(cx, y - h_bar * 0.5)
			var p_bot: Vector2 = Vector2(cx, y + h_bar * 0.5)
			line([p_top, p_bot], CREAM, 12.5, true)
			line([p_top, p_bot], MINT, 7.2, true)


func _speak_static_hint(p: Vector2, tint: Color) -> void:
	# 低动态模式下的静态温柔引导标
	draw_circle(p, 21.0, Color(tint.r, tint.g, tint.b, 0.55), false, 3.5, true)
	draw_circle(p, 11.5, WHITE, true, -1.0, true)
	draw_circle(p, 8.0, tint, true, -1.0, true)


func _speak_rounded_illustration(tex: Texture2D, box: Rect2, rad: float) -> void:
	# 跟读页专属圆角绘本裁剪（解包 AtlasTexture，等比 Cover 居中，杜绝拉伸与相邻格串边）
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
	var cr: float = clampf(rad, 0.0, minf(box.size.x, box.size.y) * 0.45)
	if cr < 1.0:
		var src_r: Rect2 = Rect2(uv_min * base_sz, (uv_max - uv_min) * base_sz)
		draw_texture_rect_region(draw_tex, box, src_r, WHITE)
		return
	var pts: PackedVector2Array = _stamp_round_rect(box, cr)
	if pts.size() < 3:
		var src_fb: Rect2 = Rect2(uv_min * base_sz, (uv_max - uv_min) * base_sz)
		draw_texture_rect_region(draw_tex, box, src_fb, WHITE)
		return
	var uvs: PackedVector2Array = PackedVector2Array()
	uvs.resize(pts.size())
	for i in range(pts.size()):
		var pt: Vector2 = pts[i]
		var nx: float = clampf((pt.x - box.position.x) / box.size.x, 0.0, 1.0)
		var ny: float = clampf((pt.y - box.position.y) / box.size.y, 0.0, 1.0)
		uvs[i] = Vector2(lerpf(uv_min.x, uv_max.x, nx), lerpf(uv_min.y, uv_max.y, ny))
	var cols: PackedColorArray = PackedColorArray([WHITE])
	draw_polygon(pts, cols, uvs, draw_tex)


func _speak_audio_waves(origin_p: Vector2, pulse: float, motion_on: bool) -> void:
	# 范读播报期间在「听读音」右侧按钮外缘绘柔和短波纹，明确声音来源而不压按钮文字
	for i in 2:
		var wave_r: float = 10.0 + float(i) * 8.0 + (3.0 * pulse if motion_on else 0.0)
		var wave_a: float = (0.78 - float(i) * 0.24) * (0.65 + 0.35 * pulse)
		draw_arc(origin_p, wave_r, -0.62, 0.62, 14, Color(HONEY, wave_a), 3.4, true)


func _speak_tex_fit(tex: Texture2D, box: Rect2) -> void:
	if tex == null:
		return
	var ts: Vector2 = tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var sc: float = minf(box.size.x / ts.x, box.size.y / ts.y)
	var dst_sz: Vector2 = ts * sc
	var dst_pos: Vector2 = box.position + (box.size - dst_sz) * 0.5
	draw_texture_rect(tex, Rect2(dst_pos, dst_sz), false, WHITE)

func album() -> void:
	title_chip("我的邮票册")
	board(Rect2(244,150,974,416))
	for i in 4:
		var r:=g.album_box(i) as Rect2
		stamp(r,i,s.earned(i),g.page==i)
		text_at(L.TITLES[i],Vector2(r.get_center().x,493),24,BROWN,730,192)
	if g.page>=0:foot(g.audio.lines["word"+str(g.page)][1])
	else:foot("点邮票，听听它的故事" if s.marks>0 else "完成心愿，就能收到邮票")

func finale() -> void:
	title_chip("四枚邮票，四个好朋友")
	var motion_on: bool = bool(s.motion)
	var pulse: float = (sin(time * 3.0) * 0.5 + 0.5) if motion_on else 0.72

	# 小芽两侧开阔蓝天对称陈列四枚真实 3D 纪念邮票（紧凑横屏随角色上提同步轻抬，完整避开角色头顶与底栏）
	var stamp_shift: float = clampf(float(g.layout.foot_shift) * 0.5, -20.0, 0.0)
	var centers: Array[Vector2] = [
		Vector2(310.0, 186.0 + stamp_shift),
		Vector2(426.0, 200.0 + stamp_shift),
		Vector2(854.0, 200.0 + stamp_shift),
		Vector2(970.0, 186.0 + stamp_shift)
	]
	var tilts: Array[float] = [-0.075, 0.048, -0.048, 0.075]
	var stamp_w: float = 94.0
	var stamp_h: float = 114.0

	# 左右两组顶部温柔暖金挂绳，连结纪念邮票成通关彩旗
	for grp in 2:
		var a: Vector2 = centers[grp * 2] + Vector2(-42.0, -64.0)
		var b: Vector2 = centers[grp * 2] + Vector2(0.0, -56.0)
		var c: Vector2 = centers[grp * 2 + 1] + Vector2(0.0, -56.0)
		var d: Vector2 = centers[grp * 2 + 1] + Vector2(42.0, -64.0)
		line([a, b, c, d], Color(UI_HONEY_RIM, 0.78), 3.2, true)
		draw_circle(b, 4.5, HONEY, true, -1.0, true)
		draw_circle(c, 4.5, HONEY, true, -1.0, true)

	for i in 4:
		var bob: float = sin(time * 2.2 + float(i) * 1.15) * 3.5 if motion_on else 0.0
		var pos_c: Vector2 = centers[i] + Vector2(0.0, bob)
		var rot: float = tilts[i]
		var local_r: Rect2 = Rect2(-stamp_w * 0.5, -stamp_h * 0.5, stamp_w, stamp_h)

		# 旋转块内严禁调用 symbol()（其内部会重置 transform），全部邮票绘本与圆润大字在块内画完再复原
		draw_set_transform(pos_c, rot, Vector2.ONE)
		stamp_glow(local_r, Color(1.0, 0.92, 0.58, 0.24 + 0.14 * pulse), 11, 5.0, 5.0, 2.8, 13.0, false)
		stamp_box(local_r, CREAM, UI_HONEY_RIM, UI_CREAM_BASE, 11, 5.0, 2.8, 13.0, false)
		var art_r: Rect2 = Rect2(-37.0, -47.0, 74.0, 74.0)
		inkbox(art_r.grow(2.0), UI_PAPER_CARD, 8, UI_PAPER_LINE, 1)
		if i < stamps.size():
			draw_texture_rect(stamps[i], art_r, false)
		_draw_warm_glyph(i, Vector2(0.0, 41.0), 26.0, INK, false)
		draw_set_transform(Vector2.ZERO)

		# 恢复正立坐标后绘制右上薄荷对勾徽章与微星辉，视觉端正清晰
		var ck_p: Vector2 = pos_c + Vector2(stamp_w * 0.5 - 3.0, -stamp_h * 0.5 + 3.0).rotated(rot)
		draw_circle(ck_p + Vector2(0.0, 2.0), 13.0, UI_SHADOW_WARM, true, -1.0, true)
		draw_circle(ck_p, 13.0, MINT, true, -1.0, true)
		draw_circle(ck_p, 13.0, UI_CREAM_HI, false, 2.2, true)
		symbol("yes", ck_p, 7.6, WHITE)
		sparkle(pos_c + Vector2(-stamp_w * 0.5 - 6.0 if i < 2 else stamp_w * 0.5 + 6.0, -stamp_h * 0.35), 6.5 + 2.2 * pulse, HONEY if i % 2 == 0 else UI_CREAM_HI)

func exit_dialog() -> void:
	draw_rect(g.layout.bounds, Color(0.09, 0.08, 0.16, 0.56))
	_pause_draw_panel(center(640,360,614,300),0.0)
	var seal:=Vector2(640,256)
	draw_circle(seal,34,UI_CREAM_HI)
	draw_circle(seal,30,CORAL)
	symbol("mail",seal,17.0,WHITE)
	text_at("要离开心愿小镇吗？",Vector2(640,332),36,INK,880,548)
	draw_controls()

func settings() -> void:
	draw_rect(g.layout.bounds, Color(0.09, 0.08, 0.16, 0.56))
	var panel_r: Rect2 = g.layout.pause_panel_rect()
	var compact: float = float(g.layout.pause_compact())
	_pause_draw_panel(panel_r, compact)
	var title_sz: int = 34 if compact > 0.5 else 36
	var title_y: float = lerpf(146.0, 149.5, compact)
	text_at("休息一下", Vector2(640.0, title_y), title_sz, INK, 880)
	var toggles: Array = [s.voice, s.music, s.sound, s.motion]
	var labels: Array[String] = ["语音引导", "自然声景", "点击音效", "动态效果"]
	for i in 4:
		var y: float = 205.0 + 74.0 * float(i)
		var on: bool = bool(toggles[i])
		inkbox(Rect2(424.0, y - 25.0, 432.0, 50.0), UI_PAUSE_ROW_FILL, 20, UI_PAUSE_ROW_RIM, 1)
		var ic_p: Vector2 = Vector2(456.0, y)
		draw_circle(ic_p + Vector2(0.0, 1.4), 16.5, UI_SHADOW_WARM, true, -1.0, true)
		draw_circle(ic_p, 16.5, UI_CREAM_HI, true, -1.0, true)
		draw_circle(ic_p, 16.5, UI_PAUSE_ICON_RIM, false, 1.8, true)
		_draw_pause_row_icon(i, ic_p, on)
		text_at(labels[i], Vector2(560.0, y - 0.5), 25, INK, 730)
		_pause_draw_toggle(Vector2(766.0, y), on)
	draw_controls()
	var saves_ok: bool = bool(s.saves_ok) and bool(g.trip.saves_ok)
	var foot_txt: String = "学习时自然声会停下 · " + ("进度已自动保存" if saves_ok else "存档写入失败")
	var btn_fb: Rect2 = center(773.0, float(g.layout.pause_button_y(515.0)), 211.0, 74.0)
	var btn_r: Rect2 = _control_rect("continue", btn_fb)
	var btn_vis_bot: float = btn_r.end.y - 4.0 + 5.5
	var inner_bot: float = panel_r.end.y - lerpf(13.0, 11.0, compact)
	var foot_y: float = (btn_vis_bot + inner_bot) * 0.5
	text_at(foot_txt, Vector2(640.0, foot_y), 18, UI_PAUSE_FOOT_TEXT if saves_ok else RED, 730, panel_r.size.x - 64.0)


func _pause_draw_panel(panel_r: Rect2, compact: float) -> void:
	inkbox(Rect2(panel_r.position + Vector2(0.0, 8.0), panel_r.size), UI_PAUSE_PANEL_BASE, 32, Color.TRANSPARENT, 0, true)
	inkbox(panel_r, CREAM, 32, UI_PAUSE_PANEL_RIM, 5)
	var inset: float = lerpf(13.0, 11.0, compact)
	inkbox(panel_r.grow(-inset), UI_PAUSE_INNER_FILL, 22, UI_PAUSE_INNER_RIM, 2)
	draw_pill_gloss(panel_r, 32.0)


func _pause_draw_toggle(c: Vector2, on: bool) -> void:
	# 暖草绿/浅木米 3D 玩具拨动开关，带凹槽内高光与圆润立体拨钮，融入暖甜绘本质感
	var tr: Rect2 = center(c.x, c.y, 116.0, 44.0)
	var track_fill: Color = UI_PAUSE_ON_TRACK if on else UI_PAUSE_OFF_TRACK
	var track_rim: Color = UI_PAUSE_ON_RIM if on else UI_PAUSE_OFF_RIM
	inkbox(tr, track_fill, 22, track_rim, 2)
	if on:
		line([Vector2(tr.position.x + 20.0, tr.end.y - 6.0), Vector2(tr.end.x - 20.0, tr.end.y - 6.0)], UI_PAUSE_ON_GLOSS, 3.0, true)
	var lbl_p: Vector2 = Vector2(c.x + (-17.0 if on else 17.0), c.y - 0.5)
	if on:
		text_at("开", lbl_p + Vector2(0.0, 1.0), 20, UI_PAUSE_ON_RIM, 880)
	text_at("开" if on else "关", lbl_p, 20, WHITE, 880)
	var knob_p: Vector2 = Vector2(c.x + (34.0 if on else -34.0), c.y)
	draw_circle(knob_p + Vector2(1.2, 2.0), 18.0, Color(0.24, 0.16, 0.10, 0.22), true, -1.0, true)
	draw_circle(knob_p, 18.0, CREAM, true, -1.0, true)
	draw_circle(knob_p, 16.2, WHITE, true, -1.0, true)
	draw_circle(knob_p + Vector2(-5.0, -5.5), 3.2, UI_GLOSS_DOT, true, -1.0, true)


func _pause_draw_action_button(rect: Rect2, label_txt: String, icon_name: String, primary: bool, pressed: bool) -> void:
	# 暂停弹窗双钮统一图文成组居中与 3D 立体糖果质感，消除「继续」图标与文字空档失衡
	var r: Rect2 = rect.grow_individual(-3.0, -4.0, -3.0, -4.0)
	if pressed:
		r.position.y += 3.5
	var cy: float = r.get_center().y
	var rad: int = int(r.size.y * 0.5)
	if primary:
		draw_gummy_card(r, CORAL, UI_CORAL_BASE, UI_CREAM_HI, rad, 5.5, pressed)
		draw_rrect_ring(r.grow(-4.5), maxf(8.0, float(rad) - 4.5), UI_MAP_HERO_GLOSS, 1.6)
	else:
		draw_gummy_card(r, CREAM, UI_CREAM_BASE, UI_HONEY_RIM, rad, 5.5, pressed)
	var txt_col: Color = WHITE if primary else BROWN
	var text_sz: int = 27
	var font_u: Font = _font_for(880, text_sz, label_txt)
	var max_tw: float = maxf(64.0, r.size.x - 58.0)
	var raw_w: float = font_u.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, text_sz).x
	var draw_w: float = minf(raw_w, max_tw)
	if icon_name != "":
		var icon_r: float = 12.8
		var is_play: bool = icon_name == "play"
		var icon_w: float = 18.0 if is_play else 23.0
		var gap: float = 11.0
		var group_w: float = icon_w + gap + draw_w
		var gx0: float = r.get_center().x - group_w * 0.5
		var ic_x: float = gx0 + icon_w * 0.5 - (1.8 if is_play else 0.0)
		var tx: float = gx0 + icon_w + gap + draw_w * 0.5
		symbol(icon_name, Vector2(ic_x, cy), icon_r, txt_col)
		if primary:
			text_at(label_txt, Vector2(tx, cy + 1.0), text_sz, UI_CORAL_TEXT_SH, 880, max_tw)
		text_at(label_txt, Vector2(tx, cy - 1.0), text_sz, txt_col, 880, max_tw)
	else:
		if primary:
			text_at(label_txt, Vector2(r.get_center().x, cy + 1.0), text_sz, UI_CORAL_TEXT_SH, 880, max_tw)
		text_at(label_txt, Vector2(r.get_center().x, cy - 1.0), text_sz, txt_col, 880, max_tw)


func _draw_pause_row_icon(idx: int, p: Vector2, on: bool) -> void:
	var off_col: Color = UI_PAUSE_OFF_TRACK
	match idx:
		0:
			symbol("speaker", p, 10.5, CORAL if on else off_col)
		1:
			var note_col: Color = UI_PAUSE_ON_TRACK if on else off_col
			draw_oval(p + Vector2(-3.2, 5.2), 4.6, 3.4, note_col, 14)
			line([p + Vector2(0.8, 4.5), p + Vector2(0.8, -7.2)], note_col, 2.8, true)
			line([p + Vector2(0.8, -7.2), p + Vector2(7.6, -4.4)], note_col, 3.2, true)
		2:
			emblem(p, 9.8, HONEY if on else off_col, "star")
		3:
			sparkle(p, 11.2, BERRY if on else off_col)

func confetti() -> void:
	if not s.motion:return
	for i in 23:
		var f:=fmod(g.elapsed*.34+i*.36,1.0)
		var x:=fmod(i*177.3,1240)+20+sin(i+f*7)*28
		if x>380 and x<900:continue
		var p:=Vector2(x,f*790-40)
		if i%2==0:emblem(p,10,SPARKS[i%4],"heart")
		else:sparkle(p,9,SPARKS[i%4])

func trip_count() -> int:
	if g == null or g.trip == null:
		return 0
	return clampi(int(g.trip.count_all()), 0, 1200)


func _control_rect(id: String, fallback: Rect2) -> Rect2:
	if g != null and g.controls.has(id):
		var b: Array = g.controls[id]
		if b.size() > 0 and b[0] is Rect2:
			return b[0]
	return fallback


func draw_home_signpost() -> void:
	# 顺应背景左上暖阳向右下投射的立体木路标：多层柔影 + 圆柱高光暗面 + 木钉圆帽，去除扁平草片堆砌
	var top_r: Rect2 = _control_rect("voyage", center(536.0, 422.0, 416.0, 124.0))
	var cx: float = top_r.get_center().x
	var foot_y: float = top_r.end.y + 58.0
	var post_top_y: float = top_r.get_center().y
	# 朝右下延展的柔和双层草地接触影（匹配场景太阳方向）
	draw_oval(Vector2(cx + 12.0, foot_y + 5.0), 148.0, 14.0, Color(0.24, 0.30, 0.11, 0.14), 24)
	draw_oval(Vector2(cx + 6.0, foot_y + 3.0), 124.0, 9.5, Color(0.22, 0.27, 0.10, 0.20), 22)
	for side in [-1.0, 1.0]:
		var s_dir: float = float(side)
		var px: float = cx + s_dir * 108.0
		# 单柱根部朝右下的柔和落地接触影
		draw_oval(Vector2(px + 6.0, foot_y + 3.0), 22.0, 7.0, Color(0.20, 0.26, 0.09, 0.28), 16)
		draw_oval(Vector2(px + 2.0, foot_y + 1.5), 13.0, 4.5, Color(0.18, 0.22, 0.08, 0.34), 14)
		# 立体圆木柱：右背光暗边 -> 暖焦糖主木身 -> 左受光暖木高光 + 轻木纹细丝
		line([Vector2(px + 3.0, post_top_y), Vector2(px + 3.0, foot_y)], UI_WOOD_DARK, 15.0, true)
		line([Vector2(px, post_top_y), Vector2(px, foot_y)], UI_WOOD_MID, 13.0, true)
		line([Vector2(px - 3.2, post_top_y + 3.0), Vector2(px - 3.2, foot_y - 3.0)], UI_WOOD_HI, 3.6, true)
		line([Vector2(px + 1.2, top_r.end.y), Vector2(px + 1.2, foot_y - 6.0)], Color(UI_WOOD_DARK, 0.35), 1.6, true)
		# 木牌下沿投在木柱上的微接触暗影
		line([Vector2(px, top_r.end.y + 4.0), Vector2(px, top_r.end.y + 12.0)], Color(0.32, 0.17, 0.10, 0.32), 14.0, false)
		# 木柱根部柔和木墩底座圆箍，稳稳扎进草坪
		draw_oval(Vector2(px, foot_y), 9.5, 4.2, UI_WOOD_DARK, 14)
		draw_oval(Vector2(px - 1.5, foot_y - 1.2), 7.2, 3.0, UI_WOOD_MID, 14)


func draw_voyage_button(rect: Rect2, label_txt: String, primary: bool, pressed: bool, mode_name: String) -> void:
	var map_compact: bool = mode_name == "map" and float(g.layout.foot_shift) < 0.0
	var r: Rect2 = rect.grow_individual(-3.0, -5.0, -3.0, -5.0) if map_compact else rect.grow(-3.0)
	if pressed:
		r.position.y += 4.0
	var cy: float = r.get_center().y
	var hero_home: bool = mode_name == "home"
	var hero_final: bool = mode_name == "final"
	var tc: int = trip_count()
	var motion_on: bool = bool(s.motion)
	var pulse: float = (sin(time * 3.0) * 0.5 + 0.5) if motion_on else 0.72
	var rad: int = 28 if hero_home else (26 if hero_final else 24)

	# 主态呼吸金光环（纯折线绘制，绝不污染 inkbox 缓存），强化第一眼主入口焦点
	if primary and not pressed:
		var halo_alpha: float = (0.30 + 0.28 * pulse) if hero_home else (0.22 + 0.22 * pulse)
		draw_rrect_ring(r.grow(5.5), float(rad) + 5.5, Color(HONEY, halo_alpha), 5.5 if hero_home else 5.0)
		if hero_home:
			draw_rrect_ring(r.grow(10.0), float(rad) + 10.0, Color(1.0, 0.95, 0.66, 0.16 + 0.16 * pulse), 3.0)

	# 4 层夹心软糖盒本体：地图未全通时与「玩邮局故事」保持等重暖奶油立体糖牌，不抢当前主线站焦点
	if primary:
		draw_gummy_card(r, CORAL, UI_CORAL_BASE, UI_CREAM_HI, rad, 7.0, pressed)
		draw_rrect_ring(r.grow(-5.0), maxf(8.0, float(rad) - 5.0), Color(1.0, 0.90, 0.72, 0.34), 2.0)
	else:
		draw_gummy_card(r, CREAM, UI_CREAM_BASE, UI_HONEY_RIM, rad, 5.5 if mode_name == "map" else 6.0, pressed)

	# 左侧心愿玩具帆船圆徽（地图态与「玩邮局故事」左徽尺寸与边距严格对齐）
	var boat_r: float = 34.0 if hero_home else (28.0 if hero_final else 22.0)
	var boat_pad: float = 16.0 if hero_home else (16.0 if hero_final else 14.0)
	var boat_p: Vector2 = Vector2(r.position.x + boat_pad + boat_r, cy)
	draw_voyage_boat(boat_p, boat_r, motion_on)

	# 右侧开始提示：首页主入口改用醒目奶油圆底 ▶ 播放徽章强化儿童开始线索，结局页维持原轻盈前进箭
	var nudge: float = sin(time * 3.4) * (2.2 if hero_home else 2.5) if motion_on else 0.0
	if hero_home:
		var play_c: Vector2 = Vector2(r.end.x - 33.0 + nudge, cy)
		draw_circle(play_c + Vector2(0.0, 2.2), 21.0, UI_SHADOW_WARM, true, -1.0, true)
		draw_circle(play_c, 21.0, UI_CREAM_HI, true, -1.0, true)
		draw_circle(play_c, 21.0, UI_HONEY_RIM, false, 2.2, true)
		draw_circle(play_c + Vector2(-7.0, -8.5), 2.8, UI_GLOSS_DOT, true, -1.0, true)
		symbol("play", play_c + Vector2(1.8, 0.0), 10.8, CORAL)
	elif hero_final:
		var arr_x: float = r.end.x - 24.0
		symbol("next", Vector2(arr_x + nudge, cy), 11.0, WHITE)

	# 文案区域排版与进度胶囊
	var tx0: float = boat_p.x + boat_r + (10.0 if hero_home else (12.0 if hero_final else 8.0))
	var tx1: float = r.end.x - (62.0 if hero_home else (38.0 if hero_final else 12.0))
	var tx: float = (tx0 + tx1) * 0.5
	var tw: float = tx1 - tx0

	if hero_home or hero_final:
		var title_sz: int = 35 if hero_home else 29
		var title_y: float = cy - (15.0 if hero_home else 13.0)
		text_at(label_txt, Vector2(tx, title_y + 2.0), title_sz, UI_CORAL_TEXT_SH, 880, tw - 4.0)
		text_at(label_txt, Vector2(tx, title_y), title_sz, WHITE, 880, tw - 4.0)

		var sub_txt: String = "30座主题岛" if hero_home else "探索30座主题岛"
		var sub_col: Color = UI_HOME_SUB_INK if hero_home else BROWN
		if hero_final:
			# 收尾页突出本关 4 枚邮票通关成就，不再塞入稀释成就的“4 / 1200 字”
			if tc >= 1200:
				sub_txt = "1200字全收集啦"
				sub_col = JADE
			else:
				sub_txt = "已集齐 4 枚邮票"
				sub_col = JADE
		else:
			if tc >= 1200:
				sub_txt = "1200字全满"
				sub_col = UI_HOME_SUB_JADE
			elif tc > 0:
				sub_txt = "已认 %d 字" % tc
				sub_col = UI_HOME_SUB_JADE
		var sub_sz: int = 18 if hero_home else 17
		var pill_h: float = 30.0 if hero_home else 26.0
		var pill_y: float = cy + (23.0 if hero_home else 20.0)
		var pill_w: float = minf(tw - 6.0, clampf(float(sub_txt.length()) * float(sub_sz) + 36.0, 136.0, 212.0)) if hero_home else minf(tw - 4.0, clampf(float(sub_txt.length()) * float(sub_sz) + 34.0, 146.0, 226.0))
		if hero_home:
			inkbox(center(tx, pill_y, pill_w, pill_h), UI_CREAM_HI, int(pill_h * 0.5), UI_HOME_PILL_RIM, 2)
		else:
			inkbox(center(tx, pill_y, pill_w, pill_h), CREAM, int(pill_h * 0.5))
		text_at(sub_txt, Vector2(tx, pill_y - 0.5), sub_sz, sub_col, 880 if (hero_home or hero_final or tc >= 1200) else 730, pill_w - 18.0)
	else:
		# 邮局地图等重次级态（通关前与「玩邮局故事」同权暖奶油；全通后升为唯一珊瑚主 CTA）
		var title_col: Color = WHITE if primary else INK
		if primary:
			text_at(label_txt, Vector2(tx, cy - 8.5), 24, UI_CORAL_TEXT_SH, 880, tw - 4.0)
		text_at(label_txt, Vector2(tx, cy - 10.5), 24, title_col, 880, tw - 4.0)
		var map_sub: String = "启程新世界" if primary else "30座主题岛"
		if tc >= 1200:
			map_sub = "1200字全满"
		elif tc > 0:
			map_sub = "已点亮 %d 字" % tc
		if primary:
			text_at(map_sub, Vector2(tx, cy + 16.5), 16, UI_CORAL_TEXT_SH, 730, tw - 4.0)
			text_at(map_sub, Vector2(tx, cy + 15.5), 16, UI_CREAM_HI, 730, tw - 4.0)
		else:
			text_at(map_sub, Vector2(tx, cy + 15.5), 16, UI_MAP_SUB_TEXT, 730, tw - 4.0)

	# 顶部绘本点缀（首页嫩芽 + 主态星光）
	if hero_home:
		draw_sprout_badge(Vector2(r.end.x - 42.0, r.position.y + 3.0), 0.78, motion_on)
		sparkle(Vector2(r.end.x + 11.0, r.position.y + 12.0), 8.0 + 2.8 * pulse, HONEY)
		sparkle(Vector2(r.position.x - 10.0, r.position.y + 20.0), 6.5 + 2.2 * pulse, UI_CREAM_HI)
	elif hero_final:
		sparkle(Vector2(r.position.x + 12.0, r.position.y - 3.0), 7.5 + 2.5 * pulse, HONEY)
		sparkle(Vector2(r.end.x - 12.0, r.position.y - 3.0), 7.5 + 2.5 * pulse, UI_CREAM_HI)
	elif primary:
		sparkle(Vector2(r.end.x - 8.0, r.position.y + 4.0), 7.0 + 2.5 * pulse, HONEY)


func draw_voyage_boat(p: Vector2, r: float, motion_on: bool) -> void:
	var sc: float = r / 30.0
	var bob: float = sin(time * 2.8) * 1.5 * sc if motion_on else 0.0
	# 奶油软糖徽底
	draw_circle(p + Vector2(0.0, 2.5 * sc), r, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(p, r, CREAM, true, -1.0, true)
	draw_circle(p, r - 3.0 * sc, UI_CREAM_HI, true, -1.0, true)
	draw_circle(p, r, UI_CREAM_HI, false, maxf(2.0, 2.6 * sc), true)
	# 柔和薄荷水面
	draw_oval(p + Vector2(0.0, 14.5 * sc), 20.5 * sc, 6.2 * sc, UI_WAVE_LIGHT, 18)
	# 玩具小帆船
	var b: Vector2 = p + Vector2(0.0, bob)
	var mast_bot: Vector2 = b + Vector2(-1.0 * sc, 8.0 * sc)
	var mast_top: Vector2 = b + Vector2(-1.0 * sc, -18.5 * sc)
	line([mast_bot, mast_top], UI_WOOD_DARK, maxf(2.0, 3.0 * sc), true)
	var pennant: PackedVector2Array = PackedVector2Array([
		mast_top + Vector2(0.5 * sc, -1.0 * sc),
		mast_top + Vector2(9.5 * sc, 1.8 * sc),
		mast_top + Vector2(0.5 * sc, 4.8 * sc)
	])
	draw_colored_polygon(pennant, HONEY)
	var jib: PackedVector2Array = PackedVector2Array([
		b + Vector2(-3.0 * sc, -13.5 * sc),
		b + Vector2(-15.5 * sc, 4.0 * sc),
		b + Vector2(-3.0 * sc, 4.0 * sc)
	])
	draw_colored_polygon(jib, UI_SAIL_GOLD)
	var main_sail: PackedVector2Array = PackedVector2Array([
		b + Vector2(1.2 * sc, -15.0 * sc),
		b + Vector2(16.5 * sc, 4.0 * sc),
		b + Vector2(1.2 * sc, 4.0 * sc)
	])
	draw_colored_polygon(main_sail, UI_CREAM_HI)
	var stripe_coral: PackedVector2Array = PackedVector2Array([
		b + Vector2(1.2 * sc, -7.2 * sc),
		b + Vector2(7.5 * sc, -7.2 * sc),
		b + Vector2(10.6 * sc, -3.3 * sc),
		b + Vector2(1.2 * sc, -3.3 * sc)
	])
	draw_colored_polygon(stripe_coral, CORAL)
	var stripe_mint: PackedVector2Array = PackedVector2Array([
		b + Vector2(1.2 * sc, -1.6 * sc),
		b + Vector2(12.0 * sc, -1.6 * sc),
		b + Vector2(15.1 * sc, 2.3 * sc),
		b + Vector2(1.2 * sc, 2.3 * sc)
	])
	draw_colored_polygon(stripe_mint, MINT)
	var hull_sh: PackedVector2Array = PackedVector2Array([
		b + Vector2(-18.0 * sc, 5.5 * sc),
		b + Vector2(18.0 * sc, 5.5 * sc),
		b + Vector2(13.0 * sc, 14.5 * sc),
		b + Vector2(-13.0 * sc, 14.5 * sc)
	])
	draw_colored_polygon(hull_sh, UI_CORAL_BASE)
	var hull: PackedVector2Array = PackedVector2Array([
		b + Vector2(-18.0 * sc, 4.5 * sc),
		b + Vector2(18.0 * sc, 4.5 * sc),
		b + Vector2(13.2 * sc, 12.2 * sc),
		b + Vector2(-13.2 * sc, 12.2 * sc)
	])
	draw_colored_polygon(hull, CORAL)
	draw_circle(b + Vector2(-5.5 * sc, 8.6 * sc), maxf(1.8, 2.4 * sc), HONEY, true, -1.0, true)
	draw_circle(b + Vector2(5.5 * sc, 8.6 * sc), maxf(1.8, 2.4 * sc), HONEY, true, -1.0, true)
	# 前景圆润薄荷波浪泡沫
	for w_i in 3:
		var wx: float = p.x + (float(w_i) - 1.0) * 11.5 * sc
		var wy: float = p.y + (15.0 + (1.4 if w_i == 1 else 0.0)) * sc
		draw_circle(Vector2(wx, wy), 5.6 * sc, MINT, true, -1.0, true)
		draw_circle(Vector2(wx - 1.2 * sc, wy - 1.5 * sc), 1.8 * sc, UI_CREAM_HI, true, -1.0, true)
	sparkle(p + Vector2(13.5 * sc, -13.5 * sc), 4.6 * sc, HONEY)
	draw_circle(p + Vector2(-12.0 * sc, -14.0 * sc), 3.0 * sc, UI_GLOSS_DOT, true, -1.0, true)


func draw_gummy_card(r: Rect2, fill: Color, base_col: Color, rim_col: Color, rad: int, depth: float, pressed: bool) -> void:
	var actual_depth: float = maxf(2.5, depth * 0.4) if pressed else depth
	inkbox(Rect2(r.position + Vector2(0.0, actual_depth), r.size), base_col, rad, Color.TRANSPARENT, 0, true)
	inkbox(r, fill, rad, rim_col, 3, false)
	draw_pill_gloss(r, float(rad))


func draw_pill_gloss(r: Rect2, rad: float) -> void:
	if r.size.x < 56.0 or r.size.y < 28.0:
		return
	var inset_x: float = maxf(rad * 0.72, 16.0)
	var hi_y: float = r.position.y + 8.5
	if r.size.x > inset_x * 2.0 + 20.0:
		line([Vector2(r.position.x + inset_x, hi_y), Vector2(r.end.x - inset_x, hi_y)], UI_GLOSS_BAND, 4.8, true)
	line([Vector2(r.position.x + inset_x * 0.65, hi_y + 1.0), Vector2(r.position.x + inset_x * 0.65 + 7.0, hi_y + 1.0)], UI_GLOSS_DOT, 4.0, true)


func draw_rrect_ring(r: Rect2, rad: float, col: Color, width: float) -> void:
	var rr: float = minf(rad, minf(r.size.x * 0.5, r.size.y * 0.5))
	var pts: PackedVector2Array = PackedVector2Array()
	var corners: Array = [
		[Vector2(r.end.x - rr, r.position.y + rr), -PI * 0.5, 0.0],
		[Vector2(r.end.x - rr, r.end.y - rr), 0.0, PI * 0.5],
		[Vector2(r.position.x + rr, r.end.y - rr), PI * 0.5, PI],
		[Vector2(r.position.x + rr, r.position.y + rr), PI, PI * 1.5]
	]
	for item in corners:
		var c_info: Array = item
		var cp: Vector2 = c_info[0]
		var a0: float = float(c_info[1])
		var a1: float = float(c_info[2])
		for k in 6:
			var ang: float = lerpf(a0, a1, float(k) / 5.0)
			var pt: Vector2 = cp + Vector2(cos(ang) * rr, sin(ang) * rr)
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pt) > 0.01:
				pts.append(pt)
	if pts.size() >= 2:
		if pts[pts.size() - 1].distance_squared_to(pts[0]) > 0.01:
			pts.append(pts[0])
		draw_polyline(pts, col, width, true)


func draw_oval(c: Vector2, rx: float, ry: float, col: Color, segments: int) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var n: int = maxi(8, segments)
	for i in n:
		var ang: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, col)


func draw_sprout_badge(base: Vector2, sc: float, motion_on: bool) -> void:
	var sway: float = sin(time * 2.6) * 3.5 * sc if motion_on else 0.0
	var mid: Vector2 = base + Vector2(sway * 0.45, -10.0 * sc)
	var top: Vector2 = base + Vector2(sway, -20.0 * sc)
	line([base, mid, top], UI_LEAF_DARK, 4.6 * sc, true)
	line([base, mid, top], UI_LEAF, 2.8 * sc, true)
	for side in [-1.0, 1.0]:
		var s_dir: float = float(side)
		var tip: Vector2 = top + Vector2(s_dir * 16.0 * sc + sway * 0.3, -9.0 * sc)
		var lm: Vector2 = top.lerp(tip, 0.52)
		var n: Vector2 = (tip - top).normalized().orthogonal()
		var w: float = 8.0 * sc
		var back_leaf: PackedVector2Array = PackedVector2Array([
			top + Vector2(0.0, 1.8),
			lm + n * w + Vector2(0.0, 1.8),
			tip + Vector2(0.0, 1.8),
			lm - n * (w * 0.68) + Vector2(0.0, 1.8)
		])
		draw_colored_polygon(back_leaf, UI_LEAF_DARK)
		var front_leaf: PackedVector2Array = PackedVector2Array([
			top,
			lm + n * w,
			tip,
			lm - n * (w * 0.68)
		])
		draw_colored_polygon(front_leaf, UI_LEAF)
		draw_circle(lm + n * (w * 0.25), 2.2 * sc, UI_GLOSS_DOT, true, -1.0, true)


func draw_map_hint_pill(title: String, x: float, y: float, max_w: float = 356.0) -> void:
	if g != null and bool(g.paused):
		return
	var w: float = clampf(float(title.length()) * 25.0 + 48.0, 180.0, maxf(180.0, max_w))
	inkbox(center(x, y, w, 48.0), Color("#fff9e9f5"), 24, Color("#ffe7bc"), 2, true)
	text_at(title, Vector2(x, y - 0.5), 21, INK, 730, w - 28.0)


func _draw_map_story_button(rect: Rect2, label_txt: String, pressed: bool) -> void:
	# 邮局故事为附加体验入口，始终采用暖奶油立体糖牌与「识字远行」视觉等重，把唯一主焦点留给当前主线站
	var map_compact: bool = float(g.layout.foot_shift) < 0.0
	var r: Rect2 = rect.grow_individual(-3.0, -5.0, -3.0, -5.0) if map_compact else rect.grow(-3.0)
	if pressed:
		r.position.y += 4.0
	var cy: float = r.get_center().y
	var done_all: bool = int(s.marks) == 31
	draw_gummy_card(r, CREAM, UI_CREAM_BASE, UI_HONEY_RIM, 24, 5.5, pressed)

	# 左侧立体圆徽（半径与左内距同「识字远行」帆船圆徽严格等重对齐）
	var ic_p: Vector2 = Vector2(r.position.x + 36.0, cy)
	draw_circle(ic_p + Vector2(0.0, 2.0), 22.0, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(ic_p, 22.0, UI_MAP_STORY_BADGE, true, -1.0, true)
	draw_circle(ic_p, 22.0, UI_CREAM_HI, false, 2.4, true)
	draw_circle(ic_p + Vector2(-7.5, -8.5), 3.0, UI_GLOSS_DOT, true, -1.0, true)
	symbol("mail", ic_p, 11.0, WHITE)

	var tx0: float = ic_p.x + 28.0
	var tx1: float = r.end.x - 12.0
	var tx: float = (tx0 + tx1) * 0.5
	var tw: float = tx1 - tx0
	text_at(label_txt, Vector2(tx, cy - 10.5), 24, INK, 880, tw - 4.0)
	var sub_txt: String = "再玩一次故事" if done_all else "邮局小故事"
	text_at(sub_txt, Vector2(tx, cy + 15.5), 16, UI_MAP_SUB_TEXT, 730, tw - 4.0)


func _draw_trace_demo_button(rect: Rect2, label_txt: String, pressed: bool) -> void:
	# 描写辅助主按钮「看示范」：暖蜂蜜金夹心软糖 + 珊瑚播放徽，明确优先于右侧跳过钮
	var r: Rect2 = rect.grow(-3.0)
	if pressed:
		r.position.y += 4.0
	var cy: float = r.get_center().y
	var rad: int = int(r.size.y * 0.5)
	draw_gummy_card(r, UI_DEMO_FILL, UI_DEMO_BASE, UI_CREAM_HI, rad, 6.0, pressed)
	var badge_p: Vector2 = Vector2(r.position.x + 38.0, cy)
	draw_circle(badge_p + Vector2(0.0, 2.0), 20.0, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(badge_p, 20.0, CORAL, true, -1.0, true)
	draw_circle(badge_p, 20.0, UI_CREAM_HI, false, 2.2, true)
	symbol("play", badge_p + Vector2(1.5, 0.0), 9.2, WHITE)
	var tx0: float = badge_p.x + 24.0
	var tx1: float = r.end.x - 16.0
	text_at(label_txt, Vector2((tx0 + tx1) * 0.5, cy - 1.0), 28, INK, 880, tx1 - tx0)


func _draw_trace_skip_button(rect: Rect2, label_txt: String, pressed: bool) -> void:
	# 次级清晰可点按钮「去跟读」：不透明暖奶油立体软糖 + 薄荷麦克风圆徽 + 前进箭，明确可点且不抢「看示范」主焦
	var r: Rect2 = rect.grow_individual(-4.0, -4.0, -4.0, -4.0)
	if pressed:
		r.position.y += 4.0
	var cy: float = r.get_center().y
	var rad: int = int(r.size.y * 0.5)
	draw_gummy_card(r, UI_SKIP_FILL, UI_SKIP_BASE, UI_SKIP_RIM, rad, 5.5, pressed)
	var badge_p: Vector2 = Vector2(r.position.x + 34.0, cy)
	draw_circle(badge_p + Vector2(0.0, 1.8), 18.0, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(badge_p, 18.0, UI_SKIP_BADGE, true, -1.0, true)
	draw_circle(badge_p, 18.0, UI_CREAM_HI, false, 2.0, true)
	symbol("mic", badge_p, 10.2, UI_SKIP_ICON)
	var tx0: float = badge_p.x + 20.0
	var tx1: float = r.end.x - 28.0
	text_at(label_txt, Vector2((tx0 + tx1) * 0.5, cy - 0.5), 25, BROWN, 880, tx1 - tx0)
	symbol("next", Vector2(r.end.x - 18.0, cy), 7.2, UI_SKIP_ICON)


func _draw_story_next_button(rect: Rect2, label_txt: String, icon_name: String, tint: Color, pressed: bool, emphasize: bool) -> void:
	# 听故事态右侧主操作键「去认字 / 去投递」：饱满暖橙/珊瑚立体软糖 + 亮奶油边界 + 独立圆徽，与左侧米白「不听了」明确区分主次
	var r: Rect2 = rect.grow(-2.0)
	if pressed:
		r.position.y += 4.0
	var cy: float = r.get_center().y
	var rad: int = int(r.size.y * 0.5)
	var fill_col: Color = CORAL if emphasize else tint
	var base_col: Color = UI_CORAL_BASE if emphasize else Color("#b85814")
	var txt_sh: Color = UI_CORAL_TEXT_SH if emphasize else Color("#a34a0e")
	var icon_col: Color = CORAL if emphasize else Color("#d96a16")

	# 柔和暖金外缘界定环（未按压时压实亮草地边界，并顺滑覆实外圈细边融为一体）
	if not pressed:
		var outer_r: Rect2 = rect.grow(1.5)
		var ring_col: Color = Color("#ffc845", 0.96) if emphasize else Color("#ffd873", 0.92)
		draw_rrect_ring(outer_r, outer_r.size.y * 0.5, ring_col, 3.6 if emphasize else 3.2)

	# 立体厚实夹心软糖主钮 + 亮奶油白清晰边界 + 顶部糖霜高光
	draw_gummy_card(r, fill_col, base_col, UI_CREAM_HI, rad, 6.5, pressed)
	draw_rrect_ring(r.grow(-4.5), maxf(8.0, float(rad) - 4.5), Color(1.0, 0.94, 0.78, 0.36 if emphasize else 0.28), 1.8)

	# 左侧独立奶油圆章（强化主操作入口特征，区别于次级按钮单色图标）
	var badge_p: Vector2 = Vector2(r.position.x + 36.0, cy)
	draw_circle(badge_p + Vector2(0.0, 2.0), 19.5, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(badge_p, 19.5, CREAM, true, -1.0, true)
	draw_circle(badge_p, 19.5, UI_CREAM_HI, false, 2.2, true)
	draw_circle(badge_p + Vector2(-7.0, -7.5), 2.5, UI_GLOSS_DOT, true, -1.0, true)
	var icon_off: Vector2 = Vector2(1.2, 0.0) if icon_name == "next" else Vector2.ZERO
	symbol(icon_name, badge_p + icon_off, 10.2, icon_col)

	# 右侧带微暖投影的高对比纯白圆体主标题
	var tx0: float = badge_p.x + 23.0
	var tx1: float = r.end.x - 16.0
	var tx: float = (tx0 + tx1) * 0.5
	var tw: float = maxf(48.0, tx1 - tx0)
	text_at(label_txt, Vector2(tx, cy + 1.0), 28, txt_sh, 880, tw)
	text_at(label_txt, Vector2(tx, cy - 1.0), 28, WHITE, 880, tw)


func _draw_warm_glyph(index: int, p: Vector2, sz: float, col: Color, with_shadow: bool) -> void:
	# 活泼亲切的圆体启蒙字形（柔和起收笔顿挫 + 轻盈中腰 + “口”微上宽下窄梯形），零缓存污染
	if index < 0 or index > 3:
		return
	var w: float = maxf(2.6, sz * 0.102)
	var segs: Array = []
	match index:
		0:
			segs = [[Vector2(-0.39, 0.024), Vector2(0.39, -0.024)]]
		1:
			segs = [
				[Vector2(-0.27, -0.185), Vector2(0.27, -0.218)],
				[Vector2(-0.39, 0.232), Vector2(0.39, 0.194)]
			]
		2:
			segs = [
				[Vector2(-0.29, -0.302), Vector2(0.29, -0.326)],
				[Vector2(-0.22, 0.004), Vector2(0.22, -0.016)],
				[Vector2(-0.40, 0.318), Vector2(0.40, 0.284)]
			]
		3:
			segs = [
				[Vector2(-0.31, -0.305), Vector2(-0.245, 0.320)],
				[Vector2(-0.30, -0.290), Vector2(0.31, -0.312)],
				[Vector2(0.31, -0.312), Vector2(0.245, 0.320)],
				[Vector2(-0.245, 0.272), Vector2(0.245, 0.264)]
			]
	if with_shadow and sz >= 84.0:
		var sh_col: Color = Color(0.38, 0.21, 0.16, 0.16 * col.a)
		var sh_off: Vector2 = Vector2(0.0, w * 0.17)
		for seg_v in segs:
			var seg: Array = seg_v
			_draw_tapered_stroke(p + (seg[0] as Vector2) * sz + sh_off, p + (seg[1] as Vector2) * sz + sh_off, w, sh_col)
	for seg_v in segs:
		var seg: Array = seg_v
		_draw_tapered_stroke(p + (seg[0] as Vector2) * sz, p + (seg[1] as Vector2) * sz, w, col)


func _draw_tapered_stroke(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	# 柔和起收笔微顿、中段轻盈的圆润笔画，避免机械等宽条也避免过分尖锐正楷
	var seg_len: float = a.distance_to(b)
	if seg_len < 1.0:
		draw_circle(a, w * 0.5, col, true, -1.0, true)
		return
	var dir: Vector2 = (b - a) / seg_len
	var n_dir: Vector2 = dir.orthogonal()
	var steps: int = 6
	var top_pts: PackedVector2Array = PackedVector2Array()
	var bot_pts: PackedVector2Array = PackedVector2Array()
	for i in steps + 1:
		var u: float = float(i) / float(steps)
		var pt: Vector2 = a.lerp(b, u)
		var hw: float = w * 0.5 * (1.0 - 0.12 * sin(PI * u) + lerpf(0.04, 0.08, u))
		top_pts.append(pt + n_dir * hw)
		bot_pts.append(pt - n_dir * hw)
	var poly: PackedVector2Array = PackedVector2Array()
	for pt in top_pts:
		poly.append(pt)
	for i in range(steps, -1, -1):
		poly.append(bot_pts[i])
	draw_colored_polygon(poly, col)
	var rim: PackedVector2Array = poly.duplicate()
	rim.append(poly[0])
	draw_polyline(rim, col, 1.1, true)
	draw_circle(a, w * 0.5 * 1.04, col, true, -1.0, true)
	draw_circle(b, w * 0.5 * 1.08, col, true, -1.0, true)


func _draw_highlighted_phrase(phrase: String, target: String, p: Vector2, sz: int, base_col: Color, hi_col: Color, max_w: float) -> void:
	# 逐字居中绘制词组，仅高亮词组中实际出现的目标字，维持亲切圆体不过黑
	var count: int = phrase.length()
	if count == 0:
		return
	var f_base: Font = faces[730]
	var f_hi: Font = faces[880]
	var use_sz: int = sz
	var widths: Array[float] = []
	var total_w: float = 0.0
	for k in count:
		var ch: String = phrase.substr(k, 1)
		var is_hi: bool = ch == target
		var f: Font = f_hi if is_hi else f_base
		var cw: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz).x + (6.0 if is_hi else 0.0)
		widths.append(cw)
		total_w += cw
	if total_w > max_w and total_w > 1.0:
		use_sz = maxi(14, int(float(use_sz) * max_w / total_w))
		widths.clear()
		total_w = 0.0
		for k in count:
			var ch: String = phrase.substr(k, 1)
			var is_hi: bool = ch == target
			var f: Font = f_hi if is_hi else f_base
			var cw: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz).x + (6.0 if is_hi else 0.0)
			widths.append(cw)
			total_w += cw
	var cur_x: float = p.x - total_w * 0.5
	var base_y: float = p.y + (f_base.get_ascent(use_sz) - f_base.get_descent(use_sz)) * 0.5
	for k in count:
		var ch: String = phrase.substr(k, 1)
		var cw: float = widths[k]
		var is_hi: bool = ch == target
		if is_hi:
			var badge_r: Rect2 = center(cur_x + cw * 0.5, p.y, cw + 4.0, float(use_sz) + 10.0)
			inkbox(badge_r, UI_HI_PILL, 10, UI_HI_RIM, 2)
			var raw_w: float = f_hi.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz).x
			draw_string(f_hi, Vector2(cur_x + (cw - raw_w) * 0.5, base_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz, hi_col)
		else:
			draw_string(f_base, Vector2(cur_x, base_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, use_sz, base_col)
		cur_x += cw


func _draw_dashed_circle(c: Vector2, rad: float, col: Color, width: float, count: int) -> void:
	var n: int = maxi(6, count)
	var step: float = TAU / float(n)
	for i in n:
		var a0: float = float(i) * step
		draw_arc(c, rad, a0, a0 + step * 0.56, 6, col, width, true)


func _draw_round_fill(r: Rect2, rad: float, col: Color) -> void:
	# 纯几何圆角填充，支持动态透明度且绝不进入 inkbox 缓存
	var rr: float = minf(rad, minf(r.size.x * 0.5, r.size.y * 0.5))
	var pts: PackedVector2Array = PackedVector2Array()
	var corners: Array = [
		[Vector2(r.end.x - rr, r.position.y + rr), -PI * 0.5, 0.0],
		[Vector2(r.end.x - rr, r.end.y - rr), 0.0, PI * 0.5],
		[Vector2(r.position.x + rr, r.end.y - rr), PI * 0.5, PI],
		[Vector2(r.position.x + rr, r.position.y + rr), PI, PI * 1.5]
	]
	for item in corners:
		var c_info: Array = item
		var cp: Vector2 = c_info[0]
		var a0: float = float(c_info[1])
		var a1: float = float(c_info[2])
		for k in 6:
			var ang: float = lerpf(a0, a1, float(k) / 5.0)
			var pt: Vector2 = cp + Vector2(cos(ang) * rr, sin(ang) * rr)
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pt) > 0.01:
				pts.append(pt)
	if pts.size() >= 3:
		draw_colored_polygon(pts, col)


func _trace_visual_stroke(lv: int, idx: int, y_shift: float = 0.0) -> PackedVector2Array:
	# “口”采用上宽下窄微梯形并让左右竖与底横在四角圆润收口，杜绝竖笔底端下探出头；
	# 与 pen.gd 逻辑段数严格一一对应（偏差远小于 94px 触控宽容），不改变任何触摸路径语义。
	var pts: PackedVector2Array = PackedVector2Array()
	if lv == 3:
		match idx:
			0:
				pts = PackedVector2Array([Vector2(512.0, 190.0), Vector2(536.0, 474.0)])
			1:
				pts = PackedVector2Array([Vector2(512.0, 190.0), Vector2(848.0, 190.0), Vector2(824.0, 474.0)])
			2:
				pts = PackedVector2Array([Vector2(536.0, 474.0), Vector2(824.0, 474.0)])
			_:
				pts = s.stroke(idx)
	else:
		pts = s.stroke(idx)
	if absf(y_shift) > 0.01:
		var shifted: PackedVector2Array = PackedVector2Array()
		shifted.resize(pts.size())
		for i in pts.size():
			shifted[i] = pts[i] + Vector2(0.0, y_shift)
		return shifted
	return pts


func _trace_visual_ink(logic_path: PackedVector2Array, vis_path: PackedVector2Array) -> PackedVector2Array:
	# 将 pen.gd 的逻辑进度映射到视觉路径，保证描红笔迹与“口”微梯形底模严丝合缝
	var out: PackedVector2Array = PackedVector2Array()
	if not bool(g.pen.has_ink()) or logic_path.size() < 2 or vis_path.size() != logic_path.size():
		return out
	var max_seg: int = vis_path.size() - 2
	var piece_i: int = clampi(int(g.pen.piece), 0, max_seg)
	for k in piece_i + 1:
		out.append(vis_path[k])
	var logic_len: float = logic_path[piece_i].distance_to(logic_path[piece_i + 1])
	var seg_f: float = clampf(float(g.pen.progress) / maxf(logic_len, 0.001), 0.0, 1.0)
	if seg_f > 0.001:
		out.append(vis_path[piece_i].lerp(vis_path[piece_i + 1], seg_f))
	return out


func _trace_head_dir(vis_path: PackedVector2Array, continuing: bool) -> Vector2:
	if vis_path.size() < 2:
		return Vector2.RIGHT
	var max_seg: int = vis_path.size() - 2
	var seg_i: int = clampi(int(g.pen.piece), 0, max_seg) if continuing else 0
	return vis_path[seg_i].direction_to(vis_path[seg_i + 1])


func _draw_trace_stroke(pts: PackedVector2Array, col: Color, width: float) -> void:
	# 逐段独立圆头绘制，使横折拐角与端点圆润度完全统一，消除直角/圆角失调
	var n: int = pts.size()
	if n < 2:
		if n == 1:
			draw_circle(pts[0], width * 0.49, col, true, -1.0, true)
		return
	for i in n - 1:
		line([pts[i], pts[i + 1]], col, width, true)


func _draw_trace_arrow(loc: Vector2, dir: Vector2) -> void:
	# 高对比奶油白边 + 深棕实心方向箭，确保 3~6 岁清晰识别行笔方向
	var d: Vector2 = dir.normalized()
	var n_dir: Vector2 = d.orthogonal()
	var chev: Array = [loc - d * 9.0 + n_dir * 11.5, loc + d * 6.5, loc - d * 9.0 - n_dir * 11.5]
	line(chev, UI_CREAM_HI, 9.5, true)
	line(chev, BROWN, 4.8, true)


func _draw_trace_start_marker(p: Vector2, dir: Vector2, motion_on: bool, muted: bool) -> void:
	# 带行笔方向尖嘴的发光起笔亮点章（呼应语音“从亮点出发/小星星”，一眼区分起点与方向）
	var d: Vector2 = dir.normalized()
	var n_dir: Vector2 = d.orthogonal()
	var tip_r: float = 20.0 if muted else 24.5
	var ptr_pts: PackedVector2Array = PackedVector2Array([
		p + d * (tip_r + 8.5),
		p + d * (tip_r - 9.0) + n_dir * 12.0,
		p + d * (tip_r - 9.0) - n_dir * 12.0
	])
	if not muted:
		if motion_on:
			var k_pulse: float = (sin(time * 4.0) + 1.0) * 0.5
			draw_circle(p, 24.0 + 9.0 * k_pulse, Color(CORAL, 0.80 - 0.38 * k_pulse), false, 4.0, true)
			sparkle(p - d * 19.0 + n_dir * 16.0, 6.5 + 4.5 * k_pulse, CREAM)
		else:
			draw_circle(p, 27.0, Color(CORAL, 0.56), false, 3.5, true)
		# 指向行笔方向的亮白描边珊瑚红导引小尖嘴
		line([ptr_pts[0], ptr_pts[1], ptr_pts[2], ptr_pts[0]], UI_CREAM_HI, 4.4, true)
		draw_colored_polygon(ptr_pts, CORAL)
	var base_r: float = 16.5 if muted else 20.5
	draw_circle(p + Vector2(0.0, 2.0), base_r, UI_SHADOW_WARM, true, -1.0, true)
	draw_circle(p, base_r, UI_CREAM_HI, true, -1.0, true)
	draw_circle(p, base_r - 2.8, CORAL, true, -1.0, true)
	emblem(p, 10.5 if muted else 13.0, UI_CREAM_HI, "star")


# ==============================================================================
# 导航页静态绘图指令保留（path / world / book 及非朗读态 group）与轻量动态引导
# ==============================================================================

func _init_leaf(role: String, game: Node, st, shared_faces: Dictionary, shared_styles: Dictionary, shared_stamps: Array, shared_logo: Texture2D) -> void:
	_leaf_role = role
	g = game
	s = st
	faces = shared_faces
	styles = shared_styles
	stamps = shared_stamps
	logo = shared_logo
	show_behind_parent = true
	set_process(false)

func _sync_leaf_resources() -> void:
	if _nav_layer != null:
		_nav_layer.call("_init_leaf", "nav", g, s, faces, styles, stamps, logo)
	if _ctrl_layer != null:
		_ctrl_layer.call("_init_leaf", "ctrl", g, s, faces, styles, stamps, logo)

func _create_leaf(role: String, node_name: String) -> Node2D:
	var self_script: GDScript = get_script() as GDScript
	if self_script == null:
		return null
	var inst: Node2D = self_script.new() as Node2D
	if inst == null:
		return null
	inst.name = node_name
	inst.visible = false
	inst.call("_init_leaf", role, g, s, faces, styles, stamps, logo)
	add_child(inst)
	return inst

func _ensure_nav_layers() -> void:
	if _leaf_role != "":
		return
	if _nav_layer == null:
		_nav_layer = _create_leaf("nav", "NavStaticLayer")
	if _ctrl_layer == null:
		_ctrl_layer = _create_leaf("ctrl", "NavControlLayer")
	_sync_leaf_resources()
	_nav_queued_key.clear()
	_ctrl_queued_key.clear()

func _hide_leaf(leaf: Node2D) -> void:
	if leaf == null:
		return
	leaf.visible = false
	if leaf.is_inside_tree():
		RenderingServer.canvas_item_clear(leaf.get_canvas_item())

func _invalidate_nav_layers() -> void:
	_nav_queued_key.clear()
	_ctrl_queued_key.clear()
	_sync_nav_layers()
	queue_redraw()

func _is_nav_page() -> bool:
	if g == null or s == null or g.trip == null:
		return false
	if str(g.mode) != "voyage":
		return false
	var page_name: String = str(g.trip.page)
	return page_name == "world" or page_name == "path" or page_name == "group" or page_name == "book"

func _should_cache_nav() -> bool:
	if not _is_nav_page():
		return false
	var v = g.trip
	# group 朗读态开启动效时必须保持实时动画，不冻结
	if str(v.page) == "group" and int(v.story) >= 0 and bool(s.motion):
		return false
	return true

func _should_cache_ctrl() -> bool:
	if not _should_cache_nav():
		return false
	return not bool(g.paused)

func _sync_nav_layers() -> void:
	if g == null or s == null or _nav_layer == null or _ctrl_layer == null:
		return
	var need_hud_redraw: bool = false
	if _should_cache_nav():
		var nav_key: Array = _build_nav_key()
		if not _nav_layer.visible or nav_key != _nav_queued_key:
			_nav_queued_key = nav_key
			_nav_layer.visible = true
			_nav_layer.queue_redraw()
			need_hud_redraw = true
	else:
		if _nav_layer.visible or not _nav_queued_key.is_empty():
			_hide_leaf(_nav_layer)
			_nav_queued_key.clear()
			need_hud_redraw = true

	if _should_cache_ctrl():
		var ctrl_key: Array = _build_ctrl_key()
		if not _ctrl_layer.visible or ctrl_key != _ctrl_queued_key:
			_ctrl_queued_key = ctrl_key
			_ctrl_layer.visible = true
			_ctrl_layer.queue_redraw()
			need_hud_redraw = true
	else:
		if _ctrl_layer.visible or not _ctrl_queued_key.is_empty():
			_hide_leaf(_ctrl_layer)
			_ctrl_queued_key.clear()
			need_hud_redraw = true

	if need_hud_redraw:
		queue_redraw()

func _build_nav_key() -> Array:
	var v = g.trip
	var lay = g.layout
	var page_name: String = str(v.page)
	var win: Window = get_window()
	var win_px: Vector2i = win.size if win != null else Vector2i.ZERO
	var scale_f: float = win.content_scale_factor if win != null else 1.0
	var vp: Viewport = get_viewport()
	var vp_sz: Vector2 = vp.get_visible_rect().size if vp != null else Vector2.ZERO
	var p_id: String = str(g.pressed)
	var nav_pressed: String = p_id if (p_id != "" and (v.rects.has(p_id) or not g.controls.has(p_id))) else ""

	var key: Array = [
		page_name,
		bool(g.paused),
		bool(s.motion),
		bool(s.voice),
		bool(g.hint_spoken),
		nav_pressed,
		lay.view,
		lay.origin,
		lay.safe,
		float(lay.top_y),
		float(lay.foot_shift),
		float(lay.left_edge),
		float(lay.right_edge),
		win_px,
		scale_f,
		vp_sz,
		int(s.marks),
		int(v.stamps.size()),
		int(v.sent.size()),
		int(v.stories.size())
	]

	match page_name:
		"world":
			var sheet_i: int = clampi(int(v.sheet), 0, 9)
			var areas_count: int = int(v.areas.size())
			var groups_count: int = int(v.groups.size())
			key.append(sheet_i)
			key.append(int(v.zone))
			key.append(int(v.suggest))
			for i in 3:
				key.append(v.rect("isle" + str(i)))
				var z_i: int = sheet_i * 3 + i
				var deliv_mask: int = 0
				var touch_mask: int = 0
				if z_i >= 0 and z_i < areas_count:
					for k in 10:
						var grp_i: int = z_i * 10 + k
						if grp_i >= groups_count:
							break
						var done_grp: bool = bool(v.delivered(grp_i))
						if done_grp:
							deliv_mask |= (1 << k)
						if done_grp or int(v.total(grp_i)) > 0:
							touch_mask |= (1 << k)
				key.append(deliv_mask)
				key.append(touch_mask)
		"path":
			var z_p: int = int(v.zone)
			var sh_p: int = clampi(int(v.sheet), 0, 1)
			var groups_count_p: int = int(v.groups.size())
			key.append(z_p)
			key.append(sh_p)
			key.append(int(v.group))
			key.append(int(v.suggest))
			for i in 5:
				key.append(v.rect("hut" + str(i)))
				key.append(v.rect("play_hut" + str(i)))
				var grp_p: int = z_p * 10 + sh_p * 5 + i
				var bits: int = -1
				if grp_p >= 0 and grp_p < groups_count_p:
					bits = clampi(int(v.total(grp_p)), 0, 4)
					if bool(v.delivered(grp_p)):
						bits |= 16
					if bool(v.story_done(grp_p)):
						bits |= 32
					if bool(v.has_story(grp_p)):
						bits |= 64
				key.append(bits)
		"group":
			var grp_g: int = int(v.group)
			var cards_count_g: int = int(v.cards.size())
			key.append(int(v.zone))
			key.append(grp_g)
			key.append(int(v.suggest))
			key.append(int(v.story))
			var g_bits: int = 0
			if bool(v.delivered(grp_g)):
				g_bits |= 1
			if bool(v.story_done(grp_g)):
				g_bits |= 2
			if bool(v.has_story(grp_g)):
				g_bits |= 4
			for i in 4:
				key.append(v.rect("bud" + str(i)))
				var ch_i: int = grp_g * 4 + i
				if ch_i >= 0 and ch_i < cards_count_g and bool(v.earned(ch_i)):
					g_bits |= (1 << (4 + i))
			key.append(g_bits)
			key.append(_control_rect("trip_story_play", Rect2()))
			key.append(_control_rect("trip_next", Rect2()))
		"book":
			var bp: int = clampi(int(v.book_page), 0, 149)
			var cards_count_b: int = int(v.cards.size())
			var groups_count_b: int = int(v.groups.size())
			var audio_cur: String = str(g.audio.current) if g.audio != null else ""
			key.append(bp)
			key.append(int(v.focus))
			key.append(audio_cur)
			var b_bits: int = 0
			for i in 8:
				key.append(v.rect("stamp" + str(i)))
				var idx_b: int = bp * 8 + i
				if idx_b >= 0 and idx_b < cards_count_b and bool(v.earned(idx_b)):
					b_bits |= (1 << i)
			for side_i in 2:
				var grp_b: int = bp * 2 + side_i
				if grp_b >= 0 and grp_b < groups_count_b and bool(v.delivered(grp_b)):
					b_bits |= (1 << (8 + side_i))
			key.append(b_bits)
			key.append(v.rect("bar"))

	return key

func _build_ctrl_key() -> Array:
	var lay = g.layout
	var win: Window = get_window()
	var win_px: Vector2i = win.size if win != null else Vector2i.ZERO
	var scale_f: float = win.content_scale_factor if win != null else 1.0
	var vp: Viewport = get_viewport()
	var vp_sz: Vector2 = vp.get_visible_rect().size if vp != null else Vector2.ZERO
	var p_id: String = str(g.pressed)
	var ctrl_pressed: String = p_id if (p_id != "" and g.controls.has(p_id)) else ""
	var key: Array = [
		str(g.mode),
		ctrl_pressed,
		lay.origin,
		win_px,
		scale_f,
		vp_sz
	]
	for id in g.controls:
		var id_s: String = str(id)
		if id_s.begins_with("pref"):
			continue
		var b: Array = g.controls[id]
		if b.size() >= 5:
			key.append(id_s)
			key.append(b[0])
			key.append(str(b[1]))
			key.append(str(b[2]))
			key.append(bool(b[3]))
			key.append(b[4])
	return key

func _nav_safe_rect(v, id: String, fallback: Rect2) -> Rect2:
	var r: Rect2 = v.rect(id)
	if r.size.x > 1.0 and r.size.y > 1.0:
		return r
	return fallback

func _draw_nav_live_overlay() -> void:
	# 静态层之上的低成本动态引导（仅少量基础图元，零缓存污染、零重影）
	if not bool(s.motion) or bool(g.paused):
		return
	var v = g.trip
	var page_name: String = str(v.page)
	var foot_y: float = 642.0 + float(g.layout.foot_shift)

	match page_name:
		"path":
			var areas_count: int = int(v.areas.size())
			var groups_count: int = int(v.groups.size())
			var cards_count: int = int(v.cards.size())
			var z: int = clampi(int(v.zone), 0, maxi(0, areas_count - 1))
			var sheet_i: int = clampi(int(v.sheet), 0, 1)
			var suggest_idx: int = int(v.suggest)
			var suggest_grp: int = clampi(suggest_idx >> 2, 0, groups_count - 1) if (suggest_idx >= 0 and suggest_idx < cards_count and groups_count > 0) else -1
			var pulse: float = sin(time * 3.2) * 0.5 + 0.5
			for i in 5:
				var grp: int = z * 10 + sheet_i * 5 + i
				if grp != suggest_grp:
					continue
				var def_x: float = 214.0 + float(i) * 213.0
				var def_y: float = 273.0 if (i % 2 == 0) else 397.0
				var r: Rect2 = _nav_safe_rect(v, "hut" + str(i), center(def_x, def_y, 192.0, 259.0))
				var press_y: float = 3.5 if str(g.pressed) == ("hut" + str(i)) else 0.0
				var y0: float = r.position.y + press_y
				var cx: float = r.get_center().x
				var glow_r: Rect2 = Rect2(r.position.x + 7.0, y0 + 44.0, r.size.x - 14.0, r.size.y - 50.0).grow(2.0 + 3.0 * pulse)
				draw_rrect_ring(glow_r, 26.0 + 3.0 * pulse, Color(HONEY, 0.16 + 0.24 * pulse), 3.0)
				sparkle(Vector2(cx - 42.0, y0 + 2.0), 6.0 + 4.0 * pulse, Color(HONEY, 0.35 + 0.50 * pulse))
				sparkle(Vector2(cx + 38.0, y0 + 4.0), 5.0 + 3.2 * pulse, Color(UI_CREAM_HI, 0.35 + 0.50 * pulse))
				break

		"world":
			var areas_count_w: int = int(v.areas.size())
			var cards_count_w: int = int(v.cards.size())
			var sheet_w: int = clampi(int(v.sheet), 0, 9)
			var suggest_w: int = int(v.suggest)
			var suggest_z: int = clampi(int(float(suggest_w) / 40.0 + 0.0001), 0, areas_count_w - 1) if (suggest_w >= 0 and suggest_w < cards_count_w and areas_count_w > 0) else -1
			var pulse_w: float = sin(time * 3.0) * 0.5 + 0.5
			for i in 3:
				var z_w: int = sheet_w * 3 + i
				if z_w != suggest_z:
					continue
				var def_x_w: float = 300.0 + float(i) * 340.0
				var def_y_w: float = 374.0 if i == 1 else 302.0
				var r_w: Rect2 = _nav_safe_rect(v, "isle" + str(i), center(def_x_w, def_y_w, 288.0, 326.0))
				var press_y_w: float = 5.0 if str(g.pressed) == ("isle" + str(i)) else 0.0
				var y0_w: float = r_w.position.y + press_y_w
				var cx_w: float = r_w.get_center().x
				sparkle(Vector2(cx_w + 124.0, y0_w + 50.0), 7.0 + 3.5 * pulse_w, Color(UI_CREAM_HI, 0.35 + 0.50 * pulse_w))
				sparkle(Vector2(cx_w + 116.0, y0_w + 230.0), 6.0 + 2.8 * pulse_w, Color(HONEY, 0.35 + 0.50 * pulse_w))
				break
			var bean_p: Vector2 = Vector2(640.0 + (float(sheet_w) - 4.5) * 30.0, foot_y)
			draw_arc(bean_p, 13.0 + 2.2 * pulse_w, 0.0, TAU, 20, Color(HONEY, 0.20 + 0.26 * pulse_w), 2.2, true)

		"group":
			var groups_count_g: int = int(v.groups.size())
			var grp_g: int = clampi(int(v.group), 0, maxi(0, groups_count_g - 1))
			var earned_cnt: int = clampi(int(v.total(grp_g)), 0, 4)
			var all_earned: bool = earned_cnt >= 4
			var is_done: bool = bool(v.delivered(grp_g))
			var pulse_g: float = sin(time * 3.2) * 0.5 + 0.5
			if not all_earned:
				var sug_slot: int = int(v.suggest) - grp_g * 4
				if sug_slot >= 0 and sug_slot < 4:
					var def_x_g: float = 264.0 + float(sug_slot) * 250.0
					var def_y_g: float = 308.0 if (sug_slot % 2 == 0) else 362.0
					var r_g: Rect2 = _nav_safe_rect(v, "bud" + str(sug_slot), center(def_x_g, def_y_g, 211.0, 296.0))
					var press_y_g: float = 5.0 if str(g.pressed) == ("bud" + str(sug_slot)) else 0.0
					var cx_g: float = r_g.get_center().x
					var body_bot: float = r_g.end.y - 18.0 + press_y_g
					var body_r: Rect2 = Rect2(cx_g - 102.0, body_bot - 244.0, 204.0, 244.0)
					draw_rrect_ring(body_r.grow(6.5 + 2.5 * pulse_g), 31.0 + 2.5 * pulse_g, Color(HONEY, 0.16 + 0.26 * pulse_g), 3.0)
					sparkle(Vector2(cx_g - 34.0, body_r.position.y - 18.0), 6.0 + 3.0 * pulse_g, Color(HONEY, 0.35 + 0.48 * pulse_g))
					sparkle(Vector2(cx_g + 34.0, body_r.position.y - 18.0), 5.5 + 2.6 * pulse_g, Color(UI_CREAM_HI, 0.35 + 0.48 * pulse_g))
			elif not is_done and g.controls.has("trip_next"):
				var next_r: Rect2 = _control_rect("trip_next", Rect2())
				if next_r.size.x > 1.0:
					var nr_pad: float = 5.5 + 2.5 * pulse_g
					draw_rrect_ring(next_r.grow(nr_pad), next_r.size.y * 0.5 + nr_pad, Color(HONEY, 0.20 + 0.30 * pulse_g), 3.0)
					sparkle(Vector2(next_r.end.x - 6.0, next_r.position.y - 3.0), 6.5 + 3.0 * pulse_g, Color(HONEY, 0.40 + 0.48 * pulse_g))
			if g.controls.has("trip_story_play"):
				var sp_r: Rect2 = _control_rect("trip_story_play", Rect2())
				if sp_r.size.x > 1.0:
					var sp_pad: float = 5.0 + 2.2 * pulse_g
					draw_rrect_ring(sp_r.grow(sp_pad), sp_r.size.y * 0.5 + sp_pad, Color(MINT, 0.16 + 0.24 * pulse_g), 2.8)

		"book":
			var bp: int = clampi(int(v.book_page), 0, 149)
			var focus_idx: int = int(v.focus)
			var slot_b: int = focus_idx - bp * 8
			if slot_b >= 0 and slot_b < 8 and bool(v.earned(focus_idx)):
				var col_i: int = slot_b % 2
				var row_i: int = (slot_b >> 1) % 2
				var is_right: bool = slot_b >= 4
				var def_x_b: float = (781.0 if col_i == 0 else 991.0) if is_right else (289.0 if col_i == 0 else 499.0)
				var def_y_b: float = 246.0 if row_i == 0 else 455.0
				var r_b: Rect2 = _nav_safe_rect(v, "stamp" + str(slot_b), center(def_x_b, def_y_b, 184.0, 186.0))
				var press_y_b: float = 3.5 if str(g.pressed) == ("stamp" + str(slot_b)) else 0.0
				var tile: Rect2 = Rect2(r_b.position.x + 6.0, r_b.position.y + 4.0 + press_y_b, r_b.size.x - 12.0, r_b.size.y - 12.0)
				var pulse_b: float = sin(time * 4.2) * 0.5 + 0.5
				var star_p: Vector2 = Vector2(tile.end.x + 4.0, tile.position.y + 2.0)
				sparkle(star_p, 6.2 + 3.2 * pulse_b, Color(HONEY, 0.35 + 0.50 * pulse_b))
				if g.audio != null and str(g.audio.current) != "":
					var wave_p: Vector2 = Vector2(tile.end.x + 8.0, tile.position.y + 24.0)
					draw_arc(wave_p, 9.0 + 3.5 * pulse_b, -0.58, 0.58, 10, Color(HONEY, 0.30 + 0.45 * pulse_b), 2.4, true)
					draw_arc(wave_p, 15.0 + 4.0 * pulse_b, -0.58, 0.58, 10, Color(CORAL, 0.22 + 0.34 * pulse_b), 2.0, true)
