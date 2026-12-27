extends "res://english/coach/sets.gd"
## 父子关节只提交变化的矩阵。演员开口、伸手和道具轨迹使用同一条时间线。
const AWAY:=Transform3D(Basis.IDENTITY,Plan.CAMERA.z*-3800)
var owners:=[]
var w:=Vector2.ZERO
var active:=-1
var which:=""
var quiet:=false
var age:=9.0
var voice:=-1
var spoken:=0.0
var swing:=0.0
var working:=false
var peak:=0.0
var moved:=0

func prepare(m:Reel,layout:Plan) -> void:
	assemble(m,layout)
	owners=[-1]
	for i in range(1,groups.size()):
		var info:Array=labels.get(i,[])
		var parent:int=groups[i].parent
		var role:int=owners[parent]
		if not info.is_empty() and info[0]=="player":role=int(info[1])
		owners.append(role)

func pose_now(g) -> bool:
	var hand=g.hand
	quiet=not g.motion
	age=9.0 if quiet else g.age
	w=g.weights()
	working=hand.key=="prop" and hand.moving() and hand.side>=0
	active=hand.side if working else g.performer
	which=g.m.action(active) if active>=0 else ""
	voice=g.speech.role if g.speech.active and not quiet else -1
	spoken=g.speech.age if voice>=0 else 0
	peak=sin(PI*clampf(age/.93,0,1))
	swing=absf(sin(PI*clampf(age/1.05,0,1)*3))
	moved=0
	for i in range(1,groups.size()):
		var parent:int=groups[i].parent
		var matrix:=_transforms[parent]
		if labels.has(i) and matrix!=AWAY:
			var info:Array=labels[i]
			var local:=_change(g,i,info[0],int(info[1]))
			matrix=AWAY if local==AWAY else matrix*local
		if _transforms[i].is_equal_approx(matrix):continue
		if _base==null:_transforms[i]=matrix
		else:_set_motion(i,matrix)
		moved+=1
	return moved>0

static func _about(p:Vector3,axes:Basis,delta:=Vector3.ZERO) -> Transform3D:
	return Transform3D(axes,p-axes*p+delta)

static func _scale(k:float) -> Basis:
	return Basis.from_scale(Vector3.ONE*maxf(.01,k))

func _offset(n:int,d:=Vector2.ZERO,theta:float=0,k:float=1,z:float=0) -> Transform3D:
	return _about(groups[n].pivot,roll(theta)*_scale(k),Plan.offset(d,z))

func _rail_delta() -> Vector2:
	return (plan.target[0]-plan.grip)*w.x+(plan.target[1]-plan.grip)*w.y

func _person(n:int,tag:String,i:int) -> Transform3D:
	var role:int=owners[n]
	if role<0:return Transform3D.IDENTITY
	var speaking:=role==voice
	var sign_x:=1 if role==0 else -1
	var response:=role==(0 if live else 1)
	var lift:=0.0
	var tilt_by:=0.0
	var bend:=0.0
	var depth:=0.0
	var big:=false
	match which:
		"jump" when island==14:
			lift=39*peak
			tilt_by=.09*peak*sign_x
			bend=1.5+peak*.46
			big=true
		"clap" when island==14:
			bend=-.97-.28*swing
			big=true
		"hello","bye":
			bend=1.61+.42*swing
			tilt_by=.08*sign_x
		"nose","ears" when island==6:
			if response:
				bend=2.22 if which=="ears" else -1.8
				big=which=="ears"
				depth=39
				tilt_by=.07*sin(age*20)*peak
		"sleepy" when island==13:
			if not response:tilt_by=-.27*sign_x
		"hungry" when island==13:
			if not response:bend=-.83
		_:
			if active>=0:bend=.55+.4*peak
	if tag=="player":
		if speaking:lift+=5.7*absf(sin(spoken*8.7))
		# 大幅起跳前后有轻微的挤压和延展，脚底为支点，避免像纸片平移。
		var stretch:=1.0+.055*peak if lift>15 else 1.0
		var body:=Basis.from_scale(Vector3(1/sqrt(stretch),stretch,1))
		return _about(groups[n].pivot,roll(tilt_by)*body,Plan.offset(Vector2(0,-lift)))
	if tag.begins_with("mouth_"):
		var mouth:=1.0+(2.1*absf(sin(spoken*14)) if speaking else 0.0)
		return _about(groups[n].pivot,Basis.from_scale(Vector3(1,mouth,1)))
	if tag.begins_with("head_"):
		var nod:=.055*sin(spoken*10) if speaking else 0.0
		return _about(groups[n].pivot,tilt(nod)*roll(-.065*sign_x if active>=0 else 0))
	if tag=="ear":return _about(groups[n].pivot,roll(i*.10*peak))
	if tag=="eyes":
		var blink:=clampf(absf(spoken-.74)*10.0,.16,1.0)
		if which=="sleepy" and island==13 and not response:blink=.17
		return _about(groups[n].pivot,Basis.from_scale(Vector3(1,blink,1)))
	if tag.begins_with("arm_") and (big or i==sign_x):
		var h:=Vector2.ZERO
		if which=="clap" and island==14:h=Vector2(-i*(10+swing*4),-9)
		if which=="nose" and island==6 and response:h=Vector2(-i*17,-29)
		if which=="ears" and island==6 and response:h=Vector2(i*10,-48)
		if which=="hungry" and island==13 and not response:h=Vector2(-i*20,-6)
		return _offset(n,h,bend*i,1,depth)
	return Transform3D.IDENTITY

