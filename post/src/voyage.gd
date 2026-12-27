extends "res://src/trip_record.gd"
## 远行负责故事、复习和学习进度。界面绘制、点击和三维机关分别复用同一批坐标与状态。
const Nav=preload("res://src/trip_nav.gd")
const Learn=preload("res://src/trip_learn.gd")
const Toys=preload("res://src/trip_toys.gd")
const Touch=preload("res://src/trip_touch.gd")
const Pen=preload("res://src/trip_pen.gd")
const StoryStage=preload("res://src/story_stage.gd")
const STUDY:=["play","read","choose","trace","say"]
const NAVIGATION:=["world","path","group","book"]
const PROMPTS:=["把圆球推到右边","把徽章送回影子里","划过三颗露珠","找出一样的图案","把信送进邮筒","拼好两块小拼图"]
const Wardrobe=preload("res://src/wardrobe.gd")
var new_look:=""
# 找相同图案时让候选来自容易区分的类别，避免三个相似的人脸挤在一起。
const PICTURE_SETS:=[[287,282,284,288],[380,732,138,907],[124,225,88,227],[203,248,519,198],
	[315,466,296,115],[608,187,626,151],[52,128,135,159],[542,172,175,165],[123,241,121,1062]]

# 仅拦截邮票册页面的控件与贴纸热区布局，其余页面完全直通原始 Touch 实现。
class _BookTouchProxy extends RefCounted:
	var _base

	func _init(base_touch) -> void:
		_base = base_touch

	func area(voy_ref, id: String, x: float, y: float, w: float, h: float) -> void:
		_base.area(voy_ref, id, x, y, w, h)

	func controls(game_ref, voy_ref) -> void:
		_base.controls(game_ref, voy_ref)
		if str(voy_ref.page) == "book":
			voy_ref._apply_book_layout(game_ref)

	func turn(game_ref, voy_ref, step: int) -> void:
		_base.turn(game_ref, voy_ref, step)

	func action(game_ref, voy_ref, id: String) -> void:
		_base.action(game_ref, voy_ref, id)

	func press(game_ref, voy_ref, p: Vector2) -> void:
		_base.press(game_ref, voy_ref, p)

	func drag(game_ref, voy_ref, p: Vector2) -> void:
		_base.drag(game_ref, voy_ref, p)

	func release(game_ref, voy_ref, p: Vector2, id: String) -> void:
		_base.release(game_ref, voy_ref, p, id)

var nav=Nav.new()
var lessons=Learn.new()
var toys=Toys.new()
var touch=_BookTouchProxy.new(Touch.new())
var pen=Pen.new()
var story_stage=StoryStage.new()
var story_return:Dictionary={}
var rects:Dictionary={}
var page:="world"
var sheet:=0
var zone:=0
var group:=0
var index:=0
var focus:=-1
var story:=-1
var book_from:="world"
var mixed:=false
var questions:Array=[]
var round_no:=0
var order:Array=[]
var target:=0
var hold:=0.0
var hit:=-1
var errors:=0
var paths:Array=[]
var stroke:=0
var extra:=false
var slide:=0.0
var pieces:=0
var fallbacks:=0
var silent_story:=0.0

func card() -> Dictionary:
	return cards[index]

func rect(id:String) -> Rect2:
	return rects.get(id,Rect2())

func book_metrics() -> Dictionary:
	# 邮票册唯一几何真源：依据实际顶栏与底栏安全区高度连续自适配书册，杜绝手机端书底压按钮或进度条。
	var base_top: float = 112.0
	var base_h: float = 462.0
	var base_w: float = 980.0
	var top_y: float = 55.0
	var toolbar_y: float = 55.0
	var left_edge: float = 0.0
	var foot_y: float = 642.0
	if g != null and g.layout != null:
		top_y = float(g.layout.top_y)
		toolbar_y = float(g.layout.toolbar_y)
		left_edge = float(g.layout.left_edge)
		foot_y = 642.0 + float(g.layout.foot_shift)
	var max_cover_bot: float = minf(base_top + base_h, foot_y - 90.0)
	var top_floor: float = maxf(98.0, top_y + 44.0)
	# 窄宽屏下顶栏跨岛胶囊会水平覆盖至书本左上/右上角上方，书顶按 toolbar_y 自动下让避免压角。
	if left_edge + 283.0 > 640.0 - base_w * 0.45 - 8.0:
		top_floor = maxf(top_floor, toolbar_y + 38.0)
	var cover_top: float = maxf(base_top, top_floor)
	var cover_h: float = base_h
	if max_cover_bot < cover_top + base_h:
		cover_top = top_floor
		var avail_h: float = maxf(360.0, max_cover_bot - cover_top)
		cover_h = minf(base_h, avail_h)
	var sc: float = clampf(cover_h / base_h, 0.78, 1.0)
	cover_h = base_h * sc
	var cover_w: float = base_w * sc
	var cover_y: float = cover_top if sc >= 0.999 else (cover_top + (max_cover_bot - cover_top - cover_h) * 0.5)
	var cover_r: Rect2 = Rect2(640.0 - cover_w * 0.5, cover_y, cover_w, cover_h)

	var orig_xs: Array[float] = [289.0, 499.0, 781.0, 991.0]
	var stamp_rects: Array[Rect2] = []
	var sw: float = 184.0 * sc
	var sh: float = 186.0 * sc
	for slot_i in 8:
		var col_i: int = (slot_i % 2) + 2 * (slot_i >> 2)
		var orig_x: float = orig_xs[col_i]
		var orig_y: float = 246.0 if (slot_i & 2) == 0 else 455.0
		var sx: float = 640.0 + (orig_x - 640.0) * sc
		var sy: float = cover_y + (orig_y - base_top) * sc
		stamp_rects.append(Rect2(sx - sw * 0.5, sy - sh * 0.5, sw, sh))

	return {
		"scale": sc,
		"cover": cover_r,
		"foot_y": foot_y,
		"stamps": stamp_rects
	}

func _apply_book_layout(game_ref) -> void:
	# 仅用于邮票册：同步 8 枚邮票热区，并拉开退出、顶栏次级跨岛与底栏主翻页的对齐与主次层级。
	var bm: Dictionary = book_metrics()
	var stamp_rects: Array = bm["stamps"]
	for slot_i in mini(8, stamp_rects.size()):
		rects["stamp" + str(slot_i)] = stamp_rects[slot_i]

	var foot_y: float = float(bm["foot_y"])
	var lay = game_ref.layout
	var safe_r: Rect2 = lay.safe
	var bar_y: float = float(lay.toolbar_y)
	var area_tint: Color = Color("#129c8e")
	var flip_tint: Color = Color("#d96f28")

	# 1. 左上退出键改用闭合叉号 close，彻底告别与底栏左翻页 < 撞脸，保留原中心与尺寸。
	var back_r: Rect2 = Rect2(float(lay.left_edge) + 23.0, bar_y - 42.0, 84.0, 84.0)
	if game_ref.controls.has("back"):
		var back_arr: Array = game_ref.controls["back"]
		if back_arr.size() >= 5 and back_arr[0] is Rect2:
			back_r = back_arr[0]
			game_ref.controls["back"] = [back_r, "", "close", false, back_arr[4]]

	var set_r: Rect2 = Rect2(float(lay.right_edge) - 107.0, bar_y - 42.0, 84.0, 84.0)
	if game_ref.controls.has("settings"):
		var set_arr: Array = game_ref.controls["settings"]
		if set_arr.size() >= 1 and set_arr[0] is Rect2:
			set_r = set_arr[0]

	# 2. 顶栏跨岛入口对齐 toolbar_y 与退出/暂停键齐平，改用奶油次级胶囊配双箭头，主次清晰且严避两侧圆钮。
	if game_ref.controls.has("trip_prev_area"):
		var prev_arr: Array = game_ref.controls["trip_prev_area"]
		if prev_arr.size() >= 1 and prev_arr[0] is Rect2:
			var prev_r: Rect2 = prev_arr[0]
			var prev_cx: float = prev_r.get_center().x
			var prev_x0: float = maxf(back_r.end.x + 24.0, prev_cx - 34.0)
			var prev_x1: float = minf(prev_x0 + 152.0, 428.0)
			if prev_x1 < prev_cx + 24.0:
				prev_x1 = minf(436.0, prev_cx + 42.0)
			var prev_box: Rect2 = Rect2(prev_x0, bar_y - 32.0, maxf(84.0, prev_x1 - prev_x0), 64.0)
			game_ref.controls["trip_prev_area"] = [prev_box, "上一岛", "double_back", false, area_tint]

	if game_ref.controls.has("trip_next_area"):
		var next_arr: Array = game_ref.controls["trip_next_area"]
		if next_arr.size() >= 1 and next_arr[0] is Rect2:
			var next_r: Rect2 = next_arr[0]
			var next_cx: float = next_r.get_center().x
			var next_x1: float = minf(set_r.position.x - 24.0, next_cx + 34.0)
			var next_x0: float = maxf(next_x1 - 152.0, 852.0)
			if next_x0 > next_cx - 24.0:
				next_x0 = maxf(844.0, next_cx - 42.0)
			var next_w: float = maxf(84.0, next_x1 - next_x0)
			var next_box: Rect2 = Rect2(next_x1 - next_w, bar_y - 32.0, next_w, 64.0)
			game_ref.controls["trip_next_area"] = [next_box, "下一岛", "double_next", false, area_tint]

	# 3. 底栏左右翻页按钮保留暖橘实心主胶囊与原热区（含 332/948 坐标），作为儿童高频逐页主入口。
	if game_ref.controls.has("trip_page_left"):
		var pl_x1: float = 380.0
		var pl_x0: float = maxf(safe_r.position.x + 8.0, 220.0)
		var pl_w: float = maxf(96.0, pl_x1 - pl_x0)
		var pl_box: Rect2 = Rect2(pl_x1 - pl_w, foot_y - 42.0, pl_w, 84.0)
		game_ref.controls["trip_page_left"] = [pl_box, "上一页", "back", true, flip_tint]

	if game_ref.controls.has("trip_page_right"):
		var pr_x0: float = 900.0
		var pr_x1: float = minf(safe_r.end.x - 8.0, 1060.0)
		var pr_box: Rect2 = Rect2(pr_x0, foot_y - 42.0, maxf(96.0, pr_x1 - pr_x0), 84.0)
		game_ref.controls["trip_page_right"] = [pr_box, "下一页", "next", true, flip_tint]

func get_paths(i:int) -> Array:
	var raw:Array=super.get_paths(i)
	if raw.is_empty():return raw
	return _fit_trace_paths(raw)

func _fit_trace_paths(raw:Array) -> Array:
	var min_x:float=INF
	var max_x:float=-INF
	var min_y:float=INF
	var max_y:float=-INF
	var pt_count:int=0
	for stroke_v in raw:
		var stroke:PackedVector2Array=stroke_v
		for p in stroke:
			min_x=minf(min_x,p.x)
			max_x=maxf(max_x,p.x)
			min_y=minf(min_y,p.y)
			max_y=maxf(max_y,p.y)
			pt_count+=1
	if pt_count==0:return raw

	# 与 trip_learn.gd 的米字格及笔宽共享同一安全内框，确保路径绘制与手势判定使用同一坐标
	var safe_r:Rect2=lessons.trace_safe_rect(raw.size())
	var raw_center:Vector2=lessons.trace_raw_center()
	var grid_center:Vector2=safe_r.get_center()
	var base_shift:Vector2=grid_center-raw_center

	var s_min_x:float=min_x+base_shift.x
	var s_max_x:float=max_x+base_shift.x
	var s_min_y:float=min_y+base_shift.y
	var s_max_y:float=max_y+base_shift.y
	var span_x:float=s_max_x-s_min_x
	var span_y:float=s_max_y-s_min_y
	var scale:float=1.0
	if span_x>safe_r.size.x and span_x>0.001:
		scale=minf(scale,safe_r.size.x/span_x)
	if span_y>safe_r.size.y and span_y>0.001:
		scale=minf(scale,safe_r.size.y/span_y)

	# 仅在超出米字格安全内框时最小幅度等比收框并归位，短笔画单字原大保留不退化
	var box_c:Vector2=Vector2((s_min_x+s_max_x)*0.5,(s_min_y+s_max_y)*0.5)
	var half_x:float=span_x*0.5*scale
	var half_y:float=span_y*0.5*scale
	var lo_x:float=safe_r.position.x+half_x
	var hi_x:float=safe_r.end.x-half_x
	var target_cx:float=grid_center.x if lo_x>=hi_x else clampf(box_c.x,lo_x,hi_x)
	var lo_y:float=safe_r.position.y+half_y
	var hi_y:float=safe_r.end.y-half_y
	var target_cy:float=grid_center.y if lo_y>=hi_y else clampf(box_c.y,lo_y,hi_y)
	var target_c:Vector2=Vector2(target_cx,target_cy)
	var raw_box_c:Vector2=Vector2((min_x+max_x)*0.5,(min_y+max_y)*0.5)

	if is_equal_approx(scale,1.0) and target_c.distance_squared_to(raw_box_c)<0.01:
		return raw

	var fitted:Array=[]
	for stroke_v in raw:
		var stroke:PackedVector2Array=stroke_v
		var out:PackedVector2Array=PackedVector2Array()
		out.resize(stroke.size())
		for k in stroke.size():
			out[k]=target_c+(stroke[k]-raw_box_c)*scale
		fitted.append(out)
	return fitted

func begin() -> void:
	suggest=recommend()
	zone=floori(suggest/40.0)
	group=suggest>>2
	world()

func world() -> void:
	mixed=false
	suggest=recommend()
	sheet=floori(zone/3.0)
	show("world")

func path(z:int,keep_sheet:=-1) -> void:
	zone=z
	suggest=recommend()
	if floori(suggest/40.0)!=z:
		suggest=z*40
		for j in range(z*10,z*10+10):
			if not delivered(j):
				suggest=next_in(j)
				break
	group=suggest>>2
	sheet=1 if group%10>=5 else 0
	if keep_sheet in [0,1]:sheet=keep_sheet
	show("path")

func open_group(k:int) -> void:
	mixed=false
	group=k
	zone=floori(k/10.0)
	sheet=1 if k%10>=5 else 0
	suggest=last if last>>2==k and (not earned(last) or visits.has(cards[last].c)) else next_in(k)
	show("group")

func has_story(k:int) -> bool:
	return story_stage.has_level(k)

func open_story(k:int,back_to:Dictionary={}) -> bool:
	if not story_stage.load_level(self,g,k):
		return false
	mixed=false
	story_return=back_to.duplicate(true)
	group=k
	zone=floori(float(k)/10.0)
	sheet=1 if k%10>=5 else 0
	show("story")
	return true

func story_destination() -> String:
	if total(group)<4:return "learn"
	return "group" if delivered(group) else "review"

func finish_story_next() -> void:
	# 按钮与跳转共用同一判断，离开舞台统一由 show 处理。
	match story_destination():
		"learn":open_letter(next_in(group))
		"review":start_review(false)
		_:open_group(group)

func resume() -> void:
	var i:=recommend()
	var k:=i>>2
	if visits.has(cards[i].c) or total(k)<4:open_letter(i)
	elif not delivered(k):
		group=k
		zone=floori(k/10.0)
		start_review(false)
	else:open_group(k)

func open_letter(n:int) -> void:
	if n<0 or n>=cards.size():return
	index=n
	group=n>>2
	zone=floori(n/40.0)
	last=n
	mixed=false
	paths=[]
	questions.clear()
	var visit:Dictionary=visits.get(card().c,{})
	pieces=int(visit.get("pieces",0))
	stroke=int(visit.get("stroke",0))
	extra=visit.get("extra",false)
	var phase:String=visit.get("phase","play")
	var masks:=[0,0,7,0,0,3]
	if pieces!=0 and (phase!="play" or pieces>=int(masks[card().toy])):pieces=0
	show(phase)

func show(next:String) -> void:
	if page=="story" and next!="story":story_stage.leave()
	g.reset_moment()
	g.paused=false
	g.audio.freeze(false)
	g.mode="voyage"
	g.stage.current_scene=""
	page=next
	g.fade=.58
	story=-1
	order=[]
	target=0
	hit=-1
	hold=0
	errors=0
	slide=0
	g.focus_x=640
	match page:
		"world":g.speak_one("far_world")
		"path":g.say(["far_area%02d"%zone,"far_path"])
		"group":g.speak_one("far_mail" if total(group)==4 and not delivered(group) else "far_group")
		"book":g.speak_one("far_book")
		"story":story_stage.enter()
		"play":
			if card().toy==3:options(3,true)
			g.speak_one("far_play"+str(card().toy))
		"read":narrate(index)
		"choose":
			options(2 if zone<3 else 3)
			g.say(["far_find",char_key(index)])
		"trace":
			if paths.is_empty():paths=get_paths(index)
			if stroke>=paths.size():stroke=0
			pen.prepare(paths[stroke])
			g.speak_one("far_trace")
		"say":invite()
		"award":
			g.cheer=1
			g.audio.fx("pop")
			g.speak_one("far_stamp"+str(index%4))
		"review":
			index=questions[round_no]
			options(4)
			var keys:Array=[word_key(index)]
			if round_no==0:keys.push_front("far_bottle" if mixed else "far_match")
			g.say(keys)
		"send":g.speak_one("far_send")
		"prize":
			g.audio.fx("pop")
			g.speak_one("far_memory" if mixed else ("far_all" if sent.size()==groups.size() else "far_win"))
	if page in STUDY:checkpoint()
	g.refresh()

func char_key(i:int) -> String:
	return ("say" if i<4 else "vc")+str(i)

func word_key(i:int) -> String:
	return "vw"+str(i)

func line_key(i:int) -> String:
	return "vs"+str(i)

func narrate(i:int) -> void:
	g.say([char_key(i),word_key(i),line_key(i)])

func invite() -> void:
	g.reader.warm()
	g.say([char_key(index)] if g.reader.family_mode() else ["far_say",char_key(index)])

func checkpoint() -> void:
	if page not in STUDY:return
	visits[card().c]={"phase":page,"pieces":pieces,"stroke":stroke,"extra":extra}
	save()

func options(count:int,by_icon:=false) -> void:
	# 先选本组的字。同音字、同图和同一词语都不能作为本题的干扰项。
	var images:Dictionary={}
	var sounds:Dictionary={}
	var words:Dictionary={}
	order=[]
	var near:=range((index>>2)*4,(index>>2)*4+4)
	var start:=floori(index/40.0)*40
	var local:=range(start,start+40)
	var preferred:Array=questions.duplicate() if page=="review" else near
	if by_icon:
		preferred=[]
		for family in PICTURE_SETS:
			var clash:=false
			for id in family:
				if cards[id].icon==card().icon:clash=true
			if not clash:preferred.append(family.pick_random())
	preferred.shuffle()
	local.shuffle()
	for id in [index]+preferred+local:
		var v:Dictionary=cards[id]
		if images.has(v.icon) or words.has(v.word) or sounds.has(v.sound):continue
		if v.has("alternate") and sounds.has(v.alternate):continue
		images[v.icon]=true
		words[v.word]=true
		sounds[v.sound]=true
		if v.has("alternate"):sounds[v.alternate]=true
		order.append(id)
		if order.size()==count:break
	order.shuffle()
	if by_icon:target=order.find(index)

func listen() -> void:
	if not g.state.voice:
		g.flash("打开语音引导就能听到啦")
		return
	match page:
		"story":story_stage.listen()
		"play":g.speak_one("far_play"+str(card().toy))
		"read":narrate(index)
		"trace":g.speak_one("far_trace")
		"choose":g.speak_one(char_key(index))
		"review":g.speak_one(word_key(index))
		"say":
			g.example=false
			invite()

func say_sample(example:bool) -> void:
	if g.reader.busy():return
	if not g.state.voice:
		g.flash("打开语音引导就能听到啦")
		return
	g.example=example
	g.speak_one(line_key(index) if example else char_key(index))

func check_reading(dt:float) -> void:
	if g.example and g.audio.current=="" and g.idle>3.6:g.example=false
	var before:String=g.reader.status
	var heard:int=g.reader.poll(dt)
	if heard>=0:
		if confirm(heard):return
		g.reader.transition("retry")
	if before==g.reader.status:return
	if g.reader.status in ["retry","quiet"]:g.say(["far_retry",char_key(index)])
	elif g.reader.status=="ready" and before in ["request","settings","denied"]:invite()
	g.refresh()

func confirm(heard:int) -> bool:
	if page!="say" or g.mode!="voyage" or g.paused or g.backgrounded or g.reader.status!="heard":return false
	if heard<0:return false
	if card().sound!=heard and int(card().get("alternate",-1))!=heard:return false
	return _award_reading()

func parent_read() -> bool:
	if page!="say" or g.mode!="voyage" or g.paused or g.backgrounded or not g.reader.family_mode():return false
	return _award_reading()

func _award_reading() -> bool:
	var first:=not earned(index)
	var before:=Wardrobe.look(self)
	stamps[card().c]=true
	_announce_look(before)
	visits.erase(card().c)
	if first and not schedules.has(card().c):schedule(index,true,false)
	save()
	show("award")
	return true

func _announce_look(previous:String) -> void:
	var current:=Wardrobe.look(self)
	new_look=Wardrobe.LOOK_NAMES[current] if current!=previous else ""

func start_review(random_set:bool) -> void:
	if random_set and count_all()<4:
		g.flash("先收集四枚邮票吧")
		g.speak_one("far_rest")
		return
	if not random_set and total(group)!=4:return
	mixed=random_set
	if not mixed:last=group*4
	var key:=review_id()
	var stored:Dictionary=reviews.get(key,{})
	questions=[]
	round_no=int(stored.get("round",0))
	if stored.has("letters"):
		for c in stored.letters:questions.append(ids[c])
	else:
		questions=mixed_letters() if mixed else range(group*4,group*4+4)
		if not mixed:questions.shuffle()
		remember_review()
	show("review")

func review_id() -> String:
	return "mixed" if mixed else str(groups[group].letters)

func remember_review() -> void:
	var letters:=""
	for i in questions:letters+=cards[i].c
	reviews[review_id()]={"letters":letters,"round":round_no}
	save()

func answer(i:int) -> void:
	if hold>0 or i<0 or i>=order.size():return
	if order[i]!=index:
		errors+=1
		g.wrong=i
		g.shake=.55
		g.audio.fx("soft")
		g.say(["far_again",word_key(index) if page=="review" else char_key(index)])
		schedule(index,false,false)
		save()
		return
	hit=i
	g.cheer=.65
	g.audio.silence()
	g.audio.fx("pop")
	hold=.55 if g.state.motion else .28
	g.refresh()

func proceed() -> void:
	match page:
		"play":show("read")
		"choose":
			if paths.is_empty():paths=get_paths(index)
			if not extra and paths.size()<=4:
				stroke=0
				show("trace")
			else:show("say")
		"trace":
			if extra:show("choose")
			else:show("say")
		"review":
			schedule(index,errors==0,mixed)
			if round_no<3:
				round_no+=1
				remember_review()
				show("review")
			else:
				reviews.erase(review_id())
				var before:=Wardrobe.look(self)
				if not mixed:sent[groups[group].letters]=true
				_announce_look(before)
				save()
				show("send")

func next_stroke(p:Vector2) -> void:
	# 在书写框里反复找不到星星，也要像写偏时那样得到示范。
	if not pen.active and Rect2(414,111,452,454).has_point(p):pen.misses+=1
	if pen.finish(p):
		stroke+=1
		g.audio.fx("snap")
		if stroke==paths.size():
			hold=.48 if g.state.motion else .23
			g.refresh()
		else:
			pen.prepare(paths[stroke])
			checkpoint()
	elif pen.misses>=2:
		if g.audio.current=="":g.speak_one("far_resume")
		g.demo=0

func tick(dt:float) -> void:
	if page=="story":
		story_stage.tick(dt)
		return
	if page=="say":check_reading(dt)
	if hold>0:
		hold=maxf(0,hold-g.frame_time)
		if hold<=0:proceed()
		return
	if page=="award" and g.elapsed>=1.35 and (g.audio.current=="" or g.elapsed>3.6):open_group(group)
	elif page=="send" and g.elapsed>=3.15 and (g.audio.current=="" or g.elapsed>4.5):show("prize")
	elif page=="group" and story>=0:
		silent_story-=g.frame_time
		if g.audio.current=="" and (g.state.voice or silent_story<=0):play_story(story+1)
	elif not g.hint_spoken and g.idle>7.0 and g.audio.current=="":
		g.hint_spoken=true
		match page:
			"play":g.speak_one("far_help")
			"read":g.speak_one("far_read")
			"choose","review":listen()
			"trace":
				if not pen.active:
					g.demo=0
					g.speak_one("far_resume")

func play_story(part:int) -> void:
	story=part if part<4 else -1
	silent_story=3
	if story<0:g.audio.silence()
	else:g.speak_one(line_key(group*4+part))
	g.refresh()

func back() -> void:
	match page:
		"world":g.go("home")
		"path":world()
		"group":path(zone,1 if group%10>=5 else 0)
		"book":
			save()
			focus=-1
			if book_from=="home":g.go("home")
			elif book_from=="world":world()
			else:show(book_from)
		"story":
			var ret:Dictionary=story_return.duplicate(true)
			match str(ret.get("mode","")):
				"path":path(int(ret.get("zone",zone)),int(ret.get("sheet",sheet)))
				_:open_group(int(ret.get("group",group)))
		_:
			if mixed:world()
			else:open_group(group)

func done_piece(i:int) -> bool:
	return i>=0 and (pieces & (1<<i))!=0

func play_tip() -> String:
	return PROMPTS[card().toy]

func socket(i:int) -> Vector2:
	match card().toy:
		0:return Vector2(808,430)
		1:return Vector2(826,334)
		4:return Vector2(836,314)
		5:return Vector2(567+i*146,309)
	return Vector2(640,360)

func play_pos(i:int) -> Vector2:
	match card().toy:
		0:return Vector2(472+336*slide,430)
		2:return Vector2(427+i*213,294 if i==1 else 394)
		3:return Vector2(408+i*232,420)
	if done_piece(i):return socket(i)
	if g.selected==i and g.dragging:return g.pointer
	if card().toy==1:return Vector2(416,381)
	if card().toy==4:return Vector2(422,395)
	return Vector2(365+550*i,416)

func sweep(a:Vector2,b:Vector2) -> void:
	for i in 3:
		var p:=play_pos(i)
		var closest:=Geometry2D.get_closest_point_to_segment(p,a,b) if a!=b else a
		if closest.distance_to(p)<=96:place(i)

func place(i:int) -> void:
	if done_piece(i) or hold>0:return
	var kind:int=card().toy
	if kind==3 and i!=target:
		errors+=1
		g.wrong=i
		g.shake=.52
		g.audio.fx("soft")
		g.speak_one("far_play3")
		return
	pieces|=1<<i
	if kind==0:slide=1
	g.audio.fx("snap")
	if (kind==2 and pieces!=7) or (kind==5 and pieces!=3):
		checkpoint()
		return
	g.cheer=.6
	g.audio.silence()
	hold=.65 if g.state.motion else .25
	g.refresh()

func paint(h) -> void:
	if page in NAVIGATION:nav.paint(h,g,self)
	elif page=="story":story_stage.paint(h)
	elif page=="play":toys.paint(h,g,self)
	elif page=="say":h.speak_view()
	else:lessons.paint(h,g,self)

func make(stage) -> void:
	if page=="story":
		story_stage.make(stage)
		return
	var backdrop:int=floori(book_page/5.0) if page=="book" else zone
	stage.bg("meadow" if page=="world" else "land%02d"%(backdrop+1))
	match page:
		"world":
			_make_nav_world(stage)
		"path":
			_make_nav_path(stage)
		"group":
			_make_nav_group(stage)
		_:
			if page in ["play","send"]:toys.make(stage,self)

func pose(stage) -> void:
	if page=="story":
		story_stage.pose(stage)
		return
	var helper:="heart"
	match page:
		"world":
			_pose_nav_world(stage)
		"path":
			var px: float = clampf(108.0, float(g.layout.safe.position.x) + 56.0, 152.0)
			var py: float = minf(610.0, 616.0 + minf(0.0, float(g.layout.foot_shift)) * 0.35)
			stage.cast(helper, px, py, 166.0, 0.25)
			_nav_sync_helper_lighting(stage, helper)
			_pose_nav_path(stage)
		"group":
			var gx: float = clampf(106.0, float(g.layout.safe.position.x) + 56.0, 150.0)
			var gy: float = minf(612.0, 618.0 + minf(0.0, float(g.layout.foot_shift)) * 0.35)
			stage.cast(helper, gx, gy, 168.0, 0.26)
			_nav_sync_helper_lighting(stage, helper)
			_pose_nav_group(stage)
		"book":pass
		"play","read","choose","trace","review","say","award","send","prize":
			_pose_study_actors(stage, helper)
		_:
			_pose_study_actors(stage, helper)
	if page in ["play","send"]:toys.pose(stage,g,self)

func status() -> String:
	# 只记录关卡、触摸与进度，不记录收音、音量或识别内容。
	var out:String=" page=%s area=%d sheet=%d group=%d card=%d toy=%d pieces=%d stroke=%d q=%d book=%d earned=%d sent=%d story=%d"%[
		page,zone,sheet,group,index,card().toy,pieces,stroke,round_no,book_page,count_all(),sent.size(),story]
	if page=="story":
		out+=" "+story_stage.debug_status()
	return out


# ==============================================================================
# 导航页三维立体布景（world 立体浮岛沙盘 / path 草坡台基 / group 圆鼓展台）
# ==============================================================================

# 30 个主题区拱窗内三维立体道具策展表：[主件编号, 配角编号, 布局模式]
# 布局模式：0=前左大件落地+后右配角落地，1=前左大件落地+右上配角轻浮，2=双空中轻浮
# 全部 60 件道具彼此唯一，且与本区 10 组原有圆徽章零重复。
const NAV_WORLD_PROPS: Array = [
	[17, 1199, 1],   # 0  心愿人家：温馨庭院小屋 + 悬浮粉红双爱心
	[46, 47, 1],     # 1  暖暖小屋：温暖小床 + 暖光小吊灯
	[113, 115, 0],   # 2  彩虹厨房：热气炖锅 + 煎蛋平底锅
	[138, 125, 0],   # 3  玩具工坊：玩具小火车 + 彩色拼图
	[161, 162, 0],   # 4  动物农场：毛绒小绵羊 + 粉红小猪
	[217, 203, 0],   # 5  森林乐园：森林小狐狸 + 常青小松树
	[241, 242, 2],   # 6  月亮山谷：弯弯金月亮 + 闪耀星星
	[287, 289, 0],   # 7  果香花园：鲜红大草莓 + 香甜大橙子
	[322, 331, 1],   # 8  快乐操场：黑白小足球 + 空中彩色风筝
	[377, 374, 1],   # 9  出门旅行：旅行双肩包 + 飞行小飞机
	[410, 435, 1],   # 10 春日花市：艳丽大春花 + 采蜜小蜜蜂
	[471, 466, 0],   # 11 夏日海湾：沙滩红螃蟹 + 甜筒冰淇淋
	[483, 518, 0],   # 12 秋天田野：丰收小谷仓 + 秋日大板栗
	[542, 534, 0],   # 13 冬雪小镇：呆萌小企鹅 + 暖红毛线团
	[574, 123, 1],   # 14 彩笔画室：装裱小画框 + 悬浮小彩虹
	[611, 601, 1],   # 15 音乐剧场：优雅小提琴 + 跳动音符
	[657, 679, 0],   # 16 礼貌茶会：热气暖茶杯 + 香脆小曲奇
	[159, 128, 1],   # 17 朋友乐园：丝带礼物盒 + 飘浮红气球
	[733, 723, 0],   # 18 平安街道：红色小汽车 + 交通红绿灯
	[778, 789, 0],   # 19 奇妙车站：可爱火车头 + 旅行行李箱
	[871, 576, 0],   # 20 晨光书屋：精装故事本 + 木质小铅笔
	[841, 854, 1],   # 21 探秘学校：童话小校舍 + 叮当上课铃
	[882, 907, 1],   # 22 科学小站：绿光实验试管 + 起飞小火箭
	[922, 926, 0],   # 23 时光钟楼：圆嘟嘟小闹钟 + 金色时光沙漏
	[200, 370, 0],   # 24 山河画卷：雪顶大青山 + 优雅白天鹅
	[1029, 1026, 1], # 25 节日灯会：喜庆中国祥龙 + 夜空绽放烟花
	[1053, 1062, 0], # 26 故事城堡：童话大城堡 + 闪耀蓝宝石
	[1054, 267, 0],  # 27 中华小院：飞檐中式亭楼 + 国风红折扇
	[1158, 1155, 0], # 28 星光舞台：粉红芭蕾舞鞋 + 闪亮星光奖杯
	[771, 361, 0]    # 29 心愿远航：红白救生圈 + 金色指南针
]

# 30 个主题区岛心立体微缩展品策展表：[代表卡号, 历史样式位保留, 主题大玩具原型]
# 仅在当前页 3 座岛按需构建 3 组专属 3D 立体大展品并自动合批，绝不一次常驻 30 组资源。
const NAV_WORLD_EXHIBITS: Array = [
	[17, 1, "cottage"],          # 0  心愿人家：门前合影立体书 + 童话爱心小邮屋
	[46, 0, "cozy_bed"],         # 1  暖暖小屋：小猫找窝画架 + 圆毯原木小床与小熊
	[113, 0, "kitchen_island"],  # 2  彩虹厨房：热气煮汤画架 + 彩虹灶台炖锅与蛋糕
	[154, 1, "toy_blocks"],      # 3  玩具工坊：积木搬运立体书 + 彩虹积木塔与小车
	[160, 1, "farm_barn"],       # 4  动物农场：早安牧场立体书 + 红顶小谷仓与草垛
	[216, 1, "mushroom_hut"],    # 5  森林乐园：小鹿跳溪立体书 + 斑点大红蘑菇屋
	[274, 3, "moon_scope"],      # 6  月亮山谷：弯月小船展台 + 天文望远镜与弯月灯
	[284, 1, "fruit_cart"],      # 7  果香花园：水果拼盘立体书 + 条纹篷水果小推车
	[336, 3, "slide_ball"],      # 8  快乐操场：滑梯城堡展台 + 彩虹小滑梯与大皮球
	[376, 0, "travel_car"],      # 9  出门旅行：旅行日记画架 + 载箱红色旅行汽车
	[428, 1, "flower_cart"],     # 10 春日花市：芬芳花店立体书 + 盛开鲜花木花车
	[443, 3, "beach_umbrella"],  # 11 夏日海湾：海滩早安展台 + 条纹大阳伞与小沙堡
	[480, 1, "autumn_harvest"],  # 12 秋天田野：秋日丰收立体书 + 大南瓜木车与麦垛
	[528, 1, "snowman_house"],   # 13 冬雪小镇：堆雪人立体书 + 红围巾大雪人与雪灯
	[562, 0, "art_palette"],     # 14 彩笔画室：画画时光画架 + 巨型彩笔筒与调色盘
	[608, 3, "music_piano"],     # 15 音乐剧场：黑白钢琴展台 + 奶油三角钢琴与小红鼓
	[668, 2, "tea_table"],       # 16 礼貌茶会：果茶时间屏风 + 下午茶圆桌与点心架
	[681, 1, "gift_balloon"],    # 17 朋友乐园：好朋友立体书 + 丝带大礼盒与彩气球
	[728, 0, "street_car"],      # 18 平安街道：斑马线画架 + 红色小车与红绿灯柱
	[776, 3, "steam_train"],     # 19 奇妙车站：夜行列车展台 + 童话蒸汽小火车头
	[800, 0, "open_book"],       # 20 晨光书屋：书屋图书画架 + 精装大书堆与小台灯
	[841, 0, "school_desk"],     # 21 探秘学校：参观学校画架 + 小黑板与地球仪课桌
	[907, 3, "rocket_lab"],      # 22 科学小站：探索星空展台 + 红白小火箭发射台
	[920, 3, "big_clock"],       # 23 时光钟楼：广场钟楼展台 + 圆嘟嘟双铃大闹钟
	[984, 2, "mountain_bridge"], # 24 山河画卷：山泉画卷屏风 + 青翠雪顶群山与拱桥
	[1004, 2, "festival_lantern"], # 25 节日灯会：红灯笼屏风 + 朱红花灯门架与大红灯
	[1053, 1, "fairy_castle"],   # 26 故事城堡：童话城堡立体书 + 三塔童话大城堡
	[1088, 2, "chinese_pavilion"], # 27 中华小院：锦鲤小院屏风 + 朱柱翠瓦红灯笼凉亭
	[1158, 3, "star_stage"],     # 28 星光舞台：梦幻舞会展台 + 红绒星光钢琴奖杯台
	[1176, 3, "sail_ship"]       # 29 心愿远航：准备启程展台 + 实木双帆大帆船与船舵
]


# 30 个主题区真实地貌、氛围打光与立体顶冠映射表：[地表类型, 光照氛围, 顶冠样式]
# 地表严格核对 land01..30.jpg，杜绝在海港木甲板、室内地板、石板广场、沙滩与雪地上长草。
# 顶冠样式：0=山墙小屋与烟囱，1=星月穹顶，2=童话旋转风车，3=飞檐亭阁与灯笼，4=双尖塔城堡/钟楼，5=条纹海港灯塔
const NAV_ZONE_BIOMES: Array = [
	["grass", "sunny", 0],          # 0  心愿人家
	["indoor_wood", "warm", 0],     # 1  暖暖小屋
	["indoor_tile", "warm", 0],     # 2  彩虹厨房
	["indoor_wood", "warm", 4],     # 3  玩具工坊
	["grass", "sunny", 2],          # 4  动物农场
	["grass", "sunny", 2],          # 5  森林乐园
	["night_grass", "night", 1],    # 6  月亮山谷
	["grass", "sunny", 2],          # 7  果香花园
	["grass", "sunny", 2],          # 8  快乐操场
	["grass", "sunny", 2],          # 9  出门旅行
	["stone", "sunny", 2],          # 10 春日花市
	["sand", "sunny", 5],           # 11 夏日海湾
	["autumn_stone", "sunset", 2],  # 12 秋天田野
	["snow", "cool", 0],            # 13 冬雪小镇
	["indoor_wood", "warm", 1],     # 14 彩笔画室
	["stone", "sunny", 1],          # 15 音乐剧场
	["grass", "sunny", 0],          # 16 礼貌茶会
	["grass", "sunny", 0],          # 17 朋友乐园
	["stone", "warm", 4],           # 18 平安街道
	["stone", "sunny", 4],          # 19 奇妙车站
	["indoor_wood", "warm", 4],     # 20 晨光书屋
	["stone", "sunny", 4],          # 21 探秘学校
	["stone", "sunny", 1],          # 22 科学小站
	["stone", "warm", 4],           # 23 时光钟楼
	["grass", "sunny", 3],          # 24 山河画卷
	["festival_stone", "festival", 3], # 25 节日灯会
	["stone", "sunny", 4],          # 26 故事城堡
	["grey_stone", "sunny", 3],     # 27 中华小院
	["stage_wood", "festival", 1],  # 28 星光舞台
	["harbor_deck", "sunny", 5]     # 29 心愿远航（木质海港甲板）
]


