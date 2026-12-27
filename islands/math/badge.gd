extends RefCounted
## 地图与收获页共用的课堂缩影。以一件主道具带一件小配件，兼顾圆形徽章边缘和小屏辨识。
const Clay=preload("res://math/clay.gd")
const SYMBOLS:={
	"orchard":["apple","apple+leaf","apple+apple","basket","basket+apple","basket+wing"],
	"picnic":["rabbit","carrot","rabbit+carrot","carrot+carrot","cookie+apple","bear+cat"],
	"sort":["ball+ball","paint+ball","square+ball","triangle+square","paint+square","basket+triangle"],
	"garden":["flower","flower+flower","mushroom","mushroom+mushroom","apple+basket","basket+apple"],
	"pond":["firefly","leaf","firefly+leaf","firefly+firefly","firefly+spark","moon+firefly"],
	"castle":["cottage","ship","tree","rocket","train","castle"],
	"trail":["flower+flower","wing+flower","flower+wing","leaf+wing","leaf+flower","wing+wing"],
	"train":["train","train+gem","gem+arrow","gem+gem","train+spark","train+arrow"],
	"dock":["timber","timber+timber","ship+timber","crate","crate+crate","ship+crate"],
	"tree":["acorn","squirrel","acorn+acorn","squirrel+acorn","basket+acorn","acorn+leaf"],
	"mirror":["flake","flake+flake","flake+flower","diamond","diamond+flake","crown"],
	"bake":["star_cookie","bread","mold","mold+star_cookie","star_cookie+star_cookie","bread+star_cookie"],
	"bay":["bubble","fish","bubble+bubble","shell+bubble","fish+bubble","fish+shell"],
	"market":["bread","coin","bread+coin","cookie+coin","coin+coin","basket+bread"],
	"sea":["ship","rock","shell","ship+shell","arrow+ship","tower"],
	"post":["letter","stamp","letter+stamp","stamp+square","stamp+triangle","letter+crown"],
	"stitch":["fabric","fabric+fabric","scissors","scissors+fabric","quilt","quilt+flower"],
	"build":["cube","cube+cube","tower+arrow","cube+arrow","castle+cube","castle"],
	"pour":["drop","cup","cup+drop","drop+drop","cup+cup","drop+leaf"],
	"scale":["balance","pumpkin","weight","weight+weight","hamper+package","balance+weight"],
	"clock":["sun","clock","clock+drop","clock+sun","clock+arrow","moon+clock"],
	"share":["pie","pie+pie","cake","cake+bear","cake+rabbit","cake+spark"],
	"chart":["sun","cloud","rain","sun+cloud","rain+sun","cloud+chart"],
	"camp":["apple+carrot","ship+arrow","basket+cake","rain+clock","tree+cube","tower+crown"],
}
const INK:=Color("#7d4c35")
const WHITE:=Color.WHITE
const GOLD:=Color("#ffbd36")
const TEAL:=Color("#1fa990")
const RED:=Color("#ee675e")
const SKY:=Color("#398ecf")
var art

func draw(canvas,lesson:Dictionary,center:Vector2,size:float) -> void:
	if art==null:
		art=Clay.new(canvas)
		art.motion=false
	art.g=canvas
	var mode:String=lesson.get("mode","")
	var stage:=clampi(int(lesson.get("stage",0)),0,5)
	var symbol:String=SYMBOLS[mode][stage] if SYMBOLS.has(mode) else "cube+flower"
	var icons:=symbol.split("+")
	var pair:=icons.size()==2
	var main:Vector2=center-Vector2(.093,.07)*size if pair else center
	_icon(icons[0],main,size*(.81 if pair else .96),stage)
	if pair:
		var small:=center+Vector2(.198,.189)*size
		art.circle(small,size*.212,Color("#fffbe6e8"))
		_icon(icons[1],small,size*.448,(stage+2)%6)
	art.end()

