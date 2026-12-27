extends "res://math/duet/tokens.gd"
## 两岸各一副榉木摇把、三个活动托盘。压头和转轮只改动各自的批次变换。
var caps:={}
var rotors:=[]
var bell_id:=0
var bell_root:=0
var numeral:=[]
var plate_turn:=FACE*tilt(.083)

func make(run) -> void:
	reset()
	caps={}
	rotors=[]
	numeral=[]
	for side in 2:
		_baseboard(side)
		_reel(side)
		for i in 3:_supply(run,side,i)
		if run.free_build():_paint_tools(run,side)
	_chime()

func _baseboard(side:int) -> void:
	var center:=Layout.piece(side,1)
	begin(at(center.x,center.y,-4),plate_turn)
	box(v(0,-9,-20),249,76,14,0x9b5139)
	box(v(0,-3,-16),249,76,13,0xe69e59)
	box(v(0,2,-13),245,73,10,0xffcf87)
	box(v(0,0,-7),236,68,8,FRAME[side])
	for i in 3:
		var x:float=(i-1)*164
		box(v(x,1,-3),76.2,66.4,6.8,0x703732 if side==0 else 0x194861)
		for s in [-1,1]:
			plate_coin(v(x+s*60,54,2),4.31,2.47,GOLD)
			plate_coin(v(x+s*60,-54,2),4.31,2.47,GOLD)
	end()

func _reel(side:int) -> void:
	var p:=Layout.wheel(side)
	var hue:int=Layout.SIDE[side]
	# 两个同向棘轮分别朝河心转动，木柄在按下和落锁时真实移动。
	begin(at(p.x,p.y,27),FACE)
	plate_coin(v(0,-5,-14),67,13,NUT)
	plate_coin(v(0,0,-8),67,12,PLANK)
	plate_coin(v(0,0,-2),61,12,MILK)
	plate_coin(v(0,0,5),56,7,FRAME[side])
	plate_coin(v(0,0,11),47.5,3,mix_color(hue,WHITE,.58))
	moving(Motion.TWIRL)
	rotors.append(motion)
	for i in 8:
		var a:=roll(i*TAU/8)
		box(a.y*49+v(0,0,14),5.25,5.37,4.8,GOLD,a)
		rod(a.y*11+v(0,0,17),a.y*37+v(0,0,17),4.77,hue)
	hoop(v(0,0,15),43,43,NUT,Basis.IDENTITY)
	hoop(v(0,0,18),43.5,43.5,hue,Basis.IDENTITY)
	plate_coin(v(0,0,16),20,6,NUT)
	plate_coin(v(0,0,21),19,5,hue)
	plate_coin(v(0,0,24),13,5,LEMON)
	plate_coin(v(0,0,29),5.7,2.33,WHITE)
	var handle:=v(-Mech.direction(side)*32,-28,21)
	plate_coin(handle,8,10,NUT)
	egg(handle+v(0,0,12),13,13,12,0xffa126)
	plate_coin(handle+v(0,0,22),7.3,3.5,LEMON)
	fixed()
	end()

func _paint_tools(run,side:int) -> void:
	for kind in ["paint","decor"]:
		var p:=Layout.option(kind,side)
		var id:=str(kind)+"/"+str(side)
		begin(at(p.x,p.y,48),FACE)
		plate_coin(v(0,-3,-7),40,7,NUT)
		moving(Motion.PIN)
		caps[id]=motion
		plate_coin(v(0,0,-3),40,6,APRICOT)
		plate_coin(v(0,0,1),35.7,5,WHITE)
		if kind=="paint":
			plate_coin(v(0,0,6),19,4,Rules.COLORS[run.paints[side]])
			for i in Rules.COLORS.size():
				var ring:=roll(i*TAU/Rules.COLORS.size()).y
				plate_coin(ring*27+v(0,0,6),5.9,2.4,Rules.COLORS[i])
		else:
			badge(run.decor[side],v(0,0,11),22.8)
			for j in 3:plate_coin(v(11*(j-1),-26,6),2.53,1.84,TEAL)
		fixed()
		end()

func _supply(run,side:int,slot:int) -> void:
	var p:=Layout.piece(side,slot)
	var id:="piece/%d/%d"%[side,slot]
	var hue:int=Rules.COLORS[run.paints[side]] if run.free_build() else Layout.SIDE[side]
	var card=run.card
	var n:int=card.value(side,slot)
	begin(at(p.x,p.y,7),plate_turn)
	moving(Motion.PIN)
	caps[id]=motion
	box(v(0,0,1),70.25,60,8.02,mix_color(hue,NUT,.32))
	box(v(0,3,5),70.5,60,7.2,hue)
	box(v(0,4.5,10),65.5,54.72,5.28,WHITE)
	var origin:=v(0,15,17)
	var number:=""
	if card.kind in ["gap","free"]:
		_lengths(card,side,n,hue,origin,run.decor[side])
		number=str(n)
	elif card.kind in Rules.ITEMS:
		bunch(card,side,n,origin,116,63)
		number=str(n)
	elif card.kind in Rules.SEALS:
		jewel(n,v(0,4,19),36.6,true)
	elif card.kind in Rules.STRANDS:
		_three_stones(card.stripe(side,slot),hue)
	elif card.kind=="stations":
		var items:Array=card.stripe(side,slot)
		box(v(0,-4,16),58,5.5,2.2,NUT)
		for i in 3:
			var x:=39.5*(i-1)
			box(v(x,6,17),18.8,23,4,mix_color(hue,WHITE,.64))
			box(v(x,6,19),16.9,20.1,3.3,WHITE)
			plate_coin(v(x,-24,18),5.7,3,hue)
			numeral.append([id,screen(pose*v(x,6,23)),str(items[i]),26,34.0])
	elif card.kind=="beacon":
		for i in 3:
			var x:=39.0*(i-1)*(-Mech.direction(side))
			plate_coin(v(x,-16,18),13.28,4,0xb4e0e2)
			if n==i+1:lantern(v(x,4,24),20.75)
			else:plate_coin(v(x,-16,22),6.8,3,TEAL)
	elif card.kind=="clock":
		dial(n,origin,34.3)
		number="%d%s"%[n/2,"点半" if n%2 else "点"]
	elif card.kind=="raise":
		var w:=24.0
		for i in n:
			var y:=i*14.31-20
			box(v(0,y,18),w,6.71,4.8,hue)
			box(v(0,y+1.31,20),w-2.0,3.57,3.7,mix_color(hue,WHITE,.32))
		if card.world==Rules.BLOOMS:
			begin(v(0,n*14.31-11,26),Basis.IDENTITY,1)
			_bud(0xf05e88 if side==0 else 0x9563d7)
			end()
		else:box(v(0,n*14.31-16,17),32.5,4,4,GOLD)
		number=str(n)
	if not number.is_empty():
		numeral.append([id,screen(pose*v(0,-33,18)),number,27,107.0])
	fixed()
	end()

