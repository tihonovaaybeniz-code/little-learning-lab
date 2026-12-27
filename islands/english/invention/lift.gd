extends RefCounted
## 一根绳索连接滑车和抓手。按下、吸附、闭合、运送与松手共用同一姿态，抬手才决定是否送出。
const Rack=preload("res://english/invention/layout.gd")
const Orders=Rack.Orders
const GRIP:={"ball":57.0,"car":66.0,"plane":61.0,"drum":56.0,"cat":49.0,"dog":52.0,
	"robot":49.0,"teddy":53.0,"train":63.0}
const OPEN:=85.0
const HANG:=290.0
const UPPER:=58.0
const LOWER:=52.0
const HINGE:=Vector2(18,6)
const CLOSE:=.16
const UP:=.27
const DOWN:=.245
const FREE:=.16
const PARK:=.54
var center:=Rack.BASE
var gap:=OPEN
var sway:=0.0
var cargo:=-1
var size:=1.0
var angle:=0.0
var busy:=false
var elapsed:=0.0
var timeline:=[]
var source:=Vector2.ZERO
var target:=Vector2.ZERO
var initial:=Rack.BASE
var initial_gap:=OPEN
var initial_size:=1.0
var initial_angle:=0.0
var radius:=0.0
var picked:=false
var landed:=false
var just_picked:=false
var just_landed:=false
var finish_size:=1.0

func rest() -> void:
	center=Rack.BASE
	cargo=-1
	busy=false
	picked=false
	landed=false
	just_picked=false
	just_landed=false
	gap=OPEN
	size=1.0
	sway=0.0
	angle=0.0
	elapsed=0.0
	timeline=[]

static func span(q,i:int) -> float:
	return GRIP[Orders.shape(q.request.items[i])]

# 两根定长圆杆反求外侧肘关节，张嘴时臂长不变。返回肘、端点及两根杆相对竖直方向的转角。
static func solve(separation:float) -> Array:
	var tip:=Vector2(separation,Rack.DROP)-HINGE
	var d:=tip.length()
	var along:=(d*d+UPPER*UPPER-LOWER*LOWER)/(2*d)
	var away:=sqrt(maxf(0.0,UPPER*UPPER-along*along))
	var elbow:=tip*(along/d)+Vector2(tip.y,-tip.x)*(away/d)
	var end:=tip-elbow
	return [elbow,tip,atan2(elbow.x,elbow.y),atan2(end.x,end.y)]

func guide(q,i:int,p:Vector2,carry:bool,animate:bool) -> void:
	busy=false
	picked=carry
	landed=false
	cargo=i if carry else -1
	var point:=Vector2(clampf(p.x,121,1054),clampf(p.y,HANG,464))
	if carry:
		gap=span(q,i)
		if Rack.RECEIVER.has_point(p):
			var choice:=Orders.slots(q.request,q.taken+[i])
			var slot:int=choice[-1] if not choice.is_empty() else 0
			point=point.lerp(Rack.tray(q,slot),.34)
		else:point.y=clampf(p.y-30,HANG,446)
		angle=clampf((point.x-Rack.source(q,i).x)*-.00008,-.058,.058) if animate else 0.0
	elif i>=0:
		var goal:=Rack.source(q,i)
		var snap:=1.0-smoothstep(22.0,102.0,absf(point.x-goal.x))
		point.x=lerpf(point.x,goal.x,snap*.78)
		point.y=lerpf(315.0,goal.y-24,smoothstep(194,405,p.y))
		gap=OPEN-5.0*snap
	else:
		point.y=Rack.BASE.y
		gap=OPEN
	center=point

func start(q,i:int,delivery:int,manual:bool) -> void:
	var held:=cargo==i and picked and manual
	initial=center
	initial_gap=gap
	# 上一件在车上按车位缩小，新的一件仍从货台原尺寸起吊。
	initial_size=size if held else 1.0
	initial_angle=angle if held else 0.0
	target=Rack.tray(q,delivery)
	finish_size=Rack.served_size(q)
	radius=span(q,i)
	source=initial if held else Rack.source(q,i)
	cargo=i
	elapsed=0.0
	busy=true
	picked=held
	landed=false
	just_picked=false
	just_landed=false
	var align:=0.0 if held else clampf(absf(source.x-initial.x)/1180,.075,.32)
	var lower:=align+(0.0 if held else clampf(absf(source.y-initial.y)/497,.09,.26))
	var shut:=lower+(0.0 if held else CLOSE)
	var distance:=absf(target.x-source.x)
	var lift:=shut+(UP*(.54 if held else 1.0))
	var cross:=lift+clampf(distance/1000,.17,.78)
	var drop:=cross+DOWN
	timeline=[align,lower,shut,lift,cross,drop,drop+FREE,drop+FREE+PARK]
	pose_at(0.0)

# 近在身旁的手动投递走一段短弧；自动吊运先垂直起吊，跨过相邻玩具后再下放。
func pose_at(t:float) -> void:
	var carry:=is_zero_approx(timeline[2])
	var raised:=minf(source.y,target.y)-24.0 if carry and absf(target.x-source.x)<165 else HANG
	raised=maxf(raised,HANG)
	var over:=Vector2(source.x,raised)
	var above:=Vector2(target.x,raised)
	sway=0.0
	angle=0.0
	size=1.0
	if t<timeline[0]:
		var a:=smoothstep(0,timeline[0],t)
		center=initial.lerp(Vector2(source.x,initial.y),a)
		gap=lerpf(initial_gap,OPEN,a)
	elif t<timeline[1]:
		var a:=smoothstep(timeline[0],timeline[1],t)
		center=Vector2(source.x,lerpf(initial.y,source.y,a))
		gap=OPEN
	elif t<timeline[2]:
		center=source
		gap=lerpf(OPEN,radius,smoothstep(timeline[1],timeline[2],t))
	elif t<timeline[3]:
		var a:=smoothstep(timeline[2],timeline[3],t)
		center=source.lerp(over,a)
		gap=radius
		angle=initial_angle*(1-a)
		size=lerpf(initial_size,1.0,a)
	elif t<timeline[4]:
		var a:=smoothstep(timeline[3],timeline[4],t)
		center=over.lerp(above,a)
		var distance:=target.x-source.x
		sway=-clampf(distance/660,-1,1)*.094*sin(TAU*a)
		angle=sway
		size=lerpf(1.0,finish_size,smoothstep(.16,.95,a))
		gap=radius*size
	elif t<timeline[5]:
		center=above.lerp(target,smoothstep(timeline[4],timeline[5],t))
		size=finish_size
		gap=radius*size
	elif t<timeline[6]:
		center=target
		size=finish_size
		gap=lerpf(radius*size,OPEN,smoothstep(timeline[5],timeline[6],t))
	else:
		center.y=lerpf(target.y,Rack.BASE.y,smoothstep(timeline[6],timeline[6]+.26,t))
		center.x=lerpf(target.x,Rack.BASE.x,smoothstep(timeline[6]+.16,timeline[7],t))
		gap=OPEN
		size=finish_size

func tick(dt:float) -> void:
	if not busy:return
	elapsed+=dt
	just_picked=not picked and elapsed>=timeline[2]
	just_landed=not landed and elapsed>=timeline[5]
	picked=picked or just_picked
	landed=landed or just_landed
	pose_at(elapsed)
	if elapsed>=timeline[-1]:
		busy=false
		cargo=-1
		center=Rack.BASE
