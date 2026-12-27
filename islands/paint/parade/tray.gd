extends RefCounted
## 色卡既能选中玩具，也保留一张小小的线稿。即使两条路线交叠，也可以各自辨认、修改。
const Layout := preload("res://paint/parade/layout.gd")
const Art := preload("res://paint/parade/art.gd")
const Trail := preload("res://paint/parade/trail.gd")
const WHITE := Art.WHITE
const MUTE := Color("#A99686")
const OVERVIEW := Rect2(643,563,218,109)
var _maps := [null,null,null,null]
var _known := [null,null,null,null]
var _small := [null,null,null,null]

func paint(s,g,selected:int) -> void:
	s.plate(Layout.TRAY,Color("#FFF0CB"),40,7,WHITE,5)
	for i in 4:
		_card(s,g,i,selected)
	if g.show.mode=="edit":
		_history(s,g,false)
		_history(s,g,true)
		_control(s,g,"solo","独演")
		_control(s,g,"all","合演")
	else:
		_minimap(s,g)

func follow(s,g) -> void:
	# 缩略路线和卡片在表演中固定，前层只跟随彩珠和播放按钮。
	for i in g.show.crew:
		Art.jewel(s,_overview(g.show.markers[i]),i,9.5,Art.PAINT[i])
	var caption:String = {"pause":"继续","step":"下一站","end":"再演"}.get(g.show.mode,"暂停")
	_control(s,g,"next",caption)
	_control(s,g,"close","回去画")

func _plate(s,g,tag:String,fill:Color,edge:Color=WHITE,width:float=3.0) -> Rect2:
	var r := Layout.rect(tag)
	var down:bool = g.hand.pressed==tag and not g.hand.slipped
	if down:
		r.position.y += 4.0
	if g.cue==tag or (g.cue=="choose" and tag.begins_with("card")):
		edge = Art.HONEY
		width = 5.0
	s.plate(r,fill,27,2 if down else 6,edge,width)
	var shine := Rect2(r.position+Vector2(10,7),Vector2(r.size.x-20,26))
	s.plate(shine,Color("#FFFFFF26"),15,0,Color.TRANSPARENT,0)
	return r

func _overview(p:Vector2) -> Vector2:
	var scale := Vector2(179,68)/(Trail.HI-Trail.LO)
	return OVERVIEW.get_center()+(p-(Trail.HI+Trail.LO)*0.5)*scale

func _mini(trail,i:int) -> PackedVector2Array:
	if _known[i]!=trail:
		var lo:Vector2 = trail.points[0]
		var hi:Vector2 = lo
		for p in trail.points:
			lo.x = minf(lo.x,p.x)
			lo.y = minf(lo.y,p.y)
			hi.x = maxf(hi.x,p.x)
			hi.y = maxf(hi.y,p.y)
		var k := minf(88.0/maxf(1,hi.x-lo.x),43.0/maxf(1,hi.y-lo.y))
		var tiny := PackedVector2Array()
		var mapped := PackedVector2Array()
		for p in trail.points:
			tiny.append((p-(lo+hi)*0.5)*k)
			mapped.append(_overview(p))
		_known[i] = trail
		_maps[i] = mapped
		_small[i] = tiny
	return _small[i]

func _card(s,g,i:int,selected:int) -> void:
	var c:Color = Art.PAINT[i]
	var active:bool = i==selected if g.show.mode=="edit" else i in g.show.crew
	var fill := c.lerp(WHITE,0.85 if active else 0.95)
	var r := _plate(s,g,"card"+str(i),fill,c if active else WHITE,5.0 if active else 3.0)
	var center := r.get_center()
	var pad := center-Vector2(0,16)
	if active:
		Art.polygon(s,[Vector2(center.x-12,r.position.y+1),Vector2(center.x+12,r.position.y+1),Vector2(center.x,r.position.y-11)],c)
	if g.score.heads[i]==0:
		Art.brush(s,pad+Vector2(8,-3),20,c)
		for n in 3:
			Art.dot(s,pad+Vector2(-30+n*7,4+n*4),2.4+n*0.5,c)
	else:
		var mini := _mini(g.score.trails[i],i)
		s.draw_set_transform(pad)
		s.draw_polyline(mini,c,4.2,true)
		Art.dot(s,mini[0],6.7,c)
		Art.dot(s,mini[0],3.4,WHITE)
		Art.dot(s,mini[-1],6.4,c)
		s.draw_set_transform(Vector2.ZERO)
	Art.jewel(s,r.position+Vector2(13,12),i,15,c)
	s.label(g.host.actor_name(i),center+Vector2(0,32),24,Art.INK,r.size.x-20)

func _history(s,g,redo:bool) -> void:
	var tag := "redo" if redo else "undo"
	var available:bool = g.score.available(redo)
	var c := (Color("#7B53B6") if redo else Color("#237FB4")) if available else MUTE
	var r := _plate(s,g,tag,WHITE if available else Color("#F5E6CA"))
	var p := r.get_center()
	Art.arrow(s,p-Vector2(0,13),19,1.0 if redo else -1.0,c)
	s.label("重做" if redo else "撤回",p+Vector2(0,30),24,Art.INK if available else MUTE,85)

func _control(s,g,tag:String,caption:String) -> void:
	var fill := Art.GREEN if tag in ["solo","next"] else Art.PINK
	var r := _plate(s,g,tag,fill)
	var q := r.get_center()-Vector2(0,17)
	if tag=="close":
		Art.brush(s,q,23,WHITE)
	elif tag=="all":
		for side in [-1,1]:
			Art.play(s,q+Vector2(side*20,0),21)
	elif tag=="next" and g.show.mode in ["solo","all"]:
		for side in [-1,1]:
			Art.stroke(s,q+Vector2(side*9,-16),q+Vector2(side*9,16),10,WHITE)
	elif tag=="next" and g.show.mode=="end":
		Art.arrow(s,q+Vector2(0,4),18,1.0,WHITE)
	else:
		Art.play(s,q,24)
		if tag=="next" and g.show.mode=="step":
			Art.stroke(s,q+Vector2(27,-15),q+Vector2(27,15),6,WHITE)
	s.label(caption,r.get_center()+Vector2(0,32),28,WHITE,r.size.x-21)

func _minimap(s,g) -> void:
	s.plate(OVERVIEW,Color("#FFF9E9"),26,0,Color("#F0CF9A"),3)
	for i in g.show.crew:
		var color:Color = Art.PAINT[i]
		var mini:PackedVector2Array = _maps[i]
		s.draw_polyline(mini,color,3.2,true)
		Art.dot(s,mini[0],5.0,color)
		Art.dot(s,mini[0],2.7,WHITE)
