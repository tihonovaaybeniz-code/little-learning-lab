extends RefCounted
## 白边彩带、空心起点和有图案的终点在四种地面上共用。虚线是邀请，不是标准答案。
const Layout := preload("res://paint/parade/layout.gd")
const Ribbon := preload("res://paint/parade/ribbon.gd")
const Art := preload("res://paint/parade/art.gd")
const Tray := preload("res://paint/parade/tray.gd")
const WHITE := Art.WHITE
var ribbons := Ribbon.new()
var tray := Tray.new()

func _selected(g) -> int:
	return g.hand.owner if g.hand.owner>=0 else g.score.focus

func _guiding(g,selected:int) -> bool:
	return not g.hand.dragged and g.cue!="dots" and (g.score.heads[selected]==0 or g.cue in ["sample","idea"])

func _pulse(g) -> int:
	return int(g.clock*7.8) if g.host.hub.motion else -4

func layer_state(g) -> Array:
	var i := _selected(g)
	var controls := [g.show.mode,i,g.hand.dragged,g.hand.slipped,g.hand.pressed,g.cue]
	if g.show.mode!="edit":
		# 落地让位时脚下仍有变化，缩略图上的终点已经固定。
		var stage_time := minf(g.show.elapsed,g.show.flight+g.show.LAND)
		var map_time := minf(g.show.elapsed,g.show.flight)
		return [[controls,stage_time],controls,[controls,map_time]]
	return [controls,[controls,g.hand.preview,_pulse(g) if _guiding(g,i) else -4],controls]

func paint(s,g) -> void:
	draw_back(s,g)
	draw_middle(s,g)
	draw_front(s,g)

func draw_back(s,g) -> void:
	# 落笔后，旧路线排在正在画的笔迹下面。邀请虚线则在所有旧路线下面。
	var selected := _selected(g)
	if g.show.mode!="edit":
		ribbons.place(g.show.feet,g.show.scales)
		_routes(s,g,selected,false)
		_starts(s,g,selected,false)
		for i in g.show.crew:
			_foot(s,g,i)
	elif g.hand.dragged:
		ribbons.place(g.show.feet,g.show.scales)
		_routes(s,g,selected,true)

func draw_middle(s,g) -> void:
	var selected := _selected(g)
	if g.show.mode!="edit":
		tray.paint(s,g,selected)
		return
	ribbons.place(g.show.feet,g.show.scales)
	if g.hand.preview!=null:
		var path = g.hand.preview
		_ink(s,ribbons.clip(path.points),Art.PAINT[selected],true)
		_end(s,g,path.points[-1],selected,true)
	elif not g.hand.dragged and g.cue=="dots":
		_dots(s,g,selected)
	elif _guiding(g,selected):
		_invitation(s,g,selected)

func draw_front(s,g) -> void:
	if g.show.mode!="edit":
		tray.follow(s,g)
		return
	var selected := _selected(g)
	ribbons.place(g.show.feet,g.show.scales)
	if not g.hand.dragged:
		_routes(s,g,selected,true)
	_starts(s,g,selected,true)
	tray.paint(s,g,selected)

func _routes(s,g,selected:int,editing:bool) -> void:
	for i in 4:
		if i!=selected:
			_route(s,g,i,not editing and i in g.show.crew)
	_route(s,g,selected,editing or selected in g.show.crew)

func _starts(s,g,selected:int,editing:bool) -> void:
	for i in 4:
		var active:bool = i==selected if editing else i in g.show.crew
		_start(s,g.score.anchors[i],i,active)

func _ink(s,runs:Array,c:Color,active:bool) -> void:
	var w := 10.0 if active else 5.5
	var alpha := 1.0 if active else 0.63
	for run in runs:
		s.draw_polyline(run,Color(c.darkened(0.24),0.23*alpha),w+10.0,true)
		s.draw_polyline(run,Color(WHITE,alpha),w+5.0,true)
		s.draw_polyline(run,Color(c,alpha),w,true)
		if active:
			s.draw_polyline(run,c.lightened(0.44),2.6,true)

