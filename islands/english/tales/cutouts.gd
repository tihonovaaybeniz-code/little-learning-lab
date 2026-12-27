extends "res://english/tales/atelier.gd"
## 双层信封、开合贝壳、秤盘、雪橇和帆船由分件组成。a、b 是相应机关的滑动量。
## 每种纸模以画面中的物件本身承载操作；字母只出现在故事里的钥匙、贴纸和风帆上。

func pose(item:Dictionary) -> void:
	var id:String = item.id
	if id == "spot":
		return
	# 点听只给刚才碰到的纸偶加短暂动作，不改热区和已完成的机关。
	var anchor:Vector2 = item.p
	var turn:float = item.turn
	var size:float = item.size
	if book.host.motion and book.echo_time > 0.0 and item.word == book.echo_word and anchor.distance_to(book.echo_pos) < size*.52+12:
		var t:float = 1.0-book.echo_time/.55
		if id in ["bell","tire","drum","pennant"]:
			turn += .22*sin(t*TAU*2)*(1.0-t)
		elif size < 240 and anchor.y > 189+size*.45:
			anchor.y -= 8*sin(t*PI)
			turn += .065*sin(t*TAU)
	reset(anchor,size,turn)
	var a:float = item.a
	var b:float = item.b
	var detail:String = item.detail
	if Clay.has_prop(id):
		if id in ["bear","bunny"]:
			oval(0,46,25,4,SHADE)
		if id in ["frog","dog","cat"]:
			_pet_body(id)
		native(id,0,0,100)
		_expression(id,detail,a)
		return
	match id:
		"envelope": _envelope(a)
		"note":
			rect(0,2,81,47,4,OAK)
			rect(0,0,80,47,4,IVORY,HONEY,1)
			seam(-34,-19,35,-19,Color("f2a792"),13,.8)
			seam(-34,19,35,19,Color("f2a792"),13,.8)
			star(-31,-12,2.7,GOLD)
			star(31,12,2.7,GOLD)
		"seal":
			dot(0,4,43,BERRY)
			dot(0,0,43,TOMATO)
			arc(0,0,37,0,TAU,1.8,BLUSH)
			star(0,2,32,HONEY)
			star(0,-1,32,GOLD)
			glint(-13,-9,1.34)
		"floor_mat","seat_pad":
			oval(0,3,49,10,SHADE)
			oval(0,0,49,10,BERRY if id=="floor_mat" else PLUM)
			oval(0,-1,47,9,BLUSH if id=="floor_mat" else LILAC)
			seam(-39,1,39,1,OAT,11,1.0)
			for sign_x in [-1.0,1.0]:
				heart(sign_x*32,-2,5,OAT)
		"path_dots":
			for i in 6:
				var x := -42+16*i
				oval(x,8*sin(i*.75),6,3.6,Color("d3a582"),i*.18-.22)
		"gift_wrap":
			rect(0,5,81,64,9,BERRY)
			rect(0,1,81,64,9,TOMATO)
			rect(0,-24,89,18,6,BLUSH)
			rect(0,2,18,62,3,GOLD)
			for side in [-1.0,1.0]:
				oval(15*side,-33,17,10,HONEY,-side*.53)
				oval(15*side,-34,10,4,GOLD,-side*.53)
			bead(0,-28,9,GOLD)
			heart(0,6,12,IVORY)
		"archway":
			oval(0,-15,34,31,WOOD)
			rect(0,14,68,65,5,WOOD)
			oval(0,-14,31,29,Color("754347"))
			rect(0,13,62,59,3,Color("754347"))
			rect(0,43,76,6,3,OAK)
			star(-16,-26,5,HONEY)
			star(18,-20,3,GOLD)
		"knock":
			for i in 2:
				var t := a if i == 0 else b
				var x := -22.0 + 41*i
				var y := -16.0 + 29*i
				dot(x,y,18,Color("fffcdd"))
				dot(x,y,14,Color("e8c4a3"))
				dot(x,y,10,IVORY)
				star(x,y,18*t,TOMATO)
		"bell": _bell()
		"window":
			rect(0,0,96,51,10,WOOD)
			rect(0,-1,94,49,9,Color("f4bd7b"))
			rect(0,-1,88,43,7,Color("bde8ef"))
			stroke(-27,-8,-21,-14,2,IVORY)
			stroke(-25,-1,-10,-16,1,IVORY)
			stroke(23,16,36,3,1,IVORY)
			stroke(-42,-1,42,-1,2.8,OAT)
			stroke(0,-21,0,20,3,OAT)
			for side in [-1.0,1.0]:
				var x:float = 41*side
				rect(x,-1,6,43,2,Color("ffd693"))
				dot(x,-12,1.1,OAK)
				dot(x,11,1.1,OAK)
		"sill":
			rect(0,1,99,5,2,WOOD)
			rect(0,-1,99,5,2,Color("f6bd7b"))
			stroke(-36,-2,31,-2,.8,OAT)
		"tail":
			curve(-38,30,28,27,24,-28,19,WOOD)
			curve(-38,27,27,24,23,-30,17,Color("e89955"))
			stroke(24,-21,24,-32,16,OAT)
		"pad","puddle","dish":
			var surface := JADE if id=="pad" else (SKY if id=="puddle" else OAT)
			var ry := 17.0 if id=="pad" else (8.0 if id=="puddle" else 25.0)
			oval(0,2,48,ry,surface.darkened(.18))
			oval(0,0,48,ry,surface)
			oval(0,-1,43,ry*.83,surface.lightened(.24))
			if id == "dish":
				oval(0,-1,38,ry*.74,Color("d1a88a"))
				oval(0,0,37,ry*.69,Color("ffedd5").lerp(GRASS,a))
			if id == "pad":
				poly([2,-1,39,-10,40,-3],LAGOON)
				curve(-32,5,-13,8,17,0,1.6,GRASS)
			oval(-22,-ry*.5,10,1,IVORY,-.08)
		"lotus","scoop":
			oval(0,3,47,29,LAGOON)
			oval(0,0,47,28,GRASS)
			oval(0,-3,45,24,Color("9ed369"))
			curve(-44,-1,3,13,45,-3,2.5,LAGOON)
			for i in [-1.0,1.0]:
				curve(-13,3,-2,13*i,11,21*i,2,GRASS)
				curve(6,3,24,8*i,29,14*i,2,GRASS)
			if id == "lotus":
				flower(-20,-11,9,IVORY)
			glint(24,-12)
		"scale": _scale(a,b)
		"paint_drop","shape_mark","paint_pot": _paint(id,detail)
		"bloomer": _bloom(detail)
		"leaf_star":
			var green := detail == "green"
			star(0,3,45,LAGOON if green else HONEY)
			star(0,0,45,GRASS if green else GOLD)
			star(0,-3,34,LIME if green else Color("ffea87"))
			glint(-14,-9,1.5)
		"pennant":
			oval(0,46,12,2,SHADE)
			stroke(-5,-41,-5,42,4,WOOD)
			stroke(-5,-41,-5,42,2,OAK)
			bead(-5,-43,4,HONEY)
			var y := 12-51*a
			poly([-4,y,-4,y+24,37,y+13],BERRY)
			poly([-4,y,-4,y+20,35,y+10],TOMATO)
			star(7,y+10,7,GOLD)
		"drumsticks":
			for side in [-1.0,1.0]:
				stroke(side*41,-26,side*9,21,6,WOOD)
				stroke(side*41,-27,side*9,19,4,Color("fac88a"))
				bead(side*9,19,9,BERRY if side>0 else TOMATO)
		"tire": _tire(0,0,43)
		"roadster": _car(a)
		"checkered","cover_cloth","quilt": _quilt(id)
		"tumbler":
			poly([-30,-34,30,-34,22,35,-21,35],SEA)
			poly([-27,-31,27,-31,20,32,-19,32],Color("b9ecec"))
			rect(0,-33,67,9,4,IVORY,SKY,2)
			if a > 0:
				poly([-18-6*a,30-53*a,18+6*a,30-53*a,18,31,-17,31],HONEY)
				oval(0,30-53*a,18+6*a,4,GOLD)
				dot(-7,20-43*a,3,IVORY)
				dot(5,15-39*a,2,IVORY)
			stroke(-18,-22,-14,11,4,IVORY)
			star(6,7,10,TOMATO)
		"pour_stream":
			curve(0,0,a-6,14,a,b,9,HONEY)
			curve(0,0,a-7,14,a-1,b,4,GOLD)
			dot(a+7,b-4,4,HONEY)
		"ant": _ant()
		"crumb":
			bead(0,0,34,Color("ecad58"))
			bead(-17,-9,17,GOLD)
			bead(16,-16,13,OAT)
			dot(8,5,5,WOOD)
			dot(-8,17,4,WOOD)
		"gear":
			for i in 8:
				var axis := Vector2.from_angle(i*TAU/8.0)
				stroke(axis.x*29,axis.y*29,axis.x*40,axis.y*40,12,Color("d4aea2"))
			dot(0,0,34,Color("ecd4c4"))
			dot(0,0,29,Color("f6e3ca"))
			bead(0,0,17,Color("cba59c"))
		"tin": _tin(a,b)
		"robot_eye":
			bead(0,0,44,SEA)
			dot(0,0,37,Color("275872").lerp(IVORY,a))
			if a < .45:
				curve(-19,-2,1,14,19,-2,6,SKY)
			else:
				eye(0,0,17)
				star(16,-16,8,GOLD)
		"robot_nose":
			bead(0,0,44,BERRY)
			bead(0,-1,37,TOMATO)
			heart(0,-3,18,IVORY)
		"arm":
			var fur := Color("fff0cf") if detail == "bunny" else Color("bb784e")
			curve(0,4,a*.98,b*.23,a,b,27,fur.darkened(.12))
			curve(0,0,a*.98,b*.23,a,b,25,fur)
		"mitten","paw": _hand(id,a,detail)
		"snowman": _snowman()
		"runner":
			curve(18,-14,40,-16,40,-20,2,WOOD)
			rect(-9,-3,73,10,4,BERRY)
			rect(-9,-5,74,7,3,TOMATO)
			for x in [-36,-17,1,17]:
				stroke(x,-2,x,9,4,OAK)
			stroke(-44,9,22,9,4,SEA)
			curve(22,9,34,9,34,-2,4,SEA)
		"pull_loop":
			arc(0,0,32,0,TAU,11,OAK)
			arc(0,-1,32,PI,TAU,5,HONEY)
			star(0,0,22,GOLD)
		"fog_puff":
			var mist := Color("e0edf3") if a < .3 else Color("d9eef6cc")
			oval(0,2,48,30,mist)
			for i in 6:
				var p := Vector2.from_angle(i*TAU/6)
				oval(p.x*29,p.y*25,20,17,mist)
			for i in 3:
				stroke(-26+i*5,-13+i*12,19+i*5,-13+i*12,3.4,Color("fffdf6c0"))
		"dozing_sun":
			for i in 12:
				var p := Vector2.from_angle(i*TAU/12)
				stroke(p.x*36,p.y*36,p.x*43,p.y*43,7,HONEY)
			bead(0,0,31,GOLD)
			smile(0,-1,11,1-a)
		"drizzle":
			for i in 15:
				var y := fposmod(i*17.0+book.clock*53.0,61.0)-32
				var x := -33+(i%5)*17
				stroke(x,y,x-4,y+10,3.4,SEA)
				stroke(x+1,y,x-3,y+8,1.1,SKY)
		"rain_boot":
			rect(-10,0,41,74,10,TOMATO)
			rect(1,24,70,31,13,TOMATO)
			rect(2,33,74,13,6,BERRY)
			rect(-10,-31,52,15,6,HONEY)
			star(-9,2,12,GOLD)
		"rain_band":
			var colors := [TOMATO,HONEY,GOLD,GRASS,SKY,SEA,PLUM]
			for i in colors.size():
				arc(0,24,47-3.4*i,PI,TAU,3.7,colors[i])
		"clam":
			native("shell",0,-10,92)
			oval(0,14,44,18,Color("dc6966"))
			oval(0,10,41,16,BLUSH)
			oval(0,9,34,11,OAT)
			if a > .02:
				native("shell",0,1,91*a)
		"bubble":
			dot(0,0,45,Color("caeff583"))
			arc(0,0,45,0,TAU,2.6,SKY)
			arc(0,0,42,.17,1.9,2.6,LILAC)
			arc(0,0,38,3.44,4.35,3,IVORY)
			glint(-18,-28,1.9)
		"pearl":
			bead(0,0,42,LILAC)
			dot(0,-3,39,Color("fff2e8"))
			arc(0,-3,34,.13,2.15,4.4,Color("efdbff"))
			glint(-17,-23,2.1)
			star(31,-33,12,GOLD)
		"gate","sand_tower": _sand(id,a)
		"bucket":
			poly([-34,-39,34,-39,43,37,-43,37],LAGOON)
			poly([-30,-35,30,-35,38,31,-38,31],JADE)
			rect(0,32,92,12,5,Color("289d9c"))
			oval(0,-36,34,7,MINT)
			curve(-33,-17,0,44,33,-17,4,HONEY)
			star(0,-6,12,OAT)
			glint(-18,-24)
		"shell_mark":
			oval(0,0,43,20,Color("c89a68"))
			oval(0,-4,41,17,Color("f4d59a"))
			star(0,-5,13,IVORY)
		"crab": _crab(a)
		"rails":
			for i in 13:
				var x := -43+i*7
				stroke(x,-3,x+2,3,3.2,OAK)
			for y in [-1.5,1.5]:
				stroke(-47,y,47,y,.97,INK)
		"tunnel":
			oval(0,4,40,40,Color("c6856a"))
			rect(0,21,80,42,4,Color("c6856a"))
			dot(0,6,33,Color("715065"))
			rect(0,21,66,39,2,Color("715065"))
			for i in 8:
				var p := Vector2.from_angle(PI+(i+.5)*PI/8)
				stroke(p.x*33,4+p.y*33,p.x*39,4+p.y*39,2,Color("efc9a2"))
			star(0,-20,5,HONEY)
		"postbox":
			stroke(0,2,0,46,12,WOOD)
			rect(0,-6,80,58,15,BERRY)
			rect(0,-10,80,56,16,TOMATO)
			rect(0,-21,56,8,4,INK)
			heart(0,-1,14,OAT)
			glint(-27,-28)
		"piston":
			bead(0,0,47,WOOD)
			bead(0,-2,39,JADE)
			star(0,-2,23,OAT)
		"spring":
			for i in 4:
				var y := -33+17*i
				stroke(-19,y,19,y+8,6,SEA)
				stroke(19,y+8,-19,y+16,6,SKY)
		"chair": _chair()
		"heart": heart(0,0,48,TOMATO)
		"arms":
			curve(-42,-4,-28,16,-1,5,13,Color("ffedca"))
			curve(42,-6,24,16,0,6,13,Color("b87551"))
			dot(-3,5,9,Color("fff3d6"))
			dot(6,6,9,Color("b87551"))
			heart(1,-2,10,TOMATO)
		"phone":
			rect(0,1,83,95,14,LAGOON)
			rect(0,-1,81,94,14,JADE)
			rect(0,-6,69,63,8,IVORY)
			rect(0,-7,65,59,7,Color("aee9ed"))
			stroke(-6,-42,6,-42,2.8,LAGOON)
			bead(0,27,14,OAT)
		"baton":
			rect(0,0,24,87,11,BERRY)
			rect(0,-3,22,82,10,TOMATO)
			for y in [-25,-16,17,26]:
				stroke(-9,y,9,y,4,OAT)
			star(0,1,9,GOLD)
		"finish":
			stroke(0,-42,0,43,6,WOOD)
			bead(0,-42,5,HONEY)
			for x in 5:
				for y in 3:
					rect(6+9*x,-33+9*y,9.3,9.3,0,INK if (x+y)%2 else IVORY)
		"cheer":
			for i in 9:
				var p := Vector2.from_angle(i*TAU/9)
				stroke(p.x*33,p.y*33,p.x*44,p.y*44,4,JADE if i%2 else HONEY)
		"key": _key(detail)
		"locks":
			for i in 3:
				var x := (i-1)*28
				var open := a >= i+.85
				arc(x,-6,7,PI,TAU+.4,4,HONEY)
				rect(x,3,23,20,4,HONEY if not open else JADE)
				if open:
					star(x,3,7,OAT)
				else:
					dot(x,0,3.5,WOOD)
					rect(x,4,4,8,2,WOOD)
		"pin":
			dot(0,3,46,WOOD)
			dot(0,0,46,HONEY)
			dot(0,-1,40,IVORY)
			g.label(detail,Vector2(0,-2),64,INK,59)
		"sailboat": _sailboat(a,b)
		"spool":
			bead(0,0,45,WOOD)
			bead(0,-1,39,OAK)
			arc(0,-1,31,0,TAU,8,OAT)
			bead(0,0,22,JADE)
			bead(29,0,9,TOMATO)
			star(0,0,12,GOLD)
		"string":
			curve(0,0,-54+222*a,-43,-23+415*a,-128+33*a,3.1,WOOD)
		"breath":
			for i in 3:
				curve(-46,i*15-15,0,i*14-24,33,i*15-14,3.3,SKY)
				arc(33,i*15-19,5,-1.9,1.57,2.7,SKY)
		"moon": _moon(a)
		"moon_palm":
			oval(0,0,42,19,HONEY)
			oval(0,-3,42,18,GOLD)
			for i in 3:
				oval(-29+22*i,-10,14,15,GOLD)
			heart(0,3,10,OAT)
		"cord": stroke(0,-6,0,195-163*a,3.6,PLUM)
		"cradle":
			oval(0,7,48,28,Color("a179ba"))
			oval(0,4,47,28,LILAC)
			oval(0,0,43,22,IVORY)
			for i in 4:
				star(-32+21*i,21,4,GOLD)
		_:
			push_error("未登记的英语纸模 " + id)

