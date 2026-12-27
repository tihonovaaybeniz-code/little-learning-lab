extends RefCounted
## 货架和机关本身就是操作区。二维层只负责真实字幕、物件名、动作示范和柜台边缘按钮。
const Layout=preload("res://english/duet/layout.gd")
const Scene=Layout.Scene
const Hands=preload("res://english/duet/hands.gd")
const Lines=Layout.Market.Lines
const POINT:="res://english/icons/point.png"
const PAPER:=Color("fff9e9")
const INK:=Color("59382f")
const AMBER:=Color("ffbf42")
const LIGHT:=Color("ffe693")
const DEEP:=Color("145f5d")
const TEAL:=Color("16766e")
const MINT:=Color("c3f2de")
const ROSE:=Color("bb384d")
const BLUSH:=Color("ffdae1")
const WINE:=Color("873544")
const SHADOW:=Color(.24,.12,.08,.32)
const ROLES:=[ROSE,TEAL]
const REQUESTS:=[
	"想送哪张卡？","想给谁拍照？","想喝哪种果汁？","想要什么颜色的伞？","想送哪件玩具？","想带什么去野餐？",
	"面具要添上什么？","雪人需要哪件衣服？","想变出什么天气？","请谁来小花园？","想串几枚贝壳？","你想坐什么？",
	"小球要藏在哪儿？","现在感觉怎么样？","想看哪个动作？","想印哪个字母？","船帆上放哪个字母？","选哪盏字母灯？"
]
const LABELS:={
	"album":"收藏册","parts":"分步听","swap":"换角色","demo":"看示范","repeat":"再听一句","new":"再做一件",
	"reset":"重新挑","page":"换一组","resume":"回柜台","story":"听对话","same":"照着再做一件","continue":"接着做刚才的"
}
var wraps:={}
var wave:=0.0

static func _dot(g,p:Vector2,r:float,c:Color) -> void:
	g.draw_circle(p,r,c,true,-1,true)

static func _stroke(g,a:Vector2,b:Vector2,w:float,c:Color) -> void:
	g.draw_line(a,b,c,w,true)
	_dot(g,a,w*.5,c)
	_dot(g,b,w*.5,c)

static func _arrow(g,p:Vector2,d:Vector2,size:float,col:Color) -> void:
	var side:=d.orthogonal()
	var tip:=p+d*size
	_stroke(g,p-d*size,tip,size*.31,col)
	for s in [-1,1]:_stroke(g,p+(side*s*.67+d*.25)*size,tip,size*.31,col)

static func _check(g,p:Vector2,scale:float,c:Color) -> void:
	_stroke(g,p+Vector2(-10,1)*scale,p+Vector2(-3,8)*scale,5*scale,c)
	_stroke(g,p+Vector2(-3,8)*scale,p+Vector2(11,-8)*scale,5*scale,c)

static func _speaker(g,p:Vector2,c:Color) -> void:
	var shape:=PackedVector2Array()
	for v in [Vector2(-18,-6),Vector2(-10,-6),Vector2(-1,-15),Vector2(-1,15),Vector2(-10,6),Vector2(-18,6)]:
		shape.append(v+p)
	g.draw_colored_polygon(shape,c)
	for i in 2:g.draw_arc(p,9+8*i,-.88,.88,13,c,4,true)

static func _heart(g,p:Vector2,k:float,c:Color) -> void:
	for s in [-1,1]:_dot(g,p+Vector2(s*6,-3)*k,7.6*k,c)
	g.draw_colored_polygon(PackedVector2Array([p+Vector2(-13,-1)*k,p+Vector2(13,-1)*k,p+Vector2(0,13)*k]),c)

func _bubble_text(g,text:String) -> Array:
	if wraps.has(text):return wraps[text]
	if wraps.size()>284:wraps.clear()
	var raw:float=g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x
	var rows:=[text]
	if raw>356.0:
		var pivot:=-1
		for i in range(1,text.length()):
			if text[i]!=" ":continue
			if pivot<0 or abs(2*i-text.length())<abs(2*pivot-text.length()):pivot=i
		if pivot>=0:rows=[text.left(pivot),text.substr(pivot+1)]
	wraps[text]=rows
	return rows

