extends Node3D
## 小芽和果园邮差。脚底为 0，帽尖约为 1。以关节分组的圆润零件可独立转动。
## 同一关节只提交一批实例。两个 Godot 项目各自保留该文件，可独立打开。

# 小芽穿随旅程解锁的帽子和短斗篷。搭档有自己的耳形、绒毛、口袋与果实帽。
const COATS := {
	"sprout": ["169b84", "77d7b2", "ffac39"],
	"sproutLove": ["dc4b49", "ff9675", "ffd253"],
	"grace": ["397fd5", "7edbea", "f7e199"],
	"petalStep": ["49a763", "99db85", "ffaeaf"],
	"starTrace": ["6055b2", "a099ef", "fbc669"],
	"miracle": ["f08a26", "ffcb64", "2b9a92"]
}
const FRIENDS := {
	"heart": ["da8247", "239c80", 0], "grace": ["7eaeec", "4c67b0", 3],
	"claire": ["edc787", "ef7055", 2], "pretty": ["eb89a4", "9b5d9f", 1],
	"eclipse": ["7979b9", "e98c55", 2], "diana": ["eda752", "43878c", 0],
	"scrub": ["5eb8c6", "407f9d", 4], "charm": ["e88b6b", "a54164", 0],
	"flitter": ["f3b860", "ac6caa", 3], "silky": ["c58bc9", "5869ad", 1],
	"snow": ["b6dce7", "419fac", 1], "dew": ["6bd5c5", "4770b7", 3],
	"dream": ["a5a4d9", "476993", 4], "rella": ["e49e9c", "b94c62", 0],
	"glossy": ["d29959", "447ebd", 3], "cupid": ["ef969a", "a96182", 1],
	"kitty": ["ecaa59", "d65d38", 2], "knight": ["879fbf", "4a577a", 0],
	"rock": ["9b83be", "d95743", 2], "frog": ["81c765", "3e9690", 4],
	"henry": ["b98268", "536994", 0], "happy": ["f5b549", "41a79b", 4],
	"giggle": ["f88162", "7585bb", 2], "cotton": ["f2dcbf", "7bbbc6", 0],
	"hoppy": ["eeb992", "eb8859", 1], "flower": ["e9a084", "8ea854", 3],
	"puff": ["aacde2", "649db7", 4]
}

var joints: Dictionary = {}
var _parts: Dictionary = {}
var _unit: SphereMesh
var _material: StandardMaterial3D
var _hero := false
var _id := ""
var _lid := 0.0
var _jaw := 0.0
var _smile := 0.5
var _leaf_left := 0.0
var _leaf_right := 0.0

