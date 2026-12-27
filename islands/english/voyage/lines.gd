extends RefCounted
## 每列车只换一个开头。韵尾只写在站牌上，所有英文录音都读完整单词或自然句。
## 每站含站名、开场、收尾、三个动作和两名来访者。访客尽量与同位置的伙伴首字母相同，或共享末音，韵尾不同。
## 每个动作依次为整词、词义、手势、英语请求、中文示范、英语例句和译文。

const STOPS:=[
	["at","小猫的午觉",
		["bunny|Where can the cat sleep?","小猫可以睡在哪儿呢？"],
		["bear|Sweet dreams, little cat!","做个好梦，小猫！"],[
		["cat","小猫","up","bear|Help the cat jump.","让小猫向上跳一跳。","The cat can jump!","小猫会跳！"],
		["hat","宽檐帽","up","bunny|Lift the hat.","把这顶帽子往上提。","A butterfly is under the hat!","帽子下面有只蝴蝶！"],
		["mat","垫子","right","bear|Roll out the mat.","把垫子往右铺开。","The cat is on the mat.","小猫在垫子上。"]],
		["cap","hot"]],
	["an","野餐车出发",
		["bear|Let's pack for a picnic!","我们收拾东西去野餐吧！"],
		["bunny|Off we go to the park!","出发去公园喽！"],[
		["fan","风扇","spin","bunny|Spin the toy fan.","转一转玩具风扇。","The fan is spinning.","风扇转起来了。"],
		["pan","平底锅","up","bear|Flip the pancake.","往上一抛，给松饼翻个面。","The pancake is in the pan.","松饼在平底锅里。"],
		["van","厢式小汽车","right","bunny|Push the van.","把小汽车往右推。","The van is ready to go!","小汽车准备好出发了！"]],
		["fit","pen"]],
	["ap","树荫下的梦",
		["bunny|Let's find a shady spot.","我们找个阴凉的地方吧。"],
		["bear|It's so quiet under this tree.","这棵树下真安静。"],[
		["map","地图","right","bear|Open the map.","把地图往右展开。","The map shows a park.","地图上有一座公园。"],
		["cap","鸭舌帽","down","bunny|Put on the cap.","把鸭舌帽往下戴好。","I like this blue cap.","我喜欢这顶蓝色的鸭舌帽。"],
		["nap","小睡","down","bear|Pull down the shade.","把遮阳帘往下拉。","The bear takes a nap.","小熊睡了个午觉。"]],
		["mop","cat"]],
	["en","小鸡点名",
		["bear|How many chicks are coming?","会有多少只小鸡来呢？"],
		["bunny|Welcome, little chicks!","欢迎你们，小鸡们！"],[
		["hen","母鸡","wave","bunny|Flap your wings, little hen!","左右挥一挥母鸡的翅膀。","The hen has two wings.","母鸡有两只翅膀。"],
		["pen","钢笔","right","bear|Move the pen.","把钢笔往右移。","I can write with a pen.","我会用钢笔写字。"],
		["ten","十","tap","bunny|Tap the eggs.","点一点鸡蛋。","There are ten chicks!","有十只小鸡！"]],
		["hat","pan"]],
	["et","空中星星秀",
		["bunny|Look up! It's an air show!","抬头看！有飞行表演！"],
		["bear|We caught a falling star!","我们接住了一颗落下来的星星！"],[
		["jet","喷气式飞机","right","bear|Fly the jet.","让喷气式飞机向右飞。","The jet flies high.","喷气式飞机飞得真高。"],
		["wet","湿的","down","bunny|Make it rain.","把小雨点往下拉。","The umbrella is wet.","雨伞湿了。"],
		["net","网兜","up","bear|Catch the star in the net.","把网兜往上举，接住星星。","The star is in the net!","星星在网兜里！"]],
		["sit","hat"]],
	["ig","小猪的花园",
		["bear|Can we grow a flower?","我们能种出一朵花吗？"],
		["bunny|A flower for our garden!","花园里有花啦！"],[
		["pig","小猪","wave","bunny|Wiggle the pig's nose.","左右动一动小猪的鼻子。","The pig has a pink nose.","小猪有个粉红色的鼻子。"],
		["dig","挖","down","bear|Dig a hole.","把小铲子往下按，挖个坑。","Pigs like to dig.","小猪喜欢挖土。"],
		["big","大的","up","bunny|Help the flower grow.","往上拉，让花朵长大。","Look at that big flower!","看那朵大花！"]],
		["pen","dip"]],
	["it","小熊鼓手",
		["bunny|Our drummer needs a seat.","我们的小鼓手需要一个座位。"],
		["bear|What a wonderful show!","多精彩的表演呀！"],[
		["sit","坐下","down","bear|Help the bear sit down.","把小熊往下放，让它坐好。","I can sit on this stool.","我能坐在这张凳子上。"],
		["fit","大小合适","down","bunny|Slide the star into place.","把星星往下放进凹槽。","The star is a perfect fit.","星星放进去正合适。"],
		["hit","敲打","tap","bear|Hit the drum.","轻轻敲一下鼓面。","I can hit the drum!","我会敲鼓！"]],
		["sip","fan"]],
	["ip","野餐小背包",
		["bear|It's time for a snack!","该吃点心啦！"],
		["bunny|All packed up again!","又收拾好啦！"],[
		["dip","蘸一蘸","down","bunny|Dip the strawberry in the yogurt.","把草莓往下放，蘸一蘸酸奶。","I like to dip my fruit in yogurt.","我喜欢用水果蘸酸奶。"],
		["sip","小口喝","up","bear|Take a sip of juice.","沿着吸管往上滑，喝一小口果汁。","Just a little sip!","只喝一小口！"],
		["zip","拉上拉链","up","bunny|Zip up the bag.","把背包的拉链往上拉。","I can zip up my bag.","我会拉好背包的拉链。"]],
		["dig","sit"]],
	["op","陀螺舞会",
		["bunny|Let's get ready to dance!","我们准备跳舞吧！"],
		["bear|What a happy dance!","跳得真开心！"],[
		["mop","拖把","wave","bear|Mop the floor.","让拖把左右擦一擦。","The mop is soft.","拖把软软的。"],
		["top","陀螺","spin","bunny|Spin the top.","转一转陀螺。","The top spins fast!","陀螺转得真快！"],
		["hop","蹦跳","up","bear|Help the rabbit hop.","让小兔往上蹦。","The rabbit can hop.","小兔会蹦。"]],
		["map","ten"]],
	["ot","圆点汤锅",
		["bear|What's cooking in the kitchen?","厨房里在煮什么呀？"],
		["bunny|Let's wait for the soup to cool.","我们等汤凉一点吧。"],[
		["pot","汤锅","up","bunny|Lift the lid.","把玩具锅盖往上提。","There's soup in the pot.","锅里有汤。"],
		["dot","圆点","tap","bear|Paint a dot on the pot.","给玩具锅点上一个圆点。","I see a yellow dot.","我看到了一个黄色的圆点。"],
		["hot","热的","wave","bunny|Fan the hot soup.","左右摇动扇子，给汤扇扇风。","The soup is still hot.","汤还是热的。"]],
		["pan","dig"]],
	["ug","瓢虫茶会",
		["bunny|We have a tiny visitor!","我们来了一位小小的客人！"],
		["bear|Thank you for visiting us!","谢谢你来看我们！"],[
		["bug","小虫子","up","bear|Help the bug fly.","让小瓢虫向上飞。","The bug has six legs.","小虫子有六条腿。"],
		["rug","小地毯","wave","bunny|Shake the rug.","左右抖一抖小地毯。","The rug is clean.","小地毯干净啦。"],
		["mug","马克杯","spin","bear|Stir the milk.","把勺子转一转，搅一搅牛奶。","There's milk in the mug.","马克杯里有牛奶。"]],
		["big","rub"]],
	["un","晨光送餐",
		["bear|Let's take breakfast to the farm!","我们给农场送早餐吧！"],
		["bunny|Breakfast is here!","早餐送到啦！"],[
		["sun","太阳","up","bunny|Wake up, sun!","把太阳往上推。","The sun comes up.","太阳升起来了。"],
		["bun","小圆面包","up","bear|Open the bread box.","把面包盒往上掀开。","Here's a warm bun.","这儿有一个温热的小圆面包。"],
		["run","跑","right","bunny|Run, little dog!","让小狗向右跑。","The dog can run fast!","小狗跑得真快！"]],
		["sit","bug"]],
	["ut","松鼠的窗花",
		["bunny|Let's decorate the little house.","我们来装饰这座小房子吧。"],
		["bear|A shining star for our window!","窗户上有一颗闪亮的星星！"],[
		["hut","小木屋","right","bear|Open the window.","把小木屋的窗户向右推开。","A squirrel lives in the hut.","一只松鼠住在小木屋里。"],
		["nut","坚果","right","bunny|Roll the nut to the squirrel.","把坚果往右滚，送给松鼠。","The squirrel has a nut.","松鼠有一颗坚果。"],
		["cut","剪出","down","bear|Cut out a star.","往下按玩具压花器，剪出一颗星星。","We can cut out a paper star.","我们能剪出一颗纸星星。"]],
		["hot","net"]],
	["ub","泡泡浴室",
		["bear|It's bath time for the little bear!","小熊该洗澡啦！"],
		["bunny|All clean and ready for bed!","洗干净，可以睡觉啦！"],[
		["cub","小熊崽","wave","bunny|Wave to the bear cub.","左右挥挥手，和小熊崽打招呼。","The cub waves back.","小熊崽也挥了挥手。"],
		["tub","浴缸","tap","bear|Fill the tub with bubbles.","点一点浴缸，放出泡泡。","The tub is full of bubbles!","浴缸里满是泡泡！"],
		["rub","擦一擦","wave","bunny|Rub the towel over the toy bear.","用毛巾左右擦擦玩具熊。","I can rub the bear dry.","我能把小熊擦干。"]],
		["cut","top"]]
]

