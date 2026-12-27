extends RefCounted
## 封面绕左铰链开合，内页另有一张可以正反卷曲的活动叶。基础视角始终不动。
const Press := preload("res://islets/folio/press.gd")
const Leaf := preload("res://islets/folio/leaf.gd")
const Boards := preload("res://islets/folio/boards.gd")
const Folds := preload("res://islets/folio/folds.gd")
const WASH := preload("res://islets/folio/wash.gdshader")
const PAPER := preload("res://islets/folio/paper.gdshader")
# 共用程序，材料各自持有角度与折叠进度。桌面影子继续用独立的透明材质。
const INK := PAPER
const ORIGAMI := PAPER
const CENTER := Press.CENTER
const LENS := Press.LENS
const PIVOT := Vector3(0,0,9)
const MIRROR := Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
var _left:Node3D
var _crest:MeshInstance3D
var _jacket:ShaderMaterial
var _shadow:ShaderMaterial
var _sheets:Array[ShaderMaterial] = []
var _turning:MeshInstance3D
var _flaps:MeshInstance3D
var _tilt := -1.0
var _stroke := -1.0
var _tips := Vector2(-1,-1)

func _cloth(parent:Node3D,shape:Mesh) -> MeshInstance3D:
	var cover := Press.attach(parent,shape,INK)
	cover.material_override.set_shader_parameter("cloth",true)
	return cover

func mount(parent:Node3D,subject:String,ground:String,accent:int,second:int) -> void:
	var felt := Boards.fabric(subject,accent)
	var tone := Press.dye(accent)
	_shadow = Press.attach(parent,Boards.desk_shadow().mesh(),WASH).material_override
	_cloth(parent,Boards.spine(felt).mesh())
	var jacket := Boards.board(felt).mesh()
	var paper := Leaf.arrays(false).mesh()
	for side in [-1,1]:
		var half := Node3D.new()
		parent.add_child(half)
		var board := _cloth(half,jacket)
		var page := Press.attach(half,paper,PAPER)
		var ink:ShaderMaterial = page.material_override
		ink.set_shader_parameter("petal",Vector3(tone.r,tone.g,tone.b))
		_sheets.append(ink)
		if side<0:
			_left = half
			_jacket = board.material_override
			# 封底始终贴桌，封面徽记也只在开书的前半段提交。
			_crest = Press.attach(half,Boards.crest(subject,felt).mesh(),INK)
			_crest.material_override = _jacket
	_turning = Press.attach(parent,Leaf.arrays().mesh(),PAPER)
	_turning.extra_cull_margin = Leaf.WIDTH+16.0
	_turning.material_override.set_shader_parameter("axis_y",Leaf.AXIS_Y)
	_turning.material_override.set_shader_parameter("arc",Vector3(Leaf.TWIST,Leaf.CURL,Leaf.WIDTH))
	_turning.material_override.set_shader_parameter("petal",Vector3(tone.r,tone.g,tone.b))
	_flaps = Press.attach(parent,Folds.build(ground,felt,tone,Press.dye(second)).mesh(),ORIGAMI)
	_flaps.material_override.set_shader_parameter("origami",true)
	_flaps.extra_cull_margin = 72.0
	for i in 3:
		_flaps.material_override.set_shader_parameter(["left_pin","right_pin","head_pin"][i],Folds.PINS[i])

static func hinge(angle:float) -> Transform3D:
	var axis := Basis(Vector3.UP,angle)
	return Transform3D(axis*MIRROR,PIVOT-axis*PIVOT)

func show_at(cover:float,progress:float,direction:int,blossom:float,cheer:float,page:int) -> void:
	# 第一幕无前页，第三幕无后页。卷角只提示真实可用方向，收起后再掀动整张纸。
	var unfurl := smoothstep(0.45,0.87,blossom)
	for i in 2:
		var available := page>0 if i==0 else page<2
		var amount := unfurl if available else 0.0
		if amount!=_tips[i]:
			_tips[i] = amount
			_sheets[i].set_shader_parameter("dogear",Vector3(Leaf.CREASE,Leaf.ROLL_RADIUS,amount))
	if cover!=_tilt or progress!=_stroke:
		_tilt = cover
		_stroke = progress
		_turn(cover*PI,progress*PI,direction)
	_flaps.visible = blossom>0.0
	if _flaps.visible:
		_flaps.material_override.set_shader_parameter("spread",Folds.progression(blossom))
		_flaps.material_override.set_shader_parameter("pulse",sin(PI*cheer) if cheer>0.0 else 0.0)

func _turn(cover:float,angle:float,direction:int) -> void:
	_left.transform = hinge(cover)
	_crest.visible = cover>PI*0.48
	_jacket.set_shader_parameter("angle",cover)
	_shadow.set_shader_parameter("left_width",maxf(0.024,cos(cover)))
	_turning.visible = angle>0.00001 and angle<PI-0.00001
	var span := Vector4.ZERO
	var shade := Vector4.ZERO
	if _turning.visible:
		_turning.transform = Transform3D(MIRROR if direction<0 else Basis.IDENTITY,Vector3.ZERO)
		_turning.material_override.set_shader_parameter("pose",Vector3(angle,direction,1))
		var top := Leaf.shadow_points(angle,direction,0.0)
		var bottom := Leaf.shadow_points(angle,direction,1.0)
		var mid := Leaf.shadow_points(angle,direction,0.5)
		var correction := 4.0*mid-2.0*(top+bottom)
		span = Vector4(top.x,top.y,bottom.x,bottom.y)
		var lift := sin(angle)
		shade = Vector4(5.5+43.0*lift,0.205*sqrt(lift),correction.x,correction.y)
	elif cover>0.0:
		var reach := maxf(0.0,Boards.OUTER*(sin(cover)*Leaf.LIGHT-cos(cover)))
		span = Vector4(-6,reach,-6,reach)
		shade = Vector4(10.0+35.0*sin(cover),0.27*smoothstep(0.0,82.0,reach),0,0)
	for i in 2:
		var part := _sheets[i]
		part.set_shader_parameter("pose",Vector3(0,i*2-1,cos(cover) if i==0 else 1.0))
		part.set_shader_parameter("limits",span)
		part.set_shader_parameter("shade",Vector4.ZERO if i==0 and cover>0.0 else shade)
