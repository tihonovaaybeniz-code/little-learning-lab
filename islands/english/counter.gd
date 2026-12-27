extends RefCounted
## 服务台上半部由实际任务改变，完成涂色、穿衣、栽种后保留之前的成果。
const GARDEN:={"tree":Vector2(395,337),"leaf":Vector2(535,395),"flower":Vector2(732,399),
	"bee":Vector2(682,283),"snail":Vector2(909,427),"butterfly":Vector2(868,281)}
const FLOWERS:=[Vector2(284,310),Vector2(423,364),Vector2(565,292),Vector2(712,343),Vector2(852,286),Vector2(998,350)]
const LIQUID:={"milk":"fffaf0","juice":"ffb22f","water":"75def8"}
# 同岛前序课留痕陈设的安全角区域，严格避开题干气泡、底部货架及各模式主舞台触区。
const KEEPSAKE_ZONES:={
	"clothes":Rect2(78,224,152,224),
	"cafe":Rect2(972,234,212,212),
	"fruit":Rect2(972,234,212,212),
	"garden":Rect2(1036,206,156,204),
	"weather":Rect2(1042,206,152,144),
}
var g
# 留痕布局离散缓存：静置帧不重复分配 Dictionary/Array，状态变化时即时重算。
var _keep_valid:=false
var _keep_topic:=""
var _keep_mode:=""
var _keep_roaming:=false
var _keep_locked:=false
var _keep_focus:=""
var _keep_done:Array=[]
var _keep_raw:Array=[]
var _keep_layout:Dictionary={}
var keep_rebuilds:=0

func _init(session) -> void:
	g=session

func target() -> Vector2:
	match g.mode:
		"give","care":return Vector2(710,363)
		"dress":return Vector2(640,348)
		"mix":return FLOWERS[g.index]
		"grow":return GARDEN[g.focus]
		"pour":return Vector2(652,386)
		"train","sound":return Vector2(383+275*mini(g.index,2),303)
		"pair":return Vector2(786,335)
		_:return Vector2(640,349)

func paint(done:Array,held:int,press_time:float) -> void:
	_paint_keepsakes(done)
	match g.mode:
		"give","care":_serve()
		"pack":_tidy(done)
		"pour":_drink(held,press_time)
		"dress":_dress(done)
		"mix":_flowers(done)
		"grow":_garden(done)
		"weather":_sky(done)
		"ride":_trip()
		"train","sound":_train(done)
		"pair":_match()

# 返回同岛前序课留痕陈设的纯数据布局（空则不绘制），供绘制与无渲染安全区核对共用。
func keepsake_layout(done:Array=[]) -> Dictionary:
	if g==null or g.roaming or not g.has_method("island_keepsakes"):return {}
	var t:String=str(g.topic)
	if not KEEPSAKE_ZONES.has(t):return {}
	if t=="clothes" and g.mode!="dress":return {}
	if t=="cafe" and g.mode not in ["give","pour"]:return {}
	if t=="fruit" and g.mode!="give":return {}
	if t=="garden" and g.mode!="grow":return {}
	if t=="weather" and g.mode!="weather":return {}
	var exclude:Array=done.duplicate()
	# 未作答当前题时隐藏与当前答案相同的留痕，避免提前剧透破坏听辨独立性。
	if not g.locked and not str(g.focus).is_empty():exclude.append(g.focus)
	var limit:int=1 if t=="weather" else 3
	var items:Array=g.island_keepsakes(limit,exclude)
	if items.is_empty():return {}
	var box:Rect2=KEEPSAKE_ZONES[t]
	var slots:Array=[]
	var item_size:=62.0
	if t=="weather":
		slots.append(box.get_center()+Vector2(0,4))
		item_size=78.0
	elif t in ["clothes","garden"]:
		item_size=56.0
		var gap:float=64.0 if items.size()>=3 else 76.0
		var start_y:float=box.get_center().y-(items.size()-1)*gap*0.5+4.0
		for i in items.size():
			slots.append(Vector2(box.get_center().x,start_y+i*gap))
	else:
		item_size=60.0
		if items.size()==1:
			slots.append(box.get_center()+Vector2(0,6))
		elif items.size()==2:
			slots.append(box.get_center()+Vector2(-46,8))
			slots.append(box.get_center()+Vector2(46,8))
		else:
			slots.append(box.get_center()+Vector2(0,-34))
			slots.append(box.get_center()+Vector2(-48,38))
			slots.append(box.get_center()+Vector2(48,38))
	return {"topic":t,"rect":box,"items":items,"slots":slots,"size":item_size}

