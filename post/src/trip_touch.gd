extends RefCounted
## 点击、拖拽和画面依赖同一组设计坐标。屏幕边缘系统按钮由小镇统一避让挖孔。
const MINT:=Color("#079e93")
const ROSE:=Color("#e54b77")

func area(v,id:String,x:float,y:float,w:float,h:float) -> void:
	v.rects[id]=Rect2(x-w*.5,y-h*.5,w,h)

func _story_next_meta(v) -> Array:
	match v.story_destination():
		"learn":return ["去认字","next"]
		"review":return ["去投递","mail"]
		_:return ["回选字","next"]

func controls(g,v) -> void:
	v.rects.clear()
	if v.page in ["world","path","book"]:
		# 16:9 横屏的双侧安全边距会将「接着玩」向内推，翻页键对称让出 12 像素间隔。
		var edge:=minf(1131,g.layout.right_edge-105)
		var arrow:=948.0 if v.page=="book" else minf(948,edge-95-12-48)
		g.control("trip_page_left",1280-arrow,642,96,85,"","back")
		g.control("trip_page_right",arrow,642,96,85,"","next")
		if v.page!="book":
			g.round_button("trip_book",1126,"album")
			# 统一世界与步道「接着玩」为主操作珊瑚色，与字组下一级主按钮保持一致
			g.control("trip_resume",edge,642,190,84,"接着玩","play",true,Color("#ef634e"))
	if v.page in ["play","read","trace","choose","review","say"] and v.hold<=0:
		if v.page=="say" and g.reader.busy():
			g.control("mic_cancel",640,641,292,92,"停止跟读","close",true,ROSE)
			return
		g.round_button("trip_listen",1126,"speaker")
		if v.page not in ["review","say"]:g.round_button("trip_restart",151,"toy")
	match v.page:
		"world":
			if v.count_all()>=4:g.control("trip_mixed",196,55,174,71,"漂流信","mail")
			for i in 3:area(v,"isle"+str(i),300+i*340,374 if i==1 else 302,288,326)
		"path":
			g.round_button("trip_world",151,"map")
			# 故事圆章先于小屋主体登记，确保右上外缘 60×60 命中优先且不干扰小屋中心热区。
			for i in 5:
				var hx:float=214.0+float(i)*213.0
				var hy:float=273.0 if i%2==0 else 397.0
				var grp:int=v.zone*10+v.sheet*5+i
				if v.has_story(grp):
					area(v,"play_hut"+str(i),hx+76.0,hy-94.0,60.0,60.0)
			for i in 5:area(v,"hut"+str(i),214+i*213,273 if i%2==0 else 397,192,259)
		"group":
			g.round_button("trip_book",1126,"album")
			g.round_button("trip_world",151,"map")
			for i in 4:area(v,"bud"+str(i),264+i*250,308 if i%2==0 else 362,211,296)
			var reading:bool=v.story>=0
			# 讲读态左键实际为退出停止讲读，改用 close 图标与「不听了」避免与右上全局暂停撞图标；
			# 右键实际为切到认字或投递，讲读态降为次级样式并改用「去认字」/next，避免红底播放三角误导。
			g.control("trip_story",348,642,222,82,"不听了" if reading else "听故事","close" if reading else "speaker")
			if not reading and v.has_story(v.group):
				g.control("trip_story_play",640,642,206,82,"玩故事","toy",false,MINT)
			var ready:bool=v.total(v.group)==4
			var next_label:String="去投递" if ready else ("去认字" if reading else "接着玩")
			var next_icon:String="mail" if ready else ("next" if reading else "play")
			var next_tint:Color=Color("#ef634e")
			if reading and not ready and v.story<3:
				next_tint=Color("#f28b30")
			g.control("trip_next",927,642,226,82,next_label,next_icon,true,next_tint)
		"story":
			g.round_button("trip_story_restart",151,"repeat")
			g.round_button("trip_listen",1126,"speaker")
			if v.story_stage.is_complete():
				var next_meta:Array=_story_next_meta(v)
				var learn_label:String=str(next_meta[0])
				var learn_icon:String=str(next_meta[1])
				var compact_foot:bool=float(g.layout.foot_shift)<0.0
				var again_x:float=432.0 if compact_foot else 438.0
				var again_w:float=220.0 if compact_foot else 244.0
				var learn_x:float=854.0 if compact_foot else 841.0
				var learn_w:float=232.0 if compact_foot else 258.0
				g.control("trip_story_again",again_x,642,again_w,82,"再玩一次","repeat")
				g.control("trip_story_learn",learn_x,642,learn_w,86,learn_label,learn_icon,true)
				if compact_foot:
					# 严守底栏 foot_shift 安全上移底缘不动，仅收紧紧屏按钮上缘高度与中心间隙，
					# 避免按钮顶边与舞台台脚视觉挤压，叠加 hit_control 外扩 5px 后仍保留 76/78 充分可按热区。
					var again_b:Array=g.controls["trip_story_again"]
					var again_r:Rect2=again_b[0]
					again_b[0]=Rect2(again_r.position.x,again_r.end.y-66.0,again_r.size.x,66.0)
					var learn_b:Array=g.controls["trip_story_learn"]
					var learn_r:Rect2=learn_b[0]
					learn_b[0]=Rect2(learn_r.position.x,learn_r.end.y-68.0,learn_r.size.x,68.0)
		"book":
			for i in 8:area(v,"stamp"+str(i),[289,499,781,991][(i%2)+2*(i>>2)],246 if (i&2)==0 else 455,184,186)
			if v.focus>=0:area(v,"bar",640,642+g.layout.foot_shift,464,72)
			g.round_button("trip_prev_area",151,"double_back")
			g.round_button("trip_next_area",1126,"double_next")
		"read":
			v.rects.card=Rect2(308,124,664,415)
			g.control("trip_write",434,641,243,85,"写一写","pencil")
			g.control("trip_find",842,641,252,88,"找一找","next",true)
		"choose":
			var n:int=v.order.size()
			for i in n:area(v,"pick"+str(i),640+(290 if n==2 else 235)*(i-(n-1)*.5),360,205,225)
		"trace":
			if v.hold<=0:
				g.control("trip_demo",354,642,211,80,"看示范","play")
				g.control("trip_pass",928,642,222,80,"去找字" if v.extra else "先跟说","next")
		"say":
			g.control("trip_example",320,641,214,78,"听例句","quote")
			g.control("mic",640,641,307,95,"家长陪读" if g.reader.family_mode() else ("再试一次" if g.reader.status in ["retry","quiet","unavailable"] else "我来读"),"mic",true,ROSE)
			g.control("trip_pronounce",960,641,214,78,"听读音","speaker")
		"review":
			v.rects.mail=Rect2(344,119,592,150)
			for i in 4:area(v,"pick"+str(i),322+i*212,410,164,182)
		"prize":
			g.control("trip_book",438,642,244,82,"看邮票","album")
			g.control("trip_forward",841,642,258,86,"去小岛" if v.mixed or v.group==299 else "下一封信","next",true)

