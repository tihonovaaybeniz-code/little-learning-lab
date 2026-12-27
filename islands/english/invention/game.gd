extends "res://common/inventions/bench.gd"
## 听声吊车。点玩具、把玩具拉到小伙伴身边、拖动吊钩对准玩具，三种输入共用同一次确认。
const Lines=preload("res://english/invention/lines.gd")
const Orders=preload("res://english/invention/orders.gd")
const Rack=preload("res://english/invention/layout.gd")
const Lift=preload("res://english/invention/lift.gd")
const Hand=preload("res://english/invention/hand.gd")
const View=preload("res://english/invention/view.gd")
const Controls=preload("res://english/invention/panel.gd")
const NUMBER_ZH:={"one":"一个","two":"两个"}
const REPLY_ZH:={
	"bunny|Thank you!":"谢谢你！","bear|Thank you!":"谢谢你！",
	"bunny|One more, please!":"再来一个吧！","bear|One more, please!":"再来一个吧！",
	"bunny|Now we have two!":"现在我们有两个啦！","bear|One, two!":"一、二！",
	"bunny|Roll, roll, roll.":"滚呀，滚呀，滚。","bear|We did it!":"我们做到啦！",
	"bear|Jump up high!":"跳得高高的！","bunny|Look at those wings!":"看那对翅膀！",
	"bear|Round and round!":"转呀转！","bear|Here it comes!":"球来啦！"
}
var book:=Orders.new()
var arm:=Lift.new()
var hand:=Hand.new()
var view:=View.new()
var panel:=Controls.new()
var library:=false
var motion:=true
var voice:=true
var speaker:=""
var voice_epoch:=-1
var clock:=0.0
var age:=0.0
var quiet:=0.0
var helped:=false
var sample_open:=false
var show_path:=0.0
var slip:=-1
var slip_age:=3.0
var slip_point:=Vector2.ZERO
var playing:=-1
var act_age:=3.0
var flash:=-1
var flash_age:=3.0
var feedback:=""
var answer_at_drop:=false
var last_line:=""
var turned:=-1
var turn_start:=0.0
var turn_age:=1.0
var _echo:={}
var _echo_map:={}

func _echo_entry(key:String) -> Dictionary:
	if key.is_empty() or key.unicode_at(0)>=128:return {}
	if not book.request.is_empty() and key==book.request.voice:
		return {"key":key,"text":key.get_slice("|",1),"zh":book.request.meaning}
	if REPLY_ZH.has(key):
		return {"key":key,"text":key.get_slice("|",1),"zh":REPLY_ZH[key]}
	if Lines.PAINT.has(key):
		return {"key":key,"text":key,"zh":Lines.PAINT[key]+"色"}
	if NUMBER_ZH.has(key):
		return {"key":key,"text":key,"zh":NUMBER_ZH[key]}
	for shape in Lines.WORDS:
		if Lines.WORDS[shape]==key:
			return {"key":key,"text":key,"zh":Lines.NAMES[shape]}
	for i in Lines.ORDERS.size():
		var r:=Orders.order(i)
		if r.voice==key:return {"key":key,"text":key.get_slice("|",1),"zh":r.meaning}
	for id in Lines.MENU.size()*2:
		var r:=Orders.custom(id)
		if r.voice==key:return {"key":key,"text":key.get_slice("|",1),"zh":r.meaning}
	return {}

func echo_line() -> Dictionary:
	if hub==null:return {}
	var current:String=hub.current_voice() if hub.has_method("current_voice") else ""
	if _echo_map.has(current):return _echo_map[current].duplicate()
	return _echo.duplicate()

func begin_play(draft:Dictionary) -> void:
	motion=hub.motion
	voice=hub.user.pref.voice
	voice_epoch=_voice_revision()
	book.blank()
	if not draft.is_empty() and not book.read(draft):protect_draft()
	# 开场专指小兔。恢复、自制、小熊的心愿都直接念当前请求，不重复这句。
	var intro:bool=draft.is_empty() and not temporary_only and book.data.at==0 and book.request.pal=="bunny"
	panel.mount(self)
	_open(false,Lines.FIRST if intro else "")

func _voice_revision() -> int:
	return hub.voice_epoch() if hub.has_method("voice_epoch") else -1

func _open(save:bool=true,preface:String="") -> void:
	library=false
	hand.clear()
	arm.rest()
	turned=-1
	turn_age=1
	age=0
	quiet=0
	helped=false
	sample_open=false
	show_path=0.0
	flash=-1
	flash_age=3
	slip=-1
	slip_age=3
	playing=-1
	act_age=3
	speaker=""
	if save:keep_draft(book.data)
	_echo=_echo_entry(book.request.voice)
	_echo_map={_echo.key:_echo} if not _echo.is_empty() else {}
	hub.prompt(book.request.voice.get_slice("|",1))
	view.build(self)
	_ask(preface)
	panel.sync(self)
	queue_redraw()

