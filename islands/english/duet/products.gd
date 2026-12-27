extends "res://english/duet/clay.gd"
## 一件物品在挑选时是小样，成交后由各自的机关真正改变。每张订单还有两种可保留的定制结果。
func _postcard(code:String,tint:int,working:bool) -> void:
	box(v(0,-9),54,35,8,mix_color(tint,WALNUT,.18))
	box(v(0,-7,4),52,32,6,tint)
	for s in [-1,1]:
		rod(v(50*s,-36,11),v(11*s,-7,11),1.8,mix_color(tint,FROST,.52),true)
		rod(v(50*s,21,11),v(0,-16,11),1.9,LINEN,true)
	box(v(0,30,-4),45,14,4,LINEN)
	stripe(v(-37,34,1),v(33,34,1),1.5,MARMALADE,7)
	if working:joint("postmark",v(0,-5,14))
	coin(v(0,-4,13),23,3.1,GOLD)
	coin(v(0,-4,16),20,1.8,FROST)
	small(code,v(0,-2,19),.40)
	if working:fixed()

func _portrait(key:String,tint:int,style:int,active:bool) -> void:
	box(v(0,-5),49,50,8,BRASS)
	box(v(0,-4,4),47,48,6,FROST)
	box(v(0,1,10),41,37,2,tint)
	egg(v(-3,-25,12),38,10,4,0x84d16b)
	if active:joint("photo_subject",v(0,-20,14))
	small(key,v(0,0,17),.77)
	if active:fixed()
	if style>=0:decoration(style,v(32,-34,36),14)
	for s in [-1,1]:
		egg(v(-18*s,-45,13),7,2,2,GOLD)
		bead(v(-7*s,-45,13),2.2,ROUGE)

func _juice(fruit:String,style:int,working:bool) -> void:
	var flavor:int=FLAVORS[["apple","pear","orange"].find(fruit)]
	disk(v(0,-40),32,6,29,SEA)
	disk(v(0,-9,-1),31,30,28,ICE)
	if working:joint("juice_level",v(0,-35))
	disk(v(0,-10,2),30,27,29,flavor)
	if working:fixed()
	disk(v(0,19),35,5,31,FROST)
	disk(v(0,23),31,2,27,mix_color(flavor,FROST,.28))
	coin(v(0,-11,30),18,2.2,FROST)
	small(fruit,v(0,-11,34),.36)
	if style>=0:
		if working:joint("addition",v(13,24))
		var tint:int=RED_BLUE[style]
		rod(v(8,24),v(17,46),3.8,tint,true)
		rod(v(17,46),v(31,51),3.8,tint,true)
		stripe(v(9,26),v(16,45),4.15,FROST,3)
		if working:fixed()
	for j in 3:
		var p:=v(-14-j*6,27+j*4)
		bead(p,6-j,mix_color(flavor,FROST,.72))
		bead(p+v(-1,2,4),1.4,FROST)

func _parcel(key:String,tint:int,active:bool) -> void:
	box(v(0,-25),46,23,28,mix_color(tint,NIGHT,.14))
	box(v(0,-24,2),45,21,29,tint)
	box(v(0,-24,31),6,21,2.3,BUTTER)
	box(v(0,-6),49,5.5,33,LINEN)
	box(v(0,-2),43,2,29,WALNUT)
	if active:joint("lift_toy",v(0,10,2))
	small(key,v(0,20,3),.72)
	if active:fixed()
	if active:joint("parcel_bow",v(0,-16,35))
	little_bow(v(0,-18,35),18,DUCK)
	if active:fixed()

