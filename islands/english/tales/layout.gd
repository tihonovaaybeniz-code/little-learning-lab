extends RefCounted
## 分镜只描述纸偶、折页机关的几何位置与受力状态，不依赖渲染器。
## 点听、动手和演出共用这份排布；物件被挪走后，读音热区随物件走。
var s
var pieces := []
var words := {}
var u := 0.0
var v := 0.0
var w := 0.0
var breeze := 0.0
var hop := 0.0

func setup(spread) -> void:
	s = spread
	words.clear()
	for key in s.script_data.words:
		words[key] = key
	# 帆上的旧布片会保留到下一页，仍能点听本册前面出现过的字母原声。
	if s.island == 16:
		for letter in ["J","K","L"]:
			words[letter] = letter
	words[s.script_data.actor] = s.script_data.tell[-2]
	words[s.script_data.reply] = s.script_data.done[0]

func frame() -> Array:
	pieces.clear()
	u = s.value(0)
	v = s.value(1) if s.actions.size() > 1 else 0.0
	w = s.value(2) if s.actions.size() > 2 else 0.0
	breeze = sin(s.clock*2.7)
	hop = sin(u*PI)
	match s.island:
		0: _invitation()
		1: _meadow()
		2: _grocer()
		3: _paints()
		4: _parade()
		5: _picnic()
		6: _workshop()
		7: _hillside()
		8: _weather()
		9: _dewdrop()
		10: _cove()
		11: _post()
		12: _box()
		13: _friends()
		14: _relay()
		15: _oak()
		16: _sail()
		17: _goodnight()
	return pieces

func listen(p:Vector2) -> String:
	var result := ""
	var best := INF
	frame()
	# 同一点有机关和人物时，小物件优先。衣物、眼睛、贴纸都有自己的发音。
	for i in range(pieces.size()-1,-1,-1):
		var item:Dictionary = pieces[i]
		if item.word.is_empty() or item.size < 19:
			continue
		var r := clampf(item.size * .46,35,102)
		var d := p.distance_to(item.p)
		if d < r and d + r * .3 < best:
			best = d + r * .3
			result = item.word
	return result

func _part(id:String, p:Vector2, size:float, cue:String="", turn:float=0.0,
		a:float=0.0, b:float=0.0, detail:String="") -> void:
	if size < 2:
		return
	var word:String = words.get(cue if not cue.is_empty() else id,"")
	if id in ["bunny","bear"]:
		turn += breeze * .015
		p.y += breeze*1.6
	pieces.append({"id":id, "p":p, "size":size, "word":word, "turn":turn, "a":a, "b":b, "detail":detail})

func _at(id:String, x:float, y:float, size:float, cue:String="", turn:float=0.0,
		a:float=0.0, b:float=0.0, detail:String="") -> void:
	_part(id,Vector2(x,y),size,cue,turn,a,b,detail)

func _pair(left:float=257, right:float=1022, size:float=166) -> void:
	_at("bunny",left,445-size*.46,size,"",.055)
	_at("bear",right,445-size*.46,size,"",-.055)

func _letter(p:Vector2, size:float, seal:float=1.0, turn:float=0.0) -> void:
	_part("envelope",p,size,"star sticker",turn,seal)

func _letter_pin(p:Vector2, text:String, size:float=48.0) -> void:
	_part("pin",p,size,text,0,0,0,text)

func _invitation() -> void:
	match s.scene:
		"invite":
			_at("bunny",267,350,205,"",.10)
			_at("floor_mat",867,427,312)
			_at("house",866,317,264,"door")
			_at("path_dots",694,411,194)
			# 信纸翻出来，头像和红门图案说明是谁来信，不需要读文字。
			_at("note",493,355-u*65,293,"",0,u)
			if u > .38:
				_at("bear",458,325-60*u,112*smoothstep(.38,.83,u),"",-.10)
				_at("door",550,334-59*u,83*smoothstep(.38,.83,u))
			_letter(Vector2(493,359),309,0)
			_part("seal",s.point()+Vector2(94*u,0),96-44*u,"star sticker",-.32*u)
		"visit":
			_at("gift_wrap",288,356,112,"gift",-.26)
			_at("bunny",391+92*v,347-16*sin(v*PI),218,"",.075)
			_door(false)
		"present":
			_at("window",705,262,224,"window")
			_at("cow",703,306-41*u,135*smoothstep(.40,.84,u),"",-.09)
			_at("sill",705,322,230)
			_at("bunny",328,343,227,"",.04)
			_at("bear",932,342,226,"",-.04)
			_at("gift_wrap",526,426,95,"",.10)
			_part("bell",s.point(),139-32*u,"",-.12+.44*hop+.13*breeze*u)

