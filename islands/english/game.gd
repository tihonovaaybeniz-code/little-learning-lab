extends "res://common/surface.gd"
## 英语小镇的听觉导演。先让孩子听；试错、重播与提示均保留操作权，不靠倒计时或按住麦克风过关。
const Lex:=preload("res://english/lexicon.gd")
const Glossary:=preload("res://english/glossary.gd")
const Sounds:=preload("res://english/sounds.gd")
const SoundObjects:=preload("res://english/sound_objects.gd")
const Props:=preload("res://english/props.gd")
const Notebook:=preload("res://english/notebook.gd")
const ContextMemory:=preload("res://english/context_memory.gd")
const RoundRecord:=preload("res://english/round_record.gd")
const Explore:=preload("res://english/explore.gd")
const Shop:=preload("res://english/shop.gd")
const Drama:=preload("res://english/drama.gd")
const Playroom:=preload("res://english/playroom.gd")
const Lines:=preload("res://english/lines.gd")
const Radio:=preload("res://english/radio.gd")

const CORAL:=Color("f87065")
const OCEAN:=Color("238fba")
const JADE:=Color("19ac98")
const GOLD:=Color("ffb63f")
const GRAPE:=Color("9c74d6")
const SNOW:=Color("fffdf5")
const DARK:=Color("653931")
const PALETTE:={"red":"ec5047","yellow":"ffdc35","blue":"3987ef","green":"54b75e","pink":"ff95ba","purple":"9960e0"}
const NUMBERS:=["one","two","three","four","five"]
const LOCATIONS:=["in","on","under","next","up","down"]
# 复习列车防同图碰撞互斥组（覆盖克隆原图、太阳/晴天/早晨近义视觉及一/贝壳图形混淆）。
const REVIEW_CLASHES:=[
	["one","shell"],
	["hello","wave","bye"],
	["bye","moon"],
	["sun","sunny","morning"],
]
const REVIEW_FALLBACK_OBJECTS:=["cat","apple","milk","dog","ball","hat","car","fish"]
const VOICE_PROMPT_IDLE:=5.5
const GESTURE_DEMO_IDLE:=11.0
const INSTRUCTION:={
	"open":"打开惊喜，听一听","alpha":"点字母，找朋友","gesture":"和我一起做动作",
	"give":"送给点单的小伙伴","pack":"帮忙收好玩具","body":"点一点小熊的身体",
	"dress":"帮小兔穿衣服","mix":"听一听，涂一涂","show":"和朋友说英语",
	"pour":"按一按，倒饮料","count":"捡贝壳，再点小勾","train":"听一听，接乘客",
	"grow":"一起布置花园","weather":"听一听，换天空","ride":"开动交通工具",
	"place":"把球放到合适的位置","hide":"听一听，找一找","hunt":"移动放大镜找一找",
	"sound":"听首字母，接乘客","trace":"点亮字母小路","pair":"找到小写字母",
	"care":"照顾小熊","free":"选个喜欢的节目"
}
var hub
var notebook:=Notebook.new()
var story:=ContextMemory.new()
var storage:=""
var lesson_id:=""
var active
var radio
var roaming:=false
var topic:=""
var mode:=""
var words:Array=[]
var order:Array=[]
var focus:=""
var index:=0
var motion:=true
var clock:=0.0
var time:=0.0
var idle:=0.0
var misses:=0
var helped:=false
var shown:=false
# 久停或静音下的纯视觉无声动作示意状态；孩子一触屏即退，绝不二次语音催促。
var demo_active:=false
var demo_phase:=0.0
var _auto_voiced:=false
# 标记跟演/对话课是否已在题干播完后完成首次即时动作示范，避免触屏退场后抬手立刻闪回。
var _drama_ready:=false
# 薄弱词首次独立听懂（level 0 -> 1）时的专属金星庆祝状态；纯图形欢呼，不贴能力标签。
var reunion_celebration:=false
var reunion_word:=""
var reunion_pos:=Vector2.ZERO
var reunion_count:=0
var _guided_lesson_id:=""
var _guided_with_marks:=false
var locked:=false
var ended:=false
var rewards:=0.0
var duration:=0.0
var wrong_time:=0.0
var wrong_at:=Vector2.ZERO
var held_input:=false
var reward_pending:=false
var reply:=[]
var last_english:=""
var rng:=RandomNumberGenerator.new()
var _rounds:RoundRecord
var _unfinished:=""
var _in_queue:=false
# 听辨题和回忆列车共用题干记录。旧主控和独立活动保留 -1。
var _voice_epoch:=-1
var _silent_prompt:=false

func setup(host,lesson:Dictionary) -> void:
	hub=host
	_rounds=null
	motion=bool(hub.motion)
	rng.randomize()
	storage=lesson.get("storage","")
	if not storage.is_empty():
		notebook.filename=storage.path_join("listening.json")
		story.filename=storage.path_join("island_story.json")
	elif notebook.filename.is_empty():
		story.filename=""
	elif story.filename=="user://english/island_story.json":
		story.filename=notebook.filename.get_base_dir().path_join("island_story.json")
	notebook.open()
	story.open()
	_guided_lesson_id=""
	_guided_with_marks=false
	reunion_count=0
	roaming=lesson.id=="free"
	if roaming:
		radio=Radio.new(self)
		open_radio()
	else:
		start_lesson(lesson)

