extends "res://common/surface.gd"
## 小画师的魔法笔。左边两笔是教学，右边的手势才是迁移。两边都可以重新画。
## 只有成功抬手才替换笔迹。示范、暂离、回放、换色和伙伴的预演都不会发放徽记。
const Lines = preload("res://paint/coach/lines.gd")
const Table = preload("res://paint/coach/table.gd")
const Examples = preload("res://paint/coach/examples.gd")
const Pupil = preload("res://paint/coach/pupil.gd")
const Pigment = preload("res://paint/pigment.gd")
const Stage = preload("res://paint/coach/stage.gd")
const Front = preload("res://paint/coach/front.gd")
const MAX_HISTORY := 16
const CUE_TIME := 2.2

var hub
var world:=0
var row: Array
var swapped:=false
var awarded:=false
var toys: Array
var marks:=[]
var route:=PackedVector2Array()
var picture:=[]
var previous:=[]
var guide_path:=PackedVector2Array()
var history:=[]
var swatch:=0
var color:=Color.WHITE
var broad:=false
var chosen_color:=false
var chosen_size:=false
var edit:=0
var pressed:=Table.NONE
var contact_start:=Vector2.ZERO
var finger:=Vector2.ZERO
var draft:=PackedVector2Array()
var preview:=[]
var hover:=Table.NONE
var motion:=true
var cue:=0.0
var playback:=1.0
var both:=false
var _duration:=1.0
var _help:=0
var _dirty:=false
var _dragged_paint:=false
var _idle:=0.0
var _reminded:=false
var stage: Stage
var front: Front

func setup(host,lesson: Dictionary) -> void:
	hub=host
	world=clampi(int(lesson.get("world_index",0)),0,Lines.ISLANDS.size()-1)
	row=Lines.ISLANDS[world]
	awarded=false
	swapped=false
	motion=hub.motion
	if stage==null:
		stage=Stage.new()
		add_child(stage)
		front=Front.new()
		add_child(front)
	front.accent=accent
	front.bind(self)
	_new_pair()

func _new_pair() -> void:
	_cancel_touch()
	_stop_show()
	marks=[]
	history=[]
	route=PackedVector2Array()
	edit=0
	chosen_color=false
	chosen_size=false
	_set_brush(0)
	toys=[2*world+int(swapped),2*world+int(not swapped)]
	stage.set_pair(toys)
	_refresh()
	hub.sequence([Lines.HELP.new if awarded else row[Lines.ASK],row[Lines.FIRST]])

func step() -> int:
	return 3 if not route.is_empty() else marks.size()

func diagnostic() -> String:
	return "pc%02d%s-%d-%d"%[world+1,"b" if swapped else "a",step(),int(awarded)]

func brush_width() -> float:
	return Table.BIG if broad else Table.SMALL

func _set_brush(which: int) -> void:
	if not chosen_color:
		swatch=Examples.START_COLORS[world][which]
		color=Pigment.PALETTE[Lines.PAINTS[swatch]]
	if not chosen_size:broad=Examples.use_wide(world,which)

func _line() -> String:
	return [row[Lines.FIRST],row[Lines.SECOND],row[Lines.TRY],Lines.HELP.more][step()]

func _refresh(animate: bool = false) -> void:
	var side:=Table.LEFT if marks.size()<2 else Table.RIGHT
	guide_path=Examples.demo(world,marks,toys[side]) if route.is_empty() else PackedVector2Array()
	previous=picture if animate and motion else []
	if route.is_empty():picture=Pupil.rehearsal(world,marks,toys[1])
	else:picture=Pupil.transfer(world,marks,route,toys[1])
	hub.prompt(_line(),mini(step()+1,3),3)
	_help=0
	_idle=0
	_reminded=false
	cue=0 if motion and route.is_empty() else 1
	front.picture_changed()
	_begin_show(animate,false)

func _begin_show(animate: bool,replay: bool) -> void:
	stage.settle()
	if replay:previous=[]
	both=motion and replay and not marks.is_empty()
	_duration=(1.3 if marks.size()==2 else .72)+(1.12 if both else 0.0)
	playback=0.0 if motion and animate else 1.0
	front.queue_redraw()

func _stop_show() -> void:
	stage.settle()
	previous=[]
	playback=1.0
	cue=1.0
	both=false

func _remember() -> void:
	# 笔迹一旦落定只读。撤销只需保存少量引用，反复换颜色也不会复制整个画面。
	history.append([marks.duplicate(),route,swatch,color,broad,chosen_color,chosen_size,edit])
	if history.size()>MAX_HISTORY:history.pop_front()

