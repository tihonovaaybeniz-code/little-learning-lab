extends RefCounted
## 画室本岛跨课记忆与整岛故事连映模块。
## - 独立存于当前旅伴目录的 island_memory.json，绝不改写 .ink 格式、画册原件或星星进度。
## - 损坏、截断、超上限或不可写时静默降级，仍可直接从当前旅伴画册读取同岛前作实现接力与连映。
const Surface = preload("res://common/surface.gd")
const Content = preload("res://paint/content.gd")
const Folios = preload("res://paint/folios.gd")
const Session = preload("res://paint/session.gd")
const Sheet = preload("res://paint/sheet.gd")
const Pigment = preload("res://paint/pigment.gd")
const Collage = preload("res://paint/collage.gd")
const Paper = preload("res://paint/paper.gd")
const Replay = preload("res://paint/replay.gd")

const FORMAT := 1
const MAX_BYTES := 65536
const MAX_PALETTE := 4
const DEFAULT_PATH := "user://paint/island_memory.json"

static var _island_map: Dictionary = {}
static var _island_names: Dictionary = {}

var path := DEFAULT_PATH
var loaded := false
var last_write_ok := true
var islands: Dictionary = {}
var _cache_key := ""
var _relay_cache: Array = []

func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path if not file_path.is_empty() else DEFAULT_PATH

static func resolve_path(storage, album_root: String, pre_album: bool) -> String:
	# 按旅伴严格隔离：有 storage（主控和隔离核对）用 <storage>/island_memory.json；
	# 旧式单测直接注入 g.album 且未传 storage 时放进临时 album/drafts 随测后自动清理，绝不污染 user://paint。
	if storage is String and not storage.is_empty():
		return storage.path_join("island_memory.json")
	if pre_album and not album_root.is_empty():
		return album_root.path_join("drafts/_island_memory.json")
	return DEFAULT_PATH

static func _ensure_catalog() -> void:
	if not _island_map.is_empty():return
	for world in Content.worlds():
		var ids: Array = []
		for card in world.lessons:
			ids.append(String(card.id))
		_island_map[String(world.id)] = ids
		_island_names[String(world.id)] = String(world.name)

static func is_island_theme(theme: String) -> bool:
	_ensure_catalog()
	return _island_map.has(theme)

static func island_lessons(theme: String) -> Array:
	_ensure_catalog()
	return _island_map.get(theme,[])

static func island_title(theme: String) -> String:
	_ensure_catalog()
	return _island_names.get(theme,"")

static func theme_of(lesson_id: String) -> String:
	return String(Folios.catalog().get(lesson_id,{}).get("theme",""))

static func work_base_from_file(file_name: String) -> String:
	if file_name!=file_name.get_file() or not file_name.ends_with(".ink"):return ""
	var tokens := file_name.get_basename().split("_",true,1)
	if tokens.size()!=2:return ""
	var base := String(tokens[1])
	return base if Folios.catalog().has(base) else ""

func invalidate_cache() -> void:
	_cache_key = ""
	_relay_cache.clear()

func load_safe() -> bool:
	loaded = true
	islands.clear()
	invalidate_cache()
	if not FileAccess.file_exists(path):return true
	var f := FileAccess.open(path,FileAccess.READ)
	if f==null:return false
	var length := f.get_length()
	if length<=0 or length>MAX_BYTES:
		f.close()
		return false
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(text)!=OK or not parser.data is Dictionary:return false
	var root_data: Dictionary = parser.data
	var raw_islands = root_data.get("islands")
	if not raw_islands is Dictionary:return false
	_ensure_catalog()
	for raw_theme in raw_islands:
		var theme := String(raw_theme)
		if not _island_map.has(theme):continue
		var entry = raw_islands[raw_theme]
		if not entry is Dictionary:continue
		var clean := _sanitize_entry(theme,entry)
		if not clean.is_empty():
			islands[theme] = clean
	return true

