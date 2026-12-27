extends Node2D
## 一个位置拥有独立透明舞台。只输出角色附近的像素，不重绘两人间大片空白。
const Player = preload("res://cast/player.gd")
const Cue = preload("res://cast/cue.gd")
const TOP := 1.18
const BELOW := 0.10
const FIELD := TOP + BELOW
const AWARD_IDLE_FPS := 12.0
const AWARD_LISTEN_FPS := 15.0

var actor: Player
var cue := Cue.new()
var _hero := false
var _height := 0.0
var _view: SubViewport
var _picture: Sprite2D
var _shadow: GradientTexture2D
var _air := 0.0
var _cool := 0.0
var _frozen := false
var _resume_refresh := false
var _renders := 0
var _direction := 1.0
var _density := 0.0
var _speaking := false
var _listening := false
var _last_action := "idle"
var _last_elapsed := 0.0
var _fall_start := 0.0
var _fall_left := 0.0
var _wave_weight := 0.0
var _cheer_weight := 0.0
var _pose_time := 0.0

func prepare(is_hero: bool, shadow: GradientTexture2D) -> void:
	_hero = is_hero
	_shadow = shadow
	visible = false
	_view = SubViewport.new()
	_view.name = "Stage"
	_view.world_3d = World3D.new()
	_view.size = Vector2i(8, 8)
	_view.transparent_bg = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	var lens := Camera3D.new()
	lens.keep_aspect = Camera3D.KEEP_HEIGHT
	lens.set_orthogonal(FIELD, 0.1, 6.0)
	lens.position = Vector3(0.0, (TOP - BELOW) * 0.5, 3.0)
	_view.add_child(lens)
	lens.current = true
	# 延续原项目日光，稍减橙色反射，白色裙边和浅色脸颊保留明度层次。
	# Color.TRANSPARENT 在 Godot 中为 (1, 1, 1, 0)，预乘透明视口须显式使用透明黑。
	var ambient := Environment.new()
	ambient.background_mode = Environment.BG_COLOR
	ambient.background_color = Color(0.0, 0.0, 0.0, 0.0)
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color("#fff3e6")
	ambient.ambient_light_energy = 0.44
	lens.environment = ambient
	_light(Vector3(-4.2, 6.8, 5.2), Color("#fff0d4"), 0.80, 0.28)
	_light(Vector3(5.6, 3.8, -5.8), Color("#ffdfa0"), 0.48, 0.30)
	_light(Vector3(4.2, 1.4, 3.6), Color("#cbeaff"), 0.21, 0.08)
	_picture = Sprite2D.new()
	_picture.texture = _view.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var canvas := CanvasItemMaterial.new()
	canvas.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = canvas
	add_child(_picture)

func _light(from: Vector3, tint: Color, energy: float, specular: float) -> void:
	var light := DirectionalLight3D.new()
	light.basis = Basis.looking_at(-from.normalized(), Vector3.UP)
	light.light_color = tint
	light.light_energy = energy
	light.light_specular = specular
	light.shadow_enabled = false
	_view.add_child(light)

func set_cast(key: String, foot: Vector2, height: float) -> bool:
	if height <= 0:
		if not visible:
			return false
		visible = false
		actor.reset_speech()
		cue.clear()
		_speaking = false
		_listening = false
		_cool = 0.0
		_resume_refresh = false
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return true
	var model := "sproutLove" if _hero and Player.SILKS.has(key) else key
	var density := clampf(get_screen_transform().get_scale().y, 1.35, 2.5)
	# 主控重复提交同一站位时不打断正在播放的动作，也不使小头像超额刷新。
	if visible and actor != null and actor.model_id == model and (not _hero or actor.look == key):
		if position == foot and is_equal_approx(_height, height) and is_equal_approx(_density, density):
			return false
	if actor == null or actor.model_id != model:
		if actor != null:
			actor.hide()
			actor.queue_free()
		actor = Player.new()
		_view.add_child(actor)
		actor.prepare(model, _hero)
	if _hero:
		actor.dress(key)
	position = foot
	_height = height
	visible = true
	_frozen = false
	_resume_refresh = false
	_cool = 0.0
	_air = 0.0
	_fall_start = 0.0
	_wave_weight = 0.0
	_cheer_weight = 0.0
	_pose_time = 0.0
	_density = density
	_resize()
	queue_redraw()
	return true

