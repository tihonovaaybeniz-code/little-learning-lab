extends RefCounted
## 工具箱和纸面图样。实体工地由 stage.gd 的正交相机提供，操作范围由 layout.gd 统一维护。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const Lines=preload("res://math/outing/lines.gd")
const Layout=preload("res://math/outing/layout.gd")
const Lens=preload("res://math/outing/lens.gd")
const Mini=preload("res://math/outing/mini.gd")
const WHITE:=Color.WHITE
const PAPER:=Color("#fff5da")
const INK:=Color("#633f33")
const TOAST:=Color("#bb723c")
const GOLD:=Color("#ffbd38")
const SUN:=Color("#ef9638")
const PINK:=Color("#e65e83")
const CORAL:=Color("#ed6656")
const BLUE:=Color("#368dc8")
const TEAL:=Color("#189d88")
const LILAC:=Color("#8968c7")
const FACES:=[Color("#f15767"),BLUE,TEAL,LILAC,SUN]
const SIDES:=["前面","右边","后面","左边","上面"]
var mini:=Mini.new()
var g
var a

func backdrop(view) -> void:
	g=view
	a=view.art
	if g.page==Layout.ALBUM:
		g.plate(Rect2(16,103,1248,594),Color("#fcebcde8"),46,8,WHITE,4)
		return
	g.plate(Rect2(15,103,821,501),Color("#fff1cc90"),47,4,Color("#fff8e9cc"),4)
	g.plate(Rect2(22,109,89,483),Color("#ffe7bdaa"),41,0,Color("#fff8eaaa"),3)
	var l=g.scene.live
	var p:Vector2=l.project(Vector3(l.size.x*.5,-.34,l.size.z*.5))
	a.oval(p+Vector2(0,2),minf(306,l.unit*(l.size.x+l.size.z)*.43),minf(38,600-p.y),Color("#7441232c"))

func draw(view) -> void:
	g=view
	a=view.art
	if g.page==Layout.ALBUM:_shelf()
	else:
		_landmarks()
		g.plate(Layout.RIGHT,PAPER,40,8,WHITE,5)
	for item in g.controls.buttons:_control(item)
	_feedback()

func _rect(center:Vector2,w:float,h:float) -> Rect2:
	return Rect2(center-Vector2(w,h)*.5,Vector2(w,h))

func _arrow(p:Vector2,dir:int,c:Color,w:float=8) -> void:
	for sign_y in [-1,1]:a.line(p+Vector2(dir*8,0),p+Vector2(-dir*7,sign_y*14),c,w)

func _orbit(p:Vector2,dir:int,c:Color) -> void:
	var start:=.41*PI if dir==1 else .59*PI
	var end:=start+dir*PI*1.57
	var q:=p+Vector2.from_angle(end)*13
	var tangent:=Vector2(-sin(end),cos(end))*dir
	a.arc(p,13,start,end,c,5)
	a.poly([q+tangent*6,q-tangent*4+tangent.orthogonal()*7,q-tangent*4-tangent.orthogonal()*7],c,2)

func _eye(p:Vector2,r:float,c:Color) -> void:
	a.oval(p,r,r*.7,c)
	a.circle(p,r*.51,BLUE)
	a.circle(p,r*.31,INK)
	a.circle(p+Vector2(-.12,-.17)*r,r*.13,WHITE)

func _face(p:Vector2,face:int,r:float=18.0) -> void:
	var color:Color=FACES[face]
	a.circle(p,r+2,WHITE)
	a.bead(p,r,color,false)
	match face:
		B.FRONT:
			for side in [-1,1]:a.circle(p+r*Vector2(side*.24,-.15),r*.34,WHITE)
			a.poly([p+Vector2(-.555,0)*r,p+Vector2(.555,0)*r,p+Vector2(0,.61)*r],WHITE)
		B.RIGHT:g.star(p,r*.74,WHITE)
		B.BACK:
			a.circle(p,r*.58,WHITE)
			a.circle(p+r*Vector2(.27,-.18),r*.5,color)
		B.LEFT:
			a.oval(p,r*.36,r*.68,WHITE,.7)
			a.line(p-Vector2(.4,-.4)*r,p+Vector2(.3,-.3)*r,color,2)
		B.TOP:_eye(p,r*.76,WHITE)

