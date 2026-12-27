extends RefCounted
## 工具、图纸、展柜都由同一张表提供绘制范围和命中范围。主控独占顶部 96 像素。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const Lens=preload("res://math/outing/lens.gd")
const SITE:=0
const FREE:=1
const ALBUM:=2
const VIEW:=3
const BIN:=7
const SLOT_COUNT:=6
const RIGHT:=Rect2(852,104,407,593)
const BLUEPRINT:=Rect2(870,204,370,190)
const FOOT:=658
var buttons:=[]
var slots:={}

func button(id:String,x:float,y:float,w:float,h:float,label:String="",enabled:bool=true) -> void:
	var p:=Vector2(x,y)
	var size:=Vector2(w,h)
	var item:={"id":id,"at":p,"rect":Rect2(p-size*.5,size),"label":label,"enabled":enabled}
	slots[id]=item
	buttons.append(item)

func hit(p:Vector2) -> String:
	for item in buttons:
		if item.rect.has_point(p):return item.id if item.enabled else ""
	if not slots.has("album_back") and Lens.AREA.grow(5).has_point(p):return "field"
	return ""

func at(id:String) -> Vector2:
	if not slots.has(id):return Vector2.ZERO
	return slots[id].at

func build(g) -> void:
	buttons.clear()
	slots.clear()
	if g.page==ALBUM:
		_album(g)
		return
	var c:Dictionary=g.state.card
	var coat:bool=g.page==VIEW
	var free:bool=g.page==FREE
	button("mascot",66,536,108,147,c.title)
	if not coat and c.mode!=C.TURN:button("reset",66,151,96,86,"重搭",not g.state.empty())
	button("overhead",66,255,96,87,"俯视" if g.scene.lens.mode!=Lens.TOP else "立体")
	if not coat and not g.finished:
		if c.mode==C.COUNT:button("layer",66,360,96,87,"全部" if g.scene.layer==c.size.y-1 else "分层")
		elif g.tool!=BIN and B.TURNS[g.tool]>1:button("spin",66,360,96,87,"转积木")
	if not coat:
		button("undo",60,FOOT,98,81,"撤销",not g.state.past.is_empty())
		button("redo",168,FOOT,98,81,"重做",not g.state.future.is_empty())
	else:button("to_album",114,FOOT,202,81,"回到展柜")
	button("turn_left",278,FOOT,101,81,"左面")
	button("look",407,FOOT,132,81,"立体" if g.scene.lens.mode!=Lens.TILT else "平视")
	button("turn_right",536,FOOT,101,81,"右面")
	if not coat:
		button("home",660,FOOT,127,81,"回图纸" if free else "自由搭")
		button("album",785,FOOT,102,81,"展柜")
	else:
		button("prior_item",657,FOOT,110,81,"上一件",g.store.count()>1)
		button("next_item",777,FOOT,110,81,"下一件",g.store.count()>1)
	if g.page==SITE:
		button("prev",909,155,80,80)
		button("title",1055,155,199,80,c.title)
		button("next",1201,155,80,80)
	else:button("title",1055,155,366,80,"自由建造" if free else "我的作品")
	if coat:
		button("bring",1055,483,328,88,"带回去搭")
		button("hide",1055,FOOT,333,78,"收起这件")
		return
	if free:
		for i in B.PAINT.size():button("paint/"+str(i),939+116*(i%3),250+91*floori(i/3.0),103,81)
		for k in 8:button("tool/"+str(k),917+92*(k%4),450+98*floori(k/4.0),85,89,"拿回" if k==BIN else B.TOOLS[k])
		button("save",1055,FOOT,354,78,"放进展柜")
		return
	if c.mode==C.COPY:button("model",1055,301,370,184)
	elif c.mode in [C.TURN,C.SHADOW]:
		var n:int=c.plans.size()
		var width:=370.0/n
		for i in n:button("plan/"+str(i),870+width*(i+.5),301,width-6,184)
	else:button("tray",1055,301,370,184)
	if g.finished:
		button("star",966,501,171,147,"收藏")
		button("again",1146,501,171,147,"再试试")
		button("advance",1055,FOOT,354,78,"下一张" if c.stage<2 else "回到小岛")
		return
	match c.mode:
		C.COUNT:
			button("minus",963,503,158,135,"拿一颗",g.state.beads>0)
			button("plus",1148,503,158,135,"放一颗",g.state.beads<g.state.MAX_BEADS)
		C.TURN:button("turn_more",1055,501,357,159,"换个方向")
		_:
			var choices:Array=c.inventory.keys()
			choices.append(BIN)
			var span:=368.0/choices.size()
			for i in choices.size():
				var id:int=choices[i]
				button("tool/"+str(id),871+span*(i+.5),500,span-8,178,"拿回" if id==BIN else B.TOOLS[id])
	button("check",1055,FOOT,354,78,"对一对")

func _album(g) -> void:
	button("album_back",89,151,135,78,"返回")
	button("restore",1101,151,269,78,"放回展柜",not g.store.hidden.is_empty())
	button("prev_page",64,426,86,110)
	button("next_page",1216,426,86,110)
	for i in SLOT_COUNT:
		var slot:int=g.shelf_page*SLOT_COUNT+i
		button("display/"+str(slot),295+(i%3)*345,313+235*floori(i/3.0),323,216)