func _nav_biome(z: int) -> Array:
	if z >= 0 and z < NAV_ZONE_BIOMES.size():
		return NAV_ZONE_BIOMES[z]
	return ["grass", "sunny", 0]


func _nav_surface_group_idx(surface: String) -> int:
	# 世界页三岛专属 6 套立体微缩置景组（按真实地貌区分，杜绝木甲板/石板/雪地长草）：
	# 0=草坪花树栅栏，1=暖室盆栽小灯，2=海港木桩救生圈，3=庭院石灯盆景，4=冬雪松树雪人，5=夜色/舞台星灯
	match surface:
		"grass":
			return 0
		"indoor_wood", "indoor_tile":
			return 1
		"harbor_deck", "sand":
			return 2
		"snow":
			return 4
		"night_grass", "festival_stone", "stage_wood":
			return 5
		_:
			return 3


# 世界页三岛专属 8 套建筑顶冠分配，确保每页相邻三岛剪影彼此区分且贴合各自主题：
# 0=山墙烟囱阁楼，1=星月圆穹顶，2=童话旋转风车，3=飞檐灯笼亭，4=双尖塔钟楼，5=条纹灯塔，6=暖窗花穹亭，7=烘焙/站台暖钟亭
const NAV_WORLD_TOPPERS: Array = [
	0, 6, 7,   # 0 心愿人家 / 1 暖暖小屋 / 2 彩虹厨房
	4, 2, 0,   # 3 玩具工坊 / 4 动物农场 / 5 森林乐园
	1, 6, 2,   # 6 月亮山谷 / 7 果香花园 / 8 快乐操场
	7, 6, 5,   # 9 出门旅行 / 10 春日花市 / 11 夏日海湾
	2, 0, 6,   # 12 秋天田野 / 13 冬雪小镇 / 14 彩笔画室
	1, 7, 2,   # 15 音乐剧场 / 16 礼貌茶会 / 17 朋友乐园
	4, 7, 0,   # 18 平安街道 / 19 奇妙车站 / 20 晨光书屋
	4, 1, 7,   # 21 探秘学校 / 22 科学小站 / 23 时光钟楼
	0, 3, 4,   # 24 山河画卷 / 25 节日灯会 / 26 故事城堡
	3, 1, 5    # 27 中华小院 / 28 星光舞台 / 29 心愿远航
]


func _nav_world_topper_style(z: int) -> int:
	if z >= 0 and z < NAV_WORLD_TOPPERS.size():
		return int(NAV_WORLD_TOPPERS[z])
	return int(_nav_biome(z)[2])


func _nav_surface_palette(surface: String, c_tone: Color) -> Dictionary:
	# 为不同真实地表提供协调的台面顶色、台基侧壁、踏石与岩崖配色，彻底告别同色塑料堆砌
	match surface:
		"harbor_deck":
			return {
				"cap": Color("#d89a5c"),
				"cap_rim": Color("#efc286"),
				"cliff_top": Color("#c8986c"),
				"cliff_mid": Color("#9f6f4a"),
				"cliff_deep": Color("#754d34"),
				"pad_top": Color("#d79657"),
				"pad_side": Color("#8f5531"),
				"pad_trim": Color("#f3d29b"),
				"step_top": Color("#e0a668"),
				"step_side": Color("#9c5f37"),
				"accent_a": Color("#c9a574"),
				"accent_b": Color("#f4c553")
			}
		"indoor_wood":
			return {
				"cap": Color("#e2b47c"),
				"cap_rim": Color("#f5d6a6"),
				"cliff_top": Color("#d7a372"),
				"cliff_mid": Color("#b57c4f"),
				"cliff_deep": Color("#8b5938"),
				"pad_top": Color("#e9c797").lerp(c_tone, 0.14),
				"pad_side": Color("#a96b3f"),
				"pad_trim": Color("#fff5df"),
				"step_top": Color("#f3dfc0"),
				"step_side": Color("#c59364"),
				"accent_a": Color("#f6d28b"),
				"accent_b": c_tone.lerp(Color("#fff4dc"), 0.25)
			}
		"indoor_tile":
			return {
				"cap": Color("#f3e0c2"),
				"cap_rim": Color("#fff5e2"),
				"cliff_top": Color("#dfba90"),
				"cliff_mid": Color("#be8e64"),
				"cliff_deep": Color("#956745"),
				"pad_top": Color("#f5e4ca").lerp(c_tone, 0.10),
				"pad_side": Color("#c49368"),
				"pad_trim": Color("#fffaf0"),
				"step_top": Color("#fff6e6"),
				"step_side": Color("#d4b18a"),
				"accent_a": Color("#f4c27a"),
				"accent_b": c_tone.lerp(Color("#fff5df"), 0.22)
			}
		"stage_wood":
			return {
				"cap": Color("#c4824d"),
				"cap_rim": Color("#f4c96b"),
				"cliff_top": Color("#7c689c"),
				"cliff_mid": Color("#554675"),
				"cliff_deep": Color("#3b3157"),
				"pad_top": Color("#c8844c"),
				"pad_side": Color("#7d4528"),
				"pad_trim": Color("#ffd86b"),
				"step_top": Color("#d99a5e"),
				"step_side": Color("#8b522e"),
				"accent_a": Color("#ffe078"),
				"accent_b": Color("#ff98ba")
			}
		"sand":
			return {
				"cap": Color("#f2cf8c"),
				"cap_rim": Color("#ffe5b4"),
				"cliff_top": Color("#e5ba82"),
				"cliff_mid": Color("#c9945f"),
				"cliff_deep": Color("#9e6b42"),
				"pad_top": Color("#e6be86"),
				"pad_side": Color("#b47f4d"),
				"pad_trim": Color("#fff1d4"),
				"step_top": Color("#f4dcb0"),
				"step_side": Color("#c89e6d"),
				"accent_a": Color("#ff9f7f"),
				"accent_b": Color("#fff2d9")
			}
		"snow":
			return {
				"cap": Color("#edf6ff"),
				"cap_rim": Color("#ffffff"),
				"cliff_top": Color("#b9cce0"),
				"cliff_mid": Color("#8fa6bf"),
				"cliff_deep": Color("#687e99"),
				"pad_top": Color("#dce7f2"),
				"pad_side": Color("#96a9be"),
				"pad_trim": Color("#f7fbff"),
				"step_top": Color("#e8eff6"),
				"step_side": Color("#9fb1c4"),
				"accent_a": Color("#f5fbff"),
				"accent_b": Color("#8ed1f5")
			}
		"night_grass":
			return {
				"cap": Color("#6c86cc"),
				"cap_rim": Color("#95ace6"),
				"cliff_top": Color("#6f78ad"),
				"cliff_mid": Color("#52588a"),
				"cliff_deep": Color("#3b3f6b"),
				"pad_top": Color("#7b8bc2"),
				"pad_side": Color("#4d598a"),
				"pad_trim": Color("#d6e2ff"),
				"step_top": Color("#aebce8"),
				"step_side": Color("#626fa0"),
				"accent_a": Color("#8c9de0"),
				"accent_b": Color("#ffe48a")
			}
		"festival_stone":
			return {
				"cap": Color("#9d95b8"),
				"cap_rim": Color("#ffd37a"),
				"cliff_top": Color("#8b7ba1"),
				"cliff_mid": Color("#64547c"),
				"cliff_deep": Color("#483b5e"),
				"pad_top": Color("#a99ab8"),
				"pad_side": Color("#665678"),
				"pad_trim": Color("#ffcf6e"),
				"step_top": Color("#cfc2d9"),
				"step_side": Color("#7c6c8e"),
				"accent_a": Color("#ff7659"),
				"accent_b": Color("#ffd86b")
			}
		"autumn_stone":
			return {
				"cap": Color("#e5be72"),
				"cap_rim": Color("#f7d996"),
				"cliff_top": Color("#d69a63"),
				"cliff_mid": Color("#b37444"),
				"cliff_deep": Color("#8a532f"),
				"pad_top": Color("#e8cba0"),
				"pad_side": Color("#ae7c52"),
				"pad_trim": Color("#fff0d4"),
				"step_top": Color("#f1dcc0"),
				"step_side": Color("#bc926a"),
				"accent_a": Color("#e69143"),
				"accent_b": Color("#f6c558")
			}
		"grey_stone":
			return {
				"cap": Color("#cfd4d9"),
				"cap_rim": Color("#e6eaee"),
				"cliff_top": Color("#b0b7bf"),
				"cliff_mid": Color("#88919b"),
				"cliff_deep": Color("#656e78"),
				"pad_top": Color("#cfd5da"),
				"pad_side": Color("#8b949d"),
				"pad_trim": Color("#eef1f4"),
				"step_top": Color("#dfe4e8"),
				"step_side": Color("#99a2ab"),
				"accent_a": Color("#e66454"),
				"accent_b": Color("#f2be5c")
			}
		"stone":
			return {
				"cap": Color("#e7d5b8"),
				"cap_rim": Color("#f8ecda"),
				"cliff_top": Color("#d5b690"),
				"cliff_mid": Color("#b48f68"),
				"cliff_deep": Color("#8d6b4b"),
				"pad_top": Color("#e8d4b5").lerp(c_tone, 0.08),
				"pad_side": Color("#b38e66"),
				"pad_trim": Color("#fff6e6"),
				"step_top": Color("#f3e6cf"),
				"step_side": Color("#bfa07d"),
				"accent_a": c_tone.lerp(Color("#ffe9c4"), 0.24),
				"accent_b": Color("#f5c85c")
			}
		_:
			return {
				"cap": Color("#64cb74").lerp(c_tone, 0.10),
				"cap_rim": Color("#9be68d").lerp(c_tone, 0.08),
				"cliff_top": Color("#e7b37e").lerp(c_tone, 0.10),
				"cliff_mid": Color("#c88652").lerp(c_tone, 0.14),
				"cliff_deep": Color("#9c5d37").lerp(c_tone, 0.16),
				"pad_top": Color("#e9cc9d").lerp(c_tone, 0.14),
				"pad_side": Color("#b77b4b").lerp(c_tone, 0.14),
				"pad_trim": Color("#fff5df"),
				"step_top": Color("#fff6e3"),
				"step_side": Color("#d3ac7d"),
				"accent_a": Color("#5bc774"),
				"accent_b": Color("#ffd252")
			}


func _nav_pbr_mat(c: Color, style: String = "gummy", warm_shift: bool = true) -> StandardMaterial3D:
	# 全部不透明导航材质共享同一组开关（cull/rim/clearcoat/emission 恒定开启），
	# 与 trip_toys.gd 复用同一套着色器变体，零新增着色器编译与内存开销。
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = c
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.rim_enabled = true
	mat.rim_tint = 0.44
	mat.clearcoat_enabled = true
	mat.emission_enabled = true
	mat.emission = c.lerp(Color("#ffe2a8"), 0.24) if warm_shift else c
	match style:
		"gold":
			mat.roughness = 0.22
			mat.metallic = 0.20
			mat.metallic_specular = 0.78
			mat.clearcoat = 0.74
			mat.clearcoat_roughness = 0.14
			mat.rim = 0.42
			mat.emission_energy_multiplier = 0.14
		"wood":
			mat.roughness = 0.50
			mat.metallic = 0.0
			mat.metallic_specular = 0.38
			mat.clearcoat = 0.16
			mat.clearcoat_roughness = 0.36
			mat.rim = 0.18
			mat.emission_energy_multiplier = 0.05
		"stone":
			mat.roughness = 0.70
			mat.metallic = 0.0
			mat.metallic_specular = 0.22
			mat.clearcoat = 0.0
			mat.clearcoat_roughness = 0.50
			mat.rim = 0.18
			mat.emission_energy_multiplier = 0.04
		"turf":
			mat.roughness = 0.62
			mat.metallic = 0.0
			mat.metallic_specular = 0.24
			mat.clearcoat = 0.04
			mat.clearcoat_roughness = 0.45
			mat.rim = 0.26
			mat.emission_energy_multiplier = 0.07
		"biscuit":
			mat.roughness = 0.54
			mat.metallic = 0.0
			mat.metallic_specular = 0.32
			mat.clearcoat = 0.12
			mat.clearcoat_roughness = 0.38
			mat.rim = 0.18
			mat.emission_energy_multiplier = 0.05
		"glow":
			mat.roughness = 0.24
			mat.metallic = 0.0
			mat.metallic_specular = 0.60
			mat.clearcoat = 0.40
			mat.clearcoat_roughness = 0.20
			mat.rim = 0.30
			mat.emission_energy_multiplier = 0.46
		"slot":
			mat.roughness = 0.72
			mat.metallic = 0.0
			mat.metallic_specular = 0.16
			mat.clearcoat = 0.0
			mat.clearcoat_roughness = 0.50
			mat.rim = 0.0
			mat.emission_energy_multiplier = 0.0
		_:
			mat.roughness = 0.28
			mat.metallic = 0.0
			mat.metallic_specular = 0.64
			mat.clearcoat = 0.62
			mat.clearcoat_roughness = 0.16
			mat.rim = 0.34
			mat.emission_energy_multiplier = 0.11
	return mat


func _nav_mat(c: Color, rough: float = 0.30, emit_energy: float = 0.24, warm_shift: bool = true) -> StandardMaterial3D:
	var style: String = "stone" if rough >= 0.44 else ("wood" if rough >= 0.36 else "gummy")
	var mat: StandardMaterial3D = _nav_pbr_mat(c, style, warm_shift)
	mat.roughness = rough
	mat.emission_energy_multiplier = minf(emit_energy, 0.24)
	return mat


func _nav_set_mat_color(mat: StandardMaterial3D, c: Color, warm_shift: bool = true) -> void:
	mat.albedo_color = c
	mat.emission = c.lerp(Color("#ffe2a8"), 0.24) if warm_shift else c


func _nav_ground_shadow(stage, cx: float, cy: float, rx: float, ry: float, core_a: float = 0.30, soft_a: float = 0.15) -> void:
	# 双层接地软影：外层柔和环境遮蔽 + 内层紧贴底座的接触核影，根治 3D 物件漂浮感
	stage.shadows.append([cx, cy + 2.0, rx * 1.16, ry * 1.24, soft_a, true])
	stage.shadows.append([cx, cy, rx * 0.84, ry * 0.66, core_a, true])


