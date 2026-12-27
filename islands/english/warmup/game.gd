extends "res://common/inventions/bench.gd"
## 小写字母邮局。每封信依次找伙伴、描邮戳、寄给实物、收回信，只有孩子主动选择才翻页。
const Lines=preload("res://english/warmup/lines.gd")
const Book=preload("res://english/warmup/book.gd")
const Layout=preload("res://english/warmup/layout.gd")
const Hand=preload("res://english/warmup/hand.gd")
const View=preload("res://english/warmup/view.gd")
const Desk=preload("res://english/warmup/desk.gd")
var book:=Book.new()
var hand:=Hand.new()
var view:=View.new()
var desk:=Desk.new()
var album:=false
var voice:=true
var motion:=true
var epoch:=-1
var clock:=0.0
var quiet:=0.0
var helped:=false
var idle_cued:=false
var preview_id:=-1
var preview_age:=10.0
var post_age:=10.0
var stamp_age:=10.0
var toy_age:=10.0
var welcome_age:=10.0
var demo_age:=10.0
var dispatch:=Vector2.ZERO
var dispatch_scale:=1.0
var manual_post:=false
var return_age:=10.0
var toy_release:=Vector2.ZERO
var _paint_time:=0.0
var _echo:={}
var _echo_map:={}

func _echo_entry(key:String) -> Dictionary:
	if key.is_empty() or key.unicode_at(0)>=128:return {}
	for i in Book.ABC.length():
		if key==Lines.name_of(i):return {"key":key,"text":key,"zh":"字母 "+key}
		if key==Lines.word(i):return {"key":key,"text":key,"zh":Lines.meaning(i)}
		if key==Lines.example(i):
			return {"key":key,"text":key.get_slice("|",1),"zh":"“%s”的英文以 %s 开头"%[Lines.meaning(i),Lines.name_of(i)]}
	return {}

func _default_echo() -> Dictionary:
	var key:String=Lines.example(book.active) if book.phase==Book.SENT else Lines.name_of(book.active)
	return _echo_entry(key)

func echo_line() -> Dictionary:
	if hub==null:return {}
	var current:String=hub.current_voice() if hub.has_method("current_voice") else ""
	if _echo_map.has(current):return _echo_map[current].duplicate()
	return _echo.duplicate()

func begin_play(draft:Dictionary) -> void:
	motion=hub.motion
	voice=hub.user.pref.voice
	epoch=_voice_epoch()
	book.blank()
	if not draft.is_empty() and not book.read(draft):protect_draft()
	desk.mount(self)
	_enter(false)

func _voice_epoch() -> int:
	return hub.voice_epoch() if hub.has_method("voice_epoch") else -1

func _settings() -> void:
	var current:=_voice_epoch()
	if motion==hub.motion and voice==hub.user.pref.voice and current==epoch:return
	var resume_voice:bool=hub.user.pref.voice and (not voice or current!=epoch)
	epoch=current
	motion=hub.motion
	voice=hub.user.pref.voice
	hand.clear()
	if not motion:_finish_effects()
	if resume_voice:_ask()
	_refresh()

func _finish_effects() -> void:
	stamp_age=10
	post_age=10
	return_age=10
	toy_age=10
	toy_release=Vector2.ZERO
	welcome_age=10
	demo_age=10

func _refresh() -> void:
	if not album:view.wake(self)
	desk.sync(self)
	queue_redraw()

func _speak(keys:Array) -> void:
	quiet=0
	var fresh:={}
	for key in keys:
		var entry:=_echo_entry(String(key))
		if not entry.is_empty():
			fresh[entry.key]=entry
			_echo=entry
	if not fresh.is_empty():_echo_map=fresh
	if not voice or keys.is_empty():return
	if keys.size()==1:hub.say(keys[0])
	else:hub.sequence(keys)

func _prompt() -> void:
	if album:
		hub.prompt("想寄哪封信？点一张字母邮票")
		return
	match book.phase:
		Book.FIND:hub.prompt("找一找，哪个是 %s 的小写？"%Lines.name_of(book.active))
		Book.TRACE:hub.prompt("点一下上面的小圆点" if book.form.missing_dot(book.marks) else "用小手指，沿着浅色的线描一描")
		Book.SEAL:hub.prompt("把信拖进右边的信箱，也可以点一下信箱")
		Book.SENT:hub.prompt("信送到啦！点玩具听单词，点回信听例句")

