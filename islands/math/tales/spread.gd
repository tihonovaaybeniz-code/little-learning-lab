extends "res://common/surface.gd"
## 阅读器创建每一幕时注入 host。这里不播旁白，不自动翻页，不处理课星。
const Chapters:=[
	preload("res://math/tales/meadow.gd"),
	preload("res://math/tales/lanterns.gd"),
	preload("res://math/tales/wharf.gd"),
	preload("res://math/tales/harbor.gd"),
	preload("res://math/tales/workshop.gd"),
	preload("res://math/tales/festival.gd"),
]
const Leaf=preload("res://math/tales/leaf.gd")
const Painter=preload("res://math/tales/pigments.gd")
const Stack=preload("res://common/tales/stack.gd")
var layers:Stack
const AREA:=Rect2(160,166,960,343)
# 可达局面最多的拼布页也只有 1469 种状态，且历史不会保留环。
const MAX_STEPS:=2048
var host
var leaf:Leaf
var art:Painter
var edition:String
var replay:=[]
var trail:=[]
var elapsed:=0.0
var idle:=0.0
var showing:=0.0
var blank_taps:=0
var _blank_down:=false
var focus:=-1
var held:=-1
var start:=Vector2.ZERO
var finger:=Vector2.ZERO
var moved:=false
var turning:=false
var angle_last:=0.0
var turn:=0.0
var mark:=Vector2.ZERO
var response:=0.0
var wobble:=false
var old:={}
var flight:=0.0
var observing:=-1
var length:=.36

func setup(owner_host,world:int,page:int,_script_data:Dictionary,saved:Dictionary) -> void:
	host=owner_host
	leaf=Chapters[world/4].new()
	art=Painter.new(self)
	edition="town.1.%02d.%d"%[world,page]
	_reset(world,page)
	if not saved.is_empty() and not _restore(saved):
		_reset(world,page)
	if is_inside_tree():
		layers=Stack.new()
		layers.setup(self,_paper)
		_layers()
	queue_redraw()

func _reset(world:int,page:int) -> void:
	leaf.start(world,page)
	replay.clear()
	trail=[str(leaf.v)]

## 存的是走到当前局面的合法手势。在恢复时重新推演，不信任外部传入的完成标记和位置。
## 同一局面第二次出现便消去中间绕的圈，反复试摆、拿回不会让档案持续膨胀。
func _restore(saved:Dictionary) -> bool:
	if typeof(saved.get("id"))!=TYPE_STRING or saved.id!=edition:return false
	if not saved.get("steps") is Array or saved.steps.size()>MAX_STEPS:return false
	for input in saved.steps:
		if typeof(input) not in [TYPE_INT,TYPE_FLOAT]:return false
		if not is_finite(input) or input<0 or input>65535 or int(input)!=input:return false
		var key:=int(input)
		if not leaf.options.has(key):return false
		var previous_size:=replay.size()
		_step(key)
		if replay.size()!=previous_size+1:return false
	return true

func _step(key:int) -> void:
	if layers!=null:layers.dirty=true
	leaf.step(key)
	var now:=str(leaf.v)
	var pos:=trail.find(now)
	if pos<0:
		trail.append(now)
		replay.append(key)
	else:
		trail.resize(pos+1)
		replay.resize(pos)

func snapshot() -> Dictionary:
	return {"id":edition,"steps":replay.duplicate()}

func finished() -> bool:
	return leaf!=null and leaf.complete

func tick(dt:float) -> void:
	if leaf==null:return
	var delta:=clampf(dt,0.0,.2)
	if host.motion:elapsed+=delta
	response=maxf(0,response-delta)
	flight=maxf(0,flight-delta) if host.motion else 0.0
	showing=maxf(0,showing-delta)
	if layers!=null:_layers()
	if finished() or held>=0 or showing>0 or host.speaking():return
	idle+=delta
	if idle>8.5:
		idle=0
		showing=2.6

func hint() -> void:
	if finished():return
	cancel()
	blank_taps=0
	showing=5.2
	idle=0

