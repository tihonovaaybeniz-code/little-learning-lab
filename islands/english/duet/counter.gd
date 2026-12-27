extends "res://english/duet/machines.gd"
## 由两边的陈列台、中央转台和吊牌构成同一个有前后深度的柜台。
func _board() -> void:
	begin(Layout.world_at(Vector2(640,155),-185),Layout.CAMERA)
	for s in [-1,1]:
		rod(v(98*s,29),v(98*s,57),3.3,WALNUT)
		hoop(v(98*s,37),9,10,GOLD,Basis.IDENTITY)
	box(v(0,-3,-4),144,39,10,WALNUT)
	box(v(0,1),143,39,10,BISCUIT)
	box(v(0,1,4),137,34,9,LINEN)
	box(v(0,1,9),132,30,8,PINE)
	for s in [-1,1]:
		star(v(114*s,2,18),10.4,BUTTER,Basis.IDENTITY,.8)
		rod(v(86*s,-20,18),v(93*s,-20,18),1.3,CLOVER,true)
	end()

func _actor(m,role:int) -> void:
	var seat:=Layout.seat(m,role)
	var dir:=1 if seat==0 else -1
	var here:=Layout.actor(m,role)
	var who:="bunny" if role==0 else "bear"
	begin(Layout.world_at(here+Vector2(0,62),-93))
	shade(v(4,-15,6),86,62,.24)
	disk(v(0,-8),68,8,46,SIDE_DARK[role])
	disk(v(0,-1),70,5,47,LINEN)
	disk(v(0,3),65,4,45,SIDE_LIGHT[role])
	end()
	context=role
	begin(Layout.world_at(here-Vector2(0,3),-83),yaw(.23*dir)*tilt(-.12),1.36)
	joint("person")
	pin("actor"+str(role))
	var first:=groups.size()
	character(who,who)
	for i in range(first,groups.size()):side_of[i]=context
	# 角色身份由服装和道具区分，交换座位后仍能认出围裙店主和戴花的小客人。
	if role==0:
		flower(v(-23*dir,34,16),8,ROUGE,Basis.IDENTITY,LEMON)
		rod(v(-17,-13,16),v(12,-32,23),1.6,WALNUT)
		box(v(14,-31,24),10,7,4,FRUIT,roll(-.11))
		heart(v(14,-31,28),4.9,ROUGE)
	else:
		egg(v(0,39,2),26,10,19,SEA)
		egg(v(0,36,12),30,4,20,CLOVER)
		bead(v(0,37,27),4,DUCK)
		box(v(0,-26,21),15,9,4,SEA)
		stripe(v(-13,-31,26),v(13,-31,26),.81,LINEN,8)
		little_bow(v(0,-13,24),6.3,ROUGE)
		star(v(0,-24,26),4.6,BUTTER,Basis.IDENTITY)
	fixed()
	end()
	context=-1
	var chip:=Vector2(94 if seat==0 else 1186,314)
	begin(Layout.world_at(chip,-52),Layout.CAMERA)
	rod(v(0,-19,-7),v(0,-47,-7),6,WALNUT,true)
	box(v(0,-1,-3),62,24,7,SIDE_DARK[role])
	box(v(0,2,2),61,23,5,SIDE_COLOR[role])
	for s in [-1,1]:fastener(v(51*s,2,7),3.7)
	end()

func _bench(m,role:int) -> void:
	var p:=Layout.at_side(m,role,246,489)
	var stripe_tint:int=SIDE_COLOR[role]
	begin(Layout.world_at(p,10))
	shade(v(5,-36,17),248,134,.37)
	box(v(0,-29),222,11,104,WALNUT)
	box(v(0,-20),227,10,108,SIDE_DARK[role])
	box(v(0,-11),228,8,111,stripe_tint)
	box(v(0,-4),225,6,109,BUTTER)
	box(v(0,0),221,5,106,LINEN)
	for s in [-1,1]:
		box(v(201*s,0),12,6,106,SIDE_LIGHT[role])
		star(v(206*s,-19,108),6.6,BUTTER,Basis.IDENTITY)
	end()

