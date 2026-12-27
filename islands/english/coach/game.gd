extends "res://common/surface.gd"
## 只有导演台提交教学结果。提示、重听、换演员和回放都不能直接获得徽记。
const Reel=preload("res://english/coach/reel.gd")
const Lines=Reel.Lines
const Part=Reel.Part
const Plan=preload("res://english/coach/plan.gd")
const Finger=preload("res://english/coach/finger.gd")
const Speech=preload("res://english/duet/speech.gd")
const View=preload("res://english/coach/view.gd")
var hub
var mode:="coach"
var m:=Reel.new()
var plan:=Plan.new()
var hand:=Finger.new()
var speech:=Speech.new()
var view
var disposed:=true
var motion:=true
var idle:=0.0
var age:=9.0
var cue_age:=0.0
var assisted:=false
var prompted:=false
var performer:=-1
var start_pose:=Vector2.ZERO
var playing:=false
var film:=[]
var poses:=[]
var release:=Vector2.ZERO
var release_pose:=Vector2.ZERO
var release_progress:=0.0
var dropped:=false
var cue:=[Vector2.ZERO,Vector2.ZERO]
var left_ear:=true

func setup(host,lesson:Dictionary) -> void:
	if not disposed:leave()
	hub=host
	disposed=false
	motion=bool(hub.motion)
	speech.hub=hub
	m.start(int(lesson.get("world_index",0)))
	if is_inside_tree() and DisplayServer.get_name()!="headless":view=View.new()
	_fresh()
	speech.play([Lines.INTRO,m.guide()])

func _fresh() -> void:
	hand.clear()
	speech.echo.clear()
	performer=-1
	start_pose=Vector2.ZERO
	age=9
	left_ear=true
	dropped=false
	poses=[]
	playing=false
	film.clear()
	_scene()

func _scene() -> void:
	plan.configure(m.world,m.staged(),m.number)
	_prompt()
	if view!=null:view.build(self)

func _prompt() -> void:
	if m.part==Part.EDIT:cue=[Plan.FRAMES[0],Plan.PROJECTOR]
	else:cue=plan.hint_path(m.hint_side(),m.last)
	if plan.way==Plan.Way.FACE and not left_ear and m.last==1 and m.part!=Part.EDIT:cue[0]=plan.mirror()
	hub.prompt(m.guide(),mini(m.part+1,4),4)
	idle=0
	cue_age=0
	prompted=false
	assisted=false
	queue_redraw()

func show_glove() -> bool:
	if playing or not hand.key.is_empty():return false
	if m.part==Part.ENCORE and not assisted:return false
	if not motion:return true
	return cue_age<3.6

func glove() -> Vector2:
	if not motion:return cue[0]
	var t:=fmod(cue_age,1.8)
	var u:=smoothstep(.25,1.23,t)
	return cue[0].lerp(cue[1],u)+Vector2.UP*sin(u*PI)*10

func diagnostic() -> String:
	return m.flag()+(".film" if playing else "")

func echo_line() -> Dictionary:
	if disposed:return {}
	if not speech.echo.is_empty():return speech.echo.duplicate()
	if not poses.is_empty():
		var key:String=poses[0][0]
		return {"key":key,"text":key.get_slice("|",1) if key.contains("|") else key,"zh":poses[0][1]}
	return {}

func suspend() -> void:
	if disposed:return
	_cancel()
	_stop_movie()
	speech.stop(true)
	idle=0
	prompted=false
	if view!=null:view.wake(self)

func leave() -> void:
	if disposed:return
	disposed=true
	hand.clear()
	film.clear()
	playing=false
	speech.stop(true)
	speech.echo.clear()
	if view!=null:view.dispose()
	view=null

func back() -> bool:
	if disposed:return false
	_cancel()
	if playing:
		_stop_movie()
		speech.stop(true)
		_prompt()
		return true
	return false

func _cancel() -> void:
	hand.clear()
	if view!=null:view.wake(self)
	queue_redraw()

func hint() -> void:
	if disposed:return
	_cancel()
	_stop_movie()
	_help(false)

func _help(recover:bool) -> void:
	assisted=true
	cue_age=0
	idle=0
	prompted=true
	var guide:=[m.guide()]
	if recover:guide.push_front(Lines.WAIT)
	elif m.part==Part.ENCORE:guide.append(Lines.PLAY)
	speech.play(guide)
	if view!=null:view.wake(self)
	queue_redraw()

