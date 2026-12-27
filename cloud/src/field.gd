extends Control
## 独立于棋盘的场景探索。玩家能点地面走近物件，也能直接点物件自动靠近。
const UI=preload("res://src/ui.gd")
const Doll=preload("res://src/cast.gd")
const EXTRA=["cup","sun","flower","leaf","ticket","basket","star","bow","book","drop","umbrella","hat"]
signal accepted
signal action(ok:bool)
signal partial(snapshot:Dictionary)

var book
var quest:Dictionary
var girl
var pal
var game:=""
var token:=""
var stuff:Array=[]
var ticks:Array=[]
var clock:=0.
var target_index:=-1
var quiet:=false
var moved:=false
var waiting:=false
var route:Tween
var caught:=false
var start_pos:=Vector2.ZERO
var gift_node:Control
var zones:Array[Vector2]=[]
var drawn:Control
var frozen:=false
var last:=0.

func actor(id:String,rect:Rect2,clothes:Array) -> Control:
	var a=Doll.new()
	UI.place(a,rect)
	add_child(a)
	a.setup(id,clothes,quiet,1.20)
	return a

signal revealed

func instruction() -> String:
	if game in ["seek","sequence"]:return quest.search
	if game=="bloom":return quest.end.bloom
	if game=="reveal":return quest.end.finish
	return quest.end.hint

func prompt_icon() -> String:
	if game=="sequence":return quest.order[mini(order_step,quest.order.size()-1)]
	return token

var order_step:=0
var helpers:Array=[]
var target_plate:Control
var target_point:=Vector2(1244,390)
var order_clues:Array=[]
var order_slots:Array=[]
var wrong_count:=0
var guidance_used:=false

func setup(s) -> void:
	book=s
	quiet=book.settings.calm
	quest=book.current()
	game=("sequence" if quest.has("order") else "seek") if book.live.phase=="seek" else quest.end.type
	if game=="pop" and book.live.work.get("revealed",false):game="reveal"
	token=quest.item if game in ["seek","sequence"] else (quest.end.reveal if game=="reveal" else quest.end["keys"][0])
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if game=="open":
		if quest.end.has("bloom") and not book.live.work.get("blossom",false):
			game="bloom"
			token="bud"
		_party()
		return
	girl=actor("courier",Rect2(96,143,337,478),book.live.clothes)
	girl.look=.28
	if game=="mark":
		_register()
		return
	pal=actor(quest.friend,Rect2(1123,310,259,276),book.live.clothes)
	pal.look=-.29
	pal.hello()
	match game:
		"seek": _prepare_search()
		"sequence": _prepare_order()
		"give": _messenger()
		"reveal":
			_item(token,Vector2(720,376),292,UI.PAPER)
			UI.icon(self,"hand",Vector2(826,497),98)
		_: _scatter()

func _prepare_search() -> void:
	var rng=RandomNumberGenerator.new()
	rng.seed=int(book.live.seed)*73
	var choices=quest.get("options",EXTRA).duplicate()
	choices.erase(token)
	var n=3+book.settings.level
	target_index=rng.randi_range(0,n-1)
	for i in n:
		var tag=token if i==target_index else choices.pop_at(rng.randi_range(0,choices.size()-1))
		var pos:Vector2=Vector2(526.+(i%2)*383.,262.+(i/2)*231.) if n==4 else [Vector2(528,423),Vector2(730,231),Vector2(938,423)][i]
		if n==4:pos.x+=18 if i>1 else 0
		_item(tag,pos,148. if n==3 else 143.,UI.PAPER)
	var t=UI.panel(self,Rect2(1158,180,196,98),Color("fff9ee"),43,Color("fffdf7"),5,7)
	UI.icon(t,token,Vector2(99,47),82)
	UI.icon(t,"spark",Vector2(27,31),49)
	# 加一小段气泡尾巴，让孩子区分伙伴的愿望和可以点击的物件。
	UI.panel(self,Rect2(1241,279,32,26),UI.PAPER,15,Color.WHITE,3,3)
	UI.panel(self,Rect2(1266,307,17,16),UI.PAPER,8,Color.WHITE,2,1)