func _pet_body(id:String) -> void:
	var shade:Color = {"cat":Color("f6a55c"),"dog":Color("f5b66f"),"frog":GRASS}[id]
	oval(0,44,27,4,SHADE)
	oval(0,25,20,19,shade)
	oval(0,32,11,10,OAT)
	for side in [-1.0,1.0]:
		oval(side*18,39,10,6,shade,side*.21)
		oval(side*18,38,6,3,LIME if id=="frog" else OAT,side*.21)

func _expression(id:String, mood:String, progress:float) -> void:
	if id == "bear" and mood == "sad":
		oval(0,1,6,3,Color("ffd6a2"))
		curve(-4,2,0,-2,4,2,1.3,INK)
		for x in [-1.0,1.0]:
			stroke(7*x,-17,14*x,-15,1.7,INK)
		oval(13,-1,2,3.1,SKY,-.11)
		dot(12.5,-2,.65,IVORY)
	elif id in ["bunny","bear"] and mood == "hush":
		for side in [-1.0,1.0]:
			var x:float = side*11
			dot(x,-9,4.8,Color("fff3d6") if id == "bunny" else Color("b9734b"))
			curve(x-3,-9,x,-6,x+3,-9,1.7,INK)
	elif id == "zebra" and progress > .42:
		for side in [-1.0,1.0]:
			var x:float = side*12
			dot(x,-2,6,Color("f4f4eb"))
			curve(x-4,-2,x,2,x+4,-2,1.8,INK)

