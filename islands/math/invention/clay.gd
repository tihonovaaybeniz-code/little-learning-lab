extends "res://islets/pottery.gd"
## 沿用小岛的釉色、软影和批次。板上所有零件共用一套模具，只额外车制三款真实轮缘。
const Layout=preload("res://math/invention/layout.gd")
const Train=preload("res://math/invention/train.gd")
const Tooth=preload("res://math/invention/tooth.gd")
const Work=preload("res://math/invention/work.gd")
const EXTRA:=100
const RIM:=[0,0x5fb770,0xe990c8,0x9981e7]
const SHAFT:=[0,0x18735c,0x9b3f6a,0x614990]
const WALNUT:=0x774333
const MAPLE:=0xe59d55
const BUTTER:=0xffdb89
const TWIG:=0x257463
const FERN:=0x66bf6c
const LAGOON:=0x208fbc
const AQUA:=0x81deec
const BERRY:=0xe74c5a
const METAL:=0xb96739

static func v(x:float,y:float,z:float=0.0) -> Vector3:
	return Vector3(x,y,z)

func coin(p:Vector3,r:float,d:float,tint:int,shine:float=.38) -> void:
	disk(p,r,d,r,tint,tilt(PI*.5),shine)

func soft(p:Vector3,w:float,h:float,a:float=.27) -> void:
	_put(Mold.SHADE,p,Vector3(w,1,h),0x50372f,tilt(PI*.5),a)

func leaf(p:Vector3,size:float,angle:float,color:int) -> void:
	var axes:=roll(angle)
	egg(p,size*.52,size,size*.32,color,axes)
	rod(p-axes.y*size*.78+v(0,0,size*.28),p+axes.y*size*.60+v(0,0,size*.28),size*.064,mix_color(color,MILK,.52),true)

func stud(p:Vector3,r:float) -> void:
	coin(p,r,r*.48,METAL)
	coin(p+v(0,0,r*.40),r*.84,r*.28,BUTTER)
	box(p+v(0,0,r*.72),r*.51,r*.13,r*.09,METAL,roll(-.57))

func droplet(p:Vector3,size:float,color:int) -> void:
	begin(p,Basis.IDENTITY,size)
	egg(v(0,-.14),.77,.76,.56,color,Basis.IDENTITY,.67)
	cone(v(0,.47),.71,.79,.51,color)
	egg(v(-.29,.04,.52),.13,.245,.087,MILK,roll(-.38))
	end()

func tooth_ring(kind:int,color:int) -> void:
	var key:=EXTRA+kind
	if not _molds.has(key):_molds[key]=Tooth.mold(kind)
	if not rows.has(key):rows[key]=[]
	var hue:=Color.hex((color<<8)|255)
	hue.a=.29
	rows[key].append([pose,hue,motion])

func set_group(id:int,offset:Transform3D) -> void:
	if _base!=null and _transforms[id]!=offset:_set_motion(id,offset)

func motion_at(id:int,rotation:Basis,shift:Vector3=Vector3.ZERO) -> void:
	var pivot:Vector3=groups[id].pivot
	set_group(id,Transform3D(rotation,pivot+shift-rotation*pivot))
