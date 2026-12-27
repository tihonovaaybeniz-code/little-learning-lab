extends RefCounted

## 只存手势，不信任存档里的完成标记。每次落笔都先生成草稿，抬手才一次性加入画面。
## 画面与触点用同一组整数坐标，JSON 往返和撤销重算不会改变命中结果。
const AREA := Rect2(262,193,831,289)
const MAX_STROKES := 192
const MAX_POINTS := 4096
const MAX_PER_STROKE := 112
const MAX_STAMPS := 480
const MAX_DABS := 30

var sheet
var history := []
var pictures := []
var progress := []
var painted := []
var tool := 0
var used := 0
var stamp_count := 0
var anchor := 0

func init(scene, saved: Dictionary) -> void:
	sheet=scene
	clear()
	if saved.is_empty() or not _valid(saved):return
	# 坏档舍弃整幕，不把前几笔和下一次状态拼在一起。
	for row in saved.lines:
		var line := []
		for n in row:line.append(int(n))
		if not commit(line):
			clear()
			return
	tool=int(saved.tool)

func clear() -> void:
	history.clear()
	pictures.clear()
	progress.clear()
	painted.clear()
	for _g in sheet.goals:
		progress.append(0)
		painted.append([])
	tool=0
	used=0
	anchor=0
	stamp_count=0

func _number(n: Variant, low: int, high: int) -> bool:
	if not (n is int or n is float):return false
	return is_finite(n) and n>=low and n<=high and n==int(n)

func _valid(saved: Dictionary) -> bool:
	if not _number(saved.get("v"),1,1) or not saved.get("page") is String or saved.page!=sheet.id:return false
	if not _number(saved.get("tool"),0,7) or not saved.get("lines") is Array:return false
	if saved.lines.size()>MAX_STROKES:return false
	var points := 0
	for row in saved.lines:
		if not row is Array or row.size()<2 or row.size()>MAX_PER_STROKE+1:return false
		points+=row.size()-1
		if points>MAX_POINTS or not _number(row[0],0,7):return false
		var previous := -1
		for i in range(1,row.size()):
			if not _number(row[i],1,600000) or int(row[i])==previous:return false
			previous=int(row[i])
			var p := unpack(previous)
			if p.x<AREA.position.x or p.x>AREA.end.x or p.y<AREA.position.y or p.y>AREA.end.y:return false
	return true

func record() -> Dictionary:
	if history.is_empty() and tool==0:return {}
	return {"v":1,"page":sheet.id,"tool":tool,"lines":history.duplicate(true)}

static func pack(p: Vector2) -> int:
	var q := p.clamp(AREA.position,AREA.end).round()
	return int(q.x)*512+int(q.y)

static func unpack(key: int) -> Vector2:
	return Vector2(key/512,key%512)

func full() -> bool:
	return history.size()>=MAX_STROKES or used>=MAX_POINTS or stamp_count>=MAX_STAMPS

func extend(line: Array, p: Vector2) -> void:
	var key := pack(p)
	if line.size()>1 and unpack(key).distance_squared_to(unpack(line[-1]))<9:return
	var cap := mini(MAX_PER_STROKE,MAX_POINTS-used)
	if cap<=0:return
	if line.size()>cap:
		# 一笔很长时先压缩前段，让笔尖跟得上手，不截掉孩子画的结尾。
		if cap<3:
			if cap==1 or key!=line[1]:line[-1]=key
			return
		var tail := 2
		for i in range(3,line.size(),2):
			if line[i]!=line[tail-1]:
				line[tail]=line[i]
				tail+=1
		line.resize(tail)
	if line[-1]!=key:line.append(key)

func is_done() -> bool:
	var count := 0
	for i in progress.size():
		if progress[i]>=sheet.goals[i].count:count+=1
	return count>=sheet.need

func next_goal() -> int:
	for i in progress.size():
		if progress[i]<sheet.goals[i].count:return i
	return -1