func _ask(preface:String="") -> void:
	var keys:=[]
	if not preface.is_empty():keys.append(preface)
	var i:=book.active
	if album:keys.append(Lines.ALBUM)
	else:
		match book.phase:
			Book.FIND:
				if preface.is_empty():keys.append(Lines.FIND)
				keys.append(Lines.name_of(i))
			Book.TRACE:
				if book.form.missing_dot(book.marks):keys.append(Lines.DOT)
				elif book.marks.has(1):keys.append(Lines.JOIN)
				else:keys.append_array([Lines.name_of(i),Lines.TRACE])
			Book.SEAL:keys.append(Lines.SEAL)
			Book.SENT:keys.append(Lines.example(i))
	_speak(keys)

func _enter(save:bool=true,preface:String="") -> void:
	album=false
	hand.clear()
	helped=false
	idle_cued=false
	preview_id=-1
	preview_age=10
	_finish_effects()
	if motion:welcome_age=0
	if save:keep_draft(book.draft())
	_echo=_default_echo()
	_echo_map={_echo.key:_echo} if not _echo.is_empty() else {}
	view.build(self)
	_prompt()
	_ask(preface)
	desk.sync(self)
	queue_redraw()

func preview(i:int) -> void:
	preview_id=i
	preview_age=0
	hub.fx("soft")
	_speak([Lines.name_of(i),Lines.SHAPES[i]])
	desk.sync(self)
	queue_redraw()

func hint() -> void:
	if hub==null:return
	_settings()
	hand.clear()
	helped=true
	preview_id=-1
	demo_age=0 if motion else 10
	var i:=book.active
	if album:_speak([Lines.ALBUM,Lines.HEAR])
	else:
		match book.phase:
			Book.FIND:_speak([Lines.name_of(i),Lines.LOOK,Lines.SHAPES[i]])
			Book.TRACE:
				if book.form.missing_dot(book.marks):_speak([Lines.DOT])
				else:_speak([Lines.SHAPES[i],Lines.JOIN if book.marks.has(1) else Lines.TRACE])
			Book.SEAL:_speak([Lines.TAP])
			Book.SENT:_speak([Lines.example(i)])
	_refresh()

func _choose_card(index:int) -> void:
	if not book.match_card(index):
		# 先念孩子挑到的字母，再请它找信封上的伙伴。错选只带来提示，不修改任何草稿。
		helped=true
		preview_id=Book.ABC.find(book.choices[index])
		preview_age=0
		hub.fx("soft")
		_speak([Lines.name_of(preview_id),Lines.LOOK,Lines.name_of(book.active)])
		return
	hub.fx("paper")
	_enter()

func _ink(mask:PackedByteArray) -> void:
	if not book.write(mask):
		helped=true
		hub.fx("soft")
		if not hub.speaking():_ask()
		return
	keep_draft(book.draft())
	_prompt()
	if book.phase==Book.SEAL:
		stamp_age=0 if motion else 10
		helped=false
		idle_cued=false
		hub.fx("stamp")
		if motion:hub.spark(Layout.LETTER.get_center())
		_ask()
	else:
		hub.fx("brush")
		if book.form.missing_dot(book.marks):_speak([Lines.DOT])

func _toy(spin:bool=false) -> void:
	if not spin:toy_release=Vector2.ZERO
	preview_id=-1
	toy_age=0 if motion else 10
	hub.fx("toy")
	_speak([Lines.word(book.active)])

func _post() -> void:
	# 先完成投递再播放动画。即使孩子马上返回，重进也只显示回信，不会重复寄出或丢失。
	book.deliver()
	keep_draft(book.draft())
	stamp_age=10
	return_age=10
	toy_release=Vector2.ZERO
	post_age=0 if motion else 10
	toy_age=10
	helped=false
	idle_cued=false
	hub.fx("paper")
	if not motion:hub.fx("basket")
	_prompt()
	_speak([Lines.SENT,Lines.example(book.active)])

