extends "res://english/activity.gd"
## 自由电台不计星星。按主题点播听说、演双人对话、随意点单，或重访自己还不太熟悉的词。
const Course:=preload("res://english/content.gd")
const Stories:=preload("res://english/stories.gd")
const Reader:=preload("res://english/reader.gd")
const Conversations:=preload("res://english/conversations.gd")
const Theatre:=preload("res://english/theatre.gd")
const SnackBar:=preload("res://english/snackbar.gd")
const Sounds:=preload("res://english/sounds.gd")
const SoundLab:=preload("res://english/soundlab.gd")
const House:=preload("res://english/dollhouse/house.gd")
const HouseView:=preload("res://english/dollhouse/view.gd")
const LAB:=Vector2(1138,157)
const CHANNELS:=[
	["words","发现声音","radio","radio"],
	["roles","双人剧场","bear","show"],
	["order","点单派对","basket","join"],
	["review","回忆列车","train","train"],
	["stories","故事放映厅","book","browse"],
	["house","生活小屋","house","start"]
]
const COLORS:=[Color("17a69c"),Color("ee7862"),Color("9664c7"),Color("318aca"),Color("d65478"),Color("cb753b")]
const LEFT:=Vector2(98,398)
const RIGHT:=Vector2(1182,398)
const BACK:=Vector2(114,157)
const TITLE:=Vector2(640,163)
# 每页最多六张卡片。空白处也接收横向翻页手势，但不能在抬手时选中卡片。
enum Hit { SPACE=6, RETURN, ALT, HEADING, PREV, NEXT }
const PREVIEW_TIME:=0.58
const PREVIEW_RADIUS:=32.0
var catalog:Array=[]
var page:="home"
var tab:=0
var topic_id:=0
var return_tab:=0
var data:=[]
var dots:=[]
var title:=""
var last:=[]
var chosen:=""
var memo_time:=0.0
var pending_return:=false
var entered:=false
var reader
var theatre
var house
var counter
var lab
var from_page:=""
var _returning_from:=""
var _voice_epoch:=-1
var _interrupted:=false
var _previewed:=false
var _left_hit:=false

func cancel() -> void:
	super.cancel()
	_previewed=false
	_left_hit=false
	if page=="reading" and reader!=null:reader.cancel()
	if page=="acting" and theatre!=null:theatre.cancel()
	if page=="house" and house!=null:house.cancel()
	if page=="order" and counter!=null:counter.cancel()
	if page=="lab" and lab!=null:lab.cancel()

func begin() -> void:
	cancel()
	_interrupted=false
	if g.hub.has_method("voice_epoch"):_voice_epoch=g.hub.voice_epoch()
	if catalog.is_empty():catalog=Course.worlds()
	if pending_return:
		pending_return=false
		_switch(page,tab)
	else:_switch("home",0)

func _switch(target:String,n:int=0) -> void:
	_returning_from=""
	page=target
	tab=n
	data.clear()
	dots.clear()
	last.clear()
	chosen=""
	var guide:=""
	match page:
		"home":
			title="小镇电台"
			guide="free" if not entered else "radio"
			if not entered and g.notebook.read_only and g.hub.has_method("note"):
				g.hub.note("英语记录来自新版，本次不保存更改")
			entered=true
			for i in CHANNELS.size():
				dots.append(place(i%3,3,330+229*floori(i/3.0),317))
				data.append(CHANNELS[i])
		"house":
			house=House.new(g)
			if g.notebook.filename.is_empty():house.journal.filename=""
			elif not g.storage.is_empty():house.journal.filename=g.storage.path_join("dollhouse.json")
			house.enter(HouseView.new() if g.is_inside_tree() else null)
			if house.journal.read_only and g.hub.has_method("note"):
				g.hub.note("小屋进度来自新版，本次不保存更改")
			return
		"stories":
			title="故事放映厅"
			guide="browse"
			for i in Stories.BOOKS.size():data.append(i)
		"roles":
			title=Conversations.LEVELS[tab]
			guide="browse"
			for i in Conversations.SCENES.size():data.append(i)
		"words","shows":
			title="听一听，选主题" if page=="words" else "听短对话"
			for i in (18 if page=="words" else 15):data.append(i)
			guide="radio" if page=="words" else "show"
		"play":
			var world:Dictionary=catalog[topic_id]
			title=world.name
			guide="radio"
			for row in world.lessons:
				for token in row.targets:
					if token not in data:data.append(token)
			for k in Sounds.EXTRA:
				if Sounds.EXTRA[k][2]==world.id:data.append(k)
		"order":
			counter=SnackBar.new(g)
			counter.turn(tab)
			dots=counter.dots.duplicate()
			g.hub.prompt("自选野餐桌")
			g.play(counter.cue())
			return
	if page!="home":
		var visible:=mini(6,data.size()-6*tab)
		for i in visible:
			dots.append(place(i%3,3,336+220*floori(i/3.0),287))
	match page:
		"stories":last=[Stories.GUIDE[guide]]
		"roles":last=[Conversations.GUIDE[guide]]
		_:last=[Lex.GUIDE[guide]]
	g.hub.prompt(title)
	g.play(last)

