extends RefCounted
## 每个动作都从手指下的焦点道具开始，到下一句所描述的状态结束。
## 手偶、舞台和这些道具共用同一套局部坐标，不从随机题库挑选剧情。
const Tools:=preload("res://english/story_objects.gd")
const M:=Vector2(640,339)
const FLOOR:=Vector2(640,455)

static func scenery(s) -> void:
	var g=s.g
	if s.chapter==1 or (s.chapter==15 and s.page==3):s.item("puddle",FLOOR,420)
	if s.chapter==3:
		if s.page in [0,4,5]:Tools.leaves(s,Vector2(640,302))
		if s.page in [1,2,3]:
			g.plate(Rect2(528,390,224,61),Color("ffc877"),29,6,Color.WHITE,4)
			g.oval(Vector2(640,394),Vector2(109,31),Color("fff8df"))
			if s.page==2:s.item("red",Vector2(609,384),66)
	if s.chapter==4 and s.page in [1,2,3,4]:
		s.item("teddy",Vector2(772,378),148)
	if s.chapter==5 and s.page in [4,5]:s.item("snail",Vector2(763,401),139)
	if s.chapter==8:
		if s.page in [1,2,3]:Tools.rain(s)
		if s.page>=3:s.item("puddle",FLOOR,475)
	if s.chapter==9:
		g.oval(Vector2(646,448),Vector2(230,44),Color("9bcb6c"))
		if s.page!=5:
			Tools.leaves(s,Vector2(716,312))
			if s.page>0:s.item("white_flower",Vector2(716,312),160)
		if s.page>=2:s.item("bee",Vector2(748,252),73)
		if s.page>=3:s.item("butterfly",Vector2(702,317),88)
	if s.chapter==10:
		g.oval(Vector2(640,397),Vector2(253,89),Color("f4ca7e"))
		g.oval(Vector2(640,383),Vector2(253,88),Color("ffe6a9"))
	if s.chapter==11:
		if s.page in [1,2,3,4]:s.item("moon",Vector2(844,186),102)
	if s.chapter==12 and s.page in [2,3,4]:
		g.plate(Rect2(537,372,25,87),Color("b6724b"),9,4)
		g.plate(Rect2(718,372,25,87),Color("b6724b"),9,4)
		g.plate(Rect2(490,365,301,23),Color("f9bd73"),11,4)
		s.item("crate",Vector2(640,310),198)
	if s.chapter==13 and s.page in [0,1,2,3]:
		s.item("water",Vector2(950,389),34)
	if s.chapter==15:
		match s.page:
			0:s.item("apple",Vector2(560,367),100)
			1:s.item("ball",Vector2(788,384),92)
			3:s.item("grapes",Vector2(817,324),98)
	if s.chapter==16:
		match s.page:
			0:s.item("juice",Vector2(799,413),97)
			1:s.item("milk",Vector2(780,417),94)
			3,4:s.item("tree",Vector2(739,333),274)
	if s.chapter==17:
		match s.page:
			0:s.item("sun",Vector2(753,255+s.u*112),116)
			1:Tools.rain(s)
			3:s.item("book",Vector2(642,363),245)
			4:s.item("zebra",Vector2(774,396),119)

