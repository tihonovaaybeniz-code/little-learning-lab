extends "res://math/voyage/icons.gd"
## 主画布仅覆盖路标和控制台。场景、回看、地图共享同一个三维视口。
const Signs=preload("res://math/voyage/signs.gd")
const Dashboard=preload("res://math/voyage/dashboard.gd")
const Layout=preload("res://math/voyage/layout.gd")
const Lane=preload("res://math/voyage/roadway.gd")
const Routes=preload("res://math/voyage/routes.gd")
const BUTTONS:={
	"map":["地图",TEAL],"book":["回看",SEA],"undo":["倒回",SOFT],"repeat":["重复",PLUM],
	"mode":["排路线",TEAL],"go":["出发",GREEN],"course":["接送任务",TEAL],"free":["自由开车",GREEN],
	"heart":["收藏",RED],"again":["再来",SOFT],"advance":["下一趟",GREEN],"paint":["换色",PLUM],
	"compare":["",TEAL],"return":["返回",TEAL],"recent":["最近",SEA],"saved":["收藏",RED],
	"resume":["接着开",GREEN],"previous":["",TEAL],"following":["",TEAL],"play":["播放",GREEN],
	"stop":["收起",SOFT],"drive":["去这个街区",GREEN],"remove":["收起收藏",SOFT]
}
# 整张主画布仍由主控调度。三层子节点只缓存原始矢量命令，沿用同一坐标和字形。
enum Sheet { ROAD, PANEL, HINT }
class Layer extends "res://common/surface.gd":
	var model
	var sheet:int

	func _draw() -> void:
		if model.active and model.run!=null:model.art.draw_layer(self,sheet)

var layers:=[]
var last_stop:=Vector2.ZERO
var last_seats:=[]
var last_guide:=""
var last_feedback:=""
var last_confirm:=""
var last_motion:=true
var last_pair:=false
var signs:=Signs.new()
var dashboard:=Dashboard.new()

func _icon(g,id:String,p:Vector2,r:float,n:int) -> void:
	match id:
		"map":chart(g,p,r)
		"book","recent":
			box(g,p,Vector2(1.73,1.39)*r,.21*r,PAPER)
			for i in [-1,1]:
				box(g,p+Vector2(.81*i,-.07)*r,Vector2(.17,1.12)*r,.06*r,SUN)
			patch(g,[p+Vector2(-.28,-.45)*r,p+Vector2(.44,0)*r,p+Vector2(-.28,.45)*r],TEAL)
		"undo":undo(g,p,r,WHITE)
		"repeat":
			var head:int=0 if g.model.run.tape.is_empty() else g.model.run.tape.back()
			for s in [-1,1]:arrow(g,p+Vector2(s*.47,0)*r,Lane.AXIS[head],r*.58,WHITE)
		"mode":
			if g.model.run.coding:hand(g,p-Vector2(7,17),.59)
			else:
				for j in 3:
					var q:=p+Vector2((j-1)*.73,0)*r
					box(g,q,Vector2(.68,.94)*r,.15*r,WHITE)
					arrow(g,q,Lane.AXIS[[0,3,0][j]],r*.29,TEAL)
		"go":play(g,p,r,g.model.running)
		"free","course","resume","drive":coach(g,p,r,HONEY)
		"heart","saved","remove":heart(g,p,r,WHITE)
		"paint":palette(g,p,r)
		"again":undo(g,p,r,WHITE)
		"advance","following":arrow(g,p,Vector2.RIGHT,r,WHITE)
		"return","previous":arrow(g,p,Vector2.LEFT,r,WHITE)
		"play":play(g,p,r)
		"stop":box(g,p,Vector2.ONE*r*1.38,r*.21,WHITE)
		"compare":
			match n:
				0:friend(g,p,r,0)
				1:
					for side in [-1,1]:
						box(g,p+Vector2(0,side*.26)*r,Vector2(1.42,.24)*r,r*.12,WHITE)
				2:
					ball(g,p,r*.97,WHITE)
					chair(g,p,r*.76)

