extends "res://paint/sheet.gd"

## 页面画片使用书本的全局坐标。静止的纸景、会表演的纸偶和孩子的画分层，
## 把笔迹夹在物体和前景之间。只有纸偶做位移，保存的笔迹始终保持纸上坐标。
const SAGE := Color("#68b385")
const AQUA := Color("#3fb5bf")
const PLUM := Color("#735590")
const BLUEBERRY := Color("#454775")
const PLASTER := Color("#fff3d7")
const CLAY := Color("#d8855f")
const PEONY := Color("#ef7080")
const MAUVE := Color("#a98ddd")
const LAKE := Color("#579fd5")
const BUTTER := Color("#ffe28b")
const EDGE := Color("#75454a")
const DEEP := Color("#3b3758")
const PAPER := Color("#fffaf0")

var id := ""
var layers := []
var bound := false
var goals := []
var rule := ""
var stamp := ""
var pen := "jelly"
var thickness := 14.0
var stamp_size := 17.0
var space := 48.0
var palette := [ROSE, ORANGE, TEAL, PURPLE]
var sound := "brush"
var need := 0
var axis := 0.0
var mirror_area := Rect2(255,183,842,307)
var joint := Rect2()
var rotor := Vector2.ZERO

func swatches(c1: Color, c2: Color, c3: Color, c4: Color) -> void:
	palette = [c1,c2,c3,c4]

func place(effect: String = "", pivot: Vector2 = Vector2.ZERO, delta: Vector2 = Vector2.ZERO,
		with_ink: bool = false, delay: float = 0.0, duration: float = 1.05) -> void:
	if not art.is_empty() or with_ink:
		layers.append({"art":art, "effect":effect, "pivot":pivot, "delta":delta,
			"ink":with_ink, "delay":delay, "duration":duration})
	art = []
	bound = bound or with_ink

# 一块砖、一个鼓点也有自己的回应。触发条件只来自已经落下的笔迹。
func respond(index: int, amount: int = 1) -> void:
	layers[-1].goal=index
	layers[-1].amount=amount

func paint_here() -> void:
	place("",Vector2.ZERO,Vector2.ZERO,true)

# 把物件和它身上的笔迹夹在同一层，转风车时转的是孩子画的叶片。
# 画在物件外的装饰留在纸上，长线不会因自动切段而断开。
func carry(mode: String, center: Vector2, region: Rect2) -> void:
	joint=region
	if mode=="rotor":rotor=center
	place(mode,center,Vector2.ZERO,true,0,1.28)

func carries(p: Vector2, r: float) -> bool:
	if rotor!=Vector2.ZERO:
		return p.distance_to(rotor)+r<=joint.size.x*.5
	return joint.grow(-r).has_point(p)

func carries_line(mark: Dictionary) -> bool:
	for p in mark.points:
		if not carries(p,mark.width*.66+1.8):return false
	return true

func complete() -> void:
	if bound:place()
	else:paint_here()
	if need==0:need=goals.size()

# 点彩区域保留每一颗点的真实位置。分开计算两个翅膀或布料两端，避免只在一侧涂满。
func scatter(symbol: String, area: Rect2, demo: Array, count: int = 3,
		r: float = 17, gap: float = 48, fx: String = "stamp") -> void:
	rule="dots"
	stamp=symbol
	stamp_size=r
	space=gap
	sound=fx
	goals.append({"zone":area,"guide":pts(demo),"count":count,"snap":0.0})

# 安装在物体上的零件用宽松吸附。可一口气沿整排划过，也可逐个放置。
func sockets(symbol: String, coords: Array, r: float, reach: float = 66.0,
		required: int = 0, fx: String = "stamp") -> void:
	rule="sockets"
	stamp=symbol
	stamp_size=r
	need=required
	sound=fx
	for p in pts(coords):
		goals.append({"zone":Rect2(p-Vector2.ONE*reach,Vector2.ONE*reach*2.0),
			"guide":PackedVector2Array([p]),"count":1,"snap":reach})

# 勾线只判断是否在相关位置动了笔，无需描准轮廓。轻点可盖上参考形状。
func contour(guide: PackedVector2Array, reach: float = 57, style: String = "jelly",
		w: float = 14, fx: String = "brush") -> void:
	rule="lines"
	pen=style
	thickness=w
	sound=fx
	var box_area := Rect2(guide[0],Vector2.ZERO)
	for p in guide:box_area=box_area.expand(p)
	goals.append({"zone":box_area.grow(reach),"guide":guide,"count":1,"snap":reach})

