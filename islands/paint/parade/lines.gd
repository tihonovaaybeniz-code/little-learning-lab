extends RefCounted
## 场地给孩子一个可借用的主意。画得不同也能表演，不给笔迹打分。
const INVITE := [
	"给小花搭一座弯弯的彩虹桥吧！",
	"一上一下，画一排小海浪吧！",
	"画几道尖尖的折线，让星星跳起来！",
	"绕呀绕，给雪花画个小旋涡吧！"
]
const ANOTHER := [
	"小桥旁边，还想搭一座多高的桥？",
	"大浪花后面，会跟着几朵小浪花呢？",
	"让两颗星星碰个面，小路要往哪边拐？",
	"两片雪花打着转儿，会绕到一起吗？"
]
const GUIDE := {
	"start":"从玩具脚下画条路，带它飞吧！",
	"dots":"手指不用一直按着。点点空地，也能画条路。",
	"choose":"点一个玩具，再给它画条路。",
	"more":"从亮亮的路头接着画，还能拐个弯。",
	"solo":"点一下绿按钮上的小三角，让它沿着小路飞。",
	"together":"点一下带两个小三角的红按钮，让大家一起跳舞。",
	"undo":"这条路收回了一笔。",
	"redo":"刚才那一笔又回来了。",
	"empty":"这个玩具还没有小路，点点空地吧。",
	"all_here":"这条路的笔画都在这里啦。",
	"full":"这条路画满啦。可以撤回一笔，也可以换个玩具。",
	"far":"再点远一点，把小路拉长吧。",
	"resume":"上次画的小路还在，想接着画，还是演一遍？",
	"playing":"点两根小竖线，玩具就停下来。",
	"pause":"点小三角，接着飞。",
	"step":"点下一站，看看玩具会去哪里。",
	"finish":"还想看吗？点再演。也可以回去画。",
	"cast":"换了小伙伴，小路还是你画的。",
	"temporary":"这里可以试着画，小路只留到离开前。"
}
const HEART := {
	"first":"小路从脚边长出来啦！",
	"link":"你点的地方连起来啦！",
	"bend":"两段小路接在一起啦！",
	"solo":"沿着你画的线，出发！",
	"together":"来跳你编的舞吧！",
	"arrived":"到啦！这里是你画的终点。",
	"dance":"你画的小路，变成一场舞会啦！"
}

static func voices() -> Dictionary:
	var clips := {}
	for line in GUIDE.values():
		clips[line] = "guide"
	for group in [INVITE,ANOTHER,HEART.values()]:
		for line in group:
			clips[line] = "heart"
	return clips
