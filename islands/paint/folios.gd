extends RefCounted

const Content = preload("res://paint/content.gd")
const Leaf = preload("res://paint/sheet.gd")
const MODES := [
	preload("res://paint/garden.gd"),
	preload("res://paint/town.gd"),
	preload("res://paint/animals.gd"),
	preload("res://paint/magic.gd"),
	preload("res://paint/journey.gd"),
	preload("res://paint/studio_move.gd"),
	preload("res://paint/studio_make.gd"),
	preload("res://paint/studio_feel.gd"),
	preload("res://paint/studio_play.gd"),
	preload("res://paint/studio_invent.gd")
]
static var entries := {}

static func catalog() -> Dictionary:
	if entries.is_empty():
		var i := 0
		for world in Content.worlds():
			for card in world.lessons:
				entries[card.id] = {"name":card.name,"chapter":i >> 1,"theme":world.id}
			i += 1
		entries.free = {"name":"自由创作","chapter":-1,"theme":"free"}
	return entries

static func page(id: String):
	var index: int = catalog().get(id,catalog().free).chapter
	if index < 0 or index>=MODES.size():
		var empty = Leaf.new()
		empty.prepare("free","plain","float")
		return empty
	var page_data = MODES[index].new()
	page_data.build(id)
	return page_data

static func title(id: String) -> String:
	return catalog().get(id,catalog().free).name
