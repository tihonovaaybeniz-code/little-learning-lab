extends RefCounted
## 从手指到镜面、模型落点和示范轨迹都使用同一套逻辑坐标。
const EYE := Vector2(542,352)
const GLASS := 212.0
const REACH := 221.0
const TUBE := Vector2(1028,227)
const DIAL := Vector2(922,459)
const LAMP := Vector2(1134,459)
const STAGE := Vector2(640,405)
const ZOOM := 1.17
const PAPER := Rect2(0,98,1280,622)
const PETALS := [3,4,5,6,8]
const SWATCH := [Color("#F14F73"),Color("#FFAC25"),Color("#70BD43"),Color("#08AFAA"),Color("#3683ED"),Color("#AC58D8")]
const SWING := [0.0,0.0,18.0,10.0,6.0,14.0]
const RADIUS := [10.0,11.0,18.0,23.0,22.0,22.0]
const EDIT := {
	"undo":Rect2(36,608,104,88),"redo":Rect2(151,608,104,88),
	"tube":Rect2(822,113,412,245),"dial":Rect2(822,369,199,212),
	"lamp":Rect2(1037,369,196,212),"book":Rect2(822,608,193,88),
	"open":Rect2(1030,608,207,88)
}
const ALBUM := {"close":Rect2(1024,123,193,80)}
const SHOW := {
	"play":Rect2(74,203,203,144),"return":Rect2(74,462,203,144),
	"save":Rect2(1003,203,203,144),"fresh":Rect2(1003,462,203,144)
}
const ARCHIVE := {
	"play":SHOW.play,"return":SHOW.return,"prev":SHOW.save,"next":SHOW.fresh
}
const ASK := {"stay":Rect2(375,502,239,88),"replace":Rect2(666,502,239,88)}

static func box(center:Vector2,size:Vector2) -> Rect2:
	return Rect2(center-size*0.5,size)

static func brush(i:int) -> Vector2:
	return Vector2(86+116*(i%2),187+149*(i/2))

static func color_at(i:int) -> Vector2:
	return Vector2(316+86*i,652)

static func slot(i:int) -> Vector2:
	return Vector2(205+i*290,354)

static func card(i:int) -> Rect2:
	return Rect2(slot(i).x-132,218,264,305)

static func collection(i:int) -> Rect2:
	return Rect2(slot(i).x-132,537,264,111)

static func mini(i:int) -> Vector2:
	return collection(i).get_center()-Vector2(72,0)

static func index(tag:String) -> int:
	return int(tag.right(1))

static func hit(page:String,p:Vector2,many:bool=true) -> String:
	if not p.is_finite() or not PAPER.has_point(p):return ""
	var targets:Dictionary
	match page:
		"edit":
			if inside(p):return "draw"
			for i in 6:
				if box(brush(i),Vector2(108,137)).has_point(p):return "tool"+str(i)
				if box(color_at(i),Vector2(84,91)).has_point(p):return "hue"+str(i)
			targets=EDIT
		"book":
			for i in 4:
				if card(i).has_point(p):return "page"+str(i)
				if collection(i).has_point(p):return "kept"+str(i)
			targets=ALBUM
		"bloom","archive":
			if p.distance_to(STAGE)<=245*ZOOM:return "spin"
			targets=SHOW if page=="bloom" else ARCHIVE
		"ask":targets=ASK
		_:return ""
	for key in targets:
		if not many and key in ["prev","next"]:continue
		if targets[key].has_point(p):return key
	return ""

static func inside(p:Vector2) -> bool:
	return p.is_finite() and p.distance_squared_to(EYE)<=REACH*REACH

static func slip(angle:float,tool:int) -> float:
	# 墨迹固定在后片，活动珠片沿弧槽轻摆。不同弧槽的行程不同，同一角度必定回到原位。
	return -float(SWING[tool])*sin(deg_to_rad(angle*2.0))

static func loose(point:Vector2,angle:float,tool:int) -> Vector2:
	return point.rotated(deg_to_rad(slip(angle,tool))) if tool>=2 else point

static func local(p:Vector2,angle:float,tool:int) -> Vector2:
	# 落笔先逆转圆镜，再逆转活动槽，保证珠片恰好落在手边。
	var limit := GLASS-float(RADIUS[tool])-1.0
	return (p-EYE).rotated(-deg_to_rad(angle+slip(angle,tool))).limit_length(limit).round()

static func screen(point:Vector2,angle:float,tool:int=0) -> Vector2:
	return EYE+point.rotated(deg_to_rad(angle+slip(angle,tool)))

static func folded(point:Vector2,petals:int) -> Vector2:
	# 两面小镜子夹角为 π/n。先找落在哪对镜片，再把左右两半对折。
	# 压到同一小扇面后，越过镜缝的笔迹可以连续折返。镜面材质使用相同约定。
	if point==Vector2.ZERO:return Vector2.ZERO
	var half := PI/petals
	var phi := absf(fposmod(point.angle()+PI*0.5+half,2.0*half)-half)
	return Vector2.from_angle(phi)*point.length()

static func copies(point:Vector2,petals:int,angle:float,tool:int=0) -> PackedVector2Array:
	var a := folded(loose(point,angle,tool),petals).angle()
	var radius := point.length()
	# 靠近镜缝的两个标记不足半像素时只留一个，优先保留手指所在的那一份。
	var result:=PackedVector2Array([point.rotated(deg_to_rad(angle+slip(angle,tool)))])
	for i in petals:
		for side in [-1.0,1.0]:
			var theta:float = deg_to_rad(angle)-PI*0.5+TAU*i/petals+side*a
			var p := Vector2.from_angle(theta)*radius
			var unique := true
			for each in result:
				if each.distance_squared_to(p)<0.25:
					unique=false
					break
			if unique:result.append(p)
	return result
