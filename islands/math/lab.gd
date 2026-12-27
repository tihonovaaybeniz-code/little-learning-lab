extends RefCounted
## 同一勺水在各杯中的截面面积保持一致。天平只由实际放上去的总重量决定倾斜方向。
const MILK:=Color("#fff8df")
const SKY:=Color("#388ccf")
const BLUE:=Color("#2c89bb")
const MINT:=Color("#1ea891")
const RED:=Color("#ed6860")
const INK:=Color("#644133")
const WHITE:=Color.WHITE
const GOLD:=Color("#ffc642")
const BASE:=494.0

static func setup(b) -> void:
	if b.mode=="pour":_pour(b)
	else:_balance(b)

static func _pour(b) -> void:
	var d:Dictionary=b.data
	d.width=[]
	d.centers=[]
	d.cap=[]
	d.start=[]
	d.goal=[]
	d.amount=[]
	d.multi=b.stage>=3
	if not d.multi:
		d.goal=[[[2],[4]],[[3],[5]],[[5],[7]]][b.stage][b.round_no]
		d.amount=[0]
		d.width=[213 if b.stage<2 else (262 if b.round_no==0 else 185)]
		d.cap=[5+b.stage]
		d.centers=[640]
		for i in (1 if b.stage==0 else 2):
			b.piece("ladle",Vector2(454+i*185,598),116,"ladle",i+1,i)
		b.piece("drain",Vector2(839,600),99,"drain")
		b._check(Vector2(1073,602))
	else:
		d.goal=[[[2,2],[2,3]],[[2,2],[3,3]],[[2,2,2],[1,3,2]]][b.stage-3][b.round_no]
		if b.stage==3:
			d.width=[194,194]
			d.amount=[4,0] if b.round_no==0 else [5,0]
		elif b.stage==4:
			d.width=[263,156]
			d.amount=[4,0] if b.round_no==0 else [6,0]
		else:
			d.width=[203,227,163]
			d.amount=[6,0,0] if b.round_no==0 else [4,0,2]
		for i in d.goal.size():
			var x:float=b._x(i,d.goal.size(),362,640)
			d.centers.append(x)
			d.cap.append(mini(7,floori(307.0/_unit(d.width[i]))))
			var rect:=Rect2(x-153,151,306,398)
			var p:Dictionary=b.piece("drop",Vector2(x,365),113,"pour",i,i)
			p.hit=rect
			b.spot(Vector2(x,319),142,"",i,"",i,9).hit=rect
		_water_targets(b)
	d.start=d.amount.duplicate()
	d.previous=d.amount.duplicate()

static func _unit(width:float) -> float:
	return 7910.0/width

static func _water_targets(b) -> void:
	var d:Dictionary=b.data
	for i in d.amount.size():
		var surface:float=BASE-_unit(d.width[i])*d.amount[i]
		b.pieces[i].at=Vector2(d.centers[i],(BASE+surface)*.5)
		b.pieces[i].active=d.amount[i]>0
		b.spots[i].at=Vector2(d.centers[i],clampf(surface-27,185,440))

static func _balance(b) -> void:
	var d:Dictionary=b.data
	var tasks:=[
		[[[2],0,[1,1,1]],[[3],0,[1,1,1,1]]],
		[[[4],0,[1,1,1,1,1]],[[5],0,[1,1,1,1,1,1]]],
		[[[2],0,[1,1,2]],[[3],0,[1,1,1,2]]],
		[[[5],0,[2,2,1,5]],[[7],0,[1,5,2,1]]],
		[[[2,3],0,[1,2,2,1]],[[3,4],0,[2,1,5,1]]],
		[[[5],2,[1,1,2,5]],[[8],3,[2,5,1,2]],[[9],2,[1,5,2,1,1]]],
	]
	var task:Array=tasks[b.stage][b.round_no]
	d.left=task[0]
	d.fixed=task[1]
	d.goal=int(d.left[0])+(int(d.left[1]) if d.left.size()>1 else 0)
	d.got=int(d.fixed)
	d.before=d.got
	var weights:Array=b._shuffled(task[2])
	for i in weights.size():
		var p:Vector2=b._row(i,weights.size(),599,158)-Vector2(59,0)
		b.piece("weight",p,113,"weight",weights[i],i)
	b.spot(Vector2(946,320),185,"",0,"",1,8).hit=Rect2(727,135,433,360)
	b._check(Vector2(1169,597))
	_layout_weights(b)

