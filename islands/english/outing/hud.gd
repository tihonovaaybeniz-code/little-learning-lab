extends RefCounted
## 给不会识字的孩子保留四个有形状区分的路标。图标与手势指引和街面机关共用坐标。
const Orbit:=preload("res://english/outing/orbit.gd")
const Scene:=preload("res://english/outing/assemblies.gd")
const Tales:=preload("res://english/outing/lines.gd")
const Props:=preload("res://english/props.gd")
const Recap:=preload("res://english/outing/recap.gd")
const PAPER:=Color("fff8e6")
const WHITE:=Color("fffeef")
const LEMON:=Color("ffe485")
const SEA:=Color("159a90")
const SKY:=Color("2a92c9")
const BLUE:=Color("2a6f9d")
const PURPLE:=Color("8e62bd")
const ROSE:=Color("ed635a")
const CARAMEL:=Color("c47439")
const LEATHER:=Color("e79043")
const OAT:=Color("ffe6b5")
const HONEY:=Color("ffba37")
const CHOCOLATE:=Color("693e34")
const LIGHT_INK:=Color("85504b")
const MINT:=Color("c9f3d9")
var beat:=0.0

static func _box(center:Vector2,w:float,h:float) -> Rect2:
	return Rect2(center-Vector2(w,h)*0.5,Vector2(w,h))

static func _hex(code:int) -> Color:
	return Color.hex((code<<8)|255)

static func _dot(g,p:Vector2,r:float,tint:Color) -> void:
	g.draw_circle(p,r,tint,true,-1,true)

static func _stroke(g,a:Vector2,b:Vector2,width:float,tint:Color) -> void:
	g.draw_line(a,b,tint,width,true)
	_dot(g,a,width*0.5,tint)
	_dot(g,b,width*0.5,tint)

static func _medal(g,p:Vector2,r:float,tint:Color,edge:Color=WHITE) -> void:
	_dot(g,p+Vector2(0,6),r+2,Color(0.27,0.12,0.05,0.19))
	_dot(g,p+Vector2(0,4),r,tint.darkened(0.32))
	_dot(g,p,r,edge)
	_dot(g,p,r-3.1,tint)
	g.draw_arc(p,r-7,3.89,5.49,17,Color(1,1,1,0.43),3.3,true)

func underlay(g) -> void:
	beat=sin(4.3*g.clock) if g.motion else 0
	if g.page=="street":
		# 背包底板在实物之下，左边的皮扣放在前景。拖走时可以看到里面已经空了。
		g.draw_set_transform(Vector2(640,560),0,Vector2(1,0.20))
		for i in 6:_dot(g,Vector2.ZERO,442-13*i,Color(0.31,0.15,0.09,0.051))
		g.draw_set_transform(Vector2.ZERO)
		var rect:Rect2=Orbit.CONTROLS.bag
		g.plate(rect,CARAMEL,32,6,WHITE,4)
		g.plate(rect.grow(-7),OAT if g.trail.pocket.is_empty() else PAPER,26,0,LEATHER,3)
	else:
		var spot:=Vector2(640,528)
		g.draw_set_transform(spot,0,Vector2(1,0.15))
		for i in 5:_dot(g,Vector2.ZERO,(427 if g.page=="album" else 197)-i*11,Color(0.31,0.15,0.09,0.058))
		g.draw_set_transform(Vector2.ZERO)

func controls(g) -> void:
	if g.page=="street":
		_guidance(g)
		_caption(g)
		_street(g)
	elif g.page=="album":
		_shelf(g)
	elif g.page=="recap":
		_caption(g)
		_recap(g)
	else:
		_caption(g)
		_finished(g)