static func _snap_width(value: float) -> float:
	if not is_finite(value):return 17.0
	var best: float = Session.WIDTHS[0]
	var diff := INF
	for w in Session.WIDTHS:
		var d := absf(value-w)
		if d<diff:
			diff = d
			best = w
	return best

static func _parse_color(raw) -> Variant:
	if not raw is String:return null
	var text := String(raw).strip_edges()
	if text.is_empty() or not Color.html_is_valid(text):return null
	var c := Color.html(text)
	if not is_finite(c.r) or not is_finite(c.g) or not is_finite(c.b):return null
	return Color(clampf(c.r,0.0,1.0),clampf(c.g,0.0,1.0),clampf(c.b,0.0,1.0),1.0)

static func _color_hex(c: Color) -> String:
	return "#"+Color(clampf(c.r,0.0,1.0),clampf(c.g,0.0,1.0),clampf(c.b,0.0,1.0),1.0).to_html(false)

static func _sanitize_entry(theme: String, entry: Dictionary) -> Dictionary:
	var allowed: Array = _island_map.get(theme,[])
	var out: Dictionary = {}
	# 仅接受孩子主动选色/调色/换笔/改粗细落盘的记录，忽略旧式非显式默认色。
	var explicit_raw = entry.get("explicit",true)
	var explicit_flag := bool(explicit_raw) if explicit_raw is bool else true
	var parsed_color = _parse_color(entry.get("color",""))
	if explicit_flag and parsed_color is Color:
		var tool_raw := String(entry.get("tool","pen"))
		var clean_tool := tool_raw if tool_raw in Session.BRUSHES else "pen"
		var w_raw = entry.get("width",17.0)
		var clean_width := _snap_width(float(w_raw)) if typeof(w_raw) in [TYPE_INT,TYPE_FLOAT] else 17.0
		var own_w := bool(entry.get("own_width",false)) if entry.get("own_width",false) is bool else false
		var from_id := String(entry.get("from",""))
		if not from_id in allowed:from_id = ""
		var palette_out: Array = [_color_hex(parsed_color)]
		var raw_palette = entry.get("palette",[])
		if raw_palette is Array:
			for item in raw_palette:
				if palette_out.size()>=MAX_PALETTE:break
				var pc = _parse_color(item)
				if pc is Color:
					var hex := _color_hex(pc)
					if not hex in palette_out:palette_out.append(hex)
		out.color = palette_out[0]
		out.tool = clean_tool
		out.width = clean_width
		out.own_width = own_w
		out.explicit = true
		out.from = from_id
		out.palette = palette_out
	var works_out: Dictionary = {}
	var raw_works = entry.get("works",{})
	if raw_works is Dictionary:
		for raw_lid in raw_works:
			var lid := String(raw_lid)
			if not lid in allowed:continue
			var fname := String(raw_works[raw_lid])
			if work_base_from_file(fname)==lid:
				works_out[lid] = fname
	if not works_out.is_empty():
		out.works = works_out
	return out

func _save() -> bool:
	var payload := {"version":FORMAT,"islands":islands}
	var text := JSON.stringify(payload)
	var bytes := text.to_utf8_buffer()
	if bytes.is_empty() or bytes.size()>MAX_BYTES:
		last_write_ok = false
		return false
	var base_dir := path.get_base_dir()
	if not base_dir.is_empty() and DirAccess.make_dir_recursive_absolute(base_dir)!=OK:
		last_write_ok = false
		return false
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f==null:
		last_write_ok = false
		return false
	f.store_buffer(bytes)
	f.flush()
	var ok := f.get_error()==OK and f.get_length()==bytes.size()
	f.close()
	if not ok:
		DirAccess.remove_absolute(temp)
		last_write_ok = false
		return false
	if DirAccess.rename_absolute(temp,path)!=OK:
		DirAccess.remove_absolute(temp)
		last_write_ok = false
		return false
	last_write_ok = true
	return true