func _undo() -> void:
	if history.is_empty():
		hint()
		return
	var snapshot: Array=history.pop_back()
	marks=snapshot[0]
	route=snapshot[1]
	swatch=snapshot[2]
	color=snapshot[3]
	broad=snapshot[4]
	chosen_color=snapshot[5]
	chosen_size=snapshot[6]
	edit=snapshot[7]
	_refresh()
	hub.fx("erase")
	hub.sequence([Lines.HELP.back,_line()])

func _nearest(q: Vector2) -> int:
	var closest:=INF
	var index:=edit
	for i in marks.size():
		var mark: Dictionary=marks[i]
		var previous_point: Vector2=mark.path[0]
		for p in mark.path:
			var line: Vector2=p-previous_point
			var t:=clampf((q-previous_point).dot(line)/maxf(.001,line.length_squared()),0,1)
			var d: float=q.distance_to(previous_point+line*t)-mark.width*.5
			if d<closest:
				index=i
				closest=d
			previous_point=p
	return index

func _teach(path: PackedVector2Array) -> void:
	var count:=marks.size()
	var target:=count if count<2 else _nearest(path[0])
	# 教过两笔后，轻点可拿起原来的那支笔重新调色。拖动才会覆盖已有的线。
	if count==2 and Pupil.along(path)<10.0:
		edit=target
		color=marks[edit].tone
		swatch=Lines.PAINTS.find(Pigment.PALETTE.find(color))
		broad=marks[edit].width==Table.BIG
		hub.say(_line())
		hub.fx("tap")
		cue=0.0 if motion and route.is_empty() else 1.0
		front.queue_redraw()
		return
	_remember()
	var next:=Pupil.stroke(path,color,brush_width())
	if count<2:marks.append(next)
	else:marks[target]=next
	edit=target
	if count==0:_set_brush(1)
	_refresh(true)
	hub.fx("stamp" if path.size()==1 else "brush")
	if count==1:hub.sequence([row[Lines.FOUND],row[Lines.TRY]])
	else:hub.say(_line())

func _apply(path: PackedVector2Array) -> void:
	# 同一位置反复轻点只重演刚才的画法，不把孩子已有的撤销记录挤走。
	if not route.is_empty() and route==path:
		_begin_show(true,false)
		hub.fx("paint")
		return
	var fresh:=route.is_empty()
	_remember()
	route=path
	_refresh(true)
	hub.fx("paint")
	if fresh:
		hub.say(row[Lines.END])
		if motion:hub.spark(Table.CENTERS[1]+path[-1])
		if not awarded:
			# 保存由主控接手。先锁定本次教学，返回、撤销或换位都不能重复触发。
			awarded=true
			hub.taught()
		elif motion:hub.cheer()

func _redip() -> void:
	if marks.size()==2:
		marks[edit]=Pupil.stroke(marks[edit].path,color,brush_width())
		_refresh()
	else:front.queue_redraw()

func _paint(first: int,last: int) -> void:
	var a: int=Lines.PAINTS[first]
	var b: int=Lines.PAINTS[last]
	var next:=Pigment.blend(Pigment.PALETTE[a],Pigment.PALETTE[b])
	if marks.size()==2 and next!=color:_remember()
	chosen_color=true
	color=next
	if first==last:
		swatch=first
		hub.say(Lines.HELP.same if _dragged_paint else Lines.Colors.COLORS[a])
		hub.fx("tap")
	else:
		swatch=-1
		var pair:=Lines.Colors.key(a,b)
		hub.say(Lines.Colors.MIXES[pair][2] if Lines.Colors.MIXES.has(pair) else Lines.HELP.blend)
		hub.fx("mix")
	_redip()

func _action(key: int) -> void:
	match key:
		Table.THIN,Table.THICK:
			if marks.size()==2 and broad!=(key==Table.THICK):_remember()
			chosen_size=true
			broad=key==Table.THICK
			hub.fx("tap")
			hub.say(Lines.HELP.big if broad else Lines.HELP.small)
			_redip()
		Table.UNDO:_undo()
		Table.REPLAY:
			# 重听问题、发现和结尾也可点这支小三角，不要求孩子先找到顶栏的喇叭。
			match step():
				0:hub.sequence([row[Lines.ASK],row[Lines.FIRST]])
				1:hub.sequence([Lines.HELP.rewind,row[Lines.SECOND]])
				2:hub.sequence([row[Lines.FOUND],row[Lines.TRY]])
				_:hub.sequence([Lines.HELP.rewind,row[Lines.END]])
			cue=0.0 if motion and route.is_empty() else 1.0
			_begin_show(not marks.is_empty(),true)
		Table.SWAP:
			if step()==3:
				swapped=not swapped
				hub.fx("page")
				_new_pair()
			else:hint()

func _cancel_touch() -> void:
	pressed=Table.NONE
	hover=Table.NONE
	draft=PackedVector2Array()
	preview=[]
	_dirty=false
	if front!=null:front.queue_redraw()

