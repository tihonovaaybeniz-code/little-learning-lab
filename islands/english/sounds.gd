extends RefCounted
## 从自然词对听出相同的开头。英文字母名只在孩子点字母时单独播放。
## 不让语音合成器猜读孤立辅音；Q 在这组例子里连同 u，X 用两个词尾的 /ks/ 示范。
const Lex:=preload("res://english/lexicon.gd")
const PAIRS:=[
	["apple","ant","An ant on an apple!","一只蚂蚁在苹果上！"],
	["bird","ball","A bird with a ball!","一只小鸟带着一只球！"],
	["cat","car","A cat in a car!","一只猫坐在小汽车里！"],
	["dog","doll","The dog finds a doll.","小狗找到了一个玩偶。"],
	["egg","elephant","An elephant finds an egg.","大象找到了一颗蛋。"],
	["frog","fish","A frog and a fish can swim.","青蛙和鱼都会游泳。"],
	["goose","gift","A gift for a goose.","送给鹅的礼物。"],
	["hat","house","A hat on a house!","房子戴上帽子啦！"],
	["ink","insect","An insect by the ink.","墨水旁边有一只小昆虫。"],
	["juice","jam","Jam and juice for breakfast.","早餐有果酱和果汁。"],
	["kite","king","A kite for the king.","给国王的风筝。"],
	["lion","leaf","A leaf for the lion.","给狮子的叶子。"],
	["milk","moon","Milk under the moon.","月光下的牛奶。"],
	["nest","nut","A nut in a nest.","鸟巢里有一颗坚果。"],
	["octopus","olive","An olive for the octopus.","给章鱼一颗橄榄。"],
	["pig","pear","A pear for the pig.","给小猪一个梨。"],
	["queen","quiet","The queen is quiet.","女王静悄悄。"],
	["rabbit","red","A rabbit in red.","穿红衣服的兔子。"],
	["sun","socks","Socks in the sun.","太阳下的袜子。"],
	["turtle","teddy","A turtle and a teddy bear.","一只小龟和一只玩具熊。"],
	["umbrella","up","Up goes the umbrella!","雨伞撑起来啦！"],
	["violin","vase","A violin by a vase.","花瓶旁边有一把小提琴。"],
	["water","window","Water on the window.","窗上有水珠。"],
	["fox","box","A fox in a box!","箱子里有一只狐狸！"],
	["yellow","yoyo","A yellow yo-yo!","一个黄色的悠悠球！"],
	["zebra","zipper","A zipper for the zebra.","给斑马一条拉链。"]
]
const EXTRA:={
	"ant":["ant","蚂蚁","garden"],"elephant":["elephant","大象","pets"],
	"goose":["goose","鹅","pets"],"gift":["gift","礼物","hello"],
	"house":["house","房子","home"],"ink":["ink","墨水","colors"],
	"insect":["insect","昆虫","garden"],"jam":["jam","果酱","cafe"],
	"king":["king","国王","toys"],"moon":["moon","月亮","weather"],
	"nest":["nest","鸟巢","garden"],"nut":["nut","坚果","fruit"],
	"octopus":["octopus","章鱼","beach"],"olive":["olive","橄榄","fruit"],
	"pig":["pig","猪","pets"],"quiet":["quiet","安静的","move"],
	"turtle":["turtle","龟","beach"],"vase":["vase","花瓶","home"],
	"window":["window","窗户","home"],"fox":["fox","狐狸","pets"],
	"box":["box","箱子","toys"],"zipper":["zipper","拉链","clothes"]
}
const GUIDE:={
	"start":"我们的声音小屋开门啦！听一听，哪两个词的开头很像？",
	"try":"点一点听单词，拖到一起，或者再点一下。",
	"listen":"这两个词的开头听起来一样吗？",
	"tail":"这两个词的结尾很像。我们来听一听词尾。",
	"together":"找到一对啦！一起听听这个小句子。",
	"again":"再听一次这两个好朋友吧。",
	"focus":"点发光的那张图，听听它的声音。",
	"qu":"这一组里，两个字母在一起发音。",
	"pick":"挑一个喜欢的字母，听听它的朋友。",
	"show":"现在可以看到单词了。",
	"hide":"把单词藏起来，用耳朵找朋友。"
}
# 只让音头明显不同的词做对比；C 与 K 的例词都以同一个音开头。
const CONTRAST:=[
	[5,11,15],[0,12,18],[4,9,17],[4,22,11],[6,14,18],[3,12,24],[5,15,13],
	[3,11,19],[5,24,21],[0,11,12],[1,18,13],[4,20,2],[9,3,22],[15,24,16],
	[0,17,6],[11,4,20],[3,17,12],[19,5,13],[7,11,4],[5,21,13],[17,10,24],
	[18,7,4],[9,2,12],[1,4,17],[12,17,10],[2,6,20]
]

static func word(key:String) -> String:
	return EXTRA[key][0] if EXTRA.has(key) else Lex.WORDS[key][0]

static func page_for(key:String) -> int:
	for i in PAIRS.size():
		if PAIRS[i][0]==key or PAIRS[i][1]==key:return i
	return -1

static func voices() -> Array:
	var phrases:={}
	for info in EXTRA.values():phrases[info[0]]=true
	for row in PAIRS:phrases[row[2]]=true
	for s in GUIDE.values():phrases[s]=true
	return phrases.keys()
