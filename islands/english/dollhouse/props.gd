extends "res://islets/studio.gd"
## 玩具屋的独立陶艺台。小件安放在约一百单位的局部空间，房间变换与触点由外层统一控制。
## 复用小岛的圆角模具、着色器与少量基础造型，角色和家具单独塑形。
const OAT:=0xfff1ce
const HAZEL:=0x9f522f
const GLAZE:=0xfff9eb
const JADE:=0x16a894
const RUBY:=0xe8434c
const MERINGUE:=0xffe6c2
const BLUEBERRY:=0x517ec7
const CANDY:=0xfb7897
const LAVENDER:=0xc3a7ee
const LEMON_DROP:=0xffdc41
const BOW_RIBBON:=0xd9679c
const BOW_LINING:=0xa987e0
const TOY_BELL:=0xe58751
const SEED_COLORS:={"red_seed":RUBY,"blue_seed":0x488bf0,"yellow_seed":LEMON_DROP}
var labels:={}
var model
var opened:=false

func clip(key:String,local:=Vector3.ZERO,weight:=0.0) -> void:
	moving(Motion.TOY,local)
	labels[motion]=[key,weight]

func party_tone() -> int:
	return [CORAL,0x428ce0,0xdc5065][model.day]

func mini_toy(which:String,r:float=1.0) -> void:
	# 工坊、装礼盒、拆礼盒与卧室玩具始终共用同一模具和配色。
	begin(v(0,-32 if which=="train" else -25),yaw(-0.12),r*0.70)
	_vehicle(which)
	end()

func _vehicle(which:String) -> void:
	# 三天从零件组装三件不同的玩具。尚未上漆时保留裸木纹色。
	match which:
		"car":
			var car_color:=RUBY if model.toy_parts.has("paint_car") else 0xdca774
			box(v(0,25),67,14,26,car_color)
			egg(v(-8,42),41,31,22,car_color)
			egg(v(-8,45,12),32,22,14,SKY)
			box(v(-6,47,27),3,17,3,car_color)
			bead(v(62,30,16),8,LEMON)
		"plane":
			var fuselage:=0x3688ee if model.toy_parts.has("paint_plane") else 0xdca774
			egg(v(0,36),68,22,22,fuselage)
			egg(v(-50,50),11,24,9,fuselage,roll(0.34))
			egg(v(22,49,11),25,14,13,SKY)
			if model.toy_parts.has("wings"):
				for side in [-1,1]:
					egg(v(-3,37,49*side),21,6,49,GLAZE,yaw(-0.32*side))
					egg(v(-19,36,79*side),16,6,13,fuselage)
			clip("propeller",v(66,36))
			egg(v(66,36),4.8,32,6.3,GOLD,tilt(0.41))
			bead(v(71,36),7.6,RUBY)
			fixed()
		"train":
			box(v(0,20),68,12,27,0x59b8b6)
			box(v(-32,46),25,27,24,RUBY)
			box(v(-32,75),31,6,27,0x487cb6)
			box(v(-32,50,23),16,14,4,GLAZE)
			disk(v(28,35),23,33,20,MINT,roll(PI/2))
			coin(v(45,31,22),10,3,GOLD)
			if model.toy_parts.has("chimney"):
				begin(v(34,67),Basis.IDENTITY,0.59)
				_parts("chimney")
				end()
			if model.toy_parts.has("train_bell"):
				begin(v(-32,73),Basis.IDENTITY,0.32)
				# 模具默认采用房间配色。孩子亲手装上的铃铛、蝴蝶结前往别处时仍然保留原色。
				var former:=second
				second=TOY_BELL
				bell()
				second=former
				end()
	if model.toy_parts.has("wheels"):
		for side in [-1,1]:
			for depth in [-1,1]:
				var c:=v(side*37,10,depth*23)
				coin(c,15,7,DARK)
				clip("wheel",c)
				coin(c+v(0,0,7.2),10,2,OAT)
				star(c+v(0,0,10),7,GOLD,Basis.IDENTITY)
				fixed()
	if model.toy_parts.has("sticker"):star(v(14,28,29),12,LEMON,Basis.IDENTITY)

