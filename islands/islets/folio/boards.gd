extends RefCounted
## 从书壳底面向内逐圈包布、滚金、压入书芯。每层纸都跟随同一条拱弧。
const Press := preload("res://islets/folio/press.gd")
const Leaf := preload("res://islets/folio/leaf.gd")
const SHELL := {"paint":0xe8546c,"math":0x169c99,"english":0x8861cf}
const BRASS := Color("#edab45")
const GOLD := Color("#ffdb7b")
const MILK := Color("#fff2c9")
const HAZE := Color("#57304d")
const OUTER := 604.0
const RADIUS := 32.0
const QUARTER := 8
const SIDES := [0.0,20.0,39.0,64.0,115.0,209.0,310.0,435.0,526.0]
const STACK := [
	[0.487,-25.2,0x975548],[0.505,-24.3,0xc4865a],[0.535,-23.1,0xffda98],
	[0.565,-22.2,0xffedbf],[0.583,-21.5,0xc48657],[0.605,-20.2,0xe7ad68],
	[0.646,-18.8,0xffe6ab],[0.668,-18.0,0xfff2d1],[0.691,-17.1,0xc18960],
	[0.712,-16.3,0xe8b475],[0.757,-15.1,0xffe4a8],[0.786,-14.4,0xffefbc],
	[0.806,-13.6,0xbe8256],[0.838,-12.5,0xffce8f],[0.886,-11.3,0xffefc6],
	[0.903,-10.7,0xcb8f58],[0.928,-9.8,0xf9c07e],[0.969,-7.3,0xffefd2],
	[0.994,-5.1,0xd39763],[1.125,-3.4,0xeeb571]
]

static func fabric(subject:String,accent:int) -> Color:
	return Press.dye(SHELL[subject]).lerp(Press.dye(accent),0.115)

static func upper(x:float) -> float:
	return 99.4+0.0094*x

static func lower(x:float) -> float:
	return 522.2-0.0098*x

static func _arc(x:float,k:float,corner:float,z:float,bottom:bool) -> Vector3:
	var y := lerpf(lower(x),Leaf.bottom(x),k)-corner if bottom else lerpf(upper(x),Leaf.top(x),k)+corner
	var depth := z+Leaf.relief(x)*smoothstep(0.505,1.125,k)
	return Vector3(x,Press.CENTER.y-y,depth)

static func _outline(k:float,z:float) -> PackedVector3Array:
	var radius := lerpf(RADIUS,Leaf.CORNER,k)
	var w := lerpf(OUTER,Leaf.WIDTH,k)
	var contour := PackedVector3Array()
	for x in SIDES:
		contour.append(_arc(x,k,0.0,z,false))
	for i in QUARTER+1:
		var a := PI*0.5*i/QUARTER
		contour.append(_arc(w-radius+radius*sin(a),k,radius*(1.0-cos(a)),z,false))
	var right := _arc(w,k,radius,z,true)
	var start := contour[-1]
	for j in range(1,4):
		contour.append(start.lerp(right,j*0.25))
	for i in range(QUARTER,-1,-1):
		var a := PI*0.5*i/QUARTER
		contour.append(_arc(w-radius+radius*sin(a),k,radius*(1.0-cos(a)),z,true))
	for i in range(SIDES.size()-1,-1,-1):
		contour.append(_arc(SIDES[i],k,0.0,z,true))
	return contour

