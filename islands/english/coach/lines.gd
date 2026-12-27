extends RefCounted
## 小兔先演给小熊看。换景后小熊用刚才学到的表达开口，小兔接戏。
## 同一个英文句子必须带上演员名。家长页和语音包沿用小镇小店的键名约定。
const Lex=preload("res://english/lexicon.gd")
const ROLES:=["bunny|","bear|"]
const INTRO:="小导演，小熊想学英语，带小兔演给它看吧！"
const REEL:="两幕都学会啦！挑一格胶片，让我先演。"
const ENCORE:="我会自己接戏了！动动道具，换个结局吧。"
const WAIT:="看亮着的地方，点一下也能演。"
const TAKE:="小导演，再教我一种演法吧！"
const AGAIN:="我们换个开头，再演一回吧！"
const PLAY:="点小兔或小熊，能再听它说一遍。"
const NEXT:="换一卷胶片，看看谁上场！"

# 剧名、亲子建议、起因、追问、新布景。每次只说当前这一幕用得上的一句。
const PLAYS:=[
	["会说话的小门","推开门迎接朋友，再合上门道别。换到车站，谁会先开口？",
		"朋友来啦！推开小门，或把门关上。","见面和告别，说的一样吗？反过来推推看。","换到车站啦！推小火车进站，或送它出发。"],
	["耳朵露出来了","掀开屋顶认客人，再用追光灯找演员。听听朋友怎样学它叫。",
		"谁在屋里？掀开一边的屋顶看看。","另一间也有动静，掀开看看是谁？","换到舞台上，用灯光照照另一位演员。"],
	["果树下的礼物","从树上摘水果送给小熊。换到野餐垫上，小熊会怎么回礼？",
		"想送什么？从树上摘个水果给小熊。","换个水果，送礼的话哪里变了？","轮到小熊回礼啦！把另一种水果放进篮子。"],
	["气球借颜色","推色片给气球染色，再把颜色借给风筝。留意两位朋友用什么来比喻颜色。",
		"气球想借个颜色。把彩色镜片推过去吧！","换块镜片，气球会变成什么颜色？","风筝飞来了！给它系上另一种颜色的飘带。"],
	["皮球过山洞","横推让球滚，往上拨让球弹。换个场地，试试穿过山洞和跳进圆环。",
		"这个球怎么玩？横着推，或往上拨。","球还能怎么走？试试另一个方向。","换到球场啦！让球滚过山洞，或跳进圆环。"],
	["杯子咕嘟咕嘟","先给小兔倒饮料，换到远足营地，听听小熊怎么说自己想喝什么。",
		"小兔口渴了，拿起一壶，往杯里倒吧。","换一壶倒倒看，小兔会怎么说？","远足回来啦！给小熊的水壶装上另一种饮料。"],
	["羽毛挠痒痒","轻碰木偶的耳朵和鼻子。轮到小兔时，耳朵更高了，英语会变吗？",
		"小熊怕痒吗？用羽毛碰碰鼻子或耳朵。","换个地方碰一碰，小兔会怎么提醒它？","小兔也来玩了，拿小花挠挠另一个地方。"],
	["风里的衣架","把帽子和围巾穿到小熊身上。换成小兔出门，观察衣物应该戴在哪里。",
		"风吹来啦！从衣架上取一件给小熊戴上。","再试试另一件，该戴在哪儿？","雪地里换小兔出门，从箱子里拿另一件给它。"],
	["窗外变天了","移动云朵让天气变化，再替花园换天气。看看小伙伴什么时候要打伞。",
		"窗外什么天气？把云朵推过来，或推开。","把云往回推，听听天气哪里变了。","换到花园，拉拉绳子，让天气再变一次。"],
	["花丛慢动作","带着放大镜观察快慢不同的小客人。换到池边，找一找谁在荷叶后面。",
		"花丛里谁在动？挪一挪放大镜。","另一边的朋友，也走得这么快吗？","到了池塘边，掀起另一片荷叶看看。"],
	["多一枚贝壳","给沙堡添上或取下一枚贝壳。再替画框换一排贝壳，一起听数量怎么变。",
		"给沙堡摆贝壳。添上一枚，或取下一枚。","多一枚，少一枚，听听数量怎么变？","换成装饰画框，也来添一枚或取一枚。"],
	["水陆两条路","让列车和小船走不同的路。朋友回程时，为他们选另一种交通工具。",
		"到河边啦！推一推小火车，或划一划船。","刚才坐火车，就换小船。坐过小船，就换火车！","回家啦！换条路，把行李送上火车或小船。"],
	["桌下有动静","把球放在桌上或桌下，再换成小汽车和长凳。物件和方位，分别变了什么？",
		"球藏哪儿？放到桌上，或藏到桌下。","换个位置，听听小兔怎么说。","小汽车也想躲猫猫！试试凳子上和凳子下。"],
	["肚子和哈欠","让小兔去餐桌或小床，听它说出需要。换成小熊时，用面包或枕头照顾它。",
		"小兔想做什么？带它去餐桌或小床。","再带小兔去另一边，它的感觉变了吗？","小熊也需要照顾。再递给它面包或枕头。"],
	["弹簧木偶舞","往上提拉木偶让它跳，向中间推让它拍手。换到音乐台，给两位演员编舞。",
		"教木偶跳舞！往上提，或者把小手合起来。","还能怎么跳？换个动作试试。","换到音乐台！按弹簧让它跳，敲鼓让它拍手。"],
	["橡果字母剧","打开字母橡果，看看里面藏着什么。再把实物送进树洞，听小熊说出开头字母。",
		"掀开字母橡果，看看里面藏着什么。","还有一颗橡果，里面也藏着朋友吗？","这次让小熊猜！把另一样东西送进树洞。"],
	["海港信号旗","拉动字母旗找船上的货物。回到码头，先看货物，再听小熊认出开头字母。",
		"拉一面字母旗，看看船上带来了什么。","另一面旗子会唤来什么？拉拉看。","船靠岸啦！把另一件货物装上小推车。"],
	["星空放映机","转望远镜看字母星带来的朋友，再把图片送进放映机，听小熊说出开头字母。",
		"把望远镜转向一颗字母星，看看谁来了。","再看看另一颗星，谁藏在那儿？","把另一张图送进放映机，听小熊说出字母。"]
]

