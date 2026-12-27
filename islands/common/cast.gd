extends Node2D
## 只消费主控的进度、时间与语音状态。模型和演出不会读写用户存档。
const Spot = preload("res://cast/spot.gd")
const Cue = preload("res://cast/cue.gd")
const LOOK_NAMES := {
	"sprout":"小芽", "sproutLove":"玫瑰队长", "grace":"海风队长",
	"petalStep":"花瓣队长", "starTrace":"星光队长", "miracle":"朝阳队长"
}
const TOUR := ["miracle", "sproutLove", "grace", "petalStep", "starTrace"]
const NAMES := {
	"heart":"爱心团子","grace":"优雅团子","claire":"纯真团子","pretty":"漂亮团子",
	"eclipse":"月影团子","diana":"曙光团子","scrub":"洗澡团子","charm":"魅力团子",
	"flitter":"蝴蝶团子","silky":"魔毯团子","snow":"冰雪团子","dew":"露珠团子",
	"dream":"呼噜团子","rella":"真心团子","glossy":"长发团子","cupid":"亲爱团子",
	"kitty":"猫猫团子","knight":"骑士团子","rock":"摇滚团子","frog":"蛙蛙团子",
	"henry":"绅士团子","happy":"幸福团子","giggle":"闹闹团子","cotton":"绵绵团子","hoppy":"兔兔团子"
}
const DURATIONS := {
	"idle":0.0, "hello":1.82, "jump":0.77, "nod":0.73, "win":1.55, "discover":0.92,
	"encourage":1.2, "listen":1.5, "invite":1.82, "catch":1.55
}
var _hero: Spot
var _buddy: Spot
var _active := false
var _outfit := ""
var _guest := ""
var _time := 0.0
var _action := "idle"
var _target := Cue.NONE
var _elapsed := 0.0
var _talking := false
var _energy := -1.0
var _speaker := ""
var _animate := true

static func get_look(count: int) -> String:
	# 第一份作品即有反馈。随后以每六课一个衣橱里程碑轮换，重复练习不会推进。
	if count < 1:
		return "sprout"
	if count < 6:
		return "sproutLove"
	if count < 12:
		return "grace"
	if count < 18:
		return "petalStep"
	if count < 24:
		return "starTrace"
	return TOUR[(floori(count / 6.0) - 4) % TOUR.size()]

func present(look: String, buddy: String, hero_foot: Vector2, hero_h: float,
		buddy_foot: Vector2, buddy_h: float, room: String = "", subject: String = "", stars: int = 0) -> void:
	if _hero == null:
		var shadow := _soft_shadow()
		_hero = Spot.new()
		_hero.name = "Host"
		add_child(_hero)
		_hero.prepare(true, shadow)
		_buddy = Spot.new()
		_buddy.name = "Buddy"
		add_child(_buddy)
		_buddy.prepare(false, shadow)
	var outfit := look if LOOK_NAMES.has(look) else "sprout"
	var guest := buddy if NAMES.has(buddy) else "heart"
	var scene_changed := room != _hero.cue.room or subject != _hero.cue.subject
	if scene_changed or _outfit != outfit or _guest != guest or _hero.visible != (hero_h > 0.0) or _buddy.visible != (buddy_h > 0.0):
		react("idle")
	_outfit = outfit
	_guest = guest
	_hero.cue.configure(true, outfit, hero_foot, hero_h, room, subject, stars)
	_buddy.cue.configure(false, guest, buddy_foot, buddy_h, room, subject, stars)
	var hero_changed := _hero.set_cast(outfit, hero_foot, hero_h)
	var buddy_changed := _buddy.set_cast(guest, buddy_foot, buddy_h)
	# 星星册里的两位角色同在左侧，按另一位的实际位置转身。
	_hero.face(buddy_foot.x if _buddy.visible else 640.0)
	_buddy.face(hero_foot.x if _hero.visible else 640.0)
	_active = _hero.visible or _buddy.visible
	if _active and (hero_changed or buddy_changed or scene_changed):
		_advance(0.0, true)

func react(action: String, target: Vector2 = Cue.NONE) -> void:
	_action = action if DURATIONS.has(action) else "idle"
	_target = target if _action != "idle" and _valid_point(target) else Cue.NONE
	_elapsed = 0.0

func watch(p: Vector2) -> void:
	if not _active or not _animate or not _valid_point(p):
		return
	if _hero.visible:
		_hero.cue.watch(p)
	if _buddy.visible:
		_buddy.cue.watch(p)

func _valid_point(p: Vector2) -> bool:
	return p.x >= 0 and p.x <= 1280 and p.y >= 0 and p.y <= 720

func tick(dt: float, talking: bool, animate: bool, energy: float = -1.0, speaker: String = "") -> void:
	if not _active or not is_visible_in_tree():
		return
	var frame := clampf(dt, 0.0, 0.1)
	var force := _animate != animate
	# 暂停不推进时钟，也不吞掉尚未播放的短促音节。
	if frame <= 0.0 and not force:
		return
	_talking = talking and animate
	_speaker = speaker
	_energy = clampf(energy, 0.0, 1.0) if energy >= 0.0 else -1.0
	_animate = animate
	if animate:
		_time += frame
		_elapsed += frame
		if _action != "idle" and _elapsed >= DURATIONS[_action]:
			react("idle")
			force = true
	else:
		react("idle")
	_advance(frame, force)

func _advance(dt: float, force: bool) -> void:
	# 同台只由一方发言，另一方侧耳听。独处时由在场伙伴接住旁白。
	var guest_line := _buddy.visible and (not _hero.visible or _speaker in ["heart", "bunny", "bear"])
	var hero_talk := _talking and not guest_line
	var guest_talk := _talking and guest_line
	_hero.advance(_time, dt, hero_talk, _animate, _action, _elapsed, force, _energy, guest_talk, _target)
	_buddy.advance(_time, dt, guest_talk, _animate, _action, _elapsed, force, _energy, hero_talk, _target)

func _soft_shadow() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.46, 0.68, 0.84, 0.94, 1.0])
	grad.colors = PackedColorArray([
		Color.WHITE, Color(1,1,1,0.94), Color(1,1,1,0.68), Color(1,1,1,0.32),
		Color(1,1,1,0.10), Color(1,1,1,0.02), Color(1,1,1,0.0)
	])
	var shadow := GradientTexture2D.new()
	shadow.gradient = grad
	shadow.width = 64
	shadow.height = 64
	shadow.fill = GradientTexture2D.FILL_RADIAL
	shadow.fill_from = Vector2(0.5, 0.5)
	shadow.fill_to = Vector2(1.0, 0.5)
	return shadow