static func animate(s) -> void:
	var c:Vector2=s.start
	var a:float=s.k
	var t:float=s.u
	var jump:float=s.jump
	var p:Vector2=c+s.pull
	var g=s.g
	match s.action:
		"rise":
			var landing:=Vector2(640,244)
			p=c.lerp(landing,t)
			s.hero(p,146)
			if s.token in ["sun","moon"] and a>0.35:s.sparkles(p,95,8)
		"knock":
			var shift:=sin(a*TAU*4)*12*jump
			s.hero(c+Vector2(shift-t*75,16),233)
			if a>0.34:s.item("hello",Vector2(736,321-50*jump),104*t)
		"pass_left","pass_right":
			var target:Vector2=s.left+Vector2(78,32) if s.action=="pass_left" else s.right+Vector2(-78,32)
			p=c.lerp(target,t)-Vector2.DOWN*97*jump
			s.hero(p,142-t*27)
			if t>0.72:s.item("heart",target-Vector2(0,118),67)
		"unpack":
			s.item("gift",Vector2(640,395),171)
			s.hero(c+Vector2(-145*t,-109*jump),116)
			if a>0.18:s.item("ball",Vector2(648,374-115*t-67*jump),131*t)
		"play":
			if s.token=="dog":s.hero(Vector2(640,407-37*jump),113)
			var x:=640+sin(a*TAU*1.5)*190
			if s.token=="apple":
				s.hero(Vector2(x,348-29*jump),119)
			else:s.item("ball",Vector2(x,(308 if s.token=="dog" else 348)-absf(sin(a*PI*3))*91)+s.pull,102)
			if a>0.87:s.item("heart",Vector2(640,219),75)
		"bounce":
			p=c-Vector2.DOWN*absf(sin(PI*3*a))*104
			s.paper(Vector2(640,366),171)
			if s.token=="yoyo":g.draw_line(Vector2(640,224),p,g.SNOW,6,true)
			s.hero(p,154)
		"jump","sing","chorus","splash":
			_song(s)
		"uncover":
			s.hero(c+Vector2.DOWN*64,242)
			var examples:=["apple","banana","pear"] if s.chapter==2 else ["bread","juice","cake"]
			for i in 3:
				p=Vector2(640+(i-1)*109*t,376-91*t-49*jump)
				s.item(examples[i],p,t*98)
		"under_leaf","under_hat":
			if s.action=="under_hat":
				s.item("ball" if s.chapter==15 else "apple",c+Vector2(0,23),109*t)
			elif a>0.4:s.sparkles(c+Vector2(0,40),65)
			s.hero(c+Vector2(-139*t,-111*jump),185)
		"bud","drip","swirl","bloom","land":
			_flower(s)
		"doze","slow","tap","cover":
			_sleep(s)
		"crawl":
			p=c+Vector2(121*t,6*sin(a*TAU*3))
			s.hero(p,127)
		"no_thanks":
			s.hero(c+Vector2(72*jump,-44*jump),130)
			if a>0.38:
				p=Vector2(797,280) if s.chapter==5 else Vector2(852,296)
				s.item("wave",p+Vector2(sin(a*TAU*3)*19,0),79)
		"snail_food":
			s.hero(c+Vector2(155*t,-46*jump),115-53*t)
			if a>0.65:s.item("heart",Vector2(757,278),77)
		"hear","stomp","clap","rumble":
			_body(s)
		"wear","wrap","try_left","try_right","try_teddy":
			_outfit(s)
		"float":
			if s.chapter==16:
				s.hero(c+Vector2.UP*jump*46,158)
				s.item("kite",Vector2(457+338*t,248-24*jump),89)
			else:
				s.hero(c+Vector2(-65*t,-75*t),176)
				if a>0.25:s.item("cloud",Vector2(727,302),123*t)
		"rain":
			s.hero(c,242)
			if a>0.47:s.item("umbrella",Vector2(854,363),117*t)
		"shelter":
			if s.chapter==8:
				s.hero(c+Vector2.UP*t*116,198+171*t)
			else:
				s.hero(c+Vector2(-104*t,-61*t),169)
				s.item("violin",Vector2(745,366),163*t)
		"rainbow":
			s.hero(c-Vector2.DOWN*74*t,226)
			if t>0.44:s.item("rainbow",Vector2(645,424),115*t)
		"wait":
			if s.chapter==9:s.hero(c+Vector2(127*t,1),108)
			else:s.hero(c+Vector2(0,95*t),140)
		"snail_home":
			s.item("snail",Vector2(640,434),94)
			s.item("bee",Vector2(760,271),77)
			s.item("butterfly",Vector2(513,308),88)
			s.item("purple_flower",Vector2(641,302)+s.pull,85+108*t)
		"collect","starfish":
			_seashells(s)
		"roll","sail","fly","launch","orbit":
			_travel(s)
		"peek","inside","on_top","below","beside":
			_find(s)
		"tear","share","friends","wave","spin","freeze","tickle":
			_feelings(s)
		"chase","save_egg","tangle","rescue":
			_alphabet(s)

static func _song(s) -> void:
	var c:Vector2=s.start
	var a:float=s.k
	if s.action=="chorus":
		for i in 4:
			var p:=Vector2(446+129*i,284-25*absf(sin(a*TAU*2+i*0.5)))
			s.item(["frog","bird","dog","fish"][i],p,103)
		s.hero(Vector2(640,385),130+15*absf(sin(a*TAU*3)))
	else:
		var hops:=absf(sin(a*PI*2))
		s.hero(c+Vector2(0,25-100*hops),154)
		if s.action=="splash" and a>0.05:Tools.splash(s,Vector2(640,432))
	if s.action in ["sing","chorus"] and a>0.06:Tools.music(s,c)

