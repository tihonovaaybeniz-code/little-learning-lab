extends RefCounted
## 所有岛屿共用按字记录的邮票和按四字记录的投递进度，旧邮局只在升级时读入。
var g
var areas:Array=[]
var groups:Array=[]
var cards:Array=[]
var glyphs:Dictionary={}
var ids:Dictionary={}
var pictures:Dictionary={}
var frames:Array=[]
var sheet_cache:Dictionary={}
var recently_read:Array[String]=[]
var save_path:="user://voyage-02.json"
var saves_ok:=true
var stamps:Dictionary={}
var sent:Dictionary={}
var stories:Dictionary={}
var visits:Dictionary={}
var schedules:Dictionary={}
var reviews:Dictionary={}
var last:=0
var suggest:=0
var book_page:=0

func setup(game) -> void:
	g=game
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://src/journey.json"))
	areas=data.areas
	cards=data.cards
	groups=data.groups
	frames=JSON.parse_string(FileAccess.get_file_as_string("res://src/illustrations.json"))
	for item in cards:
		item.n=int(item.n)
		item.toy=int(item.toy)
		item.sound=int(item.sound)
		if item.has("alternate"):item.alternate=int(item.alternate)
		ids[item.c]=item.n
	if g.audit:save_path=""
	restore()

func earned(i:int) -> bool:
	if i<0 or i>=cards.size():return false
	return stamps.has(cards[i].c)

func count_all() -> int:
	return stamps.size()

func delivered(k:int) -> bool:
	return sent.has(groups[k].letters)

func story_done(k:int) -> bool:
	return k>=0 and k<groups.size() and stories.has(groups[k].letters)

func mark_story_done(k:int) -> void:
	if k<0 or k>=groups.size():return
	var skey:String=str(groups[k].letters)
	if stories.has(skey):return
	stories[skey]=true
	save()

func total(k:int) -> int:
	var n:=0
	for i in range(k*4,k*4+4):
		if earned(i):n+=1
	return n

func next_in(k:int) -> int:
	for i in range(k*4,k*4+4):
		if not earned(i):return i
	return k*4

func recommend() -> int:
	var k:=last>>2
	if not earned(last) or visits.has(cards[last].c):return last
	if not delivered(k):return next_in(k)
	for step in range(1,groups.size()):
		var j:=posmod(k+step,groups.size())
		if not delivered(j):return next_in(j)
	return last

func get_paths(i:int) -> Array:
	if glyphs.is_empty():
		glyphs=JSON.parse_string(FileAccess.get_file_as_string("res://src/medians.json")).glyphs
	var result:Array=[]
	for points in glyphs[cards[i].c]:
		var path:=PackedVector2Array()
		for point in points:path.append(Vector2(point[0],point[1]))
		result.append(path)
	return result

func picture(name:String) -> Texture2D:
	if not pictures.has(name):
		# 切换三十个主题和一百五十页相册时，限制常驻图示数量。
		if pictures.size()>=32:pictures.erase(pictures.keys()[0])
		pictures[name]=load("res://art/"+name)
	return pictures[name]

func icon(i:int) -> Texture2D:
	return picture("icons/"+str(cards[i].icon)+".png")

func illustration(i:int) -> Texture2D:
	if i<0 or i>=frames.size() or frames[i]==null:return null
	# 单句卡片指向原画中对应的一格。每张整图只解码一次，四张字卡共用同一张纹理。
	var frame:Array=frames[i]
	var name:String=frame[0]
	if not sheet_cache.has(name):
		var bytes:=FileAccess.get_file_as_bytes("res://sheets/"+name+".bin")
		var img:=Image.new()
		if bytes.is_empty() or img.load_webp_from_buffer(bytes)!=OK:
			push_error("绘本图无法读取 "+name)
			frames[i]=null
			return null
		# 贴纸册同时显示两组。最多保留六个画幅，兼容一组混用多份补画。
		if recently_read.size()>=6:sheet_cache.erase(recently_read.pop_front())
		sheet_cache[name]={"atlas":ImageTexture.create_from_image(img),"views":{}}
	elif recently_read[-1]!=name:
		recently_read.erase(name)
	if recently_read.is_empty() or recently_read[-1]!=name:recently_read.append(name)
	var record:Dictionary=sheet_cache[name]
	if not record.views.has(i):
		var part:=AtlasTexture.new()
		part.atlas=record.atlas
		part.region=Rect2(frame[1],frame[2],frame[3],frame[4])
		part.filter_clip=true
		record.views[i]=part
	return record.views[i]

func badge(k:int) -> Texture2D:
	return icon(int(groups[k].badge))

func scenery(z:int) -> Texture2D:
	return picture("postcard%02d.jpg"%(z+1))

func tone(z:int) -> Color:
	return Color(areas[z].color)

func accent(z:int) -> Color:
	return Color(areas[z].accent)

func day() -> int:
	return floori(Time.get_unix_time_from_system()/86400.0)

func schedule(i:int,correct:bool,repeat:bool) -> void:
	var c:String=cards[i].c
	var old:Dictionary=schedules.get(c,{})
	# 刚答错又跟着提示选对，仍应在漂流信里多见一次。当天反复投递同一故事
	# 也不能把已经到期的字往后推，只有独立的混合回想才会延长复习间隔。
	if correct and not repeat and not old.is_empty():return
	var level:=mini(3,int(old.get("step",0))+(1 if repeat else 0)) if correct else 0
	var interval:int=[1,3,7,14][level] if correct else 0
	schedules[c]={"step":level,"due":day()+interval,"again":not correct}

