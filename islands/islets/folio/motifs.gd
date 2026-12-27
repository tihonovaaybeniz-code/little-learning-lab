extends "res://islets/workshop.gd"
## 同一章的五件道具依次来到左页、右页和丝带结。按小岛 id 配物，避免把字母帆船拿到数学岛。
const PIECES := {
	"paint":{
		"dots":["bud","flowerpot","cloudlet","palette","sunflower"],
		"lines":["creek","pebble","raindrop","fish","bridge"],
		"shapes":["blocks","ball","sorter","bow","drum"],
		"fruits":["melon","apple","boat","basket","sun"],
		"sea":["fish","envelope","wand_bubbles","shell","whale"],
		"forest":["squirrel","acorn","paw","mushroom","treehouse"],
		"pattern":["flowerpot","bow","thread","ball","butterfly"],
		"magic":["butterfly","wand","flowerpot","palette","rainbow"],
		"space":["stellar","planet","moon","rocket","tent"],
		"story":["bud","raindrop","sunflower","acorn","flake"],
		"wheels":["car","blocks","bridge","windmill","home"],
		"melody":["drum","notes","ball","keyboard","rabbit"],
		"style":["gown","bow","thread","sun","moon"],
		"homes":["home","lantern","firefly","moon","dome"],
		"light":["sun","spotlight","moon","stellar","lantern"],
		"mood":["smile","cloudlet","moon","bear","mirror"],
		"toys":["spintop","ball","windmill","bear","robot"],
		"bedtime":["cloudlet","lantern","moon","stellar","bear"],
		"comic":["book","chatter","envelope","brushes","rabbit"],
		"invent":["invention","windmill","wand_bubbles","robot","rainbow"]
	},
	"math":{
		"orchard":["rabbit","apple","stairs","tree","basket"],
		"picnic":["hedgie","bench","rabbit","carrots","basket"],
		"sort":["window","blocks","sun","palette","rainbow"],
		"garden":["bud","petal_tower","blocks","sunflower","sun"],
		"pond":["fish","pebble","firefly","frog","moon"],
		"castle":["castle","blocks","horse","gate","sun"],
		"trail":["butterfly","flowerpot","gate","sunflower","bee"],
		"train":["train","bell","clock","lantern","cloudlet"],
		"dock":["hippo","bridge","boat","ring","fish"],
		"tree":["squirrel","treehouse","acorn","blocks","petal_tower"],
		"mirror":["flake","mirror","snowman","gem","moon"],
		"bake":["croissant","cup","portions","bread","cupcake"],
		"bay":["stands","ring","shell","boat","whale"],
		"market":["bread","basket","bakery","croissant","bread_shelf"],
		"sea":["lighthouse","shell","boat","lantern","two_boats"],
		"post":["envelope","mailbox","home","rabbit","post_pair"],
		"stitch":["thread","bow","tape","patch","gown"],
		"build":["crane","blocks","invention","gate","home"],
		"pour":["raindrop","bridge","cloudlet","flowerpot","sunflower"],
		"scale":["twins","blocks","stairs","sorter","castle"],
		"clock":["clock","home","bell","sun_clock","sun"],
		"share":["table","cup","portions","bench","rabbit"],
		"chart":["broadcast","cloudlet","raindrop","weather","bell"],
		"camp":["tent","lantern","gate","moon","stellar"]
	},
	"english":{
		"hello":["rabbit","envelope","bell","home","gift"],
		"pets":["compass","barn","bell","puppy","rabbit"],
		"fruit":["balance","apple","bear","basket","fruit"],
		"colors":["palette","brushes","flowerpot","sunflower","butterfly"],
		"toys":["drum","flag","bear","ball","car"],
		"cafe":["cup","cupcake","basket","bread","sun"],
		"body":["robot","heart","smile","mirror","stellar"],
		"clothes":["snowman","closet","sleigh","flake","bow"],
		"weather":["cloudlet","raindrop","sun","weather","rainbow"],
		"garden":["raindrop","bee","shell","snail","flowerpot"],
		"beach":["sandcastle","shell","crab","flag","sun"],
		"travel":["envelope","plane","mailbox","home","bell"],
		"home":["jack","home","ball","blocks","robot"],
		"feelings":["bear","heart","chatter","rabbit","flowerpot"],
		"move":["flag","ball","clap","rabbit","trophy"],
		"abc":["A","key","tree","mushroom","treehouse"],
		"jkl":["J","boat","cloudlet","ring","sun"],
		"stu":["S","envelope","stellar","planet","moon"]
	}
}
const SEATS := [[0,1,2],[2,3,1],[4,0,3]]

