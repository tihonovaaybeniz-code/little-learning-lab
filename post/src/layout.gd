extends RefCounted
## 游戏机关沿用原来的正交坐标。扩出来的区域给环境和工具栏，字形和角色永远等比。
const BASE:=Vector2(1280,720)
const MID:=BASE*.5
const BAR_TOP_INSET:float=24.0
const BAR_TOP_INSET_WIDE:float=36.0
const L=preload("res://src/lesson.gd")
var view:=BASE
var origin:=Vector2.ZERO
var bounds:=Rect2(Vector2.ZERO,BASE)
var safe:=bounds
var cover:=bounds
var map_rect:=bounds
var river_scale:=1.0
var mailbox:=Vector2(809,91)
var top_y:=55.0
var toolbar_y:float=55.0
var foot_shift:=.0
var left_edge:=0.0
var right_edge:=1280.0

func fit(logical:Vector2,physical:Vector2,area:Rect2) -> void:
	if logical.x<1 or logical.y<1 or physical.x<=0 or physical.y<=0:return
	view=logical
	origin=(view-BASE)*.5
	bounds=Rect2(-origin,view)
	var factor:=view/physical
	var inside:=area.intersection(Rect2(Vector2.ZERO,physical))
	if inside.size.x<physical.x*.65 or inside.size.y<physical.y*.65:
		inside=Rect2(Vector2.ZERO,physical)
	# 翻转 180° 后宽高不变，挖孔会换边。两端保留相同的最大边距，
	# 即使系统延迟更新安全区，孩子记住的返回和设置也不会错位。
	var side:=maxf(inside.position.x,physical.x-inside.end.x)
	inside.position.x=side
	inside.size.x=physical.x-2*side
	safe=Rect2(inside.position*factor-origin,inside.size*factor)
	# 适应挖孔、手势条和分屏。顶栏留在拇指可以到达的地方。
	# 16:10、4:3 等平板（宽高比 < 1.75）在安卓全屏下顶部仍可能露出状态栏图标，
	# 即使 safe_area 返回满屏也给顶栏至少预留 13 设计单位净空；已有更大安全区取更严者，不重复扣。
	# 16:9 及更长横屏手机（宽高比 >= 1.75）保持原样。
	var top_edge:float=safe.position.y
	if view.x/view.y<1.75:
		top_edge=maxf(top_edge,bounds.position.y+clampf(origin.y,0.0,13.0))
	top_y=clampf(top_edge+58.0,-68.0,101.0)
	# 左右工具按钮避开安卓全屏下顶部可能露出的系统时间、网络/电量与隐私指示条，
	# 16:9 及更长横屏手机按 2400×1080 状态栏 63 物理像素（42 设计单位）增留净空，
	# 平板保持原 24 设计单位；居中标题与学习内容原位不动，已有更大安全区时取更严者不重复扣。
	var bar_inset:float=BAR_TOP_INSET_WIDE if view.x/view.y>=1.75 else BAR_TOP_INSET
	var bar_edge:float=maxf(safe.position.y,bounds.position.y+bar_inset)
	toolbar_y=clampf(bar_edge+58.0,-68.0,101.0)
	left_edge=safe.position.x
	right_edge=safe.end.x
	# 16:9 及更长横屏手机在安卓全屏下底部仍可能存在隐藏导航拦截区，
	# 即使 safe_area 返回满屏也给底栏预留 32 设计单位净空；已有安全区取更严者，不重复扣。
	# 16:10、4:3 平板（宽高比 < 1.75）保持原样。
	var bottom_shift:=safe.end.y-720.0
	if view.x/view.y>=1.75:
		bottom_shift=minf(bottom_shift,-32.0)
	foot_shift=clampf(minf(origin.y*.60,bottom_shift),-46,90)
	# 立体模型和文字独立于背景。普通景片中心裁边，地图需要同时保留最左的房子和最右的树。
	var zoom:=maxf(view.x/BASE.x,view.y/BASE.y)
	cover=Rect2(MID-BASE*zoom*.5,BASE*zoom)
	var map_size:=cover.size
	map_size.x=minf(map_size.x,(view.x-220)/920.0*1280)
	map_size.y=minf(map_size.y,maxf(view.y,930))
	map_size=map_size.max(view)
	map_rect=Rect2(MID-map_size*.5,map_size)
	# 溪岸的上下两条边按同样比例画出。长屏把多出的宽度给河水，保留两岸和邮筒。
	river_scale=minf(maxf(view.x/1280.0,minf(view.y/720.0,1.16)),1.56)
	mailbox=Vector2(640+169*river_scale,bounds.position.y+91*river_scale)

