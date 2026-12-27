extends RefCounted
## 只开一块透明视口。岸台、托盘、小车、左右桥翼各自合批，保留共享模具。
## 快速反复换板只重做变化的一翼，手指按压、放下桥板和过车只更新已有变换。
const Layout=preload("res://math/duet/layout.gd")
const Bridge=preload("res://math/duet/bridge.gd")
const Mech=preload("res://math/duet/mechanism.gd")
const Banks=preload("res://math/duet/banks.gd")
const Wing=preload("res://math/duet/wing.gd")
const Tray=preload("res://math/duet/tray.gd")
const Cart=preload("res://math/duet/cart.gd")
const PERIOD:=1.0/30.0
var port:SubViewport
var lens:Camera3D
var banks:=Banks.new()
var tray:=Tray.new()
var cart:=Cart.new()
var wings:=[Wing.new(),Wing.new()]
var form:={}
var run:Bridge
var key:=[]
var tray_key:=[]
var masks:=[{},{}]
var placements:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var offset:=[Vector3.ZERO,Vector3.ZERO]
var before:=[Vector3.ZERO,Vector3.ZERO]
var extent:=[1.0,1.0]
var stretch:=[1.0,1.0]
var arm:=[0.0,0.0]
var twist:=[0.0,0.0]
var lifts:=[0.0,0.0]
var spring:=[0.0,0.0]
var lean:=0.0
var lean_at:=0.0
var dial:=0.0
var data:={}
var hand:={}
var elapsed:=0.0
var ring:=1.0
var greet:=1.0
var wake:=0.0
var clock:=0.0
var requests:=0
var motion:=true

func setup(host:Node) -> void:
	for layer in [banks,tray,cart,wings[0],wings[1]]:layer._molds=form
	# 数据回放不挂载真实视口，机关采样和判定路径保持一致。
	if not host.is_inside_tree():return
	port=SubViewport.new()
	port.size=Layout.PIXELS
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(port)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.size=Layout.PORT.size.y
	lens.near=40
	lens.far=3000
	port.add_child(lens)
	lens.transform=Layout.camera()
	lens.current=true

func show(state:Bridge,animated:bool) -> void:
	motion=animated
	run=state
	hand={}
	var here:=[run.card.world,run.card.page]
	if here!=key:
		key=here
		for w in wings:
			w.reset()
			w.stamp=[]
		if port!=null:
			banks.make(run)
			banks.mount(port)
	masks=[{},{}]
	arm=[0.0,0.0]
	twist=[0.0,0.0]
	ring=1.0
	greet=1.0
	refresh(true)

func refresh(immediate:bool=false) -> void:
	var skin:=[run.card.world,run.card.page,run.paints.duplicate(),run.decor.duplicate()]
	if port!=null and skin!=tray_key:
		tray_key=skin
		tray.make(run)
		tray.mount(port)
	if port!=null and cart.pilot!=run.driver:
		cart.make(run.driver)
		cart.mount(port)
	for side in 2:
		var old:Dictionary=masks[side]
		var next:=Mech.wing(run,side)
		var body=wings[side]
		masks[side]=next
		var fresh:bool=not next.is_empty() and (old.is_empty() or old.slot!=next.slot)
		if next.is_empty():
			if not body.stamp.is_empty():
				body.reset()
				body.stamp=[]
		elif port!=null and next.stamp!=body.stamp:
			body.make(run,next)
			body.mount(port)
		before[side]=next.offset+Vector3.UP*12.0 if fresh else offset[side]
		stretch[side]=.09 if fresh else extent[side]
		spring[side]=lifts[side]
		twist[side]=arm[side]
	lean_at=lean
	dial=0
	if run.card.world==Bridge.Plans.SCALES and not run.free_build():
		dial=clampf(.057*(run.card.meter(0,run.pick[0])-run.card.meter(1,run.pick[1])),-.155,.155)
	elapsed=1.0 if immediate or not motion else 0.0
	wake=maxf(.4,wake) if motion else 0.0
	_snapshot()

func press(pressed:Dictionary) -> void:
	hand=pressed.duplicate()
	if run!=null:_snapshot()

func strike() -> void:
	ring=0.0 if motion else 1.0
	wake=maxf(.61,wake) if motion else 0.0
	_snapshot()

func wave() -> void:
	if not motion:return
	greet=0
	wake=maxf(wake,.68)
	_snapshot()

func settled() -> bool:
	return wake<=0.0 and (run==null or run.rolling<0)

func _sample_side(side:int,u:float) -> void:
	var info:Dictionary=masks[side]
	var lock:bool=run.latch[side]
	var high:=0.0
	if not info.is_empty():
		var t:=u
		if info.over and stretch[side]<.1:t=Mech.unit((u-.50)*2)
		var slide:=Mech.unit(u*2.0) if info.over else u
		offset[side]=before[side].lerp(info.offset,slide)
		extent[side]=lerpf(stretch[side],1,t)
		high=info.rise
		placements[side]=Mech.pose(info,offset[side],extent[side],lerpf(spring[side],high,u))
		wings[side].place(placements[side])
	else:
		offset[side]=Vector3.ZERO
		extent[side]=1.0
	arm[side]=lerpf(twist[side],1.53*PI if lock else 0.0,u)
	lifts[side]=lerpf(spring[side],high,u)

func _snapshot() -> void:
	requests+=1
	clock=0
	var u:=Mech.unit(elapsed/.345)
	lean=lerpf(lean_at,dial,u)
	for side in 2:_sample_side(side,u)
	data=Mech.sample(run)
	if port==null:return
	var beat:=sin(data.t*TAU*4.0) if motion and data.moving else 0.0
	banks.set_pose(run,data,beat,lifts,lean)
	tray.set_pose(run,hand,arm,ring)
	var nod:=sin(greet*TAU)*sin(greet*PI)*3.21 if greet<1 else 0.0
	cart.set_pose(data,beat+nod)
	for side in 2:
		if not masks[side].is_empty():wings[side].pulse(data.body.origin.x,motion and data.moving)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(dt:float,animated:bool) -> bool:
	var changed:=motion!=animated
	if not changed and settled():return false
	motion=animated
	clock+=dt
	elapsed=elapsed+dt if motion else 1.0
	wake=maxf(0,wake-dt) if motion else 0
	ring=minf(1,ring+dt/.59) if motion else 1
	greet=minf(1,greet+dt/.66) if motion else 1
	if changed or settled() or clock>=PERIOD:
		_snapshot()
		return true
	return false

func draw(view) -> void:
	if port==null:return
	view.draw_texture_rect(port.get_texture(),Layout.PORT,false)
	for label in tray.numeral:
		var pos:Vector2=label[1]+Vector2.DOWN*Tray.depth(label[0],hand,run)
		view.label(label[2],pos,label[3],view.ink,label[4])
	for side in 2:
		if masks[side].is_empty() or extent[side]<.92:continue
		for item in wings[side].numerals:
			var p:=Tray.screen(placements[side]*item[0])
			view.label(item[1],p,27,view.ink,36)

func release() -> void:
	for layer in [banks,tray,cart,wings[0],wings[1]]:layer.reset()
	if is_instance_valid(port):port.queue_free()
	port=null
	lens=null
	form.clear()
	run=null
