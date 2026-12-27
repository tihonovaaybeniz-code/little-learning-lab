extends "res://common/surface.gd"

const Rails = preload("res://paint/rails.gd")
const Sheet = preload("res://paint/sheet.gd")
const Pigment = preload("res://paint/pigment.gd")

# 课程模式按需拆分的热区，几何完全对齐 Rails 的自由模式双键规范，不侵占画纸或顶栏。
const RELAY_MIX := Rect2(28,597,75,78)
const RELAY_COLOR := Rect2(107,597,75,78)
const RELAY_COLOR_HIT := Rect2(107,595,77,82)
const RELAY_STAMP := Rect2(1094,390,76,76)
const RELAY_COMPANION := Rect2(1178,390,76,76)
const RELAY_COMPANION_HIT := Rect2(1178,388,78,80)
const RELAY_ALBUM := Rect2(1094,481,76,76)
const RELAY_STORY := Rect2(1178,481,76,76)
const RELAY_STORY_HIT := Rect2(1178,479,78,80)

var studio
var previous := []
var cue := Rect2()
var cue_left := 0.0

func bind(owner_game) -> void:
	studio = owner_game
	accent = owner_game.accent
	refresh()

func point_out(area: Rect2 = Rect2()) -> void:
	if area==Rect2() and cue==area:return
	cue = area
	cue_left = 3.8 if area!=Rect2() else 0.0
	queue_redraw()

func refresh(dt: float = 0.0) -> void:
	if cue_left>0.0:
		cue_left -= dt
		if cue_left<=0.0:point_out()
	# 手指沿画纸移动时，两边的色豆和工具不变。缓存绘制命令，只在反馈状态切换时重绘。
	var s = studio.session
	var current := [
		s.free,s.selected,s.tool,s.stamp,s.erasing,s.past.is_empty(),s.future.is_empty(),
		s.is_open(),s.can_turn(),studio.pressed,studio.stage_time>=0.0,
		studio.paper.copper.demo>=0.0,studio.collage!=null,
		studio.collage.level if studio.collage!=null else -1,
		studio.collage.relay_index if studio.collage!=null else -1,
		studio.collage.relay_total if studio.collage!=null else 0,
		studio.has_island_color(),studio.island_color_active(),
		studio.island_color_hex(),studio.island_tool_kind(),
		studio.relay_paste_ready(),studio.island_story_ready(),
		studio.story_open()
	]
	if current!=previous:
		previous = current
		queue_redraw()

func _draw() -> void:
	if studio==null:return
	if studio.collage!=null:
		plate(Rails.CANVAS.grow(14),Rails.WOOD,19,8,Color("#ffe09d"),4)
		plate(Rails.CANVAS.grow(5),Color("#945137"),6,0,Color("#c97740"),2)
		studio.collage.draw_controls(self)
	elif studio.session.free or (not studio.has_island_color() and not studio.relay_paste_ready() and not studio.island_story_ready()):
		Rails.draw_all(self,studio.session,studio.pressed,studio.paper.copper.demo>=0.0)
	else:
		_draw_island_rails()
	if cue_left>0.0:
		# 只在按钮原位做静态标记，不遮画纸，也不依赖声音、动效或识字能力。
		plate(cue.grow(1.0),Color.TRANSPARENT,minf(34.0,cue.size.x*0.31),0,Rails.VIOLET,5)
		star(cue.position+Vector2(13,13),12,Color("#ffc535"))
	if studio.stage_time>=0.0:
		var r: Rect2 = Rails.AREAS.action
		pill(r,"领星星",Rails.ROSE,32)

