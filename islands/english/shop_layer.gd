extends Node2D
## 英语服务台静态单纹理透明缓存。仅在题面、留痕、完成物件或槽位状态变化时重绘一次并回落 UPDATE_DISABLED；
## 脉冲光圈、说话口型与声波、拖拽物、飞入物、误选抖动及无声小手示范留在宿主实时层，严格保持原有前后绘制顺序。
## 遇到未入树、超 2 倍缩放、旋转、镜像、非有限变换或超出单层像素预算时自动释放视口并退回原生矢量绘制。
const Props:=preload("res://english/props.gd")
const SoundObjects:=preload("res://english/sound_objects.gd")

const AREA:=Rect2(64,104,1152,592)
const MAX_SCALE:=2.0001
const MAX_SIZE:=Vector2i(2368,1248)

class Canvas:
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

	func bubble(text:String,center:Vector2,width:float=470,height:float=78,kind:Color=OCEAN,size:int=36) -> void:
		var r:=rect(center,Vector2(width,height))
		plate(r,SNOW,height*0.44,6,kind,3)
		label(text,center,size,ink,width-40)

	func shoe(key:String,c:Vector2,size:float) -> void:
		Props.draw(self,key,c,size,0.0)

	func performer(kind:String,center:Vector2,size:float,_speaking:bool=false) -> void:
		thing(kind,center,size)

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
			_location_art(key,c,size)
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

	func _location_art(key:String,c:Vector2,size:float) -> void:
		var offset:Vector2={"in":Vector2(0,-0.08),"on":Vector2(0,-0.27),"under":Vector2(0,0.29),
			"next":Vector2(0.31,0),"up":Vector2(0,-0.27),"down":Vector2(0,0.27)}[key]
		var shifted:=c+Vector2(-0.14 if key=="next" else 0.0,0)*size
		thing("box" if key=="in" else "crate",shifted,size*0.55)
		if key in ["up","down"]:
			var arrow:=c+Vector2(0.3,0)*size
			pic("res://english/icons/"+key+".png",rect(arrow,Vector2.ONE*size*0.32))
			offset.y*=0.85
		thing("ball",c+offset*size,size*0.28)

var host
var shop
var frame:=AREA
var draw_cb:Callable
var page:Canvas
var sheet:SubViewport
var printout:Sprite2D
var screen:=Transform2D.IDENTITY
var last:Array=[]
var stale:=true
var draws:=0
var rebuilds:=0
var _armed_draw:=-1
var _disposed:=false

func _init() -> void:
	# 必须绘在宿主 game._draw() 之后台、main._draw() 之前景，确保实时光圈/拖拽/飞入/示范始终盖在静态层之上。
	show_behind_parent=true

static func layout_box(rect:Rect2,tx:Transform2D) -> Dictionary:
	if rect.size.x<=0.0 or rect.size.y<=0.0 or not rect.position.is_finite() or not rect.size.is_finite():
		return {}
	if not tx.origin.is_finite() or not tx.x.is_finite() or not tx.y.is_finite():return {}
	# 发生旋转、错切、镜像翻转或零/负缩放时回退原生矢量，绝不拉伸或裁剪画质。
	if absf(tx.x.y)>0.0001 or absf(tx.y.x)>0.0001 or minf(tx.x.x,tx.y.y)<=0.0:return {}
	var raw:=Vector2(tx.x.x,tx.y.y)
	if maxf(raw.x,raw.y)>MAX_SCALE:return {}
	var start:=(tx*rect.position).floor()
	var span:=(tx*rect.end).ceil()-start
	var offset:=tx.origin-start
	if span.x<2.0 or span.y<2.0 or span.x>MAX_SIZE.x or span.y>MAX_SIZE.y:return {}
	return {"box":Rect2(start,span),"scale":raw,"offset":offset}

