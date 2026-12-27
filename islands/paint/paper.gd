extends Node2D

const Sheet = preload("res://paint/sheet.gd")
const Pigment = preload("res://paint/pigment.gd")
const Session = preload("res://paint/session.gd")
const Folios = preload("res://paint/folios.gd")
const Replay = preload("res://paint/replay.gd")

# 静态底稿和落定笔迹只在换纸、落笔、撤销时重建；动效只改变整体位置，不逐帧重绘旧笔迹。
class Drawing extends Node2D:
	var sheet
	var marks: Array = []
	var thumbnail := false
	var shown := -1
	func _draw() -> void:
		if sheet == null:return
		Pigment.plot(self,sheet)
		for i in (marks.size() if shown<0 else shown):
			Pigment.paint(self,marks[i],thumbnail)

class Copper extends Node2D:
	var session
	var moment := 0.0
	var guide_index := -1
	var guide_goal := -1
	var demo := -1.0
	var demo_id := 0
	var nudge := 0.0
	var tracks: Array = []
	var motion := true
	var celebration := -1.0
	var comic := false
	var replay_live: Dictionary = {}
	var collage
	var refresh_delay := 0.0

	func refresh() -> void:
		if session==null:return
		if not session.current.is_empty() or guide_index!=session.guide_index or session.erasing or session.can_turn():nudge = 0.0
		if demo>=0.0 and not session.current.is_empty():demo = -1.0
		if guide_index!=session.guide_index or guide_goal!=session.hits.size():
			guide_index = session.guide_index
			guide_goal = session.hits.size()
			demo = -1.0
			tracks.clear()
			if not session.is_open():
				var step: Dictionary = session.task()
				for i in step.paths.size():
					if session.hits.has(i) and step.kind!="create":continue
					var trace: PackedVector2Array = Session.sample(step.paths[i],9.0)
					tracks.append(trace)
			demo_id = 0
		queue_redraw()

	func show_drag() -> void:
		# 示范一小段移动，保持独立于作品与整步示范图案。
		nudge = 2.2
		queue_redraw()

	func replay() -> void:
		nudge = 0.0
		refresh()
		if tracks.is_empty():return
		demo = 0.0
		demo_id = 0

	func tick(dt: float) -> void:
		moment += dt
		if nudge>0.0:
			nudge = maxf(0.0,nudge-dt)
			if nudge<=0.0:queue_redraw()
		var showing := demo>=0.0
		if demo>=0.0 and not tracks.is_empty():
			var duration := clampf(tracks[demo_id].size()*0.019,0.68,2.65)
			demo += dt/duration
			if demo>1.24:
				demo_id += 1
				if demo_id>=tracks.size():
					demo = -1.0
					demo_id = 0
				else:
					demo = 0.0
		if session!=null and (not session.current.is_empty() or session.removing):
			demo = -1.0
		if showing and demo<0.0:queue_redraw()
		if celebration>=0.0 or demo>=0.0 or (motion and session!=null and not session.is_open()):
			refresh_delay -= dt
			if refresh_delay<=0.0:
				# 辅助指引按 30 帧刷新。真正落笔仍由触摸事件直接请求绘制，不受这里限制。
				refresh_delay = 1.0/30.0
				queue_redraw()

	func _draw() -> void:
		if collage!=null:
			collage.overlay(self)
			return
		if not replay_live.is_empty():
			Pigment.paint(self,replay_live)
			_pencil(replay_live.points[-1],replay_live.color,0.5,true)
			return
		if celebration>=0.0:
			if not motion:return
			# 三格画按阅读顺序依次点亮。最后一拍展示整篇故事。
			if comic:
				var spot := floori(fposmod(celebration,3.2)/0.8)
				if spot<3:
					for j in 3:
						var cell := Rect2(32+276*j,66,248,410)
						if j==spot:draw_rect(cell.grow(1.5),Sheet.GOLD,false,6.0,true)
						else:draw_rect(cell,Color("#43324a49"))
				return
			for i in 17:
				var spot := PaperParticle.sample(celebration,i)
				var color: Color = Pigment.SWATCH[i%8]
				Pigment._shine(self,Vector2(spot.x,spot.y),spot.z,Color(color,0.88))
			return
		if session==null:return
		if session.mirror:
			var edge := Color.WHITE if session.paper in ["night","deep"] else Sheet.PURPLE
			draw_dashed_line(Vector2(432,20),Vector2(432,524),Color(edge,0.48),3.0,10.0)
			for y in [17,527]:Pigment._shine(self,Vector2(432,y),11.0,edge)
		if not session.is_open() and not session.removing:
			_guides()
		if not session.current.is_empty():
			Pigment.paint(self,session.current)
		if session.removing and not session.erase_outside:
			var center: Vector2 = session.erase_cursor
			draw_circle(center,23.0,Color(1,1,1,0.6),true,-1,true)
			draw_circle(center,24.0,Sheet.ROSE,false,4.0,true)

	func _guides() -> void:
		var step: Dictionary = session.task()
		var c: Color = step.color
		var halo := Sheet.NAVY if c.get_luminance()>0.59 else Color.WHITE
		var pulse := 0.5+sin(moment*3.5)*0.5 if motion else 0.5
		var holding: bool = not session.current.is_empty()
		var opacity := 0.28 if holding else 0.77
		if step.kind in ["imagine","create"] and demo<0.0:
			if not holding:
				var r: Rect2 = step.zone
				if nudge>0.0 and session.creating():
					var d := Vector2(minf(r.size.x*.32,64),0)
					var a := r.get_center()-d
					var b := r.get_center()+d
					var progress := smoothstep(0.0,1.35,2.2-nudge) if motion else 1.0
					draw_dashed_line(a,b,Color(halo,.83),10.0,11.0)
					draw_dashed_line(a,b,c,5.0,11.0)
					_pencil(a.lerp(b,progress),c,0.5,true)
				var glow := Color(c,0.43+pulse*0.25)
				if step.get("strict_zone",false):
					var border: PackedVector2Array = session.sheet.box(r.position.x,r.position.y,r.size.x,r.size.y,15.0)
					draw_polyline(border,Color(c,0.7),5,true)
				for corner in [r.position,r.end,Vector2(r.end.x,r.position.y),Vector2(r.position.x,r.end.y)]:
					Pigment._shine(self,corner,12.0+pulse*3.0,glow)
			return
		for i in tracks.size():
			var track: PackedVector2Array = tracks[i]
			var p := track[0]
			var focus := i==demo_id
			if step.kind=="dot":
				var r := maxf(19.0,step.width*0.48)+(2.0+3*pulse if focus else 1.0)
				draw_circle(p,r,Color(halo,opacity),false,7,true)
				draw_circle(p,r,Color(c,opacity),false,3.0,true)
				draw_circle(p,r-3,Color(c,0.1),true,-1,true)
				if session.mirror:draw_circle(Session.flip(p),r,Color(c,0.4),false,3,true)
			else:
				var segments := PackedVector2Array()
				for j in range(1,track.size(),2):
					segments.append(track[j-1])
					segments.append(track[j])
				if not segments.is_empty():
					draw_multiline(segments,Color(halo,opacity*0.84),8.5,true)
					draw_multiline(segments,Color(c,opacity),4.5,true)
					if session.mirror:
						var mirror_lines := PackedVector2Array()
						for q in segments:mirror_lines.append(Session.flip(q))
						draw_multiline(mirror_lines,Color(c,opacity*0.67),4.0,true)
				if not holding:
					draw_circle(p,14.0+pulse*2.0,Color(halo,opacity),true,-1,true)
					draw_circle(p,9.0+pulse*2.0,c,true,-1,true)
					if p.distance_to(track[-1])>33.0:
						Pigment._shine(self,track[-1],16.0,halo)
						Pigment._shine(self,track[-1],12.0,c)
			if focus and not holding:
				var pos := p
				if demo>=0.0:
					var at := clampi(floori(demo*(track.size()-1)),0,track.size()-1)
					pos = track[at]
					Pigment.stroke(self,track.slice(0,at+1),Color(c,0.75),minf(step.width,24))
					if session.mirror:
						var reflected := PackedVector2Array()
						for k in at+1:reflected.append(Session.flip(track[k]))
						Pigment.stroke(self,reflected,Color(c,0.58),minf(step.width,24))
				elif motion and step.kind!="dot":
					var progress := fposmod(moment,4.2)/4.2
					pos = track[floori(progress*(track.size()-1))]
				_pencil(pos,c,pulse,demo>=0.0)

	func _pencil(p: Vector2, color: Color, pulse: float, active: bool) -> void:
		var dx := 1 if p.x<785 else -1
		var dy := -1 if p.y>84 else 1
		var axis := Vector2(dx*0.67,dy*0.74)
		var q := p+axis*(3+4*pulse)
		var end := q+axis*(63 if active else 45)
		var a := q+axis*10
		var b := end-axis*8
		Pigment.stroke(self,PackedVector2Array([a,end]),Color("#744028"),17)
		Pigment.stroke(self,PackedVector2Array([a,end]),Sheet.LEMON,13)
		Pigment.stroke(self,PackedVector2Array([a+axis*9,b]),Sheet.ORANGE,10)
		Pigment.dot(self,end,8,Sheet.ROSE)
		draw_colored_polygon(PaperParticle.nib(q,axis),Sheet.PEACH)
		Pigment.dot(self,q,4,color)

