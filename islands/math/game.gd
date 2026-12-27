extends "res://common/surface.gd"
## 所有课堂支持拖放，也能先点玩具再点目的地。演示手势只读题面，不代孩子作答。
const Board = preload("res://math/board.gd")
const Course = preload("res://math/content.gd")
const Clay = preload("res://math/clay.gd")
const Scenes = preload("res://math/scenes.gd")
const Street = preload("res://math/street.gd")
const LessonLayer=preload("res://math/lesson_layer.gd")
const Relay = preload("res://math/relay.gd")
const EDGE_BOTTOM:=748.0
const EDGE_TOP:=540.0
const EDGE_ACTIONS:=["drag","supply","wood","cargo","divide","coin","weight","patch","number","ladle","weather"]
var layer
var hub
var board
var art
var scene
var street
var selected:=-1
var returned_from:=-1
var pointer:=Vector2.ZERO
var dragging:=false
var drag_from:=Vector2.ZERO
var pressing:=false
var dest_press:=-1
var source_press:=-1
var selected_before:=-1
var edge_press:=false
var edge_slipped:=false
var advice:Array=[]
var hint_time:=0.0
var hint_span:=0.0
var look_only:=false
var idle:=0.0
var clock:=0.0
var flight:Dictionary={}
var travel:Array=[]
var sketch:Array=[]
var travel_phase:=0.0
var bump_id:=-1
var bump_left:=0.0
var bump_x:=0.0
var pop_id:=-1
var pop_left:=0.0
var pop_scale:=0.0
var settle:=0.0
var awarded:=false
var _restored:=0
var last_voice_at:=-10.0
var tip_time:=0.0
var relay
var relay_card:Dictionary={}
var discovery:Dictionary={}
var _replaying_stage:=false

# 严格按当前宿主旅伴目录隔离接力记忆；无宿主档案或非字符串路径一律退回纯内存，绝不写穿用户目录或建相对目录。
func _resolve_storage(lesson:Dictionary) -> String:
	var direct:=Relay.safe_folder(lesson.get("storage",null))
	if not direct.is_empty():return direct
	if hub!=null:
		var u=hub.get("user")
		if u is Object:
			var uf:=Relay.safe_folder(u.get("folder"))
			if not uf.is_empty():return uf
	return ""

func setup(host,lesson:Dictionary) -> void:
	hub=host
	_restored=0
	discovery={}
	relay_card={}
	art=Clay.new(self)
	if lesson.id=="free":
		street=Street.new()
		street.setup(self,art,lesson.get("storage","user://math"))
		return
	relay=Relay.new()
	relay.open(_resolve_storage(lesson))
	var wid:=str(lesson.get("mode",""))
	var st:=int(lesson.get("stage",0))
	var lid:=str(lesson.get("id",""))
	_replaying_stage=relay.has_stage(wid,st) or (hub!=null and hub.has_method("done") and bool(hub.done(lid)))
	board=Board.new()
	_restored=board.enter(lesson)
	scene=Scenes.new(self,art)
	_intro(_restored>0)
	if is_inside_tree() and DisplayServer.get_name()!="headless":
		layer=LessonLayer.new()
		layer.install(self)

func restored_at() -> int:
	return _restored

func relay_info() -> Dictionary:
	return relay_card.duplicate(true)

func discovery_info() -> Dictionary:
	return discovery.duplicate(true)

func _intro(resuming:bool=false) -> void:
	_cancel_press()
	advice=[]
	hint_time=0
	idle=0
	settle=0
	tip_time=0
	pop_id=-1
	bump_id=-1
	flight.clear()
	travel.clear()
	discovery={}
	relay_card=relay.relay_card(board,_replaying_stage) if relay!=null else {}
	if layer!=null:layer.dirty=true
	_prompt()
	var voices:=[]
	if board.trip and board.round_no==0:voices.append(board.tip_line(board.lesson.cue))
	if board.mode=="clock":voices.append_array(board.Party.intro(board))
	elif resuming or board.round_no==0 or board.trip or (board.mode=="pond" and board.lesson.cue=="empty"):voices.append(board.prompt_voice())
	if not voices.is_empty():
		hub.sequence(voices)
		last_voice_at=clock
	if board.round_no==0 and not hub.done(board.lesson.id) and board.stage==0:
		_demonstrate(2.9)

