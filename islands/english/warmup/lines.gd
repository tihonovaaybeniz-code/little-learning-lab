extends RefCounted
## 字母名、例词、完整例句沿用英语小镇录音。中文只提示形状与手势，不把字母名当作单词里的读音。
const Lex=preload("res://english/lexicon.gd")
const INVITE:="小写字母邮局开门啦！一起来寄信吧！"
const FIND:="大写字母来寄信，点一点它的小写吧。"
const PAIR:="这两个是一对，一个大写，一个小写。"
const LOOK:="看看左边的小样子，再找一找。"
const TRACE:="用小手指沿着浅色的线描一描。"
const JOIN:="抬起手也可以，接着描浅色的地方吧。"
const DOT:="找到上面的小圆点，点一下。"
const SEAL:="盖好章啦！把信送进右边的信箱吧。"
const TAP:="点一下右边的信箱，也能寄信哦。"
const SENT:="叮咚，信送到啦！"
const ALBUM:="想寄哪封信？挑一张字母邮票吧。"
const HEAR:="按住邮票，听听字母的名字。"
const REPLAY:="再寄一封，看看它的小写长什么样。"
const PLAY:="点点信箱上的玩具，听一听。"

# 按 a 到 z 排列。圆肚子的左右位置以孩子面向信纸的视角为准。
const SHAPES:=[
	"中间一格画个圈，右边贴着一小竖。",
	"左边高高一竖，圆肚子鼓向右边。",
	"中间一格弯一弯，开口朝右边。",
	"圆肚子鼓向左边，右边高高一竖。",
	"从中间横着走，绕个弯，留个小口。",
	"顶上弯个小钩，中间加一横。",
	"圆圈下面拖条尾巴，弯向左边。",
	"左边高高一竖，右边搭座小桥。",
	"短短一竖，上面有颗小圆点。",
	"上面一颗点，长尾巴向左弯。",
	"左边高高一竖，右边两条斜线碰个头。",
	"高高一竖站得直，头顶光溜溜。",
	"一座桥，两座桥，两座小桥连在一起。",
	"中间一格，只搭一座小桥。",
	"中间一格，绕回原地，围个圆圈。",
	"左边长竖伸到下格，圆肚子朝右。",
	"右边长竖伸到下格，圆肚子朝左。",
	"小短竖的右肩上，长出一个小弯。",
	"中间一格扭一扭，像条弯弯的小蛇。",
	"小竖弯弯脚，靠上添一横。",
	"底下圆圆像个碗，右边添一小竖。",
	"两条斜线脚碰脚，下面尖尖的。",
	"两个小尖尖，手拉手，肩并肩。",
	"两条斜线交个叉，在中间碰面。",
	"两条斜线碰个头，长尾巴伸到下格。",
	"上面一横，斜着滑下来，下面再一横。"
]
const CLUES:=[
	"圆圈贴短竖","左边高，肚子朝右","开口朝右","右边高，肚子朝左","中间横，留小口","弯头加一横",
	"长尾向左弯","高竖搭小桥","短竖上有点","圆点加弯尾","高竖配斜线","高高一竖","两座小桥",
	"一座小桥","围成一圈","左边长尾，肚子朝右","右边长尾，肚子朝左","短竖弯弯肩","上下两个弯",
	"横线穿过竖弯","圆底小碗","一个尖角","两个尖角","斜线交叉","斜线拖长尾","横、斜、横"
]

static func item(i:int) -> String:
	return Lex.LETTERS[i]

static func word(i:int) -> String:
	return Lex.WORDS[item(i)][0]

static func meaning(i:int) -> String:
	return Lex.WORDS[item(i)][1]

static func name_of(i:int) -> String:
	return Lex.ABC[i]

static func example(i:int) -> String:
	return "bunny|%s is for %s!"%[name_of(i),word(i)]

static func voices() -> Dictionary:
	var result:={}
	for line in [INVITE,FIND,PAIR,LOOK,TRACE,JOIN,DOT,SEAL,TAP,SENT,ALBUM,HEAR,REPLAY,PLAY]:
		result[line]="heart" if line in [SENT,REPLAY] else "guide"
	for i in Lex.ABC.length():
		result[SHAPES[i]]="guide"
		result[name_of(i)]="guide"
		result[word(i)]="guide"
		result[example(i)]="guide"
	return result
