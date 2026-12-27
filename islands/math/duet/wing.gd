extends "res://math/duet/tokens.gd"
## 桥翼以各自的岸边铰链为原点。平台长度和升桥斜边长分开，车轮接触面始终从零高起。
var stamp:=[]
var numerals:=[]
var glints:=[]
var size:=0.0

func make(run,info:Dictionary) -> void:
	reset()
	stamp=info.stamp.duplicate()
	numerals=[]
	glints=[]
	var card=run.card
	var side:int=info.side
	var dir:=Mech.direction(side)
	var slot:int=info.slot
	var n:int=card.value(side,slot)
	var hue:int=Rules.COLORS[run.paints[side]] if run.free_build() else Layout.SIDE[side]
	size=info.length
	var mid:=dir*size*.5
	var skin:=mix_color(hue,WHITE,.13)
	var unit:int=card.unit(side) if card.kind=="gap" else 1
	var cells:int=info.cells/unit
	var step:=size/cells
	box(v(mid,-17.4),size*.5,9.34,Mech.DECK-1,FRAME[side])
	box(v(mid,-10.1),size*.5,7.52,Mech.DECK,hue)
	box(v(mid,-6.78),size*.5,4.72,Mech.DECK-3.41,NUT)
	for i in cells:
		var x:=dir*step*(i+.5)
		_timber(x,step,i,skin,card.world==Rules.FABRIC and not run.free_build())
		if card.kind in ["gap","free"]:
			var r:=minf(18.3,step*.35)
			var q:=v(x,-12.3,Mech.DECK+1.83)
			moving(Motion.PIN,q)
			glints.append(motion)
			begin(q,FACE)
			box(Vector3.ZERO,r*1.21,r*1.3,3,FRAME[side])
			plate_coin(v(0,0,3),r*1.2,3.1,MILK)
			if run.free_build():badge(run.decor[side],v(0,0,8),r)
			elif card.world==Rules.FABRIC:
				for j in unit:plate_coin(v((j-(unit-1)*.5)*13,0,7),4.31,2,hue)
			else:token(card.world,side,v(0,0,9),r)
			end()
			fixed()
	_rail(hue,dir)
	# 连接片安装到桥面下缘，行车时不会穿过车轴。
	var end_x:=dir*(size-6)
	box(v(end_x,-11,0),6,10,Mech.DECK-3,0xffc74b)
	box(v(end_x,-17,0),5.7,4.6,Mech.DECK-1,NUT)
	if card.kind=="raise":
		_lift(card.world,side,n,hue)
	elif card.kind=="beacon":
		for i in 3:
			var x:float=dir*(2.5-i)*size/3.0
			var q:=v(x,5,-53)
			disk(q,14.1,2.8,10.4,TEAL)
			if i+1==n:
				begin(q+v(0,28),FACE)
				lantern(Vector3.ZERO,26.0)
				end()
			else:
				disk(q+v(0,3),7.62,2.71,7.8,MILK)
	elif not card.kind in ["gap","free"]:
		_face(card,side,slot,n,hue)
	if card.kind=="beacon":_signal(dir)

func _timber(x:float,step:float,i:int,tone:int,fabric:bool) -> void:
	var grain:=0xffd495 if i%2 else 0xf8c480
	if fabric:grain=mix_color(tone,WHITE,.39 if i%2 else .22)
	var half:=step*.5
	box(v(x,-3.19),half-.64,3.19,Mech.DECK-3.15,grain)
	for edge in [-1,1]:
		var z:float=edge*(Mech.DECK-13)
		box(v(x,-.33,z),half-3.3,1.2,3.38,tone)
		var studs:=maxi(1,floori(step/24)) if fabric else 2
		for j in studs:
			var xx:=x+(j-(studs-1)*.5)*(step/studs)
			if fabric:box(v(xx,.9,z),4.96,1.07,1.36,WHITE)
			else:disk(v(xx,.96,z),2.64,1.34,2.64,LEMON)
	if not fabric:
		box(v(x,.13),minf(13.0,step*.28),.27,1.87,MILK)
		for k in [-1,1]:
			box(v(x-.11*half,.04,k*32),half*.54,.079,.91,mix_color(grain,NUT,.17))

