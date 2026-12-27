extends Control
## 棋盘只负责布局与触控。拖动松手和两次点选最终调用同一个 put。
const UI = preload("res://src/ui.gd")
const Brain=preload("res://src/puzzle.gd")
signal accepted
signal changed(snapshot: Dictionary)
signal response(ok: bool)
signal repeat_help(line: String)

var model = Brain.new()
var tray: Control
var top: Control
var card_rects: Array[Rect2]=[]
var slot_rects: Array[Rect2]=[]
var card_nodes: Array=[]
var ghost: Control
var anchor:=Vector2.ZERO
var down:=-1
var drag:=false
var calm:=false
var finished:=false
var inactivity:=0.
var misses:=0
var asks:=0

func setup(spec: Dictionary,level: int,key: int,work: Dictionary,soft: bool) -> void:
	calm=soft
	model.setup(spec,level,key,work)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_redraw()

func _row(n: int,center:Vector2,extent:Vector2,gap:float=24.) -> Array[Rect2]:
	var results:Array[Rect2]=[]
	var span:=n*extent.x+(n-1)*gap
	for i in n:
		results.append(Rect2(center-Vector2(span*.5-i*(gap+extent.x),extent.y*.5),extent))
	return results

func _node(parent: Node,r: Rect2) -> Control:
	var ctrl=Control.new()
	UI.place(ctrl,r)
	ctrl.mouse_filter=MOUSE_FILTER_IGNORE
	ctrl.pivot_offset=r.size*.5
	parent.add_child(ctrl)
	return ctrl

func _redraw() -> void:
	if is_instance_valid(tray):
		remove_child(tray)
		tray.queue_free()
	if is_instance_valid(top):
		remove_child(top)
		top.queue_free()
	tray=_node(self,Rect2(Vector2.ZERO,size))
	top=_node(self,Rect2(Vector2.ZERO,size))
	card_rects.clear()
	slot_rects.clear()
	card_nodes.clear()
	var mid:=size.x*.5
	var n: int=model.cards.size()
	match model.kind:
		"jig": _jig()
		"path": _road()
		"pairs":
			for j in 2:card_rects.append_array(_row(n/2,Vector2(mid,129+200*j),Vector2(181,165),42))
		"fit":
			slot_rects=_row(model.goal,Vector2(mid,119),Vector2(170,154),36)
			card_rects=_row(n,Vector2(mid,335),Vector2(165,153),34)
			_trail()
		"ring":
			var count: int=model.goal
			for i in count:
				var angle=TAU*i/count-PI*.5
				slot_rects.append(Rect2(Vector2(236,228)+Vector2.from_angle(angle)*143-Vector2(67,67),Vector2(134,134)))
			for j in (2 if n>2 else 1):
				card_rects.append_array(_row(2,Vector2(710,226 if n<=2 else 133+j*194),Vector2(158,154),35))
			UI.icon(tray,"spark",Vector2(236,228),116)
		"echo":
			var tracks=_row(model.clues.size(),Vector2(mid,122),Vector2(135,128),32)
			for i in tracks.size():
				_tile(tracks[i],model.clues[i],i==model.current,i<model.current,false)
				if i<tracks.size()-1:UI.icon(tray,"arrow",tracks[i].get_center()+Vector2(83,0),28)
			card_rects=_row(n,Vector2(mid,329),Vector2(159,154),31)
			_trail()
		"diff":
			var ref=_row(n,Vector2(mid,115),Vector2(167,147),23)
			card_rects=_row(n,Vector2(mid,328),Vector2(167,147),23)
			for i in ref.size():_tile(ref[i],model.clues[i],false,false,true)
			_trail()
		"find":
			_tile(Rect2(mid-74,46,148,138),model.clues[0],true,false,true)
			card_rects=_row(n,Vector2(mid,326),Vector2(171,152),40)
			_trail()
		"wish":
			var cues=_row(2,Vector2(mid,109),Vector2(154,141),74)
			for j in 2:
				_tile(cues[j],model.clues[j],j==model.current,j<model.current,true)
			UI.icon(tray,"arrow",Vector2(mid,109),53)
			card_rects=_row(n,Vector2(mid,319),Vector2(207,190),43)

	if model.kind in ["ring","fit"]:
		for j in slot_rects.size():
			var r=slot_rects[j]
			var placed:bool=model.holes[j]!=-1
			var tile=UI.panel(tray,r,Color("d9f3db") if placed else Color("f0dbbd"),40,Color("e2a157") if not placed else UI.MINT,4,0)
			var art=UI.icon(tile,model.clues[j],r.size*.5,minf(r.size.x,r.size.y)*.74)
			if not placed:art.modulate=Color(.21,.13,.35,.43)
			if placed:UI.icon(tile,"check",r.size-Vector2(22,22),41)
	if model.kind not in ["jig","path"]:
		for i in n:
			var r:=card_rects[i]
			var used:bool=model.state[i]>0
			var node:Control
			node=_tile(r,model.cards[i],i==model.face,used,false)
			if used and model.placing():node.modulate.a=.14
			card_nodes.append(node)
	_progress()
	queue_redraw()

