extends RefCounted
## 木轨、支架、球和小碗由 3D 相机呈现。这里仅绘制孩子可操作的工具、图标和提示。
const Kit=preload("res://math/marble/catalog.gd")
const Track=preload("res://math/marble/track.gd")
const Lines=preload("res://math/marble/lines.gd")
const WHITE:=Color.WHITE
const INK:=Color("#643d32")
const TEAL:=Color("#169987")
const BLUE:=Color("#338ed0")
const CORAL:=Color("#ee6452")
const PURPLE:=Color("#8c61ca")
const PINK:=Color("#dc5283")
const GOLD:=Color("#ffbf40")
const MILK:=Color("#fff4d8")
const MODE_COLORS:=[TEAL,BLUE,PURPLE,PINK,Color("#e58032")]
const TOOL_COLORS:=[WHITE,TEAL,Color("#ee8d40"),PURPLE,PINK,BLUE,CORAL]
var g
var a

# 红心和蓝星使用两种轮廓，颜色之外也能辨认球的种类。
static func marble(view,clay,p:Vector2,r:float,hue:int,dim:bool=false) -> void:
	var color:=Color("#f25164") if hue==0 else Color("#278cd2")
	clay.circle(p,r+1.7,WHITE)
	clay.bead(p,r,color.lightened(.64) if dim else color,false)
	if hue==0:
		clay.circle(p+r*Vector2(-.23,-.15),.31*r,WHITE)
		clay.circle(p+r*Vector2(.23,-.15),.31*r,WHITE)
		clay.poly([p+r*Vector2(-.5,0),p+r*Vector2(.5,0),p+r*Vector2(0,.55)],WHITE)
	else:view.star(p,.67*r,WHITE)
	if r>=19:clay.shine(p+Vector2(-.54,-.55)*r,r*.10)

static func _tube(clay,path:Array,c:Color,w:float) -> void:
	for layer in 3:
		var shift:=Vector2(0,.16*w) if layer==0 else Vector2.ZERO
		var thickness:float=w if layer<2 else w*.55
		var shade:Color=c.darkened(.27) if layer==0 else (c if layer==1 else MILK)
		for i in range(1,path.size()):clay.line(path[i-1]+shift,path[i]+shift,shade,thickness)

# 小街门牌和选择装置的卡片采用同一个袖珍轨道玩具。
static func toy(view,clay,p:Vector2,size:float,kind:int) -> void:
	var color:Color=MODE_COLORS[kind]
	clay.oval(p+Vector2(0,49)*size,124*size,15*size,Color("#583b2722"))
	for col in [-1,1]:
		var foot:Vector2=p+Vector2(77*col,42)*size
		clay.line(foot,foot-Vector2(0,62 if col==-1 else 30)*size,Color("#b36a40"),23*size)
		clay.line(foot,foot-Vector2(0,62 if col==-1 else 30)*size,Color("#edaf63"),16*size)
		clay.line(foot-Vector2(16,0)*size,foot+Vector2(16,0)*size,color,15*size)
	var path:=[p+Vector2(-102,-36)*size,p+Vector2(-52,-36)*size,p+Vector2(0,-7)*size,p+Vector2(58,16)*size,p+Vector2(98,16)*size]
	if kind==Kit.REPAIR:
		_tube(clay,path.slice(0,2),color,32*size)
		_tube(clay,path.slice(3,5),color,32*size)
		_tube(clay,[path[1]-Vector2(0,15)*size,path[2]-Vector2(0,15)*size,path[3]-Vector2(0,15)*size],GOLD,30*size)
	else:_tube(clay,path,color,32*size)
	if kind in [Kit.DIVIDE,Kit.COLOR,Kit.FREE]:
		_tube(clay,[path[2],p+Vector2(44,-41)*size,p+Vector2(91,-41)*size],PURPLE if kind==Kit.FREE else color,27*size)
		clay.bead(path[2],15*size,GOLD)
	marble(view,clay,p+Vector2(-81,-65)*size,25*size,0)
	if kind==Kit.GUESS:
		clay.bead(p+Vector2(91,-28)*size,33*size,BLUE)
		view.label("？",p+Vector2(91,-27)*size,roundi(49*size),WHITE)
	else:
		marble(view,clay,p+Vector2(77,-10)*size,21*size,0 if kind==Kit.DIVIDE else 1)
		if kind in [Kit.DIVIDE,Kit.COLOR,Kit.FREE]:marble(view,clay,p+Vector2(70,-67)*size,18*size,0)