func _prepare_order() -> void:
	order_step=clampi(int(book.live.work.get("sequence",0)),0,quest.order.size()-1)
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(book.live.seed)
	order_slots=[0,1] if rng.randi_range(0,1) else [1,0]
	if book.settings.level:order_slots.insert(rng.randi_range(0,2),-1)
	var n:=order_slots.size()
	for i in n:
		var id:int=order_slots[i]
		var tag="soap" if id<0 else quest.order[id]
		var p=Vector2(749+(i-(n-1)*.5)*224,454)
		var t=_item(tag,p,180.,UI.PAPER)
		if id>=0 and id<order_step:
			t.modulate.a=.44
			UI.icon(t,"check",Vector2(151,33),68)
	UI.icon(self,"arrow",Vector2(748,217),64)
	for i in quest.order.size():
		var pos=Vector2(624+248*i,216)
		var p=UI.panel(self,Rect2(pos-Vector2(85,77),Vector2(170,154)),UI.PAPER,33,UI.GOLD,6,9)
		var c=UI.icon(p,quest.order[i],Vector2(85,77),120)
		c.modulate.a=1. if i<order_step or not book.settings.level else .29
		if i<order_step:UI.icon(p,"check",Vector2(139,34),61)
		order_clues.append(p)

func _order_tap(id:int) -> void:
	if order_slots[id]!=order_step:
		_wrong(id)
		return
	stuff[id].modulate.a=.42
	UI.icon(stuff[id],"check",Vector2(151,33),68)
	UI.icon(order_clues[order_step],"check",Vector2(139,34),61)
	UI.gleam(self,zones[id],6,88.)
	order_step+=1
	if order_step>=quest.order.size():
		_complete()
	else:
		partial.emit({"sequence":order_step})
		wrong_count=0
		action.emit(true)

func _register() -> void:
	# 在名册上盖三个独立邮戳。暂离只显示空椅子的标记，不删除原来的邮票。
	var marked:Array=book.live.work.get("ticks",[])
	for i in quest.end.members.size():
		var x=554+i*293
		var t=UI.panel(self,Rect2(x-129,170,258,388),Color("fffaf1"),52,Color("ffdc93"),6,13)
		var a=actor(quest.end.members[i],Rect2(x-117,191,234,227),book.live.clothes)
		a.look=-.12
		helpers.append(a)
		var stamp=_item("chair" if quest.end.get("away",false) else "stamp",Vector2(x,475),124.,UI.PAPER)
		ticks.append(0)
		if marked.size()==3 and marked[i]==1:
			ticks[i]=1
			_settled(stamp)
		else:a.hello()
	pal=helpers[0]

func _item(tag:String,point:Vector2,extent:float,fill:Color) -> Control:
	var r:=Rect2(point-Vector2.ONE*extent*.5,Vector2.ONE*extent)
	var t=UI.panel(self,r,fill,roundi(extent*.5),Color("fff9dc"),5,11)
	t.pivot_offset=r.size*.5
	UI.panel(t,Rect2(9,9,extent-18,extent-18),Color(1,1,1,.10),roundi(extent*.5),Color("f3cb95"),2,0)
	UI.icon(t,tag,r.size*.5,extent*.68)
	if not quiet:UI.pulse(t,.041,1.06+.12*stuff.size())
	stuff.append(t)
	zones.append(point)
	return t

func _scatter() -> void:
	var n=(5+3*int(book.settings.level)) if game=="pop" else (3+2*int(book.settings.level))
	var saved:Array=book.live.work.get("ticks",[])
	for i in n:
		var spot:Vector2
		var extent:=130.
		if game=="pop":
			var cols=4 if n>5 else 3
			spot=Vector2(721+(i%cols-(cols-1)*.5)*172+(33 if i>=cols else 0),266+int(i/cols)*190+32*sin(i*5.))
			extent=125.
		else:
			spot=Vector2(727+(i-(n-1)*.5)*(142 if n>3 else 201),347-72*cos((i-(n-1)*.5)*1.25))
		var t=_item(token,spot,extent,Color("d8f5fae0") if game=="pop" else (Color("ffda85") if game=="dim" else UI.PAPER))
		ticks.append(0)
		if saved.size()==n and saved[i]==1:
			ticks[i]=1
			_settled(t)
	if game!="pop":
		for i in n:UI.icon(self,"spark",zones[i]+Vector2(0,-89),32)

