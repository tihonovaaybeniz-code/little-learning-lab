extends RefCounted
## 手绘路网。字母只作稳定存档编号，画面朝向为上北下南。
## A B C D E
## F G H I J
## K L M N O
const COUNT:=36
const DISTRICTS:=6
const ALL:=COUNT+DISTRICTS
const RABBIT:=0
const BEAR:=1
const CHICK:=2
const CAT:=3
const MAIN:=0
const HOME:=1
const ARROWS:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const LETTERS:="ABCDEFGHIJKLMNO"

# 每行是相连的街道、起点及终点（可附红屋）、座数、乘车小队、可选的铃铛和桥。
# 每队是上车点（- 表示已在车里）、伙伴、人数、目的地、可选的车内观察、可选的前置小队。
# 第六项从一开始。正数要等那一队上过车，负数则要等那一队到过红屋。
const TRIPS:=[
	# 苹果坡。两个路口就能送完第一趟，接着引入转弯、分岔和前后顺序。
	["GHI","GI",3,[["H",RABBIT,1,MAIN]]],
	["GHI IN","GN",3,[["I",CHICK,2,MAIN]]],
	["BGL GHI CH","BI",3,[["G",BEAR,1,MAIN,"empty"]]],
	["FGHI BG BC CH","FI",3,[["B",CAT,1,MAIN],["H",RABBIT,1,MAIN,"",1]]],
	["FGHI GLM MH HC CB BG","FI",4,[["L",RABBIT,2,MAIN],["C",CHICK,1,MAIN,"riders"]]],
	["ABCD AFK KLMN NIJ IHGF BG HM","KJ",4,[["B",BEAR,1,MAIN],["M",CAT,2,MAIN,"empty"]]],

	# 贝壳湾。先排箭头。桥放下前需要到岸边摇铃铛。
	["GHI BC CH GLM MH","GI",3,[["C",RABBIT,1,MAIN]]],
	["FGHI GLM MH BG","FI",4,[["H",CHICK,2,MAIN,"empty"]],"LHI"],
	["ABCD AF FGHI ID CH HMN NI","FD",4,[["B",CAT,1,MAIN],["N",BEAR,1,MAIN,"riders"]]],
	["ABCD BG FGHIJ GLM MH CH","FJ",4,[["C",RABBIT,1,MAIN],["M",BEAR,2,MAIN,"",1]],"AHI"],
	["BCDE EJONM MHGF GLM DI CH","FO",5,[["C",CAT,2,MAIN,"empty"],["N",CHICK,2,MAIN]]],
	["ABCDE AFK KLMNO GL MHGF CHI ID EJ","KO",4,[["B",CHICK,1,MAIN],["H",RABBIT,1,MAIN],["J",BEAR,1,MAIN,"riders"]],"LNO"],

	# 风车田。长直道可以重复指令，分清刚上车的朋友和原来的乘客。
	["FGHIJ GLM MH","FJ",4,[["H",BEAR,2,MAIN,"riders"]]],
	["ABCD DIN MLK KF FGHI BG HM","KN",4,[["B",RABBIT,1,MAIN],["H",CHICK,2,MAIN,"new",1]]],
	["ABCDE EJ JIHGF FKLMNO BG CH DI","GE",5,[["M",CAT,2,MAIN],["D",BEAR,2,MAIN,"new"]]],
	["ABCD AFK KLMN NIJ HGF CHM GL","KJ",5,[["M",CHICK,1,MAIN],["A",CAT,1,MAIN,"",1],["C",RABBIT,2,MAIN,"new",2]]],
	["ABCDE AFK FGHIJ CHM MLK BG DIN","FJ",6,[["L",RABBIT,2,MAIN],["E",BEAR,1,MAIN,"new"],["G",CAT,2,MAIN,"empty"]],"NIJ"],
	["ABCDE AFK KLMNO OJI HGF CHM BG IN HI","KO",6,[["A",BEAR,1,MAIN],["H",CHICK,3,MAIN,"new"],["D",RABBIT,2,MAIN,"riders"]]],

	# 雪松岭。车票上的红屋和大雪人是两个下车点。车内原有的乘客也要记住。
	["FGHI GLM MH CH CD DI","FIG",3,[["-",RABBIT,1,HOME],["H",BEAR,1,MAIN,"",-1]]],
	["ABCD AFKL LGHI INM MH CH","ANL",3,[["-",CHICK,2,HOME],["C",CAT,2,MAIN,"new",-1]]],
	["ABCDE EJONM HM IHGF GB GLM","FOC",4,[["G",RABBIT,1,HOME],["N",BEAR,2,MAIN,"riders"]]],
	["ABCD AFK KLMNO OJIHG LG CH DI","KBJ",5,[["-",BEAR,1,MAIN],["D",CHICK,2,HOME],["M",CAT,1,MAIN,"new"]]],
	["ABCDE AFKLMN GHIJ BG LG CH ID","KJC",4,[["A",CAT,2,HOME],["N",RABBIT,2,MAIN,"empty"]],"LIJ"],
	["ABCDE AFK KLMNO OJI ID CHM GF BG IH","OEH",4,[["-",CHICK,2,HOME],["I",BEAR,1,MAIN,"empty"],["A",RABBIT,2,MAIN,"new"]]],

	# 彩糖街。用一一配对比较空座和乘客，座位不够时可以分趟送。
	["FGHIJ BG BC CH ML LG","FJ",5,[["H",RABBIT,2,MAIN,"compare"]]],
	["ABCD DINM MLK KF FGHI GB","KD",4,[["I",BEAR,2,MAIN,"compare"]]],
	["ABCDE AFK GLM MN NIJ EJ HG CHM","KE",5,[["I",CHICK,3,MAIN,"compare"]]],
	["ABCD AFK KLMNO EJO GHI CH BG DI","FCN",3,[["L",CAT,2,HOME],["J",BEAR,2,MAIN,"compare"]]],
	["ABCDE AFK KLMNO OJI IHGF CH ID GL","KEG",4,[["-",CHICK,2,HOME],["C",RABBIT,2,MAIN,"compare"],["N",CAT,1,MAIN,"new"]]],
	["ABCDE AFK KLMNO CHM GHI EJ IN GL BG","FON",4,[["A",RABBIT,2,HOME],["M",BEAR,2,MAIN,"compare"],["D",CHICK,2,MAIN,"new"]],"GNO"],

	# 星灯港。变化的道路、转乘、容量、排队和座位比较可以组合出多种送法。
	["ABCDE AFK FGHIJ BG CHM MLK DIN MN","FJ",5,[["A",BEAR,2,MAIN,"compare"],["M",CHICK,2,MAIN,"empty"]],"EIJ"],
	["ABCDE EJONM MLK KF FGHI BG CH ID IN","EKI",5,[["-",CAT,2,HOME],["L",RABBIT,1,MAIN,"empty"],["A",CHICK,2,MAIN,"new",-1]]],
	["ABCD DIN NO OJIHGF AFK KLM CH BG GL","ON",5,[["A",RABBIT,1,MAIN],["J",BEAR,2,MAIN,"new",1],["M",CAT,1,MAIN,"compare"]]],
	["ABCDE AFK KLMNO GF BG CHM DIN OJ IH","KOM",4,[["B",CHICK,2,HOME],["I",CAT,2,MAIN,"compare"],["L",RABBIT,2,MAIN,"new"]],"ANO"],
	["ABCDE AFK KLMNO OJI IHGF HM ID GL CH","EKN",5,[["-",CAT,1,MAIN],["B",RABBIT,2,HOME,"new"],["J",BEAR,2,MAIN,"compare"],["L",CHICK,1,MAIN,"riders"]]],
	["ABCDE AFK KLMNO BG FGHI ID CHM GL IN","KOH",6,[["A",RABBIT,2,HOME,"empty"],["L",CHICK,2,MAIN,"new"],["D",BEAR,2,MAIN,"compare"],["M",CAT,1,MAIN,"riders"]],"FNO"],
]

