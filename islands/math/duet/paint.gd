extends "res://math/voyage/icons.gd"
## 屏幕层只负责纸签、提示手、计数尺和作品册。桥翼、转轮、托盘、车辆与景物均为视口中的实体。
const Layout=preload("res://math/duet/layout.gd")
const Plans=preload("res://math/duet/plans.gd")
const Mech=preload("res://math/duet/mechanism.gd")
const Tokens=preload("res://math/duet/tokens.gd")
const ORANGE:=Color("#e76143")
const WATER:=Color("#1a88ad")
const WOOD:=Color("#c27c43")
const GOLD:=Color("#ffcc4d")
const DEW:=Color("#fff9e9")
const BANKS:=[ORANGE,WATER]

static func tint(raw:int) -> Color:
	return Color.hex((raw<<8)|255)

func draw(g) -> void:
	if g.page==Layout.ALBUM:
		_album(g)
		return
	_guides(g)
	_controls(g)
	_motion_hint(g)
	if g.page==Layout.VIEW:
		_replay_banner(g)
	elif g.run.free_build():
		_driver(g)
	else:
		_task_tabs(g)
		_clue(g)
	_nav(g)

func _press(g,id:String) -> float:
	return 4.0 if g.hands.pressed.has(id) else 0.0

func _seal(g,p:Vector2,index:int,r:float,both:bool=false) -> void:
	var fill:=tint(Plans.SEAL_COLORS[index/3] if both else Plans.SYMBOLS[index%3])
	match index%3:
		0:ball(g,p,r*.93,fill,fill.darkened(.2),1.4)
		1:box(g,p,Vector2.ONE*1.62*r,r*.22,fill,fill.darkened(.2),1.4)
		2:g.star(p,r*1.1,fill)
	ball(g,p-Vector2(.27,.29)*r,r*.13,DEW)

func _person(g,p:Vector2,r:float,id:int) -> void:
	if id!=2:
		friend(g,p,r,id)
		return
	ball(g,p,r*.92,GOLD,INK,2)
	for s in [-1,1]:
		ball(g,p+Vector2(.34*s,-.12)*r,.1*r,INK)
		ball(g,p+Vector2(.60*s,.17)*r,.13*r,PINK)
	box(g,p+Vector2(0,.23)*r,Vector2(.75,.34)*r,.18*r,ORANGE)

func _action(g,id:String,title:String,color:Color) -> void:
	if not g.ui.zones.has(id):return
	var item:Dictionary=g.ui.zones[id]
	var dy:=_press(g,id)
	var p:Vector2=item.point+Vector2(0,dy)
	var w:float=item.area.size.x-7
	g.plate(Rect2(p-Vector2(w*.5,32),Vector2(w,64)),color,29,6-dy,DEW,3)
	var icon:=p-Vector2(35 if title.length()==2 else 48,0)
	match id:
		"free":palette(g,icon,23)
		"album":
			for s in [-1,1]:
				box(g,icon+Vector2(s*9,1),Vector2(17,28),4,DEW)
				box(g,icon+Vector2(s*9,2),Vector2(10,3),1,PALE)
			g.star(icon+Vector2(8,-6),6.8,GOLD)
		"back":arrow(g,icon,Vector2.LEFT,15,DEW)
		"other":arrow(g,icon,Vector2.RIGHT,14,DEW)
		"repeat":undo(g,icon,17,DEW)
	g.label(title,p+Vector2(19,0),27,DEW,w-58)

func _nav(g) -> void:
	_action(g,"back","回桥台" if g.page!=Layout.VIEW else "回桥册",TEAL)
	_action(g,"album","桥册",WATER)
	_action(g,"free","创造",PLUM)
	_action(g,"other","下一座",WATER)
	_action(g,"repeat","再看",PLUM)

