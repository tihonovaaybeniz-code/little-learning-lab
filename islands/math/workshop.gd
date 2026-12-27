extends RefCounted
## 实物测量、裁布、拼被与搭建。每块布覆盖的格子数、每根柱子的层数都是题目状态，动画只读取状态。
const MILK:=Color("#fff6df")
const WHITE:=Color.WHITE
const BLUE:=Color("#358bcc")
const MINT:=Color("#1da887")
const RED:=Color("#e4615c")
const INK:=Color("#6e402e")

static func setup(b) -> void:
	if b.mode=="build":_towers(b)
	elif b.stage<=1:_measure(b)
	elif b.stage<=3:_cut(b)
	else:_quilt(b)

static func _measure(b) -> void:
	var d:Dictionary=b.data
	d.n=(3+b.round_no*2) if b.stage==0 else 4+b.round_no*2
	d.unit=116.0
	d.rows=b.stage+1
	d.got=[0,0]
	for row in d.rows:
		var step:int=row+1
		var y:float=295.0 if d.rows==1 else 215+row*167
		var n:=floori(d.n/float(step))
		for i in n:
			var pos:=Vector2(b._x(i,n,d.unit*step,625),y)
			var z:Dictionary=b.spot(pos,62,str(row),row)
			z.hit=Rect2(pos-Vector2(d.unit*step*.5,61),Vector2(d.unit*step,122))
		var x:float=640 if d.rows==1 else 473+334*row
		var p:Dictionary=b.piece("fabric",Vector2(x,582),112,"supply",row,row,str(row))
		p.hit=Rect2(p.at-Vector2(132,76),Vector2(264,152))
		p.dims=Vector2(d.unit*step-7,97)

static func _cut(b) -> void:
	var d:Dictionary=b.data
	d.origin=0 if b.stage==2 else 1+2*b.round_no
	d.length=(3 if b.round_no==0 else 5) if b.stage==2 else (4 if b.round_no==0 else 5)
	d.stop=int(d.origin)+int(d.length)
	d.last=-1
	d.step=112.0
	d.scissors=Vector2(136+d.origin*d.step,592)
	for i in range(d.origin+1,10):
		var x:float=136+i*d.step
		var p:Dictionary=b.piece("tailor",Vector2(x,474),100,"slice",i,0)
		p.flower=Vector2(x-d.step*.5,376)
		p.hit=Rect2(x-54,316,108,318)

static func grabs_scissors(b,at:Vector2) -> bool:
	# 剪过一次后，剪刀已经移到尺子的有效刻度上，交给原来按刻度起拖的逻辑。
	return b.mode=="stitch" and b.stage in [2,3] and b.data.last<0 and at.distance_to(b.data.scissors)<=54

static func _quilt(b) -> void:
	var d:Dictionary=b.data
	d.rows=2 if b.stage==4 else 3
	d.cols=4
	d.unit=115.0
	d.origin=Vector2(640-2*d.unit,303-d.rows*d.unit*.5)
	d.used=0
	var groups:=[[[[2,2],[2,1],[2,1]],[[2,1],[1,2],[2,1],[1,2]]],
		[[[2,2],[2,1],[2,1],[1,2],[1,2]],[[3,1],[1,2],[2,2],[1,2],[1,1]]]]
	var shapes:Array=b._shuffled(groups[b.stage-4][b.round_no])
	# 底格只用于画格线。触控和示范使用整块布片的中心，偶数边长时它可能恰在格线交点。
	d.cells=[]
	for j in d.rows:
		for i in d.cols:
			d.cells.append(d.origin+Vector2(i+.5,j+.5)*d.unit)
	var layouts:={}
	for i in shapes.size():
		var side:Array=shapes[i]
		var p:Dictionary=b.piece("patch",b._row(i,shapes.size(),596,199),115,"patch",i,(i+1)%5,"%dx%d"%side)
		p.dims=Vector2(side[0],side[1])
		p.hit=Rect2(p.at-Vector2(92,74),Vector2(184,148))
		if layouts.has(p.key):
			p.options=layouts[p.key]
			continue
		p.options=[]
		layouts[p.key]=p.options
		for y in range(d.rows-side[1]+1):
			for x in range(d.cols-side[0]+1):
				var mask:=0
				for u in side[0]:
					for v in side[1]:mask|=1<<((y+v)*d.cols+x+u)
				var rect:=Rect2(d.origin+Vector2(x,y)*d.unit,p.dims*d.unit)
				var place:Dictionary=b.spot(rect.get_center(),d.unit*.53,p.key)
				place.mask=mask
				place.hit=rect.grow(8)
				p.options.append(place)
	_refresh_quilt(b)

