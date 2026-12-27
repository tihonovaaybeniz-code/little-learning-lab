extends "res://english/activity.gd"
## 小镇服务台会变成服装架、花园、点单桌、车站或字母小桥。
## 同一组实物既可拖放，也可轻点送达；滑出托盘、系统返回和转场取消不会提交。
const Counter:=preload("res://english/counter.gd")
const ShopLayer:=preload("res://english/shop_layer.gd")
const CARE:={"hungry":"bread","cold":"coat","hot":"water"}
const TAP_RADIUS:=141.0
const SHELF_TOP:=490.0
# 底部词卡向下外延仅取托盘视觉半宽，相邻词卡保持 78 逻辑像素间距防串触。
const EDGE_HALF_WIDTH:=110.0
var dots:=[]
var options:=[]
var done:=[]
var counter
var layer
var destination:=Vector2.ZERO
var departure:=Vector2.ZERO
var selection:=-1
var press_time:=0.0
var guess:=""
var _left_slot:=false

func begin() -> void:
	cancel()
	if counter==null:counter=Counter.new(g)
	if g.index==0:done.clear()
	selection=-1
	guess=""
	dots.clear()
	destination=counter.target()
	options=g.alternatives(g.words,3)
	for i in options.size():
		dots.append(place(i,options.size(),589,298))
	_ensure_layer()
	if layer!=null:layer.sync(_cache_key())

func cancel() -> void:
	held=-1
	_left_slot=false
	press_time=0.0
	travelled=0.0
	if layer!=null and is_instance_valid(layer) and g!=null and (g.ended or g.active!=self or g.mode=="free"):
		layer.dispose()
		layer=null

func cue() -> Array:
	if g.mode=="pair":return [g.focus]
	if g.mode=="sound":return [g.focus]
	if g.roaming:return [g.word(g.focus)]
	return [g.sentence(g.focus)]

func tick(dt:float) -> void:
	if held>=0:press_time+=dt
	if layer!=null and is_instance_valid(layer):layer.settle()

# 返回当前服务台任务对应的无声动作示意：倒饮原地按压饮料卡，其余指向当前真实落点。
func demo_spec() -> Dictionary:
	var idx:int=options.find(g.focus)
	if idx<0 or idx>=dots.size():return {}
	var src:Vector2=dots[idx]-Vector2.DOWN*28
	var dst:Vector2=destination
	var kind:="drag"
	var action:="deliver_item"
	match g.mode:
		"give":action="deliver_item"
		"pack":action="pack_toy"
		"dress":
			action="dress_bunny"
			if g.focus=="hat":dst=Vector2(640,256)
			elif g.focus in ["socks","shoes"]:dst=Vector2(640,446)
		"mix":action="color_flower"
		"pour":
			# 倒饮料支持原地按压卡面过关，点杯口只会复听、半途拖出易判败，故始终指回目标饮料卡本身。
			kind="press"
			action="pour_drink"
			dst=src
		"train":action="board_train"
		"grow":action="plant_garden"
		"weather":
			action="change_weather"
			dst=Vector2(682,260)
		"ride":
			action="start_ride"
			dst=Vector2(644,329)
		"sound":action="match_sound"
		"pair":action="match_pair"
		"care":action="care_bear"
	return {"kind":kind,"action":action,"from":src,"to":dst,"target":g.focus}

func _edge_slot(i:int,p:Vector2) -> bool:
	if i<0 or i>=dots.size():return false
	var c:Vector2=dots[i]
	return in_bottom_edge(p,c.x-EDGE_HALF_WIDTH,c.x+EDGE_HALF_WIDTH,c.y)

func _pick_slot(p:Vector2) -> int:
	if not p.is_finite():return -1
	# 原有直接命中优先，未直接命中时再检查可见屏幕内的底部词卡外延带。
	var direct:=near(dots,p,121)
	if direct>=0:return direct
	for i in dots.size():
		if _edge_slot(i,p):return i
	return -1

func _in_slot(i:int,p:Vector2) -> bool:
	if not p.is_finite() or i<0 or i>=dots.size():return false
	return p.distance_to(dots[i])<=TAP_RADIUS or _edge_slot(i,p)

