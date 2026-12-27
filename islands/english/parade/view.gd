extends RefCounted
## 上排是可重演的小卡，中央留给真实模型，下面五个口令键都有形状和双语标签。
const Hand=preload("res://english/parade/hand.gd")
const Lines=preload("res://english/parade/lines.gd")
const Art=preload("res://english/parade/icons.gd")
const PAPER:=Art.PAPER
const INK:=Art.INK
const GOLD:=Art.GOLD
const AQUA:=Color("087973")
const CORAL:=Color("cb424a")
const VIOLET:=Color("7753ac")
const MUTED:=Color("a79581")

func layer_state(g) -> Array:
	var hand = g.hand
	var drag:Vector2=hand.p if hand.dragging() else Vector2.ZERO
	var controls:=[g.mode,g.verb,g.seat,g.cursor,g.part,g.active,g.cue,g.preview,hand.key,hand.index,hand.drop,hand.dest,drag]
	# 只有名牌上的箭头随时钟变化。定住口令和减少动态均保留原位。
	var pointing:bool=g.active or _target(g)>=0 or (g.cue=="actor" and hand.key=="")
	return [controls,[controls,_glow(g) if pointing else 0.0],controls]

func _glow(g) -> float:
	return sin(g.clock*4.8)*3 if g.host.hub.motion and g.verb!="freeze" else 0.0

func draw(s,g) -> void:
	draw_back(s,g)
	draw_middle(s,g)
	draw_front(s,g)

func draw_back(s,g) -> void:
	_speech(s,g)
	_reel(s,g)
	_controls(s,g)

func draw_middle(s,g) -> void:
	_cast(s,g)

func draw_front(s,g) -> void:
	_keys(s,g)
	_drag(s,g)

func _pressed(g,key:String,i:int=-1) -> bool:
	return g.hand.key==key and g.hand.index==i and not g.hand.dragging()

func _button(s,rect:Rect2,down:bool,fill:Color,rim:Color=Color.WHITE,radius:float=27) -> Vector2:
	if down:rect.position.y+=4
	s.plate(rect,fill,radius,2 if down else 6,rim,5 if rim==GOLD else 3)
	var start:=rect.position+Vector2(radius*.9,9)
	s.plate(Rect2(start,Vector2(rect.size.x-radius*1.8,5)),Color(1,1,1,.34),3,0,Color.TRANSPARENT,0)
	return rect.get_center()

func _speech(s,g) -> void:
	var p:=_button(s,Hand.CUE,_pressed(g,"cue"),PAPER,GOLD if g.active else Color.WHITE)
	var row:Array=Lines.MOVES[g.verb if g.preview=="" else g.preview][g.part]
	var c:=CORAL if g.part==0 else AQUA
	Art.speaker(s,p+Vector2(-105,9 if g.part==0 else 4),g.part==0)
	s.label(row[0],p+Vector2(32,-14),32,c,205)
	s.label(row[1],p+Vector2(32,20),23,INK,200)

func _reel(s,g) -> void:
	var rows:Array=g.rows()
	var finger=g.hand
	for i in 5:
		var r:=Hand.card(i)
		if i>=rows.size():
			var p:=r.get_center()
			s.plate(r,Color("fff2d6"),24,3,Color("fffced"),3)
			for j in 12:s.draw_arc(p,30,j*PI/6.0,j*PI/6.0+.29,5,Color("dfbc87"),4,true)
			s.label(str(i+1),p,26,Color("997052"),50)
			continue
		var step:Array=rows[i]
		var target:bool=not g.showing() and g.mode!="paused" and finger.drop in ["swap","change"] and finger.dest==i
		var current:bool=g.cursor==i and (g.active or g.mode=="paused")
		var rim:=GOLD if current or target or (g.cue=="card" and i==0) else Color.WHITE
		var pos:=_button(s,r,_pressed(g,"card",i),Art.TINT[step[0]],rim,24)
		Art.action(s,step[0],pos+Vector2(-15,-10),23)
		var mark:=pos+Vector2(24,-14)
		Art.dot(s,mark,19,PAPER)
		Art.badge(s,step[1],mark,16.5)
		s.label(Lines.MOVES[step[0]][0][0],pos+Vector2(0,24),23,Art.DEEP[step[0]],86)
		if current:Art.arrow(s,pos+Vector2.DOWN*62,Vector2.DOWN,16,GOLD)