func _main_stand() -> void:
	begin(Layout.world_at(Vector2(640,487),21))
	shade(v(6,-43,20),169,150,.4)
	disk(v(0,-32),129,14,99,WALNUT)
	disk(v(0,-24),133,11,100,BRASS)
	disk(v(0,-16),135,9,103,BISCUIT)
	disk(v(0,-10),142,7,106,PINE)
	disk(v(0,-3),144,6,108,SEA)
	disk(v(0,1),140,5,104,LINEN)
	disk(v(0,5),127,3.5,92,CELADON)
	for i in 7:
		var angle:=(i-3)*.38
		var p:=v(129*sin(angle),-17,98*cos(angle))
		bead(p,4.4,DUCK if i%2 else LINEN)
	end()
	if stage_mode!=Scene.TALK:
		_nameplate(Vector2(640,543),135,SEA,true)

func _nameplate(p:Vector2,w:float,tint:int,large:bool=false) -> void:
	begin(Layout.world_at(p,254),Layout.CAMERA)
	var height:=27.5 if large else 21.0
	box(v(0,-3),w,height,4.9,mix_color(tint,COAL,.21))
	box(v(0,1,3),w-1,height,4.4,tint)
	if not large:box(v(0,2,6),w-4,height-3,3.5,FROST)
	for s in [-1,1]:
		if large:fastener(v((w-14)*s,1,7),4.7)
		else:bead(v((w-8)*s,1,10),2.2,tint)
	end()

func _saucer(p:Vector2,wide:float,tint:int) -> void:
	begin(Layout.world_at(p+Vector2(0,49),113))
	shade(v(3,-10,4),wide*1.2,84,.25)
	disk(v(0,-4),wide,5.3,66,tint)
	disk(v(0,1),wide+1,4.2,68,FROST)
	disk(v(0,4),wide-6,2.2,56,mix_color(tint,FROST,.68))
	shade(v(2,6.7,1),wide*.87,45,.36)
	end()

func _goods(m,role:int,n:int) -> void:
	var pos:=Layout.pick(m,role,n)
	var id:=("wish" if role==0 else "offer")+str(n)
	_saucer(pos,63,SIDE_COLOR[role])
	_nameplate(pos+Vector2(0,95),68,SIDE_COLOR[role])
	begin(Layout.world_at(pos,128),yaw(.056*(1-n))*tilt(-.09),1.07)
	joint(id)
	pin(id)
	sample(m.products[m.option(role,n)],role)
	fixed()
	end()

func _offer_pair(m) -> void:
	for role in 2:
		var p:=Vector2(559+162*Layout.seat(m,role),373)
		var selected:int=m.row.wish if role==0 else m.row.offer
		_saucer(p,62,SIDE_COLOR[role])
		begin(Layout.world_at(p,135),tilt(-.11),1.05)
		joint("compare",Vector3.ZERO,role)
		pin("choice"+str(role))
		sample(m.products[selected],role)
		fixed()
		end()
	for i in 2:
		var id:String=["no","yes"][i]
		var center:=Layout.point(m,id)
		begin(Layout.world_at(center,272),Layout.CAMERA)
		box(v(0,-3),70,41,7,WALNUT)
		box(v(0,1,4),70,40,6,LINEN)
		box(v(0,2,9),66,36,6,SEA if i==1 else 0xb8603f)
		if i==1:
			heart(v(-40,4,17),21,FROST)
			bead(v(-47,10,24),3.6,MELON)
		else:small("hello",v(-39,3,18),.45)
		end()

func _craft_station(m) -> void:
	match stage_mode:
		Scene.PICK:
			var level:float={3:17,5:24,8:6,9:41,12:31,13:22,14:22}.get(world,14)
			begin(Layout.world_at(Layout.PRODUCT+Vector2(0,level),105),yaw(-.10),2.0)
			joint("display")
			pin("center")
			machine()
			fixed()
			end()
		Scene.TALK:_offer_pair(m)
		_:
			var scale:=2.46 if stage_mode==Scene.ALBUM else 2.25
			if world in [6,7,9]:scale*=.94
			var lift:float={0:13,3:14,12:28}.get(world,3)
			begin(Layout.world_at(Layout.PRODUCT+Vector2(0,lift),96),tilt(-.105),scale)
			joint("product")
			pin("center")
			product()
			fixed()
			end()

