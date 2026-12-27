extends RefCounted
## 小兔、小熊和一封盖着星星的信。每册都能独立玩，按岛序读则从早安串到晚安。
## 每行是场面名、问句及译文、应答及译文、中文动作、故事回音、可点听的物件。
## 提示强调这一幕的目的，即便只剩最后一步，也不要求孩子再从头数起。
const STORIES := [
	["hello", "小兔去做客", "叮铃！一封信从门下滑进来，小兔要去做客啦！", [
		["invite", "bunny|Who's it from?", "谁寄来的呀？", "bear|Hi, Bunny! Come over and play!", "小兔你好！来我家玩吧！",
			"揭开信封上的小星星，听听谁在说话。", "是小熊！信纸上还画着他家的红门呢。", ["star sticker", "door"]],
		["visit", "bunny|Hello, Bear! Can I come in?", "小熊你好！我可以进来吗？", "bear|Come on in, Bunny!", "快进来吧，小兔！",
			"替小兔敲敲红门，咚咚，两声就好。", "门开啦！小兔把礼物藏在了背后。", ["door", "gift"]],
		["present", "bunny|This bell is for you.", "这个铃铛送给你。", "bear|Thank you! I love it!", "谢谢你！我好喜欢！",
			"把小兔带来的铃铛送到小熊手里。", "叮铃！窗外探进来一个湿漉漉的牛鼻子。", ["bell", "window"]],
	]],
	["pets", "牧场铃声", "指南针指向草地，铃铛叫来一群好朋友。", [
		["wag", "bear|Who's got my bell?", "谁拿着我的铃铛呀？", "bunny|The dog! Look at that tail!", "小狗！快看那条尾巴！",
			"铃铛藏在一条摇来摇去的尾巴后面，找找看。", "尾巴一甩，铃铛骨碌碌滚进了荷花池。", ["cat", "dog", "bird", "bell"]],
		["lily", "bunny|What's under that leaf?", "那片叶子下面是什么？", "bear|A frog in a funny hat!", "一只戴着滑稽帽子的青蛙！",
			"荷叶底下呱了一声，掀起那片会动的荷叶吧。", "原来小青蛙把铃铛当帽子戴啦！", ["leaf", "frog", "fish", "bell"]],
		["return_bell", "bear|Can we have it back, please?", "请把它还给我们，好吗？", "bunny|Thank you, little frog!", "谢谢你，小青蛙！",
			"小青蛙点点头，帮它踩着荷叶跳回岸边。", "最后一跳，叮当！树上掉下一个红苹果。", ["frog", "leaf", "apple", "bell"]],
	]],
	["fruit", "果秤点头", "小熊的果秤点点头，水果搭伴去野餐。", [
		["weigh_apple", "bunny|An apple, please.", "请给我一个苹果。", "bear|Here you go. Whoa!", "给你。哎哟！",
			"小熊开水果摊啦，把红苹果放上秤盘。", "小秤歪着头，另一边的盘子翘得好高！", ["apple", "orange", "grapes"]],
		["weigh_pear", "bear|How about a pear?", "再来一个梨怎么样？", "bunny|Yes, please! Now it's even.", "好呀，谢谢！这下平啦。",
			"挑个梨，放进空着的秤盘里试试。", "这对水果一样重，小秤不歪头了。", ["apple", "pear", "strawberry"]],
		["banana_grin", "bunny|Can we make it smile?", "咱们能让它笑一笑吗？", "bear|Look! A banana smile!", "看！一弯香蕉笑脸！",
			"果秤还缺一张嘴，给它安上一根弯香蕉。", "小秤笑得直点头，点出两朵小酒窝。", ["banana", "apple", "pear", "mouth"]],
	]],
	["colors", "彩色花谜", "两滴颜料抱一抱，小兔收到一朵同色的花。", [
		["find_blue", "bear|Yellow needs a friend.", "黄色想找个朋友。", "bunny|Here comes blue!", "蓝色来啦！",
			"小黄点举着水滴图案，帮它找找水滴形的蓝颜料。", "两滴颜料面对面，鼻尖快要碰到啦！", ["blue", "red", "yellow"]],
		["swirl", "bunny|What if we mix them?", "把它们调在一起会怎样？", "bear|Blue and yellow make green!", "蓝色和黄色调出了绿色！",
			"在小碟子里搅一搅，让两滴颜料抱在一起。", "一颗绿色的小星星，从碟子里冒了出来。", ["blue", "yellow", "green", "star"]],
		["match_bloom", "bunny|Which flower is mine?", "哪朵花是我的呀？", "bear|The green one! It matches!", "绿色的那朵！颜色一样！",
			"找找花心也有小星星的绿花，送给小兔吧。", "风一吹，星星花变成了游行的小旗子。", ["flower", "green", "pink", "purple"]],
	]],
	["toys", "鼓声小旗", "咚咚两声，小旗升起，玩具排队走上大街！", [
		["drum", "bear|Let's play the drum!", "咱们来打鼓吧！", "bunny|Boom, boom! Up goes the flag!", "咚咚！小旗升起来啦！",
			"玩具们都在等鼓声，咚咚，给小鼓敲满两下。", "小汽车刚要走，哎呀，轮子跑在了前头！", ["drum", "car", "wheels"]],
		["wheel", "bunny|Our car won't go!", "咱们的车开不动啦！", "bear|Pop! The wheel's back on!", "啪！轮子装回去啦！",
			"帮小汽车把滚走的圆轮子装回去。", "车窗里空空的，小汽车还在等谁呢？", ["car", "wheels", "ball"]],
		["teddy", "bear|Can Teddy come, too?", "玩具熊也可以来吗？", "bunny|Hop in, Teddy! Off we go!", "快上车，玩具熊！出发啦！",
			"抱起玩具熊，让它坐到小汽车里。", "小车跟着小旗，开到了野餐垫旁边。", ["teddy bear", "doll", "car"]],
	]],
	["cafe", "野餐搭档", "饮料和点心挤进篮子，一起去草地晒太阳。", [
		["pour", "bunny|Can I have some juice?", "可以给我倒点果汁吗？", "bear|Here you go, Bunny.", "给你，小兔。",
			"小兔有点渴，帮小熊往杯里倒果汁。", "杯里冒出小泡泡，野餐篮里也冒出一个小脑袋。", ["juice", "milk", "cup", "basket"]],
		["cake_box", "bear|May I have some cake?", "我可以吃点蛋糕吗？", "bunny|Hey! It's walking away!", "哎！它自己走掉啦！",
			"蛋糕在野餐篮里，掀开盖布请它出来吧。", "蛋糕底下，六条细腿迈着小碎步。", ["basket", "cake", "bread"]],
		["crumb", "bunny|Who's under the cake?", "谁在蛋糕底下？", "bear|An ant! Let's share!", "小蚂蚁！咱们一起吃吧！",
			"把蛋糕轻轻抬高，瞧瞧是谁在搬它。", "一粒蛋糕屑，够小蚂蚁抱个满怀啦！", ["ant", "cake", "plate"]],
	]],
	["body", "微笑开关", "咔哒，开关一响，机器人的笑脸又回来啦。", [
		["eyes", "bear|Wake up, little robot!", "醒醒，小机器人！", "bunny|Two big eyes! Hello!", "两只大眼睛！你好呀！",
			"小机器人睡着了，点亮它的两只眼睛。", "眼睛睁开了，可它忘了怎么笑。", ["robot", "eyes", "ears"]],
		["nose", "bunny|Where's the silly switch?", "逗笑开关在哪儿？", "bear|Right on its nose!", "就在它的鼻子上！",
			"找找机器人脸上那个圆圆的鼻子，按一下。", "咔哒！小嘴巴两头一起翘了起来。", ["eyes", "nose", "mouth", "ears"]],
		["hands", "bear|Can you clap your hands?", "你会拍手吗？", "bunny|Clap, clap! It can clap!", "拍拍手！它会拍手啦！",
			"让机器人的两只小手碰一碰，给自己鼓鼓掌。", "啪！啪！一只小手套飞上了雪山。", ["hands", "robot", "feet"]],
	]],
	["clothes", "雪橇追风", "雪人穿戴整齐，坐上雪橇追风去啦！", [
		["wrap", "bunny|Brr! It's cold out here!", "哆哆，外面好冷呀！", "bear|A scarf for our snowman!", "给咱们的雪人围条围巾！",
			"长长的围巾在风里飘，帮雪人围好它。", "围巾暖暖的，可一阵风吹跑了雪人的帽子。", ["scarf", "socks", "hat"]],
		["hat", "bear|Can you reach that hat?", "你够得着那顶帽子吗？", "bunny|Got it! It fits just right!", "够到了！戴上正好！",
			"帽子挂在树枝上，帮雪人把它戴回去。", "雪人把帽檐压低，朝山下眨了眨眼。", ["hat", "tree", "scarf"]],
		["sled", "bunny|Ready for a ride?", "准备好坐雪橇了吗？", "bear|Whee! Faster than the wind!", "哇！比风还快！",
			"拉一拉雪橇前面的绳子，带雪人滑下山。", "雪橇钻进了雾里，只剩一截围巾在招手。", ["hat", "scarf", "snowy", "windy"]],
	]],
	["weather", "雾后彩虹", "擦去一片雾，彩虹在太阳旁边微笑。", [
		["mist", "bear|Where's the sun?", "太阳在哪儿呢？", "bunny|There it is! Fast asleep!", "在那儿！睡得可香啦！",
			"雾蒙蒙的，擦一擦起雾的小窗户。", "小太阳抱着云朵枕头，呼噜呼噜睡着了。", ["window", "sun", "cloud"]],
		["shower", "bunny|Can we wake it up?", "咱们能叫醒它吗？", "bear|Drip, drop! It's raining!", "滴答，滴答！下雨啦！",
			"捏一捏云朵枕头，给小太阳洗洗脸。", "雨点落在鼻尖上，小太阳打了个喷嚏。", ["cloud", "rain", "sun"]],
		["arc", "bear|Come on out, sunshine!", "快出来吧，小太阳！", "bunny|Look! A rainbow!", "看！一道彩虹！",
			"把太阳从云后请出来，让阳光照进小雨里。", "彩虹弯下腰，把最后一滴雨送进了花园。", ["sun", "rain", "rainbow", "flower"]],
	]],
	["garden", "贝壳珍珠梦", "水珠滚进贝壳，梦见自己变成一颗小珍珠。", [
		["dew", "bunny|Who tickled that flower?", "谁挠了小花的痒痒？", "bear|A drop of water on a leaf!", "叶子上有一滴水！",
			"花丛里有片叶子在发痒，掀开花朵瞧一瞧。", "小水珠打了个哈欠，想找一张小床。", ["flower", "leaf", "water", "bee"]],
		["slide", "bear|Where can it sleep?", "它可以睡在哪儿呢？", "bunny|In a shell! Sweet dreams!", "贝壳里！做个好梦！",
			"压低叶尖，让小水珠顺着叶子滑进贝壳。", "贝壳轻轻合上了，壳顶冒出一个梦泡泡。", ["leaf", "water", "shell", "snail"]],
		["dream", "bunny|What's in that dream?", "那个梦里有什么呀？", "bear|A shiny little pearl!", "一颗亮晶晶的小珍珠！",
			"轻轻碰一碰贝壳上面的梦泡泡。", "梦醒了，水珠还是水珠，亮得就像小珍珠。", ["water", "shell", "bubble"]],
	]],
	["beach", "沙堡新家", "贝壳围住沙堡，小螃蟹在旗子下面安了家。", [
		["castle", "bear|Let's build a sandcastle!", "咱们来堆沙堡吧！", "bunny|One tower, two towers!", "一座塔，两座塔！",
			"小螃蟹想住高高的家，提起两只倒扣的小沙桶。", "两座沙塔中间，露出一扇圆拱门。", ["one", "two", "door"]],
		["shells", "bunny|Three shells, please.", "请给我三枚贝壳。", "bear|One, two, three!", "一、二、三！",
			"给沙堡铺一条小路，一共摆上三枚贝壳。", "听，贝壳小路上响起了横着走的脚步声。", ["one", "two", "three", "shell"]],
		["crab", "bear|Who's moving in?", "谁要搬进来呀？", "bunny|Welcome home, little crab!", "欢迎回家，小螃蟹！",
			"带小螃蟹沿着贝壳路，走到小旗下的门口。", "小螃蟹挥挥钳子，给小熊寄出了一封信。", ["shell", "door", "house", "crab"]],
	]],
	["travel", "咚咚敲门", "信走过好远的路，咚咚两声，朋友来开门。", [
		["rail", "bunny|Can a letter take the train?", "信也能坐火车吗？", "bear|Sure! All aboard!", "当然！请上车！",
			"小螃蟹的信要过山洞，送它坐上小火车。", "火车钻出山洞，铁轨在河边停住了。", ["train", "bus", "star sticker"]],
		["ferry", "bear|How do we cross the river?", "咱们怎么过河？", "bunny|By boat! I see your house!", "坐船呀！我看到你家啦！",
			"信在等一位小船长，把小船开到河对岸吧。", "门口的信箱张开嘴巴，接住了这封信。", ["boat", "house", "fish"]],
		["mail", "bunny|Knock, knock! Mail for Bear!", "咚咚！小熊有信啦！", "bear|For me? It's from Crab!", "给我的？是小螃蟹寄来的！",
			"当一回小邮差，去小熊的门上敲出咚咚两声。", "信里画着一只木箱，箱子上还有颗小按钮。", ["door", "box", "crab"]],
	]],
	["home", "蹦跳木箱", "按钮一按，小球从木箱里蹦出来打招呼。", [
		["spring", "bear|What's in the box?", "箱子里面有什么？", "bunny|A ball! Up it goes!", "一只球！蹦起来了！",
			"小熊照着信里的画做好了木箱，按按箱上的按钮。", "小球蹦得太高，落地一滚，躲起来了。", ["box", "ball", "up"]],
		["under", "bunny|Where did it go?", "它跑到哪儿去了？", "bear|Under the chair!", "在椅子下面！",
			"找找椅子下面，叫小球出来玩。", "它滚到小熊脚边，想找个座位。", ["under", "ball", "box", "chair"]],
		["seat", "bear|Can you put it on the chair?", "能把球放到椅子上吗？", "bunny|There! Right next to you.", "好啦！就在你旁边。",
			"抱起小球，放到小熊旁边的空椅子上。", "两个好朋友坐成一排，小熊却想起了海边。", ["ball", "on", "next to", "chair"]],
	]],
	["feelings", "心事抱抱", "朋友听完小熊的心事，送来一个大拥抱。", [
		["listen", "bunny|What's wrong, Bear?", "小熊，你怎么啦？", "bear|I'm sad. I miss Crab.", "我有点难过，我想小螃蟹了。",
			"小熊有话想说，让小兔靠近一点，听一听。", "小兔安静地听着，听见了小熊心里的海浪声。", ["sad", "heart", "crab"]],
		["hug", "bear|Can I have a hug?", "能抱抱我吗？", "bunny|Of course. I'm right here.", "当然，我就在这儿。",
			"小兔张开手，等小熊走进它的怀抱。", "抱了一会儿，小熊想到了一个好主意。", ["heart", "hands", "happy"]],
		["call", "bear|Can we call Crab?", "咱们能给小螃蟹打电话吗？", "bunny|Look! He's waving at us!", "看！他在朝我们挥手呢！",
			"按一下电话上的小贝壳，和海边的朋友见见面。", "原来小螃蟹也想大家了，正举着小旗约大家赛跑呢！", ["shell", "wave", "crab"]],
	]],
	["move", "接力拍手", "起点挥挥手，终点拍拍手，两个朋友笑成一团。", [
		["wave", "bunny|Wave if you're ready!", "准备好了就挥挥手！", "bear|I'm ready! Let's go!", "我准备好啦！出发！",
			"小螃蟹举起了旗子，帮小熊挥挥手，跑出第一棒。", "小熊跑得飞快，把接力棒交给了小兔。", ["wave", "run", "crab"]],
		["leap", "bear|Jump over the puddles!", "跳过小水坑！", "bunny|One jump, two jumps!", "跳一下，跳两下！",
			"小兔接棒啦！点点小兔，带它跳过两个水坑。", "两只长耳朵先一步冲过了终点线。", ["jump", "puddle", "run"]],
		["high_five", "bunny|High five!", "来击个掌！", "bear|We did it!", "我们做到了！",
			"跑到终点啦，让两只举起来的小手拍在一起。", "啪！树上也响了一声，树干上露出三把小锁。", ["hands", "clap", "tree"]],
	]],
	["abc", "树洞钥匙", "三把字母钥匙一起开门，树洞里有个小家！", [
		["apple_key", "bear|A is for apple. Shake the tree!", "苹果的英文以 A 开头。摇摇树！", "bunny|An apple key fell out!", "掉下来一把苹果钥匙！",
			"摇一摇挂满苹果的树，让第一把钥匙落下来。", "咔！第一把锁开了，树下滚出一只球。", ["A", "apple", "tree", "key"]],
		["ball_key", "bunny|B is for ball. Catch it!", "球的英文以 B 开头。接住它！", "bear|A key inside a ball!", "球里面藏着一把钥匙！",
			"那只弹来弹去的小球，快用篮子接住它。", "咔！第二把锁开了，树洞里传来一声喵。", ["B", "ball", "basket", "key"]],
		["cat_key", "bear|C is for cat. Where's Cat?", "猫的英文以 C 开头。小猫呢？", "bunny|She's got the last key!", "最后一把钥匙在她那儿！",
			"哪丛叶子里露出一对猫耳朵？请小猫出来开门吧。", "咔！树洞里是小猫的家，窗外还停着一条小船。", ["C", "cat", "key", "boat", "door"]],
	]],
	["jkl", "字母风帆", "字母拼起船帆，海风鼓起腮帮子，呼！", [
		["juice_patch", "bunny|J is for juice. Want some?", "果汁的英文以 J 开头。来点吗？", "bear|Yes, please! What's this?", "好呀，谢谢！这是什么？",
			"小船长口渴了，把果汁递给小熊。", "果汁盒上飘下一块小布片，正好补在船帆上。", ["J", "juice", "milk", "boat"]],
		["kite_patch", "bear|K is for kite. Pull it in!", "风筝的英文以 K 开头。收线啦！", "bunny|Our kite can be a sail!", "咱们的风筝能当船帆！",
			"船帆还缺一角，转动线轴，把风筝收回来。", "风筝补好了船帆，可小船一动也不动。", ["K", "kite", "boat"]],
		["lion_wind", "bunny|L is for lion. Can he blow?", "狮子的英文以 L 开头。他会吹气吗？", "bear|Whoosh! Off to the moon!", "呼！向月亮出发！",
			"拍拍小狮子鼓起的脸颊，请他帮忙吹一口气。", "风把小船吹过了海面，又吹上了星星河。", ["L", "lion", "boat", "moon"]],
	]],
	["stu", "月亮晚安信", "星星把字母送到月亮手心，轻轻说晚安。", [
		["star_seal", "bear|S is for star. Catch one!", "星星的英文以 S 开头。接一颗！", "bunny|A star for our letter!", "给咱们的信贴颗星星！",
			"给月亮写封晚安信，接一颗小星星封好信口。", "这封信想飞得高高的，谁能送它一程呢？", ["S", "star", "moon", "star sticker"]],
		["yo_mail", "bunny|Y is for yo-yo. Up you go!", "悠悠球的英文以 Y 开头。上去吧！", "bear|A letter for the moon!", "给月亮的信送到啦！",
			"往上提一提悠悠球，把信送到月亮手里。", "月亮拆开信，里面躺着一匹打哈欠的小斑马。", ["Y", "yo-yo", "moon", "up"]],
		["sleep", "bear|Z is for zebra. Is she sleepy?", "斑马的英文以 Z 开头。她困了吗？", "bunny|Shh. Good night, little zebra.", "嘘。晚安，小斑马。",
			"把星星小毯子拉好，给小斑马盖上。", "月亮回了一封星星信。天一亮，谁又要去做客啦？", ["Z", "zebra", "blanket", "moon", "star sticker"]],
	]],
]

static func books() -> Array:
	var result := []
	for story in STORIES:
		var pages := []
		for row in story[3]:
			var line := String(row[1]).split("|")
			var reply := String(row[3]).split("|")
			var tell := [row[1], row[5]]
			if pages.is_empty():
				tell.push_front(story[2])
			pages.append({
				"scene": row[0], "en": line[1], "caption": row[2], "en_after": reply[1], "after": row[4],
				"tell": tell, "help": [row[5]], "done": [row[3], row[6]],
				"actor": line[0], "reply": reply[0], "words": row[7].duplicate(),
			})
		result.append({"id": story[0], "title": story[1], "pages": pages})
	return result

static func voices() -> Dictionary:
	var lines := {}
	for story in STORIES:
		lines[story[2]] = "heart"
		for row in story[3]:
			# 角色英文在录制时按竖线前的角色分流。触摸实物则用词典里的英语老师原声。
			lines[row[1]] = "guide"
			lines[row[3]] = "guide"
			lines[row[5]] = "sprout"
			lines[row[6]] = "heart"
			for word in row[7]:
				lines[word] = "guide"
	return lines
