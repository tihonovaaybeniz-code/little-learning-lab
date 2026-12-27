extends RefCounted
## 客人始终由小兔配音，店主始终由小熊配音。交换座位不会交换声线。
## 词典里的整词沿用既有录音。两个人的每次提议、回应均为完整语句。
const Lex=preload("res://english/lexicon.gd")

# 每家店的名称、亲子小任务、客人可定制的细节、店主机关、手势、中文引导、店主操作对白。
const SHOPS:=[
	["问候邮局","一个人选祝福和信封，另一个人配邮票、盖邮戳。","envelope","盖邮戳","down","小兔挑信封，小熊按下邮戳。","I'll stamp it!","我来盖邮戳！"],
	["毛球照相馆","一个人选要拍的小动物，另一个人找它，按下快门。","pin","拍照片","down","小兔挑相框上的装饰，小熊按下快门。","Say cheese!","笑一个！"],
	["鲜榨果汁吧","一个人挑口味和吸管，另一个人拿水果、压果汁。","straw","榨果汁","down","小兔挑吸管，小熊压一压水果。","Let's squeeze it!","一起挤一挤！"],
	["花伞染坊","一个人说颜色、挑花纹，另一个人选染料、撑开伞。","pin","撑开伞","up","小兔挑花纹，小熊向上推开伞。","Up goes the umbrella!","伞撑开啦！"],
	["玩具礼品店","一个人挑玩具和礼盒，另一个人推荐玩具、系上丝带。","box","系丝带","pull","小兔挑盒子，小熊拉一拉丝带。","A bow on top!","上面系个蝴蝶结！"],
	["野餐篮小铺","一个人选点心、加水果，另一个人装好篮子，提起来。","fruit","提果篮","up","小兔加点水果，小熊提起篮子。","Let's take our basket.","带上我们的篮子吧。"],
	["笑脸面具店","一个人说想要哪种五官，另一个人装上去，一起做面具。","costume","装五官","push","小兔选头饰，小熊把五官推上去。","Let's put it together.","我们来拼一拼吧。"],
	["雪人裁缝铺","一个人给雪人订衣服、挑颜色，另一个人摇起缝纫机。","cloth","摇手轮","turn","小兔挑颜色，小熊转动缝纫机的轮子。","I'll sew it for you.","我来帮你缝。"],
	["小小气象球","一个人选天气和底座，另一个人配景、摇动水晶球。","sky","摇一摇","shake","小兔挑底座上的图案，小熊摇一摇水晶球。","Give it a shake!","摇一摇！"],
	["口袋花园","一个人请来花园小客人、选花，另一个人浇水让花开。","petal","浇浇水","tilt","小兔选花，小熊把水壶向花朵倾斜。","Time to water the flower!","给花儿浇水喽！"],
	["贝壳首饰铺","一个人说出贝壳数量、选挂坠，另一个人配好贝壳、拉绳穿起来。","pin","穿贝壳","pull","小兔挑挂坠，小熊拉着绳子穿贝壳。","Let's string them together!","把它们串在一起吧！"],
	["出发售票亭","一个人选交通工具、说想去哪儿，另一个人配车票、打孔。","trip","打票孔","down","小兔选目的地，小熊按下打孔器。","Tickets, please!","请出示车票！"],
	["小球魔术店","一个人说藏球的位置、选球，另一个人摆好箱子、挥动魔杖。","ball","挥魔杖","tilt","小兔挑个球，小熊挥一挥魔杖。","Watch the ball!","看好小球哦！"],
	["暖心包裹站","一个人说现在的感受，另一个人挑件合适的礼物，一起打包。","pin","拉拉链","up","小兔挑徽章，小熊向上拉好拉链。","Here you go, Bunny.","给你，小兔。"],
	["发条舞台","一个人选动作和演员，另一个人试着推荐，再转动发条。","dancer","上发条","turn","小兔选演员，小熊转一转发条。","Let's wind it up!","来上发条吧！"],
	["森林印章店","一个人选一枚字母印章，另一个人找开头相同的图案，把它印上去。","pin","印图案","down","小兔选装饰，小熊按下图章。","Press it down!","按下去！"],
	["字母帆船厂","一个人选字母和帆的颜色，另一个人配图案，升起船帆。","sail","升起帆","up","小兔挑船帆，小熊把帆升起来。","Up goes the sail!","船帆升起来啦！"],
	["星空灯铺","一个人选字母和灯座，另一个人找开头相同的图案，打开小夜灯。","sky","点亮灯","pull","小兔选灯座上的图案，小熊拉一下灯绳。","Let's turn on the light.","把灯打开吧。"]
]