func _door(mail:bool) -> void:
	var wobble := .029 * (sin(u*TAU) + sin(v*TAU))
	_at("floor_mat",829,448,327)
	_at("archway",829,321,290,"door")
	if v > .12:
		_at("bear",829+26*(1-v),337,192*smoothstep(.12,.65,v),"",-.05)
	_at("door",829+142*v,322+6*v,268-116*v,"",wobble+.16*v)
	_at("knock",715-35*v,244,76,"",0,u,v)
	if mail:
		_letter(Vector2(535+247*v,362-54*sin(v*PI)),153-34*v,1.0,.14-.25*v)
		_at("crab",551+180*v,370-54*sin(v*PI),45,"",.08)
	else:
		_at("sun",527,227,92)

func _meadow() -> void:
	match s.scene:
		"wag":
			_pair(249,1032,139)
			_at("cat",433,365,146,"",-.09)
			_at("bird",883,254+5*breeze,111,"",.08)
			_at("tail",806,341,151,"dog",.28*breeze+.63*hop)
			_at("dog",727,366-hop*23,175,"",hop*-.12)
			_at("bell",807+86*u,323+104*u-hop*73,68+24*u,"bell",.2*breeze+u*TAU)
		"lily":
			_pair()
			_at("fish",429,379,114,"",.12)
			_at("pad",532,361,149,"leaf",.13)
			_at("pad",758,426,193,"leaf")
			_at("frog",753,357,130)
			_at("bell",751,293,80,"",.18)
			_part("lotus",s.point()+Vector2(111*u,0),220-69*u,"leaf",.065*breeze-.68*u)
		"return_bell":
			_at("bunny",248,371,154)
			_at("tree",983,277,213)
			_at("bear",1012,373,146)
			for i in 3:
				_part("pad",s.actions[i].a+Vector2(0,55),145,"leaf",.06*breeze)
			var pos:Vector2 = s.traveler()
			_part("frog",pos,117,"",.055*breeze)
			_part("bell",pos+Vector2(57*w,-59+80*w),68,"",.14)
			_at("apple",925-90*w,269+145*w,84,"",w*3.8)

func _grocer() -> void:
	_at("bear",1015,354,189,"",-.052)
	_at("bunny",249,324,145,"",.05)
	var angle := u if s.scene == "weigh_apple" else (1.0-u if s.scene == "weigh_pear" else 0.0)
	var grin := u if s.scene == "banana_grin" else 0.0
	var tilt := .029*sin(3.0*PI*grin)
	_at("scale",685,353,410,"",tilt,angle,grin)
	_at("tray",542,362+32*angle,165)
	_at("tray",826,362-32*angle,165)
	if s.scene == "weigh_apple":
		_at("orange",282,421,94)
		_at("grapes",409,407,112,"",.13)
		_part("apple",s.point()+Vector2(0,32*angle),116-14*u,"",-.11*hop)
	else:
		_at("apple",542,327+32*angle,103)
	if s.scene == "weigh_pear":
		_at("strawberry",369,411,111,"",.17)
		_part("pear",s.point(),118-17*u,"",-.12*hop)
	elif s.scene == "banana_grin":
		_at("pear",826,329,101)
		_part("banana",s.point(),149-39*u,"",.13*u)
		_at("spot",668,382,62,"mouth")