func unpainted(i: int) -> PackedVector2Array:
	# 点彩不分先后。收起离这一笔最近的邀请光圈，避免下一次提示压在画好的露珠上。
	var remaining: PackedVector2Array=sheet.goals[i].guide.duplicate()
	for point in painted[i]:
		if remaining.is_empty():break
		var at := 0
		for j in range(1,remaining.size()):
			if remaining[j].distance_squared_to(point)<remaining[at].distance_squared_to(point):at=j
		remaining.remove_at(at)
	return remaining

func can_undo() -> bool:
	# 初次完成的故事由主控的“重玩本页”重开。继续添的装饰可以单独拿掉。
	return history.size()>anchor

func undo() -> bool:
	if not can_undo():return false
	var lines := history.slice(0,-1)
	var current := tool
	clear()
	for row in lines:commit(row)
	tool=current
	return true

func commit(line: Array) -> bool:
	if full() or line.size()<2 or used+line.size()-1>MAX_POINTS:return false
	var picture := render(line,true)
	if picture.strokes.is_empty() and picture.marks.is_empty():return false
	used+=line.size()-1
	stamp_count+=picture.marks.size()
	history.append(line.duplicate())
	pictures.append(picture)
	for hit in picture.hits:
		var index: int=hit[0]
		progress[index]+=1
		painted[index].append(hit[1])
	if anchor==0 and is_done():anchor=history.size()
	return true

# 等距采样的总量受限。即便损坏的草稿反复横跨整本书，也不会制造无界数量的印章。
static func sample(raw: PackedVector2Array, gap: float, limit: int) -> PackedVector2Array:
	var result := PackedVector2Array([raw[0]])
	var total := 0.0
	for i in range(1,raw.size()):total+=raw[i-1].distance_to(raw[i])
	if total<.01:return result
	var slots := clampi(roundi(total/gap),1,limit-1)
	var cursor := 0.0
	for i in range(1,raw.size()):
		var a := raw[i-1]
		var b := raw[i]
		var d := a.distance_to(b)
		while result.size()<slots and cursor+d>=total*result.size()/slots:
			var f := (total*result.size()/slots-cursor)/maxf(.01,d)
			result.append(a.lerp(b,f))
		cursor+=d
	result.append(raw[-1])
	return result

func render(line: Array, release: bool) -> Dictionary:
	var out := {"strokes":[],"marks":[],"hits":[]}
	var raw := PackedVector2Array()
	var precise: bool=int(line[0])>=4
	var pick: int=int(line[0])%4
	var tap := true
	for i in range(1,line.size()):
		raw.append(unpack(line[i]))
		if raw[0].distance_squared_to(raw[-1])>=144:tap=false
	if raw.is_empty():return out
	var p := raw[0]
	var nearest: int=sheet.closest(p)
	if tap and release and sheet.rule in ["lines","road"] and nearest>=0 and progress[nearest]>0 and not is_done():
		var filled := []
		for i in progress.size():
			if progress[i]>0:filled.append(i)
		var other: int=sheet.closest(p,filled)
		if other>=0:nearest=other
	if precise:
		_stroke(out,raw,pick,"pen",10.0)
		if release:_evaluate(out,raw)
	elif sheet.rule=="sockets":
		_install(out,raw,pick)
	elif sheet.rule=="dots":
		var dabs := PackedVector2Array([p]) if tap or sheet.stamp=="beat" else sample(raw,sheet.space,MAX_DABS)
		for q in dabs:
			var slot: int=sheet.closest(q)
			if _mark(out,q,pick,slot) and slot>=0:_hit(out,slot,q)
	elif release and tap and sheet.rule=="free":
		if _mark(out,p,pick,nearest) and nearest>=0:_hit(out,nearest,p)
	elif release and tap and nearest>=0:
		# 只有主动轻点才盖上示例线。只要动笔，存下的就是孩子自己的原线。
		var guide: PackedVector2Array=sheet.goals[nearest].guide
		_stroke(out,guide,pick,sheet.pen,sheet.thickness)
		_hit(out,nearest,p)
	else:
		_stroke(out,raw,pick,sheet.pen,sheet.thickness)
		if release:_evaluate(out,raw)
	return out

