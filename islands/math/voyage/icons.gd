extends RefCounted
## 路牌上的图形与软陶地标、车厢里的动物相呼应。描边和形状保留独立的辨认线索。
const INK:=Color("#583943")
const PAPER:=Color("#fff4d7")
const WHITE:=Color("#fffcf0")
const TEAL:=Color("#137e8f")
const DEEP:=Color("#245777")
const SKY:=Color("#70cdea")
const AQUA:=Color("#3abfa9")
const GREEN:=Color("#188c6a")
const LEAF:=Color("#6ab63d")
const RED:=Color("#e24d60")
const PINK:=Color("#ff9caf")
const SUN:=Color("#ffd35a")
const AMBER:=Color("#eb8c2a")
const HONEY:=Color("#f8b02e")
const PLUM:=Color("#8061b2")
const SEA:=Color("#3187b3")
const PALE:=Color("#faddab")
const SOFT:=Color("#955f49")
const FUR:=[Color("#fff9ef"),Color("#d2854d"),Color("#ffda51"),Color("#ffab63")]
const CORD:=Color("#744543")

func ball(g,p:Vector2,r:float,c:Color,border:Color=Color.TRANSPARENT,w:float=0) -> void:
	if r<.5:return
	g.draw_circle(p,r,c)
	if w>0:g.draw_arc(p,r,0,TAU,32,border,w,true)

func path(g,points:Array,c:Color,w:float) -> void:
	g.draw_polyline(PackedVector2Array(points),c,w,true)
	for p in points:ball(g,p,w*.5,c)

func patch(g,points:Array,c:Color,edge:Color=Color.TRANSPARENT,w:float=0) -> void:
	var v:=PackedVector2Array(points)
	g.draw_colored_polygon(v,c)
	if w>0:
		v.append(points.front())
		g.draw_polyline(v,edge,w,true)

func box(g,p:Vector2,size:Vector2,rad:float,c:Color,edge:Color=Color.TRANSPARENT,w:float=0) -> void:
	g._round_panel(Rect2(p-size*.5,size),c,rad,edge,w)

func check(g,p:Vector2,r:float,c:Color=WHITE) -> void:
	path(g,[p+Vector2(-.71,-.02)*r,p+Vector2(-.19,.48)*r,p+Vector2(.76,-.55)*r],c,maxf(2.0,r*.31))

func arrow(g,p:Vector2,h:Vector2,r:float,c:Color) -> void:
	var a:=h*r
	var b:=Vector2(-a.y,a.x)
	path(g,[p-a*.83,p+a*.76],c,r*.32)
	path(g,[p+a*.18-b*.63,p+a*.81,p+a*.18+b*.63],c,r*.32)

func heart(g,p:Vector2,r:float,c:Color) -> void:
	for s in [-1,1]:ball(g,p+Vector2(s*.4,-.25)*r,r*.52,c)
	patch(g,[p+Vector2(-.79,.095)*r,p-Vector2(0,.37)*r,p+Vector2(.79,.095)*r,p+Vector2(0,.87)*r],c)

func friend(g,p:Vector2,r:float,kind:int) -> void:
	var coat:Color=FUR[kind]
	var w:=maxf(1.15,.083*r)
	if kind==0:p.y+=r*.16
	for side in [-1,1]:
		if kind==0:
			var q:=p+Vector2(.39*side,-.88)*r
			box(g,q,Vector2(.46,1.01)*r,.24*r,coat,CORD,w)
			box(g,q,Vector2(.18,.69)*r,.1*r,PINK)
		elif kind==1:
			var q:=p+Vector2(.64*side,-.54)*r
			ball(g,q,.34*r,coat,CORD,w)
			ball(g,q,.18*r,SOFT)
		elif kind==2:
			ball(g,p+Vector2(.15*side,-.76)*r,r*.21,RED,CORD,w*.73)
		else:
			patch(g,[p+Vector2(.21*side,-.53)*r,p+Vector2(.81*side,-.99)*r,p+Vector2(.90*side,.1)*r],coat,CORD,w)
			patch(g,[p+Vector2(.46*side,-.56)*r,p+Vector2(.73*side,-.77)*r,p+Vector2(.74*side,-.36)*r],PINK)
	box(g,p,Vector2(1.85,1.52)*r,.71*r,coat,CORD,w*1.18)
	if kind!=2:ball(g,p+Vector2(0,.22)*r,.32*r,Color("#fff0cc"))
	for side in [-1,1]:
		var eye:=p+Vector2(.37*side,-.09)*r
		ball(g,eye,.118*r,INK)
		ball(g,eye+Vector2(-.031,-.049)*r,.042*r,WHITE)
		ball(g,p+Vector2(.61*side,.14)*r,.11*r,PINK)
		if kind==3:
			g.draw_line(p+Vector2(.67*side,.2)*r,p+Vector2(1.03*side,.25)*r,INK,maxf(1,r*.065),true)
	if kind==2:
		patch(g,[p+Vector2(-.28,.13)*r,p+Vector2(0,.035)*r,p+Vector2(.28,.13)*r,p+Vector2(0,.34)*r],AMBER)
	else:
		ball(g,p+Vector2(0,.12)*r,.097*r,INK)
		g.draw_arc(p+Vector2(0,.21)*r,r*.15,.12*PI,.88*PI,12,INK,maxf(1.22,r*.066),true)

