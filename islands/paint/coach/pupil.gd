extends "res://paint/coach/ink.gd"
## 右手的小画笔。a、b 是孩子的两次示范，way 是孩子在新教具上亲自指的路。
## 每一岛只借用适合本课的一种关系，画面不与范字比对，不用识别或猜测孩子画了什么。
const Examples = preload("res://paint/coach/examples.gd")

static func rehearsal(world: int, marks: Array, toy: int) -> Array:
	if marks.is_empty():
		var chalk:=Color("#9e7490")
		if world==0:
			var row:=[]
			for i in 5:row.append(dot(Vector2(-114+57*i,0),chalk,25))
			return row
		# 小笔起初只会一笔。它还不知道线要成对、光的另一边有影子，也不知道花纹应如何排列。
		var plain:=stroke(Examples.first(world),chalk,14)
		return [placed(plain,Vector2.ZERO,30.0 if plain.path.size()==1 else 141.0)]
	if marks.size()==1:
		var first: Dictionary=marks[0]
		var copy:=placed(first,middle(first)*.60,clampf(span(first),17.0,195.0))
		return fit([copy],toy)
	return transfer(world,marks,Examples.trail(world),toy)

static func transfer(world: int, marks: Array, gesture: PackedVector2Array, toy: int) -> Array:
	var a: Dictionary=marks[0]
	var b: Dictionary=marks[1]
	var way:=evenly(Examples.route(world,gesture),31)
	var picture: Array
	match world:
		0:picture=_sizes(a,b,way)
		1:picture=_wind(a,b,way)
		2:picture=_windows(a,b,way)
		3:picture=_seeds(a,b,way)
		4:picture=_fan(a,b,way)
		5:picture=_comb(a,b,way)
		6:picture=_weave(a,b,way)
		7:picture=_reflect(a,b,way)
		8:picture=_far(a,b,way)
		9:picture=_seasons(a,b,way)
		10:picture=_wake(a,b,way)
		11:picture=_notes(a,b,way)
		12:picture=_stitch(a,b,way)
		13:picture=_piers(a,b,way)
		14:picture=_shadow(a,b,way)
		15:picture=_face(a,b,way)
		16:picture=_pinwheel(a,b,way)
		17:picture=_night(a,b,way)
		18:picture=_film(a,b,way)
		_:picture=_blow(a,b,way)
	return fit(picture,toy)