func cue() -> Array:
	if page=="house":return house.cue()
	if page=="acting":return theatre.cue()
	if page=="lab":return lab.cue()
	if page=="reading":return reader.cue()
	if page=="order":return counter.cue()
	return last.duplicate()

func suspend_voice() -> void:
	# 设置和切后台通常只冻结队列。跟读等弹层会清空它，返回后才需要补上一句。
	_interrupted=_interrupted or (g.hub.speaking() and g.hub.has_method("current_voice"))

func sync_voice(replay:bool=true) -> void:
	var changed:=false
	if _voice_epoch>=0:
		var epoch:int=g.hub.voice_epoch()
		changed=epoch!=_voice_epoch
		_voice_epoch=epoch
	var lost:bool=_interrupted and not g.hub.speaking() and g.hub.current_voice().is_empty()
	_interrupted=false
	if not changed and not lost:return
	# 重播按钮本身即将发声，避免另起一句覆盖。静音时仍保留当前活动和手上进度。
	if g.mode=="train" and not g.locked:
		# 语音开关由听辨题统一处理。这里只恢复被弹层清空的词，避免无故亮出答案。
		if lost and not changed and replay and not muted():
			g.idle=0
			g.play(g.active.cue())
	elif g.mode in ["show","train"]:
		# 已答完时只重播回应，短对话尚未提问完时仍让排队的回答等一等。
		if replay and not muted():
			if g.locked:g.rewards=0
			g.play(g.reply if g.locked else g.active.cue())
	elif page=="lab":
		lab.sync_voice(replay)
	elif page=="house":
		house.sync_voice(replay)
	elif replay and not muted():
		match page:
			"reading":reader.resume_voice()
			"acting":theatre.resume_voice()
			"order":
				if counter.exchange.is_empty():g.play(counter.cue())
				elif counter.independent:g.play([counter.exchange[counter.response]])
				else:g.play(counter.exchange.slice(counter.response))
			_:g.play(last)

func localize(line:Dictionary) -> void:
	if page=="reading":
		if reader.book[0]=="letters_j" and "O" in reader.letters and line.key=="orange":
			line.zh="橙色的"
		else:
			for answer in [false,true]:
				if line.key==Stories.voice(reader.row,answer):line.zh=reader.row[6 if answer else 4]
	elif page=="acting":
		var match_line:Dictionary=theatre.spoken
		if theatre.phase=="ask" and theatre.demo_column>=0:match_line=theatre.script_tree.line(theatre.demo_column)
		if match_line.key==line.key:line.zh=match_line.zh

func flip_food() -> void:
	tab=1-tab
	counter.turn(tab)
	dots=counter.dots.duplicate()
	g.play(counter.cue())

func previous() -> bool:
	if page=="home":return false
	# 剧场回放的第一次返回只收起回放，不离开当前场次。
	if page=="acting":return theatre.previous()
	_request_return()
	return true

func try_preserve() -> bool:
	# 两份存档分别重试。一份失败不应阻止另一份落盘，新版记录只读且允许退出。
	var saved:bool=g.notebook.save() or g.notebook.read_only
	if house!=null:
		var room_saved:bool=house.journal.save() or house.journal.read_only
		saved=saved and room_saved
	return saved

