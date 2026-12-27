extends RefCounted
## 轴心上的圆点不随轮子转，孩子可以始终对着托盘数。动件、触点、提示共用图纸坐标。
const Layout=preload("res://math/invention/layout.gd")
const Train=preload("res://math/invention/train.gd")
const Plans=preload("res://math/invention/plans.gd")
const Sheets=preload("res://math/invention/sheets.gd")
const Paint=preload("res://math/clay.gd")
const Cream:=Color("#fffae9")
const Choco:=Color("#613928")
const Pond:=Color("#126374")
const Aqua:=Color("#209dd2")
const Fern:=Color("#198269")
const Berry:=Color("#cb3b54")
const Lemon:=Color("#ffcd3f")
const Edge:=[Color("#876043"),Color("#217455"),Color("#9e386c"),Color("#6446a1")]
const Soft:=[Cream,Color("#e1f8d8"),Color("#ffe3ef"),Color("#eee5ff")]
const Palette:=[Color("#ffd78d"),Color("#d0f0dc"),Cream,Cream,Cream,Color("#c4e9f7"),Color("#eddff7"),Color("#ffb34d")]
const Names:=["图纸","自由搭","小","中","大","换方向","退一步","下一张"]
const Sections:=[Color("#ffe4ae"),Color("#cceee7"),Color("#f0def9"),Color("#ffded3")]
var pen:=Paint.new(null)
var last:=-1
var tag:=Vector2.ZERO

func paint(g,canvas,part:int) -> void:
	pen.g=canvas
	pen.time=g.time
	pen.motion=g.hub.motion
	var lifted:bool=g.hands.dragging and g.hands.size>0
	var live:bool=g.stage.sample.moving or lifted
	match part:
		Sheets.Part.TRAYS:_trays(g)
		Sheets.Part.STAGE:g.stage.draw(canvas)
		Sheets.Part.TOOLS:_controls(g)
		Sheets.Part.BOARD:
			if g.atlas:_album(g)
			else:
				_board(g)
				if not live:_water(g)
		Sheets.Part.OBJECTS:
			if g.stage.seat>0:_axle_dots(g,g.stage.drop_at)
			if lifted:_held(g)
			if live:_water(g)
		Sheets.Part.HELP:_feedback(g)
	pen.g=null

func _rect(p:Vector2,w:float,h:float) -> Rect2:
	return Rect2(p-Vector2(w,h)*.5,Vector2(w,h))

func _arrow(p:Vector2,v:Vector2,color:Color,width:float) -> void:
	var tip:=p+v
	var dir:=v.normalized()*width*2.2
	pen.line(p,tip,color,width)
	for side in [-1,1]:pen.line(tip,tip-dir.rotated(.69*side),color,width)

func _curve(p:Vector2,r:float,way:int,tint:Color,width:float,broad:bool=false) -> void:
	var start:=-.96*PI
	var stop:=-.04*PI
	if broad:
		start=-1.33*PI
		stop=.18*PI
	var angle:float=stop if way>0 else start
	var tip:=p+Vector2.from_angle(angle)*r
	var tangent:=Vector2.from_angle(angle+way*PI*.5)
	for layer in 2:
		var color:=Cream if layer==0 else tint
		var edge:=width+(3.34 if layer==0 else 0.0)
		pen.arc(p,r,start,stop,color,edge)
		for side in [-1,1]:
			pen.line(tip,tip-tangent.rotated(side*.73)*width*2.31,color,edge)

func _dots(p:Vector2,kind:int,size:float) -> void:
	for i in kind:
		var delta:=Vector2.ZERO
		if kind==2:delta=Vector2((i-.5)*2.54,0)
		if kind==3:delta=Vector2.from_angle(i*TAU/3-PI*.5)*1.48
		pen.circle(p+delta*size,size,Edge[kind])

func _drop(p:Vector2,r:float,filled:bool) -> void:
	var tone:=Aqua if filled else Color("#77a0a1")
	for layer in 2:
		var size:=r*(1.0 if layer==0 else .71)
		var tint:=tone if layer==0 else (Color("#59daf9") if filled else Color("#e8f1db"))
		pen.circle(p+Vector2(0,.2)*size,.82*size,tint)
		pen.poly([p+Vector2(-.74,-.13)*size,p-Vector2(0,1.16)*size,p+Vector2(.74,-.13)*size],tint)
	if filled:pen.oval(p-Vector2(.28,.08)*r,r*.15,r*.27,Cream,.52)

