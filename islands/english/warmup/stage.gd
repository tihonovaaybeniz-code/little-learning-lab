extends "res://english/warmup/pottery.gd"
## 邮局的活动零件只更新关节。摄像机与屏幕锚点共用 Layout，纸张的收尾位置始终落在投信口。
const AWAY:=Transform3D(Basis.IDENTITY,Vector3(0,-1500,0))
var toy_time:=1.0
var toy_wave:=0.0
var salute:=0.0
var flag:=0.0
var tapped:=false
var shine:=0.0

func _about(i:int,rotation:Basis,shift:=Vector2.ZERO,z:=0.0) -> Transform3D:
	var pivot:Vector3=groups[i].pivot
	var basis:=Layout.CAMERA*rotation*Layout.CAMERA.transposed()
	return Transform3D(basis,pivot-basis*pivot+Layout.offset(shift,z))

static func _size(factor:float) -> Basis:
	return Basis.from_scale(Vector3.ONE*factor)

func envelope_bounds() -> Rect2:
	# 二维的投递名牌和小写样张在三维视口前面。送信经过时按纸张投影暂时让开。
	var anchor:Array=anchors["letter"]
	var turn:Transform3D=_transforms[anchor[0]]
	var box:=Rect2(Layout.screen(turn*anchor[1]),Vector2.ZERO)
	for x in [-238,238]:
		for y in [-141,141]:
			box=box.expand(Layout.screen(turn*(anchor[1]+Layout.offset(Vector2(x,y)))))
	return box

func _flight(g,i:int) -> Transform3D:
	if g.book.phase==g.book.SEAL:
		if g.hand.key=="letter" and g.hand.drag:
			var d:Vector2=g.hand.letter_center()-Layout.LETTER.get_center()
			var lean:=clampf(-d.x/1700.0,-.15,.15) if g.motion else 0.0
			return _about(i,roll(lean)*_size(g.hand.letter_scale()),d,35)
		if g.motion and g.return_age<.32:
			var home:=smoothstep(0,.32,g.return_age)
			var d:Vector2=(g.dispatch-Layout.LETTER.get_center())*(1-home)
			var size:=lerpf(g.dispatch_scale,1,home)
			return _about(i,roll(clampf(-d.x/1700.0,-.15,.15))*_size(size),d,35*(1-home))
		return Transform3D.IDENTITY
	if g.book.phase!=g.book.SENT or g.post_age>=.57 or not g.motion:return AWAY
	# 先在空中收小信封，再把窄边转向投信口，最后沿深度方向进入箱内。
	var u:=smoothstep(0,.46,g.post_age)
	var feed:=smoothstep(.36,.57,g.post_age)
	var swing:=4*u*(1-u)
	var start:Vector2=g.dispatch
	var end:=Layout.SLOT
	var center:=start.lerp(end,u)+Vector2.UP*(19.0 if g.manual_post else 67.0)*swing
	var begin_angle:=clampf((Layout.LETTER.get_center().x-start.x)/1700.0,-.15,.15)
	var angle:=begin_angle*(1-u) if g.manual_post else -.22*swing
	var scale:=lerpf(g.dispatch_scale,.355,u)
	var rotation:=roll(angle)*tilt(1.43*smoothstep(.16,.48,g.post_age))*_size(scale)
	return _about(i,rotation,center-Layout.LETTER.get_center(),32-206*feed)

func _toy_pose(g,i:int) -> Transform3D:
	var pressed:bool=g.hand.key=="toy"
	if pressed and g.hand.drag:
		var turn:Vector2=g.hand.toy_rotation()
		return _about(i,yaw(turn.x)*tilt(turn.y))
	if not g.motion:return Transform3D.IDENTITY
	if pressed:return _about(i,_size(.95),Vector2.DOWN*4)
	var swing:=sin(toy_time*TAU)*toy_wave
	var d:=Vector2(0,-13*toy_wave-5*salute)
	var b:=yaw(.52*swing)
	match item:
		"lion","cat","dog","zebra","queen","rabbit":
			var hop:=fposmod(toy_time*2.0,1.0)
			d.y=-4*hop*(1-hop)*(23 if toy_time<.5 else 13)
			b=roll(.09*swing)*yaw(.41*swing)
		"train","fish","kite":
			d.x=34*swing
			d.y*=1.24
			b=roll(-.14*swing)*yaw(.29*swing)
		"ball","orange","sun":
			b=roll(-TAU*smoothstep(0,1,toy_time))
		"yoyo":
			d.y=18*toy_wave*cos(toy_time*TAU*2)
			b=roll(-.31*swing)
		"apple","pear","milk","juice","water","violin","nose":
			b=roll(.21*sin(toy_time*TAU*2)*toy_wave)*yaw(.14*swing)
		"egg","grapes","icecream","hat","umbrella","xray":
			b=roll(.12*swing)*yaw(.47*swing)*_size(1.0+.11*toy_wave)
	if g.toy_age<.45:
		var turn:Vector2=g.toy_release*(1-smoothstep(0,.45,g.toy_age))
		b=yaw(turn.x)*tilt(turn.y)*b
	return _about(i,b,d)

