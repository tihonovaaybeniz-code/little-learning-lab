extends "res://english/warmup/paper.gd"
## 森林环境来自主控。邮递员与真实信箱之间只放当前要摸的三四张邮票、一张信纸或一封回信。
const CONTRAST:=Color("bc5833")
const ACTIONS:=["上一封","字母邮册","再寄一次","下一封"]

const Print=preload("res://english/warmup/print.gd")
const SHEET:=Rect2(328,106,624,494)
const ALBUM:=Rect2(24,94,1232,614)
const BUTTONS:=Rect2(36,600,1196,110)
var sheet:Print
var buttons:Print

func mount(g) -> void:
	if not g.is_inside_tree() or DisplayServer.get_name()=="headless":return
	sheet=Print.new()
	sheet.show_behind_parent=true
	sheet.install(g,SHEET,_sheet.bind(g))
	buttons=Print.new()
	buttons.install(g,BUTTONS,_footer.bind(g))

func dispose() -> void:
	for layer in [sheet,buttons]:
		if layer!=null:
			layer.hide()
			layer.queue_free()
	sheet=null
	buttons=null

static func _cue(g) -> bool:
	return (g.helped or not g.voice or g.quiet>3.2) and g.preview_id<0

static func sheet_key(g) -> Array:
	var b=g.book
	if g.album:
		return ["album",b.active,b.delivered,b.sheets.duplicate(),g.hand.key,g.preview_id,g.helped,g.voice]
	if b.phase==Book.SENT and g.motion and g.post_age<.33:return []
	# 只记录纸面自身的变化。描过的笔迹、示范手指和星星留在实时层。
	var key:=[b.phase,b.active]
	if b.phase==Book.FIND:
		key.append_array([g.hand.key if g.hand.key.begins_with("card") else "",g.hand.drag,
			g.hand.target,g.preview_id,g.helped,g.voice,_cue(g)])
	elif b.phase==Book.SENT:key.append(g.voice)
	return key

static func footer_key(g) -> Array:
	if g.album:return []
	return [g.book.phase,g.hand.key if g.hand.key in Layout.ACTIONS else ""]

func sync(g) -> void:
	if sheet==null:return
	sheet.sync(sheet_key(g),ALBUM if g.album else SHEET)
	buttons.sync(footer_key(g))

func _footer(canvas,g) -> void:
	for i in 4:
		var r:Rect2=Layout.FOOT[i]
		var held:bool=g.hand.key==Layout.ACTIONS[i]
		if held:r.position.y+=4
		var lead:bool=i==3 and g.book.phase==Book.SENT
		var text:String=ACTIONS[i]
		var hint:bool=i==2 and g.book.phase==Book.FIND
		if hint:text="找一找"
		var tone:Color=[BLUE,LEAF,BROWN,LEAF][i]
		if lead:tone=WHITE
		canvas.plate(r,LEAF if lead else IVORY,38,2 if held else 7,WHITE,4)
		var p:=r.get_center()-Vector2(68 if text.length()==3 else 78,0)
		match i:
			0:arrow(canvas,p,-1,tone)
			1:
				for side in [-1,1]:
					var piece:=Rect2(p+Vector2(10*side-9,-16),Vector2(18,32))
					canvas.plate(piece,FOAM,4,0,tone,3)
				canvas.star(p+Vector2(9,-3),6,SAFFRON)
			2:
				if hint:
					ring(canvas,p-Vector2(4,4),12,tone,5)
					stroke(canvas,p+Vector2(6,6),p+Vector2(16,16),6,tone)
				else:restart(canvas,p,tone)
			3:arrow(canvas,p,1,tone)
		canvas.label(text,r.get_center()+Vector2(21,0),30,tone,r.size.x-78)

