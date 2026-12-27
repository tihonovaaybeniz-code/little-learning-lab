extends Node2D
## 统一处理屏幕坐标、学习进度和声音。具体怎么玩全部交给当前学科。
const Reflections=preload("res://common/reflections.gd")
const Catalog=preload("res://islets/prize/catalog.gd")
const Journal=preload("res://common/journal.gd")
const Passport=preload("res://common/passport.gd")
const Guideway=preload("res://common/guideway/plan.gd")
const WORKSHOPS:={
	"paint":["彩陶坊","1f3a8","岛上有个彩陶坊，可以捏陶器，画花纹。","捏形状，画花纹，转着看自己做的彩陶。"],
	"math":["积木城","1f9e9","去积木城吧，一起搭一座小镇。","换一个方向观察积木，看一看哪里还少一块。"],
	"english":["寻宝队","1f5fa","听听小伙伴的线索，一起来寻宝吧。","把听到的线索放在一起，找出小镇里的宝物。"]
}
# 选岛页上的活动跨岛开放，保留原来的伙伴和选岛位置，不影响下一课。
const VOYAGES:={
	"paint":{
		"name":"画游海湾","icon":"1f420","path":"想看小鱼游泳吗？点选岛，找一找小鱼。",
		"invite":"你的画也能游泳，来画游海湾吧！","goal":"给海里的伙伴画上花纹，送它们去游泳。",
		"again":"下次还能回来看看海里的朋友"},
	"math":{
		"name":"奇妙小巴","icon":"1f68c","path":"想开小巴吗？点选岛，找一找小巴。",
		"invite":"小乘客在等你，来开奇妙小巴吧！","goal":"排好路线，开着小巴接送乘客。",
		"again":"下次还能回来接送小乘客"},
	"english":{
		"name":"拼读列车","icon":"1f682","path":"想坐火车吗？点选岛，找一找小火车。",
		"invite":"拼读列车要出发啦！快来听一听，拼一拼。","goal":"听玩具的名字，找出结尾读音一样的词。",
		"again":"下次还能回来找会说英语的玩具"}
}
const SIDE_GAMES:=["free","outing","tale","voyage","lantern","duet","coach","invention","warmup"]
const WARMUPS:={
	"paint":{"name":"彩带滑翔场","icon":"1f308","goal":"让滑翔机沿着手指的路，画出彩带。","again":"下次可以接着放飞彩带"},
	"math":{"name":"数字滑梯","icon":"1f9e9","goal":"用手指铺好数字滑梯，数一数小鸭子。","again":"下次可以接着玩数字滑梯"},
	"english":{"name":"小写字母邮局","icon":"1f4da","goal":"帮小写字母盖好章，把信送给朋友。","again":"下次可以接着送字母信"}
}
const INVENTIONS:={
	"paint":{"name":"万花镜","icon":"1f308","goal":"用笔迹和玻璃珠变出喜欢的花纹。","again":"下次可以接着转动万花镜"},
	"math":{"name":"齿轮花园","icon":"1f9e9","goal":"让齿轮转起来，给小花浇水。","again":"下次可以继续给小花浇水"},
	"english":{"name":"听声吊车","icon":"1f9f8","goal":"听小伙伴的请求，开吊车运玩具。","again":"下次可以继续开吊车"}
}
const COACHES:={
	"paint":["小画师的魔法笔","1f3a8","小老师，教我画两笔，我也想试试你的画法！"],
	"math":["小小修理师","1f9e9","小老师，玩具动不了啦。教我怎么修好它吧！"],
	"english":["小小导演","1f381","小老师，动动道具，教小伙伴说英语吧！"]
}
const DUETS:={
	"paint":["光影小窗","1f308","一起做扇光影小窗吧！你画一边，我画一边，也能自己画两边。"],
	"math":["搭桥伙伴","1f9e9","来当搭桥伙伴吧！一人管一边，也可以自己搭整座桥。"],
	"english":["小镇小店","1f381","欢迎来到小镇小店！可以轮流当小客人和店主，也能自己玩。"]
}
const LightPlan=preload("res://common/lantern/plan.gd")
const Cast=preload("res://common/cast.gd")
const Sound=preload("res://common/sound.gd")
const Island=preload("res://common/islet.gd")
const HUD=preload("res://common/hud.gd")
const Edge=preload("res://common/edge.gd")
const SIZE:=Vector2(1280,720)
const SKINS:={
	"paint":["画画之旅","#EB626B","欢迎来到彩虹画室！一起画出好玩的故事吧！","带上小画笔，我们出发吧！","看看今天想画什么？","1f3a8","1f58c"],
	"math":["数学探险","#138BA8","欢迎来到数学乐园！一起玩数字游戏吧！","我们去找一找，藏在小镇里的数字吧！","今天想去哪里玩呢？","1f9e9","1f9f8"],
	"english":["英语旅行","#8661D2","欢迎来到英语小镇！听一听，和朋友们打个招呼吧！","一起出发，去认识新朋友吧！","点一点，听听他们在说什么。","1f4d6","1f3a4"]
}
var subject:=""
var style:Array
var content
var play_script
var user:=Journal.new()
var way:=Guideway.new()
var route_heard:=-1
var passport:=Passport.new()
var counts:=[]
var partner:=-1
var return_settings:=false
var workshop:Array=[]
var field_script
var book_script
var voyage_script
var voyage:Dictionary={}
var lights:=LightPlan.new()
var light_course:Dictionary={}
var lantern_script
var imprint_time:=0.0
var sticker_page:=0
var sticker_index:=-1
var stamps:Dictionary={}
var imprint_voice:=false
var actor:=Cast.new()
var island:=Island.new()
var hud:=HUD.new()
var sound:=Sound.new()
var play_area:=Node2D.new()
var game
var room:="boot"
var modal:=""
var world:=0
var atlas_page:=0
var current:Dictionary={}
var next:Dictionary={}
var first_win:=false
var sketches:Dictionary={}
var reward_on_close:=false
var _voice_epoch:=0
var transformed:=false
var done_all:=false
var motion:=true
var outfit:=""
var guest:=""
var clock:=0.0
var elapsed:=0.0
var guide:=""
var step:=0
var total:=0
var bounds:=Rect2(Vector2.ZERO,SIZE)
var overlay_time:=0.0
var pressed:=""
var active:=-1
var start_pos:=Vector2.ZERO
var press_bounds:=Rect2()
var press_edge:=0
var left_button:=false
var finger:=Vector2.ZERO
var frame_lock:=0.0
var suspended:=false
var t_last_back:=-1000
var last_system_frame:=-4
var intro_done:=false
var greeting:=""
var ticket:=""
var ticket_world:=0
var travelled:=false
# 只给每类立体活动的首次打开显示入场画。重复进入、课后返回都直接切换。
var started_side:Dictionary={}
var waiting_side:Dictionary={}
var ticket_icon:=""
var ticket_art:=""
var art:Texture2D
var library:Dictionary={}
var session:=0.0
var rest_after:=0.0
var rest_page:=0
var reminders:Dictionary={}
var cue_button:=""
var cue_left:=0.0
var pending:=""
var delay:=0.0
var preview_index:=0
var preview_look:=""
var outfit_list:Array=[]
var preview_world:=0
var reader_index:=0
var toast:=""
var toast_time:=0.0
var swirls:Array=[]
var badges
var emblems
var family:Dictionary={}
var family_index:=0
var trails=preload("res://common/trails/plan.gd").new()
var warmup_script
var warmup:Dictionary={}
var invention_script
var invention:Dictionary={}
var coach_script
var coach:Array=[]
var duet_script
var duet:Array=[]
var duet_origin:Dictionary={}
var duet_contacts:Dictionary={}
# 仅英语包加载。开关只在本次会话内有效，不因保存过其他偏好而保留。
var echo
var echo_on:=false
var echo_item:Dictionary={}
var echo_quiet:=0.0
var echo_press:=""
var child_return:=false
var consent_hold:=0.0
var held_time:=0.0
var touch_started:=0
var heard:=false
var last_tap:=0.0
var ready_after:=0
var discard_hold:=0.0
var wishes:Dictionary={}
var heard_stories:Dictionary={}
var story_delay:=-1.0
var story_remaining:=0.0
var story_line:=""
var map_hint:=-1.0
var memory:=Reflections.new()
var village_script
# 只有本次新增的第一颗和第六颗星出现礼盒，玩具是否可用始终由课程进度决定。
var prize
var growth_stand
var prize_tier:=0
var prize_open:=false
var prize_invite:=-1.0
var prize_return:=""
var prize_drag:=false
var prize_x:=0.0