# 道具名、整句请求及其释义。两种选择都能改变最终成品，店主先操作也可以。
const TRIM:={
	"envelope":[["red","A red envelope, please.","请给我红信封。"],["blue","A blue envelope, please.","请给我蓝信封。"]],
	"pin":[["heart","A heart, please.","请加一颗爱心。"],["star","A star, please.","请加一颗星星。"]],
	"straw":[["red","A red straw, please.","请给我红吸管。"],["blue","A blue straw, please.","请给我蓝吸管。"]],
	"box":[["red","A red box, please.","请用红盒子。"],["blue","A blue box, please.","请用蓝盒子。"]],
	"fruit":[["apple","An apple on the side, please.","请再配一个苹果。"],["grapes","Some grapes, too, please.","请再加些葡萄。"]],
	"costume":[["hat","I'd like a hat.","我想要一顶帽子。"],["bow","A bow, please.","请加个蝴蝶结。"]],
	"cloth":[["red","A red one, please.","请给我红色的。"],["blue","A blue one, please.","请给我蓝色的。"]],
	"sky":[["sun","A little sun, please.","请加个小太阳。"],["moon","A little moon, please.","请加个月亮。"]],
	"petal":[["pink","A pink flower, please.","请给我一朵粉色的花。"],["yellow","A yellow flower, please.","请给我一朵黄色的花。"]],
	"trip":[["beach","To the beach, please.","请去海边。"],["garden","To the garden, please.","请去花园。"]],
	"ball":[["red","A red ball, please.","请给我红球。"],["blue","A blue ball, please.","请给我蓝球。"]],
	"dancer":[["rabbit","A little rabbit.","来一只小兔子。"],["bear","A little bear, please.","请让小熊来。"]],
	"sail":[["red","A red sail, please.","请用红色的帆。"],["blue","A blue sail, please.","请用蓝色的帆。"]]
}

