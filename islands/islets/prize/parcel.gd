extends "res://islets/workshop.gd"
## 礼盒单独合批。每块丝带都有自己的局部支点，动作只替换批次内的变换。
enum Piece { BODY=1, FRONT, BACK, RIGHT, LEFT, COVER, CROSS, LOOP_R, LOOP_L, END_R, END_L, KNOT }
const CLOSED_AXIS := Vector3(0,-58,0)
const RESTING := Transform3D(Basis(Vector3(0.002,0,0),Vector3(0,0.002,0),Vector3(0,0,0.002)),Vector3(0,-50,0))
const PAPER := {"paint":0xef546a,"math":0x18b8ac,"english":0x9967e2}
var _tools := {}
var _paper := CORAL
var _shine := HONEY
var _silk := GOLD
var _edge_light := CREAM
var _royal := false

func _mold(kind:Mold) -> Mesh:
	if kind!=Mold.TRAY and kind!=Mold.HALO:
		return super._mold(kind)
	if _tools.has(kind):
		return _tools[kind]
	# 沿盒底、盒壁、圆润卷边、内壁和内底车出空心礼盒，打开后能看到内衬。
	if kind==Mold.TRAY:
		_tools[kind] = _turn([Vector2(0,-1),Vector2(0.87,-1),Vector2(0.941,-0.977),
				Vector2(0.979,-0.935),Vector2(1,-0.84),Vector2(1,0.872),Vector2(0.993,0.945),
				Vector2(0.964,0.989),Vector2(0.931,1),Vector2(0.895,0.98),Vector2(0.871,0.927),
				Vector2(0.867,0.87),Vector2(0.867,-0.714),Vector2(0.837,-0.785),Vector2(0.77,-0.82),
				Vector2(0,-0.82)],44,Mold.BRICK)
	else:
		# 蝴蝶结是有开口的宽绸圈。截面外沿留一圈细小倒角接住高光。
		_tools[kind] = _turn([Vector2(0.79,-0.90),Vector2(0.82,-0.98),Vector2(0.93,-1),
				Vector2(0.98,-0.86),Vector2(1,-0.53),Vector2(1,0.63),Vector2(0.99,0.84),
				Vector2(0.95,0.99),Vector2(0.84,1),Vector2(0.78,0.91),Vector2(0.77,0.66),
				Vector2(0.77,-0.65),Vector2(0.79,-0.90)],32,Mold.HALO)
	return _tools[kind]

func _part(number:Piece,pivot:Vector3) -> void:
	moving(Motion.FIXED,pivot)
	assert(motion==number)

func build_case(subject:String,tier:int) -> void:
	reset()
	_royal = tier==2
	_paper = 0xffaf39 if _royal else PAPER[subject]
	_shine = mix_color(_paper,CREAM,0.26)
	_silk = 0xef4866 if _royal else 0xffc434
	_edge_light = mix_color(_silk,MILK,0.53)
	_body()
	_top()
	_bow()

func _body() -> void:
	_part(Piece.BODY,CLOSED_AXIS)
	shade(v(2,-59.0,1),70,45,0.24)
	_put(Mold.TRAY,v(0,-24),v(52,34,40),_paper,Basis.IDENTITY,0.56)
	box(v(0,-51),44,2.1,33,mix_color(_paper,0x61254a,0.31))
	# 盒身压出奶油色星点，前后带子均伸到盒底。
	for s in [-1,1]:
		for i in 3:
			var p := v(s*(25+8*(i%2)),-8-16*i,40)
			if i==1:
				star(p,6.5,_edge_light,Basis.IDENTITY)
			else:
				bead(p,2.7,_shine)
		for k in 2:
			bead(v(51.2*s,-12-22*k,16),3.6,_shine)
	fixed()
	for s in [1,-1]:
		_part(Piece.FRONT if s>0 else Piece.BACK,v(0,-24,40*s))
		box(v(0,-24,40*s),10.2,33.6,1.52,_silk)
		for side in [-1,1]:
			box(v(7.4*side,-24,41.6*s),0.7,32,0.46,_edge_light)
		if s>0:
			coin(v(0,-21,44),16.7,3.4,mix_color(_silk,BROWN,0.31))
			coin(v(0,-21,47),15.1,3.2,MILK)
			if _royal:
				star(v(0,-21,51.7),11.9,HONEY,Basis.IDENTITY,0.93)
			else:
				heart(v(0,-21,50.4),12.1,ROSE)
		fixed()
	for s in [1,-1]:
		_part(Piece.RIGHT if s>0 else Piece.LEFT,v(52*s,-24))
		box(v(52*s,-24),1.5,33.7,9.1,_silk)
		box(v(53.5*s,-24,6.7),0.48,32,0.73,_edge_light)
		fixed()

