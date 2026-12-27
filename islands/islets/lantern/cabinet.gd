extends RefCounted
## 灯壳固定在桌上，小转台独立转动。各色灯复用同一副玻璃、铜扣、粒子池与接触投影。
const Lens := preload("res://islets/lantern/lens.gd")
const Forms := preload("res://islets/lantern/forms.gd")
const Craft := preload("res://islets/lantern/craft.gd")
const Pendant := preload("res://islets/lantern/pendant.gd")
const DOME := preload("res://islets/lantern/dome.gdshader")
const BRONZE := 0xc36f34
const GILT := 0xffc25b
const PALE := 0xffe49b
const BEADS := [0xff6977,0xffcb4c,0x46dbc7]
const SPARKS := 21
var _body:MeshInstance3D
var _wall:MeshInstance3D
var _inner:MeshInstance3D
var _pool:MeshInstance3D
var _twinkles:MultiMeshInstance3D
var _enamel := ShaderMaterial.new()
var _outer := ShaderMaterial.new()
var _back := ShaderMaterial.new()
var _inks:Array[ShaderMaterial] = []
var _lights := PackedVector4Array()
var _awake := Vector3(-1,-1,-1)

func _instance(parent:Node,shape:Mesh,paint:ShaderMaterial) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = paint
	node.mesh = shape
	parent.add_child(node)
	return node

func _glass(inward:bool) -> ArrayMesh:
	var blown := Forms.new()
	blown.lathe(Lens.profile(inward),72,Color.WHITE,inward)
	return blown.mesh()

func _table_shadow(parent:Node) -> void:
	var shape := PlaneMesh.new()
	shape.size = Vector2(534,486)
	var paint := ShaderMaterial.new()
	paint.shader = DOME
	paint.set_shader_parameter("base_shadow",true)
	paint.render_priority = -6
	_pool = _instance(parent,shape,paint)
	_pool.position = Vector3(6,-44.4,-3)

func install(parent:Node,stage:Craft,index:int) -> void:
	if _body==null:
		_table_shadow(parent)
		_enamel.shader = Craft.ENAMEL
		_enamel.set_shader_parameter("carved",true)
		_body = _instance(parent,null,_enamel)
		_outer.shader = DOME
		_outer.render_priority = 4
		_back.shader = DOME
		_back.render_priority = -4
		_back.set_shader_parameter("inner",true)
		_wall = _instance(parent,_glass(false),_outer)
		_inner = _instance(parent,_glass(true),_back)
		_inks = [_enamel,stage._clay,_outer,_back]
		_lights.resize(3)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = Forms.new().sparkle()
		batch.instance_count = SPARKS
		for i in SPARKS:
			var color:int = [0xffd739,0xffec93,0xff9a66,0xfff2b7,0x9ffae0][i%5]
			batch.set_instance_custom_data(i,Forms.dye(color,9))
		_twinkles = MultiMeshInstance3D.new()
		_twinkles.multimesh = batch
		_twinkles.visible = false
		_twinkles.material_override = stage._clay
		_twinkles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(_twinkles)
	_awake = Vector3(-1,-1,-1)
	_lights.fill(Vector4(-1,-1,-1,-1))
	# 只替换这一盏的珐琅色和底景，不缓存前面十一盏的灯体。
	_body.mesh = _carve(stage.pigments,index)
	var sky := Forms.dye(stage.pigments[3])
	for glass in [_outer,_back]:
		glass.set_shader_parameter("mist",Vector3(sky.r,sky.g,sky.b))

