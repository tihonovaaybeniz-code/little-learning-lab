extends "res://paint/duet/trail.gd"
## 每扇窗一张小纹理。转动时只改节点，绘制结束后不再上传。
const Stencil = preload("res://paint/duet/stencil.gd")
const Form = preload("res://paint/duet/forms.gd")
const Layout = preload("res://paint/duet/layout.gd")
var texture: ImageTexture
var _form: Form
var _sheet: Image
var _last: Image
var _brushes := {}
var _spans := {}
var _pieces := []

func mount(form: Form) -> void:
	_form=form
	_sheet=Image.create_empty(Stencil.SIDE,Stencil.SIDE,false,Image.FORMAT_RGBA8)
	texture=ImageTexture.create_from_image(_sheet)
	for tool in 3:_pieces.append(Stencil.shapes(form,side,tool))

func _wipe() -> void:
	_sheet.fill(Color.TRANSPARENT)
	_last=null

func _backup() -> void:
	_last=_sheet.duplicate()

func _rewind() -> void:
	_sheet=_last
	_last=null

func _tip(item: Dictionary, copy: int) -> Image:
	# 同一轮对称的各份同时旋转方向，重复的颜色只需换填充。
	var blade := Vector3i(item.tool,copy,item.copies if copy!=0 else 1)
	if item.tool==0 or (side==0 and item.tool==1):blade=Vector3i(item.tool,0,1)
	var key := Vector4i(blade.x,blade.y,blade.z,item.hue)
	if _brushes.has(key):return _brushes[key]
	var w := Stencil.width(side,item.tool)
	if not _spans.has(blade):
		_spans[blade]=Stencil.runs(_pieces[item.tool],w,TAU*blade.y/blade.z)
	var dab := Image.create_empty(w*2,w*2,false,Image.FORMAT_RGBA8)
	for group in _spans[blade]:
		var tint := Form.tint(group[0],Layout.SWATCH[item.hue])
		var lines: PackedInt32Array=group[1]
		for i in range(0,lines.size(),3):
			dab.fill_rect(Rect2i(lines[i],lines[i+1],lines[i+2],1),tint)
	dab.resize(w,w,Image.INTERPOLATE_BILINEAR)
	dab.fix_alpha_edges()
	_brushes[key]=dab
	return dab

func _plot(item: Dictionary, p: Vector2, copy: int) -> void:
	var brush := _tip(item,copy)
	var at := Vector2i((p*Stencil.SCALE).round())+Vector2i.ONE*((Stencil.SIDE-brush.get_width())/2)
	_sheet.blend_rect(brush,Rect2i(Vector2i.ZERO,brush.get_size()),at)

func redraw(marks: Array, pending: Dictionary, budget_us: int) -> bool:
	if not sync(marks,pending,520,budget_us):return false
	texture.update(_sheet)
	return true
