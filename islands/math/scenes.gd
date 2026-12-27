extends RefCounted
## 每个数学世界共用同一套触控，但有不同的操作空间、容器和反馈。位置由当前题面给出。
const Finale = preload("res://math/finale.gd")
const WHITE := Color.WHITE
const MILK := Color("#fff7df")
const INK := Color("#684333")
const SEA := Color("#24ab95")
const SKY := Color("#4d98d9")
const CORAL := Color("#eb695e")
const GOLD := Color("#ffbc45")
const BROWN := Color("#c8814a")
const GRASS := Color("#81c55e")
const CLEAR := Color.TRANSPARENT
var g
var canvas
var a
var b
var t:=0.0
var finale:=0.0

func _init(view,art) -> void:
	g=view
	canvas=art.g
	a=art
	b=g.board

func _box(p:Vector2,w:float,h:float,c:Color= MILK,r:float=28,depth:float=6,border:Color=WHITE,edge:float=3.0) -> void:
	canvas.plate(Rect2(p.x-w*.5,p.y-h*.5,w,h),c,r,depth,border,edge)

func _tray(p:Vector2,w:float,h:float,c:Color=Color("#fff0c4")) -> void:
	_box(p,w,h,c.darkened(.075),h*.26,8,MILK,4)
	_box(p,w-18,h-19,c,h*.23,0,c.darkened(.17),3)
	_box(p-Vector2(0,h*.19),w-37,h*.44,c.lightened(.14),h*.18,0,CLEAR,0)

func _path(pts:Array,w:float,c:Color) -> void:
	var line:=PackedVector2Array(pts)
	canvas.draw_polyline(line,c,w,true)
	for p in line:a.circle(p,w*.5,c)

func _rings(p:Vector2,r:float,c:Color,w:float=3.0) -> void:
	canvas.draw_arc(p,r,0,TAU,48,c,w,true)

func _hole(p:Vector2,r:float,c:Color=MILK) -> void:
	a.circle(p+Vector2(0,3),r+2,c.darkened(.32))
	a.circle(p,r,c)
	a.circle(p,r-7,c.darkened(.09))
	for i in 12:
		a.arc(p,r-6,i*PI/6,i*PI/6+.30,c.darkened(.26),2.6)

func _ticks(p:Vector2,n:int,c:Color=SEA) -> void:
	_box(p,88,58,c,30,4,WHITE,2)
	canvas.label(str(n),p,36,WHITE,71)

func _number_request(p:Vector2,n:int,c:Color=CORAL) -> void:
	_box(p,345,125,MILK,43,7)
	a.bead(p-Vector2(107,0),47,c,false)
	canvas.label(str(n),p-Vector2(107,2),53,WHITE,77)
	a.dots(p+Vector2(49,0),n,31,c)

func _awning(p:Vector2,w:float,h:float,n:int,c:Color) -> void:
	var dx:=w/n
	_box(p+Vector2(0,6),w+7,h*.93,Color("#ab6848"),h*.34,6,Color("#ffdb98"),3)
	for i in n:
		var tint:=c if i%2==0 else MILK
		var q:=p+Vector2((i-(n-1)*.5)*dx,0)
		_box(q,dx+1,h,tint,h*.33,4,tint,0)
		_box(q-Vector2(0,h*.25),dx*.72,h*.18,tint.lightened(.2),h*.12,0,CLEAR,0)

func _boat_base(at:Vector2,w:float,h:float,c:Color) -> void:
	var k:=Vector2(w*.5,h*.5)
	var v:=[at+Vector2(-k.x,-k.y),at+Vector2(k.x,-k.y),at+Vector2(k.x*.71,k.y),at+Vector2(-k.x*.71,k.y)]
	a.oval(at+Vector2(0,h*.49),w*.6,h*.29,Color("#2474a960"))
	a.poly(v,c.darkened(.17),11)
	a.poly([v[0],v[1],v[2]-Vector2(0,9),v[3]-Vector2(0,9)],c,9)
	a.line(v[0],v[1],Color("#744531"),20)
	a.line(v[0]-Vector2(0,4),v[1]-Vector2(0,4),Color("#ffcc83"),16)
	for q in [-1,1]:
		var p:=at+Vector2(q*w*.258,-1)
		a.circle(p,21,MILK)
		a.bead(p,16.8,Color("#55c6d4"))

func _ocean(rect:Rect2,c:Color) -> void:
	canvas.plate(rect,c,62,0,Color(1,1,1,.42),4)
	for i in 26:
		var xx:=rect.position.x+54.0+fposmod(i*157.3+sin(t*.62+i)*12,rect.size.x-113)
		var yy:=rect.position.y+36+fposmod(i*59.3,rect.size.y-75)
		var p:=Vector2(xx,yy)
		a.arc(p,17,.72,2.39,Color("#defcff5a"),3.5)
		a.arc(p-Vector2(27,0),17,.72,2.39,Color("#defcff59"),3.5)

func draw() -> void:
	draw_table()
	draw_pieces(false)
	draw_live()

func _frame() -> void:
	t=a.time
	finale=(smoothstep(0.0,1.08,g.settle) if a.motion else 1.0) if b.completed else 0.0

func draw_table() -> void:
	_frame()
	match b.mode:
		"orchard":_orchard()
		"picnic":_picnic()
		"sort":_sort_toys()
		"garden":_garden()
		"pond":_pond()
		"castle":_castle()
		"trail":_trail()
		"train":_train()
		"dock":_dock()
		"tree":_tree()
		"mirror":_mirror()
		"bake":_bake()
		"bay":_bay()
		"market":_market()
		"sea":_sea()
		"post":_post()
		_:b.field.draw(self)
	_relay_badge()

