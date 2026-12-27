extends RefCounted
## 二维层只放可读标签、手势提示和选组页。货台、吊车、布偶、轨道及心愿样品都由三维视口绘制。
const Rack=preload("res://english/invention/layout.gd")
const Props=preload("res://english/props.gd")
const Orders=Rack.Orders
const Lines=Orders.Lines
const PAPER:=Color("fff9e9")
const WHITE:=Color("fffefe")
const CREAM:=Color("ffedc4")
const INK:=Color("623d35")
const JADE:=Color("0f8279")
const MINT:=Color("36b8a4")
const BLUE:=Color("3478b2")
const CORAL:=Color("d95169")
const HONEY:=Color("ffba34")
const PLUM:=Color("925cc3")
const SHADOW:=Color("68312d35")
const TINT:=[Color("e83f46"),Color("2676e2"),Color("ffcb27"),Color("39b653")]
const TOPIC_COLORS:=[JADE,CORAL,BLUE,PLUM,Color("bf6325"),JADE]
const TOPIC_PAPER:=[Color("e2f8e8"),Color("fff1eb"),Color("e8f6ff"),Color("f2e9ff"),PAPER,Color("e2f8ec")]
const Print=preload("res://english/warmup/print.gd")
const BUTTONS:=Rect2(16,600,1260,110)
var waves:=0.0
var buttons:Print

func mount(g) -> void:
	if not g.is_inside_tree() or DisplayServer.get_name()=="headless":return
	buttons=Print.new()
	# 底栏在 600 以下，和货台不相交。让实时星光画在纸片前面。
	buttons.show_behind_parent=true
	buttons.install(g,BUTTONS,_bottom.bind(g))

func dispose() -> void:
	if buttons==null:return
	buttons.hide()
	buttons.queue_free()
	buttons=null

static func footer_key(g) -> Array:
	if g.library:return []
	var q=g.book
	var key:String=g.hand.key
	if key not in Rack.buttons(q) or not g.hand.pressed(key):key=""
	# 三张自制单会原地编辑，保留数值快照，避免引用同一个数组漏掉颜色、数量切换。
	var next:=[q.data.page,q.data.at,q.data.slot,q.taken.is_empty(),q.complete(),g.voice,key]
	if q.data.page==Orders.MAKE:next.append_array(q.data.made)
	return next

func sync(g) -> void:
	if buttons!=null:buttons.sync(footer_key(g))

static func _dot(g,p:Vector2,r:float,c:Color) -> void:
	g.draw_circle(p,r,c,true,-1,true)

static func _ring(g,p:Vector2,r:float,c:Color,w:float) -> void:
	g.draw_arc(p,r,0,TAU,48,c,w,true)

static func _line(g,p:Vector2,q:Vector2,w:float,c:Color) -> void:
	g.draw_line(p,q,c,w,true)
	_dot(g,p,w*.5,c)
	_dot(g,q,w*.5,c)

static func _oval(g,p:Vector2,w:float,h:float,c:Color) -> void:
	g.draw_set_transform(p,0,Vector2(1,h/w))
	_dot(g,Vector2.ZERO,w,c)
	g.draw_set_transform(Vector2.ZERO)

static func _arrow(g,p:Vector2,d:Vector2,r:float,c:Color) -> void:
	var tip:=p+d*r
	var along:=d.orthogonal()
	_line(g,p-d*r,tip,r*.36,c)
	for s in [-1,1]:_line(g,tip,tip-d*r*.78+along*s*r*.72,r*.36,c)

static func _tick(g,p:Vector2,k:float=1.0) -> void:
	_dot(g,p+Vector2.DOWN*3,19*k,SHADOW)
	_dot(g,p,19*k,WHITE)
	_dot(g,p,16*k,JADE)
	_line(g,p+Vector2(-7,0)*k,p+Vector2(-2.5,5)*k,4*k,WHITE)
	_line(g,p+Vector2(-2.5,5)*k,p+Vector2(7.5,-6)*k,4*k,WHITE)

static func _speaker(g,p:Vector2,c:Color) -> void:
	var poly:=PackedVector2Array()
	for v in [Vector2(-17,-6),Vector2(-10,-6),Vector2(-1,-14),Vector2(-1,14),Vector2(-10,6),Vector2(-17,6)]:
		poly.append(p+v)
	g.draw_colored_polygon(poly,c)
	for i in 2:g.draw_arc(p,8+8*i,-.95,.95,16,c,3.9,true)

