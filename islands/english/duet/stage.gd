extends "res://english/duet/counter.gd"
## 同一套关节变换用于游戏和无渲染核验。静止的关节不提交，机关随手势进度先动，松手才成交。
var pressure:=0.0
var work:=0.0
var spin:=0.0
var flourish:=0.0
var quiet:=false
var elapsed:=0.0
var showing:=false
var playing:=false
var offset_count:=0
var drive_phase:=0.0
var active_role:=-1
var tool_sign:=1.0
var choose_time:=0.0
var parents:={}

static func signature(m) -> Array:
	var phase:int=m.state()
	var key:=[m.world,m.book.data.swap,phase,m.row.batch,m.row.total%2]
	if phase==Scene.TALK:key.append_array([m.row.wish,m.row.offer])
	elif phase!=Scene.PICK:key.append_array([m.material(),m.detail()])
	return key

func prepare(m) -> void:
	assemble(m)
	parents.clear()
	for i in range(1,groups.size()):
		if joints.has(i):parents[i]=joints[i].inverse()

func _update_drive(g) -> void:
	quiet=not g.motion
	elapsed=g.clock if not quiet else 0
	active_role=g.speech.role if g.speech.active and not quiet else -1
	var id:String=g.event.get("id","")
	playing=stage_mode==Scene.DONE and id in ["again","center","listen"] and g.play_age<1.82
	showing=stage_mode==Scene.PICK and id in ["center","demo"] and g.age<1.42
	var age:float=g.play_age if playing else (g.age if showing else g.tool_age)
	var reached:bool=stage_mode==Scene.ALBUM or (stage_mode!=Scene.PICK and g.m.row.worked)
	var hand:Dictionary=g.hands.find("tool")
	var active:bool=not hand.is_empty() and hand.drag
	var start:=0.0 if showing or playing else float(g.tool_start)
	tool_sign=g.tool_turn
	drive_phase=8 if quiet or stage_mode==Scene.ALBUM else age
	work=1.0 if reached else 0.0
	pressure=0.0
	if active:
		work=hand.fraction
		pressure=work
		tool_sign=-1.0 if hand.sweep<0 else 1.0
	elif not quiet and (reached or showing) and drive_phase<1.8:
		work=lerpf(start,1.0,smoothstep(0,.41,age))
		pressure=work*(1-smoothstep(.45,.84,age))
	spin=tool_sign*TAU*work
	if active and g.m.shop[4]=="turn":spin=-hand.sweep
	elif not quiet and reached and not playing and not active and g.m.shop[4]=="turn" and age<.49:
		# 手指放开后沿刚才方向转到下一整圈，避免手轮突然跳回竖直。
		spin=lerpf(g.tool_angle,tool_sign*TAU,smoothstep(0,.49,age))
	flourish=0 if quiet or drive_phase>=1.37 else sin(PI*clampf((drive_phase-.17)/1.2,0,1))
	if active:flourish=sin(work*PI)
	choose_time=8.0 if quiet else g.trim_age

func pose_now(g) -> bool:
	_update_drive(g)
	offset_count=0
	for i in range(1,groups.size()):
		var parent:int=groups[i].parent
		var matrix:=_transforms[parent]
		if labels.has(i):
			var entry:Array=labels[i]
			matrix*=_pose(g,i,entry[0],entry[1])
		if _transforms[i].is_equal_approx(matrix):continue
		if _base==null:_transforms[i]=matrix
		else:_set_motion(i,matrix)
		offset_count+=1
	return offset_count>0

static func _around(p:Vector3,b:Basis,delta:=Vector3.ZERO) -> Transform3D:
	return Transform3D(b,p-b*p+delta)

func _local(n:int,b:Basis,delta:=Vector3.ZERO) -> Transform3D:
	var basis:Basis=joints.get(n,Basis.IDENTITY)
	return _around(groups[n].pivot,basis*b*parents.get(n,Basis.IDENTITY),basis*delta)

