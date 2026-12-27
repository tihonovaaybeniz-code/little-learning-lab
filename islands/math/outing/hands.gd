extends RefCounted
## 点选、拖放和手指横划统一在松开时提交。预览只做几何计算，中途暂停不需要回滚。
const B=preload("res://math/outing/brick.gd")
const C=preload("res://math/outing/catalog.gd")
const Layout=preload("res://math/outing/layout.gd")
const Lens=preload("res://math/outing/lens.gd")
const HOLD:=.58
var origin:=Vector2.ZERO
var pointer:=Vector2.ZERO
var down:=""
var drag:=false
var hold:=0.0
var started_msec:=0
var can_hold:=false
var source:=-1
var carry:=-1
var ghost:={}
var assist:={}

func cancel() -> void:
	down=""
	drag=false
	hold=0.0
	started_msec=0
	can_hold=false
	ghost={}
	assist={}
	source=-1
	carry=-1

func tick(g,dt:float) -> void:
	if down.is_empty() or not can_hold or drag:return
	var step:=dt if is_finite(dt) and dt>0.0 else 0.0
	# 主控会限制慢帧的动画步长，手指按住的实际时间不能跟着缩短。
	hold=maxf(hold+step,(Time.get_ticks_msec()-started_msec)*.001)
	if hold<HOLD:return
	g.preview(down)
	cancel()

func _can_work(g) -> bool:
	return g.page in [Layout.SITE,Layout.FREE] and g.state.touchable() and not g.finished

func _target(g,p:Vector2,id:int,skip:int) -> Dictionary:
	var state=g.state
	var lens=g.scene.lens
	var turn:int=state.stack[skip][4] if skip>=0 else g.turns[id]
	var color:int=state.stack[skip][5] if skip>=0 else (g.hue if g.page==Layout.FREE else (state.stack.size()+g.world)%6)
	var step:Dictionary=assist.get("step",{})
	if skip<0 and step.get("action")=="place" and step.piece[0]==id and step.piece[4]==turn:
		var at:Vector2=lens.aim(step.piece)
		if p.distance_to(at)<39.0:
			var q:Array=step.piece.duplicate()
			q[5]=color
			return {"piece":q,"reason":state.check_piece(q),"at":at}
	return lens.find_drop(p,id,turn,color,state.test_stack(skip),state.test_grid(skip))

func _pick(g,p:Vector2) -> int:
	var step:Dictionary=assist.get("step",{})
	if step.get("action")=="take" and p.distance_to(assist.to)<39:return step.index
	return g.scene.lens.pick(p,g.state.stack,g.state.cells)

func _down(g,p:Vector2) -> void:
	cancel()
	pointer=p
	origin=p
	down=g.controls.hit(p)
	if g.guide_left>0:assist=g.guide
	g.touched(down)
	can_hold=down in ["mascot","title"] or down.begins_with("display/") or (down.begins_with("plan/") and g.state.card.mode==C.SHADOW)
	if can_hold:started_msec=Time.get_ticks_msec()
	if down.begins_with("tool/"):
		carry=int(down.get_slice("/",1))
	elif down=="field" and _can_work(g) and g.scene.lens.mode!=Lens.FACE:
		var hit:=_pick(g,p)
		if hit>=0 and g.state.take_reason(hit)=="":
			source=hit
			carry=g.state.stack[hit][0]

func _drop(g,p:Vector2,id:int,skip:int=-1) -> void:
	if not _can_work(g):return
	if g.scene.lens.mode==Lens.FACE:
		g._look(Lens.TILT,g.state.side)
		return
	if id==Layout.BIN:
		g.take(_pick(g,p),p)
		return
	if skip<0 and g.state.stock.get(id,0)<=0:
		g.mistake("empty",p)
		return
	var target:=_target(g,p,id,skip)
	if target.reason!="":g.mistake(target.reason,p)
	else:g.drop(target.piece,skip,p)

func _field(g,p:Vector2,end:String) -> void:
	if drag and source>=0:
		# 小手在同一块积木上晃动后松开，仍按原来的点选处理。跨格拖动才搬走旧块。
		var same:=end=="field" and origin.distance_to(p)<44.0 and _pick(g,p)==source
		if same:_drop(g,origin,g.tool)
		elif end=="tool/"+str(Layout.BIN):g.take(source,p)
		elif end=="field":_drop(g,p,carry,source)
		return
	if drag and absf(p.x-origin.x)>64 and absf(p.x-origin.x)>absf(p.y-origin.y):
		g._turn(1 if p.x<origin.x else -1)
		return
	if end!="field" or p.distance_to(origin)>59:return
	if g.page==Layout.VIEW or g.finished or g.state.card.mode==C.TURN:
		g._turn(1)
	elif g.state.card.mode==C.COUNT:
		g.count_at(p)
	else:_drop(g,p,g.tool)

func touch(g,kind:String,p:Vector2) -> void:
	if kind=="cancel" or not p.is_finite():
		cancel()
		return
	if kind=="down":
		_down(g,p)
		return
	if down=="":return
	pointer=p
	var movable:=down=="field" or down.begins_with("tool/")
	if not movable:
		if origin.distance_to(p)>29 or g.controls.hit(p)!=down:
			cancel()
			return
	elif origin.distance_to(p)>29:
		drag=true
		can_hold=false
		hold=0.0
	if kind=="move":
		if drag and carry>=0 and carry!=Layout.BIN and _can_work(g) and g.scene.lens.mode!=Lens.FACE:
			ghost=_target(g,p,carry,source)
		return
	if kind!="up":return
	# 松手可能先于下一帧。先补算试听，再决定是否按点击执行。
	tick(g,0.0)
	if down=="":return
	var end:String=g.controls.hit(p)
	var key:=down
	if key=="field":_field(g,p,end)
	elif key==end:g.act(key)
	elif key.begins_with("tool/") and end=="field" and drag:_drop(g,p,carry)
	cancel()
