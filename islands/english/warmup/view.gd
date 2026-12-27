extends RefCounted
## 单个透明视口承载整座玩具台。描线只画纸面，静止时沿用上一次的三维结果。
const Stage=preload("res://english/warmup/stage.gd")
const Layout=Stage.Layout
var stage:=Stage.new()
var port:SubViewport
var texture:Texture2D
var active:=-1
var elapsed:=0.0
var moving:=false

func _attach(canvas) -> void:
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	port.size=Vector2i(Layout.AREA.size)
	canvas.add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Layout.AREA.size.y
	camera.near=50
	camera.far=2800
	camera.transform=Transform3D(Layout.CAMERA,Layout.CAMERA.z*1400)
	port.add_child(camera)
	camera.current=true
	texture=port.get_texture()

func build(g) -> void:
	if port==null and DisplayServer.get_name()!="headless":_attach(g)
	if active!=g.book.active:
		active=g.book.active
		stage.build(g.book)
		if port!=null:stage.mount(port)
		if port!=null:port.render_target_update_mode=SubViewport.UPDATE_ONCE
	wake(g)

func wake(g) -> void:
	elapsed=0
	if stage.update(g) and port!=null:port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(g,dt:float) -> void:
	var direct:bool=g.stamp_age<.7 or g.post_age<1.2 or g.toy_age<1.2 or g.return_age<.35
	var animate:bool=g.motion and (direct or g.welcome_age<.95 or g.stamp_age<3.25)
	if not animate and not moving:return
	elapsed+=dt
	if animate and elapsed<(.015 if direct else .032):return
	moving=animate
	wake(g)

func paint(g) -> void:
	if texture!=null:g.draw_texture_rect(texture,Layout.AREA,false)

func dispose() -> void:
	stage.wipe()
	active=-1
	texture=null
	if is_instance_valid(port):port.queue_free()
	port=null