func _paints() -> void:
	match s.scene:
		"find_blue":
			_pair(248,1027,157)
			_at("dish",778,356,277)
			_at("paint_drop",484,408,102,"red",.09,0,0,"red")
			_at("paint_drop",835,323,117,"yellow",-.11,0,0,"yellow")
			_at("shape_mark",843,227,75,"blue",0,0,0,"blue")
			_part("paint_drop",s.point(),133-20*u,"blue",-.08,0,0,"blue")
		"swirl":
			_pair()
			var mix := (u+v)*.5
			_at("paint_pot",416,397,113,"blue",-.09,0,0,"blue")
			_at("paint_pot",509,320,116,"yellow",.09,0,0,"yellow")
			_at("dish",735,349,335,"green",0,mix)
			if mix < .98:
				for side in [-1.0,1.0]:
					var tint := "blue" if side < 0 else "yellow"
					var p := Vector2(735,332) + Vector2(55*side,0).rotated(mix*TAU*1.4)*(1.0-mix)
					_part("paint_drop",p,106*(1.0-mix),tint,0,0,0,tint)
			_at("leaf_star",735,315-30*v,127*v,"star",.28*sin(v*PI),0,0,"green")
		"match_bloom":
			_at("bunny",307,345,202,"",.07)
			_at("bear",1036,372,145)
			_at("leaf_star",392,302,79,"green",-.19,0,0,"green")
			_at("bloomer",545,366,148,"pink",-.12,0,0,"pink")
			_at("bloomer",893,374,149,"purple",.09,0,0,"purple")
			_part("bloomer",s.point(),163-35*u,"green",.08-.19*u,0,0,"green")
			_at("spot",s.point().x,s.point().y+42,51,"flower")
			_at("pennant",738,342,169*u,"",-.23,.9)

func _parade() -> void:
	match s.scene:
		"drum":
			_pair()
			_at("pennant",810,314,232,"",0,(u+v)*.5)
			_at("car",776,414,133,"",-.03)
			var beat := sin(PI*u)+sin(PI*v)
			_at("drum",495,373+10*beat,185-12*beat)
			_at("drumsticks",495,293+30*beat,164,"drum",.08*breeze)
			_at("tire",841+46*v,418-62*sin(v*PI),49*v,"wheels",v*PI)
		"wheel":
			_pair()
			_at("roadster",756,367,306,"car",.08*(1.0-u),0.0)
			_at("ball",506,286,96)
			_part("tire",s.point(),114-24*u,"wheels",u*TAU)
		"teddy":
			_pair(249,1030,145)
			_at("doll",531,399,116,"",-.1)
			_part("teddy",s.point()+Vector2(34*u,-8*u),164-24*u,"teddy bear",-.05+.17*hop)
			_at("roadster",756+34*u,367,306,"car",-.021*u,1.0)

func _picnic() -> void:
	_pair(249,1031,151)
	_at("checkered",650,422,636)
	match s.scene:
		"pour":
			_at("basket",838,361,167)
			_at("milk",871,338,130)
			_at("ant",783,311-31*u,50*u,"",-.46)
			# 先把纸盒移到杯口，再倾斜、注满、扶正。细流的起点跟随纸盒吸管。
			var flow := smoothstep(.51,.86,u)
			var close := smoothstep(.84,1,u)
			var pour := smoothstep(.21,.52,u)*(1-close)
			var pack:Vector2 = s.point().lerp(Vector2(518,299),smoothstep(.18,.5,u))
			pack += Vector2(89,47)*close
			var angle := -1.88*pour
			var size := 154-29*u
			_at("tumbler",457,376,146,"cup",0,flow)
			_part("juice",pack,size,"",angle)
			if u > .49 and u < .86:
				var spout := pack+Vector2(30,-44).rotated(angle)*size*.01
				_part("pour_stream",spout,100,"juice",0,457-spout.x,345-spout.y)
		"cake_box":
			_at("basket",718,353,223)
			_at("bread",438,414,135)
			_at("ant",725-168*u,377+42*u,81)
			_at("cake",724-168*u,337+36*u,140,"",.055*breeze*u)
			_part("cover_cloth",s.point()+Vector2(91*u,26*u),247-88*u,"basket",-.12*u)
		"crumb":
			_at("tray",477,402,210,"plate")
			_at("ant",747,402,155,"ant",-.08)
			_part("cake",s.point()+Vector2(-224*u,25*u),182-19*u,"",-.10*u)
			_at("crumb",711,315+38*u,55*u)

