extends "res://math/tales/leaf.gd"
## 萤火池塘、积木城堡、蝴蝶花径和宝石火车。
const BUGS:=[Vector2(228,279),Vector2(405,221),Vector2(544,320),Vector2(754,240),Vector2(997,274)]
const LOADS:=[3,1,5,2,4]
const CARS:=[250,424,557,797,987]

func initial() -> Array:
	match w:
		4:return [0,0,0,0,0] if q==0 else [0,0,0,0] if q==1 else [0,0,0]
		5:return [0,0,0]
		6:return [-1,-1] if q==0 else [-1,-1,-1]
	return [0,0,0,0,0] if q==2 else [0]

func layout() -> void:
	match w:
		4:_pond()
		5:_stable()
		6:_garland()
		7:_station()

func _pond() -> void:
	match q:
		0:
			var amount:=total(v)
			complete=amount==5
			puddle(Vector2(634,403),922,80)
			for i in 5:
				var p:Vector2=BUGS[i]
				var lit:bool=v[i]>0
				oval(p+Vector2(0,47),68,25,Color("#586886"))
				oval(p+Vector2(0,43),65,23,Color("#a1b6ce"))
				if lit:
					oval(Vector2(p.x,401+14*(i%2)),31,10,Color("#fff2ad"))
					disk(Vector2(p.x+9,405+14*(i%2)),4,PAPER)
				var obj:=put("firefly",p,97 if not lit else 87,0,0,{"used":lit})
				if not lit:
					pad(i,p,TAP,131,133,obj)
					offer(i,-1,edit(i,1),"wing")
			var x:float=BUGS[last_action>>8].x if last_action>=0 else 257
			tagged("fish",Vector2(x,442),97,"fish",5)
			if complete:
				put("lily",Vector2(997,384),110)
				put("bud",Vector2(1023,368),40)
		1:
			complete=total(v)==2
			for i in 4:
				var p:=Vector2([286,504,785,998][i],300+22*(i%2))
				var amount:int=[1,0,2,0][i]
				puddle(p+Vector2(0,57),232,92)
				put("lily",p,190)
				for j in amount:
					put("firefly",p+Vector2((j-(amount-1)*.5)*72,-23),69,0,0,{"used":true})
				if v[i]>0:
					put("fish",p+Vector2(0,106),93,i+1,0,{"used":true})
					put("number",p,68,3,0)
				else:
					pad(i,p,TAP,195,146)
					if amount==0:offer(i,-1,edit(i,1),"splash")
			if not complete:put("fish",Vector2(385,449),81,5)
		2:
			var amount:int=5+v[0]+3*v[1]+2*v[2]
			complete=amount==8
			var center:=Vector2(641,260)
			line(center-Vector2(427,65),center+Vector2(427,-65),DARK_WOOD,6)
			for i in 8:
				var p:=center+Vector2((i-3.5)*115,absf(i-3.5)*-4)
				var lit:bool=i<amount
				line(Vector2(p.x,194),p-Vector2(0,30),WOOD,5)
				put("lamp",p,95,2,0,{"lit":lit})
				if lit:put("firefly",p,50,0,0,{"used":true})
			# 取回整队时保留树叶托盘上的轮廓，孩子能看见还可换一种凑法。
			for i in 3:
				var count:int=[1,3,2][i]
				var p:=Vector2([286,534,899][i],415)
				put("lily",p,201)
				for j in count:
					var bug:=p+Vector2((j-(count-1)*.5)*58,-7)
					if v[i]==1:disk(bug,18,Color("#378c75"))
					else:put("firefly",bug,62)
				if v[i]==1:
					put("undo",p,46,3)
					offer(i,-1,edit(i,0),"wing")
				elif amount+count<=8:offer(i,-1,edit(i,1),"wing",true)
				pad(i,p,TAP,207,133)
			if complete:put("fish",Vector2(738,346),79,5,0,{"sway":true})