func _arrays_equal(a:Array,b:Array) -> bool:
	var n:int=a.size()
	if n!=b.size():return false
	for i in n:
		if a[i]!=b[i]:return false
	return true

func cached_keepsakes(done:Array) -> Dictionary:
	if g==null:return {}
	var t:String=str(g.topic)
	var m:String=str(g.mode)
	var roam:bool=bool(g.roaming)
	var lock:bool=bool(g.locked)
	var foc:String=str(g.focus)
	var raw:Array=[]
	var story=g.get("story")
	if not roam and story!=null and story.get("keepsakes") is Dictionary and story.keepsakes.has(t):
		var list=story.keepsakes[t]
		if list is Array:raw=list
	if _keep_valid and _keep_topic==t and _keep_mode==m and _keep_roaming==roam and _keep_locked==lock and _keep_focus==foc and _arrays_equal(_keep_done,done) and _arrays_equal(_keep_raw,raw):
		return _keep_layout
	_keep_valid=true
	_keep_topic=t
	_keep_mode=m
	_keep_roaming=roam
	_keep_locked=lock
	_keep_focus=foc
	_keep_done=done.duplicate()
	_keep_raw=raw.duplicate()
	_keep_layout=keepsake_layout(done)
	keep_rebuilds+=1
	return _keep_layout

func _arrived_count(done:Array) -> int:
	if done.is_empty():return 0
	return done.size()-1 if _arriving(done.size()-1,done) else done.size()

# 返回影响静态层的所有离散状态，确保任一物件到达、留痕变化或模式切态即时触发重绘。
func static_key(done:Array) -> Array:
	var lay:=cached_keepsakes(done)
	var keep_items:Array=lay.get("items",[])
	var arrived:=_arrived_count(done)
	var done_slice:Array=done.slice(0,arrived)
	var ord_n:int=g.order.size() if g!=null and g.get("order") is Array else 0
	return [keep_items,arrived,done_slice,ord_n]

func _paint_keepsakes(done:Array) -> void:
	_paint_keepsakes_on(g,done)

func _paint_keepsakes_on(c,done:Array) -> void:
	var layout:=cached_keepsakes(done)
	if layout.is_empty():return
	var box:Rect2=layout.rect
	var items:Array=layout.items
	var slots:Array=layout.slots
	var item_size:float=float(layout.size)
	var fill:Color=Color("eaf7ffdc") if layout.topic=="weather" else Color("fff8e5dc")
	var edge:Color=Color("9fd6f4") if layout.topic=="weather" else Color("f3cb7e")
	c.plate(box,fill,28,5,edge,3)
	c.star(Vector2(box.end.x-18,box.position.y+18),12,c.GOLD)
	for i in items.size():
		var pos:Vector2=slots[i]
		c.draw_circle(pos,item_size*0.50,Color("ffffffd8"),true,-1,true)
		c.thing(String(items[i]),pos,item_size)

# 仅绘制静态层内容（写入离屏 ShopLayer），与实时层 paint_live 共同严格维持原有前后遮挡顺序。
func paint_static(c,done:Array) -> void:
	_paint_keepsakes_on(c,done)
	match g.mode:
		"give","care":_serve_static(c)
		"pack":_tidy_static(c,done)
		"pour":_drink_static(c)
		"dress":_dress_static(c,done)
		"mix":_flowers_static(c,done)
		"grow":_garden_static(c,done)
		"weather":_sky_static(c,done)
		"ride":_trip_static(c)
		"train","sound":_train_static(c,done)
		"pair":_match_static(c)

# 仅绘制静态层之上的实时动态元素（脉冲光圈、说话口型/声波、飞入/弹跳、雨雪飘叶、倒水等）。
func paint_live(done:Array,held:int,press_time:float) -> void:
	match g.mode:
		"give","care":_serve_live()
		"pack":_tidy_live()
		"pour":_drink_live(held,press_time)
		"dress":_dress_live()
		"mix":_flowers_live(done)
		"grow":_garden_live(done)
		"weather":_sky_live(done)
		"ride":_trip_live()
		"train","sound":_train_live(done)
		"pair":_match_live()

