extends RefCounted
## 先亲手整理一周记录，再在同一张图上比较数量。统计时保留每一天的图标，可逐格复点。
const NEWS:=["sun","cloud","rain"]
const CREAM:=Color("#fff8e5")
const INK:=Color("#764c39")
const SKY:=Color("#408ac2")
const CORAL:=Color("#e96b63")
const GOLD:=Color("#ffbe43")
const MINT:=Color("#19ae8c")
const WHITE:=Color.WHITE

static func setup(b) -> void:
	var d:Dictionary=b.data
	var sets:=[
		[[2,3],[3,1]],[[3,2],[2,4]],[[3,2,1],[2,1,4]],
		[[3,2,2],[1,2,4]],[[4,2],[5,2]],[[3,1,3],[4,2,1],[1,2,4]],
	]
	d.counts=b._shuffled(sets[b.stage][b.round_no])
	d.total=0
	d.answer=0
	d.ready=false
	d.sun=b._shuffled(NEWS)
	# “晴天多几天”必须真的有晴天且晴天是较长的一栏。
	if b.stage in [1,4]:
		var index:int=d.counts.find(d.counts.max()) if b.stage==4 else b.rng.randi_range(0,1)
		var sun:int=d.sun.find("sun")
		d.sun[sun]=d.sun[index]
		d.sun[index]="sun"
	d.request=[]
	d.n=0
	var flat:=[]
	for i in d.counts.size():
		var x:float=b._x(i,d.counts.size(),186,427)
		var z:Dictionary=b.spot(Vector2(x,360),102,str(i),i,d.sun[i],i,d.counts[i])
		z.hit=Rect2(x-83,136,166,508)
		for _j in d.counts[i]:flat.append(i)
	flat=b._shuffled(flat)
	d.total=flat.size()
	var rows:=ceili(flat.size()*.50)
	for i in flat.size():
		var row:=floori(i*.50)
		var cols:=mini(2,flat.size()-row*2)
		var p:=Vector2(b._x(i%2,cols,154,994),b._x(row,rows,126,391))
		b.piece(d.sun[flat[i]],p,103,"weather",flat[i],0,str(flat[i]))
	match b.stage:
		1,2:
			d.goal=d.counts.find(d.counts.max() if b.stage==1 else d.counts.min())
			for z in b.spots:
				var choice:Dictionary=b.piece("column",Vector2(z.at.x,587),105,"column",z.value)
				choice.hit=z.hit
		3:
			var id:int=b.rng.randi_range(0,d.counts.size()-1)
			d.request=[id]
			d.goal=d.counts[id]
		4,5:
			var high:int=d.counts.find(d.counts.max())
			var low:int=d.counts.find(d.counts.min())
			d.request=[high,low]
			d.goal=d.counts[high]-d.counts[low]
	if b.stage>=3:
		b.piece("less",Vector2(872,407),87,"less")
		b.piece("more",Vector2(1110,407),87,"more")
		b._check(Vector2(995,561))
	for i in range(d.total,b.pieces.size()):
		b.pieces[i].active=false
		b.pieces[i].visible=false

static func act(b,p:Dictionary,z:int,r:Dictionary) -> void:
	var d:Dictionary=b.data
	match p.action:
		"weather":
			if not b._valid(p.id,z):
				b.wrong(r)
				return
			var dest:Dictionary=b.spots[z]
			p.at=Vector2(dest.at.x,499.0-dest.items.size()*79)
			p.active=false
			p.used=true
			p.placed=z
			dest.items.append(p.id)
			d.n+=1
			r.fly=true
			r.at=p.at
			r.voice=[b.number(dest.items.size())]
			if d.n!=d.total:return
			if b.stage==0:
				b._finish(r)
				return
			d.ready=true
			b.cue=["","more_days","few_days","count_days","compare_days","compare_days"][b.stage]
			r.voice=[b.tip_line(b.cue)]
			for i in range(d.total,b.pieces.size()):
				b.pieces[i].active=true
				b.pieces[i].visible=true
		"column":
			if p.value!=d.goal:
				b.wrong(r)
				return
			r.voice=[b.number(d.counts[d.goal])]
			b._finish(r)
		"less","more":
			d.answer=clampi(d.answer+(1 if p.action=="more" else -1),0,7)
			r.voice=[b.number(d.answer)]
		"check":
			if d.answer==d.goal:
				if b.stage>=4:r.voice=[b.Course.equation(d.counts[d.request[0]],d.counts[d.request[1]],true)]
				else:r.voice=[b.number(d.answer)]
				b._finish(r)
			else:b.wrong(r,"missing" if d.answer<d.goal else "excess")

