extends Node2D
## 整个活动只有一张透明三维视口。笔迹与手势共用正交投影，海湾按真实前后位置调整比例、雾色和投影。
const Friends = preload("res://paint/voyage/friends.gd")
const Water = preload("res://paint/voyage/water.gd")
const Reef = preload("res://paint/voyage/reef.gd")
const Diver = preload("res://paint/voyage/diver.gd")
const STONE = Diver.COAT
var port: SubViewport
var camera: Camera3D
var _texture: ViewportTexture
# 三维相机、纹理、采样比例不变。画室只合成围住伙伴和脚下阴影的矩形。
const DESK := Rect2(229,114,796,487)
var _display := Water.VIEW
var _drawing := []
var _live := {}
var _site := -1
var _moving := -1
var _wake := -1.0
var star
var group := []
var rock: MeshInstance3D
var gift: MeshInstance3D
var scene: ShaderMaterial
var _disc: ArrayMesh
var _models := {}
var _sites := {}
var _dirty := true
var _age := 0.0
var _before := ""
var _motion := true
var _interval := 1.0/30.0
var _slow := 0
var _uploads := false
var _until := 0
var _last := 0

# 只共用程序。水色、潮汐和礼物反馈属于独立材质，绝不改变伙伴的笔迹或关节。
static func _reef_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader=STONE
	material.set_shader_parameter("seabed",true)
	material.set_shader_parameter("water_color",Vector3(0.15,0.67,0.77))
	return material

func mount() -> void:
	if DisplayServer.get_name()=="headless" or port!=null:return
	port=SubViewport.new()
	port.transparent_bg=true
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	port.msaa_3d=Viewport.MSAA_2X
	add_child(port)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=Water.VIEW.size.y
	camera.near=80.0
	camera.far=2400.0
	camera.transform=Transform3D(Basis.IDENTITY,Vector3(0,0,1200))
	port.add_child(camera)
	camera.current=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_texture=port.get_texture()
	_resize()
	_disc=Diver.disc()
	star=Diver.new()
	star.mount(port,_disc,false)
	scene=_reef_material()
	rock=MeshInstance3D.new()
	gift=MeshInstance3D.new()
	for item in [rock,gift]:
		item.material_override=scene
		item.extra_cull_margin=42.0
		port.add_child(item)
		item.hide()
	if is_inside_tree():get_viewport().size_changed.connect(_resize)
	visibility_changed.connect(invalidate)

func _resize() -> void:
	var sizes := DisplayServer.window_get_size()
	var density := minf(sizes.x/1280.0,sizes.y/720.0)
	# 不随超高清设备无限增加像素。屏幕较小或持续慢帧时减轻离屏绘制负担。
	var factor := (1.10 if density>1.42 else 1.0) if _interval<0.045 else 0.80
	if density<0.98:factor=minf(factor,0.85)
	port.size=Vector2i((Water.VIEW.size*factor).round())
	invalidate()

func invalidate() -> void:
	_drawing=[]
	changed()
	queue_redraw()

static func source(area: Rect2, resolution: Vector2i) -> Rect2:
	var ratio := Vector2(resolution)/Water.VIEW.size
	return Rect2((area.position-Water.VIEW.position)*ratio,area.size*ratio)

func _draw() -> void:
	if _texture!=null:draw_texture_rect_region(_texture,_display,source(_display,port.size))

func changed() -> void:
	_dirty=true

func _actor(index: int):
	while group.size()<=index:
		var child := Diver.new()
		child.mount(port,_disc,true)
		group.append(child)
	return group[index]

func _form(work: Dictionary, small: bool) -> ArrayMesh:
	var key: int=work.kind*2+(1 if small else 0)
	if not _models.has(key):
		var model := Friends.new()
		model.make(work.kind,true,small)
		_models[key]=model.bake()
	return _models[key]

func _land(site: int, interactive: bool) -> ArrayMesh:
	var key := site*2+(1 if interactive else 0)
	if not _sites.has(key):
		var model := Reef.new()
		model.make(site,interactive)
		_sites[key]=model.bake()
	return _sites[key]

func _wear(actor, work: Dictionary, pending: Dictionary = {}) -> void:
	if actor.ready_for(work,pending):return
	if actor.set_form(_form(work,actor.small),work,pending,_until):_uploads=true