func draw(v) -> void:
	g=v.g
	a=v.a
	if v.menu:
		_menu(v)
		return
	_board(v)
	_panel(v)
	_pointer(v)

func _menu(v) -> void:
	for item in v.controls:
		var p:Vector2=item.at
		var rect:Rect2=item.rect
		if v.down==item.id:
			p.y+=4
			rect.position.y+=4
		if item.id=="dismiss":
			g.plate(rect,MILK,39,5)
			_chevron(p,-1,CORAL)
			continue
		var id:=int(item.id.get_slice("/",1))
		var color:Color=MODE_COLORS[id]
		var chosen:bool=v.book.group()==id
		var tint:=color.lightened(.81)
		g.plate(rect,MILK,35,8,GOLD if chosen else WHITE,6)
		g.plate(Rect2(p-Vector2(151,109),Vector2(302,154)),tint,27,0,color.lightened(.36),3)
		toy(g,a,p-Vector2(0,22),.90,id)
		g.pill(Rect2(p+Vector2(-127,53),Vector2(254,58)),item.title,color,32)
		for j in Kit.GROUP_SIZES[id]:
			var page:Dictionary=v.book.pages[Kit.group_base(id)+j]
			var marker:=p+Vector2((j-(Kit.GROUP_SIZES[id]-1)*.5)*30,30)
			var complete:bool=page.done if id!=Kit.FREE else page.grid.count(0)<Kit.SIZE
			a.circle(marker,12,WHITE)
			if complete:g.star(marker,12,Color("#ffad22"))
			else:a.circle(marker,7,color.lightened(.54))
		if chosen:a.check(p+Vector2(139,-94),23,color)

func _chevron(p:Vector2,side:int,c:Color) -> void:
	for dy in [-1,1]:a.line(p+Vector2(8*side,0),p+Vector2(-7*side,dy*15),c,9)

func _pointer_arrow(p:Vector2,out:int,c:Color) -> void:
	var dir:=Vector2.RIGHT if out==Kit.EAST else Vector2.DOWN
	var n:=dir.orthogonal()
	a.line(p-dir*10,p+dir*10,c,6)
	for t in [-1,1]:a.line(p+dir*10,p+dir*2+n*8*t,c,6)

func _flag(p:Vector2,sz:float=1) -> void:
	a.line(p+Vector2(0,19)*sz,p-Vector2(0,29)*sz,WHITE,8*sz)
	a.line(p+Vector2(0,19)*sz,p-Vector2(0,29)*sz,INK,4*sz)
	a.poly([p+Vector2(1,-28)*sz,p+Vector2(37,-17)*sz,p+Vector2(1,-4)*sz],CORAL,4*sz,WHITE)
	a.bead(p-Vector2(0,31)*sz,5*sz,GOLD)

func _tool(p:Vector2,tool:int,sz:float=1) -> void:
	var color:Color=TOOL_COLORS[tool]
	if tool==5:
		a.arc(p,15,-PI*.85,PI*.82,BLUE,6)
		a.poly([p+Vector2(-20,2),p+Vector2(-22,20),p+Vector2(-3,16)],BLUE,2)
		return
	if tool==6:
		a.poly([p+Vector2(-19,1),p+Vector2(19,1),p+Vector2(14,16),p+Vector2(-14,16)],CORAL,4)
		a.line(p+Vector2(0,1),p-Vector2(0,17),CORAL,6)
		for dx in [-1,1]:a.line(p-Vector2(0,2),p+Vector2(8*dx,-9),CORAL,5)
		return
	var end:=p+Vector2(28,0)*sz
	var path:=[p+Vector2(-28,0)*sz,end]
	if tool==Kit.BEND:
		path=[]
		for i in 7:path.append(p+(Vector2(-20,18)+Vector2.from_angle((i/6.0-1)*PI*.5)*37)*sz)
	elif tool>=Kit.SWITCH:
		path=[p+Vector2(-28,-8)*sz,p+Vector2(23,-8)*sz]
		_tube(a,[p-Vector2(10,8)*sz,p+Vector2(2,0)*sz,p+Vector2(2,19)*sz],color,18*sz)
	_tube(a,path,color,19*sz)
	if tool==Kit.SWITCH:
		a.bead(p-Vector2(9,7)*sz,10*sz,GOLD)
		a.line(p-Vector2(8,7)*sz,p+Vector2(6,-9)*sz,PURPLE,5*sz)
	elif tool==Kit.SORT:
		marble(g,a,p+Vector2(26,-9)*sz,12*sz,0)
		marble(g,a,p+Vector2(3,18)*sz,12*sz,1)

