extends "res://common/surface.gd"
## 视觉与命中都从同一张布局表读尺寸，按压、呼吸动画只改变外观。
const Signs=preload("res://common/trails/signs.gd")
const GuideUI=preload("res://common/guideway/signs.gd")
const Edge=preload("res://common/edge.gd")
const CORAL:=Color("#F66558")
const AQUA:=Color("#16AEA5")
const SKY:=Color("#4386CE")
const BERRY:=Color("#A75646")
const GOLD:=Color("#FFC136")
const WHITE:=Color.WHITE
const DARK:=Color("#6C4232")
var h
var boxes:Dictionary={}
var hit_box:=Rect2()
var hit_edge:=0
var phase:=0.0
var retained:Array=[]
var _redraws:=0

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_WM_SIZE_CHANGED]:
		retained.clear()
		_redraws+=1
		queue_redraw()

func refresh_controls() -> void:
	# 课堂里的三维玩具自行动画，文字、进度和按钮不变时只复用上一次的顶栏。
	# 领奖页在无弹窗、无按压且无星屑时按 15 Hz 量化光芒相位，避免每帧全屏重绘。
	# 任一瞬态（手指按压、角色开口、纪念章、设置、引导或星屑）结束后再刷新一次。
	var clean:bool=h.modal.is_empty() and h.pending.is_empty() and h.imprint_time<=0 and h.cue_left<=0 and h.swirls.is_empty() and not h.way.active()
	if clean and h.room in ["lesson","village"] and h.pressed in ["","lesson"] and not (h.motion and h.user.pref.voice and h.speaking()):
		var state:=[h.room,h.bounds,h.current.id,h.current.name,h.guide,h.step,h.total,h.user.pref.voice,h.echo_available(),h.toast]
		if retained==state:return
		retained=state
	elif clean and h.room=="award" and h.pressed.is_empty():
		var stand_active:bool=h.get("growth_stand")!=null and h.growth_stand.is_active()
		var tick15:int=floori(h.clock*15.0) if h.motion else 0
		var star_mask:int=0
		if h.world>=0 and h.world<h.user.pages.size():
			var lessons:Array=h.user.pages[h.world].lessons
			for i in mini(6,lessons.size()):
				if h.done(lessons[i].id):star_mask|=1<<i
		var in_trail:bool=h.in_trail()
		var trail_title:String=""
		var trail_stars:int=0
		if in_trail and not h.transformed:
			var st:Dictionary=h.trails.station()
			trail_title=str(st.get("title",""))
			trail_stars=h.trails.stars(h.user,st)
		var state:=[
			"award",h.bounds,h.motion,tick15,h.world,h.first_win,h.done_all,h.transformed,h.outfit,
			h.prize_tier,h.prize_open,stand_active,
			h.current.id,h.current.name,h.current.lesson_index,
			h.user.completed.size(),star_mask,
			h.next.world_index,h.next.world_name,h.next.name,
			h.in_lantern_course(),in_trail,trail_title,trail_stars,
			h.memory.remaining>0.0,h.memory.primary,h.memory.translation,
			h.story_remaining>0.0,h.story_line,h.toast
		]
		if retained==state:return
		retained=state
	else:retained.clear()
	_redraws+=1
	queue_redraw()

func _box(center:Vector2,w:float,height:float) -> Rect2:
	var size:=Vector2(w,height)
	return Rect2(center-size*.5,size)

func _key(tag:String,x:float,y:float,w:float=76,height:float=76) -> void:
	boxes[tag]=_box(Vector2(x,y),w,height)

func _layout(overlay:=true) -> void:
	boxes.clear()
	if overlay and h.modal!="":
		if h.modal=="settings":
			_key("times",411,137,180,71)
			if h.room=="home":_key("companions",820,137,157,71)
			_key("close",952,137)
			for i in 4:_key("switch/"+str(i),640,247+87*i,536,72)
			if h.echo!=null:
				_key("family",433,612,183,66)
				_key("mic_settings",640,612,194,66)
				_key("close_more",847,612,183,66)
			else:
				_key("close_more",786,613,241,67)
				_key("family",494,613,241,67)
		elif h.modal=="companions":
			if h.return_settings:_key("settings_back",216,143,85,84)
			_key("close",1064,143,84,84)
			for i in 4:_key("person/"+str(i),304+224*i,351,202,224)
			_key("use_partner",831,551,339,84)
			_key("close_more",449,551,325,84)
		elif h.modal=="stamps":
			_key("close",1118,101,86,84)
			_key("left",120,342,89,144)
			_key("right",1160,342,89,144)
			var n:int=mini(6,h.user.pages.size()-6*h.sticker_page)
			for i in n:
				var width:=mini(3,n-(i/3)*3)
				var x:=640+308*(i%3-(width-1)*.5)
				_key("stamp/"+str(6*h.sticker_page+i),x,344 if n<=3 else 245+(i/3)*195,278,170)
			if h.sticker_index>=0:_key("stamp_island",1000,598,214,79)
		elif h.modal=="rest":
			_key("close",798,545,275,82)
			_key("stretch",473,545,275,82)
		elif h.modal=="times":
			_key("settings_back",292,167,88,86)
			_key("close",988,167,82,84)
			for i in 4:_key("minutes/"+str(i),484+(i%2)*312,329+113*(i/2),283,88)
		elif h.modal in ["unsaved","quit_unsaved"]:
			_key("close",474,411,286,87)
			_key("retry_save",806,411,286,87)
			_key("discard",640,543,485,73)
		elif h.modal=="privacy":
			_key("settings_back",423,555,213,77)
			_key("consent",766,555,383,77)
		elif h.modal=="echo":
			_key("close",1004,133,80,80)
			_key("listen",460,478,246,103)
			_key("speak",800,478,341,103)
		elif h.modal in ["paths","station"]:
			Signs.layout(self,h.modal=="paths")
		elif h.modal=="compass":GuideUI.layout(self)
		elif h.modal=="family":
			if h.can_travel():_key("trails",373,111,225,71)
			_key("settings_back",198,111,84,84)
			_key("previous_plan",369,611,190,72)
			_key("next_plan",911,611,190,72)
			if h.can_duet():_key("duet",640,607,310,80)
			_key("close",1084,111,84,84)
		else:
			_key("close",488,466,248,84)
			_key("quit" if h.modal=="quit" else "leave",792,466,248,84)
		return
	match h.room:
		"home":
			_key("travel",640,364,392,108)
			_key("free",640,505,282,79)
			_key("settings",1217,59,80,80)
			if h.passport.serial>0:_key("companions",1052,59,192,76)
			_key("book",127,59,206,76)
			if h.way.available(h):_key("compass",127,147,206,68)
			if h.warmup_script!=null:_key("warmup",1096,281,224,82)
			_key("hero",232,404,303,490)
			_key("buddy",1043,484,289,254)
		"island","atlas","collection":
			_key("back",62,59,82,82)
			_key("left",56,367,86,138)
			_key("right",1224,367,86,138)
			if h.room=="island":
				_key("pages",1113,58,152,72)
				if h.book_script!=null:_key("tale",186,58,140,72)
				_key("wish",640,62,750 if h.story_remaining>0 else 460,102)
				_key("settings",1224,58)
				if h.coach_script!=null:
					_key("buddy",145,544,165,146)
					_key("coach",166,659,238,68)
				else:_key("buddy",145,566,165,166)
				if h.field_script!=null:_key("outing",1053,649,248,82)
				var pts:Array=h.island.centers()
				for i in pts.size():
					_key("node/"+str(i),pts[i].x,pts[i].y+15,183,139)
			elif h.room=="atlas":
				_key("home",1217,59)
				if h.lantern_script!=null:_key("lantern",280,656,294,78)
				if h.voyage_script!=null:_key("voyage",1000,656,294,78)
				if h.invention_script!=null:_key("invention",640,656,294,78)
				for i in 6:
					var j:int=h.atlas_page*6+i
					if j<h.user.pages.size():
						_key("world/"+str(j),282+(i%3)*358,248+(i/3)*245,326,213)
			else:
				if h.can_duet() and h.memory.remaining<=0:_key("family",243,60,222,75)
				if h.field_script!=null:_key("stamps",1149,60,192,75)
				_key("outfit",323,636,287,72)
				_key("town",621,636,258,72)
				_key("buddy",562,468,209,230)
				_key("visit",935,630,296,70)
				for i in 6:
					var item:Dictionary=h.user.pages[h.preview_world].lessons[i]
					if h.done(item.id):_key("remember/"+str(i),749,187+i*66,68,64)
					_key("learn/"+str(i),934,187+i*66,438,64)
		"lesson","village":
			_key("back",59,48,82,84)
			_key("settings",1220,48,82,84)
			_key("hint",1117,48,92,86)
			if h.echo_available():
				_key("echo",1015,48,90,84)
				_key("hint_alt",540,48,843,84)
			else:_key("hint_alt",586,48,935,84)
		"award":
			_key("memo",456,270,105,117)
			var stand_active:bool=h.get("growth_stand")!=null and h.growth_stand.is_active()
			if h.prize_tier==0 and not stand_active:_key("memo_big",640,265,205,192)
			if h.prize_tier>0:
				_key("gift",640,265,216,196)
				if h.prize_open:_key("bring",832,273,146,100)
			_key("map",458,591,104,90)
			_key("again",586,591,105,90)
			_key("forward",775,590,235,87)
			_key("buddy",1061,483,240,231)
			_key("hero",230,391,275,445)

