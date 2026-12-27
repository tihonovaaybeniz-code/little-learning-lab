extends "res://math/tales/leaf.gd"
## 河马码头、松鼠树屋、雪花剧场和星星厨房。
const LOGS:=[Vector2(382,442),Vector2(875,442)]
const BOATS:=[Vector2(379,391),Vector2(887,391)]
const CABINS:=[Vector2(333,297),Vector2(930,297)]
const CAKES:=[Vector2(271,245),Vector2(499,245),Vector2(271,419),Vector2(499,419)]

func initial() -> Array:
	match w:
		8:return [] if q==0 else [4,0] if q==1 else [6,2]
		9:return [0,0,0]
		10:return [0,0,0,0,0,0,0,0] if q==0 else [0,0,0,0,0,0,0,0,0] if q==1 else [0,0,0,0,0,0]
	return [0,0] if q==0 else [5] if q==1 else [0,0,0,0]

func layout() -> void:
	match w:
		8:_dock()
		9:_tree()
		10:_mirror()
		11:_bake()

func _dock() -> void:
	if q==0:
		puddle(Vector2(632,347),897,43)
		for x in [343,992]:
			ground(Vector2(x,304),243)
			tile(Vector2(x,310),Vector2(209,53),WOOD,11,6,PALE,4)
		bridge(5,[1,2],Vector2(444,304),90,LOGS)
		friend("hippo",Vector2(965 if complete else 312,231),124,complete,"hippo")
		put("ship",Vector2(703,365),79)
		return
	complete=v[0]==v[1]
	if q==1:
		shelf(Vector2(368,267),372)
		friend("hippo",Vector2(976,231),117,complete)
	else:
		friend("hippo",Vector2(566,232),108,complete)
		beam(Vector2(566,285),134)
	puddle(Vector2(635,448),918,38)
	for side in 2:
		var p:Vector2=BOATS[side]
		put("hull",p+Vector2(0,31),303,1+side)
		var tip:=-1
		for j in v[side]:
			var level:=floori(j/3.0)
			var n:=mini(v[side]-3*level,3)
			var block:=p+Vector2((j%3-(n-1)*.5)*61,-23-level*58)
			tip=counted("crate",block,61,side,j)
		if q==2:
			pad(40+side,p-Vector2(0,32),DROP|(PICK if v[side]>0 else 0),334,188,tip)
			if v[side]>0:
				offer(40+side,41-side,move_one(side,1-side),"block",v[side]>v[1-side])
	if q==1:
		pad(41,BOATS[1]-Vector2(0,18),DROP,307,158)
		for j in 4:
			var p:=Vector2(237+j*88,220)
			if j<v[1]:
				oval(p+Vector2(0,31),32,8,FOG)
			else:
				var obj:=counted("crate",p,79,2,j)
				ship_to(j,obj,41,edit(1,v[1]+1),"block",true,88)
	if complete:
		for p in BOATS:put("flag",p+Vector2(124,-97),79,0)

func _tree() -> void:
	var amount:=4+q
	var left:int=amount-v[0]-v[1]
	var desired:=[1,3] if q==0 else [2,3] if q==1 else [3,3]
	complete=v[2]==1 if q==2 else v[0]==desired[0] and v[1]==desired[1]
	for side in 2:
		var p:Vector2=CABINS[side]
		if q<2:
			# 门上只给第二幕左边的点数，右边留给孩子观察剩余。
			put("house",p,228,side,side,{"lit":v[side]==desired[side]})
			if q==0 or side==0:dots(p-Vector2(0,25),desired[side],17,DARK)
			elif v[side]==0:put("bud",p-Vector2(0,24),40)
		else:
			put("sack",p,221,side,0,{"closed":complete})
		if not complete:
			pad(40+side,p,DROP|TAP,242,208)
			if v[side]>0:
				var remove:bool=v[side]>desired[side] if q!=2 else left==0 and v[1-side]==0
				offer(40+side,-1,edit(side,v[side]-1),"basket",remove)
		if not complete or q<2:
			for j in v[side]:
				var n:=mini(v[side]-3*floori(j/3.0),3)
				var depth:=floori(j/3.0)
				var pos:=p+Vector2((j%3-(n-1)*.5)*45,42-depth*32)
				counted("pinecone",pos,39 if v[side]>3 else 48,side,j)
		else:dots(p+Vector2(0,29),v[side],15,PAPER,3)
	friend("squirrel",Vector2(547,264),112,complete)
	if q==2:
		# 先让孩子自由试分，只有自己系上结才结束。两边都有的五种分法都成立。
		button(70,Vector2(732,273),"bow",108,0 if left==0 and mini(v[0],v[1])>0 else 4)
		if left==0 and mini(v[0],v[1])>0:
			offer(70,-1,edit(2,1),"cloth",true)
	if not complete:
		var start:=Vector2((584 if amount==5 else 637)-(amount-1)*65,437)
		shelf(Vector2(637,478),amount*130,WOOD)
		for j in amount:
			var p:=start+Vector2(130*j,0)
			if j>=left:
				oval(p+Vector2(0,26),36,9,FOG)
				continue
			pad(j,p,PICK,99,96,counted("pinecone",p,82,2,j))
			for side in 2:
				if q==0 and v[side]>=desired[side]:continue
				offer(j,40+side,edit(side,v[side]+1),"basket",j==0 and v[side]<desired[side])
	else:
		ground(Vector2(637,453),696)
		if q==1:put("sun",Vector2(743,276),104)
		if q==2:put("bow",Vector2(550,329),57,0)

