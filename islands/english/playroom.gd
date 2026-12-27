extends "res://english/activity.gd"
## 不把方位、数量和身体部位翻译成选项；直接操作大球、贝壳和小熊。
const CHECK:=Vector2(1080,572)
const BASKET:=Vector2(835,425)
const BEACH:=Rect2(31,280,650,370)
const BEAR:=Vector2(641,418)
const BALL:=Vector2(239,425)
const BOX:=Vector2(746,421)
const LEFT_OF_BOX:=BOX+Vector2.LEFT*240
const ARROWS:=[Vector2(876,281),Vector2(876,568)]
const REPLAY_AREA:=Rect2(342,96,596,115)
const REPLAY:=-2
const BODY_MARKS:={
	"eyes":Vector2(241,344),"nose":Vector2(1038,260),"mouth":Vector2(1038,425),
	"ears":Vector2(241,210),"hands":Vector2(241,530),"feet":Vector2(1038,594)
}
const ANCHORS:={
	"eyes":[Vector2(-57,-47),Vector2(57,-47)],"nose":[Vector2(0,-21)],"mouth":[Vector2(0,1)],
	"ears":[Vector2(-128,-152),Vector2(128,-152)],"hands":[Vector2(-109,114),Vector2(109,114)],
	"feet":[Vector2(-63,208),Vector2(63,208)]
}
const SHELLS:=[Vector2(174,326),Vector2(359,305),Vector2(537,343),Vector2(266,500),Vector2(460,514)]
const SLOTS:=[Vector2(747,393),Vector2(836,392),Vector2(924,394),Vector2(789,322),Vector2(879,327)]
var picked:Array=[]
var spaces:=[]
var dots:=[]
var placed:=Vector2.ZERO
var drag_from:=Vector2.ZERO
var lift:=0.0
var adjust:=0.0
var _shell_dragged:=false

func begin() -> void:
	cancel()
	picked.clear()
	spaces.clear()
	dots.clear()
	placed=BALL
	drag_from=BALL
	match g.mode:
		"place":
			if g.focus in ["up","down"]:
				spaces=["up","down"]
				dots=[Vector2(748,276),Vector2(748,575)]
			else:
				spaces=["in","on","under","next"]
				dots=[BOX,BOX+Vector2.UP*143,BOX+Vector2.DOWN*159,BOX+Vector2.RIGHT*250]
		"body":
			for key in g.words:dots.append(BODY_MARKS[key])
		"count":
			dots=SHELLS.duplicate()

func tick(dt:float) -> void:
	lift=maxf(0,lift-dt)
	adjust=maxf(0,adjust-dt)

# 按当前真实操作状态生成无声动作示意：身体指侧边标牌，数贝壳区分少拿/多拿/确认，方位从球指向目标。
func demo_spec() -> Dictionary:
	match g.mode:
		"body":
			if not BODY_MARKS.has(g.focus):return {}
			var mark:Vector2=BODY_MARKS[g.focus]
			var side:float=78.0 if mark.x<640.0 else -78.0
			return {"kind":"tap","action":"tap_body","from":mark+Vector2(side,56),"to":mark,"target":g.focus}
		"count":
			var required:int=g.NUMBERS.find(g.focus)+1
			if picked.size()<required:
				var slot:int=_next_shell()
				if slot<0:return {}
				return {"kind":"drag","action":"pick_shell","from":SHELLS[slot],"to":BASKET,"target":g.focus}
			if picked.size()>required:
				var last_i:int=picked.size()-1
				var beach_pos:Vector2=SHELLS[picked[last_i]]
				return {"kind":"drag","action":"return_shell","from":SLOTS[last_i],"to":beach_pos,"target":g.focus}
			return {"kind":"tap","action":"confirm_count","from":CHECK+Vector2(-84,54),"to":CHECK,"target":"check"}
		"place":
			var idx:int=spaces.find(g.focus)
			if idx<0 or idx>=dots.size():return {}
			return {"kind":"drag","action":"move_ball","from":BALL,"to":dots[idx],"target":g.focus}
	return {}

func touch(kind:String,p:Vector2) -> void:
	# 三种玩法共用题干。按下和松开都在题干才复听，不因取消、点空白或先摸球泄露答案。
	if kind=="down" and REPLAY_AREA.has_point(p):
		start(REPLAY,p)
		return
	if held==REPLAY:
		if kind=="up":
			cancel()
			if REPLAY_AREA.has_point(p):g.hint()
		return
	match g.mode:
		"body":_touch_body(kind,p)
		"count":_touch_count(kind,p)
		"place":_touch_ball(kind,p)