func _picnic(food:String,style:int,active:bool) -> void:
	if active:joint("basket_lift",v(0,-36))
	hoop(v(0,-2,-7),45,48,WALNUT,Basis.IDENTITY)
	hoop(v(0,-2,-5),44,47,FRUIT,Basis.IDENTITY)
	egg(v(0,-20,-8),52,27,32,BRASS)
	egg(v(0,-7),51,7,30,COCOA)
	small(food,v(-15,12,2),.66,roll(.15))
	if style>=0:
		if active:joint("addition",v(20,9,12))
		small(["apple","grapes"][style],v(21,10,8),.58,roll(-.09))
		if active:fixed()
	for i in 9:
		var x:=(i-4)*10.0
		egg(v(x,-22,26-x*x*.005),6.4,19-absf(i-4),6.6,FRUIT if i%2 else BISCUIT,roll(x*.003))
	for i in 3:
		var y:=-35+i*13
		rod(v(-42,y,22),v(42,y,22),4.7,TOAST,true)
		rod(v(-27,y,29),v(27,y,29),4.6,TOAST,true)
	egg(v(0,-41),45,6,27,BRASS)
	rod(v(-47,-5,23),v(47,-5,23),6.2,BUTTER,true)
	stripe(v(-42,-4,26),v(42,-4,26),4.3,FROST,8)
	little_bow(v(-9,-14,36),12,ROUGE)
	if active:fixed()

func _mask(part:String,style:int,active:bool) -> void:
	rod(v(31,-14,-2),v(46,-47,-3),4.6,SEA,true)
	egg(v(0,-5),42,36,13,BRASS)
	egg(v(0,-3,2),41,34.5,14,LINEN)
	for s in [-1,1]:
		egg(v(s*24,-13,14),7.5,4,2.3,MELON)
		if part!="eyes":_eye(v(s*14,2,15),4.8)
		if part!="ears":
			bead(v(s*30,17),11,BISCUIT)
			bead(v(s*29,17,6),6.5,MELON)
		egg(v(s*4,-21,16),5.2,1.7,1.6,COAL,roll(s*.29))
	if part!="nose":bead(v(0,-10,17),4.5,ROUGE)
	if active:joint("insert",v(0,0,17))
	match part:
		"ears":small(part,v(0,15,-6),.93)
		"eyes":small(part,v(0,2,17),.64)
		"nose":small(part,v(0,-9,19),.55)
	if active:fixed()
	if style==0:small("hat",v(0,26,9),.60)
	elif style==1:little_bow(v(5,26,20),16,ROUGE)

func _winter(kind:String,tint:int,active:bool) -> void:
	egg(v(0,-21),29,30,24,ICE)
	egg(v(0,-19,2),28,28,24,FROST)
	for s in [-1,1]:
		rod(v(20*s,-19),v(39*s,-3),3,TOAST,true)
		rod(v(35*s,-6),v(35*s,2),2.6,TOAST,true)
		if kind!="coat":bead(v(0,-23-8*s,25),3.3,NIGHT)
	bead(v(0,14),24,LINEN)
	egg(v(0,15,2),24,23,23,FROST)
	for s in [-1,1]:
		_eye(v(10*s,17,23),3.2)
		egg(v(15*s,10,20),4.2,2.4,1.9,MELON)
	for i in 5:bead(v((i-2)*3.6,5+(i-2)*(i-2)*.6,23),1.4,NIGHT)
	cone(v(2,12,28),4.5,9,4.5,MARMALADE,tilt(1.38)*roll(-.32))
	if active:
		joint("sewn",v(0,0,4))
		pin("snowman_"+kind)
	match kind:
		"hat":
			begin(v(0,40,1),roll(-.13),.75)
			_clothing(kind,tint)
			end()
		"scarf":
			egg(v(0,-4,9),30,6.8,22,mix_color(tint,NIGHT,.25))
			egg(v(0,-2,10),29,5.2,22,tint)
			box(v(11,-18,28),7,16,4,tint,roll(.25))
			for i in 2:box(v(13+i,-26-i*5,31),7,1.45,1.25,LINEN,roll(.25))
			for i in 4:rod(v(9+i*4,-31,29),v(11+i*4,-36,27),1.7,tint,true)
		"coat":
			begin(v(0,-20,11),Basis.IDENTITY,.88)
			_clothing(kind,tint)
			end()
	if active:fixed()

