extends RefCounted
## Der Stadtplan: ein Raster aus Zellen. Zelle (i, j) hat ihren Block in der Mitte
## und bringt die Strasse links (-x) und oben (-z) samt Kreuzung mit.
## Die Stadt waechst, indem hier Viertel dazukommen.

const BLOCK := 100.0        # Grundstueck (Kantenlaenge)
const STRASSE := 24.0       # von Grundstueck zu Grundstueck
const GEHWEG := 4.5
const FAHRBAHN := STRASSE - 2.0 * GEHWEG
const RASTER := BLOCK + STRASSE
const GASSE := 5.0          # Hintergasse, laeuft in Z-Richtung durch den Block
const KANTE := 0.15         # Gehweg liegt so viel hoeher als die Strasse

# Viertel: Name -> Zellen (Rect2i in Zellen). Wo sich Rechtecke ueberdecken, gilt das erste.
const VIERTEL := {
	"innenstadt": Rect2i(-1, -1, 3, 3),
	"wohnrand": Rect2i(-2, -2, 5, 5),
}

# Hochbahn: ueber der oberen Strasse dieser Zellenreihe; in dieser Zelle ist der Bahnhof
const BAHN_REIHE := 0
const BAHNHOF := Vector2i(0, 0)


static func viertel(z: Vector2i) -> String:
	for name in VIERTEL:
		if (VIERTEL[name] as Rect2i).has_point(z):
			return name
	return ""


static func gibt(z: Vector2i) -> bool:
	return viertel(z) != ""


static func alle() -> Array[Vector2i]:
	var aus: Array[Vector2i] = []
	for name in VIERTEL:
		var r: Rect2i = VIERTEL[name]
		for i in r.size.x:
			for j in r.size.y:
				var z := r.position + Vector2i(i, j)
				if not z in aus:
					aus.append(z)
	return aus


## Mitte des Grundstuecks einer Zelle
static func mitte(z: Vector2i) -> Vector3:
	return Vector3(z.x * RASTER, 0, z.y * RASTER)


## Aussengrenze der bebauten Flaeche (bis zur Aussenkante der Randstrassen)
static func grenze() -> Rect2:
	var r := Rect2()
	var erst := true
	for z in alle():
		var h := BLOCK * 0.5 + STRASSE
		var q := Rect2(z.x * RASTER - h, z.y * RASTER - h, h * 2.0, h * 2.0)
		r = q if erst else r.merge(q)
		erst = false
	return r
