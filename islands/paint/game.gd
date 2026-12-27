extends "res://common/surface.gd"
## 主场景负责安全区、语音和发星星。画室只处理画纸、工具、本岛跨课接力与本地笔迹。

const Session = preload("res://paint/session.gd")
const Sheet = preload("res://paint/sheet.gd")
const Content = preload("res://paint/content.gd")
const Album = preload("res://paint/album.gd")
const Paper = preload("res://paint/paper.gd")
const Rails = preload("res://paint/rails.gd")
const Pigment = preload("res://paint/pigment.gd")
const Collage = preload("res://paint/collage.gd")
const ToolCanvas = preload("res://paint/tool_canvas.gd")
const PaintPopup = preload("res://paint/popup.gd")
const Director = preload("res://paint/puppet/director.gd")
const IslandMemory = preload("res://paint/island_memory.gd")
const MAX_LESSON_RELAYS := 3

var hub
var lesson: Dictionary
var session := Session.new()
var tools := ToolCanvas.new()
var album
var island_memory
var paper := Paper.new()
var panel := PaintPopup.new()
var story_overlay
var pressed := ""
var tool_down := Vector2.ZERO
var stage_time := -1.0
var party_limit := 0.0
var pending_write := -1.0
var last_archive := ""
var archive_revision := -1
var archived_picture: Dictionary = {}
var note_sent := false
var complete := false
var keep_draft := false
var abandoned := false
var quiet_time := 0.0
var fx_delay := 0.0
var next_told := false
var next_hint := -1.0
var creation_stage := -1
var creation_ready := false
var nudged := false
var active_idea := -1
var shown_tips := {}
var collage
var theatre
var theatre_store
# 本岛跨课记忆、接力拼贴与故事连映运行态（绝不写入 .ink 草稿或画册原件）。
var relay_color_on := false
var relay_prev_pen: Dictionary = {}
var style_touched := false
var relay_candidates: Array = []
var relay_cursor := 0
var _story_count := 0

func setup(host, data: Dictionary) -> void:
	hub = host
	lesson = data
	var pre_album: bool = album!=null
	var place:String = data.get("storage","user://paint")
	# 第一份旅行册继续原地读旧画册与剧场；新旅行册只在自己的目录创作。
	if place!="user://paint" and not place.is_empty():
		if album==null:album = Album.new(place.path_join("album"))
		if theatre_store==null:theatre_store = preload("res://paint/puppet/shelf.gd").new(place.path_join("puppets"))
	if album==null:album = Album.new()
	if island_memory==null:
		var mem_path := IslandMemory.resolve_path(data.get("storage",""),album.root,pre_album)
		island_memory = IslandMemory.new(mem_path)
	island_memory.load_safe()
	relay_color_on = false
	relay_prev_pen.clear()
	style_touched = false
	relay_candidates.clear()
	relay_cursor = 0
	_story_count = 0
	var prior: Dictionary = album.draft(lesson.id)
	session.start(lesson.id,prior)
	var old = prior.get("archived","")
	if old is String and not old.is_empty() and _on_shelf(old):_track(old)
	_sync_relay_state(true)
	if has_island_color() and session.own_color and not session.erasing:
		var pref: Dictionary = island_memory.color_preference(_lesson_theme())
		var target: Color = pref.get("color",Color.TRANSPARENT)
		if session.selected.is_equal_approx(target):
			relay_color_on = true
	add_child(tools)
	tools.bind(self)
	add_child(paper)
	paper.position = Rails.ORIGIN
	paper.bind(session,hub.motion)
	add_child(panel)
	panel.attach(self)
	if not prior.is_empty() and not session.marks.is_empty():hub.note("接着上次的画")
	_guide(true,true)

func _lesson_theme() -> String:
	var theme := String(lesson.get("theme",""))
	if IslandMemory.is_island_theme(theme):return theme
	return IslandMemory.theme_of(String(lesson.get("id","")))

func _sync_relay_state(force_scan: bool = false) -> void:
	if session.free or island_memory==null:
		relay_candidates.clear()
		_story_count = 0
		return
	var theme := _lesson_theme()
	if not IslandMemory.is_island_theme(theme):
		relay_candidates.clear()
		_story_count = 0
		return
	if force_scan:
		island_memory.invalidate_cache()
	relay_candidates = island_memory.relay_candidates(album,theme,String(lesson.id),force_scan)
	if relay_cursor>=relay_candidates.size():relay_cursor = 0
	var seen := {}
	for entry in relay_candidates:
		seen[entry.base] = true
	var cur_id := String(lesson.id)
	if session.is_open() and not session.marks.is_empty():
		seen[cur_id] = true
	else:
		for fname in album.list(false):
			if IslandMemory.work_base_from_file(fname)==cur_id:
				if not album.work(fname,false).is_empty():
					seen[cur_id] = true
				break
	_story_count = seen.size()