# 道具名、客人的发现或请求、店主的提案、拿到成品后的回应。每句紧跟面向家庭的中译。
# 同组的三件道具都可以成交。有意按另一种想法做时，由客人明确改口。
const GOODS:=[
	[
		["hello","A card to say hello, please.","请给我一张问候卡。","How about a waving hand?","画只挥动的小手怎么样？","Hello, friend!","你好，朋友！"],
		["morning","A card to say good morning, please.","请给我一张早安卡。","How about the sun?","画个太阳怎么样？","Good morning, sun!","早上好，太阳！"],
		["thanks","A thank-you card, please.","请给我一张感谢卡。","How about a heart?","画颗爱心怎么样？","Thank you, Bear!","谢谢你，小熊！"]
	],
	[
		["cat","A photo of the cat, please.","请给小猫拍张照。","How about this cat?","这只小猫怎么样？","Look at those whiskers!","快看那几根猫胡须！"],
		["dog","Can I get a photo of the dog?","能给小狗拍张照吗？","How about this dog?","这只小狗怎么样？","Look at those floppy ears!","看那对耷拉着的耳朵！"],
		["frog","Can you take a picture of the frog?","能给青蛙拍张照片吗？","How about this frog?","这只青蛙怎么样？","What a big smile!","笑得真开心！"]
	],
	[
		["apple","Apple juice, please.","请给我苹果汁。","How about an apple?","用苹果怎么样？","Sweet apple juice!","好甜的苹果汁！"],
		["pear","I'd like some pear juice.","我想喝梨汁。","How about a pear?","用梨怎么样？","I love pear juice!","我爱喝梨汁！"],
		["orange","Can I have some orange juice?","能给我来点橙汁吗？","How about an orange?","用橙子怎么样？","I love orange juice!","我喜欢橙汁！"]
	],
	[
		["red","A red umbrella, please.","请给我一把红伞。","How about red?","红色怎么样？","Red like an apple!","像苹果一样红！"],
		["yellow","I'd like a yellow umbrella.","我想要把黄色的伞。","How about yellow?","黄色怎么样？","Yellow like the sun!","像太阳一样黄！"],
		["blue","Can I have a blue umbrella?","我能要把蓝伞吗？","How about blue?","蓝色怎么样？","Blue like the sky!","像天空一样蓝！"]
	],
	[
		["ball","Can I have the ball?","可以给我那个球吗？","How about a ball?","要不要一个球？","Let's play ball!","我们来玩球吧！"],
		["car","A toy car, please.","请给我一辆玩具小汽车。","How about this car?","这辆车怎么样？","Round and round they go!","车轮转呀转！"],
		["drum","I'd like a drum.","我想要一面鼓。","What about the drum?","这面鼓怎么样？","Boom, boom! My new drum!","咚，咚！我的新鼓！"]
	],
	[
		["bread","Some bread, please.","请来点面包。","Would you like some bread?","想吃点面包吗？","Soft, fluffy bread!","松松软软的面包！"],
		["egg","An egg, please.","请给我一个鸡蛋。","Would you like an egg?","来个鸡蛋吗？","An egg for my picnic!","野餐有鸡蛋吃啦！"],
		["cake","May I have some cake?","能给我来点蛋糕吗？","Would you like some cake?","想吃点蛋糕吗？","Let's share the cake!","我们一起分蛋糕吧！"]
	],
	[
		["eyes","Big eyes, please.","我想要大眼睛。","How about these big eyes?","这双大眼睛怎么样？","I can see you!","我看见你啦！"],
		["nose","I'd like a red nose.","我想要个红鼻子。","How about this red nose?","这个红鼻子怎么样？","My nose is so funny!","我的鼻子真逗！"],
		["ears","Long ears, please.","我想要长耳朵。","How about these long ears?","这对长耳朵怎么样？","I can hear you!","我能听见你！"]
	],
	[
		["hat","I'd like a hat.","我想要一顶帽子。","How about this hat?","这顶帽子怎么样？","It fits!","正合适！"],
		["scarf","A scarf for my snowman, please.","请给我的雪人一条围巾。","How about a scarf?","来条围巾怎么样？","Nice and warm!","好暖和呀！"],
		["coat","I'd like a coat.","我想要一件外套。","How about this coat?","这件外套怎么样？","All buttoned up!","纽扣都扣好啦！"]
	],
	[
		["sunny","Let's make it sunny.","让天气放晴吧。","Shall we add the sun?","要不要加个太阳？","What a sunny day!","真是个大晴天！"],
		["rainy","Can you make it rain?","你能让它下雨吗？","How about some rain?","下点雨怎么样？","Drip, drop! It's raining!","滴答，滴答！下雨了！"],
		["snowy","Can you make it snow?","你能让它下雪吗？","How about some snow?","下点雪怎么样？","Look at the snowflakes!","快看雪花！"]
	],
	[
		["bee","I'd like a little bee.","我想要一只小蜜蜂。","How about this bee?","这只小蜜蜂怎么样？","A bee on my flower!","我的花上有只蜜蜂！"],
		["butterfly","A butterfly, please.","请给我一只蝴蝶。","How about a butterfly?","来只蝴蝶怎么样？","Look at those wings!","看那对翅膀！"],
		["snail","Can I have a snail?","可以给我一只蜗牛吗？","How about this snail?","这只蜗牛怎么样？","Take your time, Snail.","慢慢来，小蜗牛。"]
	],
	[
		["one","One shell, please.","请给我一枚贝壳。","Just one shell?","只要一枚贝壳吗？","One shiny shell!","一枚亮晶晶的贝壳！"],
		["two","Two shells, please.","请给我两枚贝壳。","How about two shells?","两枚贝壳怎么样？","One, two!","一、二！"],
		["three","Three shells, please.","请给我三枚贝壳。","How about three shells?","三枚贝壳怎么样？","One, two, three!","一、二、三！"],
		["four","I'd like four shells.","我想要四枚贝壳。","How about four shells?","四枚贝壳怎么样？","One, two, three, four!","一、二、三、四！"],
		["five","I'd like five shells.","我想要五枚贝壳。","How about five shells?","五枚贝壳怎么样？","One, two, three, four, five!","一、二、三、四、五！"]
	],
	[
		["bus","Can we take the bus?","我们能坐公交车吗？","How about the bus?","坐公交车怎么样？","Here comes the bus!","公交车来啦！"],
		["train","Can we take the train?","我们能坐火车吗？","How about the train?","坐火车怎么样？","Choo, choo!","呜，呜！"],
		["boat","Can we take the boat?","我们能坐船吗？","How about the boat?","乘船怎么样？","We're on a boat!","我们坐上船啦！"]
	],
	[
		["in","Put the ball in the box.","把球放进盒子里。","In the box?","放在盒子里吗？","It's in the box!","它在盒子里！"],
		["on","Put the ball on the box.","把球放在盒子上面。","On the box?","放在盒子上面吗？","It's on the box!","它在盒子上面！"],
		["next","Put the ball next to the box.","把球放在盒子旁边。","Next to the box?","放在盒子旁边吗？","It's next to the box!","它在盒子旁边！"]
	],
	[
		["sleepy","I'm sleepy.","我有点困了。","Would you like a pillow?","要个枕头吗？","So soft!","好柔软呀！"],
		["hungry","I'm hungry!","我饿了！","Would you like some bread?","想吃点面包吗？","Just what I needed!","正好是我想吃的！"],
		["cold","I'm cold.","我冷。","Would you like a scarf?","要条围巾吗？","Nice and warm!","好暖和呀！"]
	],
	[
		["jump","Can you make it jump?","能让它跳一跳吗？","Shall we try a jump?","试试跳起来怎么样？","Up, up, up!","跳，跳，跳！"],
		["clap","Can you make it clap?","能让它拍拍手吗？","Shall we try clapping?","试试拍手怎么样？","Clap, clap, clap!","拍拍手，拍拍手！"],
		["turn","Can you make it turn around?","能让它转一圈吗？","How about a spin?","转个圈怎么样？","Round and round!","转呀转！"]
	]
]

