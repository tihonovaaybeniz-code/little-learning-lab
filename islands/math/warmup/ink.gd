extends RefCounted
## 轨迹只在笔迹实际改变时拆分。滑梯的宽度和数字键使用同一组路径，孩子看到的形状不会变。
const Book=preload("res://math/warmup/book.gd")
const Layout=preload("res://math/warmup/layout.gd")
const Rails=preload("res://math/warmup/rails.gd")
const Signs=preload("res://math/warmup/signs.gd")
const MILK:=Color("#FFF5D9")
const LEMON:=Color("#FFDF69")
const SEA:=Color("#155C77")
const MINT:=Color("#70DFBE")
const SKY:=Color("#A0E9F4")
const PETAL:=Color("#FFD5DE")
var small:=[]
var _last:=[]
var _pieces:=[]
var _dots:=PackedVector2Array()
var _gap:=Vector3(-1,0,0)

func setup(book:Book) -> void:
	for rail in book.tracks:
		var symbol:=[]
		for stroke in rail.strokes:
			var pts:=PackedVector2Array()
			for p in stroke.path:pts.append((p-Rails.CENTER)*.134)
			symbol.append(pts)
		small.append(symbol)

static func _stroke(g,path:PackedVector2Array,color:Color,width:float) -> void:
	if path.size()<2:return
	g.draw_polyline(path,color,width,true)
	g.draw_circle(path[0],width*.5,color,true,-1,true)
	g.draw_circle(path[-1],width*.5,color,true,-1,true)

func _mini(g,n:int,p:Vector2,color:Color,scale:float=1.0) -> void:
	g.draw_set_transform(p,0,Vector2.ONE*scale)
	for path in small[n]:_stroke(g,path,color,7.8)
	g.draw_set_transform(Vector2.ZERO)

static func _pressed(g,id:String) -> bool:
	return g.hands.id==id and g.hands.valid and not g.hands.dragging

func _digits(g,canvas) -> void:
	var active:int=g.book.trial if g.book.listening else g.book.number
	canvas.plate(Rect2(23,586,1234,120),Color("#EA9168"),44,5,MILK,4)
	for n in 11:
		var is_selected:=active==n
		var r:=Layout.digit(n)
		if _pressed(g,"digit/"+str(n)):r.position.y+=4
		if is_selected:r.position.y-=5
		var face:=_key_color(n,is_selected)
		canvas.plate(r,face,26,5,LEMON if is_selected else Color.WHITE,4)
		var p:=r.get_center()
		_mini(canvas,n,p-Vector2(0,14),MILK if is_selected else SEA)
		var tray:=Rect2(p+Vector2(-34,16),Vector2(68,26))
		canvas.plate(tray,Color("#124663") if is_selected else Color("#FFF9E9"),12,0,Color.TRANSPARENT,0)
		for i in n:
			var q:=p+Vector2((i%5-2)*12,24+10*(i/5))
			canvas.draw_circle(q,4.2,LEMON if is_selected else Signs.CORAL,true,-1,true)

static func _key_color(n:int,selected:bool) -> Color:
	if selected:return SEA
	if n==0:return PETAL
	return Color("#FFE7AC") if n<=5 else Color("#CCF1DF")

func _collect(rail:Rails,marks:Array) -> void:
	if _last==[rail.number,marks]:return
	_last=[rail.number,marks.duplicate()]
	_gap=rail.first_gap(marks)
	_pieces.clear()
	_dots.clear()
	for i in rail.strokes.size():
		var stroke:=rail.strokes[i]
		var active:=PackedVector2Array()
		for j in stroke.count:
			if marks[i][j]=="1":
				if active.is_empty():active.append(stroke.anchors[j*2])
				active.append(stroke.anchors[j*2+1])
				active.append(stroke.anchors[(j*2+2)%stroke.anchors.size()])
			else:
				if not active.is_empty():
					_pieces.append(active)
					active=PackedVector2Array()
				if j%3==1:_dots.append(stroke.anchors[j*2+1])
		if not active.is_empty():_pieces.append(active)

static func _marker(g,stroke:Rails.Stroke,start:float,end:float,allow_hand:bool) -> void:
	var q:=stroke.point(start)
	var r:=16.0
	if g.hub.motion:r+=1.7*sin(g.time*4.4)
	g.draw_circle(q,r+5,Color("#FDF5CF"),true,-1,true)
	g.draw_circle(q,r,Signs.CORAL,true,-1,true)
	g.draw_circle(q-Vector2(4,5),4,Color.WHITE,true,-1,true)
	if end-start>42:
		var mid:=start+33
		var angle:=stroke.direction(mid).angle()
		g.draw_set_transform(stroke.point(mid),angle)
		Signs.triangle(g,Vector2.ZERO,10,MILK)
		g.draw_set_transform(Vector2.ZERO)
	if allow_hand and not g.hub.motion:Signs.hand(g,q,.88)