func _prompt() -> void:
	hub.prompt(board.prompt_text(),board.round_no+1,board.rounds)

func _draw() -> void:
	if street!=null:
		street.draw()
		_draw_street_skill_badge()
		return
	if scene==null:return
	if layer!=null:
		layer.place()
		scene.draw_live()
	else:scene.draw()
	if hint_active():_draw_hint()

# 小街（花样图纸 / 团子集市）非强制「已学本领小星章」只读查询与安全留白区绘制。
func street_skill_badge() -> Dictionary:
	if street==null or street.active==null:return {}
	if street.room=="blocks" and street.active.paper!=null:
		var info:Dictionary=street.active.paper.book.current_skill(hub)
		if not info.get("visible",false):return {}
		info.room="paper"
		info.rect=Rect2(1134,128,76,62)
		return info
	if street.room=="shop":
		var shop=street.active
		var info:Dictionary=shop.book.skill_badge(shop.page,hub)
		if not info.get("visible",false):return {}
		info.room="shop"
		info.page=shop.page
		info.closed=shop.book.closed
		info.rect=Rect2(1022,142,82,68) if shop.book.closed else Rect2(1198,114,70,68)
		return info
	return {}

func _draw_street_skill_badge() -> void:
	var badge:=street_skill_badge()
	if badge.is_empty():return
	var rect:Rect2=badge.rect
	var c:=rect.get_center()
	var gold:=Color("#ffbc38")
	var milk:=Color("#fff7df")
	var teal:=Color("#139a83")
	var sky:=Color("#3b92cc")
	var coral:=Color("#eb695e")
	plate(rect,milk,20,4,gold,3.0)
	var pulse:float=(1.0+.05*sin(art.time*3.2)) if art.motion else 1.0
	star(c-Vector2(0,11),13.0*pulse,gold)
	var wid:String=str(badge.get("world",""))
	var icon_at:=c+Vector2(0,14)
	match wid:
		"trail":
			for i in 3:
				art.bead(icon_at+Vector2((i-1)*15,0),6.5,coral if i!=1 else sky,false)
		"mirror":
			art.line(icon_at-Vector2(0,10),icon_at+Vector2(0,10),sky,3.0)
			for side in [-1,1]:art.bead(icon_at+Vector2(side*13,0),6.0,Color("#62cee9"),false)
		"build":
			for col in 3:
				var p:=icon_at+Vector2((col-1)*12,7)
				for row in range(col+1):
					plate(Rect2(p-Vector2(4.5,4.5+row*7.5),Vector2(9,7)),gold if col!=1 else coral,2,0,Color.WHITE,1)
		"scale":
			art.line(icon_at-Vector2(18,0),icon_at+Vector2(18,0),Color("#684333"),3.5)
			art.bead(icon_at-Vector2(14,3),5.5,coral,false)
			art.bead(icon_at+Vector2(14,3),5.5,sky,false)
			art.bead(icon_at,4.5,teal,false)
		"market":
			art.bead(icon_at-Vector2(9,0),8.5,gold,false)
			art.bead(icon_at+Vector2(9,0),8.5,Color("#719dc1"),false)
	if bool(badge.get("companion_mastered",false)):
		star(Vector2(rect.end.x-11,rect.position.y+11),6.5,teal)

func tick(dt:float) -> void:
	_advance(dt)
	if layer!=null:layer.refresh()