func _stable() -> void:
	complete=v.count(0)==(1 if q==1 else 0)
	var slots:Array
	var parts:Array
	var dims:Array
	var at:Array
	var c:=[0,1,2]
	match q:
		0:
			slots=[Vector2(772,349),Vector2(998,349),Vector2(885,247)]
			parts=["square","square","square"]
			dims=[Vector2(48,158),Vector2(48,158),Vector2(274,46)]
			at=[Vector2(276,274),Vector2(466,274),Vector2(377,430)]
			ground(Vector2(884,440),424)
			ground(Vector2(377,469),399)
			for side in [-1,1]:
				var p:=Vector2(885+side*113,428)
				tile(p,Vector2(77,24),WOOD,6,4,PALE,3)
				if v[1 if side==1 else 0]>0:
					put("flag",p-Vector2(0,231),58,1 if side==1 else 0)
		1:
			slots=[Vector2(796,409),Vector2(996,387)]
			parts=["round","round","square"]
			dims=[Vector2(74,74),Vector2(118,118),Vector2(93,93)]
			at=[Vector2(450,264),Vector2(272,322),Vector2(477,420)]
			c=[1,0,2]
			ground(Vector2(878,453),443)
			tile(Vector2(896,333),Vector2(313,94),WOOD,18,7,PALE,5)
			for j in 3:
				put("crate",Vector2(790+101*j,251),84)
			beam(Vector2(896,297),337)
			for j in 3:shadow(at[j]+Vector2(0,dims[j].y*.5+9),dims[j].x)
		2:
			slots=[Vector2(803,268),Vector2(943,268),Vector2(873,409)]
			parts=["sail","sail","hull"]
			dims=[Vector2(136,147),Vector2(136,147),Vector2(351,77)]
			at=[Vector2(491,264),Vector2(270,264),Vector2(385,425)]
			c=[0,2,1]
			puddle(Vector2(872,452),445,37)
			line(Vector2(873,181),Vector2(873,408),DARK_WOOD,9)
			put("flag",Vector2(892,191),46)
			if complete:friend("pony",Vector2(955,344),75,true)
	for i in slots.size():
		var idx:=-1
		for k in 3:
			if v[k]==i+1:idx=k
		var placed:=idx>=0
		var part:int=idx if placed else i
		var size:Vector2=dims[i]
		tagged("piece",slots[i],100,"part"+str(part) if placed else "",c[part],0,
			{"kind":parts[i],"size":size,"ghost":not placed,"flip":q==2 and i==1})
		if not placed:pad(40+i,slots[i],DROP,maxf(size.x,85),maxf(size.y,77))
	for i in 3:
		if v[i]>0:continue
		var p:Vector2=at[i]
		var size:Vector2=dims[i]
		var obj:=tagged("piece",p,100,"part"+str(i),c[i],0,
			{"kind":parts[i],"size":size,"ghost":false,"flip":q==2 and i==1})
		pad(i,p,PICK,maxf(size.x+10,80),maxf(size.y+10,78),obj)
		if q==0 and i<2:
			for j in 2:
				if not v.has(j+1):offer(i,40+j,edit(i,j+1),"block")
		elif q==0 and i==2:
			if v[0]>0 and v[1]>0:offer(2,42,edit(2,3),"door")
		elif i<slots.size():offer(i,40+i,edit(i,i+1),"block")
	if q==0:
		friend("pony",Vector2(885,363) if complete else Vector2(580,360),120,complete,"pony")
	if q==1:
		friend("pony",Vector2(572,370) if complete else Vector2(545,263),120,complete,"pony")
		if complete:line(Vector2(622,354),Vector2(741,348),DARK_WOOD,5)

func _garland() -> void:
	var icons:=["flower","wing","leaf"]
	if q<2:
		var nodes:=[]
		var order:=[0,1,0,1,0,1,0,1] if q==0 else [0,0,1,0,0,1,0,0,1]
		for x in [183,1089]:
			tile(Vector2(x,325),Vector2(25,246),WOOD,10,4,PALE,2)
			put("leaf",Vector2(x+(-10 if x>640 else 10),234),50,3)
		for i in order.size():
			var t:float=(i+.5)/order.size()
			nodes.append(Vector2(185+t*903+(36 if q==1 and i>=4 else 0),221+73*sin(PI*t)))
		var last:=Vector2(183,205)
		for p in nodes:
			line(last,p,DARK_WOOD,5)
			last=p
		line(last,Vector2(1089,205),DARK_WOOD,5)
		var missing:=[6,7] if q==0 else [2,4,7]
		pattern(nodes,order,missing,[Vector2(401,420),Vector2(878,420)],icons)
		if complete:put("wing",Vector2(765,361),94,1,0,{"sway":true})
		else:put("wind",Vector2(765,363),72)
	else:
		var nodes:=[]
		beam(Vector2(530,184),688)
		for i in 3:
			var x:int=[252,468,764][i]
			line(Vector2(x,191),Vector2(x,472),WOOD,6)
			for j in 3:nodes.append(Vector2(x,241+j*101))
			put("bow",Vector2(x,195),51,i)
		pattern(nodes,[2,0,1,2,0,1,2,0,1],[6,7,8],[Vector2(1000,222),Vector2(1000,332),Vector2(1000,442)],icons)

