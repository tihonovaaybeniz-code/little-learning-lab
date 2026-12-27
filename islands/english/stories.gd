extends RefCounted
## 短绘本使用独立台词。每页依次记录焦点物、互动动作、发言角色、开场英文与译文、回应英文与译文。
## bunny 在左，bear 在右。孩子点角色可重复任一句，动手操作焦点物会演出后半页。
const Lex:=preload("res://english/lexicon.gd")
const EXTRA:={
	"gift":"gift","ribbon":"ribbon","bunny":"Bunny","bear":"Bear","cloud":"cloud",
	"basket":"basket","box":"box","star":"star","moon":"moon","door":"door",
	"heart":"heart","house":"house","blanket":"blanket","puddle":"puddle","bucket":"bucket",
	"rain":"rain","bell":"bell","drumsound":"rumble","light":"light","book":"book"
}
const GUIDE:={
	"browse":"选一本喜欢的故事吧。",
	"begin":"碰一碰会发光的东西，看看接下来会发生什么。",
	"listen":"点小兔或小熊，可以再听一次。",
	"next":"点右边的箭头，翻到下一页。",
	"auto":"一起听故事吧。",
	"stop":"现在可以自己翻页啦。",
	"home":"点小书，回到书架。",
}
const BOOKS:=[
	["gift","早安礼物","A Morning Gift","gift",[
		["sun","rise","bunny","Good morning, sun!","早上好，太阳！","Good morning, Bunny!","早上好，小兔！"],
		["door","knock","bunny","Knock, knock! Who's there?","咚咚咚！谁呀？","It's me, Bear!","是我呀，我是小熊！"],
		["gift","pass_left","bear","A gift for you!","给你一份礼物！","For me? Thank you!","给我的吗？谢谢你！"],
		["ribbon","unpack","bunny","Can I open it?","我可以打开吗？","Yes! Pull the ribbon.","好呀！拉开缎带吧。"],
		["ball","bounce","bunny","A ball! A little ball!","是个球！一只小球！","Bounce, bounce, bounce!","弹呀，弹呀，弹！"],
		["ball","play","bunny","Let's play together!","我们一起玩吧！","Yes! Let's play!","好呀，一起玩！"]
	]],
	["pond","池塘音乐会","The Pond Band","frog",[
		["frog","jump","bear","Who's by the pond?","谁在池塘边呀？","A little green frog!","一只小绿蛙！"],
		["frog","sing","bunny","Can you sing, Frog?","小青蛙，你会唱歌吗？","Ribbit, ribbit!","呱呱，呱呱！"],
		["bird","fly","bear","Can you sing, Bird?","小鸟，你会唱歌吗？","Tweet, tweet!","啾啾，啾啾！"],
		["dog","jump","bunny","Can you sing, Dog?","小狗，你会唱歌吗？","Woof, woof!","汪汪，汪汪！"],
		["fish","splash","bear","Can you sing, Fish?","小鱼，你会唱歌吗？","Splash, splash!","哗啦，哗啦！"],
		["drum","chorus","bunny","Listen to our band!","听听我们的乐队！","Even Fish can play!","连小鱼也会演奏！"]
	]],
	["apple","苹果去哪儿","Where Is My Apple?","apple",[
		["basket","uncover","bunny","What's in the basket?","篮子里有什么？","Fruit for our picnic!","野餐的水果！"],
		["pear","pass_left","bear","A pear for you.","给你一个梨。","Thank you, Bear!","谢谢你，小熊！"],
		["banana","pass_right","bunny","A banana for you.","给你一根香蕉。","Thank you, Bunny!","谢谢你，小兔！"],
		["leaf","under_leaf","bear","Where's my apple?","我的苹果去哪儿了？","Not under the leaf.","不在叶子下面。"],
		["hat","under_hat","bunny","What's under your hat?","你帽子底下是什么呀？","Oh! My apple!","噢！我的苹果！"],
		["apple","play","bear","Can we share it?","咱们分着吃，好吗？","One bite for each of us!","我们一人一口！"]
	]],
	["paint","紫色小花","The Purple Flower","flower",[
		["flower","bud","bear","A little white flower!","一朵小白花！","Let's give it some color.","我们给它添点颜色吧。"],
		["red","drip","bunny","A drop of red.","一滴红色。","Drip, drip!","滴答，滴答！"],
		["blue","drip","bear","A drop of blue.","一滴蓝色。","Drip, drip!","滴答，滴答！"],
		["purple","swirl","bunny","Mix, mix, mix!","搅一搅，拌一拌！","Look! It's purple!","瞧！变成紫色了！"],
		["flower","bloom","bear","Purple petals, please!","请把花瓣染成紫色吧！","One, two, three!","一、二、三！"],
		["butterfly","land","bunny","A butterfly is here!","一只蝴蝶飞来啦！","It likes purple, too!","它也喜欢紫色呢！"]
	]],
	["drum","轻轻的鼓声","The Sleepy Drum","teddy",[
		["teddy","doze","bunny","Teddy is sleepy.","玩具熊困了。","Let's be very quiet.","我们轻一点。"],
		["ball","slow","bear","Can the ball be quiet?","小球能安静吗？","Roll, roll, roll.","滚呀，滚呀，滚。"],
		["car","slow","bunny","Can the car be quiet?","小汽车能安静吗？","Go slowly, little car.","小汽车，慢慢开。"],
		["drum","tap","bear","What about the drum?","那小鼓呢？","Tap it very softly.","轻轻地敲一敲。"],
		["blanket","cover","bunny","A blanket for Teddy.","给玩具熊盖上小毯子。","Good night, Teddy.","晚安，玩具熊。"],
		["drum","doze","bear","Look at the drum!","瞧瞧小鼓！","It's asleep, too!","它也睡着啦！"]
	]],
	["picnic","野餐新朋友","One More Guest","cake",[
		["basket","uncover","bear","It's time for lunch!","该吃午饭了！","I'm hungry!","我饿啦！"],
		["bread","pass_left","bunny","Some bread, please.","请给我些面包。","Here you are.","给你。"],
		["juice","pass_right","bear","Some juice, please.","请给我些果汁。","Here you are.","给你。"],
		["snail","crawl","bunny","Look! One more guest!","看！又来了一位客人！","Hello, little snail!","你好，小蜗牛！"],
		["cake","no_thanks","bear","Would you like some cake?","要不要吃点蛋糕？","No, thank you.","不用了，谢谢。"],
		["leaf","snail_food","bunny","A leaf for you?","给你一片叶子，好吗？","Yes, please! Yum!","好呀，谢谢！真香！"]
	]],
	["sound","肚子里的小鼓","What's That Sound?","ears",[
		["ears","hear","bunny","Listen! What's that sound?","听！那是什么声音？","I can hear it, too.","我也听见啦。"],
		["feet","stomp","bear","Is it my feet?","是我的脚吗？","No, not your feet.","不是，不是你的脚。"],
		["hands","clap","bear","Is it my hands?","是我的手吗？","No, not your hands.","不是，不是你的手。"],
		["drum","tap","bunny","Is it a drum?","是一面鼓吗？","It sounds like a drum!","听起来像鼓声！"],
		["hungry","rumble","bear","Oh! It's my tummy!","哦！是我的肚子！","Are you hungry?","你饿了吗？"],
		["bread","pass_right","bunny","Here's some bread.","给你面包。","My little drum is quiet now!","我的小鼓现在安静啦！"]
	]],
	["hat","谁的小帽子","Whose Hat Is It?","hat",[
		["coat","wear","bunny","My coat is on.","外套穿好啦。","My coat is on, too.","我也穿好啦。"],
		["scarf","wrap","bear","My scarf is on.","围巾围好啦。","We're almost ready!","我们快准备好啦！"],
		["hat","rise","bunny","Wait! Whose hat is this?","等等！这是谁的帽子？","Let's try it on.","来试一试吧。"],
		["hat","try_left","bunny","Is it my hat?","是我的帽子吗？","No. It's too small!","不是，太小了！"],
		["hat","try_right","bear","Is it my hat?","是我的帽子吗？","It's too small for you, too!","你戴也太小啦！"],
		["hat","try_teddy","bunny","It's Teddy's hat!","是玩具熊的帽子！","It fits just right!","戴上正合适！"]
	]],
	["rain","一把伞的冒险","Under One Umbrella","umbrella",[
		["cloud","float","bear","Here comes a cloud.","一朵云飘来了。","It's getting cloudy.","天要阴了。"],
		["rain","rain","bunny","Drip, drop! It's raining!","滴答滴答，下雨啦！","I have an umbrella!","我有一把伞！"],
		["umbrella","shelter","bear","Come under my umbrella.","到我的伞下来吧。","Now we're both dry!","这下我们俩都淋不到了！"],
		["puddle","splash","bunny","A puddle! Let's jump!","有个小水坑，跳一跳吧！","Splash, splash!","哗啦，哗啦！"],
		["sun","rise","bear","Look! The sun is out.","看，太阳出来啦。","The rain has stopped.","雨停啦。"],
		["rainbow","rainbow","bunny","A rainbow in the sky!","天上有道彩虹！","And one in the puddle!","小水坑里也有一道！"]
	]],
	["snail","慢慢来，小蜗牛","Take Your Time","snail",[
		["flower","bud","bunny","Look at that flower!","快看那朵花！","Let's go and see it.","我们去看看吧。"],
		["bee","land","bear","Here comes the bee.","蜜蜂飞来啦。","The bee is fast!","蜜蜂真快！"],
		["butterfly","land","bunny","Here comes the butterfly.","蝴蝶飞来啦。","The butterfly is fast, too!","蝴蝶也真快！"],
		["snail","crawl","bear","Where's little Snail?","小蜗牛在哪儿呢？","Over there! Nice and slow.","在那边！慢慢地爬着。"],
		["snail","wait","bunny","Take your time, Snail.","小蜗牛，慢慢来。","We'll wait for you.","我们等你。"],
		["flower","snail_home","bear","We're all here!","大家都到啦！","Now the flower can open!","现在小花可以开啦！"]
	]],
	["shells","送给大海的星星","A Star for the Sea","shell",[
		["one","collect","bunny","One shell for you.","给你一枚贝壳。","One!","一！"],
		["two","collect","bear","One more shell.","再来一枚贝壳。","Now we have two!","现在有两枚啦！"],
		["three","collect","bunny","One more. How many now?","再来一枚。现在几枚？","Three shells.","三枚贝壳。"],
		["four","collect","bear","One more. How many now?","再来一枚。现在几枚？","Four shells.","四枚贝壳。"],
		["five","collect","bunny","One last shell!","最后一枚贝壳！","One, two, three, four, five.","一、二、三、四、五。"],
		["star","starfish","bear","Let's make a star!","来摆一颗星星吧！","A little star for the sea!","送给大海一颗小星星！"]
	]],
	["trip","月亮旅行团","A Trip to the Moon","rocket",[
		["moon","rise","bear","Can we visit the moon?","我们能去月亮上玩吗？","Let's find a way!","一起来想办法吧！"],
		["train","roll","bunny","Can a train take us there?","坐火车能到吗？","A train needs tracks.","火车需要轨道。"],
		["boat","sail","bear","Can a boat take us there?","坐船能到吗？","A boat needs water.","船需要水。"],
		["plane","fly","bunny","Can a plane take us there?","坐飞机能到吗？","It can't go that far.","它飞不了那么远。"],
		["rocket","launch","bear","Let's take a rocket!","我们坐火箭吧！","Three, two, one, go!","三、二、一，出发！"],
		["moon","orbit","bunny","Hello, moon!","你好，月亮！","Look! There's our little town!","瞧，我们的小镇在那儿呢！"]
	]],
	["ball","小球去哪儿","Find the Ball","ball",[
		["box","peek","bear","Where's my ball?","我的球在哪儿？","Let's look in the box.","看看箱子里。"],
		["ball","inside","bunny","It's in the box!","它在箱子里！","Out you come, little ball!","小球，出来吧！"],
		["ball","on_top","bear","Now it's on the box.","现在它在箱子上面。","Careful! It's rolling!","小心！要滚走啦！"],
		["ball","below","bunny","Now it's under the box.","现在它在箱子下面。","Come back, little ball!","小球，快回来！"],
		["ball","beside","bear","Now it's next to the box!","现在它紧挨着箱子！","I see something else!","我还看到别的东西！"],
		["dog","play","bunny","Hello, little dog!","你好，小狗！","You want to play, too!","原来你也想一起玩！"]
	]],
	["hug","想坐一会儿","Sit With Me","heart",[
		["sad","tear","bunny","How are you, Bear?","小熊，你还好吗？","I'm a little sad.","我有点难过。"],
		["ball","no_thanks","bunny","Would you like to play?","想一起玩吗？","Not right now, thank you.","现在还不想，谢谢。"],
		["juice","no_thanks","bunny","Would you like some juice?","想喝果汁吗？","No, thank you.","不用了，谢谢。"],
		["leaf","wait","bear","Can you sit with me?","你能陪我坐一会儿吗？","Of course.","当然啦。"],
		["heart","share","bunny","Would you like a hug?","你想要一个拥抱吗？","Yes, please.","好呀，谢谢。"],
		["happy","friends","bear","I feel better now.","我现在好些了。","I'm glad we're friends.","能和你做朋友真好。"]
	]],
	["dance","停住变雕像","Freeze!","clap",[
		["wave","wave","bear","Let's play a game!","我们来玩个游戏！","Wave your hand!","挥挥手！"],
		["clap","clap","bunny","Clap your hands!","拍拍手！","Clap, clap, clap!","拍、拍、拍！"],
		["jump","jump","bear","Jump up high!","跳得高高的！","Up, up, up!","跳、跳、跳！"],
		["turn","spin","bunny","Turn around!","转一圈！","Round and round!","转呀转！"],
		["stop","freeze","bear","Now freeze!","现在停住！","I can't move!","我不动啦！"],
		["butterfly","tickle","bunny","A butterfly on your nose!","蝴蝶停在你鼻尖上了！","It tickles!","好痒呀！"]
	]],
	["letters_a","追着小球跑","Follow That Ball!","ball",[
		["ball","roll","bunny","An apple and a ball!","一个苹果，一只球！","Oh! The ball is rolling!","哎呀！球滚走啦！"],
		["cat","chase","bear","Run, Cat! Run, Dog!","小猫快跑！小狗快跑！","Follow that ball!","快追上那只球！"],
		["egg","save_egg","bunny","Watch out for the egg!","小心那颗蛋！","The egg is safe!","蛋没事啦！"],
		["fish","splash","bear","Can you see the ball, Fish?","小鱼，你看到球了吗？","Over by the grapes!","在葡萄旁边呢！"],
		["hat","under_hat","bunny","Look under the hat!","看帽子底下！","There's our ball!","我们的球在这儿！"],
		["icecream","friends","bear","Ice cream for everyone!","请大家吃冰激凌！","Thank you, friends!","谢谢你们，朋友们！"]
	]],
	["letters_j","风筝与小兔","The Runaway Kite","kite",[
		["kite","fly","bear","Here's your juice, Bunny.","小兔，给你果汁。","Oh no! My kite!","糟了！我的风筝！"],
		["lion","float","bunny","It flew past the lion!","它从狮子身边飞过！","And over the milk!","又飞过了牛奶！"],
		["nose","tickle","bear","What's on my nose?","我的鼻子上是什么？","An orange kite string!","橙色的风筝线！"],
		["pear","tangle","bunny","It's in the pear tree!","风筝在梨树上！","Can we reach it?","我们够得着吗？"],
		["queen","rescue","bear","The queen has a ladder!","女王有一把梯子！","Down comes the kite!","风筝下来啦！"],
		["rabbit","fly","bunny","Little Rabbit, hold on tight!","小兔子，握紧啦！","Now we can all fly it!","现在我们能一起放风筝啦！"]
	]],
	["letters_s","晚安小列车","Good Night, Little Train","train",[
		["train","roll","bunny","The sun is going down.","太阳下山啦。","Here comes the night train!","晚安列车来啦！"],
		["umbrella","shelter","bear","An umbrella for the rain.","下雨了，有把伞。","A violin for the ride.","旅途中，还有一把小提琴。"],
		["water","sail","bunny","Look at the water!","快看水面！","The stars are dancing!","星星在跳舞！"],
		["xray","peek","bear","What's in this book?","这本书里有什么？","An X-ray of a hand!","一张手部X光片！"],
		["yoyo","bounce","bunny","Up and down goes the yo-yo.","悠悠球，上上下下。","Little Zebra is getting sleepy.","小斑马困啦。"],
		["zebra","doze","bear","Good night, little Zebra.","晚安，小斑马。","Good night, little train.","晚安，小列车。"]
	]],
]

static func voices() -> Array:
	var lines:={}
	for s in GUIDE.values():lines[s]=true
	for b in BOOKS:
		lines[b[2]]=true
		for row in b[4]:
			lines[voice(row,false)]=true
			lines[voice(row,true)]=true
			lines[sound(row[0])]=true
	return lines.keys()

static func sound(key:String) -> String:
	if EXTRA.has(key):return EXTRA[key]
	if key.length()==1:return key
	return Lex.WORDS[key][0]

static func voice(row:Array,answer:bool) -> String:
	var speaker:String=row[2]
	if answer:speaker="bear" if speaker=="bunny" else "bunny"
	return speaker+"|"+str(row[5] if answer else row[3])
