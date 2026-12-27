extends RefCounted
## 同一张海图既支持一步步试，也支持排出一串命令再起航。规划错误不会消耗回合。
const DIRS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const MAPS := [
	["....L",".....",".....","S...."],
	["..#L.","#.##.",".....","S.#.."],
	["..*#L",".#...","..#..","S...#"],
	["*...L","##.#.","...#.","S#.*."],
	[".#..L",".#.#.",".*.#.","S#..."],
	["*#.L.","...#.","S##*.","....."],
]
var start:Vector2i
var pos:Vector2i
var goal:Vector2i
var rocks:Array=[]
var shells:Array=[]
var left:Array=[]
var queue:Array=[]
var program:=false
var finished:=false
var unit:=135.0
const CAP := 9

func setup(b) -> void:
	var lines:Array=MAPS[b.stage]
	program=b.stage>=4
	var mirror_x:bool=b.stage>0 and b.rng.randi_range(0,1)==1
	var mirror_y:bool=b.stage>=3 and b.rng.randi_range(0,1)==1
	for y in 4:
		for x in 5:
			var c:=Vector2i(4-x if mirror_x else x,3-y if mirror_y else y)
			match lines[y][x]:
				"S":start=c
				"L":goal=c
				"#":rocks.append(c)
				"*":shells.append(c)
			if not program:
				var p:Dictionary=b.piece("sea_cell",point(c),unit,"move")
				p.cell=c
				p.hit=Rect2(p.at-Vector2.ONE*unit*.5,Vector2.ONE*unit)
	pos=start
	left=shells.duplicate()
	for i in 4:
		var at:=Vector2(995,355)+Vector2(DIRS[i])*112
		b.piece("arrow",at,102,"arrow",i)
	if program:
		b.piece("undo_move",Vector2(850,617),102,"undo_move")
		b.piece("sail",Vector2(1068,616),112,"sail").hit=Rect2(934,570,272,95)
	else:
		b.piece("reset_ship",Vector2(993,597),101,"reset_ship").hit=Rect2(880,549,230,98)

func point(c:Vector2i) -> Vector2:
	return Vector2(123,195)+Vector2(c)*unit

func valid(c:Vector2i) -> bool:
	return c.x>=0 and c.x<5 and c.y>=0 and c.y<4 and not c in rocks

# 斜划与碰到边界不算撞上石头。快速连划跨过一格时，也先检查真实路径。
func obstacle(origin:Vector2i,dest:Vector2i) -> String:
	var delta:=dest-origin
	if delta==Vector2i.ZERO or (delta.x!=0 and delta.y!=0):return "sea_next"
	var step:=Vector2i(signi(delta.x),signi(delta.y))
	while origin!=dest:
		origin+=step
		if origin in rocks:return "block"
		if not valid(origin):return "sea_edge"
	return "sea_next"

func preview() -> Array:
	var cells:=[pos]
	for dir in queue:cells.append(cells.back()+DIRS[dir])
	return cells

func _land(dest:Vector2i,r:Dictionary) -> void:
	pos=dest
	if pos in left:
		left.erase(pos)
		if left.is_empty() and r.tip=="lost":r.tip=""
		r.fx="pop"
	r.at=point(pos)
	if pos==goal:
		if left.is_empty():finished=true
		else:r.tip="lost"

