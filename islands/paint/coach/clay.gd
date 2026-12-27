extends RefCounted
## 小玩具的木胎、釉面与黄铜零件。借用画室已有的网格写入器，以正交投影下的像素作单位。
## 对外用屏幕坐标，正深度靠近孩子。每件玩具合成一个网格，不给每个纽扣单独建节点。
const Forge = preload("res://paint/duet/forge.gd")
const Table = preload("res://paint/coach/table.gd")
const Milk := Color("#fff1cb")
const Snow := Color("#fffaf0")
const Sun := Color("#ffc156")
const Copper := Color("#bc6e39")
const Cocoa := Color("#613641")
const Cherry := Color("#ed5f69")
const Rose := Color("#f9a3a1")
const Peach := Color("#ffa15e")
const Blue := Color("#439bcb")
const Aqua := Color("#75d3d4")
const Mint := Color("#45b397")
const Leaf := Color("#8acb62")
const Iris := Color("#8474c2")
const Plum := Color("#764a84")
const Night := Color("#364062")
const Wood := Color("#b07350")
var f:=Forge.new()

static func _v(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,-y,z)

func bead(x: float,y: float,rx: float,ry: float,tone: Color,z: float = -39,
		tilt: float = 0,depth: float = -1,metal: float = .34) -> void:
	var span:=maxf(rx,ry)
	var height:=clampf(minf(rx,ry)*.81,1,31) if depth<0.0 else depth
	var slices:=clampi(roundi(span*.24),12,36)
	var rows:=clampi(roundi(span*.105),6,12)
	f.oval(_v(x,y,z),Vector3(rx,ry,height),tone,metal,Basis(Vector3.BACK,-tilt),slices,rows)

func cap(x: float,y: float,r: float,tone: Color,z: float = 6) -> void:
	bead(x,y,r,r,tone,z,0,r*.71,.55)

func bar(x0: float,y0: float,x1: float,y1: float,width: float,tone: Color,z: float = -30) -> void:
	var r:=width*.5
	f.pin(_v(x0,y0,z),_v(x1,y1,z),r,tone,.40,10)
	f.oval(_v(x0,y0,z),Vector3.ONE*r,tone,.36,Basis.IDENTITY,9,5)
	f.oval(_v(x1,y1,z),Vector3.ONE*r,tone,.36,Basis.IDENTITY,9,5)

func curl(points: Array,width: float,tone: Color,z: float = -24,steps: int = 9) -> void:
	var a:=Vector2(points[0],points[1])
	var b:=Vector2(points[2],points[3])
	var c:=Vector2(points[4],points[5])
	var prev:=a
	for i in steps:
		var t:=(i+1.0)/steps
		var p:=a.lerp(b,t).lerp(b.lerp(c,t),t)
		f.pin(_v(prev.x,prev.y,z),_v(p.x,p.y,z),width*.5,tone,.42,9)
		f.oval(_v(p.x,p.y,z),Vector3.ONE*width*.5,tone,.40,Basis.IDENTITY,8,4)
		prev=p
	cap(a.x,a.y,width*.5,tone,z)

func facet(xy: Array,tone: Color,z: float = -39,depth: float = 12) -> void:
	var outline:=PackedVector2Array()
	for i in range(0,xy.size(),2):outline.append(Vector2(xy[i],xy[i+1]))
	var middle:=Vector2.ZERO
	for q in outline:middle+=q/outline.size()
	var front:=f.pts.size()
	for q in outline:
		var v:=q-middle
		f.point(_v(q.x,q.y,z),_v(v.x,v.y,340),tone,.28,1)
	var indices:=Geometry2D.triangulate_polygon(outline)
	for i in range(0,indices.size(),3):f.face(front+indices[i],front+indices[i+1],front+indices[i+2])
	for i in outline.size():
		var a: Vector3=f.pts[front+i]
		var b: Vector3=f.pts[front+(i+1)%outline.size()]
		var n:=(b-a).cross(Vector3.BACK)
		if n.dot(a-_v(middle.x,middle.y,z))<0:n=-n
		var edge:=f.point(a,n,tone,.32,.86)
		f.point(b,n,tone,.32,.86)
		f.point(a-Vector3.BACK*depth,n,tone,.25,.65)
		f.point(b-Vector3.BACK*depth,n,tone,.25,.65)
		f.face(edge,edge+1,edge+2)
		f.face(edge+2,edge+1,edge+3)

func _join(a: int,b: int,n: int) -> void:
	for i in n:
		var j: int=(i+1)%n
		f.face(a+i,a+j,b+i)
		f.face(a+j,b+j,b+i)

# 超椭圆先环绕缓凸的瓷面，再翻过圆角到背面。倒角和面漆分开取光，中心留下整块可画的区域。
func glaze(toy: int,face: Color,rim: Color) -> void:
	var power: float=Table.POWERS[toy]
	var half:=Vector2(239,149)
	var n:=72
	var rays:=[]
	var sides:=[]
	for i in n:
		var dir:=Vector2.from_angle(TAU*i/n)
		var scale:=pow(pow(absf(dir.x),power)+pow(absf(dir.y),power),1.0/power)
		var q:=dir/scale
		rays.append(q*half)
		var g:=Vector2(signf(q.x)*pow(absf(q.x),power-1),signf(q.y)*pow(absf(q.y),power-1))
		sides.append((g/half).normalized())
	var center:=f.point(_v(0,0,22),Vector3.BACK,face,.17,1)
	var section:=[
		[.54,20,.05,.998,face,.16,1],
		[.89,15,.17,.98,face,.22,1],
		[.923,13,.34,.94,face,.28,.98],
		[.937,11,.44,.89,face.lerp(rim,.42),.44,.95],
		[.941,13,.04,.99,rim.lightened(.30),.53,1],
		[.965,12,.40,.91,rim,.37,1],
		[.988,6,.75,.66,rim,.35,.98],
		[1.0,-4,1,0,rim,.34,.96],
		[1.0,-25,1,0,rim,.33,.90],
		[.982,-36,.72,-.69,rim,.32,.82],
		[.932,-42,.12,-.99,rim,.24,.75]
	]
	for row in section:
		var start:=f.pts.size()
		for i in n:
			var v: Vector2=rays[i]*row[0]
			var side: Vector2=sides[i]*row[2]
			f.point(_v(v.x,v.y,row[1]),_v(side.x,side.y,row[3]),row[4],row[5],row[6])
		if start==center+1:
			for i in n:f.face(center,start+i,start+(i+1)%n)
		else:_join(start-n,start,n)

func eye(x: float,y: float,z: float = 18,size: float = 7.5) -> void:
	bead(x,y,size,size*1.23,Cocoa,z)
	cap(x-size*.24,y-size*.37,size*.30,Snow,z+size*.75)

func flower(x: float,y: float,r: float,tone: Color,z: float = 17) -> void:
	for i in 5:
		var theta:=TAU*i/5
		bead(x+cos(theta)*r*.61,y+sin(theta)*r*.61,r*.5,r*.36,tone,z,theta)
	cap(x,y,r*.34,Sun,z+6)
