extends "res://math/voyage/scenery.gd"
## 路面、绿地和地标在换街区时一次成形。活动中只转动桥板、风车和小船。
const Lane=preload("res://math/voyage/roadway.gd")
const Atlas:=[
	Vector2(157,245),Vector2(463,221),Vector2(772,245),
	Vector2(767,459),Vector2(463,447),Vector2(162,459)
]
const MARGIN:=57.0
var lens
var map:Dictionary
var occupied:=[]
var stations:={}
var places:=[]
var terrain:=0

func build(optics) -> void:
	lens=optics
	map=lens.road
	clear_town(map.world)
	terrain=TURF[map.world]
	occupied=[]
	stations={}
	places=[]
	_soil()
	_network()
	_shelters()
	_gardens()

func _soil() -> void:
	var w:float=lens.half.x
	var d:float=lens.half.y
	var edge:int=TRIM[world_id]
	shade(Vector3(0,-38,7),w*1.24,d*1.33,.32)
	box(Vector3(0,-25,0),w,8.26,d,edge)
	box(Vector3(0,-17.1,0),w+1.3,6.12,d+1.3,CREAM)
	box(Vector3(0,-11.0,0),w,6.74,d,terrain)
	# 角上的小圆地补齐弧形底盘削去的部分，不能让边角车站悬空。
	for sx in [-1,1]:
		for sz in [-1,1]:
			var corner:=Vector3(sx*(w-61),0,sz*(d-61))
			disk(corner-Vector3.UP*20,61,11.5,61,edge)
			disk(corner-Vector3.UP*11.6,61.7,7.48,61.7,terrain)
	if world_id==2:
		for i in 6:
			var z:float=(i-2.5)*d*.30
			box(Vector3(0,-4.53,z),w*.91,.51,d*.11,0xedcd67 if i%2==0 else 0xdbab4a)
	if world_id==5:
		for i in 47:
			var x:float=(fposmod(i*.618,1)-.5)*1.81*w
			var z:float=(fposmod(i*.277,1)-.5)*1.77*d
			bead(Vector3(x,-3.8,z),1.5,LEMON,.96)

func _strip(a:Vector2,b:Vector2,garage:bool=false) -> void:
	var v:=b-a
	var width:=v.length()*.5+.4
	begin(Lane.world((a+b)*.5),yaw(-v.angle()))
	box(Vector3(0,-3.15,0),width,2.14,Lane.SHOULDER,mix_color(PEACH,TURF[world_id],.32))
	box(Vector3(0,-1.74,0),width,1.77,Lane.WIDTH,ROAD[world_id])
	if garage:
		for j in [-1,1]:
			box(Vector3(-width+9,.28,j*20),1.82,.38,16,MILK)
	else:
		for j in 4:
			var x:=width*(j-1.5)*.35
			box(Vector3(x,.24,0),7.58,.27,1.31,CREAM)
		for j in [-1,1]:
			box(Vector3(0,.13,j*42.53),width*.59,.24,1.12,mix_color(CREAM,ROAD[world_id],.52))
			if world_id==5:
				for n in [-1,1]:
					bead(Vector3(n*width*.59,.3,j*49),2.58,LEMON,.97)
	end()

func _network() -> void:
	var paved:int=ROAD[world_id]
	for e in map.edges:
		var a:Vector2=lens.pos(e[0])
		var b:Vector2=lens.pos(e[1])
		if e[0] in map.bridge and e[1] in map.bridge:_drawbridge(a,b)
		else:_strip(a,b)
	var start:Vector2=lens.pos(map.start)
	if map.links[map.start][(map.facing+2)%4]<0:
		_strip(start-Lane.AXIS[map.facing]*87,start,true)
	for id in map.points:
		var p:Vector3=Lane.world(lens.pos(id))
		disk(p-Vector3.UP*3.06,Lane.SHOULDER,2.2,Lane.SHOULDER,CREAM)
		disk(p-Vector3.UP*1.46,Lane.WIDTH,1.73,Lane.WIDTH,paved)
		# 中央路钉与相机投影共用一个路口中心。
		disk(p+Vector3.UP*.42,15.54,.23,15.54,mix_color(paved,MILK,.36))
		disk(p+Vector3.UP*.66,12.53,.23,12.53,paved)
		if id==map.start:
			for j in [-1,1]:
				disk(p+Vector3(j*30,.78,0),2.65,.67,2.65,GOLD)

