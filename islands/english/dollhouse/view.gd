extends RefCounted
## 透明视口只覆盖玩具屋。实体和命中共用相机坐标，字幕、手势提示沿用主游戏的大圆角控件。
## 3D 视口在静止/减动满 2 帧且 >=0.05s 后显式回落 UPDATE_DISABLED；
## 静态 2D 外框（顶栏、侧边圆钮与底部 8 房间卡）收入单 SubViewport 缓存并严格保持 6 层遮挡顺序。
const Board:=preload("res://english/dollhouse/board.gd")
const Props:=preload("res://english/props.gd")
const SoundObjects:=preload("res://english/sound_objects.gd")
const EXTENT:=Vector2(1152,568)
const AREA:=Rect2(Board.FOCUS-EXTENT*0.5,EXTENT)
const UI_AREA:=Rect2(8,96,1264,616)
const PORT_IDLE_SLEEP:=0.05
const PORT_IDLE_FRAMES:=2
const MAX_SCALE:=2.0001
const MAX_SIZE:=Vector2i(2560,1280)
const MAX_MISSES:=2

class UiCanvas:
	extends "res://common/surface.gd"
	const CORAL:=Color("f87065")
	const OCEAN:=Color("238fba")
	const JADE:=Color("19ac98")
	const GOLD:=Color("ffb63f")
	const GRAPE:=Color("9c74d6")
	const SNOW:=Color("fffdf5")
	const DARK:=Color("653931")
	const PALETTE:={"red":"ec5047","yellow":"ffdc35","blue":"3987ef","green":"54b75e","pink":"ff95ba","purple":"9960e0"}
	const NUMBERS:=["one","two","three","four","five"]
	const LOCATIONS:=["in","on","under","next","up","down"]
	var owner_layer
	var pencil:Callable

	func _draw() -> void:
		if owner_layer!=null:owner_layer.draws+=1
		if pencil.is_valid():pencil.call(self)

	func rect(center:Vector2,size:Vector2) -> Rect2:
		return Rect2(center-size*0.5,size)

	func oval(center:Vector2,radii:Vector2,color:Color) -> void:
		var r:=maxf(radii.x,radii.y)
		if r<=0:return
		draw_set_transform(center,0,radii/r)
		draw_circle(Vector2.ZERO,r,color,true,-1.0,true)
		draw_set_transform(Vector2.ZERO)

	func shadow(center:Vector2,size:float) -> void:
		oval(center,Vector2(size*0.45,size*0.075),Color("68364227"))
		oval(center+Vector2.DOWN*size*0.012,Vector2(size*0.32,size*0.052),Color("65332f20"))

	func bead(c:Vector2,radius:float,color:Color) -> void:
		draw_circle(c+Vector2.DOWN*radius*0.06,radius,Color.WHITE,true,-1,true)
		draw_circle(c,radius*0.96,color.darkened(0.22),true,-1,true)
		draw_circle(c-Vector2.DOWN*radius*0.075,radius*0.88,color,true,-1,true)
		oval(c+Vector2(-0.27,-0.45)*radius,Vector2(0.25,0.13)*radius,Color(1,1,1,0.68))
		draw_circle(c+Vector2(-0.55,-0.15)*radius,0.07*radius,Color.WHITE,true,-1,true)

	func shoe(key:String,c:Vector2,size:float) -> void:
		Props.draw(self,key,c,size,0.0)

	func thing(key:String,c:Vector2,size:float) -> void:
		if size<=0 or key.is_empty():return
		if key.length()==1:
			plate(rect(c,Vector2.ONE*(size*0.86)),SNOW,size*0.2,5,GOLD,3)
			label(key,c,int(size*0.7),OCEAN,size*0.77)
		elif key in NUMBERS:
			var n:int=NUMBERS.find(key)+1
			for i in n:
				var bottom:=i>=3
				var total:=n-3 if bottom else mini(3,n)
				var dx:float=(float(i%3)-(total-1)*0.5)*size*0.305
				var dy:float=(0.16 if bottom else -0.16)*size if n>3 else 0.0
				thing("shell",c+Vector2(dx,dy),size*(0.31 if n>=3 else 0.45))
		elif key in LOCATIONS:
			var offset:Vector2={"in":Vector2(0,-0.08),"on":Vector2(0,-0.27),"under":Vector2(0,0.29),
				"next":Vector2(0.31,0),"up":Vector2(0,-0.27),"down":Vector2(0,0.27)}[key]
			var shifted:=c+Vector2(-0.14 if key=="next" else 0.0,0)*size
			thing("box" if key=="in" else "crate",shifted,size*0.55)
			if key in ["up","down"]:
				pic("res://english/icons/"+key+".png",rect(c+Vector2(0.3,0)*size,Vector2.ONE*size*0.32))
				offset.y*=0.85
			thing("ball",c+offset*size,size*0.28)
		elif PALETTE.has(key):
			bead(c,size*0.39,Color(PALETTE[key]))
		elif key in SoundObjects.SPECIAL:
			SoundObjects.draw(self,key,c,size)
		elif key in ["socks","shoes"]:
			for side in [-1,1]:shoe(key,c+Vector2(side*0.19,side*0.10)*size,size*0.64)
		elif key=="fruit":
			thing("basket",c+Vector2.DOWN*size*0.08,size)
			for j in 3:thing(["apple","banana","pear"][j],c+Vector2((j-1)*0.23,-0.15)*size,size*0.38)
		elif key=="table":
			var width:=size*0.84
			for side in [-1,1]:
				plate(rect(c+Vector2(side*width*0.34,size*0.09),Vector2(width*0.12,size*0.54)),Color("c4763a"),size*0.06,2,Color.WHITE,1)
			plate(rect(c-Vector2.DOWN*size*0.14,Vector2(width,size*0.29)),Color("f9b864"),size*0.12,4,Color.WHITE,2)
		elif key=="bye":
			Props.draw_bye(self,c,size,0.0)
		elif Props.has_prop(key):
			Props.draw(self,key,c,size,0.0)
		else:
			pic("res://english/icons/"+key+".png",rect(c,Vector2.ONE*size))

