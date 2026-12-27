extends RefCounted
## 笔迹保留孩子实际画下的点、方向、软笔宽度和颜色。提示、试画和正式作品共用几何，
## 各自持有不同的数组，播放进度和动态开关不会更改示范。
const Table = preload("res://paint/coach/table.gd")
const PAPER := Color("#fff5db")
const SHADE := Color("#51354c")
const GOLD := Color("#ffb246")

static func stroke(path: PackedVector2Array, color: Color, width: float) -> Dictionary:
	return {"path":path,"tone":color,"width":width}

static func dot(p: Vector2, color: Color, width: float) -> Dictionary:
	return stroke(PackedVector2Array([p]),color,width)

static func segment(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a,b])

static func arc(a: Vector2, h: Vector2, b: Vector2, steps: int = 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in steps+1:
		var t := float(i)/steps
		p.append(a.lerp(h,t).lerp(h.lerp(b,t),t))
	return p

static func oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 33:p.append(center+Vector2.from_angle(TAU*i/32-PI*.5)*radius)
	return p

static func through(points: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in range(0,points.size(),2):p.append(Vector2(points[k],points[k+1]))
	return p

static func bounds(path: PackedVector2Array) -> Rect2:
	var box := Rect2(path[0],Vector2.ZERO)
	for p in path:box=box.expand(p)
	return box

static func middle(mark: Dictionary) -> Vector2:
	return bounds(mark.path).get_center()

static func span(mark: Dictionary) -> float:
	var size := bounds(mark.path).size
	return maxf(size.x,size.y)+mark.width

static func along(path: PackedVector2Array) -> float:
	var length := 0.0
	for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
	return length

static func unit(v: Vector2, fallback: Vector2 = Vector2.RIGHT) -> Vector2:
	return v.normalized() if v.length_squared()>.0001 else fallback

static func across(v: Vector2) -> Vector2:
	return Vector2(-v.y,v.x)

# 按弧长分段，低采样时也能在长直线中间放下花纹。不会按触摸事件的快慢挤成一团。
static func evenly(path: PackedVector2Array, count: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	var length := along(path)
	if length<.1 or count<=1:
		for i in count:result.append(path[0])
		return result
	var j:=1
	var sum:=0.0
	var d:=path[0].distance_to(path[1])
	for i in count:
		var s:=length*i/(count-1)
		while j<path.size()-1 and s>sum+d:
			sum+=d
			j+=1
			d=path[j-1].distance_to(path[j])
		result.append(path[j-1].lerp(path[j],clampf((s-sum)/maxf(.001,d),0,1)))
	result[-1]=path[-1]
	return result

static func tangent(path: PackedVector2Array, i: int) -> Vector2:
	return unit(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)])

static func placed(mark: Dictionary, center: Vector2, diameter: float, turn: float = 0.0,
		reflected: bool = false) -> Dictionary:
	var out:=PackedVector2Array()
	var scale:=diameter/span(mark)
	var origin:=middle(mark)
	for p in mark.path:
		var rel: Vector2=p-origin
		if reflected:rel.x=-rel.x
		out.append(center+rel.rotated(turn)*scale)
	return stroke(out,mark.tone,clampf(mark.width*scale,4.5,diameter))

static func shifted(path: PackedVector2Array, delta: Vector2) -> PackedVector2Array:
	var out:=PackedVector2Array()
	for p in path:out.append(p+delta)
	return out

# 保持整组图的比例，先整体移回玩具，再按外缘缩小。镜像轴、光和影子之间的关系不会被截断。
static func fit(picture: Array, toy: int) -> Array:
	var box:=Rect2(picture[0].path[0],Vector2.ZERO)
	var widest:=0.0
	for mark in picture:
		box=box.merge(bounds(mark.path))
		widest=maxf(widest,mark.width)
	var center:=box.get_center()
	var room:=(Table.FIELD-Vector2.ONE*minf(90,widest*.5)-box.size*.5).max(Vector2.ZERO)
	var delta:=center.clamp(-room,room)-center
	var scale:=1.0
	for mark in picture:
		# 笔越宽，距边缘要留的空间越多。粗圆点也必须完整。
		var inset:=minf(92.0,mark.width*.5)
		for p in mark.path:scale=maxf(scale,Table.extent(p+delta,toy,inset))
	for mark in picture:
		var path:=PackedVector2Array()
		for p in mark.path:path.append((p+delta)/scale)
		mark.path=path
		if mark.has("sections"):
			var sections:=PackedVector2Array()
			for p in mark.sections:sections.append((p+delta)/scale)
			mark.sections=sections
		mark.width=clampf(mark.width/scale,3.0,184.0)
	return picture

# 用示范笔迹本身在首尾连线两侧的偏移，让新路线也保留原来那一笔的起伏。
static func carry(mark: Dictionary, way: PackedVector2Array, gap: float = 0.0,
		strength: float = .45) -> PackedVector2Array:
	var raw:=evenly(mark.path,way.size())
	if raw[0].distance_to(way[-1])+raw[-1].distance_to(way[0])<raw[0].distance_to(way[0])+raw[-1].distance_to(way[-1]):
		raw.reverse()
	var side:=across(unit(raw[-1]-raw[0],unit(way[-1]-way[0])))
	var out:=PackedVector2Array()
	for i in way.size():
		var chord:=raw[0].lerp(raw[-1],float(i)/(way.size()-1))
		var wobble:=clampf((raw[i]-chord).dot(side)*strength,-39,39)
		out.append(way[i]+across(tangent(way,i))*(gap+wobble))
	return out
