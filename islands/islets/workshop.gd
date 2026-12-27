extends "res://islets/studio.gd"
## 目录绑定学科与稳定主题编号，调整课程顺序不会把小岛配错。
## 每页由地貌、两种主题色、主展品、小展品、岛边装饰构成。
const ATLAS := {
	"paint":{
		"dots":["spring",CORAL,LEMON,"palette","sunflower","bloom"],
		"lines":["pine",OCEAN,SKY,"windmill","kite","sprout"],
		"shapes":["sky",ROSE,MINT,"blocks","sorter","sprout"],
		"fruits":["meadow",ROSE,GOLD,"basket","apple","picnic"],
		"sea":["ocean",APRICOT,GOLD,"whale","fish","coral"],
		"forest":["pine",CORAL,LEMON,"mushroom","acorn","fir"],
		"pattern":["honey",ROSE,MINT,"thread","bow","buttons"],
		"magic":["candy",LILAC,ROSE,"butterfly","wand","bloom"],
		"space":["dusk",ROSE,SKY,"rocket","planet","stars"],
		"story":["meadow",ROSE,MINT,"easel","brushes","bloom"],
		"wheels":["sky",CORAL,MINT,"car","boat","sprout"],
		"melody":["honey",LILAC,PINK,"keyboard","drum","buttons"],
		"style":["candy",PINK,LILAC,"gown","bow","bloom"],
		"homes":["meadow",HONEY,MINT,"dome","home","sprout"],
		"light":["dusk",ROSE,PLUM,"puppet","spotlight","stars"],
		"mood":["spring",MINT,PINK,"mirror","flowerpot","bloom"],
		"toys":["sky",OCEAN,GOLD,"robot","bear","buttons"],
		"bedtime":["dusk",LILAC,LEMON,"moon","lantern","stars"],
		"comic":["candy",LILAC,CORAL,"book","chatter","bloom"],
		"invent":["pine",GOLD,SKY,"invention","windmill","fir"]
	},
	"math":{
		"orchard":["spring",CORAL,LEAF,"tree","basket","fruit"],
		"picnic":["meadow",GOLD,MINT,"rabbit","carrots","picnic"],
		"sort":["honey",OCEAN,ROSE,"sorter","blocks","buttons"],
		"garden":["spring",PINK,ROSE,"tall","mushroom","sprout"],
		"pond":["dusk",MINT,SKY,"frog","firefly","reeds"],
		"castle":["sky",CORAL,SKY,"castle","gift","sprout"],
		"trail":["meadow",APRICOT,PINK,"butterfly","flowerpot","bloom"],
		"train":["pine",CORAL,MINT,"train","gem","fir"],
		"dock":["ocean",APRICOT,OCEAN,"hippo","boat","palm"],
		"tree":["meadow",HONEY,MINT,"treehouse","acorn","fir"],
		"mirror":["ice",LILAC,OCEAN,"snowman","flake","snow"],
		"bake":["candy",ROSE,LEMON,"cupcake","cup","buttons"],
		"bay":["ocean",CORAL,SKY,"wand_bubbles","whale","coral"],
		"market":["honey",CORAL,LEAF,"bakery","basket","fruit"],
		"sea":["sand",ROSE,OCEAN,"lighthouse","boat","palm"],
		"post":["meadow",ROSE,SKY,"mailbox","gift","sprout"],
		"stitch":["candy",LILAC,MINT,"tape","thread","buttons"],
		"build":["sky",CORAL,OCEAN,"crane","blocks","sprout"],
		"pour":["ocean",MINT,OCEAN,"capacity","raindrop","coral"],
		"scale":["meadow",CORAL,MINT,"balance","apple","fruit"],
		"clock":["spring",OCEAN,ROSE,"sun_clock","clock","bloom"],
		"share":["honey",ROSE,MINT,"portions","cup","picnic"],
		"chart":["sky",GOLD,OCEAN,"broadcast","weather","sprout"],
		"camp":["pine",APRICOT,OCEAN,"tent","lantern","fir"]
	},
	"english":{
		"hello":["meadow",LILAC,MINT,"clock","sun","bloom"],
		"pets":["spring",GOLD,SKY,"barn","puppy","fir"],
		"fruit":["meadow",MINT,ROSE,"fruit","basket","fruit"],
		"colors":["candy",PINK,LEMON,"rainbow","flowerpot","bloom"],
		"toys":["honey",OCEAN,ROSE,"bear","ball","buttons"],
		"cafe":["spring",ROSE,MINT,"cup","cupcake","picnic"],
		"body":["sky",LILAC,SKY,"tooth","sun","sprout"],
		"clothes":["candy",ROSE,SKY,"closet","bow","buttons"],
		"weather":["sky",CORAL,OCEAN,"weather","windmill","sprout"],
		"garden":["pine",LEMON,PINK,"snail","bee","bloom"],
		"beach":["sand",ROSE,SKY,"shell","sandcastle","palm"],
		"travel":["sky",GOLD,ROSE,"plane","airport","sprout"],
		"home":["meadow",ROSE,SKY,"home","mailbox","fruit"],
		"feelings":["candy",ROSE,SKY,"theater","bell","buttons"],
		"move":["spring",OCEAN,CORAL,"trophy","ball","sprout"],
		"abc":["meadow",CORAL,LEMON,"A","tree","fruit"],
		"jkl":["sand",OCEAN,ROSE,"J","ring","palm"],
		"stu":["dusk",LEMON,MINT,"S","planet","stars"]
	}
}
var scene_key := ""