func _nav_prop_shadow_mat() -> StandardMaterial3D:
	# 专用于世界岛台面展品与环园配景的暖棕接地 AO 贴片材质（加深核影消除浮空感）
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.34, 0.66, 1.0])
	grad.colors = PackedColorArray([
		Color(0.24, 0.12, 0.06, 0.58),
		Color(0.24, 0.12, 0.06, 0.38),
		Color(0.24, 0.12, 0.06, 0.14),
		Color(0.24, 0.12, 0.06, 0.0)
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 1
	return mat


func _nav_prop_mat(priority: int) -> StandardMaterial3D:
	# 结合真实方向漫反射暖光与轻柔贴图自发光，关闭镜面片叠加，杜绝透明区域泛出方片反光
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.91, 0.88, 1.0)
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.20
	mat.render_priority = priority
	return mat


func _nav_quad_mesh(stage) -> QuadMesh:
	var st = stage.toys
	if not st.meshes.has("nav_unit_quad"):
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		st.meshes["nav_unit_quad"] = q
	return st.meshes["nav_unit_quad"]


func _nav_cyl_mesh(stage, key: String, top_r: float, bot_r: float, h: float, segs: int = 16) -> CylinderMesh:
	var st = stage.toys
	if not st.meshes.has(key):
		var c: CylinderMesh = CylinderMesh.new()
		c.top_radius = top_r
		c.bottom_radius = bot_r
		c.height = h
		c.radial_segments = segs
		c.rings = 1
		st.meshes[key] = c
	return st.meshes[key]


func _nav_torus_mesh(stage, key: String, inner_r: float, outer_r: float, rings: int = 18, segs: int = 10) -> TorusMesh:
	var st = stage.toys
	if not st.meshes.has(key):
		var tr: TorusMesh = TorusMesh.new()
		tr.inner_radius = inner_r
		tr.outer_radius = outer_r
		tr.rings = rings
		tr.ring_segments = segs
		st.meshes[key] = tr
	return st.meshes[key]


func _nav_part(parent: Node3D, shape: Mesh, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = shape
	m.material_override = mat
	parent.add_child(m)
	m.position = at
	return m


func _nav_oval(stage, parent: Node3D, at: Vector3, sz: Vector3, mat: StandardMaterial3D, angle: float = 0.0) -> MeshInstance3D:
	var st = stage.toys
	if not st.meshes.has("ball"):
		var s: SphereMesh = SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 24
		s.rings = 12
		st.meshes["ball"] = s
	var m: MeshInstance3D = _nav_part(parent, st.meshes["ball"], at, mat)
	m.scale = sz
	m.rotation.z = angle
	return m


func _nav_block(stage, parent: Node3D, at: Vector3, sz: Vector3, mat: StandardMaterial3D, r: float = 9.0) -> MeshInstance3D:
	var mesh: Mesh = stage.toys.rounded(sz, r)
	return _nav_part(parent, mesh, at, mat)


func _nav_cyl(stage, parent: Node3D, at: Vector3, top_r: float, bot_r: float, h: float, mat: StandardMaterial3D, key: String = "", segs: int = 16) -> MeshInstance3D:
	var mesh_key: String = key if key != "" else ("nav_cyl_%d_%d_%d_%d" % [roundi(top_r * 10.0), roundi(bot_r * 10.0), roundi(h * 10.0), segs])
	return _nav_part(parent, _nav_cyl_mesh(stage, mesh_key, top_r, bot_r, h, segs), at, mat)


func _nav_heart_3d(stage, parent: Node3D, at: Vector3, unit: float, mat: StandardMaterial3D) -> Node3D:
	var h: Node3D = stage.toys.group(parent, at)
	for side in [-1.0, 1.0]:
		var sd: float = float(side)
		_nav_oval(stage, h, Vector3(sd * 0.33, 0.06, 0.0), Vector3(0.56, 0.91, 0.38), mat, -sd * 0.65)
	h.scale = Vector3.ONE * unit
	return h


func _nav_sync_helper_lighting(stage, helper: String) -> void:
	# 复用 actor.gd 原生环境融入通道，在夜景/落日/冬雪/灯会/暖室内让引导团子自然融入背景色温；
	# 绑定 nav_root 后，切页销毁 nav_root 时同步触发 tree_exiting 自动复原，零残留零新着色器。
	if not stage.kit.has("nav_root") or not stage.actors.has(helper):
		return
	var mood: String = str(stage.kit.get("nav_mood", "sunny"))
	if mood == "sunny":
		return
	var nav_root: Node3D = stage.kit["nav_root"]
	var side_col: Color = Color("#ffd59c")
	var side_e: float = 0.08
	match mood:
		"night":
			side_col = Color("#8cb6ff")
			side_e = 0.09
		"sunset":
			side_col = Color("#ffac6b")
			side_e = 0.14
		"festival":
			side_col = Color("#ffc870")
			side_e = 0.15
		"cool":
			side_col = Color("#cdeaff")
			side_e = 0.08
		"warm":
			side_col = Color("#ffdfb0")
			side_e = 0.09
	stage.actors[helper].apply_story_lighting(
		mood, Vector3(0.85, 0.22, 0.45), side_col, side_e,
		float(g.frame_time), bool(stage.motion), nav_root, -1.0
	)


func _nav_append_flat_tri(pts: Array[Vector3], nrms: Array[Vector3], a: Vector3, b: Vector3, c: Vector3, out_hint: Vector3) -> void:
	# 注意：Godot 4 中 PackedVector3Array 为值传递，此处必须用引用传递的 Array[Vector3] 累积顶点。
	var n: Vector3 = (b - a).cross(c - a)
	if n.length_squared() < 0.0001:
		return
	n = n.normalized()
	if n.dot(out_hint) < 0.0:
		n = -n
		pts.append(a)
		pts.append(c)
		pts.append(b)
	else:
		pts.append(a)
		pts.append(b)
		pts.append(c)
	nrms.append(n)
	nrms.append(n)
	nrms.append(n)


func _nav_world_push_smooth_tri(
	pts: Array[Vector3], nrms: Array[Vector3], idx: Array[int],
	ia: int, ib: int, ic: int, out_hint: Vector3
) -> void:
	# Godot 4 中 PackedInt32Array 为值传递，此处必须使用引用传递的 Array[int] 累积索引。
	var a: Vector3 = pts[ia]
	var b: Vector3 = pts[ib]
	var c: Vector3 = pts[ic]
	var raw_n: Vector3 = (b - a).cross(c - a)
	if raw_n.length_squared() < 0.0001:
		return
	if raw_n.dot(out_hint) < 0.0:
		raw_n = -raw_n
		idx.append(ia)
		idx.append(ic)
		idx.append(ib)
	else:
		idx.append(ia)
		idx.append(ib)
		idx.append(ic)
	nrms[ia] += raw_n
	nrms[ib] += raw_n
	nrms[ic] += raw_n


func _nav_world_smooth_lathe_mesh(
	stage, key: String, tiers: Array, segs: int, z_off: float,
	cap_top: bool, top_y: float, cap_bot: bool, bot_y: float
) -> ArrayMesh:
	# 平滑法线圆润回转台基网格（28 段柔弧过渡，消除低模折面与尖角白边）
	var st = stage.toys
	if st.meshes.has(key):
		return st.meshes[key]
	var pts: Array[Vector3] = []
	var n_tiers: int = tiers.size()
	for ti in n_tiers:
		var info: Array = tiers[ti]
		var y_v: float = float(info[0])
		var rx: float = float(info[1])
		var rz: float = float(info[2])
		var bump_amp: float = float(info[3])
		for i in segs:
			var ang: float = TAU * float(i) / float(segs)
			var und: float = 1.0 + bump_amp * sin(ang * 4.0 + float(ti) * 0.7)
			pts.append(Vector3(cos(ang) * rx * und, y_v, sin(ang) * rz * und + z_off))

	var top_idx: int = -1
	if cap_top:
		top_idx = pts.size()
		pts.append(Vector3(0.0, top_y, z_off))
	var bot_idx: int = -1
	if cap_bot:
		bot_idx = pts.size()
		pts.append(Vector3(0.0, bot_y, z_off))

	var nrms: Array[Vector3] = []
	nrms.resize(pts.size())
	for k in pts.size():
		nrms[k] = Vector3.ZERO
	var idx: Array[int] = []

	for ti in n_tiers - 1:
		var t0: Array = tiers[ti]
		var t1: Array = tiers[ti + 1]
		var dr: float = float(t1[1]) - float(t0[1])
		var dy: float = float(t1[0]) - float(t0[0])
		var rad_scale: float = maxf(-dy, 1.0)
		for i in segs:
			var j: int = (i + 1) % segs
			var a_i: int = ti * segs + i
			var b_i: int = ti * segs + j
			var c_i: int = (ti + 1) * segs + j
			var d_i: int = (ti + 1) * segs + i
			var mid: Vector3 = (pts[a_i] + pts[b_i] + pts[c_i] + pts[d_i]) * 0.25
			var rad: Vector3 = Vector3(mid.x, 0.0, mid.z - z_off)
			if rad.length_squared() > 0.0001:
				rad = rad.normalized()
			var out_v: Vector3 = rad * rad_scale + Vector3(0.0, dr, 0.0)
			_nav_world_push_smooth_tri(pts, nrms, idx, a_i, b_i, c_i, out_v)
			_nav_world_push_smooth_tri(pts, nrms, idx, a_i, c_i, d_i, out_v)

	if cap_top:
		for i in segs:
			var j: int = (i + 1) % segs
			_nav_world_push_smooth_tri(pts, nrms, idx, top_idx, j, i, Vector3.UP)
	if cap_bot:
		var base_i: int = (n_tiers - 1) * segs
		for i in segs:
			var j: int = (i + 1) % segs
			_nav_world_push_smooth_tri(pts, nrms, idx, bot_idx, base_i + i, base_i + j, Vector3.DOWN)

	var out_nrms: PackedVector3Array = PackedVector3Array()
	out_nrms.resize(nrms.size())
	for k in nrms.size():
		var nv: Vector3 = nrms[k]
		out_nrms[k] = nv.normalized() if nv.length_squared() > 0.0001 else Vector3.UP

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(pts)
	arrays[Mesh.ARRAY_NORMAL] = out_nrms
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(idx)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	st.meshes[key] = mesh
	return mesh


func _nav_island_cliff_mesh(stage) -> ArrayMesh:
	# 圆厚扎实平底桌面微缩乐园下腹（饱满圆弧承托名牌与星条，底部平稳落地告别尖锥悬空感）
	var tiers: Array = [
		[-42.0, 118.0, 57.5, 0.009],
		[-58.0, 115.0, 56.0, 0.012],
		[-76.0, 108.0, 52.5, 0.013],
		[-92.0, 97.0, 47.0, 0.011],
		[-104.0, 84.0, 40.5, 0.008],
		[-110.0, 68.0, 33.0, 0.004]
	]
	return _nav_world_smooth_lathe_mesh(stage, "nav_world_plinth_v3", tiers, 28, 2.0, false, 0.0, true, -111.5)


func _nav_world_collar_mesh(stage) -> ArrayMesh:
	# 岛盘厚盖与岛腹之间的圆润雕琢腰线托环（制造双层桌面厚盘立体阶梯与温润压边）
	var tiers: Array = [
		[-22.0, 123.0, 60.0, 0.009],
		[-29.0, 128.5, 63.2, 0.012],
		[-38.0, 125.0, 61.2, 0.011],
		[-46.0, 117.0, 57.0, 0.008]
	]
	return _nav_world_smooth_lathe_mesh(stage, "nav_world_collar_v3", tiers, 28, 2.0, false, 0.0, false, 0.0)


func _nav_island_cap_mesh(stage) -> ArrayMesh:
	# 宽厚饱满圆盘顶盖（大幅加厚前后纵深形成真实桌面微型主题乐园沙盘，外缘圆润卷边下包）
	var tiers: Array = [
		[0.0, 114.0, 56.0, 0.005],
		[-2.4, 127.0, 63.0, 0.010],
		[-7.8, 133.5, 66.5, 0.014],
		[-14.8, 132.5, 65.8, 0.014],
		[-21.2, 126.5, 62.6, 0.011],
		[-26.0, 119.5, 59.0, 0.007]
	]
	return _nav_world_smooth_lathe_mesh(stage, "nav_world_terrace_v3", tiers, 28, 2.0, true, 0.5, false, 0.0)


func _nav_world_inner_deck_mesh(stage) -> ArrayMesh:
	# 岛心微抬高圆润主题主台面（将 C 位立体大展品温柔托高一级，拉出高低错落沙盘层次）
	var tiers: Array = [
		[4.0, 78.0, 39.5, 0.004],
		[2.8, 86.0, 43.5, 0.006],
		[-0.5, 92.5, 47.0, 0.006]
	]
	return _nav_world_smooth_lathe_mesh(stage, "nav_world_deck_v3", tiers, 28, 6.0, true, 4.3, false, 0.0)


func _nav_world_cyclorama_mesh(
	stage, key: String, w: float, h: float, dome_pow: float, z_center: float, curve_z: float
) -> ArrayMesh:
	# 圆润半穹弧形微缩远景天幕（平滑穹顶曲线自然贴入圆厚岛盘后缘，彻底告别方框大画板感）
	var st = stage.toys
	if st.meshes.has(key):
		return st.meshes[key]
	var cols: int = 24
	var rows: int = 7
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var uv_scale_x: float = clampf((w / h) / (16.0 / 9.0), 0.72, 1.0)
	var pts: PackedVector3Array = PackedVector3Array()
	var nrms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var idx: PackedInt32Array = PackedInt32Array()
	var stride: int = cols + 1

	for iy in rows + 1:
		var fy: float = float(iy) / float(rows)
		for ix in cols + 1:
			var ang: float = lerpf(PI, 0.0, float(ix) / float(cols))
			var nx: float = cos(ang)
			var sn: float = maxf(0.0, sin(ang))
			var x: float = nx * hw
			var dome_h: float = pow(sn, dome_pow) if sn > 0.0001 else 0.0
			var y_top: float = -hh + h * dome_h
			var y: float = lerpf(-hh, y_top, fy)
			var z: float = z_center + curve_z * (nx * nx)
			var dz_dx: float = (2.0 * curve_z * x) / (hw * hw)
			pts.append(Vector3(x, y, z))
			nrms.append(Vector3(-dz_dx, 0.0, 1.0).normalized())
			uvs.append(Vector2(0.5 + (x / w) * uv_scale_x, 0.5 - (y / h)))

	for iy in rows:
		for ix in cols:
			var v00: int = iy * stride + ix
			var v10: int = v00 + 1
			var v01: int = v00 + stride
			var v11: int = v01 + 1
			idx.append_array(PackedInt32Array([v00, v10, v11, v00, v11, v01]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	st.meshes[key] = mesh
	return mesh


func _nav_world_dome_rim_mesh(
	stage, key: String, out_rx: float, out_ry: float, in_rx: float, in_ry: float,
	dome_pow: float, z_center: float, curve_z: float, depth: float
) -> ArrayMesh:
	# 贴合半穹曲面的立体圆厚滚边弧环（零直柱零横梁，赋予后景景丘饱满玩具壳厚度）
	var st = stage.toys
	if st.meshes.has(key):
		return st.meshes[key]
	var segs: int = 24
	var zf: float = depth * 0.5
	var zb: float = -depth * 0.5
	var outer: Array[Vector3] = []
	var inner: Array[Vector3] = []
	for k in segs + 1:
		var ang: float = lerpf(0.0, PI, float(k) / float(segs))
		var c: float = cos(ang)
		var sn: float = maxf(0.0, sin(ang))
		var dh: float = pow(sn, dome_pow) if sn > 0.0001 else 0.0
		var zc: float = z_center + curve_z * (c * c)
		outer.append(Vector3(c * out_rx, dh * out_ry, zc))
		inner.append(Vector3(c * in_rx, dh * in_ry, zc))

	var pts: Array[Vector3] = []
	var nrms: Array[Vector3] = []
	for i in segs:
		var j: int = i + 1
		var o0: Vector3 = outer[i]
		var o1: Vector3 = outer[j]
		var i0: Vector3 = inner[i]
		var i1: Vector3 = inner[j]
		var fo0: Vector3 = Vector3(o0.x, o0.y, o0.z + zf)
		var fo1: Vector3 = Vector3(o1.x, o1.y, o1.z + zf)
		var fi1: Vector3 = Vector3(i1.x, i1.y, i1.z + zf)
		var fi0: Vector3 = Vector3(i0.x, i0.y, i0.z + zf)
		_nav_append_flat_tri(pts, nrms, fi0, fo0, fo1, Vector3(0.0, 0.0, 1.0))
		_nav_append_flat_tri(pts, nrms, fi0, fo1, fi1, Vector3(0.0, 0.0, 1.0))

		var seg_o: Vector2 = Vector2(o1.x - o0.x, o1.y - o0.y)
		var out_dir: Vector3 = Vector3(seg_o.y, -seg_o.x, 0.0)
		if out_dir.length_squared() > 0.0001:
			out_dir = out_dir.normalized()
		else:
			out_dir = Vector3(0.0, 1.0, 0.0)
		var bo0: Vector3 = Vector3(o0.x, o0.y, o0.z + zb)
		var bo1: Vector3 = Vector3(o1.x, o1.y, o1.z + zb)
		_nav_append_flat_tri(pts, nrms, fo0, bo0, bo1, out_dir)
		_nav_append_flat_tri(pts, nrms, fo0, bo1, fo1, out_dir)

		var seg_i: Vector2 = Vector2(i1.x - i0.x, i1.y - i0.y)
		var in_dir: Vector3 = Vector3(-seg_i.y, seg_i.x, 0.0)
		if in_dir.length_squared() > 0.0001:
			in_dir = in_dir.normalized()
		else:
			in_dir = Vector3(0.0, -1.0, 0.0)
		var bi0: Vector3 = Vector3(i0.x, i0.y, i0.z + zb)
		var bi1: Vector3 = Vector3(i1.x, i1.y, i1.z + zb)
		_nav_append_flat_tri(pts, nrms, fi0, fi1, bi1, in_dir)
		_nav_append_flat_tri(pts, nrms, fi0, bi1, bi0, in_dir)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(pts)
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(nrms)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	st.meshes[key] = mesh
	return mesh


func _nav_flower_3d(stage, parent: Node3D, at: Vector3, sc: float, mat_petal: StandardMaterial3D, mat_core: StandardMaterial3D) -> Node3D:
	var fl: Node3D = stage.toys.group(parent, at)
	for i in 5:
		var ang: float = float(i) * TAU / 5.0
		_nav_oval(stage, fl, Vector3(sin(ang) * 9.0 * sc, cos(ang) * 9.0 * sc, 0.0), Vector3(6.5 * sc, 8.5 * sc, 5.0 * sc), mat_petal, -ang)
	_nav_oval(stage, fl, Vector3(0.0, 0.0, 4.0 * sc), Vector3(6.8 * sc, 6.8 * sc, 5.2 * sc), mat_core)
	return fl


func _nav_star_3d(stage, parent: Node3D, at: Vector3, sc: float, mat_star: StandardMaterial3D) -> Node3D:
	var st_node: Node3D = stage.toys.group(parent, at)
	for i in 5:
		var ang: float = float(i) * TAU / 5.0
		_nav_oval(stage, st_node, Vector3(-sin(ang) * 10.0 * sc, cos(ang) * 10.0 * sc, 0.0), Vector3(6.2 * sc, 11.8 * sc, 6.2 * sc), mat_star, ang)
	_nav_oval(stage, st_node, Vector3.ZERO, Vector3(9.8 * sc, 9.8 * sc, 7.6 * sc), mat_star)
	return st_node


func _nav_balloon_3d(stage, parent: Node3D, at: Vector3, sc: float, c_main: Color, c_stripe: Color, mat_cream: StandardMaterial3D, mat_wood: StandardMaterial3D) -> Node3D:
	var b: Node3D = stage.toys.group(parent, at)
	var m_main: StandardMaterial3D = _nav_pbr_mat(c_main, "gummy")
	var m_str: StandardMaterial3D = _nav_pbr_mat(c_stripe, "gummy")
	_nav_oval(stage, b, Vector3(0.0, 18.0 * sc, 0.0), Vector3(24.0 * sc, 27.0 * sc, 24.0 * sc), m_main)
	_nav_oval(stage, b, Vector3(0.0, 19.0 * sc, 3.0 * sc), Vector3(13.0 * sc, 27.5 * sc, 23.0 * sc), m_str)
	_nav_oval(stage, b, Vector3(0.0, -7.0 * sc, 0.0), Vector3(10.0 * sc, 6.0 * sc, 10.0 * sc), mat_cream)
	_nav_block(stage, b, Vector3(0.0, -21.0 * sc, 0.0), Vector3(14.0 * sc, 12.0 * sc, 14.0 * sc), mat_wood, 4.0 * sc)
	for s_i in [-1.0, 1.0]:
		_nav_block(stage, b, Vector3(float(s_i) * 5.0 * sc, -13.0 * sc, 0.0), Vector3(2.2 * sc, 13.0 * sc, 2.2 * sc), mat_cream, 1.0)
	return b


func _nav_build_mailbox_3d(
	stage, parent: Node3D, at: Vector3, sc: float, surface: String,
	c_body: Color, c_roof: Color, c_trim: Color, c_wood: Color
) -> Dictionary:
	# 精致立体 3D 心愿小邮筒：含地貌专属底座、车木立柱、拱顶箱体、波浪檐、深槽暖光、可翻前门与信号小旗
	var root: Node3D = stage.toys.group(parent, at)
	root.scale = Vector3.ONE * sc
	var pal: Dictionary = _nav_surface_palette(surface, c_body)
	var m_base_a: StandardMaterial3D = _nav_pbr_mat(pal["pad_top"], "wood" if surface in ["harbor_deck", "indoor_wood", "stage_wood"] else "stone")
	var m_base_b: StandardMaterial3D = _nav_pbr_mat(pal["pad_side"], "wood" if surface in ["harbor_deck", "indoor_wood", "stage_wood"] else "stone")
	var m_post: StandardMaterial3D = _nav_pbr_mat(c_wood, "wood")
	var m_post_dark: StandardMaterial3D = _nav_pbr_mat(c_wood.darkened(0.24), "wood")
	var m_body: StandardMaterial3D = _nav_pbr_mat(c_body, "gummy")
	var m_body_deep: StandardMaterial3D = _nav_pbr_mat(c_body.darkened(0.26), "gummy")
	var m_roof: StandardMaterial3D = _nav_pbr_mat(c_roof, "gummy")
	var m_roof_deep: StandardMaterial3D = _nav_pbr_mat(c_roof.darkened(0.24), "gummy")
	var m_cream: StandardMaterial3D = _nav_pbr_mat(Color("#fff8e6"), "biscuit")
	var m_gold: StandardMaterial3D = _nav_pbr_mat(Color("#ffcb47"), "gold")
	var m_gold_deep: StandardMaterial3D = _nav_pbr_mat(Color("#d48b28"), "gold")
	var m_slot: StandardMaterial3D = _nav_pbr_mat(Color("#472026"), "slot", false)
	var m_slot_glow: StandardMaterial3D = _nav_pbr_mat(Color("#ffd257"), "glow")
	m_slot_glow.emission_energy_multiplier = 0.20

	# 1. 地表融合底座（微俯角显露立体台面，绝不在木甲板/室内/石板/雪地上长草）
	var mb_base: Node3D = stage.toys.group(root, Vector3.ZERO)
	mb_base.rotation.x = 0.20
	_nav_cyl(stage, mb_base, Vector3(0.0, 5.0, 0.0), 34.0, 39.0, 10.0, m_base_b, "nav_mb_foot_b", 16).scale = Vector3(1.0, 1.0, 0.56)
	_nav_cyl(stage, mb_base, Vector3(0.0, 11.0, 0.0), 30.0, 33.0, 6.0, m_base_a, "nav_mb_foot_t", 16).scale = Vector3(1.0, 1.0, 0.56)
	if surface == "harbor_deck":
		var m_rope: StandardMaterial3D = _nav_pbr_mat(Color("#d8b582"), "wood")
		var rope: MeshInstance3D = _nav_part(mb_base, _nav_torus_mesh(stage, "nav_mb_rope", 18.0, 24.0, 16, 8), Vector3(0.0, 15.0, 0.0), m_rope)
		rope.rotation.x = PI * 0.5
		rope.scale = Vector3(1.0, 0.56, 1.0)
	elif surface == "grass":
		var m_tuft: StandardMaterial3D = _nav_pbr_mat(Color("#5bc976"), "turf")
		_nav_oval(stage, mb_base, Vector3(-28.0, 10.0, 8.0), Vector3(10.0, 7.5, 8.0), m_tuft)
		_nav_oval(stage, mb_base, Vector3(28.0, 9.5, 7.0), Vector3(9.5, 7.0, 7.5), m_tuft)
		_nav_flower_3d(stage, mb_base, Vector3(-24.0, 14.0, 15.0), 0.42, m_cream, m_gold)
	elif surface == "snow":
		var m_sn: StandardMaterial3D = _nav_pbr_mat(Color("#f4faff"), "biscuit", false)
		_nav_oval(stage, mb_base, Vector3(-24.0, 12.0, 9.0), Vector3(11.0, 6.5, 8.0), m_sn)
		_nav_oval(stage, mb_base, Vector3(24.0, 11.0, 8.0), Vector3(9.5, 6.0, 7.5), m_sn)
	elif surface in ["festival_stone", "stage_wood", "night_grass"]:
		_nav_oval(stage, mb_base, Vector3(-24.0, 15.0, 10.0), Vector3(5.0, 5.0, 5.0), m_slot_glow)
		_nav_oval(stage, mb_base, Vector3(24.0, 15.0, 10.0), Vector3(5.0, 5.0, 5.0), m_slot_glow)
	else:
		_nav_oval(stage, mb_base, Vector3(-24.0, 14.0, 9.0), Vector3(5.5, 4.0, 5.0), m_gold)
		_nav_oval(stage, mb_base, Vector3(24.0, 14.0, 9.0), Vector3(5.5, 4.0, 5.0), m_gold)

	# 2. 车木立柱与双侧托架
	_nav_cyl(stage, root, Vector3(0.0, 34.0, 0.0), 10.5, 13.5, 42.0, m_post, "nav_mb_post", 14)
	_nav_cyl(stage, root, Vector3(0.0, 18.0, 0.0), 15.5, 16.5, 7.0, m_post_dark, "nav_mb_collar", 14)
	_nav_block(stage, root, Vector3(0.0, 54.0, 0.0), Vector3(58.0, 10.0, 36.0), m_post_dark, 4.0)

	# 3. 邮筒主体（独立枢轴，投递就绪时可轻柔弹跳）
	var body: Node3D = stage.toys.group(root, Vector3(0.0, 56.0, 0.0))
	_nav_block(stage, body, Vector3(0.0, 31.0, -4.0), Vector3(68.0, 62.0, 42.0), m_body_deep, 10.0)
	_nav_block(stage, body, Vector3(0.0, 32.0, 1.0), Vector3(64.0, 58.0, 38.0), m_body, 9.0)
	# 圆润拱顶屋盖与奶油波浪帽檐（拱筒收浅于 z<=18，绝不侵入前侧投递槽）
	var dome_back: MeshInstance3D = _nav_cyl(stage, body, Vector3(0.0, 61.0, -4.0), 34.0, 34.0, 40.0, m_roof_deep, "nav_mb_dome_b", 18)
	dome_back.scale = Vector3(1.0, 1.0, 0.72)
	dome_back.rotation.x = PI * 0.5
	var dome_front: MeshInstance3D = _nav_cyl(stage, body, Vector3(0.0, 62.0, 0.0), 32.0, 32.0, 36.0, m_roof, "nav_mb_dome_f", 18)
	dome_front.scale = Vector3(1.0, 1.0, 0.72)
	dome_front.rotation.x = PI * 0.5
	_nav_block(stage, body, Vector3(0.0, 59.0, 10.0), Vector3(72.0, 8.0, 24.0), m_cream, 3.8)
	for k in 5:
		var bx: float = (float(k) - 2.0) * 14.0
		_nav_oval(stage, body, Vector3(bx, 54.5, 21.0), Vector3(5.2, 4.0, 3.6), m_gold if k % 2 == 0 else m_cream)
	# 顶部星珠冠饰
	var star_top: Node3D = _nav_star_3d(stage, body, Vector3(0.0, 95.0, 2.0), 0.56, m_gold)
	_nav_cyl(stage, body, Vector3(0.0, 87.0, 2.0), 4.0, 5.5, 8.0, m_gold_deep, "nav_mb_finial", 10)
	# 下部精致小铭牌
	_nav_block(stage, body, Vector3(0.0, 18.0, 20.0), Vector3(42.0, 16.0, 5.0), m_cream, 4.5)
	_nav_block(stage, body, Vector3(0.0, 18.0, 22.0), Vector3(32.0, 8.0, 3.0), _nav_pbr_mat(c_trim, "gummy"), 2.5)
	# 投递深槽与暖金槽光
	_nav_block(stage, body, Vector3(0.0, 43.0, 19.0), Vector3(48.0, 19.0, 6.0), m_slot, 4.5)
	_nav_block(stage, body, Vector3(0.0, 38.0, 21.5), Vector3(40.0, 5.5, 3.0), m_slot_glow, 2.0)

	# 4. 可翻折前门板（带立体金心徽章）
	var door: Node3D = stage.toys.group(body, Vector3(0.0, 32.0, 22.0))
	_nav_block(stage, door, Vector3(0.0, 11.0, 0.0), Vector3(50.0, 22.0, 6.0), m_roof, 5.0)
	_nav_block(stage, door, Vector3(0.0, 11.0, 2.5), Vector3(43.0, 15.0, 4.0), m_cream, 3.5)
	_nav_heart_3d(stage, door, Vector3(0.0, 11.0, 6.5), 7.5, m_gold)

	# 5. 右侧可翘起信号小旗
	var flag: Node3D = stage.toys.group(body, Vector3(35.0, 38.0, 3.0))
	_nav_cyl(stage, flag, Vector3(0.0, 18.0, 0.0), 2.8, 2.8, 36.0, m_gold, "nav_mb_pole", 10)
	_nav_block(stage, flag, Vector3(10.0, 28.0, 0.0), Vector3(20.0, 13.0, 4.5), _nav_pbr_mat(Color("#f76a54"), "gummy"), 3.2)
	_nav_oval(stage, flag, Vector3(0.0, 0.0, 2.0), Vector3(5.5, 5.5, 4.8), m_gold_deep)

	return {
		"root": root,
		"body": body,
		"door": door,
		"flag": flag,
		"star_top": star_top,
		"slot_mat": m_slot_glow
	}


func _nav_build_signpost_3d(stage, parent: Node3D, at: Vector3, dir: float, surface: String, c_tone: Color) -> Node3D:
	# 迷你 3D 翻页指向木路标（顺着延续踏石指向左/右下一页，让孩子凭画面直觉理解可翻页）
	var sign_root: Node3D = stage.toys.group(parent, at)
	var pal: Dictionary = _nav_surface_palette(surface, c_tone)
	var m_base: StandardMaterial3D = _nav_pbr_mat(pal["pad_side"], "wood" if surface in ["harbor_deck", "indoor_wood", "stage_wood"] else "stone")
	var m_wood: StandardMaterial3D = _nav_pbr_mat(Color("#b87240"), "wood")
	var m_board: StandardMaterial3D = _nav_pbr_mat(Color("#fff5dc"), "biscuit")
	var m_rim: StandardMaterial3D = _nav_pbr_mat(c_tone, "gummy")
	var m_gold: StandardMaterial3D = _nav_pbr_mat(Color("#ffc845"), "gold")

	var sp_base: MeshInstance3D = _nav_cyl(stage, sign_root, Vector3(0.0, 3.5, 0.0), 16.0, 19.0, 7.0, m_base, "nav_sp_base", 12)
	sp_base.rotation.x = 0.20
	sp_base.scale = Vector3(1.0, 1.0, 0.58)
	_nav_cyl(stage, sign_root, Vector3(0.0, 26.0, 0.0), 4.6, 5.8, 44.0, m_wood, "nav_sp_post", 10)
	_nav_oval(stage, sign_root, Vector3(0.0, 49.0, 0.0), Vector3(6.8, 6.2, 6.8), m_gold)
	# 指向木牌主体 + 箭头尖端
	_nav_block(stage, sign_root, Vector3(dir * 6.0, 34.0, 4.0), Vector3(36.0, 17.0, 7.0), m_rim, 4.0)
	_nav_block(stage, sign_root, Vector3(dir * 6.0, 34.0, 6.5), Vector3(30.0, 11.5, 4.0), m_board, 2.5)
	var tip: MeshInstance3D = _nav_cyl(stage, sign_root, Vector3(dir * 27.0, 34.0, 4.5), 0.1, 10.5, 13.0, m_gold, "nav_sp_tip", 4)
	tip.rotation.z = -dir * PI * 0.5
	return sign_root


func _nav_world_tame_color(c: Color, max_v: float, sat_mul: float = 1.0) -> Color:
	# 收敛世界岛高明度材质色，避免三点暖光叠加后过曝发白，同时保留 30 岛各自色相与彩度
	var v: float = c.v
	if v <= max_v and is_equal_approx(sat_mul, 1.0):
		return c
	var out_v: float = max_v + (v - max_v) * 0.22 if v > max_v else v
	var out_s: float = clampf(c.s * sat_mul, 0.0, 0.92)
	return Color.from_hsv(c.h, out_s, clampf(out_v, 0.0, 1.0), c.a)


func _nav_world_tune_island_mat(
	mat: StandardMaterial3D, rough: float, spec: float, coat: float, rim_v: float, emit_e: float
) -> void:
	# 保持不透明材质特性开关恒定（零新增着色器变体），仅调优漫反与高光抑制惨白过曝
	mat.roughness = rough
	mat.metallic_specular = spec
	mat.clearcoat = coat
	mat.clearcoat_roughness = 0.34
	mat.rim = rim_v
	mat.emission_energy_multiplier = emit_e


func _make_nav_world(stage) -> void:
	var root: Node3D = stage.toys.group(stage.objects)
	var mat_stone: StandardMaterial3D = _nav_pbr_mat(Color("#e8d5b2"), "stone")
	_nav_world_tune_island_mat(mat_stone, 0.80, 0.14, 0.0, 0.06, 0.015)
	var mat_stone_rim: StandardMaterial3D = _nav_pbr_mat(Color("#b68b5a"), "stone")
	_nav_world_tune_island_mat(mat_stone_rim, 0.84, 0.12, 0.0, 0.05, 0.01)
	var mat_cream: StandardMaterial3D = _nav_pbr_mat(Color("#f4e6cb"), "biscuit")
	_nav_world_tune_island_mat(mat_cream, 0.66, 0.20, 0.04, 0.09, 0.02)
	var mat_dome_trim: StandardMaterial3D = _nav_pbr_mat(Color("#ecd7b0"), "biscuit")
	_nav_world_tune_island_mat(mat_dome_trim, 0.62, 0.22, 0.08, 0.08, 0.02)
	var mat_wood: StandardMaterial3D = _nav_pbr_mat(Color("#c07842"), "wood")
	var mat_honey: StandardMaterial3D = _nav_pbr_mat(Color("#f5bc3b"), "gold")
	var mat_berry: StandardMaterial3D = _nav_pbr_mat(Color("#e85d87"), "gummy")
	var mat_lamp_glow: StandardMaterial3D = _nav_pbr_mat(Color("#ffe27a"), "glow")
	var mat_focus_ring: StandardMaterial3D = _nav_pbr_mat(Color("#ffcb47"), "glow")
	mat_focus_ring.emission_energy_multiplier = 0.54
	var mat_focus_inner: StandardMaterial3D = _nav_pbr_mat(Color("#ffe58a"), "glow")
	mat_focus_inner.emission_energy_multiplier = 0.38
	var mat_base_moss_a: StandardMaterial3D = _nav_pbr_mat(Color("#54b860"), "turf")
	_nav_world_tune_island_mat(mat_base_moss_a, 0.78, 0.14, 0.0, 0.08, 0.02)
	var mat_base_moss_b: StandardMaterial3D = _nav_pbr_mat(Color("#77cc66"), "turf")
	_nav_world_tune_island_mat(mat_base_moss_b, 0.78, 0.14, 0.0, 0.08, 0.02)
	var mat_prop_sh: StandardMaterial3D = _nav_prop_shadow_mat()
	var unit_quad: QuadMesh = _nav_quad_mesh(stage)

	# 1. 远景开阔天际双枚热气球（彻底清除遮挡前景/小屋/树冠/角色的前景云与粗糙球云）
	var balloons: Array = []
	var b1_pos: Vector3 = Vector3(448.0, 720.0 - 114.0, -182.0)
	var b1: Node3D = _nav_balloon_3d(stage, root, b1_pos, 0.56, Color("#ff8570"), Color("#ffe17d"), mat_cream, mat_wood)
	balloons.append({"node": b1, "base": b1_pos, "phase": 0.4})
	var b2_pos: Vector3 = Vector3(832.0, 720.0 - 112.0, -186.0)
	var b2: Node3D = _nav_balloon_3d(stage, root, b2_pos, 0.50, Color("#5ac6f5"), Color("#fff3b0"), mat_cream, mat_wood)
	balloons.append({"node": b2, "base": b2_pos, "phase": 2.3})

	# 2. 岛间自然卵石步道（近大远小透视弧线，左右延伸自然避让左下团子，每石紧贴脚下投影）
	var bridge_left_ext: Node3D = stage.toys.group(root)
	var bridge_right_ext: Node3D = stage.toys.group(root)
	var bridge_main: Node3D = stage.toys.group(root)
	var bridge_main_pts: Array = []
	var bridge_left_pts: Array = []
	var bridge_right_pts: Array = []
	_build_nav_stone_arc(stage, bridge_main, Vector2(416.0, 418.0), Vector2(522.0, 464.0), 14.0, -14.0, 3, mat_stone, mat_stone_rim, bridge_main_pts, 0.88, 1.02)
	_build_nav_stone_arc(stage, bridge_main, Vector2(758.0, 464.0), Vector2(864.0, 418.0), 14.0, -14.0, 3, mat_stone, mat_stone_rim, bridge_main_pts, 1.02, 0.88)
	_build_nav_stone_arc(stage, bridge_left_ext, Vector2(-32.0, 368.0), Vector2(178.0, 396.0), -10.0, -36.0, 3, mat_stone, mat_stone_rim, bridge_left_pts, 0.62, 0.88)
	_build_nav_stone_arc(stage, bridge_right_ext, Vector2(1102.0, 396.0), Vector2(1312.0, 368.0), -10.0, -36.0, 3, mat_stone, mat_stone_rim, bridge_right_pts, 0.88, 0.62)

	# 3. 三座 3D 桌面立体微型主题乐园岛（圆厚多层岛盘 + 底沿环绕花草 + 加厚半穹景丘 + C 位 3D 独有主展品 + 8 套建筑顶冠）
	# 注：爱心团子不再使用人工圆底座与草坪孤立小邮筒，改为与 home/path/group 一致的自然踩草地与三层柔影。
	var mat_leaf: StandardMaterial3D = _nav_pbr_mat(Color("#4eb868"), "turf")
	_nav_world_tune_island_mat(mat_leaf, 0.76, 0.14, 0.0, 0.09, 0.02)
	var cyclorama_mesh: ArrayMesh = _nav_world_cyclorama_mesh(stage, "nav_world_cyclo_v3", 196.0, 114.0, 0.72, -54.0, 28.0)
	var shell_mesh: ArrayMesh = _nav_world_cyclorama_mesh(stage, "nav_world_shell_v4", 220.0, 124.5, 0.72, -64.0, 29.0)
	var dome_rim_mesh: ArrayMesh = _nav_world_dome_rim_mesh(stage, "nav_world_dome_rim_v4", 110.5, 124.5, 97.0, 113.0, 0.72, -54.0, 28.0, 20.0)
	var dome_trim_mesh: ArrayMesh = _nav_world_dome_rim_mesh(stage, "nav_world_dome_trim_v4", 102.5, 118.0, 96.8, 112.8, 0.72, -48.5, 28.0, 8.5)
	var cliff_mesh: ArrayMesh = _nav_island_cliff_mesh(stage)
	var collar_mesh: ArrayMesh = _nav_world_collar_mesh(stage)
	var cap_mesh: ArrayMesh = _nav_island_cap_mesh(stage)
	var deck_mesh: ArrayMesh = _nav_world_inner_deck_mesh(stage)
	var islands: Array = []
	for i in 3:
		var isl: Dictionary = _build_world_island_3d(
			stage, root, i, cyclorama_mesh, shell_mesh, dome_rim_mesh, dome_trim_mesh,
			cliff_mesh, collar_mesh, cap_mesh, deck_mesh, unit_quad,
			mat_cream, mat_dome_trim, mat_wood, mat_honey, mat_berry, mat_lamp_glow, mat_leaf,
			mat_base_moss_a, mat_base_moss_b, mat_prop_sh, mat_focus_ring, mat_focus_inner
		)
		islands.append(isl)

	stage.kit["nav_kind"] = "world"
	stage.kit["nav_sheet"] = -1
	stage.kit["balloons"] = balloons
	stage.kit["bridge_left"] = bridge_left_ext
	stage.kit["bridge_right"] = bridge_right_ext
	stage.kit["bridge_main_pts"] = bridge_main_pts
	stage.kit["bridge_left_pts"] = bridge_left_pts
	stage.kit["bridge_right_pts"] = bridge_right_pts
	stage.kit["islands"] = islands
	# 热气球、岛体、展品与风车各自保留运动轴，只将同轴同材质的静态装饰合为实例批次。
	var moving: Dictionary = {}
	_nav_anchors(stage.kit, moving)
	_nav_batch(root, moving)

func _nav_anchors(value:Variant,moving:Dictionary) -> void:
	if value is Node3D:
		moving[value]=true
	elif value is Array:
		for item in value:_nav_anchors(item,moving)
	elif value is Dictionary:
		for item in value.values():_nav_anchors(item,moving)

func _nav_collect(node:Node3D,local:Transform3D,moving:Dictionary,batches:Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D:continue
		if moving.has(child) or not child.visible:
			_nav_batch(child,moving)
			continue
		var xform:Transform3D=local*child.transform
		if not child is MeshInstance3D or child.get_child_count()>0:
			_nav_collect(child,xform,moving,batches)
			continue
		var mat:Material=child.material_override
		# 透明贴纸需按原有前后顺序绘制，不能与实体一起合批。
		if not mat is StandardMaterial3D or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		if not batches.has(child.mesh):batches[child.mesh]={}
		if not batches[child.mesh].has(mat):batches[child.mesh][mat]=[]
		batches[child.mesh][mat].append([child,xform])

func _nav_batch(anchor:Node3D,moving:Dictionary) -> void:
	var batches:Dictionary={}
	_nav_collect(anchor,Transform3D.IDENTITY,moving,batches)
	for mesh in batches:
		for mat in batches[mesh]:
			var parts:Array=batches[mesh][mat]
			if parts.size()<3:continue
			var instances:=MultiMesh.new()
			instances.transform_format=MultiMesh.TRANSFORM_3D
			instances.mesh=mesh
			instances.instance_count=parts.size()
			for i in parts.size():
				instances.set_instance_transform(i,parts[i][1])
				parts[i][0].free()
			var batch:=MultiMeshInstance3D.new()
			batch.multimesh=instances
			batch.material_override=mat
			anchor.add_child(batch)


func _build_nav_stone_arc(
	stage, parent: Node3D, a: Vector2, b: Vector2, bend: float, z_base: float, count: int,
	mat_top: StandardMaterial3D, mat_rim: StandardMaterial3D,
	out_shadow_pts: Array, scale_a: float = 0.86, scale_b: float = 0.86
) -> void:
	# 自然圆卵踏石弧路：随透视近大远小，去除顶心突兀小圆粒并紧贴石底输出接地影坐标
	var ctrl: Vector2 = a.lerp(b, 0.5) + Vector2(0.0, bend)
	for k in count:
		var u: float = (float(k) + 0.5) / float(count)
		var inv: float = 1.0 - u
		var pt: Vector2 = a * (inv * inv) + ctrl * (2.0 * inv * u) + b * (u * u)
		var sz_f: float = lerpf(scale_a, scale_b, u) * (0.94 + 0.08 * sin(PI * u))
		var st_pos: Vector3 = stage.pos(pt.x, pt.y, z_base + sin(PI * u) * 5.0)
		var stone_g: Node3D = stage.toys.group(parent, st_pos)
		stone_g.scale = Vector3(sz_f, sz_f, sz_f)
		stone_g.rotation.x = 0.28
		_nav_cyl(stage, stone_g, Vector3(0.0, -3.6, -0.8), 19.2, 20.6, 8.2, mat_rim, "nav_bs_rim_v2", 14).scale = Vector3(1.0, 1.0, 0.58)
		_nav_cyl(stage, stone_g, Vector3(0.0, 1.2, 0.0), 17.6, 18.8, 4.4, mat_top, "nav_bs_top_v2", 14).scale = Vector3(1.0, 1.0, 0.58)
		out_shadow_pts.append([pt.x, pt.y + 8.5 * sz_f, 22.0 * sz_f, 6.8 * sz_f])


func _nav_world_terrace_shadow(
	parent: Node3D, quad: QuadMesh, mat: StandardMaterial3D, at: Vector3, size_xz: Vector2
) -> MeshInstance3D:
	var sh: MeshInstance3D = _nav_part(parent, quad, at, mat)
	sh.rotation.x = -PI * 0.5
	sh.scale = Vector3(size_xz.x, size_xz.y, 1.0)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sh


func _nav_world_add_base_foliage(
	stage, parent: Node3D,
	mat_moss_a: StandardMaterial3D, mat_moss_b: StandardMaterial3D,
	mat_cream: StandardMaterial3D, mat_honey: StandardMaterial3D,
	mat_berry: StandardMaterial3D, m_acc: StandardMaterial3D,
	m_step_top: StandardMaterial3D, m_step_side: StandardMaterial3D
) -> void:
	# 环绕圆厚岛盘接地底沿与两侧外缘的 3D 花草鹅卵石（严避正面名牌与三星托条区，令每座乐园自然扎根大草地）
	var left_tufts: Array = [
		[Vector3(-108.0, -95.0, 26.0), Vector3(13.5, 10.5, 11.5), mat_moss_a],
		[Vector3(-91.0, -104.0, 32.0), Vector3(12.5, 9.5, 11.0), mat_moss_b],
		[Vector3(-73.0, -109.0, 36.0), Vector3(10.5, 8.2, 9.5), mat_moss_a],
		[Vector3(-123.0, -72.0, 18.0), Vector3(11.5, 9.0, 10.0), mat_moss_b]
	]
	for item_v in left_tufts:
		var item: Array = item_v
		var p_at: Vector3 = item[0]
		var p_sz: Vector3 = item[1]
		var m_c: StandardMaterial3D = item[2]
		_nav_oval(stage, parent, p_at, p_sz, m_c)

	var right_tufts: Array = [
		[Vector3(106.0, -97.0, 27.0), Vector3(14.0, 10.5, 11.5), mat_moss_a],
		[Vector3(89.0, -105.0, 32.0), Vector3(12.0, 9.2, 10.8), mat_moss_b],
		[Vector3(71.0, -109.0, 36.0), Vector3(10.0, 8.0, 9.5), mat_moss_a],
		[Vector3(122.0, -74.0, 18.0), Vector3(11.0, 8.8, 10.0), mat_moss_b]
	]
	for item_v in right_tufts:
		var item: Array = item_v
		var p_at: Vector3 = item[0]
		var p_sz: Vector3 = item[1]
		var m_c: StandardMaterial3D = item[2]
		_nav_oval(stage, parent, p_at, p_sz, m_c)

	# 左右底脚圆润鹅卵小石 + 错落小雏菊（非对称配色避免僵硬镜像）
	_nav_oval(stage, parent, Vector3(-118.0, -100.0, 22.0), Vector3(8.5, 5.8, 7.2), m_step_side, 0.14)
	_nav_oval(stage, parent, Vector3(117.0, -99.0, 23.0), Vector3(8.2, 5.6, 7.0), m_step_top, -0.16)
	_nav_flower_3d(stage, parent, Vector3(-103.0, -89.0, 35.0), 0.44, mat_cream, mat_honey)
	_nav_flower_3d(stage, parent, Vector3(-82.0, -103.0, 41.0), 0.36, m_acc, mat_cream)
	_nav_flower_3d(stage, parent, Vector3(100.0, -91.0, 35.0), 0.42, mat_berry, mat_honey)
	_nav_flower_3d(stage, parent, Vector3(80.0, -104.0, 41.0), 0.38, mat_cream, mat_honey)


func _build_world_island_3d(
	stage, parent: Node3D, slot: int,
	cyclorama_mesh: ArrayMesh, shell_mesh: ArrayMesh,
	dome_rim_mesh: ArrayMesh, dome_trim_mesh: ArrayMesh,
	cliff_mesh: ArrayMesh, collar_mesh: ArrayMesh, cap_mesh: ArrayMesh, deck_mesh: ArrayMesh,
	unit_quad: QuadMesh,
	mat_cream: StandardMaterial3D, mat_dome_trim: StandardMaterial3D,
	mat_wood: StandardMaterial3D, mat_honey: StandardMaterial3D, mat_berry: StandardMaterial3D,
	mat_lamp_glow: StandardMaterial3D, mat_leaf: StandardMaterial3D,
	mat_base_moss_a: StandardMaterial3D, mat_base_moss_b: StandardMaterial3D,
	mat_prop_sh: StandardMaterial3D, mat_focus_ring: StandardMaterial3D, mat_focus_inner: StandardMaterial3D
) -> Dictionary:
	var base_cx: float = 300.0 + float(slot) * 340.0
	var base_cy: float = 374.0 if slot == 1 else 302.0
	var base_z: float = 22.0 if slot == 1 else 6.0
	var pivot: Node3D = stage.toys.group(parent, stage.pos(base_cx, base_cy, base_z))
	# 增强箱庭俯视角与半环抱立体转角，完整展现圆厚桌面岛盘纵深与前后立体层次
	pivot.rotation.y = 0.11 if slot == 0 else (-0.11 if slot == 2 else 0.0)
	pivot.rotation.x = 0.22
	var base_scale: float = 1.00 if slot == 1 else 0.95
	pivot.scale = Vector3.ONE * base_scale

	# 本岛动态主题材质组（沿用统一着色特性组合并抑制高光过曝，翻页原地换色零编译零泄漏）
	var m_tone: StandardMaterial3D = _nav_pbr_mat(Color("#f56851"), "gummy")
	_nav_world_tune_island_mat(m_tone, 0.44, 0.34, 0.22, 0.15, 0.04)
	var m_tone_light: StandardMaterial3D = _nav_pbr_mat(Color("#ffa58c"), "gummy")
	_nav_world_tune_island_mat(m_tone_light, 0.48, 0.30, 0.18, 0.12, 0.03)
	var m_tone_deep: StandardMaterial3D = _nav_pbr_mat(Color("#b84b3b"), "gummy")
	_nav_world_tune_island_mat(m_tone_deep, 0.58, 0.24, 0.10, 0.08, 0.02)
	var m_acc: StandardMaterial3D = _nav_pbr_mat(Color("#20c4ac"), "gummy")
	_nav_world_tune_island_mat(m_acc, 0.42, 0.36, 0.24, 0.16, 0.04)
	var m_turf: StandardMaterial3D = _nav_pbr_mat(Color("#69cf7b"), "turf")
	_nav_world_tune_island_mat(m_turf, 0.80, 0.14, 0.0, 0.06, 0.015)
	var m_turf_rim: StandardMaterial3D = _nav_pbr_mat(Color("#9ae68f"), "turf")
	_nav_world_tune_island_mat(m_turf_rim, 0.78, 0.15, 0.0, 0.07, 0.015)
	var m_cliff_top: StandardMaterial3D = _nav_pbr_mat(Color("#e8b27c"), "stone")
	_nav_world_tune_island_mat(m_cliff_top, 0.74, 0.16, 0.0, 0.08, 0.02)
	var m_cliff_mid: StandardMaterial3D = _nav_pbr_mat(Color("#ce8a54"), "stone")
	_nav_world_tune_island_mat(m_cliff_mid, 0.78, 0.14, 0.0, 0.07, 0.015)
	var m_cliff_deep: StandardMaterial3D = _nav_pbr_mat(Color("#a7643b"), "stone")
	_nav_world_tune_island_mat(m_cliff_deep, 0.82, 0.12, 0.0, 0.06, 0.01)
	var m_step_top: StandardMaterial3D = _nav_pbr_mat(Color("#e8d6b8"), "stone")
	_nav_world_tune_island_mat(m_step_top, 0.78, 0.14, 0.0, 0.06, 0.015)
	var m_step_side: StandardMaterial3D = _nav_pbr_mat(Color("#be9669"), "stone")
	_nav_world_tune_island_mat(m_step_side, 0.82, 0.12, 0.0, 0.05, 0.01)
	var m_accent_a: StandardMaterial3D = _nav_pbr_mat(Color("#5bc774"), "turf")
	_nav_world_tune_island_mat(m_accent_a, 0.72, 0.16, 0.04, 0.10, 0.02)
	var m_accent_b: StandardMaterial3D = _nav_pbr_mat(Color("#ffd252"), "gold")
	_nav_world_tune_island_mat(m_accent_b, 0.34, 0.48, 0.34, 0.20, 0.06)
	var m_scenery: StandardMaterial3D = StandardMaterial3D.new()
	m_scenery.albedo_color = Color(0.90, 0.89, 0.86, 1.0)
	m_scenery.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_scenery.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_scenery.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	# A. 圆厚多层桌面微缩岛盘底座（厚实平底岛腹 + 雕琢腰环 + 侧壁雕塑嵌石 + 底沿环绕立体花草）
	_nav_part(pivot, cliff_mesh, Vector3.ZERO, m_cliff_mid)
	_nav_part(pivot, collar_mesh, Vector3.ZERO, m_cliff_top)
	_nav_oval(stage, pivot, Vector3(0.0, -107.0, 2.0), Vector3(84.0, 8.5, 40.0), m_cliff_deep)
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		_nav_oval(stage, pivot, Vector3(sd * 108.0, -52.0, 22.0), Vector3(16.0, 11.5, 14.0), m_cliff_top)
		_nav_oval(stage, pivot, Vector3(sd * 99.0, -76.0, 19.0), Vector3(13.5, 10.0, 12.5), m_cliff_deep)
	_nav_world_add_base_foliage(
		stage, pivot, mat_base_moss_a, mat_base_moss_b,
		mat_cream, mat_honey, mat_berry, m_acc, m_step_top, m_step_side
	)

	# A2. 推荐浮岛专属 3D 暖金底座光环（静态预建零分配，仅推荐岛可见并轻柔呼吸）
	var focus_ring: Node3D = stage.toys.group(pivot, Vector3(0.0, -104.0, 4.0))
	var focus_outer: MeshInstance3D = _nav_part(focus_ring, _nav_torus_mesh(stage, "nav_world_focus_ring", 107.0, 117.0, 28, 10), Vector3.ZERO, mat_focus_ring)
	focus_outer.scale = Vector3(1.0, 0.72, 0.50)
	var focus_in: MeshInstance3D = _nav_part(focus_ring, _nav_torus_mesh(stage, "nav_world_focus_inner", 96.0, 103.0, 24, 8), Vector3(0.0, 2.0, 0.0), mat_focus_inner)
	focus_in.scale = Vector3(1.0, 0.65, 0.50)
	focus_ring.visible = false

	# B. 宽阔厚垫地貌台面 + 岛心抬高圆润主台（补底缘过渡软影）+ 前庭迎宾双阶圆石台阶
	_nav_part(pivot, cap_mesh, Vector3.ZERO, m_turf)
	_nav_world_terrace_shadow(pivot, unit_quad, mat_prop_sh, Vector3(6.0, 0.68, 8.0), Vector2(198.0, 102.0))
	_nav_part(pivot, deck_mesh, Vector3.ZERO, m_turf_rim)
	_nav_cyl(stage, pivot, Vector3(0.0, -6.0, 58.0), 34.0, 37.0, 7.5, m_step_top, "nav_ws_step1", 20).scale = Vector3(1.0, 1.0, 0.36)
	_nav_cyl(stage, pivot, Vector3(0.0, -14.5, 63.5), 39.0, 42.0, 8.0, m_step_side, "nav_ws_step2", 20).scale = Vector3(1.0, 1.0, 0.36)
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		_nav_oval(stage, pivot, Vector3(sd * 40.0, -5.8, 59.0), Vector3(6.8, 5.4, 6.2), m_step_top)
		_nav_oval(stage, pivot, Vector3(sd * 40.0, -0.8, 60.5), Vector3(2.8, 2.8, 2.8), mat_honey)

	# C. 低矮圆润加厚半穹微缩主题背丘（清晰立体壳厚与暖木内框，保留 30 主题专属远景氛围）
	_nav_part(pivot, shell_mesh, Vector3(0.0, 61.2, 0.0), m_tone_deep)
	var view_mesh: MeshInstance3D = _nav_part(pivot, cyclorama_mesh, Vector3(0.0, 56.0, 0.0), m_scenery)
	view_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nav_part(pivot, dome_rim_mesh, Vector3(0.0, -1.0, 0.0), m_tone)
	_nav_part(pivot, dome_trim_mesh, Vector3(0.0, -1.0, 0.0), mat_dome_trim)
	# 半穹底缘贴地环境柔影（高于顶盖最高点 y=0.5 避免被台面遮埋）
	_nav_world_terrace_shadow(pivot, unit_quad, mat_prop_sh, Vector3(0.0, 0.68, -36.0), Vector2(178.0, 30.0))

	# D. 岛心 C 位立体微缩主题大展品容器（移除 8 点钟极小遮挡圆章，仅按当前页 3 岛动态构建并合批）
	var diorama_root: Node3D = stage.toys.group(pivot, Vector3.ZERO)

	# E. 6 套真实地貌立体环园置景组（仅保留台面稳固接地件，彻底移除拱圈 1-2 点钟悬空几何件）
	var surface_accents: Array = []

	# 组 0：晴朗草坪/农场/森林（前后错落圆润童话绿树 + 奶油矮栅栏 + 立体雏菊，全部稳坐台面）
	var acc_grass: Node3D = stage.toys.group(pivot)
	_nav_world_terrace_shadow(acc_grass, unit_quad, mat_prop_sh, Vector3(98.0, 0.72, 25.0), Vector2(42.0, 30.0))
	_nav_world_terrace_shadow(acc_grass, unit_quad, mat_prop_sh, Vector3(74.0, 0.72, 41.0), Vector2(32.0, 22.0))
	_nav_world_terrace_shadow(acc_grass, unit_quad, mat_prop_sh, Vector3(-92.0, 0.72, -12.0), Vector2(38.0, 28.0))
	# 右前小树与奶油矮栅栏
	_nav_cyl(stage, acc_grass, Vector3(96.0, 9.5, 24.0), 4.2, 6.0, 22.0, mat_wood, "nav_wg_trunk", 10)
	_nav_oval(stage, acc_grass, Vector3(96.0, 29.0, 24.0), Vector3(18.0, 16.0, 15.0), m_accent_a)
	_nav_oval(stage, acc_grass, Vector3(86.0, 22.5, 28.0), Vector3(11.5, 10.5, 10.5), m_turf_rim)
	_nav_oval(stage, acc_grass, Vector3(105.0, 23.5, 25.0), Vector3(11.5, 10.0, 10.5), m_turf)
	_nav_oval(stage, acc_grass, Vector3(92.0, 32.0, 36.5), Vector3(3.4, 3.4, 3.0), mat_cream)
	_nav_oval(stage, acc_grass, Vector3(102.0, 26.5, 35.0), Vector3(3.2, 3.2, 2.8), m_accent_b)
	for f_x in [64.0, 72.0, 80.0]:
		_nav_cyl(stage, acc_grass, Vector3(float(f_x), 6.2, 40.0), 2.3, 2.6, 14.5, mat_cream, "nav_wg_fpost", 8)
		_nav_oval(stage, acc_grass, Vector3(float(f_x), 14.2, 40.0), Vector3(2.8, 2.6, 2.8), mat_honey)
	_nav_block(stage, acc_grass, Vector3(72.0, 9.5, 40.0), Vector3(21.0, 2.8, 2.8), mat_cream, 1.0)
	_nav_block(stage, acc_grass, Vector3(72.0, 4.0, 40.0), Vector3(21.0, 2.8, 2.8), mat_cream, 1.0)
	_nav_flower_3d(stage, acc_grass, Vector3(68.0, 3.2, 45.0), 0.44, m_acc, mat_honey)
	# 左前花丛 + 左后圆润童话树
	_nav_oval(stage, acc_grass, Vector3(-110.0, 5.2, 24.0), Vector3(13.0, 9.5, 11.0), m_accent_a)
	_nav_flower_3d(stage, acc_grass, Vector3(-107.0, 11.0, 32.0), 0.42, mat_cream, mat_honey)
	_nav_world_ucyl(stage, acc_grass, Vector3(-94.0, 22.0, -14.0), 4.6, 44.0, mat_wood)
	_nav_oval(stage, acc_grass, Vector3(-94.0, 50.0, -14.0), Vector3(20.0, 18.0, 16.0), m_turf)
	_nav_oval(stage, acc_grass, Vector3(-82.0, 42.0, -10.0), Vector3(13.0, 12.0, 12.0), m_turf_rim)
	surface_accents.append(acc_grass)

	# 组 1：室内木地板/暖瓷砖（陶盆绿植 + 圆木蘑菇暖灯 + 左后暖落地灯，地板零杂草零悬空）
	var acc_indoor: Node3D = stage.toys.group(pivot)
	_nav_world_terrace_shadow(acc_indoor, unit_quad, mat_prop_sh, Vector3(98.0, 0.72, 27.0), Vector2(38.0, 28.0))
	_nav_world_terrace_shadow(acc_indoor, unit_quad, mat_prop_sh, Vector3(72.0, 0.72, 41.0), Vector2(32.0, 24.0))
	_nav_world_terrace_shadow(acc_indoor, unit_quad, mat_prop_sh, Vector3(-90.0, 0.72, -12.0), Vector2(32.0, 24.0))
	_nav_cyl(stage, acc_indoor, Vector3(95.0, 5.5, 26.0), 10.2, 7.8, 13.5, mat_wood, "nav_wi_pot", 14)
	_nav_cyl(stage, acc_indoor, Vector3(95.0, 12.8, 26.0), 11.4, 11.0, 3.2, mat_cream, "nav_wi_potrim", 14)
	_nav_oval(stage, acc_indoor, Vector3(95.0, 22.0, 26.0), Vector3(12.0, 10.5, 11.0), mat_leaf)
	_nav_oval(stage, acc_indoor, Vector3(87.0, 18.0, 29.0), Vector3(7.5, 7.2, 7.5), mat_leaf)
	_nav_oval(stage, acc_indoor, Vector3(102.0, 18.5, 27.0), Vector3(7.5, 6.8, 7.2), mat_leaf)
	_nav_oval(stage, acc_indoor, Vector3(94.0, 27.0, 34.5), Vector3(3.4, 3.4, 3.0), m_accent_b)
	_nav_cyl(stage, acc_indoor, Vector3(70.0, 5.0, 40.0), 9.5, 10.5, 11.0, mat_wood, "nav_wi_stool", 14)
	_nav_cyl(stage, acc_indoor, Vector3(70.0, 10.8, 40.0), 10.2, 10.2, 2.2, mat_cream, "nav_wi_stop", 14)
	_nav_cyl(stage, acc_indoor, Vector3(70.0, 15.2, 40.0), 3.0, 4.2, 8.0, mat_lamp_glow, "nav_wi_lstem", 10)
	_nav_oval(stage, acc_indoor, Vector3(70.0, 21.0, 40.0), Vector3(10.5, 6.0, 10.0), m_tone_light)
	_nav_oval(stage, acc_indoor, Vector3(70.0, 26.8, 40.0), Vector3(3.0, 2.6, 3.0), mat_honey)
	_nav_cyl(stage, acc_indoor, Vector3(-108.0, 4.5, 24.0), 7.8, 6.2, 10.5, mat_wood, "nav_wi_lpot", 12)
	_nav_oval(stage, acc_indoor, Vector3(-108.0, 12.5, 24.0), Vector3(8.5, 7.2, 8.0), mat_leaf)
	# 左后暖光阅读落地灯（补圆木灯座稳坐台面）
	_nav_cyl(stage, acc_indoor, Vector3(-92.0, 2.2, -14.0), 9.0, 10.2, 4.6, mat_wood, "nav_wi_lfbase", 12)
	_nav_world_ucyl(stage, acc_indoor, Vector3(-92.0, 25.0, -14.0), 3.2, 48.0, mat_wood)
	_nav_oval(stage, acc_indoor, Vector3(-92.0, 54.0, -14.0), Vector3(13.5, 8.5, 12.0), m_tone_light)
	_nav_oval(stage, acc_indoor, Vector3(-92.0, 49.0, -14.0), Vector3(6.5, 6.5, 6.5), mat_lamp_glow)
	surface_accents.append(acc_indoor)

	# 组 2：海港木甲板/夏日沙滩（系缆桩 + 盘绳 + 立体救生圈 + 贝星 + 左后航标灯，稳坐甲板零悬空）
	var acc_harbor: Node3D = stage.toys.group(pivot)
	_nav_world_terrace_shadow(acc_harbor, unit_quad, mat_prop_sh, Vector3(95.0, 0.72, 31.0), Vector2(48.0, 28.0))
	_nav_world_terrace_shadow(acc_harbor, unit_quad, mat_prop_sh, Vector3(68.0, 0.72, 43.0), Vector2(24.0, 18.0))
	_nav_world_terrace_shadow(acc_harbor, unit_quad, mat_prop_sh, Vector3(-92.0, 0.72, -12.0), Vector2(30.0, 22.0))
	for bx in [80.0, 104.0]:
		_nav_cyl(stage, acc_harbor, Vector3(float(bx), 8.5, 30.0), 6.2, 7.6, 19.0, mat_wood, "nav_wh_bol", 12)
		_nav_cyl(stage, acc_harbor, Vector3(float(bx), 18.8, 30.0), 8.0, 8.0, 3.2, mat_honey, "nav_wh_bcap", 12)
	_nav_part(acc_harbor, _nav_torus_mesh(stage, "nav_wh_rope", 6.8, 11.2, 16, 8), Vector3(104.0, 2.2, 30.0), mat_cream)
	var buoy_ring: Node3D = stage.toys.group(acc_harbor, Vector3(88.0, 9.2, 36.0))
	buoy_ring.rotation = Vector3(-0.24, -0.22, 0.08)
	var buoy_torus: MeshInstance3D = _nav_part(buoy_ring, _nav_torus_mesh(stage, "nav_wh_buoy", 5.2, 10.2, 18, 10), Vector3.ZERO, m_tone)
	buoy_torus.rotation.x = PI * 0.5
	for b_ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var ba: float = float(b_ang)
		_nav_oval(stage, buoy_ring, Vector3(cos(ba) * 7.8, sin(ba) * 7.8, 0.0), Vector3(3.2, 3.2, 3.4), mat_cream)
	var sf_node: Node3D = _nav_star_3d(stage, acc_harbor, Vector3(66.0, 1.8, 42.5), 0.42, m_accent_a)
	sf_node.rotation.x = 1.12
	_nav_cyl(stage, acc_harbor, Vector3(-108.0, 9.0, 24.0), 5.6, 6.8, 20.0, mat_wood, "nav_wh_lpil", 12)
	_nav_oval(stage, acc_harbor, Vector3(-108.0, 22.8, 24.0), Vector3(5.8, 6.4, 5.8), mat_lamp_glow)
	_nav_cyl(stage, acc_harbor, Vector3(-108.0, 28.5, 24.0), 1.4, 7.5, 4.5, m_tone, "nav_wh_lcap", 10)
	# 左后木桩航标灯
	_nav_world_ucyl(stage, acc_harbor, Vector3(-92.0, 24.0, -14.0), 5.5, 48.0, mat_wood)
	_nav_oval(stage, acc_harbor, Vector3(-92.0, 52.0, -14.0), Vector3(8.5, 8.5, 8.5), mat_lamp_glow)
	_nav_oval(stage, acc_harbor, Vector3(-92.0, 60.0, -14.0), Vector3(11.0, 5.5, 11.0), m_tone)
	surface_accents.append(acc_harbor)

	# 组 3：石板广场/庭院/街道/城堡（雕石庭院暖灯 + 陶瓷修剪盆景 + 左后石柱花木，稳坐石台零悬空）
	var acc_stone: Node3D = stage.toys.group(pivot)
	_nav_world_terrace_shadow(acc_stone, unit_quad, mat_prop_sh, Vector3(98.0, 0.72, 27.0), Vector2(38.0, 28.0))
	_nav_world_terrace_shadow(acc_stone, unit_quad, mat_prop_sh, Vector3(72.0, 0.72, 41.0), Vector2(30.0, 22.0))
	_nav_world_terrace_shadow(acc_stone, unit_quad, mat_prop_sh, Vector3(-90.0, 0.72, -13.0), Vector2(32.0, 24.0))
	_nav_block(stage, acc_stone, Vector3(95.0, 4.0, 26.0), Vector3(17.0, 8.0, 16.0), mat_cream, 3.0)
	_nav_cyl(stage, acc_stone, Vector3(95.0, 16.5, 26.0), 4.0, 5.2, 18.0, mat_cream, "nav_wst_col", 10)
	_nav_oval(stage, acc_stone, Vector3(95.0, 29.0, 26.0), Vector3(7.0, 7.2, 7.0), mat_lamp_glow)
	_nav_cyl(stage, acc_stone, Vector3(95.0, 36.2, 26.0), 2.0, 12.8, 7.0, m_tone, "nav_wst_roof", 8)
	_nav_oval(stage, acc_stone, Vector3(95.0, 41.2, 26.0), Vector3(3.4, 3.4, 3.4), mat_honey)
	_nav_cyl(stage, acc_stone, Vector3(70.0, 4.8, 40.0), 9.2, 7.6, 11.0, mat_cream, "nav_wst_pot", 14)
	_nav_cyl(stage, acc_stone, Vector3(70.0, 10.6, 40.0), 10.0, 10.0, 2.4, mat_honey, "nav_wst_rim", 14)
	_nav_oval(stage, acc_stone, Vector3(70.0, 16.5, 40.0), Vector3(8.8, 7.8, 8.4), mat_leaf)
	_nav_oval(stage, acc_stone, Vector3(75.5, 20.5, 39.0), Vector3(5.6, 5.2, 5.4), mat_leaf)
	_nav_oval(stage, acc_stone, Vector3(67.5, 19.5, 47.0), Vector3(2.8, 2.8, 2.4), m_accent_a)
	_nav_oval(stage, acc_stone, Vector3(74.5, 16.0, 47.0), Vector3(2.6, 2.6, 2.4), m_accent_b)
	_nav_block(stage, acc_stone, Vector3(-108.0, 6.0, 24.0), Vector3(14.0, 13.0, 14.0), mat_cream, 3.5)
	_nav_oval(stage, acc_stone, Vector3(-108.0, 15.5, 24.0), Vector3(6.2, 6.2, 6.2), m_accent_b)
	# 左后庭院修剪花木
	_nav_block(stage, acc_stone, Vector3(-92.0, 10.0, -14.0), Vector3(16.0, 20.0, 16.0), mat_cream, 3.5)
	_nav_oval(stage, acc_stone, Vector3(-92.0, 32.0, -14.0), Vector3(15.0, 16.0, 14.0), mat_leaf)
	surface_accents.append(acc_stone)

	# 组 4：冬雪小镇（挂雪迷你小松树 + 围巾小雪人 + 左后雪灯冷杉，零绿草零悬空）
	var acc_snow: Node3D = stage.toys.group(pivot)
	_nav_world_terrace_shadow(acc_snow, unit_quad, mat_prop_sh, Vector3(99.0, 0.72, 26.0), Vector2(40.0, 28.0))
	_nav_world_terrace_shadow(acc_snow, unit_quad, mat_prop_sh, Vector3(73.0, 0.72, 41.0), Vector2(30.0, 22.0))
	_nav_world_terrace_shadow(acc_snow, unit_quad, mat_prop_sh, Vector3(-90.0, 0.72, -12.0), Vector2(32.0, 24.0))
	_nav_cyl(stage, acc_snow, Vector3(96.0, 5.5, 25.0), 3.6, 4.8, 12.0, mat_wood, "nav_wsn_tr", 10)
	_nav_cyl(stage, acc_snow, Vector3(96.0, 18.0, 25.0), 4.0, 15.5, 17.0, m_accent_b, "nav_wsn_p1", 12)
	_nav_cyl(stage, acc_snow, Vector3(96.0, 30.5, 25.0), 1.4, 11.5, 14.5, m_accent_b, "nav_wsn_p2", 12)
	_nav_oval(stage, acc_snow, Vector3(96.0, 38.0, 25.0), Vector3(5.2, 4.2, 5.2), mat_cream)
	_nav_oval(stage, acc_snow, Vector3(71.0, 6.8, 40.0), Vector3(9.6, 8.2, 9.2), mat_cream)
	_nav_oval(stage, acc_snow, Vector3(71.0, 16.5, 40.0), Vector3(7.2, 6.6, 7.2), mat_cream)
	_nav_part(acc_snow, _nav_torus_mesh(stage, "nav_wsn_scarf", 4.6, 7.6, 14, 8), Vector3(71.0, 12.0, 40.0), mat_berry)
	_nav_oval(stage, acc_snow, Vector3(71.0, 16.5, 47.0), Vector3(2.2, 1.8, 3.2), mat_honey)
	_nav_cyl(stage, acc_snow, Vector3(71.0, 22.8, 40.0), 1.8, 6.4, 6.5, m_tone, "nav_wsn_hat", 10)
	_nav_cyl(stage, acc_snow, Vector3(-108.0, 8.0, 24.0), 4.4, 5.4, 17.0, mat_wood, "nav_wsn_post", 10)
	_nav_oval(stage, acc_snow, Vector3(-108.0, 20.0, 24.0), Vector3(5.8, 6.2, 5.8), mat_lamp_glow)
	_nav_oval(stage, acc_snow, Vector3(-108.0, 25.2, 24.0), Vector3(7.2, 3.6, 7.2), mat_cream)
	# 左后挂雪冷杉
	_nav_world_ucyl(stage, acc_snow, Vector3(-92.0, 14.0, -14.0), 4.2, 28.0, mat_wood)
	_nav_world_ucone(stage, acc_snow, Vector3(-92.0, 38.0, -14.0), 18.0, 32.0, m_accent_b)
	_nav_oval(stage, acc_snow, Vector3(-92.0, 54.0, -14.0), Vector3(9.5, 6.0, 9.5), mat_cream)
	surface_accents.append(acc_snow)

	# 组 5：星光舞台/月夜山谷/节日灯会（金饰星光立灯 + 双暖光舞台脚灯座 + 左后星灯，稳坐台面零悬空）
	var acc_stage: Node3D = stage.toys.group(pivot)
	_nav_world_terrace_shadow(acc_stage, unit_quad, mat_prop_sh, Vector3(98.0, 0.72, 27.0), Vector2(38.0, 28.0))
	_nav_world_terrace_shadow(acc_stage, unit_quad, mat_prop_sh, Vector3(72.0, 0.72, 41.0), Vector2(32.0, 22.0))
	_nav_world_terrace_shadow(acc_stage, unit_quad, mat_prop_sh, Vector3(-90.0, 0.72, -12.0), Vector2(30.0, 22.0))
	_nav_cyl(stage, acc_stage, Vector3(95.0, 3.0, 26.0), 8.2, 9.8, 6.5, mat_wood, "nav_wfg_base", 12)
	_nav_cyl(stage, acc_stage, Vector3(95.0, 17.5, 26.0), 2.6, 3.6, 26.0, mat_honey, "nav_wfg_stem", 10)
	_nav_cyl(stage, acc_stage, Vector3(95.0, 25.5, 26.0), 6.2, 4.6, 4.0, m_tone_light, "nav_wfg_col", 10)
	_nav_oval(stage, acc_stage, Vector3(95.0, 33.5, 26.0), Vector3(7.8, 8.6, 7.8), mat_lamp_glow)
	_nav_star_3d(stage, acc_stage, Vector3(95.0, 44.0, 26.0), 0.34, mat_honey)
	_nav_block(stage, acc_stage, Vector3(70.0, 3.2, 40.0), Vector3(24.0, 6.5, 11.0), mat_wood, 2.8)
	_nav_block(stage, acc_stage, Vector3(70.0, 6.4, 40.0), Vector3(21.0, 2.2, 9.0), mat_honey, 1.0)
	_nav_oval(stage, acc_stage, Vector3(64.0, 10.2, 40.5), Vector3(4.8, 5.2, 4.8), mat_lamp_glow)
	_nav_oval(stage, acc_stage, Vector3(76.0, 10.2, 40.5), Vector3(4.8, 5.2, 4.8), mat_lamp_glow)
	_nav_cyl(stage, acc_stage, Vector3(-108.0, 8.5, 24.0), 3.2, 4.6, 18.0, mat_honey, "nav_wfg_lp", 10)
	_nav_oval(stage, acc_stage, Vector3(-108.0, 20.5, 24.0), Vector3(5.8, 6.2, 5.8), mat_lamp_glow)
	# 左后星光灯柱
	_nav_cyl(stage, acc_stage, Vector3(-92.0, 2.5, -14.0), 7.5, 8.8, 5.0, mat_wood, "nav_wfg_lbase", 12)
	_nav_world_ucyl(stage, acc_stage, Vector3(-92.0, 24.0, -14.0), 3.8, 46.0, mat_honey)
	_nav_oval(stage, acc_stage, Vector3(-92.0, 52.0, -14.0), Vector3(9.0, 9.5, 9.0), mat_lamp_glow)
	surface_accents.append(acc_stage)

	# F. 8 套精致建筑级 3D 童话地标顶冠（落座于半穹弧顶山巅，零压顶栏且每页三岛天际剪影彼此区分）
	var topper_root: Node3D = stage.toys.group(pivot, Vector3(0.0, 0.0, -57.0))
	topper_root.scale = Vector3.ONE * 0.84
	var toppers: Array = []
	var windmill_blades: Node3D = null

	# 样式 0：温馨山墙小阁楼 + 暖窗 + 砖烟囱与两朵圆润小炊烟
	var t0: Node3D = stage.toys.group(topper_root)
	_nav_block(stage, t0, Vector3(0.0, 144.0, 6.0), Vector3(58.0, 18.0, 24.0), mat_cream, 6.0)
	var gable_l: MeshInstance3D = _nav_block(stage, t0, Vector3(-16.0, 156.0, 8.0), Vector3(38.0, 8.0, 26.0), m_tone, 3.5)
	gable_l.rotation.z = 0.42
	var gable_r: MeshInstance3D = _nav_block(stage, t0, Vector3(16.0, 156.0, 8.0), Vector3(38.0, 8.0, 26.0), m_tone, 3.5)
	gable_r.rotation.z = -0.42
	_nav_oval(stage, t0, Vector3(0.0, 146.0, 18.0), Vector3(7.0, 7.0, 4.0), mat_lamp_glow)
	_nav_oval(stage, t0, Vector3(0.0, 163.5, 9.0), Vector3(7.2, 6.8, 7.2), mat_honey)
	_nav_block(stage, t0, Vector3(24.0, 152.5, 4.0), Vector3(12.0, 17.0, 12.0), mat_wood, 3.5)
	_nav_block(stage, t0, Vector3(24.0, 161.0, 4.0), Vector3(15.0, 4.5, 14.0), mat_cream, 2.0)
	_nav_oval(stage, t0, Vector3(25.5, 164.5, 5.5), Vector3(3.6, 3.2, 3.4), mat_cream)
	_nav_oval(stage, t0, Vector3(31.5, 166.0, 6.0), Vector3(2.8, 2.5, 2.6), mat_cream)
	toppers.append(t0)

	# 样式 1：星月天文圆穹顶 + 经纬金环 + 立正金星
	var t1: Node3D = stage.toys.group(topper_root)
	_nav_cyl(stage, t1, Vector3(0.0, 141.0, 7.0), 30.0, 33.0, 10.0, mat_cream, "nav_t1_base", 16)
	_nav_oval(stage, t1, Vector3(0.0, 148.0, 7.0), Vector3(28.0, 16.0, 22.0), m_tone_light)
	var ring1: MeshInstance3D = _nav_part(t1, _nav_torus_mesh(stage, "nav_t1_ring", 22.0, 26.0, 18, 8), Vector3(0.0, 146.0, 7.0), mat_honey)
	ring1.rotation.x = PI * 0.5
	var star1: Node3D = _nav_star_3d(stage, t1, Vector3(0.0, 164.0, 12.0), 0.68, mat_honey)
	star1.rotation.x = -0.08
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		_nav_cyl(stage, t1, Vector3(sd * 40.0, 142.0, 8.0), 5.0, 6.0, 12.0, mat_wood, "nav_t1_post", 10)
		_nav_oval(stage, t1, Vector3(sd * 40.0, 150.0, 8.0), Vector3(7.0, 7.0, 7.0), m_acc)
	toppers.append(t1)

	# 样式 2：锥形木塔童话小风车（4 瓣风车翼可轻快旋转，中心严格高于弧顶零穿模）
	var t2: Node3D = stage.toys.group(topper_root)
	_nav_cyl(stage, t2, Vector3(0.0, 147.0, 5.0), 14.0, 21.0, 24.0, mat_cream, "nav_t2_tower", 14)
	_nav_cyl(stage, t2, Vector3(0.0, 160.0, 6.0), 2.0, 17.0, 12.0, m_tone, "nav_t2_cone", 14)
	windmill_blades = stage.toys.group(t2, Vector3(0.0, 158.0, 21.0))
	for b_i in 4:
		var ang: float = float(b_i) * PI * 0.5 + 0.4
		var b_mat: StandardMaterial3D = m_acc if (b_i % 2 == 0) else mat_honey
		var sail: MeshInstance3D = _nav_block(stage, windmill_blades, Vector3(cos(ang) * 12.5, sin(ang) * 12.5, 0.0), Vector3(18.0, 7.5, 3.6), b_mat, 2.5)
		sail.rotation.z = ang
	_nav_cyl(stage, windmill_blades, Vector3(0.0, 0.0, 2.0), 5.5, 5.5, 6.0, mat_cream, "nav_t2_hub", 12).rotation.x = PI * 0.5
	toppers.append(t2)

	# 样式 3：雅致中式/童话双檐亭冠 + 檐角双红灯笼
	var t3: Node3D = stage.toys.group(topper_root)
	_nav_block(stage, t3, Vector3(0.0, 143.0, 6.0), Vector3(48.0, 12.0, 22.0), mat_cream, 5.0)
	_nav_cyl(stage, t3, Vector3(0.0, 152.0, 7.0), 18.0, 38.0, 11.0, m_tone, "nav_t3_eave1", 8)
	_nav_cyl(stage, t3, Vector3(0.0, 160.5, 8.0), 4.0, 22.0, 10.0, m_tone_light, "nav_t3_eave2", 8)
	_nav_oval(stage, t3, Vector3(0.0, 166.5, 8.0), Vector3(6.2, 6.2, 6.2), mat_honey)
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		_nav_oval(stage, t3, Vector3(sd * 32.0, 144.0, 16.0), Vector3(6.2, 7.8, 6.2), mat_berry)
		_nav_oval(stage, t3, Vector3(sd * 32.0, 150.0, 16.0), Vector3(3.6, 2.2, 3.6), mat_honey)
	toppers.append(t3)

	# 样式 4：双尖塔城堡/钟楼顶冠（左右对称圆塔锥顶 + 中央表盘圆徽）
	var t4: Node3D = stage.toys.group(topper_root)
	_nav_block(stage, t4, Vector3(0.0, 144.0, 6.0), Vector3(46.0, 16.0, 20.0), mat_cream, 5.0)
	_nav_oval(stage, t4, Vector3(0.0, 148.0, 16.0), Vector3(11.0, 11.0, 4.5), mat_honey)
	_nav_oval(stage, t4, Vector3(0.0, 148.0, 19.0), Vector3(7.5, 7.5, 3.0), mat_cream)
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		_nav_cyl(stage, t4, Vector3(sd * 30.0, 147.0, 7.0), 10.0, 11.5, 20.0, mat_cream, "nav_t4_tur", 12)
		_nav_cyl(stage, t4, Vector3(sd * 30.0, 160.5, 7.0), 0.5, 13.5, 14.5, m_tone if sd < 0.0 else m_acc, "nav_t4_spire", 12)
		_nav_oval(stage, t4, Vector3(sd * 30.0, 168.0, 7.0), Vector3(3.6, 3.6, 3.6), mat_honey)
	toppers.append(t4)

	# 样式 5：海港条纹灯塔顶冠（白红双色塔身 + 暖光玻璃灯室 + 圆穹帽与救生圈）
	var t5: Node3D = stage.toys.group(topper_root)
	_nav_cyl(stage, t5, Vector3(0.0, 141.0, 7.0), 18.0, 22.0, 10.0, mat_cream, "nav_t5_base", 14)
	_nav_cyl(stage, t5, Vector3(0.0, 149.0, 7.0), 14.5, 17.5, 8.0, m_tone, "nav_t5_band", 14)
	_nav_cyl(stage, t5, Vector3(0.0, 157.0, 7.0), 12.5, 12.5, 9.0, mat_lamp_glow, "nav_t5_lamp", 14)
	_nav_cyl(stage, t5, Vector3(0.0, 152.5, 7.0), 17.0, 17.0, 3.5, mat_wood, "nav_t5_gal", 14)
	_nav_oval(stage, t5, Vector3(0.0, 162.5, 7.0), Vector3(13.5, 8.2, 13.5), m_tone)
	_nav_oval(stage, t5, Vector3(0.0, 169.0, 7.0), Vector3(4.6, 4.6, 4.6), mat_honey)
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		var buoy: MeshInstance3D = _nav_part(t5, _nav_torus_mesh(stage, "nav_t5_buoy", 5.5, 9.5, 14, 8), Vector3(sd * 34.0, 143.0, 11.0), m_tone_light)
		buoy.rotation.x = 0.25
	toppers.append(t5)

	# 样式 6：暖窗花穹小屋顶冠（弧形奶油圆穹 + 暖光拱窗 + 顶部小花冠，适合暖暖小屋/花果园/画室）
	var t6: Node3D = stage.toys.group(topper_root)
	_nav_cyl(stage, t6, Vector3(0.0, 141.0, 7.0), 27.0, 31.0, 11.0, mat_cream, "nav_t6_base", 16)
	_nav_oval(stage, t6, Vector3(0.0, 148.0, 7.0), Vector3(26.5, 15.0, 21.0), m_tone_light)
	_nav_oval(stage, t6, Vector3(0.0, 146.5, 22.0), Vector3(9.5, 9.5, 4.2), mat_honey)
	_nav_oval(stage, t6, Vector3(0.0, 146.5, 24.8), Vector3(6.6, 6.6, 3.0), mat_lamp_glow)
	_nav_flower_3d(stage, t6, Vector3(0.0, 162.0, 12.0), 0.56, mat_cream, mat_honey)
	for s_i in [-1.0, 1.0]:
		var sd: float = float(s_i)
		_nav_cyl(stage, t6, Vector3(sd * 35.0, 141.5, 9.0), 4.5, 5.5, 10.0, mat_cream, "nav_t6_sp", 10)
		_nav_oval(stage, t6, Vector3(sd * 35.0, 148.5, 9.0), Vector3(5.6, 5.6, 5.6), mat_lamp_glow)
	toppers.append(t6)

	# 样式 7：烘焙/站台暖钟宝亭顶冠（双层圆弧帽檐 + 暖金钟徽 + 侧边小烟囱与热气珠，适合彩虹厨房/茶会/车站）
	var t7: Node3D = stage.toys.group(topper_root)
	_nav_block(stage, t7, Vector3(0.0, 142.5, 6.0), Vector3(50.0, 15.0, 22.0), mat_cream, 6.0)
	_nav_cyl(stage, t7, Vector3(0.0, 151.5, 7.0), 20.0, 34.0, 9.0, m_tone, "nav_t7_eave", 16)
	_nav_oval(stage, t7, Vector3(0.0, 157.5, 7.0), Vector3(19.0, 9.0, 16.0), m_tone_light)
	_nav_oval(stage, t7, Vector3(0.0, 165.5, 7.0), Vector3(5.2, 5.2, 5.2), mat_honey)
	_nav_oval(stage, t7, Vector3(0.0, 144.0, 17.5), Vector3(9.8, 9.8, 4.0), mat_honey)
	_nav_oval(stage, t7, Vector3(0.0, 144.0, 20.2), Vector3(6.8, 6.8, 2.8), mat_lamp_glow)
	_nav_cyl(stage, t7, Vector3(31.0, 147.0, 6.0), 5.2, 6.0, 14.0, mat_wood, "nav_t7_chim", 10)
	_nav_cyl(stage, t7, Vector3(31.0, 154.5, 6.0), 6.8, 6.8, 3.0, mat_cream, "nav_t7_crim", 10)
	_nav_oval(stage, t7, Vector3(32.0, 160.0, 7.0), Vector3(3.8, 3.4, 3.4), mat_cream)
	_nav_cyl(stage, t7, Vector3(-31.0, 145.5, 7.0), 4.5, 5.5, 11.0, mat_cream, "nav_t7_lfin", 10)
	_nav_oval(stage, t7, Vector3(-31.0, 153.0, 7.0), Vector3(6.0, 6.0, 6.0), m_acc)
	toppers.append(t7)

	return {
		"pivot": pivot,
		"base_cx": base_cx,
		"base_cy": base_cy,
		"base_z": base_z,
		"base_scale": base_scale,
		"m_tone": m_tone,
		"m_tone_light": m_tone_light,
		"m_tone_deep": m_tone_deep,
		"m_acc": m_acc,
		"m_turf": m_turf,
		"m_turf_rim": m_turf_rim,
		"m_cliff_top": m_cliff_top,
		"m_cliff_mid": m_cliff_mid,
		"m_cliff_deep": m_cliff_deep,
		"m_step_top": m_step_top,
		"m_step_side": m_step_side,
		"m_accent_a": m_accent_a,
		"m_accent_b": m_accent_b,
		"m_scenery": m_scenery,
		"focus_ring": focus_ring,
		"diorama_root": diorama_root,
		"diorama_anim": [],
		"mat_cream": mat_cream,
		"mat_wood": mat_wood,
		"mat_honey": mat_honey,
		"mat_berry": mat_berry,
		"mat_lamp_glow": mat_lamp_glow,
		"mat_leaf": mat_leaf,
		"mat_prop_sh": mat_prop_sh,
		"surface_accents": surface_accents,
		"topper_root": topper_root,
		"toppers": toppers,
		"windmill": windmill_blades
	}


func _pose_nav_world(stage) -> void:
	var t: float = float(stage.t)
	var motion: bool = bool(stage.motion)
	var areas_count: int = int(areas.size())
	var cur_sheet: int = clampi(int(sheet), 0, 9)
	var sug_z: int = floori(float(suggest) / 40.0)

	# 1. 远景双热气球轻柔漂浮（低动态静止）
	if stage.kit.has("balloons"):
		var balloons: Array = stage.kit["balloons"]
		for b_item in balloons:
			var bn: Node3D = b_item["node"]
			var bpos: Vector3 = b_item["base"]
			var ph: float = float(b_item["phase"])
			var by: float = sin(t * 1.10 + ph) * 6.0 if motion else 0.0
			bn.position = bpos + Vector3(0.0, by, 0.0)
			bn.rotation.z = sin(t * 0.8 + ph) * 0.05 if motion else 0.0

	# 左右延续步石桥始终保留翻页循环提示，并为所有步石紧贴石底输出双层暖橄榄落地影
	var show_left_ext: bool = true
	var show_right_ext: bool = true
	if stage.kit.has("bridge_left"):
		(stage.kit["bridge_left"] as Node3D).visible = show_left_ext
	if stage.kit.has("bridge_right"):
		(stage.kit["bridge_right"] as Node3D).visible = show_right_ext
	for key_pts in ["bridge_main_pts", "bridge_left_pts", "bridge_right_pts"]:
		if not stage.kit.has(key_pts):
			continue
		var spts: Array = stage.kit[key_pts]
		for item_v in spts:
			var item: Array = item_v
			var sx: float = float(item[0])
			var sy: float = float(item[1])
			var srx: float = float(item[2])
			var sry: float = float(item[3])
			stage.shadows.append([sx + 5.0, sy + 2.5, srx * 1.15, sry * 1.18, 0.22, true, 1])
			stage.shadows.append([sx + 1.0, sy, srx * 0.96, sry * 0.86, 0.34, true, 3])

	# 2. 翻页时原位刷新三座 3D 微缩小镇岛的材质、地貌置景、独有景片与建筑顶冠（零重建）
	if stage.kit.has("islands"):
		var islands: Array = stage.kit["islands"]
		var dirty: bool = int(stage.kit.get("nav_sheet", -1)) != cur_sheet
		if dirty:
			stage.kit["nav_sheet"] = cur_sheet
		for i in islands.size():
			var isl: Dictionary = islands[i]
			var pivot: Node3D = isl["pivot"]
			var z: int = cur_sheet * 3 + i
			var has_zone: bool = z >= 0 and z < areas_count
			pivot.visible = has_zone
			if not has_zone:
				continue
			if dirty:
				var c_tone: Color = tone(z)
				var c_acc: Color = accent(z)
				var biome: Array = _nav_biome(z)
				var surf: String = str(biome[0])
				var topper_style: int = _nav_world_topper_style(z)
				var pal: Dictionary = _nav_surface_palette(surf, c_tone)
				# 抑制过亮主题色与浅色地表在三点暖光下的惨白过曝，并拉开外台与岛心高台明暗阶差
				var arch_col: Color = _nav_world_tame_color(c_tone, 0.74, 1.14)
				var arch_lt: Color = _nav_world_tame_color(arch_col.lightened(0.14), 0.82, 1.06)
				var arch_dk: Color = arch_col.darkened(0.30)
				var acc_col: Color = _nav_world_tame_color(c_acc, 0.78, 1.10)
				var cap_raw: Color = pal["cap"] as Color
				var rim_raw: Color = pal["cap_rim"] as Color
				var cap_col: Color = _nav_world_tame_color(cap_raw, 0.67, 1.18)
				var rim_col: Color = _nav_world_tame_color(rim_raw, 0.75, 1.14)
				if surf == "snow":
					cap_col = _nav_world_tame_color(cap_raw.lerp(Color("#bdd8f2"), 0.42), 0.74, 1.08)
					rim_col = _nav_world_tame_color(rim_raw.lerp(Color("#d9ecff"), 0.28), 0.82, 1.04)
				elif rim_col.v - cap_col.v < 0.055:
					cap_col = cap_col.darkened(0.08)
				var cliff_t: Color = _nav_world_tame_color(pal["cliff_top"] as Color, 0.70, 1.12)
				var cliff_m: Color = _nav_world_tame_color(pal["cliff_mid"] as Color, 0.58, 1.12)
				var cliff_d: Color = _nav_world_tame_color(pal["cliff_deep"] as Color, 0.46, 1.10)
				var step_t: Color = _nav_world_tame_color(pal["step_top"] as Color, 0.74, 1.10)
				var step_s: Color = _nav_world_tame_color(pal["step_side"] as Color, 0.62, 1.10)
				var acc_a_col: Color = _nav_world_tame_color(pal["accent_a"] as Color, 0.72, 1.10)
				var acc_b_col: Color = _nav_world_tame_color(pal["accent_b"] as Color, 0.78, 1.08)
				_nav_set_mat_color(isl["m_tone"], arch_col)
				_nav_set_mat_color(isl["m_tone_light"], arch_lt)
				_nav_set_mat_color(isl["m_tone_deep"], arch_dk)
				_nav_set_mat_color(isl["m_acc"], acc_col)
				_nav_set_mat_color(isl["m_turf"], cap_col)
				_nav_set_mat_color(isl["m_turf_rim"], rim_col)
				_nav_set_mat_color(isl["m_cliff_top"], cliff_t)
				_nav_set_mat_color(isl["m_cliff_mid"], cliff_m)
				_nav_set_mat_color(isl["m_cliff_deep"], cliff_d)
				_nav_set_mat_color(isl["m_step_top"], step_t)
				_nav_set_mat_color(isl["m_step_side"], step_s)
				_nav_set_mat_color(isl["m_accent_a"], acc_a_col)
				_nav_set_mat_color(isl["m_accent_b"], acc_b_col)
				var m_sc: StandardMaterial3D = isl["m_scenery"]
				m_sc.albedo_texture = scenery(z)
				var acc_groups: Array = isl["surface_accents"]
				var acc_idx: int = _nav_surface_group_idx(surf)
				for a_i in acc_groups.size():
					(acc_groups[a_i] as Node3D).visible = a_i == acc_idx
				var toppers: Array = isl["toppers"]
				var style_idx: int = clampi(topper_style, 0, toppers.size() - 1)
				for s_i in toppers.size():
					(toppers[s_i] as Node3D).visible = s_i == style_idx

				# 按当前页 3 岛按需重建岛心专属 3D 精工主题大展品（零常驻 30 组，翻 10 页不残留）
				_refresh_world_island_diorama(stage, isl, z, i)

			var pressed: bool = str(g.pressed) == ("isle" + str(i))
			var is_sug: bool = z == sug_z
			var bob_amp: float = 2.6 if is_sug else 1.8
			var bob: float = sin(t * 1.85 + float(i) * 1.75) * bob_amp if (motion and not pressed) else 0.0
			var lift_y: float = -7.0 if (is_sug and not pressed) else 0.0
			var press_y: float = 5.0 if pressed else 0.0
			var r_isle: Rect2 = rect("isle" + str(i))
			var cx: float = r_isle.get_center().x if r_isle.size.x > 1.0 else float(isl["base_cx"])
			var cy: float = r_isle.get_center().y if r_isle.size.y > 1.0 else float(isl["base_cy"])
			var bz: float = float(isl["base_z"]) + (14.0 if is_sug else 0.0)
			pivot.position = stage.pos(cx, cy + lift_y + bob + press_y, bz)
			var target_scale: float = (1.11 if i == 1 else 1.09) if is_sug else float(isl["base_scale"])
			var sc_now: float = target_scale * (0.975 if pressed else 1.0)
			pivot.scale = Vector3.ONE * sc_now

			# 推荐浮岛点亮暖金立体底座光环并轻柔呼吸
			var focus_ring: Node3D = isl["focus_ring"]
			focus_ring.visible = is_sug
			if is_sug:
				var ring_p: float = (sin(t * 3.2) * 0.5 + 0.5) if motion else 0.65
				var ring_s: float = 1.0 + 0.032 * ring_p
				focus_ring.scale = Vector3(ring_s, 1.0, ring_s)

			if isl["windmill"] != null:
				var wm: Node3D = isl["windmill"]
				if wm.is_visible_in_tree():
					wm.rotation.z = -t * 1.15 if motion else 0.35

			# 驱动当前岛主题微缩展品的轻柔生机微动（低动态模式归零静止）
			_pose_world_diorama_anim(isl, t, motion)

			# 顺左上暖阳→右下斜投的三层扎实接地影（直接随真实 3D 缩放同步紧贴底座底沿）
			var sh_s: float = sc_now * (0.94 if pressed else (1.0 - bob * 0.012))
			var sh_y: float = cy + lift_y + 113.0 * sc_now
			var air_k: float = 1.05 if is_sug else 1.0
			stage.shadows.append([cx + 24.0 * sc_now, sh_y + 10.0, 146.0 * sh_s * air_k, 25.0 * sh_s * air_k, 0.27, true, 1])
			stage.shadows.append([cx + 7.0 * sc_now, sh_y + 3.5, 124.0 * sh_s, 18.5 * sh_s, 0.34, true, 2])
			stage.shadows.append([cx + 2.0 * sc_now, sh_y - 0.5, 98.0 * sh_s, 12.5 * sh_s, 0.45, true, 3])

	# 3. 爱心团子自然立足左下草坪（移除突兀底座与孤立小邮筒，由 stage.cast 原生输出与其余三页一致的三层柔和草地影）
	var on_sug_sheet: bool = floori(float(sug_z) / 3.0) == cur_sheet
	var slot_i: int = int(sug_z % 3) if on_sug_sheet else 0
	var left_min: float = minf(float(g.layout.safe.position.x) + 68.0, 144.0)
	var hx: float = clampf(124.0, left_min, 144.0)
	var hy: float = minf(572.0, 578.0 + minf(0.0, float(g.layout.foot_shift)) * 0.35)
	var h_yaw: float = 0.28 + (float(slot_i) * 0.03 if on_sug_sheet else 0.0)
	stage.cast("heart", hx, hy, 154.0, h_yaw)


# ==============================================================================
# 世界页三岛岛心立体微缩主展品（仅当前页 3 岛按需构建、自动合批，翻 10 页零残留）
# ==============================================================================


func _nav_world_ucyl(stage, parent: Node3D, at: Vector3, rx: float, h: float, mat: StandardMaterial3D, rz: float = -1.0) -> MeshInstance3D:
	var mesh: CylinderMesh = _nav_cyl_mesh(stage, "nav_world_ucyl", 1.0, 1.0, 1.0, 16)
	var m: MeshInstance3D = _nav_part(parent, mesh, at, mat)
	m.scale = Vector3(rx, h, rx if rz < 0.0 else rz)
	return m


func _nav_world_ucone(stage, parent: Node3D, at: Vector3, r: float, h: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh: CylinderMesh = _nav_cyl_mesh(stage, "nav_world_ucone", 0.05, 1.0, 1.0, 16)
	var m: MeshInstance3D = _nav_part(parent, mesh, at, mat)
	m.scale = Vector3(r, h, r)
	return m


func _nav_world_craft_mat(stage, hex: String, style: String = "wood_paint") -> StandardMaterial3D:
	# 复用 toys.gd 首帧预热的程序化微纹理材质（仅传入固定精简调色盘，零新增变体与内存泄漏）
	return stage.toys.craft_mat(Color(hex), style)


func _nav_world_toy_mat(stage, hex: String, style: String = "gummy") -> StandardMaterial3D:
	return stage.toys.toy_mat(Color(hex), style)


func _nav_world_hero_scale(toy_kind: String) -> float:
	# 依各岛 3D 主展品固有高宽微调主角尺度，使 30 座桌面微型乐园体量饱满均衡、绝不穿模
	match toy_kind:
		"chinese_pavilion", "sail_ship", "fairy_castle", "gift_balloon", "kitchen_island", "rocket_lab":
			return 1.36
		"cozy_bed", "moon_scope", "slide_ball", "art_palette", "music_piano", "tea_table", "open_book", "school_desk":
			return 1.48
		_:
			return 1.42


func _nav_world_add_anim(anim_list: Array, node: Node3D, kind: String, amp: float, speed: float, phase: float) -> void:
	anim_list.append({
		"node": node,
		"kind": kind,
		"base_pos": node.position,
		"base_rot": node.rotation,
		"amp": amp,
		"speed": speed,
		"phase": phase
	})


func _pose_world_diorama_anim(isl: Dictionary, t: float, motion: bool) -> void:
	if not isl.has("diorama_anim"):
		return
	var anim_list: Array = isl["diorama_anim"]
	for item_v in anim_list:
		var item: Dictionary = item_v
		var node: Node3D = item["node"]
		if not is_instance_valid(node):
			continue
		var base_p: Vector3 = item["base_pos"]
		var base_r: Vector3 = item["base_rot"]
		if not motion:
			node.position = base_p
			node.rotation = base_r
			continue
		var kind: String = str(item["kind"])
		var amp: float = float(item["amp"])
		var spd: float = float(item["speed"])
		var ph: float = float(item["phase"])
		var w: float = sin(t * spd + ph)
		match kind:
			"bob":
				node.position = base_p + Vector3(0.0, w * amp, 0.0)
			"sway":
				node.rotation = base_r + Vector3(0.0, 0.0, w * amp)
			"nod":
				node.rotation = base_r + Vector3(0.0, w * amp, w * amp * 0.35)
			"spin_z":
				node.rotation = base_r + Vector3(0.0, 0.0, t * spd + ph)
			"spin_y":
				node.rotation = base_r + Vector3(0.0, t * spd + ph, 0.0)


func _refresh_world_island_diorama(stage, isl: Dictionary, z: int, slot: int) -> void:
	var diorama_root: Node3D = isl["diorama_root"]
	var anim_list: Array = []
	isl["diorama_anim"] = anim_list
	# 先彻底释放旧页这 3 岛的微缩展品，保证翻 10 页零残留、内存中仅驻留当前页 3 组
	for old_ch in diorama_root.get_children():
		diorama_root.remove_child(old_ch)
		old_ch.queue_free()

	var ex_spec: Array = NAV_WORLD_EXHIBITS[z] if (z >= 0 and z < NAV_WORLD_EXHIBITS.size()) else [17, 1, "cottage"]
	var toy_kind: String = str(ex_spec[2])

	# 岛心 C 位：专属 3D 精工主题大展品主角（撤除喧宾夺主的 2D 绘本画架，聚焦三维实体微型乐园）
	_build_world_hero_toy(stage, diorama_root, isl, z, slot, toy_kind, anim_list)

	# 局部自动合批当前新建展品中的静态不透明零件，保持合批数与帧率稳定
	var local_moving: Dictionary = {diorama_root: true}
	for a_v in anim_list:
		var a_d: Dictionary = a_v
		var an: Node3D = a_d["node"]
		if is_instance_valid(an):
			local_moving[an] = true
	_nav_batch(diorama_root, local_moving)


func _build_world_hero_toy(
	stage, parent: Node3D, isl: Dictionary, z: int, slot: int, toy_kind: String, anim_list: Array
) -> void:
	var unit_quad: QuadMesh = _nav_quad_mesh(stage)
	var mat_prop_sh: StandardMaterial3D = isl["mat_prop_sh"]
	var m_tone: StandardMaterial3D = isl["m_tone"]
	var m_tone_light: StandardMaterial3D = isl["m_tone_light"]
	var m_glow: StandardMaterial3D = isl["mat_lamp_glow"]
	var m_wood: StandardMaterial3D = _nav_world_craft_mat(stage, "#b8713e", "wood_rich")
	var m_wood_lt: StandardMaterial3D = _nav_world_craft_mat(stage, "#d99e62", "wood_satin")
	var m_wood_dk: StandardMaterial3D = _nav_world_craft_mat(stage, "#7a4424", "wood_dark")
	var m_cream: StandardMaterial3D = _nav_world_toy_mat(stage, "#fff7e4", "paper")
	var m_gold: StandardMaterial3D = _nav_world_craft_mat(stage, "#f4c24e", "brass_rich")
	var m_coral: StandardMaterial3D = _nav_world_craft_mat(stage, "#f06254", "wood_paint")
	var m_pink: StandardMaterial3D = _nav_world_toy_mat(stage, "#f478a4", "gummy")
	var m_mint: StandardMaterial3D = _nav_world_craft_mat(stage, "#2ebba4", "wood_paint")
	var m_sky: StandardMaterial3D = _nav_world_craft_mat(stage, "#4caaf2", "wood_paint")
	var m_sunny: StandardMaterial3D = _nav_world_toy_mat(stage, "#ffd14f", "gummy")
	var m_leaf: StandardMaterial3D = _nav_world_craft_mat(stage, "#52bf6c", "moss")
	var m_jade: StandardMaterial3D = _nav_world_craft_mat(stage, "#289c8e", "wood_paint")
	var m_vermilion: StandardMaterial3D = _nav_world_craft_mat(stage, "#d8483c", "wood_paint")
	var m_cocoa: StandardMaterial3D = _nav_world_craft_mat(stage, "#4a2c20", "wood_dark")
	var m_stone: StandardMaterial3D = _nav_world_craft_mat(stage, "#e2dfd7", "stone")
	var m_plum: StandardMaterial3D = _nav_world_toy_mat(stage, "#d44678", "gummy")
	var m_lav: StandardMaterial3D = _nav_world_toy_mat(stage, "#9b7df2", "gummy")

	var toy_root: Node3D = stage.toys.group(parent, Vector3(3.0, 4.28, 12.0))
	var hero_sc: float = _nav_world_hero_scale(toy_kind)
	toy_root.scale = Vector3.ONE * hero_sc
	toy_root.rotation.y = -0.10 if slot == 0 else (-0.22 if slot == 2 else -0.16)
	# 双层台面接地影（稳稳高于高台顶面 y=4.3，补齐主展品脚下接触 AO 与顺光右下斜影）
	_nav_world_terrace_shadow(toy_root, unit_quad, mat_prop_sh, Vector3(9.5, 0.30, 5.0), Vector2(78.0, 48.0))
	_nav_world_terrace_shadow(toy_root, unit_quad, mat_prop_sh, Vector3(1.5, 0.36, 1.0), Vector2(68.0, 44.0))
	var ph: float = float(z) * 0.7 + float(slot) * 1.1

	match toy_kind:
		"cottage":
			# 0 心愿人家：童话爱心小邮屋（红瓦坡顶 + 实心山墙 + 奶油墙 + 爱心木门 + 暖光圆窗 + 炊烟烟囱）
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.0, 0.0), 29.0, 3.2, m_stone, 20.0)
			_nav_block(stage, toy_root, Vector3(0.0, 16.5, 0.0), Vector3(44.0, 29.0, 28.0), m_cream, 5.0)
			_nav_block(stage, toy_root, Vector3(0.0, 33.5, 0.0), Vector3(31.0, 7.5, 26.5), m_cream, 2.6)
			_nav_block(stage, toy_root, Vector3(0.0, 38.8, 0.0), Vector3(17.0, 6.2, 26.0), m_cream, 2.2)
			_nav_block(stage, toy_root, Vector3(0.0, 4.2, 0.0), Vector3(46.0, 5.0, 30.0), m_wood_lt, 2.2)
			var r_l: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-13.5, 38.0, 0.0), Vector3(32.0, 6.2, 34.0), m_coral, 2.8)
			r_l.rotation.z = 0.46
			var r_r: MeshInstance3D = _nav_block(stage, toy_root, Vector3(13.5, 38.0, 0.0), Vector3(32.0, 6.2, 34.0), m_coral, 2.8)
			r_r.rotation.z = -0.46
			_nav_block(stage, toy_root, Vector3(0.0, 44.6, 0.0), Vector3(8.0, 5.2, 35.0), m_gold, 2.4)
			for w_i in 5:
				var wx: float = (float(w_i) - 2.0) * 10.5
				var wy: float = 32.2 - absf(float(w_i) - 2.0) * 0.8
				_nav_oval(stage, toy_root, Vector3(wx, wy, 16.5), Vector3(4.2, 3.2, 3.0), m_cream if w_i % 2 == 1 else m_sunny)
			# 拱形爱心门 + 两侧暖光圆窗
			_nav_block(stage, toy_root, Vector3(0.0, 12.0, 13.8), Vector3(15.0, 19.0, 3.2), m_wood, 4.5)
			_nav_block(stage, toy_root, Vector3(0.0, 11.5, 15.0), Vector3(11.6, 16.0, 2.4), m_coral, 3.5)
			_nav_heart_3d(stage, toy_root, Vector3(0.0, 13.5, 16.6), 3.6, m_cream)
			_nav_oval(stage, toy_root, Vector3(4.0, 10.5, 16.5), Vector3(1.5, 1.5, 1.5), m_gold)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				_nav_oval(stage, toy_root, Vector3(sd * 14.5, 18.0, 14.0), Vector3(5.6, 5.6, 2.4), m_wood)
				_nav_oval(stage, toy_root, Vector3(sd * 14.5, 18.0, 15.0), Vector3(4.0, 4.0, 2.0), m_glow)
			# 烟囱 + 柔和轻浮小炊烟
			_nav_block(stage, toy_root, Vector3(14.5, 41.0, -5.0), Vector3(8.5, 13.0, 8.5), m_wood, 2.0)
			_nav_block(stage, toy_root, Vector3(14.5, 48.0, -5.0), Vector3(10.5, 3.2, 10.5), m_cream, 1.4)
			var puff_g: Node3D = stage.toys.group(toy_root, Vector3(15.5, 53.5, -4.0))
			_nav_oval(stage, puff_g, Vector3(0.0, 0.0, 0.0), Vector3(3.8, 3.2, 3.4), m_cream)
			_nav_oval(stage, puff_g, Vector3(4.2, 4.6, 0.5), Vector3(2.8, 2.4, 2.6), m_cream)
			_nav_world_add_anim(anim_list, puff_g, "bob", 1.8, 1.9, ph)
			_nav_oval(stage, toy_root, Vector3(-20.0, 4.5, 12.5), Vector3(5.8, 4.4, 5.0), m_leaf)
			_nav_flower_3d(stage, toy_root, Vector3(-19.5, 8.2, 16.2), 0.34, m_pink, m_sunny)

		"cozy_bed":
			# 1 暖暖小屋：圆地毯原木小床 + 蓬松珊瑚奶油被 + 软糖小熊玩偶
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 0.8, 1.0), 30.0, 2.6, m_cream, 22.0)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.4, 1.0), 25.0, 2.2, m_sunny, 18.0)
			# 四床脚 + 原木床厢 + 高床头板 + 低床尾板
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_nav_world_ucyl(stage, toy_root, Vector3(float(sx) * 21.0, 5.0, float(sz) * 11.0), 2.8, 10.5, m_wood_dk)
			_nav_block(stage, toy_root, Vector3(0.0, 11.0, 0.0), Vector3(48.0, 9.0, 26.0), m_wood, 3.2)
			_nav_block(stage, toy_root, Vector3(-22.0, 20.5, 0.0), Vector3(7.0, 24.0, 28.0), m_wood, 3.2)
			_nav_block(stage, toy_root, Vector3(22.0, 15.0, 0.0), Vector3(6.5, 14.0, 28.0), m_wood, 2.8)
			for sz in [-1.0, 1.0]:
				_nav_oval(stage, toy_root, Vector3(-22.0, 33.5, float(sz) * 11.5), Vector3(3.4, 3.4, 3.4), m_gold)
				_nav_oval(stage, toy_root, Vector3(22.0, 23.0, float(sz) * 11.5), Vector3(2.8, 2.8, 2.8), m_gold)
			# 软白床垫 + 珊瑚粉蓬松被子 + 奶油翻边 + 鼓鼓小枕头
			_nav_block(stage, toy_root, Vector3(0.0, 17.2, 0.0), Vector3(40.0, 6.2, 23.0), m_cream, 2.8)
			_nav_block(stage, toy_root, Vector3(6.5, 21.2, 0.4), Vector3(28.5, 8.2, 24.5), m_coral, 3.8)
			_nav_block(stage, toy_root, Vector3(-6.2, 21.6, 0.6), Vector3(7.2, 8.6, 25.0), m_cream, 3.2)
			_nav_block(stage, toy_root, Vector3(7.5, 25.5, 0.4), Vector3(24.0, 1.8, 18.0), m_sunny, 0.8)
			var pil: MeshInstance3D = _nav_oval(stage, toy_root, Vector3(-13.5, 23.2, -1.0), Vector3(6.5, 4.5, 9.5), m_cream)
			pil.rotation.z = 0.24
			# 床头坐着圆润焦糖小熊（双圆耳、奶油口鼻、黑豆眼、小爪）
			var bear_g: Node3D = stage.toys.group(toy_root, Vector3(-9.5, 28.5, 3.5))
			_nav_oval(stage, bear_g, Vector3(0.0, 0.0, 0.0), Vector3(6.5, 6.0, 5.6), m_wood_lt)
			_nav_oval(stage, bear_g, Vector3(0.0, -0.5, 4.6), Vector3(3.8, 3.4, 1.8), m_cream)
			_nav_oval(stage, bear_g, Vector3(-6.0, 1.2, 3.2), Vector3(2.8, 2.4, 2.4), m_wood_lt)
			_nav_oval(stage, bear_g, Vector3(6.0, 1.2, 3.2), Vector3(2.8, 2.4, 2.4), m_wood_lt)
			var bear_head: Node3D = stage.toys.group(bear_g, Vector3(0.0, 8.8, 0.8))
			_nav_oval(stage, bear_head, Vector3.ZERO, Vector3(6.2, 5.6, 5.4), m_wood_lt)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				_nav_oval(stage, bear_head, Vector3(sd * 4.8, 4.8, 0.0), Vector3(2.6, 2.6, 2.2), m_wood)
				_nav_oval(stage, bear_head, Vector3(sd * 2.1, 1.0, 4.9), Vector3(0.95, 1.05, 0.8), m_cocoa)
				_nav_oval(stage, bear_head, Vector3(sd * 3.8, -0.6, 4.4), Vector3(1.3, 0.9, 0.8), m_pink)
			_nav_oval(stage, bear_head, Vector3(0.0, -1.2, 4.8), Vector3(2.6, 1.9, 1.8), m_cream)
			_nav_oval(stage, bear_head, Vector3(0.0, -0.4, 6.2), Vector3(1.0, 0.8, 0.8), m_cocoa)
			_nav_world_add_anim(anim_list, bear_head, "nod", 0.14, 1.8, ph)

		"kitchen_island":
			# 2 彩虹厨房：奶油彩虹三抽灶台 + 亮珊瑚双耳热气炖锅 + 奶油草莓小蛋糕
			_nav_block(stage, toy_root, Vector3(0.0, 2.0, 0.0), Vector3(49.0, 5.2, 25.0), m_wood_dk, 2.2)
			_nav_block(stage, toy_root, Vector3(0.0, 14.5, 0.0), Vector3(52.0, 22.0, 27.0), m_cream, 4.0)
			# 正面彩虹三色抽屉与拉丝金圆拉手
			var d_mats: Array = [m_coral, m_sunny, m_mint]
			for di in 3:
				var dx: float = (float(di) - 1.0) * 15.8
				var dm: StandardMaterial3D = d_mats[di]
				_nav_block(stage, toy_root, Vector3(dx, 14.5, 13.5), Vector3(13.6, 15.0, 2.4), dm, 2.4)
				_nav_oval(stage, toy_root, Vector3(dx, 15.5, 15.2), Vector3(2.2, 2.2, 1.8), m_gold)
			_nav_block(stage, toy_root, Vector3(0.0, 26.8, 0.5), Vector3(56.0, 5.0, 31.0), m_wood_lt, 2.4)
			# 左侧：双耳珊瑚珐琅炖锅 + 锅盖金钮 + 三颗轻浮乳白热气球
			_nav_world_ucyl(stage, toy_root, Vector3(-11.5, 35.5, 0.5), 11.2, 12.5, m_coral)
			_nav_world_ucyl(stage, toy_root, Vector3(-11.5, 42.0, 0.5), 11.8, 2.2, m_gold)
			_nav_oval(stage, toy_root, Vector3(-11.5, 43.2, 0.5), Vector3(11.0, 4.6, 11.0), m_coral)
			_nav_oval(stage, toy_root, Vector3(-11.5, 48.2, 0.5), Vector3(2.8, 2.4, 2.8), m_gold)
			for sx in [-1.0, 1.0]:
				var ear: MeshInstance3D = _nav_part(toy_root, _nav_torus_mesh(stage, "nav_wk_ear", 2.0, 4.2, 12, 8), Vector3(-11.5 + float(sx) * 12.5, 37.5, 0.5), m_gold)
				ear.rotation.x = PI * 0.5
			var steam_g: Node3D = stage.toys.group(toy_root, Vector3(-11.5, 53.5, 0.5))
			_nav_oval(stage, steam_g, Vector3(-3.0, 0.0, 0.0), Vector3(3.4, 3.0, 3.0), m_cream)
			_nav_oval(stage, steam_g, Vector3(2.8, 4.0, 1.0), Vector3(4.2, 3.6, 3.6), m_cream)
			_nav_oval(stage, steam_g, Vector3(-1.0, 8.2, 0.0), Vector3(2.8, 2.5, 2.5), m_cream)
			_nav_world_add_anim(anim_list, steam_g, "bob", 2.2, 2.2, ph)
			# 右侧：小托盘上的三层奶油草莓小蛋糕
			_nav_world_ucyl(stage, toy_root, Vector3(14.0, 30.2, 2.0), 10.5, 2.0, m_cream)
			_nav_world_ucyl(stage, toy_root, Vector3(14.0, 34.8, 2.0), 8.0, 7.6, m_cream)
			_nav_world_ucyl(stage, toy_root, Vector3(14.0, 35.0, 2.0), 8.2, 2.2, m_pink)
			_nav_oval(stage, toy_root, Vector3(14.0, 39.2, 2.0), Vector3(8.2, 2.6, 8.2), m_pink)
			_nav_oval(stage, toy_root, Vector3(14.0, 43.2, 2.0), Vector3(3.2, 3.8, 3.2), m_coral)
			_nav_oval(stage, toy_root, Vector3(14.0, 46.6, 2.0), Vector3(2.4, 1.2, 2.4), m_leaf)

		"chinese_pavilion":
			# 27 中华小院：双阶青石基 + 四朱红柱 + 双层翠绿飞檐攒尖顶 + 双红灯笼 + 石桌青瓷茶壶
			_nav_cyl(stage, toy_root, Vector3(0.0, 1.6, 0.0), 30.0, 32.0, 4.6, m_stone, "nav_wcp_b1", 8)
			_nav_cyl(stage, toy_root, Vector3(0.0, 5.2, 0.0), 26.0, 27.5, 3.8, m_cream, "nav_wcp_b2", 8)
			_nav_block(stage, toy_root, Vector3(0.0, 2.6, 23.0), Vector3(14.0, 4.4, 8.0), m_cream, 1.6)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var px: float = float(sx) * 16.5
					var pz: float = float(sz) * 10.5
					_nav_world_ucyl(stage, toy_root, Vector3(px, 8.4, pz), 3.8, 3.2, m_stone)
					_nav_world_ucyl(stage, toy_root, Vector3(px, 23.5, pz), 2.5, 30.0, m_vermilion)
			# 亭内石桌 + 温润青瓷茶壶 + 双石凳
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 10.5, 1.5), 4.2, 7.5, m_stone)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 15.2, 1.5), 9.5, 2.6, m_cream)
			_nav_oval(stage, toy_root, Vector3(0.0, 19.2, 1.5), Vector3(4.5, 3.8, 4.5), m_jade)
			_nav_oval(stage, toy_root, Vector3(0.0, 23.0, 1.5), Vector3(1.8, 1.4, 1.8), m_gold)
			_nav_oval(stage, toy_root, Vector3(4.8, 20.0, 1.5), Vector3(2.4, 1.2, 1.2), m_jade, 0.5)
			for sx in [-1.0, 1.0]:
				_nav_world_ucyl(stage, toy_root, Vector3(float(sx) * 12.0, 10.0, 4.5), 3.6, 5.6, m_stone)
			# 顶部红横梁 + 双层翠青八角攒尖飞檐顶 + 金宝顶
			_nav_block(stage, toy_root, Vector3(0.0, 38.0, 0.0), Vector3(38.0, 4.0, 25.0), m_vermilion, 1.6)
			_nav_cyl(stage, toy_root, Vector3(0.0, 44.5, 0.0), 15.5, 32.5, 10.5, m_jade, "nav_wcp_r1", 8)
			_nav_cyl(stage, toy_root, Vector3(0.0, 49.5, 0.0), 14.0, 15.0, 4.2, m_cream, "nav_wcp_mid", 8)
			_nav_cyl(stage, toy_root, Vector3(0.0, 56.5, 0.0), 2.0, 21.5, 12.5, m_jade, "nav_wcp_r2", 8)
			_nav_oval(stage, toy_root, Vector3(0.0, 64.2, 0.0), Vector3(3.6, 4.8, 3.6), m_gold)
			# 双檐下垂挂发光红灯笼（中腰环绕暖光透亮，柔和轻摆）
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				var lan_g: Node3D = stage.toys.group(toy_root, Vector3(sd * 23.5, 39.0, 9.5))
				_nav_world_ucyl(stage, lan_g, Vector3(0.0, -2.0, 0.0), 0.9, 4.0, m_gold)
				_nav_oval(stage, lan_g, Vector3(0.0, -7.2, 0.0), Vector3(4.4, 5.4, 4.4), m_vermilion)
				_nav_oval(stage, lan_g, Vector3(0.0, -7.2, 0.0), Vector3(4.65, 2.4, 4.65), m_glow)
				_nav_world_ucyl(stage, lan_g, Vector3(0.0, -3.0, 0.0), 3.0, 1.6, m_gold)
				_nav_world_ucyl(stage, lan_g, Vector3(0.0, -11.5, 0.0), 2.8, 1.6, m_gold)
				_nav_world_ucyl(stage, lan_g, Vector3(0.0, -14.2, 0.0), 1.0, 4.2, m_gold)
				_nav_world_add_anim(anim_list, lan_g, "sway", 0.11, 2.0, ph + sd * 0.9)

		"star_stage":
			# 28 星光舞台：双层梅红金边表演圆台 + 奶油三角小钢琴 + 星光金色大奖杯 + 暖光脚灯
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 2.8, 0.0), 31.0, 6.8, m_plum, 22.0)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 6.2, 0.0), 31.6, 1.8, m_gold, 22.4)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 8.8, -1.0), 25.0, 5.4, m_pink, 18.0)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 11.6, -1.0), 25.4, 1.6, m_cream, 18.4)
			for fx in [-15.0, 0.0, 15.0]:
				var fxf: float = float(fx)
				_nav_oval(stage, toy_root, Vector3(fxf, 7.6, 21.5 - absf(fxf) * 0.16), Vector3(2.8, 3.0, 2.8), m_glow)
			# 左侧：优雅奶油粉金小三角钢琴（三金腿 + 黑白琴键 + 45° 支起粉红琴盖）
			var piano_g: Node3D = stage.toys.group(toy_root, Vector3(-8.0, 12.2, -1.5))
			for lx in [[-9.0, 6.0], [9.0, 6.0], [0.0, -8.5]]:
				var lp: Array = lx
				_nav_world_ucyl(stage, piano_g, Vector3(float(lp[0]), 4.5, float(lp[1])), 1.6, 9.5, m_gold)
			_nav_block(stage, piano_g, Vector3(0.0, 11.0, 0.0), Vector3(22.0, 6.5, 19.0), m_cream, 3.0)
			_nav_block(stage, piano_g, Vector3(0.0, 10.2, 10.2), Vector3(20.0, 3.2, 5.2), m_cream, 1.2)
			for ki in 5:
				var kx: float = (float(ki) - 2.0) * 3.4
				_nav_block(stage, piano_g, Vector3(kx, 11.8, 10.5), Vector3(1.6, 1.6, 3.2), m_cocoa, 0.5)
			var lid: MeshInstance3D = _nav_block(stage, piano_g, Vector3(0.0, 20.0, -3.5), Vector3(21.0, 2.4, 18.0), m_pink, 1.2)
			lid.rotation.x = 0.62
			var prop_stick: MeshInstance3D = _nav_world_ucyl(stage, piano_g, Vector3(7.5, 17.5, 2.5), 0.8, 10.5, m_gold)
			prop_stick.rotation.x = -0.25
			# 右侧：星光金色大奖杯 + 顶悬闪耀立体五角金星
			_nav_block(stage, toy_root, Vector3(15.5, 14.5, 4.0), Vector3(12.0, 5.2, 11.0), m_wood_dk, 2.0)
			_nav_world_ucyl(stage, toy_root, Vector3(15.5, 19.5, 4.0), 2.4, 6.5, m_gold)
			_nav_cyl(stage, toy_root, Vector3(15.5, 28.5, 4.0), 8.2, 4.2, 13.0, m_gold, "nav_wst_cup", 16)
			for sx in [-1.0, 1.0]:
				var h_ring: MeshInstance3D = _nav_part(toy_root, _nav_torus_mesh(stage, "nav_wst_hdl", 2.0, 4.2, 12, 8), Vector3(15.5 + float(sx) * 7.8, 29.0, 4.0), m_gold)
				h_ring.rotation.x = PI * 0.5
			var cup_star: Node3D = _nav_star_3d(stage, toy_root, Vector3(15.5, 42.0, 4.0), 0.64, m_sunny)
			_nav_world_add_anim(anim_list, cup_star, "spin_y", 0.0, 1.2, ph)
			# 舞台后侧一对精致星光立柱灯（简洁收框不挡星空背景，绝无封闭圆环穿台）
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				_nav_world_ucyl(stage, toy_root, Vector3(sd * 21.5, 29.0, -9.5), 1.5, 34.0, m_gold)
				_nav_oval(stage, toy_root, Vector3(sd * 21.5, 48.0, -9.5), Vector3(3.8, 4.2, 3.8), m_glow)
				_nav_star_3d(stage, toy_root, Vector3(sd * 21.5, 54.5, -9.5), 0.34, m_sunny)

		"sail_ship":
			# 29 心愿远航：木船坞托架上的实木双帆大帆船 + 黄铜航海大船舵
			_nav_world_ucyl(stage, toy_root, Vector3(-2.0, 1.2, -1.0), 27.0, 2.8, m_sky, 17.0)
			for sx in [-1.0, 1.0]:
				_nav_block(stage, toy_root, Vector3(-2.0 + float(sx) * 12.0, 4.2, -1.0), Vector3(5.5, 7.2, 18.0), m_wood_dk, 1.8)
			# 饱满圆润实木船体 + 奶油船舷 + 抬高船尾楼 + 三枚金舷窗
			_nav_oval(stage, toy_root, Vector3(-2.0, 13.5, -1.0), Vector3(26.5, 10.2, 12.5), m_wood)
			_nav_block(stage, toy_root, Vector3(-2.0, 19.8, -1.0), Vector3(45.0, 4.2, 20.0), m_cream, 2.0)
			_nav_block(stage, toy_root, Vector3(-16.5, 24.5, -1.0), Vector3(15.5, 8.2, 18.5), m_wood_lt, 2.6)
			var bow: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(22.0, 22.5, -1.0), 1.5, 12.5, m_wood_dk)
			bow.rotation.z = -1.10
			for wi in [-1, 0, 1]:
				_nav_oval(stage, toy_root, Vector3(-2.0 + float(wi) * 11.0, 14.5, 10.5), Vector3(2.8, 2.8, 1.6), m_gold)
				_nav_oval(stage, toy_root, Vector3(-2.0 + float(wi) * 11.0, 14.5, 11.4), Vector3(1.8, 1.8, 1.2), m_sky)
			# 船侧迷你红白救生圈
			var side_buoy: MeshInstance3D = _nav_part(toy_root, _nav_torus_mesh(stage, "nav_wss_buoy", 2.4, 4.8, 14, 8), Vector3(-16.5, 24.5, 9.2), m_coral)
			side_buoy.rotation.x = PI * 0.5
			# 主桅杆 + 双鼓风船帆 + 桅顶红旗金星
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 41.5, -1.0), 1.9, 43.0, m_wood_dk)
			var sail_g: Node3D = stage.toys.group(toy_root, Vector3(0.0, 40.0, -1.0))
			var main_sail: MeshInstance3D = _nav_oval(stage, sail_g, Vector3(2.5, 2.0, 3.0), Vector3(13.5, 16.0, 3.8), m_cream)
			main_sail.rotation.y = 0.22
			var stripe_s: MeshInstance3D = _nav_oval(stage, sail_g, Vector3(2.5, 2.0, 3.2), Vector3(12.8, 4.2, 4.2), m_sky)
			stripe_s.rotation.y = 0.22
			var front_sail: MeshInstance3D = _nav_oval(stage, sail_g, Vector3(15.5, -2.5, 1.8), Vector3(7.5, 11.5, 2.8), m_coral)
			front_sail.rotation.z = 0.28
			_nav_block(stage, sail_g, Vector3(6.5, 20.5, 0.0), Vector3(12.5, 5.2, 2.0), m_coral, 1.5)
			_nav_oval(stage, sail_g, Vector3(0.0, 24.0, 0.0), Vector3(2.8, 2.8, 2.8), m_gold)
			_nav_world_add_anim(anim_list, sail_g, "sway", 0.055, 1.9, ph)
			# 前右甲板：独立黄铜大船舵（带 6 根舵把，缓缓轻转）
			_nav_world_ucyl(stage, toy_root, Vector3(21.0, 7.0, 12.5), 3.2, 14.5, m_wood_dk)
			var helm_g: Node3D = stage.toys.group(toy_root, Vector3(21.0, 15.0, 14.8))
			var helm_ring: MeshInstance3D = _nav_part(helm_g, _nav_torus_mesh(stage, "nav_wss_helm", 5.8, 8.2, 16, 8), Vector3.ZERO, m_wood)
			helm_ring.rotation.x = PI * 0.5
			_nav_oval(stage, helm_g, Vector3.ZERO, Vector3(3.2, 3.2, 2.8), m_gold)
			for hi in 6:
				var ha: float = float(hi) * PI / 3.0
				var spoke: MeshInstance3D = _nav_world_ucyl(stage, helm_g, Vector3(cos(ha) * 5.8, sin(ha) * 5.8, 0.0), 1.0, 11.6, m_gold)
				spoke.rotation.z = ha - PI * 0.5
			_nav_world_add_anim(anim_list, helm_g, "spin_z", 0.0, 0.55, ph)

		"toy_blocks":
			# 3 玩具工坊：彩虹积木城堡塔 + 迷你滚轮小汽车
			_nav_block(stage, toy_root, Vector3(-8.0, 8.5, -2.0), Vector3(32.0, 17.0, 20.0), m_sunny, 3.2)
			_nav_block(stage, toy_root, Vector3(-8.0, 6.0, 7.5), Vector3(11.0, 12.0, 3.0), m_cocoa, 3.5)
			_nav_block(stage, toy_root, Vector3(-16.0, 26.0, -2.0), Vector3(13.0, 18.0, 15.0), m_mint, 3.0)
			_nav_block(stage, toy_root, Vector3(0.0, 23.0, -2.0), Vector3(14.0, 12.0, 15.0), m_coral, 3.0)
			_nav_world_ucone(stage, toy_root, Vector3(-16.0, 42.5, -2.0), 9.0, 15.5, m_coral)
			_nav_world_ucone(stage, toy_root, Vector3(0.0, 35.5, -2.0), 8.5, 13.0, m_sky)
			_nav_oval(stage, toy_root, Vector3(-16.0, 51.0, -2.0), Vector3(2.8, 2.8, 2.8), m_gold)
			# 前右红蓝小积木车
			_nav_block(stage, toy_root, Vector3(14.0, 8.5, 11.0), Vector3(22.0, 8.5, 13.0), m_sky, 3.2)
			_nav_block(stage, toy_root, Vector3(12.5, 15.0, 11.0), Vector3(12.0, 7.0, 11.0), m_cream, 2.8)
			for sx in [-1.0, 1.0]:
				var w_c: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(14.0 + float(sx) * 7.2, 4.0, 17.5), 4.0, 3.0, m_cocoa)
				w_c.rotation.x = PI * 0.5
				var w_h: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(14.0 + float(sx) * 7.2, 4.0, 19.0), 2.0, 1.4, m_sunny)
				w_h.rotation.x = PI * 0.5

		"farm_barn", "autumn_harvest":
			# 4 动物农场（红谷仓+金草垛） / 12 秋天田野（暖橘谷仓+大丰收南瓜）
			var is_aut: bool = toy_kind == "autumn_harvest"
			var wall_m: StandardMaterial3D = m_wood_lt if is_aut else m_coral
			var roof_m: StandardMaterial3D = m_coral if is_aut else m_wood_dk
			_nav_block(stage, toy_root, Vector3(-4.0, 15.0, -3.0), Vector3(40.0, 28.0, 24.0), wall_m, 3.5)
			_nav_block(stage, toy_root, Vector3(-4.0, 31.2, -3.0), Vector3(27.0, 6.6, 22.8), wall_m, 2.2)
			_nav_block(stage, toy_root, Vector3(-4.0, 36.2, -3.0), Vector3(14.5, 5.4, 22.2), wall_m, 2.0)
			var r1: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-15.5, 35.0, -3.0), Vector3(27.0, 5.5, 29.0), roof_m, 2.4)
			r1.rotation.z = 0.48
			var r2: MeshInstance3D = _nav_block(stage, toy_root, Vector3(7.5, 35.0, -3.0), Vector3(27.0, 5.5, 29.0), roof_m, 2.4)
			r2.rotation.z = -0.48
			_nav_block(stage, toy_root, Vector3(-4.0, 11.5, 9.5), Vector3(18.0, 20.0, 2.5), m_cream, 2.0)
			_nav_block(stage, toy_root, Vector3(-4.0, 11.5, 10.6), Vector3(14.5, 16.5, 2.0), wall_m, 1.5)
			var bx1: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-4.0, 11.5, 11.6), Vector3(17.0, 2.2, 1.6), m_cream, 0.8)
			bx1.rotation.z = 0.78
			var bx2: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-4.0, 11.5, 11.6), Vector3(17.0, 2.2, 1.6), m_cream, 0.8)
			bx2.rotation.z = -0.78
			if is_aut:
				# 秋日大南瓜与圆捆麦垛
				for pi in [-1, 0, 1]:
					_nav_oval(stage, toy_root, Vector3(18.0 + float(pi) * 3.8, 9.0, 11.5), Vector3(6.8, 9.0, 8.2), m_coral if pi == 0 else m_sunny)
				_nav_world_ucyl(stage, toy_root, Vector3(18.0, 18.8, 11.5), 1.8, 4.5, m_leaf)
			else:
				# 农场圆捆金干草垛
				var hay1: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(19.0, 7.5, 10.5), 7.5, 13.0, m_sunny)
				hay1.rotation.x = PI * 0.5
				var hay2: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(14.0, 16.5, 9.5), 6.2, 11.5, m_gold)
				hay2.rotation.x = PI * 0.5

		"mushroom_hut":
			# 5 森林乐园：童话大红白点蘑菇小屋 + 小松树
			_nav_world_ucyl(stage, toy_root, Vector3(-4.0, 14.0, 0.0), 16.5, 28.0, m_cream)
			_nav_oval(stage, toy_root, Vector3(-4.0, 32.0, 0.0), Vector3(26.5, 16.5, 23.5), m_coral)
			for sp in [[-14.0, 36.0, 15.0, 4.2], [6.0, 39.0, 14.5, 4.8], [-2.0, 44.5, 11.0, 3.8], [14.0, 31.0, 14.0, 3.4]]:
				var sd: Array = sp
				_nav_oval(stage, toy_root, Vector3(float(sd[0]), float(sd[1]), float(sd[2])), Vector3(float(sd[3]), float(sd[3]) * 0.85, 2.8), m_cream)
			_nav_block(stage, toy_root, Vector3(-4.0, 9.5, 15.5), Vector3(11.0, 16.0, 3.2), m_wood, 4.2)
			_nav_oval(stage, toy_root, Vector3(-13.5, 16.5, 13.5), Vector3(4.0, 4.0, 2.2), m_glow)
			# 旁立迷你小松树
			_nav_world_ucyl(stage, toy_root, Vector3(22.0, 6.0, 7.0), 2.8, 12.0, m_wood_dk)
			_nav_world_ucone(stage, toy_root, Vector3(22.0, 17.5, 7.0), 10.5, 15.0, m_leaf)
			_nav_world_ucone(stage, toy_root, Vector3(22.0, 27.0, 7.0), 7.8, 12.5, m_mint)

		"moon_scope":
			# 6 月亮山谷：天文望远镜 + 发光金弯月与小星
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.5, 0.0), 28.0, 3.5, m_lav, 19.0)
			# 三脚架 + 天文望远镜斜筒
			for lx in [[-15.0, 6.0, 0.28], [-1.0, 6.0, -0.28], [-8.0, -7.0, 0.0]]:
				var ld: Array = lx
				var tleg: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(float(ld[0]), 12.0, float(ld[1])), 1.6, 25.0, m_wood)
				tleg.rotation.z = float(ld[2])
			var scope: Node3D = stage.toys.group(toy_root, Vector3(-8.0, 25.5, 1.5))
			scope.rotation.z = 0.42
			_nav_cyl(stage, scope, Vector3(0.0, 0.0, 0.0), 5.6, 3.8, 28.0, m_sky, "nav_wms_tube", 14).rotation.z = -PI * 0.5
			_nav_world_ucyl(stage, scope, Vector3(13.5, 0.0, 0.0), 6.2, 3.2, m_gold).rotation.z = -PI * 0.5
			_nav_world_ucyl(stage, scope, Vector3(-13.5, 0.0, 0.0), 4.2, 3.0, m_gold).rotation.z = -PI * 0.5
			# 右侧发光立柱弯月灯
			_nav_world_ucyl(stage, toy_root, Vector3(16.0, 14.0, -3.0), 2.2, 26.0, m_gold)
			var moon_g: Node3D = stage.toys.group(toy_root, Vector3(16.0, 34.0, -2.0))
			var m_ring: MeshInstance3D = _nav_part(moon_g, _nav_torus_mesh(stage, "nav_wms_moon", 7.0, 11.8, 18, 8), Vector3.ZERO, m_glow)
			m_ring.rotation.x = PI * 0.5
			_nav_star_3d(stage, moon_g, Vector3(2.0, 1.0, 2.0), 0.42, m_sunny)
			_nav_world_add_anim(anim_list, moon_g, "bob", 1.8, 1.8, ph)

		"fruit_cart", "flower_cart":
			# 7 果香花园（水果小花车） / 10 春日花市（鲜花条纹遮阳花车）
			var is_fl: bool = toy_kind == "flower_cart"
			_nav_block(stage, toy_root, Vector3(0.0, 13.0, 0.0), Vector3(42.0, 15.0, 22.0), m_wood_lt, 3.2)
			_nav_block(stage, toy_root, Vector3(0.0, 20.5, 0.0), Vector3(44.0, 3.2, 24.0), m_cream, 1.5)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				var wh: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(sd * 14.0, 5.8, 11.5), 6.2, 3.0, m_wood_dk)
				wh.rotation.x = PI * 0.5
				_nav_oval(stage, toy_root, Vector3(sd * 14.0, 5.8, 13.2), Vector3(2.5, 2.5, 1.5), m_gold)
				_nav_world_ucyl(stage, toy_root, Vector3(sd * 19.0, 34.0, -8.0), 1.8, 28.0, m_wood)
			# 顶篷波浪遮阳棚
			_nav_block(stage, toy_root, Vector3(0.0, 48.0, 0.0), Vector3(46.0, 4.8, 24.0), m_pink if is_fl else m_coral, 2.4)
			for si in 5:
				var sx2: float = (float(si) - 2.0) * 9.0
				_nav_oval(stage, toy_root, Vector3(sx2, 44.5, 11.5), Vector3(4.6, 3.6, 3.0), m_cream if si % 2 == 1 else (m_mint if is_fl else m_sunny))
			if is_fl:
				# 陶瓷大花瓶盛开三朵鲜花
				for fi in [-1, 0, 1]:
					var fx: float = float(fi) * 12.0
					_nav_world_ucyl(stage, toy_root, Vector3(fx, 25.5, 2.0), 4.6, 8.0, m_cream if fi == 0 else m_sky)
					_nav_flower_3d(stage, toy_root, Vector3(fx, 33.0, 3.5), 0.52 if fi == 0 else 0.44, m_pink if fi == 0 else (m_sunny if fi < 0 else m_lav), m_gold)
			else:
				# 满满果堆（鲜红大草莓、甜橙、西瓜）
				_nav_oval(stage, toy_root, Vector3(-11.0, 26.5, 2.0), Vector3(6.8, 7.6, 6.5), m_coral)
				_nav_oval(stage, toy_root, Vector3(-11.0, 33.8, 2.0), Vector3(3.4, 1.6, 3.4), m_leaf)
				_nav_oval(stage, toy_root, Vector3(2.0, 26.0, 3.0), Vector3(6.8, 6.6, 6.8), m_sunny)
				_nav_oval(stage, toy_root, Vector3(13.5, 26.5, 1.5), Vector3(6.6, 7.0, 6.4), m_leaf)
				_nav_oval(stage, toy_root, Vector3(-4.0, 32.0, 0.0), Vector3(5.6, 5.6, 5.6), m_pink)

		"slide_ball":
			# 8 快乐操场：彩虹小滑梯 + 大彩色皮球
			for sz in [-1.0, 1.0]:
				_nav_world_ucyl(stage, toy_root, Vector3(-18.0, 19.8, float(sz) * 8.0), 2.2, 41.5, m_wood)
			_nav_block(stage, toy_root, Vector3(-18.0, 38.0, 0.0), Vector3(14.0, 4.0, 19.0), m_sunny, 1.8)
			for ry in [10.0, 19.0, 28.0]:
				_nav_block(stage, toy_root, Vector3(-23.0, float(ry), 0.0), Vector3(2.5, 2.5, 16.0), m_cream, 1.0)
			var chute: MeshInstance3D = _nav_block(stage, toy_root, Vector3(1.0, 20.5, 0.0), Vector3(44.0, 4.2, 16.0), m_coral, 2.0)
			chute.rotation.z = -0.68
			var rail_f: MeshInstance3D = _nav_block(stage, toy_root, Vector3(1.0, 23.0, 8.2), Vector3(44.0, 4.0, 2.4), m_sky, 1.2)
			rail_f.rotation.z = -0.68
			_nav_block(stage, toy_root, Vector3(19.0, 2.8, 0.0), Vector3(12.0, 5.6, 16.5), m_sunny, 2.2)
			# 前右大彩色皮球
			var ball_g: Node3D = stage.toys.group(toy_root, Vector3(21.5, 9.5, 13.5))
			_nav_oval(stage, ball_g, Vector3.ZERO, Vector3(9.8, 9.8, 9.8), m_cream)
			_nav_oval(stage, ball_g, Vector3(0.0, 0.0, 0.0), Vector3(10.1, 4.2, 10.1), m_sky)
			_nav_oval(stage, ball_g, Vector3(0.0, 0.0, 0.0), Vector3(4.2, 10.1, 10.1), m_sunny)
			_nav_world_add_anim(anim_list, ball_g, "sway", 0.14, 2.0, ph)

		"travel_car", "street_car":
			# 9 出门旅行（载箱红汽车） / 18 平安街道（红汽车 + 红绿信号灯柱）
			var is_st: bool = toy_kind == "street_car"
			var cx_car: float = -7.0 if is_st else 0.0
			_nav_block(stage, toy_root, Vector3(cx_car, 11.5, 2.0), Vector3(42.0, 11.5, 22.0), m_coral, 4.5)
			_nav_block(stage, toy_root, Vector3(cx_car - 2.0, 21.0, 2.0), Vector3(25.0, 11.0, 19.0), m_cream, 4.0)
			_nav_block(stage, toy_root, Vector3(cx_car - 2.0, 21.5, 11.5), Vector3(19.0, 7.2, 1.8), m_sky, 2.0)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				var cw: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(cx_car + sd * 13.0, 5.2, 12.8), 5.6, 3.4, m_cocoa)
				cw.rotation.x = PI * 0.5
				_nav_oval(stage, toy_root, Vector3(cx_car + sd * 13.0, 5.2, 14.8), Vector3(2.8, 2.8, 1.4), m_sunny)
			_nav_oval(stage, toy_root, Vector3(cx_car + 20.5, 11.5, 8.0), Vector3(2.6, 2.6, 2.6), m_glow)
			if is_st:
				# 右侧立体红绿信号灯柱（带稳重石墩底座）
				_nav_world_ucyl(stage, toy_root, Vector3(23.0, 1.8, -4.0), 5.2, 4.6, m_stone)
				_nav_world_ucyl(stage, toy_root, Vector3(23.0, 20.0, -4.0), 2.4, 40.0, m_cocoa)
				_nav_block(stage, toy_root, Vector3(23.0, 44.0, -3.5), Vector3(11.0, 23.0, 8.5), m_cocoa, 3.0)
				_nav_oval(stage, toy_root, Vector3(23.0, 50.5, 1.2), Vector3(3.0, 3.0, 2.0), m_coral)
				_nav_oval(stage, toy_root, Vector3(23.0, 44.0, 1.2), Vector3(3.0, 3.0, 2.0), m_glow)
				_nav_oval(stage, toy_root, Vector3(23.0, 37.5, 1.2), Vector3(3.0, 3.0, 2.0), m_leaf)
			else:
				# 车顶绑着奶油焦糖旅行箱
				_nav_block(stage, toy_root, Vector3(cx_car - 2.0, 29.8, 2.0), Vector3(17.0, 8.2, 13.0), m_sunny, 2.4)
				_nav_block(stage, toy_root, Vector3(cx_car - 2.0, 29.8, 2.0), Vector3(18.0, 2.2, 14.0), m_wood_dk, 0.8)

		"beach_umbrella":
			# 11 夏日海湾：斜立条纹大阳伞 + 旗帜小沙堡 + 彩球
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.2, 0.0), 29.0, 3.0, m_sunny, 20.0)
			var umb: Node3D = stage.toys.group(toy_root, Vector3(-8.0, 1.0, -2.0))
			umb.rotation.z = 0.14
			_nav_world_ucyl(stage, umb, Vector3(0.0, 23.0, 0.0), 2.0, 46.0, m_wood)
			_nav_world_ucone(stage, umb, Vector3(0.0, 46.0, 0.0), 26.0, 13.0, m_coral)
			for si in 4:
				var sa: float = float(si) * PI * 0.5
				_nav_oval(stage, umb, Vector3(cos(sa) * 14.0, 42.5, sin(sa) * 14.0), Vector3(6.5, 4.0, 6.5), m_cream)
			_nav_oval(stage, umb, Vector3(0.0, 53.5, 0.0), Vector3(3.2, 3.2, 3.2), m_gold)
			# 右前奶油小沙堡 + 红小旗
			_nav_block(stage, toy_root, Vector3(15.0, 8.5, 7.0), Vector3(20.0, 15.0, 16.0), m_wood_lt, 3.0)
			for sx in [-1.0, 1.0]:
				_nav_world_ucyl(stage, toy_root, Vector3(15.0 + float(sx) * 8.5, 16.0, 7.0), 4.2, 14.0, m_wood_lt)
				_nav_world_ucone(stage, toy_root, Vector3(15.0 + float(sx) * 8.5, 25.5, 7.0), 4.8, 7.0, m_sky)
			_nav_world_ucyl(stage, toy_root, Vector3(15.0, 22.0, 7.0), 0.9, 12.0, m_wood_dk)
			_nav_block(stage, toy_root, Vector3(19.0, 26.0, 7.0), Vector3(8.0, 4.5, 1.8), m_coral, 1.0)

		"snowman_house":
			# 13 冬雪小镇：胖嘟嘟红围巾尖帽大雪人 + 暖光雪灯
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.2, 0.0), 28.0, 3.2, m_cream, 20.0)
			_nav_oval(stage, toy_root, Vector3(-4.0, 14.0, 0.0), Vector3(16.0, 14.5, 14.5), m_cream)
			_nav_oval(stage, toy_root, Vector3(-4.0, 32.0, 0.0), Vector3(11.5, 10.5, 10.5), m_cream)
			var scarf: MeshInstance3D = _nav_part(toy_root, _nav_torus_mesh(stage, "nav_wsn_sc2", 7.2, 11.2, 16, 8), Vector3(-4.0, 24.5, 0.0), m_coral)
			scarf.rotation.x = 0.08
			_nav_world_ucone(stage, toy_root, Vector3(-4.0, 46.5, 0.0), 10.2, 13.5, m_coral)
			_nav_oval(stage, toy_root, Vector3(-4.0, 53.5, 0.0), Vector3(3.4, 3.4, 3.4), m_cream)
			var nose: MeshInstance3D = _nav_world_ucone(stage, toy_root, Vector3(-4.0, 31.8, 12.5), 2.2, 7.5, m_sunny)
			nose.rotation.x = PI * 0.5
			for sx in [-1.0, 1.0]:
				_nav_oval(stage, toy_root, Vector3(-4.0 + float(sx) * 4.2, 34.5, 9.8), Vector3(1.5, 1.5, 1.2), m_cocoa)
			for by in [11.0, 17.5]:
				_nav_oval(stage, toy_root, Vector3(-4.0, float(by), 14.2), Vector3(1.8, 1.8, 1.4), m_cocoa)
			_nav_world_ucyl(stage, toy_root, Vector3(20.0, 12.0, 5.0), 3.0, 24.0, m_wood)
			_nav_oval(stage, toy_root, Vector3(20.0, 27.5, 5.0), Vector3(5.6, 6.2, 5.6), m_glow)

		"art_palette":
			# 14 彩笔画室：木纹彩笔筒插 5 支彩色大蜡笔 + 倾斜圆调色盘
			_nav_world_ucyl(stage, toy_root, Vector3(-12.0, 12.5, 0.0), 12.5, 25.0, m_wood_lt)
			_nav_world_ucyl(stage, toy_root, Vector3(-12.0, 24.8, 0.0), 13.4, 2.8, m_cream)
			var pen_specs: Array = [[-17.0, 32.0, 0.22, m_coral], [-12.0, 35.0, 0.04, m_sunny], [-7.0, 33.0, -0.18, m_sky], [-14.0, 31.0, -0.10, m_mint], [-9.0, 31.5, 0.14, m_lav]]
			for ps_v in pen_specs:
				var ps: Array = ps_v
				var pm: StandardMaterial3D = ps[3]
				var pg: Node3D = stage.toys.group(toy_root, Vector3(float(ps[0]), float(ps[1]), 0.0))
				pg.rotation.z = float(ps[2])
				_nav_world_ucyl(stage, pg, Vector3.ZERO, 2.6, 17.0, pm)
				_nav_world_ucone(stage, pg, Vector3(0.0, 11.0, 0.0), 2.6, 5.5, m_cream)
			# 右前倾斜大调色盘（稳坐于原木托架之上，嵌 5 颗彩颜料珠，零悬空）
			_nav_block(stage, toy_root, Vector3(14.0, 4.5, 4.0), Vector3(13.0, 10.0, 9.0), m_wood, 2.2)
			var pal_g: Node3D = stage.toys.group(toy_root, Vector3(14.0, 12.2, 7.5))
			pal_g.rotation = Vector3(-0.35, -0.22, 0.15)
			_nav_oval(stage, pal_g, Vector3.ZERO, Vector3(16.0, 12.6, 2.4), m_cream)
			var d_cols: Array = [m_coral, m_sunny, m_leaf, m_sky, m_pink]
			for di in 5:
				var da: float = -0.6 + float(di) * 0.72
				var d_mat: StandardMaterial3D = d_cols[di]
				_nav_oval(stage, pal_g, Vector3(cos(da) * 9.5, sin(da) * 7.4, 2.6), Vector3(2.8, 2.8, 1.8), d_mat)

		"music_piano":
			# 15 音乐剧场：奶油三角小钢琴 + 鲜红节拍小红鼓
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.4, 0.0), 29.0, 3.2, m_cream, 20.0)
			for lx in [[-18.0, 5.0], [2.0, 5.0], [-8.0, -9.0]]:
				var lp: Array = lx
				_nav_world_ucyl(stage, toy_root, Vector3(float(lp[0]), 7.5, float(lp[1])), 1.8, 12.0, m_wood_dk)
			_nav_block(stage, toy_root, Vector3(-8.0, 16.5, -1.0), Vector3(24.0, 7.0, 20.0), m_cream, 3.0)
			_nav_block(stage, toy_root, Vector3(-8.0, 15.5, 9.5), Vector3(21.0, 3.2, 5.4), m_cream, 1.2)
			for ki in 5:
				_nav_block(stage, toy_root, Vector3(-8.0 + (float(ki) - 2.0) * 3.5, 17.2, 9.8), Vector3(1.6, 1.6, 3.2), m_cocoa, 0.5)
			var plid: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-8.0, 26.0, -4.5), Vector3(23.0, 2.5, 19.0), m_coral, 1.2)
			plid.rotation.x = 0.58
			# 右前小红鼓 + 交叉鼓槌
			_nav_world_ucyl(stage, toy_root, Vector3(17.0, 10.5, 9.0), 10.5, 14.5, m_coral)
			_nav_world_ucyl(stage, toy_root, Vector3(17.0, 18.0, 9.0), 11.2, 2.2, m_cream)
			_nav_world_ucyl(stage, toy_root, Vector3(17.0, 3.5, 9.0), 11.0, 2.2, m_gold)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				var st: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(17.0 + sd * 3.0, 21.0, 9.0), 0.9, 15.0, m_wood_lt)
				st.rotation.z = sd * 1.15

		"tea_table":
			# 16 礼貌茶会：奶油蕾丝圆茶桌 + 釉面小茶壶 + 双层甜蜜蛋糕点心架
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.4, 0.0), 14.0, 3.2, m_wood)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 10.5, 0.0), 4.2, 18.0, m_wood)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 20.5, 0.0), 25.0, 4.2, m_cream, 18.5)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 18.2, 0.0), 26.0, 2.2, m_pink, 19.0)
			# 小茶壶
			_nav_oval(stage, toy_root, Vector3(-9.5, 28.0, 2.0), Vector3(7.5, 6.2, 7.2), m_mint)
			_nav_oval(stage, toy_root, Vector3(-9.5, 34.2, 2.0), Vector3(2.4, 2.0, 2.4), m_gold)
			_nav_oval(stage, toy_root, Vector3(-2.0, 29.0, 2.0), Vector3(3.2, 1.5, 1.5), m_mint, 0.5)
			# 双层点心架
			_nav_world_ucyl(stage, toy_root, Vector3(10.0, 32.0, -1.0), 1.4, 19.0, m_gold)
			_nav_world_ucyl(stage, toy_root, Vector3(10.0, 27.5, -1.0), 9.2, 1.8, m_cream)
			_nav_world_ucyl(stage, toy_root, Vector3(10.0, 36.5, -1.0), 6.8, 1.8, m_cream)
			_nav_oval(stage, toy_root, Vector3(7.5, 30.2, 1.5), Vector3(3.0, 2.4, 3.0), m_pink)
			_nav_oval(stage, toy_root, Vector3(12.5, 30.2, 1.5), Vector3(3.0, 2.4, 3.0), m_sunny)
			_nav_oval(stage, toy_root, Vector3(10.0, 39.4, -1.0), Vector3(3.2, 3.2, 3.2), m_coral)

		"gift_balloon":
			# 17 朋友乐园：珊瑚金丝带大礼物盒 + 三颗轻浮彩色气球
			_nav_block(stage, toy_root, Vector3(0.0, 13.0, 2.0), Vector3(34.0, 24.0, 24.0), m_coral, 3.5)
			_nav_block(stage, toy_root, Vector3(0.0, 26.2, 2.0), Vector3(37.0, 5.5, 27.0), m_pink, 2.4)
			_nav_block(stage, toy_root, Vector3(0.0, 14.0, 2.0), Vector3(6.5, 28.5, 27.8), m_sunny, 1.5)
			_nav_block(stage, toy_root, Vector3(0.0, 14.0, 2.0), Vector3(37.8, 28.5, 6.5), m_sunny, 1.5)
			for sx in [-1.0, 1.0]:
				var bow: MeshInstance3D = _nav_oval(stage, toy_root, Vector3(float(sx) * 6.5, 31.5, 2.0), Vector3(6.5, 4.2, 4.5), m_sunny)
				bow.rotation.z = float(sx) * 0.35
			var bal_g: Node3D = stage.toys.group(toy_root, Vector3(0.0, 48.0, -2.0))
			for bs in [[-13.0, 0.0, 0.0, m_sky], [0.0, 6.5, 2.0, m_sunny], [13.0, 1.5, -1.0, m_mint]]:
				var bd: Array = bs
				var b_mat: StandardMaterial3D = bd[3]
				_nav_oval(stage, bal_g, Vector3(float(bd[0]), float(bd[1]), float(bd[2])), Vector3(8.5, 10.2, 8.2), b_mat)
				_nav_world_ucyl(stage, bal_g, Vector3(float(bd[0]) * 0.6, float(bd[1]) - 14.5, float(bd[2])), 0.7, 18.0, m_cream)
			_nav_world_add_anim(anim_list, bal_g, "bob", 2.0, 2.0, ph)

		"steam_train":
			# 19 奇妙车站：童话蒸汽小火车头（蓝绿锅炉 + 红烟囱 + 金大灯 + 三对黄轮）
			_nav_block(stage, toy_root, Vector3(0.0, 8.2, 0.0), Vector3(50.0, 5.2, 22.0), m_wood_dk, 2.0)
			_nav_block(stage, toy_root, Vector3(-13.0, 22.0, 0.0), Vector3(20.0, 24.0, 20.0), m_coral, 3.2)
			_nav_block(stage, toy_root, Vector3(-13.0, 35.5, 0.0), Vector3(23.5, 4.2, 23.0), m_gold, 2.0)
			_nav_block(stage, toy_root, Vector3(-13.0, 24.5, 10.2), Vector3(11.0, 9.0, 1.8), m_cream, 2.0)
			var boil: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(8.0, 19.5, 0.0), 9.5, 26.0, m_mint)
			boil.rotation.z = PI * 0.5
			_nav_oval(stage, toy_root, Vector3(21.5, 19.5, 0.0), Vector3(3.2, 4.2, 4.2), m_glow)
			_nav_world_ucyl(stage, toy_root, Vector3(14.5, 33.0, 0.0), 3.6, 13.0, m_coral)
			_nav_world_ucyl(stage, toy_root, Vector3(14.5, 39.8, 0.0), 5.2, 2.8, m_gold)
			for wx in [-16.0, 0.0, 14.0]:
				var tw: MeshInstance3D = _nav_world_ucyl(stage, toy_root, Vector3(float(wx), 5.0, 11.5), 5.5, 2.8, m_sunny)
				tw.rotation.x = PI * 0.5
				_nav_oval(stage, toy_root, Vector3(float(wx), 5.0, 13.2), Vector3(2.4, 2.4, 1.4), m_coral)
			var smoke_g: Node3D = stage.toys.group(toy_root, Vector3(14.5, 46.5, 0.0))
			_nav_oval(stage, smoke_g, Vector3(0.0, 0.0, 0.0), Vector3(4.2, 3.4, 3.6), m_cream)
			_nav_oval(stage, smoke_g, Vector3(-5.0, 4.5, 0.0), Vector3(3.2, 2.8, 3.0), m_cream)
			_nav_world_add_anim(anim_list, smoke_g, "bob", 2.0, 2.2, ph)

		"open_book":
			# 20 晨光书屋：三本错落彩色厚童话书堆 + 暖光黄铜台灯
			_nav_block(stage, toy_root, Vector3(-4.0, 5.0, 0.0), Vector3(44.0, 9.5, 28.0), m_sky, 2.8)
			_nav_block(stage, toy_root, Vector3(-4.0, 5.0, 2.0), Vector3(41.0, 6.2, 25.0), m_cream, 1.5)
			var b2: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-5.0, 14.2, 0.0), Vector3(38.0, 8.8, 25.0), m_coral, 2.6)
			b2.rotation.y = 0.14
			var b3: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-6.0, 22.5, 0.0), Vector3(32.0, 8.0, 22.0), m_sunny, 2.4)
			b3.rotation.y = -0.10
			# 书顶暖光小台灯
			_nav_world_ucyl(stage, toy_root, Vector3(14.0, 12.0, 8.0), 6.2, 3.0, m_gold)
			_nav_world_ucyl(stage, toy_root, Vector3(14.0, 22.0, 8.0), 1.8, 18.0, m_gold)
			_nav_cyl(stage, toy_root, Vector3(14.0, 33.0, 8.0), 5.0, 11.2, 10.5, m_mint, "nav_wob_shd", 14)
			_nav_oval(stage, toy_root, Vector3(14.0, 28.5, 8.0), Vector3(4.5, 4.5, 4.5), m_glow)

		"school_desk":
			# 21 探秘学校：绿色原木小黑板架 + 课桌地球仪
			for sx in [-1.0, 1.0]:
				_nav_world_ucyl(stage, toy_root, Vector3(-6.0 + float(sx) * 16.0, 17.8, -4.0), 2.0, 37.5, m_wood)
			_nav_block(stage, toy_root, Vector3(-6.0, 30.0, -4.0), Vector3(40.0, 26.0, 4.2), m_wood_lt, 2.5)
			_nav_block(stage, toy_root, Vector3(-6.0, 30.0, -1.6), Vector3(34.5, 20.5, 1.8), m_jade, 1.4)
			_nav_block(stage, toy_root, Vector3(-6.0, 17.5, -0.5), Vector3(36.0, 2.8, 5.2), m_wood, 1.0)
			# 右前迷你地球仪
			_nav_world_ucyl(stage, toy_root, Vector3(18.0, 1.5, 10.0), 6.5, 4.2, m_wood_dk)
			_nav_world_ucyl(stage, toy_root, Vector3(18.0, 7.5, 10.0), 1.8, 8.8, m_gold)
			var globe_g: Node3D = stage.toys.group(toy_root, Vector3(18.0, 18.5, 10.0))
			_nav_oval(stage, globe_g, Vector3.ZERO, Vector3(9.2, 9.2, 9.2), m_sky)
			_nav_oval(stage, globe_g, Vector3(2.8, 2.2, 6.2), Vector3(4.5, 3.8, 3.2), m_leaf)
			_nav_oval(stage, globe_g, Vector3(-3.5, -2.5, 5.8), Vector3(4.2, 3.2, 3.0), m_leaf)
			_nav_world_add_anim(anim_list, globe_g, "spin_y", 0.0, 0.9, ph)

		"rocket_lab":
			# 22 科学小站：红白童话小火箭发射台 + 发光蓝舷窗
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 2.4, 0.0), 25.0, 5.2, m_stone, 18.0)
			for fx in [-12.0, 0.0, 12.0]:
				_nav_oval(stage, toy_root, Vector3(float(fx), 6.5, 4.0), Vector3(6.5, 4.8, 6.0), m_cream)
			var rk: Node3D = stage.toys.group(toy_root, Vector3(0.0, 32.0, 0.0))
			_nav_oval(stage, rk, Vector3.ZERO, Vector3(12.0, 21.0, 12.0), m_cream)
			_nav_world_ucone(stage, rk, Vector3(0.0, 22.0, 0.0), 9.6, 13.5, m_coral)
			_nav_oval(stage, rk, Vector3(0.0, 4.0, 10.8), Vector3(5.6, 5.6, 2.4), m_gold)
			_nav_oval(stage, rk, Vector3(0.0, 4.0, 12.0), Vector3(4.0, 4.0, 1.8), m_sky)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				var fin: MeshInstance3D = _nav_block(stage, rk, Vector3(sd * 13.0, -12.0, 0.0), Vector3(8.5, 13.0, 3.2), m_coral, 2.2)
				fin.rotation.z = -sd * 0.25
			_nav_world_ucone(stage, rk, Vector3(0.0, -21.0, 0.0), 5.6, 8.0, m_glow).rotation.z = PI
			_nav_world_add_anim(anim_list, rk, "bob", 2.0, 2.4, ph)

		"big_clock":
			# 23 时光钟楼：圆嘟嘟双铃复古大闹钟（奶油表盘 + 立体时针分针 + 顶双黄铜铃）
			for sx in [-1.0, 1.0]:
				_nav_oval(stage, toy_root, Vector3(float(sx) * 14.0, 3.2, 2.0), Vector3(4.5, 4.5, 4.5), m_gold)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 24.5, 0.0), 21.5, 12.0, m_coral).rotation.x = PI * 0.5
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 24.5, 4.8), 18.0, 3.5, m_cream).rotation.x = PI * 0.5
			for ci in 4:
				var ca: float = float(ci) * PI * 0.5
				_nav_oval(stage, toy_root, Vector3(cos(ca) * 14.0, 24.5 + sin(ca) * 14.0, 7.0), Vector3(1.8, 1.8, 1.2), m_gold)
			var h_hand: MeshInstance3D = _nav_block(stage, toy_root, Vector3(-3.0, 27.5, 7.4), Vector3(9.0, 2.4, 1.5), m_cocoa, 0.8)
			h_hand.rotation.z = -0.65
			var m_hand: MeshInstance3D = _nav_block(stage, toy_root, Vector3(4.2, 28.5, 7.8), Vector3(12.5, 2.0, 1.5), m_coral, 0.8)
			m_hand.rotation.z = 0.58
			_nav_oval(stage, toy_root, Vector3(0.0, 24.5, 8.2), Vector3(2.4, 2.4, 1.8), m_gold)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				var bell: MeshInstance3D = _nav_oval(stage, toy_root, Vector3(sd * 16.0, 44.5, 0.0), Vector3(7.6, 5.4, 7.2), m_gold)
				bell.rotation.z = -sd * 0.45
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 48.0, 0.0), 1.6, 8.0, m_gold)

		"mountain_bridge":
			# 24 山河画卷：三座层叠青翠雪顶小山 + 清透小溪与三段实心石拱桥（完全立于台面之上绝不穿底）
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 1.4, 0.0), 30.0, 3.0, m_sky, 20.0)
			_nav_world_ucone(stage, toy_root, Vector3(0.0, 25.0, -7.0), 21.0, 48.0, m_jade)
			_nav_world_ucone(stage, toy_root, Vector3(0.0, 42.5, -7.0), 7.8, 14.5, m_cream)
			_nav_world_ucone(stage, toy_root, Vector3(-16.0, 17.5, -3.0), 15.0, 33.0, m_leaf)
			_nav_world_ucone(stage, toy_root, Vector3(17.0, 16.0, -3.0), 14.0, 30.0, m_mint)
			# 前景实心石拱小桥（双桥墩 + 左右斜拱桥身 + 桥顶石板 + 双石栏柱）
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				_nav_block(stage, toy_root, Vector3(sd * 14.5, 4.5, 11.0), Vector3(7.5, 9.5, 10.0), m_stone, 2.0)
				var ramp: MeshInstance3D = _nav_block(stage, toy_root, Vector3(sd * 9.0, 10.8, 11.0), Vector3(13.5, 3.8, 9.5), m_cream, 1.4)
				ramp.rotation.z = -sd * 0.42
				_nav_world_ucyl(stage, toy_root, Vector3(sd * 15.5, 11.5, 14.8), 1.4, 5.5, m_cream)
			_nav_block(stage, toy_root, Vector3(0.0, 13.8, 11.0), Vector3(12.0, 3.8, 9.8), m_wood_lt, 1.4)

		"festival_lantern":
			# 25 节日灯会：朱红金雕牌楼门架 + 中央发光大红花灯 + 金穗流苏
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				_nav_block(stage, toy_root, Vector3(sd * 22.0, 3.0, 0.0), Vector3(9.0, 7.0, 12.0), m_stone, 2.2)
				_nav_world_ucyl(stage, toy_root, Vector3(sd * 22.0, 27.5, 0.0), 3.0, 48.0, m_vermilion)
				_nav_oval(stage, toy_root, Vector3(sd * 22.0, 53.0, 0.0), Vector3(4.2, 4.2, 4.2), m_gold)
			_nav_block(stage, toy_root, Vector3(0.0, 50.0, 0.0), Vector3(56.0, 5.2, 9.0), m_vermilion, 2.2)
			_nav_block(stage, toy_root, Vector3(0.0, 54.5, 0.0), Vector3(42.0, 4.8, 10.5), m_gold, 2.0)
			var big_lan: Node3D = stage.toys.group(toy_root, Vector3(0.0, 47.0, 1.5))
			_nav_world_ucyl(stage, big_lan, Vector3(0.0, -3.5, 0.0), 1.2, 7.0, m_gold)
			_nav_oval(stage, big_lan, Vector3(0.0, -16.5, 0.0), Vector3(14.2, 12.5, 13.2), m_vermilion)
			_nav_oval(stage, big_lan, Vector3(0.0, -16.5, 0.0), Vector3(14.8, 5.2, 13.8), m_glow)
			_nav_world_ucyl(stage, big_lan, Vector3(0.0, -5.0, 0.0), 7.2, 3.0, m_gold)
			_nav_world_ucyl(stage, big_lan, Vector3(0.0, -28.0, 0.0), 7.0, 3.0, m_gold)
			_nav_world_ucyl(stage, big_lan, Vector3(0.0, -35.0, 0.0), 2.4, 11.0, m_gold)
			_nav_world_add_anim(anim_list, big_lan, "sway", 0.09, 1.8, ph)

		"fairy_castle":
			# 26 故事城堡：奶油童话三塔大城堡 + 彩顶尖塔与金旗
			_nav_block(stage, toy_root, Vector3(0.0, 14.0, 0.0), Vector3(36.0, 28.0, 22.0), m_cream, 4.0)
			_nav_block(stage, toy_root, Vector3(0.0, 9.0, 10.8), Vector3(11.5, 17.0, 3.0), m_wood, 4.5)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 34.0, -2.0), 9.0, 22.0, m_cream)
			_nav_world_ucone(stage, toy_root, Vector3(0.0, 52.0, -2.0), 11.2, 16.5, m_lav)
			_nav_oval(stage, toy_root, Vector3(0.0, 61.5, -2.0), Vector3(2.8, 2.8, 2.8), m_gold)
			for sx in [-1.0, 1.0]:
				var sd: float = float(sx)
				_nav_world_ucyl(stage, toy_root, Vector3(sd * 19.5, 21.0, 2.0), 7.4, 40.0, m_cream)
				_nav_world_ucone(stage, toy_root, Vector3(sd * 19.5, 47.0, 2.0), 9.4, 14.5, m_pink if sd < 0.0 else m_sky)
				_nav_oval(stage, toy_root, Vector3(sd * 19.5, 55.2, 2.0), Vector3(2.4, 2.4, 2.4), m_gold)
				_nav_oval(stage, toy_root, Vector3(sd * 19.5, 25.0, 9.2), Vector3(2.8, 3.6, 1.5), m_glow)

		_:
			# 兜底精致主题展示座（复用当前岛主题色）
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 5.0, 0.0), 22.0, 10.0, m_tone, 16.0)
			_nav_world_ucyl(stage, toy_root, Vector3(0.0, 11.0, 0.0), 18.0, 3.0, m_cream, 13.0)
			_nav_star_3d(stage, toy_root, Vector3(0.0, 25.0, 0.0), 0.72, m_tone_light)


