extends "res://common/surface.gd"
## 角色位置、口播与柜台状态分开。游戏始终接纳两只手，也可由一人轮流操作两边。
const Market=preload("res://english/duet/market.gd")
const Lines=Market.Lines
const Scene=Market.Scene
const Hands=preload("res://english/duet/hands.gd")
const Layout=preload("res://english/duet/layout.gd")
const Speech=preload("res://english/duet/speech.gd")
const View=preload("res://english/duet/view.gd")
const TOOL_FX:=["stamp","snap","pour","wing","cloth","basket","block","roll","bubble",
	"splash","coin","snip","pop","tidy","toy","stamp","wing","snap"]
const TIPS=Lines.TIPS
const CHAT=Lines.CHAT
var hub
var view
var m:=Market.new()
var hands:=Hands.new()
var speech:=Speech.new()
var mode:="duet"
var motion:=true
var disposed:=false
var first_visit:=false
var completed_now:=false
var save_warning:=false
var clock:=0.0
var idle:=0.0
var cue:=""
var cue_age:=0.0
var cue_given:=false
var event:={}
var age:=8.0
var tool_age:=8.0
var tool_start:=0.0
var tool_turn:=1.0
var tool_angle:=0.0
var trim_age:=8.0
var trim_from:=Vector2.ZERO
var play_age:=8.0
var twist:=0.0
var phrases:=[[],[]]
var _needs_save:=0.0
var _activity:=0.0

func setup(host,lesson:Dictionary) -> void:
	hub=host
	motion=bool(hub.motion)
	m.open(str(lesson.get("storage","")),int(lesson.get("world_index",0)))
	speech.hub=hub
	speech.parts=m.book.data.parts
	first_visit=m.row.total==0 and m.fresh()
	if is_inside_tree():view=View.new()
	_refresh()
	if not m.book.blocked.is_empty():
		hub.note("小店记录暂时只读，原来的作品已保留")
	if m.fresh():
		speech.play([TIPS.start,CHAT.welcome] if first_visit else [CHAT.welcome])
		_guide("wish0")
	elif m.state()==Scene.DONE:speech.play([m.products[m.row.offer].result])
	else:_demo(true)

func diagnostic() -> String:
	return m.flag()

func echo_line() -> Dictionary:
	return speech.echo.duplicate()

func _prompt() -> void:
	var text:=""
	var count:=0
	match m.state():
		Scene.PICK:
			if m.fresh():text="小兔许愿，小熊推荐"
			elif m.row.wish<0:text="小兔想要什么？"
			else:text="小熊挑一样推荐吧"
			count=1 if m.fresh() else 2
		Scene.TALK:
			text="小兔，愿意换成这个吗？"
			count=2
		Scene.MAKE:
			if m.row.worked:text="小兔再挑一样"
			elif m.row.trim>=0:text="小熊来"+m.shop[3]
			else:text="小兔挑装饰，小熊"+m.shop[3]
			count=3
		Scene.DONE:
			text="一起做好啦！转转看"
			count=4
		Scene.ALBUM:
			hub.prompt(m.shop[0]+" · 收藏册",m.page+1,m.row.orders.size())
			return
	hub.prompt(text,count,4)

func _refresh() -> void:
	phrases=m.captions()
	_prompt()
	if view!=null:view.build(self)
	queue_redraw()

func _guide(id:String) -> void:
	cue=id
	cue_age=0.0
	cue_given=true
	queue_redraw()

func _demo(announce:bool) -> void:
	var id:=""
	var audio:=[]
	match m.state():
		Scene.PICK:
			if m.fresh():
				id="wish0"
				audio=[TIPS.start,CHAT.welcome]
			elif m.row.wish>=0:
				id="offer"+str(m.seller.find(m.row.wish))
				audio=[TIPS.offer,m.products[m.row.wish].ask]
			else:
				id="wish"+str(m.shelf.find(m.row.offer))
				audio=[TIPS.ask,m.products[m.row.offer].offer]
		Scene.TALK:
			id="decide"
			audio=[TIPS.answer,m.products[m.row.offer].offer]
		Scene.MAKE:
			id="tool" if m.row.trim>=0 else "trim0"
			audio=[TIPS.trim if m.row.worked else m.shop[5]]
		Scene.DONE:
			id="center"
			audio=[TIPS.finish,m.products[m.row.offer].result]
		Scene.ALBUM:
			id="center"
			audio=[TIPS.review]
	_guide(id)
	if announce:speech.play(audio)

func hint() -> void:
	if disposed:return
	hands.clear()
	idle=0
	_demo(true)
	_wake()

func _wake() -> void:
	_activity=.16
	if view!=null:view.wake(self)
	queue_redraw()