func _advance(dt:float) -> void:
	if hub==null or awarded:return
	clock+=dt
	art.motion=hub.motion
	if art.motion:art.time+=dt
	if street!=null:
		street.tick(dt)
		return
	if board==null:return
	bump_left=maxf(0,bump_left-dt)
	bump_x=sin(bump_left*44)*bump_left*33 if art.motion else 0.0
	pop_left=maxf(0,pop_left-dt)
	pop_scale=sin(pop_left/.25*PI)*.11 if art.motion else 0.0
	if not flight.is_empty():
		flight.phase+=dt/float(flight.duration)
		if flight.phase>=1:flight.clear()
	if traveling():
		travel_phase+=dt/(.205 if art.motion else .10)
		if travel_phase>=travel.size()-1:
			travel.clear()
			hub.fx("splash")
	if board.completed:
		if traveling() or not flight.is_empty():return
		settle+=dt
		var pause:=1.55 if board.round_no==board.rounds-1 or board.trip else 1.14
		if not discovery.is_empty():pause=maxf(pause,1.65)
		if board.mode=="clock" and board.stage>=4:pause=2.10
		# 看钟有时会用两句话讲半点和整点。正常等它说完，八秒兜底避免异常音轨卡住。
		if settle>=pause and (not hub.speaking() or settle>=8.0):
			if board.advance():_intro()
			else:finish_solved()
		return
	if tip_time>0:
		tip_time-=dt
		if tip_time<=0:_prompt()
	if hint_time>0:
		hint_time-=dt
		if hint_time<=0:advice=[]
	if not pressing and not traveling() and not hub.speaking():
		idle+=dt
		if idle>=6.5:
			_demonstrate(2.9)
			idle=-3.0

func is_flying(i:int) -> bool:
	return not flight.is_empty() and flight.id==i

func traveling() -> bool:
	return travel.size()>1

func voyage_position() -> Vector2:
	if not traveling():return board.boat.point(board.boat.pos)
	var step:=mini(travel.size()-2,floori(travel_phase))
	return board.boat.point(travel[step]).lerp(board.boat.point(travel[step+1]),smoothstep(0.0,1.0,travel_phase-step))

func hint() -> void:
	if street!=null:
		street.hint()
		return
	if board==null or board.completed or traveling():return
	idle=0
	_demonstrate(4.6)
	# 重播跟随这一步示范，避免手指指向拿回，声音却在要求继续添加。
	var key:String=board.hint_cue(advice[0] if not advice.is_empty() else -1)
	if not key.is_empty():
		var cue:Array=Course.CUES[key]
		hub.prompt(cue[0],board.round_no+1,board.rounds)
		hub.say(cue[1])
		tip_time=4.6
	else:
		tip_time=0
		_prompt()
		if board.mode=="clock":hub.sequence(board.Party.intro(board))
		else:hub.say(board.prompt_voice())
	last_voice_at=clock

# 孩子已点选合法待放玩具时，停手或提示优先顺着当前已选玩具指出目标落点，不打断重选。
func _selected_advice(focus:int) -> Array:
	if board==null or focus<0 or focus>=board.pieces.size():return []
	var p:Dictionary=board.pieces[focus]
	if not p.active or not p.visible or not board.needs_target(focus):return []
	if board.mode=="build" and board.data.get("balancing",false):
		if p.action!="move_cube":return []
		var src:int=int(p.value)
		var levels:Array=board.data.level
		var goals:Array=board.data.goal
		if src>=0 and src<levels.size() and int(levels[src])>int(goals[src]):
			var dst:=-1
			var low:=999
			for z in levels.size():
				if z==src:continue
				if int(levels[z])<int(goals[z]) and int(levels[z])<low:
					low=int(levels[z])
					dst=z
			if dst>=0:return [focus,dst]
		return []
	if board.mode=="pour" and board.data.get("multi",false):
		var amounts:Array=board.data.amount
		var goals:Array=board.data.goal
		var caps:Array=board.data.cap
		var src:int=int(p.value)
		if src>=0 and src<amounts.size() and int(amounts[src])>int(goals[src]):
			var dst:=-1
			var low:=999
			for z in amounts.size():
				if z==src:continue
				if int(amounts[z])<int(goals[z]) and int(amounts[z])<int(caps[z]) and int(amounts[z])<low:
					low=int(amounts[z])
					dst=z
			if dst>=0:return [focus,dst]
		return []
	if board.mode=="post" and board.stage>=3:
		# 九宫格推理须严守行列唯一线索（rx==1 或 ry==1），不跳过推理约束直接剧透盲猜格。
		var unique_spots:Array=[]
		for z in board.spots:
			if not z.items.is_empty():continue
			var rx:=0
			var ry:=0
			for other in board.spots:
				if not other.items.is_empty():continue
				if is_equal_approx(z.at.x,other.at.x):rx+=1
				if is_equal_approx(z.at.y,other.at.y):ry+=1
			if rx==1 or ry==1:unique_spots.append(z)
		if not unique_spots.is_empty():
			for z in unique_spots:
				if board._valid(focus,z.id):return [focus,z.id]
			return []
	return board.hint(focus)

