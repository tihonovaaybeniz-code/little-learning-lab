extends RefCounted
## 每帧只比较界面上实际会变的值。主控对活动根节点的重绘不再触及这些子层。
const Board = preload("res://paint/voyage/board.gd")
const Layout = preload("res://paint/voyage/layout.gd")
# 包住圆角的描边、按下位移、阴影和抗锯齿边缘。纸板位于三维模型下方。
const PAPER := Rect2(207,98,824,514)
const DRAFT_LEFT := Rect2(5,100,216,506)
const DRAFT_RIGHT := Rect2(1016,100,263,506)
const SEA_LEFT := Rect2(12,100,292,111)
const SEA_RIGHT := Rect2(1018,100,252,111)
const TRAY := Rect2(4,593,1272,127)
const STATIC := ["paper","left","right","bottom"]
var g
var layers := {}
var stamps := {}
var _keys := {}
var _layout := []
var _dialog := ""
var _modal := {}
var _screen := Transform2D.IDENTITY

# 沿用主控安全区缩放，向外取整到物理像素。画布与输出用相反变换，保留亚像素偏移。
static func pixels(area: Rect2, screen: Transform2D) -> Rect2:
	var begin := (screen*area.position).floor()
	return Rect2(begin,(screen*area.end).ceil()-begin)

# 极大窗口不分配超大离屏纹理，仍保留原矢量指令和完整物理分辨率。
static func can_cache(screen: Transform2D) -> bool:
	return screen.x.y==0.0 and screen.y.x==0.0 and screen.x.x>0.0 and screen.y.y>0.0 and maxf(screen.x.x,screen.y.y)<=3.0

func invalidate() -> void:
	stamps.clear()

func mount(host, stage) -> void:
	g=host
	g.visibility_changed.connect(invalidate)
	for role in ["back","paper","help","left","right","bottom","caption","feedback"]:
		if role=="help":
			g.add_child(stage)
			stage.mount()
		var view := Board.new()
		view.g=g
		view.role=role
		var port: SubViewport
		var face: Node2D=view
		if role in STATIC and DisplayServer.get_name()!="headless":
			# 只为四个有界区域保存像素，不为动画或透明中央区域分配全屏快照。
			port=SubViewport.new()
			port.disable_3d=true
			port.gui_disable_input=true
			port.transparent_bg=true
			port.render_target_update_mode=SubViewport.UPDATE_DISABLED
			g.add_child(port)
			port.add_child(view)
			var tile := Sprite2D.new()
			tile.texture=port.get_texture()
			tile.centered=false
			tile.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
			var blend := CanvasItemMaterial.new()
			blend.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
			tile.material=blend
			face=tile
		face.hide()
		g.add_child(face)
		layers[role]={"view":view,"port":port,"face":face,"area":Rect2(),"native":true}

func _fit(layer: Dictionary, area: Rect2) -> void:
	var port: SubViewport=layer.port
	var face: Sprite2D=layer.face
	var view: Node2D=layer.view
	var native := can_cache(_screen)
	layer.area=area
	if native!=layer.native:
		# 两个父节点都留在原顺序。超大屏改让绘图节点直接接在原输出位置。
		layer.native=native
		if native:
			face.remove_child(view)
			port.add_child(view)
			face.texture=port.get_texture()
		else:
			port.render_target_update_mode=SubViewport.UPDATE_DISABLED
			port.remove_child(view)
			port.size=Vector2i(2,2)
			face.texture=null
			face.add_child(view)
			for item in [face,view]:
				item.scale=Vector2.ONE
				item.position=Vector2.ZERO
	if not native:return
	var box := pixels(area,_screen)
	port.size=Vector2i(box.size)
	view.scale=_screen.get_scale()
	view.position=_screen.origin-box.position
	face.scale=Vector2.ONE/view.scale
	face.position=-view.position*face.scale

func _request(role: String, area: Rect2) -> void:
	var layer: Dictionary=layers[role]
	var view: Node2D=layer.view
	var face: Node2D=layer.face
	if stamps[role].is_empty():
		# 离屏画布和输出贴片分属两个视口。都暂停，避免隐藏后仍按上一页热区计算。
		if layer.port!=null:view.hide()
		face.hide()
		if role=="paper" and layer.port!=null:
			# 纸板在海湾、画册及转台不可见，不占着中央区域的颜色缓存。
			layer.port.size=Vector2i(2,2)
			layer.area=Rect2()
		return
	view._keys=_modal if role=="feedback" and not g.modal.is_empty() else _keys
	if layer.port!=null:
		if layer.area!=area:_fit(layer,area)
		view.show()
		if layer.native:layer.port.render_target_update_mode=SubViewport.UPDATE_ONCE
	face.show()
	view.queue_redraw()