# 字母始终跟字母名和完整例词一起出现，不截取音素，也不拼接录音。
const ALPHABET:=[
	["A on my stamp, please.","How about an apple?","苹果怎么样？"],
	["B on my stamp, please.","How about a ball?","小球怎么样？"],
	["C on my stamp, please.","How about a cat?","小猫怎么样？"],
	["D on my stamp, please.","How about a dog?","小狗怎么样？"],
	["E on my stamp, please.","How about an egg?","鸡蛋怎么样？"],
	["F on my stamp, please.","How about a fish?","小鱼怎么样？"],
	["G on my stamp, please.","How about some grapes?","葡萄怎么样？"],
	["H on my stamp, please.","How about a hat?","帽子怎么样？"],
	["I on my stamp, please.","How about ice cream?","冰激凌怎么样？"],
	["J on my sail, please.","How about a glass of juice?","一杯果汁怎么样？"],
	["K on my sail, please.","How about a kite?","风筝怎么样？"],
	["L on my sail, please.","How about a lion?","狮子怎么样？"],
	["M on my sail, please.","How about a glass of milk?","一杯牛奶怎么样？"],
	["N on my sail, please.","How about a nose?","鼻子怎么样？"],
	["O on my sail, please.","How about an orange?","橙子怎么样？"],
	["P on my sail, please.","How about a pear?","梨怎么样？"],
	["Q on my sail, please.","How about a queen?","女王怎么样？"],
	["R on my sail, please.","How about a rabbit?","兔子怎么样？"],
	["S on my lamp, please.","How about the sun?","太阳怎么样？"],
	["T on my lamp, please.","How about a train?","火车怎么样？"],
	["U on my lamp, please.","How about an umbrella?","雨伞怎么样？"],
	["V on my lamp, please.","How about a violin?","小提琴怎么样？"],
	["W on my lamp, please.","How about a glass of water?","一杯水怎么样？"],
	["X on my lamp, please.","How about an X-ray?","一张 X 光片怎么样？"],
	["The letter Y on my lamp, please.","How about a yo-yo?","悠悠球怎么样？"],
	["Z on my lamp, please.","How about a zebra?","斑马怎么样？"]
]
const CHAT:={
	"welcome":["bear|What would you like?","你想要什么？"],
	"yes":["bunny|Yes, please!","好呀，谢谢！"],
	"no":["bunny|No, thank you.","不用了，谢谢。"],
	"pass":["bear|Here you are.","给你。"],
	"again":["bunny|Again, please!","请再来一次！"],
	"thanks":["bunny|Thank you, Bear!","谢谢你，小熊！"],
	"reply":["bear|You're welcome!","不客气！"]
}
const TIPS:={
	"start":"小兔当客人，小熊当店主。各挑一样，看看想到一起了吗？",
	"ask":"小兔想要什么？挑一样，告诉小熊吧。",
	"offer":"小熊想推荐哪一样？点一点，问问小兔吧。",
	"answer":"两个想法都很棒。小兔可以点爱心答应，也可以挥挥手，请小熊再挑。",
	"trim":"小兔再选一样，加到你们的作品里。",
	"finish":"点中间的作品再玩一遍，也可以换个角色再来一次。",
	"review":"翻翻你们做好的作品，点中间听对话。也可以照着再做一件。",
	"empty":"一起做好第一件作品，就能放进收藏册啦！",
	"swap":"交换位置啦，换你当店主！",
	"part":"先听一个词，再听完整的句子。",
	"whole":"一起听他们说话吧。",
	"page":"换一组，看看还能做什么。",
	"new":"再来开一回小店吧！",
	"restart":"我们重新选一选。"
}

