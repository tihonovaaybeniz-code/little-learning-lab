extends "res://english/voyage/station.gd"
## 动作在物体局部坐标系内求解。先应用父关节，再绕本零件安装点转动。
var t:=0.0
var idle_t:=0.0
var ambient:=0.0
var u:=0.0
var arc:=0.0
var pulse:=0.0
var angle:=0.0
var flying:=false
var full:=true
var unknown:={}
var timing:=[]
const TINY:=0.001

static func _size(value:float) -> Basis:
	return Basis.from_scale(Vector3.ONE*maxf(value,TINY))

static func _stretch(x:float,y:float,z:float) -> Basis:
	return Basis.from_scale(Vector3(maxf(x,TINY),maxf(y,TINY),maxf(z,TINY)))

static func _around(point:Vector3,axes:Basis,shift:=Vector3.ZERO) -> Transform3D:
	return Transform3D(axes,point+shift-axes*point)

func _relative(index:int,spin:Basis,by:Vector3) -> Transform3D:
	var frame:Array=labels[index]
	var axes:Basis=frame[2]
	var inverse:Basis=frame[3]
	return _around(groups[index].pivot,axes*spin*inverse,axes*by)

func _timing(g,n:int) -> float:
	var id:="toy/"+str(n)
	if g.hand.mode in ["perform","stage"] and not g.hand.carrying() and g.hand.owner==id:
		return g.hand.progress*.39
	var fixed_pose:float=.44 if g.trip.toys[n] in ["hit","hot","hen","cub","pig","mop","dig","dip","pan","run","rub","sip","rug","mug","fan","bug"] else 1.0
	if g.trip.page=="show" and n==1:
		return clampf((g.show_motion-.32)/1.64,0,1) if full else fixed_pose
	if g.event.get("from","")!=id or g.event.get("kind","") not in ["perform","play"]:return 0
	if not full:return fixed_pose
	var before:float=g.event.extra*.39
	return lerpf(before,1.0,clampf(g.age/1.36,0,1))

func _active(n:int) -> void:
	u=timing[n]
	arc=sin(PI*u)
	pulse=sin(TAU*u)*arc
	angle=sin(TAU*2*u)*arc

