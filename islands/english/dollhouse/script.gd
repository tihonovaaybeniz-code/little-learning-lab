extends RefCounted
## 生活小屋。用物件的实际动作回应请求，不要求朗读、识字或录音。
## 每个房间都有三个版本。沿用相同的空间，天气、心愿、衣服和当天做的小玩具会改变。
const GUIDE:={
	"start":"欢迎来生活小屋！听听朋友想做什么。点一点小物件，再拖过去帮忙吧。",
	"free":"现在可以自由玩啦。点东西听英语，拖一拖，看它会怎么变。",
	"resume":"朋友需要你的帮忙啦。听一听吧。",
	"move":"可以拖过去，也可以先点物品，再点发光的地方。",
	"secret":"原来小屋里还藏着朋友！",
	"tomorrow":"新的一天开始啦。今天会发生什么呢？",
	"done":"今天的故事讲完啦！可以换一天继续玩。",
}
const DAYS:=[
	["晴天野餐","sun","car","yellow_seed"],
	["雨点乐队","rainy","plane","blue_seed"],
	["生日惊喜","gift","train","red_seed"]
]
# 房间编号、名字、导航图案、主人公、藏起来的小伙伴，随后是三天的开场与任务顺序。
const ROOMS:=[
	["wake","晨光阁楼","sun","bunny","bird",[
		["Good morning! Let's have a picnic.","早上好！我们去野餐吧。","clock curtains pillow slippers"],
		["What's that sound? Is it raining?","什么声音？外面在下雨吗？","clock curtains fold slippers"],
		["It's Bear's birthday today!","今天是小熊的生日！","clock curtains teddy_bed slippers"],
	]],
	["bath","泡泡浴室","water","bear","fish",[
		["Time to wash my hands.","该洗手啦。","water_on hands water_off dry"],
		["My little duck needs a bath.","我的小鸭子要洗澡啦。","float soap_duck rinse_duck dry_duck"],
		["I want a big birthday smile!","过生日，我要露出大大的笑容！","toothbrush rinse brush_hair mirror"],
	]],
	["kitchen","早餐厨房","bread","bunny","mouse",[
		["I'm hungry. Let's make breakfast!","我饿了。一起做早餐吧！","toast serve_toast add_berry pour_milk breakfast"],
		["A rainy day! Let's make warm toast.","下雨啦！我们做点热吐司吧。","toast serve_toast add_butter pour_juice breakfast"],
		["Let's make a birthday breakfast!","我们来做生日早餐吧！","toast serve_toast add_apple pour_milk breakfast"],
	]],
	["closet","换装小间","hat","bunny","butterfly",[
		["What should I wear for our picnic?","去野餐该穿什么呢？","look_out hat shoes bag_apple"],
		["Let's get ready for band practice.","准备去乐队排练啦。","look_out coat shoes umbrella"],
		["Let's get ready for the party!","准备去参加派对啦！","look_out bow shoes bag_gift"],
	]],
	["garden","种植小院","flower","bear","frog",[
		["Let's grow something for our picnic.","为野餐种点东西吧。","seed_yellow water_seed bloom pack_apple"],
		["The rain has stopped. Let's plant a seed.","雨停啦。我们种颗种子吧。","seed_blue water_seed snail pack_carrot"],
		["I'd love a flower for my birthday.","过生日，我好想要一朵花。","seed_red water_seed bloom pick_flower"],
	]],
	["workshop","玩具工坊","car","bunny","robot",[
		["Let's make a little car for Bear.","我们给小熊做辆小汽车吧。","wheels paint_car sticker wind gift_car"],
		["Bear loves planes. Let's make one!","小熊喜欢飞机。我们来做一架吧！","wings paint_plane sticker wind gift_plane"],
		["Let's build a birthday train.","一起做一列生日火车吧。","wheels chimney train_bell wind gift_train"],
	]],
	["party","欢聚客厅","cake","bunny","star",[
		["It's picnic time! Bear is here.","野餐时间到！小熊来啦。","set_plate cake flowers give_gift play_toy"],
		["Our band is ready. Let's play!","乐队准备好了。开始演奏吧！","bell_bear drum_bunny music give_gift play_toy"],
		["Happy birthday, Bear!","生日快乐，小熊！","balloon flowers cake give_gift play_toy"],
	]],
	["sleep","星光卧室","moon","bear","moon",[
		["What a day! I'm getting sleepy.","今天真开心！我有点困了。","teddy_bed read tuck_in cover lights"],
		["The rain sounds so soft tonight.","今晚的雨声好轻柔呀。","drink pillow tuck_in cover lights"],
		["Thank you for my birthday train!","谢谢你们送我的生日火车！","star_lamp bear_hug tuck_in cover lights"],
	]],
]
# 起点、终点（空字符串为直接轻点）、请求和回应，以及与当前场景相符的中文。
const ACTIONS:={
	"clock":["clock","","Can you stop the alarm?","你能关掉闹钟吗？","I'm awake now!","我醒啦！"],
	"curtains":["window","","Open the curtains, please.","请拉开窗帘。","Now I can see outside.","现在能看见外面啦。"],
	"pillow":["pillow","bed","Put the pillow on the bed.","把枕头放到床上。","So soft!","软绵绵的！"],
	"fold":["blanket","bed","Put the blanket on the bed.","把毯子铺到床上。","My bed looks nice!","我的床真整齐！"],
	"teddy_bed":["teddy","bed","Can you put Teddy on the bed?","能把玩具熊放到床上吗？","There you go, Teddy.","好啦，玩具熊。"],
	"slippers":["slippers","pal","Help me put on my slippers.","帮我穿上拖鞋吧。","My feet are warm!","脚丫暖和啦！"],
	"water_on":["sink","","Turn on the water, please.","请把水龙头打开。","There's the water!","水流出来啦！"],
	"hands":["soap","pal","Can I have the soap?","可以把肥皂给我吗？","Bubbles on my hands!","手上都是泡泡！"],
	"water_off":["sink","","Turn off the water, please.","请把水关上。","No more drips!","不滴水了！"],
	"dry":["towel","pal","Can you dry my hands?","帮我擦干手好吗？","All clean and dry!","又干净又干爽！"],
	"float":["duck","tub","Put the duck in the tub.","把小鸭子放进浴缸。","Look! It floats!","看！它浮起来了！"],
	"soap_duck":["soap","tub","Let's give the duck some bubbles.","给小鸭子添些泡泡吧。","A bubble bath!","泡泡浴！"],
	"rinse_duck":["cup","tub","Use the cup to rinse the duck.","用杯子给小鸭子冲冲水。","Bye-bye, bubbles!","泡泡再见！"],
	"dry_duck":["towel","tub","Dry the duck with the towel.","用毛巾给小鸭子擦干。","A clean little duck!","一只干干净净的小鸭子！"],
	"rinse":["cup","pal","A cup of water, please.","请给我一杯水。","Thank you!","谢谢你！"],
	"brush_hair":["comb","pal","Can you comb my hair?","能帮我梳梳头吗？","Nice and neat!","整整齐齐的！"],
	"toothbrush":["toothbrush","pal","Where's my toothbrush?","我的牙刷在哪儿？","Brush, brush, brush!","刷呀，刷呀，刷！"],
	"mirror":["mirror","","Let's look in the mirror.","看看镜子吧。","What a big smile!","笑得真开心！"],
	"toast":["bread","toaster","Put the bread in the toaster.","把面包放进烤面包机。","Pop! The toast is ready!","叮！吐司烤好啦！"],
	"serve_toast":["bread","plate","Put the toast on my plate.","把吐司放到我的盘子里。","A piece of toast!","一片吐司！"],
	"add_berry":["strawberry","plate","Add a strawberry, please.","请添一颗草莓。","A sweet red strawberry!","甜甜的红草莓！"],
	"add_butter":["butter","plate","Some butter on my toast, please.","请在吐司上放点黄油。","It's melting!","黄油融化啦！"],
	"add_apple":["apple","plate","An apple on the side, please.","请在旁边放个苹果。","Crunchy and sweet!","又脆又甜！"],
	"pour_milk":["milk","cup","Pour some milk into my cup.","往我的杯子里倒些牛奶。","Thank you for the milk!","谢谢你的牛奶！"],
	"pour_juice":["juice","cup","Can you pour me some juice?","能帮我倒点果汁吗？","I love orange juice!","我爱喝橙汁！"],
	"breakfast":["plate","","Let's share the toast!","我们分着吃吐司吧！","One half for each of us!","我们一人一半！"],
	"look_out":["window","","Let's look out the window.","我们看看窗外吧。","Now I know what to wear.","我知道该穿什么啦。"],
	"hat":["hat","pal","Please put my red hat on.","请帮我戴上红帽子。","My favorite hat!","我最喜欢的帽子！"],
	"shoes":["shoes","pal","Help me put on my shoes.","帮我穿上鞋吧。","Ready to walk!","可以出发啦！"],
	"coat":["coat","pal","Can you help me put on my coat?","能帮我穿上外套吗？","Nice and warm!","真暖和！"],
	"umbrella":["umbrella","pal","May I have my umbrella?","请把我的伞给我好吗？","The rain can't get me now!","这下雨淋不到我啦！"],
	"bow":["bow","pal","A bow for my ear, please.","请给我的耳朵系个蝴蝶结。","I love this bow!","我喜欢这个蝴蝶结！"],
	"bag_apple":["apple","bag","Put the apple in my bag.","把苹果放进我的包。","A snack for later!","留着一会儿吃！"],
	"bag_gift":["gift","bag","Can you pack my present?","你能帮我把礼物装进包里吗？","A surprise for Bear!","给小熊的惊喜！"],
	"seed_yellow":["yellow_seed","pot","Plant the yellow seed.","种下黄色的种子。","Sleep tight, little seed.","小种子，好好睡吧。"],
	"seed_blue":["blue_seed","pot","Plant the blue seed.","种下蓝色的种子。","In you go, little seed!","小种子，进去吧！"],
	"seed_red":["red_seed","pot","Plant the red seed.","种下红色的种子。","A little birthday seed!","一颗生日小种子！"],
	"water_seed":["can","pot","Please water the seed.","请给种子浇浇水。","Look! A little sprout!","看！小绿芽！"],
	"bloom":["flower","","Let's tickle the flower.","给小花挠挠痒吧。","The flower is opening!","花儿开啦！"],
	"snail":["snail","pot","Put the snail by the flower.","把蜗牛放到花朵旁。","Hello, little snail!","你好呀，小蜗牛！"],
	"pack_apple":["apple","basket","Put the apple in the basket.","把苹果放进篮子。","A picnic apple!","野餐的苹果！"],
	"pack_carrot":["carrot","basket","Put the carrot in the basket.","把胡萝卜放进篮子。","Bunny will love it!","小兔一定会喜欢！"],
	"pick_flower":["flower","basket","Can you put the flower in the basket?","你能把花放进篮子吗？","What a beautiful flower!","多美的花呀！"],
	"wheels":["wheels","bench","Let's put the wheels on.","把轮子装上吧。","Round and round they go!","轮子转呀转！"],
	"wings":["wings","bench","The plane needs wings.","飞机还需要翅膀。","One on each side!","一边一只！"],
	"sticker":["sticker","bench","Let's add a star sticker.","贴一张星星贴纸吧。","A shiny star!","亮晶晶的星星！"],
	"paint_car":["brush","bench","Can you paint the car?","帮忙给汽车刷上颜色吧。","A lovely red car!","好漂亮的红汽车！"],
	"paint_plane":["brush","bench","Can you paint the plane?","帮忙给飞机刷上颜色吧。","A big blue plane!","一架蓝色的大飞机！"],
	"chimney":["chimney","bench","Put the chimney on the train.","给火车装上烟囱。","Choo, choo!","呜，呜！"],
	"train_bell":["bell","bench","A bell for the train, please.","请给火车装个铃铛。","Ding, ding!","叮，叮！"],
	"wind":["key","bench","Use the key to wind it up.","用钥匙给它上发条吧。","Look! It's moving!","看！它动起来啦！"],
	"gift_car":["bench","box","Put the car in the gift box.","把小汽车放进礼物盒。","A little car for Bear!","送给小熊的小汽车！"],
	"gift_plane":["bench","box","Put the plane in the gift box.","把飞机放进礼物盒。","A little plane for Bear!","送给小熊的小飞机！"],
	"gift_train":["bench","box","Put the train in the gift box.","把火车放进礼物盒。","All wrapped up!","礼物包好啦！"],
	"set_plate":["plate","table","Put the plate on the table.","把盘子放到桌上。","Ready for a snack!","准备吃点心啦！"],
	"cake":["cake","table","Put the cake on the table.","把蛋糕摆到桌上。","There's enough for two!","够我们两个吃啦！"],
	"flowers":["flowers","table","Let's put the flowers on the table.","我们把花摆在桌上吧。","They smell so good!","花儿真香呀！"],
	"balloon":["balloon","table","Tie the balloon to the table.","把气球系到桌边。","Up it goes!","飘起来啦！"],
	"bell_bear":["bell","bear","Give Bear the bell.","把铃铛交给小熊。","Listen to that bell!","听听铃声！"],
	"drum_bunny":["drum","pal","Can you bring me the drum?","可以把鼓拿给我吗？","Now I can play, too!","这下我也能演奏啦！"],
	"music":["drum","","Can you tap my drum?","能拍拍我的鼓吗？","We make a great band!","我们的乐队真棒！"],
	"give_gift":["gift","bear","Give Bear the present.","把礼物送给小熊。","For me? Thank you!","给我的吗？谢谢你！","bear"],
	"play_toy":["bear","","Let's see what's inside!","我们看看里面是什么吧！","I love my new toy!","我喜欢我的新玩具！","bear"],
	"read":["book","pal","Let's read a story.","我们读个故事吧。","Once upon a time...","从前呀……"],
	"drink":["milk","pal","A little milk, please.","请给我一点牛奶。","Just what I needed.","正是我想喝的。"],
	"star_lamp":["star","lamp","Put the star on my lamp.","把星星放到我的台灯上。","A little night-light!","一盏小夜灯！"],
	"bear_hug":["teddy","pal","Can I have my teddy bear?","可以把玩具熊给我吗？","A hug for Teddy!","抱一抱玩具熊！"],
	"tuck_in":["pal","bed","Tuck me into bed, please.","请把我抱到床上。","So cozy!","好舒服呀！"],
	"cover":["blanket","bed","Pull up my blanket, please.","请给我盖好毯子。","Now I'm warm.","这下暖和啦。"],
	"lights":["lamp","","Turn off the lamp, please.","请把台灯关掉。","Good night. Sweet dreams!","晚安，做个好梦！"],
}

