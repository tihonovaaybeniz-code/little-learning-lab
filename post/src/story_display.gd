extends RefCounted
## 故事舞台共享三维微缩展示舞台模块（生态雕塑底座、立体绘本、亲水小洲木筏、剖面苔草底盘与分层接地软影）。
## 仅由 story_scene.gd 的 build_3d 调用一次；所有 3D 节点挂在 scene.root_node 下随切关自动释放，
## 共享纹理与单位网格为固定常量键，定制尺寸网格使用有界 LRU（<=16），零逐帧分配、零新增着色器变体。

const MAX_DISPLAY_MESHES: int = 16
const HARD_TOP_Y: float = 126.0
const HARD_BOT_Y: float = 556.0
const SAFE_LEFT_X: float = 246.0
const SAFE_RIGHT_X: float = 1034.0
const HARD_LEFT_X: float = 216.0
const HARD_RIGHT_X: float = 1064.0


func build(stage, scene, kit: Dictionary) -> void:
	if stage == null or stage.toys == null or scene == null or scene.root_node == null:
		return
	if not is_instance_valid(scene.root_node):
		return
	if scene.nodes_order.is_empty():
		return

	var info: Dictionary = _analyze_stage(scene)
	if not bool(info["valid"]):
		return

	var theme: Dictionary = _resolve_theme(scene)
	_apply_stage_warm_lift(stage, scene, theme)

	if not kit.has("_sd_mats"):
		kit["_sd_mats"] = {}
	var mat_cache: Dictionary = kit["_sd_mats"]

	var display_root: Node3D = Node3D.new()
	display_root.name = "story_display_stage"
	scene.root_node.add_child(display_root)

	# 1. 计算展示底座几何尺寸、屏幕安全区与严格处于前景之后的深度层
	var layout: Dictionary = _compute_display_layout(info, theme)

	# 2. 构建底部自然接地软影（含落地家具精准腿脚方向影与水岸倒影波纹）
	_build_ground_shadows(stage, display_root, mat_cache, info, layout, theme)

	# 3. 按需构建轻盈且融于主题的立体绘本折页背板或细巧支撑杆
	_build_background_supports(stage, display_root, mat_cache, info, layout, theme)

	# 4. 按七大生态构建有厚度曲线与正交可读层次的三维实体展示舞台
	_build_display_base(stage, display_root, mat_cache, info, layout, theme)

	# 5. 构建台面局部支撑柱、双层道具台面接触影与克制的暗场暖漫射光
	_build_local_supports_and_deck_fx(stage, display_root, mat_cache, info, layout, theme)


# ==============================================================================
# 1. 灯光克制平衡（保留雪地、夜晚、晶体与暖夕阳层次，杜绝加亮过曝）
# ==============================================================================

func _apply_stage_warm_lift(stage, scene, theme: Dictionary) -> void:
	if stage.world_env == null or stage.lights.size() < 3:
		return
	var mood: String = str(scene.mood_id)
	var env: Environment = stage.world_env
	var l0: DirectionalLight3D = stage.lights[0]
	var l1: DirectionalLight3D = stage.lights[1]
	var l2: DirectionalLight3D = stage.lights[2]
	var is_snow: bool = bool(theme["is_snow"])
	var is_crystal: bool = bool(theme["is_crystal"])
	var is_water: bool = bool(theme["is_water"])

	match mood:
		"night":
			# 保持夜空静谧深邃与前景清晰受光，克制上限防止高光冲白
			env.ambient_light_color = Color("#a8b9e6") if not is_crystal else Color("#b0b4ee")
			env.ambient_light_energy = 0.36
			l0.light_color = Color("#dce7ff")
			l0.light_energy = 0.70
			l1.light_color = Color("#ffd98a")
			l1.light_energy = 0.60
			l2.light_color = Color("#9dc2ff")
			l2.light_energy = 0.26
		"festival":
			env.ambient_light_color = Color("#f6dfd0")
			env.ambient_light_energy = 0.42
			l0.light_color = Color("#ffddb0")
			l0.light_energy = 0.82
			l1.light_color = Color("#ffb876")
			l1.light_energy = 0.56
			l2.light_color = Color("#eed2eb")
			l2.light_energy = 0.24
		"sunset":
			env.ambient_light_color = Color("#fbe1ce")
			env.ambient_light_energy = 0.41
			l0.light_color = Color("#ffd2a4")
			l0.light_energy = 0.81
			l1.light_color = Color("#ffae74")
			l1.light_energy = 0.56
			l2.light_color = Color("#f0cde2")
			l2.light_energy = 0.24
		"cool":
			env.ambient_light_color = Color("#e3f0fc")
			env.ambient_light_energy = 0.41 if is_snow else 0.43
			l0.light_color = Color("#f2f8ff")
			l0.light_energy = 0.77 if is_snow else 0.80
			l2.light_color = Color("#b8dcf8")
			l2.light_energy = 0.26
		_:
			if is_snow:
				# 雪地场景收住主光与环境光上限，让厚雪檐呈现温润明暗起伏而非惨白塑料
				env.ambient_light_color = Color("#e8f2fc")
				env.ambient_light_energy = minf(env.ambient_light_energy, 0.41)
				l0.light_energy = minf(l0.light_energy, 0.78)
				l2.light_color = Color("#bddcf8")
				l2.light_energy = maxf(l2.light_energy, 0.25)
			elif is_crystal:
				env.ambient_light_color = Color("#dcdff8")
				env.ambient_light_energy = 0.41
				l0.light_energy = minf(l0.light_energy, 0.79)
				l1.light_color = Color("#ffe09e")
				l1.light_energy = 0.54
				l2.light_color = Color("#b8ccff")
				l2.light_energy = 0.28
			elif is_water:
				env.ambient_light_energy = minf(maxf(env.ambient_light_energy, 0.42), 0.44)
				l0.light_energy = minf(maxf(l0.light_energy, 0.80), 0.82)
				l2.light_color = Color("#bceafa")
				l2.light_energy = maxf(l2.light_energy, 0.25)


# ==============================================================================
# 2. 全 300 关七大生态主题识别与差异化色板（绝不千篇一律，尊重各生态层次）
# ==============================================================================

func _pastel_tint(c: Color, min_s: float, max_s: float, min_v: float, max_v: float) -> Color:
	var h: float = c.h
	var s: float = clampf(c.s, min_s, max_s)
	var v: float = clampf(c.v, min_v, max_v)
	return Color.from_hsv(h, s, v, 1.0)


func _resolve_theme(scene) -> Dictionary:
	var bg: String = str(scene.backdrop_id)
	var mood: String = str(scene.mood_id)
	var pal: Dictionary = scene.palette
	var raw_acc: Color = pal.get("accent", Color("#f2bc52"))
	var raw_pri: Color = pal.get("primary", Color("#e86f5c"))
	var acc_soft: Color = _pastel_tint(raw_acc, 0.30, 0.64, 0.76, 0.90)
	var pri_soft: Color = _pastel_tint(raw_pri, 0.30, 0.62, 0.74, 0.88)

	var is_water: bool = bg in ["stream", "land30", "land12"]
	var has_water_surface: bool = bg in ["stream", "land12"]
	var is_crystal: bool = bg == "land07"
	var is_snow: bool = bg == "land14"
	var is_desk: bool = bg == "desk"
	var is_indoor: bool = bg in ["room", "desk", "land01", "land02", "land03", "land04", "land15", "land21", "land22", "land23"]
	var is_meadow: bool = bg in ["meadow", "land05", "land06", "land08", "land11", "land13", "land16", "land18", "land25"]
	var is_night_stage: bool = bg == "land29"
	var is_night: bool = (mood == "night") or is_night_stage
	var is_warm_dark: bool = mood in ["festival", "sunset"]

	# 保持各自生态的三维雕塑结构：夜晚不强行覆盖非舞台生态，而是叠合月夜色温
	var family: String = "courtyard"
	if is_crystal:
		family = "crystal"
	elif is_snow:
		family = "snow"
	elif is_water:
		family = "water"
	elif is_indoor:
		family = "storybook"
	elif is_meadow:
		family = "meadow"
	elif is_night_stage:
		family = "night_stage"

	var t: Dictionary = {
		"family": family,
		"variant": "town_plaza",
		"bg": bg,
		"mood": mood,
		"is_water": is_water,
		"has_water_surface": has_water_surface,
		"is_crystal": is_crystal,
		"is_snow": is_snow,
		"is_desk": is_desk,
		"is_indoor": is_indoor,
		"is_night": is_night,
		"is_luminous": is_night or is_warm_dark,
		"top_color": Color("#ebd9bf"),
		"cap_color": Color("#ebd9bf"),
		"rim_color": Color("#c89868"),
		"trim_color": acc_soft.lerp(Color("#e8b85a"), 0.50),
		"accent_color": pri_soft.lerp(Color("#df7466"), 0.42),
		"base_color": Color("#b98456"),
		"rock_color": Color("#9c785c"),
		"foot_color": Color("#9f6b42"),
		"panel_color": Color("#f5ebda"),
		"panel_rim_color": Color("#d6b48c"),
		"shadow_color": Color("#3c2214"),
		"glow_color": Color("#ffbe5c"),
		"use_feet": true,
		"arch_style": "cloud_arch"
	}

	match family:
		"water":
			t["use_feet"] = false
			t["arch_style"] = "wave_arch"
			t["shadow_color"] = Color("#073644")
			t["panel_color"] = Color("#ecf6f8")
			t["panel_rim_color"] = Color("#6abdb8")
			if bg == "land30":
				# 心愿远航木栈道：前景为干燥实木甲板，不绘水面波纹，采用暖橡木栈台与木地板棕影
				t["variant"] = "harbor_raft"
				t["top_color"] = Color("#d8a46c")
				t["cap_color"] = Color("#d8a46c")
				t["base_color"] = Color("#99673e")
				t["rim_color"] = Color("#e2c79a")
				t["rock_color"] = Color("#7e8a88")
				t["trim_color"] = Color("#e5b55a")
				t["accent_color"] = Color("#df6d58")
				t["shadow_color"] = Color("#442616")
			elif bg == "land12":
				# 夏日海湾：暖金细沙小洲 + 漂流木板岸边
				t["variant"] = "sand_cove"
				t["top_color"] = Color("#e5be86")
				t["cap_color"] = Color("#eccb98")
				t["base_color"] = Color("#c49662")
				t["rim_color"] = Color("#65c2c6")
				t["rock_color"] = Color("#d6c2a6")
				t["trim_color"] = Color("#e8b658")
				t["accent_color"] = Color("#ef8268")
				t["shadow_color"] = Color("#0c4558")
			else:
				# stream 池塘小溪：曲线苔岸玩具小洲 + 蜂蜜实木绑扎木筏台面
				t["variant"] = "pond_islet"
				t["top_color"] = Color("#d9a46b")
				t["cap_color"] = Color("#6cb85b")
				t["base_color"] = Color("#98704a")
				t["rim_color"] = Color("#6bc470")
				t["rock_color"] = Color("#bfb5a2")
				t["trim_color"] = Color("#e2b35a")
				t["accent_color"] = Color("#f29aa8")
		"meadow":
			t["use_feet"] = false
			t["arch_style"] = "cloud_arch"
			t["panel_color"] = Color("#f6efe0")
			t["panel_rim_color"] = Color("#92c47e")
			if bg == "land13" or (bg == "meadow" and mood == "sunset"):
				# 秋天田野 / 夕阳山坡（如 a13-g126）：暖金橄榄苔草 + 红陶岩土剖面
				t["variant"] = "autumn_meadow"
				t["top_color"] = Color("#8fb654")
				t["cap_color"] = Color("#8fb654")
				t["base_color"] = Color("#985f3c")
				t["rim_color"] = Color("#b49a52")
				t["rock_color"] = Color("#b88864")
				t["trim_color"] = Color("#ecc05c")
				t["accent_color"] = Color("#f0d8a8")
				t["shadow_color"] = Color("#342412")
			elif bg in ["land08", "land11", "land18"]:
				# 果香花园 / 春日花市 / 朋友乐园：花叶波瓣绿底盘 + 暖褐沃土剖面
				t["variant"] = "flower_meadow"
				t["top_color"] = Color("#6ec268")
				t["cap_color"] = Color("#6ec268")
				t["base_color"] = Color("#9a6a44")
				t["rim_color"] = Color("#8ad47c")
				t["rock_color"] = Color("#c8b69c")
				t["trim_color"] = Color("#f0c258")
				t["accent_color"] = Color("#f492a6")
				t["shadow_color"] = Color("#1e4016")
			elif bg in ["land06", "land25"]:
				# 森林乐园 / 山河画卷：深翠森林苔藓 + 青褐页岩土层剖面
				t["variant"] = "forest_meadow"
				t["top_color"] = Color("#58ad64")
				t["cap_color"] = Color("#58ad64")
				t["base_color"] = Color("#7d624c")
				t["rim_color"] = Color("#70bd74")
				t["rock_color"] = Color("#8b8f8a")
				t["trim_color"] = Color("#e5be5e")
				t["accent_color"] = Color("#f2e4b8")
				t["shadow_color"] = Color("#163620")
			elif bg == "land16":
				# 音乐剧场草坪：绒草花坛 + 暖石土基剖面
				t["variant"] = "garden_terrace"
				t["top_color"] = Color("#72c068")
				t["cap_color"] = Color("#72c068")
				t["base_color"] = Color("#b89c7c")
				t["rim_color"] = Color("#dfd0b8")
				t["rock_color"] = Color("#cbbca4")
				t["trim_color"] = Color("#ecc262")
				t["accent_color"] = Color("#f28a9a")
				t["shadow_color"] = Color("#243e1c")
			else:
				# 晴日山坡草地 / 动物农场（如 a17-g169）：饱满阳光青苔草盖 + 阴影赭土岩层剖面
				t["variant"] = "sunny_meadow"
				t["top_color"] = Color("#6ebf58")
				t["cap_color"] = Color("#6ebf58")
				t["base_color"] = Color("#9b6a42")
				t["rim_color"] = Color("#86ce6c")
				t["rock_color"] = Color("#baa082")
				t["trim_color"] = Color("#ecc054")
				t["accent_color"] = Color("#fff2d4")
				t["shadow_color"] = Color("#1d3e14")
		"storybook":
			t["arch_style"] = "cloud_arch"
			t["shadow_color"] = Color("#3e2112")
			if is_desk:
				# 书桌：低矮精致胡桃木皮/亚麻硬壳手账本，贴稳桌面不抢笔筒与桌面层次
				t["variant"] = "desk_folio"
				t["top_color"] = Color("#f5ebd6")
				t["cap_color"] = Color("#eadbc0")
				t["base_color"] = Color("#8d5c3c")
				t["rim_color"] = Color("#b57c50")
				t["trim_color"] = Color("#dfb058")
				t["accent_color"] = Color("#cf5d54")
				t["foot_color"] = Color("#74482c")
				t["panel_color"] = Color("#f7efe0")
				t["panel_rim_color"] = Color("#caa278")
				t["use_feet"] = false
			elif bg == "room":
				# 粉色卧室（如 a24-g232）：青瓷布面精装立体书 + 奶油厚书页 + 珊瑚丝带 + 蜂蜜木小脚
				t["variant"] = "room_book"
				t["top_color"] = Color("#f7efdd")
				t["cap_color"] = Color("#ead8ba")
				t["base_color"] = Color("#4da396")
				t["rim_color"] = Color("#69bbae")
				t["trim_color"] = Color("#e5b85c")
				t["accent_color"] = Color("#e26b78")
				t["foot_color"] = Color("#bc7e4c")
				t["panel_color"] = Color("#f8f1e2")
				t["panel_rim_color"] = Color("#7ec4b8")
				t["use_feet"] = true
			elif bg in ["land01", "land02", "land21"]:
				# 心愿人家 / 暖暖小屋 / 晨光书屋：焦糖栗色布面典藏立体书
				t["variant"] = "warm_book"
				t["top_color"] = Color("#f6edd8")
				t["cap_color"] = Color("#e6d2b2")
				t["base_color"] = Color("#a86442")
				t["rim_color"] = Color("#c47e58")
				t["trim_color"] = Color("#e5b656")
				t["accent_color"] = Color("#d85e54")
				t["foot_color"] = Color("#8c5234")
				t["panel_color"] = Color("#f7efe0")
				t["panel_rim_color"] = Color("#d6aa7e")
				t["use_feet"] = true
			elif bg in ["land03", "land04"]:
				# 彩虹厨房 / 玩具工坊：暖杏陶红/松石手工硬壳立体书
				t["variant"] = "craft_book"
				t["top_color"] = Color("#f7efdc")
				t["cap_color"] = Color("#e8d6b8")
				t["base_color"] = Color("#c67452") if bg == "land03" else Color("#4a9b96")
				t["rim_color"] = Color("#dd8e68") if bg == "land03" else Color("#66b5ae")
				t["trim_color"] = Color("#e6b958")
				t["accent_color"] = Color("#56b0a0") if bg == "land03" else Color("#e4785c")
				t["foot_color"] = Color("#a4683e")
				t["panel_color"] = Color("#f7f0e2")
				t["panel_rim_color"] = Color("#dfba90")
				t["use_feet"] = true
			else:
				# 彩笔画室 / 探秘学校 / 科学小站：靛青/藕紫布面硬壳画册立体书
				t["variant"] = "studio_book"
				t["top_color"] = Color("#f6efe0")
				t["cap_color"] = Color("#e5d8c2")
				t["base_color"] = Color("#6b629a") if bg in ["land15", "land23"] else Color("#537aa8")
				t["rim_color"] = Color("#857cb6") if bg in ["land15", "land23"] else Color("#6d95c2")
				t["trim_color"] = Color("#e4b95c")
				t["accent_color"] = Color("#e2788a")
				t["foot_color"] = Color("#9b6f4a")
				t["panel_color"] = Color("#f5f0e8")
				t["panel_rim_color"] = Color("#a8a2cc")
				t["use_feet"] = true
		"crystal":
			# 月亮山谷（land07）：切面紫晶月石阶梯小洲，绝不毁坏晶体层次
			t["variant"] = "moon_crystal"
			t["top_color"] = Color("#d2d6ee")
			t["cap_color"] = Color("#968cd8")
			t["base_color"] = Color("#54528e")
			t["rim_color"] = Color("#867ed0")
			t["rock_color"] = Color("#7672b6")
			t["trim_color"] = Color("#ecc870")
			t["accent_color"] = Color("#a6e2f5")
			t["foot_color"] = Color("#46467a")
			t["panel_color"] = Color("#e6eaf8")
			t["panel_rim_color"] = Color("#928ed4")
			t["shadow_color"] = Color("#121642")
			t["use_feet"] = false
			t["arch_style"] = "wave_arch"
		"snow":
			# 冬雪小镇（land14，如 a14-g130）：暖石木屋基座 + 厚实起伏奶油冰蓝雪檐（不惨白、不过曝）
			t["variant"] = "snow_cottage"
			t["top_color"] = Color("#e4eef8")
			t["cap_color"] = Color("#e4eef8")
			t["base_color"] = Color("#a87b56")
			t["rim_color"] = Color("#90857e")
			t["rock_color"] = Color("#9e948c")
			t["trim_color"] = Color("#dfb664")
			t["accent_color"] = Color("#c8dcf0")
			t["foot_color"] = Color("#8a664c")
			t["panel_color"] = Color("#edf4fb")
			t["panel_rim_color"] = Color("#9bc4e2")
			t["shadow_color"] = Color("#243652")
			t["use_feet"] = true
			t["arch_style"] = "cloud_arch"
		"night_stage":
			# 星光舞台（land29）：天鹅绒深靛与古铜金弧形微缩剧场台
			t["variant"] = "star_stage"
			t["top_color"] = Color("#dfd3c0")
			t["cap_color"] = Color("#dfd3c0")
			t["base_color"] = Color("#3e487a")
			t["rim_color"] = Color("#c99c4e")
			t["trim_color"] = Color("#e8be62")
			t["accent_color"] = Color("#d86c8c")
			t["foot_color"] = Color("#363e6a")
			t["panel_color"] = Color("#e4e9f6")
			t["panel_rim_color"] = Color("#cfa85a")
			t["shadow_color"] = Color("#090f2e")
			t["use_feet"] = true
			t["arch_style"] = "cloud_arch"
		_:
			# 庭院 / 城堡 / 灯会 / 小院 / 小镇石阶微缩展台
			t["use_feet"] = true
			t["arch_style"] = "cloud_arch"
			if bg == "land27":
				# 故事城堡（如 a27-g267）：暖玫瑰砂岩台面 + 陶粉石雕底座 + 古铜包角，融入暖桃石砖广场
				t["variant"] = "castle_plaza"
				t["top_color"] = Color("#e6cbb0")
				t["cap_color"] = Color("#e6cbb0")
				t["base_color"] = Color("#b07868")
				t["rim_color"] = Color("#c8937e")
				t["trim_color"] = Color("#dfb25a")
				t["accent_color"] = Color("#9b6f94")
				t["foot_color"] = Color("#966152")
				t["panel_color"] = Color("#f4e8dc")
				t["panel_rim_color"] = Color("#d2a494")
				t["shadow_color"] = Color("#3e1e1c")
			elif bg == "land26" or mood == "festival":
				# 节日灯会：暖杏石台 + 朱漆暖木雕座 + 古金护角
				t["variant"] = "festival_dais"
				t["top_color"] = Color("#ebd1ae")
				t["cap_color"] = Color("#ebd1ae")
				t["base_color"] = Color("#b45848")
				t["rim_color"] = Color("#d89a56")
				t["trim_color"] = Color("#e6ba56")
				t["accent_color"] = Color("#d96454")
				t["foot_color"] = Color("#8f4438")
				t["panel_color"] = Color("#f6ead8")
				t["panel_rim_color"] = Color("#dfaa78")
				t["shadow_color"] = Color("#381822")
			elif bg == "land28":
				# 中华小院：米宣青石台 + 柚木底座 + 温润青瓷凹槽
				t["variant"] = "oriental_court"
				t["top_color"] = Color("#e7dac4")
				t["cap_color"] = Color("#e7dac4")
				t["base_color"] = Color("#8d5c3e")
				t["rim_color"] = Color("#5d9c8a")
				t["trim_color"] = Color("#dfb05a")
				t["accent_color"] = Color("#c85e4e")
				t["foot_color"] = Color("#73482f")
				t["panel_color"] = Color("#f4ede0")
				t["panel_rim_color"] = Color("#8cb8a8")
				t["shadow_color"] = Color("#342116")
			else:
				# 城镇广场 / 街道 / 车站 / 钟楼 / 茶会 / 操场：暖米石灰岩 + 蜂蜜雕木基座
				t["variant"] = "town_plaza"
				t["top_color"] = Color("#eadbc4")
				t["cap_color"] = Color("#eadbc4")
				t["base_color"] = Color("#bf8858")
				t["rim_color"] = Color("#9b7d64") if mood == "sunset" else Color("#72b3a2")
				t["trim_color"] = Color("#dfb25a")
				t["accent_color"] = pri_soft.lerp(Color("#d87864"), 0.45)
				t["foot_color"] = Color("#9c6a42")
				t["panel_color"] = Color("#f5ede0")
				t["panel_rim_color"] = Color("#c8ae8e")
				t["shadow_color"] = Color("#3c2416")

	# 非舞台/非晶体的夜晚关卡：保留原生态雕塑造型，叠加优雅月夜色温与防过曝控制
	if is_night and family != "night_stage" and family != "crystal":
		_apply_night_grade(t)
	elif mood == "sunset" and family in ["courtyard", "water", "storybook"]:
		var tc_s: Color = t["top_color"]
		var sc_s: Color = t["shadow_color"]
		t["top_color"] = tc_s.lerp(Color("#f0c8a4"), 0.14)
		t["shadow_color"] = sc_s.lerp(Color("#3a1922"), 0.36)

	return t