# 只把能铺完余下被面的放置方式作为下一步提示；孩子随时可以主动取下自己选中的布片。
static func _cover(pieces:Array,occupied:int,index:int,skip:int) -> bool:
	if index==pieces.size():return true
	if index==skip or pieces[index].used:return _cover(pieces,occupied,index+1,skip)
	for place in pieces[index].options:
		if (place.mask&occupied)==0 and _cover(pieces,occupied|place.mask,index+1,skip):return true
	return false

# 只在放下或拿回布片时判断余下空间能否铺完。同尺寸布片共享落点，不在手指移动时反复搜索。
static func _refresh_quilt(b) -> void:
	var seen:={}
	for p in b.pieces:
		if p.used or seen.has(p.key):continue
		seen[p.key]=true
		for place in p.options:
			place.available=(place.mask&b.data.used)==0 and _cover(b.pieces,b.data.used|place.mask,0,p.id)

# 点一格时，找到能盖住它的最近合法矩形。拖整块时，若明显对准的是重叠或无法铺完的位置，
# 留在原地让孩子调整。两种落法等距时，给可行的一侧留出十二个设计像素的容错。
static func patch_target(b,source:int,pos:Vector2,tapping:bool) -> int:
	if source<0 or source>=b.pieces.size() or b.pieces[source].action!="patch":return -1
	var best:=-1
	var blocked:=-1
	var distance:=INF
	var blocked_distance:=INF
	for place in b.pieces[source].options:
		if not place.hit.has_point(pos):continue
		var delta:float=place.at.distance_to(pos)
		if place.available and delta<distance:
			distance=delta
			best=place.id
		elif not place.available and delta<blocked_distance:
			blocked_distance=delta
			blocked=place.id
	if not tapping and blocked_distance+12<distance:return -1
	# 已选一块新布时，点到铺好的位置应当提示重叠，不能把原来的布片意外取下。
	return best if best>=0 else blocked

static func _towers(b) -> void:
	var d:Dictionary=b.data
	d.palette=[1,0,3,4]
	d.goal=[]
	d.level=[]
	d.base=[]
	d.balancing=b.stage in [3,4]
	if d.balancing:
		d.goal=[[3,3],[4,4],[3,3,3],[4,4,4]][(b.stage-3)*2+b.round_no]
		d.level=b._shuffled([[4,2],[6,2],[5,3,1],[2,5,5]][(b.stage-3)*2+b.round_no])
		for i in d.goal.size():
			var origin:=Vector2(b._x(i,d.goal.size(),330),563)
			d.base.append(origin)
			var hit:=Rect2(origin.x-130,138,260,448)
			var p:Dictionary=b.piece("move_cube",origin,115,"move_cube",i,d.palette[i])
			p.hit=hit
			b.spot(origin,136,"",i,"",i,20).hit=hit
		_set_cubes(b)
		return
	if b.stage==5:d.goal=b._shuffled([1,2,3,2] if b.round_no==0 else [2,3,1,4])
	else:d.goal=[[[2],[4]],[[2,3],[4,2]],[[3,2],[4,5]]][b.stage][b.round_no]
	d.level.resize(d.goal.size())
	d.level.fill(0)
	for i in d.goal.size():
		var point:Vector2
		var buttons:Vector2
		if b.stage==5:
			var row:=floori(i/2.0)
			point=Vector2(684+(i%2)*289+row*144,423+row*128)
			buttons=Vector2(198+(i%2)*226,333+row*239)
		else:
			point=Vector2(b._x(i,d.goal.size(),280,792),479)
			buttons=Vector2(point.x,601)
		d.base.append(point)
		b.piece("lower",buttons-Vector2(50,0),84,"lower",i,d.palette[i])
		b.piece("raise",buttons+Vector2(50,0),84,"raise",i,d.palette[i])
		var obj:Dictionary=b.piece("pillar",point-Vector2(0,38),102,"raise",i,d.palette[i])
		obj.hit=Rect2(point.x-67,point.y-310 if b.stage!=5 else point.y-244,134,335 if b.stage!=5 else 288)
	b._check(Vector2(1161,611) if b.stage!=5 else Vector2(896,630))

