extends RefCounted
## 同一张动作牌的图案、名字和玩具动作须始终一致。三种舞步按跳、摇、转排列。
const MOVES := ["小兔跳一跳！","小鱼摇一摇！","星星转一圈！"]
const ASK := [
	"两个动作轮流来。空着的小牌上，该放哪一个？",
	"两个玩具一对。让每一对做一样的动作吧！",
	"玩具在照镜子。中间两个做一样的动作，两头也一样。"
]
const INVENT := [
	"选两个不同的动作，让它们轮流来吧！",
	"来编两对动作吧！一对里做一样的，两对要不一样。",
	"给左边编两个不同的动作，再让右边照照镜子。"
]
const FOUND := [
	"你看，两个动作轮流来，又回到开头啦！",
	"两个一对，两个一对。舞伴都找到啦！",
	"从左往右看，从右往左看，动作都一样！"
]
const GUIDE := {
	"start":"跳一跳，摇一摇，跳一跳。接下来呢？",
	"choose":"点下面的图案，给戴皇冠的玩具选个动作。",
	"match":"顺着彩带找舞伴。它们要做一样的动作哦。",
	"different":"这里要换个动作。再选一个吧！",
	"next":"轮到下一位啦，选个动作吧。",
	"compose":"现在你来编舞！点一个图案，玩具就会动。",
	"edit":"想改一改？点玩具，再选个动作。",
	"change":"先点一个玩具，再点另一个，它们就会换位置。",
	"other":"再点一个玩具，和它换位置吧。",
	"show":"点小三角，看看你编的舞吧！",
	"replay":"点小三角再看一次，或者换支舞。",
	"watch":"从左往右，看玩具一个一个跳起来！",
	"join":"动作一样的舞伴，一起跳！",
	"demo":"看看小伙伴怎么跳。"
}
const FRIEND := {
	"turn":"轮到我啦！我该怎么跳呢？",
	"found":"接上啦！我们来跳给你看！",
	"together":"四个玩具，动作都一样。一起跳吧！",
	"ours":"你编的舞，我们学会啦！",
	"swapped":"换好位置啦！这次谁先跳呢？",
	"undo":"回到上一步啦。",
	"ready":"小舞伴们准备好啦！",
	"cancel":"停一停，等会儿再跳。"
}

static func voices() -> Dictionary:
	var result := {}
	for phrase in MOVES:
		result[phrase] = "heart"
	for phrase in ASK + INVENT:
		result[phrase] = "guide"
	for phrase in FOUND:
		result[phrase] = "heart"
	for phrase in GUIDE.values():
		result[phrase] = "guide"
	for phrase in FRIEND.values():
		result[phrase] = "heart"
	return result
