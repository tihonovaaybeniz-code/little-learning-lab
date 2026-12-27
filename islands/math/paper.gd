extends RefCounted
## 花样图纸和花园共用积木编码，编辑相互隔离。提示只指出下一块，孩子自己决定是否照着搭。
const Pattern=preload("res://math/pattern.gd")
const Course=preload("res://math/content.gd")
const ORIGIN:=Vector2(61,208)
const UNIT:=96
const INK:=Color("#6f4933")
const MILK:=Color("#fff7df")
const GOLD:=Color("#ffbc38")
const SKY:=Color("#3b92cc")
const TEAL:=Color("#139a83")
const CORAL:=Color("#ed7167")
const TAN:=Color("#b48866")
const WHITE:=Color.WHITE
const CLEAR:=Color.TRANSPARENT
var book:=Pattern.new()
var g
var a
var kinds:Array
var controls:=[]
var selected:=0
var pressed:=""
var start:=Vector2.ZERO
var pointer:=Vector2.ZERO
var dragging:=false
var old:Array=[]
var visited:={}
var last:=-1
var erase:=false
var complete_before:=false
var recent:=-1
var pulse:=0.0
var reset_timer:=0.0
var hint_time:=0.0
var hint_step:=[]
var idle:=0.0
var celebrate:=0.0

func setup(view,painter,shapes:Array,location:String) -> void:
	g=view
	a=painter
	kinds=shapes
	book.open(location)
	if book.storage.read_only:g.hub.note(book.Storage.NEWER)
	_button("back",Vector2(132,148),Vector2(154,76),"回花园")
	for i in 3:_button("group"+str(i),Vector2(322+i*199,148),Vector2(185,76),["接花串","照镜子","搭小楼"][i])
	for i in 6:_button("pick"+str(i),_piece(i),Vector2(103,107))
	_button("prev",Vector2(136,655),Vector2(158,76),"上一张")
	_button("next",Vector2(454,655),Vector2(158,76),"下一张")
	_button("undo",Vector2(616,655),Vector2(135,76),"撤销")
	_button("redo",Vector2(760,655),Vector2(135,76),"重做")
	_button("reset",Vector2(1042,505),Vector2(295,78),"重新搭")
	_button("gift",Vector2(1042,619),Vector2(295,88),"送到花园")
	hint()

func _button(id:String,p:Vector2,size:Vector2,title:String="") -> void:
	controls.append({"id":id,"at":p,"rect":Rect2(p-size*.5,size),"title":title})

func _piece(i:int) -> Vector2:return Vector2(929+113*(i%3),265+125*floori(i/3.0))

func _hit(p:Vector2) -> String:
	for button in controls:
		if button.rect.has_point(p):return button.id
	return ""

func center(i:int) -> Vector2:
	return ORIGIN+Vector2(i%Pattern.COLS+.5,floori(i/float(Pattern.COLS))+.5)*UNIT

func _index(p:Vector2) -> int:
	var cell:=(p-ORIGIN)/UNIT
	if cell.x<0 or cell.x>=Pattern.COLS or cell.y<0 or cell.y>=Pattern.ROWS:return -1
	return floori(cell.y)*Pattern.COLS+floori(cell.x)

func _cue(key:String,speak:bool=true) -> void:
	var line:Array=Course.CUES[key]
	g.hub.prompt(line[0])
	if speak:g.hub.say(line[1])

func no_room() -> void:
	if book.storage.read_only:g.hub.note(book.Storage.NEWER)
	elif book.saved:_cue("paper_full")
	else:g.hub.note("空间不足，图纸没存好")

func _dismiss_reset() -> void:
	if reset_timer<=0:return
	reset_timer=0
	_cue("paper_ready" if book.complete() else Pattern.CUES[book.card().group],false)

func hint() -> void:
	_dismiss_reset()
	hint_step=book.next_target(selected)
	hint_time=4.1
	idle=0
	_cue("paper_ready" if hint_step.is_empty() else Pattern.CUES[book.card().group])

func _progress(changed:bool) -> void:
	if not book.saved:g.hub.note(book.Storage.NEWER if book.storage.read_only else "空间不足，图纸没存好")
	if not changed:return
	if book.complete():
		if not complete_before:
			celebrate=1.5
			g.hub.spark(center(recent) if recent>=0 else Vector2(451,388),GOLD)
			g.hub.cheer()
			g.hub.fx("yes")
			_cue("paper_ready")
		return
	celebrate=0
	if recent>=0 and book.tile(recent)>=0 and not book.same(recent):
		_cue("paper_pair" if book.card().group==1 else "paper_replace")
		hint_step=book.next_target(selected)
		hint_time=3.4
	else:_cue(Pattern.CUES[book.card().group],false)

