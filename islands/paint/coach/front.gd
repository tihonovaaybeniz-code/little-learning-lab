extends "res://common/surface.gd"
## 瓷面上的湿笔、示范手和调色盘。静止时由 Godot 保留上次绘制命令，只有动作或状态改变才重画。
const Table = preload("res://paint/coach/table.gd")
const Lines = preload("res://paint/coach/lines.gd")
const Ink = preload("res://paint/coach/ink.gd")
const Pigment = preload("res://paint/pigment.gd")
const Stage = preload("res://paint/coach/stage.gd")
const JAM := Color("#73404a")
const TEAL := Color("#197f7e")
const GOLD := Color("#ffb934")
const PAPER := Color("#fff7df")
const EDGE := Color("#683548")
var game
var _tip:=Vector2.ZERO
var _dip:=Color.WHITE

# 保持原来的覆盖顺序。节点只创建一次，父节点负责分发变化。手套只平移，呼吸圈单独重画。
enum Layer { BASE, WET, OUTPUT, GUIDE, RING, HAND, TRAY, MIX }
var _section: int=-1
var _layers:=[]
var _states:=[]
var _revision:=0
var _finger:=Vector2.ZERO

func bind(controller) -> void:
	game=controller
	if _layers.is_empty():
		for id in Layer.size():
			var layer=get_script().new()
			layer._section=id
			add_child(layer)
			_layers.append(layer)
	for layer in _layers:
		layer.game=controller
		layer.accent=accent
		if controller==null:layer.queue_redraw()
	_states.clear()

# 教学线可能被原地替换，不能只比较数组引用。新课、重画、调色、撤销均经过同一处刷新。
func picture_changed() -> void:
	_revision+=1

func _show_guide() -> bool:
	if game.guide_path.is_empty() or game.pressed in [Table.LEFT,Table.RIGHT]:return false
	return game.playback>=1.0 or (not game.both and game.marks.size()<2)

func _mixing() -> bool:
	return game.pressed>=Table.PAINT and game.pressed<Table.THIN and game.contact_start.distance_to(game.finger)>12

# 保留主控最初的 queue_redraw 合并时机。本帧可能有多次移动、误触和抬手，按最终状态更新。
func _refresh_layers() -> void:
	var showing:=_show_guide()
	if showing:
		var side:=Table.RIGHT if game.marks.size()==2 else Table.LEFT
		var point: Vector2=game.guide_path[0]
		if game.motion and game.cue<.90:
			point=_prefix(game.guide_path,smoothstep(.10,.84,game.cue))[-1]
		_layers[Layer.RING]._finger=point
		_layers[Layer.HAND].position=Table.CENTERS[side]+point
	# 同一帧可能清空再重画等长笔迹。只在拖线时保存最多 72 点的副本，避免把相同点数误当成相同笔迹。
	var left:=[]
	var right:=[]
	if game.pressed==Table.LEFT:left=[game.draft.duplicate(),game.color,game.broad]
	if game.pressed==Table.RIGHT:right=[game.draft.duplicate(),game.preview]
	var states:=[
		[_revision,game.edit,game.both and game.playback<1.0],
		left,
		[_revision,game.color,game.playback,game.both,game.stage.play.transform,game.stage.play.active,right],
		[_revision,showing],
		[showing,game.cue,game.motion,_revision],
		showing,
		[game.hover,game.swatch,game.color,game.broad,game.history.is_empty(),game.step()==3,
			game.pressed if game.pressed>=Table.UNDO else Table.NONE],
		[game.pressed,game.hover,game.finger] if _mixing() else []
	]
	for i in states.size():
		if _states.is_empty() or states[i]!=_states[i]:_layers[i].queue_redraw()
	_states=states

