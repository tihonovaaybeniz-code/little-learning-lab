extends Node2D
## 叠放干墨、湿墨、立体玩具、托盘和示范手势。主控只负责统一的时钟和背景。
const Field := preload("res://paint/warmup/field.gd")
const Hangar := preload("res://paint/warmup/hangar.gd")
const Tray := preload("res://paint/warmup/panel.gd")
const Guide := preload("res://paint/warmup/guide.gd")
var dry := Field.new()
var wet := Field.new()
var hangar := Hangar.new()
var panel := Tray.new()
var guide := Guide.new()

func mount() -> void:
	wet.moving=true
	for layer in [dry,wet,hangar,panel,guide]:add_child(layer)
	hangar.mount()

func refresh(dirty:bool) -> void:
	var g=get_parent()
	dry.refresh(g,dirty)
	wet.refresh(g,dirty)
	hangar.sync(g)
	panel.refresh(g,dirty)
	guide.refresh(g)

func tick(dt:float) -> void:
	hangar.tick(dt)

func pause() -> void:
	hangar.pause()

func dispose() -> void:
	hangar.dispose()
	hide()
	queue_free()
