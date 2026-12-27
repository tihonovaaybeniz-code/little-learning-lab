extends SceneTree
## 非视觉输入验证。复用玩家点按和拖放入口，不读取画面，不生成截图。
const Root=preload("res://scenes/main.tscn")
const Board=preload("res://src/board.gd")
const Field=preload("res://src/field.gd")

var app
var steps:=0
var presses:=0
var moves:=0
var checks:=0
var seen={}
var failed:=false
var last_changed:=0
var deadline:=0
var course:=-1
var rewards:=0
var breaks:=0
var max_screens:=220

func _initialize() -> void: call_deferred("_go")

func expect(good:bool,what:String) -> void:
	checks+=1
	if good or failed:return
	failed=true
	print("INPUT_CHECK_FAIL ",what," screen=",app.current_screen," phase=",app.mode," id=",app.voyage.live.ep)
	quit(1)

func sleep_frames(n:=1) -> void:
	for _i in n: await process_frame

func click_at(pt:Vector2,to:=Vector2(-100.,-100.)) -> void:
	if failed:return
	presses+=1
	var motion=InputEventMouseMotion.new()
	motion.position=pt
	motion.global_position=pt
	root.push_input(motion,true)
	var e=InputEventMouseButton.new()
	e.position=pt
	e.global_position=pt
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,true)
	if to.x>=0:
		moves+=1
		for i in 5:
			var step=InputEventMouseMotion.new()
			step.position=pt.lerp(to,(i+1.)/5.)
			step.global_position=step.position
			step.button_mask=MOUSE_BUTTON_MASK_LEFT
			root.push_input(step,true)
		pt=to
	e=InputEventMouseButton.new()
	e.position=pt
	e.global_position=pt
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=false
	root.push_input(e,true)
	await process_frame

func visit(id:String) -> void:
	if failed:return
	var holder=app.overlay if is_instance_valid(app.overlay) else app.page
	var node=holder.find_child(id,true,false)
	if not is_instance_valid(node):
		expect(false,"missing "+id)
		return
	await click_at(node.get_global_transform()*(node.size*.5))

func wait_transition(before:int) -> void:
	for i in 320:
		if failed or app.epoch>before: return
		await process_frame
	expect(false,"no transition")

func solve(board) -> void:
	var p=board.model
	var origin=board.get_global_transform()
	var turns=0
	seen[p.kind]=true
	while not p.complete() and turns<29 and not failed:
		var pos:Vector2
		turns+=1
		var node=-1
		if p.placing():
			var h=p.holes.find(-1)
			var k=p.cards.find(p.clues[h])
			var start=origin*board.card_rects[k].get_center()
			var stop=origin*board.slot_rects[h].get_center()
			if turns%2:
				await click_at(start,stop)
			else:
				await click_at(start)
				await click_at(stop)
			continue
		match p.kind:
			"pairs":
				var a=p.state.find(0)
				await click_at(origin*board.card_rects[a].get_center())
				node=p.cards.find(p.cards[a],a+1)
			"path":
				for j in p.cards.size():
					if p.usable(j):
						node=j;break
			"echo": node=p.cards.find(p.clues[p.current])
			"diff":
				for j in p.cards.size():
					if p.usable(j) and p.clues[j]!=p.cards[j]:
						node=j;break
			"find":node=p.cards.find(p.clues[0])
			"wish":node=p.cards.find(p.clues[p.current])
		expect(node>=0,"no next step")
		pos=origin*board.card_rects[node].get_center()
		await click_at(pos)
	expect(p.complete(),"board did not finish "+p.kind)

