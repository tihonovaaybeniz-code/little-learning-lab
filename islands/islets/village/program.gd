extends RefCounted
## 一个场地一套节目。换演员与布置小镇用同一批可用礼物，只在节目中变更顺序。
const Board=preload("res://islets/village/board.gd")
const Shelf=preload("res://common/tales/shelf.gd")
const CHANGE:=Vector2(78,169)
const OK_AT:=Vector2(1168,167)
const PICK:="点一点玩具，换个演员。选好后，点右边的对勾。"
const READY:="演员来齐啦！试试看，他们会怎么演？"
const COME:="在小镇里，点编节目，就能让玩具上台表演啦！"
const SWAP:=-10
const CONFIRM:=-11
const NONE:=-12

var hub
var district:int
var play
var game
var record:=Shelf.new()
var cast:Array=[]
var candidates:Array=[]
var original:Array=[]
var picking:=false
var held:=NONE
var active:=false
var _origin:=Vector2.ZERO
var _pause_save:=false
var _failed:=false
var _discard:=false
var _time:=0.0
var _dirty:=true
var _retained:=[[],[],[]]

func setup(village,root:String) -> void:
	play=village
	hub=play.hub
	district=play.plan.district
	record.open(root,play.plan.subject,"scene_"+str(district),"parades")
	var ids=record.pages[1].get("ids",[])
	if ids is Array and ids.size()==4:
		for key in ids:
			if key is String and not cast.has(key) and play.plan.available(key):cast.append(key)
		if cast.size()!=4:cast.clear()
	# 照顾孩子刚刚摆好的玩具。空地和刚开始玩的旅伴也凑得齐一组。
	for slot in play.plan.populated():
		var key:String=play.plan.placed(slot).id
		if not candidates.has(key):candidates.append(key)
	for key in play.plan.order.slice(0,play.plan.count_available):
		if not candidates.has(key):candidates.append(key)
	if cast.is_empty():cast=candidates.slice(0,4)
	_build()
	game=load("res://"+play.plan.subject+"/parade/game.gd").new()
	game.setup(self,record.pages[0].duplicate(true))
	if record.blocked:hub.note("原节目已保护，这次先排练")
	elif record.recovered:hub.note("接着上一次存好的节目排练")

func _build() -> void:
	var cards:=[]
	for id in cast:cards.append(play.plan.cards[id])
	play.board.build_cast(district,cards)
	play.board.mount(play._port)
	play._refresh()

func actor_name(i:int) -> String:
	return play.plan.cards[cast[i]].name if i>=0 and i<4 else ""

func origin(i:int) -> Vector2:
	return Board.stage_foot(i)

func pose(i:int,foot:Vector2,scale_k:float=1.0,tilt:float=0.0,yaw:float=0.0) -> void:
	if not foot.is_finite() or not is_finite(scale_k) or not is_finite(tilt) or not is_finite(yaw):return
	play.board.cast_pose(i,foot.clamp(Vector2(110,178),Vector2(1170,520)),clampf(scale_k,0.5,1.3),tilt,yaw)

func reset_pose() -> void:
	play.board.cast_rest()

func greet(i:int) -> void:
	play.board.cast_greet(i)
	hub.spark(origin(i)-Vector2(0,68))

func remember(draft:Dictionary) -> void:
	if _discard or picking:return
	if record.blocked:
		hub.note("原节目已保护，这次先排练")
		return
	if not record.set_page(0,draft):
		hub.note("这一段放不下，试着缩短一点")
		return
	_store_cast()

func _store_cast() -> void:
	if record.blocked or _discard:return
	record.set_page(1,{"ids":cast.duplicate()})
	_failed=not record.save()
	if _failed:hub.note("这段节目还没存好，请留一点空间")

func try_preserve() -> bool:
	_pause_save=true
	if _discard:return true
	_failed=not record.save()
	return not _failed

func abandon_changes() -> void:
	_discard=true
	record.discard()

func suspend() -> void:
	_cancel()
	game.suspend()
	play.layer.redraw_program()
	_dirty=true
	if not _pause_save and not _discard and record.dirty and not record.save():
		hub.note("这段节目还没存好，请留一点空间")

func leave() -> void:
	_cancel()
	# 解除学科与主持人之间的相互引用。切场时由小镇清理立体展台。
	game=null
	play=null
	hub=null

func tick(dt:float) -> void:
	if not picking:game.tick(dt)
	_time+=dt
	if _time>=1.0/30.0:
		if play.board.cast_frame(minf(_time,0.12),hub.motion):play._refresh(false)
		# 手势、提示和换演员使静态控件失效。时间推进只重建真正改变的那层。
		var state:Array=[[],[],[]] if picking else game.view.layer_state(game)
		play.layer.redraw_program(_dirty or state[0]!=_retained[0],
			_dirty or state[1]!=_retained[1],_dirty or state[2]!=_retained[2])
		_retained=state
		_dirty=false
		_time=0

