extends Node
## 只走触摸处理和存档接口，不截图、不读取渲染结果，不使用玩家存档。
const Book=preload("res://src/lesson.gd")
# 只模拟系统接口的返回状态，实际音频测试用安卓包和模拟器的独立麦克风。
class TestMic:
	var allowed:=true
	var capturing:=false
	var result:=2
	func granted(_activity) -> bool:return allowed
	func begin(_activity) -> void:capturing=true
	func cancel() -> void:capturing=false
	func poll() -> int:return result if capturing else 0
	func close() -> void:cancel()
var g
var s
var errors:=0
var checks:=0

func check(ok:bool,message:String) -> void:
	checks+=1
	if not ok:
		push_error("检查失败 "+message)
		errors+=1

func touch(p:Vector2,down:bool,index:=3) -> void:
	var event:=InputEventScreenTouch.new()
	event.pressed=down
	event.position=p+g.layout.origin
	event.index=index
	g._input(event)

func tap(p:Vector2) -> void:
	touch(p,true)
	touch(p,false)

func move(p:Vector2) -> void:
	var event:=InputEventScreenDrag.new()
	event.index=3
	event.position=p+g.layout.origin
	g._input(event)

func tick(dt:float) -> void:
	for i in ceili(dt*20):
		g.audio._process(.05)
		g._process(.05)

func press(key:String) -> void:
	check(g.controls.has(key),"控件存在 "+key)
	if g.controls.has(key):
		var target:Rect2=g.controls[key][0]
		check(g.layout.safe.encloses(target),"触摸目标在安全区 "+key)
		check(g.hit_control(target.get_center())==key,"点击中心只命中目标 "+key)
		tap(target.get_center())

func roundtrip() -> void:
	var other:=Book.new()
	other.save_path=s.save_path
	other.load_book()
	check(other.marks==s.marks and other.allowed(s.level),"解锁进度可复原")
	if s.phase=="prize":return
	other.enter(s.level)
	for k in ["found","writing","phase","round_no","assisted","errors","order","gift_bits","voice","motion","music","sound"]:
		check(other.get(k)==s.get(k),"还原 "+k)

func quiz() -> void:
	for j in (1 if s.level==4 else 2):
		check(s.phase=="choose","练习进入")
		if s.phase!="choose":return
		var answer:int=s.order.find(Book.LETTERS[mini(s.level,3)])
		var again:int=(answer+1)%s.order.size()
		tap(g.choice_box(again).get_center())
		tap(g.choice_box(again).get_center())
		check(s.assisted and s.errors==2,"错选后只提示")
		roundtrip()
		var start:Vector2=g.choice_box(answer).get_center()
		if j==1:
			check(g.mailing(),"第二题给信盖章")
			touch(start,true)
			move(Vector2(640,660))
			touch(Vector2(640,660),false)
			check(s.round_no==1 and s.errors==2,"拖出信封撤销，不多记一次错误")
			if s.level%2==0:
				touch(start,true)
				move(start.lerp(Book.SEAL_CENTER,.6))
				move(Book.SEAL_CENTER)
				touch(Book.SEAL_CENTER,false)
			else:tap(start)
			check(g.pending=="seal" and not g.controls.has("demo"),"盖章期间不露出下一步")
		else:tap(start)
		if s.level<4:
			var before:int=s.results.size()
			tap(start)
			check(s.results.size()==before,"重复点按不能提交下一题")
		tick(1.3)
		check(s.results.size()>=j+1,"记录答案")
		check(s.results[-1].get("heard",false)==false,"静音不算听音通过")