func has_island_color() -> bool:
	if session.free or island_memory==null:return false
	var theme := _lesson_theme()
	return IslandMemory.is_island_theme(theme) and island_memory.has_color(theme)

func island_color_value() -> Color:
	if not has_island_color():return Sheet.RED
	var pref: Dictionary = island_memory.color_preference(_lesson_theme())
	return pref.get("color",Sheet.RED)

func island_color_hex() -> String:
	if not has_island_color():return ""
	var pref: Dictionary = island_memory.color_preference(_lesson_theme())
	return String(pref.get("hex",""))

func island_tool_kind() -> String:
	if not has_island_color():return "pen"
	var pref: Dictionary = island_memory.color_preference(_lesson_theme())
	return String(pref.get("tool","pen"))

func island_color_active() -> bool:
	if not relay_color_on or not has_island_color() or session.erasing or not session.own_color:return false
	var pref: Dictionary = island_memory.color_preference(_lesson_theme())
	var target: Color = pref.get("color",Color.TRANSPARENT)
	return session.selected.is_equal_approx(target)

func relay_paste_ready() -> bool:
	if session.free or stage_time>=0.0 or relay_candidates.is_empty():return false
	if session.is_open() or session.creating():return true
	var step := session.task()
	return not step.is_empty() and String(step.get("kind",""))=="imagine"

func island_story_ready() -> bool:
	return not session.free and stage_time<0.0 and _story_count>=2

func story_open() -> bool:
	return story_overlay!=null and story_overlay.visible

func _active_relay_groups() -> int:
	var groups := {}
	for m in session.marks:
		if m is Dictionary and m.has("group"):
			groups[m.group] = true
	return groups.size()

func _reset_creation() -> void:
	var stage := session.guide_index if session.creating() else -1
	var ready := stage>=0 and session.can_turn()
	if stage==creation_stage and ready==creation_ready:return
	creation_stage = stage
	creation_ready = ready
	quiet_time = 0.0
	next_told = false
	next_hint = 1.35 if ready else -1.0
	nudged = false

func _creation_help(dt: float) -> void:
	_reset_creation()
	if creation_stage<0 or not pressed.is_empty() or session.erasing or collage!=null or story_open():return
	if creation_ready:
		if not next_told:
			next_hint -= dt
			if next_hint<=0.0 and not hub.speaking():
				next_told = true
				hub.say(Content.Studio.NEXT)
		return
	if nudged or paper.copper.demo>=0.0 or hub.speaking():return
	# 先等孩子创作。只有点过却没拉出线、或在区域外多次落笔，才给小动作提示。
	quiet_time += dt
	if not session.hits.is_empty() and quiet_time>=3.2:
		nudged = true
		paper.copper.show_drag()
		hub.say(Content.Studio.DRAG)
	elif session.misses>=2 and quiet_time>=2.4:
		nudged = true
		paper.copper.show_drag()
		hub.say(Content.Studio.ZONE)

func tick(dt: float) -> void:
	if complete or abandoned:return
	if theatre!=null and theatre.visible:
		theatre.tick(dt)
		return
	tools.refresh(dt)
	if fx_delay>0.0:fx_delay -= dt
	if pending_write>=0.0:
		pending_write = maxf(0.0,pending_write-dt)
		if pending_write==0.0 and pressed!="canvas":_persist()
	if story_open():
		story_overlay.tick(dt)
		return
	if stage_time>=0.0:
		# 关闭动态效果时仍让孩子听完作品保存在哪里。听不到结束信号时也要能领奖。
		stage_time = maxf(0.0,stage_time-dt)
		party_limit -= dt
		if stage_time<=0.0 and (not hub.speaking() or party_limit<=0.0):
			_finish()
			return
	if panel.visible:
		panel.tick(dt)
		return
	paper.tick(dt,hub.motion)
	_creation_help(dt)
	if session.free and pressed.is_empty() and not session.erasing and collage==null and active_idea<0:
		quiet_time += dt
		if quiet_time>=8.0 and not hub.speaking():
			quiet_time = 0.0
			_free_tip(false)
	if pressed.is_empty() and not session.is_open() and not session.erasing and not session.creating():
		quiet_time += dt
		if quiet_time>12.0 and paper.copper.demo<0.0:
			# 久未落笔时只动一次示范笔，不循环催促语音。
			quiet_time = 0.0
			paper.demo()

func _view_bounds() -> Rect2:
	if hub!=null:
		var area = hub.get("bounds")
		if area is Rect2 and area.size.x>0.0 and area.size.y>0.0:
			return area
	return Rails.VIEW

func _protect_action() -> bool:
	# 完成/收好/领星星为结束性或跳离画纸操作，始终只认原按钮区，不向屏外扩展。
	return session.free or session.is_open() or stage_time>=0.0

