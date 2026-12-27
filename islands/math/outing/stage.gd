extends RefCounted
## 真实相机与主工地只共用一个透明 3D 视口。静止时不提交新帧，不为相册或图纸开第二个视口。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const Lens=preload("res://math/outing/lens.gd")
const Blocks=preload("res://math/outing/blocks.gd")
const Island=preload("res://islets/workshop.gd")
const ORBIT_TIME:=.31
const SEAT_TIME:=.26
const STEP:=1.0/20.0
const STAND:=Vector2(65,572)
var lens:=Lens.new()
var live:=Lens.new()
var port:SubViewport
var eye:Camera3D
var floor_model
var bricks
var toy
var deck_key:=""
var theme_key:=""
var visual_stamp:=[]
var spin_start:=0.0
var spin_end:=0.0
var pitch_start:=0.0
var seat_time:=0.0
var turn_time:=0.0
var cache_time:=0.0
var requests:=0
var layer:=-1
var count_grid:=[]
var count_positions:={}

func setup(host:Node) -> void:
	# 核验工具仅使用数值相机，游戏节点真正入树时才分配几何和帧缓冲。
	if not host.is_inside_tree():return
	port=SubViewport.new()
	port.size=Vector2i(Lens.PORT.size)
	port.transparent_bg=true
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(port)
	eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.near=30
	eye.far=3000
	port.add_child(eye)
	eye.current=true
	floor_model=Blocks.new()
	bricks=Blocks.new()
	toy=Island.new()

func _station(card:Dictionary) -> void:
	if port==null:return
	var theme:Array=Island.ATLAS.math[card.theme]
	if theme_key!=card.theme:
		theme_key=card.theme
		toy.reset()
		toy.accent=theme[1]
		toy.second=theme[2]
		toy.binding=Island.TURF[theme[0]][2]
		toy._dais(Island.FOCUS,theme[3],1.0,true)
		toy.mount(port)
	if deck_key!=card.id:
		deck_key=card.id
		floor_model.floor_plate(card.size,theme[1],theme[2])
		floor_model.mount(port)

func load_site(state,look:int=Lens.TILT,slice:int=-1) -> void:
	turn_time=0.0
	seat_time=0.0
	layer=slice
	lens.setup(state.card.size,look,state.side)
	live.setup(state.card.size,look,state.side)
	_station(state.card)
	visual_stamp.clear()
	refresh(state,false)

func refresh(state,motion:bool,hot:int=-1) -> void:
	var key:=[state.card.id,state.mark,layer]
	if key==visual_stamp:return
	visual_stamp=key
	_count_layer(state)
	seat_time=SEAT_TIME if motion and hot>=0 else 0.0
	if port!=null:
		bricks.assemble(state.card,state.stack,layer,hot)
		bricks.mount(port)
	_paint()

# 单层展平时，三维积木与点数用相同的垂直偏移。格子仍记录原塔中的积木编号，
# 从不同方向数过一块，再从顶上看同一块，珠子和次序都不会丢。
func _count_layer(state) -> void:
	count_grid=[]
	count_positions.clear()
	if state.card.mode!=C.COUNT:return
	if layer<0:count_grid=state.cells
	else:
		count_grid.resize(B.CELLS)
		count_grid.fill(-1)
		for i in state.stack.size():
			var part:Array=state.stack[i]
			if part[2]==layer:count_grid[B.index(Vector3i(part[1],0,part[3]))]=i
	_count_spots()

func _count_spots() -> void:
	count_positions.clear()
	for pos in count_grid.size():
		var id:int=count_grid[pos]
		if id<0:continue
		var spot:=lens.project(Vector3(B.point(pos))+Vector3.ONE*.5)
		if lens.hit(spot,count_grid).id==id:count_positions[id]=spot

func count_pick(p:Vector2) -> int:
	var hit:=lens.hit(p,count_grid)
	if hit.id>=0:return hit.id
	var nearest:=-1
	var gap:=clampf(.38*lens.unit,27,51)
	for i in count_positions:
		var d:=p.distance_to(count_positions[i])
		if d<gap:
			nearest=i
			gap=d
	return nearest

func orbit(look:int,side:int,motion:bool) -> void:
	# 短途旋转，方向跨过 0 度时仍沿最近的弧线前进。
	spin_start=live.spin
	pitch_start=live.pitch
	lens.setup(lens.size,look,side)
	_count_spots()
	spin_end=spin_start+wrapf(lens.spin-spin_start,-PI,PI)
	live.setup(lens.size,look,side)
	var changed:=absf(pitch_start-lens.pitch)>.001 or absf(spin_start-spin_end)>.001
	turn_time=ORBIT_TIME if motion and changed else 0.0
	_paint()

func _paint() -> void:
	if turn_time>0:
		var t:=smoothstep(0.0,1.0,1.0-turn_time/ORBIT_TIME)
		live.orient(lerpf(spin_start,spin_end,t),lerpf(pitch_start,lens.pitch,t))
	else:live.orient(lens.spin,lens.pitch)
	requests+=1
	cache_time=0
	if port==null:return
	eye.transform=live.pose()
	eye.size=Lens.PORT.size.y*100.0/live.unit
	# 同岛展品作为主题小玩具固定在观察台边，不参与积木投影、挡格或计数。
	var axes:Basis=live.basis*Island.FACE.inverse()
	toy._base.transform=Transform3D(axes.scaled(Vector3.ONE*(48.0/live.unit)),live.plane(STAND,6.1)*100.0)
	bricks.seat(1.0-seat_time/SEAT_TIME)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE

func still() -> bool:return turn_time<=0 and seat_time<=0

func settle() -> void:
	if still():return
	turn_time=0
	seat_time=0
	_paint()

func tick(dt:float,motion:bool) -> void:
	if still():return
	if not motion:
		settle()
		return
	var last_seat:=seat_time
	var last_turn:=turn_time
	seat_time=maxf(0,seat_time-dt)
	turn_time=maxf(0,turn_time-dt)
	cache_time+=dt
	if cache_time>=STEP or (last_seat>0 and seat_time==0) or (last_turn>0 and turn_time==0):_paint()

func draw(host) -> void:
	if port!=null:host.draw_texture_rect(port.get_texture(),Lens.PORT,false)

func release() -> void:
	if port==null:return
	for model in [floor_model,bricks,toy]:model.reset()
	if is_instance_valid(port):port.queue_free()
	port=null
	eye=null
	floor_model=null
	bricks=null
	toy=null