# 同岛实物接力牌绘在静止层安全留白区，随题面只绘一次，不唤醒休眠渲染，零识字也可直觉读懂。
func _relay_badge() -> void:
	var disc=g.get("discovery")
	if b.completed and disc is Dictionary and not disc.is_empty():return
	var card=g.get("relay_card")
	if not card is Dictionary or not card.get("visible",false):return
	var rect:Rect2=card.get("rect",Rect2())
	if rect.size.x<=0.0 or rect.size.y<=0.0:return
	var snap:Dictionary=card.get("snap",{})
	var try_new:bool=bool(card.get("can_try_new",false))
	var center:=rect.get_center()
	var edge_c:=GOLD if try_new else Color("#f0c476")
	canvas.plate(rect,MILK,rect.size.y*.42,5,edge_c,3.0)
	# 左侧青绿接力圆徽：右向小箭头表明「从上一关带过来的结果」。
	var left_at:=Vector2(rect.position.x+24.0,center.y)
	a.bead(left_at,15.5,SEA,false)
	a.line(left_at+Vector2(-6,0),left_at+Vector2(6,0),WHITE,3.5)
	a.line(left_at+Vector2(1,-5),left_at+Vector2(6,0),WHITE,3.5)
	a.line(left_at+Vector2(1,5),left_at+Vector2(6,0),WHITE,3.5)
	var content_left:float=rect.position.x+44.0
	var content_right:float=rect.end.x-(40.0 if try_new else 12.0)
	var mid:=Vector2((content_left+content_right)*.5,center.y)
	var span:float=maxf(44.0,content_right-content_left)
	_draw_relay_content(snap,mid,span,rect.size.y-14.0)
	# 若当前题面存在尚未尝试过的合法新组合，右侧显示柔和「待点亮新办法金星」。
	if try_new:
		var badge_at:=Vector2(rect.end.x-22.0,center.y)
		a.circle(badge_at,15.0,Color("#fff2c9"))
		canvas.draw_arc(badge_at,13.5,0,TAU,24,GOLD,2.5,true)
		canvas.star(badge_at,9.5,GOLD)
		a.circle(badge_at,3.2,MILK)

func _draw_mini_weight(p:Vector2,val:int,s:float) -> void:
	var tint:Color={1:SKY,2:SEA,5:CORAL}.get(val,SKY)
	var w:=s*.86
	var h:=s*.82
	canvas.plate(Rect2(p-Vector2(w*.5,h*.5),Vector2(w,h)),tint,6,2,WHITE,1.5)
	canvas.label(str(val),p-Vector2(0,1),maxi(15,roundi(s*.56)),WHITE,w)

func _draw_mini_coin(p:Vector2,val:int,r:float) -> void:
	var tint:Color={1:Color("#e69a5c"),2:Color("#719dc1"),5:GOLD}.get(val,GOLD)
	a.bead(p,r,tint,false)
	a.circle(p,r*.74,tint.lightened(.38))
	canvas.label(str(val),p-Vector2(0,1),maxi(15,roundi(r*1.12)),INK,r*1.6)

