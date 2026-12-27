extends RefCounted
## 一次只保存当前的视线方向。角色不收集触摸轨迹，也不参与命中和判题。
const NONE := Vector2(-1, -1)
const ENTRY := Vector2(640, 364)
const STAR := Vector2(640, 270)
const OUTFIT := Vector2(323, 636)
const DESK := Vector2(640, 358)

# 呼吸速度、侧倾幅度、离地幅度、习惯歪头角。头冠越大、裙装越长，转身越克制。
const HOSTS := {
	"sprout": Vector4(1.00, 1.00, 1.00, 0.000),
	"sproutLove": Vector4(1.05, 1.11, 1.04, -0.012),
	"grace": Vector4(0.91, 0.74, 0.84, 0.010),
	"petalStep": Vector4(1.09, 1.15, 1.10, -0.018),
	"starTrace": Vector4(0.96, 0.92, 0.94, 0.015),
	"miracle": Vector4(0.88, 0.76, 0.82, -0.006)
}
const GUESTS := {
	"heart": Vector4(1.04, 0.97, 0.98, -0.012),
	"grace": Vector4(0.93, 0.75, 0.90, 0.009),
	"claire": Vector4(0.98, 0.91, 0.94, -0.014),
	"pretty": Vector4(1.06, 1.05, 0.95, 0.020),
	"eclipse": Vector4(0.89, 0.89, 0.91, -0.015),
	"diana": Vector4(1.03, 0.99, 1.02, 0.014),
	"scrub": Vector4(0.87, 0.66, 0.73, -0.004),
	"charm": Vector4(1.11, 1.00, 0.97, 0.014),
	"flitter": Vector4(1.19, 1.04, 1.17, -0.018),
	"silky": Vector4(0.89, 0.84, 0.80, 0.006),
	"snow": Vector4(0.91, 0.78, 0.86, -0.011),
	"dew": Vector4(0.96, 0.96, 0.90, 0.016),
	"dream": Vector4(0.77, 0.78, 0.65, 0.013),
	"rella": Vector4(0.95, 0.98, 0.96, -0.016),
	"glossy": Vector4(1.03, 0.84, 0.92, 0.018),
	"cupid": Vector4(1.12, 1.08, 1.08, -0.018),
	"kitty": Vector4(1.08, 1.04, 1.05, 0.021),
	"knight": Vector4(0.98, 0.71, 0.86, 0.002),
	"rock": Vector4(1.16, 1.16, 1.11, -0.012),
	"frog": Vector4(1.13, 0.95, 1.21, 0.010),
	"henry": Vector4(0.93, 0.75, 0.77, -0.003),
	"happy": Vector4(1.12, 1.10, 1.06, -0.016),
	"giggle": Vector4(1.21, 1.15, 1.09, 0.019),
	"cotton": Vector4(0.82, 0.72, 0.68, -0.006),
	"hoppy": Vector4(1.16, 1.03, 1.23, 0.009)
}

var style := Vector4(1.0, 1.0, 1.0, 0.0)
var familiarity := 0.0
var room := ""
var subject := ""
var badge := false
var gaze := Vector2.ZERO
var invite := 0.0
var receive := 0.0
var reassure := 0.0
var listen := 0.0
var ribbon := 0.0
var bow := 0.0
var _eyes := Vector2.ZERO
var _watch := Vector2.ZERO
var _watch_left := 0.0
var _quiet := 0.0
var _hero := false
var _outfit := ""

func configure(is_hero: bool, key: String, foot: Vector2, height: float,
		scene: String, course: String, stars: int) -> void:
	if scene != room or key != _outfit or course != subject:
		clear()
	_hero = is_hero
	_outfit = key
	room = scene
	subject = course
	badge = height < 100.0
	_eyes = foot - Vector2(0.0, height * (0.82 if _hero else 0.66))
	style = HOSTS[key] if _hero else GUESTS[key]
	familiarity = clampf(stars / 36.0, 0.0, 1.0)

func clear() -> void:
	_watch_left = 0.0
	_watch = Vector2.ZERO
	_quiet = 0.0
	gaze = Vector2.ZERO
	invite = 0.0
	receive = 0.0
	reassure = 0.0
	listen = 0.0
	ribbon = 0.0
	bow = 0.0

