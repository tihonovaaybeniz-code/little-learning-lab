extends "res://paint/outing/ui.gd"
## 工具盘和展台共用一套实物按钮。次级选择用整块面板承载，不缩小主画布。
func _draw() -> void:
	if g==null or g.closing:return
	buttons=Layout.page(g)
	modal_buttons={}
	match g.page:
		"studio":_studio()
		"kiln":_kiln()
		"shelf":_gallery()
		_ :_single()
	if not g.modal.is_empty():
		modal_buttons=Layout.popup(g)
		_popup()
	if g.pressed.begins_with("color/") and g.finger.distance_to(g.down)>16.0:
		var index := int(g.pressed.get_slice("/",1))
		var p := Vector2(clampf(g.finger.x,24,1256),clampf(g.finger.y-38,124,687))
		Pigment.dot(self,p,21,WHITE,false)
		Pigment.dot(self,p,18,PALETTE[index])

func _paragraph(text: String, point: Vector2, width: float, size: int = 23) -> void:
	var count := maxi(1,floori(width/size))
	var rows := []
	var rem := text
	# 让停顿尽量落在一行末尾，避免中文标点挂在下一行开头。
	while not rem.is_empty():
		var n := mini(count,rem.length())
		if n<rem.length() and rem.substr(n,1) in ["。","！","，","？","、"]:n+=1
		rows.append(rem.left(n))
		rem=rem.substr(n)
	for i in rows.size():
		label(rows[i],point+Vector2(0,(i-(rows.size()-1)*0.5)*(size+6)),size,ink,width)

func _commission(order: Array) -> void:
	plate(Rect2(28,216,223,224),WARM,34,6,WHITE,3)
	icon("motif",Vector2(72,262),28,PALETTE[order[7]],order[6])
	label(order[1],Vector2(164,261),28,ink,121)
	_paragraph(order[2],Vector2(139,355),189,22)
	_button("idea","再听一遍","idea",LIGHT,ink,HONEY,24)
	plate(Rect2(1024,218,231,334),WARM,34,6,WHITE,3)
	plate(Rect2(1051,242,174,48),LEMON,25,3,WHITE,2)
	if g.sample_step<0:
		label("试一试",Vector2(1138,265),24,BROWN,144)
		_paragraph(order[3],Vector2(1139,376),194,23)
		icon("hand",Vector2(1080,489),25,ORANGE)
		label("自己来",Vector2(1165,489),26,TEAL,116)
		_button("parts","分步看","book",LIGHT,ink,PLUM,27)
	else:_sample_parts(order)
	_button("make","我来做","shape",TEAL,WHITE,ORANGE,30)

func _sample_parts(order: Array) -> void:
	var step: int=g.sample_step
	var image: String=["form","finish","motif","spin"][step]
	var tint: Color=[Vessel.TERRA,PALETTE[order[5]],PALETTE[order[7]],TEAL][step]
	var id: int=[order[4],order[8],order[6],0][step]
	var caption: String=[Lines.FORMS[order[4]],Lines.FINISH[order[8]],Lines.MOTIFS[order[6]],"看另一面"][step]
	label(g.STEP_LABEL[step],Vector2(1138,265),24,BROWN,144)
	draw_circle(Vector2(1139,369),62,BROWN if tint.get_luminance()>0.72 else LIGHT,true,-1,true)
	icon(image,Vector2(1139,369),53,tint,id)
	label(caption,Vector2(1139,462),27,ink,166)
	for i in 4:Pigment.dot(self,Vector2(1082+i*38,511),10 if i==step else 7,TEAL if i==step else TOAST)
	_button("parts","下一步" if step<3 else "再看一次","next" if step<3 else "retry",LIGHT,ink,TEAL,24)
	_button("previous_step","上一步" if step>0 else "回灵感卡","prev",WARM,ink,TEAL,24)
	if step==2 and not g.top and not g.spinning:
		var turn: float=(g.focal.x-0.5)*TAU+g.heading
		if cos(turn)<0.77:return
		var p := Clay.map_uv(g.sample.body,g.focal,g.heading)
		var left := p.x>640
		var delta := Vector2(-72 if left else 72,-47)
		var mark: Dictionary=g.demonstration.marks[-1]
		var r: float=g.sample.body.h*mark.path[0].w+6
		draw_arc(p,r,0,TAU,42,WHITE,3.8,true)
		draw_arc(p,r+3,0,TAU,42,TEAL,2.0,true)
		icon("stamp",p+delta,26,tint)

