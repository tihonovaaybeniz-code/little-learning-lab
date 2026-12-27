extends Node3D
## 把邮局和绘本的跨页动作映射到统一的关节与材质，对外保持相同的站位接口。
const Grove = preload("res://src/grove.gd")
var body := Grove.new()
var key: String
var model_id: String
var current_look := ""
var silhouette: float
var basis_rest: Dictionary = {}
var base_height := 1.0
var mood:="idle"
var glow:=0.0
var face:=0.0
var focus:=0.0
var lift:=0.0
var home:=Vector2.ZERO
var extent:=0.0
var flight:=0.0
var cycle:=0.0
var last_pose:Dictionary={}
var story_look_x:float=0.0
var story_look_y:float=0.0
var story_pos:Vector2=Vector2.ZERO
var story_group:int=-999
var story_last_step:int=-999
var story_step_pulse:float=0.0
var _env_story_active := false
var _tint := Color.WHITE
var _shadow_host:Node3D=null
var _shadow_group:Node3D=null
var _shadow_meshes:Array[MeshInstance3D]=[]
var _shadow_mats:Array[StandardMaterial3D]=[]

func prepare(actor:String, model:String="") -> void:
	key = actor
	model_id = actor if model.is_empty() else model
	silhouette = .29 if key=="sprout" else .40
	add_child(body)
	dress(model_id, [])

func dress(look:String, _palette:Array) -> void:
	if look == current_look:
		return
	current_look = look
	body.make(look, key == "sprout")
	basis_rest = body.joints
	body.illumination(_tint)
	last_pose.clear()

func reset_story_lighting() -> void:
	_env_story_active = false
	_tint = Color.WHITE
	body.illumination(_tint)
	if is_instance_valid(_shadow_group):
		_shadow_group.visible = false

func apply_story_lighting(env_mood:String, _side_dir:Vector3, side_color:Color,
		side_energy:float, dt:float, move:bool, _host_root:Node3D=null, _stage_side:float=0.0) -> void:
	# 受场景灯光影响之外只施加轻微的漫反射色温，离开故事页立刻清除。
	var night := env_mood.contains("night") or env_mood.contains("moon")
	var ambient := Color("b5d2ff") if night else Color.WHITE
	var target := ambient.lerp(side_color,clampf(.23*side_energy,0,.29))
	var mix := 1.0 - exp(-dt*8.0) if move and _env_story_active else 1.0
	_tint = _tint.lerp(target,mix)
	body.illumination(_tint)
	_env_story_active = true