func abandon_changes() -> void:
	g.notebook.abandon_changes()
	if house!=null:house.journal.abandon_changes()

func _request_return() -> void:
	_returning_from=page
	if try_preserve():finish_return()
	elif g.hub.has_method("cannot_store"):g.hub.cannot_store()

func finish_return() -> void:
	# 只有被拦下的那一次返回可以继续，失败时保留原页面及其交互对象。
	if _returning_from!=page or g.notebook.needs_save():return
	if house!=null and house.journal.needs_save():return
	match page:
		"house":
			house.leave()
			house=null
			_switch("home")
		"acting":
			theatre=null
			_switch("roles",tab)
		"reading":
			reader=null
			_switch("stories",tab)
		"lab":
			lab=null
			_switch(from_page,tab)
		"play":_switch("words",return_tab)
		_:
			counter=null
			_switch("home")

func close_book() -> void:
	if page=="reading":_request_return()

func close_scene() -> void:
	if page=="acting":_request_return()

func close_house() -> void:
	if page=="house":_request_return()

func open_lab() -> void:
	var index:int=g.notebook.last_pair
	from_page=page
	if page=="play":
		var word:String=chosen if not chosen.is_empty() else data[tab*6]
		var related:=Lex.ABC.find(word) if word.length()==1 else Sounds.page_for(word)
		if related>=0:index=related
	page="lab"
	lab=SoundLab.new(g)
	lab.enter(index)

func close_lab() -> void:
	if page=="lab":_request_return()

func _choose(local:int) -> void:
	var offset:=tab*6+local
	if offset<0 or offset>=data.size():return
	g.hub.fx("tap")
	g.hub.spark(dots[local],g.GOLD)
	match page:
		"roles":
			page="acting"
			theatre=Theatre.new(g)
			theatre.enter(data[offset])
		"stories":
			page="reading"
			reader=Reader.new(g)
			reader.enter(data[offset])
		"home":
			var channel:String=data[local][0]
			if channel!="review":
				_switch(channel)
				return
			# 第一次玩也能上车；已有记录保留，不足三个不同选项时才补入熟悉的实物。
			var review:Array=g.notebook.practice()
			for token in ["cat","apple","dog","ball","hat","milk"]:
				if review.size()>=3:break
				if token not in review:review.append(token)
			pending_return=true
			g.start_lesson({"topic":"review","mode":"train","targets":review})
		"shows":
			pending_return=true
			g.start_lesson(catalog[data[offset]].lessons[4])
		"words":
			topic_id=int(data[offset])
			return_tab=tab
			_switch("play")
		"play":
			chosen=data[offset]
			var text:String=g.word(chosen)
			var example:String=g.word(g.example(chosen))
			last=[text,example] if chosen.length()==1 else [text,g.sentence(chosen)]
			g.notebook.remember(chosen,false,true)
			title=chosen+"    "+chosen.to_lower()+"    "+example if chosen.length()==1 else g.sentence(chosen)
			g.play(last)
			memo_time=0

func _hit(p:Vector2) -> int:
	if not p.is_finite():return Hit.SPACE
	if page!="home":
		if p.distance_to(BACK)<68:return Hit.RETURN
		if page in ["roles","shows","words","play"] and p.distance_to(LAB)<102:return Hit.ALT
		# 标题是横向气泡，圆形热区会挡住第一排中间卡片的上半部。
		if g.rect(TITLE,Vector2(624,108)).has_point(p):return Hit.HEADING
		if data.size()>6:
			if p.distance_to(LEFT)<69:return Hit.PREV
			if p.distance_to(RIGHT)<69:return Hit.NEXT
	var size:=Vector2(295,218) if page=="home" else Vector2(255,209)
	for i in dots.size():
		if g.rect(dots[i],size).has_point(p):return i
	var card:=near(dots,p,119)
	if card>=0:return card
	# 仅对底排卡片（索引 3 起）向下兼容可见底边，严守原卡片宽度防串触。
	for i in range(3,dots.size()):
		var c:Vector2=dots[i]
		if in_bottom_edge(p,c.x-size.x*0.5,c.x+size.x*0.5,c.y+size.y*0.5):return i
	return Hit.SPACE