func _draw_relay_content(snap:Dictionary,mid:Vector2,span:float,height:float) -> void:
	var kind:String=str(snap.get("kind",""))
	var parts:Array=snap.get("parts",[])
	var total:int=int(snap.get("total",0))
	var icon:String=str(snap.get("icon",""))
	match kind:
		"tree":
			if parts.size()==2:
				var r:=minf(16.0,height*.42)
				var gap:=minf(34.0,span*.28)
				a.bead(mid-Vector2(gap,0),r,CORAL,false)
				canvas.label(str(parts[0]),mid-Vector2(gap,1),22,WHITE,r*1.8)
				canvas.label("+",mid-Vector2(0,1),22,INK,22)
				a.bead(mid+Vector2(gap,0),r,SKY,false)
				canvas.label(str(parts[1]),mid+Vector2(gap,-1),22,WHITE,r*1.8)
				return
		"market":
			if not parts.is_empty():
				var n:int=mini(parts.size(),5)
				var r:=minf(15.0,minf(height*.40,span/(float(n)*2.25)))
				var step:=minf(r*2.15,span/float(maxi(n,1)))
				for i in n:
					var p:=mid+Vector2((i-(n-1)*.5)*step,0)
					_draw_mini_coin(p,int(parts[i]),r)
				return
		"scale":
			if not parts.is_empty():
				var n:int=mini(parts.size(),5)
				var s:=minf(28.0,minf(height*.86,span/float(n)-3.0))
				var step:=minf(s+3.0,span/float(maxi(n,1)))
				for i in n:
					var p:=mid+Vector2((i-(n-1)*.5)*step,0)
					_draw_mini_weight(p,int(parts[i]),s)
				return
		"dock":
			if icon=="board" and not parts.is_empty() and total>0:
				var bar_w:=minf(span-6.0,124.0)
				var bar_h:=minf(26.0,height*.72)
				var x0:=mid.x-bar_w*.5
				var unit:=bar_w/float(total)
				var cursor:=0.0
				for seg in parts:
					var sv:int=maxi(1,int(seg))
					var sw:=unit*float(sv)
					var seg_rect:=Rect2(x0+cursor+1.0,mid.y-bar_h*.5,maxf(12.0,sw-2.0),bar_h)
					canvas.plate(seg_rect,Color("#f3b461"),6,2,Color("#fff0c4"),1.5)
					canvas.label(str(sv),seg_rect.get_center()-Vector2(0,1),17,INK,seg_rect.size.x)
					cursor+=sw
				return
		"trail":
			var meta:Dictionary=snap.get("meta",{})
			var icons:Array=meta.get("icons",[])
			if not icons.is_empty():
				var n:int=mini(icons.size(),4)
				var step:=minf(30.0,span/float(n))
				for i in n:
					var col:int=int(parts[i]) if i<parts.size() else 0
					a.sprite(str(icons[i]),mid+Vector2((i-(n-1)*.5)*step,0),minf(26.0,height*.74),col)
				return
		"clock":
			var r:=minf(17.0,height*.44)
			var face_at:=mid-Vector2(span*.22,0)
			a.bead(face_at,r+2.0,SEA,false)
			a.circle(face_at,r-1.5,WHITE)
			var ha:=float(total)*PI/12.0-PI*.5
			var ma:=fmod(float(total),2.0)*PI-PI*.5
			a.line(face_at,face_at+Vector2.from_angle(ma)*(r*.72),SKY,2.6)
			a.line(face_at,face_at+Vector2.from_angle(ha)*(r*.48),CORAL,3.6)
			var hr:int=total>>1
			if hr==0:hr=12
			canvas.label("%d:%s"%[hr,"30" if total%2 else "00"],mid+Vector2(span*.18,-1),21,INK,span*.56)
			return
		"bake":
			if parts.size()==2:
				a.sprite("star_cookie",mid-Vector2(span*.30,0),minf(28.0,height*.76))
				canvas.label("%d+%d"%[int(parts[0]),int(parts[1])],mid+Vector2(span*.14,-1),22,INK,span*.66)
				return
		"train":
			if parts.size()==2:
				a.sprite("gem",mid-Vector2(span*.28,0),minf(28.0,height*.76),1,int(parts[0]))
				canvas.label("→",mid-Vector2(0,1),20,INK,22)
				a.sprite("gem",mid+Vector2(span*.28,0),minf(28.0,height*.76),2,int(parts[1]))
				return
	# 通用零识字微缩图标 + 数量/点阵表示（覆盖其余全部主题岛）。
	var icon_name:String=icon if not icon.is_empty() else "apple"
	var icon_pos:=mid-Vector2(span*.24,0)
	var icon_sz:=minf(28.0,height*.76)
	if icon_name in ["letter","stamp"]:
		a.sprite(icon_name,icon_pos,icon_sz,1,0,0.0,false,{"mark":"ball"})
	elif icon_name=="drop":
		var dr:=minf(11.0,height*.30)
		a.poly([icon_pos+Vector2(0,-dr*1.45),icon_pos+Vector2(-dr*.82,0),icon_pos+Vector2(dr*.82,0)],SKY,1.5)
		a.bead(icon_pos+Vector2(0,dr*.22),dr*.88,SKY,false)
	elif icon_name=="sun":
		for ray in 8:
			var u:=Vector2.from_angle(ray*PI/4.0)
			a.line(icon_pos+u*10.0,icon_pos+u*14.0,GOLD,2.4)
		a.bead(icon_pos,9.5,Color("#ffb531"),false)
	elif icon_name=="coin":
		_draw_mini_coin(icon_pos,total if total in [1,2,5] else 1,minf(14.0,height*.38))
	elif icon_name=="weight":
		_draw_mini_weight(icon_pos,total if total in [1,2,5] else 1,minf(24.0,height*.74))
	elif icon_name=="board":
		canvas.plate(Rect2(icon_pos-Vector2(14,8),Vector2(28,16)),Color("#f3b461"),5,2,Color("#fff0c4"),1.5)
	elif icon_name=="clock":
		a.bead(icon_pos,12.0,SEA,false)
		a.circle(icon_pos,9.5,WHITE)
		a.line(icon_pos,icon_pos-Vector2(0,6.5),SKY,2.0)
		a.line(icon_pos,icon_pos+Vector2(4.5,0),CORAL,2.6)
	else:
		a.sprite(icon_name,icon_pos,icon_sz,0,0,0.0,icon_name=="firefly" and total>0)
	var badge_at:=mid+Vector2(span*.18,0)
	if total>=1 and total<=5 and span>=96.0:
		a.dots(badge_at,total,11.0,CORAL,5)
	else:
		a.bead(badge_at,minf(15.0,height*.40),CORAL,false)
		canvas.label(str(total),badge_at-Vector2(0,1),21,WHITE,28)

func _live(p:Dictionary) -> bool:
	if p.id==g.selected or (p.id==g.bump_id and g.bump_left>0) or (p.id==g.pop_id and g.pop_left>0):return true
	if not a.motion:return false
	return b.mode=="garden" or (not p.used and (p.icon in ["bubble","firefly","wing"] or (p.icon=="apple" and b.mode=="orchard")))

func draw_pieces(live:bool) -> void:
	for p in b.pieces:
		if not p.visible or g.is_flying(p.id) or _live(p)!=live:continue
		if p.id==g.selected and g.dragging and p.action not in ["reflect","supply"]:continue
		if p.action=="sea_cell" or (b.mode=="castle" and p.used):continue
		var pos:Vector2=p.at
		if g.selected==p.id and not g.dragging and p.active:
			_focus(pos,clampf(p.size*.62,45,89),GOLD)
		if p.id==g.bump_id:pos.x+=g.bump_x
		var aa:=0.0
		var scale:=1.0
		if p.id==g.pop_id:scale+=g.pop_scale
		if a.motion and not p.used:
			if p.icon=="bubble":pos.y+=sin(t*1.8+p.id)*5
			elif p.icon=="firefly":
				pos.y+=sin(t*1.86+p.id)*6
				aa=sin(t*2.0+p.id)*.07
			elif p.icon=="apple" and b.mode=="orchard":aa=sin(t*1.46+p.id)*.039
		draw_piece(p,pos,aa,scale,false)

func draw_live() -> void:
	_frame()
	draw_pieces(true)
	if g.selected>=0 and g.selected<b.pieces.size() and g.dragging and b.pieces[g.selected].action not in ["dial","slice"]:
		var target:int=b.hit_spot(g.pointer,g.selected)
		if target>=0:
			var pos:Vector2=b.target_point(g.selected,target)
			var r:float=clampf(b.spots[target].r*.8,34,96)
			_focus(pos,r,GOLD)
		var obj:Dictionary=b.pieces[g.selected]
		var follow:Vector2=g.pointer-Vector2(0,37)
		a.shadow(follow+Vector2(0,63),90,16)
		draw_piece(obj,follow,-.06,1.11,true)
	if g.flight.size()>0:
		var f:Dictionary=g.flight
		var pos:Vector2=f.from.lerp(f.at,f.phase)-Vector2(0,sin(f.phase*PI)*f.lift)
		var obj:Dictionary=b.pieces[f.id]
		draw_piece(obj,pos,sin(f.phase*PI)*.22,1.0+sin(f.phase*PI)*.20,true)

	if finale>.02:Finale.draw(self)

