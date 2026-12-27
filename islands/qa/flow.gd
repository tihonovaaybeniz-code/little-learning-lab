extends SceneTree
## 纯逻辑回放。只投递设计空间触点和系统返回消息，不绘制、读取或保存画面。
const Main=preload("res://common/main.gd")
var issues:=[]
var count:=0
var h

# 独立模拟两处存储都失败时主控和画室的约定，不修改真实画册。
class FullDisk:
	extends Node2D
	var available:=false
	var thrown:=false
	var kept:=0
	var resumed:=0
	var drag:=false
	func finish_return()->void:resumed+=1
	func try_preserve()->bool:
		kept+=1
		return available
	func abandon_changes()->void:thrown=true
	func tick(_dt:float)->void:pass
	func touch(_kind:String,_p:Vector2)->void:pass
	func back()->bool:return false

# 只记录是否请求开始、结束，不持有任何录音设备或音频样本。
class TestMic:
	var starts:=0
	var stops:=0
	var finishes:=0
	func available(_ctx)->bool:return true
	func granted(_ctx)->bool:return true
	func begin(_ctx)->void:starts+=1
	func poll()->int:return 1
	func finish()->void:finishes+=1
	func cancel()->void:stops+=1
	func remainingMs()->int:return 1800

func _init() -> void:call_deferred("run")

func check(test:bool,tag:String) -> void:
	count+=1
	if not test:
		issues.append(tag)
		print("失败 ",tag)

func step(dt:=.34) -> void:
	for i in ceili(dt/.05):h._process(.05)
func tap(tag:String) -> void:
	step()
	h.hud._layout()
	if not h.hud.boxes.has(tag):
		check(false,"入口不存在 "+tag+" 当前 "+h.room+" "+h.modal)
		return
	var p:Vector2=h.hud.boxes[tag].get_center()
	check(h.hud.hit(p)==tag or tag in ["close_more","hint_alt"],"命中 "+tag)
	h.pointer("down",0,p)
	h.pointer("up",0,p)
	step()
func hold(tag:String,seconds:float) -> void:
	step()
	h.hud._layout()
	if not h.hud.boxes.has(tag):
		check(false,"长按入口 "+tag)
		return
	var p:Vector2=h.hud.boxes[tag].get_center()
	h.pointer("down",0,p)
	step(seconds)
	h.pointer("up",0,p)
	step(.12)
func hand(x:float,y:float) -> void:
	step()
	h.pointer("down",0,Vector2(x,y))
	h.pointer("up",0,Vector2(x,y))
	step()
func back_once() -> void:
	h.t_last_back=-1000
	h.back()
	step()
func run() -> void:
	if not OS.get_user_data_dir().contains(".build/"):
		push_error("必须指定隔离的开发机目录")
		quit(2)
		return
	h=Main.new()
	root.add_child(h)
	h.set_process(false)
	h.set_process_input(false)
	await process_frame
	step()
	var sub:String=h.subject
	print(sub," · ",h.user.pages.size()," 岛 ",h.user.course.size()," 关")
	check(h.room=="home","启动")
	check(h.user.course.size()=={"paint":120,"math":144,"english":108}[sub],"课表")
	h.sound.clear()
	var key_back:=InputEventKey.new()
	key_back.keycode=KEY_BACK
	key_back.pressed=true
	h._input(key_back)
	h._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(h.modal=="quit","首页系统返回确认")
	# 复现一次按下跨过慢帧，从按键送达再到两个系统通知。下次独立返回仍须能取消。
	h.t_last_back=Time.get_ticks_msec()-332
	await process_frame
	h._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(h.modal=="quit" and h.room=="home","慢帧相邻的重复返回不会跨过确认")
	await process_frame
	h.t_last_back=-1000
	h._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	h._input(key_back)
	check(h.modal=="" and h.room=="home","先收窗口通知再收按键只取消一次")
	back_once()
	back_once()
	check(h.modal=="" and h.room=="home","取消退出")
	tap("settings")
	check(h.modal=="settings","设置")
	tap("family")
	check(h.modal=="family" and h.family_index==0,"亲子活动入口")
	tap("previous_plan")
	check(h.family_index==h.user.pages.size()-1,"亲子活动循环")
	tap("next_plan")
	check(h.family_index==0,"亲子活动首页")
	back_once()
	check(h.modal=="settings","亲子活动返回设置")
	if sub=="english":
		tap("mic_settings")
		check(h.modal=="privacy" and not h.echo_on,"家长说明")
		hold("consent",.95)
		check(h.modal=="privacy" and not h.echo_on,"短按保护")
		slide_away("consent",2.65)
		check(h.modal=="privacy" and not h.echo_on,"授权长按划走再滑回不触发")
		hold("consent",2.65)
		check(h.modal=="settings" and h.echo_on and not h.echo.busy(),"长按开启功能但不收音")
		tap("mic_settings")
		check(not h.echo_on,"关闭话筒")
		check_echo_edges()
	var before_toggles:int=h.voice_epoch()
	for i in 4:
		tap("switch/"+str(i))
		check(not h.voice_enabled() and h.voice_epoch()==before_toggles+1,"只记录配音开关的变更")
		check(not h.user.pref[h.Journal.OPTIONS[i]],"开关 "+str(i))
	tap("close")
	hold("travel",.9)
	check(h.room=="home" and h.heard,"长按听推荐关卡不跳转")
	hold("free",.85)
	check(h.room=="home" and h.heard,"长按听自由游戏不跳转")
	check_breaks(sub)
	tap("book")
	check(h.room=="collection","星星册")
	tap("town")
	check(h.room=="village" and h.user.completed.is_empty(),"星星册进入我的小镇")
	check(not h.game.plan.has_toy(5),"小镇初始留空位")
	var town_path:String=h.game.plan._paths[1-h.game.plan._index]+".part"
	check(DirAccess.make_dir_recursive_absolute(town_path)==OK,"小镇写入路径被占用")
	hand(190,641)
	hand(441,342)
	check(h.game.plan.has_toy(5) and h.game.plan.populated().size()==3,"小镇摆放房子")
	back_once()
	check(h.modal=="unsaved" and h.room=="village","保护小镇摆放")
	tap("retry_save")
	check(h.modal=="unsaved" and h.game.plan.has_toy(5),"重试失败保留摆件")
	tap("close")
	check(DirAccess.remove_absolute(town_path)==OK,"恢复小镇写入")
	tap("hint")
	tap("settings")
	check(h.modal=="settings","小镇暂停")
	tap("close")
	back_once()
	check(h.room=="collection" and h.game==null,"小镇返回星星册")
	tap("town")
	check(h.game.plan.has_toy(5) and h.game.plan.populated().size()==3,"小镇摆放保存")
	check_program(sub)
	hand(74,173)
	check(h.game.plan.district==1,"小镇换场地")
	back_once()
	tap("right")
	check(h.preview_world==1,"切换星星册")
	tap("left")
	tap("outfit")
	check(h.preview_look=="sprout","新存档造型")
	tap("visit")
	check(h.room=="island","从星星册进小岛")
	tap("pages")
	check(h.room=="atlas","选岛")
	hold("world/0",.8)
	check(h.room=="atlas" and h.heard,"静音时长按只预览岛名")
	for w in h.user.pages.size():
		if h.atlas_page!=w/6:tap("right")
		tap("world/"+str(w))
		check(h.world==w and h.room=="island","岛页 "+str(w))
		tap("wish")
		check(h.story_remaining>0 and h.story_line==h.wishes[h.user.pages[w].id].opener,"心愿开场分岛 "+str(w))
		check(h.family.has(h.user.pages[w].id),"亲子活动分岛 "+str(w))
		var pts:Array=h.island.centers()
		for i in 6:
			check(h.hud.hit(pts[i])=="node/"+str(i),"岛上选关 "+str(i))
			check(h.hud.hit(pts[i]+Vector2(0,61))=="node/"+str(i),"课名选关 "+str(i))
		tap("pages")
	tap("world/"+str(h.user.pages.size()-1))
	tap("right")
	check(h.world==0,"末岛翻至首岛")
	back_once()
	check(h.room=="home","从地图返回首页")
	tap("travel")
	check(h.room=="island" and h.world==0,"首页推荐")
	if not ResourceLoader.exists("res://"+sub+"/game.gd"):
		print("玩法模块仍在制作，暂只检验导航")
		finish()
		return
	var first:Dictionary=h.user.pages[0].lessons[0]
	hold("node/0",.9)
	check(h.room=="island" and h.pending.is_empty() and h.heard,"长按试听不进关")
	tap("node/0")
	check(h.room=="lesson" and h.current.id==first.id,"首课")
	tap("hint")
	tap("settings")
	check(h.sound.suspended,"设置时暂停")
	tap("close")
	check(not h.sound.suspended,"设置返回")
	h.pointer("down",0,Vector2(655,360))
	h.pointer("down",1,Vector2(62,48))
	h.pointer("up",1,Vector2(62,48))
	h.pointer("cancel",0,Vector2(655,360))
	check(h.modal.is_empty() and h.active==-1,"多指取消")
	h.pointer("down",0,Vector2(785,460))
	h.pointer("move",0,Vector2(847,487))
	check(h.pressed=="lesson","课堂内手势")
	back_once()
	h.pointer("up",0,Vector2(847,487))
	check(h.modal.is_empty() and h.room=="lesson" and h.active==-1,"返回先松开手里的东西，迟到抬手不操作")
	# 课堂返回弹窗期间保留当前话语和还未播放的目标，避免把取消当成听完。
	var voice_before:bool=h.user.pref.voice
	h.user.pref.voice=true
	h.sequence(["准备好了吗？点一下出发！",first.name])
	back_once()
	check(h.modal=="leave","退出课程确认")
	check(h.sound.suspended and h.sound.playlist==[first.name],"返回确认未丢待播题干")
	tap("close")
	check(h.room=="lesson" and not h.sound.suspended,"继续课程")
	check(h.sound.playlist==[first.name] or h.sound.current_voice==first.name,"继续后题干仍可播放")
	h.user.pref.voice=voice_before
	h.sound.clear()
	h.game.hint()
	if sub=="english":
		var blocked:String=h.game.notebook.filename+".new"
		check(DirAccess.make_dir_recursive_absolute(blocked)==OK,"模拟普通课听词文件无法写入")
		for turn in 3:
			h.pointer("down",0,Vector2(555,387))
			h.pointer("move",0,Vector2(618,469))
			h.pointer("up",0,Vector2(625,474))
			step(3.2 if turn<2 else .3)
		back_once()
		check(h.room=="lesson" and h.modal=="unsaved" and h.child_return and h.game.reward_pending,"英语收尾存档失败保留最后一道题")
		tap("retry_save")
		check(h.modal=="unsaved" and h.user.completed.is_empty(),"没有反复结算")
		tap("close")
		step(2.0)
		check(h.modal.is_empty() and h.game.notebook.turns==3,"继续玩不强迫重复题目")
		hand(644,360)
		check(h.modal=="unsaved","再次点按收好星星时重新检查")
		check(DirAccess.remove_absolute(blocked)==OK,"恢复落盘目录")
		tap("retry_save")
		check(FileAccess.file_exists(blocked.trim_suffix(".new")),"成功补写最后一次听词")
	elif sub=="math":
		var b=h.game.board
		hand(b.pieces[0].at.x,b.pieces[0].at.y)
		step(8.4)
		check(b.round_no==1 and not b.completed,"数学已到第二轮")
		hand(b.pieces[0].at.x,b.pieces[0].at.y)
		hand(b.pieces[1].at.x,b.pieces[1].at.y)
		check(b.completed and h.room=="lesson","刚摘完最后一颗")
		back_once()
	else:
		# 具体的学科过关操作由对应全量脚本覆盖，此处验证主控只接受一次领奖。
		h.win()
		h.win()
		step(.2)
	check(h.room=="award","出现奖励")
	check(h.user.completed.get(first.id,0)==1 and h.outfit=="sproutLove","首颗星、变装")
	check(h.prize_tier==1 and not h.prize_open and h.prize.visible,"第一件礼物")
	check(not h.hud.boxes.has("bring"),"未开盒不显示带回入口")
	check_rest_prize(false)
	tap("memo")
	check(h.memory.selected==first.id and not h.memory.primary.is_empty(),"领奖时重听本关小发现")
	check((sub=="english")==not h.memory.translation.is_empty(),"仅英语双语")
	tap("gift")
	check(h.prize_open and h.memory.remaining==0 and h.user.completed[first.id]==1,"开盒不重复记进度")
	check_rest_prize(true)
	var original_heading:float=h.prize._heading
	h.pointer("down",0,Vector2(640,260))
	h.pointer("move",0,Vector2(705,261))
	h.pointer("up",0,Vector2(710,263))
	check(h.prize._heading!=original_heading and h.room=="award","关闭自动动态也允许主动转动")
	tap("bring")
	var received:String=h.user.pages[0].id+".1"
	check(h.room=="village" and not h.prize.visible and h.game.picked==received,"从领奖页带来刚刚打开的玩具")
	check(h.game.plan.cards[received].name==h.gift_label(),"玩具命名一致")
	hand(441,342)
	check(h.game.plan.placed(5).get("id")==received,"只在选定空位放下")
	back_once()
	check(h.room=="award" and h.current.id==first.id and h.user.completed[first.id]==1 and h.prize_open,"带回后返回原奖励")
	tap("again")
	check(h.current.id==first.id,"重玩")
	h.win()
	step()
	check(h.user.completed.size()==1 and not h.first_win,"重复不增加星数")
	check(h.prize_tier==0 and not h.prize.visible and h.memory.selected==first.id,"重玩只重听回应")
	tap("forward")
	check(h.current.lesson_index==1,"下一课")
	back_once()
	tap("leave")
	back_once()
	tap("book")
	tap("remember/0")
	check(h.memory.selected==first.id and h.room=="collection","星星册听本关回应")
	check(not h.hud.boxes.has("remember/1"),"未完成关卡无回顾")
	step(8)
	check(h.memory.remaining==0 and h.memory.selected=="","回应按时收起")
	back_once()
	tap("free")
	check(h.room=="lesson" and h.current.id=="free","自由入口")
	h.win()
	check(h.pending=="","自由活动不发课程星星")
	back_once()
	if h.modal=="":back_once()
	if h.modal=="leave":tap("leave")
	check(h.room=="home","退出自由活动")
	var recovered=h.Journal.new()
	recovered.prepare(sub,h.content)
	check(recovered.completed.size()==1 and recovered.recommendation().lesson_index==1,"存档续玩")
	check(not recovered.pref.voice,"设置持久化")
	# 模拟已经取得的进度，测试六星结局与全部收集的页面路由。实际过关由学科检查独立覆盖。
	for i in range(1,5):h.user.reached(h.user.course[i])
	h._start(h.user.pages[0].lessons[5])
	h.win()
	step()
	check(h.room=="award" and h.user.full(0) and h.transformed,"六星换装")
	check(h.story_line==h.wishes[h.user.pages[0].id].ending,"小岛结尾")
	check(h.prize_tier==2 and not h.prize_open and h.prize.visible,"第二件礼物")
	tap("gift")
	tap("bring")
	check(h.game.picked==h.user.pages[0].id+".2" and h.game.plan.placed(5).get("id")==received,"第二件礼物不会覆盖第一件")
	back_once()
	check(h.room=="award" and h.prize_open and h.current.lesson_index==5,"六星返回领奖页")
	tap("forward")
	check(h.room=="island" and h.world==1,"下一岛")
	for i in range(6,h.user.course.size()-1):
		h.user.completed[h.user.course[i]]=1
	h._start(h.user.pages[-1].lessons[-1])
	h.win()
	step()
	check(h.done_all and h.outfit=="miracle","全收集奖励")
	check(h.prize_tier==2 and not h.prize_open,"可不拆礼盒直接继续")
	tap("forward")
	check(h.room=="collection" and h.preview_world==h.user.pages.size()-1,"全收集进星星册")
	var wardrobe:={}
	for turn in 6:
		tap("outfit")
		wardrobe[h.outfit]=true
	check(wardrobe.size()==6,"六套造型游戏内切换")
	check_storage(sub)
	check_unsaved()
	check_profiles(sub)
	check_protected_partner(sub)
	check_late_stamp()
	check_solved_background(sub)
	check_solved_background(sub,true)
	check_first_invite()
	check_duet(sub)
	check_bookmarks(sub)
	check_coach(sub)
	check_trails(sub)
	check_inventions(sub)
	check_warmup(sub)
	check(h.Sound.level_at("0f0",.02)==0.0,"开场静音")
	check(is_equal_approx(h.Sound.level_at("0f0",.06),1.0),"预录发声音量")
	check(is_equal_approx(h.Sound.level_at("0f0",.08),.5),"幅度插值")
	check(h.Sound.level_at("0f0",.14)==0.0,"句末闭口")
	check(h.Sound.level_at("",1.2)==-1.0,"缺少包络时用自然动作")
	finish()