# 与地图相同的展品直接借用模具。这里仅补故事里新出现的种子、小马、钥匙等小道具。
func carve(item:String) -> void:
	moving(Motion.TOY)
	match item:
		"bud":_seed()
		"creek":_creek()
		"petal_tower":_flower_tower()
		"stands":_bleachers()
		"bread_shelf":_bakery_rack()
		"two_boats":_two_sails()
		"post_pair":_post_pair()
		"twins":_twin_towers()
		"jack":_spring_box()
		"clap":_high_five()
		"cloudlet":
			cloud(v(0,62),1.6,0xd5f3ff)
			merry(v(0,66,21),16)
			for i in 3:
				egg(v(25*i-24,21+i%2*7),5.1,9,4.5,SKY,roll(-0.25))
		"pebble":
			for i in 3:
				var p := v((i-1)*31,14+i*23,-14*i)
				egg(p,32,13,23,0x7fcac2 if i%2 else 0x96a7ce)
				egg(p+v(-3,5,5),27,9,20,0xcce4df)
			tuft(v(-32,23),1.13,LIME)
			flower(v(35,82,6),18,accent,Basis.IDENTITY)
		"bridge":_footbridge()
		"melon":_melon()
		"envelope":_mail()
		"squirrel":_squirrel()
		"paw":
			coin(v(0,60),53,11,TOAST)
			coin(v(0,60,9),47,6,CREAM)
			egg(v(0,46,14),23,18,7,BROWN)
			for i in 4:
				var a := (i-1.5)*0.56
				egg(v(33*sin(a),55+33*cos(a),14),7.2,10.4,5.4,BROWN,roll(-a))
		"stellar":
			star(v(0,60),57,GOLD,Basis.IDENTITY)
			star(v(0,60,7),50,LEMON,Basis.IDENTITY,0.81)
			merry(v(0,64,20),13)
			for s in [-1,1]:
				star(v(s*48,58+s*32,2),9.4,MILK,Basis.IDENTITY)
		"notes":
			begin(v(0,59),roll(0.17))
			for s in [-1,1]:
				egg(v(22*s-12,-26),21,14,11,second if s==1 else accent,roll(0.26))
				rod(v(22*s,-22),v(22*s,35),5.7,accent)
			box(v(0,34),27,11,7,accent)
			star(v(42,0,4),13,LEMON,Basis.IDENTITY)
			end()
		"smile":
			bead(v(0,59),49,0xffb285)
			merry(v(0,62,45),16.8)
			flower(v(28,96,23),17,accent,Basis.IDENTITY)
		"spintop":_spinning()
		"stairs":_stairs()
		"hedgie":_hedgehog()
		"bench","table":_picnic(item=="table")
		"window":_glass()
		"horse":_pony()
		"gate":_gate()
		"croissant":_crescent()
		"bread":
			begin(v(0,56),roll(-0.67))
			egg(Vector3.ZERO,29,62,23,TOAST)
			for i in 4:
				egg(v(-4,18*i-24,20),18,4.2,4,CREAM,roll(-0.44))
			end()
		"patch":_quilt()
		"compass":_compass()
		"flag":
			disk(v(0,10),34,7.7,24,second)
			rod(v(-19,9),v(-19,114),5,BROWN)
			bead(v(-19,114),8,GOLD)
			box(v(7,80,0),22,22,6,accent,roll(-0.11))
			box(v(39,79,-7),17,22,6,second,roll(0.13))
			star(v(7,80,6),14,MILK,Basis.IDENTITY)
		"heart":
			for s in [-1,1]:
				egg(v(s*38,65),25,14,9,MILK,roll(s*0.54))
				egg(v(s*35,49),19,8.8,8,CREAM,roll(s*0.24))
			heart(v(0,63,12),55,ROSE)
			egg(v(-14,86,32),5,8,3,CREAM,roll(-0.35))
		"sleigh":_sleigh()
		"crab":_crab()
		"key":_key()
		_:
			fixed()
			_dais(FOCUS,item,1.0,true)
			return
	fixed()

