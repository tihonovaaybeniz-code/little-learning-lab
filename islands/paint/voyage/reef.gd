extends "res://paint/voyage/mold.gd"
## 四个水域各有起伏的沙床、礁石和近景小礼物。地形和摆动物件共享网格，每帧只传潮汐时间。
const WATER := [Color("#62c3cc"),Color("#56b795"),Color("#85cddd"),Color("#4466ae")]
const WASH := [Color("#5ecadb16"),Color("#2ba27745"),Color("#ffd66926"),Color("#1322619e")]
const SAND := [0xffdd9f,0xcbe697,0xffe3aa,0x7885d1]
const ROCKS := [
	[0x8d87be,0x61b5bc,0x7ba5cd],[0x479886,0x539da2,0x88c284],
	[0xf5a988,0xd39288,0xe59e72],[0x493a8c,0x5051a5,0x7350a0]
]
const CORALS := [0xff637a,0xff835c,0xffa443,0xe974a6]
const ALGAE := [0x73d57a,0x45c7a3,0x34af92,0xb3e16e]
const SHELLS := [0xfd8882,0xe59bce,0xffb973,0x74d7da]
const MOON := [0x88d8fe,0xd78dfb,0x76f5ee,0xffdf8c]
var site := 0

func make(which: int, special: bool) -> void:
	collect=false
	small=true
	site=which
	if special:
		match site:
			0:_coral(0,45,0,0.64,0,true)
			1:
				_grass(0,45,0,0.57,5,true)
				oval(0,48,65,16,35,paintable(0x9fdb64),2,0,STILL,15)
			2:_shell(0,26,0,1.30,0,true)
			3:_crystal(0,32,0,0.82,2,true)
		return
	_floor()
	for side in [-1,1]:
		_border(side)
	for j in 27:
		var x := -630.0+j*49.0
		var y := 169.0+22.0*sin(j*11.37)+24*cos(j*1.71)
		var r := 7.0+7.0*sin(j*2.17)+5.0
		var tone: Color=paintable(SAND[site]).lerp(Color.WHITE,0.18+0.23*sin(j*0.92))
		oval(x,y,1.4*r,0.69*r,r,tone,-271+9.0*sin(j*1.2),0.06*sin(j*0.9),STILL,9)
	for i in 5:
		var x := -402+i*181
		var y := 134+11*(i%3)
		match site:
			0:
				if i%2==0:_coral(x,y,-522,0.25,i%4)
				else:_grass(x,y,-509,0.28,3)
			1:_grass(x,y,-542,0.33+(i%2)*0.18,4)
			2:_shell(x,y,-469,0.41,i%4)
			3:_crystal(x,y,-490,0.38,i%4)

func _floor() -> void:
	var cols := 34
	var rows := 9
	for j in rows+1:
		var t := j/float(rows)
		for i in cols+1:
			var x := -673.0+1346.0*i/cols
			var y := 101.0+t*252+14.0*cos(x*0.012+2*t)+12.0*sin(x*0.005+site+t*4.0)
			var z := -716.0+t*504.0+8.0*sin(x*0.052+t)
			var c := paintable(SAND[site]).lerp(Color.WHITE,0.18*(sin(x*0.013+t*4.6)*0.5+0.5))
			_point(Vector2(x,y),z,c,10,t)
			if j==0 or i==0:continue
			var n := vertices.size()-1
			_triangle(n-cols-2,n-cols-1,n-1)
			_triangle(n-1,n-cols-1,n)

func _border(side: int) -> void:
	var n := 0 if side<0 else 1
	for i in 4:
		var x := (653-i*64)*side
		var y := 109+17*i+16*n
		var scale := 1.0-0.13*i
		oval(x,y,129*scale,97*scale,76*scale,paintable(ROCKS[site][(i+n)%3]),-439+26*i,side*(0.38-0.17*i),STILL,18)
		oval(x-55*side,y+25,54*scale,43*scale,45*scale,paintable(ROCKS[site][(i+1+n)%3]),-284+19*i,0.22,STILL,13)
	match site:
		0:
			_grass(side*596,113,-422,1.24,4)
			_coral(side*592,127,-284,1.08,1-n)
			_coral(side*467,161,-271,0.51,2+n)
			_shell(side*357,165,-189,0.61,n)
		1:
			_grass(side*612,137,-389,1.39,5)
			_grass(side*526,135,-332,1.03,5)
			_grass(side*411,173,-280,0.61,4)
			_shell(side*322,156,-218,0.59,n+1)
		2:
			_grass(side*629,106,-569,0.93,3)
			_coral(side*612,124,-346,0.87,2)
			_shell(side*546,105,-246,1.15,1+n)
			_shell(side*449,149,-192,0.83,3*n)
			_shell(side*291,153,-172,0.65,3-n)
		3:
			_crystal(side*581,128,-321,1.64,n+1)
			_crystal(side*448,179,-238,0.62,3*n)
			_grass(side*623,95,-485,1.21,3)
			_crystal(side*306,174,-211,0.51,0)

