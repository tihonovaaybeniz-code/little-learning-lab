extends RefCounted
## 小芽只指向当前页面已有的控件。孩子仍然从原来的入口进入，不代点，不改变日记和续玩位置。
const PROMPT:="想去哪里玩？按住图案听一听，轻轻一点，我来带路！"
const FOLLOW:="跟着发亮的小星星走吧！"
const TOWN:="玩具们想开一场演出，一起去我的小镇吧！"
const BOOK:="来翻翻故事书吧，纸页里藏着会动的小秘密。"
const ROUTES:=[
	["travel","tale"],["travel","coach"],["travel","outing"],
	["travel","pages","lantern"],["travel","pages","invention"],["travel","pages","voyage"],
	["book","town"],["book","family","duet"],["book","family","trails"]]
const SCREENS:={
	"travel":"home","book":"home","tale":"island","coach":"island","outing":"island","pages":"island",
	"lantern":"atlas","invention":"atlas","voyage":"atlas","family":"collection","town":"collection",
	"trails":"family","duet":"family"}
const DIRECTIONS:={
	"travel":"先点中间的大按钮，一起上岛吧！",
	"pages":"看右上角，点一下选岛。",
	"book":"看左上角，点开星星册。",
	"family":"左上角有个亲子时光，点一下吧。",
	"town":"点下面的小房子，去我的小镇！",
	"duet":"点下面的一起玩，邀请家人来帮忙吧！",
	"trails":"点上面的小地图，去选一条主题小路。",
	"tale":"点左上角的书，故事就要开始啦！",
	"coach":"点左下角的小老师，这次换你来教我！",
	"lantern":"点左下角的小灯，一起点亮它吧！"
}
const LOCAL:={
	"paint":{
		"outing":"点右下角的彩陶坊，一起捏陶器吧！",
		"invention":"点下面正中的万花镜，变出一朵花！",
		"voyage":"点右下角的小鱼，去画游海湾吧！"
	},
	"math":{
		"outing":"点右下角的积木城，一起搭积木吧！",
		"invention":"点下面正中的齿轮花园，让齿轮转起来！",
		"voyage":"点右下角的小巴，出发接乘客吧！"
	},
	"english":{
		"outing":"点右下角的寻宝队，去找宝物吧！",
		"invention":"点下面正中的听声吊车，帮玩具搬个家！",
		"voyage":"点右下角的小火车，去拼读列车吧！"
	}
}
const ACTIONS:={
	"paint":["教伙伴画画","捏一个彩陶罐","画一笔，开朵花","让你的画游泳","一起做光影小窗"],
	"math":["当小修理师","盖一座小城","转齿轮，浇小花","开车接小乘客","一起搭一座桥"],
	"english":["当个小导演","听线索找宝物","听口令，送玩具","听声音，拼单词","一起开一家店"]}

var cards:Array=[]
var steps:Array=[]
var at:=-1
var elapsed:=0.0
var spoken:=false

static func voices(subject:String) -> Dictionary:
	var script:={PROMPT:"sprout",FOLLOW:"sprout",TOWN:"sprout"}
	for line in DIRECTIONS.values()+LOCAL[subject].values():script[line]="sprout"
	return script

func prepare(h) -> void:
	cards=[]
	# 只有九条路都能走完才显示带路气泡。单独开发学科或工坊时仍可用原来的首页。
	if h.book_script==null or h.coach_script==null or h.field_script==null or h.lantern_script==null:return
	if h.invention_script==null or h.voyage_script==null or h.duet_script==null or h.trails.paths.is_empty():return
	var verb:Array=ACTIONS[h.subject]
	cards=[
		["读书","翻开立体故事书","1f4d6",BOOK],
		["小老师",verb[0],"1f3c6",h.coach[2]],
		[h.workshop[0],verb[1],h.workshop[1],h.workshop[2]],
		[h.LightPlan.TITLE,"帮玩具点亮灯","1f52e",h.LightPlan.INVITE],
		[h.invention.name,verb[2],h.invention.icon,h.invention.invite],
		[h.voyage.name,verb[3],h.voyage.icon,h.voyage.invite],
		["我的小镇","给玩具编节目","1f3e1",TOWN],
		["一起玩",verb[4],h.duet[1],h.duet[2]],
		["主题小路","挑喜欢的课","1f5fa",h.trails.START]]

func available(h) -> bool:
	return cards.size()==ROUTES.size() and not h.user.blocked and h.room=="home"

func begin(index:int) -> void:
	cancel()
	if index<0 or index>=cards.size():return
	steps=ROUTES[index]
	at=0

func cancel() -> void:
	steps=[]
	at=-1
	elapsed=0
	spoken=false

func active() -> bool:
	return at>=0 and at<steps.size()

func target(h) -> String:
	if not active() or not h.pending.is_empty():return ""
	var key:String=steps[at]
	var page:String=h.room if h.modal.is_empty() else h.modal
	return key if SCREENS[key]==page else ""

func point(h) -> String:
	var key:=target(h)
	return DIRECTIONS.get(key,LOCAL[h.subject].get(key,""))

func action(h,key:String) -> void:
	if not active():return
	h.sound.clear()
	# 任意其他有效动作都优先。滑动和系统返回也会中止引导，不能跳回旧地图。
	if key!=target(h) or at>=steps.size()-1:
		cancel()
		return
	at+=1
	elapsed=0
	spoken=false

func tick(h,dt:float) -> void:
	if not active() or not h.pending.is_empty():return
	var key:=target(h)
	if key.is_empty():
		cancel()
		return
	if spoken or h.active!=-1:return
	elapsed+=dt
	if elapsed<.18:return
	spoken=true
	if not h.user.pref.voice:return
	# 指路可以随时打断。一次只讲下一步，不反复催促。
	if at==0:h.sequence([FOLLOW,point(h)])
	else:h.say(point(h))