func _task_tabs(g) -> void:
	for n in 3:
		var id:="task/"+str(n)
		var p:Vector2=g.ui.at(id)+Vector2(0,_press(g,id))
		var selected:bool=n==g.run.card.page
		ball(g,p+Vector2(0,5),34,WOOD)
		ball(g,p,34,ORANGE if selected else DEW,DEW if selected else PALE,4)
		g.label(str(n+1),p-Vector2(0,5),32,DEW if selected else INK)
		var earned:int=g.book.found[n].size()
		var count:int=g.totals[n]
		for j in count:
			var bead:=p+Vector2((j-(count-1)*.5)*11.3,19)
			ball(g,bead,4.35,GOLD if j<earned else Color("#d3c0a9"),WOOD,1.2)
		if g.book.earned[n]:
			ball(g,p+Vector2(24,-21),13,GREEN,DEW,2.6)
			if earned==count:g.star(p+Vector2(24,-21),9,GOLD)
			else:check(g,p+Vector2(24,-21),9,WHITE)
		if selected:
			patch(g,[p+Vector2(-10,31),p+Vector2(0,42),p+Vector2(10,31)],DEW)

func _driver(g) -> void:
	var joint:Vector2=g.ui.at("arch")+Vector2(0,_press(g,"arch"))
	g.plate(Rect2(joint-Vector2(89,33),Vector2(178,66)),TEAL,29,5,WHITE,3)
	var top:=joint-Vector2(42,-7)
	var points:=[top-Vector2(28,0),top-Vector2(0,10*g.run.arch),top+Vector2(28,0)]
	path(g,points,WHITE,6)
	for end in points:ball(g,end,4.7,GOLD)
	g.label(["平桥","小坡","大坡"][g.run.arch],joint+Vector2(36,0),27,WHITE)
	var p:Vector2=g.ui.at("driver")+Vector2(0,_press(g,"driver"))
	g.plate(Rect2(p-Vector2(168,33),Vector2(336,66)),PAPER,31,5,WHITE,3)
	for i in 3:
		var q:=p+Vector2((i-1)*51-71,0)
		if i==g.run.driver:ball(g,q,23.4,SKY)
		_person(g,q,17.1,i)
	arrow(g,p+Vector2(19,0),Vector2.RIGHT,12,TEAL)
	g.label("换小车",p+Vector2(97,0),28,INK)

func _clue(g) -> void:
	var p:=Layout.CLUE+Vector2(0,_press(g,"clue"))
	g.plate(Rect2(p-Vector2(273,35),Vector2(546,70)),PAPER,29,5,DEW,3)
	# 标题和实物示意共用一条门楣。低龄孩子看图或按住听即可。
	for side in [-1,1]:
		var rivet:=p+Vector2(253*side,0)
		ball(g,rivet,6.6,WOOD)
		ball(g,rivet-Vector2(1.3,1.5),4.32,GOLD)
	g.label(g.run.card.title,p-Vector2(155,0),27,INK,155)
	box(g,p-Vector2(66,0),Vector2(3,37),2,PALE)
	_sample(g,p+Vector2(84,0))