func build(subject:String,world_id:String,index:int,mask:int,gained:=0) -> void:
	reset()
	sprouting = gained
	var pages:Dictionary = ATLAS.get(subject,ATLAS.paint)
	var theme:Array = pages.get(world_id,pages.values()[posmod(index,pages.size())])
	scene_key = str(theme[3]) + "." + str(theme[4])
	deck(theme[0],theme[1],theme[2],mask)
	_rim(theme[5],index)
	var main_pos := Vector2(557.0+4.0*sin(index*1.7),267)
	var small_pos := Vector2(835.0+6.0*cos(index*1.3),252)
	_dais(main_pos,theme[3],1.0,true)
	_dais(small_pos,theme[4],0.72,false)
	_visitors(theme[5],index)
	_garden_lights(mask,index)

func _action(item:String) -> Gesture:
	match item:
		"train","car","boat","whale","fish","snail","bee","plane":
			return Gesture.CRUISE
		"bell","home","castle","sandcastle","mushroom","barn","clock","lighthouse","airport","mailbox","closet","puppet","theater","treehouse","tape","dome","tent":
			return Gesture.CHIME
		"gem","windmill","wand","invention","sun_clock","sorter","thread","balance","flake","trophy","ring","blocks":
			return Gesture.TURN
		"book","gown","bow","easel","brushes","palette","rainbow","shell","gift","cupcake","basket","keyboard","broadcast","cup","capacity","mirror":
			return Gesture.UNFOLD
		"rocket","moon","kite","wand_bubbles","butterfly","planet":
			return Gesture.TAKEOFF
	return Gesture.HOP