func _sea(g) -> void:
	var water=g.water
	var move: bool=g.hub.motion
	var site: int=water.place
	var wake: float=water.ripple/1.62 if move else 0.0
	if _site!=site:
		_site=site
		var tint: Color=Reef.WATER[site]
		rock.mesh=_land(site,false)
		gift.mesh=_land(site,true)
		scene.set_shader_parameter("water_color",Vector3(tint.r,tint.g,tint.b))
	if not rock.visible:
		rock.show()
		gift.show()
	if _wake!=wake:
		_wake=wake
		gift.transform=Water.frame(Water.GIFT,1.0+0.14*wake*sin(PI*wake),0.0,0.12*wake*sin(TAU*wake),0.0,224)
		scene.set_shader_parameter("wake",wake)
	scene.set_shader_parameter("tide",water.clock)
	if _moving!=int(move):
		_moving=int(move)
		scene.set_shader_parameter("move",float(_moving))
	var hero := false
	for i in water.crew.size():
		var row: Dictionary=water.crew[i]
		var actor=_actor(i)
		_wear(actor,row.work)
		# 初次跳水沿用画板上最后一帧的高精度笔迹。它落入远处后切到小网格。
		if row.id==water.intro or (i==0 and actor.waiting and is_same(row.work,star_work(g))):
			hero=true
			actor.hide()
			actor=star
			_wear(actor,row.work)
		var mouth := sin(PI*float(row.munch)/0.51) if move else 0.0
		actor.pose(water.pose(row),1.0 if move else 0.0,row.beat,row.blink,mouth,water.clock,site)
	if not hero:star.hide()
	for i in range(water.crew.size(),group.size()):group[i].hide()

func star_work(g) -> Dictionary:
	return g.sketch.data

func _desk(g) -> void:
	rock.hide()
	gift.hide()
	var work: Dictionary=g.current_work()
	var still: bool=g.page=="studio"
	var move: bool=g.hub.motion and not still
	var t: float=g.clock
	var turn: float=g.turn if g.page=="spin" else (0.17*sin(t*1.28) if move else 0.0)
	var pitch: float=g.pitch if g.page=="spin" else (0.08*cos(t*1.32) if move else 0.0)
	if not work.is_empty():
		_wear(star,work,g.sketch.live if still else {})
		var p := Water.BOARD if still else Water.PICKER
		if move:p.y+=4.0*sin(t*1.93)
		var k := 1.0 if still else (0.92 if g.page=="spin" else 0.84)
		var blink := smoothstep(0,1,1-absf(fposmod(t,4.1)-0.11)/0.11) if move else 0.0
		star.pose(Water.frame(p,k,turn,0,pitch),0.59 if move else 0.0,t*3.11,blink,0.0,t)
	else:star.hide()
	var sides: Array=g.nearby if g.page in ["choice","album"] else []
	for n in sides.size():
		var actor=_actor(n)
		var sample: Dictionary=sides[n]
		if sample.is_empty():actor.hide();continue
		_wear(actor,sample)
		var pos := Vector2(203+874*n,367)
		actor.pose(Water.frame(pos,0.31,0.05,0,0,-226),0.36 if move else 0.0,t*2.27,0,0,t,-1,true)
	for n in range(sides.size(),group.size()):group[n].hide()

# 同一帧的触点只汇总一次。笔迹对象相同且没有新采样或长按增粗，就保留原纹理。
func _new_ink(pen) -> bool:
	var live: Dictionary=pen.live
	var state := [pen.revision,live.path.size() if not live.is_empty() else 0,live.get("radius",0.0)]
	if _drawing==state and (live.is_empty() or is_same(live,_live)):return false
	_drawing=state
	_live=live
	return true

func tick(g, dt: float) -> void:
	if port==null:return
	_age+=dt
	var now := Time.get_ticks_msec()
	if g.page!=_before or g.hub.motion!=_motion:
		_before=g.page
		_motion=g.hub.motion
		_display=DESK if g.page=="studio" else Water.VIEW
		invalidate()
		_last=0
	elif _last>0 and now-_last<400 and _interval<0.045 and g.page=="sea" and _motion:
		_slow=clampi(_slow+(1 if now-_last>53 else -1),0,9)
		if _slow==9:
			_interval=1.0/20.0
			_resize()
	_last=now
	if not is_visible_in_tree():return
	var animate: bool=_motion and g.page!="studio" and g.modal.is_empty()
	if not _dirty and not _uploads and (not animate or _age+0.0001<_interval):return
	_dirty=false
	if g.page=="studio" and not _new_ink(g.sketch) and not _uploads:return
	_age=0.0
	_uploads=false
	_until=Time.get_ticks_usec()+2900
	if g.page=="sea":_sea(g)
	else:_desk(g)
	port.render_target_update_mode=SubViewport.UPDATE_ONCE
