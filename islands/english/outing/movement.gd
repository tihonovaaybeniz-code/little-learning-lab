extends "res://english/outing/assemblies.gd"
## 机关姿态全部由当前任务和手势决定。演出中断、重进和关闭动效时，直接得到相同的完成状态。
const OFFSTAGE:=Transform3D(Basis.IDENTITY,Vector3(0,-3200,0))
var orientation:=0.0
var root_yaw:=Basis.IDENTITY
var current_time:=0.0
var moment:=0.0
var full_motion:=true
var playing_event:=false
var active_action:=""
var source_id:=-1
var recipient_id:=-1
var speaker_id:=""
var wave_phase:=0.0

static func around(center:Vector3,rot:Basis,amount:Vector3=Vector3.ZERO) -> Transform3D:
	return Transform3D(rot,center+amount-rot*center)

static func scale_basis(value:float) -> Basis:
	return Basis.from_scale(Vector3.ONE*maxf(0.02,value))

func _arc(group_id:int) -> Transform3D:
	if not playing_event:return OFFSTAGE
	var row:Dictionary=journey[group_id]
	var token:String=row.name
	var kind:String=row.way
	var n:int=row.idx
	var x:float=n-(row.qty-1)*0.5
	var duration:=0.67
	var delay:=n*0.063
	var lo:=1.19
	var hi:=0.58
	var height:=72.0
	var first:Vector3=row.from
	var target:Vector3=row.to
	var spin:=0.0
	var rb:=Orbit.yaw_for(source_id)
	match kind:
		"hide":
			var side:=1.0 if source_id%3!=0 else -1.0
			duration=0.48
			hi=0.03
			spin=side*-0.61
			target+=rb.x*side*104+Vector3.UP*13
			height=68
		"slide":
			target+=Vector3.UP*23+rb.z*12
			hi=0.65
			height=113.0 if token=="bird" else 31.0 if token in ["fish","car"] else 85.0
			if dragged=="match":
				first=Orbit.offset(drag_from-Orbit.FOCUS-Vector2(0,30),orientation,650)
				height=24
				duration=0.29
				lo=0.95
		"paint":
			target=Orbit.offset(Vector2(173,643)-Orbit.FOCUS,orientation,637)
			height=66.0
			hi=0.55
		"store":
			target=Orbit.offset(POUCH-Orbit.FOCUS,orientation,620)
			hi=0.63
			height=118
			if dragged=="pack":
				first=Orbit.offset(drag_from-Orbit.FOCUS-Vector2(0,34),orientation,650)
				duration=0.27
				height=22
				lo=0.82
			elif active_action=="letter":
				height=144
				duration=0.89
				lo=0.81
			spin=-0.37
		"hand":
			var start_point:=drag_from-Vector2(0,34) if dragged=="carry" else POUCH
			first=Orbit.offset(start_point-Orbit.FOCUS+Vector2(26*x,0),orientation,630)
			target+=Vector3.UP*15+rb.z*21+rb.x*x*23
			lo=0.59 if row.qty<=3 else 0.39
			hi=0.52 if row.qty<=3 else 0.32
			height=88.0
			if dragged=="carry":
				duration=0.27
				height=21.0
			elif built_event.argument=="meet":target-=Vector3.UP*52
		"pour":
			var side:=signf((target-first).dot(rb.x))
			first+=Vector3.UP*45+rb.x*58*side
			target+=Vector3.UP*15+rb.z*10
			lo=1.08
			hi=0.40
			height=38
			duration=0.41
			delay+=0.12
			spin=-0.64*side
		"letter":
			first=Orbit.offset(POUCH-Orbit.FOCUS,orientation,630)
			target+=Vector3.UP*18+rb.z*24
			lo=0.61
			hi=0.55
			height=83
	if moment<delay or moment>=duration+delay:return OFFSTAGE
	var t:=clampf((moment-delay)/duration,0,1)
	var u:=smoothstep(0,1,t)
	var k:=lerpf(lo,hi,u)*(1.0-smoothstep(0.82,1.03,t))
	var p:=first.lerp(target,u)+Vector3.UP*height*sin(PI*t)
	# 稍微抬向镜头，经过别的摊位时不会被遮住。
	p+=root_yaw.inverse()*Orbit.VIEW*246*sin(PI*t)
	if kind=="letter":
		k=lerpf(lo,hi,u)*(1.0-smoothstep(0.70,1.03,t))
	var angle:=spin*sin(PI*t)
	return Transform3D(rb*roll(angle)*tilt(-0.16)*scale_basis(k),p)