class PaperParticle:
	static func sample(moment: float, i: int) -> Vector3:
		var a := TAU*i/17.0
		var t := fposmod(moment*0.37+i*0.519,1.0)
		var radius := Vector2(324+71*t,178+63*t)
		var center := Sheet.CENTER+Vector2.from_angle(a)*radius
		return Vector3(center.x,center.y,(5.0+(i%5)*3.0)*sin(t*PI))

	static func nib(q: Vector2, axis: Vector2) -> PackedVector2Array:
		var base := q+axis*10
		return PackedVector2Array([q,base+axis.orthogonal()*7,base-axis.orthogonal()*7])

	static func hills(sheet) -> PackedVector2Array:
		var profile: PackedVector2Array = sheet.wave(0,466,864,21,1.4,float(sheet.decor_seed%5))
		profile.append(Vector2(864,544))
		profile.append(Vector2(0,544))
		return profile

var sheet
var session
var drawing := Drawing.new()
var copper := Copper.new()
var changed := -1
var scene_shown := ""
var party := -1.0
var replay := Replay.new()

func _ready() -> void:
	add_child(drawing)
	add_child(copper)

func bind(value, motion: bool) -> void:
	session = value
	copper.session = value
	copper.motion = motion
	copper.guide_index = -1
	sheet = session.sheet
	scene_shown = ""
	drawing.sheet = sheet
	copper.comic = sheet.code.ends_with("comic")
	drawing.thumbnail = false
	changed = -1
	refresh()