func restored_at() -> int:
	return _rounds.at if _rounds!=null else 0

func _is_ladder_lesson(lesson:Dictionary) -> bool:
	if roaming:return false
	var id:String=str(lesson.get("id",""))
	return id.ends_with("_03") or id.ends_with("_04") or id.ends_with("_06")

func start_lesson(lesson:Dictionary) -> void:
	var was_ended:=ended
	lesson_id=str(lesson.get("id",""))
	topic=lesson.topic
	mode=lesson.mode
	words=lesson.targets.duplicate()
	order=words.duplicate()
	var shuffled:=false
	if mode=="show":
		order.clear()
		for line in Lex.SCENES[topic]:order.append(line[0])
	elif mode=="count" and words.size()==5:
		# 前两次捡贝壳先按次序积累经验。最后一关再让孩子独立听数量，不必总从一枚开始。
		shuffled=true
	elif mode not in ["open","alpha","gesture","trace","count"] and not roaming:
		shuffled=true
	if not roaming and (lesson.has("resume") or hub.has_method("remember_round")):
		_rounds=RoundRecord.new(lesson,order,shuffled)
	index=restored_at()
	if index>0:order=_rounds.order
	elif shuffled:
		shuffle(order)
		# 无 resume 书签的同岛第 3/4/6 课综合应用课：熟词破冰首题 + 薄弱词入第 2~3 题黄金窗口。
		# 同局未完课连续重抽时退回标准随机洗牌，兼顾重抽可达性与破冰体验。
		var allow_ladder:bool=was_ended or lesson_id!=_guided_lesson_id or not _guided_with_marks
		if not roaming and _is_ladder_lesson(lesson) and allow_ladder and not notebook.marks.is_empty():
			order=story.arrange_lesson(topic,order,notebook.marks)
			_guided_with_marks=true
		elif lesson_id!=_guided_lesson_id or was_ended:
			_guided_with_marks=false
	elif lesson_id!=_guided_lesson_id or was_ended:
		_guided_with_marks=false
	_guided_lesson_id=lesson_id
	match mode:
		"open","alpha","hide","hunt":active=Explore.new(self)
		"gesture","show":active=Drama.new(self)
		"body","count","place":active=Playroom.new(self)
		"trace":active=Lines.new(self)
		_:active=Shop.new(self)
	# 直接还原累计物件，不通过答题或重放历史题目推进关卡。
	if index>0:
		if mode=="hunt":active.visible=_rounds.board
		elif active is Shop:active.done=order.slice(0,index)
	ended=false
	_start_step(true)

func open_radio() -> void:
	if active!=null:active.cancel()
	notebook.save()
	topic="radio"
	mode="free"
	index=0
	active=radio
	focus=""
	_reset_step()
	active.begin()

func _reset_step() -> void:
	last_english=""
	_unfinished=""
	_in_queue=false
	_voice_epoch=-1
	_silent_prompt=false
	misses=0
	locked=false
	idle=0
	time=0
	shown=false
	helped=false
	demo_active=false
	demo_phase=0.0
	_auto_voiced=false
	_drama_ready=false
	reunion_celebration=false
	reunion_word=""
	reunion_pos=Vector2.ZERO
	held_input=false
	wrong_time=0
	rewards=0
	reply.clear()

func _start_step(entering:bool=false) -> void:
	_reset_step()
	focus=order[index]
	active.begin()
	hub.prompt(INSTRUCTION[mode],index+1,order.size())
	var lines:Array=active.cue()
	# 看形配对与听字母共用词条：静音时保留看形挑战不抢先亮提示；
	# 有声时同样记录目标字母音，未播完就秒拖/秒点可过关但只记接触，不拔高听辨熟悉度。
	if (not roaming or mode=="train") and mode not in ["open","alpha","gesture","show","trace"]:
		_unfinished=lines[0]
		if hub.has_method("voice_enabled") and hub.has_method("voice_epoch"):
			_voice_epoch=hub.voice_epoch()
	if index==0 or entering:
		# 同一岛还有送礼手势课。只有练习见面问候时才邀请孩子打招呼。
		var guide:String="welcome" if mode=="gesture" and topic=="hello" and "hello" in words else mode
		lines.push_front(Lex.GUIDE[guide])
	play(lines)
	_sync_voice()
	# 静音进入跟演/对话课无须等待语音结束，开题即可见无声动作示意（两类恒为 exposure=true，不改熟练度）。
	if mode in ["gesture","show"] and _voice_muted() and not held_input:
		_drama_ready=true
		demo_active=true
		demo_phase=0.0