func _apply_night_grade(t: Dictionary) -> void:
	var dusk: Color = Color("#4d5d8c")
	var top_c: Color = t["top_color"]
	var cap_c: Color = t["cap_color"]
	var base_c: Color = t["base_color"]
	var rim_c: Color = t["rim_color"]
	var foot_c: Color = t["foot_color"]
	var sh_c: Color = t["shadow_color"]

	t["top_color"] = top_c.lerp(dusk, 0.20).darkened(0.06)
	t["cap_color"] = cap_c.lerp(dusk, 0.22).darkened(0.06)
	t["base_color"] = base_c.lerp(Color("#384776"), 0.28)
	t["rim_color"] = rim_c.lerp(Color("#cfa858"), 0.30)
	t["foot_color"] = foot_c.lerp(Color("#303e68"), 0.30)
	t["shadow_color"] = sh_c.lerp(Color("#091030"), 0.65)


# ==============================================================================
# 3. 前景三维包围盒与拓扑结构分析（零改动逻辑节点，精准判别悬空与承托需求）
# ==============================================================================

func _world_abs_scale(scene, nid: String) -> Vector3:
	var sx: float = absf(float(scene._stage_scale))
	var sy: float = sx
	var sz: float = sx
	var cur: String = nid
	var guard: int = 0
	while cur != "" and scene.nodes.has(cur) and guard < 8:
		guard += 1
		var rec: Dictionary = scene.nodes[cur]
		var sc: Vector3 = rec["scale"]
		sx *= absf(sc.x)
		sy *= absf(sc.y)
		sz *= absf(sc.z)
		cur = str(rec["parent"])
	return Vector3(sx, sy, sz)


func _root_ancestor(scene, nid: String) -> String:
	var cur: String = nid
	var guard: int = 0
	while cur != "" and scene.nodes.has(cur) and guard < 8:
		guard += 1
		var pid: String = str(scene.nodes[cur]["parent"])
		if pid == "" or not scene.nodes.has(pid):
			return cur
		cur = pid
	return cur


func _analyze_stage(scene) -> Dictionary:
	var vis_min_x: float = 1e9
	var vis_max_x: float = -1e9
	var vis_min_y: float = 1e9
	var vis_max_y: float = -1e9
	var all_min_z: float = 1e9
	var vis_count: int = 0

	var all_min_x: float = 1e9
	var all_max_x: float = -1e9
	var all_min_y: float = 1e9
	var all_max_y: float = -1e9
	var all_count: int = 0

	var cluster_map: Dictionary = {}
	var solid_boxes: Array = []
	var leg_candidates: Array = []
	var foot_caps: Array = []
	var span_beams: Array = []

	for nid_raw in scene.nodes_order:
		var nid: String = str(nid_raw)
		var rec: Dictionary = scene.nodes[nid]
		var shape: String = str(rec["shape"])
		if shape == "group":
			continue
		if bool(rec["is_beam"]) or bool(rec["is_halo_orb"]) or bool(rec["is_light_pool"]):
			continue

		var wp: Vector3 = scene.node_world_design_pos(nid)
		var wsc: Vector3 = _world_abs_scale(scene, nid)
		var rx: float = maxf(4.0, float(rec["bound_rx"]) * wsc.x)
		var ry: float = maxf(4.0, float(rec["bound_ry"]) * wsc.y)
		var eff_bot_local: float = maxf(4.0, float(rec["bound_bottom"]) - float(rec.get("bottom_trim", 0.0)))
		var bot_e: float = eff_bot_local * wsc.y
		var dep: float = maxf(4.0, float(rec["bound_depth"]) * wsc.z)

		var l_x: float = wp.x - rx
		var r_x: float = wp.x + rx
		var t_y: float = wp.y - ry
		var b_y: float = wp.y + bot_e
		var z_back: float = wp.z - dep

		# 全部实体（含初始隐藏节点）均参与深度保护，杜绝交互后显露的部件被舞台遮挡
		all_min_z = minf(all_min_z, z_back)
		all_min_x = minf(all_min_x, l_x)
		all_max_x = maxf(all_max_x, r_x)
		all_min_y = minf(all_min_y, t_y)
		all_max_y = maxf(all_max_y, b_y)
		all_count += 1

		if not scene.is_node_visible(nid):
			continue

		vis_min_x = minf(vis_min_x, l_x)
		vis_max_x = maxf(vis_max_x, r_x)
		vis_min_y = minf(vis_min_y, t_y)
		vis_max_y = maxf(vis_max_y, b_y)
		vis_count += 1

		var mat_name: String = str(rec["mat"])
		var w_full: float = rx * 2.0
		var h_full: float = ry + bot_e
		if shape == "box" and mat_name != "slot" and mat_name != "glow":
			solid_boxes.append({
				"id": nid,
				"l": l_x,
				"r": r_x,
				"t": t_y,
				"b": b_y,
				"w": w_full,
				"h": h_full,
				"cx": wp.x,
				"cy": wp.y
			})
		if (shape in ["box", "cyl", "capsule"]) and mat_name != "slot" and mat_name != "glow":
			if w_full <= 64.0 and h_full >= 28.0 and h_full >= w_full * 0.55:
				leg_candidates.append({
					"id": nid,
					"cx": wp.x,
					"l": l_x,
					"r": r_x,
					"t": t_y,
					"b": b_y,
					"w": w_full,
					"h": h_full,
					"z_back": z_back
				})
			if w_full >= 140.0:
				span_beams.append({
					"id": nid,
					"l": l_x,
					"r": r_x,
					"t": t_y,
					"b": b_y,
					"w": w_full,
					"h": h_full
				})
		if (shape in ["box", "cyl", "oval"]) and mat_name != "slot" and mat_name != "glow" and w_full <= 88.0 and h_full <= 34.0:
			foot_caps.append({
				"id": nid,
				"cx": wp.x,
				"l": l_x,
				"r": r_x,
				"t": t_y,
				"b": b_y,
				"w": w_full,
				"z_back": z_back
			})

		var root_id: String = _root_ancestor(scene, nid)
		if not cluster_map.has(root_id):
			cluster_map[root_id] = {
				"id": root_id,
				"min_x": l_x,
				"max_x": r_x,
				"min_y": t_y,
				"max_y": b_y,
				"min_z": z_back,
				"count": 1,
				"is_light_only": mat_name in ["glow", "frost"]
			}
		else:
			var cl: Dictionary = cluster_map[root_id]
			cl["min_x"] = minf(float(cl["min_x"]), l_x)
			cl["max_x"] = maxf(float(cl["max_x"]), r_x)
			cl["min_y"] = minf(float(cl["min_y"]), t_y)
			cl["max_y"] = maxf(float(cl["max_y"]), b_y)
			cl["min_z"] = minf(float(cl["min_z"]), z_back)
			cl["count"] = int(cl["count"]) + 1
			if not (mat_name in ["glow", "frost"]):
				cl["is_light_only"] = false

	if all_count == 0:
		return {"valid": false}
	if vis_count == 0:
		vis_min_x = all_min_x
		vis_max_x = all_max_x
		vis_min_y = all_min_y
		vis_max_y = all_max_y

	# 判别是否已有落地桌腿/柱脚的完整家具（如邮局长桌、厨房桌台、天台木台、海港木架），并提取真实脚底位置
	var raw_grounded_legs: Array = []
	for leg_raw in leg_candidates:
		var leg: Dictionary = leg_raw
		var leg_id: String = str(leg["id"])
		var leg_cx: float = float(leg["cx"])
		var leg_l: float = float(leg["l"])
		var leg_r: float = float(leg["r"])
		var leg_t: float = float(leg["t"])
		var leg_b: float = float(leg["b"])
		var leg_w: float = float(leg["w"])
		var leg_z: float = float(leg["z_back"])
		if leg_b < vis_max_y - 30.0:
			continue
		# 合并紧贴在腿/柱正下方的窄脚墩，使脚底纵坐标与宽度对齐真实着地面
		for fc_raw in foot_caps:
			var fc: Dictionary = fc_raw
			if str(fc["id"]) == leg_id:
				continue
			var fc_cx: float = float(fc["cx"])
			var fc_w: float = float(fc["w"])
			var fc_t: float = float(fc["t"])
			var fc_b: float = float(fc["b"])
			if absf(fc_cx - leg_cx) <= maxf(leg_w, fc_w) * 0.48 and fc_t <= leg_b + 8.0 and fc_b >= leg_b - 4.0:
				leg_b = maxf(leg_b, fc_b)
				leg_l = minf(leg_l, float(fc["l"]))
				leg_r = maxf(leg_r, float(fc["r"]))
				leg_w = leg_r - leg_l
				leg_cx = (leg_l + leg_r) * 0.5
				leg_z = minf(leg_z, float(fc["z_back"]))
		if leg_b >= vis_max_y - 22.0 and leg_b >= 516.0:
			raw_grounded_legs.append({
				"cx": leg_cx,
				"l": leg_l,
				"r": leg_r,
				"t": leg_t,
				"b": leg_b,
				"w": leg_w,
				"z_back": leg_z
			})

	# 按 X 升序整理并合并同侧重叠/前后成对腿位，避免脚底阴影重复叠黑
	for i in range(1, raw_grounded_legs.size()):
		var key_leg: Dictionary = raw_grounded_legs[i]
		var key_x: float = float(key_leg["cx"])
		var j: int = i - 1
		while j >= 0 and float((raw_grounded_legs[j] as Dictionary)["cx"]) > key_x:
			raw_grounded_legs[j + 1] = raw_grounded_legs[j]
			j -= 1
		raw_grounded_legs[j + 1] = key_leg

	var grounded_legs: Array = []
	for gl_raw in raw_grounded_legs:
		var gl: Dictionary = gl_raw
		if not grounded_legs.is_empty():
			var prev: Dictionary = grounded_legs[grounded_legs.size() - 1]
			if absf(float(gl["cx"]) - float(prev["cx"])) <= 28.0:
				var nl: float = minf(float(prev["l"]), float(gl["l"]))
				var nr: float = maxf(float(prev["r"]), float(gl["r"]))
				prev["l"] = nl
				prev["r"] = nr
				prev["cx"] = (nl + nr) * 0.5
				prev["w"] = nr - nl
				prev["t"] = minf(float(prev["t"]), float(gl["t"]))
				prev["b"] = maxf(float(prev["b"]), float(gl["b"]))
				prev["z_back"] = minf(float(prev["z_back"]), float(gl["z_back"]))
				continue
		grounded_legs.append(gl)

	var has_grounded_legs: bool = false
	var furniture_support_top_y: float = 0.0
	if grounded_legs.size() >= 2:
		var first_leg: Dictionary = grounded_legs[0]
		var last_leg: Dictionary = grounded_legs[grounded_legs.size() - 1]
		var first_cx: float = float(first_leg["cx"])
		var last_cx: float = float(last_leg["cx"])
		if last_cx - first_cx >= 160.0:
			var min_leg_t: float = 1e9
			var max_leg_b: float = -1e9
			for lg_raw in grounded_legs:
				var lg: Dictionary = lg_raw
				min_leg_t = minf(min_leg_t, float(lg["t"]))
				max_leg_b = maxf(max_leg_b, float(lg["b"]))
			# 校验结构支持关系：必须有跨接桌面/横梁相连，且两腿之间底部未封死为齐底厚底板
			var has_flush_bottom_slab: bool = false
			var has_connecting_beam: bool = false
			var best_beam_top: float = -1e9
			for bm_raw in span_beams:
				var bm: Dictionary = bm_raw
				var bm_l: float = float(bm["l"])
				var bm_r: float = float(bm["r"])
				var bm_t: float = float(bm["t"])
				var bm_b: float = float(bm["b"])
				if bm_l <= first_cx + 16.0 and bm_r >= last_cx - 16.0 and bm_b >= max_leg_b - 6.0:
					has_flush_bottom_slab = true
					break
				if bm_b >= min_leg_t - 24.0 and bm_t <= max_leg_b - 16.0 and bm_b <= max_leg_b - 6.0:
					var covered_legs: int = 0
					for lg_raw2 in grounded_legs:
						var lg2: Dictionary = lg_raw2
						var lg_cx: float = float(lg2["cx"])
						var lg_reach: float = float(lg2["w"]) * 0.75 + 14.0
						if bm_l <= lg_cx + lg_reach and bm_r >= lg_cx - lg_reach:
							covered_legs += 1
					if covered_legs >= 2:
						has_connecting_beam = true
						best_beam_top = maxf(best_beam_top, bm_t)
			if not has_flush_bottom_slab and has_connecting_beam:
				has_grounded_legs = true
				furniture_support_top_y = best_beam_top

	# 判别无落地细腿但已自带宽实心着地基座的超低主体，避免底部强塞突兀垫条
	var has_grounded_plinth: bool = false
	if not has_grounded_legs and vis_max_y >= 544.0:
		var req_plinth_w: float = maxf(220.0, (vis_max_x - vis_min_x) * 0.62)
		for bm_raw2 in span_beams:
			var bm2: Dictionary = bm_raw2
			if float(bm2["w"]) >= req_plinth_w and float(bm2["b"]) >= vis_max_y - 12.0:
				has_grounded_plinth = true
				break

	# 判别前景是否已自带大型竖向实心背板/房屋正面/大镜框
	var has_built_in_backdrop: bool = false
	var upper_cover_w: float = 0.0
	for sb_raw in solid_boxes:
		var sb: Dictionary = sb_raw
		var sw: float = float(sb["w"])
		var sh: float = float(sb["h"])
		var sb_t: float = float(sb["t"])
		if sw >= 175.0 and sh >= 135.0 and sb_t <= vis_max_y - 130.0:
			has_built_in_backdrop = true
			break
		if sw >= 110.0 and sh >= 140.0 and sb_t <= vis_max_y - 140.0:
			upper_cover_w += sw
	if upper_cover_w >= 260.0:
		has_built_in_backdrop = true

	var clusters: Array = []
	for k in cluster_map:
		var c: Dictionary = cluster_map[k]
		c["w"] = float(c["max_x"]) - float(c["min_x"])
		c["h"] = float(c["max_y"]) - float(c["min_y"])
		c["cx"] = (float(c["min_x"]) + float(c["max_x"])) * 0.5
		c["cy"] = (float(c["min_y"]) + float(c["max_y"])) * 0.5
		clusters.append(c)

	var wall_floaters: Array = []
	var pin_floaters: Array = []
	var raised_supports: Array = []
	var grounded_props: Array = []

	for c_raw in clusters:
		var c: Dictionary = c_raw
		var c_min_x: float = float(c["min_x"])
		var c_max_x: float = float(c["max_x"])
		var c_max_y: float = float(c["max_y"])
		var c_w: float = float(c["w"])
		var c_h: float = float(c["h"])
		var gap_to_floor: float = vis_max_y - c_max_y

		if gap_to_floor <= 28.0:
			grounded_props.append(c)
			continue

		var supported_below: bool = false
		for o_raw in clusters:
			var o: Dictionary = o_raw
			if str(o["id"]) == str(c["id"]):
				continue
			var overlap_x: float = minf(c_max_x, float(o["max_x"])) - maxf(c_min_x, float(o["min_x"]))
			if overlap_x < minf(c_w, float(o["w"])) * 0.22:
				continue
			var o_top: float = float(o["min_y"])
			var o_bot: float = float(o["max_y"])
			if o_bot > c_max_y + 12.0 and o_top <= c_max_y + 28.0:
				supported_below = true
				break

		if supported_below:
			continue

		if gap_to_floor <= 118.0 and c_w >= 46.0 and c_max_y >= vis_max_y - 118.0:
			raised_supports.append(c)
		elif c_w <= 116.0 and c_h <= 76.0 and gap_to_floor >= 45.0:
			pin_floaters.append(c)
		elif c_w >= 72.0 or c_h >= 66.0:
			wall_floaters.append(c)
		else:
			pin_floaters.append(c)

	return {
		"valid": true,
		"vis_min_x": vis_min_x,
		"vis_max_x": vis_max_x,
		"vis_min_y": vis_min_y,
		"vis_max_y": vis_max_y,
		"all_min_z": all_min_z,
		"has_grounded_legs": has_grounded_legs,
		"grounded_legs": grounded_legs,
		"has_grounded_plinth": has_grounded_plinth,
		"furniture_support_top_y": furniture_support_top_y,
		"has_built_in_backdrop": has_built_in_backdrop,
		"clusters": clusters,
		"wall_floaters": wall_floaters,
		"pin_floaters": pin_floaters,
		"raised_supports": raised_supports,
		"grounded_props": grounded_props
	}


# ==============================================================================
# 4. 底座尺寸、正交厚度分配、双端安全区与严格前景后置深度计算
# ==============================================================================

func _compute_display_layout(info: Dictionary, theme: Dictionary) -> Dictionary:
	var vmin_x: float = float(info["vis_min_x"])
	var vmax_x: float = float(info["vis_max_x"])
	var vmin_y: float = float(info["vis_min_y"])
	var vmax_y: float = float(info["vis_max_y"])
	var span_x: float = maxf(120.0, vmax_x - vmin_x)

	var family: String = str(theme["family"])
	var is_organic: bool = family in ["water", "meadow", "crystal"]
	var is_desk: bool = bool(theme["is_desk"])
	var has_grounded_legs: bool = bool(info["has_grounded_legs"])
	var has_grounded_plinth: bool = bool(info["has_grounded_plinth"])

	# 分流四种承托形态：落地腿家具与超低着地主体仅用精准方向柔影，零星超低散件用收窄协调低垫，常规微缩场景保留完整七大生态雕塑底座
	var base_mode: String = "full"
	if has_grounded_legs:
		base_mode = "grounded_legs"
	elif vmax_y >= 548.0 or has_grounded_plinth:
		base_mode = "shadow_only"
	elif vmax_y >= 544.0:
		base_mode = "low_mat"
	var pad_mode: bool = base_mode != "full"

	var pad_x: float = clampf(span_x * 0.045 + 18.0, 20.0, 34.0) if base_mode == "low_mat" else clampf(span_x * 0.095 + (40.0 if is_organic else 30.0), 34.0, 68.0)
	var safe_l: float = minf(SAFE_LEFT_X, maxf(HARD_LEFT_X, vmin_x - 10.0))
	var safe_r: float = maxf(SAFE_RIGHT_X, minf(HARD_RIGHT_X, vmax_x + 10.0))
	var deck_l: float = maxf(vmin_x - pad_x, safe_l)
	var deck_r: float = minf(vmax_x + pad_x, safe_r)
	var deck_w: float = deck_r - deck_l
	var deck_cx: float = (deck_l + deck_r) * 0.5
	if deck_w < 276.0:
		deck_w = 276.0
		deck_cx = clampf(deck_cx, safe_l + 138.0, safe_r - 138.0)
		deck_l = deck_cx - 138.0
		deck_r = deck_cx + 138.0

	var avail_below: float = maxf(10.0, HARD_BOT_Y - vmax_y)
	var want_feet: bool = bool(theme["use_feet"])

	# 正交正面投影：适度加大俯仰角与立体厚度，使道具稳坐台面中前部、后景台面纵深与前立面雕塑清晰可读
	var tilt_x: float = 0.31 if is_organic else (0.27 if is_desk else 0.30)
	var deck_depth: float = 110.0 if is_organic else (92.0 if is_desk else 104.0)
	var want_h: float = 34.0 if is_organic else (22.0 if is_desk else (30.0 if family == "storybook" else 32.0))
	var foot_h: float = 9.5 if want_feet else 0.0
	var deck_h: float = want_h
	var front_margin: float = 5.0
	var deck_cy: float = vmax_y + 12.0

	if base_mode == "grounded_legs" or base_mode == "shadow_only":
		deck_h = 0.0
		deck_depth = 60.0
		tilt_x = 0.25
		foot_h = 0.0
		front_margin = 4.0
		deck_cy = minf(vmax_y, HARD_BOT_Y)
	elif base_mode == "low_mat":
		tilt_x = 0.22
		deck_depth = 62.0
		foot_h = 0.0
		front_margin = 4.0
		var low_avail: float = maxf(6.0, HARD_BOT_Y - vmax_y)
		deck_h = clampf(low_avail * 0.90, 6.5, 10.0)
		var low_hh: float = deck_h * 0.5 * cos(tilt_x)
		var low_hd: float = deck_depth * 0.5 * sin(tilt_x)
		deck_cy = minf(vmax_y + 2.0, HARD_BOT_Y - (low_hh + low_hd))
	else:
		# 连续自适应压缩：严格保证 deck_bot_y <= HARD_BOT_Y（556），且前景道具稳落台面绝不悬空
		if avail_below < 36.0:
			foot_h = 0.0
			tilt_x = minf(tilt_x, 0.26)
			deck_depth = minf(deck_depth, 88.0)
		elif avail_below < 44.0 and foot_h > 0.0:
			foot_h = clampf((avail_below - 34.0) * 0.85, 5.5, 9.0)

		front_margin = clampf(minf(deck_depth * sin(tilt_x) * 0.31, avail_below * 0.24), 5.0, 11.0)
		var wall_budget: float = maxf(14.0, (avail_below - front_margin - foot_h) / maxf(0.85, cos(tilt_x)))
		deck_h = clampf(wall_budget, 14.0, want_h)

		var hh_proj: float = deck_h * 0.5 * cos(tilt_x)
		var hd_proj: float = deck_depth * 0.5 * sin(tilt_x)
		# 道具底缘落在顶面前缘偏内 front_margin 处，同时留出后方 receding 台面纵深
		var ideal_cy: float = vmax_y + front_margin - hd_proj + hh_proj
		var max_cy: float = maxf(412.0, HARD_BOT_Y - (hh_proj + hd_proj) - foot_h)
		deck_cy = clampf(ideal_cy, 412.0, max_cy)

	var no_deck_body: bool = base_mode == "grounded_legs" or base_mode == "shadow_only"
	var half_y_proj: float = 0.0 if no_deck_body else (deck_depth * 0.5 * sin(tilt_x) + deck_h * 0.5 * cos(tilt_x))
	# 为前拱弧、垂落雪檐/苔草裙边、书签丝带与岸边鹅卵石预留 18px 前向 Z 护边，100% 防穿模
	var front_z_ext: float = 18.0 if no_deck_body else ((deck_depth * 0.5 + 18.0) * cos(tilt_x) + (deck_h * 0.5 + 6.0) * sin(tilt_x))
	var deck_bot_y: float = vmax_y if no_deck_body else (deck_cy + half_y_proj + foot_h)
	var deck_top_edge_y: float = deck_cy - half_y_proj
	var top_surface_cy: float = deck_cy - deck_h * 0.5 * cos(tilt_x)

	# 严格前景后置安全 Z 平面（正交投影下大小零变化、100% 免疫任何交互道具遮挡与穿模）
	var safe_front_z: float = clampf(minf(float(info["all_min_z"]) - 10.0, -28.0), -820.0, -26.0)
	var deck_fx_z: float = safe_front_z - 2.0
	var deck_z: float = safe_front_z - 8.0 - front_z_ext
	var backdrop_z: float = deck_z - front_z_ext - 12.0
	var ground_sh_z: float = (safe_front_z - 12.0) if no_deck_body else (deck_z - front_z_ext - 24.0)

	return {
		"base_mode": base_mode,
		"pad_mode": pad_mode,
		"deck_l": deck_l,
		"deck_r": deck_r,
		"deck_w": deck_w,
		"deck_cx": deck_cx,
		"deck_cy": deck_cy,
		"deck_h": deck_h,
		"deck_depth": deck_depth,
		"tilt_x": tilt_x,
		"foot_h": foot_h,
		"half_y_proj": half_y_proj,
		"front_z_ext": front_z_ext,
		"deck_bot_y": deck_bot_y,
		"deck_top_edge_y": deck_top_edge_y,
		"top_surface_cy": top_surface_cy,
		"vis_min_y": vmin_y,
		"vis_max_y": vmax_y,
		"safe_front_z": safe_front_z,
		"deck_fx_z": deck_fx_z,
		"deck_z": deck_z,
		"backdrop_z": backdrop_z,
		"ground_sh_z": ground_sh_z
	}


# ==============================================================================
# 5. 实体触感微纹理工厂与零新增变体材质系统（全部复用于 stage.toys.meshes 常量键）
# ==============================================================================

