extends "res://english/activity.gd"
## 日常对话不按对错计分。点选自己想说的句子后停在这一轮，给模仿和自愿复听留足时间。
const Dialogue:=preload("res://english/dialogue.gd")
const Town:=preload("res://english/conversations.gd")
const PlayStage:=preload("res://english/theatre_stage.gd")
const BACK:=Vector2(87,161)
const HELP:=Vector2(1191,161)
const UNDO:=Vector2(85,337)
const AGAIN:=Vector2(1192,337)
const CHOICES:=[Vector2(350,534),Vector2(931,534)]
const CHANGE:=Vector2(275,553)
const SAY:=Vector2(636,553)
const CONTINUE:=Vector2(1004,553)
const CAPTION:=Rect2(284,129,712,99)
const MOVIE:=Vector2(638,653)
const SUBTITLE:=Vector2(640,655)
var script_tree:=Dialogue.new()
var stage
var scene_id:=0
var selected:=-1
var phase:="ask"
var prior_phase:="ask"
var lines:=[]
var tape:=[]
var playhead:=0
var ended:=false
var elapsed:=0.0
var quiet:=0.0
var spoken:={}
var paused:=false
var guide_shown:=false
var demo_column:=-1
var listening:=false

func cancel() -> void:
	super.cancel()
	listening=false

func enter(scene:int) -> void:
	scene_id=scene
	script_tree.reset(scene_id)
	stage=PlayStage.new(g,script_tree.scene)
	_ask(true)

func _name() -> String:
	return "小兔" if script_tree.cast=="bunny" else "小熊"

func _ask(first:bool=false) -> void:
	cancel()
	selected=-1
	phase="ending" if script_tree.complete() else "ask"
	guide_shown=false
	demo_column=-1
	var intro:=[]
	if first:
		intro.append(Town.GUIDE["role_"+script_tree.cast])
		intro.append(Town.GUIDE[["easy","middle","hard"][floori(scene_id/6.0)]])
	if phase=="ending":
		g.notebook.plays[script_tree.scene[0]]=script_tree.route.duplicate()
		g.notebook.dirty=true
		g.notebook.save()
		g.hub.cheer()
		g.hub.spark(Vector2(641,315),g.GOLD)
	spoken=script_tree.line()
	intro.append(spoken.key)
	_play(intro)
	_title()

func _title() -> void:
	if phase=="film":
		g.hub.prompt("听听我们的对话")
		return
	var prefix:String=script_tree.scene[1]+" · "
	var turn:int=mini(script_tree.route.size()+1,script_tree.max_turns)
	g.hub.prompt(prefix+("谢谢你来演出" if phase=="ending" else "你演"+_name()),turn,script_tree.max_turns)

func _play(sequence:Array) -> void:
	elapsed=0
	quiet=0
	lines=sequence.duplicate()
	g.play(lines)

func _select(i:int) -> void:
	if phase!="ask" or i<0 or i>=script_tree.node().size()-3:return
	demo_column=-1
	phase="reply"
	guide_shown=false
	selected=i
	g.hub.spark(CHOICES[i],g.JADE)
	# 台词里真正发生付款、浇花和收纳时再给物件声音，其余回答保持轻声。
	var effect:="soft"
	match stage.topic:
		"market":
			if script_tree.route.size()==1:effect="coin"
			elif script_tree.route.size()==2:effect="basket"
		"garden":
			if script_tree.line(i).item=="water":effect="pour"
		"shop":
			if script_tree.route.size()==1:effect="cloth"
		"visit":
			if script_tree.route.is_empty():effect="door"
	g.hub.fx(effect)
	spoken=script_tree.line(selected)
	_play([spoken.key])
	_title()

func _continue() -> void:
	if phase=="reply" and selected>=0 and script_tree.select(selected):
		_ask()

func _undo() -> void:
	g.hub.fx("soft")
	if phase=="film":
		_end_movie()
	elif phase=="reply":
		_ask()
	elif script_tree.rewind():
		_ask()
	else:
		_play(cue())

func _film(saved:bool=false) -> void:
	if phase=="film":return
	demo_column=-1
	if saved:
		var last=Dialogue.new()
		if not last.restore(scene_id,g.notebook.plays.get(script_tree.scene[0],[])) or not last.complete():
			return
		tape=last.transcript()
	else:tape=script_tree.transcript()
	prior_phase=phase
	phase="film"
	paused=false
	ended=false
	_frame(0,true)
	_title()

func _frame(n:int,first:bool=false) -> void:
	playhead=clampi(n,0,tape.size()-1)
	spoken=tape[playhead]
	var keys:=[spoken.key]
	if first:keys.push_front(Town.GUIDE.film)
	_play(keys)

func _advance_movie() -> void:
	if playhead==tape.size()-1:ended=true
	else:_frame(playhead+1)

func resume_voice() -> void:
	if phase=="film" and (paused or ended):return
	if _demonstrating():_play([script_tree.line(demo_column).key])
	else:_play(cue())

