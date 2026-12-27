extends RefCounted
## 每个地点各自保留练习现场。已获得的邮票和当前重玩的进度分开存放。
const LETTERS := ["一", "二", "三", "口"]
const PINYIN := ["yī", "èr", "sān", "kǒu"]
const TITLES := ["清晨开窗", "风里的信", "心愿桥", "云朵的谢谢", "心愿树的回信"]
const ROOMS := ["room", "desk", "stream", "meadow", "map"]
const PHASES := ["play", "read", "choose", "trace", "say", "prize"]
const NEEDS := [1, 2, 3, 1]
const MAP_POINTS := [Vector2(197,438),Vector2(387,221),Vector2(640,410),Vector2(889,201),Vector2(1100,410)]
const DECKS := [Vector2(650,276),Vector2(650,387),Vector2(650,498)]
const WIDTHS := [418.0,288.0,512.0]
const SLOTS := [Vector2(667,220),Vector2(667,417)]
const CLIPS := [Vector2(1015,421),Vector2(1023,211)]
# 云朵正面模型的唇色分布集中在 x=651～701、y=403～439。外扩时避开眼睛和鼻子。
const MOUTH := Vector2(650,357)
const LETTER_BOX := Rect2(384,99,512,148)
const SEAL_CENTER := Vector2(806,173)
const WORDS := ["一只蝴蝶","两个夹子","三块木板","张口笑一笑"]
const JOURNAL := "user://postoffice-01.json"
const PATHS := [
	[[[470,340],[890,340]]],
	[[[521,249],[839,249]],[[470,437],[890,437]]],
	[[[513,202],[847,202]],[[547,336],[813,336]],[[464,472],[896,472]]],
	[[[522,185],[522,487]],[[522,185],[838,185],[838,487]],[[522,487],[838,487]]]
]
var save_path := JOURNAL
var marks := 0
var recent := 0
var intro_seen := false
var music := true
var sound := true
var motion := true
var voice := true
var slots: Dictionary = {}
var level := 0
var phase := "play"
var found := 0
var round_no := 0
var writing := 0
var order: Array = []
var errors := 0
var assisted := false
var results: Array = []
var gift_bits := 0
var tried_speaking := false
var saves_ok := true

func allowed(i:int) -> bool:
	return i>=0 and i<5 and (i==0 or earned(i-1))

func earned(i:int) -> bool:
	return i>=0 and i<5 and (marks & (1<<i))!=0

func next_stop() -> int:
	for i in range(5):
		if not earned(i): return i
	return 0

func count(bits:int) -> int:
	var n := 0
	for i in 4:
		if (bits & (1<<i))!=0: n+=1
	return n

func letter() -> String:
	return LETTERS[level] if level<4 else "心"

func enter(i:int,restart:=false) -> bool:
	if not allowed(i): return false
	level=i
	recent=i
	var key := str(i)
	var s:Dictionary = slots.get(key,{})
	if restart or s.get("phase","")=="prize":
		s={}
	phase=s.get("phase","play")
	found=int(s.get("found",0))
	round_no=int(s.get("round",0))
	writing=int(s.get("writing",0))
	errors=int(s.get("errors",0))
	assisted=bool(s.get("assisted",false))
	results=s.get("results",[]).duplicate(true)
	order=s.get("order",[]).duplicate()
	gift_bits=int(s.get("gifts",0))
	# 旧版 spoke 只代表点了例句，不能当作这次跟读的证据。历史邮票照常保留。
	tried_speaking=false
	if phase=="choose" and order.is_empty(): make_choices()
	checkpoint()
	return true

func checkpoint() -> void:
	slots[str(level)]={"phase":phase,"found":found,"round":round_no,"writing":writing,
		"order":order.duplicate(),"errors":errors,"assisted":assisted,"results":results.duplicate(true),
		"gifts":gift_bits,"spoke":tried_speaking}
	save()

func save() -> void:
	if save_path.is_empty(): return
	var tmp := save_path+".new"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:
		saves_ok=false
		return
	f.store_string(JSON.stringify({"version":1,"marks":marks,"recent":recent,"intro":intro_seen,
		"sound":sound,"music":music,"motion":motion,"voice":voice,"slots":slots}))
	f.flush()
	saves_ok=f.get_error()==OK
	f.close()
	if not saves_ok: return
	var path := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path) and _parse(save_path)!=null:
		DirAccess.copy_absolute(path,path+".bak")
	saves_ok=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),path)==OK
	if not saves_ok: push_warning("心愿邮局无法保存进度")

