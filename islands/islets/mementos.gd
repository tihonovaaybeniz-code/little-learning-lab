extends "res://islets/garden.gd"
## 小展品以底部中点为原点，习惯尺寸 144×128。统一坐标后，左右小展台可以拿来做缩小版收藏。

static func v(x:float,y:float,z:=0.0) -> Vector3:
	return Vector3(x,y,z)

func coin(p:Vector3,r:float,h:float,c:int,basis:=Basis.IDENTITY,gloss:=0.48) -> void:
	disk(p,r,h,r,c,basis*tilt(PI/2),gloss)

func heart(p:Vector3,r:float,c:int) -> void:
	for s in [-1.0,1.0]:
		egg(p+v(0.275*s,0.05,0.0)*r,r*0.47,r*0.86,r*0.37,c,roll(-0.57*s))

func brush(p:Vector3,angle:float,tint:int,k:=1.0) -> void:
	begin(p,roll(angle),k)
	egg(v(0,35),5.1,38,5.1,TOAST)
	disk(v(0,71),7.3,12.6,7.3,SKY)
	disk(v(0,63),8,2,8,OCEAN)
	egg(v(0,91),10.5,16,10.5,tint)
	cone(v(-1,103),8.8,9.8,8.8,tint,roll(0.13))
	end()

func palette() -> void:
	brush(v(2,12,-13),-0.54,MINT,1.04)
	brush(v(22,12,-16),-0.12,ROSE,1.04)
	begin(v(-6,48),roll(0.15))
	egg(v(0,-2),65,49,17,TOAST)
	egg(v(1,2,4),63,47,17,CREAM)
	coin(v(32,-14,17),11,3,TOAST)
	coin(v(32,-14,19),7.5,2.7,BROWN)
	var pigments := [ROSE,APRICOT,LEMON,MINT,OCEAN,LILAC]
	for i in 6:
		var a := 0.68 + 0.623*i
		var drop := v(48*cos(a),34*sin(a)+2,16)
		egg(drop,10.5,9.5,6,pigments[i],roll(a),0.77)
		bead(drop+v(-3,3,5),1.85,MILK)
	flower(v(-4,-6,22),14,PINK,Basis.IDENTITY)
	end()

func easel() -> void:
	for s in [-1,1]:
		rod(v(46*s,1,-8),v(17*s,111,-8),5.5,BROWN,true)
	rod(v(0,1,-25),v(0,99,-11),5.5,TOAST)
	box(v(0,66),66,46,9,TOAST)
	box(v(0,66,5),61,41,7,MILK)
	box(v(0,65,10),54,34,3,SKY)
	coin(v(-30,81,14),10.7,3,LEMON)
	cloud(v(24,84,14),0.45)
	egg(v(-14,42,13),41,11,7,LEAF)
	egg(v(23,43,14),29,16,7,LIME)
	box(v(0,20,4),69,5,14,BROWN)
	box(v(0,111,5),15,8,7,GOLD)
	flower(v(5,58,16),12,PINK,Basis.IDENTITY)
	brush(v(54,14,19),-0.17,ROSE,0.78)

func spool() -> void:
	begin(v(-15,55),roll(-0.14))
	disk(v(0,1),35.0,42,35,TOAST)
	for s in [-1.0,1.0]:
		disk(v(0,38*s),44,7,43,CREAM)
		disk(v(0,45*s),17,5,17,TOAST)
	for i in 7:
		disk(v(0,9*i-27),36.0,6,36,accent if i%2==0 else mix_color(accent,MILK,0.24))
	end()
	rod(v(8,25,3),v(49,111,3),2.8,SKY)
	egg(v(49,113,3),4.6,9,3.2,OCEAN,roll(-0.3))
	for j in 2:
		begin(v(21+j*33,28-j*8,32),roll(j-0.4),1.0-j*0.24)
		coin(v(0,0),24,5,second if j==0 else GOLD)
		hoop(v(0,0,5),21,21,MILK,Basis.IDENTITY)
		for x in [-5,5]:
			for y in [-5,5]:
				coin(v(x,y,5),2.7,1,DARK)
		end()

func wand() -> void:
	begin(v(-14,3),roll(-0.22))
	rod(v(0,0),v(0,80),5.7,accent,true)
	for i in 3:
		disk(v(0,16+i*14),6,2.4,6,MILK,roll(-0.3))
	for s in [-1,1]:
		egg(v(11*s,57,4),13,8,4,ROSE,roll(s*0.32))
	bead(v(0,57,7),7.0,GOLD)
	star(v(0,87,4),37,HONEY,Basis.IDENTITY)
	star(v(0,87,9),32.5,LEMON,Basis.IDENTITY,1.0)
	end()
	for q in [v(-49,73),v(52,50),v(42,116)]:
		star(q,10.5,MILK,Basis.IDENTITY,1.0)

