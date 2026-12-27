extends "res://english/activity.gd"
## 点亮大写字母的中心线，允许逆向、断笔、反复摸索。取消事件回退当笔，抬手才会完成。
## 路径控制点采用 10×12 的字槽，刻意保留不同字母的宽度和轮廓。
const PATHS:={
	"A":[[0,12,5,0,10,12],[1.7,8,8.3,8]],
	"B":[[1,0,1,12],[1,0,5.5,0,7.4,0.3,8.4,1.6,8.5,3,8.2,4.5,7,5.5,5.5,6,1,6],[5.5,6,7.4,6.4,8.7,7.4,9,9,8.7,10.5,7.4,11.6,5.5,12,1,12]],
	"C":[[9.5,1.5,8,0.5,6,0,4,0.1,2.4,1,1.1,2.6,0.6,4.5,0.5,6,0.6,7.5,1.1,9.4,2.4,11,4,11.9,6,12,8,11.5,9.5,10.5]],
	"D":[[1,0,1,12],[1,0,4.6,0,6.5,0.45,8.2,1.7,9.2,3.8,9.5,6,9.2,8.2,8.2,10.3,6.5,11.55,4.6,12,1,12]],
	"E":[[9,0,1,0,1,12,9,12],[1,6,8,6]],
	"F":[[9,0,1,0,1,12],[1,6,8,6]],
	"G":[[9,1.4,7.3,0.35,5.5,0,3.4,0.3,1.6,1.9,0.7,3.8,0.5,6,0.8,8.2,1.8,10.4,3.6,11.7,5.5,12,7.6,11.7,9.5,10.6,9.5,6.3,5.5,6.3]],
	"H":[[1,0,1,12],[9,0,9,12],[1,6,9,6]],
	"I":[[2,0,8,0],[5,0,5,12],[2,12,8,12]],
	"J":[[2,0,9,0],[7.3,0,7.3,8.5,7,10.3,6,11.6,4.6,12,3.2,11.7,2.1,11,1.6,9.5]],
	"K":[[1,0,1,12],[9,0,1,7.2],[4.3,4.2,9.5,12]],
	"L":[[1,0,1,12,9,12]],
	"M":[[0,12,0,0,5,7.8,10,0,10,12]],
	"N":[[1,12,1,0,9,12,9,0]],
	"O":[[5,0,3.2,0.35,1.6,1.65,0.7,3.6,0.5,6,0.7,8.4,1.6,10.35,3.2,11.65,5,12,6.8,11.65,8.4,10.35,9.3,8.4,9.5,6,9.3,3.6,8.4,1.65,6.8,0.35,5,0]],
	"P":[[1,0,1,12],[1,0,5.5,0,7.4,0.35,8.6,1.6,9,3.4,8.5,5,7.2,6.2,5.5,6.5,1,6.5]],
	"Q":[[5,0,3.2,0.35,1.6,1.65,0.7,3.6,0.5,5.7,0.7,8,1.6,9.9,3.2,11.15,5,11.5,6.8,11.15,8.4,9.9,9.3,8,9.5,5.7,9.3,3.6,8.4,1.65,6.8,0.35,5,0],[6,8.5,10,12.5]],
	"R":[[1,0,1,12],[1,0,5.5,0,7.4,0.35,8.6,1.6,9,3.4,8.5,5,7.2,6.2,5.5,6.5,1,6.5],[5.2,6.5,9.6,12]],
	"S":[[8.8,1.35,7,0.25,5,0,3,0.3,1.6,1.3,1,2.7,1.25,4.1,2.5,5.1,5.2,6,7.6,6.8,8.8,7.9,9,9.4,8.4,10.7,7,11.65,5,12,2.9,11.7,1,10.5]],
	"T":[[0,0,10,0],[5,0,5,12]],
	"U":[[1,0,1,8,1.35,9.9,2.7,11.45,5,12,7.3,11.45,8.65,9.9,9,8,9,0]],
	"V":[[0,0,5,12,10,0]],
	"W":[[0,0,2.3,12,5,4,7.7,12,10,0]],
	"X":[[0.8,0,9.2,12],[9.2,0,0.8,12]],
	"Y":[[0.5,0,5,6.3,9.5,0],[5,6.3,5,12]],
	"Z":[[1,0,9,0,1,12,9,12]]
}
const BOARD:=Rect2(94,141,613,498)
const REPLAY:=Rect2(760,254,405,320)
const RANGE:=45.0
const STRAY_DIST:=58.0
const STRAY_LIMIT:=120.0
var paths:=[]
var lit:=[]
var base:=[]
var last:=Vector2.ZERO
var demo:=0.0
var lit_count:=0
var total:=0
var stray:=0.0
var base_stray:=0.0

func begin() -> void:
	held=-1
	total=0
	lit_count=0
	demo=0
	stray=0.0
	base_stray=0.0
	paths.clear()
	lit.clear()
	base.clear()
	for coords in PATHS[g.focus]:
		var marks:=PackedVector2Array()
		for j in range(0,coords.size()-2,2):
			var a:=Vector2(260,219)+Vector2(coords[j],coords[j+1])*28
			var b:=Vector2(260,219)+Vector2(coords[j+2],coords[j+3])*28
			var n:=maxi(1,ceili(a.distance_to(b)/18.0))
			for i in n:marks.append(a.lerp(b,float(i)/n))
			if j+4==coords.size():marks.append(b)
		var test:=[]
		test.resize(marks.size())
		test.fill(false)
		paths.append(marks)
		lit.append(test)
		total+=marks.size()

