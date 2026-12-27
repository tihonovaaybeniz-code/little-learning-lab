extends "res://english/activity.gd"
## 自选野餐桌。孩子可以整段听、单点任一位角色或自己把盘子递过去，没有正确答案。
const CUSTOMER:=Vector2(313,348)
const HOST:=Vector2(967,348)
const TABLE:=Vector2(640,413)
const CHANGE:=Vector2(1146,157)
const PREV:=Vector2(101,586)
const NEXT:=Vector2(1179,586)
const FOOD:=["apple","banana","pear","orange","strawberry","grapes","milk","water","juice","bread","egg","cake"]
var dishes:Array=[]
var dots:Array=[]
var buyer_left:=true
var selection:=""
var exchange:Array=[]
var response:=0
var start_at:=Vector2.ZERO
var seconds:=0.0
var delivery:=0.0
var independent:=false
var seller_line:=""
var title:="点一个喜欢的，好吗"

func turn(tab:int) -> void:
	cancel()
	dishes=FOOD.slice(tab*6,tab*6+6)
	dots.clear()
	for i in dishes.size():dots.append(place(i,6,566,156.0))
	clear()

func clear() -> void:
	selection=""
	exchange.clear()
	response=0
	independent=false
	seller_line=""
	title="点一个喜欢的，好吗"
	seconds=0
	delivery=0

func cue() -> Array:
	if exchange.is_empty():
		return [seller_line] if not seller_line.is_empty() else [Lex.GUIDE.join]
	seconds=0
	delivery=0
	response=0
	independent=false
	seller_line=""
	last_caption()
	return exchange.duplicate()

func _customer() -> Vector2:
	return CUSTOMER if buyer_left else HOST

func _seller() -> Vector2:
	return HOST if buyer_left else CUSTOMER

func _order(slot:int,from:Vector2) -> void:
	selection=dishes[slot]
	seller_line=""
	exchange=[g.sentence(selection),"Here you are.","Thank you!"]
	start_at=from
	g.notebook.remember(selection,false,true)
	g.hub.fx("pop")
	g.hub.spark(from,g.GOLD)
	g.play(cue())

func _line(n:int) -> void:
	if exchange.is_empty():
		seller_line=""
		title="点一个喜欢的，好吗"
		g.play([Lex.GUIDE.join])
		return
	response=n
	independent=true
	seller_line=""
	seconds=0
	delivery=1.0 if response==2 else 0.0
	last_caption()
	g.play([exchange[n]])

func _seller_prompt() -> void:
	if exchange.is_empty():
		seller_line="What would you like?"
		title=seller_line
		g.play([seller_line])
		return
	if response==2:
		independent=true
		seconds=0
		delivery=1.0
		seller_line="You're welcome!"
		title=seller_line
		g.play([seller_line])
		return
	_line(1)

func last_caption() -> void:
	if not seller_line.is_empty():title=seller_line
	elif not exchange.is_empty():title=exchange[response]

func _turn_role() -> void:
	buyer_left=not buyer_left
	g.hub.fx("book")
	start_at=TABLE
	if not exchange.is_empty():g.play(cue())
	elif not seller_line.is_empty():
		seller_line=""
		title="点一个喜欢的，好吗"

func touch(kind:String,p:Vector2) -> void:
	if kind=="down":
		var item:=near(dots,p,79)
		if item>=0:start(item,p)
		elif p.distance_to(TABLE)<116 and not exchange.is_empty():start(8,p)
		else:start(7,p)
		return
	if held<0:return
	if kind=="move":
		move(p)
		return
	if kind!="up":return
	var slot:=held
	var offset:=p-origin
	cancel()
	if slot<6:
		if p.distance_to(dots[slot])<=95 or p.distance_to(TABLE)<224 or p.distance_to(_customer())<156:
			_order(slot,p if offset.length()>=55 else dots[slot])
		else:g.hub.fx("soft")
		return
	if slot==8:
		if p.distance_to(_customer())<166:_line(2)
		elif p.distance_to(_seller())<163:_line(1)
		elif p.distance_to(TABLE)<151:g.play(cue())
		return
	if p.distance_to(g.radio.BACK)<68:
		g.radio.previous()
	elif p.distance_to(CHANGE)<84:_turn_role()
	elif p.distance_to(PREV)<70 or p.distance_to(NEXT)<70 or p.distance_to(g.radio.LEFT)<68 or p.distance_to(g.radio.RIGHT)<68 or (absf(offset.x)>110 and absf(offset.y)<77):
		g.hub.fx("book")
		g.radio.flip_food()
	elif p.distance_to(_customer())<160:_line(0 if response!=1 else 2)
	elif p.distance_to(_seller())<155:_seller_prompt()
	elif p.distance_to(g.radio.TITLE)<262:g.play(cue())