static func _replay(g,p:Vector2,c:Color) -> void:
	g.draw_arc(p,15,-2.94,2.49,32,c,5.2,true)
	var tip:=p+Vector2(-15,-1)
	_line(g,tip,tip+Vector2(-5,-11),5,c)
	_line(g,tip,tip+Vector2(11,-4),5,c)

static func _pencil(g,p:Vector2,c:Color) -> void:
	_line(g,p+Vector2(-10,10),p+Vector2(14,-14),13,c)
	_line(g,p+Vector2(-10,10),p+Vector2(7,-7),4,Color("ffce78"))
	_line(g,p+Vector2(-14,14),p+Vector2(-17,17),5,c)

static func _badge(g,p:Vector2,n:int,s:float) -> void:
	_dot(g,p,s*19,WHITE)
	_dot(g,p,s*16.5,TINT[n])
	match n:
		0:
			for side in [-1,1]:_line(g,p+Vector2(0,6*s),p+Vector2(5*side,-4)*s,10*s,WHITE)
		1:g.star(p,11*s,WHITE)
		2:
			for i in 8:
				var d:=Vector2.from_angle(i*TAU/8)*s
				_line(g,p+d*7,p+d*11,2.4*s,INK)
			_dot(g,p,s*5.2,INK)
		3:
			_line(g,p-Vector2(4,-5)*s,p+Vector2(3,-5)*s,12*s,WHITE)
			_line(g,p+Vector2(-9,10)*s,p+Vector2(3,-4)*s,2*s,JADE)

func _button_icon(canvas,g,p:Vector2,key:String,c:Color) -> void:
	match key:
		"topics":
			for i in 4:
				var pt:=p+Vector2(i%2*20-10,i/2*20-10)
				_dot(canvas,pt,8.3,[JADE,CORAL,HONEY,BLUE][i])
		"previous":_arrow(canvas,p,Vector2.LEFT,16,c)
		"next","play","back":_arrow(canvas,p,Vector2.RIGHT,17,c)
		"make":_pencil(canvas,p,c)
		"again":
			if g.book.taken.is_empty() and g.voice:_speaker(canvas,p,c)
			else:_replay(canvas,p,c)
		"listen":_speaker(canvas,p,c)

func _bottom(canvas,g) -> void:
	var q=g.book
	var actions:=Rack.buttons(q)
	for i in actions.size():
		var id:String=actions[i]
		var rect:Rect2=Rack.BOTTOM[i]
		var pressed:bool=g.hand.pressed(id)
		if pressed:rect.position.y+=4
		var p:=rect.get_center()
		var page:=id.begins_with("page")
		var selected:bool=page and i-1==q.data.slot
		var primary:bool=id in ["play","next"] and (q.complete() or id=="play")
		var edge:=HONEY if selected else WHITE
		var paper:=PAPER
		var tone:=JADE
		if id=="make":
			paper=CORAL
			tone=WHITE
		elif primary:
			paper=JADE
			tone=WHITE
		elif id in ["previous","listen"]:tone=BLUE
		elif id=="again":tone=Color("9b542a")
		elif selected:paper=Color("ffe8b6")
		canvas.plate(rect,paper,38,1 if pressed else 6,edge,5 if selected else 3)
		if page:
			var info:=Orders.parts(q.data.made[i-1])
			_badge_preview(canvas,p,info)
			if selected:_tick(canvas,rect.position+Vector2(27,17),.84)
			continue
		var text:String=Lines.FOOT[id]
		if id=="again" and q.taken.is_empty():text=Lines.REPEAT if g.voice else Lines.LOOK
		_button_icon(canvas,g,rect.position+Vector2(43,42),id,tone)
		if id=="topics":
			canvas.label(text,p+Vector2(21,-14),27,INK,134)
			canvas.label("%s  %d/6"%[Lines.TOPICS[q.data.at/6],q.data.at%6+1],p+Vector2(21,17),22,JADE,141)
		elif id in ["next","previous"] and q.data.page==Orders.PLAY:
			canvas.label(text,p+Vector2(20,-14),27,tone,131)
			canvas.label("第 %d 张 / 3"%(q.data.slot+1),p+Vector2(19,17),22,tone,142)
		else:canvas.label(text,p+Vector2(20,0),30,tone,rect.size.x-80)

