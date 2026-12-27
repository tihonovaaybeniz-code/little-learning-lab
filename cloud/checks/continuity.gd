extends SceneTree
## 只用会话测试文件。读取真实关卡与资源，不依赖设备像素或屏幕截图。
const Voyage=preload("res://src/voyage.gd")
const Puzzle=preload("res://src/puzzle.gd")
const Talk=preload("res://src/speech.gd")
const Doll=preload("res://src/cast.gd")
const UI=preload("res://src/ui.gd")
var issues:Array=[]
var clips={}
var icons={}
var states:=0
var count:=0
var texts:=0
var temp_prefix="user://cloud_probe_%d"%OS.get_process_id()

func _initialize() -> void: call_deferred("_verify")

func require(ok:bool,problem:String) -> void:
	count+=1
	if ok:return
	issues.append(problem)
	if issues.size()<=10:printerr("CHECK_FAIL ",problem)

func media_line(text:String,is_caption:=false) -> void:
	if text.is_empty():return
	if not clips.has(text):
		var path=Talk.path_for(text)
		require(ResourceLoader.exists(path),"unavailable voice "+text)
		if ResourceLoader.exists(path):
			var source=load(path)
			require(source is AudioStreamOggVorbis and source.get_length()>0.20,"empty audio "+text)
			clips[text]=source.get_length()
	if is_caption:
		texts+=1
		for c in text:
			require(UI.SANS.has_char(c.unicode_at(0)),"missing glyph "+c)

func sticker(key:String) -> void:
	if key in icons:return
	icons[key]=true
	require(UI.texture(key)!=null,"missing "+key)

func check_media(book) -> void:
	for phrase in book.words.values():media_line(phrase)
	for e in book.all:
		require(e.route.has("stamp") and e.route.has("story"),"missing route "+str(e.id))
		require(ResourceLoader.exists("res://assets/models/"+e.friend+".glb"),"missing "+e.friend)
		require(ResourceLoader.exists("res://assets/backdrops/b%d.webp"%int(e.place)),"missing backdrop")
		sticker(e.item)
		media_line(e.opening,true)
		media_line(e.fin,true)
		if e.has("dress_hint"):media_line(e.dress_hint)
		for step in e.route:
			match step:
				"seek":
					media_line(e.search,true)
					for extra in e.get("options",[])+e.get("order",[]):sticker(extra)
				"request","reply":
					media_line(e[step].text,true)
					sticker(e[step].icon)
				"play":
					for g in e.games:
						media_line(g.hint,true)
						for a in g["keys"]:sticker(a+"pic" if g.type=="jig" and a in ["bridge","wing"] else a)
				"gift":
					media_line(e.end.hint,true)
					if e.end.has("finish"):media_line(e.end.finish,true)
					if e.end.has("bloom"):media_line(e.end.bloom,true)
					for t in e.end["keys"]:sticker(t)
					for k in ["target","arrival","reveal"]:
						if e.end.has(k):sticker(e.end[k])
					for actor in e.end.get("members",[]):
						require(ResourceLoader.exists("res://assets/models/"+actor+".glb"),"missing "+actor)
	for i in ["petalticket","star","cloud"]:sticker(i)
	for i in 6:sticker("outfit"+str(i))

func check_closet() -> void:
	var doll=Doll.new()
	root.add_child(doll)
	doll.size=Vector2(550,650)
	doll.setup("courier",[0,0,0,0],true,1.)
	for outfit in 6:
		for hat in 5:
			for hair in 4:
				for pin in 2:
					doll.apply([outfit,hat,hair,pin])
					var ok=true
					for i in 6:
						ok=ok and doll.rig["Outfit"+str(i)].visible==(i==outfit)
					for i in 5:
						ok=ok and doll.rig["Hat"+str(i)].visible==(i==hat)
					ok=ok and doll.rig.PinFlower.visible==(pin==0) and doll.rig.PinButterfly.visible==(pin==1)
					require(ok,"outfit lost "+str([outfit,hat,hair,pin]))
	doll.free()

func recover(step) -> void:
	var board=Puzzle.new()
	board.setup(step.hint(),step.settings.level,step.live.seed,step.live.work)
	var tries=0
	while not board.complete() and tries<28:
		tries+=1
		var k=board.suggested_card()
		require(k>=0,"no accessible choice")
		if k<0:return
		var result:int
		if board.placing():
			result=board.put(k,board.clues.find(board.cards[k]))
		else:
			result=board.choose(k)
		require(result>=0,"wrong suggested card")
		# 选中状态只存在页面内，已完成的配对或拼块必须在强制重启后保留。
		if not board.complete() and board.face==-1:
			step.part(board.record())
			var snapshot=board.record()
			var initial=step.live.clothes[3]
			step.badge(1-initial)
			step.save()
			var restore=Voyage.new()
			restore.start(temp_prefix)
			restore.badge(initial)
			require(restore.live.ep==step.live.ep and restore.live.phase=="play","lost checkpoint")
			var after=Puzzle.new()
			after.setup(restore.hint(),restore.settings.level,restore.live.seed,restore.live.work)
			require(after.record()==snapshot,"state mismatch "+str([step.live.ep,board.kind,step.settings.level]))
			step=restore
			board=after
			states+=1
	require(board.complete(),"unreachable "+board.kind)

func cleanup() -> void:
	for ext in [".a",".b"]:
		if FileAccess.file_exists(temp_prefix+ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_prefix+ext))

func _verify() -> void:
	seed(2000325)
	var book=Voyage.new()
	book.start("")
	check_media(book)
	check_closet()
	for level in 2:
		for pin in 2:
			for i in range(1,27):
				cleanup()
				var step=Voyage.new()
				step.start("")
				step.preview_episode(i,pin==1,level==1,"play")
				step.prefix=temp_prefix
				step.save()
				recover(step)
	cleanup()
	print("CONTINUITY_CHECK outfits=240 boards=104 restored=",states," voices=",clips.size()," icons=",icons.size()," captions=",texts," assertions=",count," errors=",issues.size())
	quit(0 if issues.is_empty() else 1)