func face(x: float) -> void:
	_direction = 1.0 if position.x < x else -1.0

func _resize() -> void:
	# 长耳和宽裙角色留独立安全边界。手机小头像超采样，大角色用上限控制填充率。
	var limit := 1024 if _hero else 704
	var rows := clampi(ceili(_height * FIELD * _density / 8.0) * 8, 128, limit)
	var width := 0.88 if _hero else maxf(1.02, actor.width + 0.31)
	var cols := ceili(rows * width / (FIELD * 8.0)) * 8
	var size_px := Vector2i(cols, rows)
	if _view.size != size_px:
		_view.size = size_px
	_picture.scale = Vector2.ONE * (_height * FIELD / rows)
	_picture.position = Vector2(0.0, -_height * (TOP - BELOW) * 0.5)

func _stagger_cool(time: float, fps: float, offset: float) -> float:
	# 按统一时钟对齐半周期相位，即使出现慢帧或 force 也能下一拍自动恢复错峰，避免双大视口同帧重渲。
	var period := 1.0 / fps
	var rem := period - fposmod(time - offset, period)
	if rem < 0.35 * period:
		rem += period
	return rem

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if is_instance_valid(_view):
				_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if visible and actor != null:
				_resume_refresh = true
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if _resume_refresh and visible and actor != null:
				_resume_refresh = false
				_frozen = false
				_cool = 0.0
				if is_instance_valid(_view):
					_renders += 1
					_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		NOTIFICATION_WM_SIZE_CHANGED:
			if visible and actor != null:
				var density := clampf(get_screen_transform().get_scale().y, 1.35, 2.5)
				if not is_equal_approx(_density, density):
					_density = density
					_resize()
					_frozen = false
					_cool = 0.0
					if is_instance_valid(_view):
						_renders += 1
						_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func advance(time: float, dt: float, talking: bool, move: bool,
		action: String, elapsed: float, force: bool, energy: float, listening: bool, target: Vector2) -> void:
	if not visible or not is_visible_in_tree():
		return
	if not force and _frozen and not move:
		return
	# 语音采样先于小头像的姿态限频，保留短音节；换人说话或新主动动作立即响应，不等上一帧冷却。
	actor.listen(dt, talking, energy, listening, move)
	cue.update(dt, action, elapsed, target, talking or listening, move)
	_pose_time += dt
	var award_scene := cue.room == "award"
	if _speaking != talking:
		force = true
		_speaking = talking
	var listen_changed := _listening != listening
	_listening = listening
	if action != "idle" and (_last_action != action or elapsed < _last_elapsed):
		force = true
	if award_scene and listen_changed and not talking and action == "idle" and not force:
		_cool = _stagger_cool(time, AWARD_LISTEN_FPS, 0.5 / 30.0) if listening else _stagger_cool(time, AWARD_IDLE_FPS, 0.0 if _hero else 0.5 / AWARD_IDLE_FPS)
		return
	_cool -= dt
	if move and not force and _cool > 0.00001:
		return
	var step := _pose_time
	_pose_time = 0.0
	_frozen = not move
	var settled := action == "idle" and _air <= 0.0 and _fall_start <= 0.0 and _wave_weight <= 0.001 and _cheer_weight <= 0.001
	var standby := settled and not talking and not listening
	# 领奖页待机呼吸降至 12 姿并错开半周期，播音时听者 15 姿错峰；其余页面保持原 15/30 姿。
	var fps := 30.0
	if award_scene and standby:
		fps = AWARD_IDLE_FPS
	elif award_scene and settled and not talking and listening:
		fps = AWARD_LISTEN_FPS
	elif _height < 100.0 and not talking and action == "idle":
		fps = 15.0
	if award_scene and standby:
		_cool = _stagger_cool(time, fps, 0.0 if _hero else 0.5 / fps)
	elif award_scene and settled and (talking or listening):
		_cool = _stagger_cool(time, fps, 0.0 if talking else 0.5 / 30.0)
	elif standby or force:
		# 待机态按整周期重置冷却，消除慢帧负欠账导致的连续追帧重渲。
		_cool = 1.0 / fps
	else:
		_cool = maxf(-0.5 / fps, _cool) + 1.0 / fps
	var welcome := 0.0
	var cheer := 0.0
	var nod := 0.0
	var air := 0.0
	var stretch := 0.0
	var delight := 0.0
	if move:
		var t := elapsed
		if action == "discover" or (actor.look == "sproutLove" and action in ["hello", "win"]):
			delight = _bell(t, 0.04, 0.73)
		match action:
			"hello":
				welcome = smoothstep(0.0, 0.28, t) * (1.0 - smoothstep(1.35, 1.82, t))
				nod = _bell(t, 0.04, 0.60) * 0.55
			"nod":
				nod = _bell(t, 0.00, 0.43) + 0.42 * _bell(t, 0.39, 0.73)
			"discover":
				nod = 0.56 * _bell(t, 0.44, 0.91)
			"jump", "win", "catch":
				# 两位角色稍微错开动作，落地前先收身，脚下阴影随高度缩小。
				var win := action != "jump"
				if win and not _hero:
					t -= 0.09
				cheer = smoothstep(0.0, 0.20, t) * (1.0 - smoothstep(1.04 if win else 0.42, 1.45 if win else 0.77, t))
				air = _hop(t, 0.10, 0.50)
				if win:
					air += 0.72 * _hop(t, 0.65, 1.01)
				stretch = 0.021 * air - 0.044 * _bell(t, 0.0, 0.17) - 0.038 * _bell(t, 0.43, 0.62)
				nod = 0.45 * _bell(t, 0.0, 0.19) + 0.3 * _bell(t, 0.43, 0.62)
				if win:
					stretch -= 0.028 * _bell(t, 0.95, 1.15)
					nod += 0.35 * _bell(t, 0.95, 1.15)
		# 行动被下一次交互中断时，不把正在空中的角色直接挪回地面。
		if _air > 0.0 and _fall_start <= 0.0 and (_last_action != action or elapsed < _last_elapsed):
			_fall_start = _air
			_fall_left = 0.18 * sqrt(_air)
		if _fall_start > 0.0:
			_fall_left = maxf(0.0, _fall_left - step)
			var phase := 1.0 - _fall_left / (0.18 * sqrt(_fall_start))
			air = maxf(air, _fall_start * (1.0 - phase * phase))
			if _fall_left <= 0.0:
				_fall_start = 0.0
		_wave_weight = move_toward(_wave_weight, welcome, 6.2 * step)
		_cheer_weight = move_toward(_cheer_weight, cheer, 7.8 * step)
	else:
		_fall_start = 0.0
		_wave_weight = 0.0
		_cheer_weight = 0.0
	_last_action = action
	_last_elapsed = elapsed
	if not is_equal_approx(_air, air):
		queue_redraw()
	# 是否重绘阴影允许舍入容差，物理状态必须精确回到零。
	_air = air
	var altitude := air * (0.037 if _hero else (0.037 if cue.badge else 0.071))
	altitude *= cue.style.z * (0.92 + cue.familiarity * 0.08)
	actor.perform(time, _direction, move, _wave_weight, _cheer_weight, nod, altitude, stretch, delight, cue)
	_renders += 1
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _bell(t: float, start: float, end: float) -> float:
	var midpoint := (start + end) * 0.5
	return smoothstep(start, midpoint, t) * (1.0 - smoothstep(midpoint, end, t))

func _hop(t: float, start: float, end: float) -> float:
	var u := clampf((t - start) / (end - start), 0.0, 1.0)
	return 4.0 * u * (1.0 - u)

func _draw() -> void:
	if not visible or actor == null:
		return
	var h := _height
	var spread := 1.0 - 0.14 * _air
	var opacity := 1.0 - 0.61 * _air
	var tint := Color(0.27, 0.12, 0.10, 0.24 * opacity)
	var w := h * (0.45 if _hero else 0.66) * spread
	var d := h * (0.071 if _hero else 0.12) * spread
	draw_texture_rect(_shadow, Rect2(-w * 0.42, -d * 0.39, w, d), false, tint)
	tint.a = 0.39 * opacity * opacity
	var gap := actor.feet_distance
	if gap > 0.0:
		var size_px := Vector2(0.13, 0.035) * h * spread
		for sign_x in [-1, 1]:
			var center := Vector2(sign_x * h * gap * 0.5, 0.0)
			draw_texture_rect(_shadow, Rect2(center - size_px * 0.5, size_px), false, tint)
	else:
		var size_px := Vector2(0.32, 0.057) * h * spread
		draw_texture_rect(_shadow, Rect2(-size_px * 0.5, size_px), false, tint)
