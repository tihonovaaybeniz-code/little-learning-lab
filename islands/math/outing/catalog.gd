extends RefCounted
## 每岛三处工地。图上的范例用于造题和提示，影子题按实际投影判定，拼板按占用空间判定。
const B=preload("res://math/outing/brick.gd")
const Lines=preload("res://math/outing/lines.gd")
const COPY:=0
const SHADOW:=1
const TURN:=2
const COUNT:=3
const FREE:=4
const FRONT:=B.FRONT
const RIGHT:=B.RIGHT
const TOP:=B.TOP
const SIDES:=[B.FRONT,B.RIGHT,B.BACK,B.LEFT]
const ISLANDS:=24
const TASKS:=3
const DRAFT:=3

static func _card(k:int,size:Vector3i,mode:int,seed:Array,target:Array) -> Dictionary:
	var world:=floori(k/3.0)
	var stage:=k%3
	var theme:Array=Lines.WORLDS[world]
	var id:String=theme[0]+"_"+str(stage)
	return {"world":world,"stage":stage,"id":id,"theme":theme[0],"title":theme[1],"label":Lines.task(world,stage),
		"mode":mode,"size":size,"seed":seed,"fixed":seed.size(),"target":target,"mask":B.map_mask(target),
		"inventory":{},"plans":[],"witness":[],"face":-1,"start_face":0,"request":B.mass(target),"split":false}

static func _extent(rows:Array,minimum:int=1) -> Vector3i:
	var h:=minimum
	for row in rows:
		for d in row:h=maxi(h,int(d))
	return Vector3i(rows[0].length(),h,rows.size())

static func _cube(k:int,goal:Array,base:Array=[],extra:Array=[]) -> Dictionary:
	var size:=_extent(goal)
	var target:=B.plain(goal)
	var fixed:=B.plain(base,3)
	var seed:=fixed.duplicate()
	for p in extra:
		seed.append(p)
		size.y=maxi(size.y,p[2]+1)
	var card:=_card(k,size,COPY,seed,target)
	card.fixed=fixed.size()
	card.inventory[B.CUBE]=maxi(target.size()-fixed.size(),extra.size())
	var occupied:=B.occupied(fixed)
	for p in target:
		if occupied[B.index(B.origin(p))]<0:card.witness.append(p)
	return card

static func _solid(k:int,size:Vector3i,base:Array,added:Array) -> Dictionary:
	var goal:=base+added
	var card:=_card(k,size,COPY,base,goal)
	card.split=true
	card.witness=added
	for p in added:card.inventory[p[0]]=1+card.inventory.get(p[0],0)
	return card

static func _plan(k:int,goal:Array,base:Array,faces:Array) -> Dictionary:
	var card:=_cube(k,goal,base)
	card.mode=SHADOW
	# 允许影子背后有额外的积木，也允许比范例用得少。判定只看要比较的那些方向。
	card.inventory[B.CUBE]=card.size.x*card.size.y*card.size.z-card.fixed
	for face in faces:
		card.plans.append({"face":face,"shadow":B.shadow(card.target,card.size,face),"span":B.silhouette_size(card.size,face)})
	return card

static func _turn(k:int,goal:Array,face:int,start:int) -> Dictionary:
	var house:=B.plain(goal)
	var size:=_extent(goal)
	var card:=_card(k,size,TURN,house,house)
	card.face=face
	card.start_face=start
	card.plans.append({"face":-1,"shadow":B.shadow(house,size,face),"span":B.silhouette_size(size,face)})
	return card

static func _count(k:int,goal:Array) -> Dictionary:
	var house:=B.plain(goal)
	return _card(k,_extent(goal),COUNT,house,house)

static func _p(kind:int,x:int,y:int,z:int,turn:int=0) -> Array:
	return B.make(kind,x,y,z,turn,kind+x+2*y+z)

static func _gate(k:int,h:int,top:bool=false) -> Dictionary:
	var pillars:=B.plain([str(h)+"0"+str(h)],3)
	var plan:=[_p(B.BEAM,0,h,0)]
	if top:plan.append(_p(B.CUBE,1,h+1,0))
	return _solid(k,Vector3i(3,h+plan.size(),1),pillars,plan)

