extends "res://islets/pottery.gd"
## 统一用 100 个世界单位表示一格。每件零件是带圆角和接合点的厚实体，整块旋转、移动、落座。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const GRID:=100.0
const NUT:=0xffdb77
const EDGES:=[0xfb5a64,0x3b9ee3,0x43b68d,0x9974d3]
var active_piece:=-1
var pivot:=Vector3.ZERO
var count:=0

func floor_plate(bounds:Vector3i,primary:int,secondary:int) -> void:
	reset()
	var p:=Vector3(50*bounds.x,0,50*bounds.z)
	var w:=p.x
	var d:=p.z
	# 独立的木托和奶油色包边。每块地砖有浅凹圈，着陆面始终恰好在 y=0。
	shade(p-Vector3.UP*39,w+28,d+29,.26)
	box(p-Vector3.UP*27,w+16,12,d+16,0xcf8556)
	box(p-Vector3.UP*20,w+18,10,d+18,secondary)
	box(p-Vector3.UP*13,w+15,9,d+15,0xffdea1)
	for z in bounds.z:
		for x in bounds.x:
			var q:=Vector3(50+100*x,-4,50+100*z)
			var color:=mix_color(primary,CREAM,.83 if (x+z)%2==0 else .91)
			box(q,48,4,48,color)
			disk(q+Vector3.UP*3.5,20,.75,20,mix_color(primary,TOAST,.19))
			disk(q+Vector3.UP*4,17,.75,17,color)
	# 四条边是固定地标。角度改变后，孩子能借红心边和蓝星边找回方向。
	for i in 4:
		begin(p,yaw(i*PI*.5))
		var span:=w if i%2==0 else d
		var edge:=d if i%2==0 else w
		box(Vector3(0,-18,edge+15),span*.72,8,4,EDGES[i])
		for sign_x in [-1,1]:
			bead(Vector3(sign_x*span*.61,-18,edge+19),3.6,MILK)
		end()

func _stud(at:Vector3,c:int,locked:bool) -> void:
	var tint:=mix_color(c,MILK,.33)
	disk(at+Vector3.UP*47.2,24,1.2,24,mix_color(c,BROWN,.12))
	disk(at+Vector3.UP*48.5,20,1.15,20,tint)
	if locked:
		disk(at+Vector3.UP*49.62,9,.28,9,CREAM)
		box(at+Vector3.UP*49.8,6,.16,1.9,BROWN,yaw(.42))

func _heart(where:Vector3,tint:int) -> void:
	begin(where)
	box(Vector3(0,-4,0),8,8,1.8,tint,roll(PI*.25))
	for j in [-1,1]:egg(Vector3(j*5.4,2,0),6.6,6.6,1.8,tint)
	end()

func _facade(center:Vector3,face:int,hue:int,x:int,z:int,y:int) -> void:
	begin(center,yaw(PI*.5*face))
	var accent:int=B.PAINT[hue]
	if y==0 and (x+z+face)%3==0:
		# 正门嵌在完整方块的正面，不改变用于投影的边界。
		box(Vector3(0,-14,46.9),23,32,1.45,CREAM)
		box(Vector3(0,-17,47.9),17,28,1.45,mix_color(accent,BROWN,.44))
		egg(Vector3(10,-20,49.4),3,3,1.8,NUT)
		_heart(Vector3(0,0,48.7),MILK)
	else:
		box(Vector3(0,3,46.9),26,26,1.6,CREAM)
		box(Vector3(0,3,47.9),21,21,1.5,mix_color(SKY,OCEAN,.39))
		box(Vector3(0,3,49.2),1.7,20,.7,MILK)
		box(Vector3(0,3,49.2),20,1.7,.7,MILK)
		box(Vector3(0,-24,48.8),28,3,1.1,NUT)
	end()

func _cap(center:Vector3,kind:int,turn:int,c:int) -> void:
	begin(center,yaw(turn*PI*.5))
	box(Vector3(0,-40,0),48,9,48,CREAM)
	if kind==B.DOME:
		disk(Vector3(0,-26,0),46,9,46,c)
		egg(Vector3(0,-2,0),44,36,44,c)
		bead(Vector3(0,39,0),8,GOLD)
		star(Vector3(0,-4,43),12,LEMON,Basis.IDENTITY)
	else:
		box(Vector3(0,-21,0),43,14,43,0xffd492)
		box(Vector3(0,-8,0),28,28,43,CREAM,roll(PI*.25))
		for s in [-1,1]:
			box(Vector3(s*22,10,0),28.8,8,48,c,roll(-s*PI*.25))
		rod(Vector3(0,32,-42),Vector3(0,32,42),8.6,mix_color(c,WHITE_CLAY,.18),true)
		_heart(Vector3(0,-8,44),c)
	end()

