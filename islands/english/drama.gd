extends "res://english/activity.gd"
## 双人纸偶剧场。让孩子接住上一句，再轮到另一位发言；没有麦克风权限要求。
const LEFT:=Vector2(289,406)
const RIGHT:=Vector2(990,406)
const ACTOR:=Vector2(555,387)
const ACTION:=Vector2(939,392)
const RESPONSE:=Vector2(928,189)
const ACTION_BAR:=Rect2(426,574,438,115)
# 第 5 课双人对话左下背景安全角，位于小兔脚影之下、底部大胶囊左侧，不截获触控。
const KEEPSAKE_BOX:=Rect2(48,594,336,88)
var line:=[]
var queued:=false
var waited:=0.0
var wave:=0.0

func begin() -> void:
	cancel()
	queued=false
	waited=0
	wave=0
	line=Lex.SCENES[g.topic][g.index] if g.mode=="show" else []

func cue() -> Array:
	# 回答已经排队时，重新听提问也要让新的一句播完，不能沿用上次的等待时间。
	if queued:waited=0
	return [line[1]] if g.mode=="show" else [g.sentence(g.focus)]

func tick(dt:float) -> void:
	wave=maxf(0,wave-dt)
	if queued:
		waited+=dt
		if not g.hub.speaking() or waited>5.0:
			queued=false
			_reply()

func is_waiting() -> bool:
	return queued

# 对话指向小熊回应；动作课按具体指令区分向上滑、横向挥、画圈转与轻点，已排队时不重复提示。
func demo_spec() -> Dictionary:
	if queued or g.locked:return {}
	if g.mode=="show":
		return {"kind":"tap","action":"tap_reply","from":RIGHT+Vector2(-106,82),"to":RIGHT+Vector2(0,12),"target":g.focus}
	var k:String=g.focus
	if k in ["jump","morning"]:
		return {"kind":"swipe","action":"gesture_up","from":ACTION+Vector2(0,62),"to":ACTION+Vector2(0,-68),"target":k}
	if k in ["wave","run","bye","hello"]:
		return {"kind":"swipe","action":"gesture_across","from":ACTION+Vector2(-78,12),"to":ACTION+Vector2(78,-18),"target":k}
	if k=="turn":
		var pts:=PackedVector2Array()
		for i in 13:
			var a:float=-0.35+float(i)/12.0*(TAU*0.72)
			pts.append(ACTION+Vector2.from_angle(a)*92.0)
		return {"kind":"circle","action":"gesture_turn","from":pts[0],"to":pts[-1],"points":pts,"target":k}
	return {"kind":"tap","action":"gesture_tap","from":ACTION+Vector2(-82,66),"to":ACTION,"target":k}

func touch(kind:String,p:Vector2) -> void:
	if queued:return
	match kind:
		"down":start(0,p)
		"move":if held>=0:move(p)
		"up":
			if held<0:return
			move(p)
			var taps:=p.distance_to(origin)<59
			var span:=travelled
			var did_move:=span>=61
			cancel()
			if ACTION_BAR.has_point(p):
				_queue()
				return
			# 底部大胶囊向下兼容实际可见屏内的底边轻点；须在同区起落且无长距离滑出，防止误触过关。
			if _in_bar_edge(p) and taps and span<59 and (ACTION_BAR.has_point(origin) or _in_bar_edge(origin)):
				_queue()
				return
			if g.mode=="show":
				if p.distance_to(LEFT)<211 or (p.y<280 and p.x<641):
					g.hint()
					wave=0.45
					return
				if p.distance_to(RIGHT)<209 or (p.y<280 and p.x>=641) or p.distance_to(Vector2(637,441))<151:
					_queue()
			# 跟小兔往上跳时手指容易划到题干。根据起手处保留这个动作。
			elif did_move and origin.y>=203 and (origin.distance_to(ACTOR)<218 or origin.distance_to(ACTION)<170):
				_queue()
			elif p.y<203:g.hint()
			elif (p.distance_to(ACTOR)<213 or p.distance_to(ACTION)<144) and taps:
				_queue()

func _in_bar_edge(p:Vector2) -> bool:
	return in_bottom_edge(p,ACTION_BAR.position.x,ACTION_BAR.end.x,ACTION_BAR.end.y)

func _queue() -> void:
	# 快速点到回应角色时排在前一句后面，不把问题截断。
	if g.hub.speaking():
		g.hub.fx("pop")
		queued=true
		waited=0
	else:_reply()

func _reply() -> void:
	if g.mode=="show":
		g.accept(RIGHT,[line[2]],2.1)
	else:
		g.accept(ACTOR,[g.word(g.focus)],1.55)

func paint() -> void:
	if g.mode=="show":_dialogue()
	else:_dance()

