extends RefCounted
## 拿商品与摆砝码可点可拖。交易的每一步都能调整，收据只在真实付款或找零完成后出具。
const Market=preload("res://math/market.gd")
const Lab=preload("res://math/lab.gd")
const Course=preload("res://math/content.gd")
const MILK:=Color("#fff7df")
const WHITE:=Color.WHITE
const INK:=Color("#643c31")
const SKY:=Color("#328ec6")
const TEAL:=Color("#169d88")
const CORAL:=Color("#eb6a60")
const GOLD:=Color("#ffbe48")
const SAND:=Color("#bb7745")
const CLEAR:=Color.TRANSPARENT
const VISITORS:=["rabbit","bear","cat","squirrel"]
signal blocked(action:String)
var g
var a
# 共用课堂砝码的标注接口，集市道具与数字使用同一块画布。
var canvas:
	get:return g
var book=Market.new()
var page:=0
var controls:Array=[]
var down:=""
var origin:=Vector2.ZERO
var pointer:=Vector2.ZERO
var dragging:=false
var flight:Dictionary={}
var pulse:=""
var timer:=0.0
var idle:=0.0
var pop_left:=0.0
var pop_key:=""
var reveal:=false

func setup(view,painter,location:String) -> void:
	g=view
	a=painter
	book.open(location)
	if book.storage.read_only:g.hub.note(book.Storage.NEWER)
	_layout()
	hint()

func _box(center:Vector2,size:Vector2,fill:Color,r:float=25,depth:float=5,border:Color=WHITE,width:float=3) -> void:
	g.plate(Rect2(center-size*.5,size),fill,r,depth,border,width)

func _button(key:String,center:Vector2,size:Vector2) -> void:
	controls.append({"key":key,"at":center,"hit":Rect2(center-size*.5,size)})

func _product_pos(i:int) -> Vector2:
	return Vector2(182+i%3*224,344+floori(i/3.0)*211)

func _basket_pos(i:int) -> Vector2:
	return Vector2(942+i%2*151,356+floori(i/2.0)*108)

func _stock_pos(i:int) -> Vector2:
	return Vector2(108+106*i,602)

func _bank_pos(i:int) -> Vector2:
	return Vector2(157+220*i,608)

func _cash_pos(i:int) -> Vector2:
	return Vector2(615+153*i,357)

func _tilt() -> float:
	return clampf((book.goods()-book.counterweight())*14.0,-31.0,31.0)

func _load_pos(i:int,cart:bool=false) -> Vector2:
	var count:int=book.basket.size() if cart else book.loads.size()
	var span:=2 if cart else 3
	var row:=floori(i/float(span))
	var n:=mini(span,count-row*span)
	var x:=334 if cart else 944
	var y:=452+_tilt()*(1 if cart else -1)
	return Vector2(x+(i%span-(n-1)*.5)*99,y-53-row*79)

func _layout() -> void:
	controls=[]
	if book.closed:
		if book.change()>1:_button("alternate",Vector2(462,604),Vector2(251,78))
		_button("next",Vector2(800 if book.change()>1 else 640,604),Vector2(269,78))
		return
	for i in 3:_button("page/"+str(i),Vector2(177+245*i,148),Vector2(224,78))
	_button("swap",Vector2(1016,148),Vector2(351,78))
	match page:
		0:
			for i in 6:
				var p:=_product_pos(i)
				if book.shopkeeper:
					_button("less/"+str(i),p+Vector2(-70,54),Vector2(76,78))
					_button("plus/"+str(i),p+Vector2(70,54),Vector2(76,78))
					_button("take/"+str(i),p-Vector2(0,38),Vector2(197,115))
				else:_button("take/"+str(i),p,Vector2(197,191))
			for i in book.basket.size():_button("return/"+str(i),_basket_pos(i),Vector2(131,100))
			_button("weigh",Vector2(931,622),Vector2(157,75))
			_button("pay",Vector2(1106,622),Vector2(159,75))
		1:
			for i in 9:_button("load/"+str(i),_stock_pos(i),Vector2(98,114))
			for i in book.loads.size():_button("unload/"+str(i),_load_pos(i),Vector2(92,78))
			# 重量牌随左盘升降，点到下沉后的牌子也要能听见重量。
			_button("reveal",Vector2(333,397+_tilt()),Vector2(398,232))
			_button("pay",Vector2(1112,605),Vector2(192,82))
		2:
			for i in 4:
				_button("coin/"+str(i),_bank_pos(i),Vector2(185,149))
				if book.coins.has(Market.COINS[i]):_button("undo/"+str(i),_cash_pos(i),Vector2(123,136))
			_button("finish",Vector2(1094,601),Vector2(225,90))

