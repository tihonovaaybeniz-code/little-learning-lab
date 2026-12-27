extends "res://math/tales/leaf.gd"
## 阳光钟楼、分享餐厅、天气电台和旅行营地。
const DIAL:=Vector2(385,337)
const RIM:=124.0
const TIMES:=[660,690,750]
const ROUND:=Vector2(386,337)
const EDGE:=134.0
const WEATHER:=[0,2,0,1,0,0,2]
const SUNNY:=0
const RAIN:=2
const COL:=[245,388,531]
const WEEK:=[Vector2(746,229),Vector2(882,229),Vector2(1018,229),
	Vector2(746,333),Vector2(882,333),Vector2(1018,333),Vector2(882,437)]

func initial() -> Array:
	match w:
		20:return [[540],[660],[690]][q].duplicate()
		21:return [0,0,0,0] if q==2 else [-1]
		22:return [0,0,0,0,0,0,0] if q==0 else [0] if q==1 else [0,0,0,0]
	return [-1,-1,-1] if q==0 else [] if q==1 else [0,0,0]

func layout() -> void:
	match w:
		20:_time()
		21:_share()
		22:_report()
		23:_camp()

static func direction(minutes:float,period:float) -> Vector2:
	return Vector2.from_angle(TAU*minutes/period-PI*.5)

func _time() -> void:
	var minutes:int=v[0]
	complete=minutes==TIMES[q]
	tagged("clock",DIAL,320,"dial",1,minutes,{"hour_only":q==0})
	if q<2:
		# 先拨短针，再拨长针。可以从表针抓起，也可以点外圈的刻度。
		hand={"center":DIAL,"grip":70,"hour_only":q==0}
		var needle:=direction(minutes,720 if q==0 else 60)
		var tip:=DIAL+needle*(70 if q==0 else 91)
		pad(70,tip,PICK,58)
		for index in 12:
			var p:=DIAL+direction(index,12)*RIM
			var value:int=(12 if index==0 else index)*60 if q==0 else 660+index*5
			pad(index,p,TAP|DROP,60)
			if value!=minutes:
				offer(index,-1,[value],"door",value==TIMES[q])
				offer(70,index,[value],"door")
	else:
		# 转圈需要连续顺时针绕过钟面。为动作不够精细的孩子保留一键走足一整圈。
		circular={"center":DIAL,"radius":162.0,"code":code(70)}
		pad(70,DIAL+Vector2(0,92),PICK|TAP,86)
		button(30,Vector2(755,389),"time_arrow",137,3)
		offer(70,-1,[750],"door")
		offer(30,-1,[750],"door",true)
	var cabin:=Vector2(951,324)
	ground(Vector2(954,460),288)
	tile(cabin+Vector2(0,30),Vector2(190,189),WOOD,18,7,PALE,5)
	put("roof",cabin-Vector2(0,75),251,0)
	arc(cabin+Vector2(0,7),57,PI,TAU,DARK_WOOD,12)
	tile(cabin+Vector2(0,36),Vector2(118,109),DARK_WOOD,14,0,DARK_WOOD,1)
	if q!=0 or complete:
		put("bird",cabin+Vector2(0,21),113,2,0,{"sway":true})
	else:
		tile(cabin+Vector2(0,23),Vector2(114,137),PINK,19,6,DARK_WOOD,3)
		line(cabin+Vector2(0,-36),cabin+Vector2(0,89),PALE,4)
		for x in [-14,14]:disk(cabin+Vector2(x,36),6,GOLD)
	if (q==1 and complete) or q==2:
		put("bell",cabin+Vector2(60,43),74,2,0,{"sway":true})
	var label:Vector2=Vector2(728 if q<2 else 729,239)
	tile(label,Vector2(175,81),BLUE,26,7,PAPER,4)
	text(["11:00","11:30","+1 小时"][q],label,38,PAPER,158)
	if q==0:put("sun",Vector2(729,374),124)
	elif q==1:put("bell",Vector2(729,374),124)
	if complete:put("bow",Vector2(953,431),85,0)

static func edge(i:int) -> Vector2:
	return ROUND+Vector2.from_angle(i*PI*.25)*EDGE

func _share() -> void:
	if q==2:
		feast(["rabbit","bear","cat","hedgehog"],[Vector2(268,311),Vector2(482,311),Vector2(799,311),Vector2(1003,311)],"slice",8,Vector2(636,437))
		return
	var count:=2 if q==0 else 4
	cutting={"center":ROUND,"radius":EDGE}
	complete=v[0]>=0
	disk(ROUND+Vector2(0,5),151,Color("#b8704d"))
	disk(ROUND,151,PALE)
	disk(ROUND,116,Color("#e7ae72"))
	if not complete:put("pie",ROUND,227)
	if q==1 or complete:
		var first:int=0 if q==1 else v[0]
		line(edge(first),edge(first+4),DARK,7)
		line(edge(first),edge(first+4),PAPER,3)
	if q==1 and complete:
		line(edge(2),edge(6),DARK,7)
		line(edge(2),edge(6),PAPER,3)
	for i in 8:
		var p:=edge(i)
		disk(p,17,DARK_WOOD)
		disk(p-Vector2(0,2),14,BLUE if not complete else MINT)
		disk(p-Vector2(3,5),4,PAPER)
		if not complete:
			pad(i,p,PICK|DROP,70)
			if q==0 or i%4==2:
				offer(i,(i+4)%8,[i%4],"snip")
	disk(ROUND,13,DARK_WOOD)
	disk(ROUND,9,GOLD)
	for i in count:
		var p:=Vector2(768+i%2*225,339 if q==0 else 282+155*floori(i/2.0))
		friend(["rabbit","cat","bear","hedgehog"][i],p-Vector2(0,69),95 if q==0 else 80,complete)
		plate(p,162,80,[MINT,PLUM,PINK,BLUE][i])
		if complete:
			var angle:float=v[0]*PI*.25+PI*i if q==0 else PI*.5*i
			put("portion",p-Vector2(0,10),105,0,count,{"angle":angle})
	if q==0 and complete:put("bow",Vector2(873,441),85,0)