func _drawbridge(a:Vector2,b:Vector2) -> void:
	var v:=b-a
	var h:=v.normalized()
	var reach:=(v.length()-115.0)*.5
	_strip(a,a+h*58)
	_strip(b,b-h*58)
	begin(Lane.world((a+b)*.5),yaw(-h.angle()))
	box(Vector3(0,-4.37,0),reach+3,1.24,83,0x34b7e0)
	for side in [-1,1]:
		box(Vector3(0,-3,side*70),11,.48,1.63,SKY)
		box(Vector3(8,-3,side*64),10,.48,1.27,MILK)
		var hinge:=Vector3(side*reach,0,0)
		moving(Motion.TOY,hinge)
		gear.append({"id":motion,"axis":pose.basis.z.normalized(),"angle":-side*1.04})
		var mid:float=side*reach*.5
		box(Vector3(mid,-1.48,0),reach*.5,1.73,55.5,TOAST)
		for j in 3:
			box(Vector3(side*reach*(j+.5)/3,.22,0),reach*.15,.46,52,PEACH if j%2==0 else 0xeab769)
		for j in [-1,1]:
			box(Vector3(mid,1.04,j*50.53),reach*.5,1.36,2.24,CORAL)
			bead(Vector3(side*reach,1.6,j*50.53),3.38,GOLD)
		fixed()
	end()

func _shelters() -> void:
	for id in map.waits:
		var group:Dictionary=map.groups[map.waits[id]]
		for k in group.size:
			var p:Vector2=lens.waiting(id,k)
			occupied.append([p,9.1])
			disk(Lane.world(p,-2.92),10.2,2.12,10.2,CREAM)
			disk(Lane.world(p,-.97),8.36,.38,8.36,KEY[world_id])
	for id in [map.goal,map.home,map.bell]:
		if id<0:continue
		# 先选朝远景的对角小地块，避开路面和前排正在等待的小伙伴。
		var p:Vector2=lens.pos(id)+Vector2(72,-73)
		for offset in [Vector2(72,-73),Vector2(-72,-73),Vector2(72,73),Vector2(-72,73)]:
			var option:Vector2=lens.pos(id)+offset
			if not _clear(option,15):continue
			p=option
			break
		stations[id]=p
		occupied.append([p,15.2])
		var foot:=Lane.world(p,-1.8)
		shade(foot-Vector3.UP*1.02,21.5,20,.36)
		disk(foot-Vector3.UP,15.64,2,15.64,CREAM)
		if id==map.home:cottage(foot,.58,JAM)
		elif id==map.bell:bell(foot,.84)
		else:emblem(world_id,foot,.48)

func _clear(p:Vector2,radius:float) -> bool:
	if absf(p.x)+radius>lens.half.x-1.0 or absf(p.y)+radius>lens.half.y-1.0:return false
	for site in occupied:
		if p.distance_to(site[0])<radius+site[1]+1.4:return false
	var garage:Vector2=lens.pos(map.start)
	var extension:Vector2=garage-Lane.AXIS[map.facing]*87
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p,garage,extension))<MARGIN+radius:return false
	for edge in map.edges:
		var a:Vector2=lens.pos(edge[0])
		var b:Vector2=lens.pos(edge[1])
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<MARGIN+radius:return false
	return true

func _gardens() -> void:
	var plots:=[]
	for i in range(-1,5):
		for j in range(-1,3):
			var center:Vector2=(Vector2(i+.5,j+.5)-lens.origin)*Lane.GRID
			plots.append(center)
	var count:=0
	# 小地块长矮花草，大地块才盖房子。所有硬物都在硬路肩和上下客通道之外。
	for size in [29.0,19.0]:
		for p in plots:
			if count>=9 or not _clear(p,size):continue
			var height:float=(lens.project(p).y-109.0)/(cos(Lane.PITCH)*lens.unit)
			if height<37:continue
			var item:=0 if count==0 else posmod(count+map.id,5)
			var scale:float=minf(size/29.0,height/81.0)
			_block(p,item,scale)
			occupied.append([p,size])
			places.append([p,size])
			count+=1
	# 边角几株花、果苗和夜灯补足空的小块，按路线编号固定，重进不会换位置。
	var sprigs:=0
	for n in 65:
		if sprigs>=15:break
		var p:=Vector2(fposmod((n+map.id)*.618034,1)-.5,fposmod((n+1)*.3814+n*n*.02,1)-.5)
		p*=lens.half*1.89
		if not _clear(p,8.5):continue
		_sprig(p,n)
		occupied.append([p,8.5])
		places.append([p,8.5])
		sprigs+=1

