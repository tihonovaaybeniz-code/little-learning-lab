extends RefCounted
## 寻宝队只创建一个局部透明视口。旋转或手持玩具时优先响应触控，静止后只更新有动作的帧。
const Stage:=preload("res://english/outing/stage.gd")
const Orbit:=preload("res://english/outing/orbit.gd")
const Hud:=preload("res://english/outing/hud.gd")
var stage:=Stage.new()
var hud:=Hud.new()
var port:SubViewport
var lens:Camera3D
var texture:Texture2D
var elapsed:=0.0

func _attach(canvas) -> void:
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	var screen:=DisplayServer.window_get_size()
	var density:=minf(float(screen.x)/1280.0,float(screen.y)/720.0)
	port.size=Vector2i(Orbit.SIZE*(1.5 if density>=1.78 else 1.25 if density>1.29 else 1.0))
	canvas.add_child(port)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.size=Orbit.SIZE.y
	lens.near=92
	lens.far=2310
	lens.transform=Transform3D(Orbit.CAMERA,Orbit.VIEW*1150)
	port.add_child(lens)
	lens.current=true
	texture=port.get_texture()

func build(g) -> void:
	if port==null:_attach(g)
	stage.compose(g)
	stage.mount(port)
	stage.pose_now(g)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE
	elapsed=0

func tick(g,dt:float) -> void:
	elapsed+=dt
	var direct:bool=g.gesture.held or g.orbit.turning or g.age<1.2
	if elapsed<(0.014 if direct else 0.039):return
	elapsed=0
	if stage.pose_now(g):port.render_target_update_mode=SubViewport.UPDATE_ONCE

func dispose() -> void:
	stage.reset()
	texture=null
	if is_instance_valid(port):port.queue_free()
	port=null
	lens=null

func paint(g) -> void:
	if texture==null:return
	hud.underlay(g)
	g.draw_texture_rect(texture,Orbit.AREA,false)
	hud.controls(g)
