extends RefCounted
## 每封信保留独立的进度，换字母再回来可以接着描。再次练习只清本封草稿，邮册里保留已寄的印记。
const Forms=preload("res://english/warmup/forms.gd")
const ABC=Forms.ABC
const ROUTE:="litjfhknmruvwxyzocesagbdpq"
const OPTIONS:=[
	"oag","bdpq","coe","bdpq","oce","tfl","gqa","nmh","ilj","iyj","khx","ilt","nhm",
	"mnh","oac","bdpq","bdpq","hru","esc","flt","uyv","uvw","wvu","kxy","jvy","zsx"
]
const FIND:="find"
const TRACE:="trace"
const SEAL:="seal"
const SENT:="sent"
var forms:=[]
var active:=11
var sheets:=[]
var delivered:=""
var marks:=PackedByteArray()
var form
var choices:=""
var phase:=""
var shifts:=PackedInt32Array()
var replays:=PackedInt32Array()

func _init() -> void:
	for c in ABC:forms.append(Forms.new(c))
	blank()

func _reset_shifts() -> void:
	shifts.resize(ABC.length())
	shifts.fill(0)
	replays.resize(ABC.length())
	replays.fill(0)
	# 首次保持 ROUTE 首字母 l 等原序，仅将易混组 b/d/p/q 其余三字错位至 0/3/1/2 打破字母序位置记忆。
	shifts[3]=2
	shifts[15]=1
	shifts[16]=1

func _choices_for(i:int) -> String:
	var base:String=OPTIONS[i]
	var k:=posmod(shifts[i],base.length())
	return base if k==0 else base.substr(k)+base.substr(0,k)

func blank() -> void:
	sheets.clear()
	sheets.resize(ABC.length())
	sheets.fill(FIND)
	delivered="0".repeat(ABC.length())
	_reset_shifts()
	select(ABC.find(ROUTE[0]))

func select(i:int) -> void:
	active=i
	form=forms[active]
	choices=_choices_for(active)
	var value:String=sheets[active]
	phase=value if value in [FIND,SEAL,SENT] else TRACE
	marks=_decode(value) if phase==TRACE else form.blank()

func step(direction:int) -> void:
	var index:=posmod(ROUTE.find(ABC[active])+direction,ROUTE.length())
	select(ABC.find(ROUTE[index]))

func restart() -> void:
	replays[active]+=1
	shifts[active]=posmod(shifts[active]+1,OPTIONS[active].length())
	sheets[active]=FIND
	select(active)

func match_card(index:int) -> bool:
	if phase!=FIND or index<0 or index>=choices.length() or choices[index]!=ABC[active]:return false
	phase=TRACE
	marks=form.blank()
	sheets[active]="0".repeat(marks.size())
	return true

func write(mask:PackedByteArray) -> bool:
	if phase!=TRACE or mask==marks:return false
	if form.enough(mask):
		sheets[active]=SEAL
		select(active)
	else:
		marks=mask.duplicate()
		var encoded:=""
		for bit in marks:encoded+="1" if bit else "0"
		sheets[active]=encoded
	return true

func deliver() -> void:
	if phase!=SEAL:return
	delivered[active]="1"
	sheets[active]=SENT
	select(active)

func draft() -> Dictionary:
	return {"edition":1,"at":active,"sheets":sheets.duplicate(),"posted":delivered}

static func _number(v,lo:int,hi:int) -> bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and lo<=v and v<=hi and floorf(v)==v

static func _binary(value,n:int) -> bool:
	if not value is String or value.length()!=n:return false
	for c in value:
		if c!="0" and c!="1":return false
	return true

static func _decode(value:String) -> PackedByteArray:
	var data:=PackedByteArray()
	for c in value:data.append(int(c))
	return data

func read(record:Dictionary) -> bool:
	# 先完整校验再替换。某一封的版本、位数或已投递关系异常，都交给上层进入保护模式。
	if record.size()!=4 or not _number(record.get("edition"),1,1) or not _number(record.get("at"),0,25):return false
	if not _binary(record.get("posted"),26) or not record.get("sheets") is Array or record.sheets.size()!=26:return false
	for i in 26:
		var value=record.sheets[i]
		if not value is String:return false
		if value==SENT:
			if record.posted[i]!="1":return false
		elif value not in [FIND,SEAL]:
			if not _binary(value,forms[i].dots.size()) or not forms[i].valid_pending(_decode(value)):return false
	delivered=record.posted
	sheets=record.sheets.duplicate()
	select(int(record.at))
	return true

func code() -> String:
	var result:="post_"+ABC[active]+"_"+phase
	return result+"_"+str(marks.count(1)) if phase==TRACE else result
