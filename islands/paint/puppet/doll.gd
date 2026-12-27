extends Node2D
## 每幅手绘图只在选角时构建一次。移动时整块纸绕轴转动，动作由两节木臂与鞋腿单独完成。
const Craft = preload("res://paint/puppet/craft.gd")
const Pigment = preload("res://paint/pigment.gd")
const Sheet = preload("res://paint/sheet.gd")
const Motion = preload("res://paint/puppet/motion.gd")

class Cutout extends Node2D:
	var figure := Craft.new()
	var quick := false
	var current: Dictionary = {}
	func wear(art: Dictionary, preview: bool = false) -> void:
		if current==art and quick==preview:return
		current = art
		quick = preview
		figure.prepare_actor(art)
		queue_redraw()
	func _draw() -> void:
		Pigment.plot(self,figure)
		if figure.marks.is_empty():return
		draw_set_transform(figure.offset,0.0,Vector2.ONE*figure.zoom)
		for m in figure.marks:Pigment.paint(self,m,quick)
		draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

class Collars extends Node2D:
	var buttons := Craft.new()
	func _init() -> void:
		for side in [-1,1]:
			buttons.rivet(Vector2(side*32,14))
	func _draw() -> void:
		Pigment.plot(self,buttons)

var piece := Cutout.new()
var studs := Collars.new()
var pose: Dictionary = {}
var color := Craft.SALMON
var number := 0
var current_art: Dictionary = {}

func build(which: int) -> void:
	number = which
	color = Craft.SALMON if which==0 else Craft.AQUA
	add_child(piece)
	add_child(studs)
	visible = false

func set_actor(art: Dictionary) -> void:
	if current_art==art:return
	current_art = art
	piece.wear(art)
	if art.is_empty():visible = false

func set_pose(info: Dictionary, shown: bool) -> void:
	visible = shown and not current_art.is_empty()
	if not visible:return
	pose = info
	position = info.center
	scale = Vector2.ONE*info.k
	piece.rotation = info.lean
	studs.rotation = info.lean
	queue_redraw()

func _draw() -> void:
	if pose.is_empty():return
	# 操纵线向舞台上方的同一横杆汇合，旋转时线结跟随木偶肩膀。
	var top: float = (155.0-pose.center.y)/pose.k
	var bar := PackedVector2Array([Vector2(-38,top),Vector2(38,top)])
	Pigment.stroke(self,bar,Sheet.EARTH,8.0)
	Pigment.stroke(self,bar,Sheet.HONEY,4.0)
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var pin := Vector2(31*side,top)
		var arm: PackedVector2Array = pose.arms[i]
		var leg: PackedVector2Array = pose.legs[i]
		draw_line(pin,arm[0],Color("#775153aa"),2.3,true)
		draw_line(pin,arm[2],Color("#654a597e"),1.9,true)
		draw_line(pin+Vector2.RIGHT,arm[2]+Vector2.RIGHT,Color("#ffffeacf"),1.0,true)
		Pigment.dot(self,pin,4.3,Sheet.GOLD)
		_bone(leg,13.0)
		var shoe := leg[-1]
		var ankle := PackedVector2Array([shoe-Vector2(side*3,0),shoe+Vector2(side*10,1)])
		Pigment.stroke(self,ankle,Sheet.INK,17.0)
		Pigment.stroke(self,ankle,color,13.0)
		Pigment.dot(self,shoe+Vector2(side*6,-2),3.1,Sheet.PEARL,false)
		_bone(arm,11.0)
		var hand := arm[-1]
		Pigment.dot(self,hand,11.8,Sheet.HONEY,false)
		Pigment.dot(self,hand,10.3,Sheet.PEARL)
		Pigment.dot(self,hand+Vector2(-6.7*side,-6.0),4.9,Sheet.PEARL,false)

func _bone(points: PackedVector2Array, width: float) -> void:
	Pigment.stroke(self,points,Craft.DEEP,width+3.0)
	Pigment.stroke(self,points,color,width)
	Pigment.dot(self,points[1],width*0.63,Sheet.HONEY,false)
	Pigment.dot(self,points[1],width*0.47,Sheet.GOLD)
	draw_line(points[1]-Vector2(1.4,-1.4),points[1]+Vector2(1.4,-1.4),Sheet.EARTH,1.5,true)