func _get_tex(stage, kind: String) -> ImageTexture:
	var mdict: Dictionary = stage.toys.meshes
	var key: String = "_sdtex_" + kind
	if mdict.has(key):
		return mdict[key]

	var is_fx: bool = kind in ["ripple", "warm_glow"]
	var sz: int = 64 if is_fx else 128
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(sz * sz * 4)
	var idx: int = 0
	for y in range(sz):
		var fy: float = float(y) / float(sz)
		for x in range(sz):
			var fx: float = float(x) / float(sz)
			var r_f: float = 1.0
			var g_f: float = 1.0
			var b_f: float = 1.0
			var a_f: float = 1.0
			var micro: float = (
				sin((fx * 5.0 + fy * 3.0) * TAU) * 0.34
				+ cos((fx * 7.0 - fy * 6.0) * TAU) * 0.33
				+ sin((fx * 11.0 + fy * 9.0) * TAU) * 0.33
			)
			match kind:
				"wood":
					# 温润手作蜂蜜木纹（清晰年轮与柔和木板丝纹，告别平塑料）
					var warp: float = sin(fx * TAU) * 0.058 + cos(fx * TAU * 2.0 + fy * TAU) * 0.025
					var ring: float = sin((fy * 4.5 + warp) * TAU) * 0.5 + 0.5
					var grain: float = sin((fy * 13.0 + warp * 1.4) * TAU) * 0.5 + 0.5
					var plank: float = sin(fy * TAU * 3.0) * 0.026
					var tone: float = 0.805 + ring * 0.085 + grain * 0.052 + plank + micro * 0.012
					var dk: float = clampf(1.0 - tone, 0.0, 0.25)
					r_f = clampf(tone * (1.018 + dk * 0.06), 0.76, 0.99)
					g_f = clampf(tone * (0.985 - dk * 0.04), 0.72, 0.98)
					b_f = clampf(tone * (0.935 - dk * 0.14), 0.66, 0.96)
				"earth":
					# 剖面岩土与红陶壤层纹理（柔和水平土层起伏 + 细碎微砾颗粒感）
					var wave_e: float = sin(fx * TAU * 2.0) * 0.045 + cos(fx * TAU * 3.0 + fy * TAU) * 0.022
					var strata: float = sin((fy * 5.0 + wave_e) * TAU) * 0.5 + 0.5
					var clod: float = (sin((fx * 6.0 + fy * 5.0) * TAU) * cos((fx * 4.0 - fy * 7.0) * TAU)) * 0.5 + 0.5
					var speck: float = maxf(0.0, sin((fx * 13.0 + fy * 17.0) * TAU) * cos((fx * 19.0 - fy * 11.0) * TAU))
					var ev: float = 0.780 + strata * 0.088 + clod * 0.055 + speck * 0.036 + micro * 0.016
					r_f = clampf(ev * 1.022, 0.74, 0.99)
					g_f = clampf(ev * 0.984, 0.70, 0.97)
					b_f = clampf(ev * 0.942, 0.65, 0.94)
				"moss":
					# 绒感手绘苔草斑驳微纹（有机日光斑驳 + 柔和绒草颗粒）
					var patch1: float = sin((fx * 3.0 + fy * 2.0) * TAU) * 0.5 + 0.5
					var patch2: float = cos((fx * 5.0 - fy * 4.0) * TAU) * 0.5 + 0.5
					var tuft_n: float = sin((fx * 15.0 + fy * 12.0) * TAU) * 0.5 + 0.5
					var mv: float = 0.830 + patch1 * 0.068 + patch2 * 0.046 + tuft_n * 0.028 + micro * 0.014
					r_f = clampf(mv * 0.985, 0.78, 0.99)
					g_f = clampf(mv * 1.016, 0.82, 1.0)
					b_f = clampf(mv * 0.960, 0.76, 0.97)
				"stone":
					# 温润雕刻砂岩/童话石灰岩肌理（柔和云雾矿斑 + 细琢磨砂感）
					var mottle1: float = sin((fx * 3.0 - fy * 4.0) * TAU) * 0.5 + 0.5
					var mottle2: float = cos((fx * 7.0 + fy * 5.0) * TAU) * 0.5 + 0.5
					var pore: float = maxf(0.0, sin((fx * 14.0 - fy * 16.0) * TAU)) * 0.026
					var sv: float = 0.840 + mottle1 * 0.062 + mottle2 * 0.042 - pore + micro * 0.014
					r_f = clampf(sv * 1.010, 0.80, 0.99)
					g_f = clampf(sv * 0.998, 0.79, 0.98)
					b_f = clampf(sv * 0.982, 0.77, 0.97)
				"paper":
					# 温润无格纹水彩棉纸/厚书页肌理（告别暗灰斜格纹）
					var cloud_p: float = sin((fx * 2.0 + fy * 3.0) * TAU) * 0.5 + 0.5
					var fiber_p: float = cos((fx * 9.0 + fy * 6.0) * TAU) * 0.5 + 0.5
					var pv: float = 0.900 + cloud_p * 0.042 + fiber_p * 0.024 + micro * 0.010
					r_f = clampf(pv * 1.008, 0.86, 0.99)
					g_f = clampf(pv * 0.998, 0.85, 0.98)
					b_f = clampf(pv * 0.978, 0.83, 0.96)
				"page_edge":
					# 厚立体书页侧边叠页纹理（细腻叠纸层纹 + 暖米杏阴暗起伏）
					var ripple_p: float = sin(fx * TAU * 2.0) * 0.016
					var leaf_s: float = sin(((fy + ripple_p) * 16.0) * TAU) * 0.5 + 0.5
					var group_s: float = sin(((fy + ripple_p * 0.5) * 4.0) * TAU) * 0.5 + 0.5
					var pev: float = 0.790 + leaf_s * 0.115 + group_s * 0.045 + micro * 0.010
					r_f = clampf(pev * 1.014, 0.75, 0.99)
					g_f = clampf(pev * 0.992, 0.72, 0.97)
					b_f = clampf(pev * 0.946, 0.68, 0.93)
				"ripple":
					# 有机柔和池塘水际水花波纹（微弱角度起伏破除死板椭圆感）
					var dx: float = (fx - 0.5) * 2.0
					var dy: float = (fy - 0.5) * 2.0
					var rr: float = sqrt(dx * dx + dy * dy)
					var ang: float = atan2(dy, dx)
					var wobble: float = 0.032 * sin(ang * 5.0 + 0.6) + 0.018 * cos(ang * 8.0 - 0.4)
					var r_mod: float = rr + wobble
					var break1: float = 0.72 + 0.28 * sin(ang * 4.0 + 0.8)
					var break2: float = 0.62 + 0.38 * cos(ang * 6.0 - 0.5)
					var ring1: float = exp(-pow((r_mod - 0.70) / 0.070, 2.0)) * 0.82 * break1
					var ring2: float = exp(-pow((r_mod - 0.88) / 0.052, 2.0)) * 0.46 * break2
					var foam_in: float = exp(-pow((r_mod - 0.55) / 0.10, 2.0)) * 0.22
					var edge_fade: float = clampf(1.0 - smoothstep(0.91, 1.0, rr), 0.0, 1.0)
					r_f = 0.90
					g_f = 0.99
					b_f = 1.0
					a_f = clampf((ring1 + ring2 + foam_in) * edge_fade, 0.0, 1.0)
				"warm_glow":
					# 暗场克制暖光漫射片（边缘三次方归零，不冲白）
					var dx2: float = (fx - 0.5) * 2.0
					var dy2: float = (fy - 0.5) * 2.0
					var d2: float = dx2 * dx2 + dy2 * dy2
					var rn: float = clampf(sqrt(d2), 0.0, 1.0)
					var fall: float = pow(maxf(0.0, 1.0 - rn * rn), 3.0)
					var g_val: float = (exp(-d2 / 0.22) * 0.62 + exp(-d2 / 0.54) * 0.38) * fall
					r_f = 1.0
					g_f = 0.88
					b_f = 0.62
					a_f = clampf(g_val, 0.0, 1.0)
			bytes[idx] = clampi(roundi(r_f * 255.0), 0, 255)
			bytes[idx + 1] = clampi(roundi(g_f * 255.0), 0, 255)
			bytes[idx + 2] = clampi(roundi(b_f * 255.0), 0, 255)
			bytes[idx + 3] = clampi(roundi(a_f * 255.0), 0, 255)
			idx += 4

	var img: Image = Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
	var _mip_err: Error = img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	mdict[key] = tex
	return tex


func _get_opaque_mat(stage, mat_cache: Dictionary, tex_kind: String, c: Color, style: String = "stone", emit_override: float = -1.0) -> StandardMaterial3D:
	# 严格对齐 story_scene.gd 的不透明玩具 StandardMaterial3D 特性开关组合，实现 0 新增着色器变体
	var em_q: int = roundi(clampf(emit_override, -1.0, 1.0) * 100.0)
	var key: String = "op_%s_%s_%02x%02x%02x_%d" % [style, tex_kind, roundi(c.r * 255.0), roundi(c.g * 255.0), roundi(c.b * 255.0), em_q]
	if mat_cache.has(key):
		return mat_cache[key]

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.clearcoat_enabled = true
	mat.rim_enabled = true
	mat.emission_enabled = true
	mat.albedo_texture = _get_tex(stage, tex_kind)
	mat.albedo_color = Color(c.r, c.g, c.b, 1.0)

	var warm_em: Color = c.lerp(Color("#ffd690"), 0.22)
	match style:
		"wood":
			mat.roughness = 0.62
			mat.metallic = 0.0
			mat.metallic_specular = 0.24
			mat.clearcoat = 0.14
			mat.clearcoat_roughness = 0.46
			mat.rim = 0.20
			mat.rim_tint = 0.56
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.04 if emit_override < 0.0 else emit_override
		"earth":
			mat.roughness = 0.84
			mat.metallic = 0.0
			mat.metallic_specular = 0.10
			mat.clearcoat = 0.02
			mat.clearcoat_roughness = 0.84
			mat.rim = 0.18
			mat.rim_tint = 0.64
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.02 if emit_override < 0.0 else emit_override
		"moss":
			mat.roughness = 0.78
			mat.metallic = 0.0
			mat.metallic_specular = 0.14
			mat.clearcoat = 0.04
			mat.clearcoat_roughness = 0.76
			mat.rim = 0.34
			mat.rim_tint = 0.66
			mat.emission = c.lerp(Color("#c6e88a"), 0.24)
			mat.emission_energy_multiplier = 0.04 if emit_override < 0.0 else emit_override
		"stone":
			mat.roughness = 0.66
			mat.metallic = 0.0
			mat.metallic_specular = 0.22
			mat.clearcoat = 0.12
			mat.clearcoat_roughness = 0.52
			mat.rim = 0.22
			mat.rim_tint = 0.52
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.03 if emit_override < 0.0 else emit_override
		"snow":
			mat.roughness = 0.72
			mat.metallic = 0.0
			mat.metallic_specular = 0.24
			mat.clearcoat = 0.16
			mat.clearcoat_roughness = 0.44
			mat.rim = 0.34
			mat.rim_tint = 0.42
			mat.emission = c.lerp(Color("#d4e6fa"), 0.25)
			mat.emission_energy_multiplier = 0.03 if emit_override < 0.0 else emit_override
		"paper":
			mat.roughness = 0.82
			mat.metallic = 0.0
			mat.metallic_specular = 0.10
			mat.clearcoat = 0.02
			mat.clearcoat_roughness = 0.84
			mat.rim = 0.26
			mat.rim_tint = 0.68
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.05 if emit_override < 0.0 else emit_override
		"cloth":
			mat.roughness = 0.80
			mat.metallic = 0.0
			mat.metallic_specular = 0.12
			mat.clearcoat = 0.04
			mat.clearcoat_roughness = 0.80
			mat.rim = 0.32
			mat.rim_tint = 0.62
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.04 if emit_override < 0.0 else emit_override
		"crystal":
			mat.roughness = 0.20
			mat.metallic = 0.14
			mat.metallic_specular = 0.88
			mat.clearcoat = 0.86
			mat.clearcoat_roughness = 0.10
			mat.rim = 0.54
			mat.rim_tint = 0.28
			mat.emission = c.lerp(Color("#c4d4ff"), 0.30)
			mat.emission_energy_multiplier = 0.12 if emit_override < 0.0 else emit_override
		"gold":
			mat.roughness = 0.22
			mat.metallic = 0.38
			mat.metallic_specular = 0.86
			mat.clearcoat = 0.78
			mat.clearcoat_roughness = 0.12
			mat.rim = 0.48
			mat.rim_tint = 0.26
			mat.emission = c.lerp(Color("#ffda7a"), 0.32)
			mat.emission_energy_multiplier = 0.11 if emit_override < 0.0 else emit_override
		"glow_trim":
			# 克制的暗场微光饰线，绝不过曝发白
			mat.roughness = 0.28
			mat.metallic = 0.16
			mat.metallic_specular = 0.66
			mat.clearcoat = 0.64
			mat.clearcoat_roughness = 0.18
			mat.rim = 0.46
			mat.rim_tint = 0.30
			mat.emission = c.lerp(Color("#ffd470"), 0.34)
			mat.emission_energy_multiplier = 0.24 if emit_override < 0.0 else emit_override
		"panel":
			mat.roughness = 0.82
			mat.metallic = 0.0
			mat.metallic_specular = 0.10
			mat.clearcoat = 0.04
			mat.clearcoat_roughness = 0.80
			mat.rim = 0.28
			mat.rim_tint = 0.68
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.06 if emit_override < 0.0 else emit_override
		_:
			# ceramic 温润手作烤漆点缀（小花瓣、小荷叶、丝带等，低反光防塑胶感）
			mat.roughness = 0.40
			mat.metallic = 0.0
			mat.metallic_specular = 0.46
			mat.clearcoat = 0.38
			mat.clearcoat_roughness = 0.28
			mat.rim = 0.30
			mat.rim_tint = 0.48
			mat.emission = warm_em
			mat.emission_energy_multiplier = 0.05 if emit_override < 0.0 else emit_override

	mat_cache[key] = mat
	return mat


func _get_shadow_mat(stage, mat_cache: Dictionary, tint: Color, alpha: float, priority: int = -2) -> StandardMaterial3D:
	var a_q: int = roundi(clampf(alpha, 0.0, 1.0) * 100.0)
	var key: String = "sh_%02x%02x%02x_%d_%d" % [roundi(tint.r * 255.0), roundi(tint.g * 255.0), roundi(tint.b * 255.0), a_q, priority]
	if mat_cache.has(key):
		return mat_cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = stage.shadow_tex
	mat.albedo_color = Color(tint.r, tint.g, tint.b, float(a_q) * 0.01)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = priority
	mat_cache[key] = mat
	return mat


func _get_fx_quad_mat(stage, mat_cache: Dictionary, tex_kind: String, tint: Color, alpha: float, additive: bool, priority: int) -> StandardMaterial3D:
	var a_q: int = roundi(clampf(alpha, 0.0, 1.0) * 100.0)
	var key: String = "fx_%s_%02x%02x%02x_%d_%d_%d" % [tex_kind, roundi(tint.r * 255.0), roundi(tint.g * 255.0), roundi(tint.b * 255.0), a_q, 1 if additive else 0, priority]
	if mat_cache.has(key):
		return mat_cache[key]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = _get_tex(stage, tex_kind)
	mat.albedo_color = Color(tint.r, tint.g, tint.b, float(a_q) * 0.01)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = priority
	mat_cache[key] = mat
	return mat


func _add_mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = sc
	mi.rotation = rot
	parent.add_child(mi)
	return mi


# ==============================================================================
# 6. 程序化三维雕塑网格工厂与严格 16 槽有界 LRU 缓存
# ==============================================================================

func _q8(v: float) -> float:
	return roundf(v * 0.125) * 8.0


func _ao_col(ny: float, nz: float, edge_shade: float = 0.06, bot_ao: float = 0.0, shadow_tint: Color = Color(0.76, 0.70, 0.64, 1.0)) -> Color:
	var up_t: float = clampf(ny * 0.5 + 0.5, 0.0, 1.0)
	var lit_r: float = lerpf(0.74, 1.02, up_t)
	var lit_g: float = lerpf(0.70, 1.01, up_t)
	var lit_b: float = lerpf(0.68, 0.99, up_t)
	var rim_k: float = 1.0 - edge_shade * (1.0 - clampf(absf(nz), 0.0, 1.0))
	var ao_w: float = clampf(bot_ao, 0.0, 0.42)
	var cr: float = lit_r * rim_k * lerpf(1.0, shadow_tint.r, ao_w * 1.45)
	var cg: float = lit_g * rim_k * lerpf(1.0, shadow_tint.g, ao_w * 1.50)
	var cb: float = lit_b * rim_k * lerpf(1.0, shadow_tint.b, ao_w * 1.45)
	return Color(clampf(cr, 0.44, 1.02), clampf(cg, 0.42, 1.01), clampf(cb, 0.42, 1.00), 1.0)


func _track_lru(stage, key: String) -> void:
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sd_lru"):
		mdict["_sd_lru"] = []
	var lru: Array = mdict["_sd_lru"]
	var pos_i: int = lru.find(key)
	if pos_i >= 0:
		lru.remove_at(pos_i)
	lru.append(key)
	while lru.size() > MAX_DISPLAY_MESHES:
		var evict_key: String = str(lru.pop_front())
		if mdict.has(evict_key):
			mdict.erase(evict_key)


func _ensure_unit_quad(stage) -> QuadMesh:
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("nav_unit_quad"):
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		mdict["nav_unit_quad"] = q
	return mdict["nav_unit_quad"]


func _sample_organic_ring(hw: float, hd: float, n_ring: int, style: String) -> Dictionary:
	# 顺时针（从 +Y 向下看：+X -> +Z -> -X -> -Z）采样带有机曲线的平面轮廓点与外法线
	var ring_p: Array[Vector2] = []
	var ring_n: Array[Vector2] = []
	var p_exp: float = 3.2
	if style == "soil_cutaway" or style == "moss_cap" or style == "leaf_cap":
		p_exp = 3.4
	elif style == "water_hull" or style == "raft_cap":
		p_exp = 2.8
	elif style == "snow_cap":
		p_exp = 3.8
	elif style == "crystal_hull":
		p_exp = 4.2

	var inv_p: float = 2.0 / p_exp
	for i in range(n_ring):
		var ang: float = TAU * float(i) / float(n_ring)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var sx: float = signf(ca) * pow(absf(ca), inv_p)
		var sz: float = signf(sa) * pow(absf(sa), inv_p)
		var px: float = sx * hw
		var pz: float = sz * hd

		# 按生态叠加有机岸线/土缘/雪檐/花叶曲线起伏，消除机械直线条
		var front_w: float = smoothstep(-0.25, 0.65, sa)
		if style == "water_hull":
			var bay: float = sin(sx * PI * 1.15) * 4.5 + cos(sx * PI * 2.4 + 0.5) * 2.6
			pz += bay * front_w
			px += sin(ang * 3.0 + 0.4) * 3.0
		elif style == "raft_cap":
			var camber_z: float = cos(sx * PI * 0.5) * 3.8
			pz += camber_z * front_w
		elif style == "soil_cutaway" or style == "moss_cap":
			var mound_w: float = sin(ang * 3.0 + 0.5) * 3.4 + cos(ang * 5.0 - 0.7) * 2.2
			pz += mound_w * (0.45 + 0.55 * front_w)
			px += sin(ang * 4.0 - 0.3) * 2.8
		elif style == "leaf_cap":
			var petal_w: float = sin(ang * 6.0 + 0.3) * 3.2 + cos(ang * 3.0 - 0.6) * 2.4
			pz += petal_w * (0.50 + 0.50 * front_w)
			px += cos(ang * 5.0 + 0.5) * 2.6
		elif style == "snow_cap":
			var snow_bow: float = cos(sx * PI * 0.5) * 7.5
			var drift_w: float = sin(sx * PI * 2.0 + 0.6) * 3.0 + cos(sx * PI * 3.2 - 0.4) * 1.8
			pz += (3.5 + snow_bow + drift_w) * front_w
		elif style == "crystal_hull":
			var facet_r: float = 1.0 + 0.032 * cos(ang * 4.0 + 0.4) + 0.022 * sin(ang * 7.0 - 0.5)
			px *= facet_r
			pz *= facet_r

		ring_p.append(Vector2(px, pz))

	for i in range(n_ring):
		var p_prev: Vector2 = ring_p[(i - 1 + n_ring) % n_ring]
		var p_next: Vector2 = ring_p[(i + 1) % n_ring]
		var tang: Vector2 = (p_next - p_prev).normalized()
		# 在 XZ 平面（+X 右、+Z 下），顺时针切线 (tx, tz) 的外法线为 (tz, -tx)
		ring_n.append(Vector2(tang.y, -tang.x).normalized())

	return {"p": ring_p, "n": ring_n}