func _demonstrate(duration:float,focus:int=-1,first_look:bool=false) -> void:
	# 连续两次示范可能改变摆件的提示状态，静止层也要跟着刷新。
	if layer!=null:layer.dirty=true
	look_only=first_look
	var pick:int=focus if focus>=0 else selected
	advice=_selected_advice(pick)
	if advice.size()!=2 or advice[0]<0:
		advice=board.hint(-1)
	if advice.size()!=2 or advice[0]<0:
		advice=[]
		return
	# 仅当当前选择已无法承接下一步（如选了矮塔、低水杯、不可推邮票或多余餐点）时才清除旧选择，防止误落。
	if selected>=0 and selected!=advice[0]:
		selected=-1
		returned_from=-1
	hint_span=duration
	hint_time=duration

func hint_active() -> bool:
	return not advice.is_empty() and hint_time>0 and not pressing and not board.completed and not traveling()

# 返回当前安静示范的只读结构，供无渲染逻辑断言验证顺承思路、触屏即退与减动样式。
func quiet_demo() -> Dictionary:
	if not hint_active() or advice.size()!=2:return {}
	var i:int=advice[0]
	var z:int=advice[1]
	if i<0 or i>=board.pieces.size():return {}
	var a:Vector2=board.pieces[i].at
	var dest:Vector2=board.target_point(i,z) if z>=0 else a
	return {
		"active":true,
		"piece":i,
		"spot":z,
		"from":a,
		"to":dest,
		"selected":selected,
		"followed_selected":selected>=0 and selected==i,
		"look_only":look_only,
		"motion":art.motion,
		"style":"hand" if art.motion else "arrow"
	}

func _draw_static_arrow(tip:Vector2,dir:Vector2,size:float=22.0) -> void:
	var u:=dir.normalized() if dir.length_squared()>0.001 else Vector2(-1,0)
	var n:=Vector2(-u.y,u.x)
	var base:=tip-u*size
	var pts:=PackedVector2Array([tip,base+n*size*.62,base-n*size*.62])
	draw_colored_polygon(pts,Color.WHITE)
	var inner:=PackedVector2Array([tip-u*3.0,base+u*2.5+n*size*.42,base+u*2.5-n*size*.42])
	draw_colored_polygon(inner,Color("#ffad38"))
	draw_polyline(PackedVector2Array([pts[0],pts[1],pts[2],pts[0]]),Color.WHITE,3.0,true)