func _report() -> void:
	var clear:=WEATHER.count(SUNNY)
	var rainy:=WEATHER.count(RAIN)
	if q==0:complete=total(v)==7
	elif q==1:complete=v[0]==1
	else:complete=v==[0,0,1,1]
	var row_height:=56
	var base:=416
	var active:=[0,1,2] if q!=2 else [0,2]
	line(Vector2(188,base),Vector2(591,base),DARK_WOOD,8)
	for kind in active:
		var x:int=COL[kind] if q!=2 else 259 if kind==SUNNY else 509
		var amount:=0
		put("weather",Vector2(x,462),70,1,kind)
		for i in WEATHER.size():
			if WEATHER[i]!=kind or (q==0 and not v[i]):continue
			var p:=Vector2(x,base-(amount+.5)*row_height)
			var lit:bool=q==2 and kind==SUNNY and v[amount]>0
			tile(p,Vector2(103,row_height-3),GOLD if lit else Color("#d9f2f1"),12,2,WOOD if lit else BLUE,2)
			tagged("weather",p,48,"day"+str(i),1,kind)
			if q==2 and kind==SUNNY:
				pad(40+amount,p,TAP,113,row_height)
				offer(40+amount,-1,edit(amount,1-v[amount]),"pop",(amount>=rainy)!=(v[amount]>0))
				if amount<rainy:thread(p+Vector2(62,0),p+Vector2(191,0),Color("#358d9f"),3,12)
			amount+=1
		if q==0:
			pad(40+kind,Vector2(x,340),DROP,122,310)
		if q==1:
			pad(40+kind,Vector2(x,340),TAP,122,310)
			if WEATHER.count(kind)==clear:offer(40+kind,-1,[1],"door")
	if q==0:
		for i in WEATHER.size():
			var p:Vector2=WEEK[i]
			if v[i]>0:
				oval(p,36,12,FOG)
				continue
			tile(p,Vector2(102,83),PALE,20,4,WOOD,2)
			var obj:=tagged("weather",p,77,"day"+str(i),1,WEATHER[i])
			pad(i,p,PICK,114,91,obj)
			offer(i,40+WEATHER[i],edit(i,1),"stamp")
	else:
		var station:=Vector2(899,357)
		put("radio",station,275,1,0,{"lit":complete})
		friend("bear",Vector2(808,254),136,complete)
		if q==1:
			if complete:put("sun",Vector2(1014,233),108)
		else:
			for i in clear-rainy:
				put("lamp",Vector2(746+307*i,440),77,2,0,{"lit":v[i+rainy]==1})


func _camp() -> void:
	if q==0:
		for x in [209,1055]:
			tile(Vector2(x,345),Vector2(52,240),WOOD,14,5,DARK_WOOD,3)
			put("flag",Vector2(x+19,203),68,4)
		var coords:=[]
		for i in 9:
			var p:=Vector2([237,329,421,513,599,693,786,875,967][i],279-65*sin(PI*i/8.0))
			if not coords.is_empty():line(coords.back(),p,DARK_WOOD,7)
			coords.append(p)
		pattern(coords,[0,1,1,0,1,1,0,1,1],[3,5,7],[Vector2(365,418),Vector2(906,418)],["moon","star"],true)
		put("bell",Vector2(738,325),82,2,0,{"sway":complete})
		friend("person_star",Vector2(537,410),125,complete)
	elif q==1:
		puddle(Vector2(641,345),904,44)
		for x in [285,999]:
			ground(Vector2(x,302),213)
		bridge(6,[1,2,3],Vector2(397,303),81,[Vector2(270,439),Vector2(506,439),Vector2(917,439)])
		friend("rabbit",Vector2(941 if complete else 241,237),100,complete,"rabbit")
		friend("hedgehog",Vector2(1040 if complete else 346,237),100,complete,"hedgehog")
		tagged("apple",Vector2(983 if complete else 296,254),64,"apple")
		friend("person_star",Vector2(735,228),112,complete)
		put("fish",Vector2(770,366),63,0)
	else:
		feast(["rabbit","hedgehog","person_star"],[Vector2(304,317),Vector2(533,317),Vector2(887,317)],"apple",6,Vector2(638,441))
		if complete:
			put("star",Vector2(769,220),65)
			put("moon",Vector2(1012,220),72)
