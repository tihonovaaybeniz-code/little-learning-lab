extends "res://islets/folio/motifs.gd"
## 把三件小玩具按相同模具合批。关节随本页机关折叠，不启动岛上原有的待机循环。
const Folds := preload("res://islets/folio/folds.gd")
const STARS := 8
var ground := ""
var world_id := ""
var displayed := -1
var items := []
var _cast:Array = []
var _collecting := false
var _body := 0
var _seats := []
var _flare:MultiMeshInstance3D
var _last_arm := -1.0
var _last_cheer := -2.0

func prepare(subject:String,index:int) -> void:
	world_id = ATLAS[subject].keys()[index]
	var theme:Array = ATLAS[subject][world_id]
	_cast = PIECES[subject][world_id]
	ground = theme[0]
	accent = theme[1]
	second = theme[2]
	night = ground=="dusk"
	snow = ground=="ice"
	shore = ground in ["ocean","sand"]

func _mold(kind:Mold) -> Mesh:
	if _molds.has(kind):
		return _molds[kind]
	# 边饰的最大直径只有 78 像素，给球体和小圆片保留轮廓所需的细分。
	var part:Mesh
	match kind:
		Mold.SEED,Mold.BERRY,Mold.PLUM:
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = [7,10,16][kind]
			s.rings = [2,4,7][kind]
			part = s
		Mold.TRAY:
			part = _arc_band()
		Mold.BUTTON:
			part = _turn([Vector2(0,-1),Vector2(0.866,-1),Vector2(1,-0.77),
				Vector2(1,0.77),Vector2(0.866,1),Vector2(0,1)],16,kind)
		_:
			return super._mold(kind)
	_molds[kind] = part
	return part