func _passenger(n:int,anchor:Vector3) -> Transform3D:
	if n<0:return Transform3D.IDENTITY
	var site:Dictionary=model.sites[n]
	var b:=Orbit.yaw_for(n)
	var delta:=Vector3.ZERO
	var spin:=Basis.IDENTITY
	if playing_event and (active_action=="pair" and recipient_id==n or active_action=="give" and source_id==n):
		var delay:=0.20 if dragged in ["match","carry"] else 0.50
		if moment<delay:return OFFSTAGE
		spin=scale_basis(0.78+0.22*smoothstep(delay,delay+0.22,moment))
	if site.item=="ramp":
		if playing_event and active_action=="go" and n==source_id:
			var amount:=smoothstep(0.05,0.63,moment)
			delta+=b*v(-53,27)*(1.0-amount)
			if site.cargo[0]=="ball":spin=b*roll(-TAU*amount)*b.inverse()*spin
	elif site.item=="pond" and full_motion:
		delta=b.x*11*sin(current_time*1.7)
		spin=yaw(0.24*sin(current_time*1.7))*spin
	elif site.item=="lily" and source_id==n and playing_event:
		delta.y+=63*wave_phase
	elif site.item=="nest" and full_motion:
		delta.y+=3.8*maxf(0,sin(current_time*2.2))
	return around(anchor,spin,delta)

func _pouch(g) -> Transform3D:
	var pos:=Vector2.ZERO
	var lift:=0.0
	if g.gesture.motion=="carry":
		pos=g.gesture.finger-POUCH-Vector2(0,37)
		lift=155
	elif playing_event and active_action in ["take","letter","post"]:
		var arrive:=0.22 if dragged=="pack" else 0.70 if active_action=="letter" else 0.57
		if moment<arrive and model.pocket.size()==1:return OFFSTAGE
		if moment>=arrive:pos.y=-9*sin(PI*clampf((moment-arrive)/0.29,0,1))
	return Transform3D(root_yaw.inverse(),Orbit.offset(pos,orientation,lift))