func _caption(g) -> void:
	var voice:Dictionary=g.echo_line()
	var bilingual:bool=g.journal.bilingual or g.assistance>=2 or g.page in ["won","recap"]
	var key:String=voice.get("key","")
	var actor:=key.get_slice("|",0) if key.contains("|") else ""
	var tone:=ROSE if actor=="bunny" else SKY if actor=="bear" else SEA
	var is_word:=actor.is_empty()
	var box:Rect2=Orbit.CONTROLS.voice
	g.plate(box,PAPER,34,5,tone,4)
	var center:=box.get_center()
	var p:=center-Vector2(356,0)
	_medal(g,p,38,tone.lightened(0.64))
	if actor in ["bunny","bear"]:
		Props.draw(g,actor,p-Vector2(0,2),77,g.clock if g.motion else 0.0)
	else:
		_speaker(g,p,tone)
	if not is_word:
		_speaker(g,center+Vector2(368,0),tone,0.84)
	else:
		g.star(center+Vector2(370,0),17,HONEY)
	var text:String=voice.get("text","")
	var zh:String=voice.get("zh","")
	g.label(text,center+Vector2(5,-16 if bilingual else 0),35 if bilingual else 38,g.ink,628)
	if bilingual:g.label(zh,center+Vector2(5,23),25,LIGHT_INK,628)

func _speaker(g,p:Vector2,tone:Color,k:float=1) -> void:
	var points:=PackedVector2Array()
	for q in [Vector2(-18,-7),Vector2(-10,-7),Vector2(0,-17),Vector2(0,17),Vector2(-10,7),Vector2(-18,7)]:points.append(p+q*k)
	g.draw_colored_polygon(points,tone)
	for j in 2:
		g.draw_arc(p,(10+8*j)*k,-0.81,0.81,15,tone,4*k,true)

func _nav(g) -> void:
	for i in 2:
		var p:Vector2=Orbit.CONTROLS["prev" if i==0 else "next"].get_center()
		var side:=1 if i else -1
		_medal(g,p,47,PAPER)
		var arrow:=p+Vector2(11*side,0)
		for d in [-1,1]:
			_stroke(g,arrow+Vector2(0,3),p+Vector2(-8*side,d*20+3),11,LEATHER)
			_stroke(g,arrow,p+Vector2(-8*side,d*20),11,ROSE)

func _sign(g,id:int,p:Vector2,r:float) -> void:
	var color:=_hex(Scene.STREETS[id])
	match id:
		0:
			for side in [-1,1]:
				_dot(g,p+Vector2(side*0.42,-0.28)*r,r*0.56,color)
			g.draw_colored_polygon(PackedVector2Array([p+Vector2(-0.89,0)*r,p+Vector2(0.89,0)*r,
				p+Vector2(0,0.89)*r]),color)
			_dot(g,p+Vector2(-0.51,-0.50)*r,r*0.14,WHITE)
		1:
			for j in 5:_dot(g,p+Vector2.from_angle(j*TAU/5-PI*0.5)*r*0.62,r*0.42,color)
			_dot(g,p,r*0.42,LEMON)
		2:
			g.star(p,r*0.99,color)
			g.star(p,r*0.52,LEMON)
		3:
			for s in [1.0,0.48]:
				var shape:=PackedVector2Array()
				for j in 4:shape.append(p+Vector2.from_angle(j*PI*0.5)*r*s)
				g.draw_colored_polygon(shape,color if s==1.0 else LEMON)


