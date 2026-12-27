extends RefCounted
## 纸张横向沿卷曲圆弧等距行进，纵向让下角先掀起。装订端始终停在 x=0。
const Press := preload("res://islets/folio/press.gd")
const WIDTH := 566.0
const CORNER := 20.0
const CURL := 0.94
const TWIST := 0.135
const LIGHT := 0.245
const CREASE := 1018.0
const ROLL_RADIUS := 11.7
const TIP := Vector2(565.84,511.43)
const ROWS := [0.0,0.004,0.024,0.108,0.235,0.365,0.50,0.635,0.765,0.892,0.976,0.996,1.0]
const REST_ROWS := [0.0,0.004,0.108,0.50,0.892,0.996,1.0]
const AXIS_Y := Vector2(-2.0,201.0)
const GUTTER_X := [0.0,1.35,3.6,7.7,14.0,22.0,33.0,46.0,61.0]

static func top(x:float) -> float:
	var u := x/WIDTH
	return 116.0+9.0*exp(-x/35.0)-4.7*sin(PI*u)+2.7*u

static func bottom(x:float) -> float:
	return 511.7+1.1*exp(-x/45.0)-0.48*sin(PI*x/WIDTH)

static func relief(x:float) -> float:
	return -4.9*exp(-x/19.0)+5.1*sin(PI*x/WIDTH)-1.05*x/WIDTH

static func edge(x:float) -> float:
	var d := maxf(0.0,x-(WIDTH-CORNER))
	return CORNER-sqrt(maxf(0.0,CORNER*CORNER-d*d))

static func flat(x:float,q:float) -> Vector3:
	var cut := edge(x)
	var y := lerpf(top(x)+cut,bottom(x)-cut,q)
	return Vector3(x,Press.CENTER.y-y,relief(x))

static func columns(dense:bool=true) -> PackedFloat32Array:
	# 中缝、裁纸圆角多给几条母线，腹部均匀细分以免折到半程时出现棱角。
	var xs := PackedFloat32Array(GUTTER_X)
	var steps := 28 if dense else 10
	for i in range(1,steps+1):
		xs.append(lerpf(61,WIDTH-CORNER,i/float(steps)))
	for i in range(1,10):
		xs.append(WIDTH-CORNER+CORNER*sin(PI*i/18.0))
	return xs

static func arrays(dense:bool=true) -> Press:
	var surface := Press.new()
	# 固定页只保留裁角、压痕和书腹拱度，活动页单独增加扭曲所需的纵横细分。
	var xs := columns(dense)
	var rows := ROWS if dense else REST_ROWS
	var stride := rows.size()
	for i in xs.size():
		var x := xs[i]
		var shade := exp(-x/13.3)
		var band := sin(x/WIDTH*PI)
		var c := Color(1.0,0.974,0.921).lerp(Color(0.987,0.975,0.949),0.42*band)
		c = c.lerp(Color(0.938,0.867,0.776),shade)
		if i==xs.size()-1:
			c = Color(0.994,0.91,0.766)
		var first := surface.points.size()
		for q in rows:
			var tone := c.lerp(Color(1.0,0.938,0.827),0.18*pow(2.0*q-1.0,4))
			if q==0.0 or q==1.0:
				tone = tone.lerp(Color(0.925,0.748,0.533),0.46)
			var p := flat(x,q)
			var height := 0.5+0.5*(AXIS_Y.x-p.y)/AXIS_Y.y
			surface.add(p,tone,Vector2(x,height))
		if i>0:
			surface.seam(first-stride,first,stride)
	# 外缘独立折到背面。掀起的纸叶有淡金切边，翻至侧面也不会露出书芯空隙。
	var outline := PackedInt32Array()
	for i in xs.size():
		outline.append(i*stride)
	for j in range(1,stride):
		outline.append((xs.size()-1)*stride+j)
	for i in range(xs.size()-2,-1,-1):
		outline.append(i*stride+stride-1)
	for j in outline.size():
		var id := outline[j]
		var p := surface.points[id]-Vector3.BACK*1.14
		var edge_id := surface.add(p,Color(0.83,0.588,0.331,0.0),surface.uv[id])
		if j>0:
			surface.quad(outline[j-1],id,edge_id,edge_id-1)
	if not dense:
		_corner(surface)
	return surface

