extends RefCounted
## 一块透明视口按需更新。静止后不再提交画面，也不为按压、拖动、试车生成新网格。
const L=preload("res://math/coach/layout.gd")
const B=preload("res://math/coach/bench.gd")
const Kit=preload("res://math/coach/kit.gd")
const Toys=preload("res://math/coach/toys.gd")
const Stations=preload("res://math/coach/stations.gd")
const Tools=preload("res://math/coach/tools.gd")
const NONE:=-99
const STEP:=1.0/30.0
var port:SubViewport
var board:Kit
var small:Kit
var table:=Tools.new()
var robot:=Tools.new()
var molds:={}
var shelf_key:=[]
var hand:=L.ROBOT
var pulse:=0.0
var focus:=0.0
var settle:=0.0
var landing:=NONE
var other:=NONE
var trip:=Vector2.ZERO
var key:=NONE
var drag_vector:=Vector2.ZERO
var elapsed:=0.0
var pending:=false
var show_motion:=true
var requests:=0

func setup(host:Node) -> void:
	# 核对时脚本不进树，模型、视口和贴图均不挂载。
	if not host.is_inside_tree():return
	port=SubViewport.new()
	port.size=Vector2i(L.PORT.size)
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=L.PORT.size.y
	camera.near=40
	camera.far=3000
	port.add_child(camera)
	camera.transform=L.camera()
	camera.current=true
	robot._molds=molds
	table._molds=molds
	robot.robot()
	robot.mount(port)
	robot.fly(hand,0,0)

func clear_memory() -> void:
	if small!=null:small.reset()
	small=null
	focus=0

func remember() -> void:
	if port==null:return
	clear_memory()
	small=board
	small.pose_parts(NONE,Vector2.ZERO,NONE,1,0,Vector2.ZERO,NONE)
	small.place(_mini(0))
	board=null

func _mini(amount:float) -> Transform3D:
	var zoom:=.164+.026*amount
	var shift:=Kit.FACE*(Kit.p(L.BEFORE,-20)-Kit.p(Vector2(640,335))*zoom)
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*zoom),shift)

func display(b:B,l:L,done:bool) -> void:
	key=NONE
	landing=NONE
	other=NONE
	pulse=0
	settle=0
	pending=true
	if port==null:return
	var kind:=Stations if b.mode==B.Rule.SAIL or (b.world>=B.SUB and b.world!=B.CAMP) else Toys
	if board==null or board.get_script()!=kind:
		if board!=null:board.reset()
		board=kind.new()
		board._molds=molds
	board.make(b,l)
	board.mount(port)
	var state:=[b.world,b.example,b.second,b.mode,done,not b.prior.is_empty()]
	if state!=shelf_key:
		shelf_key=state
		table.table(b,l,done)
		table.mount(port)
	_snapshot(L.ROBOT,0,0,0)

func land(index:int,from_point:=Vector2.ZERO,swap:=NONE) -> void:
	landing=index
	other=swap
	trip=from_point
	settle=.29
	pending=true

func succeed() -> void:
	pulse=1.24
	pending=true

func recall() -> void:
	focus=.78
	pending=true

func drag(index:int,at_point:Vector2,to_point:Vector2) -> void:
	key=index
	var grip:=to_point.clamp(Vector2(91,171),Vector2(1188,619))
	drag_vector=grip-at_point
	pending=true

func drop() -> void:
	key=NONE
	drag_vector=Vector2.ZERO
	pending=true