func _carve(pigments:Array,index:int) -> ArrayMesh:
	var build := Forms.new()
	var velvet:int = pigments[0]
	var land:int = pigments[1]
	var glaze:int = pigments[2]
	var wood:int = pigments[4]
	var rim := Forms.dye(GILT,2)
	# 车出的胡桃木底、凹腰烤漆和外凸的铜边。相邻高度的剖线共享同一圈法线。
	build.lathe([Vector2(0,-44),Vector2(209,-44),Vector2(215,-43),Vector2(220,-40.5),
		Vector2(231,-39.8),Vector2(235,-37),Vector2(236,-33),Vector2(233,-29),
		Vector2(226,-27),Vector2(226,-9),Vector2(233,-7),Vector2(235,-4),
		Vector2(235,0),Vector2(232,3.1),Vector2(228,4.5),Vector2(0,4.5)],76,Forms.dye(wood,4))
	build.lathe([Vector2(231,-39),Vector2(235,-37.8),Vector2(236.6,-36.6),
		Vector2(236.6,-34.5),Vector2(235.4,-33.3)],76,Forms.dye(BRONZE,2))
	build.lathe([Vector2(225,-28.2),Vector2(229.5,-27.5),Vector2(231,-25.7),
		Vector2(231,-24),Vector2(229,-22.5)],76,rim)
	build.lathe([Vector2(226,-25),Vector2(229,-23.4),Vector2(229,-11),
		Vector2(226,-9)],76,Forms.dye(velvet,1))
	build.lathe([Vector2(227,-12.8),Vector2(231.5,-11.3),Vector2(232.4,-8.7),
		Vector2(231.3,-7.6)],76,rim)
	build.lathe([Vector2(232,1.8),Vector2(235.7,2.4),Vector2(234.7,4.8),
		Vector2(228,7),Vector2(214,8.1),Vector2(210,7.5),
		Vector2(208,6.5),Vector2(204,5.35)],76,Forms.dye(glaze,1))
	build.lathe([Vector2(214,7.7),Vector2(214.5,9.4),Vector2(212.7,10.7),
		Vector2(209.6,10.7),Vector2(207.9,9),Vector2(207.9,6)],76,rim)
	# 地表有沿半径排布的采光点，让三盏局部光源能在细小地形下留下光池。
	var ground := [Vector2(209,4.65),Vector2(208,5.66),Vector2(198,5.86),Vector2(171,5.95),
		Vector2(142,6),Vector2(116,6),Vector2(87,6),Vector2(55,6),Vector2(24,6),Vector2(0,6)]
	var row := []
	for i in ground.size():
		row.append(Forms.dye(Craft.mix_color(land,glaze,0.31*pow(1.0-i/9.0,2.1))))
	build.lathe(ground,48,Color.WHITE,false,row)
	_inlay(build,glaze)
	_crown(build,velvet,glaze)
	Pendant.new().hang(build,index,velvet)
	return build.mesh()

func _inlay(build:Forms,glaze:int) -> void:
	# 雕花由小菱片和包金槽镶成，避开正面的三颗独立宝石。
	for i in range(2,27):
		var a := TAU*i/28.0
		var face := Basis(Vector3.UP,a)
		build.frame = Transform3D(face,face.z*229.4+Vector3.DOWN*17.7)
		var center := build.put(Vector3(0,0,1.7),Vector3.BACK,Forms.dye(PALE,2))
		for p in [Vector3(-15.7,0,0),Vector3(0,4.55,0),Vector3(15.7,0,0),Vector3(0,-4.55,0)]:
			build.put(p,Vector3.BACK,Forms.dye(GILT if i%2==0 else glaze,2))
		for j in 4:
			build.tri(center,center+1+j,center+1+(j+1)%4)
	for i in 3:
		var a := 0.203*(i-1)
		var face := Basis(Vector3.UP,a)
		var normal := face*Basis(Vector3.RIGHT,1.319)
		build.frame = Transform3D(normal,face.z*231.4+Vector3.DOWN*17.9)
		build.lathe([Vector2(0,-4),Vector2(11.2,-4),Vector2(13.1,-2.5),
			Vector2(13.4,0.4),Vector2(11.6,2.9),Vector2(7.7,3.4),Vector2(0,3.4)],22,Forms.dye(GILT,2))
		build.lathe([Vector2(0,2.9),Vector2(9.6,2.9),Vector2(9.1,5.3),
			Vector2(7.8,7.6),Vector2(4.9,9.6),Vector2(0,10.1)],16,Forms.dye(BEADS[i],7,i))
	build.frame = Transform3D.IDENTITY

func _crown(build:Forms,velvet:int,glaze:int) -> void:
	var gold := Forms.dye(GILT,2)
	build.lathe([Vector2(0,311.4),Vector2(35,311.4),Vector2(40,313.1),
		Vector2(40,316.8),Vector2(36,318.5),Vector2(0,318.5)],48,gold)
	build.lathe([Vector2(34,317),Vector2(31.5,320.3),Vector2(27.8,322.1),
		Vector2(24,326.4),Vector2(0,326.4)],42,Forms.dye(velvet,1))
	build.lathe([Vector2(26,324.6),Vector2(26.4,327),Vector2(23.5,329.2),
		Vector2(10,330.9),Vector2(7.8,335.8),Vector2(0,335.8)],40,gold)
	build.frame = Transform3D(Basis.IDENTITY,Vector3(0,348.7,0))
	build.arc(0.0,TAU,16.85,3.85,32,8,gold)
	build.lathe([Vector2(0,-9),Vector2(4,-6.1),Vector2(7,0),Vector2(4,6.1),
		Vector2(0,9)],10,Forms.dye(glaze,9))
	# 玻璃肩膀内的三枚小吊坠。每条吊线从玻璃内壁落下，最低处高于旋转玩具。
	for i in 3:
		var x := 117.0*(i-1)
		var top := 311.7 if i==1 else 297.7
		var end := 286.0 if i==1 else 253.0
		build.frame = Transform3D(Basis.IDENTITY,Vector3(x,end,7))
		build.lathe([Vector2(0.91,0),Vector2(0.91,top-end)],6,gold)
		if i!=1:
			build.lathe([Vector2(0,-11.8),Vector2(7.4,0),Vector2(0,11.8)],8,Forms.dye(BEADS[i],7,i))
			build.lathe([Vector2(0,7),Vector2(4.3,7.5),Vector2(2.7,11),Vector2(0,12.8)],8,gold)
		build.lathe([Vector2(0,14.6),Vector2(2.6,17.3),Vector2(0,20.2)],8,gold)
	build.frame = Transform3D.IDENTITY