func pair_taps(a:Vector2,b:Vector2) -> void:
	step()
	h.pointer("down",83,a)
	h.pointer("down",907,b)
	h.pointer("down",65,Vector2(640,340))
	h.pointer("down",77,Vector2(59,48))
	h.pointer("up",77,Vector2(59,48))
	h.pointer("up",65,Vector2(640,340))
	check(h.duet_contacts.size()==2 and h.active==-1 and h.modal.is_empty(),"双指持有时屏蔽多余触点与顶栏")
	h.pointer("up",83,a)
	check(h.duet_contacts.size()==1 and h.duet_contacts.has(907),"先松一边另一边仍可操作")
	h.pointer("up",907,b)
	check(h.duet_contacts.is_empty(),"两指分别完成")
	step()

func check_duet(sub:String) -> void:
	var old=h.user
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,"user://together-"+sub)
	h._home()
	step()
	var flags:Dictionary={"paint":["edit_w1_first1_done0_resume0_l0_r0_n0_a0_b0_light0_side0","lit_w1_first1_done1_resume0_l1_r1_n1_a0_b0_light0_side0","lit_w1_first0_done0_resume1_l1_r1_n1_a0_b0_light0_side0"],"math":["bridge_w0_p0_start","bridge_w0_p0_done","bridge_w0_p0_done"],"english":["shop_01_L_start_0_0_0_0_0","shop_01_L_done_0_1_1_1_1","shop_01_L_done_0_1_1_1_1"]}
	var expected:Array=flags[sub]
	tap("settings")
	tap("family")
	check(h.can_duet() and h.family_index==0,"首页亲子时光有合作入口")
	h._action("duet")
	check(h.pending=="prepare_side" and h.ticket_art.ends_with("duet.webp"),"首次同桌预览")
	back_once()
	check(h.room=="home" and h.modal=="family" and h.pending=="" and h.duet_origin.is_empty(),"入场取消保留计划")
	tap("duet")
	check(h.room=="lesson" and h.current.id=="duet" and h.game!=null,"进入合作活动")
	if h.room!="lesson" or h.current.id!="duet" or h.game==null:
		h.user=old
		h._home()
		return
	var g=h.game
	check(g.diagnostic()==expected[0],"初次入座 "+g.diagnostic())
	tap("settings")
	tap("family")
	h.hud._layout()
	check(not h.hud.boxes.has("duet"),"合作中打开说明不会跳到另一份作品")
	tap("close")
	var points:Dictionary={"paint":[Vector2(326,340),Vector2(954,340)],"math":[Vector2(103,620),Vector2(1013,620)],"english":[Vector2(97,444),Vector2(1183,444)]}
	var first:Vector2=points[sub][0]
	var second:Vector2=points[sub][1]
	h.pointer("down",11,first)
	h.pointer("down",12345,second)
	back_once()
	check(h.duet_contacts.is_empty() and h.modal.is_empty() and g.diagnostic()==expected[0],"返回先撤掉两根手指")
	h.pointer("down",11,first)
	h.pointer("down",12345,second)
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	h.pointer("up",11,first)
	h.pointer("up",12345,second)
	step()
	check(h.duet_contacts.is_empty() and g.diagnostic()==expected[0],"后台取消双人手势不提交")
	h.pointer("down",25,Vector2(1220,48))
	h.pointer("down",11,first)
	h.pointer("up",11,first)
	h.pointer("up",25,Vector2(1220,48))
	step()
	check(h.modal=="settings" and g.diagnostic()==expected[0],"顶栏先按时不接管桌面触点")
	tap("close")
	pair_taps(first,second)
	match sub:
		"paint":hand(640,340)
		"math":
			pair_taps(Vector2(202,460),Vector2(1078,460))
			hand(640,620)
		"english":pair_taps(Vector2(151,444),Vector2(1034,444))
	step(5.0)
	check(g.diagnostic()==expected[1],"完成首项 "+g.diagnostic())
	check(h.user.completed.is_empty() and h.user.last.is_empty() and h.user.souvenirs.is_empty(),"合作不发星或纪念章")
	back_once()
	check(h.modal=="leave","离开合作前确认")
	tap("leave")
	check(h.room=="home" and h.modal=="family" and h.family_index==0,"从设置来回到原来的计划")
	tap("close")
	tap("book")
	tap("family")
	tap("duet")
	check(h.game.diagnostic()==expected[2],"星星册再次进入保留成品 "+h.game.diagnostic())
	back_once()
	tap("leave")
	check(h.room=="collection" and h.modal=="family","返回星星册里的原计划")
	back_once()
	check(h.modal.is_empty() and h.room=="collection","星星册直接返回星星册")
	back_once()
	tap("travel")
	tap("settings")
	tap("family")
	tap("previous_plan")
	var n:int=h.user.pages.size()-1
	tap("duet")
	check(h.current.world_index==n and h.guest==h.user.pages[n].buddy and h.world==0,"亲子计划末岛带本岛伙伴")
	tap("settings")
	tap("family")
	check(h.family_index==n,"合作活动里的提示跟随实际主题")
	tap("previous_plan")
	check(h.family_index==n-1,"课中可以看其他亲子建议")
	tap("close")
	back_once()
	tap("leave")
	check(h.room=="island" and h.world==0 and h.modal=="family" and h.family_index==n,"原岛与亲子计划分别保留位置")
	tap("close")
	back_once()
	h.user=old
	h._home()
	step()

