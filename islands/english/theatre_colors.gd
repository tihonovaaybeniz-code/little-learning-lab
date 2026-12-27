extends "res://english/props.gd"
## 剧场借用小镇的软陶造型，只给指定布片、花瓣和翅膀换色。
## 在细分网格前换原料色，保留纽扣、细节和立体明暗；几种配色各只生成一次。
const MATERIALS:={
	"hat":{0xE3A045:-0.17,GOLD:0.0,0xFFDA6D:0.05,0xDE6659:-0.22,RED:-0.11,0xBF7441:-0.32},
	"coat":{0xE14E44:-0.14,RED:0.0,0xDC4941:-0.18,0xB53F3B:-0.37},
	"flower":{0xFD7291:0.0},
	"bird":{0x3389CD:0.0,BLUE:-0.28},
	"yoyo":{0xC93E47:-0.16,0x704F85:-0.26,RED:0.0,GOLD:0.13,TEAL:-0.08},
	"ball":{MILK:0.18,0xF05248:-0.09,GOLD:0.0,SEA:-0.11,RED:0.0,TEAL:-0.17}
}
static var colored:={}
var tint:Color
var parts:Dictionary

func _rgb(hex:int,opacity:float=1.0) -> Color:
	if not parts.has(hex):return super._rgb(hex,opacity)
	var shade:float=parts[hex]
	return Color(tint.darkened(-shade) if shade<0 else tint.lightened(shade),opacity)

func render(stage,prop:String,color:String,p:Vector2,size:float) -> void:
	if not MATERIALS.has(prop) or not stage.PALETTE.has(color):
		stage.thing(prop,p,size)
		return
	var spec:=prop+"_"+color
	if not colored.has(spec):
		parts=MATERIALS[prop]
		tint=Color(stage.PALETTE[color])
		_compose(prop)
		colored[spec]=_bake()
		_verts.clear()
		_colors.clear()
		_tris.clear()
	var transform:=Transform2D(0.0,Vector2.ONE*size*0.01,0.0,p)
	stage.draw_mesh(colored[spec],null,transform)
