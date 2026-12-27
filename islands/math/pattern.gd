extends RefCounted
## 每张图纸都有自己的作品、撤销和重做。搭楼只限定高度，允许孩子为每一层自由配色。
const Storage=preload("res://math/storage.gd")
const Relay=preload("res://math/relay.gd")
const SKILL_WORLDS:=["trail","mirror","build"]
const SKILL_NAMES:=["蝴蝶花径","雪花剧场","积木工地"]
const COLS:=8
const ROWS:=4
const CELLS:=COLS*ROWS
const PER_GROUP:=6
const GROUPS:=3
const ANY:=99
const CHAINS:=[
	["01","10","23","32"],
	["12","34","50","02"],
	["001","112","223","334"],
	["012","123","234","345"],
	["0011","2233","4455","2200"],
	["0102","3134","5251","4140"],
]
# 竖镜用左侧四列，横镜用上侧两行。点号留下空地，透出花样的外轮廓。
const MIRRORS:=[
	["..00",".012","..12","...2"],
	[".00.","0110","2112",".22."],
	[".2.2","0000",".01.",".11."],
	[".001100.","..2332.."],
	[".0.12.0.","01233210"],
	["0.1201.0","12233112"],
]
const TOWERS:=[
	[1,1,2,2,3,3,4,4],
	[4,3,2,1,1,2,3,4],
	[1,2,3,4,4,3,2,1],
	[2,3,2,1,4,3,2,1],
	[3,1,3,1,3,1,3,1],
	[4,2,4,2,2,4,2,4],
]
# 编码与积木花园相同，每种积木六种颜色。镜面选择本身没有方向的图形。
const PALETTES:=[[18,25,33,8,13,4],[0,13,44,3,16,47],[0,1,2,3,4,5]]
const CUES:=["paper_chain","paper_mirror","paper_tower"]
var cards:Array=[]
var index:=0
var last:=[0,0,0]
var saved:=true
var storage:=Storage.new()
var stored:Dictionary={}
var path:=""
var rev:=0

func _init() -> void:
	for group in GROUPS:
		for stage in PER_GROUP:cards.append(_design(group,stage))

func card() -> Dictionary:return cards[index]
func code(pick:int) -> int:return PALETTES[card().group][pick]
func tile(i:int) -> int:return card().grid[i]
func open_cell(i:int) -> bool:return i>=0 and i<CELLS and card().goal[i]>=0
func same(i:int) -> bool:
	if not open_cell(i):return false
	return tile(i)>=0 if card().goal[i]==ANY else tile(i)==card().goal[i]

func _empty() -> Array:
	var a:=[]
	a.resize(CELLS)
	a.fill(-1)
	return a

func _design(group:int,stage:int) -> Dictionary:
	var palette:Array=PALETTES[group]
	var goal:=_empty()
	var clues:=_empty()
	var horizontal:=false
	match group:
		0:
			for row in ROWS:
				var pattern:String=CHAINS[stage][row]
				for x in COLS:
					var i:=row*COLS+x
					var target:int=palette[int(pattern[x%pattern.length()])]
					var blank:=x>=4
					if stage==1:blank=x in [3,5,7]
					elif stage in [2,3]:blank=x>=6
					elif stage==4:blank=x in [4,5,6,7]
					elif stage==5:blank=x in [1,4,6]
					if blank:goal[i]=target
					else:clues[i]=target
		1:
			var plan:Array=MIRRORS[stage]
			horizontal=plan.size()==2
			for row in plan.size():
				var symbols:String=plan[row]
				for x in symbols.length():
					if symbols[x]==".":continue
					var i:=row*COLS+x
					var opposite:=(ROWS-1-row)*COLS+x if horizontal else row*COLS+(COLS-1-x)
					clues[i]=palette[int(symbols[x])]
					goal[opposite]=clues[i]
		2:
			for x in COLS:
				for y in int(TOWERS[stage][x]):goal[(ROWS-1-y)*COLS+x]=ANY
	return {"group":group,"stage":stage,"horizontal":horizontal,"clues":clues,
		"goal":goal,"total":CELLS-goal.count(-1),"grid":clues.duplicate(),"undo":[],"redo":[]}

func count() -> int:
	var n:=0
	for i in CELLS:
		if same(i):n+=1
	return n

func complete() -> bool:return count()==card().total

func next_target(selected:int) -> Array:
	var c:=card()
	if c.group==2:
		for x in COLS:
			var k:=next_high(x)
			if k>=0:return [selected,k]
	else:
		# 先纠正已放错的格子，随后从左往右示范一处空位。
		for wrong in [true,false]:
			for i in CELLS:
				if not open_cell(i) or same(i) or (tile(i)>=0)!=wrong:continue
				return [PALETTES[c.group].find(c.goal[i]),i]
	return []

