extends Node3D
## 固定正交相机，场景与触摸共用 1280×720 设计坐标。Z 轴朝向镜头。
const Actor=preload("res://src/actor.gd")
const Wardrobe=preload("res://src/wardrobe.gd")
const Toys=preload("res://src/toys.gd")
const L=preload("res://src/lesson.gd")
# 原邮局地图五站角色相对各建筑的安全草坪偏移（按 1280×720 底图坐标标定，随 map_rect 缩放）
const MAP_BUDDY := [Vector2(172,78),Vector2(108,44),Vector2(128,28),Vector2(-134,52),Vector2(-136,68)]
var actors:Dictionary={}
var toys=Toys.new()
var objects:Node3D
var kit:Dictionary={}
var material_examples:Dictionary={}
# 邮局各站共享常驻材质（软影、窗外景）与首帧着色器预热节点，避免运行中释放后重建变体。
var soft_shadow_mats:Dictionary={}
var window_art_mat:StandardMaterial3D
var warmup_root:Node3D
var warmup_frames:=0
var lights:Array[DirectionalLight3D]=[]
var world_env:Environment
var back:=TextureRect.new()
var eye:=Camera3D.new()
var background_id:=""
var backdrops:Dictionary={}
var ground:=Node2D.new()
var shadows:Array=[]
var shadow_tex:GradientTexture2D
var host
var s
var t:=0.0
var elapsed:=0.0
var motion:=true
var current_scene:=""
var was_active:Dictionary={}

func setup(game:Node) -> void:
	host=game
	s=game.state
	var layer:=CanvasLayer.new()
	layer.layer=-2
	add_child(layer)
	layer.add_child(back)
	back.size=Vector2(1280,720)
	back.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode=TextureRect.STRETCH_SCALE
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(ground)
	ground.draw.connect(draw_floor)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_CANVAS
	env.background_canvas_max_layer=-1
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff3e6")
	env.ambient_light_energy=.44
	world_env=env
	world.environment=env
	add_child(world)
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.size=720
	eye.position=Vector3(640,360,2350)
	eye.near=1
	eye.far=3900
	add_child(eye)
	eye.current=true
	# 主暖阳顺应背景左上光照，右后暖金轮廓光剥离层次，右前天光柔补暗面避免死白或发灰。
	light(Vector3(-4.2,6.8,5.2),Color("#fff0d4"),.80,.28)
	light(Vector3(5.6,3.8,-5.8),Color("#ffdfa0"),.48,.30)
	light(Vector3(4.2,1.4,3.6),Color("#cbeaff"),.21,.08)
	_build_shadow_tex()
	objects=toys.group(self)
	_prepare_resident_materials()
	_build_shader_warmup()

func _create_soft_shadow_mat(tint:Color) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=shadow_tex
	mat.albedo_color=tint
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	return mat

func _prepare_resident_materials() -> void:
	# 启动时一次性预建邮局全部材质变体并常驻持有，防止 L0~L4 切关时着色器被释放后重建。
	if shadow_tex==null:_build_shadow_tex()
	toys.prepare_plank_materials()
	if not soft_shadow_mats.has("paper"):
		soft_shadow_mats["paper"]=_create_soft_shadow_mat(Color("#6a361a",0.0))
	if not soft_shadow_mats.has("heart"):
		soft_shadow_mats["heart"]=_create_soft_shadow_mat(Color("#244c18",.48))
	if not soft_shadow_mats.has("window_wall"):
		soft_shadow_mats["window_wall"]=_create_soft_shadow_mat(Color("#7c432e",.32))
	if not soft_shadow_mats.has("window_sill"):
		soft_shadow_mats["window_sill"]=_create_soft_shadow_mat(Color("#6a361f",.36))
	if window_art_mat==null:
		window_art_mat=StandardMaterial3D.new()
		window_art_mat.albedo_texture=load("res://art/village.png")
		window_art_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_remember_material(toys.paint(Color.WHITE))
	_remember_material(toys.plank_solid_mats[0])
	_remember_material(toys.plank_fade_mats[0][0])
	_remember_material(toys.plank_water_mats[0])
	_remember_material(toys.plank_beacon_mat)
	_remember_material(soft_shadow_mats["heart"])
	_remember_material(window_art_mat)

func _add_warmup_mesh(shape:Mesh,mat:StandardMaterial3D,sc:=Vector3.ONE) -> void:
	var m:=MeshInstance3D.new()
	m.mesh=shape
	m.material_override=mat
	m.scale=sc
	warmup_root.add_child(m)

func _build_shader_warmup() -> void:
	# 在视锥内且位于首页不透明角色（sprout）后方远端，首帧实际渲染邮局全部材质与网格组合完成编译预热。
	warmup_root=Node3D.new()
	warmup_root.position=pos(977,460,-1400)
	add_child(warmup_root)
	var tiny_box:Mesh=toys.rounded(Vector3(4,4,4),1.0)
	var tiny_ball:Mesh=toys.ball_mesh()
	var tiny_cyl:Mesh=toys.cyl_mesh(2.0,2.0,4.0,12)
	var tiny_quad:=QuadMesh.new()
	tiny_quad.size=Vector2(4,4)
	_add_warmup_mesh(tiny_box,toys.paint(Color.WHITE))
	_add_warmup_mesh(tiny_box,toys.plank_solid_mats[0])
	_add_warmup_mesh(tiny_ball,toys.plank_solid_mats[2],Vector3(2,2,2))
	_add_warmup_mesh(tiny_cyl,toys.plank_solid_mats[1])
	_add_warmup_mesh(tiny_box,toys.plank_fade_mats[0][0])
	_add_warmup_mesh(tiny_ball,toys.plank_fade_mats[0][2],Vector3(2,2,2))
	_add_warmup_mesh(tiny_quad,soft_shadow_mats["heart"])
	_add_warmup_mesh(tiny_quad,window_art_mat)
	warmup_frames=2

func _build_shadow_tex() -> void:
	var grad:=Gradient.new()
	# 实芯柔边径向衰减：内核略饱满以压实脚底与道具接触面，外缘平滑羽化至零，避免虚浮或死黑硬圈。
	grad.offsets=PackedFloat32Array([0.0,.22,.46,.68,.84,.94,1.0])
	grad.colors=PackedColorArray([
		Color(1,1,1,1.0),
		Color(1,1,1,.94),
		Color(1,1,1,.68),
		Color(1,1,1,.32),
		Color(1,1,1,.10),
		Color(1,1,1,.02),
		Color(1,1,1,0.0)
	])
	shadow_tex=GradientTexture2D.new()
	shadow_tex.gradient=grad
	shadow_tex.width=64
	shadow_tex.height=64
	shadow_tex.fill=GradientTexture2D.FILL_RADIAL
	shadow_tex.fill_from=Vector2(.5,.5)
	shadow_tex.fill_to=Vector2(1.0,.5)

func light(dir:Vector3,color:Color,power:float,spec:=.28) -> void:
	var lamp:=DirectionalLight3D.new()
	add_child(lamp)
	lamp.light_color=color
	lamp.light_energy=power
	lamp.look_at(-dir,Vector3.UP)
	lamp.light_specular=spec
	lights.append(lamp)

func reset_mood() -> void:
	# 恢复三点暖阳默认打光与方向，避免首页或故事舞台色温方向泄漏到小镇其它页面。
	if world_env!=null:
		world_env.ambient_light_color=Color("#fff3e6")
		world_env.ambient_light_energy=.44
	if lights.size()>=3:
		lights[0].basis=Basis.looking_at(-Vector3(-4.2,6.8,5.2).normalized(),Vector3.UP)
		lights[0].light_color=Color("#fff0d4")
		lights[0].light_energy=.80
		lights[0].light_specular=.28
		lights[1].basis=Basis.looking_at(-Vector3(5.6,3.8,-5.8).normalized(),Vector3.UP)
		lights[1].light_color=Color("#ffdfa0")
		lights[1].light_energy=.48
		lights[1].light_specular=.30
		lights[2].basis=Basis.looking_at(-Vector3(4.2,1.4,3.6).normalized(),Vector3.UP)
		lights[2].light_color=Color("#cbeaff")
		lights[2].light_energy=.21
		lights[2].light_specular=.08

func _apply_home_lighting() -> void:
	# 首页晨阳自左上洒向草坪与邮局：对齐左上暖金主光与阳面轮廓光，右侧用草地米墙暖补光取代冷蓝补光，消除棚拍发冷与漂浮感。
	if world_env!=null:
		world_env.ambient_light_color=Color("#fcebd0")
		world_env.ambient_light_energy=.37
	if lights.size()>=3:
		lights[0].basis=Basis.looking_at(-Vector3(-5.8,6.2,4.4).normalized(),Vector3.UP)
		lights[0].light_color=Color("#ffe6b8")
		lights[0].light_energy=.94
		lights[0].light_specular=.30
		lights[1].basis=Basis.looking_at(-Vector3(-6.4,4.6,-5.0).normalized(),Vector3.UP)
		lights[1].light_color=Color("#ffd278")
		lights[1].light_energy=.64
		lights[1].light_specular=.34
		lights[2].basis=Basis.looking_at(-Vector3(5.0,.4,3.6).normalized(),Vector3.UP)
		lights[2].light_color=Color("#f4e8c2")
		lights[2].light_energy=.19
		lights[2].light_specular=.06

func apply_mood(mood:String) -> void:
	reset_mood()
	if world_env==null or lights.size()<3:return
	match mood:
		"sunny":
			world_env.ambient_light_color=Color("#fff5e8")
			world_env.ambient_light_energy=.46
			lights[0].light_color=Color("#fff2d6")
			lights[0].light_energy=.84
			lights[1].light_color=Color("#ffe3a8")
			lights[1].light_energy=.50
			lights[2].light_color=Color("#cdeeff")
			lights[2].light_energy=.24
		"warm":
			world_env.ambient_light_color=Color("#ffeedb")
			world_env.ambient_light_energy=.44
			lights[0].light_color=Color("#ffe4bc")
			lights[0].light_energy=.80
			lights[1].light_color=Color("#ffcf86")
			lights[1].light_energy=.52
			lights[2].light_color=Color("#ffe7d4")
			lights[2].light_energy=.22
		"night":
			world_env.ambient_light_color=Color("#b8c8ee")
			world_env.ambient_light_energy=.38
			lights[0].light_color=Color("#c8dcff")
			lights[0].light_energy=.62
			lights[1].light_color=Color("#ffe094")
			lights[1].light_energy=.54
			lights[2].light_color=Color("#9cbcff")
			lights[2].light_energy=.26
		"cool":
			world_env.ambient_light_color=Color("#e8f4ff")
			world_env.ambient_light_energy=.45
			lights[0].light_color=Color("#eef7ff")
			lights[0].light_energy=.80
			lights[1].light_color=Color("#d4efff")
			lights[1].light_energy=.48
			lights[2].light_color=Color("#bfe5ff")
			lights[2].light_energy=.28
		"sunset":
			world_env.ambient_light_color=Color("#ffe6d4")
			world_env.ambient_light_energy=.43
			lights[0].light_color=Color("#ffd2a1")
			lights[0].light_energy=.82
			lights[1].light_color=Color("#ffad78")
			lights[1].light_energy=.54
			lights[2].light_color=Color("#ffdbe8")
			lights[2].light_energy=.22
		"festival":
			world_env.ambient_light_color=Color("#fff0dc")
			world_env.ambient_light_energy=.46
			lights[0].light_color=Color("#ffdfad")
			lights[0].light_energy=.84
			lights[1].light_color=Color("#ffbe7a")
			lights[1].light_energy=.56
			lights[2].light_color=Color("#ffe0ec")
			lights[2].light_energy=.24

