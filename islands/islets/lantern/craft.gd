extends "res://islets/mementos.gd"
## 小岛的陶土模具在这里重新上釉。物件编号随颜色写进实例数据，八种点亮组合共享网格。
const Forms := preload("res://islets/lantern/forms.gd")
const Lens := preload("res://islets/lantern/lens.gd")
const ENAMEL := preload("res://islets/lantern/enamel.gdshader")
const SHAFT := preload("res://islets/lantern/dome.gdshader")
enum Extra { HEART=32, ARC, DROP, MOON, CANOPY, SAIL, LIGHT, HULL, BOWL, CROWN, GORE }
const BRASS := 2.0
const LIT := 3.0
const WOOD := 4.0
const SILVER := 5.0
const WATER := 6.0
const JEWEL := 7.0
const WEAVE := 8.0
const STARRY := 9.0
const OPAL := 10.0
const COCOA := 0x714139
const AUBURN := 0xbe663d
const PEACH := 0xffab79
const AQUA := 0x76f2da
const BLUE := 0x3262b8
const JADE := 0x14846e
const IVORY := 0xfff3d5
const VIOLET := 0x8452aa
const RUBY := 0xd83254
const BLUSH := 0xff7d89
const AMBER := 0xffc154

var slot := -1
var pigments:Array = []
var roots:Array[int] = []
var wicks:Array = []
var _proxies := {}
var _ray := ShaderMaterial.new()

func prepare() -> void:
	reset()
	roots.clear()
	wicks = [null,null,null]
	slot = -1
	_clay.shader = ENAMEL
	_shade.render_priority = -2
	_ray.shader = SHAFT
	_ray.set_shader_parameter("beam_only",true)
	_ray.render_priority = 1

func hinge(action:StringName,pivot:=Vector3.ZERO,value:=0.0) -> void:
	moving(Motion.FIXED,pivot,value)
	groups[motion].cue = action
	groups[motion].slot = slot
	groups[motion].axes = pose.basis.orthonormalized()
	groups[motion].size = pose.basis.x.length()

func wick(p:Vector3) -> void:
	# 局部亮点与灯芯同关节，手动旋转、跳起或开门时不会落在原地。
	wicks[slot] = [motion,pose*p]

func source(part:int) -> Vector3:
	var light:Array = wicks[part]
	return _base.transform*(_transforms[light[0]]*light[1])

func _put(kind:Mold,p:Vector3,r:Vector3,c:int,axes:=Basis.IDENTITY,gloss:=0.4) -> void:
	stamp(kind,p,r,c,axes,gloss)

func stamp(kind:int,p:Vector3,r:Vector3,c:int,axes:=Basis.IDENTITY,finish:=0.38) -> void:
	var xf := pose*Transform3D(axes*Basis.from_scale(r),p)
	var surface := int(finish) if finish>=2.0 else (1 if finish>=0.56 else 0)
	var tint := Forms.dye(c,surface,slot)
	if kind==Mold.SHADE:
		tint.a = finish
	if not rows.has(kind):
		rows[kind] = []
	rows[kind].append([xf,tint,motion,slot])