func _draw_hint() -> void:
	var i:int=advice[0]
	var z:int=advice[1]
	var source:Dictionary=board.pieces[i]
	var a:Vector2=source.at
	var dest:Vector2=board.target_point(i,z) if z>=0 else a
	var phase:float=fposmod(hint_span-hint_time,2.1)/2.1
	var slide:=smoothstep(.17,.79,phase) if art.motion else 0.0
	var at:=a.lerp(dest,slide)
	var radius:float=clampf(source.size*.54,35,71)
	var glow:float=3.4+1.8*sin(phase*TAU) if art.motion else 4.0
	draw_arc(a,radius+glow,0,TAU,48,Color("#fffdf5ef"),7.0,true)
	draw_arc(a,radius+glow+.5,0,TAU,48,Color("#ffad38"),3.5,true)
	if look_only:return
	if z>=0:
		var steps:=clampi(roundi(a.distance_to(dest)/18.0),5,50)
		for k in range(1,steps):
			var p:=a.lerp(dest,float(k)/steps)
			art.circle(p,5.2,Color("#fffcdddc"))
			art.circle(p,3.4,Color("#f79538"))
		draw_arc(dest,37+glow,0,TAU,42,Color("#ffffffee"),8,true)
		draw_arc(dest,37+glow,0,TAU,42,Color("#ffb342"),4,true)
	if art.motion:
		draw_math_hand(at)
	elif z>=0:
		var dir:Vector2=dest-a
		_draw_static_arrow(dest-dir.normalized()*24.0,dir,24.0)
	else:
		var offset:=Vector2(-74.0 if a.x>1060.0 else 74.0,-58.0 if a.y>560.0 else 58.0)
		var tail:=a+offset
		var dir:=(a-tail).normalized()
		var tip:=a-dir*(radius+12.0)
		draw_line(tail,tip-dir*14.0,Color.WHITE,9.0,true)
		draw_line(tail,tip-dir*14.0,Color("#ffad38"),5.0,true)
		_draw_static_arrow(tip,dir,24.0)

func draw_math_hand(at:Vector2) -> void:
	# 手掌总从任务区域内指向目标，底部按钮也不会把手势裁出屏幕。
	var angle:float=2.98 if at.y>600 else -.36
	art.begin(at,91,angle)
	art.circle(Vector2.ZERO,15,Color("#fffffaa2"))
	for layer in [0,1]:
		var tint:=Color("#ba6f36") if layer==0 else Color("#fff7df")
		var expand:=4.0 if layer==0 else 0.0
		art.oval(Vector2(10,39),21+expand*.57,24+expand*.7,tint)
		art.line(Vector2(0,31),Vector2(0,6),tint,12+expand)
		art.line(Vector2(2,50),Vector2(-16,36),tint,11+expand)
		for finger in 3:
			var x:=10.0+8.0*finger
			art.line(Vector2(x,38),Vector2(x,23+finger*4),tint,10.6+expand)
	art.line(Vector2(3,61),Vector2(20,61),Color("#2fb79d"),11)
	art.end()

func _cancel_press() -> void:
	sketch.clear()
	pressing=false
	selected=-1
	returned_from=-1
	source_press=-1
	dest_press=-1
	selected_before=-1
	dragging=false
	edge_press=false
	edge_slipped=false

# 读取实际可见视口逻辑范围；无主控边界时回退到 1280×720 设计画布，不越界扩展。
func _visible_bounds() -> Rect2:
	if hub!=null:
		var rect=hub.get("bounds")
		if rect is Rect2 and rect.size.x>0 and rect.size.y>0:return rect
	return Rect2(Vector2.ZERO,Vector2(1280,720))

func _in_edge_band(p:Vector2,top:float) -> bool:
	if not p.is_finite():return false
	var rect:=_visible_bounds()
	if p.x<rect.position.x or p.x>=rect.end.x:return false
	if rect.end.y>720.0:return p.y>=top and p.y<=minf(rect.end.y,EDGE_BOTTOM)
	return p.y>=top and p.y<minf(rect.end.y,720.0)

func _within_visible_bottom(p:Vector2) -> bool:
	if not p.is_finite():return false
	var rect:=_visible_bounds()
	if p.x<rect.position.x or p.x>=rect.end.x or p.y<96.0:return false
	if rect.end.y>720.0:return p.y<=minf(rect.end.y,EDGE_BOTTOM)
	return p.y<minf(rect.end.y,720.0)

