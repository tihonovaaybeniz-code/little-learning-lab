extends "res://common/surface.gd"
## 彩陶坊。每座岛提供一个创作邀请，孩子亲自改变任何一处就可以决定烧制。
const Lines = preload("res://paint/outing/lines.gd")
const Vessel = preload("res://paint/outing/vessel.gd")
const Clay = preload("res://paint/outing/clay.gd")
const Archive = preload("res://paint/outing/archive.gd")
const Book = preload("res://paint/outing/book.gd")
const Layout = preload("res://paint/outing/layout.gd")
const Table = preload("res://paint/outing/turntable.gd")
const Board = preload("res://paint/outing/board.gd")
const Pigment = preload("res://paint/pigment.gd")
const STUDIO_PROMPTS := {
	"shape":"摸摸泥巴  ·  左右捏胖瘦，上下变高矮",
	"glaze":"选颜色  ·  给陶器披上新衣服",
	"paint":"画花纹  ·  拨动底下的转盘，画到背面",
	"stamp":"选一枚印章  ·  点在喜欢的位置"
}
const STUDIO_HELP := {
	"shape":["pull","height","mouth","belly","shape","wheel","peek"],
	"glaze":["glaze","finish","blend","wheel","guide"],
	"paint":["paint","wheel","spin","blend","back"],
	"stamp":["stamp","pair","many","color","wheel"]
}
const GUIDE := {"colors":"选一个喜欢的颜色","blend":"挑两种颜色  ·  点大碗带回去",
	"finish":"选一层釉  ·  看看光的变化","motifs":"选一枚印章  ·  可以换页找一找",
	"switch":"先收好手里的陶器","confirm_fire":"点小窑门  ·  让陶器变成彩陶",
	"delete":"请大人帮忙  ·  长按确认移除","failed":"作品还没存好  ·  请大人帮忙",
	"broken":"这件作品暂时打不开  ·  请大人帮忙"}
const STEP_LABEL := ["先看形状","再看釉色","找找印章","转着看"]
const HOLD_RADIUS := 32.0
const MAX_HOLD_STEP := 0.45
const KILN_DOOR := Rect2(278,125,724,560)
const KILN_TAP_MIN := 1.2
var hub
var lesson := {}
var world := 0
var order: Array
var archive
var book
var clay
var stage := Table.new()
var small_tables := []
var board := Board.new()
var page := "studio"
var modal := ""
var pressed := ""
var finger := Vector2.ZERO
var down := Vector2.ZERO
var top := false
var spinning := false
var heading := 0.0
var preview := {}
var sample := {}
var sample_step := -1
var demonstration := {}
var focal := Vector2.ZERO
var view_name := ""
var items := []
var names := PackedStringArray()
var sheet := 0
var local_filter := false
var motif_page := 0
var swatches := []
var phase := 0
var elapsed := 0.0
var clock := 0.0
var idle := 0.0
var held := 0.0
var last_hold_msec := 0
var cleanup := false
var closing := false
var help_index := 0
var requested := ""
var problem := ""
var prior := "studio"
var _turn_at := 0.0
var _turn_remaining := 0.0
var _fx_delay := 0.0
var _warned := false
var _recent_voice := ""
var _last_revision := 0
var _half_original := 0.0

func setup(host, data: Dictionary) -> void:
	hub=host
	lesson=data
	world=clampi(int(data.get("world_index",0)),0,19)
	order=Lines.ORDERS[world]
	if archive==null:archive=Archive.new(hub.user.folder.path_join("outing"),world)
	book=Book.new(archive)
	clay=book.clay
	if archive.has_exhibit():hub.exhibit()
	_last_revision=clay.revision
	sample=Vessel.sample(world)
	add_child(stage)
	stage.mount()
	for i in Layout.SLOT_COUNT:
		var small := Table.new()
		small.hide()
		add_child(small)
		small_tables.append(small)
	add_child(board)
	_prompt()
	if book.recovered and book.resumed:
		hub.note("已找回上一次保存的陶器")
		_say("recovered")
	elif book.recovered:
		hub.note("旧草稿暂时打不开，展台里的作品还可以查看")
		_say("bad")
	elif book.resumed:
		hub.note("接着上次的小陶器")
		_say("again")
	else:
		hub.sequence([order[2],Lines.SAY.pull])
	_refresh()