func _preview(dt:float) -> void:
	if held<0 or held>=dots.size() or travelled>=PREVIEW_RADIUS or _previewed:return
	if held_seconds(dt)<PREVIEW_TIME:return
	var entry=data[tab*6+held]
	var line:=""
	var label:=""
	match page:
		"home":
			label=entry[1]
			match entry[0]:
				"roles":line=Conversations.GUIDE.browse
				"stories":line=Stories.GUIDE.browse
				"house":line=House.Story.GUIDE.start
				_:line=Lex.GUIDE[entry[3]]
		"words","shows":
			line=catalog[entry].name if page=="words" else catalog[entry].lessons[4].name
			label=line
		"stories":
			line=Stories.BOOKS[entry][2]
			label=Stories.BOOKS[entry][1]
		"roles":
			var scene:Array=Conversations.SCENES[entry]
			line=Conversations.line_key(scene,scene[5][0][1],false)
			label=scene[1]
		"play":
			line=g.word(entry)
			label=g.meaning(entry)
		_:return
	_previewed=true
	if muted() and g.hub.has_method("note"):g.hub.note(label)
	else:g.play([line])
	g.hub.spark(dots[held],g.GOLD)

func touch(kind:String,p:Vector2) -> void:
	# 在弹层选择继续玩后，新手势意味着上一次返回请求已取消。
	if kind=="down":_returning_from=""
	if page=="house":
		house.touch(kind,p)
		return
	if page=="acting":
		theatre.touch(kind,p)
		return
	if page=="lab":
		lab.touch(kind,p)
		return
	if page=="reading":
		reader.touch(kind,p)
		return
	if page=="order":
		if kind=="up" and (counter.origin.distance_to(BACK)<68)!=(p.distance_to(BACK)<68):
			cancel()
			return
		counter.touch(kind,p)
		return
	if kind=="down":
		cancel()
		start_timed(_hit(p),p)
		return
	if held<0:return
	travelled=maxf(travelled,origin.distance_to(p))
	finger=p
	if kind!="up":
		if held<dots.size() and _hit(p)!=held:_left_hit=true
		return
	# 低帧率下按下和抬手可能在同一帧，补一次真实时长检查。
	_preview(0)
	var preview:=_previewed
	var hit:=held
	var left:=_left_hit
	var end:=_hit(p)
	var drag:=origin-p
	cancel()
	if preview:return
	if data.size()>6 and hit<=Hit.SPACE and end not in [Hit.RETURN,Hit.ALT,Hit.HEADING] and absf(drag.x)>110 and absf(drag.x)>absf(drag.y):
		_flip(1 if drag.x>0 else -1)
		return
	if hit!=end or (hit<dots.size() and left):return
	match hit:
		Hit.RETURN:previous()
		Hit.ALT:
			if page in ["roles","shows"]:
				g.hub.fx("book")
				_switch("roles" if page=="shows" else "shows",tab)
			else:open_lab()
		Hit.PREV:_flip(-1)
		Hit.NEXT:_flip(1)
		Hit.HEADING:g.play(last)
		_:if hit<dots.size():_choose(hit)

func _flip(direction:int) -> void:
	g.hub.fx("book")
	_switch(page,posmod(tab+direction,ceili(data.size()/6.0)))

func tick(dt:float) -> void:
	if page=="house":
		house.tick(dt)
		return
	if page=="acting":
		theatre.tick(dt)
		return
	if page=="lab":
		lab.tick(dt)
		return
	if page=="order":
		counter.tick(dt)
		return
	if page=="reading":
		reader.tick(dt)
		return
	_preview(dt)
	memo_time+=dt

