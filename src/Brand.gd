## Hand-cut title alphabet. Each part is a closed ink contour on a 100 unit grid.
extends RefCounted
const INK := Color("15130e")
const CREAM := Color("fff2ce")
const YELLOW := Color("ffc521")
const GLYPHS := {
	"B":[[0,0,75,0,99,11,99,41,84,49,100,57,100,88,78,100,0,100],
		[36,16,62,16,62,40,36,40],[36,57,63,57,63,84,36,84]],
	"A":[[0,100,20,0,81,0,100,100,65,100,62,82,37,82,34,100],
		[41,64,49,19,52,19,59,64]],
	"N":[[0,0,33,0,67,52,67,0,100,0,100,100,69,100,33,48,33,100,0,100]],
	"W":[[0,0,25,0,31,63,43,0,61,0,70,63,77,0,100,0,88,100,57,100,51,61,43,100,13,100]],
	"R":[[0,0,77,0,98,12,98,51,79,60,100,100,62,100,44,66,36,66,36,100,0,100],
		[36,17,62,17,62,46,36,46]],
	"S":[[20,0,81,0,100,10,100,33,64,33,64,17,36,17,36,34,100,56,100,89,81,100,18,100,0,89,0,67,36,67,36,83,64,83,64,67,0,44,0,11]]
}

static func word(c: CanvasItem, text: String, height: float, widths: Array, at: Vector2, color: Color) -> void:
	var x := at.x
	for i in text.length():
		var contours: Array = GLYPHS[text[i]]
		var size := Vector2(widths[i],height)*.01
		for n in contours.size():
			var contour: Array=contours[n]
			var polygon := PackedVector2Array()
			for j in range(0,contour.size(),2):
				polygon.append(Vector2(x,at.y)+Vector2(contour[j],contour[j+1])*size)
			c.draw_colored_polygon(polygon,color if n==0 else INK)
		x+=widths[i]+6.0

static func logo(canvas: CanvasItem) -> void:
	for d in [9,0]:
		word(canvas,"BANANA",106,[74,84,76,84,76,84],Vector2(d*.48,d),INK if d else CREAM)
		word(canvas,"WARS",141,[145,111,108,111],Vector2(d*.48,d+113),INK if d else YELLOW)
	# Registration cuts, scratches and chips in the painted type.
	var rng := RandomNumberGenerator.new()
	rng.seed=433
	for i in 1230:
		var x := rng.randf_range(0,505)
		var y := rng.randf_range(0,254)
		var w := 1.0+rng.randf()**5 * 3.7
		canvas.draw_rect(Rect2(x,y,w,1+rng.randf()*1.25),Color(INK,rng.randf_range(.21,.77)))
	for i in 46:
		var at := Vector2(rng.randf_range(0,471),rng.randf_range(0,254))
		canvas.draw_line(at,at+Vector2(rng.randf_range(2,32),rng.randf_range(-1.5,1.6)),Color(INK,.58),rng.randf_range(0.65,1.42))
	for i in [42,185]:
		canvas.draw_rect(Rect2(0,i,505,2.45),Color(INK,.7))

static func swipe(c: CanvasItem, rect: Rect2, color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=101
	c.draw_rect(rect.grow_individual(-9,0,-24,0),color)
	for i in 14:
		var h := rect.size.y/14.0
		var x := rng.randf_range(0.0,10.0)
		c.draw_rect(Rect2(rect.position+Vector2(x,i*h),Vector2(rect.size.x-rng.randf_range(2,42)-x,h+.3)),color)
	for i in 48:
		c.draw_rect(Rect2(rect.end.x-rng.randf_range(11,71),rect.position.y+rng.randf_range(0,rect.size.y),rng.randf_range(1,38),rng.randf_range(.5,2.9)),color)