func _sample(p: Vector2,finish: bool) -> void:
	if pressed==Table.RIGHT and marks.size()<2:return
	var width:=brush_width() if pressed==Table.LEFT else 10.0
	var point:=Table.local(p,pressed,toys[pressed],width)
	var n:=draft.size()
	Table.append_sample(draft,point,finish)
	_dirty=_dirty or (pressed==Table.RIGHT and n!=draft.size())
	front.queue_redraw()

func _lift(key: int,path: PackedVector2Array) -> void:
	if key==Table.LEFT:_teach(path)
	elif marks.size()==2:_apply(path)
	else:
		# 先碰到了伙伴的玩具，只让小笔指回左边，不留下错误或扣分。
		cue=0.0 if motion and route.is_empty() else 1.0
		hub.sequence([Lines.HELP.first if marks.is_empty() else Lines.HELP.second,_line()])
		front.queue_redraw()

func touch(kind: String,p: Vector2) -> void:
	if hub==null:return
	if kind=="cancel" or not p.is_finite():
		_cancel_touch()
		return
	if kind=="down":
		if pressed!=Table.NONE:return
		pressed=Table.contact(p)
		if pressed==Table.NONE:return
		_stop_show()
		_idle=0.0
		_dragged_paint=false
		contact_start=p
		finger=p
		if pressed in [Table.LEFT,Table.RIGHT]:_sample(p,false)
		else:
			hover=pressed
			front.queue_redraw()
		return
	if pressed==Table.NONE or kind not in ["move","up"]:return
	finger=p
	var key:=pressed
	if key in [Table.LEFT,Table.RIGHT]:
		if not Table.on_stage(p,key):
			_cancel_touch()
			return
		_sample(p,kind=="up")
		if kind=="up":
			var path:=draft
			_cancel_touch()
			_lift(key,path)
		return
	hover=Table.contact(p)
	if key>=Table.PAINT and key<Table.THIN:
		if p.y<564 or p.y>697 or p.x<24 or p.x>614:
			_cancel_touch()
			return
		if hover>=Table.PAINT and hover<Table.THIN and hover!=key:_dragged_paint=true
		if kind=="up":
			var destination:=hover
			_cancel_touch()
			if destination>=Table.PAINT and destination<Table.THIN:_paint(key-Table.PAINT,destination-Table.PAINT)
	else:
		if hover!=key or p.distance_to(contact_start)>45:
			_cancel_touch()
			return
		if kind=="up":
			_cancel_touch()
			_action(key)
	front.queue_redraw()

func hint() -> void:
	if hub==null:return
	_cancel_touch()
	cue=0.0 if motion and route.is_empty() else 1.0
	var suggestions: Array
	match step():
		0:suggestions=["tap","mix","size"]
		1:suggestions=["tap","size","undo"]
		2:suggestions=["tap","undo","again"]
		_:suggestions=["turn","again","undo"]
	hub.sequence([_line(),Lines.HELP[suggestions[_help%suggestions.size()]]])
	_help+=1
	_idle=0.0
	_reminded=true
	_begin_show(not marks.is_empty(),step()==3)

func tick(dt: float) -> void:
	if hub==null:return
	if motion!=hub.motion:
		motion=hub.motion
		_stop_show()
		front.queue_redraw()
	if _dirty:
		# 一帧内的拖动只合并计算最后一次路径。不在渲染回调中分析笔迹或分配纹理。
		preview=Pupil.transfer(world,marks,draft,toys[1])
		_dirty=false
		front.queue_redraw()
	if pressed!=Table.NONE:return
	if motion and stage.play.advance(dt):
		stage.pose()
		front.queue_redraw()
	if motion and (cue<1.0 or playback<1.0):
		var painting:=playback<1.0
		# 第三次指路的手势等小笔示范完再从头走，孩子随时可提前接手。
		if not painting or (step()!=2 and not both):cue=minf(1,cue+dt/CUE_TIME)
		playback=minf(1,playback+dt/_duration)
		if painting and playback>=1.0:
			previous=[]
			if step()==3:stage.play.begin(world,route)
		front.queue_redraw()
	if not _reminded and step()<3:
		_idle+=dt
		if _idle>=9.0 and not hub.speaking():
			_reminded=true
			cue=0.0 if motion and route.is_empty() else 1.0
			front.queue_redraw()
			hub.sequence([_line(),Lines.HELP.tap])

func suspend() -> void:
	_cancel_touch()
	_stop_show()
	_idle=0.0

func back() -> bool:
	suspend()
	return false

func leave() -> void:
	if hub==null:return
	suspend()
	hub=null
	stage.stop()
	front.bind(null)
