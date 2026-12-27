extends "res://english/invention/pottery.gd"
## 所有关节使用同一时刻的抓手和布偶状态。无渲染核对也走相同的三维矩阵，不需要窗口或截图。
const HIDDEN:=Transform3D(Basis.IDENTITY,Vector3(0,-2200,0))
var t:=0.0
var wave:=0.0
var smile:=0.0
var art:=0.0
var playing:=-1
var trick:=""
var active:=false
var show_sample:=false
var arms:=[]
var edits:=[]

static func _about(p:Vector3,b:Basis,d:=Vector3.ZERO) -> Transform3D:
	return Transform3D(b,p-b*p+d)

func _local(index:int,b:Basis,d:=Vector3.ZERO) -> Transform3D:
	var joint_data:Array=mounts[index]
	var base:Basis=joint_data[0]
	return _about(groups[index].pivot,base*b*joint_data[1],base*d)

static func _stretch(k:float) -> Basis:
	return Basis.from_scale(Vector3.ONE*k)

func update(g) -> bool:
	var q=g.book
	t=g.clock if g.motion else 0.0
	wave=sin(PI*clampf(g.age/1.08,0,1)) if g.motion else 0.0
	smile=sin(PI*clampf(g.act_age/.81,0,1)) if g.motion else 0.0
	playing=g.playing if g.motion and g.act_age<1.95 else -1
	trick=q.request.act if playing>=0 else ""
	art=clampf((g.act_age-.32)/1.43,0,1) if playing>=0 else 0.0
	active=g.motion and g.speaker==q.request.pal
	show_sample=g.sample()
	edits=Orders.parts(q.recipe_id())
	arms=Lift.solve(g.arm.gap)
	var changed:=false
	for i in range(1,groups.size()):
		var part:Dictionary=groups[i]
		var value:=_transforms[part.parent]
		if labels.has(i):
			var mark:Array=labels[i]
			value*=_pose(g,i,mark[0],mark[1])
		elif part.kind==Motion.TWIRL and playing==owners.get(i,-2):
			# 车轮和螺旋桨的转轴跟着玩具一起移动。
			value*=_about(part.pivot,roll((-2 if trick=="fly" else -1)*TAU*smoothstep(0,1,art)))
		if _transforms[i].is_equal_approx(value):continue
		if _base==null:_transforms[i]=value
		else:_set_motion(i,value)
		changed=true
	return changed

func _bot(g,i:int,key:String,s:float) -> Transform3D:
	var arm=g.arm
	var x:float=arm.center.x-Rack.BASE.x
	var b:=Basis.IDENTITY
	var d:=Vector3.ZERO
	match key:
		"carriage":d.x=x
		"wheel":b=roll(-x/21.0)
		"wing":
			if g.motion:b=roll(s*(wave*.13+.16*sin(22*t) if arm.busy or g.hand.drag else wave*.15))
		"cable":
			d.x=x
			b=Basis.from_scale(v(1,(arm.center.y-Rack.DROP-Rack.ROPE)/65,1))
		"palm":
			d=v(x,Rack.BASE.y-arm.center.y)
			b=roll(arm.sway)
		"upper":b=roll(s*arms[2])
		"lower":
			d=v(s*arms[0].x,-arms[0].y)
			b=roll(s*arms[3])
		"pad":d=v(s*arms[1].x,-arms[1].y)
	return _local(i,b,d)

func _performance(phase:float) -> Array:
	# 小车轮轴、滚球滚过的路程和起跳后落回原位的抛物线都以玩具中心为基准。
	var delta:=Vector2.ZERO
	var rotation:=Basis.IDENTITY
	var u:=phase
	var arc:=4.0*u*(1-u)
	match trick:
		"roll":
			delta.x=46.0*sin(TAU*u)*sin(PI*u)
			rotation=roll(-delta.x/46.75)
		"bounce":
			var hop:=u/.56 if u<.56 else (u-.56)/.44
			delta.y=-(76 if u<.56 else 43)*4*hop*(1-hop)
		"jump":
			var hop:=clampf((u-.12)/.76,0,1)
			delta.y=-84*4*hop*(1-hop)
			rotation=roll(.14*sin(hop*TAU))
		"fly":
			delta=Vector2(-53*sin(TAU*u),-103*arc)
			rotation=roll(.18*sin(TAU*u))*yaw(.23*sin(TAU*u))
		"spin":rotation=yaw(TAU*smoothstep(0,1,u))
		"beat":pass
		_:
			delta.y=-9*sin(PI*u)
			rotation=yaw(.32*sin(TAU*u))
	return [delta,rotation]