func _joint(key: String, parent: Node3D, center: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = key
	node.position = center
	parent.add_child(node)
	joints[key] = node
	return node

func _oval(part: Node3D, tint: String, x: float, y: float, z: float,
		rx: float, ry: float, rz: float, tilt := 0.0) -> void:
	var axes := Basis(Vector3.BACK, tilt).scaled_local(Vector3(rx, ry, rz))
	if not _parts.has(part):
		_parts[part] = []
	_parts[part].append([Transform3D(axes, Vector3(x, y, z)), Color(tint)])

func _assemble() -> void:
	for pivot: Node3D in _parts:
		var rows: Array = _parts[pivot]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _unit
		batch.instance_count = rows.size()
		for i in rows.size():
			batch.set_instance_transform(i, rows[i][0])
			batch.set_instance_color(i, rows[i][1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(instance)
	_parts.clear()

func make(look: String, hero: bool) -> void:
	if _id == look and _hero == hero:
		return
	for node in get_children():
		node.free()
	joints.clear()
	_id = look
	_hero = hero
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.62
	_material.metallic_specular = 0.23
	_unit = SphereMesh.new()
	_unit.radius = 1.0
	_unit.height = 2.0
	_unit.radial_segments = 20
	_unit.rings = 12
	_unit.material = _material
	var animal: Array = FRIENDS.get(look, FRIENDS.heart)
	var coat: Array = COATS.get(look, COATS.sprout)
	var fur: String = "f4b566" if hero else animal[0]
	var cloth: String = coat[0] if hero else animal[1]
	var trim: String = coat[1] if hero else "ffe1a2"
	var pin: String = coat[2] if hero else "ffb936"
	var ear: int = 2 if hero else animal[2]
	var hip := .243 if hero else .175
	var spine := _joint("Spine", self, Vector3(0, hip, 0))
	var neck := _joint("Neck", spine, Vector3(0, (.473 if hero else .381)-hip, 0))
	var head := _joint("Head", neck, Vector3(0, .199 if hero else .238, 0))
	var hem := _joint("MiracleSkirtSocket", spine, Vector3.ZERO)
	var belly := .166 if hero else .225
	_oval(spine, cloth, 0,.108,0, belly,.181,belly*.84)
	_oval(hem, trim, 0,.052,0, belly*1.05,.110,belly*.90)
	_oval(spine, cloth, 0,.219,0, belly*1.09,.065,belly*.96)
	_oval(spine, trim, 0,.241,0, belly*1.07,.041,belly*.99)
	_oval(spine, pin, 0,.207,belly*.958, .032,.032,.016)
	_oval(spine, "fff3c1", -.008,.217,belly*.958+.013, .009,.010,.005)
	# 跨过胸口的背带和带铜扣的小邮包。
	_oval(spine, "954932", -.008,.085,belly*.89, .018,.162,.013,-.84)
	_oval(spine, "bd6135", -.083,.024,belly*.86, .085,.061,.033,-.18)
	_oval(spine, "ea9341", -.082,.047,belly*.927, .087,.039,.030,-.18)
	_oval(spine, "ffe16c", -.083,.022,belly*.927+.027, .014,.014,.010)
	for s: int in [-1, 1]:
		var side := "Left" if s > 0 else "Right"
		var leg := _joint(side+"UpLeg", self, Vector3(s*(.070 if hero else .098), hip, 0))
		var half := (hip-.048)/2.0
		_oval(leg, fur, 0,-half*.52,0, .047,half*.94,.049)
		var calf := _joint(side+"Leg", leg, Vector3(0,-half,0))
		_oval(calf, "ffdb9b", 0,-half*.43,0, .047,half*.94,.048)
		var foot := _joint(side+"Foot", calf, Vector3(0,-half,0))
		_oval(foot, "733b2d", 0,-.019,.022, .066,.029,.091)
		_oval(foot, cloth, 0,.003,.021, .068,.044,.091)
		_oval(foot, trim, 0,.021,.069, .053,.022,.033)
		var arm := _joint(side+"Arm", spine, Vector3(s*belly*.90,.174,.008))
		var reach := .092 if hero else .073
		_oval(arm, cloth, s*.017,-reach*.43,0, .064,reach*.87,.065)
		var fore := _joint(side+"ForeArm", arm, Vector3(s*.032,-reach,0))
		_oval(fore, trim, 0,-reach*.29,0, .052,reach*.8,.055)
		var hand := _joint(side+"Hand", fore, Vector3(0,-reach,.01))
		_oval(hand, "ffe5ae", 0,0,0, .055,.058,.051)
		_oval(hand, "ffda93", -s*.033,.015,.027, .024,.031,.023)
	head.scale = Vector3.ONE*(.795 if hero else 1.0)
	_face(head, fur, cloth, trim, ear)
	_cap(head, cloth, pin)
	_assemble()
	_lid = 0.0
	_jaw = 0.0
	_smile = .5
	_leaf_left = 0.0
	_leaf_right = 0.0

func _face(head: Node3D, fur: String, cloth: String, trim: String, kind: int) -> void:
	_oval(head, fur, 0,0,0, .326,.278,.267)
	_oval(head, "ffe1a8", 0,-.063,.090, .284,.210,.198)
	for s: int in [-1, 1]:
		match kind:
			0: # 软圆耳
				_oval(head, fur, s*.256,.159,-.027, .105,.115,.089)
				_oval(head, "af5f45", s*.258,.163,.014, .066,.074,.059)
			1: # 垂到脸侧的长耳
				_oval(head, fur, s*.307,.019,-.004, .088,.232,.087,s*.23)
				_oval(head, "f3a890", s*.322,.020,.047, .052,.166,.046,s*.23)
			2: # 尖耳和耳尖绒毛
				_oval(head, fur, s*.219,.196,-.014, .087,.149,.081,-s*.52)
				_oval(head, "f79072", s*.223,.212,.030, .051,.086,.046,-s*.52)
			3: # 两对蝶翼
				_oval(head, cloth, s*.272,.134,-.083, .098,.181,.076,-s*.84)
				_oval(head, trim, s*.310,-.004,-.063, .067,.104,.046,s*.68)
				_oval(head, trim, s*.317,.174,-.025, .036,.047,.018,-s*.84)
			4: # 水滴形头冠
				_oval(head, fur, s*.185,.209,-.034, .106,.101,.104)
				_oval(head, trim, s*.185,.232,.033, .059,.050,.042)
		_oval(head, "ff946f", s*.189,-.083,.237, .044,.022,.014,s*.13)
		_oval(head, "ffe0ae", s*.202,-.079,.249, .008,.006,.006)
		var eye := _joint("EyeL" if s==1 else "EyeR", head, Vector3(s*.112,.002,.264))
		_oval(eye, "341e32", 0,0,0, .044,.060,.028)
		_oval(eye, "8f472c", 0,-.023,.017, .032,.028,.013)
		_oval(eye, "412039", 0,.010,.016, .034,.038,.014)
		_oval(eye, "fff9ea", -.012,.020,.029, .014,.016,.007)
		_oval(eye, "fff1c9", .012,-.022,.030, .007,.008,.005)
		_oval(head, "994c35", s*.113,.088,.238, .034,.009,.010,-s*.12)
	_oval(head, "642b2b", 0,-.046,.286, .029,.017,.016)
	_oval(head, "ffdec1", -.008,-.042,.301, .008,.005,.004)
	var mouth := _joint("Mouth", head, Vector3(0,-.104,.284))
	_oval(mouth, "682431", 0,0,0, .042,.031,.010)
	_oval(mouth, "f97672", 0,-.014,.009, .030,.015,.005)

func _cap(head: Node3D, cloth: String, pin: String) -> void:
	var cap := _joint("MiracleHairSocket", head, Vector3(-.022,.215,0))
	_oval(cap, cloth, 0,0,0, .221,.064,.213,-.08)
	_oval(cap, cloth, 0,.034,-.005, .180,.080,.183,-.08)
	_oval(cap, pin, .023,.007,.204, .033,.036,.014)
	_oval(cap, "ffe9b2", .015,.018,.215, .009,.010,.005)
	var leaves := _joint("Bud", cap, Vector3(0,.105,0))
	_oval(leaves, "58a135", .056,.031,0, .038,.088,.021,-1.04)
	_oval(leaves, "a8d443", -.038,.021,.004, .029,.064,.022,.92)
	if _hero and _id != "sprout":
		# 高阶旅行装在帽侧增加不同小物。仅在穿戴时生成。
		match _id:
			"sproutLove", "petalStep":
				for i in 5:
					var a := i*TAU/5.0
					_oval(cap, "ffad99" if _id=="sproutLove" else "fff6da",
							-.14+.041*cos(a),.023+.041*sin(a),.167, .031,.031,.014)
				_oval(cap, pin, -.14,.023,.182, .023,.023,.013)
			"grace":
				for i in 3:
					_oval(cap, "b7f4ed", -.148+.028*i,.017+.026*i,.17,
							.022,.053,.022,.78)
			_:
				for i in 3:
					_oval(cap, pin, -.109+.051*i,.054,.158, .021,.075,.027,(1-i)*.29)
					_oval(cap, "ffec94", -.13+.07*i,.123,.158, .019,.019,.019)

func turn(bone: String, angles: Vector3) -> void:
	if joints.has(bone):
		var joint: Node3D = joints[bone]
		joint.rotation = angles

func express(key: String, weight: float) -> void:
	var f := clampf(weight, 0, 1)
	match key:
		"LidSoft", "Tender":
			if key == "LidSoft":
				_lid = f
			for name_ in ["EyeL", "EyeR"]:
				var eye: Node3D = joints[name_]
				if key == "Tender":
					eye.scale.x = 1.0+.10*f
				eye.scale.y = maxf(.052, 1.0-_lid)
		"Smile", "JawOpen":
			if key == "Smile":
				_smile = f
			else:
				_jaw = f
			var mouth: Node3D = joints.Mouth
			mouth.scale = Vector3(.71+.45*_smile,.36+.22*_smile+1.16*_jaw,1)
		"HairLeft", "HairRight", "HairLift":
			var bud: Node3D = joints.Bud
			if key == "HairLeft":
				_leaf_left = f
			elif key == "HairRight":
				_leaf_right = f
			else:
				bud.scale.y = 1.0+.54*f
			bud.rotation.z = 1.5*(_leaf_left-_leaf_right)
		"HemOpen":
			var hem: Node3D = joints.MiracleSkirtSocket
			hem.scale.x = 1.0+.15*f

func illumination(tint: Color) -> void:
	_material.albedo_color = tint