func _draw_mouth(center:Vector2,size:float) -> void:
	var mouth:=center+Vector2(0,0.01)*size
	g.oval(mouth,Vector2(0.040,0.017+0.016*g.pulse(18))*size,Color("752e44"))
	g.oval(mouth+Vector2.DOWN*size*0.009,Vector2(0.026,0.009)*size,Color("fe95a2"))

func _serve_static(c) -> void:
	var home:=Vector2(408,341)
	var face:bool=g.mode=="care"
	var friend:String="bear" if face or g.index%2==1 else "bunny"
	c.shadow(home+Vector2.DOWN*127,273)
	if not (g.locked and g.motion):
		c.performer(friend,home,285,false)
	c.shadow(Vector2(724,442),322)
	c.thing("tray",Vector2(724,413),340)
	if face and not (g.locked and g.motion):
		c.bead(Vector2(261,259),79,Color("fff1cb"))
		c.thing("happy" if g.locked else g.focus,Vector2(261,256),115)

func _serve_live() -> void:
	var home:=Vector2(408,341)
	var face:bool=g.mode=="care"
	var friend:String="bear" if face or g.index%2==1 else "bunny"
	if g.locked and g.motion:
		var cheer_lift:float=28.0 if g.get("reunion_celebration") else 20.0
		g.performer(friend,home+Vector2.UP*g.bounce()*cheer_lift,285,false)
		if face:
			g.bead(Vector2(261,259),79,Color("fff1cb"))
			g.thing("happy",Vector2(261,256),115)
	elif not g.locked and g.hub.speaking() and g.motion:
		_draw_mouth(home,285)
	if g.locked and g.fraction(0.41)>=1:
		var item:String={"hungry":"bread","cold":"coat","hot":"water"}[g.focus] if face else g.focus
		g.thing(item,Vector2(719,350)-Vector2.DOWN*g.bounce()*18,150)
		g.thing("thanks",Vector2(534,249),102)
	elif not g.locked:
		g.halo(Vector2(720,332),68 if not face else 50)
		g.star(Vector2(720,332),26,Color("ffdb40"))
	if g.hub.speaking() and g.motion:
		for i in 3:
			g.draw_arc(Vector2(554,321),20+i*14,-0.72,0.72,12,Color(1,1,1,1-i*0.2),6,true)

func _tidy_static(c,done:Array) -> void:
	c.shadow(Vector2(639,459),371)
	c.thing("box",Vector2(640,343),321)
	for i in done.size():
		if _arriving(i,done):continue
		var p:=Vector2(555+86*(i%3),317-50*floori(i/3.0))
		c.thing(done[i],p,93)
	c.performer("bear",Vector2(953,366),213,false)

func _tidy_live() -> void:
	if g.hub.speaking() and g.motion:
		_draw_mouth(Vector2(953,366),213)

func _drink_static(c) -> void:
	c.performer("bunny",Vector2(367,340),273,false)
	var cup:=Rect2(582,301,142,153)
	c.shadow(Vector2(652,467),223)
	c.draw_arc(Vector2(725,369),44,-PI*0.62,PI*0.62,24,Color.WHITE,16,true)
	c.plate(cup,Color("c2eff9"),30,7,Color.WHITE,7)
	# 未锁定时杯口白线与高光可入静态层；锁定时移至实时层画在液面之上，保持遮挡一致。
	if not g.locked:
		c.draw_line(Vector2(570,300),Vector2(736,300),Color.WHITE,9,true)
		c.draw_line(Vector2(606,323),Vector2(606,400),Color("ffffff7f"),8,true)

func _drink_live(held:int,press_time:float) -> void:
	if g.hub.speaking() and g.motion:
		_draw_mouth(Vector2(367,340),273)
	if held>=0:
		g.draw_arc(Vector2(651,374),51,-PI*0.5,TAU*minf(1,press_time/0.5)-PI*0.5,42,g.OCEAN,7,true)
	if g.locked:
		var t:float=g.fraction(1.05)
		var color:=Color(LIQUID[g.focus])
		if t<1:
			g.thing(g.focus,Vector2(795,249),128)
			g.draw_line(Vector2(752,263),Vector2(673,319),color,17,true)
			g.draw_line(Vector2(673,319),Vector2(673,428-t*100),color,15,true)
		g.plate(Rect2(594,420-t*98,118,21+t*98),color,20,0,Color.TRANSPARENT,0)
		for i in 4:
			g.draw_circle(Vector2(612+i*23,417-t*98+6*sin(5*g.clock+i)),6,Color.WHITE,true,-1,true)
		g.draw_line(Vector2(570,300),Vector2(736,300),Color.WHITE,9,true)
		g.draw_line(Vector2(606,323),Vector2(606,400),Color("ffffff7f"),8,true)

