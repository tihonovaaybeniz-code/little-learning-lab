extends RefCounted
## 舞台只有一个透明窗口。按下、换货、表演唤醒它，最后一帧稳定后不再请求渲染。
const Layout=preload("res://english/duet/layout.gd")
const Stage=preload("res://english/duet/stage.gd")
const Hud=preload("res://english/duet/hud.gd")
const Scene=Layout.Scene
var stage:=Stage.new()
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
	var display:=DisplayServer.window_get_size()
	var scale:=minf(display.x/1280.0,display.y/720.0)
	port.size=Vector2i(Layout.AREA.size*(1.2 if scale>=1.5 else 1.0))
	g.add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Layout.AREA.size.y
	camera.near=50
	camera.far=2950
	camera.transform=Transform3D(Layout.CAMERA,Layout.VIEW*1480)
	port.add_child(camera)
	camera.current=true
	texture=port.get_texture()

func build(g) -> void:
	if port==null:_attach(g)
	var token:=Stage.signature(g.m)
	if token!=key:
		key=token
		stage.prepare(g.m)
		stage.mount(port)
		stage.pose_now(g)
		port.render_target_update_mode=SubViewport.UPDATE_ONCE
	asleep=false
	elapsed=0.0

func wake(g) -> void:
	asleep=false
	if port!=null and stage.pose_now(g):port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(g,dt:float) -> void:
	if asleep:return
	elapsed+=dt
	if elapsed<(.014 if g.hands.busy() or g.age<.62 else .032):return
	elapsed=0.0
	if stage.pose_now(g):port.render_target_update_mode=SubViewport.UPDATE_ONCE
	elif not g.hands.busy() and (not g.motion or (not g.speech.active and g.age>1.5 and g.play_age>2.0)):asleep=true

func paint(g) -> void:
	if texture==null:return
	g.draw_texture_rect(texture,Layout.AREA,false)
	hud.paint(g)

func dispose() -> void:
	stage.reset()
	texture=null
	if is_instance_valid(port):port.queue_free()
	port=null