func _route(s,g,i:int,active:bool) -> void:
	if g.score.heads[i]==0:
		return
	var editing:bool = g.show.mode=="edit"
	if not editing and i not in g.show.crew:
		return
	var c:Color = Art.PAINT[i]
	var trail = g.score.trails[i]
	_ink(s,ribbons.runs(trail,i,editing),c,active)
	if active:
		# 一段线一颗小珠，白色箭头说明从哪边出发。长线只放少量箭头。
		for j in range(trail.joints.size()-1):
			var q:Vector2 = trail.point(trail.joints[j])
			if ribbons.clear_at(q,9.0):
				Art.dot(s,q,8.6,WHITE)
				Art.dot(s,q,5.8,c)
				Art.dot(s,q-Vector2(1.2,1.8),2.2,WHITE)
		var spacing := maxf(146.0,trail.length/9.0)
		var distance := 83.0
		while distance<trail.length-29.0:
			var q:Vector2 = trail.point(distance)
			var d:Vector2 = trail.direction(distance)
			if ribbons.clear_at(q,10.0) and d.length_squared()>0.5:
				for side in [-1,1]:
					Art.stroke(s,q-d*5+Vector2(-d.y,d.x)*side*4,q+d*2,2.9,WHITE)
			distance += spacing
	if i!=g.hand.owner or g.hand.preview==null:
		_end(s,g,trail.points[-1],i,active)

func _start(s,p:Vector2,i:int,active:bool) -> void:
	var c:Color = Art.PAINT[i]
	var ring := PackedVector2Array()
	for j in 41:
		ring.append(p+Vector2(0,9)+Vector2.from_angle(TAU*j/40.0)*Vector2(54,12))
	if not ribbons.clear_at(p+Vector2(0,9),0):
		return
	s.draw_polyline(ring,WHITE,9.5 if active else 6.4,true)
	s.draw_polyline(ring,c,5.7 if active else 3.5,true)
	var seat := p+Vector2(0,14)
	Art.dot(s,seat,11.0 if active else 8.0,WHITE)
	s.draw_arc(seat,8.2 if active else 5.3,0,TAU,24,c,3.4,true)
	Art.jewel(s,p+Vector2(-57,11),i,15.0 if active else 11.5,c)

func _end(s,g,p:Vector2,i:int,active:bool) -> void:
	var r := 21.0 if active else 13.0
	var c:Color = Art.PAINT[i]
	var badge:Vector2 = Layout.flag(g.score,p) if g.show.mode=="edit" else p
	if not ribbons.clear_at(badge,r*0.65):
		return
	if badge!=p:
		for run in ribbons.clip(PackedVector2Array([p,badge])):
			s.draw_polyline(run,WHITE,6.0,true)
			s.draw_polyline(run,c,3.1,true)
	if active:
		Art.dot(s,badge,26,Color(c,0.24))
		if g.cue=="more":
			s.draw_arc(badge,28.0,0,TAU,36,Art.HONEY,4.5,true)
	Art.jewel(s,badge,g.host.district,r,c)

func _foot(s,g,i:int) -> void:
	var q:Vector2 = g.show.feet[i]+Vector2(0,6)
	var target:Vector2 = g.show.markers[i]
	var c:Color = Art.PAINT[i]
	if q.distance_to(target)>26.0:
		var runs := ribbons.clip(PackedVector2Array([target,q]))
		for run in runs:
			s.draw_polyline(run,WHITE,5,true)
			s.draw_polyline(run,c,2.5,true)
	Art.dot(s,q,10,WHITE)
	Art.dot(s,q,7,c)
	s.star(q,5.5,WHITE)
	if g.show.mode in ["solo","all"]:
		var trail = g.score.trails[i]
		for j in 4:
			var distance:float = g.show.distances[i]-19.0-j*13.5
			if distance<0:
				break
			var glint:Vector2 = trail.point(distance)
			if ribbons.clear_at(glint,6):
				s.star(glint,6.3-j*1.2,WHITE)

func _invitation(s,g,i:int) -> void:
	var c:Color = Art.PAINT[i]
	var guide := Ribbon.invitation(g.host.district,g.score.anchors[i])
	var pulse := _pulse(g)%(guide.size()+7)
	for j in range(1,guide.size()):
		var p := guide[j]
		if not ribbons.clear_at(p,8):
			continue
		var bright := absi(j-pulse)<2
		Art.dot(s,p,8 if bright else 5.5,Color(WHITE,0.89))
		Art.dot(s,p,5.6 if bright else 3.1,Color(c,0.90 if bright else 0.53))
	if ribbons.clear_at(guide[-1],14):
		Art.mark(s,g.host.district,guide[-1],14,WHITE)

func _dots(s,g,i:int) -> void:
	for j in 3:
		var p := Vector2(400+j*240,260 if j!=1 else 420)
		if ribbons.clear_at(p,20.0):
			s.draw_arc(p,19,0,TAU,24,WHITE,4.0,true)
			Art.dot(s,p,10.5,Art.PAINT[i])
