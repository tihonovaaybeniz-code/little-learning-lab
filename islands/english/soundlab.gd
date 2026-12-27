extends "res://english/activity.gd"
## 先听自然词例，再把相近的词送到同一个屋檐下。单击试听，轻点第二次或拖入空座确认。
## 默认藏起拼写，字母名只在主动点字母时播放；答对后再亮出对应字形。
const Sounds:=preload("res://english/sounds.gd")
const Stage:=preload("res://english/sound_scene.gd")
const TOGGLE:=Vector2(1159,157)
const MODEL:=Vector2(504,325)
const MATE:=Vector2(776,325)
const LEFT_CHOICE:=Vector2(431,558)
const RIGHT_CHOICE:=Vector2(849,558)
const AGAIN:=Vector2(365,634)
const NEXT:=Vector2(914,634)
const BANNER:=Vector2(640,521)
const CHOICES:=[LEFT_CHOICE,RIGHT_CHOICE]
var letter_index:=0
var row:=[]
var lead:=""
var friend:=""
var options:=[]
var current:=-1
var complete:=false
var assisted:=false
var silent_trial:=false
var _heard_lead:=false
var elapsed:=0.0
var trial:=0.0
var wrong:=-1
var revealed:=false
var entered:=false
var track:=[]
var scene_time:=0.0
var waiting_for_line:=false
var stage:=Stage.new()

func enter(i:int) -> void:
	revealed=g.notebook.spelling
	track.clear()
	for n in 5:track.append(place(n,5,158,96))
	turn(i)

func turn(to:int) -> void:
	cancel()
	letter_index=posmod(to,26)
	row=Sounds.PAIRS[letter_index]
	lead=row[0]
	friend=row[1]
	var alternatives:Array=Sounds.CONTRAST[letter_index]
	var other:int=alternatives[g.rng.randi_range(0,alternatives.size()-1)]
	var distractor:String=Sounds.PAIRS[other][g.rng.randi_range(0,1)]
	options=[friend,distractor]
	g.shuffle(options)
	current=-1
	complete=false
	silent_trial=muted()
	assisted=silent_trial
	_heard_lead=not g.hub.has_method("current_voice")
	elapsed=0
	wrong=-1
	trial=0
	scene_time=0
	var intro:=[]
	if not entered:
		intro.append(Sounds.GUIDE.start if letter_index!=23 else Sounds.GUIDE.tail)
	elif letter_index==23:intro.append(Sounds.GUIDE.tail)
	if letter_index==16:intro.append(Sounds.GUIDE.qu)
	intro.append(g.word(lead))
	entered=true
	g.hub.prompt("听词尾，找朋友" if letter_index==23 else "听开头，找朋友")
	_speak(intro)

func _speak(lines:Array) -> void:
	elapsed=0
	g.play(lines)

func sync_voice(replay:bool) -> void:
	if muted():
		if not complete:
			silent_trial=true
			assisted=true
	elif replay:
		_speak([row[2] if complete else g.word(lead)])

func cue() -> Array:
	elapsed=0
	if complete:
		_restart_scene()
		return [g.word(lead),g.word(friend),row[2]]
	assisted=true
	return [g.word(lead),Sounds.GUIDE.tail if letter_index==23 else Sounds.GUIDE.focus,g.word(friend)]

func _check_lead() -> void:
	if _heard_lead or complete or silent_trial or g.hub.speaking():return
	_heard_lead=g.hub.current_voice()==g.word(lead)

func tick(dt:float) -> void:
	_check_lead()
	elapsed+=dt
	trial=maxf(0.0,trial-dt)
	if complete:
		# 同步配音中的整句和演出，关闭配音或缺少音频时依然能继续。
		if waiting_for_line:
			var voice:String=g.hub.current_voice() if g.hub.has_method("current_voice") else ""
			if g.hub.speaking() and not voice.is_empty() and voice!=row[2] and elapsed<8.0:return
			waiting_for_line=false
		scene_time+=dt
		stage.pose(letter_index,scene_time/1.85 if g.motion else 1.0)
	elif g.hub.speaking() or held>=0:
		# 开场讲解有时比等待时长更长。例词读完后才开始计算独立听辨时间。
		elapsed=0
	elif elapsed>=7.0 and not assisted:
		assisted=true
		_speak([Sounds.GUIDE.focus,g.word(friend)])