func cancel() -> void:
	turning=false
	turn=0.0
	held=-1
	focus=-1
	moved=false
	_blank_down=false
	showing=0
	idle=0

## 相邻小格留出吸附余量，重叠处先取手指真正落入的格子，再用相对中心距离判定。
func _hit(p:Vector2,role:int=0) -> int:
	if not AREA.has_point(p):return -1
	var nearest:=-1
	var best:=INF
	for id in leaf.pads:
		var z:Dictionary=leaf.pads[id]
		if role>0 and not (z.role & role):continue
		var d:Vector2=(p-z.p).abs()
		var half:Vector2=z.size*.5
		var excess:Vector2=(d-half).max(Vector2.ZERO)
		if excess.length()>13.0:continue
		var metric:float=excess.length()*2.0+(d/half).length_squared()
		if metric<best:
			best=metric
			nearest=id
	return nearest

func touch(kind:String,p:Vector2) -> void:
	if leaf==null:return
	if kind=="cancel":
		cancel()
		return
	if kind=="down":
		var hit_id:=_hit(p)
		var dial_hit:=false
		if not leaf.circular.is_empty() and not finished() and AREA.has_point(p):
			var offset:Vector2=p-leaf.circular.center
			if offset.length()>=46 and offset.length()<=leaf.circular.radius:
				dial_hit=true
		# 纸内空白轻点不重置静置计时，连续点空 2 次亮起无声可视化指引。
		if not finished() and hit_id<0 and not dial_hit and AREA.has_point(p):
			turning=false
			turn=0.0
			held=-1
			focus=-1
			start=p
			finger=p
			moved=false
			_blank_down=true
			return
		_blank_down=false
		blank_taps=0
		idle=0
		showing=0
		turning=false
		turn=0.0
		held=hit_id
		if dial_hit:
			var offset:Vector2=p-leaf.circular.center
			turning=true
			angle_last=offset.angle()
			held=leaf.circular.code>>8
		start=p
		finger=p
		moved=false
		if held<0:focus=-1
		if finished() and AREA.has_point(p):held=-2
		return
	if _blank_down:
		finger=p
		moved=moved or finger.distance_to(start)>24.0
		if kind=="up":
			_blank_down=false
			if not moved and AREA.has_point(p) and not finished():
				blank_taps+=1
				if blank_taps>=2:
					blank_taps=0
					showing=3.2
					host.fx("soft")
		return
	if held==-1:return
	finger=p
	moved=moved or finger.distance_to(start)>16
	if turning:
		_rotate_dial(kind,p)
		return
	if kind!="up":return
	var src:=held
	var drag:=moved
	held=-1
	moved=false
	if not AREA.has_point(p):
		cancel()
		return
	if finished():
		if src==-2:
			_observe(p)
		return
	if src<0:return
	var role:int=leaf.pads[src].role
	var dest:=_hit(p)
	if drag and dest!=src:
		if role & Leaf.PICK:
			dest=_hit(p,Leaf.DROP)
			if dest>=0:
				_commit(src,dest,p)
				return
		_miss(p)
		return
	if drag and not (role & Leaf.TAP):
		# 拖出后又回到起点，相当于把物件放回原处。
		cancel()
		return
	if focus>=0 and src!=focus and role & Leaf.DROP:
		_commit(focus,src)
	elif role & Leaf.TAP and leaf.options.has(Leaf.code(src)):
		_commit(src,-1)
	elif role & Leaf.PICK:
		if focus==src:
			focus=-1
		else:
			focus=src
			host.fx("tap")
	else:
		_miss(p)

func _rotate_dial(kind:String,p:Vector2) -> void:
	# 屏幕坐标的正角是顺时针。对直穿圆心的跳变不计角度，能容许小手略微倒拨。
	var offset:Vector2=p-leaf.circular.center
	if offset.length()>=35:
		var delta:=fposmod(offset.angle()-angle_last+PI,TAU)-PI
		if absf(delta)<2.22:turn=clampf(turn+delta,-PI,TAU)
		angle_last=offset.angle()
	if kind!="up":return
	if AREA.has_point(p) and turn>=TAU-.46:
		_commit(held,-1)
		# 已经手拨了一圈，不要在松手时再额外演一次。
		flight=0
	else:
		cancel()
		if AREA.has_point(p):_miss(p)

