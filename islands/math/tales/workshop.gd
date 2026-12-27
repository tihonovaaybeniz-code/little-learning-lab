extends "res://math/tales/leaf.gd"
## 裁缝小屋、积木工地、雨滴实验室和森林天平。
const BASE:=435
const HEIGHT:=39
const HOUSES:=[300,554,860]
const LEVELS:=[[2,3,2],[3,4,3],[3,3,3]]
const WATER:=[[4],[3,3],[1,3,2]]
const WEIGHTS:=[[1,1,1,1],[1,1,1,2,2,5],[1,1,2,5]]
const ORIGIN:=226
const UNIT:=98
const PAD_SIDE:=88

func initial() -> Array:
	match w:
		16:return [0,0] if q==0 else [2] if q==1 else [0,0,0,0,0,0,0,0]
		17:return [5,1,3] if q==2 else [0,0,0]
		18:return [0] if q==0 else [6,0] if q==1 else [6,0,0]
	return [0,0,0,0,0,0] if q==1 else [0,0,0,0]

func layout() -> void:
	match w:
		16:
			match q:
				0:_scarves()
				1:_ruler()
				2:_patches()
		17:_crane()
		18:_water()
		19:_scale()

func _scarves() -> void:
	complete=v==[6,3]
	for j in 2:
		var origin:=Vector2(468,253+161*j)
		var unit:=90*(j+1)
		var goal:=6/(j+1)
		var from:=Vector2(291,origin.y)
		var tint:=PINK if j==0 else BLUE
		var obj:=put("patch",from,100,j,0,{"size":Vector2(unit,74)})
		pad(j,from,TAP|PICK,unit+12,97,obj)
		for a in [-1,1]:
			var end:=origin.x+(540 if a==1 else 0)
			for k in 6:line(Vector2(end,origin.y-30+12*k),Vector2(end+16*a,origin.y-26+12*k),tint,6)
		tile(origin+Vector2(270,0),Vector2(540,76),tint.lightened(.8),8,5,tint,3)
		for k in range(1,6):
			var p:=origin+Vector2(90*k,0)
			thread(p-Vector2(0,34),p+Vector2(0,34),tint,2)
		for k in v[j]:
			put("patch",origin+Vector2(unit*(k+.5),0),100,j,0,{"size":Vector2(unit,74)})
		if v[j]<goal:
			var space:float=unit*(goal-v[j])
			pad(40+j,origin+Vector2(unit*v[j]+space*.5,0),DROP,space,96)
			offer(j,-1,edit(j,v[j]+1),"cloth")
			offer(j,40+j,edit(j,v[j]+1),"cloth")
		if complete:friend("rabbit",origin+Vector2(594,0),97,true)

func _ruler() -> void:
	# 数的是两个边界之间的间隔。参考带从零出发，待裁的布从刻度二出发。
	complete=v[0]==6
	var start:=ORIGIN+2*UNIT
	var end:int=ORIGIN+v[0]*UNIT
	var ruler_y:=333
	var lower_y:=428
	var width:=4*UNIT
	var ref:=Vector2(ORIGIN+.5*width,231)
	put("patch",ref,100,0,0,{"size":Vector2(width,66)})
	thread(Vector2(ORIGIN,265),Vector2(ORIGIN,303),DARK_WOOD,2,8)
	thread(Vector2(ORIGIN+width,265),Vector2(ORIGIN+width,303),DARK_WOOD,2,8)
	tile(Vector2(ORIGIN+4*UNIT,ruler_y),Vector2(UNIT*8+64,66),Color("#ffcf79"),12,6,WOOD,4)
	tile(Vector2(ORIGIN+5*UNIT,lower_y),Vector2(UNIT*6,69),Color("#d4e8ed"),7,4,BLUE,2)
	if v[0]>2:put("patch",Vector2((start+end)*.5,lower_y),100,1,0,{"size":Vector2(end-start,69)})
	for i in 9:
		var x:=ORIGIN+i*UNIT
		line(Vector2(x,304),Vector2(x,323),DARK_WOOD,4)
		text(str(i),Vector2(x,344),26)
		if i<8:
			line(Vector2(x+UNIT*.5,305),Vector2(x+UNIT*.5,315),WOOD,3)
			if i<4:put("flower",Vector2(x+UNIT*.5,231),42,0)
			if i>=2:put("flower",Vector2(x+UNIT*.5,lower_y),42,1)
		if i>=2:
			thread(Vector2(x,367),Vector2(x,461),BLUE,2,9)
		if i>2:
			pad(i,Vector2(x,334),TAP|DROP,91,92)
			if i!=v[0]:
				offer(i,-1,[i],"snip",i==6)
				offer(30,i,[i],"snip")
	line(Vector2(start,387),Vector2(start,472),DARK,4)
	var obj:=tagged("snips",Vector2(end,lower_y),79,"snips",1)
	pad(30,Vector2(end,lower_y),PICK,87,82,obj)
	friend("rabbit",Vector2(967,238),114,complete)
	if complete:put("bow",Vector2(812,215),75,1)