func place(g,p:Vector2,r:float,world:int) -> void:
	var w:=maxf(1.33,r*.098)
	match world:
		0:
			path(g,[p+Vector2(0,-.22)*r,p+Vector2(-.19,-.92)*r],CORD,r*.17)
			for side in [-1,1]:
				ball(g,p+Vector2(side*.26,.18)*r,.61*r,RED)
				ball(g,p+Vector2(side*.16,.47)*r,.38*r,RED)
			ball(g,p+Vector2(.26,-.74)*r,.28*r,LEAF)
			ball(g,p+Vector2(-.44,-.12)*r,.135*r,PINK)
		1:
			patch(g,[p+Vector2(-.62,.84)*r,p+Vector2(-.3,-.49)*r,p+Vector2(.3,-.49)*r,p+Vector2(.62,.84)*r],WHITE,DEEP,w)
			for h in [-.19,.38]:
				g.draw_line(p+Vector2(-(.31+h*.19),h)*r,p+Vector2(.31+h*.19,h)*r,RED,r*.22,true)
			box(g,p+Vector2(0,-.54)*r,Vector2(.77,.51)*r,r*.1,SUN,DEEP,w)
			patch(g,[p+Vector2(-.63,-.68)*r,p-Vector2(0,1)*r,p+Vector2(.63,-.68)*r],RED)
			path(g,[p+Vector2(-.81,.83)*r,p+Vector2(.81,.83)*r],TEAL,r*.16)
		2:
			box(g,p+Vector2(0,.38)*r,Vector2(.89,1.11)*r,r*.17,AMBER,SOFT,w)
			for j in 4:
				var a:=Vector2.from_angle(j*PI*.5+.62)
				var q:=p-Vector2(0,.22)*r
				path(g,[q,q+a*.89*r],DEEP,r*.31)
				path(g,[q+a*.38*r,q+a*.9*r],SKY if j%2==1 else WHITE,r*.2)
			ball(g,p-Vector2(0,.22)*r,r*.23,RED,CORD,w*.7)
		3:
			ball(g,p+Vector2(0,.38)*r,r*.6,WHITE,SEA,w)
			ball(g,p-Vector2(0,.32)*r,r*.49,WHITE,SEA,w)
			for s in [-1,1]:ball(g,p+Vector2(.19*s,-.32)*r,r*.069,INK)
			box(g,p-Vector2(0,.83)*r,Vector2(1.04,.29)*r,r*.13,PLUM)
			box(g,p+Vector2(0,.105)*r,Vector2(1.19,.24)*r,r*.1,RED)
			ball(g,p-Vector2(0,.2)*r,r*.12,AMBER)
		4:
			patch(g,[p+Vector2(-.69,-.04)*r,p+Vector2(.69,-.04)*r,p+Vector2(.45,.84)*r,p+Vector2(-.45,.84)*r],HONEY,SOFT,w)
			for i in 3:path(g,[p+Vector2((i-1)*.29,.12)*r,p+Vector2((i-1)*.19,.68)*r],SOFT,r*.09)
			for i in 3:ball(g,p+Vector2((i-1)*.45,-.29+abs(i-1)*.23)*r,r*.42,PINK)
			ball(g,p-Vector2(0,.77)*r,r*.26,RED)
		5:
			g.star(p,r*1.04,PLUM)
			g.star(p,r*.84,SUN)
			for s in [-1,1]:ball(g,p+Vector2(s*.2,0)*r,.073*r,INK)

func house(g,p:Vector2,r:float) -> void:
	box(g,p+Vector2(0,.24)*r,Vector2(1.34,1.22)*r,.16*r,PAPER,SOFT,.09*r)
	patch(g,[p+Vector2(-.95,-.14)*r,p+Vector2(0,-.94)*r,p+Vector2(.95,-.14)*r],RED)
	box(g,p+Vector2(0,.49)*r,Vector2(.49,.7)*r,.11*r,TEAL)

func bell(g,p:Vector2,r:float) -> void:
	ball(g,p+Vector2(0,.62)*r,r*.28,RED)
	ball(g,p-Vector2(0,.77)*r,r*.21,AMBER)
	box(g,p-Vector2(0,.05)*r,Vector2(1.2,1.27)*r,.53*r,SUN,SOFT,.076*r)
	box(g,p+Vector2(0,.41)*r,Vector2(1.64,.34)*r,.15*r,HONEY,SOFT,.068*r)
	ball(g,p+Vector2(-.23,-.25)*r,.14*r,WHITE)