func has_color(theme: String) -> bool:
	if not loaded:load_safe()
	return islands.has(theme) and islands[theme].has("color")

func color_preference(theme: String) -> Dictionary:
	if not loaded:load_safe()
	if not has_color(theme):return {}
	var entry: Dictionary = islands[theme]
	var parsed = _parse_color(entry.get("color",""))
	if not parsed is Color:return {}
	var palette_colors: Array = []
	for hex in entry.get("palette",[]):
		var c = _parse_color(hex)
		if c is Color:palette_colors.append(c)
	return {
		"color":parsed,
		"hex":String(entry.color),
		"tool":String(entry.get("tool","pen")),
		"width":float(entry.get("width",17.0)),
		"own_width":bool(entry.get("own_width",false)),
		"explicit":bool(entry.get("explicit",true)),
		"from":String(entry.get("from","")),
		"palette":palette_colors
	}

func record_style(theme: String, lesson_id: String, color: Color, tool: String, width: float, own_width: bool, explicit: bool = true) -> bool:
	if not loaded:load_safe()
	# 严禁以课程默认色入库拆分左下大调色键，仅记录孩子主动选色/调色/换笔/改粗细。
	if not explicit:return false
	if not is_island_theme(theme):return false
	if not is_finite(color.r) or not is_finite(color.g) or not is_finite(color.b):return false
	var entry: Dictionary = islands.get(theme,{}).duplicate(true)
	var hex := _color_hex(color)
	var clean_tool := tool if tool in Session.BRUSHES else "pen"
	var clean_width := _snap_width(width) if own_width else float(entry.get("width",17.0))
	var clean_own_w := own_width or bool(entry.get("own_width",false))
	var old_palette: Array = entry.get("palette",[])
	var new_palette: Array = [hex]
	for item in old_palette:
		var s := String(item)
		if s!=hex and new_palette.size()<MAX_PALETTE:
			new_palette.append(s)
	var clean_from := lesson_id if lesson_id in island_lessons(theme) else String(entry.get("from",""))
	if entry.get("color","")==hex and entry.get("tool","")==clean_tool and is_equal_approx(float(entry.get("width",17.0)),clean_width) and bool(entry.get("own_width",false))==clean_own_w and bool(entry.get("explicit",false)) and entry.get("from","")==clean_from:
		return last_write_ok
	entry.color = hex
	entry.tool = clean_tool
	entry.width = clean_width
	entry.own_width = clean_own_w
	entry.explicit = true
	entry.from = clean_from
	entry.palette = new_palette
	islands[theme] = entry
	return _save()

func record_work(theme: String, lesson_id: String, file_name: String) -> bool:
	if not loaded:load_safe()
	if not is_island_theme(theme):return false
	if not lesson_id in island_lessons(theme):return false
	if work_base_from_file(file_name)!=lesson_id:return false
	var entry: Dictionary = islands.get(theme,{}).duplicate(true)
	var works: Dictionary = entry.get("works",{}).duplicate()
	if works.get(lesson_id,"")==file_name:return last_write_ok
	works[lesson_id] = file_name
	entry.works = works
	islands[theme] = entry
	invalidate_cache()
	return _save()

static func dominant_own_color(marks: Array) -> Variant:
	var counts: Dictionary = {}
	var colors: Dictionary = {}
	var best_hex := ""
	var best_count := 0
	for m in marks:
		if not m is Dictionary or m.has("group"):continue
		var c = m.get("color")
		if not c is Color:continue
		var hex := _color_hex(c)
		var next_count := int(counts.get(hex,0))+1
		counts[hex] = next_count
		colors[hex] = Color(clampf(c.r,0.0,1.0),clampf(c.g,0.0,1.0),clampf(c.b,0.0,1.0),1.0)
		if next_count>best_count:
			best_count = next_count
			best_hex = hex
	return colors.get(best_hex,null)