func _say(key: String) -> void:
	_voice(Lines.SAY[key])

func _voice(line: String) -> void:
	if line!=_recent_voice or not _speaking():hub.say(line)
	_recent_voice=line

func _speaking() -> bool:
	return hub.has_method("speaking") and hub.speaking()

func _prompt() -> void:
	var text := ""
	if not modal.is_empty():
		text=GUIDE[modal]
	elif page=="studio":
		text=STUDIO_PROMPTS[clay.layer]
	elif page=="sample":
		var cue: String=STEP_LABEL[sample_step] if sample_step>=0 else "转一转看另一面"
		text="灵感卡  ·  "+order[1]+"  ·  "+cue
	elif page=="shelf":text="我的彩陶展台  ·  点一件转着看"
	elif page=="viewer":text="转一转，看看陶器的另一面"
	elif page=="kiln":text="小窑正在加热" if phase==1 else "慢慢凉下来，准备出炉啦"
	elif page=="result":text="出炉啦！  作品已放上展台"
	hub.prompt(text)

func hint() -> void:
	if closing:return
	idle=10.0
	if not modal.is_empty():
		match modal:
			"colors":_say("color")
			"motifs":_say("stamp")
			"blend":_say("blend" if swatches.is_empty() else ("mix_more" if swatches.size()==1 else "mixed"))
			"switch":_say("safe" if book.may_switch() else "protect")
			"confirm_fire":_say("kiln")
			"failed":_say("full" if book.issue=="full" else "retry")
			"delete":_say("remove")
			"broken":_say("bad")
			_:_say(modal)
		return
	match page:
		"studio":
			var tips: Array=STUDIO_HELP[clay.layer]
			if help_index%tips.size()==0 and clay.layer=="paint":_voice(Lines.BRUSH_SAY[clay.brush])
			else:_say(tips[help_index%tips.size()])
			help_index+=1
		"sample":_describe_sample()
		"shelf":_say("empty" if names.is_empty() else "show")
		"viewer":_say("watch" if preview.fired else "uncooked")
		"kiln":_say("fire" if phase==1 else "cool")
		"result":_say("inside" if top else "ta_da")
	_refresh()

func _draw() -> void:
	if hub!=null and not closing:board.backdrop(self)

func sheet_count() -> int:
	return maxi(1,ceili(names.size()/float(Layout.SLOT_COUNT)))

func current_turn() -> float:
	return clay.turn if page in ["studio","kiln"] else heading

func _angle(value: float) -> void:
	value=fposmod(value,TAU)
	if page=="studio":clay.turn=value
	else:heading=value

func _settle_turn() -> void:
	# 小手按完转半圈，马上点印章，也要准确落在另一面。
	if _turn_remaining<=0.0:return
	_turn_remaining=0.0
	_angle(_half_original+PI)
	if page=="studio" and clay.changed():book.modified()

func _refresh() -> void:
	if closing:return
	stage.visible=page!="shelf"
	if stage.visible:
		for small in small_tables:small.hide()
		stage.place(Clay.CENTER)
		match page:
			"sample":stage.show_piece(demonstration if sample_step>=0 else sample,heading,sample_step!=0,top)
			"viewer","result":stage.show_piece(preview.record,heading,preview.fired,top)
			"kiln":
				var heat := minf(1.0,elapsed/1.8) if phase==1 else maxf(0,1-elapsed/1.75)
				stage.show_piece(clay.data,clay.turn,phase==2,false,heat)
			_:stage.show_piece(clay.data,clay.turn,book.cooked and book.matches(),false,0.0,clay.active_body(),clay.live)
	board.queue_redraw()
	queue_redraw()

func _change(next: String) -> void:
	page=next
	modal=""
	top=false
	spinning=false
	_turn_remaining=0.0
	pressed=""
	idle=0
	_reset_hold()
	_prompt()
	_refresh()

func _panel(which: String) -> void:
	modal=which
	pressed=""
	_reset_hold()
	idle=0.0
	_turn_remaining=0.0
	spinning=false
	if which=="blend":swatches.clear()
	if which=="motifs":motif_page=clay.motif/10
	_prompt()
	_refresh()
	if not which.is_empty():hint()

