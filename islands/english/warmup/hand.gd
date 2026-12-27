extends RefCounted
## 主控已保证单指。松手之前只动这一份笔迹副本，切后台、减动切换和越界取消都不会吞掉上一笔。
const Layout=preload("res://english/warmup/layout.gd")
var key:=""
var start:=Vector2.ZERO
var point:=Vector2.ZERO
var drag:=false
var preview:=false
var held:=0.0
var started_msec:=0
var mask:=PackedByteArray()
var bias:=Vector2.ZERO
var dot_only:=false
var target:=-1

func clear() -> void:
	key=""
	drag=false
	preview=false
	held=0
	started_msec=0
	mask=PackedByteArray()
	bias=Vector2.ZERO
	dot_only=false
	target=-1

func down(g,p:Vector2) -> void:
	clear()
	started_msec=Time.get_ticks_msec()
	key=Layout.hit(g,p)
	start=p
	point=p
	if key=="pen":
		var ink=g.book.form
		mask=g.book.marks.duplicate()
		var local:=p-Layout.MID
		# i、j 的点单独落指，长竖横穿圆点也仍然需要点一下，避免把 l 当成 i。
		dot_only=ink.on_dot(local)
		if dot_only:mask[ink.dot]=1
		else:ink.cover(mask,local,local)

func tick(g,dt:float) -> void:
	if key.is_empty() or preview or drag or not g.voice:return
	# 主场景会限制慢帧的动画步长，手指按住的实际时间不能跟着缩短。
	held=maxf(held+dt,(Time.get_ticks_msec()-started_msec)*.001)
	if held<.78:return
	if key.begins_with("card"):
		preview=true
		g.preview(g.book.ABC.find(g.book.choices[int(key.substr(4))]))
	elif key.begins_with("pick"):
		preview=true
		g.preview(int(key.substr(4)))

func update(g,p:Vector2) -> void:
	if key.is_empty():return
	var previous:=point
	point=p
	if key=="pen":
		if not Layout.REACH.has_point(p):clear()
		elif not dot_only:
			if not drag and start.distance_to(p)>8:
				# 单点补写按真实落点填色。确认开始移动后才吸附笔端，避免短竖上的点被拉去旁边的圆圈。
				drag=true
				bias=g.book.form.aim(start-Layout.MID,p-start)
				if not bias.is_zero_approx():
					mask=g.book.marks.duplicate()
					previous=start
			_trim_bias(g.book.form,previous-Layout.MID,p-Layout.MID)
			g.book.form.cover(mask,previous-Layout.MID,p-Layout.MID,bias)
		return
	var from_source:bool=key=="source" and g.book.phase==g.book.FIND
	var movable:=from_source or key.begins_with("card") or key=="letter" or key=="toy"
	if not movable:
		if Layout.hit(g,p)!=key or start.distance_to(p)>46:clear()
		return
	if not Layout.AREA.has_point(p) or (key=="toy" and not Layout.TOY.grow(22).has_point(p)):
		clear()
		return
	if start.distance_to(p)>32:drag=true
	if drag and from_source:target=Layout.candidate(g.book,p)

func release(g) -> String:
	# 松手可能先于下一帧。先补算试听，再决定是否选择，拖动、取消沿用原规则。
	tick(g,0.0)
	if key.is_empty() or (preview and not drag):return ""
	if key=="pen":return key
	if not drag:return key if Layout.hit(g,point)==key else ""
	if key=="source" and target>=0:return "card"+str(target)
	if key.begins_with("card") and Layout.SOURCE.has_point(point):return key
	if key=="letter" and Layout.receiver(point):return "post"
	if key=="toy":return "turn"
	return ""

func _near_sq(form,p:Vector2) -> float:
	var best:=INF
	for i in form.dots.size():
		if i==form.dot:continue
		var d:=p.distance_squared_to(form.dots[i])
		if d<best:best=d
	return best

func _trim_bias(form,prev_local:Vector2,cur_local:Vector2) -> void:
	if bias.is_zero_approx():return
	# 持续同向偏移时 cur+bias 贴合笔画，保留静态吸附以护住圆弧交汇处；
	# 一旦中末端反向手抖把 cur+bias 推离曲线超过 12px 且比原落点更远，便向零收缩消除叠加误差。
	var d_biased:=_near_sq(form,cur_local+bias)
	if d_biased<=144.0:return
	if d_biased>_near_sq(form,cur_local):
		bias=bias.move_toward(Vector2.ZERO,prev_local.distance_to(cur_local)*0.8)

func toy_rotation() -> Vector2:
	var delta:=point-start
	return Vector2(clampf(delta.x*.017,-PI,PI),clampf(delta.y*.009,-.47,.47))

func letter_scale() -> float:
	if key!="letter" or not drag:return 1.0
	return lerpf(1,.42,smoothstep(32,107,point.distance_to(start)))

func letter_center() -> Vector2:
	if key!="letter" or not drag:return Layout.LETTER.get_center()
	# 保留手指与信封中央的相对位置，缩小后也让手指盖在纸面上。
	return point+(Layout.LETTER.get_center()-start)*letter_scale()