# 按实际弧长回放。点击只长成一颗糖豆，单条横扫即使只有首尾两个采样，也能看见从头到尾的运笔。
func _prefix(path: PackedVector2Array,t: float) -> PackedVector2Array:
	if path.size()<2 or t>=1.0:return path
	var result:=PackedVector2Array([path[0]])
	var left:=Ink.along(path)*t
	for i in range(1,path.size()):
		var d:=path[i-1].distance_to(path[i])
		if d<.01:continue
		if left<d:
			if left>.1:result.append(path[i-1].lerp(path[i],left/d))
			break
		result.append(path[i])
		left-=d
	return result

func _triangle(a: Vector2,b: Vector2,c: Vector2,tone: Color) -> void:
	if absf((b-a).cross(c-a))>.014:draw_colored_polygon(PackedVector2Array([a,b,c]),tone)

# 上下两片布各画到开口为止。局部急转弯也只会叠布，不把自交轮廓送给多边形剖分。
func _cut(mark: Dictionary,t: float,opacity: float) -> void:
	var q: PackedVector2Array=mark.sections
	var limit:=clampi(ceili(t*(q.size()/4-1)),1,q.size()/4-1)
	var cloth:=Color(mark.tone,opacity)
	var rim:=Color(mark.rim,opacity)
	for j in limit:
		var idx:=j*4
		for k in [idx,idx+2]:
			_triangle(q[k],q[k+1],q[k+4],cloth)
			_triangle(q[k+1],q[k+4],q[k+5],cloth)
		if q[idx+1].distance_to(q[idx+2])>1.5:
			draw_line(q[idx+1],q[idx+5],rim,3.2,true)
			draw_line(q[idx+2],q[idx+6],rim,3.2,true)
		draw_line(q[idx],q[idx+4],Color(PAPER,opacity*.36),2.8,true)

func _plane(origin: Vector2,shift: Vector2 = Vector2.ZERO) -> void:
	if origin==Table.CENTERS[1] and game.stage.play.active:
		var pose=game.stage.play
		draw_set_transform(origin+pose.offset+shift,pose.angle,pose.scale)
	else:draw_set_transform(origin+shift)

func _paint(origin: Vector2,mark: Dictionary,t: float,opacity: float) -> void:
	var path:=_prefix(mark.path,t)
	var width: float=mark.width
	var tone:=Color(mark.tone,opacity)
	_plane(origin)
	if mark.has("sections"):
		_cut(mark,t,opacity)
	elif path.size()<2:
		var radius:=width*.5*smoothstep(0,.73,t)
		if radius>.7:
			draw_circle(path[0]+Vector2(0,.9),radius+1.65,Color(EDGE,.46*opacity),true,-1,true)
			Pigment.dot(self,path[0],radius,tone)
	else:
		_plane(origin,Vector2(0,1.5))
		Pigment.stroke(self,path,Color(EDGE,.36*opacity),width+2.7)
		_plane(origin)
		if mark.has("gradient"):
			for i in range(1,path.size()):
				var part: float=float(i)/(mark.path.size()-1)
				var ink_color:=Color(mark.tone.lerp(mark.gradient,part),opacity)
				Pigment.stroke(self,Ink.segment(path[i-1],path[i]),ink_color,width)
		else:Pigment.stroke(self,path,tone,width)
		if width>=7.0:
			_plane(origin,Vector2(-.10,-.19)*width)
			Pigment.stroke(self,path,Color(1,1,1,.19*opacity),width*.29)
	draw_set_transform(Vector2.ZERO)
	if t<1.0:
		_tip=path[-1]+origin
		_dip=mark.tone.lerp(mark.gradient,t) if mark.has("gradient") else mark.tone

func _picture(side: int,picture: Array,progress: float,alpha: float) -> void:
	if progress<=0.0 or picture.is_empty():return
	var origin: Vector2=Table.CENTERS[side]
	if progress>=1.0:
		for mark in picture:_paint(origin,mark,1,alpha)
		return
	var weights:=[]
	var total:=0.0
	for mark in picture:
		var weight:=clampf(Ink.along(mark.path)*.42+mark.width,42,217)
		weights.append(weight)
		total+=weight
	var remaining:=total*progress
	for i in picture.size():
		if remaining<=0.0:break
		_paint(origin,picture[i],minf(1.0,remaining/weights[i]),alpha)
		remaining-=weights[i]

