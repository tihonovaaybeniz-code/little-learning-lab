extends "res://math/coach/kit.gd"
## 测量、航路和分配教具。托盘上的数量、钟针角度和水面均取自判定所用的量。
func make(b:B,l:L) -> void:
	start(b)
	shade(at(640,500),387,53,.29)
	face_plane()
	match b.world:
		B.SUB:_diver(b,l)
		B.COIN:_bakery(b)
		B.FERRY,B.CAMP:_map(b,l)
		B.POST:_postal(b,l)
		B.TAPE:_ribbon(b,l)
		B.BLOCKS:_lift(b,l)
		B.WHALE:_spout(b)
		B.WEIGH:_seesaw(b,l)
		B.CLOCK:_cuckoo(b,l)
		B.SHARE:_picnic(b,l)
		B.WEATHER:_drums(b,l)
	end()

func _diver(b:B,l:L) -> void:
	action="dive"
	target_count(b.goal)
	var h:=125 if b.cells.size()>5 else 88
	var y:=l.mid.y
	rod(q(328,y-57),q(328,y-168),17,PEACOCK,true)
	rod(q(328,y-168),q(367,y-168),17,PEACOCK,true)
	chip(q(640,y),390,h,24,HONEY)
	chip(q(640,y-5,25),377,h-13,11,GOLD)
	rod(q(248,y-53),q(248,y+53),14,PEACOCK,true)
	for i in l.slots.size():
		var here:=p(l.slots[i],43)
		plate_coin(here,53,6,PEACOCK)
		plate_coin(here+v(0,0,8),45,6,STEEL)
		if b.cells[i]:
			joint(i,here,"shine")
			token(B.SUB,0,here+v(0,0,15),46)
			fixed()
	if b.finished():
		# 放走后不再补画装饰泡泡，留下零个时也能直接核对。
		joint(-14,q(324,y-168),"rock")
		rod(q(328,y-136),q(269,y-136),6,PEACOCK,true)
		triangle(q(268,y-137,18),23,tint,3)
		fixed()

func _bakery(b:B) -> void:
	chip(q(640,317),351,178,29,tint)
	chip(q(640,219,33),306,56,14,PEARL)
	# 价签在投币口旁，下面的积木条用一格一元显示累计的钱数。
	cap(q(454,216,58),45,HONEY)
	plate_coin(q(454,216,65),36,5,LEMON)
	mark(b.goal,q(454,216,74),43)
	rod(q(539,214,52),q(639,214,52),9,PLANK,true)
	for s in [-1,1]:rod(q(638,214,52),q(615,214+s*17,52),8,PLANK,true)
	chip(q(782,216,54),88,32,16,STEEL)
	chip(q(782,216,76),61,11,10,RUBBER)
	var unit_width:=minf(75,592.0/b.goal)
	var left:=640-unit_width*b.goal*.5
	chip(q(640,324,33),307,36,12,PEACOCK)
	for i in b.goal:
		chip(q(left+(i+.5)*unit_width,324,52),unit_width*.46,25,8,LEMON if i<b.value else STEEL)
	var sum:=0
	for amount in b.marks:
		var mid:float=left+(sum+amount*.5)*unit_width
		rod(q(mid-(amount*unit_width-15)*.5,302,65),q(mid+(amount*unit_width-15)*.5,302,65),4,HONEY,true)
		sum+=amount
	chip(q(640,422,31),247,50,15,RUBBER)
	if not b.finished():
		for i in b.marks.size():coin(q(640+(i-(b.marks.size()-1)*.5)*47,423,54),b.marks[i],21)
	else:
		joint(0,q(640,422),"shine")
		for i in 3:token(B.COIN,0,q(546+i*94,422,60),43)
		fixed()