func check_program(sub:String) -> void:
	var v=h.game
	var before:Array=v.plan.maps.duplicate(true)
	var stars:Dictionary=h.user.completed.duplicate(true)
	var mark=h.user.last
	var first:Dictionary={"paint":"paint_edit_0_0_0","math":"dance0_g0_010x_edit","english":"en0_ready_0_jump_0_fresh"}
	var restored:Dictionary={"paint":"paint_edit_0_1_1_r","math":"dance0_g0_0101_ready_r","english":"en0_ready_1_jump_0_load"}
	var input:Vector2={"paint":Vector2(400,260),"math":Vector2(552,618),"english":Vector2(280,355)}[sub]
	hand(324,509)
	var stage=v.program
	if stage==null:
		check(false,"小镇进入编节目")
		return
	check(stage.diagnostic()==first[sub] and not h.sound.scene_music,"首次进入节目 "+stage.diagnostic())
	var original:Array=stage.cast.duplicate()
	h.pointer("down",0,input)
	back_once()
	h.pointer("up",0,input)
	check(v.program==stage and stage.diagnostic()==first[sub],"系统返回先取消节目中的手势")
	tap("settings")
	check(h.modal=="settings","节目暂停")
	for n in 2:tap("switch/2")
	tap("close")
	check(not h.sound.scene_music,"排练时不切回小镇配乐")
	hand(78,169)
	check(stage.picking and stage.cast==original,"进入演员选择")
	hand(280,355)
	check(stage.cast!=original and stage.picking,"替换第一位演员")
	back_once()
	check(not stage.picking and stage.cast==original,"取消选择后恢复演员")
	hand(78,169)
	hand(280,355)
	hand(1168,167)
	var selected:Array=stage.cast.duplicate()
	check(selected!=original and not stage.picking and stage.record.revision==1,"确认演员保存且不改摆放")
	# 模拟单卷写入时空间不足。节目留在排练现场，重试或放弃只操作当前节目。
	var fail_path:String=stage.record.path(1-stage.record.side)+".part"
	check(DirAccess.make_dir_recursive_absolute(fail_path)==OK,"节目写盘故障注入")
	hand(input.x,input.y)
	step(10.0)
	check(stage.record.dirty and not stage.record.pages[0].is_empty() and stage._failed,"动作完成才尝试写入节目")
	# JSON 读回时数字为 float。应按写入后的同一份表示逐项对照。
	var draft:Dictionary=JSON.parse_string(JSON.stringify(stage.record.pages[0]))
	if sub=="paint":
		hand(990,620)
		back_once()
	check(v.program==stage,"退出演出时留在排练页")
	back_once()
	check(h.modal=="unsaved" and h.child_return,"节目写入失败时保留撤回机会")
	tap("retry_save")
	check(h.modal=="unsaved" and stage.record.dirty,"写入仍失败时节目不能丢")
	check(DirAccess.remove_absolute(fail_path)==OK,"节目恢复写盘")
	tap("retry_save")
	check(h.room=="village" and h.modal.is_empty() and v.program==null and v.plan.maps==before and h.sound.scene_music,"节目重试成功后回原场地")
	hand(324,509)
	stage=v.program
	check(stage.cast==selected and stage.record.pages[0]==draft,"演员和节目一起恢复")
	check(stage.diagnostic()==restored[sub],"当前剧本从盘中恢复 "+stage.diagnostic())
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	step()
	check(stage.record.pages[0]==draft and not stage.record.dirty,"后台不改变上次编排")
	fail_path=stage.record.path(1-stage.record.side)+".part"
	check(DirAccess.make_dir_recursive_absolute(fail_path)==OK,"演员改动第二次写盘故障")
	hand(78,169)
	hand(280,355)
	hand(1168,167)
	back_once()
	check(h.modal=="unsaved","未存演员不能直接退出")
	hold("discard",.38)
	check(h.modal=="unsaved","短按不丢弃演员")
	hold("discard",1.9)
	check(h.room=="village" and v.program==null and v.plan.maps==before,"放弃只撤销本次换人")
	check(DirAccess.remove_absolute(fail_path)==OK,"恢复排练存储")
	for d in range(1,5):
		hand(74,173)
		hand(324,509)
		stage=v.program
		check(stage.district==d%4 and stage.record.pages[0].is_empty()==(d!=4),"四场地互相独立 "+str(d))
		if d==4:check(stage.cast==selected and stage.record.pages[0]==draft,"绕一圈后仍能继续上次节目")
		back_once()
		check(v.program==null and h.room=="village","从节目返回小镇 "+str(d))
	check(v.plan.maps==before and h.user.completed==stars and h.user.last==mark,"节目不修改摆放、星星与主课书签")

func check_first_invite() -> void:
	var origin=h.user
	h.user=h.Journal.new()
	h.user.prepare(h.subject,h.content,"user://fresh-island")
	h.user.last=h.user.pages[0].lessons[3].id
	h.reminders.clear()
	h._home()
	h._map(0)
	h.sound.clear()
	h.elapsed=18.0
	h._idle_tip(.05)
	check(h.cue_button.is_empty(),"初次上岛主课优先于立体书和工坊")
	hand(350,700)
	h.sound.clear()
	step(2.1)
	check(h.cue_button=="node/3" and h.cue_left>0 and h.map_hint<0,"误触后仍指向上次未完成的主课")
	hand(350,700)
	h.sound.clear()
	step(2.1)
	check(h.cue_button=="node/3" and h.cue_left>0 and h.map_hint<0 and not h.speaking(),"首课介绍被打断后再无声指引一次")
	hand(350,700)
	h.sound.clear()
	step(5.0)
	check(h.cue_button.is_empty(),"介绍主课后给孩子留出动手时间")
	step(2.4)
	check(h.cue_button=="tale","停留后再介绍立体书")
	h.user=origin
	h._home()
	step()

func check_trails(sub:String) -> void:
	var book=h.user
	var plan=h.trails
	var folder:="user://trails-"+sub
	var fresh=h.Journal.new()
	fresh.prepare(sub,h.content,folder)
	h.user=fresh
	h.sketches.clear()
	h.lights.user=fresh
	plan.reset()
	h._home()
	check(h.can_travel() and plan.paths.size()==6 and plan.lookup.size()==fresh.course.size(),"小路与课表一一对应")
	if plan.paths.is_empty():return
	for line in plan.voices():
		check(h.sound.voices.has(line),"小路提示 "+line)
	tap("book")
	tap("right")
	var original_page:int=h.preview_world
	tap("family")
	hold("trails",.8)
	check(h.heard and h.modal=="family","按住听介绍不进入")
	tap("trails")
	check(h.modal=="paths","星星册进入主题小路")
	hold("path/0",.7)
	check(h.heard and h.modal=="paths","试听小路")
	for i in 6:
		tap("path/"+str(i))
		check(h.modal=="station" and plan.route==i and plan.stop==0,"初次来到第一个小站")
		for j in plan.paths[i].stations.size():
			check(plan.stop==j,"逐站前行")
			h.hud._layout()
			for tag in h.hud.boxes:
				var hit:Rect2=h.hud.boxes[tag]
				check(h.hud.hit(hit.get_center())==tag and hit.size.y>=66,"每站的触点独立可达")
			for k in 3:
				var id:String=plan.key_at(k)
				check(plan.lookup[id]==[i,j,k] and fresh.by_id.has(id),"小路正反索引 "+id)
			tap("trail_turn/1")
		check(plan.stop==0 and fresh.last.is_empty(),"只翻页不改记录")
		back_once()
		check(h.modal=="paths","从小站回到选路")
	check(fresh.completed.is_empty() and fresh.bookmarks.is_empty(),"逛小路不发星")
	tap("path/0")
	tap("station_audio")
	hold("stop/0",.7)
	check(h.heard and h.modal=="station" and fresh.last.is_empty(),"长按课名")
	drag_from(643,329,284,326)
	check(plan.stop==1 and h.room=="collection","滑过课程不会开始游戏")
	tap("trail_turn/-1")
	h.pointer("down",0,Vector2(318,301))
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	step()
	h.pointer("up",0,Vector2(318,301))
	check(h.modal=="station" and fresh.last.is_empty(),"后台取消触点")
	tap("stop/0")
	check(h.room=="lesson" and h.in_trail() and h.current.id==fresh.course[0],"首课从原关卡开始")
	if h.room!="lesson":return
	tap("settings")
	tap("family")
	h.hud._layout()
	check(not h.hud.boxes.has("trails"),"课中不跨课")
	back_once()
	back_once()
	back_once()
	if h.modal=="":back_once()
	check(h.modal=="leave","中途离开需要确认")
	tap("leave")
	check(h.room=="collection" and h.preview_world==original_page and h.modal=="station" and fresh.completed.is_empty(),"空课退回原站无奖励")
	for slot in [0,1,2,0]:
		var key:String=plan.key_at(slot)
		tap("stop/"+str(slot))
		check(h.in_trail() and h.current.id==key and h.user.last==key,"正常发起真实课程")
		h.win()
		step(.6)
		check(h.room=="award" and h.in_trail(),"课后星星结算")
		if slot==1:back_once()
		else:tap("forward")
		check(h.room=="collection" and h.preview_world==original_page and h.modal=="station" and plan.station()==plan.paths[0].stations[0],"领奖或返回都回到这一站")
	check(fresh.completed.size()==3 and plan.detail(fresh)=="trail_0_0_7","重玩不重复点亮")
	tap("settings_back")
	tap("settings_back")
	check(h.modal=="family" and h.family_index==original_page,"返回亲子活动保持原页")
	back_once()
	back_once()
	check(h.room=="home" and not h.in_trail(),"退出后清除临时返回位置")
	# 选课入口允许在岛与首页使用。两次从不同的入口打开相同小路，不能误回星星册。
	for room in ["home","island"]:
		if room=="island":h._map(1,false)
		tap("settings")
		tap("family")
		tap("trails")
		tap("path/2")
		tap("trail_turn/1")
		var old:int=plan.stop
		tap("stop/0")
		back_once()
		if h.modal.is_empty():back_once()
		tap("leave")
		check(h.room==room and h.modal=="station" and plan.route==2 and plan.stop==old,"从"+room+"发起的临时选课返回")
		if room=="island":check(h.world==1,"还原发起小岛")
		tap("close")
		check(h.modal.is_empty() and not h.in_trail(),"关闭活动不残留状态")
	var reread=h.Journal.new()
	reread.prepare(sub,h.content,folder)
	check(reread.completed.size()==3 and plan.earned(reread,0)==3,"重启沿用原星星")
	plan.reset()
	check(plan.choose(2,reread) and plan.route==2 and plan.stop==plan.lookup[reread.last][1],"从最近一次打开的课定位")
	h.user=book
	h.lights.user=book
	plan.reset()
	h.sketches.clear()
	h._home()
	step()