func _touch_body(kind:String,p:Vector2) -> void:
	if kind=="down":
		start(0,p)
	if kind!="up" or held<0:return
	cancel()
	var item:=near(dots,p,95)
	var candidate:String=g.words[item] if item>=0 else ""
	var nearest:=INF
	var target:=INF
	if item<0:
		for key in g.words:
			for local in ANCHORS[key]:
				var dist:=p.distance_to(BEAR+local)
				if key==g.focus:target=minf(target,dist)
				if dist<nearest and dist<83.0:
					nearest=dist
					candidate=key
		# 鼻嘴间距只有 22，明确点在另一部位时始终按最近部位处理。
		# 在接近分界线或外围的模糊区域，允许向目标偏移几像素。
		var margin:=10.0 if g.assist() else 5.0
		if nearest>9.0 and target<=nearest+margin and target<=55:candidate=g.focus
	if candidate==g.focus:
		g.accept(p,[g.word(g.focus)])
	elif not candidate.is_empty():
		g.nudge(p,candidate)

func _touch_count(kind:String,p:Vector2) -> void:
	if kind=="down":
		_shell_dragged=false
		if p.distance_to(CHECK)<79:
			start(6,p)
			return
		var p_index:=near(SLOTS.slice(0,picked.size()),p,54)
		if p_index>=0:
			start(7+p_index,p)
			return
		var slot:=near(SHELLS,p,85)
		if slot>=0 and slot not in picked:
			start(slot,p)
	elif kind=="move" and held>=0:
		move(p)
		# 拖出后又放回原处，不能因抬手点接近起点而重新当成轻点。
		if p.distance_to(origin)>60:_shell_dragged=true
	elif kind=="up" and held>=0:
		var k:=held
		var dragged:=_shell_dragged or p.distance_to(origin)>60
		cancel()
		if k==6:
			if p.distance_to(CHECK)>=100:return
			var required:int=g.NUMBERS.find(g.focus)+1
			if picked.size()==required:
				g.accept(BASKET,[g.sentence(g.focus)])
			else:
				adjust=1.5
				g.misses+=1
				g.shown=true
				g.idle=0
				g.demo_active=g.misses>=2
				g.demo_phase=0.0
				g.hub.fx("soft")
				g.play([Lex.GUIDE.less if picked.size()>required else Lex.GUIDE.more,g.sentence(g.focus)])
			return
		if k>=7:
			# 篮中轻点仍可放回。拖动时只有送回沙滩才减少数量，篮内挪动不算退回。
			if dragged and not BEACH.grow(24).has_point(p):return
			if k-7<picked.size():picked.remove_at(k-7)
		elif k not in picked:
			if dragged and p.distance_to(BASKET)>235:
				g.hub.fx("soft")
				return
			picked.append(k)
		lift=0.42
		g.hub.fx("basket" if k<7 else "pop")
		if not picked.is_empty():
			g.play([g.word(g.NUMBERS[picked.size()-1])])
		else:
			g.play(cue())

func _ball_target(p:Vector2,radius:float) -> int:
	# 箭头和对应的星星表示同一个方向，孩子点哪个都按同一条口令判断。
	if spaces.size()==2:
		var arrow:=near(ARROWS,p,68)
		if arrow>=0:return arrow
	elif p.distance_to(LEFT_OF_BOX)<radius:return 3
	return near(dots,p,radius)

func _touch_ball(kind:String,p:Vector2) -> void:
	match kind:
		"down":
			if p.distance_to(BALL)<109:start(9,p)
			else:start(_ball_target(p,99),p)
		"move":if held==9:move(p)
		"up":
			if held<0:return
			var i:=_ball_target(p,102)
			if held==9 and spaces.size()==2 and absf(p.y-origin.y)>48:
				i=0 if p.y<origin.y else 1
			if held!=9 and held!=i:
				cancel()
				return
			drag_from=p if held==9 else BALL
			cancel()
			if i<0:return
			# “紧挨着”不指定左右，轻点和拖放都尊重孩子实际放球的一侧。
			var target:Vector2=LEFT_OF_BOX if spaces[i]=="next" and p.x<BOX.x else dots[i]
			if spaces[i]==g.focus:
				placed=target
				g.accept(placed,[g.word(g.focus)])
			else:g.nudge(target,spaces[i])

func paint() -> void:
	g.bubble(g.sentence(g.focus),Vector2(640,153),595,76,g.JADE if g.locked else g.OCEAN,40)
	match g.mode:
		"count":_paint_beach()
		"body":_paint_bear()
		"place":_paint_position()

