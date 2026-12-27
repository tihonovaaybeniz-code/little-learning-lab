extends RefCounted
## 自由探索没有过关条件。返回键先回到小街，积木、滚珠与集市的记录互不覆盖。
const Lines=preload("res://math/marble/lines.gd")
const Marble=preload("res://math/marble/play.gd")
const Overlay=preload("res://math/marble/overlay.gd")
const Kit=preload("res://math/marble/catalog.gd")
const Garden=preload("res://math/garden.gd")
const Shop=preload("res://math/shop.gd")
const LEFT:=Rect2(30,167,390,453)
const MID:=Rect2(445,167,390,453)
const RIGHT:=Rect2(849,167,390,453)
const ROOMS:=["blocks","marble","shop"]
const TITLES:=Lines.DOORS
const MILK:=Color("#fff5d7")
const WHITE:=Color.WHITE
const TEAL:=Color("#169d87")
const RED:=Color("#e86956")
const SKY:=Color("#3a91c3")
const GOLD:=Color("#ffbd57")
const HOLD:=.58
var g
var a
var room:=""
var active
var location:=""
var pressed:=""
var timer:=0.0
var hold:=0.0
var started_msec:=0
var origin:=Vector2.ZERO
var preview:=0.0
var waiting:=""
var resolved:=false
var discarded:=false

func setup(view,art,folder:String="user://math") -> void:
	g=view
	a=art
	location=folder
	hint()

func _hit(p:Vector2) -> String:
	if LEFT.has_point(p):return "blocks"
	if MID.has_point(p):return "marble"
	if RIGHT.has_point(p):return "shop"
	return ""

func enter(id:String) -> void:
	if id not in ROOMS:return
	_resume()
	if active!=null and not _depart(id):return
	_open(id)

func _clear_press() -> void:
	pressed=""
	hold=0.0
	started_msec=0

func _open(id:String) -> void:
	room=id
	_clear_press()
	preview=0
	match id:
		"blocks":active=Garden.new()
		"marble":active=Marble.new()
		"shop":active=Shop.new()
	active.blocked.connect(_blocked)
	active.setup(g,a,location)
	g.hub.fx("page")

func back() -> bool:
	_resume()
	if active==null:return false
	if room in ["blocks","marble"] and active.back():return true
	if _depart(""):hint()
	return true

# 弹层可直接关闭，重新操作时废弃原意图。后台暂停不等于选择了“继续玩”。
func _resume() -> void:
	waiting=""
	resolved=false
	discarded=false

func _blocked(action:String) -> void:
	waiting=action
	resolved=false
	discarded=false
	g.hub.cannot_store()

func try_preserve() -> bool:
	if active==null or resolved:return true
	var action:="" if waiting.begins_with("room/") else waiting
	var ok:bool=active.try_preserve(action)
	resolved=ok and waiting!=""
	return ok

func abandon_changes() -> void:
	discarded=true
	resolved=true

func finish_return() -> void:
	if not resolved or waiting=="" or active==null:return
	var action:=waiting
	var abandon:=discarded
	_resume()
	if action.begins_with("room/"):
		_release()
		var target:=action.get_slice("/",1)
		if target=="":hint()
		else:_open(target)
	else:active.finish_return(action,abandon)

func _depart(target:String) -> bool:
	active.cancel()
	if not discarded and not active.try_preserve():
		_blocked("room/"+target)
		return false
	_release()
	return true

func _release() -> void:
	# 只有写入成功或明确放弃后，才能释放模型、撤销记录和滚珠视口。
	if room=="marble":active.leave()
	active.blocked.disconnect(_blocked)
	active=null
	room=""
	_clear_press()
	_resume()

func leave() -> void:
	if active!=null:_depart("")

func _check_hold(dt:float) -> bool:
	if pressed.is_empty():return false
	var step:=dt if is_finite(dt) and dt>0.0 else 0.0
	# 主控会限制慢帧的动画步长，按住门牌的实际时间不能跟着缩短。
	hold=maxf(hold+step,(Time.get_ticks_msec()-started_msec)*.001)
	if hold<HOLD:return false
	var title:String=TITLES[ROOMS.find(pressed)]
	g.hub.prompt(title)
	g.hub.say(title)
	if g.hub.motion:g.hub.spark(origin,GOLD)
	preview=2.1
	timer=0
	_clear_press()
	return true

