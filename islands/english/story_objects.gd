extends RefCounted
## 绘本专属物件延续小镇的圆角、糖霜高光与缝线。雨滴、花朵和星光会随故事进度改变。
const KEYS:=["ribbon","star","moon","heart","blanket","puddle","rain","white_flower","purple_flower","ladder"]

static func custom(key:String) -> bool:
	return key in KEYS

static func render(s,key:String,c:Vector2,size:float) -> void:
	var g=s.g
	var r:=size*0.5
	match key:
		"moon":
			g.bead(c,r,Color("ffe79a"))
			for p in [Vector2(-0.4,-0.2),Vector2(0.32,0.42),Vector2(0.38,-0.45)]:
				g.oval(c+p*r,Vector2(0.14,0.1)*r,Color("d09a4a69"))
			for side in [-1,1]:
				var eye:=c+Vector2(side*0.23,0.05)*r
				g.draw_circle(eye,r*0.054,g.ink,true,-1,true)
			g.draw_arc(c+Vector2(0,r*0.13),r*0.11,0,PI,12,g.ink,maxf(2,r*0.045),true)
		"star":
			g.star(c+Vector2.DOWN*r*0.08,r,Color("f49429"))
			g.star(c,r,Color("ffe456"))
			g.star(c-Vector2.DOWN*r*0.06,r*0.65,Color("fff387"))
			for side in [-1,1]:
				g.draw_circle(c+Vector2(side*0.2,0.03)*r,r*0.057,g.ink,true,-1,true)
		"puddle":
			g.oval(c,Vector2(1,0.21)*r,Color("3e9fc8"))
			g.oval(c-Vector2.DOWN*0.045*r,Vector2(0.98,0.2)*r,Color("94e6ff"))
			g.oval(c-Vector2(0.28,0.084)*r,Vector2(0.34,0.035)*r,Color.WHITE)
		"rain":
			g.thing("cloud",c-Vector2.DOWN*size*0.2,size*0.86)
			for i in 12:
				var p:Vector2=c+Vector2(-0.7+0.27*(i%6),fmod(0.3*i+g.clock*0.9,0.7))*r
				g.draw_line(p,p+Vector2(-0.05,0.10)*r,Color("2f91d6"),5,true)
		"ribbon":
			for side in [-1,1]:
				var p:Vector2=c+Vector2(side*0.4,0)*r
				g.draw_line(c+Vector2.DOWN*r*0.1,c+Vector2(side*0.44,0.79)*r,g.CORAL,r*0.31,true)
				g.oval(p,Vector2(0.50,0.38)*r,Color("b93258"))
				g.oval(p+Vector2.UP*0.04*r,Vector2(0.48,0.33)*r,g.CORAL)
				g.oval(p,Vector2(0.29,0.10)*r,Color("ed5055"))
			g.bead(c,r*0.28,g.GOLD)
		"heart":
			g.thing("thanks",c,size)
		"blanket":
			var w:=size*0.95
			g.plate(g.rect(c,Vector2(w,w*0.47)),Color("77d7cc"),w*0.1,6,Color("fff4ce"),4)
			for i in 4:
				var p:Vector2=c+Vector2((i-1.5)*0.21,0.045*cos(PI*i))*w
				g.star(p,w*0.075,Color("fff4ce"))
		"white_flower","purple_flower":
			var tint:=Color("b690ee") if key=="purple_flower" else Color("fffef4")
			for i in 6:
				var p:Vector2=c+Vector2.from_angle(i*TAU/6+s.u*0.35)*r*0.57
				g.draw_circle(p+Vector2.DOWN*r*0.05,0.42*r,tint.darkened(0.15),true,-1,true)
				g.draw_circle(p,0.4*r,tint,true,-1,true)
			g.bead(c,r*0.3,g.GOLD)
		"ladder":
			for x in [-1,1]:
				g.draw_line(c+Vector2(0.26*x,-1)*r,c+Vector2(0.26*x,1)*r,Color("b97438"),r*0.13,true)
			for i in 5:
				var p:Vector2=c+Vector2.DOWN*(i-2)*0.39*r
				g.draw_line(p-Vector2.RIGHT*r*0.27,p+Vector2.RIGHT*r*0.27,Color("f3bc62"),r*0.1,true)

static func leaves(s,c:Vector2) -> void:
	s.g.draw_line(c+Vector2(0,30),c+Vector2(0,155),Color("47935b"),16,true)
	s.g.oval(c+Vector2(-33,106),Vector2(37,17),Color("61ad68"))
	s.g.oval(c+Vector2(33,125),Vector2(37,17),Color("7ec760"))

static func rain(s) -> void:
	for i in 34:
		var p:Vector2=Vector2(193+(i*127)%898,141+fmod(65.0*i+s.g.clock*160,315))
		s.g.draw_line(p,p+Vector2(-5,17),Color("effaffb8"),5,true)

static func music(s,c:Vector2) -> void:
	for i in 4:
		var side:float=1 if i%2==0 else -1
		var p:Vector2=c+Vector2(side*(87+i*18),-34-fmod(i*21+s.k*143,104))
		var tone:Color=[s.g.CORAL,s.g.JADE,s.g.GRAPE,s.g.OCEAN][i]
		s.g.oval(p,Vector2(13,9),tone)
		s.g.draw_line(p+Vector2.RIGHT*10,p+Vector2(10,-24),tone,6,true)
		s.g.draw_line(p+Vector2(10,-24),p+Vector2(25,-14),tone,6,true)

static func splash(s,c:Vector2) -> void:
	for i in 8:
		var start:=Vector2(48*(i%2*2-1),0)
		var p:Vector2=c+start*(1+s.u*(1.2+i*0.23))+Vector2.UP*(37+i*16)*s.jump
		s.g.oval(p,Vector2(6,11),Color("63cdf8"))