func _note_edit() -> void:
	if clay.revision!=_last_revision:
		_last_revision=clay.revision
		book.modified()

func _effect(sound: String) -> void:
	if _fx_delay<=0.0:
		hub.fx(sound)
		_fx_delay=0.25

func tick(dt: float) -> void:
	if closing:return
	_advance(dt)
	if not closing:_flush()

func _flush() -> void:
	if page!="shelf":
		if stage.needs_frame():stage.flush(3300)
		return
	# 展台把本帧预算用完便停，下帧接续。已还原的展品翻看前不再重绘。
	var end := Time.get_ticks_usec()+3200
	for small in small_tables:
		if not small.needs_frame():continue
		small.flush(maxi(120,end-Time.get_ticks_usec()))
		if not small.waiting():board.queue_redraw()
		if Time.get_ticks_usec()>=end:break

func _reset_hold() -> void:
	held=0.0
	last_hold_msec=0

func _hold_valid(p: Vector2) -> bool:
	if not modal in ["delete","broken"] or pressed!="hold" or not p.is_finite():return false
	var box: Rect2=Layout.popup(self).get("hold",Rect2())
	return box.has_point(p) and p.distance_to(down)<=HOLD_RADIUS

func _sync_hold(step: float = 0.0) -> bool:
	if not _hold_valid(finger):return false
	var now := Time.get_ticks_msec()
	var dt_step := clampf(step,0.0,0.12) if is_finite(step) else 0.0
	# 分段单调时钟增量并封顶单步，既补偿持续慢帧又阻断主线程单帧假死恢复首帧自动误删。
	var wall_step := clampf(float(now-last_hold_msec)/1000.0,0.0,MAX_HOLD_STEP)
	last_hold_msec=now
	held=minf(Layout.HOLD,held+maxf(dt_step,wall_step))
	if held+0.000001>=Layout.HOLD:held=Layout.HOLD
	return held>=Layout.HOLD

func _advance(dt: float) -> void:
	if not is_finite(dt):return
	_fx_delay-=dt
	var step := clampf(dt,0.0,0.12)
	clock+=step
	var saved: bool=book.tick(step)
	# 切后台时立即保存也可能失败，回到陶轮后仍应看得到重试入口。
	var suspended_write: bool=book.dirty and book.timeout<0.0 and book.issue=="write" and not book.matches()
	if (not saved or suspended_write) and not _warned and page=="studio" and modal.is_empty():
		_warned=true
		hub.note("草稿还没存好，请给小镇留点空间")
		board.queue_redraw()
	if not book.dirty and _warned:
		_warned=false
		board.queue_redraw()
	if modal in ["delete","broken"] and pressed=="hold":
		if not _hold_valid(finger):
			pressed=""
			_reset_hold()
			board.queue_redraw()
			return
		if _sync_hold(step):
			pressed=""
			_reset_hold()
			_remove()
		else:board.queue_redraw()
		return
	if not modal.is_empty():return
	if page=="kiln":
		_fire_tick(step)
		return
	var prev_idle := idle
	if pressed.is_empty():idle+=step
	if _turn_remaining>0.0:
		_turn_remaining=maxf(0.0,_turn_remaining-step)
		var t := 1-_turn_remaining/0.49
		_angle(_half_original+PI*t*t*(3.0-2.0*t))
		if _turn_remaining==0 and page=="studio" and clay.changed():book.modified()
		_refresh()
	elif spinning and pressed!="turn":
		_angle(current_turn()+step*0.84)
		if pressed=="surface" and not clay.live.is_empty():clay.move_mark(finger)
		_refresh()
	elif page=="studio" and hub.motion and idle>=9.9:
		board.queue_redraw()
		if idle>=13.0:idle=0.0
	elif page=="studio" and not hub.motion and prev_idle<10.0 and idle>=10.0:
		board.queue_redraw()

func _cancel() -> void:
	if pressed=="surface":
		clay.interrupt()
		_note_edit()
	elif pressed=="turn" and page=="studio" and clay.changed():book.modified()
	pressed=""
	_reset_hold()
	_refresh()