static func _ring(k:int) -> Dictionary:
	var corners:=[]
	for n in 4:corners.append(_p(B.ELBOW,2 if n in [1,2] else 0,0,2 if n in [2,3] else 0,n))
	return _solid(k,Vector3i(4,1,4),[],corners)

static func draft(world:int) -> Dictionary:
	var card:=_card(world*3,Vector3i(4,4,4),FREE,[],[])
	card.id=card.theme+"_home"
	card.stage=DRAFT
	card.label=Lines.CUES.free
	card.title="自由建造"
	for kind in B.TOOLS.size():card.inventory[kind]=B.CELLS
	return card

static func make(world:int,stage:int) -> Dictionary:
	if stage==DRAFT:return draft(world)
	var k:=world*3+stage
	match k:
		# 苹果果园。一个落点起步，逐级提高，再把台阶延伸到前后两个方向。
		0:return _cube(k,["12"],["11"])
		1:return _cube(k,["123"],["111"])
		2:return _cube(k,["003","122"],["001","111"])
		# 野餐凳的凳面是真正的两格实体，竖直立柱则占同一个位置的两层。
		3:return _solid(k,Vector3i(2,2,1),B.plain(["11"]),[_p(B.PAIR,0,1,0)])
		4:return _solid(k,Vector3i(1,2,2),B.plain(["1","1"]),[_p(B.PAIR,0,1,0,1)])
		5:return _solid(k,Vector3i(2,2,2),B.plain(["11","11"]),[_p(B.PAIR,0,1,0),_p(B.PAIR,0,1,1)])
		6:return _solid(k,Vector3i(2,2,1),B.plain(["10"]),[_p(B.POST,1,0,0)])
		7:return _solid(k,Vector3i(3,2,1),B.plain(["200"]),[_p(B.POST,2,0,0)])
		8:return _solid(k,Vector3i(3,2,1),B.plain(["200"]),[_p(B.POST,2,0,0),_p(B.CUBE,1,0,0)])
		9:return _cube(k,["202"],["102"])
		10:return _cube(k,["131"],["111"])
		11:return _cube(k,["121"],["121"],[_p(B.CUBE,1,2,0)])
		12:return _plan(k,["111"],["101"],[TOP])
		13:return _plan(k,["100","111"],["100","001"],[TOP])
		14:return _plan(k,["111","101","111"],["100","101","001"],[TOP])
		# 城门跨一格。第二关只需补矮的一端，第三关再认识梁上的承重点。
		15:return _gate(k,1)
		16:return _solid(k,Vector3i(3,3,1),B.plain(["201"]),[_p(B.CUBE,2,1,0),_p(B.BEAM,0,2,0)])
		17:return _gate(k,2,true)
		18:return _cube(k,["111"],["110"])
		19:return _cube(k,["212"],["210"])
		20:return _cube(k,["101","222","101"],["100","220","100"])
		21:return _plan(k,["121"],["111"],[FRONT])
		22:return _plan(k,["213"],["111"],[FRONT])
		23:return _plan(k,["201","020"],["101","000"],[FRONT])
		# 河上桥梁纵向架设，第三座桥在梁上再放两格木板。
		24:return _solid(k,Vector3i(1,2,3),B.plain(["1","0","1"]),[_p(B.BEAM,0,1,0,1)])
		25:return _solid(k,Vector3i(2,2,3),B.plain(["11","00","11"]),[_p(B.BEAM,0,1,0,1),_p(B.BEAM,1,1,0,1)])
		26:return _solid(k,Vector3i(3,3,1),B.plain(["101"]),[_p(B.BEAM,0,1,0),_p(B.PAIR,1,2,0)])
		# 四个观察方向只比较影子，同一个影子可由不同方向看到。
		27:return _turn(k,["20","11"],B.RIGHT,B.FRONT)
		28:return _turn(k,["123","000","000"],B.BACK,B.FRONT)
		29:return _turn(k,["020","010","103"],B.LEFT,B.FRONT)
		30:return _plan(k,["010","111","010"],["010","110","010"],[TOP])
		31:return _plan(k,["101","121"],["100","120"],[TOP,FRONT])
		32:return _plan(k,["020","101","212"],["010","101","101"],[FRONT,RIGHT])
		33:return _solid(k,Vector3i(2,1,2),[],[_p(B.PAIR,0,0,0),_p(B.PAIR,0,0,1)])
		34:return _solid(k,Vector3i(3,1,2),[],[_p(B.PAIR,0,0,0,1),_p(B.PAIR,1,0,0,1),_p(B.PAIR,2,0,0,1)])
		35:return _solid(k,Vector3i(2,1,2),[],[_p(B.ELBOW,0,0,0,2)])
		36:return _turn(k,["010","220","103"],B.RIGHT,B.LEFT)
		37:return _count(k,["21","11"])
		38:return _count(k,["121","232"])
		39:return _count(k,["21","10"])
		40:return _count(k,["32","12"])
		41:return _count(k,["121","222","010"])
		42:return _plan(k,["131"],["111"],[FRONT])
		43:return _plan(k,["3","1","2"],["1","1","1"],[RIGHT])
		44:return _plan(k,["030","201","100"],["010","100","000"],[FRONT,RIGHT])
		45:return _solid(k,Vector3i(2,1,2),[],[_p(B.ELBOW,0,0,0,0)])
		46:return _solid(k,Vector3i(2,1,2),[],[_p(B.ELBOW,0,0,0,3)])
		47:return _solid(k,Vector3i(3,1,2),[],[_p(B.ELBOW,0,0,0),_p(B.ELBOW,1,0,0,2)])
		48:return _solid(k,Vector3i(3,1,2),[],[_p(B.BEAM,0,0,0),_p(B.BEAM,0,0,1)])
		49:return _solid(k,Vector3i(3,1,2),[],[_p(B.ELBOW,0,0,0),_p(B.PAIR,1,0,1)])
		50:return _ring(k)
		51:return _solid(k,Vector3i(3,2,1),B.plain(["200"]),[_p(B.POST,2,0,0)])
		52:return _solid(k,Vector3i(3,3,1),[],[_p(B.POST,0,0,0),_p(B.POST,2,0,0),_p(B.BEAM,0,2,0)])
		53:return _solid(k,Vector3i(3,3,2),B.plain(["101","101"]),[_p(B.CUBE,0,1,0),_p(B.CUBE,2,1,0),_p(B.BEAM,0,2,0),_p(B.BEAM,0,1,1)])
		54:return _plan(k,["101","101","101"],["101","000","100"],[TOP])
		55:return _plan(k,["111","001","101"],["101","000","100"],[TOP])
		56:return _plan(k,["202","101","101"],["101","100","101"],[TOP,RIGHT])
		57:return _plan(k,["202"],["101"],[FRONT])
		58:return _plan(k,["202","000"],["100","000"],[FRONT])
		59:return _plan(k,["101","202"],["001","101"],[FRONT,RIGHT])
		60:return _turn(k,["001","031","210"],B.BACK,B.FRONT)
		61:return _plan(k,["030","001","210"],["010","000","100"],[FRONT,RIGHT])
		62:return _plan(k,["030","021","201"],["010","010","100"],[TOP,FRONT,RIGHT])
		63:return _solid(k,Vector3i(2,2,2),B.plain(["11","11"]),[_p(B.PAIR,0,1,0,1),_p(B.PAIR,1,1,0,1)])
		64:return _solid(k,Vector3i(3,2,2),B.plain(["111","111"]),[_p(B.ELBOW,0,1,0,3),_p(B.ELBOW,1,1,0,1)])
		65:return _solid(k,Vector3i(3,3,2),[],[_p(B.POST,0,0,0),_p(B.POST,2,0,0),_p(B.POST,0,0,1),_p(B.POST,2,0,1),_p(B.BEAM,0,2,0),_p(B.BEAM,0,2,1)])
		66:return _plan(k,["101","030"],["100","010"],[FRONT])
		67:return _plan(k,["102","030","010"],["100","010","000"],[TOP,FRONT])
		68:return _plan(k,["210","031","101"],["110","010","001"],[TOP,FRONT,RIGHT])
		69:return _gate(k,2,true)
		70:return _turn(k,["210","013","110"],B.LEFT,B.FRONT)
		71:return _plan(k,["021","301","110"],["010","101","000"],[TOP,FRONT,RIGHT])
	return draft(world)

static func catalog() -> Array:
	var all:=[]
	for world in ISLANDS:
		for stage in 4:all.append(make(world,stage))
	return all