static func _tilt(left:int,right:int) -> float:
	return clampf((left-right)*21.0,-53.0,53.0)

static func _layout_weights(b) -> void:
	var d:Dictionary=b.data
	var count:=0
	for p in b.pieces:
		if p.action=="weight" and p.used:
			count+=1
	var low:float=410-_tilt(d.goal,d.got)
	var k:=0
	for p in b.pieces:
		if p.action!="weight":continue
		if p.used:
			var row:=floori(k/3.0)
			var n:=mini(3,count-3*row)
			p.at=Vector2(b._x(k%3,n,94,981 if d.fixed else 944),low-51-row*94)
			k+=1
		else:p.at=p.home

static func act(b,p:Dictionary,z:int,r:Dictionary) -> void:
	var d:Dictionary=b.data
	if b.mode=="pour":
		d.previous=d.amount.duplicate()
		if p.action=="check":
			if d.goal==d.amount:b._finish(r)
			else:b.wrong(r,"missing" if d.goal[0]>d.amount[0] else "excess")
			return
		if p.action=="pour":
			var src:int=p.value
			if z<0 or z>=d.amount.size() or z==src or d.amount[z]>=d.cap[z]:
				b.wrong(r)
				return
			d.amount[src]-=1
			d.amount[z]+=1
			r.at=b.spots[z].at
			r.fly=true
			_water_targets(b)
			if d.amount==d.goal:
				b._finish(r)
				if b.stage==4:r.voice=[b.tip_line("conserve")]
				elif d.goal[0]==d.goal[1]:r.voice=[b.tip_line("equal")]
			return
		var value:int=d.amount[0]+(p.value if p.action=="ladle" else -1)
		if value<0 or value>d.cap[0]:
			b.wrong(r,"missing" if value<0 else "excess")
			return
		d.amount[0]=value
		r.voice=[b.number(value)]
		r.at=Vector2(640,BASE-value*_unit(d.width[0]))
		r.fly=p.action=="ladle"
		r.fx="pop"
	else:
		if p.action=="check":
			if d.got==d.goal:
				b._finish(r)
				r.voice=[b.tip_line("balanced")]
			elif d.got<d.goal and not b.can_sum("weight",d.goal-d.got):b.wrong(r,"exchange")
			else:b.wrong(r,"lighter" if d.got<d.goal else "heavier")
			return
		d.before=d.got
		p.used=not p.used
		d.got+=int(p.value)*(1 if p.used else -1)
		_layout_weights(b)
		r.at=p.at
		r.fly=true
		r.voice=[b.number(d.got)]

static func hint(b,selected:int) -> Array:
	var d:Dictionary=b.data
	if b.mode=="pour":
		if d.multi:
			var src:=-1
			var dst:=-1
			for i in d.goal.size():
				if d.amount[i]>d.goal[i]:src=i
				if d.amount[i]<d.goal[i]:dst=i
			if selected>=0 and d.amount[selected]>d.goal[selected]:src=selected
			return [src,dst]
		if d.amount[0]==d.goal[0]:return [b._by("check"),-1]
		if d.amount[0]>d.goal[0]:return [b._by("drain"),-1]
		return [1 if b.stage!=0 and d.goal[0]-d.amount[0]>=2 else 0,-1]
	if d.got==d.goal:return [b._by("check"),-1]
	return b.exchange_hint("weight",d.goal-d.fixed)

static func _drop(v,pos:Vector2,r:float,c:Color) -> void:
	v.a.poly([pos+Vector2(0,-r*1.42),pos+Vector2(-r*.82,0),pos+Vector2(r*.82,0)],c,2.0)
	v.a.bead(pos+Vector2(0,r*.25),r*.89,c)

