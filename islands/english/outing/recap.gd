extends RefCounted
## 复听按上一次真实走过的线索顺序还原。只读原有台词，不再发章，也不会改写街道上的物件。
const Trail:=preload("res://english/outing/trail.gd")
const Tales:=preload("res://english/outing/lines.gd")
const CENTER:=Vector2(640,354)
const DOUBLE:=[Vector2(466,354),Vector2(814,354)]
const LENGTH:=7
var index:=0
var cards:=[]
var autoplay:=false
var quiet:=0.0
var ever_spoke:=false

func open(t) -> void:
	index=0
	cards.clear()
	var first:Dictionary=t.intro()
	_add(first,[first.key.get_slice("|",0)])
	var scene:=Trail.new()
	for rank in 5:
		scene.begin(t.island,t.path,rank,t.layout)
		var step:=scene.wanted()
		var obj:=scene.word_at(scene.focus())
		var things:=[obj]
		match scene.verb():
			"pair","pour":things.append(scene.word_at(scene.partner()))
			"give":
				if step[2]=="shells":things=[scene.shells,obj]
				elif step[2] in ["letters","sail","sky"]:things=[obj]
				elif scene.pocket.size()==2:things=scene.pocket.duplicate()
				else:things=[scene.pocket[0],obj]
			"letter":things=[step[2],obj]
			"ride","post":things.append("letter")
			"open","hop","sweep":
				if step[2] is String and obj!=step[2]:things.append(step[2])
			"tint":
				if scene.pigments.size()>0:things=[scene.pigments[0],obj]
		_add(scene.phrase(),things)
	_add(t.ending(),[t.trophy])

func _add(line:Dictionary,items:Array) -> void:
	cards.append({"line":line,"items":items,"actor":line.key.get_slice("|",0)})

func choose(next:int,automatic:bool) -> void:
	index=posmod(next,cards.size())
	autoplay=automatic
	quiet=0
	ever_spoke=false

func line() -> Dictionary:
	return cards[index].line

func items() -> Array:
	return cards[index].items

func at(i:int) -> Vector2:
	return CENTER if items().size()==1 else DOUBLE[i]

func piece_at(point:Vector2) -> int:
	for i in items().size():
		var diff:=point-at(i)
		if absf(diff.x)<152 and diff.y>=-141 and diff.y<=215:return i
	return -1

static func marker(i:int) -> Vector2:
	return Vector2(640+(i-3)*141,646)

static func button(p:Vector2) -> int:
	for i in LENGTH:
		if marker(i).distance_to(p)<=60:return i
	return -1

func advance(dt:float,spoken:bool,held:bool) -> bool:
	if not autoplay or held:return false
	if spoken:
		ever_spoke=true
		quiet=0
		return false
	quiet+=dt
	# 没有声音时也保留整张卡的阅读时间。正常播放以主控报告的真实结束时间为准。
	if quiet<(0.88 if ever_spoke else 4.1):return false
	if index==cards.size()-1:
		autoplay=false
		return false
	return true
