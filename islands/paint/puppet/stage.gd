extends "res://common/surface.gd"
## 从后到前分别缓存远景、地面、纸偶、烟花和幕布。只有真正出现变化的图层才重画。
const Doll = preload("res://paint/puppet/doll.gd")
const Motion = preload("res://paint/puppet/motion.gd")
const Scenery = preload("res://paint/puppet/scenery.gd")
const Pigment = preload("res://paint/pigment.gd")
const Craft = preload("res://paint/puppet/craft.gd")
const Sheet = preload("res://paint/sheet.gd")
const Effects = preload("res://paint/puppet/effects.gd")
const Story = preload("res://paint/puppet/story.gd")
const ORIGIN := Vector2(200,137)
const HD := Rect2(185,113,910,425)
const TEAM := [Craft.SALMON,Craft.AQUA]

class SetPieces extends Node2D:
	var scenery := Scenery.new()
	var current: Dictionary = {}
	var fast := false
	func hang(place: Dictionary, little: bool = false) -> void:
		if current==place and fast==little:return
		fast = little
		current = place
		scenery.build(place,little)
		queue_redraw()
	func _draw() -> void:
		Pigment.plot(self,scenery)
		if scenery.picture.is_empty():return
		draw_set_transform(Vector2(440,188)-Sheet.CENTER*0.623,0.0,Vector2.ONE*0.623)
		for m in scenery.picture.ink:Pigment.paint(self,m,fast)
		draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

class Floorboards extends Node2D:
	var poses := []
	var active := 0
	var roads := []
	var editing := true
	var dragging := false
	var idle_help := false
	var guide_phase := 0.0
	func _ring(center: Vector2, rx: float, ry: float, c: Color, edge: float = -1.0) -> void:
		draw_set_transform(center,0.0,Vector2(1.0,ry/rx))
		draw_circle(Vector2.ZERO,rx,c,edge<0.0,edge,true)
		draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
	func _draw() -> void:
		if editing:
			for slot in [1-active,active]:
				if poses[slot].is_empty():continue
				var route: Dictionary = roads[slot]
				if route.length<8.0:continue
				var tint: Color = TEAM[slot]
				var chain := PackedVector2Array()
				for spot in route.points:chain.append(Motion.project(spot,0.0))
				var selected: bool = slot==active
				if selected:
					Pigment.stroke(self,chain,Color(Color.WHITE,0.76),10.0)
					Pigment.stroke(self,chain,Color(tint,0.7),5.0)
				var step := maxi(2,mini(48,ceili(route.length/24.0)))
				for j in range(0,step):
					var bead := Motion.project(Motion.point(route,float(j)/step),0.0)
					Pigment.dot(self,bead,4.5 if selected else 3.3,tint,false)
				var target := chain[-1]
				_ring(target,16.0,8.2,Color.WHITE)
				_ring(target,11.0,5.9,tint)
		for i in poses.size():
			var info: Dictionary = poses[i]
			if info.is_empty():continue
			var factor: float = info.k*(1.0-info.lift/172.0)
			var foot: Vector2 = info.floor
			_ring(foot,53*factor,11*factor,Color("#64372e2b"))
			_ring(foot,37*factor,8*factor,Color("#50293829"))
			if editing and active==i:
				_ring(foot,59*factor,15*factor,Color("#fffef9"),7.0)
				_ring(foot,59*factor,15*factor,TEAM[i],3.8)
				Pigment.dot(self,foot+Vector2(0,14*factor),6,TEAM[i])
		if idle_help and editing and not dragging and not poses[active].is_empty():
			var source: Vector2 = poses[active].center
			var direction := -1.0 if source.x>640 else 1.0
			for j in 7:
				var spot := source+Vector2(direction*(85+19*j),-25-sin(j*PI/6.0)*29)
				Pigment.dot(self,spot,5,Color.WHITE,false)
				Pigment.dot(self,spot,3.4,TEAM[active],false)
			var pointer := source+Vector2(direction*(85+114*guide_phase),-25-sin(guide_phase*PI)*29)
			draw_circle(pointer,17.0,Color("#ffffffd0"),true,-1,true)
			Pigment.dot(self,pointer,10.6,TEAM[active])

class Footlights extends Node2D:
	var effects := Effects.new()
	var notes := []
	func _draw() -> void:effects.paint(self,notes)

