extends "res://common/tales/imprint.gd"
## 邮票、练习纸和底栏共享纸偶的透明纸片与后台唤醒策略。
## 直接对齐安全区换算后的物理像素，纸面仍用原坐标绘制，避免文字再缩放一次。
var screen:=Transform2D.IDENTITY
var last:=[]

static func pixels(rect:Rect2,tx:Transform2D) -> Rect2:
	if not tx.origin.is_finite() or not tx.x.is_finite() or not tx.y.is_finite():return Rect2()
	if tx.x.y!=0 or tx.y.x!=0 or minf(tx.x.x,tx.y.y)<=0:return Rect2()
	var start:=(tx*rect.position).floor()
	var span:=(tx*rect.end).ceil()-start
	if span.x<2 or span.y<2 or span.x>3072 or span.y>1280:return Rect2()
	return Rect2(start,span)

func _resize() -> void:
	screen=get_screen_transform()
	var box:=pixels(frame,screen)
	# 超大窗口、旋转等特殊变换不缩小内容，交回原始矢量指令。
	if box.size==Vector2.ZERO:
		if sheet!=null:
			sheet.remove_child(page)
			printout.free()
			sheet.free()
			sheet=null
			printout=null
		if page.get_parent()==null:
			page.transform=Transform2D.IDENTITY
			add_child(page)
		refresh()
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
		printout.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		var blend:=CanvasItemMaterial.new()
		blend.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		printout.material=blend
		printout.texture=sheet.get_texture()
		add_child(printout)
	sheet.size=Vector2i(box.size)
	page.scale=screen.get_scale()
	page.position=screen.origin-box.position
	printout.scale=Vector2.ONE/page.scale
	printout.position=-page.position*printout.scale
	refresh()

func sync(next:Array,area:=Rect2()) -> void:
	if next.is_empty():
		hide()
		last=[]
		return
	# 进入 26 张邮票的整页邮册时临时扩展同一张纸片，返回即缩回练习纸大小。
	var resized:=area.size!=Vector2.ZERO and frame!=area
	if resized:frame=area
	if resized or screen!=get_screen_transform():_resize()
	if last==next:return
	last=next
	show()
	refresh()
