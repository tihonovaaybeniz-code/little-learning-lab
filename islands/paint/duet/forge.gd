extends RefCounted
## 彩光玩具的几何工台。同一零件上的宝石、铜边和木座合并到一个网格。
## 模型采用设计像素作为世界单位，正面为 +Z。正面观察时，顺时针面片朝向镜头。
var pts := PackedVector3Array()
var ns := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var surface := PackedVector2Array()
var tris := PackedInt32Array()

func mesh() -> ArrayMesh:
	var attrs := []
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX]=pts
	attrs[Mesh.ARRAY_NORMAL]=ns
	attrs[Mesh.ARRAY_COLOR]=colors
	attrs[Mesh.ARRAY_TEX_UV]=uv
	attrs[Mesh.ARRAY_TEX_UV2]=surface
	attrs[Mesh.ARRAY_INDEX]=tris
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
	return result

func point(p: Vector3, n: Vector3, color: Color, sheen: float, shade: float,
		coords: Vector2 = Vector2.ZERO) -> int:
	var index := pts.size()
	pts.push_back(p)
	ns.push_back(n.normalized())
	colors.push_back(color)
	surface.push_back(Vector2(sheen,shade))
	uv.push_back(coords)
	return index

func face(i: int, j: int, k: int) -> void:
	var cross := (pts[j]-pts[i]).cross(pts[k]-pts[i])
	var reverse := cross.dot(ns[i]+ns[j]+ns[k])>0.0
	tris.append(i)
	tris.append(k if reverse else j)
	tris.append(j if reverse else k)

func _stitch(a: int, b: int, n: int) -> void:
	for i in n:
		var j := (i+1)%n
		face(a+i,a+j,b+i)
		face(a+j,b+j,b+i)

func oval(p: Vector3, radii: Vector3, color: Color, sheen: float = .45,
		basis: Basis = Basis.IDENTITY, slices: int = 12, rings: int = 7) -> void:
	var down := point(p-basis.z*radii.z,-basis.z,color,sheen,.83)
	var base := pts.size()
	for j in range(1,rings):
		var lat := PI*(float(j)/rings-.5)
		var a := pts.size()
		for i in slices:
			var dir := Vector2.from_angle(TAU*i/slices)*cos(lat)
			var unit := Vector3(dir.x,dir.y,sin(lat))
			point(p+basis*(unit*radii),basis*(unit/radii),color,sheen,.91+.09*unit.z)
		if j>1:_stitch(a-slices,a,slices)
	var top := point(p+basis.z*radii.z,basis.z,color,sheen,1.0)
	for i in slices:
		var j := (i+1)%slices
		face(down,base+i,base+j)
		face(top,top-slices+j,top-slices+i)

func pin(start: Vector3, end: Vector3, r: float, c: Color, sheen: float = .45, n: int = 10) -> void:
	var dir := (end-start).normalized()
	var side := dir.cross(Vector3.UP if absf(dir.y)<.99 else Vector3.RIGHT).normalized()
	var top := dir.cross(side)
	var base := pts.size()
	for p in [start,end]:
		for i in n:
			var a := Vector2.from_angle(i*TAU/n)
			var normal := side*a.x+top*a.y
			point(p+normal*r,normal,c,sheen,1.0)
	_stitch(base,base+n,n)

func arc(origin: Vector3, radius: float, wire: float, a: float, b: float, c: Color,
		parts: int = 14, slices: int = 8, sheen: float = .38) -> void:
	var start := Vector3.ZERO
	var end := Vector3.ZERO
	for j in range(parts+1):
		var phi := lerpf(a,b,float(j)/parts)
		var dir := Vector3(cos(phi),sin(phi),0)
		var center := origin+dir*radius
		if j==0:start=center
		if j==parts:end=center
		var idx := pts.size()
		for i in slices:
			var polar := Vector2.from_angle(i*TAU/slices)
			var normal := dir*polar.x+Vector3.BACK*polar.y
			point(center+normal*wire,normal,c,sheen,1.0)
		if j>0:_stitch(idx-slices,idx,slices)
	oval(start,Vector3.ONE*wire,c,sheen,Basis.IDENTITY,8,4)
	oval(end,Vector3.ONE*wire,c,sheen,Basis.IDENTITY,8,4)

