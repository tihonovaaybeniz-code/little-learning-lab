extends "res://math/tales/leaf.gd"
## 泡泡海湾、面包集市、航海灯塔和智慧邮局。
const COINS:=[[1,2,1,1],[1,2,1,5,2,1],[1,2,1,5]]
const DELTAS:=[-4,1,4,-1]
const ROCKS:=[[5,6],[1,6],[5,6]]
const QUESTS:=[[],[8],[0,11]]
const STARTS:=[8,0,8]
const GOAL:=3
const PROGRAM:=5
const STAMPS:=["flower","leaf","wing"]
const GIVEN:=[[1,0,0,1],[1,0,0,0,1,0,0,0,1]]
const SOLUTIONS:=[[[1,2,2,1]],[[1,2,3,3,1,2,2,3,1],[1,3,2,2,1,3,3,2,1]]]

func initial() -> Array:
	match w:
		12:return [1,1,1,1,1] if q==0 else [1,1,1,1] if q==1 else [1,1]
		13:return [0,0,0,0,0,0] if q==1 else [0,0,0,0]
		14:return [STARTS[q],0]
	return [0,0] if q==0 else GIVEN[q-1].duplicate()

func layout() -> void:
	match w:
		12:_bay()
		13:_market()
		14:_sea()
		15:
			if q==0:_mail()
			else:_stamps()

func _bay() -> void:
	var amount:=total(v)
	var target:int=[4,2,0][q]
	complete=amount==target
	puddle(Vector2(635,446),914,47)
	for side in [-1,1]:
		var p:=Vector2(640+side*395,395)
		tile(p,Vector2(129,97),WOOD,22,6,PALE,5)
		line(p+Vector2(-51,-20),p+Vector2(51,-20),PALE,4)
		if q==0:friend("bear" if side<0 else "rabbit",p-Vector2(0,88),90,true)
	for j in 4:
		var p:=Vector2([211,455,814,1062][j],206+(j%2)*23)
		line(p,p+Vector2(0,40),WOOD,4)
		put("flag",p,73,j)
	if q==0:
		var positions:=[Vector2(277,302),Vector2(460,366),Vector2(565,272),Vector2(791,349),Vector2(978,295)]
		# 挡住小猫的那一只才是故事里的目标。泡泡中透出耳朵，戳开后露出完整表情。
		for i in 5:
			var p:Vector2=positions[i]
			if v[i]==0:
				friend("cat",p,130,true)
				continue
			put("veil" if i==2 else "bubble",p,157 if i==2 else 129,[1,4,3,0,2][i])
			pad(i,p,TAP,123)
			if i==2:offer(i,-1,edit(i,0),"bubble")
		put("wind",Vector2(903,435),98)
		return
	for i in 2:
		var p:=Vector2(382+495*i,396)
		put("seal",p,141,1,0,{"used":complete})
		if q==1 and complete:
			var idx:=v.find(1) if i==0 else v.rfind(1)
			tagged("bubble",p-Vector2(0,126),130,"bubble"+str(idx),idx)
	if q==1 and complete:return
	for i in v.size():
		var p:=Vector2([269,504,780,992][i],265+(i%2)*16) if q==1 else Vector2(383+495*i,253)
		if not v[i]:
			if q==2:
				put("flower",p+Vector2(138,115),80,i)
				tagged("shell",p+Vector2(136,164),82,"gift"+str(i))
			continue
		tagged("bubble",p,147,"bubble"+str(i),i)
		if q==2:tagged("shell",p,68,"gift"+str(i))
		pad(i,p,TAP,149)
		offer(i,-1,edit(i,0),"bubble")

func _market() -> void:
	var coins:Array=COINS[q]
	var target:int=[3,7,2][q]
	var amount:=0
	for j in v.size():amount+=v[j]*coins[j]
	complete=target==amount
	# 按面值组合求最少换动的方案。付多了也能拿回，任何刚刚好的组合都收下。
	var nearest:=nearest_mask(v,coins,target)
	_stall(amount,target)
	var chosen:=false
	for i in coins.size():
		var p:=Vector2(227+i*149+(70 if i>=3 else 0),443) if q==1 else Vector2([271,475,790,989][i],443)
		var dest:=Vector2(696+(i%3)*143,236+101*floori(i/3.0)) if q==1 else Vector2(737+(i%2)*211,231+102*floori(i/2.0))
		hole(dest,81,WOOD)
		var pos:=dest if v[i]>0 else p
		var obj:=tagged("money",pos,83,"money"+str(i),1,coins[i])
		pad(i,pos,TAP|PICK,98,97,obj)
		var spot_index:=40+i
		pad(spot_index,p if v[i]>0 else dest,DROP,97)
		var next:=edit(i,1-v[i])
		var suggest:bool=not chosen and v[i]!=nearest[i] and ((amount>target and v[i]>0) or (amount<=target and v[i]==0))
		if suggest:chosen=true
		offer(i,-1,next,"coin",suggest)
		for slot in coins.size():
			if v[slot]==v[i]:offer(i,40+slot,next,"coin")