func _tile(r:Rect2,tag:String,chosen:bool,used:bool,reference:bool) -> Control:
	var fill:=Color("e7f6fb") if reference else Color("fffef9")
	if chosen:fill=Color("fff3bc")
	if used:fill=Color("d8f3d3")
	var border:=Color("e2af80") if not reference else Color("91cbd7")
	if chosen:border=Color("ff9958")
	if used:border=Color("66bc9b")
	var face=UI.panel(tray,r,fill,31,border,7 if chosen else 4,4 if reference else 7)
	face.pivot_offset=r.size*.5
	UI.icon(face,tag,r.size*.5,minf(r.size.x,r.size.y)*.78)
	if used:UI.icon(face,"check",Vector2(r.size.x-20,23),46)
	if chosen:
		UI.icon(face,"spark",Vector2(r.size.x-18,18),48)
		if not calm:UI.pulse(face,.03,.65)
	return face

func _trail() -> void:
	var line=UI.panel(tray,Rect2(86,220,size.x-172,3),Color("edd1b8"),1,Color.TRANSPARENT,0,0)
	line.z_index=0
	UI.icon(tray,"spark",Vector2(size.x/2,220),39)

func _progress() -> void:
	for i in model.goal:
		var x:float=size.x/2.+(i-(model.goal-1)*.5)*33
		UI.panel(tray,Rect2(x-10,size.y-32,20,20),UI.MINT if i<model.current else Color("ecd1ae"),10,Color.WHITE,2,0)

func _road() -> void:
	var w:int=model.width
	var off:=(size.x-w*172)*.5
	for i in model.cards.size():
		var r:=Rect2(off+(i%w)*172,54+floori(float(i)/w)*172,172,172)
		card_rects.append(r)
		card_nodes.append(null)
	var a:=card_rects[model.first_node].get_center()-Vector2(145,0)
	var b:=card_rects[model.last_node].get_center()+Vector2(145,0)
	UI.icon(tray,model.args[0],a,102)
	UI.icon(tray,("flower" if model.args[0] in ["drop","ribbon","spool"] else "home"),b,102)

func _draw() -> void:
	if model.kind=="ring":
		draw_arc(Vector2(236,228),143,0,TAU,80,Color("d4945b"),27,true)
		draw_arc(Vector2(236,228),143,0,TAU,80,Color("ffdf8e"),16,true)
	if model.kind!="path":return
	for i in card_rects.size():
		var r=card_rects[i]
		var ctr:=r.get_center()
		var turnable:bool=model.usable(i)
		var m:int=model.mask_at(i)
		var f:=Color("ffebb4") if turnable else Color("d3e9db")
		if not m: f=Color("f4e8d2")
		draw_style_box(UI.style(f,28,Color("d9a071") if turnable else Color("fffefd"),4),r.grow(-3))
		if m==0:
			draw_circle(ctr,11,Color("ddcbac"))
			continue
		var dirs=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
		var a=[]
		for k in 4:
			if m&(1<<k):a.append(dirs[k])
		var curve:=PackedVector2Array()
		for n in 21:
			var t:=float(n)/20.
			curve.append(ctr+(1.-t)*(1.-t)*a[0]*86.+t*t*a[1]*86.)
		draw_polyline(curve,Color("875570"),39,true)
		draw_polyline(curve,Color("ed9f4f") if turnable else Color("46afad"),29,true)
		draw_polyline(curve,Color("ffe9ab") if turnable else Color("ade9dc"),8,true)
		if turnable:
			draw_circle(ctr+Vector2(55,-55),16,Color("cd7d43"))
			draw_circle(ctr+Vector2(55,-55),11,Color("fff8dc"))

