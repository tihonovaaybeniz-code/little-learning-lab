extends "res://common/surface.gd"
## 同一轮的小花、果实和萤火虫复用原始矢量画法，移动、摇摆和选中反馈仍按实际帧计算。
const Clay=preload("res://math/clay.gd")
const STYLES:=["orchard","garden","pond","bay","trail"]
const STEPS:=7
var sheet:SubViewport
var texture:ViewportTexture
var painter
var names:Dictionary={}
var entries:=[]
var diameter:=256
var side:=384
var columns:=1
var stamp:=""

static func wants(mode:String) -> bool:
	return mode in STYLES

func install(canvas) -> void:
	painter=Clay.new(self)
	sheet=SubViewport.new()
	sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
	sheet.transparent_bg=true
	sheet.disable_3d=true
	sheet.gui_disable_input=true
	canvas.add_child(sheet)
	sheet.add_child(self)
	texture=sheet.get_texture()

func _add(icon:String,hue:int=0,pose:int=0) -> void:
	var key:=[icon,hue,pose]
	if names.has(key):return
	names[key]=entries.size()
	entries.append(key)

func prepare(b) -> void:
	var key:=str(b.mode,"/",b.stage,"/",b.round_no)
	if stamp==key:return
	stamp=key
	names.clear()
	entries.clear()
	diameter=256
	for p in b.pieces:
		match p.icon:
			"apple","bubble":_add(p.icon,p.color)
			"stem","flower":_add("flower",p.color)
			"fruits":_add("apple",0)
			"mushroom":
				diameter=448
				_add("mushroom",p.color)
			"firefly":
				for pose in STEPS:_add("firefly",0,pose)
			"wing":
				for pose in STEPS:_add("wing",p.color,pose)
	if entries.is_empty():return
	side=roundi(diameter*1.34)
	columns=ceili(sqrt(float(entries.size())))
	sheet.size=Vector2i(side*columns,side*ceili(float(entries.size())/columns))
	sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _origin(i:int) -> Vector2:
	return Vector2(i%columns,i/columns)*side

func _draw() -> void:
	for i in entries.size():
		var data:Array=entries[i]
		var center:=_origin(i)+Vector2.ONE*(side*.5)
		if data[0] in ["firefly","wing"]:
			painter.time=asin(-1.0+2.0*data[2]/(STEPS-1))/(6.0 if data[0]=="firefly" else 5.1)
		painter.sprite(data[0],center,diameter,data[1])

func place(art,icon:String,at:Vector2,d:float,hue:int,angle:float,used:bool) -> bool:
	if used and icon in ["firefly","bubble"]:return false
	var pose:=0
	if icon in ["firefly","wing"]:
		var value:float=sin(art.time*(6.0 if icon=="firefly" else 5.1)) if art.motion else 0.0
		pose=roundi((1+value)*.5*(STEPS-1))
		if icon=="firefly":hue=0
	var index:int=names.get([icon,hue,pose],-1)
	if index<0:return false
	var span:=Vector2.ONE*side
	art.g.draw_set_transform(at,angle,Vector2.ONE*(d/diameter))
	art.g.draw_texture_rect_region(texture,Rect2(-span*.5,span),Rect2(_origin(index),span))
	art.end()
	return true
