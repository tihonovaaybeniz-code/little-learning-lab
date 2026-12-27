extends "res://common/surface.gd"
## 把六份不会单独变动的图案、编号和课名放在同一张小画布上。
## 只在换岛或进度变化时重绘，省去每帧为蜡笔笔迹和装饰重复计算几何形状。
const CELL:=Vector2(200,160)
const CENTER:=Vector2(100,62)
const SCALE:=2.0
const GOLD:=Color("#FFC136")
const CORAL:=Color("#F66558")
var board
var sheet:SubViewport
var texture:ViewportTexture
var lessons:Array=[]
var stamp:=""
var marks:Array=[]
var underway:Array=[]
var selected:=""

func install(host:Node) -> void:
	board=host
	accent=host.hud.accent
	sheet=SubViewport.new()
	sheet.size=Vector2i(CELL*Vector2(3,2)*SCALE)
	sheet.transparent_bg=true
	sheet.disable_3d=true
	sheet.gui_disable_input=true
	sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(sheet)
	sheet.add_child(self)
	scale=Vector2.ONE*SCALE
	texture=sheet.get_texture()

func load_page(page:Dictionary,force:bool=false) -> void:
	marks=board.user.marks(board.world)
	selected=board.next.id
	underway=[]
	for entry in page.lessons:underway.append(board.progress_hint(entry.id))
	var id:=str(page.id,"/",marks,"/",selected,"/",underway)
	if stamp==id and not force:return
	lessons=page.lessons
	stamp=id
	sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _box(here:Vector2,w:float,height:float) -> Rect2:
	var size:=Vector2(w,height)
	return Rect2(here-size*.5,size)

func _draw() -> void:
	for i in lessons.size():
		var here:=Vector2(i%3,i/3)*CELL+CENTER
		var lesson:Dictionary=lessons[i]
		var c:Color=GOLD if marks[i] else (CORAL if lesson.id==selected else accent)
		plate(_box(here,91,87),cream,44,7,c,5)
		if board.badges!=null:board.badges.draw(self,lesson,here,70.0)
		var order:=here-Vector2(35,27)
		plate(_box(order,37,37),c,19,2,Color.WHITE,2)
		label(str(i+1),order,23,Color.WHITE)
		if marks[i]:
			star(here+Vector2(35,-26),23,Color.WHITE)
			star(here+Vector2(35,-26),18,GOLD)
		if not underway[i].is_empty():
			# 书签固定在右下，给右上方已获的星星留位置。
			var tab:=here+Vector2(48,26)
			plate(_box(tab,90,34),Color("#246F76"),17,2,Color.WHITE,2)
			label(underway[i],tab,20,Color.WHITE,81)
		var cap:=here+Vector2(0,61)
		plate(_box(cap,178,43),cream,22,4,Color.WHITE,2)
		label(lesson.name,cap,25,ink,161)

func place(canvas:CanvasItem,i:int,here:Vector2) -> void:
	var origin:=Vector2(i%3,i/3)*CELL
	canvas.draw_texture_rect_region(texture,Rect2(here-CENTER,CELL),Rect2(origin*SCALE,CELL*SCALE))
