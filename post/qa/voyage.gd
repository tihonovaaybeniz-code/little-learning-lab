extends "res://qa/routes.gd"
## 只在 --audit --trip 运行。使用独立存档和合成接口编号，不调用宿主麦克风。
var v
var mic=TestMic.new()
var full:=false
var traced:=0
var learned:=0
var groups_done:=0

func custom(name:String) -> void:
	check(v.rects.has(name),"自绘触点 "+name)
	if not v.rects.has(name):return
	var r:Rect2=v.rect(name)
	check(g.layout.safe.encloses(r),"目标位于可用区 "+name)
	check(g.hit_control(r.get_center())=="","点击不被顶层抢占 "+name)
	tap(r.get_center())

func all_buttons() -> void:
	for name in g.controls:
		var r:Rect2=g.controls[name][0]
		check(g.layout.safe.encloses(r),v.page+" 安全区 "+name)
		check(g.hit_control(r.get_center())==name,"中心点击命中 "+name)
		for other in g.controls:
			if other==name:continue
			check(not r.intersects(g.controls[other][0]),v.page+" 按钮重叠 "+name+"/"+other)

func run(game:Node) -> void:
	g=game
	s=g.state
	v=g.trip
	g.reader.backend=mic
	full="--all" in OS.get_cmdline_user_args()
	s.marks=0
	s.voice=true
	s.sound=true
	s.motion=true
	s.music=true
	s.intro_seen=true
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
	check(v.groups.size()==300 and v.cards.size()==1200 and v.areas.size()==30,"全量内容")
	check(v.frames.size()==1200,"逐句插图索引")
	for n in [0,1,2,3,4,5,6,7,1196,1199]:
		var frame:Texture2D=v.illustration(n)
		check(frame!=null and frame.get_width()*3==frame.get_height()*4,"首尾绘本图 "+str(n))
	g.go("home")
	all_buttons()
	press("voyage")
	check(v.page=="world" and g.mode=="voyage" and g.audio.scenic,"远行入口")
	all_buttons()
	# 平板左手握边，右手点一次翻页。第一指松手不能重复翻页。
	var rim:=Vector2(g.layout.safe.position.x+22,367)
	touch(rim,true,4)
	press("trip_page_right")
	touch(rim,false,4)
	check(v.sheet==1,"手掌在左边缘不抢已命中的触点")
	press("trip_page_left")
	g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	tap(g.controls.trip_page_right[0].get_center())
	check(v.sheet==0 and g.backgrounded,"暂停期间不能响应误触")
	g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	press("trip_page_right")
	check(v.sheet==1 and not g.backgrounded and not mic.capturing,"短暂失焦后第一个触摸恢复，无自动收音")
	press("trip_page_left")
	custom("isle0")
	all_buttons()
	custom("hut0")
	check(g.mode=="voyage" and v.page=="group" and v.group==0,"心愿邮局走统一的四字小屋")
	press("back")
	check(v.page=="path" and g.mode=="voyage","第一组原路返回主题岛")
	press("back")
	press("trip_page_left")
	check(v.sheet==9,"向前翻转到末页")
	touch(Vector2(1050,410),true)
	move(Vector2(530,410))
	touch(Vector2(530,410),false)
	check(v.sheet==0 and v.page=="world","从图开始滑动不误入关")
	for z in 30:
		if z%3==0 and z!=0:press("trip_page_right")
		custom("isle"+str(z%3))
		check(v.zone==z and v.page=="path","到达主题 "+str(z))
		tick(.1)
		if v.sheet!=0:press("trip_page_left")
		for j in 10:
			if j==5:press("trip_page_right")
			custom("hut"+str(j%5))
			check(v.group==z*10+j and v.page=="group","进入故事 "+str(z*10+j))
			if j==1:
				press("trip_story")
				check(v.story==0,"串讲第一幕")
				tick(.16)
				check(v.story==-1,"四幕串讲")
			press("back")
		press("back")
		if z%5==0:await get_tree().process_frame
	press("trip_book")
	all_buttons()
	check(not g.audio.scenic,"相册朗读不放音乐")
	for i in 150:
		check(v.book_page==i,"翻到第 "+str(i+1)+" 页")
		custom("stamp7")
		check(v.focus==i*8+7,"末尾贴纸可试听")
		press("trip_page_right")
	press("trip_next_area")
	check(v.book_page==5,"相册切到下一个主题")
	press("trip_prev_area")
	press("back")
	press("trip_resume")
	check(v.index==0 and v.page=="play","第一次接着玩应从一开始")
	for n in range(12):
		if n!=0:v.open_letter(n)
		tick(.1)
		await get_tree().process_frame
		learn(n,true)
		tick(.1)
		await get_tree().process_frame
		if n%4==3:review(false,true)
	press("trip_world")
	check(v.count_all()==12 and v.sent.size()==3 and v.delivered(0),"首组与后两组共用进度")
	repetition()
	drawing()
	press("trip_mixed")
	review(true,true)
	check(v.sent.size()==3 and v.count_all()==12,"复习不重复发奖")
	persistence()
	if full:content()
	check(g.audio.cache.size()<160 and g.audio.voyage_cache.size()<=48 and v.pictures.size()<=32,"有限缓存")
	g.go("home")
	tick(.2)
	await get_tree().process_frame
	print("VOYAGE checks=",checks," failures=",errors," learned=",learned," groups=",groups_done," strokes=",traced)
	get_tree().quit(0 if errors==0 else 1)