func _hit(p:Vector2) -> String:
	for key in controls:
		if key.hit.has_point(p):return key.key
	return ""

func _at(key:String) -> Vector2:
	for button in controls:
		if button.key==key:return button.at
	return Vector2(640,394)

func _cue() -> String:
	if book.closed:return "shop_paid"
	if page==1:return "shop_weigh"
	if page==2:return "shop_change" if book.shopkeeper else "shop_pay"
	return "shop_sell" if book.shopkeeper else "shop_buy"

func _say(id:String) -> void:
	var cue:Array=Course.CUES[id]
	g.hub.prompt(cue[0])
	g.hub.say(cue[1])

func _light(key:String) -> void:
	pulse=key
	timer=2.7
	idle=0.0

func _next_hint() -> String:
	if book.closed:return "next"
	match page:
		0:return _next_product()
		1:return book.weigh_hint()
		2:return _next_coin()
	return "next"

# 店长先参考客人的心愿。顾客可自由选货，凑够一篮或满足心愿后可以去称重。
func _next_product() -> String:
	if book.basket.size()<Market.MAX_ITEMS:
		for id in book.wishes():
			if not book.basket.has(id):return "take/"+str(id)
	return "weigh"

# 先撤回过量的最后一枚，再按差额示范一种凑法。孩子仍可选择任意面额。
func _next_coin() -> String:
	if book.settled():return "finish"
	var need:=book.amount_needed()-book.cash()
	if need<0:return "undo/"+str(Market.COINS.find(book.coins.back()))
	for i in range(Market.COINS.size()-1,-1,-1):
		if Market.COINS[i]<=need:return "coin/"+str(i)
	return "coin/0"

func hint() -> void:
	var cue:=_cue()
	var next:="next"
	if not book.closed:
		match page:
			0:
				next=_next_product()
				if next=="weigh":cue="shop_weigh_now"
			1:
				next=book.weigh_hint()
				if next=="page/0":cue="shop_items"
				elif next.begins_with("unload/"):cue="exchange"
				elif next=="pay":cue="balanced"
			2:
				next=_next_coin()
				if next=="finish":cue="shop_return" if book.shopkeeper else "shop_ready"
				elif next.begins_with("undo/"):cue="shop_over"
	if cue in ["shop_pay","shop_change"]:
		var explanation:=[Course.price_line(book.gross())]
		if book.shopkeeper:explanation.append(Course.customer_line(book.offered()))
		explanation.append(Course.CUES[cue][1])
		g.hub.prompt(Course.CUES[cue][0])
		g.hub.sequence(explanation)
	else:_say(cue)
	_light(next)

# 付款可超过二十元的商品总价。达到应付额后提示结账，不对超额余额索引数字语料。
func _pay_progress() -> void:
	if book.settled():
		_say("shop_return" if book.shopkeeper else "shop_ready")
		_light("finish")
	elif book.cash()>book.amount_needed():
		_say("shop_over")
		_light(_next_coin())
	else:
		g.hub.prompt(Course.CUES[_cue()][0])
		g.hub.say(Course.short_line(book.amount_needed()-book.cash()))

func cancel() -> void:
	down=""
	dragging=false
	idle=0.0
	flight.clear()

func tick(dt:float) -> void:
	timer=maxf(0,timer-dt)
	pop_left=maxf(0,pop_left-dt)
	if not flight.is_empty():
		flight.phase+=dt/.24
		if flight.phase>=1:flight.clear()
	if down=="" and not book.closed and timer<=0:
		idle+=dt
		if idle>=8.5:
			idle=0.0
			_light(_next_hint())
	else:idle=0.0

func _draggable(id:String) -> bool:
	return id.get_slice("/",0) in ["take","load","coin","return","unload","undo"]

