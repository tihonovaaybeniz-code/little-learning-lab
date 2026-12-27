extends "res://common/surface.gd"
## A 孩子示范，B 小夹爪观察与试修，C 孩子换处接手，D 一起试车。
## 业务只认松手后的有效动作，机械动画、预听、提示和复看都不会代替孩子提交。
const Bench=preload("res://math/coach/bench.gd")
const Lines=preload("res://math/coach/lines.gd")
const Layout=preload("res://math/coach/layout.gd")
const Stage=preload("res://math/coach/stage.gd")
const Guide=preload("res://math/coach/guide.gd")
const CHANGE:=.40
const SHOW:=1.52
const TASKS:=[
	["点空圆孔装轮子","给新车补上轮子"],["一只小兔一根胡萝卜","找还空着手的小兔"],
	["颜色和形状都要一样","给新锁配钥匙"],["交换风铃，从短到长","换个方向，从长到短"],
	["亮灯和点点一样多","这回要亮几盏？"],["点三角，对齐金色尖角","再找找新门上的尖角"],
	["看重复的小组，接着印","照新花样接着印"],["交换车牌，从小往大排","回程啦，从大往小排"],
	["把吊臂接到金线","箱子远了，还差几格？"],["分完松果，两边都要有","多了一颗，你来分"],
	["照镜子，点亮另一边","照镜子，往下找"],["点模具，合起两盘星星","算上压好的，还差几颗？"],
	["点泡泡，留下这么多","再看牌子，留几颗？"],["点星星币，凑出价签","算上投好的，还差多少？"],
	["点相邻水格，开到灯塔","绕过石头，去新灯塔"],["形状和颜色在哪里碰头？","颜色换列啦，接着盖章"],
	["从布边数格，拖剪刀","从新布边数，点一下剪"],["从高台搬一块给矮台","高台换边了，托平屋顶"],
	["点勺子，加水到金线","宽水箱还差几份？"],["点砝码，放平跷跷板","小熊换边了，还差多重？"],
	["点发条，调得和小钟一样","长针再走几个半圈？"],["分完点心，每盘一样多","多了一盘，一样多怎么分？"],
	["点矮的一列，补到一样高","哪一列还缺鼓钉？"],["给露营车装上轮子","修好新车再出发"]
]
var hub
var active:=false
var bench:Bench
var place:=Layout.new()
var stage:=Stage.new()
var painter:=Guide.new()
var phase:="A"
var pupil:Bench
var plan:={}
var watch:=0.0
var done_once:=false
var pressed:=Layout.EMPTY
var selected:=Layout.EMPTY
var origin:=Vector2.ZERO
var finger:=Vector2.ZERO
var moved:=false
var idle:=0.0
var showed:=false
var tip:=[]
var tip_time:=0.0
var wrong:=Layout.EMPTY
var wrong_time:=0.0
var since_copy:=0.0
var repeat_guard:=0.0
var awake:=true
var motion:=true

func setup(host,lesson:Dictionary) -> void:
	hub=host
	active=true
	motion=hub.motion
	stage.setup(self)
	_start(clampi(int(lesson.get("world_index",0)),0,Bench.CAMP),0)

func diagnostic() -> String:
	return "M%d.%d.%s.%d"%[bench.world+1,bench.example+1,phase,bench.changed]

func _start(world:int,number:int) -> void:
	phase="A"
	pupil=null
	plan={}
	watch=0
	done_once=false
	_clear()
	bench=Bench.new(world,number)
	stage.clear_memory()
	_refresh()
	_prompt()
	hub.sequence([_line(Lines.ASK),_line(Lines.SHOW)])
	# 第一辆车直接示意空圆孔，材料可以另挑。其余玩具留出观察和自己动手的时间。
	if world==Bench.CART and number==0:_point(false)

func _line(n:int) -> String:
	return Lines.ISLANDS[bench.world][n]

func _camp() -> bool:
	return bench.world==Bench.CAMP and bench.mode==Bench.Rule.SAIL