func _dress_static(c,done:Array) -> void:
	var pos_c:=Vector2(640,341)
	var size:=277.0
	var arrived:=done.duplicate()
	if not arrived.is_empty() and _arriving(arrived.size()-1,arrived):arrived.pop_back()
	c.shadow(pos_c+Vector2(0,135),278)
	c.performer("bunny",pos_c,size,false)
	for key in ["socks","shoes","shirt","coat","scarf","hat"]:
		if key not in arrived:continue
		match key:
			"socks","shoes":
				for side in [-1,1]:
					var p:=pos_c+Vector2(side*34,103 if key=="socks" else 114)
					c.shoe(key,p,59 if key=="socks" else 69)
			"shirt","coat":c.thing(key,pos_c+Vector2(0,67),155 if key=="shirt" else 165)
			"scarf":c.thing(key,pos_c+Vector2(0,55),146)
			"hat":c.thing(key,pos_c+Vector2(0,-95),151)
	for i in arrived.size():
		var p:=Vector2(320 if i<3 else 960,240+89*(i%3))
		c.bead(p,44,Color("ffedbb"))
		c.thing(arrived[i],p,68)

func _dress_live() -> void:
	if not g.locked and g.hub.speaking() and g.motion:
		_draw_mouth(Vector2(640,341),277)

func _draw_flower_head(c,center:Vector2,paint:Color) -> void:
	for j in 6:
		var p:=center+Vector2.from_angle(j*TAU/6)*33
		c.draw_circle(p+Vector2.DOWN*5,30,paint.darkened(0.15),true,-1,true)
		c.draw_circle(p,29,paint,true,-1,true)
	c.bead(center,23,Color("ffc84e"))

func _flowers_static(c,done:Array) -> void:
	c.oval(Vector2(644,451),Vector2(495,45),Color("a3d869"))
	for i in g.order.size():
		var pos_c:Vector2=FLOWERS[i]
		var colored:bool=i<done.size() and not _arriving(i,done)
		var paint:Color=Color(c.PALETTE[done[i]]) if colored else Color("fff9ec")
		c.draw_line(pos_c,Vector2(pos_c.x,451),Color("4eaa67"),13,true)
		c.oval(Vector2(pos_c.x-22,408),Vector2(22,11),Color("4eaa67"))
		c.oval(Vector2(pos_c.x+22,430),Vector2(22,11),Color("5ab66e"))
		# 当前待涂花需要先画脉冲光圈再画花瓣，花头交由实时层确保光圈位于花瓣后方。
		if i==g.index and not g.locked:continue
		_draw_flower_head(c,pos_c,paint)

func _flowers_live(done:Array) -> void:
	if not g.locked and g.index<g.order.size():
		var pos_c:Vector2=FLOWERS[g.index]
		var colored:bool=g.index<done.size() and not _arriving(g.index,done)
		var paint:Color=Color(g.PALETTE[done[g.index]]) if colored else Color("fff9ec")
		g.halo(pos_c,73)
		_draw_flower_head(g,pos_c,paint)
	g.thing("bee",Vector2(1079,278+g.pulse()*29),98)

func _garden_static(c,done:Array) -> void:
	c.oval(Vector2(659,448),Vector2(473,48),Color("9ccd58"))
	for i in done.size():
		if _arriving(i,done):continue
		var k:String=done[i]
		if g.motion and k in ["bee","butterfly"]:continue
		var pos:Vector2=GARDEN[k]
		c.thing(k,pos,275 if k=="tree" else 136 if k=="flower" else 110)

func _garden_live(done:Array) -> void:
	if g.motion:
		for i in done.size():
			if _arriving(i,done):continue
			var k:String=done[i]
			if k not in ["bee","butterfly"]:continue
			var pos:Vector2=GARDEN[k]
			pos.y+=13*sin(g.clock*3+i)
			g.thing(k,pos,110)
	if not g.locked:
		g.halo(target(),53)
		g.star(target(),24,Color("ffda57"))

