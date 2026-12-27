extends RefCounted
## 每对折片沿同一条纸槽装配。两侧留在 160 像素的书边，中央小景压在丝带结上。
const Press := preload("res://islets/folio/press.gd")
const PINS := [Vector3(-536,24,6),Vector3(536,-53,6),Vector3(0,161,7)]
const LIMITS := [Vector2(78,84),Vector2(75,79),Vector2(51,41)]
const GOLD := Color("#ffcd60")
const GILT := Color("#ffe5a1")
const MILK := Color("#fff6df")
const SHADOW := Color("#7b374f")

static func progression(t:float) -> Vector3:
	var arms := Vector3.ZERO
	for i in 3:
		var a := clampf((t-i*0.063)/0.873,0.0,1.0)
		# 弹片越过停点后轻轻回落。首尾严格回到 0 和 1，方便阅读器立刻开放触摸。
		arms[i] = smoothstep(0.0,0.82,a)+0.056*sin(PI*smoothstep(0.51,1.0,a))
	return arms

static func build(ground:String,felt:Color,accent:Color,second:Color) -> Press:
	var art := Press.new()
	var colors := [Color("#67c49b"),Color("#98d56d"),accent]
	match ground:
		"ocean","sand":
			colors = [Color("#42b7ce"),Color("#84e1d8"),Color("#ff9668")]
		"dusk":
			colors = [Color("#9883e2"),Color("#78bdfa"),GOLD]
		"ice":
			colors = [Color("#75c3ed"),Color("#bcf9f1"),Color("#c4adff")]
		"honey","candy":
			colors = [accent,second,GOLD]
		"sky":
			colors = [Color("#6bbcf2"),second,accent]
	for i in 3:
		var hub:Vector3 = PINS[i]
		var k := 0.62 if i==2 else (1.0 if i==0 else 0.95)
		_slot(art,hub,i,k,felt,accent)
		for s in [-1.0,1.0]:
			if i==2:
				_ribbon(art,hub,s,felt if s>0 else accent.lerp(felt,0.64))
				_petal(art,hub,i,s,Vector2(43,19),8.0,colors[0],k,1.0,ground)
				continue
			# 后排高折、前排低折和一枚短花瓣分层展开，侧边能看到 V 形纸撑。
			var tall := 49.0 if (i==0)==(s>0) else 41.0
			_petal(art,hub,i,s,Vector2(34,tall),9.25,colors[0],k,0.68,ground)
			_petal(art,hub,i,s,Vector2(47,29),8.6,colors[1],k,1.0,ground)
			_petal(art,hub,i,s,Vector2(45,12),5.8,colors[2],k,1.24,ground)
	return art

static func _slot(art:Press,hub:Vector3,id:int,k:float,felt:Color,accent:Color) -> void:
	var lip := felt.lerp(accent,0.29)
	var profile := [
		[-6.8,0.2,29.0,SHADOW],[-5.3,2.9,34.5,lip],[-2.8,4.9,37.0,lip],
		[-1.9,5.6,37.5,GOLD],[-0.8,5.9,37.0,GILT],[0.0,5.95,35.0,MILK],
		[2.1,1.1,31.0,lip.lerp(SHADOW,0.44)]
	]
	for j in profile.size():
		var part:Array = profile[j]
		var first := art.points.size()
		for s in [-1,0,1]:
			var p := Vector3(s*part[2],part[0]+0.52*s*s,part[1]-0.45*s*s)
			var tint:Color = part[3]
			art.add(hub+p*k,tint.lerp(MILK,0.15 if s==0 else 0.0),Vector2(id,0))
		if j>0:
			art.seam(first-3,first,3)

static func _petal(art:Press,hub:Vector3,id:int,s:float,tip:Vector2,w:float,
		c:Color,k:float,factor:float,ground:String) -> void:
	var edge := [
		Vector2(0.0,0.0),Vector2(0.31,-0.72),Vector2(0.63,-1.0),Vector2(0.83,-0.66),
		Vector2(1.0,0.0),Vector2(0.75,0.72),Vector2(0.57,1.0),Vector2(0.28,0.66)]
	match ground:
		"ice","sky":
			edge = [Vector2.ZERO,Vector2(0.77,-0.82),Vector2(1,0),Vector2(0.71,0.93)]
		"ocean","sand":
			edge = [Vector2.ZERO,Vector2(0.40,-0.86),Vector2(0.8,-0.64),Vector2(1.0,-0.34),
				Vector2(0.88,0.74),Vector2(0.63,1.0),Vector2(0.34,0.83)]
		"honey","candy","dusk":
			edge = [Vector2.ZERO,Vector2(0.62,-0.96),Vector2(0.89,-0.77),Vector2(1.0,-0.19),
				Vector2(0.93,0.52),Vector2(0.72,0.98),Vector2(0.35,0.76)]
	var start := Vector2(7.0,0.0)
	var axis := tip-start
	var across := axis.normalized().orthogonal()*w
	var crease := Vector2(id,s*factor)
	var root := hub+Vector3(0,0,k*factor*3.1)
	var peak := start+axis*0.56
	var center := art.add(root+Vector3(peak.x*s,peak.y,5.8)*k,c.lerp(MILK,0.34),crease)
	for pt in edge:
		var p:Vector2 = start+axis*pt.x+across*pt.y
		var ink := c.lerp(SHADOW,0.21) if pt.y*s<0.0 else c.lerp(MILK,0.09)
		if pt.x>0.93:
			ink = c.lerp(MILK,0.56)
		art.add(root+Vector3(p.x*s,p.y,pt.x*0.74)*k,ink,crease)
	for j in edge.size():
		art.tri(center,center+1+j,center+1+(j+1)%edge.size())

static func _ribbon(art:Press,hub:Vector3,s:float,dye:Color) -> void:
	# 九条经线一起沿弯曲的中心线前进。织边内嵌金丝，末端剪成燕尾而非三角贴片。
	var columns := [-1.0,-0.885,-0.77,-0.52,0.0,0.51,0.77,0.885,1.0]
	var folds := [dye.lerp(SHADOW,0.4),GOLD,dye.lerp(MILK,0.24),dye,dye.lerp(MILK,0.34),
		dye.lerp(MILK,0.11),dye,GOLD,dye.lerp(SHADOW,0.31)]
	for i in 17:
		var t := i/16.0
		var first := art.points.size()
		for j in columns.size():
			var d:float = columns[j]
			var u := t-0.13*(1.0-absf(d))*smoothstep(0.74,1.0,t)
			var width := 7.0+3.7*u
			var x := 4.0+63.0*u+6.7*sin(u*PI)-width*d*0.57
			var y := 31.8-27.8*u+7.7*sin(u*PI)-width*d*0.78
			var z := -1.6+4.7*sin(PI*u)+2.8*d*sin(TAU*u+0.4)+1.2*(1.0-d*d)
			var color:Color = folds[j]
			color = color.lerp(MILK,0.13*maxf(0.0,cos(u*TAU-1.9)))
			art.add(hub+Vector3(x*s,y,z),color,Vector2(2,3*s))
		if i>0:
			art.seam(first-columns.size(),first,columns.size())