func _trays(g) -> void:
	for i in Layout.BUTTONS.size():
		var id:String=Layout.BUTTONS[i]
		var rect:=Layout.button(i).grow(-3.5)
		var chosen:bool=i>=2 and i<=4 and i-1==g.run.pick
		var down:bool=g.hands.id==id and not g.hands.dragging
		var tint:Color=Soft[i-1] if i>=2 and i<=4 else Palette[i]
		if i==7 and g.run.water==g.run.card.all:tint=Color("#74dfad")
		if chosen:tint=Color("#fff1aa")
		rect.size.y-=5
		if down:rect.position.y+=4
		pen.g.plate(rect,tint,31,2 if down else 6,Cream,3)
		if chosen:pen.g._round_panel(rect.grow(-5),Color.TRANSPARENT,28,Edge[i-1],4.5)
		if i>=2 and i<=4:
			var center:=Layout.supply(i-1)
			pen.oval(center+Vector2(0,9),23+(i-1)*12,22+(i-1)*11,Color("#67382e14"))

func _book_icon(p:Vector2) -> void:
	pen.g.plate(_rect(p,69,55),Color("#dd6b52"),12,4,Choco,2)
	for side in [-1,1]:
		pen.g.plate(_rect(p+Vector2(15.3*side,-2.6),30,49),Cream,6,1,Color("#ffd599"),1)
	for row in 2:
		for side in [-1,1]:
			pen.circle(p+Vector2(15*side,-12+19*row),5.3,Fern if side==1 else Berry)

func _controls(g) -> void:
	for i in Layout.BUTTONS.size():
		var id:String=Layout.BUTTONS[i]
		var center:=Layout.button(i).get_center()
		var down:bool=g.hands.id==id and not g.hands.dragging
		var shift:=4 if down else 0
		var p:=center+Vector2(0,-16+shift)
		var text:String=Names[i]
		match i:
			0:
				_book_icon(p)
				text="图纸 %d"%(g.book.page+1) if not g.book.creative else "图纸"
			1:
				if g.book.creative:
					_arrow(p+Vector2(24,0),Vector2(-48,0),Fern,8)
					text="回挑战"
				else:
					pen.line(p+Vector2(-9,22),p+Vector2(4,-3),Fern,6)
					pen.leaf(p+Vector2(7,17),14,-.47)
					pen.sprite("flower",p+Vector2(0,-9),57,0,0,0,true)
			2,3,4:
				var k:=i-1
				if not (g.hands.dragging and g.hands.size==k and g.hands.source<0):
					var y:=4 if down else (-4 if g.run.pick==k else 0)
					_dots(Layout.supply(k)+Vector2(0,1.57+y),k,2.86+.23*k)
				_dots(center+Vector2(-20,48+shift),k,4.62)
				pen.g.label(text,center+Vector2(16,47+shift),25,Edge[k],46)
				continue
			5:
				_curve(p,25,g.run.hand,Pond,7,true)
				pen.bead(p,9.6,Lemon)
			6:
				var tone:=Color("#695092") if not g.run.history.is_empty() else Color("#a087af")
				pen.arc(p+Vector2(4,4),21,-PI*.5,PI*.54,tone,8)
				_arrow(p+Vector2(5,-17),Vector2(-30,0),tone,8)
			7:
				if g.book.creative:text="换底板"
				pen.circle(p,32,Cream)
				_arrow(p+Vector2(-17,0),Vector2(35,0),Fern if g.run.water==g.run.card.all else Color("#b45227"),7.1)
		pen.g.label(text,center+Vector2(0,38+shift),25,Choco,Layout.WIDTH[i]-21)