# 切片共享一张纹理。相邻边使用同一条圆形凸榫曲线，切片可独立拖动。
func _outline(piece:int, grid:Vector2i, cell:Vector2) -> PackedVector2Array:
	var x=piece%grid.x;var y=piece/grid.x
	var points=PackedVector2Array()
	var a=[Vector2(0,0),Vector2(cell.x,0),cell,Vector2(0,cell.y)]
	var on=[y>0,x<grid.x-1,y<grid.y-1,x>0]
	for side in 4:
		var start:Vector2=a[side]
		var finish:Vector2=a[(side+1)%4]
		points.append(start)
		if on[side]:
			var delta:=finish-start
			var side_vec:=Vector2(-delta.y,delta.x).normalized()
			var hz:=1. if side in [0,3] else -1.
			var unit:=minf(cell.x,cell.y)
			# 两个互补拼片的凹口与凸口拥有相同圆心和曲率。
			for k in 17:
				var th:float=lerpf(-2.25,2.25,k/16.)
				var u:float=sin(th)*unit*.115
				var v:float=(cos(th)-cos(2.25))*unit*.115
				points.append((start+finish)/2.+delta.normalized()*u+side_vec*v*hz)
	return points

func _piece(parent:Control,r:Rect2,piece:int,tex:Texture2D,ghosted:bool,chosen:bool) -> Control:
	var ctrl=_node(parent,r)
	var grid:=Vector2i(2,1 if model.goal==2 else 2)
	var poly:=Polygon2D.new()
	var outline=_outline(piece,grid,r.size)
	poly.polygon=outline
	var uv:=PackedVector2Array()
	var offset=Vector2(piece%2,floori(piece/2.))
	for pt in outline:uv.append((offset+pt/r.size)*tex.get_size()/Vector2(grid))
	poly.uv=uv
	poly.texture=tex
	poly.modulate=Color(1,1,1,.235 if ghosted else 1.)
	ctrl.add_child(poly)
	var stroke:=Line2D.new()
	stroke.points=outline
	stroke.closed=true
	stroke.width=6 if chosen else 3
	stroke.default_color=UI.GOLD if chosen else (Color("dbb695") if ghosted else Color("fff3dc"))
	stroke.joint_mode=Line2D.LINE_JOINT_ROUND
	stroke.antialiased=true
	ctrl.add_child(stroke)
	return ctrl

func _puzzle_image() -> String:
	return model.pic+"pic" if model.pic in ["bridge","wing"] else model.pic

func _jig() -> void:
	var tex=UI.texture(_puzzle_image())
	var two:bool=model.goal==2
	var cell=Vector2(190,380 if two else 190)
	UI.panel(tray,Rect2(43,27,396,396),Color("ffedce"),22,Color("f2c38f"),4,9)
	for i in model.goal:
		var corner:=Vector2(i%2,floori(i/2.))
		var slot=Rect2(Vector2(51,35)+corner*cell,cell)
		slot_rects.append(slot)
		_piece(tray,slot,i,tex,model.holes[i]<0,false)
		var rc=Rect2(Vector2(528,61)+corner*Vector2(201,188),cell*.84)
		card_rects.append(rc)
		var figurine=_piece(tray,rc,int(model.cards[i]),tex,false,i==model.face)
		figurine.modulate.a=.11 if not model.usable(i) else 1.
		card_nodes.append(figurine)
	UI.icon(tray,"back",Vector2(480,218),45)

func index_at(point: Vector2, rects: Array[Rect2], margin:=0.) -> int:
	var choice=-1;var best=1.0e9
	for i in rects.size():
		var rect:=rects[i]
		if rect.grow(margin).has_point(point):
			var d=rect.get_center().distance_squared_to(point)
			if d<best:
				choice=i
				best=d
	return choice