func _hit_rail(point: Vector2) -> String:
	var base := Rails.hit(point,session.free,_view_bounds(),_protect_action())
	if session.free or not point.is_finite():
		return base
	var visible := _view_bounds()
	var bottom_limit := minf(visible.end.y,Rails.VIEW.end.y+Rails.EDGE_PAD)
	if has_island_color():
		if base=="mix" or ToolCanvas.RELAY_COLOR_HIT.has_point(point):
			# 左下拆键死区严格对齐视觉缝 103.0 < x < 107.0，严防缝内误开调色或本岛色。
			if point.x>103.0 and point.x<107.0:
				return ""
			if point.x>=107.0 and point.x<=184.0 and point.y>=595.0 and point.y<=bottom_limit:
				return "island_color"
	if relay_paste_ready():
		if base=="stamp" or ToolCanvas.RELAY_COMPANION_HIT.has_point(point):
			# 右侧拆键死区严格对齐视觉缝 1170.0 < x < 1178.0（8px），严防缝内误开印章或作伴。
			if point.x>1170.0 and point.x<1178.0:
				return ""
			if point.x>=1178.0:
				return "relay_paste"
	if island_story_ready():
		if base=="album" or ToolCanvas.RELAY_STORY_HIT.has_point(point):
			# 右侧拆键死区严格对齐视觉缝 1170.0 < x < 1178.0（8px），严防缝内误开画册或连映。
			if point.x>1170.0 and point.x<1178.0:
				return ""
			if point.x>=1178.0:
				return "island_story"
	return base

func _strict_button(key: String) -> bool:
	if key in ["undo","erase","island_color","relay_paste","island_story"]:return true
	if key=="mix" and has_island_color():return true
	if key=="stamp" and relay_paste_ready():return true
	if key=="album" and island_story_ready():return true
	return key=="action" and _protect_action()

func touch(kind: String, point: Vector2) -> void:
	if complete or abandoned:return
	if theatre!=null and theatre.visible:
		theatre.touch(kind,point)
		return
	quiet_time = 0.0
	if kind=="down":tools.point_out()
	if story_open():
		story_overlay.touch(kind,point)
		return
	if panel.visible:
		panel.touch(kind,point)
		return
	if collage!=null:
		_clip_touch(kind,point)
		return
	if kind=="cancel":
		_cancel()
		return
	if stage_time>=0.0:
		if kind=="down":
			tool_down = point
			pressed = _hit_rail(point)
		elif kind=="move":
			if not pressed.is_empty() and (point.distance_to(tool_down)>45.0 or _hit_rail(point)!=pressed):
				pressed = ""
		elif kind=="up":
			if pressed=="action" and point.distance_to(tool_down)<=45.0 and _hit_rail(point)=="action":_finish()
			pressed = ""
		return
	if kind=="down":
		tool_down = point
		pressed = _hit_rail(point)
		if pressed=="canvas":
			if not session.begin(point-Rails.ORIGIN):
				pressed = ""
				if session.full():
					hub.note("画纸满了，点画册可收好换纸")
					hub.say(Content.BUSY_VOICE)
				else:
					hub.note("先画亮起来的这一格")
					hub.say(Content.Colors.FRAME)
				return
			paper.refresh()
			if fx_delay<=0.0:
				# 落笔轻响一次，手指移动和密集点按不反复叠加物件声。
				var effect := "brush"
				if session.erasing:effect = "erase"
				elif session.tool in ["stamp","chalk"]:effect = session.tool
				hub.fx(effect)
				fx_delay = 0.32
		return
	if pressed=="canvas":
		session.move(point-Rails.ORIGIN)
		var edge_res: String = session.edge_event
		if not edge_res.is_empty():
			session.edge_event = ""
			pressed = ""
			paper.refresh()
			_after_mark(edge_res,point.clamp(Rails.CANVAS.position,Rails.CANVAS.end))
			return
		if kind=="up":
			pressed = ""
			var result := session.commit()
			paper.refresh()
			_after_mark(result,point.clamp(Rails.CANVAS.position,Rails.CANVAS.end))
		else:
			paper.refresh()
		return
	# 手指从工具滑到纸上或滑离敏感按钮（完成/收好/橡皮/撤销）再折返，抬手绝不误触发。
	if not pressed.is_empty():
		if point.distance_to(tool_down)>45.0 or (_strict_button(pressed) and _hit_rail(point)!=pressed):
			pressed = ""
	if kind=="up":
		var action := pressed
		pressed = ""
		if not action.is_empty() and action==_hit_rail(point):_action(action)

