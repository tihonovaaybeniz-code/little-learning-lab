extends "res://english/dollhouse/furniture.gd"
## 幼儿可把这个木制剖面小屋当成一个敞口的玩具盒。地板、窗、护墙板都用有厚度的实体。
const PALETTES:=[
	[0xffd5a4,0xf7bc7d,0xeb7962,0x69cbc2,0xffebbb],
	[0xb9ebee,0x89cbd9,0x369cb8,0xff9b77,0xe3fcf5],
	[0xffdf9b,0xe6a25e,0xe56654,0x3cba9b,0xffe5bc],
	[0xffc7da,0xeaad8d,0xd9679c,0xa987e0,0xffecdd],
	[0xade8ff,0x96cf69,0x47ae83,0xf6bd57,0xcbe98a],
	[0xffdda7,0xc17f51,0x3fa792,0xe58751,0xffe1a2],
	[0xffdeb6,0xe9ab77,0xef7184,0x39b7aa,0xfcdfb9],
	[0x777bc4,0xa183b0,0x5656a2,0xe892b7,0xd5cced]
]
var wall_tint:=0
var floor_tint:=0
var rug_tint:=0

func build_room() -> void:
	var palette:Array=PALETTES[model.room]
	wall_tint=palette[0]
	floor_tint=palette[1]
	accent=palette[2]
	second=palette[3]
	rug_tint=palette[4]
	night=model.chapter=="sleep"
	if night and model.has("lights"):
		wall_tint=0x464283
		floor_tint=0x846d98
		rug_tint=0xb0a5d2
		accent=0x4d468d
	_floor()
	_shell()
	match model.chapter:
		"wake":_garland(true)
		"bath":_tiles()
		"kitchen":_saucers()
		"closet":_hooks()
		"garden":_garden_wall()
		"workshop":_pegboard()
		"party":_garland(false)
		"sleep":_stars()
	_shelves()

func _floor() -> void:
	var center:=at(640,454)
	box(center-v(0,28),509,14,186,mix_color(accent,HAZEL,0.3))
	box(center-v(0,18),518,9.5,196,CREAM)
	box(center-v(0,8),526,9,204,floor_tint)
	for j in 12:
		var x:float=(j-5.5)*80
		var tint:=mix_color(floor_tint,CREAM,0.10 if j%2==0 else 0.03)
		box(center+v(x,0.3),39.5,1.2,198,tint)
		# 两排交错的木拼缝与玩具盒正面铆钉。
		box(center+v(x,1.3,(-1 if j%2==0 else 1)*92),39,0.4,1.3,mix_color(tint,BROWN,0.18))
		bead(center+v(x,-22,193),4.5,GOLD)
	for side in [-1,1]:
		box(center+v(side*506,5),16,9,183,accent)
		box(center+v(side*505,12),9,4.4,181,MERINGUE)
	var rug:=at(640,444)
	shade(rug+v(0,2.2),298,115,0.26)
	disk(rug+v(0,4),256,2.6,101,accent)
	disk(rug+v(0,6),246,2.1,94,rug_tint)
	disk(rug+v(0,7.5),217,1.3,78,mix_color(rug_tint,second,0.28))
	for i in 23:
		var a:=i*TAU/23
		egg(rug+v(229*cos(a),8,85*sin(a)),5.2,1.6,3.4,GLAZE)
	# 前沿凸起的小花扣让模型有一个清楚的正面。
	heart(center+v(0,-21,199),15,ROSE)

func _shell() -> void:
	var wall:=at(640,339)
	var garden:bool=model.chapter=="garden"
	box(wall+v(0,84,-15),492,92,11,accent)
	box(wall+v(0,83,-4),485,85,7,wall_tint)
	if not garden:
		box(wall+v(0,24,6),482,28,8,mix_color(wall_tint,accent,0.19))
		for j in 24:
			var c:=wall+v((j-11.5)*39,24,15)
			box(c,2.2,23,1.8,mix_color(wall_tint,accent,0.29))
		box(wall+v(0,50,10),489,6,12,CREAM)
		box(wall+v(0,170),504,9,19,accent)
		box(wall+v(0,163,13),495,4.5,13,mix_color(accent,CREAM,0.35))
		for j in 25:
			var pos:=wall+v((j-12)*39,157,12)
			egg(pos,22,9,10,accent if j%2==0 else mix_color(accent,CREAM,0.34))
	for side in [-1,1]:
		# 斜面边墙沿深度逐级变矮，便于孩子的手指够到两侧摆件。
		var corner:=wall+v(side*483,0)
		box(corner+v(0,83),15,88,16,accent)
		bead(corner+v(0,170),14,GOLD)
		for j in 7:
			var h:float=69-j*8
			var p:=corner+v(side*1.7*j,h,27+40*j)
			box(p,13.5,h,22,mix_color(accent,CREAM,0.3))
			box(p+v(0,h),16.5,5,24,CREAM)
		var finial:=corner+v(13*side,18,318)
		box(finial,15,19,17,accent)
		bead(finial+v(0,24),12,LEMON)
	if not garden:
		for side in [-1,1]:
			for j in 3:
				var w:=wall+v(side*(154+146*j),119+(j%2)*13,8)
				if night:star(w,11.0,LEMON,Basis.IDENTITY,0.96)
				else:flower(w,10.4,GLAZE,Basis.IDENTITY)

