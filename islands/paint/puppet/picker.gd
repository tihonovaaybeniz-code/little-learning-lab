extends "res://common/surface.gd"
## 选择角色、布景和拍点用相同的大卡片结构。作品页只装载当前六张缩略纸片，放下即可释放。
const Icons = preload("res://paint/puppet/icons.gd")
const Stage = preload("res://paint/puppet/stage.gd")
const Doll = preload("res://paint/puppet/doll.gd")
const Story = preload("res://paint/puppet/story.gd")
const Words = preload("res://paint/puppet/words.gd")
const Pigment = preload("res://paint/pigment.gd")
const Sheet = preload("res://paint/sheet.gd")
const RED := Icons.RED
const TEAL := Icons.TEAL
const MILK := Icons.MILK
const GOLD := Icons.LEMON
const VIOLET := Icons.VIOLET
const HOLD := 2.6
const HOLD_RADIUS := 32.0
const MAX_HOLD_STEP := 0.45
const MOVES := ["segment","clear","copy","prev","next","drop"]
const MOVE_TITLES := ["演这一段","清路线","复制一段","往前挪","往后挪","拿掉这段"]
const TITLES := {
	"cast":"选纸偶","scene":"故事在哪里","album":"从画册里选","shelf":"我的故事架","details":"故事票",
	"action":"做个动作","tempo":"这一段有几拍","rests":"哪一拍等一等","effects":"惊喜在哪一拍","clip":"只改这一段",
	"delete":"请大人来整理","first_save":"要换个故事吗","retry":"故事还没存好","quota":"故事架装满了"
}
var studio
var book
var story
var icons := Icons.new()
var mode := ""
var purpose := "cast"
var which := 0
var effect := 1
var areas := {}
var choices := {}
var entries := PackedStringArray()
var page := 0
var pager := 0
var shelf_page := 0
var entry_name := ""
var selected := {}
var children_ink := []
var pressed := ""
var held := 0.0
var last_hold_msec := 0
var origin := Vector2.ZERO
var dragged := false
var tick_time := 0.0
var preview_beat := -1
var pending_switch := ""
var retry := ""

func bind(owner_game, notebook) -> void:
	studio = owner_game
	book = notebook
	story = book.story
	visible = false

func _drop_previews() -> void:
	for child in children_ink:
		child.hide()
		child.queue_free()
	children_ink.clear()

func _reset_hold() -> void:
	held = 0.0
	last_hold_msec = 0

func _sync_hold(dt: float = 0.0) -> void:
	if mode!="delete" or pressed!="confirm":return
	var now := Time.get_ticks_msec()
	var dt_step := maxf(0.0,dt) if is_finite(dt) else 0.0
	# 分段单调时钟增量并封顶单步，既补偿持续慢帧又阻断单帧大卡顿下零反馈一键误删。
	var wall_step := clampf(float(now-last_hold_msec)/1000.0,0.0,MAX_HOLD_STEP)
	last_hold_msec = now
	held = minf(HOLD,held+maxf(dt_step,wall_step))
	if held+0.000001>=HOLD:held = HOLD

func dismiss() -> void:
	_drop_previews()
	mode = ""
	pressed = ""
	_reset_hold()
	dragged = false
	selected = {}
	areas.clear()
	choices.clear()
	visible = false

func _card(code: String, n: int, count: int, key: String, title: String, option: int = 0, selected_: bool = false, enabled: bool = true) -> void:
	var step := 926.0/count
	var row := n/count
	var r := Rect2(178+(n%count)*step,218+row*214,step-13,193)
	areas[code] = r
	choices[code] = [key,title,option,selected_,enabled]

func _mount_actor(art: Dictionary, p: Vector2, scale_: float) -> void:
	if art.is_empty():return
	var face := Doll.Cutout.new()
	add_child(face)
	face.position = p
	face.scale = Vector2.ONE*scale_
	face.wear(art,true)
	children_ink.append(face)