# 自由驾驶每次发车时轮换候车点，不改变原地貌。小巴可以随意兜风，也能载客。
const PARKS:=[
	["ABCDE AFK KLMNO OJE FGHIJ BG CHM DIN","KDH","AIOL"],
	["ABCDE AFK KLMNO OJE BGL GH HI CHM IN","FAJ","BOLI"],
	["ABCDE AFK KLMNO OJE FGHIJ CHM GL DI","KEM","BJOH"],
	["ABCDE AFK KLMNO OJE BG GHI CHM DIN","OAI","KLHC"],
	["ABCDE AFK KLMNO OJE FGHIJ GL CH DI","AJG","KCBN"],
	["ABCDE AFK KLMNO OJE BGL CHM DIN FGHI","KOH","ABEM"],
]

static func letter(id:int) -> String:
	return LETTERS[id] if id>=0 and id<LETTERS.length() else ""

static func index(s:String) -> int:
	return LETTERS.find(s) if s.length()==1 else -1

static func grid(id:int) -> Vector2i:
	return Vector2i(id%5,id/5)

static func direction(a:int,b:int) -> int:
	return ARROWS.find(grid(b)-grid(a))

static func _layout(id:int,round_id:int) -> Array:
	if id<COUNT:return TRIPS[id]
	var data:Array=PARKS[id-COUNT]
	var groups:=[]
	for i in 4:
		var pick:int=posmod(i+round_id,4)
		var kind:int=posmod(i+id+round_id/4,4)
		groups.append([data[2][pick],kind,2 if i%2==1 else 1,HOME if i==0 else MAIN])
	return [data[0],data[1],6,groups]

