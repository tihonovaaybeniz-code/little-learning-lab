extends "res://math/tales/leaf.gd"
## 苹果果园、兔兔野餐、彩虹工坊和巨人花园。低龄页先拿看得见的实物，再尝试为朋友配对。
const GUESTS:=[Vector2(307,252),Vector2(529,252),Vector2(882,252)]
const FRUIT:=[Vector2(273,285),Vector2(385,241),Vector2(479,305)]
const FOOD:=[Vector2(391,432),Vector2(541,432),Vector2(787,432)]
const CART:=Vector2(878,355)
const BASKET:=Vector2(865,367)

func initial() -> Array:
	match w:
		0:return [-1,-1,-1] if q==2 else []
		1:return [-1,-1,-1,-1] if q!=1 else [-1,-1,-1]
		2:return [-1,-1,-1,-1]
	return [0]

func layout() -> void:
	match w:
		0:_orchard()
		1:_picnic()
		2:_windows()
		3:_flowers()

func _orchard() -> void:
	if q==2:
		_place_at_table(false)
		return
	complete=v.size()==(3 if q==0 else 2)
	var dest:=BASKET if q==0 else CART
	if q==0:
		ground(Vector2(414,464),466)
		put("oak",Vector2(378,322),296)
		for j in 2:
			tile(Vector2(558+j*10,443-j*30),Vector2(126-j*24,27),WOOD,8,4,PALE,2)
		friend("rabbit",Vector2(571,360),108,complete)
		ground(BASKET+Vector2(0,95),380)
		put("basket_back",BASKET,292)
		for i in 3:hole(BASKET+Vector2((i-1)*81,-9),74,WOOD)
	else:
		ground(Vector2(376,454),401)
		put("basket_back",Vector2(376,359),365)
		ground(CART+Vector2(0,104),440)
		put("cart",CART,302)
		for i in 2:hole(CART+Vector2((i-.5)*104,-28),92,BLUE)
		if complete:friend("hedgehog",Vector2(552,418),96,true)
	pad(50,dest-Vector2(0,16),DROP,321,171)
	for i in 3:
		var p:Vector2=FRUIT[i] if q==0 else Vector2(267+109*i,345)
		var j:=v.find(i)
		if j>=0:p=dest+(Vector2((j-1)*81,-9) if q==0 else Vector2((j-.5)*104,-28))
		elif complete:p=Vector2(553,360)
		var obj:=tagged("apple",p,84 if q==0 else 98,"fruit"+str(i),0 if i!=2 else 1)
		if j<0 and not complete:ship_to(i,obj,50,add(i),"basket",true,101)
	if q==0:put("basket_front",BASKET,292)
	else:
		put("basket_front",Vector2(376,359),365)
		put("cart_lip",CART,302)

func _picnic() -> void:
	if q==1:
		_place_at_table(true)
		return
	if q==0:
		complete=v.count(-1)==1
		tile(Vector2(585,309),Vector2(745,39),WOOD,15,6,PALE,3)
		for x in [257,914]:tile(Vector2(x,346),Vector2(40,57),WOOD,8,3,PALE)
		for i in 3:
			var p:Vector2=GUESTS[i]
			var j:=v.find(i)
			if j>=0:tagged("mat",p+Vector2(0,44),103,"leaf"+str(j),j)
			friend(FRIENDS[i],p-Vector2(0,9),104,j>=0)
			if j<0:
				pad(40+i,p+Vector2(0,14),DROP,164,148)
				for k in 4:
					if v[k]<0:offer(k,40+i,edit(k,i),"cloth")
		put("wind",Vector2(1032,285),113)
		for j in 4:
			if v[j]>=0:continue
			var p:=Vector2([265,462,794,986][j],435) if not complete else Vector2(951,225)
			var obj:=tagged("mat",p,111,"leaf"+str(j),j)
			pad(j,p,PICK,129,94,obj)
		return
	complete=not v.has(-1)
	oval(Vector2(638,324),456,54,Color("#7bb287"))
	oval(Vector2(638,317),456,53,Color("#b0d58c"))
	line(Vector2(217,318),Vector2(1055,318),Color("#80b577"),6)
	for i in 4:
		var p:=Vector2([270,473,797,1004][i],311)
		var j:=v.find(i)
		if i<3:friend(FRIENDS[i],p-Vector2(0,84),86,j>=0)
		else:put("wind",p-Vector2(0,85),101)
		plate(p,150,87,[PINK,BLUE,MINT,PLUM][i])
		put("badge",p,48,i,i)
		if j<0:pad(40+i,p,DROP,154,99)
		else:tagged("cup",p-Vector2(0,19),95,"cup"+str(j),i,i)
	for j in 4:
		if v[j]>=0:continue
		var i:int=[1,3,0,2][j]
		var p:=Vector2([277,467,794,987][j],434)
		shadow(p+Vector2(0,39),101)
		var obj:=tagged("cup",p,105,"cup"+str(j),i,i)
		pad(j,p,PICK,124,103,obj)
		offer(j,40+i,edit(j,i),"tidy")

