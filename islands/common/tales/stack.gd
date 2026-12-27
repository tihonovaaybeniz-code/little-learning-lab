extends Node2D
## 按纸片原先的前后关系切成最多两段静态内容，不能把前景篮沿压到苹果后面。
## 其余三段保留矢量绘制。正在跟手或飞行的页面临时使用原始整页绘制路径。
const Imprint=preload("res://common/tales/imprint.gd")
const MIN_WORK:=10
var strips:=[]
var ranges:=[]
var pencil:Callable
var dirty:=true
var dynamic:=[]
var mobile:=true

# 每个物件的分值只用于选择保留哪两段，负数为不能合并的动态物件。
static func split(weights:Array) -> Array:
	var runs:=[]
	var start:=0
	var score:=0
	for i in weights.size()+1:
		if i==weights.size() or weights[i]<0:
			if score>=MIN_WORK:runs.append([start,i,score])
			start=i+1
			score=0
		else:score+=int(weights[i])
	runs.sort_custom(func(a,b):return a[2]>b[2] if a[2]!=b[2] else a[0]<b[0])
	if runs.size()>2:runs.resize(2)
	if runs.size()==2 and runs[1][0]<runs[0][0]:runs.reverse()
	var parts:=[]
	start=0
	for item in runs:
		parts.append(Vector2i(start,item[0]))
		parts.append(Vector2i(item[0],item[1]))
		start=item[1]
	parts.append(Vector2i(start,weights.size()))
	return parts

func setup(host:Node2D,render_section:Callable) -> void:
	pencil=render_section
	show_behind_parent=true
	host.add_child(self)

func arrange(weights:Array,motion:bool) -> void:
	mobile=motion
	dirty=false
	ranges=split(weights)
	dynamic.clear()
	for i in maxi(strips.size(),ranges.size()):
		var used:bool=i<ranges.size() and ranges[i].y>ranges[i].x
		if i==strips.size():strips.append(null)
		var strip:Imprint=strips[i]
		if not used:
			if strip!=null:strip.hide()
			continue
		if strip==null:
			strip=Imprint.new()
			strips[i]=strip
			strip.install(self,Imprint.AREA,_paint.bind(i),i%2==1)
			# 早先为空的区段本次才创建。按纸页顺序插入，不能覆盖原本在上层的玩具。
			var order:=0
			for j in i:
				if strips[j]!=null:order+=1
			move_child(strip,order)
		strip.show()
		strip.refresh()
		if i%2==0:dynamic.append(strip)

func advance() -> void:
	for strip in dynamic:strip.refresh()

func _paint(surface:Node2D,index:int) -> void:
	if index>=ranges.size():return
	var span:Vector2i=ranges[index]
	pencil.call(surface,span.x,span.y)
