extends "res://math/voyage/icons.gd"
## 一排是车票，一排是车内的真实座位。空位、乘客和刚下车的脚印使用相同的座号。
const Layout=preload("res://math/voyage/layout.gd")
const Lines=preload("res://math/voyage/lines.gd")
const Lane=preload("res://math/voyage/roadway.gd")
const Bus=preload("res://math/voyage/bus.gd")
const Ride=preload("res://math/voyage/ride.gd")
const POWDER:=Color("#fff7df")
const LOOP:=Color("#e1c390")
const PAIRS:=[Color("#de4a77"),Color("#247fc0"),Color("#8351b4")]

static func livery(i:int) -> Color:
	return Color.hex((Bus.PAINT[i]<<8)|255)

func _destination(g,run,group:Dictionary,p:Vector2,r:float) -> void:
	if group.dest==run.road.home:house(g,p,r)
	else:place(g,p,r,run.road.world)

func tickets(g,run) -> void:
	var top:=Layout.TOP
	g.plate(top,POWDER,25,4,WHITE,3)
	var title:String=Lines.WORLDS[run.road.world]+"  ·  "+(Lines.trip(run.road.id)[0] if not run.road.free else "自由开车")
	g.label(title,Vector2(1112,134),26,INK,279)
	var w:float=280.0/run.road.groups.size()
	var r:=minf(w*.203,20.3)
	for i in run.road.groups.size():
		var group:Dictionary=run.road.groups[i]
		var p:=Vector2(972+w*(i+.5),181)
		var aboard:bool=bool(run.car.took&(1<<i))
		var sent:bool=bool(run.car.sent&(1<<i))
		var panel:=Color("#d4f2dc") if sent else (Color("#ffdf91") if aboard else Color("#f7e8c7"))
		box(g,p,Vector2(minf(w-4,143),54),15,panel)
		var offset:=minf(w*.255,39)
		var q:=p-Vector2(offset,0)
		friend(g,q,r,group.kind)
		if w>80:
			ball(g,q+Vector2(14,11),10,TEAL,POWDER,1.4)
			g.label(str(group.size),q+Vector2(14,11),16,WHITE,17)
		if sent:check(g,p,8.5,GREEN)
		elif group.before!=0 and run.approach(run.car,i) in ["before","after"]:lock(g,p,8.5)
		else:arrow(g,p,Vector2.RIGHT,minf(w*.079,9.6),SOFT)
		_destination(g,run,group,p+Vector2(offset,0),r)

func _badge(g,p:Vector2,n:int,c:Color) -> void:
	ball(g,p,12.1,c,WHITE,1.92)
	g.label(str(n),p,18,WHITE,19)

func _seats(g,run) -> void:
	var seats:Array=g.model.scene.phase.seats
	var filled:=seats.size()-seats.count(-1)
	var task:String=run.question.get("kind","")
	var tint:=livery(g.model.store.paint)
	for x in [1016,1209]:
		box(g,Vector2(x,464),Vector2(46,26),9,INK)
		box(g,Vector2(x,465),Vector2(26,10),5,LOOP)
	g.plate(Layout.CABIN,tint,35,4,WHITE,3)
	box(g,Vector2(1112,251),Vector2(250,37),17,DEEP)
	var label_:="乘客 %d   ·   空座 %d"%[filled,seats.size()-filled]
	if task!="":
		label_={"empty":"找空座","new":"谁刚上车","vacated":"哪儿空出来了","riders":"点点乘客","compare":"哪边多"}[task]
	g.label(label_,Vector2(1112,250),25,WHITE,232)
	var occupied:=[]
	var vacant:=[]
	for i in seats.size():
		if seats[i]>=0:occupied.append(i)
		else:vacant.append(i)
	var show_pairs:bool=g.model.paired and task=="compare"
	for i in seats.size():
		var p:=Layout.seat(i,seats.size())
		var occupied_here:bool=seats[i]>=0
		var bit:=1<<i
		var chosen:bool=bool(run.lights&bit)
		var pressed:bool=g.model.hands.key=="seat/"+str(i)
		if pressed:p.y+=3
		var dim:=Color("#24526a")
		var white_slot:=POWDER if occupied_here else Color("#eaf9f5")
		var rim:=GREEN if chosen else WHITE
		if show_pairs:
			var pair_no:int=occupied.find(i) if occupied_here else vacant.find(i)
			if pair_no<mini(occupied.size(),vacant.size()):rim=PAIRS[pair_no]
			else:rim=HONEY
		box(g,p+Vector2(0,4),Vector2(76,74),20,dim)
		box(g,p,Vector2(77,73),20,Color("#ffe277") if chosen else white_slot,rim,3.4)
		if occupied_here:
			friend(g,p,26.4,run.road.groups[seats[i]].kind)
		elif task=="vacated" and run.question.target&bit:feet(g,p,24.7)
		else:chair(g,p,23.5)
		if task=="new" and run.question.target&bit and not chosen:
			g.star(p+Vector2(-24,-18),10,AMBER)
		if chosen:
			ball(g,p+Vector2(25,-19),12,GREEN,WHITE,1.9)
			check(g,p+Vector2(25,-19),8,WHITE)
		elif show_pairs:
			var number:int=occupied.find(i) if occupied_here else vacant.find(i)
			if number<mini(occupied.size(),vacant.size()):
				_badge(g,p+Vector2(25,-19),number+1,PAIRS[number])
			else:g.star(p+Vector2(23,-18),12,AMBER)
	if task!="" and task!="compare":
		var n:=Ride.mask_count(run.lights)
		for i in seats.size():
			var p:=Vector2(1112+(i-(seats.size()-1)*.5)*28,450)
			ball(g,p,7.67,GREEN if n>i else tint.darkened(.26),WHITE,1.8)
	else:
		box(g,Vector2(1112,450),Vector2(134,10),5,tint.darkened(.21))
		for side in [-1,1]:
			ball(g,Vector2(1112+side*108,450),7.3,SUN,WHITE,2)

