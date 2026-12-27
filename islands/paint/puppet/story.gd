extends RefCounted
## 分镜保持不可变。修改一段只复制它的短路线与拍子，不复制整叠原画，也不持有画册文件地址。
const Session = preload("res://paint/session.gd")
const Words = preload("res://paint/puppet/words.gd")
const LIMIT := 6
const ROUTE_LIMIT := 144
const BEAT := 0.62
const MAX_HISTORY := 32
const START := [Vector2(-0.57,0.56),Vector2(0.57,0.47)]
const INK_KEYS := ["tool","width","color","mirror","stamp","points","fill","radius"]

var data: Dictionary = {}
var index := 0
var player := 0
var history: Array = []
var future: Array = []
var revision := 0

static func _track(shown: bool) -> Dictionary:
	return {"path":PackedVector2Array(),"move":0,"show":shown}

static func _clip(place: Dictionary = {"id":0}, both: bool = false) -> Dictionary:
	return {"place":place,"tracks":[_track(true),_track(both)],"time":4,"events":[0,0,0,0,0,0,0,0]}

static func new_show() -> Dictionary:
	return {"cast":[{},{}],"clips":[_clip()]}

static func picture(source: Dictionary) -> Dictionary:
	# 只取手绘部分。工具偏好、课程进度、原件位置等均不随故事保存。
	if source.get("marks",[]).is_empty():return {}
	var ink := []
	for original in source.marks:
		var m := {}
		for key in INK_KEYS:
			if original.has(key):
				m[key] = original[key].duplicate() if key in ["points","fill"] else original[key]
		ink.append(m)
	return {"night":source.get("paper","") in ["night","deep"],"ink":ink}

static func _allowed_keys(value: Dictionary, keys: Array) -> bool:
	for k in value:
		if not k in keys:return false
	return true

static func _valid_art(art, count: int) -> bool:
	if not art is Dictionary:return false
	if art.has("id"):return art.size()==1 and art.id is int and art.id>=0 and art.id<count
	if art.size()!=2 or not art.get("night") is bool or not art.get("ink") is Array:return false
	if art.ink.is_empty() or art.ink.size()>Session.MAX_MARKS:return false
	var total := 0
	for m in art.ink:
		if not m is Dictionary or not _allowed_keys(m,INK_KEYS):return false
		if not m.get("points") is PackedVector2Array or m.points.is_empty() or m.points.size()>Session.MAX_INK_POINTS:return false
		total += m.points.size()
		if total>Session.MAX_POINTS+Session.MAX_INK_POINTS:return false
		if not m.get("color") is Color or not m.get("mirror") is bool:return false
		for channel in [m.color.r,m.color.g,m.color.b,m.color.a]:
			if not is_finite(channel) or channel<0.0 or channel>1.0:return false
		if not m.get("width") is float or not m.width>=2.0 or not m.width<=76.0:return false
		if not m.get("tool","") in Session.TOOLS:return false
		if not m.get("stamp") is int or m.stamp<0 or m.stamp>7:return false
		if m.has("radius") and (not m.radius is float or not m.radius>=3.9 or not m.radius<=74.0):return false
		if m.has("fill") and (not m.fill is PackedVector2Array or m.fill.size()>360):return false
		for line in [m.points,m.get("fill",PackedVector2Array())]:
			for p in line:
				if not p.is_finite() or p.x<0 or p.y<0 or p.x>864 or p.y>544:return false
		if m.has("fill") and not m.fill.is_empty() and Geometry2D.triangulate_polygon(m.fill).is_empty():return false
	return true