func _stall(amount:int,target:int) -> void:
	var price:=7 if q==1 else 3
	var x:=808 if q==1 else 848
	tile(Vector2(x,284),Vector2(441,214),Color("#e7ad66"),34,6,PALE,4)
	tile(Vector2(632,445),Vector2(920,92),Color("#fcddb0"),38,5,WOOD,4)
	shelf(Vector2(386,354),388)
	friend("bear",Vector2(275,278),133,complete)
	var baked:=Vector2(372,286) if complete else Vector2(467,268)
	if q!=1:tagged("bread",baked,118,"loaf",0,q)
	else:
		for j in 3:tagged("bread",baked+Vector2(-54+43*j,12*(j%2)),71,"roll"+str(j),0,1)
	tile(Vector2(463,191),Vector2(194,42),PINK,19,3,PAPER,2)
	text(str(price)+" 元",Vector2(403,191),23,PAPER,63)
	dots(Vector2(488,191),price,13,PAPER,7)
	if q==2:
		put("money",Vector2(339,201),62,0,5)
		for i in 5:
			var b:=Vector2(378+37*i,337)
			disk(b,11,DARK_WOOD)
			disk(b,8,PINK if i<3 else GOLD)
		line(Vector2(468,320),Vector2(468,349),DARK,3)
	else:
		dots(Vector2(433,334),amount,12,BLUE,9,target)
	tile(Vector2(1070,277),Vector2(79,99),Color("#fcf3d3"),20,4,WOOD,3)
	text(str(amount),Vector2(1070,262),32,PINK if amount>target else DARK,64)
	if q!=2:dots(Vector2(1070,302),target,10,DARK_WOOD,4)
	else:text("找回",Vector2(1070,302),19,DARK_WOOD,63)
	if complete:put("bow",Vector2(277,353),57,4)

func _cell(index:int) -> Vector2:
	return Vector2((229+118*(index%4)) if q==2 else (259+165*(index%4)),225+109*floori(index/4.0))

func _advance(pos:int,mask:int,direction:int) -> Array:
	if direction not in [0,1,2,3]:return []
	var dest:int=pos+DELTAS[direction]
	if dest<0 or dest>=12 or dest in ROCKS[q]:return []
	if abs(dest%4-pos%4)+abs(dest/4-pos/4)!=1:return []
	var goal_mask:int=(1<<QUESTS[q].size())-1
	var found:int=QUESTS[q].find(dest)
	if found>=0:mask |= 1<<found
	if dest==GOAL and mask!=goal_mask:return []
	return [dest,mask]

## 同时搜索船的位置和接到的朋友。偏离示范路线以后，仍能从当前位置准确地提示下一步。
func _direction(pos:int,mask:int) -> int:
	var seen:={pos+mask*16:true}
	var pending:=[[pos,mask,-1]]
	var head:=0
	while head<pending.size():
		var entry:Array=pending[head]
		head+=1
		for d in 4:
			var next:=_advance(entry[0],entry[1],d)
			if next.is_empty():continue
			var first:int=d if entry[2]<0 else entry[2]
			if next[0]==GOAL:return first
			var key:int=next[0]+16*next[1]
			if seen.has(key):continue
			seen[key]=true
			pending.append([next[0],next[1],first])
	return -1