func touch(kind: String, p: Vector2) -> void:
	if closing:return
	idle=0.0
	if kind=="cancel" or not p.is_finite():
		_cancel()
		return
	finger=p
	if kind=="down":
		if not pressed.is_empty():_cancel()
		_settle_turn()
		down=p
		_reset_hold()
		var boxes := Layout.page(self) if modal.is_empty() else Layout.popup(self)
		pressed=Layout.hit(boxes,p)
		if pressed=="hold" and modal in ["delete","broken"]:
			last_hold_msec=Time.get_ticks_msec()
		if pressed.is_empty() and modal.is_empty() and page=="kiln" and KILN_DOOR.has_point(p):
			pressed="kiln_door"
		elif pressed.is_empty() and modal.is_empty() and page!="shelf" and page!="kiln" and Layout.STAGE.has_point(p):
			_begin_surface(p)
		_refresh()
		return
	if pressed.is_empty():return
	if pressed=="kiln_door":
		if not KILN_DOOR.has_point(p) or p.distance_to(down)>56.0:
			pressed=""
			return
		if kind=="up":
			pressed=""
			if page=="kiln" and modal.is_empty() and elapsed>=KILN_TAP_MIN:
				_step_firing()
		return
	if pressed=="turn":
		var delta := p.x-down.x
		if kind=="up" and absf(delta)<8.0:delta=61.0 if p.x>=640 else -61.0
		_angle(_turn_at+delta/106.0)
		if kind=="up":
			if page=="studio" and clay.changed():book.modified()
			pressed=""
		_refresh()
		return
	if pressed=="surface":
		if not clay.scratch.is_empty():clay.move_shape(p)
		else:clay.move_mark(p)
		if kind=="up":
			pressed=""
			if clay.commit():
				_note_edit()
				if clay.layer=="stamp":hub.spark(p,clay.selected)
		_refresh()
		return
	if pressed=="hold":
		# 滑出删除按钮或位移超限即作废，滑回不恢复；松手前通过校验才按真实时钟补算。
		if not _hold_valid(p):
			pressed=""
			_reset_hold()
			board.queue_redraw()
			return
		if kind=="up":
			var ready := _sync_hold(0.0)
			pressed=""
			_reset_hold()
			board.queue_redraw()
			if ready:_remove()
		return
	if kind!="up":
		if pressed.begins_with("color/"):board.queue_redraw()
		return
	var buttons := Layout.page(self) if modal.is_empty() else Layout.popup(self)
	var key := pressed
	pressed=""
	if buttons.has(key):
		var box: Rect2=buttons[key]
		var released := Layout.hit(buttons,p)
		if key==released or (released.is_empty() and box.grow(13).has_point(p)):
			_action(key)
		elif key.begins_with("color/") and modal=="blend" and released.begins_with("cup/"):
			_mix(int(key.get_slice("/",1)),int(released.get_slice("/",1)))
		elif key.begins_with("color/") and modal=="blend" and buttons.mixed.grow(18).has_point(p):
			_action(key)
		elif key.begins_with("color/") and clay.layer=="glaze" and modal.is_empty() and Layout.STAGE.has_point(p):
			_action(key)
	_refresh()

func _begin_surface(p: Vector2) -> void:
	_turn_remaining=0.0
	if page=="studio" and not Layout.WHEEL.has_point(p) and clay.layer!="glaze":
		if clay.layer=="shape" and Layout.GAUGE.has_point(p):
			clay.start_height(p)
			pressed="surface"
			spinning=false
			_effect("soft")
			return
		if clay.layer=="shape" and clay.start_shape(p):
			pressed="surface"
			spinning=false
			_effect("soft")
			return
		if clay.layer in ["paint","stamp"]:
			if clay.full():
				_say("busy")
				hub.note("花纹满了，可以烧制或撤销")
				return
			if clay.layer=="paint" and clay.brush==Vessel.ERASER and clay.data.marks.is_empty():
				clay.brush=Vessel.PEN
				_say("paint")
				return
			if clay.start_mark(p):
				pressed="surface"
				_effect(["brush","brush","roll","erase","stamp"][clay.live.kind])
				return
			if p.y<496.0:
				_say("stamp" if clay.layer=="stamp" else "paint")
				return
	pressed="turn"
	_turn_at=current_turn()
	spinning=false
	_effect("roll")

