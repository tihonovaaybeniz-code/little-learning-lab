extends RefCounted
## 只挂一个透明正交视口。滑道切换只换网格，鸭群只更新实例矩阵，静止时不请求三维帧。
const Cabinet=preload("res://math/warmup/cabinet.gd")
const Flock=preload("res://math/warmup/flock.gd")
const Layout=preload("res://math/warmup/layout.gd")
const Book=preload("res://math/warmup/book.gd")
const Hands=preload("res://math/warmup/hands.gd")
const Ride=preload("res://math/warmup/ride.gd")
const Rails=preload("res://math/warmup/rails.gd")
const Ribbon=preload("res://math/warmup/ribbon.gd")
const MOLD:=[
	[39.0,5.0,8.0,-16.0,0x19618c],
	[38.0,6.0,2.0,-9.0,0x9eefe3],
	[34.0,7.0,0.0,0.0,0x36bfd1],
	[25.0,5.0,0.0,9.0,0x245d94]
]
const PAINT:=0xffb72c
const STEP:=1.0/30.0
var port:SubViewport
var lens:Camera3D
var base:=Cabinet.new()
var flock:=Flock.new()
var rail:Array[MultiMeshInstance3D]=[]
var cache:={}
var requests:=0
var changes:=0
var _number:=-1
var _signature:=[]
var _elapsed:=0.0

func setup(host:Node) -> void:
	if not host.is_inside_tree():return
	port=SubViewport.new()
	port.size=Vector2i(Layout.PORT.size)
	port.transparent_bg=true
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(port)
	lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.size=Layout.PORT.size.y
	lens.near=30
	lens.far=3000
	port.add_child(lens)
	lens.transform=Transform3D(Cabinet.FACE,Cabinet.surface(Layout.PORT.get_center(),1550))
	lens.current=true
	base.build(port)
	flock.build(port,base)
	for row in MOLD:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.instance_count=1
		batch.set_instance_transform(0,Transform3D(Cabinet.FACE,Cabinet.surface(Cabinet.FOCUS+Vector2(0,row[2]),row[3])))
		batch.set_instance_custom_data(0,_glaze(row[4]))
		var layer:=MultiMeshInstance3D.new()
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.multimesh=batch
		layer.material_override=base._clay
		port.add_child(layer)
		rail.append(layer)

static func _glaze(tint:int) -> Color:
	var color:=Color.hex((tint<<8)|255)
	color.a=.65
	return color

func _lay(track:Rails) -> void:
	if _number==track.number:return
	_number=track.number
	if not cache.has(_number):
		if cache.size()>=3:cache.erase(cache.keys()[0])
		var pieces:=[]
		for row in MOLD:pieces.append(Ribbon.new().build(track,row[0],row[1]))
		cache[_number]=pieces
		changes+=1
	for i in rail.size():rail[i].multimesh.mesh=cache[_number][i]

func update(book:Book,hands:Hands,ride:Ride) -> void:
	var carrying:=hands.dragging and hands.id!="slide"
	var signature:=[book.number,book.listening,book.ready(),book.pond(),ride.kind,ride.elapsed,
		hands.point if carrying else Vector2.ZERO,hands.id if carrying else ""]
	if signature==_signature:return
	_signature=signature
	_elapsed=0
	requests+=1
	if port==null:return
	if _number<0 or not book.listening:_lay(book.track())
	for layer in rail:layer.visible=not book.listening
	rail[-1].multimesh.set_instance_custom_data(0,_glaze(PAINT if book.ready() else MOLD[-1][4]))
	flock.update(book,hands,ride)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(dt:float,book:Book,hands:Hands,ride:Ride) -> void:
	_elapsed+=dt
	if _elapsed>=STEP or not ride.active():update(book,hands,ride)

func draw(canvas) -> void:
	if port!=null:canvas.draw_texture_rect(port.get_texture(),Layout.PORT,false)

func release() -> void:
	base.reset()
	flock.reset()
	if is_instance_valid(port):port.queue_free()
	rail.clear()
	cache.clear()
	base._molds.clear()
	_signature.clear()
	port=null
	lens=null