func _album(canvas,g) -> void:
	var b=g.book
	canvas.plate(Rect2(39,105,1202,482),Color("176d70"),42,9,Color("9fe5c8"),5)
	var title:="小兔的字母邮册"
	if g.preview_id>=0:title=Lines.name_of(g.preview_id)+"    "+Lines.CLUES[g.preview_id]
	elif g.helped and g.voice:title="按住邮票，听听字母的名字"
	canvas.label(title,Vector2(640,135),29,WHITE,702)
	mini_mail(canvas,Vector2(135,135),.69,LEAF)
	canvas.label("寄过啦",Vector2(206,135),22,WHITE)
	bead(canvas,Vector2(1041,135),6,SAFFRON)
	canvas.label("可以接着写",Vector2(1125,135),22,WHITE)
	for i in 26:
		var box:=Layout.ticket(i)
		var held:bool=g.hand.key=="pick"+str(i)
		if held:box.position.y+=3
		var mailed:bool=b.delivered[i]=="1"
		var chosen:bool=i==b.active or g.preview_id==i
		var edge:=SAFFRON if chosen else Color("90d8ce")
		var sheet:=FOAM if mailed else IVORY
		canvas.plate(box,sheet,19,1 if held else 4,edge,5 if chosen else 2)
		var p:=box.get_center()
		var origin:=p+Vector2(24,-10)
		rules(canvas,origin,.168,29,1.2)
		var color:=SEA if not chosen else LEAF
		capital(canvas,i,p+Vector2(-39,0),.67,ROSE)
		letters(canvas,b.forms[i].lines,origin,.168,5.25,color)
		if mailed:mini_mail(canvas,box.end-Vector2(16,18),.52,LEAF)
		if b.sheets[i] not in [Book.SENT,Book.FIND]:bead(canvas,box.position+Vector2(13,14),5.8,SAFFRON)
	var back:=Layout.RETURN
	var pressing:bool=g.hand.key=="back"
	if pressing:back.position.y+=4
	canvas.plate(back,IVORY,41,2 if pressing else 7,WHITE,4)
	arrow(canvas,back.get_center()+Vector2(-90,0),-1,SEA)
	canvas.label("继续寄信",back.get_center()+Vector2(21,0),31,SEA)

func _source(g,cover:Rect2) -> void:
	var p:Vector2=g.view.stage.projected("sample")
	if not cover.intersects(Rect2(p-Vector2(40,31),Vector2(80,93))):
		rules(g,p,.25,40,1.8)
		letters(g,g.book.form.lines,p,.25,7.8,LEAF)
		if g.book.phase==Book.FIND and (g.helped or g.preview_id>=0 or not g.voice):
			letters(g,g.book.form.accents,p,.25,7.8,CONTRAST)
	var rect:=Rect2(51,512,236,65)
	if cover.intersects(rect):return
	if g.hand.key=="source":rect.position.y+=3
	g.plate(rect,IVORY,30,4,WHITE,3)
	if g.voice:
		speaker(g,rect.get_center()-Vector2(76,0),ROSE)
		g.label("听字母名",rect.get_center()+Vector2(21,0),27,PENCIL)
	else:g.label("大写和小写",rect.get_center(),27,SEA)

func _destination(g,cover:Rect2) -> void:
	var p:Vector2=g.view.stage.projected("name")
	var i:int=g.book.active
	if not cover.intersects(Rect2(p-Vector2(76,35),Vector2(152,70))):
		g.label(Lines.word(i),p+Vector2(0,-16),32,SEA,149)
		g.label(Lines.meaning(i),p+Vector2(0,17),23,PENCIL,146)
	if g.book.phase!=Book.SEAL:return
	var slot:Vector2=g.view.stage.projected("slot")
	var aimed:bool=g.hand.key=="letter" and g.hand.drag and Layout.receiver(g.hand.point)
	if aimed or g.helped:
		var frame:=Rect2(slot-Vector2(117,36),Vector2(234,72))
		g.plate(frame,Color.TRANSPARENT,32,0,SUN if aimed else WHITE,5)
	var arrow_at:=slot-Vector2(164-5*wave,0)
	arrow(g,arrow_at+Vector2.DOWN*3,1,SHADOW,1.45)
	arrow(g,arrow_at,1,WHITE,1.5)
	arrow(g,arrow_at,1,SAFFRON,1.18)
	if g.helped and g.hand.key.is_empty():finger(g,slot+Vector2(22,-13))