func bg(id:String) -> void:
	if not backdrops.has(id):
		if backdrops.size()>2:backdrops.clear()
		backdrops[id]=load("res://art/"+id+(".jpg" if id.begins_with("land") else ".png"))
	back.texture=backdrops[id]
	background_id=id
	resize_world()

func resize_world() -> void:
	var layout=host.layout
	eye.size=layout.view.y
	ground.position=layout.origin
	back.visible=background_id!="stream"
	var r:Rect2=layout.picture(background_id)
	back.position=r.position+layout.origin
	back.size=r.size
	if background_id=="stream" and kit.has("door"):place_box()
	ground.queue_redraw()

func place_box() -> void:
	var anchor:Vector2=host.layout.mailbox
	var unit:float=host.layout.river_scale
	var box:Node3D=kit.door.get_parent()
	box.position=pos(anchor.x,anchor.y+47*unit,89)
	box.scale=Vector3.ONE*unit

func river_banks() -> void:
	# 保留两岸花草与邮筒的比例。河中央只含水面，可以独立适应长屏。
	var r:Rect2=host.layout.bounds
	var scale_:float=host.layout.river_scale
	var width:=maxf(r.size.x,1280.0*scale_)
	var top:=r.position.y
	var end:=r.end.y
	var rows:=[top,top+196*scale_,end-160*scale_,end]
	var source:=[0.0,196.0,560.0,720.0]
	var pixels:=back.texture.get_size()
	for i in 3:
		var dest:=Rect2(640-width/2,rows[i],width,rows[i+1]-rows[i])
		var strip:=Rect2(0,pixels.y*source[i]/720.0,pixels.x,pixels.y*(source[i+1]-source[i])/720.0)
		ground.draw_texture_rect_region(back.texture,dest,strip)

func pos(x:float,y:float,z:=0.0) -> Vector3:
	return Vector3(x,720-y,z)

func _remember_material(mat:Material) -> void:
	if not (mat is StandardMaterial3D):return
	var sm:StandardMaterial3D=mat
	var key:=[sm.transparency,sm.shading_mode,sm.cull_mode,sm.depth_draw_mode,
		sm.blend_mode,sm.diffuse_mode,sm.specular_mode,sm.rim_enabled,
		sm.clearcoat_enabled,sm.emission_enabled,sm.emission_operator,
		sm.albedo_texture!=null,sm.emission_texture!=null,
		sm.vertex_color_use_as_albedo,sm.no_depth_test]
	if not material_examples.has(key) and material_examples.size()<48:
		material_examples[key]=sm

func keep_shader_variants(node:Node) -> void:
	# 只为每种着色配置保留一个材质引用（不持有节点，也不复用动态材质的颜色）。
	# 否则离开关卡或玩具页后同一套着色器会随最后一个材质销毁，后续重建时会触发 GL 驱动重加载缓存或编译。
	if node is GeometryInstance3D:
		_remember_material(node.material_override)
	if node is MeshInstance3D and node.mesh!=null:
		for si in node.mesh.get_surface_count():
			_remember_material(node.mesh.surface_get_material(si))
	for child in node.get_children():keep_shader_variants(child)

func _dress(slot:String,model:String,look:String="") -> void:
	# 保留关卡原有的站位、动作和灯光键。每个位置最多持有一个演员，换页不加载整套模型。
	var actor=actors.get(slot)
	if actor==null or actor.model_id!=model:
		if actor!=null:
			actor.reset_story_lighting()
			actor.hide()
			actor.queue_free()
		actor=Actor.new()
		add_child(actor)
		actor.prepare(slot,model)
		actors[slot]=actor
	if slot=="sprout":actor.dress(look,Wardrobe.SILKS.get(look,[]))

func sync_cast() -> void:
	var v=host.trip
	var look:=Wardrobe.look(v)
	var dress_model: String="sproutLove" if Wardrobe.SILKS.has(look) else look
	if host.mode=="home":
		_dress("sprout",dress_model,look)
		_dress("heart",Wardrobe.partner(v.recommend()>>2))
	elif host.mode=="voyage":
		match v.page:
			"world":
				var zone:int=floori(v.suggest/40.0)
				if floori(zone/3.0)!=v.sheet:zone=v.sheet*3
				_dress("heart",Wardrobe.guide(zone))
			"path":_dress("heart",Wardrobe.guide(v.zone))
			"group":_dress("heart",Wardrobe.partner(v.group))
			"book":pass
			"story":
				var scene=v.story_stage.scene
				_dress(scene.cast_left,Wardrobe.partner(v.group))
				if scene.cast_right=="sprout":_dress("sprout",dress_model,look)
				elif scene.cast_right!="none":_dress(scene.cast_right,Wardrobe.second(v.group))
			_:
				_dress("sprout",dress_model,look)
				_dress("heart",Wardrobe.partner(v.group))
	else:
		for slot in ["sprout","heart","flower","puff"]:_dress(slot,slot)

func rebuild() -> void:
	var begin:=Time.get_ticks_msec()
	current_scene=host.mode+str(s.level)+s.phase+str(s.round_no)+host.movie_name
	if objects.get_child_count()>0:keep_shader_variants(objects)
	reset_mood()
	for obj in objects.get_children():
		objects.remove_child(obj)
		obj.queue_free()
	kit.clear()
	sync_cast()
	match host.mode:
		"voyage":host.trip.make(self)
		"home":
			bg("village")
			_apply_home_lighting()
		"map":bg("map")
		"album":bg("desk")
		"movie":bg("village" if host.movie_name=="intro" else "meadow")
		"final":bg("meadow")
		"lesson":
			bg("meadow" if s.level==4 else L.ROOMS[s.level])
			if s.phase=="play" or (s.phase=="read" and host.reveal):
				match s.level:
					0:make_window()
					1:make_letter()
					2:make_bridge()
					4:make_gifts()
			elif s.phase=="say":
				if s.level==0:kit.butterfly=toys.butterfly(objects)
				if s.level==1:kit.pins=[toys.clip(objects,0),toys.clip(objects,1)]
			elif s.phase=="prize" and s.level==2:make_bridge()
	was_active.clear()
	if OS.has_feature("android") and host.mode=="voyage":
		print("WishPost SCENE ",host.trip.page," build_ms=",Time.get_ticks_msec()-begin," materials=",material_examples.size())

func _make_soft_shadow(parent:Node,at:Vector3,size:Vector2,tint:Color,slot:="default") -> MeshInstance3D:
	var q:=QuadMesh.new()
	q.size=size
	var mat:StandardMaterial3D
	if soft_shadow_mats.has(slot):
		mat=soft_shadow_mats[slot]
	else:
		mat=_create_soft_shadow_mat(tint)
		soft_shadow_mats[slot]=mat
		_remember_material(mat)
	mat.albedo_color=tint
	var m:=MeshInstance3D.new()
	m.mesh=q
	m.material_override=mat
	m.position=at
	parent.add_child(m)
	return m

func _append_shutter_part(bucket:Dictionary,data:Dictionary,offset:Vector3) -> void:
	# Packed*Array 在 Godot 4 中按值传递，修改后必须显式写回字典键。
	var dst_v:PackedVector3Array=bucket.v
	var dst_n:PackedVector3Array=bucket.n
	var dst_uv:PackedVector2Array=bucket.uv
	var dst_i:PackedInt32Array=bucket.i
	var base:int=dst_v.size()
	var src_v:PackedVector3Array=data.v
	var src_n:PackedVector3Array=data.n
	var src_uv:PackedVector2Array=data.uv
	var src_i:PackedInt32Array=data.i
	for k in src_v.size():
		dst_v.append(src_v[k]+offset)
		dst_n.append(src_n[k])
		dst_uv.append(src_uv[k])
	for idx in src_i:
		dst_i.append(base+idx)
	bucket.v=dst_v
	bucket.n=dst_n
	bucket.uv=dst_uv
	bucket.i=dst_i

