extends "res://common/surface.gd"
## 右手选课程，左手转灯，下方十二星珠直达选灯。只发出一条课程邀请，由主控决定何时换页。
const Plan=preload("res://common/lantern/plan.gd")
const Lamp=preload("res://islets/lantern/lamp.gd")
const FOCUS:=Vector2(392,366)
const LAMP_AREA:=Rect2(82,96,624,514)
const SIDE_L:=Rect2(4,296,77,136)
const SIDE_R:=Rect2(1199,296,77,136)
const ACTION:=Rect2(748,494,402,86)
const BEAD_BAR:=Rect2(95,612,828,40)
const NEXT_LIGHT:=Rect2(940,600,234,44)
const REPEAT:=Rect2(95,662,828,48)
const NOTE:=Rect2(940,660,234,50)
const TIPS_CLOSE:=Rect2(827,549,243,71)
const ROWS:=[Rect2(724,114,450,108),Rect2(724,240,450,108),Rect2(724,366,450,108)]
const BEAD_PAD:=12.0
const BEAD_STEP:=67.0
const BEAD_HIT_W:=61.0
const BEAD_HOLD:=0.58
const CARD_HOLD:=0.62
const REVEAL_HOLD:=2.4
const BOTTOM_EDGE_CAP:=748.0
const SIDE_EDGE_PAD:=28.0
const RELEASE_SLOP:=4.0
const CORAL:=Color("#CE5146")
const PARCHMENT:=Color("#FFEABB")
const SUN:=Color("#FFCE46")
const OCEAN:=Color("#1F7187")
const INK:=Color("#563852")
const SNOW:=Color("#FBF0DE")
const DUSK:=Color("#383460")
const TRIM:=Color("#67DCD4")
const STAR:=Color("#FFDC65")
var hub
var plan
var lamp
var index:=0
var selected:=0
var mask:=0
var passed:=0
var total_lit:=0
var next_unlit:=-1
var closing:=false
var motion:=true
var elapsed:=0.0
var idle:=0.0
var help_step:=0
var with_family:=false:
	set(v):
		with_family=v
		if lamp!=null:lamp.visible=not v
var held:=""
var held_rect:=Rect2()
var origin:=Vector2.ZERO
var last:=Vector2.ZERO
var held_time:=0.0
var down_at:=0
var moved:=false
var preview:=false
var caption:=""
var caption_time:=0.0
var new_piece:=-1
var prepare_time:=0.0

func setup(host,card:Dictionary) -> void:
	hub=host
	plan=host.lights
	lamp=Lamp.new()
	lamp.position=FOCUS
	add_child(lamp)
	total_lit=plan.illuminated()
	motion=hub.motion
	_show(card.lantern,card.slot,card.reveal)

func _bounds() -> Rect2:
	if hub!=null and hub.bounds.size.x>0 and hub.bounds.size.y>0:return hub.bounds
	return Rect2(0,0,1280,720)

## 亲子小提示半透明遮罩与主控真实 bounds 对齐，消除 16:10 与 20:9 宽屏露底。
func family_mask_rect() -> Rect2:
	return _bounds()

## 返回第 i 枚星珠（0..11）的视觉中心坐标。
func bead_center(i:int) -> Vector2:
	return Vector2(BEAD_BAR.position.x+BEAD_PAD+BEAD_STEP*.5+i*BEAD_STEP,BEAD_BAR.get_center().y)

## 返回第 i 枚星珠的独立命中区域；相邻星珠间保留 6px 隔离带，防止小手串触。
func bead_rect(i:int) -> Rect2:
	var cx:=bead_center(i).x
	return Rect2(cx-BEAD_HIT_W*.5,BEAD_BAR.position.y,BEAD_HIT_W,BEAD_BAR.size.y)

## 计算底栏按钮（语音条、亲子提示）在 16:10 等竖向扩展屏下的有效命中盒，保持横向间距不变。
func _bottom_hit(rect:Rect2) -> Rect2:
	var bottom:=maxf(rect.end.y,minf(_bounds().end.y,BOTTOM_EDGE_CAP))
	return Rect2(rect.position,Vector2(rect.size.x,bottom-rect.position.y))