func _action(action: String) -> void:
	if action.begins_with("tone/"):
		var tone := int(action.get_slice("/",1))
		session.choose_color(Pigment.PALETTE[tone])
		remember_tool()
		if not hub.speaking():hub.say(Content.Colors.COLORS[tone])
		hub.fx("pop")
		_guide()
		return
	match action:
		"undo","redo":
			if session.rewind(action=="redo"):
				hub.fx("soft")
				paper.refresh()
				_sync_relay_state(false)
				_schedule()
				_guide()
		"mix":
			hub.fx("pop")
			panel.open("mix")
			panel.hint()
		"island_color":
			apply_island_color()
		"ideas":
			panel.open("ideas")
			panel.hint()
		"brush":
			hub.fx("tap")
			panel.open("brush")
			panel.hint()
		"stamp":
			hub.fx("tap")
			panel.open("stamps")
			panel.hint()
		"relay_paste":
			open_relay_collage()
		"theatre":
			if session.free:_theatre()
		"erase":
			session.erasing = not session.erasing
			hub.fx("soft")
			_guide(session.erasing)
		"album":
			hub.fx("book")
			_persist()
			panel.grid()
			panel.hint()
		"island_story":
			open_island_story()
		"action":
			if session.free:
				_collect_free()
			elif session.is_open():
				if _collect().is_empty():
					_offer_retry()
				else:
					_begin_party()
			elif session.can_turn():
				var result := session.turn()
				paper.refresh()
				_after_mark(result,Rails.AREAS.action.get_center())
			elif paper.copper.demo>=0.0:
				paper.copper.demo = -1.0
				paper.refresh()
			else:hint()

func apply_island_color() -> bool:
	if not has_island_color():return false
	# 再次点按本岛纪念色可直接撤回并恢复课程推荐笔或切入前的画笔，无需识字翻菜单。
	if island_color_active():
		var had_custom := not relay_prev_pen.is_empty() and (bool(relay_prev_pen.get("own_color",false)) or bool(relay_prev_pen.get("own_width",false)) or String(relay_prev_pen.get("tool","pen"))!="pen")
		if not session.is_open() and not had_custom:
			session.suggested_pen()
		elif not relay_prev_pen.is_empty():
			session.selected = relay_prev_pen.color
			session.width = float(relay_prev_pen.width)
			var restore_tool := String(relay_prev_pen.tool)
			if restore_tool=="stamp" and session.needs_line():
				restore_tool = "pen"
			session.tool = restore_tool
			session.own_color = bool(relay_prev_pen.own_color)
			session.own_width = bool(relay_prev_pen.own_width)
			session.erasing = false
			if not session.is_open() and not session.own_color:
				session._recommend()
		else:
			session.suggested_pen()
		relay_color_on = false
		relay_prev_pen.clear()
		style_touched = false
		hub.fx("soft")
		_guide()
		return true
	var pref: Dictionary = island_memory.color_preference(_lesson_theme())
	if pref.is_empty():return false
	relay_prev_pen = {
		"color":session.selected,
		"width":session.width,
		"tool":session.tool,
		"own_color":session.own_color,
		"own_width":session.own_width
	}
	session.choose_color(pref.color)
	var pref_tool := String(pref.get("tool","pen"))
	# 引导描线/创作需画线步骤严禁落回 stamp，确保孩子恢复本岛色后能正常推进步骤。
	if pref_tool=="stamp" and session.needs_line():
		pref_tool = "pen"
	if pref_tool in Session.BRUSHES:
		session.tool = pref_tool
	elif session.tool=="stamp" and session.needs_line():
		session.tool = "pen"
	if bool(pref.get("own_width",false)):
		session.width = clampf(float(pref.get("width",session.width)),9.0,47.0)
		session.own_width = true
	relay_color_on = true
	hub.fx("pop")
	hub.spark(ToolCanvas.RELAY_COLOR.get_center(),pref.color)
	if not hub.speaking():
		var idx := Pigment.PALETTE.find(pref.color)
		hub.say(Content.Colors.COLORS[idx] if idx>=0 else Content.STORY_VOICE)
	_guide()
	return true

func open_relay_collage() -> bool:
	if session.free or stage_time>=0.0 or panel.visible or story_open():return false
	_sync_relay_state(true)
	if not relay_paste_ready():return false
	if _active_relay_groups()>=MAX_LESSON_RELAYS:
		hub.say(Content.Colors.CLIP_LIMIT)
		hub.note("纸上已经有小伙伴啦")
		return false
	var loaded = _build_relay_collage(relay_cursor,false)
	if loaded==null:
		hub.say(Content.Colors.CLIP_LIMIT)
		hub.note("画纸太满了，再添几笔就完成吧")
		return false
	collage = loaded
	paper.copper.collage = collage
	paper.refresh()
	hub.fx("pop")
	hub.prompt("拖动笔迹，摆好再点贴上")
	hub.say(Content.Colors.CLIP)
	tools.refresh()
	return true