func _bubble(g,role:int) -> void:
	var m=g.m
	var r:=Layout.speech(m,role)
	var center:=r.get_center()
	var paint:Color=ROLES[role]
	var top:=center+Vector2(23,0)
	var active:bool=g.speech.active and g.speech.role==role
	var selected:bool=not g.hands.find("voice"+str(role)).is_empty()
	var rim:=AMBER if active else paint
	g.plate(r,PAPER,28,4,rim,4)
	var tip:=Vector2(center.x+23.0,r.end.y-3)
	g.draw_colored_polygon(PackedVector2Array([tip-Vector2(17,0),tip+Vector2(15,0),tip+Vector2(-9,17)]),rim)
	g.draw_colored_polygon(PackedVector2Array([tip-Vector2(15,6),tip+Vector2(15,-6),tip+Vector2(-7,10)]),PAPER)
	var sound:=Vector2(r.position.x+37,center.y)
	_dot(g,sound,24+(wave if active else 0),paint)
	_speaker(g,sound,PAPER)
	if selected:g.draw_arc(sound,29,0,TAU,36,AMBER,4,true)
	var row:Array=g.caption(role)
	if row.is_empty() and role==1:row=Lines.CHAT.welcome
	if row.is_empty():
		g.label(REQUESTS[m.world],top-Vector2(0,16),31,paint,352)
		g.label("长按试听，点一下挑选",top+Vector2(0,19),24,INK,350)
	else:
		var line:String=row[0]
		if line.contains("|"):line=line.get_slice("|",1)
		var pieces:=_bubble_text(g,line)
		if pieces.size()==1:
			g.label(line,top-Vector2(0,17),32,paint,358)
			g.label(row[1],top+Vector2(0,20),25,INK,357)
		else:
			g.label(pieces[0],top-Vector2(0,27),26,paint,353)
			g.label(pieces[1],top,26,paint,353)
			g.label(row[1],top+Vector2(0,27),22,INK,352)
	var x:=94 if Layout.seat(m,role)==0 else 1186
	g.label("小客人" if role==0 else "小店主",Vector2(x,312),26,PAPER,90)

func _selected(g,p:Vector2,shade:Color) -> void:
	var badge:=p+Vector2(46,-52)
	_dot(g,badge+Vector2(0,3),19,SHADOW)
	_dot(g,badge,20,PAPER)
	_dot(g,badge,17,shade)
	_check(g,badge,1.0,PAPER)

func _options(g) -> void:
	var m=g.m
	for role in 2:
		var chosen:int=m.wish_slot() if role==0 else m.offer_slot()
		for i in 3:
			var p:=Layout.pick(m,role,i)
			var pair:Dictionary=m.products[m.option(role,i)]
			var text:String=pair.want_word[0] if role==0 else pair.give_word[0]
			if role==0 and pair.letter!="":text=pair.letter
			if role==1 and pair.letter!="":text=pair.letter+" · "+text
			g.label(text,p+Vector2(0,94),27,ROLES[role] if chosen==i else INK,113)
			if chosen==i:_selected(g,p,ROLES[role])
	if m.state()==Scene.TALK:
		var center:=Vector2(640,269)
		g.pill(Layout.around(center,Vector2(269,57)),"换成这个，好吗？",WINE,27)
		_arrow(g,Vector2(640,368),Vector2(-1 if Layout.seat(m,1)==0 else 1,0),13,PAPER)
		for k in ["no","yes"]:
			var p:=Layout.point(m,k)
			var pressed:bool=not g.hands.find(k).is_empty()
			g.label("再挑" if k=="no" else "好呀",p+Vector2(21,-1),29,LIGHT if pressed else PAPER,74)
			if pressed:g.draw_arc(p-Vector2(39,0),27,0,TAU,30,LIGHT,3,true)
	else:g.label("点我听玩法",Vector2(640,542),28,PAPER,221)