func _parse(path:String) -> Variant:
	if not FileAccess.file_exists(path): return null
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:return null
	var data=parser.data
	if not data is Dictionary or data.get("version")!=1 or not data.get("slots") is Dictionary: return null
	# JSON 数字按浮点读回，Array.has 严格比较类型，先确认是完整整数再检查连续解锁。
	if typeof(data.get("marks")) not in [TYPE_INT,TYPE_FLOAT]:return null
	if data.marks!=int(data.marks) or int(data.marks) not in [0,1,3,7,15,31]:return null
	if typeof(data.get("recent")) not in [TYPE_INT,TYPE_FLOAT]:return null
	return data

func load_book() -> void:
	if save_path.is_empty(): return
	var data=_parse(save_path)
	if data==null: data=_parse(save_path+".new")
	if data==null: data=_parse(save_path+".bak")
	if data==null: return
	marks=int(data.marks)
	recent=clampi(int(data.get("recent",0)),0,4)
	intro_seen=bool(data.get("intro",false))
	music=bool(data.get("music",true))
	voice=bool(data.get("voice",true))
	sound=bool(data.get("sound",true))
	motion=bool(data.get("motion",true))
	for i in 5:
		var s=data.slots.get(str(i))
		if _valid(s,i): slots[str(i)]=s

func _valid(s:Variant,i:int) -> bool:
	if not s is Dictionary or s.get("phase","") not in PHASES: return false
	for key in ["round","found","writing","errors","gifts"]:
		if typeof(s.get(key)) not in [TYPE_INT,TYPE_FLOAT] or s[key]<0 or s[key]!=int(s[key]): return false
	if not s.get("results") is Array or not s.get("order") is Array: return false
	if s.phase=="prize" and not earned(i): return false
	if i<4:
		if s.found>=(1<<NEEDS[i]) or s.writing>PATHS[i].size() or s.round>2: return false
		if s.phase=="trace" and s.writing==PATHS[i].size(): return false
		if s.phase=="choose" and s.round>=2: return false
	else:
		if s.gifts>15 or s.round>3 or s.phase not in ["play","choose","prize"]: return false
		if (s.phase=="play")!=(s.round<3):return false
	if s.phase=="choose":
		var target:String=LETTERS[mini(3,i)]
		if s.order.size()<2 or s.order.size()>3 or target not in s.order: return false
		for opt in s.order:
			if opt not in LETTERS or s.order.count(opt)!=1:return false
	return true

func visit(i:int) -> bool:
	if level==4 or phase!="play" or i<0 or i>=NEEDS[level] or found & (1<<i): return false
	found|=1<<i
	if count(found)==NEEDS[level]: phase="read"
	checkpoint()
	return true

func make_choices() -> void:
	var target := mini(3,level)
	var others:=LETTERS.duplicate()
	others.erase(LETTERS[target])
	others.shuffle()
	var previous:=order.find(LETTERS[target])
	order=[LETTERS[target],others[0]]
	if round_no>0 or level==4: order.append(others[1])
	order.shuffle()
	# 正确答案不固定在同一方位。
	if previous>=0 and order.find(LETTERS[target])==previous:
		order.push_back(order.pop_front())
	errors=0
	assisted=false

func practice() -> void:
	if phase!="read":return
	phase="choose"
	make_choices()
	checkpoint()

func answer(glyph:String,heard:bool) -> bool:
	if phase!="choose" or not order.has(glyph): return false
	if glyph!=LETTERS[mini(level,3)]:
		errors+=1
		checkpoint()
		return false
	results.append({"round":round_no,"mistakes":errors,"heard":heard,"assisted":assisted})
	if level==4:
		finish()
		return true
	round_no+=1
	if round_no==2: phase="trace"
	else: make_choices()
	checkpoint()
	return true

func trace_done() -> void:
	if phase!="trace":return
	writing+=1
	if writing==PATHS[level].size(): phase="say"
	checkpoint()

func gift_toggle(i:int) -> void:
	if level!=4 or phase!="play" or i<0 or i>=4:return
	gift_bits^=1<<i
	checkpoint()

func gift_check() -> int:
	if level!=4 or phase!="play": return -1
	var diff:=count(gift_bits)-round_no-1
	if diff!=0:
		errors+=1
	else:
		results.append({"round":round_no,"mistakes":errors,"assisted":assisted})
		gift_bits=0
		round_no+=1
		errors=0
		assisted=false
		if round_no==3:
			phase="choose"
			make_choices()
	checkpoint()
	return diff

func confirm_reading(recognized:int) -> bool:
	if phase!="say" or level>=4 or recognized!=level:return false
	tried_speaking=true
	finish()
	return true

func finish() -> void:
	if not (level<4 and phase=="say" and tried_speaking) and not (level==4 and phase=="choose"):return
	marks|=1<<level
	phase="prize"
	checkpoint()

func stroke(index:int) -> PackedVector2Array:
	var out:=PackedVector2Array()
	for pt in PATHS[level][index]:out.append(Vector2(pt[0],pt[1]))
	return out
