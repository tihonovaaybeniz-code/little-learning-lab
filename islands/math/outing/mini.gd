extends RefCounted
## 纸面示例和展柜缩略图只需少量可见面。与主相机共用轴向，不额外开启实时视口。
const B=preload("res://math/outing/brick.gd")
const Lens=preload("res://math/outing/lens.gd")
const ORDINARY:=0
const PLAN:=1
const EXHIBIT:=2
const DIRECTIONS:=[Vector3i.UP,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.BACK,Vector3i.FORWARD]
const PAPER:=Color("#ffe2ad")
const BLUE:=Color("#63b5ca")
const HONEY:=Color("#fcb44e")
var cache:={}

static func _face(basis:Basis,output:Array,n:Vector3,vertices:Array,c:Color) -> void:
	if n.dot(basis.z)<.0001:return
	var light:=maxf(0.0,n.dot(Vector3(-.38,.87,.31).normalized()))
	var shade:=c.darkened(.22*(1-light)).lightened(.19*light)
	var depth:=0.0
	var points:=PackedVector2Array()
	for p in vertices:
		depth+=basis.z.dot(p)
		points.append(Vector2(basis.x.dot(p),-basis.y.dot(p)))
	output.append({"points":points,"depth":depth/vertices.size(),"tint":shade})

static func _box(basis:Basis,output:Array,pos:Vector3,normal:Vector3,c:Color,extent:=Vector3.ONE) -> void:
	var center:=pos+normal*(extent*.5-Vector3.ONE*.004)
	var half:=extent*.5-Vector3.ONE*.01
	var u:=Vector3.RIGHT*half.x if normal.x==0 else Vector3.BACK*half.z
	var v:=Vector3.UP*half.y if normal.y==0 else Vector3.BACK*half.z
	_face(basis,output,normal,[center-u-v,center+u-v,center+u+v,center-u+v],c)

static func _stud(basis:Basis,output:Array,pos:Vector3,c:Color) -> void:
	var ring:=[]
	for i in 10:
		var d:=Vector2.from_angle(i*TAU/10)
		ring.append(pos+Vector3(d.x*.21,.514,d.y*.21))
	_face(basis,output,Vector3.UP,ring,c.lightened(.2))

static func _roof(basis:Basis,output:Array,pos:Vector3,turn:int,c:Color) -> void:
	var axis:=Vector3.RIGHT if turn==0 else Vector3.BACK
	var end:=Vector3.BACK if turn==0 else Vector3.RIGHT
	var base:=pos-Vector3.UP*.31
	for side in [-1,1]:
		var side_center:Vector3=base+end*.49*side
		var rim:Vector3=axis*side*.49
		var peak:=base+Vector3.UP*.71
		_face(basis,output,end*side,[side_center+axis*.48,side_center-axis*.48,side_center+Vector3.UP*.65],PAPER)
		_face(basis,output,(axis*side*.71+Vector3.UP*.49).normalized(),[base+rim+end*.49,base+rim-end*.49,peak-end*.49,peak+end*.49],c)
	for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var u:=Vector3.BACK*.48 if d.x!=0 else Vector3.RIGHT*.48
		var center:Vector3=base+d*.49
		_face(basis,output,d,[center+u,center-u,center-u-Vector3.UP*.18,center+u-Vector3.UP*.18],PAPER)

static func _dome(basis:Basis,output:Array,pos:Vector3,c:Color) -> void:
	var plate:=pos-Vector3.UP*.45
	for i in 6:
		var v:=Vector3(cos(TAU*i/6),0,sin(TAU*i/6))
		var next:=Vector3(cos(TAU*(i+1)/6),0,sin(TAU*(i+1)/6))
		var mid:=(v+next).normalized()
		var a:=plate+v*.47
		var b:=plate+next*.47
		var up:=Vector3.UP*.59
		_face(basis,output,mid,[a,b,b+up,a+up],c)
		_face(basis,output,(mid*.27+Vector3.UP*.407).normalized(),[a+up,b+up,plate+Vector3.UP*.86],c.lightened(.12))