# 返回第 5 课双人对话舞台安全角的情境留痕布局（仅本岛前序课已有留痕时非空）。
func keepsake_layout() -> Dictionary:
	if g==null or g.mode!="show" or g.roaming or not g.has_method("island_keepsakes"):return {}
	var t:String=str(g.topic)
	if t not in ["clothes","cafe","fruit","garden","weather"]:return {}
	var limit:int=2 if t=="weather" else 3
	var items:Array=g.island_keepsakes(limit,[])
	if items.is_empty():return {}
	var slots:Array=[]
	var gap:float=94.0
	var start_x:float=KEEPSAKE_BOX.get_center().x-(items.size()-1)*gap*0.5
	var cy:float=KEEPSAKE_BOX.get_center().y
	for i in items.size():
		slots.append(Vector2(start_x+i*gap,cy))
	return {"topic":t,"rect":KEEPSAKE_BOX,"items":items,"slots":slots,"size":58.0}

func _paint_keepsakes() -> void:
	var layout:=keepsake_layout()
	if layout.is_empty():return
	var box:Rect2=layout.rect
	var items:Array=layout.items
	var slots:Array=layout.slots
	var item_size:float=float(layout.size)
	var fill:Color=Color("eaf7ffde") if layout.topic=="weather" else Color("fff8e5de")
	var edge:Color=Color("9fd6f4") if layout.topic=="weather" else Color("f3cb7e")
	g.plate(box,fill,28,5,edge,3)
	g.star(Vector2(box.position.x+20,box.position.y+18),11,g.GOLD)
	for i in items.size():
		var pos:Vector2=slots[i]
		g.draw_circle(pos,item_size*0.50,Color("ffffffdc"),true,-1,true)
		g.thing(String(items[i]),pos,item_size)

func _dialogue() -> void:
	var waiting:bool=not g.locked and not queued and not g.hub.speaking()
	var active_left:bool=not g.locked
	g.bubble(line[1],Vector2(351,189),545,100,g.OCEAN,36)
	g.bubble(line[2] if g.locked else "···",RESPONSE,536,100,g.JADE,38 if g.locked else 69)
	g.draw_colored_polygon(PackedVector2Array([Vector2(262,229),Vector2(300,266),Vector2(320,229)]),g.SNOW)
	g.draw_colored_polygon(PackedVector2Array([Vector2(972,229),Vector2(1012,266),Vector2(1032,229)]),g.SNOW)
	_paint_keepsakes()
	var a:=LEFT+Vector2.UP*12*sin(wave*PI/0.45)
	var b:Vector2=RIGHT+Vector2.UP*20*g.bounce()
	g.shadow(LEFT+Vector2.DOWN*153,310)
	g.shadow(RIGHT+Vector2.DOWN*153,310)
	if waiting:g.halo(RIGHT,165)
	g.performer("bunny",a,323,active_left and g.hub.speaking())
	g.performer("bear",b,326,not active_left and g.hub.speaking())
	var token:String=g.focus
	if g.topic=="body" and g.locked and token in ["eyes","ears"]:
		token="bird" if token=="eyes" else "drum"
	if g.topic=="hello":
		if token=="please" or token=="thanks":token="gift"
	g.thing("stage",Vector2(640,496),234)
	var pos:=Vector2(640,385)
	if token=="gift" and g.locked:pos+=Vector2.LEFT*g.fraction()*170
	g.thing(token,pos,185)
	var caption:String="点小熊，听回答" if not g.locked else "轮到你，跟着说"
	if queued:caption="小熊准备好啦"
	g.pill(Rect2(441,591,398,72),caption,g.JADE,32)

func _dance() -> void:
	var k:String=g.focus
	g.bubble(g.sentence(k),Vector2(637,163),541,83,g.OCEAN,43)
	var phase:float=g.pulse(4.4)
	var actor:=ACTOR
	var active:bool=queued or g.locked
	if active and g.motion:
		var offset:Vector2=Vector2.ZERO
		match k:
			"jump","thanks","morning":offset.y=-63*phase
			"run":offset=Vector2(-105+221*phase,-21*absf(sin(g.clock*16)))
			"turn":offset=Vector2.from_angle(g.clock*4)*54
			"bye":offset.x=65*phase
			"stop":pass
			_:offset.y=-18*phase
		actor+=offset
	g.shadow(ACTOR+Vector2.DOWN*165,367)
	g.performer("bunny",actor,349,g.hub.speaking() and not active)
	if k in ["wave","hello","bye","clap","please","welcome","thanks"]:
		var hand:=actor+Vector2(105,59)
		if k in ["wave","hello","bye"]:
			hand+=Vector2((phase-0.5)*124,-83)
		elif k=="clap":
			hand=actor+Vector2(0,73-13*phase)
		g.thing(k,hand,121)
	elif k=="morning":g.thing("sun",actor+Vector2(-157,-80-phase*36),136)
	elif k=="stop":g.thing("stop",actor+Vector2(89,47),120)
	elif k=="turn":
		g.draw_arc(actor,163,g.clock,g.clock+4.7,52,g.GOLD,9,true)
		g.star(actor+Vector2.from_angle(g.clock+4.7)*163,19,g.GOLD)
	if not active:g.halo(ACTION,115)
	g.bead(ACTION,103,g.SNOW)
	g.thing(k,ACTION,151)
	if not active:
		if held>=0:g.star(finger,27,g.GOLD)
	else:g.star(ACTION+Vector2(78,-66),33,g.GOLD)
	g.pill(Rect2(436,601,410,70),g.word(k) if g.locked else "滑一滑，或点一点",g.JADE,33)