func _piece_info() -> void:
	var stored: Dictionary=g.preview
	var order: Array=Lines.ORDERS[stored.world]
	var title := "彩陶出炉啦" if g.page=="result" else ("已经烧好" if stored.fired else "还没烧制")
	var fill := LIGHT if stored.fired else MINT
	plate(Rect2(28,229,220,279),WARM,33,6,WHITE,3)
	var at := Vector2(139,297)
	draw_circle(at,51,fill,true,-1,true)
	if g.page=="result":
		icon("star",at,43,HONEY)
		for side in [-1,1]:star(at+Vector2(side*57,-32),10,HONEY)
	else:icon("motif",at,37,PALETTE[order[7]],order[6])
	label(title,Vector2(139,377),28,BRICK if stored.fired else TEAL,192)
	label("第 "+str(stored.world+1)+" 岛",Vector2(139,423),21,BROWN,183)
	label("灵感  "+order[1],Vector2(139,462),23,ink,190)
	plate(Rect2(1037,229,214,279),WARM,33,6,WHITE,3)
	icon("finish",Vector2(1144,316),59,stored.record.glaze,stored.record.finish)
	label(Lines.FINISH[stored.record.finish],Vector2(1144,405),27,ink,167)
	label("转一转看看",Vector2(1144,460),23,BROWN,171)
	if g.page=="result":
		_button("shelf","我的展台","shelf",LIGHT,ink,TEAL,25)
		_button("new","再做一个","new",TEAL,WHITE,ORANGE,27)
		_button("map","回小岛","map",RED,WHITE,ORANGE,25)
		if g.hub.motion:
			for i in 6:
				var a: float=0.8+0.24*sin(g.clock*1.8+i*2.4)
				var p := Vector2(640+(242+29*(i%3))*(-1 if i%2 else 1),202+47*i)
				star(p,12.0*a,LEMON if i%2 else WHITE)
	else:
		if buttons.has("edit"):_button("edit","接着做","shape",TEAL,WHITE,ORANGE,28)
		_button("remove","移除","trash",WARM,BRICK,RED,24)

func _single() -> void:
	var back_name := "回展台" if g.page=="viewer" else "回陶轮"
	_button("return",back_name,"prev",WARM,ink,TEAL)
	_button("inside","看侧面" if g.top else "俯着看","form" if g.top else "inside",LIGHT,ink,TEAL,26,g.top,1)
	_turn_buttons()
	if not g.top:_arrow_pair()
	if g.page=="sample":_commission(g.order)
	else:_piece_info()

