extends RefCounted
## 每个故事由一次求助、一个起手动作、三条可替换的线索链、收尾动作和一句回应组成。
## 物件按小镇四面依次排为 0–2、3–5、6–8、9–11。每一面的三个物件从左到右。
## 动作行依次为动词、物件、参数、角色配音键和中文释义，线索链开头为本次可带回的藏品。
const Core:=preload("res://english/lexicon.gd")
const Home:=preload("res://english/dollhouse/script.gd")
const GUIDE:={
	"start":"小侦探，听听谁需要帮助。左右滑动小镇，就能看到另一面。",
	"turn":"线索在另一面。左右滑一滑，或者点小箭头。",
	"inspect":"轻点物件试试，按住不放还能听单词。",
	"open":"这里能藏东西。轻轻向上拉，或者点一下。",
	"sweep":"左右擦一擦，也可以轻点一下。",
	"twist":"用小手转一转，也可以点一下。",
	"lift":"用手指往上推一推，或者点一下。",
	"pull":"用手指往下拉一拉，或者点一下。",
	"beat":"跟着小圆点，慢慢数着点。",
	"join":"把这两样东西放在一起。可以拖过去，也可以分两次点。",
	"take":"点一下物件，就能装进侦探包。",
	"give":"把包里的东西送过去。直接点要送到的地方也可以。",
	"again":"这次有一条不一样的线索。听听看！",
	"album":"这是你的藏品柜。点一点，听听你都发现了什么。",
	"finish":"找到宝物啦！还可以再去找一条新线索。",
}

