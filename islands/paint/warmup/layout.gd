extends RefCounted
## 所有可摸位置都按未按下时的轮廓命中。按钮和实际画区隔开一段，抬手不碰到别的工具。
const Route := preload("res://paint/warmup/route.gd")
const SCREEN := Rect2(0,96,1280,624)
const SKY := Rect2(0,96,1280,480)
const KEEP := Rect2(-8,90,1296,498)
const FLY := {
	"chart":Rect2(28,592,134,102),"undo":Rect2(176,592,92,102),"redo":Rect2(276,592,92,102),
	"pen0":Rect2(384,592,92,102),"pen1":Rect2(486,592,92,102),
	"pen2":Rect2(588,592,92,102),"pen3":Rect2(690,592,92,102),
	"fresh":Rect2(798,592,106,102),"show":Rect2(920,592,152,102),"next":Rect2(1088,592,164,102)
}
const WATCH := {
	"edit":Rect2(30,592,193,102),"toggle":Rect2(242,592,168,102),
	"seek":Rect2(432,592,592,102),"again":Rect2(1044,592,204,102)
}
const TRACK := Rect2(468,641,520,12)
const DISMISS := Rect2(1146,111,100,90)
const DIALOG := Rect2(286,199,708,343)
const ASK := {"stay":Rect2(350,410,268,92),"apply":Rect2(662,410,268,92)}
const DASH := ["彩虹","泡泡","花瓣","星星"]
const COLORS := [Color("#FF6C7C"),Color("#15B9BF"),Color("#E970A6"),Color("#9470D9")]

static func tab(i:int) -> Rect2:
	return Rect2(34+222*i,111,210,90)

static func card(n:int) -> Rect2:
	return Rect2(54+397*(n%3),217+233*(n/3),378,215)

static func hit(mode:String,p:Vector2) -> String:
	if not SCREEN.has_point(p):return ""
	if mode=="chart":
		if DISMISS.has_point(p):return "close"
		for i in 5:
			if tab(i).has_point(p):return "tab"+str(i)
		for i in 6:
			if card(i).has_point(p):return "card"+str(i)
		return ""
	if mode in ["reset","swap"]:
		for key in ASK:
			if ASK[key].has_point(p):return key
		return "" if DIALOG.has_point(p) else "shade"
	var buttons:=WATCH if mode=="watch" else FLY
	for key in buttons:
		if buttons[key].has_point(p):return key
	if mode=="fly" and SKY.has_point(p):return "sky"
	return ""

static func seek_ratio(p:Vector2) -> float:
	return clampf((p.x-TRACK.position.x)/TRACK.size.x,0.0,1.0)

static func slot(tab_index:int,cell:int) -> int:
	return tab_index*6+cell

static func tail(tag:String) -> int:
	return int(tag.right(1))
