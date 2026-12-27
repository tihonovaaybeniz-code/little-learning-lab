extends RefCounted
## 原文、亲子释义和手势说明属于二维前景。车轮、景深、角色、道具和字母积木都在三维视口中。
## 静态阴影、顶栏、中区词牌站牌与底栏按真实变动状态拆入预乘透明纸片；按压、动态星点、车灯与示范手实时更新。
const Layout=preload("res://english/voyage/layout.gd")
const Props=preload("res://english/props.gd")
const Lines=preload("res://english/voyage/lines.gd")
const Journal=preload("res://english/voyage/journal.gd")
const Phase=Journal.Phase
const GUIDE_HAND:="res://english/icons/point.png"
const SHADOW_BOX:=Rect2(56,480,1168,148)
const HEADER_BOX:=Rect2(14,96,1252,110)
const STAGE_BOX:=Rect2(40,224,1200,324)
const FOOTER_BOX:=Rect2(20,590,1240,116)
const WHITE:=Color("fffcf3")
const PAPER:=Color("fff5d9")
const WOOD:=Color("855039")
const GOLD:=Color("ffbc38")
const BLUE:=Color("267dbc")
const GREEN:=Color("138f84")
const ROSE:=Color("df4d60")
const ONSET:=Color("af304a")
const RIME:=Color("00716f")
const BERRY:=Color("8358be")
const HONEY:=Color("f08739")
const MINT:=Color("cbf3df")
const INK:=Color("58383b")
const PLAY_COLOR:=Color("29bfaa")
const ACTION_NAMES:={"up":"往上推","down":"往下拉","right":"往右推","wave":"左右动一动","spin":"转一转","tap":"点一下玩具"}
var beat:=0.0
var widths:={}

static func _dot(canvas,p:Vector2,r:float,c:Color) -> void:
	canvas.draw_circle(p,r,c,true,-1,true)

static func _line(canvas,p:Vector2,q:Vector2,width:float,c:Color) -> void:
	canvas.draw_line(p,q,c,width,true)
	_dot(canvas,p,width*.5,c)
	_dot(canvas,q,width*.5,c)

static func _arrow(canvas,p:Vector2,theta:float,k:float,c:Color) -> void:
	var d:=Vector2.from_angle(theta)*k
	var side:=Vector2(-d.y,d.x)
	_line(canvas,p-d*.69,p+d*.77,7*k/23.0,c)
	for s in [-1,1]:_line(canvas,p+d*.77,p+d*.08+side*.62*s,7*k/23.0,c)

static func _pressed(g,id:String) -> bool:
	return g.hand.owner==id and g.hand.farthest<24 and not g.hand.preview and not g.hand.slipped

static func _nav_pressed(g) -> String:
	if g.hand.owner in ["prev","next"] and not g.hand.slipped:return g.hand.owner
	return ""

static func _speaker_blink(g,speaker:String) -> bool:
	if not g.motion or speaker not in ["bunny","bear"]:return false
	return fposmod(g.clock+(0.97 if speaker=="bear" else 0.0),3.7)>3.55

static func _blink_time(speaker:String,blink:bool) -> float:
	if not blink:return 0.0
	return 2.63 if speaker=="bear" else 3.6

static func _train_button_id(g) -> String:
	var r=g.trip
	if r.page=="map":return "go"
	if r.page=="yard":return "left"
	if r.page=="story" and g.pending=="" and r.phase==Phase.DONE:return "center"
	return ""

static func _button_icon_pos(g,id:String) -> Vector2:
	var r:Rect2=Layout.CONTROLS[id]
	if _pressed(g,id):r.position.y+=3
	var offset:=33.0 if r.size.x<200 else (44.0 if r.size.x<300 else 69.0)
	return Vector2(r.position.x+offset,r.get_center().y)

static func tickets_static(g,s) -> bool:
	if g.trip.page=="map":return true
	for i in 3:
		var tag:="plate/"+str(i)
		if not s.anchors.has(tag):continue
		var p:Vector2=s.projected(tag)
		if not p.is_equal_approx(Layout.WAGONS[i]+Vector2(0,25)):return false
	return true

