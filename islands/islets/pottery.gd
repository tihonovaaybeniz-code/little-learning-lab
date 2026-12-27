extends RefCounted
## 小岛的软陶模具。每一类零件在图形设备只保留一份网格，岛屿按形状批量摆放。

const CLAY := preload("res://islets/porcelain.gdshader")
const SHADOW := preload("res://islets/pool.gdshader")
enum Mold { SEED, BERRY, PLUM, MELON, DISK, BUTTON, BRICK, TILE, CONE, TRAY, STAR, HALO, SHADE }
const FACE := Basis(Vector3.RIGHT,-0.643501109)
const VIEW := Vector3(0,0.6,0.8)
const FOCUS := Vector2(640,378)
const PINS := [
	Vector2(350,478), Vector2(616,514), Vector2(903,488),
	Vector2(995,303), Vector2(726,327), Vector2(394,297)
]
const CREAM := 0xffedc9
const MILK := 0xfff7e1
const GOLD := 0xffbd43
const HONEY := 0xf4953e
const ROSE := 0xec4769
const PINK := 0xff91ab
const DARK := 0x563342
const BROWN := 0xae5f3a
const TOAST := 0xe7944e
const LIME := 0xbcd957
const LEAF := 0x63bd5a
const MINT := 0x41c6a2
const OCEAN := 0x2397c7
const SKY := 0x75d9f6
const LILAC := 0xa18ae9
const LEMON := 0xffde62
const CORAL := 0xff6853

# 把旋转支点作为小组存储，只让真正有动作的零件逐帧更新。
enum Motion { FIXED, PIN, BALLOON, TWIRL, CLOCK, ROCK, FIREFLY, FLOAT, SAIL, SPROUT, TOY }
enum Gesture { HOP, CRUISE, CHIME, TURN, UNFOLD, TAKEOFF }
var rows: Dictionary = {}
var motion := 0
var groups: Array = [{}]
var pose := Transform3D.IDENTITY
var _poses: Array[Transform3D] = []
var _molds: Dictionary = {}
var _clay := ShaderMaterial.new()
var _shade := ShaderMaterial.new()
var _animated: Array = []
var _transforms: Array[Transform3D] = [Transform3D.IDENTITY]
var _base: Node3D
var _pin := -1
var _spark := 0.0
var _last_time := 0.0
var _rest := false
var _toy := -1
var _toy_time := 0.0
var _glints: MultiMeshInstance3D

func _init() -> void:
	_clay.shader = CLAY
	_shade.shader = SHADOW

static func at(x:float, y:float, h:=0.0) -> Vector3:
	# 眼睛与地面的仰角正弦为 3/5。与相机共用一组精确常数，让二维徽章锁定三维石台。
	return Vector3(x - FOCUS.x, h, (y - FOCUS.y + h * 0.8)/0.6)

static func screen(p:Vector3) -> Vector2:
	return FOCUS + Vector2(p.x, 0.6 * p.z - 0.8 * p.y)

static func roll(r:float) -> Basis:
	return Basis(Vector3.BACK,r)

static func yaw(r:float) -> Basis:
	return Basis(Vector3.UP,r)

static func tilt(r:float) -> Basis:
	return Basis(Vector3.RIGHT,r)

static func mix_color(a:int, b:int, ratio:float) -> int:
	return Color.hex((a<<8)|255).lerp(Color.hex((b<<8)|255),ratio).to_rgba32() >> 8

func begin(p:Vector3, axes:=Basis.IDENTITY, size:=1.0) -> void:
	_poses.append(pose)
	pose *= Transform3D(axes.scaled(Vector3.ONE*size),p)

func end() -> void:
	pose = _poses.pop_back()

func moving(kind:Motion, pivot:=Vector3.ZERO, seed:=0.0, speed:=1.0) -> void:
	var parent := motion
	motion = groups.size()
	groups.append({"kind":kind, "pivot":pose*pivot,"seed":seed,"speed":speed,"parent":parent})
	_transforms.append(Transform3D.IDENTITY)

func fixed() -> void:
	if motion>0:
		motion = groups[motion].parent