func _sky_static(c,done:Array) -> void:
	var k:String=done[-1] if not done.is_empty() else ""
	if g.locked and g.fraction(0.41)<1:k=""
	c.oval(Vector2(635,451),Vector2(404,41),Color("a3d869") if k!="snowy" else Color("e9f7ff"))
	c.thing("house",Vector2(519,375),237)
	c.thing("tree",Vector2(736,389),164)
	c.performer("bunny",Vector2(874,403),145,false)
	if k.is_empty():return
	var sky:=Vector2(680,249)
	if k in ["sunny","rainbow"]:
		c.thing(k,sky,168)
	elif k=="cloudy":
		for i in 3:c.thing("cloud",sky+Vector2(-172+i*163,14*cos(i*2)),172)
	elif not g.motion:
		if k=="windy":
			for i in 5:
				var p:=Vector2(294+fmod(i*164.0,659.0),247+37*(i%3))
				c.thing("leaf",p,61)
			c.thing("windy",sky,148)
		else:
			for i in 3:c.thing("cloud",sky+Vector2(-172+i*163,14*cos(i*2)),172)
			for i in 23:
				var p:=Vector2(400+fmod(i*58.0,512.0),270+fmod(i*53.0,157.0))
				if k=="rainy":c.draw_line(p,p+Vector2(-5,15),Color("4d9cfa"),5,true)
				else:c.draw_circle(p,8,Color.WHITE,true,-1,true)

func _sky_live(done:Array) -> void:
	var k:String=done[-1] if not done.is_empty() else ""
	if g.locked and g.fraction(0.41)<1:k=""
	if k.is_empty():
		g.halo(Vector2(682,260),56)
		return
	if not g.motion or k in ["sunny","rainbow","cloudy"]:return
	var sky:=Vector2(680,249)
	if k=="windy":
		for i in 5:
			var p:=Vector2(294+fmod(i*164+g.clock*128,659),247+37*(i%3))
			g.thing("leaf",p,61)
		g.thing("windy",sky,148)
	else:
		for i in 3:g.thing("cloud",sky+Vector2(-172+i*163,14*cos(i*2)),172)
		for i in 23:
			var p:=Vector2(400+fmod(i*58,512),270+fmod(i*53.0+g.clock*148,157))
			if k=="rainy":g.draw_line(p,p+Vector2(-5,15),Color("4d9cfa"),5,true)
			else:g.draw_circle(p,8,Color.WHITE,true,-1,true)

func _trip_static(c) -> void:
	if g.focus=="boat":return
	var air:bool=g.focus in ["plane","rocket"]
	if air:
		for p in [Vector2(390,381),Vector2(882,277)]:c.thing("cloud",p,205)
	else:
		c.plate(Rect2(174,399,939,50),Color("8c827e"),21,5,Color("fff2cb"),4)
		for i in 14:c.draw_line(Vector2(194+65*i,423),Vector2(223+65*i,423),Color.WHITE,6,true)
	if not g.locked:
		c.performer("bear",Vector2(280,330),174,false)
		c.thing("house",Vector2(1030,331),183)

func _trip_live() -> void:
	if g.focus=="boat":
		_trip()
		return
	var air:bool=g.focus in ["plane","rocket"]
	var y:=411.0
	var t:float=g.fraction(1.7) if g.motion else 0.5
	var pos_c:=Vector2(248+t*739,y-57-(sin(t*PI)*91 if air else 0))
	if g.locked:
		g.thing(g.focus,pos_c,185)
		if t>0.74:g.star(Vector2(1083,288),46,g.GOLD)
	else:
		if g.hub.speaking() and g.motion:_draw_mouth(Vector2(280,330),174)
		g.halo(Vector2(644,329),63)