func _envelope(seal:float) -> void:
	rect(0,3,92,53,5,SHADE)
	rect(0,0,92,53,5,Color("e39b68"))
	rect(0,-1,90,52,5,Color("ffe2a5"))
	poly([-43,-25,0,6,43,-25],Color("f9bc7a"))
	poly([-44,23,-2,-6,43,23],Color("fff2d0"))
	poly([-44,-25,0,3,44,-25],IVORY)
	seam(-37,-23,0,1,OAK,8,.9)
	seam(0,1,37,-23,OAK,8,.9)
	for i in 6:
		stroke(-39+i*14,-26,-34+i*14,-26,1.6,TOMATO if i%2==0 else SEA)
	if seal > .1:
		dot(0,1,14,BERRY)
		dot(0,0,14,TOMATO)
		star(0,0,11,GOLD)

func _bell() -> void:
	arc(0,-30,11,PI,TAU,6,OAK)
	arc(0,-32,11,PI,TAU,3,GOLD)
	bead(0,32,11,WOOD)
	oval(0,0,30,32,Color("e1943e"))
	oval(-1,-3,29,30,GOLD)
	poly([-29,-3,-38,21,37,21,28,-3],GOLD)
	oval(0,24,41,9,OAK)
	oval(0,20,41,9,HONEY)
	oval(0,18,37,5,GOLD)
	arc(0,-4,25,3.4,4.4,3,IVORY)
	heart(0,0,12,BERRY)
	for i in [-1.0,1.0]:
		oval(i*12,-29,12,8,TOMATO,-.35*i)
	bead(0,-28,7,BERRY)