func _focus(pos:Vector2,r:float,c:Color) -> void:
	var radius:=r+sin(t*5)*3
	a.circle(pos,radius,Color(c,.22))
	_rings(pos,radius+2,WHITE,8)
	_rings(pos,radius+3,c,4)

func draw_piece(p:Dictionary,pos:Vector2,angle:float=0.0,scale:float=1.0,held:bool=false) -> void:
	var size:float=p.size*scale
	if b.field!=null and p.icon!="check":
		b.field.paint(self,p,pos,scale,held)
		return
	if p.used and not held:
		match b.mode:
			"orchard":size=75.0*scale
			"picnic":
				size=88.0*scale*(1.0-finale*.57)
				pos.y-=finale*73
			"sort":size=77.0*scale
			"train":size=99.0*scale
			"dock":size=79.0*scale
			"market":size=101.0*scale
			"post":size=111.0*scale
	if p.placed>=0 and b.mode=="tree" and not held:size=80*scale
	match p.icon:
		"check":
			a.check(pos,48*scale,Color("#22b58b"))
		"number":
			if p.active:a.sprite(p.icon,pos,size,p.color,p.value,angle,p.used)
			else:
				a.oval(pos,69,32,Color("#2b654a"))
				a.oval(pos-Vector2(0,5),69,32,Color("#76bb69"))
				for i in 3:a.circle(pos+Vector2((i-1)*17,-6),4.4,Color("#e7ffce"))
		"stem","mushroom","fruits":_ranked(p,pos,size)
		"board":
			if p.used and not held:
				a.timber(Rect2(pos-Vector2(p.value*b.data.unit*.5,49),Vector2(p.value*b.data.unit-3,98)),p.value)
			else:
				var w:float=p.value*71.0
				a.timber(Rect2(pos-Vector2(w*.5,36),Vector2(w,72)),p.value)
		"block":
			a.block(p.geometry.sample,pos,scale,false)
		"reset_ship":canvas.pill(Rect2(pos-Vector2(111,42),Vector2(222,84)),"重新出发",SKY,33)
		"undo_move":
			a.bead(pos,46,CORAL,false)
			a.arc(pos+Vector2(1,3),18,-PI*.81,PI*.34,WHITE,5)
			a.line(pos+Vector2(-16,-6),pos+Vector2(-14,-19),WHITE,5)
			a.line(pos+Vector2(-16,-6),pos+Vector2(-2,-6),WHITE,5)
		"sail":canvas.pill(Rect2(pos-Vector2(132,42),Vector2(264,84)),"开船",SEA,37)
		"arrow":a.sprite("arrow",pos,size,p.color,p.value,p.value*PI*.5)
		_:
			if not held and not p.used and p.action in ["drag","divide","supply","coin","cargo"] and p.placed<0:
				a.shadow(pos+Vector2(0,size*.45),size*.91,8)
			a.sprite(p.icon,pos,size,p.color,p.value,angle,p.used,p)

func _orchard() -> void:
	a.shadow(Vector2(420,621),512,44)
	a.poly([Vector2(325,607),Vector2(379,367),Vector2(466,367),Vector2(514,607)],Color("#98572e"),30)
	a.poly([Vector2(348,606),Vector2(383,386),Vector2(449,386),Vector2(490,606)],Color("#c57d45"),16)
	for i in 3:
		var p:=Vector2(381+28*i,506)
		a.line(p,p+Vector2(-7+7*i,69),Color("#b36b39"),6)
	for side in [-1,1]:
		a.line(Vector2(407,533),Vector2(420+side*182,398),Color("#975631"),60)
		a.line(Vector2(407,521),Vector2(420+side*182,388),Color("#c28144"),43)
	a.oval(Vector2(423,339),328,153,Color("#52884a"))
	for item in [[207,333,155],[318,255,139],[426,240,133],[554,254,141],[627,337,146],[443,340,151]]:
		var pos:=Vector2(item[0],item[1])
		a.bead(pos,item[2],Color("#75bc55"),false)
		var h:int=item[2]
		a.oval(pos-Vector2(h*.18,h*.24),h*.77,h*.56,Color("#a7d961"))
	for i in 18:
		var p:=Vector2(116+fposmod(i*191.0,592),245+fposmod(i*111.0,180))
		a.leaf(p,18,sin(t*.7+i)*.48,Color("#9fd965"))
	for k in 3:
		a.leaf(Vector2(291+k*17,616),36,-1.38+k*.39,GRASS)
		a.leaf(Vector2(518+k*18,616),36,.93-k*.64,GRASS)
	_number_request(Vector2(965,218),b.data.goal,CORAL)
	_box(Vector2(965,429),430,196,Color("#d58640"),49,9,Color("#ffcc72"),9)
	_box(Vector2(965,420),401,169,Color("#f7c474"),41,0,Color("#bc7238"),5)
	for i in 12:
		var x:=794.0+31*i
		a.line(Vector2(x,488),Vector2(x,510),Color("#e49f51"),17)
	a.line(Vector2(777,504),Vector2(1152,504),Color("#ffdb8f"),12)
	_ticks(Vector2(965,520),b.data.got)
	if b.stage<3 and b.completed:
		a.sprite("wing",Vector2(965,617),102,2)

func _picnic() -> void:
	_box(Vector2(640,512),1158,310,Color("#ffe6bc"),65,10,Color("#fff6df"),6)
	for j in 4:
		for i in 16:
			if (i+j)%2==0:_box(Vector2(107+71*i,403+j*72),70,71,Color("#eb806634"),3,0,CLEAR,0)
	for z in b.spots:
		var pos:Vector2=z.at
		var full:bool=not z.items.is_empty() and not g.is_flying(z.items[0])
		a.sprite(z.icon,pos-Vector2(0,43),176,z.color,0,sin(t*1.32+z.id)*.024,full)
		var plate:Vector2=pos+Vector2(0,84)
		a.oval(plate+Vector2(0,6),96,54,Color("#cf9465"))
		a.oval(plate,96,54,WHITE)
		a.oval(plate,77,41,Color("#e7eee3"))
		if not full:
			var q:=pos+Vector2(63,-141)
			a.circle(q+Vector2(-15,47),8,MILK)
			a.bead(q,46,MILK,false)
			a.sprite(z.key,q,73)
		else:
			a.check(pos+Vector2(64,-115),22)