func _feedback(p:Vector2,error:bool) -> void:
	response=.48 if error else .38
	mark=p
	wobble=error

func _miss(p:Vector2) -> void:
	focus=-1
	_feedback(p,true)
	host.fx("soft")
	showing=2.6

func _observe(p:Vector2) -> void:
	# 翻页前可以再点一下手里的作品。只回应这件物品，不改档、不打断朗读。
	var nearest:=INF
	observing=-1
	for i in leaf.marks.size():
		var obj:Dictionary=leaf.marks[i]
		if obj.kind.begins_with("_"):continue
		var d:float=p.distance_to(obj.p)
		if d<nearest and d<maxf(47.0,obj.d*.61):
			nearest=d
			observing=i
	var effect:="soft"
	if observing>=0:
		match leaf.marks[observing].kind:
			"bell","clock","time_arrow","house":effect="door"
			"drop","fish","boat_trip","hull","ship","shell":effect="splash"
			"money":effect="coin"
			"weight","weight_tower":effect="scale"
			"star_cookie","slice","apple","pinecone","bread":effect="basket"
			"wing","bird","ladybug","firefly":effect="wing"
			"patch","bow","mat":effect="cloth"
			"stamp_blank","invite":effect="paper"
			"engine","wagon":effect="roll"
			"board","piece","floor","crate":effect="block"
	_feedback(p,false)
	host.fx(effect)
	host.spark(p,Leaf.GOLD)

func _commit(a:int,b:int,release:Vector2=Vector2.INF) -> void:
	var key:=Leaf.code(a,b)
	var point:Vector2=leaf.pads[b if b>=0 else a].p
	if not leaf.options.has(key):
		_miss(point)
		return
	var effect:String=leaf.options[key].fx
	var voyage:Array=leaf.options[key].get("voyage",[])
	old={}
	for item in leaf.marks:
		var tag:String=item.meta.get("tag","")
		if not tag.is_empty():old[tag]=item
	var idx:int=leaf.pads[a].piece
	var tag:String=leaf.marks[idx].meta.get("tag","") if idx>=0 else ""
	if release.is_finite() and old.has(tag):
		old[tag]=old[tag].duplicate()
		old[tag].p=_safe_center(release,leaf.marks[idx])
	cancel()
	blank_taps=0
	_step(key)
	_track_transfer(tag)
	length=.36
	for item in leaf.marks:
		if item.kind=="clock":length=.88
		if not voyage.is_empty() and item.kind=="boat_trip":
			item.meta.voyage=voyage
			length=maxf(length,.19*voyage.size())
	flight=length if host.motion and not (leaf.hand.get("grip",-1)==a and release.is_finite()) else 0.0
	_feedback(point,false)
	host.fx(effect)
	if finished():
		host.solved()
	else:
		host.changed()

func _track_transfer(grabbed:String) -> void:
	# 盘中同类物品只按数量持久化。表现时让孩子刚刚拿起的那一件飞到新位置，
	# 并把源容器末尾的物品移入空位，避免选了左边却短暂看到右边消失。
	var current:={}
	var added:=""
	var lost:=""
	for item in leaf.marks:
		if item.meta.get("pool",false):
			current[item.meta.tag]=true
			if not old.has(item.meta.tag):added=item.meta.tag
	if added=="":return
	for key in old:
		if old[key].meta.get("pool",false) and not current.has(key):lost=key
	if lost=="":return
	if old.has(grabbed) and old[grabbed].meta.get("pool",false) and current.has(grabbed):
		old[added]=old[grabbed]
		old[grabbed]=old[lost]
	else:old[added]=old[lost]