func _scale(tilt:float,grin:float) -> void:
	# 砝码位置与分镜中两只独立秤盘共用 143 单位力臂，秤面不用数字。
	rect(3,21,45,7,3,WOOD)
	rect(3,19,43,6,3,OAK)
	stroke(0,18,0,-26,5,WOOD)
	stroke(0,18,0,-26,3,HONEY)
	stroke(-35,-20+7.8*tilt,35,-20-7.8*tilt,4,WOOD)
	stroke(-35,-21+7.8*tilt,35,-21-7.8*tilt,2.7,HONEY)
	for side in [-1.0,1.0]:
		var x:float = 35*side
		var y:float = -21-7.8*side*tilt
		for sign_x in [-1.0,1.0]:
			stroke(x,y,x+sign_x*14,y+23,1.0,OAK)
		bead(x,y,2.5,GOLD)
	bead(0,-21,6.5,JADE)
	star(0,-21,4,IVORY)
	bead(3,4,16,LAGOON)
	dot(3,4,14.5,MINT)
	dot(3,4,13.5,OAT)
	for side in [-1.0,1.0]:
		eye(3+side*5.4,1,1.35)
		oval(3+side*9,5,1.9+grin,.95+grin,BLUSH)
	if grin < .4:
		dot(3,7,1.5,INK)