func _prompt() -> void:
	var title:String=TASKS[bench.world][int(phase=="C")]
	if _camp():title="点相邻小路，开到帐篷"
	if phase=="B":title="我来试试，看看哪里变了"
	if phase=="D":title="修好啦！试一试，或换一件"
	hub.prompt(title,{"A":1,"B":2,"C":3,"D":3}[phase],3)

func _refresh() -> void:
	place.build(bench)
	stage.display(bench,place,phase=="D")
	awake=true
	queue_redraw()

func _cancel() -> void:
	pressed=Layout.EMPTY
	moved=false
	stage.drop()
	awake=true

func _clear() -> void:
	_cancel()
	selected=Layout.EMPTY
	tip=[]
	tip_time=0
	wrong=Layout.EMPTY
	wrong_time=0
	idle=0
	showed=false
	since_copy=0

func _copy() -> void:
	_clear()
	phase="B"
	pupil=Bench.new(bench.world,bench.example,true)
	plan=pupil.lesson_from(bench)
	watch=0
	stage.succeed()
	_prompt()
	hub.sequence([_line(Lines.COPY),_line(Lines.TRY)])
	if not hub.motion:_finish_copy(false)

func _new_toy() -> void:
	if bench.second:return
	stage.remember()
	bench=pupil
	_refresh()

func _finish_copy(sound:bool) -> void:
	if phase!="B":return
	_new_toy()
	bench.follow(plan)
	phase="C"
	since_copy=1.6
	_refresh()
	stage.land(plan.act.y)
	_prompt()
	if sound:hub.fx(Bench.SOUND[bench.world])

func _finish() -> void:
	if done_once:return
	done_once=true
	phase="D"
	_clear()
	_refresh()
	stage.succeed()
	_prompt()
	repeat_guard=.26
	hub.fx("win")
	hub.cheer()
	hub.sequence([_line(Lines.FOUND),Lines.CUES.again])
	hub.taught()

func _point(speak:bool) -> void:
	tip=place.path(bench,bench.suggest())
	if bench.world==Bench.CART and not bench.second and bench.changed==0:tip[0]=tip[1]
	tip_time=3.8
	if not speak:return
	var cues:=[Lines.CUES.camp if _camp() else _line(Lines.TRY if phase=="C" else Lines.SHOW)]
	if bench.mode==Bench.Rule.SWAP:cues.append(Lines.CUES.swap)
	elif bench.mode==Bench.Rule.LEVEL:cues.append(Lines.CUES.move)
	elif bench.mode==Bench.Rule.FIT and bench.world not in [Bench.CART,Bench.CAMP]:cues.append(Lines.CUES.pick)
	elif bench.mode in [Bench.Rule.POP,Bench.Rule.LIGHT,Bench.Rule.ADD]:cues.append(Lines.Course.NUM[bench.goal])
	elif bench.mode==Bench.Rule.HOUR:cues.append(_time(bench.goal))
	if not bench.prior.is_empty():cues.append(Lines.CUES.undo)
	hub.sequence(cues)

func _time(half:int) -> String:
	return Lines.Course.clock_line(posmod(half/2-1,12)+1,30*(half%2))

func hint() -> void:
	if not active:return
	_clear()
	if phase=="B":_finish_copy(false)
	if phase=="D":
		var cues:=[Lines.CUES.play,Lines.CUES.again] if hub.motion else [Lines.CUES.again]
		hub.sequence(cues)
		tip=[Layout.ANOTHER,Layout.ANOTHER]
		tip_time=3.8
	else:_point(true)
	_prompt()

func _issue(code:String,spot:int) -> void:
	selected=Layout.EMPTY
	wrong=spot
	wrong_time=.65
	hub.fx("soft")
	hub.say(Lines.CUES[code])
	_point(false)

