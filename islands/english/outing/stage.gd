extends "res://english/outing/movement.gd"
## 先计算关节在场景里的姿态，再把变化过的关节写回批量网格。无窗口检查也使用同一个关节计算函数。
var touched_parts:=0

func pose_now(g) -> bool:
	orientation=g.orbit.angle if state_page=="street" else 0.0
	var b:=yaw(-orientation)
	var changed:bool=b!=root_yaw
	root_yaw=b
	if _base!=null and _base.basis!=root_yaw:
		_base.basis=root_yaw
		changed=true
	full_motion=g.motion
	current_time=g.clock if full_motion else 0.0
	moment=g.age if full_motion else 2.0
	wave_phase=sin(PI*clampf(moment/0.80,0.0,1.0))
	playing_event=state_page=="street" and moment<1.22 and not g.event.is_empty()
	active_action=g.event.action if playing_event else ""
	source_id=g.event.origin if playing_event else -1
	recipient_id=g.event.dest if playing_event else -1
	speaker_id=""
	if full_motion and g.hub.speaking():
		var sentence:String=g.hub.current_voice() if g.hub.has_method("current_voice") else g.echo_line().get("key","")
		if sentence.contains("|"):speaker_id=sentence.get_slice("|",0)
	touched_parts=0
	for i in range(1,groups.size()):
		var part:Dictionary=groups[i]
		var offset:=_transforms[part.parent]
		if labels.has(i):
			var tag:Array=labels[i]
			offset*=joint(g,tag[0],part.pivot,tag[1],int(belongs[i]))
		elif full_motion:
			offset*=_inherited(part,int(belongs[i]))
		if _transforms[i].is_equal_approx(offset):continue
		if _base!=null:_set_motion(i,offset)
		else:_transforms[i]=offset
		touched_parts+=1
		changed=true
	return changed

func joint(g,key:String,pivot:Vector3,bias:float,owner:int) -> Transform3D:
	var n:=owner if state_page=="street" else -1
	match key:
		"block":return around(pivot,scale_basis(Orbit.weight(n,orientation)))
		"piece":return _piece(g,n,pivot)
		"cargo":return _passenger(n,pivot)
		"pocket":return _pouch(g)
		"flight":
			# 听词也会刷新计时器。只允许此次装配的动作播放，不把前一个飞行物件召回。
			if g.event!=built_event:return OFFSTAGE
			return _arc(int(bias))
		"prize":
			var focused:bool=state_page in ["won","recap"] or g.gesture.looking_at(g)==int(bias)
			var a:float=g.gesture.spun_to(g) if focused else 0.0
			var lift:=0.0
			var k:=1.0
			if focused:
				lift=8.5
				if full_motion:
					a+=0.13*sin(current_time*1.42)
					lift+=3.2*sin(current_time*2.1)
					var u:=clampf(moment/0.6,0,1)
					lift+=14*sin(PI*u)
					k+=0.055*sin(PI*u)
			else:k=0.94
			return around(pivot,yaw(a)*scale_basis(k),Vector3.UP*lift)
		"prize_star":
			if not full_motion:return Transform3D.IDENTITY
			var t:=current_time*2.6+bias
			return around(pivot,Basis(Orbit.VIEW,0.36*sin(t))*scale_basis(1.0+0.18*sin(t)),Vector3.UP*6*cos(t))
		"roundabout","orbiter","weathervane","finial":
			if not full_motion:return Transform3D.IDENTITY
			var t:=current_time
			var theta:=0.43*t if key=="roundabout" else 0.89*t if key=="orbiter" else 1.32*sin(t*0.63)
			return around(pivot,yaw(theta))
	return _joint_pose(key,n,pivot,bias)