func site(i:int) -> Vector2:
	return map_rect.position+map_rect.size*(L.MAP_POINTS[i]/BASE)

# 原邮局地图站牌位置：按标题字数自适应宽度的同时，在短高长屏下收紧底排站牌纵距，
# 让心愿桥贴近桥下沿并与底部双入口保持清晰防误触隔离带，且视觉中心始终落在原点击热区内。
func map_plaque_center(i:int,pill_w:float,pill_h:float,btn_top:float) -> Vector2:
	var p:Vector2=site(i)
	var x_nudges:Array[float]=[10.0,0.0,0.0,0.0,-10.0]
	var nudge:float=x_nudges[i] if (i>=0 and i<x_nudges.size()) else 0.0
	var half_w:float=pill_w*0.5
	var cx:float=clampf(p.x+nudge,left_edge+half_w+10.0,right_edge-half_w-10.0)
	var compact:bool=foot_shift<0.0
	var y_off:float=132.0
	if compact:
		if i==0 or i==4:y_off=116.0
		elif i==1 or i==3:y_off=128.0
		else:y_off=112.0
	var cy:float=p.y+y_off
	if i==2:
		var bridge_gap:float=48.0 if compact else 44.0
		cy=minf(cy,btn_top-pill_h*0.5-bridge_gap)
	cy=minf(cy,safe.end.y-pill_h*0.5-10.0)
	cy=clampf(cy,p.y-84.0,p.y+150.0)
	return Vector2(cx,cy)

# 原邮局地图底部双入口位置：以溪流中轴对称摆放且保留底部安全区净空，原点击点 (580/870) 仍在热区内。
func _is_map_dock_point(p:Vector2) -> bool:
	return (is_equal_approx(p.x,580.0) or is_equal_approx(p.x,870.0)) and (is_equal_approx(p.y,646.0) or is_equal_approx(p.y,656.0))

func map_dock_pos(p:Vector2) -> Vector2:
	var x:float=512.0 if p.x<700.0 else 788.0
	var y:float=p.y+foot_shift
	if foot_shift<0.0:
		var max_y:float=safe.end.y-43.5
		y=clampf(minf(p.y-6.0+foot_shift,safe.end.y-73.5),minf(576.0,max_y),max_y)
	return Vector2(x,y)

# 暂停弹窗短高屏紧凑系数（安全纵高 <=720 为 1.0，>=800 为 0.0），用于平滑收紧弹窗上下留白。
func pause_compact() -> float:
	return clampf((800.0-safe.size.y)/80.0,0.0,1.0)

func _is_pause_action_point(p:Vector2) -> bool:
	return is_equal_approx(p.y,515.0) and (is_equal_approx(p.x,491.0) or is_equal_approx(p.x,773.0))

func pause_button_y(base_y:float) -> float:
	# 短高屏微抬底排双钮最多 10 设计单位（515 -> 505），原触控测试点 (773, 515) 仍深嵌按钮热区内。
	return base_y-10.0*pause_compact()

func pause_panel_rect() -> Rect2:
	var c:float=pause_compact()
	var top:float=lerpf(104.0,112.0,c)
	var strip_bot:float=top_y-2.0+28.0
	top=clampf(maxf(top,strip_bot+20.0),104.0,114.0)
	var bot:float=minf(lerpf(618.0,602.0,c),safe.end.y-24.0)
	return Rect2(344.0,top,592.0,maxf(478.0,bot-top))

func picture(id:String) -> Rect2:
	if id=="map":return map_rect
	return cover

func region(p:Vector2) -> Vector2:
	return p-origin

func toolbar(x:float) -> Vector2:
	if x>900:
		return Vector2(right_edge-(65 if x>1200 else 163),toolbar_y)
	if x<80:return Vector2(left_edge+65,toolbar_y)
	if x==151:return Vector2(left_edge+163,toolbar_y)
	if x==196:return Vector2(left_edge+213,toolbar_y)
	return Vector2(left_edge+x,toolbar_y)

func adapt(p:Vector2) -> Vector2:
	if p.y<=65:return toolbar(p.x)
	if _is_pause_action_point(p):return Vector2(p.x,pause_button_y(p.y))
	if _is_map_dock_point(p):return map_dock_pos(p)
	if p.y>=600:return p+Vector2(0,foot_shift)
	return p
