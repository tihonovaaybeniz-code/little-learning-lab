extends "res://common/surface.gd"
## 触控区是图标绘制的唯一位置来源。左边选纸偶和布景，右边导演动作，下方是六段故事。
const Icons = preload("res://paint/puppet/icons.gd")
const Stage = preload("res://paint/puppet/stage.gd")
const Doll = preload("res://paint/puppet/doll.gd")
const Story = preload("res://paint/puppet/story.gd")
const Reel = preload("res://paint/puppet/reel.gd")
const Words = preload("res://paint/puppet/words.gd")
const Pigment = preload("res://paint/pigment.gd")
const Sheet = preload("res://paint/sheet.gd")
const Scenery = preload("res://paint/puppet/scenery.gd")
const MILK := Icons.MILK
const ROSE := Icons.RED
const TEAL := Icons.TEAL
const PURPLE := Icons.VIOLET
const HONEY := Icons.LEMON
const BOARD := Rect2(185,554,910,134)
const BASE := {
	"cast/0":Rect2(23,115,146,105),"cast/1":Rect2(23,231,146,105),
	"scene":Rect2(23,352,146,80),"shelf":Rect2(23,448,146,83),
	"paper":Rect2(23,569,146,107),
	"action":Rect2(1110,115,146,105),"tempo":Rect2(1110,231,146,105),
	"effects":Rect2(1110,352,146,80),"store":Rect2(1110,448,146,83),
	"play":Rect2(1110,569,146,107),
	"undo":Rect2(198,577,74,83),"redo":Rect2(280,577,74,83),
	"clip":Rect2(977,570,105,94)
}
var icons := Icons.new()
var portraits := [Doll.Cutout.new(),Doll.Cutout.new()]
var controls := {}
var pressed := ""
var cues: Array = []
var cue_phase := 0.5
var story
var screen
var cached: Array = []
var showing_copy := false
var inside := false

func install() -> void:
	for cutout in portraits:add_child(cutout)
	inside = true

func hit(point: Vector2) -> String:
	for code in controls:
		if controls[code].has_point(point):return code
	return ""

func pressure(name_: String) -> void:
	if pressed==name_:return
	pressed = name_
	queue_redraw()

func highlight(targets: Array, phase: float = 0.5) -> void:
	var changed := targets!=cues
	if not changed and (cues.is_empty() or absf(phase-cue_phase)<0.05):return
	cues = targets.duplicate()
	cue_phase = phase
	queue_redraw()

func sync(data, reel, copy: bool = false, force: bool = false) -> void:
	if not inside:return
	story = data
	screen = reel
	showing_copy = copy
	var key := [story.revision,story.index,story.player,reel.mode,reel.clip,reel.beat,copy]
	if not force and key==cached:return
	var clothes: bool = force or cached.is_empty() or cached[0]!=story.revision or cached[-1]!=copy
	cached = key
	controls.clear()
	for i in 2:portraits[i].visible = false
	if screen.full():
		match reel.mode:
			Reel.END:
				controls.finish = Rect2(205,570,254,91)
				controls.again = Rect2(503,570,263,91)
				if not copy:controls.store = Rect2(814,570,259,91)
				else:controls.edit_saved = Rect2(814,570,259,91)
			_:
				controls.finish = Rect2(206,570,190,91)
				controls.pause = Rect2(894,570,177,91)
				controls.stage = Rect2(194,117,892,417)
	else:
		controls = BASE.duplicate()
		for i in 2:
			var card = portraits[i]
			var art: Dictionary = story.data.cast[i]
			if art.is_empty():continue
			if clothes:card.wear(art,true)
			card.visible = true
			card.position = BASE["cast/"+str(i)].get_center()+Vector2(0,-12)
			card.scale = Vector2.ONE*0.54
		for i in Story.LIMIT:
			if i>story.data.clips.size():break
			var code := ("beat/"+str(i)) if i<story.data.clips.size() else "add"
			controls[code] = Rect2(365+i*102,568,92,99)
		controls.stage = Rect2(194,117,892,417)
	queue_redraw()

func _tile(code: String, color: Color, active: bool = false, radius: float = 24.0) -> Rect2:
	var card: Rect2 = controls[code]
	if code==pressed:card.position.y+=3
	plate(card,color,radius,3 if pressed==code else 6,HONEY if active else Color.WHITE,5 if active else 3)
	return card

func _pair(code: String, symbol: String, text: String, color: Color, tint: Color, choice: int = 0, stack: bool = false) -> void:
	var r := _tile(code,color)
	var p := r.get_center()
	var fg := ink if color.get_luminance()>0.52 else Color.WHITE
	if stack:
		icons.glyph(self,symbol,p-Vector2(0,16),29,choice,tint)
		label(text,p+Vector2(0,27),27,fg,r.size.x-12)
	else:
		icons.glyph(self,symbol,p-Vector2(r.size.x*0.25,0),24,choice,tint)
		label(text,p+Vector2(r.size.x*0.17,0),28,fg,r.size.x*0.56)

