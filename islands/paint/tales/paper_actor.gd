extends Node2D
## 只移动独立纸偶。用本幕纸片的真实包围盒约束位移，避免伸到书脊以外的主控按钮区。
const Imprint=preload("res://common/tales/imprint.gd")
const Pigment = preload("res://paint/pigment.gd")
const Brush = preload("res://paint/tales/brush.gd")
const PAPER := Rect2(161,167,958,341)
var art := []
var print_area:=Rect2()
var backing:Imprint
var op := ""
var goal := -1
var amount := 1
var local_time := -1.0
var pivot := Vector2.ZERO
var delta := Vector2.ZERO
var delay := 0.0
var duration := 1.0
var frame := Rect2()
var route := PackedVector2Array()
var beats := PackedVector2Array()

func build(layer: Dictionary, scene) -> void:
	art=layer.art
	op=layer.effect
	goal=layer.get("goal",-1)
	amount=layer.get("amount",1)
	pivot=layer.pivot
	delta=layer.delta
	delay=layer.delay
	duration=layer.duration
	var first := true
	for item in art:
		var box: Rect2
		if item.kind=="bead":
			var r: float=item.radius
			box=Rect2(item.p-Vector2.ONE*r,Vector2(2,2.11)*r)
		else:
			box=Rect2(item.path[0],Vector2.ZERO)
			for p in item.path:box=box.expand(p)
			box=box.grow(item.width*.5)
			if item.kind=="shape":box.size.y+=item.lift
		frame=box if first else frame.merge(box)
		first=false
	if not first:
		# 阴影、抗锯齿和圆头画笔保留外边距。定位用的旋转包围盒不一定覆盖原始笔触。
		var edge:=frame.grow(6)
		print_area=Imprint.aligned(edge)
	if op=="":return
	if op=="rotor":
		# 叶片只有在整笔落入限定圆内时才随圆心转动。空底纸也需按圆心定位。
		frame=Rect2(pivot-Vector2.ONE*18,Vector2.ONE*36)
	elif layer.ink:
		frame=scene.joint if first else frame.merge(scene.joint)
	if op=="follow":
		var line := PackedVector2Array()
		for g in scene.goals:line.append_array(g.guide)
		route=Brush.sample(line,3.5,224)
		beats=route

func follow(brush) -> void:
	if op!="follow" or route.size()<2:return
	# 连续画出的水路、轨道可以带着纸偶走。点按分段时沿着拼好的引导段走。
	beats=route
	for picture in brush.pictures:
		if picture.hits.is_empty():continue
		for mark in picture.strokes:
			var line: PackedVector2Array=mark.points
			if line.size()<2:continue
			if line[0].distance_to(route[-1])<100 and line[-1].distance_to(route[0])<100:
				line=line.duplicate()
				line.reverse()
			if line[0].distance_to(route[0])>100 or line[-1].distance_to(route[-1])>100:continue
			beats=Brush.sample(line,2.5,251)
			return

func pose(time: float, elapsed: float, mobile: bool) -> void:
	var t := clampf((elapsed-delay)/duration,0,1)
	var u := smoothstep(0,1,t)
	var step := Vector2.ZERO
	var angle := 0.0
	var factor := 1.0
	var alpha := 1.0
	var wiggle := sin(time*2.8) if mobile else 0.0
	match op:
		"grow":
			factor=maxf(.02,u+.09*sin(t*PI))
			alpha=minf(1,t*6)
			step=delta*u
		"show":alpha=u
		"fade":alpha=1-u
		"move","glide":
			step=delta*u
			if op=="glide":step.y-=sin(t*PI)*21
		"fly","leap","shadow_leap","rise_bubble":
			if op in ["shadow_leap","rise_bubble"]:alpha=minf(1,t*5)
			step=delta*u
			step.y-=sin(t*PI)*(57 if op in ["fly","rise_bubble"] else 104)
			angle=sin(t*TAU)*.12
		"turn":
			angle=PI*u
			step=delta*u
		"flight":
			if mobile:
				step=Vector2(6.0*wiggle*u,-13.0*sin(PI*t)-absf(7.0*wiggle)*u)
				angle=.023*wiggle*u
		"sway":
			angle=.037*wiggle*u
		"rotor":
			if mobile and elapsed>0:
				angle=fposmod(elapsed*2.23,TAU)
		"flourish":
			alpha=u
			angle=.12*wiggle*u
			step=delta*u
		"flutter":
			alpha=u
			step=delta*wiggle*u
		"wave":
			angle=.19*wiggle*u
			step=delta*u
		"swing":
			step=delta*u
			if mobile:
				angle=.13*wiggle*u
				step+=Vector2(31*wiggle,-8*wiggle*wiggle)*u
		"spin":
			if mobile and elapsed>delay:angle=fposmod((elapsed-delay)*3.2,TAU)
			step=delta*u
		"echo":
			alpha=u
			if mobile:alpha*=.68+.28*wiggle
		"tumble","roll_out":
			if op=="roll_out":alpha=minf(1,t*5)
			step=delta*u
			step.y-=sin(t*PI)*35
			angle=TAU*u
		"follow":
			if beats.size()>=2:
				var play := u if delta==Vector2.ZERO else clampf((u-.18)/.64,0,1)
				var f := (beats.size()-1)*play
				var j := floori(f)
				var here := beats[j].lerp(beats[mini(beats.size()-1,j+1)],f-j)
				if delta==Vector2.ZERO:step=here-route[0]
				else:
					# 连环画还要走进和走出画格，中段保留孩子的轨迹。
					if u<.18:here=pivot.lerp(beats[0],u/.18)
					elif u>.82:here=beats[-1].lerp(pivot+delta,(u-.82)/.18)
					step=here-pivot
				angle=.065*sin(t*PI*6)
	if op in ["sway","flight"]:
		# 大幅纸画在页边只轻轻晃动，给旋转后的包围盒留足高度。
		var room := maxf(0,(PAPER.size.y-frame.size.y-1)/maxf(1,frame.size.x))
		angle=clampf(angle,-room,room)
	visible=alpha>.001
	if not visible:return
	modulate=Color(1,1,1,alpha)
	if backing!=null and backing.visible!=(alpha>=1.0):
		backing.visible=alpha>=1.0
		queue_redraw()
	var basis := Transform2D(angle,Vector2.ZERO)
	basis.x*=factor
	basis.y*=factor
	basis.origin=pivot+step-basis.basis_xform(pivot)
	var occupied: Rect2=basis*frame
	basis.origin+=(PAPER.position-occupied.position).max(Vector2.ZERO)
	basis.origin+=(PAPER.end-occupied.end).min(Vector2.ZERO)
	transform=basis

func imprint() -> void:
	backing=Imprint.new()
	backing.install(self,print_area,_paper)
	backing.show_behind_parent=true
	backing.visible=modulate.a>=1.0

func _paper(canvas:Node2D) -> void:
	Pigment.plot(canvas,self)

func _draw() -> void:
	# 透明渐变中的每层阴影仍需分别混合，不对已合成的纸片直接调透明度。
	if backing==null or not backing.visible:_paper(self)
