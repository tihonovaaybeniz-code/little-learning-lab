extends "res://paint/coach/clay.gd"
## 一岛一对彩绘木玩具。外形、材质和可摸到的釉面组合在一起，换位时只移动已有的模型。
## 每行两种面色和两种滚边。浅色的釉面给深浅不同的颜料都留出对比。
const COATS := [
	[0xffd8bf,0xf1694e,0xffccc0,0xd94c53],
	[0xe7f7fb,0x80c6da,0xffeac1,0xb76a49],
	[0xffedcd,0xdd9365,0xffedbb,0xf3a844],
	[0xffc5ae,0x589e58,0xffe7b0,0xf4923c],
	[0xffe4e3,0xd97ba2,0xf3deff,0xa083cd],
	[0xffdcaa,0xe07642,0xffe2c0,0x9f694b],
	[0xffebc7,0xd96b58,0xe4f2de,0x409e96],
	[0xffe1ea,0xcb73a2,0xd8f4f7,0x509cc6],
	[0xe1ecff,0x577bb1,0xead9ff,0x9681c9],
	[0xe2f1ff,0x4589c6,0xffe9a6,0xe7a143],
	[0xffd7c1,0xcb4955,0xdcf6f9,0x2e8cbb],
	[0xffe5b4,0xc95247,0xffecbc,0xd99337],
	[0xffdfed,0xc47bb3,0xdce5ff,0x8078be],
	[0xffe7cc,0xb66943,0xf3ead5,0x81718c],
	[0xffdda8,0xc65043,0xffe5ba,0xd38751],
	[0xffefe7,0xe9a0a2,0xfcf3db,0x4c536d],
	[0xe1f8df,0x4db190,0xffe5c5,0xdf7251],
	[0xfff3cd,0x6d74b4,0xe7f6ff,0x518bb4],
	[0xfff0d9,0xae6152,0xffecd5,0x41405c],
	[0xd9f5e9,0x258e8d,0xefe4ff,0x776cb1]
]

static func tint(toy: int,edge: bool = false) -> Color:
	var v: int=COATS[toy/2][(toy%2)*2+int(edge)]
	return Color.hex((v<<8)|255)

func make(toy: int) -> Forge:
	glaze(toy,tint(toy),tint(toy,true))
	match toy:
		0:_mushroom()
		1:_ladybird()
		2:_cloud()
		3:_dinghy()
		4:_house()
		5:_bus()
		6,7:_fruit(toy==6)
		8:_shell()
		9:_jelly()
		10,11:_woodland(toy==10)
		12:_scarf()
		13:_belt()
		14,15:_wings(toy==14)
		16:_rocket()
		17:_planet()
		18:_umbrella()
		19:_boot()
		20:_car()
		21:_boat()
		22:_drum()
		23:_bell()
		24:_hat()
		25:_dress()
		26:_bridge()
		27:_tower()
		28:_lantern()
		29:_lamp()
		30,31:_mask(toy==30)
		32:_windmill()
		33:_spinner()
		34:_pillow()
		35:_quilt()
		36:_book()
		37:_film()
		38:_kettle()
		39:_machine()
	return f

func _mushroom() -> void:
	bead(0,133,96,51,Milk,-31)
	bead(0,95,247,49,Cherry,-51)
	for side in [-1,1]:
		eye(side*27,156,15,6)
		bead(side*50,159,10,5,Rose,12)
		bead(side*159,102,26,11,Milk,17,-side*.48,6)
		bead(side*211,66,12,7,Snow,12,-side*.73,6)
	curl([-8,162,0,169,8,162],3,Cocoa,16,5)
	bead(-124,-119,29,9,Snow,15,-.34,5)

func _ladybird() -> void:
	bead(0,-128,92,56,Night,-40)
	for side in [-1,1]:
		bar(side*46,-164,side*86,-195,9,Night,-61)
		cap(side*88,-196,12,Sun,-53)
		cap(side*33,-159,13,Snow,5)
		eye(side*31,-159,14,8)
		for j in [-1,0,1]:
			var x: int=side*(243-31*abs(j))
			bar(x*.78,j*85,x,j*110,16,Night,-55)
			bead(x,j*110,20,11,Night,-45,side*j*.48)
		bead(side*165,96,21,10,Night,17,-side*.61,5)
		bead(side*195,-75,14,9,Night,17,side*.68,6)

