extends RefCounted
## 时钟只以半小时为单位储存时间，分针转半圈时同步推进时针，十二点处自然回绕。
const Course=preload("res://math/content.gd")
const CLOCK:=Vector2(383,397)
const PIE:=Vector2(355,401)
const RADIUS:=212.0
const WHITE:=Color.WHITE
const MILK:=Color("#fff7de")
const RED:=Color("#df5d55")
const BLUE:=Color("#297fc4")
const INK:=Color("#684231")
const GOLD:=Color("#ffbd49")
const TEAL:=Color("#22aa8e")
const TASKS:=[
	[[7,0,"起床"],[12,0,"午餐"]],
	[[8,0,"出门"],[3,0,"点心"],[9,0,"晚安"]],
	[[7,30,"早饭"],[4,30,"放学"]],
	[[9,0,"做早操"],[11,30,"午餐"],[8,30,"讲故事"]],
	[[8,0,"玩耍"],[12,30,"午休"]],
	[[7,0,"早餐"],[5,30,"散步"],[11,30,"准备午餐"]],
]

static func setup(b) -> void:
	if b.mode=="clock":_clock(b)
	else:_share(b)

static func _clock(b) -> void:
	var d:Dictionary=b.data
	var task:Array=TASKS[b.stage][b.round_no]
	var start:int=(task[0]%12)*2+(1 if task[1] else 0)
	d.name=task[2]
	d.start=start
	d.goal=(start+(2 if b.stage==4 else (1 if b.stage==5 else 0)))%24
	d.value=start if b.stage>=4 else 2*(5 if task[0]!=5 else 8)
	d.before=d.value
	for i in 12:
		var pos:=CLOCK+Vector2.from_angle(i*PI/6-PI*.5)*211
		b.piece("dial",pos,89,"dial",i)
	if b.stage>=2:
		b.piece("minute",Vector2(837,483),110,"minute",0).hit=Rect2(749,438,175,95)
		b.piece("minute",Vector2(1033,483),110,"minute",1).hit=Rect2(939,438,187,95)
	b._check(Vector2(938,618))

static func _share(b) -> void:
	var d:Dictionary=b.data
	d.cuts=[]
	d.endpoints=[]
	d.cut=b.stage<3
	if d.cut:
		d.start=[[0,2],[1,3],[0,1]][b.stage][b.round_no]
		d.radius=205.0
		d.total=2 if b.stage<2 else 4
		for i in 8:
			var pos:=PIE+Vector2.from_angle(i*PI*.25-PI*.5)*215
			d.endpoints.append(pos)
			b.spot(pos,86.0,str(i))
		b.piece("knife",d.endpoints[d.start],101,"knife",d.start)
		return
	d.total=[4,6,8][b.stage-3]
	d.guests=[[2,2],[3,2],[4,2]][b.stage-3][b.round_no]
	d.each=floori(d.total/float(d.guests))
	var gap:float=TAU/d.total
	var start:float=-PI*.5+gap*(.5 if b.round_no==0 else 0.0)
	d.start=start
	for i in d.total:
		var angle:float=start+gap*(i+.5)
		var pos:=PIE+Vector2.from_angle(angle)*135
		var p:Dictionary=b.piece("slice",pos,112,"serve",i,i%4,"serve")
		p.angle=angle
		p.span=gap
	for k in d.guests:
		var pos:Vector2
		match d.guests:
			2:pos=Vector2(908,291+k*239)
			3:pos=[Vector2(777,299),Vector2(1072,299),Vector2(927,530)][k]
			_:pos=Vector2(777+(k%2)*297,299+floori(k/2.0)*234)
		var z:Dictionary=b.spot(pos,122,"serve",k,["rabbit","cat","bear","squirrel"][k],k,d.each)
		z.hit=Rect2(pos.x-135,pos.y-130,270,226)

static func _hour(value:int) -> int:
	var hour:=value>>1
	return hour if hour>0 else 12

static func _time(value:int) -> String:
	return str(_hour(value))+(":30" if value%2 else ":00")

static func line(value:int) -> String:
	return Course.clock_line(_hour(value),30 if value%2 else 0)

