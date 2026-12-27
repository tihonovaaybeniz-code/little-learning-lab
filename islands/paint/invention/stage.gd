extends Node2D
## 一扇透明的正交舞台容纳全部实物。画桌静止后既不重传颜料，也不重复绘制三维场景。
const Layout := preload("res://paint/invention/layout.gd")
const Craft := preload("res://paint/invention/craft.gd")
const Ideas := preload("res://paint/invention/ideas.gd")
const Raster := preload("res://paint/invention/raster.gd")
const Drops := preload("res://paint/invention/drops.gd")
const METAL := preload("res://paint/duet/metal.gdshader")
const PRISM := preload("res://paint/invention/prism.gdshader")
const DEFAULTS := [4,1,3,2,0,1]
const LIGHTS := [Vector3(1.0,0.82,0.43),Vector3(0.6,0.64,1.0),Vector3(0.47,0.94,1.0)]
var _port:SubViewport
var _face:Sprite2D
var _metal:=ShaderMaterial.new()
var _source:=Raster.new()
var _colors:=Drops.new()
var _glass:ShaderMaterial
var _end:ShaderMaterial
var _frame:Node3D
var _token:MeshInstance3D
var _desk:Node3D
var _tube:Node3D
var _beads:MeshInstance3D
var _dial:MeshInstance3D
var _lamp:MeshInstance3D
var _tools:=[]
var _album:Node3D
var _thumbs:=[]
var _selected:={}
var _mesh:={}
var _dirty:=true
var _building:=true
var _queued:=true
var _slow:=false
var _miss:=0
var _elapsed:=0.0

func mount() -> void:
	if DisplayServer.get_name()=="headless" or _port!=null:return
	_port=SubViewport.new()
	_port.own_world_3d=true
	_port.transparent_bg=true
	_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_port.msaa_3d=Viewport.MSAA_2X
	add_child(_port)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Layout.PAPER.size.y
	camera.position=Vector3(0,0,960)
	camera.near=200
	camera.far=1800
	_port.add_child(camera)
	camera.current=true
	_face=Sprite2D.new()
	_face.position=Layout.PAPER.get_center()
	_face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_face.texture=_port.get_texture()
	add_child(_face)
	_metal.shader=METAL
	_source.mount(_colors)
	_glass=_prism(_source)
	_end=_prism(_source,true)
	_build()
	visibility_changed.connect(refresh)
	get_viewport().size_changed.connect(_resize)
	_resize()
	tick(0.0)

func _resize() -> void:
	if _port==null:return
	var screen:=DisplayServer.window_get_size()
	var density:=minf(screen.x/1280.0,screen.y/720.0)
	var k:=1.15 if density>1.5 else (1.0 if density>=0.86 else 0.84)
	if _slow:k=0.75
	_port.size=Vector2i((Layout.PAPER.size*k).round())
	_face.scale=Layout.PAPER.size/Vector2(_port.size)
	refresh()

func _prism(source:Raster,small:bool=false) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=PRISM
	mat.set_shader_parameter("pigment",source.texture)
	mat.set_shader_parameter("source_uv",Raster.SOURCE_UV)
	mat.set_shader_parameter("miniature",float(small))
	return mat

func _part(root:Node,mesh:ArrayMesh,face:ShaderMaterial=null) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=_metal if face==null else face
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(item)
	return item

func _group(root:Node) -> Node3D:
	var node:=Node3D.new()
	root.add_child(node)
	return node

func _shape(key:String,value:int) -> ArrayMesh:
	var id:=key+str(value)
	if not _mesh.has(id):
		match key:
			"wheel":_mesh[id]=Craft.wheel(value).mesh()
			"lamp":_mesh[id]=Craft.lamp(value).mesh()
			"frame":_mesh[id]=Craft.accents(value).mesh()
			"brush":_mesh[id]=Craft.tool(value/6,Layout.SWATCH[value%6]).mesh()
	return _mesh[id]