func _seats(i:int,kind:int) -> Array:
	if kind==0:return [[i]]
	# 端点都能接住长布片。在最右格落下时向左铺，最下格落下时向上铺。
	var result:=[]
	for s in [1,-1]:
		var j:int=i+s*(1 if kind==1 else 4)
		if j<0 or j>=8 or (kind==1 and j/4!=i/4):continue
		result.append([mini(i,j),maxi(i,j)])
	return result

func _patches() -> void:
	complete=not v.has(0)
	var start:=Vector2(755,283)
	var pieces:=[Vector2(1,1),Vector2(2,1),Vector2(1,2)]
	var positions:=[Vector2(278,239),Vector2(310,401),Vector2(519,318)]
	for i in 3:
		var p:Vector2=positions[i]
		var size:Vector2=pieces[i]*PAD_SIDE
		var obj:=put("patch",p,100,i,i,{"size":size})
		pad(i,p,PICK,size.x+12,size.y+12,obj)
	tile(start+Vector2(PAD_SIDE*1.5,PAD_SIDE*.5),Vector2(PAD_SIDE*4+44,PAD_SIDE*2+45),Color("#bd8765"),30,7,PALE,4)
	for i in 8:
		var p:=start+Vector2(i%4,i/4)*PAD_SIDE
		tile(p,Vector2.ONE*(PAD_SIDE-2),PALE,9,0,WOOD,2)
		if v[i]==0:
			pad(40+i,p,DROP,PAD_SIDE)
			for k in [1,2,0]:
				for candidate in _seats(i,k):
					var next:=v.duplicate()
					var valid:=true
					for j in candidate:
						if v[j]!=0:valid=false
						next[j]=1+3*candidate[0]+k
					if valid:
						offer(k,40+i,next,"cloth",demo<0)
						break
		else:
			var next:=v.duplicate()
			for j in 8:
				if next[j]==v[i]:next[j]=0
			pad(40+i,p,TAP,PAD_SIDE)
			offer(40+i,-1,next,"peel")
	for i in 8:
		if v[i]==0 or (v[i]-1)/3!=i:continue
		var k:int=(v[i]-1)%3
		var p:Vector2=start+(Vector2(i%4,i/4)+(pieces[k]-Vector2.ONE)*.5)*PAD_SIDE
		put("patch",p,100,k,k,{"size":pieces[k]*PAD_SIDE})
	if complete:
		for x in [791,987]:friend("rabbit",Vector2(x,222),86,true)
		put("bow",Vector2(888,454),78,4)