func _choose(key:String) -> void:
	if key.begins_with("card"):
		_choose_card(int(key.substr(4)))
		return
	if key.begins_with("pick"):
		var i:=int(key.substr(4))
		var changed:=i!=book.active
		book.select(i)
		hub.fx("page")
		_enter(changed)
		return
	match key:
		"previous","next":
			book.step(-1 if key=="previous" else 1)
			hub.fx("page")
			_enter()
		"album":
			album=true
			preview_id=-1
			idle_cued=false
			_echo.clear()
			_echo_map.clear()
			_finish_effects()
			hub.fx("book")
			_prompt()
			_ask()
		"back":
			hub.fx("page")
			_enter(false)
		"again":
			if book.phase==Book.FIND:
				hint()
				return
			book.restart()
			hub.fx("page")
			_enter(true,Lines.REPLAY)
		"source":
			hub.fx("tap")
			preview_id=-1
			_speak([Lines.name_of(book.active),Lines.PAIR if book.phase==Book.SENT else Lines.SHAPES[book.active]])
		"toy","box","post":
			if book.phase==Book.SEAL:_post()
			else:_toy()
		"turn":_toy(true)
		"letter":hint()
		"read":
			toy_release=Vector2.ZERO
			toy_age=0 if motion else 10
			hub.fx("paper")
			_speak([Lines.example(book.active)])

func touch(kind:String,p:Vector2) -> void:
	if hub==null:return
	_settings()
	if kind=="cancel" or not p.is_finite():
		hand.clear()
	elif kind=="down":
		if not hand.key.is_empty():return
		hand.down(self,p)
		if hand.key.is_empty():return
		quiet=0
		demo_age=10
		if hand.key=="pen":preview_id=-1
		if hand.key=="letter":
			stamp_age=10
			return_age=10
	elif kind in ["move","up"]:
		if hand.key.is_empty():return
		hand.update(self,p)
		if kind=="up":
			var key:=hand.release(self)
			var ink_mask:=hand.mask
			if key=="turn":toy_release=hand.toy_rotation()
			if book.phase==Book.SEAL and (key in ["post","box","toy"] or (hand.key=="letter" and hand.drag)):
				# 松手后保留信的实际位置与大小。投递落空时轻轻回桌，后台取消则立即复位。
				dispatch=hand.letter_center()
				dispatch_scale=hand.letter_scale()
				manual_post=key=="post"
				if key.is_empty() and motion:return_age=0
			hand.clear()
			if key=="pen":_ink(ink_mask)
			elif not key.is_empty():_choose(key)
	_refresh()

func _idle_help() -> void:
	idle_cued=true
	helped=true
	if album:_speak([Lines.HEAR])
	else:
		match book.phase:
			Book.FIND:_speak([Lines.SHAPES[book.active]])
			Book.TRACE:
				demo_age=0 if motion else 10
				_speak([Lines.DOT if book.form.missing_dot(book.marks) else Lines.JOIN])
			Book.SEAL:_speak([Lines.TAP])
			Book.SENT:_speak([Lines.PLAY])
	queue_redraw()

func tick(dt:float) -> void:
	if hub==null or not is_finite(dt) or dt<=0:return
	_settings()
	hand.tick(self,dt)
	if hand.key.is_empty() and not hub.speaking():
		quiet+=dt
		if quiet>5.0 and not idle_cued:_idle_help()
	if preview_id>=0:
		preview_age+=dt
		if preview_age>2.7:
			preview_id=-1
			queue_redraw()
	if album:
		desk.sync(self)
		return
	if motion:
		clock=fmod(clock+dt,360.0)
		var previous:=post_age
		post_age=minf(10,post_age+dt)
		return_age=minf(10,return_age+dt)
		stamp_age=minf(10,stamp_age+dt)
		toy_age=minf(10,toy_age+dt)
		welcome_age=minf(10,welcome_age+dt)
		demo_age=minf(10,demo_age+dt)
		if previous<.52 and post_age>=.52:
			hub.fx("basket")
			hub.spark(Layout.SLOT)
			if toy_age>1.2:
				toy_release=Vector2.ZERO
				toy_age=0
		_paint_time+=dt
		if _paint_time>=.032 and (book.phase!=Book.SENT or post_age<2 or toy_age<2 or welcome_age<1):
			_paint_time=0
			queue_redraw()
	view.tick(self,dt)
	desk.sync(self)

func back() -> bool:
	if not album:return false
	_enter(false)
	return true

func pause_play() -> void:
	hand.clear()
	_refresh()

func close_play() -> void:
	hand.clear()
	_echo.clear()
	_echo_map.clear()
	desk.dispose()
	view.dispose()

func diagnostic() -> String:
	return "post_book_"+Book.ABC[book.active] if album else book.code()

func _draw() -> void:
	if hub!=null:desk.paint(self)
