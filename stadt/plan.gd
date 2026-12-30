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
# Bruecken: Zellenreihe, deren obere Strasse ueber den Fluss geht -> Bauart (stadt/bruecke.gd)
const BRUECKEN := {-1: "haenge", 0: "bogen", 2: "stein"}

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


static func fluss_x() -> float:
	return FLUSS_SPALTE * RASTER


## Liegt x im tiefen Teil (zwischen den Ufermauern)? rand = so viel darueber hinaus
static func im_fluss(x: float, rand := 0.0) -> bool:
	return x > fluss_x() + MAUER_W - rand and x < fluss_x() + WASSER_O + rand


## Tiefster Boden an dieser Stelle (darunter geht nichts)
static func boden(x: float) -> float:
	return GRUND if im_fluss(x) else 0.0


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