func _sample(g,p:Vector2) -> void:
	var c=g.run.card
	if c.kind in ["sum","gap","pop"]:
		var count:int=c.extra if c.kind=="pop" else c.target
		var a:int=c.value(0,g.run.pick[0])
		var b:int=c.value(1,g.run.pick[1])
		var dist:=minf(29,207.0/count)
		var r:=dist*.409
		for i in count:
			var center:=p+Vector2((i-(count-1)*.5)*dist-35,0)
			var on_l:bool=i<a
			var on_r:bool=i>=count-b
			var fill:=ORANGE if on_l else (WATER if on_r else DEW)
			if c.kind=="gap":
				box(g,center,Vector2(r*2.2,28),4,fill,WOOD,1.6)
				if on_l and on_r:box(g,center+Vector2(0,6.7),Vector2(r*1.97,12),2,WATER)
			elif c.kind=="pop":
				if on_l or on_r:
					path(g,[center-Vector2(.65,.65)*r,center+Vector2(.65,.65)*r],fill,2.1)
					path(g,[center+Vector2(-.65,.65)*r,center+Vector2(.65,-.65)*r],fill,2.1)
				else:
					ball(g,center,r,SKY,WATER,1.5)
					ball(g,center-Vector2(.29,.24)*r,r*.24,DEW)
			else:
				ball(g,center,r,fill,WOOD,1.8)
				if on_l and on_r:ball(g,center,r*.55,WATER)
		var dest:=p+Vector2(112,0)
		ball(g,dest,23,TEAL)
		g.label(str(c.target),dest,27,WHITE)
		if a+b>count:
			g.label("+"+str(a+b-count),p+Vector2(72,-14),21,ORANGE,36)
	elif c.kind in Plans.SEALS:
		var pair:Array={"shade":[0,1],"shape":[2,5],"twin":[4,4],"cross_shape":[2,5],"cross_color":[3,4],"apart":[1,5]}[c.kind]
		for i in 2:_seal(g,p+Vector2((i*2-1)*57,0),pair[i],19,true)
		heart(g,p,11,TEAL)
	elif c.kind in Plans.STRANDS:
		var seq:String={"inner":"--00--","outer":"1----1","alternate":"010101","copy":"012012",
			"mirror":"120021","double":"001001","rainbow":"012012"}[c.kind]
		for i in 6:
			var mark:=p+Vector2((i-2.5)*41,0)
			if seq[i]=="-":ball(g,mark,7,PALE)
			else:_seal(g,mark,int(seq[i]),13.6)
		if c.kind!="alternate":box(g,p,Vector2(3.5,35),1.7,GOLD)
	elif c.kind=="stations":
		for i in 4:
			var q:=p+Vector2(67*(i-1.5),0)
			ball(g,q,19.4,PALE)
			g.label(str((6 if c.target<0 else 1)+c.target*i),q,25,INK)
			if i<3:arrow(g,q+Vector2(34,0),Vector2.RIGHT,9.46,TEAL)
	elif c.kind=="clock":
		var half:bool=c.target==1
		for i in 2:
			var q:=p+Vector2((i*2-1)*105,0)
			ball(g,q,21.5,DEW,TEAL,3)
			var turn:=Vector2.UP.rotated(TAU*(8.0+i*c.target*.5)/12.0)
			path(g,[q,q+turn*10],ORANGE,4.6)
			path(g,[q,q+Vector2(0,16 if half and i==1 else -16)],WATER,3.2)
			ball(g,q,2.9,INK)
		g.label("过半小时" if half else "过"+str(c.target/2)+"小时",p,25,INK,137)
	elif c.kind=="raise":
		for side in 2:
			var base:int=c.base(side)
			var n:=maxi(2,abs(int(c.target))+1)
			for j in n:
				box(g,p+Vector2(43*(2*side-1),15-15*j),Vector2(54,12),3,AMBER if j<base else BANKS[side])
		if c.extra>0:path(g,[p+Vector2(-113,1),p+Vector2(113,1)],AMBER,3)
		path(g,[p+Vector2(-78,-21),p+Vector2(78,-21)],TEAL,5)
	elif c.kind=="beacon":
		box(g,p,Vector2(3.5,38),2,AMBER)
		for side in 2:
			var at:=2 if c.target==0 else (1 if 2*side-1==c.target else 3)
			for i in 3:
				var q:=p+Vector2((2*side-1)*(23+i*41),0)
				ball(g,q,9,PALE)
				if i==at-1:g.star(q,15.8,BANKS[side])
	else:
		# 用两组实物表达相等和差量，不要求认识比较符号。
		var difference:int=c.target if c.kind=="delta" else (-1 if c.kind=="bigger" else 0)
		for side in 2:
			var n:=2+maxi(0,difference*(2*side-1))
			for i in n:ball(g,p+Vector2((side*2-1)*(31+i*33),0),12.73,BANKS[side])
		g.label("=" if difference==0 else ("<" if difference>0 else ">"),p,30,TEAL)

func _guides(g) -> void:
	var run=g.run
	var left:=640.0-Mech.HALF
	var right:=640.0+Mech.HALF
	var n:=Mech.span(run)
	var unit:=2*Mech.HALF/n
	var a:=0
	var b:=0
	if run.pick[0]>=0:a=g.scene.masks[0].cells
	if run.pick[1]>=0:b=g.scene.masks[1].cells
	# 未接上的格子是透明的占位轮廓。已经伸出的桥板完全交给三维实体。
	if run.card.kind!="raise" and run.rolling<0 and not run.crossed:
		for i in range(a,n-b):
			var p:=Vector2(left+unit*(i+.5),378)
			box(g,p,Vector2(unit-6,68),12,Color("#ffffff2c"),Color("#fffdddbe"),3)
			ball(g,p,6,Color("#fffdf8a9"))
	if run.card.kind!="gap" or run.rolling>=0 or run.crossed:return
	var y:=501.0
	if run.reason()=="long":y=523
	path(g,[Vector2(left,y),Vector2(right,y)],Color("#7c50398c"),9)
	path(g,[Vector2(left,y-2),Vector2(right,y-2)],Color("#fff2bb"),6)
	for i in n+1:
		var x:=left+unit*i
		var c:=ORANGE if i<a else (WATER if i>n-b else WOOD)
		path(g,[Vector2(x,y-11),Vector2(x,y+6)],c,4)
	for i in n:
		var p:=Vector2(left+(i+.5)*unit,y-2)
		ball(g,p,9,DEW,WOOD,1.53)
		if i<a:ball(g,p,6.4,ORANGE)
		if i>=n-b:ball(g,p,3.4 if i<a else 6.4,WATER)

