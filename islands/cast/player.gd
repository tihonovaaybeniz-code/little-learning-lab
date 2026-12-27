extends Node3D
## 课间舞台驱动，角色造型与关卡状态分离。
const Grove = preload("res://cast/grove.gd")
const Cue = preload("res://cast/cue.gd")
const SILKS := ["grace", "petalStep", "starTrace"]
var model_id: String
var look: String
var hero: bool
var width: float
var feet_distance := 0.0
var _body := Grove.new()
var _talk := 0.0
var _phrase := 0.0
var _attend := 0.0
var _jaw := 0.0
var _seed := 0.0
var _last_knee := 0.0

func prepare(model: String, is_hero: bool) -> void:
	model_id = model
	hero = is_hero
	width = .68 if hero else .84
	feet_distance = .140 if hero else .196
	_seed = 0.0 if hero else float(model.hash() % 48) * 0.071
	add_child(_body)
	dress(model)

func dress(outfit: String) -> void:
	if look == outfit:
		return
	look = outfit
	_body.make(look, hero)
	_last_knee = -1.0

func pose(bone: String, rx: float, ry: float, rz: float) -> void:
	_body.turn(bone, Vector3(rx, ry, rz))

func _expression(key: String, amount: float) -> void:
	_body.express(key, amount)

func reset_speech() -> void:
	_talk = 0.0
	_phrase = 0.0
	_attend = 0.0
	_jaw = 0.0

func listen(dt: float, talking: bool, energy: float, listening: bool, move: bool) -> void:
	if not move:
		reset_speech()
		return
	# 有数据时尊重句中的安静区间。旧音频只轻启一次，再保持很小的开口。
	var measured := energy >= 0.0
	var loudness := energy if measured else 0.44
	var activity := smoothstep(0.018, 0.58, loudness)
	var target := activity if talking else 0.0
	var opening := 0.0
	if talking:
		opening = 0.56 * sqrt(loudness) * smoothstep(0.015, 0.14, loudness) if measured else 0.12 + 0.16 * (1.0 - _talk)
	# 下颌在一个采样窗内响应；身体按语句缓动，两段时间常数之差给出轻柔重音。
	_jaw = lerpf(_jaw, opening, 1.0 - exp(-dt / (0.020 if opening > _jaw else 0.038)))
	if listening or _jaw < 0.002:
		_jaw = 0.0
	_talk = lerpf(_talk, target, 1.0 - exp(-dt / (0.155 if target > _talk else 0.28)))
	_phrase = lerpf(_phrase, _talk, 1.0 - exp(-dt / 0.40))
	_attend = lerpf(_attend, activity if listening else 0.0, 1.0 - exp(-dt / 0.32))

func _glance(t: float) -> float:
	# 不同角色的目光停留相位错开。只在慢速待机时抬头看两侧，不指向答案。
	var phase := fmod(t, 14.6)
	var first := smoothstep(2.5, 3.0, phase) * (1.0 - smoothstep(3.48, 4.26, phase))
	var second := smoothstep(8.22, 8.72, phase) * (1.0 - smoothstep(9.08, 9.92, phase))
	return (0.074 * first - 0.068 * second) * (1.0 - maxf(_talk, _attend))