func _put(kind:Mold, p:Vector3, r:Vector3, c:int, axes:=Basis.IDENTITY, gloss:=0.4) -> void:
	var t := pose * Transform3D(axes * Basis.from_scale(r),p)
	if not rows.has(kind):
		rows[kind] = []
	var col := Color.hex((c << 8) | 255)
	col.a = gloss
	rows[kind].append([t,col,motion])

func egg(p:Vector3, w:float, h:float, d:float, c:int, axes:=Basis.IDENTITY, gloss:=0.38) -> void:
	var size := maxf(maxf(w,h),d) * pose.basis.x.length()
	var mold := Mold.SEED if size < 6.5 else (Mold.BERRY if size < 17.5 else (Mold.PLUM if size < 47.0 else Mold.MELON))
	_put(mold,p,Vector3(w,h,d),c,axes,gloss)

func bead(p:Vector3, r:float, c:int, gloss:=0.6) -> void:
	egg(p,r,r,r,c,Basis.IDENTITY,gloss)

func disk(p:Vector3, w:float, h:float, d:float, c:int, axes:=Basis.IDENTITY, gloss:=0.45) -> void:
	_put(Mold.BUTTON if maxf(w,d)<25.0 else Mold.DISK,p,Vector3(w,h,d),c,axes,gloss)

func box(p:Vector3, w:float, h:float, d:float, c:int, axes:=Basis.IDENTITY, gloss:=0.32) -> void:
	# 小路砖和窄木条用低细分的圆角截面，镜头近处的大礼盒保留足够弧度。
	var narrow := minf(minf(w,h),d)<6.0 or maxf(maxf(w,h),d)<20.0
	_put(Mold.TILE if narrow else Mold.BRICK,p,Vector3(w,h,d),c,axes,gloss)

func cone(p:Vector3, w:float, h:float, d:float, c:int, axes:=Basis.IDENTITY) -> void:
	_put(Mold.CONE,p,Vector3(w,h,d),c,axes)

func star(p:Vector3, r:float, c:int, axes:=FACE, gloss:=0.67) -> void:
	_put(Mold.STAR,p,Vector3(r,r*0.26,r),c,axes * tilt(PI/2),gloss)

func hoop(p:Vector3, w:float, h:float, c:int, axes:=FACE) -> void:
	_put(Mold.HALO,p,Vector3(w,w*0.13,h),c,axes * tilt(PI/2))

func shade(p:Vector3, w:float, d:float, alpha:=0.27, tint:=0x593444) -> void:
	# 在水平表面投下一片软阴影。透明阴影独立合批，保持彩色积木不透明。
	_put(Mold.SHADE,p,Vector3(w,1.0,d),tint,Basis.IDENTITY,alpha)

func rod(a:Vector3,b:Vector3,r:float,c:int,smooth:=false) -> void:
	var axis := b-a
	if axis.length_squared()<0.01:
		return
	disk((a+b)*0.5,r,axis.length()*0.5,r,c,Basis(Quaternion(Vector3.UP,axis.normalized())))
	if smooth:
		bead(a,r,c)
		bead(b,r,c)

func _mold(kind:Mold) -> Mesh:
	if _molds.has(kind):
		return _molds[kind]
	var result: Mesh
	match kind:
		Mold.SEED, Mold.BERRY, Mold.PLUM, Mold.MELON:
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = [7,10,15,24][kind]
			s.rings = [3,4,7,11][kind]
			result = s
		Mold.SHADE:
			var q := PlaneMesh.new()
			q.size = Vector2(2,2)
			result = q
		Mold.CONE:
			result = _turn([Vector2(0,-1),Vector2(0.9,-1),Vector2(1.0,-0.94),Vector2(0.98,-0.78),
					Vector2(0.17,0.88),Vector2(0.10,0.97),Vector2(0,1)],20,kind)
		Mold.HALO:
			var rings := []
			for i in 9:
				var a := TAU*i/8.0
				rings.append(Vector2(0.866 + cos(a)*0.134, sin(a)))
			result = _turn(rings,24,kind)
		Mold.TRAY:
			result = _turn([Vector2(0,-1),Vector2(0.92,-1),Vector2(0.967,-0.87),Vector2(0.991,-0.6),
				Vector2(1,0.0),Vector2(0.993,0.61),Vector2(0.98,0.88),Vector2(0.96,1),
				Vector2(0.85,1),Vector2(0,1)],96,kind)
		Mold.STAR:
			result = _turn([Vector2(0,-1),Vector2(0.91,-0.60),Vector2(1,0),
				Vector2(0.91,0.60),Vector2(0,1)],30,kind)
		Mold.TILE, Mold.BUTTON:
			result = _turn([Vector2(0,-1),Vector2(0.84,-1),Vector2(1,-0.78),
				Vector2(1,0.78),Vector2(0.84,1),Vector2(0,1)],16 if kind==Mold.TILE else 12,kind)
		_:
			var count := 24 if kind==Mold.BRICK else 28
			result = _turn([Vector2(0,-1),Vector2(0.84,-1),Vector2(0.965,-0.948),Vector2(1,-0.81),
				Vector2(1,0.81),Vector2(0.965,0.948),Vector2(0.84,1),Vector2(0,1)],count,kind)
	_molds[kind] = result
	return result

