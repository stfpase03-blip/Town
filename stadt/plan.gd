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
	# die Huegel gehen ueber den Fluss bis ans Meer (ein "2" am Ende: gleiches Viertel, zweites Rechteck)
	"villen2": Rect2i(4, -4, 1, 2),
	"siedlung2": Rect2i(4, 3, 1, 2),
	"schlucht": Rect2i(3, -4, 1, 2),
	"schlucht2": Rect2i(3, 3, 1, 2),
	"strand": Rect2i(5, -4, 1, 2),
	"schrott": Rect2i(5, 3, 1, 2),
	"koloss": Rect2i(-4, 3, 2, 2),
	# Reichenviertel neben der Altstadt: unten der grosse Garten in Stufen, oben zwei Anwesen
	"kaskade": Rect2i(-4, -3, 2, 1),
	"villen_2": Rect2i(-4, -4, 2, 1),
	# die Insel: rundherum Strand (stadt/kueste.gd), nur im Osten liegen Hafen und Straende von selbst am Meer
	"kueste": Rect2i(-5, -5, 11, 1),
	"kueste2": Rect2i(-5, 5, 11, 1),
	"kueste_2": Rect2i(-5, -4, 1, 9),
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
const BRUECKEN := {-1: "haenge", 0: "bogen", 2: "stein", -3: "weiss", 4: "alt"}     # -3 und 4: hoch ueber der Schlucht (stadt/schlucht.gd)

