extends "res://english/progress_file.gd"
## 只保存接触过的词、是否借助过提示及练习顺序。按练习间隔复现，不使用日期、个人信息或连续打卡。
const Lex:=preload("res://english/lexicon.gd")
const Sounds:=preload("res://english/sounds.gd")
const Dialogue:=preload("res://english/dialogue.gd")
const Town:=preload("res://english/conversations.gd")
var turns:=0
var marks:={}
var bookmarks:={}
var bilingual:=false
var spelling:=false
var pairs:={}
var last_pair:=0
var plays:={}

func _init() -> void:
	filename="user://english/listening.json"

func _valid(data:Dictionary) -> bool:
	# 初版听词记录没有版本号，保留原来的读档入口。
	var version=data.get("version",VERSION)
	if typeof(version) not in [TYPE_INT,TYPE_FLOAT] or version!=VERSION:return false
	return data.get("marks") is Dictionary and typeof(data.get("turns")) in [TYPE_INT,TYPE_FLOAT]

func _record() -> Dictionary:
	return {"version":VERSION,"turns":turns,"marks":marks,"books":bookmarks,"bilingual":bilingual,
		"spelling":spelling,"pairs":pairs,"last_pair":last_pair,"plays":plays}

func _restore(raw:Dictionary) -> void:
	# 放弃本次更改后仍能在电台继续玩，需要同时撤回未写入的词、书签、剧情和偏好。
	marks.clear()
	bookmarks.clear()
	pairs.clear()
	plays.clear()
	turns=clampi(int(raw.get("turns",0)),0,10000000)
	bilingual=raw.get("bilingual") is bool and raw.bilingual
	spelling=raw.get("spelling") is bool and raw.spelling
	last_pair=clampi(int(raw.last_pair),0,25) if typeof(raw.get("last_pair")) in [TYPE_INT,TYPE_FLOAT] else 0
	if raw.get("pairs") is Dictionary:
		for letter in Lex.ABC:
			if raw.pairs.get(letter) is bool and raw.pairs[letter]:pairs[letter]=true
	if raw.get("plays") is Dictionary:
		# 保留可完整重演的场次，跳过版本变化或存档损坏留下的断路。
		var story:=Dialogue.new()
		for i in Town.SCENES.size():
			var key:String=Town.SCENES[i][0]
			var choices=raw.plays.get(key)
			if choices is Array and choices.size()<=8 and story.restore(i,choices) and story.complete():
				plays[key]=story.route.duplicate()
	if raw.get("books") is Dictionary:
		for title in raw.books:
			if typeof(raw.books[title]) in [TYPE_FLOAT,TYPE_INT]:
				bookmarks[title]=clampi(int(raw.books[title]),0,5)
	for key in raw.get("marks",{}):
		if not Lex.WORDS.has(key) and not Sounds.EXTRA.has(key) and not (key.length()==1 and Lex.ABC.contains(key)):
			continue
		var item=raw.marks[key]
		if typeof(item)!=TYPE_ARRAY or item.size()!=2:
			continue
		if typeof(item[0]) not in [TYPE_INT,TYPE_FLOAT] or typeof(item[1]) not in [TYPE_INT,TYPE_FLOAT]:
			continue
		marks[key]=[clampi(int(item[0]),0,5),clampi(int(item[1]),0,turns)]

func remember(key:String,assisted:bool,explore:bool) -> void:
	turns+=1
	var level:=int(marks.get(key,[0,0])[0])
	# 看示范或沿着亮点学描时仅视为见过。猜过、求助过的词需要更快重现。
	if not explore:
		level=maxi(0,level-1) if assisted else mini(5,level+1)
	marks[key]=[level,turns]
	dirty=true

func rank(key:String) -> int:
	var row:Array=marks[key]
	var gap:int=[0,5,12,30,65,140][int(row[0])]
	return turns-int(row[1])-gap

func practice() -> Array:
	var order:=marks.keys()
	order.sort_custom(func(a,b):return rank(a)>rank(b))
	return order.slice(0,6)

func bookmark(book:String,page:int) -> void:
	if bookmarks.get(book,-1)==page:return
	bookmarks[book]=page
	dirty=true
	save()