func _stamp(g,canvas,index:int,rect:Rect2,focus:bool,pressed:bool) -> void:
	var form=g.book.forms[index]
	if pressed:rect.position.y+=5
	var edge:=SAFFRON if focus else WHITE
	var background:=Color("fff0c5") if focus else IVORY
	canvas.plate(rect,background,28,2 if pressed else 9,edge,6 if focus else 4)
	var inner:=rect.grow(-12)
	canvas.plate(inner,WHITE,15,0,Color("edd4a6"),2)
	# 牙孔留在格线之外，各张邮票的字母高度由同一套格线决定。
	var count:=5 if rect.size.x<156 else 7
	for s in [-1,1]:
		for j in count:
			var x:=rect.get_center().x+(j-(count-1)*.5)*18
			dot(canvas,Vector2(x,rect.get_center().y+s*105),4.2,Color("eed9b7"))
	var scale:=.5 if rect.size.x<156 else .52
	var p:=rect.get_center()-Vector2(0,STEP*scale*.5)
	rules(canvas,p,scale,rect.size.x*.5-18,2.1)
	letters(canvas,form.lines,p+Vector2.DOWN*3.2,scale,16,Color("b1d0c4"))
	letters(canvas,form.lines,p,scale,15.4,LEAF)
	if g.helped or g.preview_id>=0 or not g.voice:letters(canvas,form.accents,p,scale,15.4,CONTRAST)
	if index==g.preview_id:
		# 试听或错选时，把相配的大写直接别在那张邮票上，不把另一张卡的提示套给目标。
		var tag:=Vector2(rect.get_center().x,rect.position.y-1)
		dot(canvas,tag+Vector2.DOWN*2,26,SHADOW)
		dot(canvas,tag,25,WHITE)
		ring(canvas,tag,23,BLUE,3.2)
		capital(canvas,index,tag,.45,BLUE)

func _find(g,canvas) -> void:
	var b=g.book
	var n:int=b.choices.length()
	var target:int=b.choices.find(Book.ABC[b.active])
	var cue:=_cue(g)
	var held:String=g.hand.key
	plaque(canvas,Vector2(640,161),"小写字母邮局",404)
	# 木质邮票槽的边沿只在底部露出，让孩子看到所有卡片完整的上下格。
	canvas.plate(Rect2(345,455,590,43),Color("b36b41"),20,7,Color("f3aa61"),4)
	for i in n:
		var band:=Layout.stamp(i,n)
		var index:=Book.ABC.find(b.choices[i])
		var down:=held=="card"+str(i)
		var focus:bool=i==g.hand.target or (cue and i==target)
		if down and g.hand.drag:
			canvas.plate(band,Color("fff2dc92"),26,0,Color("fffdf9b0"),3)
		else:_stamp(g,canvas,index,band,focus,down)
	var cue_text:String=Lines.CLUES[b.active]
	if g.preview_id>=0:cue_text=Lines.name_of(g.preview_id)+"    "+Lines.CLUES[g.preview_id]
	plaque(canvas,Vector2(640,548),cue_text,488,BROWN if g.preview_id>=0 else SEA)

func _find_guide(g) -> void:
	var b=g.book
	var n:int=b.choices.length()
	var target:int=b.choices.find(Book.ABC[b.active])
	var cue:=_cue(g)
	for i in n:
		if i!=g.hand.target and not (cue and i==target):continue
		var down:bool=g.hand.key=="card"+str(i)
		if down and g.hand.drag:continue
		var rect:=Layout.stamp(i,n)
		if down:rect.position.y+=5
		g.star(rect.position+Vector2(18,19),15.0+2*wave,SUN)
	if cue and g.hand.key.is_empty():finger(g,Layout.stamp(target,n).get_center()+Vector2(13,31+4*wave))