static func _flower(s) -> void:
	var t:float=s.u
	var spot:=Vector2(640,305)
	var center:Vector2=spot+s.pull
	match s.action:
		"bud":
			if s.chapter==9:center.x+=76
			s.item("white_flower",center,86+104*t)
		"drip":
			var size:float=144-75*t
			s.hero(s.start+Vector2((35 if s.page==2 else -35)*t,108*t),size)
		"swirl":
			for i in 2:
				var p:=center+Vector2.from_angle(i*PI+t*TAU)*116*(1-t)
				s.item(["red","blue"][i],p,109-60*t)
			s.item("purple",center,155*t)
		"bloom":
			s.item("white_flower",center,180)
			s.item("purple_flower",center,191*t)
		"land":
			var flower:=spot if s.chapter==3 else Vector2(718,315)
			if s.chapter==3:s.item("purple_flower",flower,192)
			s.hero(s.start.lerp(flower+Vector2(48,-54),t)+Vector2.UP*s.jump*44,126-34*t)

static func _sleep(s) -> void:
	var c:Vector2=s.start
	var t:float=s.u
	var a:float=s.k
	match s.action:
		"doze":
			s.hero(c+Vector2.DOWN*35*t,200-30*t)
			if a>0.2:
				for i in 3:
					var p:Vector2=c+Vector2(76+i*32,-46-i*32-19*s.jump)
					s.g.bubble("z",p,52,50,s.g.GRAPE,24+i*4)
		"slow":
			s.hero(c+Vector2(-89+162*t,27),109)
		"tap":
			s.hero(c+Vector2(0,12*sin(a*PI*5)),174)
			if a>0.1:Tools.music(s,c)
		"cover":
			s.hero(c+Vector2(128*t,77*t),181)
			if a>0.55:s.item("heart",Vector2(804,264),77)

static func _body(s) -> void:
	var a:float=s.k
	var c:Vector2=s.start
	var peak:=absf(sin(a*PI*3))
	s.hero(c,130+22*peak)
	match s.action:
		"hear":
			for i in 3:
				var r:=85.0+i*18+peak*10
				s.g.draw_arc(c,r,-0.55,0.55,20,Color.WHITE,8,true)
		"stomp":
			s.item("feet",s.right+Vector2(2,80),87)
		"clap":
			for side in [-1,1]:
				s.item("hands",c+Vector2(side*(151-81*peak),0),85)
		"rumble":
			s.item("drum",s.right+Vector2(0,54),44+60*peak)
			if a>0.1:Tools.music(s,c)

static func _outfit(s) -> void:
	var c:Vector2=s.start
	var t:float=s.u
	var target:Vector2
	match s.action:
		"wear":target=s.left+Vector2(0,56)
		"wrap":target=s.right+Vector2(0,44)
		"try_left":target=s.left+Vector2(15,-72)
		"try_right":target=s.right+Vector2(14,-75)
		_:
			s.item("teddy",Vector2(640,394),183)
			target=Vector2(640,332)
	s.hero(c.lerp(target,t)+Vector2.UP*69*s.jump,163-65*t)
	if s.action=="try_teddy" and t>0.6:s.sparkles(target,90)


static func _seashells(s) -> void:
	var t:float=s.u
	var count:int=mini(s.page+1,5)
	for i in count:
		var c:=Vector2(468+i*81,387+28*sin(i*1.76))
		if s.action=="starfish":
			var ray:=Vector2.from_angle(i*TAU/5-PI*0.5)
			s.item("shell",c.lerp(M+ray*107,t)+s.pull,82)
		elif i==s.page:
			s.item("shell",Vector2(799,276).lerp(c,t)+Vector2.UP*s.jump*23+s.pull,86)
		else:s.item("shell",c,82)
	if s.action=="starfish":s.item("star",M,148*t)
	else:s.g.pill(Rect2(593,224,94,72),str(count),s.g.JADE,44)