func _ring(p:Vector2,r:float,c:Color=GOLD) -> void:
	a.arc(p,r,0,TAU,WHITE,9)
	a.arc(p,r,0,TAU,c,5)

func _board(v) -> void:
	var card:Dictionary=v.book.current()
	var live:bool=v.phase in [v.Phase.ROLLING,v.Phase.PAUSED]
	for i in card.editable:
		var p:=Track.project(Track.center(i))
		var code:int=v.book.layout()[i]
		if code==0 and not live:
			var tint:=Color("#bb7a32")
			a.line(p-Vector2(10,0),p+Vector2(10,0),tint,5)
			a.line(p-Vector2(0,10),p+Vector2(0,10),tint,5)
			if card.group!=Kit.FREE:
				for j in 8:a.arc(p,31,j*TAU/8,j*TAU/8+.49,GOLD,5)
		if code>=5:
			if Kit.kind(code)==Kit.SORT:
				for out in 2:
					var q:=p+(Vector2(50,-21) if out==Kit.EAST else Vector2(27,32))
					marble(g,a,q,13,0 if out==Kit.exit_for(code,0,0) else 1)
			else:
				var out:=Kit.exit_for(code,0,0)
				if v.world.model!=null:out=v.world.model.last_outputs.get(i,out)
				var button:=p+Vector2(-41,-26)
				a.bead(button,19,PURPLE,false)
				_pointer_arrow(button,out,WHITE)
		if v.focus==i and v.pulse>0 and a.motion:_ring(p,37+(1.0-v.pulse/.35)*9,TEAL)
	if v.phase==v.Phase.LANDED and v.run.issue>=0:_ring(Track.project(Track.center(v.run.issue)),41,CORAL)
	if not v.trace.is_empty():
		var last:=Track.project(Track.ready())
		for cell in v.trace:
			var point:=Track.project(Track.center(cell))
			a.line(last,point,Color("#ffffffc7"),12)
			a.line(last,point,Color("#ebab36b8"),6)
			last=point
		a.line(last,v.pointer,Color("#f7ac49cc"),7)
	var goals:=Track.goals(card)
	for col in Kit.COLS:
		var center:=Track.project(Track.cup(col))
		if card.group==Kit.GUESS:
			if v.book.page().guess==col:
				_flag(center+Vector2(-40,-33))
				_ring(center,45,TEAL if v.won else GOLD)
			elif not live and v.hint_time>0 and v.hint_step.action=="trace":a.arc(center,42,.1,PI-.1,GOLD,6)
		var red:int=goals[col][0]
		var blue:int=goals[col][1]
		var n:=red+blue
		if n==0:continue
		var q:=center+Vector2(0,23)
		g.plate(Rect2(q-Vector2(n*15+6,16),Vector2(30*n+12,32)),MILK,15,2,WHITE,2)
		for i in n:marble(g,a,q+Vector2((i-(n-1)*.5)*30,0),11,0 if i<red else 1)
		if v.phase==v.Phase.LANDED and v.run.bins[col]==goals[col]:a.check(q+Vector2(-53,-47),15)