func _messenger() -> void:
	var prop:String=quest.end.get("target","")
	if prop:
		# 移交给道具时，伙伴退到上方看着物品。送给伙伴时保留整块角色热区。
		pal.position=Vector2(1109,108)
		pal.scale=Vector2(.81,.81)
		if quest.end.get("hidden",false):pal.visible=false
		target_point=Vector2(1210,460)
		target_plate=UI.panel(self,Rect2(1068,349,284,223),UI.PAPER,63,UI.GOLD,6,12)
		UI.icon(target_plate,prop,Vector2(142,111),218)
		if quest.end.get("hidden",false):UI.icon(self,"paw",Vector2(1203,251),103)
	else:
		var hint=UI.icon(self,"heart",Vector2(1245,247),92)
		if not quiet:UI.pulse(hint)
	var package=token
	if quest.id==9:package="outfit"+str(book.live.clothes[0])
	gift_node=_item(package,Vector2(604,376),181.,UI.PAPER)
	start_pos=gift_node.position
	for i in 3:UI.icon(self,"arrow",Vector2(805+78*i,391+(target_point.y-390)*(.25+i*.24)),55,Color(1,1,1,.85))

func _delivered() -> void:
	var arrival:String=quest.end.get("arrival","")
	if is_instance_valid(target_plate) and arrival:
		var picture=target_plate.get_child(0)
		if arrival=="display":
			picture.texture=UI.texture("outfit"+str(book.live.clothes[0]))
		elif arrival=="flower":
			UI.icon(target_plate,"flower",Vector2(151,127),93)
		else:picture.texture=UI.texture(arrival)
		pal.visible=true
		pal.hello()
		UI.gleam(self,target_point,10,120.)
		if arrival=="delivery":
			var flight=create_tween()
			flight.tween_property(target_plate,"position:y",299.,.41).set_trans(Tween.TRANS_SINE)
		elif arrival=="bloom":
			target_plate.pivot_offset=target_plate.size/2.
			var grow=create_tween()
			grow.tween_property(target_plate,"scale",Vector2.ONE*1.14,.28)
			grow.tween_property(target_plate,"scale",Vector2.ONE,.23)
	elif quest.end.get("crown",false):
		UI.icon(self,"crown",Vector2(1255,353),122)
		UI.gleam(self,Vector2(1255,311),8,95)
	else:
		_complete()
		return
	var reveal_delay=create_tween()
	reveal_delay.tween_interval(.71)
	reveal_delay.tween_callback(_complete)