func ring(profile: Array, color: Color, sheen: float, n: int = 96, lobes: int = 0,
		amount: float = 0.0, transform: Transform3D = Transform3D.IDENTITY) -> void:
	# 剖面按内侧向前、外侧向后的顺序绕一圈。波瓣只拉伸外缘，玻璃开口保持正圆。
	var first := pts.size()
	var normal_matrix := transform.basis.inverse().transposed()
	for j in profile.size():
		var v: Vector2=profile[j]
		var tangent: Vector2=(profile[(j+1)%profile.size()]-profile[j-1]).normalized()
		var out := Vector2(-tangent.y,tangent.x)
		var ramp := clampf((v.x-185.0)/24.0,0,1)
		var idx := pts.size()
		for i in n:
			var a := TAU*i/n
			var rim := Vector2.from_angle(a)
			var radius := v.x+amount*ramp*(.5+.5*cos(lobes*a))
			var slope := -.5*amount*ramp*lobes*sin(lobes*a)/radius
			var tilt := (rim-slope*Vector2(-rim.y,rim.x))*out.x
			var normal := normal_matrix*Vector3(tilt.x,tilt.y,out.y)
			var pt := transform*Vector3(radius*rim.x,radius*rim.y,v.y)
			point(pt,normal,color,sheen,clampf(.9+out.y*.12,.7,1))
		if j>0:_stitch(idx-n,idx,n)
	_stitch(pts.size()-n,first,n)

func wire(radius: float, z: float, thick: float, c: Color, transform: Transform3D = Transform3D.IDENTITY,
		n: int = 80, sides: int = 8, sheen: float = .85) -> void:
	var profile := []
	for i in sides:profile.append(Vector2(radius,z)+Vector2.from_angle(PI-i*TAU/sides)*thick)
	ring(profile,c,sheen,n,0,0,transform)

func lens(radius: float, n: int = 96, rows: int = 7) -> void:
	# 略带弧度的玻璃面。正交视角下，UV 与手指半径完全线性对应。
	var top := point(Vector3(0,0,5),Vector3.BACK,Color.WHITE,.8,1,Vector2(.5,.5))
	for row in range(1,rows+1):
		var t := float(row)/rows
		var start := pts.size()
		for i in n:
			var radial := Vector2.from_angle(TAU*i/n)*t
			var pt := Vector3(radial.x*radius,radial.y*radius,5.0-6*t*t)
			var normal := Vector3(radial.x*12/radius,radial.y*12/radius,1)
			point(pt,normal,Color.WHITE,.78,1,Vector2(.5,.5)+radial*Vector2(.5,-.5))
		if row>1:_stitch(start-n,start,n)
		else:
			for i in n:face(top,start+i,start+(i+1)%n)

func cameo(form, center: Vector3, scale_: float, row: Color) -> void:
	# 多层浮雕保留每片图形真实的厚度和侧壁，斜看时小图案仍牢牢镶在铜托上。
	for j in form.pieces.size():
		var part: Array=form.pieces[j]
		var tint: Color=form.tint(part[0],row)
		var poly: PackedVector2Array=part[1]
		var corners := Geometry2D.triangulate_polygon(poly)
		var first := pts.size()
		var depth: float=2.0+.30*j
		var ring_pts := PackedVector3Array()
		for p in poly:
			var v := center+Vector3(p.x*scale_,-p.y*scale_,depth)
			ring_pts.append(v)
			var normal := Vector3(p.x,-p.y,88)
			point(v,normal,tint,.56,1)
		for i in range(0,corners.size(),3):
			face(first+corners[i],first+corners[i+1],first+corners[i+2])
		var sign_ := 1.0 if Geometry2D.is_polygon_clockwise(poly) else -1.0
		for i in ring_pts.size():
			var a := ring_pts[i]
			var b := ring_pts[(i+1)%ring_pts.size()]
			var outer := (b-a).cross(Vector3.BACK)*sign_
			var base := pts.size()
			point(a,outer,tint,.4,.85)
			point(b,outer,tint,.4,.85)
			point(a-Vector3.BACK*(depth+.6),outer,tint,.35,.64)
			point(b-Vector3.BACK*(depth+.6),outer,tint,.35,.64)
			face(base,base+1,base+2)
			face(base+1,base+2,base+3)
