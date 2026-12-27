extends "res://math/voyage/icons.gd"
## 路标直接吸在正交相机的真实投影上。程序预览只画路线，不移动小巴或提前接客。
const Routes=preload("res://math/voyage/routes.gd")
const Lines=preload("res://math/voyage/lines.gd")
const Layout=preload("res://math/voyage/layout.gd")
const Town=preload("res://math/voyage/town.gd")
const Lane=preload("res://math/voyage/roadway.gd")
var cached:=[]
var roads:=[]
var recorded:=[]
var unique:={}
var passed:={}
var progress:=0

func _wave(g) -> float:
	return .5+.5*sin(g.model.clock*4.8) if g.model.hub.motion else .45

func _marker(g,run,at:int,p:Vector2,frame:Dictionary,neighbor:bool) -> bool:
	var r:=31.0 if neighbor else 26.0
	var dest:bool=at==run.road.goal
	var cabin:bool=at==run.road.home
	var ring:bool=at==run.road.bell and not frame.open
	var party:int=run.road.waits.get(at,-1)
	var guest:bool=party>=0 and not (frame.took&(1<<party))
	if not (dest or cabin or ring or guest):return false
	var ready:=true
	if guest:ready=run.approach(frame,party)==""
	elif dest or cabin:
		ready=frame.sent==run.road.all and dest
		for team in frame.seats:
			if team>=0 and run.road.groups[team].dest==at:ready=true
	var edge:=TEAL if guest else (AMBER if ring else RED)
	if neighbor and ready:edge=GREEN
	var pressed:bool=g.model.hands.key=="node/"+str(at)
	if pressed:p.y+=3
	var dark:=Color("#45324a") if ready else Color("#6e6b81")
	ball(g,p+Vector2(0,3.8),r+1,dark)
	ball(g,p,r,PAPER if ready else Color("#e7edf2"),edge if ready else DEEP,3.6)
	if ring:bell(g,p,r*.78)
	elif cabin:house(g,p,r*.82)
	elif dest:place(g,p,r*.78,run.road.world)
	else:
		var team:Dictionary=run.road.groups[party]
		friend(g,p,r*.72,team.kind)
		var count:=p+Vector2(r*.87,r*.58)
		ball(g,count,13.5,edge,WHITE,2.2)
		g.label(str(team.size),count,20,WHITE,22)
		if not ready:
			var closed:=p+Vector2(-r*.79,-r*.66)
			ball(g,closed,13,PAPER,DEEP,1.5)
			lock(g,closed,10)
	return true

func _route(g,a:Vector2,b:Vector2,color:Color,cut:Vector2,width:float) -> void:
	# 经过车身的线在车头前后截断，不把路线涂到车顶和乘客脸上。
	var v:=b-a
	var length:=v.length()
	if length<.01:return
	var h:=v/length
	var t:float=(cut-a).dot(h)
	var drop:=cut.distance_to(a+t*h)
	var radius:float=34*g.model.scene.lens.unit
	if drop>=radius or t<=-radius or t>=length+radius:
		g.draw_line(a,b,color,width,true)
		return
	var gap:=sqrt(maxf(0,radius*radius-drop*drop))
	if t-gap>0:g.draw_line(a,a+h*minf(t-gap,length),color,width,true)
	if t+gap<length:g.draw_line(a+h*maxf(0,t+gap),b,color,width,true)

func _preview(g,trail:Array,cut:Vector2) -> void:
	for i in range(1,trail.size()):
		var a:Vector2=g.model.scene.lens.station(trail[i-1])
		var b:Vector2=g.model.scene.lens.station(trail[i])
		_route(g,a,b,SOFT,cut,14)
		_route(g,a,b,SUN,cut,9)
		var m:=a.lerp(b,.5)
		if m.distance_to(cut)>48:arrow(g,m,(b-a).normalized(),14,INK)

func _album(g,cut:Vector2) -> void:
	var key:=[g.model.item.id,g.model.item.round,g.model.item.path]
	if cached!=key:
		cached=key
		roads=[]
		recorded=[]
		unique={}
		passed.clear()
		progress=0
		var last:int=g.model.film.road.start
		for letter in g.model.item.path:
			var point:=Routes.index(letter)
			var edge:=mini(last,point)*16+maxi(last,point)
			if not unique.has(edge):
				unique[edge]=true
				roads.append([last,point])
			recorded.append(edge)
			last=point
	# 一条长路线可能反复经过同一路段。只在抵达时累加这次行驶的边。
	var count:int=g.model.film.path.length() if g.model.movie else 0
	if count<progress:
		passed.clear()
		progress=0
	while progress<count:
		passed[recorded[progress]]=true
		progress+=1
	for pair in roads:
		var a:Vector2=g.model.scene.lens.station(pair[0])
		var b:Vector2=g.model.scene.lens.station(pair[1])
		var id:=mini(pair[0],pair[1])*16+maxi(pair[0],pair[1])
		var tint:=SUN if not g.model.movie or passed.has(id) else Color(1,1,.94,.51)
		_route(g,a,b,tint,cut,7)