static func hint(b,selected:int) -> Array:
	var d:Dictionary=b.data
	if not d.ready:
		if selected>=0 and b.pieces[selected].active:return [selected,b.pieces[selected].value]
		return b._target_hint()
	if b.stage<=2:return [d.total+d.goal,-1]
	if d.answer==d.goal:return [b._by("check"),-1]
	return [b._by("less" if d.answer>d.goal else "more"),-1]

static func _symbol(v,kind:String,pos:Vector2,size:float) -> void:
	v.a.begin(pos,size)
	if kind=="sun":
		for i in 8:
			var u:=Vector2.from_angle(i*PI/4)
			v.a.line(u*36,u*43,GOLD,6)
		v.a.bead(Vector2.ZERO,29,Color("#ffb531"))
		v.a.face(Vector2(0,5),19)
	else:
		var c:=Color("#9db5c5") if kind=="rain" else Color("#7ddbe7")
		v.a.oval(Vector2(0,4),44,20,c.darkened(.22))
		v.a.bead(Vector2(-23,0),19,c,false)
		v.a.bead(Vector2(0,-11),25,c,false)
		v.a.bead(Vector2(24,-1),20,c,false)
		v.a.oval(Vector2(0,1),39,20,c)
		v.a.face(Vector2(0,2),18)
		if kind=="rain":
			for i in 3:
				var q:=Vector2((i-1)*23,28+sin(v.t*3+i)*2)
				v.a.line(q,q+Vector2(-5,13),SKY,6.8)
	v.a.end()

static func draw(v) -> void:
	var b=v.b
	var d:Dictionary=b.data
	var w:float=b.spots.size()*186.0+69
	v._box(Vector2(427,399),w,550,Color("#fff5dd"),41,9)
	for z in b.spots:
		var x:float=z.at.x
		var faint:=Color("#f6dcaa")
		if d.ready and z.value in d.request:faint=Color("#9de1cd")
		v._box(Vector2(x,336),147,403,faint,27,0,Color("#ebbc69"),3)
		for k in 5:
			var y:=499.0-k*79
			var c:=CREAM
			if d.ready and b.stage>=4 and z.value==d.request[0] and k>=d.counts[d.request[1]] and k<d.counts[z.value]:
				c=Color("#ffda9b")
			v._box(Vector2(x,y),132,71,c,14,0,Color.TRANSPARENT,0)
		v._box(Vector2(x,592),155,94,WHITE,29,5)
		_symbol(v,z.icon,Vector2(x,592),92)
		if b.completed or (d.ready and v.g.hint_active()):v._ticks(Vector2(x+54,545),z.items.size())
	v._tray(Vector2(994,396),375,534)
	if not d.ready:
		for p in b.pieces:
			if p.action=="weather":v._box(p.home,127,112,Color("#fffdf1"),28,4)
	elif b.stage<=2:
		var ascending:bool=b.stage==1
		for i in 3:
			var x:float=910+i*85
			var h:float=76+53*i
			v._box(Vector2(x,474-h*.5),62,h,MINT if i!=(2 if ascending else 0) else CORAL,19,4)
		v.canvas.label("哪种最多" if ascending else "哪种最少",Vector2(994,551),41,INK)
	else:
		if d.request.size()==1:_symbol(v,d.sun[d.request[0]],Vector2(994,240),122)
		else:
			_symbol(v,d.sun[d.request[0]],Vector2(913,237),104)
			_symbol(v,d.sun[d.request[1]],Vector2(1075,237),104)
			v.canvas.label("-",Vector2(994,229),52,INK)
		v.canvas.label("有几天" if b.stage==3 else "相差几天",Vector2(994,326),32,INK)
		v._box(Vector2(994,407),110,89,WHITE,22,5)
		v.canvas.label(str(d.answer),Vector2(994,402),51,INK)

static func paint(v,p:Dictionary,pos:Vector2,scale:float,held:bool) -> void:
	match p.icon:
		"column":
			if v.b.completed and p.value==v.b.data.goal:v.a.check(pos+Vector2(56,17),26)
		"less","more":
			v.a.bead(pos,42*scale,CORAL if p.icon=="less" else MINT,false)
			v.a.line(pos-Vector2(16,0),pos+Vector2(16,0),WHITE,7)
			if p.icon=="more":v.a.line(pos-Vector2(0,16),pos+Vector2(0,16),WHITE,7)
		_:
			_symbol(v,p.icon,pos,(68 if p.used and not held else 99)*scale)