func trace() -> void:
	check(s.phase=="trace","进入笔顺")
	if s.phase!="trace":return
	press("demo")
	tick(2.1)
	check(s.writing==0,"示范不代写")
	for i in Book.PATHS[s.level].size():
		var p:PackedVector2Array=s.stroke(i)
		touch(p[0],true)
		move(p[0].lerp(p[1],.4))
		check(not Input.use_accumulated_input,"运笔时保持原始轨迹")
		var stop:=InputEventScreenTouch.new()
		stop.index=3
		stop.canceled=true
		g._input(stop)
		check(not g.pen.active and Input.use_accumulated_input and s.writing==i,"触摸中断后允许重新落笔")
		touch(p[-1],true)
		touch(p[0],false)
		check(s.writing==i,"逆向无效")
		touch(p[0],true)
		touch(p[0].lerp(p[1],.43),false)
		check(s.writing==i,"过短无效")
		if p.size()==3:
			touch(p[0],true)
			touch(p[-1],false)
			check(s.writing==i,"不能斜穿横折")
			touch(p[0],true)
			move(p[0].lerp(p[1],.65))
			move(p[1].lerp(p[2],.6))
			touch(p[-1],false)
			check(s.writing==i,"抄近路未经过拐角无效")
		touch(p[0],true)
		for j in range(1,p.size()):
			for k in 360:
				move(p[j-1].lerp(p[j],k/360.0)+Vector2(2*sin(k*.65),2*cos(k*.91)))
			check(g.pen.points.size()<=p.size() and g.pen.active,"高频轨迹逐点检验，直线不重复绘制")
			move(p[j])
		touch(p[-1],false)
		check(s.writing==i+1,"顺向写完 "+str(i))
		tick(.22)
		roundtrip()
	check(s.phase=="say","进入跟说")
	test_reading()

func test_reading() -> void:
	var old:int=s.marks
	var mic:=TestMic.new()
	g.reader.backend=mic
	check(not g.audio.scenic and not g.controls.has("finish"),"课堂静音，无直接领奖按钮")
	press("example")
	press("pronounce")
	tap(Vector2(829,650))
	s.finish()
	check(s.phase=="say" and not s.tried_speaking and s.marks==old,"听示范和旧领奖位置不能过关")
	mic.allowed=false
	press("mic")
	check(g.reader.dialog() and not mic.capturing,"未授权时不收音")
	press("mic_later")
	mic.allowed=true
	press("mic")
	tick(.5)
	check(g.reader.status=="listening" and mic.capturing,"手动开启单轮收音")
	press("settings")
	check(not mic.capturing and not g.reader.busy(),"暂停释放收音")
	press("continue")
	press("mic")
	tick(.5)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not mic.capturing and not g.reader.busy(),"后台停止")
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	tick(.2)
	check(not mic.capturing,"回前台不自启")
	for result in [4,5,6,10+(s.level+1)%4]:
		mic.result=result
		press("mic")
		tick(.55)
		check(s.phase=="say" and s.marks==old and not mic.capturing,"静音、错读、设备错误不发奖 "+str(result))
	press("mic")
	press("mic_cancel")
	tick(.42)
	check(not mic.capturing and s.phase=="say","准备中可取消")
	s.slots[str(s.level)]["spoke"]=true
	s.save()
	s.enter(s.level)
	s.finish()
	check(not s.tried_speaking and s.phase=="say","旧跟读标记无效")
	mic.result=10+s.level
	press("mic")
	tick(.52)
	check(s.earned(s.level) and s.tried_speaking and s.phase=="prize" and g.audio.scenic,"读对后领奖并恢复音乐")
	check(not s.confirm_reading(s.level),"不能重复计奖")

func tolerant_pen() -> void:
	var pen=preload("res://src/pen.gd").new()
	var plain:=PackedVector2Array([Vector2(470,340),Vector2(890,340)])
	check(pen.start(Vector2(550,396),plain),"偏离起点约一指仍可开始")
	pen.add(Vector2(644,414))
	pen.add(Vector2(200,500))
	pen.add(Vector2(508,372))
	check(pen.finish(Vector2(761,365)),"滑出、回蹭、提早收笔可完成")
	check(pen.start(plain[0],plain) and not pen.finish(Vector2(579,345)),"前段暂存")
	check(pen.start(Vector2(601,318),plain) and pen.finish(Vector2(774,321)),"抬手后接写")
	for i in 2:
		check(pen.start(plain[0],plain) and not pen.finish(Vector2(637,340)),"过短不自动补完")
	check(pen.guided() and pen.start(Vector2(639,340),plain) and pen.finish(Vector2(712,344)),"重复困难后放宽")
	var turn:=PackedVector2Array([Vector2(522,185),Vector2(838,185),Vector2(838,487)])
	check(pen.start(turn[0],turn) and not pen.finish(turn[2]),"斜穿不能通过")
	check(pen.start(turn[0],turn) and not pen.finish(Vector2(785,211)) and pen.piece==1,"横折可在转角抬手")
	check(pen.start(Vector2(811,230),turn) and pen.finish(Vector2(840,403)),"横折的竖可以续上")
	check(pen.start(turn[0],turn) and not pen.finish(turn[1]),"转角停下")
	check(pen.start(turn[0],turn),"从头重描保留转角")
	pen.add(turn[1])
	check(pen.finish(turn[2]),"重描后续竖")
	check(pen.start(plain[0],plain) and not pen.finish(plain[0]),"单点无效")
	check(not pen.start(plain[1],plain),"逆向起笔无效")