func _get_organic_hull_mesh(stage, w: float, h: float, d: float, style: String) -> ArrayMesh:
	var qw: float = maxf(64.0, _q8(w))
	var qh: float = maxf(10.0, roundf(h * 0.5) * 2.0)
	var qd: float = maxf(40.0, _q8(d))
	var key: String = "_sd_hull_%s_%d_%d_%d" % [style, int(qw), int(qh), int(qd)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_organic_hull_mesh(qw, qh, qd, style)
	_track_lru(stage, key)
	return mdict[key]


func _build_organic_hull_mesh(w: float, h: float, d: float, style: String) -> ArrayMesh:
	# 有厚度曲线与收底立体暗影的生态主体：亲水玩具小洲 / 剖面岩土基座 / 切面晶体阶地
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var is_crystal: bool = style == "crystal_hull"
	var n_ring: int = 20 if is_crystal else 40
	var ring_data: Dictionary = _sample_organic_ring(hw, hd, n_ring, style)
	var ring_p: Array[Vector2] = ring_data["p"]
	var ring_n: Array[Vector2] = ring_data["n"]

	var sh_tint: Color = Color(0.56, 0.74, 0.80, 1.0) if style == "water_hull" else (
		Color(0.58, 0.62, 0.88, 1.0) if is_crystal else Color(0.68, 0.54, 0.44, 1.0)
	)

	# 竖向剖面环：[y_frac, radial_scale, nr, ny, v_uv, ao]
	var profile: Array = []
	if style == "water_hull":
		profile = [
			[-1.00, 0.84, 0.0, -1.0, 1.00, 0.38],
			[-0.68, 0.94, 0.78, -0.62, 0.82, 0.30],
			[-0.14, 1.02, 0.99, -0.10, 0.52, 0.14],
			[0.44, 1.00, 0.98, 0.20, 0.24, 0.04],
			[0.82, 0.95, 0.68, 0.73, 0.08, 0.01],
			[1.00, 0.91, 0.0, 1.0, 0.00, 0.00]
		]
	elif is_crystal:
		profile = [
			[-1.00, 0.80, 0.0, -1.0, 1.00, 0.36],
			[-0.54, 0.93, 0.82, -0.57, 0.76, 0.24],
			[0.14, 1.02, 0.99, 0.12, 0.42, 0.06],
			[0.72, 0.97, 0.72, 0.69, 0.14, 0.00],
			[1.00, 0.91, 0.0, 1.0, 0.00, 0.00]
		]
	else:
		# soil_cutaway：顶部略收并烘焙深苔草覆檐投影 AO，中腹岩土饱满，底缘自然收束入草地阴影
		profile = [
			[-1.00, 0.86, 0.0, -1.0, 1.00, 0.36],
			[-0.56, 0.95, 0.84, -0.54, 0.78, 0.24],
			[0.08, 1.00, 1.00, 0.02, 0.46, 0.10],
			[0.64, 0.98, 0.94, 0.32, 0.18, 0.22],
			[0.90, 0.95, 0.60, 0.80, 0.06, 0.32],
			[1.00, 0.92, 0.0, 1.0, 0.00, 0.12]
		]

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	var inv_uv: float = 1.0 / maxf(1.0, minf(165.0, maxf(w, d)))
	var n_prof: int = profile.size()

	for j in range(n_prof):
		var pr: Array = profile[j]
		var yf: float = float(pr[0])
		var sc: float = float(pr[1])
		var nr: float = float(pr[2])
		var ny: float = float(pr[3])
		var v_uv: float = float(pr[4])
		var b_ao: float = float(pr[5])
		for i in range(n_ring):
			var p2: Vector2 = ring_p[i] * sc
			var on2: Vector2 = ring_n[i]
			var py: float = yf * hh
			# 底缘与中腰柔和有机地形起伏，彻底打破死板水平横线
			if not is_crystal and j <= 2:
				var ang_i: float = TAU * float(i) / float(n_ring)
				var wave_y: float = (sin(ang_i * 3.0 + 0.5) * 1.7 + cos(ang_i * 5.0 - 0.4) * 1.1) * (1.0 - float(j) * 0.32)
				py += wave_y
			var nv: Vector3 = Vector3(on2.x * nr, ny, on2.y * nr).normalized()
			pts.append(Vector3(p2.x, py, p2.y))
			nrms.append(nv)
			uvs.append(Vector2((p2.x + hw) * inv_uv, v_uv * 0.70 + (p2.y + hd) * inv_uv * 0.18))
			# 左侧柔和暖光、右侧与底部柔和立体暗面
			var side_ao: float = maxf(0.0, p2.x / maxf(hw, 1.0)) * 0.06
			var facet_hi: float = (0.04 if (is_crystal and i % 2 == 0) else 0.0)
			var c_out: Color = _ao_col(nv.y + facet_hi, nv.z, 0.08, b_ao + side_ao, sh_tint)
			cols.append(c_out)

	for j in range(n_prof - 1):
		var r0: int = j * n_ring
		var r1: int = (j + 1) * n_ring
		for i in range(n_ring):
			var ni: int = (i + 1) % n_ring
			idx.append_array(PackedInt32Array([r0 + i, r0 + ni, r1 + i, r0 + ni, r1 + ni, r1 + i]))

	# 顶面平坦受光封盖（后缘微收景深阴影，保证道具落脚平稳且前后纵深分明）
	var top_c: int = pts.size()
	pts.append(Vector3(0.0, hh, 0.0))
	nrms.append(Vector3(0.0, 1.0, 0.0))
	uvs.append(Vector2(hw * inv_uv, hd * inv_uv))
	cols.append(_ao_col(0.98, 0.30, 0.02, 0.02, sh_tint))
	var top_r: int = pts.size()
	var top_sc: float = float(profile[n_prof - 1][1])
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] * top_sc
		pts.append(Vector3(p2.x, hh, p2.y))
		nrms.append(Vector3(0.0, 1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		var back_depth_ao: float = smoothstep(0.1, -1.0, p2.y / maxf(hd, 1.0)) * 0.11
		cols.append(_ao_col(0.94, 0.24, 0.04, back_depth_ao, sh_tint))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([top_c, top_r + i, top_r + ni]))

	# 底面封盖
	var bot_c: int = pts.size()
	pts.append(Vector3(0.0, -hh, 0.0))
	nrms.append(Vector3(0.0, -1.0, 0.0))
	uvs.append(Vector2(0.5, 0.5))
	cols.append(_ao_col(-1.0, 0.0, 0.06, 0.38, sh_tint))
	var bot_r: int = pts.size()
	var bot_sc: float = float(profile[0][1])
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] * bot_sc
		pts.append(Vector3(p2.x, -hh, p2.y))
		nrms.append(Vector3(0.0, -1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		cols.append(_ao_col(-1.0, 0.0, 0.06, 0.38, sh_tint))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([bot_c, bot_r + ni, bot_r + i]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _get_overhang_cap_mesh(stage, w: float, h: float, d: float, style: String) -> ArrayMesh:
	var qw: float = maxf(64.0, _q8(w))
	var qh: float = maxf(8.0, roundf(h * 0.5) * 2.0)
	var qd: float = maxf(40.0, _q8(d))
	var key: String = "_sd_cap_%s_%d_%d_%d" % [style, int(qw), int(qh), int(qd)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_overhang_cap_mesh(qw, qh, qd, style)
	_track_lru(stage, key)
	return mdict[key]


func _build_overhang_cap_mesh(w: float, h: float, d: float, style: String) -> ArrayMesh:
	# 有机垂檐顶盖：内区平展承托道具，外缘呈柔和蓬松波瓣垂落（苔草覆沿 / 花叶底盘 / 厚雪檐 / 曲线木筏面）
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var n_ring: int = 40
	var ring_data: Dictionary = _sample_organic_ring(hw, hd, n_ring, style)
	var ring_p: Array[Vector2] = ring_data["p"]
	var ring_n: Array[Vector2] = ring_data["n"]

	var is_snow: bool = style == "snow_cap"
	var is_raft: bool = style == "raft_cap"
	var sh_tint: Color = Color(0.66, 0.78, 0.94, 1.0) if is_snow else (
		Color(0.72, 0.58, 0.44, 1.0) if is_raft else Color(0.56, 0.68, 0.48, 1.0)
	)

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var inv_uv: float = 1.0 / maxf(1.0, minf(160.0, maxf(w, d)))

	# 预计算每圈垂檐波瓣落差（仅在侧下沿生效，顶部承托面保持平坦！）
	var skirt_drops: Array[float] = []
	for i in range(n_ring):
		var ang: float = TAU * float(i) / float(n_ring)
		var front_w: float = smoothstep(-0.30, 0.55, sin(ang))
		var drop: float = 0.0
		if style == "moss_cap":
			var w1: float = sin(ang * 7.0 + 0.6) * 0.55 + cos(ang * 11.0 - 0.4) * 0.45
			drop = (0.48 + 0.52 * (w1 * 0.5 + 0.5)) * h * 0.58 * (0.35 + 0.65 * front_w)
		elif style == "leaf_cap":
			var petal: float = pow(absf(sin(ang * 5.0 + 0.35)), 0.75)
			drop = (0.36 + 0.64 * petal) * h * 0.62 * (0.40 + 0.60 * front_w)
		elif is_snow:
			var billow: float = 0.48 + 0.32 * sin(ang * 4.0 + 0.85) + 0.20 * cos(ang * 7.0 + 1.3)
			drop = clampf(billow, 0.16, 1.0) * h * 0.68 * (0.32 + 0.68 * front_w)
		else:
			# raft_cap：温润微弧木板沿
			drop = (0.20 + 0.18 * cos(ang * 2.0)) * h * 0.28 * front_w
		skirt_drops.append(drop)

	# 五环柔软鼓包垂檐剖面：[y_base_frac, drop_weight, radial_scale, nr, ny, v_uv, ao]
	var profile: Array = [
		[-0.78, 1.00, 0.90, 0.0, -1.0, 1.00, 0.30],
		[-0.44, 0.92, 0.99, 0.74, -0.67, 0.80, 0.22],
		[0.14, 0.36, 1.02, 0.99, 0.08, 0.46, 0.06],
		[0.76, 0.06, 0.97, 0.62, 0.78, 0.16, 0.00],
		[1.00, 0.00, 0.90, 0.0, 1.0, 0.00, 0.00]
	]

	var n_prof: int = profile.size()
	for j in range(n_prof):
		var pr: Array = profile[j]
		var yf: float = float(pr[0])
		var dw: float = float(pr[1])
		var sc: float = float(pr[2])
		var nr: float = float(pr[3])
		var ny: float = float(pr[4])
		var v_uv: float = float(pr[5])
		var b_ao: float = float(pr[6])
		for i in range(n_ring):
			var p2: Vector2 = ring_p[i] * sc
			var on2: Vector2 = ring_n[i]
			var py: float = yf * hh - skirt_drops[i] * dw
			var nv: Vector3 = Vector3(on2.x * nr, ny, on2.y * nr).normalized()
			pts.append(Vector3(p2.x, py, p2.y))
			nrms.append(nv)
			uvs.append(Vector2((p2.x + hw) * inv_uv, v_uv * 0.55 + (p2.y + hd) * inv_uv * 0.30))
			var col_v: Color = _ao_col(nv.y, nv.z, 0.06, b_ao, sh_tint)
			cols.append(col_v)

	for j in range(n_prof - 1):
		var r0: int = j * n_ring
		var r1: int = (j + 1) * n_ring
		for i in range(n_ring):
			var ni: int = (i + 1) % n_ring
			idx.append_array(PackedInt32Array([r0 + i, r0 + ni, r1 + i, r0 + ni, r1 + ni, r1 + i]))

	# 顶部平展承托面（微带后深前暖柔和过渡，保障所有道具稳贴且立体分明）
	var top_c: int = pts.size()
	var top_arch: float = 1.6 if is_raft else 0.0
	pts.append(Vector3(0.0, hh + top_arch, 0.0))
	nrms.append(Vector3(0.0, 1.0, 0.0))
	uvs.append(Vector2(hw * inv_uv, hd * inv_uv))
	cols.append(_ao_col(0.98, 0.32, 0.02, 0.01, sh_tint))
	var top_r: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] * 0.90
		pts.append(Vector3(p2.x, hh, p2.y))
		nrms.append(Vector3(0.0, 1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		var back_ao: float = smoothstep(0.15, -1.0, p2.y / maxf(hd, 1.0)) * 0.11
		cols.append(_ao_col(0.95, 0.25, 0.03, back_ao, sh_tint))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([top_c, top_r + i, top_r + ni]))

	# 底面封口
	var bot_c: int = pts.size()
	pts.append(Vector3(0.0, -hh * 0.78, 0.0))
	nrms.append(Vector3(0.0, -1.0, 0.0))
	uvs.append(Vector2(0.5, 0.5))
	cols.append(_ao_col(-1.0, 0.0, 0.06, 0.30, sh_tint))
	var bot_r: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] * 0.90
		pts.append(Vector3(p2.x, -hh * 0.78 - skirt_drops[i], p2.y))
		nrms.append(Vector3(0.0, -1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		cols.append(_ao_col(-1.0, 0.0, 0.06, 0.30, sh_tint))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([bot_c, bot_r + ni, bot_r + i]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _get_terrace_dais_mesh(stage, w: float, h: float, d: float, style: String) -> ArrayMesh:
	var qw: float = maxf(64.0, _q8(w))
	var qh: float = maxf(10.0, roundf(h * 0.5) * 2.0)
	var qd: float = maxf(40.0, _q8(d))
	var key: String = "_sd_dais_%s_%d_%d_%d" % [style, int(qw), int(qh), int(qd)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_terrace_dais_mesh(qw, qh, qd, style)
	_track_lru(stage, key)
	return mdict[key]


func _build_terrace_dais_mesh(w: float, h: float, d: float, style: String) -> ArrayMesh:
	# 建筑雕花微缩阶梯台（前缘柔拱曲线 + 实雕内凹阴线腰槽 + 暖石/丝绒台面，杜绝三条平行直杠）
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var cr: float = clampf(minf(hw, hd) * 0.36, 16.0, 28.0)
	var bow_z: float = clampf(d * 0.10, 6.0, 11.0)
	var is_stage: bool = style == "night_stage"
	var sh_tint: Color = Color(0.58, 0.64, 0.86, 1.0) if is_stage else Color(0.74, 0.62, 0.52, 1.0)

	# 顺时针采样圆角前拱轮廓：前边中央柔拱前探，两侧圆角端庄收拢
	var ring_p: Array[Vector2] = []
	var ring_n: Array[Vector2] = []
	var arc_segs: int = 6
	var front_segs: int = 12
	# 1. 右前圆角 (0 -> PI/2)
	var c_fr: Vector2 = Vector2(hw - cr, hd - cr)
	for k in range(arc_segs + 1):
		var a: float = lerpf(0.0, PI * 0.5, float(k) / float(arc_segs))
		ring_p.append(c_fr + Vector2(cos(a) * cr, sin(a) * cr))
	# 2. 前缘优雅微弧拱（从 +hw-cr 向 -hw+cr）
	for k in range(1, front_segs):
		var frac: float = float(k) / float(front_segs)
		var px: float = lerpf(hw - cr, -hw + cr, frac)
		var u_x: float = px / maxf(hw - cr, 1.0)
		var arch_z: float = pow(maxf(0.0, cos(u_x * PI * 0.5)), 1.25) * bow_z
		ring_p.append(Vector2(px, hd + arch_z))
	# 3. 左前圆角 (PI/2 -> PI)
	var c_fl: Vector2 = Vector2(-hw + cr, hd - cr)
	for k in range(arc_segs + 1):
		var a2: float = lerpf(PI * 0.5, PI, float(k) / float(arc_segs))
		ring_p.append(c_fl + Vector2(cos(a2) * cr, sin(a2) * cr))
	# 4. 左后圆角 (PI -> 3PI/2)
	var c_bl: Vector2 = Vector2(-hw + cr, -hd + cr)
	for k in range(arc_segs + 1):
		var a3: float = lerpf(PI, PI * 1.5, float(k) / float(arc_segs))
		ring_p.append(c_bl + Vector2(cos(a3) * cr, sin(a3) * cr))
	# 5. 右后圆角 (3PI/2 -> TAU)
	var c_br: Vector2 = Vector2(hw - cr, -hd + cr)
	for k in range(arc_segs + 1):
		var a4: float = lerpf(PI * 1.5, TAU, float(k) / float(arc_segs))
		ring_p.append(c_br + Vector2(cos(a4) * cr, sin(a4) * cr))

	var n_ring: int = ring_p.size()
	for i in range(n_ring):
		var p_prev: Vector2 = ring_p[(i - 1 + n_ring) % n_ring]
		var p_next: Vector2 = ring_p[(i + 1) % n_ring]
		var tang: Vector2 = (p_next - p_prev).normalized()
		ring_n.append(Vector2(tang.y, -tang.x).normalized())

	# 八环实雕阶梯线脚剖面：[y_frac, inset_px, nr, ny, v_uv, ao]
	var profile: Array = [
		[-1.00, 5.5, 0.0, -1.0, 1.00, 0.36],
		[-0.78, 0.0, 0.88, -0.48, 0.86, 0.24],
		[-0.50, 1.2, 1.00, 0.05, 0.72, 0.16],
		[-0.12, 5.2, 0.96, 0.26, 0.54, 0.30],
		[0.28, 4.2, 0.92, -0.38, 0.36, 0.24],
		[0.58, -1.2, 1.00, 0.05, 0.20, 0.03],
		[0.86, 1.2, 0.64, 0.77, 0.08, 0.00],
		[1.00, 4.2, 0.0, 1.0, 0.00, 0.00]
	]

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var inv_uv: float = 1.0 / maxf(1.0, minf(165.0, maxf(w, d)))
	var max_ins: float = minf(hw, hd) * 0.35
	var n_prof: int = profile.size()

	for j in range(n_prof):
		var pr: Array = profile[j]
		var yf: float = float(pr[0])
		var ins: float = clampf(float(pr[1]), -2.5, max_ins)
		var nr: float = float(pr[2])
		var ny: float = float(pr[3])
		var v_uv: float = float(pr[4])
		var b_ao: float = float(pr[5])
		for i in range(n_ring):
			var p2: Vector2 = ring_p[i] - ring_n[i] * ins
			var on2: Vector2 = ring_n[i]
			var py: float = yf * hh
			if is_stage and j <= 2 and p2.y > hd * 0.5:
				# 星光舞台前帷幔下缘的柔和五瓣微弧
				var u_s: float = clampf(p2.x / maxf(hw, 1.0), -1.0, 1.0)
				py -= absf(sin(u_s * PI * 2.5)) * 2.4 * (1.0 - float(j) * 0.35)
			var nv: Vector3 = Vector3(on2.x * nr, ny, on2.y * nr).normalized()
			pts.append(Vector3(p2.x, py, p2.y))
			nrms.append(nv)
			uvs.append(Vector2((p2.x + hw) * inv_uv, v_uv * 0.68 + (p2.y + hd) * inv_uv * 0.20))
			var side_ao: float = maxf(0.0, p2.x / maxf(hw, 1.0)) * 0.05
			cols.append(_ao_col(nv.y, nv.z, 0.07, b_ao + side_ao, sh_tint))

	for j in range(n_prof - 1):
		var r0: int = j * n_ring
		var r1: int = (j + 1) * n_ring
		for i in range(n_ring):
			var ni: int = (i + 1) % n_ring
			idx.append_array(PackedInt32Array([r0 + i, r0 + ni, r1 + i, r0 + ni, r1 + ni, r1 + i]))

	# 顶面封盖
	var top_c: int = pts.size()
	pts.append(Vector3(0.0, hh, 0.0))
	nrms.append(Vector3(0.0, 1.0, 0.0))
	uvs.append(Vector2(hw * inv_uv, hd * inv_uv))
	cols.append(_ao_col(0.98, 0.28, 0.02, 0.02, sh_tint))
	var top_r: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] - ring_n[i] * 4.2
		pts.append(Vector3(p2.x, hh, p2.y))
		nrms.append(Vector3(0.0, 1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		var back_ao: float = smoothstep(0.15, -1.0, p2.y / maxf(hd, 1.0)) * 0.11
		cols.append(_ao_col(0.94, 0.24, 0.03, back_ao, sh_tint))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([top_c, top_r + i, top_r + ni]))

	# 底面封盖
	var bot_c: int = pts.size()
	pts.append(Vector3(0.0, -hh, 0.0))
	nrms.append(Vector3(0.0, -1.0, 0.0))
	uvs.append(Vector2(0.5, 0.5))
	cols.append(_ao_col(-1.0, 0.0, 0.06, 0.36, sh_tint))
	var bot_r: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] - ring_n[i] * 5.5
		pts.append(Vector3(p2.x, -hh, p2.y))
		nrms.append(Vector3(0.0, -1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		cols.append(_ao_col(-1.0, 0.0, 0.06, 0.36, sh_tint))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([bot_c, bot_r + ni, bot_r + i]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _get_slab_mesh(stage, w: float, h: float, d: float, corner_r: float, bevel_r: float) -> ArrayMesh:
	var qw: float = maxf(32.0, _q8(w))
	var qh: float = maxf(6.0, roundf(h * 0.5) * 2.0)
	var qd: float = maxf(24.0, _q8(d))
	var qr_max: float = maxf(6.0, minf(qw, qd) * 0.48)
	var qr: float = clampf(roundf(corner_r * 0.25) * 4.0, 6.0, qr_max)
	var qb_max: float = maxf(1.5, minf(qh * 0.42, qr * 0.45))
	var qb: float = clampf(roundf(bevel_r), 1.5, qb_max)
	var key: String = "_sd_slab_%d_%d_%d_%d_%d" % [int(qw), int(qh), int(qd), int(qr), int(qb * 10.0)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_rounded_slab_mesh(qw, qh, qd, qr, qb)
	_track_lru(stage, key)
	return mdict[key]


func _build_rounded_slab_mesh(w: float, h: float, d: float, corner_r: float, bevel_r: float) -> ArrayMesh:
	# 圆润倒角厚板（供垫片模式与内嵌台板复用）
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var min_xz: float = maxf(0.02, minf(hw, hd))
	var cr_max: float = maxf(0.01, min_xz * 0.94)
	var cr: float = clampf(corner_r, minf(0.01, cr_max), cr_max)
	var b_max: float = maxf(0.005, minf(hh * 0.44, cr * 0.46))
	var b: float = clampf(bevel_r, minf(0.005, b_max), b_max)

	var corners: Array = [
		[Vector2(hw - cr, hd - cr), 0.0, PI * 0.5],
		[Vector2(-hw + cr, hd - cr), PI * 0.5, PI],
		[Vector2(-hw + cr, -hd + cr), PI, PI * 1.5],
		[Vector2(hw - cr, -hd + cr), PI * 1.5, TAU]
	]
	var ring_p: Array[Vector2] = []
	var ring_n: Array[Vector2] = []
	var arc_segs: int = 6
	for c_raw in corners:
		var c_info: Array = c_raw
		var cp: Vector2 = c_info[0]
		var a0: float = float(c_info[1])
		var a1: float = float(c_info[2])
		for k in range(arc_segs + 1):
			var ang: float = lerpf(a0, a1, float(k) / float(arc_segs))
			var dir2: Vector2 = Vector2(cos(ang), sin(ang))
			ring_p.append(cp + dir2 * cr)
			ring_n.append(dir2)

	var n_ring: int = ring_p.size()
	var profile: Array = [
		[-hh, b, 0.0, -1.0, 1.0, 0.28],
		[-hh + b * 0.29, b * 0.29, 0.707, -0.707, 0.88, 0.22],
		[-hh + b, 0.0, 1.0, 0.0, 0.72, 0.14],
		[hh - b, 0.0, 1.0, 0.0, 0.24, 0.04],
		[hh - b * 0.29, b * 0.29, 0.707, 0.707, 0.10, 0.0],
		[hh, b, 0.0, 1.0, 0.0, 0.0]
	]

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	var inv_uv: float = 1.0 / maxf(1.0, minf(160.0, maxf(w, d)))
	var max_inset: float = minf(hw, hd) * 0.45
	var n_prof: int = profile.size()

	for j in range(n_prof):
		var pr: Array = profile[j]
		var py: float = float(pr[0])
		var ins: float = minf(float(pr[1]), max_inset)
		var nr: float = float(pr[2])
		var ny: float = float(pr[3])
		var v_uv: float = float(pr[4])
		var b_ao: float = float(pr[5])
		for i in range(n_ring):
			var p2: Vector2 = ring_p[i] - ring_n[i] * ins
			var on2: Vector2 = ring_n[i]
			var nv: Vector3 = Vector3(on2.x * nr, ny, on2.y * nr).normalized()
			pts.append(Vector3(p2.x, py, p2.y))
			nrms.append(nv)
			uvs.append(Vector2((p2.x + hw) * inv_uv, v_uv * 0.65 + (p2.y + hd) * inv_uv * 0.25))
			cols.append(_ao_col(nv.y, nv.z, 0.06, b_ao))

	for j in range(n_prof - 1):
		var r0: int = j * n_ring
		var r1: int = (j + 1) * n_ring
		for i in range(n_ring):
			var ni: int = (i + 1) % n_ring
			idx.append_array(PackedInt32Array([r0 + i, r0 + ni, r1 + i, r0 + ni, r1 + ni, r1 + i]))

	var top_center_i: int = pts.size()
	pts.append(Vector3(0.0, hh, 0.0))
	nrms.append(Vector3(0.0, 1.0, 0.0))
	uvs.append(Vector2(hw * inv_uv, hd * inv_uv))
	cols.append(_ao_col(0.98, 0.25, 0.02, 0.01))
	var top_ring_start: int = pts.size()
	var top_ins: float = minf(b, max_inset)
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] - ring_n[i] * top_ins
		pts.append(Vector3(p2.x, hh, p2.y))
		nrms.append(Vector3(0.0, 1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		var back_ao: float = smoothstep(0.15, -1.0, p2.y / maxf(hd, 1.0)) * 0.10
		cols.append(_ao_col(0.95, 0.22, 0.03, back_ao))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([top_center_i, top_ring_start + i, top_ring_start + ni]))

	var bot_center_i: int = pts.size()
	pts.append(Vector3(0.0, -hh, 0.0))
	nrms.append(Vector3(0.0, -1.0, 0.0))
	uvs.append(Vector2(0.5, 0.5))
	cols.append(_ao_col(-1.0, 0.0, 0.06, 0.28))
	var bot_ring_start: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] - ring_n[i] * top_ins
		pts.append(Vector3(p2.x, -hh, p2.y))
		nrms.append(Vector3(0.0, -1.0, 0.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (p2.y + hd) * inv_uv))
		cols.append(_ao_col(-1.0, 0.0, 0.06, 0.28))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([bot_center_i, bot_ring_start + ni, bot_ring_start + i]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _get_book_cover_mesh(stage, w: float, h: float, d: float) -> ArrayMesh:
	var qw: float = maxf(64.0, _q8(w))
	var qh: float = maxf(8.0, roundf(h * 0.5) * 2.0)
	var qd: float = maxf(32.0, _q8(d))
	var key: String = "_sd_bcover_%d_%d_%d" % [int(qw), int(qh), int(qd)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_book_cover_mesh(qw, qh, qd)
	_track_lru(stage, key)
	return mdict[key]


func _build_book_cover_mesh(w: float, h: float, d: float) -> ArrayMesh:
	# 精装立体绘本硬壳封面（带真实书脊圆弧装订凸节、左右书板轻展微斜角与圆润书封倒角）
	var cols_n: int = 24
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var inv_uv: float = 1.0 / 160.0
	var sh_tint: Color = Color(0.74, 0.62, 0.52, 1.0)

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	# 沿 X 采样硬壳书板的脊沟凹弧（底部书脊圆鼓向下微探、两侧书板厚实微扬）
	var spine_dips: Array[float] = []
	var front_bulge: Array[float] = []
	var spine_aos: Array[float] = []
	for i in range(cols_n + 1):
		var u: float = lerpf(-1.0, 1.0, float(i) / float(cols_n))
		var au: float = absf(u)
		var knuckle: float = exp(-pow(au / 0.11, 2.0))
		var wing_lift: float = smoothstep(0.14, 0.95, au) * 1.8
		spine_dips.append(-knuckle * 3.6 + wing_lift)
		front_bulge.append(knuckle * 3.2)
		spine_aos.append(knuckle * 0.24)

	# 1. 顶面硬壳托面
	var top_s: int = pts.size()
	for r in range(3):
		var vf: float = float(r) * 0.5
		for i in range(cols_n + 1):
			var px: float = lerpf(-hw, hw, float(i) / float(cols_n))
			var pz: float = lerpf(-hd, hd + front_bulge[i], vf)
			var py: float = hh + spine_dips[i] * 0.55
			pts.append(Vector3(px, py, pz))
			nrms.append(Vector3(0.0, 1.0, 0.0))
			uvs.append(Vector2((px + hw) * inv_uv, (pz + hd) * inv_uv))
			cols.append(_ao_col(0.92, 0.24, 0.04, spine_aos[i] * 0.9, sh_tint))
	var stride: int = cols_n + 1
	for r in range(2):
		for i in range(cols_n):
			var k: int = top_s + r * stride + i
			idx.append_array(PackedInt32Array([k, k + 1, k + stride, k + 1, k + stride + 1, k + stride]))

	# 2. 正面与背面四环圆润书壳包边（含书脊圆弧装订脊节与立体暗影）
	var side_zs: Array[float] = [1.0, -1.0]
	for sz_f in side_zs:
		var f_s: int = pts.size()
		var rows_f: Array = [
			[1.0, 0.0, 0.40, 0.04],
			[0.35, 1.2, 0.10, 0.08],
			[-0.45, 1.0, -0.18, 0.18],
			[-1.0, -1.6, -0.78, 0.34]
		]
		for rf_raw in rows_f:
			var rf: Array = rf_raw
			var yf: float = float(rf[0])
			var z_ext: float = float(rf[1])
			var ny: float = float(rf[2])
			var ao_r: float = float(rf[3])
			for i in range(cols_n + 1):
				var px: float = lerpf(-hw, hw, float(i) / float(cols_n))
				var pz: float = (hd + (front_bulge[i] if sz_f > 0.0 else 0.0) + z_ext) * sz_f
				var py: float = yf * hh + spine_dips[i] * (0.55 if yf > 0.0 else 1.0)
				var nv: Vector3 = Vector3(0.0, ny, sz_f).normalized()
				pts.append(Vector3(px, py, pz))
				nrms.append(nv)
				uvs.append(Vector2((px + hw) * inv_uv, (1.0 - yf) * 0.28))
				cols.append(_ao_col(nv.y, nv.z, 0.07, ao_r + spine_aos[i] * 0.55, sh_tint))
		for j in range(3):
			for i in range(cols_n):
				var k0: int = f_s + j * stride + i
				# 从 +Z 看：k0 为左上、k0+1 为右上、k0+stride 为左下，顺时针正面需 [k0, k0+1, k0+stride]
				if sz_f > 0.0:
					idx.append_array(PackedInt32Array([k0, k0 + 1, k0 + stride, k0 + 1, k0 + stride + 1, k0 + stride]))
				else:
					idx.append_array(PackedInt32Array([k0, k0 + stride, k0 + 1, k0 + 1, k0 + stride, k0 + stride + 1]))

	# 3. 左右书封厚边封口
	var side_xs: Array[float] = [-1.0, 1.0]
	for sx_f in side_xs:
		var px: float = hw * sx_f
		var ci: int = 0 if sx_f < 0.0 else cols_n
		var dy_t: float = spine_dips[ci] * 0.55
		var dy_b: float = spine_dips[ci]
		var sb: int = pts.size()
		var cs: Array[Vector3] = [
			Vector3(px, hh + dy_t, -hd),
			Vector3(px, hh + dy_t, hd),
			Vector3(px, -hh + dy_b, hd),
			Vector3(px, -hh + dy_b, -hd)
		]
		for k in range(4):
			var cp: Vector3 = cs[k]
			pts.append(cp)
			nrms.append(Vector3(sx_f, 0.0, 0.0))
			uvs.append(Vector2((cp.z + hd) * inv_uv, 0.0 if k < 2 else 0.35))
			cols.append(_ao_col(0.25 if k < 2 else -0.45, 0.0, 0.09, 0.08 if k < 2 else 0.32, sh_tint))
		if sx_f > 0.0:
			idx.append_array(PackedInt32Array([sb, sb + 2, sb + 1, sb, sb + 3, sb + 2]))
		else:
			idx.append_array(PackedInt32Array([sb, sb + 1, sb + 2, sb, sb + 2, sb + 3]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _get_book_pages_mesh(stage, w: float, h: float, d: float, face_mode: String = "top") -> ArrayMesh:
	var qw: float = maxf(64.0, _q8(w))
	var qh: float = maxf(10.0, roundf(h * 0.5) * 2.0)
	var qd: float = maxf(32.0, _q8(d))
	var key: String = "_sd_book_%s_%d_%d_%d" % [face_mode, int(qw), int(qh), int(qd)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_book_pages_mesh(qw, qh, qd, face_mode)
	_track_lru(stage, key)
	return mdict[key]


func _build_book_pages_mesh(w: float, h: float, d: float, face_mode: String) -> ArrayMesh:
	# 真三维打开厚立体绘本书页（face_mode="top" 输出暖棉纸双拱页顶，"edges" 输出带扇形叠层页缘的前/后/侧切面）
	var cols_n: int = 28
	var rows_n: int = 4
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var arch_h: float = clampf(h * 0.44, 4.5, 8.5)
	var spine_dip: float = clampf(h * 0.36, 3.5, 6.8)
	var inv_uv: float = 1.0 / 150.0
	var sh_tint: Color = Color(0.76, 0.64, 0.50, 1.0)

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()

	var top_ys: Array[float] = []
	var top_nxs: Array[float] = []
	var spine_aos: Array[float] = []
	for i in range(cols_n + 1):
		var u: float = lerpf(-1.0, 1.0, float(i) / float(cols_n))
		var au: float = absf(u)
		# 左右书页饱满双拱 + 中央深书脊装订折沟 + 外页角微翘翻页感
		var arch: float = sin(pow(au, 0.74) * PI) * arch_h
		var dip: float = exp(-pow(au / 0.11, 2.0)) * spine_dip
		var corner_curl: float = smoothstep(0.84, 1.0, au) * 1.6
		top_ys.append(hh + arch - dip + corner_curl)
		spine_aos.append(exp(-pow(au / 0.13, 2.0)) * 0.30)

		var du: float = 0.02
		var u_l: float = maxf(-1.0, u - du)
		var u_r: float = minf(1.0, u + du)
		var y_l: float = sin(pow(absf(u_l), 0.74) * PI) * arch_h - exp(-pow(absf(u_l) / 0.11, 2.0)) * spine_dip + smoothstep(0.84, 1.0, absf(u_l)) * 1.6
		var y_r: float = sin(pow(absf(u_r), 0.74) * PI) * arch_h - exp(-pow(absf(u_r) / 0.11, 2.0)) * spine_dip + smoothstep(0.84, 1.0, absf(u_r)) * 1.6
		var slope: float = (y_r - y_l) / maxf(1.0, (u_r - u_l) * hw)
		top_nxs.append(-slope)

	if face_mode == "top":
		var top_start: int = pts.size()
		for r in range(rows_n + 1):
			var vf: float = float(r) / float(rows_n)
			var pz: float = lerpf(-hd, hd, vf)
			var back_ao: float = smoothstep(0.25, -1.0, (pz / maxf(hd, 1.0))) * 0.10
			for i in range(cols_n + 1):
				var uf: float = float(i) / float(cols_n)
				var px: float = lerpf(-hw, hw, uf)
				var py: float = top_ys[i]
				var nv: Vector3 = Vector3(top_nxs[i], 1.0, 0.0).normalized()
				pts.append(Vector3(px, py, pz))
				nrms.append(nv)
				uvs.append(Vector2((px + hw) * inv_uv, (pz + hd) * inv_uv))
				cols.append(_ao_col(nv.y, nv.z, 0.04, spine_aos[i] + back_ao, sh_tint))
		var stride: int = cols_n + 1
		for r in range(rows_n):
			for i in range(cols_n):
				var k: int = top_start + r * stride + i
				idx.append_array(PackedInt32Array([k, k + 1, k + stride, k + 1, k + stride + 1, k + stride]))
	else:
		# 前后立面厚叠书页（4 层微鼓扇形叠页剖面，搭配 page_edge 叠页纹在正交正面极具立体纸页厚度！）
		var side_zs: Array[float] = [1.0, -1.0]
		var stride: int = cols_n + 1
		for sz_f in side_zs:
			var f_start: int = pts.size()
			var strata_rows: Array = [
				[1.00, 0.0, 0.24, 0.02, 0.00],
				[0.64, 1.4, 0.06, 0.08, 0.34],
				[0.24, 1.0, -0.06, 0.16, 0.68],
				[0.00, -0.6, -0.30, 0.28, 1.00]
			]
			for sr_raw in strata_rows:
				var sr: Array = sr_raw
				var hf: float = float(sr[0])
				var bulge: float = float(sr[1])
				var ny: float = float(sr[2])
				var r_ao: float = float(sr[3])
				var v_uv: float = float(sr[4])
				for i in range(cols_n + 1):
					var px: float = lerpf(-hw, hw, float(i) / float(cols_n))
					var ty: float = top_ys[i]
					var by: float = -hh - exp(-pow(absf(px / maxf(hw, 1.0)) / 0.14, 2.0)) * 2.2
					var py: float = lerpf(by, ty, hf)
					var pz: float = (hd + bulge) * sz_f
					var nv: Vector3 = Vector3(0.0, ny, sz_f).normalized()
					pts.append(Vector3(px, py, pz))
					nrms.append(nv)
					uvs.append(Vector2((px + hw) * inv_uv, v_uv * 0.92))
					cols.append(_ao_col(nv.y, nv.z, 0.05, r_ao + spine_aos[i] * 0.62, sh_tint))
			for j in range(3):
				for i in range(cols_n):
					var k0: int = f_start + j * stride + i
					# 顺时针正面绕序，保证厚叠书页前立面受暖阳正向照明
					if sz_f > 0.0:
						idx.append_array(PackedInt32Array([k0, k0 + 1, k0 + stride, k0 + 1, k0 + stride + 1, k0 + stride]))
					else:
						idx.append_array(PackedInt32Array([k0, k0 + stride, k0 + 1, k0 + 1, k0 + stride, k0 + stride + 1]))

		# 左右厚书页切面封口（同样映射 page_edge 纹理）
		var side_xs: Array[float] = [-1.0, 1.0]
		for sx_f in side_xs:
			var px: float = hw * sx_f
			var ty: float = top_ys[0 if sx_f < 0.0 else cols_n]
			var s_base: int = pts.size()
			var corners_x: Array[Vector3] = [
				Vector3(px, ty, -hd),
				Vector3(px, ty, hd),
				Vector3(px, -hh, hd),
				Vector3(px, -hh, -hd)
			]
			for ci in range(4):
				var cp: Vector3 = corners_x[ci]
				pts.append(cp)
				nrms.append(Vector3(sx_f, 0.0, 0.0))
				uvs.append(Vector2((cp.z + hd) * inv_uv, 0.0 if ci < 2 else 0.90))
				cols.append(_ao_col(0.22 if ci < 2 else -0.42, 0.0, 0.08, 0.06 if ci < 2 else 0.28, sh_tint))
			if sx_f > 0.0:
				idx.append_array(PackedInt32Array([s_base, s_base + 2, s_base + 1, s_base, s_base + 3, s_base + 2]))
			else:
				idx.append_array(PackedInt32Array([s_base, s_base + 1, s_base + 2, s_base, s_base + 2, s_base + 3]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _get_arch_panel_mesh(stage, w: float, h: float, th: float, style: String) -> ArrayMesh:
	var qw: float = maxf(80.0, _q8(w))
	var qh: float = maxf(64.0, _q8(h))
	var qth: float = maxf(4.0, roundf(th * 0.5) * 2.0)
	var key: String = "_sd_arch_%s_%d_%d_%d" % [style, int(qw), int(qh), int(qth)]
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has(key):
		mdict[key] = _build_arch_panel_mesh(qw, qh, qth, style)
	_track_lru(stage, key)
	return mdict[key]


func _build_arch_panel_mesh(w: float, h: float, th: float, style: String) -> ArrayMesh:
	# 轻盈立体绘本折页背板（云弧拱顶或柔和波浪拱顶 + 真实厚度圆润倒角边）
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hz: float = th * 0.5
	var b: float = clampf(th * 0.34, 1.5, 4.0)
	var bot_r: float = clampf(minf(hw * 0.16, hh * 0.20), 10.0, 22.0)
	var arch_drop: float = clampf(h * 0.16, 16.0, 36.0)
	var top_shoulder: float = hh - arch_drop

	var ring_p: Array[Vector2] = []
	var top_segs: int = 24
	for i in range(top_segs + 1):
		var u: float = lerpf(-1.0, 1.0, float(i) / float(top_segs))
		var px: float = u * hw
		var py: float = top_shoulder
		if style == "wave_arch":
			var main_arch: float = cos(u * PI * 0.5) * arch_drop * 0.85
			var wave_mod: float = (cos(u * PI * 2.5) * 0.5 + 0.5) * arch_drop * 0.24 * (1.0 - u * u * 0.5)
			py = top_shoulder + main_arch + wave_mod
		else:
			var dome: float = pow(maxf(0.0, cos(u * PI * 0.5)), 0.72) * arch_drop * 0.90
			var cloud_puff: float = exp(-pow((absf(u) - 0.56) / 0.24, 2.0)) * arch_drop * 0.20
			py = top_shoulder + dome + cloud_puff
		ring_p.append(Vector2(px, py))

	var rc: Vector2 = Vector2(hw - bot_r, -hh + bot_r)
	for k in range(5):
		var a: float = lerpf(0.0, -PI * 0.5, float(k) / 4.0)
		ring_p.append(rc + Vector2(cos(a) * bot_r, sin(a) * bot_r))

	var lc: Vector2 = Vector2(-hw + bot_r, -hh + bot_r)
	for k in range(5):
		var a2: float = lerpf(-PI * 0.5, -PI, float(k) / 4.0)
		ring_p.append(lc + Vector2(cos(a2) * bot_r, sin(a2) * bot_r))

	var n_ring: int = ring_p.size()
	var ring_n: Array[Vector2] = []
	for i in range(n_ring):
		var p_prev: Vector2 = ring_p[(i - 1 + n_ring) % n_ring]
		var p_next: Vector2 = ring_p[(i + 1) % n_ring]
		var tang: Vector2 = (p_next - p_prev).normalized()
		ring_n.append(Vector2(-tang.y, tang.x).normalized())

	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var inv_uv: float = 1.0 / 180.0

	var z_prof: Array = [
		[hz, b, 0.0, 1.0],
		[hz - b, 0.0, 1.0, 0.0],
		[-hz + b, 0.0, 1.0, 0.0],
		[-hz, b, 0.0, -1.0]
	]
	for j in range(4):
		var pr: Array = z_prof[j]
		var pz: float = float(pr[0])
		var ins: float = float(pr[1])
		var nr: float = float(pr[2])
		var nz: float = float(pr[3])
		for i in range(n_ring):
			var p2: Vector2 = ring_p[i] - ring_n[i] * ins
			var on2: Vector2 = ring_n[i]
			var nv: Vector3 = Vector3(on2.x * nr, on2.y * nr, nz).normalized()
			pts.append(Vector3(p2.x, p2.y, pz))
			nrms.append(nv)
			uvs.append(Vector2((p2.x + hw) * inv_uv, (hh - p2.y) * inv_uv))
			var bot_ao: float = (1.0 - smoothstep(-hh, -hh * 0.2, p2.y)) * 0.16
			cols.append(_ao_col(nv.y, nv.z, 0.06, bot_ao))

	for j in range(3):
		var r0: int = j * n_ring
		var r1: int = (j + 1) * n_ring
		for i in range(n_ring):
			var ni: int = (i + 1) % n_ring
			idx.append_array(PackedInt32Array([r0 + i, r1 + i, r0 + ni, r0 + ni, r1 + i, r1 + ni]))

	var front_c: int = pts.size()
	pts.append(Vector3(0.0, -hh * 0.08, hz))
	nrms.append(Vector3(0.0, 0.0, 1.0))
	uvs.append(Vector2(hw * inv_uv, hh * inv_uv))
	cols.append(_ao_col(0.32, 1.0, 0.02, 0.02))
	var front_r: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] - ring_n[i] * b
		pts.append(Vector3(p2.x, p2.y, hz))
		nrms.append(Vector3(0.0, 0.0, 1.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (hh - p2.y) * inv_uv))
		var bot_ao: float = (1.0 - smoothstep(-hh, -hh * 0.1, p2.y)) * 0.14
		cols.append(_ao_col(clampf(p2.y / maxf(hh, 1.0) * 0.45 + 0.22, -0.4, 0.88), 1.0, 0.03, bot_ao))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([front_c, front_r + i, front_r + ni]))

	var back_c: int = pts.size()
	pts.append(Vector3(0.0, -hh * 0.08, -hz))
	nrms.append(Vector3(0.0, 0.0, -1.0))
	uvs.append(Vector2(0.5, 0.5))
	cols.append(_ao_col(-0.2, -1.0, 0.08, 0.18))
	var back_r: int = pts.size()
	for i in range(n_ring):
		var p2: Vector2 = ring_p[i] - ring_n[i] * b
		pts.append(Vector3(p2.x, p2.y, -hz))
		nrms.append(Vector3(0.0, 0.0, -1.0))
		uvs.append(Vector2((p2.x + hw) * inv_uv, (hh - p2.y) * inv_uv))
		cols.append(_ao_col(-0.2, -1.0, 0.08, 0.18))
	for i in range(n_ring):
		var ni: int = (i + 1) % n_ring
		idx.append_array(PackedInt32Array([back_c, back_r + ni, back_r + i]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _build_lathe(profile: Array, segs: int, shadow_tint: Color = Color(0.76, 0.70, 0.64, 1.0)) -> ArrayMesh:
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var idx: PackedInt32Array = PackedInt32Array()
	var rings: int = profile.size()
	var stride: int = segs + 1
	for j in range(rings):
		var pr: Array = profile[j]
		var rad: float = float(pr[0])
		var py: float = float(pr[1])
		var nr: float = float(pr[2])
		var ny: float = float(pr[3])
		var vv: float = float(pr[4])
		var b_ao: float = float(pr[5])
		for i in range(segs + 1):
			var uf: float = float(i) / float(segs)
			var th: float = TAU * uf
			var st: float = sin(th)
			var ct: float = cos(th)
			pts.append(Vector3(rad * st, py, rad * ct))
			var nv: Vector3 = Vector3(nr * st, ny, nr * ct).normalized()
			nrms.append(nv)
			uvs.append(Vector2(uf * 2.0, vv))
			cols.append(_ao_col(nv.y, nv.z, 0.06, b_ao, shadow_tint))
	for j in range(rings - 1):
		for i in range(segs):
			var k: int = j * stride + i
			idx.append_array(PackedInt32Array([k, k + stride, k + 1, k + 1, k + stride, k + stride + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am: ArrayMesh = ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


func _unit_foot_bun(stage) -> ArrayMesh:
	# 精致车削立体书/木雕圆墩脚（带底部踏垫收沿、饱满鼓肚与顶颈暗槽）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_foot_bun"):
		var prof: Array = [
			[0.0, -0.50, 0.0, -1.0, 1.00, 0.34],
			[0.74, -0.50, 0.0, -1.0, 0.96, 0.32],
			[0.86, -0.38, 0.78, -0.62, 0.84, 0.26],
			[1.00, -0.06, 1.00, 0.00, 0.56, 0.12],
			[0.92, 0.24, 0.84, 0.54, 0.30, 0.06],
			[0.70, 0.38, 0.62, 0.78, 0.16, 0.18],
			[0.82, 0.48, 0.44, 0.90, 0.06, 0.24],
			[0.0, 0.50, 0.0, 1.0, 0.00, 0.24]
		]
		mdict["_sdmesh_foot_bun"] = _build_lathe(prof, 18)
	return mdict["_sdmesh_foot_bun"]


func _unit_rod(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_rod"):
		var prof: Array = [
			[0.0, -0.50, 0.0, -1.0, 1.0, 0.20],
			[0.88, -0.50, 0.0, -1.0, 0.96, 0.20],
			[1.00, -0.44, 1.0, 0.0, 0.90, 0.14],
			[1.00, 0.44, 1.0, 0.0, 0.10, 0.04],
			[0.88, 0.50, 0.0, 1.0, 0.04, 0.0],
			[0.0, 0.50, 0.0, 1.0, 0.0, 0.0]
		]
		mdict["_sdmesh_rod"] = _build_lathe(prof, 14)
	return mdict["_sdmesh_rod"]


func _unit_pebble(stage) -> ArrayMesh:
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_pebble"):
		var prof: Array = []
		var rings: int = 10
		for j in range(rings + 1):
			var a: float = -PI * 0.5 + PI * float(j) / float(rings)
			var ca: float = cos(a)
			var sa: float = sin(a)
			var b_ao: float = (1.0 - smoothstep(-1.0, 0.05, sa)) * 0.24
			prof.append([ca, sa, ca, sa, 1.0 - float(j) / float(rings), b_ao])
		mdict["_sdmesh_pebble"] = _build_lathe(prof, 16)
	return mdict["_sdmesh_pebble"]


func _unit_rock(stage) -> ArrayMesh:
	# 有机多面圆润溪石 / 岩土嵌石（低面数手工雕塑感，告别机械椭圆球）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_rock"):
		var segs: int = 12
		var rings: int = 7
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		for j in range(rings + 1):
			var vf: float = float(j) / float(rings)
			var phi: float = -PI * 0.46 + PI * 0.94 * vf
			var cy: float = sin(phi)
			var cr: float = cos(phi)
			var b_ao: float = (1.0 - smoothstep(-0.9, 0.15, cy)) * 0.28
			for i in range(segs + 1):
				var uf: float = float(i) / float(segs)
				var th: float = TAU * uf
				var wobble: float = 1.0 + 0.12 * sin(th * 3.0 + 0.4) * cr + 0.08 * cos(th * 5.0 - phi * 2.0) * cr
				var py: float = cy * (0.62 if cy < 0.0 else 0.94)
				var px: float = cr * sin(th) * wobble
				var pz: float = cr * cos(th) * wobble * 0.88
				var nv: Vector3 = Vector3(px, py * 1.15, pz).normalized()
				pts.append(Vector3(px, py, pz))
				nrms.append(nv)
				uvs.append(Vector2(uf * 1.5, 1.0 - vf))
				cols.append(_ao_col(nv.y, nv.z, 0.08, b_ao))
		var stride: int = segs + 1
		for j in range(rings):
			for i in range(segs):
				var k: int = j * stride + i
				idx.append_array(PackedInt32Array([k, k + stride, k + 1, k + 1, k + stride, k + stride + 1]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_sdmesh_rock"] = am
	return mdict["_sdmesh_rock"]


func _unit_crystal(stage) -> ArrayMesh:
	# 六棱切面晶簇单晶（原点在底心，高 1.0，供月亮山谷 land07 外缘自然晶簇复用）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_crystal"):
		var sides: int = 6
		var sh_tint: Color = Color(0.54, 0.58, 0.88, 1.0)
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()

		var tip: Vector3 = Vector3(0.0, 1.0, 0.0)
		var ring_mid: Array[Vector3] = []
		var ring_bot: Array[Vector3] = []
		for i in range(sides):
			var a: float = TAU * float(i) / float(sides) + 0.25
			var r_mod: float = 0.88 if i % 2 == 0 else 1.04
			ring_mid.append(Vector3(cos(a) * r_mod, 0.68, sin(a) * r_mod))
			ring_bot.append(Vector3(cos(a) * r_mod * 0.84, 0.0, sin(a) * r_mod * 0.84))

		# 逐切面独立法线，确保晶体切面高光锐利剔透
		for i in range(sides):
			var ni: int = (i + 1) % sides
			var b0: Vector3 = ring_bot[i]
			var b1: Vector3 = ring_bot[ni]
			var m0: Vector3 = ring_mid[i]
			var m1: Vector3 = ring_mid[ni]

			# 棱柱侧面
			var fn_s: Vector3 = (m0 - b0).cross(b1 - b0).normalized()
			var base_s: int = pts.size()
			var sv: Array[Vector3] = [b0, b1, m1, m0]
			var sv_ao: Array[float] = [0.34, 0.34, 0.08, 0.08]
			var su: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.3), Vector2(0.0, 0.3)]
			for k in range(4):
				pts.append(sv[k])
				nrms.append(fn_s)
				uvs.append(su[k])
				cols.append(_ao_col(fn_s.y + (0.08 if i % 2 == 0 else -0.04), fn_s.z, 0.08, sv_ao[k], sh_tint))
			idx.append_array(PackedInt32Array([base_s, base_s + 1, base_s + 2, base_s, base_s + 2, base_s + 3]))

			# 晶尖锥面
			var fn_t: Vector3 = (tip - m0).cross(m1 - m0).normalized()
			var base_t: int = pts.size()
			pts.append(m0)
			pts.append(m1)
			pts.append(tip)
			for _k in range(3):
				nrms.append(fn_t)
			uvs.append(Vector2(0.0, 0.3))
			uvs.append(Vector2(1.0, 0.3))
			uvs.append(Vector2(0.5, 0.0))
			cols.append(_ao_col(fn_t.y, fn_t.z, 0.06, 0.06, sh_tint))
			cols.append(_ao_col(fn_t.y, fn_t.z, 0.06, 0.06, sh_tint))
			cols.append(_ao_col(1.0, 0.4, 0.02, 0.0, sh_tint))
			idx.append_array(PackedInt32Array([base_t, base_t + 1, base_t + 2]))

		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_sdmesh_crystal"] = am
	return mdict["_sdmesh_crystal"]


func _unit_tuft(stage) -> ArrayMesh:
	# 三叶饱满圆润微缩草丛/苔芽（单网格 1 draw call，原点在底心，高 1.0）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_tuft"):
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var sh_tint: Color = Color(0.52, 0.66, 0.44, 1.0)
		var blades: Array = [
			[Vector3(-0.34, 0.0, 0.06), -0.44, 0.78, 0.26],
			[Vector3(0.0, 0.0, 0.14), 0.04, 1.00, 0.30],
			[Vector3(0.36, 0.0, 0.02), 0.48, 0.74, 0.25]
		]
		for bl_raw in blades:
			var bl: Array = bl_raw
			var org: Vector3 = bl[0]
			var lean: float = float(bl[1])
			var bh: float = float(bl[2])
			var bw: float = float(bl[3])
			var base_i: int = pts.size()
			var p_bl: Vector3 = org + Vector3(-bw, 0.0, 0.0)
			var p_br: Vector3 = org + Vector3(bw, 0.0, 0.0)
			var p_ml: Vector3 = org + Vector3(-bw * 0.75 + lean * 0.45, bh * 0.56, 0.14)
			var p_mr: Vector3 = org + Vector3(bw * 0.75 + lean * 0.45, bh * 0.56, 0.14)
			var p_tip: Vector3 = org + Vector3(lean, bh, 0.04)
			var verts: Array[Vector3] = [p_bl, p_br, p_mr, p_ml, p_tip]
			var v_aos: Array[float] = [0.28, 0.28, 0.08, 0.08, 0.0]
			var v_uvs: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.85, 0.45), Vector2(0.15, 0.45), Vector2(0.5, 0.0)]
			for k in range(5):
				pts.append(verts[k])
				nrms.append(Vector3(lean * 0.28, 0.45, 0.85).normalized())
				uvs.append(v_uvs[k])
				cols.append(_ao_col(0.35 + float(k) * 0.14, 0.85, 0.04, v_aos[k], sh_tint))
			idx.append_array(PackedInt32Array([
				base_i, base_i + 2, base_i + 1,
				base_i, base_i + 3, base_i + 2,
				base_i + 3, base_i + 4, base_i + 2
			]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_sdmesh_tuft"] = am
	return mdict["_sdmesh_tuft"]


func _unit_log_end(stage) -> ArrayMesh:
	# 圆润木筏原木端段（沿 Z 轴横躺，高/宽半径 1.0、长 1.0，两端圆润倒角，供水面木筏边沿复用）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_log_end"):
		var prof: Array = [
			[0.0, -0.50, 0.0, -1.0, 1.00, 0.24],
			[0.74, -0.50, 0.0, -1.0, 0.96, 0.22],
			[0.96, -0.42, 0.72, -0.69, 0.86, 0.16],
			[1.00, -0.28, 1.00, 0.00, 0.72, 0.10],
			[1.00, 0.28, 1.00, 0.00, 0.28, 0.06],
			[0.96, 0.42, 0.72, 0.69, 0.14, 0.04],
			[0.74, 0.50, 0.0, 1.0, 0.04, 0.02],
			[0.0, 0.50, 0.0, 1.0, 0.00, 0.02]
		]
		mdict["_sdmesh_log_end"] = _build_lathe(prof, 16)
	return mdict["_sdmesh_log_end"]


func _unit_corner_clasp(stage) -> ArrayMesh:
	# 精致三维书角/台角黄铜护角扣（原点在内角，沿 +X 与 -Z 展开各 1.0，厚 0.34，供立体书与城堡石台复用）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_corner_clasp"):
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var boxes: Array = [
			[Vector3(0.50, 0.0, 0.0), Vector3(1.00, 0.36, 0.24)],
			[Vector3(0.0, 0.0, -0.50), Vector3(0.24, 0.36, 1.00)]
		]
		var faces: Array = [
			[Vector3(0.0, 0.0, 1.0), Vector3(-1.0, -1.0, 1.0), Vector3(1.0, -1.0, 1.0), Vector3(1.0, 1.0, 1.0), Vector3(-1.0, 1.0, 1.0)],
			[Vector3(0.0, 0.0, -1.0), Vector3(1.0, -1.0, -1.0), Vector3(-1.0, -1.0, -1.0), Vector3(-1.0, 1.0, -1.0), Vector3(1.0, 1.0, -1.0)],
			[Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 1.0, 1.0), Vector3(1.0, 1.0, 1.0), Vector3(1.0, 1.0, -1.0), Vector3(-1.0, 1.0, -1.0)],
			[Vector3(0.0, -1.0, 0.0), Vector3(-1.0, -1.0, -1.0), Vector3(1.0, -1.0, -1.0), Vector3(1.0, -1.0, 1.0), Vector3(-1.0, -1.0, 1.0)],
			[Vector3(-1.0, 0.0, 0.0), Vector3(-1.0, -1.0, -1.0), Vector3(-1.0, -1.0, 1.0), Vector3(-1.0, 1.0, 1.0), Vector3(-1.0, 1.0, -1.0)],
			[Vector3(1.0, 0.0, 0.0), Vector3(1.0, -1.0, 1.0), Vector3(1.0, -1.0, -1.0), Vector3(1.0, 1.0, -1.0), Vector3(1.0, 1.0, 1.0)]
		]
		for box_raw in boxes:
			var bx: Array = box_raw
			var bc: Vector3 = bx[0]
			var bh: Vector3 = (bx[1] as Vector3) * 0.5
			for f_raw in faces:
				var f: Array = f_raw
				var fn: Vector3 = f[0]
				var b_i: int = pts.size()
				var u_cs: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)]
				for vi in range(4):
					var cs: Vector3 = f[vi + 1]
					var vp: Vector3 = bc + Vector3(cs.x * bh.x, cs.y * bh.y, cs.z * bh.z)
					pts.append(vp)
					nrms.append(fn)
					uvs.append(u_cs[vi])
					cols.append(_ao_col(fn.y, fn.z, 0.06, 0.14 if vp.y < 0.0 else 0.0))
				# Godot 顺时针正面绕序，保证六面法线均朝外受光
				idx.append_array(PackedInt32Array([b_i, b_i + 2, b_i + 1, b_i, b_i + 3, b_i + 2]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_sdmesh_corner_clasp"] = am
	return mdict["_sdmesh_corner_clasp"]


func _unit_leaf_pad(stage) -> ArrayMesh:
	# 饱满带缺口微缩立体荷叶 / 阔叶（XZ 平面半径 1.0、厚 0.24）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_leaf_pad"):
		var segs: int = 20
		var pts: PackedVector3Array = PackedVector3Array()
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var idx: PackedInt32Array = PackedInt32Array()
		var sh_tint: Color = Color(0.48, 0.66, 0.44, 1.0)
		pts.append(Vector3(0.0, 0.14, 0.0))
		nrms.append(Vector3(0.0, 1.0, 0.0))
		uvs.append(Vector2(0.5, 0.5))
		cols.append(_ao_col(0.84, 0.25, 0.02, 0.08, sh_tint))
		pts.append(Vector3(0.0, -0.10, 0.0))
		nrms.append(Vector3(0.0, -1.0, 0.0))
		uvs.append(Vector2(0.5, 0.5))
		cols.append(_ao_col(-1.0, 0.0, 0.08, 0.26, sh_tint))
		for i in range(segs + 1):
			var ang: float = lerpf(0.24, TAU - 0.24, float(i) / float(segs))
			var wave_r: float = 0.93 + 0.07 * sin(ang * 5.0)
			var px: float = cos(ang) * wave_r
			var pz: float = sin(ang) * wave_r
			pts.append(Vector3(px, 0.08, pz))
			nrms.append(Vector3(px * 0.28, 0.92, pz * 0.28).normalized())
			uvs.append(Vector2(0.5 + px * 0.45, 0.5 + pz * 0.45))
			cols.append(_ao_col(0.95, 0.20, 0.04, 0.0, sh_tint))
			pts.append(Vector3(px * 0.94, -0.10, pz * 0.94))
			nrms.append(Vector3(px * 0.72, -0.68, pz * 0.72).normalized())
			uvs.append(Vector2(0.5 + px * 0.45, 0.5 + pz * 0.45))
			cols.append(_ao_col(-0.55, 0.10, 0.08, 0.24, sh_tint))
		for i in range(segs):
			var t0: int = 2 + i * 2
			var b0: int = t0 + 1
			var t1: int = 2 + (i + 1) * 2
			var b1: int = t1 + 1
			idx.append_array(PackedInt32Array([0, t0, t1, 1, b1, b0, t0, b0, t1, t1, b0, b1]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_sdmesh_leaf_pad"] = am
	return mdict["_sdmesh_leaf_pad"]


func _unit_ribbon(stage) -> ArrayMesh:
	# 立体绘本微垂燕尾丝带书签（顶宽 1.0、高 1.0、厚 0.18，微带自然垂坠弧度）
	var mdict: Dictionary = stage.toys.meshes
	if not mdict.has("_sdmesh_ribbon"):
		var pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.50, 0.00, 0.09), Vector3(0.50, 0.00, 0.09),
			Vector3(0.46, -0.52, 0.18), Vector3(-0.46, -0.52, 0.18),
			Vector3(0.48, -1.00, 0.06), Vector3(0.00, -0.74, 0.12), Vector3(-0.48, -1.00, 0.06),
			Vector3(-0.50, 0.00, -0.09), Vector3(0.50, 0.00, -0.09),
			Vector3(0.46, -0.52, 0.00), Vector3(-0.46, -0.52, 0.00),
			Vector3(0.48, -1.00, -0.12), Vector3(0.00, -0.74, -0.06), Vector3(-0.48, -1.00, -0.12)
		])
		var nrms: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		for i in range(14):
			var p: Vector3 = pts[i]
			var is_f: bool = i < 7
			nrms.append(Vector3(0.0, 0.12 if p.y > -0.5 else -0.10, 1.0 if is_f else -1.0).normalized())
			uvs.append(Vector2(p.x + 0.5, -p.y))
			cols.append(_ao_col(0.40 + p.y * 0.42, 1.0 if is_f else -1.0, 0.06, 0.08 if is_f else 0.22))
		var idx: PackedInt32Array = PackedInt32Array([
			# 正面两段微弯
			0, 1, 2, 0, 2, 3,
			3, 2, 5, 3, 5, 6, 2, 4, 5,
			# 背面两段微弯
			7, 9, 8, 7, 10, 9,
			10, 12, 9, 10, 13, 12, 9, 12, 11,
			# 左右厚边
			1, 8, 2, 2, 8, 9, 2, 9, 4, 4, 9, 11,
			0, 3, 7, 3, 10, 7, 3, 6, 10, 6, 13, 10
		])
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		var am: ArrayMesh = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mdict["_sdmesh_ribbon"] = am
	return mdict["_sdmesh_ribbon"]


# ==============================================================================
# 7. 三层扎实接地软影、水下倒影与有机水际波纹（彻底消除悬浮贴片感）
# ==============================================================================

func _p3(x: float, design_y: float, z: float) -> Vector3:
	return Vector3(x, 720.0 - design_y, z)


func _build_ground_shadows(stage, root: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	if stage.shadow_tex == null:
		return
	var base_mode: String = str(layout["base_mode"])
	if base_mode == "grounded_legs":
		_build_grounded_legs_shadows(stage, root, mat_cache, info, layout, theme)
		return
	if base_mode == "shadow_only":
		_build_shadow_only_ground(stage, root, mat_cache, info, layout, theme)
		return

	var quad: QuadMesh = _ensure_unit_quad(stage)
	var cx: float = float(layout["deck_cx"])
	var w: float = float(layout["deck_w"])
	var bot_y: float = float(layout["deck_bot_y"])
	var sh_z: float = float(layout["ground_sh_z"])
	var pad_mode: bool = bool(layout["pad_mode"])
	var family: String = str(theme["family"])
	var is_water: bool = bool(theme["is_water"])
	var has_water_surface: bool = bool(theme["has_water_surface"])
	var is_crystal: bool = bool(theme["is_crystal"])
	var is_night: bool = bool(theme["is_night"])
	var sh_col: Color = theme["shadow_color"]

	# 真水面与月亮山谷水际：先铺外层柔和有机波纹与水下深青倒影，干燥木栈道不绘水波纹
	if has_water_surface or is_crystal:
		var rip_tint: Color = Color("#a8c2ff") if is_crystal else (Color("#94e0fa") if is_night else Color("#d4fbff"))
		var rip_a: float = 0.28 if is_crystal else (0.34 if is_night else 0.56)
		var rip_mat: StandardMaterial3D = _get_fx_quad_mat(stage, mat_cache, "ripple", rip_tint, rip_a, false, -2)
		var rip_w: float = minf(w * 1.24, 900.0)
		var rip_h: float = clampf(float(layout["deck_depth"]) * 0.72, 46.0, 78.0)
		_add_mi(root, quad, rip_mat, _p3(cx, bot_y - 4.0, sh_z - 3.0), Vector3(rip_w, rip_h, 1.0))

		# 水下深色倒影层（顺应水波纵深向下拉长少许，营造水体折射厚度）
		var sub_col: Color = sh_col.darkened(0.16)
		var sub_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sub_col, clampf(0.46 if has_water_surface else 0.38, 0.24, 0.54), -2)
		_add_mi(root, quad, sub_mat, _p3(cx + 4.0, bot_y + 4.0, sh_z - 2.0), Vector3(w * 1.04, 34.0 if not pad_mode else 20.0, 1.0))

	# 层 1：顺应左上暖阳、向右下方投射的大范围环境漫射软影（显著增强重力与前后纵深）
	var amb_a: float = (0.28 if pad_mode else 0.40) * (1.16 if is_night else 1.0)
	var amb_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col, clampf(amb_a, 0.20, 0.52), -2)
	var amb_rx: float = w * (0.58 if is_water else 0.59)
	var amb_ry: float = clampf(16.0 if pad_mode else 23.0, 12.0, 26.0)
	_add_mi(root, quad, amb_mat, _p3(cx + 13.0, bot_y + 6.0, sh_z - 1.0), Vector3(amb_rx * 2.0, amb_ry * 2.0, 1.0))

	# 层 2：紧贴底缘的高浓度接地锚定影（让小洲/苔草土块/立体书/石台沉稳压住地面）
	var mid_a: float = (0.38 if pad_mode else 0.52) * (1.12 if is_night else 1.0)
	var mid_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col.darkened(0.20), clampf(mid_a, 0.28, 0.62), -2)
	var mid_rx: float = w * 0.51
	var mid_ry: float = 9.0 if pad_mode else 13.5
	_add_mi(root, quad, mid_mat, _p3(cx + 3.0, bot_y + 1.0, sh_z), Vector3(mid_rx * 2.0, mid_ry * 2.0, 1.0))

	# 层 3：底脚接触核心 AO 影或无脚生态的贴地暗沟芯影
	var foot_h: float = float(layout["foot_h"])
	if foot_h > 2.0:
		var foot_xs: Array[float] = _compute_foot_xs(cx, w)
		var core_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col.darkened(0.30), clampf(0.58 * (1.10 if is_night else 1.0), 0.42, 0.68), -2)
		for fx in foot_xs:
			_add_mi(root, quad, core_mat, _p3(fx + 2.5, bot_y + 1.0, sh_z + 1.0), Vector3(56.0, 17.0, 1.0))
	elif not pad_mode and family in ["meadow", "water", "crystal"]:
		# 无脚底座在左中右三段补强贴地/水际暗缝芯影，增强底盘曲线贴合感
		var seam_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col.darkened(0.28), clampf(0.48, 0.36, 0.58), -2)
		var seg_offs: Array[float] = [-w * 0.30, 0.0, w * 0.30]
		for sox in seg_offs:
			_add_mi(root, quad, seam_mat, _p3(cx + sox + 2.0, bot_y - 1.5, sh_z + 0.8), Vector3(w * 0.34, 12.0, 1.0))


func _build_grounded_legs_shadows(stage, root: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 桌腿/柱脚本身着地的完整家具：不外挂垫条，改用顺应左上主光方向的桌底环境影与每条腿精准足底接触影
	var legs: Array = info["grounded_legs"]
	if legs.is_empty():
		return
	var quad: QuadMesh = _ensure_unit_quad(stage)
	var sh_z: float = float(layout["ground_sh_z"])
	var is_night: bool = bool(theme["is_night"])
	var is_sunset: bool = str(theme["mood"]) == "sunset"
	var sh_col: Color = theme["shadow_color"]
	var dir_mul: float = 1.32 if is_sunset else 1.0

	var span_l: float = 1e9
	var span_r: float = -1e9
	var max_leg_b: float = -1e9
	for lg_raw in legs:
		var lg: Dictionary = lg_raw
		span_l = minf(span_l, float(lg["l"]))
		span_r = maxf(span_r, float(lg["r"]))
		max_leg_b = maxf(max_leg_b, float(lg["b"]))

	# 层 1：家具桌腹下方柔和环境漫射影（对齐真实腿距，低底位时收紧纵厚保底部操作净空）
	var span_w: float = maxf(140.0, span_r - span_l)
	var span_cx: float = (span_l + span_r) * 0.5
	var tight_bot: bool = max_leg_b >= 554.0
	var amb_a: float = clampf((0.25 if tight_bot else 0.28) * (1.16 if is_night else 1.0), 0.20, 0.36)
	var amb_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col, amb_a, -2)
	var amb_ry: float = 9.5 if tight_bot else 13.0
	var amb_y: float = max_leg_b + (1.0 if tight_bot else 2.5)
	_add_mi(root, quad, amb_mat, _p3(span_cx + 12.0 * dir_mul, amb_y, sh_z - 1.0), Vector3(span_w * 1.12, amb_ry * 2.0, 1.0))

	# 层 2 + 层 3：每条落地腿的方向投射软影与紧贴脚底的接触核心 AO 影（精准对齐腿脚不错位）
	var cast_a: float = clampf(0.32 * (1.14 if is_night else (1.08 if is_sunset else 1.0)), 0.24, 0.42)
	var core_a: float = clampf(0.50 * (1.12 if is_night else 1.0), 0.40, 0.60)
	var cast_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col.darkened(0.14), cast_a, -2)
	var core_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col.darkened(0.28), core_a, -2)

	var leg_limit: int = mini(legs.size(), 8)
	for i in range(leg_limit):
		var leg: Dictionary = legs[i]
		var lcx: float = float(leg["cx"])
		var lb: float = float(leg["b"])
		var lw: float = clampf(float(leg["w"]), 20.0, 76.0)
		var leg_tight: bool = lb >= 556.0
		var cast_dx: float = clampf(lw * 0.40 + 10.0 * dir_mul, 12.0, 32.0)
		var cast_dy: float = 1.2 if leg_tight else 2.2
		var cast_w: float = lw * 2.05 + 16.0 * dir_mul
		var cast_h: float = clampf(lw * (0.28 if leg_tight else 0.36), 10.0, 14.0 if leg_tight else 18.0)
		_add_mi(root, quad, cast_mat, _p3(lcx + cast_dx, lb + cast_dy, sh_z), Vector3(cast_w, cast_h, 1.0))

		var core_w: float = clampf(lw * 1.48, 34.0, 96.0)
		var core_h: float = clampf(lw * (0.20 if leg_tight else 0.24), 8.0, 11.0 if leg_tight else 13.0)
		_add_mi(root, quad, core_mat, _p3(lcx + 1.5, lb + 0.5, sh_z + 0.8), Vector3(core_w, core_h, 1.0))


func _build_shadow_only_ground(stage, root: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 超低净空或已自带宽实着地基座的主体：不硬塞悬空垫条，改为贴合底缘的方向柔和接地影
	var quad: QuadMesh = _ensure_unit_quad(stage)
	var cx: float = float(layout["deck_cx"])
	var w: float = float(layout["deck_w"])
	var bot_y: float = float(layout["vis_max_y"])
	var sh_z: float = float(layout["ground_sh_z"])
	var is_night: bool = bool(theme["is_night"])
	var is_sunset: bool = str(theme["mood"]) == "sunset"
	var is_crystal: bool = bool(theme["is_crystal"])
	var sh_col: Color = theme["shadow_color"]
	var dir_mul: float = 1.32 if is_sunset else 1.0

	if bool(theme["has_water_surface"]) or is_crystal:
		var rip_tint: Color = Color("#a8c2ff") if is_crystal else (Color("#94e0fa") if is_night else Color("#d4fbff"))
		var rip_a: float = 0.22 if is_crystal else (0.28 if is_night else 0.44)
		var rip_mat: StandardMaterial3D = _get_fx_quad_mat(stage, mat_cache, "ripple", rip_tint, rip_a, false, -2)
		_add_mi(root, quad, rip_mat, _p3(cx, bot_y - 2.0, sh_z - 2.0), Vector3(minf(w * 1.12, 860.0), 34.0, 1.0))

	var tight_bot: bool = bot_y >= 554.0
	var amb_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col, clampf(0.26 * (1.14 if is_night else 1.0), 0.20, 0.36), -2)
	var amb_ry: float = 10.0 if tight_bot else 13.0
	_add_mi(root, quad, amb_mat, _p3(cx + 11.0 * dir_mul, bot_y + (1.2 if tight_bot else 2.5), sh_z - 1.0), Vector3(w * 1.06, amb_ry * 2.0, 1.0))

	var core_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, sh_col.darkened(0.26), clampf(0.42 * (1.12 if is_night else 1.0), 0.34, 0.52), -2)
	var grounded: Array = info["grounded_props"]
	var sh_n: int = 0
	for gp_raw in grounded:
		if sh_n >= 8:
			break
		var gp: Dictionary = gp_raw
		var gcx: float = float(gp["cx"])
		var gw: float = clampf(float(gp["w"]), 28.0, w * 0.96)
		var gbot: float = float(gp["max_y"])
		var core_h: float = 10.0 if gbot >= 554.0 else 13.0
		_add_mi(root, quad, core_mat, _p3(gcx + 2.0, gbot + 0.8, sh_z + 0.6), Vector3(gw * 1.08, core_h, 1.0))
		sh_n += 1


func _compute_foot_xs(cx: float, w: float) -> Array[float]:
	var inset: float = clampf(w * 0.13, 36.0, 68.0)
	var span_h: float = maxf(64.0, w * 0.5 - inset)
	if w >= 520.0:
		return [cx - span_h, cx - span_h * 0.34, cx + span_h * 0.34, cx + span_h]
	if w >= 360.0:
		return [cx - span_h, cx, cx + span_h]
	return [cx - span_h, cx + span_h]


# ==============================================================================
# 8. 轻盈且与主题共生的立体绘本折页背板（去除多余钉子与重复缝线点缀）
# ==============================================================================

func _build_background_supports(stage, root: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	var has_builtin: bool = bool(info["has_built_in_backdrop"])
	var wall_floaters: Array = info["wall_floaters"]
	var pin_floaters: Array = info["pin_floaters"]
	var deck_l: float = float(layout["deck_l"])
	var deck_r: float = float(layout["deck_r"])
	var deck_cy: float = float(layout["deck_cy"])
	var half_y_proj: float = float(layout["half_y_proj"])
	var back_z: float = float(layout["backdrop_z"])

	var panel_rect: Rect2 = Rect2()

	if not has_builtin and not wall_floaters.is_empty():
		var f_min_x: float = 1e9
		var f_max_x: float = -1e9
		var f_min_y: float = 1e9
		var f_max_y: float = -1e9
		for c_raw in wall_floaters:
			var c: Dictionary = c_raw
			f_min_x = minf(f_min_x, float(c["min_x"]))
			f_max_x = maxf(f_max_x, float(c["max_x"]))
			f_min_y = minf(f_min_y, float(c["min_y"]))
			f_max_y = maxf(f_max_y, float(c["max_y"]))

		var p_l: float = maxf(f_min_x - 34.0, deck_l + 14.0)
		var p_r: float = minf(f_max_x + 34.0, deck_r - 14.0)
		if p_r - p_l < 150.0:
			var mid_f: float = clampf((f_min_x + f_max_x) * 0.5, deck_l + 90.0, deck_r - 90.0)
			p_l = maxf(deck_l + 14.0, mid_f - 78.0)
			p_r = minf(deck_r - 14.0, mid_f + 78.0)

		var p_w: float = maxf(120.0, p_r - p_l)
		var p_cx: float = (p_l + p_r) * 0.5
		var p_top: float = maxf(HARD_TOP_Y, f_min_y - 22.0)
		var is_wall_only: bool = bool(layout["pad_mode"]) and f_max_y < deck_cy - 125.0
		var p_bot: float = (f_max_y + 22.0) if is_wall_only else (deck_cy - half_y_proj * 0.14)
		var p_h: float = p_bot - p_top

		if p_h >= 72.0 and p_w >= 110.0:
			var p_cy: float = (p_top + p_bot) * 0.5
			var arch_style: String = str(theme["arch_style"])
			var panel_col: Color = theme["panel_color"]
			var rim_col: Color = theme["panel_rim_color"]
			var trim_col: Color = theme["trim_color"]

			# 1. 背板柔和后墙投影
			if stage.shadow_tex != null:
				var bsh_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, theme["shadow_color"], 0.24, -2)
				_add_mi(root, _ensure_unit_quad(stage), bsh_mat, _p3(p_cx + 8.0, p_cy + 10.0, back_z - 9.0), Vector3(p_w + 46.0, p_h + 34.0, 1.0))

			# 2. 外缘温润立体折页背衬框
			var rim_mesh: ArrayMesh = _get_arch_panel_mesh(stage, p_w + 14.0, p_h + 10.0, 8.0, arch_style)
			var rim_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", rim_col, "cloth")
			_add_mi(root, rim_mesh, rim_mat, _p3(p_cx, p_cy - 1.0, back_z - 3.5))

			# 3. 洁净暖水彩棉纸立体折页主面（告别暗灰斜格纹与圆钉）
			var face_mesh: ArrayMesh = _get_arch_panel_mesh(stage, p_w, p_h, 7.0, arch_style)
			var face_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", panel_col, "panel")
			_add_mi(root, face_mesh, face_mat, _p3(p_cx, p_cy, back_z))

			# 独立墙面挂板配纤巧圆木底杆与端帽
			if is_wall_only:
				var rod_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", theme["foot_color"], "wood")
				var gold_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", trim_col, "gold")
				var rod_m: ArrayMesh = _unit_rod(stage)
				var peb_m: ArrayMesh = _unit_pebble(stage)
				_add_mi(root, rod_m, rod_mat, _p3(p_cx, p_bot - 2.0, back_z + 2.5), Vector3(4.5, p_w + 18.0, 4.5), Vector3(0.0, 0.0, PI * 0.5))
				var ends: Array[float] = [-1.0, 1.0]
				for sx in ends:
					_add_mi(root, peb_m, gold_mat, _p3(p_cx + (p_w * 0.5 + 10.0) * sx, p_bot - 2.0, back_z + 2.8), Vector3(6.8, 6.8, 5.8))

			panel_rect = Rect2(p_l, p_top, p_w, p_h)

	# 对未被折页覆盖的顶部孤立小型飘浮物：竖起纤巧香槟金微缩支杆
	if not pin_floaters.is_empty():
		var rod_mesh: ArrayMesh = _unit_rod(stage)
		var peb_m: ArrayMesh = _unit_pebble(stage)
		var trim_col_pin: Color = theme["trim_color"]
		var pin_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", trim_col_pin.lerp(Color("#e8c376"), 0.5), "gold")
		var cap_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", theme["base_color"], "wood")
		var built_pins: int = 0
		var base_mode: String = str(layout["base_mode"])
		var support_top_y: float = float(info["furniture_support_top_y"])
		var pin_base_y: float = support_top_y if (base_mode == "grounded_legs" and support_top_y > 120.0) else (deck_cy - half_y_proj * 0.35)
		for pf_raw in pin_floaters:
			if built_pins >= 4:
				break
			var pf: Dictionary = pf_raw
			var pcx: float = float(pf["cx"])
			var pcy: float = float(pf["cy"])
			if pcx < deck_l + 10.0 or pcx > deck_r - 10.0:
				continue
			if panel_rect.has_area() and panel_rect.has_point(Vector2(pcx, pcy)):
				continue
			var rod_h: float = pin_base_y - pcy
			if rod_h < 34.0 or rod_h > 360.0:
				continue
			var mid_y: float = (pcy + pin_base_y) * 0.5
			_add_mi(root, rod_mesh, pin_mat, _p3(pcx, mid_y, back_z + 3.0), Vector3(2.4, rod_h, 2.4))
			_add_mi(root, peb_m, pin_mat, _p3(pcx, pcy + 2.0, back_z + 3.6), Vector3(4.2, 4.2, 3.4))
			_add_mi(root, peb_m, cap_mat, _p3(pcx, pin_base_y, back_z + 3.8), Vector3(8.0, 3.8, 6.2))
			built_pins += 1


# ==============================================================================
# 9. 七大生态实体雕塑底座（分作用域构建，杜绝平薄直板与千篇一律）
# ==============================================================================

func _edge_prop_clear(info: Dictionary, x_design: float, margin: float) -> bool:
	var grounded: Array = info["grounded_props"]
	for gp_raw in grounded:
		var gp: Dictionary = gp_raw
		if x_design >= float(gp["min_x"]) - margin and x_design <= float(gp["max_x"]) + margin:
			return false
	return true


func _build_display_base(stage, root: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	var base_mode: String = str(layout["base_mode"])
	if base_mode == "grounded_legs" or base_mode == "shadow_only":
		return
	var family: String = str(theme["family"])
	var pad_mode: bool = bool(layout["pad_mode"])
	var cx: float = float(layout["deck_cx"])
	var cy: float = float(layout["deck_cy"])
	var dz: float = float(layout["deck_z"])
	var tilt_x: float = float(layout["tilt_x"])

	var deck_grp: Node3D = Node3D.new()
	deck_grp.name = "display_deck_body"
	deck_grp.position = _p3(cx, cy, dz)
	deck_grp.rotation.x = tilt_x
	root.add_child(deck_grp)

	if pad_mode:
		_build_pad_base(stage, deck_grp, mat_cache, layout, theme)
		return

	match family:
		"water":
			_build_water_base(stage, deck_grp, mat_cache, info, layout, theme)
		"meadow":
			_build_meadow_base(stage, deck_grp, mat_cache, info, layout, theme)
		"storybook":
			_build_storybook_base(stage, root, deck_grp, mat_cache, layout, theme)
		"crystal":
			_build_crystal_base(stage, deck_grp, mat_cache, info, layout, theme)
		"snow":
			_build_snow_base(stage, root, deck_grp, mat_cache, layout, theme)
		_:
			# courtyard / night_stage
			_build_terrace_base(stage, root, deck_grp, mat_cache, layout, theme)


func _build_pad_base(stage, deck_grp: Node3D, mat_cache: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 超低净空分散小件场景：低矮温润生态/织物地垫，严格承托不顶高道具也不盖底栏
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])
	var family: String = str(theme["family"])
	var is_organic: bool = family in ["water", "meadow", "crystal"]

	if is_organic:
		var hull_style: String = "water_hull" if family == "water" else ("crystal_hull" if family == "crystal" else "soil_cutaway")
		var tex_k: String = "wood" if family == "water" else ("stone" if family == "crystal" else "moss")
		var st_k: String = "wood" if family == "water" else ("crystal" if family == "crystal" else "moss")
		var pad_m: ArrayMesh = _get_organic_hull_mesh(stage, w, h, d, hull_style)
		var pad_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, tex_k, theme["top_color"], st_k)
		_add_mi(deck_grp, pad_m, pad_mat, Vector3.ZERO)
		return

	# 非有机生态低矮立体地垫：调和主题色温避免亮白塑料条，柔和收边贴合地板
	var base_c: Color = theme["base_color"]
	var top_c: Color = theme["top_color"]
	var mat_edge_col: Color = base_c.darkened(0.08)
	var mat_top_col: Color = base_c.lerp(top_c, 0.36 if family == "storybook" else 0.46)
	var cr: float = clampf(minf(w, d) * 0.24, 12.0, 22.0)
	var base_tex: String = "paper" if family == "storybook" else "stone"
	var base_st: String = "cloth" if family == "storybook" else "stone"
	var base_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, base_tex, mat_edge_col, base_st)
	var top_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, base_tex, mat_top_col, base_st)
	var outer_m: ArrayMesh = _get_slab_mesh(stage, w + 4.0, h * 0.78, d + 4.0, cr + 2.0, 2.4)
	_add_mi(deck_grp, outer_m, base_mat, Vector3(0.0, -h * 0.12, 0.0))
	var inner_m: ArrayMesh = _get_slab_mesh(stage, w - 10.0, h * 0.64, d - 8.0, maxf(10.0, cr - 4.0), 2.0)
	_add_mi(deck_grp, inner_m, top_mat, Vector3(0.0, h * 0.14, 0.0))


func _build_water_base(stage, deck_grp: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 水面生态：有厚度曲线的玩具小洲 / 木筏岸边（池塘小洲 / 远航木筏码头 / 海湾金沙洲差异区分）
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])
	var cx: float = float(layout["deck_cx"])
	var variant: String = str(theme["variant"])

	var base_col: Color = theme["base_color"]
	var top_col: Color = theme["top_color"]
	var cap_col: Color = theme["cap_color"]
	var rock_col: Color = theme["rock_color"]
	var trim_col: Color = theme["trim_color"]
	var acc_col: Color = theme["accent_color"]

	# 1. 曲线有厚度的小洲底壳（向下收束入水并带水青深影，彻底告别浮空直板）
	var hull_h: float = maxf(14.0, h * 0.78)
	var hull_tex: String = "wood" if variant == "harbor_raft" else "earth"
	var hull_style_m: String = "wood" if variant == "harbor_raft" else "earth"
	var hull_m: ArrayMesh = _get_organic_hull_mesh(stage, w + 10.0, hull_h, d + 8.0, "water_hull")
	var hull_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, hull_tex, base_col, hull_style_m)
	_add_mi(deck_grp, hull_m, hull_mat, Vector3(0.0, -h * 0.14, 0.0))

	# 2. 顶部承载面：池塘为外圈苔草岸边 + 内嵌蜂蜜曲线木筏板；码头为全幅弧边厚橡木栈板；海湾为暖金沙洲 + 漂流木板
	var deck_h_top: float = maxf(10.0, h * 0.44)
	if variant == "pond_islet":
		var bank_m: ArrayMesh = _get_overhang_cap_mesh(stage, w + 8.0, deck_h_top * 0.92, d + 6.0, "moss_cap")
		var bank_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "moss", cap_col, "moss")
		_add_mi(deck_grp, bank_m, bank_mat, Vector3(0.0, h * 0.20, 0.0))

		var raft_m: ArrayMesh = _get_overhang_cap_mesh(stage, w - 34.0, deck_h_top * 0.88, d - 16.0, "raft_cap")
		var raft_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", top_col, "wood")
		_add_mi(deck_grp, raft_m, raft_mat, Vector3(0.0, h * 0.28, 1.5))
	elif variant == "sand_cove":
		var sand_m: ArrayMesh = _get_overhang_cap_mesh(stage, w + 6.0, deck_h_top, d + 5.0, "moss_cap")
		var sand_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", cap_col, "stone")
		_add_mi(deck_grp, sand_m, sand_mat, Vector3(0.0, h * 0.22, 0.0))

		var plank_m: ArrayMesh = _get_overhang_cap_mesh(stage, w - 42.0, deck_h_top * 0.72, d - 22.0, "raft_cap")
		var plank_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", top_col.darkened(0.08), "wood")
		_add_mi(deck_grp, plank_m, plank_mat, Vector3(0.0, h * 0.30, 1.0))
	else:
		# harbor_raft：厚实弧边木筏码头甲板 + 两侧横木捆扎
		var dock_m: ArrayMesh = _get_overhang_cap_mesh(stage, w + 4.0, deck_h_top, d + 4.0, "raft_cap")
		var dock_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", top_col, "wood")
		_add_mi(deck_grp, dock_m, dock_mat, Vector3(0.0, h * 0.24, 0.0))

	# 3. 两端实体双圆木捆扎端头与绳环（强化木筏岸边手作立体手感，绝无机械排钉）
	var log_m: ArrayMesh = _unit_log_end(stage)
	var rope_m: ArrayMesh = _unit_rod(stage)
	var timber_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", top_col.darkened(0.14), "wood")
	var timber_lt: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", top_col.lightened(0.06), "wood")
	var rope_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", Color("#e5d4b0"), "cloth")
	var log_x: float = w * 0.5 - (18.0 if variant == "harbor_raft" else 24.0)
	var log_len: float = d * 0.74
	var sides: Array[float] = [-1.0, 1.0]
	for sd in sides:
		_add_mi(deck_grp, log_m, timber_mat, Vector3(sd * log_x, h * 0.10, 2.0), Vector3(8.5, log_len, 8.5), Vector3(PI * 0.5, 0.0, 0.0))
		_add_mi(deck_grp, log_m, timber_lt, Vector3(sd * (log_x - 14.0), h * 0.14, 3.5), Vector3(7.4, log_len * 0.94, 7.4), Vector3(PI * 0.5, 0.0, 0.0))
		_add_mi(deck_grp, rope_m, rope_mat, Vector3(sd * log_x, h * 0.12, d * 0.22), Vector3(9.6, 5.5, 9.6), Vector3(PI * 0.5, 0.0, 0.0))
		if variant == "harbor_raft":
			# 码头外角竖直系船木桩（压低在台面边缘，不侵占操作区）
			var post_wx: float = cx + sd * (w * 0.5 - 10.0)
			if _edge_prop_clear(info, post_wx, 20.0):
				_add_mi(deck_grp, log_m, timber_mat, Vector3(sd * (w * 0.5 - 10.0), h * 0.24, d * 0.30), Vector3(7.5, 22.0, 7.5))
			# 码头左右前肩短捆扎木枕，保持中央前缘自然拱弧
			_add_mi(deck_grp, log_m, timber_mat, Vector3(sd * (w * 0.28), h * 0.14, d * 0.42), Vector3(5.4, clampf(w * 0.20, 48.0, 96.0), 5.4), Vector3(0.0, sd * 0.08, PI * 0.5))

	# 4. 非对称自然岸际点缀（仅池塘小洲铺荷叶与花苞，海港木栈道与沙滩仅留低溪石并避让角色）
	var rock_m: ArrayMesh = _unit_rock(stage)
	var rock_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", rock_col, "stone")
	var rock_dk: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", rock_col.darkened(0.16), "stone")

	# 控制外探不越过左右角色安全边界
	var left_room: float = maxf(0.0, float(layout["deck_l"]) - (HARD_LEFT_X - 4.0))
	var right_room: float = maxf(0.0, (HARD_RIGHT_X + 4.0) - float(layout["deck_r"]))
	var ext_l: float = minf(10.0, left_room * 0.7)
	var ext_r: float = minf(10.0, right_room * 0.7)

	# 左、右水际低溪石群（非对称错落）
	_add_mi(deck_grp, rock_m, rock_mat, Vector3(-w * 0.41, -h * 0.06, d * 0.48), Vector3(12.5, 7.5, 9.0), Vector3(0.0, 0.4, 0.0))
	_add_mi(deck_grp, rock_m, rock_dk, Vector3(-w * 0.35, -h * 0.14, d * 0.50), Vector3(7.5, 5.0, 6.2), Vector3(0.0, -0.8, 0.0))
	_add_mi(deck_grp, rock_m, rock_dk, Vector3(w * 0.38, -h * 0.08, d * 0.48), Vector3(14.0, 8.2, 9.5), Vector3(0.0, -0.5, 0.0))
	_add_mi(deck_grp, rock_m, rock_mat, Vector3(w * 0.31, -h * 0.16, d * 0.51), Vector3(8.5, 5.4, 7.0), Vector3(0.0, 1.1, 0.0))

	# 池塘小洲专属双侧非对称荷叶簇与单朵小花苞（按需创建材质，避免海港/沙滩多余分配）
	if variant == "pond_islet":
		var leaf_m: ArrayMesh = _unit_leaf_pad(stage)
		var peb_m: ArrayMesh = _unit_pebble(stage)
		var leaf_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "moss", Color("#5cb868"), "moss")
		var leaf_lt: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "moss", Color("#76cc74"), "moss")
		var bud_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", acc_col, "ceramic")
		var gold_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", trim_col, "gold")
		_add_mi(deck_grp, leaf_m, leaf_mat, Vector3(-w * 0.5 - ext_l * 0.4, -h * 0.34, d * 0.24), Vector3(22.0, 14.0, 18.0), Vector3(0.0, 0.55, 0.0))
		_add_mi(deck_grp, leaf_m, leaf_lt, Vector3(-w * 0.5 + 10.0, -h * 0.28, d * 0.42), Vector3(13.5, 11.0, 12.0), Vector3(0.0, 2.35, 0.0))
		_add_mi(deck_grp, peb_m, bud_mat, Vector3(-w * 0.5 - ext_l * 0.2, -h * 0.20, d * 0.22), Vector3(5.6, 5.2, 5.6))
		_add_mi(deck_grp, peb_m, gold_mat, Vector3(-w * 0.5 - ext_l * 0.2, -h * 0.14, d * 0.24), Vector3(2.8, 2.2, 2.8))
		_add_mi(deck_grp, leaf_m, leaf_mat, Vector3(w * 0.5 + ext_r * 0.35, -h * 0.34, d * 0.16), Vector3(19.0, 13.0, 16.5), Vector3(0.0, -2.2, 0.0))


func _build_meadow_base(stage, deck_grp: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 草地生态：有阴影的剖面岩土苔草或花叶小底盘（杜绝白塑料腰线与机械红点）
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])
	var cx: float = float(layout["deck_cx"])
	var variant: String = str(theme["variant"])

	var cap_col: Color = theme["cap_color"]
	var base_col: Color = theme["base_color"]
	var rock_col: Color = theme["rock_color"]
	var trim_col: Color = theme["trim_color"]
	var acc_col: Color = theme["accent_color"]

	# 1. 下层厚实收底岩土剖面（顶部自带深苔草遮蔽阴影，底部自然收进草地接触影）
	var soil_h: float = maxf(14.0, h * 0.74)
	var soil_m: ArrayMesh = _get_organic_hull_mesh(stage, w - 4.0, soil_h, d - 4.0, "soil_cutaway")
	var soil_tex: String = "stone" if variant == "garden_terrace" else "earth"
	var soil_st: String = "stone" if variant == "garden_terrace" else "earth"
	var soil_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, soil_tex, base_col, soil_st)
	_add_mi(deck_grp, soil_m, soil_mat, Vector3(0.0, -h * 0.16, 0.0))

	# 2. 上层蓬松有机垂檐苔草 / 花叶波瓣顶盖（覆盖在岩土剖面之上形成立体阴影错层）
	var cap_style: String = "leaf_cap" if variant == "flower_meadow" else "moss_cap"
	var cap_h: float = maxf(11.0, h * 0.48)
	var cap_m: ArrayMesh = _get_overhang_cap_mesh(stage, w + 10.0, cap_h, d + 8.0, cap_style)
	var cap_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "moss", cap_col, "moss")
	_add_mi(deck_grp, cap_m, cap_mat, Vector3(0.0, h * 0.24, 0.0))

	# 3. 剖面岩土立面内嵌的自然鹅卵石/岩块（严格位于下层剖面立面，零干扰操作区）
	var rock_m: ArrayMesh = _unit_rock(stage)
	var rock_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", rock_col, "stone")
	var rock_dk: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", rock_col.darkened(0.18), "stone")
	var rock_specs: Array = [
		[-0.31, -0.18, 0.48, 12.5, 6.8, 7.5, 0.35, false],
		[-0.08, -0.26, 0.51, 9.5, 5.4, 6.4, -0.60, true],
		[0.24, -0.20, 0.49, 13.5, 7.2, 7.8, 0.72, false],
		[0.37, -0.10, 0.45, 7.2, 4.8, 5.6, -0.40, true]
	]
	for rs_raw in rock_specs:
		var rs: Array = rs_raw
		var rx_f: float = float(rs[0]) * w
		var ry_f: float = float(rs[1]) * h
		var rz_f: float = float(rs[2]) * d
		var rmat_i: StandardMaterial3D = rock_dk if bool(rs[7]) else rock_mat
		_add_mi(deck_grp, rock_m, rmat_i, Vector3(rx_f, ry_f, rz_f), Vector3(float(rs[3]), float(rs[4]), float(rs[5])), Vector3(0.0, float(rs[6]), 0.0))

	# 4. 贴地草丛咬合与非对称花叶点缀（底角草芽把剖面土基真正“种”进背景草坡；顶缘花叶避让道具）
	var tuft_m: ArrayMesh = _unit_tuft(stage)
	var tuft_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "moss", cap_col.darkened(0.08), "moss")
	var tuft_lt: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "moss", cap_col.lightened(0.10), "moss")
	_add_mi(deck_grp, tuft_m, tuft_mat, Vector3(-w * 0.43, -h * 0.52, d * 0.42), Vector3(13.0, 12.0, 10.0), Vector3(0.0, 0.25, 0.0))
	_add_mi(deck_grp, tuft_m, tuft_lt, Vector3(w * 0.42, -h * 0.52, d * 0.40), Vector3(12.0, 11.0, 10.0), Vector3(0.0, -0.35, 0.0))

	# 仅在道具未占据的外前角放置克制的单簇花叶小景，绝不机械左右镜像
	var leaf_m: ArrayMesh = _unit_leaf_pad(stage)
	var peb_m: ArrayMesh = _unit_pebble(stage)
	var bud_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", acc_col, "ceramic")
	var gold_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", trim_col, "gold")

	var right_fl_x: float = w * 0.44
	if _edge_prop_clear(info, cx + right_fl_x, 22.0):
		_add_mi(deck_grp, leaf_m, tuft_lt, Vector3(right_fl_x + 4.0, h * 0.38, d * 0.36), Vector3(11.5, 9.0, 10.0), Vector3(0.0, -0.7, 0.0))
		_add_mi(deck_grp, peb_m, bud_mat, Vector3(right_fl_x, h * 0.46, d * 0.36), Vector3(4.6, 3.6, 4.6))
		_add_mi(deck_grp, peb_m, gold_mat, Vector3(right_fl_x, h * 0.51, d * 0.37), Vector3(2.4, 1.8, 2.4))
		if variant == "flower_meadow":
			_add_mi(deck_grp, peb_m, bud_mat, Vector3(right_fl_x - 10.0, h * 0.44, d * 0.41), Vector3(3.6, 3.0, 3.6))

	var left_fl_x: float = -w * 0.44
	if _edge_prop_clear(info, cx + left_fl_x, 22.0):
		_add_mi(deck_grp, leaf_m, tuft_mat, Vector3(left_fl_x - 2.0, h * 0.38, d * 0.34), Vector3(10.5, 8.5, 9.5), Vector3(0.0, 1.8, 0.0))
		if variant in ["flower_meadow", "autumn_meadow"]:
			_add_mi(deck_grp, peb_m, bud_mat, Vector3(left_fl_x + 2.0, h * 0.45, d * 0.38), Vector3(4.0, 3.2, 4.0))