func _pose(g,i:int,key:String,s:float) -> Transform3D:
	var move_ok:bool=g.motion
	match key:
		"letter":return _flight(g,i)
		"press":
			if not move_ok or g.book.phase!=g.book.SEAL or g.stamp_age>.6:return AWAY
			var down:=smoothstep(.0,.18,g.stamp_age)
			var up:=smoothstep(.23,.59,g.stamp_age)
			return _about(i,roll((1-down)*.14+up*.28)*_size(maxf(.01,1-up)),Vector2(69*up,-92*(1-down)-153*up),18*(1-down))
		"wax":
			var press:=smoothstep(.09,.20,g.stamp_age) if move_ok else 1.0
			var squash:=sin(PI*smoothstep(.17,.39,g.stamp_age)) if move_ok else 0.0
			return _about(i,_size(maxf(.01,press+.058*squash)))
		"toy":return _toy_pose(g,i)
		"tail","pet_head":
			var wiggle:=sin(toy_time*TAU*2.0)*toy_wave
			return _about(i,roll((.43 if key=="tail" else .16)*wiggle))
		"cap":
			var bow:float=sin(PI*clampf((g.post_age-.51)/.68,0,1)) if move_ok else 0.0
			return _about(i,roll(-.075*salute+.088*bow),Vector2.UP*(6*salute+8*bow))
		"post_ear":return _about(i,roll(s*(.09*salute+.13*toy_wave)))
		"blink":
			if not move_ok:return Transform3D.IDENTITY
			var t:float=g.welcome_age
			var blink:=smoothstep(.36,.46,t)*(1-smoothstep(.46,.56,t))
			return _about(i,Basis.from_scale(v(1,1-.87*blink,1)))
		"address":
			return _about(i,Basis.IDENTITY,Vector2.DOWN*4) if g.hand.key=="source" and not g.hand.drag else Transform3D.IDENTITY
		"shell":
			var bounce:float=sin(PI*clampf((g.post_age-.46)/.36,0,1)) if move_ok else 0.0
			return _about(i,Basis.IDENTITY,Vector2.DOWN*(4.0 if tapped else 5*bounce))
		"flag":return _about(i,roll(lerpf(-PI,0,flag)))
		"flap":
			var gap:=0.0
			if g.book.phase==g.book.SEAL:gap=.92 if g.hand.drag or tapped else .42
			elif g.book.phase==g.book.SENT and move_ok:gap=1.0-smoothstep(.53,.78,g.post_age)
			return _about(i,tilt(1.46*gap))
		"lamp":return _about(i,_size(1.0+.036*shine))
		"mailheart":return _about(i,_size(1+.21*toy_wave+.19*shine))
	return Transform3D.IDENTITY

func update(g) -> bool:
	toy_time=clampf(g.toy_age/1.14,0,1) if g.motion else 1.0
	toy_wave=sin(PI*toy_time)
	salute=sin(PI*clampf(g.welcome_age/.88,0,1)) if g.motion else 0.0
	tapped=g.hand.key=="box"
	shine=0
	if g.book.phase==g.book.SEAL:
		shine=.72 if not g.motion or g.stamp_age>3.2 else .5+.5*sin(5*g.clock)
	flag=0
	if g.book.phase==g.book.SENT:flag=smoothstep(.43,1.05,g.post_age) if g.motion else 1.0
	var changed:=false
	for i in range(1,groups.size()):
		var part:Dictionary=groups[i]
		var value:=_transforms[part.parent]
		if labels.has(i):
			var tag:Array=labels[i]
			value*=_pose(g,i,tag[0],tag[1])
		elif part.kind==Motion.FLOAT:
			value*=_about(i,Basis.IDENTITY,Vector2.UP*(7*toy_wave))
		if _transforms[i].is_equal_approx(value):continue
		if _base==null:_transforms[i]=value
		else:_set_motion(i,value)
		changed=true
	return changed
