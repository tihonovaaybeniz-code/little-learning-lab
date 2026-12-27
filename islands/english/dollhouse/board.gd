extends "res://english/dollhouse/room.gd"
## 只将有动作的部件放入运动组。静止的木地板、家具和装饰按模具合批，不为每颗珠子创建节点。
const DEPART:={"wheels":true,"wings":true,"train_bell":true,"chimney":true,"sticker":true,
	"gift_car":true,"gift_plane":true,"gift_train":true,"seed_yellow":true,"seed_blue":true,"seed_red":true}
const TOOLS:=["water_seed","pour_milk","pour_juice","rinse_duck","dry_duck","soap_duck","hands",
	"wind","paint_plane","paint_car","brush_hair","rinse"]
var committed:=""
var released:=""
var goal:=Vector2.ZERO
var last_grab:=""
var shape_count:=0

func compose(h) -> void:
	reset()
	labels.clear()
	model=h.plan
	opened=h.secret_open
	committed=h.action
	released=""
	goal=Vector2.ZERO
	build_room()
	for key in model.objects:_object(key)
	if not committed.is_empty():
		var entry:Array=model.Story.ACTIONS[committed]
		released=entry[0]
		if entry[1]!="":goal=model.point(entry[1])
		if committed in DEPART:_delivery()
		if committed in ["pour_milk","pour_juice","water_seed","rinse_duck"]:_drops()
	if model.has("hands") and not model.has("dry"):_soap_hands()
	shape_count=0
	for key in rows:shape_count+=rows[key].size()

func _object(key:String) -> void:
	var obj:Dictionary=model.objects[key]
	var p:Vector2=obj.point
	var center:=at(p.x,p.y,obj.height)
	var size:float=obj.size
	var actor:=key in ["pal","bear"]
	var secret:=key=="secret"
	var fixture_item:bool=key in model.PLACES[model.room].slice(0,2) and not actor
	var slot:float=0.0
	if obj.attached:
		# 穿戴、手持和放上桌面的东西稍向镜头靠近，投影中心保持不变，避免穿进朋友身体。
		center+=VIEW*64.0
	if not obj.attached or actor:
		if p.y<400 and obj.slot>=0:slot=62.5
		if not secret:
			var y:float=p.y+0.8*(obj.height-slot)-2.5
			var ground:=at(p.x+3,y,slot+3.1)
			if actor:ground.y+=7.5
			clip("shadow:"+key,ground)
			shade(ground,size*0.51,size*0.32,0.30)
			shade(ground+v(-3,0.4),size*0.31,size*0.19,0.31)
			fixed()
	var base:=Basis.IDENTITY
	if actor:
		base=tilt(-0.31)*yaw(0.02 if key=="pal" else -0.26)
		if key=="pal" and model.has("tuck_in"):base=FACE*roll(-0.16)
		size/=112
	elif secret:
		size=1.0
		base=FACE
	elif fixture_item:
		size=1.0
		base=yaw(0.065 if p.x<640 else -0.065)
	else:
		size/=100
		base=tilt(-0.26)*yaw(clampf((640-p.x)*0.00039,-0.21,0.21))
	begin(center,base,size)
	clip("piece:"+key)
	if actor:
		character(key,model.pal if key=="pal" else "bear")
	elif secret:_hideaway()
	elif fixture_item:fixture(key)
	else:accessory(key)
	fixed()
	end()

func _hideaway() -> void:
	coin(Vector3.ZERO,42,11,0xa15c3a)
	coin(v(0,0,10),38,5,GOLD)
	coin(v(0,0,15),34,4,PLUM if opened else accent)
	if opened:
		begin(v(0,0,29),Basis.IDENTITY,0.79)
		clip("sidekick")
		little_friend(model.sidekick)
		fixed()
		end()
	else:
		heart(v(0,0,22),21,MILK)
		for i in 3:bead(v(-10+i*10,-24,22),2.1,GOLD)
		if model.book.finds.has(model.chapter):star(v(27,25,17),12,LEMON,Basis.IDENTITY)

func _delivery() -> void:
	var p:=at(goal.x,goal.y,109)+VIEW*172
	begin(p,FACE*tilt(0.28),0.92)
	clip("delivery")
	if released=="bench":mini_toy(model.toy)
	else:accessory(released)
	fixed()
	end()

func _drops() -> void:
	var color:int={"pour_milk":GLAZE,"pour_juice":0xffb32b}.get(committed,SKY)
	for i in 5:
		var spot:=at(goal.x,goal.y,128)+VIEW*126
		clip("drop",spot,0.054*i)
		egg(spot,5,10,5,color,FACE,0.82)
		fixed()

func _soap_hands() -> void:
	for s in [-1,1]:
		for j in 4:
			var spot:=at(640+44*s+9*sin(2*j),388+j*6,143)+VIEW*55
			clip("suds",spot,j*1.7+s)
			bead(spot,8+j,0xc8edff,0.9)
			bead(spot+v(-4,5,5),3,GLAZE)
			fixed()