func advance_hold() -> void:
	if full:
		g.frame_time=.8
		v.tick(.05)
	else:tick(.84)

func solve_toy(n:int) -> void:
	var toy:int=v.card().toy
	if toy==3:
		var seen:Array=[]
		for item in v.order:
			check(not seen.has(v.cards[item].icon),"配图唯一")
			seen.append(v.cards[item].icon)
		tap(v.play_pos((v.target+1)%3))
		check(v.hold<=0 and v.errors==1,"扭蛋选错不通过")
		tap(v.play_pos(v.target))
	elif toy==2:
		if n%2==1:
			touch(v.play_pos(0),true)
			move(v.play_pos(1))
			touch(v.play_pos(2),false)
		else:
			for j in 3:tap(v.play_pos(j))
	else:
		for i in (2 if toy==5 else 1):
			if (n+i)%2==0:
				touch(v.play_pos(i),true)
				move(v.socket(i))
				touch(v.socket(i),false)
			else:tap(v.play_pos(i))
	check(v.hold>0,"机关可通过 "+str(n))
	advance_hold()

func verify_options(n:int) -> void:
	var seen:Array=[]
	var images:Array=[]
	var words:Array=[]
	for item in v.order:
		var reading:int=v.cards[item].sound
		check(not seen.has(reading),"听音题不出现同音项 "+str(n))
		seen.append(reading)
		if v.cards[item].has("alternate"):
			check(not seen.has(v.cards[item].alternate),"备选读音也要排除同音项")
			seen.append(v.cards[item].alternate)
		check(not images.has(v.cards[item].icon) and not words.has(v.cards[item].word),"同题图示和词语各不相同 "+str(n))
		images.append(v.cards[item].icon)
		words.append(v.cards[item].word)
	check(v.order.size()==(4 if v.page=="review" else (2 if v.zone<3 else 3)),"选项数满足题型 "+str(n))
	check(v.order.count(n)==1,"唯一正确项 "+str(n))

func learn(n:int,interactive:bool) -> void:
	check(v.index==n and v.page=="play","开始新字 "+str(n))
	check(not g.audio.scenic,"操作时安静")
	solve_toy(n)
	check(v.page=="read" and not g.audio.scenic,"读绘本 "+str(n))
	custom("card")
	check(g.audio.original==[v.char_key(n),v.word_key(n),v.line_key(n)],"范读顺序")
	if interactive:
		all_buttons()
		press("trip_write")
		check(v.page=="trace" and not g.audio.scenic,"可选描写")
		press("trip_demo")
		tick(.15)
		check(v.stroke==0,"示范不代笔")
		press("trip_pass")
	else:press("trip_find")
	check(v.page=="choose","听音练习 "+str(n))
	verify_options(n)
	var slot:int=v.order.find(n)
	custom("pick"+str((slot+1)%v.order.size()))
	check(v.errors==1 and v.hold<=0,"错字不能过关")
	custom("pick"+str(slot))
	advance_hold()
	if v.page=="trace":press("trip_pass")
	check(v.page=="say" and not g.audio.scenic and not v.earned(n),"开口前不发奖 "+str(n))
	if interactive:
		all_buttons()
		press("trip_example")
		tick(.2)
		check(not v.earned(n) and v.page=="say","听例句不能代替跟读")
		mic.allowed=false
		press("mic")
		check(g.reader.dialog() and not mic.capturing,"点麦克风才弹说明")
		press("mic_later")
		mic.allowed=true
		mic.result=2
		press("mic")
		tick(.6)
		press("settings")
		check(not mic.capturing and g.paused,"暂停取消收音")
		press("continue")
		for code in [4,5,6,10+(v.card().sound+1)%337]:
			mic.result=code
			press("mic")
			tick(.7)
			check(not v.earned(n) and v.page=="say","无声与错读不发奖")
		mic.result=10+v.card().sound
		press("mic")
		tick(.72)
	else:
		g.reader.transition("heard")
		check(not v.confirm((v.card().sound+1)%337) and not v.earned(n),"拒绝错读 "+str(n))
		check(v.confirm(v.card().sound),"全音节映射 "+str(n))
	check(v.earned(n) and v.page=="award" and g.audio.scenic,"跟读后才发奖 "+str(n))
	if full:v.open_group(n>>2)
	else:tick(1.6)
	check(v.page=="group","单字奖励后返回故事")
	learned+=1