func _mount_scene(place: Dictionary, p: Vector2, width: float) -> void:
	var back := Stage.SetPieces.new()
	add_child(back)
	back.scale = Vector2.ONE*(width/880.0)
	back.position = p-Vector2(440,194)*back.scale
	back.hang(place,true)
	children_ink.append(back)

func _cover(item: Dictionary, p: Vector2, width: float) -> void:
	if item.is_empty():return
	var first: Dictionary = item.show.clips[0]
	_mount_scene(first.place,p,width)
	for i in 2:
		if not first.tracks[i].show:continue
		var side := 1 if i else -1
		var dx := 0.0 if not first.tracks[1-i].show else side*width*0.18
		_mount_actor(item.show.cast[i],p+Vector2(dx,0),width/387.0)

func _pages() -> int:
	return maxi(1,ceili(entries.size()/6.0))

func _build_page() -> void:
	var is_play := mode=="shelf"
	entries = book.shelf.list() if is_play else studio.album.list()
	page = clampi(page,0,_pages()-1)
	if is_play:shelf_page = page
	if is_play:areas.new = Rect2(165,123,202,74)
	else:areas.up = Rect2(165,123,202,74)
	for i in 6:
		var n := page*6+i
		if n>=entries.size():break
		var code := "item/"+str(n)
		var r := Rect2(181+310*(i%3),208+173*(i/3),296,156)
		areas[code] = r
		var data: Dictionary = book.shelf.read_work(entries[n]) if is_play else studio.album.work(entries[n])
		if data.is_empty() or (not is_play and data.marks.is_empty()):
			choices[code] = ["","暂时读不到",0,false,false]
			continue
		var position_ := r.get_center()-Vector2(0,16)
		if is_play:
			_cover(data,position_,234.0)
			choices[code] = ["",str(data.show.clips.size())+" 段",0,false,true]
		else:
			var picture := Story.picture(data)
			if purpose=="scene":_mount_scene(picture,position_,231.0)
			else:_mount_actor(picture,position_,0.82)
			choices[code] = ["","选这幅",0,false,true]
	if page>0:areas.prev = Rect2(184,567,173,80)
	if page+1<_pages():areas.next = Rect2(920,567,173,80)
	if _pages()>1:areas.strip = Rect2(382,563,512,86)

func _live(n: int, columns: int) -> void:
	var picture := Story.picture(studio.session.record())
	_card("live",n,columns,"paper" if picture.is_empty() else "","去画一幅" if picture.is_empty() else "画纸上的画")
	var spot: Vector2 = areas.live.get_center()-Vector2(0,20)
	if not picture.is_empty():
		if mode=="cast":_mount_actor(picture,spot,0.86)
		else:_mount_scene(picture,spot,193)
	_card("album",n+1,columns,"album","去画册选")