static func _set_cubes(b) -> void:
	for p in b.pieces:
		var n:int=b.data.level[p.value]
		p.at=b.data.base[p.value]-Vector2(0,maxi(n-1,0)*59+37)
		p.active=n>0
		b.spots[p.value].at=b.data.base[p.value]-Vector2(0,mini(n,5)*59+37)

static func act(b,p:Dictionary,z:int,r:Dictionary) -> void:
	var d:Dictionary=b.data
	match p.action:
		"supply":
			if not b._valid(p.id,z):
				b.wrong(r)
				return
			d.got[p.value]+=1
			b._drop(p,b.spots[z],r)
			r.voice=[b.number(d.got[p.value])]
			if r.done and b.stage==1:r.voice=[b.tip_line("long_unit")]
		"slice":
			d.last=p.value
			if p.value!=d.stop:
				b.wrong(r,"shorter" if p.value<d.stop else "longer")
				return
			r.voice=[b.number(d.length)]
			b._finish(r)
		"patch":
			if not b._valid(p.id,z) or not b.spots[z].available:
				b.wrong(r)
				return
			var place:Dictionary=b.spots[z]
			p.mask=place.mask
			d.used|=p.mask
			p.at=place.at
			p.used=true
			p.action="unpatch"
			p.hit=Rect2(p.at-p.dims*d.unit*.5,p.dims*d.unit)
			r.at=p.at
			r.fly=true
			if d.used==(1<<(d.cols*d.rows))-1:b._finish(r)
			else:_refresh_quilt(b)
		"unpatch":
			d.used^=int(p.mask)
			p.at=p.home
			p.used=false
			p.action="patch"
			p.hit=Rect2(p.at-Vector2(92,74),Vector2(184,148))
			_refresh_quilt(b)
			r.fly=true
			r.at=p.home
		"move_cube":
			if z<0 or z>=d.level.size() or z==p.value or d.level[z]>=6:
				b.wrong(r)
				return
			d.level[p.value]-=1
			d.level[z]+=1
			r.at=b.spots[z].at
			r.fly=true
			_set_cubes(b)
			if d.level==d.goal:
				r.voice=[b.tip_line("same_height")]
				b._finish(r)
		"raise","lower":
			var v:int=d.level[p.value]+(1 if p.action=="raise" else -1)
			if v<0 or v>(4 if b.stage==5 else 5):
				b.wrong(r,"too_low" if v<0 else "too_tall")
				return
			d.level[p.value]=v
			r.voice=[b.number(v)]
			r.at=d.base[p.value]-Vector2(0,v*(49 if b.stage==5 else 62))
		"check":
			for i in d.goal.size():
				if d.level[i]!=d.goal[i]:
					b.wrong(r,"too_low" if d.level[i]<d.goal[i] else "too_tall")
					return
			b._finish(r)