func _paint(id:String,detail:String) -> void:
	var tint:Color = PAINTS[detail]
	match id:
		"paint_drop":
			if detail == "red":
				rect(0,2,66,66,15,tint.darkened(.19))
				rect(0,0,66,66,15,tint)
			elif detail == "yellow":
				bead(0,1,38,tint)
			else:
				poly([0,-45,32,4,-32,4],tint)
				dot(0,8,32,tint)
				arc(0,7,30,0,PI,3,tint.darkened(.14))
			glint(-14,-12,1.55)
			smile(0,5,12)
		"shape_mark":
			oval(0,0,44,41,IVORY)
			dot(-10,38,8,IVORY)
			poly([-2,-33,20,3,-24,3],tint)
			dot(-2,7,22,tint)
			glint(-8,0)
		"paint_pot":
			rect(0,4,69,62,13,tint.darkened(.2))
			rect(0,0,68,60,13,tint)
			oval(0,-24,39,12,IVORY)
			oval(0,-25,33,8,tint)
			stroke(-26,-14,-26,14,4,tint.lightened(.55))
			star(2,7,15,OAT)

func _bloom(detail:String) -> void:
	stroke(0,39,0,-8,6,LAGOON)
	oval(-12,29,18,8,GRASS,.59)
	oval(12,24,17,7,LIME,-.64)
	var tint:Color = PAINTS[detail]
	flower(0,-9,34,tint.darkened(.13))
	flower(0,-12,34,tint)
	dot(0,-12,16,OAT)
	match detail:
		"green":
			star(0,-12,13,LAGOON)
			star(0,-13,11,GRASS)
		"pink": heart(0,-12,11,BERRY)
		"purple": dot(0,-12,8,PLUM)