# Der Huegel im Norden (Reichenviertel, stadt/villen.gd) liegt spiegelbildlich: gleiche Masse, z mit umgekehrtem Vorzeichen.
# Der Huegel im Sueden (Armenviertel, stadt/siedlung.gd): je Zellenreihe steigt er um STEIGUNG, Querstrassen sind eben.
# Die flache Stadt endet bei HUEGEL_Z, der Huegel liegt zwischen -HUEGEL_X und HUEGEL_X. Hoehe ueberall: hoehe(x, z).
const HUEGEL_Z := 322.0
const HUEGEL_X := 322.0
# Im Osten schneidet der Fluss eine Schlucht hinein (stadt/schlucht.gd), am Meer faellt der Huegel als Klippe
# zur Strandpromenade und zum Strand ab (stadt/strand.gd, schrottstrand.gd). x-Werte in der Welt:
const SCHLUCHT_W := 322.0     # Kante oben, West
const SCHLUCHT_O := 397.0     # Kante oben, Ost
const KLIPPE := 571.0         # Kante oben am Meer
const KLIPPE_FUSS := 588.0    # hier faengt die Promenade an (y = 0)
const SAND := 604.0           # ab hier faellt der Strand ins Meer
const SAND_ENDE := 656.0
const HUEGEL_OST := 790.0     # so weit kommt man vor den Huegeln hinaus (Seebruecke)
const HUEGEL_REIHE := 3
# Kueste im Westen, Norden und Sueden: d = Meter ab der Stadtkante nach draussen
const KUESTE_X := -570.0      # Stadtkante im Westen
const KUESTE_Z := 570.0       # Stadtkante im Norden (-) und Sueden (+)
const HANG_ENDE := 54.5       # bis hier geht es hinunter, dann ein ebener Weg
const SAND_AB := 60.0         # ab hier faellt der Strand ins Meer
const WASSERLINIE := 99.0     # ungefaehr hier faengt das Wasser an
const BOJEN := 156.0          # so weit kann man hinauswaten
const HUEGEL_REIHEN := 2
const STEIGUNG := 15.0
const RANDSTREIFEN := 6.0     # so breit gleicht sich ein Grundstueck seitlich an die steigende Strasse an
# Querschnitt eines Grundstuecks von Norden (unten) nach Sueden (oben): [z ab Mitte, Hoehe]
const PROFILE := [
	[[-50.0, 0.0], [-24.0, 0.0], [-14.0, 5.0], [8.0, 5.0], [18.0, 10.0], [34.0, 10.0], [44.0, 15.0], [50.0, 15.0]],     # drei Stufen
	[[-50.0, 0.0], [-46.0, 0.0], [-32.0, 7.0], [34.0, 7.0], [48.0, 15.0], [50.0, 15.0]],     # ein grosser Platz
]
const STUFIG := [Vector2i(-2, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(-1, 4), Vector2i(2, 4), Vector2i(4, 3)]     # die anderen: ein Platz

# Der Koloss (stadt/koloss.gd): riesiger Blockbau neben der Altstadt, vier Zellen, ein Stueck.
# u, v = Meter ab KOLOSS. Unten im Norden der Grenzstreifen mit der Mauer (y = 0), dahinter eine ebene Platte in Hoehe PLATTE.
const KOLOSS := Vector2(-446.0, 446.0)
const KOLOSS_HALB := 124.0
const PLATTE := 15.0          # so hoch wie die Querstrasse beim Osttor
const PLATTE_V := -88.0       # vordere Kante der Platte
const FREITREPPE := Rect2(0.0, -102.0, 24.0, 28.0)      # u, v, Breite, Laenge
const KOLOSS_SUED := 118.0    # hier steht die Stuetzwand zum Berg

# Norden: [Meter vom unteren Rand her ab Mitte (also -z), Hoehe]
const PROFILE_NORD := [
	[[-50.0, 0.0], [-47.0, 0.0], [-36.0, 7.5], [34.0, 7.5], [46.0, 15.0], [50.0, 15.0]],     # ein grosser Platz
	[[-50.0, 0.0], [-46.0, 0.0], [-38.0, 5.0], [-6.0, 5.0], [4.0, 11.0], [40.0, 11.0], [46.0, 15.0], [50.0, 15.0]],     # Garten unten, Haus oben
]
# Die Kaskade (stadt/kaskade.gd): von der Altstadt in drei Ebenen hinauf zum Casino, ein Stueck ueber zwei Zellen.
# u = x ab KASKADE_X, v = Meter von der Stadtmauer nach Norden.
const KASKADE_X := -446.0
const K_B := 7.65             # mittlere Ebene (v 26 .. 62)
const K_C := 15.15            # obere Ebene (v 62 .. 100), so hoch wie der Gehweg dahinter
const K_ACHSE := 12.0         # u: Freitreppe mit dem Wasser, Tor der Altstadt, Strasse oben
const K_TREPPE := 14.0        # halbe Breite
const ZWEI_STUFEN := [Vector2i(-4, -4), Vector2i(-3, -4), Vector2i(-1, -4), Vector2i(2, -4), Vector2i(1, -3), Vector2i(0, -4), Vector2i(4, -4)]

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
		0: return gibt(k) and not viertel(k) in ["altstadt", "koloss", "kaskade", "kueste"] or viertel(k + Vector2i(-1, 0)) in ["siedlung", "villen"]
	var v := viertel(k)
	if v in ["", "kueste"]:
		v = viertel(k + Vector2i(0, -1))       # unterste Strasse der Stadt
	if v in ["fluss", "schlucht"]:
		return BRUECKEN.has(k.y)
	return v != "" and not v in ["altstadt", "kai", "strand", "schrott", "koloss", "kueste"]


## Kreuzungen rund um die Innenstadt haben Ampeln, die anderen Stoppschilder.
static func hat_ampel(k: Vector2i) -> bool:
	var r: Rect2i = VIERTEL["innenstadt"]
	return k.x >= r.position.x and k.x <= r.end.x and k.y >= r.position.y and k.y <= r.end.y


static func viertel(z: Vector2i) -> String:
	for name in VIERTEL:
		if (VIERTEL[name] as Rect2i).has_point(z):
			return name.trim_suffix("2").trim_suffix("_")
	return ""


static func gibt(z: Vector2i) -> bool:
	return viertel(z) != ""


## Hier liegt keine gebaute Stadt mehr (Kueste oder nichts)
static func offen(z: Vector2i) -> bool:
	return viertel(z) in ["", "kueste"]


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


## Liegt x (z) im Fluss oder im Meer? rand = so viel darueber hinaus
static func im_nassen(x: float, rand := 0.0, z := 0.0) -> bool:
	return im_fluss(x, rand) or x > meer_x() - rand or draussen(x, z) > WASSERLINIE - 3.0 - rand


## Meter ab der Stadtkante nach Westen, Norden oder Sueden (0 = in der Stadt), an den Ecken rund
static func draussen(x: float, z: float) -> float:
	return Vector2(maxf(KUESTE_X - x, 0.0), maxf(absf(z) - KUESTE_Z, 0.0)).length()


## Querschnitt der Kueste: von der Stadtkante (Hoehe oben) hinunter zum Weg, dann Sand bis unter Wasser
static func kueste(oben: float, d: float) -> float:
	if d > SAND_AB:
		return -6.0 * minf((d - SAND_AB) / 52.0, 1.0)
	return oben * clampf((HANG_ENDE - d) / (HANG_ENDE - 1.0), 0.0, 1.0)


## Felsnase in der Mitte der Nordkueste, darauf steht der Schriftzug
static func felsnase(x: float, z: float) -> float:
	if z > -KUESTE_Z:
		return 0.0
	# zerklueftet: Rippen und Rinnen, oben bleibt es fuer die Buchstaben flach genug
	var zack := 0.5 + 0.28 * sin(x * 0.31) + 0.22 * sin(x * 0.13 + 2.0)
	var d := -z - KUESTE_Z
	var hang := (d if d < 27.0 else (54.0 - d) * (0.8 + zack * 0.6)) / 27.0
	return 27.0 * smoothstep(0.0, 1.0, 1.4 - absf(x) / 72.0 - 0.12 * zack) * smoothstep(0.0, 1.0, 1.5 * hang)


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
	if im_nassen(x, 0.0, z):
		return GRUND
	if draussen(x, z) > 0.0:
		return hang_roh(x, z) - 0.6 - minf(felsnase(x, z) * 0.6, 2.0)
	if absf(z) <= HUEGEL_Z:
		return 0.0
	if x > SCHLUCHT_W and x < SCHLUCHT_O:
		return hang_roh(x, z) - 1.2                   # auch unter den hohen Bruecken
	if x < -HUEGEL_X and x > west(z) and z > 0.0 and z < KOLOSS.y - 70.0:
		return -0.3                                   # Freitreppe und Garagen unter der Platte
	if x < -HUEGEL_X and x > west(z) and z < 0.0 and -z - HUEGEL_Z < BLOCK:
		return kaskade_boden(x - KASKADE_X, -z - HUEGEL_Z - 5.2) - 2.2     # unter den Bogengaengen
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


## So hoch liegen die Strassen am Huegel (ausserhalb: der gruene Hang), auch auf den hohen Bruecken.
static func hang(x: float, z: float) -> float:
	if x > SCHLUCHT_W and x < SCHLUCHT_O and absf(absf(z) - HUEGEL_Z - BLOCK - STRASSE * 0.5) < STRASSE * 0.5:
		return STEIGUNG
	return hang_roh(x, z)


## Das Gelaende selbst, ohne Bruecken
static func hang_roh(x: float, z: float) -> float:
	if z > HUEGEL_Z and x < -HUEGEL_X and x > west(z) and z <= KOLOSS.y + KOLOSS_HALB:
		return koloss_boden(x - KOLOSS.x, z - KOLOSS.y)
	if z < -HUEGEL_Z and x < -HUEGEL_X and x > west(z) and -z - HUEGEL_Z < BLOCK:
		return kaskade_boden(x - KASKADE_X, -z - HUEGEL_Z)
	var d := draussen(x, z)
	var nase := felsnase(x, z)
	z = absf(z)
	if z <= HUEGEL_Z:
		return kueste(0.0, d)
	var r := (z - HUEGEL_Z) / RASTER
	var h := STEIGUNG * HUEGEL_REIHEN
	if r < HUEGEL_REIHEN:
		h = STEIGUNG * (floorf(r) + minf(fmod(r, 1.0) * RASTER / BLOCK, 1.0))
	if d > 0.0:
		h = kueste(h, d) + nase
	if x < 200.0:
		return h
	if x > SAND:
		return minf(-6.0 * minf((x - SAND) / (SAND_ENDE - SAND), 1.0), h)
	if h < 0.0:
		return h
	# hinter der Stadt werden die Waende flacher
	var b := minf(maxf(z - HUEGEL_Z - HUEGEL_REIHEN * RASTER, 0.0) * 0.3, 55.0)
	var fw := fluss_x() + MAUER_W
	var fo := fluss_x() + WASSER_O
	if x < 360.0:
		return h * clampf((fw - x) / (fw - SCHLUCHT_W - 0.5 + b), 0.0, 1.0)
	return h * minf(clampf((x - fo) / (SCHLUCHT_O - fo + b), 0.0, 1.0), clampf((KLIPPE_FUSS - x) / (KLIPPE_FUSS - KLIPPE + b), 0.0, 1.0))


## Westlicher Rand der Huegel: gleich mit der Westkante der Altstadt
static func west(_z: float) -> float:
	return KOLOSS.x - KOLOSS_HALB


static func kaskade_boden(u: float, v: float) -> float:
	if absf(u - K_ACHSE) < K_TREPPE:
		if v < 26.0:
			return K_B * clampf((v - 14.0) / 12.0, 0.0, 1.0)
		return lerpf(K_B, K_C, clampf((v - 50.0) / 12.0, 0.0, 1.0))
	return 0.0 if v < 26.0 else K_B if v < 62.0 else K_C


static func koloss_boden(u: float, v: float) -> float:
	if v > KOLOSS_SUED:
		return STEIGUNG * HUEGEL_REIHEN
	var t := FREITREPPE
	if u > t.position.x and u < t.end.x:
		return PLATTE * clampf((v - t.position.y) / t.size.y, 0.0, 1.0)
	return PLATTE if v > PLATTE_V else 0.0


## Boden an dieser Stelle, mit Gehwegen und Gelaendestufen (0 in der flachen Stadt).
static func hoehe(x: float, z: float) -> float:
	var h := hang(x, z)
	var c := Vector2i(roundi(x / RASTER), roundi(z / RASTER))
	if stufe(c) < 0 or viertel(c) in ["", "koloss", "kueste"] or viertel(c) == "kaskade" and absf(z) < HUEGEL_Z + BLOCK:
		return h
	var lx := absf(x - c.x * RASTER)
	if c.x >= FLUSS_SPALTE and viertel(c) in ["schlucht", "strand", "schrott"]:
		return h + (KANTE if lx > BLOCK * 0.5 and lx < BLOCK * 0.5 + GEHWEG or c.x == FLUSS_SPALTE and x > SCHLUCHT_O else 0.0)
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


## Wer dort lebt: Schlucht und Strand gehoeren zum Huegel daneben
static func leute(zelle: Vector2i) -> String:
	var v := viertel(zelle)
	if v == "koloss":
		return "siedlung"
	if v == "kaskade":
		return "villen"
	if v == "kueste":
		return "villen" if zelle.y <= -HUEGEL_REIHE else "siedlung" if zelle.y >= HUEGEL_REIHE else "altstadt"
	return v if not v in ["schlucht", "strand", "schrott"] else "villen" if zelle.y < 0 else "siedlung"


## Gehoert (x, z) zur Stadt (nicht zum Rand daneben)?
static func drin(x: float, z: float) -> bool:
	return draussen(x, z) < WASSERLINIE and (absf(z) <= HUEGEL_Z or x < HUEGEL_OST)

## Mitte des Grundstuecks einer Zelle
static func mitte(z: Vector2i) -> Vector3:
	return Vector3(z.x * RASTER, 0, z.y * RASTER)


## Aussengrenze der flachen Stadt (bis zur Aussenkante der Randstrassen), mit_huegel: das Rechteck um alles
static func grenze(mit_huegel := false) -> Rect2:
	var r := Rect2()
	var erst := true
	for z in alle():
		if not mit_huegel and viertel(z) == "kueste":
			continue
		if stufe(z) >= 0 and not mit_huegel:
			continue
		var h := BLOCK * 0.5 + STRASSE
		var q := Rect2(z.x * RASTER - h, z.y * RASTER - h, h * 2.0, h * 2.0)
		r = q if erst else r.merge(q)
		erst = false
	if mit_huegel:
		r = r.expand(Vector2(HUEGEL_OST, r.position.y))
	return r