func _controls(g) -> void:
	for side in 2:
		var wheel:=Layout.wheel(side)
		var picked:int=g.run.pick[side]
		if picked>=0:
			var p:=Layout.piece(side,picked)
			box(g,p,Vector2(149,134),22,Color.TRANSPARENT,GOLD,5)
			var flag:=p+Vector2(53,-51)
			ball(g,flag,14.1,BANKS[side],WHITE,2.76)
			check(g,flag,10)
		if g.run.latch[side]:
			var pin:=wheel+Vector2(47,-46)
			ball(g,pin,16.61,GREEN,DEW,3)
			check(g,pin,12.5)
		elif picked>=0 and g.run.rolling<0:
			g.draw_arc(wheel,69.1,-2.91,-.26,34,GOLD,5, true)
			if side==0:arrow(g,wheel+Vector2(63,-27),Vector2(.45,.9),11.41,GOLD)
			else:arrow(g,wheel+Vector2(-63,-27),Vector2(-.45,.9),11.41,GOLD)
	if g.run.ready() and g.run.rolling<0:
		g.draw_arc(Layout.BELL,78.2,0,TAU,58,GOLD,5,true)
		for s in [-1,1]:
			for j in 2:
				path(g,[Layout.BELL+Vector2(s*(68+j*8),-45+j*13),
					Layout.BELL+Vector2(s*(80+j*8),-54+j*13)],GOLD,4.5)

func _motion_hint(g) -> void:
	var id:String=g.cue if g.page==Layout.BOARD else g.flash
	if id.is_empty():return
	var p:=Layout.BELL
	match id.get_slice("/",0):
		"wheel":p=Layout.wheel(int(id.get_slice("/",1)))
		"piece":p=Layout.piece(int(id.get_slice("/",1)),int(id.get_slice("/",2)))
	var beat:=0.0
	if g.hub.motion:beat=.5-.5*cos(8*(g.cue_left+g.flash_left))
	# 指尖落在目标偏下方，不盖住桥件的数量和图案。
	p+=Vector2(0,13)
	ball(g,p,18+5*beat,Color("#fff5ba4a"),GOLD,4.3)
	hand(g,p-Vector2(0,9*beat),.86)

func _replay_banner(g) -> void:
	var p:=Layout.CLUE
	g.plate(Rect2(p-Vector2(252,34),Vector2(504,68)),PAPER,30,5,DEW,3)
	g.label("搭桥顺序",p-Vector2(166,0),27,INK)
	for i in 4:
		var code:int=g.works[g.recent_index].steps[i]
		var q:=p+Vector2(i*77-38,0)
		var filled:bool=g.rewind_step>i
		ball(g,q,21,BANKS[code/4] if filled else PALE)
		if code%4==3:
			ball(g,q,11,Color.TRANSPARENT,DEW if filled else WOOD,3)
			ball(g,q,3,DEW if filled else WOOD)
		else:g.label(str(code%4+1),q,24,DEW if filled else INK)
		if i<3:arrow(g,q+Vector2(38,0),Vector2.RIGHT,9,WOOD)

