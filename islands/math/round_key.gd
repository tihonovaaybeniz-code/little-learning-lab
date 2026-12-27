extends RefCounted
## 只把主课出题所需的最小信息交给主控。出题顺序或种子算法有不兼容变动时升级版本。
const Course=preload("res://math/content.gd")
const VERSION:="m1"
const MAX_SEED:=2147483647

static func _course(item:Dictionary) -> bool:
	if not item.get("stage") is int or not item.get("rounds") is int:return false
	if item.stage<0 or item.rounds<2:return false
	for world in Course.WORLDS:
		if world[0]!=item.get("mode"):continue
		if item.stage>=world[3].size():return false
		var lesson:Array=world[3][item.stage]
		return item.get("id")=="%s_%02d"%[world[0],item.stage+1] and item.rounds==lesson[3] and item.get("cue")==lesson[2]
	return false

static func _open_split(item:Dictionary) -> bool:
	return item.mode=="tree" and item.stage>=4

static func pack(item:Dictionary,at:int,seed_n:int,past:Array) -> String:
	if not _course(item) or at<1 or at>=item.rounds or seed_n<0 or seed_n>MAX_SEED:return ""
	# 开放分法每轮保留一位左屋数量。固定分法可从题面推导，不存游戏动作。
	var splits:="-"
	if _open_split(item):
		if past.size()!=at:return ""
		splits=""
		for left in past:splits+=str(left)
	var body:="%s.%s.%d.%d.%d.%s"%[VERSION,item.id,at,item.rounds,seed_n,splits]
	return body+".%08x"%body.hash()

static func unpack(item:Dictionary) -> Dictionary:
	var mark=item.get("resume")
	if not mark is Dictionary or mark.size()!=3 or not _course(item):return {}
	if not mark.get("at") is int or not mark.get("total") is int or not mark.get("key") is String:return {}
	if mark.total!=item.rounds or mark.at<1 or mark.at>=mark.total:return {}
	var key:String=mark.key
	if key.length()>140:return {}
	var fields:=key.split(".")
	if fields.size()!=7 or fields[4].length()>10 or not fields[4].is_valid_int():return {}
	var seed_n:=fields[4].to_int()
	var past:=[]
	if _open_split(item):
		if fields[5].length()!=mark.at:return {}
		for i in mark.at:
			var left:=fields[5].unicode_at(i)-48
			if left<1 or left>7 or left in past:return {}
			past.append(left)
	# 按当前课表重新编码，逐字比较版本、课程、回合、数字格式和校验值。
	if pack(item,mark.at,seed_n,past)!=key:return {}
	return {"at":mark.at,"seed":seed_n,"past":past}