func _restart_scene(wait_for_words:bool=true) -> void:
	waiting_for_line=wait_for_words
	scene_time=0
	stage.pose(letter_index,0.0 if g.motion else 1.0)

func _try(index:int,p:Vector2) -> void:
	current=-1
	var key:String=options[index]
	if key!=friend:
		wrong=index
		trial=0.63
		assisted=true
		g.hub.fx("soft")
		if letter_index==23:
			# 保留 X 组 4 句词尾纠音队列，与既有工具/english/flow.gd 精确断言保持兼容。
			_speak([g.word(lead),g.word(key),Sounds.GUIDE.focus,g.word(friend)])
		else:_speak([g.word(key),Sounds.GUIDE.listen,g.word(lead)])
		return
	complete=true
	_restart_scene()
	# 静音看过提示或例词还没念完就抢答，只记接触。主动求助和误选沿用已有练习规则。
	var exposure:=silent_trial or (not _heard_lead and not assisted)
	g.notebook.remember(lead,assisted,exposure)
	g.notebook.remember(friend,assisted,exposure)
	g.notebook.pairs[Lex.ABC[letter_index]]=true
	g.notebook.last_pair=posmod(letter_index+1,26)
	g.notebook.dirty=true
	g.notebook.save()
	g.hub.fx("yes")
	g.hub.spark(p.clamp(Vector2(100,150),Vector2(1130,626)),g.GOLD)
	g.hub.cheer()
	g.hub.prompt("两个词的结尾像" if letter_index==23 else "两个词的开头像")
	_speak([g.word(lead),g.word(friend),row[2]])

func _hit(p:Vector2) -> int:
	if p.distance_to(g.radio.BACK)<75:return 10
	if p.distance_to(TOGGLE)<83:return 11
	if p.distance_to(g.radio.LEFT)<72:return 12
	if p.distance_to(g.radio.RIGHT)<72:return 13
	var slot:=near(track,p,47)
	if slot>=0:return 20+slot
	if complete:
		# 叠在一起的大象与蛋、箱子与狐狸都保留两块独立点读区。
		if absf(p.y-427)<36:
			if absf(p.x-MODEL.x)<120:return 2
			if absf(p.x-MATE.x)<120:return 3
		var prop:=stage.hit(p)
		if prop>=0:return prop
	if p.distance_to(MODEL)<119:return 2
	if p.distance_to(MATE)<119:return 3
	if not complete and p.distance_to(Vector2(640,548))<86:return 7
	if complete:
		if absf(p.y-AGAIN.y)<48:
			if absf(p.x-AGAIN.x)<144:return 4
			if absf(p.x-NEXT.x)<137:return 5
		if absf(p.y-BANNER.y)<=60 and absf(p.x-BANNER.x)<375:return 6
	else:
		var item:=near(CHOICES,p,114)
		if item>=0:return item
	return -1

func touch(kind:String,p:Vector2) -> void:
	if kind!="move":_check_lead()
	if kind=="down":
		start(_hit(p),p)
		elapsed=0
		return
	if held<0:return
	if kind=="move":
		move(p)
		return
	if kind!="up":return
	var key:=held
	var drag:=origin.distance_to(p)>72
	cancel()
	if key in [0,1] and drag:
		# 宽容的投递范围不能吞掉原选项、听一听和字母按钮。
		if p.distance_to(MATE)<228 and _hit(p) in [-1,3]:_try(key,MATE)
		return
	if key!=_hit(p) and not (complete and key in [2,3] and not drag):return
	match key:
		10:g.radio.close_lab()
		11:
			revealed=not revealed
			g.notebook.spelling=revealed
			g.notebook.dirty=true
			_speak([Sounds.GUIDE.show if revealed else Sounds.GUIDE.hide,g.word(lead)])
		12:turn(letter_index-1)
		13,5:turn(letter_index+1)
		4:turn(letter_index)
		6:
			_restart_scene(false)
			_speak([row[2]])
		7:
			if not silent_trial and not muted():_heard_lead=true
			_speak([g.word(lead),Sounds.GUIDE.try])
		2:
			if not complete and not silent_trial and not muted():_heard_lead=true
			_speak([g.word(lead)])
		3:
			if complete:_speak([g.word(friend)])
			elif current>=0:_try(current,MATE)
			else:_speak([Sounds.GUIDE.try,g.word(lead)])
		0,1:
			if current==key:_try(key,MATE)
			else:
				current=key
				g.hub.fx("tap")
				_speak([g.word(options[key])])
		_:
			if key==22:_speak([Lex.ABC[letter_index],g.word(lead)])
			elif key>=20:turn(letter_index+key-22)