func _nav_add_surface_pad_props(
	stage, parent: Node3D, surface: String, rx: float,
	mat_a: StandardMaterial3D, mat_b: StandardMaterial3D,
	mat_cream: StandardMaterial3D, mat_wood: StandardMaterial3D,
	mat_gold: StandardMaterial3D, mat_glow: StandardMaterial3D
) -> void:
	# 按真实地表类型布置台基边缘饰物：仅草坪区才允许生草，木甲板配系缆桩/盘绳，雪地配雪枕，石板配灯珠
	match surface:
		"grass":
			_nav_oval(stage, parent, Vector3(-rx, 6.0, 8.0), Vector3(13.0, 10.5, 11.5), mat_a)
			_nav_oval(stage, parent, Vector3(rx, 6.0, 8.0), Vector3(13.0, 10.0, 11.5), mat_a)
			_nav_flower_3d(stage, parent, Vector3(rx - 5.0, 10.0, 19.0), 0.48, mat_b, mat_cream)
		"night_grass":
			_nav_oval(stage, parent, Vector3(-rx, 6.0, 8.0), Vector3(12.0, 9.5, 10.5), mat_a)
			_nav_oval(stage, parent, Vector3(rx, 6.0, 8.0), Vector3(12.0, 9.5, 10.5), mat_a)
			_nav_oval(stage, parent, Vector3(rx - 4.0, 12.0, 17.0), Vector3(5.2, 7.5, 5.2), mat_glow)
		"harbor_deck":
			for s_i in [-1.0, 1.0]:
				var sd: float = float(s_i)
				_nav_cyl(stage, parent, Vector3(sd * (rx - 2.0), 8.0, 10.0), 6.2, 7.4, 15.0, mat_wood, "nav_hd_bol", 10)
				_nav_cyl(stage, parent, Vector3(sd * (rx - 2.0), 16.0, 10.0), 8.0, 8.0, 3.2, mat_gold, "nav_hd_cap", 10)
			var rope_h: MeshInstance3D = _nav_part(parent, _nav_torus_mesh(stage, "nav_hd_rope", 6.5, 10.5, 14, 8), Vector3(rx - 2.0, 3.0, 10.0), mat_a)
			rope_h.rotation.x = PI * 0.5
		"sand":
			_nav_oval(stage, parent, Vector3(-rx + 2.0, 5.0, 10.0), Vector3(11.0, 5.5, 9.0), mat_b)
			_nav_star_3d(stage, parent, Vector3(rx - 3.0, 6.5, 16.0), 0.42, mat_a).rotation.x = 0.65
		"snow":
			_nav_oval(stage, parent, Vector3(-rx, 6.0, 9.0), Vector3(13.5, 7.5, 10.5), mat_a)
			_nav_oval(stage, parent, Vector3(rx, 5.5, 9.0), Vector3(12.5, 7.0, 10.0), mat_a)
			_nav_oval(stage, parent, Vector3(rx - 6.0, 9.0, 17.0), Vector3(5.2, 5.2, 5.2), mat_b)
		"festival_stone", "stage_wood":
			for s_i in [-1.0, 1.0]:
				var sd: float = float(s_i)
				_nav_cyl(stage, parent, Vector3(sd * (rx - 2.0), 5.0, 11.0), 5.5, 6.5, 8.0, mat_wood, "nav_fs_ped", 10)
				_nav_oval(stage, parent, Vector3(sd * (rx - 2.0), 12.0, 11.0), Vector3(6.2, 6.8, 6.2), mat_glow)
		"indoor_wood", "indoor_tile":
			for s_i in [-1.0, 1.0]:
				var sd: float = float(s_i)
				_nav_oval(stage, parent, Vector3(sd * (rx - 4.0), 5.0, 12.0), Vector3(6.5, 4.5, 6.0), mat_gold)
		_:
			for s_i in [-1.0, 1.0]:
				var sd: float = float(s_i)
				_nav_block(stage, parent, Vector3(sd * (rx - 3.0), 5.5, 10.0), Vector3(12.0, 10.0, 12.0), mat_cream, 3.0)
				_nav_oval(stage, parent, Vector3(sd * (rx - 3.0), 11.5, 10.0), Vector3(4.8, 4.8, 4.8), mat_b)