func _gallery() -> void:
	_button("return","回陶轮" if g.prior=="studio" else "回去","prev",WARM,ink,TEAL)
	_button("filter","只看本岛" if not g.local_filter else "看全部","map",MINT,ink,TEAL,25,g.local_filter)
	icon("shelf",Vector2(476,140),31,ORANGE)
	label("我的展台",Vector2(603,139),34,ink,193)
	label(str(g.names.size())+" 件",Vector2(770,141),24,BROWN,100)
	if g.names.is_empty():
		plate(Rect2(389,264,502,249),WARM,43,8,WHITE,3)
		icon("shelf",Vector2(640,336),58,HONEY)
		label("这里还空着",Vector2(640,425),30,ink,421)
		label("烧好一件，就能来这里转着看",Vector2(640,470),22,BROWN,430)
		return
	for i in g.items.size():
		var box := Layout.card(i)
		var mid := box.get_center()
		var item: Dictionary=g.items[i]
		if _down("piece/"+str(i)):plate(box.grow(-1.0),Color("#ffe69c11"),32,0,TEAL,4.0)
		if item.is_empty():
			icon("retry",mid,30,BROWN)
			label("暂时打不开",mid+Vector2(0,65),21,BROWN,185)
			continue
		if g.small_tables[i].waiting():
			for j in 3:Pigment.dot(self,mid+Vector2(-25+25*j,-11),7,[ORANGE,TEAL,LEMON][j])
		var p := box.position+Vector2(41,38)
		icon("star" if item.fired else "shape",p,23,ORANGE)
		var order: Array=Lines.ORDERS[item.world]
		label("第 "+str(item.world+1)+" 岛",Vector2(mid.x-67,box.position.y+183),21,ink,128)
		label("彩陶" if item.fired else "未烧制",Vector2(mid.x+51,box.position.y+183),21,TEAL if item.fired else BROWN,118)
		var spot := Vector2(box.end.x-42,box.position.y+38)
		draw_circle(spot,21,TOAST,true,-1,true)
		icon("motif",spot,15,PALETTE[order[7]],order[6])
	if g.sheet_count()>1:
		_button("before","","prev",WARM,ink,TEAL)
		_button("after","","next",WARM,ink,TEAL)
		label(str(g.sheet+1)+" / "+str(g.sheet_count()),Vector2(640,658),29,ink,176)
	else:label("点一件，转着看",Vector2(640,660),25,BROWN,512)

func _kiln() -> void:
	# 护罩两边合拢，透过耐热窗仍可看到同一个陶器的升温、冷却和釉层变化。
	var hot: bool=g.phase==1
	var t := clampf(g.elapsed/0.69,0.0,1.0)
	var closed := t*t*(3.0-2.0*t) if hot else 1.0-smoothstep(1.32,2.05,g.elapsed)
	if not g.hub.motion:closed=1.0 if hot else 0.0
	var q := 0.5+0.5*sin(g.elapsed*5.0) if g.hub.motion else 0.5
	draw_rect(Rect2(0,96,1280,624),Color("#5c34472b"))
	var shade := Color("#c66a46") if hot else Color("#77b39f")
	for s in [-1.0,1.0]:
		var x: float=640+s*(350-closed*78)
		plate(Rect2(x-58,152,116,421),shade,51,5,Color("#fbe1a8"),5)
		for j in 5:
			var y := 178+70*j
			plate(Rect2(x-39,y,78,56),shade.lightened(0.18+0.1*(j%2)),22,2,shade,2)
			draw_circle(Vector2(x,y+26),8,Color("#83473486"))
		plate(Rect2(x-23,510,46,43),LEMON,18,3,WHITE,2)
		icon("fire" if hot else "glaze",Vector2(x,530),17,TEAL)
	draw_arc(Vector2(640,391),266,PI+0.09,TAU-0.09,52,Color("#fce3aa"),27,true)
	draw_arc(Vector2(640,391),266,PI+0.09,TAU-0.09,52,shade,19,true)
	plate(Rect2(278,569,724,117),shade,43,9,Color("#ffdfad"),4)
	var progress := minf(1.0,g.elapsed/(2.5 if hot else 2.1))
	for i in 3:
		var x := 457+i*183
		var p := Vector2(x,627)
		draw_circle(p,42,shade.darkened(0.22),true,-1,true)
		if progress*3.0>=i:icon("fire" if hot else "glaze",p,29+q*6,Color("#8ddff1"))
		else:draw_circle(p,12,Color("#ffc991"),true,-1,true)
	for i in 2:
		for j in 3:draw_circle(Vector2(533+i*183+j*17,627),4,Color("#fee3b2"))
	for s in [-1.0,1.0]:
		for i in 4:
			var p := Vector2(640+s*(420+17*(i%3)),470-71*i)
			if g.hub.motion:p.y-=fposmod(42*g.elapsed+26*i,45.0)
			if hot:star(p,9+3*q,LEMON)
			else:draw_arc(p,11+4*q,0,TAU,20,WHITE,3,true)

