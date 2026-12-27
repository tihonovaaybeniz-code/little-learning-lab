extends RefCounted
## 每道题在进入时确定所有可操作对象，显示、提示和触控读取同一份状态。
## 坐标均为设计坐标。这里不持有节点，方便在无渲染环境检查所有题目的可解性。
const Course = preload("res://math/content.gd")
const RoundKey = preload("res://math/round_key.gd")
const Boat = preload("res://math/boat.gd")
const Mosaic = preload("res://math/mosaic.gd")
const Workshop = preload("res://math/workshop.gd")
const Lab = preload("res://math/lab.gd")
const Party = preload("res://math/party.gd")
const Weather = preload("res://math/weather.gd")
const FIELDS = {"stitch":Workshop,"build":Workshop,"pour":Lab,"scale":Lab,"share":Party,"clock":Party,"chart":Weather}
# 营地任务串联已经玩过的生活技能，没有独立的第二套判定规则。
const TRIPS := [
	[["orchard",4],["picnic",4],["castle",0]],
	[["stitch",3],["dock",2],["sea",2]],
	[["market",4],["tree",2],["share",4]],
	[["clock",3],["chart",3],["stitch",2]],
	[["scale",5],["pour",5],["build",4],["mirror",4]],
	[["clock",5],["train",5],["sea",5],["build",5],["share",5]],
]
const ZERO := Vector2.ZERO
const COLORS := ["#f4656e","#439ee5","#ffba39","#59bc86","#bd88ef","#f68b43"]
const SHAPES := ["ball","square","triangle"]
const CARGO_WATER:=Rect2(67,199,1146,321)
const CARGO_TRAY:=Rect2(58.5,529.5,1011,145)

var rng := RandomNumberGenerator.new()
var lesson_seed:=0
var pieces:Array = []
var spots:Array = []
var data:Dictionary = {}
var completed := false
var mode := ""
var cue := ""
var stage := 0
var round_no := 0
var rounds := 1
var lesson:Dictionary
var past:Array = []
var plan:Array = []
var boat
var field
var trip:=false
var steps := 0
var misses := 0

# 每关先确定各轮的难度和数量，再按场景随机安排位置。
func start(item:Dictionary, fixed_seed:int=-1) -> void:
	lesson = item
	mode = item.mode
	stage = item.stage
	rounds = item.rounds
	round_no = 0
	past = []
	plan = []
	lesson_seed=fixed_seed
	if lesson_seed<0:
		rng.randomize()
		lesson_seed=rng.randi()&RoundKey.MAX_SEED
	rng.seed=lesson_seed
	trip=mode=="camp"
	if not trip:_plan()
	_prepare()

# 每轮的随机选择都在出题时发生。按原顺序重建题面，不执行作答、提示或奖励。
func enter(item:Dictionary) -> int:
	var mark:=RoundKey.unpack(item)
	if mark.is_empty():
		start(item)
		return 0
	start(item,mark.seed)
	for i in mark.at:
		if mode=="tree" and not trip:
			var left:int=data.goal if stage<4 else mark.past[i]
			if left>=data.total:
				start(item)
				return 0
			past.append(left)
		round_no+=1
		_prepare()
	return round_no

func next_key() -> String:
	if not completed or round_no+1>=rounds:return ""
	return RoundKey.pack(lesson,round_no+1,lesson_seed,past)

func _plan() -> void:
	plan=[]
	match mode:
		"orchard":plan = [[1,2],[3,3],[4,5],[2,1,3],[4,5],_shuffled([3,5,4])][stage]
		"pond":plan = [[rng.randi_range(1,3),rng.randi_range(4,5)],[0,rng.randi_range(1,3),0],[5,6],[7,8],[9,10],[rng.randi_range(2,6),0,rng.randi_range(7,10)]][stage]
		"tree":
			var n := rng.randi_range(7,8)
			plan = [[2,3],[4,4],[5,5],[6,6,6],[5,5,5],[n,n,n]][stage]
		"dock":
			plan = [[[3,[1,1,1]],[4,[1,1,1,1]]],
				[[4,[1,1,2]],[5,[1,2,2]]],
				[[5,[1,2,2,3]],[6,[1,1,2,2,3]],[7,[1,2,2,2,3]]],
				[[2,0],[4,0]],[[4,2],[6,3]],[[3,5],[7,4],[5,8]]][stage]
		"bake":
			plan = [[[1,1],[1,2]],[[2,1],[2,2]],[[1,4],[2,3]],
				[[3,3],[4,3],[rng.randi_range(4,5),5]],[[4,1],[5,3]],
				[[10,5],[10,rng.randi_range(6,9)],[10,rng.randi_range(1,4)]]][stage]
		"bay":
			plan = [[[2,1],[3,1]],[[3,2],[3,3]],[[4,2],[5,rng.randi_range(2,4)]],
				[[6,2],[8,5],[10,rng.randi_range(3,8)]],[[4,2],[5,3]],[[7,5],[9,3],[10,rng.randi_range(4,8)]]][stage]
		"market":
			plan = [[[2,[1,1,1]],[3,[1,1,1,1]]],[[2,[1,1,2]],[3,[1,2,1,1]]],
				[[4,[1,1,2,2]],[5,[1,2,2,1]]],[[5,[1,2,5,2]],[6,[1,2,5,1]]],
				[[5,[2,1,2,1]],[7,[5,2,1,1]],[8,[1,5,2,2]]],
				[[9,[5,2,2,1]],[8,[5,1,2,1,1]],[10,[1,5,2,1,2]]]][stage]