func _ready() -> void:
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	# Android 导航键与返回手势统一处理，同一个动作可能伴随窗口事件和按键事件。
	get_window().go_back_requested.connect(back)
	subject=str(JSON.parse_string(FileAccess.get_file_as_string("res://config.json")).subject)
	if OS.has_feature("editor"):
		for opt in OS.get_cmdline_user_args():
			if opt.begins_with("subject=") and SKINS.has(opt.trim_prefix("subject=")):
				subject=opt.trim_prefix("subject=")
	style=SKINS[subject]
	content=load("res://"+subject+"/content.gd")
	passport.open(subject)
	user.prepare(subject,content,passport.folder(passport.slot))
	trails.open(subject,user.by_id)
	workshop=WORKSHOPS[subject]
	var warmup_path:="res://"+subject+"/warmup/game.gd"
	if ResourceLoader.exists(warmup_path):
		warmup_script=load(warmup_path)
		warmup=WARMUPS[subject].duplicate()
		warmup.invite=load("res://"+subject+"/warmup/lines.gd").INVITE
	var invention_path:="res://"+subject+"/invention/game.gd"
	if ResourceLoader.exists(invention_path):
		invention_script=load(invention_path)
		invention=INVENTIONS[subject].duplicate()
		invention.invite=load("res://"+subject+"/invention/lines.gd").INVITE
	coach=COACHES[subject]
	var coach_path:="res://"+subject+"/coach/game.gd"
	if ResourceLoader.exists(coach_path):coach_script=load(coach_path)
	duet=DUETS[subject]
	var duet_path:="res://"+subject+"/duet/game.gd"
	if ResourceLoader.exists(duet_path):duet_script=load(duet_path)
	voyage=VOYAGES[subject]
	var voyage_path:="res://"+subject+"/voyage/game.gd"
	if ResourceLoader.exists(voyage_path):voyage_script=load(voyage_path)
	if ResourceLoader.exists("res://common/lantern/game.gd") and lights.open(subject,user):
		lantern_script=load("res://common/lantern/game.gd")
	stamps=JSON.parse_string(FileAccess.get_file_as_string("res://"+subject+"/souvenirs.json"))
	var extra_path:="res://"+subject+"/outing/game.gd"
	if ResourceLoader.exists(extra_path):field_script=load(extra_path)
	if ResourceLoader.exists("res://"+subject+"/tales/spread.gd"):
		book_script=load("res://common/tales/reader.gd")
	way.prepare(self)
	rest_after=float(user.break_minutes)*60
	memory.setup(subject)
	var badge_path:="res://"+subject+"/badge.gd"
	if ResourceLoader.exists(badge_path):badges=load(badge_path).new()
	var family_path:="res://"+subject+"/family.json"
	if FileAccess.file_exists(family_path):family=JSON.parse_string(FileAccess.get_file_as_string(family_path))
	wishes=JSON.parse_string(FileAccess.get_file_as_string("res://"+subject+"/wishes.json"))
	motion=user.pref.motion
	next=_recommended()
	art=texture("res://"+subject+"/home.webp")
	add_child(sound)
	sound.setup(subject,user.pref)
	if subject=="english" and ResourceLoader.exists("res://english/echo.gd"):
		echo=load("res://english/echo.gd").new()
		echo.changed.connect(_echo_changed)
		add_child(echo)
	add_child(island)
	add_child(play_area)
	add_child(actor)
	hud.h=self
	hud.accent=Color(style[1])
	add_child(hud)
	island.visible=false
	get_viewport().size_changed.connect(_fit)
	_fit()
	# 先让首幅场景可绘制。地图和课堂资源分别延后至第一次进入时构建。
	call_deferred("_home")

func _fit() -> void:
	var v:=get_viewport_rect().size
	if v.x<=0 or v.y<=0:return
	var safe:=Rect2(Vector2.ZERO,v)
	if OS.has_feature("android"):
		var physical:=Vector2(DisplayServer.window_get_size())
		if physical.x>0 and physical.y>0:
			var r:=Rect2(DisplayServer.get_display_safe_area()).intersection(Rect2(Vector2.ZERO,physical))
			if r.size.x>physical.x*.64 and r.size.y>physical.y*.64:
				var bar:=maxf(r.position.x,physical.x-r.end.x)
				safe=Rect2(Vector2(bar,r.position.y)*v/physical,Vector2(physical.x-bar*2,r.size.y)*v/physical)
	# 扩展区只补景，不改变相邻按钮的距离；翻转后同一热区仍然对着同一物体。
	var k:=minf(safe.size.x/SIZE.x,safe.size.y/SIZE.y)
	scale=Vector2.ONE*k
	position=safe.get_center()-SIZE*k*.5
	bounds=Rect2(-position/k,v/k)
	if room!="boot":
		_cancel()
		_present()
	queue_redraw()

func texture(path:String) -> Texture2D:
	if not library.has(path):
		if not ResourceLoader.exists(path):return null
		if library.size()>=6:library.erase(library.keys()[0])
		library[path]=load(path)
	return library[path]

func _draw() -> void:
	draw_rect(bounds,Color("#FFF4D7"))
	if art!=null:
		var factor:=bounds.size/art.get_size()
		var used:=art.get_size()*maxf(factor.x,factor.y)
		draw_texture_rect(art,Rect2(bounds.get_center()-used*.5,used),false)
	if room=="lesson":
		draw_rect(bounds,Color(1,.96,.83,.08))
	elif room=="award":
		draw_rect(bounds,Color(.37,.19,.18,.18))

func _guard(seconds:float) -> void:
	# 触点保护期也按真实时间计算，低帧率设备不会因为转场多吞一次按下。
	frame_lock=seconds
	ready_after=Time.get_ticks_msec()+roundi(seconds*1000)

func _room(id:String,background:String) -> void:
	_cancel()
	if room=="award" and prize!=null:prize.stop()
	if room=="award" and growth_stand!=null:growth_stand.stop()
	prize_invite=-1
	imprint_time=0
	imprint_voice=false
	memory.reset()
	sound.clear()
	pending=""
	reward_on_close=false
	swirls.clear()
	toast=""
	modal=""
	child_return=false
	elapsed=0.0
	room=id
	last_tap=0
	cue_button=""
	cue_left=0
	story_remaining=0
	story_delay=-1
	map_hint=-1
	story_line=""
	_guard(.13)
	island.visible=room=="island"
	play_area.visible=room in ["lesson","village"]
	art=texture("res://"+subject+"/"+background+".webp")
	if not art:art=texture("res://"+subject+"/map.webp")
	sound.set_scene(id!="lesson")
	_present()
	hud.queue_redraw()
	queue_redraw()

func _present() -> void:
	var count:=user.completed.size()
	outfit="miracle" if count>=user.course.size() else Cast.get_look(count)
	guest=next.buddy
	var lead_foot:=Vector2.ZERO
	var lead_h:=0.0
	var pos:=Vector2.ZERO
	var high:=0.0
	match room:
		"home":
			lead_foot=Vector2(235,645)
			lead_h=477.0
			pos=Vector2(1043,593)
			high=225.0
		"island":
			guest=user.pages[world].buddy
			pos=Vector2(143,622)
			high=151.0
		"lesson","village":
			guest=current.buddy
			pos=Vector2(158,85)
			high=72.0
		"award":
			guest=current.buddy
			lead_foot=Vector2(230,640)
			lead_h=465.0
			pos=Vector2(1061,579)
			high=227.0
		"collection":
			guest=user.pages[preview_world].buddy
			outfit=preview_look
			lead_foot=Vector2(302,605)
			lead_h=469.0
			pos=Vector2(565,568)
			high=201.0
	actor.present(outfit,guest,lead_foot,lead_h,pos,high,room,subject,count)

func _recommended() -> Dictionary:
	# 已经拿过星星的课也能再画。只在真有未收好的笔迹时，才优先推荐上一次的课。
	if subject=="paint" and user.by_id.has(user.last) and not progress_hint(user.last).is_empty():
		return user.by_id[user.last]
	return user.recommendation()

func _home() -> void:
	way.cancel()
	trails.source={}
	light_course.clear()
	_release()
	next=_recommended()
	world=int(next.world_index)
	_room("home","home")
	if user.blocked:
		note("旅行册暂时打不开，请家长先换一本")
		toast_time=7
	actor.react("hello",Vector2(640,364))
	if not intro_done:
		# 第一帧包含设备着色器初始化，等界面已可响应再开口，避免声音先于画面播完。
		greeting=style[2] if user.completed.is_empty() else style[3]
		intro_done=true

func _depart(destination:String,place:int) -> void:
	if travelled:
		if destination=="village":_village()
		else:_map(place,room=="home")
		return
	# 初次生成三维展品前先向系统交一帧车票，避免旧页面看似没有响应。
	ticket="我的小镇" if destination=="village" else user.pages[place].name
	ticket_world=place
	pending=destination
	delay=.11 if motion else .06
	sound.clear()
	actor.react("invite",Vector2(640,370))

func _map(w:int,voice:=true) -> void:
	trails.source={}
	light_course.clear()
	var first_trip:=not travelled
	travelled=true
	_release()
	world=posmod(w,user.pages.size())
	next=_recommended()
	_room("island","map")
	island.present(subject,user.pages[world],world,user.marks(world))
	if emblems==null:
		emblems=load("res://common/emblems.gd").new()
		emblems.install(self)
	emblems.load_page(user.pages[world])
	actor.react("jump")
	# 引导中只讲下一步，保留这座岛的故事和新手提示给下次正常进岛。
	if way.active():return
	# 只在孩子停下来时讲心愿。快速翻页、点选课程和长按试听都优先。
	if not heard_stories.has(world) and not user.full(world):
		if first_trip and voice:_tell_story(false)
		else:story_delay=.22 if voice else .88
	# 第一次来，先让孩子熟悉本岛的课。说明结束后才开始计算支线邀请时间。
	if user.completed.is_empty() and not reminders.has("first_lesson"):map_hint=1.8