static func count(world:int) -> int:
	return GOODS[world].size() if world<15 else (8 if world==17 else 9)

static func batches(world:int) -> int:
	return ceili(count(world)/3.0)

static func items(world:int,batch:int) -> Array:
	# 贝壳一到三、三到五。最后一个字母岛用 S 补位，避免只剩两个挑选位。
	if world==10 and batch==1:return [2,3,4]
	var first:=batch*3
	return [first,first+1,(first+2)%count(world)]

static func _word(key:String) -> Array:
	if key=="pillow":return ["pillow","枕头"]
	return [Lex.WORDS[key][0],Lex.WORDS[key][1]]

static func order(world:int,index:int) -> Dictionary:
	var key:String
	var row:Array
	var letter:=""
	if world<15:
		row=GOODS[world][index]
		key=row[0]
	else:
		var pos:=(world-15)*9+index
		var line:Array=ALPHABET[pos]
		key=Lex.LETTERS[pos]
		letter=Lex.ABC[pos]
		var word:=_word(key)
		var wish:String=["请在我的印章上加个 %s。","请在我的船帆上加个 %s。","请在我的灯上加个 %s。"][world-15]%letter
		row=[key,line[0],wish,line[1],line[2],"%s is for %s!"%[letter,word[0]],"%s 是 %s（%s）的开头字母。"%[letter,word[0],word[1]]]
	var target:String=["pillow","bread","scarf"][index] if world==13 else key
	return {"id":key,"goods":target,"letter":letter,"want_word":_word(key),"give_word":_word(target),
		"ask":["bunny|"+row[1],row[2]],"offer":["bear|"+row[3],row[4]],"result":["bunny|"+row[5],row[6]]}

static func trim(world:int,n:int) -> Array:
	var detail:Array=TRIM[SHOPS[world][2]][n]
	return ["bunny|"+detail[1],detail[2]]

static func action(world:int) -> Array:
	return ["bear|"+SHOPS[world][6],SHOPS[world][7]]

static func voices() -> Dictionary:
	var table:={}
	for line in TIPS.values():table[line]="guide"
	for line in CHAT.values():table[line[0]]="guide"
	for world in SHOPS.size():
		table[SHOPS[world][5]]="guide"
		table[action(world)[0]]="guide"
		for side in 2:table[trim(world,side)[0]]="guide"
		for n in count(world):
			var pair:=order(world,n)
			for item in ["want_word","give_word","ask","offer","result"]:
				table[pair[item][0]]="guide"
	return table

static func catalog() -> Array:
	var rows:=[]
	for world in SHOPS.size():
		var pair:=order(world,[2,1,0,2,1,2,0,1,2,1,2,1,2,0,1,0,2,2][world])
		rows.append([SHOPS[world][0],SHOPS[world][1],[pair.ask,pair.offer,trim(world,0),action(world),pair.result]])
	return rows