func _build_storybook_base(stage, root: Node3D, deck_grp: Node3D, mat_cache: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 室内生态：带真实书脊装订、厚叠拱形书页、黄铜护角与车削小脚的精装立体书（书桌为低矮手账本）
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])
	var tilt_x: float = float(layout["tilt_x"])
	var foot_h: float = float(layout["foot_h"])
	var is_desk: bool = bool(theme["is_desk"])

	var cover_col: Color = theme["base_color"]
	var top_col: Color = theme["top_color"]
	var edge_col: Color = theme["cap_color"]
	var brass_col: Color = theme["trim_color"]
	var rib_col: Color = theme["accent_color"]

	var cover_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", cover_col, "cloth")
	var page_top_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", top_col, "paper")
	var page_edge_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "page_edge", edge_col, "paper")
	var brass_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", brass_col, "gold")
	var rib_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", rib_col, "cloth")

	# 1. 带中央圆脊装订节的厚精装硬壳封面
	var cover_h: float = maxf(9.0, h * 0.38)
	var cover_m: ArrayMesh = _get_book_cover_mesh(stage, w + 16.0, cover_h, d + 12.0)
	_add_mi(deck_grp, cover_m, cover_mat, Vector3(0.0, -h * 0.30, 0.0))

	# 2. 中央书脊双道压痕装订脊筋（正交正面一眼认出真装订书脊）
	var rod_m: ArrayMesh = _unit_rod(stage)
	var spine_cord_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", cover_col.darkened(0.20), "cloth")
	var cord_xs: Array[float] = [-16.0, 16.0]
	for csx in cord_xs:
		_add_mi(deck_grp, rod_m, spine_cord_mat, Vector3(csx, -h * 0.34, d * 0.5 + 6.8), Vector3(2.4, cover_h * 0.92, 2.4))

	# 3. 立体厚叠双拱书页（页顶暖棉纸 + 前后侧叠纸纹理双网格分离，清晰展现厚厚一摞书页！）
	var pages_h: float = maxf(13.0, h * 0.64)
	var pages_w: float = w - 6.0
	var pages_d: float = d - 6.0
	var pages_y: float = h * 0.06
	var pages_top_m: ArrayMesh = _get_book_pages_mesh(stage, pages_w, pages_h, pages_d, "top")
	var pages_edge_m: ArrayMesh = _get_book_pages_mesh(stage, pages_w, pages_h, pages_d, "edges")
	_add_mi(deck_grp, pages_edge_m, page_edge_mat, Vector3(0.0, pages_y, 0.0))
	_add_mi(deck_grp, pages_top_m, page_top_mat, Vector3(0.0, pages_y, 0.0))

	# 4. 左右前书角三维古铜包角护片（全正向缩放 + 旋转，杜绝负缩放翻转法线）
	var clasp_m: ArrayMesh = _unit_corner_clasp(stage)
	var corner_x: float = (w + 16.0) * 0.5 - 1.5
	var corner_z: float = (d + 12.0) * 0.5 + 0.5
	var corner_y: float = -h * 0.28
	_add_mi(deck_grp, clasp_m, brass_mat, Vector3(-corner_x, corner_y, corner_z), Vector3(22.0, cover_h * 1.12, 18.0))
	_add_mi(deck_grp, clasp_m, brass_mat, Vector3(corner_x, corner_y, corner_z), Vector3(18.0, cover_h * 1.12, 22.0), Vector3(0.0, PI * 0.5, 0.0))

	# 5. 从书脊沟优雅垂出的立体燕尾丝带书签（严格锁在安全底缘内，绝不压到底部目标字）
	var rib_m: ArrayMesh = _unit_ribbon(stage)
	var max_rib_len: float = maxf(10.0, HARD_BOT_Y - float(layout["deck_bot_y"]) + foot_h + 10.0)
	var rib_len: float = clampf(foot_h + (10.0 if is_desk else 13.0), 11.0, minf(21.0, max_rib_len))
	_add_mi(deck_grp, rib_m, rib_mat, Vector3(2.0, -h * 0.06, d * 0.5 + 5.8), Vector3(16.0, rib_len, 10.0), Vector3(-tilt_x * 0.65, 0.0, 0.08))

	# 6. 卧室/小屋/教室等室内立体书配车削圆木小脚与黄铜脚箍（书桌手账本保持贴桌低矮）
	_build_base_feet(stage, root, mat_cache, layout, theme, true)


