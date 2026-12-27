extends RefCounted
## 沿用地图插画、课堂徽章和同一组触点。缩略图只作提示，整张卡片都能点。
const COLORS:=[Color("#E96657"),Color("#159B92"),Color("#477FC1"),Color("#BD6AA3"),Color("#337C8C"),Color("#B16D37")]
const HONEY:=Color("#FFDEA5")
const MILK:=Color("#FFF9EA")
const TEAL:=Color("#176A6C")

static func layout(ui,paths:bool) -> void:
	ui._key("settings_back",157,103,90,87)
	ui._key("close",1123,103,90,87)
	if paths:
		for i in 6:
			ui._key("path/"+str(i),304+(i%3)*336,268+(i/3)*229,302,203)
	else:
		ui._key("station_audio",966,103,188,74)
		for i in 3:
			ui._key("stop/"+str(i),318+322*i,301,290,211)
		ui._key("trail_turn/-1",283,606,206,74)
		ui._key("trail_turn/1",997,606,206,74)

static func _frame(ui) -> void:
	ui.plate(Rect2(84,39,1112,633),ui.cream,56,10,Color.WHITE,5)
	ui._circle("settings_back",ui.accent,Color.WHITE,32)
	ui._circle("close",ui.accent,Color.WHITE,32)

static func paths(ui) -> void:
	_frame(ui)
	var h=ui.h
	var plan=h.trails
	ui.label("今天想玩什么？",Vector2(640,100),42,ui.ink)
	ui.label("按住听介绍",Vector2(962,102),24,ui.BERRY,174)
	for i in 6:
		var r:Rect2=ui._area("path/"+str(i))
		var base:=r.position
		var group:Dictionary=plan.paths[i]
		var first:Dictionary=h.user.by_id[group.stations[0].lessons[0]]
		var last:Array=plan.lookup.get(h.user.last,[])
		var here:bool=not last.is_empty() and last[0]==i
		var color:Color=COLORS[i]
		ui.plate(r,Color.WHITE,31,6,ui.GOLD if here else MILK,5)
		ui.pic("res://"+h.subject+"/cards/%02d.webp"%(first.world_index+1),Rect2(base+Vector2(11,10),Vector2(280,127)))
		var chip:=base+Vector2(58,36)
		ui.plate(ui._box(chip,80,40),color,23,3,Color.WHITE,2)
		ui.label("%d 站"%group.stations.size(),chip,22,Color.WHITE,65)
		if here:
			ui.plate(ui._box(base+Vector2(237,36),98,40),HONEY,20,2,Color.WHITE,2)
			ui.label("上次玩",base+Vector2(237,36),22,ui.ink,86)
		ui.label(group.name,base+Vector2(98,167),31,ui.ink,166)
		ui.star(base+Vector2(204,167),17,ui.GOLD)
		ui.label("%d/%d"%[plan.earned(h.user,i),group.stations.size()*3],base+Vector2(251,167),24,ui.BERRY,61)
	ui.label("点小路选游戏，原来收集的星星也在这里",Vector2(640,626),24,TEAL,858)

static func station(ui) -> void:
	_frame(ui)
	var h=ui.h
	var plan=h.trails
	var group:Dictionary=plan.paths[plan.route]
	var item:Dictionary=plan.station()
	var color:Color=COLORS[plan.route]
	ui.label(group.name,Vector2(336,104),29,color,222)
	ui.label(item.title,Vector2(640,103),41,ui.ink,385)
	ui._pill_icon("station_audio","听课名","1f50a",HONEY,25)
	ui.label("点一个就能玩，也可以左右滑动换一站",Vector2(640,159),23,ui.BERRY,800)
	# 三节课即使来自同一小岛，徽章仍画本课的实际对象。
	for i in 3:
		var r:Rect2=ui._area("stop/"+str(i))
		var p:=r.position
		var lesson:Dictionary=h.user.by_id[item.lessons[i]]
		var done:bool=h.done(lesson.id)
		var saved:String=h.progress_hint(lesson.id)
		ui.plate(r,Color.WHITE,33,7,ui.GOLD if done else MILK,4)
		ui.plate(ui._box(p+Vector2(35,33),45,45),color,23,3,Color.WHITE,2)
		ui.label(str(i+1),p+Vector2(35,33),25,Color.WHITE)
		ui.star(p+Vector2(250,36),22,ui.GOLD if done else Color("#E3D9C4"))
		var c:=p+Vector2(145,66)
		if h.badges!=null:h.badges.draw(ui,lesson,c,96.0)
		else:ui._icon("1f31f",c,82)
		ui.label(lesson.name,p+Vector2(145,134),31,ui.ink,259)
		if saved.is_empty():
			ui.label(lesson.world_name+" · 第 %d 课"%(lesson.lesson_index+1),p+Vector2(145,177),23,ui.BERRY,259)
		else:
			ui.plate(ui._box(p+Vector2(145,177),158,40),TEAL,21,1,Color.WHITE,1)
			ui.label(saved,p+Vector2(145,177),23,Color.WHITE,147)
	for i in 2:
		var y:=461+i*60
		ui.plate(ui._box(Vector2(246,y),135,47),HONEY if i==0 else Color("#BCEDE4"),24,2,Color.WHITE,2)
		ui.label("看一看" if i==0 else "放下屏幕",Vector2(246,y),24,ui.ink)
		ui.label(item.look if i==0 else item.play,Vector2(719,y),25,ui.ink,776)
	ui.pill(ui._area("trail_turn/-1"),"上一站",HONEY,29,ui.ink)
	ui.pill(ui._area("trail_turn/1"),"下一站",ui.accent,29)
	ui.label("第 %d 站  /  共 %d 站"%[plan.stop+1,group.stations.size()],Vector2(640,605),27,TEAL)