func _nav_step_tile(
	stage, parent: Node3D, at: Vector3, sz_f: float, is_wood_deck: bool,
	mat_top: StandardMaterial3D, mat_side: StandardMaterial3D, mat_gold: StandardMaterial3D
) -> void:
	var tile: Node3D = stage.toys.group(parent, at)
	tile.scale = Vector3(sz_f, sz_f, sz_f)
	tile.rotation.x = 0.28
	if is_wood_deck:
		_nav_block(stage, tile, Vector3(0.0, -3.5, -1.0), Vector3(36.0, 8.0, 18.0), mat_side, 3.0)
		_nav_block(stage, tile, Vector3(0.0, 0.5, 0.0), Vector3(34.0, 5.0, 16.0), mat_top, 2.2)
		_nav_oval(stage, tile, Vector3(-11.0, 3.0, 4.5), Vector3(2.2, 1.4, 2.0), mat_gold)
		_nav_oval(stage, tile, Vector3(11.0, 3.0, 4.5), Vector3(2.2, 1.4, 2.0), mat_gold)
	else:
		_nav_cyl(stage, tile, Vector3(0.0, -3.5, -1.0), 17.5, 19.0, 7.5, mat_side, "nav_st_side", 12).scale = Vector3(1.0, 1.0, 0.56)
		_nav_cyl(stage, tile, Vector3(0.0, 0.8, 0.0), 16.2, 17.2, 4.5, mat_top, "nav_st_top", 12).scale = Vector3(1.0, 1.0, 0.56)