func _tell_story(ending:bool) -> void:
	memory.reset()
	var entry:Dictionary=wishes.get(user.pages[world].id,{})
	story_line=String(entry.get("ending" if ending else "opener",""))
	story_delay=-1
	if story_line.is_empty():return
	heard_stories[world]=true
	story_remaining=clampf(1.7+story_line.length()*.19,5.4,8.5)
	say(story_line)
	actor.react("nod")

func _story_tick(dt:float) -> void:
	if story_remaining>0 and (not speaking() or story_remaining>1):
		story_remaining=maxf(0,story_remaining-dt)
	if room!="island" or active!=-1 or not pending.is_empty():return
	if story_delay>=0:
		story_delay-=dt
		if story_delay<=0:_tell_story(false)
	if map_hint>=0 and not speaking():
		map_hint-=dt
		if map_hint<=0:
			map_hint=-1
			var target:int=next.lesson_index if next.world_index==world else 0
			last_tap=elapsed
			if reminders.has("first_lesson"):
				# 手势被草地误触或试听打断，只补一次无声的指引。
				cue_button="node/"+str(target)
				cue_left=4.2
				actor.react("invite",island.centers()[target])
			else:
				reminders["first_lesson"]=true
				_invite("node/"+str(target),"点一点岛上的小图案，开始玩吧！",island.centers()[target])

func _atlas(page:int) -> void:
	atlas_page=posmod(page,ceili(user.pages.size()/6.0))
	_room("atlas","map")

func _show_companions() -> void:
	if room!="home":return
	return_settings=modal=="settings"
	partner=passport.slot
	counts.clear()
	for i in Passport.LABELS.size():
		counts.append((-2 if user.blocked else user.completed.size()) if i==passport.slot else user.count_at(passport.folder(i)))
	_dialog("companions")
	say("每个小伙伴都有自己的旅行册，点个图案选一选。")

func _choose_partner(i:int) -> void:
	if room!="home" or modal!="companions" or i<0 or i>=counts.size():return
	partner=i
	if counts[i]==-2:
		sound.clear()
		return
	if i==passport.slot:say(Passport.VOICES[i])
	else:sequence([Passport.VOICES[i],"按右边的大按钮换一本，原来的作品都还在。"])

func _swap_partner() -> void:
	if room!="home" or modal!="companions" or partner<0:return
	if counts[partner]==-2:return
	if partner==passport.slot:
		_dialog("")
		return
	if not user.blocked:user.persist()
	if user.failed and not user.blocked:
		_dialog("")
		note("原来的旅行册没存好，请先留出一些空间")
		return
	var incoming:=Journal.new()
	incoming.prepare(subject,content,passport.folder(partner))
	if incoming.blocked:
		counts[partner]=-2
		return
	if incoming.revision==0:
		# 新册第一次使用时沿用家庭的音量和休息偏好。授权绝不随之复制。
		incoming.pref=user.pref.duplicate()
		incoming.break_minutes=user.break_minutes
		incoming.persist()
	if incoming.failed or not passport.choose(partner):
		_dialog("")
		note("这次没能换旅行册，原来的一本还在")
		return
	_dialog("")
	if echo!=null:echo.enable(false)
	echo_on=false
	if incoming.pref.voice!=user.pref.voice:_voice_epoch+=1
	user=incoming
	trails.reset()
	sketches.clear()
	if lantern_script!=null:lights.user=user
	motion=user.pref.motion
	sound.clear()
	sound.pref=user.pref
	current={}
	island.reset_visit()
	heard_stories.clear()
	reminders.clear()
	if growth_stand!=null:growth_stand.stop()
	prize_return=""
	prize_tier=0
	prize_open=false
	sticker_page=0
	sticker_index=-1
	done_all=false
	outfit_list.clear()
	preview_look=""
	preview_world=0
	greeting=""
	intro_done=true
	if user.break_minutes>0:
		var target:float=session+user.break_minutes*60.0
		rest_after=minf(rest_after,target) if rest_after>session else target
	else:rest_after=0
	_home()
	say(Passport.VOICES[passport.slot])
	actor.react("hello")

# 进入心愿灯内的一课时只记住回路，实际进度继续用原课程编号与星星。
func _open_lantern(index:int=-1,slot:int=-1,reveal:bool=false) -> void:
	if lights.user!=user or lights.links.is_empty():return
	if index<0:index=lights.resume_index()
	if index>=LightPlan.TOTAL:return
	reminders["lantern"]=true
	var origin:int=light_course.get("origin",world)
	var card:Dictionary={"id":"lantern","name":LightPlan.TITLE,"world_index":origin,
		"lantern":index,"slot":slot,"reveal":reveal,"buddy":user.pages[origin].buddy,
		"goal":"完成灯里的三节课，就能点亮三样小玩具。"}
	world=origin
	light_course.clear()
	_start(card)

func take_lantern_course(index:int,slot:int) -> void:
	if room!="lesson" or current.id!="lantern" or not pending.is_empty() or not modal.is_empty():return
	var lesson:Dictionary=lights.goal(index,slot)
	if lesson.is_empty():return
	light_course={"id":lesson.id,"lamp":index,"slot":slot,"origin":world,"fresh":not done(lesson.id)}
	delay=.08
	pending="from_lamp"
	sound.clear()

func in_lantern_course() -> bool:
	return not light_course.is_empty() and current.get("id","")==light_course.id

func _back_to_lantern() -> void:
	var lit:bool=light_course.fresh and done(light_course.id)
	_open_lantern(light_course.lamp,light_course.slot,lit)

func can_travel() -> bool:
	return not trails.paths.is_empty() and room in ["home","island","collection"] and not user.blocked

func _routes() -> void:
	if not can_travel() or modal not in ["family","station"]:return
	_dialog("paths")
	say(trails.START)

func _station(index:int) -> void:
	if not can_travel() or modal!="paths" or not trails.choose(index,user):return
	_dialog("station")
	sequence([trails.paths[index].invite,trails.PICK])

func _turn_station(delta:int) -> void:
	if modal!="station":return
	trails.turn(delta)
	fx("book")
	say(user.by_id[trails.key_at(0)].name)
	_guard(.12)

func _from_station(i:int) -> void:
	if not can_travel() or modal!="station":return
	var key:String=trails.key_at(i)
	if not user.by_id.has(key):return
	# 用普通主课完成作品、发奖与续玩。这里仅临时记下用户从哪个页面来。
	trails.source={"room":room,"world":world,"page":preview_world,"family":family_index,"id":key,"fresh":not done(key)}
	_dialog("")
	_start(user.by_id[key])

func in_trail() -> bool:
	return not trails.source.is_empty() and trails.source.id==current.get("id","")

func _back_to_station() -> void:
	var src:Dictionary=trails.source
	trails.source={}
	_release()
	# 课中可能打开亲子提示并翻到另一岛，只在此恢复发起小路时翻到的页。
	family_index=src.family
	world=src.world
	next=_recommended()
	match src.room:
		"island":_map(src.world,false)
		"collection":_collection(src.page)
		_:_home()
	_dialog("station")
	if not progress_hint(src.id).is_empty():say(trails.RESUME)
	elif src.fresh and done(src.id) and trails.stars(user,trails.station())==3:say(trails.NEXT)
	else:say(trails.paths[trails.route].invite)

func _plan_back() -> void:
	match modal:
		"station":_routes()
		"paths":_dialog("family")
		"family":_dialog("" if room=="collection" else "settings")
		_:_dialog("settings")

func can_duet() -> bool:
	# 进行中的作品和领奖页不跳场，结束或退出后仍能在星星册找到同一座岛。
	return duet_script!=null and room in ["home","island","collection"] and not user.blocked

func _open_duet() -> void:
	if not can_duet() or modal!="family":return
	duet_origin={"room":room,"world":world,"page":preview_world,"family":family_index}
	var page:Dictionary=user.pages[family_index]
	_dialog("")
	_start({"id":"duet","world_index":family_index,"buddy":page.buddy,
		"name":duet[0],"goal":duet[2]})

func _close_duet() -> void:
	# 回到发起共玩的页面，保留亲子计划翻到的那一岛。常规课程的继续位置不变。
	_release()
	var src:=duet_origin
	duet_origin={}
	family_index=src.get("family",family_index)
	match src.get("room","home"):
		"island":_map(src.world,false)
		"collection":_collection(src.page)
		_:_home()
	_dialog("family")

func _open_warmup() -> void:
	if room!="home" or warmup_script==null or not modal.is_empty():return
	reminders["warmup"]=true
	_start({"id":"warmup","name":warmup.name,"world_index":world,
		"buddy":user.pages[world].buddy,"goal":warmup.goal})

# 切换减动时只换布景，保留孩子正在操作的对象和当前位置。
func _workshop_art(key:String) -> String:
	if key=="warmup":return "backdrops/warmup" if motion else "backdrops/breeze"
	return "backdrops/invention" if motion else "backdrops/quiet"

func _open_invention() -> void:
	if room!="atlas" or invention_script==null:return
	reminders["invention"]=true
	_start({"id":"invention","name":invention.name,"world_index":world,
		"buddy":user.pages[world].buddy,"goal":invention.goal})

