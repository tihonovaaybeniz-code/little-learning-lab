extends RefCounted
## 把弧形、镂空和细小拼色分解为扫描区间，画笔切换颜色时不重新剖分轮廓。
## 坐标保留半像素采样约定。生成纹样时使用两倍密度再平滑缩回。
const Form = preload("res://paint/duet/forms.gd")
const Glass = preload("res://paint/duet/glass.gd")
const Layout = preload("res://paint/duet/layout.gd")
const SIDE := 448
const SCALE := SIDE/(Layout.GLASS*2.0)

static func _disk(p: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 32:out.append(p+r*Vector2.from_angle(i*TAU/32))
	return out

static func shapes(form: Form, side: int, tool: int) -> Array:
	if tool==2:return form.pieces
	var r: float=Glass.RADII[side][tool]
	if tool==0:return [[Form.BODY,_disk(Vector2.ZERO,r)]]
	if side==0:
		return [[Form.SHADE,_disk(Vector2.ZERO,r)],
			[Form.BODY,_disk(Vector2(-.6,-.9),r-1.3)],
			[Form.GLINT,_disk(Vector2(-3,-3),r*.48)],
			[Form.PEARL,_disk(Vector2(-4.2,-5.3),r*.23)]]
	return [
		[Form.BODY,PackedVector2Array([Vector2(0,-r),Vector2(r,0),Vector2(0,r),Vector2(-r,0)])],
		[Form.GLINT,PackedVector2Array([Vector2(-r,0),Vector2(0,-r),Vector2.ZERO])],
		[Form.SHADE,PackedVector2Array([Vector2(r,0),Vector2(0,r),Vector2.ZERO])],
		[Form.PEARL,_disk(Vector2(-2.4,-3.2),2.3)]
	]

static func width(side: int, tool: int) -> int:
	return 2*(ceili(SCALE*Glass.RADII[side][tool])+2)

static func runs(pieces: Array, width_px: int, phi: float) -> Array:
	var groups := []
	var offset := Vector2.ONE*width_px
	var matrix := Transform2D(phi,Vector2.ONE*SCALE*2.0,0.0,offset)
	for item in pieces:
		var poly: PackedVector2Array=matrix*item[1]
		var spans := PackedInt32Array()
		var low := INF
		var high := -INF
		for p in poly:
			low=minf(low,p.y)
			high=maxf(high,p.y)
		for y in range(maxi(0,ceili(low-.5)),mini(width_px*2,ceili(high-.5))):
			var cut := y+.5
			var xs := PackedFloat32Array()
			var a: Vector2=poly[-1]
			for b in poly:
				if (a.y>cut)!=(b.y>cut):xs.append(a.x+(cut-a.y)*(b.x-a.x)/(b.y-a.y))
				a=b
			xs.sort()
			for j in range(0,xs.size()-1,2):
				var left := maxi(0,ceili(xs[j]-.5))
				var right := mini(width_px*2,ceili(xs[j+1]-.5))
				if right<=left:continue
				spans.append(left)
				spans.append(y)
				spans.append(right-left)
		groups.append([item[0],spans])
	return groups
