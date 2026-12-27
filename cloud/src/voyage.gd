extends RefCounted
## 一次冒险只推进一条时间线。重读故事使用临时副本，邮票由连续首通数推导。

const REGIONS = [[1,5],[6,9],[10,16],[17,20],[21,26]]
const TITLES = ["花瓣车站","蜜糖小镇","风信花园","星灯书屋","月牙舞厅"]
const OUTFITS = [0,0,4,9,16,23]
const HATS = [0,0,3,10,18]
const CHAPTER_ENDS = [2,5,9,12,16,20,23,26]
const PHASES = ["story","dress","seek","request","reply","play","gift","stamp"]

var all: Array
var words: Dictionary
var data: Dictionary
var live: Dictionary
var settings: Dictionary
var preview: Dictionary = {}
var replay := false
var entry := 0
var prefix := ""
var serial := 0
var needs_break := false
var saved := true

func start(file := "user://flowers_v1") -> void:
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://levels/journey.json"))
	all = book.episodes
	words = book.extras
	prefix = file
	serial = 0
	saved = true
	preview.clear()
	data = {"done":0,"inbox":0,"rest_pending":false,"live":_first(1,[0,0,0,0]),
		"prefs":{"voice":true,"calm":true,"effects":true,"level":0,"interval":2}, "postcards":[]}
	if not prefix.is_empty():
		# 保留前一份有效快照。若应用在写入中被系统回收，另一份仍可恢复。
		for suffix in [".a",".b"]:
			var disk := _load_snapshot(prefix+suffix)
			if not disk.is_empty() and int(disk.serial) > serial:
				serial = int(disk.serial)
				data = disk.save
	live = data.live
	settings = data.prefs
	replay = false
	needs_break = data.get("rest_pending",false)

func _first(id: int, look: Array) -> Dictionary:
	return {"ep":id,"phase":"story","clothes":look.duplicate(),"sub":0,"work":{},
		"watched":false,"seed":randi_range(300,999999),"visit":0}

func _load_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK: return {}
	var envelope = parser.data
	if not (envelope is Dictionary) or not (envelope.get("payload") is String): return {}
	var raw: String = envelope.payload
	if raw.sha256_text()!=envelope.get("hash"): return {}
	if parser.parse(raw)!=OK: return {}
	var doc = parser.data
	if not (doc is Dictionary) or doc.get("version")!=1: return {}
	var s = doc.get("save")
	if not (s is Dictionary) or not (s.get("live") is Dictionary) or not (s.get("prefs") is Dictionary): return {}
	var l = s.live
	if not (l.get("phase") in PHASES) or not (l.get("clothes") is Array) or l.clothes.size()!=4: return {}
	var d := int(s.get("done",-2))
	if d<0 or d>26 or int(l.get("ep",0))!= (d if l.phase=="stamp" else d+1): return {}
	if int(l.ep)<1 or int(l.ep)>26: return {}
	if l.phase not in all[int(l.ep)-1].route:return {}
	if not (s.get("postcards") is Array) or s.postcards.size()!=d:return {}
	for i in s.postcards.size():
		var card=s.postcards[i]
		if not card is Dictionary or int(card.get("ep",0))!=i+1:return {}
		if not card.get("clothes") is Array or card.clothes.size()!=4:return {}
		for n in 4:
			card.clothes[n]=clampi(int(card.clothes[n]),0,[5,4,3,1][n])
	for key in ["voice","calm"]:
		if not s.prefs.get(key) is bool:return {}
	s.prefs["effects"] = s.prefs.get("effects", true) == true
	if not l.get("watched") is bool or not l.get("work") is Dictionary:return {}
	s.rest_pending=s.get("rest_pending",false)==true
	for i in range(4):
		l.clothes[i] = clampi(int(l.clothes[i]),0,[5,4,3,1][i])
	for k in ["ep","sub","seed","visit"]: l[k] = int(l.get(k,0))
	s.done = d
	s.inbox = int(s.get("inbox",0))
	s.prefs.level = clampi(int(s.prefs.get("level",0)),0,1)
	s.prefs.interval = clampi(int(s.prefs.get("interval",2)),0,3)
	return doc

func save() -> void:
	if prefix.is_empty(): return
	var token := serial+1
	var payload := JSON.stringify({"version":1,"serial":token,"save":data})
	var path := prefix+(".a" if token%2 else ".b")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		saved = false
		return
	f.store_string(JSON.stringify({"hash":payload.sha256_text(),"payload":payload}))
	f.flush()
	saved = f.get_error()==OK
	f.close()
	if saved: serial = token

func preview_episode(id:int,wing:bool,advanced:bool,initial:String) -> void:
	# 只能在独立的临时会话中建立前置条件。
	if not prefix.is_empty() or id<1 or id>all.size():return
	data.done=id-1
	data.inbox=0
	data.postcards=[]
	for i in id-1:
		data.postcards.append({"ep":i+1,"clothes":[0,0,0,0]})
	live=_first(id,[0,0,0,1 if wing else 0])
	if initial in current().route and initial!="stamp":live.phase=initial
	data.live=live
	settings.level=1 if advanced else 0

