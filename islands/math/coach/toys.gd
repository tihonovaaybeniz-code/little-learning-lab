extends "res://math/coach/kit.gd"
## 前十二岛的装配台。上色、轴心、可拿起的零件和实际落点共用当前一件玩具的数据。
func make(b:B,l:L) -> void:
	start(b)
	shade(at(640,501),394,54,.28)
	face_plane()
	match b.world:
		B.CART,B.CAMP:_cart(b,l)
		B.HARES:_rabbits(b,l)
		B.LOCK:_rainbow(b,l)
		B.BELLS:_bells(b,l)
		B.GLOW:_pond(b,l)
		B.GATE:_gate(b,l)
		B.PATTERN:_printer(b,l)
		B.TRAIN:_train(b,l)
		B.CRANE:_crane(b,l)
		B.ACORN:_squirrels(b,l)
		B.MIRROR:_butterfly(b,l)
		B.OVEN:_oven(b)
	end()

func _cart(b:B,l:L) -> void:
	action="car"
	var half:float=(l.slots.size()-1)*l.spacing*.5+88
	var sign_dir:=-1 if b.second else 1
	var head:=640.0+(half-92)*sign_dir
	var bed:=640-92*sign_dir
	var cargo:=b.cells.size()
	var frame:=PINE if b.world==B.CAMP else tint
	chip(q(640,377),half,43,17,RUBBER)
	chip(q(head,296),90,92,29,frame)
	chip(q(head,255,31),67,42,13,PEARL)
	chip(q(head,254,45),57,34,5,SKY)
	egg(q(head-20,243,54),20,4,3,WHITE,roll(.49))
	rod(q(head,219,51),q(head,290,51),5,PEARL)
	chip(q(head,192,12),99,16,17,GOLD)
	plate_coin(q(head+sign_dir*66,316,46),14,8,LEMON,.95)
	if b.world==B.CAMP:
		for s in [-1,1]:rod(q(bed+s*(half-111),274),q(bed,187),12,PLANK,true)
		for j in cargo:
			var x:float=bed+((j+.5)/cargo-.5)*(half-99)*2
			chip(q(x,288,6),minf((half-106)/cargo,55),49,18,HONEY if j%2==0 else BISCUIT)
			badge(1,q(x,274,28),20)
	else:
		for i in cargo:
			var x:float=bed+((i+.5)/cargo-.5)*(half-99)*2
			token(B.CART,0,q(x,259+10*(i%2)),minf((half-107)/cargo,60))
	chip(q(bed,328,38),half-88,45,17,PLANK)
	for y in [301,343]:
		chip(q(bed,y,57),half-92,11,7,BISCUIT)
		for s in [-1,1]:rivet(q(bed+s*(half-110),y,66),6)
	chip(q(640,379,53),half+6,23,15,frame)
	for i in l.slots.size():
		var hub:=p(l.slots[i],72)
		recess(hub,60)
		rivet(hub+v(0,0,10),16)
		if b.cells[i]==-1:continue
		joint(i,hub,"wheel")
		wheel(hub+v(0,0,23),60,b.cells[i])
		fixed()

func _rabbits(b:B,l:L) -> void:
	action="swing"
	var w:float=l.spacing*(b.cells.size()-1)*.5+72
	rod(q(640-w,165),q(640+w,165),14,PLANK,true)
	for s in [-1,1]:
		rod(q(640+s*w,169),q(640+s*(w+17),476),11,TEAL,true)
		egg(q(640+s*(w+17),475),37,12,17,MINT)
	for i in l.slots.size():
		var here:=p(l.slots[i],15)
		var pivot:=q(l.slots[i].x,165)
		joint(i,pivot,"rock",i*.61)
		for s in [-1,1]:
			rod(pivot+v(45*s,0),here+v(61*s,-72),5,GOLD)
			egg(here+v(s*22,91,12),17,44,14,PEARL,roll(-s*.13))
			egg(here+v(s*22,94,22),9,31,7,PINK,roll(-s*.13))
		egg(here+v(0,-25,12),51,51,28,tint)
		egg(here+v(0,40,24),57,46,37,PEARL)
		face(here+v(0,41,60),49,b.cells[i]!=-1)
		chip(here+v(0,-73,23),70,13,14,PLANK)
		for s in [-1,1]:egg(here+v(s*41,-27,39),19,15,15,PEARL)
		if b.cells[i]<0:recess(here+v(0,-25,46),28)
		else:token(B.HARES,0,here+v(0,-25,58),36)
		fixed()