func _icon(kind:String,p:Vector2,d:float,k:int) -> void:
	var color:Color=art.color(k)
	var num:int=[1,2,2,5,2,5][k]
	if kind=="gem":num=[5,10,9,12,20,8][k]
	if kind=="bread":num=[0,0,1,2,0,2][k]
	var angle:float=PI*.5 if kind=="arrow" else 0.0
	var g=art.g
	art.begin(p,d)
	match kind:
		"letter","stamp":art.letter(["ball","triangle","square"][k%3],color,kind=="stamp")
		"basket":
			art.arc(Vector2(0,-4),28,PI,TAU,INK,7)
			art.poly([Vector2(-40,-6),Vector2(40,-6),Vector2(29,33),Vector2(-29,33)],Color("#eba44f"),8)
			for i in [-1,0,1]:art.line(Vector2(i*18,-4),Vector2(i*14,29),Color("#c87a3e"),4)
			art.line(Vector2(-39,-7),Vector2(39,-7),GOLD,10)
		"cottage","castle":
			g.plate(Rect2(-29,-10,58,46),GOLD,5,4,WHITE,1.5)
			art.poly([Vector2(-36,-9),Vector2(0,-39),Vector2(36,-9)],RED,5)
			g.plate(Rect2(-10,7,20,31),INK,6,0,WHITE,2)
			if kind=="castle":
				for i in [-1,1]:
					g.plate(Rect2(i*30-10,-8,20,41),SKY,4,2,WHITE,1.5)
					art.poly([Vector2(i*30-11,-8),Vector2(i*30,-27),Vector2(i*30+11,-8)],art.color(4),3)
		"tree":
			art.line(Vector2(0,31),Vector2(0,1),INK,16)
			for i in 2:
				var y:=24-i*24
				var x:=34-i*10
				art.poly([Vector2(-x,y),Vector2(0,-27-i*17),Vector2(x,y)],TEAL if i==0 else Color("#80c45f"),6)
		"rocket":
			art.poly([Vector2(-31,29),Vector2(0,-13),Vector2(31,29)],RED,7)
			g.plate(Rect2(-18,-17,36,49),SKY,9,4,WHITE,2)
			art.poly([Vector2(-17,-17),Vector2(0,-42),Vector2(17,-17)],RED,4)
			art.bead(Vector2(0,3),11,GOLD)
		"train":
			g.plate(Rect2(3,-35,31,53),RED,9,3,WHITE,2)
			art.line(Vector2(-24,-20),Vector2(-24,2),INK,11)
			g.plate(Rect2(-39,-10,71,32),SKY,9,4,WHITE,2)
			for i in [-1,1]:art.bead(Vector2(i*21,24),12,GOLD)
		"timber":art.timber(Rect2(-42,-21,84,42),2)
		"diamond":art.poly([Vector2(0,-43),Vector2(34,0),Vector2(0,43),Vector2(-34,0)],SKY,5)
		"spark":g.star(Vector2.ZERO,41,GOLD)
		"fish":
			art.poly([Vector2(12,0),Vector2(39,-24),Vector2(39,24)],RED,5)
			art.oval(Vector2(-8,0),34,24,Color("#f28e49"))
			art.bead(Vector2(-22,-5),8,WHITE,false)
			art.circle(Vector2(-23,-6),4,INK)
			art.oval(Vector2(1,6),11,6,GOLD,.46)
		"crown":
			art.poly([Vector2(-40,-21),Vector2(-14,-4),Vector2(0,-35),Vector2(14,-4),Vector2(40,-21),Vector2(28,26),Vector2(-28,26)],GOLD,5)
			art.bead(Vector2(0,7),10,RED)
			art.line(Vector2(-28,24),Vector2(28,24),Color("#ec973c"),8)
		"fabric","quilt":
			if kind=="fabric":
				g.plate(Rect2(-39,-23,78,46),color,8,4,WHITE,2)
				g.star(Vector2.ZERO,18,GOLD)
			else:
				for i in 4:
					g.plate(Rect2(-33+(i%2)*33,-33+floori(i/2.0)*33,32,32),art.color(i),7,3,WHITE,1.5)
		"scissors":
			for i in [-1,1]:
				art.line(Vector2(i*18,-37),Vector2(-i*13,18),SKY,10)
				art.bead(Vector2(-i*17,24),14,RED,false)
				art.circle(Vector2(-i*17,24),7,WHITE)
			art.bead(Vector2(0,-5),8,GOLD)
		"cube":
			art.poly([Vector2(-36,-18),Vector2(0,-39),Vector2(36,-18),Vector2(0,0)],color.lightened(.34),4)
			art.poly([Vector2(-36,-16),Vector2(0,0),Vector2(0,39),Vector2(-36,20)],color,4)
			art.poly([Vector2(36,-16),Vector2(0,0),Vector2(0,39),Vector2(36,20)],color.darkened(.22),4)
		"drop":
			art.poly([Vector2(0,-43),Vector2(-26,-2),Vector2(26,-2)],SKY,5)
			art.bead(Vector2(0,8),31,SKY)
		"cup":
			g.plate(Rect2(-28,-35,56,69),Color("#b4dcf4"),13,4,WHITE,2)
			g.plate(Rect2(-25,-9,50,42),SKY,9,0,WHITE,1)
			for i in 4:art.line(Vector2(-25,-20+12*i),Vector2(-11,-20+12*i),WHITE,2)
		"balance":
			art.line(Vector2(0,-33),Vector2(0,27),INK,7)
			art.line(Vector2(-16,31),Vector2(16,31),TEAL,10)
			art.line(Vector2(-33,-19),Vector2(33,-19),TEAL,6)
			art.bead(Vector2(0,-18),8,GOLD)
			for i in [-1,1]:
				art.line(Vector2(i*29,-19),Vector2(i*29,9),INK,3)
				art.oval(Vector2(i*29,9),14,9,GOLD)
		"weight":
			art.bead(Vector2(0,-24),17,TEAL)
			art.circle(Vector2(0,-24),8,WHITE)
			art.poly([Vector2(-20,-12),Vector2(20,-12),Vector2(31,29),Vector2(-31,29)],TEAL,8)
			g.label(str(num),Vector2(0,6),34,WHITE)
		"clock":
			art.bead(Vector2.ZERO,43,RED,false)
			art.circle(Vector2.ZERO,34,WHITE)
			art.line(Vector2.ZERO,Vector2(0,-24),SKY,5.7)
			art.line(Vector2.ZERO,Vector2(18,8),RED,7)
			art.bead(Vector2.ZERO,5,INK,false)
		"sun","cloud","rain","moon":
			if kind=="sun":
				for i in 8:
					var z:=Vector2.from_angle(i*PI/4)
					art.line(z*33,z*43,GOLD,6)
				art.bead(Vector2.ZERO,28,GOLD)
			elif kind=="moon":
				art.bead(Vector2(-5,2),35,GOLD)
				art.circle(Vector2(11,-9),31,Color("#fff6d3"))
				g.star(Vector2(19,-12),18,SKY)
			else:
				art.bead(Vector2(0,-11),23,Color("#84bddc"))
				art.oval(Vector2(0,2),42,19,Color("#84bddc"))
				if kind=="rain":
					for i in [-1,0,1]:art.line(Vector2(i*20,25),Vector2(i*20-5,36),SKY,6)
		"pie","cake":
			art.bead(Vector2.ZERO,39,Color("#e99956"),false)
			art.circle(Vector2(0,-3),34,Color("#f999ac"))
			art.line(Vector2(0,-34),Vector2(0,28),WHITE,3)
			if kind=="cake":art.line(Vector2(-31,0),Vector2(31,0),WHITE,3)
			for i in [-1,1]:art.bead(Vector2(i*18,-12),7,RED)
		"chart":
			for i in 3:
				g.plate(Rect2(-33+i*23,13-19*i,19,18+19*i),art.color(i),4,2,WHITE,1)
		_:art.sprite(kind,p,d,k,num,angle,kind=="firefly")
	art.end()