static func board(felt:Color) -> Press:
	var shape := Press.new()
	var edge := felt.lerp(HAZE,0.46)
	var rim := felt.lerp(MILK,0.43)
	var details := [
		[0.0,-43.0,edge],[0.022,-42.0,felt.lerp(HAZE,0.39)],[0.056,-38.6,edge],
		[0.091,-34.8,felt],[0.134,-32.6,rim],[0.17,-31.2,felt.lerp(MILK,0.24)],
		[0.248,-30.5,felt],[0.281,-30.2,felt.lerp(HAZE,0.23)],[0.304,-30.0,BRASS],
		[0.339,-29.8,GOLD],[0.369,-29.6,felt],[0.409,-29.5,felt.lerp(HAZE,0.19)],
		[0.471,-29.1,edge]
	]
	for layer in STACK:
		details.append([layer[0],layer[1],Press.dye(layer[2])])
	var last := -1
	for band in details:
		var k:float = band[0]
		var path := _outline(k,band[1])
		var first := shape.points.size()
		for pt in path:
			var shade := 0.085*clampf(0.5-pt.y/410.0,0.0,1.0)
			var col:Color = band[2]
			var shine := 1.0 if col==GOLD or col==BRASS else 0.0
			if k<0.47:
				# 四枚包角顺着倒圆角弯下去。保留深色底唇，让书壳和书芯有清楚的厚度差。
				var cap := smoothstep(517.0,575.0,pt.x)*smoothstep(151.0,177.0,absf(pt.y))
				var brass := BRASS.lerp(MILK,0.59 if k>0.1 and k<0.25 else 0.14)
				if k<0.08 or k>0.36:
					brass = BRASS.lerp(HAZE,0.45)
				col = col.lerp(brass,cap)
				shine = maxf(shine,cap)
			col = col.lerp(HAZE,shade)
			shape.add(pt,col,Vector2(shine,0.0))
		if last<0:
			shape.cap(first,path.size(),Vector3(302,0,-43),felt.lerp(MILK,0.18))
		else:
			shape.seam(last,first,path.size(),true)
		last = first
	_stitch(shape,felt)
	return shape

static func _stitch(shape:Press,felt:Color) -> void:
	var c := felt.lerp(MILK,0.69)
	for i in 28:
		var x := 595.8
		var y := 155.0+i*11.2
		_stroke(shape,Vector2(x,y),Vector2(x,y+5.7),-29.3,0.66,c)
	for i in 42:
		var x := 42.0+i*11.8
		var y := lerpf(upper(x),Leaf.top(x),0.198)
		_stroke(shape,Vector2(x,y),Vector2(x+6.4,y),-29.3,0.58,c)
	for y in [139.0,483.0]:
		_disc(shape,Vector2(596,y),2.6,2.6,-28.3,BRASS,HAZE,10)
		_disc(shape,Vector2(595.7,y-0.3),1.85,1.85,-27.9,MILK,GOLD,10)

static func _stroke(shape:Press,a:Vector2,b:Vector2,z:float,r:float,c:Color) -> void:
	var normal := (b-a).normalized().orthogonal()*r
	var first := shape.points.size()
	for p in [a+normal,b+normal,b-normal,a-normal]:
		shape.add(Vector3(p.x,Press.CENTER.y-p.y,z),c)
	shape.quad(first,first+1,first+2,first+3)

static func _disc(shape:Press,p:Vector2,w:float,h:float,z:float,core:Color,edge:Color,n:int) -> void:
	var a := shape.points.size()
	for i in n:
		var t := i*TAU/n
		shape.add(Vector3(p.x+w*cos(t),Press.CENTER.y-p.y+h*sin(t),z),edge,Vector2.RIGHT)
	shape.cap(a,n,Vector3(p.x,Press.CENTER.y-p.y,z),core)

static func crest(subject:String,felt:Color) -> Press:
	var shape := Press.new()
	# 开书时先看到外壳。书面是素色烫金徽记，展开之后藏回书底。
	var hub := Vector2(297,310)
	for radius in [104.0,100.0,91.0,86.0]:
		var c := GOLD if radius==104.0 or radius==91.0 else felt
		_disc(shape,hub,radius,radius,-44.0-(104.0-radius)*0.17,c.lerp(MILK,0.1),c,48)
	for i in 24:
		var p := hub+Vector2.from_angle(i*TAU/24)*95.5
		_disc(shape,p,1.8,1.8,-48.0,MILK,BRASS,6)
	for j in 2:
		var r := 79.0 if j==0 else 67.0
		var z := -48.0-j*1.1
		var count := 10 if subject=="math" else 40
		var start := shape.points.size()
		for i in count:
			var a := i*TAU/count
			var v := Vector2(sin(a),cos(a))
			match subject:
				"paint":
					v *= 0.795+0.183*cos(5.0*a)
				"english":
					v.y = (13.0*cos(a)-5.0*cos(2.0*a)-2.0*cos(3.0*a)-cos(4.0*a)+2.0)/16.0
					v.x = pow(sin(a),3.0)
				_:
					v *= 0.55 if i%2 else 1.0
			var col := BRASS if j==0 else GOLD
			shape.add(Vector3(hub.x+v.x*r,v.y*r,z),col,Vector2.RIGHT)
		shape.cap(start,count,Vector3(hub.x,0,z),GOLD if j==0 else MILK)
	for s in [-1,1]:
		for d in [-1,1]:
			for k in 2:
				var c := Vector2(297+235*s,310+136*d)
				var zb := -44.0-k*0.7
				_stroke(shape,c,c-Vector2(68*s,0),zb,2.6-k,GOLD)
				_stroke(shape,c,c-Vector2(0,63*d),zb,2.6-k,GOLD)
				_disc(shape,c-Vector2(13*s,13*d),6.4-2.5*k,6.4-2.5*k,zb,MILK,BRASS,12)
	return shape