func _map(b:B,l:L) -> void:
	var camping:=b.world==B.CAMP
	action="boat" if not camping else "rescue"
	chip(q(640,328),378,183,18,LEAF if camping else PEACOCK)
	for i in l.slots.size():
		var here:=p(l.slots[i],25)
		chip(here,85,51,10,BISCUIT if camping else SKY)
		if b.cells[i]:
			egg(here+v(-11,-6,15),41,34,19,STEEL)
			egg(here+v(20,-16,21),33,25,16,0x647483)
			egg(here+v(-22,11,33),16,6,3,0xb5cfcb,roll(.38))
		elif i==b.goal:
			var hut:=here+v(0,0,21)
			if camping:
				triangle(hut,54,tint,0)
				triangle(hut+v(0,-10,17),26,RUBBER,0)
			else:
				cone(hut,27,41,22,PEARL)
				disk(hut,18,7,17,CHERRY)
				token(B.OVEN,0,hut+v(0,35,20),17)
			if b.finished():star(hut+v(52,28,20),18,LEMON,Basis.IDENTITY,1)
		elif i!=b.value:
			if camping:
				for s in [-1,1]:egg(here+v(s*9,s*7,14),6,9,2,PLANK,roll(-.45))
			else:
				for s in [-1,1]:egg(here+v(s*12,s*6,14),14,3,2,0xd9fbfe)
	var mid:=p(l.slots[b.value],72)
	joint(b.value,mid,"rock")
	if camping:
		chip(mid,52,21,11,tint)
		chip(mid+v(19,17),29,20,14,GOLD)
		for s in [-1,1]:wheel(mid+v(31*s,-22,18),18,b.look)
	else:
		rod(mid-v(42,16),mid+v(42,-16),13,tint,true)
		rod(mid+v(0,-7),mid+v(0,35),5,NUT)
		triangle(mid+v(4,18,10),24,PEARL,1)
	fixed()

func _postal(b:B,l:L) -> void:
	var card:=q(319,329)
	chip(card,110,88,17,BISCUIT)
	for s in [-1,1]:rod(card+v(s*88,62,22),card+v(0,-8,23),5,PLANK,true)
	cap(card+v(0,0,23),57,PEARL)
	if b.finished():badge(1,card+v(0,0,35),43)
	else:jewel(b.aim[b.value],card+v(0,0,40),43,true)
	for i in 3:
		var top:=q(l.slots[i].x,170)
		cap(top,38,PEARL)
		plate_coin(top+v(0,0,10),30,6,HUES[b.marks[i]])
		var side:=q(503,l.slots[i*3].y)
		cap(side,38,PEARL)
		match i:
			0:plate_coin(side+v(0,0,12),27,5,PEACOCK)
			1:chip(side+v(0,0,10),24,24,6,PEACOCK)
			2:star(side+v(0,0,11),30,PEACOCK,Basis.IDENTITY)
	for i in l.slots.size():
		var here:=p(l.slots[i])
		chip(here,64,45,12,PEARL)
		var color:int=HUES[b.marks[i%3]]
		rod(here+v(0,37,16),here+v(0,27,16),4,color,true)
		rod(here+v(-56,0,16),here+v(-43,0,16),4,STEEL,true)
		if b.cells[i]>=0:
			joint(i,here,"press")
			jewel(b.cells[i],here+v(0,0,24),32,true)
			fixed()
		else:plate_coin(here+v(0,0,15),9,2,BISCUIT)

func _ribbon(b:B,l:L) -> void:
	var start_x:float=l.slots[0].x
	var count:=b.goal-b.anchor
	chip(q(640,414),398,57,18,PLANK)
	for i in l.slots.size():
		var x:float=l.slots[i].x
		rod(q(x,386,27),q(x,408,27),3,NUT,true)
		mark(i,q(x,438,26),29)
	for i in count:
		var x:=start_x+(i+.5)*l.spacing
		chip(q(x,223),l.spacing*.475,42,13,tint)
		badge(i%2,q(x,223,25),24)
	for i in range(b.anchor,l.slots.size()-1):
		var x:=start_x+(i+.5)*l.spacing
		chip(q(x,336),l.spacing*.477,37,13,AQUA if not b.finished() or i<b.goal else STEEL)
		rod(q(x-18,336,17),q(x+18,336,17),3,MILK,true)
	var edge:float=l.slots[b.anchor].x
	rod(q(edge,286,31),q(edge,382,31),7,GOLD,true)
	var here:=q(l.slots[b.value].x,326,48)
	joint(b.value,here,"press")
	for s in [-1,1]:
		rod(here+v(20*s,47),here+v(-15*s,-34),7,STEEL,true)
		hoop(here+v(22*s,-44,10),19,24,CHERRY,Basis.IDENTITY)
	rivet(here+v(0,0,10),9)
	fixed()