func _shelves() -> void:
	for side in [-1,1]:
		var x:float=640+166*side
		var p:=at(x,356,53)
		for j in [-1,1]:
			box(p+v(37*j,-26,-27),7,28,8,0xa36549)
			rod(p+v(37*j,-47,-22),p+v(37*j,-7,28),4.5,TOAST,true)
		box(p,58,8,38,TOAST)
		box(p+v(0,5),60,5.2,40,CREAM)
		bead(p+v(0,-2,38),5,accent)
		# 低处小花盆退到小架下方，不遮挡可移动的物品。
		if model.chapter in ["wake","garden","party"]:
			begin(at(x+side*34,428),Basis.IDENTITY,0.53)
			houseplant()
			end()

func _garland(wake:bool) -> void:
	var before:=Vector3.ZERO
	for j in 15:
		var x:=228+j*60
		var y:=219+19*sin(PI*j/14.0)
		var p:=at(x,y,157)
		if j>0:rod(before,p,1.65,HAZEL)
		if j%2==0:
			var tint:int=[accent,LEMON,second,CREAM][j/2%4]
			if wake:
				star(p-v(0,13),10.5,tint,Basis.IDENTITY)
			else:
				cone(p-v(0,11),16,14,4,tint,roll(PI))
				bead(p-v(0,23),3.4,CREAM)
		else:bead(p,4,OAT)
		before=p
	if not wake:
		for side in [-1,1]:
			for i in 3:
				var c:=at(640+side*(428+22*(i%2)),246+i*21,128)
				rod(c,c+v(0,-54),1.25,CREAM)
				egg(c,14,20,12,[PINK,LEMON,SKY][i])

func _tiles() -> void:
	for y in 3:
		for x in 13:
			var p:=at(220+x*70,241+y*36,135-y*45)
			box(p,34,20,4,0xa2d9e1 if (x+y)%2 else 0xc3f1ed)
			if (x+3*y)%7==1:
				flower(p+v(0,0,6),11,GLAZE,Basis.IDENTITY)
	for x in [440,838]:
		bead(at(x,239,140),13,0xd7f7fe,1.0)
		bead(at(x-4,235,152),3,GLAZE)

func _saucers() -> void:
	for i in range(-2,3):
		var p:=at(640+62*i,247-2*abs(i),124)
		coin(p,21,6,GLAZE)
		coin(p+v(0,0,6),16,3,mix_color(accent,CREAM,0.64))
		heart(p+v(0,0,10),8,ROSE if i%2==0 else JADE)
	for x in [368,914]:
		var p:=at(x,249,127)
		rod(p,p+v(0,33),2,TOAST)
		cone(p,22,15,22,accent)
		bead(p+v(0,-10),9,LEMON,1.0)

func _hooks() -> void:
	var c:=at(640,229,151)
	rod(c+v(-166,0),c+v(166,0),4,TOAST,true)
	for i in range(-2,3):
		var p:=c+v(i*60,-14)
		hoop(p+v(0,9),7,8,GOLD,Basis.IDENTITY)
		for side in [-1,1]:
			rod(p,p+v(side*21,-13),2.6,HAZEL,true)
		rod(p+v(-21,-13),p+v(21,-13),2.6,HAZEL)
	for j in 2:
		begin(at(1030-j*95,258,129),Basis.IDENTITY,0.41)
		bow()
		end()

func _garden_wall() -> void:
	for i in 21:
		var p:=at(192+i*45,340)
		box(p+v(0,31,5),17.5,32,6,OAT)
		egg(p+v(0,59,5),17.5,14,6,OAT)
		bead(p+v(0,42,10),3.4,TOAST)
	for i in 10:
		var q:=at(222+i*91,347)
		egg(q+v(0,23,22),52,35+15*(i%3),23,LIME if i%2 else LEAF)
		flower(q+v(0,58,39),14,accent if i%2 else CANDY,Basis.IDENTITY)
	cloud(at(469,236,135),1.13)
	cloud(at(780,247,126),0.8)
	bead(at(919,242,125),29,LEMON,0.91)
	for i in 9:
		var orient:=roll(i*TAU/9)
		egg(at(919,242,126)+orient.y*35,3.7,6.3,3.4,GOLD,orient)

func _pegboard() -> void:
	var p:=at(640,252,129)
	box(p,148,34,6,0xdb9151)
	for i in 15:
		for j in 3:
			coin(p+v((i-7)*19,(j-1)*17,8),2.6,1,HAZEL)
	for s in [-1,1]:cog(p+v(s*67,-3,10),25,second,s*0.19)
	star(p+v(0,-1,13),19,MILK,Basis.IDENTITY)

func _stars() -> void:
	for j in 11:
		var p:=at(238+j*77,232+12*(j%2),137)
		rod(p,p+v(0,20+j%2*10),1.2,LAVENDER)
		star(p,7+j%3*3,LEMON if j%2 else GLAZE,Basis.IDENTITY,1.0)
	if model.has("lights"):
		cloud(at(511,250,122),0.90,0xc7b3ed)
		cloud(at(782,235,137),0.67,GLAZE)
