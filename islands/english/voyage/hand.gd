extends RefCounted
## 只在松手时确认。长按已经点读、滑出游戏、跨页或系统取消的手指都不能顺带提交。
const Layout=preload("res://english/voyage/layout.gd")
const Lines=preload("res://english/voyage/lines.gd")
const Phase=preload("res://english/voyage/journal.gd").Phase
const DRIFT:=24.0
const BUTTON_IDS:=["left","center","right","map","back","chinese","prev","next","goal","replace","remove","go","create","caption"]
var held:=false
var owner:=""
var start:=Vector2.ZERO
var finger:=Vector2.ZERO
var age:=0.0
var down_at:=0
var farthest:=0.0
var preview:=false
var slipped:=false
var mode:=""
var rotation:=0.0
var initial_turn:=0.0
var progress:=0.0

func cancel() -> void:
	held=false
	owner=""
	age=0
	farthest=0
	preview=false
	slipped=false
	mode=""
	progress=0
	rotation=0
	initial_turn=0

func tick(g,dt:float) -> void:
	if not held:return
	age=maxf(age+dt,(Time.get_ticks_msec()-down_at)*.001)
	if age>=0.58 and not preview and not slipped and farthest<DRIFT:
		preview=true
		if owner!="":g.audition(owner)

func _turn(delta:Vector2) -> void:
	var center:=Layout.point(owner)
	var pos:=finger-center
	var old:=pos-delta
	if pos.length()>12 and old.length()>12:
		var angle:=wrapf(atan2(pos.y,pos.x)-atan2(old.y,old.x),-PI,PI)
		if absf(angle)<2.4:rotation+=angle

func _move(g,p:Vector2) -> void:
	if not Layout.in_play_area(g,p):
		cancel()
		return
	var previous:=finger
	finger=p
	if preview:return
	if owner in BUTTON_IDS and Layout.hit(g,p)!=owner:slipped=true
	var delta:=finger-start
	farthest=maxf(farthest,delta.length())
	if owner.begins_with("toy/"):_turn(finger-previous)
	if farthest<DRIFT:return
	var r=g.trip
	if mode=="":
		mode="away"
		if owner.begins_with("toy/"):
			if r.is_action():mode="perform"
			elif r.page=="yard":mode="stage"
			elif r.page=="story" and r.phase in [Phase.FIND,Phase.COMPARE]:mode="bring"
			elif r.page in ["map","history","show"] or r.completed:mode="spin"
		elif owner.begins_with("rack/"):mode="load"
		elif owner.begins_with("car/") and r.page=="yard":mode="swap"
		elif r.page in ["map","history"] and (owner=="" or owner.begins_with("station/")):mode="browse"
		elif owner=="engine" and (r.page=="yard" or r.phase==Phase.READY):mode="drive"
	if mode in ["perform","stage"]:
		var verb:String=Lines.row_for(r.target)[2]
		match verb:
			"up":progress=-delta.y/84.0 if absf(delta.x)<1.18*absf(delta.y) else 0.0
			"down":progress=delta.y/84.0 if absf(delta.x)<1.18*absf(delta.y) else 0.0
			"right":progress=delta.x/84.0 if absf(delta.y)<1.18*absf(delta.x) else 0.0
			"wave":progress=absf(delta.x)/84.0 if absf(delta.y)<1.28*absf(delta.x) else 0.0
			"spin":progress=absf(rotation)/1.6
			_:progress=0
		progress=clampf(progress,0,1)

func carrying() -> bool:
	return mode in ["bring","load","swap"] or (mode=="stage" and finger.y>=389)

func _finish(g,p:Vector2) -> void:
	if preview:return
	var r=g.trip
	var index:=int(owner.get_slice("/",1))
	var destination:=Layout.cart_at(p,true)
	var travel:=p-start
	if farthest<DRIFT:
		if not owner.is_empty() and not slipped and Layout.hit(g,p)==owner:g.press(owner)
		return
	match mode:
		"bring":
			if r.phase==Phase.FIND and destination>=0:g.press(owner)
			elif r.phase==Phase.COMPARE and index!=1 and Layout.box(Layout.TOYS[1],Vector2(258,210)).has_point(p):g.press(owner)
			elif travel.length()>60:g.demonstrate()
		"stage","perform":
			if mode=="stage" and destination>=0:g.arrange(destination)
			elif travel.length()>=28 and travel.length()<=200 and farthest<226:
				if progress>=0.35:g.perform(progress)
				elif mode=="perform":g.demonstrate()
		"load":
			if r.page=="yard":
				if Layout.box(Layout.TOYS[1],Vector2(294,216)).has_point(p):g.press(owner)
			elif destination>=0:g.load_block(index,destination)
			elif travel.length()>60:g.demonstrate()
		"swap":
			if destination>=0 and destination!=index:g.arrange(destination,index)
			elif p.y>=586 and travel.y>93:g.arrange(-1,index)
		"browse":
			if absf(travel.x)>72 and absf(travel.x)>1.5*absf(travel.y):
				g.press("next" if travel.x<0 else "prev")
		"spin":
			if absf(travel.x)>32 and absf(travel.x)>absf(travel.y):g.rotate_toy(index,initial_turn+travel.x*0.014)
		"drive":
			if travel.x>64 and absf(travel.y)<66:g.press("engine")

func feed(g,kind:String,p:Vector2) -> void:
	match kind:
		"cancel":cancel()
		"down":
			cancel()
			if not Layout.in_play_area(g,p):return
			held=true
			down_at=Time.get_ticks_msec()
			owner=Layout.hit(g,p)
			start=p
			finger=p
			if owner.begins_with("toy/"):initial_turn=g.spins[int(owner.get_slice("/",1))]
			g.idle=0
		"move":
			if held:_move(g,p)
		"up":
			if not held:return
			_move(g,p)
			if held:
				# 掉帧时抬起也补判一次长按，试听不会同时送出一个答案。
				tick(g,0.0)
				_finish(g,p)
			cancel()