func check_inventions(sub:String) -> void:
	var previous=h.user
	var old_motion:bool=h.motion
	var path:Array={"paint":[[590,228],[922,459],[1028,227]],"math":[[546,624],[504,324],[294,324]],"english":[[455,430],[1136,650],[710,430]]}[sub]
	var route:Array={"paint":["mirror_edit_s0_p6_m0_a0_l0_k0","mirror_edit_s0_p6_m1_a0_l0_k0","mirror_edit_s0_p8_m1_a0_l0_k0","mirror_edit_s0_p8_m1_a15_l0_k0"],"math":["gear_01_empty","gear_01_pick2","gear_01_ready","gear_01_bloom"],"english":["crane_1_0","crane_1_1","crane_2_0","crane_2_1"]}[sub]
	var folder:="user://invent-"+sub
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,folder)
	h._home()
	h.motion=true
	h.user.pref.motion=true
	tap("travel")
	tap("pages")
	tap("right")
	check(h.room=="atlas" and h.atlas_page==1,"选岛第二页也能进入发明铺")
	h.hud._layout()
	if not h.hud.boxes.has("invention"):
		check(false,"发明铺入口缺失")
		h.user=previous
		h._home()
		return
	var key:Rect2=h.hud.boxes["invention"]
	for tag in h.hud.boxes:
		if tag!="invention":check(not key.intersects(h.hud.boxes[tag]),"发明铺不与选岛按钮重叠 "+tag)
	hold("invention",.87)
	check(h.room=="atlas" and h.heard and h.sound.voices.has(h.invention.invite),"长按试听发明铺")
	h._action("invention")
	check(h.pending=="prepare_side" and h.ticket_art.ends_with("/invention.webp"),"发明铺有独立邀请图")
	back_once()
	check(h.room=="atlas" and h.atlas_page==1 and h.pending.is_empty(),"取消发明铺入场仍在原页")
	tap("invention")
	if h.room!="lesson" or h.game==null or not h.game.has_method("diagnostic"):
		check(false,"发明铺进场")
		h.user=previous
		h._home()
		return
	var game=h.game
	check(h.current.storage==h.user.folder and h.current.id=="invention" and h.current.buddy==h.user.pages[0].buddy,"发明铺沿用当前旅伴")
	check(h.art==h.texture("res://"+sub+"/backdrops/invention.webp"),"发明铺布景引用")
	var p:=Vector2(path[0][0],path[0][1])
	h.pointer("down",1,p)
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	h.pointer("up",1,p)
	step(.8)
	check(game.diagnostic()==route[0] and h.active==-1,"暂停取消未完成的触摸 "+game.diagnostic())
	tap("hint")
	tap("settings")
	tap("switch/0")
	tap("switch/3")
	tap("close")
	check(h.game==game and game.diagnostic()==route[0] and not h.motion and not h.user.pref.voice,"静音、减动不代操作")
	check(h.art==h.texture("res://"+sub+"/backdrops/quiet.webp"),"减动模式更换为简洁布景")
	# 用同名目录挡住两条临时写入路径，确认能在场景里重试，不将失败当作保存成功。
	var shelf=game.invention_log
	for slot in 2:
		check(DirAccess.make_dir_recursive_absolute(shelf.path(slot)+".part")==OK,"发明铺写入故障准备")
	for i in path.size():
		hand(path[i][0],path[i][1])
		step(1.4)
		check(game.diagnostic()==route[i+1],"发明铺第 %d 步 "%(i+1)+game.diagnostic())
	step(3.6)
	check(shelf.dirty and not game.try_preserve(),"发明铺进度待写")
	back_once()
	check(h.modal=="unsaved" and h.game==game,"写入异常不销毁作品")
	tap("retry_save")
	check(h.modal=="unsaved" and game.diagnostic()==route[-1],"写入失败保留本次编辑")
	for slot in 2:check(DirAccess.remove_absolute(shelf.path(slot)+".part")==OK,"解除写入故障")
	tap("retry_save")
	step(.9)
	check(h.room=="atlas" and h.atlas_page==1 and not shelf.dirty and h.game==null,"写好后返回同一页")
	var disk_a:=FileAccess.get_file_as_string(shelf.path(0))
	var disk_b:=FileAccess.get_file_as_string(shelf.path(1))
	check(not disk_a.is_empty() and disk_a==disk_b,"发明首份作品有相同的两次备份")
	var fresh=h.Journal.new()
	fresh.prepare(sub,h.content,folder)
	h.user=fresh
	tap("invention")
	check(h.game.diagnostic()==route[-1] and not h.game.temporary_only,"重进发明铺保留作品 "+h.game.diagnostic())
	back_once()
	check(h.modal=="leave","发明铺退出二次确认")
	tap("close")
	check(h.room=="lesson" and h.game.diagnostic()==route[-1],"取消退出继续编辑")
	back_once()
	tap("leave")
	check(h.room=="atlas" and h.atlas_page==1,"发明铺返回原页")
	# 一卷损坏读另一卷，两卷都坏只开临时工作台。原始文件必须保留。
	for slot in 2:
		var bad:=FileAccess.open(shelf.path(slot),FileAccess.WRITE)
		bad.store_string("broken")
		bad.close()
		tap("invention")
		if slot==0:
			check(h.game.diagnostic()==route[-1] and h.game.invention_log.recovered,"另一卷能恢复发明")
		else:
			check(h.game.temporary_only and h.game.diagnostic()==route[0],"坏档进临时工作台")
			hand(path[0][0],path[0][1])
		h.exit_game()
		step(.9)
		check(FileAccess.get_file_as_string(shelf.path(slot))=="broken","发明铺不覆盖待修复文件")
	back_once()
	check(h.room=="island" and h.world==0,"回原岛")
	back_once()
	check(h.room=="home" and fresh.completed.is_empty() and fresh.last.is_empty() and fresh.souvenirs.is_empty() and fresh.bookmarks.is_empty() and fresh.taught_here.is_empty(),"发明铺不改课程、纪念章和奖杯")
	h.user=previous
	h.motion=old_motion
	h._home()
	step()

func check_warmup(sub:String) -> void:
	var previous=h.user
	var paths:Array={"paint":[[180,350,640,350],[640,350,1100,350]],"math":[[560,180,560,500],[1040,508]],"english":[[640,360],[640,185,640,425],[1090,355]]}[sub]
	var states:Array={"paint":["ribbon_c00_g0_b0_s0","ribbon_c00_g2_b0_s1","ribbon_c00_g4_b0_s2"],"math":["slide_01_draw","slide_01_ready","slide_01_done"],"english":["post_l_find","post_l_trace_0","post_l_seal","post_l_sent"]}[sub]
	var root_path:="user://warm-"+sub
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,root_path)
	h._home()
	h.hud._layout()
	if not h.hud.boxes.has("warmup"):
		check(false,"缺少小手热身")
		h.user=previous
		h._home()
		return
	var warmup_bounds:Rect2=h.hud.boxes.warmup
	for tag in h.hud.boxes:
		if tag!="warmup":check(not warmup_bounds.intersects(h.hud.boxes[tag]),"热身气泡与首页手势各自独立 "+tag)
	hold("warmup",.8)
	check(h.heard and h.room=="home" and h.sound.voices.has(h.warmup.invite),"按住热身气泡只听不进")
	h._action("warmup")
	check(h.pending=="prepare_side" and h.ticket_art.ends_with("/warmup.webp"),"热身独立入场图")
	back_once()
	check(h.room=="home" and h.pending.is_empty(),"热身入场可取消")
	tap("warmup")
	if h.room!="lesson" or h.game==null or h.current.id!="warmup":
		check(false,"进入小手热身")
		h.user=previous
		h._home()
		return
	var target=h.game
	var book=target.invention_log
	check(book.key==sub+"_warmup" and not target.temporary_only,"热身草稿单独存放")
	check(target.diagnostic()==states[0] and not h._music_allowed(),"首次热身与学习时安静 "+target.diagnostic())
	tap("settings")
	tap("switch/3")
	tap("switch/0")
	tap("close")
	check(h.art==h.texture("res://"+sub+"/backdrops/breeze.webp"),"热身切换简洁布景")
	var p:=Vector2(paths[0][0],paths[0][1])
	h.pointer("down",5,p)
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	h.pointer("up",5,p)
	step(.65)
	tap("hint")
	check(h.game==target and target.diagnostic()==states[0] and not h.user.pref.voice,"听提示与暂停抬手不产生进度")
	for i in paths.size():
		var xy:Array=paths[i]
		if xy.size()==2:hand(xy[0],xy[1])
		else:drag_from(xy[0],xy[1],xy[2],xy[3])
		step(.7)
		check(target.diagnostic()==states[i+1],"热身第 %d 步 "%(i+1)+target.diagnostic())
	step(4)
	back_once()
	check(h.modal=="leave" and h.game==target,"热身退出确认")
	tap("close")
	check(h.game==target and target.diagnostic()==states[-1],"取消离开后作品不变")
	back_once()
	tap("leave")
	check(h.room=="home" and h.game==null and book.revision>0,"热身收好回到首页")
	var data:=FileAccess.get_file_as_string(book.path(book.side))
	check(not data.is_empty() and not book.dirty,"热身落盘")
	# 同一旅伴在两个场景来回玩，彼此不动对方的数据。
	tap("travel")
	tap("pages")
	tap("invention")
	check(h.game.invention_log.key==sub+"_bench" and not h.game.temporary_only,"发明铺使用另一本草稿")
	var pt:Array={"paint":[[590,228],[922,459],[1028,227]],"math":[[546,624],[504,324],[294,324]],"english":[[455,430],[1136,650],[710,430]]}[sub][0]
	hand(pt[0],pt[1])
	h.exit_game()
	step(1.2)
	back_once()
	back_once()
	check(h.room=="home" and FileAccess.get_file_as_string(book.path(book.side))==data,"发明铺创作后原热身记录完整")
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,root_path+"-other")
	h._home()
	tap("warmup")
	check(h.game.diagnostic()==states[0] and h.game.invention_log.folder!=book.folder,"换旅伴后有独立的练习")
	h.exit_game()
	step(.9)
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,root_path)
	h._home()
	tap("warmup")
	check(h.game.diagnostic()==states[-1] and not h.game.temporary_only,"热身重启后继续 "+h.game.diagnostic())
	check(h.user.completed.is_empty() and h.user.bookmarks.is_empty() and h.user.last.is_empty() and h.user.taught_here.is_empty(),"热身不推进正课")
	tap("settings")
	tap("switch/3")
	tap("switch/0")
	tap("close")
	check(h.game.diagnostic()==states[-1] and h.art==h.texture("res://"+sub+"/backdrops/warmup.webp"),"重开动态后练习不变")
	h.exit_game()
	step(.9)
	h.user=previous
	h._home()
	step()

func check_coach(sub:String) -> void:
	var origin=h.user
	var paths:Dictionary={"paint":[[243,320],[414,360],[820,355,1074,302]],"math":[[510,422],[770,422],[640,422],[900,422]],"english":[[496,344],[784,344],[456,609],[784,350]]}
	var states:Dictionary={"paint":["pc01a-0-0","pc01a-1-0","pc01a-2-0","pc01a-3-1"],"math":["M1.1.A.0","M1.1.A.1","M1.1.C.0","M1.1.C.1","M1.1.D.2"],"english":["e01.1.teach.-.-1.-1.0","e01.1.compare.0.-1.0.0","e01.1.edit.01.-1.1.0","e01.1.stage.01.0.0.0","e01.1.encore.01.0.1.1"]}
	var path:Array=paths[sub]
	var route:Array=states[sub]
	var folder:="user://teaching-"+sub
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,folder)
	h.sketches.clear()
	h._home()
	tap("travel")
	hold("coach",.78)
	check(h.heard and h.room=="island","试听伙伴邀请")
	var island:String=h.user.pages[0].id
	h._action("coach")
	check(h.pending=="prepare_side" and h.ticket_art.ends_with("/01.webp"),"小老师与所在岛用同一幅图")
	back_once()
	check(h.room=="island" and h.pending.is_empty(),"小老师首次入场可取消")
	tap("coach")
	check(h.room=="lesson" and h.current.id=="coach" and h.current.world_id==island,"教本岛的伙伴")
	if h.room!="lesson" or h.game==null or not h.game.has_method("diagnostic"):
		h.user=origin
		h._home()
		return
	var p:=Vector2(path[0][0],path[0][1])
	h.pointer("down",8,p)
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	h.pointer("up",8,p)
	step(.5)
	var game=h.game
	check(game.diagnostic()==route[0] and h.user.taught_here.is_empty(),"小老师后台取消不代操作 "+game.diagnostic())
	tap("hint")
	tap("settings")
	tap("close")
	check(game.diagnostic()==route[0],"讲解和设置不跳进度")
	var bad:String=h.user.primary+".new"
	check(DirAccess.make_dir_recursive_absolute(bad)==OK,"建立奖杯故障样本")
	for i in path.size():
		var xy:Array=path[i]
		check(h.user.taught_here.is_empty(),"未发生迁移时不发小老师奖杯")
		if xy.size()==2:hand(xy[0],xy[1])
		else:drag_from(xy[0],xy[1],xy[2],xy[3])
		if i==1:step(2.5)
		check(game.diagnostic()==route[i+1],"小老师第 %d 步，实为 "%[i+1]+game.diagnostic())
	check(h.user.taught_here.has(island) and h.user.failed and h.user.cup_waiting(island),"缓存待写的奖杯")
	back_once()
	check(h.room=="lesson" and h.modal=="unsaved","保留完成状态以便重试")
	tap("retry_save")
	check(h.modal=="unsaved","重试失败仍在")
	check(DirAccess.remove_absolute(bad)==OK,"解除写入故障")
	tap("retry_save")
	check(h.room=="island" and h.world==0 and not h.user.cup_waiting(island),"写好后回到开局所在岛")
	var fresh=h.Journal.new()
	fresh.prepare(sub,h.content,folder)
	check(fresh.taught_here.has(island) and fresh.taught_here.size()==1,"奖杯持久化")
	check(fresh.last.is_empty() and fresh.souvenirs.is_empty() and fresh.completed.is_empty() and fresh.bookmarks.is_empty(),"小老师独立于课程与纪念章")
	h.user=fresh
	h._home()
	for i in fresh.pages.size():
		h._map(i,false)
		step()
		h.hud._layout()
		check(h.hud.hit(Vector2(166,659))=="coach" and h.hud.hit(Vector2(145,544))=="buddy","小老师与伙伴分别命中")
		tap("coach")
		check(h.current.world_id==fresh.pages[i].id and h.guest==fresh.pages[i].buddy,"教室跟随本岛和伙伴")
		back_once()
		tap("leave")
		check(h.room=="island" and h.world==i and fresh.taught_here.size()==1,"未做完离开不发杯")
	h.user=origin
	h.sketches.clear()
	h._home()
	step()