func _build_shutter_half(frame:Node3D,side:int) -> Dictionary:
	# 铰链严格贴合米黄内框内壁（±228），全部部件位于内侧与 z>=0，确保外推绝不压穿窗框。
	# 升级：厚实圆润开放漆木框、凹陷双拼暗沟心形门板、原木实心切面、内嵌清透玻璃与分段式拉丝黄铜合页。
	var half:Node3D=toys.group(frame,Vector3(228*side,0,2))
	var sf:float=float(side)
	var groups:Array=[
		{"mat":toys.craft_mat(Color("#2a9b91"),"wood_paint"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#55c9bc"),"wood_paint"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#c67d46"),"wood_rich"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#ffeba6"),"wood_satin"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#217c75"),"wood_paint"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#7be0d3"),"wood_paint"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#f4c252"),"brass_rich"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#b87b29"),"brass_rich"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.craft_mat(Color("#ffe88a"),"brass_rich"),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
		{"mat":toys.window_glass_mat(),"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"i":PackedInt32Array()},
	]
	var cx:float=-113.0*sf
	# 1. 四边加厚圆角海盐青木边框（厚 21，相对内面板前凸 7.5 塑造深凹木门框层次）+ 严密合拢中缝压边条
	var h_rail:Dictionary=toys.rounded_lite_data(Vector3(224.0,28.0,21.0),6.2,false)
	var v_stile:Dictionary=toys.rounded_lite_data(Vector3(26.0,234.0,21.0),6.2,true)
	_append_shutter_part(groups[0],h_rail,Vector3(cx,104.0,10.5))
	_append_shutter_part(groups[0],h_rail,Vector3(cx,-104.0,10.5))
	_append_shutter_part(groups[0],v_stile,Vector3(-14.0*sf,0.0,10.5))
	_append_shutter_part(groups[0],v_stile,Vector3(-212.0*sf,0.0,10.5))
	# 中缝严密咬口边（合拢时贴齐 frame.x=0 封堵窗外透缝，开启时自然分离显端面厚感）
	var lip_bar:Dictionary=toys.rounded_lite_data(Vector3(6.5,230.0,16.0),2.4,true)
	_append_shutter_part(groups[0],lip_bar,Vector3(-225.2*sf,0.0,10.0))
	# 边框内圈柔和青绿止口阴影（营造木框层次且绝不形成 2D 黑描边）
	var h_bevel:Dictionary=toys.rounded_lite_data(Vector3(178.0,4.2,5.0),1.4,false)
	var v_bevel:Dictionary=toys.rounded_lite_data(Vector3(4.2,184.0,5.0),1.4,true)
	_append_shutter_part(groups[4],h_bevel,Vector3(cx,90.0,14.0))
	_append_shutter_part(groups[4],h_bevel,Vector3(cx,-90.0,14.0))
	_append_shutter_part(groups[4],v_bevel,Vector3(-26.5*sf,0.0,14.0))
	_append_shutter_part(groups[4],v_bevel,Vector3(-199.5*sf,0.0,14.0))
	# 四角柔和木工榫接细缝
	var miter_seam:Dictionary=toys.rounded_lite_data(Vector3(2.2,22.0,2.2),0.9,true)
	for sy in [-104.0,104.0]:
		for sx_m in [26.5,199.5]:
			_append_shutter_part(groups[4],miter_seam,Vector3(-float(sx_m)*sf,float(sy),20.1))
	# 2. 凹陷真·心形贯通镂空面板 + 原木实心厚度切面壁 + 柔和贴合镶槽 + 奶黄圆润压玻璃嵌框 + 清透童话玻璃片
	var heart_panel:Dictionary=toys.shutter_heart_panel_data(178.0,184.0,12.0,0.0,18.0,30.0)
	_append_shutter_part(groups[1],heart_panel.panel,Vector3(cx,0.0,7.5))
	_append_shutter_part(groups[2],heart_panel.inner,Vector3(cx,0.0,7.5))
	_append_shutter_part(groups[0],heart_panel.rim_shadow,Vector3(cx,0.0,7.5))
	_append_shutter_part(groups[3],heart_panel.rim,Vector3(cx,0.0,7.5))
	_append_shutter_part(groups[9],heart_panel.glass,Vector3(cx,0.0,7.5))
	# 3. 面板竖向木板拼缝浅沟（配一侧微亮圆润棱边，柔和自然）与下腰立体饰棱
	var v_groove:Dictionary=toys.rounded_lite_data(Vector3(2.4,174.0,2.6),0.9,true)
	var v_ridge:Dictionary=toys.rounded_lite_data(Vector3(4.2,174.0,3.2),1.3,true)
	for bx in [-56.0,56.0]:
		var bxf:float=float(bx)
		_append_shutter_part(groups[0],v_groove,Vector3(cx+bxf,0.0,13.4))
		_append_shutter_part(groups[5],v_ridge,Vector3(cx+bxf+3.4,0.0,13.7))
	var waist_sh:Dictionary=toys.rounded_lite_data(Vector3(174.0,3.2,3.2),1.2,false)
	var waist_hi:Dictionary=toys.rounded_lite_data(Vector3(174.0,7.2,4.8),2.2,false)
	_append_shutter_part(groups[0],waist_sh,Vector3(cx,-60.5,13.8))
	_append_shutter_part(groups[5],waist_hi,Vector3(cx,-56.5,14.4))
	# 4. 上下外侧两套分段式 3D 拉丝黄铜合页铰链 + 边框四角双层圆头铜铆钉
	var hinge_back:Dictionary=toys.rounded_lite_data(Vector3(28.0,36.0,3.2),1.4,false)
	var hinge_leaf:Dictionary=toys.rounded_lite_data(Vector3(24.0,33.0,5.2),2.0,false)
	var barrel_mid:Dictionary=toys.rounded_lite_data(Vector3(9.5,15.0,11.0),4.0,true)
	var barrel_end:Dictionary=toys.rounded_lite_data(Vector3(9.5,11.0,11.0),4.0,true)
	var pin_cap:Dictionary=toys.oval_lite_data(Vector3(5.2,4.4,5.2))
	var screw_dot:Dictionary=toys.oval_lite_data(Vector3(3.2,3.2,2.4))
	var stud_base:Dictionary=toys.oval_lite_data(Vector3(7.4,7.4,3.0))
	var stud_cap:Dictionary=toys.oval_lite_data(Vector3(5.4,5.4,4.2))
	for hy in [-72.0,72.0]:
		var hyf:float=float(hy)
		_append_shutter_part(groups[4],hinge_back,Vector3(-17.0*sf,hyf,20.2))
		_append_shutter_part(groups[6],hinge_leaf,Vector3(-16.5*sf,hyf,21.8))
		_append_shutter_part(groups[7],barrel_mid,Vector3(-4.5*sf,hyf,21.8))
		_append_shutter_part(groups[6],barrel_end,Vector3(-4.5*sf,hyf+12.0,21.8))
		_append_shutter_part(groups[6],barrel_end,Vector3(-4.5*sf,hyf-12.0,21.8))
		_append_shutter_part(groups[8],pin_cap,Vector3(-4.5*sf,hyf+19.0,21.8))
		_append_shutter_part(groups[8],pin_cap,Vector3(-4.5*sf,hyf-19.0,21.8))
		_append_shutter_part(groups[8],screw_dot,Vector3(-22.0*sf,hyf+9.5,24.4))
		_append_shutter_part(groups[8],screw_dot,Vector3(-22.0*sf,hyf-9.5,24.4))
	for ry in [-104.0,104.0]:
		var ryf:float=float(ry)
		for rx in [26.0,200.0]:
			var rxf:float=float(rx)
			_append_shutter_part(groups[7],stud_base,Vector3(-rxf*sf,ryf,20.6))
			_append_shutter_part(groups[8],stud_cap,Vector3(-rxf*sf,ryf,21.9))
	var parts:Array=[]
	for g_item in groups:
		var g_dict:Dictionary=g_item
		var g_mat:StandardMaterial3D=g_dict.mat
		var mesh:=ArrayMesh.new()
		var inst:=MeshInstance3D.new()
		inst.mesh=mesh
		inst.material_override=g_mat
		half.add_child(inst)
		parts.append({"mesh":mesh,"v":g_dict.v,"n":g_dict.n,"uv":g_dict.uv,"i":g_dict.i})
	return {"side":side,"node":half,"parts":parts}

func _update_shutters(f:float) -> void:
	if not kit.has("shutters"):return
	if kit.has("shutter_f") and absf(f-float(kit.shutter_f))<.002:return
	kit.shutter_f=f
	var theta:=f*1.24
	var c:=cos(theta)
	var sn:=sin(theta)
	for sh in kit.shutters:
		var side:int=sh.side
		for part_d in sh.parts:
			var src_v:PackedVector3Array=part_d.v
			var src_n:PackedVector3Array=part_d.n
			var count:=src_v.size()
			var dst_v:=PackedVector3Array()
			var dst_n:=PackedVector3Array()
			dst_v.resize(count)
			dst_n.resize(count)
			for k in count:
				var v:=src_v[k]
				var n:=src_n[k]
				# 向窗外（-Z）推开并施加正交一点透视收窄，铰链边严丝对齐米黄内框，自由边呈自然梯形。
				var rx:=v.x*c-side*v.z*sn
				var rz:=side*v.x*sn+v.z*c
				var depth:=maxf(0.0,-rz)
				var persp:=660.0/(660.0+depth)
				dst_v[k]=Vector3(rx,v.y*persp,rz)
				dst_n[k]=Vector3(n.x*c-side*n.z*sn,n.y,side*n.x*sn+n.z*c)
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=dst_v
			arrays[Mesh.ARRAY_NORMAL]=dst_n
			arrays[Mesh.ARRAY_TEX_UV]=part_d.uv
			arrays[Mesh.ARRAY_INDEX]=part_d.i
			var mesh:ArrayMesh=part_d.mesh
			mesh.clear_surfaces()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func make_window() -> void:
	# L0 室内暖阳与粉墙漫反射柔补光，让人物肤色与木窗统一融入暖粉房间氛围（切离场景时由 rebuild 的 reset_mood 自动复原）。
	if world_env!=null:
		world_env.ambient_light_color=Color("#ffefe4")
		world_env.ambient_light_energy=.52
	if lights.size()>=3:
		lights[0].light_color=Color("#fff0d2")
		lights[0].light_energy=.84
		lights[1].light_color=Color("#ffdab4")
		lights[1].light_energy=.48
		lights[2].light_color=Color("#ffe4d6")
		lights[2].light_energy=.26
	# 窗框与窗台保持腰胸高度并与右侧矮柜台面齐平，采用圆润焦糖实木与柔和暗部过渡，消除深黑描边感。
	var frame:=toys.group(objects,pos(716,252))
	kit.frame=frame
	# 顺应室内左上暖阳的柔和墙面接触投影（背墙影置于窗外景 z=-280 之后，绝不遮染窗洞风景）。
	_make_soft_shadow(frame,Vector3(16,-15,-292),Vector2(624,378),Color("#8a4a33",.34),"window_wall")
	_make_soft_shadow(frame,Vector3(12,-166,-12),Vector2(612,56),Color("#783f26",.36),"window_sill")
	_make_soft_shadow(frame,Vector3(6,-161,-2),Vector2(558,24),Color("#66341e",.28),"window_sill_lip")
	# 四边真围框（中空深窗洞）：圆润焦糖实木外框 + 阶梯前凸柔光倒角 + 柔和焦糖内缝 + 奶油漆木双阶梯内框。
	toys.cblock(frame,Vector3(0,136,-16),Vector3(532,28,58),Color("#bc6c3b"),11.0,"wood_rich",false)
	toys.cblock(frame,Vector3(0,-136,-16),Vector3(532,28,58),Color("#b86737"),11.0,"wood_rich",false)
	toys.cblock(frame,Vector3(0,138.5,11),Vector3(520,12,16),Color("#e29a5b"),5.5,"wood_satin",false)
	toys.cblock(frame,Vector3(0,-138.5,11),Vector3(520,12,16),Color("#d4894d"),5.5,"wood_satin",false)
	for side in [-1,1]:
		var sx:float=float(side)
		toys.cblock(frame,Vector3(254*sx,0,-16),Vector3(28,298,58),Color("#bc6c3b"),11.0,"wood_rich",true)
		toys.cblock(frame,Vector3(256.5*sx,0,11),Vector3(12,284,16),Color("#e29a5b") if side<0 else Color("#d2864b"),5.5,"wood_satin",true)
		# 四角圆润实木包角嵌块 + 柔和接缝 + 立体黄铜圆木榫钉
		for sy in [-1,1]:
			var syf:float=float(sy)
			toys.cblock(frame,Vector3(253*sx,135*syf,-6),Vector3(33,33,44),Color("#944d2a"),9.5,"wood_rich",false)
			toys.cblock(frame,Vector3(253*sx,135*syf,2),Vector3(30,30,38),Color("#dc8f52"),9.0,"wood_satin",false)
			toys.coval(frame,Vector3(253*sx,135*syf,20.5),Vector3(6.0,6.0,3.4),Color("#99572b"),"wood_rich")
			toys.coval(frame,Vector3(253*sx,135*syf,22.2),Vector3(4.5,4.5,3.2),Color("#ffe586"),"brass_rich")
	# 外焦糖框与奶油内框之间的柔和暖棕细槽（保留榫接层次且不再呈现 2D 黑粗边）
	toys.cblock(frame,Vector3(0,132,-1),Vector3(512,5.0,42),Color("#8c4a2a"),2.0,"wood_rich",false)
	toys.cblock(frame,Vector3(0,-132,-1),Vector3(512,5.0,42),Color("#8c4a2a"),2.0,"wood_rich",false)
	for side in [-1,1]:
		toys.cblock(frame,Vector3(246*float(side),0,-1),Vector3(5.0,282,42),Color("#8c4a2a"),2.0,"wood_rich",true)
	# 中层圆润双阶梯奶油漆木内框（主框 + 前凸柔和子口压线）
	toys.cblock(frame,Vector3(0,127.5,-4),Vector3(506,19,50),Color("#fbe4a8"),7.5,"wood_paint",false)
	toys.cblock(frame,Vector3(0,-127.5,-4),Vector3(506,19,50),Color("#f4d694"),7.5,"wood_paint",false)
	toys.cblock(frame,Vector3(0,125.5,14),Vector3(488,9.5,16),Color("#fff4ce"),4.2,"wood_paint",false)
	toys.cblock(frame,Vector3(0,-125.5,14),Vector3(488,9.5,16),Color("#fee6ae"),4.2,"wood_paint",false)
	for side in [-1,1]:
		var sx:float=float(side)
		toys.cblock(frame,Vector3(240.5*sx,0,-4),Vector3(22,274,50),Color("#fbe4a8") if side<0 else Color("#f4d898"),7.5,"wood_paint",true)
		toys.cblock(frame,Vector3(238.5*sx,0,14),Vector3(10,258,16),Color("#fff4ce") if side<0 else Color("#fbe4aa"),4.2,"wood_paint",true)
	# 紧贴窗洞内缘的温和暖木止口槽 + 有明暗纵深的窗洞内壁（顶柔暗底暖亮，开窗态纵深感柔和自然）
	toys.cblock(frame,Vector3(0,119.5,-2),Vector3(466,5,34),Color("#985a35"),2.0,"wood_rich",false)
	toys.cblock(frame,Vector3(0,-119.5,-2),Vector3(466,5,34),Color("#a8673e"),2.0,"wood_rich",false)
	for side in [-1,1]:
		toys.cblock(frame,Vector3(230.5*float(side),0,-2),Vector3(5,246,34),Color("#985a35"),2.0,"wood_rich",true)
	toys.cblock(frame,Vector3(0,118.5,-58),Vector3(464,12,96),Color("#7c472c"),3.0,"wood_rich",false)
	toys.cblock(frame,Vector3(0,-118.5,-58),Vector3(464,12,96),Color("#c48149"),3.0,"wood_satin",false)
	for side in [-1,1]:
		toys.cblock(frame,Vector3(230*float(side),0,-58),Vector3(12,246,96),Color("#965836") if side<0 else Color("#824b2e"),3.0,"wood_rich",true)
	if window_art_mat==null:_prepare_resident_materials()
	var art:=QuadMesh.new()
	art.size=Vector2(468,248)
	var m:=MeshInstance3D.new()
	m.mesh=art
	m.material_override=window_art_mat
	m.position.z=-280
	frame.add_child(m)
	# 立体多层圆润实木窗台板（焦糖承重下层 + 柔和过渡腰线 + 饱满大倒角蜂蜜顶台面，与右侧矮柜同源柔光）
	toys.cblock(frame,Vector3(0,-154,23),Vector3(562,24,74),Color("#d9843e"),10.5,"wood_rich",false)
	toys.cblock(frame,Vector3(0,-145,28),Vector3(556,4.0,70),Color("#a95c2d"),1.8,"wood_rich",false)
	toys.cblock(frame,Vector3(0,-137.5,27),Vector3(572,18.5,84),Color("#fdd07e"),9.0,"wood_satin",false)
	# 窗台下左右一对可爱弧形卷轴木托架（柔和暖木过渡 + 铜铆钉 + 贴墙接触影）
	for side in [-1,1]:
		var sx:float=float(side)
		_make_soft_shadow(frame,Vector3(210*sx+8,-176,-8),Vector2(66,56),Color("#784026",.32),"window_corbel")
		toys.coval(frame,Vector3(246*sx,-137.5,68.0),Vector3(4.6,4.6,2.4),Color("#d28642"),"wood_rich")
		toys.cblock(frame,Vector3(210*sx,-164,20),Vector3(44,9,48),Color("#9c552d"),3.5,"wood_rich",false)
		toys.cblock(frame,Vector3(210*sx,-173,19),Vector3(40,26,44),Color("#c9733b"),11.0,"wood_rich",true)
		toys.cblock(frame,Vector3(210*sx,-169,30),Vector3(30,18,24),Color("#eda257"),7.5,"wood_satin",true)
		var scroll_cyl:MeshInstance3D=toys.ccyl(frame,Vector3(210*sx,-182,25),11.5,11.5,36.0,Color("#da8342"),"wood_satin",16)
		scroll_cyl.rotation.z=PI*.5
		toys.coval(frame,Vector3(210*sx,-173,41.5),Vector3(6.2,6.2,3.4),Color("#9b552a"),"wood_rich")
		toys.coval(frame,Vector3(210*sx,-173,43.4),Vector3(4.8,4.8,3.2),Color("#ffe582"),"brass_rich")
	kit.paper_shadow=_make_soft_shadow(frame,Vector3(-18,-128,46),Vector2(142,20),Color("#6a361a",0.0),"paper")
	kit.paper_shadow.visible=false
	kit.shutters=[_build_shutter_half(frame,-1),_build_shutter_half(frame,1)]
	kit.shutter_f=-1.0
	_update_shutters(0.0)
	# 3D 机械横向木插销滑轨、立体抱箍限位卡扣与右端黄铜碗形终点座（屏幕 y=334，严密对齐拖窗热区与 2D 引导箭头）。
	kit.bolt_track=toys.group(frame,Vector3(0,-82,22))
	# 滑轨投向青绿窗扇的柔和接触软影（位于门边框正面 z=23 之前，随开窗同步隐藏）
	_make_soft_shadow(kit.bolt_track,Vector3(12,-5,1.6),Vector2(432,74),Color("#165c58",.32),"window_bolt")
	# 圆润焦糖实木滑轨背座 + 温润深可可滑槽（足够高对比衬托 > > > 暖金箭头，同时无黑描边感）
	toys.cblock(kit.bolt_track,Vector3(10,-1,4.2),Vector3(414,56,10),Color("#8f4c2a"),14.0,"wood_rich",false)
	toys.cblock(kit.bolt_track,Vector3(10,0,7.0),Vector3(408,52,11),Color("#c2703d"),13.5,"wood_satin",false)
	toys.cblock(kit.bolt_track,Vector3(10,21,11.0),Vector3(382,6,5.5),Color("#e69e5d"),2.5,"wood_satin",false)
	toys.cblock(kit.bolt_track,Vector3(10,-21,11.0),Vector3(382,6,5.5),Color("#a45930"),2.5,"wood_rich",false)
	toys.cblock(kit.bolt_track,Vector3(10,0,10.5),Vector3(384,30,9.5),Color("#5e3320"),9.0,"wood_dark",false)
	toys.cblock(kit.bolt_track,Vector3(10,10,14.0),Vector3(374,4.5,3.5),Color("#492516"),1.8,"wood_dark",false)
	# 滑轨四角精致黄铜沉头小铆钉
	for rx_b in [-180.0,198.0]:
		for ry_b in [-17.5,17.5]:
			toys.coval(kit.bolt_track,Vector3(float(rx_b),float(ry_b),12.5),Vector3(3.6,3.6,2.4),Color("#ffe582"),"brass_rich")
	# 左右双侧立体抱箍式实木 + 拉丝黄铜限位卡扣（控制前景深度 <=21，为推手滑过留足净空零穿模）
	for kx in [-132.0,30.0]:
		var kxf:float=float(kx)
		for sy in [-1.0,1.0]:
			var syf:float=float(sy)
			toys.cblock(kit.bolt_track,Vector3(kxf,syf*23.5,11.5),Vector3(35,15,15),Color("#96502a"),5.0,"wood_rich",false)
			toys.cblock(kit.bolt_track,Vector3(kxf,syf*23.5,14.5),Vector3(32,14,12),Color("#d17d44"),4.5,"wood_satin",false)
			toys.cblock(kit.bolt_track,Vector3(kxf,syf*23.5,19.0),Vector3(26,10.5,6.5),Color("#f5c452"),3.5,"brass_rich",false)
			toys.coval(kit.bolt_track,Vector3(kxf,syf*23.5,22.2),Vector3(4.0,4.0,2.6),Color("#ffea8a"),"brass_rich")
	# 右端立体碗形黄铜终点卡槽座（圆筒外唇显真实金属厚度，中心严格对齐 x=+174 呼吸金环）
	toys.coval(kit.bolt_track,Vector3(174,0,8),Vector3(30,30,11),Color("#9b542c"),"wood_rich")
	var goal_ring:MeshInstance3D=toys.ccyl(kit.bolt_track,Vector3(174,0,14),25.0,27.0,12.0,Color("#f7c854"),"brass_rich",20)
	goal_ring.rotation.x=PI*.5
	toys.coval(kit.bolt_track,Vector3(174,0,19.5),Vector3(17.5,17.5,5.5),Color("#613420"),"wood_dark")
	kit.bolt_goal=toys.coval(kit.bolt_track,Vector3(174,0,22.5),Vector3(10.5,10.5,6.5),Color("#ffed92"),"brass_rich")
	# 可滑动的 3D 蜂蜜实木插销主杆（多面倒角呼应“一”字）+ 左侧高凸珊瑚红心立体大推钮
	kit.bar=toys.group(frame,Vector3(-58,-82,42))
	toys.cblock(kit.bar,Vector3(0,-2,-1),Vector3(208,29,21),Color("#d5802d"),10.0,"wood_rich",false)
	toys.cblock(kit.bar,Vector3(0,1.5,7),Vector3(198,21,15),Color("#ffdb66"),7.5,"wood_satin",false)
	toys.cblock(kit.bar,Vector3(12,6.5,13.5),Vector3(124,3.4,3.0),Color("#fff3b2"),1.4,"wood_satin",false)
	toys.cblock(kit.bar,Vector3(12,-3.5,13.8),Vector3(120,2.4,2.2),Color("#c57428"),1.0,"wood_rich",false)
	# 靠近右端的拉丝黄铜装饰套环 + 阶梯圆润黄铜导向锁舌（初始右端位于 frame.x=+45）
	toys.cblock(kit.bar,Vector3(78,0.5,5.5),Vector3(12,26,20),Color("#ecb03c"),4.0,"brass_rich",true)
	toys.coval(kit.bar,Vector3(98,1,6),Vector3(14,12.5,11.5),Color("#fad05a"),"brass_rich")
	toys.coval(kit.bar,Vector3(102,4,13.5),Vector3(4.2,2.6,2.2),Color("#fff7c6"),"brass_rich",.35)
	# 左侧高凸立体推手大圆钮（严格居中于 (-74, 0)，底座颈部前凸避开卡扣零穿模，Q 弹红心呼应床头柜质感）
	toys.coval(kit.bar,Vector3(-74,-2,7),Vector3(29,29,10),Color("#964e2c"),"wood_rich")
	var knob_rim:MeshInstance3D=toys.ccyl(kit.bar,Vector3(-74,0,15),30.5,31.5,12.0,Color("#edb03c"),"brass_rich",22)
	knob_rim.rotation.x=PI*.5
	toys.coval(kit.bar,Vector3(-74,0.5,21.5),Vector3(27.0,27.0,8.0),Color("#d44755"),"wood_paint")
	toys.toval(kit.bar,Vector3(-74,1,24.5),Vector3(25.5,25.5,18.5),Color("#f85d6c"),"gummy")
	toys.theart(kit.bar,Vector3(-74,0.5,40.5),12.0,Color("#fff8e6"),"paper")
	toys.toval(kit.bar,Vector3(-83,10.5,39.5),Vector3(5.6,3.4,2.4),Color("#fffdf5"),"gummy",.50)
	toys.toval(kit.bar,Vector3(-74,14.5,41.0),Vector3(2.6,1.8,1.6),Color("#fffdf5"),"gummy",.25)
	# 演出道具：绘本 3D 蝴蝶 + 展开的一张 3D 奶油信纸（与教材“一张信纸”完全一致）
	kit.butterfly=toys.butterfly(objects)
	kit.paper=toys.letter_paper(objects)

func make_letter() -> void:
	var desk:=toys.group(objects,pos(667,316))
	kit.mail=toys.letter_paper(desk)
	kit.mail.scale=Vector3(2.48,2.42,1)
	kit.pins=[toys.clip(objects,0),toys.clip(objects,1)]
	for i in 2:
		var w:=224 if i==0 else 316
		var y:=96 if i==0 else -101
		toys.tblock(desk,Vector3(0,y,35),Vector3(w,65,9),Color("#a86e42"),6,"wood",false)
		toys.tblock(desk,Vector3(0,y,39),Vector3(w-10,56,6),Color("#ebd0a2"),4,"paper",false)

func make_bridge() -> void:
	kit.bridge_frame=toys.bridge_structure(objects)
	kit.decks=[]
	kit.water_refs=[]
	kit.plank_u=[-1.0,-1.0,-1.0]
	if toys.plank_water_mats.is_empty():toys.prepare_plank_materials()
	for i in 3:
		kit.decks.append(toys.plank(objects,L.WIDTHS[i]))
		# 每块木板正下方的柔和半透明水面倒影板（匹配精炼桥板厚度，复用常驻半透明材质，零运行期编译）
		var wm:=MeshInstance3D.new()
		wm.mesh=toys.rounded(Vector3(L.WIDTHS[i]*.94,8.0,50.0),4.0)
		wm.material_override=toys.plank_water_mats[i]
		wm.rotation.x=.62
		objects.add_child(wm)
		kit.water_refs.append(wm)
	# 首块待点虚影桥板角落的轻巧 3D 魔法小星尘（不占板面正中、绝不与已完成勋章混淆，复用常驻材质）
	kit.plank_beacon=toys.group(objects)
	var b_core:=MeshInstance3D.new()
	b_core.mesh=toys.ball_mesh()
	b_core.material_override=toys.plank_beacon_mat
	b_core.scale=Vector3(9.5,9.5,8.5)
	kit.plank_beacon.add_child(b_core)
	var b_glint:=MeshInstance3D.new()
	b_glint.mesh=toys.ball_mesh()
	b_glint.material_override=toys.craft_mat(Color("#fffdf0"),"brass_rich")
	b_glint.position=Vector3(0.0,0.0,7.2)
	b_glint.scale=Vector3(4.0,4.0,2.2)
	kit.plank_beacon.add_child(b_glint)
	for j in 4:
		var ang:float=float(j)*PI*.5
		var ray:=MeshInstance3D.new()
		ray.mesh=toys.ball_mesh()
		ray.material_override=toys.plank_beacon_mat
		ray.position=Vector3(cos(ang)*11.5,sin(ang)*11.5,1.0)
		ray.scale=Vector3(6.0,2.6,3.0)
		ray.rotation.z=ang
		kit.plank_beacon.add_child(ray)
	kit.mail=toys.letter(objects)
	kit.door=toys.mailbox(objects,Vector3.ZERO)
	place_box()

func make_gifts() -> void:
	kit.goods=[]
	for i in 4:kit.goods.append(toys.gift(objects,s.round_no))
	var box:=toys.group(objects,pos(647,487,-60))
	toys.tblock(box,Vector3.ZERO,Vector3(528,136,44),Color("#c94d3b"),20,"painted",false)
	toys.tblock(box,Vector3(0,9,15),Vector3(522,128,30),Color("#ff8e6e"),14,"painted",false)
	toys.tblock(box,Vector3(0,17,31),Vector3(496,106,10),Color("#fff4ce"),6,"paper",false)
	for j in 4:toys.toval(box,Vector3(-180+j*120,16,37),Vector3(50,45,3.5),Color("#edd09e"),"paper")
	toys.theart(box,Vector3(0,-47,43),23,Color("#ee3c60"),"gummy")
	toys.toval(box,Vector3(-7,-40,51),Vector3(5.0,3.0,2.2),Color("#fff7ec"),"gummy",.4)

func _append_actor_shadows(id:String,x:float,y:float,h:float,yaw:float,walk:float,actor_lift:float,hop_px:float) -> void:
	# 远行浮岛页爱心团子立于自带 3D 贴足影与草地影的石阶踏台上，跳过 2D 底层叠影避免重复压黑。
	if id=="heart" and kit.has("heart_terrace"):
		return
	var air:float=clampf(actor_lift+hop_px/maxf(h,1.0),0.0,.38)
	var grounding:float=clampf(1.0-air*1.85,.34,1.0)
	var contact:float=grounding*grounding
	var spread:float=1.0+air*.26
	var tight:float=1.0-air*.30
	var is_home:bool=host!=null and str(host.mode)=="home"
	# 顺应主光方向（左上暖阳 -> 右下微偏投影），地图高俯角与室内漫射略收窄偏移。
	var dir_x_k:float=.85 if background_id=="map" else (.82 if background_id in ["room","desk"] else 1.0)
	var dir_y_k:float=1.15 if background_id=="map" else 1.0
	if id=="sprout":
		if is_home:
			# 首页左上低角度晨阳：补足向右下方草坪延展的偏向落影，与邮局屋檐及灌木投影方向和浓度对齐。
			shadows.append([x+h*(.205+air*.20),y+h*(.042+air*.052),maxf(h*.225,48.0)*spread,maxf(h*.052,11.5)*spread,.28*grounding,true,1])
			shadows.append([x+h*(.092+air*.14),y+h*(.019+air*.036),maxf(h*.205,44.0)*spread,maxf(h*.050,11.0)*spread,.38*grounding,true,1])
			shadows.append([x+h*.024,y+h*.006,maxf(h*.122,26.0)*tight,maxf(h*.030,6.6)*tight,.34*grounding,true,2])
		else:
			# 1. 暖调偏向投影（表现身形与裙摆体量）
			shadows.append([x+h*(.084+air*.16)*dir_x_k,y+h*(.014+air*.042)*dir_y_k,maxf(h*.210,46.0)*spread,maxf(h*.048,10.5)*spread,.34*grounding,true,1])
			# 2. 脚周柔聚锚影（衔接双鞋与草地/地面）
			shadows.append([x+h*.018*dir_x_k,y+h*.004,maxf(h*.118,26.0)*tight,maxf(h*.028,6.2)*tight,.28*grounding,true,2])
		# 3. 双足鞋底紧贴 AO 接触核影
		if walk<.05:
			var step_x:float=h*.047*cos(yaw)
			var step_y:float=h*.009*sin(yaw)
			var foot_rx:float=maxf(h*(.048 if is_home else .046),9.5)*tight
			var foot_ry:float=maxf(h*(.018 if is_home else .016),3.6)*tight
			var foot_a:float=(.52 if is_home else .46)*contact
			var foot_dx:float=h*(.010 if is_home else .007)
			var foot_dy:float=1.2 if is_home else .8
			shadows.append([x-step_x+foot_dx,y+step_y+foot_dy,foot_rx,foot_ry,foot_a,true,3])
			shadows.append([x+step_x+foot_dx,y-step_y+foot_dy,foot_rx,foot_ry,foot_a,true,3])
		else:
			shadows.append([x+h*.010,y+.8,maxf(h*.082,18.0)*tight,maxf(h*.022,4.8)*tight,.36*contact,true,3])
	elif id=="heart":
		# 爱心团子全尺寸统一三层软影（覆盖邮局地图/复习等小尺寸），压实亮白双足消除贴纸悬浮感。
		if is_home:
			shadows.append([x+h*(.185+air*.18),y+h*(.040+air*.048),maxf(h*.255,34.0)*spread,maxf(h*.058,8.0)*spread,.25*grounding,true,1])
			shadows.append([x+h*(.084+air*.13),y+h*(.019+air*.038),maxf(h*.268,36.0)*spread,maxf(h*.060,8.2)*spread,.36*grounding,true,1])
			shadows.append([x+h*.020,y+h*.006,maxf(h*.165,22.0)*tight,maxf(h*.038,5.6)*tight,.34*grounding,true,2])
		else:
			shadows.append([x+h*(.076+air*.15)*dir_x_k,y+h*(.016+air*.042)*dir_y_k,maxf(h*.280,36.0)*spread,maxf(h*.060,8.2)*spread,.34*grounding,true,1])
			shadows.append([x+h*.015*dir_x_k,y+h*.004,maxf(h*.165,22.0)*tight,maxf(h*.036,5.4)*tight,.30*grounding,true,2])
		if walk<.05:
			var step_x:float=h*.056*cos(yaw)
			var step_y:float=h*.011*sin(yaw)
			var foot_rx:float=maxf(h*.064,9.0)*tight
			var foot_ry:float=maxf(h*.024,3.8)*tight
			var foot_a:float=(.52 if is_home else .48)*contact
			var foot_dx:float=h*(.009 if is_home else .006)
			var foot_dy:float=1.0 if is_home else .5
			shadows.append([x-step_x+foot_dx,y+step_y+foot_dy,foot_rx,foot_ry,foot_a,true,3])
			shadows.append([x+step_x+foot_dx,y-step_y+foot_dy,foot_rx,foot_ry,foot_a,true,3])
		else:
			shadows.append([x+h*.010,y+.8,maxf(h*.110,15.0)*tight,maxf(h*.028,4.4)*tight,.40*contact,true,3])
	else:
		# 花芽与云朵：按圆润体量与脚距补齐暖调偏向影、脚周锚影及双足接触核影。
		shadows.append([x+h*(.080+air*.16)*dir_x_k,y+h*(.016+air*.044)*dir_y_k,maxf(h*.295,40.0)*spread,maxf(h*.058,8.5)*spread,.34*grounding,true,1])
		shadows.append([x+h*.016*dir_x_k,y+h*.004,maxf(h*.175,24.0)*tight,maxf(h*.036,5.4)*tight,.28*grounding,true,2])
		if walk<.05:
			var span_k:float=.072 if id=="flower" else .082
			var step_x:float=h*span_k*cos(yaw)
			var step_y:float=h*.012*sin(yaw)
			var foot_rx:float=maxf(h*.068,10.0)*tight
			var foot_ry:float=maxf(h*.024,4.0)*tight
			var foot_a:float=.46*contact
			shadows.append([x-step_x+h*.006,y+step_y+.6,foot_rx,foot_ry,foot_a,true,3])
			shadows.append([x+step_x+h*.006,y-step_y+.6,foot_rx,foot_ry,foot_a,true,3])
		else:
			shadows.append([x+h*.010,y+.8,maxf(h*.130,18.0)*tight,maxf(h*.028,4.6)*tight,.38*contact,true,3])

func cast(id:String,x:float,y:float,h:float,yaw:=0.0,walk:=0.0,carrying:=false,hop_px:=0.0) -> void:
	var actor=actors[id]
	actor.mood="carry" if carrying else "idle"
	actor.place(Vector2(x,y),h,yaw,160.0+maxf(0,y-550)*.3)
	# 按页面上下文区分首页迎宾与学习/选字/配对/复习非指向陪伴，保持玩故事与携物庆祝原样。
	var pose_mode:String=""
	if not carrying:
		if host.mode=="home":
			pose_mode="home"
		elif host.mode=="voyage":
			match str(host.trip.page):
				"choose","review","play","read","trace","say":
					pose_mode="listen"
		elif host.mode=="lesson" and not host.reveal:
			match s.phase:
				"choose","read","trace","say":
					pose_mode="listen"
	actor.act(t,host.frame_time,host.audio.speaker==id,host.celebrating() or host.cheer>0,walk,motion,host.focus_x,pose_mode)
	_append_actor_shadows(id,x,y,h,yaw,walk,float(actor.lift),hop_px)
	was_active[id]=true

func render() -> void:
	motion=s.motion
	t=host.clock if motion else .0
	elapsed=host.elapsed
	var scene_id:String=host.mode+str(s.level)+s.phase+str(s.round_no)+host.movie_name
	if scene_id!=current_scene:rebuild()
	if warmup_root!=null and warmup_root.visible:
		if warmup_frames>0:warmup_frames-=1
		else:warmup_root.visible=false
	objects.visible=not (host.mode=="lesson" and s.phase=="prize" and not host.crossing())
	shadows.clear()
	was_active.clear()
	match host.mode:
		"voyage":host.trip.pose(self)
		"home":
			# 随背景 cover 缩放微调小芽站位与比例，留出左侧红邮筒与窗台呼吸缝，让挥手落在干净浅米墙面，并保留视线、跳动与点击热区。
			var cover_zoom:float=float(host.layout.cover.size.x)/1280.0
			var sprout_x:float=clampf(960.0+(cover_zoom-1.0)*224.0,960.0,1020.0)
			var sprout_y:float=660.0
			var sprout_h:float=492.0
			if warmup_root!=null and warmup_root.visible:
				warmup_root.position=pos(sprout_x,sprout_y-sprout_h*.36,-1400.0)
			cast("sprout",sprout_x,sprout_y,sprout_h,-.19)
			var buddy_h:=minf(239.0,128.0/maxf(.01,float(actors.heart.silhouette)))
			cast("heart",196,583,buddy_h,.23)
		"map":
			var stop:int=s.next_stop()
			var scale_m:Vector2=host.layout.map_rect.size/Vector2(1280.0,720.0)
			var off:Vector2=MAP_BUDDY[stop]*scale_m
			var p:Vector2=host.layout.site(stop)+off
			p.x=clampf(p.x,host.layout.safe.position.x+72.0,host.layout.safe.end.x-72.0)
			cast("heart",p.x,p.y,126,.18 if off.x<0 else -.18)
		"movie":
			if not host.clip_started:
				cast("flower",624,556,348,.09)
				cast("sprout",942,579,405,-.24)
		"album":cast("heart",145,316,224,.21)
		"lesson":lesson_view()
		"final":
			# 依据底栏主按钮顶边与顶部标题净空自适应角色站位与缩放，长屏手机下双脚与按钮保留清晰草地缝隙。
			var foot_s: float = float(host.layout.foot_shift)
			var top_y: float = float(host.layout.top_y)
			var cta_top: float = 646.0 + foot_s - 44.0
			var side_top: float = 650.0 + foot_s - 38.5
			var sprout_y: float = minf(593.0, cta_top - 32.0)
			var sprout_h: float = minf(459.0, maxf(392.0, sprout_y - (top_y + 53.0)))
			var k_f: float = sprout_h / 459.0
			var heart_y: float = minf(561.0, side_top - 48.0)
			var flower_y: float = minf(585.0, side_top - 44.0)
			var puff_y: float = minf(542.0, side_top - 64.0)
			cast("sprout", 661.0, sprout_y, sprout_h)
			cast("heart", 385.0, heart_y, 246.0 * k_f, 0.2)
			cast("flower", 914.0, flower_y, 232.0 * k_f, -0.27)
			cast("puff", 1123.0, puff_y, 173.0 * k_f, -0.25)
	for id in actors:
		if not was_active.has(id):actors[id].visible=false
	ground.queue_redraw()

func lesson_view() -> void:
	if s.phase=="play" or host.reveal:
		match s.level:
			0:window_view()
			1:desk_view()
			2:bridge_view()
			3:
				# 按顶底安全区自适应留出蓝天与草地净空，并将云朵视觉嘴中心锁定在 L.MOUTH 热区核心。
				var ui_top:float=float(host.layout.top_y)+26.0
				var ui_bot:float=658.0+float(host.layout.foot_shift)-26.0
				var puff_y:float=clampf(ui_bot-28.0,562.0,602.0)
				var max_puff_h:float=puff_y-(ui_top+48.0)
				var ideal_puff_h:float=(puff_y-365.0)/.476
				var puff_h:float=clampf(minf(ideal_puff_h,max_puff_h),426.0,476.0)
				cast("puff",650.0,puff_y,puff_h)
				# 爱心团子站至右侧平坦阳光草坪面向云朵陪伴，平衡左侧蓝顶小屋并消除宽屏右侧空洞。
				var right_ext:float=maxf(0.0,float(host.layout.safe.end.x)-1280.0)
				var heart_x:float=clampf(1048.0+right_ext*.42,1020.0,float(host.layout.safe.end.x)-140.0)
				cast("heart",heart_x,puff_y+12.0,216.0,-.32)
			4:gifts_view()
		return
	if s.phase=="prize" and s.level==2 and host.crossing():
		bridge_view()
		return
	if s.phase=="prize":
		cast("sprout",210,643,483,.16)
		cast(["heart","flower","puff","puff","heart"][s.level],1041,580,277,-.18)
		return
	if s.phase=="say":
		# 给中间的大字和底部的跟读动作留出空间，举例时由右边的伙伴回应；
		# 紧凑横屏随底栏按钮顶边自适应上提并微收身高，避免双脚紧贴或踩压底栏按钮。
		var btn_top: float = 641.0 + float(host.layout.foot_shift) - 38.5
		var foot_cap: float = btn_top - 30.0
		var sprout_y: float = minf(566.0, foot_cap)
		var sprout_lift: float = 566.0 - sprout_y
		var sprout_h: float = 408.0 - sprout_lift * 0.70
		var sprout_x: float = maxf(float(host.layout.safe.position.x) + 122.0, 213.0 - sprout_lift * 0.90)
		cast("sprout", sprout_x, sprout_y, sprout_h, 0.21)
		if s.level==0:
			var h0_y: float = minf(562.0, foot_cap)
			var h0_h: float = 204.0 - (562.0 - h0_y) * 0.42
			cast("heart", 954.0, h0_y, h0_h, -0.22)
			flutter(Vector2(952.0, 232.0), 0.78)
		elif s.level==1:
			var h1_y: float = minf(561.0, foot_cap)
			var h1_h: float = 211.0 - (561.0 - h1_y) * 0.42
			cast("heart", 1069.0, h1_y, h1_h, -0.26)
			for i in 2:
				kit.pins[i].scale=Vector3.ONE*.76
				kit.pins[i].position=pos(1059,173+i*88)
		elif s.level==2:
			cast("heart", 1122.0, minf(525.0, foot_cap), 182.0, -0.21)
			cast("flower", 935.0, 471.0, 208.0, -0.16)
		else:
			var p3_y: float = minf(534.0, foot_cap)
			var p3_h: float = 312.0 - (534.0 - p3_y) * 0.45
			cast("puff", 1055.0, p3_y, p3_h, -0.22)
		return
	if s.phase=="trace" and host.pending=="":
		cast("sprout",195,650,463,.16)
		cast("heart",1104,432,192,-.16)
	else:
		var guide:="flower" if s.level==2 and (host.mailing() or host.pending=="seal") else "heart"
		cast(guide if s.level!=4 else "puff",189,569,254,.18)
		cast("sprout",1106,644,489,-.19)

func flutter(p:Vector2,size:float) -> void:
	var fly=kit.butterfly
	fly.position=pos(p.x+sin(2*t)*32,p.y+sin(t*3)*15,435)
	fly.scale=Vector3.ONE*size
	fly.rotation.z=.12*sin(t*3)
	for i in 2:fly.get_child(i).rotation.y=(1 if i==0 else -1)*(.3+.57*sin(t*13))

func window_view() -> void:
	# 靠近木窗左侧并微转向窗闩方向，让角色手势与视线自然衔接红心推钮，同时开窗态绝不遮挡窗框与外景。
	cast("sprout",282.0,640.0,498.0,.25)
	var f:=smoothstep(.22,1.12,elapsed) if host.reveal else 0.0
	if not motion and host.reveal:f=1.0
	_update_shutters(f)
	var show_latch:bool=f<.12
	kit.bar.visible=show_latch
	if kit.has("bolt_track"):kit.bolt_track.visible=show_latch
	var slide_u:float=1.0 if host.reveal else host.bolt
	kit.bar.position.x=lerpf(-58.0,112.0,slide_u)
	if kit.has("bolt_goal") and show_latch:
		var g_pulse:float=1.0+(.14*sin(t*4.5) if motion else .08)
		kit.bolt_goal.scale=Vector3(10.5*g_pulse,10.5*g_pulse,6.5*g_pulse)
	kit.butterfly.visible=f>.44
	kit.paper.visible=f>.44
	var arriving:=smoothstep(.44,1.0,f) if kit.paper.visible else 0.0
	if kit.butterfly.visible:
		# 缩小蝴蝶与展开的 3D 信纸并拉开景深，避开右侧窗外红屋并补齐窗台投影层次。
		flutter(Vector2(lerpf(672,626,arriving),lerpf(240,192,arriving)),.30+.28*arriving)
		kit.butterfly.rotation.y=.24
		kit.butterfly.rotation.x=.08
		kit.paper.position=pos(lerpf(690,694,arriving),lerpf(268,312,arriving),lerpf(64,214,arriving))
		kit.paper.scale=Vector3.ONE*(.26+arriving*.56)
		kit.paper.rotation=Vector3(-.18,-.14,-.05)
	if kit.has("paper_shadow"):
		kit.paper_shadow.visible=arriving>.02
		if kit.paper_shadow.visible:
			var sc:=.5+.5*arriving
			kit.paper_shadow.scale=Vector3(sc,sc,1.0)
			(kit.paper_shadow.material_override as StandardMaterial3D).albedo_color=Color("#6a361a",.36*arriving)
	shadows.append([716,426,282,18,.18])

func desk_view() -> void:
	cast("flower",194,572,307,.23)
	var wind:=0.0 if not motion or host.reveal else sin(t*3.5)
	kit.mail.rotation.z=.025*wind
	kit.mail.rotation.x=.11+.08*wind
	shadows.append([675,439,231,30,.2])
	for i in 2:
		var attached:bool=(s.found & (1<<i))!=0
		var p:Vector2=L.SLOTS[i] if attached else L.CLIPS[i]
		if host.selected==i and host.dragging:p=host.pointer
		kit.pins[i].position=pos(p.x,p.y,128 if host.selected==i else 82)
		kit.pins[i].rotation.z=.0 if attached else (-.11 if i==0 else .1)
		kit.pins[i].scale=Vector3.ONE*(1.08 if host.selected==i else 1.0)
		if not attached:shadows.append([p.x+5,p.y+28,121 if i==0 else 167,14,.15])

func _style_plank(deck_idx:int,deck:Node3D,u:float,is_next:bool,pulse:float) -> void:
	# 未点亮木板统一为清透半透明水雾木影（当前建议首选板仅增极轻月白微光呼吸，绝不提前变暖棕/暖金与已点亮态撞色）；点亮后转为不透明暖阳蜂蜜实木。
	# 全程复用常驻材质并只改颜色/透明度/自发光参数，避免运行中新建材质或切换着色器变体。
	if toys.plank_fade_mats.is_empty():toys.prepare_plank_materials()
	var prev_u:float=kit.plank_u[deck_idx] if kit.has("plank_u") else -1.0
	var eff_u:float=1.0 if u>=.96 else clampf(u,0.0,1.0)
	var state_key:float=eff_u+(2.0+pulse*.1 if is_next and eff_u<.96 else 0.0)
	if prev_u>=0.0 and absf(state_key-prev_u)<.004:return
	if kit.has("plank_u"):kit.plank_u[deck_idx]=state_key
	var mats:Array
	if u>=.96:
		mats=toys.plank_solid_mats
	else:
		mats=toys.plank_fade_mats[deck_idx]
		for k in 5:
			var mat:StandardMaterial3D=mats[k]
			var lit_c:Color=toys.PLANK_LIT_COLORS[k]
			var col:Color
			var alpha:float
			var emit:float
			if is_next:
				var nxt_c:Color=toys.PLANK_NEXT_COLORS[k]
				col=nxt_c.lerp(lit_c,eff_u)
				var base_next_a:float=minf(.82,float(toys.PLANK_DIM_ALPHAS[k])+.05+.05*pulse)
				alpha=lerpf(base_next_a,float(toys.PLANK_LIT_ALPHAS[k]),eff_u)
				emit=(.01 if (k==2 or k==4) else (.06+.09*pulse+.10*eff_u))
			else:
				var dim_c:Color=toys.PLANK_DIM_COLORS[k]
				col=dim_c.lerp(lit_c,eff_u)
				alpha=lerpf(float(toys.PLANK_DIM_ALPHAS[k]),float(toys.PLANK_LIT_ALPHAS[k]),eff_u)
				emit=(.01 if (k==2 or k==4) else (.02+.12*eff_u))
			mat.albedo_color=Color(col.r,col.g,col.b,alpha)
			mat.emission=Color("#dff6f2").lerp(Color("#ffe48c"),eff_u) if is_next else col.lerp(Color("#d4eef0"),.20)
			mat.emission_energy_multiplier=emit
	if deck.get_child(0).material_override!=mats[0]:
		if deck.has_meta("plank_slots"):
			var slot_groups:Array=deck.get_meta("plank_slots")
			for k in mini(5,slot_groups.size()):
				var grp:Array=slot_groups[k]
				var m_override:StandardMaterial3D=mats[k]
				for inst_raw in grp:
					var inst:MeshInstance3D=inst_raw
					inst.material_override=m_override
		else:
			deck.get_child(0).material_override=mats[0]
			deck.get_child(1).material_override=mats[1]
			for idx in [2,4]:deck.get_child(idx).material_override=mats[2]
			for idx in [3,5]:deck.get_child(idx).material_override=mats[3]
			for idx in [6,7,8,9]:deck.get_child(idx).material_override=mats[4]

func bridge_view() -> void:
	var crossing:bool=s.phase=="prize" and host.crossing()
	var travel:=clampf((elapsed-.15)*1.55,0,5) if crossing else 0.0
	var landing:=.0
	if crossing and travel>.65 and travel<4.9:
		var late:=travel-floorf(travel)
		landing=sin(PI*clampf(late/.24,0,1)) if late<.24 else .0
	# 按河岸比例与顶底安全区动态对齐 3D 木桥南北岸桩与纵梁，确保底梁与双木桩在横屏手机与平板上均完整露出且不压底栏。
	var r_bounds:Rect2=host.layout.bounds
	var r_scale:float=host.layout.river_scale
	var top_bank_y:float=r_bounds.position.y+196.0*r_scale
	var bot_bank_y:float=r_bounds.end.y-160.0*r_scale
	var north_y:float=clampf(top_bank_y+12.0,float(host.layout.top_y)+72.0,L.DECKS[0].y-62.0)
	var foot_top_edge:float=648.0+float(host.layout.foot_shift)-26.0
	var south_min:float=L.DECKS[2].y+54.0
	var south_max:float=maxf(south_min,foot_top_edge-24.0)
	var south_pref:float=clampf(bot_bank_y-4.0,L.DECKS[2].y+60.0,L.DECKS[2].y+82.0)
	var south_y:float=clampf(south_pref,south_min,south_max)
	var mid_y:float=(north_y+south_y)*.5
	var span_y:float=maxf(280.0,south_y-north_y)
	if kit.has("bridge_frame"):
		var bf:Dictionary=kit.bridge_frame
		(bf.north_bank as Node3D).position=pos(650.0,north_y,-34.0)
		(bf.south_bank as Node3D).position=pos(650.0,south_y,-34.0)
		var st_node:Node3D=bf.stringers
		st_node.position=pos(650.0,mid_y,-44.0)
		st_node.scale=Vector3(1.0,span_y/360.0,1.0)
		(bf.mid_posts as Node3D).position=pos(650.0,L.DECKS[1].y,-62.0)
	# 岸边木桩、护岸基石、枕木与水际支桩的接地及水面暗部接触投影
	for side in [-1,1]:
		var sxf:float=float(side)
		var px:float=650.0+sxf*126.0
		shadows.append([px+5.0,north_y+24.0,34.0,12.0,.34,true])
		shadows.append([px+sxf*18.0,north_y+18.0,26.0,10.0,.28,true])
		shadows.append([px+5.0,south_y+19.0,32.0,10.5,.36,true])
		shadows.append([px+sxf*18.0,south_y+15.0,24.0,9.0,.30,true])
		# 中段水际支桩贴水深青接触暗影
		for py_m in [-56.0,56.0]:
			shadows.append([650.0+sxf*110.0+3.0,L.DECKS[1].y+float(py_m)+16.0,24.0,9.5,.34,true])
	shadows.append([654.0,north_y+20.0,162.0,18.0,.26,true])
	shadows.append([654.0,south_y+16.0,158.0,15.0,.28,true])
	var first_unlit:int=-1
	for i in 3:
		if (s.found & (1<<i))==0:
			first_unlit=i
			break
	var pulse:float=(sin(t*4.0)+1.0)*.5 if motion else .65
	for i in 3:
		var p:Vector2=L.DECKS[i]
		var u:float=float(host.floats[i])
		var is_next:bool=(s.phase=="play" and i==first_unlit)
		var deck:Node3D=kit.decks[i]
		var float_bob:float=(1.0-u)*(sin(t*2.5+float(i))*3.2 if motion else 0.0)
		var dy:float=p.y-4.0+6.0*(1.0-u)+float_bob
		deck.position=pos(p.x,dy,10.0)
		deck.rotation.x=.58+.10*u
		var pressure:=landing if floori(travel)==4-i else .0
		deck.position.y-=pressure*8
		deck.rotation.z=.014*pressure*(1 if i%2==0 else -1)
		_style_plank(i,deck,u,is_next,pulse)
		if kit.has("water_refs") and i<kit.water_refs.size():
			var wm:MeshInstance3D=kit.water_refs[i]
			wm.position=pos(p.x+4.0,dy+22.0,-90.0)
			var wmat:StandardMaterial3D=toys.plank_water_mats[i]
			var wa:float=lerpf(.22,.38,u)
			var wcol:Color=Color("#105462").lerp(Color("#6b461c"),u*.52)
			wmat.albedo_color=Color(wcol.r,wcol.g,wcol.b,wa)
			wmat.emission=Color("#b2f0ea") if is_next else Color("#1c6a78")
			wmat.emission_energy_multiplier=.05*pulse if is_next else .02
		# 桥板整体水面软影 + 压在左右纵梁上的紧实暗部接触影
		shadows.append([p.x+4.0,dy+26.0,float(L.WIDTHS[i])*.54,24.0,.14+.24*u])
		for sx_s in [-110.0,110.0]:
			shadows.append([p.x+float(sx_s)+3.0,dy+19.0,25.0,11.0,.20+.16*u,true])
	# 首块待点虚影木板左上角轻巧魔法星尘（不压板面中央，把中心让给清晰点击涟漪与小手）
	if kit.has("plank_beacon"):
		var show_beacon:bool=s.phase=="play" and first_unlit>=0
		kit.plank_beacon.visible=show_beacon
		if show_beacon:
			var bp:Vector2=L.DECKS[first_unlit]
			var bu:float=float(host.floats[first_unlit])
			var by:float=bp.y-4.0+6.0*(1.0-bu)-22.0-(sin(t*3.8)*4.0 if motion else 0.0)
			kit.plank_beacon.position=pos(bp.x-float(L.WIDTHS[first_unlit])*.36,by,74.0)
			var bsc:float=.82+.18*pulse
			kit.plank_beacon.scale=Vector3.ONE*bsc
			kit.plank_beacon.rotation.z=(t*.65 if motion else .0)
			toys.plank_beacon_mat.emission_energy_multiplier=.30+.24*pulse
	var x:=189.0
	var y:=662.0
	var h:=310.0
	var hop:=0.0
	var mail:=kit.mail as Node3D
	mail.visible=s.phase!="say"
	if crossing:
		var legs:=[Vector2(189,662),Vector2(485,621),Vector2(650,495),Vector2(650,384),Vector2(650,273),Vector2(702,host.layout.mailbox.y+97*host.layout.river_scale)]
		var k:=mini(4,int(travel))
		var where:Vector2=legs[k].lerp(legs[k+1],smoothstep(0,1,travel-k))
		hop=sin(smoothstep(.13,1,travel-k)*PI)
		x=where.x
		y=where.y
		h=lerpf(310,144,travel/5)
	cast("heart" if s.phase=="say" else "flower",x,y+landing*5,h,.24,hop,s.phase!="say",hop*66.0)
	if hop>0:actors.flower.position.y+=hop*66
	if landing>0:
		actors.flower.scale*=Vector3(1+.046*landing,1-.065*landing,1+.02*landing)
	var fly:=smoothstep(3.36,3.99,elapsed) if crossing else .0
	var inside:=smoothstep(3.98,4.17,elapsed) if crossing else .0
	kit.door.rotation.x=2.14*(smoothstep(3.07,3.65,elapsed)-smoothstep(4.12,4.46,elapsed)) if crossing else .0
	var slot:Vector2=host.layout.mailbox
	# 花芽怀抱 3D 立体信封：收精比例、顺人物朝向微倾展现厚度与光影，并贴合胸前手掌深度避免压死双臂。
	var actor_z:float=160.0+maxf(0.0,y-550.0)*.3
	var hold_z:float=actor_z+h*.34
	mail.position=pos(lerpf(x+h*.04,slot.x,fly),lerpf(y-h*.225-hop*66+landing*9,slot.y,fly)-sin(PI*fly)*56,lerpf(hold_z,65.0,inside))
	mail.rotation=Vector3(lerpf(-.16,1.15,fly),.22*(1.0-fly),lerpf(-.04,sin(PI*fly)*.3,fly))
	mail.scale=Vector3.ONE*maxf(.001,lerpf(h/470.0,.34,fly)*(1.0-inside*.55))
	mail.visible=mail.visible and inside<1
	# 按 river_banks 同源公式将爱心团子稳稳立于南岸右侧宽平鹅卵石顶面（避开陡峭青苔石边坡与前景花叶），并补实贴石接触影。
	var show_heart:bool=s.phase=="play"
	if show_heart:
		var bank_w:float=maxf(r_bounds.size.x,1280.0*r_scale)
		var hx:float=clampf(640.0+(938.0-640.0)*(bank_w/1280.0),host.layout.safe.position.x+110.0,host.layout.safe.end.x-120.0)
		var hy:float=r_bounds.end.y-(720.0-632.0)*r_scale
		var heart_h:float=206.0
		cast("heart",hx,hy,heart_h,-.28)
		# 在亮灰石面补实双足贴石接触 AO 与顺光落影，彻底消除贴图悬浮感。
		shadows.append([hx+16.0,hy+4.5,52.0,14.0,.28,true,1])
		shadows.append([hx+3.0,hy+2.0,36.0,10.5,.42,true,3])

func gifts_view() -> void:
	cast("puff",167,558,241,.21)
	cast("heart",1115,555,185,-.22)
	var slot:=0
	for i in 4:
		var taken:bool=s.gift_bits & (1<<i)!=0
		var p:=Vector2(391+i*170,277)
		if taken:
			p=Vector2(467+slot*120,471)
			slot+=1
		else:p.y+=sin(t*2+i)*6
		if host.dragging and host.selected==i:p=host.pointer
		kit.goods[i].position=pos(p.x,p.y,91)
		kit.goods[i].scale=Vector3.ONE*(.86 if taken else 1.18)
		if not taken:shadows.append([p.x,p.y+54,56,10,.19])

func _shadow_cast_tone() -> Color:
	# 按场景地貌返回暖调偏向投影基色（草坪用暖橄榄褐以贴合背景屋影，室内用暖焦糖褐，冷夜场景用柔冷影）。
	if background_id=="stream":
		return Color("#2f2d12")
	if background_id in ["village","meadow","map","land01","land05","land06","land08","land09","land10","land17","land18","land25"]:
		return Color("#322a0f")
	if background_id in ["room","desk","land02","land03","land04","land15","land21"]:
		return Color("#432716")
	if background_id=="land07":
		return Color("#1c2448")
	if background_id=="land14":
		return Color("#2c425e")
	if background_id=="land26":
		return Color("#381e2c")
	return Color("#3c2614")

func _shadow_contact_tone() -> Color:
	# 脚底与道具底座紧贴接触 AO 基色，比扩散影略深偏暖棕，确保扎实落地且绝不死黑。
	if background_id=="stream":
		return Color("#281f10")
	if background_id in ["village","meadow","map","land01","land05","land06","land08","land09","land10","land17","land18","land25"]:
		return Color("#2c1d10")
	if background_id in ["room","desk","land02","land03","land04","land15","land21"]:
		return Color("#321a0e")
	if background_id=="land07":
		return Color("#141a36")
	if background_id=="land14":
		return Color("#22344d")
	if background_id=="land26":
		return Color("#291521")
	return Color("#2f1c0f")

func _is_outdoor_horizon_bg() -> bool:
	if background_id in ["village","meadow"]:
		return true
	if background_id.begins_with("land"):
		return not (background_id in ["land02","land03","land04","land15","land21"])
	return false

func _draw_shadow_oval(cx:float,cy:float,rx:float,ry:float,tone:Color,alpha:float) -> void:
	if alpha<=.004 or rx<=.5 or ry<=.5:
		return
	ground.draw_texture_rect(shadow_tex,Rect2(cx-rx,cy-ry,rx*2.0,ry*2.0),false,Color(tone.r,tone.g,tone.b,alpha))

func draw_floor() -> void:
	if background_id=="stream":river_banks()
	if shadow_tex==null:return
	# 视频播放页不绘制地面投影层，避免无关图层残留。
	if host!=null and str(host.mode)=="movie" and host.clip_started:return
	var is_story:bool=str(kit.get("story_kind",""))=="story"
	if is_story:
		# 专门的 story_scene 舞台已独立使用 3D 角色与接触影，此处保持原 2D 底层绘制口径不干预。
		var story_tone:Color=Color("#14393b") if background_id=="stream" else Color("#382418")
		for e_raw in shadows:
			var e:Array=e_raw
			var cx:float=float(e[0])
			var cy:float=float(e[1])
			var rx:float=float(e[2])
			var ry:float=float(e[3])
			var alpha:float=float(e[4])
			if alpha<=.004 or rx<=.5 or ry<=.5:continue
			var single:bool=e.size()>5 and bool(e[5])
			if single:
				_draw_shadow_oval(cx,cy,rx*1.28,ry*1.28,story_tone,clampf(alpha,0.0,.75))
			else:
				_draw_shadow_oval(cx,cy,rx*1.28,ry*1.28,story_tone,clampf(alpha*1.15,0.0,.42))
				_draw_shadow_oval(cx,cy,rx*.68,ry*.68,story_tone,clampf(alpha*.85,0.0,.32))
		ground.draw_set_transform(Vector2.ZERO)
		return
	var cast_tone:Color=_shadow_cast_tone()
	var contact_tone:Color=_shadow_contact_tone()
	var mid_tone:Color=cast_tone.lerp(contact_tone,.45)
	var water_tone:Color=Color("#0f434a")
	var outdoor_horizon:bool=_is_outdoor_horizon_bg()
	var stream_top:float=0.0
	var stream_bot:float=0.0
	if background_id=="stream" and host!=null and host.layout!=null:
		var r_b:Rect2=host.layout.bounds
		var r_s:float=float(host.layout.river_scale)
		stream_top=r_b.position.y+196.0*r_s
		stream_bot=r_b.end.y-160.0*r_s
	for e_raw in shadows:
		var e:Array=e_raw
		var cx:float=float(e[0])
		var cy:float=float(e[1])
		var rx:float=float(e[2])
		var ry:float=float(e[3])
		var alpha:float=float(e[4])
		if alpha<=.004 or rx<=.5 or ry<=.5:continue
		var single:bool=e.size()>5 and bool(e[5])
		var kind:int=int(e[6]) if e.size()>6 else 0
		if kind==1:
			_draw_shadow_oval(cx,cy,rx*1.26,ry*1.26,cast_tone,clampf(alpha,0.0,.44))
		elif kind==2:
			_draw_shadow_oval(cx,cy,rx*1.22,ry*1.22,mid_tone,clampf(alpha,0.0,.40))
		elif kind==3:
			_draw_shadow_oval(cx,cy,rx*1.16,ry*1.16,contact_tone,clampf(alpha,0.0,.54))
		elif single:
			# 邮筒、学习机关与导航底座的外部双层落地影：外层顺左上主光微偏增暖，内核压实接触面。
			var on_water:bool=background_id=="stream" and cy>stream_top+28.0 and cy<stream_bot-10.0
			if alpha<=.23:
				var dir_dx:float=clampf(rx*.06,3.0,16.0)
				var dir_dy:float=clampf(ry*.12,1.5,4.0)
				_draw_shadow_oval(cx+dir_dx,cy+dir_dy,rx*1.32,ry*1.30,water_tone if on_water else cast_tone,clampf(alpha*1.30,0.0,.36))
			else:
				var core_dx:float=clampf(rx*.02,1.0,5.0)
				_draw_shadow_oval(cx+core_dx,cy+1.0,rx*1.24,ry*1.22,water_tone if on_water else contact_tone,clampf(alpha*1.18,0.0,.52))
		else:
			# 桥板水影保持清透水色；户外高空/远山带漂浮件克制衰减，避免天空与远景出现伪影。
			if background_id=="stream":
				_draw_shadow_oval(cx,cy,rx*1.28,ry*1.28,water_tone,clampf(alpha*1.12,0.0,.40))
				_draw_shadow_oval(cx,cy,rx*.68,ry*.68,water_tone,clampf(alpha*.80,0.0,.30))
			else:
				var air_att:float=.35 if (outdoor_horizon and cy<320.0) else 1.0
				var eff_a:float=alpha*air_att
				var dir_dx:float=clampf(rx*.09,3.0,14.0)
				var dir_dy:float=clampf(ry*.14,1.0,4.0)
				_draw_shadow_oval(cx+dir_dx,cy+dir_dy,rx*1.32,ry*1.30,cast_tone,clampf(eff_a*1.12,0.0,.36))
				_draw_shadow_oval(cx+1.5,cy+.5,rx*.78,ry*.74,contact_tone,clampf(eff_a*1.05,0.0,.40))
	ground.draw_set_transform(Vector2.ZERO)
	if not kit.has("decks") or (s.phase=="prize" and not host.crossing()):return
	for i in 3:
		var p:Vector2=L.DECKS[i]
		var lit:bool=(s.found & (1<<i))!=0
		var wave:=fmod(t*.58+i*.33,1.0)
		ground.draw_set_transform(p+Vector2(0,18),0,Vector2(1,.20))
		var col:=Color(1,.96,.74,.58*(1-wave)) if lit else Color(.82,.98,.99,.34*(1-wave))
		ground.draw_arc(Vector2.ZERO,L.WIDTHS[i]*.51+wave*46,.12,6.14,64,col,3.6 if lit else 2.6,true)
	# 水际支桩柔和涟漪（强化木桥入水真实感）
	for side in [-1,1]:
		for py in [L.DECKS[1].y-56.0,L.DECKS[1].y+56.0]:
			var pw:=fmod(t*.46+(0.0 if side<0 else .5),1.0)
			ground.draw_set_transform(Vector2(650.0+float(side)*110.0,py+14.0),0,Vector2(1,.28))
			ground.draw_arc(Vector2.ZERO,20.0+pw*22.0,.1,6.18,24,Color(.88,.99,1.0,.32*(1.0-pw)),2.4,true)
	ground.draw_set_transform(Vector2.ZERO)
