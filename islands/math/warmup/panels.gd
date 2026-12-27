extends Node2D
## 四块控件仅在状态改变时重新提交图元。透明贴片与原画布对齐，不改变任何热区。
const AREAS:={
	"header":Rect2(843,104,398,104),
	"left":Rect2(24,184,266,386),
	"play":Rect2(837,442,410,136),
	"digits":Rect2(16,580,1248,140)
}

class Face:
	extends "res://common/surface.gd"
	var game
	var role:String
	func _draw() -> void:
		if game.alive:game.art.draw_panel(game,self,role)

var game
var layers:={}
var _states:={}
var _screen:=Transform2D.IDENTITY

func mount(host) -> void:
	game=host
	game.add_child(self)
	for role in AREAS:
		var sheet:=SubViewport.new()
		sheet.disable_3d=true
		sheet.gui_disable_input=true
		sheet.transparent_bg=true
		sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(sheet)
		var view:=Face.new()
		view.game=game
		view.role=role
		sheet.add_child(view)
		var tile:=Sprite2D.new()
		tile.texture=sheet.get_texture()
		tile.centered=false
		tile.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		var blend:=CanvasItemMaterial.new()
		blend.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		tile.material=blend
		add_child(tile)
		layers[role]={"view":view,"sheet":sheet,"tile":tile,"native":true}
	visibility_changed.connect(_invalidate)
	get_viewport().size_changed.connect(_invalidate)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_RESUMED:_invalidate()

func _invalidate() -> void:
	_states.clear()
	sync()

# 对齐物理像素且保留安全区的小数偏移。过大或带旋转的窗口走原始矢量路径。
static func pixels(area:Rect2,screen:Transform2D) -> Rect2:
	var corner:=(screen*area.position).floor()
	return Rect2(corner,(screen*area.end).ceil()-corner)

static func can_cache(screen:Transform2D) -> bool:
	return screen.x.y==0 and screen.y.x==0 and minf(screen.x.x,screen.y.y)>.02 and maxf(screen.x.x,screen.y.y)<=3.0

func _fit(layer:Dictionary,area:Rect2) -> void:
	var sheet:SubViewport=layer.sheet
	var view:Face=layer.view
	var tile:Sprite2D=layer.tile
	var native:=can_cache(_screen)
	if native!=layer.native:
		layer.native=native
		if native:
			tile.remove_child(view)
			sheet.add_child(view)
			tile.texture=sheet.get_texture()
		else:
			sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
			sheet.remove_child(view)
			sheet.size=Vector2i(2,2)
			tile.texture=null
			tile.add_child(view)
			tile.transform=Transform2D.IDENTITY
			view.transform=Transform2D.IDENTITY
	if not native:return
	var box:=pixels(area,_screen)
	sheet.size=Vector2i(box.size)
	view.scale=_screen.get_scale()
	view.position=_screen.origin-box.position
	tile.scale=Vector2.ONE/view.scale
	tile.position=-view.position*tile.scale

func sync() -> void:
	if game==null or not game.alive or not is_visible_in_tree():return
	var screen:=get_screen_transform()
	if not screen.origin.is_finite() or not screen.x.is_finite() or not screen.y.is_finite():return
	if _states.is_empty() or screen!=_screen:
		_screen=screen
		_states.clear()
		for role in layers:_fit(layers[role],AREAS[role])
	var next:Dictionary=game.art.states(game)
	for role in layers:
		if _states.get(role)==next[role]:continue
		var layer:Dictionary=layers[role]
		if layer.native:layer.sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
		layer.view.queue_redraw()
	_states=next