func _rail(hue:int,dir:int) -> void:
	var count:=maxi(1,ceili(size/106))
	var edge:=Mech.DECK-2.0
	for j in count+1:
		var x:float=dir*lerpf(7,size-7,float(j)/count)
		rod(v(x,-6,-edge),v(x,25,-edge),4.92,hue,true)
		bead(v(x,27,-edge),5.61,LEMON)
		if j<count:
			var next:float=dir*lerpf(7,size-7,(j+1.0)/count)
			rod(v(x,19,-edge),v(next,19,-edge),3.62,WHITE)
			rod(v(x,11,-edge),v(next,11,-edge),2.43,hue)
	# 近侧保留低矮的包边，不挡车轮和卷扬标记。
	rod(v(5*dir,1,edge),v((size-5)*dir,1,edge),2.72,hue,true)

func _lift(world:int,side:int,n:int,hue:int) -> void:
	var dir:=Mech.direction(side)
	var x:=dir*(size-17)
	rod(v(x,0,-52),v(x,27,-52),3.05,MOSS)
	if world==Rules.BLOOMS:
		begin(v(x,32,-54),FACE,1.41)
		_bud(0xec568c if side==0 else 0x9b6ae1)
		end()
	else:
		bead(v(x,29,-53),10.7,LEMON,1)
	# 桥身标出本次升起的层数。台座本身固定在水面上，调节时不重复计数。
	begin(v(dir*size*.54,-12.0,68),FACE)
	box(Vector3.ZERO,64,21,5,FRAME[side])
	box(v(0,0,3),61,17.7,4,MILK)
	for i in n:box(v(24.4*(i-(n-1)*.5),0,8),9.15,8.86,2.86,hue)
	end()

func _face(card,side:int,slot:int,n:int,hue:int) -> void:
	var dir:=Mech.direction(side)
	var width:=size*.452
	var p:=v(dir*size*.5,-14.3,68)
	if card.world==Rules.WEATHER:
		p=v(dir*(size-33),-36,69)
		begin(p,FACE)
		box(Vector3.ZERO,26,49,3.6,FRAME[side])
		box(v(0,0,3),22.85,46.2,3.6,WHITE)
		for i in 4:
			var y:float=(i-1.5)*21.4
			plate_coin(v(0,y,6.3),9.45,1.46,0xeee7d8)
		bunch(card,side,n,v(0,0,9),23,85.6)
		end()
		return
	begin(p,FACE)
	if card.kind=="clock":
		dial(n,v(0,-3,3),40.2)
	elif card.kind in Rules.SEALS:
		plate_coin(Vector3.ZERO,38.2,6,FRAME[side])
		plate_coin(v(0,0,4),35.1,6,MILK)
		jewel(n,v(0,0,12),27.34,true)
	else:
		box(Vector3.ZERO,width,33,4.8,FRAME[side])
		box(v(0,0,3),width-4,29.75,4.2,MILK)
		if card.kind in Rules.STRANDS or card.kind=="stations":
			var elements:Array=card.stripe(side,slot)
			box(v(0,0,7.21),width-13.4,3.21,1.1,APRICOT)
			for i in 3:
				var mark:=v((i-1)*size/3.36,0,9)
				plate_coin(mark,24.16,3.74,mix_color(hue,WHITE,.64))
				if card.kind=="stations":
					plate_coin(mark+v(0,0,2.9),20.71,2.6,WHITE)
					numerals.append([pose*(mark+v(0,0,6)),str(elements[i])])
				else:jewel(elements[i],mark+v(0,0,4),17.9)
		elif card.kind in Rules.ITEMS:
			bunch(card,side,n,v(0,0,8),2*width-27,47)
	end()

func _signal(dir:int) -> void:
	var p:=v((size-17)*dir,3,50)
	disk(p,8.5,3,7.83,GOLD)
	bead(p+v(0,7),5.8,WHITE,.95)

func pulse(car_x:float,alive:bool) -> void:
	# 只在轮轴走到这一格时抬起对应的小标记，按实际距离控制，不用固定节拍猜位置。
	if _base==null:return
	for id in glints:
		var peg:Vector3=groups[id].pivot
		var d:=absf(car_x-(_base.transform*peg).x)
		var lift:=Mech.unit(1.0-d/54.0) if alive else 0.0
		if lift==0:
			group_pose(id,Transform3D.IDENTITY)
		else:
			var grow:=Basis.from_scale(Vector3.ONE*(1.0+.17*lift))
			group_pose(id,Transform3D(grow,peg+FACE.y*lift*6.1-grow*peg))