func _end_movie() -> void:
	phase=prior_phase
	demo_column=-1
	paused=false
	ended=false
	spoken=script_tree.line(selected if phase=="reply" else -1)
	_play([spoken.key])
	_title()

func previous() -> bool:
	if phase=="film":_end_movie()
	else:g.radio.close_scene()
	return true

func cue() -> Array:
	# 重播角色提问时同步收起回答示范，避免旁白和气泡指向两个角色。
	demo_column=-1
	elapsed=0
	quiet=0
	return [spoken.key]

func _preview(dt:float) -> void:
	# 长按只试听。想回答时，再轻点一次或重新拖到舞台。
	if phase!="ask" or held not in [0,1] or travelled>=32 or listening:return
	if held_seconds(dt)<0.55:return
	listening=true
	demo_column=held
	_play([script_tree.line(held).key])
	g.hub.spark(CHOICES[held]+Vector2(-193,0),g.GOLD)

func tick(dt:float) -> void:
	elapsed+=dt
	# 开场要先交代角色和玩法。听完最后一句，再留出完整的思考时间。
	quiet=0.0 if held>=0 or g.hub.speaking() else quiet+dt
	if phase=="ask" and held in [0,1] and travelled<32.0:
		_preview(dt)
		return
	if phase=="film":
		# 按住下一句时先保留这一句，避免松手前自动换句，导致一次轻点跳过两句。
		if held>=0 or paused or ended or elapsed<1.68:return
		if g.hub.speaking() and elapsed<9.0:return
		_advance_movie()
		return
	if quiet<7.4 or guide_shown:return
	guide_shown=true
	if phase=="reply":
		_play([Town.GUIDE.turn,spoken.key])
	elif phase=="ending":
		_play([Town.GUIDE.finish])
	elif phase=="ask":
		# 第一声示范是邀请，不是标准答案。亮起两张卡，孩子仍可改选另一句。
		demo_column=0
		_play([script_tree.line(0).key])

func _on_stage(p:Vector2) -> bool:
	# 轻点舞台和拖放共用同一块区域，不能与下方的两张回答卡重叠。
	return g.rect(stage.M,Vector2(493,182)).has_point(p)

func _hit(p:Vector2) -> int:
	if p.distance_to(BACK)<68:return 10
	if p.distance_to(HELP)<67:return 11
	if p.distance_to(UNDO)<69:return 12
	if p.distance_to(AGAIN)<68:return 13
	if CAPTION.grow(7).has_point(p):return 14
	if p.distance_to(stage.LEFT)<99:return 15
	if p.distance_to(stage.RIGHT)<99:return 16
	if _on_stage(p):return 14
	if phase=="ask":
		for i in CHOICES.size():
			if g.rect(CHOICES[i],Vector2(547,168)).has_point(p):return i
		if script_tree.route.is_empty() and g.notebook.plays.has(script_tree.scene[0]) and g.rect(MOVIE,Vector2(328,78)).has_point(p):return 17
	else:
		if absf(p.y-SAY.y)<65:
			if absf(p.x-CHANGE.x)<138:return 2
			if absf(p.x-SAY.x)<156:return 3
			if absf(p.x-CONTINUE.x)<145:return 4
	return -1

func touch(kind:String,p:Vector2) -> void:
	if kind=="down":
		cancel()
		start_timed(_hit(p),p)
		return
	if held<0:return
	if kind=="move":
		# 只看离按下位置最远有多远，原地抖动不会累积成拖动。
		travelled=maxf(travelled,origin.distance_to(p))
		finger=p
		return
	if kind!="up":return
	travelled=maxf(travelled,origin.distance_to(p))
	_preview(0)
	var button:=held
	var drag:=button in [0,1] and _on_stage(p)
	var preview:=listening
	cancel()
	if preview:return
	if not drag and button!=_hit(p):return
	match button:
		0,1:_select(button)
		10:previous()
		11:
			g.notebook.bilingual=not g.notebook.bilingual
			g.notebook.dirty=true
			g.notebook.save()
			g.hub.fx("tap")
		12:_undo()
		13:
			if phase=="film":
				paused=false
				ended=false
				_frame(0)
			else:enter(scene_id)
		14:_play(cue())
		15,16:
			var who:="bunny" if button==15 else "bear"
			if phase=="ask" and who==script_tree.cast:
				demo_column=(demo_column+1)%2
				_play([script_tree.line(demo_column).key])
			elif phase=="reply" and who!=script_tree.cast:_continue()
			else:_play(cue())
		17:_film(true)
		2:
			if phase=="film":
				ended=false
				_frame(playhead-1)
			else:_undo()
		3:
			if phase=="ending":_film()
			elif phase=="film":
				if ended:
					ended=false
					paused=false
					_frame(0)
				elif paused:
					paused=false
					# “听完暂停”不截断当前句。仍在说就接着听，已播完才进下一句。
					if g.hub.speaking():return
					if not muted() and g.hub.has_method("current_voice") and g.hub.current_voice()!=spoken.key:
						_frame(playhead)
					else:_advance_movie()
				else:paused=true
			else:_play(cue())
		4:
			if phase=="reply":_continue()
			elif phase=="ending":g.radio.close_scene()
			elif phase=="film":
				if playhead==tape.size()-1:_end_movie()
				else:_frame(playhead+1)