func _star(g) -> void:
	if not g.motion:return
	var q=g.book
	if q.data.page!=Orders.MAKE and not q.complete():return
	var rect:Rect2=Rack.BOTTOM[-1]
	if g.hand.pressed(Rack.buttons(q)[-1]):rect.position.y+=4
	g.star(rect.end-Vector2(26,18),7.3+waves*1.7,Color("ffe781"))

func _badge_preview(g,p:Vector2,info:Array) -> void:
	# 小签也按真实请求上色，不能把蓝车的缩略图画成红车。数量用两件独立的小图案表示。
	_badge(g,p+Vector2(-56,0),info[1],1.18)
	for i in info[2]:
		var at_point:=p+Vector2(26+58*i-29*(info[2]-1),0)
		_stamp_toy(g,at_point,info[0],TINT[info[1]],.81 if info[2]>1 else 1.03)

static func _stamp_toy(g,p:Vector2,id:int,tint:Color,ratio:float) -> void:
	g.draw_set_transform(p,0,Vector2.ONE*ratio)
	var dark:=tint.darkened(.25)
	match id:
		0:
			_dot(g,Vector2(0,2),25,dark)
			_dot(g,Vector2.ZERO,24,tint)
			g.draw_arc(Vector2(-18,0),26,-.87,.87,16,tint.lightened(.57),4,true)
			g.star(Vector2(2,0),9,WHITE)
		1:
			_dot(g,Vector2(-4,-4),17,tint)
			_dot(g,Vector2(-4,-4),12,Color("c0f2fc"))
			_line(g,Vector2(-4,-18),Vector2(-4,0),3.5,tint)
			_line(g,Vector2(-22,5),Vector2(22,5),21,dark)
			_line(g,Vector2(-22,3),Vector2(22,3),20,tint)
			_dot(g,Vector2(27,1),4,CREAM)
			for side in [-1,1]:
				_dot(g,Vector2(17*side,13),8.5,INK)
				_dot(g,Vector2(17*side,13),4.5,WHITE)
		2:
			_line(g,Vector2(-20,1),Vector2(-26,-16),10,dark)
			_line(g,Vector2(-23,4),Vector2(23,-2),19,tint)
			_line(g,Vector2(-9,19),Vector2(3,2),12,dark)
			_dot(g,Vector2(16,-5),5,Color("c0f2fc"))
			for x in [-14,-5,4]:_dot(g,Vector2(x,0),2.85,WHITE)
		3:
			g.draw_rect(Rect2(-22,-9,44,24),tint)
			_oval(g,Vector2(0,15),23,6,dark)
			_oval(g,Vector2(0,-9),23,8,dark)
			_oval(g,Vector2(0,-9),20,5,CREAM)
			g.star(Vector2(0,7),7.2,WHITE)
			for side in [-1,1]:
				_line(g,Vector2(21*side,-13),Vector2(5*side,-23),3,INK)
				_dot(g,Vector2(5*side,-23),4,HONEY)
	g.draw_set_transform(Vector2.ZERO)

func _trick(g,p:Vector2,key:String) -> void:
	match key:
		"spin":_replay(g,p,JADE)
		"roll":
			_dot(g,p+Vector2(-12,-6),9.2,CORAL)
			_arrow(g,p+Vector2(2,10),Vector2.RIGHT,14,JADE)
		"bounce":
			_dot(g,p+Vector2(-11,-10),7,CORAL)
			_line(g,p+Vector2(-9,-1),p+Vector2(1,14),4,JADE)
			_arrow(g,p+Vector2(9,1),Vector2(.55,-.835),13,JADE)
		"jump":_arrow(g,p,Vector2.UP,16,JADE)
		"fly":_arrow(g,p,Vector2(.8,-.6),18,JADE)
		"beat":
			_line(g,p+Vector2(-17,11),p+Vector2(17,11),6,JADE)
			_line(g,p+Vector2(-11,-14),p+Vector2(7,0),5,INK)
			_dot(g,p+Vector2(7,0),7,CORAL)