func _choose(part:MeshInstance3D,key:String,value:int) -> void:
	# 切换颜色和瓣数时复用同一只玩具，不在转动过程中反复生成几何。
	if _selected.get(part,-1)==value:return
	_selected[part]=value
	part.mesh=_shape(key,value)

func _build() -> void:
	_frame=_group(_port)
	_desk=_group(_port)
	_album=_group(_port)
	_part(_frame,Craft.rim().mesh())
	_part(_frame,Craft.lens().mesh(),_glass)
	_token=_part(_frame,null)
	_part(_desk,Craft.saddle().mesh()).position=Craft.at(Layout.TUBE,-45)
	_tube=_group(_desk)
	_part(_tube,Craft.barrel().mesh())
	_beads=_part(_tube,Craft.beads().mesh())
	var inset:=_part(_tube,Craft.lens(true).mesh(),_end)
	inset.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.23),Vector3(0,0,126))
	var base:=Craft.base().mesh()
	_part(_desk,base).position=Craft.at(Layout.DIAL)
	_part(_desk,base).position=Craft.at(Layout.LAMP)
	_dial=_part(_desk,null)
	_lamp=_part(_desk,null)
	for i in 6:_tools.append(_part(_desk,null))

func _build_album() -> void:
	if not _thumbs.is_empty():return
	var frame:=Craft.rim(true).mesh()
	var lens:=Craft.lens(true).mesh()
	for i in 8:
		var holder:=_group(_album)
		holder.visible=false
		var plate:=Raster.new()
		plate.mount(_colors,1)
		var shader:=_prism(plate,true)
		_part(holder,frame)
		_part(holder,lens,shader)
		var example:=Ideas.sample(i) if i<4 else {}
		_thumbs.append({"holder":holder,"plate":plate,"face":shader,"example":example,"pending":false,"record":{}})

static func place(p:Vector2,angle:float,k:float=1.0) -> Transform3D:
	return Transform3D(Craft.turn(-deg_to_rad(angle)).scaled(Vector3.ONE*k),Craft.at(p))

static func theatre(angle:float,t:float) -> Transform3D:
	# 成品微微抬起，再落回正面。孩子拿住时立即回到正面，拨动不受镜头影响。
	var v:=clampf(t,0.0,1.0)
	var wave:=pow(sin(PI*v),2.0)
	var yaw:=0.25*wave*sin(TAU*v+0.85)
	var pitch:=-0.13*wave
	var pose:=place(Layout.STAGE,angle,Layout.ZOOM)
	pose.basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)*pose.basis
	return pose

func _settings(face:ShaderMaterial,count:int,light:int,opening:float=1.0,shine:float=0.0) -> void:
	face.set_shader_parameter("half_wedge",PI/count)
	face.set_shader_parameter("light_kind",float(light))
	face.set_shader_parameter("opening",opening)
	face.set_shader_parameter("shimmer",shine)

func _apply(game) -> void:
	var editing:bool=game.page=="edit"
	var reading:bool=game.page in ["book","ask"]
	_desk.visible=editing
	_frame.visible=not reading
	_album.visible=reading
	if reading:
		_metal.set_shader_parameter("lit",0.0)
		return
	var data:Dictionary=game.visible_sheet()
	var petals:int=game.mirror_count()
	var angle:float=game.turn()
	var shine:float=sin(PI*game.twinkle/game.RIPPLE)
	_metal.set_shader_parameter("lamp",LIGHTS[data.light])
	_metal.set_shader_parameter("lit",0.35 if editing else 0.78)
	var t:float=1.0 if game.hand.tag=="spin" and game.hand.moving else game.loop_time/game.DURATION
	_frame.transform=place(Layout.EYE,angle) if editing else theatre(angle,t)
	_choose(_token,"frame",petals)
	var open:float=1.0 if editing else game.spin_progress()
	_settings(_glass,petals,data.light,open,shine)
	if not editing:return
	var pressed:String=game.selected()
	# 正面画纸、筒身、筒口小镜以各自正确的局部正轴转动。
	var basis:=Craft.tube_basis()*Craft.turn(-deg_to_rad(angle))
	_tube.transform=Transform3D(basis,Craft.at(Layout.TUBE+Vector2(0,3 if pressed=="tube" else 0)))
	_beads.basis=Craft.turn(-deg_to_rad(Layout.slip(angle,2)))
	_settings(_end,petals,data.light)
	_choose(_dial,"wheel",petals)
	_dial.transform=place(Layout.DIAL,360.0*game.dial_position()/Layout.PETALS.size(),0.955 if pressed=="dial" else 1.0)
	_choose(_lamp,"lamp",data.light)
	_lamp.transform=place(Layout.LAMP,0.0,0.95 if pressed=="lamp" else 1.0)
	for i in 6:
		var hue:int=data.hue if data.tool==i else DEFAULTS[i]
		_choose(_tools[i],"brush",i*6+hue)
		var down:=pressed=="tool"+str(i)
		_tools[i].transform=place(Layout.brush(i)+Vector2(0,-14 if down else -18),0.0,1.11 if data.tool==i else 1.0)

