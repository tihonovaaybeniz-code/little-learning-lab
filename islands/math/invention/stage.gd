extends RefCounted
## 单一透明视口。底板、轮组、花株分批复用，静止停帧，只有手指、传动和落座才唤醒。
const Layout=preload("res://math/invention/layout.gd")
const Work=preload("res://math/invention/work.gd")
const Hands=preload("res://math/invention/hands.gd")
const Flow=preload("res://math/invention/flow.gd")
const Cabinet=preload("res://math/invention/cabinet.gd")
const Cogs=preload("res://math/invention/cogs.gd")
const Blossoms=preload("res://math/invention/blossoms.gd")
const FRAME_STEP:=1.0/30.0
var base:=Cabinet.new()
var cogs:=Cogs.new()
var garden:=Blossoms.new()
var port:SubViewport
var lens:Camera3D
var key:=-1
var previous:=[]
var flowers:=[]
var drop_at:=-1
var greet_at:=-1
var seat:=0.0
var greeting:=0.0
var elapsed:=0.0
var sample:={}
var requests:=0
var animated:=true

func setup(host:Node) -> void:
	for layer in [cogs,garden]:
		layer._molds=base._molds
		layer._clay=base._clay
		layer._shade=base._shade
	# 纯数据核对仍计算全部动作、动画时间和水滴，不创建图形帧缓冲。
	if not host.is_inside_tree():return
	port=SubViewport.new()
	port.size=Vector2i(Layout.PORT.size)
	port.transparent_bg=true
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(port)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.size=Layout.PORT.size.y
	lens.near=30
	lens.far=3000
	port.add_child(lens)
	lens.transform=Layout.camera()
	lens.current=true

func rebuild(run:Work,ui:Layout) -> void:
	var change:=key!=run.card.index
	if change:
		key=run.card.index
		rest()
		if port!=null:
			base.make(run,ui)
			base.mount(port)
	if change or previous!=run.slots:
		previous=run.slots.duplicate()
		if port!=null:
			cogs.make(run,ui)
			cogs.mount(port)
	if change or flowers!=run.flowers:
		flowers=run.flowers.duplicate()
		if port!=null:
			garden.make(run,ui)
			garden.mount(port)

func land(node:int) -> void:
	drop_at=node
	seat=.29

func greet(k:int) -> void:
	greet_at=k
	greeting=.57

func rest() -> void:
	drop_at=-1
	greet_at=-1
	seat=0.0
	greeting=0.0

func update(run:Work,ui:Layout,hands:Hands,flow:Flow,motion:bool) -> void:
	animated=motion
	if not motion:rest()
	requests+=1
	elapsed=0
	sample=flow.sample(run)
	if port==null:return
	var u:=seat/.29
	var lift:float=25.6*u*u
	var v:=greeting/.57
	var wiggle:=sin(v*TAU)*sin(v*PI)
	cogs.pose_at(run,ui,hands,sample,drop_at,lift)
	garden.pose_at(ui,sample,hands.id,wiggle,greet_at)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(dt:float,run:Work,ui:Layout,hands:Hands,flow:Flow,motion:bool) -> bool:
	var changed:=motion!=animated
	if not changed and not flow.active() and not sample.get("moving",false) and seat<=0 and greeting<=0:return false
	if not changed and flow.preview and hands.dragging:return false
	elapsed+=dt
	seat=maxf(0,seat-dt)
	greeting=maxf(0,greeting-dt)
	if not changed and elapsed<FRAME_STEP and (flow.active() or seat>0 or greeting>0):return false
	update(run,ui,hands,flow,motion)
	return true

func draw(canvas) -> void:
	if port!=null:canvas.draw_texture_rect(port.get_texture(),Layout.PORT,false)

func release() -> void:
	for layer in [base,cogs,garden]:layer.reset()
	if is_instance_valid(port):port.queue_free()
	port=null
	lens=null
	base._molds.clear()
	sample={}