func _place_at_table(snack:bool) -> void:
	complete=not v.has(-1)
	var table:=Vector2(616,332)
	tile(table,Vector2(837,62),Color("#f89a7b"),24,7,PAPER,4)
	thread(table+Vector2(-395,20),table+Vector2(395,20),PAPER,3)
	var items:=["cookie","bread","carrot"] if snack else ["apple","apple","apple"]
	var wishes:=[2,1,0]
	for i in 3:
		var p:Vector2=GUESTS[i]
		var placed:=v.find(i)
		friend(FRIENDS[i],p+Vector2(0,14) if placed>=0 and not snack else p,110,placed>=0,"nose"+str(i))
		var dish:=p+Vector2(0,70)
		plate(dish,145,62,[MINT,BLUE,PINK][i])
		if placed>=0:
			tagged(items[placed],dish-Vector2(0,14),76,"snack"+str(placed))
		else:
			pad(40+i,p+Vector2(0,23),DROP,177,165)
			if snack:
				var bubble:=p+Vector2(77,-31)
				disk(bubble+Vector2(-27,26),9,PALE)
				disk(bubble,41,WOOD)
				disk(bubble,38,PAPER)
				put(items[wishes[i]],bubble,63)
			for j in 3:
				if v[j]<0 and (not snack or j==wishes[i]):
					offer(j,40+i,edit(j,i),"basket")
	for j in 3:
		plate(FOOD[j]+Vector2(0,23),120,43,WOOD)
		if v[j]<0:
			var obj:=tagged(items[j],FOOD[j],94,"snack"+str(j))
			pad(j,FOOD[j],PICK,118,108,obj)

## 色块同时有凸起的条纹或圆点。圆方分类时不看纹样，花纹分类时不看外形。
func _windows() -> void:
	complete=not v.has(-1)
	var source_pos:=[Vector2(267,253),Vector2(464,253),Vector2(267,414),Vector2(464,414)]
	var tiles:=[3,0,1,2]
	for i in 2:
		shelf(Vector2(371,311+i*161),372)
	if q<2:
		for k in 2:
			var p:=Vector2(775+201*k,320)
			tile(p,Vector2(174,261),Color("#986444"),80,7,PALE,4)
			tile(p,Vector2(148,236),Color("#f6d795"),72,3,DARK_WOOD,5)
			for j in 2:
				var cell:=p+Vector2(0,(j-.5)*108)
				var present:=[]
				for m in 4:
					if v[m]==k:present.append(m)
				if present.size()>j:
					var idx:int=present[j]
					tagged("glass",cell,97,"glass"+str(idx),0,tiles[idx])
				else:
					put("glass_hint",cell,89,0,k,{"texture":q==1})
			if v.count(k)<2:pad(40+k,p,DROP,172,250)
		shelf(Vector2(875,456),406)
		if complete:
			for i in 4:
				put("glass",Vector2(742+i*90,482),39,0,tiles[i])
	else:
		for j in 4:
			var cell:=Vector2(880+(-86 if j%2==0 else 86),319+(-70 if j<2 else 70))
			var index:=v.find(j)
			disk(cell,72,DARK_WOOD)
			disk(cell,65,Color("#f6d393"))
			if index<0:
				put("glass",cell,106,0,j,{"ghost":true})
				pad(40+j,cell,DROP,136,133)
			else:tagged("glass",cell,115,"glass"+str(index),0,j)
		oval(Vector2(880,320),24,103,PLUM)
		for a in [-1,1]:line(Vector2(880,244),Vector2(880+32*a,193),DARK,5)
		put("sun",Vector2(880,244),71)
	for i in 4:
		if v[i]>=0:continue
		var p:Vector2=source_pos[i]
		var key:int=tiles[i]
		var dest:int=key/2 if q==0 else key%2 if q==1 else key
		var obj:=tagged("glass",p,122,"glass"+str(i),0,key)
		pad(i,p,PICK,141,131,obj)
		offer(i,40+dest,edit(i,dest),"snap")
	if complete:
		var kitty:=Vector2(373,370)
		friend("cat",kitty,157,true)
		if q==1:
			for a in [-1,1]:
				for j in 3:line(kitty+Vector2(46*a,7+j*10),kitty+Vector2(95*a,j*17),BLUE,4)
		if q==2:put("wing",kitty+Vector2(83,39),85,4,0,{"sway":true})