func _lift(b:B,l:L) -> void:
	var floor_y:=462.0
	var step:=53.0
	var level:=floor_y-b.goal*step
	rod(q(272,level,-14),q(1008,level,-14),7,GOLD,true)
	for i in l.slots.size():
		var x:float=l.slots[i].x
		chip(q(x,floor_y+14),99,15,12,RUBBER)
		for j in 5:
			var here:=q(x,floor_y-step*(j+.5))
			if j>=b.cells[i]:
				if j<b.goal:
					chip(here,76,22,8,PEARL)
					plate_coin(here+v(0,0,11),10,4,STEEL)
				continue
			if j==b.cells[i]-1:joint(i,here,"press")
			chip(here,81,23,17,[AQUA,BISCUIT,tint][i])
			rivet(here+v(-54,0,19))
			rivet(here+v(54,0,19))
			if j==b.cells[i]-1:fixed()
	if b.finished():
		chip(q(640,level-12),346,13,10,PEACOCK)
		for s in [-1,1]:rod(q(640+s*326,level-25),q(640,177),16,tint,true)
		star(q(640,177,23),35,GOLD,Basis.IDENTITY)

func _spout(b:B) -> void:
	var mid:=q(466,362)
	egg(mid,175,107,53,OCEAN)
	egg(mid+v(0,-46,33),127,60,34,PEARL)
	face(mid+v(-40,0,65),104,true)
	for s in [-1,1]:egg(mid+v(-154+s*34,75),30,61,22,AQUA,roll(-s*.64))
	egg(mid+v(66,-37,69),49,26,16,AQUA,roll(-.44))
	egg(mid+v(0,99,15),27,12,10,PEACOCK)
	if b.finished():
		for i in 5:
			var tip:=mid+v((i-2)*36,143+(2-absi(i-2))*18,16)
			joint(-12-i,tip,"jet",i*2)
			token(B.WHALE,0,tip,20)
			fixed()
	# 每一份所占的截面面积不变，宽瓶每份的高度相应缩短。
	var width:=144.0 if b.second else 108.0
	var step:=3960.0/width
	var foot:=468.0
	var height:=step*8
	chip(q(819,foot-height*.5),width+14,height*.5+14,15,PEACOCK)
	chip(q(819,foot-height*.5,18),width,height*.5,9,PEARL)
	if b.value>0:
		joint(0,q(819,foot),"shine")
		chip(q(819,foot-b.value*step*.5,30),width-2,step*b.value*.5,4,SKY)
		fixed()
	for i in 9:
		var y:=foot-step*i
		rod(q(819-width+3,y,41),q(819-width+31,y,41),3,STEEL,true)
		if i==b.goal:rod(q(819-width-17,y,45),q(819+width+17,y,45),6,GOLD,true)

func _seesaw(b:B,l:L) -> void:
	var sign_dir:=-1 if b.second else 1
	var diff:float=280-l.slots[0].y
	var bear:=q(640-sign_dir*217,280+diff)
	var tray:=p(l.slots[0])
	var a:=bear-v(0,78)
	var z:=tray-v(0,78)
	cone(q(640,417,-21),73,68,47,PLANK)
	rod(a,z,15,NUT,true)
	rivet((a+z)*.5+v(0,0,21),24)
	for loc in [a,z]:chip(loc+v(0,0,8),127,12,15,GOLD)
	joint(-13,bear,"rock")
	for s in [-1,1]:bead(bear+v(46*s,48),22,BROWN)
	egg(bear,71,65,43,TOAST)
	face(bear+v(0,8,44),56,true)
	cap(bear+v(0,-35,58),22,PEARL)
	mark(b.goal,bear+v(0,-35,67),31)
	fixed()
	if b.marks.is_empty():recess(tray-v(0,21),39)
	else:
		joint(0,tray,"press")
		for i in b.marks.size():
			var n:int=b.marks[i]
			var cols:=mini(4,b.marks.size()-i/4*4)
			weight(tray+v((i%4-(cols-1)*.5)*59,-36+i/4*55,22),n,25)
		fixed()