func _film(g,n:int,i:int) -> Transform3D:
	var slot:int=g.m.order.find(i)
	if slot<0:return AWAY
	var delta:Vector2=Plan.FRAMES[slot]-Plan.FRAMES[i]
	var raised:bool=g.hand.key=="frame" and g.hand.slot==slot
	if raised and g.hand.moving() and g.m.part==Reel.Part.EDIT:
		delta+=g.hand.p-Plan.FRAMES[slot]+Vector2.UP*12
		return _offset(n,delta,.06,1.07,184)
	var little:float=peak if active==i else 0
	if raised:delta.y+=5
	elif g.m.part==Reel.Part.EDIT:delta.y-=6
	return _offset(n,delta-Vector2.DOWN*5*little,.05*little,1+little*.07)

func _under_finger(g,i:int) -> bool:
	return working and g.hand.side==i

func _carry(g,n:int,i:int) -> Transform3D:
	var source:Vector2=plan.source[i]
	var dest:Vector2=plan.target[i]
	var contact:=_under_finger(g,i)
	if contact:
		var thumb:Vector2=g.hand.p-source+Vector2.UP*14
		return _offset(n,thumb,0,1.07,211)
	var from_side:=1 if i==0 else -1
	var mix:=w[i]
	var shift:=Vector2.ZERO
	var angle:=0.0
	var z:=0.0
	var k:=1.0
	match island:
		3:
			# 镜片掠过气球后归位，留出染色结果。飘带留在风筝尾端。
			if live:
				dest=Vector2(666,418)
				k=1-.35*mix
			else:
				mix*=1-smoothstep(.54,.98,age)
				angle=.21*from_side*mix
		5:
			var action:=mix*(1-smoothstep(.68,1.16,age))
			angle=-from_side*2.06*action
			dest=Vector2(640-70*from_side,239)
			mix=action
		7:
			angle=(-.13 if live else .13)*mix if i==0 else 0
			k=1+.08*mix if i==0 else 1+.05*mix
			z=39*mix
		2,13:
			k=1-.16*mix
			if live and island==2:dest+=Vector2(0,-28)
			if island==13 and i==1:
				dest=Vector2(1120,367)
				angle=.54*mix
		15,16,17:
			k=1-.27*mix
			dest.y=337 if island==16 else 353
	shift=(dest-source)*mix
	if g.dropped and active==i and age<.48:
		# 松手从指尖位置过渡到道具挂点，不先闪回原位。
		shift=(g.release-source+Vector2.UP*14).lerp(dest-source,smoothstep(0,.48,age))
		z+=211*(1-smoothstep(0,.48,age))
	elif mix>0 and mix<1:
		shift.y-=33*sin(PI*mix)
		z+=36*sin(PI*mix)
	return _offset(n,shift,angle,k,z)

func _spring_force(g,side:int) -> float:
	if working:return w[side]
	var force:=.38*w[side]+(.62*peak if active==side else 0.0)
	if g.dropped and age<.26:force=lerpf(g.start_pose[side],force,smoothstep(0,.26,age))
	return force

func _which_layer() -> int:
	if maxf(w.x,w.y)<.44:return -1
	return 0 if w.x>w.y else 1