# 长路线按弧长切成几段。手指连续移动可以一笔画完，分段点按也能连接。
func journey(guide: PackedVector2Array, pieces: int = 3, reach: float = 74,
		style: String = "jelly", w: float = 16, fx: String = "brush") -> void:
	var path_length := 0.0
	for i in range(1,guide.size()):path_length+=guide[i-1].distance_to(guide[i])
	var slice := PackedVector2Array([guide[0]])
	var moved := 0.0
	for i in range(1,guide.size()):
		var a := guide[i-1]
		var b := guide[i]
		var distance := a.distance_to(b)
		var cut := path_length*(goals.size()+1)/float(pieces)
		while goals.size()+1<pieces and moved+distance>=cut:
			var p := a.lerp(b,(cut-moved)/maxf(distance,.01))
			if p.distance_squared_to(slice[-1])>.01:slice.append(p)
			contour(slice,reach,style,w,fx)
			slice=PackedVector2Array([p])
			cut=path_length*(goals.size()+1)/float(pieces)
		if b.distance_squared_to(slice[-1])>.01:slice.append(b)
		moved+=distance
	contour(slice,reach,style,w,fx)
	rule="road"

# 自由画只建议画面中的位置，示例形状只在孩子主动点提示时完整演示。
func invent(area: Rect2, example: PackedVector2Array, symbol: String, r: float = 24,
		style: String = "jelly", w: float = 13) -> void:
	rule="free"
	stamp=symbol
	pen=style
	thickness=w
	stamp_size=r
	goals.append({"zone":area,"guide":example,"count":2,"snap":0.0})

func reflect(line: float, area: Rect2) -> void:
	axis=line
	mirror_area=area

func twin(p: Vector2) -> Vector2:
	return Vector2(2*axis-p.x,p.y) if axis>0 else Vector2(p.x,-2*axis-p.y)

func logical_point(p: Vector2) -> Vector2:
	if axis>0 and p.x>axis and mirror_area.has_point(p):return twin(p)
	return p

func target(index: int, progress: int = 0) -> Vector2:
	var task: Dictionary=goals[index]
	var trail: PackedVector2Array=task.guide
	if rule=="dots":return trail[clampi(progress,0,trail.size()-1)]
	if rule=="free":return task.zone.get_center()
	if trail.size()==1:return trail[0]
	# 长线只有两个端点时也选弧长中点，避免点在两段接头，取整后误命中相邻段。
	var middle := _along(trail,.50)
	if rule=="road" and absf(middle.x-640)<20:return _along(trail,.32)
	return middle

func _along(trail: PackedVector2Array, fraction: float) -> Vector2:
	var remaining := 0.0
	for j in range(1,trail.size()):remaining+=trail[j-1].distance_to(trail[j])*fraction
	for j in range(1,trail.size()):
		var length := trail[j-1].distance_to(trail[j])
		if remaining<=length:return trail[j-1].lerp(trail[j],remaining/maxf(.01,length))
		remaining-=length
	return trail[-1]

func distance_to_goal(p: Vector2, index: int) -> float:
	var task: Dictionary=goals[index]
	var trail: PackedVector2Array=task.guide
	if rule=="sockets":return p.distance_to(trail[0])
	if rule in ["dots","free"]:
		var zone: Rect2=task.zone
		return 0.0 if zone.has_point(p) else INF
	if not task.zone.has_point(p):return INF
	var nearest := INF
	for k in range(1,trail.size()):
		var a := trail[k-1]
		var v := trail[k]-a
		var closest := a+v*clampf((p-a).dot(v)/maxf(.001,v.length_squared()),0,1)
		nearest=minf(nearest,p.distance_squared_to(closest))
	return sqrt(nearest)

func closest(p: Vector2, skip: Array = []) -> int:
	var q := logical_point(p)
	var best := -1
	var distance := INF
	for i in goals.size():
		if i in skip:continue
		var d := distance_to_goal(q,i)
		if d<=goals[i].snap and d<distance:
			best=i
			distance=d
	return best