func _tally_color(index:int) -> Color:
	var level:int=g.state.stack[index][2]
	return B.tint(g.state.card.world+level*2)

func _counted() -> void:
	if g.state.card.mode!=C.COUNT:return
	for n in g.state.paired.size():
		var i:int=g.state.paired[n]
		if not g.scene.count_positions.has(i):continue
		var point:Vector2=g.scene.count_positions[i]
		_chip(point,n+1,_tally_color(i).darkened(.22))

func _landmarks() -> void:
	var l=g.scene.live
	if g.scene.turn_time>0:return
	_counted()
	var list:=[]
	if l.mode==Lens.TOP:list=[0,1,2,3]
	elif l.mode==Lens.FACE:list=[l.side]
	else:list=[l.side,(l.side+1)%4]
	for i in list:
		var p:Vector2=l.mark(i)
		p.y=clampf(p.y,127,580)
		_face(p,i,17)
	if g.scene.layer>=0:
		var mark:Vector2=Vector2(181,144)
		g.plate(_rect(mark,109,55),LILAC,24,4,WHITE,3)
		g.label("第 %d 层"%(g.scene.layer+1),mark,26,WHITE,95)

func _chip(p:Vector2,value:int,shade:Color=TEAL) -> void:
	a.circle(p,17,WHITE)
	a.bead(p,15,shade,false)
	g.label(str(value),p-Vector2(0,1),22,WHITE,28)

func _basket(p:Vector2,d:float) -> void:
	a.begin(p,d)
	a.arc(Vector2(0,-3),28,PI,TAU,TOAST,10)
	a.arc(Vector2(0,-4),28,PI,TAU,GOLD,5)
	var shape:=[Vector2(-40,-6),Vector2(40,-6),Vector2(29,29),Vector2(-29,29)]
	a.poly(shape,Color("#e39c52"),8,TOAST)
	for dx in [-22,0,22]:a.line(Vector2(dx,-8),Vector2(dx*.78,24),Color("#ffcc79"),8)
	a.line(Vector2(-41,-6),Vector2(41,-6),Color("#ffbc56"),14)
	a.line(Vector2(-40,-10),Vector2(40,-10),Color("#ffe19c"),4)
	a.end()

func _layers(p:Vector2,color:Color) -> void:
	for i in [1,0,-1]:
		var q:=p+Vector2(0,10*i)
		a.poly([q+Vector2(-18,0),q+Vector2(0,-7),q+Vector2(18,0),q+Vector2(0,7)],color,2,Color("#a396ce"))

# 俯视始终北向朝上。放下积木的方向与手中零件、工地图纸保持一致。
func _model_side() -> int:
	return 0 if g.scene.lens.mode==Lens.TOP else g.state.side

func _mini_tool(p:Vector2,k:int,w:float,h:float,carried:bool=false) -> void:
	if k==Layout.BIN:
		_basket(p,minf(h*1.18,w))
		return
	var hue:int=g.hue if g.page==Layout.FREE else [1,0,2,3,4,0,1][k]
	var turn:int=g.turns[k]
	if carried and g.hands.source>=0:
		var original:Array=g.state.stack[g.hands.source]
		turn=original[4]
		hue=original[5]
	var part:=B.make(k,0,0,0,turn,hue)
	mini.draw(g,"hand" if carried else "tool"+str(k),[part],B.size_of(k,turn),_rect(p,w,h),Mini.ORDINARY,_model_side())