## 计算左右翻页按钮在 20:9 等横向扩展屏下的有效外沿命中盒，避免贴边点空且不侵入灯区/课卡。
func _side_hit(rect:Rect2,is_left:bool) -> Rect2:
	var b:=_bounds()
	if is_left:
		var left:=minf(rect.position.x,maxf(b.position.x,-SIDE_EDGE_PAD))
		return Rect2(Vector2(left,rect.position.y),Vector2(rect.end.x-left,rect.size.y))
	var right:=maxf(rect.end.x,minf(b.end.x,1280.0+SIDE_EDGE_PAD))
	return Rect2(rect.position,Vector2(right-rect.position.x,rect.size.y))

## 返回某枚星珠的点亮档位（0 未亮 / 1..2 半亮 / 3 全亮），便于绘制与逻辑核对。
func bead_stage(i:int) -> int:
	if plan==null or i<0 or i>=Plan.TOTAL:return 0
	var m:int=plan.mask(i)
	return int(bool(m&1))+int(bool(m&2))+int(bool(m&4))

func _has_next_guide() -> bool:
	return mask==Plan.ALL and next_unlit>=0

func _hit_box(tag:String) -> Rect2:
	match tag:
		"close":return TIPS_CLOSE.grow(10)
		"left":return _side_hit(SIDE_L,true)
		"right":return _side_hit(SIDE_R,false)
		"voice":return _bottom_hit(REPEAT)
		"help":return _bottom_hit(NOTE)
		"go":return ACTION
		"next_unlit":return NEXT_LIGHT if _has_next_guide() else Rect2()
		_:
			if tag.begins_with("card"):
				var c:=int(tag.substr(4))
				if c>=0 and c<ROWS.size():return ROWS[c]
			elif tag.begins_with("bead"):
				var b:=int(tag.substr(4))
				if b>=0 and b<Plan.TOTAL:return bead_rect(b)
	return Rect2()

func _show(n:int,previous:int=-1,reveal:bool=false) -> void:
	index=posmod(n,Plan.TOTAL)
	mask=plan.mask(index)
	passed=int(bool(mask&1))+int(bool(mask&2))+int(bool(mask&4))
	total_lit=plan.illuminated()
	next_unlit=plan.next_unlit(index) if mask==Plan.ALL else -1
	selected=plan.next_part(index) if previous<0 or reveal else clampi(previous,0,Plan.PARTS-1)
	lamp.present(index,mask,motion)
	idle=0
	help_step=0
	prepare_time=0
	new_piece=-1
	var story:Dictionary=plan.shared[index]
	hub.prompt("第 "+str(index+1)+" 盏 · "+story.name,passed,Plan.PARTS)
	if reveal and previous>=0 and previous<Plan.PARTS and _lit(previous):
		new_piece=previous
		selected=plan.next_part(index,previous)
		lamp.focus(previous)
		hub.fx("win")
		hub.cheer()
		hub.spark(FOCUS-Vector2(84,81),STAR)
		hub.spark(FOCUS+Vector2(85,19),TRIM)
		# 课后首次点亮延长特写至 2.4s，让孩子看清星环与玩具完整动作后再切入全亮庆祝。
		prepare_time=REVEAL_HOLD
		var reply:String=story.end if mask==Plan.ALL else story.items[previous][1]
		_tell(reply,[Plan.TOGETHER,reply])
	else:
		if previous>=0:lamp.focus(selected)
		if mask==Plan.ALL:lamp.celebrate()
		_intro()
	queue_redraw()

func _intro() -> void:
	var story:Dictionary=plan.shared[index]
	var text:String=story.end if mask==Plan.ALL else story.start
	_tell(text,[story.name,text])

func _lit(part:int) -> bool:
	return (mask&(1<<part))!=0

func _tell(text:String,lines:Array=[]) -> void:
	caption=text
	caption_time=maxf(4.0,.21*text.length())
	idle=0
	if lines.is_empty():hub.say(text)
	else:hub.sequence(lines)

