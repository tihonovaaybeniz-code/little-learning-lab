extends RefCounted
## 绘制、触控和动作示范共用同一套位置。画窗边框不占用相邻的画笔热区。
const CENTERS := [Vector2(326,340),Vector2(954,340)]
const WHEELS := [Vector2(180,360),Vector2(1100,360)]
const TOY := Vector2(640,346)
const GLASS := 184.0
const REACH := 203.0
const ROTOR := 119.0
const BUTTONS := {
	"idea":Rect2(573,118,134,92),
	"join":Rect2(573,271,134,138),
	"ghost":Rect2(582,460,116,93),
	"shelf":Rect2(582,604,116,90),
	"peek":Rect2(76,127,208,94),
	"sun":Rect2(996,127,208,94),
	"edit":Rect2(55,592,250,95),
	"new":Rect2(975,592,250,95),
	"prev":Rect2(55,592,250,95),
	"next":Rect2(975,592,250,95),
	"return":Rect2(503,602,274,90)
}
const PANELS := {
	"edit":["idea","join","ghost","shelf"],
	"lit":["peek","sun","edit","new","shelf"],
	"shelf":["peek","sun","prev","next","return"]
}
const TOOLS := ["line","bead","stamp","repeat","undo"]
const SWATCH := [Color("#FA4455"),Color("#FFBF26"),Color("#88CA32"),Color("#13B69B"),Color("#3985ED"),Color("#A75AE5")]

static func center_of(side: int, name: String, n: int = -1) -> Vector2:
	var x := 0.0
	var y := 647.0
	if name in TOOLS:
		x=56.0
		y=156.0+92.0*TOOLS.find(name)
	else:
		# 两侧色盘都按从左到右的顺序，重做放在各自最外端。
		if name=="redo":x=54.0
		else:x=54.0+80.0*((n+1) if side==0 else (6-n))
	return Vector2(x if side==0 else 1280.0-x,y)

static func hit(page: String, p: Vector2, many: bool = true) -> Dictionary:
	if not p.is_finite() or p.x<0 or p.x>1280 or p.y<100 or p.y>710:return {}
	var side := 0 if p.x<640 else 1
	for k in PANELS[page]:
		if not many and k in ["prev","next"]:continue
		if BUTTONS[k].has_point(p):return {"kind":k,"side":-1,"index":-1}
	if page=="edit":
		if p.distance_to(CENTERS[side])<=REACH:
			return {"kind":"draw","side":side,"index":-1}
		for tool in TOOLS:
			if p.distance_to(center_of(side,tool))<=44:
				return {"kind":tool,"side":side,"index":-1}
		for i in range(-1,SWATCH.size()):
			var name := "redo" if i==-1 else "hue"
			var off := (p-center_of(side,name,i)).abs()
			if off.x<=39.5 and off.y<=44.0:
				return {"kind":name,"side":side,"index":i}
	else:
		if p.distance_to(WHEELS[side])<=ROTOR+14:
			return {"kind":"turn","side":side,"index":0}
		# 大窗两边也能直接拨，触点穿过中线仍然只转原来的那一层。
		if p.distance_to(TOY)<=237:
			return {"kind":"turn","side":side,"index":1}
	return {}

static func aim(action: Dictionary) -> Vector2:
	var key: String=action.kind
	if key=="draw":return CENTERS[action.side]
	if key=="turn":return WHEELS[action.side] if action.index==0 else TOY
	if action.side<0:return BUTTONS[key].get_center()
	return center_of(action.side,key,action.index)
