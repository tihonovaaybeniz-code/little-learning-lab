extends RefCounted
## 镜中所有花瓣读同一份单扇面纹理。笔迹可以增量写入，撤销、换瓣时再由原始位置重排。
const Layout := preload("res://paint/invention/layout.gd")
const Drops := preload("res://paint/invention/drops.gd")
const MARGIN := 30.0
const SIDE := int(Layout.GLASS+2.0*MARGIN)
const SOURCE_UV := Vector2(Layout.GLASS/SIDE,MARGIN/SIDE)
const STEP := 3.0
var texture:ImageTexture
var settled := false
var _image:Image
var _colors:Drops
var _scale := 2
var _petals := -1
var _marks := []
var _count := 0
var _at := 0
var _length := 0.0
var _current := {}
var _snapshot:Image
var _preview := false
var _single_tip := false
var _original := []
var _ink := []
var _ornaments := []
var _glass:Image
var _held := {}
var _angle := 0.0

func mount(colors:Drops,scale:int=2) -> void:
	_colors=colors
	_scale=scale
	_image=Image.create_empty(SIDE*scale,SIDE*scale,false,Image.FORMAT_RGBA8)
	_clear()
	texture=ImageTexture.create_from_image(_image)

func _clear() -> void:
	_image.fill(Color.TRANSPARENT)

func _keep() -> void:
	_snapshot=_image.duplicate()

func _recover() -> void:
	_image=_snapshot

func _finish() -> void:
	_snapshot=null
	_preview=false
	_single_tip=false
	_current={}
	_at=0
	_length=0.0

func _reset() -> void:
	_clear()
	_marks=[]
	_count=0
	_finish()

func _compatible(records:Array,petals:int) -> bool:
	if _petals!=petals or records.size()<_count:return false
	if not is_same(records,_marks):
		for i in _count:
			if not is_same(_marks[i],records[i]):return false
	return true

# 先沿原笔迹插值再镜像。若先折两个端点再连线，跨过多道镜缝会被画成错误的捷径。
static func trace(a:Vector2,b:Vector2,petals:int,start:float) -> PackedVector3Array:
	var distance:=a.distance_to(b)
	var steps:=maxi(1,ceili(distance/STEP))
	var points:=PackedVector3Array()
	for i in range(1,steps+1):
		var t:=float(i)/steps
		var point:=Layout.folded(a.lerp(b,t),petals)
		points.append(Vector3(point.x,point.y,start+t*distance))
	return points

func _dab(target:Image,mark:Dictionary,p:Vector2,distance:float) -> void:
	var nib:=_colors.tip(mark.tool,mark.hue,distance,_scale,mark.path.size()==1)
	var center:=Vector2i(((p+Vector2.ONE*MARGIN)*_scale).round())
	target.blend_rect(nib,Rect2i(Vector2i.ZERO,nib.get_size()),center-nib.get_size()/2)

func _plot(p:Vector2,distance:float) -> void:
	_dab(_image,_current,p,distance)

func _append() -> void:
	var path:PackedVector2Array=_current.path
	if _at==0:
		_single_tip=path.size()==1
		_plot(Layout.folded(path[0],_petals),0.0)
	else:
		var a:=path[_at-1]
		var b:=path[_at]
		for p in trace(a,b,_petals,_length):_plot(Vector2(p.x,p.y),p.z)
		_length+=a.distance_to(b)
	_at+=1

func _sync_ink(records:Array,petals:int,pending:Dictionary,budget_us:int) -> bool:
	var end:=Time.get_ticks_usec()+budget_us
	var changed:=false
	if not _compatible(records,petals):
		_reset()
		changed=true
	_petals=petals
	_marks=records
	# 仍按着手指时只备份这一笔之前的扇面。拖动印章、取消和滑离随时可恢复。
	if not _current.is_empty():
		var next:Dictionary=records[_count] if _count<records.size() else pending
		# 一个点用带高光的圆墨滴。开始拉线后重画起点，让整条线粗细和重开时一致。
		var start_line:bool=_preview and _single_tip and _current.path.size()>1
		if not is_same(_current,next) or start_line:
			if _preview:
				_recover()
				_finish()
			else:
				_reset()
				_marks=records
			changed=true
	while _count<records.size() or not pending.is_empty():
		var preview:=_count==records.size()
		if _current.is_empty():
			_preview=preview
			if preview:_keep()
			_current=pending if preview else records[_count]
		if _at<_current.path.size():
			_append()
			changed=true
		if _at>=_current.path.size():
			if preview:break
			_count+=1
			_finish()
		if budget_us>0 and Time.get_ticks_usec()>=end:break
	settled=_count==records.size() and (pending.is_empty() or (is_same(pending,_current) and _at==pending.path.size()))
	return changed

func _front(has_beads:bool) -> void:
	_glass=_image.duplicate() if has_beads else _image

func _place(mark:Dictionary,p:Vector2) -> void:
	_dab(_glass,mark,p,0.0)

func _bead(mark:Dictionary) -> void:
	var p:=Layout.loose(mark.path[0],_angle,mark.tool)
	_place(mark,Layout.folded(p,_petals))

func sync(records:Array,petals:int,pending:Dictionary,budget_us:int,angle:float=0.0) -> bool:
	# 后片增量画墨迹，前片摆放玻璃珠和花叶。拨筒和移动珠子时不重画整张画。
	var changed:=not is_same(records,_original)
	if changed:
		_original=records
		_ink=[]
		_ornaments=[]
		for mark in records:
			if mark.tool<2:_ink.append(mark)
			else:_ornaments.append(mark)
	var held:bool=not pending.is_empty() and pending.tool>=2
	var wet:Dictionary={} if held else pending
	if _sync_ink(_ink,petals,wet,budget_us):changed=true
	if held and not is_same(_held,pending):changed=true
	if not held and not _held.is_empty():changed=true
	_held=pending if held else {}
	var loose:bool=held or not _ornaments.is_empty()
	if loose and _angle!=angle:changed=true
	_angle=angle
	if not changed:return false
	_front(loose)
	for mark in _ornaments:_bead(mark)
	if held:_bead(_held)
	return true

func upload() -> void:
	texture.update(_glass)
