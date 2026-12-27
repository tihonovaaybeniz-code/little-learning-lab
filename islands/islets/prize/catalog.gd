extends RefCounted
## 展品名按岛编号绑定，顺序与 ATLAS 的主、副模型一致。改动文字不会改变原有的小镇存档。
const NAMES := {
	"paint":{
		"dots":["彩虹调色盘","笑脸向日葵"],
		"lines":["呼呼小风车","花格子风筝"],
		"shapes":["积木小天地","星星套圈塔"],
		"fruits":["香香果篮","红脸蛋苹果"],
		"sea":["蓝鲸宝宝","泡泡小鱼"],
		"forest":["花斑蘑菇屋","帽子小橡果"],
		"pattern":["彩线卷卷","花样蝴蝶结"],
		"magic":["翩翩小蝴蝶","星星魔法棒"],
		"space":["冲天小火箭","光环小行星"],
		"story":["故事小画架","彩笔小伙伴"],
		"wheels":["嘀嘀小汽车","乘风小帆船"],
		"melody":["叮咚小钢琴","咚咚小鼓"],
		"style":["舞会小礼裙","粉粉蝴蝶结"],
		"homes":["圆顶小宫殿","花园小屋"],
		"light":["小兔影子戏","闪亮聚光灯"],
		"mood":["笑脸小镜子","窗台小花盆"],
		"toys":["爱心机器人","抱抱小熊"],
		"bedtime":["晚安小月牙","床头小提灯"],
		"comic":["会讲故事的书","对话小泡泡"],
		"invent":["灵感小灯泡","发明家风车"]
	},
	"math":{
		"orchard":["苹果树妈妈","丰收小果篮"],
		"picnic":["长耳朵小兔","三根胡萝卜"],
		"sort":["彩虹套圈塔","花花小积木"],
		"garden":["高高向日葵","圆帽蘑菇屋"],
		"pond":["荷叶小青蛙","闪闪萤火虫"],
		"castle":["童话小城堡","宝藏礼物盒"],
		"trail":["花间小蝴蝶","嫩叶小花盆"],
		"train":["呜呜小火车","三色水晶石"],
		"dock":["大嘴小河马","星星小帆船"],
		"tree":["树顶小木屋","圆滚滚橡果"],
		"mirror":["雪球小伙伴","冰晶小雪花"],
		"bake":["星星大蛋糕","爱心小茶杯"],
		"bay":["泡泡魔法棒","蓝鲸船长"],
		"market":["面包小铺","集市小果篮"],
		"sea":["海边小灯塔","归航小帆船"],
		"post":["心愿小信箱","爱心包裹"],
		"stitch":["卷卷小尺子","小裁缝线轴"],
		"build":["大力起重机","积木小城门"],
		"pour":["彩色小量杯","微笑小水滴"],
		"scale":["金星小天平","甜甜大苹果"],
		"clock":["太阳小闹钟","滴答小钟楼"],
		"share":["四份小蛋糕","暖暖茶杯"],
		"chart":["天气小电视","太阳雨"],
		"camp":["花丛小帐篷","星夜露营灯"]
	},
	"english":{
		"hello":["早安小钟楼","笑眯眯太阳"],
		"pets":["农场小谷仓","汪汪小狗"],
		"fruit":["水果小摊","野餐小果篮"],
		"colors":["彩虹云朵桥","彩虹小花盆"],
		"toys":["玩具小熊","星星小皮球"],
		"cafe":["热乎乎茶杯","奶油小蛋糕"],
		"body":["牙齿和牙刷","元气小太阳"],
		"clothes":["换装小衣柜","丝带蝴蝶结"],
		"weather":["晴雨小伙伴","追风小风车"],
		"garden":["慢慢小蜗牛","嗡嗡小蜜蜂"],
		"beach":["珍珠小贝壳","沙滩小城堡"],
		"travel":["云朵小飞机","机场指挥塔"],
		"home":["温暖的小家","家门口信箱"],
		"feelings":["表情小剧场","叮当小铃铛"],
		"move":["金星奖杯","蹦蹦小皮球"],
		"abc":["苹果字母A","字母苹果树"],
		"jkl":["星星字母J","海浪游泳圈"],
		"stu":["弯弯字母S","星空小行星"]
	}
}

static func gift_id(page:Dictionary,tier:int) -> String:
	if tier<1 or tier>2 or not page.get("id") is String or page.id.is_empty():
		return ""
	return page.id+"."+str(tier)

static func gift_name(subject:String,page:Dictionary,tier:int) -> String:
	if gift_id(page,tier).is_empty() or not NAMES.has(subject) or not NAMES[subject].has(page.id):
		return ""
	return NAMES[subject][page.id][tier-1]

static func voices(subject:String="") -> Array:
	var result := []
	for app in NAMES:
		if subject=="" or subject==app:
			for names in NAMES[app].values():
				result.append_array(names)
	return result