func _joint_pose(key:String,n:int,pivot:Vector3,bias:float) -> Transform3D:
	var b:=Orbit.yaw_for(n)*tilt(-0.13) if n>=0 else Basis.IDENTITY
	var rot:=Basis.IDENTITY
	var delta:=Vector3.ZERO
	var age:=current_time
	var beat:=wave_phase if source_id==n and playing_event else 0.0
	var swing:=sin(current_time*2.8+n*0.97) if full_motion else 0.0
	var action:=active_action if playing_event and n==source_id else ""
	var site:Dictionary=model.sites[n] if n>=0 else {}
	match key:
		"canopy":
			var up:bool=n>=0 and site.effect in ["up","U"]
			var amount:=0.0
			if up:amount=smoothstep(0.05,0.46,moment) if action in ["up","letter"] else 1.0
			var spread:=lerpf(0.32,1.0,amount)
			rot=Basis.from_scale(v(spread,lerpf(1.39,1.0,amount),spread))
		"little_burst":
			if action!="letter" or moment>=0.82:return OFFSTAGE
			var u:=clampf(moment/0.82,0,1)
			var a:=bias*PI*0.36
			delta+=v(52.0*sin(a)*u,48*sin(PI*u)+25*cos(a)*u,12*u)
			rot=scale_basis(1.0-0.96*u)
		"hinge":
			if n>=0 and model.opened:
				var k:=smoothstep(0.21,0.86,moment) if action in ["give","beat"] else 1.0
				rot=yaw(-1.79*k)
			elif action=="beat":delta.z=-6.3*beat
		"pop_ball":
			if model.rolling and model.chapter=="home" and n>=0:
				var t:=clampf(moment/1.13,0,1) if playing_event else 1.0
				delta.y=121*absf(sin(PI*t*1.5))*(1.0-0.64*t)
				delta.x=16*t
				rot=roll(-TAU*t)
		"needle":
			if n>=0 and not site.cargo.is_empty():
				var ratio:=1.0 if action!="give" else smoothstep(0.34,0.64,moment)
				var angle:=0.91 if site.cargo[0]=="grapes" else 0.61 if site.cargo[0]=="apple" else 0.75
				rot=roll(-ratio*angle+0.28*beat*sin(moment*23))
		"switch":
			var on:bool=n>=0 and site.effect=="down"
			var amount:float=(smoothstep(0,0.24,moment) if action=="down" else 1.0) if on else 0.0
			if bias>0.5:rot=tilt(1.04*amount)
			else:delta.y=-14*amount
		"dial":
			if n>=0 and site.used:
				var u:=smoothstep(0.0,0.91,moment) if action=="spin" else 1.0
				# 终点由本条路线决定，指南针和色轮会停在不同位置。
				rot=roll(-(TAU+PI*0.5*(model.path+1))*u)
		"radar":rot=scale_basis(1+0.14*swing)
		"sailcloth":
			rot=yaw(0.12*swing)
			if action=="give" and model.chapter=="jkl":rot*=scale_basis(smoothstep(0.22,0.69,moment))
		"tire":
			if action=="ride" or action=="go":rot=roll(-TAU*smoothstep(0.0,0.77,moment))
		"tail":rot=roll(-0.12*swing-0.29*beat*sin(23*moment))
		"pet_head":rot=roll(0.042*swing+0.14*beat)
		"pinch":rot=roll(bias*(0.15*swing+0.23*beat))
		"clap":
			if action=="beat":
				var close:=sin(PI*clampf(moment/0.32,0,1))
				rot=roll(bias*0.17*close)
				delta.x=-11*bias*close
		"raindrop":
			if full_motion:
				var u:=fposmod(0.8*age+0.32*bias,1)
				delta.y=13-31*u
				rot=scale_basis(0.68+0.32*sin(PI*u))
		"banner":
			rot=yaw(0.18*swing)
			if n>=0 and not site.used:delta.y=-21
		"string":
			delta.y=-4.6*swing+34.0*beat
			rot=roll(-0.19*swing+5.3*beat)
		"fiddle_bow":delta.x=(27*sin(moment*22))*beat
		"ear":rot=roll(0.039*bias*swing+beat*bias*0.18)
		"eyes":
			if full_motion:
				var t:=fposmod(current_time+0.19*n,4.28)
				var blink:=smoothstep(0.0,0.085,t)*(1.0-smoothstep(0.085,0.19,t))
				rot=Basis.from_scale(v(1,1-0.85*blink,1))
		_:
			if key.begins_with("arm_"):
				var amount:=0.056*swing
				if action in ["wave","give","listen"]:amount+=beat*(0.91+0.24*sin(moment*21.0))
				elif key.get_slice("_",1)==speaker_id:amount+=0.50+0.18*swing
				rot=roll(bias*amount)
			elif key.begins_with("mouth_"):
				if key.get_slice("_",1)==speaker_id:rot=Basis.from_scale(v(1,1.24+absf(sin(age*14.2))*0.97,1))
			elif key.begins_with("head_"):
				rot=roll(0.033*swing+0.10*beat)
				if key.get_slice("_",1)==speaker_id:delta.y=2.4*absf(sin(age*6.9))
	return around(pivot,b*rot*b.inverse(),b*delta)

func _inherited(part:Dictionary,owner:int) -> Transform3D:
	# 借用空岛模具内部的风车、秒针、车轮和飞行动画，转轴应跟随各自所属的街区。
	var b:=Orbit.yaw_for(owner) if state_page=="street" and owner>=0 else Basis.IDENTITY
	var tau:float=current_time*part.speed+part.seed
	var sinus:=sin(tau)
	var spin:=Basis.IDENTITY
	var delta:=Vector3.ZERO
	match part.kind:
		Motion.BALLOON:
			delta=Vector3(3.1*cos(tau*0.69),4.4*sinus,0.0)
			spin=roll(0.036*cos(tau))
		Motion.FIREFLY:delta=Vector3(5.5*cos(tau*0.75),3.5*sinus,2.3*cos(tau*1.1))
		Motion.FLOAT:delta.y=3.0*sinus
		Motion.TWIRL, Motion.CLOCK:spin=Basis(VIEW,tau)
		Motion.ROCK:spin=Basis(VIEW,0.1*sinus)
		Motion.SAIL:
			delta=v(6.4*sinus,1.1*cos(tau*2),0)
			spin=roll(0.06*sin(tau*1.5))
	return around(part.pivot,b*spin*b.inverse(),b*delta)