func act(id:int,branch:int) -> void:
	var previous=app.epoch
	var old=app.mode
	match old:
		"story","request","reply","stamp":
			await visit("Continue")
		"dress":
			await visit("Tab3")
			await visit("Pick"+str(branch))
			await visit("AcceptLook")
		"seek":
			var k=app.interaction
			var origin=k.get_global_transform()
			if k.game=="sequence":
				for key in range(k.order_step,k.quest.order.size()):
					await click_at(origin*k.zones[k.order_slots.find(key)])
				await wait_transition(previous)
				steps+=1
				return
			if id==1:
				await click_at(origin*k.zones[(k.target_index+1)%k.zones.size()])
				expect(app.epoch==previous,"wrong key advanced")
			await click_at(origin*k.zones[k.target_index])
		"play":
			if app.voyage.live.clothes[3]!=branch:
				await visit("Pin"+str(branch))
				previous=app.epoch
			if id==1:
				await visit("Continue")
				expect(not app.pending,"tip advanced")
				await visit("Pause")
				expect(is_instance_valid(app.overlay),"settings missing")
				var wanted=1 if course==-1 else course/2
				await visit("Grade"+str(1-wanted))
				await visit("Grade"+str(wanted))
				await visit("ResumeGame")
				expect(app.mode=="play" and app.voyage.settings.level==wanted,"difficulty")
				previous=app.epoch
			if course>=0:expect(app.voyage.settings.level==course/2 and app.voyage.live.clothes[3]==course%2,"route")
			await solve(app.interaction)
		"gift":
			var k=app.interaction
			var origin=k.get_global_transform()
			if k.game=="bloom":
				expect(app.voyage.data.done==25,"before flower")
				await visit("BloomTogether")
				expect(app.voyage.live.work.get("blossom",false),"flower was not saved")
			elif k.game=="open":
				expect(app.voyage.data.done==25,"before opening book")
				await visit("OpenInvitation")
			elif k.game=="give":
				if id%2:
					await click_at(origin*k.zones[0],origin*k.target_point)
				else:
					await click_at(origin*k.zones[0])
					await click_at(origin*k.target_point)
			else:
				for v in k.zones.duplicate():
					await click_at(origin*v)
		_: expect(false,"unknown step")
	await wait_transition(previous)
	steps+=1

func _go() -> void:
	# 使用无持久化的独立会话，避免更改玩家目录。
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--course="):course=int(arg.get_slice("=",1))
	seed(3207+course)
	Engine.time_scale=8.
	app=Root.instantiate()
	app.test_file=""
	app.start_silent=true
	root.add_child(app)
	await sleep_frames(3)
	expect(app.current_screen=="home","home")
	app._back()
	expect(is_instance_valid(app.overlay) and app.overlay.name=="Exit","exit confirmation")
	app._back()
	expect(app.overlay==null and app.current_screen=="home","cancel exit")
	expect(not app.saving_alert.visible,"normal save displayed a warning")
	if course>=2:
		await visit("Settings")
		await visit("Grade1")
		await visit("ResumeGame")
		expect(app.voyage.settings.level==1,"explore not applied")
	await visit("Closet")
	expect(app.current_screen=="dressing","closet")
	await visit("Pick1")
	await visit("Tab1")
	await visit("Pick1")
	await visit("Spin")
	await visit("CancelLook")
	expect(app.voyage.live.clothes==[0,0,0,0],"cancel mutated outfit")
	await visit("Closet")
	await visit("Pick1")
	await visit("AcceptLook")
	expect(app.voyage.live.clothes[0]==1,"outfit did not save")
	await visit("Map")
	await visit("Visit3")
	expect(app.current_screen=="map","locked jump")
	await visit("Visit1")
	var limit=0
	while not failed and app.current_screen!="gallery" and limit<max_screens:
		limit+=1
		if app.current_screen=="clip":
			await visit("Skip")
			await sleep_frames()
			continue
		if app.current_screen=="rest":
			breaks+=1
			await visit("RestGo")
			continue
		if app.current_screen!="play":
			expect(false,"unexpected "+app.current_screen)
			break
		var id=int(app.voyage.live.ep)
		var branch=1 if id in [2,3,5,8,10,12,13,15,17,20,21,23,25,26] else 0
		if course>=0:branch=course%2
		if app.mode=="stamp":rewards+=1
		await act(id,branch)
	expect(rewards==26 and breaks==12,"stamps or breaks")
	expect(app.voyage.data.done==26 and app.voyage.data.postcards.size()==26,"didn't finish")
	if failed:return
	await visit("Stamp26")
	expect(app.current_screen=="postcard","final stamp")
	await visit("Replay")
	expect(app.voyage.replay and app.voyage.live.phase=="story","replay")
	await visit("Map")
	expect(app.voyage.data.done==26 and not app.voyage.replay,"replay lost live")
	await visit("Home")
	expect(app.current_screen=="home","home again")
	if not failed:
		print("INPUT_OK episodes=",app.voyage.data.done," screens=",steps," checks=",checks," taps=",presses," drag=",moves," kinds=",seen.size()," route=",course," rewards=",rewards," rests=",breaks)
		quit(0)