func _sort_toys() -> void:
	_tray(Vector2(640,572),minf(1165,b.pieces.size()*165+74),185)
	for z in b.spots:
		var p:Vector2=z.at
		var c:Color=a.color(z.color) if z.color>=0 else Color("#997d6f")
		a.shadow(p+Vector2(0,134),248,22)
		_box(p+Vector2(0,43),244,145,c.lightened(.44),41,10,MILK,5)
		_box(p+Vector2(0,48),220,111,c.lightened(.65),38,0,c.lightened(.13),3)
		a.line(p+Vector2(-108,3),p+Vector2(108,3),c.darkened(.17),23)
		a.line(p+Vector2(-108,-2),p+Vector2(108,-2),c,21)
		_box(p-Vector2(0,78),148,128,MILK,43,6,WHITE,4)
		a.sprite(z.icon,p-Vector2(0,79),111,z.color)
		for i in 2:a.circle(p+Vector2(43 if i==1 else -43,53),37,Color("#ab6f4f26"))
		if z.items.size()==2:a.check(p+Vector2(69,-115),22)

func _garden() -> void:
	_box(Vector2(640,554),1128,154,Color("#e6f2ae"),52,10,Color("#fbf9d9"),5)
	_box(Vector2(640,499),1160,34,Color("#89c55d"),20,8,Color("#e9f8ae"),4)
	for p in b.pieces:
		var at:=Vector2(p.at.x,583)
		# 枝叶固定在土里。靠近或摇晃花朵时，只更新花盘。
		if p.icon=="stem":
			var footing:=Vector2(p.at.x,483)
			var top:Vector2=p.at
			a.shadow(Vector2(p.at.x,490),140,15)
			a.line(footing,top,Color("#3c8e58"),21)
			a.line(footing-Vector2(3,0),top-Vector2(3,0),Color("#84c55c"),10)
			a.leaf(footing+Vector2(-38,-52),47,.55)
			a.leaf(footing+Vector2(38,-74),47,-.55)
		_hole(at,42,Color("#fff5d4"))
		if p.used:_ticks(at,p.rank,SEA)

func _ranked(p:Dictionary,pos:Vector2,size:float) -> void:
	var lift:=6.0*sin(t*4+p.id) if p.used and a.motion else 0.0
	if p.icon!="stem":a.shadow(Vector2(pos.x,490),140,15)
	match p.icon:
		"stem":
			a.sprite("flower",pos,size,p.color,0,sin(t*1.37+p.id)*.07)
		"mushroom":a.sprite("mushroom",pos-Vector2(0,lift),size,p.color)
		"fruits":
			_box(pos+Vector2(0,23),204,145,Color("#e9aa60"),34,7,Color("#fff1cc"),4)
			_box(pos+Vector2(0,20),189,120,Color("#ffe2ac"),26,0,Color("#cf873e"),4)
			for i in p.value:
				var n:int=mini(3,p.value-3*floori(i/3.0))
				var x:float=b._x(i%3,n,59,pos.x)
				var y:float=pos.y+(20 if p.value<=3 else (-10 if i<3 else 48))
				a.sprite("apple",Vector2(x,y-lift),59)
			if p.used:_ticks(pos-Vector2(0,79),p.value,CORAL)

func _pond() -> void:
	_ocean(Rect2(78,118,1124,548),Color("#294565db"))
	for i in 9:
		var xx:=129.0+fposmod(i*257.0,988)
		var yy:=459+sin(i*3.12)*31
		a.oval(Vector2(xx,yy),36,13,Color("#5d9a82b5"),.18)
	for side in [-1,1]:
		for i in 3:
			var stem:=Vector2(640+498*side+14*i,588)
			var top:=stem+Vector2((i-1)*14,-92-i*18)
			a.line(stem,top,Color("#569467"),8)
			a.line(top,top-Vector2(0,44),Color("#db9e61"),15)
	if b.data.n==0:
		_box(Vector2(640,308),322,133,Color("#456f8ed1"),51,0,Color("#b8e1eb"),3)
		canvas.label("一只也没有",Vector2(640,310),44,WHITE,295)

func _castle() -> void:
	# 后放的舷窗与门洞仍然需要显示在屋身上，按积木层级绘制，避免选取顺序影响成品。
	_box(Vector2(640,301),704,390,Color("#fff0d8de"),72,9,Color("#fffbea"),5)
	for side in [-1,1]:
		var x:float=640+side*318
		a.line(Vector2(x,150),Vector2(x,431),Color("#e5ac62"),9)
		a.bead(Vector2(x,150),11,GOLD)
		var flag:=[Vector2(x,164),Vector2(x-side*79,164),Vector2(x-side*79,241),Vector2(x-side*39,217),Vector2(x,242)]
		a.poly(flag,CORAL,4)
		canvas.star(Vector2(x-side*39,190),19,Color("#ffe89d"))
	for z in b.spots:
		var filled:bool=not z.items.is_empty() and not g.is_flying(z.items[0])
		var at:Vector2=z.at
		if b.stage==3:at.y-=finale*23
		if b.stage==4:at.x-=finale*36
		if b.stage==1:at+=Vector2(32*finale,-6*sin(finale*TAU))
		a.block(z.geometry,at,1.0,not filled)
	_tray(Vector2(640,602),minf(1150,146*b.pieces.size()+95),157,Color("#f9ca87"))
	for p in b.pieces:
		_box(p.home,119,124,Color("#fff0c4"),27,0,Color("#edb36c"),3)

