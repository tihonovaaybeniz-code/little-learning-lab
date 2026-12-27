extends Node2D

## 草稿和已落笔的画层分开，拖动时只需重绘当前一笔。
const Imprint = preload("res://common/tales/imprint.gd")
const Pigment = preload("res://paint/pigment.gd")
const Sheet = preload("res://paint/sheet.gd")
const Marks = preload("res://paint/tales/marks.gd")
var sheet
var pictures := []
var stamps := {}
var paper_side := 0
var backing:Imprint

# 跟手的一笔始终画在独立预览上。落下较多图章或线条后才保留这一面的已画内容。
func refresh() -> void:
	if backing!=null:
		backing.refresh()
		return
	if is_inside_tree() and _dense():
		backing=Imprint.new()
		var area:=Imprint.AREA
		if paper_side>0:area=area.intersection(sheet.joint.grow(18))
		backing.install(self,area,_ink)
	queue_redraw()

func _dense() -> bool:
	var n:=0
	for picture in pictures:
		for line in picture.strokes:
			if paper_side==0 or sheet.carries_line(line)==(paper_side>0):n+=1
			if n>=8:return true
		for item in picture.marks:
			if paper_side==0 or sheet.carries(item[1],item[2]*1.1)==(paper_side>0):n+=2
			if n>=8:return true
	return false

func _draw() -> void:
	if backing==null:_ink(self)

func _ink(canvas:Node2D) -> void:
	for picture in pictures:
		for line in picture.strokes:
			if paper_side==0 or sheet.carries_line(line)==(paper_side>0):_brush(canvas,line)
		for item in picture.marks:
			if paper_side!=0 and sheet.carries(item[1],item[2]*1.1)!=(paper_side>0):continue
			var key: String=item[0]+str(item[3])
			if not stamps.has(key):
				var mark := Marks.new()
				mark.build(item[0],sheet.palette[item[3]],item[3])
				stamps[key]=mark
			canvas.draw_set_transform(item[1],item[4],Vector2.ONE*item[2]/24.0)
			Pigment.plot(canvas,stamps[key])
		if not picture.marks.is_empty():canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _brush(canvas:Node2D,m: Dictionary) -> void:
	var points: PackedVector2Array=m.points
	var w: float=m.width
	var c: Color=m.color
	match m.tool:
		"tube":
			Pigment.stroke(canvas,points,c.darkened(.33),w+5)
			Pigment.stroke(canvas,points,c,w)
			Pigment.stroke(canvas,points,c.lightened(.55),w*.44)
		"beam":
			Pigment.stroke(canvas,points,Color(c,.20),w*1.72)
			Pigment.stroke(canvas,points,Color(c,.67),w)
			Pigment.stroke(canvas,points,c.lightened(.57),w*.32)
		"rainbow":
			var colors := [c,Sheet.GOLD,Sheet.LIME,Sheet.SKY,Sheet.PURPLE]
			for i in colors.size():
				var offset := Vector2(0,(i-2)*w*.24)
				var line := PackedVector2Array()
				for p in points:line.append(p+offset)
				Pigment.stroke(canvas,line,colors[i],w*.29)
		"twig":
			Pigment.stroke(canvas,points,c.darkened(.31),w+3)
			Pigment.stroke(canvas,points,c,w)
			Pigment.stroke(canvas,points,c.lightened(.31),w*.28)
		_:
			# 颜色渐变和高光沿线采样。极长乱画只缩减纹理，原始线条继续保留。
			var length := 0.0
			for i in range(1,points.size()):length+=points[i].distance_to(points[i-1])
			if length>3000:Pigment.stroke(canvas,points,c,w)
			else:Pigment.paint(canvas,m)