func open(key: String) -> void:
	_drop_previews()
	visible = true
	mode = key
	pressed = ""
	_reset_hold()
	dragged = false
	tick_time = 0
	preview_beat = -1
	areas.clear()
	choices.clear()
	areas.close = Rect2(1039,122,77,75)
	var clip: Dictionary = story.current()
	match key:
		"cast":
			purpose = key
			_live(0,3)
			for i in 4:
				var code := "friend/"+str(i)
				_card(code,i+2,3,"",Words.FRIENDS[i],i,story.data.cast[which].get("id",-1)==i)
				_mount_actor({"id":i},areas[code].get_center()-Vector2(0,18),0.90)
			if not story.data.cast[which].is_empty() and clip.tracks[1-which].show:
				areas.visibility = Rect2(165,123,211,74)
		"scene":
			purpose = key
			_live(0,4)
			for i in 6:
				var code := "set/"+str(i)
				_card(code,i+2,4,"",Words.SETS[i],i,clip.place.get("id",-1)==i)
				_mount_scene({"id":i},areas[code].get_center()-Vector2(0,20),188)
		"action":
			for i in 6:_card("move/"+str(i),i,3,"move",Words.ACTIONS[i],i,story.track().move==i)
		"tempo":
			areas.rests = Rect2(722,542,342,83)
			for i in Words.TEMPOS.size():
				var n: int = Words.TEMPOS[i]
				var code := "time/"+str(n)
				areas[code] = Rect2(182+i*231,264,211,240)
				choices[code] = ["beat",str(n)+" 拍",i+1,clip.time==n,true]
		"rests":
			var both: bool = clip.tracks[0].show and clip.tracks[1].show
			for i in 2:
				if not clip.tracks[i].show:continue
				var y := 282+i*146 if both else 360
				_mount_actor(story.data.cast[i],Vector2(245,y),0.72)
				for n in clip.time:
					var x: float = 715+(n-(clip.time-1)*0.5)*95
					areas["hold/"+str(i)+"/"+str(n)] = Rect2(x-42,y-49,84,98)
			areas.reset = Rect2(181,556,230,82)
			areas.perform = Rect2(458,556,310,82)
			areas.done = Rect2(816,556,266,82)
		"effects":
			for i in 6:
				var code := "effect/"+str(i+1)
				areas[code] = Rect2(183+i*154,214,140,132)
				choices[code] = ["effect",Words.FX[i],i,effect==i+1,true]
			for i in clip.time:
				areas["cue/"+str(i)] = Rect2(640+(i-(clip.time-1)*0.5)*111-47,400,94,94)
			areas.perform = Rect2(265,552,320,86)
			areas.done = Rect2(695,552,320,86)
		"clip":
			var at: int = story.index
			var count: int = story.data.clips.size()
			var enabled := [true,not story.track().path.is_empty(),count<Story.LIMIT,at>0,at<count-1,count>1]
			for i in MOVES.size():_card("part/"+str(i),i,3,MOVES[i],MOVE_TITLES[i],0,false,enabled[i])
		"shelf","album":_build_page()
		"details":
			areas.up = Rect2(165,123,202,74)
			_mount_detail()
		"delete","first_save","retry","quota":
			areas.cancel = Rect2(242,486,320,86)
			areas.confirm = Rect2(635,486,393,86)
	queue_redraw()

func _mount_detail() -> void:
	if not selected.is_empty():
		_cover(selected,Vector2(481,383),555)
		areas.watch_saved = Rect2(814,241,251,87)
		areas.edit_saved = Rect2(814,358,251,87)
	areas.erase_play = Rect2(814,525,251,80)

func tick(dt: float, motion: bool) -> void:
	if mode=="delete" and pressed=="confirm":
		_sync_hold(dt)
		queue_redraw()
	elif mode in ["effects","rests"] and motion:
		tick_time += dt
		var n: int = int(tick_time/Story.BEAT)%story.current().time
		if n!=preview_beat:
			preview_beat = n
			queue_redraw()

func hit(point: Vector2) -> String:
	for name_ in areas:
		if areas[name_].has_point(point):return name_
	return ""