func _trail() -> void:
	var pts:=[]
	for d in b.data.pattern:pts.append(d.at)
	_path(pts,86,Color("#58774497"))
	_path(pts,69,Color("#91be4e"))
	_path(pts,55,Color("#b7dc69"))
	for i in b.data.pattern.size():
		var d:Dictionary=b.data.pattern[i]
		var pos:Vector2=d.at
		if d.hole:
			_hole(pos,49,MILK)
		else:
			a.bead(pos,48,MILK,false)
			a.sprite(d.icon,pos,78,d.color,0,sin(t*1.36+i)*.079)
	for z in b.spots:
		if not z.items.is_empty() and not (g.is_flying(z.items[0]) and g.flight.at==z.at):
			var obj:Dictionary=b.pieces[z.items[0]]
			a.sprite(obj.icon,z.at,80,obj.color)
	# 只有孩子主动请求提示时才分出重复小组，留出独立发现规律的机会。
	if g.hint_active():
		for i in range(0,pts.size(),b.data.unit):
			var x0:float=pts[i].x-43
			var x1:float=pts[mini(i+b.data.unit-1,pts.size()-1)].x+43
			a.line(Vector2(x0,432),Vector2(x1,432),MILK,13)
			a.line(Vector2(x0,430),Vector2(x1,430),SEA,7)
	for p in b.pieces:
		_tray(p.at,179,159)

func _train() -> void:
	for i in 24:
		_box(Vector2(89+i*48,425),27,64,Color("#ad7144"),8,3,Color("#dc974b"),2)
	a.line(Vector2(60,404),Vector2(1214,404),Color("#65505a"),15)
	a.line(Vector2(60,398),Vector2(1214,398),Color("#aea0a0"),4)
	a.line(Vector2(135,347),Vector2(1154,347),Color("#70463a"),18)
	var left:float=b.data.wagons[0].at.x-171
	var engine:=Vector2(left,317)
	for i in 3:
		var phase:=fposmod(i*.33+t*.31,1.0)
		var steam:=engine+Vector2(-51+phase*74,-91-phase*82)
		a.circle(steam,15+phase*20,Color(1,1,1,.88-phase*.79))
	_box(engine+Vector2(-46,-63),34,73,Color("#4d5f84"),9,4,WHITE,2)
	_box(engine+Vector2(-46,-107),59,21,Color("#455987"),8,3,WHITE,2)
	_box(engine+Vector2(35,-27),96,134,CORAL,20,8,MILK,4)
	_box(engine+Vector2(35,-92),113,26,Color("#b64446"),13,3,MILK,2)
	_box(engine+Vector2(35,-44),63,50,Color("#c9f3fa"),15,0,WHITE,3)
	_box(engine+Vector2(-27,12),120,72,SKY,25,6,MILK,4)
	canvas.star(engine-Vector2(33,-11),20,GOLD)
	for x in [-40,43]:
		var q:=engine+Vector2(x,52)
		a.bead(q,31,INK,false)
		a.bead(q,18,GOLD)
	for w in b.data.wagons:
		var pos:Vector2=w.at
		_box(pos+Vector2(0,16),145,126,Color("#eeb05f"),21,8,MILK,3)
		_box(pos+Vector2(0,62),151,22,Color("#da8746"),11,4,MILK,2)
		for j in [-1,1]:
			var ctr:=pos+Vector2(j*43,82)
			a.bead(ctr,22.5,INK,false)
			a.bead(ctr,13,Color("#b18a70"),false)
		if w.empty:_hole(pos,53)
		else:
			a.bead(pos,54,MILK,false)
			canvas.label(str(w.value),pos,52,INK,82)
	_tray(Vector2(640,565),b.pieces.size()*209+81,185,Color("#ffedbb"))

func _dock() -> void:
	if b.stage<3:
		_ocean(Rect2(51,159,1178,321),Color("#64c7dfed"))
		var left:float=b.data.left
		for side in [-1,1]:
			var center:=Vector2(left*.5 if side<0 else 1280-left*.5,342)
			_box(center,left-26,169,Color("#b39e85"),24,9,Color("#ffe1a1"),4)
			_box(center-Vector2(0,57),left-27,71,Color("#8bc85e"),28,8,Color("#fff5c5"),3)
		a.line(Vector2(left-8,304),Vector2(1288-left,304),Color("#ab704c"),14)
		a.line(Vector2(left-8,382),Vector2(1288-left,382),Color("#ab704c"),14)
		for i in b.data.goal:
			var center:=Vector2(left+b.data.unit*(i+.5),342)
			_box(center,b.data.unit-6,99,Color("#f4faf7aa"),13,0,WHITE,3)
			_ticks(Vector2(center.x,216),i+1,SKY if i>=b.data.width else SEA)
		var x:float=clampf(left-67,71,1280-left-68)
		x=lerpf(x,1280-x,finale)
		var hop:float=absf(sin(finale*PI*b.data.goal))*37
		a.sprite("rabbit",Vector2(x,323-hop),111,0,0,.02,b.completed)
		_tray(Vector2(640,580),minf(1120,b.pieces.size()*259+82),157)
	else:
		_ocean(b.CARGO_WATER,Color("#64cae6da"))
		for j in 2:
			var center:=Vector2(341 if j==0 else 932,435)
			_boat_base(center,455,89,CORAL if j==0 else SEA)
			_ticks(center,b.data.goal if j==0 else b.data.got,SKY if j==0 else Color("#13a48b"))
		for i in b.data.goal:
			var x:float=b._x(i%4,4,82,341)
			a.crate(Vector2(x,347-floori(i/4.0)*78),76)
		_box(Vector2(640,353),96,86,MILK,31,7)
		canvas.label("=" if b.completed else "?",Vector2(640,348),60,INK,70)
		_tray(b.CARGO_TRAY.get_center(),b.CARGO_TRAY.size.x,b.CARGO_TRAY.size.y)

