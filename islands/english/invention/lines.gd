extends RefCounted
## 心愿单只引用已经录好的完整句子。自由搭配也不把单词逐个拼成句子。
const INVITE:="来开听声吊车，帮小伙伴送玩具吧！"
const FIRST:="听听小兔想要什么，点一下玩具，就能送到。"
const DRIVE:="拖动吊钩，对准玩具再松手。"
const CREATE:="选个玩具，换个颜色，再选一个还是两个。"
const PICK_TOPIC:="想送哪一组玩具？"
const FOOT:={"topics":"选心愿","make":"我来编","previous":"上一张","again":"再送一次","next":"下一张",
	"listen":"听心愿","play":"开吊车","back":"继续送"}
const SHELF:=["选玩具","换颜色","选数量"]
const DESIGN:="我的心愿单"
const REPEAT:="再听一次"
const LOOK:="看图找一找"
const LISTEN:="长按玩具听名字"
const CHANGE:="点小伙伴再听一次"
const DELIVER:="把玩具送到右边"
const TRY:="点车上的玩具，玩一玩"
const TOPICS:=["找玩具","听颜色","找一对","左中右","好搭档","动起来"]
const TOYS:=["ball","car","plane","drum"]
const COLORS:=["red","blue","yellow","green"]
const WORDS:={"ball":"ball","car":"car","plane":"plane","drum":"drum","teddy":"teddy bear",
	"robot":"robot","cat":"cat","dog":"dog","train":"train"}
const NAMES:={"ball":"球","car":"小汽车","plane":"飞机","drum":"小鼓","teddy":"泰迪熊",
	"robot":"机器人","cat":"小猫","dog":"小狗","train":"小火车"}
const PAINT:={"red":"红","blue":"蓝","yellow":"黄","green":"绿"}
const UNIT:={"ball":"个","car":"辆","plane":"架","drum":"面"}
const SMALL_TALK:={
	"bunny":["bunny|Thank you!","bunny|One more, please!","bunny|Now we have two!"],
	"bear":["bear|Thank you!","bear|One more, please!","bear|One, two!"]
}
const PLAY_REPLY:={
	"roll":"bunny|Roll, roll, roll.","beat":"bear|We did it!","jump":"bear|Jump up high!",
	"fly":"bunny|Look at those wings!","spin":"bear|Round and round!","bounce":"bear|Here it comes!"
}

# 每种玩具按红蓝黄绿排列。每行都是同一位朋友提出单件、双件请求。
const MENU:=[
	["bunny|A red ball, please.","bunny|Two red balls, please."],
	["bunny|A blue ball, please.","bunny|Two blue balls, please."],
	["bear|Can I have a yellow ball?","bear|Can I have two yellow balls?"],
	["bear|I'd like a green ball.","bear|I'd like two green balls."],
	["bunny|A red car, please.","bunny|Two red cars, please."],
	["bear|I'd like a blue car.","bear|I'd like two blue cars."],
	["bear|A yellow car, please.","bear|Two yellow cars, please."],
	["bunny|Can I have a green car?","bunny|Can I have two green cars?"],
	["bear|Can I have a red plane?","bear|Can I have two red planes?"],
	["bunny|I'd like a blue plane.","bunny|I'd like two blue planes."],
	["bunny|A yellow plane, please.","bunny|Two yellow planes, please."],
	["bear|A green plane, please.","bear|Two green planes, please."],
	["bear|I'd like a red drum.","bear|I'd like two red drums."],
	["bunny|A blue drum, please.","bunny|Two blue drums, please."],
	["bunny|Can I have a yellow drum?","bunny|Can I have two yellow drums?"],
	["bear|A green drum, please.","bear|Two green drums, please."]
]

