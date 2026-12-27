extends "res://english/activity.gd"
## 放映厅独立于课程星级。两位角色使用各自的英文声线，字幕和语音键分开。
## 点读和自由翻页从不依赖识字或跟读评分。连续播放只读完这一本，不会循环。
const Stories:=preload("res://english/stories.gd")
const Stage:=preload("res://english/story_stage.gd")
const LEFT:=Vector2(73,407)
const RIGHT:=Vector2(1207,407)
const SHELF:=Vector2(82,163)
const AUTO:=Vector2(1194,163)
const HELP:=Vector2(1194,261)
const AGAIN:=Vector2(82,261)
const CAPTION:=Rect2(153,540,974,132)
const LETTERS:={
	"letters_a":["AB","CD","E","FG","H","I"],
	"letters_j":["JK","LM","NO","P","Q","R"],
	"letters_s":["ST","UV","W","X","Y","Z"]
}

var movie
var book:=[]
var row:=[]
var chapter:=0
var number:=0
var progress:=0.0
var page_time:=0.0
var running:=false
var word_pending:=false
var finished:=false
var responding:=false
var speaking_as:=""
var auto_read:=false
var quiet:=0.0
var speech_time:=0.0
var last:=[]
var badge:=""
var badge_ttl:=0.0
var touched:=false
var letters:=""
var letter_dots:=[]
var _turn_tip:=false

func enter(book_index:int) -> void:
	chapter=book_index
	book=Stories.BOOKS[chapter]
	movie=Stage.new(g,chapter)
	var prior:int=g.notebook.bookmarks.get(book[0],0)
	_turn(prior,true)

func _turn(n:int,opening:bool=false) -> void:
	cancel()
	number=clampi(n,0,book[4].size()-1)
	row=book[4][number]
	progress=0
	page_time=0
	running=false
	word_pending=false
	finished=false
	_turn_tip=false
	responding=false
	badge=""
	badge_ttl=0
	touched=false
	movie.set_page(row,number)
	letters=LETTERS[book[0]][number] if LETTERS.has(book[0]) else ""
	letter_dots.clear()
	for i in letters.length():
		letter_dots.append(place(i,letters.length(),185,140.0))
	g.hub.prompt(book[1],number+1,book[4].size())
	g.notebook.bookmark(book[0],number)
	var intro:=[]
	if opening:
		intro.append(book[2])
		if number==0 and g.notebook.bookmarks.size()<=1:intro.append(Stories.GUIDE.begin)
	intro.append(Stories.voice(row,false))
	_play(intro,row[2])

func _play(lines:Array,who:String="") -> void:
	last=lines.duplicate()
	speaking_as=who
	quiet=0
	speech_time=0
	g.play(last)

func cue() -> Array:
	quiet=0
	speech_time=0
	return last.duplicate()

func resume_voice() -> void:
	# 只补当前角色或正在点读的词，保持连播、书签和已排队的道具动作。
	if badge_ttl>0 and not badge.is_empty():
		_play(last)
	else:
		var other:="bear" if row[2]=="bunny" else "bunny"
		_play([Stories.voice(row,responding)],other if responding else row[2])

func tick(dt:float) -> void:
	page_time+=dt
	speech_time+=dt
	badge_ttl=maxf(0.0,badge_ttl-dt)
	if not g.hub.speaking() or speech_time>12.0:quiet+=dt
	else:quiet=0
	if running:
		if word_pending and (not g.hub.speaking() or speech_time>12.0):
			_name_object()
		progress=minf(1.0,progress+dt/movie.seconds())
		if not word_pending and not responding and progress>=0.38 and (not g.hub.speaking() or speech_time>12.0):
			_reply()
		if progress>=1.0 and responding:
			running=false
			finished=true
			quiet=0
	if held>=0 or running:return
	if not auto_read:
		# 安静等一会儿才提示一次。保留上句英文，点复听时不重复中文提示。
		if finished and not _turn_tip and quiet>=6.6 and not g.hub.speaking() and not muted():
			_turn_tip=true
			g.hub.say(Stories.GUIDE.next if number+1<book[4].size() else Stories.GUIDE.home)
		return
	if not finished and quiet>=0.85:
		_perform()
	elif finished and quiet>=1.5:
		if number+1<book[4].size():
			g.hub.fx("page")
			_turn(number+1)
		else:auto_read=false

func _reply() -> void:
	responding=true
	var who:="bear" if row[2]=="bunny" else "bunny"
	_play([Stories.voice(row,true)],who)
	g.hub.spark(movie.anchor(),g.GOLD)

func _perform() -> void:
	if running:return
	progress=0.0
	running=true
	finished=false
	responding=false
	match row[1]:
		"knock":g.hub.fx("door")
		"unpack":g.hub.fx("paper")
		"splash":g.hub.fx("splash")
		"drip":g.hub.fx("pour")
		"swirl":g.hub.fx("mix")
		"land":g.hub.fx("wing")
		"cover","wear","wrap","try_left","try_right","try_teddy":g.hub.fx("cloth")
		"collect":g.hub.fx("basket")
		_:g.hub.fx("pop")
	g.hub.cheer()
	# 孩子在开场的一半就点道具时，不打断台词，也不能吞掉所点的英语单词。
	word_pending=g.hub.speaking()
	if not word_pending:_name_object()

func _name_object() -> void:
	word_pending=false
	badge=Stories.sound(row[0])
	badge_ttl=1.6
	_play([badge])

func _hear(who:String) -> void:
	# 两个角色按钮只重放自己的台词，不要求等另一句结束或先点道具。
	responding=who!=row[2]
	word_pending=false
	badge=""
	badge_ttl=0
	_play([Stories.voice(row,responding)],who)