func _cargo(g,i:int,index:int) -> Transform3D:
	var q=g.book
	var arm=g.arm
	var start:=Rack.source(q,index)
	var point:=start
	var b:=Basis.IDENTITY
	var depth:=0.0
	if arm.cargo==index and not arm.landed:
		if arm.picked:
			# 摆动绕掌心，屏幕 y 轴向下，夹持中心与软垫使用同一根下垂向量。
			point=arm.center+(Vector2.DOWN.rotated(-arm.sway)-Vector2.DOWN)*Rack.DROP
			b=Basis(Rack.CAMERA.z,arm.angle)*_stretch(arm.size)
			depth=78.0
			if arm.busy:
				depth=lerpf(78,-35,smoothstep(arm.timeline[4],arm.timeline[5],arm.elapsed))
	elif index in q.taken:
		var pos:int=q.taken.find(index)
		var slot:int=q.assigned[pos]
		point=Rack.tray(q,slot)
		b=_stretch(Rack.served_size(q))
		depth=-35
		if playing==index:
			var effects:=_performance(art)
			point+=effects[0]
			b=effects[1]*b
			# 卡进小车后先轻轻坐稳，抓臂让开才表演动作。
			point.y-=5.0*sin(PI*clampf(g.act_age/.23,0,1))
		if g.hand.key=="gift"+str(slot) and g.hand.drag:
			b=yaw(g.hand.turn)*b
		elif slot==g.turned and g.turn_age<.35 and g.motion:
			b=yaw(g.turn_start*(1.0-smoothstep(0,.34,g.turn_age)))*b
	elif g.slip==index and g.slip_age<.34:
		var u:=smoothstep(0,.34,g.slip_age)
		point=g.slip_point.lerp(start,u)+Vector2.UP*11*sin(u*PI)
		b=roll(.065*sin(PI*2*u))
		depth=72.0*(1-u)
	elif g.hand.key=="item"+str(index) and not g.hand.drag:
		point.y+=4.0
		b=_stretch(.96)
	elif g.motion and g.flash==index and g.flash_age<.52:
		var u:=smoothstep(0,.52,g.flash_age)
		b=roll(.09*sin(u*TAU))
		point.y-=8*sin(u*PI)
	elif g.motion and g.age<.78:
		var u:=clampf((g.age-index*.07)/.53,0,1)
		point.y-=6*sin(u*PI)
		b=yaw(sin(PI*u)*.11)
	return _about(groups[i].pivot,b,Rack.offset(point-start,depth))

func _friend(g,i:int,key:String,s:float) -> Transform3D:
	if not g.motion:return Transform3D.IDENTITY
	var b:=Basis.IDENTITY
	var d:=Vector3.ZERO
	# 最后一帧保持自然睁眼，不让睡眠优化停在半个眨眼上。
	var idle:=1.0-smoothstep(3.72,4.36,g.age)
	var swing:=sin(t*2.9)*idle
	var engage:=1.0 if active else 0.0
	match key:
		"friend":
			b=roll(smile*.048)
			d.y=smile*6.2
			return _local(i,b,d)
		"ear":b=roll(s*(.028*swing+.16*smile+.11*wave))
		"eyes":
			var period:=fposmod(t+1.9,3.9)
			var blink:=smoothstep(0,.095,period)*(1-smoothstep(.095,.21,period))
			b=Basis.from_scale(v(1,1-.85*blink*idle,1))
		_:
			if key.begins_with("arm_"):
				b=roll(s*(.052*swing+.39*engage+smile*(1.07+.31*sin(t*16))+wave*(.94+.25*sin(t*19))))
			elif key.begins_with("mouth_"):
				b=Basis.from_scale(v(1+.18*smile,1+engage*(.53+1.1*absf(sin(t*13)))+.57*smile,1))
			elif key.begins_with("head_"):
				b=roll(.032*swing+.09*smile)*yaw(-.095*smile)
				d.y=2.1*engage*absf(sin(t*6.3))
	return _about(groups[i].pivot,b,d)

func _pose(g,i:int,key:String,s:float) -> Transform3D:
	var n:=int(s)
	var q=g.book
	match key:
		"carriage","wheel","wing","palm","cable","upper","lower","pad":return _bot(g,i,key,s)
		"cargo":return _cargo(g,i,n)
		"shadow":
			var flying:bool=g.arm.cargo==n and not g.arm.landed
			if n in q.taken and not flying:return HIDDEN
			if flying and g.arm.picked:
				var u:=smoothstep(0,107,Rack.source(q,n).distance_to(g.arm.center))
				return _local(i,_stretch(1-.995*u))
		"arrived":
			if n not in q.assigned:return HIDDEN
			var owner:int=q.taken[q.assigned.find(n)]
			if owner==g.arm.cargo and not g.arm.landed:return HIDDEN
			if owner==playing:return _local(i,_stretch(1.0-.21*sin(art*PI)))
		"bar":
			if show_sample:return HIDDEN
			var h:=.68+.32*absf(sin(t*7+n*.75)) if active else .81
			return _local(i,Basis.from_scale(v(1,h,1)))
		"sample":
			if not show_sample:return HIDDEN
			if n in q.assigned and q.data.page!=Orders.MAKE:return _local(i,_stretch(.82))
		"option","swatch","amount":
			var k:=["option","swatch","amount"].find(key)
			var action:String=["toy","color","amount"][k]+str(n)
			if g.hand.key==action:return _local(i,_stretch(.92))
			if (edits[k]==n+int(k==2)):
				return _local(i,yaw(.12*wave if k!=1 else 0)*_stretch(1.06),v(0,2))
		"stick","skin":
			if owners.get(i,-2)==playing and trick=="beat":
				var strike:=maxf(0,1-absf(art-(.28 if s<0 else .64))/.16)
				if key=="stick":return _local(i,roll(s*.30*smoothstep(0,1,strike)))
				var impact:=minf(absf(art-.28),absf(art-.64))
				return _local(i,Basis.IDENTITY,v(0,-2.4*(1-smoothstep(.0,.09,impact))))
		"tail","pet_head":
			if owners.get(i,-2)==playing and playing>=0:
				return _about(groups[i].pivot,roll((.32 if key=="tail" else .13)*sin(TAU*art)))
		_:return _friend(g,i,key,s)
	return Transform3D.IDENTITY
