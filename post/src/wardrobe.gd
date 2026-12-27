extends RefCounted
## 选角只读已获邮票和已投递的不同信件。跨岛、重玩和漂流信不另存一份解锁进度。
const LOOK_NAMES:={
	"sprout":"小芽", "sproutLove":"玫瑰队长", "grace":"海风队长",
	"petalStep":"花瓣队长", "starTrace":"星光队长", "miracle":"朝阳队长"
}
# 三个旅行装共用同一站位和关节，配色由 grove.gd 提供。
const SILKS:={
	"grace":["53c9ff","4056d6","6bdced","5b70f1"],
	"petalStep":["71d5b7","3a9e9b","a7ebc5","54bba3"],
	"starTrace":["7767cf","574590","776ce7","4b3d9c"]
}
const TOUR:=["miracle","sproutLove","grace","petalStep","starTrace"]
const NAMES:={
	"heart":"爱心团子","grace":"优雅团子","claire":"纯真团子","pretty":"漂亮团子",
	"eclipse":"月影团子","diana":"曙光团子","scrub":"洗澡团子","charm":"魅力团子",
	"flitter":"蝴蝶团子","silky":"魔毯团子","snow":"冰雪团子","dew":"露珠团子",
	"dream":"呼噜团子","rella":"真心团子","glossy":"长发团子","cupid":"亲爱团子",
	"kitty":"猫猫团子","knight":"骑士团子","rock":"摇滚团子","frog":"蛙蛙团子",
	"henry":"绅士团子","happy":"幸福团子","giggle":"闹闹团子","cotton":"绵绵团子","hoppy":"兔兔团子"
}

# 每行首位在岛屿地图迎接孩子，后面十位按小屋的固定顺序陪伴整封信。
const CAST:=[
	["heart","heart","eclipse","silky","hoppy","cupid","frog","dream","pretty","scrub","giggle"], # 心愿人家
	["cotton","diana","kitty","dream","scrub","pretty","cotton","kitty","henry","heart","giggle"], # 暖暖小屋
	["happy","diana","happy","giggle","henry","grace","kitty","claire","hoppy","happy","dew"], # 彩虹厨房
	["giggle","giggle","kitty","knight","hoppy","silky","knight","pretty","flitter","frog","claire"], # 玩具工坊
	["frog","diana","frog","rock","kitty","flitter","hoppy","rock","hoppy","dew","cotton"], # 动物农场
	["hoppy","hoppy","flitter","dew","kitty","frog","flitter","frog","cotton","hoppy","knight"], # 森林乐园
	["eclipse","diana","dew","flitter","diana","eclipse","dew","pretty","dream","silky","eclipse"], # 月亮山谷
	["dew","flitter","happy","hoppy","cotton","hoppy","henry","kitty","dew","claire","happy"], # 果香花园
	["hoppy","frog","hoppy","flitter","knight","giggle","henry","diana","kitty","hoppy","rella"], # 快乐操场
	["silky","knight","hoppy","silky","frog","claire","henry","cotton","dream","flitter","pretty"], # 出门旅行
	["flitter","dew","flitter","frog","snow","pretty","cupid","henry","grace","flitter","glossy"], # 春日花市
	["scrub","diana","silky","knight","scrub","frog","flitter","snow","henry","giggle","eclipse"], # 夏日海湾
	["cotton","heart","dew","hoppy","cotton","knight","rella","silky","flitter","henry","happy"], # 秋天田野
	["snow","snow","cotton","snow","glossy","snow","knight","happy","snow","flitter","cupid"], # 冬雪小镇
	["pretty","pretty","knight","flitter","kitty","grace","glossy","charm","claire","pretty","hoppy"], # 彩笔画室
	["rock","diana","charm","rock","giggle","charm","grace","rock","happy","rock","henry"], # 音乐剧场
	["henry","henry","cupid","grace","kitty","henry","claire","rella","happy","cupid","grace"], # 礼貌茶会
	["cupid","cupid","heart","claire","kitty","hoppy","charm","knight","giggle","flitter","cupid"], # 朋友乐园
	["knight","knight","claire","knight","frog","giggle","kitty","rella","scrub","heart","henry"], # 平安街道
	["silky","silky","hoppy","frog","henry","eclipse","dream","diana","knight","henry","cupid"], # 奇妙车站
	["diana","diana","claire","giggle","frog","dream","kitty","henry","grace","claire","hoppy"], # 晨光书屋
	["claire","heart","hoppy","giggle","claire","henry","pretty","scrub","knight","kitty","grace"], # 探秘学校
	["giggle","giggle","snow","eclipse","hoppy","henry","dew","eclipse","scrub","knight","giggle"], # 科学小站
	["dream","henry","diana","dream","scrub","claire","eclipse","cotton","happy","hoppy","dream"], # 时光钟楼
	["silky","silky","diana","flitter","henry","grace","cotton","dew","pretty","knight","eclipse"], # 山河画卷
	["happy","happy","giggle","hoppy","cotton","eclipse","henry","rock","cupid","happy","heart"], # 节日灯会
	["knight","henry","flitter","eclipse","kitty","silky","knight","giggle","grace","rella","knight"], # 故事城堡
	["grace","henry","grace","frog","heart","knight","cupid","glossy","hoppy","kitty","eclipse"], # 中华小院
	["charm","charm","pretty","knight","grace","rock","happy","glossy","charm","henry","grace"], # 星光舞台
	["rella","heart","rella","eclipse","knight","silky","cupid","henry","happy","flitter","diana"] # 心愿远航
]

static func look(v) -> String:
	var count:int=v.sent.size()
	if count==0 and v.count_all()==0:return "sprout"
	if count<2:return "sproutLove"
	if count<4:return "grace"
	if count<7:return "petalStep"
	if count<10:return "starTrace"
	# 第一轮十封信完成后，每十封轮换一次；全收集固定为朝阳队长。
	if count>=v.groups.size():return "miracle"
	return TOUR[(floori(count/10.0)-1)%TOUR.size()]

static func partner(group:int) -> String:
	return CAST[floori(group/10.0)][group%10+1]

static func guide(zone:int) -> String:
	return CAST[zone][0]

static func second(group:int) -> String:
	var host:=guide(floori(group/10.0))
	if host!=partner(group):return host
	return "cupid" if host=="heart" else "heart"
