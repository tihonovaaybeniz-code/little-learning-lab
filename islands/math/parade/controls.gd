extends RefCounted
## 图案、演员和脚边的号码属于同一列。单点和拖放共用同一次松手判定。
const ACTION := 10
const MODE := 20
const UNDO := 21
const EXTRA := 22
const PLAY := 23
const BUTTONS := {
	MODE:Rect2(36,554,168,127),
	ACTION:Rect2(238,554,196,127),
	ACTION+1:Rect2(454,554,196,127),
	ACTION+2:Rect2(670,554,196,127),
	PLAY:Rect2(942,554,296,127),
	UNDO:Rect2(24,299,110,108),
	EXTRA:Rect2(1145,112,110,112)
}
var held := -1
var origin := Vector2.ZERO
var finger := Vector2.ZERO
var dragging := false
var hover := -1
var stopping := false
var distance := 0.0

static func column(p:Vector2) -> int:
	if p.y < 104 or p.y > 534 or p.x < 160 or p.x > 1120:
		return -1
	return mini(3,floori((p.x-160.0)/240.0))

static func hit(p:Vector2) -> int:
	for key in BUTTONS:
		var rect:Rect2 = BUTTONS[key]
		if rect.grow(8).has_point(p):
			return key
	return column(p)

static func tile(code:int) -> bool:
	return code >= ACTION and code <= ACTION+2

func cancel() -> void:
	held = -1
	dragging = false
	hover = -1
	stopping = false
	distance = 0.0

func press(p:Vector2,playing:bool) -> void:
	cancel()
	held = hit(p)
	origin = p
	finger = p
	stopping = held == PLAY and playing

func move(p:Vector2,free:bool) -> void:
	finger = p
	distance = maxf(distance,origin.distance_to(p))
	if distance >= 24 and (tile(held) or (free and held >= 0 and held < 4)):
		dragging = true
		hover = column(p)

func tapped() -> bool:
	return distance < 23 or (distance < 56 and held == hit(finger))
