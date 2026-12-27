extends "res://english/progress_file.gd"
## 同岛情境留痕与薄弱词重逢记忆。独立存于 island_story.json，绝不改动 listening.json 结构。
## 损坏、截断或超限时静默回退为空状态，绝不影响主课星星、书签与既有听词记录。
const Course:=preload("res://english/content.gd")

const MAX_BYTES:=65536
const MAX_STRUGGLED:=9
const STAGE_TOPICS:={
	"clothes":["hat","shirt","shoes","scarf","coat","socks"],
	"cafe":["milk","water","juice","bread","egg","cake"],
	"fruit":["apple","banana","pear","orange","strawberry","grapes"],
	"garden":["tree","flower","leaf","bee","butterfly","snail"],
	"weather":["sunny","rainy","snowy","windy","cloudy","rainbow"],
}
const STAGE_LIMITS:={
	"clothes":4,
	"cafe":4,
	"fruit":4,
	"garden":4,
	"weather":2,
}

static var _topic_words:Dictionary={}
var keepsakes:Dictionary={}
var struggled:Dictionary={}

func _init() -> void:
	filename="user://english/island_story.json"

static func _allowed_words(topic:String) -> Array:
	if _topic_words.is_empty():
		for world in Course.worlds():
			var seen:Dictionary={}
			var list:Array=[]
			for lesson in world.lessons:
				for token in lesson.targets:
					if not seen.has(token):
						seen[token]=true
						list.append(token)
			_topic_words[String(world.id)]=list
	return _topic_words.get(topic,[])

# 覆写候选读取，增加单文件字节上限防护，防止异常超限文件拖慢或阻塞进入课堂。
func _candidates() -> Dictionary:
	_unreadable=false
	var records:={}
	for suffix in ["",".new",".old"]:
		var path:String=filename+suffix
		if not FileAccess.file_exists(path):continue
		var file:=FileAccess.open(path,FileAccess.READ)
		if file==null:
			_unreadable=true
			continue
		if file.get_length()>MAX_BYTES:
			file.close()
			continue
		var text:=file.get_as_text()
		file.close()
		var json:=JSON.new()
		if json.parse(text)!=OK or not json.data is Dictionary:continue
		var data:Dictionary=json.data
		if typeof(data.get("version")) in [TYPE_INT,TYPE_FLOAT] and data.version>VERSION:
			read_only=true
			break
		if _valid(data):records[suffix]=data
	return records

func _valid(data:Dictionary) -> bool:
	var version=data.get("version",VERSION)
	if typeof(version) not in [TYPE_INT,TYPE_FLOAT] or int(version)!=VERSION:return false
	return data.get("keepsakes") is Dictionary or data.get("struggled") is Dictionary

func _clone_map(source:Dictionary) -> Dictionary:
	var out:Dictionary={}
	for k in source:
		var arr:Array=source[k]
		if not arr.is_empty():out[k]=arr.duplicate()
	return out

func _record() -> Dictionary:
	return {
		"version":VERSION,
		"keepsakes":_clone_map(keepsakes),
		"struggled":_clone_map(struggled),
	}

func _sanitize_list(raw,allowed:Array,limit:int) -> Array:
	if not raw is Array or allowed.is_empty() or limit<=0:return []
	var cleaned:Array=[]
	for item in raw:
		if not item is String:continue
		var token:String=item
		if token not in allowed:continue
		cleaned.erase(token)
		cleaned.append(token)
	if cleaned.size()>limit:
		cleaned=cleaned.slice(cleaned.size()-limit)
	return cleaned

func _restore(raw:Dictionary) -> void:
	keepsakes.clear()
	struggled.clear()
	var raw_keeps=raw.get("keepsakes")
	if raw_keeps is Dictionary:
		for topic in STAGE_TOPICS:
			if not raw_keeps.has(topic):continue
			var cleaned:=_sanitize_list(raw_keeps[topic],STAGE_TOPICS[topic],int(STAGE_LIMITS[topic]))
			if not cleaned.is_empty():keepsakes[topic]=cleaned
	var raw_weak=raw.get("struggled")
	if raw_weak is Dictionary:
		for topic in raw_weak:
			if not topic is String:continue
			var allowed:=_allowed_words(topic)
			if allowed.is_empty():continue
			var cleaned:=_sanitize_list(raw_weak[topic],allowed,MAX_STRUGGLED)
			if not cleaned.is_empty():struggled[topic]=cleaned