func _draw() -> void:
	if story==null or controls.is_empty():return
	plate(BOARD,MILK,30,7,Color.WHITE,4)
	if screen.full():
		_watch()
		return
	for i in 2:
		var card := _tile("cast/"+str(i),MILK if story.player!=i else Color("#fff0bc"),story.player==i)
		var p := card.get_center()
		var available: bool = not story.data.cast[i].is_empty()
		var on: bool = story.current().tracks[i].show
		if available:
			icons.glyph(self,"visibility",p+Vector2(45,-19),15,1 if on else 0,TEAL if on else ROSE)
		else:icons.glyph(self,"plus",p-Vector2(0,12),28,0,Stage.TEAM[i])
		Pigment.dot(self,p+Vector2(-49,-22),10.5,Stage.TEAM[i])
		label(("主角" if i==0 else "搭档") if available else ("选主角" if i==0 else "加搭档"),p+Vector2(0,32),24,ink)
	_pair("scene","scene","布景",MILK,TEAL)
	_pair("shelf","shelf","故事架",MILK,TEAL)
	_pair("paper","paper","回画纸",HONEY,TEAL,0,true)
	_pair("action","move","动作",MILK,TEAL,story.track().move,true)
	_pair("tempo","beat",str(story.current().time)+" 拍",MILK,PURPLE,story.current().time>>1,true)
	_pair("effects","fx","惊喜",MILK,TEAL)
	_pair("store","save","收藏",TEAL,Color.WHITE)
	_pair("play","play","开演",ROSE,Color.WHITE,0,true)
	for code in ["undo","redo"]:
		var able: bool = not (story.history.is_empty() if code=="undo" else story.future.is_empty())
		var r := _tile(code,Color("#bef0df") if able else Color("#ece3cd"))
		icons.glyph(self,code,r.get_center(),25,0,TEAL if able else Color("#bda990"))
	for i in Story.LIMIT:
		var code := "beat/"+str(i)
		if controls.has(code):_cell(i,code)
		elif controls.has("add") and i==story.data.clips.size():
			var r := _tile("add",Color("#cff2de"))
			icons.glyph(self,"plus",r.get_center()+Vector2(0,-12),25,0,TEAL)
			label("加一段",r.get_center()+Vector2(0,26),22,ink,r.size.x-7)
		else:
			plate(Rect2(Vector2(365+i*102,568),Vector2(92,99)),Color("#f5e7ca"),21,0,Color.TRANSPARENT,0)
	_pair("clip","clip","改这段",Color("#f8d6e3"),PURPLE,0,true)
	if not cues.is_empty():
		var pulse := 0.72+0.28*cue_phase
		for code in cues:
			if not controls.has(code):continue
			var r: Rect2 = controls[code]
			plate(r.grow(4.5),Color.TRANSPARENT,28.0,0,Color("#fffdf3",pulse),5.0)
			plate(r.grow(7.5),Color.TRANSPARENT,31.0,0,Color(HONEY,pulse),3.5)

func _cell(i: int, code: String) -> void:
	var clip: Dictionary = story.data.clips[i]
	var selected: bool = story.index==i
	var r := _tile(code,Color("#ffefa6") if selected else Color("#fffdf6"),selected,19)
	var p := r.get_center()
	var bg: Color = Scenery.COLORS[clip.place.get("id",6)][0]
	plate(Rect2(p-Vector2(37,36),Vector2(74,56)),bg.lightened(0.35),12,0,Color.TRANSPARENT,0)
	var who: int = story.player if clip.tracks[story.player].show else 1-story.player
	icons.glyph(self,"move",p+Vector2(5,-9),25,clip.tracks[who].move)
	Pigment.dot(self,p-Vector2(25,28),13.6,Stage.TEAM[who])
	label(str(i+1),p-Vector2(25,28),20,Color.WHITE)
	for step in clip.time:
		var x: float = 8.0*(step-(clip.time-1)*0.5)
		var on: bool = screen.mode==Reel.TRY and screen.clip==i and screen.beat==step
		var color: Color = ROSE if clip.events[step]!=0 else TEAL
		Pigment.dot(self,p+Vector2(x,32),4.9 if on else 3.1,color,false)

func _watch() -> void:
	if screen.mode==Reel.END:
		_pair("finish","book" if showing_copy else "clip","故事架" if showing_copy else "接着排",HONEY,TEAL)
		_pair("again","again","再演",ROSE,Color.WHITE)
		if showing_copy:_pair("edit_saved","paper","改一改",Color("#bcead8"),TEAL)
		else:_pair("store","save","收藏",TEAL,Color.WHITE)
		return
	_pair("finish","prev","故事架" if showing_copy else "回去排",HONEY,TEAL)
	var live: bool = screen.mode==Reel.WATCH
	_pair("pause","pause" if live else "play","暂停" if live else "继续",TEAL,Color.WHITE)
	var p := Vector2(640,595)
	label("第 "+str(screen.clip+1)+" 段  /  "+str(story.data.clips.size()),p,27,ink)
	var clip: Dictionary = story.data.clips[screen.clip]
	for j in clip.time:
		var point := Vector2(640+(j-(clip.time-1)*0.5)*42,641)
		var c: Color = ROSE if clip.events[j]!=0 else TEAL
		Pigment.dot(self,point,14.0 if j==screen.beat else 8.0,c if j<=screen.beat else c.lightened(0.56))