const WORDS:={
	"clock":["alarm clock","闹钟"],"window":["window","窗户"],"bed":["bed","床"],
	"pillow":["pillow","枕头"],"blanket":["blanket","毯子"],"slippers":["slippers","拖鞋"],
	"teddy":["teddy bear","玩具熊"],"book":["book","书"],"flower":["flower","花"],
	"sink":["sink","洗手池"],"tub":["bathtub","浴缸"],"mirror":["mirror","镜子"],
	"soap":["soap","肥皂"],"towel":["towel","毛巾"],"toothbrush":["toothbrush","牙刷"],
	"comb":["comb","梳子"],"duck":["rubber duck","橡皮鸭"],"cup":["cup","杯子"],
	"toaster":["toaster","烤面包机"],"plate":["plate","盘子"],"bread":["bread","面包"],
	"toast":["toast","吐司"],"butter":["butter","黄油"],"strawberry":["strawberry","草莓"],
	"apple":["apple","苹果"],"milk":["milk","牛奶"],"juice":["orange juice","橙汁"],
	"hat":["red hat","红帽子"],"coat":["coat","外套"],"shoes":["shoes","鞋子"],
	"bow":["hair bow","蝴蝶结"],"umbrella":["umbrella","雨伞"],"bag":["bag","包"],
	"gift":["present","礼物"],"pot":["flowerpot","花盆"],"basket":["basket","篮子"],
	"can":["watering can","浇水壶"],"snail":["snail","蜗牛"],"carrot":["carrot","胡萝卜"],
	"yellow_seed":["yellow seed","黄色的种子"],"blue_seed":["blue seed","蓝色的种子"],"red_seed":["red seed","红色的种子"],
	"bench":["workbench","工作台"],"box":["gift box","礼物盒"],"wheels":["wheels","轮子"],
	"wings":["wings","翅膀"],"sticker":["star sticker","星星贴纸"],"brush":["paintbrush","画笔"],
	"chimney":["chimney","烟囱"],"bell":["bell","铃铛"],"key":["key","钥匙"],
	"car":["car","汽车"],"plane":["plane","飞机"],"train":["train","火车"],
	"table":["table","桌子"],"cake":["cake","蛋糕"],"flowers":["flowers","鲜花"],
	"balloon":["balloon","气球"],"drum":["drum","鼓"],"lamp":["lamp","台灯"],
	"bird":["bird","小鸟"],"fish":["fish","鱼"],"mouse":["mouse","小老鼠"],
	"butterfly":["butterfly","蝴蝶"],"frog":["frog","青蛙"],"robot":["robot","机器人"],
	"star":["star","星星"],"moon":["moon","月亮"],"bunny":["Bunny","小兔"],"bear":["Bear","小熊"],
}