func _tree() -> void:
	for z in b.spots:
		var pos:Vector2=z.at
		var tint:Color=CORAL if z.id==0 else SKY
		_box(pos+Vector2(0,28),398,303,Color("#bd7443"),69,9,Color("#ffd192"),7)
		_box(pos+Vector2(0,47),363,231,Color("#ffe1a8"),72,0,Color("#d68f56"),6)
		var roof:=[pos+Vector2(-205,-83),pos-Vector2(0,197),pos+Vector2(205,-83)]
		a.poly(roof,tint.darkened(.23),26)
		a.poly([roof[0]-Vector2(0,12),roof[1]-Vector2(0,9),roof[2]-Vector2(0,12)],tint,22)
		a.sprite("squirrel",pos-Vector2(0,159+sin(finale*PI)*15),115,z.id,0,0,b.completed)
		if b.stage<=1 or (b.stage<=3 and z.id==0):
			var wanted:int=b.data.goal if z.id==0 else b.data.total-b.data.goal
			_box(pos-Vector2(0,61),229,66,MILK,28,4)
			a.dots(pos-Vector2(0,61),wanted,30,tint)
		else:
			_box(pos-Vector2(0,61),94,66,MILK,28,4)
			canvas.label("?",pos-Vector2(0,62),43,INK)
		_ticks(pos+Vector2(0,168),z.items.size(),tint)
	var q:=Vector2(640,234)
	a.bead(q,65,MILK,false)
	canvas.label(str(b.data.total),q,68,INK,93)
	for side in [-1,1]:
		a.line(q+Vector2(side*22,70),q+Vector2(side*65,106),MILK,12)
		_ticks(q+Vector2(side*68,133),b.spots[0 if side<0 else 1].items.size(),CORAL if side<0 else SKY)
	if b.stage>=4:
		for i in mini(3,b.past.size()):
			var p:=Vector2(640,433+50*i)
			_box(p,170,45,MILK,20,3)
			canvas.label("%d + %d" % [b.past[i],b.data.total-b.past[i]],p,30,INK,147)
	_tray(Vector2(640,605),minf(1150,145*b.data.total+80),149,Color("#ffe7b4"))

func _mirror() -> void:
	var cells:Array=b.data.grid
	var u:float=b.data.unit
	var horizontal:bool=b.data.horizontal
	var far:Vector2=cells.back()[1]
	var w:float=far.x-640+u*.5
	var h:float=far.y-399+u*.5
	var center:=Vector2(640,399)
	_box(center,2*w+31,2*h+27,Color("#69b7d9"),40,9,Color("#e2fbff"),5)
	for pair in cells:
		for i in 2:
			var tint:=Color("#cae5f8") if i==0 else Color("#f2fafc")
			_box(pair[i],u-7,u-7,tint,16,0,WHITE,2)
	for z in b.spots:
		if not z.items.is_empty() and not g.is_flying(z.items[0]):
			var p:Dictionary=b.pieces[z.items[0]]
			a.sprite("flake",z.at,u*.73,p.color)
	var v:=Vector2(w+4.0,0) if horizontal else Vector2(0,h+4.0)
	a.line(center-v,center+v,Color("#51a0c5"),19)
	a.line(center-v,center+v,Color("#ffce5d"),12)
	a.line(center-v,center+v,Color("#fff0b5"),4)
	for s in [-1,1]:a.bead(center+s*v,12.5,GOLD)
	if g.hint_active() and not g.advice.is_empty():
		var m:Dictionary=b.pieces[g.advice[0]]
		var r:Dictionary=b.spots[g.advice[1]]
		for k in 12:a.circle(m.at.lerp(r.at,k/12.0),3.8,Color("#757cabbf"))

func _bowl(p:Vector2,n:int,tint:Color) -> void:
	a.oval(p+Vector2(0,38),144,55,Color("#aa693c4a"))
	a.oval(p+Vector2(0,8),146,91,tint.darkened(.18))
	a.oval(p,147,92,tint)
	a.oval(p-Vector2(0,4),130,77,MILK)
	a.oval(p-Vector2(0,4),118,69,Color("#ffe9bd"))
	for i in n:
		var row:=floori(i/5.0)
		var count:=mini(5,n-row*5)
		var pp:=Vector2(b._x(i%5,count,43,p.x),p.y-9+(0 if n<=5 else (-26 if row==0 else 24)))
		a.sprite("star_cookie",pp,45)
	_ticks(p+Vector2(0,86),n,tint)

func _bake() -> void:
	var target:bool=b.stage>=4
	var total:int=b.data.goal
	var answer:String="?" if not b.completed else str(total)
	var west:=Vector2(237,233)
	var east:=Vector2(1040,233)
	_bowl(west,b.data.b if target else b.data.a,Color("#de7356"))
	_box(Vector2(438,236),78,78,MILK,31,6)
	_box(Vector2(837,236),78,78,MILK,31,6)
	canvas.label("+",Vector2(438,231),52,INK)
	canvas.label("=",Vector2(837,231),52,INK)
	if target:
		_bowl(east,b.data.a,SEA)
		a.bead(Vector2(640,234),78,MILK,false)
		canvas.label(answer,Vector2(640,231),68,INK)
	else:
		_bowl(Vector2(640,233),b.data.b,SKY)
		a.bead(east,78,MILK,false)
		canvas.label(answer,east,68,INK)
	_tray(Vector2(700,536),592,254,Color("#b3bbb8"))
	for p in b.pieces:
		if p.icon!="star_cookie":continue
		canvas.star(p.at+Vector2(0,3),42,Color("#d3ddd9"))
		canvas.star(p.at,42,Color("#7a797c"))
		canvas.star(p.at+Vector2(0,4),38,Color("#88898c"))
	_ticks(Vector2(699,409),b.data.got,SEA)
	_box(Vector2(247,538),207,208,Color("#ffdda4"),54,8)
	if g.hint_active():canvas.star(Vector2(304,449),17,GOLD)