func road(g) -> void:
	var movie:bool=g.model.page==Layout.BOOK
	var run=g.model.film if movie and g.model.film!=null else g.model.run
	var scene=g.model.scene
	var plan:Dictionary=g.model.controls.preview
	var cursor:Dictionary=plan.get("cursor",run.car)
	var moving:bool=scene.transit.busy()
	var reading:bool=not movie and not run.question.is_empty()
	var interactive:bool=not movie and not moving and not reading and not run.finished() and not g.model.running
	var cut:Vector2=scene.lens.project(scene.phase.at,23)
	if movie and not g.model.item.is_empty():_album(g,cut)
	elif not plan.is_empty():_preview(g,plan.trail,cut)
	if not cursor.open:
		var bridge:Array=run.road.bridge
		var center:Vector2=scene.lens.station(bridge[0]).lerp(scene.lens.station(bridge[1]),.5)
		if cut.distance_to(center)>54:
			box(g,center,Vector2(58,18),8,RED,WHITE,2)
			for shift in [-1,0,1]:
				g.draw_line(center+Vector2(shift*16-3,-5),center+Vector2(shift*16+3,5),WHITE,5,true)
	var origin:Vector2=scene.lens.station(cursor.at)
	if interactive and not run.tape.is_empty():
		g.draw_arc(origin,37,0,TAU,44,SUN,5,true)
		ball(g,origin+Vector2(0,-36),12,TEAL,WHITE,2)
		g.label(str(run.tape.size()),origin+Vector2(0,-36),19,WHITE)
	for at in run.road.points:
		var p:Vector2=scene.lens.station(at)
		# 靠站时让路牌退给真正停下来的小巴，乘客进出车门仍然清楚。
		var neighbor:bool=interactive and at in run.road.links[cursor.at] and not run.obstructed(cursor,at)
		if not neighbor and p.distance_to(cut)<maxf(44,43.0*scene.lens.unit):continue
		if not run.road.free and run.parked(cursor):neighbor=false
		if at==run.car.at and not neighbor:continue
		var special:=_marker(g,run,at,p,cursor,neighbor)
		if not neighbor:continue
		var h:Vector2=(p-origin).normalized()
		if special:
			var center:=origin.lerp(p,.54)
			if cut.distance_to(center)>44:
				ball(g,center,15,TEAL,WHITE,2)
				arrow(g,center,h,10.8,WHITE)
		else:
			var q:=p+Vector2(0,3 if g.model.hands.key=="node/"+str(at) else 0)
			ball(g,q+Vector2(0,3),24.5,DEEP)
			ball(g,q,24,TEAL,WHITE,3)
			arrow(g,q,h,16.5,WHITE)
	if interactive and g.model.hands.key.begins_with("node/"):
		var center:Vector2=g.model.controls.at(g.model.hands.key)
		g.draw_arc(center,38,0,TAU,36,WHITE,4,true)
	if not movie and g.model.finished:
		# 一趟开完，彩旗贴着小巴上方展开，保留整座城供继续观察。
		var sign:=cut+Vector2(0,-73)
		sign.x=clampf(sign.x,94,850)
		sign.y=clampf(sign.y,127,543)
		box(g,sign,Vector2(147,47),23,GREEN,WHITE,3)
		check(g,sign-Vector2(49,0),14)
		g.label("到站啦",sign+Vector2(15,0),27,WHITE,96)

func atlas(g) -> void:
	for i in 6:
		var p:Vector2=Town.Atlas[i]+Vector2(0,61)
		var active:bool=i==g.model.world
		var fill:=TEAL if active else PAPER
		var edge:=SUN if active else WHITE
		box(g,p+Vector2(0,5),Vector2(206,54),26,SOFT)
		box(g,p,Vector2(206,54),26,fill,edge,3)
		g.label(Lines.WORLDS[i],p-Vector2(36,0),27,WHITE if active else INK,100)
		for j in 6:
			var q:=p+Vector2(27+j%3*21,-10+(j/3)*19)
			var done:bool=g.model.store.completed.has(i*6+j)
			ball(g,q,7.6,SUN if done else (DEEP if active else PALE))
			if done:check(g,q,5.8,SOFT)

func pointer(g) -> void:
	var tip:Vector2=Town.Atlas[g.model.world]+Vector2(0,-97-5*_wave(g))
	patch(g,[tip+Vector2(-15,-13),tip+Vector2(15,-13),tip+Vector2(0,6)],SUN,SOFT,2)

func guide(g) -> void:
	if not g.model.feedback.is_empty():
		var p:Vector2=g.model.controls.at(g.model.feedback)
		if p!=Vector2.ZERO:
			var offset:float=sin(g.model.feedback_time*36)*5 if g.model.hub.motion else 0
			g.draw_arc(p+Vector2(offset,0),37,0,TAU,32,RED,5,true)
	if g.model.guide.is_empty() or g.model.guide_time<=0:return
	var target:Vector2=g.model.controls.at(g.model.guide)
	if target==Vector2.ZERO:return
	var wave:=_wave(g)
	var radius:=38.0+4*wave
	g.draw_arc(target,radius+3.7,0,TAU,44,WHITE,4.5,true)
	g.draw_arc(target,radius,0,TAU,44,HONEY,5.4,true)
	var anchor:=target
	if g.model.hub.motion and g.model.guide.begins_with("node/"):
		var origin:Vector2=g.model.scene.lens.station(g.model.run.car.at)
		var phase:=fposmod(g.model.guide_time,1.58)/1.58
		anchor=origin.lerp(target,1.0-smoothstep(.38,.91,phase)*.72)
	hand(g,anchor-Vector2(0,wave*6),.96)
