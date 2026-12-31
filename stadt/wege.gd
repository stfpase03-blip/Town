extends Resource
## Das Wegenetz der Menschen: Punkte auf Gehwegen, Plaetzen, Gassen, Kai und die Verbindungen dazwischen.
## Wird von tools/wege.gd aus der fertigen Stadt berechnet (stadt/wege.res). Nach Aenderungen an der Stadt neu laufen lassen!

const Plan := preload("res://stadt/plan.gd")
const ARTEN := ["sitzen", "verkauf", "kunde", "wand", "hocken", "kauern", "feuer", "gebeugt", "trinken", "rauchen", "liegen",
	"sekt", "handy", "sonnen", "tanzen"]

@export var orte := PackedVector3Array()
@export var raum := PackedFloat32Array()       # so weit ist ringsum frei (m)
@export var ab := PackedInt32Array()           # Verbindungen von Punkt i: nach[ab[i]] bis nach[ab[i + 1] - 1]
@export var nach := PackedInt32Array()
@export var zebra := PackedByteArray()         # 1 = diese Verbindung geht ueber die Strasse
@export var platz_art := PackedByteArray()
@export var platz_ort := PackedVector3Array()
@export var platz_blick := PackedFloat32Array()
@export var platz_punkt := PackedInt32Array()  # naechster Wegpunkt

@export var becken := PackedVector3Array()       # Schwimmbecken: Mitte, y = Wasserspiegel (kern/garten.gd)
@export var trampoline := PackedVector3Array()   # Mitte, y = Tuch
@export var pools := PackedVector3Array()         # rechteckige Becken, je zwei Werte: Mitte (y = Spiegel), halbe Groesse (kern/pools.gd)
@export var brunnen := PackedVector3Array()       # je zwei Werte: Mitte der oberen Schale, (Halbmesser, 0, 0)
@export var musik := PackedVector3Array()         # hier laeuft Tanzmusik
@export var glut := PackedVector3Array()         # brennende Faesser, y = Rand (kern/feuer.gd)

var _punkte := {}       # Zelle -> Punkte darin
var _plaetze := {}      # Zelle -> Plaetze darin


static func zelle(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / Plan.RASTER), roundi(p.z / Plan.RASTER))


func ordne() -> void:
	for i in orte.size():
		(_punkte.get_or_add(zelle(orte[i]), []) as Array).append(i)
	for i in platz_ort.size():
		(_plaetze.get_or_add(zelle(platz_ort[i]), []) as Array).append(i)


func punkte_in(z: Vector2i) -> Array:
	return _punkte.get(z, [])


func plaetze_in(z: Vector2i) -> Array:
	return _plaetze.get(z, [])


## Die naechsten Punkte (hoechstens zahl), nah genug und etwa gleich hoch.
func nah(p: Vector3, weit: float, zahl := 3) -> Array:
	var liste := []
	var z := zelle(p)
	for i in range(-1, 2):
		for j in range(-1, 2):
			var q := z + Vector2i(i, j)
			var m := Plan.mitte(q)
			if absf(m.x - p.x) > Plan.RASTER * 0.5 + weit or absf(m.z - p.z) > Plan.RASTER * 0.5 + weit:
				continue
			for k: int in punkte_in(q):
				var d := orte[k].distance_to(p)
				if d < weit and absf(orte[k].y - p.y) < 1.3:
					liste.append([d, k])
	liste.sort_custom(func(a, b): return a[0] < b[0])
	return liste.slice(0, zahl).map(func(a): return a[1])