func touch(kind: String, p: Vector2) -> String:
	if kind!="cancel" and not p.is_finite():
		kind = "cancel"
	# 宽按钮上来回滑动不算家长确认。松手也要检查，避免低帧下漏掉最后一段位移。
	if kind in ["move","up"] and mode=="delete" and pressed=="confirm" and (p.distance_to(origin)>HOLD_RADIUS or hit(p)!="confirm"):
		kind = "cancel"
	if kind=="cancel":
		pressed = ""
		_reset_hold()
		dragged = false
		queue_redraw()
		return ""
	if kind=="down":
		origin = p
		pressed = hit(p)
		_reset_hold()
		if mode=="delete" and pressed=="confirm":last_hold_msec = Time.get_ticks_msec()
		dragged = false
		pager = page
		queue_redraw()
		return ""
	var delta := p-origin
	if delta.length()>42:dragged = true
	if pressed=="strip":
		var track: Rect2 = areas.strip
		pager = roundi(clampf((p.x-track.position.x-24)/(track.size.x-48),0,1)*(_pages()-1))
		queue_redraw()
	if kind!="up":return ""
	if mode=="delete" and pressed=="confirm":_sync_hold(0.0)
	var action := pressed
	var ready := held>=HOLD
	pressed = ""
	_reset_hold()
	queue_redraw()
	if action=="strip":return "page/"+str(pager)
	if mode in ["album","shelf"] and absf(delta.x)>108 and absf(delta.x)>1.4*absf(delta.y):
		var go := "next" if delta.x<0 else "prev"
		return go if areas.has(go) else ""
	if action!=hit(p) or (dragged and mode!="delete"):return ""
	if action=="confirm" and mode=="delete" and not ready:return "short"
	if choices.has(action) and not choices[action][4] and not action.begins_with("item/"):return ""
	return action

func _tile(code: String, color: Color, active: bool = false) -> Rect2:
	var r: Rect2 = areas[code]
	if pressed==code:r.position.y += 3
	plate(r,color,25,3 if pressed==code else 6,GOLD if active else Color.WHITE,5 if active else 3)
	return r

func _draw() -> void:
	if mode.is_empty():return
	draw_rect(Rect2(0,96,1280,624),Color("#37223c91"))
	plate(Rect2(137,105,1006,578),MILK,44,7,Color.WHITE,5)
	label(TITLES[mode],Vector2(640,161),37,ink,512)
	icons.glyph(self,"close",_tile("close",RED).get_center(),27,0,Color.WHITE)
	for code in choices:
		var option: Array = choices[code]
		var enabled: bool = option[4]
		var bg := Color("#fff0b7") if option[3] else Color("#fffdf4")
		var r := _tile(code,bg if enabled else Color("#e9dfce"),option[3])
		var center := r.get_center()
		var tint := TEAL if enabled else Color("#baae98")
		if not option[0].is_empty():
			var icon_size := 67.0 if option[0]=="effect" else minf(58.0,r.size.y*0.32)
			icons.glyph(self,option[0],center-Vector2(0,20),icon_size,option[2],tint)
		var caption := r.end.y-(23 if code.begins_with("item/") else 29)
		label(option[1],Vector2(center.x,caption),26 if r.size.y<180 else 30,ink if enabled else Color("#8f827b"),r.size.x-15)
	if areas.has("up"):pill(areas.up,"回去选",GOLD,27,ink)
	if areas.has("new"):pill(areas.new,"新故事",TEAL,28)
	if areas.has("visibility"):
		var on: bool = story.current().tracks[which].show
		var r := _tile("visibility",GOLD)
		icons.glyph(self,"visibility",r.get_center()-Vector2(62,0),23,0 if on else 1)
		label("这一段休息" if on else "这一段出场",r.get_center()+Vector2(25,0),24,ink,138)
	match mode:
		"album","shelf":_draw_pages()
		"details":_draw_details()
		"effects":_draw_effects()
		"rests":_draw_rests()
		"tempo":
			var active: int = story.current().time
			for i in active:Pigment.dot(self,Vector2(432+(i-(active-1)*0.5)*48,579),13,TEAL)
			var r := _tile("rests",Color("#c7f0e0"))
			icons.glyph(self,"step",r.get_center()-Vector2(94,0),24,0,TEAL)
			label("停一拍",r.get_center()+Vector2(28,0),31,ink)
		"first_save","quota","retry","delete":_confirm()

