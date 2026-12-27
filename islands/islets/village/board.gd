extends "res://islets/workshop.gd"
## 复用展台上的同一套立体模型。整个小镇与底部玩具箱共用一组模具和透明视口。
const SLOTS := [
	Vector2(325,243),Vector2(530,218),Vector2(750,218),Vector2(955,243),
	Vector2(238,345),Vector2(441,342),Vector2(640,337),Vector2(839,342),Vector2(1042,345),
	Vector2(325,433),Vector2(530,465),Vector2(750,465),Vector2(955,433)
]
const TRAY_FIRST := 13
const ENVIRONMENTS := ["meadow","sand","dusk","ice"]
const TINTS := [[CORAL,MINT],[OCEAN,HONEY],[LILAC,LEMON],[SKY,ROSE]]
const EDGE_BEADS := [24,2,23,3,21,5,20,6,18,8,17,9,16]
var _piece := -1
var _heading := 0.0
var _motion_sources:Array = []
var _carried := -1
var _links:Array = []
var _frozen := true
var _remaining := 0.0

static func shelf_pos(number:int) -> Vector2:
	return Vector2(190+number*180,641)

static func location(index:int) -> Vector2:
	return SLOTS[index] if index<TRAY_FIRST else shelf_pos(index-TRAY_FIRST)

static func toy_scale(index:int) -> float:
	if index<4:
		return 0.72
	if index<9:
		return 0.765
	return 0.80 if index<TRAY_FIRST else 0.554

static func model_center(index:int) -> Vector2:
	return location(index)-Vector2(0,60*toy_scale(index))

func _reset_pieces() -> void:
	reset()
	_players.clear()
	_poses_live.clear()
	_steps.clear()
	_bounds.clear()
	_cheers.clear()
	_needs_pose=false
	_motion_sources.clear()
	_links.clear()
	_carried = -1
	_frozen = true
	_remaining = 0.0
	_motion_sources.append(-1)

func build_village(plan) -> void:
	_reset_pieces()
	_district(plan.district,plan.populated().size())
	for i in SLOTS.size():
		var at_slot:Dictionary = plan.placed(i)
		if at_slot.is_empty():
			_free_pad(i)
		else:
			_exhibit(i,plan.cards[at_slot.id],plan.TURNS[int(at_slot.turn)])
	for i in plan.PAGE_SIZE:
		var card:Dictionary = plan.shelf(i)
		if not card.is_empty():
			_exhibit(TRAY_FIRST+i,card,0.0)
	_piece = -1

func _district(id:int,occupied:int) -> void:
	var ground:String = ENVIRONMENTS[id]
	soil = TURF[ground][0]
	peel = TURF[ground][1]
	binding = TURF[ground][2]
	accent = TINTS[id][0]
	second = TINTS[id][1]
	night = id==2
	snow = id==3
	shore = id==1
	var p := at(640,334)
	_put(Mold.TRAY,p-v(0,13),v(499,13,267),soil,Basis.IDENTITY,0.068 if night else 0.0)
	_put(Mold.TRAY,p-v(0,27),v(491,7,261),binding)
	_put(Mold.TRAY,p-v(0,35),v(475,8,260),CREAM)
	_put(Mold.TRAY,p-v(0,44),v(468,9,251),peel)
	_backdrop(id)
	# 让小路顺着地块延伸。大圆点本身是立体石座，不要求瞄准中心。
	for i in 12:
		var x := 285+59*i
		var y := 389+10*sin(i*0.86)
		egg(at(x,y),20,2,8,mix_color(soil,MILK,0.26))
	for pos in [Vector2(392,268),Vector2(638,255),Vector2(889,263),
			Vector2(385,388),Vector2(645,423),Vector2(885,383)]:
		var base := at(pos.x,pos.y)
		if night:
			star(base+v(0,8,1),9,LEMON,FACE,1.0)
		elif shore:
			egg(base,22,2.8,7,0xfff1cf)
			bead(base+v(5,6,2),6.2,0xffac8e)
		elif snow:
			egg(base,19,6.5,16,MILK)
			bead(base+v(-9,5,6),6,MILK)
		else:
			tuft(base,0.83,LEAF)
			flower(base+v(7,15,6),7.1,MILK)
	# 沿岛边串起一圈彩珠，随摆件变多逐渐亮起来。中心留给场地名。
	for j in 27:
		var arc := _edge((j+0.5)*PI/27,Mold.TRAY)
		var foot := p+v(arc.x*482,-35,arc.y*259)
		var index := EDGE_BEADS.find(j)
		if index>=0 and index<occupied:
			bead(foot,10.4,[accent,GOLD,second][index%3],0.92)
			bead(foot+v(-3,6,6),3.6,MILK,0.99)
		else:
			egg(foot,13,8,10,CREAM)
	for side in [-1,1]:
		var edge := at(640+side*340,411)
		match id:
			0:tuft(edge,1.2,LEAF)
			1:egg(edge,23,5.7,14,SKY)
			2:star(edge+v(0,12),11,LEMON,FACE)
			3:egg(edge,23,11,16,MILK)