func _rainbow(b:B,l:L) -> void:
	action="unlock"
	var w:=l.spacing*(b.cells.size()-1)*.5+107
	chip(q(640,399),w,72,26,PLANK)
	chip(q(640,406,17),w+6,14,12,GOLD)
	for i in l.slots.size():
		var here:=p(l.slots[i],34)
		var set_key:bool=b.cells[i]!=-1
		joint(i,here,"lock")
		hoop(here+v(0,62+20*int(set_key)),53,64,STEEL,Basis.IDENTITY)
		if set_key:rod(here+v(40,90),here+v(40,49),10,PEARL)
		chip(here,75,72,16,PEACOCK)
		chip(here+v(0,0,17),65,64,6,BISCUIT if set_key else MILK)
		jewel(b.aim[i],here+v(0,0,28),52,true)
		if not set_key:
			if b.aim[i]%3==0:plate_coin(here+v(0,0,54),31,4,RUBBER)
			else:chip(here+v(0,0,54),25,25,4,RUBBER)
		else:
			plate_coin(here+v(0,0,55),15,4,LEMON)
			rivet(here+v(0,0,60),9)
		fixed()

func _bells(b:B,l:L) -> void:
	var w:=l.spacing*(b.cells.size()-1)*.5+85
	chip(q(640,192),w,18,12,PLANK)
	var s:=1 if not b.second else -1
	rod(q(640-93*s,148),q(640+93*s,148),8,PEARL,true)
	for j in [-1,1]:rod(q(640+93*s,148),q(640+66*s,148+j*16),7,PEARL,true)
	for i in l.slots.size():
		var x:float=l.slots[i].x
		var n:int=b.cells[i]
		var len:=47+n*34
		var here:=q(x,192,24)
		rivet(here,12)
		joint(i,here,"bell",i*.82)
		hoop(here-v(0,18),9,18,GOLD,Basis.IDENTITY)
		var c:int=[0,CHERRY,HONEY,MINT,OCEAN,LILAC][n]
		disk(here-v(0,34+len*.5),36,len*.5,32,c)
		egg(here-v(0,39),37,14,32,mix_color(c,WHITE,.31))
		box(here+v(-12,-38-len*.44,32),4,len*.37,3,mix_color(c,WHITE,.48))
		disk(here-v(0,34+len),41,8,35,GOLD)
		bead(here-v(0,50+len),13,TEAL)
		fixed()

func _pond(b:B,l:L) -> void:
	target_count(b.goal)
	egg(q(640,384,-47),432,128,34,TEAL)
	egg(q(640,375,-29),422,125,33,OCEAN)
	for i in l.slots.size():
		var here:=p(l.slots[i],14)
		egg(here-v(0,8),63,54,11,LEAF,roll(.19))
		plate_coin(here+v(0,0,13),47,7,PINE)
		joint(i,here,"shine")
		if b.cells[i]:
			plate_coin(here+v(0,0,21),42,4,LEMON,1)
			token(B.GLOW,0,here+v(0,0,31),37)
		else:
			plate_coin(here+v(0,0,21),40,6,RUBBER)
			egg(here+v(0,-4,27),22,26,13,STEEL)
			egg(here+v(-8,6,40),5,8,2,SKY)
		fixed()