func _station() -> void:
	if q==1:
		_tunnel()
		return
	complete=v[0]==5 if q==0 else total(v)==5
	for x in range(193,1100,55):line(Vector2(x,440),Vector2(x+13,478),WOOD,13)
	for y in [445,470]:line(Vector2(182,y),Vector2(1099,y),DARK_WOOD,9)
	if q==0:
		var amount:int=v[0]
		if amount:
			line(Vector2(296,423),Vector2([380,513,717,855,995][amount-1],423),DARK_WOOD,12)
		put("engine",Vector2(256,399),134)
		for i in 5:
			var n:int=LOADS[i]
			var joined:=n<=amount
			var dest:=Vector2([380,513,717,855,995][n-1],406)
			shadow(dest+Vector2(0,34),125)
			if not joined:tile(dest,Vector2(111,63),Color("#f2dba7"),9,1,WOOD,2)
			dots(dest+Vector2(0,3),n,13,DARK_WOOD)
		if not complete:pad(70,Vector2([380,513,717,855,995][amount],406),DROP,130,103)
		for i in 5:
			var n:int=LOADS[i]
			var joined:=n<=amount
			var p:=Vector2([380,513,717,855,995][n-1],406) if joined else Vector2(CARS[i],256)
			var obj:=tagged("wagon",p,130,"car"+str(n),i,n)
			if not joined:
				pad(i,p,PICK|TAP,128,119,obj)
				if n==amount+1:
					offer(i,-1,[n],"roll")
					offer(i,70,[n],"roll")
	else:
		line(Vector2(CARS[0],423),Vector2(CARS[-1],423),DARK_WOOD,12)
		for i in 5:
			var p:=Vector2(CARS[i],404)
			put("wagon",p,129,i,i+1,{"doubled":true})
			if v[i]==0:pad(40+i,p-Vector2(0,30),DROP,130,152)
		for i in 5:
			var n:int=LOADS[i]
			var loaded:bool=v[n-1]>0
			var p:=Vector2(CARS[n-1],340) if loaded else Vector2(CARS[i],240)
			var obj:=tagged("gems",p,99,"gem"+str(i),i,n)
			if not loaded:
				pad(i,p,PICK,127,122,obj)
				offer(i,40+n-1,edit(n-1,1),"block")
		if complete:
			for x in [329,928]:put("sun",Vector2(x,231),94)

func _tunnel() -> void:
	complete=v[0]==6
	var count:int=v[0]
	var positions:=[Vector2(273,392),Vector2(339,262),Vector2(513,217),Vector2(764,217),Vector2(940,262),Vector2(1001,392)]
	var values:=[4,1,6,3,5,2]
	var p:=Vector2(632,454)
	# 隧道是拱形纸壳，六块灯牌按数量倒数，即使不读数字也能观察灯的数目。
	oval(p,314,41,Color("#434566"))
	arc(p,248,PI,TAU,Color("#b6b5cc"),74)
	arc(p,235,PI,TAU,Color("#636080"),57)
	arc(p,198,PI,TAU,Color("#4f506d"),22)
	for y in [449,467]:line(Vector2(223,y),Vector2(1066,y),DARK_WOOD,8)
	for i in 6:
		var n:int=values[i]
		var lit:=n>6-count
		var obj:=put("lights",positions[i],102,2,n,{"lit":lit})
		if not lit:
			pad(i,positions[i],TAP,157,107,obj)
			if n==6-count:offer(i,-1,[count+1],"pop")
	tagged("engine",Vector2(423+count*65,389),156,"engine")
