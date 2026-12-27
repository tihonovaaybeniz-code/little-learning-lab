extends RefCounted
## 只有真正进入游戏树时才创建立体视口。纯数值核验不分配渲染资源。
const Track=preload("res://math/marble/track.gd")
const Model=preload("res://math/marble/model.gd")
var model
var port:SubViewport
var elapsed:=0.0
var snapshot:=[]
var palette:=[]
var map_key:=""

func setup(view) -> void:
	if not view.is_inside_tree():return
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.msaa_3d=Viewport.MSAA_2X
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var window:=DisplayServer.window_get_size()
	var scale:=1.25 if minf(window.x/1280.0,window.y/720.0)>1.47 else 1.0
	# 取整后的视口高宽比与投影一致。半像素误差不会扩大到边缘触点。
	port.size=Vector2i(Track.RECT.size*scale)
	view.add_child(port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Track.RECT.size.y
	camera.near=110
	camera.far=2080
	camera.transform=Transform3D(Track.FACE,Track.VIEW*1080)
	port.add_child(camera)
	camera.current=true
	model=Model.new()

func sync(book) -> void:
	if model==null:return
	var key:String=book.current().id
	if map_key!=key or snapshot!=book.layout() or palette!=book.colors():
		map_key=key
		snapshot=book.layout().duplicate()
		palette=book.colors().duplicate()
		model.prepare(book.current(),snapshot,palette)
		model.attach(port)
	update({},0.0,false)

func update(plan:Dictionary,t:float,motion:bool,dt:float=0) -> void:
	if model==null:return
	elapsed+=dt
	if dt>0 and elapsed<1.0/30.0:return
	elapsed=0
	if model.position_at(plan,t,motion):port.render_target_update_mode=SubViewport.UPDATE_ONCE

func draw(view) -> void:
	if port!=null:view.draw_texture_rect(port.get_texture(),Track.RECT,false)

func release() -> void:
	if model!=null:model.reset()
	model=null
	if is_instance_valid(port):port.queue_free()
	port=null