func solid(kind:int) -> Mesh:
	if _molds.has(kind):
		return _molds[kind]
	var cast := Forms.new()
	var shape:Mesh
	match kind:
		Mold.SEED,Mold.BERRY,Mold.PLUM,Mold.MELON:
			shape = cast.sphere([7,10,15,22][kind],[4,5,8,12][kind])
		Mold.BUTTON:
			shape = _turn([Vector2(0,-1),Vector2(0.865,-1),Vector2(1,-0.82),
				Vector2(1,0.82),Vector2(0.865,1),Vector2(0,1)],10,Mold.BUTTON)
		Mold.DISK:
			shape = _turn([Vector2(0,-1),Vector2(0.899,-1),Vector2(0.975,-0.94),
				Vector2(1,-0.76),Vector2(1,0.76),Vector2(0.975,0.94),
				Vector2(0.899,1),Vector2(0,1)],28,Mold.DISK)
		Mold.HALO:
			var section := []
			for i in 9:
				var t := TAU*i/8.0
				section.append(Vector2(0.923+0.077*cos(t),sin(t)))
			shape = _turn(section,30,Mold.HALO)
		Extra.GORE:
			shape = cast.gore()
		Extra.HEART:
			shape = cast.heart()
		Extra.ARC:
			cast.arc(0.0,PI,0.923,0.077,24,8)
			shape = cast.mesh()
		Extra.DROP:
			cast.lathe([Vector2(0,-1),Vector2(0.43,-0.947),Vector2(0.71,-0.83),
				Vector2(0.91,-0.66),Vector2(1,-0.43),Vector2(0.97,-0.23),
				Vector2(0.8,0.015),Vector2(0.5,0.33),Vector2(0.27,0.66),
				Vector2(0.102,0.947),Vector2(0,1)],20)
			shape = cast.mesh()
		Extra.MOON:
			shape = cast.moon()
		Extra.CANOPY:
			shape = cast.canopy()
		Extra.SAIL:
			shape = cast.sail()
		Extra.HULL:
			cast.lathe([Vector2(0,-1),Vector2(0.56,-1),Vector2(0.75,-0.82),
				Vector2(0.935,0.03),Vector2(1,0.87),Vector2(0.97,1),Vector2(0,1)],24)
			shape = cast.mesh()
		Extra.BOWL:
			cast.lathe([Vector2(0,-1),Vector2(0.67,-1),Vector2(0.74,-0.94),
				Vector2(0.94,0.37),Vector2(1,0.88),Vector2(0.99,0.99),
				Vector2(0.865,1),Vector2(0.82,0.79),Vector2(0.69,-0.43),Vector2(0,-0.5)],22)
			shape = cast.mesh()
		Extra.CROWN:
			cast.lathe([Vector2(0,-1),Vector2(0.935,-1),Vector2(0.99,-0.87),
				Vector2(1,-0.63),Vector2(0.97,-0.25),Vector2(0.89,0.37),
				Vector2(0.77,0.76),Vector2(0.58,0.95),Vector2(0,1)],24)
			shape = cast.mesh()
		Extra.LIGHT:
			shape = _mold(Mold.CONE)
		_:
			shape = _mold(kind as Mold)
	_molds[kind] = shape
	return shape

func mount(parent:Node) -> void:
	_base = Node3D.new()
	parent.add_child(_base)
	for i in groups.size():
		_animated.append([])
	for kind in rows:
		var parts:Array = rows[kind]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = solid(kind)
		batch.instance_count = parts.size()
		for i in parts.size():
			var piece:Array = parts[i]
			batch.set_instance_transform(i,piece[0])
			batch.set_instance_custom_data(i,piece[1])
			_animated[piece[2]].append([batch,i,piece[0]])
		var node := MultiMeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.multimesh = batch
		node.material_override = _shade if kind==Mold.SHADE else (_ray if kind==Extra.LIGHT else _clay)
		node.extra_cull_margin = 36.0
		_base.add_child(node)

func _proxy(kind:int) -> Array:
	# 仅在首次点击相应模具时读取它的顶点。随后按实际三角形做深度选择，能穿过彩虹内圈和提手。
	if not _proxies.has(kind):
		var shape := solid(kind)
		var arrays := shape.surface_get_arrays(0)
		_proxies[kind] = [shape.get_aabb(),arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_INDEX]]
	return _proxies[kind]

func _first(origin:Vector3,dir:Vector3,xform:Transform3D,model:Array) -> float:
	var inv := xform.affine_inverse()
	var a := inv*origin
	var b := inv.basis*dir
	var bounds:AABB = model[0]
	if bounds.intersects_ray(a,b)==null:
		return INF
	var verts:PackedVector3Array = model[1]
	var ids:PackedInt32Array = model[2]
	var depth := INF
	var divisor := 1.0/b.length_squared()
	for i in range(0,ids.size(),3):
		var q:Variant = Geometry3D.ray_intersects_triangle(a,b,verts[ids[i]],verts[ids[i+1]],verts[ids[i+2]])
		if q!=null:
			var p:Vector3 = q
			depth = minf(depth,(p-a).dot(b)*divisor)
	return depth