func _finish_scatter() -> void:
	if quest.end.has("reveal"):
		# 轻扫结束后仍由孩子确认露出的实物。关闭再开不会重做已清除的泡泡。
		waiting=true
		partial.emit({"revealed":true})
		revealed.emit()
	elif quest.end.has("arrival"):
		waiting=true
		for item in stuff:item.visible=false
		var t=UI.icon(self,quest.end.arrival,Vector2(739,384),321.)
		t.modulate.a=.0
		var pop=create_tween().set_parallel()
		pop.tween_property(t,"modulate:a",1.,.25)
		if quest.id==5:
			pop.tween_property(t,"position",t.position+Vector2(128,-94),.82).set_trans(Tween.TRANS_SINE)
		else:
			pop.tween_property(t,"scale",Vector2.ONE,.51).from(Vector2(.67,.67)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if quest.id==2 or quest.id==24:
			girl.hello()
			UI.gleam(self,Vector2(265,393),13,174.)
		pop.chain().tween_interval(.44)
		pop.chain().tween_callback(_complete)
	else:_complete()

func _party() -> void:
	var look=book.live.clothes.duplicate()
	look[0]=5
	girl=actor("courier",Rect2(20,123,342,493),look)
	girl.look=.24
	girl.hello()
	var companions=["lunna","sunda","bird","frog","robot","deer"]
	for i in companions.size():
		var x=390+(i%3)*146 if i<3 else 951+(i-3)*154
		var person=actor(companions[i],Rect2(x-77,153+30*sin(i),154,165),look)
		person.look=(-.22 if i>=3 else .22)
		person.hello()
	if game=="bloom":
		var seed_button=UI.key(self,Rect2(582,314,295,288),"BloomTogether",_flower_opens)
		UI.panel(seed_button,Rect2(0,0,295,288),UI.PAPER,142,Color("ffd575"),8,12)
		gift_node=UI.icon(seed_button,"bud",Vector2(146,139),239)
		UI.icon(seed_button,"hand",Vector2(242,238),98)
		return
	var item=UI.key(self,Rect2(504,302,435,315),"OpenInvitation",_open_letter)
	UI.panel(item,Rect2(0,0,435,315),Color("fff8e4"),62,Color("f9c774"),7,15)
	UI.icon(item,"book",Vector2(219,144),271)
	UI.icon(item,"sun",Vector2(298,151),86)
	UI.icon(item,"hand",Vector2(321,262),84)
	if not quiet:UI.pulse(item,.038,.95)
	gift_node=item

func _flower_opens() -> void:
	if frozen:return
	frozen=true
	# 回应第十一封信的约定。开花与翻页分别保存，第二次进场从翻页继续。
	partial.emit({"blossom":true})
	gift_node.texture=UI.texture("bloom")
	UI.gleam(self,Vector2(730,456),8 if quiet else 15,203.)
	var t=create_tween()
	t.tween_property(gift_node,"scale",Vector2.ONE*1.07,.38).from(Vector2.ONE*.42)
	t.tween_property(gift_node,"scale",Vector2.ONE,.25)
	t.tween_interval(.31)
	t.tween_callback(func():revealed.emit())

func _open_letter() -> void:
	if frozen:return
	frozen=true
	UI.gleam(self,Vector2(768,376),17,283)
	var t=create_tween()
	gift_node.pivot_offset=gift_node.size*.5
	t.tween_property(gift_node,"scale",Vector2(.22,1.),.21)
	t.tween_property(gift_node,"scale",Vector2.ONE,.27)
	# 第一次打开朋友本时由玩家亲手把第二封信交到月芽手中。
	var letter=UI.icon(self,"sharecard",Vector2(793,449),142)
	letter.modulate.a=0.
	letter.z_index=4
	t.tween_property(letter,"modulate:a",1.,.14)
	t.tween_property(letter,"position",Vector2(323,200),.66).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():UI.gleam(self,Vector2(390,228),11,103.))
	t.tween_property(letter,"modulate:a",0.,.24)
	t.tween_callback(func():accepted.emit())

func _walk(point:Vector2,arrive:Callable=Callable()) -> void:
	if not girl:return
	if is_instance_valid(route):route.kill()
	var landing:=Vector2(clampf(point.x-girl.size.x*.5,24.,1070.),clampf(point.y-girl.size.y,119.,169.))
	var d=girl.position.distance_to(landing)
	girl.look=.48 if landing.x>girl.position.x else -.48
	girl.walking=true
	route=create_tween()
	route.tween_property(girl,"position",landing,clampf(d/1110.,.21,.72)).set_trans(Tween.TRANS_SINE)
	route.tween_callback(func():
		girl.walking=false
		girl.look=.1
		if arrive.is_valid():arrive.call()
	)

func _complete() -> void:
	if frozen:return
	frozen=true
	pal.hello()
	girl.hello()
	UI.gleam(self,Vector2(1184,369),10,128)
	accepted.emit()