# 在空出来的板面挂图纸名牌。大齿轮可能占用的圆盘和铜管都留出距离。
static func badge(ui:Layout) -> Vector2:
	for p in [Vector2(168,163),Vector2(177,473),Vector2(799,160),Vector2(804,476),Vector2(504,156),Vector2(504,484)]:
		var clean:=true
		for i in ui.centers.size():
			var q:Vector2=ui.centers[i]-p
			var radius:float=(Train.RADII[ui.limits[i]]+Train.ADDENDUM)*ui.scale+8
			if Vector2(maxf(absf(q.x)-91,0),maxf(absf(q.y)-25,0)).length()<radius:
				clean=false
				break
		for pipe in ui.pipes:
			if absf(pipe[0].y-p.y)<41 and p.x+91>pipe[0].x:clean=false
		if clean:return p
	return Vector2.ZERO

func _title(g) -> void:
	if last!=g.run.card.index:
		last=g.run.card.index
		tag=badge(g.ui)
	if tag==Vector2.ZERO:return
	var p:=tag
	pen.g.plate(_rect(p,178,46),Color("#fff2bc"),20,3,Color("#eba857"),2)
	pen.circle(p-Vector2(71,0),5,Color("#bb7442"))
	pen.circle(p+Vector2(71,0),5,Color("#bb7442"))
	pen.g.label(g.run.card.title,p,23,Choco,129)

func _blank(g,i:int,p:Vector2) -> void:
	var slot:int=i-g.run.card.fixed.size()
	var size:=minf(g.ui.axis_spacing[i]*.36,42)
	var selected:bool=g.run.pick==-slot-1
	var waiting:bool=g.run.pick>0 or g.hands.size>0
	var live:bool=selected or waiting
	for k in 8:
		var start:=k*PI*.25+.082
		pen.arc(p,size,start,start+.435,Fern if not live else Color("#e7971a"),4 if live else 3.1)
	if live:
		pen.circle(p,size+1,Color("#fffdac54"))
		pen.g.draw_arc(p,size+3,0,TAU,48,Cream,2.5,true)
	for d in [Vector2(8,0),Vector2(0,8)]:
		pen.line(p-d,p+d,Fern if live else Pond,4.5)

func _valve(g,k:int,p:Vector2,r:float) -> void:
	var wish:int=g.run.card.gates[k]
	var real:int=g.run.train.powered[k+1]*g.stage.sample.hand
	if wish==0:
		if real!=0:_curve(p,r*.728,real,Pond,clampf(r*.054,3.4,5.8))
		return
	# 上方弯箭头刻在水轮的固定罩上，右侧小阀显示真实转向是否合拍。
	_curve(p,r*.742,wish,Pond,clampf(r*.071,4,7))
	var valve:=Vector2(minf(939,p.x+r+50),p.y)
	pen.circle(valve+Vector2(0,3),24.3,Color("#915332"))
	pen.circle(valve,24,Cream)
	if real==0:
		_drop(valve,13,false)
	elif real!=wish:
		pen.circle(valve,20.5,Berry)
		for sign_x in [-1,1]:pen.line(valve+Vector2(9*sign_x,-9),valve+Vector2(-9*sign_x,9),Cream,4.7)
	else:pen.check(valve,19.7,Fern)

func _board(g) -> void:
	_title(g)
	var sample:Dictionary=g.stage.sample
	var card:Plans=g.run.card
	var lifting:bool=g.hands.dragging and g.hands.size>0
	var blocked:=Sheets.covered(g,g.hands.ghost(g.ui)) if lifting else 0
	for i in g.ui.centers.size():
		var p:Vector2=g.ui.centers[i]
		if blocked&(1<<i):continue
		var kind:int=g.run.train.sizes[i]
		var source:bool=g.hands.dragging and i==g.hands.source+card.fixed.size() and g.hands.source>=0
		if kind==0 or source:
			_blank(g,i,p)
			continue
		var r:float=Train.RADII[kind]*g.ui.scale
		var way:int=sample.hand*g.run.train.powered[i]
		if i==0:
			_curve(p,r*.765,way,Choco,clampf(r*.06,3.8,6.7))
		elif i<card.fixed.size():
			_drop(p+Vector2(0,3*g.ui.scale),r*.156,true)
			_valve(g,i-1,p,r)
		else:
			if i!=g.stage.drop_at or g.stage.seat<=0:_axle_dots(g,i)
			if way!=0:_curve(p,r*.737,way,Edge[kind],clampf(r*.049,3,5.2))