func watch(p: Vector2) -> void:
	_watch = _toward(p)
	_watch_left = 0.85 if badge else 1.18
	_quiet = 0.0

func _toward(p: Vector2) -> Vector2:
	# 相机看向 -Z，正 X 转角使头朝下。角度限制保护长耳和头饰。
	var offset := p - _eyes
	return Vector2(atan2(offset.x, 515.0) * 0.234, atan2(offset.y, 410.0) * 0.198)

func _pulse(t: float, start: float, peak: float, hold: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(hold, end, t))

func update(dt: float, action: String, t: float, point: Vector2, voice: bool, move: bool) -> void:
	if not move:
		clear()
		return
	var busy := action != "idle" or voice or _watch_left > 0.0
	_quiet = 0.0 if busy else _quiet + dt
	_watch_left = maxf(0.0, _watch_left - dt)
	if _watch_left <= 0.0:
		_watch = Vector2.ZERO
	var target := _watch * smoothstep(0.0, 0.44, _watch_left)
	var entrance := action == "invite" or (room == "home" and action == "hello")
	var star := action == "catch" or (room == "award" and action == "win")
	var opening := 0.0
	var scoop := 0.0
	var support := 0.0
	var hear := 0.0
	var spin := 0.0
	var tip := 0.0
	if entrance:
		# 先看小朋友，再摊手介绍入口。两人视线相向，避免手臂指着屏幕外。
		opening = _pulse(t, 0.37, 0.84, 1.29, 1.75)
		target = target.lerp(_toward(ENTRY if point == NONE else point), opening)
	elif star:
		# 先抬头迎接星星，再随它落到勋章正中，并轻轻收回手。
		scoop = _pulse(t, 0.05, 0.44, 0.82, 1.46)
		var landing := STAR if point == NONE else point
		landing.y -= 320.0 * _pulse(t, 0.0, 0.22, 0.34, 0.88)
		target = target.lerp(_toward(landing), _pulse(t, 0.0, 0.22, 0.97, 1.48))
	elif room == "collection" and action == "hello":
		spin = _pulse(t, 0.10, 0.61, 1.04, 1.79)
		target = target.lerp(_toward(OUTFIT if point == NONE else point), 0.43 * spin)
	elif action == "encourage":
		support = _pulse(t, 0.0, 0.29, 0.66, 1.16)
		tip = 0.069 * _pulse(t, 0.03, 0.28, 0.31, 0.64) + 0.043 * _pulse(t, 0.52, 0.76, 0.79, 1.12)
		target *= 0.28
	elif action == "listen":
		hear = _pulse(t, 0.0, 0.41, 1.00, 1.48)
	elif room == "home" and _quiet > 8.0:
		# 长时间静候才做一次轻提示，课程中绝不自动指向正确物件。
		opening = 0.55 * _pulse(_quiet, 8.0, 8.71, 9.18, 9.87)
		target = target.lerp(_toward(ENTRY), opening)
	elif room == "island" and _quiet > 5.5:
		hear = 0.60 * _pulse(_quiet, 5.5, 6.03, 6.48, 7.07)
	elif badge and _quiet > 4.5 and subject == "english":
		hear = 0.45 * _pulse(_quiet, 4.5, 5.36, 5.9, 6.48)
	if point != NONE and not entrance and not star and action not in ["idle", "encourage"]:
		target = target.lerp(_toward(point), _pulse(t, 0.0, 0.18, 0.43, 0.79))
	if badge:
		# 画画时平滑跟笔，数学只稍微留意正在操作的物件，英语主要侧耳听。
		var attention := 0.56 if subject == "paint" else (0.34 if subject == "math" else 0.42)
		target = _toward(DESK) * 0.27 + target * attention
		if subject == "english" and voice:
			hear = maxf(hear, 0.32)
	# 所有手势都用时间缓动切换。短时间内连点或换动作不会让颈部、手臂突然复位。
	var follow := 1.0 - exp(-dt / (0.11 if subject == "paint" else 0.155))
	var ease := 1.0 - exp(-dt / 0.064)
	gaze = gaze.lerp(target, follow)
	invite = lerpf(invite, opening, ease)
	receive = lerpf(receive, scoop, ease)
	reassure = lerpf(reassure, support, ease)
	listen = lerpf(listen, hear, follow)
	ribbon = lerpf(ribbon, spin, ease)
	bow = lerpf(bow, tip, ease)
