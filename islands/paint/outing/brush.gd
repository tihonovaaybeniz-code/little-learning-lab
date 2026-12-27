extends RefCounted
## 落笔种类也写入作品文件。修改工具顺序时需保留旧值。
const PEN := 0
const RAINBOW := 1
const BAND := 2
const ERASER := 3
const STAMP := 4
const WIDTHS := [5.0,10.5,19.0]
const STAMP_WIDTHS := [15.0,24.0,34.0]
const COPIES := [1,2,8]

static func stroke(kind: int, color: Color, motif: int = 0, copies: int = 1) -> Dictionary:
	return {"kind":kind,"color":color,"motif":motif,"copies":copies,"path":PackedVector4Array()}