static func role(index:int) -> String:
	return ROOMS[index][3]

static func day_scene(index:int,day:int) -> Array:
	return ROOMS[index][5][day]

static func itinerary(index:int,day:int) -> Array:
	return Array(day_scene(index,day)[2].split(" "))

static func line(who:String,english:String,zh:String) -> Dictionary:
	return {"key":who+"|"+english if not who.is_empty() else english,"text":english,"zh":zh}

static func opening(index:int,day:int) -> Dictionary:
	var row:=day_scene(index,day)
	return line(role(index),row[0],row[1])

static func speech(index:int,action:String,reply:bool=false) -> Dictionary:
	var cue:Array=ACTIONS[action]
	var who:String=cue[6] if reply and cue.size()>6 else role(index)
	return line(who,cue[4 if reply else 2],cue[5 if reply else 3])

static func word(item:String) -> Dictionary:
	var row:Array=WORDS[item]
	return line("",row[0],row[1])

static func translations() -> Dictionary:
	var entries:={}
	for item in WORDS:
		var line_info:=word(item)
		entries[line_info.key]=line_info.zh
	for i in ROOMS.size():
		for day in DAYS.size():
			var intro:=opening(i,day)
			entries[intro.key]=intro.zh
			for code in itinerary(i,day):
				for reply in [false,true]:
					var phrase:=speech(i,code,reply)
					entries[phrase.key]=phrase.zh
	return entries

static func voices() -> Array:
	return GUIDE.values()+translations().keys()