# 道具、排练的台词与回应、换景的回应，最后一项可指定换景时变化的主语或物件。
const SCENES:=[
	[
		["hello",["Hello, Bear!","你好，小熊！"],["Hi, Bunny!","嗨，小兔！"],["Hi, Bear!","嗨，小熊！"],["Hello, Bunny!","你好，小兔！"]],
		["bye",["Goodbye, Bear!","再见，小熊！"],["See you tomorrow!","明天见！"],["See you tomorrow!","明天见！"],["Goodbye, Bunny!","再见，小兔！"]]
	],[
		["cat",["It's a cat!","是只小猫！"],["Meow, meow!","喵，喵！"],["Meow, meow!","喵，喵！"]],
		["dog",["It's a dog!","是只小狗！"],["Woof, woof!","汪，汪！"],["Woof, woof!","汪，汪！"]]
	],[
		["apple",["An apple for you.","给你一个苹果。"],["Thank you, Bunny!","谢谢你，小兔！"],["Thank you, Bear!","谢谢你，小熊！"]],
		["pear",["A pear for you.","给你一个梨。"],["Thank you!","谢谢你！"],["Crunchy and sweet!","又脆又甜！"]]
	],[
		["red",["It's red!","它是红色的！"],["Red like an apple!","像苹果一样红！"],["Red like an apple!","像苹果一样红！"]],
		["blue",["It's blue!","它是蓝色的！"],["Blue like the sky!","像天空一样蓝！"],["Blue like the sky!","像天空一样蓝！"]]
	],[
		["roll",["Roll the ball!","让球滚起来！"],["Here it comes!","球来啦！"],["Roll, roll, roll.","滚呀滚呀滚。"]],
		["bounce",["Bounce the ball!","让球弹起来！"],["Bounce, bounce, bounce!","弹呀弹呀弹！"],["Up, up, up!","往上，往上，往上！"]]
	],[
		["milk",["Milk, please.","请给我牛奶。"],["Here you are.","给你。"],["Here you are.","给你。"]],
		["juice",["Some juice, please.","请给我一些果汁。"],["Here you go, Bunny.","小兔，给你。"],["Here you go, Bear.","小熊，给你。"]]
	],[
		["nose",["Touch your nose.","摸摸你的鼻子。"],["It tickles!","好痒呀！"],["It tickles!","好痒呀！"]],
		["ears",["Touch your ears.","摸摸你的耳朵。"],["Both ears?","两只耳朵吗？"],["My ears are so long!","我的耳朵好长呀！"]]
	],[
		["hat",["Put on your hat.","戴上你的帽子。"],["It fits just right!","大小刚刚好！"],["My favorite hat!","我最喜欢的帽子！"]],
		["scarf",["Put on your scarf.","戴上你的围巾。"],["So cozy!","真舒服！"],["Nice and warm!","好暖和呀！"]]
	],[
		["sun",["It's sunny!","晴天啦！"],["Let's go outside!","我们出去玩吧！"],["Hello, sun!","你好，太阳！"]],
		["rain",["It's raining!","下雨啦！"],["I have an umbrella!","我有一把伞！"],["Let's use my umbrella.","我们用我的伞吧。"]]
	],[
		["bee",["I see a bee!","我看见一只蜜蜂！"],["Here comes the bee.","蜜蜂飞过来啦。"],["The bee is fast!","小蜜蜂飞得真快！"]],
		["snail",["I see a snail!","我看见一只蜗牛！"],["We'll wait for you.","我们会等你的。"],["Take your time, Snail.","小蜗牛，慢慢来。"]]
	],[
		["one",["One shell.","一枚贝壳。"],["Just one shell?","只有一枚贝壳吗？"],["One shell for you.","给你一枚贝壳。"]],
		["two",["Two shells.","两枚贝壳。"],["One, two!","一、二！"],["Now we have two!","现在我们有两枚啦！"]],
		["three",["Three shells.","三枚贝壳。"],["One, two, three!","一、二、三！"],["One, two, three!","一、二、三！"]],
		["four",["Four shells.","四枚贝壳。"],["One, two, three, four!","一、二、三、四！"],["One, two, three, four!","一、二、三、四！"]],
		["five",["Five shells.","五枚贝壳。"],["One, two, three, four, five!","一、二、三、四、五！"],["One, two, three, four, five!","一、二、三、四、五！"]]
	],[
		["train",["Let's take the train.","我们坐火车吧。"],["All aboard!","大家上车！"],["Choo, choo!","呜，呜！"]],
		["boat",["Let's take the boat.","我们坐船吧。"],["Splash, splash!","哗啦，哗啦！"],["Splash, splash!","哗啦，哗啦！"]]
	],[
		["on",["It's on the table.","它在桌上。"],["There's our ball!","我们的球在那儿！"],["I see it!","我看见它啦！"],["It's on the bench.","它在长凳上。"]],
		["under",["It's under the table.","它在桌下。"],["I found it!","我找到它啦！"],["There it is!","它在那儿！"],["It's under the bench.","它在长凳下。"]]
	],[
		["hungry",["I'm hungry!","我饿了！"],["Here's some bread.","给你一些面包。"],["Here's some bread.","给你一些面包。"]],
		["sleepy",["I'm sleepy.","我困了。"],["Sweet dreams!","做个好梦！"],["Good night, Bear.","晚安，小熊。"]]
	],[
		["jump",["Let's jump!","我们一起跳吧！"],["Jump up high!","跳得高高的！"],["Up, up, up!","往上，往上，往上！"]],
		["clap",["Let's clap!","我们一起拍手吧！"],["Clap, clap, clap!","拍，拍，拍！"],["One, two, three!","一、二、三！"]]
	]
]

