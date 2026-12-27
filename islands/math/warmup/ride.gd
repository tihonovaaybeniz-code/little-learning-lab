extends RefCounted
## 页里存的是孩子已经做出的送鸭决定。此处仅把决定演出来，暂停或减动可立即落座。
const Rails=preload("res://math/warmup/rails.gd")
const Layout=preload("res://math/warmup/layout.gd")
const INTERVAL:=.98
const APPROACH:=.39
const LAND:=.49
const BRIDGE:=.37
const AFTER:=.33
const NONE:=Vector2(-300,-300)
var kind:=""
var track:Rails
var before:=0
var target:=0
var selected:=-1
var source:=NONE
var duration:=0.0
var elapsed:=0.0
var called:=0
var _route:=0.0
var _direct:=false

func active() -> bool:
	return not kind.is_empty()

func counting() -> bool:
	return kind in ["count","bubbles"]

func stop() -> void:
	kind=""
	track=null
	elapsed=0
	duration=0
	_route=0
	selected=-1
	source=NONE
	_direct=false

static func _span(stroke:Rails.Stroke) -> float:
	return maxf(.32,stroke.span/611.0)

func start(mode:String,rail:Rails,first:int,last:int,index:int=-1,from:Vector2=NONE) -> void:
	stop()
	kind=mode
	track=rail
	before=first
	target=last
	called=first if mode=="slide" else 0
	selected=index
	source=from
	_direct=from!=NONE and not Layout.BOARD.has_point(from)
	_route=APPROACH+LAND+BRIDGE*(track.strokes.size()-1)
	for stroke in track.strokes:_route+=_span(stroke)
	match mode:
		"slide":
			if _direct:_route=.38
			duration=_route+INTERVAL*(last-first-1)+AFTER
		"return":
			if track.number!=0 or _direct:_route=.44 if _direct else .87
			duration=_route+AFTER
		"visit":
			_route=.48 if _direct else .93
			duration=_route+AFTER
		"count","bubbles":duration=maxf(.42,(last-1)*INTERVAL+.83)

func extend(last:int) -> void:
	target=last
	duration=_route+INTERVAL*(target-before-1)+AFTER

func advance(dt:float) -> void:
	elapsed=minf(duration,elapsed+dt)

func count_in_pond() -> int:
	match kind:
		"slide":return clampi(before+floori((elapsed-_route)/INTERVAL)+1,before,target)
		"visit":return 1 if elapsed>=_route else 0
		"bubbles":return before
		"return":
			var leaving:=pose(selected,target)
			return before if Layout.POND.has_point(Vector2(leaving.x,leaving.y)) else target
	return target

func next_word() -> int:
	if counting():return mini(target,floori(elapsed/INTERVAL)+1)
	return count_in_pond()

func focus() -> int:
	if counting():
		var at:=next_word()-1
		return at if kind=="count" or at<before else -1
	if kind=="slide" and elapsed>=_route:return count_in_pond()-1
	if kind=="visit" and elapsed>=_route:return 0
	return -1

func beat() -> float:
	return sin(PI*fmod(elapsed,INTERVAL)/INTERVAL)

func splash() -> float:
	if kind not in ["slide","visit"] or elapsed<_route:return -1
	var since:=fmod(elapsed-_route,INTERVAL)
	return since/AFTER if since<AFTER else -1.0

func gate_scale() -> float:
	# 回家的这只先飞进小屋，再显现在窗口，不能同时出现两只“最后一只”。
	if kind=="return":return smoothstep(_route,_route+.16,elapsed)
	if kind=="slide" and source==NONE:
		var last_takeoff:=INTERVAL*(target-before-1)
		var delay:=elapsed-minf(last_takeoff,floorf(elapsed/INTERVAL)*INTERVAL)
		return smoothstep(.17,.36,delay)
	return 1.0

func wing(i:int) -> float:
	if counting() and i==focus():return .61*beat()
	var t:=elapsed
	if kind=="slide" and i>=before and i<target:t-=INTERVAL*(i-before)
	elif not ((kind=="return" and i==selected) or (kind=="visit" and i==0)):return 0
	if t<0 or t>_route:return 0
	var effort:=sin(PI*t/_route)
	return (.32-.23*cos(3.0*TAU*t))*effort

static func _lerp_arc(a:Vector2,b:Vector2,t:float,height:float) -> Vector2:
	var u:=clampf(t,0,1)
	var p:=a.lerp(b,u)
	p.y-=height*4.0*u*(1.0-u)
	# 跨笔时跳起的玩具仍在画布内，顶部主控会始终露出。
	p.y=maxf(144,p.y)
	return p

func _position(t:float,seat:Vector2,gate:Vector2) -> Vector2:
	var time:=clampf(t,0,_route)
	if _direct:return _lerp_arc(gate,seat,time/_route,28)
	var start:=track.strokes[0].path[0]
	if time<APPROACH:return _lerp_arc(gate,start,time/APPROACH,44)
	time-=APPROACH
	for i in track.strokes.size():
		var stroke:=track.strokes[i]
		if i>0:
			if time<BRIDGE:return _lerp_arc(track.strokes[i-1].path[-1],stroke.path[0],time/BRIDGE,74)
			time-=BRIDGE
		var span:=_span(stroke)
		if time<=span:
			var u:=time/span
			# 入弯前缓一下，中段加速，离开轨道时再平缓抬头。
			return stroke.point(stroke.span*lerpf(u,smoothstep(0,1,u),.40))
		time-=span
	return _lerp_arc(track.strokes[-1].path[-1],seat,time/LAND,64)

# 返回屏幕中心、尺寸倍率和绕前轴的摆角。离屏的姿态由模型层统一收纳。
func pose(i:int,total:int) -> Vector4:
	var seat:=Layout.duck(i)
	var p:=seat
	var grow:=1.0
	var lean:=0.0
	if kind=="slide" and i>=before and i<target:
		var flight:=elapsed-INTERVAL*(i-before)
		if flight<0:return Vector4(NONE.x,NONE.y,1,0)
		if flight<_route:
			var gate:=source if source!=NONE and i==before else Layout.GATE
			p=_position(flight,seat,gate)
			var velocity:=_position(flight+.024,seat,gate)-_position(flight-.024,seat,gate)
			lean=clampf(-velocity.x*.006,-.28,.28)
			grow=1+.15*sin(PI*flight/_route)
		else:
			var u:=clampf((flight-_route)/AFTER,0,1)
			p.y+=8*sin(TAU*u)*(1-u)
			lean=.19*sin(TAU*u)*(1-u)
	elif kind=="return" and i<before:
		if i==selected:
			var start:=seat if source==NONE else source
			if elapsed>=_route:return Vector4(NONE.x,NONE.y,1,0)
			if track.number==0 and not _direct:p=_position(_route-elapsed,start,Layout.GATE)
			else:p=_lerp_arc(start,Layout.GATE,elapsed/_route,83)
			lean=.23*sin(elapsed*PI/_route)
		elif i>selected:
			var phase:=smoothstep(.07,_route*.95,elapsed)
			p=_lerp_arc(seat,Layout.duck(i-1),phase,17)
	elif kind=="visit" and i==0:
		var start:=Layout.GATE if source==NONE else source
		p=_lerp_arc(start,seat,elapsed/_route,63)
		lean=-.20*sin(PI*minf(1,elapsed/_route))
	elif i>=total:return Vector4(NONE.x,NONE.y,1,0)
	elif counting() and i==focus():
		var lift:=beat()
		p.y-=9*lift
		grow+=.09*lift
		lean=-.14*lift
	return Vector4(p.x,p.y,grow,lean)
