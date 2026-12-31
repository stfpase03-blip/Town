# Town – Regeln für Claude

Neues Spiel in **Godot 4 (4.7) für Xogot**, gespielt auf dem iPhone 16, Querformat, nur Touch.
**Der Besitzer hat keinen PC und kann kaum Englisch:** einfaches, kurzes Deutsch.

## So arbeiten wir
- Immer nur EINE Aufgabe, dann stopp und melden.
- Meldung: Was ist neu? Worauf beim Testen achten? Höchstens 5 kurze Sätze.
- Er testet und schreibt „weiter“ oder was stört.
- Bei Kritik: nur das ändern, sonst nichts. Dann wieder melden.
- Ohne „weiter“ nie die nächste Aufgabe anfangen.
- Jeden fertigen Stand auf `main` hochladen, neue `.uid`-Dateien immer gleich mit.
- Sagt er „gut“: Stand merken (Commit in `AUFGABEN.md` unter „Gute Stände“), damit man zurückkann.

## Immer wichtig
- Flüssig: Ziel 60 Bilder pro Sekunde. Zahl und längster Hänger klein im Bild.
- Auf seinem iPhone kann nicht getestet werden. Nie behaupten, dass es dort flüssig läuft.
- Aus `trailerpark` nur Grafikstil, Figur, Greifarme, Steuerung übernehmen. Trailerpark nicht ändern.
- Die Stadt muss später riesig werden können.