func chapter(id: int) -> int:
	for idx in REGIONS.size():
		if id<=REGIONS[idx][1]: return idx
	return 4

func pages() -> int:
	return CHAPTER_ENDS.filter(func(n):return n <= data.done).size()

func current() -> Dictionary:
	return all[int(live.ep)-1]

func hint() -> Dictionary:
	return current().games[int(live.clothes[3])]

func can_open(id: int) -> bool:
	return id>=1 and id<=mini(26,data.done+1)

func open(id: int) -> bool:
	if not can_open(id): return false
	leave_replay()
	if id <= data.done:
		replay = true
		live = _first(id,data.live.clothes)
	elif data.live.phase=="stamp":
		_next()
		needs_break = false
	return true

func leave_replay() -> void:
	live = data.live
	replay = false
	preview.clear()

func _next() -> void:
	if data.done>=26: return
	live = _first(int(data.done)+1,data.live.clothes)
	data.live = live
	data.rest_pending=false
	save()

func after_stamp() -> String:
	if live.phase!="stamp": return ""
	if replay:
		leave_replay()
		return "map"
	if data.done==26:
		return "gallery"
	_next()
	if needs_break:
		needs_break = false
		return "rest"
	return "story"

func mark_movie() -> void:
	live.watched = true
	save()

func begin_try() -> void:
	preview = {"look":live.clothes.duplicate()}

func available(category: int, index: int) -> bool:
	if index<0 or category<0 or category>3: return false
	var unlock: Array = [OUTFITS,HATS,[0,0,0,0],[0,0]][category]
	return index<unlock.size() and data.done>=unlock[index]

func change(category: int, index: int) -> bool:
	if preview.is_empty() or not available(category,index): return false
	preview.look[category] = index
	return true

func commit_try() -> void:
	if preview.is_empty(): return
	var was_charm: int = live.clothes[3]
	live.clothes = preview.look.duplicate()
	if live.phase=="play" and was_charm!=live.clothes[3]: _switch_branch(was_charm)
	preview.clear()
	save()

func badge(mode: int) -> void:
	if mode not in [0,1] or live.clothes[3]==mode: return
	if live.phase=="play": _switch_branch(live.clothes[3])
	live.clothes[3]=mode
	save()

func _switch_branch(old_mode:int) -> void:
	# 两枚胸针各自保留本题进度。切回后保留已经拼好的块，上一段剧情不受影响。
	var paths:Dictionary=live.get("branches",{})
	paths[str(old_mode)]=live.work.duplicate(true)
	live.work=paths.get(str(1-old_mode),{}).duplicate(true)
	live.branches=paths

func toggle_level() -> void:
	settings.level = 1-int(settings.level)
	# 只重建当前小题。接回角色、回应、变身、领奖等已落盘步骤不回退。
	for s in ([live,data.live] if replay else [live]):
		if s.phase in ["play","gift","seek"]:
			s.erase("branches")
			# 冲水、擦干和最后揭示的实物不因候选数变化而消失。
			if not (s.work.has("sequence") or s.work.has("revealed") or s.work.has("blossom")):s.work={}
	save()

func part(work: Dictionary) -> void:
	live.work = work.duplicate(true)
	if not replay: save()

func _to(dest: String) -> void:
	live.phase=dest
	live.sub=0
	live.erase("branches")
	live.work={}
	save()

func step(from: String) -> bool:
	# 每一集只允许沿自己的步骤前进。迟到的回调不能连跳两步，也不能二次盖章。
	if live.phase!=from or from=="stamp": return false
	var route:Array=current().route
	var n:=route.find(from)
	if n<0 or n+1>=route.size(): return false
	var dest:String=route[n+1]
	if dest=="stamp" and not replay:
		if int(live.ep)!=data.done+1: return false
		data.done=live.ep
		data.postcards.append({"ep":live.ep,"clothes":live.clothes.duplicate()})
		data.inbox=int(data.inbox)+1
		needs_break=settings.interval>0 and data.inbox>=settings.interval and data.done<26
		data.rest_pending=needs_break
		if needs_break:data.inbox=0
	_to(dest)
	return true

func contact_state(id: int) -> String:
	# 只追踪第十三封信里外出的三位伙伴。同一位出现在不同邮票上，状态仍要一致。
	if id>data.done or id<1:return "pending"
	if data.done<13 or data.done>=20 or id>=13:return "home"
	var friend:String=all[id-1].friend
	var opening=maxi(data.done,data.live.ep)
	match friend:
		"bird":
			if opening>=20:return "help"
			return "news" if data.done>=14 else "away"
		"frog":return "help" if opening>=15 else "away"
		"fox":
			if opening>=19:return "help"
			return "news" if data.done>=17 else "away"
	return "home"

func look_at(ep: int) -> Array:
	if ep>=1 and ep<=data.postcards.size():
		return data.postcards[ep-1].clothes.duplicate()
	return live.clothes.duplicate()