func character(key:String,kind:String) -> void:
	var fur:=MILK if kind=="bunny" else 0xd98a4d
	var belly:=MERINGUE if kind=="bunny" else 0xffda9d
	var dress:=0xf37696 if kind=="bunny" else JADE
	var in_bed:bool=model.chapter=="sleep" and model.has("tuck_in")
	var asleep:bool=in_bed and model.has("lights")
	# 圆润的布偶手脚与有缝边的背带裤。戴衣服时裤子保留在下层。
	egg(v(0,-20,-3),24,24,19,fur)
	egg(v(0,-27,0),25,18,21,dress)
	egg(v(0,-25,15),17,12,7,belly)
	for side in [-1.0,1.0]:
		egg(v(side*15,-41,7),12,8.3,13,fur,roll(side*0.1))
		egg(v(side*15,-43,15),7,4.4,5,belly)
		box(v(side*12,-15,13),4.2,9,3.8,dress,roll(-side*0.18))
		bead(v(side*11,-17,18),2.6,LEMON)
		clip("arm_"+key,v(side*22,-10),side)
		egg(v(side*25,-18,7),8,15,8.4,fur,roll(-side*0.4))
		egg(v(side*29,-25,11),6.8,7.3,6.7,belly)
		fixed()
	star(v(0,-24,23),6.0,dress,Basis.IDENTITY)
	clip("head_"+key,v(0,-3))
	if kind=="bunny":
		for side in [-1.0,1.0]:
			clip("ear",v(14*side,30),side)
			egg(v(side*17,43,-3),9.5,20,9.3,fur,roll(-side*0.22))
			egg(v(side*17,45,4),5.8,14.8,4.4,PINK,roll(-side*0.22))
			fixed()
	else:
		for side in [-1,1]:
			bead(v(side*25,38,-1),13,fur)
			bead(v(side*25,39,4),8.7,CANDY)
	egg(v(0,13),34.8,29.6,28,fur)
	if kind=="bear":
		egg(v(0,8,23.8),14,11.4,6.3,belly)
		for k in 3:
			egg(v(-4.5+k*4.5,40,5),3.9,7,4,fur,roll(-0.58))
	for side in [-1.0,1.0]:
		clip("eyes",v(side*14,17,25))
		if asleep:
			for j in [-1,1]:egg(v(side*14+1.9*j,16,25),2.6,0.96,1.5,DARK,roll(j*0.28))
		else:
			egg(v(side*14,17,25),4.5,5.5,3.7,DARK)
			bead(v(side*14-1.2,18.7,28.2),1.66,GLAZE,1)
			bead(v(side*14+1.25,15.1,28),0.76,CREAM)
		fixed()
		egg(v(side*20,9,22.7),5.2,2.7,2.1,PINK,yaw(0.36*side))
		egg(v(side*12.5,25,23),3.6,1.1,1.2,0xeaa27a if kind=="bunny" else HAZEL,roll(-side*0.17))
	var front:=30.3 if kind=="bear" else 28.4
	egg(v(0,11,front),4.7,2.8,2.2,DARK if kind=="bear" else ROSE)
	bead(v(-1,12,front+2),0.8,MILK)
	clip("mouth_"+key,v(0,6.8,front))
	egg(v(0,6.9,front),3.6,1.25,1.65,DARK)
	egg(v(0,6.5,front+1.3),1.8,0.65,0.63,PINK)
	fixed()
	fixed()

