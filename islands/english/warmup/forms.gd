extends RefCounted
## 字形共用一套四线格。原点在第二线正中，顶线 -120，基线 120，下格底线 240。
## 每笔从第一对坐标出发，后续两数是直线终点，六数是三次曲线的两个控制点与终点。
const ABC:="abcdefghijklmnopqrstuvwxyz"
const UNIT:=120.0
const LEFT_BOWL:=[[54,43],[49,15,26,0,0,0],[-33,0,-54,26,-54,60],[-54,94,-33,120,0,120],[27,120,48,105,54,79]]
const RIGHT_BOWL:=[[-54,43],[-49,15,-26,0,0,0],[33,0,54,26,54,60],[54,94,33,120,0,120],[-27,120,-48,105,-54,79]]
const ARCH:=[[-52,47],[-48,13,-25,0,0,0],[35,0,52,20,52,55],[52,120]]
const SHAPES:={
	# 单层 a 与 g 和幼儿练习册手写体一致。d 的高竖、q 的长尾使用同一个向左的肚子。
	"a":[LEFT_BOWL,[[54,0],[54,120]]],
	"b":[[[-54,-120],[-54,120]],RIGHT_BOWL],
	"c":[[[48,16],[35,4,22,0,5,0],[-31,0,-53,25,-53,60],[-53,94,-31,120,5,120],[23,120,39,114,50,103]]],
	"d":[LEFT_BOWL,[[54,-120],[54,120]]],
	"e":[[[-54,56],[54,56],[54,23,33,0,2,0],[-30,0,-54,24,-54,59],[-54,95,-29,120,6,120],[26,120,40,113,50,102]]],
	"f":[[[47,-112],[38,-118,30,-120,20,-120],[-8,-120,-21,-100,-21,-70],[-21,120]],[[-61,0],[39,0]]],
	"g":[LEFT_BOWL,[[54,0],[54,180],[54,222,33,240,-5,240],[-23,240,-40,234,-50,222]]],
	"h":[[[-52,-120],[-52,120]],ARCH],
	"i":[[[0,0],[0,120]],[[0,-74]]],
	"j":[[[24,0],[24,185],[24,220,10,240,-21,240],[-31,240,-40,237,-48,232]],[[24,-74]]],
	"k":[[[-51,-120],[-51,120]],[[48,0],[-51,77]],[[-12,47],[54,120]]],
	"l":[[[0,-120],[0,120]]],
	"m":[[[-98,0],[-98,120]],[[-98,47],[-94,16,-75,0,-49,0],[-15,0,0,21,0,54],[0,120]],
		[[0,47],[5,16,23,0,49,0],[82,0,98,21,98,54],[98,120]]],
	"n":[[[-52,0],[-52,120]],ARCH],
	"o":[[[0,0],[-33,0,-55,24,-55,60],[-55,96,-33,120,0,120],[33,120,55,96,55,60],[55,24,33,0,0,0]]],
	"p":[[[-54,0],[-54,240]],RIGHT_BOWL],
	"q":[LEFT_BOWL,[[54,0],[54,240]]],
	"r":[[[-33,0],[-33,120]],[[-33,58],[-30,21,-3,-4,39,2]]],
	"s":[[[42,12],[32,4,18,0,0,0],[-25,0,-41,10,-41,28],[-41,60,45,47,45,88],[45,109,27,120,0,120],[-21,120,-36,114,-47,105]]],
	"t":[[[-14,-80],[-14,81],[-14,105,-5,120,19,120],[27,120,36,118,43,114]],[[-57,0],[40,0]]],
	"u":[[[-52,0],[-52,66],[-52,102,-36,120,-1,120],[26,120,49,101,52,73]],[[52,0],[52,120]]],
	"v":[[[-59,0],[0,120],[59,0]]],
	"w":[[[-99,0],[-51,120],[0,0],[51,120],[99,0]]],
	"x":[[[-53,0],[53,120]],[[53,0],[-53,120]]],
	"y":[[[-62,0],[-2,120]],[[58,0],[-62,240]]],
	"z":[[[-50,0],[50,0],[-50,120],[50,120]]]
}

