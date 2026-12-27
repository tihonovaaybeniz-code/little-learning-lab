extends "res://english/voyage/train.gd"
## 戏台有固定的木地板和幕布，站名、布景和边灯按车站变化。镜头只占前景，四周透出港湾提供的车站原画。
const WASH:=[
	[0xffecd8,ROSE,TEAL],[0xe6f4c9,FERN,PAPAYA],[0xd5f4f0,BLUE,LEAF],
	[0xffedbc,HONEY,TEAL],[0xd7f0ff,BLUE,IRIS],[0xe0f5c5,FERN,CHERRY],
	[0xffe8cc,CHERRY,MARINE],[0xffe5d8,TEAL,ROSE],[0xece1fc,IRIS,PAPAYA],
	[0xffebd7,PAPAYA,TEAL],[0xfce1ea,ROSE,VIOLET],[0xffefb6,HONEY,BLUE],
	[0xd6f0d5,MOSS,TOAST],[0xd9effb,TEAL,IRIS]
]
const MOTIFS:=["star","leaf","hill","egg","cloud","leaf","drum","heart","star","dot","leaf","cloud","hill","bubble"]
var theme:Array=WASH[0]
var set_number:=0
var miniature_guest:=false

func _wall_lights() -> void:
	# 暖黄反光罩朝向台面，玻璃灯芯单独脉动。
	for side in [-1,1]:
		begin(v(side*355,146,-56),roll(-side*.51))
		box(v(0,12),7,19,9,ROAST)
		disk(v(0,0),17,13,16,theme[1])
		disk(v(0,-11),20,5,19,GOLD)
		joint("lamp",v(0,-14),side)
		egg(v(0,-14),15,7,13,LEMON,Basis.IDENTITY,1.0)
		fixed()
		end()

func _wings() -> void:
	for side in [-1,1]:
		begin(v(408*side,0,-50))
		disk(v(0,9),42,12,35,ROAST)
		disk(v(0,19),38,8,33,GOLD)
		disk(v(0,93),24,73,24,theme[2])
		for i in 4:
			var x:=(i-1.5)*15
			egg(v(x,88,13),11.5,73,13,mix_color(theme[1],GLAZE,.17 if i%2==0 else .06),roll(.0013*x))
		box(v(0,71,23),34,6,8,GOLD)
		star(v(0,69,33),13,LEMON,Basis.IDENTITY)
		box(v(0,157),48,10,39,theme[1])
		box(v(0,168),54,6,43,GOLD)
		cone(v(0,182,-3),44,19,31,theme[2])
		bead(v(0,203,-3),8,GOLD)
		end()

func _decoration(kind:String,side:int) -> void:
	begin(v(side*302,37,-103),Basis.IDENTITY,.85)
	match kind:
		"star":
			star(v(0,44),22,0xffd579,Basis.IDENTITY)
			star(v(-37*side,70),12,0xffd982,Basis.IDENTITY)
		"leaf":
			twig(v(0,12),1.43,0x97cf6e)
			flower(v(-45*side,50),13,theme[2],Basis.IDENTITY)
		"hill":
			egg(v(0,9),48,23,10,0xbad978)
			egg(v(-45*side,3),35,18,12,0x80cca7)
			cloud(v(-20*side,60),.52)
		"egg":
			egg(v(0,18),17,24,9,GLAZE,roll(side*.32))
			egg(v(-32*side,17),15,21,8,CREAM,roll(-side*.31))
		"cloud":
			cloud(v(-11*side,53),1.0,GLAZE)
			cloud(v(-57*side,24),.54,GLAZE)
		"drum":
			coin(v(0,43),22,4,theme[2])
			coin(v(0,43,6),18,4,PEACH)
			star(v(0,43,11),14,LEMON,Basis.IDENTITY)
		"heart":
			painted_heart(v(0,49),19,0xffb8a9)
			painted_heart(v(-50*side,24),12,0xffb8a9)
		"dot","bubble":
			for i in 3:bubble(v(-36*i*side,23+26*(i%2)),11+i*2,0xffc881 if kind=="dot" else CHALK)
	end()

func _scenery() -> void:
	# 幕后是柔和的浅色背板；深色只放在两侧和落地线，不与中间的学习实物抢轮廓。
	box(v(0,68,-127),413,99,11,theme[2])
	box(v(0,69,-113),390,93,7,theme[0])
	for side in [-1,1]:
		_decoration(MOTIFS[set_number],side)
		egg(v(side*315,7,-81),98,18,12,mix_color(theme[2],theme[0],.73))
		egg(v(side*205,3,-62),78,14,10,mix_color(theme[2],theme[0],.84))
	box(v(0,164,-87),430,10,16,ROAST)
	box(v(0,172,-82),438,7,21,theme[1])
	# 屋檐灯泡排成柔弧，星星落在台柱上方。
	for n in 17:
		var x:=float(n-8)*45
		var elevated:=4.0+7.0*pow(absf(x)/360.0,2.0)
		egg(v(x,157+elevated,-70),25,9,9,theme[2] if n%2==0 else VANILLA)
		bead(v(x,152+elevated,-61),4.3,LEMON,1.0)
	_wings()
	_wall_lights()

