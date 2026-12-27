extends "res://paint/duet/icons.gd"
## 指路图形只在最前方短时出现，绝不写进成品。减动模式保留静止的落点和箭头。
const Desk := preload("res://paint/invention/layout.gd")
const Ideas := preload("res://paint/invention/ideas.gd")
const POPPY := Color("#CD3F62")
const RINGS := Color("#FFFDF2DD")
const PALE_VEIN := Color("#FFF1CD")

func _halo(at:Vector2,r:float,c:Color) -> void:
	draw_arc(at,r,0,TAU,48,RINGS,6.5,true)
	draw_arc(at,r,0,TAU,48,c,3.4,true)

func _point(at:Vector2,time:float,tint:Color=POPPY,r:float=27.0) -> void:
	var k:=0.5+0.5*sin(time*5.0)
	_halo(at,r+4.0*k,tint)
	var p:=at+Vector2(16,34-7*k)
	p.y=clampf(p.y,139.0,680.0)
	glyph("hand",p,31,WHITE)

func _flower(p:Vector2,c:Color) -> void:
	for i in 5:blob(p+Vector2.from_angle(TAU*i/5)*12,9.5,c)
	blob(p,6.2,HONEY)

func _carried(g) -> void:
	var pen=g.hand
	var c:Color=Desk.SWATCH[pen.hue]
	if not pen.wet.is_empty():
		var local:Vector2=pen.wet.path[-1]
		var q:=Desk.screen(local,pen.first,pen.tool)
		var r:float=Desk.RADIUS[pen.tool]+5.4
		for v in Desk.copies(local,g.mirror_count(),pen.first,pen.tool):
			var p:=Desk.EYE+v
			if p.distance_squared_to(q)>9:
				draw_arc(p,r,0,TAU,24,Color(1,1,0.95,0.54),2.1,true)
		_halo(q,r,c)
		return
	if pen.picked>=0 and not pen.moving:
		_halo(pen.start,28.0,c)
		return
	if not pen.from_tray and pen.picked<0:return
	var point:Vector2=(pen.last-Vector2(0,27)).clamp(Vector2(37,135),Vector2(1243,679))
	_object(point,pen.tool,c)

func _object(point:Vector2,tool:int,c:Color) -> void:
	blob(point,33,RINGS)
	match tool:
		0:glyph("paint",point,26,c)
		1:
			for i in 5:
				curve(point+Vector2(0,9),25.5-4.2*i,PI,TAU,Desk.SWATCH[i],4.7)
		2:bead(point,21,c)
		3:
			oblong(point,26,14,c,-0.61)
			stroke(point-Vector2(17,-12),point+Vector2(17,-12),PALE_VEIN,2.9)
		4:_flower(point,c)
		5:star(point,23,c)

func _draw_hint(g,time:float) -> void:
	var book=g.book
	var data:Dictionary=book.current()
	var next:bool=g.cue=="idea" or g.cue=="dew"
	var active:int=book.active
	var tool:int=2 if g.cue=="dew" else (Ideas.TOOL[active] if next else data.tool)
	var color:Color=Desk.SWATCH[data.hue]
	var path:=PackedVector2Array([Ideas.DEW]) if g.cue=="dew" else Ideas.path(active,next)
	if g.cue=="draw":
		path=Ideas.path(0,true)
	elif g.cue=="move":
		for j in range(data.marks.size()-1,-1,-1):
			var item:Dictionary=data.marks[j]
			if item.tool!=data.tool:continue
			path=PackedVector2Array()
			for i in 20:
				var point:Vector2=item.path[0]
				path.append(point.lerp(Vector2(53,-51),i/19.0))
			break
	elif next and data.tool!=tool:
		var tray:=Desk.brush(tool)-Vector2(0,18)
		_halo(tray,40.0,POPPY)
		if tool>=2 and g.hub.motion:
			# 从小物件到圆镜示范一次拖放，静音时也能循着小手操作。
			var flight:=smoothstep(0.12,1.45,fposmod(time,2.6))
			var point:=tray.lerp(Desk.screen(path[0],g.turn(),tool),flight)
			point.y-=sin(flight*PI)*27.0
			_object(point,tool,color)
			glyph("hand",point+Vector2(20,26),31,WHITE)
			return
	var angle:float=g.turn()
	var n:=path.size()
	var t:=clampf(fposmod(time,2.15)/1.72,0,1) if g.hub.motion else 0.72
	if n>1:
		for i in range(0,n,2):
			var here:=Desk.screen(path[i],angle,tool)
			blob(here,4.7,RINGS)
			blob(here,2.8,color)
	var q:=Desk.screen(path[roundi(t*(n-1))],angle,tool)
	if g.cue=="first" and data.marks.is_empty():
		for offset in Desk.copies(path[0],data.petals,angle,tool):
			var p:=Desk.EYE+offset
			if p.distance_to(q)>28:shimmer(p,6.4,Color(color,0.43))
	_point(q,time,color,25.0)

