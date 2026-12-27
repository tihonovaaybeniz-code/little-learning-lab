extends "res://islets/pottery.gd"
## 候选零件和锁到桥上的实物共用模具，所有图案在自己的正面坐标里造型。
## 数量按组排布，长布片、成串面包和三块一组的蛋糕保留成组边界。
const Rules=preload("res://math/duet/plans.gd")
const Layout=preload("res://math/duet/layout.gd")
const Mech=preload("res://math/duet/mechanism.gd")
const NUT:=0x85442d
const TEAL:=0x22656a
const WHITE:=0xfffbec
const APRICOT:=0xffd29a
const LEATHER:=0xa75a42
const PLUM:=0x543657
const PLANK:=0xf2b668
const MOSS:=0x267959
const FRAME:=[0xae3a3c,0x195877]

static func v(x:float,y:float,z:float=0) -> Vector3:
	return Vector3(x,y,z)

func plate_coin(p:Vector3,r:float,d:float,c:int,shine:float=.46) -> void:
	disk(p,r,d,r,c,tilt(PI*.5),shine)

func _bud(c:int) -> void:
	for i in 5:
		var turn:=roll(i*TAU/5)
		egg(turn.y*7,4.3,5.3,3,c,turn)
	plate_coin(v(0,0,2),4.8,2.5,LEMON)

func _drop() -> void:
	egg(v(0,-2),8,8,5,OCEAN)
	cone(v(0,4),7.75,7.5,4.6,OCEAN)
	egg(v(-2.2,-2,4.7),1.8,2.55,.9,SKY,roll(-.44))

func _fit_apple() -> void:
	rod(v(0,4),v(1,11),1.52,NUT)
	egg(v(4.2,8,1),5.3,2.24,1.9,MOSS,roll(.51))
	for s in [-1,1]:egg(v(3*s,-1),6.9,8.7,5.6,0xe53b4c,roll(-s*.27))
	egg(v(-4,2,5.3),1.5,2.3,.85,0xffdb9c,roll(-.4))

func _carrot() -> void:
	begin(Vector3.ZERO,roll(-.43))
	cone(v(0,-2),6.3,9.2,5.6,0xf48126,roll(PI))
	egg(v(0,4),6.2,4,5,0xff922a)
	for i in 2:egg(v(0,1-i*4,5-i*1.3),2.8,.78,.58,0xbb4e1c)
	for s in [-1,1]:egg(v(s*2.6,9),2.4,5.4,2.2,MOSS,roll(-s*.48))
	end()

func _bug() -> void:
	egg(v(0,-2),7.4,8.3,5.5,0xe5891f)
	egg(v(0,-2,2),6.1,7.2,4.1,LEMON,Basis.IDENTITY,1)
	for s in [-1,1]:egg(v(6*s,3),3.23,5.6,2.11,MINT,roll(-s*.77))
	bead(v(0,7,1),4.4,TEAL)
	bead(v(-2,-1,6),1.67,WHITE)

func _acorn() -> void:
	egg(v(0,-2),7.3,8.8,6.8,0xe4963e)
	egg(v(0,4),8.9,5.1,7.75,NUT)
	rod(v(0,5),v(3,11),1.47,MOSS,true)
	egg(v(-2,-2,6.23),1.35,2.1,.8,0xffdd97,roll(-.17))

func _bagel() -> void:
	hoop(Vector3.ZERO,10,10,0xd66c26,Basis.IDENTITY)
	hoop(v(0,0,.5),7.8,7.8,0xf4a33b,Basis.IDENTITY)
	hoop(v(0,0,1),5.9,5.9,HONEY,Basis.IDENTITY)
	for i in 3:
		var a:=.7+2*i
		egg(v(cos(a)*8,sin(a)*8,2),1.8,.8,.6,MILK,roll(a*.3))

func _cake() -> void:
	box(v(0,-6),9.6,4.6,6,0xdb7e3f)
	box(v(0,-3),9.6,1.84,6.2,0xffedb8)
	box(v(0,.6),9.6,2.42,6,0xe75f69)
	box(v(0,3.56),10.1,2.31,6.55,WHITE)
	bead(v(0,7.2),4.2,ROSE)
	egg(v(3.3,9,2),2.7,1.53,.88,MOSS,roll(.66))

func _sun() -> void:
	for i in 8:
		var a:=roll(TAU*i/8.0)
		egg(a.y*8.7,1.31,2.8,1.29,0xdb721b,a)
	plate_coin(Vector3.ZERO,6.8,3,0xf89c1d)
	plate_coin(v(0,0,2.2),5,1.5,LEMON)

func _weight() -> void:
	hoop(v(0,6),4.33,4.41,TEAL,Basis.IDENTITY)
	box(v(0,-3),8.5,6.1,5.7,0x445c7b)
	box(v(0,-.8),7.4,5,5.06,0x6a91a8)
	plate_coin(v(0,-3,5.73),2.2,.7,LEMON)