func little_friend(key:String) -> void:
	match key:
		"frog":
			begin(v(0,-38),Basis.IDENTITY,0.74)
			frog()
			end()
		"bird":
			egg(v(-3,-4),33,28,28,SKY)
			egg(v(9,13,4),24,23,21,0x75ddff)
			egg(v(-21,-1,11),17,11,12,BLUEBERRY,roll(0.4))
			bead(v(16,15,24),4,DARK)
			bead(v(15,16,27),1.55,GLAZE)
			egg(v(32,8,11),10,5.8,8,GOLD)
			for side in [-1,1]:egg(v(side*12,-30,5),9,4,7,HONEY)
		"fish":fish(v(0,1),1.03)
		"mouse":
			for side in [-1,1]:
				bead(v(side*26,21),17,LAVENDER)
				bead(v(side*26,21,8),12,PINK)
			egg(v(0,-6),33,31,29,LAVENDER)
			merry(v(0,0,27),13)
			bead(v(0,-3,30),3.8,ROSE)
		"butterfly","robot","moon":
			begin(v(0,-41),Basis.IDENTITY,0.71)
			if key=="butterfly":butterfly()
			elif key=="moon":moon()
			else:automaton()
			end()
		"star":
			star(Vector3.ZERO,45,GOLD,Basis.IDENTITY)
			star(v(0,0,6),39,LEMON,Basis.IDENTITY)
			merry(v(0,3,18),11)

func accessory(key:String) -> void:
	match key:
		"pillow","blanket","towel":_linen(key)
		"slippers","shoes":_footwear(key)
		"clock":_alarm()
		"teddy":
			begin(v(0,-44),Basis.IDENTITY,0.78)
			bear()
			end()
		"book":
			begin(v(0,-41),Basis.IDENTITY,0.69)
			book()
			end()
		"flower","flowers":_blossoms(key)
		"mirror":
			begin(v(0,-43),Basis.IDENTITY,0.72)
			mirror()
			end()
		"soap","duck","toothbrush","comb":_wash_piece(key)
		"cup","milk","juice","butter","bread","strawberry","plate","apple":_food_piece(key)
		"coat","umbrella","hat","bow":_outfit(key)
		"gift":
			begin(v(0,-42),Basis.IDENTITY,0.82)
			gift()
			end()
		"yellow_seed","blue_seed","red_seed":_seed_piece(key)
		"snail":
			begin(v(0,-30),Basis.IDENTITY,0.8)
			snail()
			end()
		"carrot":carrot(v(2,-4),1.2,-0.46)
		"can":_can()
		"wheels","wings","chimney","brush","key","sticker":_parts(key)
		"bell":
			begin(v(0,-47),Basis.IDENTITY,0.78)
			bell()
			end()
		"drum","cake":
			begin(v(0,-45),Basis.IDENTITY,0.77)
			if key=="drum":drum()
			else:cupcake()
			end()
		"balloon":
			egg(v(0,11),29,33,27,ROSE,Basis.IDENTITY,0.77)
			egg(v(-12,24,20),5,9,2,PINK,roll(-0.43))
			cone(v(0,-21),5,7,5,RUBY)
			rod(v(0,-24),v(0,-47),1.8,MILK)
			heart(v(0,10,27),11,MILK)
		"toy":mini_toy(model.toy)
		"star":little_friend("star")

func _linen(key:String) -> void:
	var tint:=0xfff0bb if key=="pillow" else 0x74dfd3 if key=="towel" else 0x9b8be0
	var w:=46 if key=="blanket" else 43
	var depth:=25 if key=="pillow" else 15
	box(v(0,-3),w,26,depth,mix_color(tint,PLUM,0.29))
	box(v(0,2,1),w,25,depth,tint)
	if key=="pillow":
		egg(v(0,1),45,30,depth+3,tint)
		for x in [-1,1]:
			for y in [-1,1]:bead(v(x*36,y*20),8.5,tint)
		star(v(0,2,depth+3),12,GOLD,Basis.IDENTITY)
	else:
		box(v(0,19,2),w+1,7.3,depth+2,MERINGUE if key=="blanket" else GLAZE)
		for i in 5:
			var c:=GLAZE if i%2==0 else LEMON
			star(v((i-2)*15,-4+3*(i%2),depth+1.4),5.6,c,Basis.IDENTITY)
			box(v((i-2)*15,-24,5),3.2,4.9,4,CREAM)