func _cloud() -> void:
	for p in [[-190,-12,74,73],[-129,-78,83,81],[-26,-102,109,95],[94,-80,97,86],[191,-12,82,83],
			[155,70,79,64],[42,104,82,68],[-79,91,103,76],[-177,66,74,65]]:
		bead(p[0],p[1],p[2],p[3],Snow,-45)
	curl([-218,47,-250,17,-218,-6],7,Aqua,15)
	bead(130,-126,21,10,Milk,11,.47)

func _waves() -> void:
	for i in 5:
		bead(-177+i*89,146-abs(i-2)*10,54,17,Blue if i%2==0 else Aqua,-43)
	for i in 4:bead(-132+i*88,154,48,12,Aqua,-32)

func _dinghy() -> void:
	_waves()
	facet([-255,8,-179,128,157,135,258,2],Wood,-52)
	bar(-21,-96,-21,-202,8,Wood,-58)
	facet([-28,-200,-28,-95,-182,-95],Cherry,-46)
	facet([-13,-188,119,-101,-13,-101],Milk,-41)
	facet([-18,-202,36,-190,-18,-175],Sun,-34)
	for side in [-1,1]:
		bead(side*193,103,15,12,Copper,13)
		cap(side*193,103,6,Sun,19)

func _house() -> void:
	bar(134,-100,134,-169,38,Wood,-62)
	bar(116,-178,153,-178,14,Copper,-55)
	facet([-246,-102,-28,-196,225,-102],Cherry,-46)
	bar(-247,-107,-27,-197,18,Cherry,-27)
	bar(-28,-197,239,-110,18,Cherry,-27)
	cap(-25,-161,19,Milk,1)
	cap(-25,-161,11,Blue,11)
	for side in [-1,1]:
		bead(side*178,136,65,26,Leaf,-34)
		flower(side*214,137,13,Milk,15)

func _wheel(x: float,y: float,size: float) -> void:
	cap(x,y,size,Night,-32)
	cap(x,y,size*.68,Milk,-2)
	cap(x,y,size*.37,Blue,18)
	cap(x,y,size*.19,Sun,27)

func _bus() -> void:
	for side in [-1,1]:
		_wheel(side*141,142,45)
		bar(side*226,77,side*248,77,19,Cherry,-22)
		bar(side*230,-83,side*251,-83,13,Cocoa,-22)
		bead(side*251,-63,14,27,Blue,5)
		bar(side*123,-131,side*123,-161,14,Copper,-29)
	bar(-151,-165,151,-165,15,Copper,-36)
	bar(-94,-175,-22,-175,31,Aqua,-53)
	bar(22,-174,75,-174,31,Cherry,-53)

func _fruit(melon: bool) -> void:
	curl([12,-125,-4,-179,25,-191],13,Wood,-59)
	bead(-36,-164,53,21,Leaf,-32,.39)
	bar(-63,-176,-7,-153,4,Mint,-11)
	if melon:
		for i in 11:
			var theta:=PI*(i+.5)/11
			bead(224*cos(theta),142*sin(theta),12,5,Leaf,9,-PI*.5+theta,4)
	else:
		for i in 12:
			var angle:=TAU*(i+.5)/12
			var x:=cos(angle)
			var y:=sin(angle)
			bar(217*x,136*y,230*x,144*y,6,Milk,13)

func _shell() -> void:
	for i in 9:
		var theta:=PI*(i+.5)/9
		bead(cos(theta)*192,-sin(theta)*130,74,55,Rose if i%2==0 else Peach,-53,theta*.27)
	facet([-107,131,-67,174,69,174,102,131],Rose,-29)
	for x in [-45,0,45]:bead(x,148,19,18,Snow,18,0,16,.73)

func _jelly() -> void:
	for i in 7:
		var x: int=(i-3)*52
		var y: int=181-abs(i-3)*12
		curl([x,87,x+47,154,x-4,y],21,Iris if i%2==0 else Rose,-47,7)
	for side in [-1,1]:
		cap(side*238,-82,18,Aqua,-20)
		cap(side*257,-119,10,Snow,-37)
	bead(-122,-128,38,7,Snow,9,-.30,4)

