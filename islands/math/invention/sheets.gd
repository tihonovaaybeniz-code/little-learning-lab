extends RefCounted
## 主控仍可逐帧请求根节点重绘。托盘、标记和三维视口按原遮挡顺序留在各自子层。
const Layout=preload("res://math/invention/layout.gd")
const Train=preload("res://math/invention/train.gd")
enum Part { TRAYS, STAGE, TOOLS, BOARD, OBJECTS, HELP }
const STRIP:=Rect2(0,540,1280,180)
const PAPER:={Part.TRAYS:STRIP,Part.TOOLS:STRIP,Part.BOARD:Layout.PORT}
var layers:=[]
var last:=[]
var screen:=Transform2D.IDENTITY

class Canvas extends "res://common/surface.gd":
	var model
	var part:int

	func _draw() -> void:
		if model.alive:model.art.paint(model,self,part)

class Layer extends Node2D:
	var page:=Canvas.new()
	var port:SubViewport
	var tile:Sprite2D

	func install(g,part:int) -> void:
		page.model=g
		page.part=part
		g.add_child(self)
		add_child(page)

	# 以物理像素向外取整，输出时做精确逆变换，保留安全区造成的小数位移。
	# 超大窗口或非正向缩放沿用矢量命令，不压低分辨率。
	func fit(area:Rect2,screen:Transform2D) -> void:
		var pixels:=box(area,screen)
		if not cacheable(screen):
			if port!=null:
				port.remove_child(page)
				tile.free()
				port.free()
				tile=null
				port=null
				page.transform=Transform2D.IDENTITY
				add_child(page)
			return
		if port==null:
			remove_child(page)
			port=SubViewport.new()
			port.disable_3d=true
			port.gui_disable_input=true
			port.transparent_bg=true
			port.render_target_update_mode=SubViewport.UPDATE_DISABLED
			add_child(port)
			port.add_child(page)
			tile=Sprite2D.new()
			tile.centered=false
			tile.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
			var blend:=CanvasItemMaterial.new()
			blend.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
			tile.material=blend
			tile.texture=port.get_texture()
			add_child(tile)
		if port.size!=Vector2i(pixels.size):
			port.size=Vector2i(pixels.size)
			tile.queue_redraw()
		page.scale=screen.get_scale()
		page.position=screen.origin-pixels.position
		tile.scale=Vector2.ONE/page.scale
		tile.position=-page.position*tile.scale

	func refresh(show_part:bool) -> void:
		# 图纸簿打开时也可能发生缩放。回到矢量模式后，要同时恢复子画布的可见性。
		visible=show_part
		page.visible=show_part
		if port!=null:
			port.render_target_update_mode=SubViewport.UPDATE_ONCE if show_part else SubViewport.UPDATE_DISABLED
		if show_part:page.queue_redraw()

	static func box(area:Rect2,screen:Transform2D) -> Rect2:
		var corner:=(screen*area.position).floor()
		return Rect2(corner,(screen*area.end).ceil()-corner)

	static func cacheable(screen:Transform2D) -> bool:
		# 窗口过渡期间也要满足 SubViewport 至少 2×2 的尺寸。
		return screen.x.y==0 and screen.y.x==0 and screen.x.x*STRIP.size.x>=2 and screen.y.y*STRIP.size.y>=2 and maxf(screen.x.x,screen.y.y)<=2.0

func install(g) -> void:
	if not g.is_inside_tree():return
	for part in Part.size():
		var layer:=Layer.new()
		layer.install(g,part)
		layers.append(layer)
	sync(g)

func wake(g) -> void:
	# 弹窗暂停玩法计时，尺寸和可见性变化不应等待下一次 tick 才生效。
	last=[]
	if g.is_visible_in_tree():sync(g)
	else:
		for layer in layers:layer.refresh(false)

# 抬起时，只有手里的轮子遮住或露出新轴心，板面才需要换一组标记。
static func covered(g,center:Vector2) -> int:
	var radius:float=(Train.RADII[g.hands.size]+Train.ADDENDUM)*g.ui.scale
	var mask:=0
	for i in g.ui.centers.size():
		if center.distance_to(g.ui.centers[i])<radius+8:mask|=1<<i
	return mask

static func stamps(g) -> Array:
	var hand=g.hands
	var run=g.run
	if g.atlas:return [[],[],[],["atlas",g.book.page,g.book.creative,hand.id],[],[]]
	var press:String=hand.id if not hand.dragging and hand.id in Layout.BUTTONS else ""
	var pick:=maxi(0,run.pick)
	var done:bool=run.water==run.card.all
	var lifted:bool=hand.dragging and hand.size>0
	var at:Vector2=hand.ghost(g.ui) if lifted else Vector2.ZERO
	var blocked:=covered(g,at) if lifted else 0
	var landing:int=g.stage.drop_at if g.stage.seat>0 else -1
	var sample:Dictionary=g.stage.sample
	var live:bool=sample.moving or lifted
	var cue:bool=g.cue_left>0 and hand.id.is_empty() and not g.flow.active()
	var states:=[[],[],[],[],[],[]]
	states[Part.TRAYS]=[press,pick,done]
	states[Part.STAGE]=[true]
	states[Part.TOOLS]=[press,pick,done,g.book.page,g.book.creative,run.hand,run.history.is_empty(),
		hand.size if lifted and hand.source<0 else 0]
	# 传动时轴心箭头只依赖方向，角度由原三维视口表现。静止水量与板面一起保留。
	states[Part.BOARD]=[run.card.index,run.slots,run.pick,hand.size>0,hand.source if lifted else -1,
		blocked,sample.hand,landing,-1 if live else run.water]
	if live or landing>=0:
		states[Part.OBJECTS]=[run.card.index,run.slots,landing,g.stage.seat,hand.size,at,
			hand.preview.get("issue","none"),sample.beds if live else [],g.hub.motion]
	if cue or not g.flash.is_empty():
		states[Part.HELP]=[run.card.index,run.slots,g.flash,g.cue if cue else "",g.partner if cue else "",
			g.time if cue and g.hub.motion else 0.0,g.hub.motion]
	return states

func sync(g) -> void:
	if layers.is_empty() or not g.alive or not g.is_visible_in_tree():return
	var current:Transform2D=g.get_screen_transform()
	if not current.origin.is_finite() or not current.x.is_finite() or not current.y.is_finite():return
	if last.is_empty() or current!=screen:
		screen=current
		for part in PAPER:layers[part].fit(PAPER[part],screen)
		last=[]
	var next:=stamps(g)
	for part in layers.size():
		if last.is_empty() or last[part]!=next[part]:
			layers[part].refresh(not next[part].is_empty())
	last=next
