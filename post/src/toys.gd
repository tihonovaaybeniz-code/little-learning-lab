extends RefCounted
## 所有操作物用同一套实体几何和灯光。缓存按尺寸复用，重进场景不再细分倒角。
# 心愿桥木板 5 部位未激活水雾虚影木、当前引导微光虚影木与已点亮暖阳蜂蜜实木配色及透明度。
const PLANK_DIM_COLORS:=[Color("#749aa4"),Color("#b0ced6"),Color("#547782"),Color("#d4e7ec"),Color("#5b7e8a")]
const PLANK_NEXT_COLORS:=[Color("#83adb6"),Color("#c2dfe4"),Color("#5f8490"),Color("#e5f4f6"),Color("#668d98")]
const PLANK_LIT_COLORS:=[Color("#b45b26"),Color("#f7be58"),Color("#783816"),Color("#ffe682"),Color("#8d451b")]
const PLANK_DIM_ALPHAS:=[.68,.62,.74,.76,.64]
const PLANK_LIT_ALPHAS:=[.99,.98,.99,.98,.96]
var meshes:Dictionary={}
var materials:Dictionary={}
var alpha_materials:Dictionary={}
# 邮局 3D 玩具统一变体材质与程序化微纹理缓存（仅 3 张 128×128 纹理、固定着色器特性组合，运行期零重编）。
var proc_textures:Dictionary={}
var toy_materials:Dictionary={}
# 第一站木窗与第三站桥板专属精修纹理与材质缓存（完全复用既有着色器特性开关，零额外变体编译）。
var craft_textures:Dictionary={}
var craft_materials:Dictionary={}
var window_glass_cached:StandardMaterial3D=null
var bridge_wet_mat:StandardMaterial3D=null
# L2 三块木板的常驻渐显透明材质（3×5）、实木材质（5）、水影与首笔悬浮光珠材质，运行中绝不释放或切变体。
var plank_fade_mats:Array=[]
var plank_solid_mats:Array=[]
var plank_water_mats:Array=[]
var plank_beacon_mat:StandardMaterial3D=null

func group(parent:Node,at:=Vector3.ZERO) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

func _warm_sss(c:Color) -> Color:
	var target:Color=Color("#ffbe78") if (c.r>=c.b) else Color("#9ef0d8")
	var shifted:Color=c.lerp(target,.30)
	return Color(minf(shifted.r*1.08,1.0),minf(shifted.g*1.06,1.0),minf(shifted.b*1.04,1.0),1.0)

## 生成并永久缓存 128×128 无缝程序化绘本纹理（木纹 / 奶油棉纸 / 柔润拉丝金属），总内存 < 192KB。
func proc_tex(kind:String) -> ImageTexture:
	if proc_textures.has(kind):return proc_textures[kind]
	var sz:int=128
	var bytes:=PackedByteArray()
	bytes.resize(sz*sz*4)
	var idx:int=0
	for y in sz:
		var fy:float=float(y)/float(sz)
		for x in sz:
			var fx:float=float(x)/float(sz)
			var micro:float=(
				sin((fx*5.0+fy*3.0)*TAU)*.34
				+cos((fx*7.0-fy*6.0)*TAU)*.33
				+sin((fx*11.0+fy*9.0)*TAU)*.33
			)
			var rf:float=1.0
			var gf:float=1.0
			var bf:float=1.0
			match kind:
				"wood":
					# 温润绘本柔和实木纹（沿 X 轴延伸、Y 轴变化年轮丝纹，配暖焦糖微色偏）
					var warp:float=sin(fx*TAU)*.048+cos(fx*TAU*2.0+fy*TAU)*.022
					var ring_w:float=sin((fy*5.0+warp)*TAU)*.5+.5
					var fiber1:float=sin((fy*11.0+warp*1.4)*TAU)*.5+.5
					var fiber2:float=sin((fy*23.0+warp*1.7)*TAU)*.5+.5
					var pore:float=pow(sin((fx*3.0+fy*35.0+warp*2.0)*TAU)*.5+.5,3.0)
					var tone:float=.845+ring_w*.068+fiber1*.046+fiber2*.024+pore*.014+micro*.008
					var dark_k:float=clampf(1.0-tone,0.0,.24)
					rf=clampf(tone*(1.015+dark_k*.06),.80,1.0)
					gf=clampf(tone*(.988-dark_k*.04),.76,1.0)
					bf=clampf(tone*(.946-dark_k*.13),.70,1.0)
				"paper":
					# 温润奶油水彩棉纸纹理（细腻纤维感，告别单色纯平塑料白）
					var weave1:float=sin((fx*13.0+fy*13.0)*TAU)*.5+.5
					var weave2:float=cos((fx*9.0-fy*9.0)*TAU)*.5+.5
					var cloud_f:float=sin((fx*3.0+fy*2.0)*TAU)*.5+.5
					var sf:float=.915+(weave1*.55+weave2*.45)*.040+cloud_f*.030+micro*.012
					rf=clampf(sf*1.006,.88,1.0)
					gf=clampf(sf*.997,.87,1.0)
					bf=clampf(sf*.982,.85,1.0)
				_:
					# 拉丝黄铜与细腻烤漆珐琅高光过渡
					var brush:float=sin(fy*TAU*30.0+sin(fx*TAU)*.24)*.5+.5
					var hi_band:float=exp(-pow((fmod(fx+fy*.62,1.0)-.30)/.15,2.0))
					var dark_band:float=exp(-pow((fmod(fx+fy*.62,1.0)-.72)/.18,2.0))
					var mv:float=.865+brush*.045+hi_band*.085-dark_band*.042+micro*.005
					rf=clampf(mv*1.012,.80,1.0)
					gf=clampf(mv*.996,.78,1.0)
					bf=clampf(mv*.968,.75,1.0)
			bytes[idx]=clampi(roundi(rf*255.0),0,255)
			bytes[idx+1]=clampi(roundi(gf*255.0),0,255)
			bytes[idx+2]=clampi(roundi(bf*255.0),0,255)
			bytes[idx+3]=255
			idx+=4
	var img:Image=Image.create_from_data(sz,sz,false,Image.FORMAT_RGBA8,bytes)
	var tex:ImageTexture=ImageTexture.create_from_image(img)
	proc_textures[kind]=tex
	return tex

## 邮局统一不透明玩具材质：全部 style 共享同一套 StandardMaterial3D 特性开关（仅 1 个着色器变体），靠参数表现实木/漆木/黄铜/棉纸/软糖/暗槽。
func toy_mat(c:Color,style:="wood") -> StandardMaterial3D:
	var key:=[style,c.to_rgba32()]
	if toy_materials.has(key):return toy_materials[key]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=c
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.rim_enabled=true
	mat.clearcoat_enabled=true
	mat.emission_enabled=true
	match style:
		"wood":
			mat.albedo_texture=proc_tex("wood")
			mat.roughness=.46
			mat.metallic=.0
			mat.metallic_specular=.44
			mat.clearcoat=.22
			mat.clearcoat_roughness=.32
			mat.rim=.26
			mat.rim_tint=.48
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.05
		"painted":
			mat.albedo_texture=proc_tex("wood")
			mat.roughness=.38
			mat.metallic=.0
			mat.metallic_specular=.52
			mat.clearcoat=.44
			mat.clearcoat_roughness=.22
			mat.rim=.34
			mat.rim_tint=.42
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.065
		"brass":
			mat.albedo_texture=proc_tex("metal")
			mat.roughness=.24
			mat.metallic=.26
			mat.metallic_specular=.82
			mat.clearcoat=.76
			mat.clearcoat_roughness=.14
			mat.rim=.46
			mat.rim_tint=.30
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.11
		"gummy":
			mat.albedo_texture=proc_tex("metal")
			mat.roughness=.28
			mat.metallic=.0
			mat.metallic_specular=.68
			mat.clearcoat=.66
			mat.clearcoat_roughness=.16
			mat.rim=.42
			mat.rim_tint=.42
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.10
		"paper":
			mat.albedo_texture=proc_tex("paper")
			mat.roughness=.60
			mat.metallic=.0
			mat.metallic_specular=.28
			mat.clearcoat=.10
			mat.clearcoat_roughness=.44
			mat.rim=.22
			mat.rim_tint=.50
			mat.emission=c
			mat.emission_energy_multiplier=.04
		"slot":
			mat.albedo_texture=proc_tex("wood")
			mat.roughness=.74
			mat.metallic=.0
			mat.metallic_specular=.16
			mat.clearcoat=.0
			mat.clearcoat_roughness=.50
			mat.rim=.06
			mat.rim_tint=.50
			mat.emission=c
			mat.emission_energy_multiplier=.0
		_:
			mat.albedo_texture=proc_tex("paper")
			mat.roughness=.40
			mat.metallic=.0
			mat.metallic_specular=.48
			mat.clearcoat=.32
			mat.clearcoat_roughness=.24
			mat.rim=.28
			mat.rim_tint=.45
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.08
	toy_materials[key]=mat
	return mat