func touch(kind:String,p:Vector2) -> void:
	if kind!="cancel":_resume()
	if active!=null:
		active.touch(kind,p)
		return
	if kind=="cancel" or not p.is_finite():
		_clear_press()
		return
	if kind=="down":
		_clear_press()
		pressed=_hit(p)
		if not pressed.is_empty():
			started_msec=Time.get_ticks_msec()
			origin=p
		return
	if pressed.is_empty():return
	if origin.distance_to(p)>=32.0 or _hit(p)!=pressed:
		_clear_press()
		return
	if kind!="up":return
	# 松手可能先于下一帧。先补算门牌试听，避免低帧率时把长按误判成进门。
	if _check_hold(0.0):return
	var target:=pressed
	_clear_press()
	enter(target)

func cancel() -> void:
	_clear_press()
	if active!=null:
		active.cancel()
		if waiting=="" and not discarded:active.try_preserve()

func tick(dt:float) -> void:
	_resume()
	timer=maxf(0,timer-dt)
	if active!=null:
		active.tick(dt)
		return
	if preview>0:
		preview-=dt
		if preview<=0:g.hub.prompt(Lines.CUES.street[0])
	# 和小岛一样，按住只听门牌。松开时不会意外进入，移动和取消也不会补发预听。
	_check_hold(dt)

func hint() -> void:
	_resume()
	if active!=null:
		active.hint()
		return
	preview=0
	timer=3.6
	g.hub.prompt(Lines.CUES.street[0])
	g.hub.say(Lines.CUES.street[1])

func draw() -> void:
	if active!=null:
		active.draw()
		return
	for i in ROOMS.size():
		var rect:Rect2=[LEFT,MID,RIGHT][i]
		var raised:bool=pressed==ROOMS[i]
		if raised:rect.position.y+=6
		var p:=rect.get_center()
		var tint:Color=[TEAL,SKY,RED][i]
		var sky:Color=[Color("#d6edcc"),Color("#cceefa"),Color("#ffe1b3")][i]
		a.shadow(p+Vector2(0,236),382,30)
		g.plate(rect,MILK,49,6 if raised else 12,WHITE,7)
		g.plate(Rect2(p-Vector2(174,198),Vector2(348,321)),sky,38,0,tint.lightened(.19),4)
		match i:
			0:_garden(p)
			1:Overlay.toy(g,a,p-Vector2(0,17),1.32,Kit.FREE)
			2:_stall(p)
		g.pill(Rect2(p+Vector2(-154,99),Vector2(308,96)),TITLES[i],tint,43)
		if timer>0 and clampi(floori((3.6-timer)/1.2),0,2)==i:
			g.star(p+Vector2(133,106+sin(a.time*3)*5),24,GOLD)

func _garden(p:Vector2) -> void:
	a.oval(p+Vector2(0,59),161,39,Color("#83c479"))
	for i in [-1,1]:
		a.sprite("square",p+Vector2(i*64,9),159,2 if i==-1 else 1)
		a.sprite("flower",p+Vector2(i*135,36),59,0 if i==-1 else 4)
	a.sprite("triangle",p+Vector2(0,-101),156,0)
	a.sprite("wing",p+Vector2(-121,-101+sin(a.time*2.3)*7),86,4,0,.24)
	a.sprite("ball",p+Vector2(131,-126),69,2)
	a.sprite("rabbit",p+Vector2(1,24),134,0,0,.01,true)

func _stall(p:Vector2) -> void:
	a.shadow(p+Vector2(0,63),330,21)
	g.plate(Rect2(p-Vector2(157,121),Vector2(312,182)),Color("#db9153"),32,7,WHITE,3)
	g.plate(Rect2(p-Vector2(135,118),Vector2(270,135)),Color("#fff4d2"),18,0,Color.TRANSPARENT,0)
	a.sprite("bear",p-Vector2(0,47),145,0,0,0,true)
	for i in 9:
		var c:=MILK if i%2==0 else RED
		g.plate(Rect2(p+Vector2(-159+i*35,-157),Vector2(38,66)),c,16,6,c,0)
	a.line(p+Vector2(-153,14),p+Vector2(153,14),GOLD,25)
	a.sprite("apple",p+Vector2(78,-10),68)
	a.sprite("carrot",p+Vector2(-96,-7),79)
	a.sprite("coin",p+Vector2(4,41+sin(a.time*2.1)*4),91,0,5)