func _machine_station(m) -> void:
	var p:=Layout.machine(m)
	_saucer(p,122,SEA)
	_nameplate(p+Vector2(0,99),109,SEA,true)
	var y:float={3:-3,5:0,8:-9,9:10,12:3,13:0,14:0}.get(world,-6)
	begin(Layout.world_at(p+Vector2(0,y),130),yaw(.062*inward)*tilt(-.04),1.37 if world==8 else 1.45)
	joint("machine")
	pin("tool")
	machine()
	fixed()
	end()

func _options(m) -> void:
	for index in 2:
		var p:=Layout.trim(m,index)
		var tag:="trim"+str(index)
		_saucer(p,78,ROUGE)
		_nameplate(p+Vector2(0,95),78,ROUGE)
		begin(Layout.world_at(p,124),tilt(-.08),1.18)
		joint(tag)
		pin(tag)
		add_on(m,index)
		fixed()
		end()

func _gramophone(m) -> void:
	var p:=Layout.at_side(m,0,246,444)
	_saucer(p,108,ROUGE)
	_nameplate(p+Vector2(0,99),106,ROUGE,true)
	var s:=-inward
	begin(Layout.world_at(p-Vector2(0,7),126),yaw(.13*s),1.38)
	joint("gramophone")
	pin("listen")
	box(v(0,-26),45,10,27,JAM)
	box(v(0,-18),49,5,29,ROUGE)
	for i in 3:box(v(-22+i*12,-25,26),3.5,5,3,WALNUT)
	star(v(27,-26,29),7.2,LEMON,Basis.IDENTITY)
	disk(v(0,-11),28,4,25,NIGHT)
	joint("record",v(0,-10))
	disk(v(0,-6),12,3.4,11,DUCK)
	bead(v(18,-6),3.8,FROST)
	fixed()
	rod(v(-29*s,-18,-6),v(-29*s,12,-6),5.3,BRASS,true)
	rod(v(-29*s,12,-6),v(5*s,15),5.6,BRASS,true)
	begin(v(10*s,22,2),yaw(.35*s)*tilt(-.29))
	joint("horn")
	for j in 5:coin(v(0,0,-12+j*4),11+j*4.6,4.7,DUCK)
	coin(v(0,0,8),29,5,BRASS)
	coin(v(0,0,12),23,4.8,HONEY)
	coin(v(0,0,16),16,3.5,WALNUT)
	hoop(v(0,0,10),33,33,BUTTER,Basis.IDENTITY)
	fixed()
	end()
	fixed()
	end()

func _archive(m) -> void:
	for side in 2:
		var id:="prev" if side==0 else "next"
		var center:=Layout.point(m,id)-Vector2(0,20)
		_saucer(center,84,CLOVER)
		begin(Layout.world_at(center,126),Layout.CAMERA)
		joint(id)
		pin(id)
		coin(Vector3.ZERO,53,9,BRASS)
		coin(v(0,0,7),49,7,BUTTER)
		coin(v(0,0,12),44,6,SEA)
		if m.row.orders.size()>1:
			var dir:=1 if side==0 else -1
			for s in [-1,1]:rod(v(-12*dir,0,23),v(11*dir,22*s,23),7,FROST,true)
		else:pinwork("heart" if side==0 else "star",v(0,0,23),29)
		fixed()
		end()

func assemble(m) -> void:
	clear_stage(m)
	_board()
	for role in 2:
		_actor(m,role)
		_bench(m,role)
	_main_stand()
	_craft_station(m)
	match stage_mode:
		Scene.PICK,Scene.TALK:
			for role in 2:
				for n in 3:_goods(m,role,n)
		Scene.MAKE:
			_options(m)
			_machine_station(m)
		Scene.DONE:
			_gramophone(m)
			_machine_station(m)
		Scene.ALBUM:_archive(m)