static func hint(b,selected:int) -> Array:
	var d:Dictionary=b.data
	if b.mode=="build":
		if d.balancing:
			var hi:int=d.level.find(d.level.max())
			var lo:int=d.level.find(d.level.min())
			return [hi,lo]
		for i in d.level.size():
			if d.level[i]<d.goal[i]:return [i*3+1,-1]
			if d.level[i]>d.goal[i]:return [i*3,-1]
		return [b._by("check"),-1]
	if b.stage<2:
		if selected>=0:
			for t in b.spots:
				if b._valid(selected,t.id):return [selected,t.id]
		return b._target_hint()
	if b.stage<4:
		for p in b.pieces:
			if p.value==d.stop:return [p.id,-1]
	else:
		var sources:Array=b.pieces.duplicate()
		if selected>=0:sources.push_front(b.pieces[selected])
		for p in sources:
			if p.used:continue
			for place in p.options:
				if place.available:return [p.id,place.id]
	return []

static func draw(v) -> void:
	match v.b.mode:
		"build":_draw_towers(v)
		"stitch":
			if v.b.stage<=1:_draw_rulers(v)
			elif v.b.stage<=3:_draw_cut(v)
			else:_draw_quilt(v)

static func _cloth(v,p:Vector2,size:Vector2,c:Color) -> void:
	var rim:=minf(15,minf(size.x,size.y)*.21)
	v._box(p,size.x,size.y,c,rim,5,c.lightened(.44),3)
	var offset:=size*.5-Vector2.ONE*8
	for side in [-1,1]:
		for along in 2:
			var w:float=offset.x if along==0 else offset.y
			var h:float=offset.y if along==0 else offset.x
			var dx:=Vector2.RIGHT if along==0 else Vector2.DOWN
			var dy:=Vector2.DOWN if along==0 else Vector2.RIGHT
			var n:=maxi(1,floori(w/7.5))
			for k in n:
				var x:=lerpf(-w,w,(k+.5)/n)
				v.a.line(p+dx*(x-3)+dy*h*side,p+dx*(x+3)+dy*h*side,Color(1,1,1,.76),2.1)
	var d:=minf(size.x,size.y)*.45
	v.a.sprite("flower",p,d,2)

static func _draw_rulers(v) -> void:
	var d:Dictionary=v.b.data
	for row in d.rows:
		var y:float=295.0 if d.rows==1 else 215+row*167
		var width:float=d.n*d.unit
		var c:Color=v.a.color(row)
		v._box(Vector2(625,y),width+20,122,c.lightened(.7),20,7,MILK,4)
		for side in [-1,1]:
			for k in 6:
				var p:=Vector2(625+(width*.5+9)*side,y-43+k*17)
				v.a.line(p,p+Vector2(35*side,sin(v.t*2+k)*5),c,8.0)
				v.a.bead(p+Vector2(8*side,1),6.5,c,false)
		v._ticks(Vector2(1115,y),d.got[row],c)
	for z in v.b.spots:
		var width:float=(z.value+1)*d.unit
		v._box(z.at,width-7,97,Color("#ffefd1"),8,0,v.a.color(z.value).lightened(.55),3)
		if not z.items.is_empty() and not (v.g.is_flying(z.items[0]) and v.g.flight.at==z.at):
			_cloth(v,z.at,Vector2(width-7,97),v.a.color(z.value))
	v._tray(Vector2(640,582),701 if d.rows==2 else 306,165)

static func _scissors(v,p:Vector2,angle:float) -> void:
	v.a.begin(p,92,angle)
	for side in [-1,1]:
		v.a.line(Vector2(side*13,-38),Vector2(-side*9,11),Color("#658199"),12)
		v.a.line(Vector2(side*13,-38),Vector2(-side*9,11),Color("#d9edf3"),7)
		v.a.circle(Vector2(-side*14,20),15,RED)
		v.a.circle(Vector2(-side*14,20),7,MILK)
	v.a.bead(Vector2.ZERO,6,Color("#e69938"))
	v.a.end()