func _workshop() -> void:
	_pair(263,1024,161)
	_at("gear",457,293,136,"robot",.18*s.clock)
	_at("gear",398,391,91,"robot",-.21*s.clock)
	var happy := u if s.scene == "nose" else (1.0 if s.scene == "hands" else 0.0)
	var meet := u if s.scene == "hands" else 0.0
	_at("tin",726,336,293,"robot",0,happy,meet)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var awake:float = s.value(i) if s.scene == "eyes" else 1.0
		_at("robot_eye",726+side*54,279,79,"eyes",0,awake)
		_at("spot",726+side*111,291,55,"ears")
		_at("spot",726+side*53,449,67,"feet")
	var nose_push := hop if s.scene == "nose" else 0.0
	_at("robot_nose",726,324,68-15*nose_push,"nose")
	_at("spot",726,365,68,"mouth")
	for side in [-1.0,1.0]:
		var x:float = 726+side*(139-112*meet)
		_at("mitten",x,361+30*meet-24*sin(meet*PI),111,"hands",side*(.28-.44*meet),side,0,"robot")
	if s.scene == "hands":
		_at("mitten",491,367-141*u,95*u,"hands",-1.1*u,1,0,"warm")

func _hillside() -> void:
	if s.scene == "sled":
		_at("bunny",253,371,142)
		_at("bear",1010,323,142)
		var handle:Vector2 = s.point()
		var rider := handle-Vector2(162,39)+Vector2(0,15*u)
		_part("snowman",rider,172,"",.11*(1-u))
		_part("hat",rider+Vector2(0,-65),104,"hat",.13)
		_part("scarf",rider+Vector2(0,3),95,"scarf",.06)
		_part("runner",handle+Vector2(-103,39),259,"",.08-.10*u)
		_part("pull_loop",handle,75,"windy",.19*u)
		_at("fog_puff",929,399,218*u,"snowy",0,.5)
		return
	_pair(252,1026,157)
	_at("snowman",761,331,258)
	if s.scene == "wrap":
		_at("socks",512,415,103,"",.19)
		_at("hat",770+111*u,235-13*hop,126,"",.44*u)
		_part("scarf",s.point()+Vector2(0,31*u),151-10*u,"",-.14+.15*u)
	else:
		_at("tree",421,338,240)
		_at("scarf",761,340,144)
		_part("hat",s.point(),126,"",-.16+.22*u)

func _weather() -> void:
	_pair(248,1034,149)
	match s.scene:
		"mist":
			_at("window",684,325,517,"window")
			_at("cloud",723,380,172)
			_at("dozing_sun",726,309,169,"sun",.09*breeze)
			_at("sill",684,450,544)
			for i in 3:
				var t:float = s.value(i)
				_part("fog_puff",s.actions[i].a+Vector2(0,-42*t),263*(1.0-t),"window",0,.08)
		"shower":
			_at("dozing_sun",548,391,161,"sun",.10*hop,u)
			_at("cloud",540,267+23*hop,201-35*hop,"cloud",-.06*hop)
			_at("drizzle",561,343,174*u,"rain")
			_at("rain_boot",838,378,139,"rain",.16)
			_at("puddle",789,435,264*u,"rain")
		"arc":
			_at("rain_band",691,305,501*u,"rainbow")
			_at("drizzle",474,367,151,"rain")
			_part("dozing_sun",s.point(),150,"sun",0,1)
			_at("cloud",461,319,206)
			_at("flower",813,400,129*u,"flower",.09)
			_at("water",814,259+77*u,57*u,"rain")

func _dewdrop() -> void:
	_pair(246,1030,142)
	match s.scene:
		"dew":
			_at("flower",425,351,196,"",-.12)
			_at("bee",490,256+6*breeze,103,"",.08*breeze)
			_at("leaf",738,369,234,"",.15)
			_at("water",705,327,100,"",.05*breeze)
			_part("bloomer",s.point()+Vector2(137*u,0),225-82*u,"flower",.07*breeze+.28*u,0,0,"pink")
		"slide":
			_at("snail",425,417,109)
			_at("scoop",458,319+33*u,274,"leaf",-.08+.47*u)
			var travel := smoothstep(.15,.92,u)
			var close := smoothstep(.71,1,u)
			_at("clam",801,387,186,"shell",0,close)
			_at("water",452+349*travel,285+98*travel-20*hop,88*(1-close),"water",-.35*u)
			_at("bubble",778,367-111*close,95*close,"",.1)
		"dream":
			_at("flower",438,371,154,"",-.08)
			_at("clam",735,399,175,"shell",0,1-u)
			_at("water",735,399-17*u,75*u)
			_at("bubble",705,349,27)
			_at("bubble",724,314,45)
			_at("bubble",768,263,183-26*u,"bubble",0,u)
			_at("pearl",768,263+3*breeze,104*u,"bubble")