func _edge_flags(tag:String) -> int:
	return Edge.mask(h.room,h.modal,tag)

func hit_rect(tag:String) -> Rect2:
	return Edge.expand(boxes[tag],h.bounds,_edge_flags(tag))

func hit(p:Vector2) -> String:
	_layout()
	hit_box=Rect2()
	hit_edge=0
	for tag in boxes:
		var flags:=_edge_flags(tag)
		var box:=Edge.expand(boxes[tag],h.bounds,flags)
		if Edge.contains(box,p,flags):
			# 两个关闭入口的动作名相同。记下实际按中的那一块，不能跨按钮确认。
			hit_box=box
			hit_edge=flags
			return {"close_more":"close","hint_alt":"hint","memo_big":"memo"}.get(tag,tag)
	if h.modal=="" and h.room in ["lesson","village"] and p.y>=96:return "lesson"
	return ""

func _down(key:String) -> bool:
	if h.pressed!=key or not boxes.has(key):return false
	var flags:=_edge_flags(key)
	return Edge.contains(Edge.expand(boxes[key],h.bounds,flags),h.finger,flags)

func _area(key:String) -> Rect2:
	var r:Rect2=boxes[key]
	if _down(key):r.position.y+=4
	return r

func _icon(key:String,center:Vector2,side:float) -> void:
	pic("res://common/pins/"+key+".png",_box(center,side,side))

func _path(points:Array,tint:Color,w:float) -> void:
	draw_polyline(PackedVector2Array(points),tint,w,true)
	for pt in points:draw_circle(pt,w*.48,tint,true,-1,true)

func _circle(key:String,fg:Color=CORAL,bg:Color=cream,r:float=34) -> void:
	var p:=_area(key).get_center()
	plate(_box(p,r*2,r*2),bg,r,3 if _down(key) else 6,Color("#FFFDF4"),3)
	match key:
		"left","back","right","settings_back":
			var d:=-1.0 if key=="right" else 1.0
			_path([p+Vector2(6*d,-13),p-Vector2(7*d,0),p+Vector2(6*d,13)],fg,9)
		"close":
			for s in [-1,1]:_path([p+Vector2(-10,10*s),p+Vector2(10,-10*s)],fg,8)
		"settings":
			for i in 8:draw_circle(p+Vector2.from_angle(i*PI*.25)*15,5.4,fg,true,-1,true)
			draw_circle(p,16,fg,true,-1,true)
			draw_circle(p,7.2,bg,true,-1,true)
		"hint","memo":_icon("1f50a",p,45)
		"echo":_icon("1f3a4",p,46)
		"home":_icon("1f3e1",p,49)
		"map":_icon("1f5fa",p,50)
		"again":
			draw_arc(p,15,-PI*.39,PI*1.25,30,fg,7,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-17,-21),p+Vector2(-3,-7),p+Vector2(-21,-3)]),fg)

func _pill_icon(key:String,text:String,id:String,c:Color,size:int=31,fc:Color=ink) -> void:
	var r:=_area(key)
	var rad:=r.size.y*.5
	plate(r,c,rad,4 if _down(key) else 7,WHITE,3)
	var d:=r.size.y*.72
	_icon(id,Vector2(r.position.x+rad+3,r.get_center().y),d)
	label(text,r.get_center()+Vector2(rad*.68,0),size,fc,r.size.x-d-34)

func _headline(text:String,w:float=458) -> void:
	var r:=_box(Vector2(640,62),w,79)
	plate(r,cream,42,7,WHITE,4)
	label(text,r.get_center(),39,ink,w-54)
	for side in [-1,1]:star(Vector2(640+side*(w*.5-9),57),15,GOLD)