static func _draw_cut(v) -> void:
	var d:Dictionary=v.b.data
	var x0:float=d.scissors.x
	var width:float=d.length*d.step
	v._tray(Vector2(640,392),1175,515,Color("#fff2d5"))
	v._box(Vector2(136+width*.5,231),width,80,Color("#49b795"),16,6)
	for i in d.length:
		var p:=Vector2(136+d.step*(i+.5),231)
		if i>0:v.a.line(p-Vector2(d.step*.5,33),p-Vector2(d.step*.5,-33),MILK,2.4)
		v.a.sprite("flower",p,54,2)
	var end:float=136+9*d.step
	var proposed:int=d.last
	if v.g.pressing and (v.g.source_press>=0 or grabs_scissors(v.b,v.g.drag_from)):
		var focus:int=v.b.hit_piece(v.g.pointer)
		if focus>=0:proposed=v.b.pieces[focus].value
	var cut:float=136+proposed*d.step
	v._box(Vector2((x0+end)*.5,376),end-x0,77,Color("#f7808b"),13,7)
	if proposed>d.origin:
		v._box(Vector2((x0+cut)*.5,376),cut-x0,77,Color("#49b795") if proposed==d.stop else Color("#eb9869"),13,6)
	for tick in v.b.pieces:
		var p:Vector2=tick.flower
		v.a.sprite("flower",p,54,2)
		if tick.value>d.origin+1:v.a.line(p-Vector2(d.step*.5,32),p-Vector2(d.step*.5,-32),MILK,2.5)
	v._box(Vector2(640,496),1080,120,Color("#ffd684"),15,6,Color("#efaf58"),4)
	for i in 10:
		var x:float=136+i*d.step
		v.a.line(Vector2(x,438),Vector2(x,477),INK,4)
		if i<9:v.a.line(Vector2(x+d.step*.5,438),Vector2(x+d.step*.5,454),INK,3)
		v.canvas.label(str(i),Vector2(x,513),38,INK)
	v.a.line(Vector2(x0,315),Vector2(x0,477),BLUE,8)
	v.a.bead(Vector2(x0,316),13,BLUE)
	if proposed>d.origin:
		for i in 9:v.a.line(Vector2(cut,319+i*15),Vector2(cut,325+i*15),WHITE,4)
		_scissors(v,Vector2(cut,573),0)
	else:_scissors(v,d.scissors,.11)

static func _draw_quilt(v) -> void:
	var d:Dictionary=v.b.data
	var w:float=d.unit*d.cols
	var h:float=d.unit*d.rows
	v._box(Vector2(640,303),w+30,h+29,Color("#e6b86b"),24,9,MILK,4)
	for pos in d.cells:
		v._box(pos,d.unit-4,d.unit-4,Color("#ffefd7"),11,0,Color("#f0c687"),2)
	for side in [-1,1]:
		for k in d.rows:
			var p:=Vector2(640+side*(w*.5+24),d.origin.y+(k+.5)*d.unit)
			for j in [-1,0,1]:
				v.a.line(p,p+Vector2(32*side,15*j),Color("#f9ad67"),9)
			v.a.bead(p,13,Color("#ef8c6e"))
	v._tray(Vector2(640,596),v.b.pieces.size()*193+73,160)

