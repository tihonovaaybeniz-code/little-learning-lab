extends "res://math/invention/clay.gd"
## 每一片花瓣都有各自的朝向和折叠轴。水滴落下才会逐步舒展，花盆另存花种。
const SPECIES:=[
	[0xff7c96,0xffc0b0,7,13.6,20.5],
	[0xffb23c,0xffdd73,9,10.5,21.5],
	[0x9c83e6,0xddb4ff,6,15.3,20.0],
	[0x49b4df,0x93e8fa,8,11.7,21.0],
	[0xfc7256,0xffae7f,5,16.4,21.5],
	[0xf9f5dc,0xffdab0,10,9.6,21.8]
]
var blooms:=[]
var petals:=[]
var centers:=[]
var foliage:=[]

func make(run:Work,ui:Layout) -> void:
	reset()
	blooms=[]
	petals=[]
	centers=[]
	foliage=[]
	for k in run.flowers.size():
		var style:Array=SPECIES[run.flowers[k]]
		begin(Layout.surface(ui.bed(k),5),FACE,ui.plant_scale())
		_stem()
		_blossom(style)
		end()

func _stem() -> void:
	rod(v(0,-74),v(-3,-38),5.7,TWIG,true)
	rod(v(-3,-38),v(0,1),5.5,TWIG,true)
	rod(v(-2.6,-72,3),v(-4,-37,3),1.7,FERN,true)
	var pair:=[]
	for side in [-1,1]:
		var start:=v(-2,-59+side*4,3)
		moving(Motion.SPROUT,start)
		pair.append(motion)
		leaf(start+v(20*side,10),24.7,-side*1.11,FERN if side>0 else 0x56ae62)
		fixed()
	foliage.append(pair)

func _blossom(style:Array) -> void:
	var petals_here:=[]
	moving(Motion.SPROUT)
	blooms.append(motion)
	coin(v(0,0,-1),18.0,8,TWIG)
	for i in style[2]:
		var angle:float=TAU*i/style[2]
		var radial:=roll(angle)
		begin(Vector3.ZERO,radial)
		moving(Motion.SPROUT,v(0,6,1))
		petals_here.append([motion,FACE*radial.x])
		egg(v(0,24),style[3],style[4],8.4,style[0])
		egg(v(0,23,3.4),style[3]*.89,style[4]*.88,6.53,style[1])
		egg(v(-2.9,30,8.4),2.0,4.73,1.04,mix_color(style[1],MILK,.48),roll(-.36))
		fixed()
		end()
	petals.append(petals_here)
	moving(Motion.SPROUT)
	centers.append(motion)
	egg(v(0,0,10),22,21.3,13.56,0xe99136)
	egg(v(0,1,12.5),21.64,20.8,13.83,LEMON)
	for side in [-1,1]:
		egg(v(8.1*side,3,25.2),2.27,3.13,1.79,DARK)
		bead(v(8.1*side-.41,4.1,26.95),.8,MILK)
		egg(v(12.1*side,-3,23.59),3.14,1.83,1.4,0xff9073)
		rod(v(4.0*side,-3.9,26.44),v(1.65*side,-6.42,26.19),1.04,DARK,true)
	rod(v(-1.8,-6.4,26.15),v(1.8,-6.4,26.15),1.06,DARK,true)
	fixed()
	fixed()

static func _pivot_pose(pivot:Vector3,axes:Basis,delta:Vector3=Vector3.ZERO) -> Transform3D:
	return Transform3D(axes,pivot+delta-axes*pivot)

func pose_at(ui:Layout,sample:Dictionary,pressed:String,wiggle:float,chosen:int) -> void:
	for k in blooms.size():
		var state:Dictionary=sample.beds[k]
		var open:float=state.open
		var kick:=sin(state.splash*TAU)*sin(state.splash*PI) if state.splash>=0 else 0.0
		var press:=pressed=="pot/"+str(k)
		var factor:=ui.plant_scale()
		var bend:=wiggle if k==chosen else 0.0
		var rise:float=-(1-open)*6.0-kick*4.6-(4 if press else 0)
		var shift:=FACE.y*rise*factor
		var center:Vector3=groups[blooms[k]].pivot
		var stem:=_pivot_pose(center,Basis(VIEW,bend*.15+kick*.044),shift)
		set_group(blooms[k],stem)
		for j in petals[k].size():
			var petal:Array=petals[k][j]
			var axis:Vector3=petal[1]
			var hinge:Vector3=groups[petal[0]].pivot
			var spread:=clampf(open*1.095-.08*(j%2),0,1)
			var rot:=Basis(axis,lerpf(1.20,.07,spread)+.054*kick)
			var stretch:=.67+.33*spread
			set_group(petal[0],stem*_pivot_pose(hinge,rot*Basis.from_scale(Vector3.ONE*stretch)))
		# 花心从花苞中探出来，而非整株贴图缩放。
		var size:=.36+.64*open
		var face:=_pivot_pose(center,Basis.from_scale(Vector3.ONE*size),VIEW*(1-open)*18.0*factor)
		set_group(centers[k],stem*face)
		for i in 2:
			var axis:=VIEW if i==0 else -VIEW
			motion_at(foliage[k][i],Basis(axis,lerpf(.56,-.12,open)+kick*.15))
