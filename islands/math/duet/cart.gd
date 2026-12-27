extends "res://math/duet/tokens.gd"
## 左舵开顶玩具车。车架跨在两根刚性轮轴上，车轮角度取实际行程，乘员仅在行驶中轻微点头。
const PAINT:=[0xe75145,0x168993,0x7555bd]
const TRIM:=[0xffb341,0xff9043,0x4dc5b1]
const FUR:=[0xfff4dd,0xbd7348,0xffcd44]
const RUBBER:=0x3f3445
var axles:=[]
var head_id:=0
var pilot:=-1

func make(driver:int) -> void:
	reset()
	pilot=driver
	axles=[]
	var shell:int=PAINT[driver]
	var stripe:int=TRIM[driver]
	shade(v(1,-Mech.TIRE+.9),76,43,.36,RAIL_INK)
	# 两轴分跨最高的桥顶时，底盘下缘仍要留出通行余量。
	box(v(0,2.5),53.4,5.6,24.7,RUBBER)
	box(v(0,6.77),64.8,8.7,29.26,shell)
	box(v(0,12.31),65.54,3.6,29.55,stripe)
	box(v(0,14.42),64.6,3.47,30.1,MILK)
	box(v(41,19),23.91,8.43,29.5,shell)
	egg(v(40.3,23.41),24.3,9.62,29.1,shell)
	box(v(-54.4,19.44),11.88,8.9,29.37,shell)
	box(v(-32,20.67),6.0,13.32,23.47,0x7a4044,roll(.13))
	box(v(-33,27.6),6.53,9.71,22.91,0x8d4842,roll(.13))
	box(v(-53,29.44),9.21,1.73,22.92,APRICOT)
	for s in [-1,1]:
		box(v(-1,19.42,s*26.2),44.3,7.84,3.46,shell)
		rod(v(-36,27,s*25),v(18,27,s*25),2.65,WHITE,true)
		# 车门珐琅徽记与轮轴中心之间留出高度差。
		var stamp:=v(-2,11.3,30*s)
		plate_coin(stamp,10.74,2.57,CREAM)
		star(stamp+v(0,0,3*s),7.66,stripe,Basis.IDENTITY)
		box(v(62,4.6,s*26),7.9,4.87,8.44,WHITE)
		egg(v(62,18.6,s*22),5.1,6.33,7.74,LEMON,Basis.IDENTITY,.97)
		egg(v(-63,17.2,s*24.65),4.2,5.62,7.4,0xf34436)
		box(v(-63,5.6,s*27),6.7,4.6,7.44,APRICOT)
	rod(v(24,19),v(15,37),1.92,TEAL,true)
	hoop(v(13,34),8.23,12.21,TEAL,yaw(PI*.5)*tilt(.4))
	_pilot(driver)
	for i in 2:_axle((i*2-1)*Mech.AXLE,stripe)

const RAIL_INK:=0x5a3120
func _axle(x:float,trim:int) -> void:
	var pivot:=v(x,0)
	moving(Motion.TWIRL,pivot)
	axles.append(motion)
	rod(v(x,0,-31),v(x,0,31),2.74,RUBBER)
	for s in [-1,1]:
		plate_coin(v(x,0,28*s),Mech.TIRE,7.5,RUBBER)
		plate_coin(v(x,0,35*s),13.55,1.82,0x241f2c)
		plate_coin(v(x,0,36*s),11.75,2.09,CREAM)
		plate_coin(v(x,0,38*s),8.33,1.96,trim)
		for j in 3:
			var a:=roll(j*TAU/3)
			box(v(x,0,39*s)+a.y*6.33,1.67,3.1,1.67,WHITE,a)
		plate_coin(v(x,0,41*s),4.24,2.06,TEAL)
	fixed()
	for s in [-1,1]:shade(v(x,-Mech.TIRE+1,28*s),13.3,12.2,.41,RAIL_INK)

func _pilot(driver:int) -> void:
	var fur:int=FUR[driver]
	var color:int=TRIM[driver]
	egg(v(-11,34),16.92,19.1,15.31,color)
	var front:=v(-9,44)
	for s in [-1,1]:
		rod(v(-7,37,s*12),v(10,36,s*10),4.57,color,true)
		egg(v(13,36,s*10),5.38,5.22,4.99,fur)
	egg(front,18.3,4.96,15.66,MINT)
	egg(front+v(-22,-1),13.74,4.6,4.45,MINT,roll(-.3))
	egg(front+v(-22,1),11.83,3.72,4.31,TEAL,roll(.23))
	moving(Motion.ROCK,front)
	head_id=motion
	# 车头向右，脸稍稍朝向桌前的小朋友。
	begin(v(-10,63),yaw(.54)*tilt(-.16))
	for s in [-1,1]:
		if driver==0:
			var b:=roll(-s*.21)
			egg(v(s*9.96,24,-1.36),6.15,15.5,6.91,fur,b)
			egg(v(s*10.31,25,2.72),3.6,10.93,3.8,0xff9ba1,b)
		elif driver==1:
			bead(v(s*16.31,14.1,-1.2),8.72,fur)
			bead(v(s*16.31,14.1,2.54),5.13,0xf0a79b)
		else:
			egg(v(3.2*s,18,-2.82),3.65,8.36,3.25,0xffb31e,roll(-s*.64))
	egg(Vector3.ZERO,22.74,20.24,20.75,fur)
	for s in [-1,1]:
		egg(v(s*9.43,2.99,18.12),2.76,3.39,2.47,0x3b2934)
		bead(v(s*9.43-.77,4,20.31),.94,WHITE)
		egg(v(s*13.24,-3.21,16.46),4.2,2.36,1.59,0xff9394)
	if driver==2:
		egg(v(0,-4.94,20.1),10.4,3.72,7.18,0xe56b29)
		egg(v(0,-2.43,21.37),10.08,2.42,7.3,0xff9026)
	else:
		egg(v(0,-3.66,19.57),8,6.1,4.2,CREAM)
		egg(v(0,-1.92,23.27),3.46,2.14,1.95,0xcb5262 if driver==0 else DARK)
		for s in [-1,1]:egg(v(2*s,-5.06,23.4),2.11,.84,.71,DARK,roll(-s*.35))
	end()
	fixed()

func set_pose(data:Dictionary,beat:float) -> void:
	if _base==null:return
	place(data.body)
	for i in 2:spin_about(axles[i],Vector3.BACK,data.spin[i])
	spin_about(head_id,Vector3.BACK,.049*beat,v(0,absf(beat)*1.4))
