extends Control
## 二维场景中的独立三维舞台。同时兼容原版顶点色分件模型与 PBR/骨骼动画 GLB 模型。

const SUGAR=preload("res://src/sugar.gdshader")
const HAIR=[Color("6d3540"),Color("793d86"),Color("d57a32"),Color("353c59")]
const DRESS=[Color("32afab"),Color("ed5d81"),Color("8e74ca"),Color("efac41"),Color("408ad2"),Color("c95896")]
const ANIM_MAP={
	"idle":["idle","human_000025","human_000093","human_000090"],
	"walk":["walk","walking","human_000089","human_000088"],
	"cheer":["cheer","joyful_jump","human_000030"],
	"dance":["dance","human_000114"]
}

var vp: SubViewport
var pose: Node3D
var root_3d: Node3D
var rig := {}
var dyes := {}
var pbr_mode := false
var anim_player: AnimationPlayer
var anim_clips := {}
var active_clip := ""
var actor_id := ""
var clock:=0.0
var look:=0.0
var spin:=0.0
var angle:=0.0
var walking:=false
var reduced:=false
var intro:=0.0
var dance:=0.0
var floating := false
var idle := true
var blinking := true
var render_time := 0.0
var spin_allowed:=false
var start_x:=0.0
var start_angle:=0.0
var dragging:=false
var gear: Array=[0,0,0,0]
var view: TextureRect
var shade_tick:=0

func _model_path(id:String) -> String:
	return "res://assets/models/" + id + ".glb"

func _setup_pbr_lighting() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.95, 0.93, 1.0)
	sky_mat.sky_horizon_color = Color(1.0, 0.96, 0.95)
	sky_mat.ground_bottom_color = Color(0.92, 0.88, 0.94)
	sky_mat.ground_horizon_color = Color(0.99, 0.95, 0.96)
	sky_mat.energy_multiplier = 0.85
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.58
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	vp.add_child(world_env)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.97, 0.94)
	key.light_energy = 0.76
	key.shadow_enabled = false
	key.look_at_from_position(Vector3(-2.6, 4.2, 3.8), Vector3(0.0, 1.2, 0.0), Vector3.UP)
	vp.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.95, 0.95, 1.0)
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	fill.look_at_from_position(Vector3(3.0, 2.2, 2.4), Vector3(0.0, 1.2, 0.0), Vector3.UP)
	vp.add_child(fill)

func _bind_animations() -> void:
	anim_clips.clear()
	active_clip = ""
	var players := root_3d.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	anim_player = players[0] as AnimationPlayer
	if anim_player == null:
		return
	var available := anim_player.get_animation_list()
	for slot in ANIM_MAP.keys():
		var candidates: Array = ANIM_MAP[slot]
		for cand in candidates:
			for anim_name in available:
				if anim_name == cand or anim_name.ends_with("/" + cand) or anim_name.to_lower().contains(cand):
					anim_clips[slot] = anim_name
					break
			if anim_clips.has(slot):
				break
	if not anim_clips.has("idle") and available.size() > 0:
		anim_clips["idle"] = available[0]
	for slot in ["idle", "walk", "dance"]:
		if anim_clips.has(slot):
			var anim_res: Animation = anim_player.get_animation(anim_clips[slot])
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR

func _play_clip(slot: String, blend := 0.18) -> void:
	if anim_player == null or not anim_clips.has(slot):
		return
	var target: String = anim_clips[slot]
	if active_clip == target and anim_player.is_playing():
		return
	active_clip = target
	anim_player.play(target, blend)