func _glass(tint:int=ICE) -> void:
	# 只做玻璃的轮廓、背釉和反光点。中间留空，避免透明物件互相遮挡。
	coin(v(0,6,-13),44,6,tint)
	hoop(v(0,6,-5),48,48,SKY,Basis.IDENTITY)
	hoop(v(0,6,-3),46,46,mix_color(tint,FROST,.56),Basis.IDENTITY)
	egg(v(-30,31,12),4.2,9.3,3,FROST,roll(-.56),.96)
	bead(v(-36,20,11),2.8,FROST,.96)
	disk(v(0,-38),40,10,29,PINE)
	disk(v(0,-33),42,7,31,SEA)
	disk(v(0,-29),44,3.6,31,BUTTER)
	disk(v(0,-47),41,4.4,30,BRASS)

func _weather_globe(weather:String,style:int,active:bool) -> void:
	if active:joint("rattle",v(0,-38))
	_glass(0x88c0e2 if weather=="rainy" else ICE)
	small(weather,v(1,13,7),.62)
	for i in 7:
		var p:=v(-27+i*8.8,-17+5*(i%3),20)
		if active:joint("snow_dust",p,i)
		if weather=="sunny":star(p,3.9,LEMON,Basis.IDENTITY,.86)
		elif weather=="rainy":egg(p,2,3.4,2,SKY_BLUE,roll(-.26))
		else:bead(p,3.2,FROST)
		if active:fixed()
	if style>=0:small(SEASONS[style],v(0,-37,32),.27)
	if active:fixed()

func _bloom(visitor:String,style:int,active:bool) -> void:
	disk(v(0,-31),28,16,26,MARMALADE)
	disk(v(0,-44),26,4,25,BRASS)
	disk(v(0,-15),32,6,29,BUTTER)
	disk(v(0,-10),28,2,25,WALNUT)
	heart(v(0,-30,26),8,LINEN)
	if active:joint("sprout",v(0,-10))
	rod(v(0,-10),v(-4,25),3.5,LEAF)
	for s in [-1,1]:egg(v(14*s,-2),18,7.6,8,CLOVER,roll(.55*s))
	var tint:int=[MELON,LEMON][style] if style>=0 else LINEN
	flower(v(-8,22),31,tint,Basis.IDENTITY,DUCK if style!=1 else MARMALADE)
	merry(v(-8,24,12),6.8)
	if active:fixed()
	var perch:=v(17,-4,18) if visitor=="snail" else (v(12,27,18) if visitor=="bee" else v(20,36,12))
	if active:joint("visitor",perch)
	small(visitor,perch,.52,roll(-.18))
	if active:fixed()

func _strand(count:int,style:int,working:bool) -> void:
	hoop(v(0,6),49,40,BRASS,Basis.IDENTITY)
	hoop(v(0,6,2),47,38,BUTTER,Basis.IDENTITY)
	little_bow(v(0,43,4),12,SEA)
	var colors:=[MELON,SKY,LEMON,MINT,APRICOT]
	for i in count:
		var a:=(i-(count-1)*.5)*.69
		var p:=v(42*sin(a),13-32*cos(a),10)
		if working:joint("bead_in",p,i)
		begin(p,roll(a*.48),.29 if count>=4 else .35)
		_shell_piece(colors[i],false)
		end()
		if working:fixed()
	decoration(style,v(0,-40,14),13.0)

func _trip(vehicle:String,style:int,working:bool) -> void:
	box(v(0,-24,-5),56,23,7,HONEY)
	box(v(0,-23,-2),54,21,6,FROST)
	stripe(v(18,-40,6),v(18,-5,6),1.4,BRASS,5)
	if style>=0:small(ROUTES[style],v(-16,-23,9),.48)
	if working:joint("ticket_hole",v(36,-22,6))
	coin(v(36,-22,6),10,1.8,BRASS)
	coin(v(36,-22,7),8,1.9,WALNUT)
	if working:fixed()
	if working:joint("travel",v(0,17))
	small(vehicle,v(0,19),.81,yaw(-.11))
	if working:fixed()