func _paint_bear() -> void:
	g.shadow(BEAR+Vector2(0,230),469)
	g.performer("bear",BEAR,520,g.hub.speaking())
	for key in g.words:
		var c:Vector2=BODY_MARKS[key]
		var shining:bool=(g.assist() or g.locked) and g.focus==key
		var color:Color=g.GOLD if shining else g.JADE
		var point:Vector2=ANCHORS[key][0 if c.x<640 else -1]+BEAR
		var line_end:=point+(c-point).normalized()*18
		g.draw_line(c,line_end,Color.WHITE,10,true)
		g.draw_line(c,line_end,color,5,true)
		g.draw_circle(line_end,7,color,true,-1,true)
		if shining:
			for local in ANCHORS[key]:
				g.draw_arc(BEAR+local,25+4*g.pulse(),0,TAU,28,g.GOLD,5,true)
			g.halo(c,63)
		g.bead(c,56,Color("fff5d8"))
		g.thing(key,c,81)
		if g.locked and g.focus==key:
			var dx:float=-114 if c.x>640 else 114
			g.pill(g.rect(c+Vector2(dx,0),Vector2(140,58)),g.word(key),g.JADE,31)

func _paint_beach() -> void:
	var required:int=g.NUMBERS.find(g.focus)+1
	g.oval(BEACH.get_center(),BEACH.size*0.5,Color("f5bd6580"))
	g.oval(Vector2(356,451),Vector2(316,178),Color("ffe4a7cc"))
	for i in 20:
		var c:=Vector2(359+244*cos(i*1.8),451+134*sin(i*2.3))
		g.draw_circle(c,4+i%4,Color("b4773b44"),true,-1,true)
	for i in SHELLS.size():
		var c:Vector2=SHELLS[i]
		g.shadow(c+Vector2.DOWN*54,116)
		if i in picked:
			g.draw_arc(c,45,0,TAU,39,Color("c886545d"),5,true)
		elif held!=i:
			if g.assist() and picked.size()<required and i==_next_shell():
				g.halo(c,62)
			g.thing("shell",c,118)
	g.shadow(BASKET+Vector2(0,119),330)
	g.thing("basket",BASKET,332)
	for i in picked.size():
		if held==7+i:continue
		var c:Vector2=SLOTS[i]
		if i==picked.size()-1:c+=Vector2.UP*20*sin(lift/0.42*PI)
		if g.assist() and picked.size()>required and i==picked.size()-1:g.halo(c,46)
		g.thing("shell",c,92)
	if held>=0 and held!=6:g.thing("shell",finger-Vector2.DOWN*28,120)
	var center:=Vector2(1080,354)
	g.bead(center,75,Color("fff6e2"))
	g.label(str(picked.size()),center,61,g.ink)
	if g.assist() or g.locked:
		g.bubble(str(required),Vector2(845,238),123,70,g.GOLD,46)
	if g.assist() and picked.size()==required:g.halo(CHECK,75)
	g.bead(CHECK,69,g.JADE if picked.size()==required or not g.assist() else g.OCEAN)
	g.draw_polyline(PackedVector2Array([CHECK+Vector2(-25,-3),CHECK+Vector2(-7,18),CHECK+Vector2(27,-22)]),Color.WHITE,13,true)

func _next_shell() -> int:
	for i in SHELLS.size():
		if i not in picked:return i
	return -1

func _paint_position() -> void:
	g.shadow(BALL+Vector2(0,68),157)
	g.shadow(BOX+Vector2(0,205),490)
	if spaces.size()==4:
		g.plate(Rect2(592,451,25,166),Color("db8754"),10,4)
		g.plate(Rect2(870,451,25,166),Color("db8754"),10,4)
		g.plate(Rect2(543,471,404,31),Color("ffb364"),13,8)
		g.thing("box" if (g.focus=="in" and g.locked) else "crate",BOX,268)
	else:
		g.plate(Rect2(725,251,46,354),Color("fff4d8"),23,4)
		g.thing("up",ARROWS[0],93)
		g.thing("down",ARROWS[1],93)
	for i in dots.size():
		var c:Vector2=dots[i]
		if not g.locked:
			g.draw_circle(c,51,Color("fff9ddd5"),true,-1,true)
			g.draw_arc(c,47,0,TAU,38,g.OCEAN,5,true)
			g.star(c,23,g.GOLD)
			if g.assist() and spaces[i]==g.focus:
				g.halo(c,61)
	var c:Vector2=BALL
	if held==9:c=finger
	if g.locked:c=drag_from.lerp(placed,g.fraction(0.38))
	g.thing("ball",c,122 if held==9 else 107)
	if g.locked and g.focus=="in":
		g.plate(g.rect(BOX+Vector2(0,45),Vector2(152,44)),Color("e7a765"),9,3)
	if g.locked:g.pill(Rect2(115,518,233,70),g.word(g.focus),g.JADE,36)