func _speak(keys:Array) -> void:
	answer_at_drop=false
	feedback=""
	last_line=""
	speaker=""
	quiet=0
	if keys.is_empty():
		_echo.clear()
		_echo_map.clear()
	else:
		var fresh:={}
		for key in keys:
			var entry:=_echo_entry(String(key))
			if not entry.is_empty():
				fresh[entry.key]=entry
				_echo=entry
		if not fresh.is_empty():_echo_map=fresh
	if not voice:return
	if keys.is_empty():
		if hub.speaking():hub.sequence([])
		return
	last_line=keys[-1]
	if keys.size()==1:hub.say(keys[0])
	else:hub.sequence(keys)

func _ask(preface:String="") -> void:
	var lines:=[book.request.voice]
	if not preface.is_empty():lines.push_front(preface)
	_speak(lines)

func hear_toy(index:int) -> void:
	if index<0 or index>=book.request.items.size():return
	flash=index
	flash_age=0
	hub.fx("soft")
	_speak(Orders.words(book.request.items[index],book.request.tinted))

func hear_group(index:int) -> void:
	_speak([Orders.order(index*6).voice])

func coach() -> void:
	helped=true
	show_path=3.4
	_ask(Lines.DRIVE)

func hint() -> void:
	if hub==null:return
	_sync_settings()
	_cancel(false)
	if library:
		hear_group(book.data.at/6)
		return
	helped=true
	_ask()
	view.wake(self)
	panel.sync(self)
	queue_redraw()

func sample() -> bool:
	return book.data.page==Orders.MAKE or not voice or helped or not book.taken.is_empty() or sample_open

func guide_slots() -> bool:
	return not book.complete() and book.data.page!=Orders.MAKE and (not voice or helped)

func _sync_settings() -> void:
	var changed:=false
	if motion!=hub.motion:
		motion=hub.motion
		_cancel(false)
		if not motion:
			finish_ride()
			slip_age=3
			turn_age=1
			flash_age=3
			act_age=3
		changed=true
	var current:=_voice_revision()
	if voice!=hub.user.pref.voice or current!=voice_epoch:
		voice=hub.user.pref.voice
		voice_epoch=current
		feedback=""
		speaker=""
		answer_at_drop=false
		if voice and not library:_ask()
		changed=true
	if changed:view.wake(self)

func _land(index:int) -> void:
	playing=index
	act_age=0
	hub.fx("basket")
	if answer_at_drop and voice:feedback=book.reply()
	answer_at_drop=false

func finish_ride() -> void:
	# 动画可以随时被下一次操作打断。上一件在松手时已入盘，不重写草稿，也不会重播过时回应。
	if arm.busy and not arm.landed:
		playing=arm.cargo
		act_age=3
	arm.rest()
	answer_at_drop=false
	feedback=""

func _return_toy() -> void:
	if arm.cargo>=0 and motion:
		slip=arm.cargo
		slip_age=0
		slip_point=arm.center
	arm.rest()

func _cancel(soft:bool) -> void:
	if hand.drag:
		if soft and motion and hand.key.begins_with("gift"):
			# 已送达的玩具可以用手转过来看，松开后沿最短方向回正。
			turned=int(hand.key.right(1))
			turn_start=wrapf(hand.turn,-PI,PI)
			turn_age=0
		elif soft:_return_toy()
		else:arm.rest()
	hand.clear()

func _offer(index:int,manual:bool) -> void:
	if arm.busy:finish_ride()
	if index in book.taken:
		_play_gift(book.assigned[book.taken.find(index)])
		return
	if not book.take(index):
		if manual:_return_toy()
		else:arm.rest()
		flash=index
		flash_age=0
		hub.fx("soft")
		var words:=Orders.words(book.request.items[index],book.request.tinted)
		if not book.complete():
			helped=true
			words.append(book.request.voice)
		_speak(words)
		return
	# 先保留孩子所选的具体实物。即便立即退到后台，重开也在车上，不在半空。
	keep_draft(book.data)
	slip=-1
	flash=-1
	playing=-1
	act_age=3
	quiet=0
	answer_at_drop=true
	feedback=""
	if motion:
		arm.start(book,index,book.assigned[-1],manual)
		hub.fx("snap" if manual else "tap")
	else:
		arm.rest()
		_land(index)

