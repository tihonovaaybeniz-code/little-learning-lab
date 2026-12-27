extends RefCounted
## 舞台按孩子已经说过的话布置。重选或听整段时从分支序列重建，前一条路线不会串进来。
const Colors:=preload("res://english/theatre_colors.gd")
const LEFT:=Vector2(270,333)
const RIGHT:=Vector2(1008,333)
const VIEW:=Rect2(167,117,946,310)
const M:=Vector2(640,326)
var g
var topic:String
var scene:int
var back:Texture2D
var selected:Array=[]
var item:=""
var t:=0.0
var hop:=0.0
var wave:=0.0
var who:=""
var child:=""
var age:=0.0
var ending:=false
var colors:=Colors.new()

func _init(host,spec:Array) -> void:
	g=host
	topic=spec[0]
	scene=spec[2]
	child=spec[4]

func paint(line:Dictionary,items:Array,seconds:float,phase:String) -> void:
	selected=items
	item=line.item
	who=line.role
	age=seconds
	ending=phase=="ending"
	t=smoothstep(0.0,0.94,seconds) if g.motion else 1.0
	hop=sin(t*PI)
	wave=g.pulse(4.5)
	_background()
	match topic:
		"park","concert":_performance()
		"directions":_map()
		"rain":_clouds()
	_actors()
	match topic:
		"cafe","market":_picnic()
		"visit":_door()
		"birthday":_gift()
		"park","concert":_show()
		"pets":_pet()
		"greet","care","sleep":_cozy()
		"shop":_fitting()
		"garden":_garden()
		"lost":_find()
		"paint":_art()
		"station":_trip()
		"rain":_umbrella()
		"call":_phone()

func _background() -> void:
	g.plate(VIEW.grow(10),Color("ffe9bb"),24,7,Color("ffc970"),4)
	if back==null:back=g.hub.texture("res://english/backdrops/%02d.webp"%scene)
	if back!=null:
		var ratio:=VIEW.size.x/VIEW.size.y
		var size:=back.get_size()
		var used:=Vector2(minf(size.x,size.y*ratio),minf(size.y,size.x/ratio))
		g.draw_texture_rect_region(back,VIEW,Rect2((size-used)*0.5,used))
	else:g.draw_rect(VIEW,Color("b9e5f1"))
	g.draw_rect(VIEW,Color("fff4d42b"))
	g.oval(Vector2(640,384),Vector2(416,31),Color("fff3c587"))
	if ending:
		for i in 15:
			var pos:=Vector2(195+(i*151)%871,145+fmod(i*65+g.clock*46.0,206.0))
			g.star(pos,9+3*(i%2),[g.GOLD,g.CORAL,g.JADE,Color.WHITE][i%4])

func _actors() -> void:
	var voice:String=g.hub.current_voice() if g.hub.has_method("current_voice") else who+"|"
	for i in 2:
		var person:Vector2=LEFT if i==0 else RIGHT
		var role:="bunny" if i==0 else "bear"
		var active:=role==who and bool(g.hub.speaking()) and voice.begins_with(role+"|")
		var lift:float=10.0*hop if active else 0.0
		if _moving() and g.motion:
			var count:=3 if "three" in selected else 2
			var d:=0.94 if "snail" not in selected else 1.68
			lift=absf(sin(PI*count*clampf(age/d,0,1)))*(27 if "jump" in selected else 13)
		if role==child:g.bead(person+Vector2(0,4),98,g.JADE.lightened(0.66))
		g.shadow(person+Vector2(0,77),193)
		g.performer(role,person+Vector2.UP*lift,184,active)
		if active:
			var sign_x:=1 if role=="bunny" else -1
			for j in 3:
				var p:=person+Vector2(sign_x*(79+12*j),-6)
				var h:float=4.0+g.pulse(9+2*j)*10.0
				g.draw_line(p-Vector2.DOWN*h,p+Vector2.DOWN*h,Color.WHITE,6,true)
		if role==child:g.star(person+Vector2(-76 if i==0 else 76,-52),19,Color("ffe96b"))

func _picked(i:int,fallback:String="") -> String:
	return selected[i] if i>=0 and i<selected.size() else fallback

func _moving() -> bool:
	return topic in ["concert","park"] and not selected.is_empty() and "stop" not in selected and "water" not in selected