func relay_candidates(album, theme: String, exclude_lesson: String, force_refresh: bool = false) -> Array:
	if album==null or not is_island_theme(theme):return []
	var names: PackedStringArray = album.list(false)
	var matching: PackedStringArray = PackedStringArray()
	for fname in names:
		var base := work_base_from_file(fname)
		if base.is_empty() or base==exclude_lesson:continue
		if theme_of(base)!=theme:continue
		matching.append(fname)
	var sig := "%s|%s|%s|%s" % [String(album.root),theme,exclude_lesson,",".join(matching)]
	if not force_refresh and sig==_cache_key:
		return _relay_cache
	_cache_key = sig
	_relay_cache.clear()
	# 每个前序课只取最新一幅可读且含原创手绘笔迹的作品，避免 600 幅画册里重复翻找。
	var seen := {}
	for fname in matching:
		var base := work_base_from_file(fname)
		if seen.has(base):continue
		var data: Dictionary = album.work(fname,false)
		if data.is_empty() or data.get("base","")!=base:continue
		var stats := Collage.count_own(data)
		if stats.x<=0 or stats.y<=0:continue
		seen[base] = true
		_relay_cache.append({
			"file":fname,
			"base":base,
			"title":Folios.title(base),
			"own_count":stats.x,
			"own_points":stats.y
		})
	return _relay_cache

func story_chapters(album, theme: String, current_lesson: String = "", live_record: Dictionary = {}) -> Array:
	if album==null or not is_island_theme(theme):return []
	var lessons := island_lessons(theme)
	if lessons.is_empty():return []
	var latest_by_base: Dictionary = {}
	for fname in album.list(false):
		var base := work_base_from_file(fname)
		if base.is_empty() or latest_by_base.has(base):continue
		if theme_of(base)!=theme:continue
		var data: Dictionary = album.work(fname,false)
		if data.is_empty() or data.get("base","")!=base:continue
		var raw_marks = data.get("marks",[])
		if not raw_marks is Array or raw_marks.is_empty():continue
		latest_by_base[base] = {"file":fname,"data":data}
	var chapters: Array = []
	for lid in lessons:
		if lid==current_lesson and not live_record.is_empty():
			var live_marks = live_record.get("marks",[])
			if live_marks is Array and not live_marks.is_empty():
				chapters.append({
					"base":lid,
					"title":Folios.title(lid),
					"file":"",
					"data":live_record.duplicate(true),
					"live":true
				})
				continue
		if latest_by_base.has(lid):
			var picked: Dictionary = latest_by_base[lid]
			chapters.append({
				"base":lid,
				"title":Folios.title(lid),
				"file":picked.file,
				"data":picked.data,
				"live":false
			})
	return chapters