func _sync_voice(replay:bool=true) -> void:
	if roaming and radio!=null:
		radio.sync_voice(replay)
		if mode!="train":return
	if _voice_epoch<0 or locked:return
	var enabled:bool=hub.voice_enabled()
	var epoch:int=hub.voice_epoch()
	if epoch!=_voice_epoch:
		# 弹层内关再开也会清掉原队列。只重播当前题干，不重排选项或重复中文引导。
		_voice_epoch=epoch
		_in_queue=false
		if enabled:
			idle=0
			demo_active=false
			demo_phase=0.0
			var lines:Array=active.cue()
			_unfinished=lines[0]
			if replay:play(lines)
	if enabled and (not _in_queue or hub.speaking()):return
	_in_queue=false
	if enabled and hub.has_method("current_voice") and hub.current_voice()==_unfinished:
		_unfinished=""
		return
	# 静音或队列中断时：听辨题直接启用图示与无声引路；看形配对不抢先亮提示，但同样只记接触不升听辨等级。
	var was_silent:=_silent_prompt
	_silent_prompt=true
	if mode=="pair":return
	shown=true
	if not was_silent and not held_input:
		demo_active=true
		demo_phase=0.0

func _voice_muted() -> bool:
	return hub!=null and hub.has_method("voice_enabled") and not hub.voice_enabled()

func _incomplete_prompt() -> String:
	# 未提供语音开关的旧主控沿用原来的队列约定。
	if _voice_epoch<0 and _in_queue and not hub.speaking():return ""
	return _unfinished

func play(lines:Array) -> void:
	var trimmed:=[]
	last_english=""
	for text in lines:
		if not str(text).is_empty() and (trimmed.is_empty() or trimmed[-1]!=text):
			trimmed.append(text)
			if Glossary.is_english(text):last_english=text
	# 例如先捡起贝壳会打断原题干。数贝壳的单词播完，不代表题干已经播完。
	if not _unfinished.is_empty() and not trimmed.is_empty():
		_unfinished=_incomplete_prompt()
		_in_queue=not _unfinished.is_empty() and _unfinished in trimmed
	if trimmed.size()>1:hub.sequence(trimmed)
	elif trimmed.size()==1:hub.say(trimmed[0])

func echo_line() -> Dictionary:
	if mode=="free" and radio.page=="house" and radio.house!=null:return radio.house.echo_line()
	if mode in ["open","alpha"] and not locked:return Glossary.echo(active.box_echo())
	# 优先重播孩子耳朵里正在听的这一句，中文版引导尚未结束时回退到本轮英文目标。
	var current:={}
	if hub!=null and hub.has_method("current_voice"):
		current=Glossary.echo(hub.current_voice())
	if current.is_empty():current=Glossary.echo(last_english)
	# 演出结束后播放中文邀请时，也能随时复听朋友的最后一句。
	if current.is_empty() and mode=="free" and radio.page=="acting":
		current=Glossary.echo(radio.theatre.spoken.key)
	# 同一录音在不同故事里可以有不同含义，如橙色的风筝线和水果摊上的橙子。
	if not current.is_empty() and mode=="free":radio.localize(current)
	return current

func hint() -> void:
	if active==null or ended:return
	if reward_pending:
		_collect_star()
		return
	_sync_voice(false)
	if mode=="free":
		play(active.cue())
		return
	if locked:
		play(reply if not reply.is_empty() else [word(focus)])
		rewards=0
		return
	helped=true
	shown=true
	idle=0
	if not roaming and not _voice_muted() and mode not in ["open","alpha","gesture","show","trace"]:
		story.mark_struggled(topic,focus)
	# 无论有声还是静音，孩子主动点题干或顶栏求助时都立刻给出纯视觉动作示意，一触屏即退。
	demo_active=true
	demo_phase=0.0
	play(active.cue())

func touch(kind:String,p:Vector2) -> void:
	if active==null or ended:return
	if reward_pending:
		if kind=="up":_collect_star()
		return
	if kind=="cancel":
		held_input=false
		demo_active=false
		demo_phase=0.0
		idle=0
		active.cancel()
		return
	if locked:return
	if kind=="down":
		held_input=true
		idle=0
		demo_active=false
		demo_phase=0.0
	elif not held_input:
		return
	if kind=="up":held_input=false
	# 松手可能立刻触发数数，先确认按住期间原题干是否刚好播完。
	if kind!="move":_sync_voice()
	active.touch(kind,p)

