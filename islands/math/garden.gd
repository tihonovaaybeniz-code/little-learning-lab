extends RefCounted
## 自由搭建独立于课程进度。一次滑动只算一笔，误触取消可恢复整笔操作前的作品。
const Paper=preload("res://math/paper.gd")
const Storage=preload("res://math/storage.gd")
const Lesson=preload("res://math/content.gd")
const KINDS:=["square","triangle","ball","flower","wing","leaf","mushroom","flake","apple"]
const ORIGIN:=Vector2(61,208)
const COLS:=8
const ROWS:=4
const UNIT:=96
const CELLS:=COLS*ROWS
const SEA:=Color("#28aa94")
const CORAL:=Color("#f46961")
const GOLD:=Color("#ffb63c")
const SKY:=Color("#488fd8")
const MILK:=Color("#fff3cf")
const WHITE:=Color.WHITE
signal blocked(action:String)
var storage:=Storage.new()
var stored:Dictionary={}
var g
var art
var slots:Array=[]
var history:Array=[[],[],[]]
var future:Array=[[],[],[]]
var active:=0
var figure:=0
var hue:=0
var mirror:=false
var dance:=false
var before:Array=[]
var stroke_origin:=Vector2.ZERO
var sliding:=false
var paint_code:=-1
var last:=-1
var path:=""
var rev:=0
var pending:=""
var timer:=0.0
var just:=-1
var pulse:=0.0
var hint_timeout:=0.0
var controls:Array=[]
var saved:=true
var paper
var folder:=""

func setup(view,painter,location:String="user://math") -> void:
	g=view
	art=painter
	for _i in 3:slots.append(_blank())
	DirAccess.make_dir_recursive_absolute(location)
	folder=location
	path=location+"/garden.json"
	_load()
	_checkpoint()
	if storage.read_only:g.hub.note(Storage.NEWER)
	_controls()
	g.hub.prompt(Lesson.CUES.free[0])
	g.hub.say(Lesson.CUES.free[1])
	if _total()==0:hint_timeout=3.4

func _blank() -> Array:
	var empty:=[]
	empty.resize(CELLS)
	empty.fill(-1)
	return empty

func _restore(data:Dictionary,clean:Array) -> void:
	slots=clean
	rev=int(data.rev)
	storage.accept(data)
	var page=data.get("active")
	active=clampi(int(page),0,2) if page is float or page is int else 0

func _load() -> void:
	# 主档、暂存和备份先比完整性，再比版本号。无效积木不能截断为别的图形或覆盖旧作。
	var fallback:Dictionary={}
	var fewest_bad:=CELLS*slots.size()+1
	for data in storage.candidates(path):
		if not data.get("slots") is Array:continue
		if int(data.rev)<=rev or data.slots.size()!=3:continue
		var clean:=[]
		var bad:=0
		for values in data.slots:
			if not values is Array or values.size()!=CELLS:continue
			var grid:=_blank()
			for k in CELLS:
				var v=values[k]
				if (v is float or v is int) and v>=-1 and v<KINDS.size()*6 and v==int(v):
					grid[k]=int(v)
				else:bad+=1
			clean.append(grid)
		if clean.size()!=3:continue
		if bad==0:_restore(data,clean)
		elif bad<fewest_bad or (bad==fewest_bad and int(data.rev)>int(fallback.get("rev",0))):
			fewest_bad=bad
			fallback=data.duplicate()
			fallback.slots=clean
	# 没有完整副本才尽量救回可读格子。恢复底稿和后续编辑分开，打开作品本身不写盘。
	if rev==0 and not fallback.is_empty():_restore(fallback,fallback.slots.duplicate(true))

# 明确放弃只回到最后一次写入时的现场，之前的撤销和重做仍然可用。
func _checkpoint() -> void:
	stored={"grid":slots[active].duplicate(),"undo":history[active].duplicate(true),"redo":future[active].duplicate(true)}

# 换作品和送图纸都先写候选副本。确认落盘之前，活动页、撤销栈和图纸保持原样。
func _write(index:int,grid:Array) -> bool:
	var pages:=slots.duplicate()
	pages[index]=grid
	if not storage.write(path,{"rev":rev+1,"slots":pages,"active":index}):return false
	rev+=1
	saved=true
	_checkpoint()
	return true

func _save() -> void:
	saved=_write(active,slots[active])
	if not saved:g.hub.note(Storage.NEWER if storage.read_only else "空间不足，作品没存好")