func _seed() -> void:
	egg(v(0,24),51,22,29,TOAST)
	box(v(0,20,22),17,6,3.9,0xe28a46)
	merry(v(0,26,26),13.8)
	rod(v(0,36),v(1,89),5.2,LEAF)
	for s in [-1,1]:
		var h:float = 80.0+s*8
		egg(v(s*21,h),31,14,10,LEAF if s>0 else LIME,roll(s*0.53))
		rod(v(3*s,h-9,9),v(36*s,h+7,9),1.8,0xe3ee95)
	bead(v(29,110,8),6.2,SKY)

func _footbridge() -> void:
	for i in 4:
		egg(v(30*i-45,10+5*(i%2),i*4),23,5,17,SKY)
	for s in [-1,1]:
		box(v(51*s,31,-4),9,21,14,BROWN)
		rod(v(50*s,41,6),v(50*s,85,6),4.7,accent)
		bead(v(50*s,86,6),6.3,GOLD)
	for i in 7:
		var t := (i-3)*0.287
		box(v(18*(i-3),52-14*t*t),10.5,7.3,20,TOAST,roll(-0.39*t))
		if i<6:
			rod(v(18*(i-3),84-8*t*t,5),v(18*(i-2),84-8*(t+0.287)*(t+0.287),5),3.2,accent)

func _melon() -> void:
	egg(v(0,27),56,19,13,LEAF)
	egg(v(0,29,5),51,15,12,CREAM)
	cone(v(0,64),54,41,13,LEAF)
	cone(v(0,63,5),50,40,13,CREAM)
	cone(v(0,61,10),45,39,12,ROSE)
	egg(v(0,30,12),45,11,11,ROSE)
	for i in 5:
		egg(v((i-2)*13,37+15*(i%2),22),2.3,4.3,2.4,DARK,roll((2-i)*0.23))

func _mail() -> void:
	begin(v(0,59),roll(0.09))
	box(Vector3.ZERO,58,39,9,accent)
	box(v(0,1,6),54,35,7,CREAM)
	for s in [-1,1]:
		rod(v(s*50,-30,13),v(0,4,13),2.2,TOAST)
		rod(v(s*50,30,14),v(0,-5,14),3.6,0xe7a565)
		rod(v(s*50,32,16),v(0,-3,16),2.7,MILK)
	coin(v(0,-4,18),14.4,4.2,ROSE)
	heart(v(0,-4,22),10.3,LEMON)
	end()

func _squirrel() -> void:
	egg(v(-37,53,-18),29,47,22,TOAST,roll(0.28))
	bead(v(-40,85,-16),27,HONEY)
	hoop(v(-38,82,6),16.2,15.7,CREAM,Basis.IDENTITY)
	egg(v(9,34),31,31,24,HONEY)
	egg(v(13,32,18),21,23,9,CREAM)
	for s in [-1,1]:
		egg(v(11+18*s,101),11,19,11,BROWN,roll(-0.28*s))
		egg(v(11+19*s,8,10),14,8,10,BROWN)
	bead(v(11,74),32,HONEY)
	egg(v(12,68,24),27,14,8,CREAM)
	merry(v(11,73,30),12.9)
	bead(v(11,72,34),3.5,BROWN)
	bead(v(15,30,29),13,TOAST)
	egg(v(15,37,29),16,7.5,12,BROWN)
	for s in [-1,1]:
		egg(v(14+16*s,32,27),8,11,7,HONEY,roll(s*0.5))

func _spinning() -> void:
	begin(v(0,58),roll(-0.17))
	cone(v(0,-22),43,28,36,accent,roll(PI))
	disk(v(0,4),48,8,43,second)
	disk(v(0,15),38,6,34,LEMON)
	rod(v(0,18),v(0,46),6.7,BROWN)
	bead(v(0,47),10,accent)
	bead(v(0,-49),6,HONEY)
	star(v(0,2,42),10,MILK,Basis.IDENTITY)
	end()

func _stairs() -> void:
	for i in 3:
		var h := 14.0*(i+1)
		var x := 35.0*(i-1)
		box(v(x,h),17,h,23,[accent,second,GOLD][i])
		box(v(x,2*h),18.5,3.2,24.5,MILK)
	star(v(35,102),14,LEMON,Basis.IDENTITY)

