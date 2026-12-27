extends RefCounted
## 两座转台和调色盘都按主控的逻辑坐标布置。落色区略收在釉面内，手指可比它偏出一大圈。
const NONE := -1
const LEFT := 0
const RIGHT := 1
const PAINT := 2
const THIN := 8
const THICK := 9
const UNDO := 10
const REPLAY := 11
const SWAP := 12
const CENTERS := [Vector2(330,333),Vector2(950,333)]
const TOOL_X := [110,199,288,377,466,555,684,779,899,1030,1168]
const TRAY := Rect2(48,578,1184,102)
const SMALL := 15.0
const BIG := 32.0
const FIELD := Vector2(217,129)
const LIMIT := 72
# 椭圆、接近方形的窗和两者之间的轮廓与教具建模共用同一个指数。
const POWERS := [
	2.45,2.15, 2.70,3.10, 4.30,4.75, 2.10,2.05, 2.50,2.55,
	2.30,2.25, 4.10,5.30, 2.35,2.65, 2.45,2.00, 2.85,3.85,
	3.15,3.10, 4.35,2.75, 3.65,2.95, 3.70,4.15, 3.10,2.65,
	2.20,2.15, 2.50,2.20, 3.55,4.50, 4.70,5.50, 2.25,3.85
]

static func tool(key: int) -> Vector2:
	return Vector2(TOOL_X[key-PAINT],629)

static func contact(p: Vector2) -> int:
	if not p.is_finite() or p.x<24 or p.x>1256 or p.y<101 or p.y>697:return NONE
	if p.y>=568:
		for key in range(PAINT,SWAP+1):
			var delta := (tool(key)-p).abs()
			if delta.y<=52 and delta.x<=(43 if key<UNDO else 58):return key
	# 两块底座铭牌不算落笔处，孩子指着玩具名字时不能替他完成教学。
	elif p.y<505:
		var side := LEFT if p.x<640 else RIGHT
		var d: Vector2= ((p-CENTERS[side])/Vector2(288,207)).abs()
		if pow(d.x,3.6)+pow(d.y,3.6)<=1.0:return side
	return NONE

static func on_stage(p: Vector2, side: int) -> bool:
	return p.is_finite() and absf(p.x-CENTERS[side].x)<303 and p.y>=103 and p.y<565

static func extent(v: Vector2, toy: int, inset: float) -> float:
	var q := v.abs()/(FIELD-Vector2.ONE*inset)
	var n: float=POWERS[toy]
	return pow(pow(q.x,n)+pow(q.y,n),1.0/n)

static func local(p: Vector2, side: int, toy: int, width: float) -> Vector2:
	var q: Vector2=p-CENTERS[side]
	return q/maxf(1.0,extent(q,toy,width*.5))

# 去掉触摸噪声。长按或很久不抬手只会稀疏旧采样，首尾和转向仍可用来教下一笔。
static func append_sample(path: PackedVector2Array, p: Vector2, last: bool = false) -> void:
	if not path.is_empty() and path[-1].distance_to(p)<(1.0 if last else 3.25):return
	if path.size()>=LIMIT:
		var tail:=path[-1]
		for i in LIMIT/2:path[i]=path[2*i]
		path.resize(LIMIT/2)
		path.append(tail)
	path.append(p)
