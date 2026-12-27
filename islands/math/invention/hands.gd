extends RefCounted
## 只处理主控转交的那一根手指。按下和移动都不动存档，抬手时才生成一次可执行操作。
const Train=preload("res://math/invention/train.gd")
const Layout=preload("res://math/invention/layout.gd")
const Work=preload("res://math/invention/work.gd")
const DRAG:=19.0
const SLIP:=30.0
const TURN:=.55
var id:=""
var start:=Vector2.ZERO
var finger:=Vector2.ZERO
var dragging:=false
var size:=0
var source:=-1
var over:=-1
var preview:={}
var angle:=0.0
var old_arm:=Vector2.ZERO

func clear() -> void:
	id=""
	dragging=false
	source=-1
	size=0
	over=-1
	preview={}
	angle=0
	old_arm=Vector2.ZERO

func down(ui:Layout,run:Work,atlas:bool,p:Vector2) -> void:
	if not id.is_empty():return
	id=ui.hit(p,run.train.sizes,atlas)
	start=p
	finger=p
	if id.begins_with("pick/"):size=int(id.get_slice("/",1))
	elif id.begins_with("slot/"):
		source=int(id.get_slice("/",1))
		size=run.slots[source]
	elif id=="crank":old_arm=p-ui.centers[0]

static func trial(run:Work,slot:int,gear:int,from:int=-1) -> Dictionary:
	var row:=run.slots.duplicate()
	if from>=0:row[from]=row[slot]
	row[slot]=gear
	var tested:=Train.assemble(run.card,row)
	return {"slot":slot,"row":row,"train":tested,"issue":tested.issue}

func _turn(ui:Layout,run:Work,p:Vector2) -> void:
	var center:Vector2=ui.centers[0]
	var arm:=p-center
	var radius:=ui.radius(0,run.card.fixed[0])
	if arm.length()>radius+minf(44,radius*.54):
		clear()
		return
	# 手指穿过圆心时极角不连续，不把横穿一条直线当作转了半圈。
	var safe:=maxf(12,radius*.15)
	if arm.length()>=safe and old_arm.length()>=safe:
		var part:=old_arm.angle_to(arm)
		if absf(part)<=1.86:angle=clampf(angle+part,-TAU*.965,TAU*.965)
	old_arm=arm
	if absf(angle)>=TURN or start.distance_to(p)>DRAG:dragging=true

func move(ui:Layout,run:Work,atlas:bool,p:Vector2) -> void:
	if id.is_empty():return
	if not p.is_finite() or not Layout.PORT.has_point(p):
		clear()
		return
	finger=p
	if id=="crank":
		_turn(ui,run,p)
		return
	if size>0:
		if p.distance_to(start)>DRAG:dragging=true
		if dragging:
			var target:=ui.target(p,run.train.sizes)
			if target!=over:
				over=target
				preview=trial(run,over,size,source) if over>=0 and over!=source else {}
			return
	if p.distance_to(start)>SLIP or ui.hit(p,run.train.sizes,atlas)!=id:clear()

func release(ui:Layout,run:Work,atlas:bool,p:Vector2) -> Dictionary:
	# Android 低帧率下可能只收到 down / up，最后的坐标也要参与判定。
	move(ui,run,atlas,p)
	var result:={}
	if id=="crank":
		if not dragging:result={"action":"turn","way":run.hand,"part":0.0}
		elif absf(angle)>=TURN:result={"action":"turn","way":int(signf(angle)),"part":absf(angle)/TAU}
	elif dragging:
		if not preview.is_empty():result={"action":"fit","test":preview}
		elif source>=0 and ui.hit(p,run.train.sizes,atlas).begins_with("pick/"):
			result={"action":"fit","test":trial(run,source,0)}
	elif not id.is_empty():result={"action":"tap","id":id}
	clear()
	return result

func ghost(ui:Layout) -> Vector2:
	var r:float=(Train.RADII[size]+Train.ADDENDUM)*ui.scale+4
	var aim:=finger-Vector2(0,22)
	if over>=0 and not preview.is_empty():aim=ui.centers[ui.card.fixed.size()+over]
	# 指尖盖住中心时把轮子略往上提。整只玩具始终留在主控栏下方。
	return Vector2(clampf(aim.x,r,1280-r),clampf(aim.y,Layout.PORT.position.y+r,720-r))