static func _spoon(v,pos:Vector2,d:float,n:int) -> void:
	v.a.begin(pos,d)
	var c:=MINT if n==1 else BLUE
	v.a.line(Vector2(-3,8),Vector2(45,-34),c.darkened(.22),14)
	v.a.line(Vector2(-5,4),Vector2(43,-37),c,12)
	v.a.oval(Vector2(-8,11),43,34,c.darkened(.24),-.17)
	v.a.oval(Vector2(-8,7),43,33,c,-.17)
	v.a.oval(Vector2(-8,3),38,27,Color("#ace6eb"),-.17)
	v.canvas.label(str(n),Vector2(-6,0),38,INK)
	v.a.end()

static func _weight(v,p:Vector2,c:Color,n:int,size:float) -> void:
	v.a.begin(p,size)
	v.a.bead(Vector2(0,-25),18,c)
	v.a.circle(Vector2(0,-25),7,MILK)
	v.a.poly([Vector2(-26,-12),Vector2(26,-12),Vector2(36,31),Vector2(-36,31)],c.darkened(.28),9)
	v.a.poly([Vector2(-26,-16),Vector2(26,-16),Vector2(36,26),Vector2(-36,26)],c,8)
	v.a.line(Vector2(-22,-10),Vector2(21,-10),c.lightened(.24),4)
	v.canvas.label(str(n),Vector2(0,9),34,WHITE)
	v.a.end()

static func draw(v) -> void:
	if v.b.mode=="pour":
		_draw_pour(v)
	else:
		_draw_balance(v)

static func _draw_pour(v) -> void:
	var d:Dictionary=v.b.data
	v._tray(Vector2(640,520),1098,53,Color("#edb978"))
	var tween:float=smoothstep(0.0,.25,.25-v.g.pop_left) if v.a.motion else 1.0
	for i in d.amount.size():
		var x:float=d.centers[i]
		var width:float=d.width[i]
		var unit:=_unit(width)
		var h:float=unit*d.cap[i]
		var surface:float=BASE-lerpf(d.previous[i],d.amount[i],tween)*unit
		var level:float=BASE-d.goal[i]*unit
		var c:=BLUE
		v.a.shadow(Vector2(x,512),width+49,15)
		v._box(Vector2(x,BASE-h*.5),width+18,h+24,Color("#ecfaf5de"),23,7,Color("#99d8dc"),5)
		if surface<BASE-1:
			v._box(Vector2(x,(surface+BASE)*.5),width,BASE-surface,Color("#5fbce3"),12,0,Color.TRANSPARENT,0)
			v.a.oval(Vector2(x,surface),width*.5,13,Color("#8ae3ef"))
			for k in 4:
				var height:float=(BASE-surface)*(.14+.21*k)
				v.a.circle(Vector2(x+width*.23*sin(k*5+v.t),BASE-height),5,Color("#dbf8fa9d"))
		var left:float=x-width*.5
		for k in d.cap[i]:
			var mark:float=BASE-unit*(k+1)
			v.a.line(Vector2(left+6,mark),Vector2(left+29,mark),Color("#4e7a8b"),4.2)
		v.a.line(Vector2(left+13,BASE-21),Vector2(left+13,BASE-h+25),Color("#ffffff8f"),8)
		v.a.line(Vector2(left-9,BASE-h-8),Vector2(left+width+9,BASE-h-8),Color("#ffffffcb"),9)
		var goal_c:=MINT if d.amount[i]==d.goal[i] else RED
		v.a.line(Vector2(left-8,level),Vector2(left+width+8,level),goal_c,6)
		v.a.poly([Vector2(left-27,level-13),Vector2(left-27,level+13),Vector2(left-11,level)],goal_c,5)
		v._ticks(Vector2(x,170),d.goal[i],goal_c)
		if d.multi:
			v._ticks(Vector2(x,595),d.amount[i],c)
			if d.amount[i]>0 and d.amount[i]!=d.goal[i]:
				_drop(v,Vector2(x,BASE-(BASE-surface)*.42),23,SKY)
	if d.multi:return
	v._tray(Vector2(639,603),634,147)
	v._ticks(Vector2(843,357),d.amount[0],BLUE)
	for i in d.cap[0]:
		var p:=Vector2(360,450-38*i)
		if i<d.amount[0]:_drop(v,p,14,SKY)
		else:v.a.circle(p,11,Color("#ffffffe2"))