func _backdrop(id:int) -> void:
	# 固定的后沿景物贴地生长，不使用可移动玩具的饼干底座。
	var back := at(640,194)
	match id:
		0:
			# 花门的藤蔓从两端延伸。花瓣整体面朝孩子，彩铃挂在门楣下方。
			for side in [-1,1]:
				var foot := back+v(33*side,1)
				rod(foot,foot+v(0,35),5.4,LEAF)
				tuft(foot,0.86,LIME)
				flower(foot+v(0,32,4),10.6,CORAL)
			var prev := back+v(33,35)
			for j in range(1,11):
				var a := j*PI/10
				var point := back+v(33*cos(a),35+31*sin(a))
				rod(prev,point,5,LEAF,true)
				if j in [2,5,8]:
					flower(point+v(0,1,5),10,MILK if j==5 else PINK)
				prev = point
			rod(back+v(0,67),back+v(0,47),1.8,BROWN)
			begin(back+v(0,18),FACE,0.28)
			bell()
			end()
		1:
			# 软沙中的贝壳、两道浪花和一颗珍珠。
			for j in 2:
				egg(back+v(-3,3+j*2,6+j*7),46-j*5,5,12,SKY if j==0 else MILK)
			begin(back+v(0,7),FACE,0.54)
			fan_shell()
			end()
		2:
			begin(back+v(-1,2),FACE,0.61)
			moon()
			end()
			for s in [-1,1]:
				star(back+v(39*s,26+8*s),6.6,LEMON)
		3:
			tree(back+v(0,0,-2),0.79,"fir",0x37a495)
			for s in [-1,1]:
				egg(back+v(13*s,4,4),22,6,15,MILK)
				bead(back+v(8*s,31+5*s,12),4.8,ROSE if s>0 else GOLD)
			star(back+v(0,79),10.5,LEMON)
	for side in [-1,1]:
		var p := at(640+210*side,217)
		match id:
			0:tree(p,0.61,"bloom",LEAF)
			1:tree(p,0.61,"palm",MINT)
			2:
				rod(p,p+v(0,42),2.7,0x7761bc)
				cloud(p+v(0,4),0.68)
				star(p+v(0,48),14.7,LEMON)
			3:
				tree(p+v(7,0),0.52,"fir",MINT)
				tree(p+v(-10,0,8),0.34,"fir",SKY)
				egg(p+v(0,4,12),26,6,12,MILK)

func _free_pad(slot:int) -> void:
	var pt:Vector2 = SLOTS[slot]
	var p := at(pt.x,pt.y)
	shade(p+v(2,0.4,2),62,43,0.24)
	disk(p+v(0,2),51,3.4,36,binding)
	disk(p+v(0,5),51,3.2,36,MILK)
	disk(p+v(0,8),44,2.5,30,mix_color(soil,MILK,0.42))
	var plus := p+v(0,13,0)
	box(plus,15.5,2,5.3,binding)
	box(plus+v(0,0.18),4.2,2,24.5,binding)

func _exhibit(i:int, card:Dictionary, angle:float, foot:=Vector2.ZERO, size_k:=0.0) -> void:
	_piece = i
	_heading = angle
	var k := toy_scale(i) if size_k==0.0 else size_k
	var pt := location(i) if size_k==0.0 else foot
	var saved := [accent,second,night,shore,snow,binding]
	if card.tier>0:
		accent = card.theme[1]
		second = card.theme[2]
		night = card.theme[0]=="dusk"
		snow = card.theme[0]=="ice"
		shore = card.theme[0] in ["sand","ocean"]
	else:
		accent = CORAL
		second = MINT
	if i>=TRAY_FIRST:
		binding = 0xca8962
	done = 63 if card.tier==2 else 0
	if card.tier==0:
		_starter(pt,card.model,k)
	else:
		_dais(pt,card.model,k,true)
	accent = saved[0]
	second = saved[1]
	night = saved[2]
	shore = saved[3]
	snow = saved[4]
	binding = saved[5]