# 只有落轴中的圆点跟随高度移动，弯箭头和其余轴心沿用板面缓存。
func _axle_dots(g,i:int) -> void:
	var kind:int=g.run.train.sizes[i]
	var r:float=Train.RADII[kind]*g.ui.scale
	var p:Vector2=g.ui.centers[i]
	var hover:float=22
	if i==g.stage.drop_at:hover+=25.6*pow(g.stage.seat/.29,2)
	_dots(p+Vector2(0,sin(Layout.TILT)*hover*g.ui.scale),kind,maxf(3,r*.057))

func _held(g) -> void:
	var target:Vector2=g.hands.ghost(g.ui)
	var k:int=g.hands.size
	_dots(target+Vector2(0,2),k,4)
	if not g.hands.preview.is_empty():
		var r:float=Train.RADII[k]*g.ui.scale
		var check:=target+Vector2(0,-r*.58)
		if g.hands.preview.issue=="":pen.check(check,16.5,Fern)
		else:_cross(check,16.5)

func _water(g) -> void:
	var s:float=g.ui.plant_scale()
	for k in g.stage.sample.beds.size():
		var bed:Dictionary=g.stage.sample.beds[k]
		var p:Vector2=g.ui.bed(k)
		var total:int=g.run.card.drops[k]
		for j in total:
			var gauge:=p+Vector2((j-(total-1)*.5)*19,108)*s
			_drop(gauge,9.4*s,j<bed.filled)
		for progress in bed.pipe:
			var u:Vector2=g.ui.in_pipe(k,progress)
			var r:float=Train.RADII[g.run.card.fixed[k+1]]*g.ui.scale
			if u.distance_to(g.ui.centers[k+1])<r+12:continue
			pen.bead(u,7.4,Color("#39d5ff"))
		for progress in bed.fall:
			var position:Vector2=g.ui.droplet(k,progress)
			_drop(position,(9+4.3*progress)*s,true)
		if bed.splash>=0 and bed.splash<1 and g.hub.motion:
			for j in 5:
				var t:float=bed.splash
				var v:=Vector2.from_angle(-2.91+j*.67)
				var mark:=p+s*(Vector2(0,-17+33*t*t)+v*(15+45*t))
				pen.circle(mark,(1-t)*5.9*s,Aqua)

func _cross(p:Vector2,r:float) -> void:
	pen.circle(p,r+3,Cream)
	pen.circle(p,r,Berry)
	for side in [-1,1]:
		var v:=Vector2(.47*side,.47)*r
		pen.line(p-v,p+v,Cream,4.2)

func _highlight(g,id:String,phase:float) -> void:
	if id.is_empty():return
	var p:Vector2=g.ui.position(id)
	var tool:=Layout.BUTTONS.find(id)
	var r:=40.0
	if tool>=0:
		var outline:=Layout.button(tool).grow(-7)
		pen.g._round_panel(outline,Color.TRANSPARENT,28,Cream,8)
		pen.g._round_panel(outline,Color.TRANSPARENT,28,Color("#ef931c"),4)
		p=outline.position+Vector2(17,17)
	else:
		if id=="crank":r=g.ui.radius(0,g.run.card.fixed[0])
		elif id.begins_with("slot/"):
			var i:int=int(id.get_slice("/",1))+g.run.card.fixed.size()
			r=g.ui.radius(i,g.run.train.sizes[i])
		r=minf(r+4+phase*2,minf(p.y-104,534-p.y))
		pen.g.draw_arc(p,r,.0,TAU,72,Cream,8,true)
		pen.g.draw_arc(p,r,.0,TAU,72,Color("#ee9618"),4.5,true)
		p+=Vector2(-.73,-.70)*r
	pen.g.star(p,16.7+phase*2,Cream)
	pen.g.star(p,13.2+phase*2,Lemon)