static func _sizes(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	# 大小与疏密都取自两笔，不要求孩子区分点击和小短线。
	var spacing:=clampf(middle(a).distance_to(middle(b))*.50,38,77)
	var count:=clampi(roundi(along(way)/spacing)+1,4,9)
	var sites:=evenly(way,count)
	var out:=[]
	for i in count:
		var from: Dictionary=a if i%2==0 else b
		var diameter:=clampf(from.width*1.27+.20*(span(from)-from.width),15,spacing*.8)
		out.append(placed(from,sites[i],diameter))
	return out

static func _wind(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var axis:=unit(a.path[-1]-a.path[0])
	var distance:=(middle(b)-middle(a)).dot(across(axis))
	var gap:=clampf(absf(distance)*.5,22,65)*(-1.0 if distance<0 else 1.0)
	return [stroke(carry(a,way,-gap),a.tone,a.width),
		stroke(carry(b,way,gap),b.tone,b.width)]

static func _windows(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var center:=bounds(way).get_center()
	var size:=clampf(along(way)*.90,81,178)
	var offset:=(middle(b)-middle(a)).limit_length(span(a)*.19)*size/span(a)
	var small:=clampf(size*span(b)/span(a),size*.25,size*.42)
	# 只点了一下也能围出一扇窗。真正画出的外框保留原来开口的方向。
	var frame:=placed(a,center,size)
	if a.path.size()==1:frame=stroke(oval(center,Vector2.ONE*size*.44),a.tone,a.width*.68)
	return [frame,placed(b,center+offset,small)]

static func _side(a: Dictionary,b: Dictionary) -> float:
	var normal:=across(unit(a.path[-1]-a.path[0]))
	return -1.0 if (middle(b)-middle(a)).dot(normal)<=0.0 else 1.0

static func _seeds(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var peel:=carry(a,way,0,.34)
	var out:=[stroke(peel,a.tone,a.width)]
	var sites:=evenly(peel,7)
	var gap:=clampf(middle(a).distance_to(middle(b))*.61,26,60)*_side(a,b)
	for i in range(1,6):
		var dir:=tangent(sites,i)
		out.append(placed(b,sites[i]+across(dir)*gap,clampf(span(b),14,30),dir.angle()))
	return out

# 从同一个起点发散时，根部钉住孩子的落笔点，尖端才随手势旋转。
static func _rooted(mark: Dictionary,origin: Vector2,axis: Vector2,length: float) -> Dictionary:
	var path:=PackedVector2Array()
	var bearing: Vector2=mark.path[-1]-mark.path[0]
	if bearing.length_squared()<4: bearing=middle(mark)-mark.path[0]
	var turn:=unit(bearing,Vector2.UP).angle_to(axis)
	var reach:=0.0
	for p in mark.path:reach=maxf(reach,p.distance_to(mark.path[0]))
	if reach<5.0:path=segment(origin,origin+axis*length)
	else:
		for p in mark.path:path.append(origin+(p-mark.path[0]).rotated(turn)*length/reach)
	return stroke(path,mark.tone,clampf(mark.width*.57,5,length*.36))

static func _fan(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var u:=unit(a.path[-1]-a.path[0],Vector2.UP)
	var v:=unit(b.path[-1]-b.path[0],Vector2.RIGHT)
	var spread:=clampf(absf(u.angle_to(v)),.90,2.65)
	var length:=clampf(along(way),58,170)
	var direction:=unit(way[-1]-way[0],Vector2.UP)
	var out:=[]
	for i in 6:
		var axis:=direction.rotated(spread*(i/5.0-.5))
		out.append(_rooted(a if i%2==0 else b,way[0],axis,length))
	out.append(dot(way[0],GOLD,27))
	return out

static func _comb(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var out:=[]
	var base:=evenly(way,9)
	for i in base.size():
		var mark: Dictionary=a if i%2==0 else b
		var length:=clampf(span(mark)*.60,30,83)
		var comb:=unit(Vector2.UP*.65+tangent(base,i)*.92,Vector2.UP)
		out.append(_rooted(mark,base[i]+Vector2.DOWN*27,comb,length))
	return out

static func _weave(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	# 花纹是一整个单元，重复时保留每对花样的上下错位，沿路也能读出先后。
	var pairs:=clampi(roundi(along(way)/106.0),2,4)
	var track:=evenly(way,pairs*2)
	var lean:=clampf((middle(b).y-middle(a).y)*.28,-31,31)
	var measure:=maxf(span(a),span(b))
	var out:=[]
	for i in track.size():
		var first:=i%2==0
		var mark: Dictionary=a if first else b
		var target:=track[i]+Vector2.DOWN*lean*(-1 if first else 1)
		out.append(placed(mark,target,31.0+25.0*span(mark)/measure))
	return out

static func _reflect(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var pivot:=bounds(way).get_center()
	var axis:=unit(way[-1]-way[0],Vector2.DOWN)
	var normal:=across(axis)
	var out:=[stroke(segment(pivot-axis*100,pivot+axis*100),Color("#d79a50"),5)]
	var center:=(middle(a)+middle(b))*.5
	for mark in [a,b]:
		var local: Vector2=(middle(mark)-center).limit_length(48)
		var one:=placed(mark,pivot+normal*(93-local.x)+axis*local.y,clampf(span(mark)*.6,20,77),
			axis.angle()-PI*.5)
		var other:=PackedVector2Array()
		for p in one.path:other.append(p-normal*2.0*(p-pivot).dot(normal))
		out.append(one)
		out.append(stroke(other,one.tone,one.width))
	return out

static func _far(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var sites:=evenly(way,6)
	var ratio:=clampf(span(b)/span(a),.19,.58)
	var out:=[]
	for i in sites.size():
		var t:=i/5.0
		var mark:=placed(a if i%2==0 else b,sites[i],73.0*pow(ratio,t))
		mark.tone=mark.tone.lerp(PAPER,t*.32)
		out.append(mark)
	return out

static func _seasons(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var line1:=carry(a,way,0,.33)
	var line2:=carry(b,way,0,.33)
	var band:=PackedVector2Array()
	for i in way.size():band.append(line1[i].lerp(line2[i],i/30.0))
	var ribbon:=stroke(band,a.tone,clampf(a.width+b.width+11,44,72))
	ribbon.gradient=b.tone
	return [ribbon,placed(a,way[0],48),placed(b,way[-1],48)]

static func _wake(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var out:=[]
	for i in 2:
		var mark: Dictionary=a if i==0 else b
		var path:=way.slice(0 if i==0 else 7,29)
		var ripple:=carry(mark,path,-20 if i==0 else 20,.47)
		out.append(stroke(ripple,mark.tone,mark.width*.76))
	var nose:=way[-1]
	var dir:=tangent(way,way.size()-1)
	var hull:=PackedVector2Array([nose-dir*26+across(dir)*18,nose,nose-dir*26-across(dir)*18])
	out.append(stroke(hull,a.tone,14))
	return out

static func _notes(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var out:=[]
	var gap:=clampf((middle(b).y-middle(a).y)*.43,-53,53)
	var sites:=evenly(way,6)
	for i in sites.size():
		var mark: Dictionary=a if i%2==0 else b
		var offset:=gap*(-1 if i%2==0 else 1)
		var p:=sites[i]+Vector2.DOWN*offset
		var size:=clampf(span(mark)*.77,24,46)
		out.append(stroke(segment(p,p+Vector2.UP*37),mark.tone,6))
		out.append(placed(mark,p,size))
	return out

static func _stitch(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var seam:=evenly(carry(a,way,0,.48),22)
	var out:=[]
	for i in range(0,seam.size()-1,2):
		out.append(stroke(segment(seam[i],seam[i+1]),a.tone,a.width*.56))
	var gap:=_side(a,b)*36
	for i in [2,6,10,14,18]:
		var dir:=tangent(seam,i)
		out.append(placed(b,seam[i]+across(dir)*gap,42,dir.angle()))
	return out

static func _piers(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var roof:=carry(a,way,0,.38)
	var span_x:=bounds(roof)
	if span_x.size.x<114:
		# 即使把顶边几乎竖着画，柱子也分开站立，保留孩子画出的高低。
		for i in roof.size():roof[i].x=span_x.get_center().x+lerpf(-118,118,float(i)/(roof.size()-1))
	var sites:=evenly(roof,7)
	var floor_y:=maxf(84,bounds(roof).end.y+36)
	var out:=[]
	for i in range(1,6):
		var axis:=evenly(segment(sites[i],Vector2(sites[i].x,floor_y)),16)
		out.append(stroke(carry(b,axis,0,.28),b.tone,b.width*.82))
	out.append(stroke(roof,a.tone,a.width))
	return out

static func _shadow(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var sun:=way[-1]
	var away:=unit(-sun,unit(middle(a)-middle(b),Vector2.DOWN))
	var distance:=clampf(sun.length()*.53,40,82)
	if sun.length()<65:sun=-away*65
	var shadow:=placed(a,away*distance,110)
	shadow.tone=SHADE
	var lamp:=placed(b,sun,42)
	var out:=[shadow,placed(a,Vector2.ZERO,96),lamp]
	for i in 6:
		var ray:=Vector2.from_angle(i*TAU/6)
		out.append(stroke(segment(sun+ray*28,sun+ray*37),b.tone,5))
	return out

static func _face(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var eye:=clampf(span(a)*.78,25,78)
	var y:=clampf(middle(a).y*.58,-64,-26)
	var mouth:=way[-1].clamp(Vector2(-90,y+46),Vector2(90,85))
	return [placed(a,Vector2(-71,y),eye),placed(a,Vector2(71,y),eye,0,true),
		placed(b,mouth,clampf(span(b)*.84,28,118))]

static func _pinwheel(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var start:=unit(way[-1]-way[0],Vector2.UP)
	var radius:=clampf(along(way),62,112)
	var out:=[]
	for i in 5:
		var dir:=start.rotated(i*TAU/5)
		var leaf:=_rooted(a,way[0],dir,radius)
		if a.path.size()==1:leaf.width=radius*.42
		out.append(leaf)
		out.append(placed(b,way[0]+dir*radius*.70,radius*.27,dir.angle()))
	out.append(dot(way[0],GOLD,28))
	return out

# 沿手指的路线织两幅深色布。用第二笔的上下轮廓切掉中间的布，露出留白处真正的釉面。
static func _night(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var spine:=evenly(carry(a,way,0,.19),81)
	var cut:=placed(b,Vector2.ZERO,54.0)
	var template:=evenly(cut.path,32)
	var fabric:=stroke(spine,a.tone.lerp(Color("#24204f"),.51),90)
	var strips:=PackedVector2Array()
	var radius: float=cut.width*.5
	for i in spine.size():
		var pos:=spine[i]
		var n:=across(tangent(spine,i))
		var x:=(i%20-10)*3.7
		var low:=0.0
		var high:=0.0
		var open:=false
		for q in template:
			var dx:=absf(x-q.x)
			if dx>radius:continue
			var h:=sqrt(maxf(0,radius*radius-dx*dx))
			low=minf(low,q.y-h) if open else q.y-h
			high=maxf(high,q.y+h) if open else q.y+h
			open=true
		for by in [-45.0,low,high,45.0]:strips.append(pos+n*by)
	fabric.sections=strips
	fabric.rim=b.tone
	return [fabric]

static func _film(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var keyframes:=evenly(way,3)
	var out:=[]
	for x in [-61,61]:out.append(stroke(segment(Vector2(x,-85),Vector2(x,85)),Color("#cd9d71"),4))
	for i in 3:
		var center:=Vector2((i-1)*122,0)+keyframes[i]*Vector2(.083,.39)
		out.append(placed(a,center,61))
		var dir:=tangent(keyframes,i)
		out.append(placed(b,center+dir*35,36,dir.angle()))
	return out

static func _blow(a: Dictionary,b: Dictionary,way: PackedVector2Array) -> Array:
	var pipe:=carry(a,way,0,.39)
	var nozzle:=pipe[-1]
	var direction:=tangent(way,way.size()-1)
	var cuff:=across(direction)*23
	var out:=[stroke(pipe,a.tone,clampf(a.width*1.5,24,45)),stroke(segment(nozzle-cuff,nozzle+cuff),GOLD,12)]
	for i in 3:
		var p: Vector2=nozzle+direction*[34,80,146][i]+across(direction)*[0,17,-12][i]
		out.append(placed(b,p,27+17*i,direction.angle()))
	return out