func _tour(slot:int) -> void:
	selected=slot
	hub.fx("toy")
	# 已亮课卡先触发 play(slot) 再调用 focus(slot)，确保连点或转正过程中玩具每次都立即有动作回应且不中断转正。
	if _lit(slot):lamp.play(slot)
	lamp.focus(slot)
	hub.spark(ROWS[slot].position+Vector2(51,49),SUN)
	if _lit(slot):_tell(plan.shared[index].items[slot][1])
	else:_tell(plan.paths[index][slot].link)

func _move(page:int) -> void:
	if page==0:return
	hub.fx("page")
	_show(index+page)

func _jump(target:int) -> void:
	var choice:=posmod(target,Plan.TOTAL)
	if choice==index:
		hub.fx("paper")
		hub.spark(bead_center(choice),TRIM)
		_intro()
		return
	hub.fx("page")
	hub.spark(bead_center(choice),STAR)
	_show(choice)

func _act(tag:String) -> void:
	match tag:
		"left":_move(-1)
		"right":_move(1)
		"voice":
			hub.fx("paper")
			if caption_time>0 and not caption.is_empty():_tell(caption)
			else:_intro()
		"help":
			hub.fx("paper")
			with_family=true
			hub.sound.clear()
		"close":
			hub.fx("paper")
			with_family=false
			idle=0
		"go":
			hub.fx("tap")
			hub.take_lantern_course(index,selected)
		"next_unlit":
			if _has_next_guide():_jump(next_unlit)
		"lamp":
			var part:int=lamp.hit(origin-FOCUS)
			if part<0:return
			if part<Plan.PARTS:_tour(part)
			else:
				lamp.play(3)
				hub.fx("toy")
				if mask==Plan.ALL:_intro()
				else:_tell(plan.paths[index][selected].link)
		_:
			if tag.begins_with("card"):_tour(int(tag.substr(4)))
			elif tag.begins_with("bead"):_jump(int(tag.substr(4)))

func _hit(p:Vector2) -> String:
	if with_family:return "close" if TIPS_CLOSE.grow(10).has_point(p) else ""
	if _side_hit(SIDE_L,true).has_point(p):return "left"
	if _side_hit(SIDE_R,false).has_point(p):return "right"
	if _bottom_hit(REPEAT).has_point(p):return "voice"
	if _bottom_hit(NOTE).has_point(p):return "help"
	if ACTION.has_point(p):return "go"
	if _has_next_guide() and NEXT_LIGHT.has_point(p):return "next_unlit"
	if BEAD_BAR.has_point(p):
		for i in Plan.TOTAL:
			if bead_rect(i).has_point(p):return "bead"+str(i)
		return ""
	for i in ROWS.size():
		if ROWS[i].has_point(p):return "card"+str(i)
	if LAMP_AREA.has_point(p) and lamp.hit(p-FOCUS)>=0:return "lamp"
	return ""

func _cancel() -> void:
	held=""
	held_rect=Rect2()
	preview=false
	moved=false
	held_time=0

func touch(kind:String,p:Vector2) -> void:
	if closing:return
	if kind=="cancel":
		_cancel()
		return
	if kind=="down":
		_cancel()
		idle=0
		help_step=0
		prepare_time=0
		new_piece=-1
		held=_hit(p)
		held_rect=_hit_box(held)
		down_at=Time.get_ticks_msec()
		origin=p
		last=p
		return
	if held.is_empty():return
	if p.distance_to(origin)>18:moved=true
	if moved and held=="lamp":
		lamp.spin(clampf(p.x-last.x,-180,180))
	last=p
	if kind!="up":return
	_preview(0)
	var tag:=held
	var box:=held_rect
	var release:=_hit(p)
	# 允许小手在原按钮外沿轻微滑出留白处松手；若落入其他按钮区域则绝不串触。
	var on_edge:=release.is_empty() and tag not in ["lamp","close"] and box.size.x>0 and box.grow(RELEASE_SLOP).has_point(p)
	var choose:=not moved and not preview and (release==tag or on_edge)
	var slide:=moved and not preview and tag=="voice" and absf(p.x-origin.x)>105 and absf(p.y-origin.y)<70
	_cancel()
	if choose:_act(tag)
	elif slide:_move(-1 if p.x>origin.x else 1)