func _open_voyage() -> void:
	if voyage_script==null or room!="atlas":return
	reminders["voyage"]=true
	reminders["pages"]=true
	_start({"id":"voyage","name":voyage.name,"world_index":world,
		"buddy":user.pages[world].buddy,"goal":voyage.goal})

func _open_book() -> void:
	if book_script==null or room!="island":return
	var entry:Dictionary=user.pages[world]
	_start({"id":"tale","name":stamps[entry.id][0],"world_index":world,
		"buddy":entry.buddy,"goal":"翻一翻，听一听，和好朋友一起把故事变出来。"})

func _open_coach() -> void:
	if room!="island" or coach_script==null:return
	var page:Dictionary=user.pages[world]
	reminders["coach"]=true
	_start({"id":"coach","world_index":world,"world_id":page.id,
		"name":coach[0],"buddy":page.buddy,"goal":coach[2]})

# 小老师看“教会伙伴用在另一件事上”。每岛一座奖杯，重教不刷新星星或改动主课书签。
func taught() -> void:
	if room!="lesson" or current.id!="coach" or game==null or not modal.is_empty():return
	var page:String=user.pages[world].id
	if page!=current.world_id or user.taught_here.has(page):return
	user.taught_here[page]=true
	user.persist()
	if user.failed:
		note("奖杯还没存好，请留一点空间")
		return
	note("小老师 · 伙伴学会啦！")
	spark(Vector2(970,48),Color("#FFD971"))

func _open_workshop() -> void:
	if field_script==null or room!="island":return
	var card:Dictionary={"id":"outing","name":workshop[0],"world_index":world,
		"buddy":user.pages[world].buddy,"goal":workshop[3]}
	_start(card)

func exhibit() -> void:
	# 每岛只记一枚纪念章。与课程星星、玩具、服饰进度彼此独立。
	if room!="lesson" or current.id!="outing":return
	var id:String=user.pages[world].id
	if user.souvenirs.has(id):
		if user.failed:user.persist()
		return
	user.souvenirs[id]=true
	user.recent_island=id
	user.persist()
	imprint_time=3.2
	imprint_voice=true
	actor.react("win",Vector2(640,88))
	fx("win")
	if user.failed:note("纪念章还没存好，请留出一些空间")

func _show_stamps() -> void:
	if room!="collection" or field_script==null:return
	memory.reset()
	_dialog("stamps")
	# 从尚无印章的册页打开时，先翻到最近盖章的那一页。
	var where:=preview_world/6
	var fallback:=-1
	var owns_page:=false
	for i in user.pages.size():
		var id:String=user.pages[i].id
		if not user.souvenirs.has(id):continue
		if i/6==where:owns_page=true
		if fallback<0 or id==user.recent_island:fallback=i/6
	if not owns_page and fallback>=0:where=fallback
	_turn_stamps(where,false)
	if user.souvenirs.is_empty():sequence(["这些小小的纪念章，记得你在岛上做过的事。",workshop[2]])
	else:say("选一枚盖好的章，听听这次旅行的故事吧。")

func _turn_stamps(page:int,flip:=true) -> void:
	sticker_page=posmod(page,ceili(user.pages.size()/6.0))
	sticker_index=-1
	if flip:
		sound.clear()
		fx("book")

func _hear_sticker(i:int) -> void:
	if modal!="stamps" or i<0 or i>=user.pages.size() or i/6!=sticker_page:return
	sticker_index=i
	var page:Dictionary=user.pages[i]
	if user.souvenirs.has(page.id):
		# 点同一枚章可以重新听。保留故事文字，方便家长接着往下讲。
		say(stamps[page.id][1])
	else:sequence([page.name,workshop[2]])

func _await_side(lesson:Dictionary) -> bool:
	if started_side.has(lesson.id) or (room not in ["island","atlas"] and lesson.id not in ["duet","warmup"]):return false
	match lesson.id:
		"tale":ticket_icon="1f4d6"
		"coach":ticket_icon=coach[1]
		"outing":ticket_icon=workshop[1]
		"duet":ticket_icon=duet[1]
		"voyage":ticket_icon=voyage.icon
		"invention":ticket_icon=invention.icon
		"warmup":ticket_icon=warmup.icon
		"lantern":ticket_icon="1f52e"
		_:return false
	var image_name:String=str(lesson.id) if lesson.id in ["lantern","voyage","duet","invention","warmup"] else "%02d"%(world+1)
	ticket_art="res://"+subject+"/cards/"+image_name+".webp"
	ticket=("翻开" if lesson.id=="tale" else "去")+str(lesson.name)
	waiting_side=lesson
	pending="prepare_side"
	# 一次最多推进 0.1 秒。留出一帧显示本次选择，避免着色器初次编译期间停在上一关。
	delay=.12
	sound.clear()
	return true

func _start(lesson:Dictionary) -> void:
	if _await_side(lesson):return
	_release()
	current=lesson.duplicate(true)
	current.storage=user.folder
	sketches.erase(current.id)
	if current.id not in SIDE_GAMES:
		world=current.world_index
		user.last=current.id
		user.persist()
	prompt("")
	var card:="backdrops/%02d"%(world+1) if current.id!="free" else "backdrops/free"
	if current.id in ["voyage","lantern","duet"]:card="backdrops/"+str(current.id)
	if current.id in ["warmup","invention"]:card=_workshop_art(current.id)
	_room("lesson",card)
	if current.id=="warmup":
		game=warmup_script.new()
	elif current.id=="invention":
		game=invention_script.new()
	elif current.id=="coach":
		game=coach_script.new()
	elif current.id=="duet":
		game=duet_script.new()
	elif current.id=="lantern":
		game=lantern_script.new()
	elif current.id=="voyage":
		game=voyage_script.new()
	elif current.id=="outing":
		game=field_script.new()
	elif current.id=="tale":
		game=book_script.new()
	else:
		if play_script==null:play_script=load("res://"+subject+"/game.gd")
		game=play_script.new()
	game.accent=Color(style[1])
	play_area.add_child(game)
	# 只把书签交给本次课程。领奖后重玩和心愿灯回访都要重新读取，避免复用旧断点。
	var entry:=current.duplicate(true)
	entry.erase("resume")
	if user.bookmarks.has(current.id):entry.resume=user.bookmarks[current.id].duplicate()
	game.setup(self,entry)
	if entry.has("resume"):
		if game.has_method("restored_at") and game.restored_at()==entry.resume.at:
			note("接着玩第 %d 题" % (entry.resume.at+1))
		else:
			# 学科版本变动、跨课或无效记录，从第一题开始，不影响同一本册子的其他课。
			user.bookmarks.erase(current.id)
			user.persist()
	# 首次载入模型和大画册可能耗尽换页时的保护时间。
	_guard(.13)
	actor.react("nod")
	if user.failed:note("请留一点存储空间给小镇")

func _village(carry:String="") -> void:
	travelled=true
	prize_return=current.id if not carry.is_empty() and room=="award" else ""
	if not prize_return.is_empty():preview_world=world
	_release()
	current={"id":"village","name":"我的小镇","goal":"把喜欢的玩具摆在一起，试试不同的前后、左右和朝向。","buddy":user.pages[preview_world].buddy}
	prompt("选一件玩具吧")
	_room("village","map")
	if village_script==null:village_script=load("res://islets/village/play.gd")
	game=village_script.new()
	game.accent=Color(style[1])
	play_area.add_child(game)
	game.setup(self,subject,user.pages,user.completed,user.folder,carry)
	_guard(.13)

func _release() -> void:
	if game==null:return
	_cancel()
	if game.has_method("leave"):game.leave()
	play_area.remove_child(game)
	game.queue_free()
	game=null

# 画室沿用画册里的真笔迹。只在到达对应岛或整理星星册时按需读一次。
func progress_hint(id:String) -> String:
	if not user.by_id.has(id):return ""
	if subject=="paint":
		if not sketches.has(id):
			sketches[id]=load("res://paint/album.gd").has_drawing(user.folder,id)
		return "接着画" if sketches[id] else ""
	var mark:Dictionary=user.bookmarks.get(id,{})
	return "" if mark.is_empty() else "第 %d 题" % (mark.at+1)

# 课堂可区分真正听过与借助图示看过。中途关了又打开配音也不补算已经听完。
func voice_enabled() -> bool:
	return user.pref.voice

func voice_epoch() -> int:
	return _voice_epoch

func done(id:String) -> bool:
	return user.completed.has(id)

func remember_round(at:int,total:int,key:String) -> void:
	if room!="lesson" or game==null or pending=="win" or not user.by_id.has(current.id):return
	user.keep_mark(current.id,at,total,key)
	if user.failed:note("这一步还没存好，请留一点空间")

func win() -> void:
	if room!="lesson" or current.id in SIDE_GAMES or pending=="win" or reward_on_close:return
	# 不在子场景的 touch / tick 栈中释放它。先记收获，即便马上切后台也不丢星星。
	var old:=outfit
	first_win=user.reached(current.id)
	var achieved:=user.marks(world).count(true)
	prize_tier=(1 if achieved==1 else 2 if achieved==user.pages[world].lessons.size() else 0) if first_win else 0
	prize_open=false
	prize_return=""
	done_all=user.completed.size()==user.course.size()
	transformed=first_win and old!=("miracle" if done_all else Cast.get_look(user.completed.size()))
	# 末题已经完成时立即记星。设置页仍可正常返回，等关闭后再展示礼物。
	reward_on_close=not modal.is_empty()
	if not reward_on_close:
		pending="win"
		delay=.08

