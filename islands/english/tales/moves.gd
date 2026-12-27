extends RefCounted
## 机关的实际起止点同时决定物件的位置、手势示范和触摸范围。
## 书脊留给角色来回穿行，重要的图案、开关和拾取点避开中缝。
const PAGE := Rect2(160,166,960,343)
const ANY_ORDER := ["eyes", "mist", "castle", "shells"]
const MOVABLE := ["carry", "path", "lift", "join"]

static func _move(kind:String, x:int, y:int, tx:int, ty:int, radius:int, sound:String,
		word:String="", arch:int=0, reach:int=80) -> Dictionary:
	return {"kind":kind, "a":Vector2(x,y), "b":Vector2(tx,ty), "r":radius, "fx":sound,
		"word":word, "arch":arch, "reach":reach}

static func _spot(kind:String, x:int, y:int, radius:int, sound:String, word:String="") -> Dictionary:
	return _move(kind,x,y,x,y,radius,sound,word)

static func _knocks() -> Array:
	return [_spot("beat",829,332,118,"door"), _spot("beat",829,332,118,"door")]

static func for_scene(scene:String) -> Array:
	match scene:
		"invite": return [_move("lift",493,360,493,242,88,"peel")]
		"visit","mail": return _knocks()
		"present": return [_move("carry",434,375,852,385,76,"toy","",55,104)]

		"wag": return [_spot("press",743,357,88,"toy")]
		"lily": return [_move("lift",753,361,753,246,99,"peel")]
		"return_bell": return [
			_move("path",388,364,555,348,76,"splash","frog",78),
			_move("path",555,348,775,364,76,"splash","leaf",80),
			_move("path",775,364,905,340,76,"toy","",62)]

		"weigh_apple": return [_move("carry",383,281,542,327,69,"scale","",38)]
		"weigh_pear": return [_move("carry",394,278,826,333,70,"scale","",41)]
		"banana_grin": return [_move("carry",420,361,699,398,82,"scale","",39,100)]

		"find_blue": return [_move("carry",376,304,733,330,74,"pour","",44,92)]
		"swirl": return [_spot("spin",735,339,113,"mix","blue"), _spot("spin",735,339,113,"mix")]
		"match_bloom": return [_move("carry",742,319,413,378,78,"wing","",46,100)]

		"drum": return [_spot("beat",495,373,96,"block"), _spot("beat",495,373,96,"block")]
		"wheel": return [_move("carry",416,391,829,405,70,"roll","",14)]
		"teddy": return [_move("carry",420,317,745,318,76,"toy","",47,93)]

		"pour": return [_move("carry",718,297,457,376,73,"pour","",55,96)]
		"cake_box": return [_move("lift",736,338,736,220,106,"cloth")]
		"crumb": return [_move("lift",747,351,747,240,85,"soft")]

		"eyes": return [_spot("press",672,279,56,"snap","eyes"),_spot("press",780,279,56,"snap","eyes")]
		"nose": return [_spot("press",726,324,52,"snap")]
		"hands": return [_move("join",587,361,865,361,68,"block")]

		"wrap": return [_move("carry",399,329,753,309,80,"cloth","",43,98)]
		"hat": return [_move("carry",414,236,767,229,65,"cloth","",13,90)]
		"sled": return [_move("path",492,316,974,426,76,"roll","",21,96)]

		"mist": return [_spot("sweep",510,328,102,"erase"), _spot("sweep",719,328,105,"erase"), _spot("sweep",854,328,97,"erase")]
		"shower": return [_spot("squeeze",540,267,98,"splash")]
		"arc": return [_move("path",539,310,858,242,83,"wing","",18,106)]

		"dew": return [_move("lift",705,337,705,238,102,"peel")]
		"slide": return [_move("lift",536,305,561,381,84,"splash")]
		"dream": return [_spot("press",768,263,82,"bubble")]

		"castle": return [_move("lift",503,351,503,240,88,"basket","one"), _move("lift",800,351,800,240,88,"basket","two")]
		"shells": return [
			_move("carry",435,278,528,424,67,"stamp","one"),
			_move("carry",745,274,697,437,67,"stamp","two"),
			_move("carry",952,282,851,433,67,"stamp","three")]
		"crab": return [
			_move("path",355,398,506,414,72,"block","one",25),
			_move("path",506,414,705,417,72,"block","two",25),
			_move("path",705,417,890,386,72,"door","",25)]

		"rail": return [_move("carry",392,332,764,337,80,"paper","",66,114)]
		"ferry": return [_move("path",367,350,842,349,99,"splash","",23,108)]
		"spring": return [_spot("squeeze",746,399,64,"toy")]
		"under": return [_move("path",781,416,449,402,69,"roll","",15)]
		"seat": return [_move("carry",448,394,757,327,73,"block","",51,86)]

		"listen": return [_move("path",365,339,748,346,103,"soft","",14,97)]
		"hug": return [_move("path",881,338,550,359,102,"cloth","",17,106)]
		"call": return [_spot("press",722,407,60,"snap")]

		"wave": return [_spot("shake",840,305,84,"wing")]
		"leap": return [_move("path",362,354,587,354,78,"splash","jump",84), _move("path",587,354,855,354,78,"splash","",87)]
		"high_five": return [_move("join",525,300,835,300,74,"snap")]

		"apple_key": return [_spot("shake",759,260,107,"wing")]
		"ball_key": return [_move("carry",426,391,787,404,80,"basket","",21,112)]
		"cat_key": return [_move("lift",481,364,477,237,90,"peel")]

		"juice_patch": return [_move("carry",434,302,855,354,67,"paper","",29,110)]
		"kite_patch": return [_spot("spin",456,375,84,"roll","kite"), _spot("spin",456,375,84,"roll")]
		"lion_wind": return [_spot("squeeze",412,340,91,"wing")]

		"star_seal": return [_move("carry",437,264,755,357,72,"stamp","",24,96)]
		"yo_mail": return [_move("lift",433,407,433,244,81,"roll")]
		"sleep": return [_move("lift",752,433,748,341,107,"cloth")]
	return []