static func valid(project) -> bool:
	if not project is Dictionary or project.size()!=2:return false
	if not project.get("cast") is Array or not project.get("clips") is Array:return false
	if project.cast.size()!=2 or project.clips.is_empty() or project.clips.size()>LIMIT:return false
	var checked := []
	for actor in project.cast:
		if not actor is Dictionary:return false
		if actor.is_empty() or checked.has(actor):continue
		if not _valid_art(actor,Words.FRIENDS.size()):return false
		if actor.has("ink"):checked.append(actor)
	if project.cast[0].is_empty():return project==new_show()
	for item in project.clips:
		if not item is Dictionary or item.size()!=4:return false
		if not checked.has(item.get("place")):
			if not _valid_art(item.get("place"),Words.SETS.size()):return false
			if item.place.has("ink"):checked.append(item.place)
		if not item.get("time") is int or not item.time in Words.TEMPOS:return false
		if not item.get("events") is Array or item.events.size()!=8:return false
		for event in item.events:
			if not event is int or event<0 or event>Words.FX.size():return false
		if not item.get("tracks") is Array or item.tracks.size()!=2:return false
		var visible := false
		for i in 2:
			var t = item.tracks[i]
			if not t is Dictionary or not _allowed_keys(t,["show","path","move","rests"]) or not t.get("show") is bool:return false
			var rests = t.get("rests",0)
			if not rests is int or rests<0 or rests>255 or _all_still(rests,item.time):return false
			if not t.get("move") is int or t.move<0 or t.move>=Words.ACTIONS.size():return false
			if not t.get("path") is PackedVector2Array or t.path.size()>ROUTE_LIMIT:return false
			for p in t.path:
				if not p.is_finite() or p.x< -1 or p.x>1 or p.y<0 or p.y>1:return false
			if t.show:
				if project.cast[i].is_empty():return false
				visible = true
		if not visible:return false
	return true

func _init() -> void:
	reset()

func reset(project: Dictionary = {}, at: int = 0, who: int = 0) -> void:
	data = new_show() if project.is_empty() else project
	index = clampi(at,0,data.clips.size()-1)
	player = clampi(who,0,1)
	_choose_visible()
	history.clear()
	future.clear()
	revision += 1

func blank() -> bool:
	return data.cast[0].is_empty()

func current() -> Dictionary:
	return data.clips[index]

func track() -> Dictionary:
	return current().tracks[player]

func ready() -> bool:
	for clip in data.clips:
		for actor in clip.tracks:
			if actor.show and (not actor.path.is_empty() or actor.move!=0):return true
		for i in clip.time:
			if clip.events[i]!=0:return true
	return false

func _view() -> Array:
	return [data,index,player]

func _choose_visible() -> void:
	if not current().tracks[player].show:player = 1-player

func pick(which: int) -> void:
	index = clampi(which,0,data.clips.size()-1)
	_choose_visible()

func focus(which: int) -> bool:
	if which<0 or which>1 or data.cast[which].is_empty() or not current().tracks[which].show:return false
	player = which
	return true

func _replace(clips: Array, actors: Array, at: int, who: int, artwork: bool = false) -> bool:
	var after := {"cast":actors,"clips":clips}
	if after==data:return false
	history.append(_view())
	if history.size()>MAX_HISTORY:history.pop_front()
	# 大幅原作只留有限组换角记录，避免连续更换满纸作品占满低内存设备。
	if artwork and history.size()>14:history = history.slice(-14)
	future.clear()
	data = after
	index = at
	player = who
	_choose_visible()
	revision += 1
	return true

func undo(redo: bool = false) -> bool:
	var source := future if redo else history
	if source.is_empty():return false
	var dest := history if redo else future
	dest.append(_view())
	var previous: Array = source.pop_back()
	data = previous[0]
	index = previous[1]
	player = previous[2]
	revision += 1
	return true

func _edit() -> Dictionary:
	var c := current().duplicate()
	c.events = current().events.duplicate()
	c.tracks = [current().tracks[0].duplicate(),current().tracks[1].duplicate()]
	return c

func _change(item: Dictionary, who: int = -1, artwork: bool = false) -> bool:
	if blank():return false
	var clips: Array = data.clips.duplicate()
	clips[index] = item
	return _replace(clips,data.cast,index,player if who<0 else who,artwork)

func invite(which: int, person: Dictionary) -> bool:
	if which<0 or which>1 or (which==1 and blank()) or not _valid_art(person,Words.FRIENDS.size()):return false
	var actors: Array = data.cast.duplicate()
	var clips: Array = data.clips.duplicate()
	actors[which] = person
	var first: bool = data.cast[which].is_empty()
	for i in range(index,clips.size() if first else index+1):
		var c: Dictionary = clips[i].duplicate()
		c.tracks = c.tracks.duplicate()
		c.tracks[which] = c.tracks[which].duplicate()
		c.tracks[which].show = true
		clips[i] = c
	return _replace(clips,actors,index,which,true)