func remember_keepsake(topic:String,token:String) -> void:
	if not STAGE_TOPICS.has(topic):return
	if token not in STAGE_TOPICS[topic]:return
	var list:Array=keepsakes.get(topic,[]).duplicate()
	var before:=list.duplicate()
	list.erase(token)
	list.append(token)
	var limit:int=int(STAGE_LIMITS[topic])
	if list.size()>limit:list=list.slice(list.size()-limit)
	if list==before:return
	keepsakes[topic]=list
	dirty=true

func stage_items(topic:String,limit:int=3,exclude:Array=[]) -> Array:
	if limit<=0 or not keepsakes.has(topic):return []
	var filtered:Array=[]
	for token in keepsakes[topic]:
		if token not in exclude:filtered.append(token)
	if filtered.size()>limit:filtered=filtered.slice(filtered.size()-limit)
	return filtered

func mark_struggled(topic:String,token:String) -> void:
	if token not in _allowed_words(topic):return
	var list:Array=struggled.get(topic,[]).duplicate()
	var before:=list.duplicate()
	list.erase(token)
	list.append(token)
	if list.size()>MAX_STRUGGLED:list=list.slice(list.size()-MAX_STRUGGLED)
	if list==before:return
	struggled[topic]=list
	dirty=true

func clear_struggled(topic:String,token:String) -> void:
	if not struggled.has(topic):return
	var list:Array=struggled[topic].duplicate()
	if token not in list:return
	list.erase(token)
	if list.is_empty():struggled.erase(topic)
	else:struggled[topic]=list
	dirty=true

func has_struggled(topic:String,token:String) -> bool:
	return struggled.has(topic) and token in struggled[topic]

# 阶梯编排：熟词置首题破冰，薄弱词（level == 0，曾求助/误选优先）入第 2~3 题黄金注意窗口；
# 绝不增减题数或改动词集，全新无记录时保持原有随机顺序。
func arrange_lesson(topic:String,shuffled_order:Array,marks:Dictionary) -> Array:
	if shuffled_order.size()<=1 or marks.is_empty():return shuffled_order.duplicate()
	var familiar:Array=[]
	var struggled_zero:Array=[]
	var other_zero:Array=[]
	var fresh:Array=[]
	for token in shuffled_order:
		if marks.has(token) and marks[token] is Array and not marks[token].is_empty():
			var level:int=int(marks[token][0])
			if level>=1:familiar.append(token)
			elif has_struggled(topic,token):struggled_zero.append(token)
			else:other_zero.append(token)
		else:
			fresh.append(token)
	var revisit:Array=struggled_zero+other_zero
	if familiar.is_empty() and revisit.is_empty():return shuffled_order.duplicate()
	# 熟词中按掌握层级从高到低稳定排序（保留同级随机顺序），优先挑最稳的熟词作第 1 题破冰。
	var stable_familiar:Array=[]
	for token in familiar:
		var lv:int=int(marks[token][0])
		var inserted:=false
		for i in stable_familiar.size():
			if lv>int(marks[stable_familiar[i]][0]):
				stable_familiar.insert(i,token)
				inserted=true
				break
		if not inserted:stable_familiar.append(token)
	var arranged:Array=[]
	var placed:Dictionary={}
	var first_pick:String=""
	if not stable_familiar.is_empty():first_pick=stable_familiar[0]
	elif not fresh.is_empty():first_pick=fresh[0]
	elif not revisit.is_empty():first_pick=revisit[0]
	if not first_pick.is_empty():
		arranged.append(first_pick)
		placed[first_pick]=true
	# 第 2~3 题（索引 1~2）黄金注意窗口优先放入薄弱词（最多 2 题，曾求助/误选词最靠前）。
	var window_count:=0
	for token in revisit:
		if placed.has(token):continue
		arranged.append(token)
		placed[token]=true
		window_count+=1
		if window_count>=2:break
	# 剩余题位保留原有洗牌后的自然混合顺序，避免后半程机械堆叠。
	for token in shuffled_order:
		if not placed.has(token):
			arranged.append(token)
			placed[token]=true
	return arranged