func rainbow() -> void:
	var bands := [ROSE,APRICOT,LEMON,LEAF,SKY,LILAC]
	# 厚实的六色拱桥，两个端头藏进软绵绵的云团。
	for i in 6:
		var radius := 73.0-7.1*i
		for j in 10:
			var a := (j+0.5)*PI/10.0
			var piece := v(radius*cos(a),33+radius*sin(a),0)
			egg(piece,4.75,radius*0.228,6.0,bands[i],roll(a))
	for s in [-1,1]:
		cloud(v(s*53,27,4),0.79)
		heart(v(s*51,26,20),8.6,ROSE)
	star(v(0,110),13.0,GOLD,Basis.IDENTITY,1.0)

func gift() -> void:
	box(v(0,39),45,38,34,accent)
	box(v(0,43,0),9,42,35,LEMON)
	box(v(0,77),51,11,39,second)
	box(v(0,77),10,11.4,40,LEMON)
	for s in [-1,1]:
		hoop(v(18*s,100),21,13,GOLD,roll(0.5*s))
	bead(v(0,90,4),12,HONEY)
	heart(v(-25,47,34),11,MILK)

func fruit_basket() -> void:
	hoop(v(0,57,-11),58,55,TOAST,Basis.IDENTITY)
	apple(v(-27,69,-6),26,ROSE)
	egg(v(22,75,-7),22,32,21,LIME,roll(-0.3))
	rod(v(28,103,-7),v(33,115,-7),2.5,BROWN)
	egg(v(40,109,-7),9,4.9,4.3,LEAF,roll(0.25))
	apple(v(2,65,13),22,APRICOT)
	box(v(0,31,9),57,26,31,TOAST)
	for i in 3:
		box(v(0,16+i*13,10),56+i,4,32,0xf8b55e)
	for i in 7:
		box(v((i-3)*15,30,41),3,25,2,BROWN)
	box(v(0,54,13),62,6,33,HONEY)
	for i in 3:
		for k in range(3-i):
			bead(v(35+11*k+5*i,60-10*i,44),7.8,LILAC if k%2==0 else PLUM)
	flower(v(-24,39,45),13.0,MILK,Basis.IDENTITY)

func carrot(p:Vector3,s:float,a:float) -> void:
	begin(p,roll(a),s)
	egg(v(0,0),12,28,10,HONEY)
	cone(v(0,-17),11.5,17,10,HONEY,roll(PI))
	for i in 3:
		egg(v((i-1)*6,31),4.7,13,4.6,LEAF if i!=1 else LIME,roll((1-i)*0.45))
	for i in 2:
		egg(v(-4+7*i,-10+i*15,9),4,1.4,1.3,APRICOT)
	end()

func cupcake() -> void:
	box(v(0,12),58,5,42,CREAM)
	disk(v(0,32),46,21,39,PINK)
	disk(v(0,48),48,9,40,MILK)
	disk(v(0,67),33,13.8,30,TOAST)
	disk(v(0,80),34,7.7,31,CREAM)
	for i in 6:
		var angle := PI*(i+0.5)/6.0
		var tip := v(43*cos(angle),49,36*sin(angle))
		egg(tip,7,7.5+3.0*sin(angle*4.0),7,MILK)
		bead(v(30*cos(angle),85,23*sin(angle)),5.8,ROSE)
	rod(v(0,83),v(0,105),2.2,TOAST)
	star(v(0,107),21,GOLD,Basis.IDENTITY)
	star(v(0,107,3),17,LEMON,Basis.IDENTITY,1.0)

func teacup() -> void:
	disk(v(0,9),64,7,47,accent)
	disk(v(0,11),57,6,43,MILK)
	hoop(v(45,47),22,20,second,Basis.IDENTITY)
	egg(v(-3,46),48,34,33,second)
	disk(v(-3,61),48,8,33,MILK)
	disk(v(-3,69),43,2,29,BROWN)
	heart(v(-5,44,32),15,MILK)
	moving(Motion.FLOAT,v(0,83),0.25,1.4)
	for i in 3:
		var a := i*1.8
		egg(v(21*cos(a),84+11*i,i*3),5.7-i,11.5,4.6,MILK,roll(0.5*sin(a)))
	fixed()