func _hedgehog() -> void:
	for i in 9:
		var b := roll((i-4)*0.42)
		cone(v(0,52,-9)+b.y*42.0,16,19,12,0x9f523c if i%2 else BROWN,b)
	egg(v(0,47),50,42,24,BROWN)
	egg(v(0,40,15),43,33,21,CREAM)
	merry(v(0,43,35),15)
	bead(v(0,40,39),4.6,DARK)
	for s in [-1,1]:
		egg(v(20*s,10,20),14,9,10,HONEY)
	apple(v(-21,99,10),19,ROSE)

func _picnic(table:bool) -> void:
	for s in [-1,1]:
		box(v(37*s,24),6,24,11,BROWN,roll(s*0.11))
		if not table:
			box(v(44*s,66,-7),4.6,30,6,BROWN)
	box(v(0,45),59,7.8,26,TOAST)
	if not table:
		for j in 2:
			box(v(0,70+16*j,-4),54,6.2,7,accent if j==0 else second)
		flower(v(33,78,4),11.4,MILK,Basis.IDENTITY)
	else:
		box(v(0,52),48,4,28,CREAM)
		apple(v(-15,72),16,ROSE)
		egg(v(19,66),18,14,15,LIME)

func _glass() -> void:
	for s in [-1,1]:
		box(v(45*s,56),7,54,8,BROWN)
		box(v(0,56+47*s),50,7,9,TOAST)
	for i in 4:
		box(v((i%2)*38-19,34+44*floori(i/2.0)),18.5,21.5,5,[MINT,LEMON,ROSE,SKY][i])
	box(v(0,56,7),3,43,4,CREAM)
	box(v(0,56,7),39,3,4,CREAM)
	star(v(0,56,13),17,GOLD,Basis.IDENTITY)

func _pony() -> void:
	for i in 7:
		var t := (i-3)/3.0
		box(v(16*(i-3),11+9*t*t),10,5.1,9,accent,roll(0.37*t))
	for s in [-1,1]:
		rod(v(30*s,17,3),v(21*s,47,3),8,TOAST)
	egg(v(-44,48,-4),9.5,24,8,BROWN,roll(-0.65))
	egg(v(-3,47),38,19,19,TOAST)
	box(v(-8,59,11),18,10,9,second)
	star(v(-8,59,20),7.9,GOLD,Basis.IDENTITY)
	egg(v(23,69),16,31,15,TOAST,roll(-0.32))
	for i in 4:
		bead(v(6+3*i,66+10*i,-2),10,BROWN)
	egg(v(26,106),7,14,6,TOAST,roll(0.32))
	egg(v(36,87,3),24,16.5,15,TOAST,roll(-0.2))
	egg(v(53,81,9),13,10.7,12,CREAM)
	bead(v(33,91,17),4.3,DARK)
	bead(v(31,92,20),1.5,MILK)
	bead(v(57,82,20),2.5,BROWN)

func _gate() -> void:
	for s in [-1,1]:
		box(v(41*s,48),11,44,11,accent)
		box(v(41*s,9),15,7,16,second)
		box(v(41*s,80),13,5,13,CREAM)
	box(v(0,94),62,9.2,14,second)
	star(v(0,94,17),18.8,GOLD,Basis.IDENTITY)

func _crescent() -> void:
	for i in 9:
		var t := (i-4)*0.437
		var r := 22.0-absf(i-4)*3.1
		egg(v(44*sin(t),40+33*cos(t)),r*0.93,r*1.2,r,TOAST if i%2 else 0xf9b85e,roll(-t))
		egg(v(44*sin(t)-2,45+33*cos(t),r*0.88),r*0.47,r*0.22,2.4,CREAM,roll(-t))

func _quilt() -> void:
	begin(v(0,59),roll(0.18))
	box(Vector3.ZERO,51,51,7,CREAM)
	for i in 4:
		box(v(46*(i%2)-23,46*floori(i/2.0)-23,6),21,21,5.2,[accent,second,PINK,SKY][i])
	for i in 7:
		box(v(12*i-36,0,12),3.6,1,1,MILK)
		box(v(0,12*i-36,12),1,3.6,1,MILK)
	flower(v(0,0,14),18.2,GOLD,Basis.IDENTITY,ROSE)
	end()

