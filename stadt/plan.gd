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
	"siedlung": Rect2i(-2, 3, 5, 2),
	"villen": Rect2i(-2, -4, 5, 2),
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

# Der Huegel im Norden (Reichenviertel, stadt/villen.gd) liegt spiegelbildlich: gleiche Masse, z mit umgekehrtem Vorzeichen.
# Der Huegel im Sueden (Armenviertel, stadt/siedlung.gd): je Zellenreihe steigt er um STEIGUNG, Querstrassen sind eben.
# Die flache Stadt endet bei HUEGEL_Z, der Huegel liegt zwischen -HUEGEL_X und HUEGEL_X. Hoehe ueberall: hoehe(x, z).
const HUEGEL_Z := 322.0
const HUEGEL_X := 322.0
const HUEGEL_REIHE := 3
const HUEGEL_REIHEN := 2
const STEIGUNG := 15.0
const RANDSTREIFEN := 6.0     # so breit gleicht sich ein Grundstueck seitlich an die steigende Strasse an
# Querschnitt eines Grundstuecks von Norden (unten) nach Sueden (oben): [z ab Mitte, Hoehe]
const PROFILE := [
	[[-50.0, 0.0], [-24.0, 0.0], [-14.0, 5.0], [8.0, 5.0], [18.0, 10.0], [34.0, 10.0], [44.0, 15.0], [50.0, 15.0]],     # drei Stufen
	[[-50.0, 0.0], [-46.0, 0.0], [-32.0, 7.0], [34.0, 7.0], [48.0, 15.0], [50.0, 15.0]],     # ein grosser Platz
]
const STUFIG := [Vector2i(-2, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(-1, 4), Vector2i(2, 4)]     # die anderen: ein Platz

# Norden: [Meter vom unteren Rand her ab Mitte (also -z), Hoehe]
const PROFILE_NORD := [
	[[-50.0, 0.0], [-47.0, 0.0], [-36.0, 7.5], [34.0, 7.5], [46.0, 15.0], [50.0, 15.0]],     # ein grosser Platz
	[[-50.0, 0.0], [-46.0, 0.0], [-38.0, 5.0], [-6.0, 5.0], [4.0, 11.0], [40.0, 11.0], [46.0, 15.0], [50.0, 15.0]],     # Garten unten, Haus oben
]
const ZWEI_STUFEN := [Vector2i(-1, -4), Vector2i(2, -4), Vector2i(1, -3), Vector2i(0, -4)]

# Mein Bunker (kern/bunker.gd) unter einer Garage der Zelle (-2, 3). Ort = Mitte des Garagenbodens, Tor nach -z.
const BUNKER := Vector3(-224.9, 0.15, 344.6)
const BUNKER_TIEF := 17.6                      # so weit liegt der Bunkerboden unter dem Garagenboden
const SCHACHT := Vector2(3.13, 2.55)           # halbe Breite und Tiefe des Aufzugschachts
const HALLE := Rect2(-16.0, -36.0, 32.0, 44.0) # Bunkerhalle ab BUNKER, in x und z
const HALLE_HOCH := 7.0

# Hochbahn: ueber der oberen Strasse dieser Zellenreihe; in dieser Zelle ist der Bahnhof
const BAHN_REIHE := 0
const BAHNHOF := Vector2i(0, 0)


# ---------------------------------------------------------------- Strassennetz (kern/verkehr.gd)
# Kreuzung (i, j) liegt an der Ecke oben links von Zelle (i, j).

static func kreuzung(k: Vector2i) -> Vector3:
	var z := (k.y - 0.5) * RASTER
	var x := (k.x - 0.5) * RASTER
	return Vector3(x, hang(x, z), z)


## Kreuzung, die p am naechsten liegt
static func kreuzung_bei(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / RASTER + 0.5), roundi(p.z / RASTER + 0.5))


## Fuehrt von Kreuzung k eine Strasse in Richtung r (0 = +z, 1 = +x, 2 = -z, 3 = -x) zur naechsten?
static func strasse(k: Vector2i, r: int) -> bool:
	match r:
		2: return strasse(k + Vector2i(0, -1), 0)
		3: return strasse(k + Vector2i(-1, 0), 1)
		0: return gibt(k) and viertel(k) != "altstadt" or viertel(k + Vector2i(-1, 0)) in ["siedlung", "villen"]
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
static func boden(x: float, z := 0.0, y := 0.0) -> float:
	if im_schacht(x, z) or y < -7.0 and im_bunker(x, z):
		return BUNKER.y - BUNKER_TIEF - 0.4
	if im_nassen(x):
		return GRUND
	if absf(z) <= HUEGEL_Z:
		return 0.0
	return hoehe(x, z) - (0.3 if z > 0.0 else 2.2)      # im Norden gibt es tiefe Schwimmbecken


static func im_schacht(x: float, z: float) -> bool:
	return absf(x - BUNKER.x) < SCHACHT.x and absf(z - BUNKER.z) < SCHACHT.y