# 选项、信封蜡印和邮册共用笔迹，避免依赖系统字体而出现双层 a、g。
var lines:Array=[]
var accents:Array=[]
var dots:=PackedVector2Array()
var spans:Array[Vector2i]=[]
var dot:=-1
var bounds:=Rect2()
var letter:=""

func _init(id:String) -> void:
	letter=id
	for commands in SHAPES[id]:
		var line:=PackedVector2Array([Vector2(commands[0][0],commands[0][1])])
		for step in range(1,commands.size()):
			var data:Array=commands[step]
			var start:=line[-1]
			if data.size()==2:
				line.append(Vector2(data[0],data[1]))
			else:
				var first:=Vector2(data[0],data[1])
				var second:=Vector2(data[2],data[3])
				var last:=Vector2(data[4],data[5])
				var length:=start.distance_to(first)+first.distance_to(second)+second.distance_to(last)
				var count:=maxi(6,ceili(length/11))
				for j in range(1,count+1):
					line.append(start.bezier_interpolate(first,second,last,float(j)/count))
		lines.append(line)
		_sample(line)
	bounds=Rect2(dots[0],Vector2.ZERO)
	for line in lines:
		for p in line:bounds=bounds.expand(p)
	_accents()

func _accents() -> void:
	# 辨形时只在已有笔画上换色。高竖、长尾、圆点和桥拱在左右样张上用同一种提示。
	match letter:
		"b","d","h","k","l","p","q":
			var stem:PackedVector2Array=lines[1 if letter in "dq" else 0]
			var x:=stem[0].x
			if letter in "pq":accents.append(PackedVector2Array([Vector2(x,UNIT+12),stem[-1]]))
			else:accents.append(PackedVector2Array([stem[0],Vector2(x,-12)]))
		"i","j","t","f","u","a","r":accents.append(lines[1])
		"g":
			var tail:=PackedVector2Array([Vector2(lines[1][0].x,UNIT+12)])
			tail.append_array(lines[1].slice(1))
			accents.append(tail)
		"m","n":
			for i in range(1,lines.size()):accents.append(lines[i].slice(0,lines[i].size()-1))

func _sample(line:PackedVector2Array) -> void:
	# 按笔迹弧长等距取样，短笔和圆点各自有验收范围，不会被更长的一笔盖掉。
	var begin:=dots.size()
	if line.size()==1:
		dot=begin
		dots.append(line[0])
	else:
		var lengths:=PackedFloat32Array([0])
		for j in range(1,line.size()):lengths.append(lengths[-1]+line[j-1].distance_to(line[j]))
		var total:=lengths[-1]
		var count:=ceili(total/9.0)
		var cursor:=1
		for n in range(count+1):
			var distance:=total*float(n)/count
			while cursor<lengths.size()-1 and lengths[cursor]<distance:cursor+=1
			var u:=inverse_lerp(lengths[cursor-1],lengths[cursor],distance)
			dots.append(line[cursor-1].lerp(line[cursor],u))
	spans.append(Vector2i(begin,dots.size()-1))

func blank() -> PackedByteArray:
	var mask:=PackedByteArray()
	mask.resize(dots.size())
	return mask

func aim(p:Vector2,movement:Vector2) -> Vector2:
	# 幼儿经常把指腹边缘放在起点，移动后才知道要从哪头起笔。圆弧两端相邻时，
	# 优先吸附与手势方向一致的端点，避免落在 a 的右上口却被吸到右下口。
	var offset:=Vector2.ZERO
	var best:=36.0
	var direction:=movement.normalized()
	for span in spans:
		if span.x==span.y:continue
		for index in [span.x,span.y]:
			var delta:=dots[index]-p
			if delta.length_squared()>32*32:continue
			var neighbor:int=index+1 if index==span.x else index-1
			var alignment:=direction.dot((dots[neighbor]-dots[index]).normalized())
			if alignment<0:continue
			var score:=delta.length()+13.0*(1-alignment)
			if score<best:
				best=score
				offset=delta
	return offset.limit_length(24)

