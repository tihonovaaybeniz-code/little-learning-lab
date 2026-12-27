extends RefCounted
## 同一透明视口在街区和大地图之间切换。静止时保留最后一帧，手势和行车时唤醒。
const Lane=preload("res://math/voyage/roadway.gd")
const Town=preload("res://math/voyage/town.gd")
const Bus=preload("res://math/voyage/bus.gd")
const Crowd=preload("res://math/voyage/crowd.gd")
const Transit=preload("res://math/voyage/transit.gd")
const RUN_STEP:=1.0/30.0
const REST_STEP:=1.0/16.0
var lens:=Lane.new()
var transit:=Transit.new()
var town
var coach
var people
var port:SubViewport
var eye:Camera3D
var phase:={}
var frame:={}
var spins:=[0.0,0.0,0.0,0.0]
var paint:=0
var atlas:=false
var road_id:=-1
var round_id:=-1
var active:=0.0
var time:=0.0
var clock:=0.0
var requests:=0
var motion:=true

func setup(host:Node) -> void:
	# 隔离核对只需坐标、动作与相机，不创建视口或图形帧缓冲。
	if not host.is_inside_tree():return
	port=SubViewport.new()
	port.size=Vector2i(Lane.PORT.size)
	port.transparent_bg=true
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(port)
	eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.near=36
	eye.far=3100
	port.add_child(eye)
	eye.current=true
	_models()

func _models() -> void:
	town=Town.new()
	coach=Bus.new()
	people=Crowd.new()
	# 三者继承同一套只读几何模具。车色、实例及变换仍独立，离开活动一起释放。
	coach._molds=town._molds
	people._molds=town._molds

func street(run,hue:int,animate:bool) -> void:
	transit.clear()
	motion=animate
	var changed:bool=atlas or road_id!=run.road.id or round_id!=run.road.round
	road_id=run.road.id
	round_id=run.road.round
	atlas=false
	lens.setup(run.road)
	if port!=null:
		eye.transform=lens.pose()
		eye.size=Lane.PORT.size.y/lens.unit
		if changed:
			town.build(lens)
			town.mount(port)
			people.make(lens)
			people.mount(port)
		if changed or paint!=hue:
			coach.make(run.road.capacity,hue)
			coach.mount(port)
	paint=hue
	spins.fill(0.0)
	park(run.car)
	wake(2.6)

func map(animate:bool) -> void:
	transit.clear()
	motion=animate
	atlas=true
	if port!=null:
		coach.reset()
		people.reset()
		town.map_model()
		town.mount(port)
		eye.transform=Transform3D(Town.FACE,Town.VIEW*1520)
		eye.size=Lane.PORT.size.y
	wake(3.4)
	_draw_once()

func repaint(hue:int) -> void:
	if paint==hue:return
	paint=hue
	if port!=null:
		coach.make(lens.road.capacity,hue)
		coach.mount(port)
	wake(1.8)
	_draw_once()

func begin(event:Dictionary,rewind:bool,movie:bool) -> void:
	transit.begin(lens,event,rewind,spins,movie)
	frame=event.from
	phase=transit.phase
	wake(1.2)
	_draw_once()

func park(state:Dictionary) -> void:
	if transit.busy():
		# 正常到达已取过终点，若途中挂起仍须采样完整终点。
		var final:=transit.phase if transit.elapsed>=transit.duration else transit.sample(transit.duration)
		spins=final.spins.duplicate()
		for i in 4:spins[i]=wrapf(spins[i],-PI,PI)
	transit.clear()
	frame=state
	phase=Lane.park(lens.stop(frame.at,frame.head),frame.head)
	phase.spins=spins
	phase.steering=[0.0,0.0,0.0,0.0]
	phase.seats=frame.seats
	phase.walking={}
	phase.bridge=1.0 if frame.open else 0.0
	phase.door=0.0
	wake(1.22)
	_draw_once()

func _draw_once() -> void:
	requests+=1
	clock=0
	if port==null:return
	var alive:=active>0 and motion
	if atlas:town.animate(time,0,alive)
	else:
		town.animate(time,phase.bridge,alive)
		coach.set_pose(phase)
		people.set_pose(phase,frame,transit.event,time,alive)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE

func wake(span:float) -> void:
	active=maxf(active,span) if motion else 0.0

func tick(dt:float,animate:bool) -> bool:
	var change:=motion!=animate
	motion=animate
	if change:
		active=0
		wake(1.2)
	var moving:=transit.busy()
	var was_active:=active>0
	if not moving and not was_active and not change:return false
	clock+=dt
	if motion:time+=dt
	if moving:
		wake(.9)
		var end:=transit.advance(dt,motion)
		phase=transit.phase
		# 到站在同一次游戏更新里紧接着调用 park，只提交最终的停车姿态。
		if not end and (clock>=RUN_STEP or change):_draw_once()
		return end
	active=maxf(0,active-dt)
	if change or clock>=REST_STEP or active<=0:
		# 送完所有乘客且街区没有随时间摆动的部件时，park 已提交完整静态场景。
		# 保留时间推进，下一次触摸、行驶或换色仍会按原时序唤醒。
		if not atlas and town!=null and frame.sent==lens.road.all and town.anim.is_empty() and town.lights.is_empty():
			clock=0
		else:_draw_once()
	return false

func still() -> bool:
	return active<=0 and not transit.busy()

func draw(view) -> void:
	if port!=null:view.draw_texture_rect(port.get_texture(),Lane.PORT,false)

func release() -> void:
	transit.clear()
	if port==null:return
	for item in [town,coach,people]:item.reset()
	if is_instance_valid(port):port.queue_free()
	port=null
	eye=null
	people=null
	coach=null
	town=null