func _compass() -> void:
	hoop(v(0,105),14,15,BROWN,Basis.IDENTITY)
	coin(v(0,55),48,12,TOAST)
	coin(v(0,55,10),45,7,GOLD)
	coin(v(0,55,15),39,4,CREAM)
	for j in 8:
		var b := roll(j*PI*0.25)
		box(v(0,55,19)+b.y*33,1.7,4.1,2.5,BROWN,b)
	for s in [-1,1]:
		var b := roll(-0.58 if s==1 else PI-0.58)
		cone(v(0,55,21)+b.y*16.0,9.8,17,4.2,ROSE if s==1 else OCEAN,b)
	bead(v(0,55,24),7,GOLD)

func _sleigh() -> void:
	rod(v(-55,15),v(45,15),4.8,GOLD,true)
	rod(v(45,15),v(59,27),4.8,GOLD,true)
	for s in [-1,1]:
		rod(v(34*s,17),v(28*s,41),4.1,BROWN)
	box(v(-6,42),48,11,20,ROSE)
	box(v(-47,63),8,26,17,ROSE,roll(0.22))
	box(v(5,68),23,19,15,second)
	box(v(5,68,14),4.6,20,5,MILK)
	star(v(5,40,22),9.7,LEMON,Basis.IDENTITY)

func _crab() -> void:
	for s in [-1,1]:
		for j in 3:
			rod(v(s*27,48-j*7),v(s*(51-j*4),39-10*j),4.7,HONEY,true)
		rod(v(s*33,41),v(s*51,71),5.4,CORAL)
		for j in [-1,1]:
			egg(v(s*51+j*7.9,77),9,16,9,ROSE,roll(-j*0.44))
		bead(v(s*17,76,4),12.6,MILK)
		bead(v(s*17,77,16),6,DARK)
		bead(v(s*17-1,79,20),2,MILK)
	egg(v(0,46),40,27,23,CORAL)
	for s in [-1,1]:
		egg(v(s*7,42,23),8,2.4,2,DARK,roll(s*0.39))
		egg(v(s*23,50,19),6,3,2,PINK)

func _key() -> void:
	begin(v(0,60),roll(-0.49))
	rod(v(0,-46),v(0,11),7.2,GOLD,true)
	for j in 2:
		box(v(7,-37+15*j),12,4.7,6,GOLD)
	hoop(v(0,32),23,24,HONEY,Basis.IDENTITY)
	hoop(v(0,33,4),20,21,GOLD,Basis.IDENTITY)
	star(v(0,32,6),13,LEMON,Basis.IDENTITY)
	end()

func _creek() -> void:
	egg(v(0,55),61,48,13,LEAF)
	egg(v(-28,36,5),31,29,10,LIME)
	egg(v(27,72,3),31,25,10,0x9ee074)
	for i in 10:
		var t := 0.27+i*0.72
		var p := v(16*sin(t),15+9.2*i,15)
		egg(p,12.4,13,5,SKY,roll(-cos(t)))
		if i in [1,4,8]:
			egg(p+v(1,4,5),3.1,5.4,1.1,MILK,roll(-cos(t)))
	flower(v(-31,70,17),13,CREAM,Basis.IDENTITY)
	egg(v(35,40,14),11,8,5,0x8195b6)
	egg(v(26,30,15),8,5.1,4,0xacbede)

func _flower_tower() -> void:
	for j in 3:
		var r := 39.0-j*7.2
		var p := v(0,18+j*24)
		box(p,r,12.3,20,[second,accent,LEMON][j])
		box(p+v(0,10),r+2.3,3.2,22,CREAM)
	egg(v(9,83,18),14,6.1,5,LEAF,roll(0.36))
	rod(v(0,75,18),v(-4,103,18),3,LEAF)
	flower(v(-4,103,18),21,accent,Basis.IDENTITY)

func _bleachers() -> void:
	# 三排阶梯向后退，最后一排的新伙伴举起小旗。
	for i in 3:
		var p := v(0,13+27*i,22-18*i)
		box(p,54-3*i,6.3,12,accent if i%2==0 else second)
		box(p+v(0,3,10),52-3*i,1.9,4,CREAM)
		for j in [-1,0,1]:
			var pt := p+v(j*29,16,4)
			bead(pt,10.1,[LIME,LEMON,PINK][(i+j+1)%3])
			for s in [-1,1]:
				bead(pt+v(3*s,1,9),1.7,DARK)
	pennant(v(-44,78,-10),second)

