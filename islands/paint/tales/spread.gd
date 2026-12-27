extends "res://common/surface.gd"

## 一本书只有当前跨页占用节点。主控负责旁白和翻页，画室只处理纸内手势和本页笔迹。
const Scripts = preload("res://paint/tales/scripts.gd")
const Brush = preload("res://paint/tales/brush.gd")
const InkView = preload("res://paint/tales/ink_view.gd")
const Guides = preload("res://paint/tales/guides.gd")
const Actor = preload("res://paint/tales/paper_actor.gd")
const SHEETS := [
	preload("res://paint/tales/river.gd"),
	preload("res://paint/tales/woods.gd"),
	preload("res://paint/tales/city.gd"),
	preload("res://paint/tales/dreams.gd")
]
const PAGE := Rect2(160,166,960,343)
var reader
var sheet
var brush := Brush.new()
var drawing := InkView.new()
var fixed_ink: InkView
var moving_page: Node2D
var preview := InkView.new()
var guide := Guides.new()
var actors := []
const PAPER_BUDGET:=650000
var input_line := []
var pressed := -1
var idle := 0.0
var moment := 0.0
var elapsed := -1.0
var redraw_delay := 0.0
var described := false

func setup(host, world: int, page: int, _script_data: Dictionary, saved: Dictionary) -> void:
	reader=host
	sheet=SHEETS[world/5].new()
	sheet.id=Scripts.TALES[world][0]+"/"+str(page)
	sheet.build(world,page)
	sheet.complete()
	brush.init(sheet,saved)
	elapsed=5.0 if brush.is_done() else -1.0
	var panels:=[]
	for piece in sheet.layers:
		var carry_ink: bool=piece.ink and not piece.effect.is_empty()
		var cutout
		if not piece.art.is_empty() or carry_ink:
			cutout=Actor.new()
			cutout.build(piece,sheet)
			add_child(cutout)
			if cutout.art.size()>=9:panels.append(cutout)
			if not piece.effect.is_empty():
				actors.append(cutout)
				if brush.is_done():cutout.follow(brush)
				if cutout.goal<0:cutout.pose(moment,elapsed,reader.motion)
		if piece.ink:
			drawing.sheet=sheet
			drawing.pictures=brush.pictures
			if carry_ink:
				moving_page=cutout
				drawing.paper_side=1
				cutout.add_child(drawing)
				fixed_ink=InkView.new()
				fixed_ink.sheet=sheet
				fixed_ink.pictures=brush.pictures
				fixed_ink.stamps=drawing.stamps
				fixed_ink.paper_side=-1
				add_child(fixed_ink)
			else:add_child(drawing)
			preview.sheet=sheet
			preview.stamps=drawing.stamps
			add_child(preview)
	if is_inside_tree():
		# 先保留笔触最密的纸片。每页最多四张，超额的纸片沿用原矢量画法。
		panels.sort_custom(func(a,b):return a.art.size()>b.art.size())
		var budget:=PAPER_BUDGET
		var remaining:=4
		for panel in panels:
			var cost:int=ceili(panel.print_area.get_area())
			if cost<=0 or budget<cost:continue
			budget-=cost
			panel.imprint()
			remaining-=1
			if remaining==0:break
	guide.brush=brush
	guide.sheet=sheet
	guide.dynamic=reader.motion
	guide.arrange()
	add_child(guide)
	if is_inside_tree():
		guide.imprint()
		drawing.refresh()
		if fixed_ink!=null:fixed_ink.refresh()
	_respond(true)

func _respond(restore: bool = false) -> void:
	for actor in actors:
		if actor.goal<0:continue
		if brush.progress[actor.goal]<actor.amount:
			actor.local_time=-1.0
		elif actor.local_time<0:
			actor.local_time=5.0 if restore or not reader.motion else 0.0
		actor.pose(moment,actor.local_time,reader.motion)