func tick(dt:float) -> void:
	if ended or active==null or reward_pending:return
	motion=bool(hub.motion)
	if motion:
		clock+=dt
		if demo_active and not locked and not held_input:demo_phase+=dt
	time+=dt
	wrong_time=maxf(wrong_time-dt,0.0)
	_sync_voice()
	active.tick(dt)
	if mode=="free":return
	if locked:
		rewards+=dt
		# 给短音节留出收尾时间，离线无声时亦能自然前进。
		if rewards>=duration and (not hub.speaking() or rewards>=maxf(6.0,duration+3.0)):
			index+=1
			if index<order.size():
				_start_step()
			elif roaming:
				open_radio()
			else:
				# 在最后一题保留正确反馈。存档失败时，孩子无需重新做题。
				index=order.size()-1
				finish_solved()
		return
	var waiting:bool=active.has_method("is_waiting") and active.is_waiting()
	if not held_input and not hub.speaking() and not waiting:
		# 跟演与对话课在题干播完进入等待操作时立刻出无声动作示意；不改 shown，保留 5.5s 最多一次语音节律。
		if mode in ["gesture","show"] and not _drama_ready:
			_drama_ready=true
			demo_active=true
			demo_phase=0.0
		idle+=dt
		if _voice_muted():
			# 静音时不播音；停手后直接给出纯视觉无声动作示意，并如实置 shown=true。
			if idle>=VOICE_PROMPT_IDLE and not demo_active:
				shown=true
				demo_active=true
				demo_phase=0.0
		else:
			# 保持 5.5s 最多一次语音提示；继续停手至 11.0s 仅出无声手势，绝不二次语音催促。
			if idle>=VOICE_PROMPT_IDLE and not shown and not _auto_voiced:
				shown=true
				_auto_voiced=true
				if not roaming and mode not in ["open","alpha","gesture","show","trace"]:
					story.mark_struggled(topic,focus)
				play(active.cue())
			if not hub.speaking() and idle>=GESTURE_DEMO_IDLE and not demo_active:
				shown=true
				demo_active=true
				demo_phase=0.0

func assist() -> bool:
	return shown or helped or misses>0

func accept(pos:Vector2,lines:Array=[],delay:float=1.25) -> void:
	if locked or ended or mode=="free":return
	_sync_voice(false)
	locked=true
	duration=delay
	rewards=0
	held_input=false
	demo_active=false
	demo_phase=0.0
	wrong_time=0
	var unfinished:=_incomplete_prompt()
	_unfinished=""
	_in_queue=false
	# 抢先答对可以继续玩，但还不能判断孩子独立听懂了。已有的求助与误选仍按原规则记录。
	var exposure:=_silent_prompt or mode in ["open","gesture","alpha","trace","show"] or (not unfinished.is_empty() and not assist())
	var had_mark:bool=notebook.marks.has(focus)
	var prev_level:int=int(notebook.marks[focus][0]) if had_mark else -1
	var was_struggled:bool=story.has_struggled(topic,focus)
	notebook.remember(focus,assist(),exposure)
	var next_level:int=int(notebook.marks.get(focus,[0,0])[0])
	if not roaming:
		if not exposure and assist():
			story.mark_struggled(topic,focus)
		elif not exposure and not assist():
			story.clear_struggled(topic,focus)
			# 仅当真实卡壳过（was_struggled）的薄弱词独立听懂由 0 升至 1 时才触发专属突破金星，避免首见词题题炸礼花。
			if had_mark and was_struggled and prev_level==0 and next_level==1:
				reunion_celebration=true
				reunion_word=focus
				reunion_pos=Vector2(clampf(pos.x,120.0,1160.0),clampf(pos.y,180.0,620.0))
				reunion_count+=1
		if mode!="show":
			story.remember_keepsake(topic,focus)
	# 判对即锁定下一题，欢呼期间退出也不会重做。末题只走原有领奖流程。
	if _rounds!=null and index+1<order.size() and hub.has_method("remember_round"):
		var key:=_rounds.key(index+1,order,active.visible if mode=="hunt" else [])
		if not key.is_empty():hub.remember_round(index+1,order.size(),key)
	hub.spark(pos,GOLD)
	if reunion_celebration and motion:
		hub.spark(reunion_pos+Vector2(-74.0,-44.0),Color("ffe566"))
		hub.spark(reunion_pos+Vector2(74.0,-44.0),Color("ffe566"))
	hub.cheer()
	# 同一步只放一声，优先让孩子听见当前物件的动作。
	var effect:String={"mix":"mix","pack":"tidy","dress":"cloth","pour":"pour"}.get(mode,"yes")
	hub.fx(effect)
	hub.prompt(INSTRUCTION[mode],index+1,order.size())
	# 用这道题实际播放的指令补齐中断的开头，保留原有成功回应，字母等相同的开头只念一次。
	reply=lines.duplicate()
	if not unfinished.is_empty() and (reply.is_empty() or reply[0]!=unfinished):
		reply.push_front(unfinished)
	play(reply)

func nudge(pos:Vector2,incorrect:String="") -> void:
	if locked or wrong_time>0:return
	misses+=1
	shown=true
	if not roaming and not _voice_muted() and mode not in ["open","alpha","gesture","show","trace"]:
		story.mark_struggled(topic,focus)
	# 首错仅轻柔纠音与光圈保留自主改选；连续误选两次及以上立即给出无声动作示意。
	demo_active=misses>=2
	demo_phase=0.0
	idle=0
	wrong_at=pos
	wrong_time=0.58
	hub.fx("soft")
	var cues:Array=active.cue()
	if not incorrect.is_empty() and incorrect!=focus:
		cues.push_front(word(example(incorrect)) if mode=="sound" else word(incorrect))
		cues.insert(1,Lex.GUIDE.again)
	else:cues.push_front(Lex.GUIDE.again)
	play(cues)

func shuffle(items:Array) -> void:
	for i in range(items.size()-1,0,-1):
		var b:=rng.randi_range(0,i)
		var tmp=items[b]
		items[b]=items[i]
		items[i]=tmp

