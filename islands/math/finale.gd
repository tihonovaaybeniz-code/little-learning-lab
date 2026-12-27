extends RefCounted
## 结尾在原题面上呈现结果，孩子能看到刚才的动作造成了什么变化。减少动态时直接呈现终态。
const WHITE:=Color.WHITE
const GOLD:=Color("#ffcf52")
const TEAL:=Color("#1ca787")
const MILK:=Color("#fff4cd")

static func _twinkle(v,at:Vector2,size:float) -> void:
	var w:float=size*(.66+.33*sin(v.t*5.0+at.x)) if v.a.motion else size*.73
	if w<=.5:return
	v.a.line(at-Vector2(0,w),at+Vector2(0,w),MILK,w*.32)
	v.a.line(at-Vector2(w*.69,0),at+Vector2(w*.69,0),WHITE,w*.32)
	v.a.circle(at,w*.34,GOLD)

static func draw(v) -> void:
	var b=v.b
	var u:float=v.finale
	if u<=0:return
	var active:bool=v.a.motion
	match b.mode:
		"orchard":
			for p in b.pieces:
				if p.icon!="apple" or not p.used:continue
				var f:=smoothstep(.07,.65,u)
				v.a.sprite("flower",p.home,57*f,(p.id+2)%5,0,-.38*(1-f))
			v.a.sprite("wing",Vector2(237+341*u,207-49*sin(PI*u)),89,4,0,.23)
		"picnic":
			for z in b.spots:
				_twinkle(v,z.at+Vector2(-68,-126),13*u)
			for p in b.pieces:
				if not p.used:v._rings(p.at,70,GOLD,6)
		"sort":
			for z in b.spots:
				for side in [-1,1]:
					var q:Vector2=z.at+Vector2(side*91,-16-u*102)
					v.g.star(q,13,GOLD)
		"garden":
			if b.stage<=3:
				for p in b.pieces:
					var h:float=p.height if b.stage<2 else p.size
					var point:=Vector2(p.at.x,489-h)
					_twinkle(v,point+Vector2(49,-8),16*u)
		"pond":
			var n:int=b.data.n
			for i in n:
				var loop:=fposmod(u*1.7-i*.04,1.0) if active else .46
				var q:Vector2=b.pieces[i].at
				v._rings(q,52+loop*32,Color(1,.98,.62,(1-loop)*.63),3)
		"castle":
			match b.stage:
				0:
					for side in [-1,1]:
						var point:=Vector2(640+side*83,326)
						v._box(point,59,60,Color("#ffe785"),14,2,MILK,3)
						v.a.line(point-Vector2(0,28),point+Vector2(0,28),WHITE,4)
						v.a.line(point-Vector2(26,0),point+Vector2(26,0),WHITE,4)
					v.a.bead(Vector2(660,373),6,GOLD)
				1:
					for i in 8:
						var p:=Vector2(424+i*60,454+sin(i*1.1+v.t*3)*5)
						v.a.arc(p,38,.62,PI-.62,Color("#62cee9"),8)
				2:
					v.g.star(Vector2(640,125),26*u,GOLD)
					for j in 6:
						var p:=Vector2(640+(-1 if j%2==0 else 1)*(22+floori(j*.5)*24),213+floori(j*.5)*102)
						v.a.bead(p,11.0*u,v.a.color(j))
				3:
					for side in [-1,1]:
						for j in 4:
							var q:=Vector2(640+side*(23+j*21)*u,442+j*9)
							v.a.circle(q,13+u*8,Color("#ffd461bd"))
				4:
					for j in 4:
						var e:=fposmod(u*1.08+j*.25,1.0)
						v.a.circle(Vector2(784-e*81,151-e*28),12+e*22,Color(1,1,1,.85-.66*e))
				5:
					for side in [-1,1]:
						var p:=Vector2(640+side*175,189)
						v.a.line(p,p-Vector2(0,68),Color("#774530"),5)
						v.a.poly([p-Vector2(0,68),p+Vector2(side*48,-55+sin(v.t*3)*3),p-Vector2(0,39)],Color("#fc7c6b"),3)
		"trail":
			var row:Array=b.data.pattern
			var span:float=u*(row.size()-1)
			var idx:=mini(floori(span),row.size()-2)
			var p:Vector2=row[idx].at.lerp(row[idx+1].at,span-idx)
			v.a.sprite("wing",p-Vector2(0,82),69,4,0,.18)
		"train":
			for w in b.data.wagons:
				var p:Vector2=w.at+Vector2(0,-98)
				if w.empty:_twinkle(v,p,19*u)
		"dock":
			if b.stage>=3:
				for i in 2:v.a.check(Vector2(341+i*591,169),28*u+4)
		"tree":
			for z in b.spots:
				v.g.star(z.at+Vector2(91,-157),23*u,GOLD)
		"mirror":
			for z in b.spots:
				var p:Vector2=b.pieces[z.items[0]].at
				for q in [z.at,p]:_twinkle(v,q+Vector2(19,-20),16*u)
		"bake":
			if active:
				for i in 5:
					var phase:=fposmod(u+i*.21,1.0)
					var p:=Vector2(512+i*88+sin(phase*TAU)*8,450-phase*80)
					v.a.arc(p,14,PI*.23,PI*.87,Color(1,1,1,.64*(1-phase)),4)
		"bay":
			for p in b.pieces:
				if p.icon=="bubble" and p.used:
					v.a.begin(p.at+Vector2(0,sin(v.t*3+p.id)*6),88*u)
					v.a.poly([Vector2(16,0),Vector2(42,-19),Vector2(42,19)],GOLD,6)
					v.a.oval(Vector2(-6,0),35,23,Color("#ff9d52"))
					v.a.face(Vector2(-16,2),15,true)
					v.a.oval(Vector2(4,4),10,5,GOLD,.45)
					v.a.end()
		"market":
			v.a.check(Vector2(432,395),29*u+5)
		"sea":
			var p:Vector2=b.boat.point(b.boat.goal)
			for s in [-1,1]:
				var z:=p+Vector2(s*42,-53)
				_twinkle(v,z,22*u)
		"post":
			for z in b.spots:
				v.a.check(z.at+Vector2(43,38),17*u+3)
		"build":
			if not b.data.balancing:
				for i in b.data.level.size():
					var h:=49.0 if b.stage==5 else 62.0
					var top:Vector2=b.data.base[i]-Vector2(0,b.data.level[i]*h+51)
					_twinkle(v,top,17*u)
		"scale":v.a.check(Vector2(640,204),33*u+3)
		"pour":
			for x in b.data.centers:v.a.check(Vector2(x+83,166),23*u+5)
		"stitch":
			if b.stage>=4:v.a.sprite("wing",Vector2(329+u*612,212-sin(PI*u)*37),81,2)
		"clock":
			for i in 3:_twinkle(v,Vector2(852+i*86,160),14*u)
		"chart":
			if b.stage==0:
				for z in b.spots:v.a.check(z.at+Vector2(56,241),21*u+4)
		"share":
			for z in b.spots:_twinkle(v,z.at+Vector2(-82,-55),16*u)
	_draw_discovery(v,u)