# 仅向下放宽底部待选玩具的容错带；不触碰确认键、重置/撤销、放水、加减及网格题，保持原有横向间距。
func _edge_piece(p:Vector2) -> int:
	if board==null or not _in_edge_band(p,EDGE_TOP):return -1
	var best:=-1
	var best_dx:=INF
	for obj in board.pieces:
		if not obj.active or not obj.visible or obj.used or obj.placed>=0:continue
		if obj.action not in EDGE_ACTIONS or obj.at.y<EDGE_TOP or p.y<obj.at.y:continue
		var left:float
		var right:float
		if obj.has("hit"):
			left=obj.hit.position.x
			right=obj.hit.end.x
		else:
			var radius:float=maxf(46.0,obj.size*.59)
			left=obj.at.x-radius
			right=obj.at.x+radius
		if p.x<left or p.x>=right:continue
		var dx:float=absf(p.x-obj.at.x)
		if dx<best_dx:
			best_dx=dx
			best=obj.id
	return best

func _same_piece(src:int,p:Vector2) -> bool:
	var direct:int=board.hit_piece(p)
	if direct>=0:return direct==src
	return _edge_piece(p)==src

func _cargo_drop(loaded:bool,p:Vector2) -> bool:
	if board.cargo_drop(loaded,p):return true
	# 船上货箱拖回底部货盘下沿扩展带时同步允许卸货，仍排除右下角确认键。
	if loaded and _in_edge_band(p,Board.CARGO_TRAY.position.y):
		return p.x>=Board.CARGO_TRAY.position.x-28.0 and p.x<=Board.CARGO_TRAY.end.x+28.0
	return false