func _gui_input(event: InputEvent) -> void:
	if finished:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: begin_pointer(event.position)
		else:end_pointer(event.position)
		accept_event()
	if event is InputEventMouseMotion and down>=0 and model.placing():
		move_pointer(event.position)
		accept_event()

func begin_pointer(pos:Vector2) -> void:
	inactivity=0.
	anchor=pos
	down=index_at(pos,card_rects,6.)
	if down>=0 and not model.usable(down): down=-1
	drag=false

func move_pointer(pos: Vector2) -> void:
	if down<0 or not model.placing():return
	if not drag and pos.distance_to(anchor)>12.:
		drag=true
		var r=card_rects[down]
		if model.kind=="jig":
			var tex=UI.texture(_puzzle_image())
			ghost=_piece(top,r,model.cards[down],tex,false,true)
		else:
			ghost=UI.picture(top,UI.texture(model.cards[down]),r)
		card_nodes[down].modulate.a=.35
		ghost.z_index=7
	if drag and is_instance_valid(ghost):
		ghost.position=pos-ghost.size*.5-Vector2(0,19)

func end_pointer(pos: Vector2) -> void:
	if finished:return
	var source=down
	down=-1
	if model.placing():
		var target=index_at(pos,slot_rects,22.)
		if source>=0 and drag:
			drag=false
			if target>=0:_handle(model.put(source,target),slot_rects[target].get_center())
			else:_redraw()
		elif target>=0 and model.face>=0:
			_handle(model.put(model.face,target),slot_rects[target].get_center())
		elif source>=0:
			_handle(model.choose(source),pos)
	elif source>=0 and index_at(pos,card_rects,14.)==source:
		_handle(model.choose(source),card_rects[source].get_center())

func _handle(result: int, pos: Vector2) -> void:
	if finished:return
	inactivity=0.
	_redraw()
	if result==Brain.FINISH:
		finished=true
		UI.gleam(self,pos,5 if calm else 13)
		accepted.emit()
		return
	if result==Brain.WRONG:
		misses+=1
		if not calm:UI.nudge(tray)
		if misses%2==0:help()
		else:response.emit(false)
		return
	if result==Brain.GOOD:
		UI.gleam(self,pos,4 if calm else 8)
		misses=0
		asks=0
		response.emit(true)
	if result>=0:changed.emit(model.record())

func help() -> void:
	if finished:return
	inactivity=0.
	var message:String={"echo":"order","fit":"fit","ring":"ring","jig":"jig","pairs":"pairs","diff":"diff","path":"path","wish":"wish","find":"hint"}[model.kind]
	asks+=1
	if asks>=2 or misses>=3:
		if model.placing() and model.face>=0 and model.cards[model.face] in model.clues:
			var index=model.clues.find(model.cards[model.face])
			UI.guide(self,slot_rects[index].get_center(),minf(slot_rects[index].size.x*.51,90.))
		else:
			var index=model.suggested_card()
			if index<0:return
			UI.guide(self,card_rects[index].get_center(),minf(card_rects[index].size.x*.50,86.))
		repeat_help.emit("point")
		return
	repeat_help.emit(message)
	# 提醒比较范围而不代替孩子选择。没有强制的倒计时。
	if model.placing() and model.face>=0:
		for i in slot_rects.size():
			if model.holes[i]<0:UI.gleam(self,slot_rects[i].get_center(),4,38.)
	elif model.kind=="path":
		for i in card_rects.size():
			if model.usable(i):UI.gleam(self,card_rects[i].get_center(),4,28.)
	else:
		for i in card_nodes.size():
			if model.usable(i) and is_instance_valid(card_nodes[i]):
				var t=card_nodes[i].create_tween()
				t.tween_property(card_nodes[i],"scale",Vector2.ONE*1.05,.27)
				t.tween_property(card_nodes[i],"scale",Vector2.ONE,.27)

func _process(dt:float) -> void:
	if finished or not is_visible_in_tree() or down>=0:return
	inactivity+=dt
	if inactivity>14.:
		inactivity=-65.
		if model.kind=="echo":
			UI.gleam(self,Vector2(size.x*.5,100),5,59.)
		elif not calm and model.face<0 and not card_nodes.is_empty():
			for i in card_nodes.size():
				if model.usable(i) and is_instance_valid(card_nodes[i]):UI.nudge(card_nodes[i])