func check_bookmarks(sub:String) -> void:
	var origin=h.user
	var root_dir:="user://resuming-"+sub
	var first:Dictionary=h.user.pages[0].lessons[0]
	var lid:String=first.id
	var size:int={"math":2,"english":3,"paint":3}[sub]
	h._home()
	for slot in 4:
		var batch=h.Journal.new()
		batch.prepare(sub,h.content,root_dir.path_join(str(slot)))
		check(batch.bookmarks.is_empty() and batch.completed.is_empty(),"独立的空白旅行册 "+str(slot))
		h.user=batch
		h.sketches.clear()
		h._home()
		h._map(0,false)
		check(h.progress_hint(lid).is_empty(),"不显示其他人的书签")
		tap("node/0")
		var fail_path:String=h.user.primary+".new"
		var fault:bool=slot in [1,2] and sub!="paint"
		if fault:check(DirAccess.make_dir_recursive_absolute(fail_path)==OK,"模拟存储不足")
		match sub:
			"paint":hand(640,327)
			"math":hand(425,283)
			"english":
				h.pointer("down",0,Vector2(555,387))
				h.pointer("move",0,Vector2(618,469))
				h.pointer("up",0,Vector2(625,474))
				step(.3)
		if sub!="paint":
			check(h.user.bookmarks.get(lid,{}).get("at",0)==1,"首题庆祝前写入断点")
			var rev:int=h.user.revision
			h.remember_round(1,size,"retry")
			h.remember_round(2,2,"jump")
			h.remember_round(2,4,"changesize")
			check(h.user.revision==rev and h.user.bookmarks.get(lid,{}).get("total")==size,"同一题、末题或变更总题数不追加记录")
		if slot==0:
			h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
			step(.45)
		back_once()
		if fault:
			check(h.user.failed and h.modal=="unsaved","书签无法保存时保留当前题")
			tap("retry_save")
			hold("discard",.3)
			check(h.modal=="unsaved","短按不放弃")
			if slot==2:hold("discard",1.9)
			check(DirAccess.remove_absolute(fail_path)==OK,"解除故障")
			if slot==1:tap("retry_save")
		else:
			check(h.modal=="leave","保存过的题可正常离开")
			tap("leave")
		step()
		check(h.room=="island" and h.user.completed.is_empty(),"保存断点不送星星")
		var revisit=h.Journal.new()
		revisit.prepare(sub,h.content,h.user.folder)
		h.user=revisit
		h.sketches.clear()
		var abandoned:bool=fault and slot==2
		check(h.progress_hint(lid).is_empty()==abandoned,"岛上可看见自己的续玩提示")
		if not abandoned:
			hold("node/0",.82)
			check(h.heard and h.room=="island","长按有进度的课只试听，不自动跳课")
		check(h.user.last==lid and h.user.recommendation().id==lid,"首页指向停下的这一节")
		if slot==3 and sub!="paint":
			h.user.bookmarks[lid].key="older.abc"
			h.user.persist()
			abandoned=true
		h._home()
		tap("book")
		tap("learn/0")
		if sub=="paint":
			check(h.step==2 and h.game.session.marks.size()>0 and h.user.bookmarks.is_empty(),"只从画册恢复笔迹")
		else:
			check(h.game.restored_at()==(0 if abandoned else 1) and h.step==(1 if abandoned else 2),"恢复未完成的题目，失效书签回到起点")
			check(h.user.bookmarks.has(lid)!=abandoned,"清理课程拒收的旧书签")
		if slot==0:
			# 先从这道题进入，再实际完成余下的步骤，检查旧书签不能在重玩时复活。
			match sub:
				"paint":
					hand(640,225)
					hand(711,255)
					hand(519,479)
					hand(1174,625)
				"math":
					hand(274,258)
					hand(570,255)
				"english":
					for i in 2:
						h.pointer("down",0,Vector2(555,387))
						h.pointer("move",0,Vector2(618,469))
						h.pointer("up",0,Vector2(625,474))
						if i==0:step(7.0)
			back_once()
			step(.4)
			var check_disk=h.Journal.new()
			check_disk.prepare(sub,h.content,h.user.folder)
			check(h.room=="award" and check_disk.completed.get(lid)==1 and check_disk.bookmarks.is_empty(),"新星星和删除书签一起落盘")
			tap("again")
			check(h.room=="lesson" and h.step==1,"重玩完整课程")
			if sub=="paint":
				hand(640,327)
				back_once()
				tap("leave")
				check(h.room=="island" and h.next.id==lid,"已获星课程仍可续画")
				back_once()
				check(h.room=="home" and h.next.id==lid,"首页优先续画最新一张草稿")
				tap("travel")
				tap("node/0")
				check(h.step==2 and h.user.completed.get(lid)==1,"重画接回真实笔迹且不重复授星")
		h._home()
	h.user=origin
	h.sketches.clear()
	h._home()
	step()
	if sub=="paint":return
	var legacy=h.Journal.new()
	var folder:=root_dir.path_join("legacy")
	legacy.prepare(sub,h.content,folder)
	legacy.reached(lid)
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(legacy.primary))
	base.erase("bookmarks")
	for mark in [null,{},{"at":true,"total":4,"key":"test"},{"at":1.5,"total":3,"key":"test"},{"at":1,"total":65,"key":"test"},{"at":1,"total":2,"key":"a".repeat(141)},{"at":1,"total":2,"key":"a\nb"},{"at":1,"total":2,"key":"abc","more":false}]:
		if mark!=null:base.bookmarks={lid:mark,"gone":{"at":1,"total":3,"key":"ok"}}
		var f:=FileAccess.open(legacy.primary,FileAccess.WRITE)
		f.store_string(JSON.stringify(base))
		f.close()
		var test=h.Journal.new()
		test.prepare(sub,h.content,folder)
		check(test.bookmarks.is_empty() and test.completed.get(lid,0)==1 and not test.blocked,"新旧旅行册兼容且坏书签不伤星星")

func check_solved_background(sub:String,behind_settings:bool=false) -> void:
	# 在末题的庆祝刚开始时切后台，再从文件打开旅行册，防止只在内存里记过关。
	var origin=h.user
	h.user=h.Journal.new()
	h.user.prepare(sub,h.content,"user://interrupted-"+sub+("-pause" if behind_settings else ""))
	h._home()
	h._map(0,false)
	h._start(h.user.pages[0].lessons[0])
	step()
	var id:String=h.current.id
	match sub:
		"paint":
			hand(640,327)
			hand(640,225)
			hand(711,255)
			hand(519,479)
			hand(1174,625)
			check(h.game.stage_time>=0.0,"刚完成收画")
		"math":
			hand(425,283)
			step(8.4)
			hand(274,258)
			hand(570,255)
			check(h.game.board.completed and h.game.board.round_no==1,"刚完成第二轮")
		"english":
			for turn in 3:
				h.pointer("down",0,Vector2(555,387))
				h.pointer("move",0,Vector2(618,469))
				h.pointer("up",0,Vector2(625,474))
				if turn<2:step(6.4)
			check(h.game.locked and h.game.index==2,"刚完成最后一次挥手")
	check(h.room=="lesson" and h.pending.is_empty() and h.user.completed.is_empty(),"领奖前仍在庆祝")
	if behind_settings:h._action("settings")
	h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var restored=h.Journal.new()
	restored.prepare(sub,h.content,h.user.folder)
	check(h.suspended and restored.completed.get(id,0)==1,"后台重开旅行册已收到星星")
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	step(.42)
	if behind_settings:
		check(h.room=="lesson" and h.modal=="settings" and h.pending.is_empty() and h.reward_on_close,"回前台保留设置，还能操作")
		h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		back_once()
		step(.42)
	check(h.room=="award" and h.user.completed.get(id,0)==1,"回前台仍只奖一次")
	h.user=origin
	h._home()
	step()

func check_echo_edges() -> void:
	var mic:=TestMic.new()
	h.echo._bridge=mic
	h.echo_on=true
	h.echo.enable(true)
	h.echo_item={"key":"Hello, my friend!"}
	h._dialog("echo")
	h.sound.clear()
	step()
	var p:=Vector2(800,478)
	for pair in [["playing","ready"],["recording","quiet"],["request","ready"],["starting","recording"],["unavailable","ready"]]:
		h.echo._change(pair[0])
		h.pointer("down",0,p)
		h.echo._change(pair[1])
		h.pointer("up",0,p)
		check(mic.starts==0 and mic.finishes==0 and mic.stops==0,"按钮换义取消旧手势 "+pair[0])
	h.echo_quiet=0
	h.pointer("down",0,p)
	step(.5)
	h.pointer("up",0,p)
	check(mic.starts==0,"听原声结束松手不收音")
	h.pointer("down",0,p)
	h.echo._change("playing")
	h.echo._change("ready")
	h.pointer("up",0,p)
	check(mic.starts==0,"即使回到同状态也需要再次点按")
	h.pointer("down",0,p)
	h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	h.pointer("up",0,p)
	check(mic.starts==0,"恢复窗口不续用旧触点")
	step()
	for slide in [[p,Vector2(881,478),p],[Vector2(637,478),Vector2(628,478),Vector2(638,478)],[Vector2(648,478),Vector2(1220,40),Vector2(949,478)]]:
		h.pointer("down",0,slide[0])
		h.pointer("move",0,slide[1])
		h.pointer("up",0,slide[2])
		check(mic.starts==0,"脱离按钮或大幅滑动不收音")
	h.pointer("down",0,Vector2(648,478))
	h.pointer("up",0,Vector2(949,478))
	check(mic.starts==0,"未分发移动事件时也不能把横扫当成跟说")
	tap("speak")
	check(mic.starts==1,"新点按发起一次")
	h.echo._change("recording")
	tap("speak")
	check(mic.finishes==1 and mic.starts==1,"收音期间点按只请求结束")
	h.echo._change("playing")
	tap("speak")
	check(mic.stops==1 and mic.starts==1,"回放期间点按仅停止")
	h._dialog("")
	var before:bool=h.user.blocked
	h.user.blocked=true
	h._quit()
	check(h.modal=="quit_unsaved" and h.echo_on and h.echo.status!="off","保存失败时话筒和开关一致")
	tap("close")
	h.user.blocked=before
	h.user.persist()
	check(h.modal=="" and not h.user.failed and h.echo.status!="off","放弃退出继续玩时保留本次家长设置")
	h._dialog("settings")
	h.echo_on=false
	h.echo.enable(false)
	h.echo._bridge=null
	step()