static func intro(b) -> Array:
	return [line(b.data.start),b.prompt_voice()] if b.stage>=4 else [b.prompt_voice(),line(b.data.goal)]

static func _serve_position(b,z:Dictionary,index:int) -> Vector2:
	var count:int=b.data.each
	var gap:=52.0 if count>=4 else (70.0 if count==3 else 96.0)
	return z.at+Vector2((index-(count-1)*.5)*gap,44)

# 整个钟面和整个扇形均可操作；把手落在数字之间不要求精确点中圆心。
static func under(b,pos:Vector2) -> int:
	if b.mode=="clock":
		var p:=pos-CLOCK
		if p.length()<30 or p.length()>263:return -1
		return posmod(roundi((p.angle()+PI*.5)*6/PI),12)
	if not b.data.cut:
		var p:=pos-PIE
		if p.length()<24 or p.length()>205:return -1
		var sector:int=floori(fposmod(p.angle()-b.data.start,TAU)*b.data.total/TAU)
		if sector>=0 and sector<b.pieces.size() and b.pieces[sector].active:return sector
	return -1

static func act(b,p:Dictionary,z:int,r:Dictionary) -> void:
	var d:Dictionary=b.data
	match p.action:
		"dial":
			d.before=d.value
			d.value=p.value*2+(d.value%2)
			r.voice=[b.number(_hour(d.value))]
			r.fx="tap"
		"minute":
			d.before=d.value
			d.value=(int(d.value)&~1)|int(p.value)
			r.voice=[line(d.value)]
		"check":
			if d.value==d.goal:
				r.voice=[line(d.value)]
				b._finish(r)
			else:b.wrong(r,"clock_hour" if int(d.value)>>1!=int(d.goal)>>1 else "clock_half")
		"knife":
			var opposite:int=(d.start+4)%8
			if z!=opposite:
				b.wrong(r,"through")
				return
			d.cuts.append(d.start)
			r.at=d.endpoints[opposite]
			if b.stage==2 and d.cuts.size()==1:
				d.start=(int(d.start)+2)%8
				p.at=d.endpoints[d.start]
			else:
				r.voice=[b.tip_line("four_parts" if b.stage==2 else "two_halves")]
				b._finish(r)
		"serve":
			if not b._valid(p.id,z):
				b.wrong(r)
				return
			var dest:Dictionary=b.spots[z]
			b._drop(p,dest,r)
			p.at=_serve_position(b,dest,dest.items.size()-1)
			r.at=p.at
			r.voice=[b.tip_line("fair")] if r.done else [b.number(dest.items.size())]

static func hint(b,selected:int) -> Array:
	if b.mode=="clock":
		if int(b.data.value)>>1!=int(b.data.goal)>>1:return [int(b.data.goal)>>1,-1]
		if int(b.data.value)%2!=int(b.data.goal)%2:return [12+b.data.goal%2,-1]
		return [b._by("check"),-1]
	if b.stage<3:return [0,(b.data.start+4)%8]
	var id:int=selected if selected>=0 else b._by("serve")
	var target:=0
	for z in b.spots:
		if z.items.size()<b.spots[target].items.size():target=z.id
	return [id,target]

static func draw(v) -> void:
	if v.b.mode=="clock":_draw_clock(v)
	else:_draw_party(v)

static func _hand(v,pos:Vector2,length:float,angle:float,c:Color,width:float,ghost:bool=false) -> void:
	var dir:=Vector2.from_angle(angle-PI*.5)
	var tip:=pos+dir*length
	var normal:=dir.rotated(PI*.5)
	if ghost:
		var soft:=Color(c,.28)
		var gw:=width*.78
		v.a.line(pos-dir*18,tip-dir*16,soft,gw)
		v.a.poly([tip,tip-dir*25+normal*gw,tip-dir*25-normal*gw],soft,2)
		return
	v.a.line(pos-dir*24,tip-dir*16,Color("#67352c52"),width+4)
	v.a.line(pos-dir*22,tip-dir*16,c,width)
	v.a.poly([tip,tip-dir*27+normal*width,tip-dir*27-normal*width],c,3)
	v.a.line(pos+dir*26,tip-dir*33,c.lightened(.24),width*.23)