func _award(revisit:bool=false) -> void:
	_release()
	next=user.recommendation()
	_room("award","backdrops/%02d"%(world+1))
	if prize_tier>0:
		if growth_stand!=null:growth_stand.stop()
		if prize==null:
			prize=load("res://islets/prize/gift.gd").new()
			prize.position=Vector2(640,265)
			add_child(prize)
		prize.present(subject,user.pages[world],prize_tier,motion,prize_open)
		if not prize_open:prize_invite=.5
	else:
		if growth_stand==null:
			growth_stand=load("res://islets/prize/progress_stand.gd").new()
			growth_stand.position=Vector2(640,265)
			add_child(growth_stand)
		growth_stand.present_for_host(self)
		hud.queue_redraw()
	if revisit:
		actor.react("nod")
		return
	actor.react("win",Vector2(640,270))
	fx("win")
	for p in [Vector2(434,268),Vector2(855,282),Vector2(640,176)]:spark(p)
	if not first_win:_reflect(current)
	elif done_all:say("你的星星，点亮了整个小镇！")
	elif user.full(world):_tell_story(true)
	elif transformed:say("我们换上新裙子啦！")
	else:_reflect(current)
	if user.failed:note("存储空间不足，星星还没存好")

func _reflect(lesson:Dictionary,manual:bool=false) -> void:
	if not memory.read(lesson.id):
		say(lesson.name if manual else "太棒啦！又收集到一颗星星！")
		return
	story_remaining=0
	# 自动星语读完再邀请拆盒，手动重听时让孩子决定下一步。
	if manual:prize_invite=-1
	say(memory.primary)
	if manual:actor.react("nod")

func gift_label() -> String:
	return Catalog.gift_name(subject,user.pages[world],prize_tier)

func _open_gift() -> void:
	if room!="award" or prize_tier==0 or prize==null:return
	var opening:=not prize_open
	prize_open=true
	memory.reset()
	prize_invite=-1
	story_remaining=0
	prize.pop()
	if opening:
		fx("paper")
		sequence([gift_label(),"转一转玩具，或者带回小镇吧。"])
		actor.react("discover",Vector2(640,265))
		for pt in [Vector2(506,230),Vector2(754,231)]:spark(pt)
	else:
		fx("toy")
		say(gift_label())
		actor.react("nod")

func _return_from_town() -> void:
	_release()
	if user.by_id.has(prize_return):
		current=user.by_id[prize_return].duplicate(true)
		prize_return=""
		# 小镇只读课程进度，返回时不能重复发星星、播放结局或产生新礼盒。
		_award(true)
	else:
		_collection(preview_world)

func exit_game() -> void:
	if room=="lesson" and pending!="win":
		pending="exit"
		delay=.01

func _collection(w:int) -> void:
	preview_world=posmod(w,user.pages.size())
	outfit_list=["sprout"]
	for threshold in [1,6,12,18,24]:
		if user.completed.size()>=threshold:outfit_list.append(Cast.get_look(threshold))
	if not outfit_list.has(preview_look):preview_look=outfit
	if not outfit_list.has(preview_look):preview_look=outfit_list[-1]
	_room("collection","map")
	actor.react("hello")

func prompt(text:String,at:int=0,count:int=0) -> void:
	guide=text
	step=at
	total=count

func fx(key:String) -> void:sound.fx(key)
func say(text:String) -> void:sound.play([text])
func sequence(lines:Array) -> void:sound.play(lines)
func speaking() -> bool:return sound.speaking()
func current_voice() -> String:return sound.current_voice
func cheer() -> void:actor.react("jump")
func note(text:String) -> void:
	toast=text
	toast_time=1.7

func spark(pos:Vector2,tint:Color=Color.WHITE) -> void:
	if not motion:return
	for i in 10:
		var angle:=TAU*i/10.0+randf_range(-.12,.12)
		var color:Color=tint if tint!=Color.WHITE and i%2==0 else [Color("#FFCA31"),Color.WHITE,Color("#FF8668"),Color("#62DFCA")][i%4]
		swirls.append([pos,Vector2.from_angle(angle)*randf_range(66,168),color,randf_range(5,12),clock])
	while swirls.size()>64:swirls.pop_front()

# 孩子停下来时才介绍一个入口。每个入口在本次启动至多主动介绍一次。
func _invite(action:String,voice:String,target:Vector2) -> void:
	reminders[action]=true
	cue_button=action
	cue_left=4.2
	actor.react("invite",target)
	say(voice)

func _idle_tip(dt:float) -> void:
	if way.active():return
	cue_left=maxf(0,cue_left-dt)
	if cue_left<=0:cue_button=""
	if active!=-1 or not pending.is_empty() or speaking() or cue_left>0:return
	if room=="island" and map_hint>=0:return
	if room=="home" and elapsed-last_tap>5.8:
		if user.completed.is_empty() and not user.souvenirs.is_empty() and not reminders.has("book"):
			_invite("book","这些小小的纪念章，记得你在岛上做过的事。",Vector2(127,59))
		elif user.completed.is_empty() and user.souvenirs.is_empty() and not reminders.has("travel"):
			_invite("travel","准备好了吗？点一下出发！",Vector2(640,364))
		elif not user.completed.is_empty() and not reminders.has("book"):
			_invite("book","点一下星星册，看看收集到的玩具吧！",Vector2(127,59))
		elif warmup_script!=null and elapsed-last_tap>12.0 and not reminders.has("warmup"):
			_invite("warmup",warmup.invite,Vector2(1096,281))
	elif room=="island" and coach_script!=null and elapsed-last_tap>7.0 and not reminders.has("coach") and not user.taught_here.has(user.pages[world].id) and user.marks(world).has(true):
		_invite("coach",coach[2],Vector2(166,659))
	elif room=="island" and book_script!=null and elapsed-last_tap>7.0 and not reminders.has("tale"):
		_invite("tale","来翻翻故事书吧，纸页里藏着会动的小秘密。",Vector2(186,58))
	elif room=="island" and field_script!=null and elapsed-last_tap>15.0 and not reminders.has("outing") and not user.souvenirs.has(user.pages[world].id):
		_invite("outing",workshop[2],Vector2(1053,649))
	elif room=="island" and voyage_script!=null and elapsed-last_tap>23.0 and not reminders.has("pages"):
		_invite("pages",voyage.path,Vector2(1113,58))
	elif room=="collection" and elapsed-last_tap>6.5 and not user.souvenirs.is_empty() and not reminders.has("stamps"):
		_invite("stamps","选一枚盖好的章，听听这次旅行的故事吧。",Vector2(1149,60))
	elif room=="collection" and elapsed-last_tap>3.4 and not reminders.has("stars"):
		for i in user.pages[preview_world].lessons.size():
			if done(user.pages[preview_world].lessons[i].id):
				_invite("stars","点亮的星星藏着一句话，点一下听听吧！",Vector2(749,187+66*i))
				break
	elif room=="atlas" and invention_script!=null and elapsed-last_tap>20.0 and not reminders.has("invention"):
		_invite("invention",invention.invite,Vector2(640,656))
	elif room=="atlas" and lantern_script!=null and elapsed-last_tap>14.0 and not reminders.has("lantern"):
		_invite("lantern",LightPlan.INVITE,Vector2(280,656))
	elif room=="atlas" and voyage_script!=null and elapsed-last_tap>9.0 and not reminders.has("voyage"):
		reminders["pages"]=true
		_invite("voyage",voyage.invite,Vector2(1000,656))
	elif room=="atlas" and elapsed-last_tap>3.8 and not reminders.has("atlas"):
		_invite("atlas","长按小岛或者图案，可以听名字。",Vector2(282,248))

func _preview_allowed(tag:String) -> bool:
	if modal=="compass":return tag.begins_with("route_pick/")
	if modal.is_empty():return true
	if modal=="family":return tag=="trails"
	return (modal=="paths" and tag.begins_with("path/")) or (modal=="station" and tag.begins_with("stop/"))