func on_dot(p:Vector2) -> bool:
	return dot>=0 and p.distance_to(dots[dot])<=41.0 and p.distance_to(dots[dot])<p.distance_to(dots[0])

func cover(mask:PackedByteArray,a:Vector2,b:Vector2,bias:=Vector2.ZERO) -> void:
	# 补齐稀疏的触摸事件，快划和慢划覆盖同一条线。只点亮最靠近手指的那一笔，
	# 不能在一根直线上来回擦几遍，就顺带写成横线、圆肚子或另一座小桥。
	var steps:=maxi(1,ceili(a.distance_to(b)/8.0))
	var direction:=(b-a).normalized()
	for j in range(steps+1):
		var finger:=a.lerp(b,float(j)/steps)
		var pos:=finger+bias
		var selected:=-1
		var nearest:=37.0*37.0
		for i in dots.size():
			if i==dot:continue
			var d:=pos.distance_squared_to(dots[i])
			# x 的交点、y 的分叉和 o 的首尾可能有两个相同坐标，优先补第二笔的空白。
			var same_point:=selected>=0 and absf(d-nearest)<.001 and mask[selected] and not mask[i]
			if d<nearest or same_point:
				selected=i
				nearest=d
		if selected<0 or finger.distance_squared_to(dots[selected])>44.0*44.0:continue
		for span in spans:
			if selected<span.x or selected>span.y:continue
			if not direction.is_zero_approx():
				# 横穿另一笔只能点亮相交处，沿着曲线前行则保留更宽的轨道。
				var axis:=dots[mini(span.y,selected+1)]-dots[maxi(span.x,selected-1)]
				var aligned:=absf(direction.dot(axis.normalized()))
				var reach:=lerpf(13,29,smoothstep(.5,.9,aligned))
				if nearest>reach*reach:break
			# 用弧长限制扩散。转角可以直接通过，隔着一段空白的另一笔要亲自碰到。
			for i in range(maxi(selected-2,span.x),mini(selected+2,span.y)+1):mask[i]=1
			break

func enough(mask:PackedByteArray) -> bool:
	if mask.size()!=dots.size():return false
	for span in spans:
		var lit:=0
		var gap:=0
		for j in range(span.x,span.y+1):
			if mask[j]:
				lit+=1
				gap=0
			else:
				gap+=1
				if gap>3 or (lit==0 and gap>1):return false
		if gap>1 or lit<ceili((span.y-span.x+1)*.80):return false
	return true

func valid_pending(mask:PackedByteArray) -> bool:
	if mask.size()!=dots.size() or enough(mask):return false
	# 每次落笔至少覆盖中心两侧各两个相邻采样点。圆点之外的孤立亮点不是本版能产生的草稿。
	for span in spans:
		if span.x==dot:continue
		var start:=-1
		for j in range(span.x,span.y+1):
			if mask[j] and start<0:start=j
			if start>=0 and (not mask[j] or j==span.y):
				var last:=j if mask[j] else j-1
				var minimum:=3 if start==span.x or last==span.y else 5
				if last-start+1<minimum:return false
				start=-1
	return true

func missing_dot(mask:PackedByteArray) -> bool:
	if dot<0 or mask[dot]:return false
	var test:=mask.duplicate()
	test[dot]=1
	return enough(test)

func next_gap(mask:PackedByteArray) -> int:
	# 较长的空白优先出现向导。非常小的缺口可以略过，先提示还未尝试的整笔。
	if missing_dot(mask):return dot
	var result:=-1
	var best:=0
	for span in spans:
		var run:=0
		for i in range(span.x,span.y+1):
			run=run+1 if not mask[i] else 0
			if run>best:
				best=run
				result=i-run+1
	return result