func _piece(g,n:int,anchor:Vector3) -> Transform3D:
	var site:Dictionary=model.sites[n]
	var b:=Orbit.yaw_for(n)
	var delta:=Vector3.ZERO
	var spins:=Basis.IDENTITY
	var scale_by:=1.0
	var drag=g.gesture
	var picked:bool=drag.held and drag.target==n and not drag.preview
	var engaged:=source_id==n and playing_event
	var beat:=wave_phase if engaged else 0.0
	if picked and drag.motion in ["pack","match"]:
		var delta_pos:Vector2=drag.finger-g.orbit.point(n)-Vector2(0,37)
		var rise:=Orbit.offset(delta_pos,orientation,307)
		return around(anchor,scale_basis(0.91)*b*roll(-0.105)*b.inverse(),rise)
	if site.effect=="up":
		delta.y+=24*smoothstep(0,0.44,moment) if engaged else 24
	if g.selected==n:
		delta.y+=13
		if full_motion:delta.y+=3*sin(current_time*3)
	if picked:
		if drag.motion=="play":
			var offset:Vector2=drag.finger-drag.origin
			match model.guidance():
				"twist":spins=roll(clampf(-offset.x*0.018,-1.5,1.5))
				"lift","open":delta.y+=clampf(-offset.y,0,58)
				"pull":delta.y-=clampf(offset.y,0,18)
				_:delta.x=clampf(offset.x*0.54,-34,34)
		elif drag.motion=="":scale_by=0.94
	if site.item=="train" and model.running and full_motion and not engaged:
		delta.x+=23*sin(current_time*3.2)
		delta.y+=4.5*absf(sin(current_time*6.4))
	if site.item in ["bee","butterfly","bird","cloud","mist","rain","kite","sun","moon","star"] and full_motion:
		delta.y+=3.1*sin(current_time*1.86+n*1.22)
	if site.item=="sled" and model.rolling and not engaged:delta.x+=26
	if engaged:
		var u:=smoothstep(0.01,0.72,moment)
		match active_action:
			"listen","tap":
				scale_by*=1+0.105*beat
				delta.y+=12*beat
				if site.item in ["snail","bee","butterfly"]:
					delta.x+=42*beat
			"ring":
				spins=roll(0.52*sin(moment*30)*wave_phase)
				delta.y+=11*beat
			"wave":spins=roll(0.23*sin(moment*22)*wave_phase)
			"open","hop","sweep":
				if built_event.get("argument",0) is String:
					scale_by*=0.05+0.95*smoothstep(0.13,0.46,moment)
					delta.y+=23*beat
				elif active_action=="hop":
					delta.y+=75*absf(sin(PI*2*clampf(moment/0.82,0,1)))*(1.0-0.36*u)
				else:
					delta.x+=26*beat*sin(moment*29)
					spins=roll(0.33*beat*sin(moment*28))
			"beat":
				scale_by*=1.0+0.11*sin(PI*clampf(moment/0.30,0,1))
				delta.y+=7*beat
			"pour":
				var direction:=signi(recipient_id-n)
				spins=roll(-direction*1.14*beat)
				delta+=v(direction*34,54)*beat
			"spin":
				if site.item in ["robot","spool"]:spins=yaw(TAU*u)
				elif site.item not in ["compass","wheel"]:spins=roll(-TAU*u)
			"go","ride":
				if site.item not in ["ramp"]:
					delta.x+=62*beat
					delta.y+=44*beat if site.item in ["plane","rocket"] else 12*beat
					spins=roll(0.27*beat if site.item in ["plane","rocket"] else -0.1*beat)
					if site.item=="sled":delta.x+=26*u
			"stop":delta.x+=11*sin(moment*32)*beat
			"tint","give","post":
				delta.y+=8.1*beat
				spins=roll(0.11*beat*sin(moment*14))
			"letter":
				# 听到同一个字母时，动作也回应句里的动词。
				match site.item:
					"rabbit","ball":
						var quantity:=3 if site.item=="rabbit" else 2
						delta.y+=48*absf(sin(PI*quantity*clampf(moment/1.16,0,1)))
					"fish":
						delta.x+=35*beat
						spins=yaw(0.45*beat*sin(21.0*moment))
					"train":
						delta+=v(55,11)*beat
						spins=roll(0.045*beat*sin(27.0*moment))
					"kite","hat":delta+=v(22,74)*beat
					"xray","zebra","orange","sun":scale_by*=1.0+0.24*beat
					"queen","cat","dog","lion":spins=roll(0.18*beat*sin(moment*15))
					"violin","yoyo","umbrella","water":delta.y+=5*beat
					_:
						delta.y+=24*beat
						spins=roll(0.16*beat*sin(moment*15))
	if full_motion and site.item in ["bear","bunny"] and model.friendly:
		delta.x+=26*(1 if site.item=="bear" else -1)
	if site.item=="snowman" and model.rolling:delta.y+=8*wave_phase if playing_event else 0
	return around(anchor,b*spins*b.inverse()*scale_basis(scale_by),b*delta)
