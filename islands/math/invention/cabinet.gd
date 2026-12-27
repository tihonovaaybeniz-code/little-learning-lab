extends "res://math/invention/clay.gd"
## 木质底座、可插拔轴套、铜管和花盆在换图纸时一次装配。水滴沿真实铜管的折线前进。
const TUBES:=0xc87036
const TILES:=[0xbbe8d5,0xc0e5ef,0xe9d9ed,0xcbe3c3,0xc1e4dc]
const TRIM:=[0x368775,0x337b95,0x805d88,0x5c8147,0x277567]

func make(run:Work,ui:Layout) -> void:
	reset()
	_frame(run,ui)
	for i in ui.centers.size():_socket(run,ui,i)
	for k in run.card.gates.size():
		_tube(ui,k)
		_pot(ui,k)

func _frame(run:Work,ui:Layout) -> void:
	var theme:=run.card.index/6
	var base:int=TILES[theme]
	var trim:int=TRIM[theme]
	begin(Layout.surface(Layout.CENTER),Layout.frame())
	soft(v(0,-164,-68),480,72,.39)
	box(v(0,-8,-60),471,213,13,WALNUT)
	box(v(0,-4,-56),471,213,13,MAPLE)
	box(v(0,0,-52),469,211,12,BUTTER)
	box(v(0,0,-49),457,201,11,trim)
	box(v(0,0,-44),450,194,9,mix_color(base,MILK,.23))
	# 把候选传动方向压成浅槽，留给大齿轮、小齿轮自己决定能否接上。
	for a in ui.centers.size():
		for b in a:
			var d:float=run.card.distance[a][b]
			if d<95 or d>193 or absf(d-roundf(d/24.0)*24.0)>.02:continue
			var first:Vector2=(run.card.points[a]-ui.origin)*ui.scale
			var second:Vector2=(run.card.points[b]-ui.origin)*ui.scale
			var ok:=false
			for one in range(1,int(ui.limits[a])+1):
				for two in range(1,int(ui.limits[b])+1):
					if a<run.card.fixed.size() and one!=run.card.fixed[a]:continue
					if b<run.card.fixed.size() and two!=run.card.fixed[b]:continue
					if absf(d-Train.RADII[one]-Train.RADII[two])<.02:ok=true
			if not ok:continue
			var p:=v(first.x,-first.y,-34.6)
			var q:=v(second.x,-second.y,-34.6)
			rod(p,q,3.6,mix_color(trim,base,.55))
			var n:=maxi(3,roundi(p.distance_to(q)/21))
			for j in range(1,n):coin(p.lerp(q,float(j)/n)+v(0,0,3.5),2.49,1.03,MILK)
	for side in [-1,1]:
		for end_y in [-1,1]:
			stud(v(side*405,end_y*161,-33),8.5)
			# 不设可误触的仿按钮，只把两枝叶纹嵌在边缘。
			if side==-1:
				for i in 3:
					leaf(v(-413+12*i,end_y*(120+i*6),-34),11+i,side*(.4+i*.46),mix_color(base,trim,.4))
	end()

func _socket(run:Work,ui:Layout,i:int) -> void:
	var fixed:=i<run.card.fixed.size()
	var inner:=minf(34.0,ui.axis_spacing[i]*.275)
	if not fixed:
		# 空窝的金属芯小于周围轮齿的安全间隙，外圈只是随板面压出的浅浮雕。
		for j in ui.centers.size():
			if i==j:continue
			if j<run.card.fixed.size():inner=minf(inner,ui.axis_spacing[i]-(Train.RADII[run.card.fixed[j]]+Train.ADDENDUM)*ui.scale-2)
	begin(ui.axle(i),Layout.frame())
	coin(v(0,-2.4,-31.8),inner+4.0,3.13,0x629e8e)
	coin(v(0,0,-29.2),inner+3,3.44,MILK)
	coin(v(0,0,-27.6),inner-1,3.32,0x427a76)
	coin(v(0,-1.4,-25.1),inner-4.3,2.62,0x6fa498)
	var core:=minf(13.5,inner*.58)
	coin(v(0,0,-21),core,6.6,WALNUT)
	coin(v(0,0,-16.0),core*.91,5.12,MAPLE)
	coin(v(0,0,-11.7),core*.82,3,BUTTER)
	coin(v(0,0,-9.4),core*.55,1.95,MILK)
	end()