func _build_crystal_base(stage, deck_grp: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 月亮山谷（land07）：多切面晶石月湖阶地 + 外肩低矮自然紫晶簇，守护晶体与月光层次
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])
	var cx: float = float(layout["deck_cx"])

	var base_col: Color = theme["base_color"]
	var top_col: Color = theme["top_color"]
	var cap_col: Color = theme["cap_color"]
	var acc_col: Color = theme["accent_color"]
	var trim_col: Color = theme["trim_color"]

	# 1. 下层切面深紫晶岩基座
	var hull_m: ArrayMesh = _get_organic_hull_mesh(stage, w + 8.0, h * 0.78, d + 6.0, "crystal_hull")
	var hull_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", base_col, "crystal", 0.08)
	_add_mi(deck_grp, hull_m, hull_mat, Vector3(0.0, -h * 0.14, 0.0))

	# 2. 上层切面月光石平展承载阶地（温和珍珠月蓝，绝不刺眼惨白）
	var top_m: ArrayMesh = _get_organic_hull_mesh(stage, w - 10.0, h * 0.44, d - 10.0, "crystal_hull")
	var top_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", top_col, "stone", 0.06)
	_add_mi(deck_grp, top_m, top_mat, Vector3(0.0, h * 0.28, 0.0))

	# 3. 外肩低矮非对称六棱紫晶/冰蓝晶簇（控制高度在边缘以下，绝不遮挡道具或入操作区）
	var cry_m: ArrayMesh = _unit_crystal(stage)
	var cry_p: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", cap_col, "crystal", 0.16)
	var cry_b: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", acc_col, "crystal", 0.18)
	var gold_m: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", trim_col, "gold")

	# 左外肩三晶簇（向外微斜）
	var lx_c: float = -w * 0.46
	if _edge_prop_clear(info, cx + lx_c, 18.0):
		_add_mi(deck_grp, cry_m, cry_p, Vector3(lx_c, -h * 0.06, d * 0.34), Vector3(7.5, 22.0, 7.5), Vector3(0.12, 0.3, 0.32))
		_add_mi(deck_grp, cry_m, cry_b, Vector3(lx_c + 9.0, -h * 0.10, d * 0.40), Vector3(5.6, 15.5, 5.6), Vector3(0.18, 1.1, 0.14))
		_add_mi(deck_grp, cry_m, cry_p, Vector3(lx_c - 6.0, -h * 0.16, d * 0.38), Vector3(5.2, 13.0, 5.2), Vector3(0.10, -0.5, 0.48))

	# 右外肩双晶簇（非对称收尾）
	var rx_c: float = w * 0.46
	if _edge_prop_clear(info, cx + rx_c, 18.0):
		_add_mi(deck_grp, cry_m, cry_b, Vector3(rx_c, -h * 0.08, d * 0.32), Vector3(7.0, 19.5, 7.0), Vector3(0.14, -0.4, -0.34))
		_add_mi(deck_grp, cry_m, cry_p, Vector3(rx_c - 8.5, -h * 0.14, d * 0.40), Vector3(5.2, 13.5, 5.2), Vector3(0.16, 0.7, -0.15))

	# 正面切面底角两颗低调星金矿石粒
	var rock_m: ArrayMesh = _unit_rock(stage)
	_add_mi(deck_grp, rock_m, gold_m, Vector3(-w * 0.24, -h * 0.14, d * 0.49), Vector3(5.5, 3.8, 4.5))
	_add_mi(deck_grp, rock_m, cry_b, Vector3(w * 0.20, -h * 0.16, d * 0.50), Vector3(6.8, 4.4, 5.0))