func _direction(g,center:Vector2) -> void:
	var m=g.m
	var left:bool=Layout.seat(m,1)==0
	var pos:=center+Vector2(-132 if left else 132,-13)
	var kind:String=m.shop[4]
	_dot(g,pos+Vector2(0,3),36,SHADOW)
	_dot(g,pos,36,PAPER)
	_dot(g,pos,31,TEAL)
	if kind=="turn":
		g.draw_arc(pos,15,-1.9,2.91,25,PAPER,5,true)
		_stroke(g,pos-Vector2(15,-4),pos-Vector2(21,5),4,PAPER)
		_stroke(g,pos-Vector2(15,-4),pos-Vector2(5,1),4,PAPER)
	elif kind=="shake":
		for s in [-1,1]:_arrow(g,pos+Vector2(9*s,0),Vector2(s,0),12,PAPER)
	else:_arrow(g,pos,Layout.direction(m),17,PAPER)

func _making(g) -> void:
	var m=g.m
	for i in 2:
		var p:=Layout.trim(m,i)
		g.label(m.trim_id(i),p+Vector2(0,94),28,INK,129)
		if m.detail()==i:_selected(g,p,ROSE)
	var right:=Layout.machine(m)
	if not m.row.worked:_direction(g,right)
	else:_selected(g,right+Vector2(38,1),TEAL)
	g.label("小熊做好啦" if m.row.worked else m.shop[3],right+Vector2(0,98),28,PAPER,178)
	var title:="一起动手做"
	if m.detail()>=0:title="小熊来"+m.shop[3]
	if m.row.worked:title="小兔再挑一样"
	g.label(title,Vector2(640,542),28,PAPER,225)

func _product(g) -> void:
	var m=g.m
	var narrating:bool=g.speech.group=="story"
	if m.page>=0:
		g.label("停一下" if narrating else "听这段对话",Vector2(640,542),28,PAPER,223)
		return
	g.label("停一下" if narrating else "听对话",Layout.at_side(m,0,246,542),29,PAPER,170)
	g.label("再"+m.shop[3],Layout.at_side(m,1,246,542),28,PAPER,174)
	g.label("转转看",Vector2(640,542),28,PAPER,210)
	for s in [-1,1]:_arrow(g,Vector2(720 if s>0 else 560,541),Vector2(s,0),12,LIGHT)

func _button_icon(g,key:String,p:Vector2,col:Color) -> void:
	match key:
		"album":
			for s in [-1,1]:
				var x:=p+Vector2(s*10,0)
				g.plate(Layout.around(x,Vector2(20,31)),col,4,0,col,0)
				for i in 2:_stroke(g,x+Vector2(-4,-6+9*i),x+Vector2(4,-6+9*i),2.6,PAPER)
			_stroke(g,p-Vector2(0,14),p+Vector2(0,16),2.7,LIGHT)
		"parts":
			var enabled:bool=g.speech.parts
			g.plate(Layout.around(p,Vector2(52,32)),MINT if enabled else Color("d6c4ac"),16,0,Color.TRANSPARENT,0)
			_dot(g,p+Vector2(10 if enabled else -10,0),13,DEEP if enabled else PAPER)
			if enabled:_check(g,p+Vector2(10,0),.75,PAPER)
		"swap":
			for s in [-1,1]:_arrow(g,p+Vector2(0,s*10),Vector2(s,0),19,col if s==1 else LIGHT)
		"demo":g.pic(POINT,Layout.around(p,Vector2(49,49)))
		"repeat":_speaker(g,p,col)
		"new":
			g.star(p,20,LIGHT)
			g.star(p+Vector2(15,-16),7,PAPER)
		"reset":
			g.draw_arc(p,16,-.51*PI,1.09*PI,27,col,5,true)
			_stroke(g,p+Vector2(-15,-5),p+Vector2(-22,2),5,col)
			_stroke(g,p+Vector2(-15,-5),p+Vector2(-7,1),5,col)
		"page":_arrow(g,p,Vector2.RIGHT,17,col)
		"resume":_arrow(g,p,Vector2.LEFT,17,col)
		"story":
			if g.speech.group=="story":
				for s in [-1,1]:_stroke(g,p+Vector2(s*7,-13),p+Vector2(s*7,13),8,col)
			else:_speaker(g,p,col)
		"same","continue":_heart(g,p,1.42,col)