func _build_relay_collage(start_index: int, keep_pos: bool):
	var total := relay_candidates.size()
	if total<=0:return null
	var area: Rect2 = session.field()
	var prev_pos: Vector2 = collage.pos if (keep_pos and collage!=null) else area.get_center()
	for offset in total:
		var idx := posmod(start_index+offset,total)
		var entry: Dictionary = relay_candidates[idx]
		var data: Dictionary = album.work(String(entry.file),false)
		if data.is_empty() or data.get("base","")!=entry.base:continue
		var preview := Collage.new()
		if keep_pos:preview.pos = prev_pos
		if preview.prepare_relay(data,session,String(entry.title),idx,total,area,keep_pos):
			relay_cursor = idx
			return preview
	return null

func _paste_relay_marks(items: Array) -> bool:
	if session.free or items.is_empty():return false
	if _active_relay_groups()>=MAX_LESSON_RELAYS:return false
	if session.marks.size()+items.size()>Session.MAX_MARKS-Collage.LESSON_RESERVE_MARKS:return false
	var count: int = session.total_points
	for item in items:
		if not item is Dictionary or not item.get("points") is PackedVector2Array or item.points.is_empty():return false
		count += item.points.size()
	if count>Session.MAX_POINTS-Collage.LESSON_RESERVE_POINTS:return false
	# 严防借来即判完成：所有接力笔迹强制 stage=-1/hit=-1、无 confirmed/leeway，并以单组入撤销栈。
	var before_stage: int = session.guide_index
	var before_turn: bool = session.can_turn()
	session._remember(session.marks.duplicate())
	session.last_group += 1
	var group_id: int = session.last_group
	for raw in items:
		var item: Dictionary = raw.duplicate()
		item.stage = -1
		item.hit = -1
		item.mirror = false
		item.erase("confirmed")
		item.erase("leeway")
		item.group = group_id
		session.marks.append(item)
	session.erasing = false
	session._refresh()
	if session.guide_index!=before_stage or session.can_turn()!=before_turn:
		session.rewind(false)
		session.future.clear()
		return false
	return true

func open_island_story() -> bool:
	if session.free or stage_time>=0.0 or panel.visible or collage!=null or island_memory==null:return false
	var theme := _lesson_theme()
	if not IslandMemory.is_island_theme(theme):return false
	_cancel()
	_persist()
	var live_data: Dictionary = session.record() if (session.is_open() and not session.marks.is_empty()) else {}
	var chapters: Array = island_memory.story_chapters(album,theme,String(lesson.id),live_data)
	_story_count = chapters.size()
	if chapters.size()<2:return false
	if story_overlay==null:
		story_overlay = IslandMemory.StoryOverlay.new()
		add_child(story_overlay)
	if not story_overlay.open(self,IslandMemory.island_title(theme),chapters):
		return false
	hub.fx("book")
	hub.say(Content.Colors.REPLAY)
	tools.refresh()
	return true

func close_island_story() -> void:
	if story_overlay!=null:
		story_overlay.close(false)
	pressed = ""
	paper.refresh()
	tools.refresh()
	_guide()

func _record_explicit_style() -> void:
	if session.free or island_memory==null:return
	if not (session.own_color or session.own_width or session.tool in ["chalk","candy","glow","jelly"]):return
	var theme := _lesson_theme()
	if not IslandMemory.is_island_theme(theme):return
	var brush := session.tool if session.tool in Session.BRUSHES else "pen"
	island_memory.record_style(theme,String(lesson.id),session.selected,brush,session.width,session.own_width,true)

func _record_island_progress(archive_name: String) -> void:
	if session.free or island_memory==null:return
	var theme := _lesson_theme()
	if not IslandMemory.is_island_theme(theme):return
	if not archive_name.is_empty():
		island_memory.record_work(theme,String(lesson.id),archive_name)
	# 仅在孩子主动选色/调色/换笔/改粗细时记录本岛纪念色；全程用推荐笔绝不强拆左下大调色键。
	if style_touched or session.own_color or session.own_width or session.tool in ["chalk","candy","glow","jelly"]:
		_record_explicit_style()
	_sync_relay_state(true)

func _after_mark(result: String, point: Vector2) -> void:
	if result=="idle":return
	if not session.free and style_touched and not session.marks.is_empty():
		_record_explicit_style()
	_sync_relay_state(false)
	_schedule()
	match result:
		"next","ready":
			hub.spark(point)
			hub.cheer()
			hub.fx("yes")
			_guide(true)
		"hit":
			if session.creating():
				_reset_creation()
				return
			hub.spark(point,session.selected)
			hub.fx("pop")
		"decorate":
			hub.spark(point,session.selected)
			hub.note("已换回画笔，再添一条线吧")
			hub.say(Content.Colors.STAMP_NEXT)
		"try":
			if session.creating():
				if session.misses==2:hub.note("试试亮点围起来的地方")
			elif session.misses==2 or session.misses==5:
				if session.tool=="stamp":session.tool = "pen"
				paper.demo()
				hub.say(Content.SLOW_VOICE)
		"erase":
			_guide()
		"paint":
			if session.free and active_idea<0:_guide()
			if session.tool=="stamp":hub.spark(point,session.selected)