func check_rest_prize(opened:bool) -> void:
	var heading:float=h.prize._heading
	h._dialog("rest")
	check(not h.prize.visible and h.prize_open==opened,"提醒时隐藏礼盒")
	back_once()
	check(h.prize.visible and h.prize_open==opened and h.prize._heading==heading,"提醒关闭后保持礼盒状态")

func check_protected_partner(sub:String) -> void:
	var root_path:String=h.passport.folder(3)
	DirAccess.make_dir_recursive_absolute(root_path)
	var file:String=root_path.path_join("journal.json")
	var draft:=FileAccess.open(file,FileAccess.WRITE)
	draft.store_string("{旧册损坏")
	draft.close()
	var protected=h.Journal.new()
	protected.prepare(sub,h.content,root_path)
	protected.persist()
	check(protected.blocked and protected.failed and h.user.count_at(root_path)==-2,"只有损坏旧册时禁止写入")
	tap("companions")
	tap("person/3")
	tap("use_partner")
	check(h.passport.slot==0 and h.modal=="companions" and h.counts[3]==-2,"损坏册不能被当成新册")
	check(FileAccess.get_file_as_string(file)=="{旧册损坏" and not FileAccess.file_exists(file+".new"),"保留损坏文件待恢复")
	tap("close")
	var origin=h.user
	h.user=protected
	back_once()
	tap("quit")
	check(h.modal=="quit_unsaved","退出时识别不能写入的旅行册")
	hold("discard",.4)
	check(h.modal=="quit_unsaved","短按不放弃新进度")
	back_once()
	check(h.room=="home" and h.modal.is_empty(),"未保存退出可返回")
	h.user=origin

func check_late_stamp() -> void:
	var done:Dictionary=h.user.completed
	var last:String=h.user.last
	h.user.completed={}
	h.user.last=""
	h.user.recent_island=h.user.pages[6].id
	h.user.souvenirs[h.user.recent_island]=true
	h._home()
	step()
	tap("book")
	tap("stamps")
	check(h.sticker_page==1 and h.world==0,"零星且只有第七岛纪念章时自动翻页")
	tap("stamp/6")
	check(h.sticker_index==6,"第七岛章可点听")
	back_once()
	back_once()
	h.user.souvenirs.clear()
	h.user.recent_island=""
	h.user.completed=done
	h.user.last=last

func check_profiles(sub:String) -> void:
	h._home()
	step()
	var old_path:String=h.user.folder
	var total:int=h.user.course.size()
	check(old_path=="user://"+sub and h.passport.slot==0,"第一本旅行册保留原路径")
	h.hud._layout()
	check(not h.hud.boxes.has("companions"),"初次家庭使用不增加首页入口")
	tap("settings")
	tap("companions")
	check(h.modal=="companions" and h.counts==[total,-1,-1,-1],"只读卡片，未选旅伴尚未建档")
	tap("person/2")
	tap("close_more")
	check(h.passport.slot==0 and h.modal=="","预览后取消不切换")
	tap("settings")
	tap("companions")
	back_once()
	check(h.modal=="settings","系统返回回到原有设置页")
	tap("companions")
	if sub=="english":h.echo_on=true
	tap("person/1")
	tap("use_partner")
	var new_path:String=h.user.folder
	check(new_path!=old_path and h.passport.slot==1 and not h.echo_on,"切换旅行册不继承录音授权")
	check(h.user.completed.is_empty() and h.user.last.is_empty() and h.world==0 and h.outfit=="sprout","新旅伴从自己的第一关开始")
	check(not h.user.pref.voice and not h.sound.pref.voice,"继承静音偏好")
	var selector=h.Passport.new()
	selector.open(sub)
	check(selector.slot==1 and not selector.choose(-1) and not selector.choose(4),"选择持久化和越界保护")
	tap("free")
	check(h.current.storage==new_path,"本地作品目录独立")
	if sub=="paint":
		check(h.game.album.root==new_path+"/album" and h.game.theatre_store.folder==new_path+"/puppets","新画册和纸偶架不混用")
	elif sub=="english":
		check(h.game.notebook.filename==new_path+"/listening.json","新旅伴复习计划分开存放")
		hand(957,559)
		if h.game.radio.house!=null:
			check(h.game.radio.house.journal.filename==new_path+"/dollhouse.json","生活小屋独立")
			back_once()
		else:check(false,"生活小屋入口")
	else:
		check(h.game.street.location==new_path,"数学小街独立")
		hand(205,350)
		var garden=h.game.street.active
		var target:String=garden.path+".pending"
		var p:Vector2=garden.cell_at(0)
		check(DirAccess.make_dir_recursive_absolute(target)==OK,"模拟花园存储失败")
		hand(p.x,p.y)
		back_once()
		check(h.modal=="unsaved" and h.child_return and h.game.street.active==garden,"小街保留堆好的花园")
		tap("retry_save")
		check(h.modal=="unsaved" and h.game.street.active==garden,"重试失败不换房间")
		check(DirAccess.remove_absolute(target)==OK,"恢复花园写入")
		tap("retry_save")
		check(h.room=="lesson" and h.game.street.active==null and h.modal=="","重试完成后只退回小街")
		hand(205,350)
		check(h.game.street.active._total()==1,"重进时有一块积木")
		back_once()
	back_once()
	if h.modal=="":back_once()
	if h.modal=="leave":tap("leave")
	check(h.room=="home","新档退出自由活动")
	h.user.reached(h.user.course[0])
	check_outing(sub)
	check_tales(sub)
	check_voyage(sub)
	check_lantern(sub)
	h.user.persist()
	tap("companions")
	check(h.counts==[total,1,-1,-1],"个人旅行卡显示独立星星")
	tap("person/0")
	tap("use_partner")
	check(h.user.folder==old_path and h.user.completed.size()==total and h.user.souvenirs.is_empty() and h.outfit=="miracle","返回原旅伴找回星星和造型")
	selector=h.Passport.new()
	selector.open(sub)
	check(selector.slot==0,"第一册可重新选中")
	var temp:=FileAccess.open(selector.current,FileAccess.WRITE)
	temp.store_string("{半截")
	temp.close()
	selector=h.Passport.new()
	selector.open(sub)
	check(selector.slot==1,"选择文件写坏仍保留上一本有效选择")
	check(selector.choose(0),"恢复后再次选回第一册")
	var archived=h.Journal.new()
	archived.prepare(sub,h.content,new_path)
	check(archived.completed.size()==1 and archived.souvenirs.has(archived.pages[0].id),"第二册星星和纪念章独立")

func drag_from(x:int,y:int,a:int,b:int) -> void:
	step()
	var p:=Vector2(x,y)
	h.pointer("down",0,p)
	for i in range(1,11):
		h.pointer("move",0,p.lerp(Vector2(a,b),i*.1))
		step(.05)
	h.pointer("up",0,Vector2(a,b))
	step()

func check_outing(sub:String) -> void:
	var first:String=h.user.pages[0].id
	var before:Dictionary=h.user.completed.duplicate()
	var restore_id:String=h.user.last
	check(h.stamps.size()==h.user.pages.size() and h.field_script!=null,"每岛都有活动和纪念章")
	tap("book")
	tap("stamps")
	check(h.modal=="stamps" and h.sticker_index<0,"纪念册打开")
	tap("left")
	var last:int=h.user.pages.size()-1
	check(h.sticker_page==last/6,"纪念册末页")
	tap("stamp/"+str(last))
	check(h.sticker_index==last and h.user.souvenirs.is_empty(),"预览不发章")
	drag_from(934,380,259,380)
	check(h.sticker_page==0 and h.sticker_index==-1,"滑动翻页")
	tap("stamp/0")
	tap("stamp_island")
	check(h.room=="island" and h.world==0,"按章找到活动")
	hold("outing",.8)
	check(h.room=="island","长按只读出活动名字")
	tap("outing")
	if h.room!="lesson" or h.game==null:
		check(false,"没能进入岛上活动")
		return
	var g=h.game
	check(h.current.id=="outing" and h.current.storage==h.user.folder,"工坊跟随旅伴")
	tap("settings")
	check(h.modal=="settings","工坊暂停")
	back_once()
	check(h.modal=="" and h.room=="lesson","恢复工坊")
	match sub:
		"paint":
			hand(1204,195)
			drag_from(744,420,792,420)
			hand(125,565)
			hand(640,420)
			check(g.clay.layer=="stamp" and g.clay.data.marks.size()==1,"陶器盖印")
			hand(914,653)
			check(g.modal=="confirm_fire","烧制前确认")
			hand(640,388)
			check(g.page=="kiln","进入窑炉")
			step(13)
			check(g.page=="result" and g.book.cooked and g.archive.list(true).size()==1,"烧好并记入展台")
		"math":
			check(g.state.stack.size()==2 and not g.finished,"积木城预放")
			hand(535,359)
			check(g.finished and g.state.done and g.state.stack.size()==3,"补好台阶")
		"english":
			hand(831,495)
			hand(574,649)
			step(.9)
			check(g.trail.rank==1 and g.orbit.side==1,"按线索转弯")
			hand(449,495)
			hand(640,475)
			drag_from(640,475,174,645)
			check(g.trail.rank==4 and g.trail.pocket==["letter"],"信收进背包")
			hand(443,649)
			step(.9)
			drag_from(174,645,449,495)
			step(8)
			check(g.page=="won" and g.journal.has(0,0),"送达信件并收藏")
	check(h.user.souvenirs.size()==1 and h.user.souvenirs.has(first),"第一枚纪念章")
	var rev:int=h.user.revision
	h.exhibit()
	check(h.user.revision==rev and h.user.completed==before and h.user.last==restore_id,"不重发章或挤走课程")
	if sub=="paint":hand(1146,655)
	elif sub=="english":hand(250,642)
	else:
		back_once()
		tap("leave")
	check(h.room=="island","离开活动回岛")
	tap("outing")
	g=h.game
	if g!=null and h.room=="lesson":
		if sub=="paint":check(g.book.resumed and g.book.cooked and g.clay.data.marks.size()==1,"重进陶坊保留作品")
		elif sub=="math":check(g.state.done and g.state.stack.size()==3,"重进积木城保留搭法")
		else:check(g.trail.path==1 and g.journal.count()==1,"重进寻宝队切换线索")
		back_once()
		if h.modal=="leave":tap("leave")
	else:check(false,"重进工坊")
	check(h.room=="island","返回岛上")
	back_once()
	tap("book")
	tap("stamps")
	tap("stamp/0")
	check(h.sticker_index==0 and h.user.souvenirs.has(first),"重听盖好的章")
	back_once()
	check(h.room=="collection" and h.modal=="","返回星星册")
	back_once()
	check(h.room=="home","从纪念册按层回家")

func play_page(sub:String,page:int) -> void:
	if sub=="paint":
		var paint:=[[[684,345],[795,316],[911,351]],[[415,286],[710,235],[928,301]],[[577,343],[675,408],[831,340],[912,404]]]
		for p in paint[page]:hand(p[0],p[1])
	elif sub=="math":
		if page==0:
			for p in [[273,285],[385,241],[479,305]]:hand(p[0],p[1])
		elif page==1:
			hand(267,345)
			hand(376,345)
		else:
			drag_from(391,432,307,275)
			drag_from(541,432,529,275)
			drag_from(787,432,882,275)
	else:
		if page==0:hand(493,360)
		elif page==1:
			hand(829,332)
			hand(829,332)
		else:drag_from(434,375,852,385)
	step(1.15)