class UiLayer:
	extends Node2D
	var host:Node2D
	var owner_ref:WeakRef
	var draw_cb:Callable
	var sheet:SubViewport
	var page:UiCanvas
	var texture:Texture2D
	var dest_rect:=UI_AREA
	var screen:=Transform2D.IDENTITY
	var last:Array=[]
	var stale:=true
	var draws:=0
	var rebuilds:=0
	var _armed:=false
	var _armed_draw:=-1
	var _armed_misses:=0
	var _drawn:=false
	var _fallback:=false
	var _paused:=false
	var _disposed:=false
	var _vp:Viewport

	static func layout_box(rect:Rect2,tx:Transform2D) -> Dictionary:
		if rect.size.x<=0.0 or rect.size.y<=0.0 or not rect.position.is_finite() or not rect.size.is_finite():
			return {}
		if not tx.origin.is_finite() or not tx.x.is_finite() or not tx.y.is_finite():return {}
		# 旋转、错切、镜像、零/负缩放或超过 2x 倍率时自动卸载缓存，无缝回退原生矢量绘制。
		if absf(tx.x.y)>0.0001 or absf(tx.y.x)>0.0001 or minf(tx.x.x,tx.y.y)<=0.0:return {}
		var raw:=Vector2(tx.x.x,tx.y.y)
		if maxf(raw.x,raw.y)>MAX_SCALE:return {}
		var start:=(tx*rect.position).floor()
		var span:=(tx*rect.end).ceil()-start
		var offset:=tx.origin-start
		if span.x<2.0 or span.y<2.0 or span.x>MAX_SIZE.x or span.y>MAX_SIZE.y:return {}
		return {"box":Rect2(start,span),"scale":raw,"offset":offset}

	func install(game_node:Node2D,owner_view,draw_static:Callable) -> void:
		host=game_node
		owner_ref=weakref(owner_view)
		draw_cb=draw_static
		host.add_child(self)
		if not host.visibility_changed.is_connected(_on_visibility):
			host.visibility_changed.connect(_on_visibility)
		_vp=host.get_viewport()
		if is_instance_valid(_vp) and not _vp.size_changed.is_connected(_resize):
			_vp.size_changed.connect(_resize)
		_resize()

	func _screen_tx() -> Transform2D:
		if not is_instance_valid(host) or not host.is_inside_tree():
			return Transform2D(Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
		return host.get_screen_transform()

	func _resize() -> void:
		if _disposed or not is_inside_tree() or is_queued_for_deletion():return
		screen=_screen_tx()
		var info:=layout_box(UI_AREA,screen)
		if info.is_empty():
			_drop_sheet()
			return
		var box:Rect2=info.box
		if sheet==null:
			sheet=SubViewport.new()
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
			sheet.transparent_bg=true
			sheet.disable_3d=true
			sheet.gui_disable_input=true
			add_child(sheet)
			page=UiCanvas.new()
			page.owner_layer=self
			page.pencil=draw_cb
			sheet.add_child(page)
			texture=sheet.get_texture()
		var target_size:=Vector2i(box.size)
		if sheet.size!=target_size:
			sheet.size=target_size
			_drawn=false
		page.scale=info.scale
		page.position=info.offset
		dest_rect=Rect2(-info.offset/info.scale,Vector2(target_size)/info.scale)
		_fallback=false
		if last.is_empty():stale=true
		else:refresh()

	func _drop_sheet() -> void:
		_disarm()
		if page!=null and is_instance_valid(page):
			page.pencil=Callable()
			page.owner_layer=null
		if is_instance_valid(sheet):
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
			sheet.free()
		sheet=null
		page=null
		texture=null
		_drawn=false
		stale=true

	func _disconnect_post_draw() -> void:
		if RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
			RenderingServer.frame_post_draw.disconnect(_on_frame_post_draw)

	func _disarm() -> void:
		_armed=false
		_armed_draw=-1
		_armed_misses=0
		_disconnect_post_draw()
		if is_instance_valid(sheet):
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED

	func is_cached() -> bool:
		return not _disposed and not _fallback and not _paused and is_instance_valid(sheet) and texture!=null

	func is_dormant() -> bool:
		return not _armed and (not is_instance_valid(sheet) or sheet.render_target_update_mode==SubViewport.UPDATE_DISABLED)

	func memory_bytes() -> int:
		if not is_instance_valid(sheet):return 0
		return sheet.size.x*sheet.size.y*4

	func settle() -> void:
		if _armed and is_instance_valid(sheet) and _armed_draw>=0 and draws>_armed_draw:
			_drawn=true
			_fallback=false
			_disarm()

	func _arm() -> void:
		if _disposed or _paused or not is_instance_valid(sheet) or not is_instance_valid(page):return
		if not is_instance_valid(host) or not host.is_visible_in_tree():
			stale=true
			_disarm()
			return
		stale=false
		_armed=true
		_armed_draw=draws
		_armed_misses=0
		_fallback=false
		rebuilds+=1
		sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
		if not RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
			RenderingServer.frame_post_draw.connect(_on_frame_post_draw)
		page.queue_redraw()

	func _on_frame_post_draw() -> void:
		if not _armed or _disposed or not is_instance_valid(sheet):
			_disarm()
			return
		if draws>_armed_draw:
			_drawn=true
			_fallback=false
			_disarm()
			return
		_armed_misses+=1
		if _armed_misses<MAX_MISSES and not _paused and is_instance_valid(host) and host.is_visible_in_tree():
			sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
			if is_instance_valid(page):page.queue_redraw()
			return
		_disarm()
		_drawn=false
		_fallback=true

	func invalidate() -> void:
		_drawn=false
		_fallback=false
		refresh()

	func refresh() -> void:
		stale=true
		if not _disposed and not _paused and not last.is_empty() and is_instance_valid(sheet) and is_instance_valid(host) and host.is_visible_in_tree():
			_arm()

	func sync(next_key:Array) -> bool:
		if _disposed or _paused or not is_inside_tree():return false
		if not is_instance_valid(host) or not host.is_visible_in_tree():return false
		settle()
		var tx:=_screen_tx()
		if tx!=screen:_resize()
		if not is_instance_valid(sheet) or texture==null:return false
		if last!=next_key or stale:
			last=next_key.duplicate(true)
			_arm()
		elif not _armed and not _fallback and not _drawn:
			_arm()
		if _fallback:return false
		# 首次或后台重建尚未完成真实 _draw() 时回退直绘该唯一一帧，避免离屏纹理首帧空白闪烁。
		return _drawn

	func _on_visibility() -> void:
		if _disposed or not is_instance_valid(host):return
		if not host.is_visible_in_tree():
			if _armed:
				stale=true
				last.clear()
			_disarm()
			return
		if not _paused and (stale or not _drawn or _fallback):
			if sheet==null:_resize()
			refresh()

	func _notification(what:int) -> void:
		if _disposed:return
		var view=owner_ref.get_ref() if owner_ref!=null else null
		match what:
			NOTIFICATION_APPLICATION_PAUSED:
				_paused=true
				_disarm()
				_drawn=false
				_fallback=false
				stale=true
				if view!=null:view._on_app_paused()
			NOTIFICATION_APPLICATION_FOCUS_OUT:
				_paused=true
				_disarm()
				stale=true
			NOTIFICATION_APPLICATION_RESUMED:
				_paused=false
				_disarm()
				_drawn=false
				_fallback=false
				stale=true
				if view!=null:view._on_app_resumed()
				if is_inside_tree() and is_instance_valid(host) and host.is_visible_in_tree():
					if sheet==null:_resize()
					refresh()
			NOTIFICATION_WM_WINDOW_FOCUS_IN:
				_paused=false
				_fallback=false
				stale=true
				if view!=null:view._on_app_resumed()
				if is_inside_tree() and is_instance_valid(host) and host.is_visible_in_tree():
					if sheet==null:_resize()
					refresh()
			NOTIFICATION_WM_SIZE_CHANGED:
				_resize()

	func _disconnect_signals() -> void:
		_disconnect_post_draw()
		if is_instance_valid(host) and host.visibility_changed.is_connected(_on_visibility):
			host.visibility_changed.disconnect(_on_visibility)
		if is_instance_valid(_vp) and _vp.size_changed.is_connected(_resize):
			_vp.size_changed.disconnect(_resize)
		_vp=null

	func _exit_tree() -> void:
		_disconnect_signals()
		if is_instance_valid(sheet):
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED

	func dispose() -> void:
		if _disposed:return
		_disposed=true
		hide()
		_disconnect_signals()
		_drop_sheet()
		draw_cb=Callable()
		owner_ref=null
		host=null
		queue_free()

var stage:=Board.new()
var port:SubViewport
var lens:Camera3D
var board_texture:Texture2D
var elapsed:=0.0
var _port_frames:=0
var _port_idle:=0.0
var ui_layer:UiLayer
var _house_ref:WeakRef

func _attach(canvas) -> void:
	port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	var screen:=DisplayServer.window_get_size()
	var density:=minf(float(screen.x)/1280.0,float(screen.y)/720.0)
	port.size=Vector2i(EXTENT*(1.5 if density>=1.78 else 1.25 if density>1.29 else 1.0))
	canvas.add_child(port)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.size=EXTENT.y
	lens.near=108
	lens.far=2110
	lens.transform=Transform3D(Board.FACE,Board.VIEW*1080)
	port.add_child(lens)
	lens.current=true
	board_texture=port.get_texture()

func _ensure_ui(canvas) -> void:
	if canvas==null or not (canvas is Node) or not is_instance_valid(canvas) or not canvas.is_inside_tree():return
	if ui_layer!=null and is_instance_valid(ui_layer) and not ui_layer._disposed:return
	ui_layer=UiLayer.new()
	ui_layer.install(canvas,self,_paint_static_ui)

func _wake_3d_once() -> void:
	if is_instance_valid(port):
		port.render_target_update_mode=SubViewport.UPDATE_ONCE
	_port_frames=0
	_port_idle=0.0

func _on_app_paused() -> void:
	if is_instance_valid(port):
		port.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _on_app_resumed() -> void:
	# 切后台返回前台时单帧重绘 3D 玩具屋，防 GLES3 上下文丢失黑屏，随后经 tick 自动归回 UPDATE_DISABLED。
	_wake_3d_once()

func port_dormant() -> bool:
	return not is_instance_valid(port) or port.render_target_update_mode==SubViewport.UPDATE_DISABLED

func build(h) -> void:
	_house_ref=weakref(h)
	if port==null:_attach(h.g)
	_ensure_ui(h.g)
	stage.compose(h)
	stage.mount(port)
	stage.pose_house(h)
	_wake_3d_once()
	elapsed=0.0
	if ui_layer!=null and is_instance_valid(ui_layer):
		ui_layer.sync(_ui_key(h))

func tick(h,dt:float) -> void:
	_house_ref=weakref(h)
	if ui_layer!=null and is_instance_valid(ui_layer):
		ui_layer.sync(_ui_key(h))
	if is_instance_valid(port) and port.render_target_update_mode==SubViewport.UPDATE_ONCE:
		_port_frames+=1
	var step_dt:float=minf(dt,0.1)
	elapsed+=step_dt
	var quick:bool=h.held>=0 or h.timer<1.6 or h.pulse_age<1.3
	if elapsed<(0.014 if quick else 0.039):return
	var span:float=elapsed
	elapsed=0.0
	if not is_instance_valid(port):return
	if stage.pose_house(h):
		_wake_3d_once()
	elif port.render_target_update_mode==SubViewport.UPDATE_ONCE:
		_port_idle+=span
		if _port_frames>=PORT_IDLE_FRAMES and _port_idle>=PORT_IDLE_SLEEP:
			port.render_target_update_mode=SubViewport.UPDATE_DISABLED

func dispose() -> void:
	stage.reset()
	board_texture=null
	_house_ref=null
	if is_instance_valid(ui_layer):
		ui_layer.dispose()
	ui_layer=null
	if is_instance_valid(port):
		port.render_target_update_mode=SubViewport.UPDATE_DISABLED
		port.queue_free()
	port=null
	lens=null

func _ui_key(h) -> Array:
	var m=h.plan
	var line:Dictionary=h.echo_line()
	var done_mask:=0
	var finds_mask:=0
	for i in h.ROOM_COUNT:
		if h.journal.done(m.day,i):done_mask|=(1<<i)
		if h.journal.finds.has(h.Story.ROOMS[i][0]):finds_mask|=(1<<i)
	return [
		m.room,
		m.day,
		m.free_mode,
		m.finished(),
		bool(h.g.notebook.bilingual),
		String(line.get("key","")),
		String(line.get("text","")),
		String(line.get("zh","")),
		done_mask,
		finds_mask,
	]

func _paint_static_ui(c) -> void:
	var h=_house_ref.get_ref() if _house_ref!=null else null
	if h==null or h.disposed:return
	_panel(c,h)
	_rooms(c,h)

func paint(h) -> void:
	if board_texture==null:return
	_house_ref=weakref(h)
	var g=h.g
	_ensure_ui(g)
	# 严格维持 6 层遮挡先后：1) 底影 -> 2) 3D 玩具屋 -> 3) 实时高亮/引导 -> 4~5) 静态 2D 外框/房间栏 -> 6) house 老朋友星标。
	g.shadow(Vector2(640,575),1090)
	g.draw_texture_rect(board_texture,AREA,false)
	_guidance(g,h)
	if ui_layer!=null and is_instance_valid(ui_layer) and ui_layer.sync(_ui_key(h)):
		g.draw_texture_rect(ui_layer.texture,ui_layer.dest_rect,false)
	else:
		_panel(g,h)
		_rooms(g,h)

func _ring(g,p:Vector2,size:float,color:Color) -> void:
	var radius:float=clampf(size*0.50,43,92)+g.pulse()*3
	g.draw_arc(p,radius,0,TAU,36,Color("fff8de"),8,true)
	g.draw_arc(p,radius,0,TAU,36,color,4,true)
	g.star(p+Vector2(0.72,-0.72)*radius,15,g.GOLD)

func _guidance(g,h) -> void:
	var m=h.plan
	if h.preview and not h.sliding:
		_ring(g,m.point(h.held_key),m.objects[h.held_key].size,g.OCEAN)
		return
	var chosen:String=h.held_key if h.sliding else h.selected
	if not chosen.is_empty() and m.objects.has(chosen) and not h.sliding:
		_ring(g,m.point(chosen),m.objects[chosen].size,g.JADE)
	if h.sliding:
		var target:String=m.destination(h.held_key,h.finger)
		if not target.is_empty():_ring(g,m.point(target),m.objects[target].size,g.JADE)
	if m.free_mode or m.finished() or h.response or h.sliding:return
	var step:Array=m.request()
	var key:String=step[0]
	var dest:String=step[1]
	if not m.objects.has(key):return
	if chosen==key and dest!="":
		_ring(g,m.point(dest),m.objects[dest].size,g.GOLD)
		g.cue_hand(m.point(dest)+Vector2(42,29))
	elif h.assist and h.held<0:
		var source:Vector2=m.point(key)
		_ring(g,source,m.objects[key].size,g.GOLD)
		if dest=="":
			g.cue_hand(source+Vector2(39,39))
		else:
			g.trail(source,m.point(dest))

func _panel(c,h) -> void:
	var controls:Dictionary=h.CONTROLS
	var line:Dictionary=h.echo_line()
	var line_key:String=String(line.get("key",""))
	var line_text:String=String(line.get("text",""))
	var line_zh:String=String(line.get("zh",""))
	var enabled:bool=h.g.notebook.bilingual
	var tone:Color=c.CORAL if line_key.begins_with("bunny|") else c.OCEAN if line_key.begins_with("bear|") else c.JADE
	c.plate(controls.caption,c.SNOW,33,7,tone,4)
	c.label(line_text,Vector2(640,135 if enabled else 149),35,c.ink,601)
	if enabled:c.label(line_zh,Vector2(640,174),25,c.ink,598)
	c.pill(controls.back,"回电台",c.JADE,29)
	c.pill(controls.day,"换一天",c.GRAPE,29)
	c.pill(controls.mode,"听故事" if h.plan.free_mode else "自由玩",c.CORAL,29)
	c.pill(controls.help,"中文",c.JADE if enabled else c.OCEAN,29)
	for i in 2:
		var center:Vector2=(controls.undo if i==0 else controls.reset).get_center()
		var tone_side:Color=c.OCEAN if i==0 else c.GRAPE
		c.bead(center,45,tone_side)
		var spot:=center-Vector2.DOWN*10
		c.draw_arc(spot,13,-PI*0.92,PI*0.95,18,Color.WHITE,4.4,true)
		var tip:=PackedVector2Array([spot+Vector2(-16,3),spot+Vector2(-20,-10),spot+Vector2(-8,-4)])
		c.draw_colored_polygon(tip,Color.WHITE)
		c.label("退一步" if i==0 else "重玩",center+Vector2(0,20),20,Color.WHITE,77)

func _rooms(c,h) -> void:
	var m=h.plan
	for i in h.ROOM_COUNT:
		var center:Vector2=h.tab_center(i)
		var selected:bool=m.room==i
		var spec:Array=h.Story.ROOMS[i]
		var active:Color=Color.hex((stage.PALETTES[i][2]<<8)|255)
		var rect:Rect2=c.rect(center,Vector2(113,95))
		c.plate(rect,active if selected else Color("fff8e1"),28,5,
			c.GOLD if selected else Color.WHITE,5 if selected else 3)
		c.thing(spec[2],center-Vector2(0,14),60)
		c.label(spec[1],center+Vector2(0,30),23,Color.WHITE if selected else c.ink,104)
		if h.journal.done(m.day,i):c.star(center+Vector2(-39,-31),12,c.GOLD)
		if h.journal.finds.has(spec[0]):c.bead(center+Vector2(38,-31),8.7,c.JADE)
	c.pill(h.CONTROLS.prior,"上一间",c.OCEAN,27)
	var next:String="新一天" if m.room==7 else "下一间"
	c.pill(h.CONTROLS.next,next,c.CORAL if m.finished() else c.JADE,27)
	if m.finished():c.star(Vector2(1199,609),18,c.GOLD)
