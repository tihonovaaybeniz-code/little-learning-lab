extends RefCounted
## 整座舞台只创建一个透明三维窗口。换景保留窗口和基础模具，静止时停止提交。
const Rig=preload("res://english/coach/rig.gd")
const Plan=Rig.Plan
const Hud=preload("res://english/coach/hud.gd")
var stage:=Rig.new()
var hud:=Hud.new()
var port:SubViewport
var texture:Texture2D
var key:=[]
var asleep:=false
var elapsed:=0.0

func _attach(g) -> void:
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	var device:=DisplayServer.window_get_size()
	var scale:=minf(device.x/1280.0,device.y/720.0)
	port.size=Vector2i(Plan.AREA.size*(1.2 if scale>=1.5 else 1.0))
	g.add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Plan.AREA.size.y
	camera.near=50
	camera.far=2950
	camera.transform=Transform3D(Plan.CAMERA,Plan.CAMERA.z*1480.0)
	port.add_child(camera)
	camera.current=true
	texture=port.get_texture()

func build(g) -> void:
	if port==null:_attach(g)
	var signature:=[g.m.world,g.m.number,g.m.staged()]
	if key!=signature:
		key=signature
		stage.prepare(g.m,g.plan)
		stage.mount(port)
		stage.pose_now(g)
		port.render_target_update_mode=SubViewport.UPDATE_ONCE
	wake(g)

func wake(g) -> void:
	asleep=false
	elapsed=0
	if port!=null and stage.pose_now(g):port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(g,dt:float) -> void:
	if asleep:return
	elapsed+=dt
	if elapsed<(.015 if g.hand.key!="" or g.age<.86 else .032):return
	elapsed=0
	if stage.pose_now(g):
		port.render_target_update_mode=SubViewport.UPDATE_ONCE
		g.queue_redraw()
	elif g.hand.key=="" and (not g.motion or (g.age>1.5 and not g.show_glove() and g.speech.role<0)):
		asleep=true

func paint(g) -> void:
	if texture==null:return
	g.draw_texture_rect(texture,Plan.AREA,false)
	hud.paint(g)

func dispose() -> void:
	stage.reset()
	texture=null
	if is_instance_valid(port):port.queue_free()
	port=null