class StoryOverlay extends Surface:
	## 本岛故事连映舞台：按本岛课序依次重放每幅已画作品的真实落笔过程。
	## 不修改 popup.gd 与原画册文件；关闭或暂停后进入零刷新休眠。
	const WIDE := Rect2(104,109,1072,579)
	const AQUA := Color("#169f9b")
	const ROSE := Color("#ee5d6b")
	const HONEY := Color("#ffe29b")
	const VIOLET := Color("#8c66be")
	const WHITE := Color.WHITE

	var studio
	var hub
	var island_label := ""
	var replay := Replay.new()
	var stage_paper
	var action_areas := {}
	var pressed := ""
	var touch_start := Vector2.ZERO
	var moved := false
	var _shown_chapter := -1
	var _shown_cursor := -2

	func open(owner_game, title: String, chapter_list: Array) -> bool:
		studio = owner_game
		hub = owner_game.hub
		island_label = title
		pressed = ""
		moved = false
		_clear_stage(true)
		if not replay.begin_story(chapter_list,0):
			visible = false
			return false
		visible = true
		_rebuild_areas()
		_mount_chapter()
		_update_prompt()
		queue_redraw()
		return true

	func close(sync_free: bool = false) -> void:
		replay.stop_story()
		_clear_stage(sync_free)
		action_areas.clear()
		pressed = ""
		moved = false
		visible = false

	func _clear_stage(sync_free: bool = false) -> void:
		if stage_paper!=null:
			stage_paper.hide()
			if sync_free:
				remove_child(stage_paper)
				stage_paper.free()
			else:
				stage_paper.queue_free()
			stage_paper = null
		_shown_chapter = -1
		_shown_cursor = -2

	func _rebuild_areas() -> void:
		action_areas.clear()
		action_areas.close = Rect2(1085,116,76,76)
		action_areas.toggle_play = Rect2(898,205,227,78)
		if replay.chapter_index>0:
			action_areas.prev_chapter = Rect2(898,301,227,76)
		if replay.chapter_index+1<replay.chapters.size():
			action_areas.next_chapter = Rect2(898,395,227,76)
		action_areas.restart = Rect2(898,489,227,74)
		action_areas.close_story = Rect2(898,581,227,76)
		var count: int = replay.chapters.size()
		var span := 58.0
		var start_x := 497.0-(count-1)*span*0.5
		for i in count:
			var cx := start_x+i*span
			action_areas["chapter/"+str(i)] = Rect2(cx-24.0,640.0,48.0,42.0)

	func _mount_chapter() -> void:
		var item := replay.current_chapter()
		if item.is_empty():return
		if stage_paper==null:
			stage_paper = Paper.new()
			add_child(stage_paper)
			stage_paper.position = Vector2(147,185)
			stage_paper.scale = Vector2.ONE*0.81
		stage_paper.celebrate(false)
		stage_paper.view(item.data,false)
		_shown_chapter = replay.chapter_index
		_shown_cursor = -2
		_sync_stage(true)

	func _sync_stage(force: bool = false) -> void:
		if stage_paper==null:return
		var target_shown: int = replay.cursor if replay.playing else -1
		if force or target_shown!=_shown_cursor:
			_shown_cursor = target_shown
			stage_paper.drawing.shown = target_shown
			stage_paper.drawing.queue_redraw()
		stage_paper.copper.replay_live = replay.live if replay.playing else {}
		stage_paper.copper.queue_redraw()

	func _update_prompt() -> void:
		var item := replay.current_chapter()
		if hub==null or item.is_empty():return
		hub.prompt("%s · %s" % [island_label,String(item.get("title",""))],replay.chapter_index+1,replay.chapters.size())

	func suspend() -> void:
		pressed = ""
		moved = false
		if visible and replay.sequence_mode and not replay.finished:
			replay.paused = true
			queue_redraw()

	func tick(dt: float) -> void:
		if not visible or not replay.is_active():return
		var reduced: bool = hub!=null and not hub.motion
		var ev := replay.advance_story(dt,reduced)
		if ev.is_empty():return
		match ev:
			"chapter":
				_rebuild_areas()
				_mount_chapter()
				_update_prompt()
				if hub!=null:hub.fx("page")
				queue_redraw()
			"pause":
				_sync_stage(true)
				queue_redraw()
			"done":
				_sync_stage(true)
				_rebuild_areas()
				if hub!=null:hub.fx("yes")
				queue_redraw()
			"stroke":
				_sync_stage(false)

	func hit(p: Vector2) -> String:
		if not p.is_finite():return ""
		for id in action_areas:
			if action_areas[id].has_point(p):return id
		return ""

	func touch(kind: String, p: Vector2) -> void:
		if not visible:return
		if kind=="cancel":
			pressed = ""
			moved = false
			queue_redraw()
			return
		if kind=="down":
			pressed = hit(p)
			touch_start = p
			moved = false
			queue_redraw()
			return
		if kind=="move":
			if p.distance_to(touch_start)>45.0:
				moved = true
				pressed = ""
				queue_redraw()
			return
		if kind=="up":
			var chosen := pressed
			pressed = ""
			var delta := p-touch_start
			if not moved and delta.length()<=45.0 and not chosen.is_empty() and hit(p)==chosen:
				_choose(chosen)
			moved = false
			queue_redraw()

	func _choose(code: String) -> void:
		if code in ["close","close_story"]:
			if hub!=null:hub.fx("tap")
			studio.close_island_story()
			return
		if code=="toggle_play":
			var playing_now := replay.toggle_pause()
			if hub!=null:hub.fx("tap")
			if replay.chapter_index!=_shown_chapter:
				_rebuild_areas()
				_mount_chapter()
				_update_prompt()
			else:
				_sync_stage(true)
			if playing_now and hub!=null and replay.chapter_index==0 and replay.elapsed<=0.01:
				hub.say(Content.Colors.REPLAY)
			return
		if code=="prev_chapter" and replay.chapter_index>0:
			replay.jump_chapter(replay.chapter_index-1,true)
			_rebuild_areas()
			_mount_chapter()
			_update_prompt()
			if hub!=null:hub.fx("page")
			return
		if code=="next_chapter" and replay.chapter_index+1<replay.chapters.size():
			replay.jump_chapter(replay.chapter_index+1,true)
			_rebuild_areas()
			_mount_chapter()
			_update_prompt()
			if hub!=null:hub.fx("page")
			return
		if code=="restart":
			replay.jump_chapter(0,true)
			_rebuild_areas()
			_mount_chapter()
			_update_prompt()
			if hub!=null:
				hub.fx("tap")
				hub.say(Content.Colors.REPLAY)
			return
		if code.begins_with("chapter/"):
			var idx := int(code.get_slice("/",1))
			replay.jump_chapter(idx,true)
			_rebuild_areas()
			_mount_chapter()
			_update_prompt()
			if hub!=null:hub.fx("page")

	func _button(code: String, text: String, fill: Color, fg: Color = WHITE, size: int = 30) -> void:
		if not action_areas.has(code):return
		var r: Rect2 = action_areas[code]
		if pressed==code:r.position.y += 4
		pill(r,text,fill,size,fg)

	func _draw() -> void:
		if not visible:return
		draw_rect(Rect2(0,96,1280,624),Color("#3e253d82"))
		plate(WIDE,cream,43,8,WHITE,5)
		var item := replay.current_chapter()
		var caption := "%s · %s  (%d/%d)" % [island_label,String(item.get("title","")),replay.chapter_index+1,maxi(1,replay.chapters.size())]
		label(caption,Vector2(550,148),34,ink,740)
		plate(Rect2(136,175,722,463),WHITE,18,5,HONEY,4)
		# 底部章节圆点：无需识字即可看出整座岛的故事进度并直接点选任意一幅。
		var count: int = replay.chapters.size()
		for i in count:
			var key := "chapter/"+str(i)
			if not action_areas.has(key):continue
			var center: Vector2 = action_areas[key].get_center()
			var active := i==replay.chapter_index
			var done := i<replay.chapter_index or replay.finished
			if active:
				draw_circle(center,16.0,AQUA,true,-1,true)
				star(center,11.0,Sheet.GOLD)
			else:
				draw_circle(center,11.0,Sheet.GOLD if done else Color("#e6c998"),true,-1,true)
				draw_circle(center,6.0,WHITE if not done else Sheet.PEARL,true,-1,true)
		var play_text := "再看一遍" if replay.finished else ("继续播放" if replay.paused else "暂停")
		_button("toggle_play",play_text,ROSE if not replay.paused and not replay.finished else AQUA)
		_button("prev_chapter","上一幅",VIOLET)
		_button("next_chapter","下一幅",VIOLET)
		_button("restart","从头看",HONEY,ink,28)
		_button("close_story","回到画纸",AQUA)
		if action_areas.has("close"):
			var rect: Rect2 = action_areas.close
			var p := rect.get_center()
			plate(rect,ROSE,38,4,WHITE,3)
			for side in [-1,1]:
				Pigment.stroke(self,PackedVector2Array([p+Vector2(-12,12*side),p+Vector2(12,-12*side)]),WHITE,7)