func _bubble(g) -> void:
	var q=g.book
	var c:=Rack.BUBBLE.get_center()+Vector2(-117,0)
	var cover:bool=g.arm.center.x>856 and (g.arm.busy or g.hand.drag)
	if cover:return
	if g.voice:_speaker(g,c,WHITE)
	else:
		_dot(g,c,14,WHITE)
		_dot(g,c,8,JADE)
		_dot(g,c+Vector2(-3,-3),3,WHITE)
	if g.hand.pressed("pal") or g.hand.pressed("bubble") or not g.speaker.is_empty():
		_ring(g,c,32+2*waves,HONEY,4)
	if not g.sample():return
	if q.data.page!=Orders.MAKE:
		for slot in q.assigned:
			if g.arm.busy and not g.arm.landed and slot==q.assigned[-1]:continue
			_tick(g,Rack.ticket(q,slot)+Vector2(-25,19),.81)
	if q.request.side>=0:
		for i in 3:
			var c2:=Vector2(1189+15*(i-1),230)
			if i==q.request.side:_arrow(g,c2,Vector2.DOWN,10,JADE)
			else:_dot(g,c2,4,Color("d7b69e"))
	elif not q.request.act.is_empty():_trick(g,Vector2(1192,230),q.request.act)

func _path(g,a:Vector2,b:Vector2) -> void:
	for i in 9:
		var u:=float(i+1)/10.0
		var p:=a.lerp(b,u)+Vector2.UP*21*sin(PI*u)
		_dot(g,p,6.3,WHITE)
		_dot(g,p,3.6,HONEY)
	var point:=a.lerp(b,.85)
	_arrow(g,point,(b-a).normalized(),15,JADE)

func _marker(g,p:Vector2,soft:bool) -> void:
	var r:=78+3*waves
	_ring(g,p,r,WHITE,9)
	_ring(g,p,r,JADE if soft else HONEY,4.4)
	for s in [-1,1]:g.star(p+Vector2(.73*s,-.69)*r,10.2,HONEY if soft else WHITE)

func _bench(g) -> void:
	var q=g.book
	var dragging:bool=g.hand.drag
	var all:bool=g.guide_slots()
	var first:=-1
	for i in q.request.items.size():
		var p:=Rack.source(q,i)
		var item:String=q.request.items[i]
		var gone:bool=i in q.taken
		if gone and (i!=g.arm.cargo or g.arm.landed):
			_tick(g,p+Vector2.DOWN*55,1.28)
		elif not g.arm.busy and not gone:
			var selected:bool=g.hand.pressed("item"+str(i)) or g.hand.aim==i
			if selected and not (dragging and g.hand.key.begins_with("item")):
				_marker(g,p,true)
			elif all and q.can_take(i) and not dragging:
				if first<0:first=i
				_marker(g,p,false)
		if q.request.tinted:continue
		var name_:String=Lines.WORDS[Orders.shape(item)]
		if g.flash==i and g.flash_age<1.4:name_=Lines.NAMES[Orders.shape(item)]
		var center:=p+Vector2.DOWN*102
		var width:float=clampf(48+13*name_.length(),107,165)
		g.plate(Rack.box(center,width,39),PAPER,17,2,Color("ffdda3"),2)
		g.label(name_,center,25,INK,width-12)
	if g.show_path>0 and not dragging and not g.arm.busy and first>=0:
		_path(g,Rack.BASE-Vector2(0,65),Rack.source(q,first)-Vector2(0,54))
	if dragging and g.hand.key.begins_with("item"):
		var p:=Vector2(988,473)
		_oval(g,p,108,26,Color("fff3af68"))
		_arrow(g,p-Vector2(0,91),Vector2.DOWN,20,JADE)
	var text:String=""
	if dragging and g.hand.key.begins_with("item"):text=Lines.DELIVER
	elif q.complete():text=Lines.TRY
	elif g.sample():text=q.request.meaning
	elif g.age<3.4:text=Lines.LISTEN
	else:text=Lines.CHANGE
	# 左侧支座间保留一条窄说明带，不挡玩具或收货车。
	var w:=clampf(34+24.0*text.length(),244,731)
	g.plate(Rack.box(Vector2(452,577),w,39),PAPER,19,2,WHITE,2)
	g.label(text,Vector2(452,577),23,INK,w-16)

