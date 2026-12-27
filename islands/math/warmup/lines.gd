extends RefCounted
## 数字单独认读沿用数学岛的原声。带量词时说“两只”，数到第二只时读“二”。
const INVITE:="来画数字滑梯，让小鸭扑通跳进水里！"
const NUMBERS:=["零","一","二","三","四","五","六","七","八","九","十"]
const TRACE:=[
	"零，从上面出发，绕一圈，回到起点。",
	"一，手指从上往下，直直地滑。",
	"二，先拐个弯，斜着滑下来，再向右走。",
	"三，上面一个弯，下面再来一个弯。",
	"四，斜着下来，向右拐。再画一竖。",
	"五，往下画，绕出圆肚子，再添一横。",
	"六，从右上方滑下来，在下面绕个圈。",
	"七，先向右走，再斜着滑下来。",
	"八，在中间交叉，上下各绕一个圈。",
	"九，先在上面绕个圈，再滑下来。",
	"十，左边写一，右边写零，这样写十。"
]
const PONDS:=[
	"池塘空空的，一只小鸭也没有，就是零。",
	"池塘里有一只小鸭。",
	"池塘里有两只小鸭。",
	"池塘里有三只小鸭。",
	"池塘里有四只小鸭。",
	"池塘里有五只小鸭。",
	"池塘里有六只小鸭。",
	"池塘里有七只小鸭。",
	"池塘里有八只小鸭。",
	"池塘里有九只小鸭。",
	"池塘里有十只小鸭。"
]
const TALK:={
	"trace":"沿着亮点画一画，给小鸭搭条滑梯。",
	"gap":"接着亮点画，分几次也行哦。",
	"another":"还有一笔，瞧，亮点在这儿！",
	"demo":"跟着小手走一遍，也可以反过来画。",
	"ready":"滑梯连好啦！点右边的三角，开滑！",
	"single":"点点小屋，或把小鸭拖到滑梯上。",
	"choose":"点小屋，一只一只滑。点三角，一起滑。",
	"zero":"让最后一只小鸭回家，池塘就空啦。",
	"visit":"一只小鸭来了，再让它游回家吧！",
	"fewer":"一只小鸭游回家啦。",
	"again":"再滑一次，或者换个数字玩吧！",
	"count":"我们一起数数，池塘里有几只小鸭？",
	"listen":"听听有几只小鸭，点下面的数字。",
	"pair":"选个数字，给每只小鸭送一个泡泡。",
	"less":"泡泡比小鸭少。还有小鸭在等呢！",
	"more":"泡泡比小鸭多。还有泡泡在排队呢！",
	"equal":"一样多！每只小鸭都有一个泡泡。",
	"none":"零只小鸭，零个泡泡，两边都空空的！",
	"pick":"点画笔，画你选的数字。也能再换一个。",
	"undo":"刚才的滑梯，又回来啦！",
	"resume":"小鸭还在等你，接着画吧。",
	"row":"五只小鸭，刚好坐满一排。",
	"two_rows":"两排小鸭，每排五只，一共十只！"
}
const HEART:=["another","ready","visit","fewer","again","less","more","equal","none","undo","row","two_rows"]

static func voices() -> Dictionary:
	var result:={INVITE:"sprout"}
	for sentence in NUMBERS:result[sentence]="guide"
	for sentence in TRACE:result[sentence]="sprout"
	for sentence in PONDS:result[sentence]="guide"
	for k in TALK:result[TALK[k]]="heart" if k in HEART else "sprout"
	return result