func _footwear(key:String) -> void:
	var color:=PINK if key=="slippers" else 0xf1644d
	for side in [-1,1]:
		begin(v(side*22,0),yaw(side*0.22))
		egg(v(0,-10),21,10,29,MERINGUE)
		egg(v(0,0,1),20,14,28,color)
		egg(v(0,10,-6),15,7,17,HAZEL)
		egg(v(0,9,13),19,10,17,color)
		if key=="slippers":
			for k in [-1,1]:egg(v(6*k,21,14),4.2,9.5,4.2,MILK,roll(-k*0.24))
			merry(v(0,10,28),7.3)
		else:
			for j in 2:box(v(0,18,10+8*j),10,2.4,2.4,GLAZE)
		end()

func _alarm() -> void:
	for side in [-1,1]:
		egg(v(side*22,28),16,11,17,RUBY,roll(-side*0.38))
		rod(v(side*17,-16),v(side*25,-37),5,HAZEL,true)
	coin(v(0,-2),36,15,ROSE)
	coin(v(0,-2,14),31,4,CREAM)
	for i in 12:
		bead(v(0,-2,18)+roll(TAU*i/12.0).y*25,2.7 if i%3==0 else 1.55,HAZEL)
	rod(v(0,-2,20),v(0,18,20),2.1,DARK,true)
	rod(v(0,-2,20),v(-8,-15,20),2.5,BLUEBERRY,true)
	bead(v(0,-2,23),4,GOLD)
	rod(v(0,28),v(0,39),3,TOAST)
	box(v(0,39),8,3.6,5,GOLD)

func _blossoms(key:String) -> void:
	var colors:=[LEMON_DROP,0x6ca2ff,0xf05675]
	var color:int=SEED_COLORS.get(model.seed_key(),colors[model.day])
	if key=="flowers":
		egg(v(0,-23),22,20,20,0x6dc0d6)
		disk(v(0,-9),17,5,16,GLAZE)
		heart(v(0,-25,19),7,GLAZE)
		for j in [-1,0,1]:
			var pos:=v(j*23,29-abs(j)*14,-j*3)
			rod(v(0,-8),pos,2.4,LEAF)
			flower(pos,19.5,color if j==0 else [MILK,CANDY][int(j>0)],Basis.IDENTITY)
		return
	rod(v(0,-48),v(0,16),4.2,LEAF)
	for side in [-1,1]:egg(v(14*side,-20+4*side),19,8,6,LIME,roll(0.56*side))
	if model.chapter=="garden" and not model.has("bloom"):
		egg(v(0,10),15,21,14,color)
		for side in [-1,1]:egg(v(9*side,-1,8),6,11,6,LEAF,roll(-0.41*side))
	else:
		flower(v(0,13),31,color,Basis.IDENTITY,HONEY)
		merry(v(0,14,16),6.1)

func _wash_piece(key:String) -> void:
	match key:
		"duck":
			egg(v(-1,-18),32,22,28,LEMON_DROP)
			egg(v(-24,-11,8),19,12,12,GOLD,roll(-0.42))
			bead(v(9,11),24,LEMON)
			egg(v(28,7,10),15,6,13,HONEY)
			bead(v(13,14,21),4,DARK)
			bead(v(11.9,15,24),1.4,MILK)
			egg(v(-3,34),9,5.5,7,GOLD,roll(-0.44))
		"soap":
			box(v(0,-10),37,18,25,CANDY)
			box(v(0,-6),35,16,23,PINK)
			heart(v(0,-6,24),11,MILK)
			for i in 3:
				var p:=v(-18+18*i,17+i%2*10,8-3*i)
				bead(p,9+i,0xb3e8fa,0.87)
				bead(p+v(-3,4,6),3,GLAZE)
		"toothbrush":
			begin(Vector3.ZERO,roll(-0.45))
			box(v(0,-16),8,31,7,MINT)
			box(v(0,18),5,20,5,MINT)
			box(v(-5,32),11,12,6,MINT)
			for i in 4:
				box(v(9,23+i*6),10,3.3,5,GLAZE if i%2==0 else SKY)
			bead(v(0,-27,6),3.8,GLAZE)
			end()
		"comb":
			begin(Vector3.ZERO,roll(0.37))
			box(v(0,13),43,8,8,0xae72dd)
			for j in 9:rod(v(-36+j*9,10),v(-36+j*9,-17),3.3,LAVENDER,true)
			heart(v(0,16,7),6.7,GOLD)
			end()