## Technik
- `start.tscn` → `kern/spiel.gd`. Ordner: `stadt/` (Plan, Laden, Blöcke, Häuser), `spieler/`, `figuren/`, `ui/`, `bau/` (Formen, Material), `shader/`.
- Stadt = Raster aus Zellen (`stadt/plan.gd`). Jede Zelle = ein Block mit Straße links und oben, entsteht in einem Nebenfaden, höchstens eine je Bild. Neues Viertel = neuer Eintrag in `plan.gd` + Bauplan.
- Laden: Die Stadt liegt fertig gerechnet in `gebacken/` (`stadt/gebacken.gd`), das Ladebild (`ui/laden.gd`, `stadt.lade()`) liest nur noch (selbst rechnen dauert auf dem iPhone 3 Minuten, Nebenfäden sind dort sehr langsam). **Nach JEDER Änderung in `stadt/` oder `bau/`: `godot --headless -s tools/backen.gd` und `gebacken/` mit hochladen**, sonst sieht er die alte Stadt (unter Linux warnt es und rechnet selbst; `NEU=1` erzwingt das). Beim Spielen wird nichts nachgeladen, Fernes ist nur unsichtbar (bis 70 Zellen, `GANZ` in `stadt.gd`). Werkzeuge starten ohne Ladebild (`LADEBILD=1` zeigt es). Prüfen: `tools/laden.gd`.
- Anzeige: Rechnen = alles auf dem Prozessor, Zeichnen = Prozessor für Grafik, Grafik = Grafikchip.
- Alles Gebaute nutzt EIN Material (`bau/material.gd`), Formen über `bau/netz.gd`. Je Zelle ein Netz für große Formen und eines für Kleinteile (`n.fuer_klein()`, nur nah). Ziel ≤ 600.000 Dreiecke (zuletzt 460.000–690.000).
- Häuser (`stadt/hochhaus.gd`): 8 Stile; Fensternischen und Räume rechnet `shader/welt.gdshader` (Maße stehen an beiden Stellen). In einer Zelle jeder Stil nur einmal, Nachbarzellen andere Farbe.
- Vorhandene `.import`-Dateien nicht in Commits ändern (Xogot schreibt sie um, sonst hängt „Holen“).
- Straßenleben: `stadt/moebel.gd` (Gehwege, Gassen), `baum.gd` (Kronen als MultiMesh), `wohnblock.gd` (Viertel „wohnrand“), `hochbahn.gd` (Reihe und Bahnhof in `plan.gd`), `bau/schrift.gd`, `kern/klang.gd` (Töne der Arme: `tools/ton/bauen.py`, dumpf und leise, nie hell klingelnd).
- **Töne: Alles Neue bekommt sofort eigene, passende Töne** (sein Wunsch), die sich von den anderen unterscheiden; Liste oben in `kern/klang.gd`, Quellen in `ton/QUELLEN.md` (nur CC0/gemeinfrei, Stimmen nur echte Aufnahmen). Mischen: `tools/ton/echt.py` (nichts unter 200 Hz: hört man auf dem iPhone nicht). Menschen: `klang.neue_stimme(frau)`, `mensch.ruf("schrei"/"au", laut)`, höchstens 5 zugleich; 8 Männer, 9 Frauen aus `tools/ton/stimmen.py` (nie übersteuern, Tonhöhe höchstens ±5 %: sonst klingt es für ihn verzogen). Prüfen und Neues eintragen: `tools/ton.gd`. Schritte, Arme aus/ein und Motor gefallen ihm: nicht ändern.
- Fluss: Spalte 3, Maße und Brücken-Reihen in `plan.gd`; Bau in `stadt/fluss.gd`, `bruecke.gd`, `wasser.gd` (eine Fläche, Platschen). Boden ist dort tiefer: immer `Plan.boden(x)` fragen, nie y = 0 annehmen. Die Stadt muss ein Rechteck bleiben (`rand.gd`).
- Hafen: `stadt/hafen.gd` (Land, je Reihe ein Thema), `kai.gd` (Kai, Meer, Mole, Fahrzeuge, Stände), `schiffe.gd`. Meer ab `Plan.meer_x()` nach Osten: `Plan.im_nassen(x)` heißt Fluss oder Meer, `Plan.land(x0, x1)` gibt die trockenen Stücke. Stege im Wasser bis zum Grund fest machen.
- Altstadt: `stadt/altstadt.gd` (Gassennetz, Felder, Mauer), `althaus.gd` (ein Haus), `althof.gd` (Rückseiten und Höfe, Bereiche in `_teil`), `altbauten.gd` (Kirche, Rathaus, Markt, Tor). Keine Autostraßen dort. Kleinteile je Feld einzeln ausgeblendet (`n.klein.schnitt()`, `teilen()`).
- Armenviertel am Hügel (Zellen x -2..2, z 3..4): `stadt/siedlung.gd` (Häuser, Grundstücke), `siedlung_kram.gd` (Müll, Graffiti, Autos, Tonnen), Gelände in `plan.gd`. Dort ist der Boden hoch: `Plan.boden(x, z)`, `Plan.hang()` (Straße), `Plan.hoehe()` (mit Terrassen), nie y = 0. Plattenbau = Fenstermuster 8 (3 m je Stock). Feuer: `kern/feuer.gd`. Prüfen: `SIEDLUNG=1 tools/toben.gd`, `menschen_dauer.gd` ORT=8..10, `verkehr_dauer.gd` ORT=10/11.
- Herumlungern: Haltungen in `posen.gd` `_lungern`, Orte mit `n.platz("hocken"/"kauern"/"feuer"/"gebeugt"/"trinken"/"rauchen"/"liegen", …)`, Flasche/Zigarette in `figuren/zubehoer.gd`. **Menschen tragen nie Kopfbedeckungen** (sein Wunsch).
- Wohnviertel: `stadt/wohnblock.gd` (Häuser), `wohngarten.gd` (Zäune, Gärten), `kern/garten.gd` (Becken, Trampolin; Orte in `wege.res`). Gartensachen gehören in `n.fuer_mittel()` (nur bis etwa 90 m sichtbar, am Ende `n.nimm_mittel()`). Prüfen: `tools/garten.gd` (TEIL=a/b, ZELLE).
- Über allem, worauf man stehen kann (Tisch, Bank), mindestens 2 m Luft lassen, sonst klemmt er fest. Notausgang: `_loesen()` in `spieler.gd`.
- Menschen: `figuren/menschen.gd` (Verteilung, Miteinander, höchstens 40, regelt sich bei Rucklern herunter), `figuren/mensch.gd` (einer: `was` = Zustand). Sie laufen auf dem Wegenetz `stadt/wege.res`. **Nach jeder Änderung an der Stadt neu berechnen:** `godot --headless -s tools/wege.gd` (45 s, `KARTE=bild.png` zeigt es). Neue Bänke/Stände: `n.platz("sitzen"/"verkauf"/"kunde", Ort)`. Sie haben keinen Körper in der Physik, Abstand regelt `um_mich()`. Festem weichen sie selbst aus (`_taste()`: zwei Strahlen voraus). Prüfen: `tools/menschen.gd` (TEIL=a/b/c), `tools/menschen_dauer.gd` (ORT=0..7, LAUT=1; soll: 0–2 Fälle je Ort).
- Frau, Treffer-Töne `hieb_*`: aus Trailerpark (Quaternius, Kenney; CC0).
- Tempo: `stadt.gd` `_baue` teilt jede Zelle in Felder (`n.felder`), Schatten ohne Winziges (`schatten_waehlen`); nur EINE Zelle gleichzeitig im Nebenfaden, Anhängen in kleinen Schritten (`_schritte`). `kern/regler.gd`: Stufen 0–5 bei unter 52 Bildern/s.
- Verkehr: `kern/verkehr.gd` (höchstens 28 Autos, nimmt mit den Menschen ab), Straßennetz `Plan.strasse(kreuzung, richtung)`, `Plan.hat_ampel()`; Lampen über `n.ampeln`. Menschen fragen `darf_queren()`. Autotypen in `stadt/auto.gd`, Ebene 16, Gruppe „auto“. Nichts auf die Fahrspuren (±1,9 und ±5,6) stellen. Prüfen: `tools/verkehr.gd` (TEIL=a/b/c) und `tools/verkehr_dauer.gd` (ORT=0..9, SAAT, LAUT=1; soll: nichts gestreift, niemand angefahren). Motor: Wikimedia „Rover-v8-rr79“ (gemeinfrei), Hupe CC0, beide aus Trailerpark.
- Kaputte Autos: `kern/wracks.gd` (Verwaltung, höchstens 8 lose, weg ab 140 m), `stadt/wagen.gd` (RigidBody, wird fest, sobald es liegt), `wagen_bild.gd` + `shader/auto.gdshader` (Dellen, Risse, Teile), `truemmer.gd` (Teile, Splitter, Rauch). Feine Netze rechnet `Auto.rechne_fein()` beim Start im Nebenfaden. Alles, was ein Auto trifft, ruft `wracks.getroffen(…)`. Prüfen: `tools/wagen.gd` (TEIL=a/b/c/d). Glas-Töne aus Trailerpark (CC0).
- Blut: `kern/blut.gd` + `shader/blut.gdshader` (alle Flecken EIN MultiMesh, höchstens 90, trocknen, weg nach 90 s). `mensch.schlag(stoss, stark, wunde)`: `wunde` 0..1 blutet; `_blute()` färbt die Kleidung (`blut` in `figur.gdshader`). Prüfen: `tools/blut.gd`.
- Schaden an der Stadt: `kern/schaden.gd` + `shader/schaden.gdshader`: `boden(ort, s)`, `wand(ort, normale, s)` (ich), `wurf(ort, normale, s, mauer)` (alles Geworfene: nur Glas, `mauer` = auch Stein), s 0..1; höchstens 26 Stellen, je ein kleines Netz auf den festen Körpern. Wo Fenster und Scheiben sind, steht in `stadt.flaechen` (füllen `fassade()`/`scheibe()` in `netz.gd`; andere Fenster brauchen `n.merke_scheibe(…)`; liegt in `gebacken/`); Fenstermaße stehen auch in diesem Shader. Prüfen: `tools/schaden.gd` (TEIL=a/b/c).
- Freie Sicht: `kern/durchblick.gd` + `DURCHBLICK` in `shader/welt.gdshader`: nur Stücke, in denen etwas im Weg steht, bekommen kurz das Material mit `discard` (überall wäre es zu langsam). Prüfen: `tools/sicht.gd` (TEIL=0..3).
- Belastungsprobe: `kern/probe.gd` (Knopf „Probe“), Test-Menschen aus `figuren/figur.gd`, Autos aus `stadt/auto.gd`; prüfen mit `tools/probe.gd`. Gemessen auf seinem iPhone: 100 Menschen + 50 Autos flüssig, 130 + 65 nicht. Geplant wird mit höchstens 60 + 30 in der Nähe.
- Schmales (Masten, Zäune) mit `n.fest_duenn` (Ebene 8: hält die Figur, nicht die Kamera).
- Seine anderen Projekte darf man lesen und Passendes übernehmen (Liste in `AUFGABEN.md`); dort nichts ändern, private Unterlagen nicht öffnen.
- Muskeln der Figur: `tools/figur/muskeln.gd` schreibt `modelle/figuren/ich_netz.res` (nach Änderungen an `kopf.glb`, `mann.glb` oder dem Werkzeug neu laufen lassen). Ich bin etwa 1,95 m groß, Körper in der Physik 1,88 m.
- Figur: `figuren/ich.gd` (Kopf, Schuhe, Gerät aus `tools/figur/bauen.py`), Haare wippen über `figuren/haar.gd` + `shader/haar.gdshader`. Haltungen an den Armen: `posen.gd` `_getragen`, umschalten mit `figur.zustand()`.
- Greifarme: `figuren/greifarme.gd` (Modus frei/klettern/ziehen/schwung; Arm 0 hält Menschen, Dinge halten Arm 0 und 1; `schlag()`), Tempo und Sprung in `spieler/spieler.gd`. Greifbares: `n.ding(art, …)`, Arten in `stadt/dinge.gd`, fliegend `stadt/wurfding.gd`.
- Alles, was man sieht und was größer als ein Eimer ist, braucht einen festen Körper. Niedriges ist nur beim schnellen Tragen durchlässig; beim Anhalten stellt `_heraus()` (`spieler.gd`) ihn darauf oder daneben. Dächer bis 62° begehbar.
- Kollisionsebenen: 1 Häuser/Boden, 2 Figur, 8 Schmales, 16 Niedriges (Arme tragen darüber), 32 Vorsprünge (`n.fest_huelle`, nur Klettern), 64 Stadtgrenze. Neue Balkone/Vordächer immer mit `fest_huelle`, schräge Dächer mit `fest_dach`.
- Nie zwei sichtbare Flächen genau aufeinander (flimmert). Kisten wachsen zufällig bis 2 cm je Seite: Platten mindestens 3 cm davor, besser nichts dahinter. Nach Änderungen an der Stadt `tools/flimmern.gd` (~600 winzige Stellen) und `flimmern_nah.gd` laufen lassen.
- Prüfen: `godot --headless --import`, dann `godot --headless --fixed-fps 60 -s tools/laufen.gd`; Bilder: `xvfb-run godot --rendering-method mobile -s tools/bilder.gd` (in `OUT`-Ordner). Außerdem `tools/treppe.gd`, `wischen.gd`, `arme.gd` (Greifarme) und `toben.gd` (SAAT=1…, drückt wild alles), `dach.gd` (Dächer hochlaufen), `anhalten.gd` (steckt er in Niedrigem?), `loecher.gd` (Sichtbares ohne festen Körper).