func check_tales(sub:String) -> void:
	if h.book_script==null:
		check(false,"小岛缺少故事书")
		return
	var old_motion:bool=h.motion
	var old_voice:bool=h.user.pref.voice
	var stars:Dictionary=h.user.completed.duplicate()
	var seals:Dictionary=h.user.souvenirs.duplicate()
	var previous:String=h.user.last
	h.user.pref.voice=false
	h.motion=true
	h.user.pref.motion=true
	tap("book")
	tap("stamps")
	tap("stamp/0")
	tap("stamp_island")
	hold("tale",.8)
	check(h.room=="island" and h.world==0,"长按书本只预听")
	tap("tale")
	step(1.1)
	if h.room!="lesson" or h.game==null or h.current.id!="tale":
		check(false,"无法打开立体书")
		return
	var r=h.game
	check(h.total==3 and h.step==1 and r.page==0 and not r.turning() and not r.complete(),"新故事从一幕开始")
	if r.turning():return
	hand(103,483)
	check(r.page==0,"首页不向前循环")
	drag_from(1177,280,1165,466)
	check(r.page==0,"垂直滑动不误翻")
	drag_from(1177,280,967,288)
	step(1.0)
	check(r.page==1 and not r.turning(),"沿纸边向左滑入下一幕")
	hand(101,487)
	step(1.0)
	check(r.page==0,"点卷角向前翻")
	tap("hint")
	hand(933,670)
	check(not r.complete(),"点朗读和提示不会代替孩子操作")
	var bookmark_revision:int=r.shelf.revision
	hand(640,669)
	check(r.listening and r.echo_line().is_empty(),"整本听期间没有话筒入口")
	step(40.0)
	check(not r.listening and r.page==2 and not r.complete() and r.shelf.revision==bookmark_revision,"整本听完不代做、不轮播、不改书签")
	hand(99,591)
	step(1.0)
	hand(99,591)
	step(1.0)
	for page in 3:
		check(not r.turning() and r.page==page and not r.complete(),"阅读到第 "+str(page+1)+" 幕")
		var block:String=""
		if page==1:
			block=r.shelf.path(1-r.shelf.side)+".part"
			check(DirAccess.make_dir_recursive_absolute(block)==OK,"第二幕存储位置已占用")
		if sub=="english":
			var before:Dictionary=r.echo_line()
			check(not before.is_empty() and r.script_data().tell.has(before.key),"回声对应开场白")
		play_page(sub,page)
		if page==1:
			back_once()
			check(h.modal=="unsaved" and r.complete(),"存储失败保留第二幕")
			tap("retry_save")
			check(h.modal=="unsaved" and r.complete(),"重试没成功仍保留")
			check(DirAccess.remove_absolute(block)==OK,"恢复第二幕的存储位置")
			tap("retry_save")
			check(h.room=="island","保存成功再回岛")
			tap("tale")
			step(1.0)
			r=h.game
			check(r.page==1 and r.complete(),"重进已保存的第二幕")
		if sub=="english":
			var reply:Dictionary=r.echo_line()
			check(not reply.is_empty() and r.script_data().done.has(reply.key),"回声对应完成句")
		check(r.complete() and r.try_preserve(),"完成并保存第 "+str(page+1)+" 幕")
		var state:Dictionary=r.shelf.pages[page].duplicate(true)
		hand(365,671)
		check(r.shelf.pages[page]==state and r.complete(),"轻点不丢进度")
		h.pointer("down",0,Vector2(365,670))
		step(1.9)
		h.pointer("cancel",0,Vector2(365,670))
		step()
		check(r.complete(),"长按取消不重置")
		if page<2:
			hand(1150,599)
			step(1.0)
			if page==0:
				back_once()
				tap("leave")
				tap("tale")
				step(1.0)
				r=h.game
				check(r.page==1 and not r.complete(),"书签记住没动手的第二幕")
				hand(100,603)
				step(1.0)
				check(r.complete() and r.page==0,"上一页保留亲手完成的动作")
				hand(1153,597)
				step(1.0)
	hand(1153,603)
	step(.7)
	check(h.room=="island" and h.modal=="","合上故事书回岛")
	tap("tale")
	step(.95)
	r=h.game
	check(r.page==0 and r.complete(),"再读从第一幕开始，作品保留")
	h.pointer("down",0,Vector2(365,669))
	step(1.92)
	h.pointer("up",0,Vector2(365,669))
	step(.8)
	check(not r.complete(),"按住再松手仅重玩本页")
	hand(1147,596)
	step(1.0)
	check(r.page==1 and r.complete(),"下一幕没有被重置")
	hand(640,669)
	step(1.0)
	back_once()
	check(h.room=="lesson" and h.modal=="" and not r.listening,"朗读返回先停止")
	back_once()
	tap("leave")
	back_once()
	check(h.room=="home" and h.user.last==previous and h.user.completed==stars and h.user.souvenirs==seals,"故事书和课程、纪念章分开")
	h.motion=old_motion
	h.user.pref.motion=old_motion
	h.user.pref.voice=old_voice

func check_lantern(sub:String) -> void:
	if h.lantern_script==null:
		check(false,"缺少心愿灯或课程索引未通过")
		return
	var stars:Dictionary=h.user.completed.duplicate()
	var seals:Dictionary=h.user.souvenirs.duplicate()
	var previous:String=h.user.last
	var muted:bool=not h.user.pref.voice
	var old_motion:bool=h.motion
	var plan=h.lights
	check(plan.user==h.user and plan.links.size()==36,"换本后读取当前的星星")
	check(plan.goal(0,0).id==h.user.course[0] and plan.mask(0)==1,"已有首课星星直接点亮")
	for word in plan.voices():
		check(h.sound.voices.has(word),"灯前台词 "+word)
	h.user.pref.voice=false
	h.user.pref.motion=false
	h.motion=false
	h.user.last=h.user.course[0]
	tap("travel")
	step(1.3)
	var from:int=h.world
	tap("pages")
	tap("left")
	var atlas:int=h.atlas_page
	h.hud._layout()
	var key:Rect2=h.hud.boxes["lantern"]
	for tag in h.hud.boxes:
		if tag!="lantern":check(not key.intersects(h.hud.boxes[tag]),"心愿灯与选岛热区独立 "+tag)
	var button:Vector2=key.get_center()
	h.pointer("down",2,button)
	h.pointer("up",2,button)
	h._process(.08)
	check(h.pending=="prepare_side" and h.waiting_side.id=="lantern" and h.ticket_art.ends_with("lantern.webp"),"首开灯景前先交入场画")
	back_once()
	check(h.room=="atlas" and h.pending=="" and h.waiting_side.is_empty() and not h.started_side.has("lantern"),"入场画可取消且不吞下次入场")
	hold("lantern",.86)
	check(h.room=="atlas" and h.heard,"长按听灯名，不进入")
	tap("lantern")
	if h.current.id!="lantern" or h.game==null:
		check(false,"跨页进入心愿灯")
		return
	var g=h.game
	check(h.started_side.has("lantern") and h.waiting_side.is_empty(),"首次加载不重复出示")
	check(g.mask==1 and g.index==0 and g.selected==1 and g.total_lit==0,"灯指向还没玩的课")
	check(h.art==h.texture("res://"+sub+"/backdrops/lantern.webp"),"独立灯景")
	for k in 12:
		check(g.index==k and g.mask==(1 if k==0 else 0),"灯号与三件宝物状态")
		for slot in 3:
			hand(949,174+131*slot)
			check(g.selected==slot and g.caption==(plan.shared[k].items[slot][1] if k==0 and slot==0 else plan.paths[k][slot].link),"选中各灯真实景物与台词")
		hand(1238,366)
	check(g.index==0 and g.selected==1,"第十二盏后转回第一盏")
	var p:=Vector2(949,436)
	h.pointer("down",0,p)
	g.down_at-=740
	h.pointer("up",0,p)
	check(g.caption==plan.goal(0,2).name and g.selected==1,"低帧长按只听课程名")
	hand(1057,675)
	check(g.with_family and not g.lamp.visible,"打开家庭说明")
	hand(949,174)
	check(g.selected==1 and g.with_family,"说明不穿透")
	back_once()
	check(not g.with_family and g.lamp.visible and h.modal=="","系统返回先关闭说明")
	hand(1057,675)
	hand(948,585)
	check(not g.with_family,"说明底部返回按钮")
	var original:float=g.lamp._angle
	drag_from(392,370,550,382)
	check(not is_equal_approx(original,g.lamp._angle) and g.selected==1,"旋转不选课")
	drag_from(614,668,310,670)
	check(g.index==1,"底部滑动向后")
	hand(44,366)
	check(g.index==0 and h.user.completed==stars,"翻灯不加星星")
	h.pointer("down",0,Vector2(949,566))
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	step()
	h.pointer("up",0,Vector2(949,566))
	check(h.game==g and h.pending.is_empty(),"挂起取消出发")
	p=Vector2(949,566)
	h.pointer("down",0,p)
	h.pointer("up",0,p)
	check(h.pending=="from_lamp","先挂起跳转")
	back_once()
	check(h.game==g and h.light_course.is_empty() and h.pending.is_empty(),"系统返回取消挂起的课程")
	hand(949,566)
	check(h.current.id==plan.goal(0,1).id and h.in_lantern_course(),"进入原本的正课")
	back_once()
	if h.modal=="":back_once()
	if h.modal=="leave":tap("leave")
	check(h.current.id=="lantern" and h.game.selected==1 and h.user.completed==stars,"未完成也能回原灯，保留选择")
	for slot in [1,2,0]:
		hand(949,174+131*slot)
		hand(949,566)
		check(h.current.id==plan.goal(0,slot).id and h.in_lantern_course(),"点灯对应课程和编号")
		h.win()
		step(.55)
		check(h.room=="award" and h.first_win==(slot!=0),"正课领奖与重玩")
		if slot==2:back_once()
		else:tap("forward")
		check(h.current.id=="lantern" and h.world==from and h.light_course.is_empty(),"回到选灯前的岛屿上下文")
		if h.current.id!="lantern":return
		check(h.game.mask==(3 if slot==1 else 7) and h.game.total_lit==(0 if slot==1 else 1),"新星实时点亮")
		check(h.game.new_piece==(slot if slot!=0 else -1),"只为首次点亮揭晓")
		step(1.65)
	check(h.user.completed.size()==3 and h.user.souvenirs==seals,"重玩不增星，三颗星共用原进度")
	back_once()
	check(h.modal=="leave","离灯前二次确认")
	tap("leave")
	check(h.room=="atlas" and h.atlas_page==atlas and h.game==null,"回到原来的选岛页")
	back_once()
	check(h.room=="island" and h.world==from,"返回原来小岛")
	back_once()
	check(h.room=="home","心愿灯完整返程")
	h.user.completed=stars
	h.user.last=previous
	h.user.pref.voice=not muted
	h.user.pref.motion=old_motion
	h.motion=old_motion
	h._home()
	step()