func _tire(x:float,y:float,r:float) -> void:
	dot(x,y,r,INK)
	dot(x,y,r*.77,LAGOON)
	dot(x,y,r*.64,OAT)
	for i in 5:
		var ray := Vector2.from_angle(i*TAU/5)*r*.54
		stroke(x,y,x+ray.x,y+ray.y,r*.11,HONEY)
	bead(x,y,r*.29,TOMATO)

func _car(complete:float) -> void:
	# 敞篷车身在玩具熊前面，轮轴留空，幼儿能直接看到要安装的位置。
	oval(0,26,42,3,SHADE)
	rect(-7,0,68,25,7,BERRY)
	rect(0,3,93,22,8,TOMATO)
	rect(0,-5,89,6,3,Color("ff8c76"))
	rect(0,8,95,5,2,OAT)
	stroke(27,-8,23,-24,4,SEA)
	stroke(24,-21,31,-21,4,SKY)
	stroke(-39,-3,-39,-18,5,HONEY)
	heart(-6,1,7,IVORY)
	bead(42,2,4,GOLD)
	_tire(-26,13,13)
	if complete > .6:
		_tire(24,13,13)
	else:
		dot(24,13,13,Color("8c4947"))
		arc(24,13,11,0,TAU,1.2,OAT)
		bead(24,13,3,GOLD)

func _quilt(id:String) -> void:
	var thin := id == "checkered"
	var blanket := id == "quilt"
	var height := 12.0 if thin else (40.0 if blanket else 50.0)
	var tint := PLUM if blanket else TOMATO
	var accent := LILAC if blanket else BLUSH
	rect(0,1.1,97,height,6,tint.darkened(.18))
	rect(0,0,97,height,6,accent)
	for i in 8:
		var x := -39+i*11
		rect(x,0,4.5,height,1,Color(tint,.48))
	for i in 3:
		var y:float = (i-1)*height*.30
		rect(0,y,94,height*.14,1,Color(IVORY,.43))
	seam(-42,height*.41,42,height*.41,OAT,14,.6)
	if not thin:
		rect(0,-height*.37,98,height*.24,4,OAT)
		for i in 5:
			star(-36+18*i,-height*.37,4.1,HONEY if blanket else TOMATO)
		if blanket:
			for side in [-1.0,1.0]:
				star(27*side,3,9,Color("ffe788"))