func _food_piece(key:String) -> void:
	match key:
		"cup":
			hoop(v(26,2),15,19,HONEY,Basis.IDENTITY)
			disk(v(-4,-4),28,27,28,GOLD)
			disk(v(-4,22),30,4,30,GLAZE)
			var liquid:=0xdfab67
			if model.chapter=="bath":liquid=SKY
			if model.has("pour_milk"):liquid=GLAZE
			elif model.has("pour_juice"):liquid=0xffa521
			disk(v(-4,24),25,2,25,liquid)
			heart(v(-5,-3,27),11,GLAZE)
		"milk","juice":
			var milk:=key=="milk"
			var fluid:=GLAZE if milk else 0xffa629
			var lid:=BLUEBERRY if milk else LEAF
			disk(v(0,-9),26,28,25,fluid)
			egg(v(0,17),25,15,25,fluid)
			disk(v(0,30),14,8,14,fluid)
			disk(v(0,39),16,6,16,lid)
			disk(v(0,-9),27,14,26,lid if milk else MILK)
			if milk:heart(v(0,-8,26),10,GLAZE)
			else:
				bead(v(0,-9,26),10,HONEY)
				egg(v(6,1,26),6,3,3,LEAF,roll(0.34))
		"plate":
			begin(Vector3.ZERO,tilt(0.46))
			disk(v(0,-3),44,7,40,0x71bac9)
			disk(v(0,2),45,5,41,GLAZE)
			disk(v(0,7),35,1.3,31,CREAM)
			end()
		"butter":
			box(v(0,-13),39,5.4,25,GLAZE)
			box(v(0,-2),30,12,19,LEMON)
			box(v(-9,9),16,3,15,0xffee95)
		"bread":
			var crust:=0xb76635 if model.has("toast") else 0xe79f54
			var crumb:=0xf3c27b if model.has("toast") else 0xffe8b4
			if model.has("serve_toast"):begin(Vector3.ZERO,tilt(0.72))
			box(v(0,-8),30,26,13,crust)
			egg(v(0,16),37,22,15,crust)
			box(v(0,-8,12),25,22,4,crumb)
			egg(v(0,15,12),31,17,5,crumb)
			for i in 4:bead(v(-12+8*i,-4+(i%2)*14,16),2.5,mix_color(crumb,crust,0.44))
			if model.has("breakfast"):box(v(0,-1,17),1.8,31,1.8,crust)
			if model.has("serve_toast"):end()
		"strawberry":
			egg(v(0,-4),30,34,28,RUBY)
			cone(v(0,-16),23,23,20,RUBY,roll(PI))
			for i in 6:
				var orient:=yaw(i*TAU/6)
				egg(v(0,24)+orient.z*13,8,4,17,LEAF,orient)
			for j in 8:
				var side:float=10*(j%3-1)
				egg(v(side,-15+12*floor(j/3.0),22+3*(j%2)),2.0,3,1.7,LEMON)
		"apple":apple(v(0,-8),34,RUBY)