func hint() -> void:
	if closing:return
	if with_family:
		_tell(plan.paths[index][selected].link)
		return
	help_step+=1
	if mask==Plan.ALL:
		lamp.celebrate()
		_tell(Plan.READY if help_step%2==1 else Plan.TURN)
		if _has_next_guide():
			hub.spark(NEXT_LIGHT.get_center(),STAR)
			hub.spark(bead_center(next_unlit),TRIM)
	else:
		if _lit(selected):selected=plan.next_part(index,selected)
		lamp.focus(selected)
		var line:String=plan.paths[index][selected].link
		_tell(line,[line,Plan.GO])
		hub.spark(ACTION.get_center(),TRIM)

func _preview(dt:float) -> void:
	held_time=maxf(held_time+dt,(Time.get_ticks_msec()-down_at)*.001)
	if moved or preview:return
	if held.begins_with("card") and held_time>CARD_HOLD:
		preview=true
		_tell(plan.goal(index,int(held.substr(4))).name)
	elif held.begins_with("bead") and held_time>=BEAD_HOLD:
		var target:=int(held.substr(4))
		if target>=0 and target<Plan.TOTAL:
			preview=true
			hub.spark(bead_center(target),STAR)
			_tell(plan.shared[target].name)

func tick(dt:float) -> void:
	if closing or with_family:return
	motion=hub.motion
	if motion:elapsed+=dt
	lamp.tick(dt,motion)
	if prepare_time>0:
		prepare_time=maxf(0.0,prepare_time-dt)
		if prepare_time<=0 and mask==Plan.ALL:lamp.celebrate()
	if not held.is_empty():
		_preview(dt)
		return
	if hub.speaking() or with_family:return
	caption_time=maxf(0,caption_time-dt)
	idle+=dt
	if idle>=8.2 and help_step==0:
		help_step=1
		_tell(Plan.HEAR if mask!=Plan.ALL else Plan.READY)
	elif idle>=13 and help_step==1:
		help_step=2
		_tell(Plan.CHOOSE if mask!=Plan.ALL else Plan.TURN)

func suspend() -> void:_cancel()
func back() -> bool:
	if with_family:
		with_family=false
		idle=0
		return true
	return false
func leave() -> void:
	if closing:return
	closing=true
	_cancel()
	if lamp!=null:lamp.dispose()

func _arrow(rect:Rect2,name_:String,sign_:int) -> void:
	var c:=rect.get_center()
	if held==name_ and not moved:c.y+=4
	draw_circle(c+Vector2(0,5),32,Color("#321E53A0"),true,-1,true)
	draw_circle(c,32,SNOW,true,-1,true)
	draw_circle(c,28,accent,true,-1,true)
	var span:=Vector2(sign_*7,0)
	draw_polyline(PackedVector2Array([c-span-Vector2(0,12),c+span,c-span+Vector2(0,12)]),Color.WHITE,7,true)

func _tile(n:int) -> void:
	var l:Dictionary=plan.goal(index,n)
	var active:=n==selected
	var item:String=plan.shared[index].items[n][0]
	var lit:=_lit(n)
	var rect:Rect2=ROWS[n]
	if held=="card"+str(n) and not moved:rect.position.y+=4
	var factor:float=1.0 if not active or not motion else (1.0+sin(elapsed*3.6))*.5
	if active:plate(rect.grow(5.0+factor*2.0),TRIM,33,0,Color("#CAFFF6"),2)
	plate(rect,Color("#FFFDF0") if active else Color("#FDECCA"),29,5,Color.WHITE,3)
	var base:=rect.position
	var preview_rect:=Rect2(base+Vector2(12,13),Vector2(149,82))
	plate(preview_rect,Color("#FFC880"),19,2,Color("#FFF9DE"),2)
	pic("res://"+hub.subject+"/cards/%02d.webp"%(l.world_index+1),preview_rect.grow(-3))
	var c:=base+Vector2(268,54)
	label(item,c-Vector2(0,20),25,OCEAN if active else INK,180)
	label(l.name,c+Vector2(0,18),30,INK,198)
	var jewel:=base+Vector2(404,54)
	draw_circle(jewel,27,Color("#BC753F") if lit else Color("#E8D4BB"),true,-1,true)
	draw_circle(jewel-Vector2(0,2),25,Color("#E68843") if lit else Color("#CDBEBC"),true,-1,true)
	star(jewel-Vector2(0,2),22,SUN if lit else SNOW)
	if new_piece==n and prepare_time>0:
		var pulse:=31.0+(3.2*sin(prepare_time*8.0) if motion else 1.5)
		draw_arc(jewel,pulse+4.0,0,TAU,42,Color("#FFF6BFAA"),2.5,true)
		draw_arc(jewel,pulse,0,TAU,42,STAR,4.5,true)

