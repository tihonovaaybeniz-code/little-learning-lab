extends RefCounted
## 每行沿同一条路出发。卡片沿用游戏里的岛景和工坊图标，让孩子在下一屏认出它。
const PICTURES:={
	"paint":["18","02","07","lantern","invention","voyage","14","duet","09"],
	"math":["05","16","06","lantern","invention","voyage","18","duet","24"],
	"english":["13","14","11","lantern","invention","voyage","05","duet","10"]}
const PAPER:=[Color("#FFEDDE"),Color("#DBF7F0"),Color("#F1E8FF")]
const INK:=[Color("#8D4932"),Color("#176861"),Color("#67458A")]
const HALO:=Color("#A74736")
const SUNNY:=Color("#FFCC34")

static func layout(ui) -> void:
	ui._key("close",1123,100,86,84)
	for i in ui.h.way.cards.size():
		ui._key("route_pick/"+str(i),297+343*(i%3),213+150*(i/3),320,126)

static func home(ui) -> void:
	# 与顶部星星册留一指缝隙，气泡尖端朝向小芽。不遮盖首页的正课与热身按钮。
	var p:Vector2=ui._area("compass").get_center()
	var base:=p+Vector2(48,26)
	ui.draw_colored_polygon(PackedVector2Array([base+Vector2(-13,0),base+Vector2(13,0),base+Vector2(12,26)]),Color.WHITE)
	ui._pill_icon("compass","小芽带路","2728",Color("#FFE0EA"),27)

static func album(ui) -> void:
	var h=ui.h
	ui.plate(Rect2(78,38,1124,633),ui.cream,56,10,Color.WHITE,5)
	ui._circle("close",ui.accent,Color.WHITE,32)
	ui._icon("2728",Vector2(441,97),53)
	ui.label("想去哪里玩？",Vector2(640,96),44,ui.ink,326)
	ui._icon("2728",Vector2(839,97),53)
	var images:Array=PICTURES[h.subject]
	for i in h.way.cards.size():
		var tag:="route_pick/"+str(i)
		var r:Rect2=ui._area(tag)
		var row:int=i/3
		var card:Array=h.way.cards[i]
		var ear:bool=h.route_heard==i
		var center:Vector2=r.get_center()
		ui.plate(r,PAPER[row],34,3 if ui._down(tag) else 7,SUNNY if ear else Color.WHITE,4)
		var art:=center-Vector2(86,0)
		ui.plate(ui._box(art,119,84),Color.WHITE,18,2,Color.WHITE,1)
		ui.pic("res://"+h.subject+"/cards/"+images[i]+".webp",ui._box(art,110,77))
		var pin:=art+Vector2(43,29)
		ui.draw_circle(pin,26,Color.WHITE)
		ui._icon("1f50a" if ear and h.speaking() else card[2],pin,39)
		ui.label(card[0],center+Vector2(62,-21),32,INK[row],161)
		ui.label(card[1],center+Vector2(62,22),22,ui.ink,158)
	ui._icon("1f50a",Vector2(384,621),43)
	ui.label("按住听一听，轻点跟着星星走",Vector2(665,621),29,ui.BERRY,488)

static func light(ui) -> void:
	var h=ui.h
	var key:String=h.way.target(h)
	if key.is_empty() or not ui.boxes.has(key):return
	var r:Rect2=ui.boxes[key]
	# 亮边和星星均不接管触点。关动态时保留静态轮廓，关声音时同样可以找到目标。
	var wave:float=sin(ui.phase*4.4) if h.motion else 0.0
	var halo:=r.grow(8+1.5*wave)
	ui.plate(halo.grow(3),Color.TRANSPARENT,halo.size.y*.5+3,0,HALO,4)
	ui.plate(halo,Color.TRANSPARENT,halo.size.y*.5,0,SUNNY,7)
	var tip:=Vector2(r.end.x-12 if r.get_center().x<820 else r.position.x+12,r.get_center().y)
	ui.draw_circle(tip,26+wave*2,HALO)
	ui.draw_circle(tip,23+wave*2,Color.WHITE)
	ui.star(tip,21.0+wave*2,SUNNY)