const TRIPS:=[
	["hello","藏起来的邀请函","door bunny bell cat basket ball bird nest leaf dog box kite",
		["bunny|Good morning! Who sent me a letter?","早上好！谁给我寄了信呀？"],
		["ring",2,1,"bear|Hello, Bunny! Ring the little bell.","你好，小兔！摇摇那只小铃铛。"],
		[
			["cat",
				["wave",3,0,"bunny|Meow! Let's say hello to the cat.","喵！我们和小猫打个招呼吧。"],
				["open",4,"letter","bear|The cat is looking in the basket.","小猫正往篮子里看呢。"],
				["take",4,0,"bunny|A letter! May I have it, please?","一封信！请帮我拿起来，好吗？"]],
			["bird",
				["wave",6,0,"bunny|Tweet, tweet! Good morning, little bird!","啾啾！早上好，小鸟！"],
				["open",7,"letter","bear|Look inside the bird's nest.","看看鸟窝里面。"],
				["take",7,0,"bunny|There's my letter! Please pick it up.","我的信在那儿！请帮我拿起来。"]],
			["dog",
				["wave",9,0,"bunny|Woof! Hello there, little dog!","汪！你好呀，小狗！"],
				["open",10,"letter","bear|What's in the box by the dog?","小狗旁边的盒子里是什么？"],
				["take",10,0,"bunny|It's a letter for me! Let's take it.","是给我的信！我们带上它吧。"]]
		],
		["give",0,"meet","bear|Slide the letter under the door, please.","请把信从门底下塞进去。"],
		["bunny|Thank you, Bear! I'd love to come!","谢谢小熊！我很想来做客！"]
	],
	["pets","牧场点名啦","compass bunny bell tree nest rabbit rock fish pond log lily frog",
		["bear|It's time to play. Where are our friends?","该玩啦。朋友们都在哪儿呀？"],
		["spin",0,0,"bunny|Let's turn the compass and find out.","转转指南针，一起去找吧。"],
		[
			["nest",
				["sweep",3,"bird","bear|I hear a little bird in the tree.","我听见树上有小鸟的声音。"],
				["pair",3,4,"bunny|Can it fly back to its nest?","它能飞回鸟窝吗？"],
				["hop",5,0,"bear|There's a rabbit nearby. Hop, hop!","旁边还有只小兔子。跳呀跳！"]],
			["fish",
				["sweep",6,"shell","bear|Look under the rock by the pond.","看看池塘边的石头下面。"],
				["pair",7,8,"bunny|The little fish wants to swim.","小鱼想回池塘游泳啦。"],
				["tap",6,0,"bear|And what's that shiny shell?","那枚亮晶晶的贝壳呢？"]],
			["frog",
				["sweep",9,"leaf","bear|Something green is hiding by the log.","木头旁藏着一个绿绿的小家伙。"],
				["pair",11,10,"bunny|Help the frog jump onto the lily pad.","帮小青蛙跳上睡莲叶吧。"],
				["tap",10,0,"bear|There it is! Can it jump again?","在这儿呢！它还能再跳一下吗？"]]
		],
		["ring",2,1,"bunny|Ring the bell. Let's call everyone!","摇摇铃铛，叫大家一起来！"],
		["bear|Now we can all play together!","现在我们可以一起玩啦！"]
	],
	["fruit","会摇摆的果秤","scale bear crate apple banana pear orange strawberry grapes chick tree leaf",
		["bear|My fruit stand is almost ready!","我的水果摊快准备好啦！"],
		["open",2,"hamper","bunny|Can you lift that wooden crate?","能帮忙抬起那个木箱吗？"],
		[
			["banana",
				["take",4,0,"bear|I need a long, yellow banana.","我需要一根长长的黄香蕉。"],
				["give",0,"weigh","bunny|Let's weigh the banana.","把香蕉放到秤上称一称。"],
				["take",7,0,"bear|A little red strawberry, please.","还要一颗小小的红草莓。"]],
			["grapes",
				["take",8,0,"bear|Could you find a bunch of grapes?","可以帮忙找一串葡萄吗？"],
				["give",0,"weigh","bunny|Put the grapes on the scale.","把葡萄放在秤上。"],
				["take",5,0,"bear|Now I need a green pear.","现在我还需要一个绿梨。"]],
			["apple",
				["take",3,0,"bear|I'd like a shiny red apple.","我想要一个亮亮的红苹果。"],
				["give",0,"weigh","bunny|How heavy is it? Try the scale.","它有多重呢？试试那台秤。"],
				["take",6,0,"bear|Can you find an orange, too?","还能找到一个橙子吗？"]]
		],
		["give",2,"fill","bunny|Put this one in the picnic basket.","把这个放进野餐篮。"],
		["bear|Perfect! One for you and one for me.","正好！你一个，我一个。"]
	],
	["colors","花园里的颜色谜语","wheel bunny palette red blue yellow white green pink purple_flower green_flower pink_flower",
		["bunny|My garden needs a splash of color!","我的花园还缺一点颜色！"],
		["spin",0,0,"bear|Give the color wheel a spin.","给彩色转盘转个圈吧。"],
		[
			["purple_flower",
				["tint",3,0,"bunny|Let's start with red paint.","先来一点红色颜料。"],
				["tint",4,"purple","bear|What happens if we add blue?","再添一点蓝色会怎样？"],
				["take",9,0,"bunny|Purple! Can you find a purple flower?","紫色！你能找朵紫色的花吗？"]],
			["green_flower",
				["tint",4,0,"bunny|A little blue paint, please.","请来一点蓝色颜料。"],
				["tint",5,"green","bear|Now mix in a little yellow.","再混入一点黄色。"],
				["take",10,0,"bunny|We've made green! Find a green flower.","调出绿色啦！找朵绿色的花吧。"]],
			["pink_flower",
				["tint",3,0,"bunny|Could we try red first?","我们可以先试试红色吗？"],
				["tint",6,"pink","bear|Let's mix it with white paint.","我们把它和白色颜料混在一起。"],
				["take",11,0,"bunny|Look, it's pink! A pink flower, please.","看，是粉色！请给我一朵粉色的花。"]]
		],
		["give",1,"present","bear|Take the flower to Bunny.","把花送给小兔。"],
		["bunny|It's just the color I wanted!","这正是我想要的颜色！"]
	],
	["toys","玩具游行不见了","drum bear flag ball ramp car kite spool doll teddy cart block",
		["bear|It's parade day! Why is it so quiet?","今天有游行呀！怎么这么安静？"],
		["beat",0,2,"bunny|Can you play two beats on the drum?","能在鼓上敲两下吗？"],
		[
			["car",
				["hop",3,0,"bear|There's our ball! Make it bounce.","球在这儿！让它弹一弹吧。"],
				["pair",5,4,"bunny|Put the little car on the ramp.","把小汽车推上斜坡。"],
				["go",4,0,"bear|Ready? Give the car a push!","准备好了吗？推小汽车一把！"]],
			["kite",
				["spin",7,0,"bear|Look! Can you turn that spool?","看！你能转转那个线轴吗？"],
				["up",6,0,"bunny|Up, up! Fly the kite!","飞高点！放风筝喽！"],
				["wave",8,0,"bear|The doll is waving. Wave back!","玩偶在挥手。也向她挥挥手吧！"]],
			["teddy",
				["clear",11,0,"bear|Can you move that block out of the way?","能把挡路的积木挪开吗？"],
				["pair",9,10,"bunny|Can Teddy ride in the cart?","能让玩具熊坐进小推车吗？"],
				["go",10,0,"bear|Give the cart a little push.","把小推车轻轻推一下。"]]
		],
		["up",2,0,"bunny|Raise the flag! Here they come!","升起旗子！它们来啦！"],
		["bear|Hooray! Our toy parade is back!","太棒啦！玩具游行又开始啦！"]
	],
	["cafe","没带齐的野餐","bunny hamper bear milk cup cake juice cup bread water cup egg",
		["bunny|Did we pack a drink and a snack?","我们带了饮料和点心吗？"],
		["open",1,"basket","bear|Let's open our picnic basket.","打开野餐篮看看吧。"],
		[
			["cake",
				["pour",3,4,"bunny|It's empty! Pour some milk, please.","篮子空空的！请倒一杯牛奶。"],
				["take",4,0,"bear|Let's take the cup of milk.","我们带上这杯牛奶。"],
				["take",5,0,"bunny|How about some cake, too?","再拿点蛋糕怎么样？"]],
			["bread",
				["pour",6,7,"bunny|We're out of juice. Can you pour some?","我们没果汁了。帮忙倒一点好吗？"],
				["take",7,0,"bear|Take the cup of juice with you.","带上那杯果汁吧。"],
				["take",8,0,"bunny|Let's get some bread to go with it.","再拿点面包来配果汁吧。"]],
			["egg",
				["pour",9,10,"bunny|I'm thirsty. A cup of water, please.","我渴了。请倒一杯水。"],
				["take",10,0,"bear|Let's bring the water along.","我们把这杯水带上吧。"],
				["take",11,0,"bunny|Can we bring an egg for lunch?","午餐可以再带一个鸡蛋吗？"]]
		],
		["give",1,"picnic","bear|Pack them both in our basket.","把两样东西都放进野餐篮。"],
		["bunny|A drink and a snack. Now we're ready!","一杯饮料，一份点心。这下准备好啦！"]
	],
	["body","机器人少了什么","lever robot bunny ears nose eyes hands feet mouth bell flower star",
		["bear|Our robot needs a little help.","我们的机器人需要一点帮助。"],
		["tap",1,0,"bunny|Hello, Robot! What's missing?","你好，机器人！你少了什么呀？"],
		[
			["bell",
				["ring",9,1,"bear|Ring the bell. Can it hear us?","摇摇铃铛。它能听到我们吗？"],
				["take",3,0,"bunny|Oh! It needs two ears.","噢！它需要两只耳朵。"],
				["give",1,"repair","bear|Put the ears on the robot.","给机器人装上耳朵。"]],
			["flower",
				["tap",10,0,"bear|Can it smell that flower?","它能闻到那朵花吗？"],
				["take",4,0,"bunny|It needs a nose to smell!","它要有鼻子才能闻到！"],
				["give",1,"repair","bear|Let's give the robot a nose.","我们给机器人装上鼻子。"]],
			["star",
				["tap",11,0,"bear|Look at that star! Can it see it?","看那颗星星！它能看见吗？"],
				["take",5,0,"bunny|It needs eyes to see the star.","它要有眼睛才能看见星星。"],
				["give",1,"repair","bear|Put the robot's eyes back.","把眼睛装回机器人脸上。"]]
		],
		["down",0,0,"bunny|Pull the lever. Is it working?","拉下开关。它好了吗？"],
		["bear|Look at that smile! We did it!","看看它的笑容！我们成功啦！"]
	],
	["clothes","雪人的风中衣橱","sled snowman bear umbrella shirt boots tree shoes socks box hat scarf",
		["bunny|Oh, no! The wind blew everything away!","哎呀！风把东西都吹跑啦！"],
		["wave",1,0,"bear|Let's ask the snowman what he lost.","我们问问雪人丢了什么。"],
		[
			["cap",
				["open",3,"cap","bunny|Look under the umbrella.","看看雨伞下面。"],
				["take",3,0,"bear|There it is! A little blue hat!","找到啦！一顶小蓝帽！"],
				["give",1,"wear","bunny|Can you put the hat on his head?","帮他把帽子戴到头上好吗？"]],
			["red_scarf",
				["sweep",6,"red_scarf","bunny|I see something red in the tree!","我看见树上有个红红的东西！"],
				["take",6,0,"bear|That's his scarf! Let's get it.","是他的围巾！我们取下来吧。"],
				["give",1,"wear","bunny|Wrap the scarf around his neck.","把围巾围在他的脖子上。"]],
			["coat",
				["open",9,"coat","bunny|What's hiding in that box?","盒子里藏着什么？"],
				["take",9,0,"bear|A warm coat! Let's take it.","一件暖和的外套！带上它吧。"],
				["give",1,"wear","bunny|Help him put on his coat.","帮雪人穿好外套。"]]
		],
		["go",0,0,"bear|Give the sled a push. Off we go!","推一下雪橇，我们出发啦！"],
		["bunny|Warm and snug, even in the snow!","就算在雪地里也暖和又舒服！"]
	],
	["weather","彩虹躲在哪儿","wheel bunny mist kite cloud leaf umbrella rain boots snowman snow sun",
		["bear|The sky is gray. Where's the rainbow?","天空灰蒙蒙的。彩虹去哪儿了？"],
		["spin",0,0,"bunny|Spin the weather wheel.","转一转天气转盘吧。"],
		[
			["cloud",
				["up",3,0,"bear|It's windy. Look at the kite go!","刮风啦。看风筝飞起来了！"],
				["sweep",4,"rain","bunny|That cloud is full of rain. Shake it!","那朵云里满是雨水。摇一摇！"],
				["up",11,0,"bear|Here comes the sun. Pull it up!","太阳出来啦。把它拉高一点！"]],
			["umbrella",
				["up",6,0,"bear|It's raining. Let's open the umbrella.","下雨啦。撑起雨伞吧。"],
				["beat",7,3,"bunny|Three little raindrops. Tap, tap, tap!","三颗小雨滴。点、点、点！"],
				["up",11,0,"bear|Is that the sun? Help it rise.","是太阳吗？帮它升起来。"]],
			["snow",
				["wave",9,0,"bear|It's snowy. Hello, snowman!","下雪啦。你好，雪人！"],
				["sweep",10,"rain","bunny|Watch the snow melt into raindrops.","看看雪花怎么化成雨滴。"],
				["up",11,0,"bear|Now it's sunny! Up goes the sun.","现在放晴啦！太阳升起来了。"]]
		],
		["sweep",2,"rainbow","bunny|Brush the mist away. What's there?","擦去薄雾。那儿有什么？"],
		["bear|There's our rainbow! All those colors!","是我们的彩虹！好多颜色呀！"]
	],
	["garden","露珠亮晶晶","bunny shell can bee flower leaf snail rock mushroom butterfly vine tree",
		["bunny|Something sparkled in the garden!","花园里有个东西在闪闪发光！"],
		["sweep",2,0,"bear|Shake the watering can. Is it in there?","摇摇水壶。它在里面吗？"],
		[
			["bee",
				["tap",3,0,"bunny|Not there. Let's follow that bee.","不在那儿。跟着那只蜜蜂吧。"],
				["open",4,"drop","bear|Look under the flower.","看看花朵下面。"],
				["take",4,0,"bunny|A drop of water! Catch it!","一滴水！接住它！"]],
			["snail",
				["tap",6,0,"bunny|I see a snail. Where is it going?","我看见一只蜗牛。它要去哪儿？"],
				["open",7,"drop","bear|It stopped by a rock. Lift the rock.","它停在石头旁边。抬起石头看看。"],
				["take",7,0,"bunny|A tiny drop! Can you pick it up?","一颗小水珠！你能把它捧起来吗？"]],
			["butterfly",
				["tap",9,0,"bunny|That butterfly is showing us the way.","那只蝴蝶在给我们带路呢。"],
				["sweep",10,"drop","bear|Move the leaves on the vine.","拨开藤上的叶子吧。"],
				["take",10,0,"bunny|What a shiny drop! Let's take it.","一颗闪亮的水珠！带上它吧。"]]
		],
		["give",1,"pearl","bear|Let it roll into the shell.","让水珠滚进贝壳吧。"],
		["bunny|It shines like a little pearl!","它像一颗小珍珠一样闪亮！"]
	],
	["beach","贝壳城堡的旗子","castle bear flag pink_shell blue_shell yellow_shell star boat shell shovel bucket crab",
		["bear|Our sandcastle needs some shells.","我们的沙堡还需要一些贝壳。"],
		["take",10,0,"bunny|Let's take the bucket to the beach.","带上小桶去海边吧。"],
		[
			["pink_shell",
				["tap",3,0,"bear|Can you spot the pink shell?","你能找到那枚粉色贝壳吗？"],
				["beat",3,3,"bunny|Tap it three times. One, two, three!","点它三下。一、二、三！"],
				["give",0,"shells","bear|Three shells for the castle, please.","请把三枚贝壳送到沙堡。"]],
			["blue_shell",
				["tap",4,0,"bear|Let's try the blue shell.","试试那枚蓝色贝壳吧。"],
				["beat",4,4,"bunny|Four taps! One, two, three, four!","点四下！一、二、三、四！"],
				["give",0,"shells","bear|Let's put four shells on the castle.","把四枚贝壳装饰在沙堡上吧。"]],
			["yellow_shell",
				["tap",5,0,"bear|Look for a yellow shell.","找一枚黄色贝壳。"],
				["beat",5,5,"bunny|Five taps! One, two, three, four, five!","点五下！一、二、三、四、五！"],
				["give",0,"shells","bear|All five shells go on the castle.","五枚贝壳都放到沙堡上。"]]
		],
		["up",2,0,"bunny|Now we can raise our little flag.","现在可以升起小旗子啦。"],
		["bear|A castle fit for a little crab!","这是给小螃蟹住的城堡呀！"]
	],
	["travel","一封会旅行的信","mailbox bunny compass bus train truck boat plane rocket gate kite bell",
		["bunny|My letter has a long way to go.","我的信要去很远的地方。"],
		["post",0,"letter","bear|Let's get it out of the mailbox.","把信从信箱里取出来吧。"],
		[
			["boat",
				["ride",5,0,"bunny|First, the truck can take it to the river.","先请卡车送它去河边。"],
				["ride",6,0,"bear|Now it needs a boat to cross the river.","接着要坐小船过河。"],
				["give",9,"post","bunny|It's across! Deliver it to the gate.","过河啦！把信送到大门口。"]],
			["plane",
				["ride",3,0,"bunny|Let's send it to the airport by bus.","让它坐公交车去机场吧。"],
				["ride",7,0,"bear|The plane can fly over the mountains.","飞机可以飞过高山。"],
				["give",9,"post","bunny|It landed! Leave it at the gate.","降落啦！把信放在大门口。"]],
			["rocket",
				["ride",4,0,"bunny|Can the train take it to the rocket?","可以坐火车把信送到火箭那儿吗？"],
				["ride",8,0,"bear|All aboard the rocket! Three, two, one!","坐上火箭！三、二、一！"],
				["give",9,"post","bunny|A gate on the moon! Take it there.","月亮上有座大门！把信送到那儿。"]]
		],
		["beat",9,2,"bunny|Knock twice. Who lives here?","敲两下门。谁住在这儿呀？"],
		["bear|It's me! A letter from my best friend!","是我！是好朋友写给我的信！"]
	],
	["home","弹跳球捉迷藏","button bunny crate clock ball_in book drum ball_on lamp basket ball_under teddy",
		["bunny|Our bouncy ball is hiding again!","我们的弹跳球又藏起来啦！"],
		["tap",3,0,"bear|Start the clock. Let's play!","启动小闹钟，开始玩吧！"],
		[
			["box",
				["open",4,"ball","bunny|Is the ball in the little box?","球在小盒子里面吗？"],
				["take",4,0,"bear|It is! Take it out of the box.","在里面！把球从盒子里拿出来。"],
				["give",2,"ball","bunny|Put it in the big wooden crate.","把球放进大木箱里。"]],
			["chair",
				["hop",7,"ball","bunny|What's on the chair?","椅子上面有什么？"],
				["take",7,0,"bear|The ball! Can you pick it up?","是小球！你能拿起它吗？"],
				["give",2,"ball","bunny|Now put the ball in the big crate.","现在把球放进大木箱。"]],
			["teddy",
				["open",10,"ball","bunny|Look under the table next to Teddy.","看看玩具熊旁边的桌子下面。"],
				["take",10,0,"bear|There it is! Let's take the ball.","找到了！把球拿起来吧。"],
				["give",2,"ball","bunny|Can it hide in the big wooden crate?","它可以藏进大木箱里吗？"]]
		],
		["down",0,0,"bear|Push the button down. Up it goes!","按下按钮。它要弹起来啦！"],
		["bunny|Up and down! What a bouncy ball!","上上下下！好会弹的小球！"]
	],
	["feelings","让小熊笑起来","bear bunny heart lunchbox apple plate closet coat hat blanket book bed",
		["bunny|Bear looks sad. What's wrong?","小熊看起来有点难过。他怎么了？"],
		["tap",0,0,"bear|Could you sit with me for a minute?","你能过来陪我一会儿吗？"],
		[
			["bread",
				["open",3,"bread","bear|I'm hungry. What's in my lunch box?","我饿了。我的饭盒里有什么呢？"],
				["take",3,0,"bunny|Some bread! Let's take a piece.","面包！我们拿一片吧。"],
				["give",0,"care","bear|May I have that bread, please?","请把那片面包给我好吗？"]],
			["red_scarf",
				["open",6,"red_scarf","bear|I'm cold. Could you open the closet?","我有点冷。能打开衣柜吗？"],
				["take",6,0,"bunny|A soft scarf will keep you warm.","软软的围巾能让你暖和起来。"],
				["give",0,"care","bear|Please wrap it around me.","请帮我把围巾围好。"]],
			["pillow",
				["open",9,"pillow","bear|I'm sleepy. Look under the blanket.","我困了。看看毯子下面。"],
				["take",9,0,"bunny|Here's a pillow. Let's pick it up.","有个枕头。把它拿起来吧。"],
				["give",0,"care","bear|Could you bring me the pillow?","请把枕头递给我好吗？"]]
		],
		["tap",2,0,"bunny|Tap the heart for a little hug.","点一下爱心，送个拥抱。"],
		["bear|Thank you. I feel much better now.","谢谢你。我现在感觉好多了。"]
	],
	["move","公园里的接力赛","bunny bear hands robot ball ramp train flag sun star bell drum",
		["bear|Ready for our silly relay race?","准备好参加有趣的接力赛了吗？"],
		["wave",0,0,"bunny|Wave to me, and we'll start!","向我挥挥手，我们就出发！"],
		[
			["robot",
				["spin",3,0,"bear|Robot, turn around!","机器人，转个圈！"],
				["hop",4,0,"bunny|Make that ball jump!","让那个球跳起来！"],
				["pair",4,5,"bear|Now roll the ball onto the ramp.","现在让球滚上斜坡。"]],
			["flag",
				["go",6,0,"bear|Push the train. Let's run alongside!","推一下火车。我们跟着跑吧！"],
				["up",7,0,"bunny|Quick! Raise the flag!","快！举起小旗子！"],
				["stop",6,0,"bear|Stop the train right here!","让火车在这里停下！"]],
			["drum",
				["spin",9,0,"bear|Round and round goes the star!","让星星转呀转！"],
				["ring",10,1,"bunny|Ring the bell! It's my turn!","摇铃铛！轮到我啦！"],
				["beat",11,2,"bear|Jump to the beat. Tap the drum twice!","跟着节拍跳。敲两下鼓！"]]
		],
		["beat",2,2,"bunny|We made it! Clap twice!","到终点啦！拍两下小手！"],
		["bear|We make a great team!","我们真是一对好搭档！"]
	],
	["abc","树洞里的字母钥匙","tree bunny door apple dog grapes ball egg hat cat fish icecream",
		["bunny|The tree has a secret door.","大树上有一扇秘密小门。"],
		["beat",2,2,"bear|Knock twice. Maybe it will open.","敲两下。说不定门会开呢。"],
		[
			["cat",
				["letter",3,"A","bunny|We need a key! A is for apple.","我们需要钥匙！苹果的英语以 A 开头。"],
				["letter",6,"B","bear|B is for ball. Bounce it!","球的英语以 B 开头。拍一拍球！"],
				["letter",9,"C","bunny|C is for cat. Pet the cat.","猫的英语以 C 开头。摸摸小猫。"]],
			["fish",
				["letter",4,"D","bunny|A letter key! D is for dog.","一把字母钥匙！小狗的英语以 D 开头。"],
				["letter",7,"E","bear|E is for egg. Tap the egg.","鸡蛋的英语以 E 开头。点点鸡蛋。"],
				["letter",10,"F","bunny|F is for fish. Can it swim?","鱼的英语以 F 开头。它会游吗？"]],
			["icecream",
				["letter",5,"G","bunny|Let's find G. G is for grapes.","一起找 G。葡萄的英语以 G 开头。"],
				["letter",8,"H","bear|H is for hat. Lift it up.","帽子的英语以 H 开头。把它拿起来。"],
				["letter",11,"I","bunny|I is for ice cream. Yum!","冰激凌的英语以 I 开头。好吃！"]]
		],
		["give",2,"letters","bear|Try the three keys in the door.","拿三把钥匙去试着开门。"],
		["bunny|It opens! A tiny house in a tree!","门开了！树里有座小房子！"]
	],
	["jkl","给小船找船帆","boat bear wheel juice milk pear kite nose queen lion orange rabbit",
		["bear|Our little boat has no sail!","我们的小船没有帆了！"],
		["spin",2,0,"bunny|Turn the wheel. Let's find the pieces.","转动船舵。我们去找帆的碎片。"],
		[
			["lion",
				["letter",3,"J","bear|J is for juice. I see some!","果汁的英语以 J 开头。我看到果汁啦！"],
				["letter",6,"K","bunny|K is for kite. Fly it high!","风筝的英语以 K 开头。让它飞高点！"],
				["letter",9,"L","bear|L is for lion. Hello, Lion!","狮子的英语以 L 开头。你好，狮子！"]],
			["orange",
				["letter",4,"M","bear|M is for milk. Where's the milk?","牛奶的英语以 M 开头。牛奶在哪儿？"],
				["letter",7,"N","bunny|N is for nose. Tap that nose!","鼻子的英语以 N 开头。点点鼻子！"],
				["letter",10,"O","bear|O is for orange. It's round!","橙子的英语以 O 开头。它圆圆的！"]],
			["rabbit",
				["letter",5,"P","bear|P is for pear. A green pear!","梨的英语以 P 开头。一个青梨！"],
				["letter",8,"Q","bunny|Q is for queen. Wave to the queen.","女王的英语以 Q 开头。向女王挥挥手。"],
				["letter",11,"R","bear|R is for rabbit. Hop, hop, hop!","兔子的英语以 R 开头。跳、跳、跳！"]]
		],
		["give",0,"sail","bunny|Bring the pieces back to the boat.","把碎片带回小船。"],
		["bear|There's our sail! Off we go!","船帆回来啦！出发喽！"]
	],
	["stu","星星的晚安信","moon bunny bell sun violin yoyo train water zebra umbrella xray star",
		["bunny|The moon is waiting for a good night wish.","月亮在等一份晚安祝福。"],
		["ring",2,1,"bear|Ring the bell for the stars.","摇铃铛，叫醒小星星。"],
		[
			["sun",
				["letter",3,"S","bunny|S is for sun. Let's make it shine.","太阳的英语以 S 开头。让它发光。"],
				["letter",6,"T","bear|T is for train. Choo, choo!","火车的英语以 T 开头。呜，呜！"],
				["letter",9,"U","bunny|U is for umbrella. Open it!","雨伞的英语以 U 开头。撑起它！"]],
			["violin",
				["letter",4,"V","bunny|V is for violin. Try the strings.","小提琴的英语以 V 开头。拨一拨琴弦。"],
				["letter",7,"W","bear|W is for water. Splash!","水的英语以 W 开头。哗啦！"],
				["letter",10,"X","bunny|X is for X-ray. Look inside!","X 光片的英语以 X 开头。看看里面！"]],
			["zebra",
				["tap",11,0,"bear|Look! A star is blinking at us.","看！一颗星星在向我们眨眼。"],
				["letter",5,"Y","bunny|Y is for yo-yo. Up and down!","悠悠球的英语以 Y 开头。上上下下！"],
				["letter",8,"Z","bear|Z is for zebra. Look at those stripes!","斑马的英语以 Z 开头。瞧那些条纹！"]]
		],
		["give",0,"sky","bunny|Send our letters up to the moon.","把我们的字母送给月亮。"],
		["bear|Good night, moon. Good night, stars.","晚安，月亮。晚安，星星。"]
	],
]