func _review_group(token:String) -> String:
	if token.length()==1:return "letter"
	if PALETTE.has(token):return "color"
	if token in NUMBERS:return "number"
	if token in LOCATIONS:return "location"
	return "object"

func _review_clash(a:String,b:String) -> bool:
	for group in REVIEW_CLASHES:
		if a in group and b in group:return true
	return false

func _review_fallback(group:String) -> Array:
	var fallback:Array=[]
	match group:
		"letter":
			for i in Lex.ABC.length():fallback.append(Lex.ABC[i])
		"color":fallback=PALETTE.keys()
		"number":fallback=NUMBERS.duplicate()
		"location":fallback=LOCATIONS.duplicate()
		_:fallback=REVIEW_FALLBACK_OBJECTS.duplicate()
	fallback.erase(focus)
	shuffle(fallback)
	return fallback

func alternatives(source:Array,total:int=3) -> Array:
	if topic=="review":
		var group:=_review_group(focus)
		var pool:=[]
		for token in source:
			if token==focus or token in pool:continue
			if _review_group(token)==group:pool.append(token)
		shuffle(pool)
		# 同形态候选为空或不足时，从同视觉大类保底池补齐，杜绝跨形态唯一类盲选与空池缺项。
		pool.append_array(_review_fallback(group))
		var result:=[focus]
		for token in pool:
			if result.size()>=total:break
			if token in result:continue
			var clash:=false
			for chosen in result:
				if _review_clash(token,chosen):
					clash=true
					break
			if not clash:result.append(token)
		shuffle(result)
		return result
	var pool:=source.duplicate()
	pool.erase(focus)
	shuffle(pool)
	var result:=[focus]
	for token in pool:
		if result.size()>=total:break
		if token not in result:result.append(token)
	shuffle(result)
	return result

func _collect_star() -> void:
	if try_preserve():
		finish_return()
		return
	hub.prompt("做到了！点一下，收好你的星星")
	hub.cannot_store()

func try_preserve() -> bool:
	if radio!=null:return radio.try_preserve()
	var saved:bool=notebook.save() or notebook.read_only
	# 辅助情境记忆文件尽力落盘，写入异常时绝不阻塞主课星星与既有听词本保存。
	if not story.read_only:story.save()
	return saved

func abandon_changes() -> void:
	if radio!=null:radio.abandon_changes()
	else:
		notebook.abandon_changes()
		story.abandon_changes()

func finish_return() -> void:
	if reward_pending:
		reward_pending=false
		index=order.size()
		ended=true
		hub.win()
	elif radio!=null:radio.finish_return()

func suspend() -> void:
	if roaming and radio!=null:radio.suspend_voice()
	if active!=null:active.cancel()
	held_input=false
	demo_active=false
	demo_phase=0.0
	try_preserve()

func leave() -> void:
	suspend()
	if radio!=null and radio.house!=null:radio.house.leave()
	ended=true

func finish_solved() -> bool:
	# 末词正确时，返回和自动领奖走同一条听词记录保存流程。电台练习不计星。
	if ended or roaming or mode=="free":return false
	if not reward_pending and not (locked and index==order.size()-1):return false
	reward_pending=true
	_collect_star()
	return true

func back() -> bool:
	if finish_solved():return true
	if roaming and mode!="free":
		open_radio()
		return true
	if mode=="free":return radio.previous()
	return false

# 返回当前真实任务对应的无声动作示意规格（供绘制与无渲染核验共用，不代孩子作答）。
func task_demo() -> Dictionary:
	if active==null or ended or locked or mode=="free":return {}
	var spec:Dictionary={}
	if mode=="trace":spec=_trace_demo_spec()
	elif active.has_method("demo_spec"):spec=active.demo_spec()
	if spec.is_empty():return {}
	var out:=spec.duplicate(true)
	out["mode"]=mode
	out["motion"]=motion
	out["style"]="hand" if motion else "arrow"
	if not out.has("target"):out["target"]=focus
	return out

func quiet_demo() -> Dictionary:
	if not demo_active or held_input or locked or ended or mode=="free":return {}
	var spec:=task_demo()
	if spec.is_empty():return {}
	spec["active"]=true
	return spec

func _trace_demo_spec() -> Dictionary:
	if active==null:return {}
	var paths:Array=active.paths
	var lit:Array=active.lit
	for i in paths.size():
		var row:Array=lit[i]
		var start_idx:=-1
		for j in row.size():
			if not row[j]:
				start_idx=j
				break
		if start_idx<0:continue
		var stroke:PackedVector2Array=paths[i]
		var pts:=PackedVector2Array()
		var end_idx:=mini(stroke.size()-1,start_idx+8)
		for k in range(start_idx,end_idx+1):
			pts.append(stroke[k])
			if k>start_idx and row[k]:break
		if pts.size()>=2 and pts[0].distance_to(pts[-1])>=18.0:
			return {"kind":"trace","action":"trace_stroke","from":pts[0],"to":pts[-1],"points":pts,"target":focus}
		var tip:Vector2=stroke[start_idx]
		return {"kind":"tap","action":"trace_stroke","from":tip+Vector2(68,52),"to":tip,"target":focus}
	return {}