func _save() -> void:
	_needs_save=0
	if try_preserve() or save_warning:return
	save_warning=true
	hub.note("小店还没存好，离开时可以重试")

func try_preserve() -> bool:
	if not m.book.preserve():return false
	save_warning=false
	return true

func abandon_changes() -> void:
	m.book.abandon()

func suspend() -> void:
	if disposed:return
	hands.clear()
	speech.stop(speech.active)
	cue=""
	_save()
	_wake()

func leave() -> void:
	if disposed:return
	hands.clear()
	speech.stop()
	try_preserve()
	if view!=null:view.dispose()
	view=null
	disposed=true

func back() -> bool:
	if disposed:return false
	hands.clear()
	if m.page<0:return false
	act("resume")
	return true

func _speak_side(role:int) -> void:
	var line:Array=caption(role)
	if line.is_empty():
		speech.play([TIPS.ask] if role==0 else [CHAT.welcome])
		return
	speech.play([line])

func caption(role:int) -> Array:
	if speech.active and speech.role==role:return speech.current
	return phrases[role]

func _choice_voice(id:String,join:bool) -> void:
	var slot:=int(id.right(1))
	var side:=Layout.owner(id)
	var product:Dictionary=m.products[m.option(side,slot)]
	var claim:Array=product.ask if side==0 else product.offer
	var noun:Array=product.want_word if side==0 else product.give_word
	speech.play(speech.phrase(claim,noun),"choose",join)

func preview(id:String) -> void:
	if id.left(-1) in ["wish","offer"]:_choice_voice(id,false)
	elif id.begins_with("trim"):speech.play([Lines.trim(m.world,int(id.right(1)))])
	elif id in ["tool","again"]:speech.play([Lines.action(m.world)])
	elif id.left(-1) in ["voice","actor"]:_speak_side(int(id.right(1)))
	elif id in ["yes","no"]:speech.play([CHAT[id]])
	elif id in ["swap","new","page"]:speech.play([TIPS[id]])
	elif id=="album":speech.play([TIPS.empty if m.row.orders.is_empty() else TIPS.review])
	elif id=="parts":speech.play([TIPS.whole if speech.parts else TIPS.part])
	elif id=="reset":speech.play([TIPS.restart])
	elif m.page>=0:speech.play([m.products[m.material()].result])
	else:_repeat()
	_wake()

func _repeat() -> void:
	if not speech.echo.is_empty():
		var last:=speech.echo
		speech.play([[last.key,last.zh]])
	else:_demo(true)

func _choose(id:String,prev:int) -> void:
	var side:=Layout.owner(id)
	var n:=int(id.right(1))
	var already:bool=(m.wish_slot() if side==0 else m.offer_slot())==n
	var paired:bool=prev==Scene.PICK and not m.fresh() and (m.row.wish<0 if side==0 else m.row.offer<0)
	if not already:m.suggest(side,n)
	_choice_voice(id,paired)
	if m.state()==Scene.MAKE:
		hub.fx("snap")
		hub.spark(Layout.PRODUCT,Color("ffd76a"))
		_guide("trim0")
	elif m.state()==Scene.TALK:
		hub.fx("soft")
		_guide("decide")
	else:hub.fx("basket" if side==1 else "paper")

func _craft(id:String,f:Dictionary) -> void:
	var is_tool:=id=="tool"
	var spoken:Array
	if is_tool:
		spoken=Lines.action(m.world)
		if m.row.worked:
			speech.play([spoken])
			return
		tool_start=float(f.get("fraction",0.0))
		tool_age=0
		tool_angle=fmod(-float(f.get("sweep",0.0)),TAU)
		tool_turn=-1.0 if tool_angle<0 else 1.0
		m.operate()
		hub.fx(TOOL_FX[m.world])
	else:
		var n:=int(id.right(1))
		spoken=Lines.trim(m.world,n)
		trim_age=0
		trim_from=f.p if f.get("drag",false) else Layout.trim(m,n)
		m.customize(n)
		hub.fx("snap")
	if not m.traded():
		speech.play([spoken],"make")
		_guide("trim0" if is_tool else "tool")
		return
	completed_now=true
	play_age=0
	hub.cheer()
	hub.spark(Layout.PRODUCT+Vector2(-67,-41),Color("ffc14a"))
	hub.spark(Layout.PRODUCT+Vector2(72,19),Color("5cd0ac"))
	speech.play([spoken,m.products[m.row.offer].result],"make",true)
	_save()

func _story() -> void:
	if speech.group=="story":
		speech.stop(true)
		return
	speech.play(m.replay(),"story")
	play_age=0