func _coral(x: float, y: float, z: float, size: float, tone: int, gift: bool = false) -> void:
	var paint_color := paintable(CORALS[tone])
	for j in 5:
		var i := j-2
		var w := i*33.0*size
		var h := (166-34*absi(i)+11*cos(i*8.0))*size
		var r := 14.0*size
		var dz := z+j*3
		tube([[x,y+9,0,0],[x+0.12*w,y-25*size,r*1.21,r],[x+0.85*w,y-0.57*h,r,r],
			[x+w,y-h+8*size,r*0.69,r*0.7],[x+w,y-h,0,0]],paint_color,dz,STILL,4,12)
		oval(x+w,y-h+6*size,r*0.81,r*0.83,r*0.89,paintable(0xffdc85),dz,0,SPARK if gift else STILL,10)
		if i==0:continue
		var offset := signf(w)*20.0*size
		oval(x+w+offset*0.43,y-h*0.73,r*1.78,r*0.54,r*0.54,paint_color,dz-2,-0.61*signf(w),STILL,10)
	oval(x,y+4*size,49*size,18*size,28*size,paintable(0xe87766),z+5,0,STILL,13)

func _grass(x: float, y: float, z: float, size: float, blades: int, gift: bool = false) -> void:
	for j in blades:
		var i := j-(blades-1)*0.5
		var dx := i*32.0*size
		var h := size*(191.0-absf(i)*21.0+35.0*sin(8.9*i+x))
		var r := 19.0*size
		var bend := sin(j+0.72)*18.0*size
		var shade := paintable((MOON if site==3 else ALGAE)[j%4])
		var dz := z+7.0*j
		tube([[x+0.23*dx,y+24,0,0],[x+0.40*dx,y-13*size,0.83*r,0.46*r],
			[x+0.64*dx+bend,y-h*0.46,r,r*0.55],[x+dx-bend*0.23,y-0.8*h,0.74*r,0.31*r],
			[x+dx,y-h,0,0]],shade,dz,LEAF,5,12)
		if gift:
			oval(x+0.66*dx,y-29*size,9,12,8,paintable(0xffdf73),z+38,0.35*i,SPARK,9)

func _shell(x: float, y: float, z: float, size: float, tone: int, gift: bool = false) -> void:
	var c := paintable(SHELLS[tone])
	for j in 9:
		var a := (j-4)*0.267
		var r := size*(39.0-1.5*absi(j-4))
		var center := Vector2(x,y)+Vector2.from_angle(a-PI*0.5)*r
		oval(center.x,center.y,r*1.15,11.0*size,10*size,c.lerp(Color.WHITE,0.12+0.052*absi(j-4)),z-5.0*absi(j-4),a-PI*0.5,STILL,13)
	oval(x,y,36*size,12*size,14*size,c,z+3.0,0,STILL,12)
	if gift:
		oval(x,y-18,24,24,23,paintable(0xfff0d9),z+28,0,SPARK,18)
		oval(x,y,66,13,26,paintable(0xffa278),z+36,0,STILL,18)

func _crystal(x: float, y: float, z: float, size: float, tone: int, gift: bool = false) -> void:
	var shade := paintable(MOON[tone])
	for i in 5:
		var dx := (i-2)*21*size
		var h := size*(114-23*absi(i-2))
		var r := 14.0*size
		var p := Vector2(x+dx,y-h)
		var dz := z-6*absi(i-2)
		tube([[x+dx*0.25,y+6*size,0,0],[x+dx*0.55,y-h*0.31,r,r],[p.x,p.y+24*size,r,r],
			[p.x,p.y,0,0]],shade,dz,SPARK,3,8)
	oval(x,y,63*size,25*size,43*size,paintable(0x684faf),z+5.0,0,STILL,18)
	if gift:
		for k in 5:
			var a := TAU*k/5.0-PI*0.5
			oval(x+14*cos(a),y-28+14*sin(a),25,10,11,paintable(0xffec7d),z+49,a,SPARK,12)