func _woodland(fox: bool) -> void:
	for s in [-1,1]:
		if fox:
			facet([s*94,-96,s*208,-191,s*207,-24],Peach,-47)
			facet([s*126,-94,s*192,-160,s*193,-68],Milk,-32)
			bead(s*178,93,68,28,Milk,-15,-s*.48)
		else:
			cap(s*148,-126,63,Wood,-62)
			cap(s*148,-126,41,Peach,-36)
		eye(s*67,126,28,9)
	bead(0,135,66,32,Milk,17)
	bead(0,124,19,12,Cocoa,44)
	curl([-15,143,0,157,15,143],4,Cocoa,42,6)

func _scarf() -> void:
	for s in [-1,1]:
		bar(s*220,-116,s*220,119,33,Cherry,-28)
		for j in 7:
			var y: int=j*37-111
			bar(s*226,y,s*(264-j%2*8),y+7,12,Cherry if j%2==0 else Sun,-59)
		bar(s*225,-91,s*225,91,8,Milk,12)

func _belt() -> void:
	for i in 4:cap(-229,-78+i*52,7,Copper,9)
	for s in [-1,1]:bar(210,s*103,265,s*103,16,Sun,22)
	bar(265,-103,265,103,16,Sun,22)
	bar(214,-103,214,103,12,Sun,22)
	bar(216,0,259,0,11,Copper,20)

func _wings(butterfly: bool) -> void:
	for s in [-1,1]:
		if butterfly:
			bead(s*167,-82,112,81,Iris,-69,-s*.65)
			bead(s*139,104,88,68,Rose,-55,s*.43)
			bead(s*218,-121,27,35,Sun,-28,s*.5)
			curl([s*9,-146,s*21,-191,s*69,-186],6,Cocoa,-40)
			cap(s*69,-186,12,Cherry,-37)
		else:
			bead(s*148,-91,131,52,Aqua,-57,-s*.44)
			bead(s*151,88,128,43,Mint,-50,s*.34)
			cap(s*19,-155,25,Aqua,-37)
			eye(s*19,-162,1,9)
	for i in 3:bead(0,138+15*i,21-i*4,15,Plum if butterfly else Blue,-33+i*3)
	if butterfly:cap(0,-146,20,Plum,-34)

func _rocket() -> void:
	facet([175,-82,266,2,177,81],Cherry,-38)
	for s in [-1,1]:
		facet([-121,s*63,-222,s*167,-79,s*127,-11,s*84],Cherry,-55)
		bead(-146,s*119,22,9,Milk,-14,-s*.33)
	bar(-234,-57,-234,57,20,Blue,-35)
	for y in [-35,0,35]:bead(-239,y,34,18,Sun if y!=0 else Peach,-57)

func _planet() -> void:
	bead(0,0,280,62,Sun,-48,-.36)
	bead(0,0,265,46,Iris,-46,-.36)
	bead(-176,-116,40,40,Mint,-51)
	bead(-182,-125,30,27,Aqua,-19)
	cap(196,126,20,Sun,-39)
	cap(237,95,10,Snow,-30)

func _umbrella() -> void:
	bar(0,104,0,171,15,Copper,-30)
	curl([0,169,2,203,43,178],15,Copper,-30)
	cap(0,-152,16,Sun,-33)
	for i in 7:
		var x: int=(i-3)*64
		bead(x,134-abs(i-3)*11,39,22,Milk if i%2==0 else Blue,-25)
	for s in [-1,1]:bead(239*s,29,10,20,Aqua,-46,s*.2)

func _boot() -> void:
	facet([-228,-44,-226,-178,-23,-178,-20,-59],Sun,-64)
	bar(-227,-173,-23,-173,28,Cherry,-28)
	bar(-209,137,215,137,33,Copper,-47)
	for i in 8:bar(-193+i*52,146,-181+i*52,146,23,Wood,-44)
	flower(-170,-155,21,Milk,17)

func _car() -> void:
	for side in [-1,1]:_wheel(side*142,140,49)
	facet([-139,-89,-96,-183,34,-183,156,-84],Blue,-56)
	bar(-86,-177,30,-177,15,Aqua,-36)
	bar(-200,-74,-230,-112,14,Cocoa,-63)
	bar(-252,-116,-192,-116,19,Cherry,-40)
	bead(231,24,25,18,Milk,-33)

func _boat() -> void:
	_waves()
	facet([-263,-12,273,-31,196,100,-193,124],Blue,-61)
	facet([-144,-94,-88,-173,26,-173,176,-97],Aqua,-52)
	bar(-90,-174,22,-174,10,Milk,-33)
	bar(-139,-113,-139,-185,7,Wood,-41)
	facet([-143,-186,-204,-161,-143,-142],Cherry,-30)