func _crane() -> void:
	var goals:Array=LEVELS[q]
	complete=v==goals
	# 各座楼始终以同一条水平基线、同一层高搭建。第三幕没有加减控件，九块积木守恒。
	tile(Vector2(1033,323),Vector2(46,249),GOLD,8,5,WOOD,4)
	for j in 5:
		var p:=Vector2(1034,204+j*48)
		line(p-Vector2(18,0),p+Vector2(18,40),WOOD,4)
		line(p+Vector2(18,0),p+Vector2(-18,40),WOOD,4)
	beam(Vector2(670,187),839,GOLD)
	tile(Vector2(1033,248),Vector2(113,84),GOLD,14,6,WOOD,4)
	tile(Vector2(1033,244),Vector2(84,58),ICE,8,3,WOOD,4)
	put("bird",Vector2(1035,244),62,0)
	shelf(Vector2(622,445),887)
	var focus:=0
	for i in 3:
		if v[i]<goals[i]:
			focus=i
			break
	if not complete:
		var hook_x:int=HOUSES[focus]
		var y:float=BASE-maxi(v[focus],goals[focus])*HEIGHT-29
		line(Vector2(hook_x,194),Vector2(hook_x,y),DARK,4)
		arc(Vector2(hook_x+8,y),8,0,PI,DARK,4)
	if q==2 and complete:
		beam(Vector2(581,BASE-3*HEIGHT-9),711)
		put("bird",Vector2(755,244),99,4,0,{"sway":true})
	for i in 3:
		var x:int=HOUSES[i]
		if q==0:
			for j in goals[i]:
				tile(Vector2(x,BASE-(j+.5)*HEIGHT),Vector2(127,HEIGHT-2),Color("#efe2c7"),7,2,WOOD,2)
			var y:int=BASE-goals[i]*HEIGHT
			thread(Vector2(x-73,y),Vector2(x+73,y),DARK_WOOD,4)
		elif q==1:
			var ref_x:=x-98
			for j in goals[i]-1:
				tile(Vector2(ref_x,BASE-(j+.5)*HEIGHT),Vector2(47,HEIGHT-3),ICE,7,2,BLUE,2)
			put("plus",Vector2(ref_x,BASE-(goals[i]-.5)*HEIGHT),39,3)
		var top:=-1
		for j in v[i]:
			top=counted("floor",Vector2(x,BASE-(j+.5)*HEIGHT),119,i,j,i)
		if v[i]==goals[i] and q!=2:put("roof",Vector2(x,BASE-v[i]*HEIGHT-20),122,i)
		if q!=2:
			pad(i,Vector2(x,333),TAP,143,205)
			if v[i]==0:put("plus",Vector2(x,402),65,3)
			if v[i]<5:offer(i,-1,edit(i,v[i]+1),"block",v[i]<goals[i])
			button(40+i,Vector2(x,478),"minus",53,0)
			if v[i]>0:offer(40+i,-1,edit(i,v[i]-1),"block",v[i]>goals[i])
		else:
			if v[i]==0:hole(Vector2(x,394),70,WOOD)
			pad(i,Vector2(x,334),DROP|(PICK if v[i]>0 else 0),176,224,top)
			for j in 3:
				if i==j or v[i]==0 or v[j]>=5:continue
				offer(i,j,move_one(i,j),"block",v[i]>3 and v[j]<3)

func _water() -> void:
	var target:Array=WATER[q]
	complete=v==target
	if q==0:
		_glass(0,393,208,37)
		for i in 2:
			var p:=Vector2(775+210*i,281)
			var obj:=put("scoop",p,144,1,i+1)
			pad(i,p,TAP|PICK,166,147,obj)
			if v[0]+i+1<=6:
				offer(i,-1,[v[0]+i+1],"pour",v[0]+i+1<=4)
				offer(i,40,[v[0]+i+1],"pour")
		pad(40,Vector2(393,324),DROP,245,250)
		button(3,Vector2(878,427),"minus",77,0)
		if v[0]>0:offer(3,-1,[v[0]-1],"splash",v[0]>4)
		if complete:put("flower",Vector2(749,412),96,5)
		return
	for i in v.size():
		# 直壁水槽深度相同，宽杯横截面恰好是窄杯的两倍，每一勺相应只升一半高度。
		var width:int=[240,120][i] if q==1 else 142
		var unit:int=[19,38][i] if q==1 else 36
		var x:int=[376,865][i] if q==1 else [284,526,896][i]
		var icon:=_glass(i,x,width,unit)
		pad(i,Vector2(x,346),DROP|(PICK if v[i]>0 else 0),maxi(170,width+14),293,icon)
		for j in v.size():
			if i!=j and v[i]>0:
				offer(i,j,move_one(i,j),"pour",v[i]>target[i] and v[j]<target[j])
	if q==1:
		for i in 2:
			put("flower" if complete else "bud",Vector2(205+831*i,404),70,i)