func check_voyage(sub:String) -> void:
	if h.voyage_script==null:
		check(false,"选岛缺少星光港活动")
		return
	var old_motion:bool=h.motion
	var old_voice:bool=h.user.pref.voice
	var stars:Dictionary=h.user.completed.duplicate()
	var seals:Dictionary=h.user.souvenirs.duplicate()
	var previous:String=h.user.last
	var mark:String=h.user.recommendation().id
	h.user.pref.voice=false
	h.motion=false
	h.user.pref.motion=false
	tap("travel")
	step(1.3)
	var from:int=h.world
	tap("pages")
	tap("left")
	var atlas:int=h.atlas_page
	check(h.room=="atlas" and atlas!=from/6,"选岛翻页还有活动")
	h.hud._layout()
	var key:Rect2=h.hud.boxes["voyage"]
	for tag in h.hud.boxes:
		if tag!="voyage":check(not key.intersects(h.hud.boxes[tag]),"活动与选岛热区独立 "+tag)
	for word in [h.voyage.name,h.voyage.invite,h.voyage.path]:
		check(h.sound.voices.has(word),"活动口播 "+word)
	hold("voyage",.9)
	check(h.room=="atlas" and h.heard,"长按听活动名，不误进")
	tap("voyage")
	step(.7)
	if h.room!="lesson" or h.game==null or h.current.id!="voyage":
		check(false,"打开星光港")
		return
	check(h.current.storage==h.user.folder and h.current.buddy==h.user.pages[from].buddy,"海港使用当前档案与岛上伙伴")
	check(h.game.has_method("try_preserve") and h.game.has_method("abandon_changes"),"海港支持写入失败处理")
	check(h.art==h.texture("res://"+sub+"/backdrops/voyage.webp"),"海港使用对应新背景")
	var original=h.game
	tap("settings")
	check(h.modal=="settings","活动内设置暂停")
	back_once()
	check(h.modal=="" and h.room=="lesson" and h.game==original,"暂停后活动仍在")
	h.pointer("down",0,Vector2(619,340))
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	step(.55)
	check(h.active==-1 and h.room=="lesson","活动切后台取消悬空手指")
	tap("hint")
	step(.8)
	match sub:
		"english":check_first_train(false)
		"math":check_first_bus(false)
		"paint":check_first_bay(false)
	check(h.room=="lesson" and h.game.try_preserve(),"保存活动旅程")
	for remaining in 5:
		if h.modal!="" or h.room!="lesson":break
		back_once()
	check(h.room=="lesson" and h.modal=="leave","活动末级返回会确认")
	tap("close")
	check(h.room=="lesson" and h.game==original,"留在活动页")
	back_once()
	tap("leave")
	check(h.room=="atlas" and h.game==null and h.atlas_page==atlas,"离开活动释放场景并回原选岛页")
	h.motion=true
	h.user.pref.motion=true
	tap("voyage")
	step(1.1)
	match sub:
		"english":check_first_train(true)
		"math":check_first_bus(true)
		"paint":check_first_bay(true)
	h.exit_game()
	step(1.0)
	check(h.room=="atlas" and h.atlas_page==atlas,"由活动内部回原页")
	back_once()
	check(h.room=="island" and h.world==from,"选岛页返回原来的岛")
	back_once()
	check(h.room=="home" and h.user.completed==stars and h.user.souvenirs==seals,"课外不改变星星、纪念章")
	check(h.user.last==previous and h.user.recommendation().id==mark,"海港不改变课序")
	h.user.pref.voice=old_voice
	h.motion=old_motion
	h.user.pref.motion=old_motion

func check_first_bay(resume:bool) -> void:
	var g=h.game
	var report:Dictionary=g.diagnostic()
	if not resume:
		check(report.first and report.page=="studio" and report.marks==0,"第一次在画游海湾画画")
		hand(1140,545)
		report=g.diagnostic()
		check(report.page=="studio" and not report.completed and report.works==0,"先落笔再下水")
		hand(640,340)
		report=g.diagnostic()
		check(report.marks==1 and report.page=="studio","轻点鱼身有一个点")
		late_listen(1140,545)
		check(g.diagnostic().page=="studio" and g.diagnostic().releases==0,"慢帧按入海只试听")
		hand(1140,545)
		step(1.35)
		report=g.diagnostic()
		check(report.completed and report.releases==1 and report.last_release>=0,"把刚画的伙伴送到海里")
		drag_from(430,296,785,414)
		step(1.8)
		check(g.diagnostic().routes==1,"给海里的伙伴画一条路")
		hand(481,651)
		check(g.diagnostic().mode=="feed","选鱼食")
		hand(654,297)
		step(3.4)
		report=g.diagnostic()
		check(report.fed==1,"亲手画的鱼游过来吃鱼食")
	check(report.page=="sea" and report.works==1 and report.crew==1 and report.resumed==resume,"海湾相册和水中伙伴随当前旅伴保存")

func check_first_bus(resume:bool) -> void:
	var g=h.game
	var report:Dictionary=g.diagnostic()
	check(report.page=="road" and report.id==0,"小巴在第一条路")
	if not resume:
		check(report.first and report.stop==6 and report.aboard==0,"小巴初到站，座位空着")
		hand(477,360)
		step(2.2)
		report=g.diagnostic()
		check(not report.busy and report.stop==7 and report.route=="H" and report.aboard==1,"接到第一位朋友")
		hand(752,376)
		step(2.2)
		report=g.diagnostic()
		check(g.controls.hit(g.scene.lens.station(7))=="","到站后不可再选路口")
		var at:Vector2=g.scene.lens.project(g.scene.phase.at,24)
		hand(at.x,at.y)
	check(g.store.paint==1,"点车身领取新颜色，重进保留")
	check(not report.busy and report.stop==8 and report.route=="HI" and report.aboard==0,"送到站下车")
	check(report.finished and report.earned==1 and report.completed_now!=resume,"小巴留一份旅行记录，重进不重复授予")

func late_listen(x:float,y:float) -> void:
	step()
	var p:=Vector2(x,y)
	h.pointer("down",1,p)
	h.game.hand.down_at-=660
	h.pointer("up",1,p)
	step()

func check_first_train(resume:bool) -> void:
	var g=h.game
	var trip=g.trip
	if not resume:
		check(trip.page=="story" and trip.station==0 and trip.phase==0,"从第一站开始")
		late_listen(370,293)
		check(trip.phase==0 and g.pending=="","慢帧听单词不会替孩子答题")
		# 找玩具、让它动起来、换掉开头的字母、自己拼、再听韵尾。每次都走实际手势。
		var steps:=[[370,293,1],[640,293,2],[640,637,3],[640,293,4],[640,637,4],[852,637,4],[428,637,5],[640,293,6],[370,293,7],[1056,459,8]]
		for action in steps:
			hand(action[0],action[1])
			step(1.2)
			check(trip.phase==action[2] and g.pending=="","列车动作 "+str(action)+" 收到 "+str(trip.phase))
	check(trip.completed and trip.journal.finished()==1 and trip.journal.collected()==3,"列车第一站收藏三份，重进仍在")

func slide_away(key:String,seconds:float) -> void:
	step()
	h.hud._layout()
	var p:Vector2=h.hud.boxes[key].get_center()
	h.pointer("down",0,p)
	step(seconds)
	check(h.pressed==key and h.active==0,"按到时间仍能取消 "+key)
	h.pointer("move",0,p+Vector2(85,0))
	h.pointer("move",0,p)
	h.pointer("up",0,p)
	step(.12)

func check_unsaved() -> void:
	for recover in [true,false]:
		h._home()
		h.current=h.user.extra.duplicate(true)
		h._room("lesson","backdrops/free")
		var draft:=FullDisk.new()
		h.play_area.add_child(draft)
		h.game=draft
		step()
		back_once()
		check(h.modal=="unsaved","存不下时提醒")
		tap("close")
		check(h.room=="lesson" and h.game==draft,"继续编辑保留作品")
		back_once()
		tap("retry_save")
		check(h.modal=="unsaved" and h.game==draft,"重试失败依旧保留")
		hold("discard",.8)
		check(h.modal=="unsaved" and not draft.thrown,"短按不删除")
		slide_away("discard",1.75)
		check(h.modal=="unsaved" and not draft.thrown,"长按划走再滑回保留草稿")
		if recover:
			draft.available=true
			tap("retry_save")
		else:hold("discard",1.7)
		check(h.room=="home" and draft.thrown!=recover and draft.kept>=3,"保存成功或主动放弃才离开")

	# 子活动返回与作品直接返回分别走完整的重试流程。
	for inner in [true,false]:
		h._home()
		h.current=h.user.extra.duplicate(true)
		h._room("lesson","backdrops/free")
		var draft:=FullDisk.new()
		h.play_area.add_child(draft)
		h.game=draft
		step()
		if inner:h.cannot_store()
		else:h.exit_game()
		step()
		check(h.modal=="unsaved" and h.pending=="" and h.game==draft,"失败时不卸载活动")
		if inner:
			back_once()
			check(not h.child_return and draft.resumed==0,"取消重试不跳页")
			h.cannot_store()
		draft.available=true
		tap("retry_save")
		check((draft.resumed==1 and h.room=="lesson") if inner else (h.room=="home" and draft.resumed==0),"成功后只执行原操作")
	h._home()
	h.current={"id":"village","name":"我的小镇","buddy":h.user.pages[0].buddy}
	h._room("village","map")
	var mock:=FullDisk.new()
	h.play_area.add_child(mock)
	h.game=mock
	step()
	back_once()
	check(h.modal=="unsaved" and h.game==mock,"无法写盘时保留小镇摆设")
	mock.available=true
	tap("retry_save")
	check(h.room=="collection","重试成功回原来的星星册")

func check_breaks(sub:String) -> void:
	check(h.user.break_minutes==0,"首次启动不弹小憩提醒")
	tap("settings")
	tap("times")
	check(h.modal=="times","选择小憩间隔")
	tap("minutes/1")
	check(h.modal=="settings" and h.user.break_minutes==10,"每十分钟小憩")
	var copy=h.Journal.new()
	copy.prepare(sub,h.content)
	check(copy.break_minutes==10,"提醒偏好重启保留")
	tap("close")
	h.session=h.rest_after
	h.elapsed=15
	h.last_tap=0
	var gap:=Vector2(105,340)
	h.pointer("down",12,gap)
	step(4.25)
	check(h.active==12 and h.modal=="","按住时不打扰")
	h.pointer("up",12,gap)
	step(2.4)
	check(h.modal=="","松手后有缓冲时间")
	step(2.4)
	check(h.modal=="rest","空闲时提醒")
	var page:int=h.rest_page
	var session:float=h.session
	tap("stretch")
	check(h.rest_page!=page and h.session==session,"小憩可换活动且不计时")
	back_once()
	check(h.room=="home" and h.modal=="" and h.rest_after>h.session,"退出提醒后延后计时")
	tap("settings")
	tap("times")
	tap("minutes/0")
	tap("close")
	check(h.user.break_minutes==0 and h.modal=="","可关闭小憩")

func check_storage(sub:String) -> void:
	var directory:="user://isolation/"+sub
	var sample=h.Journal.new()
	sample.prepare(sub,h.content,directory)
	sample.reached(sample.course[0])
	sample.reached(sample.course[1])
	check(not sample.failed,"常规存档")
	var good:=FileAccess.get_file_as_string(sample.primary)
	for pair in [
		[sample.primary+".new",good],
		[sample.primary,"{断电"],
		[sample.primary+".next",JSON.stringify({"revision":87,"completed":{sample.course[0]:[]}})]
	]:
		var f:=FileAccess.open(pair[0],FileAccess.WRITE)
		f.store_string(pair[1])
		f.close()
	var fresh=h.Journal.new()
	fresh.prepare(sub,h.content,directory)
	check(fresh.revision==2 and fresh.completed.size()==2,"读取完整新稿，忽略截断及异常值")
	fresh.reached(sample.course[2])
	fresh=h.Journal.new()
	fresh.prepare(sub,h.content,directory)
	check(fresh.revision==3 and fresh.completed.size()==3,"恢复后继续写入")
	fresh.swap("effects")
	var broken:=FileAccess.open(fresh.primary,FileAccess.WRITE)
	broken.store_string(JSON.stringify({"revision":"5","completed":{},"seconds":[]}))
	broken.close()
	fresh=h.Journal.new()
	fresh.prepare(sub,h.content,directory)
	check(fresh.completed.size()==3 and fresh.revision==3 and fresh.pref.effects,"主档损坏回到上份有效记录")

func finish() -> void:
	h._release()
	h.sound.clear()
	h.free()
	print("检查 ",count," 项，问题 ",issues.size())
	quit(0 if issues.is_empty() else 1)
