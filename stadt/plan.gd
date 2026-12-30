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
	"fluss": Rect2i(3, -2, 1, 5),
	"altstadt": Rect2i(-4, -2, 2, 5),
	"hafen": Rect2i(4, -2, 1, 5),
	"kai": Rect2i(5, -2, 1, 5),
}

# Der Fluss laeuft in Z-Richtung durch diese Spalte (stadt/fluss.gd). x-Werte ab Mitte der Zelle:
# oberes Ufer | Ufermauer MAUER_W | unterer Kai | KAI_W | Wasser | Ufermauer WASSER_O | Speicher
const FLUSS_SPALTE := 3
const MAUER_W := -42.0
const KAI_W := -34.0
const WASSER_O := 18.0
const KAI_Y := -3.4         # unterer Kai
const WASSER_Y := -4.6      # Wasserspiegel
const GRUND := -5.9         # Flussbett (man kann hindurchwaten)
# Das Meer: ab dieser Kante (x ab Mitte der Spalte) nach Osten nur noch Wasser, so hoch und tief wie der Fluss
const MEER_SPALTE := 5
const KAIKANTE := -16.0
# Bruecken: Zellenreihe, deren obere Strasse ueber den Fluss geht -> Bauart (stadt/bruecke.gd)
const BRUECKEN := {-1: "haenge", 0: "bogen", 2: "stein"}

# Hochbahn: ueber der oberen Strasse dieser Zellenreihe; in dieser Zelle ist der Bahnhof
const BAHN_REIHE := 0
const BAHNHOF := Vector2i(0, 0)


# ---------------------------------------------------------------- Strassennetz (kern/verkehr.gd)
# Kreuzung (i, j) liegt an der Ecke oben links von Zelle (i, j).

static func kreuzung(k: Vector2i) -> Vector3:
	return Vector3((k.x - 0.5) * RASTER, 0, (k.y - 0.5) * RASTER)


## Kreuzung, die p am naechsten liegt
static func kreuzung_bei(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / RASTER + 0.5), roundi(p.z / RASTER + 0.5))


## Fuehrt von Kreuzung k eine Strasse in Richtung r (0 = +z, 1 = +x, 2 = -z, 3 = -x) zur naechsten?
static func strasse(k: Vector2i, r: int) -> bool:
	match r:
		2: return strasse(k + Vector2i(0, -1), 0)
		3: return strasse(k + Vector2i(-1, 0), 1)
		0: return gibt(k) and viertel(k) != "altstadt"
	var v := viertel(k)
	if v == "":
		v = viertel(k + Vector2i(0, -1))       # unterste Strasse der Stadt
	if v == "fluss":
		return BRUECKEN.has(k.y)
	return v != "" and v != "altstadt" and v != "kai"


## Kreuzungen rund um die Innenstadt haben Ampeln, die anderen Stoppschilder.
static func hat_ampel(k: Vector2i) -> bool:
	var r: Rect2i = VIERTEL["innenstadt"]
	return k.x >= r.position.x and k.x <= r.end.x and k.y >= r.position.y and k.y <= r.end.y


static func viertel(z: Vector2i) -> String:
	for name in VIERTEL:
		if (VIERTEL[name] as Rect2i).has_point(z):
			return name
	return ""


static func gibt(z: Vector2i) -> bool:
	return viertel(z) != ""


static var _alle: Array[Vector2i] = []


static func alle() -> Array[Vector2i]:
	if not _alle.is_empty():
		return _alle
	var aus: Array[Vector2i] = []
	for name in VIERTEL:
		var r: Rect2i = VIERTEL[name]
		for i in r.size.x:
			for j in r.size.y:
				var z := r.position + Vector2i(i, j)
				if not z in aus:
					aus.append(z)
	_alle = aus
	return aus


static func fluss_x() -> float:
	return FLUSS_SPALTE * RASTER


## Liegt x im tiefen Teil (zwischen den Ufermauern)? rand = so viel darueber hinaus
static func im_fluss(x: float, rand := 0.0) -> bool:
	return x > fluss_x() + MAUER_W - rand and x < fluss_x() + WASSER_O + rand


static func meer_x() -> float:
	return MEER_SPALTE * RASTER + KAIKANTE


## Liegt x im Fluss oder im Meer? rand = so viel darueber hinaus
static func im_nassen(x: float, rand := 0.0) -> bool:
	return im_fluss(x, rand) or x > meer_x() - rand


## Trockene Stuecke zwischen x0 und x1 (fuer Boden, Sperren ...)
static func land(x0: float, x1: float) -> Array:
	var aus := []
	for t in [[x0, minf(x1, fluss_x() + MAUER_W)], [maxf(x0, fluss_x() + WASSER_O), minf(x1, meer_x())]]:
		if t[1] > t[0]:
			aus.append(t)
	return aus


## Tiefster Boden an dieser Stelle (darunter geht nichts)
static func boden(x: float) -> float:
	return GRUND if im_nassen(x) else 0.0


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