func _popup() -> void:
	draw_rect(Rect2(0,96,1280,624),DIM)
	plate(Rect2(157,118,966,548),WARM,47,10,WHITE,5)
	var titles := {"colors":"挑一个喜欢的颜色","blend":"一起来调色","finish":"想要什么样的光？",
		"motifs":"选一枚小印章","confirm_fire":"准备好了吗？","switch":"换一件接着做？",
		"failed":"作品还没存好","delete":"请大人帮忙","broken":"这件作品暂时打不开"}
	var title: String=titles[g.modal]
	if g.modal=="switch" and g.requested.is_empty():title="换一团新泥巴？"
	if g.modal=="failed" and g.book.issue=="full":title="展台装满啦"
	label(title,Vector2(640,174),37,ink,689)
	_button("close","","close",LIGHT,ink,BRICK)
	match g.modal:
		"colors","blend":_colors()
		"motifs":_stamp_book()
		"finish":_finishes()
		"confirm_fire":_small_door()
		_ :_protect()

func _colors() -> void:
	var blend: bool=g.modal=="blend"
	for i in 12:
		var mark: bool=i in g.swatches if blend else g.clay.selected==PALETTE[i]
		_swatch(i,modal_buttons["color/"+str(i)],true,mark)
	if not blend:
		_button("blend","自己调色","blend",LIGHT,ink,TEAL,30)
		return
	for j in 2:
		var center := Vector2(316+181*j,488)
		var color: Color=PALETTE[g.swatches[j]] if j<g.swatches.size() else TOAST
		draw_circle(center,44,WHITE,true,-1,true)
		draw_circle(center,41,TOAST,true,-1,true)
		draw_circle(center,37,WARM,true,-1,true)
		if j<g.swatches.size():Pigment.dot(self,center,34,color)
		else:icon("glaze",center,24,color)
	icon("add",Vector2(408,489),22,TEAL)
	icon("next",Vector2(626,495),27,TEAL)
	_button("empty","再调一次","undo",LIGHT,ink,BROWN,24)
	var full: bool=g.swatches.size()==2
	var color: Color=g.mixed() if full else TOAST
	var r := _cap("mixed",MINT if full else LIGHT,WHITE,4,39)
	var p := r.get_center()+Vector2(-76,-7)
	draw_colored_polygon(sheet.arc(p.x,p.y,57,44,0,180),MILK)
	draw_colored_polygon(_oval(p.x,p.y,57,20),Color("#d69960"))
	draw_colored_polygon(_oval(p.x,p.y-3,57,20),WHITE)
	draw_colored_polygon(_oval(p.x,p.y-2,48,15),color)
	draw_arc(p+Vector2(0,5),34,0.96,2.23,16,TOAST,5.0,true)
	if full:icon("glaze",p-Vector2(0,24),21,color)
	label("带回去" if full else "还差一种" if not g.swatches.is_empty() else "选两种",r.get_center()+Vector2(59,0),28,ink,139)

func _stamp_book() -> void:
	for k in 10:
		var id: int=g.motif_page*10+k
		var on: bool=id==g.clay.motif
		var r := _cap("motif/"+str(id),LIGHT if on else MILK,TEAL if on else TOAST,4 if on else 2,31)
		var p := r.get_center()
		# 白色或浅色釉料放在深色小底盘上，按钮仍能看清。
		var color: Color=g.clay.selected
		draw_circle(p-Vector2(0,16),42,BROWN if color.get_luminance()>0.72 else Color("#ffefd7"),true,-1,true)
		icon("motif",p-Vector2(0,16),36,color,id)
		label(Lines.MOTIFS[id],p+Vector2(0,42),24,ink,134)
		if on:
			draw_circle(p+Vector2(59,-41),15,TEAL,true,-1,true)
			icon("check",p+Vector2(59,-41),12,WHITE)
	_button("before","","prev",LIGHT,ink,TEAL)
	_button("after","","next",LIGHT,ink,TEAL)
	for i in 2:
		Pigment.dot(self,Vector2(619+42*i,575),11 if i==g.motif_page else 8,TEAL if i==g.motif_page else TOAST)

