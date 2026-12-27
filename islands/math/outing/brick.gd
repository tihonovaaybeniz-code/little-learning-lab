extends RefCounted
## 坐标按左到右、下到上、后到前排列。每块积木只保存 [种类,x,y,z,方向,颜色]。
## 正面是红心，右面是蓝星。实体、投影、触点、存档共用同一套坐标与占格规则。
const CUBE:=0
const PAIR:=1
const BEAM:=2
const ELBOW:=3
const POST:=4
const ROOF:=5
const DOME:=6
const FRONT:=0
const RIGHT:=1
const BACK:=2
const LEFT:=3
const TOP:=4
const MAX_SIDE:=4
const CELLS:=64
const TURNS:=[1,2,2,4,1,2,1]
const TOOLS:=["方块","短梁","大梁","弯角","立柱","屋顶","圆顶"]
const PAINT:=[0xf57165,0x389bc9,0xffbf49,0x27af92,0xb287de,0xf186ac]
const O:=Vector3i.ZERO
const X:=Vector3i.RIGHT
const Y:=Vector3i.UP
const Z:=Vector3i.BACK
const SHAPES:=[
	[[O]],
	[[O,X],[O,Z]],
	[[O,X,2*X],[O,Z,2*Z]],
	[[O,X,Z],[X,X+Z,O],[X+Z,Z,X],[Z,O,Z+X]],
	[[O,Y]],
	[[O],[O]],
	[[O]],
]

static func tint(id:int) -> Color:
	return Color.hex((PAINT[posmod(id,PAINT.size())]<<8)|255)

static func make(kind:int,x:int,y:int,z:int,turn:int=0,hue:int=0) -> Array:
	return [kind,x,y,z,posmod(turn,TURNS[kind]),posmod(hue,PAINT.size())]

static func size_of(kind:int,turn:int) -> Vector3i:
	var extent:=Vector3i.ONE
	for offset in SHAPES[kind][turn]:
		extent.x=maxi(extent.x,offset.x+1)
		extent.y=maxi(extent.y,offset.y+1)
		extent.z=maxi(extent.z,offset.z+1)
	return extent

static func origin(p:Array) -> Vector3i:return Vector3i(p[1],p[2],p[3])
static func offsets(p:Array) -> Array:return SHAPES[p[0]][p[4]]
static func inside(t:Vector3i,size:Vector3i) -> bool:
	return t.x>=0 and t.z>=0 and t.y>=0 and t.x<size.x and t.y<size.y and t.z<size.z

static func index(t:Vector3i) -> int:return t.x+4*t.z+16*t.y
static func point(i:int) -> Vector3i:return Vector3i(i&3,i>>4,(i>>2)&3)

static func cells(p:Array) -> Array:
	var data:=[]
	var base:=origin(p)
	for k in offsets(p):data.append(base+k)
	return data

static func occupied(pieces:Array) -> Array:
	var grid:=[]
	grid.resize(CELLS)
	grid.fill(-1)
	for i in pieces.size():
		var p:Array=pieces[i]
		var t:=origin(p)
		for k in offsets(p):grid[index(t+k)]=i
	return grid

static func mass(pieces:Array) -> int:
	var n:=0
	for p in pieces:n+=offsets(p).size()
	return n

static func map_mask(pieces:Array) -> int:
	var data:=0
	for p in pieces:
		var t:=origin(p)
		for k in offsets(p):data|=1<<index(t+k)
	return data

static func mask_of(p:Array) -> int:
	var data:=0
	var t:=origin(p)
	for k in offsets(p):data|=1<<index(t+k)
	return data

static func height_at(grid:Array,x:int,z:int) -> int:
	if x<0 or z<0 or x>=MAX_SIDE or z>=MAX_SIDE:return -1
	for n in range(3,-1,-1):
		if grid[x+4*z+n*16]>=0:return n+1
	return 0

static func heights(grid:Array) -> Array:
	var result:=[]
	for i in 16:result.append(height_at(grid,i%4,i>>2))
	return result

static func floor_point(p:Array) -> Vector3:
	var center:=Vector3.ZERO
	var n:=0
	for d in offsets(p):
		if d.y==0:
			center+=Vector3(d)
			n+=1
	return Vector3(origin(p))+center/n+Vector3(.5,0,.5)

# 一块连续的长梁可以跨空一格，但两端都必须有实物支撑。
# 已盖好屋顶的房子不承重，横梁也不能在屋顶的斜面上悬空。
static func conflict(p:Array,size:Vector3i,stack:Array,grid:Array) -> String:
	var t:=origin(p)
	var shape:=offsets(p)
	for j in shape.size():
		var v:Vector3i=t+shape[j]
		if v.x<0 or v.z<0 or v.x>=size.x or v.z>=size.z:return "edge"
		if v.y>=size.y or v.y<0:return "height"
		var k:=index(v)
		if grid[k]!=-1:return "space"
		if shape[j].y>0 or v.y==0:continue
		var below:int=grid[k-16]
		if below<0:
			if p[0]==BEAM and j==1:continue
			return "beam" if p[0]==BEAM else "support"
		if stack[below][0] in [ROOF,DOME]:return "cap"
	return ""

static func drop_piece(kind:int,x:int,z:int,turn:int,hue:int,grid:Array) -> Array:
	var y:=0
	for d in SHAPES[kind][turn]:
		if d.y>0:continue
		y=maxi(y,height_at(grid,x+d.x,z+d.z))
	return make(kind,x,y,z,turn,hue)

static func covered(i:int,stack:Array,grid:Array) -> bool:
	# 向上拿时，任一格上方仍有积木都要先腾出空间。保留大梁下可穿行的门洞。
	for t in cells(stack[i]):
		for h in range(t.y+1,MAX_SIDE):
			var k:int=grid[index(Vector3i(t.x,h,t.z))]
			if k!=-1 and k!=i:return true
	return false

static func silhouette_size(size:Vector3i,face:int) -> Vector2i:
	if face==TOP:return Vector2i(size.x,size.z)
	return Vector2i(size.x if face%2==0 else size.z,size.y)

static func picture(t:Vector3i,size:Vector3i,face:int) -> Vector2i:
	# 顶视图的上边是远方。面向侧面时屏幕左右也必须跟着观察者的朝向转动。
	var row:=size.y-1-t.y
	match face:
		FRONT:return Vector2i(t.x,row)
		RIGHT:return Vector2i(size.z-1-t.z,row)
		BACK:return Vector2i(size.x-1-t.x,row)
		LEFT:return Vector2i(t.z,row)
	return Vector2i(t.x,t.z)

static func shadow(stack:Array,size:Vector3i,face:int) -> int:
	var mask:=0
	for p in stack:
		var t:=origin(p)
		for k in offsets(p):
			var xy:=picture(t+k,size,face)
			mask|=1<<(xy.x+xy.y*4)
	return mask

static func plain(columns:Array,seed:int=0) -> Array:
	var pieces:=[]
	for h in MAX_SIDE:
		for z in columns.size():
			for x in columns[z].length():
				if int(columns[z][x])>h:pieces.append(make(CUBE,x,h,z,0,seed+h+x+z))
	return pieces

static func equals_shape(a:Array,b:Array) -> bool:
	return map_mask(a)==map_mask(b)

static func index_at(grid:Array,x:int,y:int,z:int) -> int:
	if x<0 or y<0 or z<0 or x>=MAX_SIDE or y>=MAX_SIDE or z>=MAX_SIDE:return -1
	return grid[x+4*z+16*y]
