extends "res://english/voyage/moves.gd"
## 关节矩阵同时用于屏幕投影和批量实例。纯数据核对也走相同一条路径，不挂载网格。
var built_at:=0.0
var travel:=0.0
var track_offset:=0.0
var boarding:=0.0
var curtain_age:=0.0
var changed_groups:=0
var kind:=""
var source:=""
var dest:=""
var carry:=""
var gesture_at:=Vector2.ZERO
var event_time:=0.0
var drive_glow:=0.0

func prepare(g) -> void:
	compose(g)
	built_at=g.clock
	unknown.clear()

func _time(g) -> void:
	full=g.motion
	kind=g.event.get("kind","")
	source=g.event.get("from","")
	dest=g.event.get("to","")
	carry=g.hand.owner if g.hand.carrying() else ""
	gesture_at=g.hand.finger
	flying=kind=="drive"
	event_time=float(g.age) if full else 6.0
	curtain_age=maxf(0,g.clock-built_at)
	idle_t=minf(curtain_age,4.2) if full else 0.0
	ambient=1.0-smoothstep(2.8,4.2,idle_t) if full else 0.0
	var drive:=smoothstep(.62,2.42,event_time) if flying else 0.0
	# 整列车从右侧完全离开，再从左侧驶入；换位发生在两端都不可见的短暂区段。
	travel=2280.0*drive
	track_offset=travel if travel<1040 else travel-2280
	boarding=smoothstep(.0,.57,event_time) if flying else 0.0
	drive_glow=sin(PI*drive)
	t=sin(PI*clampf(event_time/.65,0,1))
	timing.clear()
	for i in 3:timing.append(_timing(g,i))

func _carried(pivot:Vector3,base:Vector2,scale_by:float=1.0) -> Transform3D:
	var shift:=Layout.shift(gesture_at-base+Vector2(0,-12),720.0)
	return _around(pivot,Basis(Layout.VIEW,-.07 if full else 0.0)*_size(scale_by),shift)

func _fly_in(g,pivot:Vector3,to:Vector2,initial:float=1.0) -> Transform3D:
	var q:=smoothstep(0,.43,event_time)
	var origin:Vector2=g.event.get("release",Layout.point(source))
	var flight:=sin(PI*q)
	var move:=Layout.shift((origin-to)*(1-q)-Vector2.DOWN*39*flight,379*(1-q))
	return _around(pivot,Basis(Layout.VIEW,-.18*flight)*_size(lerpf(initial,1,q)),move)

func _main_toy(g,index:int,n:int) -> Transform3D:
	_active(n)
	var id:="toy/"+str(n)
	var pivot:Vector3=groups[index].pivot
	if carry==id:return _carried(pivot,Layout.TOYS[n],.75)
	if flying:
		var q:=smoothstep(0,.16,boarding)
		return _around(pivot,_size(1-q))
	var move:=Vector3.ZERO
	var scale_by:=1.0
	var spin:=0.0
	var turn:float=g.spins[n]
	var word:String=g.trip.toys[n]
	if g.hand.owner==id and g.hand.mode=="spin":
		turn=g.hand.initial_turn+(g.hand.finger.x-g.hand.start.x)*.014
	if full:
		if kind=="enter" and n==1 and event_time<.36:
			var q:=smoothstep(0,.36,event_time)
			move+=Layout.shift((Layout.point(source)-Layout.TOYS[n])*(1-q)-Vector2.DOWN*22*sin(q*PI),68*sin(q*PI))
		elif kind=="change" and n==1:
			var q:=smoothstep(0,.45,event_time)
			spin=.13*sin(TAU*q)
			scale_by=.42+.58*q+.18*sin(PI*q)
		elif kind=="peek" and source==id:
			turn+=.34*t
			move.y+=4*t
		if g.hand.held and g.hand.owner==id and g.hand.mode=="":
			scale_by*=.97
			move.y+=4 if g.hand.preview else -2
		var held_up:bool=g.hand.preview and g.hand.owner==id
		if held_up:move.y+=4.5
		var idle:=sin(2.45*idle_t+.63*n)*ambient
		if word in ["cat","pig","hen","cub","hop","bug","run"]:
			spin+=.014*idle
		match word:
			"cat","hop":
				# 把蓄力、抛物线上升和着地回弹分开，避免跳动时腿先穿入底座。
				var q:=clampf((u-.12)/.65,0,1)
				var bounce:=4*q*(1-q)
				var dip:=sin(PI*clampf(u/.12,0,1))+sin(PI*clampf((u-.77)/.23,0,1))
				move+=v(12*sin(TAU*q)*bounce,16*bounce-3*dip)
				spin+=.095*pulse
				scale_by*=1-.037*dip
			"van":move.x+=64*smoothstep(.04,.88,u)
			"run":
				move.x+=69*smoothstep(.02,.92,u)
				move.y+=9*absf(sin(PI*3*u))
			"jet":
				var q:=smoothstep(.02,.96,u)
				move+=v(78*q,22*sin(PI*q),15*arc)
				spin+=.25*pulse
				turn+=.22*arc
			"bug":
				move+=v(13*angle,17*arc)
				spin+=.17*pulse
			"top":turn+=.34*pulse
	else:
		if u>0 and word in ["cat","hop","bug"]:move.y=13
		if u>0 and word in ["jet","run","van"]:move.x=26
	return _around(pivot,Basis(Layout.VIEW,spin)*yaw(turn)*_size(scale_by),move)