func cancel() -> void:
	if not old.is_empty():book.card().grid=old
	_dismiss_reset()
	old=[]
	pressed=""
	last=-1
	visited.clear()
	dragging=false

func try_preserve(action:String="") -> bool:
	if book.storage.read_only:return true
	if action.begins_with("sheet/"):return book.save(int(action.get_slice("/",1)))
	return book.saved or book.save()

func finish_return(action:String,discard:bool) -> void:
	if not action.begins_with("sheet/"):return
	book.visit(int(action.get_slice("/",1)),discard)
	celebrate=0
	hint()

func _mark(i:int) -> void:
	# 重走已经搭过的格子时，手指的位置仍要更新，不能从上一次新落点抄近路。
	last=i
	if i<0 or visited.has(i):return
	visited[i]=true
	var n:=book.put(i,selected,erase)
	if n<0:return
	if recent<0:g.hub.fx("tidy" if erase else "block")
	recent=n
	pulse=.23

func _stroke(i:int) -> void:
	if last==i:return
	# 离开格子区就断开连线，重新进入只在当前格继续同一笔。
	if last<0 or i<0:
		_mark(i)
		return
	if visited.size()==1 and start.distance_to(pointer)<18:return
	var from:=center(last)
	var to:=center(i)
	var n:=maxi(1,ceili(from.distance_to(to)/(UNIT*.46)))
	for j in range(1,n+1):_mark(_index(from.lerp(to,j/float(n))))

func _commit(previous:Array,i:int) -> void:
	var changed:=book.commit(previous)
	if not changed and book.card().group!=2 and i>=0 and not book.open_cell(i):
		_cue("paper_ready" if book.complete() else "paper_clue")
	_progress(changed)

func touch(kind:String,p:Vector2) -> String:
	if kind=="cancel":
		cancel()
		return ""
	idle=0
	pointer=p
	var i:=_index(p)
	if kind=="down":
		pressed=_hit(p)
		start=p
		dragging=false
		hint_time=0
		recent=-1
		complete_before=book.complete()
		if pressed!="reset":_dismiss_reset()
		if i>=0:
			old=book.card().grid.duplicate()
			visited.clear()
			erase=book.card().group!=2 and book.tile(i)==book.code(selected)
			_mark(i)
		return ""
	if not old.is_empty():
		_stroke(i)
		if kind=="up":
			_commit(old,i)
			old=[]
			visited.clear()
			last=-1
		return ""
	if pressed=="":return ""
	if pressed=="reset" and _hit(p)!=pressed:
		cancel()
		return ""
	if pressed.begins_with("pick") and start.distance_to(p)>24:dragging=true
	if kind!="up":return ""
	var key:=pressed
	pressed=""
	dragging=false
	if key.begins_with("pick") and i>=0:
		selected=int(key.substr(4))
		var previous:Array=book.card().grid.duplicate()
		erase=false
		_mark(i)
		visited.clear()
		last=-1
		_commit(previous,i)
		return ""
	if key==_hit(p):return _activate(key)
	return ""

func _activate(id:String) -> String:
	g.hub.fx("page" if id.begins_with("group") or id in ["prev","next","back"] else "tap")
	if id=="back":return "back"
	if id=="gift":
		if book.complete():return "gift"
		hint()
	elif id.begins_with("pick"):selected=int(id.substr(4))
	elif id.begins_with("group") or id in ["prev","next"]:
		var group:int=book.card().group
		var step:=0
		if id.begins_with("group"):group=int(id.substr(5))
		else:step=1 if id=="next" else -1
		var dest:=book.target(group,step)
		if dest!=book.index:return "sheet/"+str(dest)
		hint()
	elif id in ["undo","redo"]:_progress(book.step(id=="redo"))
	elif id=="reset" and book.card().grid!=book.card().clues:
		if reset_timer>0:
			book.reset()
			reset_timer=0
			_progress(true)
		else:
			reset_timer=3.3
			_cue("paper_repeat")
	return ""

func tick(dt:float) -> void:
	pulse=maxf(0,pulse-dt)
	hint_time=maxf(0,hint_time-dt)
	celebrate=maxf(0,celebrate-dt)
	if reset_timer>0 and reset_timer<=dt:_dismiss_reset()
	elif reset_timer>0:reset_timer-=dt
	if pressed=="" and old.is_empty():
		idle+=dt
		if idle>8.5:
			hint_step=book.next_target(selected)
			hint_time=3.2
			idle=0
