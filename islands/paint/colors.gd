extends RefCounted
## 画室调色课和自由创作的可选灵感，文字直接交给统一语音管线。
const COLORS := ["红色。","橙色。","黄色。","嫩绿色。","青绿色。","天蓝色。","蓝色。","紫色。","粉色。","棕色。","黑色。","白色。"]
const MIXES := {
	"0_2":["橙色",Color("#f89735"),"红色加黄色，变出橙色。"],
	"2_6":["绿色",Color("#64bc5c"),"黄色加蓝色，变出绿色。"],
	"0_6":["紫色",Color("#9664cc"),"红色加蓝色，变出紫色。"],
	"0_11":["粉色",Color("#ffa7b8"),"红色加白色，变出粉色。"],
	"6_11":["天蓝色",Color("#8ddff1"),"蓝色加白色，像晴朗的天空。"],
	"2_11":["奶黄色",Color("#ffefaa"),"黄色加白色，变出奶黄色。"],
	"7_11":["浅紫色",Color("#c8bbf2"),"紫色加白色，变成浅紫色。"],
	"10_11":["灰色",Color("#929098"),"黑色加白色，变出灰色。"],
	"6_10":["深蓝色",Color("#243567"),"蓝色里加点黑，变成深蓝色。"],
	"0_10":["深红色",Color("#9f3544"),"红色里加点黑，变成深红色。"],
	"3_6":["青绿色",Color("#159e9f"),"嫩绿色加蓝色，变出青绿色。"],
	"1_11":["杏色",Color("#ffce9d"),"橙色加白色，像甜甜的杏子。"]
}
const BRUSHES := [
	"彩笔，画一条清楚的线。",
	"蜡笔，画出来有细细的花纹。",
	"彩虹笔，慢慢画，它会换颜色。",
	"星光笔，走过的地方闪闪亮。",
	"果冻笔，把线头和线尾接起来，里面也有颜色。"
]
const SURPRISE := "这款新颜色，叫什么好呢？"
const SAME := "两个一样的颜色，还是原来的颜色。"
const STAMP_NEXT := "印章盖好啦，拿起画笔再添条线吧。"
const FRAME := "先画亮起来的这一格。"
const REPLAY := "看，这是你一笔一笔画出来的。"
const SAVE := "这张画可以留在画册里，想换张新纸吗？"
const IDEAS_OPEN := "选一个小主意，画成你自己的样子。"
const CLIP := "把自己画的笔迹拖一拖，放好了就点贴上。"
const CLIP_HELP := "选一幅画，点拼贴。原来的画会留在画册里。"
const CLIP_SIZE := "试试换个大小，转一转。"
const CLIP_LIMIT := "这张画纸装不下啦，换一张新纸再试试。"
const CLIP_DONE := "贴好啦！还可以再画几笔。"
const TARGET_OK := "找到了，把新颜色带去画画吧！"
const TARGET_MORE := "颜色不一样，也很漂亮。还想试试吗？"
const TARGET_HINT := "点小喇叭，可以听听调色的办法。"
const IDEAS := [
	["会飞的鱼","鱼长出翅膀，会飞到哪里？"],
	["糖果星球","画颗糖果星球，上面住着谁？"],
	["彩色小雨","如果雨有颜色，伞上会变成什么样？"],
	["云朵变身","画一朵云，再添几笔，把它变成小动物。"],
	["魔法钥匙","设计一把钥匙，能打开什么样的门？"],
	["我的笑脸","用一种快乐的颜色，画一张笑脸吧。"],
	["蝴蝶花园","画一只蝴蝶，再给它种一座花园。"],
	["月亮野餐","想在月亮上和谁一起野餐？"]
]

static func key(a: int, b: int) -> String:
	return "%d_%d"%[mini(a,b),maxi(a,b)]

static func challenge(pair: String) -> String:
	return "试试看，怎样调出"+str(MIXES[pair][0])+"？"

static func voices() -> Array:
	var clips := COLORS.duplicate()
	for item in MIXES.values():clips.append(item[2])
	clips.append_array(BRUSHES)
	clips.append_array([SURPRISE,SAME,STAMP_NEXT,FRAME,REPLAY,SAVE,IDEAS_OPEN])
	for item in IDEAS:clips.append(item[1])
	clips.append_array([CLIP,CLIP_HELP,CLIP_SIZE,CLIP_LIMIT,CLIP_DONE])
	for pair in MIXES:clips.append(challenge(pair))
	clips.append_array([TARGET_OK,TARGET_MORE,TARGET_HINT])
	return clips