func _controls(s,g) -> void:
	var live:bool=g.showing()
	var paused:bool=g.mode=="paused"
	var undo:bool=not g.book.beats.is_empty() and not live and not paused
	var p:=_button(s,Hand.UNDO,_pressed(g,"undo") and undo,PAPER)
	var tone:=VIOLET if undo else MUTED
	var icon:=p+Vector2(2,-12)
	s.draw_arc(icon,15,-2.59,1.46,20,tone,6,true)
	Art.arrow(s,icon+Vector2(-22,1),Vector2(-.71,.71),16,tone)
	s.label("撤回",p+Vector2.DOWN*23,23,tone,80)
	var action:="停演" if live else ("继续" if paused else ("试演" if g.book.beats.is_empty() else "开演"))
	p=_button(s,Hand.PLAY,_pressed(g,"play"),CORAL if live else AQUA,GOLD if g.cue=="play" else Color.WHITE)
	icon=p+Vector2(0,-12)
	if live:s.plate(Rect2(icon-Vector2(14,14),Vector2(28,28)),PAPER,5,0,Color.TRANSPARENT,0)
	else:Art.poly(s,[icon+Vector2(-11,-18),icon+Vector2(18,0),icon+Vector2(-11,18)],PAPER)
	s.label(action,p+Vector2.DOWN*24,26,PAPER,98)
	p=_button(s,Hand.DEMO,_pressed(g,"demo"),PAPER,GOLD if g.cue=="demo" else Color.WHITE,34)
	icon=p+Vector2(0,-15)
	s.plate(Rect2(icon-Vector2(31,16),Vector2(62,43)),VIOLET,9,3,Color.TRANSPARENT,0)
	Art.stroke(s,[icon-Vector2(26,21),icon+Vector2(24,-32)],VIOLET,12)
	for i in 3:
		var t:=icon+Vector2(-20+16*i,-21-3.52*i)
		Art.stroke(s,[t,t+Vector2(5,-6)],PAPER,4)
	s.star(icon+Vector2.DOWN*5,12,GOLD)
	s.label("停演" if live else "看示范",p+Vector2.DOWN*35,25,INK,103)
	var together:bool=g.cue=="group" or (g.active and g.seat==Lines.ALL) or _target(g)==Lines.ALL
	p=_button(s,Hand.TEAM,_pressed(g,"actor",Lines.ALL),PAPER,GOLD if together else Color.WHITE,34)
	Art.badge(s,Lines.ALL,p+Vector2.UP*15,33)
	s.label("一起演",p+Vector2.DOWN*35,25,INK,103)

func _target(g) -> int:
	if (g.showing() or g.mode=="paused") and g.hand.key=="card":return -1
	return g.hand.dest if g.hand.drop in ["give","assign"] else -1

func _cast(s,g) -> void:
	for i in 4:
		var c:Color=Art.SEAT[i]
		var active:bool=g.active and g.seat in [i,Lines.ALL]
		var focus:bool=active or _target(g) in [i,Lines.ALL]
		var suggest:bool=g.cue=="actor" and g.seat in [i,Lines.ALL] and g.hand.key==""
		var rim:=GOLD if focus or suggest else Color.WHITE
		var pos:=_button(s,Hand.tag(i),_pressed(g,"actor",i),PAPER,rim,35)
		Art.badge(s,i,pos+Vector2(-69,1),22)
		s.label(g.host.actor_name(i),pos+Vector2(23,1),26,INK,133)
		if focus or suggest:
			# 提示在名牌的两端和脚边，避免挡住不同高度的玩具。
			var glow:=_glow(g)
			for side in [-1,1]:
				var tip:=pos+Vector2(side*(105+glow),0)
				Art.arrow(s,tip,Vector2(-side,0),12,c)
			if focus:
				var mark:=pos+Vector2(76,-38)
				Art.dot(s,mark,20,PAPER)
				Art.action(s,_drag_verb(g) if _target(g)>=0 else g.verb,mark,15)

func _keys(s,g) -> void:
	s.plate(Hand.TRAY,Color("ffefce"),42,6,Color.WHITE,4)
	for i in 5:
		var word:String=g.book.verbs[i]
		var text:Array=Lines.MOVES[word][0]
		var chosen:bool=word==(g.verb if g.preview=="" else g.preview)
		var area:=Hand.pad(i)
		if chosen:
			area.position.y-=4
			s.plate(area.grow(5),GOLD,35,4,Color("ffcf4c"),2)
		var down:=_pressed(g,"pad",i)
		var rim:=GOLD if g.cue=="pad" and word!=g.verb else Color.WHITE
		var p:=_button(s,area,down,Art.TINT[word],rim,32)
		var icon:=p+Vector2(-60,1)
		Art.dot(s,icon,44,Color(1,1,1,.54))
		Art.action(s,word,icon,35)
		s.label(text[0],p+Vector2(44,-14),32,Art.DEEP[word],120)
		s.label(text[1],p+Vector2(44,22),25,INK,114)
		if chosen:
			var notch:=p+Vector2(0,-59)
			Art.poly(s,[notch+Vector2(-13,-7),notch+Vector2(13,-7),notch+Vector2(0,6)],GOLD)

func _drag_verb(g) -> String:
	if g.hand.key=="card":return g.rows()[g.hand.index][0]
	return g.book.verbs[g.hand.index]

func _drag(s,g) -> void:
	if not g.hand.dragging() or (g.hand.key=="card" and (g.showing() or g.mode=="paused")):return
	if _target(g)>=0:return
	var p:Vector2=g.hand.p+Vector2(0,-52)
	p.x=clampf(p.x,52,1228)
	p.y=clampf(p.y,137,669)
	if p.x<176 and p.y<262:p.x=176
	var word:=_drag_verb(g)
	Art.dot(s,p+Vector2.DOWN*3,33,Color(.21,.1,.12,.19))
	Art.dot(s,p,33,PAPER)
	Art.dot(s,p,29,Art.TINT[word])
	Art.action(s,word,p,22)