func tick(dt:float) -> void:
	demo=maxf(0,demo-dt)

func cue() -> Array:
	return [g.focus,g.word(g.example(g.focus))]

func cancel() -> void:
	if held==0 and not base.is_empty():
		lit=base.duplicate(true)
		_recount()
		stray=base_stray
	held=-1

func _recount() -> void:
	lit_count=0
	for segment in lit:lit_count+=segment.count(true)

func touch(kind:String,p:Vector2) -> void:
	if kind=="down":
		if BOARD.grow(18).has_point(p):
			base=lit.duplicate(true)
			base_stray=stray
			start(0,p)
			last=p
			demo=0.0
			_mark(p,p)
		elif REPLAY.grow(28).has_point(p) or p.x>727:
			demo=3.6
			g.hint()
	elif kind=="move" and held==0:
		_mark(last,p)
		last=p
	elif kind=="up" and held==0:
		_mark(last,p)
		held=-1
		if _enough():
			for row in lit:row.fill(true)
			lit_count=total
			g.accept(BOARD.get_center(),cue(),1.65)
		elif stray>STRAY_LIMIT:
			# 过量离轨擦屏撤回当笔，保留先前合法进度，避免残留路程卡死后续重描。
			lit=base.duplicate(true)
			_recount()
			stray=base_stray
			g.nudge(BOARD.get_center())
		elif lit_count==0:
			g.nudge(BOARD.get_center())
		else:
			g.hub.fx("paint")

func _dist_to_paths(p:Vector2) -> float:
	var best:=INF
	for pts:PackedVector2Array in paths:
		if pts.size()==1:
			best=minf(best,p.distance_to(pts[0]))
			continue
		for j in pts.size()-1:
			var d:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,pts[j],pts[j+1]))
			if d<best:best=d
	return best

func _stray_segment(a:Vector2,b:Vector2) -> float:
	var seg_len:=a.distance_to(b)
	if seg_len<=0.001:return 0.0
	var steps:=maxi(1,ceili(seg_len/12.0))
	var step_len:=seg_len/float(steps)
	var acc:=0.0
	for k in steps:
		var mid:=a.lerp(b,(float(k)+0.5)/float(steps))
		if _dist_to_paths(mid)>STRAY_DIST:acc+=step_len
	return acc

func _mark(a:Vector2,b:Vector2) -> void:
	if not BOARD.grow(40).has_point(a) and not BOARD.grow(40).has_point(b):return
	if a!=b:stray+=_stray_segment(a,b)
	for i in paths.size():
		for j in paths[i].size():
			if lit[i][j]:continue
			var mark:Vector2=paths[i][j]
			var d:=mark.distance_to(a) if a==b else mark.distance_to(Geometry2D.get_closest_point_to_segment(mark,a,b))
			if d<=RANGE:
				lit[i][j]=true
				lit_count+=1

func _enough() -> bool:
	if stray>STRAY_LIMIT:return false
	if lit_count<ceili(total*0.72):return false
	for row in lit:
		if row.count(true)<ceili(row.size()*0.46):return false
		# 交叉处会顺带点亮邻笔，不能因此省掉 A 的横、B 的竖或 Q 的尾巴。
		# 端点允许差一个采样点，中间容许零散断笔，连续缺一截时等孩子补画。
		if row.find(true)>1 or row.rfind(true)<row.size()-2:return false
		var gap:=0
		for mark in row:
			gap=0 if mark else gap+1
			if gap>3:return false
	return true

func _next() -> Vector2:
	for i in paths.size():
		for j in paths[i].size():
			if not lit[i][j]:return paths[i][j]
	return paths[-1][-1]

func _demo_pos() -> Vector2:
	var index:=floori(clampf(1-demo/3.6,0.0,1.0)*(total-1))
	for path in paths:
		if index<path.size():return path[index]
		index-=path.size()
	return paths[-1][-1]

func paint() -> void:
	g.plate(BOARD,Color("fff9e8"),60,10,Color("ffd371"),7)
	for y in [219,387,555]:
		for x in range(142,635,31):
			g.draw_line(Vector2(x,y),Vector2(x+16,y),Color("dbcebc"),3,true)
	var base_color:=Color("d7e8e5")
	for path in paths:
		g.draw_polyline(path,base_color,58,true)
		for p in path:
			g.draw_circle(p,29,base_color,true,-1,true)
	for i in paths.size():
		var tone:Color=[g.JADE,g.OCEAN,g.CORAL][i]
		for j in paths[i].size():
			var p:Vector2=paths[i][j]
			if lit[i][j]:
				g.draw_circle(p,24,tone,true,-1,true)
			elif j%2==0:
				g.draw_circle(p,6,Color.WHITE,true,-1,true)
	if not g.locked:
		var c:=_demo_pos() if demo>0.0 else _next()
		g.halo(c,27)
		g.star(c,21,g.GOLD)
		if held<0:g.cue_hand(c+Vector2(33,25))
	var k:String=g.example(g.focus)
	g.bubble(g.focus+"    "+g.focus.to_lower(),Vector2(961,194),304,99,g.GRAPE,61)
	g.shadow(Vector2(963,492),267)
	g.thing(k,Vector2(963,379)-Vector2.DOWN*g.bounce()*24,236)
	g.pill(Rect2(777,524,373,71),g.word(k),g.JADE,38)
	g.plate(Rect2(170,595,464,18),Color("f2dbb3"),9,0,Color.TRANSPARENT,0)
	if lit_count>0:g.plate(Rect2(170,595,464.0*lit_count/total,18),g.GOLD,9,0,Color.TRANSPARENT,0)
