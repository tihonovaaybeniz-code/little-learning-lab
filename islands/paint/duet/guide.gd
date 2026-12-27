extends "res://paint/duet/icons.gd"
## 最上层只放瞬时手势、按下的光圈和引导。示范路径绝不进入作品卷。
const Ideas = preload("res://paint/duet/ideas.gd")
const Glass = preload("res://paint/duet/glass.gd")
var anchors := []

func _ready() -> void:
	for i in 2:anchors.append(Ideas.anchors(game.world,i))

func _tip(p: Vector2, color: Color, beat: float, show: bool = true) -> void:
	var period := sin(beat*PI)
	var radius := 31+10*period
	draw_arc(p,radius,0,TAU,48,Color(1,1,.98,.73),6,true)
	draw_arc(p,radius,0,TAU,48,Color(color,.85),3,true)
	if show:
		var hand := p+Vector2(12,28-9*period)
		hand.y=minf(hand.y,676)
		glyph("hand",hand,32,WHITE)

func _teach(side: int, t: float) -> void:
	var positions: PackedVector2Array=anchors[side]
	var mid: Vector2=Layout.CENTERS[side]
	var proposal: bool=game.cue=="idea"
	var data: Dictionary=game.current()
	var color: Color=Layout.SWATCH[data.hues[side]]
	var total := positions.size()
	var beat := fposmod(t+side*.26,1.18)/1.18 if game.motion() else .15
	var progress := clampf((t-.13*side)/3.6,0,.99) if game.motion() else .99
	var n := mini(total-1,floori(progress*total))
	var pattern: bool=data.tools[side]==2 or proposal
	if proposal and data.tools[side]!=2:
		draw_arc(Layout.center_of(side,"stamp"),40.5,0,TAU,52,HONEY,4.5,true)
	for j in n+1:
		var marker := mid+positions[j]
		var alpha := .34 if j==n else .19
		if pattern:
			motif(side,marker,28,color,alpha,game.angle_for(side))
		elif data.tools[side]==0 and j>0:
			stroke(mid+positions[j-1],marker,Color(color,alpha),10)
		else:
			blob(marker,12,Color(color,alpha))
	_tip(mid+positions[n],Themes.lacquer(game.world,side),beat)

func _turn(side: int, t: float) -> void:
	var angle := (1.0 if side==0 else -1.0)*(smoothstep(0.0,1.0,fposmod(t,2.05)/1.8)-.5)*PI
	var pt: Vector2=Layout.WHEELS[side]+Vector2.from_angle(angle-PI*.5)*81.0
	_tip(pt,Themes.lacquer(game.world,side),fposmod(t,1.0))

func _pressed(fp: Dictionary) -> void:
	if fp.bad or fp.heard:return
	if fp.kind=="draw":
		var record: Dictionary=game.desk.glass.pending[fp.side]
		if record.is_empty() or game.desk.glass.sealed[fp.side]:return
		var mid: Vector2=Layout.CENTERS[fp.side]
		var hue: Color=Layout.SWATCH[record.hue]
		var r: float=Glass.RADII[fp.side][record.tool]+6.0
		for k in record.copies:
			var pt := mid+Vector2(record.points[-1]).rotated(game.angle_for(fp.side)+TAU*k/record.copies)
			draw_arc(pt,r,0,TAU,36,Color(1,1,.95,.81 if k==0 else .5),3.5,true)
			draw_arc(pt,r+2.6,0,TAU,36,Color(hue,.79 if k==0 else .45),2.6,true)
	elif fp.kind=="turn":
		var p: Vector2=Layout.WHEELS[fp.side]
		var color := Themes.lacquer(game.world,fp.side)
		draw_arc(p,115.0,0,TAU,64,WHITE,5.5,true)
		draw_arc(p,115.0,0,TAU,64,color,3.4,true)
		if Rect2(43,143,1194,524).has_point(fp.pos):_tip(fp.pos,color,.25,false)

func _draw() -> void:
	if game==null or game.joined not in [0.0,1.0]:return
	if not game.fingers.active.is_empty():
		for fp in game.fingers.active.values():_pressed(fp)
		return
	if not game.glint.is_empty():
		var q: Vector2=Layout.TOY+game.glint.p
		var k: float=game.glint.t/.68 if game.motion() else .44
		draw_arc(q,24+k*31,0,TAU,48,Color(1,.96,.75,1.0-k),4.4,true)
		for i in 4:
			var offset := Vector2.from_angle(i*PI*.5+.36+k*.33)*(26+23*k)
			shimmer(q+offset,9.0-6.0*k,Color(1,.97,.8,1-k))
	var t: float=game.cue_age if game.motion() else .42
	match game.cue:
		"pair","idea":
			_teach(0,t)
			_teach(1,t)
		"left":_teach(0,t)
		"right":_teach(1,t)
		"join":
			var p: Vector2=Layout.BUTTONS.join.get_center()
			var shift := sin(t*5.0)*4.5 if game.motion() else 0.0
			draw_arc(p,66+shift,0,TAU,64,Color(1,.91,.48,.82),5.3,true)
			glyph("hand",p+Vector2(28,42+shift),30,WHITE)
		"turn":
			_turn(0,t)
			_turn(1,t)
		"undo0","undo1":
			var side := 0 if game.cue=="undo0" else 1
			_tip(Layout.center_of(side,"undo"),accent,fposmod(t,1.0))