func _gate(b:B,l:L) -> void:
	action="gate"
	var w:=l.spacing*(b.cells.size()-1)*.5+101
	chip(q(640,338),w,145,17,BISCUIT)
	for s in [-1,1]:
		var x:float=640+s*w
		disk(q(x,347),45,133,46,tint)
		cone(q(x,190),62,56,56,PEACOCK)
		plate_coin(q(x,262,47),12,5,LEMON)
	# 尖角全对齐后整扇门升起。静态模式同样能看到门后的灯光。
	var opening:=51 if b.finished() else 0
	chip(q(640,409,8),w-26,60,11,NUT)
	if b.finished():
		for i in l.slots.size():
			var light:=q(l.slots[i].x,444,22)
			plate_coin(light,22,4,HONEY)
			star(light+v(0,0,6),18,LEMON,Basis.IDENTITY,1)
	joint(-22,q(640,348-opening,21),"door")
	chip(q(640,348-opening,21),w-20,115,13,PEACOCK)
	fixed()
	for i in l.slots.size():
		var here:=p(l.slots[i],42)+v(0,opening)
		plate_coin(here,91,11,RUBBER)
		triangle(here+v(0,0,16),87,GOLD,b.aim[i])
		var pointer:=roll(-PI*.5*b.aim[i]).y
		bead(here+pointer*79+v(0,0,29),9,LEMON)
		plate_coin(here+v(0,0,35),61,3,PEARL)
		joint(i,here,"turn")
		triangle(here+v(0,0,51),52,MINT if b.cells[i]==b.aim[i] else tint,b.cells[i])
		bead(here+roll(-PI*.5*b.cells[i]).y*37+v(0,0,60),6,GOLD)
		rivet(here+v(0,0,64),10)
		fixed()

func _printer(b:B,l:L) -> void:
	var half:=l.spacing*(b.cells.size()-1)*.5+42
	chip(q(640,353),half,88,18,PEACOCK)
	chip(q(640,346,17),half,64,12,PEARL)
	for s in [-1,1]:
		var pin:=q(640+s*half,345,-6)
		disk(pin,32,121,30,HONEY)
		for d in [-1,1]:disk(pin+v(0,105*d),39,16,38,GOLD)
	for i in l.slots.size():
		var here:=p(l.slots[i],34)
		var step:=b.locked/2
		if i%step==0:
			var start_at:=here+v(-l.spacing*.43,99)
			rod(start_at,start_at+v(l.spacing*(step-.14),0),6,MINT if i<b.locked else HONEY,true)
		joint(i,here,"press")
		if b.cells[i]<0:recess(here,36)
		else:flower(b.cells[i],here+v(0,0,7),37)
		fixed()

func _train(b:B,l:L) -> void:
	action="train"
	chip(q(640,456),424,16,14,NUT)
	for i in 12:rivet(q(274+i*66,456,17),6)
	for i in l.slots.size():
		var here:=p(l.slots[i])
		rod(here-v(81,34),here+v(81,-34),9,STEEL)
		for s in [-1,1]:
			var tire:=here+v(s*40,-56,8)
			joint(-30-i,tire,"wheel")
			wheel(tire,29,i%2)
			fixed()
		chip(here+v(0,15,17),71,66,18,PEACOCK if i<b.locked else tint)
		chip(here+v(0,85,27),72,13,16,GOLD)
		if i<b.locked:
			for s in [-1,1]:rivet(here+v(s*50,56,39),6)
		joint(i,here,"tap")
		chip(here+v(0,10,42),54,43,11,BISCUIT if i<b.locked else PEARL)
		mark(b.cells[i],here+v(0,10,55),52)
		fixed()
	var a:=1 if not b.second else -1
	for edge_side in [-1,1]:rod(q(640+132*a,181),q(640+102*a,181+edge_side*17),7,GOLD,true)
	rod(q(640-132*a,181),q(640+132*a,181),7,GOLD,true)