func _tools(item:Dictionary,r:Rect2,p:Vector2,depth:float) -> void:
	var k:=int(item.id.get_slice("/",1))
	var selected:bool=k==g.tool
	var compact:bool=g.page==Layout.FREE
	var tone:=Color("#d9b78d") if k==Layout.BIN else B.tint([1,0,2,3,4,0,1][k])
	var edge:=GOLD if selected else tone.lightened(.48)
	var count:int=g.state.stock.get(k,0)
	var empty:=k!=Layout.BIN and count<=0
	g.plate(r,Color("#fff0b4") if selected else tone.lightened(.85),21,depth,edge,5 if selected else 3)
	var max_h:=44.0 if compact else 88.0
	var max_w:float=r.size.x-(18 if compact else 25)
	_mini_tool(p-Vector2(0,12 if compact else 9),k,max_w,max_h)
	g.label(item.label,p+Vector2(0,25 if compact else 58),23 if compact else 28,INK,r.size.x-13)
	if selected:a.check(p-r.size*.5+Vector2(15,15),12 if compact else 15,TEAL)
	if not compact and k!=Layout.BIN and g.state.card.mode!=C.SHADOW:
		_chip(p+Vector2(r.size.x*.5-20,-66),count,Color("#9c8e79") if empty else TEAL)
	if empty:g.plate(r,Color("#f6eee59a"),21,0,Color.TRANSPARENT,0)

func _tray(r:Rect2,p:Vector2) -> void:
	g.plate(r,Color("#ffdfac"),25,0,Color("#e8b479"),3)
	var count:int=g.state.beads
	for n in 15:
		var pos:=p+Vector2((n%5-2)*57,-57+floori(n/5.0)*46)
		a.circle(pos,20,Color("#bc7c48"))
		a.circle(pos+Vector2(0,2),19,Color("#f1c087"))
		if n<g.state.paired.size():
			var shade:=_tally_color(g.state.paired[n])
			_chip(pos,n+1,shade.darkened(.22))
		elif n<count:a.bead(pos,17,[PINK,BLUE,TEAL][floori(n/5.0)])
	g.label("一共  %d  块"%count,p+Vector2(0,69),25,INK)

func _blueprint(r:Rect2,p:Vector2) -> void:
	var c:Dictionary=g.state.card
	g.plate(r,Color("#f5e3b8"),24,0,Color("#e3b67a"),3)
	for i in 3:a.circle(r.position+Vector2(19,39+52*i),5,Color("#c59a63"))
	mini.draw(g,"plan",c.target,c.size,_rect(p+Vector2(8,-2),r.size.x-50,r.size.y-22),Mini.PLAN,_model_side())
	if g.finished:a.check(r.end-Vector2(27,27),20)

func _plan(id:int,r:Rect2,p:Vector2) -> void:
	var c:Dictionary=g.state.card
	var plan:Dictionary=c.plans[id]
	var face:int=plan.face
	var lens=g.scene.lens
	var chosen:bool=(face==B.TOP and lens.mode==Lens.TOP) or (face in [0,1,2,3] and face==lens.side and lens.mode==Lens.FACE)
	var color:Color=FACES[face] if face>=0 else LILAC
	g.plate(r,color.lightened(.84),21,0,color if chosen else color.lightened(.47),5 if chosen else 3)
	if face<0:
		g.label("找找这一面",p-Vector2(0,64),27,INK)
	else:
		_face(p+Vector2(-31,-64),face,15)
		g.label(SIDES[face],p+Vector2(15,-64),23,INK)
	var span:Vector2i=plan.span
	var unit:=minf(48,minf((r.size.x-19)/span.x,115.0/span.y))
	var now:int=B.shadow(g.state.stack,c.size,face) if face>=0 else 0
	var aim:Vector2=p+Vector2(0,18)-Vector2(span-Vector2i.ONE)*(.5*unit)
	for y in span.y:
		for x in span.x:
			var q:=aim+Vector2(x,y)*unit
			var bit:=1<<(x+4*y)
			var expected:bool=(bit&plan.shadow)!=0
			var have:bool=(bit&now)!=0
			var fill:=Color("#fffdf2")
			if expected:fill=TEAL if have else color
			elif have:fill=CORAL
			g.plate(_rect(q,unit-2,unit-2),fill,unit*.17,0,WHITE,1)
			if have and not expected:
				a.line(q+Vector2(-1,-1)*unit*.18,q+Vector2(1,1)*unit*.18,WHITE,3)
				a.line(q+Vector2(-1,1)*unit*.18,q+Vector2(1,-1)*unit*.18,WHITE,3)
			elif have:a.circle(q,unit*.12,WHITE)
	if (face>=0 and plan.shadow==now) or g.finished:a.check(r.end-Vector2(14,17),12)

