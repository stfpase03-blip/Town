extends RefCounted
## Scheibe und Ring in EINEM Bild: so werden alle Knoepfe in einem Rutsch gezeichnet.

static var _bild: ImageTexture


static func bild() -> ImageTexture:
	if _bild != null:
		return _bild
	var img := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5).length()
			img.set_pixel(x, y, Color(1, 1, 1, clampf(63.0 - d, 0.0, 1.0)))
			img.set_pixel(128 + x, y, Color(1, 1, 1, clampf(minf(63.0 - d, d - 59.0), 0.0, 1.0)))
	_bild = ImageTexture.create_from_image(img)
	return _bild


static func scheibe(c: CanvasItem, p: Vector2, r: float, farbe: Color) -> void:
	c.draw_texture_rect_region(bild(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(0, 0, 128, 128), farbe)


static func ring(c: CanvasItem, p: Vector2, r: float, farbe: Color) -> void:
	c.draw_texture_rect_region(bild(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(128, 0, 128, 128), farbe)
