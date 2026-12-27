extends RefCounted
## 页面与存档协商。点灯、开新窗和打开灯架先完整落盘，失败时保留原现场。
const Vault = preload("res://paint/duet/vault.gd")
const Glass = preload("res://paint/duet/glass.gd")

var vault: Vault
var glass := Glass.new()
var world: int
var slot := 0
var lit := false
var dirty := false
var abandoned := false
var kept := {}
var issue := ""
var resumed := false
var _timeout := -1.0
var _age := 0.0

func _init(storage: Vault) -> void:
	vault=storage
	world=vault.world
	slot=vault.last()
	var source := vault.load_piece(slot)
	if source.is_empty():
		slot+=1
		glass.open(world)
	else:
		resumed=true
		lit=source.lit
		kept=source.kept
		glass.open(world,source.work)
	if vault.blocked:issue="retry"
	elif not vault.protected.is_empty() or (slot>0 and not resumed):issue="protected"
	elif vault.recovered:issue="recovered"

func change() -> void:
	if abandoned:return
	dirty=true
	_timeout=.46

func tick(dt: float) -> bool:
	if _timeout<0 or abandoned:return true
	_timeout-=dt
	_age+=dt
	if _timeout>0 and _age<2.8:return true
	return preserve(false)

func _save(id: int, work: Dictionary, joined: bool, snapshot: Dictionary) -> bool:
	if abandoned:return false
	_timeout=-1.0
	_age=0.0
	if not vault.save(id,work,joined,snapshot):
		issue="retry" if vault.issue=="write" else vault.issue
		return false
	dirty=false
	issue=""
	return true

func preserve(check: bool = true) -> bool:
	if abandoned:return true
	if dirty:return _save(slot,glass.work,lit,kept)
	if check and vault.known.has(slot):
		var live := vault.load_piece(slot)
		if live.is_empty() or live.lit!=lit or live.work!=glass.work or live.kept!=kept or not vault.matches(slot):
			issue="protected"
			return false
	return true

func light_up() -> bool:
	if lit or abandoned or not Glass.ready(glass.work):return false
	if not _save(slot,glass.work,true,{}):return false
	lit=true
	kept={}
	return true

func split() -> bool:
	if not lit or not preserve():return false
	# 旧成品在灯架里完整保留，直到同一件作品被再次主动点亮。
	var snapshot := glass.work.duplicate(true)
	if not _save(slot,glass.work,false,snapshot):return false
	lit=false
	kept=snapshot
	return true

func next() -> bool:
	if not lit or not preserve():return false
	var fresh := Glass.fresh(world)
	if not _save(slot+1,fresh,false,{}):return false
	slot+=1
	lit=false
	kept={}
	glass.open(world,fresh)
	return true

func visit(id: int) -> Dictionary:
	var value := vault.load_piece(id)
	if value.is_empty():return {}
	return value.work if value.lit else value.kept

func abandon() -> void:
	abandoned=true
	dirty=false
	_timeout=-1.0