func _ant() -> void:
	for j in 3:
		var x := -20+16*j
		for side in [-1.0,1.0]:
			stroke(x,5,x+side*7,20,3.8,INK)
			stroke(x+side*7,20,x+side*10,29,3.5,INK)
			oval(x+side*10,29,4,2.6,WOOD)
	oval(25,4,18,14,WOOD)
	dot(3,4,13,Color("824e44"))
	for sign_x in [-1.0,1.0]:
		curve(-21+7*sign_x,-19,-23+12*sign_x,-35,-22+17*sign_x,-31,2.7,INK)
		bead(-22+17*sign_x,-31,4,TOMATO)
	bead(-20,-3,22,Color("cd8057"))
	smile(-21,-4,8)
	glint(24,-3)

func _tin(happy:float,meet:float) -> void:
	for side in [-1.0,1.0]:
		stroke(17*side,30,19*side,39,6,SEA)
		rect(19*side,40,24,9,4,LAGOON)
		rect(19*side,38,23,9,4,JADE)
		stroke(22*side,9,36*side,13,6,SEA)
		rect(39*side,-15,10,22,5,LAGOON)
		rect(39*side,-16,9,21,4,HONEY)
	stroke(0,-37,0,-48,2.7,SEA)
	bead(0,-48,4,TOMATO)
	rect(0,19,50,32,8,LAGOON)
	rect(0,18,47,29,8,JADE)
	heart(0,25,6,IVORY)
	rect(0,-9,76,57,12,LAGOON)
	rect(0,-11,76,56,12,JADE)
	rect(0,-10,69,49,10,Color("d5f4e6"))
	for x in [-27,27]:
		bead(x,-31,2.1,HONEY)
		rect(x,3,6,3,2,BLUSH)
	curve(-12,8-3*happy,0,8+11*happy,12,8-3*happy,2.7,INK)
	for side in [-1.0,1.0]:
		var x:float = side*(139-112*meet)/2.93
		var y := (25+30*meet-24*sin(meet*PI))/2.93
		curve(side*36,13,side*38,22,x,y,7,SEA)
		curve(side*36,13,side*38,22,x,y,3,SKY)
		bead(side*36,13,4,HONEY)

func _hand(id:String, side:float, detail:String) -> void:
	var paw := id == "paw"
	var tint := Color("ffecc8") if side < 0 else Color("cb8958")
	if not paw:
		tint = Color("ff8b7e") if detail == "warm" else GOLD
	var cuff := BERRY if detail == "warm" else LAGOON
	oval(0,1,27,35,tint.darkened(.15))
	oval(0,-4,27,33,tint)
	oval(-25*side,2,12,19,tint,.54*side)
	if paw:
		for i in [-1.0,0.0,1.0]:
			oval(14*i,-21,9,12,tint,.12*i)
			oval(13*i,-19,6,7,BLUSH)
		oval(0,3,14,9,BLUSH)
	else:
		rect(0,30,53,17,6,cuff)
		seam(-20,30,20,30,OAT,6,2)
		star(0,-5,16,IVORY)
	glint(-13,-22)

func _snowman() -> void:
	for side in [-1.0,1.0]:
		stroke(15*side,10,38*side,-2,3,WOOD)
		stroke(33*side,0,32*side,-6,3,WOOD)
		oval(38*side,-3,6,7,TOMATO,.47*side)
	oval(0,41,36,4,SHADE)
	dot(0,13,30,Color("8bcde2"))
	dot(0,11,29,IVORY)
	dot(0,-19,23,SKY)
	dot(0,-21,22,IVORY)
	smile(0,-22,8)
	poly([0,-22,16,-19,0,-18],OAK)
	dot(0,-20,2.5,HONEY)
	for y in [12,21,30]:
		bead(0,y,2.6,SEA)