func view(data: Dictionary, tiny: bool = true) -> void:
	session = null
	copper.session = null
	sheet = Folios.page(data.base)
	if data.base=="free":sheet.prepare("free",data.paper,"float")
	drawing.sheet = sheet
	copper.comic = sheet.code.ends_with("comic")
	drawing.thumbnail = tiny
	drawing.marks = data.marks
	drawing.queue_redraw()
	queue_redraw()

func refresh() -> void:
	if session==null:return
	if session.revision!=changed:
		changed = session.revision
		drawing.marks = session.marks
		drawing.queue_redraw()
	if scene_shown!=sheet.scenery:
		scene_shown = sheet.scenery
		queue_redraw()
	copper.refresh()

func demo() -> void:
	copper.replay()

func replay_strokes(start: bool) -> void:
	if start:
		celebrate(false)
		replay.begin(drawing.marks)
	else:
		replay.stop()
	drawing.shown = replay.cursor if replay.playing else -1
	copper.replay_live = replay.live
	copper.queue_redraw()
	drawing.queue_redraw()

func celebrate(active: bool) -> void:
	if replay.playing:replay_strokes(false)
	party = 0.0 if active else -1.0
	copper.celebration = party
	copper.queue_redraw()
	if not active:
		drawing.transform = Transform2D.IDENTITY