func tick(dt: float) -> void:
	if reader==null or not is_finite(dt) or dt<=0:return
	moment=fposmod(moment+dt,TAU*240)
	if elapsed>=0:elapsed+=dt
	for actor in actors:
		var local := elapsed
		if actor.goal>=0:
			if actor.local_time>=0:actor.local_time+=dt
			local=actor.local_time
		if local<0:continue
		# 按下时纸偶回到平放位置，笔尖仍准确跟随孩子的手。
		var animate: bool=reader.motion and (actor!=moving_page or input_line.is_empty())
		actor.pose(moment,local if animate else 5.0,animate)
	if guide.attention<0 and input_line.is_empty() and pressed<0 and not reader.speaking() and not finished():
		idle+=dt
		if idle>=8.0:
			guide.attention=0.0
			idle=0.0
			described=true
	if guide.attention>=0:
		guide.attention+=dt
		if guide.attention>=4.0:guide.attention=-1.0
	guide.dynamic=reader.motion
	guide.phase=moment
	redraw_delay-=dt
	if not finished() and redraw_delay<=0:
		guide.queue_redraw()
		redraw_delay=.043 if reader.motion else .24

func touch(kind: String, p: Vector2) -> void:
	if kind=="cancel" or not p.is_finite():
		cancel()
		return
	match kind:
		"down":
			cancel()
			if not PAGE.has_point(p):return
			idle=0
			described=false
			guide.attention=-1.0
			pressed=Guides.button(p)
			if pressed>=0:
				guide.press=pressed
				guide.update_tools()
			elif not brush.full():
				input_line=[brush.tool,Brush.pack(p)]
				if moving_page!=null:moving_page.pose(moment,elapsed,false)
				guide.inking=true
				guide.queue_redraw()
				_preview()
		"move":
			if input_line.is_empty() or not PAGE.has_point(p) or Guides.button(p)>=0:return
			brush.extend(input_line,p)
			_preview()
		"up":
			if not PAGE.has_point(p):
				if not input_line.is_empty() and input_line.size()>=3:
					var clamped:=p.clamp(Vector2(240,PAGE.position.y+2),PAGE.end-Vector2(2,2))
					brush.extend(input_line,clamped)
					var line := input_line
					cancel()
					if not _finish(line) and not finished():
						guide.attention=0.0
						reader.fx("soft")
					return
				cancel()
				return
			if pressed>=0:
				var choice := pressed
				cancel()
				if choice==Guides.button(p):_choose(choice)
			elif not input_line.is_empty():
				if Guides.button(p)<0:brush.extend(input_line,p)
				var line := input_line
				cancel()
				_finish(line)

func _refresh_ink() -> void:
	_respond()
	drawing.refresh()
	if fixed_ink!=null:fixed_ink.refresh()

func _preview() -> void:
	preview.pictures=[brush.render(input_line,false)]
	preview.queue_redraw()

func _choose(choice: int) -> void:
	var old := brush.tool
	if choice<4:
		brush.tool=choice+(4 if brush.tool>=4 else 0)
		reader.fx("tap")
	elif choice==4:
		brush.tool=(brush.tool+4)%8
		reader.fx("mix")
	elif brush.undo():
		_refresh_ink()
		guide.update_tools()
		reader.fx("erase")
		reader.changed()
		return
	guide.update_tools()
	if old!=brush.tool:reader.changed()

func _finish(line: Array) -> bool:
	var was_done := finished()
	if not brush.commit(line):return false
	_refresh_ink()
	guide.update_tools()
	var picture: Dictionary=brush.pictures[-1]
	reader.fx("chalk" if brush.tool>=4 else sheet.sound)
	if not picture.hits.is_empty():
		reader.spark(picture.hits[-1][1],sheet.palette[brush.tool%4])
	elif not was_done:
		# 落在别处的画也保留，用示范给出下一步位置，不把孩子画的东西判错。
		guide.attention=0
	if not was_done and finished():
		for actor in actors:actor.follow(brush)
		elapsed=0.0 if reader.motion else 5.0
		for actor in actors:
			if actor.goal<0:actor.pose(moment,elapsed,reader.motion)
		reader.solved()
	else:reader.changed()
	return true

func hint() -> void:
	if finished():return
	guide.attention=0.0
	guide.queue_redraw()
	described=true
	idle=0.0

func cancel() -> void:
	if pressed>=0:
		pressed=-1
		guide.press=-1
		guide.update_tools()
	if not input_line.is_empty():
		input_line=[]
		preview.pictures=[]
		preview.queue_redraw()
		guide.inking=false
		guide.queue_redraw()

func snapshot() -> Dictionary:
	return brush.record()

func finished() -> bool:
	return sheet!=null and brush.is_done()
