extends "res://math/coach/kit.gd"
## 工具盘和小夹爪各自合批。手指或夹爪取走哪件工具，就移动那一组实例。
func table(b:B,l:L,finished:bool) -> void:
	start(b)
	if b.second:shade(at(L.BEFORE.x,285),85,31)
	if finished:shade(at(L.ANOTHER.x,670),88,32)
	elif not l.shelf.is_empty():shade(at(640,665),l.shelf.size()*90,34)
	face_plane()
	if b.second:
		chip(p(L.BEFORE+Vector2.DOWN*41,-23),81,10,7,PLANK)
		var seal:=p(L.BEFORE+Vector2(54,39),9)
		cap(seal,21,MINT)
		rod(seal+v(-9,0,9),seal+v(-2,-7,9),3,WHITE,true)
		rod(seal+v(-2,-7,9),seal+v(11,8,9),3,WHITE,true)
	if finished:
		var here:=p(L.ANOTHER)
		knob(here,63,PINE)
		_arc(here+v(0,0,24),35,true)
		badge(0,here+v(0,0,24),17)
	else:
		if not l.shelf.is_empty():
			var span:float=(l.shelf.size()-1)*86+79
			chip(q(640,609),span,64,13,PLANK)
			for i in l.shelf.size():
				var mid:=p(l.shelf[i],18)
				cap(mid,55,MILK)
				joint(L.TRAY+i,mid)
				stack_tool(b,i,mid+v(0,0,19))
				fixed()
		if b.world==B.CLOCK:
			var pin:=p(L.SPRING)
			knob(pin,62,HONEY)
			for s in [-1,1]:hoop(pin+v(s*21,10,34),19,19,PEARL,Basis.IDENTITY)
			rod(pin+v(0,-26,35),pin+v(0,13,35),8,PEARL,true)
		if not b.prior.is_empty():
			var n:=p(L.REWIND)
			knob(n,53,PEACOCK)
			_arc(n+v(0,0,22),28,false)
	end()

func knob(here:Vector3,r:float,hue:int) -> void:
	cap(here,r,PEARL,10)
	cap(here+v(0,0,12),r*.88,hue,8)
	egg(here+v(-r*.37,r*.51,22),r*.18,r*.049,2,mix_color(hue,WHITE,.52),roll(.51))

func _arc(here:Vector3,r:float,again:bool) -> void:
	var last:Vector3
	var duration:=TAU*.80 if again else PI*1.29
	for i in 17:
		var dir:=roll(duration*(i/16.0-1)+.92)
		var point:=here+dir.y*r
		if i>0:rod(last,point,5.1,PEARL,true)
		last=point
	rod(last,last+v(-1,19),5.1,PEARL,true)
	rod(last,last+v(20,-3),5.1,PEARL,true)

func robot() -> void:
	reset()
	drives=[]
	face_plane()
	# 两个软夹片的转轴在脸颊下方，合拢时只碰工件边缘。
	for s in [-1,1]:
		var hinge:=v(s*28,-16)
		joint(s+30,hinge)
		rod(hinge,v(31*s,-42),9,STEEL,true)
		rod(v(31*s,-42),v(16*s,-57),9,HONEY,true)
		bead(v(15*s,-57),9,BISCUIT)
		fixed()
		plate_coin(v(53*s,4),14,8,GOLD)
	rod(v(0,30),v(11,60),4,TEAL,true)
	bead(v(11,61),11,CHERRY)
	egg(v(0,5,14),59,44,27,PEARL)
	egg(v(0,6,30),49,33,19,PEACOCK)
	for s in [-1,1]:
		egg(v(s*19,9,49),5,10,4,LEMON,Basis.IDENTITY,1)
		egg(v(s*31,-4,44),6,3,4,PINK)
	for s in [-1,1]:rod(v(s*6,0,51),v(0,-5,51),2,WHITE,true)
	end()

func fly(mid:Vector2,grasp:float,lean:float) -> void:
	if _base==null:return
	place(Transform3D(Basis(VIEW,lean),FACE*p(mid,320)))
	for s in [-1,1]:spin_about(1 if s==-1 else 2,VIEW,-s*grasp*.28)