func touch(kind:String,p:Vector2) -> void:
	if kind=="down":
		start(_pick_slot(p),p)
	elif kind=="move" and held>=0:
		move(p)
		# 小手可以在格子里晃动。主课中已把物件带出了格子，拖回去就表示放弃这次投递。
		if not g.roaming and p.distance_to(origin)>60 and not _in_slot(held,p):_left_slot=true
	elif kind=="up":
		if held<0:
			if p.y<475:g.hint()
			return
		var i:=held
		var in_slot:=_in_slot(i,p)
		var near_origin:=not _left_slot and in_slot
		# 从选项上沿拿起又放回时，起点可能也在杯子的宽容范围内。
		var returned:=_left_slot and in_slot and p.distance_to(origin)<=60
		var dropped:=not returned and _delivered(p)
		cancel()
		if not near_origin and not dropped:
			g.hub.fx("soft")
			return
		var chosen:String=options[i]
		if chosen!=g.focus:
			# nudge 暂缓连续误选时，反馈也应停在正在纠音的那件物品上。
			if g.roaming or g.wrong_time<=0:guess=chosen
			g.nudge(dots[i],"" if g.mode=="care" else chosen)
			return
		selection=i
		departure=dots[i] if near_origin else p
		done.append(chosen)
		var response:Array=[g.word(chosen)]
		var wait:=1.22
		match g.mode:
			"give":
				response=["Here you are.","Thank you!"]
				wait=1.95
			"pour":wait=1.76
			"care":response=[g.word(CARE[chosen]),"Thank you!"]
			"ride":
				response=[g.word(chosen),"Let's go!"]
				wait=2.1
			"pair","sound":response=[g.word(chosen),g.word(g.example(chosen))]
		if g.roaming and g.mode=="train":
			if chosen.length()==1:
				response=[g.word(chosen),g.word(g.example(chosen))]
				wait=1.8
			else:
				var line:String=g.sentence(chosen)
				if not line.is_empty() and line!=response[0]:
					response.append(line)
					wait=2.05
		g.accept(destination,response,wait)

func _delivered(p:Vector2) -> bool:
	# 大范围吸附不能越过上方题干或下方的备选物件。
	if not g.roaming and (p.y<190 or p.y>=SHELF_TOP):return false
	# 小手可能把点心交到朋友手里，或送到列车前端。只要目标物正确，不要求落在光圈中心。
	if g.mode in ["give","care"] and p.distance_to(Vector2(408,341))<173:return true
	if g.mode in ["train","sound"] and Rect2(56,212,1074,274).has_point(p):return true
	return p.distance_to(destination)<225 or (p.y>=100 and p.y<SHELF_TOP and absf(p.x-destination.x)<316)

func _title_text() -> String:
	var title:String=cue()[0]
	if g.mode=="sound" and not g.locked and not g.assist():
		# 首轮只听字母名，主动提示后再亮出字形。
		title="听听是哪个字母"
	if g.mode=="pair":title=g.focus+"    "+(g.focus.to_lower() if g.locked else "?")
	if g.locked and g.mode=="sound":
		title=g.focus+"   "+g.word(g.example(g.focus))
	if g.mode=="care" and g.locked:title=g.word(CARE[g.focus])
	return title

func _is_animated_option(key:String) -> bool:
	if not g.motion:return false
	var visual:String=g.example(key) if g.mode=="sound" else CARE[key] if g.mode=="care" else key
	return visual in ["up","down","radio","train","house"]

func _slot_is_live(i:int) -> bool:
	var key:String=options[i]
	var current:bool=key==g.focus
	var pressed:=held==i
	var chosen:bool=g.locked and selection==i
	var highlight:bool=g.assist() and current and not g.locked
	var shaking:bool=guess==key and g.wrong_time>0 and g.motion
	return pressed or chosen or highlight or shaking or _is_animated_option(key)

func _static_slot_mask() -> int:
	var mask:=0
	for i in dots.size():
		if not _slot_is_live(i):mask|=(1<<i)
	return mask

func _cache_key() -> Array:
	return [
		g.mode,g.topic,g.index,g.focus,g.locked,g.motion,
		_title_text(),selection,options,_static_slot_mask(),
		counter.static_key(done) if counter!=null else []
	]

func _ensure_layer() -> void:
	if g==null or not g.is_inside_tree():return
	if layer!=null and is_instance_valid(layer) and not layer._disposed:return
	layer=ShopLayer.new()
	layer.install(g,self,_paint_static)

func _paint_static(c) -> void:
	var hue:Color=c.JADE if g.locked else c.OCEAN
	c.bubble(_title_text(),Vector2(640,152),594,76,hue,40)
	counter.paint_static(c,done)
	var shelf:=Rect2(146,598,988,70)
	c.plate(shelf,Color("bb7048"),30,7,Color("ffdaa3"),3)
	c.plate(Rect2(113,551,1054,95),Color("f3b575"),43,9,Color("fff2cb"),5)
	for j in 6:
		c.draw_line(Vector2(173+j*154,634),Vector2(221+j*154,634),Color("ffdaa2"),5,true)
	for i in dots.size():
		var p:Vector2=dots[i]
		var key:String=options[i]
		var chosen:bool=g.locked and selection==i
		c.oval(p+Vector2.DOWN*30,Vector2(112,36),Color("aa583b"))
		c.oval(p+Vector2.DOWN*20,Vector2(110,37),Color("fff2da"))
		c.oval(p+Vector2.DOWN*17,Vector2(93,27),Color("f7d3ab"))
		if not _slot_is_live(i):
			_draw_option_on(c,key,p-Vector2.DOWN*28,137)
		if chosen:
			c.star(p+Vector2.UP*12,33,Color("ffcb3d"))
			c.pill(c.rect(p+Vector2(0,57),Vector2(235,62)),g.word(g.example(key) if g.mode in ["pair","sound"] else CARE[key] if g.mode=="care" else key),c.JADE,31)