func _pen() -> void:
	if game.stage.brush==null:return
	var active:=_tip!=Vector2.ZERO
	var tip:=_tip if active else Vector2(1184,249)
	var lean:=.53+clampf((235-tip.y)/38.0,0,.64) if active else .24
	if active and tip.x>1116.0:lean*=-1
	var scale_: float=.87 if active else 1.0
	draw_circle(tip+Vector2(0,3),9,Color("#66324438"))
	draw_set_transform(tip,lean,Vector2.ONE*scale_)
	draw_texture_rect(game.stage.brush,Stage.PEN,false)
	Pigment.dot(self,Vector2(0,-2),5.5,_dip if active else game.color)
	draw_set_transform(Vector2.ZERO)

func _limb(a: Vector2,b: Vector2,width: float,tone: Color) -> void:
	draw_line(a,b,tone,width,true)
	draw_circle(a,width*.5,tone,true,-1,true)
	draw_circle(b,width*.5,tone,true,-1,true)

func _hand(point: Vector2) -> void:
	# 用手套而非文字指示起笔位置。关闭动态后保留手指和箭头。
	draw_set_transform(point,-.39,Vector2.ONE*.87)
	for layer in 2:
		var add:=6.0 if layer==0 else 0.0
		var tone:=EDGE if layer==0 else PAPER
		_limb(Vector2(0,6),Vector2(0,42),16+add,tone)
		_limb(Vector2(-15,36),Vector2(3,54),15+add,tone)
		for i in 3:_limb(Vector2(14+i*12,23+i*5),Vector2(14+i*10,49),14+add,tone)
		_limb(Vector2(8,46),Vector2(27,46),37+add,tone)
	_limb(Vector2(4,65),Vector2(31,65),17,EDGE)
	_limb(Vector2(4,65),Vector2(31,65),11,Color("#ff8b66"))
	draw_circle(Vector2(0,8),4,Color("#ffdca8"))
	draw_set_transform(Vector2.ZERO)

func _arrowhead(point: Vector2,dir: Vector2,r: float,tone: Color) -> void:
	var side:=Ink.across(dir)
	_triangle(point,point-dir*r+side*r*.7,point-dir*r-side*r*.7,tone)

func _guide() -> void:
	if not _show_guide():return
	var side:=Table.RIGHT if game.marks.size()==2 else Table.LEFT
	var path: PackedVector2Array=game.guide_path
	var origin: Vector2=Table.CENTERS[side]
	var count:=clampi(ceili(Ink.along(path)/16),1,38)
	var taps:=Ink.evenly(path,count)
	draw_set_transform(origin)
	for p in taps:
		draw_circle(p,5.0,Color("#fff9ecdd"),true,-1,true)
		draw_circle(p,3.25,Color("#186d73ce"),true,-1,true)
	if count>=3 and taps[0].distance_to(taps[-1])>33:
		var dir:=Ink.tangent(taps,count-1)
		_arrowhead(taps[-1]+dir*9,dir,24,PAPER)
		_arrowhead(taps[-1]+dir*6,dir,17,TEAL)
	draw_set_transform(Vector2.ZERO)

func _ring() -> void:
	if not _show_guide():return
	var side:=Table.RIGHT if game.marks.size()==2 else Table.LEFT
	draw_set_transform(Table.CENTERS[side])
	var finger:=_finger
	var r:=23.0
	if game.motion:r+=5*sin(game.cue*TAU*2.0)
	draw_circle(finger,r,Color("#ffcc5055"),true,-1,true)
	draw_arc(finger,r,-PI,PI,43,PAPER,8,true)
	draw_arc(finger,r,-PI,PI,43,GOLD,4,true)
	draw_set_transform(Vector2.ZERO)