func install(game_node:Node2D,owner_shop,draw_static:Callable) -> void:
	host=game_node
	shop=owner_shop
	draw_cb=draw_static
	host.add_child(self)
	if not visibility_changed.is_connected(_wake):visibility_changed.connect(_wake)
	if not host.draw.is_connected(_on_host_draw):host.draw.connect(_on_host_draw)
	var vp:=get_viewport()
	if vp!=null and not vp.size_changed.is_connected(_resize):
		vp.size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	if _disposed or not is_inside_tree() or is_queued_for_deletion():return
	screen=get_screen_transform()
	var info:=layout_box(frame,screen)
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
		page=Canvas.new()
		page.owner_layer=self
		page.pencil=draw_cb
		sheet.add_child(page)
		printout=Sprite2D.new()
		printout.centered=false
		printout.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		var blend:=CanvasItemMaterial.new()
		blend.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		printout.material=blend
		printout.texture=sheet.get_texture()
		add_child(printout)
	var target_size:=Vector2i(box.size)
	if sheet.size!=target_size:
		sheet.size=target_size
		printout.queue_redraw()
	page.scale=info.scale
	page.position=info.offset
	printout.scale=Vector2.ONE/page.scale
	printout.position=-page.position*printout.scale
	if last.is_empty():stale=true
	else:refresh()

func _drop_sheet() -> void:
	if page!=null and is_instance_valid(page):
		page.pencil=Callable()
		page.owner_layer=null
	if sheet!=null:
		sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
		if printout!=null:
			printout.free()
			printout=null
		sheet.free()
		sheet=null
	page=null
	_armed_draw=-1
	stale=true

func is_cached() -> bool:
	return not _disposed and sheet!=null and printout!=null and visible

func is_dormant() -> bool:
	if sheet==null:return true
	return sheet.render_target_update_mode==SubViewport.UPDATE_DISABLED

func memory_bytes() -> int:
	if sheet==null:return 0
	return sheet.size.x*sheet.size.y*4

func settle() -> void:
	# Godot 4 渲染完 UPDATE_ONCE 单帧后不会自动回写枚举值；确认已真实重绘后显式归回 UPDATE_DISABLED。
	if sheet!=null and sheet.render_target_update_mode==SubViewport.UPDATE_ONCE and _armed_draw>=0 and draws>_armed_draw:
		sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_armed_draw=-1

func invalidate() -> void:
	last.clear()
	refresh()

func refresh() -> void:
	stale=true
	_wake()

func _wake() -> void:
	if _disposed or sheet==null:return
	if not is_visible_in_tree():
		if sheet.render_target_update_mode==SubViewport.UPDATE_ONCE:
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
			_armed_draw=-1
			stale=true
		return
	if not stale:return
	stale=false
	_armed_draw=draws
	rebuilds+=1
	sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	page.queue_redraw()

func sync(next_key:Array) -> bool:
	if _disposed:return false
	if host==null or not is_instance_valid(host) or host.active!=shop or host.ended or host.mode=="free":
		dispose()
		return false
	settle()
	if not is_inside_tree():return false
	var tx:=get_screen_transform()
	if tx!=screen:_resize()
	if sheet==null:return false
	if not visible:show()
	if last!=next_key or stale:
		last=next_key.duplicate(true)
		refresh()
	return true

func _on_host_draw() -> void:
	if _disposed:return
	if host==null or not is_instance_valid(host) or host.active!=shop or host.ended or host.mode=="free":
		dispose()

func _notification(what:int) -> void:
	if _disposed:return
	# 切后台重返前台时强制重建离屏纹理，避免 GLES3 上下文恢复后出现旧内容或空白。
	if what==NOTIFICATION_APPLICATION_RESUMED and sheet!=null:
		invalidate()
	elif what==NOTIFICATION_WM_WINDOW_FOCUS_IN and stale:
		_wake()

func _exit_tree() -> void:
	_disconnect_signals()
	if sheet!=null and is_instance_valid(sheet):
		sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _disconnect_signals() -> void:
	if visibility_changed.is_connected(_wake):visibility_changed.disconnect(_wake)
	if host!=null and is_instance_valid(host) and host.draw.is_connected(_on_host_draw):
		host.draw.disconnect(_on_host_draw)
	if is_inside_tree():
		var vp:=get_viewport()
		if vp!=null and vp.size_changed.is_connected(_resize):
			vp.size_changed.disconnect(_resize)

func dispose() -> void:
	if _disposed:return
	_disposed=true
	hide()
	_disconnect_signals()
	_drop_sheet()
	draw_cb=Callable()
	host=null
	shop=null
	queue_free()