func _guide(speak: bool = false, opening: bool = false) -> void:
	_reset_creation()
	quiet_time = 0.0
	if session.erasing:
		hub.prompt("擦过一笔，再点橡皮就能画")
		if speak:hub.say(Content.ERASER_VOICE)
		return
	if session.free:
		if active_idea>=0:
			var idea: Array = Content.Colors.IDEAS[active_idea]
			hub.prompt(idea[1])
			if speak:hub.say(idea[1])
			return
		hub.prompt("画好点星星，画册里能接着画")
		if speak:hub.say(Content.INTRO_FREE if opening or session.marks.is_empty() else Content.LAST_VOICE)
	elif session.is_open():
		hub.prompt("再添几笔，画好了点星星")
		if speak:hub.say(Content.LAST_VOICE)
	else:
		var cue: String = lesson.cues[session.guide_index]
		hub.prompt(cue,session.guide_index+1,lesson.cues.size())
		if speak:
			if creation_ready:
				next_told = true
				hub.say(Content.Studio.NEXT)
				return
			if opening and session.creating() and session.guide_index==0:
				if lesson.theme=="comic":hub.sequence([Content.Studio.PANELS,cue])
				elif lesson.theme=="light" and lesson.id=="shadow":hub.sequence([Content.Studio.LIGHT,cue])
				elif lesson.id=="taxi":hub.sequence([Content.Studio.LOOSE,cue])
				else:hub.say(cue)
			elif opening and session.mirror and session.guide_index==0:
				hub.sequence([Content.MIRROR_VOICE,cue])
			elif opening and lesson.theme=="story" and session.guide_index==0:
				hub.sequence([Content.STORY_VOICE,cue])
			else:
				hub.say(cue)

func _free_tip(requested: bool) -> void:
	# 空纸找灵感，画完先收好，收好后可以去剧场。每个入口只主动标一次，不打断孩子。
	var key := "ideas" if session.marks.is_empty() else "theatre" if _matches_tracked() else "action"
	if not requested and shown_tips.has(key):return
	shown_tips[key] = true
	match key:
		"ideas":
			tools.point_out(Rails.FREE_IDEAS)
			if requested:
				hub.prompt("点小灯泡，选一个主意画画")
				hub.say(Content.Colors.IDEAS_OPEN)
		"theatre":
			tools.point_out(Rails.THEATRE)
			if requested:
				hub.prompt("点剧场，让你的画演故事")
				hub.say(Content.Puppets.ASK["return"])
		"action":
			tools.point_out(Rails.AREAS.action)
			if requested:_guide(true)

func hint() -> void:
	if complete:return
	if theatre!=null and theatre.visible:
		theatre.hint()
		return
	if story_open():
		hub.say(Content.Colors.REPLAY)
		return
	if collage!=null:
		tools.point_out(Collage.ACTIONS.place)
		hub.sequence([Content.Colors.CLIP,Content.Colors.CLIP_SIZE])
		return
	if panel.visible:
		panel.hint()
		return
	if session.free and not session.erasing and active_idea<0:
		_free_tip(true)
		return
	if stage_time>=0.0:
		hub.say(Content.SHOW_VOICE if hub.motion else Content.SAVED_VOICE)
		return
	if not session.is_open():
		session.erasing = false
		if session.tool=="stamp" and session.needs_line():session.tool = "pen"
		_reset_creation()
		if creation_stage>=0 and not creation_ready and not session.hits.is_empty():
			# 短拖示范会退出橡皮。同步还原当前课题，语音仍只读拖画动作。
			_guide()
			nudged = true
			paper.copper.show_drag()
			hub.say(Content.Studio.DRAG)
			return
		if not creation_ready:paper.demo()
	_guide(true)

func menu_closed() -> void:
	pressed = ""
	if not session.free and not session.own_color and not session.own_width and session.tool=="pen":
		relay_color_on = false
		relay_prev_pen.clear()
		style_touched = false
	_sync_relay_state(true)
	paper.refresh()
	tools.refresh()
	if session.dirty:_schedule()
	_guide()

func _cancel() -> void:
	tools.point_out()
	# 切后台、按返回键可能先收到取消。保住已拖出的线，不留下点按误触或半次擦除。
	if pressed=="canvas" and not session.current.is_empty() and Session._bounds(session.current.points).size.length_squared()>=100.0:
		session.commit()
		_schedule()
		_guide()
	else:
		var had_segment: bool = pressed=="canvas" and (session.stroke_outside or session._stroke_result!="idle" or session._stroke_missed)
		session.cancel()
		if had_segment:
			_schedule()
			_guide()
	pressed = ""
	paper.refresh()
	if panel.visible:panel.touch("cancel",Vector2.ZERO)
	if story_open():story_overlay.touch("cancel",Vector2.ZERO)
	if collage!=null:collage.touch("cancel",Vector2.ZERO)