func tick(dt:float) -> void:
	if disposed:return
	var changed:=motion!=bool(hub.motion)
	motion=bool(hub.motion)
	age+=dt
	cue_age+=dt
	if speech.tick(dt) or changed:
		queue_redraw()
		if view!=null:view.wake(self)
	if hand.key=="" and not speech.active and not hub.speaking():
		if playing:
			if film.is_empty():_stop_movie()
			else:_screen(film.pop_front())
		else:
			idle+=dt
			if idle>6 and not prompted and m.part!=Part.ENCORE:_help(false)
	if view!=null:view.tick(self,dt)

func touch(kind:String,p:Vector2) -> void:
	if disposed:return
	if kind=="cancel":
		_cancel()
		return
	match kind:
		"down":
			if playing:_stop_movie()
			hand.down(plan,m,p)
			idle=0
		"move":hand.update(plan,m,p)
		"up":
			hand.update(plan,m,p)
			var held:=hand.key=="prop" and hand.moving() and hand.accepted
			if held:
				# 保存提起手指前的真实开度。门、车、窗盖只补足剩下那段，不回到出发点。
				release=p
				release_pose=weights()
				release_progress=hand.progress
			if plan.way==Plan.Way.FACE and hand.key=="prop" and hand.accepted and hand.side==1:
				left_ear=hand.left_ear
			var result:=hand.release(plan,m)
			if not result.is_empty():_dispatch(result[0],result[1],held)
	if not disposed and view!=null:view.wake(self)
	queue_redraw()

func _dispatch(key:String,index:int,held:bool) -> void:
	match key:
		"guide":_help(true)
		"actor":
			if poses.is_empty():_help(false)
			else:speech.play([poses[0 if index==m.lead() else 1]])
		"prop":_act(index,held)
		"frame":
			if m.part in [Part.EDIT,Part.STAGE]:
				if m.cut(index):
					performer=-1
					start_pose=Vector2.ZERO
					_scene()
				else:_prompt()
				_screen(m.opening,[m.guide()])
			else:
				m.perform(m.order[index])
				_prompt()
				_screen(m.last)
		"listen":
			if poses.is_empty():_help(false)
			else:_screen(performer)
		"projector":
			if m.part==Part.ENCORE:
				playing=true
				film=[m.last]
				_screen(1-m.last)
			elif m.part==Part.EDIT or performer<0:_help(false)
			else:_screen(performer)
		"again":
			if m.part!=Part.ENCORE:
				_help(false)
				return
			m.another()
			_fresh()
			hub.fx("page")
			speech.play([Lines.NEXT if Lines.reel_count(m.world)>1 else Lines.AGAIN,m.guide()])

func _act(side:int,held:bool) -> void:
	var before:=m.part
	var earned:=m.perform(side)
	_prompt()
	var repeat_side:bool=before==m.part and m.part==Part.COMPARE
	var after:=[]
	if m.part!=Part.ENCORE:
		if repeat_side:after.append(Lines.TAKE)
		else:after.append(m.guide())
	elif earned:after.append(Lines.ENCORE)
	_screen(side,after,held,not repeat_side)
	if earned:
		hub.cheer()
		# 先起头本幕对话，主控得以等候它说完，再播统一的纪念提示。
		hub.taught()

func _screen(side:int,after:Array=[],held:bool=false,include_word:bool=true) -> void:
	dropped=held
	start_pose=release_pose if held else weights()
	performer=side
	age=0.0
	idle=0
	poses=m.dialogue(side)
	var words:=[]
	if include_word and m.world>=15 and not m.staged():words.append(m.pair[side][5])
	speech.play(words+poses+after)
	hub.fx(plan.fx[side])
	if motion:hub.spark(plan.mirror() if plan.way==Plan.Way.FACE and side==1 and not left_ear else plan.target[side])
	if view!=null:view.wake(self)
	queue_redraw()

func _stop_movie() -> void:
	if not playing:return
	if speech.active:speech.stop(true)
	playing=false
	film.clear()
	performer=m.last
	poses=m.dialogue(performer)
	start_pose=_one(performer)
	age=9
	if view!=null:view.wake(self)
	queue_redraw()

static func _one(side:int) -> Vector2:
	if side<0:return Vector2.ZERO
	return Vector2.RIGHT if side==0 else Vector2.DOWN

func weights() -> Vector2:
	var final:=_one(performer)
	var now:=start_pose.lerp(final,smoothstep(0,.48,age)) if motion else final
	if hand.key=="prop" and hand.moving() and hand.side>=0:
		return now.lerp(_one(hand.side),hand.progress)
	return now

func _draw() -> void:
	if not disposed and view!=null:view.paint(self)
