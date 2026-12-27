extends RefCounted
## 原图素没有的词例用同一套软陶高光绘制，缩小到词册按钮时仍保留轮廓。
const SPECIAL:=["ink","jam","king","olive","zipper"]

static func draw(g,key:String,c:Vector2,size:float) -> void:
	var q:=size*0.01
	match key:
		"ink":
			g.plate(g.rect(c+Vector2(0,9)*q,Vector2(75,57)*q),Color("aedff1"),15*q,3*q,Color("3778a9"),3*q)
			g.plate(g.rect(c+Vector2(0,17)*q,Vector2(64,33)*q),Color("35428b"),13*q,0,Color.TRANSPARENT,0)
			g.plate(g.rect(c-Vector2(0,23)*q,Vector2(39,18)*q),Color("3d4474"),7*q,2*q)
			g.draw_line(c+Vector2(-24,7)*q,c+Vector2(-24,20)*q,Color.WHITE,4*q,true)
			g.oval(c+Vector2(35,-23)*q,Vector2(7,10)*q,Color("35428b"))
			g.oval(c+Vector2(21,-39)*q,Vector2(5,6)*q,Color("35428b"))
		"jam":
			g.plate(g.rect(c+Vector2(0,6)*q,Vector2(69,72)*q),Color("e44a67"),15*q,3*q,Color("fff3cd"),4*q)
			g.plate(g.rect(c-Vector2(0,30)*q,Vector2(77,21)*q),Color("ffae43"),9*q,3*q)
			g.plate(g.rect(c+Vector2(0,10)*q,Vector2(70,34)*q),Color("fff7dc"),3*q,0,Color.TRANSPARENT,0)
			g.thing("strawberry",c+Vector2(0,9)*q,size*0.34)
		"king":
			g.thing("bear",c+Vector2(0,9)*q,size*0.78)
			g.thing("crown",c-Vector2(0,26)*q,size*0.54)
		"olive":
			g.oval(c+Vector2(0,5)*q,Vector2(30,39)*q,Color("618334"))
			g.oval(c,Vector2(29,38)*q,Color("97b94b"))
			g.oval(c-Vector2(0,25)*q,Vector2(17,10)*q,Color("487437"))
			g.oval(c-Vector2(0,27)*q,Vector2(14,9)*q,Color("ec5f3d"))
			g.oval(c+Vector2(-18,-1)*q,Vector2(6,11)*q,Color("d6ee86"))
			g.thing("leaf",c+Vector2(26,-30)*q,size*0.33)
		"zipper":
			g.plate(g.rect(c,Vector2(51,91)*q),Color("3abbb3"),10*q,2*q)
			g.draw_line(c-Vector2(0,41)*q,c+Vector2(0,41)*q,Color("286e80"),11*q,true)
			for i in 10:
				var p:=c+Vector2(-10 if i%2==0 else -2,8*i-34)*q
				g.draw_line(p,p+Vector2.RIGHT*13*q,Color("fff3d2"),5*q,true)
			var pull:=c+Vector2(5,-26)*q
			g.bead(pull,13*q,g.GOLD)
			g.plate(g.rect(pull+Vector2(6,18)*q,Vector2(16,32)*q),Color("ffc955"),6*q,2*q,Color("b7743c"),2*q)
			g.oval(pull+Vector2(6,25)*q,Vector2(4,5)*q,Color("b27441"))