func _ghost(g) -> void:
	if g.book.phase!=Book.FIND or not g.hand.drag:return
	var p:Vector2=g.hand.point.clamp(Vector2(61,177),Vector2(1219,510))
	if g.hand.key=="source":
		g.plate(Rect2(p-Vector2(54,48),Vector2(108,96)),IVORY,21,6,SAFFRON,5)
		capital(g,g.book.active,p,.93,ROSE)
	elif g.hand.key.begins_with("card"):
		var i:=Book.ABC.find(g.book.choices[int(g.hand.key.substr(4))])
		g.plate(Rect2(p-Vector2(59,79),Vector2(118,158)),IVORY,24,5,SAFFRON,4)
		var at:=p-Vector2(0,22)
		rules(g,at,.36,47,1.5)
		letters(g,g.book.forms[i].lines,at,.36,12,LEAF)

func _paper(g,canvas) -> void:
	var r:=Layout.PAPER
	canvas.plate(r,Color("f6c373"),39,8,WHITE,4)
	canvas.plate(r.grow(-11),IVORY,30,0,Color("e2aa65"),2)
	var p:=Layout.MID
	var colors:=[Color("e8f7ff"),WHITE,Color("e7f7ec")]
	for i in 3:
		var rect:=Rect2(p+Vector2(-266,(i-1)*STEP),Vector2(532,STEP))
		canvas.draw_rect(rect,colors[i])
		var mark:=rect.position+Vector2(45,43)
		match i:
			0:
				dot(canvas,mark,13,Color("89cce4"))
				for s in [-1,1]:dot(canvas,mark+Vector2(13*s,4),9,Color("89cce4"))
				stroke(canvas,mark+Vector2(-11,7),mark+Vector2(11,7),12,Color("89cce4"))
			1:
				for j in 5:dot(canvas,mark+Vector2.from_angle(TAU*j/5)*11,7.8,CORAL)
				dot(canvas,mark,8,SAFFRON)
			2:
				for s in [-1,1]:stroke(canvas,mark+Vector2(-16*s,-7),mark+Vector2(0,6),11,MINT)
				stroke(canvas,mark+Vector2(0,3),mark+Vector2(0,15),5,LEAF)
		canvas.label(["上格","中格","下格"][i],mark+Vector2(0,37),22,SEA)
	rules(canvas,p,1,266,2.8)
	canvas.label(Lines.CLUES[g.book.active],Vector2(640,149),25,PENCIL,454)
	for s in [-1,1]:bead(canvas,Vector2(640+247*s,148),7.7,CORAL)

func _guide_pos(g,mask:PackedByteArray) -> Vector2:
	var f=g.book.form
	var i:int=f.next_gap(mask)
	if i<0:return Layout.MID
	if g.demo_age<3 and g.motion and i!=f.dot:
		# 示范只沿一笔移动，不会跨空白连到圆点，也不会替孩子涂色。
		for span in f.spans:
			if i<span.x or i>span.y:continue
			var stop:=i
			while stop<span.y and not mask[stop+1]:stop+=1
			var step:=lerpf(i,stop,smoothstep(.05,1.18,fmod(g.demo_age,1.5)))
			return Layout.MID+f.dots[floori(step)].lerp(f.dots[ceili(step)],step-floorf(step))
	return Layout.MID+f.dots[i]

func _trace_base(g,canvas) -> void:
	_paper(g,canvas)
	var f=g.book.form
	var origin:=Layout.MID
	letters(canvas,f.lines,origin+Vector2.DOWN*2,1,42,Color("ffffff"))
	letters(canvas,f.lines,origin,1,41,Color("7ba7a7"))
	letters(canvas,f.lines,origin+Vector2.DOWN*1.5,1,36,Color("c0e1da"))