func _panel(v) -> void:
	var card:Dictionary=v.book.current()
	var row:Dictionary=v.book.page()
	var tint:Color=MODE_COLORS[card.group]
	var live:bool=v.phase in [v.Phase.ROLLING,v.Phase.PAUSED]
	g.plate(Rect2(971,101,288,598),MILK,38,7,WHITE,5)
	if card.group==Kit.GUESS:
		g.plate(Rect2(994,305,241,281),BLUE.lightened(.83),27,0,BLUE.lightened(.58),4)
		marble(g,a,Vector2(1056,353),24,v.book.colors()[0])
		for i in 9:
			var angle:float=PI*.5*i/8.0
			a.circle(Vector2(1094,404)+Vector2(sin(angle),-cos(angle))*51,4,BLUE)
		_flag(Vector2(1142,451),1.45)
		for i in 3:
			var p:=Vector2(1050+65*i,494)
			a.oval(p,28,17,MODE_COLORS[i])
			a.oval(p-Vector2(0,6),28,13,MILK)
			a.oval(p-Vector2(0,6),22,9,MODE_COLORS[i].lightened(.41))
		g.label("点一下小碗",Vector2(1115,547),30,INK)
	elif card.tools.size()==1:
		var p:=Vector2(1115,456)
		var base:=p+Vector2(-52,0)
		marble(g,a,base,20,v.book.colors()[0])
		for i in 4:a.circle(p+Vector2(-17+i*12,0),4,Color("#cb913c"))
		g.star(p+Vector2(54,0),26,GOLD)
	var complete:bool=row.done if card.group!=Kit.FREE else row.grid.count(0)<Kit.SIZE
	g.label("%d/%d"%[card.index+1,Kit.GROUP_SIZES[card.group]],Vector2(1115,237),33,INK,70)
	if complete:g.star(Vector2(1115,270),13,GOLD)
	for b in v.controls:
		var p:Vector2=b.at
		var rect:Rect2=b.rect
		var depth:=5.0
		if v.down==b.id and not v.dragging:
			rect.position.y+=4
			p.y+=4
			depth=1.0
		var action:String=b.id.get_slice("/",0)
		match action:
			"modes":
				g.plate(rect,tint,28,depth)
				for i in 4:a.circle(p+Vector2(-89+16*(i%2),-8+16*floori(i*.5)),6,WHITE)
				g.label(b.title,p+Vector2(20,0),34,WHITE,166)
			"next","prev":
				var edge:=action=="next"
				g.plate(rect,TEAL if edge and v.won else Color("#f4ab45"),27,depth)
				_chevron(p,1 if edge else -1,WHITE)
			"tool":
				var index:=int(b.id.get_slice("/",1))
				var selected:bool=v.choose==index
				var color:Color=TOOL_COLORS[index]
				if live:color=Color("#c3afa1")
				g.plate(rect,color.lightened(.67 if selected else .87),23,depth,color if selected else color.lightened(.46),5 if selected else 3)
				if index>=5:
					_tool(p-Vector2(29,0),index)
					g.label(b.title,p+Vector2(20,0),27,INK,56)
				elif rect.size.x>200:
					_tool(p-Vector2(49,0),index,1.24)
					g.label(b.title,p+Vector2(53,0),31,INK)
				else:
					_tool(p-Vector2(0,17),index)
					g.label(b.title,p+Vector2(0,28),27,INK)
				if selected:a.check(rect.position+Vector2(14,15),13,color)
			"copy":g.pill(rect,b.title,TEAL,30)
			"queue":
				g.plate(rect,tint,25,depth)
				_pointer_arrow(p+Vector2(93,0),Kit.EAST,WHITE)
				_sequence(v,p-Vector2(19,0))
			"play":
				var title:="放球"
				var color:=TEAL if v.book.can_start() else BLUE
				if v.phase==v.Phase.ROLLING:
					title="暂停"
					color=CORAL
				elif v.phase==v.Phase.PAUSED:title="继续"
				elif v.phase==v.Phase.LANDED:title="再放一次"
				g.plate(rect,color,35,depth,WHITE,4)
				var icon:=p-Vector2(78,0)
				if v.phase==v.Phase.ROLLING:
					for dx in [-1,1]:a.line(icon+Vector2(dx*8,-13),icon+Vector2(dx*8,13),WHITE,9)
				else:
					a.poly([icon+Vector2(-10,-17),icon+Vector2(16,0),icon+Vector2(-10,17)],WHITE,4)
				g.label(title,p+Vector2(22,0),35,WHITE,151)
			_:
				var title:String=b.title
				var color:=Color("#397f97")
				var disabled:=false
				match action:
					"undo":disabled=live or row.past.is_empty()
					"redo":disabled=live or row.next.is_empty()
					"reset":
						color=CORAL
						if live:title="收球"
						elif v.reset_left>0:title="确定"
						else:disabled=v.book.empty()
					"pace":
						if v.slow:
							title="慢放"
							color=PURPLE
						else:title="正常"
					"rewind":
						color=PURPLE
						disabled=not row.tested and v.run.is_empty()
				if disabled:color=Color("#a49384")
				g.plate(rect,color,28,depth)
				var q:=p-Vector2(rect.size.x*.29,0)
				match action:
					"undo","redo":a.return_arrow(q,action=="undo")
					"reset":
						if live:a.line(q-Vector2(0,3),q+Vector2(0,3),WHITE,18)
						elif v.reset_left>0:g.label("？",q,32,WHITE)
						else:
							a.arc(q,13,-PI*.55,PI,WHITE,5)
							a.line(q+Vector2(-13,-1),q+Vector2(-21,5),WHITE,5)
							a.line(q+Vector2(-13,-1),q+Vector2(-7,8),WHITE,5)
					"rewind":
						for x in [-8,7]:a.poly([q+Vector2(x+6,-10),q+Vector2(x-6,0),q+Vector2(x+6,10)],WHITE,3)
					"pace":
						a.circle(q,15,WHITE)
						a.line(q,q-Vector2(0,9),color,4)
						a.line(q,q+Vector2(8,4),color,4)
				g.label(title,p+Vector2(16,0),28,WHITE,rect.size.x-47)
	if card.group!=Kit.FREE and not v.won:
		g.plate(Rect2(996,612,238,70),Color("#f2daa7"),29,0,WHITE,2)
		_sequence(v,Vector2(1115,647))