static func spine(felt:Color) -> Press:
	var shape := Press.new()
	var xs := [-33.0,-31.0,-28.5,-26.0,-24.0,-21.0,-18.0,-14.0,-8.0,-3.0,0.0,3.0,8.0,14.0,18.0,21.0,24.0,26.0,28.5,31.0,33.0]
	var ys := [0.0,0.0028,0.007,0.0125,0.017,0.0205,0.025,0.041,0.959,0.975,0.9795,0.983,0.9875,0.993,0.9972,1.0]
	for i in ys.size():
		var t:float = ys[i]
		for x in xs:
			var u := absf(x/33.0)
			var y := lerpf(97.9+2.9*u*u,522.5-2.3*u*u,t)
			var z := -7.8-8.0*u*u
			var c := felt.lerp(HAZE,0.34*u)
			if u>0.68 and u<0.81:
				c = felt.lerp(HAZE,0.66)
			elif u>0.48 and u<=0.64:
				c = felt.lerp(MILK,0.41)
			var gild := i in [3,4,11,12]
			if gild:
				c = GOLD.lerp(BRASS,u)
				z += 0.76
			if i==0 or i==ys.size()-1:
				c = c.lerp(HAZE,0.65)
			elif i==1 or i==ys.size()-2:
				c = c.lerp(MILK,0.28)
			shape.add(Vector3(x,Press.CENTER.y-y,z),c,Vector2(1.0 if gild else 0.0,0.0))
		if i>0:
			shape.seam((i-1)*xs.size(),i*xs.size(),xs.size())
	return shape

static func _soft_light(shape:Press,x:float,y:float,r:float,alpha:float) -> void:
	# 桌沿虚焦的小片窗光与投影放在同一批里，书页下方自然遮住，不需要采样屏幕。
	var center := Press.at(x,y,-62.0)
	var color := Color(1.0,0.938,0.746,alpha)
	var root := shape.add(center,color,Vector2.RIGHT)
	var first := root+1
	for layer in 2:
		var radius := r*(0.59 if layer==0 else 1.0)
		var c := Color(color,alpha*0.71 if layer==0 else 0.0)
		for j in 12:
			var a := TAU*j/12.0
			var p := Vector3(cos(a),sin(a)*0.87,0.0)*radius
			shape.add(center+p,c,Vector2.RIGHT)
	for j in 12:
		shape.tri(root,first+j,first+(j+1)%12)
	shape.seam(first,first+12,12,true)

static func desk_shadow() -> Press:
	# 透明带不用全幅纹理。底部收短，只在 y<524 的书桌区留下投影。
	var shape := Press.new()
	_soft_light(shape,24,134,19.5,0.23)
	_soft_light(shape,12,170,7.6,0.27)
	_soft_light(shape,29,346,24.0,0.18)
	_soft_light(shape,1261,229,14.2,0.21)
	_soft_light(shape,1250,427,25.5,0.17)
	_soft_light(shape,1267,468,8.8,0.22)
	for s in [-1.0,1.0]:
		var last := -1
		for layer in [[-3.0,0.39],[2.6,0.31],[7.0,0.16],[15.0,0.059],[27.0,0.0]]:
			var v:float = layer[0]
			var points := _outline(0.0,-56.0)
			var first := shape.points.size()
			var reach := (v+3.0)/30.0
			for pt in points:
				var top := upper(pt.x)
				var bottom := lower(pt.x)
				var t := inverse_lerp(top,bottom,Press.CENTER.y-pt.y)
				var high := lerpf(top+1.5,96.5,reach)
				var low := lerpf(bottom-1.7,524.35,reach)
				pt.x = pt.x*(OUTER+v)/OUTER*s+v*0.15
				pt.y = Press.CENTER.y-lerpf(high,low,t)
				shape.add(pt,Color(0.325,0.152,0.165,layer[1]))
			if last>=0:
				shape.seam(last,first,points.size())
			last = first
	return shape