func _note() -> void:
	if h.toast=="" or h.modal!="":return
	var y:=622.0 if h.room not in ["lesson","village"] else 150.0
	if h.room=="collection":y=110.0
	var width:=clampf(font.get_string_size(h.toast,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x+68,180,700)
	plate(_box(Vector2(640,y),width,62),Color("#813F35EF"),31,0,WHITE,2)
	label(h.toast,Vector2(640,y),28,WHITE,width-34)

func _pips(current:int,amount:int,origin:Vector2) -> void:
	for i in amount:
		var x:=origin.x+(i-(amount-1)*.5)*25
		var selected:=i==current
		draw_circle(Vector2(x,origin.y+1),9 if selected else 6,Color(.42,.24,.13,.25),true,-1,true)
		draw_circle(Vector2(x,origin.y-1),9 if selected else 6,accent if selected else WHITE,true,-1,true)

func _home() -> void:
	_circle("settings",accent)
	_pill_icon("book","星星册","1f31f",cream,29)
	if boxes.has("compass"):GuideUI.home(self)
	if boxes.has("companions"):
		var seat:int=h.passport.slot
		_pill_icon("companions",h.Passport.LABELS[seat],h.Passport.ICONS[seat],cream,26)
	var move:=sin(phase*1.72)*3.8
	var title:=_box(Vector2(640,172+move),661,219)
	pic("res://"+h.subject+"/logo.svg",title)
	if h.motion:
		for offset in [Vector2(-298,23),Vector2(58,-85),Vector2(265,49)]:
			var radius:float=1.4+7.7*pow(maxf(0,sin(phase*2.1+offset.x)),4)
			star(title.get_center()+offset,radius,WHITE)
	var main:=_area("travel")
	plate(main.grow(6),Color("#FFCB63"),62,7,Color("#FFF2BF"),4)
	plate(main,accent,56,3,WHITE,3)
	var p:=main.get_center()
	draw_circle(p+Vector2(-139,0),40,cream,true,-1,true)
	_icon(h.style[5],p+Vector2(-139,0),59)
	var label_main:String=h.style[0]
	var next_step:String=h.progress_hint(h.next.id)
	if not h.user.last.is_empty():
		label_main="接着玩" if not next_step.is_empty() or h.user.completed.size()<h.user.course.size() else "再玩一遍"
	label(label_main,p+Vector2(8,-14),42,Color("#99452C"),205)
	label(label_main,p+Vector2(8,-17),42,WHITE,205)
	plate(_box(p+Vector2(9,27),210,31),cream,16,0,WHITE,0)
	if next_step.is_empty():next_step=str(h.user.completed.size())+"/"+str(h.user.course.size())
	label(h.next.name+" · "+next_step,p+Vector2(9,27),21,ink,191)
	var arrow:=p+Vector2(147+sin(phase*3)*3,0)
	draw_circle(arrow,27,Color(1,1,1,.17),true,-1,true)
	_path([arrow+Vector2(-5,-11),arrow+Vector2(6,0),arrow+Vector2(-5,11)],WHITE,7)
	_pill_icon("free",h.user.extra.name,h.style[6],cream,32)
	if boxes.has("warmup"):
		# 气泡跟着旅伴，保留原有正课按键的大小和位置。
		var tail:=_area("warmup").get_center()+Vector2(-24,35)
		draw_colored_polygon(PackedVector2Array([tail+Vector2(-17,0),tail+Vector2(11,0),tail+Vector2(-20,25)]),WHITE)
		_pill_icon("warmup","小手热身",h.warmup.icon,Color("#D5F8F2"),29)

func _island() -> void:
	_circle("back",accent)
	_circle("settings",accent)
	_pill_icon("pages","选岛","1f5fa",cream,25)
	if boxes.has("tale"):_pill_icon("tale","读书","1f4d6",Color("#FFE4A7"),25)
	var page:Dictionary=h.user.pages[h.world]
	if h.story_remaining>0 and not h.story_line.is_empty():
		plate(_box(Vector2(640,60),756,100),cream,45,6,WHITE,4)
		label(page.name,Vector2(640,39),31,accent,475)
		label(h.story_line,Vector2(640,82),26,ink,713)
	else:
		_headline(page.name)
	var pts:Array=h.island.centers()
	for i in pts.size():
		var key:="node/"+str(i)
		var here:Vector2=pts[i]
		var lesson:Dictionary=page.lessons[i]
		var complete:bool=h.done(lesson.id)
		var suggested:bool=lesson.id==h.next.id and not complete
		if _down(key):here.y+=4
		if suggested:
			var halo:=51+3*sin(phase*3.8)
			draw_circle(here,halo+4,Color(1,.95,.49,.53),true,-1,true)
			draw_arc(here,halo,0,TAU,54,Color("#FFFDD5"),4,true)
		h.emblems.place(self,i,here)
		if suggested:
			var arrow:=here-Vector2(0,59+5*sin(phase*4.4))
			_path([arrow+Vector2(-11,-4),arrow+Vector2(0,5),arrow+Vector2(11,-4)],WHITE,12)
			_path([arrow+Vector2(-11,-4),arrow+Vector2(0,5),arrow+Vector2(11,-4)],CORAL,7)
	_circle("left",accent,cream,37)
	_circle("right",accent,cream,37)
	var bar:=_box(Vector2(640,664),399,53)
	plate(bar,cream,28,4,WHITE,2)
	label("第 "+str(h.world+1)+" / "+str(h.user.pages.size())+" 岛",Vector2(543,664),23,ink,160)
	for i in 6:star(Vector2(666+i*30,664),12.4,GOLD if h.done(page.lessons[i].id) else Color("#DDCCAD"))
	if boxes.has("coach"):
		var got:bool=h.user.taught_here.has(page.id)
		_pill_icon("coach","小老师","1f3c6" if got else h.coach[1],Color("#FFE097") if got else Color("#CCF5F5"),30)
	if boxes.has("outing"):
		_pill_icon("outing",h.workshop[0],h.workshop[1],accent,32,WHITE)
		if h.user.souvenirs.has(page.id):_seal(_area("outing").end-Vector2(12,64),23,h.world)

func _atlas() -> void:
	_headline("想去哪座岛？")
	_circle("back",accent)
	_circle("home",accent)
	_circle("left",accent,cream,37)
	_circle("right",accent,cream,37)
	for i in 6:
		var j:int=h.atlas_page*6+i
		if j>=h.user.pages.size():break
		var r:=_area("world/"+str(j))
		var page:Dictionary=h.user.pages[j]
		plate(r,cream,28,8,accent if h.world==j else WHITE,4)
		var p:=r.position
		var img:=Rect2(p+Vector2(10,10),Vector2(306,139))
		var file:String="res://"+h.subject+"/cards/%02d.webp"%(j+1)
		if ResourceLoader.exists(file):pic(file,img)
		plate(_box(p+Vector2(41,37),54,44),accent,24,3,WHITE,2)
		label(str(j+1),p+Vector2(41,37),24,WHITE)
		if h.user.souvenirs.has(page.id):_seal(p+Vector2(285,38),24,j)
		if h.user.taught_here.has(page.id):
			draw_circle(p+Vector2(42,115),25,cream,true,-1,true)
			_icon("1f3c6",p+Vector2(42,115),41)
		label(page.name,p+Vector2(120,177),29,ink,194)
		star(p+Vector2(239,177),17,GOLD)
		label(str(h.user.marks(j).count(true))+"/6",p+Vector2(282,177),24,BERRY,51)
	_pips(h.atlas_page,ceili(h.user.pages.size()/6.0),Vector2(640,124))
	if boxes.has("invention"):_pill_icon("invention",h.invention.name,h.invention.icon,Color("#FFE1DF"),32)
	if boxes.has("lantern"):_pill_icon("lantern",h.LightPlan.TITLE,"1f52e",Color("#C4F5F4"),32)
	if boxes.has("voyage"):_pill_icon("voyage",h.voyage.name,h.voyage.icon,Color("#FFDE9F"),32)

func _lesson() -> void:
	_circle("back",accent)
	_circle("settings",accent)
	_circle("hint",accent,cream,35)
	var has_count:bool=h.total>0
	var offset:=98 if boxes.has("echo") else 0
	if offset>0:_circle("echo",accent,cream,35)
	var board:=Rect2(217,13,(840 if not has_count else 666)-offset,70)
	plate(board,cream,34,4,WHITE,3)
	var tip:=board.position+Vector2(3,34)
	draw_colored_polygon(PackedVector2Array([tip+Vector2(5,-11),tip+Vector2(-15,5),tip+Vector2(7,10)]),cream)
	var title:String=h.guide if not h.guide.is_empty() else h.current.name
	if h.imprint_time>0:
		var seal_name:String=h.stamps[h.user.pages[h.world].id][0]
		var bump:float=sin(clampf((3.2-h.imprint_time)/.45,0,1)*PI)*8 if h.motion else 0
		_seal(board.position+Vector2(57,34),29+bump,h.world)
		label("收到了「"+seal_name+"」纪念章",board.get_center()+Vector2(32,0),32,ink,board.size.x-136)
	else:label(title,board.get_center(),34,ink,board.size.x-44)
	if has_count:
		var here:=Vector2(970-offset,48)
		plate(_box(here,149,61),cream,32,4,WHITE,3)
		if h.current.id=="tale":_icon("1f4d6",here-Vector2(41,0),41)
		elif h.current.id=="lantern":_icon("1f52e",here-Vector2(41,0),41)
		elif h.current.id=="coach":_icon("1f3c6" if h.user.taught_here.has(h.current.world_id) else h.coach[1],here-Vector2(41,0),41)
		elif h.current.id=="duet":_icon(h.duet[1],here-Vector2(41,0),41)
		elif h.current.id=="voyage":_icon(h.voyage.icon,here-Vector2(41,0),41)
		elif h.current.id=="warmup":_icon(h.warmup.icon,here-Vector2(41,0),41)
		elif h.current.id=="invention":_icon(h.invention.icon,here-Vector2(41,0),41)
		else:star(here-Vector2(41,0),18,GOLD)
		label(str(h.step)+"/"+str(h.total),here+Vector2(19,0),27,ink,81)
	if not h.user.pref.voice:
		var spot:=_area("hint").get_center()
		_path([spot-Vector2(15,16),spot+Vector2(15,16)],CORAL,5)
	elif h.speaking() and h.motion:
		var spot:=_area("hint").get_center()
		draw_arc(spot,37+sin(phase*10)*2,0,TAU,48,Color("#FFF9A2"),3,true)

func _collection() -> void:
	_circle("back",accent)
	_circle("left",accent,cream,37)
	_circle("right",accent,cream,37)
	var count:int=h.user.completed.size()
	if h.memory.remaining>0:
		plate(_box(Vector2(640,60),796,98),cream,43,6,WHITE,4)
		if h.memory.translation.is_empty():label(h.memory.primary,Vector2(640,60),31,ink,736)
		else:
			label(h.memory.primary,Vector2(640,42),32,accent,743)
			label(h.memory.translation,Vector2(640,81),25,ink,743)
	else:_headline("星星册    "+str(count)+" / "+str(h.user.course.size()),480)
	if boxes.has("family"):_pill_icon("family","亲子时光",h.duet[1],Color("#FFDE9F"),28)
	if boxes.has("stamps"):
		var slot:=_area("stamps")
		plate(slot,cream,38,5,WHITE,3)
		_seal(slot.get_center()-Vector2(56,0),25,h.preview_world)
		label("纪念章",slot.get_center()+Vector2(26,0),28,ink,115)
	var page:Dictionary=h.user.pages[h.preview_world]
	_pill_icon("outfit","试试新裙子","2728",cream,28)
	_pill_icon("town","我的小镇","1f3e1",Color("#FFDE9F"),29)
	plate(_box(Vector2(935,362),468,466),cream,34,8,WHITE,4)
	for i in 6:
		var item:Dictionary=page.lessons[i]
		var r:=_area("learn/"+str(i))
		var n:=int(h.user.completed.get(item.id,0))
		var p:=r.position
		if _down("learn/"+str(i)) or i%2==0:
			plate(r.grow(-2),Color("#FFE7BA") if _down("learn/"+str(i)) else Color("#FFF0C9"),22,0,WHITE,0)
		var playing:bool=h.memory.selected==item.id
		if n>0:
			draw_circle(p+Vector2(34,32),27,accent if playing else WHITE,true,-1,true)
			if playing:draw_arc(p+Vector2(34,32),28,0,TAU,35,WHITE,2)
		star(p+Vector2(34,32),21 if n else 18,GOLD if n>0 else Color("#E6CDA9"))
		label(item.name,p+Vector2(168,32),27,ink,210)
		var action:String=h.progress_hint(item.id)
		if action.is_empty():action="玩了 "+str(n)+" 次" if n else "去玩"
		label(action,p+Vector2(342,32),22,accent if n else BERRY,117)
		_path([p+Vector2(405,25),p+Vector2(412,32),p+Vector2(405,39)],accent,4)
	label("第 "+str(h.preview_world+1)+" 岛  "+page.name,Vector2(935,567),28,ink,392)
	_pill_icon("visit","去这座岛","1f5fa",accent,27,WHITE)
	plate(_box(Vector2(558,189),208,54),cream,27,5)
	label(h.Cast.NAMES[h.guest],Vector2(558,189),27,ink,190)

func _award() -> void:
	var title:="拿到一颗星！" if h.first_win else "又完成啦！"
	if h.first_win and h.user.full(h.world):title="整座岛都亮啦！"
	if h.done_all:title="点亮整个小镇！"
	var p:=Vector2(640,352)
	plate(_box(p,572,504),cream,62,13,Color("#FFDB81"),9)
	plate(_box(Vector2(640,115),485,91),accent,47,7,WHITE,4)
	label(title,Vector2(640,115),40,WHITE,441)
	var wave:=3.5*sin(phase*3.2)
	var big:=Vector2(640,270+wave)
	if h.motion:
		for i in 12:
			var dir:=Vector2.from_angle(i*PI/6.0+phase*.24)
			_path([big+dir*85,big+dir*(100+4*sin(i+phase*1.8))],Color("#FFE3A1"),8)
	var stand_active:bool=h.get("growth_stand")!=null and h.growth_stand.is_active()
	if h.prize_tier>0:
		var here:=Vector2(640,265)
		plate(_box(here,189,189),WHITE,95,6,GOLD,5)
		# 立体礼物由独立的透明视口叠在这里，周围留出翻动盒盖和旋转玩具的空间。
		if h.prize_open:
			var r:=_area("bring")
			if _down("bring"):r.position.y+=3
			plate(r,AQUA,33,6,WHITE,4)
			_icon("1f3e1",r.get_center()-Vector2(0,16),51)
			label("带去小镇",r.get_center()+Vector2(0,25),25,WHITE,126)
			label(h.gift_label(),Vector2(640,387),33,ink,456)
		else:
			star(Vector2(813,266-wave),28,GOLD)
			label("点点礼盒",Vector2(640,387),32,accent,420)
	elif stand_active:
		# 成长展台激活时与礼盒台共用静态净圆底，不绘制浮动二维大徽章与角星避免叠画穿帮。
		plate(_box(Vector2(640,265),189,189),WHITE,95,6,GOLD,5)
		label(h.current.name,Vector2(640,387),34,ink,459)
	else:
		plate(_box(big,164,164),WHITE,82,5,GOLD,5)
		if h.badges!=null:h.badges.draw(self,h.current,big,144.0)
		else:_icon("1f31f",big,148)
		star(big+Vector2(60,54),35,WHITE)
		star(big+Vector2(60,54),29,GOLD)
		label(h.current.name,Vector2(640,387),34,ink,459)
	_circle("memo",accent,WHITE,36)
	label("听一听",Vector2(456,326),22,ink,109)
	for i in 6:
		var x:=465+70*i
		var active:bool=i==h.current.lesson_index
		var ticked:bool=h.done(h.user.pages[h.world].lessons[i].id)
		if active:draw_circle(Vector2(x,448),30,Color("#FFE799"),true,-1,true)
		star(Vector2(x,448),24 if active else 20,GOLD if ticked else Color("#E1D2AF"))
	var desc:String="收集了 "+str(h.user.completed.size())+" 颗星星"
	if h.transformed:desc=h.Cast.LOOK_NAMES[h.outfit]+"来啦！"
	elif h.done_all:desc="快去星星册看看吧"
	elif h.user.full(h.world):desc="下一站  "+h.next.world_name
	elif not h.first_win:desc="下一关  "+h.next.name
	if h.in_trail() and not h.transformed:desc=h.trails.station().title+" · 已点亮 %d 颗星星"%h.trails.stars(h.user,h.trails.station())
	if h.memory.remaining>0:
		if h.memory.translation.is_empty():label(h.memory.primary,Vector2(640,509),26,ink,503)
		else:
			label(h.memory.primary,Vector2(640,492),28,accent,503)
			label(h.memory.translation,Vector2(640,526),22,ink,503)
	elif h.story_remaining>0 and not h.story_line.is_empty():
		# 保留原文的问号、句号和感叹号。两句故事各占一行。
		var line:=String(h.story_line)
		var cut:=0
		for n in line.length():
			if line[n] in ["。","？","！"]:
				cut=n+1
				break
		if cut>0 and cut<line.length():
			label(line.left(cut),Vector2(640,495),23,ink,480)
			label(line.substr(cut),Vector2(640,526),23,ink,480)
		else:
			label(line,Vector2(640,511),23,ink,500)
	else:
		label(desc,Vector2(640,513),27,ink,492)
	_circle("map",accent,cream,43)
	_circle("again",accent,cream,43)
	var advance:="看星星册" if h.done_all else ("下一座岛" if h.next.world_index!=h.world else "下一关")
	if h.in_lantern_course():advance="看心愿灯"
	elif h.in_trail():advance="回到小路"
	pill(_area("forward"),advance,accent,34)

func _settings() -> void:
	plate(_box(Vector2(640,355),694,574),cream,43,9,WHITE,6)
	label("小镇设置",Vector2(640,137),39,ink)
	_circle("close",accent,WHITE,31)
	var pause_label:String="小憩提醒" if h.user.break_minutes==0 else str(h.user.break_minutes)+" 分钟休息"
	pill(_area("times"),pause_label,Color("#FFE6B6"),25,ink)
	if boxes.has("companions"):pill(_area("companions"),"换旅伴",Color("#FFD6DC"),26,ink)
	for i in 4:
		var here:Vector2=boxes["switch/"+str(i)].get_center()
		var on:bool=h.user.pref[h.Journal.OPTIONS[i]]
		plate(_box(here,565,75),Color("#FFF0D6"),32,0,WHITE,1)
		var text:String=["语音引导","触摸音效","自然声景","角色动态"][i]
		label(text,here-Vector2(153,0),29,ink,154)
		var point:=here+Vector2(178,0)
		var fill:=AQUA if on else Color("#A99F93")
		plate(_box(point,126,52),fill,27,3,WHITE,2)
		var dir:=1 if on else -1
		draw_circle(point+Vector2(dir*35,0),19,WHITE,true,-1,true)
		label("开" if on else "关",point-Vector2(dir*18,0),24,WHITE)
	var status:="进入学习时，自然声会自动停下"
	if h.room=="lesson" and not h.current.is_empty():status=h.current.goal
	label(status,Vector2(640,555),24,ink,601)
	if h.echo!=null:
		pill(_area("mic_settings"),"关闭话筒" if h.echo_on else "回声话筒",AQUA if h.echo_on else Color("#FFD9EA"),27,WHITE if h.echo_on else ink)
	pill(_area("family"),"亲子时光",Color("#FFDE9F"),29,ink)
	pill(_area("close_more"),"继续玩",accent,30)

func _companions() -> void:
	plate(_box(Vector2(640,360),945,536),cream,55,9,WHITE,5)
	if h.return_settings:_circle("settings_back",accent,WHITE,30)
	_circle("close",accent,WHITE,31)
	label("谁来小镇玩？",Vector2(640,147),40,ink,659)
	label("每个旅伴都有自己的星星、作品和玩具",Vector2(640,205),25,BERRY,790)
	for i in 4:
		var card:=_area("person/"+str(i))
		var p:=card.get_center()
		var chosen:bool=i==h.partner
		var c:=Color(h.Passport.TINT[i])
		var seats:int=h.counts[i]
		plate(card,c.lightened(.69) if chosen else Color("#FFF1CF"),40,8,c if chosen else WHITE,6)
		draw_circle(p-Vector2(0,37),53,WHITE,true,-1,true)
		_icon(h.Passport.ICONS[i],p-Vector2(0,37),82)
		label(h.Passport.LABELS[i],p+Vector2(0,38),31,ink,170)
		if seats>=0:
			star(p+Vector2(-29,78),16,GOLD)
			label(str(seats),p+Vector2(17,78),25,BERRY,77)
		else:label("暂时打不开" if seats==-2 else "新旅行册",p+Vector2(0,78),23,BERRY,150)
		if h.passport.slot==i:
			plate(_box(p+Vector2(53,-92),88,41),accent,20,2,WHITE,2)
			label("当前",p+Vector2(53,-92),22,WHITE)
	pill(_area("close_more"),"先不换",Color("#FFE4B4"),31,ink)
	var text:String="接着玩" if h.partner==h.passport.slot else "换到"+h.Passport.LABELS[h.partner]
	var bad:bool=h.counts[h.partner]==-2
	pill(_area("use_partner"),"请选其他图案" if bad else text,Color("#A38E9D") if bad else accent,32)
	label("原来的内容已保留，请家长稍后重试" if bad else "换一本不会删除原来的进度",Vector2(640,484),23,BERRY,667)

func _seal(center:Vector2,radius:float,index:int) -> void:
	var tint:Color=[CORAL,AQUA,SKY,Color("#A574DE")][index%4]
	for i in 12:
		var p:=center+Vector2.from_angle(i*PI/6.0)*radius*.85
		draw_circle(p,radius*.27,WHITE,true,-1,true)
	draw_circle(center,radius*.97,WHITE,true,-1,true)
	draw_circle(center,radius*.85,tint,true,-1,true)
	draw_arc(center,radius*.70,0,TAU,40,Color("#FFE09D"),radius*.065,true)
	star(center,radius*.57,Color("#FFEC8C"))

func _stamps() -> void:
	# 同一张小岛原画，在地图中是目的地，在旅行册里是盖过章的纪念票。
	plate(_box(Vector2(640,360),1088,606),cream,52,10,WHITE,6)
	_circle("close",accent,WHITE,33)
	_circle("left",accent,cream,36)
	_circle("right",accent,cream,36)
	label("我的纪念章",Vector2(640,106),40,ink,460)
	var count:int=h.user.souvenirs.size()
	plate(_box(Vector2(269,102),177,52),Color("#FFE6A9"),24,2,WHITE,2)
	_seal(Vector2(209,102),22,h.sticker_page)
	label(str(count)+" / "+str(h.user.pages.size()),Vector2(289,102),26,ink,112)
	_pips(h.sticker_page,ceili(h.user.pages.size()/6.0),Vector2(925,102))
	for i in 6:
		var j:int=h.sticker_page*6+i
		if j>=h.user.pages.size():break
		var page:Dictionary=h.user.pages[j]
		var done:bool=h.user.souvenirs.has(page.id)
		var selected:bool=h.sticker_index==j
		var r:=_area("stamp/"+str(j))
		var p:=r.get_center()
		plate(r,WHITE if done else Color("#F8E8CE"),22,5,accent if selected else WHITE,5 if selected else 2)
		var image_area:=_box(p-Vector2(0,17),252,114)
		pic("res://"+h.subject+"/cards/%02d.webp"%(j+1),image_area,WHITE if done else Color(1,.94,.88,.38))
		# 两侧的齿孔和票号都随按压移动。
		for side in [-1,1]:
			for slot in 6:draw_circle(p+Vector2(135*side,-48+slot*19),4,cream,true,-1,true)
		plate(_box(p-Vector2(98,54),48,36),accent if done else BERRY,17,2,WHITE,2)
		label(str(j+1),p-Vector2(98,54),21,WHITE)
		if done:
			_seal(p+Vector2(89,11),34,j)
			_icon("1f50a",p+Vector2(-100,60),32)
		else:
			plate(_box(p-Vector2(0,13),150,47),cream,22,3,WHITE,2)
			label(h.workshop[0],p-Vector2(0,13),24,BERRY,138)
		label(h.stamps[page.id][0] if done else page.name,p+Vector2(0,60),26,ink,200)
	if h.sticker_index<0:
		var cue:String="点一枚纪念章，听听岛上的故事" if count else "去岛上的"+h.workshop[0]+"，收集第一枚纪念章吧"
		label(cue,Vector2(640,597),30,BERRY,890)
	else:
		var item:Dictionary=h.user.pages[h.sticker_index]
		var earned:bool=h.user.souvenirs.has(item.id)
		var words:String=h.stamps[item.id][1] if earned else "去"+item.name+"的"+h.workshop[0]+"，收集这枚章吧"
		plate(_box(Vector2(532,598),674,79),Color("#FFEDC3"),32,0,WHITE,2)
		label(words,Vector2(532,598),29,ink,633)
		_pill_icon("stamp_island","去小岛","1f5fa",accent,28,WHITE)

func _times() -> void:
	plate(_box(Vector2(640,355),796,507),cream,48,9,WHITE,5)
	_circle("settings_back",accent,WHITE,31)
	_circle("close",accent,WHITE,31)
	label("小憩提醒",Vector2(640,167),39,ink)
	label("想让小镇过多久提醒一次？",Vector2(640,234),29,ink,680)
	for i in 4:
		var minutes:int=h.Journal.BREAKS[i]
		var selected:bool=minutes==h.user.break_minutes
		var text:="不提醒" if i==0 else str(minutes)+" 分钟"
		pill(_area("minutes/"+str(i)),text,accent if selected else Color("#FFE7BC"),32,WHITE if selected else ink)
	label("只计算前台游玩时间，在操作停下时提醒。",Vector2(640,525),24,ink,701)
	label("休息时会暂停游戏，回来可以接着玩。",Vector2(640,563),24,ink,701)

func _rest() -> void:
	var page:Dictionary=h.user.pages[h.rest_page]
	var idea:Dictionary=h.family[page.id]
	plate(_box(Vector2(640,360),916,534),cream,57,12,WHITE,6)
	_icon("1f308",Vector2(640,164),109)
	label("一起歇一会儿吧",Vector2(640,243),42,ink)
	label("放下屏幕，和家人玩「"+idea.title+"」",Vector2(640,311),31,accent,784)
	plate(_box(Vector2(640,406),805,134),Color("#FFEDC9"),34,0,WHITE,2)
	label(idea.get("do",""),Vector2(640,382),28,ink,752)
	label(idea.get("ask",""),Vector2(640,431),26,BERRY,745)
	pill(_area("stretch"),"换个小游戏",Color("#FFDF9B"),30,ink)
	pill(_area("close"),"接着玩",accent,33)

func _guide_glow() -> void:
	if h.cue_left<=0 or h.modal!="" or not h.motion:return
	var id:String=h.cue_button
	if id=="atlas":id="world/"+str(h.atlas_page*6)
	if id=="stars":
		for i in 6:
			var key:="remember/"+str(i)
			if boxes.has(key):
				id=key
				break
	if not boxes.has(id):return
	var key_area:Rect2=boxes[id]
	var travel:float=sin(h.cue_left*4.0)
	var p:=key_area.get_center()+Vector2(key_area.size.x*.44+travel*5,0)
	star(p,22.0+travel*2.0,WHITE)
	star(p,17.0+travel*2.0,GOLD)

func _unsaved() -> void:
	plate(_box(Vector2(640,360),822,546),cream,51,11,WHITE,5)
	_icon("1f3e1" if h.room=="village" else h.style[5],Vector2(640,167),102)
	label("修改还没存好",Vector2(640,249),42,ink,680)
	var issue:="可以留在这里，请家长腾出一点空间再保存。"
	if h.modal=="quit_unsaved":
		issue="原来的旅行册未被覆盖，退出后将丢失本次新进度。" if h.user.blocked else "请家长先腾出空间。现在退出会丢失没存好的进度。"
	label(issue,Vector2(640,315),26,ink,719)
	pill(_area("close"),"继续玩",accent,32)
	pill(_area("retry_save"),"重试保存",AQUA,29)
	var action:="长按放弃新进度并退出" if h.modal=="quit_unsaved" else "按住放弃未保存的修改"
	if h.discard_hold>=1.6:action="松手放弃，滑开取消"
	pill(_area("discard"),action,Color("#FFE2B9"),26,ink)
	if h.discard_hold>0:
		_path([Vector2(427,590),Vector2(428+425*minf(1,h.discard_hold/1.6),590)],CORAL,7)

func _confirm() -> void:
	var quit:bool=h.modal=="quit"
	plate(_box(Vector2(640,358),673,397),cream,49,11,WHITE,6)
	_icon("1f3e1" if quit else "1f5fa",Vector2(640,231),100)
	var title:="要离开小镇吗？"
	if not quit:
		title="回到小岛吗？"
		if h.current.id in ["free","warmup"]:title="回到首页吗？"
		elif h.current.id=="duet":title="回到亲子时光吗？"
		elif h.current.id in ["voyage","lantern","invention"]:title="回到选岛页吗？"
		elif h.in_lantern_course():title="回到心愿灯吗？"
		elif h.in_trail():title="回到主题小路吗？"
	label(title,Vector2(640,322),39,ink,580)
	var info:="收集到的星星会留在这里"
	if not quit:info="作品已留在画室里" if h.subject=="paint" else ("小街里的作品会保留" if h.current.id=="free" and h.subject=="math" else "本次游戏会在这里结束")
	if not quit and h.current.id=="duet":info="想再玩时，还能一起回到这里"
	if not quit and h.current.id=="voyage":info=h.voyage.again
	if not quit and h.current.id in ["invention","warmup"]:
		var offer:Dictionary=h.invention if h.current.id=="invention" else h.warmup
		info="这次是试着玩，原来的作品还在" if h.game!=null and h.game.temporary_only else offer.again
	if not quit and h.current.id=="lantern":info="已经点亮的小玩具会留在灯里"
	elif not quit and h.in_lantern_course():info="下次还可以从灯里打开这节课"
	elif not quit and h.in_trail():info="回到这一站，还能再选别的游戏"
	if not quit and h.current.id=="coach":
		info="小老师奖杯已收好，下次可以再教" if h.user.taught_here.has(h.current.world_id) else "下次可以从开头再教一遍"
	if not quit and h.current.id=="tale":info="下次还能打开你的故事书"
	if not quit and h.current.id=="outing":
		info="捏好的彩陶会留在这里" if h.subject=="paint" else "收集到的纪念章会留在这里"
	if not quit and h.user.bookmarks.has(h.current.id):
		info="下次从第 %d 题接着玩" % (h.user.bookmarks[h.current.id].at+1)
	if h.user.failed:info="存储空间不足，进度还未保存"
	if h.user.blocked:info="原旅行册打不开，新的进度无法保存"
	label(info,Vector2(640,379),25,BERRY,576)
	pill(_area("close"),"继续玩",accent,33)
	pill(_area("quit" if quit else "leave"),"退出" if quit else "返回",Color("#FFE2B9"),33,ink)

func _draw() -> void:
	if h==null:return
	_layout(false)
	phase=h.clock if h.motion else 0.0
	match h.room:
		"boot":pic("res://"+h.subject+"/logo.svg",_box(Vector2(640,316),512,188))
		"home":_home()
		"island":_island()
		"atlas":_atlas()
		"lesson","village":_lesson()
		"award":_award()
		"collection":_collection()
	if h.pending in ["island","village","prepare_side"]:
		var activity:bool=h.pending=="prepare_side"
		# 首次入场由点击的活动提供标题、插画和图标，不显示无法预测的进度数字。
		var center:=Vector2(640,360)
		draw_rect(h.bounds,Color("#46254770"))
		plate(_box(center,542,341),cream,50,11,WHITE,5)
		var card:String=h.ticket_art if activity else "res://"+h.subject+"/cards/%02d.webp"%(h.ticket_world+1)
		pic(card,_box(center-Vector2(0,36),453,216))
		_icon(h.ticket_icon if activity else ("1f6a2" if h.pending=="island" else "1f3e1"),center+Vector2(-183,107),57)
		label(h.ticket if activity else ("去"+h.ticket),center+Vector2(22,107),36,ink,346)
		return
	_guide_glow()
	if h.motion:
		for s in h.swirls:
			var time:float=h.clock-s[4]
			var opacity:=clampf(1-time/.7,0,1)
			if opacity<=0:continue
			var p:Vector2=s[0]+s[1]*time+Vector2(0,114*time*time-68*time)
			var color:Color=s[2]
			color.a=opacity
			star(p,maxf(1,s[3]*(.48+opacity*.52)),color)
	_note()
	if h.modal!="":
		_layout()
		draw_rect(h.bounds,Color("#34204480"))
		if h.modal=="settings":_settings()
		elif h.modal=="rest":_rest()
		elif h.modal=="times":_times()
		elif h.modal=="companions":_companions()
		elif h.modal=="stamps":_stamps()
		elif h.modal=="compass":GuideUI.album(self)
		elif h.modal=="family":_family()
		elif h.modal=="paths":Signs.paths(self)
		elif h.modal=="station":Signs.station(self)
		elif h.modal=="privacy":_privacy()
		elif h.modal in ["unsaved","quit_unsaved"]:_unsaved()
		elif h.modal=="echo":_echo()
		else:_confirm()
	if h.way.active():GuideUI.light(self)

func _family() -> void:
	var w:int=h.family_index
	var page:Dictionary=h.user.pages[w]
	var data:Dictionary=h.family.get(page.id,{})
	var focus:Dictionary=page.lessons[0]
	for lesson in page.lessons:
		if lesson.id==h.user.last:
			focus=lesson
			break
		if not h.done(lesson.id) and h.done(focus.id):focus=lesson
	plate(Rect2(141,59,998,606),cream,52,10,WHITE,5)
	_circle("settings_back",accent,WHITE,31)
	_circle("close",accent,WHITE,31)
	label("亲子时光",Vector2(640,108),39,ink)
	if boxes.has("trails"):_pill_icon("trails","主题小路","1f5fa",Color("#C1F1DF"),27)
	plate(Rect2(216,159,848,85),Color("#FFE9BB"),30,0,WHITE,1)
	label("第 "+str(w+1)+" 岛  "+page.name,Vector2(406,185),26,ink,360)
	var marks:int=h.user.marks(w).count(true)
	for i in 6:star(Vector2(746+39*i,185),15,GOLD if i<marks else Color("#D3B889"))
	label(focus.name+"   "+focus.goal,Vector2(640,219),23,ink,798)
	label(str(data.get("title","一起在家玩")),Vector2(640,291),35,accent,678)
	for i in 3:
		var y:=352+75*i
		var col:Color=[CORAL,AQUA,SKY][i]
		plate(_box(Vector2(278,y),123,48),col,25,3,WHITE,2)
		label(["一起做","问一问","再试试"][i],Vector2(278,y),24,WHITE)
		label(data.get(["do","ask","notice"][i],""),Vector2(705,y),26,ink,694)
	pill(_area("previous_plan"),"上一个",Color("#FFE2B9"),27,ink)
	pill(_area("next_plan"),"下一个",Color("#FFE2B9") if boxes.has("duet") else accent,27,ink if boxes.has("duet") else WHITE)
	if boxes.has("duet"):_pill_icon("duet","一起玩  "+h.duet[0],h.duet[1],accent,29,WHITE)
	else:label("已点亮  "+str(h.user.completed.size())+" / "+str(h.user.course.size()),Vector2(640,610),25,BERRY,255)

func _privacy() -> void:
	plate(Rect2(185,85,910,550),cream,46,10,WHITE,5)
	_icon("1f3a4",Vector2(640,158),91)
	label("请家长决定是否开启话筒",Vector2(640,241),38,ink,820)
	var rows:=[
		"这次打开游戏期间，孩子可以自愿跟说英语。",
		"点话筒并授权后，再点一次才收音，最长 4 秒。",
		"声音在本机即时回放，播完就清除，不保存、不上传。",
		"不评分，不影响过关。随时可在设置中关闭。"
	]
	for i in rows.size():label(rows[i],Vector2(640,307+i*48),26,ink,810)
	pill(_area("settings_back"),"不开启",Color("#FFE2B9"),29,ink)
	var r:=_area("consent")
	pill(r,"松手开启，滑开取消" if h.consent_hold>=2.5 else "家长按住 2.5 秒开启",accent,27)
	if h.consent_hold>0:
		_path([Vector2(599,605),Vector2(600+332*minf(1,h.consent_hold/2.5),605)],AQUA,7)

func _echo() -> void:
	plate(Rect2(222,86,836,553),cream,54,10,WHITE,5)
	_circle("close",accent,WHITE,32)
	label("回声话筒",Vector2(640,151),39,ink)
	plate(Rect2(272,201,736,178),WHITE,42,6,Color("#F9DAAF"),3)
	label(h.echo_item.get("text",""),Vector2(640,262),54,accent,689)
	label(h.echo_item.get("zh",""),Vector2(640,333),31,ink,673)
	var state:String=h.echo.status
	var guide:="先听一听，再说一说。"
	var title:="点一下跟说"
	var button:=AQUA
	if h.speaking() or h.echo_quiet<.25:
		title="听原声"
		guide="听完再点小话筒。"
		button=Color("#A696BB")
	else:
		match state:
			"starting":
				title="准备中"
				guide="请等小话筒亮起。"
			"request":
				title="等待授权"
				guide="请家长决定是否允许使用麦克风。"
			"recording":
				button=CORAL
				title="点一下听自己"
				guide="正在收音    还剩 "+str(ceili(h.echo.remaining()))+" 秒"
			"playing":
				title="停止回放"
				guide="听听自己的声音吧！"
			"denied":
				title="尚未授权"
				guide="可在手机设置里允许麦克风，或继续听原声。"
				button=Color("#A696BB")
			"quiet":
				title="再试一次"
				guide="刚才没听清，可以离话筒近一点。"
			"off","unavailable":
				title="暂不可用"
				guide="现在不能用话筒，仍然可以听原声。"
				button=Color("#A696BB")
	_pill_icon("listen","听原声","1f50a",accent if not h.echo.busy() else Color("#A696BB"),30,WHITE)
	_pill_icon("speak",title,"1f3a4",button,30,WHITE)
	label(guide,Vector2(640,579),27,ink,735)