func _play_gift(slot:int) -> void:
	if slot not in book.assigned:return
	finish_ride()
	var index:int=book.taken[book.assigned.find(slot)]
	playing=index
	act_age=0
	hub.fx("toy")
	if book.request.act.is_empty():_speak(Orders.words(book.request.items[index],book.request.tinted))
	else:_ask()

func _choose(key:String,manual:bool) -> void:
	if key.begins_with("item"):
		_offer(int(key.right(1)),manual)
		return
	if key.begins_with("gift"):
		_play_gift(int(key.right(1)))
		return
	hub.fx("tap")
	match key:
		"hook":coach()
		"pal","bubble":
			if not voice:helped=true
			_ask()
		"topics":
			finish_ride()
			library=true
			_speak([])
			hub.prompt(Lines.PICK_TOPIC)
		"back":_open(false)
		"listen":
			book.change(Orders.LISTEN)
			_open()
		"make":
			book.change(Orders.MAKE)
			_open(true,Lines.CREATE)
		"play":
			book.change(Orders.PLAY)
			if book.complete():
				book.taken.clear()
				book.refresh()
			_open()
		"previous","next":
			book.turn(-1 if key=="previous" else 1)
			_open()
		"again":
			if book.taken.is_empty():
				hint()
				return
			book.taken.clear()
			book.refresh()
			_open()
		_:
			var i:=int(key.right(1))
			var type:=key.left(-1)
			if type=="topic":
				book.data.at=i*6
				book.change(Orders.LISTEN)
				_open()
			elif type=="page":
				book.data.slot=i
				book.refresh()
				_open()
			elif type in ["toy","color","amount"]:
				var part:=["toy","color","amount"].find(type)
				var spoken:String=[Lines.TOYS[i],Lines.COLORS[i],"one" if i==0 else "two"][part]
				var changed:=book.edit(part,i+int(part==2))
				_open(changed,spoken)

func touch(kind:String,p:Vector2) -> void:
	if hub==null:return
	_sync_settings()
	if kind=="cancel":
		_cancel(false)
	elif kind=="down":
		if not hand.key.is_empty():return
		hand.down(self,p)
		if hand.key.is_empty():return
		if hand.key.begins_with("gift"):turned=-1
		quiet=0
	elif kind in ["move","up"]:
		if hand.key.is_empty():return
		hand.update(self,p)
		if hand.canceled:
			_cancel(true)
		elif kind=="up":
			var command:=hand.release(self)
			var manual:bool=hand.drag and hand.key.begins_with("item")
			if command.is_empty():_cancel(true)
			else:
				hand.clear()
				_choose(command,manual)
	view.wake(self)
	panel.sync(self)
	queue_redraw()

func _play_effect(previous:float) -> void:
	if playing<0 or not motion:return
	match book.request.act:
		"beat":
			for moment in [.72,1.235]:
				if previous<moment and act_age>=moment:hub.fx("block")
		"bounce","jump":
			var moment:=1.12 if book.request.act=="bounce" else 1.58
			if previous<moment and act_age>=moment:hub.fx("pop")
		"roll","fly","spin":
			if previous<.44 and act_age>=.44:hub.fx("roll" if book.request.act=="roll" else "wing")

func tick(dt:float) -> void:
	if hub==null or not is_finite(dt) or dt<0:return
	_sync_settings()
	hand.tick(self,dt)
	if library:return
	if motion:clock+=dt
	age+=dt
	show_path=maxf(0.0,show_path-dt)
	slip_age+=dt
	turn_age+=dt
	flash_age+=dt
	var former:=act_age
	act_age+=dt
	if arm.busy:
		arm.tick(dt)
		if arm.just_picked:hub.fx("snap")
		if arm.just_landed:_land(arm.cargo)
	_play_effect(former)
	if not feedback.is_empty() and not hub.speaking() and hand.key.is_empty():
		_speak([feedback])
	if voice and hub.speaking():
		var line:String=hub.current_voice() if hub.has_method("current_voice") else last_line
		speaker=line.get_slice("|",0) if line.contains("|") else ""
		quiet=0
	else:
		speaker=""
		if hand.key.is_empty() and not arm.busy:
			quiet+=dt
			if quiet>=3.6:sample_open=true
			if quiet>=6.5:helped=true
	view.tick(self,dt)
	panel.sync(self)

func back() -> bool:
	if not library:return false
	_open(false)
	return true

func pause_play() -> void:
	_cancel(false)
	view.wake(self)
	panel.sync(self)

func close_play() -> void:
	hand.clear()
	arm.rest()
	panel.dispose()
	view.dispose()
	feedback=""
	answer_at_drop=false
	_echo.clear()
	_echo_map.clear()

func diagnostic() -> String:
	return "crane_topics" if library else book.code()

func _draw() -> void:
	if hub==null:return
	panel.paint(self)