func _paint(game) -> bool:
	var sheet:Dictionary=game.visible_sheet()
	var pen=game.hand
	var wet:Dictionary=pen.wet if pen.armed and game.page=="edit" else {}
	var records:Array=sheet.marks if wet.is_empty() else pen.base
	var changed:=_source.sync(records,game.mirror_count(),wet,1500 if _slow else 2200,game.turn())
	_building=not _source.settled
	if changed:_source.upload()
	return changed

func _album_item(game,i:int) -> Dictionary:
	var id:=i%4
	if game.page=="ask" and id!=game.book.active:return {}
	if i>=4:return game.book.kept[id]
	var data:Dictionary=game.book.works[id]
	return _thumbs[i].example if data.marks.is_empty() else data

func _read(game) -> bool:
	_build_album()
	var changed:=false
	var stop:=Time.get_ticks_usec()+(1900 if _slow else 2900)
	var ask:bool=game.page=="ask"
	_building=false
	for i in 8:
		var thumb:Dictionary=_thumbs[i]
		var data:=_album_item(game,i)
		var holder:Node3D=thumb.holder
		if data.is_empty():
			holder.visible=false
			continue
		var point:=Layout.mini(i%4) if i>=4 else Layout.slot(i)
		if ask:point=Vector2(Layout.ASK["stay" if i>=4 else "replace"].get_center().x,338)
		var scale_:float=Craft.MINI if i>=4 and not ask else Craft.SMALL
		holder.transform=place(point,data.angle,scale_)
		_settings(thumb.face,data.petals,data.light)
		if not is_same(thumb.record,data):
			thumb.record=data
			thumb.pending=true
		holder.visible=not thumb.pending
		if not thumb.pending:continue
		var left:=stop-Time.get_ticks_usec()
		if left<=0:
			_building=true
			continue
		var raster:Raster=thumb.plate
		raster.sync(data.marks,data.petals,{},left,data.angle)
		if raster.settled:
			raster.upload()
			thumb.pending=false
			holder.visible=true
			changed=true
		else:_building=true
	return changed

func refresh() -> void:
	_dirty=true

func tick(dt:float) -> void:
	if _port==null:return
	_elapsed+=dt
	if not _dirty and not _building and not _queued:return
	if not _slow:
		_miss=clampi(_miss+(2 if dt>0.041 else -1),0,22)
		if _miss>=18:
			_slow=true
			_port.msaa_3d=Viewport.MSAA_DISABLED
			_resize()
	var game=get_parent()
	if _dirty:
		_apply(game)
		_queued=true
	if _dirty or _building:
		if _album.visible:
			if _read(game):_queued=true
		elif _paint(game):_queued=true
		_dirty=false
	if _queued and (not _slow or _elapsed>=0.033):
		_port.render_target_update_mode=SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
		_queued=false
		_elapsed=0.0

func pause() -> void:
	if _port!=null:_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_dirty=true