func _editor(g) -> void:
	var info:=Orders.parts(g.book.recipe_id())
	g.plate(Rack.box(Vector2(445,138),365,60),PAPER,30,4,WHITE,3)
	_pencil(g,Vector2(317,138),CORAL)
	g.label(Lines.DESIGN,Vector2(460,138),30,INK,245)
	for which in 3:
		var name_at:Vector2=[Vector2(443,201),Vector2(443,388),Vector2(883,232)][which]
		g.plate(Rack.box(name_at,82 if which==2 else 141,37),JADE,18,2,WHITE,2)
		g.label(Lines.SHELF[which],name_at,23,WHITE,76 if which==2 else 123)
		var selected:int=info[which]-int(which==2)
		var at_point:=Rack.parts(which,selected)
		if which==2:
			g.plate(Rack.box(at_point,157,111),Color.TRANSPARENT,22,0,HONEY,6)
			_tick(g,at_point+Vector2(62,-41),.96)
		else:
			_ring(g,at_point,71,WHITE,9)
			_ring(g,at_point,71,HONEY,5)
			_tick(g,at_point+Vector2(51,-48),1.02)
	g.plate(Rack.box(Vector2(979,569),492,45),PAPER,22,3,WHITE,2)
	g.label(g.book.request.meaning,Vector2(979,569),24,INK,466)

func _topic_art(g,p:Vector2,i:int) -> void:
	match i:
		0:
			Props.draw(g,"ball",p+Vector2(-66,6),71)
			Props.draw(g,"teddy",p+Vector2(73,-1),86)
			Props.draw(g,"car",p,109)
		1:
			for k in 4:_badge(g,p+Vector2((k-1.5)*65,0),k,1.56)
		2:
			for side in [-1,1]:Props.draw(g,"teddy",p+Vector2(48*side,1),98)
		3:
			for k in 3:Props.draw(g,"car",p+Vector2((k-1)*88,12),87)
			_arrow(g,p+Vector2(-88,-27),Vector2.DOWN,14,CORAL)
		4:
			Props.draw(g,"plane",p+Vector2(-74,0),104)
			Props.draw(g,"car",p+Vector2(74,0),99)
			_line(g,p+Vector2(-11,0),p+Vector2(11,0),5.8,JADE)
			_line(g,p+Vector2(0,-11),p+Vector2(0,11),5.8,JADE)
		5:
			for k in 13:
				var x:=float(k)/12.0
				_dot(g,p+Vector2(-98+192*x,27-47*absf(sin(x*TAU))),4,JADE)
			Props.draw(g,"ball",p+Vector2(-47,-20),75)
			_arrow(g,p+Vector2(92,17),Vector2(0.72,0.69),12,JADE)

func _catalog(g) -> void:
	for i in 6:
		var rect:=Rack.card(i)
		var pressed:bool=g.hand.pressed("topic"+str(i))
		if pressed:rect.position.y+=5
		var selected:bool=g.book.data.at/6==i
		var p:=rect.get_center()
		g.plate(rect,TOPIC_PAPER[i],33,2 if pressed else 7,HONEY if selected else WHITE,5)
		_topic_art(g,p-Vector2(0,22),i)
		g.plate(Rack.box(p+Vector2(0,54),191,47),TOPIC_COLORS[i],23,2,WHITE,2)
		g.label(Lines.TOPICS[i],p+Vector2(0,54),27,WHITE,174)
	var rect:=Rack.RETURN
	if g.hand.pressed("back"):rect.position.y+=4
	g.plate(rect,JADE,40,5,WHITE,4)
	_arrow(g,rect.get_center()-Vector2(86,0),Vector2.LEFT,17,WHITE)
	g.label(Lines.FOOT.back,rect.get_center()+Vector2(18,0),30,WHITE,185)

func paint(g) -> void:
	waves=(.5+.5*sin(g.clock*4.7)) if g.motion else 0.0
	if g.library:
		_catalog(g)
		return
	var making:bool=g.book.data.page==Orders.MAKE
	if not making:
		g.plate(Rect2(76,158,756,371),Color("fff4db65"),36,0,Color("fffbec91"),3)
		_oval(g,Vector2(453,565),410,27,Color("59352d23"))
		_oval(g,Vector2(988,560),135,18,SHADOW)
	_oval(g,Vector2(1166,540),84,15,SHADOW)
	g.view.paint(g)
	if making:_editor(g)
	else:_bench(g)
	_bubble(g)
	if buttons==null:_bottom(g,g)
	_star(g)