static func _draw_balance(v) -> void:
	var d:Dictionary=v.b.data
	var tilt:=_tilt(d.goal,d.got)
	var tween:float=smoothstep(0.0,.25,.25-v.g.pop_left) if v.a.motion else 1.0
	var angle:=lerpf(_tilt(d.goal,d.before),tilt,tween)
	var center:=Vector2(640,202)
	v.a.shadow(Vector2(640,486),239,22)
	v.a.poly([Vector2(559,466),Vector2(640,189),Vector2(721,466)],Color("#397d84"),18)
	v.a.poly([Vector2(584,457),Vector2(640,199),Vector2(696,457)],MINT,11)
	v._box(Vector2(640,470),222,49,Color("#e4a455"),17,7,MILK,3)
	v.a.line(center+Vector2(-306,angle),center+Vector2(306,-angle),Color("#815437"),24)
	v.a.line(center+Vector2(-306,angle-6),center+Vector2(306,-angle-6),Color("#ffcf7c"),17)
	v.a.bead(center,33,GOLD)
	v.a.bead(center,17,MINT)
	v.a.bead(Vector2(640,345),40,MILK,false)
	v.canvas.label("=" if tilt==0 else ("<" if tilt<0 else ">"),Vector2(640,342),44,INK)
	for i in 2:
		var s:int=-1 if i==0 else 1
		var anchor:=Vector2(640+306*s,202-s*angle)
		var deck:=anchor+Vector2(0,208)
		for side in [-1,1]:
			v.a.line(anchor,deck+Vector2(side*179,0),Color("#744b33"),6)
			v.a.line(anchor,deck+Vector2(side*179,0),Color("#ffde95"),3)
		v.a.bead(anchor,16,MINT)
		var tint:=RED if i==0 else SKY
		v._box(deck+Vector2(0,11),390,39,tint,17,6,MILK,3)
		if i==0:
			for k in d.left.size():
				var px:float=v.b._x(k,d.left.size(),145,deck.x)
				var model:String=["apple","pumpkin","bread","hamper","hamper","package"][v.b.stage]
				if v.b.stage==4 and k==1:model="package"
				v.a.sprite(model,Vector2(px,deck.y-73),148,k,0)
				if d.left.size()>1 or v.b.stage>=2:
					v._ticks(Vector2(px,deck.y-60),d.left[k],RED)
		elif d.fixed>0:
			v.a.crate(deck+Vector2(-135,-52),84)
			v.canvas.label(str(d.fixed),deck+Vector2(-135,-56),38,WHITE,72)
		var tag:="?" if i==0 and v.b.stage<=1 and not v.b.completed else str(d.goal if i==0 else d.got)
		v._box(deck+Vector2(0,35),74,52,tint,25,4)
		v.canvas.label(tag,deck+Vector2(0,33),34,WHITE,66)
	v._tray(Vector2(574,599),minf(1004,v.b.pieces.size()*158),147)

static func paint(v,p:Dictionary,pos:Vector2,scale:float,held:bool) -> void:
	match p.icon:
		"weight":
			var tint:Color={1:BLUE,2:MINT,5:RED}[p.value]
			var s:=105.0 if p.used and not held else 116.0
			_weight(v,pos,tint,p.value,s*scale)
		"ladle":
			if held:_drop(v,pos,32,SKY)
			else:_spoon(v,pos,(110 if p.value==1 else 140)*scale,p.value)
		"drain":
			v.a.bead(pos,47*scale,RED,false)
			v.a.line(pos-Vector2(18,0),pos+Vector2(18,0),WHITE,9)
		"drop":
			if held:_drop(v,pos,36,BLUE)
