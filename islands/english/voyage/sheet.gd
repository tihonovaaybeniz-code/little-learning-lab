extends "res://common/tales/imprint.gd"
## 拼读列车透明纸片。复用立体书透明纸片与后台恢复，按安全区换算后的物理像素对齐。
## 超过 2 倍、超出单张像素上限、发生旋转/镜像、非有限或窗口过小时自动退回原矢量绘制。
## 支持实例级 max_scale 对无文字软影层封顶采样倍率并线性放大，节省显存与填充带宽。
const MAX_SCALE:=2.0001
const MAX_SIZE:=Vector2i(2600,768)
var max_scale:=MAX_SCALE
var screen:=Transform2D.IDENTITY
var last:=[]
var active:=false

func _init() -> void:
	visible=false

static func _clean_cap(cap:float) -> float:
	# 1.0001 这类带浮点容差的整倍封顶值在降采样时归整为 1.0，避免 ceil 多出 1px 边缘。
	var whole:=floorf(cap)
	if cap>=1.0 and cap-whole<=0.001:return whole
	return cap

static func layout_box(rect:Rect2,tx:Transform2D,scale_cap:float=MAX_SCALE) -> Dictionary:
	if rect.size.x<=0.0 or rect.size.y<=0.0 or not rect.position.is_finite() or not rect.size.is_finite():
		return {}
	if not tx.origin.is_finite() or not tx.x.is_finite() or not tx.y.is_finite():return {}
	if tx.x.y!=0.0 or tx.y.x!=0.0 or minf(tx.x.x,tx.y.y)<=0.0:return {}
	var raw:=Vector2(tx.x.x,tx.y.y)
	var peak:=maxf(raw.x,raw.y)
	if peak>MAX_SCALE:return {}
	if not is_finite(scale_cap) or scale_cap<=0.0:return {}
	var clamped:bool=peak>scale_cap
	var eff_scale:=raw
	var start:=Vector2.ZERO
	var span:=Vector2.ZERO
	var offset:=Vector2.ZERO
	if clamped:
		var cap:=_clean_cap(minf(scale_cap,MAX_SCALE))
		eff_scale=raw*(cap/peak)
		start=(rect.position*eff_scale).floor()
		span=(rect.end*eff_scale).ceil()-start
		offset=-start
	else:
		start=(tx*rect.position).floor()
		span=(tx*rect.end).ceil()-start
		offset=tx.origin-start
	if span.x<2.0 or span.y<2.0 or span.x>MAX_SIZE.x or span.y>MAX_SIZE.y:return {}
	return {"box":Rect2(start,span),"scale":eff_scale,"offset":offset,"clamped":clamped}

static func pixels(rect:Rect2,tx:Transform2D,scale_cap:float=MAX_SCALE) -> Rect2:
	var info:=layout_box(rect,tx,scale_cap)
	return info.get("box",Rect2())

func _resize() -> void:
	if not is_inside_tree() or is_queued_for_deletion():return
	screen=get_screen_transform()
	var info:=layout_box(frame,screen,max_scale)
	# 超大窗口、旋转、镜像或临时过渡窗口不压低分辨率，交回原生矢量绘制。
	if info.is_empty():
		if sheet!=null:
			sheet.remove_child(page)
			printout.free()
			sheet.free()
			sheet=null
			printout=null
		if page.get_parent()==null:
			page.transform=Transform2D.IDENTITY
			add_child(page)
		page.visible=active and visible
		if active:refresh()
		return
	var box:Rect2=info.box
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
	page.visible=active and visible
	if active:refresh()

func _notification(what:int) -> void:
	# 回到前台时仅唤醒当前启用中的纸片，避免隐藏空层做无效渲染。
	if what==NOTIFICATION_APPLICATION_RESUMED and active and sheet!=null:refresh()

func sync(next:Array) -> void:
	if next.is_empty():
		active=false
		last=[]
		hide()
		if page!=null:page.visible=false
		if sheet!=null:sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	var was_active:=active
	active=true
	var tx:=get_screen_transform() if is_inside_tree() else Transform2D.IDENTITY
	var moved:=tx!=screen
	if moved and is_inside_tree():_resize()
	if was_active and last==next and not moved:
		if not visible:
			show()
			if page!=null:page.visible=true
			_wake()
		return
	last=next
	show()
	if page!=null:page.visible=true
	refresh()

func dispose() -> void:
	active=false
	last=[]
	hide()
	if sheet!=null:sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if is_inside_tree():
		var vp:=get_viewport()
		if vp!=null and vp.size_changed.is_connected(_resize):
			vp.size_changed.disconnect(_resize)
	if visibility_changed.is_connected(_wake):
		visibility_changed.disconnect(_wake)
	queue_free()