func _draw_island_rails() -> void:
	# 课程模式有本岛接力入口时直接按拆分槽绘制，避免底层整宽按钮在 8px 间距透边。
	var s = studio.session
	var pointer: String = studio.pressed
	var reveal: bool = studio.paper.copper.demo>=0.0
	var show_color: bool = studio.has_island_color()
	var show_paste: bool = studio.relay_paste_ready()
	var show_story: bool = studio.island_story_ready()

	plate(Rails.CANVAS.grow(14),Rails.WOOD,19,8,Color("#ffe09d"),4)
	plate(Rails.CANVAS.grow(5),Color("#945137"),6,0,Color("#c97740"),2)
	for p in [Vector2(246,119),Vector2(1034,119),Vector2(246,681),Vector2(1034,681)]:
		Pigment.dot(self,p,5.0,Sheet.GOLD)
	plate(Rect2(21,110,168,576),Rails.MILK,38,7,Color.WHITE,4)
	for i in Pigment.PALETTE.size():
		var center := Rails.swatch(i)
		var color: Color = Pigment.PALETTE[i]
		var picked: bool = color.is_equal_approx(s.selected) and not s.erasing
		var radius := 32.0 if picked else 27.0
		if pointer=="tone/"+str(i):radius -= 2
		draw_circle(center,36.0 if picked else 32.0,Rails.TEAL if picked else Color("#e6c998"),true,-1,true)
		draw_circle(center,33.0 if picked else 30.0,Color.WHITE if picked else Color("#fff4cc"),true,-1,true)
		Pigment.dot(self,center,radius-2,color)
		if picked:Rails.check(self,center,Sheet.INK if color.get_luminance()>0.6 else Color.WHITE)

	for key in Rails.AREAS:
		if key=="mix" and show_color:
			_draw_mix_split(pointer)
			continue
		if key=="stamp" and show_paste:
			_draw_stamp_split(s,pointer)
			continue
		if key=="album" and show_story:
			_draw_album_split(pointer)
			continue
		var r: Rect2 = Rails.AREAS[key]
		var pushed: bool = pointer==key
		if pushed:r.position.y += 4
		var center := r.get_center()
		var enabled: bool = not (key=="undo" and s.past.is_empty() or key=="redo" and s.future.is_empty())
		var choose: bool = key=="erase" and s.erasing or key=="stamp" and s.tool=="stamp" and not s.erasing or key=="brush" and s.tool!="stamp" and not s.erasing
		var finish: bool = key=="action" and s.is_open()
		var turn: bool = key=="action" and s.can_turn()
		var fill := Rails.MILK if enabled else Color("#eee2d1")
		if choose:fill = Color("#b7f1de")
		if key=="action":fill = Rails.ROSE if finish else Rails.VIOLET if turn else Rails.TEAL
		if key=="mix":fill = Color("#ffdf87")
		plate(r,fill,31.0 if key!="action" else 40.0,3.0 if pushed else 7.0,Rails.TEAL if choose else Color.WHITE,4.0)
		var icon := center-Vector2(40,0)
		var name := ""
		match key:
			"undo","redo":
				Rails.arrow(self,center,key=="redo",Rails.TEAL if enabled else Color("#baa897"))
			"mix":
				for i in 3:
					Pigment.dot(self,icon+Vector2.from_angle(i*TAU/3.0-PI*0.5)*12.0,13,[Sheet.RED,Sheet.BLUE,Sheet.GOLD][i])
				Pigment._shine(self,icon,7,Color.WHITE)
				name = "调色"
			"brush":
				Rails.pen(self,icon,s.selected)
				name = "画笔"
			"erase":
				Rails.rubber(self,icon)
				name = "橡皮"
			"stamp":
				Pigment.sticker(self,icon,s.stamp,24.0,s.selected if s.tool=="stamp" else Sheet.ROSE)
				name = "印章"
			"album":
				Rails.album(self,icon)
				name = "画册"
			"action":
				if finish:
					star(icon,25,Sheet.GOLD)
					Pigment._shine(self,icon+Vector2(-6,-5),7.0,Color.WHITE)
					name = "完成"
				elif turn:
					Pigment.stroke(self,PackedVector2Array([icon+Vector2(-20,0),icon+Vector2(12,0)]),Color.WHITE,8)
					Pigment.stroke(self,PackedVector2Array([icon+Vector2(0,-14),icon+Vector2(15,0),icon+Vector2(0,14)]),Color.WHITE,8)
					name = "下一步"
				elif reveal:
					draw_circle(icon,22,Color.WHITE)
					draw_rect(Rect2(icon-Vector2(9,9),Vector2(18,18)),Rails.TEAL)
					name = "停下"
				else:
					draw_circle(icon,22,Color.WHITE,true,-1,true)
					draw_colored_polygon(PackedVector2Array([icon+Vector2(-7,-12),icon+Vector2(13,0),icon+Vector2(-7,12)]),Rails.TEAL)
					name = "示范"
		if not name.is_empty():
			label(name,center+Vector2(26,0),32,Color.WHITE if key=="action" else Sheet.INK,80)