func _build_snow_base(stage, root: Node3D, deck_grp: Node3D, mat_cache: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 冬雪小镇（land14，如 a14-g130）：暖木石砖小屋基座 + 蓬松起伏厚雪檐（柔冰蓝暗部，绝不惨白过曝）
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])

	var wood_col: Color = theme["base_color"]
	var stone_col: Color = theme["rock_color"]
	var snow_col: Color = theme["cap_color"]
	var brass_col: Color = theme["trim_color"]

	# 1. 下层暖石与原木童话小屋基台（略收进，确保上层厚雪檐在全幅前缘自然垂落包覆不穿帮）
	var plinth_h: float = maxf(14.0, h * 0.72)
	var plinth_m: ArrayMesh = _get_terrace_dais_mesh(stage, w, plinth_h, d - 4.0, "courtyard")
	var plinth_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood", wood_col, "wood")
	_add_mi(deck_grp, plinth_m, plinth_mat, Vector3(0.0, -h * 0.16, 0.0))

	# 2. 上层厚实蓬松波浪积雪覆檐（冰蓝阴影起伏，顶面平展稳托房屋/冰池）
	var snow_h: float = maxf(12.0, h * 0.52)
	var snow_m: ArrayMesh = _get_overhang_cap_mesh(stage, w + 12.0, snow_h, d + 10.0, "snow_cap")
	var snow_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "paper", snow_col, "snow")
	_add_mi(deck_grp, snow_m, snow_mat, Vector3(0.0, h * 0.25, 0.0))

	# 3. 暖木基台前脸左右嵌两块雕塑暖石角块与古铜角钉（厚重耐看，零细碎排点）
	var rock_m: ArrayMesh = _unit_rock(stage)
	var stone_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", stone_col, "stone")
	var brass_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", brass_col, "gold")
	var corner_xs: Array[float] = [-w * 0.38, w * 0.38]
	for csx in corner_xs:
		_add_mi(deck_grp, rock_m, stone_mat, Vector3(csx, -h * 0.24, d * 0.49), Vector3(14.0, 6.8, 6.5), Vector3(0.0, 0.3 if csx < 0.0 else -0.3, 0.0))
	var peb_m: ArrayMesh = _unit_pebble(stage)
	var sides: Array[float] = [-1.0, 1.0]
	for sd in sides:
		_add_mi(deck_grp, peb_m, brass_mat, Vector3(sd * (w * 0.44), -h * 0.22, d * 0.41), Vector3(4.2, 4.2, 3.0))

	# 4. 暖木石墩底脚 + 外脚边一两团极轻柔的贴地积雪团，稳稳坐进冬雪石板路
	_build_base_feet(stage, root, mat_cache, layout, theme, false)
	var foot_h: float = float(layout["foot_h"])
	if foot_h > 2.0:
		var foot_xs: Array[float] = _compute_foot_xs(float(layout["deck_cx"]), w)
		if foot_xs.size() >= 2:
			var bot_y: float = float(layout["deck_bot_y"])
			var snow_puff_z: float = float(layout["deck_z"]) + d * 0.16 + 6.0
			_add_mi(root, rock_m, snow_mat, _p3(foot_xs[0] - 14.0, bot_y - 2.0, snow_puff_z), Vector3(13.0, 5.5, 8.0), Vector3(0.0, 0.2, 0.0))
			_add_mi(root, rock_m, snow_mat, _p3(foot_xs[foot_xs.size() - 1] + 15.0, bot_y - 2.0, snow_puff_z), Vector3(11.5, 5.0, 7.5), Vector3(0.0, -0.3, 0.0))