func island_keepsakes(limit:int=3,exclude:Array=[]) -> Array:
	if roaming or story==null:return []
	return story.stage_items(topic,limit,exclude)

func reunion_banner() -> Dictionary:
	if not reunion_celebration or not locked or ended or mode=="free":return {}
	return {"active":true,"word":reunion_word,"center":reunion_pos,"motion":motion}

func _draw_reunion_celebration() -> void:
	var c:=reunion_pos
	var p:float=fraction(0.85) if motion else 1.0
	var outer:float=lerpf(42.0,96.0,p)
	var inner:float=lerpf(28.0,66.0,p)
	var alpha:float=clampf(1.15-p*0.45,0.45,0.92) if motion else 0.78
	draw_arc(c,outer,0,TAU,48,Color(1.0,0.97,0.84,alpha),7.0,true)
	draw_arc(c,outer,0,TAU,48,Color(GOLD,alpha),3.8,true)
	draw_arc(c,inner,0,TAU,40,Color(1.0,0.94,0.62,alpha*0.85),4.0,true)
	var spin:float=clock*1.4 if motion else 0.0
	for i in 5:
		var ang:float=-PI*0.5+spin+i*TAU/5.0
		var sp:=c+Vector2.from_angle(ang)*outer
		star(sp,16.0+(3.0*pulse() if motion else 0.0),Color("fff8cc"))
		star(sp,12.0+(2.0*pulse() if motion else 0.0),GOLD)

func _draw() -> void:
	if active==null:return
	active.paint()
	if reunion_celebration and locked and mode!="free":
		_draw_reunion_celebration()
	if demo_active and not locked and not held_input and mode!="free":
		_draw_quiet_demo()
	if wrong_time>0 and motion:
		draw_arc(wrong_at,28+(1-wrong_time/0.58)*42,0,TAU,36,Color(GOLD,wrong_time*1.5),4,true)

func word(key:String) -> String:
	return key if key.length()==1 else Sounds.word(key)

func meaning(key:String) -> String:
	if Sounds.EXTRA.has(key):return Sounds.EXTRA[key][1]
	return "字母 "+key if key.length()==1 else Lex.WORDS[key][1]

func example(key:String) -> String:
	return Lex.LETTERS[Lex.ABC.find(key)] if key.length()==1 else key

func sentence(key:String) -> String:
	if Sounds.EXTRA.has(key):return Sounds.PAIRS[Sounds.page_for(key)][2]
	return key if key.length()==1 else Lex.WORDS[key][3]

func pulse(speed:float=3.6) -> float:
	return sin(clock*speed)*0.5+0.5 if motion else 0.5

func fraction(seconds:float=0.55) -> float:
	return clampf(rewards/seconds,0.0,1.0)

func bounce() -> float:
	return sin(fraction()*PI) if motion else 0.0

func rect(center:Vector2,size:Vector2) -> Rect2:
	return Rect2(center-size*0.5,size)

func oval(center:Vector2,radii:Vector2,color:Color) -> void:
	# 以长轴的实际半径细分，避免把一像素小圆的锯齿、抗锯齿外沿放大到整片沙滩。
	var r:=maxf(radii.x,radii.y)
	if r<=0:return
	draw_set_transform(center,0,radii/r)
	draw_circle(Vector2.ZERO,r,color,true,-1.0,true)
	draw_set_transform(Vector2.ZERO)

func shadow(center:Vector2,size:float) -> void:
	oval(center,Vector2(size*0.45,size*0.075),Color("68364227"))
	oval(center+Vector2.DOWN*size*0.012,Vector2(size*0.32,size*0.052),Color("65332f20"))

func thing(key:String,c:Vector2,size:float) -> void:
	if size<=0 or key.is_empty():return
	if key.length()==1:
		plate(rect(c,Vector2.ONE*(size*0.86)),SNOW,size*0.2,5,GOLD,3)
		label(key,c,int(size*0.7),OCEAN,size*0.77)
	elif key in NUMBERS:
		var n:int=NUMBERS.find(key)+1
		for i in n:
			var bottom:=i>=3
			var total:=n-3 if bottom else mini(3,n)
			var dx:float=(float(i%3)-(total-1)*0.5)*size*0.305
			var dy:float=(0.16 if bottom else -0.16)*size if n>3 else 0.0
			thing("shell",c+Vector2(dx,dy),size*(0.31 if n>=3 else 0.45))
	elif key in LOCATIONS:
		_location_art(key,c,size)
	elif PALETTE.has(key):
		bead(c,size*0.39,Color(PALETTE[key]))
	elif key in SoundObjects.SPECIAL:
		SoundObjects.draw(self,key,c,size)
	elif key in ["socks","shoes"]:
		# 词汇卡用复数，展示一双。试衣间再分别套到兔子的左右脚。
		for side in [-1,1]:shoe(key,c+Vector2(side*0.19,side*0.10)*size,size*0.64)
	elif key=="fruit":
		thing("basket",c+Vector2.DOWN*size*0.08,size)
		for j in 3:thing(["apple","banana","pear"][j],c+Vector2((j-1)*0.23,-0.15)*size,size*0.38)
	elif key=="table":
		var width:=size*0.84
		for side in [-1,1]:
			plate(rect(c+Vector2(side*width*0.34,size*0.09),Vector2(width*0.12,size*0.54)),Color("c4763a"),size*0.06,2,Color.WHITE,1)
		plate(rect(c-Vector2.DOWN*size*0.14,Vector2(width,size*0.29)),Color("f9b864"),size*0.12,4,Color.WHITE,2)
	elif key=="bye":
		Props.draw_bye(self,c,size,clock if motion else 0.0)
	elif Props.has_prop(key):
		Props.draw(self,key,c,size,clock)
	else:
		pic("res://english/icons/"+key+".png",rect(c,Vector2.ONE*size))