func _toggle(item:Dictionary,r:Rect2,p:Vector2,depth:float) -> void:
	var id:String=item.id
	var label:String=item.label
	var color:=TEAL
	match id:
		"undo","redo":color=Color("#6b8faa")
		"turn_left","turn_right","look","overhead":color=BLUE
		"home":color=CORAL
		"album","layer":color=LILAC
		"reset":color=CORAL
		"spin":color=SUN
	if not item.enabled:color=Color("#ae9989")
	g.plate(r,color,27,depth,WHITE,3)
	var q:=p-Vector2(0,14)
	match id:
		"turn_left","turn_right":_orbit(q,-1 if id=="turn_left" else 1,WHITE)
		"undo","redo":a.return_arrow(q,id=="undo")
		"reset":
			if g.ask==id:
				label="确认"
				g.label("？",q,32,WHITE)
			else:_orbit(q,-1,WHITE)
		"spin":
			var end:=q+Vector2(13,7)
			a.arc(q+Vector2(-6,8),19,-PI*.5,0,WHITE,6)
			a.poly([end+Vector2(0,8),end+Vector2(-8,-3),end+Vector2(8,-3)],WHITE,3)
			a.line(q+Vector2(-14,-11),q+Vector2(-6,-11),WHITE,6)
		"layer":_layers(q,WHITE)
		"look":_eye(q,19,WHITE)
		"overhead":
			for i in 4:
				var spot:=q+Vector2(-8+16*(i%2),-8+16*(i>>1))
				g.plate(_rect(spot,13,13),WHITE,4,0,WHITE,0)
		"album":
			a.line(q+Vector2(-18,15),q+Vector2(18,15),WHITE,5)
			g.star(q,14,WHITE)
		"home":
			a.poly([q+Vector2(-17,0),q+Vector2(0,-15),q+Vector2(17,0)],WHITE,3)
			g.plate(_rect(q+Vector2(0,7),24,16),WHITE,3,0,WHITE,0)
			g.plate(_rect(q+Vector2(0,11),8,9),CORAL,3,0,CORAL,0)
	g.label(label,p+Vector2(0,20),24,WHITE,r.size.x-11)

func _big(item:Dictionary,r:Rect2,p:Vector2,depth:float) -> void:
	var id:String=item.id
	var color:=TEAL
	var text:String=item.label
	match id:
		"advance","save","bring","restore":color=CORAL if id=="advance" else TEAL
		"hide":color=TOAST
		"to_album","album_back","prior_item","next_item":color=LILAC
	if not item.enabled:color=Color("#aa9883")
	var alert:bool=g.ask==id
	if alert:
		text="再点确认"
		color=CORAL
	g.plate(r,color,r.size.y*.46,depth,WHITE,4)
	if id in ["check","advance","save","bring","hide"] and not alert:
		var q:=p-Vector2(103,0)
		if id=="check":a.check(q,22,TEAL)
		elif id=="advance":_arrow(q,1,WHITE,8)
		elif id=="save":
			a.line(q+Vector2(-24,18),q+Vector2(24,18),WHITE,6)
			g.star(q-Vector2(0,4),20,GOLD)
		elif id=="bring":_arrow(q,-1,WHITE,8)
		else:_basket(q,49)
		g.label(text,p+Vector2(24,0),33,WHITE,r.size.x-94)
	else:g.label(text,p,31,WHITE,r.size.x-24)