func _center(obj:String="",scale:float=137) -> void:
	g.thing(item if obj.is_empty() else obj,M-Vector2.DOWN*hop*27,scale)

func _picnic() -> void:
	g.thing("table",M+Vector2(0,64),196)
	if selected.is_empty():
		_center()
		return
	if topic=="market":
		var fruit:=_picked(0)
		if _picked(2) in ["bag","basket"]:g.thing(_picked(2),M+Vector2(14,18),144)
		for i in 2:g.thing(fruit,M+Vector2(i*81-48,-18),89)
		var count:=3 if _picked(1)=="three" else 2
		if selected.size()>=2:
			for i in count:g.thing("coin",M+Vector2(-156+i*15,22-i*23),60)
		if "strawberry" in selected:g.thing("strawberry",M+Vector2(132,-4),88)
	else:
		g.thing(_picked(0),M+Vector2(-62,0),108)
		if selected.size()>=2:g.thing(_picked(1),M+Vector2(62,-9),101)
		if item=="cake" or "cake" in selected:g.thing("cake",M+Vector2(161,8-hop*22),95)

func _door() -> void:
	if selected.size()<2:
		g.thing("door",M+Vector2(-41*t,8),162)
		if selected.size()==1:g.thing(_picked(0),M+Vector2(96,-13),91)
	elif _picked(1)=="ball":
		# 小熊在右侧。说“我先来”时球从右向左滚，换小兔发球时才向右抛。
		var from_bear:=_picked(2)=="hands"
		var motion_t:=t if who!=child else 0.0
		var dx:=(-442.0 if from_bear else 442.0)*(motion_t-0.5) if selected.size()>=3 else 0.0
		g.thing("ball",M+Vector2(dx,36 if from_bear else 31-69*sin(motion_t*PI)),111)
	else:
		g.thing("book",M+Vector2(0,29),171)
		if selected.size()>=3:g.thing(_picked(2),M+Vector2(0,-29),100)

func _gift() -> void:
	if "cake" in selected and who!=child:
		# 现在分蛋糕，两位朋友各得到一份。
		for side in [-1,1]:
			g.thing("cake",M+Vector2(side*(49+t*149),18-hop*41),127)
		return
	g.thing("gift",M+Vector2(-49*t,25),125)
	if selected.size()>=2:
		var obj:=_picked(1)
		if "windy" in selected:
			var kite:=M+Vector2(79+69*t,-54*t+wave*15)
			g.draw_line(M+Vector2(-11,30),kite,g.SNOW,4,true)
			g.thing("kite",kite,107)
		else:g.thing(obj,M+Vector2(65,-hop*(33 if obj=="kite" else 13)),117)
	if "cake" in selected:g.thing("cake",M+Vector2(159,24),94)

func _performance() -> void:
	for i in 7:g.bead(Vector2(393+i*82,385),13,[g.GOLD,g.CORAL,g.JADE][i%3])

func _show() -> void:
	if selected.is_empty():
		_center()
		return
	var main:=_picked(0)
	g.thing(main,M+Vector2(-45,-23*hop),121)
	if topic=="park":
		var count:=3 if _picked(1)=="three" else 2
		if selected.size()>=2:
			for i in count:g.star(M+Vector2(75+i*44,0),19+9*hop,g.GOLD)
		if _picked(2)=="water":g.thing("water",M+Vector2(152,3),86)
	else:
		if selected.size()>=2:g.thing(_picked(1),M+Vector2(73,0),95)
		if selected.size()>=3:g.thing(_picked(2),M+Vector2(173,-9),81)

func _pet() -> void:
	if selected.is_empty():
		_center()
		return
	if _picked(1)=="box":
		g.thing("box",M+Vector2(22,25),157)
		g.thing(_picked(0),M+Vector2(-104 if _picked(2)=="next" else 22,-13-hop*18),110)
	else:
		g.thing(_picked(0),M+Vector2(-83,0),136)
		if _picked(1)=="ball":g.thing("ball",M+Vector2(49+64*t,28-(65*hop if _picked(2)=="up" else 0)),91)