func _platform(g) -> void:
	box(v(0,-17),454,12,111,ROAST)
	box(v(0,-6),464,9,116,TOAST)
	box(v(0,-2),461,4,113,PEACH)
	box(v(0,-9,110),449,4.5,6,GOLD)
	for n in 9:
		box(v((n-4)*92,2),1.1,1.4,101,0xdf9d63)
		bead(v((n-4)*92,-10,114),4.5,GLAZE)
	var r=g.trip
	for n in 3:
		var x:=float(Layout.TOYS[n].x-640)
		if r.toys[n].is_empty():
			# 单件演出时把两边留给舞台边树与成对的悬挂星饰。
			begin(v(x,0,-10))
			for j in 3:
				var post:=(j-1)*23
				var height:int=94+19*abs(j-1)
				rod(v(post,155,-61),v(post,height,-61),1.45,TOAST)
				joint("ornament",v(post,155,-61),j+n)
				if j==1:star(v(post,height,-61),17,GOLD,Basis.IDENTITY)
				else:bead(v(post,height,-61),7,theme[1])
				fixed()
			for j in 3:
				tuft(v(41*j-41,4,8),1.04+.28*sin(j+.4),LEAF,j)
			flower(v(0,24,8),15,theme[2],Basis.IDENTITY)
			end()
			continue
		var main:bool=n==1 and (r.toys[0]=="" or r.phase==Phase.COMPARE and r.page=="story")
		var w:=134.0 if main else 109.0
		shade(v(x,3,6),w*1.15,76,.28)
		disk(v(x,9,6),w,8,65,theme[2])
		disk(v(x,15,6),w*.98,5,64,LEMON if main else WAVE)
		disk(v(x,20,6),w*.95,4,62,VANILLA)
		shade(v(x+5,24.1,7),w*.65,47,.33)
		if r.page in ["story","map"] and r.toys[n] in r.names:
			var discovered:bool=(int(r.record.toys)&(1<<r.names.find(r.toys[n])))!=0
			if discovered:
				star(v(x-93,24,51),13,LEMON,Basis.IDENTITY,1.0)

func theatre(g) -> void:
	begin(Layout.at_point(Vector2(640,380),-184))
	_scenery()
	_platform(g)
	end()
	for n in 3:
		var word:String=g.trip.toys[n]
		if word=="":continue
		var main:bool=n==1 and g.trip.toys[0]=="" and g.trip.toys[2]==""
		var k:=1.19 if main else 1.11
		# 两只会跳的玩具需要给抛物线的顶点预留字幕下方的净空。
		if word=="cat":k=1.06
		elif word=="hop":k=1.10
		begin(Layout.at_point(Layout.TOYS[n],-152),tilt(-.064)*yaw((1-n)*.105),k)
		joint("actor",Vector3.ZERO,n)
		anchor("toy/"+str(n))
		actor_slot=n
		sculpt(word)
		actor_slot=-1
		fixed()
		end()

func station_signal(g) -> void:
	var r=g.trip
	var ready:bool=r.page!="story" or r.phase>=Phase.READY
	begin(Layout.at_point(Vector2(Layout.SIGNAL.x,543),148))
	shade(v(0,0),75,52,.36)
	box(v(0,15),69,14,30,ROAST)
	box(v(0,29),63,6,30,GOLD)
	box(v(0,103),11,76,11,BROWN)
	box(v(0,90),16,14,14,METAL)
	# 道闸支点在站牌右缘，放行前后均不会穿过车体。
	begin(v(57,73,11),roll(.97 if ready else 0.0))
	joint("gate")
	box(v(44,0),49,6,6,VANILLA)
	for i in 4:box(v(16+20*i,0,5),5,6,2,CHERRY)
	coin(v(0,0,6),10,5,METAL)
	coin(v(0,0,10),6,3,GOLD)
	fixed()
	end()
	box(v(0,151),57,35,19,INK)
	for s in [-1,1]:
		var on:bool=ready==(s>0)
		coin(v(24*s,150,20),21,4,METAL)
		joint("lamp",v(24*s,150,23),s)
		coin(v(24*s,150,25),16,6,(WAVE if s>0 else GOLD) if on else 0x465069,Basis.IDENTITY,1.0 if on else .14)
		if on:star(v(24*s,150,31),11,GLAZE,Basis.IDENTITY)
		fixed()
	box(v(0,182),70,7,29,theme[1])
	box(v(0,188),74,4,32,GOLD)
	end()
	begin(Layout.at_point(Layout.SIGNAL,227),Layout.CAMERA)
	joint("sign")
	box(v(0,0),99,40,7,ROAST)
	box(v(0,0,5),95,35,6,VANILLA)
	for s in [-1,1]:bead(v(s*86,0,13),3.8,HONEY)
	anchor("light")
	fixed()
	end()

func station_track(g) -> void:
	begin(Layout.at_point(Vector2(640,645),120))
	box(v(0,-5),628,15,76,TOAST)
	for side in [-1,1]:
		box(v(0,4,side*65),625,6,7,ROAST)
		box(v(0,10,side*65),625,3,7,GOLD)
	end()
	for n in Lines.STOPS.size():
		var p:=Layout.marker(n)
		var active:bool=n==g.trip.station
		var done:bool=g.trip.journal.record(n).rides>0
		begin(Layout.at_point(p,222),Layout.CAMERA)
		box(v(0,0),38,40,9,theme[1] if active else ROAST)
		box(v(0,0,8),34,36,5,LEMON if active else VANILLA)
		anchor("station/"+str(n))
		coin(v(0,28,14),7,3,GOLD if done else 0xe2bc86)
		if done:star(v(0,28,17),6,GLAZE,Basis.IDENTITY)
		end()

func compose(g) -> void:
	clear_parts()
	set_number=g.trip.station
	theme=WASH[set_number]
	livery=PALETTES[g.trip.coat]
	theatre(g)
	if g.trip.page=="map":station_track(g)
	else:
		rails()
		steam_train(g)
		station_signal(g)
		if not g.trip.rack.is_empty():block_stand(g)
	for family in rows:pieces+=rows[family].size()