func _safe_center(p:Vector2,item:Dictionary) -> Vector2:
	var extent:=Vector2.ONE*56
	if item.kind=="board":extent.x=maxf(extent.x,item.d*item.n*.5+6)
	if item.kind in ["piece","patch"]:extent=extent.max(item.meta.size*.5+Vector2(6,11))
	if item.kind=="scoop":extent=Vector2.ONE*68
	return p.clamp(AREA.position+extent,AREA.end-extent)

func _ring(id:int,c:Color,solid:bool=false) -> void:
	if not leaf.pads.has(id):return
	var z:Dictionary=leaf.pads[id]
	var rect:=Rect2(z.p-z.size*.5,z.size).grow(-1)
	rect=rect.intersection(AREA.grow(-3))
	if rect.size.x<10 or rect.size.y<10:return
	var r:=minf(rect.size.x,rect.size.y)*.38
	_round_panel(rect.grow(1.8),Color(1,1,1,.03),r,Color("#fffbea"),6)
	_round_panel(rect,Color(c,.085) if solid else Color.TRANSPARENT,r,c,3.6)

func _guidance() -> void:
	var key:=leaf.demo
	if showing<=0 or key<0 or finished():return
	var a:=key>>8
	var b:=(key & 255)-1
	# 已拿起的物件有可行去处时，先示范它，避免提示另一个同样正确的选择。
	if focus>=0:
		for choice in leaf.options:
			if (choice>>8)==focus and (choice & 255)>0:
				a=focus
				b=(choice & 255)-1
				break
	if not leaf.pads.has(a):return
	var t:=fposmod(2.6-showing,2.6)/2.6
	_ring(a,Color("#cc692d"),true)
	var p:Vector2=leaf.pads[a].p
	if b>=0 and leaf.pads.has(b):
		var aim:Vector2=leaf.pads[b].p
		_ring(b,Color("#157e83"),true)
		for i in range(1,10):
			var spot:=p.lerp(aim,i*.1)
			art.circle(spot,5,Leaf.PAPER)
			art.circle(spot,3,Color("#397e84"))
		p=p.lerp(aim,smoothstep(.14,.76,t) if host.motion else .74)
	art.paw((p+Vector2(16,20)).clamp(Vector2(184,193),Vector2(1091,478)),.92+.07*sin(13*t) if host.motion else .94)

func _cut_preview() -> void:
	# 先选饼边，再经过圆心寻找另一端。鼠标离开或手势被打断，不会留下半条切线。
	if finished() or leaf.cutting.is_empty():return
	var origin:=held if held>=0 else focus
	if not leaf.pads.has(origin):return
	var p:Vector2=leaf.pads[origin].p
	var center:Vector2=leaf.cutting.center
	var to:=center
	if held>=0 and moved:
		var slot:=_hit(finger,Leaf.DROP)
		if slot>=0:to=leaf.pads[slot].p
		else:to=center+(finger-center).limit_length(leaf.cutting.radius)
	if p.distance_to(to)<7:return
	art.line(p,to,Leaf.PAPER,8)
	for i in 11:
		art.line(p.lerp(to,i/11.0),p.lerp(to,(i+.5)/11.0),Leaf.DARK,3.5)
	art.bead(center,8,Leaf.GOLD,false)

static func weight(item:Dictionary,motion:bool) -> int:
	# 摇摆的小动物和有独立时间轴的翅膀永远留在实时层。
	if motion and (item.meta.get("sway",false) or item.kind in ["wing","firefly","snow_friend"]):return -1
	if item.kind.begins_with("_"):return 3 if item.kind in ["_line","_arc","_plate"] else 1
	return 22

func _layers() -> void:
	var active:bool=turning or (held>=0 and moved) or flight>0 or (observing>=0 and response>0 and host.motion)
	layers.visible=not active
	if active:return
	if layers.dirty or layers.mobile!=host.motion:
		var costs:=[]
		for item in leaf.marks:costs.append(weight(item,host.motion))
		layers.arrange(costs,host.motion)
	else:layers.advance()