func _send() -> void:
	waiting=true
	var t=create_tween().set_parallel()
	t.tween_property(gift_node,"position",target_point-gift_node.size*.5,.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(gift_node,"modulate:a",0.,.21).set_delay(.28)
	t.chain().tween_callback(_delivered)

func _settled(node: Control) -> void:
	if game=="pop":node.visible=false
	elif game=="mark":
		node.add_theme_stylebox_override("panel",UI.style(Color("c9f1dd"),63,UI.MINT,5,5,7))
		UI.icon(node,"check",Vector2(99,32),56)
	elif game=="light":
		node.add_theme_stylebox_override("panel",UI.style(Color("ffdc75"),70,Color("fffced"),6,5,16))
		UI.icon(node,"spark",Vector2(103,27),48)
	elif game=="dim":
		node.modulate=Color(.64,.64,.91,.6)
		UI.icon(node,"check",Vector2(103,27),40)

func _touch(i:int) -> void:
	if i<0 or i>=ticks.size() or ticks[i]==1 or frozen or waiting:return
	ticks[i]=1
	if game=="mark":helpers[i].hello()
	_settled(stuff[i])
	UI.gleam(self,zones[i],4,51.)
	if not 0 in ticks:
		_finish_scatter()
	else:
		action.emit(true)
		partial.emit({"ticks":ticks.duplicate()})

func _detect(point:Vector2) -> int:
	for i in zones.size():
		if point.distance_to(zones[i])<stuff[i].size.x*.57:return i
	return -1

func _give_highlight() -> void:
	caught=false
	gift_node.position=start_pos
	gift_node.add_theme_stylebox_override("panel",UI.style(Color("ffedb5"),88,UI.PINK,5,3,8))
	ready_to_give=true
	pal.hello()

var ready_to_give:=false

func _gui_input(event:InputEvent) -> void:
	if frozen or waiting or game in ["open","bloom"]:return
	if event is InputEventMouseMotion:
		if caught and game=="give":
			if event.position.distance_to(anchor_point)>9.:moved=true
			if moved:gift_node.position=event.position-gift_node.size*.5
			accept_event()
		if game=="pop" and event.button_mask&MOUSE_BUTTON_MASK_LEFT:_touch(_detect(event.position))
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:return
	var pos:Vector2=event.position
	last=0.
	accept_event()
	if game=="give":
		var destination=Rect2(1040,277 if is_instance_valid(target_plate) else 170,394,369 if is_instance_valid(target_plate) else 476).has_point(pos)
		if event.pressed:
			anchor_point=pos
			caught=_detect(pos)==0
			moved=false
			if destination and ready_to_give:_send()
		elif caught:
			caught=false
			if destination:_send()
			else:_give_highlight()
		return
	if not event.pressed:return
	var i:=_detect(pos)
	if i==-1 and game=="mark":
		for slot in helpers.size():
			if Rect2(zones[slot].x-129.,170.,258.,388.).has_point(pos):
				_touch(slot)
				return
	if i==-1:
		if pos.y>=392. and pos.y<=640.:_walk(pos)
		elif Rect2(pal.position,pal.size).has_point(pos):pal.hello()
		return
	if game=="reveal":
		_complete()
	elif game=="sequence":
		_order_tap(i)
	elif game=="seek":
		if i==target_index:
			waiting=true
			var offset:=Vector2(-104,0) if zones[i].x>600 else Vector2(111,0)
			_walk(Vector2(zones[i].x+offset.x,612.),func():
				stuff[i].visible=false
				UI.gleam(self,zones[i],8,126.)
				_complete())
		else:
			_wrong(i)
	else:_touch(i)

var anchor_point:=Vector2.ZERO
func _wrong(i:int) -> void:
	wrong_count+=1
	if not quiet:UI.nudge(stuff[i])
	action.emit(false)
	if wrong_count>1:help(2)

func help(depth:=1) -> void:
	if waiting or frozen:return
	last=0.
	if game=="seek":
		if depth>=2:UI.guide(self,zones[target_index],stuff[target_index].size.x*.63)
		else:
			UI.gleam(self,Vector2(1257,227),6,69.)
			for i in stuff.size():UI.gleam(self,zones[i],3,38.)
	elif game=="sequence":
		var idx=order_slots.find(order_step)
		if idx>=0:UI.guide(self,zones[idx],110.)
	elif game=="give":
		_give_highlight()
		UI.guide(self,target_point,122.)
	elif game in ["open","bloom"]:UI.guide(self,Vector2(769,438),161.)
	elif game=="reveal":UI.guide(self,zones[0],158.)
	else:
		for i in ticks.size():
			if not ticks[i]:
				UI.guide(self,zones[i],stuff[i].size.x*.60)
				break

func _process(dt:float) -> void:
	if frozen or waiting or caught or guidance_used:return
	last+=dt
	if last>13.:
		guidance_used=true
		help(1)