func touch(kind:String,p:Vector2) -> void:
	if layer!=null and (kind!="move" or board.mode in ["sea","stitch","share","clock"]):layer.dirty=true
	if street!=null:
		street.touch(kind,p)
		return
	if kind=="cancel" or not p.is_finite():
		advice=[]
		hint_time=0
		_cancel_press()
		return
	if board==null or board.completed or awarded or traveling():return
	pointer=p
	idle=0.0
	if kind=="down":
		flight.clear()
		pressing=true
		dragging=false
		edge_press=false
		edge_slipped=false
		drag_from=p
		advice=[]
		hint_time=0
		selected_before=selected
		if board.mode=="sea":
			sketch=board.boat.begin_trace(p)
			if not sketch.is_empty():return
		source_press=board.hit_piece(p)
		dest_press=board.hit_spot(p,selected,true) if selected>=0 else -1
		if source_press>=0 and source_press==selected:dest_press=-1
		# 从同一座屋子连续点两颗松果时，两颗都应拿回，不能又把第一颗放回原屋。
		if returned_from>=0 and dest_press==returned_from and source_press>=0:dest_press=-1
		if dest_press>=0:
			source_press=-1
			return
		# 原有直接命中与目标点选优先；均未命中时再查底部待选玩具的可见边缘容错带。
		if source_press<0:
			source_press=_edge_piece(p)
			edge_press=source_press>=0
		selected=source_press
		return
	if not pressing:return
	if not sketch.is_empty():
		board.boat.extend_trace(sketch,p)
		if kind=="up":
			if sketch.size()>1:_receive(-1,board.boat.follow(board,sketch),false)
			elif p.distance_to(drag_from)>90:_miss(-1,board.boat.obstacle(sketch.front(),board.boat.cell_at(p)))
			_cancel_press()
		return
	if edge_press and source_press>=0 and not _same_piece(source_press,p):
		edge_slipped=true
	if source_press>=0 and p.distance_to(drag_from)>26 and board.accepts_drag(source_press):
		dragging=true
	if kind!="up":return
	var src:=source_press
	var chosen:=selected
	var distance:=p.distance_to(drag_from)
	# 初始剪刀停在布边，没有对应的可剪刻度。拖出后以抬手处的刻度走原有判定。
	if src<0 and distance>26 and board.Workshop.grabs_scissors(board,drag_from):
		src=board.hit_piece(p)
	var drag:=dragging
	var previous:=selected_before
	var tap_dest:=dest_press
	var from_edge:=edge_press
	var slipped:=edge_slipped
	_cancel_press()
	if tap_dest>=0:
		# 一个小格可同时属于多种摆法。抬手仍在已按下的合法布片内，轻微抖动不应取消放置。
		var keep_patch:=false
		if chosen>=0 and board.pieces[chosen].action=="patch" and distance<35:
			var place:Dictionary=board.spots[tap_dest]
			keep_patch=place.available and place.hit.has_point(p)
		if keep_patch or board.hit_spot(p,chosen,true)==tap_dest:_act(chosen,tap_dest,false)
		elif distance<50:selected=chosen
		return
	if src<0:return
	var obj:Dictionary=board.pieces[src]
	var on_src:=_same_piece(src,p)
	# 边缘起按后滑出该玩具热区或超出可见底边时，未落到合法目标则直接取消，防止滑出回拉或拖离误判。
	if from_edge:
		if not drag:
			if slipped or not on_src or distance>55.0:return
		elif distance<55.0 and not slipped and on_src:
			drag=false
		else:
			if not _within_visible_bottom(p):return
			var target:int=board.hit_spot(p,src)
			if obj.action=="cargo":
				if _cargo_drop(obj.used,p):_act(src,-1,true)
				return
			if obj.action=="wood":
				if target>=0:_act(src,0,true)
				elif p.y<EDGE_TOP:_miss(src)
				return
			if board.needs_target(src):
				if target>=0:_act(src,target,true)
				elif p.y<EDGE_TOP:_miss(src)
				return
			if target>=0 and not obj.used:_act(src,target,true)
			elif p.y<EDGE_TOP:_miss(src)
			return
	# 仍停在原玩具上的轻微抖动按点选处理，尤其是来源兼接收区的整座塔和水杯。
	if distance<55 and board.hit_piece(p)==src:drag=false
	if drag:
		if obj.action in ["dial","slice"]:
			var index:int=board.hit_piece(p)
			if index>=0 and board.pieces[index].action==obj.action:_act(index,-1,false)
			else:_miss(src)
			return
		var target:int=board.hit_spot(p,src)
		if board.needs_target(src):
			if target>=0:_act(src,target,true)
			elif obj.action=="divide" and obj.placed>=0 and p.y>=535 and _within_visible_bottom(p):_act(src,-1,true)
			elif distance<55:selected=src
			else:_miss(src)
			return
		if obj.action=="wood":
			if target>=0 or distance<56:_act(src,0,true)
			else:_miss(src)
			return
		if obj.action=="cargo":
			if distance<60 or _cargo_drop(obj.used,p):
				_act(src,-1,true)
			return
		if target>=0 and not obj.used:_act(src,target,true)
		elif obj.used and (distance>70 or target==-1):_act(src,-1,true)
		elif distance<55:_act(src,-1,false)
		else:_miss(src)
		return
	if distance>64 and board.hit_piece(p)!=src:return
	if board.needs_target(src):
		if obj.action=="divide" and obj.placed>=0:
			var house:int=obj.placed
			_act(src,-1,false)
			# 一次点按立即拿回，并保留选中，让下一次点按可以直接送到另一屋。
			if obj.placed<0:
				selected=src
				returned_from=house
			return
		selected=src
		if previous!=src:hub.fx("tap")
		return
	_act(src,-1,false)

func _miss(id:int,tip:String="fix") -> void:
	# 落在空白处也要算一次尝试，与放错目标共用计数，才能在第二次错放时完整示范。
	_receive(id,board.wrong(board._reply(id),tip),false)

func _feedback(tip:String,id:int=-1) -> void:
	if tip.is_empty():return
	# 进阶任务第一次只提示从哪里观察，再错一次才示范完整动作。
	var first_look:bool=board.misses==1 and board.stage>=2 and tip=="fix"
	var focus:=id if id>=0 and board.needs_target(id) else -1
	_demonstrate(3.2,focus,first_look)
	var next_step:int=advice[0] if not advice.is_empty() else -1
	var line:Array=Course.CUES[board.feedback_for(tip,next_step)]
	hub.prompt(line[0],board.round_no+1,board.rounds)
	tip_time=2.5
	if clock-last_voice_at>1.15 or not hub.speaking():
		hub.say(line[1])
		last_voice_at=clock

