extends Node2D
## 只给当前页保留透明纸片。图案仍用原来的矢量笔触生成，旋转、触摸与落点留在书本坐标中。
## 目标手机、平板按实际像素密度取样。超出单层预算时恢复原矢量绘制，不缩小字和边缘。
const AREA:=Rect2(128,144,1024,384)
const LIMIT:=Vector2i(2048,768)

class Canvas:
	extends "res://common/surface.gd"
	var pencil:Callable
	func _draw() -> void:
		if pencil.is_valid():pencil.call(self)

var frame:=AREA
var page:Canvas
var sheet:SubViewport
var printout:Sprite2D
var stale:=true

static func dimensions(area:Rect2,density:float) -> Vector2i:
	if density>2.0001:return Vector2i.ZERO
	var pixels:=Vector2i((area.size*clampf(density,1.0,2.0)).ceil())
	if pixels.x>LIMIT.x or pixels.y>LIMIT.y or pixels.x<2 or pixels.y<2:return Vector2i.ZERO
	return pixels

static func aligned(area:Rect2) -> Rect2:
	# 1.5 倍手机与 2 倍平板都能让四边落在整像素上。向外扩，不裁掉原有笔触。
	var corner:=(area.position*.5).floor()*2.0
	return Rect2(corner,(area.end*.5).ceil()*2.0-corner)

func install(host:Node2D,area:Rect2,draw_page:Callable,keep:bool=true) -> void:
	frame=aligned(area)
	page=Canvas.new()
	page.pencil=draw_page
	host.add_child(self)
	if keep:
		visibility_changed.connect(_wake)
		get_viewport().size_changed.connect(_resize)
		_resize()
	else:
		add_child(page)

func _resize() -> void:
	# 不把纸偶自身的缩放算进纸片分辨率。原图入库时可能仍缩在花苞里。
	var zoom:=get_viewport().get_screen_transform().get_scale().abs()
	var pixels:=dimensions(frame,maxf(zoom.x,zoom.y))
	if pixels==Vector2i.ZERO:
		if sheet!=null:
			sheet.remove_child(page)
			printout.free()
			sheet.free()
			sheet=null
			printout=null
		if page.get_parent()==null:
			page.transform=Transform2D.IDENTITY
			add_child(page)
		return
	if sheet==null:
		if page.get_parent()!=null:remove_child(page)
		sheet=SubViewport.new()
		sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
		sheet.transparent_bg=true
		sheet.disable_3d=true
		sheet.gui_disable_input=true
		add_child(sheet)
		sheet.add_child(page)
		printout=Sprite2D.new()
		printout.centered=false
		printout.position=frame.position
		printout.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		var canvas:=CanvasItemMaterial.new()
		canvas.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		printout.material=canvas
		printout.texture=sheet.get_texture()
		add_child(printout)
	elif sheet.size==pixels:return
	sheet.size=pixels
	page.scale=Vector2(pixels)/frame.size
	page.position=-frame.position*page.scale
	printout.scale=frame.size/Vector2(pixels)
	printout.queue_redraw()
	refresh()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_RESUMED and sheet!=null:refresh()

func refresh() -> void:
	stale=true
	_wake()

func _wake() -> void:
	if not is_visible_in_tree():
		# 过场或从后台恢复的首帧可能立即被下一次手势盖住，不能把未绘制的透明纸当作已经完成。
		if sheet!=null and sheet.render_target_update_mode==SubViewport.UPDATE_ONCE:
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
			stale=true
		return
	if not stale:return
	stale=false
	if sheet!=null:sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	page.queue_redraw()
