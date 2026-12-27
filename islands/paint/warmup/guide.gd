extends "res://paint/duet/icons.gd"
## 小手沿真实路线示范到下一扇门。减动只保留静止手势、方向和醒目的落点。
const Desk := preload("res://paint/warmup/layout.gd")
const Ribbon := preload("res://paint/warmup/ribbon.gd")
const MINT := Color("#169F9C")
const PINK := Color("#E4466D")
var _key := []

func refresh(g) -> void:
	var state:=[g.cue,g.cue_left if g.motion else 0.0,g.mode,g.selected()]
	if _key==state:return
	_key=state
	queue_redraw()

func _finger(p:Vector2,angle:float,deck:bool=false) -> void:
	var radius:=23.0+2.5*sin(angle*4.0)
	draw_arc(p,radius,0,TAU,36,WHITE,6.0,true)
	draw_arc(p,radius,0,TAU,36,PINK,3.0,true)
	var at:=p+Vector2(10,28-3.0*sin(angle*4.0))
	at.y=clampf(at.y,130.0,683.0 if deck else 550.0)
	glyph("hand",at,32.0,WHITE)

func _draw() -> void:
	var g=get_parent().get_parent()
	if g==null or g.hub==null or g.cue.is_empty() or not g.hand.tag.is_empty():return
	var t:float=g.HINT_LENGTH-g.cue_left if g.motion else 0.0
	if g.cue=="start" and g.mode=="fly":
		var route=g.current().route
		var ratio:=smoothstep(0.0,1.0,clampf((fmod(t,2.8)-0.25)/1.94,0.0,1.0)) if g.motion else 0.10
		var q:=Ribbon.guide_point(route,g.head(),g.passed(),ratio)
		if route.gates.is_empty():
			for i in 20:
				var dot:=Ribbon.guide_point(route,g.head(),g.passed(),i/19.0)
				blob(dot,5.4,WHITE)
				blob(dot,3.8,MINT)
		_finger(q.clamp(Vector2(44,139),Vector2(1236,536)),t)
		return
	var buttons:Dictionary=Desk.FLY if g.mode=="fly" else Desk.WATCH
	if not buttons.has(g.cue):return
	var center:Vector2=buttons[g.cue].get_center()
	_finger(center-Vector2(0,16),t,true)
