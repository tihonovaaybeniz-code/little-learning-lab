extends RefCounted
## 一张有限分辨率的透明视口。静止后连关节运算一起暂停，下一次触摸、切换或演出立即唤醒。
## 二维静态阴影、中区词牌站牌、底栏与顶栏复用预乘透明纸片按状态更新；活动车牌与示范星点留在轻量实时画布。
const Stage=preload("res://english/voyage/stage.gd")
const Layout=preload("res://english/voyage/layout.gd")
const Hud=preload("res://english/voyage/hud.gd")
const Sheet=preload("res://english/voyage/sheet.gd")

class LiveCanvas extends "res://common/surface.gd":
	var pencil:Callable
	func _draw() -> void:
		if pencil.is_valid():pencil.call(self)

var stage:=Stage.new()
var hud:=Hud.new()
var port:SubViewport
var lens:Camera3D
var texture:Texture2D
var shadow_sheet:Sheet
var stage_sheet:Sheet
var footer_sheet:Sheet
var header_sheet:Sheet
var tickets_live:LiveCanvas
var overlay:LiveCanvas
var tickets_key:=[]
var overlay_key:=[]
var host_ref
var elapsed:=0.0
var sleeping:=false
var previous_hold:=false
var previous_motion:=true
var signature:=[]

func _attach(canvas) -> void:
	host_ref=canvas
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	var screen:=DisplayServer.window_get_size()
	var ratio:=minf(float(screen.x)/1280,float(screen.y)/720)
	port.size=Vector2i(Layout.AREA.size*(1.2 if ratio>=1.4 else 1.0))
	canvas.add_child(port)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.size=Layout.AREA.size.y
	lens.near=50
	lens.far=2960
	lens.transform=Transform3D(Layout.CAMERA,Layout.VIEW*1550)
	port.add_child(lens)
	lens.current=true
	texture=port.get_texture()
	# 按严格前后遮挡挂载：底层阴影（在三维视口之下，1x 封顶线性放大省 75% 显存）→ 主节点三维纹理 → 移动车牌 → 中区/底栏/顶栏纸片 → 实时示范星点层。
	shadow_sheet=Sheet.new()
	shadow_sheet.max_scale=1.0001
	shadow_sheet.show_behind_parent=true
	shadow_sheet.install(canvas,Hud.SHADOW_BOX,hud.shadow)
	tickets_live=LiveCanvas.new()
	tickets_live.visible=false
	tickets_live.pencil=func(c):
		if is_instance_valid(canvas) and not canvas.disposed:hud.paint_moving_tickets(c,canvas,stage)
	canvas.add_child(tickets_live)
	stage_sheet=Sheet.new()
	stage_sheet.install(canvas,Hud.STAGE_BOX,func(c):
		if is_instance_valid(canvas) and not canvas.disposed:hud.paint_stage(c,canvas,stage))
	footer_sheet=Sheet.new()
	footer_sheet.install(canvas,Hud.FOOTER_BOX,func(c):
		if is_instance_valid(canvas) and not canvas.disposed:hud.paint_footer(c,canvas,stage))
	header_sheet=Sheet.new()
	header_sheet.install(canvas,Hud.HEADER_BOX,func(c):
		if is_instance_valid(canvas) and not canvas.disposed:hud.paint_header(c,canvas))
	overlay=LiveCanvas.new()
	overlay.visible=false
	overlay.pencil=func(c):
		if is_instance_valid(canvas) and not canvas.disposed:hud.paint_live(c,canvas,stage)
	canvas.add_child(overlay)
	if not canvas.visibility_changed.is_connected(_on_visibility):
		canvas.visibility_changed.connect(_on_visibility)

func _on_visibility() -> void:
	if host_ref==null or not is_instance_valid(host_ref) or host_ref.disposed:return
	if host_ref.is_visible_in_tree():wake(host_ref)
	else:
		tickets_key=[]
		overlay_key=[]
		if tickets_live!=null:tickets_live.visible=false
		if overlay!=null:overlay.visible=false

func sync(g) -> void:
	if shadow_sheet==null or g.disposed:return
	if not g.is_visible_in_tree():return
	shadow_sheet.sync(hud.shadow_key(g))
	stage_sheet.sync(hud.stage_key(g,stage))
	footer_sheet.sync(hud.footer_key(g,stage))
	header_sheet.sync(hud.header_key(g))
	var next_tickets:=hud.moving_tickets_key(g,stage)
	if next_tickets.is_empty():
		tickets_key=[]
		tickets_live.visible=false
	else:
		if not tickets_live.visible or tickets_key!=next_tickets:
			tickets_key=next_tickets
			tickets_live.visible=true
			tickets_live.queue_redraw()
	var next_live:=hud.live_key(g,stage)
	if next_live.is_empty():
		overlay_key=[]
		overlay.visible=false
	else:
		if not overlay.visible or overlay_key!=next_live:
			overlay_key=next_live
			overlay.visible=true
			overlay.queue_redraw()

func wake(g) -> void:
	if port!=null and g.is_visible_in_tree():port.render_target_update_mode=SubViewport.UPDATE_ONCE
	tickets_key=[]
	overlay_key=[]
	for item in [shadow_sheet,stage_sheet,footer_sheet,header_sheet]:
		if item!=null:item.last=[]
	sync(g)

func build(g) -> void:
	if port==null:_attach(g)
	var r=g.trip
	var key:=[r.page,r.station,r.phase,r.letters,r.toys,r.seats,r.rack,r.record.blocks,r.record.toys,r.coat,r.record.rides]
	if signature!=key:
		signature=key.duplicate(true)
		stage.prepare(g)
		stage.mount(port)
	else:stage.built_at=g.clock
	stage.pose_now(g)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE
	elapsed=0
	sleeping=false
	sync(g)

func tick(g,dt:float) -> void:
	var direct:bool=g.hand.held or previous_hold!=g.hand.held or previous_motion!=g.motion or g.age<2.52
	var performing:bool=g.trip.page=="show" and not g.show_paused and not g.show_done
	if not sleeping or direct or performing:
		elapsed+=dt
		if elapsed>=(0.014 if direct else .038):
			previous_hold=g.hand.held
			previous_motion=g.motion
			elapsed=0
			if stage.pose_now(g):port.render_target_update_mode=SubViewport.UPDATE_ONCE
			elif not direct and not performing and (not g.motion or stage.curtain_age>4.3):sleeping=true
	sync(g)

func paint(g) -> void:
	if texture==null:return
	if shadow_sheet!=null:
		g.draw_texture_rect(texture,Layout.AREA,false)
		return
	hud.shadow(g)
	g.draw_texture_rect(texture,Layout.AREA,false)
	hud.controls(g,stage)

func dispose() -> void:
	if host_ref!=null and is_instance_valid(host_ref) and host_ref.visibility_changed.is_connected(_on_visibility):
		host_ref.visibility_changed.disconnect(_on_visibility)
	host_ref=null
	stage.clear_parts()
	texture=null
	tickets_key=[]
	overlay_key=[]
	for item in [shadow_sheet,stage_sheet,footer_sheet,header_sheet]:
		if is_instance_valid(item):item.dispose()
	shadow_sheet=null
	stage_sheet=null
	footer_sheet=null
	header_sheet=null
	for layer in [tickets_live,overlay]:
		if is_instance_valid(layer):
			layer.visible=false
			layer.queue_free()
	tickets_live=null
	overlay=null
	if is_instance_valid(port):port.queue_free()
	port=null
	lens=null