func _build_terrace_base(stage, root: Node3D, deck_grp: Node3D, mat_cache: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	# 庭院 / 故事城堡（如 a27-g267）/ 节日灯会 / 中华小院 / 星光舞台 / 小镇广场：
	# 前弧微拱雕花阶梯台（真实凹凸阴影线脚 + 古铜包角，彻底告别白塑胶直板与平行条纹）
	var w: float = float(layout["deck_w"])
	var h: float = float(layout["deck_h"])
	var d: float = float(layout["deck_depth"])
	var family: String = str(theme["family"])
	var variant: String = str(theme["variant"])
	var is_stage: bool = family == "night_stage"
	var is_luminous: bool = bool(theme["is_luminous"])

	var base_col: Color = theme["base_color"]
	var top_col: Color = theme["top_color"]
	var rim_col: Color = theme["rim_color"]
	var brass_col: Color = theme["trim_color"]

	# 1. 下层前拱雕花主座体（城堡/广场为暖石雕木，星光舞台为深靛丝绒帷幔台）
	var dais_style: String = "night_stage" if is_stage else "courtyard"
	var body_tex: String = "paper" if is_stage else ("wood" if variant in ["town_plaza", "oriental_court", "festival_dais"] else "stone")
	var body_st: String = "cloth" if is_stage else ("wood" if variant in ["town_plaza", "oriental_court", "festival_dais"] else "stone")
	var dais_m: ArrayMesh = _get_terrace_dais_mesh(stage, w + 8.0, h, d + 6.0, dais_style)
	var dais_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, body_tex, base_col, body_st)
	_add_mi(deck_grp, dais_m, dais_mat, Vector3.ZERO)

	# 2. 顶层微嵌温润砂岩/木饰承托台面（内收于前拱雕花石沿之内，呈现一体雕琢而非直板堆叠）
	var top_h: float = maxf(8.0, h * 0.34)
	var top_cr: float = clampf(minf(w, d) * 0.24, 15.0, 26.0)
	var top_m: ArrayMesh = _get_slab_mesh(stage, w - 12.0, top_h, d - 12.0, top_cr, 2.8)
	var top_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "wood" if is_stage else "stone", top_col, "wood" if is_stage else "stone")
	_add_mi(deck_grp, top_m, top_mat, Vector3(0.0, h * 0.34, -1.0))

	# 3. 精致双角建筑护角扣与中央微雕徽饰（全正向缩放紧贴圆角前缘，突出高端手办展台质感）
	var clasp_m: ArrayMesh = _unit_corner_clasp(stage)
	var trim_st: String = "glow_trim" if is_luminous else "gold"
	var brass_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", brass_col, trim_st)
	var dais_cr: float = clampf(minf((w + 8.0) * 0.5, (d + 6.0) * 0.5) * 0.36, 16.0, 28.0)
	var corner_x: float = (w + 8.0) * 0.5 - dais_cr * 0.52
	var corner_z: float = (d + 6.0) * 0.5 - dais_cr * 0.06
	_add_mi(deck_grp, clasp_m, brass_mat, Vector3(-corner_x, -h * 0.06, corner_z), Vector3(18.0, h * 0.58, 15.0))
	_add_mi(deck_grp, clasp_m, brass_mat, Vector3(corner_x, -h * 0.06, corner_z), Vector3(15.0, h * 0.58, 18.0), Vector3(0.0, PI * 0.5, 0.0))

	# 中央前弧镶嵌一枚低调古铜/青瓷微雕盾扣（聚焦中心，零重复细碎感）
	var peb_m: ArrayMesh = _unit_pebble(stage)
	var emblem_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", rim_col, "gold" if is_stage else "ceramic")
	var bow_z: float = clampf((d + 6.0) * 0.10, 6.0, 11.0)
	_add_mi(deck_grp, peb_m, brass_mat, Vector3(0.0, -h * 0.08, (d + 6.0) * 0.5 + bow_z - 1.5), Vector3(9.5, 6.5, 4.2))
	_add_mi(deck_grp, peb_m, emblem_mat, Vector3(0.0, -h * 0.08, (d + 6.0) * 0.5 + bow_z + 0.6), Vector3(5.6, 4.0, 3.2))

	_build_base_feet(stage, root, mat_cache, layout, theme, is_stage or variant == "castle_plaza" or variant == "festival_dais")


func _build_base_feet(stage, root: Node3D, mat_cache: Dictionary, layout: Dictionary, theme: Dictionary, with_brass_collar: bool = false) -> void:
	var foot_h: float = float(layout["foot_h"])
	if foot_h <= 2.0:
		return
	var cx: float = float(layout["deck_cx"])
	var w: float = float(layout["deck_w"])
	var cy: float = float(layout["deck_cy"])
	var dz: float = float(layout["deck_z"])
	var half_y_proj: float = float(layout["half_y_proj"])
	var d: float = float(layout["deck_depth"])
	var foot_xs: Array[float] = _compute_foot_xs(cx, w)

	var foot_mesh: ArrayMesh = _unit_foot_bun(stage)
	var is_stone_foot: bool = str(theme["family"]) == "courtyard" and str(theme["variant"]) == "castle_plaza"
	var foot_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone" if is_stone_foot else "wood", theme["foot_color"], "stone" if is_stone_foot else "wood")
	var collar_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", theme["trim_color"], "gold")
	var rod_mesh: ArrayMesh = _unit_rod(stage)

	var foot_y: float = cy + half_y_proj + foot_h * 0.34
	var foot_z: float = dz + d * 0.14
	for fx in foot_xs:
		_add_mi(root, foot_mesh, foot_mat, _p3(fx, foot_y, foot_z), Vector3(17.5, foot_h + 5.0, 17.5))
		if with_brass_collar:
			_add_mi(root, rod_mesh, collar_mat, _p3(fx, foot_y - foot_h * 0.38, foot_z), Vector3(14.2, 3.4, 14.2))


# ==============================================================================
# 10. 局部高度落差短支撑 + 双层台面道具接触软影 + 克制的暗场微暖漫射光
# ==============================================================================

func _build_local_supports_and_deck_fx(stage, root: Node3D, mat_cache: Dictionary, info: Dictionary, layout: Dictionary, theme: Dictionary) -> void:
	var base_mode: String = str(layout["base_mode"])
	if base_mode == "grounded_legs" or base_mode == "shadow_only":
		return
	var deck_l: float = float(layout["deck_l"])
	var deck_r: float = float(layout["deck_r"])
	var deck_cx: float = float(layout["deck_cx"])
	var deck_w: float = float(layout["deck_w"])
	var deck_cy: float = float(layout["deck_cy"])
	var deck_z: float = float(layout["deck_z"])
	var half_y_proj: float = float(layout["half_y_proj"])
	var top_surface_cy: float = float(layout["top_surface_cy"])
	var fx_z: float = float(layout["deck_fx_z"])
	var pad_mode: bool = bool(layout["pad_mode"])
	var family: String = str(theme["family"])
	var surface_y: float = top_surface_cy

	# A. 局部支撑：为底部离主台面有悬空落差的孤立组件生长与生态一致的圆润木/石短支柱
	var raised: Array = info["raised_supports"]
	if not raised.is_empty() and not pad_mode:
		var rod_m: ArrayMesh = _unit_rod(stage)
		var peb_m: ArrayMesh = _unit_pebble(stage)
		var post_col_ref: Color = (theme["foot_color"] as Color) if family != "meadow" else (theme["base_color"] as Color)
		var post_tex: String = "stone" if family in ["crystal", "courtyard"] else "wood"
		var post_st: String = "stone" if family in ["crystal", "courtyard"] else "wood"
		var post_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, post_tex, post_col_ref.lightened(0.06), post_st)
		var collar_mat: StandardMaterial3D = _get_opaque_mat(stage, mat_cache, "stone", theme["trim_color"], "gold")
		var built_posts: int = 0
		for rc_raw in raised:
			if built_posts >= 4:
				break
			var rc: Dictionary = rc_raw
			var rcx: float = float(rc["cx"])
			var rw: float = float(rc["w"])
			var rbot: float = float(rc["max_y"])
			if rcx < deck_l + 16.0 or rcx > deck_r - 16.0:
				continue
			var gap: float = surface_y - rbot
			if gap < 14.0 or gap > 130.0:
				continue
			var post_xs: Array[float] = [rcx]
			if rw >= 115.0:
				var off_x: float = minf(rw * 0.30, 52.0)
				post_xs = [rcx - off_x, rcx + off_x]
			var post_h: float = gap + 8.0
			var post_y: float = rbot + gap * 0.5 + 2.0
			var post_z: float = deck_z + 4.0
			for px in post_xs:
				if px < deck_l + 16.0 or px > deck_r - 16.0:
					continue
				_add_mi(root, rod_m, post_mat, _p3(px, post_y, post_z), Vector3(6.6, post_h, 6.6))
				_add_mi(root, peb_m, collar_mat, _p3(px, surface_y + 2.0, post_z + 1.0), Vector3(10.5, 4.0, 8.6))
				built_posts += 1

	# B. 双层台面道具接触软影（On-Deck Contact Shadows）：外层方向扩散影 + 内层紧贴脚底暗影，强化前后座落联系
	var quad: QuadMesh = _ensure_unit_quad(stage)
	if stage.shadow_tex != null:
		var base_sh_col: Color = theme["shadow_color"]
		var deck_sh_col: Color = base_sh_col.lerp(Color("#3a2214"), 0.42)
		var spread_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, deck_sh_col, 0.24, -1)
		var core_mat: StandardMaterial3D = _get_shadow_mat(stage, mat_cache, deck_sh_col.darkened(0.24), 0.36, -1)
		var grounded: Array = info["grounded_props"]
		var sh_count: int = 0
		for gp_raw in grounded:
			if sh_count >= 8:
				break
			var gp: Dictionary = gp_raw
			var gcx: float = float(gp["cx"])
			var gw: float = float(gp["w"])
			var gbot: float = float(gp["max_y"])
			if gcx < deck_l or gcx > deck_r:
				continue
			var rx: float = clampf(gw * 0.58, 22.0, maxf(22.0, deck_w * 0.46))
			var ry: float = clampf(rx * 0.18, 7.5, 16.5)
			var sy: float = clampf(gbot + 2.0, deck_cy - half_y_proj, deck_cy + half_y_proj * 0.42)
			_add_mi(root, quad, spread_mat, _p3(gcx + 5.0, sy + 2.5, fx_z - 0.6), Vector3(rx * 2.25, ry * 2.20, 1.0))
			_add_mi(root, quad, core_mat, _p3(gcx + 1.5, sy + 0.5, fx_z), Vector3(rx * 1.72, ry * 1.25, 1.0))
			sh_count += 1

	# C. 暗场 / 灯会 / 夕阳极克制的台面暖光漫射（仅完整雕塑展台使用，避免低垫边缘发虚泛白）
	if base_mode == "full" and bool(theme["is_luminous"]) and not bool(theme["is_snow"]):
		var glow_a: float = 0.12 if bool(theme["is_night"]) else 0.08
		var glow_mat: StandardMaterial3D = _get_fx_quad_mat(stage, mat_cache, "warm_glow", theme["glow_color"], glow_a, true, -1)
		var gw_glow: float = minf(deck_w * 0.90, 740.0)
		var gh_glow: float = clampf(float(layout["deck_depth"]) * 0.78, 48.0, 82.0)
		_add_mi(root, quad, glow_mat, _p3(deck_cx, top_surface_cy, fx_z - 0.8), Vector3(gw_glow, gh_glow, 1.0))