func next_high(col:int) -> int:
	for row in range(ROWS-1,-1,-1):
		var k:=row*COLS+col
		if open_cell(k) and tile(k)==-1:return k
	return -1

func put(i:int,pick:int,erase:bool=false) -> int:
	if i<0 or i>=CELLS or pick<0 or pick>=6:return -1
	var c:=card()
	var value:=code(pick)
	if c.group==2:
		var dest:=next_high(i%COLS)
		if dest>=0:i=dest
	elif erase:value=-1
	if not open_cell(i) or tile(i)==value:return -1
	c.grid[i]=value
	return i

func commit(old:Array) -> bool:
	var c:=card()
	if c.grid==old:return false
	c.undo.append(old)
	if c.undo.size()>32:c.undo.pop_front()
	c.redo.clear()
	save()
	return true

func reset() -> void:
	var old:Array=card().grid
	card().grid=card().clues.duplicate()
	commit(old)

func step(redo:bool) -> bool:
	var c:=card()
	var source:Array=c.redo if redo else c.undo
	var target:Array=c.undo if redo else c.redo
	if source.is_empty():return false
	target.append(c.grid)
	c.grid=source.pop_back()
	save()
	return true

func target(group:int,delta:int=0) -> int:
	return group*PER_GROUP+posmod(last[group]+delta,PER_GROUP)

func _checkpoint() -> void:
	var c:=card()
	stored={"grid":c.grid.duplicate(),"undo":c.undo.duplicate(true),"redo":c.redo.duplicate(true)}

func visit(next:int,discard:bool) -> void:
	if discard and not saved and not storage.read_only:
		card().grid=stored.grid.duplicate()
		card().undo=stored.undo.duplicate(true)
		card().redo=stored.redo.duplicate(true)
		saved=true
	index=next
	last[card().group]=card().stage
	_checkpoint()

func save(next:int=-1) -> bool:
	if path=="":return true
	var pages:=[]
	for c in cards:pages.append(c.grid)
	var dest:=index if next<0 else next
	var nav:=last.duplicate()
	nav[cards[dest].group]=cards[dest].stage
	if not storage.write(path,{"rev":rev+1,"index":dest,"last":nav,"pages":pages}):
		# 仅仅尝试翻页失败，不会让本来已保存的作品变成未保存状态。
		if next<0:saved=false
		return false
	saved=true
	rev+=1
	_checkpoint()
	return true

# 校验积木、固定样例和楼层连续性。整份记录有效才替换，避免混入损坏的图纸。
func _restore_pages(data:Dictionary) -> Array:
	if not data.get("pages") is Array or data.pages.size()!=cards.size():return []
	var out:=[]
	for n in cards.size():
		var source=data.pages[n]
		if not source is Array or source.size()!=CELLS:return []
		var c:Dictionary=cards[n]
		var grid:=[]
		for i in CELLS:
			var v=source[i]
			if not (v is float or v is int) or int(v)!=v:return []
			var value:=int(v)
			if c.goal[i]<0:
				if value!=c.clues[i]:return []
			elif value!=-1 and not value in PALETTES[c.group]:return []
			if c.group==2 and i>=COLS and value<0 and grid[i-COLS]>=0:return []
			grid.append(value)
		out.append(grid)
	return out

func open(location:String) -> void:
	DirAccess.make_dir_recursive_absolute(location)
	path=location+"/patterns.json"
	for data in storage.candidates(path):
		if int(data.rev)<=rev:continue
		var out:=_restore_pages(data)
		if out.is_empty():continue
		for k in cards.size():cards[k].grid=out[k]
		rev=int(data.rev)
		storage.accept(data)
		if data.get("index") is int or data.get("index") is float:index=clampi(int(data.index),0,cards.size()-1)
		if data.get("last") is Array and data.last.size()==GROUPS:
			for k in GROUPS:
				if data.last[k] is int or data.last[k] is float:last[k]=clampi(int(data.last[k]),0,PER_GROUP-1)
		last[card().group]=card().stage
	_checkpoint()

# 只读查询主课规律/对称/搭建三座概念岛在当前旅伴下的通关情况，不改动 patterns.json 存档。
func skill_status(hub=null) -> Array:
	var folder:String=path.get_base_dir() if not path.is_empty() else ""
	var out:Array=[]
	for group in GROUPS:
		var wid:String=SKILL_WORLDS[group]
		var info:Dictionary=Relay.world_mastery(wid,hub,folder)
		info.group=group
		info.title=SKILL_NAMES[group]
		out.append(info)
	return out

func current_skill(hub=null) -> Dictionary:
	var group:int=clampi(int(card().group),0,GROUPS-1)
	var all:=skill_status(hub)
	var info:Dictionary=all[group].duplicate(true)
	info.visible=bool(info.mastered)
	info.all=all
	return info