func sync_story_ground_shadow(host_root:Node3D,shadow_tex:Texture2D,quad_mesh:Mesh,shadow_color:Color,layers_spec:Array,depth_z:float) -> void:
	if host_root==null or not is_instance_valid(host_root) or shadow_tex==null or quad_mesh==null:
		return
	if _shadow_host!=host_root or _shadow_group==null or not is_instance_valid(_shadow_group) or _shadow_meshes.size()!=4 or _shadow_mats.size()!=3:
		if _shadow_group!=null and is_instance_valid(_shadow_group):
			_shadow_group.queue_free()
		_shadow_host=host_root
		_shadow_meshes.clear()
		_shadow_mats.clear()
		_shadow_group=Node3D.new()
		_shadow_group.name="actor_gshadow_"+key
		host_root.add_child(_shadow_group)
		# 3 份材质（宽扩散影/中锚影/双足芯影共用）与宿主接触影着色器配置完全一致，零新增变体。
		for mi_idx:int in range(3):
			var smat:StandardMaterial3D=StandardMaterial3D.new()
			smat.albedo_texture=shadow_tex
			smat.albedo_color=Color(shadow_color.r,shadow_color.g,shadow_color.b,0.24)
			smat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			smat.cull_mode=BaseMaterial3D.CULL_DISABLED
			smat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
			smat.render_priority=-2
			_shadow_mats.append(smat)
		for q_idx:int in range(4):
			var smi:MeshInstance3D=MeshInstance3D.new()
			smi.mesh=quad_mesh
			var mat_i:int=q_idx if q_idx<2 else 2
			smi.material_override=_shadow_mats[mat_i]
			smi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_shadow_group.add_child(smi)
			_shadow_meshes.append(smi)
	_shadow_group.visible=visible
	if not visible:
		return
	var foot_mat_done:bool=false
	for idx:int in range(4):
		var smi:MeshInstance3D=_shadow_meshes[idx]
		if idx>=layers_spec.size():
			smi.visible=false
			continue
		var spec:Array=layers_spec[idx]
		var cx:float=float(spec[0])
		var cy:float=float(spec[1])
		var rx:float=float(spec[2])
		var ry:float=float(spec[3])
		var alpha:float=clampf(float(spec[4]),0.0,0.78)
		if alpha<=0.004 or rx<=0.5 or ry<=0.5:
			smi.visible=false
			continue
		smi.visible=true
		smi.position=Vector3(cx,720.0-cy,depth_z+float(idx)*0.12)
		smi.scale=Vector3(rx*2.56,ry*2.56,1.0)
		var mat_idx:int=idx if idx<2 else 2
		if mat_idx<2 or not foot_mat_done:
			if mat_idx==2:
				foot_mat_done=true
			var smat:StandardMaterial3D=_shadow_mats[mat_idx]
			var next_c:Color=Color(shadow_color.r,shadow_color.g,shadow_color.b,alpha)
			var cur_c:Color=smat.albedo_color
			if absf(cur_c.r-next_c.r)+absf(cur_c.g-next_c.g)+absf(cur_c.b-next_c.b)+absf(cur_c.a-next_c.a)>0.004:
				smat.albedo_color=next_c

func place(p:Vector2,height:float,yaw:=0.0,depth:=150.0) -> void:
	visible=true
	home=p
	extent=height
	position=Vector3(p.x,720-p.y,depth)
	scale=Vector3.ONE*(height/base_height)
	rotation.y=yaw

func pose(bone:String, rx:=0.0, ry:=0.0, rz:=0.0) -> void:
	if not basis_rest.has(bone):
		return
	var joint := Vector3(rx, ry, rz)
	if bone=="Head":
		joint = joint.clamp(Vector3(-.29,-.42,-.22),Vector3(.29,.42,.22))
	elif bone=="Spine":
		joint = joint.clamp(Vector3(-.16,-.26,-.16),Vector3(.16,.26,.16))
	elif bone.ends_with("Arm"):
		joint = joint.clamp(Vector3(-1.28,-.92,-.96),Vector3(.50,.92,.96))
	last_pose[bone] = joint
	body.turn(bone, joint)

func pose_add(bone:String,drx:=0.0,dry:=0.0,drz:=0.0) -> void:
	if not basis_rest.has(bone):return
	var prev:Vector3=last_pose.get(bone,Vector3.ZERO)
	pose(bone,prev.x+drx,prev.y+dry,prev.z+drz)

func smooth_story_pos(target:Vector2,group_id:int,dt:float,move:bool) -> Vector2:
	if story_group!=group_id or not move or story_pos.distance_to(target)>220.0:
		story_group=group_id
		story_pos=target
		story_last_step=-999
		story_step_pulse=0.0
		return story_pos
	var rate:float=clampf(dt*6.5,0.0,1.0)
	story_pos=story_pos.lerp(target,rate)
	return story_pos

func smooth_story_look(tx:float,ty:float,dt:float,move:bool) -> Vector2:
	var cx:float=clampf(tx,-1.0,1.0)
	var cy:float=clampf(ty,-1.0,1.0)
	if not move:
		story_look_x=cx
		story_look_y=cy
		return Vector2(story_look_x,story_look_y)
	var rate:float=clampf(dt*5.5,0.0,1.0)
	story_look_x=lerpf(story_look_x,cx,rate)
	story_look_y=lerpf(story_look_y,cy,rate)
	return Vector2(story_look_x,story_look_y)