static func _corner(surface:Press) -> void:
	# 在下层纸上方保留一片可真实卷起的纸角。沿对角线切片，最后几条截线与圆形裁角相交。
	var sum_edge := TIP.x+TIP.y-CORNER
	var rim := sum_edge-CREASE
	var path := PackedVector2Array()
	for i in 16:
		var d := CREASE+rim*i/15.0
		path.append(Vector2(d-TIP.y,TIP.x))
	for i in range(1,6):
		var a := 0.25*PI*i/6.0
		path.append(Vector2(TIP.x-CORNER+CORNER*sin(a),TIP.x-CORNER+CORNER*cos(a)))
	var widths := [0.0,0.065,0.5,0.935,1.0]
	var previous := -1
	for row in path:
		var head := surface.points.size()
		var sum_xy := row.x+row.y+TIP.y-TIP.x
		for t in widths:
			var x := lerpf(row.x,row.y,t)
			var p := Vector3(x,Press.CENTER.y-sum_xy+x,relief(x)+0.68)
			var c := Color(1.0,0.976,0.922,0.50)
			if t==0.0 or t==1.0:
				c = Color(0.95,0.746,0.446,0.50)
			surface.add(p,c,Vector2(x,t))
		if previous>=0:
			surface.seam(previous,head,widths.size())
		previous = head
	var tip := TIP-Vector2.ONE*CORNER*(1.0-sqrt(0.5))
	var peak := surface.add(Vector3(tip.x,Press.CENTER.y-tip.y,relief(tip.x)+0.68),
		Color(0.95,0.746,0.446,0.50),Vector2(tip.x,0.5))
	for j in widths.size()-1:
		surface.tri(previous+j,previous+j+1,peak)
	# 两条切边也要随卷面转动，不能只露出一条无厚度的线。
	for side in [0,widths.size()-1]:
		var last := -1
		for i in path.size()+1:
			var id:int = peak if i==path.size() else peak-(path.size()-i)*widths.size()+side
			var lip := surface.add(surface.points[id]-Vector3.BACK*0.68,Color(0.794,0.502,0.285,0.25),surface.uv[id])
			if i>0:
				surface.quad(last,id,lip,lip-1)
			last = id

static func bend(angle:float,q:float) -> Vector2:
	# 两端角度始终在 0 和 π 之间，因此纸角不会翻到桌面以下。与纸张顶点程序共用系数。
	var wave := sin(angle)
	var a := angle+(q*2.0-1.0)*TWIST*wave
	var b := minf(CURL*wave,0.98*minf(angle,PI-angle)-TWIST*wave)
	return Vector2(a,maxf(0.0,b))

static func point(x:float,arc:Vector2) -> Vector2:
	var half_turn := arc.y*x/WIDTH
	var along := x if half_turn<0.0001 else x*sin(half_turn)/half_turn
	var tilt := arc.x-arc.y+half_turn
	return Vector2(cos(tilt),sin(tilt))*along

static func shadow_points(angle:float,side:int,q:float) -> Vector2:
	# 保留纸边和相切点各自有符号的位置。先合成区间会在过脊时把折线插成一片过宽的暗影。
	var arc := bend(angle,q)
	var ray := Vector2(side,LIGHT)
	var extent := ray.dot(point(WIDTH,arc))
	var tangent := PI*0.5+side*atan(LIGHT)
	var u := clampf((tangent-arc.x+arc.y)/(2.0*arc.y),0,1) if arc.y>0.0001 else 1.0
	return Vector2(extent,ray.dot(point(WIDTH*u,arc)))