func _drop_area(id:String,p:Vector2) -> bool:
	match id.get_slice("/",0):
		"take":return Rect2(801,208,428,472).has_point(p)
		"load":return Rect2(735,192,465,319).has_point(p)
		"coin":return Rect2(492,210,737,307).has_point(p)
		"return":return Rect2(57,215,720,470).has_point(p)
		"unload","undo":return p.y>=521
	return false

func touch(kind:String,p:Vector2) -> void:
	if kind=="cancel":
		cancel()
		return
	pointer=p
	if kind=="down":
		flight.clear()
		down=_hit(p)
		origin=p
		timer=0
		idle=0.0
		dragging=false
		return
	if down=="":return
	if _draggable(down) and p.distance_to(origin)>=24:dragging=true
	if kind!="up":return
	var key:=down
	down=""
	var accept:bool=_hit(p)==key or (dragging and _drop_area(key,p))
	dragging=false
	if accept:_apply(key)
	else:g.hub.fx("soft")

func _fly(id:String,to:Vector2) -> void:
	if g.hub.motion:flight={"id":id,"from":_at(id),"to":to,"phase":0.0}

func _save() -> void:
	if not book.save():g.hub.note(book.Storage.NEWER if book.storage.read_only else "空间不足，集市没存好")

func try_preserve(action:String="") -> bool:
	if book.storage.read_only:return true
	if action in ["finish","swap","next"]:return book.save(action)
	return book.saved or book.save()

func finish_return(action:String,discard:bool=false) -> void:
	if discard:book.discard()
	if action=="finish":
		# 收据只在本次结账已保存后展示。放弃时仍在原来的账本上。
		if discard or not book.finish():
			if book.basket.is_empty():page=0
			_layout()
			hint()
			return
		_layout()
		g.hub.cheer()
		g.hub.fx("win")
		g.hub.spark(Vector2(645,314),GOLD)
		g.hub.prompt(Course.CUES.shop_paid[0])
		var line:String=Course.CUES.shop_exact[1] if book.change()==0 else Course.change_line(book.change())
		g.hub.sequence([Course.price_line(book.gross()),line])
		return
	g.hub.fx("page")
	if action in ["swap","next"]:
		if action=="swap":book.swap()
		else:book.next()
		reveal=false
		page=0
		_layout()
		_say(_cue())
		return
	page=int(action.get_slice("/",1)) if action.begins_with("page/") else (2 if action=="pay" else 1)
	if page==2 and book.basket.is_empty():
		page=0
		_layout()
		_say("shop_items")
		_light("take/0")
		return
	_layout()
	hint()

func _apply(id:String) -> void:
	var action:=id.get_slice("/",0)
	var index:=int(id.get_slice("/",1)) if id.contains("/") else 0
	# 先判断容量和金额，避免拿不到货时仍听到落篮声。
	if action in ["page","pay","weigh","next","swap","finish"]:
		if action=="finish" and (book.closed or not book.settled()):
			g.hub.fx("soft")
			if book.cash()>book.amount_needed():_say("shop_over")
			else:_pay_progress()
			_light(_next_coin())
			return
		if try_preserve(id):finish_return(id)
		else:blocked.emit(id)
		return
	if action in ["return","unload","undo"]:g.hub.fx("tidy")
	elif action not in ["take","load","coin","finish","less","plus"]:g.hub.fx("tap")
	pop_key=id
	pop_left=.23
	match action:
		"take":
			if not book.take(index):
				g.hub.fx("soft")
				_say("shop_full")
				_light("weigh")
				return
			g.hub.fx("basket")
			_fly(id,_basket_pos(book.basket.size()-1))
			g.hub.say(Course.price_line(book.gross()))
		"return":
			var item:int=book.basket[index]
			book.put_back(index)
			if g.hub.motion:
				flight={"id":"take/"+str(item),"from":_at(id),"to":_product_pos(item),"phase":0.0}
			if book.gross()>0:g.hub.say(Course.price_line(book.gross()))
			else:_say("shop_items")
		"less","plus":
			if not book.price(index,-1 if action=="less" else 1):
				g.hub.fx("soft")
				g.hub.note("最低一元" if action=="less" else "最高五元")
				return
			g.hub.fx("tap")
			g.hub.say(Course.unit_line(book.prices[index]))
		"load","unload":
			if action=="load":
				if not book.add_load(index):
					g.hub.fx("soft")
					_say("shop_limit")
					return
				g.hub.fx("scale" if index<3 else "basket")
				_fly(id,_load_pos(book.loads.size()-1))
			else:
				var item:int=book.loads[index]
				book.unload(index)
				if g.hub.motion:
					flight={"id":"load/"+str(item),"from":_at(id),"to":_stock_pos(item),"phase":0.0}
			if book.counterweight()==book.goods() and book.goods()>0:
				_say("balanced")
				g.hub.cheer()
				g.hub.spark(Vector2(640,354),GOLD)
			elif book.goods()+book.counterweight()>0:
				_say("shop_light" if book.goods()>book.counterweight() else "shop_heavy")
			else:g.hub.prompt(Course.CUES.shop_weigh[0])
		"reveal":
			reveal=not reveal
			if reveal:g.hub.say(Course.NUM[book.goods()])
			return
		"coin":
			var value:int=Market.COINS[index]
			if not book.add_coin(value):
				g.hub.fx("soft")
				_say("shop_over" if book.shopkeeper and not book.settled() else "shop_max")
				return
			g.hub.fx("coin")
			_fly(id,_cash_pos(index))
			_pay_progress()
		"undo":
			book.give_back(Market.COINS[index])
			if g.hub.motion:
				flight={"id":"coin/"+str(index),"from":_at(id),"to":_bank_pos(index),"phase":0.0}
			_pay_progress()
		"alternate":
			book.alternate=not book.alternate
			_say("shop_alt")
			return
	_layout()
	_save()