func _lengths(card,side:int,n:int,hue:int,p:Vector3,decoration:int) -> void:
	var unit:int=card.unit(side)
	var maximum:=maxi(card.trays[0].max(),card.trays[1].max())
	var grid:=116.0/maximum
	var width:=grid*unit
	var amount:=n/unit
	begin(p)
	box(v(0,-5),grid*n*.5+1.82,16,3.5,LEATHER)
	for i in amount:
		var x:float=(i-(amount-1)*.5)*width
		box(v(x,0,3),width*.5-.6,18,4.6,hue)
		box(v(x,2,7),width*.5-1.34,13,2.5,APRICOT)
		var r:=minf(12,width*.38)
		if card.page==Rules.FREE:badge(decoration,v(x,3,11),r)
		elif card.world==Rules.FABRIC:
			box(v(x,2,9),width*.5-2.68,10.54,2,mix_color(hue,WHITE,.29))
			for j in unit:
				var dx:float=x+(j-(unit-1)*.5)*grid
				plate_coin(v(dx,2,11),3.62,1.3,WHITE)
		else:token(card.world,side,v(x,4,11),r)
	end()

func _three_stones(order:Array,hue:int) -> void:
	rod(v(-51,5,18),v(51,5,18),3.2,hue,true)
	for i in 3:
		var center:=v((i-1)*40,5,22)
		plate_coin(center,18.3,3,0xffdfad)
		jewel(order[i],center+v(0,0,3),14.8)

func _chime() -> void:
	# 桌铃由底座、铃身与可压的顶钮组成。铃舌摆动和抬起的顶钮各有支点。
	var p:=Layout.BELL
	begin(at(p.x,p.y,16),FACE)
	plate_coin(v(0,-6,-6),76,12,NUT)
	plate_coin(v(0,0,-2),76,10,0xf2a941)
	plate_coin(v(0,0,4),71,8,MILK)
	plate_coin(v(0,0,10),65,5,TEAL)
	plate_coin(v(0,0,13),60,4,0x3fba97)
	hoop(v(0,0,15),58,58,0x78dfb4,Basis.IDENTITY)
	moving(Motion.ROCK,v(0,28,24))
	bell_root=motion
	bead(v(0,-33,19),10.3,0xb95621)
	egg(v(0,1,18),32.7,34.21,19.5,0xf69816)
	disk(v(0,-15,20),32.54,11.4,18.6,0xfab11a)
	egg(v(0,-22.5,22),41.43,8.57,21.57,0xc95521)
	egg(v(0,-19.5,23),41.26,7.44,21.33,LEMON)
	egg(v(-10,14,34),6.13,11.0,2.22,0xffdf62,roll(-.47))
	star(v(4,-3,40),10.5,WHITE,Basis.IDENTITY)
	fixed()
	moving(Motion.TOY)
	bell_id=motion
	disk(v(0,34,22),5.7,6.55,5.7,0xab531e)
	egg(v(0,42,24),12.45,7.11,7.7,0xffdc47)
	fixed()
	end()

static func depth(id:String,pressed:Dictionary,run) -> float:
	if pressed.has(id):return 6.0
	if id.begins_with("piece/") and run.pick[int(id.get_slice("/",1))]==int(id.get_slice("/",2)):return 2.3
	return 0.0

func set_pose(run,pressed:Dictionary,spins:Array,chime:float) -> void:
	if _base==null:return
	for id in caps:
		var depress:=depth(id,pressed,run)
		group_pose(caps[id],Transform3D(Basis.IDENTITY,-FACE.y*depress-VIEW*depress*.85))
	for side in 2:
		var hit:=pressed.has("wheel/"+str(side))
		var angle:float=(spins[side]+(.13 if hit else 0.0))*(-Mech.direction(side))
		spin_about(rotors[side],VIEW,angle,-VIEW*4.23 if hit else Vector3.ZERO)
	var ring:=sin(PI*chime)
	spin_about(bell_root,VIEW,.21*ring*sin(2.5*TAU*chime))
	var dy:=8.0 if pressed.has("bell") else 6*ring
	group_pose(bell_id,Transform3D(Basis.IDENTITY,-FACE.y*dy))