func _control(item:Dictionary) -> void:
	var p:Vector2=item.at
	var r:Rect2=item.rect
	var id:String=item.id
	var tag:=id.get_slice("/",0)
	var depth:=6.0
	if g.hands.down==id and not g.hands.drag:
		r.position.y+=4
		p.y+=4
		depth=2.0
	match tag:
		"mascot":
			if g.hands.down==id:_ring(p,47)
		"title":
			var color:=TEAL if g.page==Layout.SITE else LILAC
			g.plate(r,color,24,depth,WHITE,3)
			g.label(item.label,p-Vector2(0,9 if g.page==Layout.SITE else 0),30,WHITE,r.size.x-17)
			if g.page==Layout.SITE:
				for i in 3:
					var q:=p+Vector2((i-1)*31,20)
					if g.store.completed(g.world,i):g.star(q,11,GOLD)
					else:
						a.circle(q,7,WHITE)
						if i==g.state.card.stage:a.circle(q,4,SUN)
			elif g.page==Layout.VIEW:
				var legend:String=Lines.WORLDS[g.state.card.world][1]
				g.plate(_rect(Vector2(1055,313),354,153),Color("#f5d7b4"),27,0,WHITE,3)
				g.label(legend,Vector2(1055,284),32,INK,321)
				g.label("积木  %d  件"%g.state.stack.size(),Vector2(1055,343),28,TOAST,292)
		"prev","next","prev_page","next_page":
			g.plate(r,SUN,30,depth)
			_arrow(p,-1 if tag.begins_with("prev") else 1,WHITE)
		"tool":_tools(item,r,p,depth)
		"plan":_plan(int(id.get_slice("/",1)),r,p)
		"paint":
			var i:=int(id.get_slice("/",1))
			var color:=B.tint(i)
			var selected:bool=g.hue==i
			g.plate(r,color.lightened(.7),28,depth,GOLD if selected else WHITE,4)
			a.bead(p,29,color)
			if selected:a.check(p+Vector2(30,-21),13)
		"model":_blueprint(r,p)
		"tray":_tray(r,p)
		"turn_more":
			g.plate(r,BLUE.lightened(.78),28,depth,BLUE.lightened(.43),4)
			var q:=p-Vector2(0,13)
			a.oval(q,102,32,Color("#6393cd"))
			a.oval(q-Vector2(0,4),102,31,Color("#96cef0"))
			a.oval(q-Vector2(0,4),85,21,Color("#e0f3fa"))
			for i in 4:
				var angle:float=PI*.5*(i-g.state.side)
				_face(q+Vector2(sin(angle)*98,cos(angle)*30-6),i,18)
			_arrow(q+Vector2(128,-2),1,BLUE)
			g.label(item.label,p+Vector2(0,50),28,INK)
		"plus","minus","star","again":
			var color:=TEAL if id in ["plus","star"] else SUN
			if not item.enabled:color=Color("#b4a393")
			g.plate(r,color,27,depth)
			var q:=p-Vector2(0,17)
			if id in ["plus","minus"]:
				a.line(q-Vector2(20,0),q+Vector2(20,0),WHITE,11)
				if id=="plus":a.line(q-Vector2(0,20),q+Vector2(0,20),WHITE,11)
			elif id=="star":g.star(q,32,GOLD)
			else:_orbit(q,-1,WHITE)
			g.label("确认重搭" if g.ask==id else item.label,p+Vector2(0,36),27,WHITE,r.size.x-16)
		"display":_display(int(id.get_slice("/",1)),p,r,depth)
		"undo","redo","turn_left","turn_right","look","overhead","layer","home","album","reset","spin":_toggle(item,r,p,depth)
		_:_big(item,r,p,depth)

func _shelf() -> void:
	g.label("小小建筑展",Vector2(640,151),38,INK,420)
	for y in [429,664]:
		g.plate(Rect2(116,y-9,1048,18),Color("#d5864a"),9,4,Color("#ffd087"),2)
	for i in 4:
		var p:=Vector2(580+i*40,684)
		a.circle(p,9,WHITE)
		if i==g.shelf_page:a.circle(p,7,TEAL)
		else:a.circle(p,5,Color("#d6b57d"))