func tick_story_step(step_id:int,dt:float,move:bool) -> float:
	if story_last_step!=step_id:
		var was_init:bool=story_last_step==-999
		story_last_step=step_id
		story_step_pulse=0.0 if (was_init or not move) else 1.0
	elif story_step_pulse>0.0:
		story_step_pulse=maxf(0.0,story_step_pulse-dt*1.15)
	return story_step_pulse

func apply_story_squash(stretch_y:float) -> void:
	var sy:float=clampf(1.0+stretch_y,0.94,1.06)
	var sxz:float=clampf(1.0-stretch_y*0.52,0.96,1.04)
	scale=Vector3(scale.x*sxz,scale.y*sy,scale.z*sxz)

func expression(name_:String, weight:float) -> void:
	body.express(name_, weight)

func act(t:float,dt:float,talking:bool,celebrate:bool,walking:float,move:bool,focus_x:float,pose_mode:String="") -> void:
	# 切离故事舞台后立刻零延迟还原默认日间角色光照，防止夜景/黄昏色温泄漏到其它页面。
	if _env_story_active:
		var parent_n:Node=get_parent()
		var kit_raw:Variant=parent_n.get("kit") if parent_n!=null else null
		var in_story:bool=(kit_raw is Dictionary) and str((kit_raw as Dictionary).get("story_kind",""))=="story"
		if not in_story:
			reset_story_lighting()
	var small:=key!="sprout"
	var spirit:=small
	var closeup:=key=="puff" and extent>420.0
	var breathe:=sin(t*2.15) if move else 0.0
	var sway:=sin(t*2.15-.55) if move else 0.0
	var breeze:=sin(t*1.45+.4) if move else 0.0
	var happy:=1.0 if celebrate else 0.0
	glow=move_toward(glow,happy,dt*4)
	face=move_toward(face,1.0 if talking else .0,dt*6)
	focus=move_toward(focus,clampf((focus_x-home.x)/500.0,-1,1),dt*4)
	var pace:=sin(t*13.0)*walking
	var wave:=sin(t*6.8) if move else 0.0
	var nod:=sin(t*5.4) if move else 0.0
	var greeting:=maxf(glow,face*.56)
	var reach:=1.0 if mood=="carry" else 0.0
	var walk_mix:=clampf(walking,0.0,1.0)
	var rest_mix:=(1.0-reach)*(1.0-walk_mix)
	var inward:=0.0 if closeup else clampf((home.x-640.0)/260.0,-1.0,1.0)
	var is_home:bool=(pose_mode=="home") and (not small) and reach<0.01 and walk_mix<0.01
	var is_listen:bool=(pose_mode=="listen") and reach<0.01 and walk_mix<0.01
	var calm:float=1.0-glow
	var spirit_joy:float=sin(t*4.4) if (spirit and move) else 0.0
	var spirit_hop_wave:float=absf(sin(t*6.2)) if (spirit and move) else 0.0
	var spine_rx:float=(.032*rest_mix if not small else 0.0)-(.012 if closeup else .020)*breathe+(.030+.022*spirit_hop_wave if spirit else .052)*glow
	var spine_ry:float=(.030 if closeup else (.060 if not small else .048))*focus+(.052*glow*spirit_joy if spirit else 0.0)
	var spine_rz:float=(-.020*inward*rest_mix if not small else 0.0)+(.016 if closeup else .022)*breathe+(.055*glow*spirit_joy if spirit else 0.0)
	var head_rx:float=(.042*rest_mix if not small else (0.0 if closeup else .014*rest_mix))+(.018 if closeup else .028)*sway+.032*face*nod-(.062-.038*spirit_hop_wave if spirit else .034)*glow
	var head_ry:float=(.08 if closeup else (.15 if not small else .12))*focus+(.055*glow*spirit_joy if spirit else 0.0)
	var head_rz:float=(0.0 if closeup else (.068 if not small else .032)*inward*rest_mix*(1.0-.45*face+.30*glow))+(.020 if closeup else .028)*sway+((.110*spirit_joy if move else .075*inward)*glow if spirit else 0.0)
	if is_home:
		# 首页柔和回正看向孩子并微倾歪头，打破对称站姿。
		var home_focus:float=focus+0.67
		spine_rx=0.026-0.018*breathe+0.052*glow
		spine_ry=0.055+0.020*home_focus
		spine_rz=-0.025*inward+0.018*breathe
		head_rx=0.022+0.022*sway+0.032*face*nod-0.030*glow
		head_ry=0.135+0.075*home_focus
		head_rz=0.072*inward*(1.0-0.22*face)+0.022*sway
	elif is_listen and not small:
		# 学习/找字/配对/复习态改用亲切侧头与温和点头聆听，说话与待机皆无指向暗示。
		spine_rx=(0.036+0.016*face)*calm-0.018*breathe+0.052*glow
		spine_ry=0.052*focus
		spine_rz=-0.024*inward*calm+0.018*breathe
		head_rx=0.036*calm+0.024*sway+(0.016+0.036*nod)*face*calm-0.034*glow
		head_ry=0.13*focus
		head_rz=inward*(0.088+0.032*face)*calm+0.026*sway
	elif is_listen and small and not closeup:
		head_rx+=0.016*face*calm
		head_rz+=0.030*inward*face*calm
	pose("Spine",spine_rx,spine_ry,spine_rz)
	pose("Head",head_rx,head_ry,head_rz)
	var greet_wave:float=sin(t*4.4) if move else 0.0
	var speak_pulse:float=(0.5+0.5*sin(t*4.2))*face if move else 0.35*face
	for side:int in [-1,1]:
		var prefix:String="Left" if side==1 else "Right"
		var near_hand:bool=side==1 if home.x<640 else side==-1
		var salutation:float=(glow if is_listen else greeting) if near_hand else glow*(.62 if not small else .70)
		var hold:=reach*(1.04 if key=="flower" else .58)
		if is_home:
			if near_hand:
				# 首页近景侧手柔和屈肘抬高打招呼，避开邮筒并远离标题。
				var talk_boost:float=maxf(glow,face*0.45)
				var wave_amp:float=0.045+0.040*talk_boost
				var lift_h:float=0.54+0.06*talk_boost+0.028*sway+greet_wave*0.035
				pose(prefix+"Arm",-0.26-0.04*talk_boost,-side*(0.34+0.04*talk_boost),side*lift_h)
				pose(prefix+"ForeArm",-0.78-0.08*talk_boost+0.04*sway,-side*0.20,side*(0.64+0.04*talk_boost+greet_wave*wave_amp))
				pose(prefix+"Hand",-0.05,-side*0.06,side*(0.08+greet_wave*(0.09+0.08*talk_boost)))
			else:
				# 远侧手贴体自然微屈下垂，避免僵硬 A 型外展与裙摆穿模。
				pose(prefix+"Arm",-0.15-0.02*face,-side*0.16,side*(-0.42+0.022*sway))
				pose(prefix+"ForeArm",-0.34+0.05*sway,-side*0.22,side*(-0.04))
				pose(prefix+"Hand",-0.04,-side*0.06,side*0.08)
		elif is_listen and not small:
			# 非指向陪伴姿态：近舞台侧手真骨骼收拢轻抚胸口，远侧手自然微屈下垂；答对时平滑过渡至双臂欢呼。
			var l_arm_rx:float
			var l_arm_ry:float
			var l_arm_rz:float
			var l_fore_rx:float
			var l_fore_ry:float
			var l_fore_rz:float
			var l_hand_rx:float
			var l_hand_ry:float
			var l_hand_rz:float
			if near_hand:
				l_arm_rx=-0.52-0.04*speak_pulse
				l_arm_ry=-side*(0.76+0.03*speak_pulse)
				l_arm_rz=side*(-0.39+0.020*sway+0.018*speak_pulse)
				l_fore_rx=-1.16-0.04*speak_pulse+0.03*sway
				l_fore_ry=-side*0.44
				l_fore_rz=-side*(0.48+0.04*speak_pulse)
				l_hand_rx=-0.06
				l_hand_ry=-side*0.12
				l_hand_rz=-side*(0.08+0.04*speak_pulse)
			else:
				l_arm_rx=-0.15-0.02*speak_pulse
				l_arm_ry=-side*(0.16+0.02*speak_pulse)
				l_arm_rz=side*(-0.42+0.022*sway)
				l_fore_rx=-0.34+0.05*sway
				l_fore_ry=-side*0.22
				l_fore_rz=side*(-0.04)
				l_hand_rx=-0.04
				l_hand_ry=-side*0.06
				l_hand_rz=side*0.08
			var cheer_lift:float=(0.64 if near_hand else 0.56)+0.035*sway+wave*0.08
			var c_arm_rx:float=-0.32
			var c_arm_ry:float=-side*0.18
			var c_arm_rz:float=side*cheer_lift
			var c_fore_rx:float=-0.76+0.06*sway
			var c_fore_ry:float=-side*0.20
			var c_fore_rz:float=side*(0.58+0.14*wave)
			var c_hand_rx:float=-0.04
			var c_hand_ry:float=0.0
			var c_hand_rz:float=side*(0.08+0.16*wave)
			pose(prefix+"Arm",lerpf(l_arm_rx,c_arm_rx,glow),lerpf(l_arm_ry,c_arm_ry,glow),lerpf(l_arm_rz,c_arm_rz,glow))
			pose(prefix+"ForeArm",lerpf(l_fore_rx,c_fore_rx,glow),lerpf(l_fore_ry,c_fore_ry,glow),lerpf(l_fore_rz,c_fore_rz,glow))
			pose(prefix+"Hand",lerpf(l_hand_rx,c_hand_rx,glow),lerpf(l_hand_ry,c_hand_ry,glow),lerpf(l_hand_rz,c_hand_rz,glow))
		elif not small:
			var idle_drop:=(-.28 if near_hand else -.37)*rest_mix
			var lift_angle:=idle_drop+(.88 if near_hand else .68)*salutation+(.15*face if near_hand else 0.0)
			var arm_rx:=(-.20 if near_hand else -.13)*rest_mix-.18*(1.0-rest_mix)-.16*salutation-reach*.33+pace*.12*side
			var arm_ry:=-side*(hold+(.14 if near_hand else .10)*rest_mix+.04*(1.0-rest_mix)+.08*salutation)
			var arm_rz:=side*(lift_angle*(1.0-reach)+.035*sway+wave*.09*salutation)
			pose(prefix+"Arm",arm_rx,arm_ry,arm_rz)
			var base_elbow:=(.44 if near_hand else .30)*rest_mix+.24*(1.0-rest_mix)+.06*sway
			var fore_rx:=-base_elbow-.44*salutation-.84*reach
			var fore_ry:=-side*((.26 if near_hand else .20)*rest_mix+.18*(1.0-rest_mix))
			var fore_rz:=side*((-.06 if near_hand else -.05)*rest_mix*(1.0-salutation)+salutation*.58+.15*wave*glow)
			pose(prefix+"ForeArm",fore_rx,fore_ry,fore_rz)
			var hand_rz:=side*((.10 if near_hand else .12)*rest_mix*(1.0-salutation)+salutation*.08+salutation*.16*wave)
			pose(prefix+"Hand",-.04,-.05*side*rest_mix,hand_rz)
		elif spirit:
			# 爱心团子裙摆顶点受双臂权重牵连，庆祝与说话改以轻快微振+头身弹跳表达欢喜，彻底杜绝裙摆撕裂。
			var flutter:float=sin(t*7.6+float(side)*.6) if move else 0.0
			var arm_rx_h:float=-.17-reach*.06+pace*.06*side-.035*salutation+.024*flutter*glow
			var arm_ry_h:float=-side*(.08+.028*salutation+.018*flutter*glow)
			var arm_rz_h:float=side*(-.135+.042*salutation+.028*sway+.020*flutter*glow)
			pose(prefix+"Arm",arm_rx_h,arm_ry_h,arm_rz_h)
			pose(prefix+"ForeArm",-.25+.028*sway-.028*salutation,-.16*side,side*(.018*salutation+.014*flutter*glow))
			pose(prefix+"Hand",-.05,0.0,side*(.04+.018*flutter*glow))
		else:
			var small_drop:float=(-.10 if is_listen else (-.06 if not closeup else 0.0))*rest_mix
			var lift_angle:float=small_drop+.64*salutation
			var listen_in:float=(0.10+0.06*speak_pulse)*calm if is_listen else 0.0
			pose(prefix+"Arm",-.18-reach*.33+pace*.12*side,-side*(hold+.04+listen_in),side*(lift_angle*(1.0-reach)+(.035 if closeup else .055)*sway+wave*.10*salutation))
			var elbow:float=.26+.07*sway+(0.08+0.06*speak_pulse)*calm if is_listen else (.26+.07*sway)
			pose(prefix+"ForeArm",-elbow-.50*salutation-.84*reach,-.18*side,side*(salutation*.64+.15*wave*glow))
			pose(prefix+"Hand",-.05,0,side*(.05+salutation*.16*wave))
		pose(prefix+"UpLeg",-pace*.51*side,0,0)
		pose(prefix+"Leg",maxf(.0,-pace*side)*.53,0,0)
	if small:
		expression("LidSoft",maxf(0.0,1.0-absf(fmod(t+.6,3.86)-.16)/.12) if move else 0.0)
		expression("JawOpen",face*(.28+.26*sin(t*12)) if move else 0.0)
		expression("Smile",.42+.4*glow)
	else:
		var blink:=0.0
		if move:
			var b1:=maxf(0.0,1.0-absf(fmod(t+1.6,4.1)-.13)/.11)
			var b2:=maxf(0.0,1.0-absf(fmod(t+1.6,12.3)-.41)/.10)
			blink=maxf(b1,b2)
		var warm_smile:float=0.10 if is_home else (0.06 if is_listen else 0.0)
		var warm_tender:float=0.08 if is_home else (0.06 if is_listen else 0.0)
		var smile_w:=clampf(.48+warm_smile+.04*breathe+.14*face+.42*glow,0.0,.92)
		var tender_w:=clampf(.30+warm_tender+.20*face+.34*glow,0.0,.82)
		var lid_w:=clampf(maxf(blink,.16*glow),0.0,1.0)
		var jaw_w:=face*clampf(.18+.28*absf(sin(t*10.5))+.14*sin(t*17.3+.8),0.0,.56) if move else 0.0
		var hair_shift:=clampf(.22*breeze+.18*focus+.12*glow*sway,-1.0,1.0) if move else 0.0
		expression("Smile",smile_w)
		expression("Tender",tender_w)
		expression("LidSoft",lid_w)
		expression("JawOpen",jaw_w)
		expression("HairLeft",maxf(0.0,hair_shift)*.28)
		expression("HairRight",maxf(0.0,-hair_shift)*.28)
		expression("HemOpen",clampf(walking*.36+(glow*absf(sin(t*6.3))*.18 if move else 0.0),0.0,.55))
		if model_id=="miracle":
			pose("MiracleHairSocket",.028*sway,.045*breeze,.024*wave)
			pose("MiracleSkirtSocket",.015*breathe,.026*sway,.014*pace)
	# 取消爱心团子待机常驻悬空，确保双脚踏实接地，仅在行走或欢庆弹跳时自然离地。
	var bounce:float=(absf(pace)*.028+glow*absf(sin(t*6.2))*(.066 if spirit else .042)) if move else 0.0
	lift=bounce
	if move:
		position.y+=extent*lift
	rotation.z=((.012 if closeup else .022)*sway+(.048*glow*spirit_joy if spirit else 0.0)) if (small and move) else 0.0
