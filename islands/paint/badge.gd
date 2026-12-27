extends RefCounted

const Folios = preload("res://paint/folios.gd")
const Sheet = preload("res://paint/sheet.gd")
const Pigment = preload("res://paint/pigment.gd")
const Session = preload("res://paint/session.gd")

var saved: Dictionary = {}

func draw(canvas, lesson: Dictionary, center: Vector2, size: float) -> void:
	if size<=0.0:return
	var key: String = lesson.id
	if not saved.has(key):
		if saved.size()>=24:saved.clear()
		saved[key] = _compose(key)
	var pic: Dictionary = saved[key]
	if pic.dark:canvas.draw_circle(center,size*0.465,Sheet.NAVY,true,-1,true)
	var scale_by: float = size*0.432/maxf(1.0,pic.radius)
	canvas.draw_set_transform(center-pic.pivot*scale_by,0.0,Vector2.ONE*scale_by)
	for op in pic.ops:
		match op.kind:
			"poly":
				canvas.draw_colored_polygon(op.p,op.c)
			"cap":
				canvas.draw_circle(op.p,op.r,op.c,true,-1,true)
			"pen":
				Pigment.stroke(canvas,op.p,op.c,op.w)
	canvas.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _compose(key: String) -> Dictionary:
	# 只保留大色块与示范笔迹，剔除贴纸高光、投影和过密采样。每岛六课共用缓存。
	var page = Folios.page(key)
	var ops := []
	var dark: bool = page.scenery in ["night","deep"]
	var studio: bool = not page.steps.is_empty() and page.steps[0].kind=="create"
	if not studio:
		for op in page.art:
			match op.kind:
				"shape":
					if op.tones[0].a<0.38:continue
					var a: Color = op.tones[0]
					var b: Color = op.tones[op.tones.size()>>1]
					ops.append({"kind":"poly","p":op.poly,"c":a.lerp(b,0.5).darkened(0.03)})
					if op.width>=4.0:_pen(ops,op.path,op.color,8.0)
				"line":
					if op.width>=4.0:_pen(ops,op.path,op.color,maxf(op.width,8.0))
				"bead":
					if op.radius>=7.5 and op.color.a>=0.4:
						ops.append({"kind":"cap","p":op.p,"c":op.color,"r":op.radius})
	var si := 0
	for step in page.steps:
		# 连环画图标放大关键一格，地图上也能看清主题。
		if step.get("strict_zone",false) and si!=1:
			si += 1
			continue
		var tone: Color = step.color
		if not dark and tone.get_luminance()>0.80:tone = Sheet.ORANGE
		if not dark:tone = tone.darkened(0.08)
		for line in step.paths:
			var p: PackedVector2Array = line
			if p.size()==1:
				ops.append({"kind":"cap","p":p[0],"c":tone,"r":maxf(15.0,step.width*0.52)})
			else:
				if studio and p.size()>=4 and p[0].distance_to(p[-1])<12.0:
					var polygon := p.slice(0,-1)
					if not Geometry2D.triangulate_polygon(polygon).is_empty():
						ops.append({"kind":"poly","p":polygon,"c":tone.lightened(0.48)})
				_pen(ops,p,tone,maxf(18.0,step.width))
			if page.mirror:
				var extra := PackedVector2Array()
				for q in p:extra.append(Session.flip(q))
				_pen(ops,extra,tone,maxf(18.0,step.width))
		si += 1
	if ops.is_empty():
		for i in 5:
			ops.append({"kind":"cap","p":Vector2.from_angle(i*TAU/5.0)*100,"c":Pigment.SWATCH[(i+absi(key.hash()))%8],"r":58.0})
	var all_points := PackedVector2Array()
	var box := Rect2()
	for item in ops:
		if item.kind=="cap":
			all_points.append(item.p-Vector2.ONE*item.r)
			all_points.append(item.p+Vector2.ONE*item.r)
		else:all_points.append_array(item.p)
	box = Rect2(all_points[0],Vector2.ZERO)
	for v in all_points:box = box.expand(v)
	var pivot := box.get_center()
	var r := 1.0
	for v in all_points:r = maxf(r,pivot.distance_to(v))
	return {"ops":ops,"pivot":pivot,"radius":r+10.0,"dark":dark}

func _pen(ops: Array, points: PackedVector2Array, color: Color, width: float) -> void:
	var reduced := PackedVector2Array([points[0]])
	for i in range(1,points.size()-1):
		if reduced[-1].distance_squared_to(points[i])>=225.0:reduced.append(points[i])
	if points.size()>1:reduced.append(points[-1])
	ops.append({"kind":"pen","p":reduced,"c":color,"w":width})