func _snapshot(mid:Vector2,squeeze:float,lean:float,success:float) -> void:
	if port==null:return
	var t:=1.0-pow(settle/.29,2)
	board.pose_parts(key,drag_vector,landing,t,success,trip,other)
	table.pose_parts(key,drag_vector,NONE,1,0,Vector2.ZERO,NONE)
	var offset:=Vector2.ZERO
	match board.action:
		"car","train":offset.x=34*sin(success*PI)
		"dive":offset.y=17*sin(success*PI)
		"boat","rescue":offset.y=-9*sin(success*PI)
	board.place(Transform3D(Basis.IDENTITY,Kit.FACE*Vector3(offset.x,-offset.y,0)))
	var recall_time:=sin(focus/.78*PI)
	if small!=null:small.place(_mini(recall_time))
	robot.fly(mid+Vector2(-19,6)*recall_time,squeeze,lean+.15*recall_time)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE
	requests+=1

func _move(a:Vector2,b:Vector2,u:float) -> Vector2:
	var k:=smoothstep(0.0,1.0,clampf(u,0,1))
	var high:=minf(44,a.distance_to(b)*.17)
	return a.lerp(b,k)-Vector2.DOWN*sin(k*PI)*high

# 先碰一碰旧线索，再拐到新的落点。小手和孩子用的是同一件可动零件。
func _apprentice(g,u:float) -> void:
	var a:Vector2i=g.plan.act
	var l:L=g.place
	var b:B=g.bench
	var to:=l.point(a.y)
	var from:=to
	var trial:int=g.plan.compare
	var pickup:=NONE
	if a.x>=0:pickup=a.x if l.shelf.is_empty() else L.TRAY+a.x
	elif b.mode in [B.Rule.SAIL,B.Rule.MEASURE]:pickup=b.value
	elif b.mode==B.Rule.REFLECT:from=l.point(b.opposite(a.y))
	if pickup!=NONE:from=l.point(pickup)
	if trial>=0:
		if b.world==B.LOCK:trial+=L.TRAY
		var compare:=l.point(trial)
		hand=_move(L.ROBOT+Vector2.DOWN*57,compare,u/.26) if u<.26 else _move(compare,from,(u-.26)/.23)
	else:hand=_move(L.ROBOT+Vector2.DOWN*57,from,u/.49)
	if u>=.49:
		hand=_move(from,to,(u-.49)/.48)
		if pickup!=NONE:
			key=pickup
			drag_vector=hand-from
	hand.y=maxf(177,hand.y-57)

func tick(g,dt:float,force:bool) -> void:
	var changed:bool=show_motion!=g.motion
	show_motion=g.motion
	var act:bool=g.phase=="B" and g.bench.second
	var active:=pulse>0 or focus>0 or settle>0 or act or hand!=L.ROBOT
	if not force and not changed and not pending and not active:return
	pulse=maxf(0,pulse-dt) if show_motion else 0
	focus=maxf(0,focus-dt) if show_motion else 0
	settle=maxf(0,settle-dt) if show_motion else 0
	var grip:=0.0
	var lean:=0.0
	if act and show_motion:
		var u:=clampf((g.watch-g.CHANGE)/(g.SHOW-g.CHANGE),0,1)
		_apprentice(g,u)
		grip=smoothstep(.41,.54,u)
		lean=-.13*sin(u*TAU)
	elif hand!=L.ROBOT:
		hand=hand.move_toward(L.ROBOT,dt*3060) if show_motion else L.ROBOT
	elapsed+=dt
	if not force and not changed and not pending and elapsed<STEP and (pulse>0 or focus>0 or settle>0 or act or hand!=L.ROBOT):return
	elapsed=0
	pending=false
	_snapshot(hand,grip,lean,1.0-pulse/1.24)

func still() -> void:
	hand=L.ROBOT
	pulse=0
	focus=0
	settle=0
	drop()
	_snapshot(hand,0,0,0)

func draw(view) -> void:
	if port==null:return
	view.draw_texture_rect(port.get_texture(),L.PORT,false)
	board.print_numbers(view)
	table.print_numbers(view)

func release() -> void:
	clear_memory()
	for part in [table,robot,board]:
		if part!=null:part.reset()
	board=null
	if is_instance_valid(port):port.queue_free()
	port=null
	molds.clear()
	shelf_key=[]
	hand=L.ROBOT