func _finishes() -> void:
	for i in 3:
		var c: Color=g.clay.data.glaze
		var on: bool=g.clay.data.finish==i
		var r := _cap("finish/"+str(i),LIGHT if on else MILK,TEAL if on else TOAST,4 if on else 2.5,37)
		var p := r.get_center()
		draw_circle(p-Vector2(0,30),91,Color("#fbe3c8") if c.get_luminance()<0.68 else Color("#c9e6e2"),true,-1,true)
		icon("finish",p-Vector2(0,30),87,c,i)
		label(Lines.FINISH[i],p+Vector2(0,91),30,ink,207)
		if on:
			draw_circle(p+Vector2(91,-97),19,TEAL,true,-1,true)
			icon("check",p+Vector2(91,-97),16,WHITE)
	label("试着换一层，再转一转",Vector2(640,596),27,BROWN,719)

func _small_door() -> void:
	var door := _cap("fire",Color("#e7854c"),Color("#ffd375"),6,120)
	var p := door.get_center()
	plate(Rect2(p.x-141,p.y-122,282,213),Color("#b84f39"),93,3,Color("#fcb56a"),4)
	plate(Rect2(p.x-111,p.y-103,222,177),Color("#65323a"),86,4,Color("#803a2d"),5)
	icon("fire",p-Vector2(0,12),71,RED)
	for s in [-1,1]:
		Pigment.dot(self,p+Vector2(126*s,-10),13,LEMON)
		for i in 3:
			var pos := p+Vector2(s*(219+21*(i%2)),i*68-79)
			star(pos,15+4*(i%2),LEMON if i%2==0 else ORANGE)
	var label_pos := p+Vector2(0,117)
	plate(Rect2(label_pos-Vector2(117,29),Vector2(234,56)),LEMON,24,3,WHITE,2)
	label("点这里烧制",label_pos,28,ink,204)
	_button("cancel","再做一会儿","prev",LIGHT,ink,TEAL,25)

func _protect() -> void:
	match g.modal:
		"switch":
			icon("shelf",Vector2(640,281),63,ORANGE)
			var protected_now: bool=g.book.matches()
			label("原来的作品会留在展台上" if protected_now else "换之前，先把这件收上展台",Vector2(640,392),30,ink,806)
			_button("cancel","继续做这件","prev",LIGHT,ink,TEAL,27)
			var action := "换新泥巴" if g.requested.is_empty() else "接着做"
			_button("switch",action if protected_now else "先收好再换","check",TEAL,WHITE,TEAL,29)
		"failed":
			var reason := "请大人帮忙留一点存储空间，再点重试"
			if g.book.issue=="full":reason="请大人整理展台，再点重试"
			label(reason,Vector2(640,258),30,ink,822)
			label("这一件还在手里",Vector2(640,315),26,BROWN,767)
			_button("manage","去展台看看","shelf",LIGHT,ink,BROWN,25)
			_button("cancel","先回来","prev",WARM,ink,TEAL,27)
			_button("retry","重试保存","retry",TEAL,WHITE,TEAL,29)
		"delete","broken":
			icon("trash",Vector2(640,281),52,RED)
			label("从展台移除这一件作品？" if g.modal=="delete" else "请大人检查，或保留这条记录",Vector2(640,372),29,ink,774)
			label("移除后不能从展台恢复",Vector2(640,419),23,BRICK,776)
			_button("cancel","我想留着","prev",MINT,ink,TEAL,29)
			_button("hold","按住 3 秒移除","trash",RED,WHITE,BRICK,27)
			if g.held>0.0:
				var h: Rect2=modal_buttons.hold
				var start := h.position+Vector2(32,h.size.y-8)
				var end := start+Vector2(maxf(1,(h.size.x-64)*g.held/Layout.HOLD),0)
				Pigment.stroke(self,PackedVector2Array([start,end]),LEMON,6.0)