func _tile(value:int,at:Vector2,size:float) -> void:
	a.sprite(kinds[floori(value/6.0)],at,size,value%6)

func _base(c:Dictionary) -> void:
	g.plate(Rect2(54,201,782,398),Color("#cd9659"),31,8,Color("#fff0c9"),5)
	g.plate(Rect2(865,109,358,585),MILK,42,8,WHITE,4)
	if c.group==2:
		g.plate(Rect2(62,209,766,376),Color("#bbe6f5"),18,0,CLEAR,0)
		for side in [0,1]:
			var cloud:=Vector2(156+563*side,254)
			a.oval(cloud,65,16,Color("#f9ffffcc"))
			a.circle(cloud-Vector2(3,10),30,Color("#f9ffffcc"))
		for x in Pattern.COLS:
			var height:int=Pattern.TOWERS[c.stage][x]
			var top:=center((Pattern.ROWS-height)*Pattern.COLS+x)-Vector2(0,39)
			a.poly([top+Vector2(-37,3),top+Vector2(0,-18),top+Vector2(37,3)],CORAL,6)
	else:
		for i in Pattern.CELLS:
			var p:=center(i)
			var fill:=Color("#ffeed3") if book.open_cell(i) else Color("#dff0db")
			if c.goal[i]<0 and c.clues[i]<0:fill=Color("#f4d9aa")
			g.plate(Rect2(p-Vector2.ONE*46,Vector2.ONE*92),fill,15,0,Color("#ffe3af"),1)
	if c.group==1:
		var start_line:=Vector2(61,400) if c.horizontal else Vector2(445,211)
		var end_line:=Vector2(829,400) if c.horizontal else Vector2(445,590)
		a.line(start_line,end_line,SKY,7)
		for i in 19:a.circle(start_line.lerp(end_line,i/18.0),2.5,WHITE)

func _placed(c:Dictionary) -> void:
	for i in Pattern.CELLS:
		var p:=center(i)
		var value:=book.tile(i)
		if value<0:
			if not book.open_cell(i):continue
			if c.group==2:g.plate(Rect2(p-Vector2.ONE*42,Vector2.ONE*84),Color("#fff1d0"),13,0,Color("#fffdf8"),2)
			a.circle(p,11,Color("#dba265"))
			a.circle(p+Vector2(0,2),8,Color("#ffc984"))
			continue
		if c.group!=2 and book.open_cell(i) and not book.same(i):
			g.draw_arc(p,39,0,TAU,32,GOLD,5,true)
		var size:=103.0 if c.group==2 else 76.0
		var lift:=0.0
		if a.motion:
			if recent==i and pulse>0:size+=sin(pulse*PI/.23)*8
			if celebrate>0:lift=sin(celebrate*PI/1.5)*maxf(0,sin(celebrate*6-i*.41))*9
		if c.group!=2:a.shadow(p+Vector2(0,34),68,8)
		_tile(value,p-Vector2(0,lift),size)
		if c.group==2:
			for side in [-1,1]:
				g.plate(Rect2(p+Vector2(16*side-9,-11-lift),Vector2(18,24)),Color("#fff4b9"),5,2,WHITE,2)

# 图案和文字共用整块热区。不会读按钮文字时，也可以按花串、镜面、小楼找到玩法。
func _tool_button(id:String,rect:Rect2,title:String,fill:Color) -> void:
	var point:=rect.get_center()
	var icon:=Vector2(rect.position.x+30,point.y)
	var wide:=id.begins_with("group") or id=="gift"
	var width:=rect.size.x-(72.0 if wide else 56.0)
	var text_at:=point+Vector2(23 if wide else 16,-2)
	g.pill(rect,"",fill,32)
	if wide:icon.x+=10
	match id:
		"group0":
			a.line(icon-Vector2(22,0),icon+Vector2(22,0),WHITE,5)
			a.bead(icon-Vector2(18,0),10,GOLD,false)
			a.bead(icon+Vector2(18,0),10,GOLD,false)
			a.sprite("flower",icon,39,0)
		"group1":
			a.line(icon-Vector2(0,22),icon+Vector2(0,22),WHITE,5)
			for side in [-1,1]:a.bead(icon+Vector2(side*17,0),11,GOLD)
		"group2":
			for col in 3:
				var p:=icon+Vector2((col-1)*17,12)
				for row in range(col+1):
					g.plate(Rect2(p-Vector2(7,7+row*15),Vector2(14,14)),GOLD if col!=1 else CORAL,3,1,WHITE,1)
		"gift":
			icon.x+=19
			a.sprite("flower",icon,65,2)
			a.sprite("leaf",icon+Vector2(18,11),32,3)
		"undo","redo":a.return_arrow(icon,id=="undo")
		"prev","next","back":
			var direction:=-1 if id=="next" else 1
			var tip:=icon-Vector2(direction*6,0)
			for side in [-1,1]:a.line(tip,icon+Vector2(direction*7,side*13),WHITE,6)
			if id=="back":a.line(tip,icon+Vector2(19,0),WHITE,5)
	g.label(title,text_at+Vector2(0,2),32,Color("#734f4866"),width)
	g.label(title,text_at,32,WHITE,width)


