extends RefCounted
## 每一颗星记住的是这节课的小发现。只按课程编号选台词，不分析画作和儿童声音。
var lines:Dictionary={}
var primary:=""
var translation:=""
var remaining:=0.0
var selected:=""

func setup(subject:String) -> void:
	var path:="res://"+subject+"/reflections.json"
	if FileAccess.file_exists(path):
		var source=JSON.parse_string(FileAccess.get_file_as_string(path))
		if source is Dictionary:lines=source

static func unpack(raw) -> Array:
	if raw is String and not raw.is_empty():return [raw,""]
	if raw is Array and raw.size()==2 and raw[0] is String and raw[1] is String:
		return [raw[0],raw[1]]
	return ["",""]

func read(id:String) -> bool:
	var pair:=unpack(lines.get(id))
	reset()
	if pair[0].is_empty():return false
	selected=id
	primary=pair[0]
	translation=pair[1]
	remaining=clampf(1.8+primary.length()*(.18 if translation.is_empty() else .11),4.6,7.0)
	return true

func reset() -> void:
	primary=""
	translation=""
	remaining=0
	selected=""

func tick(dt:float,speaking:bool) -> void:
	if remaining<=0:return
	remaining=maxf(.7 if speaking else 0,remaining-dt)
	if remaining<=0:reset()