func _top() -> void:
	_part(Piece.COVER,v(0,17))
	box(v(0,15.8),56.2,10.5,44.2,mix_color(_paper,0x733749,0.15))
	box(v(0,18.5),56.7,9.6,44.6,_shine)
	box(v(0,24.9),54.4,4.1,43.1,mix_color(_shine,MILK,0.16))
	for s in [-1,1]:
		box(v(26*s,18.1,44.8),10,1,0.48,mix_color(_shine,MILK,0.40))
	fixed()
	_part(Piece.CROSS,v(0,17))
	box(v(0,28.8),56.9,1.4,9.1,_silk)
	box(v(0,29.1),10.5,1.9,44.8,_silk)
	for s in [-1,1]:
		box(v(0,17.9,44.7*s),10.5,12.2,1.6,_silk)
		box(v(56.8*s,17.9),1.6,12.2,9.3,_silk)
		box(v(7.8*s,31.1),0.72,0.6,44.2,_edge_light)
		for u in [-1,1]:
			box(v(7.8*s,17.9,46.2*u),0.72,11.9,0.6,_edge_light)
	fixed()

func _bow() -> void:
	for side in [1,-1]:
		var p := v(22*side,47,1)
		_part(Piece.LOOP_R if side>0 else Piece.LOOP_L,p)
		var rot := roll(0.46*side)*yaw(-0.19*side)*tilt(PI/2)
		_put(Mold.HALO,p,v(24.8,9.3,16.1),_silk,rot,0.78)
		egg(p+v(-6*side,12,8),7.3,1.55,1.8,_edge_light,roll(0.39*side))
		fixed()
	for side in [1,-1]:
		var tail := v(18*side,34.1,20)
		_part(Piece.END_R if side>0 else Piece.END_L,tail)
		var axis := yaw(0.74*side)*tilt(0.15)
		box(tail,7.2,2.6,20.2,_silk,axis)
		for i in [-1,1]:
			box(tail+axis*v(3.4*i,0,17),3.85,2.6,7.2,_silk,axis*yaw(-0.32*i))
		fixed()
	_part(Piece.KNOT,v(0,39,7))
	egg(v(0,39,7),13.5,12.1,12.3,_silk,roll(0.17))
	star(v(-1,40,18.7),7.2,MILK,Basis.IDENTITY,0.96)
	fixed()

func _change(number:Piece,shift:Vector3,b:Basis,scale:Vector3) -> void:
	var target := RESTING
	if scale.x>0.006 and scale.y>0.006:
		var pivot:Vector3 = groups[number].pivot
		var axes := b*Basis.from_scale(scale)
		target = Transform3D(axes,pivot+shift-axes*pivot)
	if _transforms[number]!=target:
		_set_motion(number,target)

func _flight(number:Piece,shift:Vector3,axes:Basis,size:float) -> void:
	_change(number,shift,axes,Vector3.ONE*size)

func show_at(t:float) -> void:
	_base.visible = t<0.95
	if not _base.visible:
		return
	# 下压蓄力时底边固定。后续盒身收拢进展台，丝带、盖子和内衬分别离开。
	var press := sin(PI*clampf(t/0.265,0,1))
	var tilt_box := sin(2*PI*clampf(t/0.32,0,1))*0.039
	var axes := roll(tilt_box)*tilt(0.242)*yaw(-0.237+0.055*smoothstep(0.19,0.74,t))
	var zoom := 1.0+0.108*(1-smoothstep(0.09,0.37,t))
	var stretch := Basis.from_scale(v(1+0.036*press,1-0.094*press,1+0.036*press)*zoom)
	_base.transform = Transform3D(FACE*axes*stretch,FACE*v(0,-5.3*press))
	var flatten := smoothstep(0.43,0.86,t)
	var sink := 1-smoothstep(0.76,0.94,t)
	_change(Piece.BODY,v(0,-4*flatten),Basis.IDENTITY,v(1+0.12*flatten,1-0.85*flatten,1)*sink)
	for s in [1,-1]:
		var loose := smoothstep(0.14,0.52,t)
		_flight(Piece.FRONT if s>0 else Piece.BACK,
				v(-26*s*loose,9*sin(PI*loose),29*s*loose),tilt(1.35*s*loose)*roll(0.55*s*loose),1-loose)
		_flight(Piece.RIGHT if s>0 else Piece.LEFT,v(24*s*loose,14*sin(PI*loose),0),
				roll(-1.28*s*loose),1-loose)
		var wing := smoothstep(0.09,0.465,t)
		_flight(Piece.LOOP_R if s>0 else Piece.LOOP_L,
				v(54*s*wing,13*sin(PI*wing)-8*wing,6*wing),roll(-1.26*s*wing)*tilt(1.52*wing),1-wing)
		var flutter := smoothstep(0.12,0.48,t)
		_flight(Piece.END_R if s>0 else Piece.END_L,
				v(56*s*flutter,-9*flutter,12*flutter),yaw(2.34*s*flutter)*roll(-1.6*s*flutter),1-flutter)
	var knot := smoothstep(0.085,0.376,t)
	_flight(Piece.KNOT,v(5*knot,29*knot,14*knot),roll(1.9*knot),1-knot)
	var lift := smoothstep(0.205,0.715,t)
	var size := 1-smoothstep(0.28,0.70,t)
	var translation := v(7*lift,38*sin(2.4*lift),-48*lift)
	var rotate_lid := roll(0.39*lift)*tilt(-0.92*lift)*yaw(0.67*lift)
	_flight(Piece.COVER,translation,rotate_lid,size)
	_flight(Piece.CROSS,translation+v(0,17*lift,0),rotate_lid,size*(1-smoothstep(0.18,0.49,t)))