func _draw_mix_split(pointer: String) -> void:
	# 左半保留「调色」，右半显示本岛专属纪念色豆与星徽，不识字也能一眼认出并点按切换/取消。
	var r_mix := RELAY_MIX
	if pointer=="mix":r_mix.position.y += 4
	plate(r_mix,Color("#ffdf87"),23,3 if pointer=="mix" else 6,Color.WHITE,3)
	var loc := r_mix.get_center()-Vector2(0,13)
	for j in 3:
		Pigment.dot(self,loc+Vector2.from_angle(j*TAU/3.0-PI*0.5)*10.0,10,[Sheet.RED,Sheet.BLUE,Sheet.GOLD][j])
	label("调色",r_mix.get_center()+Vector2(0,20),23,Sheet.INK,65)

	var r_col := RELAY_COLOR
	var active: bool = studio.island_color_active()
	if pointer=="island_color":r_col.position.y += 4
	plate(r_col,Sheet.MINT if active else Color("#fff4cc"),23,3 if pointer=="island_color" else 6,Rails.TEAL if active else Color.WHITE,3)
	var c_loc := r_col.get_center()-Vector2(0,13)
	var mem_color: Color = studio.island_color_value()
	draw_circle(c_loc,19.0,Color.WHITE,true,-1,true)
	Pigment.dot(self,c_loc,16.0,mem_color)
	if active:
		Rails.check(self,c_loc,Sheet.INK if mem_color.get_luminance()>0.6 else Color.WHITE)
	star(c_loc+Vector2(15,-14),9.0,Sheet.GOLD)
	label("本岛色",r_col.get_center()+Vector2(0,20),20,Sheet.INK,68)

func _draw_stamp_split(s, pointer: String) -> void:
	# 开放创作或添画阶段：左半保留「印章」，右半提供「作伴」一键拼贴本岛前作。
	var r_stamp := RELAY_STAMP
	var st_active: bool = pointer=="stamp"
	if st_active:r_stamp.position.y += 3.0
	var st_tint: Color = Sheet.MINT if s.tool=="stamp" and not s.erasing else Rails.MILK
	plate(r_stamp,st_tint,23,3 if st_active else 6,Rails.TEAL if s.tool=="stamp" and not s.erasing else Color.WHITE,3)
	Pigment.sticker(self,r_stamp.get_center()-Vector2(0,11),s.stamp,18.5,s.selected if s.tool=="stamp" else Sheet.ROSE)
	label("印章",r_stamp.get_center()+Vector2(0,22),22,Sheet.INK,66)

	var r_rel := RELAY_COMPANION
	var rel_active: bool = pointer=="relay_paste"
	if rel_active:r_rel.position.y += 3.0
	plate(r_rel,Color("#ffe29a"),23,3 if rel_active else 6,Color.WHITE,3)
	var p := r_rel.get_center()-Vector2(0,11)
	# 双小画卡叠加 + 金星图标，直觉传达「请上一幅小画来作伴」。
	plate(Rect2(p-Vector2(21,15),Vector2(26,22)),Sheet.PEARL,5,0,Rails.TEAL,2)
	plate(Rect2(p-Vector2(6,7),Vector2(27,23)),Color.WHITE,5,0,Rails.ROSE,2)
	star(p+Vector2(8,4),8.5,Sheet.GOLD)
	label("作伴",r_rel.get_center()+Vector2(0,22),22,Sheet.INK,66)

func _draw_album_split(pointer: String) -> void:
	# 本岛多课完成后：左半保留「画册」，右半提供「连映」整岛动画回放。
	var r_alb := RELAY_ALBUM
	var alb_active: bool = pointer=="album"
	if alb_active:r_alb.position.y += 3.0
	plate(r_alb,Rails.MILK,23,3 if alb_active else 6,Color.WHITE,3)
	var ap := r_alb.get_center()-Vector2(0,11)
	plate(Rect2(ap-Vector2(16,15),Vector2(32,30)),Sheet.LILAC,7,2,Rails.VIOLET,2.5)
	star(ap+Vector2(3,0),8.5,Color.WHITE)
	label("画册",r_alb.get_center()+Vector2(0,22),22,Sheet.INK,66)

	var r_st := RELAY_STORY
	var st_active: bool = pointer=="island_story"
	if st_active:r_st.position.y += 3.0
	plate(r_st,Color("#dcd2ff"),23,3 if st_active else 6,Color.WHITE,3)
	var sp := r_st.get_center()-Vector2(0,12)
	draw_circle(sp,16.0,Color.WHITE,true,-1,true)
	draw_colored_polygon(PackedVector2Array([sp+Vector2(-5,-8),sp+Vector2(9,0),sp+Vector2(-5,8)]),Rails.VIOLET)
	for j in 3:
		draw_circle(sp+Vector2((j-1)*10.0,15.0),2.6,Sheet.GOLD if j==1 else Rails.TEAL,true,-1,true)
	label("连映",r_st.get_center()+Vector2(0,22),22,Sheet.INK,66)