func _street(g) -> void:
	var controls:Dictionary=Orbit.CONTROLS
	var t=g.trail
	_nav(g)
	var zh:bool=g.journal.bilingual
	g.pill(controls.chinese,"收起中文" if zh else "看中文",SEA if zh else SKY,29)
	g.pill(controls.album,"藏品柜",PURPLE,31)
	g.star(Vector2(1092,126),15,HONEY)
	_satchel(g)
	g.plate(Rect2(366,596,548,104),PAPER,48,6,WHITE,4)
	for j in 4:
		var p:Vector2=Orbit.MARKERS[j]
		var selected:bool=g.orbit.side==j
		var guided:bool=g.assistance>=2 and not selected and t.face()==j
		var fill:=_hex(Scene.STREETS[j])
		if selected:
			_medal(g,p,46,fill)
			_dot(g,p,33.5,WHITE)
		else:
			_medal(g,p,41,fill.lightened(0.75))
		_sign(g,j,p,24.5)
		if guided:
			_ring(g,p,47,HONEY)
			g.star(p-Vector2(0,52+3*beat),18,HONEY)
	_help_button(g)
	if t.verb()=="beat" and g.orbit.front(t.focus()) and not g.orbit.turning:
		var point:Vector2=g.orbit.point(t.focus())-Vector2(0,103)
		var count:int=t.repeats()
		g.plate(_box(point,count*30+28,42),PAPER,21,3,WHITE,3)
		for j in count:
			var x:float=(j-(count-1)*0.5)*30
			if j<t.taps:g.star(point+Vector2(x,0),12,HONEY)
			else:
				_dot(g,point+Vector2(x,0),10,Color("ebc381"))
				_dot(g,point+Vector2(x,0),6.5,WHITE)

func _satchel(g) -> void:
	var t=g.trail
	var p:=Vector2(68,647)
	# 提把、包边、缝线和小搭扣。空着时给小朋友一个明显的收纳目的地。
	g.draw_arc(p-Vector2(0,18),14,PI,TAU,21,CARAMEL,8,true)
	g.plate(_box(p,78,67),CARAMEL,18,4,WHITE,3)
	g.plate(_box(p-Vector2(0,13),78,38),LEATHER,16,3,OAT,2)
	for j in 7:
		var x:float=-27+9*j
		_stroke(g,p+Vector2(x,-23),p+Vector2(x+3,-23),2,OAT)
	g.plate(_box(p+Vector2(0,5),24,22),HONEY,7,2,LEMON,2)
	_dot(g,p+Vector2(0,5),4.2,CARAMEL)
	if t.pocket.is_empty():
		if t.paint!="":
			for i in t.pigments.size():
				var spot:=Vector2(140+53*i,645)
				_dot(g,spot,24,WHITE)
				_dot(g,spot,20,_hex(Scene.HUES[t.pigments[i]]))
			if t.pigments.size()>1:
				_stroke(g,Vector2(217,645),Vector2(237,645),5,CARAMEL)
				for d in [-1,1]:_stroke(g,Vector2(229,637 if d==-1 else 653),Vector2(237,645),5,CARAMEL)
				_dot(g,Vector2(276,645),33,WHITE)
				_dot(g,Vector2(276,645),28,_hex(Scene.HUES[t.paint]))
				_dot(g,Vector2(268,635),5.6,WHITE)
		else:
			g.label("侦探包",Vector2(211,644),32,CHOCOLATE,168)
	elif g.gesture.motion!="carry":
		_medal(g,p+Vector2(30,-30),17.5,ROSE)
		g.label(str(t.pocket.size()),p+Vector2(30,-30),21,WHITE,25)
	if g.gesture.motion=="pack" or (t.verb()=="take" and g.assistance>=3):
		g.draw_arc(Vector2(208,646),42+beat*2.0,0,TAU,42,SEA,4.2,true)

func _help_button(g) -> void:
	var r:Rect2=Orbit.CONTROLS.hint
	g.plate(r,SEA,43,6,WHITE,4)
	var p:=r.get_center()-Vector2(67,3)
	_stroke(g,p+Vector2(11,11),p+Vector2(25,25),10,LEMON)
	_dot(g,p,23,WHITE)
	_dot(g,p,17,MINT)
	g.star(p,11,HONEY)
	var text:String="再听听" if g.assistance==0 else "给提示" if g.assistance==1 else "帮我找"
	g.label(text,r.get_center()+Vector2(29,0),30,WHITE,121)