func _sand(id:String,whole:float) -> void:
	var sand := Color("f5c16d")
	var honey := Color("d89a4f")
	if id == "sand_tower":
		poly([-27,-26,27,-26,37,38,-37,38],honey)
		poly([-25,-28,25,-28,31,34,-31,34],sand)
		rect(0,-25,72,18,4,honey)
		for i in 4:
			rect(-27+18*i,-30,13,19,2,sand)
		rect(0,-20,70,7,2,sand)
		rect(0,1,15,20,6,WOOD)
		return
	if whole > .5:
		for side in [-1.0,1.0]:
			rect(31*side,9,28,53,3,honey)
			rect(31*side,6,24,53,3,sand)
			for i in 3:
				rect(31*side+(i-1)*9,-20,6,11,1,sand)
			rect(31*side,1,8,13,4,WOOD)
		stroke(0,-43,0,-13,2.2,WOOD)
		poly([0,-42,21,-35,0,-29],TOMATO)
		star(6,-35,4,GOLD)
	rect(0,10,53,52,4,honey)
	rect(0,8,49,51,4,sand)
	for i in 4:
		rect(-18+12*i,-17,8,11,1,sand)
	rect(0,18,28,34,5,WOOD)
	dot(0,10,14,WOOD)
	rect(0,18,23,34,3,Color("8c5245"))
	dot(0,10,11.5,Color("8c5245"))
	for i in 5:
		var p := Vector2.from_angle(PI+i*PI/4)*17
		dot(p.x,p.y+10,2,OAT)
	oval(0,36,48,4,Color("bf84483a"))

func _crab(waving:float) -> void:
	for side in [-1.0,1.0]:
		var lift := waving * (4+5*sin(book.clock*6))
		for j in 3:
			stroke(19*side,10+j*4,(40-j*5)*side,18+j*6,3.6,BERRY)
		stroke(21*side,5,36*side,-9-lift,5,BERRY)
		oval(36*side,-13-lift,10,12,TOMATO)
		poly([37*side,-13-lift,45*side,-26-lift,45*side,-11-lift],BERRY)
		bead(11*side,-11,8,TOMATO)
		eye(11*side,-12,4)
	oval(0,8,29,19,BERRY)
	oval(0,5,29,19,TOMATO)
	curve(-7,4,0,14,7,4,2.6,INK)
	oval(-15,5,5,3,BLUSH)
	oval(15,5,5,3,BLUSH)
	glint(-12,-6)

func _chair() -> void:
	for x in [-35,35]:
		stroke(x,-37,x,42,7,WOOD)
		stroke(x-1,-37,x-1,42,4,OAK)
	bead(-35,-37,5,HONEY)
	bead(35,-37,5,HONEY)
	rect(0,-21,74,28,7,OAK)
	rect(0,-24,67,21,7,Color("f7bc76"))
	star(0,-24,8,OAT)
	rect(0,9,89,12,5,WOOD)
	rect(0,6,89,11,5,OAK)
	rect(0,3,79,8,4,BLUSH)
	seam(-32,4,32,4,OAT,10,1)

func _key(text:String) -> void:
	stroke(-11,2,38,2,11,WOOD)
	stroke(-11,-1,38,-1,10,GOLD)
	for x in [23,36]:
		stroke(x,1,x,14,8,HONEY)
	bead(-15,0,28,HONEY)
	dot(-15,-2,22,OAT)
	g.label(text,Vector2(-15,-4),34,INK,35)
	var image:String = {"A":"apple","B":"ball","C":"cat"}[text]
	native(image,-27,-25,34)

func _sailboat(j:float,k:float) -> void:
	# 缝线先画出空帆，果汁布片和风筝按剧情依次补齐。
	stroke(-4,-41,-4,16,3,WOOD)
	poly([-3,-40,16,-35,-3,-30],TOMATO)
	seam(-7,-29,-36,9,OAK,10,1)
	seam(-1,-34,36,8,OAK,10,1)
	seam(-35,9,36,9,OAK,13,1)
	if j > .01:
		poly([-7,9-37*j,-7,9,-7-29*j,9],JADE)
	if k > .01:
		poly([-1,9-41*k,-1,9,-1+37*k,9],GOLD)
		poly([-1,9-41*k,-1,9,-1+17*k,9],Color("ff9266"))
	poly([-46,12,46,12,30,35,-29,35],BERRY)
	poly([-44,14,44,14,30,31,-29,31],TOMATO)
	rect(0,13,94,6,3,HONEY)
	for x in [-21,0,21]:
		dot(x,23,5,OAT)
		dot(x,23,3.5,SEA)
	for i in 5:
		curve(-45+i*18,34,-36+i*18,42,-27+i*18,34,3,SKY)

func _moon(asleep:float) -> void:
	bead(0,0,43,HONEY)
	dot(0,-2,42,Color("ffe485"))
	oval(-21,-17,8,5,Color("ffd36d"),-.5)
	oval(22,-12,6,3,Color("ffcc67"),.4)
	oval(5,29,6,4,Color("ffca65"))
	smile(0,0,14,asleep)
	star(30,-30,12,IVORY)