func turn(g,v,step:int) -> void:
	g.audio.silence()
	if v.page=="book":
		v.focus=-1
		var previous:int=v.book_page
		v.book_page=posmod(v.book_page+step,150)
		# 每五页更换一次场景。纯翻页不会调用 show，跨主题时需主动更新布景。
		if floori(previous/5.0)!=floori(v.book_page/5.0):g.stage.current_scene=""
	else:
		v.sheet=posmod(v.sheet+step,10 if v.page=="world" else 2)
		if v.page=="world":g.stage.sync_cast()
	g.idle=0
	g.refresh()

func action(g,v,id:String) -> void:
	match id:
		"trip_page_left":turn(g,v,-1)
		"trip_page_right":turn(g,v,1)
		"trip_next_area":turn(g,v,5-v.book_page%5)
		"trip_prev_area":turn(g,v,-5-v.book_page%5)
		"trip_world":v.world()
		"trip_resume":
			if v.page=="world":v.resume()
			else:v.open_group(v.suggest>>2)
		"trip_book":
			v.focus=-1
			v.book_from=v.page
			if v.page=="path":v.book_page=v.zone*5
			elif v.page!="world":v.book_page=v.group>>1
			v.show("book")
		"trip_mixed":v.start_review(true)
		"trip_story":v.play_story(4 if v.story>=0 else 0)
		"trip_story_play":v.open_story(v.group,{"mode":"group","group":v.group})
		"trip_story_restart","trip_story_again":v.story_stage.restart()
		"trip_story_learn":v.finish_story_next()
		"trip_next":
			if v.total(v.group)==4:v.start_review(false)
			else:v.open_letter(v.suggest)
		"trip_restart":
			v.pieces=0
			v.stroke=0
			v.extra=false
			v.show("play")
		"trip_write":
			v.extra=true
			v.stroke=0
			v.show("trace")
		"trip_find":v.show("choose")
		"trip_demo":
			g.demo=0
			g.speak_one("show")
		"trip_pass":v.proceed()
		"trip_listen":v.listen()
		"trip_example","trip_pronounce":v.say_sample(id=="trip_example")
		"trip_forward":
			if v.mixed or v.group==299:v.world()
			else:v.open_group(v.group+1)