# 第一轮给出大写字母，换景后用实物反向带出完整句。X-ray 是以 X 开头的词，不把字母名当成音素。
const LETTER_ECHO:={
	"apple":["Red like an apple!","像苹果一样红！"],"ball":["A ball!","是个球！"],"cat":["Meow, meow!","喵，喵！"],
	"dog":["Woof, woof!","汪，汪！"],"egg":["Would you like an egg?","想吃个鸡蛋吗？"],"fish":["Splash, splash!","哗啦，哗啦！"],
	"grapes":["Can we share them?","我们能一起分着吃吗？"],"hat":["Let's try it on.","我们来戴戴看。"],
	"juice":["Some juice, please.","请给我一些果汁。"],"kite":["A kite!","一只风筝！"],
	"nose":["It tickles!","好痒呀！"],"pear":["A pear for you.","给你一个梨。"],"rabbit":["Hi, Bunny!","你好，小兔！"],
	"sun":["Let's go outside!","我们出去玩吧！"],"train":["All aboard!","大家上车！"],"umbrella":["I have an umbrella!","我有一把伞！"],
	"water":["Splash, splash!","哗啦，哗啦！"],"yoyo":["Round and round!","转呀转！"]
}
const LETTER_REPLY:=[
	["Crunchy and sweet!","又脆又甜！"],["Roll it to me!","把球滚给我！"],["Meow, meow!","喵，喵！"],
	["Woof, woof!","汪，汪！"],["An egg, please.","请给我一个鸡蛋。"],["Splash, splash!","哗啦，哗啦！"],
	["These grapes are so sweet!","这些葡萄真甜！"],["My favorite hat!","我最喜欢的帽子！"],["It's melting!","它在融化！"],
	["I love orange juice!","我喜欢橙汁！"],["Can we fly it now?","我们现在能放风筝吗？"],["Hello, Lion!","你好，小狮子！"],
	["Milk, please.","请给我牛奶。"],["It tickles!","好痒呀！"],["An orange, please.","请给我一个橙子。"],
	["A pear for you.","给你一个梨。"],["Hello, Your Majesty!","您好，女王陛下！"],["That's me!","那是我呀！"],
	["Hello, sun!","你好，太阳！"],["Choo, choo!","呜，呜！"],["Let's use my umbrella.","我们用我的伞吧。"],
	["Can we play it now?","我们现在能拉小提琴吗？"],["Water, please.","请给我水。"],["I see a bone!","我看见一根骨头！"],
	["Up and down!","上上下下！"],["Look at those stripes!","快看那些条纹！"]
]