func token(world:int,side:int,p:Vector3,size:float) -> void:
	begin(p,Basis.IDENTITY,size/11.0)
	match world:
		0:_fit_apple()
		1:_carrot()
		4:_bug()
		9:_acorn()
		11:
			star(Vector3.ZERO,11.8,NUT,Basis.IDENTITY)
			star(v(0,0,2),10.3,GOLD,Basis.IDENTITY)
			bead(v(0,0,4.14),2.1,ROSE)
		12:
			plate_coin(Vector3.ZERO,10,3,0x66bedf)
			plate_coin(v(0,0,2.3),8,2.2,0xb0e8f9)
			hoop(v(0,0,3.2),9,9,0x5294ce,Basis.IDENTITY)
			egg(v(-4,3,5),1.79,2.8,1,WHITE,roll(-.53))
		13:_bagel()
		18:_drop()
		19:_weight()
		21:_cake()
		22:
			if side==0:_sun()
			else:_drop()
		23:star(Vector3.ZERO,11,GOLD,Basis.IDENTITY,.98)
		_:plate_coin(Vector3.ZERO,7,3,GOLD)
	end()

func jewel(index:int,p:Vector3,r:float,seal:bool=false) -> void:
	var tint:int=Rules.SEAL_COLORS[index/3] if seal else Rules.SYMBOLS[index%3]
	var rim:=mix_color(tint,NUT,.29)
	var size:=r*.81
	match index%3:
		0:
			plate_coin(p,r,r*.23,rim)
			plate_coin(p+v(0,0,r*.19),r*.91,r*.21,tint)
		1:
			box(p,size,size,r*.21,rim)
			box(p+v(0,0,r*.17),size*.91,size*.91,r*.21,tint)
		2:
			star(p,r*1.12,rim,Basis.IDENTITY)
			star(p+v(0,0,r*.18),r,tint,Basis.IDENTITY)
	egg(p+v(-r*.22,r*.23,r*.41),r*.21,r*.10,r*.05,mix_color(tint,WHITE,.55),roll(.41))

func badge(index:int,p:Vector3,size:float) -> void:
	begin(p,Basis.IDENTITY,size/11.0)
	match index:
		0:_bud(0xe85c7d)
		1:star(Vector3.ZERO,11,GOLD,Basis.IDENTITY)
		2:
			for s in [-1,1]:egg(v(3.16*s,0),5.2,10.2,3.06,0xe04645,roll(-.66*s))
		3:
			egg(v(0,0),6.5,11.6,3.2,LEAF,roll(-.61))
			rod(v(-5,-7,3),v(4,5,3),1.11,MOSS,true)
	end()

func bunch(card,side:int,n:int,p:Vector3,w:float,h:float) -> void:
	if n==0:
		hoop(p,minf(w,h)*.19,minf(w,h)*.24,0x8a929a,Basis.IDENTITY)
		return
	var unit:int=card.unit(side)
	var vertical:bool=card.world==Rules.WEATHER
	var rows_count:=unit if unit>1 else (2 if n>3 and w<180 else 1)
	var cols:=ceili(float(n)/rows_count)
	if vertical:
		rows_count=n
		cols=1
	var diameter:=minf(w/cols,h/(4.0 if vertical else rows_count))
	var radius:=diameter*.394
	for i in cols:
		var x:=p.x+(i-(cols-1)*.5)*diameter
		if unit>1:
			box(v(x,p.y,p.z-2),diameter*.43,diameter*unit*.49,2,0xffdb9f)
			box(v(x,p.y,p.z-.6),diameter*.375,diameter*unit*.455,1.2,WHITE)
		for j in rows_count:
			if i*rows_count+j>=n:break
			var y:=p.y+(j-(3 if vertical else rows_count-1)*.5)*diameter
			token(card.world,side,v(x,y,p.z+1.74),radius)

func dial(half_hours:int,p:Vector3,r:float) -> void:
	begin(p,Basis.IDENTITY,r/39)
	plate_coin(Vector3.ZERO,39,5,TEAL)
	plate_coin(v(0,0,4),36,4,0xf7ad37)
	plate_coin(v(0,0,7),32.85,3,WHITE)
	for i in 12:
		var a:=roll(-TAU*i/12.0)
		var major:=i%3==0
		var mark:=a.y*(27.5 if major else 29.2)+v(0,0,10.4)
		box(mark,1.9 if major else 1.1,3.3 if major else 1.71,1.16,TEAL,a)
	var hour:=roll(-TAU*half_hours/24.0).y
	var minute:=roll(-PI*float(half_hours%2)).y
	rod(v(0,0,12.23),hour*15.35+v(0,0,12.23),3.2,ROSE,true)
	rod(v(0,0,16),minute*23+v(0,0,16),1.92,OCEAN,true)
	bead(v(0,0,17.65),4.61,TEAL)
	bead(v(0,0,20.54),2.35,LEMON)
	end()

func lantern(p:Vector3,r:float) -> void:
	begin(p,Basis.IDENTITY,r/16)
	disk(v(0,-15),10.6,3.35,9.6,TEAL)
	disk(v(0,-8),6.7,6.58,6.62,ROSE)
	egg(v(0,2),9.4,10.04,7,LEMON,Basis.IDENTITY,1)
	for side in [-1,1]:rod(v(side*7,-5,3),v(side*7,10,3),1.39,NUT)
	cone(v(0,12),12.55,6.1,10.23,0xdd4c3d)
	bead(v(0,19),2.32,LEMON)
	end()

func group_pose(id:int,xf:Transform3D) -> void:
	if _base!=null and _transforms[id]!=xf:_set_motion(id,xf)

func spin_about(id:int,axis:Vector3,angle:float,shift:=Vector3.ZERO) -> void:
	var center:Vector3=groups[id].pivot
	var rotation:=Basis(axis,angle)
	group_pose(id,Transform3D(rotation,center+shift-rotation*center))

func place(xf:Transform3D) -> void:
	if _base!=null:_base.transform=xf
