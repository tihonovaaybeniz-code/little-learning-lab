extends "res://islets/workshop.gd"
## 一份实例装配玩具，另一份装配托台。与地图共用造型和动作，转动时只改玩具的根节点。
const FOOT := -49.0
const FINISH := 1.25
const RING_STARS := 6
var model := ""
var size := 1.0
var gesture := Gesture.HOP
var _assembling := false
var _ring_current_group := 0
var _ring_next_group := 0
var _ring_lit:Array[bool] = []
var _ring_earned := 0
var _ring_current := -1
var _ring_next := -1

func reset() -> void:
	super.reset()
	_ring_current_group = 0
	_ring_next_group = 0
	_ring_lit.clear()
	_ring_earned = 0
	_ring_current = -1
	_ring_next = -1

func _put(kind:Mold, p:Vector3, r:Vector3, c:int, axes:=Basis.IDENTITY, gloss:=0.4) -> void:
	# 原展品的石座属于地图。礼物另有小展台，只取主模型及其所有子关节。
	if _assembling and motion==0:
		return
	super._put(kind,p,r,c,axes,gloss)

func moving(kind:Motion,pivot:=Vector3.ZERO,seed:=0.0,speed:=1.0) -> void:
	if kind==Motion.TOY:
		pose = Transform3D(FACE,Vector3.ZERO)
	super.moving(kind,pivot,seed,speed)

func make_toy(subject:String,page:Dictionary,tier:int) -> void:
	reset()
	var theme:Array = ATLAS[subject][page.id]
	accent = theme[1]
	second = theme[2]
	night = theme[0]=="dusk"
	snow = theme[0]=="ice"
	shore = theme[0] in ["ocean","sand"]
	done = 63 if tier==2 else 0
	model = theme[2+tier]
	gesture = _action(model)
	_assembling = true
	_dais(FOCUS,model,1.0,true)
	_assembling = false
	_fit_to_turntable()

func _fit_to_turntable() -> void:
	# 静态正面宽度不能覆盖转到侧面的情况，逐零件计算绕竖轴旋转时的包络半径。
	var radius := 0.0
	var top := 0.0
	var local := Transform3D(FACE.transposed(),Vector3.ZERO)
	for kind in rows:
		var box_bounds := _mold(kind).get_aabb()
		for part in rows[kind]:
			var bounds:AABB = local*part[0]*box_bounds
			var half_x := maxf(absf(bounds.position.x),absf(bounds.end.x))
			var half_z := maxf(absf(bounds.position.z),absf(bounds.end.z))
			radius = maxf(radius,Vector2(half_x,half_z).length())
			top = maxf(top,bounds.end.y)
	var width_limit := 71.0 if gesture==Gesture.CRUISE else 82.0
	var top_limit := 114.0 if gesture in [Gesture.HOP,Gesture.TAKEOFF] else 119.0
	size = minf(1.24,minf(width_limit/maxf(radius,1.0),top_limit/maxf(top,1.0)))

func show_toy(t:float,heading:float,greeting:float,dt:float,animate:bool) -> void:
	_base.visible = t>=0.274
	if not _base.visible:
		return
	var growth := smoothstep(0.274,0.85,t)
	var spring := sin(PI*smoothstep(0.34,1.02,t))
	var settle := sin(TAU*smoothstep(0.65,1.23,t))
	var k := size*(0.116+0.884*growth+0.021*spring-0.009*settle)
	var center := v(0,FOOT+13.8*spring-1.3*settle)
	# 玩具尚小时在盒内转过大半圈，出盒后减速朝前，摆正时所有模型共享同一朝向。
	var turn := heading-TAU*(1-smoothstep(0.278,0.67,t))-0.23*settle
	var axes := FACE*roll(0.055*settle)*tilt(0.113)*yaw(turn)*FACE.transposed()
	var xf := Transform3D(axes.scaled(Vector3.ONE*k),FACE*center)
	if greeting>0.0 and greeting<1.0:
		xf *= _gesture(gesture,greeting,Vector3.ZERO)
	_base.transform = xf
	if not animate:
		rest()
	elif dt>0:
		# 招手时让齿轮、风叶和车轮随手势略微加快。
		var speed := 1.0+2.7*sin(PI*greeting) if greeting>=0 and greeting<=1 else 1.0
		move(dt*speed,true)

