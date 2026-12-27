extends RefCounted
## 情境由两位朋友共演。第一句来自对方，孩子的角色在本场内固定。
## 场次为稳定编号、名称、主背景（从 1 起）、封面道具、孩子的角色、对话节点。
## 每个节点是道具、英文、中文和任选回应。回应最后一项指向下一节点，仅三项的节点为自然结尾。
const GUIDE:={
	"browse":"来演一演生活里的小故事吧。每个选择都可以。",
	"easy":"你可以说短短的一句。点一个喜欢的回答吧。",
	"middle":"听完朋友的话，选一句自己想说的。",
	"hard":"我们一起想办法。换个回答，故事就不一样。",
	"turn":"现在轮到你啦。可以跟着说，也可以点对面的朋友，接着聊。",
	"change":"换一句话试试吧。",
	"film":"来听你们刚才的对话。",
	"finish":"你们演完啦！可以再听一遍，也可以换个结局。",
	"role_bunny":"你来扮演小兔。",
	"role_bear":"你来扮演小熊。",
}
const LEVELS:=["一句就好","轮流说话","一起想办法"]
const SCENES:=[
	["cafe","点心小铺",6,"bread","bunny",[
		["basket","What would you like?","你想吃什么？",["apple","An apple, please.","请给我一个苹果。",1],["bread","Some bread, please.","请给我些面包。",2]],
		["apple","Here's your apple. A drink?","苹果给你。来杯饮料吗？",["milk","Milk, please.","请给我牛奶。",3],["water","Water, please.","请给我水。",4]],
		["bread","Here's your bread. A drink?","面包给你。来杯饮料吗？",["milk","Milk, please.","请给我牛奶。",3],["water","Water, please.","请给我水。",4]],
		["milk","Here's your milk. Some cake, too?","牛奶给你。还想吃点蛋糕吗？",["cake","Yes, please!","好呀，谢谢！",5],["thanks","No, thank you.","不用了，谢谢。",6]],
		["water","Here's your water. Some cake, too?","水给你。还想吃点蛋糕吗？",["cake","Yes, please!","好呀，谢谢！",5],["thanks","No, thank you.","不用了，谢谢。",6]],
		["cake","A little cake for you. Enjoy!","给你一小块蛋糕。慢慢吃！"],
		["basket","All right. Enjoy your snack!","好的。慢慢享用点心吧！"]
	]],
	["visit","小熊来做客",13,"house","bear",[
		["door","Hello, Bear! Come in!","你好，小熊！快请进！",["morning","Good morning!","早上好！",1],["hello","Hi, Bunny!","嗨，小兔！",2]],
		["sun","What a sunny morning! What shall we do?","早上的阳光真好！我们玩什么呢？",["ball","Play ball!","玩球！",3],["book","Read a book!","看书！",4]],
		["happy","I'm glad you're here! What shall we do?","你来啦，真开心！我们玩什么呢？",["ball","Play ball!","玩球！",3],["book","Read a book!","看书！",4]],
		["ball","Who goes first?","谁先来？",["hands","My turn!","我先来！",6],["welcome","You first!","你先来！",5]],
		["book","Which story?","看哪个故事？",["cat","The cat!","小猫的故事！",7],["frog","The frog!","青蛙的故事！",8]],
		["ball","Catch, Bear!","小熊，接住！"],
		["hands","Roll it to me!","把球滚给我吧！"],
		["cat","Once upon a time, there was a cat.","从前，有一只小猫。"],
		["frog","Once upon a time, there was a frog.","从前，有一只青蛙。"]
	]],
	["birthday","生日惊喜",1,"gift","bear",[
		["gift","Is that for me?","那是给我的吗？",["gift","Yes! Happy birthday!","对呀！生日快乐！",1],["happy","Yes! A surprise!","对呀！是个惊喜！",2]],
		["thanks","Thank you! What's inside?","谢谢！里面是什么？",["kite","A kite!","一只风筝！",3],["drum","A drum!","一面鼓！",4]],
		["box","I love surprises! What's inside?","我最爱惊喜啦！里面是什么？",["kite","A kite!","一只风筝！",3],["drum","A drum!","一面鼓！",4]],
		["kite","Can we fly it now?","我们现在能去放风筝吗？",["windy","Yes! Let's go!","好呀，走吧！",5],["cake","Cake first!","先吃蛋糕！",7]],
		["drum","Can we play it now?","我们现在能敲鼓吗？",["clap","Yes! Let's play!","好呀，一起敲吧！",6],["cake","Cake first!","先吃蛋糕！",7]],
		["kite","Up goes my birthday kite!","我的生日风筝飞起来啦！"],
		["drum","Boom, boom! My birthday drum!","咚咚！我的生日小鼓！"],
		["cake","One piece for you and one for me!","你一块，我一块！"]
	]],
	["park","公园动一动",15,"jump","bunny",[
		["hello","Can I play, too?","我也能一起玩吗？",["jump","Yes! Let's jump!","好呀！一起跳！",1],["clap","Yes! Let's clap!","好呀！一起拍手！",2]],
		["jump","How many jumps?","跳几下？",["two","Two!","两下！",3],["three","Three!","三下！",4]],
		["clap","How many claps?","拍几下？",["two","Two!","两下！",3],["three","Three!","三下！",4]],
		["two","One, two! Again?","一、二！再来吗？",["happy","Again, please!","再来一次吧！",5],["water","Let's rest.","歇一歇吧。",6]],
		["three","One, two, three! Again?","一、二、三！再来吗？",["happy","Again, please!","再来一次吧！",5],["water","Let's rest.","歇一歇吧。",6]],
		["happy","Ready? One more time!","准备好了吗？再来一次！"],
		["water","Let's sit and have some water.","坐一坐，喝点水吧。"]
	]],
	["pets","牧场新朋友",2,"dog","bear",[
		["house","Who should we visit?","我们去看谁呢？",["cat","The cat!","小猫！",1],["dog","The dog!","小狗！",2]],
		["cat","Hello, Cat! What can we bring?","你好，小猫！带什么给它呢？",["ball","A ball!","一只球！",3],["box","A box!","一个箱子！",4]],
		["dog","Hello, Dog! What can we bring?","你好，小狗！带什么给它呢？",["ball","A ball!","一只球！",3],["box","A box!","一个箱子！",4]],
		["ball","How does the ball move?","球会怎么动？",["up","Bounce!","弹起来！",5],["ball","Roll!","滚起来！",6]],
		["box","Where's our friend?","我们的朋友在哪儿？",["in","In the box!","箱子里！",7],["next","By the box!","箱子旁边！",8]],
		["jump","Up, up, up!","弹起来，弹起来！"],
		["ball","Here comes the ball!","球滚过来啦！"],
		["in","Peekaboo! There you are!","躲猫猫！找到你啦！"],
		["next","There you are! Let's play!","你在这儿！一起玩吧！"]
	]],
	["greet","早晚问候",1,"sun","bunny",[
		["wave","Hello! How are you?","你好！你今天怎么样？",["happy","I'm happy!","我很开心！",1],["sleepy","I'm sleepy.","我困了。",2]],
		["happy","What makes you happy?","什么让你开心呀？",["sun","The sun!","太阳！",3],["friends","My friends!","我的朋友们！",4]],
		["sleepy","What would you like?","你想要什么？",["teddy","My teddy bear.","我的玩具熊。",5],["book","A story, please.","给我讲个故事吧。",6]],
		["sun","Let's wave to the sun!","我们向太阳挥手吧！",["wave","Hello, sun!","你好，太阳！",7],["morning","Good morning!","早上好！",7]],
		["friends","Can I be your friend?","我能当你的朋友吗？",["thanks","Yes!","可以呀！",8],["hands","Of course!","当然啦！",8]],
		["teddy","Here he is. Good night!","他在这儿。晚安！",["moon","Good night.","晚安。",9],["wave","See you tomorrow.","明天见。",10]],
		["book","A short story or a long story?","短故事还是长故事？",["one","A short one.","短的。",11],["five","A long one!","长的！",12]],
		["sun","It's a lovely day!","今天真美好！"],
		["friends","Friends forever!","永远是朋友！"],
		["moon","Sweet dreams!","做个好梦！"],
		["wave","See you tomorrow!","明天见！"],
		["teddy","A little bear fell asleep. The end.","一只小熊睡着了。故事讲完啦。"],
		["moon","Once upon a time, high above the moon...","从前呀，在月亮上方很高很高的地方……"]
	]],
	["shop","买件新衣服",8,"coat","bunny",[
		["house","Welcome! Can I help you?","欢迎光临！需要什么？",["hat","I'd like a hat.","我想要一顶帽子。",1],["coat","I'd like a coat.","我想要一件外套。",2]],
		["hat","What color hat would you like?","想要什么颜色的帽子？",["blue","A blue one, please.","请给我蓝色的。",3],["red","A red one, please.","请给我红色的。",4]],
		["coat","What color coat would you like?","想要什么颜色的外套？",["blue","A blue one, please.","请给我蓝色的。",3],["red","A red one, please.","请给我红色的。",4]],
		["blue","Try this blue one. Does it fit?","试试蓝色的。合适吗？",["happy","It fits!","正好！",5],["up","It's too small.","太小了。",6]],
		["red","Try this red one. Does it fit?","试试红色的。合适吗？",["happy","It fits!","正好！",5],["up","It's too small.","太小了。",6]],
		["happy","Would you like a bag?","需要袋子吗？",["bag","Yes, please.","好呀，谢谢。",7],["hands","No, I'll wear it.","不用，我穿着走。",8]],
		["up","Here's a bigger one. How's that?","来试试大一点的。怎么样？",["happy","Just right!","正合适！",8],["thanks","No, thank you.","不用了，谢谢。",9]],
		["bag","Here you go. Enjoy your new clothes!","拿好啦。祝你穿得开心！"],
		["happy","You look great!","你穿上真好看！"],
		["wave","That's okay. See you next time!","没关系，下次见！"]
	]],
	["care","陪在你身边",14,"thanks","bear",[
		["sad","I'm feeling sad.","我有点难过。",["ears","Do you want to talk?","你想聊聊吗？",1],["friends","Can I sit with you?","我能陪你坐坐吗？",2]],
		["teddy","I can't find my teddy bear.","我找不到玩具熊了。",["box","Let's check the toy box.","我们找找玩具箱吧。",3],["book","Let's look by the books.","去书旁边找找吧。",4]],
		["friends","Yes. Can we be quiet for a bit?","好。能安静一会儿吗？",["quiet","Of course.","当然啦。",5],["leaf","Let's watch the leaves.","我们看看树叶吧。",5]],
		["box","There he is! Thanks for helping.","他在这儿！谢谢你帮我。",["welcome","You're welcome!","不客气！",6],["happy","I'm happy to help.","我很乐意帮忙。",6]],
		["book","He's behind a book! Thank you!","他在书后面！谢谢你！",["welcome","You're welcome!","不客气！",6],["happy","I'm happy to help.","我很乐意帮忙。",6]],
		["leaf","I feel a little better.","我感觉好些了。",["hands","Would you like a hug?","你想要一个拥抱吗？",7],["book","Shall we read?","我们看书好吗？",8]],
		["teddy","Would you like to play with us?","想跟我们一起玩吗？",["friends","Yes, let's play.","好呀，一起玩吧。",9],["book","Let's read together.","我们一起看书吧。",10]],
		["hands","Yes, please. Thanks for asking.","好呀，谢谢你先问我。",["thanks","I'm here for you.","我会陪着你。",11],["friends","You're my friend.","你是我的朋友。",11]],
		["book","Yes, please. Which book?","好呀。哪本书？",["cat","The one about the cat.","讲小猫的那本。",10],["frog","The one about the frog.","讲青蛙的那本。",10]],
		["happy","We can all play together!","大家一起玩！"],
		["book","Let's turn the page together.","一起翻页吧。"],
		["thanks","I'm glad you're here.","真高兴有你在。"]
	]],
	["garden","一起种花",10,"flower","bunny",[
		["leaf","What shall we grow?","种点什么好呢？",["flower","Let's grow a flower.","我们种朵花吧。",1],["tree","Let's grow a tree.","我们种棵树吧。",2]],
		["flower","Where should we plant it?","种在哪儿好呢？",["house","By the house.","房子旁边。",3],["window","By the window.","窗户旁边。",4]],
		["tree","Where does the tree go?","把树种在哪儿？",["house","By the house.","房子旁边。",3],["sun","In the sun.","阳光下。",5]],
		["house","It's next to the house. What does it need?","种在房子边了。它需要什么？",["water","It needs water.","它需要水。",6],["sun","It needs sunshine.","它需要阳光。",7]],
		["window","I can see it from here. What does it need?","从这儿能看见它。它需要什么？",["water","It needs water.","它需要水。",6],["sun","It needs sunshine.","它需要阳光。",7]],
		["sun","It's nice and sunny. What's next?","阳光真好。接下来呢？",["water","Let's water it.","给它浇水吧。",6],["leaf","Let's give it time.","让它慢慢长吧。",7]],
		["water","It's growing! Who's coming?","它长大了！谁来了？",["bee","I see a bee!","我看见一只蜜蜂！",8],["bird","I see a bird!","我看见一只鸟！",9]],
		["leaf","A new leaf! Who's coming?","新叶子！谁来了？",["snail","I see a snail!","我看见一只蜗牛！",10],["butterfly","I see a butterfly!","我看见一只蝴蝶！",11]],
		["bee","Buzz, buzz! Welcome, Bee!","嗡嗡嗡！欢迎你，小蜜蜂！"],
		["bird","Listen! A song for our garden!","听！它给花园唱歌啦！"],
		["snail","Hello, Snail! Take your time.","你好，小蜗牛！慢慢来。"],
		["butterfly","Look at those pretty wings!","看那双漂亮的翅膀！"]
	]],
	["lost","找呀找呀",13,"ball","bear",[
		["sad","Can you help me find my ball?","能帮我找球吗？",["eyes","What color is it?","它是什么颜色的？",1],["nose","How big is it?","它有多大？",2]],
		["red","It's red. Where should we look?","是红色的。去哪里找？",["box","Look in the box.","看看箱子里。",3],["tree","Look under the tree.","看看树下。",4]],
		["ball","It's little. Where should we look?","它小小的。去哪里找？",["box","Look in the box.","看看箱子里。",3],["tree","Look under the tree.","看看树下。",4]],
		["box","There's a toy car, but no ball.","有辆玩具车，可是没有球。",["under","Look under the box.","看看箱子底下。",5],["next","Look next to the box.","看看箱子旁边。",6]],
		["tree","I see some leaves, but no ball.","我看到几片叶子，没有球。",["leaf","Look under the leaves.","看看叶子下面。",7],["basket","Look in the basket.","看看篮子里。",8]],
		["under","It's under the box! Thank you!","在箱子底下！谢谢！",["ball","Can we play?","我们能一起玩吗？",9],["welcome","You're welcome!","不客气！",10]],
		["next","It's next to the box! Thank you!","在箱子旁边！谢谢！",["ball","Can we play?","我们能一起玩吗？",9],["welcome","You're welcome!","不客气！",10]],
		["leaf","It's under the leaves! Thank you!","在叶子下面！谢谢！",["ball","Can we play?","我们能一起玩吗？",9],["welcome","You're welcome!","不客气！",10]],
		["basket","It's in the basket! Thank you!","在篮子里！谢谢！",["ball","Can we play?","我们能一起玩吗？",9],["welcome","You're welcome!","不客气！",10]],
		["ball","Yes! Catch the ball!","好呀！接球！"],
		["happy","You're a good friend.","你真是个好朋友。"]
	]],
	["sleep","睡前小屋",18,"moon","bunny",[
		["moon","It's bedtime. Are you ready?","该睡觉了。准备好了吗？",["sleepy","I'm sleepy.","我困啦。",1],["water","I'd like some water.","我想喝点水。",2]],
		["sleepy","What helps you sleep?","什么能陪你入睡？",["teddy","My teddy bear.","我的玩具熊。",3],["book","A story, please.","给我讲个故事吧。",4]],
		["water","Here's your water. Anything else?","水给你。还想要什么吗？",["teddy","My teddy bear.","我的玩具熊。",3],["book","A story, please.","给我讲个故事吧。",4]],
		["teddy","Where should Teddy sleep?","玩具熊睡哪儿？",["next","Next to me.","睡我旁边。",5],["basket","In his basket.","睡在他的小篮子里。",6]],
		["book","Who is in our story?","谁在我们的故事里？",["rabbit","A little rabbit.","一只小兔子。",7],["bird","A little bird.","一只小鸟。",8]],
		["next","Teddy is next to you. Good night!","玩具熊在你旁边。晚安！",["moon","Good night, Bear.","晚安，小熊。",9],["wave","See you tomorrow!","明天见！",10]],
		["basket","He's asleep in his basket. Good night!","他在篮子里睡着啦。晚安！",["moon","Good night, Bear.","晚安，小熊。",9],["wave","See you tomorrow!","明天见！",10]],
		["rabbit","The little rabbit curled up and yawned.","小兔子蜷起身，打了个哈欠。",["sleepy","I'm sleepy, too.","我也困了。",9],["moon","Good night, little rabbit.","晚安，小兔子。",9]],
		["bird","The little bird went home to its nest.","小鸟回到了自己的小窝。",["sleepy","I'm sleepy, too.","我也困了。",9],["moon","Good night, little bird.","晚安，小鸟。",9]],
		["moon","Sweet dreams, Bunny.","做个好梦，小兔。"],
		["sun","See you in the morning!","早上见！"]
	]],
	["paint","一起画一幅",4,"flower","bear",[
		["book","Let's draw something together.","我们一起画张画吧。",["flower","Let's draw a flower.","画朵花吧。",1],["bird","Let's draw a bird.","画只鸟吧。",2]],
		["flower","What color would you like for the petals?","花瓣想涂什么颜色？",["pink","Pink, please.","粉色吧。",3],["purple","Purple, please.","紫色吧。",4]],
		["bird","What color would you like for the wings?","翅膀想涂什么颜色？",["yellow","Yellow, please.","黄色吧。",5],["blue","Blue, please.","蓝色吧。",6]],
		["pink","I like pink. What else?","我喜欢粉色。还画什么？",["sun","Add the sun.","添个太阳。",7],["bee","Add a bee.","添只蜜蜂。",8]],
		["purple","I like purple. What else?","我喜欢紫色。还画什么？",["sun","Add the sun.","添个太阳。",7],["bee","Add a bee.","添只蜜蜂。",8]],
		["yellow","Yellow wings! What else?","黄色的翅膀！还画什么？",["sun","Add the sun.","添个太阳。",7],["tree","Add a tree.","添棵树。",9]],
		["blue","Blue wings! What else?","蓝色的翅膀！还画什么？",["sun","Add the sun.","添个太阳。",7],["tree","Add a tree.","添棵树。",9]],
		["sun","It's a sunny day! Where shall we hang our picture?","晴朗的一天！我们把画挂在哪儿呢？",["house","At home.","挂在家里。",10],["door","On the door.","挂在门上。",11]],
		["bee","The bee loves it! Where shall we hang our picture?","蜜蜂喜欢这幅画！我们把画挂在哪儿呢？",["house","At home.","挂在家里。",10],["door","On the door.","挂在门上。",11]],
		["tree","The bird has a home! Where shall we hang our picture?","小鸟有家了！我们把画挂在哪儿呢？",["house","At home.","挂在家里。",10],["door","On the door.","挂在门上。",11]],
		["house","Our picture makes our home so bright!","我们的画让家里亮堂堂！"],
		["door","Now all our friends can see it!","这下朋友们都能看到了！"]
	]],
	["station","车站买票",12,"train","bunny",[
		["ticket","Where would you like to go?","你想去哪儿？",["shell","To the beach, please.","我想去海边。",1],["flower","To the garden, please.","我想去花园。",2]],
		["shell","The beach! Would you like to take the train?","去海边！想坐火车吗？",["train","Yes, the train, please.","好呀，我想坐火车。",3],["bus","Can we take the bus?","我们可以坐公交车吗？",4]],
		["flower","The garden! Would you like to take the bus?","去花园！想坐公交车吗？",["bus","Yes, the bus, please.","好呀，我想坐公交车。",4],["train","Can we take the train?","我们可以坐火车吗？",3]],
		["train","Sure. How many train tickets?","当然。要几张火车票？",["two","Two tickets, please.","请给我两张票。",5],["three","Three tickets, please.","请给我三张票。",6]],
		["bus","Sure. How many bus tickets?","当然。要几张公交车票？",["two","Two tickets, please.","请给我两张票。",5],["three","Three tickets, please.","请给我三张票。",6]],
		["two","Here are two tickets. What else do you need?","两张票给你。还需要什么？",["map","A map, please.","请给我一张地图。",7],["clock","What time do we leave?","我们几点出发？",8]],
		["three","Here are three tickets. What else do you need?","三张票给你。还需要什么？",["map","A map, please.","请给我一张地图。",7],["clock","What time do we leave?","我们几点出发？",8]],
		["map","Here's a map. You're all set!","给你地图。都准备好啦！",["thanks","Thank you for your help.","谢谢你的帮助。",9],["wave","Thanks! Goodbye!","谢谢！再见！",10]],
		["clock","We leave at three o'clock.","我们三点出发。",["clock","Three o'clock. Thank you!","三点。谢谢！",9],["book","Let's read while we wait.","我们边等边看书吧。",11]],
		["train","You're welcome. Have a nice trip!","不客气，旅途愉快！"],
		["wave","Goodbye! Enjoy your trip!","再见！一路开心！"],
		["book","Good idea! Let's read together.","好主意！我们一起看吧。"]
	]],
	["directions","帮忙指路",15,"map","bear",[
		["map","Excuse me. Where's the park?","打扰一下，公园在哪儿？",["left","Turn left at the tree.","在树旁左转。",1],["right","Turn right at the house.","在房子旁右转。",2]],
		["tree","Left at the tree. Then what?","在树旁左转。接着呢？",["flower","Go past the flowers.","走过花丛。",3],["bridge","Go over the bridge.","走过小桥。",4]],
		["house","Right at the house. Then what?","在房子旁右转。接着呢？",["bridge","Go over the bridge.","走过小桥。",4],["shop","Go past the shop.","走过商店。",5]],
		["flower","I see the flowers. Is the park straight ahead?","看见花丛啦。公园就在正前方吗？",["up","Yes, straight ahead.","对，就在正前方。",6],["friends","I'll show you the way.","我带你过去。",7]],
		["bridge","I'm on the bridge. Is it far?","我在桥上。还远吗？",["up","No, it's straight ahead.","不远，就在正前方。",6],["friends","It's close. Follow me.","很近，跟我走。",7]],
		["shop","Here's the shop. Where's the park?","商店在这儿。公园在哪儿呢？",["up","Right ahead of you.","就在你正前方。",6],["friends","Come with me.","跟我走吧。",7]],
		["map","I see two gates. Which one?","我看见两个入口。进哪一个？",["red","The red gate, please.","请走红色的门。",8],["blue","Take the blue gate.","从蓝色的门进去。",9]],
		["friends","Thank you! Where should we go first?","谢谢！我们先去哪儿？",["tree","Let's sit by the tree.","我们去树旁坐坐。",10],["ball","Let's play ball.","我们去玩球吧。",11]],
		["red","The red gate! I found the park!","红色的门！找到公园啦！"],
		["blue","The blue gate! Here I am!","蓝色的门！我到啦！"],
		["tree","What a lovely shady spot!","这里真凉快！"],
		["ball","We made it! Catch the ball!","我们到了！接球！"]
	]],
	["rain","野餐遇到雨",9,"umbrella","bunny",[
		["rainy","Oh no! It's raining. What should we do?","糟啦！下雨了。我们怎么办？",["house","Let's go inside.","我们进屋吧。",1],["umbrella","Let's use my umbrella.","用我的伞吧。",2]],
		["house","Can we still have a picnic?","我们还能野餐吗？",["window","Yes, by the window.","可以，在窗户旁。",3],["table","Let's sit at the table.","我们坐到桌边吧。",4]],
		["umbrella","Can we both fit?","我们俩都能躲在伞下吗？",["friends","Yes, stand next to me.","能，站我旁边。",5],["house","Let's find a dry spot.","我们找个不淋雨的地方。",4]],
		["window","I can see the rain! What shall we eat?","我能看到雨！我们吃什么？",["bread","Bread and jam.","面包和果酱。",6],["fruit","Let's share some fruit.","我们分着吃水果吧。",7]],
		["table","It's dry here. What shall we eat?","这里淋不到雨。吃什么呢？",["bread","Bread and jam.","面包和果酱。",6],["fruit","Let's share some fruit.","我们分着吃水果吧。",7]],
		["friends","We're dry! What's in the basket?","淋不到啦！篮子里有什么？",["bread","Bread and jam.","面包和果酱。",6],["fruit","Some fruit for us.","给我们的水果。",7]],
		["jam","Yum! The sun is coming out. Shall we go?","真好吃！太阳出来了，走吗？",["rainbow","Let's look for a rainbow!","我们去找彩虹吧！",8],["basket","Let's pack up first.","先把东西收好。",9]],
		["fruit","I love fruit! The rain has stopped.","我爱吃水果！雨停了。",["rainbow","Let's look for a rainbow!","我们去找彩虹吧！",8],["basket","Let's pack up first.","先把东西收好。",9]],
		["rainbow","There it is! A rainbow after lunch!","彩虹在那儿！午餐后的彩虹！"],
		["basket","Everything is back in the basket!","东西都收回篮子里啦！"]
	]],
	["market","水果摊开张",3,"basket","bear",[
		["basket","Hello! Do you have any fruit?","你好！有水果吗？",["apple","Yes, we have apples.","有，我们有苹果。",1],["banana","Yes, we have bananas.","有，我们有香蕉。",2]],
		["apple","I'd like two apples. How much?","我要两个苹果。多少钱？",["two","Two coins, please.","请给我两枚硬币。",3],["three","Three coins, please.","请给我三枚硬币。",4]],
		["banana","I'd like two bananas. How much?","我要两根香蕉。多少钱？",["two","Two coins, please.","请给我两枚硬币。",3],["three","Three coins, please.","请给我三枚硬币。",4]],
		["coin","Here are two coins. Can I have a bag?","给你两枚硬币。能给我个袋子吗？",["bag","Of course. Here you are.","当然，给你。",5],["basket","How about a basket?","篮子怎么样？",6]],
		["coin","Here are three coins. Can I have a bag?","给你三枚硬币。能给我个袋子吗？",["bag","Of course. Here you are.","当然，给你。",5],["basket","How about a basket?","篮子怎么样？",6]],
		["bag","Thanks! Is that everything?","谢谢！就这些了吗？",["wave","Yes. Have a nice day!","对，祝你今天开心！",7],["strawberry","A strawberry for you, too!","还送你一颗草莓！",8]],
		["basket","A basket sounds great. Thank you!","篮子好呀。谢谢！",["wave","You're welcome. Come again!","不客气，欢迎再来！",7],["strawberry","Have a strawberry, too!","再吃颗草莓吧！",8]],
		["wave","Thanks! See you next time!","谢谢！下次见！"],
		["strawberry","What a lovely surprise! Thank you!","真是个小惊喜！谢谢！"]
	]],
	["call","打电话约朋友",1,"phone","bunny",[
		["phone","Hello, it's Bear. Is that Bunny?","喂，我是小熊。是小兔吗？",["hello","Yes, it's me!","对，是我！",1],["wave","Hi, Bear! How are you?","嗨，小熊！你好吗？",2]],
		["phone","Can we play today?","今天能一起玩吗？",["sun","Yes, this afternoon.","能，今天下午吧。",3],["clock","How about tomorrow?","明天怎么样？",4]],
		["happy","I'm great! Can we play today?","我很好！今天能一起玩吗？",["sun","Yes, this afternoon.","能，今天下午吧。",3],["clock","How about tomorrow?","明天怎么样？",4]],
		["sun","This afternoon is good. Where shall we meet?","今天下午好呀。在哪儿见？",["tree","At the park.","在公园。",5],["house","At my house.","在我家。",6]],
		["clock","Tomorrow works for me. Where shall we meet?","明天我有空。在哪儿见？",["tree","At the park.","在公园。",5],["house","At my house.","在我家。",6]],
		["tree","What should I bring to the park?","我带什么去公园？",["ball","Bring your ball, please.","请带上你的球。",7],["kite","Please bring your kite.","请带上你的风筝。",8]],
		["house","What should I bring to your house?","我带什么去你家？",["book","Bring a book, please.","请带上一本书。",9],["doll","Please bring your doll.","请带上你的玩偶。",10]],
		["ball","I'll bring my ball. See you at the park!","我会带上球。公园见！"],
		["kite","I'll bring my kite. I hope it's windy!","我带上风筝。希望有风！"],
		["book","I'll bring my favorite book. See you!","我带最喜欢的书去。再见！"],
		["doll","My doll and I will be there!","我会带着玩偶去！"]
	]],
	["concert","小镇音乐会",5,"violin","bear",[
		["friends","Can we put on a show together?","我们一起表演好吗？",["drum","Yes! I'll play the drum.","好呀！我来敲鼓。",1],["violin","Yes! I'll play the violin.","好呀！我来拉小提琴。",2]],
		["drum","Great! What can I do?","太好了！那我做什么？",["clap","You can clap along.","你可以跟着拍手。",3],["jump","You can dance!","你可以跳舞！",4]],
		["violin","I love the violin! What can I do?","我喜欢小提琴！那我做什么？",["clap","Clap along with me.","和我一起拍手吧。",3],["turn","Please dance with me.","和我一起跳舞吧。",4]],
		["clap","Shall we clap fast or slowly?","我们拍得快一点还是慢一点？",["run","Let's start fast!","我们先快一点！",5],["snail","Let's start slowly.","我们先慢一点。",6]],
		["turn","Shall we dance fast or slowly?","我们跳得快一点还是慢一点？",["run","Let's start fast!","我们先快一点！",5],["snail","Let's start slowly.","我们先慢一点。",6]],
		["run","That was fast! Are you ready to finish?","真快！准备结束了吗？",["stop","Let's stop together.","我们一起停下来。",7],["clap","One more time, please!","请再来一次！",8]],
		["snail","Nice and slow! Are you ready to finish?","慢慢来真好！准备结束了吗？",["stop","Let's stop together.","我们一起停下来。",7],["clap","One more time, please!","请再来一次！",8]],
		["stop","What should we say to our friends?","我们要对朋友们说什么？",["thanks","Thank you for coming!","谢谢你们来！",9],["wave","See you next time!","下次见！",10]],
		["clap","What a show! Can you hear them?","表演真棒！听见大家的声音了吗？",["ears","Yes, they're clapping!","听到了，大家在鼓掌！",9],["thanks","Let's say thank you!","我们去说谢谢吧！",9]],
		["thanks","Thank you, everyone! We did it!","谢谢大家！我们做到了！"],
		["wave","See you at our next show!","下次演出见！"]
	]],
]

static func role(scene:Array,answer:bool) -> String:
	if answer:return scene[4]
	return "bunny" if scene[4]=="bear" else "bear"

static func line_key(scene:Array,text:String,answer:bool) -> String:
	return role(scene,answer)+"|"+text

static func lines() -> Dictionary:
	var entries:={}
	for scene in SCENES:
		for node in scene[5]:
			entries[line_key(scene,node[1],false)]=node[2]
			for option in node.slice(3):
				entries[line_key(scene,option[1],true)]=option[2]
	return entries

static func voices() -> Array:
	return GUIDE.values()+lines().keys()