func _part(role: String, state: Array = [], area: Rect2 = Rect2()) -> void:
	if stamps.get(role)==state:return
	stamps[role]=state
	_request(role,area)

func _desk(press: String) -> void:
	var pen=g.sketch
	var teach: bool=g.book.meta.teaching
	var tone: int=pen.data.coat
	var left := press if press in Layout.LEFT or press=="redo" else ""
	var right := press if press in Layout.TOOLS or press.begins_with("width/") or press=="send" else ""
	var bottom := press if press.begins_with("color/") else ""
	var step := press if press in ["step_back","step_next"] else ""
	_part("back",["studio"])
	_part("paper",["studio"],PAPER)
	_part("left",["studio",left,teach,pen.past.is_empty(),pen.future.is_empty()],DRAFT_LEFT)
	_part("right",["studio",right,pen.tool,pen.width,pen.hue,tone,pen.mirror,pen.painting_base],DRAFT_RIGHT)
	_part("bottom",["studio",bottom,pen.painting_base,tone if pen.painting_base else (-1 if pen.tool==3 else pen.hue)],TRAY)
	_part("caption",["studio",step,teach,pen.tool,pen.width,pen.hue,pen.mirror,pen.painting_base])
	var state := ["studio",pen.data.kind,pen.mirror]
	if not pen.live.is_empty():
		state.append_array([pen.live.path[-1],pen.live.radius,pen.tool,pen.hue])
	elif g.guide_active():
		# 点按示范以及已经走完的线段停在原处，无须逐帧重画。
		state.append_array([g.demo.at,g.hub.motion])
		for line in g.demo.paths:
			if g.hub.motion and line.start>g.sample_age:break
			state.append(minf(line.end,g.sample_age) if g.hub.motion and line.points.size()>1 else line.end)
	elif not pen.mirror:state=[]
	_part("help",state)

func _sea(press: String) -> void:
	var water=g.water
	var site: int=water.place
	var pearls: int=g.book.meta.pearls[site]
	_part("back",["sea",site,water.clock])
	_part("paper")
	_part("left",["sea",site,press=="place"],SEA_LEFT)
	_part("right",["sea",g.total_works,press=="album"],SEA_RIGHT)
	_part("bottom",["sea",water.mode,pearls,press if press in Layout.ACTIVE or press=="new" else ""],TRAY)
	_part("caption",["sea"] if water.crew.is_empty() else [])
	var active: bool=not water.pending.is_empty() or not water.food.is_empty() or not water.trail.is_empty() or water.first>=0
	_part("help",["sea",pearls,water.clock if pearls==7 else 0.0,g.clock if active else -1.0])

func sync() -> void:
	var screen: Transform2D=g.get_screen_transform()
	if not screen.origin.is_finite() or not screen.x.is_finite() or not screen.y.is_finite():return
	if screen!=_screen:
		_screen=screen
		for role in STATIC:
			layers[role].area=Rect2()
			stamps.erase(role)
	var signature := [g.page,g.book.meta.teaching,g.bottled,g.items.size()]
	if _layout!=signature:
		_layout=signature
		_keys=Layout.page(g)
	if _dialog!=g.modal:
		_dialog=g.modal
		_modal=Layout.modal(g)
	var press: String=g.hand.pressed
	if g.hand.slipped or not _keys.has(press) or not _keys[press].has_point(g.hand.finger):press=""
	match g.page:
		"studio":_desk(press)
		"sea":_sea(press)
		_:
			_part("back",[g.page,g.items.size()>1])
			for role in STATIC:_part(role)
			_part("help")
			_part("caption",[g.page,press,g.items.size(),g.current_index,g.bottled,g.viewer.get("kind",-1),g.published_view])
	var fx := []
	if not g.effects.is_empty():fx.append(g.clock)
	if not g.modal.is_empty():
		fx.append_array([g.modal,g.problem,g.retry_title(),g.hand.pressed,g.hand.held,g.hand.slipped,g.hand.finger])
	if not g.cue.is_empty() and g.cue_age>0:
		fx.append_array([g.page,g.cue,g.cue_age if g.hub.motion else 0.0])
	_part("feedback",fx)
