extends Resource
## Koerperteile als feste Netze (zerplatzt oder abgerissen), geschnitten mit tools/figur/teile.gd.
## Teil -> ArrayMesh; Ursprung = Gelenk, Achsen wie im Modell. Flaeche 0 = Haut und Kleidung, Flaeche 1 = Fleisch und Knochen.

@export var netze := {}
