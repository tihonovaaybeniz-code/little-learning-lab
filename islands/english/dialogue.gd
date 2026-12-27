extends RefCounted
## 一条路径只保留孩子选择的分支编号。语音、道具和字幕每次从场景表解析，改台词不会污染旧存档。
const Town:=preload("res://english/conversations.gd")
var scene:Array
var questions:Array
var route:Array=[]
var trail:Array=[]
var current:=0
var cast:=""
var max_turns:=0

func reset(index:int) -> void:
	scene=Town.SCENES[index]
	questions=scene[5]
	current=0
	cast=scene[4]
	trail.clear()
	route.clear()
	max_turns=_depth(0)

func _depth(id:int) -> int:
	var longest:=0
	for option in questions[id].slice(3):
		if option[3]>id and option[3]<questions.size():
			longest=maxi(longest,1+_depth(option[3]))
	return longest

func restore(index:int,choices:Array) -> bool:
	reset(index)
	for item in choices:
		if typeof(item) not in [TYPE_FLOAT,TYPE_INT] or int(item)!=item or not select(int(item)):
			reset(index)
			return false
	return true

func node() -> Array:
	return questions[current]

func complete() -> bool:
	return node().size()==3

func select(answer:int) -> bool:
	if complete() or answer<0 or answer>=node().size()-3:return false
	var next:int=node()[3+answer][3]
	if next<=current or next>=questions.size():return false
	trail.append(current)
	route.append(answer)
	current=next
	return true

func rewind() -> bool:
	if trail.is_empty():return false
	current=trail.pop_back()
	route.pop_back()
	return true

func line(answer:int=-1) -> Dictionary:
	return _line(current,answer)

func _line(id:int,answer:int) -> Dictionary:
	var row:Array=questions[id] if answer<0 else questions[id][3+answer]
	return {"role":Town.role(scene,answer>=0),"key":Town.line_key(scene,row[1],answer>=0),
		"item":row[0],"text":row[1],"zh":row[2],"node":id,"choice":answer}

func transcript() -> Array:
	var lines:=[]
	for i in route.size():
		var id:int=trail[i]
		lines.append(_line(id,-1))
		lines.append(_line(id,route[i]))
	lines.append(line())
	return lines

func items() -> Array:
	var sequence:=[]
	for i in route.size():
		sequence.append(questions[trail[i]][route[i]+3][0])
	return sequence