class Frame extends "res://common/surface.gd":
	var decor := Sheet.new()
	func _init() -> void:
		var velvet := Color("#bf3757")
		var coral := Color("#ec5d67")
		for side in [-1,1]:
			var x: int = 640+440*side
			var guide := PackedVector2Array()
			for p in [Vector2(15,126),Vector2(-52,126),Vector2(-42,195),Vector2(-24,251),Vector2(-13,282),
					Vector2(-27,373),Vector2(-36,510),Vector2(-14,517),Vector2(13,511)]:
				guide.append(Vector2(x+side*p.x,p.y))
			decor.shape(guide,velvet,4,Color("#913952"),4)
			for j in 3:
				var d: int = -10*j
				decor.thread(decor.curve([x+side*(d*1.9),138,x+side*(d*1.4),194,x+side*(d*0.38),279,x+side*(d*1.2),424,x+side*(d*1.4),502]),coral,6)
			decor.thread(decor.pts([x+side*10,276,x-side*13,285]),Sheet.GOLD,11)
			decor.bead(x-side*8,291,9,Sheet.GOLD)
			decor.gleam(x-side*8,291,5)
		for j in 9:
			var x := 242+j*99.6
			decor.shape(decor.oval(x,133,54,23.0+float(j%2)*4.0),coral,3,Sheet.GOLD,3)
			decor.thread(decor.arc(x,131,45,18,26,154),PETAL,3.0)
		for i in 8:decor.bead(291+i*99.6,145,5.4,Sheet.LEMON)
		decor.shape(decor.burst(640,137,25,13.5,5),Sheet.GOLD,3,Sheet.PEARL,3)
	const PETAL := Color("#ffaf99")
	func _draw() -> void:
		Pigment.plot(self,decor)
		plate(Rect2(185,508,910,28),Color("#ac6045"),13,6,Color("#ffc379"),3)
		for i in 20:Pigment.dot(self,Vector2(215+i*44.7,520),5.7,Sheet.LEMON)

var backdrop := SetPieces.new()
var floorboards := Floorboards.new()
var cast := [Doll.new(),Doll.new()]
var sparks := Footlights.new()
var border := Frame.new()
var at := -1
var data: Dictionary = {}
var pose_list := [{},{}]
var main_roads := []
var actor := 0
var ready_for_input := false

func install() -> void:
	backdrop.position = ORIGIN
	add_child(backdrop)
	add_child(floorboards)
	for i in 2:
		add_child(cast[i])
		cast[i].build(i)
	add_child(sparks)
	add_child(border)
	ready_for_input = true

func _draw() -> void:
	plate(HD,Color("#a95b48"),30,8,Color("#ffd88a"),5)
	plate(HD.grow(-8),Color("#502b52"),18,0,Color("#e18c53"),3)

func setup(story, which: int, active: int) -> void:
	at = which
	actor = active
	data = story.data
	backdrop.hang(data.clips[which].place)
	main_roads = []
	for i in 2:
		cast[i].set_actor(data.cast[i])
		main_roads.append(Motion.path(story.route(which,i)))
	floorboards.roads = main_roads
	floorboards.active = active

func update_pose(progress: float, edit: bool, travel: PackedVector2Array = PackedVector2Array(), seconds: float = 0.0) -> void:
	if at<0:return
	var clip: Dictionary = data.clips[at]
	var feet := []
	var roads := main_roads
	var moving := not travel.is_empty()
	if moving:
		roads = main_roads.duplicate()
		roads[actor] = Motion.path(travel)
	for i in 2:
		var track: Dictionary = clip.tracks[i]
		var shown: bool = track.show and not data.cast[i].is_empty()
		if shown:
			if edit:
				var spot: Vector2 = roads[i].points[-1]
				pose_list[i] = Motion.neutral(spot)
			else:
				pose_list[i] = Motion.choreograph(roads[i],track,clip.time,progress)
				feet.append(pose_list[i].center)
		else:pose_list[i] = {}
		cast[i].set_pose(pose_list[i],shown)
	# 舞台远侧的角色始终排在近侧之前。相遇并排时让正在编辑的角色在上方。
	if not pose_list[0].is_empty() and not pose_list[1].is_empty():
		var focus: int = actor if absf(pose_list[0].z-pose_list[1].z)<0.015 and edit else (0 if pose_list[0].z>pose_list[1].z else 1)
		if cast[focus].get_index()!=3:move_child(cast[focus],3)
	floorboards.poses = pose_list
	floorboards.editing = edit
	floorboards.dragging = moving
	floorboards.roads = roads
	floorboards.queue_redraw()
	sparks.notes = [] if edit else Effects.sparks(clip.events,seconds,clip.time,feet)
	sparks.queue_redraw()

func hint(active: bool, phase: float = 0.5) -> void:
	if floorboards.idle_help==active and floorboards.guide_phase==phase:return
	floorboards.idle_help = active
	floorboards.guide_phase = phase
	floorboards.queue_redraw()

func who(p: Vector2) -> int:
	if not ready_for_input or at<0:return -1
	var closest := -1
	var distance := INF
	for i in [actor,1-actor]:
		var info: Dictionary = pose_list[i]
		if info.is_empty():continue
		var d := p.distance_to(info.center)
		if d<distance and d<maxf(72.0,info.k*84.0):
			closest = i
			distance = d
	return closest