func _product(index:int,p:Vector2,d:float,angle:float=0.0) -> void:
	var data:Array=Market.PRODUCTS[index]
	a.sprite(data[0],p,d,data[2],data[3],angle)

func _load(index:int,p:Vector2,d:float) -> void:
	if index<3:Lab._weight(self,p,[SKY,TEAL,CORAL][index],Market.WEIGHTS[index],d)
	else:_product(index-3,p,d)

func _cash(index:int,p:Vector2,d:float) -> void:
	var n:int=Market.COINS[index]
	if n==10:
		a.bead(p,d*.46,Color("#ba84c9"))
		a.circle(p,d*.36,Color("#fee6ff"))
		g.label("10",p-Vector2(0,2),roundi(d*.4),INK,d*.67)
	else:a.sprite("coin",p,d,0,n)

func _fly_icon(id:String,p:Vector2,s:float) -> void:
	var i:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"take":_product(i,p,s)
		"load":_load(i,p,s)
		"coin":_cash(i,p,s)
		"return":_product(book.basket[i],p,s)
		"unload":_load(book.loads[i],p,s)
		"undo":_cash(i,p,s)

func draw() -> void:
	if book.closed:_receipt()
	else:
		for i in 3:
			var p:=_at("page/"+str(i))
			g.pill(Rect2(p-Vector2(112,39),Vector2(224,78)),["逛货架","称一称","去结账"][i],TEAL if page==i else Color("#aa7657"),35)
		g.pill(Rect2(840,109,351,78),"我当顾客" if book.shopkeeper else "我当店长",CORAL if not book.shopkeeper else SKY,35)
		match page:
			0:_shelf()
			1:_balance()
			2:_checkout()
	if timer>0 and down=="":
		var p:=_at(pulse)
		var ring:float=47+sin(a.time*5)*4
		g.draw_arc(p,ring,0,TAU,36,WHITE,8,true)
		g.draw_arc(p,ring,0,TAU,36,GOLD,4,true)
	if not flight.is_empty():
		var u:float=flight.phase
		var p:Vector2=flight.from.lerp(flight.to,u)-Vector2(0,68*sin(PI*u))
		_fly_icon(flight.id,p,111)
	if dragging:_fly_icon(down,pointer-Vector2(0,39),115)

