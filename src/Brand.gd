## Hand-cut title alphabet. Each part is a closed ink contour on a 100 unit grid.
extends RefCounted
const INK := Color("1b1030")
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

## Chunky sticker lettering: a thick ink base, a warm bevel and a clean face.
static func logo(canvas: CanvasItem, time := 0.0) -> void:
	var lift := sin(time*1.6)*1.5
	for d in [13.0,10.0,7.0,4.0]:
		word(canvas,"BANANA",106,[74,84,76,84,76,84],Vector2(d*.45,d),INK)
		word(canvas,"WARS",141,[145,111,108,111],Vector2(d*.45,d+119),INK)
	word(canvas,"BANANA",106,[74,84,76,84,76,84],Vector2(1.6,3.6),Color("e59a2f"))
	word(canvas,"WARS",141,[145,111,108,111],Vector2(1.6,123.0),Color("d9480f"))
	word(canvas,"BANANA",106,[74,84,76,84,76,84],Vector2(0,lift*.3),CREAM)
	word(canvas,"WARS",141,[145,111,108,111],Vector2(0,119+lift*.4),YELLOW)