func _action(key: String) -> void:
	var family := key.get_slice("/",0)
	var n := int(key.get_slice("/",1)) if key.contains("/") else 0
	match family:
		"shape","glaze","paint","stamp":
			clay.layer=family
			help_index=1
			hub.fx("tap")
			if family=="shape":spinning=false
			if family=="paint":_voice(Lines.BRUSH_SAY[clay.brush])
			else:_say(family if family!="shape" else "pull")
		"form":
			clay.shape(n)
			hub.fx("soft")
			_voice(Lines.FORM_SAY[n])
		"soften":
			clay.soften()
			hub.fx("splash")
			_say("soften")
		"undo","redo":
			hub.fx("page" if clay.undo(family=="redo") else "soft")
		"colors","motifs","blend":
			hub.fx("pop")
			_panel(family)
		"finish":
			if key.contains("/"):
				clay.finish(n)
				_panel("")
				hub.fx("snap")
				_voice(Lines.FINISH_SAY[n])
			else:
				hub.fx("pop")
				_panel("finish")
		"brush":
			clay.brush=n
			hub.fx("tap")
			_voice(Lines.BRUSH_SAY[n])
		"size":
			clay.pen_size=n
			hub.fx("tap")
			_say(["thin","middle","wide"][n])
		"copies":
			clay.copies=Vessel.COPIES[n]
			hub.fx("stamp")
			_say(["single","pair","many"][n])
		"motif":
			clay.motif=n
			_panel("")
			hub.fx("stamp")
			_voice(Lines.MOTIF_SAY[n])
		"color":
			if modal=="blend":_mix(n)
			else:
				clay.use_color(Pigment.PALETTE[n])
				if not modal.is_empty():_panel("")
				hub.fx("bubble")
				_voice(Lines.COLOR_NAMES[n])
		"empty":
			swatches.clear()
			hub.fx("pour")
			_say("blend")
		"cup":
			if n<swatches.size():
				swatches.remove_at(n)
				hub.fx("pour")
			_say("blend" if swatches.is_empty() else "mix_more")
		"mixed":
			if swatches.size()==2:
				clay.use_color(mixed())
				_panel("")
				hub.fx("pour")
				if clay.layer=="glaze":_say("finish")
				elif clay.layer=="stamp":_say("stamp")
				else:_voice(Lines.BRUSH_SAY[clay.brush])
			else:_say("blend" if swatches.is_empty() else "mix_more")
		"half":
			spinning=false
			_half_original=current_turn()
			if hub.motion:_turn_remaining=0.49
			else:
				_angle(current_turn()+PI)
				if page=="studio" and clay.changed():book.modified()
			hub.fx("roll")
			_say("half")
		"spin":
			spinning=not spinning
			_turn_remaining=0.0
			if not spinning and page=="studio" and clay.changed():book.modified()
			hub.fx("toy" if spinning else "tap")
			if not spinning:_say("stop")
			elif page=="studio" and clay.layer=="paint":_say("spin")
			else:_say("watch")
		"inside":
			top=not top
			hub.fx("pop")
			_say("inside" if top else "watch")
		"sample":
			hub.fx("paper")
			sample_step=-1
			heading=0.0
			_change("sample")
			hub.sequence([order[3],Lines.SAY.idea])
		"idea":_voice(order[3])
		"parts":_show_sample_step(sample_step+1 if sample_step<3 else 0)
		"previous_step":_show_sample_step(sample_step-1)
		"make","return","close","cancel":
			hub.fx("tap")
			if page=="sample" and modal.is_empty():_change("studio")
			else:back()
		"shelf":
			prior=page
			cleanup=false
			local_filter=false
			_show_shelf(0,true)
		"manage":
			prior="studio" if page=="viewer" else page
			cleanup=true
			local_filter=false
			_show_shelf(0,true)
		"filter":
			local_filter=not local_filter
			_show_shelf(0,false)
		"before","after":
			var delta := 1 if family=="after" else -1
			if modal=="motifs":
				motif_page=1-motif_page
				hub.fx("page")
			else:_show_shelf(posmod(sheet+delta,sheet_count()),false)
		"piece":_inspect(n)
		"edit","new":
			requested=view_name if family=="edit" else ""
			if book.may_switch():
				if requested.is_empty() and clay.changed():_panel("switch")
				else:_replace()
			else:_panel("switch")
		"switch":_replace()
		"remove":_panel("delete")
		"rescue":
			if book.preserve():
				_warned=false
				hub.note("已放上展台" if book.dirty else "作品已保存")
			else:_failure("draft")
		"retry":_retry()
		"kiln":
			hub.fx("door")
			if clay.changed():_panel("confirm_fire")
			else:_say("one_more")
		"fire":_begin_firing()
		"map":_map()
	_note_edit()
	_prompt()

