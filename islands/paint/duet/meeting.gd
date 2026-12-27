extends RefCounted
## 转轮停下时寻找真正碰到的两枚图案。只取近端落点，筛去外接圆交叠但轮廓没碰到的情况。
## 全部计算在窗片坐标完成，不读取图像，也不会给未碰面的作品打分。
const Form = preload("res://paint/duet/forms.gd")
const Glass = preload("res://paint/duet/glass.gd")
const Layout = preload("res://paint/duet/layout.gd")
const RECENT := 32
var _forms := []

func _init(world: int) -> void:
	for s in 2:_forms.append(Form.new(world,s))

func form(s: int) -> Form:return _forms[s]

func _centers(data: Dictionary, s: int) -> Array:
	var result := []
	var layer: Array=data.marks[s]
	var angle := Glass.angle(data.angles[s])
	for i in range(layer.size()-1,-1,-1):
		var mark: Dictionary=layer[i]
		var anchors := [mark.points[0]]
		if mark.tool==0 and mark.points.size()>1:anchors.append(mark.points[-1])
		for p in anchors:
			for blade in mark.copies:
				var turn: float=angle+TAU*blade/mark.copies
				result.append({"p":Vector2(p).rotated(turn),"angle":turn,"tool":mark.tool,
					"r":Glass.RADII[s][mark.tool],"hue":mark.hue})
				if result.size()>=RECENT:return result
	return result

func _inside(side: int, mark: Dictionary, q: Vector2) -> bool:
	var at := (q-Vector2(mark.p)).rotated(-float(mark.angle))
	if mark.tool==0:
		# 连线最后一个采样可能距离指尖不到一个步长，只取一定着色的部分。
		return at.length()<=mark.r-Glass.STEPS[side][0]-.8
	if mark.tool==1:
		return absf(at.x)+absf(at.y)<mark.r-1.0 if side==1 else at.length()<mark.r-1.0
	for piece in _forms[side].pieces:
		if Geometry2D.is_point_in_polygon(at,piece[1]):return true
	return false

func find(data: Dictionary, side: int, previous: int) -> Dictionary:
	var change := Glass.angle(previous-int(data.angles[side]))
	if is_zero_approx(change):return {}
	var moving := _centers(data,side)
	var fixed := _centers(data,1-side)
	for a in moving:
		var now: Vector2=a.p
		var old := now.rotated(change)
		for b in fixed:
			var dist := now.distance_to(b.p)
			if dist>a.r+b.r-1 or old.distance_to(b.p)<dist+3:continue
			for k in [.5,.25,.75,0.0,1.0]:
				var p := now.lerp(b.p,k)
				if _inside(side,a,p) and _inside(1-side,b,p):
					var color: Color=Layout.SWATCH[a.hue]
					return {"p":p,"color":color.lerp(Layout.SWATCH[b.hue],.5)}
	return {}
