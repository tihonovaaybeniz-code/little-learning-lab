extends Control
## 地图和邮票簿读同一份进度。点击已解锁邮票进入重温，锁住的节点不会创建副本。
const UI=preload("res://src/ui.gd")
const Doll=preload("res://src/cast.gd")
signal launched(id:int)
signal read_stamp(id:int)
signal changed_page(index:int)
signal refused
signal leave
signal alternate
var book
var showing_stamps:=false
var area:=0
var points: Array[Vector2]=[]
var air: Control
var pinned=false
var down_point:Vector2

func setup(s,idx:int,is_book:bool) -> void:
	book=s
	area=idx
	showing_stamps=is_book
	mouse_filter=MOUSE_FILTER_STOP
	UI.circle(self,"home",Vector2(76,71),func():leave.emit(),UI.PAPER,"Home")
	UI.button(self,Rect2(1165,26,234,97),"地图" if is_book else "邮票簿","map" if is_book else "book",func():alternate.emit(),UI.PAPER,"SwitchAtlas",29)
	if is_book:_book()
	else:_places()
	var max_page:int=7 if is_book else 4
	if idx>0:UI.circle(self,"back",Vector2(73,423),func():changed_page.emit(area-1),UI.PAPER,"PrevRegion",92)
	if idx<max_page:UI.circle(self,"arrow",Vector2(1367,423),func():changed_page.emit(area+1),UI.PAPER,"NextRegion",92)
	var w:float=(max_page+1)*61.
	UI.panel(self,Rect2(720-w/2.-22,723,w+44,57),Color("fff8eb"),30,Color.WHITE,3,4)
	for i in max_page+1:
		var b=UI.key(self,Rect2(720-w/2.+i*61,714,61,77),"Page"+str(i),_change.bind(i))
		if i==area:
			UI.icon(b,"flower",Vector2(30,38),47)
		else:
			UI.panel(b,Rect2(19,27,22,22),Color("d9bbbd"),11,Color.TRANSPARENT,0,0)

func _change(i:int) -> void:
	if i!=area:changed_page.emit(i)

func _places() -> void:
	var section:Array=book.REGIONS[area]
	var n:int=section[1]-section[0]+1
	var first:int=section[0]
	UI.badge(self,"第 %d 站     %s"%[area+1,book.TITLES[area]],Rect2(475,36,490,80),UI.PAPER,37)
	UI.icon(self,"leaf",Vector2(475,74),71).rotation=-.4
	UI.icon(self,"flower",Vector2(962,73),74)
	for i in n:
		var pt=Vector2(206+i*(1028./(n-1)),409+89*cos(float(i)*1.89+.42))
		points.append(pt)
		var id=first+i
		var info=book.all[id-1]
		var open:bool=book.can_open(id)
		var complete:bool=id<=book.data.done
		var r=Rect2(pt-Vector2(74,74),Vector2(148,148))
		var b=UI.key(self,r,"Visit"+str(id),_launch.bind(id))
		var fill:=Color("ffe099") if open else Color("b3a3ba")
		if complete: fill=Color("89dfca")
		UI.panel(b,Rect2(0,7,148,146),fill.darkened(.26),74,Color.WHITE,5,12)
		UI.panel(b,Rect2(0,0,148,145),fill,74,Color.WHITE,5)
		UI.panel(b,Rect2(15,14,118,116),Color("fff8dc") if open else Color("dfd4de"),60,Color("fdfaf7"),3,0)
		UI.icon(b,"lock" if not open else info.item,Vector2(74,71),86)
		var idx_label=UI.panel(b,Rect2(3,1,48,48),Color("955578") if open else Color("8f7b91"),23,Color.WHITE,3,4)
		UI.label(idx_label,str(id),Rect2(1,1,46,45),23,Color.WHITE)
		if complete:UI.icon(b,"check",Vector2(133,113),58)
		if open and not complete:
			UI.icon(b,"spark",Vector2(128,6),69)
			var up=UI.icon(self,"hand",pt+Vector2(-1,-124),90)
			up.rotation=.30
			if not book.settings.calm:UI.pulse(up,.072,.78)
		# 第三站七个节点同屏，给相邻底板保留至少十二个设计单位。
		var tag_width=minf(190.,1028./(n-1)-12.)
		var plate_color=UI.PAPER if open else Color("eee5f1")
		UI.badge(self,info.title,Rect2(pt.x-tag_width*.5,pt.y+87,tag_width,49),plate_color,24)
	var lead:int=mini(26,int(book.data.done)+1)
	UI.button(self,Rect2(1037,675,342,98),"继续送信" if book.data.done<26 else "回味结局","play",_launch.bind(lead),UI.GOLD,"Resume",34)
	UI.badge(self,"收集  %d / 26"%book.data.done,Rect2(55,698,256,65),UI.PAPER,28)
	queue_redraw()

