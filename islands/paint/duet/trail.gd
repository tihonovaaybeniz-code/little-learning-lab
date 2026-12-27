extends RefCounted
## 定距离落笔器。手指事件快慢不改变珠子间距，连线分批处理也不重复落点。
## 子类只需要实现点位与快照操作。无渲染核对用数值记录器走同一流程。
const Glass = preload("res://paint/duet/glass.gd")
var side: int
var settled := false
var _seen := []
var _point := 0
var _remaining := 0.0
var _cursor := Vector2.ZERO
var _backup_valid := false

func _init(panel: int) -> void:side=panel

func _wipe() -> void:pass
func _backup() -> void:pass
func _rewind() -> void:pass
func _plot(_item: Dictionary, _p: Vector2, _copy: int) -> void:pass

func _impress(item: Dictionary, p: Vector2) -> void:
	for i in item.copies:
		_plot(item,p.rotated(TAU*i/item.copies),i)

func _rollback(common: int) -> void:
	if common==_seen.size():return
	if common+1==_seen.size() and _backup_valid:
		# 只有最后一笔可增长。在它之前的笔已完整提交，恢复后不需要重新跑轨迹。
		_rewind()
		_seen.pop_back()
		_point=0 if _seen.is_empty() else _seen[-1].points.size()
	else:
		_wipe()
		_seen.clear()
		_point=0
	_backup_valid=false

func sync(marks: Array, live: Dictionary, limit: int, budget_us: int = 0) -> bool:
	var started := Time.get_ticks_usec()
	var desired := marks.size()+int(not live.is_empty())
	var common := 0
	while common<mini(desired,_seen.size()):
		var source: Dictionary=marks[common] if common<marks.size() else live
		if not is_same(source,_seen[common]):break
		common+=1
	var changed := common!=_seen.size()
	_rollback(common)
	var used := 0
	settled=false
	while true:
		if _seen.is_empty() or _point>=_seen[-1].points.size():
			if _seen.size()>=desired:
				settled=true
				break
			var n := _seen.size()
			_backup_valid=n+1==desired
			if _backup_valid:_backup()
			var next: Dictionary=marks[n] if n<marks.size() else live
			_seen.append(next)
			_cursor=next.points[0]
			_point=1
			_remaining=Glass.STEPS[side][next.tool]
			_impress(next,_cursor)
			used+=next.copies
		else:
			var item: Dictionary=_seen[-1]
			var end: Vector2=item.points[_point]
			var span := end.distance_to(_cursor)
			if span+.0001<_remaining:
				_remaining-=span
				_cursor=end
				_point+=1
			else:
				_cursor=_cursor.move_toward(end,_remaining)
				_remaining=Glass.STEPS[side][item.tool]
				_impress(item,_cursor)
				used+=item.copies
				if _cursor==end:_point+=1
		if used>=limit or (budget_us>0 and Time.get_ticks_usec()-started>=budget_us):break
	return changed or used>0
