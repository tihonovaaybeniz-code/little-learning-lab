extends "res://common/surface.gd"
## 题面与静止玩具只在题意、摆放或动作阶段发生变化时重绘。
## 手指、跟手移动的玩具、飞入、引导和庆祝仍交给课堂的实时层。
## 每次唤醒 SubViewport 须待实际 _draw() 与本帧渲染完成后才切回 UPDATE_DISABLED；
## 遇隐藏、后台恢复、旋转/超倍率放大或缓存未绘制异常时安全失效或回退直绘，绝不静默置零丢画。
const Clay=preload("res://math/clay.gd")
const Scenes=preload("res://math/scenes.gd")
const Sprites=preload("res://math/sprites.gd")
const FRAME:=Vector2(1280,720)
const MAX_SCALE:=2.0001
const MAX_MISSES:=2
var host
var chalk
var room
var sheet:SubViewport
var texture:ViewportTexture
var dirty:=true
var last:=[]
var draws:=0
var _armed:=false
var _armed_draw:=0
var _armed_misses:=0
var _drawn:=false
var _direct:=false
var _fallback:=false
var _paused:=false
var _vp:Viewport
var _size:=Vector2i.ZERO

static func cacheable(tx:Transform2D) -> bool:
	if not tx.origin.is_finite() or not tx.x.is_finite() or not tx.y.is_finite():return false
	if absf(tx.x.y)>0.0001 or absf(tx.y.x)>0.0001:return false
	if tx.x.x<=0.0 or tx.y.y<=0.0:return false
	if maxf(tx.x.x,tx.y.y)>MAX_SCALE:return false
	return tx.x.x*FRAME.x>=2.0 and tx.y.y*FRAME.y>=2.0

func is_dormant() -> bool:
	return not _armed and (not is_instance_valid(sheet) or sheet.render_target_update_mode==SubViewport.UPDATE_DISABLED)

func is_direct() -> bool:
	return _direct or _fallback

func is_ready_texture() -> bool:
	if _direct or _fallback or dirty:return false
	if not is_instance_valid(sheet) or texture==null:return false
	if _size.x<2 or _size.y<2 or sheet.size!=_size:return false
	return _drawn or (_armed and sheet.render_target_update_mode==SubViewport.UPDATE_ONCE)

func install(game) -> void:
	host=game
	chalk=Clay.new(self)
	room=Scenes.new(game,chalk)
	sheet=SubViewport.new()
	sheet.transparent_bg=true
	sheet.disable_3d=true
	sheet.gui_disable_input=true
	sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
	game.add_child(sheet)
	sheet.add_child(self)
	texture=sheet.get_texture()
	_connect_signals()
	refresh()

func _connect_signals() -> void:
	if is_instance_valid(host) and not host.visibility_changed.is_connected(_on_visibility):
		host.visibility_changed.connect(_on_visibility)
	_vp=host.get_viewport() if is_instance_valid(host) else null
	if is_instance_valid(_vp) and not _vp.size_changed.is_connected(_on_resize):
		_vp.size_changed.connect(_on_resize)

func _disconnect_post_draw() -> void:
	if RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_frame_post_draw)

func _exit_tree() -> void:
	_disarm()
	if is_instance_valid(host) and host.visibility_changed.is_connected(_on_visibility):
		host.visibility_changed.disconnect(_on_visibility)
	if is_instance_valid(_vp) and _vp.size_changed.is_connected(_on_resize):
		_vp.size_changed.disconnect(_on_resize)
	_vp=null

func _disarm() -> void:
	_armed=false
	_armed_misses=0
	_disconnect_post_draw()
	if is_instance_valid(sheet):
		sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _settle_drawn() -> void:
	_drawn=true
	_fallback=false
	_disarm()

func _arm() -> void:
	if not is_instance_valid(sheet) or not is_inside_tree() or not sheet.is_inside_tree():
		_disarm()
		_fallback=true
		return
	if is_instance_valid(host) and host.art!=null:
		chalk.motion=host.art.motion
		chalk.time=host.art.time
	visible=true
	_armed=true
	_armed_draw=draws
	_armed_misses=0
	_fallback=false
	sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	if not RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
		RenderingServer.frame_post_draw.connect(_on_frame_post_draw)
	queue_redraw()

func _on_frame_post_draw() -> void:
	if not _armed:
		_disconnect_post_draw()
		return
	if not is_instance_valid(host) or host.board==null or not is_instance_valid(sheet):
		_disarm()
		return
	if draws>_armed_draw:
		_settle_drawn()
		return
	# 渲染帧已结束但 _draw() 未完成：严禁静默置零伪装已画；尝试补画一次，持续异常则降级直绘。
	_armed_misses+=1
	if _armed_misses<MAX_MISSES and not _paused and not _direct and host.is_visible_in_tree() and _size.x>=2 and _size.y>=2 and sheet.size==_size:
		visible=true
		sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
		queue_redraw()
		return
	_disarm()
	_drawn=false
	_fallback=true