func _preview_key(tag:String) -> void:
	var title:=""
	var number:=int(tag.get_slice("/",1))
	match tag.get_slice("/",0):
		"compass":title=Guideway.PROMPT
		"route_pick":
			if modal!="compass" or number<0 or number>=way.cards.size():return
			title=way.cards[number][3]
			route_heard=number
		"node":title=user.pages[world].lessons[number].name
		"world":title=user.pages[number].name
		"learn":title=user.pages[preview_world].lessons[number].name
		"travel":title=next.name
		"free":title=user.extra.name
		"lantern":title=LightPlan.TITLE
		"voyage":title=voyage.name
		"invention":title=invention.invite
		"warmup":title=warmup.invite
		"coach":title=coach[2]
		"outing":title=workshop[0]
		"tale":title="来翻翻故事书吧，纸页里藏着会动的小秘密。"
		"family":title=duet[2]
		"trails":title=trails.START
		"path":title=trails.paths[number].invite
		"stop":title=user.by_id[trails.key_at(number)].name
		"book":title="点亮的小星星，就是你玩过的地方。"
		_:return
	heard=true
	story_remaining=0
	memory.reset()
	var saved:=""
	if tag.begins_with("node/"):saved=progress_hint(user.pages[world].lessons[number].id)
	elif tag.begins_with("learn/"):saved=progress_hint(user.pages[preview_world].lessons[number].id)
	elif tag=="travel":saved=progress_hint(next.id)
	elif tag.begins_with("stop/"):saved=progress_hint(trails.key_at(number))
	# 轻点直接听本题。只有孩子主动长按时，才在课名后说明上次玩到这里。
	if user.pref.voice and sound.voices.has(title):
		if saved.is_empty():say(title)
		else:sequence([title,"刚才玩到这里啦，我们接着来。"])
	else:note(title if saved.is_empty() else title+" · "+saved)
	actor.react("nod")
	spark(finger)

func _set_rest(minutes:int) -> void:
	if minutes not in Journal.BREAKS:return
	user.break_minutes=minutes
	rest_after=session+minutes*60.0
	user.persist()

func _check_rest() -> void:
	# 只在家长开启后、一个自然停顿处提醒。连续操作、录音、播音与过关演出均不打断。
	if user.break_minutes==0 or session<rest_after or active!=-1 or (growth_stand!=null and growth_stand.has_any_pointer()) or not duet_contacts.is_empty() or not pending.is_empty() or speaking():return
	if elapsed-last_tap<(15.0 if room in ["lesson","village"] else 4.0):return
	if room=="award" and prize_invite>=0:return
	if room=="lesson" and current.id=="free" and subject=="paint" and game.get("panel")!=null and game.panel.visible:return
	rest_page=preview_world if room in ["village","collection"] else world
	_dialog("rest")

func _process(dt:float) -> void:
	if room=="boot" or suspended:return
	var step_time:=minf(.1,dt)
	clock+=step_time
	frame_lock=maxf(0,frame_lock-step_time)
	sound.tick(step_time)
	toast_time=maxf(0,toast_time-step_time)
	if toast_time<=0:toast=""
	var since_down:=(Time.get_ticks_msec()-touch_started)*.001 if active!=-1 else 0.0
	if modal=="privacy":
		if pressed=="consent" and hud.hit(finger)=="consent" and active!=-1:
			consent_hold=maxf(consent_hold+step_time,since_down)
		else:consent_hold=0
	if modal in ["unsaved","quit_unsaved"]:
		if pressed=="discard" and hud.hit(finger)=="discard" and active!=-1:
			discard_hold=maxf(discard_hold+step_time,since_down)
		else:discard_hold=0
	if modal=="echo":
		echo_quiet=0.0 if speaking() else echo_quiet+step_time
	if active!=-1:
		var before:=held_time
		held_time=maxf(held_time+step_time,since_down)
		# 长按预听标题，松手不进入课程。低龄孩子也能自己选关。
		if before<.58 and held_time>=.58 and not heard and _preview_allowed(pressed) and (start_pos-finger).length()<32:
			_preview_key(pressed)
	if not greeting.is_empty() and (room!="home" or not modal.is_empty() or not pending.is_empty() or last_tap>0):greeting=""
	if modal.is_empty():
		elapsed+=step_time
		if not greeting.is_empty() and elapsed>.18 and active==-1:
			say(greeting)
			greeting=""
		session+=step_time
		imprint_time=maxf(0,imprint_time-step_time)
		# 先让学科自己的庆祝语播完。若孩子已继续玩，就不再补播。
		if imprint_voice and imprint_time>0 and not speaking() and active==-1 and pending.is_empty():
			imprint_voice=false
			say("你的小岛，盖上纪念章啦！")
		_idle_tip(step_time)
		if room in ["island","award"]:_story_tick(step_time)
		memory.tick(step_time,speaking())
		if room=="island":island.tick(step_time,motion,Time.get_ticks_msec())
		if room=="award" and prize_tier>0 and prize!=null:
			prize.tick(step_time,motion)
			if prize_invite>=0 and not speaking() and active==-1:
				prize_invite-=step_time
				if prize_invite<=0:
					prize_invite=-1
					say("点开礼盒，看看新玩具吧！")
		elif room=="award" and prize_tier==0 and growth_stand!=null:
			growth_stand.tick(step_time,motion)
		if game!=null and pending.is_empty():
			if room=="lesson":user.practice_time+=step_time
			game.tick(step_time)
			if game!=null and current.id!="duet":game.queue_redraw()
		if not pending.is_empty():
			delay-=step_time
			if delay<=0.0:
				match pending:
					"win":_award()
					"island":_map(ticket_world,room=="home")
					"village":_village()
					"exit":
						# 活动内的完成按钮和系统返回需要同样的落盘保护。
						pending=""
						if not _preserved():_dialog("unsaved")
						else:_leave_now()
					"prepare_side":
						var ready:Dictionary=waiting_side
						waiting_side={}
						started_side[ready.id]=true
						_start(ready)
					"from_lamp":_start(user.by_id[light_course.id])
					"enter":_start(user.pages[world].lessons[reader_index])
		while not swirls.is_empty() and clock-float(swirls[0][4])>.7:swirls.pop_front()
		var actor_talking:bool=sound.articulating() and not (room=="village" and game!=null and game.has_method("visitor_owns_voice") and game.visitor_owns_voice())
		actor.tick(step_time,actor_talking,motion,sound.speech_energy(),sound.speaker)
		_check_rest()
	else:overlay_time+=step_time
	way.tick(self,step_time)
	hud.refresh_controls()

func _duet_pointer(kind:String,key:int,p:Vector2) -> bool:
	# 两个人可各用一根手指，也可轮流。以按下时的分区为准，途中经过顶栏不会点返回。
	if room!="lesson" or current.id!="duet" or game==null or not modal.is_empty():return false
	if kind=="down":
		if p.y<96:return not duet_contacts.is_empty()
		if active!=-1 or not pending.is_empty() or (frame_lock>0 and Time.get_ticks_msec()<ready_after):return true
		if duet_contacts.size()>=2 or duet_contacts.has(key) or not Rect2(Vector2.ZERO,SIZE).has_point(p):return true
		last_tap=elapsed
		cue_left=0
		cue_button=""
		if motion:actor.watch(p)
	elif not duet_contacts.has(key):return false
	if kind in ["cancel","up"]:duet_contacts.erase(key)
	else:duet_contacts[key]=p
	game.contact(key,kind,p)
	return true

func _cancel_duet() -> void:
	if duet_contacts.is_empty():return
	var held:=duet_contacts
	duet_contacts={}
	# 先清空主控，避免活动在取消回调中弹窗，重复触发另一侧的取消。
	if game!=null and game.has_method("contact"):
		for key in held:game.contact(key,"cancel",held[key])

func _cancel() -> void:
	_cancel_duet()
	if growth_stand!=null:growth_stand.cancel_gesture()
	echo_press=""
	consent_hold=0
	discard_hold=0
	var active_game:=active!=-1 and pressed=="lesson"
	pressed=""
	active=-1
	press_bounds=Rect2()
	press_edge=0
	if active_game and game!=null:game.touch("cancel",finger)

func _input(event:InputEvent) -> void:
	if room=="boot" or suspended:return
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_BACK]:_system_back()
		return
	if event is InputEventScreenTouch:
		pointer("cancel" if event.canceled else ("down" if event.pressed else "up"),event.index,to_local(event.position))
	elif event is InputEventScreenDrag:pointer("move",event.index,to_local(event.position))
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer("down" if event.pressed else "up",1000,to_local(event.position))
	elif event is InputEventMouseMotion and (active==1000 or duet_contacts.has(1000) or (growth_stand!=null and growth_stand.has_pointer(1000))):pointer("move",1000,to_local(event.position))

func _released_on_button(action:String,p:Vector2) -> bool:
	var release:=hud.hit(p)
	if action==release:return true
	# 只给普通游戏入口留松手余量。不能跨到相邻按钮、家长开关或确认选项；
	# 已向屏幕外沿扩展的方向以边缘上限为硬界，防止突破 -28 / 748 / 1308。
	if not release.is_empty() or not modal.is_empty() or p.distance_to(start_pos)>28:return false
	if not Edge.contains(Edge.release_box(press_bounds,12.0,press_edge),p,press_edge):return false
	return action.get_slice("/",0) in ["travel","free","compass","warmup","book","node","learn","world","pages",
			"coach","voyage","invention","lantern","tale","outing"]