func _train_body(c,done:Array,x:float) -> void:
	c.thing("train",Vector2(x,354),228)
	var gap:float=275
	for i in 3:
		var pos_c:=Vector2(x+225+gap*i,391)
		for side in [-1,1]:
			c.bead(pos_c+Vector2(66*side,33),26,c.ink)
			c.bead(pos_c+Vector2(66*side,33),12,c.GOLD)
		c.plate(c.rect(pos_c,Vector2(254,59)),[c.CORAL,c.JADE,c.GRAPE][i],20,6)
		var from:int=maxi(done.size()-(3 if g.locked else 2),0)
		var j:=from+i
		if j>=done.size() or _arriving(j,done):continue
		var key:String=done[j]
		if g.mode=="sound":key=g.example(key)
		c.thing(key,pos_c-Vector2(0,88),131)
		c.label(g.word(key),pos_c,29,Color.WHITE,223)

func _train_static(c,done:Array) -> void:
	c.draw_line(Vector2(84,451),Vector2(1196,451),Color("885744"),13,true)
	for i in 18:
		c.draw_line(Vector2(99+62*i,441),Vector2(99+62*i,464),Color("7f5340"),9,true)
	if not (g.locked and g.motion):
		_train_body(c,done,158.0)

func _train_live(done:Array) -> void:
	var x:float=158+(25*g.pulse() if g.motion and g.locked else 0.0)
	if g.locked and g.motion:
		_train_body(g,done,x)
	if not g.locked:
		g.halo(Vector2(x+225+275.0*mini(done.size(),2),302),59)

func _match_static(c) -> void:
	c.thing("leaf",Vector2(489,410),197)
	c.thing("leaf",Vector2(786,410),197)
	c.bead(Vector2(489,322),103,Color("fff6db"))
	c.label(g.focus,Vector2(489,322),129,c.OCEAN,171)
	c.draw_line(Vector2(603,325),Vector2(679,325),Color.WHITE,19,true)
	if g.locked and g.fraction(0.41)>=1:
		c.bead(Vector2(786,322),103,Color("fff6db"))
		c.label(g.focus.to_lower(),Vector2(786,322),127,c.GRAPE,172)
		c.thing(g.example(g.focus),Vector2(1024,341),159)

func _match_live() -> void:
	if not (g.locked and g.fraction(0.41)>=1):
		g.halo(Vector2(786,322),89)

func _serve() -> void:
	var home:=Vector2(408,341)
	var face:bool=g.mode=="care"
	var friend:String="bear" if face or g.index%2==1 else "bunny"
	g.shadow(home+Vector2.DOWN*127,273)
	var cheer_lift:float=28.0 if g.get("reunion_celebration") else 20.0
	g.performer(friend,home+Vector2.UP*g.bounce()*cheer_lift,285,g.hub.speaking() and not g.locked)
	g.shadow(Vector2(724,442),322)
	g.thing("tray",Vector2(724,413),340)
	if face:
		g.bead(Vector2(261,259),79,Color("fff1cb"))
		g.thing("happy" if g.locked else g.focus,Vector2(261,256),115)
	if g.locked and g.fraction(0.41)>=1:
		var item:String={"hungry":"bread","cold":"coat","hot":"water"}[g.focus] if face else g.focus
		g.thing(item,Vector2(719,350)-Vector2.DOWN*g.bounce()*18,150)
		g.thing("thanks",Vector2(534,249),102)
	elif not g.locked:
		g.halo(Vector2(720,332),68 if not face else 50)
		g.star(Vector2(720,332),26,Color("ffdb40"))
	# 语音重放时扬声器光点随时间变化，静音时仍保留清晰目标。
	if g.hub.speaking() and g.motion:
		for i in 3:
			g.draw_arc(Vector2(554,321),20+i*14,-0.72,0.72,12,Color(1,1,1,1-i*0.2),6,true)

func _tidy(done:Array) -> void:
	g.shadow(Vector2(639,459),371)
	g.thing("box",Vector2(640,343),321)
	for i in done.size():
		if _arriving(i,done):continue
		var p:=Vector2(555+86*(i%3),317-50*floori(i/3.0))
		g.thing(done[i],p,93)
	g.performer("bear",Vector2(953,366),213,g.hub.speaking())

func _arriving(i:int,done:Array) -> bool:
	return g.locked and i==done.size()-1 and g.fraction(0.41)<1.0