func tick(dt:float) -> void:
	if selection.is_empty():return
	seconds+=dt
	if not independent:
		var key:String=g.hub.current_voice() if g.hub.has_method("current_voice") else ""
		var at:=exchange.find(key)
		if at>=0:
			response=at
		else:
			# 语音关闭时也能用气泡和移动方向看懂交接礼貌语。
			response=0 if seconds<1.25 else 1 if seconds<2.5 else 2
		last_caption()
	elif not seller_line.is_empty() and g.hub.has_method("current_voice") and g.hub.current_voice()==exchange[response]:
		# 若电台重启语音恢复了 exchange 既有句，同步清空独立礼貌尾句以保持气泡与播报一致。
		seller_line=""
		last_caption()
	if response>=1:delivery=minf(1.0,delivery+dt*1.25)

func _plate_center() -> Vector2:
	var to:=_customer()+Vector2(119 if buyer_left else -119,62)
	return TABLE.lerp(to,smoothstep(0.0,1.0,delivery))-Vector2.DOWN*41*sin(PI*delivery)

func paint() -> void:
	g.pill(g.rect(g.radio.BACK,Vector2(147,77)),"换节目",g.JADE,30)
	g.pill(g.rect(CHANGE,Vector2(171,75)),"交换角色",g.GRAPE,28)
	var voice_at:Vector2=_seller() if (response==1 or not seller_line.is_empty()) else _customer()
	var active_voice:bool=not selection.is_empty() or not seller_line.is_empty()
	g.bubble(title,g.radio.TITLE,610,80,g.CORAL if voice_at==CUSTOMER else g.OCEAN,37)
	for p in [CUSTOMER,HOST]:
		var speaking:bool=p==voice_at and active_voice and g.hub.speaking()
		g.shadow(p+Vector2(0,119),224)
		g.performer("bunny" if p==CUSTOMER else "bear",p,266,speaking)
		if p==voice_at and active_voice:
			g.star(p+Vector2(84 if p==CUSTOMER else -84,-86),24,g.GOLD)
	g.plate(Rect2(379,410,522,59),Color("d79559"),25,9,Color("ffd79b"),4)
	g.plate(Rect2(365,387,550,42),Color("ffcc82"),20,5,Color.WHITE,4)
	var tray:=_plate_center()
	if held==8:tray=finger.clamp(Vector2(354,272),Vector2(925,409))
	g.thing("tray",tray,237)
	if not selection.is_empty():
		var f:=smoothstep(0.0,0.46,seconds) if g.motion else 1.0
		var pos:=start_at.lerp(tray-Vector2.DOWN*64,f)-Vector2.DOWN*99*sin(f*PI)
		g.thing(selection,pos,123)
		if response==2:g.thing("thanks",_customer()+Vector2(0,-116),68)
	else:
		g.halo(Vector2(640,329),61)
		g.star(Vector2(640,329),25,g.GOLD)
	g.plate(Rect2(165,579,950,69),Color("e8a561"),32,8,Color.WHITE,5)
	for i in dishes.size():
		var pos:Vector2=dots[i]
		g.oval(pos+Vector2(0,37),Vector2(65,22),Color("ffedc4"))
		if held!=i:g.thing(dishes[i],pos,115)
		if selection==dishes[i]:g.star(pos+Vector2(44,-43),16,g.GOLD)
	if held>=0 and held<6:g.thing(dishes[held],finger-Vector2.DOWN*21,148)
	g.radio._arrow(PREV,-1)
	g.radio._arrow(NEXT,1)
	for i in 2:
		g.draw_circle(place(i,2,677,36),10,g.GOLD if i==g.radio.tab else Color.WHITE,true,-1,true)