func pointer(kind:String,key:int,p:Vector2) -> void:
	if suspended or _duet_pointer(kind,key,p):return
	if room=="award" and modal.is_empty() and prize_tier==0 and growth_stand!=null and growth_stand.handle_pointer(self,kind,key,p):return
	if kind=="down":
		if active!=-1 or not pending.is_empty() or (frame_lock>0 and Time.get_ticks_msec()<ready_after):return
		active=key
		imprint_voice=false
		imprint_time=0
		held_time=0.0
		touch_started=Time.get_ticks_msec()
		heard=false
		finger=p
		start_pos=p
		last_tap=elapsed
		if room=="island" and cue_left>0 and cue_button.begins_with("node/") and not reminders.has("first_retry"):
			reminders["first_retry"]=true
			map_hint=1.8
		cue_left=0
		cue_button=""
		pressed=hud.hit(p)
		press_bounds=hud.hit_box
		press_edge=hud.hit_edge
		left_button=false
		echo_press=_echo_intent(pressed)
		if modal.is_empty() and motion:actor.watch(p)
		if pressed=="gift":
			prize_drag=false
			prize_x=p.x
		if room=="island":
			story_delay=-1
			# 误点草地或长按听名字不会永久取消首次指引。
			if map_hint>=0:map_hint=1.8
		if pressed=="lesson":game.touch(kind,p)
		elif pressed.begins_with("node/"):island.react(int(pressed.get_slice("/",1)))
		return
	if key!=active:return
	finger=p
	if kind=="cancel":
		_cancel()
		return
	# 控件一旦滑远便不再预听或点击。保留首尾坐标，左右翻页仍能从卡片上开始。
	# 课堂和礼物要拖动，授权、放弃与录放已有各自更严格的取消规则。
	if pressed not in ["","lesson","gift","consent","discard","listen","speak"]:
		if p.distance_to(start_pos)>84 or not Edge.contains(Edge.release_box(press_bounds,12.0,press_edge),p,press_edge):
			pressed=""
			left_button=true
	var action:=pressed
	var duration:=(Time.get_ticks_msec()-touch_started)*.001
	if kind=="up" and _preview_allowed(action) and not heard and duration>=.58 and (start_pos-p).length()<32:
		_preview_key(action)
	# 授权和放弃先蓄满再在原处松手。滑出再滑回、系统取消、切后台都不生效。
	if action in ["consent","discard"]:
		if p.distance_to(start_pos)>32 or hud.hit(p)!=action:
			_cancel()
			return
		if kind!="up":return
		var enable_mic:=action=="consent" and modal=="privacy" and maxf(consent_hold,duration)>=2.5
		var discard:=action=="discard" and modal in ["unsaved","quit_unsaved"] and maxf(discard_hold,duration)>=1.6
		_cancel()
		if enable_mic:
			echo_on=true
			echo.enable(true)
			_dialog("settings")
		elif discard:
			if modal=="quit_unsaved":get_tree().quit()
			else:
				if room=="lesson" and user.pending_mark(current.id):user.restore_mark(current.id)
				if room=="lesson" and current.id=="coach" and user.cup_waiting(current.world_id):
					user.taught_here.erase(current.world_id)
				if game.has_method("abandon_changes"):game.abandon_changes()
				_leave_now()
		return
	# 跟说、听原声只接受一次明确的轻点。滑出再滑回或快速横扫都取消本次意图。
	if not echo_press.is_empty() and (p.distance_to(start_pos)>32 or hud.hit(p)!=action):
		echo_press=""
	if kind=="move" and action=="lesson" and motion:actor.watch(p)
	if kind=="up":
		discard_hold=0
		active=-1
		last_tap=elapsed
		pressed=""
		if action in ["speak","listen"]:
			var intent:=echo_press
			echo_press=""
			if intent.is_empty() or intent!=_echo_intent(action):return
	if action=="gift" and prize_open and prize!=null:
		if not prize_drag and absf(p.x-start_pos.x)>13:prize_drag=true
		if prize_drag:
			prize.spin(p.x-prize_x)
			prize_x=p.x
			return
	if action=="lesson" and game!=null:
		game.touch(kind,p)
		return
	if kind!="up" or heard:return
	var delta:=p-start_pos
	if modal=="station" and absf(delta.x)>115 and absf(delta.x)>1.45*absf(delta.y):
		_turn_station(-1 if delta.x>0 else 1)
		return
	if modal=="stamps" and absf(delta.x)>115 and absf(delta.x)>1.45*absf(delta.y):
		_turn_stamps(sticker_page+(-1 if delta.x>0 else 1))
		return
	if modal.is_empty() and absf(delta.x)>115 and absf(delta.x)>1.45*absf(delta.y):
		var dir:=-1 if delta.x>0 else 1
		if room in ["island","atlas","collection"] and way.active():
			way.cancel()
			sound.clear()
		match room:
			"island":fx("book");_map(world+dir,false);return
			"atlas":fx("book");_atlas(atlas_page+dir);return
			"collection":fx("book");_collection(preview_world+dir);return
	if left_button:return
	if room=="island" and modal=="" and action.is_empty() and delta.length()<36 and hud.hit(p).is_empty():
		if island.has_method("play_at") and island.play_at(p):
			fx("pop")
			spark(p)
			actor.react("discover")
		return
	if not action.is_empty() and _released_on_button(action,p):
		if modal!="echo" and action not in ["echo","gift"]:fx("tap")
		_action(action)

func _echo_changed(_state:String) -> void:
	# 同一位置会在停止回放、准备、开始收音之间切换。状态一变，旧触点就不能再发起操作。
	echo_press=""

func _echo_intent(key:String) -> String:
	if modal!="echo" or not echo_on or echo==null:return ""
	if key=="listen" and not echo.busy() and echo.status!="request":return "listen/"+echo.status
	if key!="speak" or speaking() or echo_quiet<.25:return ""
	if echo.status in ["off","starting","request"]:return ""
	return "speak/"+echo.status

func echo_available() -> bool:
	return echo_on and echo!=null and room=="lesson" and user.pref.voice and game!=null and game.has_method("echo_line") and not game.echo_line().is_empty()

func _music_allowed() -> bool:
	return room!="lesson" and not (room=="village" and game!=null and game.get("program")!=null)

func _dialog(name_:String) -> void:
	_cancel()
	if name_!="unsaved":child_return=false
	if room=="award" and prize_tier>0 and prize!=null:prize.visible=name_.is_empty()
	if room=="award" and prize_tier==0 and growth_stand!=null:growth_stand.set_obscured(not name_.is_empty())
	consent_hold=0.0
	if modal in ["companions","stamps","paths","station","compass"] or (modal=="family" and can_duet()):sound.clear()
	if name_!="family" and way.active():
		way.cancel()
		sound.clear()
	if modal=="rest":
		rest_after=session+user.break_minutes*60.0
		sound.clear()
		sound.set_scene(_music_allowed())
	if modal=="echo":
		echo.cancel()
		sound.clear()
		echo_item.clear()
	modal=name_
	if name_.is_empty() and reward_on_close:
		reward_on_close=false
		pending="win"
		delay=.08
	overlay_time=0
	_guard(.15)
	if not modal.is_empty():
		if game!=null and game.has_method("suspend") and modal!="unsaved":game.suspend()
		if modal=="family" and can_duet():
			sound.clear()
			sound.freeze(false)
			if not way.active() and not reminders.has("duet"):
				reminders["duet"]=true
				say(duet[2])
		elif modal=="compass":
			route_heard=-1
			cue_left=0
			cue_button=""
			sound.clear()
			sound.freeze(false)
			say(Guideway.PROMPT)
		elif modal in ["companions","stamps","paths","station"]:
			sound.clear()
			sound.freeze(false)
		elif modal=="rest":
			sound.clear()
			sound.set_scene(false)
			sound.freeze(false)
			say("想歇一会儿吗？可以和家人玩个小游戏。")
		elif modal=="echo":
			sound.clear()
			sound.freeze(false)
			echo_quiet=0
			say(echo_item.key)
		else:sound.freeze(true)
	else:
		sound.freeze(false)
		if game!=null:game.queue_redraw()