func _drink(held:int,press_time:float) -> void:
	g.performer("bunny",Vector2(367,340),273,g.hub.speaking())
	var cup:=Rect2(582,301,142,153)
	g.shadow(Vector2(652,467),223)
	g.draw_arc(Vector2(725,369),44,-PI*0.62,PI*0.62,24,Color.WHITE,16,true)
	g.plate(cup,Color("c2eff9"),30,7,Color.WHITE,7)
	if held>=0:
		g.draw_arc(Vector2(651,374),51,-PI*0.5,TAU*minf(1,press_time/0.5)-PI*0.5,42,g.OCEAN,7,true)
	if g.locked:
		var t:float=g.fraction(1.05)
		var color:=Color(LIQUID[g.focus])
		if t<1:
			g.thing(g.focus,Vector2(795,249),128)
			g.draw_line(Vector2(752,263),Vector2(673,319),color,17,true)
			g.draw_line(Vector2(673,319),Vector2(673,428-t*100),color,15,true)
		g.plate(Rect2(594,420-t*98,118,21+t*98),color,20,0,Color.TRANSPARENT,0)
		for i in 4:
			g.draw_circle(Vector2(612+i*23,417-t*98+6*sin(5*g.clock+i)),6,Color.WHITE,true,-1,true)
	g.draw_line(Vector2(570,300),Vector2(736,300),Color.WHITE,9,true)
	g.draw_line(Vector2(606,323),Vector2(606,400),Color("ffffff7f"),8,true)

func _dress(done:Array) -> void:
	var c:=Vector2(640,341)
	var size:=277.0
	var arrived:=done.duplicate()
	if not arrived.is_empty() and _arriving(arrived.size()-1,arrived):arrived.pop_back()
	g.shadow(c+Vector2(0,135),278)
	g.performer("bunny",c,size,g.hub.speaking() and not g.locked)
	# 脚部和外套按层叠顺序处理，先获得鞋、后获得袜子也能正确穿戴。
	for key in ["socks","shoes","shirt","coat","scarf","hat"]:
		if key not in arrived:continue
		match key:
			"socks","shoes":
				for side in [-1,1]:
					var p:=c+Vector2(side*34,103 if key=="socks" else 114)
					g.shoe(key,p,59 if key=="socks" else 69)
			"shirt","coat":g.thing(key,c+Vector2(0,67),155 if key=="shirt" else 165)
			"scarf":g.thing(key,c+Vector2(0,55),146)
			"hat":g.thing(key,c+Vector2(0,-95),151)
	for i in arrived.size():
		var p:=Vector2(320 if i<3 else 960,240+89*(i%3))
		g.bead(p,44,Color("ffedbb"))
		g.thing(arrived[i],p,68)

func _flowers(done:Array) -> void:
	g.oval(Vector2(644,451),Vector2(495,45),Color("a3d869"))
	for i in g.order.size():
		var c:Vector2=FLOWERS[i]
		var colored:bool=i<done.size() and not _arriving(i,done)
		var paint:Color=Color(g.PALETTE[done[i]]) if colored else Color("fff9ec")
		g.draw_line(c,Vector2(c.x,451),Color("4eaa67"),13,true)
		g.oval(Vector2(c.x-22,408),Vector2(22,11),Color("4eaa67"))
		g.oval(Vector2(c.x+22,430),Vector2(22,11),Color("5ab66e"))
		if i==g.index and not g.locked:g.halo(c,73)
		for j in 6:
			var p:=c+Vector2.from_angle(j*TAU/6)*33
			g.draw_circle(p+Vector2.DOWN*5,30,paint.darkened(0.15),true,-1,true)
			g.draw_circle(p,29,paint,true,-1,true)
		g.bead(c,23,Color("ffc84e"))
	g.thing("bee",Vector2(1079,278+g.pulse()*29),98)

func _garden(done:Array) -> void:
	g.oval(Vector2(659,448),Vector2(473,48),Color("9ccd58"))
	for i in done.size():
		if _arriving(i,done):continue
		var k:String=done[i]
		var pos:Vector2=GARDEN[k]
		if k in ["bee","butterfly"]:pos.y+=13*sin(g.clock*3+i)
		g.thing(k,pos,275 if k=="tree" else 136 if k=="flower" else 110)
	if not g.locked:
		g.halo(target(),53)
		g.star(target(),24,Color("ffda57"))