# 在同一斜投影下画三个面，最上面的积木保持顶面可见，避免把一层误看作两层。
static func _cube(v,p:Vector2,w:float,h:float,c:Color) -> void:
	var u:=w*.5
	var d:=w*.165
	var top:=p+Vector2(0,-h*.5)
	var down:=Vector2(0,h)
	var left:=top-Vector2(u,0)
	var right:=top+Vector2(u,0)
	var front:=top+Vector2(0,d)
	var back:=top-Vector2(0,d)
	v.a.poly([left,front,front+down,left+down],c,4,c.darkened(.18))
	v.a.poly([front,right,right+down,front+down],c.darkened(.17),4,c.darkened(.26))
	v.a.poly([left,back,right,front],c.lightened(.36),4,c.lightened(.14))
	v.a.line(left+Vector2(7,7),front+Vector2(-7,7),c.lightened(.26),3)
	v.a.oval(top,w*.151,d*.48,c.lightened(.58))
	v.canvas.star(left+Vector2(u*.51,h*.56),h*.22,Color(1,1,1,.75))

static func _draw_towers(v) -> void:
	var b=v.b
	var d:Dictionary=b.data
	if b.stage<3:
		v._box(Vector2(269,383),383,453,Color("#fff3d7"),49,8)
		v.canvas.label("照着搭" if b.stage!=2 else "再高一层",Vector2(269,201),36,INK,306)
		for i in d.goal.size():
			var n:int=d.goal[i]-(1 if b.stage==2 else 0)
			var x:float=b._x(i,d.goal.size(),143,269)
			for j in n:
				_cube(v,Vector2(x,461-j*53),108,50,v.a.color(d.palette[i]))
			v._ticks(Vector2(x,549),n,v.a.color(d.palette[i]))
	elif b.stage==5:
		v._box(Vector2(310,394),494,522,Color("#fff4d8"),38,9)
		for i in 4:
			var p:Vector2=b.pieces[3*i].at+Vector2(50,-89)
			var c:Color=v.a.color(d.palette[i])
			v._box(p,210,216,c.lightened(.74),31,3,c,4)
			v._ticks(p-Vector2(0,40),d.goal[i],c)
	for i in d.level.size():
		var p:Vector2=d.base[i]
		var c:Color=v.a.color(d.palette[i])
		var height:=49.0 if b.stage==5 else (59.0 if d.balancing else 62.0)
		var width:=116.0 if b.stage==5 else 153.0
		_base(v,p,width,c)
		var n:int=d.level[i]
		var hidden:bool=d.balancing and (v.g.is_flying(i) or (v.g.dragging and v.g.selected==i))
		var receiving:bool=d.balancing and not v.g.flight.is_empty() and is_equal_approx(v.g.flight.at.x,p.x)
		if receiving or (hidden and v.g.dragging):n-=1
		for k in maxi(n,0):
			_cube(v,p-Vector2(0,k*height+height*.5+17),width,height-4,c)
		v._ticks(p+Vector2(0,36),d.level[i],c)

static func _base(v,p:Vector2,w:float,c:Color) -> void:
	v.a.shadow(p+Vector2(0,20),w*1.46,23)
	v.a.oval(p+Vector2(0,6),w*.76,33,c.darkened(.21))
	v.a.oval(p,w*.76,31,c.lightened(.45))
	v.a.oval(p-Vector2(0,4),w*.69,24,MILK)

static func paint(v,p:Dictionary,pos:Vector2,scale:float,held:bool) -> void:
	var tint:Color=v.a.color(p.color)
	match p.icon:
		"fabric":_cloth(v,pos,p.dims*scale,tint)
		"patch":
			var factor:float=v.b.data.unit if p.used and not held else minf(65,151.0/maxf(p.dims.x,p.dims.y))
			var size:Vector2=p.dims*factor*scale-Vector2.ONE*6
			_cloth(v,pos,size,tint)
		"move_cube":
			if held:_cube(v,pos,128*scale,57,tint)
		"lower","raise":
			var c:=RED if p.icon=="lower" else MINT
			v.a.bead(pos,40*scale,c,false)
			v.a.line(pos-Vector2(15,0),pos+Vector2(15,0),WHITE,7.5)
			if p.icon=="raise":v.a.line(pos-Vector2(0,15),pos+Vector2(0,15),WHITE,7.5)