func _make_nav_path(stage) -> void:
	var root: Node3D = stage.toys.group(stage.objects)
	var c_tone: Color = tone(zone) if areas.size() > 0 else Color("#f56851")
	var biome: Array = _nav_biome(zone)
	var surf: String = str(biome[0])
	var mood: String = str(biome[1])
	stage.apply_mood(mood)

	var pal: Dictionary = _nav_surface_palette(surf, c_tone)
	var is_wood: bool = surf in ["harbor_deck", "indoor_wood", "stage_wood"]
	var pad_style: String = "wood" if is_wood else "stone"
	var mat_pad_top: StandardMaterial3D = _nav_pbr_mat(pal["pad_top"], pad_style)
	var mat_pad_side: StandardMaterial3D = _nav_pbr_mat(pal["pad_side"], pad_style)
	var mat_pad_trim: StandardMaterial3D = _nav_pbr_mat(pal["pad_trim"], "biscuit")
	var mat_step_top: StandardMaterial3D = _nav_pbr_mat(pal["step_top"], pad_style)
	var mat_step_side: StandardMaterial3D = _nav_pbr_mat(pal["step_side"], pad_style)
	var mat_acc_a: StandardMaterial3D = _nav_pbr_mat(pal["accent_a"], "turf" if surf in ["grass", "night_grass"] else "biscuit")
	var mat_acc_b: StandardMaterial3D = _nav_pbr_mat(pal["accent_b"], "gold")
	var mat_cream: StandardMaterial3D = _nav_pbr_mat(Color("#fff8e6"), "biscuit")
	var mat_wood: StandardMaterial3D = _nav_pbr_mat(Color("#a86538"), "wood")
	var mat_gold: StandardMaterial3D = _nav_pbr_mat(Color("#ffc845"), "gold")
	var mat_glow: StandardMaterial3D = _nav_pbr_mat(Color("#ffe282"), "glow")

	var pads: Array = []
	var road_pts: Array = []
	for i in 5:
		var cx: float = 214.0 + float(i) * 213.0
		var cy: float = 273.0 if (i % 2 == 0) else 397.0
		var foot_y: float = cy + 122.0
		road_pts.append(Vector2(cx, foot_y))
		var pad: Node3D = stage.toys.group(root, stage.pos(cx, foot_y, 24.0))
		pad.rotation.x = 0.24
		# 双阶雕琢圆台基（微俯角显露立体椭圆台面，彻底消除卡片悬浮与木甲板长草）
		_nav_cyl(stage, pad, Vector3(0.0, -7.0, -1.0), 86.0, 94.0, 14.0, mat_pad_side, "nav_pp_base", 20).scale = Vector3(1.0, 1.0, 0.42)
		_nav_cyl(stage, pad, Vector3(0.0, 1.0, 0.0), 82.0, 86.0, 7.0, mat_pad_top, "nav_pp_top", 20).scale = Vector3(1.0, 1.0, 0.42)
		_nav_cyl(stage, pad, Vector3(0.0, 4.5, 1.0), 74.0, 76.0, 3.0, mat_pad_trim, "nav_pp_trim", 20).scale = Vector3(1.0, 1.0, 0.42)
		_nav_add_surface_pad_props(stage, pad, surf, 82.0, mat_acc_a, mat_acc_b, mat_cream, mat_wood, mat_gold, mat_glow)
		pads.append({"node": pad, "cx": cx, "foot_y": foot_y})

	# 步道间地貌匹配 3D 踏石 / 木甲板踏条（全部记录投影点）
	var path_stone_pts: Array = []
	for i in road_pts.size() - 1:
		var a: Vector2 = road_pts[i]
		var b: Vector2 = road_pts[i + 1]
		var dir: Vector2 = (b - a).normalized()
		var a_edge: Vector2 = a + dir * 78.0
		var b_edge: Vector2 = b - dir * 78.0
		var bend: float = 14.0 if (i % 2 == 0) else -14.0
		var ctrl: Vector2 = a_edge.lerp(b_edge, 0.5) + Vector2(0.0, bend)
		for k in 3:
			var u: float = (float(k) + 0.5) / 3.0
			var inv: float = 1.0 - u
			var pt: Vector2 = a_edge * (inv * inv) + ctrl * (2.0 * inv * u) + b_edge * (u * u)
			var sz_f: float = 0.88 + 0.14 * sin(PI * u)
			var sp: Vector3 = stage.pos(pt.x, pt.y + 4.0, 14.0)
			_nav_step_tile(stage, root, sp, sz_f, is_wood, mat_step_top, mat_step_side, mat_gold)
			path_stone_pts.append([pt.x, pt.y + 10.0, 19.0 * sz_f, 5.2 * sz_f])

	# 左右翻页延续踏板与 3D 迷你指向路标（补齐缺失的延续踏石投影）
	var ext_left: Node3D = stage.toys.group(root)
	var ext_left_pts: Array = []
	var first_p: Vector2 = road_pts[0]
	for k in 2:
		var sx: float = first_p.x - 106.0 - float(k) * 50.0
		var sy: float = first_p.y + 16.0 + float(k) * 14.0
		var sc_e: float = 0.90 - float(k) * 0.12
		_nav_step_tile(stage, ext_left, stage.pos(sx, sy, 12.0), sc_e, is_wood, mat_step_top, mat_step_side, mat_gold)
		ext_left_pts.append([sx, sy + 6.0, 18.0 * sc_e, 5.0 * sc_e])

	var ext_right: Node3D = stage.toys.group(root)
	var ext_right_pts: Array = []
	var last_p: Vector2 = road_pts[road_pts.size() - 1]
	for k in 2:
		var sx: float = last_p.x + 106.0 + float(k) * 50.0
		var sy: float = last_p.y + 16.0 + float(k) * 14.0
		var sc_e: float = 0.90 - float(k) * 0.12
		_nav_step_tile(stage, ext_right, stage.pos(sx, sy, 12.0), sc_e, is_wood, mat_step_top, mat_step_side, mat_gold)
		ext_right_pts.append([sx, sy + 6.0, 18.0 * sc_e, 5.0 * sc_e])

	# 左右 3D 翻页小路标（放在小屋下侧空位，清晰暗示另一页还有 5 座小屋）
	var sign_left: Node3D = _nav_build_signpost_3d(stage, root, stage.pos(206.0, 466.0, 20.0), -1.0, surf, c_tone)
	var sign_right: Node3D = _nav_build_signpost_3d(stage, root, stage.pos(1144.0, 466.0, 20.0), 1.0, surf, c_tone)

	stage.kit["nav_kind"] = "path"
	stage.kit["pads"] = pads
	stage.kit["path_stones"] = path_stone_pts
	stage.kit["path_ext_left"] = ext_left
	stage.kit["path_ext_right"] = ext_right
	stage.kit["path_ext_left_pts"] = ext_left_pts
	stage.kit["path_ext_right_pts"] = ext_right_pts
	stage.kit["sign_left"] = sign_left
	stage.kit["sign_right"] = sign_right
	var moving: Dictionary = {}
	_nav_anchors(stage.kit, moving)
	_nav_batch(root, moving)
	stage.kit["nav_root"] = root
	stage.kit["nav_mood"] = mood