func _controls() -> void:
	for i in 3:
		_button("slot"+str(i),Vector2(154+i*190,148),Vector2(174,76),["花园一","花园二","花园三"][i])
	for i in KINDS.size():
		_button("shape"+str(i),Vector2(932+(i%3)*112,180+floori(i/3.0)*95),Vector2(95,90))
	for i in 6:
		_button("color"+str(i),Vector2(932+(i%3)*112,462+floori(i/3.0)*84),Vector2(96,81))
	_button("undo",Vector2(141,655),Vector2(149,76),"撤销")
	_button("redo",Vector2(302,655),Vector2(149,76),"重做")
	_button("mirror",Vector2(495,655),Vector2(208,76),"对称搭")
	_button("dance",Vector2(717,655),Vector2(209,76),"动起来")
	_button("paper",Vector2(732,148),Vector2(200,76),"搭花样")
	_button("clear",Vector2(1118,635),Vector2(163,74),"清空")

func _button(key:String,p:Vector2,size:Vector2,text:String="") -> void:
	controls.append({"id":key,"at":p,"rect":Rect2(p-size*.5,size),"title":text})

func _control(p:Vector2) -> String:
	for c in controls:
		if c.rect.has_point(p):return c.id
	return ""

func cell_at(k:int) -> Vector2:
	return ORIGIN+Vector2(k%COLS+.5,floori(k/float(COLS))+.5)*UNIT

func index_at(p:Vector2) -> int:
	var delta:=p-ORIGIN
	var col:=floori(delta.x/UNIT)
	var row:=floori(delta.y/UNIT)
	if col<0 or row<0 or col>=COLS or row>=ROWS:return -1
	return row*COLS+col

func opposite(i:int) -> int:
	return i-i%COLS+COLS-1-i%COLS

func _total() -> int:
	return CELLS-slots[active].count(-1)

func _commit(old:Array) -> void:
	if old==slots[active]:return
	_remember(old)
	_save()

func _remember(old:Array) -> void:
	history[active].append(old.duplicate())
	if history[active].size()>32:history[active].pop_front()
	future[active].clear()

func back() -> bool:
	if paper==null:return false
	paper.cancel()
	_request("back")
	return true

func _request(action:String) -> void:
	if try_preserve(action):finish_return(action)
	else:blocked.emit(action)

func try_preserve(action:String="") -> bool:
	if paper!=null and not paper.try_preserve(action):return false
	if storage.read_only:return true
	if action.begins_with("slot"):
		var index:=int(action.substr(4))
		return _write(index,slots[index])
	if action.begins_with("gift/"):
		return _write(int(action.get_slice("/",1)),paper.book.card().grid)
	return saved or _write(active,slots[active])

func finish_return(action:String,discard:bool=false) -> void:
	if discard and not saved and not storage.read_only:
		slots[active]=stored.grid.duplicate()
		history[active]=stored.undo.duplicate(true)
		future[active]=stored.redo.duplicate(true)
		saved=true
	if action.begins_with("slot"):
		active=int(action.substr(4))
		_checkpoint()
		just=-1
	elif action=="paper":
		paper=Paper.new()
		paper.setup(g,art,KINDS,folder)
	elif action=="back" or (discard and action.begins_with("gift/")):
		paper=null
		timer=0
		g.hub.prompt(Lesson.CUES.free[0])
		g.hub.say(Lesson.CUES.free[1])
	elif action.begins_with("gift/"):_receive(int(action.get_slice("/",1)))
	elif paper!=null:paper.finish_return(action,discard)

# 图纸单独保存。只有孩子明确送出、且花园有空位，才把完成品复制到空位。
func _gift() -> void:
	if paper==null or not paper.book.complete():return
	if storage.read_only:
		g.hub.note(Storage.NEWER)
		return
	# 撤销到空白的花园仍有孩子能重做的作品。送图会开始新的一笔，先跳过这些页。
	var to:=-1
	for i in slots.size():
		if slots[i].count(-1)!=CELLS or not future[i].is_empty():continue
		if to<0 or i==active:to=i
	if to<0:
		paper.no_room()
		return
	_request("gift/"+str(to))

func _receive(to:int) -> void:
	var old:Array=slots[to]
	active=to
	slots[to]=paper.book.card().grid.duplicate()
	_remember(old)
	_checkpoint()
	paper=null
	dance=false
	mirror=false
	just=-1
	g.hub.prompt(Lesson.CUES.free[0])
	g.hub.say(Lesson.CUES.paper_saved[1])
	g.hub.spark(Vector2(444,380),GOLD)
	g.hub.cheer()