func _crane(b:B,l:L) -> void:
	var step:=86.0
	var start_x:=640-step*b.goal*.5
	var end_x:=start_x+b.goal*step
	var y:float=l.slots[0].y
	chip(q(start_x-36,350),30,124,25,PEACOCK)
	chip(q(start_x-36,470),83,20,16,STEEL)
	chip(q(start_x-36,y,29),40,48,16,HONEY)
	rivet(q(start_x-36,y,47),19)
	rod(q(end_x,187),q(end_x,401),6,GOLD,true)
	for i in b.goal:
		chip(q(start_x+(i+.5)*step,y),40,31,9,MILK)
		rivet(q(start_x+(i+.5)*step,y,12),8)
	var spent:=0
	for n in b.marks:
		var mid:float=start_x+(spent+n*.5)*step
		chip(q(mid,y,21),n*step*.5-4,29,12,[AQUA,GOLD,CHERRY][n-1])
		for j in n:rivet(q(start_x+(spent+j+.5)*step,y,36),9)
		spent+=n
	var current:=start_x+step*b.value
	joint(0,q(current,y),"up")
	rod(q(current,y+20,36),q(current,355,36),5,RUBBER)
	hoop(q(current,367,36),16,17,PEACOCK,Basis.IDENTITY)
	if not b.finished():fixed()
	chip(q(end_x,427),59,48,18,PLANK)
	for j in [-1,1]:rod(q(end_x-42,427+32*j,23),q(end_x+42,427-32*j,23),5,BISCUIT,true)
	if b.finished():fixed()

func _squirrels(b:B,l:L) -> void:
	if b.stock>0:
		chip(q(640,174),b.stock*26+20,43,14,PEARL)
		supply(B.ACORN,b.stock,q(640,174,21),52,24,8)
	for i in 2:
		var here:=p(l.slots[i])
		joint(i,here,"rock",i*1.2)
		var s:=1 if i==1 else -1
		egg(here+v(s*113,-4),65,107,34,TOAST,roll(-.37*s))
		egg(here+v(s*125,6,34),32,78,8,BISCUIT,roll(-.32*s))
		for j in [-1,1]:egg(here+v(j*48,101),22,32,18,NUT,roll(-.25*j))
		egg(here+v(0,62,27),81,66,39,TOAST)
		egg(here+v(0,38,52),61,32,23,MILK)
		face(here+v(0,60,71),60,b.cells[i]>0)
		chip(here+v(0,-49,33),121,61,19,PEACOCK)
		chip(here+v(0,-49,56),109,52,9,PEARL)
		supply(B.ACORN,b.cells[i],here+v(0,-49,75),48,23,4)
		if b.cells[i]==0:recess(here+v(0,-49,68),32)
		fixed()

func _butterfly(b:B,l:L) -> void:
	var vertical:=not b.second
	var half:=373 if vertical else 230
	var h:=173 if vertical else 190
	var middle:=p(l.mid)
	for s in [-1,1]:
		var span:=v(s*half*.5,0) if vertical else v(0,s*h*.5)
		chip(middle+span,half*.5-4 if vertical else half,h if vertical else h*.5-4,13,SKY)
		for d in [-1,1]:
			var wing:=v(s*half*.48,d*69) if vertical else v(118*d,s*84)
			egg(middle+wing+v(0,0,18),177 if vertical else 98,68,12,0xbdf2f7,roll(.18*d*s))
	var axis:=v(0,h+10) if vertical else v(half+13,0)
	rod(middle-axis+v(0,0,34),middle+axis+v(0,0,34),8,PEACOCK,true)
	for i in l.slots.size():
		var here:=p(l.slots[i],34)
		joint(i,here,"shine")
		if b.cells[i]>0:
			plate_coin(here,36,4,MILK)
			var source:int=i if b.cells[i]==1 else b.opposite(i)
			star(here+v(0,0,8),33,[LILAC,CHERRY,GOLD,PEACOCK][b.marks.find(source)],Basis.IDENTITY)
		else:
			plate_coin(here,31,2,STEEL)
			plate_coin(here+v(0,0,3),27,3,0xe2fffd)
		fixed()

func _oven(b:B) -> void:
	action="oven"
	chip(q(640,395),409,96,27,tint)
	chip(q(640,391,30),388,67,13,RUBBER)
	for i in 2:
		var mid:=q(640+(i-.5)*391,216)
		chip(mid,179,66,17,BISCUIT)
		chip(mid+v(0,0,18),162,55,10,PEARL)
		supply(B.OVEN,b.marks[i],mid+v(0,0,38),53,22,4)
	joint(0,q(640,390),"up")
	for i in b.goal:
		var here:=q(640+(i-(b.goal-1)*.5)*74,391,49)
		if i<b.value:token(B.OVEN,0,here+v(0,0,8),30)
		else:star(here,29,STEEL,Basis.IDENTITY)
	fixed()