func _shelf() -> void:
	_box(Vector2(409,445),Vector2(730,475),Color("#cf8550"),45,9,MILK,4)
	for i in 14:
		_box(Vector2(77+i*51,231),Vector2(52,49),CORAL if i%2==0 else MILK,16,5,CLEAR,0)
	for i in 6:
		var p:=_product_pos(i)
		_box(p,Vector2(208,191),MILK,25,6)
		var size:=119.0
		if pop_key=="take/"+str(i) and pop_left>0 and a.motion:size+=sin(pop_left/.23*PI)*9
		_product(i,p-Vector2(0,34 if book.shopkeeper else 30),size,sin(a.time+i)*.029)
		if book.shopkeeper:
			var price:int=book.prices[i]
			for side in [-1,1]:
				var q:=p+Vector2(side*70,54)
				var blocked_end:bool=(side==-1 and price<=1) or (side==1 and price>=5)
				var fill:Color=Color("#bfaa8f") if blocked_end else (TEAL if side==1 else CORAL)
				var mark:Color=Color("#f5ead8") if blocked_end else WHITE
				a.bead(q,31,fill,false)
				a.line(q-Vector2(11,0),q+Vector2(11,0),mark,6)
				if side==1:a.line(q-Vector2(0,11),q+Vector2(0,11),mark,6)
			g.label(str(price)+"元",p+Vector2(0,53),29,INK,69)
		else:
			_box(p+Vector2(0,51),Vector2(140,57),Color("#ffdc8b"),18,3)
			g.label(str(book.prices[i])+" 元",p+Vector2(0,49),35,INK,116)
	_box(Vector2(1016,446),Vector2(396,477),MILK,36,9)
	a.sprite(VISITORS[book.visitor()],Vector2(882,260),89)
	if book.shopkeeper:
		_box(Vector2(1058,259),Vector2(239,79),WHITE,34,2,Color("#efcea2"),2)
		for i in 2:_product(book.wishes()[i],Vector2(1010+i*98,258),81)
	else:g.label("我的篮子",Vector2(1050,259),34,INK,239)
	_box(Vector2(1016,411),Vector2(336,215),Color("#ffe1aa"),31,0,Color("#db9c5d"),4)
	for i in 4:
		var pos:=_basket_pos(i)
		a.oval(pos,61,45,Color("#f7c485"))
		a.oval(pos+Vector2(0,4),55,38,Color("#ffdead"))
		if i<book.basket.size():
			if not flight.is_empty() and flight.to==pos:continue
			_product(book.basket[i],pos,94)
			a.bead(pos+Vector2(45,-20),18,CORAL,false)
			a.line(pos+Vector2(38,-20),pos+Vector2(52,-20),WHITE,4.5)
	g.label("共 %d 元"%book.gross(),Vector2(1016,548),37,INK)
	g.pill(Rect2(851,584,158,74),"称一称",SKY,30)
	g.pill(Rect2(1026,584,159,74),"去付款" if not book.shopkeeper else "收钱",TEAL,30)

func _balance() -> void:
	var delta:=_tilt()
	var center:=Vector2(639,242)
	a.poly([Vector2(568,483),Vector2(639,221),Vector2(710,483)],Color("#357b7d"),14)
	a.poly([Vector2(596,483),Vector2(639,247),Vector2(682,483)],TEAL,12)
	_box(Vector2(639,497),Vector2(220,42),Color("#d6974d"),21,5)
	a.line(Vector2(334,242+delta),Vector2(944,242-delta),INK,19)
	a.line(Vector2(334,237+delta),Vector2(944,237-delta),GOLD,16)
	a.bead(center,28,TEAL)
	a.bead(center,16,GOLD)
	a.bead(Vector2(639,361),41,MILK,false)
	g.label("=" if delta==0 else (">" if delta>0 else "<"),Vector2(639,355),45,INK)
	for i in 2:
		var x:float=334 if i==0 else 944
		var y:float=452+delta*(1 if i==0 else -1)
		for side in [-1,1]:
			var p:=Vector2(x+190*side,y)
			a.line(Vector2(x,y-210),p,SAND,7)
			a.line(Vector2(x,y-210),p,Color("#ffdb9e"),3)
		a.bead(Vector2(x,y-210),14,GOLD)
		_box(Vector2(x,y+6),Vector2(396,34),CORAL if i==0 else SKY,18,5)
		var caption:=("重 "+str(book.goods()) if reveal else "看重量") if i==0 else "重 "+str(book.counterweight())
		_box(Vector2(x,y+27),Vector2(162,54),MILK,23,4)
		g.label(caption,Vector2(x,y+25),30,INK,144)
	for i in book.basket.size():
		var pos:=_load_pos(i,true)
		_product(book.basket[i],pos,88)
		if reveal:
			a.bead(pos+Vector2(27,-10),19,CORAL,false)
			g.label(str(Market.PRODUCTS[book.basket[i]][4]),pos+Vector2(27,-11),27,WHITE,30)
	for i in book.loads.size():
		var pos:=_load_pos(i)
		if not flight.is_empty() and flight.to==pos:continue
		_load(book.loads[i],pos,88)
	_box(Vector2(532,606),Vector2(963,143),MILK,36,7)
	for i in 9:
		var pos:=_stock_pos(i)
		a.shadow(pos+Vector2(0,41),85,8)
		_load(i,pos,96)
	g.pill(Rect2(1016,564,192,82),"去付款" if not book.shopkeeper else "去收钱",TEAL,32)