func _pose_nav_path(stage) -> void:
	if not stage.kit.has("pads"):
		return
	var t: float = float(stage.t)
	var motion: bool = bool(stage.motion)
	var pads: Array = stage.kit["pads"]
	var groups_count: int = int(groups.size())
	for i in pads.size():
		var item: Dictionary = pads[i]
		var grp: int = zone * 10 + sheet * 5 + i
		var pad: Node3D = item["node"]
		var ok: bool = grp >= 0 and grp < groups_count
		pad.visible = ok
		if not ok:
			continue
		var r_hut: Rect2 = rect("hut" + str(i))
		var cx: float = r_hut.get_center().x if r_hut.size.x > 1.0 else float(item["cx"])
		var fy: float = (r_hut.end.y - 7.0) if r_hut.size.y > 1.0 else float(item["foot_y"])
		var pressed: bool = str(g.pressed) == ("hut" + str(i))
		pad.position = stage.pos(cx, fy + (3.0 if pressed else 0.0), 24.0)
		_nav_ground_shadow(stage, cx, fy + 11.0, 92.0, 14.0, 0.28, 0.14)
	if stage.kit.has("path_stones"):
		for pt_v in stage.kit["path_stones"]:
			var item: Array = pt_v
			_nav_ground_shadow(stage, float(item[0]), float(item[1]), float(item[2]), float(item[3]), 0.22, 0.11)
	var has_left: bool = sheet > 0
	var has_right: bool = sheet == 0
	if stage.kit.has("path_ext_left"):
		(stage.kit["path_ext_left"] as Node3D).visible = has_left
	if stage.kit.has("path_ext_right"):
		(stage.kit["path_ext_right"] as Node3D).visible = has_right
	if has_left and stage.kit.has("path_ext_left_pts"):
		for pt_v in stage.kit["path_ext_left_pts"]:
			var item: Array = pt_v
			_nav_ground_shadow(stage, float(item[0]), float(item[1]), float(item[2]), float(item[3]), 0.20, 0.10)
	if has_right and stage.kit.has("path_ext_right_pts"):
		for pt_v in stage.kit["path_ext_right_pts"]:
			var item: Array = pt_v
			_nav_ground_shadow(stage, float(item[0]), float(item[1]), float(item[2]), float(item[3]), 0.20, 0.10)
	if stage.kit.has("sign_left"):
		var sl: Node3D = stage.kit["sign_left"]
		sl.visible = has_left
		if has_left:
			var sl_x: float = clampf(212.0, float(g.layout.safe.position.x) + 104.0, 248.0)
			var sl_y: float = 472.0
			sl.position = stage.pos(sl_x, sl_y, 20.0)
			sl.rotation.z = sin(t * 2.4) * 0.04 if motion else 0.0
			_nav_ground_shadow(stage, sl_x, sl_y + 4.0, 24.0, 7.0, 0.24, 0.12)
	if stage.kit.has("sign_right"):
		var sr: Node3D = stage.kit["sign_right"]
		sr.visible = has_right
		if has_right:
			var sr_x: float = clampf(1136.0, 1094.0, float(g.layout.safe.end.x) - 42.0)
			var sr_y: float = 472.0
			sr.position = stage.pos(sr_x, sr_y, 20.0)
			sr.rotation.z = sin(t * 2.4 + 0.8) * 0.04 if motion else 0.0
			_nav_ground_shadow(stage, sr_x, sr_y + 4.0, 24.0, 7.0, 0.24, 0.12)


func _make_nav_group(stage) -> void:
	var root: Node3D = stage.toys.group(stage.objects)
	var c_tone: Color = tone(zone) if areas.size() > 0 else Color("#f56851")
	var c_acc: Color = accent(zone) if areas.size() > 0 else Color("#ffc845")
	var biome: Array = _nav_biome(zone)
	var surf: String = str(biome[0])
	var mood: String = str(biome[1])
	stage.apply_mood(mood)

	var pal: Dictionary = _nav_surface_palette(surf, c_tone)
	var is_wood: bool = surf in ["harbor_deck", "indoor_wood", "stage_wood"]
	var pad_style: String = "wood" if is_wood else "stone"
	var mat_cream: StandardMaterial3D = _nav_pbr_mat(Color("#fff9ec"), "biscuit")
	var mat_foot: StandardMaterial3D = _nav_pbr_mat(pal["pad_side"], pad_style)
	var mat_step_top: StandardMaterial3D = _nav_pbr_mat(pal["step_top"], pad_style)
	var mat_step_side: StandardMaterial3D = _nav_pbr_mat(pal["step_side"], pad_style)
	var mat_acc_a: StandardMaterial3D = _nav_pbr_mat(pal["accent_a"], "turf" if surf in ["grass", "night_grass"] else "biscuit")
	var mat_acc_b: StandardMaterial3D = _nav_pbr_mat(pal["accent_b"], "gold")
	var mat_wood: StandardMaterial3D = _nav_pbr_mat(Color("#a86538"), "wood")
	var mat_gold: StandardMaterial3D = _nav_pbr_mat(Color("#ffc845"), "gold")
	var mat_glow: StandardMaterial3D = _nav_pbr_mat(Color("#ffe282"), "glow")

	var stands: Array = []
	var feet_pts: Array = []
	for i in 4:
		var cx: float = 264.0 + float(i) * 250.0
		var cy: float = 308.0 if (i % 2 == 0) else 362.0
		var foot_y: float = cy + 128.0
		feet_pts.append(Vector2(cx, foot_y))
		var stand: Node3D = stage.toys.group(root, stage.pos(cx, foot_y, 26.0))
		stand.rotation.x = 0.24
		var m_base: StandardMaterial3D = _nav_pbr_mat(c_tone, "gummy")
		var m_base_deep: StandardMaterial3D = _nav_pbr_mat(c_tone.darkened(0.26), "gummy")
		# 三层精制圆鼓展台（微俯角显露奶油顶面与烤漆鼓身 + 地貌专属边饰，绝不乱长草）
		_nav_cyl(stage, stand, Vector3(0.0, -11.0, 0.0), 86.0, 94.0, 10.0, mat_foot, "nav_gs_foot", 22).scale = Vector3(1.0, 1.0, 0.42)
		_nav_cyl(stage, stand, Vector3(0.0, -3.0, 0.0), 84.0, 88.0, 12.0, m_base_deep, "nav_gs_drum_b", 22).scale = Vector3(1.0, 1.0, 0.42)
		_nav_cyl(stage, stand, Vector3(0.0, 4.0, 0.5), 82.0, 84.0, 8.0, m_base, "nav_gs_drum_t", 22).scale = Vector3(1.0, 1.0, 0.42)
		_nav_cyl(stage, stand, Vector3(0.0, 8.5, 1.0), 74.0, 76.0, 4.0, mat_cream, "nav_gs_pad", 22).scale = Vector3(1.0, 1.0, 0.42)
		_nav_add_surface_pad_props(stage, stand, surf, 84.0, mat_acc_a, mat_acc_b, mat_cream, mat_wood, mat_gold, mat_glow)
		stands.append({"node": stand, "m_base": m_base, "m_base_deep": m_base_deep, "cx": cx, "foot_y": foot_y})

	# 展台间地貌匹配 3D 踏板游乐径（严控于两座展台外缘之间）
	var group_stone_pts: Array = []
	for i in feet_pts.size() - 1:
		var a: Vector2 = feet_pts[i]
		var b: Vector2 = feet_pts[i + 1]
		var dir: Vector2 = (b - a).normalized()
		var a_edge: Vector2 = a + dir * 94.0
		var b_edge: Vector2 = b - dir * 94.0
		var bend: float = 12.0 if (i % 2 == 0) else -10.0
		var ctrl: Vector2 = a_edge.lerp(b_edge, 0.5) + Vector2(0.0, bend)
		for k in 3:
			var u: float = (float(k) + 0.5) / 3.0
			var inv: float = 1.0 - u
			var pt: Vector2 = a_edge * (inv * inv) + ctrl * (2.0 * inv * u) + b_edge * (u * u)
			var sz_f: float = 0.86 + 0.16 * sin(PI * u)
			var sp: Vector3 = stage.pos(pt.x, pt.y + 8.0, 14.0)
			_nav_step_tile(stage, root, sp, sz_f, is_wood, mat_step_top, mat_step_side, mat_gold)
			group_stone_pts.append([pt.x, pt.y + 14.0, 19.0 * sz_f, 5.2 * sz_f])

	# 右下角 3D 主题心愿邮筒（随本组集邮/待投递/已送达状态呈现开合与小旗反馈，呼应「去投递」）
	var group_mailbox: Dictionary = _nav_build_mailbox_3d(
		stage, root, stage.pos(1168.0, 582.0, 68.0), 0.72, surf,
		c_tone, c_acc, Color("#ffc845"), Color("#b87240")
	)

	stage.kit["nav_kind"] = "group"
	stage.kit["stands"] = stands
	stage.kit["group_stones"] = group_stone_pts
	stage.kit["group_mailbox"] = group_mailbox
	stage.kit["group_tone"] = c_tone
	stage.kit["group_acc"] = c_acc
	var moving: Dictionary = {}
	_nav_anchors(stage.kit, moving)
	_nav_batch(root, moving)
	stage.kit["nav_root"] = root
	stage.kit["nav_mood"] = mood


func _pose_nav_group_stones(stage, story_on: bool, _tight_lift: float) -> int:
	# 听故事态统一隐藏全部三段展台间踏石/木踏条，消除聚焦切换时的残段闪烁与卡片遮压；非听故事态 100% 复原
	var stone_pts: Array = stage.kit.get("group_stones", [])
	if stone_pts.is_empty():
		return 0
	var hide_mask: int = 7 if story_on else 0

	# 首次扫描 nav_root 直接子节点下的踏石 MultiMesh 节点并缓存，切换仅翻转可见性，零运行期分配与重建
	if not stage.kit.has("group_stone_mm"):
		var mmi_list: Array = []
		if stage.kit.has("nav_root") and stage.kit["nav_root"] is Node3D:
			var nav_root: Node3D = stage.kit["nav_root"] as Node3D
			for child in nav_root.get_children():
				if child is MultiMeshInstance3D:
					mmi_list.append(child as MultiMeshInstance3D)
		stage.kit["group_stone_mm"] = mmi_list
		stage.kit["group_stone_state"] = -1

	var prev_mask: int = int(stage.kit.get("group_stone_state", -1))
	if hide_mask != prev_mask:
		stage.kit["group_stone_state"] = hide_mask
		var show_stones: bool = hide_mask == 0
		var mmi_list_use: Array = stage.kit["group_stone_mm"]
		for mmi_v in mmi_list_use:
			if mmi_v is MultiMeshInstance3D and is_instance_valid(mmi_v):
				(mmi_v as MultiMeshInstance3D).visible = show_stones
	return hide_mask


func _pose_nav_group(stage) -> void:
	if not stage.kit.has("stands"):
		return
	var t: float = float(stage.t)
	var motion: bool = bool(stage.motion)
	var stands: Array = stage.kit["stands"]
	var c_tone: Color = Color("#f56851")
	if stage.kit.has("group_tone"):
		c_tone = stage.kit["group_tone"]
	var cards_count: int = int(cards.size())
	var story_on: bool = story >= 0 and story < 4
	var earned_cnt: int = total(group)
	var all_earned: bool = earned_cnt >= 4
	var is_done: bool = delivered(group)
	var tight_lift: float = clampf(float(g.layout.foot_shift) * 0.65, -30.0, 0.0) if story_on else 0.0

	# 1. 左下引导角色：窄左安全区柔和内收避免马尾贴边，听故事态微转向当前绘本卡，并补齐左上主光同向斜影与双足融地 AO
	var helper_id: String = "heart"
	var raw_gx: float = minf(150.0, maxf(106.0, float(g.layout.safe.position.x) + 56.0))
	var raw_gy: float = minf(612.0, 618.0 + minf(0.0, float(g.layout.foot_shift)) * 0.35)
	var want_gx: float = maxf(raw_gx, minf(120.0, float(g.layout.safe.position.x) + 120.0))
	var dx_helper: float = want_gx - raw_gx
	if absf(dx_helper) > 0.1:
		if stage.actors.has(helper_id):
			var helper_actor: Node3D = stage.actors[helper_id]
			helper_actor.position.x += dx_helper
		for sh_v in stage.shadows:
			var sh_item: Array = sh_v
			if sh_item.size() > 0:
				sh_item[0] = float(sh_item[0]) + dx_helper
	if story_on and stage.actors.has(helper_id):
		var story_actor: Node3D = stage.actors[helper_id]
		story_actor.rotation.y = lerpf(0.24, 0.36, float(story) / 3.0)
	stage.shadows.append([want_gx + 26.0, raw_gy + 5.5, 58.0, 13.0, 0.28, true, 1])
	stage.shadows.append([want_gx + 6.0, raw_gy + 2.2, 33.0, 7.6, 0.24, true, 2])
	stage.shadows.append([want_gx + 2.5, raw_gy + 1.2, 20.0, 5.2, 0.34, true, 3])

	# 2. 四座 3D 圆鼓展台：听故事态与 2D 字卡同步抬升，为气泡与底栏预留稳定草地净空，并加强左上→右下暖调接地影
	for i in stands.size():
		var item: Dictionary = stands[i]
		var ch_idx: int = group * 4 + i
		var stand: Node3D = item["node"]
		var ok: bool = ch_idx >= 0 and ch_idx < cards_count
		stand.visible = ok
		if not ok:
			continue
		var is_earned: bool = bool(earned(ch_idx))
		var is_sug: bool = (not all_earned) and (ch_idx == suggest)
		var is_story_now: bool = story == i
		var base_col: Color = Color("#f76a54") if is_story_now else (Color("#ffc845") if (is_sug and not story_on) else (Color("#20c4ac") if is_earned else c_tone))
		if story_on and not is_story_now:
			base_col = c_tone.lerp(Color("#f3e5c9"), 0.35)
		_nav_set_mat_color(item["m_base"], base_col)
		_nav_set_mat_color(item["m_base_deep"], base_col.darkened(0.28))

		var r_bud: Rect2 = rect("bud" + str(i))
		var cx: float = r_bud.get_center().x if r_bud.size.x > 1.0 else float(item["cx"])
		var fy: float = (r_bud.end.y - 20.0) if r_bud.size.y > 1.0 else float(item["foot_y"])
		var focus_lift: float = 0.0
		if story_on:
			var align_l: float = -48.0 if (i % 2 == 1) else 6.0
			focus_lift = align_l + tight_lift
		var pressed: bool = str(g.pressed) == ("bud" + str(i))
		var stand_y: float = fy + focus_lift + (3.5 if pressed else 0.0)
		stand.position = stage.pos(cx, stand_y, 26.0)
		var sh_y: float = stand_y + 14.0
		if is_story_now:
			stage.shadows.append([cx + 20.0, sh_y + 5.0, 108.0, 16.5, 0.26, true, 1])
			stage.shadows.append([cx + 4.0, sh_y + 2.0, 92.0, 12.5, 0.28, true, 2])
			stage.shadows.append([cx + 1.5, sh_y + 0.5, 78.0, 8.8, 0.42, true, 3])
		else:
			stage.shadows.append([cx + 14.0, sh_y + 3.5, 96.0, 14.0, 0.22, true, 1])
			_nav_ground_shadow(stage, cx, sh_y, 92.0, 14.0, 0.30, 0.15)

	# 3. 展台间石板路：听故事态整段隐藏并停绘地面投影，非听故事态完整复原
	var hide_stone_mask: int = _pose_nav_group_stones(stage, story_on, tight_lift)
	if hide_stone_mask == 0 and stage.kit.has("group_stones"):
		var stone_pts: Array = stage.kit["group_stones"]
		for st_v in stone_pts:
			var st_item: Array = st_v
			_nav_ground_shadow(stage, float(st_item[0]), float(st_item[1]), float(st_item[2]), float(st_item[3]), 0.22, 0.11)

	# 4. 右下角 3D 主题心愿邮筒：安全外移拉开与末张图卡及气泡的间距，并补齐主光同向右下斜影与底座接地 AO
	if stage.kit.has("group_mailbox"):
		var mb: Dictionary = stage.kit["group_mailbox"]
		var mb_x: float = maxf(1136.0, minf(1188.0, float(g.layout.safe.end.x) - 44.0))
		var mb_y: float = clampf(588.0 + minf(0.0, float(g.layout.foot_shift)) * 0.38, 568.0, 588.0)
		var mb_root: Node3D = mb["root"]
		mb_root.position = stage.pos(mb_x, mb_y, 68.0)
		mb_root.rotation.y = -0.24
		var mb_body: Node3D = mb["body"]
		var mb_door: Node3D = mb["door"]
		var mb_flag: Node3D = mb["flag"]
		var mb_star: Node3D = mb["star_top"]
		var slot_mat: StandardMaterial3D = mb["slot_mat"]
		var ready_send: bool = all_earned and not is_done
		if ready_send:
			var pulse: float = (sin(t * 4.2) * 0.5 + 0.5) if motion else 0.75
			mb_body.scale = Vector3(1.0 + 0.03 * pulse, 1.0 - 0.02 * pulse, 1.0)
			mb_door.rotation.x = 0.52 + (0.14 * pulse if motion else 0.0)
			mb_flag.rotation.z = 0.0 + (sin(t * 7.0) * 0.12 if motion else 0.0)
			slot_mat.emission_energy_multiplier = 0.48 + 0.30 * pulse
			mb_star.rotation.z = t * 1.4 if motion else 0.0
		elif is_done:
			mb_body.scale = Vector3.ONE
			mb_door.rotation.x = 0.0
			mb_flag.rotation.z = 0.0
			slot_mat.emission_energy_multiplier = 0.24
			mb_star.rotation.z = sin(t * 2.0) * 0.18 if motion else 0.0
		else:
			mb_body.scale = Vector3.ONE
			mb_door.rotation.x = 0.0
			mb_flag.rotation.z = -1.65 + float(earned_cnt) * 0.22
			slot_mat.emission_energy_multiplier = 0.14 + float(earned_cnt) * 0.06
			mb_star.rotation.z = 0.0
		stage.shadows.append([mb_x + 22.0, mb_y + 3.5, 48.0, 11.5, 0.28, true, 1])
		stage.shadows.append([mb_x + 4.0, mb_y + 2.0, 36.0, 9.5, 0.30, true, 2])
		stage.shadows.append([mb_x + 1.5, mb_y + 0.5, 29.0, 6.2, 0.44, true, 3])


# ==============================================================================
# 学习阶段人物表演、环境融入光影与顺光斜向接地阴影
# （独立作用域 _study_*，不改首页世界与故事舞台，不新增导出或外部依赖）
# ==============================================================================

func _study_popup_open() -> bool:
	# 家长同意、系统授权等待及权限引导弹窗开启时返回 true，交由上层仅保留干净底图。
	return page == "say" and g != null and g.reader != null and bool(g.reader.dialog())


func _pose_study_actors(stage, helper: String) -> void:
	var biome: Array = _nav_biome(zone)
	var surface: String = str(biome[0])
	var mood: String = str(biome[1])
	_study_sync_stage_mood(stage, mood)
	if _study_popup_open():
		# 家长同意及权限弹窗出现时隐藏两侧伙伴与接地影，只保留底图，避免角色被弹窗边框切半或干扰焦点。
		g.focus_x = 640.0
		return
	var fx_root: Node3D = _study_ensure_fx_root(stage)

	var t: float = float(stage.t)
	var motion: bool = bool(stage.motion)
	var dt: float = float(g.frame_time) if float(g.frame_time) > 0.0 else 0.016
	var aim: Vector2 = _study_stage_aim(t, motion)
	# 持续同步舞台真实关注中心，严禁向选择题答案偏移
	g.focus_x = aim.x

	# 全学习流程统一保持左精灵、右小芽站位，避免说一说页无故换位造成舞台穿帮。
	var left_id: String = helper
	var right_id: String = "sprout"

	var span: Vector2 = _study_content_span()
	var base_h: Vector2 = _study_base_heights()
	var feet_y: Vector2 = _study_feet_y(surface)
	var pads: Vector3 = _study_slot_margins()

	var left_slot: Vector2 = _study_fit_slot(true, left_id, span.x, base_h.x, pads.x, pads.y, pads.z)
	var right_slot: Vector2 = _study_fit_slot(false, right_id, span.y, base_h.y, pads.x, pads.y, pads.z)

	var left_pos: Vector2 = Vector2(left_slot.x, feet_y.x)
	var right_pos: Vector2 = Vector2(right_slot.x, feet_y.y)
	var left_yaw: float = _study_actor_yaw(true, left_id, left_pos, aim, t, motion)
	var right_yaw: float = _study_actor_yaw(false, right_id, right_pos, aim, t, motion)
	var left_hop: float = _study_actor_hop(true, left_id, t, motion)
	var right_hop: float = _study_actor_hop(false, right_id, t, motion)

	_study_cast_actor(stage, left_id, true, left_pos, left_slot.y, left_yaw, left_hop, aim, mood, surface, fx_root, dt, t, motion)
	_study_cast_actor(stage, right_id, false, right_pos, right_slot.y, right_yaw, right_hop, aim, mood, surface, fx_root, dt, t, motion)


func _study_sync_stage_mood(stage, mood: String) -> void:
	# 切页时 stage.rebuild 会清空 kit 并恢复默认光照，此处仅在进入本页首帧应用一次主题氛围光。
	if str(stage.kit.get("_learn_mood", "")) == mood:
		return
	stage.apply_mood(mood)
	stage.kit["_learn_mood"] = mood


func _study_ensure_fx_root(stage) -> Node3D:
	# 挂在 stage.objects 下，切场清空 objects 时通过 tree_exiting 自动复原角色材质，零残留零每帧分配。
	if stage.kit.has("_learn_fx_root"):
		var cached: Variant = stage.kit["_learn_fx_root"]
		if cached is Node3D and is_instance_valid(cached):
			return cached as Node3D
	var root: Node3D = Node3D.new()
	root.name = "study_actor_fx_root"
	stage.objects.add_child(root)
	stage.kit["_learn_fx_root"] = root
	return root


func _study_toy_kind() -> int:
	var c_dict: Dictionary = card()
	return int(c_dict.get("toy", 0))


func _study_actor_half_ratio(actor_id: String) -> float:
	# 按各角色实测外廓（含爱心团子双马尾、花芽花冠、小羊大耳与少女裙摆）估算半宽/身高比。
	if actor_id == "sprout":
		return 0.21 if Wardrobe.look(self)=="sprout" else 0.27
	if actor_id == "heart":
		return 0.60 if Wardrobe.partner(group)=="cotton" else 0.55
	if actor_id == "flower":
		return 0.47
	return 0.46


func _study_content_span() -> Vector2:
	# 返回当前学习页中央视觉与触控区的 [左缘, 右缘]，确保角色与绘本/玩具/卡片留出安全净空。
	match page:
		"play":
			match _study_toy_kind():
				0:
					return Vector2(354.0, 926.0)
				1:
					return Vector2(312.0, 968.0)
				2:
					return Vector2(350.0, 930.0)
				3:
					return Vector2(302.0, 978.0)
				4:
					return Vector2(310.0, 966.0)
				5:
					return Vector2(306.0, 974.0)
				_:
					return Vector2(340.0, 940.0)
		"read":
			return Vector2(308.0, 972.0)
		"choose":
			if order.size() <= 2:
				return Vector2(392.0, 888.0)
			return Vector2(302.0, 978.0)
		"trace":
			return Vector2(348.0, 932.0)
		"review":
			return Vector2(240.0, 1040.0)
		"say":
			return Vector2(430.0, 850.0)
		"award":
			return Vector2(360.0, 920.0)
		"send":
			return Vector2(280.0, 1000.0)
		"prize":
			return Vector2(316.0, 964.0)
		_:
			return Vector2(340.0, 940.0)


func _study_base_heights() -> Vector2:
	var lh: float = 226.0
	var rh: float = 366.0
	match page:
		"play":
			var kind: int = _study_toy_kind()
			if kind == 3 or kind == 5:
				lh = 218.0
				rh = 356.0
			elif kind == 1 or kind == 4:
				lh = 222.0
				rh = 362.0
			else:
				lh = 228.0
				rh = 366.0
		"read":
			lh = 224.0
			rh = 366.0
		"choose":
			if order.size() >= 3:
				lh = 218.0
				rh = 358.0
			else:
				lh = 228.0
				rh = 368.0
		"trace":
			lh = 226.0
			rh = 364.0
		"review":
			lh = 192.0
			rh = 324.0
		"say":
			# 说一说沿用全流程一致身高，保持切页体量连贯并给顶部与底栏留足呼吸净空。
			lh = 228.0
			rh = 368.0
		"send":
			lh = 210.0
			rh = 348.0
		"prize":
			lh = 222.0
			rh = 362.0
	return Vector2(lh, rh)


func _study_slot_margins() -> Vector3:
	# 返回 Vector3(屏幕外缘最小留白, 距中央内容最小净空, 宽屏理想陪伴间距)。
	match page:
		"play":
			var kind: int = _study_toy_kind()
			if kind == 5:
				return Vector3(36.0, 52.0, 66.0)
			if kind == 3:
				return Vector3(34.0, 50.0, 64.0)
			if kind == 1 or kind == 4:
				return Vector3(32.0, 44.0, 60.0)
			return Vector3(30.0, 42.0, 62.0)
		"read":
			# 宽屏略微外扩，让右侧小芽邀读手势与绘本边框保留舒适呼吸缝。
			return Vector3(30.0, 40.0, 72.0)
		"choose":
			if order.size() >= 3:
				return Vector3(32.0, 44.0, 58.0)
			return Vector3(28.0, 40.0, 96.0)
		"trace":
			return Vector3(30.0, 42.0, 74.0)
		"review":
			return Vector3(20.0, 28.0, 38.0)
		"say":
			# 宽屏外移至「听例句」「听读音」外侧草地，对齐其他学习页舞台锚点并避免逼近底栏按钮。
			return Vector3(30.0, 48.0, 182.0)
		"send":
			return Vector3(24.0, 34.0, 48.0)
		_:
			return Vector3(30.0, 42.0, 64.0)


func _study_feet_y(surface: String) -> Vector2:
	# 脚底与玩具/画板共享统一前景地平面，右侧高个角色略前半步增强前后空间纵深，并兼顾安全区。
	var foot_shift: float = float(g.layout.foot_shift)
	var safe_bot: float = float(g.layout.safe.end.y)
	var shift_y: float = minf(0.0, foot_shift) * 0.24
	var surf_off: float = 4.0 if surface in ["indoor_wood", "indoor_tile", "harbor_deck"] else 0.0
	var ly: float = 558.0
	var ry: float = 572.0
	match page:
		"play":
			ly = 548.0
			ry = 560.0
		"read":
			ly = 560.0
			ry = 574.0
		"choose":
			ly = 562.0
			ry = 576.0
		"trace":
			ly = 560.0
			ry = 574.0
		"review":
			ly = 554.0
			ry = 568.0
		"say":
			ly = 542.0
			ry = 554.0
		"send":
			ly = 554.0
			ry = 568.0
	var max_y: float = minf(602.0, safe_bot - 42.0)
	var max_ly: float = max_y
	var max_ry: float = max_y
	var min_ly: float = 526.0
	var min_ry: float = 534.0
	if page == "say":
		# 紧跟「听例句」「听读音」按钮实际顶边预留明显垂直净空（含接地投影），紧凑横屏也不压钮。
		var btn_top: float = 641.0 + foot_shift - 41.5
		max_ly = minf(max_y, btn_top - 42.0)
		max_ry = minf(max_y, btn_top - 36.0)
		min_ly = minf(min_ly, max_ly)
		min_ry = minf(min_ry, max_ry)
	ly = clampf(ly + surf_off + shift_y, min_ly, max_ly)
	ry = clampf(ry + surf_off + shift_y, min_ry, max_ry)
	return Vector2(ly, ry)