func _show_sample_step(step: int) -> void:
	# 分步观察在独立数据上拆开样品。孩子的手作、撤销记录和转角保持原样。
	sample_step=step
	spinning=false
	top=false
	heading=0.0
	demonstration=sample.duplicate()
	if step==0:
		demonstration=Vessel.fresh()
		demonstration.body=sample.body
	elif step==1:demonstration.marks=[]
	elif step==2:
		for i in sample.marks.size():
			var mark: Dictionary=sample.marks[i]
			if mark.kind!=Vessel.STAMP or mark.motif!=order[6]:continue
			demonstration.marks=sample.marks.slice(0,i+1)
			var q: Vector4=mark.path[0]
			focal=Vector2(q.x,q.y)
			heading=fposmod((0.5-focal.x)*TAU,TAU)
			break
	hub.fx("page")
	_prompt()
	_refresh()
	_describe_sample()

func _describe_sample() -> void:
	match sample_step:
		0:_voice(Lines.FORM_SAY[order[4]])
		1:hub.sequence([Lines.COLOR_NAMES[order[5]],Lines.FINISH_SAY[order[8]]])
		2:_voice(Lines.MOTIF_SAY[order[6]])
		3:_say("watch")
		_:_voice(order[3])

func mixed() -> Color:
	if swatches.size()<2:return Color.TRANSPARENT
	return Pigment.blend(Pigment.PALETTE[swatches[0]],Pigment.PALETTE[swatches[1]])

func _mix(index: int, target: int = -1) -> void:
	if swatches.size()==2 and target>=0:
		swatches[target]=index
	else:
		if swatches.size()==2:swatches.clear()
		swatches.append(index)
	hub.fx("mix" if swatches.size()==2 else "bubble")
	if swatches.size()==1:
		hub.sequence([Lines.COLOR_NAMES[index],Lines.SAY.mix_more])
		return
	var id := Pigment.PALETTE.find(mixed())
	var parts := []
	if id>=0:parts.append(Lines.COLOR_NAMES[id])
	parts.append(Lines.SAY.same if swatches[0]==swatches[1] else Lines.SAY.mixed)
	hub.sequence(parts)

func _show_shelf(index: int, talk: bool) -> void:
	names=archive.list(local_filter)
	sheet=clampi(index,0,sheet_count()-1)
	items.clear()
	for i in Layout.SLOT_COUNT:
		var pos := sheet*Layout.SLOT_COUNT+i
		var stand = small_tables[i]
		stand.hide()
		if pos>=names.size():continue
		var item: Dictionary = archive.read_work(names[pos])
		items.append(item)
		if item.is_empty():continue
		stand.show()
		stand.mount(true)
		var card := Layout.card(i)
		stand.place(Vector2(card.get_center().x,card.position.y+83),0.343)
		stand.show_piece(item.record,item.turn,item.fired)
	_change("shelf")
	hub.fx("page")
	if talk:hint()

func _inspect(i: int) -> void:
	if i<0 or i>=items.size():return
	view_name=names[Layout.SLOT_COUNT*sheet+i]
	var item: Dictionary=archive.read_work(view_name)
	if item.is_empty():
		_panel("broken")
		return
	preview=item
	heading=item.turn
	_change("viewer")
	hub.fx("snap")
	_say("watch" if item.fired else "uncooked")