func _bay() -> void:
	_ocean(Rect2(68,158,1145,499),Color("#3399b9cd"))
	if b.stage<4:
		_box(Vector2(640,188),438,107,MILK,39,7)
		var gap:=91
		var seq:=[str(b.data.n),"-",str(b.data.want),"=",str(b.data.n-b.data.got) if b.completed else "?"]
		for i in seq.size():
			var pos:=Vector2(640+(i-2)*gap,182)
			canvas.label(seq[i],pos,52,CORAL if i==2 else INK,81)
	else:_number_request(Vector2(640,190),b.data.want,SKY)
	_ticks(Vector2(606,611),b.data.got if b.stage<4 else b.data.n-b.data.got,CORAL if b.stage<4 else SKY)

func _market() -> void:
	_box(Vector2(303,309),377,345,Color("#d08747"),53,12,Color("#ffdaa0"),6)
	_box(Vector2(303,315),340,292,Color("#fff2d4"),39,0,Color("#dda168"),6)
	_awning(Vector2(303,159),423,73,7,CORAL)
	a.shadow(Vector2(303,367),177,22)
	a.sprite("bread",Vector2(303,285),181,1,b.stage+b.round_no)
	_box(Vector2(303,425),258,78,Color("#ffdf85"),29,6)
	canvas.label("%d 元"%b.data.goal,Vector2(303,424),46,INK,180)
	_tray(Vector2(821,314),501,308,Color("#aee2cb"))
	_box(Vector2(818,163),260,79,Color("#169b87"),29,5)
	canvas.label("已付 %d 元"%b.data.got,Vector2(818,161),37,WHITE,223)
	_tray(Vector2(640,590),b.pieces.size()*162+39,174,Color("#ffdda6"))

func _sea() -> void:
	var sea=b.boat
	_box(Vector2(393,399),704,570,Color("#4aadc8"),34,9,Color("#fff4d3"),6)
	for x in 5:
		for y in 4:
			var at:=Vector2i(x,y)
			var pos:Vector2=sea.point(at)
			var color:=Color("#83d6dd") if (x+y)%2==0 else Color("#74cbd9")
			_box(pos,129,129,color,21,0,CLEAR,0)
			a.arc(pos+Vector2(-36,21),14,.72,2.4,Color("#cdf7ef9e"),3)
			a.arc(pos+Vector2(-14,21),14,.72,2.4,Color("#cdf7ef9e"),3)
			if at in sea.rocks:a.sprite("rock",pos,108)
			elif at==sea.goal:a.sprite("tower",pos,110)
			elif at in sea.left:a.sprite("shell",pos,102,0,0,sin(t*2)*.1)
			elif not sea.program and not g.traveling() and abs(at.x-sea.pos.x)+abs(at.y-sea.pos.y)==1:
				_rings(pos,22,Color("#fffcdaa8"),5)
				a.circle(pos,10,Color("#fffbccaa"))
	var p:Vector2=sea.point(sea.pos)
	if sea.program:
		var preview:Array=sea.preview()
		for i in range(1,preview.size()):
			var from:Vector2=sea.point(preview[i-1])
			var to:Vector2=sea.point(preview[i])
			for k in range(1,8):a.circle(from.lerp(to,float(k)/8.0),5.3,Color("#fff0a5"))
			a.bead(to+Vector2(36,-36),19,GOLD,false)
			canvas.label(str(i),to+Vector2(36,-37),25,INK)
		var span:int=sea.CAP
		_box(Vector2(996,163),453,80,MILK,24,5)
		for i in span:
			var center:=Vector2(b._x(i,span,47,996),161)
			if i<sea.queue.size():a.sprite("arrow",center,46,0,0,sea.queue[i]*PI*.5)
			else:a.circle(center,16,Color("#e7ceb0"))
	else:
		_box(Vector2(994,161),380,81,MILK,29,5)
		if sea.shells.size()>0:
			a.sprite("shell",Vector2(913,161),70)
			canvas.label("%d / %d"%[sea.shells.size()-sea.left.size(),sea.shells.size()],Vector2(1040,160),40,INK)
		else:
			canvas.label("去灯塔",Vector2(961,158),37,INK,178)
			a.sprite("tower",Vector2(1084,160),69)
	if g.sketch.size()>1:
		for i in range(1,g.sketch.size()):
			var before:Vector2=sea.point(g.sketch[i-1])
			var after:Vector2=sea.point(g.sketch[i])
			a.line(before,after,Color("#f9eee3de"),15)
			a.line(before,after,Color("#23a48f"),9)
			a.bead(after,12,GOLD)
		if not sea.program:p=sea.point(g.sketch.back())
	if g.traveling():p=g.voyage_position()
	a.shadow(p+Vector2(0,45),109,13)
	a.sprite("ship",p+Vector2(0,3*sin(t*1.9)),116,2,0,.043*sin(t*2))

func _post() -> void:
	var step:float=b.data.step
	var first:Vector2=b.data.grid[0].at
	if b.stage<=2:
		var x0:float=first.x-step*.81
		var y0:float=first.y-step*.81
		for i in b.data.rows:
			var q:=Vector2(x0,first.y+i*step)
			_box(q,step*.62,step*.62,MILK,23,6)
			a.sprite(b.data.kinds[i],q,step*.49,-1)
		for i in b.data.cols:
			var q:=Vector2(first.x+i*step,y0)
			_box(q,step*.62,step*.62,MILK,23,6)
			a.sprite("paint",q,step*.56,b.data.colors[i])
	for cell in b.data.grid:
		var pos:Vector2=cell.at
		_box(pos,step-7,step-7,Color("#ffdf94") if cell.hole else MILK,23,6)
		_box(pos,step-20,step-20,Color("#ffedbc") if cell.hole else Color("#fff9e8"),17,0,Color("#ebba72"),3)
		if not cell.hole:
			a.sprite("stamp" if b.stage>=3 else "letter",pos,step*.78,cell.color,0,0,false,{"mark":cell.icon})
		elif b.stage<3:
			a.line(pos-Vector2(step*.22,0),pos+Vector2(step*.22,0),Color("#b58345"),11)
		else:_hole(pos,40)
	_tray(Vector2(996,403),372,ceili(b.pieces.size()*.5)*157+42,Color("#f8cca1"))