func act(b,p:Dictionary,r:Dictionary) -> void:
	var dir:=-1
	r.from=point(pos)
	match p.action:
		"reset_ship":
			pos=start
			left=shells.duplicate()
			queue=[]
			r.at=point(pos)
			return
		"undo_move":
			if not queue.is_empty():queue.pop_back()
			r.at=point(preview().back())
			return
		"sail":
			if queue.is_empty():
				b.wrong(r)
				return
			var voyage:=[pos]
			for v in queue:
				_land(pos+DIRS[v],r)
				voyage.append(pos)
				if finished:break
			queue=[]
			r.voyage=voyage
			if finished:r.tip=""
			return
		"move":
			dir=DIRS.find(p.cell-pos)
		"arrow":dir=p.value
	if dir==-1:
		b.wrong(r,"sea_next")
		return
	var origin:Vector2i=preview().back()
	var dest:Vector2i=origin+DIRS[dir]
	if not valid(dest):
		b.wrong(r,obstacle(origin,dest))
		return
	if program:
		if queue.size()>=CAP:
			b.wrong(r)
			return
		queue.append(dir)
		if queue.size()==CAP:r.tip="hand_push"
		r.at=point(dest)
	else:
		_land(dest,r)
		r.voyage=[origin,dest]

# 先找最近的一枚未收集贝壳，再导航到灯塔。无论孩子先往哪里开都能继续提示。
func _direction(origin:Vector2i,targets:Array) -> int:
	var pending:=[origin]
	var first:={origin:-1}
	while not pending.is_empty():
		var c:Vector2i=pending.pop_front()
		for d in 4:
			var next:Vector2i=c+DIRS[d]
			if next in first or not valid(next):continue
			first[next]=d if c==origin else first[c]
			if next in targets:return first[next]
			pending.append(next)
	return -1

func hint(b) -> Array:
	var route:=preview()
	var todo:=left.duplicate()
	for c in route:
		todo.erase(c)
		if program and c==goal and todo.is_empty():return [b._by("sail"),-1]
	if program and queue.size()==CAP:return [b._by("sail"),-1]
	var direction:=_direction(route.back(),[goal] if todo.is_empty() else todo)
	if direction<0:return []
	for p in b.pieces:
		if not program and p.action=="move" and p.cell==pos+DIRS[direction]:return [p.id,-1]
		if program and p.action=="arrow" and p.value==direction:return [p.id,-1]
	return []

# 在海图上连续划线时只预览路线，抬手后整体提交。沿原路滑回一格可抹掉刚画的最后一步。
func cell_at(p:Vector2) -> Vector2i:
	return Vector2i(((p-point(Vector2i.ZERO))/unit).round())

func begin_trace(p:Vector2) -> Array:
	var c:=cell_at(p)
	var last:Vector2i=preview().back()
	if c!=last or finished or (program and queue.size()>=CAP):return []
	return [c]

func extend_trace(steps:Array,p:Vector2) -> void:
	if steps.is_empty():return
	var dest:=cell_at(p)
	if not valid(dest) or dest==steps.back():return
	var last:Vector2i=steps.back()
	var delta:=dest-last
	if delta.x!=0 and delta.y!=0:return
	var step:=Vector2i(signi(delta.x),signi(delta.y))
	# 快速划过多格时逐格检查，不能跳过中间的暗礁。
	while last!=dest:
		var next:=last+step
		if not valid(next):return
		if steps.size()>1 and steps[-2]==next:steps.pop_back()
		else:
			if steps.size()-1>=(CAP-queue.size() if program else 12):return
			steps.append(next)
		last=next

func follow(b,points:Array) -> Dictionary:
	var r:Dictionary=b._reply(-1)
	if points.size()<2 or points.front()!=preview().back() or finished:return b.wrong(r)
	var dirs:=[]
	for i in range(1,points.size()):
		var d:=DIRS.find(points[i]-points[i-1])
		if d<0 or not valid(points[i]):return b.wrong(r,obstacle(points[i-1],points[i]))
		dirs.append(d)
	if program and queue.size()+dirs.size()>CAP:return b.wrong(r,"hand_push")
	r.from=point(points.front())
	r.at=point(points.back())
	if program:
		queue.append_array(dirs)
		if queue.size()==CAP:r.tip="hand_push"
		r.fx="tap"
	else:
		r.voyage=[pos]
		for d in dirs:
			_land(pos+DIRS[d],r)
			r.voyage.append(pos)
			if finished:
				r.tip=""
				b._finish(r)
				break
	b.steps+=1
	b.misses=0
	return r
