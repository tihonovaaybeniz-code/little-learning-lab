extends RefCounted
## 一张透明视口承载全台软陶。停下来后维持最后一帧，活动中的手指和滑车优先更新。
const Stage=preload("res://english/invention/stage.gd")
const Rack=Stage.Rack
var stage:=Stage.new()
var port:SubViewport
var texture:Texture2D
var signature:=[]
var elapsed:=0.0
var sleeping:=false

func _attach(canvas) -> void:
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	var screen:=DisplayServer.window_get_size()
	var ratio:=minf(screen.x/1280.0,screen.y/720.0)
	port.size=Vector2i(Rack.AREA.size*(1.125 if ratio>=1.5 else 1.0))
	canvas.add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Rack.AREA.size.y
	camera.near=50
	camera.far=2900
	camera.transform=Transform3D(Rack.CAMERA,Rack.CAMERA.z*1430)
	port.add_child(camera)
	camera.current=true
	texture=port.get_texture()

func build(g) -> void:
	if port==null and DisplayServer.get_name()!="headless":_attach(g)
	var q=g.book
	var key:=[q.data.page,q.ticket_id(),q.recipe_id()]
	if key!=signature:
		signature=key
		stage.build(q)
		if port!=null:stage.mount(port)
		stage.update(g)
		if port!=null:port.render_target_update_mode=SubViewport.UPDATE_ONCE
		elapsed=0
		sleeping=false
	else:wake(g)

func wake(g) -> void:
	sleeping=false
	elapsed=0
	if stage.update(g) and port!=null:port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(g,dt:float) -> void:
	if g.library:return
	var direct:bool=g.arm.busy or g.hand.drag or g.act_age<2 or g.slip_age<.41 or g.turn_age<.4
	if sleeping and not direct and g.speaker.is_empty() and stage.show_sample==g.sample():return
	elapsed+=dt
	if elapsed<(.014 if direct else .032):return
	wake(g)
	if not direct and g.speaker.is_empty() and g.hand.key.is_empty() and (not g.motion or (g.age>4.5 and g.flash_age>.54)):
		sleeping=true

func paint(g) -> void:
	if texture!=null:g.draw_texture_rect(texture,Rack.AREA,false)

func dispose() -> void:
	stage.wipe()
	signature.clear()
	texture=null
	if is_instance_valid(port):port.queue_free()
	port=null