func show_actor(which: int, on: bool) -> bool:
	if which<0 or which>1 or data.cast[which].is_empty():return false
	var c := _edit()
	if not on and not c.tracks[1-which].show:return false
	c.tracks[which].show = on
	return _change(c,which if on else 1-which)

func scenery(place: Dictionary) -> bool:
	if not _valid_art(place,Words.SETS.size()):return false
	var c := _edit()
	c.place = place
	return _change(c,-1,true)

func timing(beats: int) -> bool:
	if not beats in Words.TEMPOS:return false
	# 缩短时收起尾部特效与停顿。仍要给两个纸偶各留一拍完成自己的动作。
	var c := _edit()
	c.time = beats
	for t in c.tracks:
		if _all_still(t.get("rests",0),beats):t.rests &= ~(1 << (beats-1))
	return _change(c)

static func _all_still(mask: int, beats: int) -> bool:
	var active := (1<<beats)-1
	return (mask&active)==active

func rest(who: int, beat: int) -> bool:
	if who<0 or who>1 or not current().tracks[who].show or beat<0 or beat>=current().time:return false
	var c := _edit()
	var actor: Dictionary = c.tracks[who]
	var next: int = actor.get("rests",0)^(1<<beat)
	if _all_still(next,c.time):return false
	if next==0:actor.erase("rests")
	else:actor.rests = next
	return _change(c,who)

func clear_rests() -> bool:
	var c := _edit()
	for t in c.tracks:
		if t.show:t.erase("rests")
	return _change(c)

func cue(beat: int, effect: int) -> bool:
	if beat<0 or beat>=current().time or effect<1 or effect>Words.FX.size():return false
	var c := _edit()
	c.events[beat] = 0 if c.events[beat]==effect else effect
	return _change(c)

func gesture(id: int) -> bool:
	if id<0 or id>=Words.ACTIONS.size():return false
	var c := _edit()
	c.tracks[player].move = id
	return _change(c)

func place_route(path: PackedVector2Array) -> bool:
	if path.size()>ROUTE_LIMIT:return false
	for p in path:
		if not p.is_finite() or p.x< -1 or p.x>1 or p.y<0 or p.y>1:return false
	var c := _edit()
	c.tracks[player].path = path.duplicate()
	return _change(c)

func insert(copy: bool = false, append: bool = false) -> bool:
	if blank() or data.clips.size()>=LIMIT:return false
	var clips: Array = data.clips.duplicate()
	var at := clips.size() if append else index+1
	var source: Dictionary = clips[at-1]
	var item := source.duplicate()
	if not copy:
		item.tracks = [_track(source.tracks[0].show),_track(source.tracks[1].show)]
		item.events = [0,0,0,0,0,0,0,0]
	clips.insert(at,item)
	return _replace(clips,data.cast,at,player)

func remove() -> bool:
	if data.clips.size()<=1:return false
	var clips: Array = data.clips.duplicate()
	clips.remove_at(index)
	return _replace(clips,data.cast,mini(index,clips.size()-1),player)

func shift(delta: int) -> bool:
	var target := index+delta
	if target<0 or target>=data.clips.size():return false
	var clips: Array = data.clips.duplicate()
	var temp: Dictionary = clips[target]
	clips[target] = clips[index]
	clips[index] = temp
	return _replace(clips,data.cast,target,player)

func from_point(at: int, who: int) -> Vector2:
	# 起点由前面的落脚点推得。改单段或换顺序时，后续没有写入额外的假动作。
	for i in range(at-1,-1,-1):
		var t: Dictionary = data.clips[i].tracks[who]
		if t.show and not t.path.is_empty():return t.path[-1]
	return START[who]

func route(at: int, who: int) -> PackedVector2Array:
	var points := PackedVector2Array([from_point(at,who)])
	points.append_array(data.clips[at].tracks[who].path)
	return points