# 经过时间题保留原钟面推算接口（hands），答对后由原时刻顺时针推进至目标时刻，
# 跨过十二也不反向绕回；答题期画面上另以 live_hands 随 d.value 实时联动并保留浅色原针参照。
static func hands(b,elapsed:float,animation:bool,remaining:float=0.0) -> Vector2:
	var d:Dictionary=b.data
	if b.stage>=4:
		var fraction:=smoothstep(0.0,1.25,elapsed) if animation else 1.0
		var half_steps:float=(2.0 if b.stage==4 else 1.0)*fraction if b.completed else 0.0
		return Vector2((d.start+half_steps)*PI/12.0,(d.start%2+half_steps)*PI)
	var n:=float(d.value)
	if animation and int(d.before)>>1==int(d.value)>>1:
		n=lerpf(d.before,d.value,smoothstep(0.0,.25,.25-remaining))
	return Vector2(n*PI/12.0,fmod(n,2.0)*PI)

static func live_hands(b,elapsed:float,animation:bool,remaining:float=0.0) -> Vector2:
	var d:Dictionary=b.data
	if b.stage>=4 and not b.completed:
		var n:=float(d.value)
		if animation and int(d.before)>>1==int(d.value)>>1:
			n=lerpf(d.before,d.value,smoothstep(0.0,.25,.25-remaining))
		return Vector2(n*PI/12.0,fmod(n,2.0)*PI)
	return hands(b,elapsed,animation,remaining)

static func _draw_clock(v) -> void:
	var d:Dictionary=v.b.data
	v.a.shadow(CLOCK+Vector2(0,258),475,24)
	v.a.bead(CLOCK,254,TEAL,false)
	v.a.circle(CLOCK,239,Color("#236c67"))
	v.a.circle(CLOCK,232,MILK)
	for i in 60:
		var u:=Vector2.from_angle(i*PI/30)
		if i%5!=0:v.a.line(CLOCK+u*220,CLOCK+u*226,Color("#d99555"),2.7)
	var elapsed:bool=v.b.stage>=4
	var ref_angles:=hands(v.b,v.g.settle,v.a.motion,v.g.pop_left)
	var angles:=live_hands(v.b,v.g.settle,v.a.motion,v.g.pop_left)
	if elapsed and not v.b.completed:
		_hand(v,CLOCK,159,ref_angles.y,BLUE,13,true)
		_hand(v,CLOCK,119,ref_angles.x,RED,19,true)
	_hand(v,CLOCK,159,angles.y,BLUE,13)
	_hand(v,CLOCK,119,angles.x,RED,19)
	v.a.bead(CLOCK,23,GOLD)
	var tag:=Vector2(937,269)
	v._box(tag,454,282,MILK,55,8)
	if elapsed:
		v.canvas.label(d.name+"  "+_time(d.start),tag-Vector2(0,92),35,INK,403)
		v.canvas.label("再过一小时" if v.b.stage==4 else "再过半小时",tag-Vector2(0,29),34,RED,383)
		v._box(tag+Vector2(0,60),342,87,Color("#336e73"),28,0)
		v.canvas.label(("现在 " if v.b.completed else "我选 ")+_time(d.value),tag+Vector2(0,56),39,WHITE,309)
	else:
		v.canvas.label(d.name,tag-Vector2(0,81),37,INK,334)
		v._box(tag-Vector2(0,4),314,94,Color("#336e73"),32,0)
		v.canvas.label(_time(d.start),tag-Vector2(0,9),63,WHITE,286)
		v.canvas.label("半点" if d.start%2 else "整点",tag+Vector2(0,82),34,BLUE,345)
	if v.b.stage<=1:
		v._box(Vector2(939,488),322,69,BLUE,29,5)
		v.canvas.label("长针指向 12",Vector2(939,485),33,WHITE,278)