func _book() -> void:
	var first:int=book.CHAPTER_ENDS[area-1]+1 if area>0 else 1
	var last:int=book.CHAPTER_ENDS[area]
	var n:int=last-first+1
	UI.panel(self,Rect2(144,126,1152,570),Color("ae667c"),52,Color("ffebe2"),6,16)
	UI.panel(self,Rect2(161,119,1118,557),Color("fff2ce"),43,Color("ffebbc"),6,7)
	UI.panel(self,Rect2(172,116,1096,549),UI.PAPER,36,Color("fffdf7"),4,4)
	UI.badge(self,"我的邮票簿   %d / 26"%book.data.done,Rect2(471,38,498,87),Color("ffcfcb"),35)
	UI.label(self,"第 %d 章"%[area+1],Rect2(367,142,706,54),33)
	for i in n:
		var id:int=first+i
		var info:Dictionary=book.all[id-1]
		var x:float=720.+(float(i)-(n-1)*.5)*minf(325.,999./n)
		var rect=Rect2(x-108,226,216,298)
		var reached:bool=book.data.done>=id
		var b=UI.key(self,rect,"Stamp"+str(id),_stamp.bind(id))
		UI.panel(b,Rect2(0,0,216,298),Color("ffe8db") if reached else Color("eee5df"),25,Color.WHITE,7,8)
		for j in 8:
			UI.panel(b,Rect2(12+25*j,-6,14,14),UI.PAPER,7,Color.TRANSPARENT,0,0)
			UI.panel(b,Rect2(12+25*j,290,14,14),UI.PAPER,7,Color.TRANSPARENT,0,0)
		UI.label(b,"%02d"%id,Rect2(13,8,57,52),26,Color("995267"))
		UI.icon(b,info.item if reached else "lock",Vector2(108,132),140 if reached else 79)
		UI.label(b,info.title if reached else "还在路上",Rect2(12,217,192,59),25)
		if reached:
			var tag:String={"away":"暂时离开","home":"已送达","help":"一起帮忙","news":"来信啦"}[book.contact_state(id)]
			UI.badge(self,tag,Rect2(x-86,540,172,56),Color("cff4e2"),23)
	UI.label(self,"点一枚邮票，听听老朋友的回信",Rect2(288,600,864,45),25,Color("985374"))

func _launch(id:int) -> void:
	if book.can_open(id):launched.emit(id)
	else:
		refused.emit()
		var b=get_node_or_null("Visit"+str(id))
		if b:UI.nudge(b)

func _stamp(id:int) -> void:
	if id<=book.data.done:read_stamp.emit(id)
	else:refused.emit()

func _draw() -> void:
	if showing_stamps or points.size()<2:return
	var route=Curve2D.new()
	for pt in points:route.add_point(pt,Vector2(-64,0),Vector2(64,0))
	var path=route.get_baked_points()
	draw_polyline(path,Color("b69079"),38.,true)
	draw_polyline(path,Color("ffe7a9"),30.,true)
	var pos:=0.
	while pos<route.get_baked_length():
		draw_circle(route.sample_baked(pos),6.0,Color.WHITE)
		pos+=24.

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			down_point=e.position
			pinned=true
		elif pinned:
			pinned=false
			var offset=e.position.x-down_point.x
			if absf(offset)>137.:
				_change(clampi(area+(1 if offset<0 else -1),0,7 if showing_stamps else 4))