func _apply(i:int) -> void:
	if i<0 or last==i:return
	if slots[active][i]==paint_code and (not mirror or slots[active][opposite(i)]==paint_code):
		last=i
		return
	slots[active][i]=paint_code
	if mirror:slots[active][opposite(i)]=paint_code
	just=i
	pulse=.21
	# 连续划过数格也只在第一块落下时发声。
	if not sliding:g.hub.fx("block" if paint_code>=0 else "tidy")
	last=i

func _stamp_line(k:int,p:Vector2) -> void:
	if last==k:return
	# 滑出后重新落回格子，沿用本笔的积木和撤销记录，不跨空白处补画或擦除。
	if k<0:
		last=-1
		return
	if not sliding and p.distance_to(stroke_origin)<18:
		# 轻晃回原格后从那里续画，不把下一次快速移动当成另一段的起点。
		if k==index_at(stroke_origin):last=k
		return
	sliding=true
	if last<0:
		_apply(k)
		return
	var a:=cell_at(last)
	var b:=cell_at(k)
	var steps:=maxi(1,ceili(a.distance_to(b)/(UNIT*.48)))
	for j in range(1,steps+1):
		_apply(index_at(a.lerp(b,j/float(steps))))

func _dismiss_clear() -> void:
	if timer<=0:return
	timer=0
	g.hub.prompt(Lesson.CUES.free[0])

func cancel() -> void:
	_dismiss_clear()
	if paper!=null:paper.cancel()
	if not before.is_empty():slots[active]=before
	before=[]
	last=-1
	paint_code=-1
	pending=""

func touch(kind:String,p:Vector2) -> void:
	if paper!=null:
		var action:String=paper.touch(kind,p)
		if action=="back":back()
		elif action=="gift":_gift()
		elif action!="":_request(action)
		return
	if kind=="cancel":
		cancel()
		return
	var k:=index_at(p)
	if kind=="down":
		pending=_control(p)
		if pending!="clear":_dismiss_clear()
		last=-1
		hint_timeout=0
		if k>=0:
			stroke_origin=p
			sliding=false
			before=slots[active].duplicate()
			paint_code=-1 if slots[active][k]>=0 else figure*6+hue
			_apply(k)
		return
	if pending=="clear" and _control(p)!=pending:
		cancel()
		return
	if kind=="move":
		if not before.is_empty():_stamp_line(k,p)
		return
	if kind!="up":return
	if not before.is_empty():
		_stamp_line(k,p)
		_commit(before)
		before=[]
		last=-1
		return
	if pending!="" and pending==_control(p):_activate(pending)
	pending=""

func _activate(id:String) -> void:
	if id=="paper" or id.begins_with("slot"):g.hub.fx("page")
	elif id=="clear" and timer>0:g.hub.fx("tidy")
	else:g.hub.fx("tap")
	if id.begins_with("slot"):
		if int(id.substr(4))!=active:_request(id)
	elif id.begins_with("shape"):figure=int(id.substr(5))
	elif id.begins_with("color"):hue=int(id.substr(5))
	elif id=="undo" and not history[active].is_empty():
		future[active].append(slots[active].duplicate())
		slots[active]=history[active].pop_back()
		_save()
	elif id=="redo" and not future[active].is_empty():
		history[active].append(slots[active].duplicate())
		slots[active]=future[active].pop_back()
		_save()
	elif id=="paper":_request(id)
	elif id=="mirror":
		mirror=not mirror
		g.hub.note("两边一起搭" if mirror else "一次搭一块")
	elif id=="dance":
		dance=not dance
		if dance:g.hub.cheer()
	elif id=="clear" and _total()>0:
		if timer>0:
			var old:Array=slots[active]
			slots[active]=_blank()
			_commit(old)
			_dismiss_clear()
		else:
			timer=3.3
			g.hub.prompt("再点一次确认清空")
			g.hub.say(Lesson.CUES.paper_repeat[1])

func tick(dt:float) -> void:
	if paper!=null:
		paper.tick(dt)
		return
	pulse=maxf(0.0,pulse-dt)
	if timer>0 and timer<=dt:_dismiss_clear()
	elif timer>0:timer-=dt
	hint_timeout=maxf(0.0,hint_timeout-dt)

func hint() -> void:
	if paper!=null:
		paper.hint()
		return
	_dismiss_clear()
	g.hub.say(Lesson.CUES.free[1])
	hint_timeout=3.4