func _done(g) -> void:
	var run=g.model.run
	g.plate(Layout.CABIN,PAPER,34,5,WHITE,3)
	var p:=Vector2(1112,315)
	ball(g,p,62,PALE,AMBER,3.4)
	ball(g,p,53,WHITE,HONEY,3.4)
	place(g,p,40,run.road.world)
	g.label(Lines.PLACES[run.road.world]+"到了",Vector2(1112,397),30,INK,275)
	var n:=0
	for team in run.road.groups:n+=team.size
	g.label("送到 "+str(n)+" 位朋友",Vector2(1112,438),25,TEAL,257)

func twinkle(g) -> void:
	var p:=Vector2(1112,315)
	for s in [-1,1]:
		var k:float=sin(g.model.clock*3+s)*2.5 if g.model.hub.motion else 0
		g.star(p+Vector2(90*s,-24+k),17,HONEY)
		g.star(p+Vector2(109*s,16-k),9,RED)

func _itinerary(g,run) -> void:
	var center:=Layout.TAPE.get_center()
	var gap:float=455.0/(run.road.groups.size()+1)
	var x:=center.x-227
	for i in range(1,30):
		ball(g,Vector2(x+455*i/30.0,center.y),3.6,LOOP)
	coach(g,Vector2(x,center.y),34,livery(g.model.store.paint))
	for i in run.road.groups.size():
		var p:=Vector2(x+gap*(i+1),center.y)
		ball(g,p,30,POWDER,LOOP,2)
		friend(g,p,21,run.road.groups[i].kind)
		if run.road.groups[i].dest==run.road.home:house(g,p+Vector2(22,19),13.5)
	place(g,Vector2(x+455,center.y),30,run.road.world)

func _tape(g,run) -> void:
	var planned:bool=run.coding and not g.model.finished
	var t:=Layout.TAPE
	box(g,t.get_center(),t.size,29,Color("#f1c887") if planned else PAPER)
	if not planned and run.path.is_empty():
		_itinerary(g,run)
		return
	var seq:Array=run.tape if planned else []
	if not planned:
		for i in range(maxi(0,run.history.size()-7),run.history.size()):
			seq.append(run.history[i+1].head if i+1<run.history.size() else run.car.head)
	var source:=-1
	if g.model.hands.dragging:source=int(g.model.hands.key.get_slice("/",1))
	for i in 7:
		var p:=Layout.slot(i)
		if planned:
			box(g,p,Vector2(70,69),18,Color("#dda765") if i>=seq.size() else POWDER)
			if i>=seq.size():
				if i==seq.size():
					box(g,p,Vector2(68,68),18,Color("#fce2ae"),WHITE,2)
					for axis in [Vector2.RIGHT,Vector2.DOWN]:
						g.draw_line(p-axis*10,p+axis*10,AMBER,4,true)
				else:ball(g,p,5,PALE)
				continue
		elif i>=seq.size():
			ball(g,p,4.51,LOOP)
			continue
		var head:int=seq[i]
		var color:Color=[GREEN,SEA,PLUM,RED][head]
		if i==source:color=color.lightened(.65)
		if planned:
			if i==0 and g.model.scene.transit.busy() and not g.model.scene.transit.reverse:
				box(g,p,Vector2(74,74),19,SUN,WHITE,3)
			arrow(g,p+Vector2(3,2),Lane.AXIS[head],23,color)
			_badge(g,p+Vector2(-23,-22),i+1,TEAL)
		else:
			ball(g,p,25.63,WHITE,LOOP,2)
			arrow(g,p,Lane.AXIS[head],17,color)
			if i<seq.size()-1:ball(g,p+Vector2(39,0),4.04,LOOP)
	if source>=0:
		var point:Vector2=g.model.hands.point
		box(g,point,Vector2(68,68),20,TEAL,WHITE,3)
		arrow(g,point,Lane.AXIS[seq[source]],22,WHITE)