static func pipe_depth(p:Vector2) -> float:
	return (Layout.CENTER.y-p.y)*tan(Layout.TILT)-23.0

static func world_pipe(p:Vector2) -> Vector3:
	return Layout.surface(p,pipe_depth(p))

func _tube(ui:Layout,k:int) -> void:
	var points:PackedVector2Array=ui.pipes[k]
	var s:=ui.plant_scale()
	var diameter:=8+s*2.3
	for j in range(1,points.size()):
		var start:=world_pipe(points[j-1])
		var finish:=world_pipe(points[j])
		rod(start,finish,diameter,TUBES,true)
		rod(start+VIEW*4,finish+VIEW*4,diameter*.83,0xf9ab48,true)
		rod(start+VIEW*9,finish+VIEW*9,diameter*.31,0x87dbe1,true)
		if j==1:
			var ray:=(finish-start).normalized()
			for t in [.75,.91]:
				var joint:=start.lerp(finish,t)
				rod(joint-ray*6,joint+ray*6,diameter*1.28,METAL)
				rod(joint-ray*3.1,joint+ray*3.1,diameter*1.31,BUTTER)
	var p:=ui.spout(k)
	var center:=world_pipe(p)
	begin(center,FACE,s)
	disk(v(0,6),12.5,11,12.5,METAL)
	cone(v(0,5,1),19,9,17,BUTTER)
	egg(v(0,-1,1),20,4.9,15,0xbf6836)
	egg(v(0,-2.4,1),16.7,3.5,13,0x226871)
	droplet(v(0,-6,13),5.1,AQUA)
	end()

func _pot(ui:Layout,k:int) -> void:
	var p:=ui.bed(k)
	var factor:=ui.plant_scale()
	var large:=ui.card.gates.size()==1
	var w:=83.0 if large else 127.0
	var height:=136.0 if large else 123.0
	var terra:=0xe87a58 if k==0 else 0xb96894
	begin(Layout.surface(p,-99),FACE,factor)
	box(v(0,-19),w+5,height,12,0xa15f45)
	box(v(0,-14,2),w+5,height,12,BUTTER)
	box(v(0,-14,7),w+1.6,height-4,11,MILK)
	box(v(0,-14,11),w-3.2,height-9,9,0xd7f4e7)
	soft(v(2,-130,24),w,20,.47)
	for side in [-1,1]:
		var x:float=(w-16)*side
		leaf(v(x,-62,21),11.3,-side*.58,0x96c995)
		bead(v(x,-23,22),4.0,0xfff4c1)
	end()
	begin(Layout.surface(p,-2),FACE,factor)
	# 陶盆分成湿土、上沿、盆肚与小托盘，正中凹槽容纳 1 至 4 滴计数水珠。
	box(v(0,-135,-3),57,7.1,30,0xb76339)
	box(v(0,-132,0),58,6.2,31,BUTTER)
	box(v(0,-105,0),53,29,28,mix_color(terra,WALNUT,.20))
	box(v(0,-104,2),51.5,28,28,terra)
	egg(v(0,-81,2),60,15.0,27,0xa04d3a)
	egg(v(0,-78,4),61,13.6,28,0xf69867)
	egg(v(0,-72,4),54,9.7,22,WALNUT)
	for j in 6:
		var angle:float=TAU*j/6.0
		egg(v(cos(angle)*42,-71+sin(angle)*4,17),4.3,2.63,4.9,0xa46547)
	box(v(0,-109,28.5),44,14.3,3.6,0xa64f3c)
	box(v(0,-108,30.5),43.3,13.1,2.9,MILK)
	end()