func pick(local:Vector2) -> int:
	var undo := _base.transform.affine_inverse()
	var origin := undo*Lens.CAMERA
	var direction := undo.basis*Lens.ray(local)
	var best := INF
	var part := 3
	for kind in rows:
		if kind==Mold.SHADE or kind==Extra.LIGHT:
			continue
		var shape := _proxy(kind)
		for piece in rows[kind]:
			var xf:Transform3D = _transforms[piece[2]]*piece[0]
			var distance := _first(origin,direction,xf,shape)
			if distance<best:
				best = distance
				# 正中星形旋钮也参与遮挡，手指不会穿过它按到后面的课程。
				part = piece[3] if piece[3]>=0 else 3
	if best<INF:
		return part
	# 很细的伞柄、琴槌和触角旁预留指腹余量；只在射线未命中任何实物时启用。
	var near := 12.0*12.0
	for kind in rows:
		if kind==Mold.SHADE or kind==Extra.LIGHT:
			continue
		for piece in rows[kind]:
			if piece[3]<0:
				continue
			var point:Vector3 = _base.transform*(_transforms[piece[2]]*piece[0].origin)
			var dist := Lens.project(point).distance_squared_to(local)
			if dist<near:
				near = dist
				part = piece[3]
	return part

func glazed_heart(p:Vector3,r:float,c:int,axes:=Basis.IDENTITY,finish:=0.64) -> void:
	stamp(Extra.HEART,p,v(r,r,r*0.405),c,axes,finish)

func arch(p:Vector3,w:float,h:float,d:float,c:int,axes:=Basis.IDENTITY,finish:=0.42) -> void:
	stamp(Extra.ARC,p,v(w,h,d),c,axes,finish)

func loop(p:Vector3,w:float,d:float,thick:float,c:int,axes:=Basis.IDENTITY,finish:=0.45) -> void:
	stamp(Mold.HALO,p,v(w,thick,d),c,axes,finish)

func line(a:Vector3,b:Vector3,r:float,c:int,finish:=0.4) -> void:
	var length := a.distance_to(b)
	if length>0.01:
		disk((a+b)*0.5,r,length*0.5,r,c,Basis(Quaternion(Vector3.UP,(b-a)/length)),finish)

func smile(p:Vector3,w:float,blink:=false) -> void:
	begin(p,Basis.IDENTITY,w)
	for s in [-1,1]:
		if blink and s==1:
			hinge(&"wink",v(s,0))
		egg(v(s,0),0.215,0.298,0.19,DARK)
		bead(v(s-0.065,0.086,0.155),0.066,MILK)
		if blink and s==1:
			fixed()
		egg(v(1.24*s,-0.43,-0.05),0.34,0.158,0.106,BLUSH)
	arch(v(0,-0.17,0.11),0.438,0.354,0.78,DARK,roll(PI))
	end()

func bow_at(p:Vector3,r:float,c:int,axes:=Basis.IDENTITY) -> void:
	begin(p,axes,r)
	for s in [-1,1]:
		egg(v(0.58*s,0.11),0.555,0.426,0.24,c,roll(s*0.26))
		egg(v(0.57*s,0.11,0.214),0.33,0.089,0.058,mix_color(c,DARK,0.23),roll(s*0.26))
		box(v(0.34*s,-0.41,-0.08),0.152,0.37,0.098,c,roll(s*0.41))
	bead(v(0,0,0.126),0.313,AMBER,BRASS)
	end()

func leaf_pair(p:Vector3,s:float,c:int=LEAF,axes:=Basis.IDENTITY) -> void:
	begin(p,axes,s)
	egg(v(-0.38,0.37),0.28,0.69,0.18,c,roll(0.88))
	egg(v(0.36,0.31,0.12),0.265,0.61,0.16,mix_color(c,LEMON,0.22),roll(-0.71))
	end()
