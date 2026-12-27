extends RefCounted
const Lex := preload("res://english/lexicon.gd")
const Stories:=preload("res://english/stories.gd")
const Sounds:=preload("res://english/sounds.gd")
const Conversations:=preload("res://english/conversations.gd")
const HouseScript:=preload("res://english/dollhouse/script.gd")

static func voices() -> Array:
	var list:=Lex.voices()
	for line in Stories.voices()+Sounds.voices()+Conversations.voices()+HouseScript.voices():
		if line not in list:list.append(line)
	return list


# 玩法、范围、关名和给家长的学习目标分开，允许相同语料在不同情境中迁移。
# a / b 各取三项，* 为整体，数字按照主题词表一基选取。字母区单独分组三轮。
const PROGRAM := [
	["hello","初见广场","heart","hello morning bye please thanks welcome",[
		["gesture","a","和我打招呼","在挥手、日出和告别的动作中听懂三种问候。"],
		["open","b","礼物里的话","听懂请、谢谢和不客气的使用情境。"],
		["hide","a","太阳来敲门","听问候语，关联见面、早晨和离别。"],
		["gesture","b","有礼貌的手","在送礼时用手势练习礼貌表达。"],
		["show","*","送礼小剧场","跟随两位朋友演练打招呼、请求和回应。"],
		["train","*","朋友旅行团","从语音辨认六种常用问候和礼貌表达。"],
	]],
	["pets","伙伴牧场","kitty","cat dog rabbit fish bird frog",[
		["open","a","谁住小木屋","听辨猫、狗和兔子的英语名称。"],
		["open","b","荷塘边的客人","听辨鱼、鸟和青蛙的英语名称。"],
		["hunt","*","牧场寻踪","移动放大镜，在牧场辨认六位动物朋友。"],
		["hide","*","谁在叫我","按寻找动物的英文问句找到它。"],
		["show","*","它会飞吗","听懂关于动物特征的简单问答。"],
		["train","*","回家小火车","听动物名称，依次接乘客上车。"],
	]],
	["fruit","水果小铺","hoppy","apple banana pear orange strawberry grapes",[
		["open","a","打开果篮","认识苹果、香蕉和梨的英语名称。"],
		["open","b","香甜新朋友","认识橙子、草莓和葡萄的英语名称。"],
		["give","a","小兔买水果","用实物理解带有礼貌用语的点单。"],
		["give","b","小熊也来啦","根据请求送出单个或一串水果。"],
		["show","*","尝一尝好吗","分辨接受和婉拒的英语回应。"],
		["give","*","开张小店长","混合六种水果，独立完成英语点单。"],
	]],
	["colors","彩虹花园","pretty","red yellow blue green pink purple",[
		["open","a","三色泡泡","听辨红、黄、蓝三种颜色。"],
		["open","b","花园调色师","听辨绿、粉、紫三种颜色。"],
		["mix","a","让花开起来","按照颜色指令为花朵涂色。"],
		["mix","b","漂亮的新花","用绿、粉、紫三色完成涂色请求。"],
		["show","*","喜欢什么色","跟随对话说出喜欢的颜色。"],
		["mix","*","彩虹大花园","在六种颜色中按语音选色，完成一座花园。"],
	]],
	["toys","玩具小屋","giggle","ball car kite teddy doll drum",[
		["open","a","球儿弹一弹","通过翻找玩具认识球、汽车和风筝。"],
		["open","b","鼓声咚咚","认识玩具熊、玩偶和鼓。"],
		["hunt","*","躲藏的玩具","用放大镜找出听到的玩具。"],
		["pack","b","玩具要回家","听懂收起玩具的简单指令。"],
		["show","*","一起玩好吗","练习借用玩具和邀请朋友。"],
		["pack","*","整理小能手","按指令把六件玩具依次收进箱子。"],
	]],
	["cafe","野餐食堂","happy","milk water juice bread egg cake",[
		["open","a","三杯饮料","听辨牛奶、水和果汁的名称。"],
		["open","b","野餐点心","认识面包、鸡蛋和蛋糕。"],
		["pour","a","小小饮料师","听懂饮料点单，亲手给朋友倒饮料。"],
		["give","b","点心端上桌","按礼貌的英语请求递出食物。"],
		["show","*","口渴了吗","感知询问需要与礼貌应答的英语。"],
		["give","*","野餐开饭啦","听懂饮品和点心的英语点单，按顺序递给朋友。"],
	]],
	["body","健康乐园","scrub","eyes nose mouth ears hands feet",[
		["open","a","小脸照镜子","认识眼睛、鼻子和嘴巴。"],
		["open","b","拍拍小手","认识耳朵、双手和双脚。"],
		["body","a","小熊捉迷藏","听语言指令在小熊脸上找出五官。"],
		["body","b","耳朵在哪里","从指令中找出身体两边成对的部位。"],
		["show","*","我能听见","理解看、听和跳的日常英语问答。"],
		["body","*","小熊体操课","独立听辨六个身体部位，任一侧都可操作。"],
	]],
	["clothes","换装衣橱","charm","hat shirt shoes scarf coat socks",[
		["open","a","春天的衣服","认识帽子、上衣和鞋子。"],
		["open","b","冬天的衣服","认识围巾、外套和袜子。"],
		["dress","a","春游去","听懂穿戴指令，给小兔搭配春装。"],
		["dress","b","出门看雪","听懂保暖衣物的英语说法。"],
		["show","*","我的新衣裳","练习找衣物、询问和表达喜欢。"],
		["dress","*","换装发布会","在同一衣橱中认全六件服饰并穿搭。"],
	]],
	["weather","云朵气象站","snow","sunny rainy snowy windy cloudy rainbow",[
		["open","a","晴雨雪","认识晴天、雨天和雪天。"],
		["open","b","风从哪儿来","认识刮风、多云以及彩虹。"],
		["weather","a","小小预报员","根据听到的天气为天空添加太阳、雨、雪。"],
		["weather","b","雨后彩虹","按照语音切换风、云和彩虹。"],
		["show","*","天气怎么样","模仿询问天气和简单应答。"],
		["weather","*","会变的天空","在六种天气和自然现象中听辨完整短句。"],
	]],
	["garden","花园探险","flitter","tree flower leaf bee butterfly snail",[
		["open","a","种下小花园","听辨树、花、树叶。"],
		["open","b","花间小访客","听辨蜜蜂、蝴蝶、蜗牛。"],
		["hunt","b","花园侦探","用放大镜寻找英语里的三位小访客。"],
		["grow","a","绿叶小苗","在花园合适的位置安放植物。"],
		["show","*","你看到了谁","用简单句子说出看到的事物。"],
		["grow","*","热闹的花园","分辨六种花园事物，完成自己的小花园。"],
	]],
	["beach","贝壳海岸","dew","one two three four five shell",[
		["open","a","贝壳排排队","认识一到三的英文读法和数量。"],
		["open","b","小小收藏家","认识四、五和贝壳的英语说法。"],
		["count","a","捡到几枚","按英语数字取一到三枚贝壳。"],
		["count","245","多一枚少一枚","数一数再调整，理解二、四、五。"],
		["show","*","数给你听","听懂问数量的英语并跟读。"],
		["count","12345","五彩贝壳湾","根据语音独立拿取一到五枚贝壳。"],
	]],
	["travel","飞行车站","silky","bus train boat plane rocket truck",[
		["open","a","公交与小船","认识公交车、火车和小船。"],
		["open","b","天空真大","认识飞机、火箭和卡车。"],
		["ride","a","去河对岸","按语音开动不同的水陆交通工具。"],
		["ride","b","去看星星","发现不同交通工具的飞行和行驶轨迹。"],
		["show","*","怎么去呢","听英语商量出行方式。"],
		["ride","*","小镇旅行家","听完整出行建议，选择对应交通工具。"],
	]],
	["home","温暖小家","cotton","in on under next up down",[
		["open","a","球和小箱子","区分在里面、在上面、在下面。"],
		["open","b","上上下下","用球的移动理解紧挨着、向上和向下。"],
		["place","a","小球藏起来","听懂方位指令，把球放在箱子对应位置。"],
		["place","b","小球搬家","在手势中掌握位置与方向。"],
		["show","*","它在哪儿","用英语问和答球的位置。"],
		["place","*","小小魔术师","独立执行六种英语方位指令。"],
	]],
	["feelings","心情剧场","cupid","happy sad sleepy hungry cold hot",[
		["open","a","笑脸与眼泪","听懂开心、难过和困倦的表达。"],
		["open","b","小熊怎么了","听懂饥饿、冷和热的表达。"],
		["hide","a","表情魔法","把英语心情句子与面部表情对应。"],
		["care","b","小熊的需要","根据小熊的感受递出食物、衣物或凉水。"],
		["show","*","你还好吗","听懂朋友的问候，学习表达感受。"],
		["train","*","心情小火车","在情境句里听懂六种感受。"],
	]],
	["move","活力公园","rock","wave clap jump run turn stop",[
		["open","a","小手小脚","认识挥手、拍手和跳。"],
		["open","b","跑跑停停","认识跑、转身和停。"],
		["gesture","a","小兔跟我做","通过滑动和轻拍执行动作指令。"],
		["gesture","b","走跑转个圈","用动作体会英语里的跑、转和停。"],
		["show","*","你能跳吗","跟着朋友邀请别人一起运动。"],
		["gesture","*","公园大合演","将听到的六条指令和相应动作联系起来。"],
	]],
]