func _dais(point:Vector2, display:String, k:float, main:bool) -> void:
	var p := at(point.x,point.y,7.0*k)
	var foot := Vector3(p.x,0,p.z)
	shade(foot+v(9,0.43,-2),104*k,54*k,0.4)
	disk(foot+Vector3.UP*2.8*k,87*k,3.9*k,43*k,binding)
	disk(foot+Vector3.UP*7.3*k,86*k,4.1*k,41*k,(GOLD if done==63 else CREAM))
	shade(foot+v(2,11.82,3)*k,71*k,35*k,0.31)
	begin(p,FACE*tilt(0.113)*yaw(0.085 if main else -0.122),k)
	moving(Motion.TOY,Vector3.ZERO,0.0 if main else 1.0,float(_action(display)))
	match display:
		"palette":palette()
		"sunflower":sunflower()
		"tall":sunflower(true)
		"flowerpot":houseplant()
		"windmill":windmill()
		"kite":kite()
		"blocks":blocks()
		"basket":fruit_basket()
		"apple":apple(v(0,50),49,ROSE)
		"whale":whale()
		"fish":
			fish(v(0,60),1.37)
			float_bubbles(v(42,79,3))
		"mushroom":mushroom()
		"acorn":acorn()
		"thread":spool()
		"bow":bow()
		"butterfly":butterfly()
		"wand":wand()
		"rocket":rocket()
		"planet":planet()
		"easel":easel()
		"brushes":brush_pot()
		"tree":
			begin(Vector3.ZERO,tilt(0.28),1.24)
			tree(Vector3.ZERO,1.0,"fruit",LEAF)
			end()
		"rabbit":rabbit()
		"carrots":
			for i in 3:
				carrot(v((i-1)*25,53),1.45,0.45-i*0.52)
		"sorter":sorter()
		"frog":frog()
		"firefly":firefly()
		"castle","sandcastle":castle(display=="sandcastle")
		"train":train()
		"gem":gem()
		"hippo":hippo()
		"boat":boat()
		"treehouse":treehouse()
		"snowman":snowman()
		"flake":snowflake()
		"cupcake":cupcake()
		"wand_bubbles":bubble_wand()
		"bakery","fruit":market(display=="bakery")
		"lighthouse","clock","airport":tower(display)
		"mailbox":mailbox()
		"gift":gift()
		"sun":trophy_sun()
		"barn","home":cottage(display=="barn")
		"puppy","bear":bear(display=="puppy")
		"rainbow":rainbow()
		"ball":ball()
		"cup":teacup()
		"tooth":tooth()
		"closet":closet()
		"weather":weather()
		"snail":snail()
		"bee":bee()
		"shell":fan_shell()
		"plane":plane()
		"theater":stage_masks()
		"bell":bell()
		"trophy":sports()
		"ring":buoy_ring()
		"tape":tape_measure()
		"crane":crane()
		"capacity":capacity()
		"raindrop":rain_drop()
		"balance":balance()
		"sun_clock":sunshine_clock()
		"portions":portions()
		"broadcast":broadcast()
		"tent":tent()
		"lantern":lantern()
		"car":toy_car()
		"keyboard":keyboard()
		"drum":drum()
		"gown":gown()
		"dome":dome()
		"puppet":shadow_puppet()
		"spotlight":spotlight()
		"mirror":mirror()
		"robot":automaton()
		"moon":moon()
		"book":book()
		"chatter":chatter()
		"invention":invention()
		"A","J","S":letter_toy(display)
		_:push_error("未知小岛展品 "+display)
	fixed()
	end()

func _rim(style:String,index:int) -> void:
	var left := at(230,360)
	var right := at(1093,435)
	var tall := at(307,269)
	var buddy := at(927,243)
	var leaf_color := mix_color(LEAF,MINT,0.35) if index%2==0 else 0x5ac184
	match style:
		"coral","palm","reeds":
			for i in 4:
				var spot:Vector3 = [left,right,tall,buddy][i]
				if style=="palm" and i<3:
					tree(spot,1.2-i*0.14,"palm",leaf_color)
				else:
					for j in 3:
						var stem := spot + v(14*(j-1),0.0,0)
						var color := LEAF if style=="reeds" else [PINK,APRICOT,LILAC][j] as int
						var b := roll((1-j)*0.42)
						egg(stem+b.y*(27-4*j),7.3,29-4*j,6,color,b)
						if style=="reeds":
							egg(stem+b.y*(52-8*j),4,10,4,TOAST,b)
			if style=="coral":
				float_bubbles(left+v(24,50,11))
				float_bubbles(right+v(-12,34,2))
			for i in 7:
				var q := at([282,850,767,522,427,1033,213][i],[406,422,480,455,239,416,387][i])
				egg(q,28+i*0.8,3.8,6,MILK)
				egg(q+v(8,0,9),14.6,2.3,4,SKY)
		"stars":
			for i in 4:
				var spot:Vector3 = [left,right,tall,buddy][i]
				egg(spot,37.0-i*4,15+i*3,30,binding)
				for j in 3:
					var p := spot + v(16*(j-1),15+i*3,7)
					bead(p,14-j,peel if j%2==0 else LILAC)
				star(spot + v(0,38+i,0),18.0-i*1.4,LEMON,FACE,1.0)
				shade(spot+v(5,0.44,2),45,33)
		"buttons":
			for i in 4:
				var spot:Vector3 = [left,right,tall,buddy][i]
				shade(spot+v(4,0.43,1),36,23)
				rod(spot,spot+v(0,61),3.5,CREAM)
				var center := spot + v(0,56,4)
				coin(center,24,7,MILK,FACE)
				hoop(center + VIEW*6.3,22,22,accent)
				bead(center+VIEW*8,10.3,second)
				tuft(spot,1.3,MINT)
		_:
			var kinds := style if style not in ["picnic","snow"] else ("fruit" if style=="picnic" else "fir")
			var leaves := 0xf793ae if style=="bloom" else leaf_color
			tree(left,1.0,kinds,leaves)
			tree(right,1.16,kinds,leaf_color)
			tree(tall,0.83,kinds,leaf_color)
			tree(buddy,0.64,kinds,leaves)
			if style=="picnic":
				picnic_blanket(at(526,418))
			elif style=="snow":
				for q in [at(228,385),at(445,422),at(870,429),at(1031,452)]:
					egg(q,30,17,22,MILK)
					bead(q+v(24,5.5,5),11,MILK)
			elif index%2==0:
				flag_pick(at(301,405),0.75,1)
			else:
				flag_pick(at(913,431),0.75,-1)
	if not shore and not night:
		for i in 4:
			var q:Vector3 = [at(276,362),at(860,238),at(1011,462),at(328,425)][i]
			tuft(q,1.0+i*0.14,leaf_color,index+i)
			flower(q+v(6,20+i*1.2,5),9.3,LEMON if i%2==0 else MILK)