func _act(i:int,z:int,drag:bool) -> void:
	_receive(i,board.act(i,z),drag)

# 成功动作只发出一次与实物吻合的声音。控制按钮、取消和错误保留各自原来的反馈。
func _sound(i:int,result:Dictionary) -> String:
	if i<0 or i>=board.pieces.size():return result.fx
	var p:Dictionary=board.pieces[i]
	match p.action:
		"pick":return "basket" if p.used else "tidy"
		"divide":return "basket" if p.placed>=0 else "tidy"
		"coin":return "coin" if p.used else "tidy"
		"weight":return "scale" if p.used else "tidy"
		"cargo":return "block" if p.used else "tidy"
		"pop":return "bubble" if p.used else "pop"
		"pour","ladle":return "pour"
		"drain":return "splash"
		"raise","move_cube","wood":return "block"
		"lower","undo":return "tidy"
		"slice":return "snip"
		"dial","minute":return "toy"
		"drag","supply","reflect":
			if p.icon=="wing":return "wing"
			match board.mode:
				"castle":return "block"
				"picnic":return "basket"
				"train":return "toy"
				"sort":return "tidy"
				"post":return "page"
	return result.fx

func _receive(i:int,result:Dictionary,drag:bool) -> void:
	if not result.ok:
		bump_id=i
		bump_left=.32
		hub.fx("soft")
		_feedback(result.tip,i)
		return
	# 判对时就确定了下一题。若在欢呼或物件飞行时离开，也不重做这一题。
	if result.done:
		if relay!=null:discovery=relay.record_round(board)
		if layer!=null:layer.dirty=true
		if board.round_no+1<board.rounds and hub.has_method("remember_round"):
			var key:String=board.next_key()
			if not key.is_empty():hub.remember_round(board.round_no+1,board.rounds,key)
	hub.fx(_sound(i,result))
	tip_time=0
	if result.done and (board.data.has("formula") or board.data.has("summary")):
		hub.prompt(board.data.get("formula",board.data.get("summary","")),board.round_no+1,board.rounds)
	else:_prompt()
	if result.has("voyage"):
		travel=result.voyage
		travel_phase=0
	var spoken_voice:Array=result.voice.duplicate()
	if result.done and not discovery.is_empty():
		var can_speak:bool=not hub.has_method("voice_enabled") or hub.voice_enabled()
		if can_speak:spoken_voice.append_array(Relay.discovery_voice(board,discovery,spoken_voice))
	if not result.tip.is_empty():
		_feedback(result.tip)
	elif not spoken_voice.is_empty():
		hub.sequence(spoken_voice)
		last_voice_at=clock
	if result.fly and hub.motion:
		var origin:Vector2=pointer-Vector2(0,28) if drag else result.from
		flight={"from":origin,"at":result.at,"id":result.id,"phase":0.0,
			"duration":.13 if drag else .27,"lift":9.0 if drag else 49.0}
	pop_id=result.id
	pop_left=.25
	if result.done:
		hub.cheer()
		hub.spark(result.at,Color("#ffdb7f"))
	elif board.mode!="sea" and (board.needs_target(i) or result.fx=="pop"):
		hub.spark(result.at,Color("#ffe5ad"))

func suspend() -> void:
	if layer!=null:layer.dirty=true
	advice=[]
	hint_time=0
	_cancel_press()
	if street!=null:street.cancel()

func try_preserve() -> bool:
	return street==null or street.try_preserve()

func abandon_changes() -> void:
	if street!=null:street.abandon_changes()

func finish_return() -> void:
	if street!=null:street.finish_return()

func finish_solved() -> bool:
	# 收到最后一个正确动作后即有资格领奖。返回或切到后台时不必等小船停稳。
	if board==null or not board.completed or board.round_no!=board.rounds-1:return false
	if not awarded:
		awarded=true
		hub.win()
	return true

func back() -> bool:
	return street.back() if street!=null else finish_solved()

func leave() -> void:
	_cancel_press()
	if street!=null:street.leave()