func _chosen_items() -> Array:
	if phase=="film":
		var result:=[]
		for n in playhead+1:
			if tape[n].choice>=0:result.append(tape[n].item)
		return result
	var picked:=script_tree.items()
	if phase=="reply":picked.append(spoken.item)
	return picked

func paint() -> void:
	var shown:Dictionary=script_tree.line(demo_column) if _demonstrating() else spoken
	var speaker:String=shown.role
	var tone:Color=g.CORAL if speaker=="bunny" else g.OCEAN
	var snapshot:=_chosen_items()
	if _demonstrating():snapshot.append(shown.item)
	stage.paint(shown,snapshot,elapsed,phase)
	g.plate(CAPTION,g.SNOW,33,6,tone,4)
	var help:bool=g.notebook.bilingual
	g.label(shown.text,Vector2(640,162 if help else 176),35,g.ink,671)
	if help:g.label(shown.zh,Vector2(640,204),25,g.ink,671)
	var left:bool=speaker=="bunny"
	var px:=381.0 if left else 899.0
	var tail:=PackedVector2Array([Vector2(px-19,221),Vector2(px+19,221),Vector2(px-36 if left else px+36,245)])
	g.draw_colored_polygon(tail,g.SNOW)
	g.pill(g.rect(BACK,Vector2(123,72)),"选场" if phase!="film" else "返回",g.GRAPE,29)
	g.pill(g.rect(HELP,Vector2(125,72)),"中文",g.JADE if help else g.OCEAN,29)
	g.pill(g.rect(UNDO,Vector2(123,72)),"退一步" if phase!="film" else "结束",g.OCEAN,28)
	g.pill(g.rect(AGAIN,Vector2(125,72)),"从头",g.GRAPE,29)
	if phase=="ask":_answers()
	else:_controls()

func _answers() -> void:
	var help:bool=g.notebook.bilingual
	for i in 2:
		var item:=script_tree.line(i)
		var c:Vector2=CHOICES[i]
		var selected_now:bool=held==i or (i==demo_column and _demonstrating())
		var color:Color=g.JADE if i==0 else g.GRAPE
		g.plate(g.rect(c,Vector2(532,150)),Color("fff7e4"),39,8,g.GOLD if selected_now else color,6)
		g.bead(c+Vector2(-192,0),54,color.lightened(0.75))
		g.thing(item.item,c+Vector2(-192,0),92)
		g.label(item.text,c+Vector2(60,-17 if help else 0),32,g.ink,365)
		if help:g.label(item.zh,c+Vector2(60,28),25,g.ink,351)
		if i==demo_column and _demonstrating() and held<0:
			g.cue_hand(c+Vector2(-146,33))
	if held in [0,1] and travelled>=32 and not listening:g.thing(script_tree.line(held).item,finger,112)
	if script_tree.route.is_empty() and g.notebook.plays.has(script_tree.scene[0]):
		g.pill(g.rect(MOVIE,Vector2(328,62)),"听上次的演出",g.OCEAN,28)
	else:
		g.bubble("长按试听，点一下就能说",SUBTITLE,470,56,g.JADE,27)

func _demonstrating() -> bool:
	var window:=4.5 if muted() else 1.5
	return phase=="ask" and demo_column>=0 and (listening or elapsed<window or g.hub.speaking())

func _reply_guided() -> bool:
	return phase=="reply" and guide_shown and held<0

func _controls() -> void:
	var labels:Array
	var tip:String
	match phase:
		"reply":
			labels=["换一句","听我这句","接着聊"]
			tip="轮到你啦，跟着说一说"
		"ending":
			labels=["换个结局","听整段对话","换一场"]
			tip="这是我们一起演的故事"
		_:
			labels=["上一句","再演一次" if ended else "继续" if paused else "听完暂停","返回" if playhead==tape.size()-1 else "下一句"]
			tip="第 "+str(playhead+1)+" 句  /  共 "+str(tape.size())+" 句"
	for i in 3:
		var c:Vector2=[CHANGE,SAY,CONTINUE][i]
		var color:Color=[g.GRAPE,g.OCEAN,g.JADE][i]
		var size:=Vector2(289 if i==1 else 264,97)
		if i==2 and _reply_guided():
			g.plate(g.rect(c,size+Vector2(18,18)),Color.TRANSPARENT,56,0,g.GOLD,6)
		g.pill(g.rect(c,size),labels[i],color,34)
		if i==2 and _reply_guided():
			g.star(c+Vector2(114,-38),15.0+2.0*g.pulse(),g.GOLD)
			g.cue_hand(c+Vector2(88,34))
	g.bubble(tip,SUBTITLE,451,59,g.JADE,28)