func weather() -> void:
	begin(v(16,74,-2))
	moving(Motion.TWIRL,Vector3.ZERO,0.13,0.19)
	for i in 10:
		var b := roll(TAU*i/10)
		egg(b.y*43.0,4.8,10,5.0,GOLD,b)
	fixed()
	bead(Vector3.ZERO,33,LEMON,0.74)
	merry(v(0,3,31.0),11.5)
	end()
	cloud(v(-16,38,17),1.28)
	for i in 3:
		egg(v(i*25-39,14+i%2*4,20),4.5,8,4.4,OCEAN,roll(-0.27))

func bubble_wand() -> void:
	begin(v(-16,1),roll(-0.26))
	rod(v(0,0),v(0,52),7.5,accent,true)
	hoop(v(0,78),29,29,second,Basis.IDENTITY)
	egg(v(-6,73),18,17,15,SKY)
	bead(v(-13,77,12),3.3,MILK)
	end()
	for i in 4:
		var center := v(37*cos(i*2.7),40+i*23,12)
		var r := 8.2+i*1.4
		moving(Motion.FIREFLY,center,i*1.52,1.0)
		bead(center,r,mix_color(SKY,MILK,0.19*i),0.9)
		bead(center+v(-0.4,0.45,0.75)*r,0.2*r,MILK)
		fixed()

func fan_shell() -> void:
	for i in 7:
		var a := (i-3)*0.36
		var c := mix_color(PINK,CREAM,(i%2)*0.57)
		egg(v(-40*sin(a),30+43*cos(a),-3*abs(i-3)),13,50,11,c,roll(a))
	egg(v(0,19,5),51,12,39,accent)
	egg(v(0,23,13),46,9,34,CREAM)
	bead(v(0,47,26),27,MILK,0.95)
	bead(v(-11,58,48),5.7,0xffffff,1.0)

func planet() -> void:
	begin(v(0,61),roll(0.36))
	bead(v(0,0),42,second)
	egg(v(0,3),43,12,43,accent)
	hoop(v(0,0),72,63,LEMON,Basis.IDENTITY*tilt(1.25))
	bead(v(-17,18,31),8,mix_color(second,CREAM,0.43))
	bead(v(18,-16,34),4.6,mix_color(second,PLUM,0.26))
	end()
	for i in 3:
		star([v(-46,98),v(52,23),v(42,108)][i],10.0+i,LEMON,Basis.IDENTITY,1.0)

func snowflake() -> void:
	begin(v(0,60))
	moving(Motion.TWIRL,Vector3.ZERO,0,0.15)
	for i in 6:
		begin(Vector3.ZERO,roll(TAU*i/6))
		rod(v(0,0),v(0,48),4.5,MILK,true)
		for s in [-1,1]:
			rod(v(0,24),v(s*11,35),3.1,SKY,true)
		bead(v(0,49),7.5,second)
		end()
	fixed()
	star(Vector3.ZERO,20.0,GOLD,Basis.IDENTITY)
	end()

func sorter() -> void:
	disk(v(0,14),51,11,40,accent)
	disk(v(0,67),8,49,8,CREAM)
	var colors := [OCEAN,MINT,LEMON,HONEY,ROSE]
	for i in 5:
		disk(v(0,29+i*16),47-6*i,8.6,39-4*i,colors[i])
		bead(v(4*i-14,32+i*16,34-4*i),3.1,MILK)
	star(v(0,111),16.5,LEMON,Basis.IDENTITY)

func letter_toy(character:String) -> void:
	var color := accent
	# 用糖条和圆头拼出可辨认的学科字母，不把文字渲染成贴图。
	match character:
		"A":
			for s in [-1,1]:
				rod(v(0,100),v(s*37,16),12,color,true)
			rod(v(-22,46),v(21,46),9,color)
			apple(v(41,22,18),16.4,ROSE)
		"J":
			rod(v(27,96),v(27,42),11,color,true)
			rod(v(-12,99),v(51,99),11,color,true)
			for i in 7:
				var a := i*PI/7
				var b := (i+1)*PI/7
				rod(v(27*cos(a),42-25*sin(a)),v(27*cos(b),42-25*sin(b)),11,color,true)
			star(v(-25,59),12.0,LEMON,Basis.IDENTITY)
		"S":
			var q := [v(25,94),v(10,102),v(-11,101),v(-25,91),v(-28,78),
					v(-21,66),v(18,52),v(27,41),v(25,29),v(14,18),v(-7,15),v(-24,23)]
			for i in range(1,q.size()):
				rod(q[i-1],q[i],10.4,color,true)
			star(v(-48,60),11.2,LEMON,Basis.IDENTITY)
	star(v(43,78,18),9.2,MILK,Basis.IDENTITY)