func _sky(done:Array) -> void:
	var k:String=done[-1] if not done.is_empty() else ""
	if g.locked and g.fraction(0.41)<1:k=""
	g.oval(Vector2(635,451),Vector2(404,41),Color("a3d869") if k!="snowy" else Color("e9f7ff"))
	g.thing("house",Vector2(519,375),237)
	g.thing("tree",Vector2(736,389),164)
	g.performer("bunny",Vector2(874,403),145)
	if k.is_empty():
		g.halo(Vector2(682,260),56)
		return
	var sky:=Vector2(680,249)
	if k in ["sunny","rainbow"]:
		g.thing(k,sky,168)
	elif k=="windy":
		for i in 5:
			var p:=Vector2(294+fmod(i*164+g.clock*128,659),247+37*(i%3))
			g.thing("leaf",p,61)
		g.thing("windy",sky,148)
	else:
		for i in 3:g.thing("cloud",sky+Vector2(-172+i*163,14*cos(i*2)),172)
		if k!="cloudy":
			for i in 23:
				var p:=Vector2(400+fmod(i*58,512),270+fmod(i*53.0+g.clock*148,157))
				if k=="rainy":g.draw_line(p,p+Vector2(-5,15),Color("4d9cfa"),5,true)
				else:g.draw_circle(p,8,Color.WHITE,true,-1,true)

func _trip() -> void:
	var air:bool=g.focus in ["plane","rocket"]
	var boat:bool=g.focus=="boat"
	var y:=411.0
	if air:
		for p in [Vector2(390,381),Vector2(882,277)]:g.thing("cloud",p,205)
	elif boat:
		for i in 22:g.oval(Vector2(185+43*i,421+6*sin(g.clock*3+i)),Vector2(45,30),Color("5ad4e9"))
	else:
		g.plate(Rect2(174,399,939,50),Color("8c827e"),21,5,Color("fff2cb"),4)
		for i in 14:g.draw_line(Vector2(194+65*i,423),Vector2(223+65*i,423),Color.WHITE,6,true)
	var t:float=g.fraction(1.7) if g.motion else 0.5
	var c:=Vector2(248+t*739,y-57-(sin(t*PI)*91 if air else 0))
	if g.locked:
		g.thing(g.focus,c,185)
		if t>0.74:g.star(Vector2(1083,288),46,g.GOLD)
	else:
		g.performer("bear",Vector2(280,330),174,g.hub.speaking())
		g.thing("house",Vector2(1030,331),183)
		g.halo(Vector2(644,329),63)

func _train(done:Array) -> void:
	var x:float=158+(25*g.pulse() if g.motion and g.locked else 0.0)
	g.draw_line(Vector2(84,451),Vector2(1196,451),Color("885744"),13,true)
	for i in 18:
		g.draw_line(Vector2(99+62*i,441),Vector2(99+62*i,464),Color("7f5340"),9,true)
	g.thing("train",Vector2(x,354),228)
	var gap:float=275
	for i in 3:
		var c:=Vector2(x+225+gap*i,391)
		for side in [-1,1]:
			g.bead(c+Vector2(66*side,33),26,g.ink)
			g.bead(c+Vector2(66*side,33),12,g.GOLD)
		g.plate(g.rect(c,Vector2(254,59)),[g.CORAL,g.JADE,g.GRAPE][i],20,6)
		# 留出发光的下一节车厢。已经登车的角色向前移动，避免新旧两位重叠。
		var from:int=maxi(done.size()-(3 if g.locked else 2),0)
		var j:=from+i
		if j>=done.size() or _arriving(j,done):continue
		var key:String=done[j]
		if g.mode=="sound":key=g.example(key)
		g.thing(key,c-Vector2(0,88),131)
		g.label(g.word(key),c,29,Color.WHITE,223)
	if not g.locked:
		g.halo(Vector2(x+225+gap*mini(done.size(),2),302),59)

func _match() -> void:
	g.thing("leaf",Vector2(489,410),197)
	g.thing("leaf",Vector2(786,410),197)
	g.bead(Vector2(489,322),103,Color("fff6db"))
	g.label(g.focus,Vector2(489,322),129,g.OCEAN,171)
	g.draw_line(Vector2(603,325),Vector2(679,325),Color.WHITE,19,true)
	if g.locked and g.fraction(0.41)>=1:
		g.bead(Vector2(786,322),103,Color("fff6db"))
		g.label(g.focus.to_lower(),Vector2(786,322),127,g.GRAPE,172)
		g.thing(g.example(g.focus),Vector2(1024,341),159)
	else:g.halo(Vector2(786,322),89)
