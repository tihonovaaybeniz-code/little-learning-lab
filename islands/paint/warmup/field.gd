extends "res://paint/duet/icons.gd"
## 干墨层只在换页、落笔或回放换笔时刷新。湿墨层只画这一笔和风门的影子。
const Route := preload("res://paint/warmup/route.gd")
const Ribbon := preload("res://paint/warmup/ribbon.gd")
const Page := preload("res://paint/warmup/page.gd")
var moving := false
var _state := []
var _end := 0

func refresh(g,dirty:bool) -> void:
	visible=g.mode!="chart"
	if not visible:return
	var watching:bool=g.mode=="watch"
	var page:Page=g.visible_page()
	_end=g.film.index if watching else page.strokes.size()
	var signature:=[g.book.active,watching,_end,g.passed()]
	if moving:
		signature.append_array([g.head(),g.turn,g.drawing(),g.flash,g.film.value,g.hand.points.size(),g.bloom_at])
	if signature==_state and not dirty:return
	_state=signature
	queue_redraw()

func _ground(g,page:Page,offset:float,space:float) -> void:
	if g.mode!="watch":Ribbon.route_hint(self,page.route,g.passed())
	for i in _end:
		var mark:=page.strokes[i]
		Ribbon.paint(self,mark,offset,mark.length,space)
		offset+=mark.length

func _shade(p:Vector2,r:float) -> void:
	for i in 3:
		blob(p+Vector2(1.6,6.5),r-i*1.3,Color("#34527D13"))

func _present(g,page:Page,offset:float,space:float) -> void:
	var count:int=g.passed()
	var route:=page.route
	if g.mode=="watch":
		Ribbon.paint(self,page.strokes[_end],offset,g.film.value,space)
	elif g.drawing() and (g.hand.wet.length>0.0 or page.free_draw):
		Ribbon.paint(self,g.hand.wet,offset,g.hand.wet.length,space)
	for i in route.gates.size():
		if g.mode=="watch" and i>count:continue
		var p:=route.gates[i]
		if i==count:
			var r:=51.0 if route.reach[i]<61 else 57.0
			blob(p,r+5.0,Color("#FFFFCF78"))
			draw_arc(p,r-1.0,0,TAU,52,WHITE,3.6,true)
			blob(p,30.0,Color("#FFFFFFCE"))
			blob(p,26.0,Color("#FFEFC7"))
			shimmer(p,19.0,Color("#F98037"))
			shimmer(p,11.4,Color.WHITE)
		elif i<count:_shade(p,16.0)
		elif i>count and (count>=route.gates.size() or p.distance_to(route.gates[count])>80):
			blob(p,26.0,Color("#FFFFFF68"))
	var pos:Vector2=g.head()
	for i in 4:
		oblong(pos+Vector2(4,13),53.0-i*3.0,27.0-i*1.7,Color("#22497917"),g.turn)
	if g.mode!="watch" and not page.done():
		draw_arc(pos,53 if g.drawing() else 60,0,TAU,56,Color("#FFFFFFD9"),4.5,true)
	if g.flash>0.0 and g.motion:
		# 门打开后，沿着刚才的风圈散开一圈彩光，落点留下一朵立体小花。
		var t:=fmod(g.flash,0.42)/0.42
		var center:Vector2=g.bloom_at if g.flash<=0.42 else pos
		for j in 9:
			var a:=TAU*j/9.0+0.46*(1.0-t)
			var q:=center+Vector2.from_angle(a)*(96-50*t)
			if q.y<111 or q.y>565 or q.x<14 or q.x>1266:continue
			var r:=2.0+6.0*t
			shimmer(q,r,WHITE if j%2 else HONEY)
			var c:=Ribbon.tone(0,64.0*j)
			c.a=0.8*t
			draw_arc(center,80.0-39.0*t,a-0.21,a+0.21,9,c,1.5+t*4.0,true)

func _draw() -> void:
	var g=get_parent().get_parent()
	if g==null or g.hub==null or g.mode=="chart":return
	var page:Page=g.visible_page()
	var length:=0.0
	var prior:=0.0
	for i in page.strokes.size():
		var d:=page.strokes[i].length
		length+=d
		if i<_end:prior+=d
	if g.drawing():length+=g.hand.wet.length
	var space:=maxf(17.0,length/485.0)
	if moving:_present(g,page,prior,space)
	else:_ground(g,page,0.0,space)