func _beads() -> void:
	plate(BEAD_BAR,Color("#383460DF"),20,3,Color("#FFEABBB0"),2)
	var first_c:=bead_center(0)
	var last_c:=bead_center(Plan.TOTAL-1)
	draw_line(first_c,last_c,Color("#FFEABB44"),3.0,true)
	var guide_pulse:=1.0 if not motion else (0.55+0.45*sin(elapsed*4.2))
	for i in Plan.TOTAL:
		var c:=bead_center(i)
		var tag:="bead"+str(i)
		var pressing:=held==tag and not moved
		if pressing:c.y+=2.0
		var stage:=bead_stage(i)
		var is_here:=i==index
		var is_next:=_has_next_guide() and i==next_unlit
		# 下一盏未亮小灯在全亮后亮起柔和暖金引导环，减动模式下保持清晰静态环。
		if is_next:
			var ring_r:=17.0+(1.8*guide_pulse if motion and prepare_time<=0 else 1.0)
			draw_arc(c,ring_r,0,TAU,32,STAR,3.0,true)
		# 当前所在灯以高对比青白清晰光环标出位置，不叠额外指针。
		if is_here:
			var halo_r:=17.5+(1.2*sin(elapsed*3.8) if motion else 0.0)
			draw_circle(c,halo_r,Color("#67DCD444"),true,-1,true)
			draw_arc(c,halo_r,0,TAU,32,TRIM,3.0,true)
		# 直觉三态：未亮暗圆 / 半亮暖亮圆 / 全亮大金星。
		if stage==0:
			draw_circle(c,10.0 if is_here else 9.0,Color("#625A86"),true,-1,true)
			draw_arc(c,10.0 if is_here else 9.0,0,TAU,24,Color("#B8AED4") if is_here else Color("#8C82AD"),1.8,true)
		elif stage<Plan.PARTS:
			var r:=12.5 if is_here else 11.5
			draw_circle(c,r,Color("#F4B942"),true,-1,true)
			draw_circle(c,r*0.52,PARCHMENT,true,-1,true)
			draw_arc(c,r,0,TAU,28,PARCHMENT if is_here else SUN,2.2,true)
		else:
			var sr:=15.5 if is_here else 14.0
			draw_circle(c,sr-1.5,Color("#C97D3888"),true,-1,true)
			star(c,sr,Color.WHITE)
			star(c,sr-2.2,STAR)
		# 长按蓄力预听灯名时，绕珠绘制金弧；满时长触发后保留完整金环反馈（静音时亦可见）。
		if pressing and preview:
			draw_arc(c,19.0,0,TAU,28,STAR,3.2,true)
		elif pressing and not preview and held_time>0.12:
			var fill:=clampf((held_time-0.12)/(BEAD_HOLD-0.12),0.0,1.0)
			draw_arc(c,19.0,-PI*.5,-PI*.5+TAU*fill,28,STAR,3.0,true)

func _next_badge() -> void:
	# 未全亮及十二盏全亮时右侧完全留白，仅本灯三件全亮且仍有未亮小灯时显示温和「去下一盏」引导。
	if not _has_next_guide():return
	var rect:=NEXT_LIGHT
	if held=="next_unlit" and not moved:rect.position.y+=3
	var glow:=1.0 if not motion else (0.5+0.5*sin(elapsed*4.2))
	if prepare_time<=0:
		plate(rect.grow(3.0+(1.8*glow if motion else 1.0)),Color(1.0,0.86,0.38,0.45+0.25*glow),24,0,Color("#FFF6BF"),2)
	plate(rect,Color("#1F8A8C"),22,4,Color("#FFF6D1"),3)
	var c:=rect.get_center()
	star(Vector2(rect.position.x+26,c.y),11.5,STAR)
	label("去下一盏",c+Vector2(-4,0),23,Color.WHITE,132)
	var arrow:=Vector2(rect.end.x-24,c.y)
	draw_circle(arrow,13,Color("#FFFFFF38"),true,-1,true)
	draw_polyline(PackedVector2Array([arrow+Vector2(-3,-5),arrow+Vector2(4,0),arrow+Vector2(-3,5)]),Color.WHITE,4,true)