func _apply(a:Vector2i) -> void:
	var before:=bench.mode
	var at:=place.point(a.y)
	var shift:=Vector2.ZERO
	var swap:=Stage.NONE
	if before in [Bench.Rule.SAIL,Bench.Rule.MEASURE]:shift=place.point(bench.value)-at
	elif before==Bench.Rule.SWAP:
		shift=place.point(a.x)-at
		swap=a.x
	var reason:=bench.perform(a)
	if reason!="":
		_issue(reason,a.y)
		return
	_clear()
	if hub.motion:hub.spark(at)
	if bench.finished():
		if phase=="A":
			_refresh()
			hub.fx(Bench.SOUND[bench.world])
			_copy()
		elif phase=="C":_finish()
		if phase in ["B","D"]:stage.land(a.y,shift,swap)
		return
	_refresh()
	_prompt()
	if before!=bench.mode:
		hub.fx("roll")
		hub.say(Lines.CUES.camp)
		return
	stage.land(a.y,shift,swap)
	hub.fx("roll" if _camp() else Bench.SOUND[bench.world])
	# 完整问题还在播放时，让它说完。以后每次动作都可听见新的数量或钟点。
	if not hub.speaking():
		match bench.mode:
			Bench.Rule.HOUR:hub.say(_time(bench.value))
			Bench.Rule.LIGHT,Bench.Rule.POP,Bench.Rule.ADD:hub.say(Lines.Course.NUM[bench.value])
			Bench.Rule.DIVIDE:hub.say(Lines.Course.NUM[bench.cells[a.y]])
			Bench.Rule.FIT:
				if bench.world in [Bench.CART,Bench.HARES,Bench.CAMP]:
					hub.say(Lines.Course.NUM[bench.cells.size()-bench.cells.count(-1)])
			Bench.Rule.GAP:hub.say(Lines.Course.NUM[bench.value])

func _select(key:int) -> void:
	selected=Layout.EMPTY if key==selected else key
	hub.fx("tap")
	if bench.world==Bench.TRAIN and selected>=0 and selected<Layout.TRAY:
		hub.say(Lines.Course.NUM[bench.cells[selected]])
	if selected>=Layout.TRAY:
		if bench.mode==Bench.Rule.FIT and bench.aim.is_empty():
			for i in bench.cells.size():
				if bench.issue(Vector2i(selected-Layout.TRAY,i))=="":
					tip=[place.point(selected),place.point(i)]
					tip_time=2.6
					break

func _tap(key:int) -> void:
	match key:
		Layout.HINT:hint()
		Layout.MEMORY:
			stage.recall()
			var replay:=[_line(Lines.TITLE),Lines.CUES.remember]
			if phase=="C":replay.append(_line(Lines.COPY))
			hub.sequence(replay)
		Layout.PLAY:
			stage.succeed()
			hub.fx("toy")
			hub.say(_line(Lines.FOUND))
		Layout.AGAIN:
			if repeat_guard<=0:
				hub.fx("page")
				_start(bench.world,(bench.example+1)%3)
		Layout.UNDO:
			if bench.undo():
				_clear()
				_refresh()
				_prompt()
				hub.fx("tidy")
				hub.say(Lines.CUES.back)
		_:
			if key>=Layout.TRAY:
				if bench.mode==Bench.Rule.ADD:_apply(Vector2i(key-Layout.TRAY,0))
				elif selected>=0 and selected<Layout.TRAY:_apply(Vector2i(key-Layout.TRAY,selected))
				else:_select(key)
			elif key>=0:
				match bench.mode:
					Bench.Rule.FIT,Bench.Rule.DIVIDE:
						if bench.mode==Bench.Rule.FIT and bench.cells[key]>=0:_issue("occupied",key)
						elif selected>=Layout.TRAY:_apply(Vector2i(selected-Layout.TRAY,key))
						elif bench.aim.is_empty():_apply(Vector2i(0,key))
						else:_select(key)
					Bench.Rule.ADD:_apply(Vector2i(0,key))
					Bench.Rule.LEVEL,Bench.Rule.SWAP:
						if key<bench.locked:_issue("fixed",key)
						elif selected==Layout.EMPTY or selected==key:_select(key)
						else:_apply(Vector2i(selected,key))
					_:_apply(Vector2i(-1,key))