func _checkout() -> void:
	_box(Vector2(266,368),Vector2(437,312),MILK,41,8)
	for i in book.basket.size():
		var pos:=Vector2(266+(i-(book.basket.size()-1)*.5)*93,272)
		_product(book.basket[i],pos,88)
		_box(pos+Vector2(0,61),Vector2(76,42),Color("#ffe4af"),17,2,CLEAR,0)
		g.label("%d元"%book.prices[book.basket[i]],pos+Vector2(0,60),28,INK,68)
	g.label("合计  %d 元"%book.gross(),Vector2(267,397),37,INK,352)
	if book.shopkeeper:
		g.label("客人给了  %d 元"%book.offered(),Vector2(267,466),36,TEAL,364)
	else:g.label("我给了  %d 元"%book.cash(),Vector2(267,466),36,TEAL,364)
	_box(Vector2(847,369),Vector2(687,312),Color("#ffefce"),39,8)
	var title:="找给客人  %d 元"%book.change() if book.shopkeeper else "把硬币放到这里"
	g.label(title,Vector2(844,259),35,INK,544)
	for i in 4:
		var p:=_cash_pos(i)
		var n:int=book.coins.count(Market.COINS[i])
		a.circle(p,53,Color("#e6c695"))
		a.circle(p+Vector2(0,5),50,Color("#f2d5a5"))
		if n:
			for step in mini(n,3):_cash(i,p-Vector2(0,step*5),96)
			a.bead(p+Vector2(43,24),23,TEAL,false)
			g.label(str(n),p+Vector2(43,23),27,WHITE,35)
		else:g.label(str(Market.COINS[i]),p,36,Color("#c49056"))
	var missing:int=book.amount_needed()-book.cash()
	var msg:="正好啦"
	if missing>0:msg="还差 %d 元"%missing
	elif missing<0:msg=("多给 %d 元" if book.shopkeeper else "会找回 %d 元")%(-missing)
	_box(Vector2(845,467),Vector2(364,68),TEAL if book.settled() else CORAL,28,4)
	g.label(msg,Vector2(845,464),36,WHITE,330)
	_box(Vector2(480,609),Vector2(862,136),MILK,38,6)
	for i in 4:_cash(i,_bank_pos(i),115)
	g.pill(Rect2(982,556,225,90),"结账",TEAL,36)

func _receipt() -> void:
	_box(Vector2(640,389),Vector2(962,532),MILK,58,11)
	g.label("谢谢光临",Vector2(637,185),50,INK,549)
	a.sprite(VISITORS[book.visitor()],Vector2(349,326),194,0,0,sin(a.time*2.2)*.075,true)
	for i in book.basket.size():
		var p:=Vector2(760+(i-(book.basket.size()-1)*.5)*111,270)
		_product(book.basket[i],p,94)
	g.label("付了 %d 元    买了 %d 元"%[book.offered(),book.gross()],Vector2(771,352),38,INK,616)
	_box(Vector2(769,426),Vector2(500,77),TEAL,33,5)
	g.label("找回 %d 元"%book.change() if book.change()>0 else "钱正好",Vector2(769,424),39,WHITE,442)
	var change:=book.receipt_coins()
	for i in change.size():
		var x:=640.0+(i-(change.size()-1)*.5)*84.0
		_cash(Market.COINS.find(change[i]),Vector2(x,513),79)
	if book.change()>1:g.pill(Rect2(336,565,251,78),"换个找法",SKY,34)
	g.pill(Rect2(667 if book.change()>1 else 506,565,269,78),"再逛一逛",TEAL,35)