func _cozy() -> void:
	var prop:=item
	var in_basket:=topic=="sleep" and _picked(2)=="basket"
	var found:=topic=="care" and _picked(0)=="ears" and selected.size()>=2
	if found:
		# 调换角色后翻旧路线，仍要在原来建议的位置发现玩具熊。
		var reveal:=t if selected.size()==2 and who!=child else 1.0 if selected.size()>2 else 0.0
		g.thing("teddy",M+Vector2(-42*reveal,-26*reveal),121)
		g.thing(_picked(1),M+Vector2(63*reveal,24*reveal),147)
	elif in_basket:
		g.thing("teddy",M+Vector2(0,-21),119)
		g.thing("basket",M+Vector2(0,39),121)
	elif topic=="sleep" and _picked(2)=="next":
		g.thing("teddy",M+Vector2(-208,20),129)
	elif topic=="sleep" and _picked(1)=="book" and selected.size()>=3:
		g.thing("book",M+Vector2(0,34),165)
		g.thing(_picked(2),M+Vector2(0,-30-hop*24),98)
	else:
		if topic=="sleep" and _picked(1)=="teddy":prop="teddy"
		if prop in ["next","friends"] and "teddy" in selected:prop="teddy"
		_center(prop,138)
	if topic=="sleep":
		g.thing("moon",M+Vector2(154,-22),92)
	if item in ["thanks","happy","friends"] or ending:
		for side in [-1,1]:g.thing("thanks",M+Vector2(124*side,-29*wave),65)

func _fitting() -> void:
	if selected.is_empty():
		_center()
		return
	var obj:=_picked(0)
	# 只在小兔说“太小了”时缩小。小熊递来的替换款要立刻长大，整场回放也遵循同一规则。
	var size:=127.0
	if _picked(2)=="up":size=91.0 if selected.size()==3 and who==child else 151.0
	colors.render(g,obj,_picked(1),M,size)
	if _picked(1)!="":
		g.thing(_picked(1),M+Vector2(122,-27),65)
	if _picked(3)=="bag":g.thing("bag",M+Vector2(116,28),86)
	elif _picked(3)=="happy" or _picked(3)=="hands":
		colors.render(g,obj,_picked(1),LEFT+Vector2(0,-65 if obj=="hat" else 43),99)

func _garden() -> void:
	if selected.is_empty():
		_center()
		return
	if selected.size()>=2:g.thing(_picked(1),M+Vector2(-129,1),136)
	g.thing(_picked(0),M+Vector2(0,2),157 if selected.size()>2 else 95)
	if selected.size()>=3:g.thing(_picked(2),M+Vector2(106,-32),93)
	if selected.size()>=4:g.thing(_picked(3),M+Vector2(81,27-21*wave),79)

func _find() -> void:
	var box:="tree" if _picked(1)=="tree" else "box"
	if selected.size()<2:
		_center()
		return
	var way:=_picked(2)
	var reveal:=t if selected.size()==3 and who!=child else 1.0 if selected.size()>=4 else 0.0
	var pos:=M+Vector2(-56,0)
	g.thing(box,pos-Vector2.DOWN*(57*reveal if way=="under" else 0.0),145)
	if selected.size()>=3:
		var spot:=pos+Vector2(0,43) if way=="under" else M+Vector2(103,17)
		if way=="basket":g.thing("basket",spot+Vector2(0,6),144)
		if _picked(3)=="ball" and who!=child:
			spot=spot.lerp(M+Vector2(225,23),t)-Vector2.DOWN*64*hop
		if reveal>0:
			colors.render(g,"ball","red",spot-Vector2.DOWN*(19 if way=="basket" else 0),
				(57 if _picked(0)=="nose" else 85)*reveal)
		if way=="leaf":
			for side in [-1,1]:
				g.thing("leaf",spot+Vector2(side*(12+51*reveal),-12-56*reveal),79)
	elif item=="tree":g.thing("leaf",M+Vector2(92,31),85)
	else:g.thing("car",M+Vector2(69,35),114)

func _art() -> void:
	g.plate(Rect2(491,250,291,149),Color("fffdf5"),14,7,Color("d59759"),6)
	if selected.is_empty():
		_center("book",100)
		return
	colors.render(g,_picked(0),_picked(1),M+Vector2(-37,0),137)
	if selected.size()>=3:g.thing(_picked(2),M+Vector2(66,3),99)
	if selected.size()>=4:g.thing(_picked(3),M+Vector2(184,4),88)