func _visitors(style:String,index:int) -> void:
	# 远景只留一个缓慢移动的物体，避免背景和按钮一起抢注意力。
	var odd := index%2==1
	var p := at(208 if odd else 1089,186,80)
	if night:
		for j in 4:
			var pin := at([191,285,963,1106][j],[226,165,151,248][j],94)
			moving(Motion.FIREFLY,pin,j*1.33,0.84)
			star(pin,16+j*1.4,LEMON if j%2==0 else MILK,FACE*roll(0.16*j),1.0)
			fixed()
	elif style=="coral":
		fish(p,0.81)
	elif snow:
		begin(p,FACE,0.56)
		snowflake()
		end()
	else:
		buoy(p,1.04,accent,0.4+index*0.2)
	var q := at(1085 if odd else 189,216,80)
	moving(Motion.FLOAT,q,1.45,0.76)
	cloud(q,0.82,0xe3ddff if night else MILK)
	fixed()

func _garden_lights(mask:int,index:int) -> void:
	# 一盏灯对应一关。岛中央的芽跟着完成状态开花，集齐六盏后会浮出金色花冠。
	const SPOTS := [
		Vector2(244,425),Vector2(450,415),Vector2(788,460),
		Vector2(896,428),Vector2(659,443),Vector2(500,296)
	]
	for i in 6:
		var pos:Vector2 = SPOTS[i]
		var pt := at(pos.x,pos.y)
		if (mask&(1<<i))!=0:
			shade(pt+v(2,0.5,2),22,18)
			disk(pt+v(0,5),16.5,5,16.5,binding)
			var top := pt+v(0,22,4)
			if (sprouting&(1<<i))!=0:
				moving(Motion.SPROUT,pt+v(0,8),0.052*i)
			if night or snow:
				star(top,15.4,LEMON,FACE,1.0)
			elif shore:
				bead(top,14,MILK,0.92)
				bead(top+v(-4,9,9),3.9,SKY)
			else:
				flower(top,14,MILK if i%2==1 else LEMON,FACE,accent)
			fixed()
		else:
			egg(pt,12.4,6.8,10,mix_color(soil,binding,0.32))
			bead(pt+v(0,6,1),4.8,CREAM if not night else LILAC)
	if done==63:
		var anchor := at(649,208,74)
		if sprouting!=0:
			moving(Motion.SPROUT,anchor,0.42)
		moving(Motion.FLOAT,anchor,0.38*index,1.1)
		begin(anchor,FACE*roll(-0.23),0.69)
		box(v(0,-7),25,8,10,GOLD)
		for j in 3:
			var rot := roll((1-j)*0.21)
			cone(v(19*(j-1),7),10.8,17.0,8.0,GOLD,rot)
			bead(v(23*(j-1),22),5.4,LEMON)
		heart(v(0,-4,11),7.8,ROSE)
		end()
		fixed()
		fixed()