func _flowers() -> void:
	var done:int=v[0]
	complete=done==4
	var ranks:=[2,3,1,4] if q==0 else [3,1,4,2]
	var xs:=[258,473,795,1002]
	var required:=4-done if q==1 else done+1
	if q==0:
		ground(Vector2(634,464),903)
		line(Vector2(198,449),Vector2(1084,449),MOSS,7)
		put("sun",Vector2(861,211),79)
		tile(Vector2(685,377),Vector2(87,134),Color("#edaf6e"),12,5,DARK_WOOD,3)
		put("roof",Vector2(685,297),109,2)
		for j in 2:
			tile(Vector2(685,347+56*j),Vector2(39,41),PALE,16,2,WOOD,3)
		# 已选的花按高度移到左边组成台阶，余下各花仍共用同一条地面线。
		var order:=[]
		for j in done:order.append(j+1)
		for n in ranks:
			if n>done:order.append(n)
		for i in 4:
			var n:int=order[i]
			var p:=Vector2(xs[i],449-n*52)
			line(p,Vector2(p.x,449),Color("#459570"),10)
			put("leaf",p+Vector2(18,29),52,3)
			var item:=tagged("flower",p,71,"flower"+str(n),[0,1,4,5][n-1])
			if n<=done:
				if n==done:tagged("ladybug",p-Vector2(30,32),54,"bug")
			else:
				pad(i,p+Vector2(0,n*26-11),TAP,121,n*52+47,item)
				if n==required:offer(i,-1,[done+1],"wing")
		if done==0:tagged("ladybug",Vector2(196,425),57,"bug")
	elif q==1:
		ground(Vector2(636,457),904)
		for i in 4:
			var n:int=ranks[i]
			var d:=53+n*30
			var p:=Vector2(xs[i],441-d*.45)
			var open:=n>required
			var obj:=put("mushroom" if open else "folded",p,d,[1,5,0,4][i])
			if open:
				put("drop",p-Vector2(0,d*.47+13),43,1)
				put("ladybug",p+Vector2(d*.36,d*.24),45)
			else:
				pad(i,p,TAP,maxi(d,108),maxi(d,108),obj)
				if n==required:offer(i,-1,[done+1],"splash")
			for j in 3:
				var dpos:=Vector2(p.x+36*(j-1),193+j%2*34)
				line(dpos,dpos+Vector2(-10,20),BLUE.lightened(.3),5)
	else:
		ground(Vector2(636,467),907)
		for i in 4:
			var n:int=ranks[i]
			var p:=Vector2(xs[i],271)
			var open:=n<=done
			put("basket_back",p,193)
			if not open:
				for j in n:put("drop",p+Vector2((j-(n-1)*.5)*40,-10),48)
			put("basket_front",p,193)
			line(Vector2(p.x,455),Vector2(p.x,400),MOSS,9)
			put("leaf",Vector2(p.x-18,425),54,3)
			if open:put("flower",Vector2(p.x,391),88,2)
			else:
				put("bud",Vector2(p.x,389),53)
				pad(i,p,TAP,184,151)
				if n==required:offer(i,-1,[done+1],"pour")
		put("ladybug",Vector2(556,411),52)