func suspend() -> void:
	if abandoned or complete:return
	if theatre!=null:theatre.suspend()
	if story_open():story_overlay.suspend()
	_cancel()
	_persist()

func try_preserve() -> bool:
	# 外层在弹出离开提示和确认离开时都调用。失败时仍保留整幅画和撤销栈。
	if complete or abandoned:return true
	_cancel()
	var play_ok: bool = theatre==null or theatre.preserve()
	return _preserve_drawing() and play_ok

func _preserve_drawing() -> bool:
	if session.marks.is_empty() and not session.dirty:return true
	if _persist(true) or unmodified():return true
	# 草稿目录单独故障时，尽量把画作为新作收好，不覆盖此前的草稿。
	if not session.marks.is_empty() and not _collect().is_empty():
		hub.note("已另存到画册")
		return true
	return false

func abandon_changes() -> void:
	# 只由外层在用户明确选择放弃时调用，之后的生命周期回调不再改动旧草稿。
	abandoned = true
	if story_overlay!=null:story_overlay.close(true)
	if collage!=null:
		collage = null
		paper.copper.collage = null
	if theatre!=null:theatre.abandon()
	pending_write = -1.0

func leave() -> void:
	suspend()
	if story_overlay!=null:story_overlay.close(true)

func finish_solved() -> bool:
	if stage_time<0.0:return false
	_finish()
	return true

func back() -> bool:
	if theatre!=null and theatre.visible:
		theatre.back()
		return true
	_cancel()
	if story_open():
		close_island_story()
		return true
	if collage!=null:
		_drop_clip()
		return true
	if panel.visible:
		panel.close_back()
		return true
	if finish_solved():return true
	_persist()
	return false

func _theatre() -> void:
	_persist()
	fx_delay = 0.0
	if theatre==null:
		theatre = Director.new()
		add_child(theatre)
		theatre.install(self,theatre_store)
	tools.hide()
	paper.hide()
	theatre.enter()

func return_to_paper() -> void:
	tools.show()
	paper.show()
	menu_closed()
	if not session.marks.is_empty():hub.prompt("接着画，还能回剧场排故事")

func paste_copy(data: Dictionary) -> void:
	if not session.free:return
	var preview := Collage.new()
	if not preview.prepare(data,session):
		hub.say(Content.Colors.CLIP_LIMIT)
		hub.note("画纸太满了，先换一张纸吧")
		return
	panel.dismiss()
	collage = preview
	paper.copper.collage = collage
	paper.refresh()
	hub.prompt("拖动笔迹，摆好再点贴上")
	hub.say(Content.Colors.CLIP)

func _clip_touch(kind: String, point: Vector2) -> void:
	var action: String = collage.touch(kind,point)
	match action:
		"adjust":hub.fx("tap")
		"cancel":_drop_clip()
		"switch":
			if collage.relay_mode and relay_candidates.size()>1:
				var next_preview = _build_relay_collage(relay_cursor+1,true)
				if next_preview!=null:
					collage = next_preview
					paper.copper.collage = collage
					hub.fx("page")
					tools.refresh()
		"place":
			var pasted: bool = _paste_relay_marks(collage.copy_marks()) if collage.relay_mode else session.paste(collage.copy_marks())
			if pasted:
				hub.fx("peel")
				hub.spark(collage.pos+Rails.ORIGIN)
				hub.say(Content.Colors.CLIP_DONE)
				hub.cheer()
				_drop_clip()
				_persist()
			else:hub.say(Content.Colors.CLIP_LIMIT)
	paper.copper.queue_redraw()

func _drop_clip() -> void:
	collage = null
	paper.copper.collage = null
	paper.refresh()
	tools.refresh()
	_guide()

func _schedule() -> void:
	pending_write = 0.63

func remember_tool() -> void:
	# 工具随已有的自由画稿保存；课程模式下仅记录孩子主动选色/调色/换笔的本岛纪念偏好（纯选印章不误覆盖）。
	if session.free:
		if session.marks.is_empty():return
		session.dirty = true
		_schedule()
		return
	if session.tool=="stamp" and not session.own_color and not session.own_width:
		return
	relay_color_on = false
	relay_prev_pen.clear()
	style_touched = true
	if not session.marks.is_empty():
		_record_explicit_style()

func _persist(verify: bool = false) -> bool:
	pending_write = -1.0
	if abandoned:return false
	if not session.free and style_touched and not session.marks.is_empty():
		_record_explicit_style()
	if not session.dirty:
		if not verify or _same_picture(album.draft(lesson.id)):return true
		session.dirty = true
	var record := session.record()
	if _matches_tracked():record.archived = last_archive
	var wrote: bool = album.keep(lesson.id,record)
	if (wrote if not verify else _same_picture(album.draft(lesson.id))):
		note_sent = false
		session.dirty = false
		return true
	elif not note_sent:
		note_sent = true
		hub.note("草稿还没存好，请留出储存空间")
	return false