func _bakery_rack() -> void:
	for s in [-1,1]:
		box(v(45*s,51,-7),4.8,47,6,BROWN)
	for j in 3:
		var p := v(0,9+j*30)
		box(p,52,4.5,19,TOAST)
		box(p+v(0,3,17),52,2.1,3,CREAM)
		for i in range(3-j):
			var loaf := p+v((i-1+0.5*j)*(27+7*j),15,5)
			egg(loaf,13.3+5*j,11,10,0xf8ad50)
			for s in [-1,1]:
				egg(loaf+v(4*s,2,8.8),1.6,5.3,2,CREAM,roll(-0.26))
	star(v(0,106,2),12,GOLD,Basis.IDENTITY)

func _two_sails() -> void:
	for s in [-1,1]:
		begin(v(32*s,37-12*s,-7*s))
		var c := second if s>0 else accent
		egg(v(0,0),29,12,13,c)
		box(v(0,8),29,3,13,CREAM)
		rod(v(3*s,8),v(3*s,53),2.2,BROWN)
		cone(v(-6*s,30),12,17,5,MILK,roll(-0.34*s))
		egg(v(11*s,49),9,4.3,4,c,roll(0.2*s))
		bead(v(-7*s,0,13),3.1,LEMON)
		egg(v(0,-10,7),33,4,11,SKY)
		end()

func _post_pair() -> void:
	for s in [-1,1]:
		var p := v(28*s,58)
		var c := accent if s<0 else second
		box(p+v(0,-35),5,18,6,BROWN)
		box(p,24.2,25,13,c)
		egg(p+v(0,22),24.4,16,13,c)
		box(p+v(0,13,13),16,3.7,3,DARK)
		box(p+v(0,18,14),17.2,1.9,3,LEMON)
		if s<0:
			heart(p+v(0,-7,14),12,MILK)
		else:
			star(p+v(0,-7,14),11,MILK,Basis.IDENTITY)

func _twin_towers() -> void:
	# 两块和三块的总高度都严格等于 72，平台、檐口和塔尖也对齐。
	for s in [-1,1]:
		var count := 2 if s<0 else 3
		var height := 72.0/count
		var x:float = s*27.0
		box(v(x,9),24,6,19,TOAST)
		for i in count:
			var p := v(x,15+(i+0.5)*height)
			box(p,20.2,height*0.5,17,[accent,second,LEMON][i])
			coin(p+v(0,0,18),6.4,1.8,MILK)
		box(v(x,89),24,4.7,19,CREAM)
		cone(v(x,104),22,11,20,accent)

func _spring_box() -> void:
	box(v(0,32),46,28,26,TOAST)
	box(v(0,32,23),39,21,6,0xffca7b)
	for s in [-1,1]:
		box(v(36*s,32,29),3,24,2,BROWN)
	coin(v(0,32,30),15,4,CREAM)
	coin(v(0,32,34),11,4,ROSE)
	box(v(-38,72,-9),16,25,14,accent,roll(0.44))
	for i in 5:
		rod(v(-9 if i%2==0 else 9,56+6*i),v(9 if i%2==0 else -9,62+6*i),2.8,OCEAN)
	moving(Motion.FLOAT,v(6,100))
	bead(v(6,100),22,second)
	star(v(6,100,20),12.5,LEMON,Basis.IDENTITY)
	fixed()

func _high_five() -> void:
	# 两只软陶手套在上方相碰，拇指向内，四指沿指缝错开。
	for s in [-1,1]:
		begin(v(29*s,48),roll(0.34*s))
		moving(Motion.ROCK,v(0,-25),0.0 if s>0 else PI)
		box(v(0,-29),20,9,11,accent if s<0 else second)
		egg(v(0,0),19,24,11,CREAM)
		egg(v(-18*s,4,3),7,16.5,7,CREAM,roll(0.76*s))
		for j in 4:
			egg(v((j-1.5)*8*s,20+[3,7,5,0][j]),5.7,15.1,6,CREAM,roll(-s*(j-1.5)*0.1))
		heart(v(0,-2,12),10,ROSE if s<0 else OCEAN)
		fixed()
		end()
	star(v(0,106),12.8,LEMON,Basis.IDENTITY)