func _work() -> void:
	_tip=Vector2.ZERO
	var progress: float=game.playback
	var both: bool=game.both
	var left:=clampf(progress/.46,0,1) if both else 1.0
	var right:=clampf((progress-.46)/.54,0,1) if both else progress
	if both and progress<1.0:_picture(Table.LEFT,game.marks,left,1)
	var opacity: float=[.41,.86,.49,1.0][game.step()]
	if right<.58 and not game.previous.is_empty():
		_picture(Table.RIGHT,game.previous,1.0,.38*(1.0-smoothstep(.0,.58,right)))
	if not game.preview.is_empty():_picture(Table.RIGHT,game.preview,1.0,1.0)
	else:_picture(Table.RIGHT,game.picture,right,opacity)
	if game.pressed==Table.RIGHT and not game.draft.is_empty():
		draw_set_transform(Table.CENTERS[1])
		var hints:=Ink.evenly(game.draft,clampi(ceili(Ink.along(game.draft)/15.0),1,28))
		for p in hints:draw_circle(p,3.2,Color("#73404a80"))
		draw_arc(game.draft[-1],17,-PI,PI,35,Color.WHITE,4,true)
		draw_set_transform(Vector2.ZERO)
		_tip=Table.CENTERS[1]+game.draft[-1]
		_dip=game.marks[-1].tone
	_pen()

func _plates() -> void:
	var step: int=game.step()
	var active:=Table.LEFT if step<2 else Table.RIGHT
	for side in 2:
		var center:=Vector2(Table.CENTERS[side].x,530)
		var body:=Rect2(center-Vector2(125,25),Vector2(250,50))
		var focused:=side==active and step<3
		plate(body,TEAL if focused else PAPER,25,4,Color.WHITE,3)
		var tone:=Color.WHITE if focused else JAM
		var name_: String=game.row[Lines.TOYS][game.toys[side]%2]
		var role: String="我" if side==0 else "小笔"
		label(role+" · "+name_,center-Vector2(24,0),23,tone,153)
		if side==0:
			for i in 2:
				var p:=center+Vector2(64+29*i,0)
				draw_circle(p,12,GOLD if i==game.edit and game.marks.size()==2 else tone)
				draw_circle(p,9,Color.WHITE)
				if i<game.marks.size():Pigment.dot(self,p,8,game.marks[i].tone)
				else:draw_circle(p,7,Color("#ead7bf"))
		else:
			var spot:=center+Vector2(81,0)
			if step==3:
				_limb(spot+Vector2(-12,0),spot+Vector2(-3,9),6,TEAL)
				_limb(spot+Vector2(-3,9),spot+Vector2(14,-10),6,TEAL)
			else:
				draw_arc(spot,13,-PI,PI,32,tone,3,true)
				draw_arc(spot,8,-PI*.5,-PI*.5+TAU*(step+1)/3.0,31,GOLD,6,true)
	if step!=3:
		var at:=Vector2(640,333)
		for layer in 2:
			var color_:=Color.WHITE if layer==0 else (TEAL if step==2 else Color("#d39564"))
			var width:=14.0 if layer==0 else 7.0
			_limb(at-Vector2(7,13),at+Vector2(6,0),width,color_)
			_limb(at+Vector2(6,0),at-Vector2(7,-13),width,color_)

func _well(key: int,tone: Color,selected: bool) -> void:
	var p:=Table.tool(key)
	if game.hover==key:p.y+=3
	if selected:
		draw_circle(p,43,GOLD,true,-1,true)
		draw_circle(p,39,Color.WHITE,true,-1,true)
	draw_circle(p+Vector2(0,2),35,Color("#b87e58"),true,-1,true)
	draw_circle(p,35,Color("#86534a"),true,-1,true)
	draw_circle(p+Vector2(0,-2),33,Color("#e7c59c"),true,-1,true)
	Pigment.dot(self,p-Vector2(0,2),29,tone)
	if selected:
		draw_circle(p+Vector2(24,-23),10,Color.WHITE)
		draw_circle(p+Vector2(24,-23),6,TEAL)