static func _around(pivot:Vector3,rot:Basis,offset:=Vector3.ZERO) -> Transform3D:
	return Transform3D(rot,pivot+offset-rot*pivot)

static func _offset(px:Vector2,depth:=0.0) -> Vector3:
	return FACE*Vector3(px.x,-px.y,depth)

static func _tiny() -> Basis:
	return Basis.from_scale(Vector3.ONE*0.001)

func _piece_motion(key:String,spot:Vector3,h) -> Transform3D:
	var p:Vector2=model.point(key)
	var rot:=Basis.IDENTITY
	var shift:=Vector3.ZERO
	var t:float=h.clock
	var animated:bool=h.g.motion
	var tapped:bool=h.tapped==key
	var held:bool=h.held_key==key
	var age:float=h.pulse_age
	var wave:float=sin(PI*minf(1.0,age/0.57)) if tapped and animated else 0.0
	var carries:bool=h.sliding and held and model.can_carry(key)
	if key=="bench":return Transform3D.IDENTITY
	if carries:
		# 提到最上方时保持手指下方的投影落点；放手再回到真实家具所在的深度。
		var finger:Vector2=(h.finger-Vector2(0,21)).clamp(Vector2(124,218),Vector2(1156,561))
		shift=_offset(finger-p,373)
		rot=roll(0.10*sin(t*2.7) if animated else 0.0)
	elif animated and key=="toy" and committed=="play_toy" and h.action==committed and age<0.83:
		# 同一件发条玩具从礼物盒里跳出，落到刚空出的收纳格里，接下来还能拿在手上玩。
		var u:=smoothstep(0.0,0.83,age)
		var from:Vector2=model.RIGHT+Vector2(-92,44)
		shift=_offset((from-p)*(1.0-u)+Vector2.UP*58*sin(PI*u),172*(1.0-u))
		rot=roll(0.34*sin(TAU*u))*Basis.from_scale(Vector3.ONE*(0.12+0.88*smoothstep(0.0,0.5,u)))
	elif animated and committed!="" and h.action==committed and key==released and age<1.12:
		if committed in TOOLS:
			var target:=goal+Vector2(56,-44)
			if committed=="water_seed":target=goal+Vector2(66,-65)
			var in_t:=smoothstep(0.0,0.34,age)
			var out_t:=smoothstep(0.75,1.12,age)
			var carried:Vector2=h.source_point.lerp(target,in_t).lerp(p,out_t)
			shift=_offset(carried-p,198*(1-out_t))
			var pour:bool=committed in ["pour_milk","pour_juice","water_seed","rinse_duck"]
			rot=roll((0.98 if pour else 0.35*sin(age*28))*sin(PI*age/1.12))
		else:
			var u:=smoothstep(0.0,0.46,age)
			shift=_offset((h.source_point-p)*(1-u)-Vector2.DOWN*34*sin(u*PI),117*(1-u))
			rot=roll(0.15*sin(u*PI))
	elif held and not h.sliding:
		shift=_offset(Vector2.DOWN*2)
	elif animated:
		if key=="secret" and opened:
			rot=roll(0.14*sin(t*4.4))
			shift=_offset(Vector2.UP*(4*sin(t*3.2)))
		elif key=="clock" and not model.has("clock"):
			rot=roll(0.11*sin(t*16.0)*maxf(0,sin(t*2.9)))
		elif key=="duck" and model.has("float") and not model.has("dry_duck"):
			rot=roll(0.083*sin(t*4.3))
		elif key=="toy" and model.has("play_toy"):
			shift=_offset(Vector2(6*sin(t*3.0),-3*absf(sin(t*2.1))))
		elif key=="flower" and committed=="water_seed" and h.action==committed:
			var f:float=0.015+0.985*smoothstep(0.45,1.02,age)
			rot=Basis.from_scale(Vector3.ONE*f)
			shift=_offset(Vector2.DOWN*49.0*(1-f))
		elif key=="balloon":
			rot=roll(0.085*sin(t*2.0))
			shift=_offset(Vector2.UP*(4*sin(t*2.5)))
		elif key in ["pal","bear"] and not model.has("tuck_in"):
			shift=_offset(Vector2.UP*(2.0*sin(t*2.5)+wave*8))
		elif key in model.CLOTHES and model.objects[key].attached:
			shift=_offset(Vector2.UP*(2.0*sin(t*2.5)))
		if h.selected==key:shift+=_offset(Vector2.UP*5,7)
		if key=="toy" and tapped and age<1.25:
			var u:=age/1.25
			var loft:=56 if model.toy=="plane" else 8
			var rock:=0.26 if model.toy=="plane" else 0.04
			shift+=_offset(Vector2(36*sin(u*TAU),-loft*sin(u*PI)),41*sin(u*PI))
			rot*=roll(rock*sin(u*TAU))
		if wave>0 and key!="secret":
			rot*=roll(0.07*wave*cos(age*13))*Basis.from_scale(Vector3.ONE*(1.0+0.055*wave))
	return _around(spot,rot,shift)