func _album(g) -> void:
	g.plate(Rect2(18,104,1244,594),Color("#fff2d4ed"),34,8,DEW,4)
	_nav(g)
	g.label("最近过桥的搭法" if g.category<0 else "发现的搭法  ·  "+str(g.category+1),Vector2(440,155),32,INK)
	var tab:Vector2=g.ui.at("recent")+Vector2.DOWN*_press(g,"recent")
	g.pill(Rect2(tab-Vector2(65,29),Vector2(130,58)),"最近",TEAL if g.category<0 else WOOD,26)
	for i in 3:
		var active:bool=g.book.earned[i]
		var q:=Vector2(937+118*i,151+_press(g,"found/"+str(i)))
		var count:int=g.book.found[i].size()
		var background:=ORANGE if i==g.category else (TEAL if active else PALE)
		g.pill(Rect2(q-Vector2(49,28),Vector2(98,56)),str(i+1),background,27,DEW if active else WOOD)
		if count>0:
			ball(g,q+Vector2(37,-19),13,GOLD,DEW,2)
			g.label(str(count),q+Vector2(37,-19),18,INK)
	for i in 6:
		var key:="work/"+str(i)
		var p:=Vector2(238+(i%3)*402,317+(i/3)*244+_press(g,key))
		if i>=g.works.size():
			box(g,p,Vector2(365,211),30,Color("#a3683a12"),PALE,3)
			if not g.works.is_empty():g.star(p,21,Color("#c58c5144"))
			continue
		g.plate(Rect2(p-Vector2(182,105),Vector2(364,210)),DEW,26,5-_press(g,key),PALE,3)
		var work=g.works[i]
		_mini(g,p,work)
		var title:String="自己设计" if work.free_build() else work.card.title+"  "+str(work.card.page+1)
		g.label(title,p+Vector2(-10,75),26,INK,244)
		ball(g,p+Vector2(137,73),20,TEAL)
		play(g,p+Vector2(137,73),14)
	if g.works.is_empty():
		g.plate(Rect2(327,283,626,227),PAPER,34,5,DEW,4)
		for i in 3:_person(g,Vector2(540+100*i,355),35,i)
		g.label("敲铃让小车过桥，这里就有记录啦",Vector2(640,444),30,INK,574)

func _mini(g,p:Vector2,work) -> void:
	var c=work.card
	var center:=p-Vector2(0,31)
	box(g,center,Vector2(328,126),24,Color("#b8e7ec"))
	for k in 3:
		var q:=center+Vector2(-102+103*k,40-10*(k%2))
		path(g,[q-Vector2(17,0),q+Vector2(17,0)],WHITE,3.05)
	for side in 2:
		var info:=Mech.wing(work,side)
		var dir:=Mech.direction(side)
		var size:float=info.width/Mech.HALF*106
		var bank:=center-Vector2(dir*136,-13)
		var a:=center-Vector2(dir*106,-4)
		var b:=a+Vector2(dir*size,-info.rise*.27)
		box(g,bank,Vector2(54,53),13,WOOD)
		box(g,bank-Vector2(0,19),Vector2(58,22),8,LEAF)
		var hue:Color=tint(Plans.COLORS[work.paints[side]]) if work.free_build() else BANKS[side]
		path(g,[a+Vector2(0,8),b+Vector2(0,8)],hue.darkened(.22),27)
		path(g,[a,b],hue,25)
		for j in info.cells:
			var q:=Layout.album_cell(a,b,j,info.cells)
			if work.free_build():
				match int(work.decor[side]):
					0:
						for n in 5:ball(g,q+Vector2.from_angle(n*TAU/5)*5,3.3,PINK)
						ball(g,q,3,GOLD)
					1:g.star(q,8,GOLD)
					2:heart(g,q,8,DEW)
					3:box(g,q,Vector2(7,14),3.5,LEAF)
			elif c.kind=="gap":ball(g,q,4.9,WHITE)
			elif c.kind in Plans.STRANDS:_seal(g,q,c.stripe(side,work.pick[side])[j],7.56)
			elif c.kind=="stations":g.label(str(c.stripe(side,work.pick[side])[j]),q,19,DEW)
		var q:Vector2=a.lerp(b,.5)+Vector2(0,-25)
		var n:int=c.value(side,work.pick[side])
		if c.kind in Plans.SEALS:_seal(g,q,n,12,true)
		elif c.kind in Plans.ITEMS or c.kind=="raise":g.label(str(n),q,23,INK)
		elif c.kind=="clock":g.label("%d%s"%[n/2,"点半" if n%2 else "点"],q,21,INK)
		elif c.kind=="beacon":g.star(b.lerp(a,(n-.5)/3.0)-Vector2(0,24),12,HONEY)
	_person(g,center+Vector2(136,-22),20,work.driver)