func _arc_band() -> ArrayMesh:
	# 彩虹是六条连续的半圆软陶管。轮廓只车一次，两端藏进云朵，不用六十颗椭球叠出弧度。
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	const STEPS := 18
	const CROSS := 7
	for i in STEPS+1:
		var u := PI*i/STEPS
		var direction := v(cos(u),sin(u))
		for j in CROSS:
			var t := TAU*j/CROSS
			var normal := direction*cos(t)+Vector3.BACK*sin(t)
			points.append(direction*0.923+normal*0.077)
			normals.append(normal)
			if i==0:
				continue
			var a := (i-1)*CROSS+j
			var b := (i-1)*CROSS+(j+1)%CROSS
			index.append_array(PackedInt32Array([a,b,b+CROSS,a,b+CROSS,a+CROSS]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var form := ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return form

func rainbow() -> void:
	var bands := [ROSE,APRICOT,LEMON,LEAF,SKY,LILAC]
	for i in bands.size():
		var r := 75.0*pow(0.862,i)
		_put(Mold.TRAY,v(0,33),v(r,r,68),bands[i])
	for s in [-1,1]:
		cloud(v(s*53,27,6),0.79)
		heart(v(s*51,26,21),8.6,ROSE)
	star(v(0,111),12.0,GOLD,Basis.IDENTITY)

func moving(kind:Motion,pivot:=Vector3.ZERO,seed:=0.0,speed:=1.0) -> void:
	if kind==Motion.TOY:
		# 去掉地图展台的朝向、位置及缩放。等模型装好后从底边中点重新找支点。
		pose = Transform3D.IDENTITY
	super.moving(kind,pivot,seed,speed)
	if kind==Motion.TOY:
		_body = motion

func _put(kind:Mold,p:Vector3,r:Vector3,c:int,axes:=Basis.IDENTITY,gloss:=0.4) -> void:
	if not _collecting:
		super._put(kind,p,r,c,axes,gloss)
		return
	if motion==0 or kind==Mold.SHADE:
		return
	match kind:
		Mold.MELON:kind = Mold.PLUM
		Mold.DISK:kind = Mold.BUTTON
		Mold.BRICK:kind = Mold.TILE
	super._put(kind,p,r,c,axes,gloss)

func load_page(parent:Node3D,page:int) -> void:
	if page==displayed:
		return
	reset()
	_flare = null
	_last_arm = -1.0
	_last_cheer = -2.0
	displayed = page
	_seats.clear()
	items.clear()
	for i in 3:
		var item:String = _cast[SEATS[page][i]]
		items.append(item)
		_collecting = true
		carve(item)
		_collecting = false
		var seat := _fit(i)
		seat.action = _dance(item)
		moving(Motion.FIXED)
		seat.shadow = motion
		var size:Vector2 = Folds.LIMITS[i]
		_put(Mold.SHADE,v(2,-3.5),v(size.x*0.61,1,10.4 if i!=2 else 8.7),0x8b4c3b,tilt(PI/2.0),0.34)
		_put(Mold.SHADE,v(3,size.y*0.33),v(size.x*0.55,1,size.y*0.53),0x7c454a,tilt(PI/2.0),0.14)
		fixed()
		_seats.append(seat)
	mount(parent)

func _fit(slot:int) -> Dictionary:
	# 先按展品实际倾角变换每个零件的包围盒，再按整件宽高等比收口。脸、旗尖和风车都算在内。
	var view := tilt(0.115)*yaw([0.125,-0.125,0.035][slot])
	var frame := Transform3D(view,Vector3.ZERO)
	var low := Vector3.ONE*1.0e5
	var high := -low
	for kind in rows:
		var shell := _mold(kind).get_aabb()
		for piece in rows[kind]:
			if piece[2]<_body:
				continue
			var limit:AABB = frame*piece[0]*shell
			for j in 3:
				low[j] = minf(low[j],limit.position[j])
				high[j] = maxf(high[j],limit.end[j])
	var measured := high-low
	var room:Vector2 = Folds.LIMITS[slot]
	var k := minf(room.x/maxf(1,measured.x),room.y/maxf(1,measured.y))
	var center := v(-(low.x+high.x)*0.5,-low.y,-low.z)
	var fit := Transform3D(view.scaled(Vector3.ONE*k),center*k)
	return {"group":_body,"end":groups.size(),"fit":fit,"depth":measured.z*k,"shadow":0}

func _dance(item:String) -> Gesture:
	match item:
		"gate","post_pair","bread_shelf","stands","petal_tower","twins","spintop":return Gesture.CHIME
		"two_boats","sleigh","horse":return Gesture.CRUISE
		"compass","stellar","key":return Gesture.TURN
		"bud","clap","patch","envelope","window":return Gesture.UNFOLD
		"cloudlet","notes","flag":return Gesture.TAKEOFF
	return _action(item)

func show_at(blossom:float,cheer:float,still:bool) -> void:
	if blossom==_last_arm and _last_cheer==cheer:
		return
	_last_arm = blossom
	_last_cheer = cheer
	_base.visible = blossom>0.0
	if not _base.visible:
		return
	var spread := Folds.progression(blossom)
	for i in 3:
		var seat:Dictionary = _seats[i]
		var hub:Vector3 = Folds.PINS[i]
		var raised := spread[i]
		var cue := -1.0 if still else cheer
		_set_motion(seat.group,_pose(i,raised,cue))
		for j in range(seat.group+1,seat.end):
			_set_motion(j,_transforms[groups[j].parent]*_joint(j,cue))
		var shadow_size := clampf(raised,0.01,1.0)
		var flat := Basis.from_scale(v(shadow_size,shadow_size,1.0))
		_set_motion(seat.shadow,Transform3D(flat,hub-v(0,0,1.8)))
	_sparkles(cheer)

func _pose(slot:int,raised:float,cheer:float) -> Transform3D:
	var hub:Vector3 = Folds.PINS[slot]
	var seat:Dictionary = _seats[slot]
	var open := clampf(raised,0.0,1.0)
	var close := 1.0-open
	var hop := 0.0
	var lean := 0.0
	var twist := 0.0
	var drift := 0.0
	var angle := (1.0-raised)*1.248
	var scale := v(0.52+0.48*open,0.146+0.854*open,0.058+0.942*open)
	if cheer>0.0:
		var u := clampf((cheer-0.048*slot)/0.856,0.0,1.0)
		var wave := sin(PI*u)
		var swing := sin(TAU*u)*wave
		var lift := (3.1 if slot==2 else 7.2)*wave
		match seat.action:
			Gesture.CRUISE:
				drift = swing*4.2
				lean = -swing*0.059
				hop = lift*0.47
			Gesture.CHIME:
				lean = 0.072*wave*sin(2.5*TAU*u)
				hop = lift*0.24
			Gesture.TURN:
				twist = 0.29*swing
				hop = lift*0.48
			Gesture.UNFOLD:
				scale *= v(1.0+0.053*wave,1.0+0.041*wave,1.0)
				lean = -0.062*swing
				hop = lift*0.44
			Gesture.TAKEOFF:
				hop = lift*1.41
				lean = 0.066*swing
			_:
				hop = lift*(0.76-0.39*cos(TAU*u))
				lean = 0.043*swing
	var hinge := roll(lean)*tilt(angle)*yaw(twist)*Basis.from_scale(scale)
	var height:float = 0.36+seat.depth*0.64*scale.z*sin(angle)+hop
	var pos := hub+v(drift,height,6.5-54.0*pow(close,5.0))
	return Transform3D(hinge,pos)*seat.fit

func _joint(index:int,cheer:float) -> Transform3D:
	# 保留原模型的局部轴心。车轮、风叶和齿轮庆祝时转一圈，钟面和时针始终保留原来的读数。
	if cheer<=0.0 or cheer>=1.0:
		return Transform3D.IDENTITY
	var g:Dictionary = groups[index]
	var pivot:Vector3 = g.pivot
	var u := smoothstep(0.035,0.935,cheer)
	var wave := sin(PI*u)
	var spin := 0.0
	match g.kind:
		Motion.TWIRL:
			spin = signf(g.speed)*TAU*u
		Motion.ROCK:
			spin = 0.081*sin(TAU*u+g.seed)*wave
		Motion.FLOAT,Motion.FIREFLY:
			return Transform3D(Basis.IDENTITY,v(1.26*sin(TAU*u+g.seed),3.65,0)*wave)
		_:
			return Transform3D.IDENTITY
	var axes := roll(spin)
	return Transform3D(axes,pivot-axes*pivot)

func _sparkles(cheer:float) -> void:
	if cheer<=0.0 or cheer>=1.0:
		if _flare!=null:
			_flare.visible = false
		return
	if _flare==null:
		var stars := MultiMesh.new()
		stars.transform_format = MultiMesh.TRANSFORM_3D
		stars.use_custom_data = true
		stars.mesh = _mold(Mold.STAR)
		stars.instance_count = STARS
		for i in STARS:
			stars.set_instance_custom_data(i,Color("#ffce41") if i%3 else Color("#fff2a4"))
		_flare = MultiMeshInstance3D.new()
		_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flare.material_override = _clay
		_flare.multimesh = stars
		_base.add_child(_flare)
	_flare.visible = true
	for i in STARS:
		_flare.multimesh.set_instance_transform(i,_spark_pose(i,cheer))

static func _spark_pose(i:int,t:float) -> Transform3D:
	var j := i%4
	var u := clampf((t-0.048*j)/0.84,0.0,1.0)
	var side := 1.0 if j%2 else -1.0
	var fly := sin(PI*u)
	var corner := Vector3(side*(23.0+14.0*u),54+22*(j/2)+fly*(18+j*1.45),102.0)
	var r := maxf(0.02,fly*(6.2+j*0.88))
	var axes := roll(side*u*1.72+j*0.71)*tilt(PI*0.5)*Basis.from_scale(Vector3(r,r*0.27,r))
	return Transform3D(axes,Folds.PINS[i/4]+corner)