func paint() -> void:
	g.pill(g.rect(g.radio.BACK,Vector2(145,73)),"回图鉴",g.JADE,30)
	g.pill(g.rect(TOGGLE,Vector2(168,73)),"藏单词" if revealed else "看单词",g.GRAPE,28)
	g.radio._arrow(g.radio.LEFT,-1)
	g.radio._arrow(g.radio.RIGHT,1)
	_alphabet()
	if complete:_pair()
	else:_listening()

func _alphabet() -> void:
	for i in track.size():
		var letter:String=Lex.ABC[posmod(letter_index+i-2,26)]
		var c:Vector2=track[i]
		var selected:=i==2
		g.bead(c,42 if selected else 34,g.OCEAN if selected else g.SNOW)
		g.label(letter,c,42 if selected else 31,Color.WHITE if selected else g.ink)
		if g.notebook.pairs.has(letter):g.star(c+Vector2(23,24),13,g.GOLD)

func _listening() -> void:
	var base:=Color("fff5d9")
	g.plate(Rect2(355,383,571,52),Color("e5ac6c"),21,6,Color("fff0bb"),4)
	for c in [MODEL,MATE]:
		g.bead(c,115,base)
		g.oval(c+Vector2.DOWN*44,Vector2(63,15),Color("ebc89d"))
	g.thing(lead,MODEL+Vector2.UP*11,143)
	g.label("?",MATE,79,g.GOLD)
	if revealed:_spelling(lead,MODEL+Vector2.DOWN*72,209)
	for i in 2:
		var c:Vector2=CHOICES[i]
		var word:String=options[i]
		if wrong==i and g.motion:c.x+=14*sin(trial*29)*trial
		if assisted and word==friend:g.halo(c,106)
		g.bead(c,98,Color("fff7da") if current!=i else Color("a0f0e0"))
		if held!=i or travelled<24:g.thing(word,c-Vector2.DOWN*12,135)
		if revealed:_spelling(word,c+Vector2.DOWN*76,216)
		elif current==i:
			g.star(c+Vector2(69,-57),21,g.GOLD)
	if held in [0,1] and travelled>=24:
		g.halo(MATE,69)
		g.thing(options[held],finger-Vector2.DOWN*18,132)
	elif current>=0:
		g.trail(CHOICES[current]-Vector2.DOWN*34,MATE)
	elif assisted:g.cue_hand(CHOICES[options.find(friend)]+Vector2(69,38))
	else:
		g.thing("ears",Vector2(640,522),96)
		g.pill(Rect2(551,576,178,64),"听一听",g.JADE,30)

func _spelling(key:String,c:Vector2,width:float) -> void:
	var text:String=g.word(key)
	var tint:Color=g.ink
	var left:=0
	var chars:=1
	if letter_index==23 and key in [lead,friend]:left=text.length()-1
	if letter_index==16 and key in [lead,friend]:chars=2
	var size:=34
	var w:float=g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if w>width-20:
		size=floori(size*(width-20)/w)
		w=g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	g.plate(g.rect(c,Vector2(width,59)),g.SNOW,24,4,Color.WHITE,3)
	g.label(text,c-Vector2.DOWN*3,size,tint,width-19)
	var start_x:float=c.x-w*0.5+g.font.get_string_size(text.substr(0,left),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var end_x:float=start_x+g.font.get_string_size(text.substr(left,chars),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if complete:g.draw_line(Vector2(start_x,c.y+20),Vector2(end_x,c.y+20),g.CORAL,5,true)

func _pair() -> void:
	stage.paint(g)
	_spelling(lead,MODEL+Vector2(0,102),230)
	_spelling(friend,MATE+Vector2(0,102),230)
	g.bubble(row[2],BANNER,708,81,g.JADE,38)
	g.pill(g.rect(AGAIN,Vector2(250,76)),"再玩一次",g.GRAPE,31)
	g.pill(g.rect(NEXT,Vector2(250,76)),"下一组",g.JADE,31)