static func _travel(s) -> void:
	var c:Vector2=s.start
	var t:float=s.u
	var n:float=s.jump
	match s.action:
		"roll":
			if s.chapter!=15:
				for i in 9:
					s.g.plate(Rect2(417+i*53,422,21,39),Color("d99a63"),6,1,Color.TRANSPARENT,0)
				s.g.draw_line(Vector2(403,439),Vector2(878,439),Color("794e3c"),12,true)
			s.hero(c+Vector2(350*t,-19*n),140)
		"sail":
			s.item("puddle",FLOOR,507)
			if s.chapter==17:
				s.hero(c+Vector2(150*t,40*n),96)
				if t>0.1:
					for i in 6:s.item("star",Vector2(483+68*i,390+33*sin(3*t*PI+i)),53)
			else:s.hero(c+Vector2(326*t,8*sin(t*TAU)),149)
		"fly":
			if s.chapter==16:
				s.item("kite",Vector2(510+213*t,268-41*n),157)
				if s.page==5:s.item("rabbit",Vector2(613,411),121)
				else:s.item("juice",Vector2(629,407),92)
			else:
				s.hero(c+Vector2(289*t,-66*n),132)
				if s.token=="bird" and t>0.1:Tools.music(s,M)
		"launch":
			s.hero(c+Vector2(130*t,-177*t),144-57*t)
			for i in 6:
				var p:=Vector2(633+75*t+i*10,407+14*sin(i+t*TAU)-16*i)
				s.item("cloud",p,61*n)
		"orbit":
			s.hero(c,187)
			s.item("house",Vector2(772,383),99*t)
			s.item("rocket",c+Vector2.from_angle(TAU*t)*Vector2(193,114),90)

static func _find(s) -> void:
	var t:float=s.u
	var c:Vector2=s.start
	match s.action:
		"peek":
			if s.chapter==17:
				s.hero(c,123+93*t)
			else:
				s.hero(c+Vector2.DOWN*34,250)
				s.item("ball",c+Vector2(0,15-65*t),109*t)
		"inside":
			s.item("box",M+Vector2.DOWN*40,223)
			s.hero(c+Vector2(88*t,-69*s.jump),115)
		"on_top":
			s.hero(c+Vector2(157*t,-31+112*t*t*t),96)
		"below":
			s.hero(c+Vector2(114*t,0),81)
		"beside":
			s.hero(c,93)
			s.item("dog",Vector2(471,401),116*t)

static func _feelings(s) -> void:
	var c:Vector2=s.start
	var t:float=s.u
	var a:float=s.k
	match s.action:
		"tear":
			s.hero(c,148)
			s.item("water",s.right+Vector2(-24,7+45*t),29)
		"share":
			s.hero(c+Vector2.UP*68*t,133+21*s.jump)
			if t>0.64:s.sparkles(c+Vector2.UP*38,103)
		"friends":
			if s.chapter==15:
				s.hero(c-Vector2.DOWN*43*t,150)
				s.item("cat",Vector2(449,424),78)
				s.item("dog",Vector2(822,424),80)
			else:
				s.hero(c,122+41*s.jump)
				s.item("heart",Vector2(647,213),77*t)
		"wave":
			s.hero(c+Vector2(90*sin(a*TAU*2),0),150)
		"spin":
			s.hero(c+Vector2.from_angle(t*TAU)*Vector2(112,72),143)
			s.g.draw_arc(c,124,t*TAU,t*TAU+4.6,54,Color.WHITE,9,true)
			s.g.star(c+Vector2.from_angle(t*TAU)*124,25,s.g.GOLD)
		"freeze":
			s.hero(c,163+23*s.jump)
			if a>0.46:
				for i in 5:s.g.star(c+Vector2.from_angle(TAU*i/5.0)*128,21,s.g.OCEAN)
		"tickle":
			if s.chapter==16:
				s.hero(c,111)
				s.g.draw_polyline(PackedVector2Array([Vector2(479,273),M+Vector2.DOWN*17,s.right+Vector2.UP*10]),Color("ff9225"),8,true)
				s.item("kite",Vector2(461,281),115)
			else:s.hero(c.lerp(s.right+Vector2.UP*12,t)-Vector2.DOWN*72*s.jump,120-40*t)

static func _alphabet(s) -> void:
	var c:Vector2=s.start
	var t:float=s.u
	match s.action:
		"chase":
			s.hero(Vector2(451+209*t,330-20*s.jump),111)
			s.item("dog",Vector2(526+180*t,419-28*s.jump),127)
		"save_egg":
			s.hero(c,114)
			s.item("ball",Vector2(446+381*t,373-159*s.jump),92)
		"tangle":
			s.hero(c+Vector2(61*t,9),91)
			s.item("kite",Vector2(781,265+19*s.jump),122)
		"rescue":
			s.item("ladder",Vector2(704,358),185)
			s.hero(c+Vector2(-78,59-53*t),121)
			s.item("kite",Vector2(751,257+137*t),107)