func _drum() -> void:
	for side in [-1,1]:
		bar(-217,side*136,217,side*136,28,Cherry,-28)
		bar(side*235,-105,side*235,105,19,Sun,-14)
		bar(93*side,-113,-75*side,-191,13,Wood,-67)
		cap(-75*side,-191,17,Sun,-48)
		for j in 4:cap(229*side,j*53-79,7,Milk,13)

func _bell() -> void:
	f.arc(_v(0,-147,-45),39,12,.0,PI,Sun)
	cap(0,146,36,Copper,-32)
	bar(-227,124,227,124,32,Sun,-35)
	for s in [-1,1]:bead(s*61,-146,54,23,Cherry,-37,-s*.37)
	cap(0,-144,20,Cherry,-4)

func _hat() -> void:
	bead(0,128,275,34,Iris,-41)
	bar(-209,118,210,118,24,Plum,-37)
	bead(135,-141,76,20,Aqua,-49,-.65)
	bead(170,-133,65,15,Sun,-46,-.83)
	flower(194,128,32,Rose,28)

func _dress() -> void:
	for s in [-1,1]:
		bead(s*125,-121,60,51,Iris,-53,s*.33)
		facet([s*76,-142,s*269,141,s*133,148],Blue,-59)
		bead(s*34,-145,40,21,Milk,-31,s*.53)
	for j in 9:bead((j-4)*51,137,30,14,Milk,-17)
	cap(0,-144,14,Sun,9)

func _bridge() -> void:
	for s in [-1,1]:
		bar(s*205,-89,s*205,154,40,Wood,-52)
		bead(s*210,155,53,19,Wood,-39)
		bar(218*s,-99,218*s,-175,19,Copper,-30)
		cap(s*218,-179,15,Sun,-20)
		curl([s*218,-171,s*179,-133,0,-147],7,Wood,-52,10)
	for i in 3:f.arc(_v((i-1)*119,174,-30),53,12,.0,PI,Copper)
	for i in 4:bead(-171+i*113,174,52,11,Aqua,-24)

func _tower() -> void:
	for x in [-201,-140,-79,79,140,201]:
		bar(x,-108,x,-152,38,Iris,-52)
	for side in [-1,1]:bead(side*145,141,78,34,Wood,-54)
	bar(0,-112,0,-202,8,Copper,-57)
	facet([5,-203,78,-185,5,-162],Cherry,-37)

func _lantern() -> void:
	f.arc(_v(0,-108,-58),87,8,0,PI,Copper)
	bar(-95,-146,95,-146,26,Sun,-37)
	bar(-87,143,87,143,26,Sun,-37)
	for side in [-1,1]:
		bead(223*side,0,22,74,Cherry,-29)
		cap(side*152,119,13,Sun,-18)
	for i in [-1,0,1]:bar(12*i,148,25*i,181,10,Cherry,-40)

func _lamp() -> void:
	facet([-260,110,-144,-133,144,-133,260,110],Peach,-44)
	bar(-232,113,232,113,18,Copper,-29)
	cap(0,-148,18,Sun,-44)
	bar(0,134,0,171,32,Sun,-34)
	bead(0,172,125,13,Copper,-42)
	bar(198,106,198,156,5,Copper,-31)
	cap(198,159,12,Sun,-31)

func _mask(rabbit: bool) -> void:
	for side in [-1,1]:
		if rabbit:
			bead(side*95,-132,40,79,Milk,-57,side*.44)
			bead(side*96,-142,21,59,Rose,-23,side*.44)
		else:
			cap(side*161,-113,63,Night,-57)
			cap(side*161,-113,39,Plum,-29)
		bead(side*165,92,23,11,Rose,19,-side*.54,6)
	bead(-30,145,37,18,Cherry,-28,.4)
	bead(30,145,37,18,Cherry,-28,-.4)
	cap(0,145,15,Sun,7)

func _windmill() -> void:
	for sx in [-1,1]:
		for sy in [-1,1]:
			var x: int=sx*220
			var y: int=sy*125
			var shade: Color=Sun if sx*sy==1 else Cherry
			facet([0,0,x-sy*38,y+sx*50,x+sy*39,y-sx*33],shade,-55)
			facet([x*.68,y*.68,x-sy*38,y+sx*50,x,y],shade.lightened(.20),-37)
	bar(0,50,0,185,23,Wood,-70)

