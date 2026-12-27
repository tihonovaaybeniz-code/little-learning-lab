extends RefCounted
## 触点只认第一次落下的位置，不通过滑动改换主人。按钮、转轮和落笔采用不同的移动判据。
const Layout = preload("res://paint/duet/layout.gd")
const HOLD := .58
const BREAK := 29.0
const DRAG := 10.0
var active := {}

func start(id: int, hit: Dictionary, p: Vector2) -> Dictionary:
	if active.size()>=2 or active.has(id) or hit.is_empty():return {}
	# 有人已按住换页按钮，另一人随即在窗里开画或拨轮，先让创作继续。
	# 旧按钮的悬空抬手随后不会再触发合窗或换新。
	if hit.kind in ["draw","turn"]:
		for key in active.keys():
			if active[key].side<0:active.erase(key)
	for fp in active.values():
		if fp.side<0 or hit.side<0 or fp.side==hit.side:return {}
	var record := hit.duplicate()
	record.seed=p
	record.pos=p
	record.time=Time.get_ticks_msec()
	record.dt=0.0
	record.far=0.0
	record.delta=0.0
	record.bad=false
	record.heard=false
	record.peer_done=false
	record.drag=false
	record.origin=Layout.aim(hit)
	active[id]=record
	return record

func remove(id: int) -> void:
	active.erase(id)

func acknowledge(fp: Dictionary) -> void:
	# 只有一侧真正落笔、拨动之后，另一侧松手才能得到合作反馈。
	for other in active.values():
		if other.kind==fp.kind and other.side!=fp.side:other.peer_done=true

func any(kind: String) -> bool:
	for fp in active.values():
		if fp.kind==kind:return true
	return false

func for_side(side: int, kind: String) -> Dictionary:
	for fp in active.values():
		if fp.kind==kind and fp.side==side:return fp
	return {}

func pressed(kind: String, side: int = -1, index: int = -1) -> bool:
	for fp in active.values():
		if fp.side==side and fp.kind==kind and fp.index==index and not fp.bad and not fp.heard:return true
	return false

static func check_hold(fp: Dictionary, dt: float) -> bool:
	if fp.bad or fp.kind=="draw" or fp.heard or fp.drag:return false
	fp.dt=maxf(fp.dt+dt,(Time.get_ticks_msec()-int(fp.time))*.001)
	if fp.dt<HOLD:return false
	fp.heard=true
	return true

static func advance(page: String, fp: Dictionary, pos: Vector2, many: bool) -> void:
	if fp.bad or fp.heard:return
	if not pos.is_finite():
		fp.bad=true
		return
	var previous: Vector2=fp.pos
	fp.pos=pos
	fp.far=maxf(fp.far,fp.seed.distance_to(pos))
	if fp.kind=="draw":return
	if fp.kind!="turn":
		var hit := Layout.hit(page,pos,many)
		if fp.far>BREAK or hit.is_empty() or hit.kind!=fp.kind or hit.side!=fp.side or hit.index!=fp.index:
			fp.bad=true
		return
	var radius := Layout.ROTOR if fp.index==0 else 237.0
	if pos.distance_to(fp.origin)>radius+59 or pos.y<100 or pos.y>710:
		fp.bad=true
		return
	if not fp.drag:
		if fp.far<DRAG:return
		previous=fp.seed
		fp.drag=true
	# 轮心附近角度不稳定，取主要拖动方向代替极角；沿轮缘拖动则跟随真实转角。
	var old: Vector2=previous-fp.origin
	var now: Vector2=pos-fp.origin
	var center: bool=fp.seed.distance_to(fp.origin)<33.0
	if center:
		if not fp.has("vertical"):fp.vertical=absf(now.y-old.y)>absf(now.x-old.x)
		var unit := (now.y-old.y)*(1 if fp.side==0 else -1) if fp.vertical else now.x-old.x
		fp.delta+=unit/(radius*.73)
	elif minf(old.length(),now.length())<21:
		fp.delta+=(now.x-old.x)/(radius*.73)
	else:
		fp.delta+=old.angle_to(now)