func _paint_live() -> void:
	counter.paint_live(done,held,press_time)
	for i in dots.size():
		var p:Vector2=dots[i]
		var key:String=options[i]
		var current:bool=key==g.focus
		var pressed:=held==i
		var chosen:bool=g.locked and selection==i
		var highlight:bool=g.assist() and current and not g.locked
		var shaking:bool=guess==key and g.wrong_time>0 and g.motion
		var c:=p
		if shaking:c.x+=sin(g.wrong_time*28)*10
		if highlight:g.halo(c-Vector2.DOWN*18,82)
		if not pressed and not chosen and (highlight or shaking or _is_animated_option(key)):
			_draw_option(key,c-Vector2.DOWN*28,137)
	if held>=0:
		var drag:=finger-Vector2.DOWN*25
		if finger.y<510:g.halo(destination,80)
		_draw_option(options[held],drag,145)
	elif g.locked and g.mode not in ["ride","pour"] and g.fraction(0.41)<1:
		var t:float=g.fraction(0.41)
		var c:=departure.lerp(destination,t)+Vector2.UP*sin(PI*t)*45
		_draw_option(g.focus,c,lerpf(144,102,t))

func _paint_fallback() -> void:
	var hue:Color=g.JADE if g.locked else g.OCEAN
	g.bubble(_title_text(),Vector2(640,152),594,76,hue,40)
	counter.paint(done,held,press_time)
	var shelf:=Rect2(146,598,988,70)
	g.plate(shelf,Color("bb7048"),30,7,Color("ffdaa3"),3)
	g.plate(Rect2(113,551,1054,95),Color("f3b575"),43,9,Color("fff2cb"),5)
	for j in 6:
		g.draw_line(Vector2(173+j*154,634),Vector2(221+j*154,634),Color("ffdaa2"),5,true)
	for i in dots.size():
		var p:Vector2=dots[i]
		var key:String=options[i]
		var current:bool=key==g.focus
		var pressed:=held==i
		var chosen:bool=g.locked and selection==i
		var highlight:bool=g.assist() and current and not g.locked
		var c:=p
		if guess==key and g.wrong_time>0 and g.motion:
			c.x+=sin(g.wrong_time*28)*10
		g.oval(p+Vector2.DOWN*30,Vector2(112,36),Color("aa583b"))
		g.oval(p+Vector2.DOWN*20,Vector2(110,37),Color("fff2da"))
		g.oval(p+Vector2.DOWN*17,Vector2(93,27),Color("f7d3ab"))
		if highlight:g.halo(c-Vector2.DOWN*18,82)
		if not pressed and not chosen:
			_draw_option(key,c-Vector2.DOWN*28,137)
		if chosen:
			g.star(c+Vector2.UP*12,33,Color("ffcb3d"))
			g.pill(g.rect(p+Vector2(0,57),Vector2(235,62)),g.word(g.example(key) if g.mode in ["pair","sound"] else CARE[key] if g.mode=="care" else key),g.JADE,31)
	if held>=0:
		var drag:=finger-Vector2.DOWN*25
		if finger.y<510:g.halo(destination,80)
		_draw_option(options[held],drag,145)
	elif g.locked and g.mode not in ["ride","pour"] and g.fraction(0.41)<1:
		var t:float=g.fraction(0.41)
		var c:=departure.lerp(destination,t)+Vector2.UP*sin(PI*t)*45
		_draw_option(g.focus,c,lerpf(144,102,t))

func paint() -> void:
	_ensure_layer()
	if layer!=null and is_instance_valid(layer) and layer.sync(_cache_key()):
		_paint_live()
	else:
		_paint_fallback()

func _draw_option(k:String,c:Vector2,size:float) -> void:
	_draw_option_on(g,k,c,size)

func _draw_option_on(canvas,k:String,c:Vector2,size:float) -> void:
	match g.mode:
		"pair":
			canvas.bead(c,size*0.47,Color("fff3d3"))
			canvas.label(k.to_lower(),c,83,canvas.GRAPE,size*0.86)
		"sound":canvas.thing(g.example(k),c,size)
		"care":canvas.thing(CARE[k],c,size)
		_:canvas.thing(k,c,size)