func _guidance(g) -> void:
	var t=g.trail
	var drag=g.gesture
	if t.completed() or g.orbit.turning or drag.motion=="rotate":return
	if drag.preview:
		if drag.target>=0:_ring(g,g.orbit.point(drag.target),66,SKY)
		return
	if not g.orbit.front(t.focus()):return
	var start:Vector2=g.orbit.point(t.focus())
	var end:=Vector2.ZERO
	if t.partner()>=0:end=g.orbit.point(t.partner())
	if drag.motion=="match" or drag.motion=="carry":
		_ring(g,end if drag.motion=="match" else start,77,SEA)
		return
	if drag.held:return
	if t.partner()>=0 and g.selected==t.focus():
		_ring(g,start-Vector2(0,12),68,SEA)
		_between(g,start,end)
		_ring(g,end,73,HONEY)
		_hand(g,end+Vector2(44,38))
		return
	if g.assistance<3:return
	_ring(g,start,71,HONEY)
	if t.partner()>=0:
		_between(g,start,end)
		_ring(g,end,68,SEA)
		_hand(g,end+Vector2(44,38))
	elif t.verb() in ["take","give","ride"]:
		var give:bool=t.verb()!="take"
		var bag:=Scene.POUCH
		# 两侧的大路标要露在地面上。引导只用点线，不把整条路径画成不可穿越的墙。
		if give:_between(g,bag,start)
		else:_between(g,start,bag)
		_hand(g,start+Vector2(44,38))
	else:
		var direction:=Vector2.ZERO
		match t.guidance():
			"lift","open":direction=Vector2(0,-35)
			"pull":direction=Vector2(0,35)
			"sweep":direction=Vector2(31,0)
		var shift:=direction*(0.5+0.5*beat)
		if t.guidance()=="twist":
			var path:float=fmod(g.clock,1.6)*TAU/1.6 if g.motion else -0.62
			shift=Vector2(cos(path),sin(path))*22
		_hand(g,start+Vector2(46,30)+shift)

func _between(g,first:Vector2,last:Vector2) -> void:
	var vector:=last-first
	var count:=clampi(int(vector.length()/24),7,20)
	var progress:float=fmod(g.clock,1.57)/1.57 if g.motion else 0.75
	for i in range(1,count):
		var t:=float(i)/float(count)
		var spot:=first.lerp(last,t)-Vector2(0,25*sin(PI*t))
		var r:=6.4 if absf(t-progress)<0.1 else 4.3
		_dot(g,spot,r+2,WHITE)
		_dot(g,spot,r,HONEY)

func _ring(g,center:Vector2,r:float,col:Color) -> void:
	var val:=r+2.2*beat
	g.draw_arc(center,val,0,TAU,50,WHITE,8,true)
	g.draw_arc(center,val,0,TAU,50,col,4,true)

func _hand(g,tip:Vector2) -> void:
	tip+=Vector2(0,3*beat)
	for i in 2:
		var extra:=3.0 if i==0 else 0.0
		var c:=CARAMEL if i==0 else WHITE
		_stroke(g,tip,tip+Vector2(9,24),12+extra*2,c)
		_stroke(g,tip+Vector2(-6,23),tip+Vector2(11,36),12+extra*2,c)
		for j in 3:
			var p:=tip+Vector2(14+7*j,12+4*j)
			_stroke(g,p,p+Vector2(3,17),9+extra*2,c)
		_dot(g,tip+Vector2(17,31),16+extra,c)
	_stroke(g,tip+Vector2(12,48),tip+Vector2(32,40),11,SEA)

func _finished(g) -> void:
	var ct:Dictionary=Orbit.CONTROLS
	var star_count:=0
	for i in 3:
		if g.journal.has(g.trail.island,i):star_count+=1
	g.plate(Rect2(350,491,276,68),PAPER,34,5,WHITE,4)
	for i in 3:
		var p:=Vector2(427+i*61,525)
		g.star(p,22,HONEY if g.journal.has(g.trail.island,i) else Color("e7ceb1"))
	g.pill(ct.story,"回听故事",SEA,31)
	_speaker(g,Vector2(707,523),WHITE,0.8)
	g.pill(ct.map,"回到地图",SKY,34)
	g.pill(ct.again,"再找一条线索" if star_count<3 else "再去探险",ROSE,38)
	g.pill(ct.shelf,"藏品柜",PURPLE,34)