func _target(g,time:float) -> void:
	var t:=smoothstep(0.0,1.0,clampf(fposmod(time,1.97)/1.63,0.0,1.0)) if g.hub.motion else 0.65
	match g.cue:
		"first","draw","idea","dew","move":_draw_hint(g,time)
		"tube":_point(Desk.TUBE+Vector2(0.27,1.0)*(t-0.5)*106.0,time)
		"dial":_point(Desk.DIAL+Vector2.from_angle(lerpf(-2.1,-0.71,t))*47.0,time)
		"lamp":_point(Desk.LAMP,time)
		"spin":_point(Desk.STAGE+Vector2.from_angle(-2.03+1.1*t)*166.0,time)
		"save":_point(Desk.SHOW.save.get_center()-Vector2(0,17),time,SEA,35.0)
		"open","undo","redo":_point(Desk.EDIT[g.cue].get_center()-Vector2(0,5),time,SEA)
		_:
			if g.cue.begins_with("page"):_point(Desk.slot(Desk.index(g.cue)),time,SEA)

func _ripple(g) -> void:
	var sheet:Dictionary=g.book.current()
	if g.twinkle<=0.0 or sheet.marks.is_empty():return
	var mark:Dictionary=sheet.marks[-1]
	var at:Vector2=mark.path[-1]
	var t:float=1.0-g.twinkle/g.RIPPLE
	var tint:Color=Desk.SWATCH[mark.hue]
	var alpha:=sin(PI*t)*0.68
	if at.length()<=24.0:
		# 正中心的倒影完全重合，用一圈短暂的光点回应手指，作品仍然只留一笔。
		for i in sheet.petals:
			var a:float=TAU*i/sheet.petals+deg_to_rad(sheet.angle)-PI*0.5
			var p:=Desk.EYE+Vector2.from_angle(a)*(30.0+31.0*t)
			shimmer(p,10.0-3.0*t,Color(tint,alpha))
			shimmer(p,5.0-2.0*t,Color(WHITE,alpha))
	else:
		var radius:float=Desk.RADIUS[mark.tool]+3.5+t*11.0
		for point in Desk.copies(at,sheet.petals,sheet.angle,mark.tool):
			draw_arc(Desk.EYE+point,radius,0,TAU,28,Color(WHITE,alpha),2.5,true)

func _draw() -> void:
	var g=get_parent()
	if g==null or g.hub==null:return
	if g.page=="edit":
		_ripple(g)
		label(str(g.mirror_count()),Desk.DIAL,29,ink,37.0)
	if not g.hand.tag.is_empty():
		if not g.hand.armed:return
		if g.hand.tag=="draw" or g.hand.from_tray:_carried(g)
		elif g.hand.tag in ["tube","dial","spin"]:
			var pos:Vector2=g.hand.last.clamp(Vector2(25,126),Vector2(1255,695))
			_halo(pos,20.5,HONEY)
		return
	if not g.cue.is_empty():_target(g,5.2-g.cue_time if g.hub.motion else 0.54)
