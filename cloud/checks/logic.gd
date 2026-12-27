extends SceneTree
const Book=preload("res://src/voyage.gd")
const Board=preload("res://src/puzzle.gd")

var count=0
var errors: Array=[]
var seen={}
var resumptions=0

func expect(value: bool, extra: String) -> void:
	count+=1
	if not value:
		errors.append(extra)
		if errors.size()<6: push_error(extra)

# 验证仅从题面数据推导出的操作，全程调用实际玩家使用的 choose / put。
func clear_one(p, tag):
	var tries=0
	while not p.complete() and tries<40:
		tries+=1
		var status = -8
		if p.placing():
			var h=p.holes.find(-1)
			status=p.put(p.cards.find(p.clues[h]),h)
		elif p.kind=="pairs":
			var a=p.state.find(0)
			p.choose(a)
			status=p.choose(p.cards.find(p.cards[a],a+1))
		elif p.kind=="echo": status=p.choose(p.cards.find(p.clues[p.current]))
		elif p.kind=="wish": status=p.choose(p.cards.find(p.clues[p.current]))
		elif p.kind=="path":
			for i in p.cards.size():
				if p.usable(i):
					status=p.choose(i)
					break
		elif p.kind=="diff":
			for i in p.cards.size():
				if p.usable(i) and p.cards[i]!=p.clues[i]:
					status=p.choose(i)
					break
		elif p.kind=="find": status=p.choose(p.cards.find(p.clues[0]))
		if status<0:
			expect(false,"invalid step "+tag)
			return
	expect(p.complete(),"unsolved "+tag)
	if p.kind=="path": expect(p.path_connected(),"no connection "+tag)
	if p.placing(): expect(p.holes.find(-1)<0,"missing piece "+tag)
	seen[p.kind]=true

func _init():
	var prefix := "user://checks_only"
	for suffix in [".a",".b"]:
		if FileAccess.file_exists(prefix+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+suffix))
	var live=Book.new()
	live.start("")
	expect(live.all.size()==26,"episode count")
	for level in 2:
		for brooch in 2:
			live.start("")
			live.settings.level=level
			for idx in 26:
				var e=idx+1
				expect(live.open(e),"unlock %d"%e)
				expect(not live.open(e+1),"early unlock")
				expect(live.live.ep==e,"stage id")
				live.badge(brooch)
				var timeline:Array=live.current().route
				expect(timeline[0]=="story" and timeline.back()=="stamp" and timeline.count("play")==1,"timeline")
				for action in timeline.slice(0,timeline.find("play")):
					expect(live.step(action),"cannot play "+action)

				expect(live.live.phase=="play","play not reached")
				for seed_value in range(16):
					var t=Board.new()
					t.setup(live.hint(),level,seed_value)
					clear_one(t,str([idx,brooch,level,seed_value]))
				for action in timeline.slice(timeline.find("play"),timeline.size()-1):
					expect(live.data.done==idx,"early claim")
					expect(live.step(action),"cannot play "+action)
				expect(not live.step(timeline[-2]) and live.data.postcards.size()==e,"dup")
				if e==13:expect(live.contact_state(1)=="away" and live.contact_state(7)=="away" and live.contact_state(3)=="away" and live.contact_state(2)=="home","away")
				if e==14:expect(live.contact_state(1)=="news","news")
				if e==15:expect(live.contact_state(7)=="help","frog")
				if e==17:expect(live.contact_state(9)=="news","fox")
				if e==19:expect(live.contact_state(3)=="help","return fox")
				if e==20:expect(live.contact_state(1)=="home" and live.contact_state(7)=="home" and live.contact_state(3)=="home","all returned")
				if e==22:expect(live.contact_state(1)=="home","back")
				live.after_stamp()
				# 重温不可修改首通衣橱和收藏。
				var before=JSON.stringify(live.data)
				expect(live.open(e) and live.replay,"replay")
				live.badge(1-brooch)
				live.begin_try();live.change(0,1);live.commit_try()
				live.leave_replay()
				expect(JSON.stringify(live.data)==before,"replay mutated live save")
			expect(live.pages()==8 and live.data.done==26,"final chapter")
	# 切胸针、改难度与暂停不会带走已经送到的信或已经揭开的道具。
	for ep in 26:
		live.start("")
		live.preview_episode(ep+1,false,true,"play")
		var puzzle=Board.new()
		puzzle.setup(live.hint(),1,live.live.seed)
		var part={"id":puzzle.version,"state":[1,0,1],"progress":1}
		live.part(part)
		live.badge(1)
		expect(live.live.work.is_empty(),"other path has own work")
		live.part({"id":"butterfly"})
		live.begin_try()
		live.change(3,0)
		live.commit_try()
		expect(live.live.work==part,"branch lost after wardrobe")
		live.badge(1)
		expect(live.live.work.id=="butterfly","second path lost")
		live.toggle_level()
		live.badge(0)
		expect(live.live.work.is_empty(),"stale work crossed grade")
	live.start("")
	live.preview_episode(8,false,true,"gift")
	live.part({"revealed":true})
	live.toggle_level()
	expect(live.live.work.get("revealed",false),"revealed item lost")
	# 一条落盘的完整旅程，在每个结点重启并重新解析数据。
	live.start(prefix)
	for k in 26:
		var limit=0
		while live.live.phase!="stamp" and limit<10:
			limit+=1
			var previous=live.live.phase
			live.step(previous)
			var recovered=Book.new()
			recovered.start(prefix)
			expect(recovered.live.phase==live.live.phase and recovered.live.ep==k+1,"disk resume")
			resumptions+=1
			live=recovered
		if k==1:expect(live.needs_break,"rest reminder lost after app restart")
		live.after_stamp()
	var f=FileAccess.open(prefix+(".a" if live.serial%2 else ".b"),FileAccess.WRITE)
	f.store_string('{"partial":')
	f.close()
	var other=Book.new()
	other.start(prefix)
	expect(other.live.phase=="gift" and other.data.done==25,"last complete record")
	for ext in [".a",".b"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+ext))
	print("LOGIC_CHECK paths=104 seeds=16 kinds=",seen.size()," resumed=",resumptions," assertions=",count," errors=",errors.size())
	quit(0 if errors.is_empty() else 1)