static func _size(k:float) -> Basis:
	return Basis.from_scale(Vector3.ONE*maxf(.001,k))

func _physical(g,n:int,id:String) -> Transform3D:
	var role:=Layout.owner(id)
	var h:Dictionary=g.hands.find(id)
	var p:Vector3=groups[n].pivot
	var chosen:bool=id==("wish"+str(g.m.wish_slot())) if role==0 else id==("offer"+str(g.m.offer_slot()))
	if id.begins_with("trim"):chosen=g.m.row.trim==int(id.right(1))
	var turn:=0.0
	var stretch:=1.0
	var delta:=Vector2.ZERO
	var z:=0.0
	if chosen:
		delta.y=-11
		stretch=1.08
	if not h.is_empty():
		if h.drag:
			delta=h.p-Layout.project(p)+Vector2(0,-17)
			z=286
			turn=clampf(-delta.x*.0008,-.17,.17) if not quiet else 0.0
			stretch=1.13
		else:
			delta.y+=5
			stretch*=.92
	elif not quiet and g.age<.44 and g.event.get("id")==id:
		var t:=smoothstep(0,.44,g.age)
		var arc:=sin(t*PI)
		if g.event.dragged:
			delta=Vector2(g.event.origin-Layout.project(p)).lerp(delta,t)
			z=265*(1-t)
		delta.y-=17*arc
		turn=.14*sin(TAU*t)
		stretch+=.06*arc
	return _around(p,roll(turn)*_size(stretch),Layout.offset(delta,z))

func _actors(g,n:int,id:String,weight:float) -> Transform3D:
	var role:int=side_of.get(n,-1)
	var dancer:bool=role<0 and world==14 and stage_mode in [Scene.MAKE,Scene.DONE,Scene.ALBUM]
	var speaking:bool=role>=0 and role==active_role
	var voice_time:float=g.speech.age
	var front:=1 if role>=0 and Layout.seat(g.m,role)==0 else -1
	var focused:bool=role==Layout.owner(g.event.get("id","")) and role>=0
	var nod:=sin(PI*clampf(g.age/.63,0,1)) if focused and not quiet else 0.0
	var wave:=sin(PI*clampf(g.play_age/1.5,0.0,1.0)) if artwork and not quiet else 0.0
	var shift:=Vector3.ZERO
	var basis:=Basis.IDENTITY
	if id=="person":
		shift.y=4*nod+6*wave
		if not g.hands.find("actor"+str(role)).is_empty():shift.y-=4
		basis=roll(.04*front*wave)
		if g.event.get("id")=="swap" and g.age<.55 and not quiet:
			var t:=smoothstep(0,.55,g.age)
			shift.y+=10*sin(PI*t)
			basis*=yaw(-front*.52*(1-t))
	elif id.begins_with("arm_"):
		var angle:=.68*wave+.59*nod
		if speaking:angle+=.64+.16*sin(voice_time*13)
		if dancer:
			if item.id=="clap":
				var clap:=flourish*absf(sin(9.3*drive_phase))
				shift.x-=31*weight*clap
				shift.z+=clap*19
				shift.y+=clap*12
			else:angle=.9*flourish
		elif int(signf(weight))!=front:angle*=.45
		basis=roll(weight*angle)
	elif id.begins_with("mouth_") and speaking:
		basis=Basis.from_scale(v(1.0,1.32+1.66*absf(sin(voice_time*15.4)),1))
	elif id.begins_with("head_"):
		var talk:=sin(voice_time*8) if speaking else 0.0
		basis=roll(front*(.05*talk+.08*nod))
		shift.y=absf(talk)*1.65
	elif id=="ear":basis=roll(weight*(.19*nod+.16*wave))
	elif id=="eyes" and speaking:
		var t:=fposmod(voice_time+role*.17,2.3)
		basis=Basis.from_scale(v(1,1-.84*smoothstep(.21,.28,t)*(1-smoothstep(.28,.37,t)),1))
	return _local(n,basis,shift)