func _cove() -> void:
	match s.scene:
		"castle":
			_pair(246,1034,148)
			_at("gate",653,386,222,"door",0,0)
			for i in 2:
				var t:float = s.value(i)
				var x:float = s.actions[i].a.x
				_at("sand_tower",x,368,183)
				_part("bucket",s.point(i)+Vector2((-1 if i == 0 else 1)*50*t,10*t),208-79*t,
					"one" if i == 0 else "two",(-.26 if i == 0 else .26)*t)
		"shells":
			_at("bunny",259,379,151)
			_at("bear",1034,375,137,"",-.08)
			_at("gate",576,300,211,"",0,1)
			for i in 3:
				_part("shell_mark",s.actions[i].b,99)
			for i in 3:
				var q:Vector2 = s.point(i)
				_part("shell",q,126-28*s.value(i),"shell",.14*(i-1))
				if i in s.taken:
					var key:String = ["one","two","three"][s.taken.find(i)]
					_part("spot",q+Vector2(0,-26),43,key)
		"crab":
			_at("bunny",245,367,160)
			_at("bear",1026,378,143)
			_at("gate",891,332,245,"door",0,1)
			_at("spot",891,292,85,"house")
			for i in 3:
				_part("shell",s.actions[i].b+Vector2(0,29),83,"shell",.16*(i-1))
			_part("crab",s.traveler(),142,"",.10*sin((u+v+w)*PI*4))
			_letter(Vector2(896-180*w,362-106*w),113*w,1.0,-.17)

func _post() -> void:
	match s.scene:
		"rail":
			_at("bunny",252,369,155)
			_at("bear",590,356,158,"",-.07)
			_at("bus",468,422,154)
			_at("tunnel",954,323,276)
			_at("rails",713,438,578)
			var go := smoothstep(.72,1.0,u)
			_at("train",816+104*go,354,244,"",.025*sin(PI*u))
			_letter(s.point()+Vector2(104*go,0),161-76*u,1.0,-.1+u*.1)
		"ferry":
			_at("bunny",237,354,136)
			_at("house",925,291,209)
			_at("bear",1045,307,118,"",-.09)
			_at("fish",558,395+8*breeze-52*hop,106,"",.21*breeze)
			var boat:Vector2 = s.point()
			_part("boat",boat,205,"",.04*breeze-.11*hop)
			_at("postbox",993,385,122)
			var arrive := smoothstep(.70,.99,u)
			_letter(boat+Vector2(28+114*arrive,-17-35*sin(PI*arrive)),94-26*arrive,1,.13)
		"mail":
			_at("bunny",375,350,198,"",.09)
			_at("postbox",238,367,138)
			_door(true)
			_at("crate",548,269,121*v,"box",-.1)

func _box() -> void:
	match s.scene:
		"spring":
			_pair()
			_at("note",458,336,171,"",-.16,1)
			_at("crate",458,338,108,"box",-.16)
			_at("crate",746,389,222,"box")
			_at("piston",746,399,86-18*hop,"box",0,u)
			_at("spring",746,332,96*u,"up",0,u)
			_at("ball",746,343-89*u-25*hop,149*u,"ball",u*.63)
		"under":
			_pair()
			_at("crate",524,328,168,"box")
			_at("chair",781,351,226,"chair")
			_at("spot",781,418,123,"under")
			_part("ball",s.point(),119,"ball",-TAU*u)
		"seat":
			_at("bunny",285,353,186)
			_at("chair",757,350,220,"chair")
			_at("chair",957,350,220,"chair")
			_at("bear",958,313,163,"",-.06)
			_part("ball",s.point(),140,"ball",1.77*u)
			_at("spot",757,379,68,"on")
			_at("spot",862,335,110,"next to")
			_at("heart",854,263,71*u,"next to",-.06)

