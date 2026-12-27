extends RefCounted
## 主课断点只描述下一轮和必要的词表排列。学科不读写文件，记录的归属及清理由主控负责。
const Course:=preload("res://english/content.gd")
static var _courses:={}
var at:=0
var order:=[]
var board:=[]
var _id:=""
var _mode:=""
var _base:=[]
var _shuffled:=false
var _shape:=""

func _init(lesson:Dictionary,base:Array,shuffled:bool) -> void:
	# 只接受正式课程。相同玩法的临时练习和课表外的试玩都不能占用主课断点。
	if _courses.is_empty():
		for world in Course.worlds():
			for row in world.lessons:_courses[row.id]=[row.topic,row.mode,row.targets]
	if not lesson.get("id") is String or _courses.get(lesson.id)!=[lesson.topic,lesson.mode,lesson.targets]:return
	# 目前每课 2 到 9 轮，一个数字表示一项。对话轮数取真实台词表，不取主题词数。
	if base.size()<2 or base.size()>10:return
	_id=lesson.id
	_mode=lesson.mode
	_base=base.duplicate()
	_shuffled=shuffled
	_shape=JSON.stringify([_mode,lesson.targets,_base])
	_read(lesson.get("resume"))

func _indices(items:Array) -> String:
	var digits:=""
	for token in items:digits+=str(_base.find(token))
	return digits

func key(completed:int,sequence:Array,visible:Array) -> String:
	if _id.is_empty() or completed<1 or completed>=_base.size():return ""
	var digits:="-"
	if _shuffled:digits=_indices(sequence)
	elif _mode in ["open","alpha"]:digits=_indices(sequence.slice(0,completed))
	# 放大镜每课只洗一次位置，孩子已经熟悉的朋友应当留在原处。
	var spots:=_indices(visible) if _mode=="hunt" else "-"
	var body:="e1:%s:%d:%s:%s"%[_id,completed,digits,spots]
	# 校验值作为定长字符串随键保存，不依赖 JSON 数字的精度。
	return body+":%010d"%((body+_shape).hash())

func _decode(digits:String,count:int) -> Array:
	if digits.length()!=count:return []
	var result:=[]
	for i in count:
		var slot:=digits.unicode_at(i)-48
		if slot<0 or slot>=_base.size() or _base[slot] in result:return []
		result.append(_base[slot])
	return result

func _sequence(digits:String,completed:int) -> Array:
	if _shuffled:return _decode(digits,_base.size())
	var restored:=_base.duplicate()
	if _mode in ["open","alpha"]:
		# 自选课允许先点任意未开启的物件。重建当时的交换顺序，不对旧题做任何交互。
		var picked:=_decode(digits,completed)
		if picked.is_empty():return []
		for i in completed:
			var slot:=restored.find(picked[i])
			restored[slot]=restored[i]
			restored[i]=picked[i]
	return restored

func _read(record) -> void:
	if not record is Dictionary or record.size()!=3:return
	if typeof(record.get("at"))!=TYPE_INT or typeof(record.get("total"))!=TYPE_INT:return
	if record.total!=_base.size() or record.at<1 or record.at>=record.total:return
	if not record.get("key") is String or record.key.length()>140:return
	var parts:PackedStringArray=record.key.split(":")
	if parts.size()!=6:return
	var sequence:=_sequence(parts[3],record.at)
	if sequence.is_empty():return
	var spots:=[]
	if _mode=="hunt":
		spots=_decode(parts[4],_base.size())
		if spots.is_empty():return
	# 按当前课表重新生成完整键，拒绝跨课、旧版本、步数不一致或内容残缺的记录。
	if key(record.at,sequence,spots)!=record.key:return
	at=record.at
	order=sequence
	board=spots