func _trip() -> void:
	if selected.is_empty():
		_center()
		return
	g.thing(_picked(0),M+Vector2(141,-24),89)
	if selected.size()>=2:g.thing(_picked(1),M+Vector2(-74+93*t,39),129)
	if selected.size()>=3:
		for i in (2 if _picked(2)=="two" else 3):g.thing("ticket",M+Vector2(-167+i*37,-39),66)
	if _picked(3)=="clock":
		# 售票员说三点，时针向右、分针向上。避免通用表盘的时间与语音不相符。
		var clock:=M+Vector2(153,49)
		g.bead(clock,43,g.OCEAN)
		g.draw_circle(clock,34,g.SNOW,true,-1,true)
		for j in 12:
			g.draw_circle(clock+Vector2.from_angle(j*TAU/12)*28,2.8 if j%3==0 else 1.9,g.OCEAN,true,-1,true)
		g.draw_line(clock,clock+Vector2.UP*24,g.ink,4.5,true)
		g.draw_line(clock,clock+Vector2.RIGHT*17,g.CORAL,7,true)
		g.draw_circle(clock,4.5,g.GOLD,true,-1,true)
	elif _picked(3)=="map":g.thing("map",M+Vector2(159,45),76)
	if _picked(4)=="book":g.thing("book",M+Vector2(-118,29),104)

func _map() -> void:
	g.plate(Rect2(451,237,377,170),Color("f9e9bd"),21,4,Color.WHITE,4)
	var direction:=-1 if _picked(0)=="left" else 1
	var entry:=M+Vector2(0,56)
	var fork:=M+Vector2(0,6)
	var corner:=M+Vector2(118*direction,6)
	var goal:=M+Vector2(118*direction,-51)
	var ready:=selected.size()>=3
	for sign_x in [-1,1]:
		var c:=M+Vector2(118*sign_x,6)
		g.draw_polyline(PackedVector2Array([entry,fork,c,c+Vector2(0,-57)]),Color.WHITE,13,true)
		g.thing("tree" if sign_x==-1 else "house",c+Vector2(-26*sign_x,37),66)
	if selected.is_empty():
		g.thing("map",M+Vector2(-133,-48),57)
		return
	var track:=PackedVector2Array([entry,fork,corner])
	if ready:track.append(goal)
	g.draw_polyline(track,g.JADE,8,true)
	g.bead(goal if ready else corner,12,g.CORAL)
	g.thing(_picked(0),M+Vector2(0,-40),61)
	if selected.size()>=2:g.thing(_picked(1),M+Vector2(direction*170,-18),65)
	if _picked(2)=="up":
		# 听到“两座门”时先给出完整地标，选门后保留两座门，并点亮目标。
		for index in 2:
			var label:String=["red","blue"][index]
			var c:=goal+Vector2(-31+62*index,0)
			var tone:=Color(g.PALETTE[label])
			for j in [-1,1]:g.plate(g.rect(c+Vector2(j*19,5),Vector2(10,41)),tone,3,1,Color.WHITE,1)
			g.plate(g.rect(c-Vector2(0,15),Vector2(56,14)),tone,4,1,Color.WHITE,1)
			if _picked(3)==label:g.star(c,12,g.GOLD)
	elif selected.size()>=4:g.thing(_picked(3),M+Vector2(direction*119,-57),74)

func _clouds() -> void:
	if selected.size()<3 or (selected.size()==3 and who==child):
		for i in 19:
			var p:=Vector2(203+(i*271)%855,150+fmod(i*45+g.clock*117.0,213))
			g.draw_line(p,p+Vector2(-5,14),Color("eefaffc5"),4,true)
	else:g.thing("sun",M+Vector2(-206,-44),95)

func _umbrella() -> void:
	if selected.is_empty():
		_center()
		return
	g.thing(_picked(0),M+Vector2(-70,-10),154)
	if selected.size()>=2:g.thing(_picked(1),M+Vector2(95,0),127)
	if selected.size()>=3:g.thing(_picked(2),M+Vector2(0,28),95)
	if selected.size()>=4:g.thing(_picked(3),M+Vector2(0,-42),111)

func _phone() -> void:
	var p:=M+Vector2(-130,0)
	g.thing("phone",p,126)
	if selected.size()>=2:g.thing(_picked(1),M+Vector2(-3,-33),78)
	if selected.size()>=3:g.thing(_picked(2),M+Vector2(103,6),128)
	if selected.size()>=4:g.thing(_picked(3),M+Vector2(-3,32),77)
	if selected.size()<2:g.thing("hello",M+Vector2(49,hop*-13),93)