# 语义和操作区分开。只说物名就接受任意颜色，左右一律以孩子看见的排列为准。
# 普通行依次是英文、中文、需要的物件、货台上从左到右的实物，最后可选方位或动作。
const ORDERS:=[
	["bunny|A toy car, please.","请给我一辆小汽车。",["car"],["ball.blue","car.red","teddy"]],
	["bear|Can I have my teddy bear?","能把泰迪熊给我吗？",["teddy"],["car.blue","drum.red","teddy"]],
	["bunny|I'd like a drum.","我想要一面小鼓。",["drum"],["drum.yellow","plane.blue","cat"]],
	["bear|Can I have the plane?","能把飞机给我吗？",["plane"],["train","dog","plane.green"]],
	["bunny|Can I have the ball?","能把球给我吗？",["ball"],["ball.yellow","robot","car.green"]],
	["bear|Could you bring me the robot?","能帮我把机器人送来吗？",["robot"],["cat","robot","train"]],
	# 单件颜色单与自制心愿共用原句，避免相同请求重复录音。
	[0,["ball.blue","ball.yellow","ball.red"]],
	[10,["car.blue","car.red","car.green"]],
	[20,["plane.green","plane.yellow","plane.blue"]],
	[30,["drum.red","drum.yellow","drum.green"]],
	[2,["car.blue","ball.blue","ball.green","drum.yellow"]],
	[8,["car.red","car.blue","ball.red","plane.green"]],
	["bear|Two cars, please.","请给我两辆小汽车。",["car","car"],["car.red","cat","car.blue"]],
	["bunny|I'd like two balls.","我想要两个球。",["ball","ball"],["drum.red","ball.blue","ball.yellow"]],
	["bear|Can I have two planes?","能给我两架飞机吗？",["plane","plane"],["plane.blue","plane.red","car.green","train"]],
	["bunny|Two teddy bears, please.","请给我两只泰迪熊。",["teddy","teddy"],["robot","teddy","cat","teddy"]],
	["bear|I'd like two drums.","我想要两面小鼓。",["drum","drum"],["drum.red","drum.blue","plane.red","drum.yellow"]],
	["bunny|Can I have two robots?","能给我两个机器人吗？",["robot","robot"],["robot","dog","robot","robot"]],
	["bunny|Pick up the car on the left.","请吊起左边的小汽车。",["car"],["car.red","car.yellow","car.blue"],0],
	["bear|The ball on the right, please.","请给我右边的球。",["ball"],["ball.yellow","ball.blue","ball.green"],2],
	["bunny|Can I have the plane in the middle?","能把中间的飞机给我吗？",["plane"],["plane.red","plane.blue","plane.yellow"],1],
	["bear|Pick up the drum on the right.","请吊起右边的小鼓。",["drum"],["drum.green","drum.yellow","drum.red"],2],
	["bunny|The robot in the middle, please.","请给我中间的机器人。",["robot"],["robot","robot","robot"],1],
	["bear|Can I have the teddy bear on the left?","能把左边的泰迪熊给我吗？",["teddy"],["teddy","teddy","teddy"],0],
	["bunny|A car and a plane, please.","请给我一辆小汽车和一架飞机。",["car","plane"],["plane.yellow","drum.green","car.blue","robot"]],
	["bear|Can I have a ball and a drum?","能给我一个球和一面鼓吗？",["ball","drum"],["drum.yellow","ball.red","plane.green","ball.blue"]],
	["bunny|A robot and a teddy bear, please.","请给我一个机器人和一只泰迪熊。",["robot","teddy"],["cat","teddy","dog","robot"]],
	["bear|A red car and a blue ball, please.","请给我红色小汽车和蓝色球。",["car.red","ball.blue"],["ball.red","car.red","car.blue","ball.blue"]],
	["bunny|A yellow drum and a green plane, please.","请给我黄色小鼓和绿色飞机。",["drum.yellow","plane.green"],["plane.green","drum.green","drum.yellow","plane.yellow"]],
	["bear|A blue car and a green car, please.","请给我一辆蓝色和一辆绿色的小汽车。",["car.blue","car.green"],["car.green","car.blue","car.red","car.yellow"]],
	["bunny|Roll the ball!","让球滚起来！",["ball"],["cat","ball.red","plane.yellow"],"roll"],
	["bear|Hit the drum.","敲一敲小鼓。",["drum"],["drum.blue","car.red","train"],"beat"],
	["bear|Help the cat jump.","让小猫跳起来。",["cat"],["robot","dog","cat"],"jump"],
	["bunny|Fly the plane!","让飞机飞起来！",["plane"],["car.green","plane.yellow","ball.blue"],"fly"],
	["bear|Make the robot spin!","让机器人转圈圈！",["robot"],["robot","teddy","drum.green"],"spin"],
	["bear|Bounce the ball!","让球弹起来！",["ball"],["car.red","drum.blue","ball.green"],"bounce"]
]

static func voices() -> Dictionary:
	var result:={}
	for line in [INVITE,FIRST,DRIVE,CREATE]:result[line]="guide"
	for line in WORDS.values()+COLORS+["one","two"]+PLAY_REPLY.values():result[line]="guide"
	for row in SMALL_TALK.values()+MENU:
		for line in row:result[line]="guide"
	for row in ORDERS:
		if row[0] is String:result[row[0]]="guide"
	return result