static func calculate(stack:Array,size:Vector3i,basis:Basis,style:int) -> Dictionary:
	var faces:=[]
	var grid:=B.occupied(stack)
	if style==PLAN:
		for z in size.z:
			for x in size.x:_box(basis,faces,Vector3(x+.5,-.52,z+.5),Vector3.UP,Color("#ead19e"))
	for p in stack:
		var c:=B.tint(p[5]) if style!=PLAN else HONEY if p[0] in [B.ELBOW,B.BEAM] else BLUE
		# 工具盘上横梁与立柱是整块零件，顶部接点才用来数一共有几格长。
		var merged:bool=style==ORDINARY and p[0] in [B.PAIR,B.BEAM,B.POST]
		if merged:
			var extent:=Vector3(B.size_of(p[0],p[4]))
			var middle:=Vector3(B.origin(p))+extent*.5
			for d in DIRECTIONS:_box(basis,faces,middle,Vector3(d),c,extent)
		for cell in B.cells(p):
			var center:=Vector3(cell)+Vector3.ONE*.5
			if p[0]==B.ROOF:
				_roof(basis,faces,center,p[4],c)
				continue
			if p[0]==B.DOME:
				_dome(basis,faces,center,c)
				continue
			if style==ORDINARY and B.index_at(grid,cell.x,cell.y+1,cell.z)<0:_stud(basis,faces,center,c)
			if merged:continue
			for d in DIRECTIONS:
				var next:Vector3i=cell+d
				if B.inside(next,size) and grid[B.index(next)]>=0:continue
				_box(basis,faces,center,Vector3(d),c)
	faces.sort_custom(func(a,b):return a.depth<b.depth)
	var min_point:=Vector2(INF,INF)
	var max_point:=Vector2(-INF,-INF)
	for face in faces:
		for point in face.points:
			min_point=min_point.min(point)
			max_point=max_point.max(point)
	return {"faces":faces,"center":(min_point+max_point)*.5,"size":max_point-min_point}

func draw(g,key:String,stack:Array,size:Vector3i,rect:Rect2,style:int=ORDINARY,side:int=0) -> void:
	if stack.is_empty() and style!=PLAN:return
	if not cache.has(key) or cache[key].stack!=stack or cache[key].size!=size or cache[key].side!=side or cache[key].style!=style:
		var shape:=calculate(stack,size,Lens.axes(Lens.ORBIT+side*PI*.5,Lens.LIFT),style)
		cache[key]={"shape":shape,"stack":stack.duplicate(),"size":size,"side":side,"style":style}
	var item:Dictionary=cache[key].shape
	if item.faces.is_empty():return
	var factor:=minf(rect.size.x/maxf(.01,item.size.x),rect.size.y/maxf(.01,item.size.y))
	var at:Vector2=rect.get_center()-item.center*factor
	g.draw_set_transform(at,0,Vector2.ONE*factor)
	for face in item.faces:
		g.draw_colored_polygon(face.points,face.tint)
		var edge:=PackedVector2Array(face.points)
		edge.append(edge[0])
		g.draw_polyline(edge,Color("#fff3ddca"),minf(.064,1.65/factor),true)
	g.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func ghost(g,lens,part:Array,good:bool) -> void:
	# 正在拖动的投放预览只显示接触面，不向已完成的三维作品写入临时零件。
	var color:=Color("#29c19ac4") if good else Color("#fb7758be")
	for offset in B.offsets(part):
		if offset.y!=0:continue
		var base:=Vector3(B.origin(part)+offset)
		var points:=PackedVector2Array()
		for corner in [Vector3.ZERO,Vector3.RIGHT,Vector3.RIGHT+Vector3.BACK,Vector3.BACK]:
			points.append(lens.project(base+corner))
		g.draw_colored_polygon(points,color)
		points.append(points[0])
		g.draw_polyline(points,Color.WHITE,4,true)