func _on_visibility() -> void:
	if not is_instance_valid(host) or host.board==null:return
	if not host.is_visible_in_tree():
		# 隐藏前若尚有未完成绘制的唤醒，须保留待刷标志，避免重新显示时误用空白/旧纹理。
		if _armed:
			dirty=true
			last=[]
		_disarm()
		return
	if not _paused and (dirty or not _drawn or _direct or _fallback):
		refresh()

func _on_resize() -> void:
	dirty=true
	last=[]
	if is_instance_valid(host) and host.board!=null and not _paused and host.is_visible_in_tree():
		refresh()

func _notification(what:int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_paused=true
			_disarm()
			_drawn=false
			_fallback=false
			dirty=true
			last=[]
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_paused=true
			_disarm()
			dirty=true
			last=[]
		NOTIFICATION_APPLICATION_RESUMED:
			_paused=false
			_disarm()
			_drawn=false
			_fallback=false
			dirty=true
			last=[]
			if is_inside_tree() and is_instance_valid(host) and host.board!=null and host.is_visible_in_tree():
				refresh()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			var was_paused:=_paused
			_paused=false
			if was_paused or dirty or not _drawn or _fallback:
				_fallback=false
				dirty=true
				last=[]
				if is_inside_tree() and is_instance_valid(host) and host.board!=null and host.is_visible_in_tree():
					refresh()
		NOTIFICATION_WM_SIZE_CHANGED:
			_on_resize()

func _screen_transform() -> Transform2D:
	if not is_instance_valid(host):return Transform2D(Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
	var vp:Viewport=host.get_viewport()
	if vp==null:return Transform2D(Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
	return vp.get_screen_transform()*host.get_global_transform_with_canvas()

func refresh() -> void:
	if not is_instance_valid(host) or host.board==null or host.art==null or not is_instance_valid(sheet):
		_disarm()
		return
	var b=host.board
	if room!=null and room.b!=b:room.b=b
	if _paused or not host.is_visible_in_tree():
		if _armed:
			dirty=true
			last=[]
		_disarm()
		return
	if Sprites.wants(b.mode):
		if host.art.sprites==null:
			host.art.sprites=Sprites.new()
			host.art.sprites.install(host)
		host.art.sprites.prepare(b)
	elif host.art.sprites!=null:
		if is_instance_valid(host.art.sprites.sheet):
			host.art.sprites.sheet.queue_free()
		host.art.sprites=null
	var tx:=_screen_transform()
	if not cacheable(tx):
		_direct=true
		_disarm()
		_drawn=false
		_fallback=false
		dirty=true
		last=[]
		return
	if _direct:
		_direct=false
		_drawn=false
		dirty=true
		last=[]
	var pix:float=clampf(maxf(tx.x.x,tx.y.y),1.0,2.0)
	var shape:=Vector2i((FRAME*pix).round())
	if sheet.size!=shape or _size!=shape:
		sheet.size=shape
		_size=shape
		scale=Vector2(shape)/FRAME
		_disarm()
		_drawn=false
		dirty=true
		last=[]
	var next:=[b.mode,b.stage,b.round_no,b.completed,host.art.motion,host.selected,host.pressing,host.dragging,
		host.pop_left>0,host.bump_left>0,host.hint_active(),host.flight.get("id",-1),host.traveling()]
	# 杯子、秤、钟面与小船在输入结束后仍可能随时间改变。
	var tween:bool=host.traveling() or (host.pop_left>0 and b.mode in ["clock","scale","pour"])
	# 只有确实改变舞台布局的收尾需要更新，其他庆祝动作由独立的前景负责。
	if b.completed and host.art.motion:
		if b.mode=="clock" and host.settle<2.3:tween=true
		if b.mode in ["picnic","castle","dock","tree"] and host.settle<1.20:tween=true
	if not dirty and not tween and next==last:
		# 仅在本次唤醒的 _draw() 已真实执行后才切回 UPDATE_DISABLED，绝不未画先置零。
		if _armed:
			if draws>_armed_draw:_settle_drawn()
		elif not _fallback and not _drawn:
			# 异常防御：未完成首次绘制且既非直绘降级也未处于唤醒，必须重新补画，不得停在空白休眠态。
			_arm()
		elif sheet.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	dirty=false
	last=next
	_arm()

func _draw() -> void:
	if not is_instance_valid(host) or host.board==null:return
	if _direct or _paused or not is_instance_valid(sheet):return
	if sheet.render_target_update_mode==SubViewport.UPDATE_DISABLED:return
	if _size.x<2 or _size.y<2 or sheet.size!=_size:return
	if room.b!=host.board:room.b=host.board
	room.draw_table()
	room.draw_pieces(false)
	draws+=1

func _draw_direct() -> void:
	if not is_instance_valid(host) or host.board==null or host.scene==null:return
	host.scene.draw_table()
	host.scene.draw_pieces(false)

func place() -> void:
	if not is_instance_valid(host) or host.board==null:return
	if is_ready_texture():
		host.draw_texture_rect(texture,Rect2(Vector2.ZERO,FRAME),false)
		return
	_draw_direct()