func _footer(g,id:String) -> void:
	var r:Rect2=Layout.FIXED[id]
	var down:bool=not g.hands.find(id).is_empty()
	if down:r.position.y+=4
	var fill:=PAPER
	var fg:=INK
	if id in ["swap","story","same","continue"]:
		fill=TEAL
		fg=PAPER
	elif id=="new":
		fill=ROSE
		fg=PAPER
	elif id=="parts" and g.speech.parts:fill=MINT
	g.plate(r,fill,36,3 if down else 7,PAPER,3)
	var title:String=LABELS[id]
	if id=="story" and g.speech.group=="story":title="停一下"
	var icon:=r.get_center()-Vector2(56 if r.size.x<235 else (73 if r.size.x<320 else 116),0)
	var shift:=25
	if id=="album":
		icon.x-=13
		shift=2
		var badge:=r.get_center()+Vector2(81,0)
		_dot(g,badge,20,LIGHT)
		g.label(str(g.m.row.orders.size()),badge,23,INK,34)
	_button_icon(g,id,icon,fg if fill!=PAPER else (ROSE if id=="album" else TEAL))
	g.label(title,r.get_center()+Vector2(shift,0),30,fg,r.size.x-(122 if id=="album" else 82))

func _gesture(g) -> void:
	var t:float=fposmod(g.cue_age,1.72)/1.72 if g.motion else .32
	var id:String=g.cue
	if id=="decide":
		# 两种答复同样有效。关掉动画时同时指明两处，不把接受另一种想法当成唯一正确答案。
		if not g.motion:
			for choice in ["yes","no"]:
				g.draw_arc(Layout.point(g.m,choice)-Vector2(39,0),27,0,TAU,28,LIGHT,4,true)
			return
		id="no" if fposmod(g.cue_age,1.72)<.86 else "yes"
	var p:=Layout.point(g.m,id)
	if g.cue=="tool":
		var dir:=Layout.direction(g.m)
		match g.m.shop[4]:
			"turn":p+=Vector2.from_angle(t*3.6-1.35)*48
			"shake":p.x+=41*sin(TAU*t)
			_:p+=dir*lerpf(-24,43,smoothstep(.08,.8,t))
	else:p.y+=9*cos(t*TAU)
	var radius:=23.0 if g.cue!="tool" else 18.0
	g.draw_arc(p,radius+4*wave,0,TAU,32,PAPER,7,true)
	g.draw_arc(p,radius+4*wave,0,TAU,32,AMBER,4,true)
	g.pic(POINT,Layout.around(p+Vector2(17,21),Vector2(62,62)))

func paint(g) -> void:
	wave=1.5+1.4*sin(g.clock*7.2) if g.motion else 0.0
	g.label(g.m.shop[0],Vector2(640,153),31,PAPER,197)
	for role in 2:_bubble(g,role)
	match g.m.state():
		Scene.PICK,Scene.TALK:_options(g)
		Scene.MAKE:_making(g)
		_:_product(g)
	for id in Layout.footer(g.m):_footer(g,id)
	if g.speech.active and g.speech.role<0 and not g.speech.current.is_empty():
		var word:Array=g.speech.current
		g.pill(Rect2(506,201,268,52),word[0]+" · "+word[1],DEEP,26)
	if g.cue!="" and not g.hands.busy():_gesture(g)
	for hand in g.hands.live.values():
		if hand.out or hand.drag or hand.span<.11:continue
		var p:Vector2=hand.p
		var t:=minf(1,hand.span/Hands.HOLD)
		g.draw_arc(p,31,-PI*.5,-PI*.5+TAU*t,36,PAPER,8,true)
		g.draw_arc(p,31,-PI*.5,-PI*.5+TAU*t,36,TEAL if hand.heard else AMBER,5,true)