func sound_scenes() -> void:
	for key in ["home","movie","map","final"]:
		g.audio.scene(key,"play")
		check(g.audio.scenic,"探索与故事有音乐 "+key)
	for key in ["play","read","choose","trace","say"]:
		g.audio.scene("lesson",key)
		check(not g.audio.scenic,"学习阶段不放伴奏 "+key)
	g.audio.scene("lesson","prize")
	check(g.audio.scenic,"奖励有音乐")
	g.audio.scene("album","prize")
	check(not g.audio.scenic,"邮票册朗读无伴奏")
	# 该流程只在无界面空音频驱动中运行，读播放器状态，不产生宿主输出。
	if DisplayServer.get_name()=="headless":
		g.audio.muted_test=false
		g.audio.scene("map","play")
		check(g.audio.music.playing,"地图开音乐")
		for phase in ["play","read","choose","trace","say"]:
			g.audio.scene("lesson",phase)
			check(not g.audio.music.playing,"进入课堂停止音乐 "+phase)
		g.audio.scene("lesson","prize")
		check(g.audio.music.playing,"领奖时音乐恢复")
		s.music=false
		g.audio.apply_settings()
		check(not g.audio.music.playing,"尊重家长关闭设置")
		s.music=true
		g.audio.muted_test=true
		g.audio.apply_settings()
	tick(.2)