func make_stage(subject:String,tier:int,paper_color:int) -> void:
	reset()
	var gold := tier==2
	var stripe := GOLD if gold else paper_color
	var gem := 0xe64a77 if gold else LEMON
	var trim := mix_color(stripe,CREAM,0.43)
	shade(v(1,-11,1),82,46,0.29)
	disk(v(0,-6),64,5.7,40,mix_color(stripe,BROWN,0.39))
	disk(v(0,-1),69,7,44,stripe)
	disk(v(0,4),70,3.8,45,trim)
	disk(v(0,7),64,3.2,39,MILK)
	disk(v(0,9),51,2.2,33,mix_color(MILK,0xffdfa4,0.52))
	shade(v(0,11.3),46,24,0.25)
	for j in 9:
		var a := (j+1)*PI/10.0
		var p := v(67*cos(a),-1,43*sin(a))
		bead(p,3.15,CREAM if j%2==0 else LEMON)
	coin(v(0,0,43),10.9,3.4,trim)
	coin(v(0,0,45),8.5,3.3,paper_color if not gold else MILK)
	if subject=="paint":
		heart(v(0,0,49),6.7,gem)
	elif subject=="math":
		star(v(0,0,49),6.6,gem,Basis.IDENTITY)
	else:
		flower(v(0,0,49),6.6,gem,Basis.IDENTITY,MILK)
	if gold:
		for s in [-1,1]:
			star(v(s*21,0,42),5.5,MILK,Basis.IDENTITY)

func show_stage(t:float) -> void:
	_base.visible = t>=0.635
	if not _base.visible:
		return
	var appear := smoothstep(0.635,0.923,t)
	var settle := 0.044*sin(PI*smoothstep(0.78,1.17,t))
	var k := 0.042+0.958*appear+settle
	var height := 0.05+0.95*appear
	var b := FACE*tilt(0.263)*Basis.from_scale(v(k,height,k))
	_base.transform = Transform3D(b,FACE*v(0,-60.0,0))

static func ring_layout(marks:Array,current_lesson:int=-1,next_override:int=-2) -> Dictionary:
	var lit:Array[bool] = []
	var earned := 0
	for i in RING_STARS:
		var done_i := i<marks.size() and bool(marks[i])
		lit.append(done_i)
		if done_i:
			earned += 1
	var cur := current_lesson if current_lesson>=0 and current_lesson<RING_STARS else -1
	var next_idx := -1
	if earned<RING_STARS:
		if next_override>=0 and next_override<RING_STARS and not lit[next_override]:
			next_idx = next_override
		else:
			var start := (cur+1)%RING_STARS if cur>=0 else 0
			for offset in RING_STARS:
				var idx := (start+offset)%RING_STARS
				if not lit[idx]:
					next_idx = idx
					break
	return {"lit":lit,"earned":earned,"current":cur,"next":next_idx,"complete":earned>=RING_STARS}

static func ring_slot_pos(index:int) -> Vector3:
	# 沿底座前沿从左到右排列 6 颗软陶成长星，与领奖卡和岛上 6 课顺序一致。
	var u := clampi(index,0,RING_STARS-1)/float(RING_STARS-1)
	var angle := lerpf(PI*0.90,PI*0.10,u)
	return Vector3(76.0*cos(angle),3.0,48.0*sin(angle))

