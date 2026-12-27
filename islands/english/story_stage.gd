extends RefCounted
## 两只软陶手偶和道具在纸盒剧场里分层演出。手偶的位置只在这里定义，触点和表演共用。
const Choreography:=preload("res://english/story_moves.gd")
const Objects:=preload("res://english/story_objects.gd")
const FRAME:=Rect2(146,119,988,408)
const CENTER:=Vector2(640,339)
const BUNNY:=Vector2(304,391)
const BEAR:=Vector2(976,391)
var g
var chapter:int
var page:=0
var token:=""
var action:=""
var k:=0.0
var u:=0.0
var jump:=0.0
var pull:=Vector2.ZERO
var speaking:=""
var bg:Texture2D
var motion:=true
var start:=CENTER
var left:=BUNNY
var right:=BEAR

func _init(host,n:int) -> void:
	g=host
	chapter=n

func set_page(row:Array,index:int) -> void:
	token=row[0]
	action=row[1]
	page=index
	start=CENTER
	left=BUNNY
	right=BEAR
	match action:
		"pass_left":start=Vector2(786,362)
		"pass_right":start=Vector2(494,362)
		"rise":start=Vector2(640,386)
		"drip":start=Vector2(640,275)
		"land","fly":start=Vector2(497,315)
		"crawl","wait","snail_food","snail_home":start=Vector2(527,414)
		"rumble":start=Vector2(742,371)
		"inside":start=Vector2(644,324)
		"on_top":start=Vector2(640,270)
		"below":start=Vector2(640,428)
		"beside":start=Vector2(820,382)
		"slow","roll","sail","chase":start=Vector2(465,380)
		"collect":start=Vector2(769,372)
		"launch":start=Vector2(640,401)
		"share":start=Vector2(652,326)
	if chapter==17 and page==0:start=Vector2(465,391)

func anchor() -> Vector2:
	return start

func friend(is_bunny:bool) -> Vector2:
	return left if is_bunny else right

func seconds() -> float:
	if action in ["launch","orbit","rainbow","starfish","chase","sail","wait"]:return 2.8
	if action in ["sing","bounce","chorus","jump","friends","roll","play","crawl","doze"]:return 2.2
	return 1.72

func paint(t:float,who:String,grab:Vector2,waiting:bool) -> void:
	motion=bool(g.motion)
	k=t if motion else (1.0 if t>0.37 else 0.0)
	u=smoothstep(0.0,1.0,k)
	jump=sin(k*PI)
	pull=grab
	speaking=who
	_backdrop()
	_pose()
	if waiting:g.halo(start,85)
	Choreography.scenery(self)
	_actors()
	Choreography.animate(self)
	if not speaking.is_empty() and motion:
		var c:=left+Vector2(66,-72) if speaking=="bunny" else right+Vector2(-67,-73)
		var sign_x:=1 if speaking=="bunny" else -1
		for i in 3:
			var from:=c+Vector2(sign_x*(15+i*10),0)
			var hh:float=7+g.pulse(10+i)*10
			g.draw_line(from-Vector2.DOWN*hh,from+Vector2.DOWN*hh,Color.WHITE,6,true)

func _backdrop() -> void:
	g.plate(FRAME.grow(12),Color("fff3cd"),27,8,Color("ffd894"),4)
	if bg==null:bg=g.hub.texture("res://english/backdrops/%02d.webp"%(chapter+1))
	if bg!=null:
		var ratio:=FRAME.size.x/FRAME.size.y
		var size:=bg.get_size()
		var cut:=Vector2(minf(size.x,size.y*ratio),minf(size.y,size.x/ratio))
		g.draw_texture_rect_region(bg,FRAME,Rect2((size-cut)*0.5,cut))
	else:g.draw_rect(FRAME,Color("c9f3f3"))
	var night:=chapter==17 or (chapter==11 and page>=4) or (chapter==4 and page>=4)
	g.draw_rect(FRAME,Color("34265248") if night else Color("fff8df18"))
	if night:
		for i in 14:
			var c:=Vector2(200+(i*143)%854,155+(i*57)%126)
			g.star(c,5+(i%4)*1.3+g.pulse()*2,Color("fff4be"))
	g.oval(Vector2(640,471),Vector2(445,43),Color("7c47362d"))
	g.oval(Vector2(640,460),Vector2(437,39),Color("fff4ca8b"))
	for c in [Vector2(167,139),Vector2(1111,139),Vector2(167,505),Vector2(1111,505)]:
		g.bead(c,10,Color("ffca56"))

func _pose() -> void:
	left=BUNNY
	right=BEAR
	var x:=0.0
	match action:
		"friends","share","shelter","freeze":x=184*u
		"wait":x=105*u
		"jump","splash":
			if chapter in [8,14]:
				left.y-=80*absf(sin(k*PI*2))
				right.y-=67*absf(sin(k*PI*2))
		"stomp":right.y-=38*absf(sin(k*PI*3))
		"tickle":right.x+=10*sin(k*PI*12)
		"spin":
			left+=Vector2(37*sin(k*TAU),27*(cos(k*TAU)-1))
			right+=Vector2(-37*sin(k*TAU),27*(cos(k*TAU)-1))
		"rumble":right.x+=8*sin(k*PI*10)
		"knock":right.y+=39*(1-u)
		"try_left","try_right","try_teddy":x=28*u
		"clap","wave":
			if chapter==14:
				left.y-=26*absf(sin(k*PI*3))
				right.y-=22*absf(sin(k*PI*3))
	left.x+=x
	right.x-=x

func _actors() -> void:
	if chapter==0 and page==0:
		g.shadow(left+Vector2.DOWN*100,226)
		g.performer("bunny",left,234,speaking=="bunny")
		g.thing("house",right,224)
		return
	for pair in [["bunny",left],["bear",right]]:
		var kind:String=pair[0]
		var where:Vector2=pair[1]
		var size:=234.0
		if action=="share":size=221
		g.shadow(Vector2(where.x,488),size)
		g.performer(kind,where,size,speaking==kind)
	if chapter==7:
		for c in [left,right]:
			if page>=1 or u>0.28:g.thing("coat",c+Vector2(0,58),143)
		if page>=2 or (page==1 and u>0.35):g.thing("scarf",right+Vector2(0,42),122)

func item(key:String,pos:Vector2,size:float) -> void:
	if size<=0:return
	if Objects.custom(key):Objects.render(self,key,pos,size)
	else:g.thing(key,pos,size)

func hero(pos:Vector2,size:float) -> void:
	item(token,pos+pull,size)

func paper(pos:Vector2,size:float) -> void:
	g.shadow(pos+Vector2.DOWN*0.46*size,size)

func sparkles(c:Vector2,r:float,amount:int=5) -> void:
	for i in amount:
		var p:=c+Vector2.from_angle(i*TAU/amount+0.7*k)*r
		g.star(p,9+5*jump,Color("ffe041"))