func _part_motion(id:String,spot:Vector3,bias:float,h,speaker:String) -> Transform3D:
	var t:float=h.clock
	var anim:bool=h.g.motion
	var age:float=h.pulse_age
	var progress:=clampf(age/0.75,0.0,1.0) if anim and committed==h.action else 1.0
	var pulse:=sin(PI*progress)
	var rot:=Basis.IDENTITY
	var shift:=Vector3.ZERO
	if id.begins_with("piece:"):return _piece_motion(id.get_slice(":",1),spot,h)
	if id.begins_with("shadow:"):
		if h.sliding and id.get_slice(":",1)==h.held_key:rot=Basis.from_scale(Vector3.ONE*0.54)
	elif id.begins_with("mouth_"):
		if anim and id.get_slice("_",1)==speaker:rot=Basis.from_scale(Vector3(1,1.7+sin(t*17)*0.83,1))
	elif id.begins_with("arm_"):
		if anim and committed=="music" and h.action==committed and age<1.6:
			rot=roll(bias*(0.52+0.30*sin(t*7))*sin(PI*age/1.6))
		elif anim:rot=roll(0.41*pulse*bias)
	elif id.begins_with("head_"):
		if anim and not model.has("tuck_in"):
			rot=roll(0.034*sin(2.2*t)+(0.045*sin(t*9) if speaker==id.get_slice("_",1) else 0.0))
	else:
		match id:
			"ear":
				if anim:rot=roll(0.044*bias*sin(t*3.8))
			"eyes":
				if anim and fposmod(t,3.8)>3.68:rot=Basis.from_scale(Vector3(1,0.11,1))
			"sidekick":
				if anim and h.secret_age<0.59:
					var u:=smoothstep(0.0,0.59,h.secret_age)
					shift=_offset(Vector2.UP*11*sin(u*PI),40*sin(u*PI))
					rot=roll(0.14*sin(u*TAU))*Basis.from_scale(Vector3.ONE*(0.16+0.84*u+0.28*sin(u*PI)))
			"spray":
				if anim:shift.y=4*sin(t*13+bias)
			"suds":
				if anim:shift.y=4.5*sin(t*3.3+bias)
			"curtain":
				if model.has("look_out") or model.has("curtains"):
					var u:=smoothstep(0,1,progress) if committed in ["look_out","curtains"] else 1.0
					rot=Basis.from_scale(Vector3(1.0-0.74*u,1,1))
					shift.x=bias*3*u
			"lid":
				var closed:=smoothstep(0.2,0.99,progress) if model.packed() else 0.0
				rot=tilt(-1.12*(1-closed))
			"machine":
				if h.sliding and h.held_key=="bench":
					shift=_offset(h.finger-model.point("bench")-Vector2.DOWN*22,345)
				elif anim and model.has("wind"):
					shift=_offset(Vector2(19*sin(2.8*t),-12*absf(sin(t*3.7))))
					rot=yaw(0.17*sin(2.6*t))
			"wheel","propeller":
				if anim and model.has("wind"):rot=roll(-4*t) if id=="wheel" else tilt(12*t)
				elif anim and (h.action=="play_toy" or h.tapped=="toy") and age<1.25:
					var u:=smoothstep(0.0,1.25,age)
					rot=roll(-2*TAU*u) if id=="wheel" else tilt(3*TAU*u)
			"delivery":
				var u:=smoothstep(0.0,0.55,age)
				if not anim or h.action!=committed or u>=1:rot=_tiny()
				else:
					shift=_offset((h.source_point-goal)*(1-u)-Vector2.DOWN*53*sin(PI*u),120*(1-u))
					rot=roll(0.22*sin(TAU*u))*Basis.from_scale(Vector3.ONE*maxf(0.01,1.0-pow(u,4)))
			"drop":
				var u:float=(age-0.34-bias)/0.36
				if not anim or h.action!=committed or u<0 or u>1:rot=_tiny()
				else:shift=_offset(Vector2(20*(1-u),-56*(1-u*u)))
	return _around(spot,rot,shift)

func pose_house(h) -> bool:
	if _animated.is_empty():return false
	var actor:Dictionary=h.echo_line()
	var speaker:="bear" if actor.key.begins_with("bear|") else "pal"
	if not h.g.hub.speaking():speaker=""
	elif h.g.hub.has_method("current_voice") and h.g.hub.current_voice()!=actor.key:speaker=""
	elif model.chapter!="party":speaker="pal"
	var changed:=false
	for i in range(1,groups.size()):
		var group:Dictionary=groups[i]
		var xf:Transform3D=_transforms[group.parent]
		if labels.has(i):
			var marker:Array=labels[i]
			xf*=_part_motion(marker[0],group.pivot,marker[1],h,speaker)
		elif h.g.motion:
			if group.kind==Motion.TWIRL:xf*=_around(group.pivot,roll(h.clock*group.speed))
			elif group.kind==Motion.FLOAT:xf.origin.y+=2.5*sin(h.clock*group.speed+group.seed)
		if _transforms[i]!=xf:
			_set_motion(i,xf)
			changed=true
	return changed