func turn_product(dx:float) -> void:
	twist=wrapf(twist+dx*.011,-PI,PI)

func act(id:String,f:Dictionary={}) -> void:
	var before:=m.state()
	completed_now=false
	cue=""
	cue_given=false
	idle=0
	event={"id":id,"before":before,"origin":f.get("p",Layout.point(m,id)),"dragged":f.get("drag",false)}
	age=0
	if id.left(-1) in ["wish","offer"]:_choose(id,before)
	elif id.begins_with("trim") or id=="tool":_craft(id,f)
	elif id.left(-1) in ["voice","actor"]:_speak_side(int(id.right(1)))
	else:
		match id:
			"no","yes":
				m.accept(id=="yes")
				hub.fx("yes" if id=="yes" else "soft")
				speech.play(m.accepted(m.ticket()) if id=="yes" else [CHAT.no,m.products[m.row.wish].ask])
				if id=="yes":_guide("trim0")
			"swap":
				m.book.data.swap=not m.book.data.swap
				m.book.mark()
				hub.fx("wing")
				speech.play([TIPS.swap])
			"parts":
				m.book.data.parts=not m.book.data.parts
				m.book.mark()
				speech.parts=m.book.data.parts
				hub.fx("tap")
				speech.play([TIPS.part if speech.parts else TIPS.whole])
			"album":
				if m.row.orders.is_empty():
					hub.note("一起做好一件作品，就能收藏啦")
					speech.play([TIPS.empty])
				else:
					m.page=0
					hub.fx("book")
					speech.play([TIPS.review,m.products[m.material()].result])
			"resume","continue":
				m.page=-1
				hub.fx("page")
				speech.stop(true)
				if m.traded():speech.play([m.products[m.row.offer].result])
				else:_demo(true)
			"same":
				m.copy_order()
				play_age=8
				tool_age=8
				trim_age=8
				hub.fx("paper")
				speech.play([m.products[m.row.wish].ask])
			"prev","next":
				m.page=posmod(m.page+(-1 if id=="prev" else 1),m.row.orders.size())
				hub.fx("page")
				speech.play([m.products[m.material()].result])
			"story","listen":_story()
			"again":
				twist=0
				play_age=0
				hub.fx(TOOL_FX[m.world])
				speech.play([Lines.action(m.world),m.products[m.material()].result])
			"new","reset","page":
				m.start_over(id=="page" or (id=="new" and Lines.batches(m.world)>1))
				tool_age=8
				trim_age=8
				play_age=8
				hub.fx("page" if id=="page" else "door")
				speech.stop(true)
				speech.echo={}
				speech.play([CHAT.again,CHAT.welcome] if id=="new" else [TIPS.page if id=="page" else TIPS.restart,CHAT.welcome])
			"repeat":_repeat()
			"center":
				if before==Scene.ALBUM:_story()
				elif before==Scene.DONE:
					twist=0
					play_age=0
					hub.fx(TOOL_FX[m.world])
					speech.play([m.products[m.material()].result])
				else:_demo(true)
			"demo":_demo(true)
	if m.state()!=before or id in ["swap","page","prev","next","reset","new"]:
		hands.clear()
		twist=0
	if m.book.dirty and not save_warning:_needs_save=.52
	_refresh()
	_wake()

func contact(key:int,kind:String,p:Vector2) -> void:
	if disposed:return
	if not p.is_finite():
		hands.route(self,key,"cancel",Vector2.ZERO)
	elif kind=="down":
		if not hands.down(m,key,p):return
		cue=""
		cue_given=false
	else:hands.route(self,key,kind,p)
	idle=0
	_wake()

func tick(dt:float) -> void:
	if disposed:return
	var changed:bool=motion!=bool(hub.motion)
	motion=bool(hub.motion)
	clock+=dt
	age+=dt
	trim_age+=dt
	tool_age+=dt
	play_age+=dt
	cue_age+=dt
	if changed or speech.tick(dt):_wake()
	if hands.busy():hands.tick(self,dt)
	elif not speech.active:idle+=dt
	if _needs_save>0:
		_needs_save-=dt
		if _needs_save<=0:_save()
	if idle>7.5 and not cue_given and m.state() not in [Scene.DONE,Scene.ALBUM]:_demo(false)
	if cue!="" and cue_age>3.8:
		cue=""
		queue_redraw()
	if view!=null:view.tick(self,dt)
	if _activity>0 or (motion and (cue!="" or speech.active or age<.8 or play_age<1.85)) or hands.busy():
		_activity=maxf(0,_activity-dt)
		queue_redraw()

func _draw() -> void:
	if view!=null and not disposed:view.paint(self)