func _display(i:int,p:Vector2,r:Rect2,depth:float) -> void:
	var item:Dictionary=g.store.shelf[i]
	var empty:=item.is_empty()
	var seen:bool=not empty and i==g.display_id
	g.plate(r,Color("#f9dfb7") if empty else PAPER,28,depth,GOLD if seen else WHITE,5 if seen else 3)
	if empty:
		a.circle(p,44,Color("#ecc58e"))
		g.star(p,33,Color("#fff5dd"))
		return
	a.oval(p+Vector2(0,54),108,17,Color("#9e674347"))
	mini.draw(g,"shelf"+str(i%6),item.stack,Vector3i(4,4,4),_rect(p-Vector2(0,22),234,131),Mini.EXHIBIT,item.side)
	g.pill(_rect(p+Vector2(0,74),213,47),Lines.WORLDS[item.world][1],TEAL,24)
	g.star(p+Vector2(130,-75),20,GOLD)

func _ring(p:Vector2,r:float,color:Color=GOLD) -> void:
	a.arc(p,r,0,TAU,WHITE,9)
	a.arc(p,r,0,TAU,color,5)

func _hand(p:Vector2) -> void:
	var orientation:=PI-.17 if p.y>556 else (-.37 if p.x<1140 else .47)
	a.begin(p,84,orientation)
	for i in 2:
		var color:=Color("#ae733f") if i==0 else PAPER
		var grow:=4.0 if i==0 else 0.0
		a.oval(Vector2(8,37),21+grow*.64,24+grow*.65,color)
		a.line(Vector2.ZERO,Vector2(0,35),color,12+grow)
		a.line(Vector2(4,49),Vector2(-15,35),color,11+grow)
		for finger in 3:
			var x:=10.0+8*finger
			a.line(Vector2(x,39),Vector2(x,20+4*finger),color,11+grow)
	a.line(Vector2(-5,61),Vector2(17,61),TEAL,12)
	a.end()

func _feedback() -> void:
	if g.nudge_time>0 and g.page!=Layout.ALBUM:
		var p:Vector2=g.nudge
		var r:float=30+(1-g.nudge_time/.47)*9 if a.motion else 33
		_ring(p,r,CORAL)
	if not g.rebound.is_empty() and a.motion:
		var part:Array=g.rebound.part
		var t:float=1.0-g.rebound.life/g.RETURN_TIME
		var q:Vector2=g.rebound.start.lerp(g.rebound.home,smoothstep(0,1,t))
		q.y=maxf(141.0,q.y-44.0*sin(t*PI))
		mini.draw(g,"return",[part],B.size_of(part[0],part[4]),_rect(q,78,66),Mini.ORDINARY,_model_side())
		return
	if g.hands.drag and g.hands.carry>=0 and g.page!=Layout.ALBUM:
		var data:Dictionary=g.hands.ghost
		if not data.is_empty() and not data.piece.is_empty():
			mini.ghost(g,g.scene.lens,data.piece,data.reason=="")
		var q:Vector2=g.hands.pointer-Vector2(0,37)
		a.circle(q,48,Color("#fff7dadd"))
		_mini_tool(q,g.hands.carry,78,66,true)
		return
	if g.guide_left<=0 or g.guide.is_empty() or g.hands.down!="" or g.guide.key=="":return
	var at:Vector2=g.controls.at(g.guide.key)
	if at==Vector2.ZERO:return
	var to:Vector2=g.guide.to
	var radius:=34.0+sin(a.time*4.5)*3 if a.motion else 34.0
	_ring(at,radius)
	if to==Vector2.ZERO:
		_hand(at)
		return
	_ring(to,radius)
	var n:=clampi(roundi(at.distance_to(to)/20),6,51)
	for i in range(2,n-1):
		var dot:=at.lerp(to,i/float(n))
		a.circle(dot,5,WHITE)
		a.circle(dot,3.2,SUN)
	var f:=smoothstep(.16,.79,1-fposmod(g.guide_left,2.0)*.5) if a.motion else 1.0
	_hand(at.lerp(to,f))