func shoe(key:String,c:Vector2,size:float) -> void:
	Props.draw(self,key,c,size,clock)

func _location_art(key:String,c:Vector2,size:float) -> void:
	var offset:Vector2={"in":Vector2(0,-0.08),"on":Vector2(0,-0.27),"under":Vector2(0,0.29),
		"next":Vector2(0.31,0),"up":Vector2(0,-0.27),"down":Vector2(0,0.27)}[key]
	var shifted:=c+Vector2(-0.14 if key=="next" else 0.0,0)*size
	thing("box" if key=="in" else "crate",shifted,size*0.55)
	if key in ["up","down"]:
		var arrow:=c+Vector2(0.3,0)*size
		pic("res://english/icons/"+key+".png",rect(arrow,Vector2.ONE*size*0.32))
		offset.y*=0.6+0.5*pulse()
	thing("ball",c+offset*size,size*0.28)

func bead(c:Vector2,radius:float,color:Color) -> void:
	draw_circle(c+Vector2.DOWN*radius*0.06,radius,Color.WHITE,true,-1,true)
	draw_circle(c,radius*0.96,color.darkened(0.22),true,-1,true)
	draw_circle(c-Vector2.DOWN*radius*0.075,radius*0.88,color,true,-1,true)
	oval(c+Vector2(-0.27,-0.45)*radius,Vector2(0.25,0.13)*radius,Color(1,1,1,0.68))
	draw_circle(c+Vector2(-0.55,-0.15)*radius,0.07*radius,Color.WHITE,true,-1,true)

func halo(c:Vector2,radius:float) -> void:
	var r:=radius+4.0*pulse()
	draw_circle(c,r,Color("fff48b46"),true,-1,true)
	draw_arc(c,r,0,TAU,56,Color.WHITE,9,true)
	draw_arc(c,r,0,TAU,56,GOLD,5,true)
	for i in 3:
		star(c+Vector2.from_angle(clock*0.7+i*TAU/3)*r,10.0+3*pulse(),Color("ffe151"))

func cue_hand(c:Vector2) -> void:
	if mode=="trace" and demo_active:return
	var pos:=c+Vector2(10,8)*pulse()
	draw_circle(pos,29,Color("ffffffe6"),true,-1,true)
	pic("res://english/icons/point.png",rect(pos,Vector2.ONE*51))

func _draw_arrow(tip:Vector2,dir:Vector2,size:float=22.0) -> void:
	var u:=dir.normalized() if dir.length_squared()>0.001 else Vector2(-1,0)
	var n:=Vector2(-u.y,u.x)
	var base:=tip-u*size
	var pts:=PackedVector2Array([tip,base+n*size*0.62,base-n*size*0.62])
	draw_colored_polygon(pts,Color.WHITE)
	var inner:=PackedVector2Array([tip-u*3.0,base+u*2.5+n*size*0.42,base+u*2.5-n*size*0.42])
	draw_colored_polygon(inner,GOLD)
	draw_polyline(PackedVector2Array([pts[0],pts[1],pts[2],pts[0]]),Color.WHITE,3.0,true)

func _draw_quiet_hand(pos:Vector2) -> void:
	draw_circle(pos,33,Color("fff4b868"),true,-1,true)
	draw_circle(pos,28,Color("ffffffea"),true,-1,true)
	pic("res://english/icons/point.png",rect(pos,Vector2.ONE*50))

func _sample_polyline(pts:PackedVector2Array,t:float) -> Vector2:
	if pts.is_empty():return Vector2.ZERO
	if pts.size()==1:return pts[0]
	var total:=0.0
	for i in range(pts.size()-1):total+=pts[i].distance_to(pts[i+1])
	if total<=0.001:return pts[0]
	var target:=clampf(t,0.0,1.0)*total
	var acc:=0.0
	for i in range(pts.size()-1):
		var seg:=pts[i].distance_to(pts[i+1])
		if acc+seg>=target and seg>0.001:
			return pts[i].lerp(pts[i+1],(target-acc)/seg)
		acc+=seg
	return pts[-1]