func diagnostic() -> String:
	return ("cast_"+str(candidates.find(cast[0])) if picking else game.diagnostic())+("_hold" if _failed else "")

func hint() -> void:
	_dirty=true
	if picking:hub.say(PICK)
	else:game.hint()

func _open_cast() -> void:
	game.suspend()
	reset_pose()
	original=cast.duplicate()
	picking=true
	hub.prompt("选演员 · 点玩具换一位")
	hub.say(PICK)

func _select(i:int,step:int) -> void:
	var index:int=candidates.find(cast[i])
	var key:String=candidates[posmod(index+step,candidates.size())]
	var other:=cast.find(key)
	if other>=0:cast[other]=cast[i]
	cast[i]=key
	_build()
	hub.fx("pop")
	greet(i)
	hub.say(actor_name(i))

func _close_cast(accept:bool) -> void:
	picking=false
	if not accept:
		cast=original.duplicate()
		_build()
	original=[]
	reset_pose()
	hub.sound.clear()
	game.changed_cast()
	if accept:
		_store_cast()
		if not hub.speaking():hub.say(READY)

func back() -> bool:
	_dirty=true
	if active:
		_cancel()
		return true
	if picking:
		_close_cast(false)
		return true
	return game.back()

func _hit(p:Vector2) -> int:
	if p.distance_to(CHANGE)<=57:return SWAP
	if not picking:return NONE
	if p.distance_to(OK_AT)<=61:return CONFIRM
	for i in 4:
		var x:=origin(i).x
		if absf(p.x-x)<=106 and p.y>=260 and p.y<=478:return i
		if absf(p.x-x)<=110 and p.y>=548 and p.y<=694:return 4+i if p.x<x else 8+i
	return NONE

func _cancel() -> void:
	if active and held==NONE and not picking:
		game.touch("cancel",_origin)
	held=NONE
	active=false

func touch(kind:String,p:Vector2) -> void:
	if kind!="move":_dirty=true
	if kind=="cancel":
		_cancel()
		return
	if kind=="down":
		_pause_save=false
		_origin=p
		active=true
		held=_hit(p)
	if not active:return
	var action:=held
	if kind=="up":
		active=false
		held=NONE
	if action==NONE:
		if not picking:game.touch(kind,p)
		return
	if kind!="up" or p.distance_to(_origin)>52 or _hit(p)!=action:return
	hub.fx("tap")
	if action==SWAP:
		if picking:_close_cast(false)
		else:_open_cast()
	elif action==CONFIRM:_close_cast(true)
	elif action>=0:_select(action%4,-1 if action in [4,5,6,7] else 1)

func draw_back(s) -> void:
	if not picking:game.view.draw_back(s,game)

func draw_middle(s) -> void:
	if not picking:game.view.draw_middle(s,game)

func draw_front(s) -> void:
	if picking:_draw_cast(s)
	else:game.view.draw_front(s,game)
	_draw_switch(s)

func _draw_switch(s) -> void:
	var p:=CHANGE+Vector2(0,4 if held==SWAP else 0)
	s.plate(Rect2(p-Vector2(51,52),Vector2(102,104)),s.cream,31,4,Color.WHITE,3)
	if picking:
		s.draw_circle(p-Vector2(0,15),27,Color("#E87764"))
		for sign_x in [-1,1]:
			s.draw_line(p+Vector2(-10*sign_x,-25),p+Vector2(10*sign_x,-5),Color.WHITE,6,true)
	else:
		s.draw_circle(p-Vector2(0,15),28,Color("#35AFA6"))
		s.star(p+Vector2(-7,-17),16,Color("#FFDE69"))
		s.star(p+Vector2(11,-12),11,Color.WHITE)
	s.label("取消" if picking else "换演员",p+Vector2(0,28),22,s.ink,90)

func _draw_cast(s) -> void:
	s.pill(Rect2(420,119,440,70),"点一下，换个小演员",Color("#2D9A94"),30)
	s.plate(Rect2(114,516,1052,181),s.cream,44,7,Color.WHITE,5)
	for i in 4:
		var x:=origin(i).x
		var center:=Vector2(x,600)
		s.label(actor_name(i),center-Vector2(0,45),25,s.ink,205)
		for step in [-1,1]:
			var p:=center+Vector2(step*54,34)
			s.plate(Rect2(p-Vector2(47,37),Vector2(94,74)),Color("#43BFB0") if step<0 else Color("#F28A52"),27,5,Color.WHITE,3)
			s.draw_polyline(PackedVector2Array([p+Vector2(-6*step,-13),p+Vector2(7*step,0),p+Vector2(-6*step,13)]),Color.WHITE,8,true)
	var q:=OK_AT+Vector2(0,4 if held==CONFIRM else 0)
	s.plate(Rect2(q-Vector2(57,48),Vector2(114,96)),Color("#23BA8F"),33,6,Color.WHITE,4)
	s.draw_polyline(PackedVector2Array([q+Vector2(-22,0),q+Vector2(-4,15),q+Vector2(22,-15)]),Color.WHITE,11,true)
