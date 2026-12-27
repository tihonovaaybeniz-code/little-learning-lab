extends "res://common/surface.gd"
## 发明铺和小手热身共享保存与隔离策略。操作完成才写，不在连续拖动中写盘。
const InventionShelf = preload("res://common/tales/shelf.gd")
var hub
var invention_log=InventionShelf.new()
var temporary_only:=false
var _save_notice:=false
var _finished:=false

func setup(host,lesson:Dictionary) -> void:
	hub=host
	# 每套活动使用独立的两份记录，不能让热身时的练笔覆盖发明铺作品。
	var slot:="warmup" if lesson.get("id","")=="warmup" else "bench"
	invention_log.open(str(lesson.get("storage","")),str(hub.subject),slot,"inventions")
	temporary_only=invention_log.blocked
	begin_play(invention_log.pages[0].duplicate(true))
	if temporary_only:hub.note("原来的作品已保护，这次先试着玩")
	elif invention_log.recovered:hub.note("找到上一次收好的作品啦")

## 子类在这里建场景、还原组合和播出第一句邀请。读到不合规的非空记录先调用 protect_draft()。
func begin_play(_draft:Dictionary) -> void:
	pass

func protect_draft() -> void:
	temporary_only=true

func keep_draft(data:Dictionary) -> bool:
	if temporary_only or _finished or invention_log.discarded:return false
	if not invention_log.set_page(0,data):
		hub.note("这份作品放不下啦，试试少放几样")
		return false
	return try_preserve()

func try_preserve() -> bool:
	if temporary_only or _finished:return true
	if invention_log.save():
		_save_notice=false
		return true
	if not _save_notice:hub.note("作品还没收好，请留一点存储空间")
	_save_notice=true
	return false

func abandon_changes() -> void:
	invention_log.discard()

func suspend() -> void:
	if _finished:return
	pause_play()
	try_preserve()

func leave() -> void:
	if _finished:return
	suspend()
	_finished=true
	close_play()
	hub=null

func pause_play() -> void:
	pass

func close_play() -> void:
	pass