func _action(key:String) -> void:
	var k:=int(key.get_slice("/",1))
	way.action(self,key)
	match key.get_slice("/",0):
		"compass":
			if way.available(self) and modal.is_empty():_dialog("compass")
		"route_pick":
			if modal!="compass" or not way.available(self) or k<0 or k>=way.cards.size():return
			_dialog("")
			way.begin(k)
			actor.react("invite",Vector2(640,364) if way.target(self)=="travel" else Vector2(127,59))
		"travel":_depart("island",next.world_index)
		"free":_start(user.extra)
		"companions":_show_companions()
		"person":_choose_partner(k)
		"use_partner":_swap_partner()
		"lantern":_open_lantern()
		"duet":_open_duet()
		"trails":_routes()
		"path":_station(k)
		"stop":_from_station(k)
		"station_audio":
			if modal=="station":
				var list:Array=[]
				for id in trails.station().lessons:list.append(user.by_id[id].name)
				sequence(list)
		"trail_turn":_turn_station(k)
		"voyage":_open_voyage()
		"invention":_open_invention()
		"warmup":_open_warmup()
		"coach":_open_coach()
		"outing":_open_workshop()
		"tale":_open_book()
		"stamps":_show_stamps()
		"stamp":_hear_sticker(k)
		"stamp_island":
			if sticker_index>=0 and modal=="stamps":
				_dialog("")
				preview_world=sticker_index
				_depart("island",sticker_index)
		"book":
			preview_look=outfit
			_collection(world)
		"town":_depart("village",preview_world)
		"gift":_open_gift()
		"memo":_reflect(current,true)
		"remember":
			var card:Dictionary=user.pages[preview_world].lessons[k]
			if done(card.id):
				_reflect(card,true)
				spark(Vector2(748,187+k*66))
		"bring":
			if prize_open and room=="award":_village(Catalog.gift_id(user.pages[world],prize_tier))
		"wish":_tell_story(user.full(world))
		"settings":_dialog("settings")
		"times":_dialog("times")
		"minutes":
			_set_rest(Journal.BREAKS[k])
			_dialog("settings")
		"stretch":
			rest_page=posmod(rest_page+1,user.pages.size())
			say("和家人一起动动手，等会儿再玩吧。")
		"close":_dialog("")
		"family":
			family_index=preview_world if room in ["collection","village"] else world
			if room=="lesson" and current.id=="duet":family_index=current.world_index
			_dialog("family")
		"previous_plan","next_plan":
			family_index=posmod(family_index+(-1 if key=="previous_plan" else 1),user.pages.size())
		"settings_back":_plan_back()
		"mic_settings":
			if echo_on:
				echo.enable(false)
				echo_on=false
			else:_dialog("privacy")
		"echo":
			if echo_available():
				echo_item=game.echo_line().duplicate()
				_dialog("echo")
		"listen":
			if modal=="echo" and not echo.busy() and echo.status!="request":
				echo_quiet=0
				say(echo_item.key)
		"speak":
			if modal=="echo" and echo_on and not speaking() and echo_quiet>=.25:
				echo.tap()
		"switch":
			user.swap(Journal.OPTIONS[k])
			if Journal.OPTIONS[k]=="voice":_voice_epoch+=1
			motion=user.pref.motion
			# 进入减动模式后切换到更简洁的背景，不重建互动场景。
			if Journal.OPTIONS[k]=="motion" and room=="lesson" and current.id in ["invention","warmup"]:
				art=texture("res://"+subject+"/"+_workshop_art(current.id)+".webp")
				queue_redraw()
			sound.set_scene(_music_allowed())
			if not motion:swirls.clear()
		"leave","retry_save":
			if modal=="quit_unsaved":
				_quit()
				return
			# 离开前复核草稿。只有明确放弃时，才释放未写入的作品。
			if not _preserved():_dialog("unsaved")
			else:_leave_now()
		"quit":_quit()
		"back":back()
		"home":_home()
		"buddy":
			memory.reset()
			actor.react("jump")
			if room=="island" or (room=="award" and user.full(world)):
				_tell_story(user.full(world))
			else:
				note(Cast.NAMES[guest])
				if room=="home":say(style[3])
				elif room=="award":say(current.name)
				elif room=="collection":say(user.pages[preview_world].name)
		"hero":
			memory.reset()
			actor.react("hello")
			note(Cast.LOOK_NAMES[outfit])
			if room=="award":story_remaining=0
			say(style[2] if room=="home" else "做得好！我们一起接着玩吧！")
		"pages":_atlas(world/6)
		"world":
			_map(k,false)
		"node":
			reader_index=k
			delay=.16 if motion else .01
			pending="enter"
		"left","right":
			var change:=1 if key=="right" else -1
			if modal=="stamps":
				_turn_stamps(sticker_page+change)
				return
			match room:
				"island":_map(world+change,false)
				"atlas":_atlas(atlas_page+change)
				"collection":_collection(preview_world+change)
		"hint":
			game.hint()
			actor.react("encourage")
		"again":_start(current)
		"map":_map(world,false)
		"forward":
			if in_lantern_course():_back_to_lantern()
			elif in_trail():_back_to_station()
			elif done_all:_collection(world)
			elif next.world_index!=world:_map(next.world_index,true)
			else:_start(next)
		"outfit":
			var i:=outfit_list.find(preview_look)
			preview_look=outfit_list[(i+1)%outfit_list.size()]
			_present()
			actor.react("win")
			note(Cast.LOOK_NAMES[preview_look] if outfit_list.size()>1 else "收集第一颗星星，解锁新裙子")
		"visit":_depart("island",preview_world)
		"learn":_start(user.pages[preview_world].lessons[k])

func cannot_store() -> void:
	# 子页切换失败时，重试成功后只执行这次切换，保留当前的自由活动。
	if room not in ["lesson","village"] or game==null or not game.has_method("finish_return"):return
	child_return=true
	_dialog("unsaved")

func _preserved() -> bool:
	if room=="lesson" and (user.pending_mark(current.id) or (current.id=="coach" and user.cup_waiting(current.world_id))):
		user.persist()
		if user.failed:return false
	if room not in ["lesson","village"] or game==null or not game.has_method("try_preserve"):return true
	return game.try_preserve()

func _leave_now() -> void:
	var internal:=child_return
	_dialog("")
	if internal:
		game.finish_return()
	elif room=="village":_return_from_town()
	elif current.id=="duet":_close_duet()
	elif current.id in ["free","warmup"]:_home()
	elif in_lantern_course():_back_to_lantern()
	elif in_trail():_back_to_station()
	elif current.id in ["voyage","lantern","invention"]:
		_release()
		_atlas(atlas_page)
	else:
		var saved:=progress_hint(current.id)
		_map(world,false)
		if not saved.is_empty() and not user.failed and not reminders.has("saved_step"):
			reminders["saved_step"]=true
			story_delay=-1
			note("下次接着画" if subject=="paint" else "下次接着玩 · "+saved)
			say("这一小步也记下来啦。")

# 安卓可能把一次系统返回同时送到按键和窗口通知，另一条通知还会落在切场后的第一帧。
# 该帧如果很慢，只看毫秒数会多退一层。屏内按钮仍走原来的 back()。
func _system_back() -> void:
	if suspended:return
	var frame:=Engine.get_process_frames()
	if frame-last_system_frame<=1:return
	last_system_frame=frame
	var previous:=t_last_back
	back()
	if previous!=t_last_back:t_last_back=Time.get_ticks_msec()

func back() -> void:
	var now:=Time.get_ticks_msec()
	if now-t_last_back<250 or room=="boot" or pending in ["exit","win"]:return
	t_last_back=now
	if way.active():
		way.cancel()
		sound.clear()
	var town_drag:bool=room=="village" and modal.is_empty() and game!=null and (game.get("drag")==true or (game.get("program")!=null and game.program.active))
	# 取消会清掉画笔、路线等临时状态。先记住手势，再决定这次返回是否还要退一层。
	var in_hand:bool=not duet_contacts.is_empty() or (room=="lesson" and modal.is_empty() and active!=-1 and pressed=="lesson") or (room=="award" and modal.is_empty() and growth_stand!=null and growth_stand.has_any_pointer())
	_cancel()
	if town_drag or in_hand:return
	if pending in ["island","village","enter","from_lamp","prepare_side"]:
		if pending=="prepare_side":
			if waiting_side.get("id","")=="duet":
				duet_origin={}
				_dialog("family")
			waiting_side={}
		if pending=="from_lamp":light_course.clear()
		pending=""
		return
	if not modal.is_empty():
		if modal in ["family","station","paths"]:_plan_back()
		else:_dialog("settings" if modal in ["privacy","times"] or (modal=="companions" and return_settings) else "")
		return
	# 主课的返回键先弹确认。让弹窗暂停整条讲解，选继续时仍能听见未播的题干。
	# 离开时换场统一清队列，支线自己的返回动作继续沿用原有的停播规则。
	if room!="lesson" or not user.by_id.has(current.id):sound.clear()
	match room:
		"home":_dialog("quit")
		"atlas":_map(world,false)
		"award":
			if in_lantern_course():_back_to_lantern()
			elif in_trail():_back_to_station()
			else:_map(world,false)
		"collection","island":_home()
		"village":
			if game.back():return
			if not _preserved():_dialog("unsaved")
			else:_return_from_town()
		"lesson":
			if game.has_method("back") and game.back():return
			_dialog("leave" if _preserved() else "unsaved")

func _quit() -> void:
	user.persist()
	if user.failed:
		# 用户可能留下来继续玩，保留家长本次开关和话筒状态的一致性。
		_dialog("quit_unsaved")
		return
	if echo!=null:echo.enable(false)
	sound.close()
	get_tree().quit()

func _notification(what:int) -> void:
	if not is_node_ready() or room=="boot":return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST,NOTIFICATION_WM_CLOSE_REQUEST:_system_back()
		NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT:
			if suspended:return
			suspended=true
			_cancel()
			consent_hold=0.0
			discard_hold=0.0
			if echo!=null:echo.cancel()
			if modal=="echo":sound.clear()
			sound.freeze(true)
			if growth_stand!=null:growth_stand.suspend()
			if game!=null and game.has_method("suspend"):game.suspend()
			# 只有已过末题、仍在播庆祝的主课可以提前结算。失败弹层留给孩子决定。
			var paused_class:=modal in ["","settings","times","privacy","family","rest","echo"]
			if room=="lesson" and paused_class and not reward_on_close and pending.is_empty() and current.id not in SIDE_GAMES and game!=null and game.has_method("finish_solved"):
				game.finish_solved()
			user.persist()
		NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN:
			if not suspended:return
			suspended=false
			_fit()
			if emblems!=null and room=="island":emblems.load_page(user.pages[world],true)
			if modal in ["","echo","rest","companions","stamps","station","paths","compass"] or (modal=="family" and can_duet()):sound.freeze(false)
			_guard(.17)
		NOTIFICATION_WM_SIZE_CHANGED:_fit()