func _nib(key: int) -> void:
	var p:=Table.tool(key)
	var active: bool=(key==Table.THICK)==game.broad
	if game.hover==key:p.y+=3
	draw_circle(p,39,GOLD if active else Color("#ebd5b4"),true,-1,true)
	draw_circle(p,34,Color.WHITE,true,-1,true)
	var size:=21.0 if key==Table.THICK else 10.0
	draw_circle(p,size+2.3,Color("#b38473"),true,-1,true)
	Pigment.dot(self,p,size,game.color)

func _button(key: int,text: String,fill: Color,active: bool) -> void:
	var p:=Table.tool(key)
	var depression:=4.0 if game.pressed==key else 0.0
	p.y+=depression
	plate(Rect2(p-Vector2(54,39),Vector2(108,77)),fill if active else Color("#ebddca"),24,
		6-depression,Color.WHITE,3)
	var c:=Color.WHITE if active else Color("#a98c7c")
	var q:=p+Vector2(0,-12)
	match key:
		Table.UNDO:
			draw_arc(q,15,-2.74,1.68,27,c,6,true)
			_arrowhead(q+Vector2(-20,5),Vector2(-.51,.86),16,c)
		Table.REPLAY:_triangle(q+Vector2(-10,-17),q+Vector2(-10,17),q+Vector2(18,0),c)
		Table.SWAP:
			for s in [-1,1]:
				_limb(q+Vector2(-18*s,-7*s),q+Vector2(13*s,-7*s),5,c)
				_arrowhead(q+Vector2(23*s,-7*s),Vector2.RIGHT*s,13,c)
	label(text,p+Vector2(0,20),19,c,90)

func _tray() -> void:
	plate(Table.TRAY,Color("#ffedcf"),40,7,PAPER,4)
	for x in [617,837]:_limb(Vector2(x,602),Vector2(x,658),3,Color("#dcb48b"))
	for i in Lines.PAINTS.size():
		_well(Table.PAINT+i,Pigment.PALETTE[Lines.PAINTS[i]],game.swatch==i)
	_nib(Table.THIN)
	_nib(Table.THICK)
	_button(Table.UNDO,"退一笔",Color("#b57852"),not game.history.is_empty())
	_button(Table.REPLAY,"再看",TEAL,true)
	_button(Table.SWAP,"换位置",Color("#d8555d"),game.step()==3)

func _mix() -> void:
	if _mixing():
		var dye: Color=Pigment.PALETTE[Lines.PAINTS[game.pressed-Table.PAINT]]
		var q: Vector2=game.finger.clamp(Vector2(57,581),Vector2(580,666))
		_limb(Table.tool(game.pressed),q,10,Color(dye,.72))
		if game.hover>=Table.PAINT and game.hover<Table.THIN:
			dye=Pigment.blend(dye,Pigment.PALETTE[Lines.PAINTS[game.hover-Table.PAINT]])
		draw_circle(q,24,Color.WHITE)
		Pigment.dot(self,q,21,dye)

func _draw() -> void:
	if game==null:return
	if _section<0:
		_refresh_layers()
		return
	match _section:
		Layer.BASE:
			_plates()
			# 双侧回放时，左边也由 _work 逐笔推进，以便同一支笔连续指向两侧。
			if not game.both or game.playback>=1.0:_picture(Table.LEFT,game.marks,1,1)
		Layer.WET:
			if game.pressed==Table.LEFT and not game.draft.is_empty():
				_paint(Table.CENTERS[0],Ink.stroke(game.draft,game.color,game.brush_width()),1,.95)
		Layer.OUTPUT:_work()
		Layer.GUIDE:_guide()
		Layer.RING:_ring()
		Layer.HAND:
			if _show_guide():_hand(Vector2.ZERO)
		Layer.TRAY:_tray()
		Layer.MIX:_mix()