func _change(g,n:int,tag:String,i:int) -> Transform3D:
	if owners[n]>=0:return _person(n,tag,i)
	var q:=w[i] if i>=0 and i<2 else 0.0
	var amount:=peak if active==i else 0.0
	match tag:
		"glove":return _offset(n,g.glove()) if g.show_glove() else AWAY
		"film":return _film(g,n,i)
		"next":
			return _offset(n,Vector2.DOWN*5 if g.hand.key=="again" else Vector2.ZERO)
		"reel":return _offset(n,Vector2.ZERO,(-1 if i==0 else 1)*2.51327*smoothstep(0,1.15,age))
		"rail":
			var shift:=_rail_delta()
			if island==13:return _offset(n,shift+Vector2.UP*13*peak,-.76*w.y)
			if island==17:return _offset(n,shift,.34*(w.x-w.y))
			return _offset(n,shift)
		"guest":return _offset(n,Vector2.UP*12*peak,.12*w.x)
		"axle":return _offset(n,Vector2.ZERO,-_rail_delta().x/25)
		"lift":
			var d:Vector2=(plan.target[i]-plan.source[i])*q
			return _offset(n,d,.14*q*(-1 if i==0 else 1),1-.19*q)
		"reveal":
			if island>=15 and q<.06:return AWAY
			var gap:=-6 if island==17 else 0
			return _offset(n,Vector2(0,18*(1-q)+gap*q-amount*10),.10*amount,.68+.35*q)
		"focus":
			return _offset(n,Vector2.UP*(9*q+amount*5),.08*amount,.60+.42*q)
		"variant":return Transform3D.IDENTITY if i==_which_layer() else AWAY
		"carry":return _carry(g,n,i)
		"trail":return Transform3D.IDENTITY if i==active else AWAY
		"ball_run":
			var shift:=Vector2.ZERO
			if working:
				shift=(plan.target[g.hand.side]-plan.grip)*g.hand.progress
			elif active>=0:
				var phase:=asin(clampf(g.release_progress,0,1))/PI if g.dropped else 0.0
				var t:=clampf(age/1.27+(phase if active==0 else phase*.5),0,1)
				if active==0:shift.x=sin(t*PI)*220
				else:shift.y=-absf(sin(t*TAU))*(162 if t<=.5 else 84)
			return _offset(n,shift,-shift.x/38.0)
		"liquid":
			if active!=i or age<.33 or age>.77:return AWAY
			return _offset(n,Vector2(sin(age*40)*3,0))
		"probe":
			var side:bool=g.hand.left_ear if working else g.left_ear
			var ear:Vector2=plan.target[1] if side else plan.mirror()
			var d:Vector2=(plan.target[0]-plan.grip)*w.x+(ear-plan.grip)*w.y
			if working:d=g.hand.p-plan.grip
			elif g.dropped and age<.47:d=(g.release-plan.grip).lerp(d,smoothstep(0,.47,age))
			return _offset(n,d,.16*peak*sin(age*24))
		"tickle_ear":
			return _offset(n,Vector2.ZERO,(-1 if i==0 else 1)*w.y*(.12+.24*peak))
		"tickle_nose":return _offset(n,Vector2.ZERO,.23*w.x*peak,1+.20*w.x)
		"cloud_slide":return _offset(n,Vector2(-125*w.x,-7*w.x))
		"rainfall":
			if w.y<.34:return AWAY
			return _offset(n,Vector2(0,peak*28+sin(age*15)*9*peak))
		"umbrella_open":
			if w.y<.25:return AWAY
			return _offset(n,Vector2.ZERO,.15*peak,maxf(.05,w.y))
		"place":
			var d:=_rail_delta()
			if working:d=g.hand.p-plan.grip+Vector2.UP*12
			elif g.dropped and age<.46:d=(g.release-plan.grip+Vector2.UP*12).lerp(d,smoothstep(0,.46,age))
			return _offset(n,d,-.15*peak,1,52*peak)
		"drive":return _offset(n,(plan.target[i]-plan.source[i])*q+Vector2.UP*5*amount,-.09*amount if i==1 else 0)
		"vehicle":return _offset(n,Vector2(0,7*amount),-.15*amount)
		"quilt":return _offset(n,Vector2(0,-24*w.y))
		"dancer":
			var height:=128*_spring_force(g,0)
			return _offset(n,Vector2.UP*height,.18*peak)
		"palms":
			var close:=w.y if working else .79*w.y+(.21*swing if active==1 else 0.0)
			if g.dropped and age<.19:close=lerpf(g.start_pose.y,close,smoothstep(0,.19,age))
			return _offset(n,Vector2(83*close*(1 if i==0 else -1),-8*swing),(.24 if i==0 else -.24)*close)
		"press":
			if island==16:
				return _offset(n,(plan.target[i]-plan.source[i])*q,.06*amount)
			if island==8:return _offset(n,Vector2.DOWN*(44*q+33*amount))
			var push:=_spring_force(g,i)
			return _offset(n,Vector2.DOWN*35*push)
		"spring":
			var push:=_spring_force(g,0)
			return _offset(n,Vector2.DOWN*2.33*i*push)
		"starlight":return _offset(n,Vector2.ZERO,0,1+.09*q)
		"pet_head":return _offset(n,Vector2.ZERO,peak*.18)
		"pet_tail":return _offset(n,Vector2.ZERO,peak*.31)
		"string":return _offset(n,Vector2.DOWN*11*peak)
		"sailcloth":return _offset(n,Vector2.ZERO,.16*peak)
	return Transform3D.IDENTITY