func setup(id: String, clothes: Array, quiet: bool, factor: float = 1.0) -> void:
	actor_id=id
	mouse_filter=MOUSE_FILTER_IGNORE
	reduced=quiet
	floating=id in ["bird","robot"]
	clock=float(abs(id.hash()%300))*.01
	vp=SubViewport.new()
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.size=Vector2i(maxi(80,int(size.x*factor)),maxi(80,int(size.y*factor)))
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	vp.msaa_3d=Viewport.MSAA_2X if size.y>=380 else Viewport.MSAA_DISABLED
	add_child(vp)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	var main:=id=="courier"
	camera.size=maxf(4.10 if main else 2.34, (2.00 if main else 1.64)*float(vp.size.y)/vp.size.x)
	camera.position=Vector3(0,1.89 if main else 1.03,7.0)
	vp.add_child(camera)
	camera.current=true
	pose=Node3D.new()
	vp.add_child(pose)
	var model=load(_model_path(actor_id))
	if not model is PackedScene:
		push_error("缺少模型 "+actor_id)
		return
	root_3d=model.instantiate()
	pose.add_child(root_3d)
	var meshes := root_3d.find_children("*","MeshInstance3D",true,false)
	var has_vertex_color := false
	for part in meshes:
		var mi := part as MeshInstance3D
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var arr := mi.mesh.surface_get_arrays(0)
			if arr.size() > Mesh.ARRAY_COLOR and arr[Mesh.ARRAY_COLOR] != null:
				has_vertex_color = true
				break
	pbr_mode = not has_vertex_color
	if pbr_mode:
		_setup_pbr_lighting()
		for part in meshes:
			var mi := part as MeshInstance3D
			if mi != null:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bind_animations()
		_play_clip("idle", 0.0)
	else:
		for part in meshes:
			var parent=part.get_parent()
			var key=String(parent.name)
			rig[key]=parent
			var material:=ShaderMaterial.new()
			material.shader=SUGAR
			material.set_shader_parameter("gloss",.16 if key in ["Eyes","PinFlower","PinButterfly"] else (.045 if key=="Head" else .075))
			dyes[key]=material
			part.material_override=material
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view=TextureRect.new()
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.mouse_filter=MOUSE_FILTER_IGNORE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 视口的抗锯齿边缘已经按透明度预乘，合成时保持相同约定。
	var canvas_mat:=CanvasItemMaterial.new()
	canvas_mat.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	view.material=canvas_mat
	view.texture=vp.get_texture()
	add_child(view)
	apply(clothes)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_animate(0.0)
	queue_redraw()

func make_turnable() -> void:
	spin_allowed=true
	mouse_filter=MOUSE_FILTER_STOP

func apply(clothes: Array) -> void:
	gear=clothes.duplicate()
	if actor_id!="courier" or pbr_mode or not rig.has("Outfit0"): return
	for i in 6:
		rig["Outfit"+str(i)].visible=i==int(gear[0])
	for i in 5:
		rig["Hat"+str(i)].visible=i==int(gear[1])
	rig.PinFlower.visible=gear[3]==0
	rig.PinButterfly.visible=gear[3]==1
	var c:Color=HAIR[int(gear[2])].srgb_to_linear()
	dyes.Hair.set_shader_parameter("dye",Vector3(c.r,c.g,c.b))
	dyes.Hair.set_shader_parameter("tint_strength",.9 if gear[2]>0 else .0)
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE

func _gui_input(event: InputEvent) -> void:
	if not spin_allowed:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging=event.pressed
		if dragging:
			start_x=event.position.x
			start_angle=angle
		elif absf(event.position.x-start_x)<12:
			turn()
		accept_event()
	if dragging and event is InputEventMouseMotion:
		angle=start_angle+(event.position.x-start_x)/size.x*TAU
		accept_event()

func turn() -> void:
	if reduced:
		angle=wrapf(angle+PI/2,-PI,PI)
	else:
		spin=TAU
		angle=0
		dance=1.0

func hello() -> void:
	angle=0
	dance=1.32

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(vp) or root_3d==null:return
	# 同屏多人时降低空闲更新频率，移动、换装时优先保证交互。
	render_time+=dt
	var fps:=15.0 if size.y<285 else 30.0
	if walking or spin>.01 or dragging: fps=48.0
	if render_time<1.0/fps:return
	_animate(minf(render_time,.13))
	render_time=0.0