static func make(id:int,round_id:int=0) -> Dictionary:
	var raw:=_layout(id,round_id)
	var sections:Array=raw[0].split(" ",false)
	var links:=[]
	var nodes:=[]
	var edges:=[]
	for i in 15:links.append([-1,-1,-1,-1])
	for line in sections:
		var last:=-1
		for ch in line:
			var point:=index(ch)
			assert(point>=0,"车站编号应在 A 到 O 之间")
			if point not in nodes:nodes.append(point)
			if last>=0:
				var d:=direction(last,point)
				assert(d>=0,"相邻路口才能铺路 "+str(id)+" "+line)
				if links[last][d]<0:
					links[last][d]=point
					links[point][(d+2)%4]=last
					edges.append([last,point])
			last=point
	var stops:String=raw[1]
	var start:=index(stops[0])
	var goal:=index(stops[1])
	var home:=index(stops[2]) if stops.length()>2 else -1
	var gate:String=raw[4] if raw.size()>4 else ""
	var bell:=index(gate[0]) if gate!="" else -1
	var bridge:=[index(gate[1]),index(gate[2])] if bell>=0 else []
	var groups:=[]
	var waits:={}
	for row in raw[3]:
		var at:=index(row[0])
		var party:={"at":at,"kind":row[1],"size":row[2],"dest":home if row[3]==HOME else goal,
			"ask":row[4] if row.size()>4 else "","before":row[5] if row.size()>5 else 0}
		if at>=0:waits[at]=groups.size()
		groups.append(party)
	# 起步面向第一条通路，孩子看到的车头与初始转向相同。
	var facing:=0
	while facing<4 and links[start][facing]<0:facing+=1
	assert(facing<4,"发车点需要有路")
	return {"id":id,"round":round_id,"free":id>=COUNT,"world":id-COUNT if id>=COUNT else id/6,
		"start":start,"goal":goal,"home":home,"facing":facing,
		"capacity":raw[2],"bell":bell,"bridge":bridge,"groups":groups,"waits":waits,
		"all":(1<<groups.size())-1,"links":links,"points":nodes,"edges":edges}