func mixed_letters() -> Array:
	var list:Array=[]
	for i in cards.size():
		if earned(i):list.append(i)
	list.shuffle()
	# 同一天优先最近错过的字，随后取到期的字。复习随时可玩，不用等到第二天。
	list.sort_custom(func(a,b):return priority(a)<priority(b))
	return list.slice(0,4)

func priority(i:int) -> int:
	var info:Dictionary=schedules.get(cards[i].c,{})
	return -1 if info.get("again",false) else int(info.get("due",0))

func _parse(path:String) -> Variant:
	if not FileAccess.file_exists(path):return null
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:return null
	var data=parser.data
	if not data is Dictionary or data.get("format")!=2:return null
	for key in ["stamps","sent","visits","schedules","reviews"]:
		if not data.get(key) is Dictionary:return null
	if not data.get("last") is String or not ids.has(data.last):return null
	if not valid_number(data.get("book"),0,149):return null
	return data

func valid_number(value:Variant,first:int,limit:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value>=first and value<=limit and value==int(value)

# 旧邮局的五个站点依次对应首封信的四张字卡和一次投递。
# 仅导入一次，避免下次启动把已完成的练习重新变成待续。
func _import_postoffice() -> void:
	# 旧版远行在尚未开始时也会把“爸”写成默认位置。已练过的字优先续玩。
	var prefer_post:=stamps.is_empty() and visits.is_empty() and last in [0,4]
	var old=g.state
	for i in 4:
		var c:String=cards[i].c
		if old.earned(i):stamps[c]=true
		var slot:Dictionary=old.slots.get(str(i),{})
		if slot.is_empty() or slot.phase=="prize" or visits.has(c):continue
		# 只有第三站与新玩具都使用三个分段，其他旧机关从该字当前环节开始。
		var pieces:int=int(slot.found) if i==2 and slot.phase=="play" else 0
		visits[c]={"phase":slot.phase,"pieces":pieces,"stroke":int(slot.writing),"extra":false}
	var key:String=groups[0].letters
	if old.earned(4):
		sent[key]=true
	elif total(0)==4 and old.slots.has("4"):
		reviews[key]={"letters":key,"round":int(old.slots["4"].round)}
	if prefer_post and not delivered(0):
		var recent:int=int(old.recent)
		last=recent if recent<4 and visits.has(cards[recent].c) else next_in(0)

func restore() -> void:
	if save_path=="":return
	var data=_parse(save_path)
	if data==null:data=_parse(save_path+".new")
	if data==null:data=_parse(save_path+".bak")
	if data==null:
		_import_postoffice()
		return
	stamps.clear()
	sent.clear()
	stories.clear()
	visits.clear()
	reviews.clear()
	schedules.clear()
	last=int(ids[data.last])
	book_page=int(data.book)
	for c in data.stamps:
		if ids.has(c) and data.stamps[c]==true:stamps[c]=true
	var raw_stories:Variant=data.get("stories",{})
	if raw_stories is Dictionary:
		var sdict:Dictionary=raw_stories
		for k in range(groups.size()):
			var skey:String=str(groups[k].letters)
			if sdict.get(skey)==true:stories[skey]=true
	for c in data.visits:
		var v=data.visits[c]
		if not v is Dictionary or not ids.has(c):continue
		if v.get("phase") not in ["play","read","choose","trace","say"]:continue
		if not valid_number(v.get("pieces"),0,7) or not valid_number(v.get("stroke"),0,64):continue
		if not v.get("extra") is bool:continue
		visits[c]=v
	if not data.get("post_unified",false):
		_import_postoffice()
	for k in groups.size():
		var key:String=groups[k].letters
		if total(k)==4 and data.sent.get(key)==true:sent[key]=true
	for c in data.schedules:
		var entry=data.schedules[c]
		if not entry is Dictionary or not ids.has(c):continue
		if valid_number(entry.get("step"),0,3) and valid_number(entry.get("due"),0,1000000) and entry.get("again") is bool:
			schedules[c]=entry
	for key in data.reviews:
		var r=data.reviews[key]
		if not r is Dictionary or not valid_number(r.get("round"),0,3):continue
		var letters=r.get("letters")
		if not letters is String or letters.length()!=4:continue
		var used:Dictionary={}
		for c in letters:
			if ids.has(c) and earned(ids[c]) and (key=="mixed" or key==groups[ids[c]>>2].letters):used[c]=true
		if used.size()==4:reviews[key]=r

func save() -> void:
	if save_path=="":return
	var out:=FileAccess.open(save_path+".new",FileAccess.WRITE)
	if out==null:
		saves_ok=false
		return
	out.store_string(JSON.stringify({"format":2,"post_unified":true,"stamps":stamps,"sent":sent,"stories":stories,"visits":visits,
		"schedules":schedules,"reviews":reviews,"last":cards[last].c,"book":book_page}))
	out.flush()
	saves_ok=out.get_error()==OK
	out.close()
	if not saves_ok:return
	var path:=ProjectSettings.globalize_path(save_path)
	if _parse(save_path)!=null:
		saves_ok=DirAccess.copy_absolute(path,path+".bak")==OK
		if not saves_ok:return
	saves_ok=DirAccess.rename_absolute(path+".new",path)==OK
	if not saves_ok:push_warning("识字远行无法保存进度")
