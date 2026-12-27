extends RefCounted
## 小兔喊口令，小熊替独演或合演的玩具接话。中文名只取自当前演员，不做英文拼接。
const INTRO:="听口令，点一个玩具，请它来演吧！"
const RETURN:="你的节目还在，点开演就能看啦！"
const TRY:="点下面的动作，先让玩具试一试。"
const SEND:="把动作拖给玩具，也能编进节目。"
const GROUP:="点一起演，四个玩具一起动！"
const SPOT:="点上面的小卡，就能再看这一招。"
const FULL:="五招排好啦！点开演，看看你的节目吧！"
const EDIT:="把新动作拖到小卡上，就能换一招。"
const DEMO:="看玩具们演一段，你也能编节目！"
const MINE:="这次，你想请谁来演？"
const BOW:="还想看一遍吗？"
const TEMP:="我们先在这里试演吧！"

# 每行依次是口令、独演、合演。整句保留在语料中，静音时也能看到相同的中英对照。
const MOVES:={
	"jump":[["Jump!","跳一跳"],["I can jump!","我会跳！"],["We can jump!","我们会跳！"]],
	"spin":[["Spin!","转一圈"],["I can spin!","我会转圈！"],["We can spin!","我们会转圈！"]],
	"wiggle":[["Wiggle!","扭一扭"],["I can wiggle!","我会扭一扭！"],["We can wiggle!","我们会扭一扭！"]],
	"freeze":[["Freeze!","定住啦"],["I'm frozen!","我定住啦！"],["We're frozen!","我们定住啦！"]],
	"grow":[["Grow!","变大"],["I'm growing!","我在变大！"],["We're growing!","我们在变大！"]],
	"slide":[["Slide!","滑一滑"],["I can slide!","我会滑！"],["We can slide!","我们会滑！"]],
	"fly":[["Fly!","飞起来"],["I can fly!","我会飞！"],["We can fly!","我们会飞！"]],
	"shrink":[["Shrink!","变小"],["I'm shrinking!","我在变小！"],["We're shrinking!","我们在变小！"]]
}
const BASE:=["jump","spin","wiggle","freeze"]
const LOCAL:=["grow","slide","fly","shrink"]

# 口令卡位置固定，示范按各自的场地编排。0–3 对应台上四位，4 表示一起演。
const ALL:=4
const DEMOS:=[
	[["jump",0],["grow",2],["spin",3],["wiggle",1],["freeze",ALL]],
	[["slide",3],["wiggle",2],["jump",ALL],["freeze",1],["spin",0]],
	[["fly",1],["spin",ALL],["freeze",3],["jump",0],["wiggle",2]],
	[["shrink",2],["wiggle",0],["freeze",ALL],["spin",1],["jump",3]]
]

static func key(verb:String,part:int=0) -> String:
	return ("bunny|" if part==0 else "bear|")+MOVES[verb][part][0]

static func voices() -> Dictionary:
	var table:={INTRO:"guide",RETURN:"heart",TRY:"guide",SEND:"guide",GROUP:"guide",SPOT:"guide",
		FULL:"heart",EDIT:"guide",DEMO:"heart",MINE:"heart",BOW:"heart",TEMP:"heart"}
	for verb in MOVES:
		for part in 3:table[key(verb,part)]="guide"
	return table