func _outfit(key:String) -> void:
	match key:
		"hat":
			egg(v(0,-10),46,10.5,32,0xc62945)
			egg(v(0,1),32,27,25,RUBY)
			disk(v(0,-5),32,4.6,26,LEMON)
			flower(v(15,-3,24),10.7,GLAZE,Basis.IDENTITY)
		"bow":
			begin(v(0,-47),Basis.IDENTITY,0.84)
			var before:=Vector2i(accent,second)
			accent=BOW_RIBBON
			second=BOW_LINING
			bow()
			accent=before.x
			second=before.y
			end()
		"coat":
			for side in [-1,1]:
				box(v(32*side,3),10,26,11,BLUEBERRY,roll(0.45*side))
				egg(v(42*side,-17),11,5,11,GLAZE,roll(0.45*side))
			box(v(0,-3),26,34,20,0x52abe3)
			rod(v(0,-33,20),v(0,22,20),1.9,BLUEBERRY)
			for side in [-1,1]:egg(v(11*side,26,18),15,7.8,7,CREAM,roll(0.42*side))
			for y in [-22,-7,8]:bead(v(2,y,21),3.8,GOLD)
		"umbrella":
			rod(v(0,30,0),v(0,-33,0),3.7,TOAST,true)
			hoop(v(-7,-30),9.5,10,TOAST,Basis.IDENTITY)
			egg(v(0,20),43,20,36,LILAC)
			bead(v(0,40),5.6,GOLD)
			for i in 9:
				var pos:=v(cos(i*TAU/9)*31,12,sin(i*TAU/9)*25)
				egg(pos,14,10,12,0x9165d6 if i%2==0 else CANDY)

func _seed_piece(key:String) -> void:
	var tint:int=SEED_COLORS[key]
	egg(v(0,-5),25,34,21,tint,roll(-0.42))
	egg(v(-10,6,15),5,13,5,mix_color(tint,MILK,0.58),roll(-0.36))
	egg(v(7,23),9,4,7,tint)
	rod(v(9,23),v(14,32),2.3,LEAF,true)
	egg(v(21,35),11,5,6,LIME,roll(0.25))

func _can() -> void:
	hoop(v(22,5),17,23,MINT,Basis.IDENTITY)
	hoop(v(0,13),20,24,JADE,Basis.IDENTITY)
	disk(v(0,-11),26,24,25,0x48c9b3)
	disk(v(0,12),27,4,25,JADE)
	rod(v(-18,-20),v(-41,14),6,MINT,true)
	disk(v(-40,15),11,6,11,GOLD,roll(0.67))
	flower(v(0,-10,26),13,MILK,Basis.IDENTITY)

func _parts(key:String) -> void:
	match key:
		"wheels":
			for s in [-1,1]:
				var p:=v(17*s,-4*s,7*s)
				coin(p,23,8,DARK)
				coin(p+v(0,0,7),16,4,MILK)
				star(p+v(0,0,13),10,GOLD,Basis.IDENTITY)
		"wings":
			for s in [-1,1]:
				egg(v(21*s,5),23,12,15,0x74c6e8,roll(0.34*s))
				for j in 3:egg(v((10+9*j)*s,0),9,20,10,GLAZE,roll(-0.65*s))
		"sticker":
			box(Vector3.ZERO,35,35,4,GLAZE,roll(-0.2))
			star(v(0,1,6),28,LEMON_DROP,Basis.IDENTITY)
		"brush":
			begin(v(-16,-38),roll(-0.42),0.83)
			brush(Vector3.ZERO,0,party_tone(),1)
			end()
		"chimney":
			disk(v(0,-6),17,30,18,0x566778)
			disk(v(0,-29),23,6,23,BLUEBERRY)
			disk(v(0,22),25,10,24,RUBY)
			disk(v(0,31),25,4.6,24,GOLD)
			disk(v(0,35),16,1.1,16,DARK)
		"key":
			begin(Vector3.ZERO,roll(-0.55))
			rod(v(0,-36),v(0,15),6,GOLD,true)
			hoop(v(0,21),17,17,HONEY,Basis.IDENTITY)
			for j in 2:box(v(8,-29+10*j),9,3.7,5,GOLD)
			end()