static func reel_count(world:int) -> int:
	if world==10:return 4
	if world>=15:return 4 if world==17 else 5
	return 1

static func reel(world:int,n:int) -> Array:
	if world==10:return [SCENES[10][n],SCENES[10][n+1]]
	if world<15:return SCENES[world]
	var rows:=[]
	var start:=(world-15)*9
	var count:=8 if world==17 else 9
	for side in 2:
		var idx:=start+(n*2+side)%count
		var key:String=Lex.LETTERS[idx]
		var letter:String=Lex.ABC[idx]
		var word:Array=Lex.WORDS[key]
		var answer:=["%s is for %s!"%[letter,word[0]],"%s 是 %s（%s）的开头字母。"%[letter,word[0],word[1]]]
		rows.append([key,answer,LETTER_ECHO.get(key,["There it is!","它在那儿！"]),LETTER_REPLY[idx],answer,letter])
	return rows

static func scene(row:Array,live:bool) -> Array:
	var lead:Array=row[4] if live and row.size()>4 else row[1]
	var reply:Array=row[3 if live else 2]
	var role:=1 if live else 0
	return [[ROLES[role]+lead[0],lead[1]],[ROLES[1-role]+reply[0],reply[1]]]

static func voices() -> Dictionary:
	var table:={INTRO:"guide",REEL:"heart",ENCORE:"heart",WAIT:"guide",TAKE:"heart",AGAIN:"guide",PLAY:"guide",NEXT:"guide"}
	for world in PLAYS.size():
		var detail:Array=PLAYS[world]
		table[detail[2]]="guide"
		table[detail[3]]="heart"
		table[detail[4]]="guide"
		for n in reel_count(world):
			for row in reel(world,n):
				if world>=15:table[row[5]]="guide"
				for live in [false,true]:
					for cue in scene(row,live):table[cue[0]]="guide"
	return table

static func catalog() -> Array:
	var result:=[]
	for world in PLAYS.size():
		var pair:=reel(world,0)
		result.append([PLAYS[world][0],PLAYS[world][1],scene(pair[0],false)+scene(pair[1],true)])
	return result