# 已有词条沿用课程和生活小屋的录音，特殊物件直接说出孩子能看见的颜色、数量或位置。
const TERMS:={
	"ball_in":["a ball in a box","盒子里的球"],"ball_on":["a ball on a chair","椅子上的球"],
	"ball_under":["a ball under a table","桌子下的球"],"block":["block","积木"],
	"blue_shell":["blue shell","蓝色贝壳"],"pink_shell":["pink shell","粉色贝壳"],
	"yellow_shell":["yellow shell","黄色贝壳"],"boots":["boots","靴子"],
	"bucket":["bucket","小桶"],"button":["button","按钮"],"cap":["blue hat","蓝帽子"],
	"cart":["cart","小推车"],"castle":["sandcastle","沙堡"],"chair":["chair","椅子"],
	"chick":["chick","小鸡"],"closet":["closet","衣柜"],"cloud":["cloud","云朵"],
	"compass":["compass","指南针"],"crab":["crab","螃蟹"],"crate":["wooden crate","木箱"],
	"door":["door","门"],"drop":["a drop of water","一滴水"],"flag":["flag","旗子"],
	"gate":["gate","大门"],"green_flower":["green flower","绿色的花"],"hamper":["picnic basket","野餐篮"],
	"heart":["heart","爱心"],"letter":["letter","信"],"lever":["lever","拉杆"],
	"lily":["lily pad","睡莲叶"],"log":["log","原木"],"lunchbox":["lunch box","饭盒"],
	"mailbox":["mailbox","信箱"],"mist":["mist","薄雾"],"mushroom":["mushroom","蘑菇"],
	"nest":["nest","鸟窝"],"palette":["palette","调色板"],"pink_flower":["pink flower","粉色的花"],
	"pond":["pond","池塘"],"purple_flower":["purple flower","紫色的花"],"rain":["rain","雨"],
	"ramp":["ramp","斜坡"],"red_scarf":["red scarf","红围巾"],"rock":["rock","石头"],
	"scale":["scale","秤"],"shovel":["shovel","小铲子"],"sled":["sled","雪橇"],
	"snow":["snow","雪"],"snowman":["snowman","雪人"],"spool":["spool","线轴"],
	"vine":["vine","藤蔓"],"wheel":["wheel","转轮"],"white":["white","白色"],
	"cup_milk":["a cup of milk","一杯牛奶"],"cup_water":["a cup of water","一杯水"],
	"cup_juice":["a cup of juice","一杯果汁"]
}
const NUMBERS:=["one","two","three","four","five"]

