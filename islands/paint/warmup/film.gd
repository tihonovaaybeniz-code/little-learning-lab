extends RefCounted
## 回放按每笔的真实形状走，笔与笔之间停一小下，再移到下一笔的起点。减动时改由小手拨动。
const Page := preload("res://paint/warmup/page.gd")
const Mark := preload("res://paint/warmup/mark.gd")
const GAP := 57.0
var page: Page
var demo := false
var running := false
var ratio := 0.0
var duration := 0.0
var weights := PackedFloat32Array()
var total := 0.0
var index := 0
var value := 0.0
var passed := 0
var at := Vector2.ZERO
var heading := Vector2.RIGHT
var steps := 1

func open(sheet:Page,motion:bool,brush:int) -> void:
	# 看示范用临时画页承载路线，绝不会改动飞行图、撤回栈或真实存档。
	demo=sheet.strokes.is_empty()
	if demo:
		page=Page.new()
		page.route=sheet.route
		var example:=Mark.new()
		example.trace(brush,sheet.route.path,sheet.route,0)
		page.strokes.append(example)
	else:page=sheet
	weights.clear()
	total=0.0
	for mark in page.strokes:
		weights.append(total)
		total+=mark.length+GAP
	duration=clampf(total/255.0,2.4,28.0)
	steps=clampi(ceili(total/155.0),2,20)
	seek(0.0)
	running=motion

func close() -> void:
	page=null
	demo=false
	running=false
	weights.clear()

func seek(t:float) -> void:
	ratio=clampf(t,0.0,1.0)
	var now:=total*ratio
	index=clampi(weights.bsearch(now,false)-1,0,weights.size()-1)
	var mark:Mark=page.strokes[index]
	value=clampf(now-weights[index],0.0,mark.length)
	at=mark.along(value)
	heading=mark.tangent(value)
	passed=mark.gates_at(value,page.route)
	if ratio>=1.0:running=false

func tick(dt:float) -> void:
	if running:seek(ratio+dt/duration)

func toggle(motion:bool) -> void:
	if ratio>=1.0:seek(0.0)
	if motion:
		running=not running
	else:
		running=false
		seek(minf(1.0,(floorf(ratio*steps+0.00001)+1.0)/steps))