func review(mix:bool,interactive:bool) -> void:
	if not mix:press("trip_next")
	check(v.page=="review" and v.mixed==mix and v.questions.size()==4,"四道情境题")
	for j in 4:
		var slot:int=v.order.find(v.index)
		check(v.page=="review" and v.round_no==j and not g.audio.scenic,"复习题静音")
		verify_options(v.index)
		if j%2==0:
			var src:Vector2=v.rect("pick"+str(slot)).get_center()
			touch(src,true)
			move(Vector2(640,160))
			touch(Vector2(640,160),false)
		else:custom("pick"+str(slot))
		advance_hold()
	check(v.page=="send" and g.audio.scenic,"投递")
	if interactive:
		tick(3.5)
		all_buttons()
		check(v.page=="prize","获得组徽章")
	if not mix:
		check(v.delivered(v.group),"整组已送达")
		groups_done+=1
	v.open_group(v.group)

func repetition() -> void:
	for i in range(12):
		check(v.priority(i)==-1,"刚跟提示选对的字还需独立复习")
		v.schedule(i,true,true)
		check(v.priority(i)==v.day()+3,"第一次独立回想后隔三天")
	v.schedule(7,false,true)
	v.schedule(7,true,false)
	check(v.mixed_letters()[0]==7,"漂流信优先复现出错的字")
	v.schedule(7,true,true)
	v.schedule(7,true,true)
	check(v.priority(7)==v.day()+7,"第二次复习间隔七天")
	v.schedule(7,true,true)
	v.schedule(7,true,true)
	check(v.priority(7)==v.day()+14,"间隔封顶十四天")

func drawing() -> void:
	var p=v.pen
	var a:=Vector2(462,258)
	var b:=Vector2(815,258)
	var c:=Vector2(815,514)
	p.prepare(PackedVector2Array([a,b,c]))
	p.start(c)
	p.add(b)
	check(not p.finish(a) and p.progress==0,"反向不能通过")
	p.start(a)
	check(not p.finish(a+Vector2(5,2)) and p.progress==0,"手指轻颤不算落笔")
	p.start(a+Vector2(35,-35))
	check(not p.finish(b+Vector2(12,21)) and p.progress>260,"横折的第一段斜着写也留墨")
	p.start(b+Vector2(-16,35))
	check(p.finish(c+Vector2(-30,-36)),"允许抬手后在星星附近续笔并提前收笔")
	p.prepare(PackedVector2Array([a,b,c]))
	p.start(a)
	check(not p.finish(c),"横折不能用一条斜线代替")
	p.prepare(PackedVector2Array([a,b]))
	p.start(a+Vector2(18,48))
	check(not p.finish(Vector2(602,299)),"只写半横不强行通过")
	p.start(a)
	check(p.finish(Vector2(790,292)),"可以从头再描，不会丢失已写部分")
	p.prepare(PackedVector2Array([a,b]))
	p.start(a)
	check(p.finish(b+Vector2(185,0)),"长横越过终点松手也算完成")
	p.prepare(PackedVector2Array([a,a+Vector2(39,23)]))
	p.start(a)
	check(p.finish(a+Vector2(136,79)),"短点顺势滑过终点也可以完成")
	p.prepare(PackedVector2Array([a,b]))
	for count in 2:
		p.start(Vector2(718,498))
		v.next_stroke(Vector2(710,485))
	check(p.misses==2 and g.demo==0 and p.progress==0,"起点偏离两次会主动示范，不代写")

func persistence() -> void:
	v.save_path="user://audit-voyage.json"
	v.open_letter(14)
	v.show("trace")
	var first:PackedVector2Array=v.paths[0]
	touch(first[0],true)
	for p in first:move(p)
	touch(first[-1],false)
	check(v.stroke==1,"真实抬手进入第二笔")
	v.save()
	var other=preload("res://src/voyage.gd").new()
	other.setup(g)
	other.save_path=v.save_path
	other.restore()
	check(other.count_all()==12 and other.sent.size()==3 and other.last==14,"重启恢复已学字和主题")
	check(int(other.visits[other.cards[14].c].stroke)==1,"按笔续写")
	var f:=FileAccess.open(v.save_path,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	other.stamps.clear()
	other.restore()
	check(other.count_all()==12,"异常存档回退")
	v.visits.clear()
	v.save_path=""

func content() -> void:
	for n in range(12,1200):
		v.open_letter(n)
		learn(n,false)
		if n%4==3:review(false,false)
		if errors>12:return
	for n in 1200:
		var part:Texture2D=v.illustration(n)
		check(part!=null and part.get_width()*3==part.get_height()*4 and v.sheet_cache.size()<=6,"绘本可解码且缓存有界 "+str(n))
		for path in v.get_paths(n):
			var pen=v.pen
			pen.prepare(path)
			pen.start(path[0])
			check(not pen.finish(path[0]),"触点不自动过笔")
			pen.start(path[0])
			for p in path:pen.add(p)
			check(pen.finish(path[-1]),"全笔序可描 "+v.cards[n].c+" "+str(traced))
			traced+=1
	check(v.stamps.size()==1200 and v.sent.size()==300,"全册可达")