func _edge(angle:float, kind:Mold) -> Vector2:
	var x := cos(angle)
	var z := sin(angle)
	if kind==Mold.STAR:
		# 外轮廓保留可触摸的钝角。正 z 投影向下，第一瓣沿屏幕上方。
		var t := 0.5 + 0.5*cos(5.0 * (angle + PI*0.5))
		return Vector2(x,z) * (0.55 + 0.45*t*t)
	if kind==Mold.TRAY or kind==Mold.BRICK or kind==Mold.TILE:
		var n := 0.786 if kind==Mold.TRAY else 0.29
		var p := Vector2(signf(x)*pow(absf(x),n), signf(z)*pow(absf(z),n))
		if kind==Mold.TRAY:
			p *= 1.0 + 0.018*cos(angle*7.0) + 0.013*sin(angle*5.0)
		return p
	return Vector2(x,z)

func _turn(profile:Array, count:int, kind:Mold) -> ArrayMesh:
	# 从底到顶车出圆角剖面。沿两条切线叉乘法线，薄边与正面自然过渡。
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var triangles := PackedInt32Array()
	var edge := PackedVector2Array()
	for j in count:
		edge.append(_edge(TAU*j/count,kind))
	for i in profile.size():
		var ring:Vector2 = profile[i]
		var prev:Vector2 = profile[i-1] if i>0 else (profile[-2] if kind==Mold.HALO else ring)
		var next:Vector2 = profile[i+1] if i<profile.size()-1 else (profile[1] if kind==Mold.HALO else ring)
		var dir := (ring-prev).normalized() + (next-ring).normalized()
		for j in count:
			var a := edge[j]
			var b := edge[(j+1)%count]-edge[(j+count-1)%count]
			v.append(Vector3(a.x*ring.x,ring.y,a.y*ring.x))
			if is_zero_approx(ring.x):
				# 同一顶点由整圈三角形共用，统一端点法线，星星中心不会出现放射形接缝。
				n.append(Vector3.DOWN if i==0 else Vector3.UP)
			else:
				n.append(Vector3(dir.x*a.x,dir.y,dir.x*a.y).cross(Vector3(b.x,0,b.y)).normalized())
			if i>0:
				var j0 := (i-1)*count+j
				var j1 := (i-1)*count+(j+1)%count
				if prev.x>0.0:
					triangles.append_array(PackedInt32Array([j0,j1,j0+count]))
				if ring.x>0.0:
					triangles.append_array(PackedInt32Array([j1,j1+count,j0+count]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func reset() -> void:
	# 换页不积累隐藏场景，模具缓存只含十余种小型几何体。
	_animated.clear()
	rows.clear()
	if is_instance_valid(_base):
		_base.free()
	_base = null
	_glints = null
	_toy = -1
	_toy_time = 0.0
	groups = [{}]
	_transforms = [Transform3D.IDENTITY]
	motion = 0
	_pin = -1
	_spark = 0.0
	_last_time = 0
	_rest = false
	pose = Transform3D.IDENTITY
	_poses.clear()

func mount(parent:Node) -> void:
	_base = Node3D.new()
	parent.add_child(_base)
	for k in groups.size():
		_animated.append([])
	for kind in rows:
		var parts:Array = rows[kind]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = _mold(kind)
		batch.instance_count = parts.size()
		for i in parts.size():
			var piece:Array = parts[i]
			batch.set_instance_transform(i,piece[0])
			batch.set_instance_custom_data(i,piece[1])
			if piece[2]!=0:
				_animated[piece[2]].append([batch,i,piece[0]])
		var instance := MultiMeshInstance3D.new()
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.multimesh = batch
		instance.material_override = _shade if kind == Mold.SHADE else _clay
		instance.extra_cull_margin = 35.0
		_base.add_child(instance)

func _set_motion(i:int, offset:Transform3D) -> void:
	_transforms[i] = offset
	for link in _animated[i]:
		link[0].set_instance_transform(link[1],offset*link[2])

func react(slot:int) -> void:
	# 首次按下后手指可能移出目标再迅速改点另一个，避免上一块石台留在跳跃半途。
	if _pin>=0 and slot!=_pin:
		for i in range(1,_animated.size()):
			if groups[i].kind==Motion.PIN and int(groups[i].seed)==_pin:
				_set_motion(i,Transform3D.IDENTITY)
	_pin = slot
	_spark = 0.0
	_rest = false

func rest() -> void:
	# 离开地图时收起正在弹跳的玩具。下一次回来不会接着播放上一次的按压。
	_toy = -1
	if _glints!=null:
		_glints.visible = false
	move(0.0,false)

func play(slot:int) -> void:
	if _toy==slot and _toy_time<0.15:
		return
	_toy = slot
	_toy_time = 0.0
	_rest = false
	if _glints==null:
		var sparks := MultiMesh.new()
		sparks.transform_format = MultiMesh.TRANSFORM_3D
		sparks.use_custom_data = true
		sparks.mesh = _mold(Mold.STAR)
		sparks.instance_count = 5
		for i in 5:
			sparks.set_instance_custom_data(i,Color(1.0,0.83,0.22,1.0) if i%2==0 else Color(1.0,0.99,0.87,1.0))
		_glints = MultiMeshInstance3D.new()
		_glints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glints.material_override = _clay
		_glints.multimesh = sparks
		_base.add_child(_glints)
	_glints.visible = false

func _play_glints(u:float, animate:bool) -> void:
	# 关掉动画时保留同一组静止星光，只改变可见性，不改变展品位置。
	if not animate and _glints.visible:
		return
	_glints.visible = true
	const OFFSETS := [Vector2(-72,-10),Vector2(-52,-51),Vector2(51,-42),Vector2(72,-13),Vector2(59,19)]
	var spot := Vector2(557,205) if _toy==0 else Vector2(835,204)
	var scale := 1.0 if _toy==0 else 0.78
	var pulse := sin(PI*u)
	for i in OFFSETS.size():
		var drift:Vector2 = OFFSETS[i] * scale * (0.85 + 0.30*u)
		drift.y -= pulse*10
		var r := (10.4 if i%2==0 else 7.6) * (0.25+0.75*pulse) * scale
		var point := at(spot.x+drift.x,spot.y+drift.y) + VIEW*330
		var rot := FACE*roll(0.83*u+i*1.74)*tilt(PI/2.0)
		var xf := Transform3D(rot*Basis.from_scale(Vector3(r,r*0.24,r)),point)
		_glints.multimesh.set_instance_transform(i,xf)

func _gesture(kind:int,u:float,anchor:Vector3) -> Transform3D:
	var wave := sin(u*PI)
	var beat := sin(u*TAU) * wave
	var slide := Vector3.ZERO
	var rot := Basis.IDENTITY
	match kind:
		Gesture.HOP:
			# 玩具先蓄力，再弹起，落回原位时把拉伸收回。
			var bounce := sin(PI*clampf((u-0.14)/0.73,0.0,1.0))
			var squash := 1.0 + 0.036*bounce - 0.06*wave*cos(u*TAU)
			slide.y = 11.0*bounce - 3.4*wave
			rot = Basis(VIEW,0.086*beat)*Basis.from_scale(Vector3(1.0/squash,squash,1.0))
		Gesture.CRUISE:
			slide = Vector3(13*beat,5.6*wave,0)
			rot = yaw(0.20*beat)*Basis(VIEW,-0.07*beat)
		Gesture.CHIME:
			rot = Basis(VIEW,0.12*wave*sin(2.5*TAU*u))
		Gesture.TURN:
			slide.y = 5.7*wave
			rot = yaw(0.33*beat)
		Gesture.UNFOLD:
			slide.y = 3.5*wave
			rot = Basis(VIEW,-0.09*beat)*Basis.from_scale(Vector3(1.0+0.10*wave,1.0+0.055*wave,1.0))
		Gesture.TAKEOFF:
			slide = Vector3(7*wave,18*wave,0)
			rot = Basis(VIEW,0.09*beat)
	return Transform3D(rot,anchor+slide-rot*anchor)

func move(dt:float, animate:bool) -> bool:
	if _animated.is_empty():
		return false
	if _toy>=0:
		_toy_time += dt
		if _toy_time>=(0.92 if animate else 0.42):
			_toy = -1
			_glints.visible = false
			_rest = false
		elif animate or not _rest:
			_play_glints(_toy_time/0.92 if animate else 0.54,animate)
	if _rest and not animate:
		return false
	var idle := not animate
	if animate:
		_last_time += dt
		_spark += dt
	var t := _last_time
	for i in range(1,groups.size()):
		var group:Dictionary = groups[i]
		var anchor:Vector3 = group.pivot
		var seed:float = group.seed
		var tau:float = t*group.speed
		var swing := sin(tau + seed)
		var shift := Vector3.ZERO
		var rot := Basis.IDENTITY
		match group.kind:
			Motion.TOY:
				if animate and int(seed)==_toy:
					_set_motion(i,_gesture(int(group.speed),_toy_time/0.92,anchor))
				elif _transforms[i]!=Transform3D.IDENTITY:
					_set_motion(i,Transform3D.IDENTITY)
				continue
			Motion.PIN:
				if int(seed)!=_pin:
					continue
				var u := clampf(_spark/0.48,0,1)
				if u<1.0:
					# 按下时跟随徽章下沉约四个设计像素，抬起时轻弹，不挪动触摸区。
					shift.y = -5.0*sin(PI*u/0.26) if u<0.26 else 8.0*sin(PI*(u-0.26)/0.74)*(1.0-u*0.56)
					rot = roll(0.032 * sin(2.0*PI*u))
			Motion.SPROUT:
				if group.get("settled",false):
					continue
				var u := clampf((t-seed)/0.64,0.0,1.0)
				if idle or u>=1.0:
					group.settled = true
				else:
					var size := 0.055+0.945*smoothstep(0.0,0.58,u)+0.16*sin(PI*u)
					rot = Basis.from_scale(Vector3.ONE * size)
					shift.y = 4.6*sin(PI*u)
			Motion.BALLOON:
				shift = Vector3(3.2*cos(tau*0.69+seed),6.0*swing,0.0)
				rot = roll(0.045*cos(tau+seed))
			Motion.FIREFLY:
				shift = Vector3(8.0*cos(tau*0.75+seed),5.0*swing,3.5*cos(tau*1.1-seed))
			Motion.FLOAT:
				shift = Vector3.UP * (3.8*swing)
			Motion.TWIRL, Motion.CLOCK:
				var parent:Dictionary = groups[group.parent]
				# 钟表保持时针与分针的转速比，仅风车和螺旋桨获得额外的加速。
				if group.kind==Motion.TWIRL and _toy>=0 and parent.get("kind",-1)==Motion.TOY and int(parent.seed)==_toy:
					tau += signf(group.speed)*TAU*smoothstep(0.06,0.88,_toy_time)
				rot = Basis(VIEW,tau+seed)
			Motion.ROCK:
				rot = Basis(VIEW,0.115*swing)
			Motion.SAIL:
				shift = Vector3(8.5*swing,1.2*cos(tau*2+seed),0)
				rot = roll(0.064*sin(tau*1.5+seed))
		var offset := Transform3D(rot,anchor+shift-rot*anchor) if animate else Transform3D.IDENTITY
		# 螺旋桨等有自身转轴的部件，同时继承主展品的摇晃与升降。
		_set_motion(i,_transforms[group.parent] * offset)
	if _spark>=0.48 or idle:
		_pin = -1
	_rest = idle
	return true