func _study_fit_slot(is_left: bool, actor_id: String, content_edge: float, base_h: float, edge_pad: float, inner_pad: float, ideal_gap: float) -> Vector2:
	# 基于安全区宽度与中央内容边界的通用自适应槽位算法：窄屏/平板自动柔和微缩与内收，宽屏手机自然贴伴中央。
	var safe_rect: Rect2 = g.layout.safe
	var half_ratio: float = _study_actor_half_ratio(actor_id)
	var avail_w: float = (content_edge - float(safe_rect.position.x)) if is_left else (float(safe_rect.end.x) - content_edge)
	var usable_w: float = maxf(90.0, avail_w - edge_pad - inner_pad)
	var max_h: float = usable_w / maxf(half_ratio * 2.0, 0.30)
	var h: float = clampf(minf(base_h, max_h), base_h * 0.72, base_h)
	var hw: float = h * half_ratio
	var x: float = 0.0
	if is_left:
		var min_x: float = float(safe_rect.position.x) + edge_pad + hw
		var max_x: float = content_edge - inner_pad - hw
		if min_x >= max_x:
			x = (float(safe_rect.position.x) + content_edge) * 0.5
		else:
			var slack: float = max_x - min_x
			if slack <= 36.0:
				x = lerpf(min_x, max_x, 0.54)
			else:
				x = clampf(content_edge - ideal_gap - hw, min_x, max_x)
	else:
		var min_x: float = content_edge + inner_pad + hw
		var max_x: float = float(safe_rect.end.x) - edge_pad - hw
		if min_x >= max_x:
			x = (content_edge + float(safe_rect.end.x)) * 0.5
		else:
			var slack: float = max_x - min_x
			if slack <= 36.0:
				x = lerpf(min_x, max_x, 0.46)
			else:
				x = clampf(content_edge + ideal_gap + hw, min_x, max_x)
	return Vector2(x, h)


func _study_trace_aim() -> Vector2:
	# 描红阶段聚焦正在描写的笔尖、示范笔轨或当前起笔星，自然引导儿童注视书写点。
	if bool(pen.active):
		var ptr: Vector2 = g.pointer
		return Vector2(clampf(ptr.x, 430.0, 850.0), clampf(ptr.y, 150.0, 520.0))
	var demo_t: float = float(g.demo)
	if demo_t >= 0.0 and stroke >= 0 and stroke < paths.size():
		var pts: PackedVector2Array = paths[stroke]
		if not pts.is_empty():
			var u: float = clampf(demo_t / 1.55, 0.0, 1.0)
			var f_idx: float = u * float(pts.size() - 1)
			var i0: int = clampi(int(floorf(f_idx)), 0, pts.size() - 1)
			var i1: int = clampi(i0 + 1, 0, pts.size() - 1)
			var dp: Vector2 = pts[i0].lerp(pts[i1], f_idx - float(i0))
			return Vector2(clampf(dp.x, 430.0, 850.0), clampf(dp.y, 150.0, 520.0))
	var head_p: Vector2 = pen.head()
	if head_p.length_squared() > 4.0:
		return Vector2(clampf(head_p.x, 440.0, 840.0), clampf(head_p.y, 155.0, 515.0))
	return Vector2(640.0, 338.0)


func _study_stage_aim(t: float, motion: bool) -> Vector2:
	# 计算各学习阶段双角色共同视线焦点；选图(play3)/找字(choose)/复习(review)严禁偏向正确答案。
	match page:
		"read":
			if str(g.audio.current) != "" and motion:
				var scan: float = sin(t * 1.1) * 0.5 + 0.5
				return Vector2(lerpf(530.0, 750.0, scan), lerpf(275.0, 325.0, scan))
			return Vector2(640.0, 305.0)
		"choose":
			# 水平严格锁在正中 x=640，绝不泄露选项答案
			if hold > 0.0:
				return Vector2(640.0, 320.0)
			if str(g.audio.current) != "":
				return Vector2(640.0, 198.0)
			return Vector2(640.0, 334.0)
		"trace":
			if hold > 0.0:
				return Vector2(640.0, 320.0)
			return _study_trace_aim()
		"review":
			# 平时仰望上方正中信封；仅在孩子主动拖拽卡片时跟随孩子手指，绝不偏向正确答案
			if bool(g.dragging) and int(g.selected) >= 0 and hold <= 0.0:
				var ptr: Vector2 = g.pointer
				var clamped: Vector2 = Vector2(clampf(ptr.x, 340.0, 940.0), clampf(ptr.y, 160.0, 480.0))
				return clamped.lerp(Vector2(640.0, 206.0), 0.35)
			return Vector2(640.0, 206.0)
		"play":
			var kind: int = _study_toy_kind()
			if kind == 3:
				# 选图玻璃罩：只看正上方目标样本与正中线，严禁指向正确玻璃罩
				if hold > 0.0:
					return Vector2(640.0, 336.0)
				return Vector2(640.0, 218.0 + (sin(t * 1.5) * 14.0 if motion else 0.0))
			if hold > 0.0:
				return Vector2(640.0, 310.0)
			if bool(g.dragging) and int(g.selected) >= 0:
				var ptr2: Vector2 = g.pointer
				return Vector2(clampf(ptr2.x, 360.0, 920.0), clampf(ptr2.y, 180.0, 470.0))
			match kind:
				0:
					var bp: Vector2 = play_pos(0)
					if slide > 0.05:
						return bp.lerp(Vector2(640.0, 280.0), slide * 0.65)
					var u0: float = (sin(t * 1.6) * 0.5 + 0.5) if motion else 0.25
					return Vector2(lerpf(500.0, 740.0, u0), 406.0)
				1:
					var u1: float = (sin(t * 1.5) * 0.5 + 0.5) if motion else 0.35
					return Vector2(lerpf(465.0, 795.0, u1), lerpf(378.0, 338.0, u1))
				2:
					var u2: float = (sin(t * 1.7) * 0.5 + 0.5) if motion else 0.25
					return Vector2(lerpf(470.0, 810.0, u2), 342.0 - sin(u2 * PI) * 48.0)
				4:
					var u4: float = (sin(t * 1.5) * 0.5 + 0.5) if motion else 0.35
					return Vector2(lerpf(465.0, 810.0, u4), lerpf(388.0, 322.0, u4))
				5:
					return Vector2(640.0, 318.0)
				_:
					return Vector2(640.0, 340.0)
		"say":
			return Vector2(640.0, 286.0)
		"send":
			var el: float = float(g.elapsed) if motion else 2.6
			return Vector2(640.0, 316.0 if el < 2.24 else 284.0)
		"award", "prize":
			return Vector2(640.0, 296.0)
		_:
			return Vector2(640.0, 330.0)


func _study_actor_yaw(is_left: bool, actor_id: String, pos: Vector2, aim: Vector2, t: float, motion: bool) -> float:
	# 强化面向绘本/玩具/画板的自然侧身交流感，避免两旁呆板正视镜头。
	var sign_in: float = 1.0 if is_left else -1.0
	var base_yaw: float = 0.32
	match page:
		"read":
			base_yaw = 0.34 if is_left else 0.33
		"trace":
			base_yaw = 0.36 if is_left else 0.35
		"choose":
			base_yaw = 0.30 if is_left else 0.29
		"review":
			base_yaw = 0.31 if is_left else 0.30
		"play":
			var kind: int = _study_toy_kind()
			if kind == 3:
				base_yaw = 0.31 if is_left else 0.30
			elif kind == 5:
				base_yaw = 0.34 if is_left else 0.33
			else:
				base_yaw = 0.33 if is_left else 0.32
		"say":
			base_yaw = 0.28 if is_left else 0.26
		"award", "prize":
			base_yaw = 0.24 if is_left else 0.23
		"send":
			base_yaw = 0.29 if is_left else 0.28
	var dx_n: float = clampf((aim.x - pos.x) / 760.0, -1.0, 1.0)
	var yaw: float = sign_in * base_yaw + dx_n * 0.08
	if motion and (page in ["award", "prize"] or hold > 0.0):
		var sway_amp: float = 0.055 if actor_id == "heart" else 0.032
		yaw += sin(t * 4.4 + (0.0 if is_left else 1.1)) * sway_amp
	return clampf(yaw, -0.44, 0.44)


func _study_actor_hop(is_left: bool, actor_id: String, t: float, motion: bool) -> float:
	if not motion:
		return 0.0
	var is_send_win: bool = page == "send" and float(g.elapsed) >= 2.24
	if page in ["award", "prize"] or is_send_win:
		# 当 g.cheer 驱动原生欢呼弹跳时让位，待其衰减后平滑衔接，避免异频双跳悬空。
		var cheer_tail: float = clampf(1.0 - float(g.cheer) * 1.8, 0.0, 1.0)
		if cheer_tail <= 0.02:
			return 0.0
		var ph: float = 0.0 if is_left else 0.85
		var amp: float = (11.0 if actor_id == "heart" else (8.5 if actor_id != "sprout" else 6.0)) * cheer_tail
		return maxf(0.0, sin(t * 5.6 + ph)) * amp
	return 0.0


func _study_cast_actor(
	stage, actor_id: String, is_left: bool, pos: Vector2, h: float, yaw: float, hop_px: float,
	aim: Vector2, mood: String, surface: String, fx_root: Node3D, dt: float, t: float, motion: bool
) -> void:
	if not stage.actors.has(actor_id):
		return
	var sh_mark: int = stage.shadows.size()
	stage.cast(actor_id, pos.x, pos.y, h, yaw, 0.0, false, hop_px)
	var actor: Variant = stage.actors[actor_id]
	if motion and hop_px > 0.0:
		actor.position.y += hop_px
	_study_replace_actor_shadow(stage, sh_mark, actor_id, pos, h, yaw, float(actor.lift), hop_px, mood, surface)
	_study_apply_actor_lighting(actor, is_left, mood, surface, fx_root, dt, motion)
	_study_apply_actor_pose(actor, actor_id, is_left, pos, h, aim, dt, t, motion)


func _study_apply_actor_lighting(
	actor: Variant, is_left: bool, mood: String, surface: String, fx_root: Node3D, dt: float, motion: bool
) -> void:
	# 复用 actor.gd 原生次通道环境融入，顺应左上阳光/左上窗光与中央绘本暖反光，消除冷白棚拍贴片感。
	var side_dir: Vector3 = Vector3(-0.62, 0.56, 0.55) if is_left else Vector3(-0.82, 0.44, 0.36)
	var side_col: Color = Color("#ffe5ad")
	var side_e: float = 0.12
	var is_indoor: bool = surface in ["indoor_wood", "indoor_tile"]
	match mood:
		"warm":
			# 室内左上窗光与木地板暖漫反光：右侧少女受左上窗光明显，左侧团子暖润融入
			side_dir = Vector3(-0.74, 0.52, 0.42) if is_left else Vector3(-0.84, 0.42, 0.34)
			side_col = Color("#ffd898")
			side_e = 0.16 if is_indoor else 0.14
		"sunset":
			side_dir = Vector3(-0.78, 0.42, 0.46) if is_left else Vector3(-0.86, 0.36, 0.36)
			side_col = Color("#ffba78")
			side_e = 0.17
		"night":
			# 夜景保留冷蓝夜色与月光轮廓，叠加中央绘本/玩具投来的克制暖侧光
			side_dir = Vector3(0.74 if is_left else -0.74, 0.22, 0.63)
			side_col = Color("#ffd594")
			side_e = 0.13
		"festival":
			side_dir = Vector3(0.68 if is_left else -0.68, 0.30, 0.67)
			side_col = Color("#ffc878")
			side_e = 0.16
		"cool":
			side_dir = Vector3(-0.66, 0.58, 0.48) if is_left else Vector3(-0.78, 0.48, 0.40)
			side_col = Color("#d8f0ff")
			side_e = 0.11
		_:
			# 户外暖阳草地：顺左上日光形成柔和受光面，彻底打破均匀棚拍平光
			side_dir = Vector3(-0.62, 0.58, 0.53) if is_left else Vector3(-0.82, 0.45, 0.35)
			side_col = Color("#ffe7b0")
			side_e = 0.11 if is_left else 0.13
	if hold > 0.0 or page in ["award", "prize"] or float(g.cheer) > 0.05:
		side_e = minf(0.22, side_e + 0.03)
	var stage_side: float = 1.0 if is_left else -1.0
	actor.apply_story_lighting(mood, side_dir, side_col, side_e, dt, motion, fx_root, stage_side)


func _study_replace_actor_shadow(
	stage, sh_mark: int, actor_id: String, pos: Vector2, h: float, yaw: float,
	actor_lift: float, hop_px: float, mood: String, surface: String
) -> void:
	# 替换默认居中弱影为五层顺光斜向接地软影（远尾斜影 + 近身斜影 + 脚周锚影 + 双足 AO 硬接触核影）。
	# 完全使用 stage.shadows 每帧清空机制，零节点分配、零残留阴影、Z 序严格贴合地面不遮挡拖拽物。
	if sh_mark >= 0 and stage.shadows.size() > sh_mark:
		stage.shadows.resize(sh_mark)

	var air: float = clampf(actor_lift + hop_px / maxf(h, 1.0), 0.0, 0.38)
	var grounding: float = clampf(1.0 - air * 1.95, 0.30, 1.0)
	var contact: float = grounding * grounding
	var spread: float = 1.0 + air * 0.28
	var tight: float = 1.0 - air * 0.30

	var dir_x: float = 1.18
	var dir_y: float = 1.06
	var tone_mul: float = 1.04
	var is_indoor: bool = surface in ["indoor_wood", "indoor_tile"]
	match mood:
		"warm":
			dir_x = 1.26 if is_indoor else 1.14
			dir_y = 1.16 if is_indoor else 1.04
			tone_mul = 1.08 if is_indoor else 1.02
		"sunset":
			dir_x = 1.38
			dir_y = 1.12
			tone_mul = 1.08
		"cool":
			dir_x = 1.08
			dir_y = 1.00
			tone_mul = 0.92
		"night":
			dir_x = 0.86
			dir_y = 0.92
			tone_mul = 0.90
		"festival":
			dir_x = 0.96
			dir_y = 0.96
			tone_mul = 0.96

	var x: float = pos.x
	var y: float = pos.y
	if actor_id == "sprout":
		# 1. 远身柔尾斜向投影（顺左上主光/窗光向右下明显拉长渐淡）
		stage.shadows.append([
			x + h * (0.205 + air * 0.16) * dir_x,
			y + h * (0.056 + air * 0.044) * dir_y,
			maxf(h * 0.192, 42.0) * spread,
			maxf(h * 0.046, 10.0) * spread,
			clampf(0.16 * grounding * tone_mul, 0.04, 0.24),
			true, 1
		])
		# 2. 近身主斜向投影（衔接鞋跟与远尾）
		stage.shadows.append([
			x + h * (0.096 + air * 0.11) * dir_x,
			y + h * (0.024 + air * 0.028) * dir_y,
			maxf(h * 0.162, 36.0) * spread,
			maxf(h * 0.040, 8.8) * spread,
			clampf(0.27 * grounding * tone_mul, 0.06, 0.36),
			true, 1
		])
		# 3. 脚周柔聚锚影（贴地托底）
		stage.shadows.append([
			x + h * 0.022 * dir_x,
			y + h * 0.006,
			maxf(h * 0.116, 25.0) * tight,
			maxf(h * 0.028, 6.2) * tight,
			clampf(0.28 * grounding * tone_mul, 0.06, 0.36),
			true, 2
		])
		# 4-5. 双鞋鞋底硬接触 AO 核影（压实双脚消除悬浮感）
		var step_x: float = h * 0.047 * cos(yaw)
		var step_y: float = h * 0.010 * sin(yaw)
		var foot_rx: float = maxf(h * 0.046, 9.5) * tight
		var foot_ry: float = maxf(h * 0.016, 3.6) * tight
		var foot_a: float = clampf(0.46 * contact * tone_mul, 0.05, 0.52)
		stage.shadows.append([x - step_x + h * 0.008, y + step_y + 0.9, foot_rx, foot_ry, foot_a, true, 3])
		stage.shadows.append([x + step_x + h * 0.008, y - step_y + 0.9, foot_rx, foot_ry, foot_a, true, 3])
	else:
		var is_heart: bool = actor_id == "heart"
		var body_rx: float = 0.255 if is_heart else 0.268
		var span_k: float = 0.056 if is_heart else (0.072 if actor_id == "flower" else 0.082)
		# 1. 远身柔尾斜影（控制在角色侧安全范围，不侵染玩具底座）
		stage.shadows.append([
			x + h * (0.185 + air * 0.15) * dir_x,
			y + h * (0.054 + air * 0.042) * dir_y,
			maxf(h * (body_rx * 0.96), 30.0) * spread,
			maxf(h * 0.050, 7.2) * spread,
			clampf(0.16 * grounding * tone_mul, 0.04, 0.24),
			true, 1
		])
		# 2. 近身主斜影
		stage.shadows.append([
			x + h * (0.088 + air * 0.10) * dir_x,
			y + h * (0.024 + air * 0.028) * dir_y,
			maxf(h * (body_rx * 0.86), 28.0) * spread,
			maxf(h * 0.046, 6.8) * spread,
			clampf(0.27 * grounding * tone_mul, 0.06, 0.36),
			true, 1
		])
		# 3. 脚周柔聚锚影
		stage.shadows.append([
			x + h * 0.018 * dir_x,
			y + h * 0.005,
			maxf(h * 0.162, 22.0) * tight,
			maxf(h * 0.035, 5.2) * tight,
			clampf(0.29 * grounding * tone_mul, 0.06, 0.38),
			true, 2
		])
		# 4-5. 双足接触核影
		var step_x2: float = h * span_k * cos(yaw)
		var step_y2: float = h * 0.012 * sin(yaw)
		var foot_rx2: float = maxf(h * (0.064 if is_heart else 0.068), 9.0) * tight
		var foot_ry2: float = maxf(h * 0.023, 3.8) * tight
		var foot_a2: float = clampf((0.48 if is_heart else 0.46) * contact * tone_mul, 0.05, 0.52)
		stage.shadows.append([x - step_x2 + h * 0.006, y + step_y2 + 0.6, foot_rx2, foot_ry2, foot_a2, true, 3])
		stage.shadows.append([x + step_x2 + h * 0.006, y - step_y2 + 0.6, foot_rx2, foot_ry2, foot_a2, true, 3])


func _study_blend_bone(actor: Variant, bone: String, target: Vector3, weight: float) -> void:
	# 按 weight 把目标阶段姿态与 actor.act 生成的欢呼态平滑融合，避免答对瞬间手臂跳变。
	if weight <= 0.01:
		return
	var cur: Vector3 = actor.last_pose.get(bone, Vector3.ZERO)
	var out: Vector3 = cur.lerp(target, clampf(weight, 0.0, 1.0))
	actor.pose(bone, out.x, out.y, out.z)


func _study_apply_actor_pose(
	actor: Variant, actor_id: String, is_left: bool, pos: Vector2, h: float,
	aim: Vector2, dt: float, t: float, motion: bool
) -> void:
	var is_sprout: bool = actor_id == "sprout"
	var is_heart: bool = actor_id == "heart"
	var near_side: int = 1 if is_left else -1
	var far_side: int = -near_side
	var near_prefix: String = "Left" if is_left else "Right"
	var far_prefix: String = "Right" if is_left else "Left"
	var near_sd: float = float(near_side)
	var far_sd: float = float(far_side)

	var calm: float = clampf(1.0 - float(actor.glow), 0.0, 1.0)
	var breathe: float = sin(t * 2.15 + (0.0 if is_left else 1.2)) if motion else 0.0
	var sway: float = sin(t * 2.15 - 0.55 + (0.0 if is_left else 1.1)) if motion else 0.0
	var talking: bool = str(g.audio.current) != ""
	var speak_w: float = (0.5 + 0.5 * sin(t * 4.4)) if (talking and motion) else (0.35 if talking else 0.0)
	var is_wrong: bool = float(g.shake) > 0.05

	# 1. 精确二维眼位 LookAt：切页首帧直接到位，运行中丝滑追踪绘本/画板/玩具/信封
	var eye_pos: Vector2 = Vector2(pos.x, pos.y - h * (0.83 if is_sprout else 0.72))
	var raw_lx: float = clampf((aim.x - eye_pos.x) / 520.0, -1.0, 1.0)
	var raw_ly: float = clampf((aim.y - eye_pos.y) / 300.0, -1.0, 1.0)
	if page in ["award", "prize"]:
		raw_lx *= 0.45
		raw_ly = clampf(raw_ly * 0.45 - 0.14, -0.50, 0.18)
	var smooth_move: bool = motion and float(g.elapsed) > 0.08
	var look: Vector2 = actor.smooth_story_look(raw_lx, raw_ly, dt, smooth_move)
	var lx: float = look.x
	var ly: float = look.y

	# 2. 按学习阶段编排差异化头身语言（保留全部骨骼安全护栏，爱心团子严禁大幅抬臂防裙摆撕裂）
	var spine_lean: float = 0.020
	var head_tilt: float = 0.0
	var head_nod: float = 0.0
	var smile_bonus: float = 0.0
	var tender_bonus: float = 0.0

	match page:
		"read":
			# 认读绘本：温暖共读、轻倾身看向绘本故事，播音时温柔点头伴读
			spine_lean = 0.036 + 0.012 * speak_w
			head_tilt = -near_sd * (0.068 if is_sprout else 0.082) + 0.020 * sway
			head_nod = 0.032 * speak_w
			smile_bonus = 0.12
			tender_bonus = 0.12
		"choose":
			# 听音找字：竖耳倾听、乖巧等待，完全对称无指向暗示；答错时柔和歪头鼓励
			spine_lean = 0.022 + 0.014 * speak_w
			head_tilt = -near_sd * (0.092 if talking else 0.062) + (near_sd * 0.055 if is_wrong else 0.0)
			head_nod = (0.038 * sin(t * 4.8) if (talking and motion) else 0.0)
			smile_bonus = 0.06
			tender_bonus = 0.14
		"trace":
			# 描红书写：前倾专注看笔、随笔尖转头，落笔/示范时更聚精会神
			var active_trace: bool = bool(pen.active) or float(g.demo) >= 0.0
			spine_lean = 0.056 if active_trace else 0.044
			head_tilt = -near_sd * (0.052 if active_trace else 0.072) + 0.018 * sway
			head_nod = 0.026 if active_trace else 0.0
			smile_bonus = 0.10
			tender_bonus = 0.10
		"review":
			# 语境复习：仰看上方信封，满怀寄信期待，绝不暗示下方字卡
			spine_lean = 0.014
			head_tilt = -near_sd * 0.064 + 0.022 * sway
			head_nod = -0.048
			smile_bonus = 0.10
			tender_bonus = 0.14
		"play":
			var kind: int = _study_toy_kind()
			if kind == 3:
				# 选图玻璃罩：好奇观察上方目标图，绝不指向任何玻璃罩
				spine_lean = 0.024
				head_tilt = -near_sd * 0.095 + 0.024 * sway
				head_nod = -0.032
				smile_bonus = 0.08
				tender_bonus = 0.10
			else:
				var acting_toy: bool = bool(g.dragging)
				spine_lean = 0.046 if acting_toy else 0.034
				head_tilt = -near_sd * (0.054 if acting_toy else 0.076) + 0.028 * sway
				head_nod = 0.028 * speak_w
				smile_bonus = 0.14
				tender_bonus = 0.10
		"say":
			var listening_mic: bool = bool(g.reader.busy())
			spine_lean = 0.052 if listening_mic else 0.028
			head_tilt = -near_sd * (0.098 if listening_mic else 0.068) + 0.022 * sway
			head_nod = 0.030 * speak_w
			smile_bonus = 0.12
			tender_bonus = 0.16
		"send":
			var arrived: bool = (not motion) or float(g.elapsed) >= 2.24
			spine_lean = 0.028
			head_tilt = -near_sd * (0.055 if arrived else 0.070) + (sin(t * 4.8) * 0.055 if (arrived and motion) else 0.0)
			head_nod = -0.042 if not arrived else (0.020 * sin(t * 6.0) if motion else 0.0)
			smile_bonus = 0.26 if arrived else 0.14
			tender_bonus = 0.20
		"award", "prize":
			spine_lean = 0.026
			head_tilt = (-near_sd * 0.055) + (sin(t * 4.6 + (0.0 if is_left else 1.3)) * (0.080 if is_heart else 0.045) if motion else 0.0)
			head_nod = -0.036
			smile_bonus = 0.30
			tender_bonus = 0.22

	actor.pose_add("Spine", spine_lean * calm, lx * 0.105, -near_sd * 0.024 * calm)
	actor.pose_add("Head", (ly * (0.18 if is_sprout else 0.16) + head_nod) * calm, lx * (0.21 if is_sprout else 0.19), head_tilt * calm)

	# 3. 差异化上肢表演（彻底告别跨页面千篇一律的单手捂胸，答对时随 calm 丝滑转入原生欢呼）
	if is_sprout:
		_study_pose_sprout_arms(actor, near_prefix, far_prefix, near_sd, far_sd, calm, sway, speak_w, t, motion)
		var base_smile: float = clampf(0.54 + smile_bonus + 0.04 * breathe + 0.12 * speak_w + 0.30 * float(actor.glow), 0.0, 0.94)
		var base_tender: float = clampf(0.36 + tender_bonus + 0.14 * speak_w + 0.28 * float(actor.glow), 0.0, 0.86)
		actor.expression("Smile", base_smile)
		actor.expression("Tender", base_tender)
	elif not is_heart:
		_study_pose_small_arms(actor, near_prefix, far_prefix, near_sd, far_sd, calm, sway, speak_w, t, motion)
	else:
		# 爱心团子用微幅活力呼吸与欢庆挤压伸展增强生命力，绝不强行抬臂拉扯裙摆
		if motion and (page in ["award", "prize"] or (page == "send" and float(g.elapsed) >= 2.24)):
			var sq: float = clampf(float(actor.lift) * 0.42, 0.0, 0.042)
			actor.apply_story_squash(sq - 0.010)


func _study_pose_sprout_arms(
	actor: Variant, near_prefix: String, far_prefix: String, near_sd: float, far_sd: float,
	calm: float, sway: float, speak_w: float, t: float, motion: bool
) -> void:
	if calm <= 0.02:
		return
	var beckon: float = sin(t * 4.4) * 0.065 if motion else 0.0
	var n_arm: Vector3 = Vector3(-0.32, -near_sd * 0.24, near_sd * (-0.18 + 0.022 * sway))
	var n_fore: Vector3 = Vector3(-0.82 + 0.04 * sway, -near_sd * 0.16, near_sd * 0.28)
	var n_hand: Vector3 = Vector3(-0.08, -near_sd * 0.08, near_sd * 0.12)
	var f_arm: Vector3 = Vector3(-0.14, -far_sd * 0.18, far_sd * (-0.40 + 0.020 * sway))
	var f_fore: Vector3 = Vector3(-0.44 + 0.04 * sway, -far_sd * 0.24, far_sd * (-0.06))
	var f_hand: Vector3 = Vector3(-0.04, -far_sd * 0.06, far_sd * 0.06)

	match page:
		"read":
			# 托掌邀读绘本：近绘本侧优雅轻展手掌邀请共读，远侧轻收自然垂放
			n_arm = Vector3(-0.30 - 0.03 * speak_w, -near_sd * 0.24, near_sd * (-0.14 + 0.025 * sway + 0.022 * speak_w))
			n_fore = Vector3(-0.82 + 0.04 * sway, -near_sd * 0.16, near_sd * (0.30 + 0.04 * speak_w))
			n_hand = Vector3(-0.08, -near_sd * 0.06, near_sd * (0.14 + 0.04 * speak_w))
			f_arm = Vector3(-0.15, -far_sd * 0.18, far_sd * (-0.39 + 0.020 * sway))
			f_fore = Vector3(-0.46 + 0.04 * sway, -far_sd * 0.24, far_sd * (-0.06))
			f_hand = Vector3(-0.04, -far_sd * 0.06, far_sd * 0.08)
		"choose":
			# 听音找字：双手对称轻合身前，乖巧专注倾听，零指向暗示
			n_arm = Vector3(-0.34 - 0.02 * speak_w, -near_sd * 0.48, near_sd * (-0.34 + 0.018 * sway))
			n_fore = Vector3(-0.96 + 0.03 * sway, -near_sd * 0.36, -near_sd * (0.32 + 0.03 * speak_w))
			n_hand = Vector3(-0.06, -near_sd * 0.10, -near_sd * 0.08)
			f_arm = Vector3(-0.30 - 0.02 * speak_w, -far_sd * 0.44, far_sd * (-0.36 + 0.018 * sway))
			f_fore = Vector3(-0.86 + 0.03 * sway, -far_sd * 0.34, -far_sd * (0.26 + 0.03 * speak_w))
			f_hand = Vector3(-0.06, -far_sd * 0.08, -far_sd * 0.06)
		"trace":
			# 描红陪写：近画板侧轻抬小拳加油鼓劲，远侧微屈自然呼应
			var active_t: float = 1.0 if (bool(pen.active) or float(g.demo) >= 0.0) else 0.0
			n_arm = Vector3(-0.36 - 0.04 * active_t, -near_sd * 0.30, near_sd * (0.06 + 0.04 * active_t + 0.024 * sway))
			n_fore = Vector3(-1.08 + 0.04 * sway, -near_sd * 0.22, near_sd * (0.12 + 0.04 * beckon))
			n_hand = Vector3(-0.10, 0.0, near_sd * (0.08 + 0.06 * beckon))
			f_arm = Vector3(-0.22, -far_sd * 0.22, far_sd * (-0.36 + 0.020 * sway))
			f_fore = Vector3(-0.66 + 0.04 * sway, -far_sd * 0.22, far_sd * (-0.08))
			f_hand = Vector3(-0.06, -far_sd * 0.06, far_sd * 0.06)
		"review":
			# 语境复习：双手轻捧胸前偏上，仰望信封满怀寄信期待，完全对称零泄题
			n_arm = Vector3(-0.40, -near_sd * 0.54, near_sd * (-0.28 + 0.018 * sway))
			n_fore = Vector3(-1.08 + 0.03 * sway, -near_sd * 0.38, -near_sd * 0.34)
			n_hand = Vector3(-0.06, -near_sd * 0.10, -near_sd * 0.08)
			f_arm = Vector3(-0.35, -far_sd * 0.48, far_sd * (-0.32 + 0.018 * sway))
			f_fore = Vector3(-0.98 + 0.03 * sway, -far_sd * 0.34, -far_sd * 0.28)
			f_hand = Vector3(-0.06, -far_sd * 0.08, -far_sd * 0.06)
		"play":
			var kind: int = _study_toy_kind()
			if kind == 3:
				# 选图玻璃罩：好奇思索状，近手轻托下颌/胸上，远手轻收腰侧，零泄题
				n_arm = Vector3(-0.46, -near_sd * 0.54, near_sd * (-0.14 + 0.020 * sway))
				n_fore = Vector3(-1.18 + 0.03 * sway, -near_sd * 0.30, -near_sd * 0.18)
				n_hand = Vector3(-0.08, -near_sd * 0.08, -near_sd * 0.06)
				f_arm = Vector3(-0.18, -far_sd * 0.16, far_sd * (-0.32 + 0.020 * sway))
				f_fore = Vector3(-0.56 + 0.04 * sway, -far_sd * 0.28, -far_sd * 0.16)
				f_hand = Vector3(-0.04, -far_sd * 0.06, far_sd * 0.06)
			else:
				# 机械互动玩具：轻快邀玩姿态，拖动操作中转为前倾加油
				var acting_w: float = 1.0 if bool(g.dragging) else 0.0
				n_arm = Vector3(-0.28 - 0.05 * acting_w, -near_sd * 0.24, near_sd * (0.24 + 0.06 * acting_w + 0.026 * sway + beckon))
				n_fore = Vector3(-0.84 + 0.04 * sway, -near_sd * 0.18, near_sd * (0.42 + beckon * 0.65))
				n_hand = Vector3(-0.06, 0.0, near_sd * (0.12 + beckon * 0.85))
				f_arm = Vector3(-0.16, -far_sd * 0.16, far_sd * (-0.34 + 0.024 * sway))
				f_fore = Vector3(-0.50 + 0.04 * sway, -far_sd * 0.22, far_sd * (-0.06))
				f_hand = Vector3(-0.04, -far_sd * 0.06, far_sd * 0.08)
		"say":
			# 跟读倾听：双臂轻柔合于胸前并微向麦克风侧倾听鼓励
			var busy_w: float = 1.0 if bool(g.reader.busy()) else 0.0
			n_arm = Vector3(-0.36 - 0.04 * busy_w, -near_sd * 0.42, near_sd * (-0.22 + 0.020 * sway))
			n_fore = Vector3(-0.98 + 0.03 * sway, -near_sd * 0.30, -near_sd * 0.20)
			n_hand = Vector3(-0.06, -near_sd * 0.08, -near_sd * 0.06)
			f_arm = Vector3(-0.24, -far_sd * 0.34, far_sd * (-0.36 + 0.020 * sway))
			f_fore = Vector3(-0.74 + 0.03 * sway, -far_sd * 0.28, -far_sd * 0.16)
			f_hand = Vector3(-0.04, -far_sd * 0.06, far_sd * 0.06)
		"send", "award", "prize":
			# 投递送达与收官奖励：活泼欢扬挥手分享喜悦
			var joy_w: float = sin(t * 6.2) * 0.10 if motion else 0.0
			n_arm = Vector3(-0.30, -near_sd * 0.20, near_sd * (0.50 + 0.03 * sway + joy_w))
			n_fore = Vector3(-0.78 + 0.04 * sway, -near_sd * 0.18, near_sd * (0.52 + joy_w * 0.9))
			n_hand = Vector3(-0.04, 0.0, near_sd * (0.12 + joy_w))
			f_arm = Vector3(-0.22, -far_sd * 0.20, far_sd * (0.14 + 0.03 * sway - joy_w * 0.5))
			f_fore = Vector3(-0.68 + 0.04 * sway, -far_sd * 0.20, far_sd * (0.28 - joy_w * 0.5))
			f_hand = Vector3(-0.04, 0.0, far_sd * 0.08)

	_study_blend_bone(actor, near_prefix + "Arm", n_arm, calm)
	_study_blend_bone(actor, near_prefix + "ForeArm", n_fore, calm)
	_study_blend_bone(actor, near_prefix + "Hand", n_hand, calm)
	_study_blend_bone(actor, far_prefix + "Arm", f_arm, calm)
	_study_blend_bone(actor, far_prefix + "ForeArm", f_fore, calm)
	_study_blend_bone(actor, far_prefix + "Hand", f_hand, calm)


func _study_pose_small_arms(
	actor: Variant, near_prefix: String, far_prefix: String, near_sd: float, far_sd: float,
	calm: float, sway: float, speak_w: float, t: float, motion: bool
) -> void:
	# 为花芽与小羊团子提供与阶段呼应的灵动小手语言（自动经 actor 安全角夹紧，零穿模）。
	if calm <= 0.02:
		return
	var beckon: float = sin(t * 4.6) * 0.07 if motion else 0.0
	var n_arm: Vector3 = Vector3(-0.22, -near_sd * 0.14, near_sd * (-0.04 + 0.04 * sway))
	var n_fore: Vector3 = Vector3(-0.34 + 0.05 * sway, -near_sd * 0.18, near_sd * 0.12)
	var f_arm: Vector3 = Vector3(-0.18, -far_sd * 0.12, far_sd * (-0.12 + 0.04 * sway))
	var f_fore: Vector3 = Vector3(-0.28 + 0.05 * sway, -far_sd * 0.18, far_sd * 0.04)

	match page:
		"read":
			n_arm = Vector3(-0.28, -near_sd * 0.18, near_sd * (0.14 + 0.04 * sway + 0.04 * speak_w))
			n_fore = Vector3(-0.46 + 0.05 * sway, -near_sd * 0.16, near_sd * 0.24)
		"choose", "review":
			# 对称乖巧收拢胸前，零指向暗示
			n_arm = Vector3(-0.26, -near_sd * 0.28, near_sd * (-0.10 + 0.03 * sway))
			n_fore = Vector3(-0.44 + 0.04 * sway, -near_sd * 0.22, -near_sd * 0.08)
			f_arm = Vector3(-0.26, -far_sd * 0.28, far_sd * (-0.10 + 0.03 * sway))
			f_fore = Vector3(-0.44 + 0.04 * sway, -far_sd * 0.22, -far_sd * 0.08)
		"trace":
			n_arm = Vector3(-0.30, -near_sd * 0.20, near_sd * (0.22 + 0.04 * sway + beckon * 0.5))
			n_fore = Vector3(-0.56 + 0.05 * sway, -near_sd * 0.18, near_sd * (0.28 + beckon * 0.5))
		"play":
			if _study_toy_kind() == 3:
				n_arm = Vector3(-0.26, -near_sd * 0.26, near_sd * (-0.08 + 0.03 * sway))
				n_fore = Vector3(-0.42 + 0.04 * sway, -near_sd * 0.22, -near_sd * 0.06)
				f_arm = Vector3(-0.24, -far_sd * 0.24, far_sd * (-0.10 + 0.03 * sway))
				f_fore = Vector3(-0.40 + 0.04 * sway, -far_sd * 0.20, -far_sd * 0.06)
			else:
				n_arm = Vector3(-0.28, -near_sd * 0.16, near_sd * (0.30 + 0.04 * sway + beckon))
				n_fore = Vector3(-0.52 + 0.05 * sway, -near_sd * 0.16, near_sd * (0.36 + beckon * 0.7))
		"send", "award", "prize":
			var joy_w: float = sin(t * 6.4) * 0.10 if motion else 0.0
			n_arm = Vector3(-0.30, -near_sd * 0.16, near_sd * (0.48 + 0.04 * sway + joy_w))
			n_fore = Vector3(-0.58 + 0.05 * sway, -near_sd * 0.14, near_sd * (0.46 + joy_w))
			f_arm = Vector3(-0.28, -far_sd * 0.16, far_sd * (0.36 + 0.04 * sway - joy_w * 0.6))
			f_fore = Vector3(-0.52 + 0.05 * sway, -far_sd * 0.14, far_sd * (0.38 - joy_w * 0.6))

	_study_blend_bone(actor, near_prefix + "Arm", n_arm, calm)
	_study_blend_bone(actor, near_prefix + "ForeArm", n_fore, calm)
	_study_blend_bone(actor, far_prefix + "Arm", f_arm, calm)
	_study_blend_bone(actor, far_prefix + "ForeArm", f_fore, calm)