const LETTER_WORLDS := [
	["abc","字母森林","frog",0,9,["苹果树下","小狗和鸡蛋","帽子和冰激凌","树枝画字","大小字母桥","森林小列车"]],
	["jkl","字母港湾","knight",9,18,["果汁码头","牛奶小船","梨子与女王","沙滩画字","大小字母帆","港口小列车"]],
	["stu","字母星空","eclipse",18,26,["太阳和雨伞","星光小提琴","斑马的礼物","星光画字","大小字母星","银河小列车"]],
]

static func worlds() -> Array:
	var result:=[]
	for item in PROGRAM:
		var words:=Array(String(item[3]).split(" "))
		var lessons:=[]
		for index in item[4].size():
			var row:Array=item[4][index]
			var targets:=[]
			match row[1]:
				"a":targets=words.slice(0,3)
				"b":targets=words.slice(3,6)
				"*":targets=words.duplicate()
				_:
					for d in String(row[1]):targets.append(words[int(d)-1])
			lessons.append(_lesson(item[0],index,row[0],row[2],row[3],targets))
		result.append({"id":item[0],"name":item[1],"buddy":item[2],"lessons":lessons})
	for item in LETTER_WORLDS:
		var alphabet:Array=[]
		for j in range(item[3],item[4]):alphabet.append(Lex.ABC[j])
		var lessons:=[]
		for index in 6:
			var letters:Array=alphabet.slice(index*3,index*3+3) if index<3 else alphabet.duplicate()
			var scope:String=letters[0]+" 到 "+letters[-1]
			var mode:String=["alpha","alpha","alpha","trace","pair","sound"][index]
			var desc:String={
				"alpha":"把%s的字母名称和图中单词的首字母对应起来。",
				"trace":"跟着光点探索%s的大写轮廓，不要求笔顺。",
				"pair":"把%s的大小写字母配成对。",
				"sound":"听%s的字母名称，接对应首字母的词上车。",
			}[mode]
			lessons.append(_lesson(item[0],index,mode,item[5][index],desc%scope,letters))
		result.append({"id":item[0],"name":item[1],"buddy":item[2],"lessons":lessons})
	return result

static func _lesson(topic:String,index:int,mode:String,title:String,goal:String,targets:Array) -> Dictionary:
	return {"id":"%s_%02d"%[topic,index+1],"name":title,"topic":topic,
		"goal":goal,"mode":mode,"targets":targets}

static func extra() -> Dictionary:
	return {"id":"free","name":"小镇电台","goal":"在立体小屋里听懂生活英语，听词、点单、演对话、读绘本和复习。","buddy":"claire"}