func paint(c:Color) -> StandardMaterial3D:
	if materials.has(c):return materials[c]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=c
	mat.roughness=.43
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled=true
	mat.emission=c
	mat.emission_energy_multiplier=.14
	materials[c]=mat
	return mat

## 构建固定特性组合的带纹理半透明材质（透明、轮廓光、清漆与自发光开关恒定开启，避免运行中产生新着色器变体）。
func _make_alpha_mat(c:Color,alpha:float,emit:float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=proc_tex("wood")
	mat.albedo_color=Color(c.r,c.g,c.b,alpha)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness=.42
	mat.metallic=.0
	mat.metallic_specular=.50
	mat.clearcoat_enabled=true
	mat.clearcoat=.32
	mat.clearcoat_roughness=.24
	mat.rim_enabled=true
	mat.rim=.30
	mat.rim_tint=.42
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.emission_enabled=true
	mat.emission=_warm_sss(c)
	mat.emission_energy_multiplier=emit
	return mat

## 第一站木窗与第三站桥板专属 128×128 程序化绘本纹理（高辨识暖实木纹 / 开放漆木纹 / 清透心形玻璃高光）。
func craft_tex(kind:String) -> ImageTexture:
	if craft_textures.has(kind):return craft_textures[kind]
	var sz:int=128
	var bytes:=PackedByteArray()
	bytes.resize(sz*sz*4)
	var idx:int=0
	for y in sz:
		var fy:float=float(y)/float(sz)
		for x in sz:
			var fx:float=float(x)/float(sz)
			var micro:float=(
				sin((fx*5.0+fy*3.0)*TAU)*.34
				+cos((fx*7.0-fy*6.0)*TAU)*.33
				+sin((fx*11.0+fy*9.0)*TAU)*.33
			)
			var rf:float=1.0
			var gf:float=1.0
			var bf:float=1.0
			var af:float=1.0
			match kind:
				"wood_rich":
					# 高辨识温润手作实木纹：清晰舒展年轮带 + 暖焦糖色偏，正交缩图下仍清晰可读
					var warp:float=sin(fx*TAU)*.072+cos(fx*TAU*2.0+fy*TAU)*.030+sin((fx*3.0-fy)*TAU)*.014
					var ring_main:float=sin((fy*4.0+warp)*TAU)*.5+.5
					var ring_sharp:float=pow(sin((fy*4.0+warp)*TAU+.35)*.5+.5,2.3)
					var fiber1:float=sin((fy*13.0+warp*1.6)*TAU)*.5+.5
					var fiber2:float=sin((fy*27.0+warp*2.1)*TAU)*.5+.5
					var pore:float=pow(sin((fx*4.0+fy*31.0+warp*1.8)*TAU)*.5+.5,4.0)
					var tone:float=.725+ring_main*.118+ring_sharp*.064+fiber1*.054+fiber2*.024-pore*.022+micro*.010
					var dark_k:float=clampf(1.0-tone,0.0,.32)
					rf=clampf(tone*(1.035+dark_k*.12),.66,1.0)
					gf=clampf(tone*(.982-dark_k*.09),.58,1.0)
					bf=clampf(tone*(.916-dark_k*.24),.46,1.0)
				"wood_paint":
					# 开放漆涂装圆润木玩具纹理：柔和清透漆面透出温润细长木丝
					var warp_p:float=sin(fx*TAU)*.044+cos(fx*TAU*2.0+fy*TAU)*.018
					var grain1:float=sin((fy*9.0+warp_p)*TAU)*.5+.5
					var grain2:float=sin((fy*21.0+warp_p*1.5)*TAU)*.5+.5
					var streak:float=pow(sin((fy*5.0+warp_p*.9)*TAU)*.5+.5,2.0)
					var ptone:float=.842+grain1*.074+grain2*.036+streak*.038+micro*.008
					rf=clampf(ptone*1.010,.80,1.0)
					gf=clampf(ptone*.996,.78,1.0)
					bf=clampf(ptone*.976,.76,1.0)
				_:
					# 心形透孔清透窗玻璃：极透明淡天青基底 + 双道 45° 日光斜高光 + 柔润边缘微折射
					var diag:float=fx+fy
					var glint1:float=exp(-pow((diag-.70)/.115,2.0))
					var glint2:float=exp(-pow((diag-.96)/.048,2.0))
					var glow_tl:float=exp(-((fx-.26)*(fx-.26)+(fy-.24)*(fy-.24))/.18)
					var edge_d:float=minf(minf(fx,1.0-fx),minf(fy,1.0-fy))
					var edge_rim:float=clampf((.16-edge_d)/.16,0.0,1.0)
					var hi:float=clampf(glint1*.85+glint2*.75+glow_tl*.28,0.0,1.0)
					rf=lerpf(.86,1.0,hi)
					gf=lerpf(.96,.995,hi)
					bf=lerpf(1.0,.975,hi*.6)
					af=clampf(.075+glint1*.32+glint2*.24+glow_tl*.08+edge_rim*.10,.06,.46)
			bytes[idx]=clampi(roundi(rf*255.0),0,255)
			bytes[idx+1]=clampi(roundi(gf*255.0),0,255)
			bytes[idx+2]=clampi(roundi(bf*255.0),0,255)
			bytes[idx+3]=clampi(roundi(af*255.0),0,255)
			idx+=4
	var img:Image=Image.create_from_data(sz,sz,false,Image.FORMAT_RGBA8,bytes)
	var tex:ImageTexture=ImageTexture.create_from_image(img)
	craft_textures[kind]=tex
	return tex

## 木窗与桥板专属不透明精修材质（与 toy_mat 共享同一套着色器特性开关，仅调节纹理与 PBR 光感）。
func craft_mat(c:Color,style:="wood_rich") -> StandardMaterial3D:
	var key:=[style,c.to_rgba32()]
	if craft_materials.has(key):return craft_materials[key]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=c
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.rim_enabled=true
	mat.clearcoat_enabled=true
	mat.emission_enabled=true
	match style:
		"wood_rich":
			mat.albedo_texture=craft_tex("wood_rich")
			mat.roughness=.48
			mat.metallic=.0
			mat.metallic_specular=.42
			mat.clearcoat=.24
			mat.clearcoat_roughness=.30
			mat.rim=.28
			mat.rim_tint=.46
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.035
		"wood_satin":
			mat.albedo_texture=craft_tex("wood_rich")
			mat.roughness=.36
			mat.metallic=.0
			mat.metallic_specular=.52
			mat.clearcoat=.44
			mat.clearcoat_roughness=.20
			mat.rim=.32
			mat.rim_tint=.42
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.042
		"wood_paint":
			mat.albedo_texture=craft_tex("wood_paint")
			mat.roughness=.38
			mat.metallic=.0
			mat.metallic_specular=.50
			mat.clearcoat=.42
			mat.clearcoat_roughness=.22
			mat.rim=.34
			mat.rim_tint=.40
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.045
		"wood_dark":
			mat.albedo_texture=craft_tex("wood_rich")
			mat.roughness=.80
			mat.metallic=.0
			mat.metallic_specular=.14
			mat.clearcoat=.0
			mat.clearcoat_roughness=.50
			mat.rim=.05
			mat.rim_tint=.50
			mat.emission=c
			mat.emission_energy_multiplier=.0
		"brass_rich":
			mat.albedo_texture=proc_tex("metal")
			mat.roughness=.22
			mat.metallic=.30
			mat.metallic_specular=.86
			mat.clearcoat=.82
			mat.clearcoat_roughness=.12
			mat.rim=.48
			mat.rim_tint=.28
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.09
		"stone":
			mat.albedo_texture=proc_tex("paper")
			mat.roughness=.64
			mat.metallic=.0
			mat.metallic_specular=.26
			mat.clearcoat=.10
			mat.clearcoat_roughness=.44
			mat.rim=.24
			mat.rim_tint=.48
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.03
		"moss":
			mat.albedo_texture=proc_tex("paper")
			mat.roughness=.70
			mat.metallic=.0
			mat.metallic_specular=.22
			mat.clearcoat=.08
			mat.clearcoat_roughness=.46
			mat.rim=.32
			mat.rim_tint=.42
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.04
		"rope":
			mat.albedo_texture=proc_tex("paper")
			mat.roughness=.72
			mat.metallic=.0
			mat.metallic_specular=.20
			mat.clearcoat=.05
			mat.clearcoat_roughness=.48
			mat.rim=.22
			mat.rim_tint=.48
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.03
		_:
			mat.albedo_texture=craft_tex("wood_rich")
			mat.roughness=.44
			mat.metallic=.0
			mat.metallic_specular=.46
			mat.clearcoat=.30
			mat.clearcoat_roughness=.26
			mat.rim=.28
			mat.rim_tint=.45
			mat.emission=_warm_sss(c)
			mat.emission_energy_multiplier=.04
	craft_materials[key]=mat
	return mat

## 第一站心形透孔专属清透玻璃材质（与 _make_alpha_mat 特性开关完全一致，零额外着色器变体）。
func window_glass_mat() -> StandardMaterial3D:
	if window_glass_cached!=null:return window_glass_cached
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=craft_tex("glass_pane")
	mat.albedo_color=Color(1.0,1.0,1.0,1.0)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness=.12
	mat.metallic=.0
	mat.metallic_specular=.82
	mat.clearcoat_enabled=true
	mat.clearcoat=.86
	mat.clearcoat_roughness=.10
	mat.rim_enabled=true
	mat.rim=.42
	mat.rim_tint=.25
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.emission_enabled=true
	mat.emission=Color("#eef9ff")
	mat.emission_energy_multiplier=.12
	window_glass_cached=mat
	return mat

## 第三站桥柱入水湿润渐暗半透明材质（复用 _make_alpha_mat 特性开关）。
func bridge_wet_alpha_mat() -> StandardMaterial3D:
	if bridge_wet_mat!=null:return bridge_wet_mat
	var mat:=_make_alpha_mat(Color("#124854"),.46,.01)
	mat.albedo_texture=craft_tex("wood_rich")
	mat.roughness=.32
	mat.clearcoat=.45
	bridge_wet_mat=mat
	return mat

func cpart(parent:Node,shape:Mesh,at:Vector3,c:Color,style:="wood_rich") -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=shape
	m.material_override=craft_mat(c,style)
	parent.add_child(m)
	m.position=at
	return m

func cblock(parent:Node,at:Vector3,size:Vector3,c:Color,r:=8.0,style:="wood_rich",vertical_grain:=false) -> MeshInstance3D:
	return cpart(parent,rounded(size,r,vertical_grain),at,c,style)

func coval(parent:Node,at:Vector3,size:Vector3,c:Color,style:="brass_rich",angle:=0.0) -> MeshInstance3D:
	var m:=cpart(parent,ball_mesh(),at,c,style)
	m.scale=size
	m.rotation.z=angle
	return m

func ccyl(parent:Node,at:Vector3,top_r:float,bot_r:float,h:float,c:Color,style:="wood_rich",segs:=16) -> MeshInstance3D:
	return cpart(parent,cyl_mesh(top_r,bot_r,h,segs),at,c,style)

## 预建 L2 木板实木、渐显半透明、水影与悬浮光珠材质并常驻持有，供首帧编译预热与运行期只改参数复用。
func prepare_plank_materials() -> void:
	proc_tex("wood")
	proc_tex("paper")
	proc_tex("metal")
	craft_tex("wood_rich")
	craft_tex("wood_paint")
	craft_tex("glass_pane")
	window_glass_mat()
	bridge_wet_alpha_mat()
	if plank_solid_mats.is_empty():
		var styles:Array=["wood_rich","wood_satin","wood_dark","brass_rich","wood_dark"]
		for k in PLANK_LIT_COLORS.size():
			plank_solid_mats.append(craft_mat(PLANK_LIT_COLORS[k],str(styles[k])))
	if plank_fade_mats.is_empty():
		for i in 3:
			var slot_mats:Array=[]
			for k in PLANK_DIM_COLORS.size():
				var fm:StandardMaterial3D=_make_alpha_mat(PLANK_DIM_COLORS[k],float(PLANK_DIM_ALPHAS[k]),.02)
				if k==3:
					fm.albedo_texture=proc_tex("metal")
					fm.roughness=.42
					fm.metallic=.08
					fm.clearcoat=.24
					fm.rim=.20
				elif k==2 or k==4:
					fm.albedo_texture=craft_tex("wood_rich")
					fm.roughness=.78
					fm.clearcoat=.02
					fm.rim=.08
				else:
					# 未激活态采用温润柔和的半透明磨砂木影质感，降低刺眼清漆反光避免铁管感。
					fm.albedo_texture=craft_tex("wood_rich")
					fm.roughness=.58 if k==0 else .52
					fm.metallic_specular=.28
					fm.clearcoat=.10 if k==0 else .14
					fm.rim=.22
				slot_mats.append(fm)
			plank_fade_mats.append(slot_mats)
	if plank_water_mats.is_empty():
		for i in 3:
			plank_water_mats.append(_make_alpha_mat(Color("#124f5d"),.30,.02))
	if plank_beacon_mat==null:
		plank_beacon_mat=craft_mat(Color("#ffe26e"),"brass_rich").duplicate() as StandardMaterial3D
		plank_beacon_mat.emission=Color("#ffea88")
		plank_beacon_mat.emission_energy_multiplier=.44

## 半透明水影材质缓存（固定开启自发光，仅用能量值控制零发光，防止切换着色器变体）。
func paint_alpha(c:Color,alpha:float,emit:=0.0) -> StandardMaterial3D:
	var a_q:=roundi(clampf(alpha,0.0,1.0)*20.0)
	var e_q:=roundi(clampf(emit,0.0,1.0)*20.0)
	var key:=[c,a_q,e_q]
	if alpha_materials.has(key):return alpha_materials[key]
	var mat:=_make_alpha_mat(c,a_q/20.0,e_q/20.0)
	alpha_materials[key]=mat
	return mat

func ball_mesh() -> Mesh:
	if not meshes.has("ball"):
		var s:=SphereMesh.new()
		s.radius=1
		s.height=2
		s.radial_segments=24
		s.rings=12
		meshes.ball=s
	return meshes.ball

func cyl_mesh(top_r:float,bot_r:float,h:float,segs:=18) -> Mesh:
	var key:=["cyl",roundi(top_r*10.0),roundi(bot_r*10.0),roundi(h*10.0),segs]
	if meshes.has(key):return meshes[key]
	var cm:=CylinderMesh.new()
	cm.top_radius=top_r
	cm.bottom_radius=bot_r
	cm.height=h
	cm.radial_segments=segs
	cm.rings=1
	meshes[key]=cm
	return cm

func part(parent:Node,shape:Mesh,at:Vector3,c:Color) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=shape
	m.material_override=paint(c)
	parent.add_child(m)
	m.position=at
	return m

func tpart(parent:Node,shape:Mesh,at:Vector3,c:Color,style:="wood") -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=shape
	m.material_override=toy_mat(c,style)
	parent.add_child(m)
	m.position=at
	return m

func oval(parent:Node,at:Vector3,size:Vector3,c:Color,angle:=0.0) -> MeshInstance3D:
	var m:=part(parent,ball_mesh(),at,c)
	m.scale=size
	m.rotation.z=angle
	return m

func toval(parent:Node,at:Vector3,size:Vector3,c:Color,style:="gummy",angle:=0.0) -> MeshInstance3D:
	var m:=tpart(parent,ball_mesh(),at,c,style)
	m.scale=size
	m.rotation.z=angle
	return m

func tcyl(parent:Node,at:Vector3,top_r:float,bot_r:float,h:float,c:Color,style:="wood",segs:=18) -> MeshInstance3D:
	return tpart(parent,cyl_mesh(top_r,bot_r,h,segs),at,c,style)

func rounded(size:Vector3,r:float,vertical_grain:=false) -> Mesh:
	var key:=[roundi(size.x*10.0),roundi(size.y*10.0),roundi(size.z*10.0),roundi(r*10.0),vertical_grain]
	if meshes.has(key):return meshes[key]
	var half:=size*.5
	r=minf(r,half[half.min_axis_index()]-.01)
	var inner:=half-Vector3.ONE*r
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var uv_unit:float=1.0/160.0
	# 将盒子边缘投影到圆角球面，按面实际尺度赋均匀 UV 使木纹/纸纹疏密一致且顺纹理方向。
	for axis in 3:
		var a:=(axis+1)%3
		var b:=(axis+2)%3
		for side in [-1,1]:
			var start:=points.size()
			for j in 8:
				for i in 8:
					var v:=Vector3.ZERO
					v[axis]=half[axis]*side
					v[a]=(-half[a]+r*i/3.0 if i<4 else half[a]-r*(7-i)/3.0)*side
					v[b]=-half[b]+r*j/3.0 if j<4 else half[b]-r*(7-j)/3.0
					var center:=v.clamp(-inner,inner)
					var normal:=(v-center).normalized()
					var pt:=center+normal*r
					points.append(pt)
					normals.append(normal)
					var u_raw:float=(pt[a]+half[a])*uv_unit
					var v_raw:float=(pt[b]+half[b])*uv_unit
					if axis==2:
						uvs.append(Vector2(v_raw,u_raw) if vertical_grain else Vector2(u_raw,v_raw))
					elif axis==1:
						uvs.append(Vector2((pt.x+half.x)*uv_unit,(pt.z+half.z)*uv_unit))
					else:
						uvs.append(Vector2((pt.y+half.y)*uv_unit,(pt.z+half.z)*uv_unit))
					if i<7 and j<7:
						var k:=start+i+j*8
						indices.append_array(PackedInt32Array([k,k+8,k+1,k+1,k+8,k+9]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	meshes[key]=result
	return result

func block(parent:Node,at:Vector3,size:Vector3,c:Color,r:=9.0) -> MeshInstance3D:
	return part(parent,rounded(size,r),at,c)

func tblock(parent:Node,at:Vector3,size:Vector3,c:Color,r:=9.0,style:="wood",vertical_grain:=false) -> MeshInstance3D:
	return tpart(parent,rounded(size,r,vertical_grain),at,c,style)

func heart(parent:Node,at:Vector3,unit:float,c:Color) -> Node3D:
	var h:=group(parent,at)
	for side in [-1,1]:
		oval(h,Vector3(side*.33,.06,0),Vector3(.56,.91,.38),c,-side*.65)
	h.scale=Vector3.ONE*unit
	return h

func theart(parent:Node,at:Vector3,unit:float,c:Color,style:="gummy") -> Node3D:
	var h:=group(parent,at)
	for side in [-1,1]:
		toval(h,Vector3(side*.33,.06,0),Vector3(.56,.91,.38),c,style,-side*.65)
	h.scale=Vector3.ONE*unit
	return h

## 展开的 3D 奶油绘本信纸（供 L0 窗内演出与 L1 桌面夹信纸，与教材“一张信纸”及字卡绘本一致）。
func letter_paper(parent:Node) -> Node3D:
	var sheet:=group(parent)
	# 奶油纸张厚底阴影层 + 温润棉纸主体
	tblock(sheet,Vector3(0,-2,-5),Vector3(174,126,11),Color("#e6be8a"),9,"wood")
	tblock(sheet,Vector3(0,1,3),Vector3(168,120,9),Color("#fff7df"),8,"paper")
	# 顶部柔和信纸彩绘边饰条（暖杏粉 + 暖金点缀）
	tblock(sheet,Vector3(0,47,8),Vector3(148,8,3.2),Color("#ffd2be"),3,"paper")
	for k in 5:
		toval(sheet,Vector3(-56+float(k)*28.0,47,10.2),Vector3(3.6,3.6,2.2),Color("#ff8ea1") if k%2==0 else Color("#ffc957"),"gummy")
	# 4 条淡淡的写信横行线（第一条偏暖珊瑚呼应教学字“一”，其余柔和暖米褐）
	var line_ys:Array=[23.0,5.0,-13.0,-31.0]
	var line_ws:Array=[126.0,134.0,134.0,96.0]
	for i in line_ys.size():
		var lc:Color=Color("#ef8a75") if i==0 else Color("#dfbd91")
		var lx:float=-19.0 if i==3 else 0.0
		tblock(sheet,Vector3(lx,float(line_ys[i]),8.2),Vector3(float(line_ws[i]),4.2 if i==0 else 3.2,2.4),lc,1.5,"paper")
	# 右下角小巧立体爱心印记（信纸角饰，绝非封口信封翻盖）
	theart(sheet,Vector3(56,-34,11.0),10.5,Color("#f45b74"),"gummy")
	toval(sheet,Vector3(53,-31,15.0),Vector3(2.4,1.6,1.2),Color("#fff7ea"),"gummy",.4)
	# 右上角柔和翘角高光细节
	tblock(sheet,Vector3(73,50,8.6),Vector3(14,14,3.4),Color("#fffcf2"),4,"paper")
	return sheet

## 精品 3D 立体封口信封（供 L2 花芽怀抱与过桥投递，与房间右柜 3D 信封及角色毛绒暖光同源）。
func letter(parent:Node) -> Node3D:
	var mail:=group(parent)
	# 焦糖圆角厚纸背托 + 奶油棉纸厚实信袋体
	tblock(mail,Vector3(0,-3,-7),Vector3(174,116,20),Color("#d9a168"),12,"wood")
	tblock(mail,Vector3(0,1,3),Vector3(168,110,14),Color("#fff4d4"),10,"paper")
	# 信封四角精致双色航空邮饰短条
	for s_i in [-1,1]:
		tblock(mail,Vector3(float(s_i)*62.0,42,10.5),Vector3(22,5.5,3.2),Color("#f27564"),2.2,"gummy")
		tblock(mail,Vector3(float(s_i)*62.0,-42,10.5),Vector3(22,5.5,3.2),Color("#49c5b4"),2.2,"gummy")
	# 真实立体分层 V 形信封上翻盖（内暗缝 + 立体翻盖叠片，消除硬描边 2D 感）
	tblock(mail,Vector3(0,26,10.0),Vector3(154,48,6.0),Color("#f7e3b6"),6,"paper")
	for side in [-1,1]:
		var sx:float=float(side)
		# 折痕微阴影线 + 上翻盖斜边凸起折棱
		var shade:=tblock(mail,Vector3(sx*38.0,21.0,12.2),Vector3(96,5.2,3.4),Color("#d49963"),2.0,"wood")
		shade.rotation.z=sx*.535
		var ridge:=tblock(mail,Vector3(sx*37.0,24.2,14.2),Vector3(94,6.4,4.0),Color("#fff8e4"),2.6,"paper")
		ridge.rotation.z=sx*.535
	# 中央双层立体蜡封爱心（暖金蜡托 + Q弹红心 + 晶莹高光豆）
	toval(mail,Vector3(0,-4,14.5),Vector3(22,20,6.5),Color("#f4b652"),"brass")
	theart(mail,Vector3(0,-4,20.5),17.5,Color("#ee3f5d"),"gummy")
	toval(mail,Vector3(-5.0,1.5,27.0),Vector3(4.2,2.6,1.8),Color("#fff6e8"),"gummy",.42)
	return mail

# 门板绕底边翻开，信飞进真正的投递口，关门时爱心扣重新露出。
func mailbox(parent:Node,at:Vector3) -> Node3D:
	var house:=group(parent,at)
	var door:=group(house,Vector3(0,0,14))
	for surface in [house,door]:
		var tone:=Color("#7a2d28") if surface==house else Color("#f45147")
		var sty:="wood" if surface==house else "painted"
		toval(surface,Vector3(0,46,0),Vector3(43,44,10),tone,sty)
		tblock(surface,Vector3(0,25,0),Vector3(86,51,18),tone,8,sty)
	tblock(house,Vector3(0,47,10),Vector3(73,21,6),Color("#3a1b22"),3,"slot")
	theart(door,Vector3(0,40,14),25,Color("#ffca46"),"brass")
	toval(door,Vector3(-8,53,24),Vector3(5.2,3.2,2.2),Color("#fff5c8"),"gummy",.4)
	for side in [-1,1]:
		tblock(house,Vector3(28*side,2,15),Vector3(14,7,14),Color("#e69b36"),3,"brass")
	return door

## 升级版 3D 实木桥板（一体化温润受光宽面板 + 精炼厚度释放底梁层次 + 对齐主纵梁的双排黄铜铆钉，消除暗灰铁管感）。
func plank(parent:Node,width:float) -> Node3D:
	var obj:=group(parent)
	var slots:Array=[[],[],[],[],[]]
	# 槽 0：厚实圆角实木承重底体（Z 深度精炼至 66，保留挺括立体厚感并为底梁双桩让出清晰层次）+ 压梁垫块
	slots[0].append(cblock(obj,Vector3(0.0,-4.5,0.0),Vector3(width,22.0,66.0),PLANK_LIT_COLORS[0],6.5,"wood_rich",false))
	# 槽 1：一体化温润实木受光大踏面（柔和圆润倒角，保持“三”字完整横画廓形，避免双管劈裂感）
	var top_w:float=width-6.0
	slots[1].append(cblock(obj,Vector3(0.0,10.5,0.0),Vector3(top_w,14.5,62.0),PLANK_LIT_COLORS[1],4.8,"wood_satin",false))
	# 压在左右主纵梁（x=±110）上的承重木垫块，强化桥板稳架纵梁的立体搭接
	for side in [-1,1]:
		var sx:float=float(side)
		slots[0].append(cblock(obj,Vector3(sx*110.0,-15.5,0.0),Vector3(34.0,9.0,56.0),PLANK_LIT_COLORS[0],3.0,"wood_rich",false))
	# 槽 2 & 槽 3：精准对齐主纵梁（x=±110）的 4 颗饱满立体黄铜铆钉（温和铆座 + 圆拱铜帽）
	for s in [-1,1]:
		var nx:float=float(s)*110.0
		for nz in [-16.0,16.0]:
			var nzf:float=float(nz)
			slots[2].append(ccyl(obj,Vector3(nx,18.2,nzf),8.4,9.6,4.0,PLANK_LIT_COLORS[2],"wood_dark",16))
			slots[3].append(coval(obj,Vector3(nx,20.2,nzf),Vector3(6.8,4.2,6.8),PLANK_LIT_COLORS[3],"brass_rich"))
	# 较宽桥板（第一横 418、第三横 512）外侧增设对称端头小黄铜木销钉，丰富手工木作细节
	if width>=380.0:
		for s in [-1,1]:
			var ex:float=float(s)*(width*.5-32.0)
			for nz in [-16.0,16.0]:
				var nzf:float=float(nz)
				slots[2].append(ccyl(obj,Vector3(ex,18.0,nzf),6.2,7.2,3.4,PLANK_LIT_COLORS[2],"wood_dark",14))
				slots[3].append(coval(obj,Vector3(ex,19.8,nzf),Vector3(5.0,3.2,5.0),PLANK_LIT_COLORS[3],"brass_rich"))
	# 槽 4：极克制的浅木工拼缝与错落短木纹刻痕（保留实木细节且绝不将板面劈黑）
	slots[4].append(cblock(obj,Vector3(0.0,17.3,-2.0),Vector3(width-26.0,1.8,2.2),PLANK_LIT_COLORS[4],.7,"wood_dark",false))
	for side in [-1,1]:
		var sx:float=float(side)
		var groove_x:float=sx*minf(width*.26,76.0)
		var groove_w:float=minf(width*.15,52.0)
		slots[4].append(cblock(obj,Vector3(groove_x,17.4,-16.5+sx*3.0),Vector3(groove_w,1.6,2.0),PLANK_LIT_COLORS[4],.6,"wood_dark",false))
		slots[4].append(cblock(obj,Vector3(-groove_x*.75,17.4,15.5-sx*3.0),Vector3(groove_w*.82,1.6,2.0),PLANK_LIT_COLORS[4],.6,"wood_dark",false))
	obj.set_meta("plank_slots",slots)
	obj.rotation.x=.62
	return obj

## 构建 L2 完整 3D 接岸木桥骨架（南北岸实木桥桩、青苔护岸基石、双层接岸枕木、主纵梁与入水渐暗支桩）。
func bridge_structure(parent:Node) -> Dictionary:
	var root:=group(parent)
	var north_bank:=group(root)
	var south_bank:=group(root)
	var stringers:=group(root)
	var mid_posts:=group(root)
	var wet_mat:StandardMaterial3D=bridge_wet_alpha_mat()
	# 1. 两根贯穿南北的厚实实木纵向主桥梁（暖胡桃腹梁 + 温润木纹主梁 + 明亮受光顶脊 + 低调横拉撑）
	for side in [-1,1]:
		var sx:float=float(side)*110.0
		cblock(stringers,Vector3(sx,0.0,-10.0),Vector3(36.0,366.0,22.0),Color("#66341c"),7.5,"wood_dark",true)
		cblock(stringers,Vector3(sx,0.0,-1.0),Vector3(30.0,360.0,22.0),Color("#985028"),7.5,"wood_rich",true)
		cblock(stringers,Vector3(sx,0.0,10.0),Vector3(20.0,352.0,9.0),Color("#df924c"),4.0,"wood_satin",true)
	for py in [-56.0,56.0]:
		var pyf:float=float(py)
		cblock(stringers,Vector3(0.0,pyf,-9.0),Vector3(206.0,15.0,14.0),Color("#70391f"),4.5,"wood_dark",false)
	# 2. 桥身中段水际支撑短木桩（严密对齐 draw_floor 涟漪圆心 ±110, ±56，增加湿润浸水暗环与水下渐隐倒影柱）
	for side in [-1,1]:
		var sx:float=float(side)*110.0
		for py in [-56.0,56.0]:
			var mp:=group(mid_posts,Vector3(sx,float(py),-10.0))
			mp.rotation.x=.34
			ccyl(mp,Vector3(0.0,2.0,0.0),17.0,19.8,48.0,Color("#8f4b25"),"wood_rich",16)
			# 贴水湿润浸水深棕木箍（消除木桩干脆切入水面的塑料感）
			ccyl(mp,Vector3(0.0,-17.0,0.0),19.6,21.2,16.0,Color("#4c291a"),"wood_dark",16)
			# 水下渐隐半透明湿影桩脚
			var sub_m:=MeshInstance3D.new()
			sub_m.mesh=cyl_mesh(20.6,17.2,22.0,16)
			sub_m.material_override=wet_mat
			sub_m.position=Vector3(0.0,-32.0,0.0)
			mp.add_child(sub_m)
			coval(mp,Vector3(0.0,26.0,0.0),Vector3(16.6,6.2,16.6),Color("#e4a868"),"wood_satin")
			coval(mp,Vector3(0.0,27.2,0.0),Vector3(9.4,3.4,9.4),Color("#b9733c"),"wood_rich")
			ccyl(mp,Vector3(0.0,11.0,0.0),18.8,18.8,5.4,Color("#ecd095"),"rope",16)
	# 3. 南北两端岸边桥头：厚实双层接岸枕木 + 河岸青苔鹅卵护岸基石 + 粗壮木冠岸桩 + 麻绳与黄铜角铁
	for bank_pair in [[north_bank,1.0],[south_bank,-1.0]]:
		var b_node:Node3D=bank_pair[0]
		var b_dir:float=float(bank_pair[1])
		var is_south:bool=b_dir<0.0
		# 深暖色桥头接触暗影基垫（压住纵梁端部并承托枕木，形成厚重岸墩暗部）
		cblock(b_node,Vector3(0.0,-b_dir*5.0,-14.0),Vector3(304.0,24.0,26.0),Color("#62331c"),8.0,"wood_dark",false)
		# 双层实木接岸枕梁 + 贴岸圆润过渡上桥木踏缘（南岸略紧凑但圆润饱满，确保双端清晰完整露出）
		cblock(b_node,Vector3(0.0,-b_dir*2.5,-4.0),Vector3(292.0,24.0,30.0),Color("#9b5329"),8.5,"wood_rich",false)
		cblock(b_node,Vector3(0.0,-b_dir*1.0,9.0),Vector3(280.0,16.5,19.0),Color("#e69e54"),6.5,"wood_satin",false)
		# 枕木两端对齐纵梁的黄铜固定铆钉
		for sx_r in [-110.0,110.0]:
			coval(b_node,Vector3(float(sx_r),-b_dir*1.0,19.0),Vector3(6.8,6.8,3.6),Color("#743a1a"),"wood_dark")
			coval(b_node,Vector3(float(sx_r),-b_dir*1.0,21.0),Vector3(5.2,5.2,3.4),Color("#ffdf76"),"brass_rich")
		# 桥头左右纵梁承托暗木垫块与护岸青苔鹅卵基石（与溪岸真 3D 石头浑然一体，绝不越过安全区）
		for side in [-1,1]:
			var sx_f:float=float(side)
			var sx:float=sx_f*126.0
			# 枕木下纵梁承托托块
			cblock(b_node,Vector3(sx_f*110.0,-b_dir*13.0,-12.0),Vector3(34.0,16.0,22.0),Color("#6b371d"),5.0,"wood_dark",false)
			# 岸桩底部的圆润河岸护基鹅卵石 + 青苔小顶帽（贴岸抱住木桩脚，严控底缘适配横屏安全区）
			var rock_y:float=-4.0 if not is_south else -2.5
			coval(b_node,Vector3(sx+sx_f*19.0,rock_y,-6.0),Vector3(21.0,13.0,16.5),Color("#7d7262"),"stone",sx_f*.22)
			coval(b_node,Vector3(sx+sx_f*16.0,rock_y+3.2,-2.0),Vector3(16.5,9.0,12.5),Color("#a19582"),"stone",sx_f*.18)
			coval(b_node,Vector3(sx+sx_f*16.0,rock_y+7.4,1.0),Vector3(12.0,4.8,9.0),Color("#7cb83e"),"moss",sx_f*.12)
			coval(b_node,Vector3(sx-sx_f*19.0,rock_y-2.5,-8.0),Vector3(14.5,9.8,12.8),Color("#6f6556"),"stone",-sx_f*.25)
			coval(b_node,Vector3(sx-sx_f*19.0,rock_y+1.0,-5.0),Vector3(10.5,4.4,8.6),Color("#8ac24a"),"moss",-sx_f*.18)
			# 粗壮圆木岸桩主体 + 底部湿润深暗浸水木箍（南岸收精成敦实矮墩桩，完整立在底横梁两端不被上板遮挡）
			var post_h:float=42.0 if is_south else 52.0
			var post_y:float=3.0 if is_south else 8.0
			var cap_top:float=post_h*.5+3.0
			var post:=group(b_node,Vector3(sx,post_y,7.0))
			post.rotation.x=.32
			ccyl(post,Vector3(0.0,2.0,0.0),19.2,22.4,post_h,Color("#944e27"),"wood_rich",18)
			ccyl(post,Vector3(0.0,-post_h*.34,0.0),22.0,23.6,13.0,Color("#512b1b"),"wood_dark",18)
			if not is_south:
				var bank_sub:=MeshInstance3D.new()
				bank_sub.mesh=cyl_mesh(23.2,20.2,14.0,18)
				bank_sub.material_override=wet_mat
				bank_sub.position=Vector3(0.0,-post_h*.5-2.0,0.0)
				post.add_child(bank_sub)
			else:
				ccyl(post,Vector3(0.0,-post_h*.46,0.0),23.2,24.4,5.5,Color("#432417"),"wood_dark",18)
			# 圆润倒角木冠顶帽 + 双层浅木年轮切面
			ccyl(post,Vector3(0.0,cap_top-1.0,0.0),20.6,21.0,6.5,Color("#b16334"),"wood_satin",18)
			coval(post,Vector3(0.0,cap_top+2.2,0.0),Vector3(19.8,6.0,19.8),Color("#f4cc92"),"wood_satin")
			coval(post,Vector3(0.0,cap_top+3.6,0.0),Vector3(11.6,3.6,11.6),Color("#cb8444"),"wood_rich")
			coval(post,Vector3(0.0,cap_top+4.3,0.0),Vector3(5.0,2.0,5.0),Color("#945128"),"wood_dark")
			# 桩身立体双股麻绳捆扎环 + 绳间暗缝
			var rope_mid:float=post_h*.23
			ccyl(post,Vector3(0.0,rope_mid,0.0),21.4,21.4,10.5,Color("#6c391f"),"wood_dark",18)
			for ry in [rope_mid-3.6,rope_mid+3.6]:
				ccyl(post,Vector3(0.0,float(ry),0.0),22.4,22.4,5.2,Color("#f1d69e"),"rope",18)
			# 桩前精致拉丝黄铜加固铁片与双铆钉
			var plate_y:float=-5.5 if is_south else -6.0
			cblock(post,Vector3(0.0,plate_y,20.6),Vector3(17.5,12.0,4.8),Color("#d39134"),2.0,"brass_rich",false)
			for rx_s in [-4.8,4.8]:
				coval(post,Vector3(float(rx_s),plate_y,23.4),Vector3(3.3,3.3,2.6),Color("#ffe57d"),"brass_rich")
	return {
		"root":root,
		"north_bank":north_bank,
		"south_bank":south_bank,
		"stringers":stringers,
		"mid_posts":mid_posts
	}

## 升级版 L1 3D 弹簧木夹子（参考 stamp1.jpg：双层倒角烤漆木夹臂 + 左侧黄铜卷弹簧 + 中央金心铆扣）。
func clip(parent:Node,i:int) -> Node3D:
	var obj:=group(parent)
	var w:float=215.0 if i==0 else 307.0
	var c:Color=Color("#ff6f80") if i==0 else Color("#35c2b9")
	var c_deep:Color=Color("#c94c5f") if i==0 else Color("#218f8a")
	# 下夹臂深影托 + 上下双片木纹烤漆圆角夹身
	tblock(obj,Vector3(0,-4,-10),Vector3(w,58,28),c_deep,14,"painted")
	tblock(obj,Vector3(0,15,2),Vector3(w,26,26),c,12,"painted")
	tblock(obj,Vector3(0,-14,2),Vector3(w,26,26),c,12,"painted")
	# 中间咬合暗缝与中央金色铰链连接块
	tblock(obj,Vector3(18,1,6),Vector3(w*.62,7,18),Color("#783a2b"),3,"slot")
	tblock(obj,Vector3(0,2,13),Vector3(52,58,10),Color("#f4c462"),5,"brass")
	# 左侧立体黄铜螺旋弹簧圈（参考 stamp1.jpg 卷簧特征）
	var spring_x:float=-w*.26
	toval(obj,Vector3(spring_x,1,14),Vector3(18,18,10),Color("#d68e28"),"brass")
	toval(obj,Vector3(spring_x,1,19),Vector3(12,12,8),Color("#ffdc6e"),"brass")
	toval(obj,Vector3(spring_x,1,23),Vector3(6,6,6),Color("#8a4b21"),"slot")
	tblock(obj,Vector3(spring_x*.5,1,16),Vector3(absf(spring_x),5,5),Color("#f8cc58"),2,"brass")
	# 中央立体金色小爱心扣 + 高光豆
	theart(obj,Vector3(0,2,22),18,Color("#ffd354"),"brass")
	toval(obj,Vector3(-5,7,28),Vector3(3.6,2.4,1.8),Color("#fff9dc"),"gummy",.4)
	# 两端精细木质握柄刻纹
	for edge in [-1,1]:
		for k in 3:
			tblock(obj,Vector3((w*.5-22.0-float(k)*8.5)*float(edge),2,16),Vector3(3.4,36,3.4),Color("#fff2d4"),1.2,"paper")
	return obj

## 升级版 3D 绘本蝴蝶（参考 stamp0.jpg：金黄大上翅配粉红心形翅斑、三节胖软躯干、卷曲触角与亮眼；严格保持 child 0/1 为左右翅组）。
func butterfly(parent:Node) -> Node3D:
	var wing:=group(parent)
	for s in [-1,1]:
		var sx:float=float(s)
		var half:=group(wing)
		# 金黄饱满大上翅 + 奶油内衬 + 立体粉红心形翅斑
		toval(half,Vector3(37*sx,22,-1),Vector3(33,47,12),Color("#ffba2b"),"gummy",-sx*.70)
		toval(half,Vector3(38*sx,24,6),Vector3(24,35,7),Color("#fff0b5"),"paper",-sx*.70)
		var patch:=theart(half,Vector3(41*sx,27,11.5),15.5,Color("#ff5d84"),"gummy")
		patch.rotation.z=-sx*.55
		# 暖杏黄圆润下翅 + 奶油瓣饰
		toval(half,Vector3(29*sx,-18,-2),Vector3(27,24,10),Color("#ffaa33"),"gummy",sx*.22)
		toval(half,Vector3(31*sx,-18,5),Vector3(17,14,6),Color("#ffefc2"),"paper",sx*.22)
		# 左上柔和翅面高光豆
		toval(half,Vector3(26*sx,44,12),Vector3(5.5,3.4,2.4),Color("#fffbe8"),"gummy",sx*.4)
	# 三节圆润胖乎乎毛绒蜂蜜色躯干
	toval(wing,Vector3(0,-22,-1),Vector3(11.5,12,11),Color("#f6a428"),"gummy")
	toval(wing,Vector3(0,-7,1),Vector3(14,13.5,13),Color("#ffba38"),"gummy")
	toval(wing,Vector3(0,8,2),Vector3(15.5,14,14),Color("#ffc947"),"gummy")
	# 圆润大头 + 亮晶晶大眼 + 粉嫩小腮红 + 可爱微笑
	toval(wing,Vector3(0,28,3),Vector3(22,20.5,20),Color("#ffd452"),"gummy")
	for s in [-1,1]:
		var sx:float=float(s)
		toval(wing,Vector3(sx*8.2,29.5,20),Vector3(4.8,5.8,3.6),Color("#4a281d"),"gummy")
		toval(wing,Vector3(sx*6.8,31.5,23),Vector3(1.8,2.0,1.4),Color("#ffffff"),"gummy")
		toval(wing,Vector3(sx*14.5,23.0,18),Vector3(5.2,3.4,2.5),Color("#ff8a9b"),"gummy")
		# 卷曲金黄小触角
		toval(wing,Vector3(sx*8.0,49,3),Vector3(3.2,9.0,3.2),Color("#f7a928"),"gummy",-sx*.32)
		toval(wing,Vector3(sx*14.0,57,4),Vector3(5.2,5.2,4.4),Color("#ffca42"),"gummy")
	toval(wing,Vector3(0,22.5,21),Vector3(4.5,3.2,2.4),Color("#e65868"),"gummy")
	return wing

func star(parent:Node,at:Vector3,c:Color) -> Node3D:
	var gem:=group(parent,at)
	for i in 5:
		var angle:=i*TAU/5
		toval(gem,Vector3(-sin(angle),cos(angle),0)*17,Vector3(15,29,16),c,"brass",angle)
	toval(gem,Vector3.ZERO,Vector3(25,25,21),c,"brass")
	toval(gem,Vector3(-6,7,18),Vector3(6.5,4.2,3.0),Color("#fffbe6"),"gummy",.42)
	return gem

func gift(parent:Node,type:int) -> Node3D:
	var obj:=group(parent)
	if type==0:
		for i in 6:
			var a:=i*TAU/6
			toval(obj,Vector3(sin(a),cos(a),0)*26,Vector3(18,23,15),Color("#ff8fa8"),"gummy",-a)
		toval(obj,Vector3(0,0,13),Vector3(19,19,13),Color("#ffc446"),"brass")
		toval(obj,Vector3(-5,6,24),Vector3(5.0,3.4,2.2),Color("#fffbe8"),"gummy",.4)
	elif type==1:
		theart(obj,Vector3.ZERO,45,Color("#f64b68"),"gummy")
		toval(obj,Vector3(-12,14,16),Vector3(7.5,4.5,3.0),Color("#fff6eb"),"gummy",.45)
	else:
		star(obj,Vector3.ZERO,Color("#ffbd22"))
	return obj

## 生成轻量圆角盒顶点数据（4×4 细分，含均匀 UV），供窗扇做正交一点透视变形时保持低开销与木纹稳定。
func rounded_lite_data(size:Vector3,r:float,vertical_grain:=false) -> Dictionary:
	var half:=size*.5
	r=minf(r,half[half.min_axis_index()]-.01)
	var inner:=half-Vector3.ONE*r
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var uv_unit:float=1.0/160.0
	for axis in 3:
		var a:=(axis+1)%3
		var b:=(axis+2)%3
		for side in [-1,1]:
			var start:=points.size()
			for j in 4:
				for i in 4:
					var v:=Vector3.ZERO
					v[axis]=half[axis]*side
					var pa:float=-half[a] if i==0 else (-half[a]+r if i==1 else (half[a]-r if i==2 else half[a]))
					var pb:float=-half[b] if j==0 else (-half[b]+r if j==1 else (half[b]-r if j==2 else half[b]))
					v[a]=pa*side
					v[b]=pb
					var center:=v.clamp(-inner,inner)
					var normal:=(v-center).normalized()
					var pt:=center+normal*r
					points.append(pt)
					normals.append(normal)
					var u_raw:float=(pt[a]+half[a])*uv_unit
					var v_raw:float=(pt[b]+half[b])*uv_unit
					if axis==2:
						uvs.append(Vector2(v_raw,u_raw) if vertical_grain else Vector2(u_raw,v_raw))
					elif axis==1:
						uvs.append(Vector2((pt.x+half.x)*uv_unit,(pt.z+half.z)*uv_unit))
					else:
						uvs.append(Vector2((pt.y+half.y)*uv_unit,(pt.z+half.z)*uv_unit))
					if i<3 and j<3:
						var k:=start+i+j*4
						indices.append_array(PackedInt32Array([k,k+4,k+1,k+1,k+4,k+5]))
	return {"v":points,"n":normals,"uv":uvs,"i":indices}

## 生成轻量椭球顶点数据（含 UV，供窗扇黄铜铰链、铆钉透视变形复用）。
func oval_lite_data(size:Vector3,angle:=0.0) -> Dictionary:
	var seg:=10
	var rings:=6
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var rot:=Basis(Vector3.BACK,angle)
	var inv_s:=Vector3(1.0/maxf(size.x,.001),1.0/maxf(size.y,.001),1.0/maxf(size.z,.001))
	for j in rings+1:
		var phi:=PI*float(j)/float(rings)
		var sp:=sin(phi)
		var cp:=cos(phi)
		for i in seg+1:
			var theta:=TAU*float(i)/float(seg)
			var u:=Vector3(sp*cos(theta),cp,sp*sin(theta))
			points.append(rot*(u*size))
			normals.append((rot*(u*inv_s)).normalized())
			uvs.append(Vector2(float(i)/float(seg),float(j)/float(rings)))
	var stride:=seg+1
	for j in rings:
		for i in seg:
			var k:=j*stride+i
			indices.append_array(PackedInt32Array([k,k+1,k+stride,k+1,k+stride+1,k+stride]))
	return {"v":points,"n":normals,"uv":uvs,"i":indices}

## 辅助：求从矩形内部原点发出的射线与轴对齐矩形 [-hw,hw]×[-hh,hh] 的交点及所在边号（0顶/1右/2底/3左）。
func _ray_rect_hit(orig:Vector2,dir:Vector2,hw:float,hh:float) -> Array:
	var sx:float=1e9
	var ex:int=1
	if dir.x>1e-5:
		sx=(hw-orig.x)/dir.x
		ex=1
	elif dir.x<-1e-5:
		sx=(-hw-orig.x)/dir.x
		ex=3
	var sy:float=1e9
	var ey:int=0
	if dir.y>1e-5:
		sy=(hh-orig.y)/dir.y
		ey=0
	elif dir.y<-1e-5:
		sy=(-hh-orig.y)/dir.y
		ey=2
	if sx<sy:
		return [orig+dir*sx,ex]
	return [orig+dir*sy,ey]

## 生成真·心形贯通镂空窗扇面板顶点数据（前后表面真挖空 + 实心厚度切面内壁 + 心形周圈 3D 倒角压条镶边）。
func shutter_heart_panel_data(w:float,h:float,th:float,cx:float,cy:float,hr:float) -> Dictionary:
	var n_seg:int=32
	var hw:float=w*.5
	var hh:float=h*.5
	var hz:float=th*.5
	var sc:float=hr/16.0
	var orig:=Vector2(cx,cy+.5*sc)
	var inner_pts:Array[Vector2]=[]
	var outer_pts:Array[Vector2]=[]
	var outer_edges:Array[int]=[]
	for k in n_seg:
		var ang:float=TAU*float(k)/float(n_seg)
		var hx:float=16.0*pow(sin(ang),3.0)
		var hy:float=13.0*cos(ang)-5.0*cos(2.0*ang)-2.0*cos(3.0*ang)-cos(4.0*ang)
		var ip:=Vector2(cx+hx*sc,cy+(hy+2.5)*sc)
		inner_pts.append(ip)
		var hit:Array=_ray_rect_hit(orig,ip-orig,hw,hh)
		outer_pts.append(hit[0])
		outer_edges.append(int(hit[1]))
	var corners:Array[Vector2]=[
		Vector2(hw,hh),   # 顶(0)->右(1)
		Vector2(hw,-hh),  # 右(1)->底(2)
		Vector2(-hw,-hh), # 底(2)->左(3)
		Vector2(-hw,hh)   # 左(3)->顶(0)
	]
	var uv_unit:float=1.0/160.0
	# 1. 前后镂空面板（竖向木纹 UV，中间心形完全贯通透明；显式传数组引用避开 GDScript 闭包值拷贝）
	var pv:=PackedVector3Array()
	var pn:=PackedVector3Array()
	var puv:=PackedVector2Array()
	var pi:=PackedInt32Array()
	for face_z in [1.0,-1.0]:
		var zf:float=hz*float(face_z)
		var nf:=Vector3(0,0,float(face_z))
		var front_face:bool=float(face_z)>0.0
		for k in n_seg:
			var kn:int=(k+1)%n_seg
			var i0:Vector2=inner_pts[k]
			var i1:Vector2=inner_pts[kn]
			var o0:Vector2=outer_pts[k]
			var o1:Vector2=outer_pts[kn]
			var e0:int=outer_edges[k]
			var e1:int=outer_edges[kn]
			var tris:Array=[]
			if e0==e1:
				tris.append([i0,o0,o1])
				tris.append([i0,o1,i1])
			else:
				var cur_e:int=e0
				var prev_o:Vector2=o0
				var guard:int=0
				while cur_e!=e1 and guard<4:
					var cnr:Vector2=corners[cur_e]
					tris.append([i0,prev_o,cnr])
					prev_o=cnr
					cur_e=(cur_e+1)%4
					guard+=1
				tris.append([i0,prev_o,o1])
				tris.append([i0,o1,i1])
			for tri in tris:
				var idx0:int=pv.size()
				for pt2_raw in tri:
					var pt2:Vector2=pt2_raw
					pv.append(Vector3(pt2.x,pt2.y,zf))
					pn.append(nf)
					puv.append(Vector2((pt2.y+hh)*uv_unit,(pt2.x+hw)*uv_unit))
				if front_face:
					pi.append_array(PackedInt32Array([idx0,idx0+1,idx0+2]))
				else:
					pi.append_array(PackedInt32Array([idx0,idx0+2,idx0+1]))
	# 2. 心形洞口内部厚度切面壁（法线严格指向心形洞口内部，产生立体木板厚度阴影）
	var iv:=PackedVector3Array()
	var inrm:=PackedVector3Array()
	var iuv:=PackedVector2Array()
	var ii:=PackedInt32Array()
	for k in n_seg:
		var kn:int=(k+1)%n_seg
		var a2:Vector2=inner_pts[k]
		var b2:Vector2=inner_pts[kn]
		var seg_d:Vector2=b2-a2
		var n2:Vector2=Vector2(seg_d.y,-seg_d.x).normalized()
		var n3:=Vector3(n2.x,n2.y,0.0)
		var u0:float=float(k)/float(n_seg)*2.0
		var u1:float=float(k+1)/float(n_seg)*2.0
		var base_i:int=iv.size()
		iv.append(Vector3(a2.x,a2.y,hz))
		iv.append(Vector3(b2.x,b2.y,hz))
		iv.append(Vector3(a2.x,a2.y,-hz))
		iv.append(Vector3(b2.x,b2.y,-hz))
		for _m in 4:inrm.append(n3)
		iuv.append(Vector2(u0,0.0))
		iuv.append(Vector2(u1,0.0))
		iuv.append(Vector2(u0,.35))
		iuv.append(Vector2(u1,.35))
		ii.append_array(PackedInt32Array([base_i,base_i+2,base_i+1,base_i+1,base_i+2,base_i+3]))
	# 3. 心形镂空周圈 3D 奶黄木质倒角压条镶边环（圆润饱满 8 边圆管绕心形轮廓扫掠）
	var rv:=PackedVector3Array()
	var rn:=PackedVector3Array()
	var ruv:=PackedVector2Array()
	var ri:=PackedInt32Array()
	var tube_seg:int=8
	var tube_r:float=3.9
	var ring_z:float=hz+1.8
	for k in n_seg+1:
		var kk:int=k%n_seg
		var kp:int=(kk-1+n_seg)%n_seg
		var kn:int=(kk+1)%n_seg
		var p_cur:Vector2=inner_pts[kk]
		var tang:Vector2=(inner_pts[kn]-inner_pts[kp]).normalized()
		var out_n2:Vector2=Vector2(-tang.y,tang.x).normalized()
		var center_xy:Vector2=p_cur+out_n2*1.5
		for j in tube_seg+1:
			var a_t:float=TAU*float(j)/float(tube_seg)
			var ca:float=cos(a_t)
			var sa:float=sin(a_t)
			var dir3:=Vector3(out_n2.x*ca,out_n2.y*ca,sa)
			rv.append(Vector3(center_xy.x,center_xy.y,ring_z)+dir3*tube_r)
			rn.append(dir3.normalized())
			ruv.append(Vector2(float(k)/float(n_seg)*3.0,float(j)/float(tube_seg)))
	var r_stride:int=tube_seg+1
	for k in n_seg:
		for j in tube_seg:
			var b0:int=k*r_stride+j
			ri.append_array(PackedInt32Array([b0,b0+1,b0+r_stride,b0+1,b0+r_stride+1,b0+r_stride]))
	# 4. 心形压条外周细窄嵌槽接触暗环（贴紧面板正面，消除黄框浮贴感）
	var sv:=PackedVector3Array()
	var sn:=PackedVector3Array()
	var suv:=PackedVector2Array()
	var si:=PackedInt32Array()
	var sh_z:float=hz+0.45
	for k in n_seg+1:
		var kk:int=k%n_seg
		var kp:int=(kk-1+n_seg)%n_seg
		var kn:int=(kk+1)%n_seg
		var p_cur:Vector2=inner_pts[kk]
		var tang:Vector2=(inner_pts[kn]-inner_pts[kp]).normalized()
		var out_n2:Vector2=Vector2(-tang.y,tang.x).normalized()
		var p_in:Vector2=p_cur+out_n2*3.6
		var p_out:Vector2=p_cur+out_n2*6.8
		var uk:float=float(k)/float(n_seg)*3.0
		sv.append(Vector3(p_in.x,p_in.y,sh_z))
		sv.append(Vector3(p_out.x,p_out.y,sh_z))
		sn.append(Vector3(0.0,0.0,1.0))
		sn.append(Vector3(0.0,0.0,1.0))
		suv.append(Vector2(uk,0.0))
		suv.append(Vector2(uk,1.0))
	for k in n_seg:
		var s0:int=k*2
		si.append_array(PackedInt32Array([s0,s0+2,s0+1,s0+1,s0+2,s0+3]))
	# 5. 心形镂空内嵌清透童话玻璃片（仅 32 三角形，极清透 + 斜向日光反光，绝不遮挡窗外景色）
	var gv:=PackedVector3Array()
	var gn:=PackedVector3Array()
	var guv:=PackedVector2Array()
	var gi:=PackedInt32Array()
	var glass_z:float=1.2
	var g_min_x:float=cx-17.0*sc
	var g_span_x:float=34.0*sc
	var g_min_y:float=cy-15.5*sc
	var g_span_y:float=31.0*sc
	gv.append(Vector3(orig.x,orig.y,glass_z))
	gn.append(Vector3(0.0,0.0,1.0))
	guv.append(Vector2(clampf((orig.x-g_min_x)/g_span_x,0.0,1.0),clampf(1.0-(orig.y-g_min_y)/g_span_y,0.0,1.0)))
	for k in n_seg:
		var ip2:Vector2=inner_pts[k]
		gv.append(Vector3(ip2.x,ip2.y,glass_z))
		gn.append(Vector3(0.0,0.0,1.0))
		guv.append(Vector2(clampf((ip2.x-g_min_x)/g_span_x,0.0,1.0),clampf(1.0-(ip2.y-g_min_y)/g_span_y,0.0,1.0)))
	for k in n_seg:
		var v1:int=1+k
		var v2:int=1+((k+1)%n_seg)
		gi.append_array(PackedInt32Array([0,v2,v1]))
	return {
		"panel":{"v":pv,"n":pn,"uv":puv,"i":pi},
		"inner":{"v":iv,"n":inrm,"uv":iuv,"i":ii},
		"rim":{"v":rv,"n":rn,"uv":ruv,"i":ri},
		"rim_shadow":{"v":sv,"n":sn,"uv":suv,"i":si},
		"glass":{"v":gv,"n":gn,"uv":guv,"i":gi}
	}

## 构建与小溪场景风格一致的立体青苔河岸礁石踏台（保留函数兼容外部，L2 桥景已直接复用背景真 3D 苔藓石）。
func river_rock(parent:Node) -> Node3D:
	var rock:=group(parent)
	toval(rock,Vector3(0,-20,-10),Vector3(88,24,58),Color("#6b6255"),"wood")
	toval(rock,Vector3(0,-9,0),Vector3(82,27,54),Color("#9b8f7c"),"wood")
	toval(rock,Vector3(-18,-2,12),Vector3(46,16,32),Color("#b8ab95"),"paper")
	toval(rock,Vector3(2,4,4),Vector3(72,13,44),Color("#6ca638"),"painted")
	toval(rock,Vector3(-4,8,8),Vector3(62,10,38),Color("#96ce45"),"painted")
	return rock
