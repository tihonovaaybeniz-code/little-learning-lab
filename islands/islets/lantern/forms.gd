extends RefCounted
## 车木、玻璃吹制、弯管与缝制布片共用一组索引缓冲。只在换灯或首次用到模具时制网格。
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var faces := PackedInt32Array()
var frame := Transform3D.IDENTITY

static func dye(c:int,finish:int=0,part:int=-1) -> Color:
	var tint := Color.hex((c<<8)|255)
	tint.a = (finish*4+part+1)/255.0
	return tint

func put(p:Vector3,n:Vector3,c:Color) -> int:
	var i := points.size()
	points.append(frame*p)
	normals.append((frame.basis*n).normalized())
	colors.append(c)
	return i

func tri(a:int,b:int,c:int) -> void:
	# Godot 从外看正面是顺时针。钝角、曲面端帽和内壁都按自身法线排三角形。
	var cross := (points[b]-points[a]).cross(points[c]-points[a])
	if cross.length_squared()<0.000000000001:
		return
	faces.append(a)
	if cross.dot(normals[a]+normals[b]+normals[c])<=0.0:
		faces.append(b)
		faces.append(c)
	else:
		faces.append(c)
		faces.append(b)

func join(a:int,b:int,count:int,loop:=true) -> void:
	for i in (count if loop else count-1):
		var j := (i+1)%count
		tri(a+i,a+j,b+i)
		tri(a+j,b+j,b+i)

func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func lathe(profile:Array,count:int,tint:=Color.WHITE,inward:=false,row_dye:=[]) -> void:
	var circle := PackedVector3Array()
	for j in count:
		var a := TAU*j/count
		circle.append(Vector3(sin(a),0,cos(a)))
	var side := -1.0 if inward else 1.0
	var closed:bool = profile[0]==profile[-1]
	var prev := -1
	var axis := false
	for i in profile.size():
		var v:Vector2 = profile[i]
		var l:Vector2 = profile[i-1] if i>0 or closed else v
		var r:Vector2 = profile[i+1] if i<profile.size()-1 else (profile[1] if closed else v)
		if closed and i==0:
			l = profile[-2]
		var tangent := (v-l).normalized()+(r-v).normalized()
		var tone:Color = row_dye[i] if i<row_dye.size() else tint
		var first := points.size()
		var pole := is_zero_approx(v.x)
		if pole:
			put(Vector3.UP*v.y,Vector3.UP*side*(-1.0 if i==0 else 1.0),tone)
		else:
			for e in circle:
				var normal := (e*tangent.y-Vector3.UP*tangent.x)*side
				put(e*v.x+Vector3.UP*v.y,normal,tone)
		if i>0:
			if pole or axis:
				var hub := first if pole else prev
				var rim := prev if pole else first
				for j in count:
					tri(hub,rim+j,rim+(j+1)%count)
			else:
				join(prev,first,count)
		prev = first
		axis = pole

func sphere(segments:int,rings:int) -> ArrayMesh:
	var profile := []
	for i in rings+1:
		var t := PI*i/rings
		profile.append(Vector2(sin(t),-cos(t)))
	lathe(profile,segments)
	return mesh()

func pipe(path:PackedVector3Array,widths:PackedFloat32Array,sides:int,tone:=Color.WHITE,closed:=false) -> void:
	# 每截小圆管的切线沿中心线，截面半径渐变时同步倾斜法线。首尾各保留一个平口。
	var start := points.size()
	for i in path.size():
		var left := (i-1+path.size())%path.size() if closed else maxi(i-1,0)
		var right := (i+1)%path.size() if closed else mini(i+1,path.size()-1)
		var along := path[right]-path[left]
		var p := along.normalized()
		var v := Vector3(p.y,-p.x,0).normalized()
		var w := v.cross(p).normalized()
		var slope := (widths[right]-widths[left])/maxf(0.0001,along.length())
		var first := points.size()
		for j in sides:
			var a := j*TAU/sides
			var n := v*cos(a)+w*sin(a)
			put(path[i]+n*widths[i],n-p*slope,tone)
		if i>0:
			join(first-sides,first,sides)
	if closed:
		join(start,points.size()-sides,sides)
	else:
		var last := points.size()-sides
		# 切口法线沿管轴，不沿外壁。分开这圈顶点以保留明确的切口和一致的绕序。
		_cover(start,sides,path[0]-path[1],tone)
		_cover(last,sides,path[-1]-path[-2],tone)

func _cover(first:int,sides:int,axis:Vector3,tone:Color) -> void:
	var n := (frame.basis*axis).normalized()
	var base := points.size()
	for i in sides:
		points.append(points[first+i])
		normals.append(n)
		colors.append(tone)
	for i in range(1,sides-1):
		tri(base,base+i,base+i+1)

func arc(begin:float,end:float,radius:float,width:float,steps:int=24,sides:int=8,tone:=Color.WHITE) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var loop := is_equal_approx(end-begin,TAU)
	for i in (steps if loop else steps+1):
		var a := lerpf(begin,end,float(i)/steps)
		path.append(Vector3(cos(a),sin(a),0)*radius)
		radii.append(width)
	pipe(path,radii,sides,tone,loop)