static func available(scene:String, actions:Array, taken:Array) -> Array:
	if taken.size() >= actions.size():
		return []
	if scene not in ANY_ORDER:
		return [taken.size()]
	var choices := []
	for i in actions.size():
		if i not in taken:
			choices.append(i)
	return choices

static func nearest(actions:Array, choices:Array, p:Vector2) -> int:
	var best := INF
	var index := -1
	for i in choices:
		var action:Dictionary = actions[i]
		var d := p.distance_to(action.a)
		if action.kind == "join":
			d = minf(d,p.distance_to(action.b))
		if d <= action.r and d < best:
			best = d
			index = i
	return index

static func along(action:Dictionary, p:Vector2) -> float:
	var travel:Vector2 = action.b - action.a
	if travel.length_squared() < 1:
		return 0.0
	return clampf((p - action.a).dot(travel) / travel.length_squared(),0,1)

static func arc(action:Dictionary, t:float) -> Vector2:
	var origin:Vector2 = action.a
	return origin.lerp(action.b,t) + Vector2.UP * float(action.arch) * sin(PI*t)

# 非法进度整幕安全回到起点。进度只存已完成动作，不采信存档传入的完成标志。
static func restore(saved:Dictionary, scene:String, actions:Array) -> Array:
	if not saved.get("scene") is String or saved.scene != scene or not _integer(saved.get("version"),1,1):
		return []
	var raw = saved.get("taken")
	if not raw is Array or raw.size() > actions.size():
		return []
	var taken := []
	for value in raw:
		if not _integer(value,0,actions.size()-1):
			return []
		var i := int(value)
		if i not in available(scene,actions,taken):
			return []
		taken.append(i)
	return taken

static func _integer(value, first:int, last:int) -> bool:
	if typeof(value) not in [TYPE_INT,TYPE_FLOAT]:
		return false
	return is_finite(float(value)) and value >= first and value <= last and float(value) == floorf(float(value))