func _sea() -> void:
	var current:int=v[0]
	var found:int=v[1]
	var desired_mask:int=(1<<QUESTS[q].size())-1
	complete=current==GOAL and found==desired_mask
	var next_step:=_direction(current,found) if q<2 and not complete else -1
	var boat_piece:=-1
	for i in 12:
		var p:=_cell(i)
		tile(p,Vector2(110 if q==2 else 153,98),Color("#8cd4e5") if i not in ROCKS[q] else Color("#75acbb"),25,5,PAPER,3)
		for j in 2:
			line(p+Vector2(-32+j*43,23),p+Vector2(-16+j*43,23),Color("#d3f6f7"),4)
		var place:int=QUESTS[q].find(i)
		if i in ROCKS[q]:put("rock",p,83)
		elif i==GOAL:put("tower",p,93)
		elif place>=0 and not (found & (1<<place)):
			tagged("fish" if q==2 else "shell",p,80,"passenger"+str(place),place+4)
		if i==current:
			boat_piece=tagged("boat_trip",p+Vector2(-25,18) if complete else p,68 if complete else 89,"boat")
			if q!=2:pad(70,p,PICK,112,98,boat_piece)
		elif q!=2:
			pad(i,p,TAP|DROP,118,102)
			var d:=DELTAS.find(i-current)
			var next:=_advance(current,found,d)
			if not next.is_empty() and next[0]==i:
				offer(i,-1,next,"splash",d==next_step)
				offer(70,i,next,"splash")
	if q<2:
		ground(Vector2(989,426),217)
		put("tower",Vector2(983,331),199)
		if q==1 and found==1:
			# 贝壳先上船；到岸后，才挂回灯塔。
			tagged("shell",Vector2(943,240) if complete else _cell(current)+Vector2(30,14),66 if complete else 42,"passenger0")
		if complete:put("sun",Vector2(1040,222),87)
		return
	# 先投影箭头路径，不提前移动船或接走小鱼。只有按下船舵才提交整段路线。
	var end:=[current,found]
	var route:=[_cell(current)]
	for j in range(2,v.size()):
		end=_advance(end[0],end[1],v[j])
		var next_point:=_cell(end[0])
		thread(route.back(),next_point,Color("#ffe785"),6)
		route.append(next_point)
		disk(next_point,8,GOLD)
	for j in PROGRAM:
		var p:=Vector2(725+82*j,461)
		hole(p,66,BLUE)
		if j<v.size()-2:
			put("arrow",p,61,2,0,{"angle":v[j+2]*PI*.5})
			if j==v.size()-3:
				pad(30,p,TAP,76)
				offer(30,-1,v.slice(0,v.size()-1),"soft")
	var origin:=Vector2(825,298)
	var preview:=_direction(end[0],end[1]) if end[0]!=GOAL else -1
	for d in 4:
		var p:=origin+Vector2.from_angle((d-1)*PI*.5)*87
		put("arrow",p,86,1,0,{"angle":d*PI*.5})
		pad(20+d,p,TAP,84)
		if v.size()-2<PROGRAM and end[0]!=GOAL:
			var next:=_advance(end[0],end[1],d)
			if not next.is_empty():
				offer(20+d,-1,add(d),"tap",d==preview)
	put("helm",Vector2(1034,318),116,2)
	pad(50,Vector2(1034,318),TAP,127)
	if v.size()>2:
		offer(50,-1,end,"splash",v.size()-2>=PROGRAM or end[0]==GOAL)
		options[code(50)].voyage=route
	for j in 2:
		var p:=Vector2(976+82*j,224)
		hole(p,67,BLUE)
		if found & (1<<j):tagged("fish",p,63,"passenger"+str(j),4+j)

func _mail() -> void:
	complete=total(v)==2
	shelf(Vector2(398,458),371)
	friend("rabbit",Vector2(347,241),109,complete)
	put("wind",Vector2(522,214),85)
	for i in 2:
		put("glass_hint",Vector2(797+193*i,211),84,0,i,{"texture":true})
		put("glass_hint",Vector2(679,302+133*i),77,0,i,{"texture":false})
		for j in 2:
			var p:=Vector2(797+193*j,302+133*i)
			tile(p,Vector2(160,110),[BLUE,MINT][i],24,5,PAPER,4)
			tile(p-Vector2(0,11),Vector2(108,21),DARK,10,2,PALE,3)
			disk(p+Vector2(0,25),7,GOLD)
			if i==0 and v[1-j]==1:
				tagged("invite",p,95,"mail"+str(1-j),0,j)
			else:pad(40+i*2+j,p,DROP,167,111)
	for i in 2:
		if v[i]==0:
			var p:=Vector2(278+i*216,378)
			var obj:=tagged("invite",p,165,"mail"+str(i),0,1-i)
			pad(i,p,PICK,174,141,obj)
			offer(i,41-i,edit(i,1),"paper")

func _stamps() -> void:
	var size:=q+1
	var givens:Array=GIVEN[q-1]
	var possibilities:Array=SOLUTIONS[q-1]
	complete=v in possibilities
	# 有两幅都符合的九格画。先保留尽可能多的现有贴纸，再给出一次揭下或补上的动作。
	var best:=[]
	var changes:=99
	for option in possibilities:
		var count:=0
		for i in v.size():
			if v[i]!=option[i]:count+=1
		if count<changes:
			best=option
			changes=count
	var remove:=-1
	for i in v.size():
		if v[i]!=0 and v[i]!=best[i]:remove=i
	for j in size:
		var p:=Vector2(242+j*(246 if q==1 else 143),342)
		shelf(p+Vector2(0,70),129)
		put("stamp_blank",p,127)
		source(j,p,STAMPS[j],86,[0,3,4][j])
	friend("rabbit",Vector2(381,229),109,complete)
	for i in v.size():
		var p:=Vector2(875+(i%size-(size-1)*.5)*(147 if q==1 else 117),335+(floori(i/float(size))-(size-1)*.5)*105)
		tile(p,Vector2(109,100),Color("#f1d5a9"),16,3,WOOD,2)
		if v[i]>0:
			put("stamp_blank",p,103)
			put(STAMPS[v[i]-1],p,70,[0,3,4][v[i]-1])
			if givens[i]>0:
				disk(p+Vector2(-37,-34),8,WOOD)
				disk(p+Vector2(-37,-36),6,GOLD)
			else:
				pad(40+i,p,TAP,107,101)
				offer(40+i,-1,edit(i,0),"peel",i==remove)
		else:
			pad(40+i,p,DROP,107,101)
			for j in size:
				var valid:=true
				for k in v.size():
					if (k/size==i/size or k%size==i%size) and v[k]==j+1:valid=false
				if valid:offer(j,40+i,edit(i,j+1),"stamp",remove<0 and j+1==best[i])