func _draggable(key:int) -> bool:
	if key>=Layout.TRAY:return true
	if key<0:return false
	match bench.mode:
		Bench.Rule.SWAP,Bench.Rule.LEVEL:return key>=bench.locked
		Bench.Rule.SAIL:return key==bench.value
		Bench.Rule.REFLECT:return key in bench.marks
		Bench.Rule.MEASURE:return true
		_:return false

func _drag(key:int,to:int) -> void:
	if key>=Layout.TRAY:_apply(Vector2i(key-Layout.TRAY,to))
	elif bench.mode in [Bench.Rule.SWAP,Bench.Rule.LEVEL]:
		if key!=to:_apply(Vector2i(key,to))
	elif bench.mode==Bench.Rule.REFLECT:
		if to!=bench.opposite(key):_issue("mirror",to)
		else:_apply(Vector2i(-1,to))
	elif bench.mode in [Bench.Rule.SAIL,Bench.Rule.MEASURE]:_apply(Vector2i(-1,to))

func touch(kind:String,p:Vector2) -> void:
	if not active:return
	if kind=="cancel":
		_cancel()
		selected=Layout.EMPTY
		return
	if phase=="B":
		if kind=="down" and not hub.speaking():hub.say(Lines.CUES.watch)
		return
	if kind=="down":
		_cancel()
		pressed=place.hit(bench,p,phase=="D")
		finger=p
		origin=p
		if pressed==Layout.EMPTY:return
		idle=0
		showed=false
		tip_time=0
		wrong_time=0
		since_copy=0
		return
	if pressed==Layout.EMPTY:return
	finger=p
	if p.distance_to(origin)>27:moved=true
	if kind=="move":
		if moved and _draggable(pressed):
			if bench.mode==Bench.Rule.MEASURE:
				var base:=place.point(bench.value)
				stage.drag(bench.value,base,Vector2(p.x,base.y))
			elif bench.mode!=Bench.Rule.REFLECT:stage.drag(pressed,place.point(pressed),p)
		return
	if kind!="up":return
	var key:=pressed
	var dragging:=moved and _draggable(key)
	var stayed:=not moved or origin.distance_to(p)<42
	_cancel()
	if not Layout.PORT.has_point(p):
		selected=Layout.EMPTY
		return
	if dragging and not stayed:
		var to:=place.cell(p,22)
		if to>=0:_drag(key,to)
		else:selected=Layout.EMPTY
	elif stayed and place.hit(bench,p,phase=="D")==key:_tap(key)

func tick(dt:float) -> void:
	if not active:return
	if phase=="B":
		watch+=dt
		if watch>=SHOW or not hub.motion:_finish_copy(true)
		elif watch>=CHANGE:_new_toy()
	if phase in ["A","C"] and pressed==Layout.EMPTY and tip_time<=0 and not hub.speaking():
		idle+=dt
		if idle>7.5:
			showed=true
			idle=0.0
			_point(false)
	if motion!=hub.motion:
		motion=hub.motion
		_cancel()
		selected=Layout.EMPTY
	tip_time=maxf(0,tip_time-dt)
	wrong_time=maxf(0,wrong_time-dt)
	since_copy=maxf(0,since_copy-dt)
	repeat_guard=maxf(0,repeat_guard-dt)
	stage.tick(self,dt,awake)
	awake=false

func back() -> bool:
	if not active:return false
	var local:=pressed!=Layout.EMPTY or selected!=Layout.EMPTY
	suspend()
	return local

func suspend() -> void:
	if not active:return
	_clear()
	if phase=="B":_finish_copy(false)
	stage.still()

func leave() -> void:
	if not active:return
	active=false
	_cancel()
	stage.release()
	hub=null

func _draw() -> void:
	if active and bench!=null:
		stage.draw(self)
		painter.draw(self)