func _buttons(c:Dictionary) -> void:
	var count:=book.count()
	var done:bool=count==c.total
	g.label("%d / %d"%[count,c.total],Vector2(1044,160),40,INK,188)
	if done:a.check(Vector2(944,163),29)
	else:g.star(Vector2(944,161),26,GOLD)
	g.pill(Rect2(226,619,139,72),"%d / %d"%[c.stage+1,Pattern.PER_GROUP],Color("#8c664d"),32)
	for btn in controls:
		var id:String=btn.id
		var pos:Vector2=btn.at
		var fill:=SKY
		var text:String=btn.title
		if id.begins_with("pick"):
			var code:=int(id.substr(4))
			g.plate(btn.rect.grow(-3),Color("#ffe8a4") if code==selected else WHITE,22,5,GOLD if code==selected else Color("#f6dec1"),5 if code==selected else 2)
			_tile(book.code(code),pos,92)
			if selected==code:a.check(pos+Vector2(35,33),16,TEAL)
			continue
		if id.begins_with("group"):fill=TEAL if int(id.substr(5))==c.group else TAN
		if id in ["undo","redo"] and c[id].is_empty():fill=Color("#bfaa8f")
		if id=="back":fill=Color("#a97657")
		if id=="reset":
			fill=CORAL if reset_timer>0 else TAN
			if reset_timer>0:text="再点重新搭"
		if id=="gift":fill=TEAL if done else Color("#ad8dcc")
		if id==pressed:fill=fill.darkened(.10)
		if id=="reset":g.pill(btn.rect,text,fill,33)
		else:_tool_button(id,btn.rect,text,fill)
	if not done:return
	for i in 3:g.star(Vector2(916+i*126,566),14 if i!=1 else 19,GOLD)

func _hint() -> void:
	if hint_step.size()!=2:return
	var start_at:=_piece(hint_step[0])
	var end_at:=center(hint_step[1])
	var ring:float=41+sin(a.time*5)*3 if a.motion else 43
	for p in [start_at,end_at]:
		g.draw_arc(p,ring,0,TAU,36,WHITE,9,true)
		g.draw_arc(p,ring,0,TAU,36,GOLD,4,true)
	if not a.motion:
		var span:=end_at-start_at
		var dist:=span.length()
		if dist>96.0:
			var dir:=span/dist
			var a0:=start_at+dir*48.0
			var a1:=end_at-dir*48.0
			g.draw_dashed_line(a0,a1,Color("#fff7dfdd"),10.0,14.0)
			g.draw_dashed_line(a0,a1,GOLD,5.0,14.0)
			var perp:=dir.orthogonal()
			var tip:=a1+dir*8.0
			var wing_a:=a1-dir*14.0+perp*14.0
			var wing_b:=a1-dir*14.0-perp*14.0
			a.poly([tip,wing_a,wing_b],WHITE,3)
			a.poly([tip-dir*3.0,wing_a-perp*3.0,wing_b+perp*3.0],GOLD,2)
		return
	var at:=start_at.lerp(end_at,smoothstep(.12,.83,fposmod(4.1-hint_time,2.0)*.5))
	a.circle(at,36,Color("#fff7dfb8"))
	_tile(book.code(hint_step[0]),at,64)
	a.line(at+Vector2(12,22),at+Vector2(23,47),INK,16)
	a.line(at+Vector2(12,22),at+Vector2(23,47),WHITE,10)

func draw() -> void:
	var c:=book.card()
	_base(c)
	_placed(c)
	_buttons(c)
	if hint_time>0 and pressed=="" and old.is_empty():_hint()
	if dragging:_tile(book.code(int(pressed.substr(4))),pointer-Vector2(0,38),122)