func _friends() -> void:
	match s.scene:
		"listen":
			_at("seat_pad",828,442,356)
			_at("bear",917,342,214,"",-.09,0,0,"sad")
			_at("spot",951,335,76,"sad")
			_part("bunny",s.point(),205,"",.07+.04*u)
			_at("bubble",870-28*u,252,35*u,"heart")
			_at("bubble",759-150*u,273,183*u,"crab")
			_at("crab",759-150*u,273,124*u)
			_at("heart",490,380-42*u,99*u,"heart",-.09)
		"hug":
			_at("seat_pad",517,444,389)
			_at("bunny",433,352,218,"",.04+.19*u)
			_part("bear",s.point(),213,"",-.05-.12*u,0,0,"happy" if u>.48 else "sad")
			_at("arms",499,387,200*u,"hands",.06)
			_at("heart",499,288-49*u,94*u,"heart",.07*breeze)
			_at("spot",577,332,72,"happy")
			_at("shell",950,388,111,"",.12)
		"call":
			_at("bunny",318,346,197,"",.08)
			_at("bear",983,352,195,"",-.07)
			_at("phone",722,329,283,"shell",0,u)
			_at("crab",722,307,140*u,"crab",.08*breeze,1.0)
			_at("pennant",803,285,106*u,"wave",.18*breeze,1.0)
			_at("shell",722,407,77-12*hop,"shell")
			_at("heart",487,352-98*u,103*u,"wave",.12)

func _relay() -> void:
	match s.scene:
		"wave":
			_at("pennant",259,319,211,"",.04,1)
			_at("crab",286,397,128,"crab",.05,1)
			_at("bunny",432,342,207,"",.09)
			var run := smoothstep(.38,1,u)
			var y := 344-26*absf(sin(run*PI*2))
			_at("bear",789-218*run,y,205,"",-.09*hop)
			_at("arm",830-218*run,y+33,100,"",0,10,305+61*run-y-33,"bear")
			_at("paw",840-218*run,305+61*run,103,"wave",sin(u*PI*3)*.68,1)
			_at("baton",739-252*run,367-18*hop,104,"run",.21+.77*run)
		"leap":
			_at("bear",239,370,148,"",-.05)
			_at("puddle",473,425,189,"puddle")
			_at("puddle",725,425,196,"puddle")
			_at("finish",992,338,200,"run")
			var pos:Vector2 = s.traveler()
			_part("bunny",pos,179,"",sin((u+v)*TAU)*.13)
			_part("baton",pos+Vector2(49,29),83,"jump",-.28)
		"high_five":
			_at("tree",273,305,214,"tree",.05*hop)
			_at("bunny",432+122*u,343,210,"",.12)
			_at("bear",919-112*u,343,210,"",-.12)
			for side in [-1.0,1.0]:
				var wrist:float = 680+side*(155-132*u)
				var shoulder:float = 473+122*u if side < 0 else 877-112*u
				_at("arm",shoulder,380,100,"",0,wrist-shoulder,-80-42*hop,"bunny" if side<0 else "bear")
				_at("paw",wrist,300-42*hop,111,"hands",side*(.18-.5*u),side)
			_at("cheer",680,286,167*u,"clap",.13)
			_at("locks",274,361,131*u,"tree")