func _recap(g) -> void:
	var ct:Dictionary=Orbit.CONTROLS
	g.pill(ct.close,"返回",SKY,30)
	g.pill(ct.local,"听完这句" if g.recap.autoplay else "连着听",ROSE if g.recap.autoplay else SEA,29)
	_nav(g)
	var tokens:Array=g.recap.items()
	for i in tokens.size():
		var line:=Tales.word(tokens[i])
		var p:Vector2=g.recap.at(i)+Vector2(0,174)
		g.plate(_box(p,288,79),PAPER,31,5,WHITE,4)
		g.label(line.text,p-Vector2(0,14),29,CHOCOLATE,260)
		g.label(line.zh,p+Vector2(0,16),23,LIGHT_INK,263)
	g.plate(Rect2(149,590,982,110),PAPER,47,6,WHITE,4)
	for i in Recap.LENGTH:
		var card:Dictionary=g.recap.cards[i]
		var p:=Recap.marker(i)
		var selected:bool=i==g.recap.index
		var tint:=ROSE if card.actor=="bunny" else SKY
		if selected:_ring(g,p,48,HONEY)
		_medal(g,p,43 if selected else 38,tint.lightened(0.68))
		Props.draw(g,card.actor,p-Vector2(0,3),79 if selected else 65,g.clock if g.motion else 0.0)
		_medal(g,p+Vector2(32,24),17.8,tint)
		g.label(str(i+1),p+Vector2(32,24),19,WHITE)

func _shelf(g) -> void:
	var ct:Dictionary=Orbit.CONTROLS
	var i:int=g.cabinet
	var at_home:bool=i==g.trail.island
	var count:int=g.journal.count()
	g.pill(ct.close,"返回",SKY,30)
	g.pill(ct.local,"我的岛",SEA,30)
	g.plate(ct.voice,PAPER,33,5,PURPLE,4)
	g.label("第 "+str(i+1)+" 岛",Vector2(321,151),28,PURPLE,134)
	g.label(Tales.TRIPS[i][1],Vector2(626,151),35,g.ink,440)
	g.star(Vector2(883,151),20,HONEY)
	g.label(str(count)+" / 54",Vector2(967,151),30,LIGHT_INK,132)
	_nav(g)
	for j in 3:
		var p:Vector2=Orbit.PODS[j]
		var chosen:bool=g.gesture.looking_at(g)==j
		var unlocked:bool=g.journal.has(i,j)
		var title:=Tales.word(Tales.prize(i,j))
		if chosen:
			_ring(g,p,111,HONEY)
			g.star(p+Vector2(86,-75),18,HONEY)
		var label_pos:=p+Vector2(0,132)
		var r:=_box(label_pos,247,73)
		g.plate(r,PAPER,26,4,HONEY if chosen else WHITE,4)
		if unlocked:
			g.label(title.text,label_pos-Vector2(0,13),27,g.ink,222)
			g.label(title.zh,label_pos+Vector2(0,14),21,LIGHT_INK,222)
		else:
			g.label("线索 "+str(j+1),label_pos-Vector2(0,13),27,CHOCOLATE,224)
			var rank:int=g.journal.route_record(i).ranks[j]
			g.label("听一听" if rank==0 else "找到 "+str(rank)+" / 5",label_pos+Vector2(0,14),21,LIGHT_INK,222)
	if at_home:
		var rank:int=g.journal.route_record(i).ranks[g.tray]
		var cue:="继续寻宝" if rank in [1,2,3,4] else "重玩这条线索" if rank>=5 else "找这条线索"
		g.pill(ct.resume,cue,ROSE,36)
	else:
		g.plate(ct.resume,PAPER,45,2,WHITE,3)
		g.label("从地图进入这座岛寻宝",ct.resume.get_center(),30,CHOCOLATE,426)