func perform(time: float, inward: float, move: bool, welcome: float, cheer: float,
		nod: float, airborne: float, stretch: float, delight: float, cue: Cue) -> void:
	var t := time * cue.style.x + _seed
	var breathe := sin(t * 2.15) if move else 0.0
	var sway := sin(t * 2.15 - 0.55) * cue.style.y if move else 0.0
	var breeze := sin(t * 1.45 + 0.4) if move else 0.0
	var wave := sin(t * 6.8) if move else 0.0
	var speech := clampf((_talk - _phrase) * 2.0, -0.68, 0.95)
	var attention := 0.5 + 0.5 * sin(t * 0.72) if move else 0.5
	var joy := sin(t * 4.4) * cheer if move else 0.0
	var gaze := inward * (0.10 + 0.05 * attention - 0.036 * _talk - 0.105 * _attend)
	var focus := cue.gaze
	var lean := cue.style.w * inward if move else 0.0
	var ear := inward * cue.listen
	var nod_extra := cue.bow + 0.016 * cue.reassure
	position.y = airborne
	rotation.y = inward * (0.18 if hero else 0.14)
	# 身体稍侧向伙伴，眼睛始终朝向小朋友。
	if hero:
		var curtsy := 0.045 * (welcome + cue.ribbon) if look == "grace" else 0.0
		var reach := 0.035 * cue.receive if look == "starTrace" else 0.0
		var spin := inward * cue.ribbon
		var neck := 0.026 + 0.022 * sway + 0.045 * speech - 0.031 * cheer + 0.135 * nod - 0.056 * delight
		var side := -inward * (0.054 + 0.025 * welcome - 0.02 * _talk + 0.026 * _attend) + 0.022 * sway
		var crouch := clampf(-stretch / 0.044, 0.0, 1.0)
		_legs(crouch, airborne)
		pose("Spine", 0.026 - 0.018 * breathe + 0.048 * cheer + 0.042 * nod - 0.018 * _phrase + 0.3 * nod_extra + curtsy + 0.03 * crouch - 0.026 * cue.receive,
			-0.038 * inward + 0.24 * focus.x - 0.066 * spin, 0.023 * inward + 0.018 * breathe + 0.024 * joy - 0.026 * ear)
		pose("Head", clampf(neck + focus.y + nod_extra + curtsy - reach, -0.25, 0.25),
			clampf(-gaze + 0.82 * focus.x + 0.05 * spin, -0.37, 0.37),
			clampf(side + lean - 0.078 * ear + 0.035 * spin, -0.19, 0.19))
		_arms(inward, sway, wave, welcome, cheer, cue)
		_face(t, breathe, breeze, sway, wave, move, welcome, cheer, delight, cue)
	else:
		# 轻量三骨架的头饰、耳朵和手臂是同一表面，限制旋转和形变。
		var softness := 0.72 if model_id in ["scrub", "cotton", "heart"] else 1.0
		var stretch_y := 1.0 + stretch * softness
		var stretch_x := 1.0 - stretch * softness * 0.44
		_body.scale = Vector3(stretch_x, stretch_y, stretch_x)
		var answer := 0.014 * cue.reassure + 0.024 * cue.invite
		pose("Spine", -0.014 * breathe + 0.026 * nod + 0.018 * cheer - 0.017 * _phrase + 0.30 * nod_extra - 0.019 * cue.receive,
			-0.024 * inward + 0.19 * focus.x, softness * (0.014 * breathe + 0.026 * joy - 0.016 * ear))
		var peer := 0.095 * nod + 0.047 * speech + 0.016 * sway - 0.021 * cheer - 0.045 * delight + 0.77 * focus.y + 0.86 * nod_extra
		var tilt := softness * (-0.018 * inward + 0.021 * sway + 0.052 * joy - 0.052 * inward * welcome - 0.029 * inward * _attend + lean - 0.062 * ear + answer * inward)
		var glance := _glance(t) * (1.0 - cheer) * softness if move and not cue.badge else 0.0
		pose("Head", clampf(peer, -0.12, 0.12), clampf(-gaze * 0.58 + glance + 0.80 * focus.x, -0.18, 0.18), clampf(tilt, -0.11, 0.11))
		_face(t, breathe, breeze, sway, wave, move, welcome, cheer, delight, cue)
		if not hero:
			for sign_x in [-1, 1]:
				var side := float(sign_x)
				var prefix := "Left" if side > 0.0 else "Right"
				var flutter := sin(t * 7.6 + side * 0.6) * cheer
				# 爱心团子保留原模型对双臂角度的限制，衣摆不跟手臂一起拉伸。
				var lift := 0.022 * (cue.invite + cue.receive) if inward * side > 0 else 0.0
				pose(prefix + "Arm", -0.17 - 0.035 * cheer + 0.024 * flutter - lift,
					-side * (0.08 + 0.028 * cheer), side * clampf(-0.135 + 0.042 * cheer + 0.028 * sway + lift, -0.20, -0.05))
				pose(prefix + "ForeArm", -0.25 + 0.028 * sway - 0.028 * cheer, -0.16 * side, side * 0.018 * cheer)
				pose(prefix + "Hand", -0.05, 0.0, side * (0.04 + 0.018 * flutter))

func _legs(crouch: float, airborne: float) -> void:
	# 大腿与小腿反向屈伸，踝关节反补，脚尖不随起跳准备一起旋转。
	var knee := 0.068 * crouch + minf(0.052, airborne * 1.4)
	position.y -= 0.225 * knee * knee
	if is_equal_approx(_last_knee, knee):
		return
	_last_knee = knee
	for prefix in ["Left", "Right"]:
		pose(prefix + "UpLeg", -knee, 0.0, 0.0)
		pose(prefix + "Leg", 2.0 * knee, 0.0, 0.0)
		pose(prefix + "Foot", -knee, 0.0, 0.0)