func _feedback(g) -> void:
	if not g.flash.is_empty():
		var i:int=g.run.card.fixed.size()+g.flash.slot
		var p:Vector2=g.ui.centers[i]
		if g.flash.issue=="gap":
			pen.g.draw_arc(p,35,0,TAU,48,Color("#ed8a3b"),4,true)
			_arrow(p+Vector2(-10,0),Vector2(-21,0),Choco,4)
			_arrow(p+Vector2(10,0),Vector2(21,0),Choco,4)
		else:_cross(p,21)
	if g.cue_left<=0 or not g.hands.id.is_empty() or g.flow.active():return
	var t:float=sin(g.time*4.2) if g.hub.motion else 0.0
	_highlight(g,g.cue,t)
	_highlight(g,g.partner,-t)
	if not g.cue.begins_with("pick/") or not g.partner.begins_with("slot/"):return
	var begin:Vector2=g.ui.position(g.cue)-Vector2(0,78)
	var end:Vector2=g.ui.position(g.partner)
	var count:=maxi(4,roundi(begin.distance_to(end)/25))
	for i in range(1,count):
		var u:=float(i)/count
		var point:=begin.lerp(end,u)+Vector2(-14*sin(PI*u),0)
		if point.distance_to(end)<57:continue
		var r:=4.6+(sin(g.time*7.8-9*u)*1.2 if g.hub.motion else 0.0)
		pen.circle(point,r+1.8,Cream)
		pen.circle(point,r,Color("#eb9624"))

func _sketch(run,p:Vector2) -> void:
	var low:=Vector2.ZERO
	var high:=Vector2.ZERO
	for q in run.card.points:
		low=low.min(q)
		high=high.max(q)
	var bounds:=high-low
	var scale:=minf(79/maxf(bounds.x,1),34/maxf(bounds.y,1))
	var middle:=(low+high)*.5
	var dots:=[]
	for q in run.card.points:dots.append(p+(q-middle)*scale)
	for i in dots.size():
		for j in run.train.links[i]:
			if i<j:pen.line(dots[i],dots[j],Color("#60ac97"),2.9)
	for i in dots.size():
		var r:=maxf(3.1,minf(7.3,scale*26))
		var pos:Vector2=dots[i]
		if i==0:pen.bead(pos,r+1.2,Color("#ed8a31"),false)
		elif i<run.card.fixed.size():pen.bead(pos,r+1.2,Aqua,false)
		elif run.train.sizes[i]==0:
			pen.circle(pos,r,Color("#85a498"))
			pen.circle(pos,r*.62,Cream)
		else:pen.bead(pos,r+1,Edge[run.train.sizes[i]],false)

func _album(g) -> void:
	pen.g.plate(Rect2(31,103,1218,584),Color("#fff5db"),39,9,Cream,4)
	var back:=Layout.atlas_tool("close")
	var free:=Layout.atlas_tool("create")
	if g.hands.id=="close":back.position.y+=4
	if g.hands.id=="create":free.position.y+=4
	pen.g.pill(back,"回花园",Color("#f7be58"),28,Choco)
	pen.g.pill(free,"自由搭",Color("#52c7a2"),28,Choco)
	pen.g.label("齿轮花园图纸",Vector2(640,151),36,Pond,500)
	for i in 4:
		var center:=Vector2(124,Layout.paper(6*i).get_center().y)
		pen.g.plate(_rect(center,144,95),Sections[i],21,3,Cream,2)
		pen.sprite("flower",center-Vector2(0,16),44,i,0,0,true)
		pen.g.label(Plans.CHAPTERS[i],center+Vector2(0,22),22,Choco,138)
	for i in Plans.COUNT:
		var rect:=Layout.paper(i).grow(-3)
		if g.hands.id=="page/"+str(i):rect.position.y+=4
		var active:bool=g.book.page==i and not g.book.creative
		var run=g.book.boards[i]
		var p:=rect.get_center()
		pen.g.plate(rect,Cream,19,4,Fern if active else Sections[i/6],4 if active else 3)
		pen.g.label(str(i+1),p+Vector2(-51,-15),23,Pond,35)
		_sketch(run,p+Vector2(13,-14))
		pen.g.label(run.card.title,p+Vector2(0,24),22,Choco,139)
		if not run.best.is_empty():pen.sprite("flower",p+Vector2(59,-34),29,run.flowers[0],0,0,true)