func _same_picture(data: Dictionary) -> bool:
	return data.get("base","")==session.source_id and data.get("paper","")==session.paper and data.get("marks")==session.marks

func _on_shelf(name: String) -> bool:
	# 草稿可能跨课程引用曾移入抽屉、已删除、损坏或同名重用的原作。
	return _same_picture(album.work(name)) or _same_picture(album.work(name,true))

func _track(name: String) -> void:
	last_archive = name
	archive_revision = session.revision
	archived_picture = session.record()

func unmodified() -> bool:
	return _matches_tracked() and _on_shelf(last_archive)

func _matches_tracked() -> bool:
	if last_archive.is_empty() or archived_picture.is_empty():return false
	if archive_revision==session.revision:return true
	# 撤销到原作，或取消一笔擦除时，不因编辑序号改变而另存重复作品。
	if not _same_picture(archived_picture):return false
	archive_revision = session.revision
	return true

func moved_work(name: String, restore: bool) -> void:
	if last_archive==name and not restore and not name in album.list(true):
		last_archive = ""
		archive_revision = -1
		session.dirty = true
		_schedule()
	_sync_relay_state(true)

func _collect() -> String:
	if unmodified():
		if _same_picture(album.work(last_archive)):
			_record_island_progress(last_archive)
			return last_archive
		if album.move_work(last_archive,true):
			_record_island_progress(last_archive)
			return last_archive
		hub.note("画册满了，请先整理")
		return ""
	var name: String = album.collect(session.record())
	if name.is_empty() or not _same_picture(album.work(name)):
		hub.note("画册满了，请大人帮忙整理" if album.list().size()>=Album.MAX_WORKS else "还没收好，请检查储存空间")
		return ""
	_track(name)
	_record_island_progress(name)
	session.dirty = true
	_persist()
	return name

func _collect_free() -> void:
	if session.marks.is_empty():
		hub.note("先在纸上画几笔吧")
		hub.say(Content.INTRO_FREE)
		return
	var name := _collect()
	if name.is_empty():
		if not _persist(true):
			panel.open("unsaved")
			panel.hint()
		return
	hub.fx("yes")
	hub.say(Content.SAVED_VOICE)
	hub.cheer()
	panel.stored_away = false
	panel.page_at = 0
	panel.show_work(name)

func save_before_switch() -> bool:
	if session.marks.is_empty() or unmodified():return true
	return not _collect().is_empty()

func fresh() -> void:
	# 即使换纸弹窗打开期间磁盘状态发生变化，也先确保作品还在。
	if not save_before_switch():return
	if not album.clear_draft(lesson.id):
		hub.note("草稿还没整理好，请稍后换纸")
		return
	active_idea = -1
	relay_color_on = false
	relay_prev_pen.clear()
	style_touched = false
	session.start(lesson.id)
	archived_picture = {}
	last_archive = ""
	archive_revision = -1
	_sync_relay_state(true)
	paper.bind(session,hub.motion)
	panel.dismiss()
	_guide(true,true)

func continue_copy(data: Dictionary, name: String) -> void:
	if not session.free or not save_before_switch():return
	active_idea = -1
	session.start("free",data)
	last_archive = ""
	archived_picture = {}
	archive_revision = -1
	if _on_shelf(name):_track(name)
	session.dirty = true
	paper.bind(session,hub.motion)
	panel.dismiss()
	_persist()
	hub.note("接着画，原作会保留")

func _begin_party() -> void:
	party_limit = 5.0
	stage_time = (3.15 if lesson.theme=="comic" else 2.85) if hub.motion else 1.35
	hub.cheer()
	hub.prompt("你的画动起来啦！" if hub.motion else "大作完成！")
	hub.say(Content.SHOW_VOICE if hub.motion else Content.SAVED_VOICE)
	hub.fx("yes")
	paper.celebrate(true)

func _offer_retry() -> void:
	panel.open("warning" if _persist(true) else "unsaved")
	panel.hint()

func complete_without_copy() -> void:
	if session.free or not session.is_open():return
	# 只有草稿可读且确实包含当前笔迹，才允许先领星星。
	if not _persist(true):
		panel.open("unsaved")
		panel.hint()
		return
	keep_draft = true
	_finish()

func _finish() -> void:
	if complete or session.free or not session.is_open():return
	if not keep_draft:
		if not unmodified():
			stage_time = -1.0
			paper.celebrate(false)
			_offer_retry()
			return
		if not album.clear_draft(lesson.id):hub.note("作品已入册，草稿仍保留")
	_record_island_progress(last_archive)
	complete = true
	stage_time = -1.0
	hub.win()