func moon() -> ArrayMesh:
	var path := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in 35:
		var t := i/34.0
		var a := lerpf(1.07,TAU-1.07,t)
		path.append(Vector3(0.90*cos(a)+0.14,0.935*sin(a),0))
		widths.append(0.022+0.354*pow(sin(t*PI),0.81))
	pipe(path,widths,14)
	return mesh()

func heart() -> ArrayMesh:
	var cut := PackedVector2Array()
	const COUNT := 44
	for i in COUNT:
		var a := TAU*i/COUNT
		var x := 0.985*sin(a)*sin(a)*sin(a)+0.015*sin(a)
		var y := (13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)+2.5)/15.6
		cut.append(Vector2(x,y))
	var prev := -1
	for ring in [Vector2(0,-1),Vector2(0.52,-0.95),Vector2(0.84,-0.74),
		Vector2(0.968,-0.38),Vector2(1,0),Vector2(0.968,0.38),Vector2(0.84,0.74),
		Vector2(0.52,0.95),Vector2(0,1)]:
		var first := points.size()
		for i in COUNT:
			var dir := cut[(i+1)%COUNT]-cut[(i+COUNT-1)%COUNT]
			var normal := Vector3(-dir.y,dir.x,0).normalized()*pow(ring.x,4.0)
			normal.z = ring.y
			var p:Vector2 = cut[i]*ring.x
			put(Vector3(p.x,p.y,ring.y),normal,Color.WHITE)
		if prev>=0:
			join(prev,first,COUNT)
		prev = first
	return mesh()

func canopy() -> ArrayMesh:
	# 一块有八分之一圆周的伞布，边沿起伏、相邻拼缝抬高。正反布面由滚边收口。
	const SIDES := 6
	const LENGTH := 8
	for face in 2:
		var s := 1.0 if face==0 else -1.0
		for i in LENGTH+1:
			var u := 0.012+0.988*i/LENGTH
			var row := points.size()
			for j in SIDES+1:
				var v := float(j)/SIDES
				var a := PI*(v-0.5)/4.0
				var ridge := cos(v*TAU)
				var r := u*(1.0+0.022*u*ridge)
				var y := 1.0-u*u*(0.835+0.126*ridge*u)+s*0.031
				var radial := Vector3(sin(a),0,cos(a))
				var n := radial*(u*(1.67+0.378*ridge*u))+Vector3.UP
				n -= Vector3(cos(a),0,-sin(a))*sin(v*TAU)*0.84*u*u
				put(radial*r+Vector3.UP*y,n*s,Color.WHITE)
			if i>0:
				join(row-SIDES-1,row,SIDES+1,false)
	var last := LENGTH*(SIDES+1)
	join(last,last+(LENGTH+1)*(SIDES+1),SIDES+1,false)
	return mesh()

func sail() -> ArrayMesh:
	# 前帆和主帆共用一道弯截面，风把布心从索边向前鼓起。
	const W := 6
	const H := 9
	for side in 2:
		var s := 1.0 if side==0 else -1.0
		for i in H+1:
			var t := 0.97*i/H
			var row := points.size()
			for j in W+1:
				var u := float(j)/W
				var width := 1.0-t
				var p := Vector3(width*u,t+0.058*width*u,0.92*width*sin(u*PI)+0.078*s)
				var normal := Vector3(-0.92*PI*cos(PI*u),0.92*sin(PI*u),1)
				put(p,normal*s,Color.WHITE)
			if i>0:
				join(row-W-1,row,W+1,false)
	var count := (W+1)*(H+1)
	join(0,count,W+1,false)
	join((W+1)*H,count+(W+1)*H,W+1,false)
	for j in [0,W]:
		for i in H:
			var a:int = j+(W+1)*i
			var b:int = a+W+1
			tri(a,b,a+count)
			tri(a+count,b,b+count)
	return mesh()

func gore() -> ArrayMesh:
	# 皮球由八瓣等分球皮缝成，接缝顶点共用球面法线。彩条随球滚动，不依赖屏幕坐标。
	const LAT := 16
	const LON := 5
	for i in LAT+1:
		var t := PI*(i/float(LAT)-0.5)
		var row := points.size()
		for j in LON+1:
			var a := (float(j)/LON-0.5)*PI/4.0
			var p := Vector3(cos(t)*sin(a),sin(t),cos(t)*cos(a))
			put(p,p,Color.WHITE)
		if i>0:
			join(row-LON-1,row,LON+1,false)
	return mesh()

func sparkle() -> ArrayMesh:
	# 只有几像素大的粒子不需要整颗奖星的圆角，十个轮廓点加两枚顶点即可。
	var top := put(Vector3.UP,Vector3.UP,Color.WHITE)
	var bottom := put(Vector3.DOWN,Vector3.DOWN,Color.WHITE)
	for i in 10:
		var a := TAU*i/10.0-PI/2.0
		var n := Vector3(cos(a),0,sin(a))
		put(n*(1.0 if i%2==0 else 0.53),n,Color.WHITE)
	for i in 10:
		var j := (i+1)%10
		tri(top,2+i,2+j)
		tri(bottom,2+j,2+i)
	return mesh()