func tick(dt: float, motion: bool) -> void:
	if copper.motion!=motion:copper.queue_redraw()
	copper.motion = motion
	copper.tick(dt)
	if replay.playing:
		replay.advance(dt)
		if drawing.shown!=replay.cursor or not replay.playing:
			drawing.shown = replay.cursor if replay.playing else -1
			drawing.queue_redraw()
		copper.replay_live = replay.live
		copper.queue_redraw()
		return
	if party<0.0:return
	party += dt
	copper.celebration = party
	if copper.comic:return
	var t := party*PI*1.5
	var rot := 0.0
	var scale_by := 0.94
	var offset := Vector2.ZERO
	match sheet.dance:
		"sail":
			offset = Vector2(16*sin(t*0.7),7*sin(t*1.3))
			rot = 0.018*cos(t*1.1)
		"sway":
			rot = 0.039*sin(t)
			offset = Vector2(7*cos(t),2.0)
		"float":
			offset = Vector2(8.0*cos(t*0.55),12.0*sin(t))
			scale_by += 0.015*sin(t)
		_:
			offset = Vector2(0,9-22*absf(sin(t)))
			rot = 0.018*sin(t)
	# 以纸张中心做刚体运动，作品所有笔迹和底稿保持对齐。
	var f := minf(1.0,party*5.0)
	if not motion:f = 0.0
	scale_by = lerpf(1.0,scale_by,f)
	var trans := Transform2D(rot*f,Vector2.ZERO).scaled(Vector2.ONE*scale_by)
	trans.origin = Sheet.CENTER+offset*f-trans*Sheet.CENTER
	drawing.transform = trans

func _draw() -> void:
	if sheet==null:return
	var bounds := Rect2(Vector2.ZERO,Sheet.SIZE)
	draw_rect(bounds,sheet.paper_color)
	var seed_value: int = sheet.decor_seed
	var c := Color("#fff3cb")
	match sheet.scenery:
		"pool","deep":
			for i in 15:
				var x := 21+posmod(347*i+seed_value,105)
				var y := 25+posmod(103*i+seed_value,469)
				var point := Vector2(x if i%2==0 else 864-x,y)
				var r := posmod(13*i,16)+6
				draw_circle(point,r,Color("#ffffff88"),false,2.0,true)
				draw_circle(point-Vector2(0.31,0.39)*r,r*0.22,Color("#ffffffbf"),true,-1,true)
			if sheet.scenery=="pool":
				for i in 3:
					draw_polyline(sheet.wave(0,488+i*18,864,6,3,i),Color("#9ce6e86a"),4,true)
		"night":
			for i in 53:
				var x := posmod(i*197+seed_value,820)+22
				var y := posmod(i*83+seed_value,503)+18
				if i%7==0:
					Pigment._shine(self,Vector2(x,y),8,Color("#ffe7a9bf"))
				else:
					draw_circle(Vector2(x,y),i%3+1,Color("#f0e3ffc1"),true,-1,true)
		"field","air","snow":
			var snow: bool = sheet.scenery=="snow"
			# 地平线在纸张下方，留出中央落笔区域。
			var hills := PaperParticle.hills(sheet)
			draw_colored_polygon(hills,Color("#ffffffbd") if snow else Color("#c2e89465") if sheet.scenery=="field" else Color("#fdffff80"))
			for i in 13:
				var x := posmod(i*173+seed_value,817)+23
				var y := posmod(i*51+seed_value,39)+478
				if snow:Pigment._shine(self,Vector2(x,y),6,Color("#a1c4e8"))
				else:draw_circle(Vector2(x,y),4+i%5,Color("#ffffffc7"),true,-1,true)
			if sheet.scenery=="air":
				for p in [Vector2(105,92),Vector2(747,104)]:
					for i in [-1,0,1]:
						draw_circle(p+Vector2(i*33,absi(i)*11),32 if i==0 else 22,Color.WHITE,true,-1,true)
		"picnic":
			for x in range(6,844,64):
				draw_rect(Rect2(x,458,22,86),Color("#fdb29259"))
			for y in [460,514]:
				draw_rect(Rect2(0,y,864,21),Color("#ff9f8c3f"))
		"loom","pearl":
			c = Color("#eba1ba72")
			for path in [sheet.box(18,18,828,508,18)]:
				for p in Session.sample(path,20.0):
					draw_circle(p,2.3,c,true,-1,true)