func _care(goods:String,style:int,working:bool) -> void:
	hoop(v(0,18,-9),29,27,GOLD,Basis.IDENTITY)
	box(v(0,-5,-10),42,37,14,SEA)
	small(goods,v(0,17,7),.73)
	box(v(0,-23,21),43,23,11,CLOVER)
	box(v(0,-3,23),44,5,12,CELADON)
	stripe(v(-38,-33,34),v(38,-33,34),1.25,FROST,12)
	rod(v(-8,-38,34),v(-8,-1,34),2.9,PINE,true)
	for i in 8:box(v(-8,-37+5*i,36),3,1.1,1.1,BUTTER)
	if working:joint("zipper",v(-8,0,37))
	hoop(v(-8,-5,41),5,8,DUCK,Basis.IDENTITY)
	bead(v(-8,0,36),4.4,FRUIT)
	if working:fixed()
	decoration(style,v(15,-17,36),12.5)

func _dancer(which:String,style:int,working:bool) -> void:
	disk(v(0,-40),43,8,28,SEA)
	disk(v(0,-34),45,4,30,LINEN)
	for i in 5:bead(v(-26+i*13,-41,27-i%2),3.4,BUTTER)
	begin(v(0,0),Basis.IDENTITY,.68)
	if working:joint("dance",v(0,-45))
	if style<0:small("teddy")
	else:
		var who:="bunny" if style==0 else "bear"
		character(who,who)
	if working:fixed()
	end()
	if which=="jump":
		for s in [-1,1]:
			rod(v(33*s,4),v(33*s,21),2.2,DUCK,true)
			for n in [-1,1]:rod(v(33*s+6*n,13),v(33*s,22),2.5,DUCK,true)
	elif which=="turn":
		hoop(v(0,-12),38,18,GOLD,tilt(-1.2))
		cone(v(36,-8),5,8,6,MARMALADE,roll(1.0))
	else:
		for s in [-1,1]:
			for n in [-1,1]:rod(v(29*s,3*n),v(38*s,7*n),2.1,DUCK,true)

func _badge(letter:String,key:String,style:int) -> void:
	# 印章右上角的图案与左侧的大写字母一起留下。
	coin(v(0,3,-12),47,11,SEA)
	coin(v(0,3,-3),45,6,BUTTER)
	coin(v(0,3,2),42,4,FROST)
	joint("impression",v(0,3,8))
	pin("letter_"+letter,v(-14,5,10))
	thin_letter(letter,v(-14,5,10),.77,PINE)
	small(key,v(18,10,10),.42)
	fixed()
	decoration(style,v(16,-19,11),10)
	disk(v(0,-45,-3),31,5,17,WALNUT)
	disk(v(0,-40,-4),25,5,14,GOLD)

func _letter_boat(letter:String,key:String,tint:int) -> void:
	egg(v(0,-26),54,21,25,SEA)
	box(v(0,-16),56,5.2,25,LINEN)
	for n in 4:
		coin(v(-31+n*20,-29,22),5.7,2.7,GOLD)
		coin(v(-31+n*20,-29,24),3.4,1.8,SKY)
	rod(v(-34,-16,-3),v(-34,51,-3),3.4,BRASS,true)
	bead(v(-34,52,-3),5.2,DUCK)
	joint("raise_sail",v(-34,-11))
	for i in 7:
		var h:=26-1.1*i
		box(v(-27+i*11,16,4*sin(i*.74)),6.8,h,3.1,mix_color(tint,FROST,.14 if i%2 else .02))
	rod(v(-35,43,1),v(39,36,0),2.0,LINEN,true)
	pin("letter_"+letter,v(-13,17,8))
	thin_letter(letter,v(-13,17,8),.56,FROST)
	small(key,v(19,16,9),.45)
	fixed()

func _night_light(letter:String,key:String,style:int) -> void:
	_glass(NIGHT)
	joint("lit",v(0,7,0))
	coin(v(0,6,-7),39,4.1,BUTTER,Basis.IDENTITY,.91)
	pin("letter_"+letter,v(-17,7,1))
	thin_letter(letter,v(-17,7,1),.62,PINE)
	small(key,v(16,8,4),.46)
	for s in [-1,1]:star(v(13*s,-16,5),5.5,FROST,Basis.IDENTITY,.99)
	fixed()
	if style>=0:small(SEASONS[style],v(0,-36,33),.24)
	rod(v(36,25,1),v(50,25,2),2.1,BRASS,true)
	rod(v(50,25,2),v(50,-14,1),1.2,FROST)
	bead(v(50,-14,2),4.2,DUCK)