func _draw_pages() -> void:
	if entries.is_empty():
		icons.glyph(self,"book" if mode=="shelf" else "album",Vector2(640,339),79)
		label("排好故事点收藏，就会在这里" if mode=="shelf" else "画册里还没有画，先回画纸画几笔吧",Vector2(640,472),31,ink,816)
	if areas.has("prev"):pill(areas.prev,"上一页",TEAL)
	if areas.has("next"):pill(areas.next,"下一页",TEAL)
	if areas.has("strip"):
		var r: Rect2 = areas.strip
		var current := page if pressed!="strip" else pager
		var line := PackedVector2Array([r.position+Vector2(24,56),r.end-Vector2(24,30)])
		Pigment.stroke(self,line,Color("#e4c699"),10)
		Pigment.dot(self,line[0].lerp(line[1],float(current)/maxi(1,_pages()-1)),15,RED)
		label("%d / %d"%[current+1,_pages()],r.get_center()-Vector2(0,24),25,ink)

func _draw_details() -> void:
	plate(Rect2(184,240,594,289),Color.WHITE,25,4,Sheet.PEACH,4)
	if selected.is_empty():label("这份故事暂时打不开",Vector2(481,383),31,ink)
	else:
		label("一共 "+str(selected.show.clips.size())+" 段",Vector2(481,578),29,ink)
		pill(areas.watch_saved,"看故事",TEAL)
		pill(areas.edit_saved,"再排一版",GOLD,29,ink)
	pill(areas.erase_play,"整理这份",Color("#fbd3be"),27,ink)

func _draw_effects() -> void:
	var clip: Dictionary = story.current()
	for j in clip.time:
		var key := "cue/"+str(j)
		var selected_id: int = clip.events[j]
		var r := _tile(key,Color("#f2dfff") if selected_id else Color("#d8efea"),j==preview_beat)
		var center := r.get_center()
		if selected_id:icons.glyph(self,"effect",center,55,selected_id-1)
		else:label(str(j+1),center,32,TEAL)
		if j==preview_beat:Pigment.dot(self,center+Vector2(0,58),5,RED)
	pill(areas.perform,"演这一段",VIOLET)
	pill(areas.done,"排好了",TEAL)

func _draw_rests() -> void:
	var clip: Dictionary = story.current()
	for slot in 2:
		var t: Dictionary = clip.tracks[slot]
		if not t.show:continue
		var tint: Color = Stage.TEAM[slot]
		for j in clip.time:
			var key := "hold/"+str(slot)+"/"+str(j)
			var stop: bool = (t.get("rests",0)&(1<<j))!=0
			var r := _tile(key,Color("#f5ded0") if stop else tint.lightened(0.77),j==preview_beat)
			var center := r.get_center()
			icons.glyph(self,"pause" if stop else "step",center-Vector2(0,13),23,0,Icons.INK if stop else tint)
			label(str(j+1),center+Vector2(0,25),23,ink)
			if j==0:Pigment.dot(self,Vector2(245,center.y+52),7.0,tint)
	pill(areas.reset,"都动起来",GOLD,27,ink)
	pill(areas.perform,"演这一段",VIOLET)
	pill(areas.done,"排好了",TEAL)

func _confirm() -> void:
	var text := ["先把正在排的故事收好。","下一次，还能在故事架里找到它。","接着排","收藏再换"]
	match mode:
		"delete":text = ["从故事架移除这份故事？","只移除这份收藏，草稿和画册里的原作会保留。","留下来","长按移除"]
		"retry":text = ["请大人帮忙腾出储存空间。","故事还在这里，先别关闭画室。","接着排","重试保存"]
		"quota":text = ["故事架能放的故事有限。","请大人帮忙整理，原画不会受影响。","接着排","看故事架"]
	label(text[0],Vector2(640,295),36,ink,824)
	label(text[1],Vector2(640,380),29,ink,810)
	pill(areas.cancel,text[2],GOLD,29,ink)
	pill(areas.confirm,text[3],RED if mode=="delete" else TEAL,30)
	if mode=="delete" and held>0.0:
		var r: Rect2 = areas.confirm
		draw_rect(Rect2(r.position+Vector2(27,67),Vector2((r.size.x-54)*held/HOLD,6)),Color.WHITE)