func road(g) -> void:
	tickets(g,g.model.run)
	if g.model.finished:_done(g)
	else:_seats(g,g.model.run)
	_tape(g,g.model.run)

func atlas(g) -> void:
	g.plate(Rect2(961,109,303,360),PAPER,34,4,WHITE,3)
	var p:=Vector2(1020,160)
	ball(g,p,36,WHITE,HONEY,3)
	place(g,p,26,g.model.world)
	g.label(Lines.WORLDS[g.model.world],Vector2(1153,159),34,INK,169)
	for i in 5:
		var a:Vector2=g.model.controls.at("stage/"+str(i))
		var b:Vector2=g.model.controls.at("stage/"+str(i+1))
		if i!=2:g.draw_line(a,b,AMBER,9,true)
	for j in 6:
		var q:Vector2=g.model.controls.at("stage/"+str(j))
		var id:int=g.model.world*6+j
		var earned:bool=g.model.store.completed.has(id)
		var now:bool=id==g.model.store.course
		var top:=GREEN if earned else (TEAL if now else WHITE)
		var edge:=HONEY if now else PALE
		if g.model.hands.key=="stage/"+str(j):q.y+=4
		box(g,q+Vector2(0,33),Vector2(13,44),5,SOFT)
		box(g,q+Vector2(0,51),Vector2(47,9),4,AMBER)
		ball(g,q,39,edge)
		ball(g,q,33,top,WHITE,2.5)
		g.label(str(j+1),q,35,WHITE if earned or now else INK,52)
		if earned:
			ball(g,q+Vector2(25,-24),13,SUN,WHITE,2.2)
			check(g,q+Vector2(25,-24),8.52,SOFT)
	if not g.model.run.road.free:
		coach(g,Vector2(671,645),31,livery(g.model.store.paint))
		g.label(str(g.model.store.completed.size())+" / 36",Vector2(802,645),30,INK,159)

func album(g) -> void:
	g.plate(Rect2(961,109,303,359),PAPER,34,4,WHITE,3)
	if g.model.item.is_empty():
		coach(g,Vector2(1112,218),68,livery(g.model.store.paint))
		g.label("还没有收藏" if g.model.stars else "还没有路线",Vector2(1112,321),32,INK,265)
		g.label("开车后点爱心" if g.model.stars else "先去开一段路吧",Vector2(1112,376),26,TEAL,267)
		return
	var run=g.model.film
	var id:int=g.model.item.id
	g.label(Lines.WORLDS[run.road.world],Vector2(1112,149),32,INK,272)
	g.label("自由开车" if run.road.free else Lines.trip(id)[0],Vector2(1112,192),25,TEAL,271)
	coach(g,Vector2(1064,268),43,livery(g.model.item.paint))
	arrow(g,Vector2(1117,268),Vector2.RIGHT,13,SOFT)
	place(g,Vector2(1161,268),31,run.road.world)
	var k:int=run.path.length()
	var n:int=g.model.item.path.length()
	var track:=Rect2(987,333,250,13)
	box(g,track.get_center(),track.size,6,LOOP)
	var width:=maxf(1,track.size.x*k/maxi(1,n))
	box(g,track.position+Vector2(width/2,6.5),Vector2(width,13),6,GREEN)
	g.label(("走了 %d / %d 段"%[k,n]) if g.model.movie else ("共 "+str(n)+" 段路"),Vector2(1112,372),25,INK,275)
	var words:="收藏" if g.model.stars else "最近"
	g.label(words+"   "+str(g.model.index+1)+" / "+str(g.model.items().size()),Vector2(1112,427),28,TEAL,256)