func run(game:Node) -> void:
	g=game
	s=g.state
	# 无界面模式的系统窗口可能只有 64 像素。按指定的安卓显示区域注入逻辑触摸。
	var physical:=Vector2(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--panel="):
			var wh:=arg.trim_prefix("--panel=").split("x")
			physical=Vector2(int(wh[0]),int(wh[1]))
	var ratio:=minf(physical.x/1280.0,physical.y/720.0)
	var available:=Rect2(Vector2.ZERO,physical)
	if "--cutout" in OS.get_cmdline_user_args():available=available.grow_individual(-96,-6,-18,-48)
	g.configure_frame(physical/ratio,physical,available)
	print("PANEL ",physical," SAFE ",g.layout.safe," origin=",g.layout.origin)
	if "--cutout" in OS.get_cmdline_user_args():
		var before_back:Vector2=g.layout.toolbar(63)
		var before_settings:Vector2=g.layout.toolbar(1213)
		var reversed:=Rect2(Vector2.ZERO,physical).grow_individual(-18,-6,-96,-48)
		g.configure_frame(physical/ratio,physical,reversed)
		check(g.layout.toolbar(63).is_equal_approx(before_back),"反向横屏时返回键不偏移")
		check(g.layout.toolbar(1213).is_equal_approx(before_settings),"反向横屏时设置键不偏移")
		tap(before_settings)
		check(g.paused and g.mode=="home","翻转后原位置打开设置，不误点邮票册")
		tap(Vector2(773,515))
		g.configure_frame(physical/ratio,physical,available)
	for i in 5:
		var site:Vector2=g.layout.site(i)
		check(g.layout.bounds.has_point(site),"地图入口可点击 "+str(i))
		check(g.layout.bounds.has_point(site+Vector2(0,141)),"地名可点击 "+str(i))
		check(g.layout.region(site+g.layout.origin).is_equal_approx(site),"地图触摸换算 "+str(i))
	check(g.layout.bounds.has_point(g.layout.mailbox),"邮筒目标坐标")
	s.slots={}
	s.marks=0
	s.recent=0
	s.motion=true
	s.voice=true
	s.sound=true
	s.music=true
	s.intro_seen=false
	tolerant_pen()
	sound_scenes()
	g.go("home")
	tick(.15)
	await get_tree().process_frame
	for id in g.stage.actors:
		var actor=g.stage.actors[id]
		print("MODEL ",id," joints=",actor.basis_rest.size()," height=",actor.base_height)
		check(is_equal_approx(actor.base_height,1.0),"归一高度 "+id)
		for joint in ["Head", "EyeL", "EyeR", "Mouth", "LeftArm", "RightArm", "LeftFoot", "RightFoot"]:
			check(actor.basis_rest.has(joint),"活动关节 "+id+" "+joint)
		check(actor.basis_rest.LeftArm.position.x>0 and actor.basis_rest.RightArm.position.x<0,"左右手 "+id)
		check(actor.body.find_children("*","MultiMeshInstance3D",true,false).size()>10,"分组网格 "+id)
	for line in g.audio.lines:
		if g.audio.lines[line].size()>2 and physical!=Vector2(2560,1600):continue
		check(g.audio.clip(line).get_length()>.1,"配音可解码 "+line)
	for id in ["village","meadow"]:
		check(ResourceLoader.exists("res://art/"+id+".png"),"实时过场背景 "+id)
	check(g.controls.has("voyage") and not g.controls.has("start"),"只有一个学习入口")
	# 原邮局的存档与练习接口仍由旧存档迁移使用，单独从地图核验。
	g.go("map")
	check(g.mode=="movie","首次开场")
	press("skip")
	tick(.1)
	check(g.mode=="map" and s.intro_seen,"到达地图")
	tap(g.layout.site(3))
	check(g.mode=="map" and not s.allowed(3),"未解锁关卡受保护")
	tap(g.layout.site(0))
	for i in 4:
		tick(.2)
		await get_tree().process_frame
		check(g.mode=="lesson" and s.level==i and s.phase=="play","关卡入口 "+str(i))
		if i==0:
			# 初始 last_back_frame=-1 时，安卓首帧（frame=0）正常放行，
			# 紧邻 +1 帧即便卡帧 303ms 也不跨级、不刷新基准，更后一帧可正常返回。
			press("settings")
			g.dispatch_back(0,0,true)
			check(not g.paused and g.mode=="lesson" and g.last_back_frame==0 and g.last_back_msec==0,"首帧初始返回不被误拦截")
			g.dispatch_back(1,303,true)
			check(g.mode=="lesson" and g.last_back_frame==0 and g.last_back_msec==0,"安卓首帧后相邻一帧卡帧303ms不跨级、不刷新基准")
			g.dispatch_back(2,320,true)
			check(g.mode=="map" and g.last_back_frame==2 and g.last_back_msec==320,"卡帧重复后的更后一帧可正常返回")
			tap(g.layout.site(0))
			g.last_back_frame=-1
			g.last_back_msec=-1000
			press("settings")
			g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			check(not g.paused and g.mode=="lesson","同帧两份系统返回只关闭暂停")
			var first_frame:int=g.last_back_frame
			var first_back:int=g.last_back_msec
			g.dispatch_back(first_frame+1,first_back+54,true)
			g.dispatch_back(first_frame+3,first_back+112,true)
			check(g.mode=="lesson" and g.last_back_frame==first_frame and g.last_back_msec==first_back,"跨帧重复系统返回不跨级、不延长等待")
			g.dispatch_back(first_frame+4,first_back+180,true)
			check(g.mode=="map","间隔足够的第二次返回可以回地图")
			tap(g.layout.site(0))
			press("settings")
			var stall_frame:int=g.last_back_frame+2
			var stall_back:int=g.last_back_msec+200
			g.dispatch_back(stall_frame,stall_back,true)
			check(not g.paused and g.mode=="lesson","常规帧系统返回可关闭暂停")
			g.dispatch_back(stall_frame+1,stall_back+303,true)
			check(g.mode=="lesson" and g.last_back_frame==stall_frame and g.last_back_msec==stall_back,"安卓相邻一帧间隔303ms不跨级、不延长等待")
			g.dispatch_back(stall_frame+2,stall_back+320,true)
			check(g.mode=="map" and g.last_back_frame==stall_frame+2 and g.last_back_msec==stall_back+320,"安卓相邻一帧去重后更后一帧可正常返回")
			tap(g.layout.site(0))
			await get_tree().process_frame
			g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			g.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			check(g.mode=="map","下一帧能继续返回，关卡只退到地图")
			tap(g.layout.site(0))
			check(g.mode=="lesson","去重后仍能重新进关")
			press("settings")
			g.dispatch_back(g.last_back_frame+1,g.last_back_msec+16,false)
			check(not g.paused and g.mode=="lesson","桌面相邻一帧返回不受安卓去重影响")
			# 原始冷启场景：frame=49 同帧一对后因着色器编译卡帧，紧邻下一帧 frame=50 又一对，
			# 第一对只关暂停，第二对只退到地图恰好一次（不跨到首页）。
			g.last_back_frame=-1
			g.last_back_msec=-1000
			g.last_back_dup=false
			press("settings")
			g.dispatch_back(49,17985,true)
			g.dispatch_back(49,17986,true)
			check(not g.paused and g.mode=="lesson" and g.last_back_frame==49 and g.last_back_msec==17985 and g.last_back_dup,"冷启首对同帧返回只退一层且记录已见重复、不刷新基准")
			g.dispatch_back(50,19673,true)
			g.dispatch_back(50,19673,true)
			check(g.mode=="map" and g.last_back_frame==50 and g.last_back_msec==19673 and g.last_back_dup,"冷启同帧合并后紧邻下一帧卡帧新一对恰好再退一层")
			tap(g.layout.site(0))
			press("settings")
			g.dispatch_back(60,21000,true)
			g.dispatch_back(60,21001,true)
			g.dispatch_back(61,21164,true)
			check(g.mode=="lesson" and g.last_back_frame==60 and g.last_back_msec==21000,"已合并同帧重复但未满165ms的相邻帧仍拦截且不延长基准")
			g.dispatch_back(61,21165,true)
			g.dispatch_back(61,21165,true)
			check(g.mode=="map" and g.last_back_frame==61 and g.last_back_msec==21165,"已合并同帧重复且满165ms的相邻帧新一对恰好退一层")
			g.dispatch_back(61,21465,true)
			check(g.mode=="map" and g.last_back_frame==61 and g.last_back_msec==21165,"同帧即使超时也永不多退且不刷新基准")
			tap(g.layout.site(0))
			check(g.mode=="lesson" and not g.paused,"冷启与相邻帧回归后恢复关卡状态")
		press("settings")
		press("pref2")
		check(g.paused,"暂停不操作关卡")
		press("continue")
		match i:
			0:
				touch(Vector2(570,350),true)
				move(Vector2(760,350))
				g.configure_frame(physical/ratio,physical,available)
				touch(Vector2(770,350),false)
				check(s.found==0 and g.input_id==-100,"窗口改变取消旧拖动")
				touch(Vector2(534,345),true)
				move(Vector2(581,345))
				touch(Vector2(581,345),false)
				check(s.found==0,"短距离未打开")
				touch(Vector2(534,345),true)
				move(Vector2(736,345))
				touch(Vector2(736,345),false)
			1:
				tap(Book.CLIPS[1])
				tap(Book.SLOTS[0])
				check(s.found==0,"不同长短不吸附")
				tap(Book.SLOTS[1])
				check(s.found==2,"分开点按匹配")
				roundtrip()
				press("back")
				tap(g.layout.site(1))
				check(s.found==2,"返回地图后续玩")
				touch(Book.CLIPS[0],true)
				move(Book.SLOTS[0])
				touch(Book.SLOTS[0],false)
			2:
				touch(Book.DECKS[1],true)
				touch(Book.DECKS[0],true,4)
				touch(Book.DECKS[0],false,4)
				touch(Book.DECKS[1],false)
				tap(Book.DECKS[1])
				check(s.found==2,"多指与重复去重")
				roundtrip()
				touch(Book.DECKS[2],true)
				move(Book.DECKS[0])
				touch(Book.DECKS[0],false)
			3:
				tap(Vector2(578,308))
				check(s.phase=="play" and g.audio.current=="eye","点眼睛时提示用途")
				tap(Vector2(650,322))
				check(s.phase=="play" and g.audio.current=="nose","点鼻子时提示用途")
				tap(Book.MOUTH+Vector2(0,-16))
		check(g.reveal and s.phase=="read","按动作进入揭示")
		tick(2.4)
		check(not g.reveal,"实物展示结束")
		await get_tree().process_frame
		tap(Vector2(644,343))
		quiz()
		trace()
		tick(5)
		roundtrip()
		print("STOP ",i+1," complete, stamps=",s.marks)
		if i==2:
			check(g.controls.has("advance"),"投信后前往下一站")
		press("advance")
	tick(.2)
	check(s.level==4,"复习关已解锁")
	for j in 3:
		tick(.2)
		press("check")
		check(s.round_no==j,"少放保留进度")
		for k in j+2:tap(Vector2(391+170*k,277))
		press("check")
		check(s.round_no==j,"多放保留进度")
		roundtrip()
		tap(Vector2(467,471))
		press("check")
		tick(.2)
		await get_tree().process_frame
		check(s.round_no==j+1,"点数通过")
	quiz()
	check(s.marks==31 and s.phase=="prize","四枚邮票和回信")
	press("advance")
	check(g.movie_name=="ending","结局")
	press("skip")
	# 迁移首组老邮票，再用首页现行的统一邮票册重听。旧地图只用于兼容性检查。
	check(g.mode=="final","结局结束回到旧版回信")
	g.trip._import_postoffice()
	check(g.trip.total(0)==4 and g.trip.delivered(0),"首封信的旧版结果可导入")
	g.go("home")
	press("album")
	check(g.mode=="voyage" and g.trip.page=="book","首页统一邮票册")
	for i in 4:
		tap(g.trip.rect("stamp"+str(i)).get_center())
		check(g.trip.focus==i and g.audio.original==[g.trip.char_key(i),g.trip.word_key(i),g.trip.line_key(i)],"重听 "+str(i))
	press("back")
	check(g.mode=="home","从首页进入的邮票册按原路返回")
	g.go("map")
	tap(g.layout.site(2))
	press("settings")
	press("pref0")
	press("pref3")
	press("continue")
	touch(Book.DECKS[0],true)
	touch(Book.DECKS[2],false)
	tick(2.3)
	check(s.found==7 and s.marks==31 and not s.motion,"快速滑动和减动")
	tap(Vector2(640,338))
	quiz()
	press("skip_trace")
	test_reading()
	tick(.2)
	check(s.marks==31 and s.phase=="prize" and g.controls.has("advance") and s.tried_speaking and s.writing==0,"跳过练写仍需跟读")
	press("settings")
	press("pref3")
	press("continue")
	check(s.motion and not g.crossing() and g.controls.has("advance"),"领奖后开启动画不能重启投信或隐藏下一站")
	press("again")
	touch(Book.DECKS[0],true)
	touch(Book.DECKS[2],false)
	tick(2.1)
	tap(Vector2(640,335))
	check(s.phase=="read","刚从实物切换到认字时防连点跳过")
	tick(.5)
	tap(Vector2(640,335))
	quiz()
	press("skip_trace")
	test_reading()
	tick(1.5)
	check(g.crossing() and not g.controls.has("advance"),"投信前半段不跳关")
	press("settings")
	press("pref3")
	press("continue")
	tick(.2)
	check(not g.crossing() and g.controls.has("advance"),"中途关闭动态效果立即收信")
	press("advance")
	var where:=Book.MOUTH+Vector2(0,2)
	tap(where)
	tick(1.5)
	check(s.level==3 and s.phase=="read" and not g.reveal,"复玩第四站减动过渡")
	press("back")
	tap(g.layout.site(4))
	tick(.2)
	touch(Vector2(391,277),true)
	move(Vector2(467,471))
	touch(Vector2(467,471),false)
	check(s.gift_bits==1,"拖放花朵进盒")
	touch(Vector2(467,471),true)
	move(Vector2(391,277))
	touch(Vector2(391,277),false)
	check(s.gift_bits==0,"拖出礼物取消")
	s.save()
	var bad:=FileAccess.open(s.save_path,FileAccess.WRITE)
	bad.store_string("{")
	bad.close()
	var recovery:=Book.new()
	recovery.save_path=s.save_path
	recovery.load_book()
	check(recovery.marks==31,"存档损坏恢复")
	var broken:Dictionary=s.slots["4"].duplicate(true)
	broken.phase="play"
	broken.round=3
	check(not s._valid(broken,4),"异常礼物轮次不能进入不存在的第四组")
	s.save()
	print("AUDIT checks=",checks," failures=",errors," stamps=",s.marks," lines=",g.audio.lines.size())
	get_tree().quit(0 if errors==0 else 1)
