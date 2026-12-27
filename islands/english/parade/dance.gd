extends RefCounted
## 脚下坐标始终相对主控提供的原位计算。四个演员复用同一动作，不依赖礼物有没有手脚。
const Lines=preload("res://english/parade/lines.gd")
# 合演时草地齐跳，沙滩像浪一样接力，星光从中间展开，雪乡从两端合拢。
const DELAY:=[[0.0,0.0,0.0,0.0],[.0,.04,.08,.12],[.09,.0,.0,.09],[.0,.09,.09,.0]]
const STILL:={"jump":.48,"spin":.29,"wiggle":.42,"freeze":.54,"grow":.66,"slide":.3,"fly":.38,"shrink":.66}

static func perform(host,verb:String,seat:int,progress:float,still:bool,prior:String) -> void:
	for i in 4:
		if seat!=Lines.ALL and seat!=i:continue
		var delay:float=DELAY[host.district][i] if seat==Lines.ALL and verb!="freeze" else 0.0
		var u:=clampf((progress-delay)/(1.0-delay),0,1)
		_actor(host,i,verb,u,still,prior)

static func _actor(host,i:int,verb:String,t:float,still:bool,prior:String) -> void:
	var p:Vector2=host.origin(i)
	var size:=1.0
	var tilt:=0.0
	var yaw:=0.0
	var side:=1.0 if i in [0,2] else -1.0
	var u:float=STILL[verb] if still else t
	# 定住上一招的代表姿势，松开时回到原位。第一招也可独立做出小雕像。
	var lock:=1.0
	if verb=="freeze":
		lock=smoothstep(.0,.16,u)*(1.0-smoothstep(.88,1.0,u))
		if prior!="" and prior!="freeze":
			verb=prior
			u=STILL[prior]
		else:
			tilt=.22*side
			yaw=-.44*side
			size=.96
	var arc:=sin(PI*u)
	match verb:
		"jump":
			# 起跳前下蹲，腾空遵循抛物线，落地后轻轻回弹。
			var flight:=clampf((u-.14)/.68,0,1)
			var height:=4.0*flight*(1-flight)
			p.y-=65*height
			size=1.0-.10*sin(PI*clampf(u/.14,0,1))-.08*sin(PI*clampf((u-.82)/.18,0,1))
			tilt=side*.065*height
		"spin":
			yaw=TAU*smoothstep(.03,.96,u)
			tilt=.055*arc*side
		"wiggle":
			var sway:=sin(TAU*3*u)*arc
			p.x+=side*10*sway
			tilt=.21*side*sway
			yaw=.23*side*sway
		"grow":
			var sprout:=smoothstep(.11,.52,u)*(1.0-smoothstep(.78,1.0,u))
			size=1.0-.28*sin(PI*clampf(u/.26,0,1))+.245*sprout
			tilt=.04*side*arc
		"slide":
			p.x+=47*sin(TAU*u)*sin(PI*u)
			tilt=.07*sin(TAU*u)
		"fly":
			p.x+=34*sin(TAU*u)*arc
			p.y-=64*arc
			tilt=side*.16*sin(TAU*u)
			yaw=.37*sin(TAU*u)
			size=1.0-.055*arc
		"shrink":
			size=1.0-.46*smoothstep(.06,.53,u)*(1.0-smoothstep(.77,1.0,u))
			tilt=-.09*side*arc
	if lock<1.0:
		p=host.origin(i).lerp(p,lock)
		size=lerpf(1.0,size,lock)
		tilt*=lock
		yaw*=lock
	host.pose(i,p,size,tilt,yaw)