func _control(p:Vector2) -> int:
	var controllers:=[SHELF,AUTO,HELP,AGAIN,LEFT,RIGHT]
	var button:=near(controllers,p,52)
	if button>=0:return button
	if CAPTION.has_point(p):return 6
	if not letter_dots.is_empty():
		var stamp:=near(letter_dots,p,51)
		if stamp>=0:return 20+stamp
	if p.distance_to(movie.anchor())<=118:return 7
	if p.distance_to(movie.friend(true))<124:return 8
	if p.distance_to(movie.friend(false))<124:return 9
	if p.x>=422 and p.x<=858 and p.y>170 and p.y<535:return 7
	return -1

func touch(kind:String,p:Vector2) -> void:
	if kind=="down":
		start(_control(p),p)
		if held==7:touched=true
		quiet=0
		return
	if kind=="move":
		if held>=0:move(p)
		return
	if kind!="up" or held<0:return
	var button:=held
	var dragged:=origin-p
	cancel()
	if button==7 and origin.distance_to(movie.anchor())<=118:
		# 道具允许在舞台内拖动。拖到书架、字幕或顶栏松手表示放下，不推进故事。
		if Stage.FRAME.has_point(p) and _control(p)<20:_perform()
		return
	if absf(dragged.x)>142 and absf(dragged.x)>absf(dragged.y)*1.45 and button in [6,7,8,9]:
		_flip(1 if dragged.x>0 else -1)
		return
	if button!=_control(p):return
	match button:
		0:g.radio.close_book()
		1:
			auto_read=not auto_read
			g.hub.fx("tap")
			if auto_read and finished and number==5:
				_turn(0)
			elif not running:
				var prev:=responding
				_play([Stories.GUIDE.auto if auto_read else Stories.GUIDE.stop,Stories.voice(row,prev)],
					("bear" if row[2]=="bunny" else "bunny") if prev else row[2])
		2:
			g.notebook.bilingual=not g.notebook.bilingual
			g.notebook.dirty=true
			g.notebook.save()
			g.hub.fx("book")
		3:_turn(0)
		4:_flip(-1)
		5:_flip(1)
		6:
			badge=""
			badge_ttl=0
			_play([Stories.voice(row,responding)],("bear" if row[2]=="bunny" else "bunny") if responding else row[2])
		7:_perform()
		8:_hear("bunny")
		9:_hear("bear")
		_:
			if button>=20:
				var letter:String=letters[button-20]
				var token:String=g.example(letter)
				badge=letter+"    "+g.word(token)
				if token=="orange" and g.notebook.bilingual:badge+="  橙色的"
				badge_ttl=2
				_play([letter,g.word(token)])
				g.hub.spark(letter_dots[button-20],g.GOLD)

func cancel() -> void:
	super.cancel()
	touched=false

func _flip(direction:int) -> void:
	g.hub.fx("page")
	if number+direction>=book[4].size() or number+direction<0:
		g.radio.close_book()
		return
	_turn(number+direction)

func paint() -> void:
	var pos:Vector2=movie.anchor()
	var pull:=Vector2.ZERO
	if not running and touched and held==7:pull=(finger-origin).limit_length(90)
	var who:=speaking_as if g.hub.speaking() else ""
	if who!="" and g.hub.has_method("current_voice") and not g.hub.current_voice().begins_with(who+"|"):who=""
	movie.paint(progress,who,pull,not running and not finished)
	if not running and not finished and page_time>1.8:
		var hint:Vector2=pos+Vector2(77,57)
		if not touched:g.cue_hand(hint)
	if not letters.is_empty():
		for i in letter_dots.size():
			var c:Vector2=letter_dots[i]
			g.pill(g.rect(c,Vector2(122,68)),letters[i]+" "+str(letters[i]).to_lower(),g.GRAPE,35)
	if badge_ttl>0.0 and not badge.is_empty():
		g.pill(g.rect(Vector2(640,489),Vector2(278,63)),badge,g.JADE,30)
	var answer_color:Color=g.CORAL if (row[2]=="bunny")!=responding else g.OCEAN
	g.plate(CAPTION,g.SNOW,34,6,answer_color,5)
	var talker:="bunny" if (row[2]=="bunny")!=responding else "bear"
	g.bead(Vector2(226,602),51,answer_color.lightened(0.69))
	g.performer(talker,Vector2(226,602),90,who==talker)
	var phrase:String=row[5] if responding else row[3]
	var show_help:bool=g.notebook.bilingual
	g.label(phrase,Vector2(679,582 if show_help else 605),44,g.ink,793)
	if show_help:g.label(row[6] if responding else row[4],Vector2(679,636),30,g.ink,775)
	for i in 6:
		var p:=place(i,6,693,27)
		g.draw_circle(p,10 if i==number else 7,g.GOLD if i==number else Color.WHITE,true,-1,true)
	g.pill(g.rect(SHELF,Vector2(120,74)),"书架",g.OCEAN,29)
	g.pill(g.rect(AGAIN,Vector2(120,74)),"从头",g.GRAPE,29)
	g.pill(g.rect(AUTO,Vector2(119,74)),"手动" if auto_read else "连播",g.JADE if auto_read else g.OCEAN,29)
	g.pill(g.rect(HELP,Vector2(119,74)),"中文",g.JADE if show_help else g.GRAPE,29)
	if number>0:g.radio._arrow(LEFT,-1)
	else:g.thing("book",LEFT,79)
	if number<5:
		if finished:g.halo(RIGHT,55)
		g.radio._arrow(RIGHT,1)
	else:g.thing("book",RIGHT,85)