func _text(text:String,center:Vector2,limit:int,width:float) -> void:
	var length:=text.length()
	if length<=limit:
		label(text,center,28,INK,width)
		return
	var cut:=ceili(length/2.0)
	var best:=limit
	# 尽量顺着标点停顿，避免挤在一行里缩小字号。
	for pos in range(maxi(length-limit,2),mini(limit+1,length)):
		if text[pos-1] in ["。","，","？","！","、"] and absi(pos-ceili(length/2.0))<best:
			best=absi(pos-ceili(length/2.0))
			cut=pos
	if text[cut] in ["。","，","？","！"]:cut+=1
	label(text.left(cut),center-Vector2(0,20),28,INK,width)
	label(text.substr(cut),center+Vector2(0,20),28,INK,width)

func _family() -> void:
	draw_rect(family_mask_rect(),Color("#2413337D"))
	plate(Rect2(156,128,968,528),cream,50,10,Color.WHITE,6)
	label("一起玩 · "+str(plan.shared[index].name),Vector2(640,190),38,INK,855)
	label("先看 "+str(plan.goal(index,selected).name),Vector2(640,261),29,OCEAN,793)
	_text(plan.paths[index][selected].why,Vector2(640,325),27,828)
	draw_line(Vector2(232,384),Vector2(1048,384),Color("#EDD6BD"),3,true)
	label("放下屏幕，换我们试试",Vector2(640,417),29,CORAL,733)
	_text(plan.shared[index].home,Vector2(640,489),27,833)
	label("已经点亮 "+str(total_lit)+" / "+str(Plan.TOTAL)+" 盏心愿灯",Vector2(420,585),26,INK,475)
	pill(TIPS_CLOSE,"回到灯前",OCEAN,30)

func _draw() -> void:
	if closing or lamp==null or plan==null:return
	# 灯是独立的三维子节点，亲子说明展开时将它暂时隐藏，以免挡住文字。
	if with_family:
		_family()
		return
	_arrow(SIDE_L,"left",-1)
	_arrow(SIDE_R,"right",1)
	for n in Plan.PARTS:_tile(n)
	var pos:=ACTION
	if held=="go" and not moved:pos.position.y+=4
	plate(pos,accent,44,7,Color.WHITE,4)
	var c:=pos.get_center()
	label("再玩这一关" if _lit(selected) else "出发去点灯",c-Vector2(18,2),35,Color.WHITE,290)
	var arrow:=c+Vector2(137,0)
	draw_circle(arrow,24,Color("#FFFFFF42"),true,-1,true)
	draw_polyline(PackedVector2Array([arrow+Vector2(-4,-11),arrow+Vector2(7,0),arrow+Vector2(-4,11)]),Color.WHITE,6,true)
	_beads()
	_next_badge()
	var voice_pos:=REPEAT
	if held=="voice" and not moved:voice_pos.position.y+=3
	plate(voice_pos,DUSK,24,4,PARCHMENT,3)
	var text:String=caption if caption_time>0 else ("共 "+str(Plan.TOTAL)+" 盏灯 · "+str(plan.shared[index].name))
	pic("res://common/pins/1f50a.png",Rect2(voice_pos.position+Vector2(19,6),Vector2(36,36)))
	label(text,voice_pos.get_center()+Vector2(26,0),24,SNOW,718)
	var note_pos:=NOTE
	if held=="help" and not moved:note_pos.position.y+=3
	plate(note_pos,PARCHMENT,25,5,SNOW,3)
	label("亲子小提示",note_pos.get_center(),26,INK,204)