func _install(out: Dictionary, raw: PackedVector2Array, pick: int) -> void:
	var touched := []
	for p in sample(raw,20,128):
		var i: int=sheet.closest(p)
		if i<0 or i in touched:continue
		touched.append(i)
		var center: Vector2=sheet.target(i)
		if _mark(out,center,pick,i):_hit(out,i,center)
	if touched.is_empty():
		for p in sample(raw,maxf(56,sheet.stamp_size*2.2),MAX_DABS):
			_mark(out,p,pick,-1)

func _evaluate(out: Dictionary, raw: PackedVector2Array) -> void:
	if sheet.rule=="dots":
		var dots := sample(raw,sheet.space,MAX_DABS)
		if sheet.stamp=="beat":dots.resize(1)
		for p in dots:
			var i: int=sheet.closest(p)
			if i>=0:_hit(out,i,p)
		return
	var seen := {}
	for p in sample(raw,11,192):
		var i: int=sheet.closest(p)
		if i<0:continue
		if not seen.has(i):
			seen[i]=p
			_hit(out,i,p)
		elif sheet.rule=="free" and seen[i].distance_squared_to(p)>=625:
			_hit(out,i,p)

func _hit(out: Dictionary, i: int, p: Vector2) -> void:
	var q: Vector2=sheet.logical_point(p)
	var n: int=progress[i]
	var apart := 18.0 if sheet.rule=="free" else 16.0
	if sheet.stamp!="beat":
		for prev in painted[i]:
			if prev.distance_squared_to(q)<apart*apart:return
	for entry in out.hits:
		if entry[0]!=i:continue
		n+=1
		if entry[1].distance_squared_to(q)<apart*apart:return
	if n<sheet.goals[i].count:out.hits.append([i,q])

func _mark(out: Dictionary, p: Vector2, pick: int, slot: int) -> bool:
	var symbol: String=sheet.stamp
	if symbol=="border":symbol="flower" if slot%2==0 else "bead"
	var reflected: bool=sheet.axis>0 and sheet.mirror_area.has_point(p)
	var copies := 2 if reflected else 1
	if stamp_count+out.marks.size()+copies>MAX_STAMPS:return false
	var r: float=sheet.stamp_size
	var q := p
	# 自由点彩靠纸边时缩小印章。固定插槽的边距由场景几何核验。
	if slot<0 or sheet.rule!="sockets":
		r=minf(r,minf(minf(q.x-235,1118-q.x),minf(q.y-169,506-q.y))*.93)
	if symbol in ["leaf","paw","snow","bloom"]:
		var angle := sin(p.x*.41+p.y*.17)*.42
		out.marks.append([symbol,q,r,pick,angle])
	else:out.marks.append([symbol,q,r,pick,0.0])
	if reflected:out.marks.append([symbol,sheet.twin(q),r,pick,-out.marks[-1][4]])
	return true

func _stroke(out: Dictionary, path: PackedVector2Array, pick: int, style: String, w: float) -> void:
	var color: Color=sheet.palette[pick]
	var source := {"points":path,"color":color,"tool":style,"width":w,"mirror":false}
	out.strokes.append(source)
	if sheet.axis==0:return
	var other := PackedVector2Array()
	for p in path:
		if sheet.mirror_area.has_point(p):
			other.append(sheet.twin(p))
		elif not other.is_empty():
			_mirror_stroke(out,source,other)
			other=PackedVector2Array()
	if not other.is_empty():_mirror_stroke(out,source,other)

func _mirror_stroke(out: Dictionary, original: Dictionary, path: PackedVector2Array) -> void:
	var other := original.duplicate()
	other.points=path
	if sheet.axis<0:
		other.color=Color(original.color,.52)
		other.width*=.80
		other.tool="pen"
	out.strokes.append(other)