func paint() -> void:
	if page=="house":
		house.paint()
		return
	if page=="acting":
		theatre.paint()
		return
	if page=="lab":
		lab.paint()
		return
	if page=="order":
		counter.paint()
		return
	if page=="reading":
		reader.paint()
		return
	var heading:Color=g.JADE if page=="play" else g.OCEAN
	g.bubble(title,TITLE,600,80,heading,39)
	if page=="home":
		_menu()
		return
	g.pill(g.rect(BACK,Vector2(147,77)),"换节目" if page!="play" else "换主题",g.JADE,30)
	if page in ["words","play"]:g.pill(g.rect(LAB,Vector2(199,77)),"声音小屋",g.GRAPE,31)
	if page in ["roles","shows"]:g.pill(g.rect(LAB,Vector2(199,77)),"演生活剧" if page=="shows" else "听短对话",g.GRAPE,31)
	if data.size()>6:
		_arrow(LEFT,-1)
		_arrow(RIGHT,1)
		var pages:=ceili(data.size()/6.0)
		for i in pages:
			var mark:=place(i,pages,673,31)
			g.draw_circle(mark,11 if i==tab else 8,g.GOLD if i==tab else Color.WHITE,true,-1,true)
	for i in dots.size():
		var pos:Vector2=dots[i]
		var row=data[tab*6+i]
		var key:=""
		var caption:=""
		if page=="stories":
			var book:Array=Stories.BOOKS[row]
			key="thanks" if book[3]=="heart" else book[3]
			caption=book[1]
		elif page=="roles":
			var scene:Array=Conversations.SCENES[row]
			key=scene[3]
			caption=scene[1]
		elif page in ["words","shows"]:
			var item:Dictionary=catalog[row]
			key=item.lessons[0].targets[0]
			if item.id=="hello":key="bunny"
			elif item.id=="feelings":key="happy"
			elif item.id=="beach":key="shell"
			elif item.id=="travel":key="plane"
			elif item.id=="garden":key="butterfly"
			caption=item.name
		else:
			key=row
			caption=g.word(key)
			if key.length()==1:caption=key+"   "+key.to_lower()
			elif chosen==key and page=="play":caption=g.meaning(key)
		var current:=chosen==key
		var tone:Color=COLORS[i%4]
		g.plate(g.rect(pos,Vector2(239,193)),Color("fff7dc"),40,7,g.GOLD if current else Color.WHITE,6 if current else 4)
		var h:float=17*sin(clampf(memo_time*2.3,0,1)*PI) if current and g.motion else 0
		g.thing(g.example(key),pos-Vector2(0,26+h),124)
		g.pill(g.rect(pos+Vector2(0,61),Vector2(221,59)),caption,tone,30)
		if page=="stories":
			var mark:String=Stories.BOOKS[row][0]
			if g.notebook.bookmarks.has(mark):
				g.pill(g.rect(pos+Vector2(76,-63),Vector2(72,43)),str(int(g.notebook.bookmarks[mark])+1)+"/6",g.OCEAN,22)
		if current or (page=="roles" and g.notebook.plays.has(Conversations.SCENES[row][0])):
			g.star(pos+Vector2(86,-75),20,g.GOLD)
		if page=="shows" and i==0 and tab==0 and g.time<2:g.cue_hand(pos+Vector2(92,24))

func _menu() -> void:
	for i in dots.size():
		var p:Vector2=dots[i]
		var tone:Color=COLORS[i]
		var h:float=sin(g.clock*2.7+i*1.4)*7 if g.motion else 0.0
		g.shadow(p+Vector2(0,96),234)
		g.plate(g.rect(p,Vector2(276,194)),tone.lightened(0.72),53,8,Color.WHITE,5)
		g.draw_circle(p+Vector2.UP*29,64,Color("fffbeb"),true,-1,true)
		g.thing(data[i][2],p-Vector2(0,29+h),120)
		g.pill(g.rect(p+Vector2(0,61),Vector2(230,60)),data[i][1],tone,31)
		g.star(p+Vector2(97,-65),16,Color("ffd86b"))

func _arrow(p:Vector2,sign_x:int) -> void:
	g.bead(p,48,g.JADE)
	g.draw_polyline(PackedVector2Array([p+Vector2(-10*sign_x,-16),p+Vector2(sign_x*11,0),
		p+Vector2(-10*sign_x,17)]),Color.WHITE,10,true)