func _button(g,key:String) -> void:
	var id:=key.get_slice("/",0)
	if not BUTTONS.has(id):return
	var n:=int(key.get_slice("/",1)) if key.contains("/") else 0
	var spec:Array=BUTTONS[id]
	var title:String=spec[0]
	var color:Color=spec[1]
	if id=="mode" and g.model.run.coding:title="点着开"
	if id=="go":
		if g.model.running:title="暂停"
		elif g.model.movie:title="播放"
		elif g.model.run.tape.is_empty():color=TEAL
	if id=="again" and g.model.run.road.free and g.model.run.parked(g.model.run.car):title="新一趟"
	if id=="advance" and g.model.run.road.id==Routes.COUNT-1:title="回地图"
	if id=="compare":
		title=["乘客多","一样多","空座多"][n]
		color=[TEAL,PLUM,DEEP][n]
	if id=="heart":
		var card:Dictionary=g.model.item if g.model.page==Layout.BOOK else g.model.run.clip()
		if g.model.store.has_star(card):title="已收藏"
	if key==g.model.confirm:
		color=RED
		title="确认" if id=="again" else "确认收起"
	var selected:bool=g.model.page==Layout.BOOK and ((id=="recent" and not g.model.stars) or (id=="saved" and g.model.stars))
	var border:=SUN if selected else WHITE
	var pressed:bool=g.model.hands.key==key and not g.model.hands.wandering
	var rect:Rect2=g.model.controls.boxes[key]
	var enabled:bool=not g.model.controls.locked or (g.model.controls.can_pause and id=="go")
	if not enabled:color=color.lerp(Color("#adadbe"),.65)
	if pressed:
		rect.position.y+=3
		color=color.darkened(.09)
	g.plate(rect,color,25,2 if pressed else 5,border,4 if selected else 3)
	var p:=rect.get_center()
	if title.is_empty():_icon(g,id,p,23,n)
	elif rect.size.x<=145:
		_icon(g,id,p-Vector2(0,14),20.7,n)
		g.label(title,p+Vector2(0,21),25,WHITE,rect.size.x-12)
	else:
		var text_w:=minf(rect.size.x-58,title.length()*28)
		_icon(g,id,p-Vector2(text_w*.5+7,0),21,n)
		g.label(title,p+Vector2(23,0),28,WHITE,text_w)

func _quiet(g) -> void:
	var task:String=g.model.run.question.get("kind","")
	if task=="":return
	var p:=Vector2(1088,646)
	if task=="compare":
		g.label("先配一配，再选一选",p,27,DEEP,311)
	else:
		var n:int=g.model.run.mask_count(g.model.run.lights)
		ball(g,p-Vector2(47,0),28,GREEN,WHITE,3)
		g.label(str(n),p-Vector2(47,0),29,WHITE,48)
		g.label("盏灯",p+Vector2(28,0),28,INK,93)

func attach(model) -> void:
	if not model.is_inside_tree():return
	for sheet in [Sheet.ROAD,Sheet.PANEL,Sheet.HINT]:
		var layer:=Layer.new()
		layer.model=model
		layer.sheet=sheet
		layers.append(layer)
		model.add_child(layer)

# 版面改变、按压或拖放时三层一起更新。同帧中的多次请求由 CanvasItem 合并。
func refresh() -> void:
	for layer in layers:layer.queue_redraw()

# 计时器和行驶阶段会在没有触摸的情况下变化。只在相应状态改变时重建所在层。
func sync(model) -> void:
	if layers.is_empty():return
	if model.page!=Layout.MAP:
		var step:Dictionary=model.scene.phase
		if step.at!=last_stop:
			last_stop=step.at
			layers[Sheet.ROAD].queue_redraw()
		# 每个步态都有独立座位快照，停车后按车厢的最终状态展示。
		if step.seats!=last_seats:
			last_seats=step.seats
			layers[Sheet.PANEL].queue_redraw()
	if last_confirm!=model.confirm or last_pair!=model.paired:
		last_confirm=model.confirm
		last_pair=model.paired
		layers[Sheet.PANEL].queue_redraw()
	var motion:bool=model.hub.motion
	var hint:bool=not model.guide.is_empty() or not model.feedback.is_empty()
	var moving:bool=motion and (hint or model.page==Layout.MAP or (model.page==Layout.DRIVE and model.finished))
	if moving or last_guide!=model.guide or last_feedback!=model.feedback or last_motion!=motion:
		last_guide=model.guide
		last_feedback=model.feedback
		last_motion=motion
		layers[Sheet.HINT].queue_redraw()

func draw_layer(g,sheet:int) -> void:
	var model=g.model
	match sheet:
		Sheet.ROAD:
			g.plate(Layout.RAIL,PAPER,32,5,WHITE,3)
			if model.page==Layout.MAP:signs.atlas(g)
			else:signs.road(g)
		Sheet.PANEL:
			match model.page:
				Layout.DRIVE:
					dashboard.road(g)
					_quiet(g)
				Layout.MAP:dashboard.atlas(g)
				Layout.BOOK:dashboard.album(g)
			for key in model.controls.boxes:_button(g,key)
		Sheet.HINT:
			if model.page==Layout.MAP:signs.pointer(g)
			elif model.page==Layout.DRIVE and model.finished:dashboard.twinkle(g)
			signs.guide(g)