func make_growth_stage(subject:String,paper_color:int,marks:Array,current_lesson:int=-1,next_override:int=-2,show_next_beacon:bool=true) -> Dictionary:
	reset()
	var info := ring_layout(marks,current_lesson,next_override)
	_ring_lit = info.lit
	_ring_earned = info.earned
	_ring_current = info.current
	_ring_next = info.next if show_next_beacon else -1
	var full:bool = info.complete
	var stripe := GOLD if full else paper_color
	var gem := 0xe64a77 if full else LEMON
	var trim := mix_color(stripe,CREAM,0.44)
	var unlit_star := mix_color(CREAM,TOAST,0.34)
	var beacon_rim := CORAL if subject=="math" else MINT
	shade(v(1,-11,1),82,46,0.29)
	disk(v(0,-6),66,5.6,41,mix_color(stripe,BROWN,0.39))
	disk(v(0,-1),71,6.8,45,stripe)
	disk(v(0,4),72,3.6,46,trim)
	disk(v(0,7),62,3.1,38,MILK)
	disk(v(0,9),49,2.1,32,mix_color(MILK,0xffdfa4,0.52))
	shade(v(0,11.3),45,23,0.24)
	# 正中前徽保持紧凑，与 6 颗软陶星槽错开留白。
	coin(v(0,-1.5,43),8.4,3.1,trim)
	coin(v(0,-1.5,45),6.6,3.0,MILK if full else paper_color)
	if subject=="paint":
		heart(v(0,-1.5,48),5.2,gem)
	elif subject=="math":
		star(v(0,-1.5,48),5.1,gem,Basis.IDENTITY)
	else:
		flower(v(0,-1.5,48),5.1,gem,Basis.IDENTITY,MILK)
	# 相邻已点亮星槽之间补小金珠，体现逐颗串联的成长环。
	for i in RING_STARS-1:
		var a := lerpf(PI*0.90,PI*0.10,(i+0.5)/float(RING_STARS-1))
		var mid := v(74.5*cos(a),1.5,47.0*sin(a))
		var both_lit := _ring_lit[i] and _ring_lit[i+1]
		bead(mid,2.7 if both_lit else 2.1,GOLD if both_lit else CREAM,0.82 if both_lit else 0.40)
	for i in RING_STARS:
		var p := ring_slot_pos(i)
		var is_lit := _ring_lit[i]
		var is_cur := is_lit and i==_ring_current
		var is_next := not is_lit and i==_ring_next
		var pad_color := GOLD if is_cur else (CREAM if is_lit else (beacon_rim if is_next else mix_color(CREAM,BROWN,0.22)))
		disk(p+v(0,-2.0,0),8.2 if is_cur else 7.4,2.2,6.4 if is_cur else 5.8,pad_color,Basis.IDENTITY,0.55 if is_lit or is_next else 0.30)
		if is_cur:
			moving(Motion.FIXED,p+v(0,4.5,1.5))
			_ring_current_group = motion
			disk(p+v(0,0.4,0.4),7.0,1.7,5.4,LEMON,Basis.IDENTITY,0.78)
			star(p+v(0,4.8,2.2),8.2,GOLD,Basis.IDENTITY,0.92)
			bead(p+v(0,9.0,3.2),2.2,MILK,0.95)
			fixed()
		elif is_lit:
			star(p+v(0,4.0,1.8),7.2,GOLD,Basis.IDENTITY,0.82)
			bead(p+v(0,7.5,2.6),1.8,CREAM,0.86)
		elif is_next:
			moving(Motion.FIXED,p+v(0,4.2,1.6))
			_ring_next_group = motion
			disk(p+v(0,0.6,0.6),6.4,1.8,5.1,MILK,Basis.IDENTITY,0.72)
			star(p+v(0,4.2,2.0),6.4,beacon_rim,Basis.IDENTITY,0.88)
			bead(p+v(0,8.2,2.8),2.3,LEMON,0.95)
			fixed()
		else:
			star(p+v(0,2.5,1.2),5.7,unlit_star,Basis.IDENTITY,0.24)
	return info

func show_growth_stage(t:float,pulse:float,animate:bool) -> void:
	if _base==null:
		return
	_base.visible = true
	var appear := smoothstep(0.0,0.62,t) if t<1.0 else 1.0
	var settle := 0.036*sin(PI*smoothstep(0.35,1.0,t)) if t<1.0 else 0.0
	var k := 0.28+0.72*appear+settle if t<1.0 else 1.0
	var height := 0.30+0.70*appear if t<1.0 else 1.0
	var b := FACE*tilt(0.263)*Basis.from_scale(v(k,height,k))
	_base.transform = Transform3D(b,FACE*v(0,-60.0,0))
	if _ring_current_group>0:
		var target := Transform3D.IDENTITY
		if animate and pulse>0.0 and pulse<1.0:
			var wave := sin(PI*pulse)
			var anchor:Vector3 = groups[_ring_current_group].pivot
			var sc := Basis.from_scale(Vector3.ONE*(1.0+0.16*wave))
			target = Transform3D(sc,anchor+v(0,4.6*wave,0)-sc*anchor)
		if _transforms[_ring_current_group]!=target:
			_set_motion(_ring_current_group,target)
	if _ring_next_group>0:
		var next_xf := Transform3D.IDENTITY
		if animate and pulse>0.0 and pulse<1.0:
			var wave := sin(PI*pulse)
			var bob := sin(TAU*pulse)*wave
			var anchor:Vector3 = groups[_ring_next_group].pivot
			var sc := Basis.from_scale(Vector3.ONE*(1.0+0.12*wave))
			next_xf = Transform3D(sc,anchor+v(0,3.6*wave+1.8*bob,0)-sc*anchor)
		if _transforms[_ring_next_group]!=next_xf:
			_set_motion(_ring_next_group,next_xf)