func _sequence(v,p:Vector2) -> void:
	var queue:Array=v.book.colors()
	var pitch:=minf(37,174.0/maxi(1,queue.size()))
	for i in queue.size():
		var spent:bool=not v.run.is_empty() and i<v.run.paths.size() and v.time>v.run.paths[i].start+.1
		marble(g,a,p+Vector2((i-(queue.size()-1)*.5)*pitch,0),pitch*.404,queue[i],spent)

func _pointer(v) -> void:
	if v.phase in [v.Phase.ROLLING,v.Phase.PAUSED]:return
	if v.dragging and v.book.group()!=Kit.GUESS:
		var tool:=0
		if v.down.begins_with("tool/"):tool=int(v.down.get_slice("/",1))
		if v.down.begins_with("slot/"):
			var id:=int(v.down.get_slice("/",1))
			if v.book.can_edit(id):tool=Kit.kind(v.book.layout()[id])
		if tool>0:
			var dest:int=v.drop_target(v.pointer)
			if dest>=0 and v.book.can_edit(dest):_ring(Track.project(Track.center(dest)),37,TEAL)
			var p:Vector2=v.pointer-Vector2(0,33)
			a.circle(p,45,Color("#fffdf5ee"))
			_tool(p,tool,1.13)
		return
	if v.hint_time<=0 or v.down!="" or v.won:return
	var step:Dictionary=v.hint_step
	var from:Vector2
	var to:Vector2
	match step.action:
		"tool","slot":
			to=Track.project(Track.center(step.cell))
			from=to if step.action=="slot" else v.at("tool/"+str(step.tool))
		"start":
			from=v.at("play")
			to=from
		"trace":
			from=Track.project(Track.ready())
			to=from
		"cup":
			from=Track.project(Track.cup(step.cup))
			to=from
		_:return
	var radius:float=4*sin(a.time*4) if a.motion else 0
	_ring(from,34+radius)
	if from!=to:
		_ring(to,38+radius)
		var steps:=maxi(6,roundi(from.distance_to(to)/19.0))
		for n in range(2,steps-1):
			var pos:=from.lerp(to,n/float(steps))
			a.circle(pos,5.2,WHITE)
			a.circle(pos,3.2,Color("#ec9426"))
	var t:=smoothstep(.16,.77,fposmod(v.hint_time,2.12)/2.12) if a.motion else 0.0
	var point:=to.lerp(from,t) if a.motion else to
	g.draw_math_hand(point)