# 首次用不同数学组合解出同总数时，呈现「旧办法 ★ = ★ 新办法」双星守恒对照。
static func _draw_discovery(v,u:float) -> void:
	var disc=v.g.get("discovery")
	if not disc is Dictionary or disc.is_empty():return
	var prev:Array=disc.get("prev",[])
	var curr:Array=disc.get("curr",[])
	if prev.is_empty() or curr.is_empty():return
	var mode:String=str(disc.get("mode",""))
	var total:int=int(disc.get("total",0))
	var active:bool=v.a.motion
	var pop:float=smoothstep(0.0,.36,u) if active else 1.0
	var center:=Vector2(640,140)
	var w:=476.0*(.84+.16*pop)
	var h:=80.0*(.84+.16*pop)
	v._box(center,w,h,MILK,32,7,GOLD,4.0)
	var left_at:=center-Vector2(w*.30,0)
	var right_at:=center+Vector2(w*.30,0)
	_draw_way_group(v,mode,prev,total,left_at,w*.32)
	_draw_way_group(v,mode,curr,total,right_at,w*.32)
	# 中央双星守恒环：动效时两星从两侧向等号汇合点亮，减动直接呈终态。
	var spread:float=lerpf(52.0,34.0,smoothstep(0.0,.62,u)) if active else 34.0
	for side in [-1,1]:
		var star_at:=center+Vector2(side*spread,-19.0)
		var star_r:float=14.0*(.7+.3*pop)
		v.g.star(star_at,star_r,GOLD)
		if u>.35:_twinkle(v,star_at+Vector2(side*10.0,-7.0),8.5*u)
	v.a.bead(center+Vector2(0,11),19.5,TEAL,false)
	v.canvas.label(str(total),center+Vector2(0,10),26,WHITE,34)
	v.canvas.label("=",center+Vector2(0,-18),26,Color("#684333"),30)

static func _draw_way_group(v,mode:String,parts:Array,total:int,at:Vector2,width:float) -> void:
	match mode:
		"tree":
			if parts.size()==2:
				v.a.bead(at-Vector2(30,0),17.0,Color("#eb695e"),false)
				v.canvas.label(str(parts[0]),at-Vector2(30,1),24,WHITE,30)
				v.canvas.label("+",at-Vector2(0,1),24,Color("#684333"),22)
				v.a.bead(at+Vector2(30,0),17.0,Color("#4d98d9"),false)
				v.canvas.label(str(parts[1]),at+Vector2(30,-1),24,WHITE,30)
		"market":
			var n:int=mini(parts.size(),5)
			var r:=minf(16.0,width/(float(n)*2.2))
			var step:=minf(r*2.15,width/float(maxi(n,1)))
			for i in n:
				v._draw_mini_coin(at+Vector2((i-(n-1)*.5)*step,0),int(parts[i]),r)
		"scale":
			var n:int=mini(parts.size(),5)
			var s:=minf(30.0,width/float(n)-3.0)
			var step:=minf(s+3.0,width/float(maxi(n,1)))
			for i in n:
				v._draw_mini_weight(at+Vector2((i-(n-1)*.5)*step,0),int(parts[i]),s)
		"dock":
			if total>0:
				var bar_w:=minf(width-4.0,136.0)
				var bar_h:=30.0
				var x0:=at.x-bar_w*.5
				var unit:=bar_w/float(total)
				var cursor:=0.0
				for seg in parts:
					var sv:int=maxi(1,int(seg))
					var sw:=unit*float(sv)
					var r:=Rect2(x0+cursor+1.0,at.y-bar_h*.5,maxf(14.0,sw-2.0),bar_h)
					v.canvas.plate(r,Color("#f3b461"),7,2,Color("#fff0c4"),1.5)
					v.canvas.label(str(sv),r.get_center()-Vector2(0,1),19,Color("#684333"),r.size.x)
					cursor+=sw