static func im_bunker(x: float, z: float) -> bool:
	return HALLE.has_point(Vector2(x - BUNKER.x, z - BUNKER.z))


## Rechteck [x0, x1, z0, z1] ohne den Schacht: vier Stuecke, oder das Ganze, wenn er nicht darin liegt
static func ohne_schacht(x0: float, x1: float, z0: float, z1: float) -> Array:
	var a := Vector2(BUNKER.x, BUNKER.z) - SCHACHT
	var b := Vector2(BUNKER.x, BUNKER.z) + SCHACHT
	if a.x < x0 or b.x > x1 or a.y < z0 or b.y > z1:
		return [[x0, x1, z0, z1]]
	return [[x0, a.x, z0, z1], [b.x, x1, z0, z1], [a.x, b.x, z0, a.y], [a.x, b.x, b.y, z1]]


## So hoch liegen die Strassen am Huegel (ausserhalb: der gruene Hang).
static func hang(x: float, z: float) -> float:
	var ruecken := 13.0 if z > 0.0 else 34.0          # im Norden ist der Berg dahinter hoch
	z = absf(z)
	if z <= HUEGEL_Z:
		return 0.0
	var r := (z - HUEGEL_Z) / RASTER
	var h := STEIGUNG * HUEGEL_REIHEN
	if r < HUEGEL_REIHEN:
		h = STEIGUNG * (floorf(r) + minf(fmod(r, 1.0) * RASTER / BLOCK, 1.0))
	else:
		# hinter der Siedlung: bewaldeter Ruecken, dann wieder hinunter
		var d := (r - HUEGEL_REIHEN) * RASTER
		h += ruecken * smoothstep(0.0, 90.0, d) - (h + ruecken) * smoothstep(170.0, 420.0, d)
	var weg := absf(x) - HUEGEL_X
	if weg > 0.0:
		# am Fluss faellt er steil ab, im Westen laeuft er sanft aus
		h *= clampf(1.0 - weg / 7.0, 0.0, 1.0) if x > 0.0 else 1.0 - smoothstep(0.0, 120.0, weg)
	return h


## Boden an dieser Stelle, mit Gehwegen und Gelaendestufen (0 in der flachen Stadt).
static func hoehe(x: float, z: float) -> float:
	var h := hang(x, z)
	var c := Vector2i(roundi(x / RASTER), roundi(z / RASTER))
	if stufe(c) < 0 or viertel(c) == "":
		return h
	var lx := absf(x - c.x * RASTER)
	var lz := z - c.y * RASTER
	var half := BLOCK * 0.5
	if lx > half + GEHWEG or absf(lz) > half + GEHWEG:
		return h
	if lx > half or absf(lz) > half:
		return h + KANTE
	return KANTE + STEIGUNG * stufe(c) + gelaende(c, lx, lz)


## Wievielte Reihe am Huegel (0 = unterste, im Sueden wie im Norden), unter 0 = flache Stadt
static func stufe(c: Vector2i) -> int:
	return absi(c.y) - HUEGEL_REIHE


static func profil(c: Vector2i) -> Array:
	return PROFILE_NORD[1 if c in ZWEI_STUFEN else 0] if c.y < 0 else PROFILE[0 if c in STUFIG else 1]


## Hoehe im Grundstueck c ueber seiner Unterkante. lx = Abstand von der Mitte, lz ab Mitte
static func gelaende(c: Vector2i, lx: float, lz: float) -> float:
	var p := profil(c)
	if c.y < 0:
		lz = -lz
	var h: float = p[-1][1]
	for i in p.size() - 1:
		if lz <= p[i + 1][0]:
			h = lerpf(p[i][1], p[i + 1][1], clampf((lz - p[i][0]) / (p[i + 1][0] - p[i][0]), 0.0, 1.0))
			break
	var e := BLOCK * 0.5 - absf(lx)
	return h if e >= RANDSTREIFEN else lerpf(STEIGUNG * (lz / BLOCK + 0.5), h, e / RANDSTREIFEN)


## Gehoert (x, z) zur Stadt (nicht zum Rand daneben)?
static func drin(x: float, z: float) -> bool:
	return absf(z) <= HUEGEL_Z or absf(x) <= HUEGEL_X

## Mitte des Grundstuecks einer Zelle
static func mitte(z: Vector2i) -> Vector3:
	return Vector3(z.x * RASTER, 0, z.y * RASTER)


## Aussengrenze der flachen Stadt (bis zur Aussenkante der Randstrassen), mit_huegel: das Rechteck um alles
static func grenze(mit_huegel := false) -> Rect2:
	var r := Rect2()
	var erst := true
	for z in alle():
		if stufe(z) >= 0 and not mit_huegel:
			continue
		var h := BLOCK * 0.5 + STRASSE
		var q := Rect2(z.x * RASTER - h, z.y * RASTER - h, h * 2.0, h * 2.0)
		r = q if erst else r.merge(q)
		erst = false
	return r