const GUIDE:={
	"start":"小小列车长，听一听，找找舞台上的玩具。",
	"find":"点一点你听到的玩具。按住不放，可以先听一听。",
	"reveal":"看，小手指的就是它。",
	"act":"跟着小手动一动，也可以直接点一下。",
	"change":"换掉第一块积木，听听会变成什么。",
	"first":"把发光的积木送到第一节车厢。",
	"same":"开头变了，后面听起来还是一样的。",
	"build":"给三节车厢装上积木。可以拖，也可以点。",
	"load":"把这一块，放在发光的车厢里。",
	"compare":"听一听，谁和中间的朋友结尾声音一样？",
	"join":"把发光的朋友送到中间来，也可以点一下。",
	"pair":"听，它们的结尾声音一样！",
	"ready":"点点小火车，让它出发吧！",
	"leave":"三件玩具上车啦！",
	"next":"再开一站，或者自己编一场演出吧。",
	"all":"每一站的灯都亮啦！想去哪里都可以。",
	"stops":"左右滑一滑，选一个想去的车站。",
	"play":"点积木换玩具，再把玩具送进车厢。",
	"seat":"点一个车厢，就能把舞台上的玩具放进去。",
	"swap":"把玩具拖到别的车厢，可以换座位。",
	"lift":"把车上的玩具往下拖，就能让它下车。",
	"show":"准备好啦？点火车头，演出就开始了。",
	"empty":"先送一个玩具上车吧。",
	"history":"这是你编的演出，左右翻一翻，再听一次吧。",
	"nodraft":"自己编一场演出，开过的小火车就会留在这里。",
	"pause":"点一下三角形，就能接着听。",
	"again":"想再听一次吗？点点小火车吧。",
	"train":"拼读列车"
}