func _mirror() -> void:
	# 镜像索引只存一份。上下或左右翻转都由同一条轴和相同的距离生成。
	var expected:=[0,1,0,0,0,0,1,0] if q==0 else [0,1,0,1,0,0,0,0,1] if q==1 else [0,1,2,2,0,1]
	complete=v==expected
	if q==0:
		line(Vector2(185,336),Vector2(1094,336),Color("#388da9"),13)
		line(Vector2(185,333),Vector2(1094,333),ICE,7)
	else:
		line(Vector2(640,178),Vector2(640,488),Color("#388da9"),14)
		line(Vector2(637,178),Vector2(637,488),ICE,7)
		if q==2:
			for s in [-1,1]:
				var x:int=640+s*119
				line(Vector2(640,305),Vector2(x,293),GOLD,16)
				line(Vector2(x,293),Vector2(640+s*249,237),GOLD,16)
				line(Vector2(640+s*249,237),Vector2(640+s*368,291),GOLD,16)
				line(Vector2(640+s*372,296),Vector2(640+s*374,364),GOLD,14)
			beam(Vector2(640,365),760,GOLD)
	for i in expected.size():
		var front:Vector2
		var back:Vector2
		var d:=68 if q==0 else 78
		if q==0:
			var x:float=[277,464,815,1000][i%4]
			var distance:=41+79*floori(i/4.0)
			front=Vector2(x,336-distance)
			back=Vector2(x,336+distance)
		else:
			var y:=230+98*floori(i/3.0)
			var distance:=116+129*(i%3)
			front=Vector2(640-distance,y)
			back=Vector2(640+distance,y)
		var matched:bool=expected[i]!=0 and expected[i]==v[i]
		if matched and q<2:thread(front,back,Color("#599a9f"),3,13)
		for p in [front,back]:
			tile(p,Vector2(d,d),Color("#fff1bd") if matched else Color("#e5f8fb"),16,3,WOOD if matched else Color("#7ac6da"),2)
		if q<2:
			# 连脸和动作都在镜中翻转，位置由镜轴计算，轻摆只改变角度。
			if expected[i]!=0:put("snow_friend",front,d*.94,1,i,{"mirror":-1,"joy":matched})
			if v[i]!=0:put("snow_friend",back,d*.94,1,i,{"mirror":q,"joy":matched})
		else:
			if expected[i]!=0:put("flake" if expected[i]==1 else "star",front,d*.91,1)
			if v[i]!=0:put("flake" if v[i]==1 else "star",back,d*.91,1)
		if q==2:
			if not v[i]:
				pad(40+i,back,DROP,95)
				if expected[i]!=0:offer(expected[i],40+i,edit(i,expected[i]),"snap")
		else:
			pad(40+i,back,TAP,d+10)
			offer(40+i,-1,edit(i,1-v[i]),"snap",v[i]!=expected[i])
	if q==2:
		for i in 2:
			var p:=Vector2([420,851][i],437)
			plate(p+Vector2(0,19),133,51,PLUM if i else BLUE)
			source(i+1,p,"star" if i else "flake",83,1)


func _bake() -> void:
	var amount:int=2*v[0]+3*v[1] if q==0 else v[0] if q==1 else 8+v[0]+v[1]+2*v[2]+3*v[3]
	var goal:int=[5,8,10][q]
	complete=amount==goal
	var middle:=Vector2(883,335)
	if q==0:
		arc(middle,117,PI*.34,PI*1.66,WOOD,87)
		arc(middle-Vector2(0,4),117,PI*.34,PI*1.66,PALE,78)
	else:
		disk(middle+Vector2(0,6),155,Color("#ab6248"))
		disk(middle,155,Color("#ffbb76"))
		disk(middle,143,PALE)
		disk(middle,93,Color("#ffdda3"))
	put("moon" if q<2 else "sun",middle,120)
	for i in goal:
		var a:float=PI*(.34+i*1.32/4.0) if q==0 else TAU*i/goal-PI*.5
		var p:=middle+Vector2.from_angle(a)*117
		var exists:bool=i<amount if q>0 else (v[0]!=0 if i<2 else v[1]!=0)
		if exists:tagged("star_cookie",p,67 if q>0 else 82,"cake"+str(i))
		else:hole(p,56 if q>0 else 71,WOOD)
	if q==0:
		pad(55,middle,DROP,328,321)
		for i in 2:
			var p:=Vector2(391,248+173*i)
			plate(p,308,113,BLUE if i else PINK)
			if v[i]==1:continue
			var obj:=-1
			for j in i+2:obj=tagged("star_cookie",p+Vector2((j-(i+1)*.5)*80,-14),84,"cake"+str(2*i+j))
			pad(i,p,PICK|TAP,301,130,obj)
			offer(i,-1,edit(i,1),"basket")
			offer(i,55,edit(i,1),"basket")
	elif q==1:
		tile(Vector2(420,352),Vector2(266,247),PINK,38,9,PALE,4)
		tile(Vector2(420,377),Vector2(232,166),Color("#8c4545"),31,7,DARK_WOOD,5)
		for i in 3:disk(Vector2(461+44*i,267),12,GOLD if v[0]>5+i else DARK_WOOD)
		friend("bear",Vector2(323,234),123,complete)
		button(0,Vector2(420,377),"mold",128)
		offer(0,-1,[v[0]+1],"pop")
	else:
		for i in 4:
			var p:Vector2=CAKES[i]
			var size:int=[1,1,2,3][i]
			plate(p,199,105,[PINK,BLUE,PLUM,MINT][i])
			if v[i]==1:
				put("undo",p,51,1)
				offer(i,-1,edit(i,0),"basket")
			else:
				for j in size:put("star_cookie",p+Vector2((j-(size-1)*.5)*58,-10),63)
				if amount+size<=goal:offer(i,-1,edit(i,1),"basket",true)
			pad(i,p,TAP,199,121)