func press(g,v,p:Vector2) -> void:
	if v.hold>0 or g.reader.dialog() or g.reader.busy():
		g.input_blocked=true
		return
	if v.page=="story":
		v.story_stage.press(p)
		return
	for id in v.rects:
		if v.rect(id).has_point(p):
			g.pressed=id
			if id.begins_with("pick"):g.selected=int(id[-1])
			return
	if v.page=="trace":
		g.demo=-1
		Input.use_accumulated_input=false
		v.pen.start(p)
	elif v.page=="play":
		match v.card().toy:
			0:
				if Rect2(363,316,556,222).has_point(p):g.selected=0
			2:v.sweep(p,p)
			_:
				var count:int=3 if v.card().toy==3 else 2 if v.card().toy==5 else 1
				for i in count:
					if not v.done_piece(i) and p.distance_to(v.play_pos(i))<=110:
						g.selected=i
						break

func drag(g,v,p:Vector2) -> void:
	var before:Vector2=g.pointer
	g.pointer=p
	g.idle=0
	g.focus_x=p.x
	if v.hold>0:return
	if v.page=="story":
		v.story_stage.drag(p)
		return
	if v.page=="trace":v.pen.add(p)
	elif v.page in ["review","play"]:
		if g.selected>=0 and p.distance_to(g.origin)>16:g.dragging=true
		if v.page=="play":
			if v.card().toy==0 and g.selected==0:v.slide=clampf((p.x-g.origin.x)/336.0,0,1)
			elif v.card().toy==2:v.sweep(before,p)

func release(g,v,p:Vector2,id:String) -> void:
	var selected:int=g.selected
	var move:Vector2=p-g.origin
	g.selected=-1
	g.dragging=false
	if v.hold>0 or g.reader.dialog() or g.reader.busy():return
	if v.page=="story":
		v.story_stage.release(p)
		return
	if v.page in ["world","path","book"] and absf(move.x)>98 and absf(move.x)>absf(move.y)*1.35:
		g.audio.fx("snap")
		turn(g,v,1 if move.x<0 else -1)
		return
	if v.page=="trace":
		v.next_stroke(p)
		return
	if v.page=="play":
		if v.card().toy==2:v.sweep(g.pointer,p)
		elif selected>=0:
			var ok:=move.length()<=62
			if v.card().toy==0:ok=ok or move.x>=158
			elif v.card().toy!=3:ok=ok or p.distance_to(v.socket(selected))<151
			if ok:v.place(selected)
			elif v.card().toy==0:v.slide=0
		return
	if v.page=="review" and selected>=0 and v.rect("mail").grow(38).has_point(p):
		v.answer(selected)
		return
	if id=="" or not v.rects.has(id) or not v.rect(id).grow(14).has_point(p):return
	if id.begins_with("pick"):
		v.answer(selected)
		return
	g.audio.fx()
	if id.begins_with("isle"):v.path(v.sheet*3+int(id[-1]))
	elif id.begins_with("play_hut"):
		var slot:int=int(id.trim_prefix("play_hut"))
		v.open_story(v.zone*10+v.sheet*5+slot,{"mode":"path","zone":v.zone,"sheet":v.sheet})
	elif id.begins_with("hut"):v.open_group(v.zone*10+v.sheet*5+int(id[-1]))
	elif id.begins_with("bud"):v.open_letter(v.group*4+int(id[-1]))
	elif id.begins_with("stamp") or id=="bar":
		var i:int=v.focus if id=="bar" else v.book_page*8+int(id[-1])
		if i<0:return
		if v.focus==i and not v.earned(i):
			v.save()
			v.open_group(i>>2)
			return
		v.focus=i
		if v.earned(i):v.narrate(i)
		else:g.speak_one(v.char_key(i))
		g.refresh()
	elif id in ["card","mail"]:v.listen()