func _animate(dt: float) -> void:
	var soft:=.62 if reduced else 1.
	clock+=dt
	dance=maxf(0.,dance-dt)
	spin=maxf(0.,spin-dt*5.5)
	var t:=clock*2.71
	var swing:=sin(clock*11.0) if walking else 0.
	var cheer:=sin(dance*PI/1.35) if dance>0 else 0.
	if pbr_mode:
		if anim_player != null:
			pose.position.y = 0.0
			pose.scale = Vector3.ONE
			pose.rotation.y = look + angle + TAU * smoothstep(0.0, TAU, spin)
			pose.rotation.z = 0.0
			if walking and anim_clips.has("walk"):
				_play_clip("walk")
			elif dance > 0.05 and spin <= 0.01 and anim_clips.has("cheer"):
				_play_clip("cheer")
			elif spin > 0.01 and anim_clips.has("dance"):
				_play_clip("dance")
			else:
				_play_clip("idle")
		else:
			# Q版静态低模伙伴采用柔和飘浮与弹性挤压拉伸，避免大头短肢绑骨畸变。
			var hop := soft * (.022 * sin(t) + .058 * absf(swing) + .115 * cheer)
			if floating: hop += .10 + soft * .078 * sin(t * 1.42)
			pose.position.y = hop
			pose.rotation.y = look + angle + sin(t * .58) * .085 * soft + TAU * smoothstep(0.0, TAU, spin)
			pose.rotation.z = .042 * sin(t * .92) * soft + .065 * swing + .09 * sin(t * 3.8) * cheer
			var stretch := 1.0 + (.032 * sin(t * 1.42) * soft + .085 * cheer)
			var squash := 1.0 / sqrt(maxf(0.85, stretch))
			pose.scale = Vector3(squash, stretch, squash)
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	var bounce:=soft*(.018*sin(t)+.054*absf(swing)+.068*cheer)
	if floating:bounce+=.10+soft*.073*sin(t*1.42)
	pose.position.y=bounce
	pose.rotation.y=look+angle+sin(t*.5)*.039*soft+TAU*smoothstep(0,TAU,spin)
	pose.rotation.z=.016*sin(t)*soft+.034*swing
	var body:Node3D=rig.Torso
	body.rotation.z=.018*soft*sin(t*.51)
	body.rotation.y=-.074*swing
	rig.Head.rotation=Vector3(.017*sin(t+1)*soft,-.061*soft*sin(t*.62),.041*sin(.66*t+.4)*soft)
	if blinking:
		var blink:=fposmod(clock,3.71)
		rig.Eyes.scale.y=clampf(absf(blink-.11)*10.,.09,1.)
	var free:=.068*(sin(t*1.4)+.65)*soft
	var wave:float=1.12*cheer
	if floating:free+=.36+.22*sin(t*3.4)*soft
	rig.ArmL.rotation.z=-free-(1.22+.15*sin(t*6.0))*wave
	rig.ArmR.rotation.z=free+.20*wave
	rig.ArmL.rotation.x=.45*swing
	rig.ArmR.rotation.x=-.45*swing
	rig.LegL.rotation.x=-.62*swing
	rig.LegR.rotation.x=.62*swing
	if actor_id=="courier":
		rig["Outfit"+str(int(gear[0]))].rotation.y=.025*soft*sin(t-1)+.075*swing
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE

func _draw() -> void:
	# 接地椭圆独立于三维视口，透明边缘与场景自然相接。
	var is_human:=actor_id=="courier"
	var radius:=size.x*(.28 if is_human else .32)
	draw_set_transform(Vector2(size.x*.5,size.y*(.954 if is_human else .928)),0,Vector2(1,.219))
	for j in 10:
		draw_circle(Vector2.ZERO,radius*(1.-.059*j),Color(.26,.10,.24,.023))
	draw_set_transform(Vector2.ZERO)