func _draw_quiet_demo() -> void:
	var spec:=quiet_demo()
	if spec.is_empty():return
	var kind:String=spec.kind
	var start:Vector2=spec.from
	var finish:Vector2=spec.to
	var t:float=smoothstep(0.08,0.86,fposmod(demo_phase,1.75)/1.75) if motion else 1.0
	match kind:
		"drag","swipe":
			var lift:=26.0 if kind=="drag" else 0.0
			for i in 9:
				var u:=float(i)/8.0
				var p:=start.lerp(finish,u)+Vector2.UP*lift*sin(u*PI)
				draw_circle(p,7.0,Color("ffffffec"),true,-1,true)
				draw_circle(p,4.2,GOLD,true,-1,true)
			draw_arc(finish,34.0+(3.0*pulse() if motion else 0.0),0,TAU,40,Color("ffffffec"),6.0,true)
			draw_arc(finish,34.0+(3.0*pulse() if motion else 0.0),0,TAU,40,GOLD,3.5,true)
			if motion:
				var hand:=start.lerp(finish,t)+Vector2.UP*lift*sin(t*PI)
				_draw_quiet_hand(hand)
			else:
				var dir:=finish-(start.lerp(finish,0.78)+Vector2.UP*lift*sin(0.78*PI))
				_draw_arrow(finish-dir.normalized()*16.0,dir,24.0)
		"press":
			# 倒饮料原地按压饮料卡即可过关；不画飞向杯口的弧线或杯口箭头，避免诱导点杯口复听或半途拖丢。
			var outer:=36.0+(12.0*sin(t*PI) if motion else 6.0)
			var inner:=22.0+(5.0*sin(t*PI) if motion else 2.0)
			draw_arc(start,outer,0,TAU,40,Color("ffffffeb"),6.0,true)
			draw_arc(start,outer,0,TAU,40,GOLD,3.5,true)
			draw_arc(start,inner,0,TAU,32,Color("ffffffdc"),5.0,true)
			draw_arc(start,inner,0,TAU,32,GOLD,2.8,true)
			if motion:
				var press_offset:=Vector2(14,18).lerp(Vector2(4,6),sin(t*PI))
				_draw_quiet_hand(start+press_offset)
			else:
				var tail:=start+Vector2(82.0 if start.x<960.0 else -82.0,-64.0)
				var dir:=(start-tail).normalized()
				var tip:=start-dir*42.0
				draw_line(tail,tip-dir*14.0,Color.WHITE,9.0,true)
				draw_line(tail,tip-dir*14.0,GOLD,5.0,true)
				_draw_arrow(tip,dir,24.0)
		"tap":
			var ring:=34.0+(4.0*pulse() if motion else 2.0)
			draw_arc(finish,ring,0,TAU,40,Color("ffffffec"),6.0,true)
			draw_arc(finish,ring,0,TAU,40,GOLD,3.5,true)
			if motion:
				var tap_t:=sin(t*PI)
				_draw_quiet_hand(start.lerp(finish+Vector2(12,10),0.35+0.65*tap_t))
			else:
				var dir:=(finish-start).normalized()
				var tip:=finish-dir*28.0
				draw_line(start,tip-dir*14.0,Color.WHITE,9.0,true)
				draw_line(start,tip-dir*14.0,GOLD,5.0,true)
				_draw_arrow(tip,dir,24.0)
		"circle","trace":
			var pts:PackedVector2Array=spec.get("points",PackedVector2Array([start,finish]))
			if pts.size()>=2:
				for i in pts.size():
					if kind=="trace" and i%2==1 and i!=pts.size()-1:continue
					draw_circle(pts[i],6.8,Color("ffffffea"),true,-1,true)
					draw_circle(pts[i],4.0,GOLD,true,-1,true)
				if motion:
					_draw_quiet_hand(_sample_polyline(pts,t))
				else:
					var dir:Vector2=pts[-1]-pts[-2]
					_draw_arrow(pts[-1],dir,24.0)

func trail(start:Vector2,finish:Vector2) -> void:
	for i in 9:
		var t:=float(i)/9.0
		var p:=start.lerp(finish,t)+Vector2.UP*26*sin(t*PI)
		draw_circle(p,7,Color("ffffffec"),true,-1,true)
		draw_circle(p,4,GOLD,true,-1,true)
	if motion:
		cue_hand(start.lerp(finish,fmod(clock*0.65,1.0)))
	else:
		var dir:=finish-(start.lerp(finish,0.78)+Vector2.UP*26*sin(0.78*PI))
		_draw_arrow(finish-dir.normalized()*14.0,dir,22.0)

func bubble(text:String,center:Vector2,width:float=470,height:float=78,kind:Color=OCEAN,size:int=36) -> void:
	var r:=rect(center,Vector2(width,height))
	plate(r,SNOW,height*0.44,6,kind,3)
	label(text,center,size,ink,width-40)

func performer(kind:String,center:Vector2,size:float,speaking:bool=false) -> void:
	thing(kind,center,size)
	if speaking and motion:
		var mouth:=center+Vector2(0,0.01)*size
		oval(mouth,Vector2(0.040,0.017+0.016*pulse(18))*size,Color("752e44"))
		oval(mouth+Vector2.DOWN*size*0.009,Vector2(0.026,0.009)*size,Color("fe95a2"))