func _starter(pos:Vector2, id:String, k:float) -> void:
	var foot := at(pos.x,pos.y)
	shade(foot+v(5,0.4,0),91*k,51*k,0.33)
	disk(foot+v(0,4*k),73*k,4*k,39*k,CREAM)
	begin(foot+v(0,7*k),FACE*tilt(0.113)*yaw(0.085),k)
	moving(Motion.TOY,Vector3.ZERO,0.0,float(Gesture.CHIME if id=="seed_house" else Gesture.HOP))
	match id:
		"seed_house":
			box(v(0,41),43,37,25,CREAM)
			egg(v(0,67),52,30,35,CORAL)
			disk(v(0,62),54,5,34,ROSE)
			door(v(0,7,26),16,MINT)
			round_window(v(28,42,24),8,TOAST)
			egg(v(10,97),13,6.8,5,LEAF,roll(0.57))
			egg(v(-10,97),13,6.8,5,LIME,roll(-0.57))
			star(v(0,79,33),10,LEMON,Basis.IDENTITY)
		"seed_pines":
			tree(v(-22,2,-4),1.11,"fir",MINT)
			tree(v(21,2,8),0.78,"fir",LEAF)
			egg(v(-3,10,20),48,10,18,LIME)
			flower(v(-12,21,31),11,MILK,Basis.IDENTITY)
		"seed_balloon":
			disk(v(0,21),20,13,17,TOAST)
			disk(v(0,29),22,3.4,20,GOLD)
			for s in [-1,1]:
				rod(v(14*s,28),v(24*s,63),2.6,BROWN)
			egg(v(0,76),40,42,34,PINK)
			egg(v(0,75,5),25,42,33,CREAM)
			heart(v(0,77,39),17,ROSE)
		"seed_flowers":
			egg(v(0,12),53,12,29,LEAF)
			for j in 3:
				var tip := v(32*(j-1),54+26*(j%2),12)
				rod(v(19*(j-1),15),tip,3.3,MINT)
				flower(tip,19+6*(j%2),[PINK,MILK,APRICOT][j],Basis.IDENTITY)
	fixed()
	end()

func moving(kind:Motion, pivot:=Vector3.ZERO, seed:=0.0, speed:=1.0) -> void:
	# 只转模型自己的局部轴。地面、接触阴影和触摸区不会被转歪。
	if kind==Motion.TOY:
		pose *= Transform3D(yaw(_heading-0.085),Vector3.ZERO)
		seed = float(_piece)
	super.moving(kind,pivot,seed,speed)
	_motion_sources.append(_piece)

func _set_motion(i:int, offset:Transform3D) -> void:
	# 一次只让正在打招呼的玩具转动。避免触摸一个风车时连同抽屉里的风车一起动。
	if _motion_sources[i]!=_toy:
		if _transforms[i]!=Transform3D.IDENTITY:
			super._set_motion(i,Transform3D.IDENTITY)
		return
	super._set_motion(i,offset)

func _play_glints(u:float, animate:bool) -> void:
	if not animate and _glints.visible:
		return
	_glints.visible = true
	var pos := model_center(_toy)
	for i in 5:
		var arc := Vector2.from_angle(i*TAU/5+0.14+0.37*u)
		var pt := pos+arc*Vector2(68,49)*(0.82+0.21*u)
		var r := (7.6+2*(i%2))*(0.26+0.74*sin(PI*u))
		var center := at(pt.x,maxf(108,pt.y))+VIEW*255
		var rot := FACE*roll(i+u*0.8)*tilt(PI*0.5)
		_glints.multimesh.set_instance_transform(i,Transform3D(rot*Basis.from_scale(v(r,r*0.24,r)),center))

func wake(slot:int) -> void:
	play(slot)
	_remaining = 1.13

func rest() -> void:
	super.rest()
	_frozen = true
	_remaining = 0.0

func begin_drag(slot:int) -> void:
	stop_drag()
	rest()
	_carried = slot
	for i in range(1,_animated.size()):
		if _motion_sources[i]==slot:
			_links.append_array(_animated[i])