# 自由创作时苹果也采用孩子所选的颜色。成对叶片在中线两侧朝相反方向。
func _token(kind:int,at:Vector2,size:float,color:int,angle:float=0.0,right:bool=false) -> void:
	if KINDS[kind]=="apple":
		art.begin(at,size,angle)
		art.apple(art.color(color))
		art.end()
	elif KINDS[kind]=="leaf" and right:
		art.begin(at,size,angle)
		art.leaf(Vector2.ZERO,46,.66,art.color(color))
		art.end()
	else:art.sprite(KINDS[kind],at,size,color,0,angle)

func draw() -> void:
	if paper!=null:
		paper.draw()
		return
	var board:Rect2=Rect2(ORIGIN-Vector2(7,7),Vector2(COLS*UNIT+14,ROWS*UNIT+14))
	g.plate(board,Color("#dba364"),32,8,Color("#ffe6b9"),5)
	g.plate(Rect2(865,109,358,585),MILK,42,8,WHITE,4)
	var first_empty:int=slots[active].find(-1)
	var left:=0
	var right:=0
	for k in CELLS:
		var p:=cell_at(k)
		var fill:=Color("#ffefd4") if (k%2+floori(k/float(COLS)))%2==0 else Color("#fff6df")
		g.plate(Rect2(p-Vector2.ONE*46,Vector2.ONE*92),fill,15,0,Color("#ffe3af"),1)
		var v:int=slots[active][k]
		if v<0:
			if k==first_empty and hint_timeout>0:
				art.circle(p,36+sin(art.time*5)*3,Color("#ffde83"))
				_token(figure,p,60,hue)
				art.line(p+Vector2(0,10),p+Vector2(12,34),WHITE,10)
			continue
		if k%COLS<4:left+=1
		else:right+=1
		var angle:=0.0
		var mag:=1.0
		if dance and art.motion:
			var phase:float=art.time*4.2-k*.48
			p.y-=maxf(0.0,sin(phase))*12
			angle=sin(phase)*.19
			mag+=.055*cos(phase)
		if pulse>0 and (k==just or (mirror and opposite(k)==just)) and art.motion:
			mag+=sin(PI*pulse/.21)*.11
		art.shadow(cell_at(k)+Vector2(0,35),68,7)
		_token(floori(v/6.0),p,80*mag,v%6,angle,k%COLS>=4 and slots[active][opposite(k)]==v)
	if mirror:
		art.line(Vector2(445,211),Vector2(445,590),Color("#338ab6"),5)
		for i in 14:art.circle(Vector2(445,217+i*28),3,WHITE)
	var title:="%d+%d=%d" % [left,right,left+right] if mirror else "%d 块" % [left+right]
	g.label(title,Vector2(951,634),32,Color("#76482d"),152)
	for c in controls:
		var id:String=c.id
		var p:Vector2=c.at
		if id.begins_with("shape"):
			var i:=int(id.substr(5))
			g.plate(c.rect.grow(-4),Color("#fff0bc") if figure==i else WHITE,23,4,GOLD if figure==i else Color("#f3ddb4"),5 if figure==i else 2)
			_token(i,p,74,hue)
		elif id.begins_with("color"):
			var i:=int(id.substr(5))
			art.bead(p,34,art.color(i))
			if i==hue:
				art.line(p-Vector2(13,0),p+Vector2(-2,11),WHITE,7)
				art.line(p+Vector2(-2,11),p+Vector2(15,-10),WHITE,7)
		else:
			var fill:=SKY
			var text:String=c.title
			if id.begins_with("slot"):fill=SEA if int(id.substr(4))==active else Color("#ad8b69")
			if id=="undo" and history[active].is_empty():fill=Color("#baa589")
			if id=="redo" and future[active].is_empty():fill=Color("#baa589")
			if id=="mirror":
				fill=SEA if mirror else Color("#aa7dc0")
				if mirror:text="对称已开"
			if id=="dance":
				fill=CORAL
				if dance:text="停下来"
			if id in ["undo","redo"]:
				g.pill(c.rect,"",fill,32)
				art.return_arrow(p-Vector2(43,0),id=="undo")
				g.label(text,p+Vector2(17,-2),32,WHITE,84)
				continue
			if id=="paper":
				g.plate(c.rect,CORAL,33,6)
				g.plate(Rect2(p-Vector2(84,24),Vector2(49,48)),MILK,9,2,GOLD,2)
				art.sprite("flower",p-Vector2(59,0),46,0)
				g.label(text,p+Vector2(24,-2),34,WHITE,121)
				continue
			if id=="clear":
				fill=CORAL if timer>0 else Color("#9a705d")
				if timer>0:text="再点清空"
			g.pill(c.rect,text,fill,32)
