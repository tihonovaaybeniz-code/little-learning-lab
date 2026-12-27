extends RefCounted
## 作品回放按真实的落笔顺序进行。按线长分配播放时长，暂停思考的空白不让孩子干等。
## 支持单幅回放与本岛多课故事连映，保持既有单幅接口不变。
const BETWEEN_CHAPTERS := 0.75
const BETWEEN_REDUCED := 0.45
const STORY_CHAPTER_MAX := 10.0

var marks: Array = []
var starts := PackedFloat32Array()
var elapsed := 0.0
var duration := 0.0
var cursor := 0
var playing := false
var live: Dictionary = {}

# 本岛多课连映状态（仅在 begin_story 后启用，单幅 begin 不受影响）。
var chapters: Array = []
var chapter_index := 0
var chapter_pause := 0.0
var paused := false
var sequence_mode := false
var finished := false

func begin(data: Array, max_span: float = 17.0) -> void:
	marks = data
	starts = PackedFloat32Array([0.0])
	duration = 0.0
	elapsed = 0.0
	cursor = 0
	live = {}
	for mark in data:
		var length := 0.0
		var points: PackedVector2Array = mark.points
		for i in range(1,points.size()):length += points[i].distance_to(points[i-1])
		duration += clampf(0.13+sqrt(length)*0.027,0.19,1.7)
		starts.append(duration)
	if duration<=0.0:
		playing = false
		return
	var bound := clampf(duration,1.1,maxf(1.1,max_span))
	for i in starts.size():starts[i] = bound*starts[i]/duration
	duration = bound
	playing = true
	advance(0.0)

func advance(dt: float) -> void:
	if not playing:return
	var step := maxf(0.0,dt) if is_finite(dt) else 0.0
	elapsed = minf(duration,elapsed+step)
	while cursor < marks.size() and elapsed>=starts[cursor+1]:
		cursor += 1
	if cursor>=marks.size() or elapsed>=duration:
		stop()
		return
	var span := maxf(0.0001,starts[cursor+1]-starts[cursor])
	var t := clampf((elapsed-starts[cursor])/span,0.0,1.0)
	var item: Dictionary = marks[cursor]
	var raw: PackedVector2Array = item.points
	var index := (raw.size()-1)*t
	var pos := floori(index)
	var sample := raw.slice(0,pos+1)
	if pos+1<raw.size() and index-pos>0.001:
		sample.append(raw[pos].lerp(raw[pos+1],index-pos))
	live = item.duplicate()
	live.points = sample
	live.erase("fill")

func stop() -> void:
	cursor = marks.size()
	live = {}
	playing = false

func begin_story(items: Array, start_at: int = 0) -> bool:
	var valid: Array = []
	for item in items:
		if not item is Dictionary:continue
		var data = item.get("data",{})
		if not data is Dictionary:continue
		var strokes = data.get("marks",[])
		if strokes is Array and not strokes.is_empty():
			valid.append(item)
	if valid.is_empty():
		stop_story()
		return false
	chapters = valid
	sequence_mode = true
	chapter_index = clampi(start_at,0,chapters.size()-1)
	chapter_pause = 0.0
	paused = false
	finished = false
	_start_chapter()
	return true

func _start_chapter() -> void:
	var item: Dictionary = chapters[chapter_index]
	var cap := STORY_CHAPTER_MAX if chapters.size()>=2 else 17.0
	begin(item.data.marks,cap)

func current_chapter() -> Dictionary:
	if not sequence_mode or chapter_index<0 or chapter_index>=chapters.size():return {}
	return chapters[chapter_index]

func chapter_progress() -> float:
	if not sequence_mode or chapters.is_empty():return 0.0
	if finished or chapter_pause>0.0 or not playing:return 1.0
	if duration<=0.0:return 1.0
	return clampf(elapsed/duration,0.0,1.0)

func advance_story(dt: float, reduced_motion: bool = false) -> String:
	if not sequence_mode or paused or finished or chapters.is_empty():return ""
	var step := maxf(0.0,dt) if is_finite(dt) else 0.0
	if chapter_pause>0.0:
		chapter_pause = maxf(0.0,chapter_pause-step)
		if chapter_pause>0.0:return ""
		if chapter_index+1<chapters.size():
			chapter_index += 1
			_start_chapter()
			return "chapter"
		finished = true
		stop()
		return "done"
	if playing:
		advance(step)
		if not playing:
			if chapter_index+1<chapters.size():
				chapter_pause = BETWEEN_REDUCED if reduced_motion else BETWEEN_CHAPTERS
				return "pause"
			finished = true
			return "done"
		return "stroke"
	return ""

func jump_chapter(index: int, auto_play: bool = true) -> bool:
	if not sequence_mode or chapters.is_empty():return false
	chapter_index = clampi(index,0,chapters.size()-1)
	chapter_pause = 0.0
	finished = false
	paused = not auto_play
	if auto_play:
		_start_chapter()
	else:
		marks = chapters[chapter_index].data.marks
		stop()
	return true

func toggle_pause() -> bool:
	if not sequence_mode or chapters.is_empty():return false
	if finished:
		jump_chapter(0,true)
		return true
	paused = not paused
	return not paused

func is_active() -> bool:
	return sequence_mode and not paused and not finished and (playing or chapter_pause>0.0)

func stop_story() -> void:
	stop()
	chapters.clear()
	chapter_index = 0
	chapter_pause = 0.0
	paused = false
	sequence_mode = false
	finished = false