func _remove() -> void:
	# 打开确认页以后，文件可能已恢复或更换。再次确认手里仍是刚才选中的那一件。
	var current: Dictionary=archive.read_work(view_name)
	if (modal=="broken" and not current.is_empty()) or (modal=="delete" and current!=preview):
		hub.note("作品有变化，请重新查看")
		_show_shelf(sheet,false)
		return
	# 当前作品若只剩展台这一份，必须先抢救一份草稿，再响应长按删除。
	if (view_name==book.archived and not book.persist(true)) or not book.discard(view_name):
		_panel("")
		hub.note("没有移除，请检查存储空间")
		return
	hub.note("已从展台移除这一件")
	hub.fx("tidy")
	_show_shelf(sheet,false)

func _replace() -> void:
	if not book.may_switch() and not book.collect(false):
		_failure("switch")
		return
	if not book.replace(requested):
		if book.issue=="bad":
			_panel("")
			_say("bad")
			return
		_failure("switch")
		return
	_last_revision=clay.revision
	preview={}
	cleanup=false
	problem=""
	prior="studio"
	_change("studio")
	hub.fx("soft")
	_say("fresh" if requested.is_empty() else "copy")

func _failure(reason: String) -> void:
	problem=reason
	_panel("failed")

func _retry() -> void:
	match problem:
		"fire":_finish_firing()
		"switch":_replace()
		"map":_map()
		_:
			if book.preserve():
				_warned=false
				hub.note("已放上展台" if book.dirty else "作品已保存")
				_panel("")
			else:hint()

func _begin_firing() -> void:
	if not clay.changed():
		_panel("")
		_say("one_more")
		return
	# 意外切后台仍能找回制坯步骤。只有成品上架后才领取本岛徽章。
	book.persist(true)
	phase=1
	elapsed=0.0
	_change("kiln")
	hub.fx("door")
	_say("fire")

func _step_firing() -> void:
	if phase==1:
		phase=2
		elapsed=0.0
		_prompt()
		hub.fx("soft")
		_say("cool")
		_refresh()
	elif phase==2:
		_finish_firing()

func _fire_tick(dt: float) -> void:
	elapsed+=dt
	if phase==1 and elapsed>=2.55 and (not _speaking() or elapsed>=6.4):
		_step_firing()
		return
	elif phase==2 and elapsed>=2.1 and (not _speaking() or elapsed>=5.4):
		_finish_firing()
		return
	_refresh()

func _finish_firing() -> void:
	phase=0
	if not book.collect(true):
		_change("studio")
		_failure("fire")
		return
	view_name=book.archived
	preview=archive.read_work(view_name)
	if preview.is_empty():
		_change("studio")
		_failure("fire")
		return
	heading=clay.turn
	cleanup=false
	problem=""
	_change("result")
	hub.exhibit()
	hub.fx("yes")
	hub.cheer()
	if hub.motion:
		for pos in [Vector2(426,274),Vector2(856,327)]:hub.spark(pos,Color("#ffd676"))
	_say("ta_da")

func _map() -> void:
	if not try_preserve():
		_failure("map")
		return
	closing=true
	hub.exit_game()

func back() -> bool:
	if closing:return true
	_cancel()
	if not modal.is_empty():
		_panel("")
		return true
	match page:
		"studio":return false
		"sample":
			if sample_step>=0:_show_sample_step(-1)
			else:_change("studio")
		"viewer":_show_shelf(sheet,false)
		"shelf":
			if prior=="result":
				# 展台中可能已移除刚出炉的作品。不要复用用户随后查看的另一件。
				preview=archive.read_work(book.archived)
				if preview.is_empty():prior="studio"
				else:
					view_name=book.archived
					heading=clay.turn
			_change(prior)
			if cleanup:
				cleanup=false
				_panel("failed")
		"kiln":
			phase=0
			_change("studio")
		_:
			_change("studio")
	return true

func suspend() -> void:
	if closing or book==null:return
	_settle_turn()
	_cancel()
	spinning=false
	_turn_remaining=0.0
	if page=="studio" and clay.changed():book.modified()
	book.persist()

func try_preserve() -> bool:
	if closing or book==null:return true
	_settle_turn()
	_cancel()
	if page=="studio" and spinning and clay.changed():book.modified()
	spinning=false
	_turn_remaining=0.0
	return book.preserve()

func abandon_changes() -> void:
	pressed=""
	_reset_hold()
	if book!=null:
		clay.cancel()
		book.abandon()
	closing=true

func leave() -> void:
	suspend()
	closing=true