func _spinner() -> void:
	bar(0,-115,0,-169,32,Copper,-39)
	bar(-28,-172,28,-172,26,Sun,-37)
	facet([-128,98,0,192,128,98],Iris,-46)
	cap(0,180,13,Sun,-29)
	for side in [-1,1]:
		bead(side*212,0,46,19,Aqua,-28)
		bead(side*239,0,24,9,Milk,-10)

func _pillow() -> void:
	for sx in [-1,1]:
		for sy in [-1,1]:
			bead(209*sx,124*sy,46,43,Iris,-48)
			cap(234*sx,151*sy,14,Sun,-25)
			flower(193*sx,112*sy,14,Rose,17)
	for i in 7:bead(-145+i*48,-141,12,3,Milk,11)

func _quilt() -> void:
	bar(-224,-142,224,-142,46,Blue,-23)
	bar(-215,140,215,140,25,Aqua,-30)
	for x in range(-192,193,48):bar(x,144,x,164,8,Milk,-39)
	cap(225,-142,22,Aqua,-3)
	cap(225,-142,13,Milk,9)
	cap(225,-142,6,Blue,15)

func _book() -> void:
	for s in [-1,1]:
		facet([0,-146,s*221,-174,s*252,143,0,170],Cherry,-58)
		facet([0,-142,s*211,-164,s*236,135,0,155],Milk,-40)
		bar(0,s*130,0,s*161,11,Copper,17)
	facet([119,133,147,133,148,183,132,168,118,184],Mint,5)

func _film() -> void:
	for s in [-1,1]:
		bar(-214,s*143,214,s*143,39,Night,-16)
		for i in 11:bar(i*40-204,s*148,i*40-196,s*148,12,Milk,7)
	cap(-231,-133,37,Iris,-47)
	for i in 5:cap(-231+cos(i*TAU/5)*23,-133+sin(i*TAU/5)*23,8,Milk,-18)

func _kettle() -> void:
	f.arc(_v(-183,5,-46),78,18,.51*PI,1.49*PI,Mint,20)
	facet([178,35,223,-118,270,-129,242,-9,211,57],Mint,-37)
	bar(221,-118,266,-130,16,Aqua,-22)
	bead(0,-147,97,18,Mint,-33)
	cap(0,-169,22,Sun,-36)
	for pos in [[217,-160,14],[245,-183,9],[161,-159,21]]:
		bead(pos[0],pos[1],pos[2],pos[2],Aqua,-36,0,-1,.73)

func _machine() -> void:
	bar(125,-110,125,-177,56,Iris,-53)
	bar(85,-173,165,-173,19,Copper,-43)
	for p in [[116,-183,19],[158,-181,21],[190,-191,14]]:cap(p[0],p[1],p[2],Snow,-58)
	for s in [-1,1]:
		bead(s*169,143,58,26,Plum,-47)
		bar(s*231,-68,s*231,68,32,Iris,-12)
		for i in [-1,0,1]:cap(s*232,i*43,10,[Sun,Cherry,Aqua][i+1],11)
	cap(-121,-145,39,Copper,-24)
	cap(-121,-145,32,Milk,8)
	bar(-122,-146,-104,-163,6,Cherry,33)

# 画笔本身是一个有表情的立体小徒弟。笔尖原点与笔迹的当前弧长位置对齐。
func brush() -> Forge:
	bead(0,-77,20,42,Mint,-4,0,17)
	bead(0,-79,24,23,Aqua,2)
	bar(-14,-47,14,-47,13,Sun,2)
	bar(-11,-36,11,-36,10,Copper,4)
	facet([-15,-32,15,-32,11,-15,0,0,-12,-14],Wood,9,14)
	bead(-4,-23,7,14,Peach,8,-.17)
	for side in [-1,1]:
		eye(9*side,-79,22,4)
		bead(16*side,-71,5,3,Rose,21)
		bead(23*side,-61,11,7,Milk,-3,-.45*side)
	curl([-5,-70,0,-64,5,-70],2.6,Cocoa,23,5)
	cap(0,-113,11,Sun,-6)
	bead(-10,-112,13,6,Mint,-10,.53)
	return f