static func _cake(v,p:Vector2,r:float,start:float,span:float,c:Color) -> void:
	var pts:=[Vector2.ZERO]
	var n:=maxi(9,ceili(span*10.0))
	for i in n+1:pts.append(Vector2.from_angle(start+span*i/n)*r)
	var lower:=[]
	var upper:=[]
	for q in pts:
		lower.append(p+q+Vector2(0,r*.067))
		upper.append(p+q)
	v.a.poly(lower,Color("#d28b43"),0)
	v.a.poly(upper,c,0)
	var angle:float=start+span*.5
	var top:=p+Vector2.from_angle(angle)*r*.73
	v.a.arc(p,r*.925,start+.067,start+span-.067,Color("#fff6dccc"),r*.058)
	v.a.bead(top,r*.104,RED)
	v.a.leaf(top+Vector2(r*.075,-r*.084),r*.072,-.4)

static func _draw_party(v) -> void:
	var b=v.b
	var d:Dictionary=b.data
	v.a.shadow(PIE+Vector2(0,193),410,36)
	v.a.bead(PIE,249,Color("#88d1d8"),false)
	v.a.circle(PIE,230,MILK)
	v.a.circle(PIE,206,Color("#f4d7af"))
	if d.cut:
		var count:int=d.total
		for k in count:
			var a:float=d.endpoints[d.cuts[0] if not d.cuts.is_empty() else d.start].angle_to_point(PIE)
			var from:=a+TAU*k/count
			_cake(v,PIE,192,from,TAU/count,Color("#fc9eaa"))
		for i in 8:
			var p:Vector2=d.endpoints[i]
			v.a.bead(p,11,GOLD if i==d.start else Color("#a6d6cf"))
		for idx in d.cuts:v.a.line(d.endpoints[idx],d.endpoints[(idx+4)%8],MILK,8)
		v.a.bead(PIE,13,GOLD)
		if v.g.dragging:
			var end:Vector2=PIE+(v.g.pointer-PIE).limit_length(223)
			v.a.line(d.endpoints[d.start],end,WHITE,7)
		for k in d.total:
			var row:int=floori(k/2.0)
			var pos:=Vector2(768+(k%2)*249,398 if d.total==2 else 268+row*232)
			v.a.sprite(["rabbit","bear","cat","squirrel"][k],pos-Vector2(0,33),141,0,0,0,b.completed)
			v.a.oval(pos+Vector2(0,58),100,54,MILK)
			if b.completed:_cake(v,pos+Vector2(0,61),48,-PI*.5-PI/count,TAU/count,Color("#fc9eaa"))
		return
	for z in b.spots:
		var q:Vector2=z.at
		var y:float=q.y
		var active:bool=z.items.size()==d.each
		v.a.sprite(z.icon,q-Vector2(0,58),135,0,0,0,active)
		v.a.oval(Vector2(q.x,y+49),133,53,Color("#c6996e"))
		v.a.oval(Vector2(q.x,y+43),133,53,MILK)
		v.a.oval(Vector2(q.x,y+43),122,43,Color("#ffe8bf"))
		if active:v.a.check(q+Vector2(87,-62),22)

static func paint(v,p:Dictionary,pos:Vector2,scale:float,held:bool) -> void:
	var d:Dictionary=v.b.data
	match p.icon:
		"dial":
			var current:bool=p.value==int(d.value)>>1
			if current:v.a.circle(pos,27,Color("#ffcca8"))
			v.canvas.label(str(p.value if p.value>0 else 12),pos,38,RED if current else INK,65)
		"minute":
			var color:Color=TEAL if d.value%2==p.value else Color("#9c7556")
			v.canvas.pill(p.hit,"整点" if p.value==0 else "半点",color,35)
		"knife":
			if not v.b.completed:
				v.a.bead(pos,28,GOLD)
				v.a.line(pos+Vector2(-7,8),pos+Vector2(24,-23),WHITE,8)
				v.a.line(pos+Vector2(5,-4),pos+Vector2(25,-24),INK,11)
		"slice":
			if held or p.used:
				var center:=pos+Vector2(0,25)
				var radius:=63.0 if p.span>1.4 else 66.0
				_cake(v,center,radius*scale,-PI*.5-p.span*.5,p.span,Color("#f994a8"))
			else:
				var origin:=PIE+Vector2.from_angle(p.angle)*4.3
				_cake(v,origin,186,p.angle-p.span*.5+.018,p.span-.036,Color("#fe99ac"))