const WHITE_CLAY:=0xfff9e8

func _solid(p:Array,offset:Vector3,color:int,locked:bool,house:bool,special:bool,grid:Array) -> void:
	var kind:int=p[0]
	var size:=Vector3(B.size_of(kind,p[4]))
	var start:=Vector3(B.origin(p))*GRID+offset
	var mid:=start+size*50
	if kind==B.ROOF or kind==B.DOME:
		_cap(mid,kind,p[4],color)
		return
	if kind==B.ELBOW:
		# 一块折角由相交的两根圆边条塑成，两个顶面相差不足半个单位以免叠面闪烁。
		var shape:=B.offsets(p)
		for i in [1,2]:
			var arm:Vector3=Vector3(shape[i]-shape[0])
			var joint:=start+(Vector3(shape[0])+Vector3.ONE*.5+arm*.5)*GRID
			box(joint,47.4+absf(arm.x)*50,47.4-i*.18,47.4+absf(arm.z)*50,color)
	else:
		box(mid,size.x*50-2.4,size.y*50-2.6,size.z*50-2.4,color)
	for spot in B.cells(p):
		var tile:=Vector3(spot)*GRID+Vector3.ONE*50+offset
		if B.index_at(grid,spot.x,spot.y+1,spot.z)<0:_stud(tile,color,locked)
		if house:
			for face in 4:
				var neighbour:Vector3i=spot+[Vector3i.BACK,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.LEFT][face]
				if B.index_at(grid,neighbour.x,neighbour.y,neighbour.z)<0:
					_facade(tile,face,p[5],spot.x,spot.z,spot.y)
		elif special:
			for face in 4:
				begin(tile,yaw(PI*.5*face))
				star(Vector3(0,0,47),22,LEMON,Basis.IDENTITY)
				end()
	if kind==B.POST:
		box(mid,48.2,3,48.2,mix_color(color,MILK,.46))

func assemble(c:Dictionary,stack:Array,layer:int,hot:int,show_house:bool=false) -> void:
	reset()
	active_piece=-1
	count=0
	var grid:=B.occupied(stack)
	var offset:=Vector3.DOWN*100*maxi(0,layer)
	for i in stack.size():
		var p:Array=stack[i]
		if layer>=0 and p[2]!=layer:continue
		var locked:bool=i<c.fixed and c.mode in [C.COPY,C.SHADOW]
		var color:int=B.PAINT[p[5]]
		if locked:color=mix_color(color,CREAM,.32)
		if c.mode==C.COUNT:color=B.PAINT[(c.world+p[2]*2)%6]
		var special:bool=c.world in [5,23] and p[0]==B.CUBE and p[2]==c.size.y-1
		if i==hot:
			moving(Motion.TOY)
			active_piece=motion
			pivot=B.floor_point(p)*GRID+offset
		_solid(p,offset,color,locked,c.mode==C.FREE or show_house,special,grid)
		if i==hot:fixed()
		count+=1

# 下落采用短距离自由落体，接触后低幅压缩、回弹。无动画模式直接跳到稳定变换。
static func landing(u:float,anchor:Vector3) -> Transform3D:
	if u>=1.0:return Transform3D.IDENTITY
	var dy:=0.0
	var squash:=0.0
	if u<.56:
		var t:=maxf(0,u/.56)
		dy=29.0*(1-t*t)
	else:
		var t:float=(u-.56)/.44
		dy=2.7*maxf(0,-sin(TAU*t))*(1.0-t)
		squash=.09*sin(TAU*t)*(1.0-t)
	var basis:=Basis.from_scale(Vector3(1.0+squash*.29,1.0-squash,1.0+squash*.29))
	return Transform3D(basis,anchor+Vector3.UP*dy-basis*anchor)

func seat(progress:float) -> void:
	if active_piece<0:return
	_set_motion(active_piece,landing(progress,pivot))