func _clockface(when:int,mid:Vector3,r:float,large:bool) -> void:
	cap(mid,r,PEACOCK)
	plate_coin(mid+v(0,0,7),r*.94,6,GOLD)
	plate_coin(mid+v(0,0,15),r*.88,5,PEARL)
	for i in 12:
		var dir:=roll(-i*TAU/12).y
		mark(12 if i==0 else i,mid+dir*r*.746+v(0,0,23),27 if large else 21)
	for hand in 2:
		var length:=r*(.378 if hand==0 else .625)
		var dir:=roll(-TAU*when/24.0 if hand==0 else -PI*float(when%2)).y
		var center:=mid+v(0,0,24+hand*9)
		if large:joint(0,center,"hour" if hand==0 else "minute")
		rod(center,center+dir*length,r*(.049 if hand==0 else .031),CHERRY if hand==0 else OCEAN,true)
		if large:fixed()
	bead(mid+v(0,0,46),r*.079,PEACOCK)

func _cuckoo(b:B,l:L) -> void:
	var here:=p(l.slots[0])
	_clockface(b.goal,q(403,318),127,false)
	_clockface(b.value,here,177,true)
	for s in [-1,1]:rod(here+v(72*s,-134,-4),here+v(92*s,-169,-4),14,NUT,true)
	var bird:=q(563,236)
	if b.finished():
		joint(-16,bird,"up")
		egg(bird,40,42,30,GOLD)
		egg(bird+v(-26,-8,26),22,14,12,CHERRY)
		bead(bird+v(11,14,30),5,RUBBER)
		cone(bird+v(41,3,18),10,18,8,HONEY,roll(-PI*.5))
		fixed()

func _picnic(b:B,l:L) -> void:
	if b.stock>0:
		chip(q(640,173),b.stock*27+20,42,11,PEARL)
		supply(B.SHARE,b.stock,q(640,172,20),54,25,9)
	egg(q(640,397,-35),442,108,41,PEACOCK)
	for i in l.slots.size():
		var mid:=p(l.slots[i],19)
		joint(i,mid,"spin")
		cap(mid,97,PEARL,9)
		plate_coin(mid+v(0,0,10),86,5,[AQUA,GOLD,PINK,LILAC][i])
		plate_coin(mid+v(0,0,15),74,4,MILK)
		for n in b.cells[i]:
			var off:=roll(TAU*n/b.unit+PI*.5).y*37
			token(B.SHARE,0,mid+off+v(0,0,31),28)
		fixed()

func _drums(b:B,l:L) -> void:
	for i in 2:
		var x:float=l.slots[i].x
		var n:int=b.cells[i]
		var high:=462-n*57
		chip(q(x,463),123,16,13,NUT)
		chip(q(x,462-n*28.5),93,n*28.5,19,PLANK if i==0 else OCEAN)
		for j in n:
			var here:=q(x,434-j*57,24)
			chip(here,79,25,11,PEARL)
			if j<b.marks[i]:token(B.WEATHER,i,here+v(0,0,17),24)
			else:
				cap(here+v(0,0,18),20,GOLD)
				rivet(here+v(0,0,28),10)
		joint(i,q(x,high),"drum",PI*i)
		chip(q(x,high,3),112,10,11,PEACOCK)
		var side:=-1 if i==0 else 1
		rod(q(x+side*37,high-32),q(x+side*121,high-56),6,NUT,true)
		bead(q(x+side*29,high-27),17,tint)
		fixed()