func _block(point:Vector2,item:int,k:float) -> void:
	var p:=Lane.world(point,-2.25)
	var ground:=mix_color(terrain,CREAM,.41)
	if world_id==1 and item in [0,2]:ground=PEACH
	if world_id==3:ground=CHALK
	if world_id==5:ground=NIGHT
	disk(p-Vector3.UP*1.41,30*k,3.15,30*k,ground)
	shade(p+Vector3.UP*2,32*k,28*k,.28)
	if item==0:
		emblem(world_id,p,k)
		return
	if item==1:
		cottage(p,k,KEY[world_id],world_id==3)
		return
	match world_id:
		0:
			if item==2:small_pine(p,k,false)
			else:emblem(0,p,k*.8)
		1:boat(p,k*1.29)
		2:
			begin(p,Basis.IDENTITY,k)
			for x in [-1,1]:
				disk(Vector3(x*11,9,0),9.96,10.82,9.96,GOLD,tilt(PI*.5))
				disk(Vector3(x*11,9,10.42),7.0,.7,7.0,PEACH,tilt(PI*.5))
				disk(Vector3(x*11,9,11.04),3.2,.72,3.2,HONEY,tilt(PI*.5))
			disk(Vector3(0,26,0),10.5,10.8,10.5,LEMON,tilt(PI*.5))
			end()
		3:small_pine(p,k*1.28,true)
		4:
			begin(p,Basis.IDENTITY,k)
			rod(Vector3.ZERO,Vector3(0,29,0),2.2,MILK)
			disk(Vector3(0,34,0),17,4.1,17,MILK,tilt(PI*.5))
			for i in 8:
				begin(Vector3(0,34,4),roll(i*TAU/8))
				egg(Vector3(0,9,0),3.22,6.8,1.3,PINK if i%2==0 else JAM,roll(.21))
				end()
			bead(Vector3(0,34,4.24),3,GOLD)
			end()
		5:
			begin(p,Basis.IDENTITY,k)
			rod(Vector3.ZERO,Vector3(0,25,0),1.8,GOLD)
			_sway(Vector3(0,34,0),Vector3.BACK,1.46,3.1)
			bead(Vector3(0,35,0),13.2,LILAC)
			hoop(Vector3(0,35,0),22.99,12,LEMON,FACE*roll(-.44))
			fixed()
			end()

func _sprig(point:Vector2,i:int) -> void:
	var p:=Lane.world(point,-2.19)
	if world_id==5:
		rod(p,p+Vector3.UP*12,1.37,GOLD)
		bead(p+Vector3.UP*14,4.2,LEMON,.95)
	elif world_id==1:
		egg(p,7.2,1.6,3.4,SKY)
		bead(p+Vector3(4,1,4),1.88,CHALK)
	elif world_id==3:egg(p,8.21,5.28,7.12,CHALK)
	else:
		for sign_x in [-1,1]:
			egg(p+Vector3(sign_x*2.3,3,0),2.45,6,3.2,PINE,roll(-.58*sign_x))
		bead(p+Vector3.UP*8,3.85,LEMON if i%2==0 else PINK)

static func atlas_point(screen_pt:Vector2) -> Vector3:
	return Vector3(screen_pt.x-Lane.PORT.get_center().x,0,(screen_pt.y-Lane.PORT.get_center().y)/.6)

func map_model() -> void:
	clear_town(0)
	for i in Atlas.size()-1:
		var a:=atlas_point(Atlas[i])
		var b:=atlas_point(Atlas[i+1])
		for k in range(1,15):
			var f:=k/15.0
			var p:=a.lerp(b,f)+Vector3(0,-7,-31*sin(f*PI))
			disk(p,9.1,3.81,9.1,CREAM if k%2==0 else GOLD)
	for i in Atlas.size():
		world_id=i
		var p:=atlas_point(Atlas[i])
		shade(p-Vector3.UP*22,150,110,.27)
		disk(p-Vector3.UP*16,126,11.7,81,TRIM[i])
		disk(p-Vector3.UP*8,127,8.15,82,CREAM)
		disk(p-Vector3.UP*3,123.62,7,79,TURF[i])
		shade(p+Vector3.UP*5,67,35,.26)
		emblem(i,p+Vector3.UP*4,1.57)
		if i==1:
			boat(p+Vector3(70,4,9),1.35)
			boat(p+Vector3(-67,4,1),1.65)
		else:
			cottage(p+Vector3(-70,4,2),1.21,KEY[i],i==3)
			small_pine(p+Vector3(65,4,-9),1.12,i==3)
		for x in [-1,1]:
			bead(p+Vector3(x*93,7,18),6.83,LEMON)
