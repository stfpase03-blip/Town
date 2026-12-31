extends RefCounted
## Das gemeinsame Material (einmal erzeugt, ueberall benutzt).

static var welt: ShaderMaterial

# Reihenfolge wie im Aufzaehler von netz.gd ("" = glatt)
const SCHICHTEN := ["", "putz", "ziegel", "bretter", "dach", "blech", "pflaster", "", "", "asphalt", "steine", "gras", "", "fels"]


static func _stapel(namen: Array) -> Texture2DArray:
	var bilder: Array[Image] = []
	for name in namen:
		var im: Image
		if name == "":
			im = Image.create(512, 512, false, Image.FORMAT_RGB8)
			im.fill(Color(0.5, 0.5, 0.5))
		else:
			var t: Texture2D = load("res://texturen/%s.jpg" % name)
			im = t.get_image()
			if im.is_compressed():
				im.decompress()
			im.clear_mipmaps()
			if im.get_width() != 512 or im.get_height() != 512:
				im.resize(512, 512)
			im.convert(Image.FORMAT_RGB8)
		im.generate_mipmaps()
		bilder.append(im)
	var a := Texture2DArray.new()
	a.create_from_images(bilder)
	return a


static func laden() -> void:
	if welt:
		return
	welt = ShaderMaterial.new()
	welt.shader = load("res://shader/welt.gdshader")
	welt.set_shader_parameter("tex", _stapel(SCHICHTEN))
