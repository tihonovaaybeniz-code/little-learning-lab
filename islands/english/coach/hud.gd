extends RefCounted
## 文字只用作家长释义、复听入口和当前幕提示。实物上的路径在静音和关闭动态时仍然存在。
const Plan=preload("res://english/coach/plan.gd")
const Reel=preload("res://english/coach/reel.gd")
const Part=Reel.Part
const PAPER:=Color("fff9e9")
const COFFEE:=Color("583b39")
const GOLD:=Color("ffc945")
const PINE:=Color("135b58")
const TAFFY:=Color("a72e46")
const DARK:=Color(.16,.11,.15,.38)

func _balloon(g,role:int) -> void:
	var p:Vector2=Plan.CAPTIONS[role]
	var lead:bool=g.m.lead()==role
	var tone:=TAFFY if role==0 else PINE
	var speaking:bool=g.speech.active and g.speech.role==role
	if g.poses.is_empty():
		var start:="我来示范" if lead else "教教我吧"
		g.plate(Plan.around(p+Vector2.DOWN*13,161,60),PAPER,28,4,Color.WHITE,3)
		g.label(start,p+Vector2.DOWN*13,25,tone,140)
		return
	var phrase:Array=g.poses[0 if lead else 1]
	var text:=String(phrase[0]).get_slice("|",1)
	var h:=91
	var width:=348.0
	var edge:=GOLD if speaking else Color.WHITE
	var points:=PackedVector2Array([p+Vector2(-15,h*.5-6),p+Vector2(10,h*.5+16),p+Vector2(22,h*.5-7)])
	g.draw_colored_polygon(points,edge)
	g.plate(Plan.around(p,width,h),PAPER,29,4,edge,5 if speaking else 3)
	g.label(text,p+Vector2(0,-16),29,tone,width-26)
	g.label(phrase[1],p+Vector2(0,19),21,COFFEE,width-27)

func _tab(g) -> void:
	var center:=Vector2(640,135)
	var title:String=g.m.title()
	var count:=Reel.Lines.reel_count(g.m.world)
	if count>1:title+="  %d/%d"%[g.m.number+1,count]
	var color:=PINE if g.m.staged() else TAFFY
	var rect:=Plan.around(center,306 if count>1 else 261,54)
	g.plate(rect,color,18,3,PAPER,3)
	for s in [-1,1]:
		var dot:=center+Vector2(s*(rect.size.x*.5-19),0)
		g.draw_circle(dot,5,GOLD)
		g.draw_circle(dot+Vector2(-1.5,-1.5),2,PAPER)
	g.label(title,center,26,PAPER,rect.size.x-53)

func _path(g,a:Vector2,b:Vector2) -> void:
	var length:=a.distance_to(b)
	if length<20:return
	var d:=(b-a).normalized()
	var t:=d.orthogonal()
	var finish:=b-d*minf(26,length*.15)
	var steps:=clampi(floori(length/29),3,16)
	for i in range(1,steps-1):
		var u:=float(i)/steps
		var p:=a.lerp(b,u)+Vector2.UP*(10*sin(PI*u))
		g.draw_circle(p,6,DARK)
		g.draw_circle(p,4.2,PAPER)
	var line:=PackedVector2Array([finish-d*16-t*13,finish,finish-d*16+t*13])
	g.draw_polyline(line,DARK,13,true)
	g.draw_polyline(line,PAPER,8,true)

func _ring(g,at:Vector2,r:float,color:Color) -> void:
	for j in 4:
		var a:=j*PI*.5+.19
		var b:=a+.48
		g.draw_arc(at,r,a,b,12,DARK,9,true)
		g.draw_arc(at,r,a,b,12,color,5,true)

func _guide(g) -> void:
	if g.playing:return
	var held=g.hand
	var cut:bool=g.m.part==Part.EDIT
	if held.key=="frame" and cut:
		_ring(g,Plan.PROJECTOR,70,GOLD)
		if not held.moving():_path(g,Plan.FRAMES[held.slot],Plan.PROJECTOR)
		return
	if held.key=="prop":
		if held.side>=0:
			var target:Vector2=g.plan.target[held.side]
			if held.side==1 and g.plan.way==Plan.Way.FACE and not held.left_ear:target=g.plan.mirror()
			_ring(g,target,56,GOLD if held.accepted else PAPER)
		return
	if not held.key.is_empty():return
	if g.m.part==Part.ENCORE and not g.assisted:return
	if cut:
		for p in Plan.FRAMES:
			_ring(g,p,71,GOLD)
	elif g.m.part==Part.TEACH:
		for side in 2:
			var p:Vector2=g.plan.target[side] if g.plan.shared() else g.plan.source[side]
			_ring(g,p,55,GOLD)
	else:
		var dest:Vector2=g.cue[1] if g.plan.shared() else g.cue[0]
		_ring(g,dest,60,GOLD)
	if g.show_glove() or not g.motion:_path(g,g.cue[0],g.cue[1])

func paint(g) -> void:
	_tab(g)
	for role in 2:_balloon(g,role)
	_guide(g)
	var verb:="看提示"
	if g.m.part==Part.ENCORE:verb="换一卷" if Reel.Lines.reel_count(g.m.world)>1 else "再导演"
	g.label("听台词",Plan.LISTEN+Vector2.DOWN*22,25,PAPER,157)
	g.label(verb,Plan.AGAIN+Vector2.DOWN*22,25,PAPER,157)
	if g.m.part==Part.EDIT or g.playing:
		var text:="选开场" if not g.playing else "演出中"
		g.plate(Plan.around(Vector2(640,514),142,41),PAPER,19,2,Color.WHITE,2)
		g.label(text,Vector2(640,514),23,TAFFY,118)