static func entry(key:String,zh:String) -> Dictionary:
	return {"key":key,"text":key.get_slice("|",1) if key.contains("|") else key,"zh":zh}

static func stop_of(word:String) -> int:
	if word.length()!=3:return -1
	for n in STOPS.size():
		if word.substr(1)==STOPS[n][0] and word in names(n):return n
	return -1

static func names(n:int) -> Array:
	var list:=[]
	for row in STOPS[n][4]:list.append(row[0])
	return list

static func story(n:int,ending:bool=false) -> Dictionary:
	var row:Array=STOPS[n][3 if ending else 2]
	return entry(row[0],row[1])

static func row_for(word:String) -> Array:
	var n:=stop_of(word)
	if n<0:return []
	return STOPS[n][4][names(n).find(word)]

static func word_line(word:String) -> Dictionary:
	var row:=row_for(word)
	return entry(word,row[1]) if not row.is_empty() else {}

static func action(word:String) -> Dictionary:
	var row:=row_for(word)
	return entry(row[3],row[4]) if not row.is_empty() else {}

static func example(word:String) -> Dictionary:
	var row:=row_for(word)
	return entry(row[5],row[6]) if not row.is_empty() else {}

static func voices() -> Dictionary:
	var result:={}
	for text in GUIDE.values():result[text]="sprout"
	for stop in STOPS:
		result[stop[2][0]]="guide"
		result[stop[3][0]]="guide"
		for row in stop[4]:
			result[row[0]]="guide"
			result[row[3]]="guide"
			result[row[4]]="heart"
			result[row[5]]="guide"
	return result