func advance() -> bool:
	if not completed or round_no+1 >= rounds:return false
	round_no += 1
	_prepare()
	return true

func _prepare() -> void:
	steps = 0
	misses = 0
	completed = false
	pieces = []
	spots = []
	data = {}
	boat=null
	cue = lesson.cue
	var journey_step:=round_no
	if trip:
		var part:Array=TRIPS[lesson.stage][journey_step]
		mode=part[0]
		stage=part[1]
		round_no=0
		past=[]
		for world in Course.WORLDS:
			if world[0]==mode:
				cue=world[3][stage][2]
				break
		_plan()
	field=FIELDS.get(mode)
	match mode:
		"orchard":_orchard()
		"picnic":_picnic()
		"sort":_sort_toys()
		"garden":_garden()
		"pond":_pond()
		"castle":_castle()
		"trail":_trail()
		"train":_train()
		"dock":_dock()
		"tree":_tree()
		"mirror":_mirror()
		"bake":_bake()
		"bay":_bay()
		"market":_market()
		"sea":
			boat=Boat.new()
			boat.setup(self)
		"post":_post()
		_:field.setup(self)
	round_no=journey_step

func _shuffled(list:Array) -> Array:
	var copy := list.duplicate()
	for i in range(copy.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var tmp = copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
	return copy

func _x(i:int,n:int,gap:float,center:float=640.0) -> float:
	return center+(i-(n-1)*0.5)*gap

func _row(i:int,n:int,y:float,gap:float=160.0) -> Vector2:
	return Vector2(_x(i,n,minf(gap,1080.0/maxi(n,1))),y)

func piece(icon:String,p:Vector2,size:float,action:String="drag",value:int=0,color:int=0,match_id:String="") -> Dictionary:
	var obj := {"id":pieces.size(),"icon":icon,"at":p,"home":p,"size":size,"action":action,"value":value,
		"color":color,"key":match_id,"active":true,"visible":true,"used":false,"placed":-1}
	pieces.append(obj)
	return obj

func spot(p:Vector2,r:float,key:String="",value:int=0,icon:String="",color:int=0,cap:int=1) -> Dictionary:
	var obj := {"id":spots.size(),"at":p,"r":r,"key":key,"value":value,"icon":icon,"color":color,
		"cap":cap,"items":[]}
	spots.append(obj)
	return obj

func _check(p:Vector2) -> void:
	piece("check",p,100.0,"check")

func _orchard() -> void:
	data.goal=plan[round_no]
	data.n=data.goal if stage<3 else [0,0,0,5,7,8][stage]
	data.got=0
	var bases := [Vector2(425,283),Vector2(274,258),Vector2(570,255),Vector2(168,365),
		Vector2(329,388),Vector2(493,397),Vector2(667,365),Vector2(420,170)]
	var pick:Array
	match int(data.n):
		1:pick=[0]
		2:pick=[1,2]
		3:pick=[1,2,4]
		4:pick=[1,2,4,5]
		5:pick=[1,2,3,5,6]
		_:pick=range(int(data.n))
	for k in pick:
		var p:Vector2=bases[k]+Vector2(rng.randf_range(-8,8),rng.randf_range(-6,6))
		piece("apple",p,114 if data.n<=5 else 100,"pick",1,rng.randi_range(0,1))
	spot(Vector2(965,423),225,"collect",0,"basket",0,10)
	if stage>=3:_check(Vector2(965,624))

func _picnic() -> void:
	var n:int=[2,3,4,4,4,5][stage]
	var extra:=1 if stage in [3,5] else 0
	var choices:=["carrot","apple","cookie"]
	var snacks:=[]
	var wants:=[]
	# 前四课的胡萝卜完全相同，单纯打乱顺序不会改变题目。次轮让兔子和餐点错开排列。
	var stagger:=stage<4 and round_no%2==1
	var offset:=rng.randi_range(0,1) if stagger else 0
	var seat_gap:float=[360,318,238,238][stage] if stagger else 263
	var snack_gap:float=[270,236,216,208][stage] if stagger else 191
	for i in n:wants.append(choices[i%[1,1,1,1,2,3][stage]])
	wants=_shuffled(wants)
	for i in n:
		var snack:String=wants[i]
		var seat:=_row(i,n,306,seat_gap)
		if stagger:seat.y+=16 if (i+offset)%2 else -6
		spots.append({"id":i,"at":seat,"r":130.0 if n<=4 else 108.0,"key":snack,
			"value":i,"icon":["rabbit","bear","cat"][choices.find(snack)],"color":i%6,
			"items":[],"cap":1})
		snacks.append(snack)
	if extra:snacks.append(choices[rng.randi_range(0,2)] if stage>3 else "carrot")
	snacks=_shuffled(snacks)
	for i in snacks.size():
		var pos:=_row(i,snacks.size(),568,snack_gap)
		if stagger:pos.y+=12 if (i+offset)%2==0 else -12
		piece(snacks[i],pos,126,"drag",1,0,snacks[i])

func _sort_toys() -> void:
	var kinds:int=[2,3,2,3,3,4][stage]
	var bins:=[]
	var all:=[]
	for i in kinds:
		var col:=i if stage<2 else (i%2 if stage>=4 else -1)
		var icon:String="paint" if stage<2 else SHAPES[(i>>1) if stage>=4 else i]
		bins.append([col,icon])
	bins=_shuffled(bins)
	for i in kinds:
		var at:=_row(i,kinds,302,342)
		var bin:Array=bins[i]
		spot(at,134.0,str(i),0,bin[1],bin[0],2)
		for k in 2:
			var color:int=bin[0] if stage<2 or stage>3 else (k+i+round_no)%4
			var icon:String=bin[1] if stage>1 else SHAPES[(i+k+round_no)%3]
			all.append([icon,color,str(i)])
	all=_shuffled(all)
	for i in all.size():
		var arr:Array=all[i]
		piece(arr[0],_row(i,all.size(),566,159),98,"drag",0,arr[1],arr[2])

func _garden() -> void:
	data.asc=stage%2==0
	data.order=[]
	var n:int=[3,4,3,4,3,4][stage]
	var options:Array=[1,2,3,4,5,6]
	if stage>=4:options=_shuffled(options).slice(0,n)
	else:options=range(1,n+1)
	options.sort()
	if not data.asc:options.reverse()
	data.order=options.duplicate()
	var shown:=_shuffled(options)
	if shown==options:
		var tail:=shown.size()-1
		var swap_val=shown[tail]
		shown[tail]=shown[tail-1]
		shown[tail-1]=swap_val
	for i in n:
		var x:=_x(i,n,256)
		var v:int=shown[i]
		var d:Dictionary
		if stage<2:
			var h:float=111.0+v*59.0
			# 手势指向花心，整根花茎仍然可以按。
			d=piece("stem",Vector2(x,489-h+38),119,"rank",v,(i+round_no)%5)
			d.height=h
			d.hit=Rect2(x-103,489-h-26,206,h+60)
		else:
			var w:float=69.0+v*37.0 if stage<4 else 206.0
			d=piece("mushroom" if stage<4 else "fruits",Vector2(x,492-w*.47),w,"rank",v,(i+round_no)%5)
			d.hit=Rect2(x-110,492-w,220,w+30)

func _pond() -> void:
	var n:int=plan[round_no]
	cue="empty" if n==0 else "glow"
	data.n=n
	data.got=0
	for i in n:
		var span:=mini(n,5) if i<5 else n-5
		var rowy:float=314 if n<=5 else (222 if i<5 else 392)
		var pos:=_row(i%5,span,rowy,184)+Vector2(rng.randf_range(-16,16),rng.randf_range(-22,22))
		piece("firefly",pos,124.0,"light",1,i%5)
	var choices:=[n, n-1 if n>0 else 2, n+1 if n<10 else n-2]
	if stage<2:choices.resize(2)
	choices=_shuffled(choices)
	for i in choices.size():
		var p:=piece("number",_row(i,choices.size(),594,235),130,"number",choices[i],i)
		p.active=(n==0)

func _castle() -> void:
	var shapes:Array=Mosaic.layouts(stage)
	var ids:=_shuffled(range(shapes.size()))
	for i in shapes.size():
		var d:Dictionary=shapes[i]
		var r:=clampf(minf(d.h*.5+24.0,d.pos.y-104.0),44.0,76.0)
		var z:=spot(d.pos,r,d.code,0,d.kind,d.hue)
		z.geometry=d
		var src:Dictionary=shapes[ids[i]]
		var p:=piece("block",_row(i,shapes.size(),601,160),103.0,"drag",0,src.hue,src.code)
		p.geometry=src

func _trail() -> void:
	var unit:Array=[[0,1],[0,1],[0,0,1],[0,1,2],[0,0,1,1],[0,1,0,2]][stage]
	var n:int=[7,8,9,9,10,10][stage]
	var missing:Array=[[5,6],[6,7],[6,7,8],[4,7],[5,8],[5,7,9]][stage]
	var types:int=unit.max()+1
	var cols:=_shuffled([0,1,2,4])
	var kinds:Array=["flower","wing","leaf"]
	if stage==0:kinds=["flower","flower"]
	if stage==1:
		cols=[2,2]
		if round_no%2:kinds=["wing","flower"]
	data.pattern=[]
	data.unit=unit.size()
	for i in n:
		var symbol:int=unit[i%unit.size()]
		var pos:=Vector2(_x(i,n,1090.0/(n-1)),289.0+sin(float(i)*.84+.5)*48.0)
		var hole:bool=i in missing
		data.pattern.append({"hole":hole,"at":pos,"icon":kinds[symbol],"color":cols[symbol]})
		if hole:spot(pos,65.0,str(symbol))
	var bag:=_shuffled(range(types))
	for i in types:
		var k:int=bag[i]
		piece(kinds[k],_row(i,types,570,222),116.0,"supply",0,cols[k],str(k))

func _train() -> void:
	var first:int=[1,6,10,10,15,2][stage]
	var jump:int=[1,1,-1,1,1,2][stage]
	var n:int=[5,5,6,6,6,5][stage]
	var gaps:Array=[[1,3],[2,4],[0,2,4],[1,2,4],[0,3,5],[2,4]][stage]
	if round_no%2:
		gaps=[[2,4],[0,3],[1,3,5],[0,2,5],[1,2,4],[1,3]][stage]
	if stage==5 and round_no==2:first=1
	data.wagons=[]
	var needs:=[]
	for i in n:
		var p:=Vector2(_x(i,n,minf(170,965.0/(n-1)),727),295)
		var value:int=first+i*jump
		data.wagons.append({"at":p,"empty":i in gaps,"value":value})
		if i in gaps:
			spot(p,91,str(value))
			needs.append(value)
	needs=_shuffled(needs)
	for i in needs.size():
		piece("gem",_row(i,needs.size(),568,222),129.0,"drag",needs[i],(i+round_no)%5,str(needs[i]))

func _dock() -> void:
	data.goal=plan[round_no][0]
	if stage<3:
		data.width=0
		data.unit=minf(121.0,804.0/float(data.goal))
		data.left=640.0-data.unit*data.goal/2.0
		var widths:Array=_shuffled(plan[round_no][1])
		for i in widths.size():
			var num:int=widths[i]
			var d:=piece("board",_row(i,widths.size(),574,254),85.0,"wood",num,i%4)
			var half_w:=minf(104.0,maxf(54.0,num*35.5+18.0))
			d.hit=Rect2(d.at-Vector2(half_w,65),Vector2(half_w*2.0,130))
		spot(Vector2(640,339),428,"bridge",0,"",0,6).hit=Rect2(124,191,1032,254)
	else:
		data.got=plan[round_no][1]
		# 船上最多八个箱子，卸下的货物仍然保留在码头货区。
		for i in 8:
			var obj:=piece("crate",_row(i,8,601,121)-Vector2(78,0),96,"cargo",1,5)
			obj.used=i<data.got
		_layout_cargo()
		_check(Vector2(1162,606))

func _tree() -> void:
	data.total=plan[round_no]
	data.goal=[[1,2],[1,2],[2,4],[3,1,4],[0,0,0],[0,0,0]][stage][round_no]
	for k in 2:
		spot(Vector2(283+714*k,341),204,str(k),0,"hut",k,8).hit=Rect2(71+714*k,135,424,383)
	for i in data.total:piece("acorn",_row(i,data.total,601,149),106,"divide",1,0)

# 镜面和信箱按整格接收。格角属于本格，不能因相邻格没有空位就把手指吸回本格。
func _cell_hit(center:Vector2,unit:float) -> Rect2:
	return Rect2(center-Vector2.ONE*unit*.5,Vector2.ONE*unit)

func _mirror() -> void:
	var horiz:=stage in [3,4] or (stage==5 and round_no==1)
	var rows:int=[2,3,3,3,4,4][stage]
	var cols:int=[2,2,3,2,2,3][stage]
	var count:int=[2,3,4,3,4,5][stage]
	data.horizontal=horiz
	data.grid=[]
	var unit:=minf(152.0,526.0/(cols*2.0 if horiz else rows))
	data.unit=unit
	var indices:=_shuffled(range(rows*cols)).slice(0,count)
	for i in rows:
		for j in cols:
			var key:=i*cols+j
			var shift_x:float=(j+.5)*unit
			var shift_y:float=(i-(rows-1)*.5)*unit
			var orig:=Vector2(640,399)+(Vector2(shift_y,-shift_x) if horiz else Vector2(-shift_x,shift_y))
			var dest:=Vector2(640,399)+(Vector2(shift_y,shift_x) if horiz else Vector2(shift_x,shift_y))
			data.grid.append([orig,dest])
			if key in indices:
				var col:int=indices.find(key)%COLORS.size()
				var p:=piece("flake",orig,unit*.73,"reflect",key,col,str(key))
				p.hit=_cell_hit(orig,unit)
				spot(dest,unit*.53,str(key)).hit=_cell_hit(dest,unit)

func _bake() -> void:
	data.a=plan[round_no][0]
	data.b=plan[round_no][1]
	data.goal=data.a+data.b if stage<4 else data.a-data.b
	data.got=0
	piece("mold",Vector2(246,538),170,"bake")
	for i in 10:
		var p:=piece("star_cookie",Vector2(495+(i%5)*103,481+(floori(i/5.0))*108),85,"undo",1)
		p.visible=false
		p.active=false
	_check(Vector2(1110,536))

func _bay() -> void:
	data.n=plan[round_no][0]
	data.want=plan[round_no][1]
	data.goal=data.want if stage<4 else data.n-data.want
	data.got=0
	var span:int=data.n if data.n<=5 else ceili(data.n*.5)
	for i in data.n:
		var members:int=span if i<span else data.n-span
		var cy:float=425 if data.n<=5 else (339 if i<span else 505)
		var at:=_row(i%span,members,cy,188)-Vector2(34,0)
		piece("bubble",at,146,"pop",1,i%5)
	_check(Vector2(1154,592))

func _market() -> void:
	data.goal=plan[round_no][0]
	data.got=0
	var coins:Array=_shuffled(plan[round_no][1])
	for i in coins.size():
		var pos:=_row(i,coins.size(),588,174)
		piece("coin",pos,106 if coins[i]==1 else (122 if coins[i]==2 else 135),"coin",coins[i])
	spot(Vector2(829,313),216,"pay",0,"",0,7).hit=Rect2(568,148,501,311)
	_check(Vector2(1158,344))

func _post() -> void:
	var n:int=[2,3,3,2,3,3][stage]
	var m:int=[2,2,3,2,3,3][stage]
	var colors:=_shuffled([0,1,2,3,4]).slice(0,n)
	var icons:=_shuffled(["ball","square","triangle"]).slice(0,m)
	var missing:Array
	if stage<=2:
		missing=_shuffled(range(n*m)).slice(0,[3,4,6][stage])
	else:
		# 留下的线索按行列逐次只有唯一选择。旋转行、列而不改变题目的唯一性。
		missing=[[0,1],[0,4,8],[0,1,3,5,7]][stage-3]
	var order_x:=_shuffled(range(n))
	var order_y:=_shuffled(range(m))
	var parcels:=[]
	data.grid=[]
	data.cols=n
	data.rows=m
	data.kinds=icons
	data.colors=colors
	data.step=143.0 if n==3 else 181.0
	var step:float=data.step
	var org:=Vector2(461.0,436.0) if stage<=2 else Vector2(410.0,401.0)
	for y in m:
		for x in n:
			var p:=org+Vector2(_x(x,n,step,0),_x(y,m,step,0))
			var yy:int=order_y[y]
			var xx:int=order_x[x]
			var symbol:int=(xx+yy)%n
			var mark:String=icons[y] if stage<3 else icons[symbol]
			var color:int=colors[x] if stage<3 else colors[symbol]
			var symbol_id:String=mark+str(color)
			var hole:bool=(yy*n+xx) in missing
			data.grid.append({"at":p,"icon":mark,"color":color,"hole":hole,"x":x,"y":y})
			if hole:
				spot(p,step*.5,symbol_id,0,mark,color).hit=_cell_hit(p,step)
				parcels.append([mark,color,symbol_id])
	parcels=_shuffled(parcels)
	for i in parcels.size():
		var row:int=floori(i*.5)
		var nr:int=ceili(parcels.size()*.5)
		var col:int=mini(2,parcels.size()-row*2)
		var pos:=Vector2(_x(i%2,col,166,996),_x(row,nr,161,401))
		var p:=piece("letter" if stage<3 else "stamp",pos,129,"drag",0,parcels[i][1],parcels[i][2])
		p.mark=parcels[i][0]

# 触摸判定取最近的实体。手指落在拼块边缘时，轻微偏差仍能吸附进相邻的正确轮廓。
func hit_piece(pos:Vector2) -> int:
	# 分走的扇区就是空盘，不能再按中心距离选中旁边那份。
	if mode=="share" and not data.cut:return Party.under(self,pos)
	if mode=="clock":
		var area:int=Party.under(self,pos)
		if area>=0:return area
	var best:=-1
	var distance:=INF
	for p in pieces:
		if not p.active or not p.visible:continue
		# 数到红布上的哪一朵花，就剪到这一格的右端。直接点尺子仍按原刻度判定。
		if p.action=="slice" and p.flower.distance_to(pos)<=27:return p.id
		var d:float=p.at.distance_to(pos)
		var hit:bool=p.hit.has_point(pos) if p.has("hit") else d<=maxf(46.0,p.size*.59)
		if hit and d<distance:
			best=p.id
			distance=d
	return best

func hit_spot(pos:Vector2,source:int=-1,tapping:bool=false) -> int:
	# 孩子会直接把点心放进愿望气泡，或把火车长条摆在轮廓两端，两种落法都符合任务。
	if mode=="picnic":
		for z in spots:
			if not z.items.is_empty():continue
			if pos.distance_to(z.at+Vector2(63,-141))<=54:return z.id
			# 五人野餐的座位更紧，单靠动物的圆形触区会漏掉椭圆盘子的两侧和下沿。
			var plate:Vector2=(pos-z.at-Vector2(0,84))/Vector2(102,60)
			if plate.length_squared()<=1.0:return z.id
	if mode=="castle" and source>=0 and source<pieces.size():
		for z in spots:
			if not z.items.is_empty() or pieces[source].key!=z.key:continue
			if Mosaic.inside(z.geometry,pos):return z.id
	if mode=="stitch" and stage>=4:return Workshop.patch_target(self,source,pos,tapping)
	var best:=-1
	var distance:=INF
	for z in spots:
		if z.items.size()>=z.cap:continue
		var d:float=z.at.distance_to(pos)
		var hit:bool=z.hit.has_point(pos) if z.has("hit") else d<=z.r+12
		if not hit:continue
		if mode=="castle" and source>=0 and pieces[source].key==z.key:d-=25.0
		if d<distance:
			best=z.id
			distance=d
	return best

# 示范、拖动提示和真正铺板共用同一个落点。长板放不下时只标出余下的缺口。
func target_point(i:int,z:int) -> Vector2:
	if mode=="dock" and stage<3:
		var span:=mini(pieces[i].value,data.goal-data.width)
		return Vector2(data.left+(data.width+span*.5)*data.unit,342)
	return spots[z].at

func needs_target(i:int) -> bool:
	return i>=0 and i<pieces.size() and pieces[i].action in ["drag","reflect","supply","divide","patch","move_cube","pour","serve","weather","knife"]

func accepts_drag(i:int) -> bool:
	return needs_target(i) or pieces[i].action in ["pick","wood","coin","cargo","weight","dial","slice"]

func _goal_cue() -> String:
	if mode=="pond" and data.got==data.n and data.n>0:return "counted"
	if mode=="garden" and steps>0 and not completed:return "next_"+cue
	return cue

func prompt_text() -> String:
	return Course.CUES[_goal_cue()][0]

func prompt_voice() -> String:
	return Course.CUES[_goal_cue()][1]

# 只在下一步偏离原始任务或已能确认时切换口播，常规步骤继续解释本轮题意。
func hint_cue(i:int) -> String:
	if i<0 or i>=pieces.size():return ""
	var p:Dictionary=pieces[i]
	match p.action:
		"check":return "tapcheck"
		"sail":return "hand_push"
		"undo","drain","less":return "excess"
		"lower":return "too_tall"
		"ladle":
			if data.goal[0]-data.amount[0]==1:return "scoop"
		"pop":
			if p.used:return "pop_back"
		"pick","cargo":
			if p.used:return "excess"
		"weight","coin":
			if p.used:
				if data.got<data.goal:return "exchange"
				return "heavier" if p.action=="weight" else "excess"
		"divide":
			if p.placed>=0:return "reverse"
	return ""

func tip_line(key:String) -> String:
	return Course.CUES[key][1]

func number(n:int) -> String:
	return Course.NUM[clampi(n,0,20)]

func feedback_for(key:String,next:int=-1) -> String:
	# 触及上限时，这次操作没有生效。按当前状态和示范决定加、减或确认。
	if key in ["missing","excess","too_tall","too_low"]:
		var correction:=hint_cue(next)
		if not correction.is_empty():return correction
		if next>=0 and next<pieces.size() and pieces[next].action=="raise":return "too_low"
	if key!="fix":return key
	match mode:
		"sort":return "two_matter" if stage>=4 else cue
		"garden":return _goal_cue()
		"castle":return "same_size"
		"mirror":return "distance"
		"dock":return "cargo_side" if stage>=3 else "bridge"
		"post":return "stamp_hint" if stage>=3 else "row_col"
		"sea":return "hand_push" if boat.program else key
		"stitch":return "cut_hint" if stage in [2,3] else cue
		"clock":return "clock_go"
		"tree":
			# 手里还没放下的松果落到空地，应提醒送进屋，只有已放错时才提示拿回。
			return "reverse" if next>=0 and next<pieces.size() and pieces[next].placed>=0 else cue
	return key

func _reply(i:int) -> Dictionary:
	var at:Vector2=pieces[i].at if i>=0 and i<pieces.size() else ZERO
	return {"ok":true,"id":i,"from":at,"at":at,"tip":"","voice":[],"done":false,"fx":"snap","fly":false}

func wrong(r:Dictionary,tip:String="fix") -> Dictionary:
	r.ok=false
	r.tip=tip
	r.fx="soft"
	misses+=1
	return r

func _finish(r:Dictionary) -> void:
	completed=true
	r.done=true

# 把刚才的操作说出来，让孩子在实物变化之后听到相同的数学关系。
func _conclusion(r:Dictionary) -> void:
	match mode:
		"orchard":data.summary="一共摘了 %d 个苹果"%data.got
		"picnic":
			data.summary="每人一份，还多一份" if pieces.size()>spots.size() else "正好每人一份"
			if round_no==rounds-1 or trip:r.voice=[tip_line("one_extra" if pieces.size()>spots.size() else "matched")]
		"pond":
			data.summary="一共 %d 只萤火虫"%data.n
			if data.n==0:r.voice=[tip_line("all_empty")]
			elif stage==0 and round_no==rounds-1:r.voice=[tip_line("loose")]
		"dock":
			if stage<3:
				data.summary="一共铺了 %d 格"%data.goal
				if round_no==rounds-1:r.voice=[tip_line("cross_bridge")]
			else:data.summary="%d = %d"%[data.goal,data.got]
		"castle":data.summary=lesson.name+"拼好啦" if not trip else "小屋拼好啦"
		"trail":
			if round_no==rounds-1:r.voice=[tip_line("repeat_group")]
		"tree":
			var left:int=spots[0].items.size()
			data.formula="%d + %d = %d" % [left,data.total-left,data.total]
			r.voice=[Course.equation(left,data.total-left,false)]
		"bake":
			var n:int=data.a if stage<4 else data.b
			var m:int=data.b if stage<4 else data.goal
			data.formula="%d + %d = %d" % [n,m,n+m]
			r.voice=[Course.equation(n,m,false)]
		"bay":
			var n:int=data.n
			data.formula="%d - %d = %d"%[n,data.got,n-data.got]
			r.voice=[Course.equation(n,data.got,true)]
		"mirror":
			if round_no==rounds-1:r.voice=[tip_line("mirror_pair")]
		"market":
			var values:=PackedStringArray()
			for p in pieces:
				if p.used:values.append(str(p.value))
			data.summary=" + ".join(values)+" = "+str(data.got) if values.size()>1 else "正好 %d 元"%data.got
			if round_no==rounds-1 or trip:r.voice=[tip_line("right_price")]
		"post":
			if stage>=3 and round_no==rounds-1:r.voice=[tip_line("finished_mail")]
		"clock":
			data.summary=Party.line(data.value)
			if stage==5 and round_no==rounds-1:r.voice=[tip_line("half_tick")]
		"stitch":
			if stage==1:data.summary="%d 块小布 = %d 块大布"%[data.got[0],data.got[1]]
			elif stage in [2,3]:data.summary="%d - %d = %d"%[data.stop,data.origin,data.length]
		"build":data.summary="屋顶一样高啦" if data.balancing else "积木塔搭好啦"
		"pour":
			if data.multi and data.amount[0]==data.amount[1]:data.summary="一样多！"
		"scale":data.summary="%d = %d"%[data.goal,data.got]
		"share":
			if not data.cut:data.summary="%d 块蛋糕，每人 %d 块"%[data.total,data.each]
		"chart":
			if stage>=4:data.summary="%d - %d = %d"%[data.counts[data.request[0]],data.counts[data.request[1]],data.goal]

func act(i:int,z:int=-1) -> Dictionary:
	var r:=_reply(i)
	if completed or i<0 or i>=pieces.size():
		r.ok=false
		return r
	var obj:Dictionary=pieces[i]
	if not obj.active or not obj.visible:
		r.ok=false
		return r
	if field!=null:
		field.act(self,obj,z,r)
		if r.ok:
			steps+=1
			misses=0
			if r.done:_conclusion(r)
		return r
	match obj.action:
		"drag","supply","reflect":
			if not _valid(i,z):return wrong(r)
			_drop(obj,spots[z],r)
		"pick","cargo","coin":
			if z>=0 and obj.used:return wrong(r)
			_toggle(obj,r)
		"rank":
			if obj.value!=data.order[steps]:return wrong(r)
			obj.active=false
			obj.used=true
			obj.rank=steps+1
			if stage>=4:r.voice=[number(obj.value)]
			if steps+1==pieces.size():_finish(r)
		"light":
			obj.active=false
			obj.used=true
			data.got+=1
			r.voice=[number(data.got)]
			r.fx="pop"
			if data.got==data.n:
				for p in pieces:
					if p.action=="number":p.active=true
				r.voice.append(tip_line("counted"))
		"number":
			if obj.value!=data.n:return wrong(r)
			obj.used=true
			r.voice=[number(data.n)]
			_finish(r)
		"wood":
			var x:int=data.width
			if x+obj.value>data.goal:return wrong(r,"fit_board")
			var remain:int=data.goal-x-obj.value
			if not can_sum("wood",remain,i):return wrong(r,"fit_board")
			obj.active=false
			obj.used=true
			obj.order=x
			obj.at=target_point(i,0)
			data.width+=obj.value
			r.at=obj.at
			r.fly=true
			r.voice=[number(data.width)]
			if data.width==data.goal:_finish(r)
		"divide":
			_split(obj,z,r)
		"bake":
			if data.got>=10:return wrong(r,"excess")
			data.got+=1
			var baked:Dictionary=pieces[data.got]
			baked.active=true
			baked.visible=true
			r.fx="pop"
			r.at=baked.at
			r.id=baked.id
			r.fly=true
			r.voice=[number(data.got)]
		"undo":
			var baked:Dictionary=pieces[data.got]
			baked.active=false
			baked.visible=false
			data.got-=1
			r.voice=[number(data.got)]
		"pop":
			obj.used=not obj.used
			data.got+=1 if obj.used else -1
			r.fx="pop" if obj.used else "snap"
			r.voice=[number(data.got) if stage<4 else number(data.n-data.got)]
		"check":
			var want:int=data.goal
			if want!=data.got:
				if mode=="market" and data.got<want and not can_sum("coin",want-data.got):return wrong(r,"exchange")
				if mode=="bay":return wrong(r,"pop_back" if data.got>want else "pop_more")
				return wrong(r,"excess" if data.got>want else "missing")
			if mode=="bake":r.voice=[tip_line("total"),number(data.got+(data.b if stage>=4 else 0))]
			elif mode=="bay":r.voice=[tip_line("left"),number(data.n-data.got)]
			elif mode=="dock":r.voice=[tip_line("equal")]
			else:r.voice=[number(data.got)]
			_finish(r)
		"move","arrow","undo_move","sail","reset_ship":
			boat.act(self,obj,r)
			if boat.finished:_finish(r)
	if r.ok:
		steps+=1
		misses=0
		if r.done:_conclusion(r)
	return r

func _valid(i:int,z:int) -> bool:
	if z<0 or z>=spots.size():return false
	var target:Dictionary=spots[z]
	return target.items.size()<target.cap and target.key==pieces[i].key

func _drop(p:Dictionary,target:Dictionary,r:Dictionary) -> void:
	p.placed=target.id
	target.items.append(p.id)
	var at:Vector2=target.at
	if mode=="picnic":at.y+=84
	elif mode=="sort":at+=Vector2(43 if target.items.size()>1 else -43,53)
	r.at=at
	r.fly=true
	if p.action!="supply":
		p.active=false
		p.used=true
		if p.action!="reflect":p.at=at
	if mode=="train":r.voice=[number(p.value)]
	var all:=true
	for place in spots:
		if place.items.size()<place.cap:all=false
	if all:_finish(r)

func _toggle(obj:Dictionary,r:Dictionary) -> void:
	obj.used=not obj.used
	data.got+=int(obj.value)*(1 if obj.used else -1)
	obj.at=obj.home
	if mode=="dock":_layout_cargo()
	else:
		var dock:Dictionary=spots[0]
		if obj.used:dock.items.append(obj.id)
		else:dock.items.erase(obj.id)
		for k in dock.items.size():
			var item:Dictionary=pieces[dock.items[k]]
			var span:int=mini(3,dock.items.size()-floori(k/3.0)*3)
			if mode=="market":item.at=Vector2(_x(k%3,span,112,815),267+floori(k/3.0)*103)
			else:
				span=mini(4,dock.items.size()-floori(k/4.0)*4)
				item.at=Vector2(_x(k%4,span,96,966),378+floori(k/4.0)*86)
	r.at=obj.at
	r.fly=true
	r.voice=[number(data.got)]
	if mode=="orchard" and stage<3 and data.goal==data.got:_finish(r)

# 右船与货盘各留一点边沿容错，排除中间的等号、上方操作栏和右下角的对勾。
func cargo_drop(loaded:bool,at:Vector2) -> bool:
	if loaded:return CARGO_TRAY.grow(28).has_point(at)
	return at.x>688 and at.y<500 and CARGO_WATER.grow(24).has_point(at)

func _layout_cargo() -> void:
	var slot:=0
	for p in pieces:
		if p.action!="cargo":continue
		p.at=p.home
		if p.used:
			p.at=Vector2(_x(slot%4,4,82,932),347.0-floori(slot/4.0)*78)
			slot+=1

func _split(p:Dictionary,z:int,r:Dictionary) -> void:
	if z==p.placed or (z<0 and p.placed<0) or z>=2:
		wrong(r)
		return
	if p.placed>=0:spots[p.placed].items.erase(p.id)
	if z>=0:spots[z].items.append(p.id)
	p.placed=z
	p.at=p.home
	var total:=0
	for t in spots:
		total+=t.items.size()
		for k in t.items.size():
			var a:Dictionary=pieces[t.items[k]]
			var length:int=mini(4,t.items.size()-floori(k/4.0)*4)
			a.at=t.at+Vector2(_x(k%4,length,83,0),26+floori(k/4.0)*75)
	r.at=p.at
	r.fly=true
	if z>=0:r.voice=[number(spots[z].items.size())]
	if total!=data.total:return
	var left:int=spots[0].items.size()
	if stage<=3:
		if data.goal!=left:
			r.tip="fix"
			return
	elif left==0 or left==data.total:
		r.tip="each"
		return
	elif left in past:
		r.tip="again"
		return
	past.append(left)
	r.voice=[number(left),number(data.total-left)]
	_finish(r)

# 对有限木板及零钱进行小规模子集和判断，避免误引导孩子走入没有剩余解的组合。
func can_sum(action:String,n:int,skip:int=-1) -> bool:
	if n<0:return false
	var sums:=1
	for obj in pieces:
		if obj.action==action and obj.id!=skip and not obj.used:
			sums=sums|(sums<<int(obj.value))
	return (sums & (1<<n))!=0

func _by(action:String,used:bool=false) -> int:
	for p in pieces:
		if p.action==action and p.active and p.used==used:return p.id
	return -1

func _target_hint() -> Array:
	for p in pieces:
		if not p.active or not p.visible:continue
		for t in spots:
			if _valid(p.id,t.id):return [p.id,t.id]
	return []

func _split_hint(selected:int=-1) -> Array:
	var left:int=spots[0].items.size()
	var right:int=spots[1].items.size()
	var goal:int=data.goal
	if stage>=4:
		var best:=1000
		for k in range(1,data.total):
			if k in past:continue
			var cost:int=maxi(0,left-k)+maxi(0,right-data.total+k)
			if cost<best:
				goal=k
				best=cost
	if selected>=0 and selected<pieces.size() and pieces[selected].placed<0:
		return [selected,0 if left<goal else 1]
	if left>goal:return [spots[0].items.back(),1]
	if right>data.total-goal:return [spots[1].items.back(),0]
	for p in pieces:
		if p.placed<0:return [p.id,0 if left<goal else 1]
	return []

# 一个提示只演示下一步，不替孩子完成题目。传入已选玩具时优先提示这个玩具的去处。
func hint(selected:int=-1) -> Array:
	if completed:return []
	if field!=null:return field.hint(self,selected)
	if selected>=0 and selected<pieces.size() and pieces[selected].active and mode!="tree":
		for z in spots:
			if _valid(selected,z.id):return [selected,z.id]
	match mode:
		"orchard":
			if data.got==data.goal:return [_by("check"),-1]
			return [_by("pick",data.got>data.goal),-1]
		"garden":
			for p in pieces:
				if p.active and p.value==data.order[steps]:return [p.id,-1]
		"pond":
			if data.got<data.n:return [_by("light"),-1]
			for p in pieces:
				if p.action=="number" and p.value==data.n:return [p.id,-1]
		"dock":
			if stage<3:
				for p in pieces:
					if p.active and can_sum("wood",data.goal-data.width-p.value,p.id):return [p.id,0]
			else:
				if data.got==data.goal:return [_by("check"),-1]
				return [_by("cargo",data.got>data.goal),-1]
		"tree":return _split_hint(selected)
		"trail","train":
			# 从左到右补序列，避免提示先跳到末尾，遮掉前一个要观察的规律。
			for z in spots:
				if not z.items.is_empty():continue
				for p in pieces:
					if p.active and p.key==z.key:return [p.id,z.id]
		"bake":
			if data.got==data.goal:return [_by("check"),-1]
			return [_by("bake") if data.got<data.goal else data.got,-1]
		"bay":
			if data.got==data.goal:return [_by("check"),-1]
			return [_by("pop",data.got>data.goal),-1]
		"market":
			if data.got==data.goal:return [_by("check"),-1]
			return exchange_hint("coin",data.goal)
		"sea":return boat.hint(self)
		"post":
			if stage>=3:
				for z in spots:
					if not z.items.is_empty():continue
					var rx:=0
					var ry:=0
					for other in spots:
						if not other.items.is_empty():continue
						if z.at.x==other.at.x:rx+=1
						if z.at.y==other.at.y:ry+=1
					if rx==1 or ry==1:
						for p in pieces:
							if p.active and p.key==z.key:return [p.id,z.id]
			return _target_hint()
		_:return _target_hint()
	return []

# 穷举篮里最多六件物体，选出离现状最近的可行组合。已经放好的尽量保留，
# 必须换币时先指向能撤回的那一枚，不让孩子在一次次加上与拿下之间打转。
func exchange_hint(action:String,goal:int) -> Array:
	var items:=[]
	for p in pieces:
		if p.action==action:items.append(p)
	var cost:=999
	var next:=-1
	for mask in range(1<<items.size()):
		var amount:=0
		var moves:=0
		var withdraw:=0
		var remove:=-1
		var add:=-1
		for j in items.size():
			var chosen:bool=(mask&(1<<j))!=0
			var p:Dictionary=items[j]
			if chosen:amount+=int(p.value)
			if chosen==p.used:continue
			moves+=1
			if chosen:add=p.id
			else:
				remove=p.id
				withdraw+=1
		if amount!=goal:continue
		var score:=withdraw*10+moves
		if score<cost:
			cost=score
			next=remove if remove>=0 else add
	return [next,-1]