func _speaker(canvas,p:Vector2,c:Color) -> void:
	var shape:=PackedVector2Array()
	for tip in [Vector2(-20,-7),Vector2(-10,-7),Vector2(0,-17),Vector2(0,17),Vector2(-10,7),Vector2(-20,7)]:
		shape.append(p+tip)
	canvas.draw_colored_polygon(shape,c)
	for i in 2:
		canvas.draw_arc(p,11+8*i,-.8,.8,12,c,4,true)

func _word(canvas,text:String,p:Vector2,size:int) -> void:
	if text.length()!=3:
		canvas.label(text,p,size,INK,470)
		return
	# 只给真正教过的整词分色。字母组合不入播放队列，发音始终是自然整词。
	var first:=text.substr(0,1)
	var tail:=text.substr(1)
	var id:=text+str(size)
	if not widths.has(id):
		widths[id]=Vector2(canvas.font.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,
			canvas.font.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var a:float=widths[id].x
	var b:float=widths[id].y
	canvas.label(first,p-Vector2(b*.5,0),size,ONSET)
	canvas.label(tail,p+Vector2(a*.5,0),size,RIME)

func _caption_static(canvas,g,split_live:bool=true) -> void:
	var current:Dictionary=g.echo_line()
	var key:String=current.get("key","")
	var text:String=current.get("text","拼读列车")
	var speaker:=key.get_slice("|",0) if key.contains("|") else ""
	var tone:=ROSE if speaker=="bunny" else BLUE if speaker=="bear" else GREEN
	var r:Rect2=Layout.CONTROLS.caption
	var center:=r.get_center()
	var dual:bool=g.trip.journal.data.bilingual and current.get("zh","")!=""
	canvas.plate(r,WHITE,30,4,tone,4)
	var left:=center-Vector2(366,0)
	if speaker!="":
		var sample_t:float=_blink_time(speaker,_speaker_blink(g,speaker)) if split_live else (g.clock if g.motion else 0.0)
		Props.draw(canvas,speaker,left,68,sample_t)
	else:
		_dot(canvas,left,29,MINT)
		_speaker(canvas,left,GREEN)
	var p:=center+Vector2(0,-16 if dual else 0)
	if text.length()==3 and Lines.stop_of(text)>=0:_word(canvas,text,p,43 if dual else 49)
	else:canvas.label(text,p,34 if dual else 37,INK,635)
	if dual:canvas.label(current.zh,center+Vector2(0,22),25,WOOD,675)
	var right:=center+Vector2(371,0)
	if speaker!="":_speaker(canvas,right,tone)
	elif not split_live or not g.motion:canvas.star(right,16+(beat if not split_live else 0.0),GOLD)
	if not split_live and g.hand.owner=="caption":canvas.draw_arc(left,32+beat,0,TAU,32,GOLD,4,true)

func _button(canvas,g,id:String,text:String,tone:Color,icon:String="",size:int=30,split_train:bool=true) -> void:
	var r:Rect2=Layout.CONTROLS[id]
	var pressed:=_pressed(g,id)
	if pressed:r.position.y+=3
	var p:=r.get_center()
	var dark:=tone in [PAPER,GOLD,MINT,WHITE]
	var foreground:=INK if dark else WHITE
	canvas.plate(r,tone,minf(r.size.y*.44,35),3 if pressed else 7,WHITE,3)
	var stripe:=Rect2(r.position+Vector2(15,6),Vector2(r.size.x-30,15))
	canvas.plate(stripe,Color(1,1,1,.13),8,0,Color.TRANSPARENT,0)
	if icon!="":
		var offset:=33.0 if r.size.x<200 else (44.0 if r.size.x<300 else 69.0)
		var a:=Vector2(r.position.x+offset,p.y)
		match icon:
			"back":_arrow(canvas,a,PI,21,foreground)
			"next":_arrow(canvas,a,0,23,foreground)
			"again":
				canvas.draw_arc(a,16,-.85,4.17,31,foreground,5,true)
				_arrow(canvas,a+Vector2(-12,-12),2.34,10,foreground)
			"talk":_speaker(canvas,a,foreground)
			"play":canvas.draw_colored_polygon(PackedVector2Array([a+Vector2(-10,-18),a+Vector2(17,0),a+Vector2(-10,18)]),foreground)
			"pause":
				for side in [-1,1]:_line(canvas,a+Vector2(7*side,-15),a+Vector2(7*side,15),8,foreground)
			"map":
				for side in [-1,1]:
					_line(canvas,a+Vector2(16*side,-15),a+Vector2(16*side,15),4,foreground)
				_line(canvas,a+Vector2(-15,10),a+Vector2(15,-10),4,foreground)
				for side in [-1,1]:_dot(canvas,a+Vector2(16*side,-10*side),5.5,GOLD)
			"on","off":
				_dot(canvas,a,16,WHITE)
				_dot(canvas,a,12.5,GREEN if icon=="on" else Color("dbcab6"))
				if icon=="on":
					_line(canvas,a+Vector2(-7,1),a+Vector2(-2,6),3,WHITE)
					_line(canvas,a+Vector2(-2,6),a+Vector2(7,-5),3,WHITE)
			"hand":canvas.pic(GUIDE_HAND,Layout.box(a,Vector2(52,52)))
			"train":
				# 动效开启时把小火车静态车身留在纸片里，逐帧呼吸的前灯移至实时层，与右侧文字零重叠。
				if split_train and g.motion:
					canvas.draw_mesh(Props._mesh("train"),null,Transform2D(0.0,Vector2(0.59,0.59),0.0,a))
				else:Props.draw(canvas,"train",a,59,g.clock if g.motion else 0.0)
			_:Props.draw(canvas,icon,a,59,g.clock if g.motion else 0.0)
		var shift:=23.0 if r.size.x<200 else 32.0
		canvas.label(text,p+Vector2(shift,0),size,foreground,r.size.x-shift*2-23)
	else:canvas.label(text,p,size,foreground,r.size.x-24)

func _nav(canvas,g) -> void:
	var pressed_nav:=_nav_pressed(g)
	for sign_x in [-1,1]:
		var id:="prev" if sign_x<0 else "next"
		var p:=Layout.point(id)
		_dot(canvas,p+Vector2(0,5),47,WOOD)
		_dot(canvas,p,48,WHITE)
		_dot(canvas,p,44,BERRY if pressed_nav!=id else BLUE)
		_arrow(canvas,p,0 if sign_x>0 else PI,29,WHITE)

func _sign(canvas,g,s) -> void:
	var r=g.trip
	var spot:Vector2=s.projected("light")
	if r.page=="yard":
		for i in 4:
			var p:=spot+Vector2((i-1.5)*31,-14)
			_dot(canvas,p,13,INK if r.coat==i else WHITE)
			_dot(canvas,p,10,Color.hex((s.PALETTES[i][0]<<8)|255))
		canvas.label("换车漆",spot+Vector2(0,14),24,INK,152)
	elif r.page=="history":
		canvas.label("我的演出",spot-Vector2(0,14),24,BERRY,150)
		canvas.label("第 %d 列"%(r.history_index+1),spot+Vector2(0,14),25,INK,152)
	else:
		canvas.label("第 %d 站"%(r.station+1),spot-Vector2(0,15),22,WOOD,150)
		canvas.label(r.title,spot+Vector2(0,13),24,INK,163)
	if r.page=="story":
		for i in 3:
			var c:=spot+Vector2((i-1)*32,58)
			_dot(canvas,c+Vector2(0,2),13,WOOD)
			_dot(canvas,c,12,WHITE)
			canvas.star(c,10,GOLD if int(r.record.toys)&(1<<i) else Color("ddc4b5"))

func _static_labels(canvas,g) -> void:
	var r=g.trip
	if g.pending=="ride":return
	for i in 3:
		var word:String=r.toys[i]
		if word=="":continue
		if g.hand.carrying() and g.hand.owner=="toy/"+str(i):continue
		if Layout.tag_visible(g,i):
			var spot:=Layout.tag_area(i).get_center()
			var tint:=GREEN if i==1 and r.toys[0]=="" else WOOD
			canvas.plate(Layout.tag_area(i),PAPER,16,2,tint,2)
			_word(canvas,word,spot,28)
	if r.page=="story" and r.phase==Phase.CHANGE and r.letters!=r.target:
		var p:=Layout.point("goal")
		canvas.plate(Layout.box(p,Vector2(144,67)),WHITE,32,4,GOLD,4)
		_arrow(canvas,p-Vector2(43,0),0,19,HONEY)
		_word(canvas,r.target,p+Vector2(17,0),36)

func _rack_preview(canvas,g,s) -> void:
	var r=g.trip
	if g.pending=="ride" or r.rack.is_empty() or not g.hand.held:return
	var id:String=g.hand.owner
	if id.begins_with("rack/") and g.hand.mode=="":
		var index:=int(id.get_slice("/",1))
		var p:Vector2=s.projected(id)-Vector2(0,60)
		var sample:String=r.active_word(index)
		canvas.plate(Layout.box(p,Vector2(107,37)),WHITE,16,2,GOLD,2)
		_word(canvas,sample,p,27)

func _tickets(canvas,g,s) -> void:
	var r=g.trip
	for i in 3:
		var tag:="plate/"+str(i)
		if not s.anchors.has(tag):continue
		var p:Vector2=s.projected(tag)
		if p.x<-50 or p.x>1330:continue
		var word:String=r.seats[i]
		if word!="":_word(canvas,word,p,28)
		else:canvas.label("放这里",p,21,WOOD,104)
		if r.page=="show" and r.show_index==i:
			canvas.star(p+Vector2(53,0),11,GOLD)
			canvas.star(p-Vector2(53,0),11,GOLD)

func _toy_count(r) -> int:
	var result:=0
	for i in 3:result+=(int(r.record.toys)>>i)&1
	return result

func _footer_buttons(canvas,g,split_train:bool=true) -> void:
	var r=g.trip
	match r.page:
		"story":
			_button(canvas,g,"left","自由玩",BERRY,"stage",30,split_train)
			if g.pending!="":
				_button(canvas,g,"center","重听例句" if g.pending=="perform" else "听整列车",PAPER,"talk",31,split_train)
				_button(canvas,g,"right","下一步",GOLD,"next",30,split_train)
			elif r.phase==Phase.DONE:
				_button(canvas,g,"center","下一站",GREEN,"train",34,split_train)
				_button(canvas,g,"right","再玩这站",ROSE,"again",30,split_train)
			elif r.phase==Phase.READY:
				_button(canvas,g,"center","听整列车",PAPER,"talk",31,split_train)
				_button(canvas,g,"right","发车",GOLD,"next",30,split_train)
			else:
				_button(canvas,g,"right","看示范",GOLD,"hand",30,split_train)
				if r.phase==Phase.FIND:_button(canvas,g,"center","听一听，找玩具",PAPER,"talk",31,split_train)
				elif r.is_action():
					var verb:String=Lines.row_for(r.target)[2]
					var text:String=ACTION_NAMES[verb]
					if verb!="tap":text+="，也可以点一下"
					_button(canvas,g,"center",text,PAPER,"talk",30,split_train)
				elif r.phase==Phase.COMPARE:_button(canvas,g,"center","再听一次，找相同的结尾",PAPER,"talk",29,split_train)
		"yard":
			_button(canvas,g,"left","听故事",GREEN,"train",30,split_train)
			_button(canvas,g,"right","演出盒",BERRY,"box",30,split_train)
		"show":
			_button(canvas,g,"left","返回",BLUE,"back",30,split_train)
			if g.show_done:_button(canvas,g,"center","再听一次",GREEN,"play",30,split_train)
			elif g.show_paused:_button(canvas,g,"center","接着听",GREEN,"play",30,split_train)
			else:_button(canvas,g,"center","暂停",GREEN,"pause",30,split_train)
			_button(canvas,g,"right","从头听",BERRY,"again",30,split_train)
		"history":
			if r.target.is_empty():_button(canvas,g,"center","还没有演出，去编一列吧",BERRY,"stage",29,split_train)
			else:
				_button(canvas,g,"left","返回",BLUE,"back",30,split_train)
				_button(canvas,g,"center","开演",GREEN,"play",30,split_train)
				_button(canvas,g,"right","接着编",GOLD,"stage",30,split_train)

func _ring(canvas,p:Vector2,r:float,tone:Color) -> void:
	canvas.draw_arc(p,r,0,TAU,48,WHITE,8,true)
	canvas.draw_arc(p,r,0,TAU,48,tone,4,true)
	canvas.star(p+Vector2(.70,-.71)*r,11+beat,tone)

func _hand(canvas,p:Vector2) -> void:
	var point:=p.clamp(Vector2(39,143),Vector2(1241,672))
	_dot(canvas,point+Vector2.DOWN*3,30,Color(.36,.17,.07,.26))
	_dot(canvas,point,30,WHITE)
	canvas.pic(GUIDE_HAND,Layout.box(point,Vector2(52,52)))

func _trail(canvas,a:Vector2,b:Vector2,q:float) -> void:
	for i in 9:
		var u:=(i+1)/10.0
		var p:=a.lerp(b,u)+Vector2.UP*24*sin(PI*u)
		_dot(canvas,p,6,WHITE)
		_dot(canvas,p,3.7,HONEY)
	_hand(canvas,a.lerp(b,q)+Vector2.UP*24*sin(PI*q)+Vector2(9,16))

func _help(canvas,g,s) -> void:
	if g.hand.held:
		if g.hand.carrying():
			var id:String=g.hand.owner
			if id.begins_with("rack/") and g.trip.page=="yard":_ring(canvas,Layout.TOYS[1],76,GOLD)
			elif id.begins_with("toy/") and g.trip.page=="story" and g.trip.phase==Phase.COMPARE:_ring(canvas,Layout.TOYS[1],80,GOLD)
			else:
				var dest:=Layout.cart_at(g.hand.finger,true)
				if dest>=0:_ring(canvas,Layout.WAGONS[dest],67,PLAY_COLOR)
				if id.begins_with("car/") and g.hand.finger.y>=568:
					var p:=Vector2(640,635)
					canvas.plate(Layout.box(p,Vector2(424,68)),WHITE,30,5,GOLD,3)
					canvas.label("松开，让玩具下车",p,28,INK,385)
		elif g.hand.owner.begins_with("toy/") and g.hand.mode=="":
			_ring(canvas,s.projected(g.hand.owner),77,GOLD)
		return
	if g.help_from=="":return
	var origin:Vector2=Layout.point(g.help_from)
	var rate:=fposmod(float(g.help_age),3.15)/3.15 if g.motion else .32
	if rate>.69:return
	var q:=smoothstep(.02,.59,rate) if g.motion else .54
	var radius:=70.0
	if g.help_from.begins_with("toy/"):radius=81
	elif g.help_from in ["right","center","go","create","replace"]:
		_hand(canvas,origin+Vector2(80,12+5*beat))
		return
	_ring(canvas,origin,radius+2*beat,GOLD)
	if g.help_to!="":
		var dest:=Layout.point(g.help_to)
		_ring(canvas,dest,64+beat,PLAY_COLOR)
		_trail(canvas,origin,dest,q)
		return
	if g.help_style in ["spin","wave","up","down","right"]:
		var a:=origin+Vector2(41,0)
		if g.help_style=="spin":
			a=origin+Vector2(0,4)
			canvas.draw_arc(a,26,-PI*.93,PI*.62,31,WHITE,9,true)
			a=origin+Vector2(0,4)
			canvas.draw_arc(a,26,-PI*.93,PI*.62,31,GOLD,5,true)
			_arrow(canvas,a+Vector2(-9,24),3.55,12,HONEY)
			_hand(canvas,a+Vector2.from_angle(-PI*.92+q*PI*1.54)*26+Vector2(9,17))
		else:
			var direction:Vector2={"up":Vector2.UP,"down":Vector2.DOWN,"wave":Vector2.RIGHT,"right":Vector2.RIGHT}[g.help_style]
			if direction==Vector2.RIGHT:a=origin+Vector2(15,26)
			if g.help_style=="wave":q=1-absf(2*q-1)
			_line(canvas,a-direction*35,a+direction*35,10,WHITE)
			_line(canvas,a-direction*35,a+direction*35,5,GOLD)
			_arrow(canvas,a+direction*27,atan2(direction.y,direction.x),17,HONEY)
			_hand(canvas,a+direction*lerpf(-35,35,q)+Vector2(14,18))
	else:_hand(canvas,origin+Vector2(48,37+beat*5))

func shadow(canvas) -> void:
	canvas.draw_set_transform(Vector2(640,554),0,Vector2(1,.118))
	for i in 5:_dot(canvas,Vector2.ZERO,578-13*i,Color(.25,.11,.05,.048))
	canvas.draw_set_transform(Vector2.ZERO)

func shadow_key(g) -> Array:
	if g.disposed:return []
	return [true]

func header_key(g) -> Array:
	if g.disposed:return []
	var r=g.trip
	var left_id:="map" if r.page in ["story","yard"] else "back"
	var press:=left_id if _pressed(g,left_id) else ("chinese" if _pressed(g,"chinese") else "")
	var current:Dictionary=g.echo_line()
	var key:String=current.get("key","")
	var speaker:=key.get_slice("|",0) if key.contains("|") else ""
	var blink:=_speaker_blink(g,speaker)
	return [left_id,r.journal.data.bilingual,key,current.get("text","拼读列车"),current.get("zh",""),press,blink,g.motion if speaker=="" else false]

func stage_key(g,s) -> Array:
	if g.disposed:return []
	var r=g.trip
	var ride:bool=g.pending=="ride"
	var tags:=[]
	var has_tags:=false
	if not ride:
		for i in 3:
			var word:String=r.toys[i]
			var shown:bool=word!="" and not (g.hand.carrying() and g.hand.owner=="toy/"+str(i)) and Layout.tag_visible(g,i)
			if shown:has_tags=true
			tags.append([word if shown else "",i==1 and r.toys[0]==""])
	var goal:String=r.target if (not ride and r.page=="story" and r.phase==Phase.CHANGE and r.letters!=r.target) else ""
	if r.page=="map":
		var map_press:="go" if _pressed(g,"go") else ("create" if _pressed(g,"create") else "")
		return ["map",tags,_nav_pressed(g),map_press,r.station,r.title,_toy_count(r),Lines.STOPS[r.station][0],g.motion]
	var still:=tickets_static(g,s)
	var seats_state:=[]
	var has_tickets:=false
	if still:
		for i in 3:
			var has_plate:bool=s.anchors.has("plate/"+str(i))
			if has_plate:has_tickets=true
			seats_state.append([has_plate,r.seats[i] if has_plate else "",has_plate and r.page=="show" and r.show_index==i])
	var has_sign:bool=r.page in ["story","yard","show","history"]
	var sign_extra:Variant=r.coat if r.page=="yard" else (r.history_index if r.page=="history" else [r.station,r.title,int(r.record.toys)])
	var focused:bool=r.page=="yard" and g.focused_car>=0
	var yard_press:=""
	if focused:yard_press="replace" if _pressed(g,"replace") else ("remove" if _pressed(g,"remove") else "")
	var has_nav:bool=r.page=="show" or (r.page=="history" and not r.target.is_empty())
	# 无任何可绘元素时返回空键，使纸片自动 hide() 省去透明贴片混合带宽。
	if not (has_tags or not goal.is_empty() or has_tickets or has_sign or focused or has_nav):
		return []
	return [r.page,ride,tags,goal,still,seats_state,s.projected("light"),sign_extra,focused,yard_press,has_nav,_nav_pressed(g) if has_nav else ""]

func footer_key(g,s) -> Array:
	if g.disposed:return []
	var r=g.trip
	if r.page=="map":
		if Lines.STOPS.is_empty():return []
		var stops:=["map",r.station]
		for i in Lines.STOPS.size():
			stops.append([s.projected("station/"+str(i)),r.journal.record(i).rides>0])
		return stops
	var press:=""
	for id in ["left","center","right"]:
		if _pressed(g,id):
			press=id
			break
	match r.page:
		"story":
			var verb:String=Lines.row_for(r.target)[2] if (g.pending=="" and r.is_action()) else ""
			var done_motion:bool=g.motion if (g.pending=="" and r.phase==Phase.DONE) else false
			return ["story",g.pending,r.phase,verb,done_motion,press]
		"yard":return ["yard",g.motion,press]
		"show":return ["show",g.show_done,g.show_paused,press]
		"history":return ["history",r.target.is_empty(),press]
	return []

func moving_tickets_key(g,s) -> Array:
	if tickets_static(g,s):return []
	var r=g.trip
	var rows:=[]
	for i in 3:
		var tag:="plate/"+str(i)
		if not s.anchors.has(tag):continue
		var p:Vector2=s.projected(tag)
		if p.x<-50 or p.x>1330:continue
		rows.append([i,p,r.seats[i],r.page=="show" and r.show_index==i])
	return rows

func live_key(g,s) -> Array:
	var r=g.trip
	var pulse:=sin(g.clock*4.2) if g.motion else 0.0
	var items:=[]
	if g.pending!="ride" and not r.rack.is_empty() and g.hand.held and g.hand.owner.begins_with("rack/") and g.hand.mode=="":
		var index:=int(g.hand.owner.get_slice("/",1))
		items.append(["rack",g.hand.owner,s.projected(g.hand.owner),r.active_word(index)])
	if r.page=="map":
		items.append(["map_star",s.projected("station/"+str(r.station)),pulse])
	if r.page=="yard" and g.focused_car>=0:
		items.append(["focus",g.focused_car,pulse])
	var train_id:=_train_button_id(g)
	if g.motion and train_id!="":
		items.append(["train_lamp",train_id,_pressed(g,train_id),sin(g.clock*4.3)])
	var current:Dictionary=g.echo_line()
	var key:String=current.get("key","")
	var speaker:=key.get_slice("|",0) if key.contains("|") else ""
	if g.motion and speaker=="":
		items.append(["cap_star",pulse])
	if g.hand.owner=="caption":
		items.append(["cap_ring",pulse])
	if g.hand.held:
		if g.hand.carrying():
			var id:String=g.hand.owner
			if id.begins_with("rack/") and r.page=="yard":items.append(["help_carry","yard_rack",pulse])
			elif id.begins_with("toy/") and r.page=="story" and r.phase==Phase.COMPARE:items.append(["help_carry","compare",pulse])
			else:
				var dest:=Layout.cart_at(g.hand.finger,true)
				var drop_hint:bool=id.begins_with("car/") and g.hand.finger.y>=568
				if dest>=0 or drop_hint:items.append(["help_carry",dest,drop_hint,pulse if dest>=0 else 0.0])
		elif g.hand.owner.begins_with("toy/") and g.hand.mode=="":
			items.append(["help_toy",s.projected(g.hand.owner),pulse])
	elif g.help_from!="":
		var rate:=fposmod(float(g.help_age),3.15)/3.15 if g.motion else .32
		if rate<=.69:
			items.append(["help_demo",g.help_from,g.help_to,g.help_style,g.motion,rate,pulse])
	if g.saved_warning or not r.journal.blocked.is_empty():
		items.append(["warn",g.saved_warning])
	return items

func paint_header(canvas,g) -> void:
	var r=g.trip
	if r.page in ["story","yard"]:_button(canvas,g,"map","选车站",BERRY,"map",28)
	else:_button(canvas,g,"back","返回",BERRY,"back",29)
	var zh:bool=r.journal.data.bilingual
	_button(canvas,g,"chinese","中文",GREEN if zh else PAPER,"on" if zh else "off",29)
	_caption_static(canvas,g,true)

func paint_stage(canvas,g,s) -> void:
	var r=g.trip
	_static_labels(canvas,g)
	if r.page=="map":
		_nav(canvas,g)
		_button(canvas,g,"go","听故事",GREEN,"train",32,true)
		_button(canvas,g,"create","自由玩",BERRY,"stage",32,true)
		var p:=Vector2(640,482)
		canvas.plate(Layout.box(p,Vector2(521,99)),PAPER,33,6,Color("f6ad52"),4)
		canvas.label(r.title,p-Vector2(60,15),34,INK,330)
		canvas.label("第 %d 站    ·    发现 %d / 3"%[r.station+1,_toy_count(r)],p+Vector2(-60,22),23,WOOD,333)
		canvas.label("-"+str(Lines.STOPS[r.station][0]),p+Vector2(163,0),49,RIME,121)
		return
	if tickets_static(g,s):_tickets(canvas,g,s)
	_sign(canvas,g,s)
	if r.page=="yard" and g.focused_car>=0:
		_button(canvas,g,"replace","放这里",GREEN,"hand")
		_button(canvas,g,"remove","下车",ROSE,"back")
	if r.page=="show" or (r.page=="history" and not r.target.is_empty()):
		_nav(canvas,g)

func paint_footer(canvas,g,s) -> void:
	var r=g.trip
	if r.page=="map":
		for i in Lines.STOPS.size():
			var m:Vector2=s.projected("station/"+str(i))
			canvas.label("-"+Lines.STOPS[i][0],m+Vector2(0,5),29,RIME if i!=r.station else INK,62)
			if r.journal.record(i).rides>0:canvas.star(m+Vector2(0,28),11,GOLD)
		return
	_footer_buttons(canvas,g,true)

func paint_moving_tickets(canvas,g,s) -> void:
	if not tickets_static(g,s):_tickets(canvas,g,s)

func paint_live(canvas,g,s) -> void:
	beat=sin(g.clock*4.2) if g.motion else 0.0
	var r=g.trip
	_rack_preview(canvas,g,s)
	if r.page=="map":
		var m:Vector2=s.projected("station/"+str(r.station))
		canvas.star(m-Vector2(0,57),18+beat,GOLD)
	if r.page=="yard" and g.focused_car>=0:
		_ring(canvas,Layout.WAGONS[g.focused_car],76,GOLD)
	var train_id:=_train_button_id(g)
	if g.motion and train_id!="":
		var a:=_button_icon_pos(g,train_id)
		var t:=sin(g.clock*4.3)*0.5+0.5
		canvas.draw_mesh(Props._mesh("_train"),null,Transform2D(0.0,Vector2(0.59,0.59),0.0,a),Color(1.0,1.0,1.0,0.42+0.58*t))
	var current:Dictionary=g.echo_line()
	var key:String=current.get("key","")
	var speaker:=key.get_slice("|",0) if key.contains("|") else ""
	var center:Vector2=Layout.CONTROLS.caption.get_center()
	if g.motion and speaker=="":
		canvas.star(center+Vector2(371,0),16+beat,GOLD)
	if g.hand.owner=="caption":
		canvas.draw_arc(center-Vector2(366,0),32+beat,0,TAU,32,GOLD,4,true)
	_help(canvas,g,s)
	if g.saved_warning or not r.journal.blocked.is_empty():
		var p:=Vector2(640,574)
		canvas.plate(Layout.box(p,Vector2(380,36)),PAPER,16,1,ROSE,2)
		canvas.label("暂未保存，离开时可重试" if g.saved_warning else "原有记录受保护",p,22,ONSET,360)

func controls(g,s) -> void:
	# 兼容未挂纸片时的完整原生矢量直绘路径。
	beat=sin(g.clock*4.2) if g.motion else 0.0
	_static_labels(g,g)
	_rack_preview(g,g,s)
	if g.trip.page=="map":
		_nav(g,g)
		_button(g,g,"go","听故事",GREEN,"train",32,false)
		_button(g,g,"create","自由玩",BERRY,"stage",32,false)
		var p:=Vector2(640,482)
		g.plate(Layout.box(p,Vector2(521,99)),PAPER,33,6,Color("f6ad52"),4)
		g.label(g.trip.title,p-Vector2(60,15),34,INK,330)
		g.label("第 %d 站    ·    发现 %d / 3"%[g.trip.station+1,_toy_count(g.trip)],p+Vector2(-60,22),23,WOOD,333)
		g.label("-"+str(Lines.STOPS[g.trip.station][0]),p+Vector2(163,0),49,RIME,121)
		for i in Lines.STOPS.size():
			var m:Vector2=s.projected("station/"+str(i))
			g.label("-"+Lines.STOPS[i][0],m+Vector2(0,5),29,RIME if i!=g.trip.station else INK,62)
			if i==g.trip.station:g.star(m-Vector2(0,57),18+beat,GOLD)
			if g.trip.journal.record(i).rides>0:g.star(m+Vector2(0,28),11,GOLD)
	else:
		_tickets(g,g,s)
		_sign(g,g,s)
		if g.trip.page=="yard" and g.focused_car>=0:
			_ring(g,Layout.WAGONS[g.focused_car],76,GOLD)
			_button(g,g,"replace","放这里",GREEN,"hand",30,false)
			_button(g,g,"remove","下车",ROSE,"back",30,false)
		if g.trip.page=="show" or (g.trip.page=="history" and not g.trip.target.is_empty()):_nav(g,g)
		_footer_buttons(g,g,false)
	var r=g.trip
	if r.page in ["story","yard"]:_button(g,g,"map","选车站",BERRY,"map",28,false)
	else:_button(g,g,"back","返回",BERRY,"back",29,false)
	var zh:bool=r.journal.data.bilingual
	_button(g,g,"chinese","中文",GREEN if zh else PAPER,"on" if zh else "off",29,false)
	_caption_static(g,g,false)
	_help(g,g,s)
	if g.saved_warning or not r.journal.blocked.is_empty():
		var p:=Vector2(640,574)
		g.plate(Layout.box(p,Vector2(380,36)),PAPER,16,1,ROSE,2)
		g.label("暂未保存，离开时可重试" if g.saved_warning else "原有记录受保护",p,22,ONSET,360)