func lock(g,p:Vector2,r:float) -> void:
	g.draw_arc(p+Vector2(0,-.15)*r,.45*r,PI,TAU,16,DEEP,.23*r,true)
	box(g,p+Vector2(0,.27)*r,Vector2(1.6,1.17)*r,r*.25,DEEP)
	ball(g,p+Vector2(0,.22)*r,.16*r,WHITE)

func chair(g,p:Vector2,r:float,shade:Color=TEAL) -> void:
	box(g,p-Vector2(0,.22)*r,Vector2(1.18,1.28)*r,.31*r,shade)
	box(g,p-Vector2(0,.16)*r,Vector2(.87,.78)*r,.19*r,SKY)
	box(g,p+Vector2(0,.42)*r,Vector2(1.56,.44)*r,.2*r,shade)
	for s in [-1,1]:
		box(g,p+Vector2(.62*s,.16)*r,Vector2(.33,.72)*r,.154*r,shade)
		box(g,p+Vector2(.47*s,.73)*r,Vector2(.23,.43)*r,.09*r,shade)

func coach(g,p:Vector2,r:float,color:Color=HONEY) -> void:
	for side in [-1,1]:
		ball(g,p+Vector2(.59*side,.55)*r,r*.24,INK)
		ball(g,p+Vector2(.59*side,.55)*r,r*.106,WHITE)
	box(g,p-Vector2(0,.06)*r,Vector2(1.68,1.36)*r,.35*r,color,INK,maxf(1.24,r*.06))
	box(g,p-Vector2(0,.26)*r,Vector2(1.34,.56)*r,.21*r,DEEP)
	for side in [-1,1]:
		ball(g,p+Vector2(side*.36,-.23)*r,r*.085,WHITE)
		ball(g,p+Vector2(side*.5,.285)*r,r*.108,WHITE)
	g.draw_arc(p+Vector2(0,.13)*r,.19*r,.16*PI,.84*PI,12,INK,r*.065,true)

func feet(g,p:Vector2,r:float) -> void:
	for side in [-1,1]:
		var q:=p+Vector2(side*.39,side*.17)*r
		box(g,q,Vector2(.46,.7)*r,.21*r,AMBER)
		ball(g,q-Vector2(0,.57)*r,.21*r,AMBER)

func chart(g,p:Vector2,r:float) -> void:
	for i in 3:
		var q:=p+Vector2((i-1)*.57,(i%2)*.18)*r
		box(g,q,Vector2(.62,1.26)*r,.095*r,[PAPER,SKY,WHITE][i])
	path(g,[p+Vector2(-.6,.1)*r,p+Vector2(-.24,-.21)*r,p+Vector2(.1,.1)*r,p+Vector2(.59,-.28)*r],TEAL,r*.12)
	ball(g,p+Vector2(.51,-.44)*r,.265*r,RED)
	ball(g,p+Vector2(.51,-.44)*r,.103*r,WHITE)

func undo(g,p:Vector2,r:float,color:Color) -> void:
	g.draw_arc(p+Vector2(0,.17)*r,r*.61,-PI*.54,PI*.67,22,color,r*.23,true)
	path(g,[p+Vector2(.03,-.45)*r,p+Vector2(-.72,-.45)*r],color,r*.21)
	path(g,[p+Vector2(-.32,-.87)*r,p+Vector2(-.77,-.45)*r,p+Vector2(-.32,-.04)*r],color,r*.21)

func play(g,p:Vector2,r:float,pause:bool=false) -> void:
	if pause:
		for side in [-1,1]:box(g,p+Vector2(side*.36,0)*r,Vector2(.43,1.45)*r,.11*r,WHITE)
	else:patch(g,[p+Vector2(-.48,-.74)*r,p+Vector2(.77,0)*r,p+Vector2(-.48,.74)*r],WHITE)

func palette(g,p:Vector2,r:float) -> void:
	ball(g,p,r*.8,WHITE)
	for i in 5:ball(g,p+Vector2.from_angle(-PI*.5+i*TAU/5)*r*.53,.21*r,[RED,HONEY,TEAL,PLUM,SEA][i])

func hand(g,p:Vector2,k:float) -> void:
	# 食指尖恰好落在实际热区内。先画外描边，手掌与指节再连成一个形状。
	for j in 2:
		var pad:=2.7 if j==0 else 0.0
		var c:=INK if j==0 else WHITE
		box(g,p+Vector2(14,35)*k,(Vector2(39,32)+Vector2.ONE*pad*2)*k,13*k,c)
		box(g,p+Vector2(0,18)*k,(Vector2(12,36)+Vector2.ONE*pad*2)*k,6.8*k,c)
		for i in 3:box(g,p+Vector2(10+i*9,25+i*3)*k,(Vector2(10,21)+Vector2.ONE*pad*2)*k,5*k,c)
		path(g,[p+Vector2(-11,28)*k,p+Vector2(3,43)*k],c,(11+pad*2)*k)
	box(g,p+Vector2(15,52)*k,Vector2(33,10)*k,4*k,TEAL)