func product() -> void:
	var key:String=item.goods
	var tint:int=RED_BLUE[detail] if detail>=0 else 0xcbbea5
	match world:
		0:_postcard(item.id,tint,true)
		1:_portrait(key,ICE,detail,true)
		2:_juice(key,detail,true)
		3:parasol(HUES[key],detail,true)
		4:_parcel(key,tint,true)
		5:_picnic(key,detail,true)
		6:_mask(key,detail,true)
		7:_winter(key,tint,true)
		8:_weather_globe(key,detail,true)
		9:_bloom(key,detail,true)
		10:_strand(QUANTITIES.find(item.id)+1,detail,true)
		11:_trip(key,detail,true)
		12:_box_scene(key,tint,true)
		13:_care(key,detail,true)
		14:_dancer(key,detail,true)
		15:_badge(item.letter,key,detail)
		16:_letter_boat(item.letter,key,tint if detail>=0 else SEA)
		17:_night_light(item.letter,key,detail)

func sample(pair:Dictionary,role:int) -> void:
	var key:String=pair.goods
	if role==1:
		small(key)
		return
	match world:
		0:_postcard(pair.id,LINEN,false)
		1:_portrait(key,ICE,-1,false)
		2:_juice(key,1,false)
		3:parasol(HUES[key],-1,false)
		4:
			small(key,v(0,5),.90)
			little_bow(v(22,-22,21),13,DUCK)
		5:
			disk(v(0,-31),47,6,40,SKY_BLUE)
			disk(v(0,-26),45,4,37,FROST)
			small(key,v(0,4,4),.83)
		6:_mask(key,-1,false)
		7:
			begin(v(0,-4),Basis.IDENTITY,.86)
			_winter(key,SEA,false)
			end()
		8:_weather_globe(key,-1,false)
		9:_bloom(key,0,false)
		10:
			coin(v(0,0,-13),47,6,SEA)
			small(pair.id,v(0,-1,4),.89)
		11:_trip(key,-1,false)
		12:_box_scene(key,SKY_BLUE)
		13:small(pair.id)
		14:_dancer(key,0,false)
		_:letter_key(pair.letter)

func add_on(m,index:int) -> void:
	var code:String=m.trim_id(index)
	match m.shop[2]:
		"envelope":_postcard(item.id,RED_BLUE[index],false)
		"straw":
			var hue:int=RED_BLUE[index]
			rod(v(-12,-40),v(6,28),7,hue,true)
			rod(v(6,28),v(31,37),7,hue,true)
			stripe(v(-12,-39),v(5,25),7.5,LINEN,6)
			stripe(v(7,28),v(31,37),7.5,LINEN,2)
		"box":
			box(v(0,-9),40,30,26,RED_BLUE[index])
			box(v(0,17),45,7,28,mix_color(RED_BLUE[index],NIGHT,.18))
			box(v(0,-9,27),6,30,2,LINEN)
			little_bow(v(0,29,17),15,GOLD)
		"cloth":
			var hue:int=RED_BLUE[index]
			disk(v(0,0),25,29,24,hue)
			for i in 6:disk(v(0,-23+i*9),28,3.7,25,hue)
			for s in [-1,1]:disk(v(0,31*s),35,5,33,BRASS)
			egg(v(0,35),13,3,11,WALNUT)
		"petal":
			rod(v(0,-39),v(0,9),4,CLOVER)
			flower(v(0,10),35,HUES[code],Basis.IDENTITY,GOLD)
			egg(v(14,-20),17,6,7,LEAF,roll(.5))
		"ball":_ball(RED_BLUE[index])
		"sail":
			rod(v(-25,-36),v(-25,38),3,BRASS,true)
			for i in 6:box(v(-19+i*10,6,3*sin(i)),6,27-2*i,4,RED_BLUE[index])
			star(v(3,8,10),12,LINEN,Basis.IDENTITY)
		_:small(code)