func _oak() -> void:
	var page:int = s.page_number
	_at("bunny",245,368,143)
	_at("bear",1029,378,139)
	var shake := sin(PI*4*u)*.065 if page == 0 else 0.0
	_at("tree",759,317,314,"tree",shake)
	_at("archway",759,380,161,"door")
	var open := smoothstep(.63,1,u) if page == 2 else 0.0
	if open > 0:
		_at("boat",754,366,143*open)
	_at("door",759+104*open,378,146-44*open,"door",-.12*open)
	if open < .94:
		_at("locks",759+84*open,397,183-55*open,"key",-.09*open,page+u)
	match s.scene:
		"apple_key":
			_at("apple",436,303,137,"",-.19)
			_letter_pin(Vector2(473,374),"A",67)
			_at("key",724-108*hop,236+159*u,104,"key",-.07+1.51*hop,0,0,"A")
			_at("ball",754-235*u,391+43*u-58*hop,93*u)
		"ball_key":
			var target:Vector2 = s.point()
			var catch := smoothstep(.58,.88,u)
			_at("ball",787,264+108*catch+11*breeze*(1.0-catch),108-58*catch,"ball",1.16*u)
			_part("basket",target,164,"basket",-.08*hop)
			_part("pin",target+Vector2(0,16),57,"B",0,0,0,"B")
			_at("key",787-26*catch,348-74*catch,106*catch,"key",.31,0,0,"B")
		"cat_key":
			_at("cat",481,346-9*u,154,"cat",.07*breeze)
			_at("key",522+274*u,395-42*hop,95,"key",.12+hop,0,0,"C")
			_part("lotus",s.point()+Vector2(-99*u,3*u),201-84*u,"",-.09-.48*u)
			_letter_pin(Vector2(435-95*u,397-124*u),"C",54)

func _sail() -> void:
	match s.scene:
		"juice_patch":
			_at("bunny",251,367,155,"",.08)
			_at("milk",497,421,119)
			_at("bear",953,317,155,"",-.05)
			_at("sailboat",796,326,305,"boat",.03*breeze,u,0)
			_part("juice",s.point(),143-34*u,"juice",-.13*u)
			var t := smoothstep(.4,1,u)
			_letter_pin(s.point().lerp(Vector2(732,309),t),"J",57)
		"kite_patch":
			_at("bunny",269,367,164)
			_at("bear",1034,373,143)
			var t := (u+v)*.5
			_at("sailboat",791,327,292,"boat",.025*breeze,1,t)
			_letter_pin(Vector2(733,311),"J",44)
			_at("string",456,375,100,"kite",0,t)
			_at("spool",456,375,151,"kite",t*TAU*1.5)
			_at("kite",433+415*t,246+33*t,151-39*t,"kite",-.14+.13*t)
			_letter_pin(Vector2(443+401*t,234+44*t),"K",53)
		"lion_wind":
			_at("bunny",253,382,131)
			_at("bear",1031,377,135,"",-.06)
			_at("moon",961,249,123*u,"moon")
			_at("sailboat",766+84*u,336-26*u-9*hop,299,"boat",-.09*u,1,1)
			_letter_pin(Vector2(706+76*u,322-26*u),"J",44)
			_letter_pin(Vector2(814+79*u,288-29*u),"K",44)
			_at("lion",412,340,207+24*hop,"lion",.05*hop)
			_letter_pin(Vector2(412+406*u,410-32*u-136*hop),"L",61)
			_at("breath",575,318,171*u,"lion")

func _goodnight() -> void:
	match s.scene:
		"star_seal":
			_pair(244,1037,143)
			_at("moon",866,244,123)
			_letter(Vector2(755,361),295,0)
			_part("leaf_star",s.point(),139-34*u,"star",-.18+.15*u)
			_letter_pin(s.point()+Vector2(33,-28),"S",52)
			_at("spot",687,383,71,"star sticker")
		"yo_mail":
			_at("bunny",263,378,149)
			_at("bear",1036,381,137)
			_at("moon",855,277,184,"moon",.05*breeze)
			_at("moon_palm",761,377,189,"moon",-.12)
			_at("cord",433,208,100,"up",0,u)
			_part("yoyo",s.point(),143,"yo-yo",-u*TAU)
			_letter_pin(s.point()+Vector2(-18,18),"Y",57)
			_letter(Vector2(529+221*u,398-63*u-108*hop),143,1.0,.09+.34*hop)
		"sleep":
			_at("bunny",250,386,133,"",-.10,0,0,"hush")
			_at("bear",1033,382,141,"",.07,0,0,"hush")
			_at("moon",437,294,192,"moon",-.11,u)
			_at("cradle",752,357,363,"blanket")
			_at("zebra",753,301+12*u,177,"zebra",-.13,u)
			_part("quilt",s.point(),275+16*u,"blanket",.03*(1-u))
			_letter_pin(s.point()+Vector2(47,12),"Z",61)
			_letter(Vector2(464+38*u,302+121*u),144*u,1.0,-.13)