func span(big:bool) -> float:
	return 1.83 if big else 1.52

func illuminate(stage:Craft,mask:int,pulse:Vector3,times:Vector3,whole:float,big:bool,motion:bool) -> void:
	var awake := Vector3(mask&1,(mask>>1)&1,(mask>>2)&1)
	if _awake!=awake:
		_awake = awake
		for ink in [_enamel,stage._clay]:
			ink.set_shader_parameter("awake",awake)
	for ink in [_enamel,stage._clay]:
		ink.set_shader_parameter("pulse",pulse)
	var wave := sin(PI*whole) if whole>0.0 else 0.0
	_outer.set_shader_parameter("greeting",wave*(1.0 if big else 0.53))
	for i in 3:
		var p := stage.source(i)
		var energy := 0.96*awake[i]+pulse[i]*0.65+wave*0.23
		var bulb := Vector4(p.x,p.y,p.z,energy)
		if _lights[i]!=bulb:
			_lights[i] = bulb
			for ink in _inks:
				ink.set_shader_parameter([&"first",&"second",&"third"][i],bulb)
	if stage.rows.has(Craft.Extra.LIGHT):
		stage._ray.set_shader_parameter("power",clampf(awake.z+pulse.z,0,1))
	_sparks(stage,pulse,times,whole,big,motion)

func _sparks(stage:Craft,pulse:Vector3,times:Vector3,whole:float,big:bool,motion:bool) -> void:
	var total := 0
	var batch := _twinkles.multimesh
	if whole>=0.0:
		var count := (SPARKS if big else 13) if motion else 8
		for j in count:
			var u := clampf((whole-0.027*(j%6))/0.85,0.0,1.0)
			if u<=0.0 or u>=1.0:
				continue
			batch.set_instance_transform(total,fountain(j,u))
			total += 1
	else:
		for i in 3:
			if pulse[i]<=0.0:
				continue
			var anchor := stage.source(i)
			for j in (5 if motion else 3):
				var u := clampf((times[i]-0.038*j)/0.82,0.0,1.0) if motion else 0.44
				if u<=0.0 or u>=1.0:
					continue
				batch.set_instance_transform(total,sparkle(anchor,j,u,motion))
				total += 1
	batch.visible_instance_count = total
	_twinkles.visible = total>0

static func fountain(j:int,u:float) -> Transform3D:
	var a := j*2.399963+u*1.09
	var rise := 4.0*u*(1.0-u)
	var r := 89.0+float(j%4)*18.0+u*14.0
	var p := Vector3(sin(a)*r,42+j*1.5+rise*(107+j%5*14),cos(a)*r)
	return _spark(p,j,u,(5.2+j%4)*sin(PI*u))

static func sparkle(anchor:Vector3,j:int,u:float,motion:bool) -> Transform3D:
	anchor.y = minf(anchor.y,167.0)
	var a := (j-2.0)*0.748 if motion else (j-1.0)*1.14
	var spread := (0.43+0.57*u)*sin(a)
	var p := anchor+Lens.EYE*Vector3(58*spread,(24+42*cos(a))*4.0*u*(1.0-u),27+18*u)
	# 近壁轻轻收束轨迹，旋转到两侧时星光仍留在罩内。
	var leash := 184.0-0.34*maxf(0.0,p.y-210.0)
	var k := maxf(1.0,Vector2(p.x,p.z).length()/leash)
	p.x /= k
	p.z /= k
	return _spark(p,j,u,(5.4+1.1*(j%3))*sin(PI*u))

static func _spark(p:Vector3,i:int,u:float,radius:float) -> Transform3D:
	var r := maxf(0.04,radius)
	var axes := Lens.EYE*Craft.roll(i*1.47+u*1.84)*Craft.tilt(PI/2.0)
	return Transform3D(axes*Basis.from_scale(Vector3(r,r*0.27,r)),p)