func _track(g) -> void:
	if g.book.ready():return
	var model:Rails=g.book.track()
	var tracing:bool=g.hands.id=="draw"
	var marks:Array=g.hands.pen.preview if tracing else g.book.page().marks
	_collect(model,marks)
	for p in _dots:g.draw_circle(p,5.2,Color("#BCF8F2"),true,-1,true)
	for part in _pieces:
		_stroke(g,part,Color("#EC842D"),43)
		_stroke(g,part,LEMON,36)
		_stroke(g,part,Color("#FFED95"),15)
	if tracing:
		if model.touches(g.hands.point,49):
			g.draw_circle(g.hands.point,22,Color(1,.95,.73,.41),true,-1,true)
		return
	var guide:Vector3=g.demo if g.demo.x>=0 else _gap
	if guide.x>=0:_marker(g,model.strokes[int(guide.x)],guide.y,guide.z,g.demo.x<0 and g.cue>0)
	if g.demo.x>=0:
		var along:=smoothstep(0,g.demo_span,g.demo_time)
		var pos:=lerpf(g.demo.y,g.demo.z,along)
		var target:=model.strokes[int(g.demo.x)].point(pos)
		g.draw_circle(target,13,Color.WHITE,true,-1,true)
		Signs.hand(g,target)

static func _bubble(g,p:Vector2,matching:bool) -> void:
	var c:=Color("#319CB5") if matching else Color("#E6824C")
	g.draw_circle(p+Vector2(0,4),29,Color("#70433342"),true,-1,true)
	g.draw_circle(p,30,c,true,-1,true)
	g.draw_circle(p-Vector2(0,2),26,SKY if matching else LEMON,true,-1,true)
	g.draw_circle(p-Vector2(10,12),6,Color.WHITE,true,-1,true)
	g.draw_circle(p-Vector2(0,17),2.7,Color.WHITE,true,-1,true)
	g.draw_arc(p+Vector2(0,-3),21,.27,1.14,12,MILK,3.0,true)

func _listen(g) -> void:
	var n:int=g.book.trial
	var total:int=g.book.pond()
	if n<0:
		var p:=Vector2(560,255)
		g.draw_circle(p+Vector2(0,8),82,Color("#D99563"),true,-1,true)
		g.draw_circle(p,82,LEMON,true,-1,true)
		g.draw_circle(p,70,MILK,true,-1,true)
		Signs.speaker(g,p,41,SEA)
		g.label("听听有几只",Vector2(560,382),37,SEA)
		g.label("点数字，送泡泡",Vector2(560,446),30,Signs.PLUM)
		return
	g.plate(Rect2(412,145,90,78),SEA,23,4,Color.WHITE,3)
	_mini(g,n,Vector2(457,184),MILK,1.13)
	var comparison:="一样多" if n==total else ("泡泡少" if n<total else "泡泡多")
	var counting:bool=g.ride.kind=="bubbles"
	if counting:comparison="数到 %d 个"%g.ride.next_word()
	g.label(comparison,Vector2(596,183),32,Signs.PLUM,172)
	Signs.speaker(g,Vector2(710,183),19,SEA)
	for i in 10:
		var p:=Layout.bubble(i)
		if i<n:
			if counting and i==g.ride.next_word()-1:
				p.y-=8*g.ride.beat()
				g.draw_arc(p,34,0,TAU,42,Signs.CORAL,4.0,true)
			_bubble(g,p,i<total)
		else:Signs.line(g,p-Vector2(11,-12),p+Vector2(11,12),5,Color("#EAD7B5"))
	Signs.button(g,Layout.PICK,"画这个","paint",MINT,_pressed(g,"pick"),n==total and g.cue>0,36)

static func _splash(g,p:Vector2,u:float) -> void:
	# 落水的一小圈波纹从脚下向外走，水珠沿抛物线回落，不挡住下一只到来的小鸭。
	var tint:=Color(1,1,.97,1-u)
	g.draw_set_transform(p+Vector2(0,16),0,Vector2(1,.41))
	g.draw_arc(Vector2.ZERO,19+22*u,.02,PI-.02,28,tint,5.5,true)
	g.draw_set_transform(Vector2.ZERO)
	for i in [-1,1]:
		var drop:=p+Vector2(i*(26+13*u),12-34*4*u*(1-u))
		g.draw_circle(drop,4.8*(1-u)+1,tint,true,-1,true)

static func _total(g) -> int:
	if g.ride.kind=="count":return g.ride.next_word()
	return g.ride.count_in_pond() if g.ride.active() else g.book.pond()