func _glass(i:int,x:int,width:int,unit:int) -> int:
	var target:int=WATER[q][i]
	var base:=443
	var top:=base-6*unit if q!=1 else base-228
	var full:=base-top
	var filled:int=v[i]*unit
	var cx:=Vector2(x,base-full*.5)
	tile(cx,Vector2(width+11,full+10),Color("#ecfaf9"),9,4,Color("#548799"),4)
	if filled:
		tile(Vector2(x,base-filled*.5),Vector2(width,filled),Color("#72cced"),3,0,Color.TRANSPARENT,0)
		line(Vector2(x-width*.5+1,base-filled),Vector2(x+width*.5-1,base-filled),Color("#197dba"),4)
	line(Vector2(x-width*.5-10,top-5),Vector2(x+width*.5+10,top-5),Color("#639aaa"),8)
	for j in range(1,full/unit+1):
		var edge:=Vector2(x-width*.5+3,base-j*unit)
		line(edge,edge+Vector2(18,0),Color("#396b7b"),3)
	if q!=1:
		var level:=Vector2(x,base-target*unit)
		thread(level-Vector2(width*.5,0),level+Vector2(width*.5,0),DARK,4)
		put("flower",level+Vector2(width*.5+19,0),43,0 if v[i]!=target else 2)
	var handle:=-1
	for j in 6:
		var count_p:=Vector2(x+26*(j-2.5),474)
		if j<v[i]:handle=put("drop",count_p,30,1)
		else:disk(count_p,5,FOG)

	return handle

func _scale() -> void:
	var weights:Array=WEIGHTS[q]
	var want:int=[3,5,2][q]
	var amount:=0
	for i in weights.size():amount+=weights[i]*v[i]
	complete=amount==want
	# 等臂横杆绕同一支点转动。盘子保持水平，质量更大的一侧必定更低。
	var pivot:=Vector2(634,343)
	var offset:=clampf(13.0*(amount-want),-37,37)
	var arm:=Vector2(sqrt(256.0*256.0-offset*offset),offset)
	var left:=pivot-arm
	var right:=pivot+arm
	tile(Vector2(634,343),Vector2(53,106),BLUE,12,5,Color("#3775a9"),4)
	tile(Vector2(634,395),Vector2(216,17),BLUE,8,4,Color("#3775a9"),3)
	arc(pivot,102,PI*1.3,PI*1.7,WOOD,8)
	line(pivot,pivot+Vector2(0,-103),Color("#85c49c"),4)
	line(pivot,pivot+arm.rotated(-PI*.5).normalized()*94,DARK,6)
	line(left,right,DARK_WOOD,19)
	line(left-Vector2(0,4),right-Vector2(0,4),GOLD,10)
	disk(pivot,22,BLUE)
	disk(pivot,14,GOLD)
	for p in [left,right]:
		line(p,p-Vector2(0,24),DARK_WOOD,9)
		beam(p-Vector2(0,26),379)
	put("weight_tower",left-Vector2(0,89),97,1,0 if q==0 else 1)
	if q==2:put("weight_tower",right-Vector2(116,89),97,1,0)
	var guide_mask:=nearest_mask(v,weights,want)
	var first:=-1
	for i in v.size():
		if v[i]!=guide_mask[i] and (first<0 or v[i]>0):first=i
	for i in weights.size():
		var p:=Vector2(239+i*148+(47 if i>=3 else 0),451) if weights.size()==6 else Vector2([264,460,775,988][i],451)
		var dx:float=(i-(weights.size()-1)*.5)*(61 if weights.size()==6 else 74)
		if q==2:dx=56+(i-1.5)*62
		var to:=right+Vector2(dx,-76)
		oval(p+Vector2(0,29),39,10,FOG)
		var pos:=to if v[i]>0 else p
		var obj:=tagged("weight",pos,69 if v[i]>0 else 81,"weight"+str(i),0,weights[i])
		pad(i,pos,TAP|PICK,65 if v[i]>0 else 96,88,obj)
		pad(40+i,p if v[i]>0 else to,DROP,66,94)
		var next:=edit(i,1-v[i])
		offer(i,-1,next,"scale",i==first)
		for j in v.size():
			if v[i]==v[j]:offer(i,40+j,next,"scale")
