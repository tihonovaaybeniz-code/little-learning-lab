extends RefCounted
## 复听栏的中文帮助按完整句意编写，与课堂评分和开场语音分离。
const Lex:=preload("res://english/lexicon.gd")
const Stories:=preload("res://english/stories.gd")
const Sounds:=preload("res://english/sounds.gd")
const Conversations:=preload("res://english/conversations.gd")
const HouseScript:=preload("res://english/dollhouse/script.gd")
const SENTENCES:={
	"hello":"你好，小兔！","morning":"早上好，小熊！","bye":"再见，小兔！",
	"please":"请给我一份礼物。","thanks":"谢谢你送我礼物！","welcome":"不客气！",
	"cat":"小猫在哪儿？","dog":"小狗在哪儿？","rabbit":"小兔子在哪儿？",
	"fish":"小鱼在哪儿？","bird":"小鸟在哪儿？","frog":"小青蛙在哪儿？",
	"apple":"请给我一个苹果。","banana":"请给我一根香蕉。","pear":"请给我一个梨。",
	"orange":"请给我一个橙子。","strawberry":"请给我一颗草莓。","grapes":"请给我些葡萄。",
	"red":"我们把它涂成红色吧。","yellow":"我们把它涂成黄色吧。","blue":"我们把它涂成蓝色吧。",
	"green":"我们把它涂成绿色吧。","pink":"我们把它涂成粉色吧。","purple":"我们把它涂成紫色吧。",
	"ball":"把球收好。","car":"把小汽车收好。","kite":"把风筝收好。",
	"teddy":"把玩具熊收好。","doll":"把玩偶收好。","drum":"把鼓收好。",
	"milk":"请给我些牛奶。","water":"请给我些水。","juice":"请给我些果汁。",
	"bread":"请给我些面包。","egg":"请给我一个鸡蛋。","cake":"请给我些蛋糕。",
	"eyes":"让我看看你的眼睛。","nose":"摸摸你的鼻子。","mouth":"让我看看你的嘴巴。",
	"ears":"摸摸你的耳朵。","hands":"让我看看你的双手。","feet":"让我看看你的双脚。",
	"hat":"戴上帽子。","shirt":"穿上上衣。","shoes":"穿上鞋子。",
	"scarf":"围上围巾。","coat":"穿上外套。","socks":"穿上袜子。",
	"sunny":"今天是晴天。","rainy":"今天下雨了。","snowy":"今天下雪了。",
	"windy":"外面刮风了。","cloudy":"今天是多云天气。","rainbow":"我看到一道彩虹！",
	"tree":"看看那棵树。","flower":"看看那朵花。","leaf":"看看那片叶子。",
	"bee":"看看那只蜜蜂。","butterfly":"看看那只蝴蝶。","snail":"看看那只蜗牛。",
	"one":"一枚贝壳。","two":"两枚贝壳。","three":"三枚贝壳。","four":"四枚贝壳。","five":"五枚贝壳。",
	"shell":"捡一枚贝壳。","bus":"我们坐公交车吧。","train":"我们坐火车吧。","boat":"我们坐船吧。",
	"plane":"我们坐飞机吧。","rocket":"我们坐火箭吧。","truck":"我们坐卡车吧。",
	"in":"把球放进箱子里。","on":"把球放在箱子上面。","under":"把球放在箱子下面。",
	"next":"把球放在箱子旁边。","up":"把球向上移。","down":"把球向下移。",
	"happy":"我很开心！","sad":"我很难过。","sleepy":"我困了。","hungry":"我饿了。","cold":"我冷。","hot":"我热。",
	"wave":"挥挥手。","clap":"拍拍手。","jump":"一起跳吧！","run":"一起跑吧！","turn":"转个身。","stop":"停！",
	"icecream":"请给我冰激凌。","lion":"我看到一头狮子。","queen":"我看到一位女王。",
	"sun":"我看到太阳了。","umbrella":"我看到一把伞。","violin":"我看到一把小提琴。",
	"xray":"我看到一张X光片。","yoyo":"我看到一个悠悠球。","zebra":"我看到一匹斑马。"
}
const CONVERSATIONS:={
	"Here you are.":"给你。","Is that a dog?":"那是一只狗吗？","Yes, it is.":"是的。","Can it swim?":"它会游泳吗？",
	"Yes, it can.":"它会。","Can it fly?":"它会飞吗？","Would you like an apple?":"你想吃个苹果吗？",
	"Yes, please.":"好呀，谢谢。","Would you like a pear?":"你想吃个梨吗？","No, thank you.":"不用了，谢谢。",
	"What would you like?":"你想要什么？","What color is it?":"它是什么颜色？","It's red.":"它是红色。",
	"Is it blue?":"它是蓝色的吗？","What's your favorite color?":"你最喜欢什么颜色？","Pink!":"粉色！",
	"Can I have the ball?":"能把球给我吗？","Can I play, too?":"我也能一起玩吗？","Of course!":"当然啦！",
	"Let's play the drum.":"我们来敲鼓吧。","Good idea!":"好主意！","Are you thirsty?":"你渴了吗？",
	"Yes, I am.":"是呀。","Would you like some cake?":"想吃点蛋糕吗？","What can you see?":"你能看到什么？",
	"I can see a bird.":"我能看到一只鸟。","What can you hear?":"你能听到什么？","I can hear a drum.":"我能听到鼓声。",
	"Can you jump?":"你会跳吗？","Yes, I can!":"我会！","Where's my shirt?":"我的上衣在哪里？","Here it is.":"在这儿。",
	"Can I wear this hat?":"我能戴这顶帽子吗？","Yes, you can.":"可以呀。","Do you like my coat?":"你喜欢我的外套吗？",
	"I love it!":"我特别喜欢！","How's the weather?":"天气怎么样？","Is it raining?":"在下雨吗？",
	"Let's play in the snow!":"我们去雪地里玩吧！","Great!":"太棒了！","I see a tree.":"我看到一棵树。",
	"Is that a bee?":"那是一只蜜蜂吗？","Do you like flowers?":"你喜欢花吗？","Yes, I do.":"我喜欢。",
	"What's this?":"这是什么？","It's a shell.":"这是一枚贝壳。","How many shells?":"有几枚贝壳？",
	"Can you count to five?":"你能数到五吗？","One, two, three, four, five.":"一、二、三、四、五。",
	"How do we get there?":"我们怎么去那里？","Can a plane fly?":"飞机会飞吗？","Are you ready?":"准备好了吗？",
	"Ready!":"准备好啦！","Where's the ball?":"球在哪儿？","It's in the box.":"球在箱子里面。",
	"Is it on the box?":"球在箱子上面吗？","It's under the box.":"球在箱子下面。",
	"How are you?":"你还好吗？","Are you cold?":"你冷吗？","Are you hungry?":"你饿了吗？",
	"Ready, set, go!":"各就各位，预备，跑！","Can you clap?":"你会拍手吗？","Let's go!":"出发吧！",
	"gift":"礼物","ribbon":"缎带","cloud":"云朵","basket":"篮子","box":"箱子","star":"星星","moon":"月亮",
	"door":"门","heart":"爱心","blanket":"毯子","puddle":"小水坑","rain":"雨"
}
static var translations:={}

static func is_english(key:String) -> bool:
	return not key.is_empty() and key.unicode_at(0)<128

static func _index() -> void:
	for id in Lex.WORDS:
		var row:Array=Lex.WORDS[id]
		translations[row[0]]=row[1]
		translations[row[3]]=SENTENCES[id]
	translations.merge(CONVERSATIONS,true)
	for letter in Lex.ABC:translations[letter]="字母 "+letter
	translations.merge(Conversations.lines())
	translations.merge(HouseScript.translations())
	for info in Sounds.EXTRA.values():translations[info[0]]=info[1]
	for row in Sounds.PAIRS:translations[row[2]]=row[3]
	for book in Stories.BOOKS:
		translations[book[2]]=book[1]
		for page in book[4]:
			translations[Stories.voice(page,false)]=page[4]
			translations[Stories.voice(page,true)]=page[6]

static func echo(key:String) -> Dictionary:
	if not is_english(key):return {}
	if translations.is_empty():_index()
	if not translations.has(key):return {}
	return {"key":key,"text":key.get_slice("|",1) if key.contains("|") else key,"zh":translations[key]}