static func _header(g,canvas) -> void:
	var count:=_total(g)
	var header:=Signs.pill(canvas,Layout.HEADER,SKY,_pressed(g,"speaker"))
	var p:=header.get_center()
	Signs.speaker(canvas,p-Vector2(138,0),22,SEA)
	if g.book.listening and g.ride.kind!="count":
		canvas.label("数一数小鸭",p+Vector2(27,0),33,SEA)
	else:
		canvas.label("数到" if g.ride.kind=="count" else "池塘里",p-Vector2(35,0),30,SEA)
		canvas.plate(Rect2(p+Vector2(28,-27),Vector2(79,54)),MILK,23,1,Color.WHITE,2)
		canvas.label(str(count),p+Vector2(68,0),41,Signs.PLUM)
		canvas.label("只",p+Vector2(137,0),28,SEA)

static func _pond(g) -> void:
	var count:=_total(g)
	if g.ride.focus()>=0:
		var i:int=g.ride.focus()
		g.draw_arc(Layout.duck(i),37,0,TAU,52,LEMON,4,true)
		g.star(Layout.duck(i)+Vector2(29,-27),9,LEMON)
		var splash:float=g.ride.splash()
		if splash>=0:_splash(g,Layout.duck(i),splash)
	elif g.book.listening and g.book.trial>=0:
		for i in count:
			var color:=MILK if i<g.book.trial else LEMON
			g.draw_arc(Layout.duck(i),36,0,TAU,45,color,3.3,true)
	elif g.hands.id.begins_with("duck/") and g.hands.valid and not g.hands.dragging:
		g.draw_arc(Layout.duck(int(g.hands.id.get_slice("/",1))),37,0,TAU,46,MILK,4,true)
	elif not g.book.listening and g.book.ready() and g.book.number>count:
		g.draw_arc(Layout.duck(count)+Vector2(0,10),29,0,TAU,42,MILK,3.5,true)

static func _house(g,canvas) -> void:
	var title:="滑一只"
	var icon:="duck"
	var show_gate:=false
	if g.book.listening:
		title="听一听"
		icon="sound"
		Signs.speaker(canvas,Layout.GATE,26,SEA)
	elif g.ride.active() and g.book.done():
		title="快一点"
		icon="fast"
	elif g.book.number==0 and g.book.pond()==0:title="来一只"
	elif g.book.pond()>=g.book.number:
		title="回小屋" if g.book.number==0 else "回一只"
		icon="home"
		show_gate=true
	if show_gate:Signs.home(canvas,Layout.GATE,25)
	Signs.button(canvas,Rect2(45,267,224,61),title,icon,LEMON,_pressed(g,"house"),false,28)

static func _tools(g,canvas) -> void:
	if g.book.listening:
		Signs.button(canvas,Layout.RESET,"换一群","dice",PETAL,_pressed(g,"reset"))
		Signs.button(canvas,Layout.LISTEN,"回滑梯","paint",MINT,_pressed(g,"listen"))
	else:
		var undo:bool=not g.book.undo.is_empty()
		Signs.button(canvas,Layout.RESET,"拿回来" if undo else "重新画","undo" if undo else "again",MILK,_pressed(g,"reset"))
		Signs.button(canvas,Layout.LISTEN,"听数送泡泡","sound",PETAL,_pressed(g,"listen"),false,28)

static func _glow(g) -> bool:
	return not g.book.listening and g.book.ready() and not g.book.done() and not g.ride.active() and g.cue>0

static func _play(g,canvas) -> void:
	var title:="看一遍"
	var icon:="look"
	var tint:=LEMON
	if g.book.listening:
		title="数小鸭"
		icon="sound"
		tint=SKY
	elif g.book.ready():
		if g.book.done():title="再看一次" if g.book.number==0 else "再滑一次"
		else:title="送回家" if g.book.number==0 else "一起滑"
		icon="play"
		tint=MINT
	if g.ride.active():
		title="快一点"
		icon="fast"
	Signs.button(canvas,Layout.PLAY,title,icon,tint,_pressed(g,"play"),_glow(g),38)

# 只记录会改变相应控件的状态。手指移动、示范时间与小鸭连续位移不影响其它区域。
static func states(g) -> Dictionary:
	var press:String=g.hands.id if g.hands.valid and not g.hands.dragging else ""
	var listen:bool=g.book.listening
	var zero:bool=g.book.number==0
	var done:bool=g.book.done()
	return {
		"header":[listen,g.ride.kind=="count",_total(g),press=="speaker"],
		"left":[listen,zero,g.book.pond()>=g.book.number,zero and g.book.pond()==0,g.ride.active() and done,
			g.book.undo.is_empty(),press if press in ["house","reset","listen"] else ""],
		"play":[listen,zero,g.book.ready(),done,g.ride.active(),_glow(g),press=="play"],
		"digits":[g.book.trial if listen else g.book.number,press if press.begins_with("digit/") else ""]
	}

func draw_panel(g,canvas,role:String) -> void:
	match role:
		"header":_header(g,canvas)
		"left":
			_house(g,canvas)
			_tools(g,canvas)
		"play":_play(g,canvas)
		"digits":_digits(g,canvas)

func draw(g) -> void:
	g.stage.draw(g)
	if g.book.listening:_listen(g)
	else:_track(g)
	_pond(g)