func _group(g,index:int,key:String,b:float) -> Transform3D:
	var pivot:Vector3=groups[index].pivot
	var rot:=Basis.IDENTITY
	var offset:=Vector3.ZERO
	var n:=int(b)
	var drift:=sin(idle_t*2.2+b*.57)*ambient
	match key:
		"actor":return _main_toy(g,index,n)
		"passenger":
			var id:="car/"+str(n)
			if carry==id:return _carried(pivot,Layout.WAGONS[n]+Vector2(0,-37),1.33)
			if kind=="board" and dest==id:
				return _fly_in(g,pivot,Layout.WAGONS[n]+Vector2(0,-37),1.46 if source=="toy/1" else 1.0)
			if g.trip.page=="story" and g.trip.phase==Phase.READY:
				if not flying:return _around(pivot,_size(TINY))
				var q:=boarding
				var gap:Vector2=Layout.TOYS[n]-Layout.WAGONS[n]+Vector2(0,37)
				var by:=gap*(1-q)+Vector2.UP*27*sin(PI*q)
				var enlarge:=lerpf(1.79,1.0,q)
				if q<.16:enlarge*=maxf(TINY,smoothstep(.0,.16,q))
				rot=roll(.15*sin(TAU*q))*_size(enlarge)
				offset+=Layout.shift(by,-400*(1-q))
			if full:
				rot=roll(.079*sin(travel*.022+n)*drive_glow)*rot
				if g.trip.page=="show" and g.trip.show_index==n:
					offset.y+=4.8+4.8*absf(sin(g.show_motion*3.4))
		"car":
			var id:="car/"+str(n)
			if kind in ["load","change"] and dest==id:return _fly_in(g,pivot,Layout.WAGONS[n])
			if kind=="tap" and source==id:offset.y=5.5*t
			if g.hand.held and g.hand.owner==id and g.hand.mode=="":offset.y=-2
		"rack":
			var id:="rack/"+str(n)
			if carry==id:return _carried(pivot,Layout.BLOCKS[n])
			if g.hand.held and g.hand.owner==id and g.hand.mode=="":
				offset.y=6 if g.hand.preview else -3
			elif g.trip.page=="yard" and g.trip.rack[n]==g.trip.target[0]:
				offset.y=6+.9*drift
		"train":
			offset.x=track_offset
			if kind=="whistle":offset.y=2*t
		"wheel":rot=roll(-travel/b)
		"crank","piston":
			var a:=travel/29.0
			offset.x=-12*sin(a)
			if key=="crank":offset.y=12*(1-cos(a))
		"wave_driver":
			var now:=clampf(event_time/1.12,0,1)
			var attention:=sin(PI*now) if kind in ["whistle","drive","join","play"] else 0.0
			rot=roll(.19*drift+.51*sin(3*PI*now)*attention)
		"puff":
			var launch:=kind in ["drive","whistle"]
			var elapsed:=event_time if launch else idle_t
			var power:float=1.0-smoothstep(1.6 if flying else 1.0,2.36 if flying else 1.65,elapsed)
			var q:=fposmod(elapsed*(1.42 if launch else .69)+b*.25,1)
			if not full:power=0
			offset=v(-46*q-66*q*drive_glow+9*sin(TAU*q),85*q,8*cos(TAU*q))
			rot=_size(power*pow(sin(PI*q),.63)*(.76+.64*q))
		"ornament":rot=roll(.09*drift)
		"lamp":rot=_size(1.0+.054*drift)
		"gate":
			if kind=="join":rot=roll(-.97*(1-smoothstep(.05,.84,event_time)))
		"sign":
			if kind=="light":rot=roll(.05*t)
		_:unknown[key]=true
	return _relative(index,rot,offset)

func pose_now(g) -> bool:
	_time(g)
	changed_groups=0
	var previous:=-1
	for index in range(1,groups.size()):
		var part:Dictionary=groups[index]
		var xf:=_transforms[part.parent]
		if labels.has(index):
			var label:Array=labels[index]
			var owner:int=label[1]
			if owner>=0:
				if previous!=owner:
					previous=owner
					_active(owner)
				xf*=_toy_joint(index,label[0],part.seed)
			else:xf*=_group(g,index,label[0],part.seed)
		elif part.kind==Motion.FLOAT:
			xf.origin.y+=2.3*ambient*sin(idle_t*part.speed+part.seed)
		if _transforms[index].is_equal_approx(xf):continue
		if _base!=null:_set_motion(index,xf)
		else:_transforms[index]=xf
		changed_groups+=1
	return changed_groups>0