func pull(p:Vector2) -> void:
	if _carried<0:
		return
	# 同一组真实网格跟手抬起。上方留出空间让孩子能看清落点。
	var anchor := location(_carried)
	var target := Vector2(clampf(p.x,168,1112),clampf(p.y+11,214,635))
	var delta := target-anchor
	var t := v(delta.x,-delta.y*0.8,delta.y*0.6)+VIEW*355
	var pivot := at(anchor.x,anchor.y)
	var scale := 0.79/toy_scale(_carried)
	var carry := Transform3D(Basis.from_scale(Vector3.ONE*scale),t+pivot*(1.0-scale))
	for link in _links:
		link[0].set_instance_transform(link[1],carry*link[2])

func stop_drag() -> void:
	for link in _links:
		link[0].set_instance_transform(link[1],link[2])
	_links.clear()
	_carried = -1

func animate_frame(dt:float, enabled:bool) -> bool:
	if _carried>=0:
		return false
	if _remaining<=0.0:
		if _frozen:
			return false
		rest()
		return true
	_remaining = maxf(0.0,_remaining-dt)
	_frozen = false
	return move(dt,enabled)

# 剧场沿用小镇的模具。把每件玩具的身体和零件作为一组移动，底座和场地留在原处。
var _players:Array=[]
var _poses_live:Array=[]
var _steps:Array=[]
var _bounds:Array=[]
var _cheers:Array=[]
var _needs_pose:=false
const REST:=Transform3D.IDENTITY

static func stage_foot(i:int) -> Vector2:
	return Vector2(280+240*i,422)

func build_cast(district:int,cards:Array) -> void:
	_reset_pieces()
	_district(district,13)
	for i in 4:
		var foot:=stage_foot(i)
		var p:=at(foot.x,foot.y)
		# 小舞台一圈脚灯和边饰，用不同的铜托装下四位演员。
		var trim:int=[0xff9265,0x59d5bf,0xffcb46,0xcc9aff][i]
		disk(p+v(0,1),101,4,53,trim)
		for side in [-1,1]:
			var wing:=p+v(86*side,7,14)
			disk(wing,10,4,8,0xb36f41)
			bead(wing+v(0,6),9,0xffed9e,0.96)
		_exhibit(i,cards[i],0.0,foot,1.0)
		_players.append([])
		_poses_live.append(REST)
		_steps.append(foot)
		_cheers.append(-1.0)
		_bounds.append(p)
	for g in range(1,_motion_sources.size()):
		var index:int=_motion_sources[g]
		if index in [0,1,2,3]:_players[index].append(g)
	_piece=-1

func cast_greet(i:int) -> void:
	if i<0 or i>=_players.size():return
	_cheers[i]=0.0
	_needs_pose=true

func cast_pose(i:int,foot:Vector2,k:float,roll_r:float,yaw_r:float) -> void:
	if i<0 or i>=_players.size():return
	var pivot:Vector3=_bounds[i]
	# 正交相机下沿屏幕平面移动，向上飞起时仍处于背景景物前方。
	var delta:=foot-stage_foot(i)
	var offset:=FACE*Vector3(delta.x,-delta.y,0.0)
	var angle:=Basis(VIEW,roll_r)*yaw(yaw_r)
	var shape:=angle*Basis.from_scale(Vector3.ONE*k)
	var lift:=maxf(0.0,-delta.y)*0.52
	var target:=Transform3D(shape,pivot+offset+VIEW*lift-shape*pivot)
	if _poses_live[i]==target and _cheers[i]<0.0:return
	_poses_live[i]=target
	_steps[i]=foot
	_cheers[i]=-1.0
	_needs_pose=true

func cast_rest() -> void:
	for i in _players.size():
		cast_pose(i,stage_foot(i),1.0,0.0,0.0)

func cast_frame(dt:float,enabled:bool) -> bool:
	var changed:=false
	for i in _players.size():
		if not _needs_pose and _cheers[i]<0:continue
		var frame:Transform3D=_poses_live[i]
		if _cheers[i]>=0.0:
			var t:float=minf(1.0,_cheers[i]+dt/0.82) if enabled else 1.0
			_cheers[i]=t if t<1.0 else -1.0
			if t<1.0:
				var anchor:Vector3=_bounds[i]
				var bounce:=Basis(VIEW,0.16*sin(TAU*t))
				var greeting:=Transform3D(bounce,anchor+Vector3.UP*(33.0*sin(PI*t))-bounce*anchor)
				frame=frame*greeting
		for g in _players[i]:
			if _transforms[g]!=frame:
				# 跳过小镇里单个触点的过滤，允许多个演员同步谢幕。
				super._set_motion(g,frame)
				changed=true
	_needs_pose=false
	return changed