func _trace(g) -> void:
	var f=g.book.form
	var writing:bool=g.hand.key=="pen"
	var mask:PackedByteArray=g.hand.mask if writing else g.book.marks
	var origin:=Layout.MID
	# 已经描过的相邻采样点一次连成一条。断点保留浅色，下一次从这里接笔即可。
	for span in f.spans:
		var path:=PackedVector2Array()
		for i in range(span.x,span.y+1):
			var p:Vector2=origin+f.dots[i]
			if mask[i]:path.append(p)
			elif (i-span.x)%2==0:dot(g,p,4.8,WHITE)
			if not path.is_empty() and (not mask[i] or i==span.y):
				trail(g,path,35,LEAF)
				trail(g,path,29,MINT)
				path=PackedVector2Array()
	if writing:
		var point:Vector2=g.hand.point+g.hand.bias
		ring(g,point,13,WHITE,3.7)
		dot(g,point,7,SAFFRON)
		return
	var next:=_guide_pos(g,mask)
	var radius:=20.0+2.4*wave
	ring(g,next,radius+2,WHITE,5.6)
	ring(g,next,radius,SAFFRON,4.2)
	bead(g,next,11,SUN)
	finger(g,next)

func _sealed(g,canvas) -> void:
	plaque(canvas,Vector2(640,156),"邮戳盖好啦",380)
	oval(canvas,Vector2(640,507),223,19,SHADOW)
	plaque(canvas,Vector2(640,548),"送到"+Lines.meaning(g.book.active)+"信箱",441)

func _receipt(g,canvas) -> void:
	if g.motion and g.post_age<.33:return
	var rect:=Layout.RECEIPT
	var i:int=g.book.active
	canvas.plate(rect,BUTTER,37,9,WHITE,4)
	canvas.plate(rect.grow(-9),WHITE,28,0,Color("e9ba79"),2)
	for s in [-1,1]:
		for j in 8:
			var y:=rect.get_center().y+(j-3.5)*39
			dot(canvas,Vector2(640+s*253,y),5,Color("f1dfc4"))
	mini_mail(canvas,Vector2(526,201),.90,LEAF)
	canvas.label("信送到啦",Vector2(651,201),31,SEA)
	var origin:=Vector2(618,292)
	rules(canvas,origin,.393,141,2.3)
	capital(canvas,i,Vector2(551,292),1.42,ROSE)
	letters(canvas,g.book.form.lines,origin+Vector2(66,0),.393,12.8,LEAF)
	var seal:=Vector2(813,313)
	ring(canvas,seal,43,ROSE,3)
	ring(canvas,seal,37,ROSE,1.5)
	canvas.star(seal+Vector2.UP*18,8,CORAL)
	canvas.label("已寄",seal+Vector2.DOWN*6,22,ROSE)
	var sentence:=Lines.example(i).get_slice("|",1)
	canvas.label(sentence,Vector2(640,435),38,SEA,445)
	canvas.label("“%s”的英文以 %s 开头"%[Lines.meaning(i),Lines.name_of(i)],Vector2(640,494),25,PENCIL,432)
	if g.voice:speaker(canvas,Vector2(411,435),LEAF)

func _sheet(canvas,g) -> void:
	if g.hub==null:return
	if g.album:
		_album(canvas,g)
		return
	match g.book.phase:
		Book.FIND:_find(g,canvas)
		Book.TRACE:_trace_base(g,canvas)
		Book.SEAL:_sealed(g,canvas)
		Book.SENT:_receipt(g,canvas)

func paint(g) -> void:
	wave=sin(g.clock*4.2) if g.motion else 0.0
	if g.album:
		if sheet==null:_album(g,g)
		return
	oval(g,Vector2(169,478),120,20,SHADOW)
	oval(g,Vector2(1090,574),135,15,SHADOW)
	if sheet==null:_sheet(g,g)
	match g.book.phase:
		Book.FIND:_find_guide(g)
		Book.TRACE:_trace(g)
	g.view.paint(g)
	var cover:=Rect2()
	if g.hand.key=="letter" or g.return_age<.32 or g.post_age<.57:cover=g.view.stage.envelope_bounds()
	_source(g,cover)
	_destination(g,cover)
	_ghost(g)
	if buttons==null:_footer(g,g)