func _hero(g,n:int) -> Transform3D:
	var p:Vector3=groups[n].pivot
	var delta:=Vector2.ZERO
	var b:=yaw(g.twist)
	var id:String=g.event.get("id","")
	var from_goods:=id.left(-1) in ["offer","wish"] or id=="yes"
	if not quiet and stage_mode==Scene.MAKE and from_goods and g.age<.53:
		var t:=smoothstep(.0,.53,g.age)
		var pos:Vector2=g.event.origin
		delta=(pos-Layout.project(p))*(1-t)-Vector2(0,49*sin(t*PI))
		b*=roll(.12*sin(TAU*t))*_size(.47+.53*t)
	elif not quiet and artwork:
		var wave:=sin(clampf(g.play_age/.76,0,1)*PI)
		delta.y=-13*wave
		b*=roll(.085*wave)*_size(1+.04*wave)
	if not g.hands.find("center").is_empty():b*=_size(.98)
	return _around(p,b,Layout.offset(delta,delta.length()*.46))

func _pose(g,n:int,id:String,w:float) -> Transform3D:
	if id.left(-1) in ["offer","wish","trim"]:return _physical(g,n,id)
	if id=="person" or id in ["ear","eyes"] or id.begins_with("head_") or id.begins_with("mouth_") or id.begins_with("arm_"):
		return _actors(g,n,id,w)
	if id=="product":return _hero(g,n)
	var b:=Basis.IDENTITY
	var shift:=Vector3.ZERO
	match id:
		"compare":
			if not quiet and g.age<.52:
				var t:=smoothstep(0,.52,g.age)
				var slot:int=g.m.wish_slot() if w==0 else g.m.offer_slot()
				var source:=Layout.pick(g.m,int(w),slot)
				var p:Vector3=groups[n].pivot
				var delta:Vector2=(source-Layout.project(p))*(1-t)
				delta.y-=33*sin(PI*t)
				return _around(p,_size(.71+.29*t),Layout.offset(delta,200*(1-t)))
		"display","machine","gramophone","prev","next":
			var key:String={"machine":"again" if artwork else "tool","gramophone":"listen","display":"center"}.get(id,id)
			var finger:Dictionary=g.hands.find(key)
			if not finger.is_empty() and not finger.drag:
				shift.y=-3
				b=_size(.96)
			if id=="display" and not quiet and g.age<.57:b*=yaw(.13*sin(PI*g.age/.57))
		"record":
			if not quiet and g.speech.group=="story":b=yaw(elapsed*3)
		"horn":
			if not quiet and g.speech.group=="story":b=_size(1+.04*absf(sin(elapsed*10)))
		"addition":
			if choose_time<.51:
				var p:Vector3=groups[n].pivot
				var t:=smoothstep(0,.51,choose_time)
				var delta:Vector2=(g.trim_from-Layout.project(p))*(1-t)
				delta.y-=32*sin(PI*t)
				return _around(p,_size(.86+.14*t),Layout.offset(delta,220*(1-t)))
		"postmark","impression","ticket_hole":
			b=_size(.02+.98*work+.1*flourish)
			shift.z=2.6*flourish
		"photo_subject":
			b=_size(.51+.49*work)
			shift.y=2.5*flourish
		"juice_level":b=Basis.from_scale(v(1,.045+.955*work,1))
		"canopy_open":
			var spread:=.27+.73*work
			b=Basis.from_scale(v(spread,1.31-.31*work,spread))
		"lift_toy":
			shift.y=-16+16*work+7*flourish
			b=roll(.08*flourish)
		"parcel_bow":b=_size(.03+.97*work)
		"basket_lift":
			shift.y=-7+7*work+6*flourish
			b=roll(.095*flourish)
		"insert":
			shift.x=-inward*25*(1-work)
			shift.z=10*(1-work)
			b=roll(.13*(1-work))*_size(.73+.27*work)
		"sewn":
			b=_size(.09+.91*work)
			shift.y=-9*(1-work)
		"rattle":
			var h:Dictionary=g.hands.find("tool")
			var amount:=flourish*sin(drive_phase*19.0)
			if not h.is_empty() and h.drag:amount=h.sweep
			b=roll(-.22*amount)
			shift.x=amount*7
		"snow_dust":
			shift.y=flourish*(13+10*sin(drive_phase*8+w))
			shift.x=flourish*4*cos(drive_phase*10+w*2)
		"sprout":b=_size(.18+.82*work)
		"visitor":
			shift+=v(15*(1-work),-9*(1-work)+3*flourish,0)
			b=roll(.17*flourish)
		"bead_in":
			var t:=smoothstep(w*.084,.66+w*.084,work)
			shift.y=-10*(1-t)+5*flourish
			b=roll((1-t)*.8)
		"travel":
			shift.x=inward*12*flourish
			b=roll(.08*flourish)
		"magic":
			shift+=v(13*inward*(1-work),25*(1-work)+17*sin(PI*work),0)
			b=roll(TAU*work)
		"zipper":shift.y=-36*(1-work)
		"dance":
			match item.id:
				"jump":shift.y=flourish*23*absf(sin(7*drive_phase))
				"turn":b=yaw(spin)
				_:b=roll(.095*flourish)
		"raise_sail":
			var sail:=.18+.82*work
			b=Basis.from_scale(v(1,sail,1))
		"lit":b=_size(.3+.7*work)
		"piston":shift.y=-11.5*pressure
		"shutter":shift.y=-7.8*pressure
		"flash":b=_size(.01+sin(PI*clampf((pressure-.64)/.78,0,1)))
		"lens":
			shift.z=4*pressure
			b=roll(.31*pressure)
		"fruit_flat":b=Basis.from_scale(v(1+.19*pressure,1-.77*pressure,1))
		"spout":b=_size(.02+.98*pressure)
		"parasol_grip":shift.y=20*work
		"reel":b=yaw(spin)
		"unspool":b=Basis.from_scale(v(1+.61*work,1,1))
		"outward":shift.x=-inward*19*work
		"lift_case":
			shift.y=11*work
			b=roll(.05*flourish)
		"inward":shift.x=inward*21*work
		"spin_wheel":b=roll(spin)
		"needle":shift.y=-4.0*absf(sin(spin*2))
		"fabric":shift.x=work*7
		"pour_can":b=roll(-inward*.99*pressure)
		"drip":
			b=_size(.001+.98*pressure)
			shift.y=-8*pressure
		"loom_bead":shift.x=-inward*4*work-w*1.4*work
		"stretch":b=Basis.from_scale(v(1+.33*work,1,1))
		"punch_arm":b=roll(.25*pressure)
		"wand_tip":b=roll(-inward*.68*pressure)
		"twinkle":b=_size(.02+.94*pressure)
		"seam":b=roll(-w*.14*(1-work))
		"die":shift.y=-13*pressure
		"ship_rope":shift.y=-13*work
		"ship_flag":shift.y=-18*(1-work)
		"bulb":b=_size(.3+.7*work)
		"pull_cord":b=Basis.from_scale(v(1,1+.72*pressure,1))
		"switch_bead":shift.y=-16*pressure
		"tire","wheel":b=roll(spin)
		"pet_head":b=roll(.13*flourish)
		"tail":b=roll(.42*flourish*sin(17*drive_phase))
		"clap":shift.x=-6.5*flourish*w
		"raindrop":shift.y=flourish*8*sin(8*drive_phase+w)
		"string":shift.y=-9*flourish
		"fiddle_bow":shift.x=9*flourish*sin(10*drive_phase)
	return _local(n,b,shift)