func _arms(inward: float, sway: float, wave: float, welcome: float, cheer: float, cue: Cue) -> void:
	for sign_x in [-1, 1]:
		var side := float(sign_x)
		var prefix := "Left" if side > 0.0 else "Right"
		var near := inward * side > 0.0
		var lift := maxf(welcome if near else 0.0, cheer)
		var beckon := cue.invite if near else 0.0
		var cup := cue.receive
		# 首页为标题让出顶部，领奖时弯肘在身前接住星星。收集页避免伸手挡住伙伴。
		if near and cue.room == "home":
			lift *= 0.66
		if near and cue.room == "award":
			lift *= 0.12
		if near and cue.room == "collection":
			lift *= 0.31
		var talk := (0.35 * _talk + 0.65 * _phrase) * (1.0 - lift) if near else 0.0
		# 从自然垂手平滑抬肘，弯曲前臂形成问候，不越过两侧的按钮。
		var arm_x := lerpf(-0.15 - 0.15 * talk, -0.28, lift)
		var arm_y := lerpf(-0.16 - 0.24 * talk, -0.36, lift)
		var arm_z := lerpf(-0.41 - 0.01 * talk, 0.53 + 0.05 * cheer + 0.032 * wave, lift)
		var bend := lerpf(-0.34 - 0.38 * talk, -0.86, lift) + 0.04 * sway
		var swing := lerpf(-0.04 - 0.18 * talk, 0.63 + 0.09 * wave, lift)
		var yaw := -0.22 - 0.10 * talk
		if beckon > 0.001:
			# 画室用小弧线，数学的手势节拍短而稳，英语以开掌邀请为主。
			var stroke := wave * 0.068 if cue.subject == "paint" else 0.0
			var count := absf(wave) * 0.055 if cue.subject == "math" else 0.0
			arm_x = lerpf(arm_x, -0.16 - 0.035 * cue.familiarity, beckon)
			arm_y = lerpf(arm_y, -0.22, beckon)
			arm_z = lerpf(arm_z, 0.15 + stroke - count, beckon)
			bend = lerpf(bend, -0.52 - 0.04 * cue.familiarity, beckon)
			yaw = lerpf(yaw, -0.15, beckon)
			swing = lerpf(swing, 0.26 + 0.5 * stroke + count, beckon)
		if cup > 0.001:
			arm_x = lerpf(arm_x, -0.60, cup)
			arm_y = lerpf(arm_y, -0.55, cup)
			arm_z = lerpf(arm_z, -0.32, cup)
			bend = lerpf(bend, -1.06, cup)
			swing = lerpf(swing, 0.35, cup)
			yaw = lerpf(yaw, -0.26, cup)
		if near and cue.reassure > 0.001:
			arm_x = lerpf(arm_x, -0.34, cue.reassure)
			arm_y = lerpf(arm_y, -0.55, cue.reassure)
			arm_z = lerpf(arm_z, -0.24, cue.reassure)
			bend = lerpf(bend, -1.07, cue.reassure)
			swing = lerpf(swing, -0.18, cue.reassure)
			yaw = lerpf(yaw, -0.45, cue.reassure)
		pose(prefix + "Arm", arm_x, side * arm_y, side * (arm_z + 0.022 * sway))
		pose(prefix + "ForeArm", bend, side * yaw, side * swing)
		pose(prefix + "Hand", -0.05 - 0.10 * cup, -side * (0.06 + 0.11 * beckon), side * (0.08 + lift * wave * 0.16 + 0.10 * cup))

func _face(t: float, breathe: float, breeze: float, sway: float, wave: float,
		move: bool, welcome: float, cheer: float, delight: float, cue: Cue) -> void:
	if model_id == "miracle":
		# 帽叶与衣摆对动作有少量延迟。
		pose("Neck", 0.026 * (_talk - _phrase), 0.0, 0.008 * sway)
		pose("MiracleHairSocket", 0.028 * sway - 0.024 * cue.receive, 0.045 * breeze, 0.024 * wave)
		pose("MiracleSkirtSocket", 0.015 * breathe, 0.026 * sway + 0.030 * cue.ribbon, 0.018 * cheer * wave)
	var blink := 0.0
	if move:
		var first := maxf(0.0, 1.0 - absf(fmod(t + 1.6, 4.1) - 0.13) / 0.11)
		var second := maxf(0.0, 1.0 - absf(fmod(t + 1.6, 12.3) - 0.41) / 0.10)
		blink = maxf(first, second)
	_expression("Smile", minf(0.92, 0.55 + 0.05 * cue.familiarity + 0.04 * breathe + 0.14 * _talk + 0.42 * cheer + 0.1 * welcome + 0.14 * delight + 0.08 * cue.reassure))
	_expression("Tender", minf(0.82, 0.36 + 0.20 * _talk + 0.34 * cheer - 0.15 * delight + 0.22 * cue.reassure))
	_expression("LidSoft", maxf(blink, 0.14 * cheer))
	_expression("JawOpen", _jaw)
	_expression("HairLift", 0.22 * delight)
	var hair_shift := 0.22 * breeze + 0.12 * cheer * sway
	_expression("HairLeft", maxf(0.0, hair_shift) * 0.28)
	_expression("HairRight", maxf(0.0, -hair_shift) * 0.28)
	var flourish := 0.15 * cue.ribbon if look == "petalStep" else 0.065 * cue.ribbon
	_expression("HemOpen", flourish + cheer * absf(sin(t * 6.3)) * 0.18 if move else 0.0)
