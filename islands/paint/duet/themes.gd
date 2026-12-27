extends RefCounted
## 每座岛由成对的珐琅色、旋转份数、两只轮圈的起伏次数和默认画笔组成。
## 使用独立的色码，不把字串或随设备变化的资源编号写入作品。
const SCHEMES := [
	["F56671","17AEAE",5,10,15,0,4],
	["3894E3","70B768",3,9,6,4,2],
	["EE7D62","6183D1",4,8,4,0,4],
	["ED8C2B","5FAC72",6,12,6,1,2],
	["F2829A","328EC7",5,15,10,5,3],
	["42A682","DB8554",3,6,12,2,0],
	["D4577D","536DCA",4,4,12,0,4],
	["F677A1","9266D5",6,12,18,0,5],
	["725BD2","298DCA",5,5,10,1,5],
	["D77548","59A8CA",6,18,6,0,4],
	["438ED0","F25D5E",3,12,9,3,0],
	["E75E55","825CBA",4,8,16,0,5],
	["D95D9A","39ABAF",5,10,5,5,1],
	["DA6D44","4B9CCC",4,12,8,0,4],
	["EC9F30","9969BE",6,12,12,1,5],
	["EB576C","DD8734",3,6,9,0,1],
	["269AA5","ED8141",4,16,8,3,1],
	["8B77CC","537CC6",3,9,12,5,4],
	["E6984A","E56973",4,8,12,1,0],
	["55A869","408DCC",6,6,12,2,4]
]
const LAMPS := [Color("#FFDD85"),Color("#83D9FF"),Color("#FFA3C7")]

static func lacquer(world: int, side: int) -> Color:
	return Color(SCHEMES[world][side])

static func petals(world: int) -> int:
	return SCHEMES[world][2]

static func lobes(world: int, side: int) -> int:
	return SCHEMES[world][3+side]

static func hue(world: int, side: int) -> int:
	return SCHEMES[world][5+side]