func _paper(surface,start_at:int,stop:int) -> void:
	if layers.dirty or not layers.visible:return
	art.g=surface
	art.time=elapsed
	art.motion=host.motion
	for i in range(start_at,stop):
		var item:Dictionary=leaf.marks[i]
		art.paint(item,item.p,{},1.0)
	art.g=self

func _draw() -> void:
	if leaf==null:return
	art.time=elapsed
	art.motion=host.motion
	if layers==null or not layers.visible:_table()
	_feedback_layer()

func _table() -> void:
	var index:=-1
	if held>=0 and moved and leaf.pads[held].role & Leaf.PICK:index=leaf.pads[held].piece
	var step:=1.0-clampf(flight/length,0,1)
	var progress:=smoothstep(0.0,1.0,step)
	for i in leaf.marks.size():
		var item:Dictionary=leaf.marks[i]
		var tag:String=item.meta.get("tag","")
		var pos:Vector2=item.p
		var previous:Dictionary=old.get(tag,{}) if flight>0 and not tag.is_empty() else {}
		if not previous.is_empty() and previous.p!=item.p:
			pos=previous.p.lerp(item.p,progress)
			var top:float=maxf(214,AREA.position.y+item.d*.55)
			if pos.y>top:pos.y-=minf(29,pos.y-top)*sin(progress*PI)
			if item.kind in ["piece","patch"]:pos=_safe_center(pos,item)
		if i==observing and response>0 and host.motion and item.kind!="clock":
			pos.y-=minf(7.0,maxf(0.0,pos.y-AREA.position.y-item.d*.55))*sin(response/.38*PI)
		if i==index:continue
		if turning and item.kind=="clock":
			item=item.duplicate()
			item.n=leaf.v[0]+roundi(maxf(0,turn)*60.0/TAU)
			previous={}
		elif held>=0 and moved and leaf.hand.get("grip",-1)==held and item.kind=="clock":
			item=item.duplicate()
			var axis:Vector2=finger-leaf.hand.center
			var index_on_face:=posmod(roundi((axis.angle()+PI*.5)*12.0/TAU),12)
			item.n=(12 if index_on_face==0 else index_on_face)*60 if leaf.hand.hour_only else 660+index_on_face*5
			previous={}
		art.paint(item,pos,previous,progress)

func _feedback_layer() -> void:
	_cut_preview()
	if focus>=0:_ring(focus,Color("#3c898f"),true)
	if held>=0 and not moved and not turning:_ring(held,Color("#eca33e"))
	if held>=0 and moved and not turning and leaf.pads[held].role & Leaf.PICK:
		var to:=_hit(finger,Leaf.DROP)
		if to>=0:_ring(to,Color("#379b80"),true)
		var point:=finger.clamp(Vector2(213,221),Vector2(1067,454))
		var index:int=leaf.pads[held].piece
		if index>=0:
			var held_item:Dictionary=leaf.marks[index].duplicate()
			if held_item.kind=="board":held_item.d=minf(held_item.d,132.0/held_item.n)
			elif held_item.kind in ["piece","patch"]:
				var dim:Vector2=held_item.meta.size
				held_item.meta=held_item.meta.duplicate()
				held_item.meta.size=dim*minf(1.0,138.0/maxf(dim.x,dim.y))
			else:held_item.d=minf(held_item.d,98.0)
			point=_safe_center(finger,held_item)
			art.shadow(point+Vector2(0,33),89)
			art.paint(held_item,point,{},1.0)
		else:
			art.paw(point,.95)
	if response>0 and host.motion:
		var t:=1.0-response/(.48 if wobble else .38)
		var c:=Color("#bd7449") if wobble else Color("#36a682")
		var r:=18+22*t
		var point:=mark.clamp(Vector2(201,207),Vector2(1079,468))
		for j in 7:
			var a:float=TAU*j/7.0+(.2 if wobble else t*.3)
			art.arc(point,r,a,a+.44,Color(c,1.0-t),3.5)
	_guidance()