func _toy_joint(index:int,key:String,b:float) -> Transform3D:
	var spin:=Basis.IDENTITY
	var offset:=Vector3.ZERO
	var sway:=sin(idle_t*3.1+b)*ambient
	match key:
		"head":spin=roll(.042*sway+.12*pulse)
		"eyes":
			var blink:=smoothstep(1.65,1.73,idle_t)*(1.0-smoothstep(1.73,1.86,idle_t))
			spin=_stretch(1,1.0-.88*blink*ambient,1)
		"kitty_tail":spin=roll(.17*sway+.34*angle)
		"kitty_paw":spin=roll(b*1.36*arc)
		"brim":
			offset=v(-9*arc,-13+50*smoothstep(.04,.49,u),3*arc)
			spin=roll(.17*pulse)
		"butterfly":
			var q:=smoothstep(.18,.73,u)
			spin=roll(-.18*angle)*_size(q)
			offset=v(24*sin(PI*q),8*sin(PI*q),42*q)
		"mat":
			spin=_stretch(.21+.79*smoothstep(.01,.74,u),1,1)
		"roller":
			var q:=smoothstep(.01,.74,u)
			offset.x=-99*(1-q)
			spin=roll((1-q)*TAU*1.25)
		"nap_cat":
			var q:=smoothstep(.51,.96,u)
			spin=_size(q)
			offset.y=12*sin(PI*q)
		"fan":spin=roll(-TAU*3.6*smoothstep(0,1,u))
		"pan":spin=roll(.17*angle)
		"pancake":
			var q:=clampf((u-.11)/.69,0,1)
			# 翻饼一整周，落点仍在锅底，保留短暂的重力回弹。
			offset=v(8*sin(TAU*q),4*q*(1-q)*42+5*maxf(0,sin(PI*(u-.80)/.2)),3*sin(PI*q))
			spin=tilt(TAU*smoothstep(0,1,q))
		"van_wheel":spin=roll(-64*smoothstep(.04,.88,u)/18.5)
		"fold":
			var q:=1-smoothstep(.02,.74,u)
			if b==0:offset.x=34*q
			elif b==1:
				offset=v(-8*q,0,14*q)
				spin=yaw(-1.02*q)
			else:
				offset=v(-45*q,0,32*q)
				spin=yaw(-1.52*q)
		"cap":
			offset.y=25*(1-smoothstep(.04,.57,u))+3*sin(5*PI*u)*arc
			spin=roll(.12*pulse)
		"bunny_cap","bunny_hop":spin=roll(b*(.066*sway+.27*angle))
		"paw_cap","paw_hop":spin=roll(b*1.16*arc)
		"shade":spin=_stretch(1,.18+.82*smoothstep(.04,.8,u),1)
		"hen_wing":spin=roll(b*(.22*ambient*absf(sway)+1.58*absf(sin(2*PI*u))))
		"pen_ink":spin=_stretch(smoothstep(.02,.89,u),1,1)
		"pen":
			var q:=smoothstep(.02,.89,u)
			offset=v(-86*(1-q),7*sin(q*14)+14*smoothstep(.87,1,u),0)
			spin=roll(.09*angle)
		"hatch","eggshell":
			var q:=smoothstep(.043*b,.31+.043*b,u)
			if key=="hatch":
				spin=_size(q)
				offset.y=6*sin(q*PI)
			else:
				spin=roll(-.67*q)*_size(1-q)
				offset=v(5*q,9*sin(q*PI),3*(1-q))
		"contrail":spin=_size(arc)
		"rain":
			var q:=clampf(u*1.97-b*.18,0,1)
			offset.y=52*(1-q)
			spin=_size(sin(PI*q))
		"water":spin=_size(smoothstep(.36+.09*b,.60+.09*b,u))
		"basket":offset.y=-17*(1-smoothstep(.06,.56,u))
		"caught":
			var q:=smoothstep(.15,.7,u)
			offset.y=44*(1-q)+6*sin(PI*smoothstep(.7,.96,u))
			spin=roll(.39*angle)
		"flop":spin=roll(b*(.09*sway+.33*angle))
		"snout":
			offset=v(7*angle,4*arc,4*arc)
			spin=roll(.3*angle)
		"hole":spin=_size(smoothstep(.28,.59,u))
		"spade":
			offset.y=17-34*arc
			spin=roll(.34*pulse)
		"soil":
			var q:=clampf((u-.38-b*.045)/.43,0,1)
			offset=v(q*(12+b*3),4*q*(1-q)*(28+3*b),q*4)
			spin=_size(sin(PI*q))
		"grow":
			var q:=smoothstep(.12,.82,u)
			spin=roll(.11*angle)*_size(.39+.61*q+.068*arc)
		"sit":offset.y=18*(1-smoothstep(.02,.6,u))+3.7*sin(PI*smoothstep(.59,.85,u))
		"paw_sit":spin=roll(b*.52*arc)
		"foot_sit":spin=tilt(-.69*smoothstep(.21,.65,u))
		"fit":
			var q:=smoothstep(.04,.73,u)
			offset=v(0,63*(1-q),10*(1-q))
			spin=roll(.19*angle)
		"mallet":
			var q:=smoothstep(.0,.41,u)*(1-smoothstep(.43,.8,u))
			spin=roll(b*(.68*q+.09*arc))
		"dip":offset.y=-27*arc
		"cream":spin=_size(smoothstep(.36,.69,u))
		"juice":
			var q:=clampf(u*1.85-b*.25,0,1)
			offset=v(23*q,16*q,0)
			spin=_size(sin(PI*q))
		"sip":
			var q:=clampf((u-.21-b*.12)*2,0,1)
			offset.y=8*q
			spin=_size(sin(PI*q))
		"zip_seam":spin=_stretch(1,.02+.98*smoothstep(.0,.74,u),1)
		"zip":offset.y=-68*(1-smoothstep(.0,.74,u))
		"puddle":spin=_size(1.0-.98*smoothstep(.05,.82,u))
		"mop":
			offset.x=39*angle
			spin=roll(.21*pulse)
		"clean":spin=_size(smoothstep(.55,.88,u))
		"top":spin=roll(.19*angle)*yaw(-4.8*TAU*smoothstep(.0,1,u))
		"lid":
			var q:=smoothstep(.0,.57,u)
			offset=v(-17*q,21*q,5*q)
			spin=roll(.17*q)
		"steam":
			var q:=clampf((u-.16-.09*b)/.55,0,1)
			offset=v(8*angle,26*q,0)
			spin=roll(.13*angle)*_size(sin(PI*q))
		"dot":spin=_size(smoothstep(.32,.54,u))
		"dauber":
			var q:=1-smoothstep(.0,.34,u)+smoothstep(.39,.87,u)
			offset=v(29*q,8*q+21*smoothstep(.5,1,u),12*q)
			spin=roll(-.3*angle)
			if u>.54:spin*=_size(1.0-smoothstep(.54,.90,u))
		"cool":spin=roll(.81*angle)
		"wings":spin=roll(b*(.09*sway+1.58*arc+.25*angle))
		"blanket":
			offset.x=12*angle
			spin=roll(.21*angle)*yaw(.41*pulse)
		"dust":
			var q:=smoothstep(.05+.04*b,.79+.04*b,u)
			offset=v((b-2)*14*q,-51*q*q,0)
			spin=_size(1-q)
		"spoon":spin=yaw(-TAU*2.0*smoothstep(0,1,u))
		"swirl":spin=yaw(-TAU*1.75*smoothstep(.1,1,u))
		"sun":offset.y=-18*(1-smoothstep(.02,.84,u))
		"rays":spin=roll(-TAU*.47*smoothstep(0,1,u))
		"bread_lid":spin=tilt(-1.49*smoothstep(.02,.65,u))
		"bun":
			var q:=smoothstep(.29,.78,u)
			offset.y=-28*(1-q)+7*sin(PI*q)
			spin=_size(.50+.50*q)
		"wag":spin=roll(.21*sway+.48*angle)
		"run_leg":spin=roll(b*.79*sin(u*6*PI))
		"bush":spin=roll(-.12*sway+.28*pulse)
		"shutter":offset.x=55*smoothstep(.04,.7,u)
		"nut":
			var q:=smoothstep(.04,.79,u)
			offset=v(51*q,4*absf(sin(PI*2*q)),0)
			spin=roll(-51*q/26)
		"punch":offset.y=-11*arc
		"paper_star":
			var q:=smoothstep(.49,.91,u)
			offset=v(27*q,49*q,11*q)
			spin=roll(.36*angle)*_size(q)
		"paw_cub":spin=roll(b*(1.66*arc+.49*angle))
		"foot_cub":spin=roll(b*.09*pulse)
		"foam":
			var q:=smoothstep(.02*b,.51+.02*b,u)
			spin=_size(.19+.81*q+.1*sin(PI*q))
		"float":
			var q:=smoothstep(.09*b,.79+.09*b,u)
			spin=_size(q)
			offset.y=-29*(1-q)
		"drips":spin=_size(1-smoothstep(.06+b*.11,.46+b*.11,u))
		"towel":
			offset=v(22*angle,26*arc,4*arc)
			spin=roll(.14*pulse)
		_:unknown[key]=true
	return _relative(index,spin,offset)
