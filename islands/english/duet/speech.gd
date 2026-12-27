extends RefCounted
## 两个孩子同时落指时保留各自的整句话。分步听只增加词语示范与句间留白，不改变音高。
var hub
var parts:=false
var echo:={}
var current:=[]
var pending:=[]
var group:=""
var role:=-1
var active:=false
var gap:=0.0
var age:=0.0

func phrase(line:Array,word:Array=[]) -> Array:
	if parts and not word.is_empty():return [word,line]
	return [line]

func _speak(row:Variant) -> void:
	var key:String=row if row is String else row[0]
	role=0 if key.begins_with("bunny|") else (1 if key.begins_with("bear|") else -1)
	current=[] if row is String else row
	if not current.is_empty():
		echo={"key":key,"text":key.get_slice("|",1) if key.contains("|") else key,"zh":row[1]}
	age=0
	gap=0.0
	active=true
	hub.say(key)

func play(lines:Array,topic:String="",join:bool=false) -> void:
	if lines.is_empty():return
	if join and group==topic and active and pending.size()<4:
		pending.append_array(lines)
		return
	group=topic
	pending=lines.slice(1)
	_speak(lines[0])

func stop(clear:bool=false) -> void:
	active=false
	role=-1
	pending.clear()
	group=""
	current=[]
	if clear:hub.sequence([])

func tick(dt:float) -> bool:
	if not active:return false
	age+=dt
	if hub.speaking() or age<.4:return false
	gap+=dt
	if gap<(.56 if parts else .15):return false
	if pending.is_empty():stop()
	else:_speak(pending.pop_front())
	return true