static func route(island:int,path:int) -> Array:
	var row:Array=TRIPS[island]
	return [row[4]]+row[5][path].slice(1)+[row[6]]

static func prize(island:int,path:int) -> String:
	return TRIPS[island][5][path][0]

static func names(island:int) -> Array:
	return Array(String(TRIPS[island][2]).split(" "))

static func line(row:Array) -> Dictionary:
	var speech:String=row[-2]
	return {"key":speech,"text":speech.get_slice("|",1),"zh":row[-1]}

static func word(token:String) -> Dictionary:
	if token.length()==1 and Core.ABC.contains(token):
		return {"key":token,"text":token,"zh":"字母 "+token}
	var row:Array=TERMS.get(token,Core.WORDS.get(token,Home.WORDS.get(token,[])))
	if row.is_empty():return {}
	return {"key":row[0],"text":row[0],"zh":row[1]}

static func vocabulary() -> Array:
	var objects:={}
	for token in TERMS:objects[token]=true
	for token in NUMBERS:objects[token]=true
	for i in TRIPS.size():
		for token in names(i):objects[token]=true
		for n in 3:
			objects[prize(i,n)]=true
			for step in route(i,n):
				if step[0] in ["letter","open","sweep","hop","post"] and step[2] is String:objects[step[2]]=true
	return objects.keys()

static func voices() -> Array:
	var unique:={}
	for key in GUIDE.values():unique[key]=true
	for token in vocabulary():unique[word(token).key]=true
	for i in TRIPS.size():
		for n in 3:
			for row in [TRIPS[i][3]]+route(i,n)+[TRIPS[i][7]]:
				unique[row[-2]]=true
	return unique.keys()
