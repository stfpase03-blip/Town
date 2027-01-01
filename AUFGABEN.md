# Aufgaben

Regeln stehen in `CLAUDE.md`. Immer nur eine Aufgabe, nach „weiter“ die nächste.

## 1 Kleines Viertel
- [x] 3 x 3 Häuserblocks nach dem Vorbild der Innenstadt von Chicago: Straßen, Gehwege, Hintergassen, Hochhäuser in richtiger Größe. Figur kann herumlaufen. Noch wenig Details.

## 2 Häuser mit Tiefe
- [x] Fensternischen, Simse, Eingänge, Balkone, Feuerleitern, Dachaufbauten, Räume hinter den Fenstern. Keine gleichen Häuser nebeneinander.

## 3 Leben in den Straßen
- [x] Mülleimer, Bushaltestellen, Laternen, Bänke, Schilder, Bäume. Am Rand Wohnhäuser mit Gärten und Zäunen. Dazu ein Stück Hochbahn. Keine leeren Flächen.

## 4 Meine Figur
Fertig und im Spiel.
- [x] Körper etwa 1,70 m, schlank, normale Proportionen.
- Körperform wie die alte Spielfigur. Kopf mit Haaren: SEIN eigenes 3D-Modell (`tools/figur/kopf_original.glb`), Schminke bearbeitet mit `schminke.js`/`los.js` (Mund gerade, Ränder verwischt, → `kopf_schminke.glb`), mehr Tiefe (1,28) und aufgesetzt in `kopf.py`. Haare wippen mit (`figuren/haar.gd`).
- Gesicht (seine erste Beschreibung, jetzt gilt sein Kopfmodell): Clown-Schminke mit Aura, ernst, ruhig, unheimlich; matt, verwischt, abgerieben. Schwarze verwaschene Ringe um die Augen wie Augenringe, rote Schminke am Mund. Kein Stern, keine Träne, keine Nase.
- Rücken: kleines rundes Gerät aus dunklem Metall, eingebaut, saubere Öffnung in der Jacke.
- Kleidung (seine letzte Ansage, ersetzt Jacke und Jogginghose): die der alten Spielfigur 1:1, T-Shirt bordeauxrot, Hose schwarz, weiße Turnschuhe (aus `kopf.glb`), gerade Ränder mit Saum (`shader/ich.gdshader`).
- Bauen: `tools/figur/bauen.py` → `modelle/figuren/kopf.glb`; Figur: `figuren/ich.gd`; Bilder: `tools/figur_spiel.gd`.

## 5 Greifarme
- [x] Die Roboterarme kommen aus dem runden Gerät und fahren wieder ein. Schnell laufen, Hochhäuser hochklettern, weit springen, Dinge packen und werfen. Muss sich richtig gut anfühlen.
- Fertig („An sich perfekt“). Knöpfe: Arme, Ziehen, Greifen/Werfen, Sprung (halten = weiter).

## 6 Stadt vergrößern
- [ ] Immer nur ein neues Viertel, dann melden. Jedes mit eigenem Charakter (z. B. Fluss mit Brücken, Hafen, Altstadt, reiche Gegend, arme Gegend). So oft wiederholen, bis er sagt, dass die Stadt groß genug ist.
- [x] Flussviertel (Osten): Fluss mit Ufermauern, 3 Brücken (Stein, Hängebrücke, Stahlbogen mit Hochbahn), Promenade, unterer Kai, Boote, Kran, Backstein-Speicher. Getestet: „alles perfekt“, nur unter der Brücke steckte er in der Decke (behoben, wartet auf Test).
- [x] Altstadt (Westen, neben dem Wohnviertel): krumme Gassen, Fachwerk, Markt mit Brunnen und Ständen, Kirche, Rathaus, 3 Stadttore, Stadtmauer mit Wehrgang, 4 kleine Plätze mit Linde, Höfe. Dabei behoben: Figur landete beim Hochschwingen in steilen Dächern; Sicherheitsnetz `befreien()` in `spieler.gd`. Stand davor: `fbd316a`. Seine Kritik („schräge Dächer nicht hochlaufen, in fast alles reingehen“) ist behoben (`a27ab08`), danach „weiter mit dem Hafen“.
- [x] Hafen (Osten, hinter dem Fluss): Tanklager, Containerplatz, Lagerhallen (eine offen zum Durchlaufen), Fischmarkt mit Kneipen, Werft; am Kai Tanker, Containerschiff, Frachter, Fischkutter, Yachthafen, Mole mit Leuchtturm; offenes Meer mit Windrädern. Alle Schiffe kann man betreten. Stand davor: `a27ab08`.
- **Seine Entscheidung (30.12.): Die Karte bleibt vorerst so, wie sie ist. Erst alles Vorhandene so gut machen, wie es geht. Neue Viertel erst, wenn hier alles perfekt ist.**
- Dann zuerst (soll ich mir merken): **Armenviertel** (Graffiti, Hinterhöfe, Schrottplatz) und **Reichenviertel** (am Hügel). Weitere Ideen: Vergnügungsviertel, Stadtpark.
- Klein, noch offen: beim Klettern in der Altstadt sehr selten ein Satz von 3 bis 4 m (Toben SAAT=31).
- Klein, noch offen: im Wohnviertel bei (-241, -131) enger Spalt zwischen Haus und Baum.
- Vorschlag an ihn: EINE große Stadt (ca. 2 x 2 km, 8–12 Viertel) statt mehrerer. Vorher Belastungsprobe auf dem iPhone mit vielen Menschen und Autos (nur Test-Figuren). Er hat „Belastungsprobe zuerst“ gesagt.
- [x] Belastungsprobe: Knopf „Probe“ oben links (`kern/probe.gd`, Autos `stadt/auto.gd`). Bis 130 Menschen und 65 Autos in 9 Stufen, am Ende Ergebnistafel. Knopf später wieder ausbauen.
- Ergebnis auf seinem iPhone 16 (Wohnviertel, kurze Messung): flüssig bis 100 Menschen + 50 Autos (60 Bilder/s, 0 % Ruckler, Leute 2,8 ms), bei 130 + 65 nicht mehr (57 Bilder/s, 6 % Ruckler). Planung: höchstens etwa 60 Menschen + 30 Autos in der Nähe, der Rest ist Reserve für Verhalten, Läden, Schäden und ein warmes iPhone. Innenstadt und lange Spielzeit sind noch nicht gemessen.

- [x] Kritik (Video 01.01., 16–35 Bilder/s im Kampf): Hauptgrund war der Prozessor. Behoben: fertige Bewegungen Liegender rechneten 20-fach, jeder Ton wurde neu geöffnet, vieles lief doppelt, wenn es zäh wurde. Gleicher Kampf hier gemessen: 3,5 → 2,6 ms je Bild, im zähen Zustand 4,85 → 3,2 ms. Ob auch der Grafikchip bremst, ist NICHT bewiesen (Bilder wurden mehr, als das Bild gröber wurde): im nächsten Video auf „Warten“ schauen. Wartet auf Test. Stand davor: `172771e`.

## Kritik: zappelnder Körper, Kamera, Hänger (nach `914dcb5`, erledigt, wartet auf seinen Test)
- Körper am Hang schwebte und zappelte: die gerechnete Bodenhöhe lag über dem sichtbaren Boden. Jetzt rutscht er und liegt.
- Autos und Wracks vor der Kamera werden durchsichtig.
- Hänger 2,5 s: Grafikchip übersetzte beim Spielen noch Neues (19 Sorten auf der Karte, jetzt 1). Messen kostet weniger, der Regler probiert ein gröberes Bild, wenn ein paar Bilder fehlen.

## IDEEN FÜR DAS SPIEL (gemerkt, noch NICHT bauen: erst mit ihm besprechen, wie wir es umsetzen)
Sein Wunsch: soll lange Spaß machen, kein Superhelden- oder Science-Fiction-Spiel. Er ist viel stärker als alle, Kämpfe sind noch zu leicht.
- Bunker = Zuhause. Im eigenen Block mögen mich die Leute, in anderen Vierteln nicht (Ruf je Viertel).
- Viertel erobern: Bandenkrieg in drei Wellen, am Ende ein Boss. Andere Banden wollen das Viertel später zurück.
- Schwerer durch gemischte Gegner statt mehr Leben: Werfer, Schild, einer von hinten, mit Auto; auch große Horden.
- Krasse Spezialleute je Viertel: normale Menschen, aber stark. Sie merken sich den Kampf, kommen mit Narben und mehr Leuten zurück.
- Belohnung: Geld und Ruf für neue Schläge, stärkere Arme, besseren Bunker. Nur ich habe Greifarme.
- **Seine Entscheidung (gilt vor dem Obigen): Das ganze Spiel dreht sich um den Kampf der Gangs um Gebiete.** Kampfqualität und Brutalität stehen an erster Stelle.
  - Etwa 15 Gangs, jede mit eigenem Gebiet und eigener Farbe; die Farbe ist für den Anfang auch ihr Name. Meine Gang: das Rot von meinem T-Shirt.
  - Die Leute kämpfen verschieden (jeder mit etwas anderem).
  - Jedes Oberhaupt hat etwas Besonderes, auch Robotertechnik, aber realistisch und überschaubar, nie unbesiegbar.
  - Jede Gang kämpft gegen jede. Besiegte tauchen irgendwo wieder auf und wachsen neu. Es gibt nie einen endgültigen Gewinner.
- Plan (von ihm mit „weiter“ bestätigt): 1. Häuser zumachen, 2. Kämpfe besser und brutaler, 3. drei Gangs mit Gebieten und Oberhaupt, 4. alle 15 Gangs, die sich gegenseitig bekämpfen.
  - [x] 1. Häuser, Villen und Läden sind zu, nur der Bunker bleibt offen (wartet auf seinen Test). Kampf hier gemessen: 2,6 → 2,1 ms je Bild. Stand davor: `48ab8d6`.
  - [x] 2. Kämpfe besser und brutaler: Kontern (Zeichen über dem Kopf auf seinen Wunsch wieder weg, nur der Knopf zeigt es), Tritt, Zutreten, Rammen, Blocken, Blut an ihm, Zeitlupe beim Letzten („Perfekt für den Anfang“, guter Stand `b567b85`). Stand davor: `fafb0df`.
  - [ ] 3. Drei Gangs mit Gebieten und Bossen (erst Konzept besprechen, noch NICHT bauen)
- **Neu von ihm: 3 Gangs könnten reichen statt 15, dafür vielleicht 2 Bosse je Gang. Das Spiel soll ein krank, gestört brutales Kampfspiel werden.**
- **Seine Kritik am ersten Boss-Konzept (Hafenkran, Harpune, Chirurg, Metzger …): zu kompliziert. Er will Metall am Körper, nah an seinen Greifarmen (Spinnenbeine wie Darth Maul, Metallarm), und KEINE Bosskämpfe: man trifft sie einfach an und kämpft normal mit ihnen wie mit den Gruppen.**
- Anführer, zweites Konzept (er hat „weiter“ gesagt), Metall im Stil seiner Greifarme, jeder nur EINE Sache, kein Boss-Balken, keine Arena, stehen in ihrer Gruppe:
  - Orange (Hafen, Schrottstrand): Spinnenbeine (sechs Metallbeine statt Beine), Metallarm (ein großer Arm).
  - Weiß (Reichenviertel, Kaskade): Klingenarme (lange Klingen statt Unterarme), Sprungbeine (Metallbeine, springt einen an).
  - Grün (Altstadt, Innenstadt): Kettenhand (Metallhand schießt an einer Kette heraus), der Halbe (eine Körperhälfte Metall, Fäuste prallen dort ab).
  - Meine Gang Rot: Armenviertel und Koloss, Bunker = Zuhause. Besiegte Anführer kommen später wieder.
  - [x] Orange mit Spinnenbeinen und Metallarm. Stand davor: `9b79f08`.
  - [x] Kritik („verdammt easy“, viel mehr Gegner, brutales Gemetzel, aber flüssig): 15 Gruppen statt 5, 25 Gegner je Kampf, bis 12 zugleich, greifen von selbst an, Anführer zäher (wartet auf seinen Test). Stand davor: `531b681`.
  - [x] Weiß mit Klingenarmen und Sprungbeinen (Villen, Kaskade, Nordstrand), eigene Kampfweise (wartet auf seinen Test). Stand davor: `5a94594`.
  - [x] Sein Wunsch zum Bunker: immer vor der Garage anfangen; Werkbank, dort wählt er, was im Gerät am Rücken steckt (Greifarme oder silberner Metallanzug mit rotem Arm, Kopf frei, mehr Leben, höher und weiter springen, Schläge und Tritte aus Fighting-Underground). Stand davor: `b9f612e`. Danach seine Wünsche: Anzug nach dem Kampf ganz voller Blut, stark genug für 20 zugleich, Töne dumpfer. Stand davor: `bfdcbf8`. Danach Hänger beim Kämpfen (kommen vom schnellen Tippen): Schlagen gedrückt halten, Regler, Anzeige nennt den Grund. Wartet auf seinen Test. Stand davor: `b861402`.
  - [x] Grafik Schritt 1 (sein Wunsch: gleicher Stil, aber extrem scharf und glatt wie eine animierte Serie): Knopf „Bild“ (Normal/Scharf/Glatt). Wartet auf seinen Test: welche Stufe bleibt flüssig? Stand davor: `011312a`.
  - [x] Kritik (zwei Videos): hängt beim Kämpfen noch, und er dreht sich beim Schlagen zur Kamera. Gemacht: ein Tipp = drei Schläge, Stocken beim Treffer fast weg, geschlagen wird in Stick-Richtung. Auf seinem iPhone lief „Glatt“ mit 1179 Zeilen bei 52–60 Bildern/s. Wartet auf seinen Test. Stand davor: `aa4dbdf`.
  - [x] Anzug rennt schnell (18 statt 6,6 m/s), sein Wunsch. Wartet auf seinen Test. Stand davor: `2472928`.
  - [ ] Klein: selten landet ein Schläger am Koloss (Ort wie `kampf.gd` WIE=arme SAAT=1) 8 m tiefer und bleibt übrig.
  - [ ] Grafik Schritt 2: Farben, Licht, weniger körnige Muster. Schritt 3: Figuren und Autos runder.
  - [ ] Weitere Teile für die Werkbank, wenn er welche nennt
  - [x] Grün mit Kettenhand und dem Halben (Altstadt, Innenstadt; packen einen fest, Beil, Vorschlaghammer, Schlagring, Pflastersteine). Wartet auf seinen Test. Stand davor: `b1607fe`.
  - [x] **Sein neuer Plan (Video 1.1., 16:12), ersetzt die 3/15 Gangs: EINE Gang, alle gleiche Farbe (Grün), in der ganzen Stadt, unterdrückt und quält die Bewohner, ich mache sie platt; Anführer bleiben in ihren Gegenden; viel mehr Gegner, dauernd kämpfen. Kampf und scharfe Grafik haben Vorrang, an anderem darf gespart werden.** Dazu: nur Halten ist schwach (machte alles platt), Wischen auf dem Schlagknopf = neuer Schlag ohne Abheben (gegen die Tipp-Hänger), Regler macht das Bild nicht mehr unnötig unscharf, Gegner springen über Zäune. Wartet auf seinen Test. Stand davor: `1e66cb0`.
  - [x] Sein Wunsch: Der Anzug kämpft mit einem **Katana**, einhändig rechts. Drei langsame Hiebe (breit, von oben, Sturmschnitt), zufällig, nicht spambar; Klinge und Rüstung werden passend blutig. **Kontern gibt es nirgends mehr**, dafür sind die Gegner stärker. Wartet auf seinen Test. Stand davor: `4234485`.
  - [x] Video vom Katana-Stand geprüft: Liegende und Kriechende steckten mit den Beinen in der Straße, die Rüstung wurde rosa statt blutig, Klinge und Spur waren kaum zu sehen. Behoben, wartet auf seinen Test. Stand davor: `bc189fc`. Die kurzen Hänger beim Tippen bleiben (iPhone).
  - [x] Sein Wunsch (Katana „hakt immer noch“): Der Anzug kämpft ganz anders, ohne Katana. **Rammen** (einfach durchrennen), **Einschlag** (in die Menge springen), **Packen und Werfen** (Knopf „Greifen“, dann „Werfen“). Nichts hält ihn mehr an. Wartet auf seinen Test. Stand davor: `2e94f99`. Nicht genommen: Klingenpeitsche, Stacheln. Danach (seine Bilder): Der Gepackte hängt jetzt am langen Arm, die Hand liegt richtig um den Hals.
  - [x] Sein Wunsch: dritter Anzug, der **Riesenanzug** (silber, kommt aus dem Rücken, Maske schließt sich; das Aussehen gefiel ihm: „Ja nehmen wir erstmal so“). Drei Meter groß, Fäuste fegen mehrere weg, hebt Autos hoch und nutzt sie als Keule oder wirft sie, rollt mit 24 m/s, verliert nach und nach Platten und fällt am Ende auseinander (40 s, dann hat ihn das Gerät neu gebaut; an der Werkbank sofort). Wartet auf seinen Test. Stand davor: `c625196`. Idee für später: schwarzer Klingenanzug.
  - [x] Kritik dazu: „läuft net so flüssig“, er soll genau wie der kleine Anzug aussehen (nur groß, mit Maske), gleiche Angriffe plus Autos packen, Rollen zum Fahren, und keine Platten verlieren. Umgebaut, kostet nur noch ein Drittel der Dreiecke von vorher. Wartet auf Test. Stand davor: `1e1f21a`.
  - [x] Sein Wunsch: den Großen ganz entfernen, der kleine Metallanzug bekommt die Maske und rennt Autos und Sachen um wie der Große. Wartet auf Test. Stand davor: `1c7b669`.
  - [ ] Später vielleicht: **Gegner spalten** (war für das Katana geplant). Fertige Schnitte an Hüfte, schräg durch die Brust und von oben nach unten; nicht jeder Gegner; Anführer verlieren zuerst ihr Metall.
  - [ ] Zeichen der Gang an den Wänden
- Vorschlag zum Anfangen: nur EIN Viertel mit drei Wellen, gemischten Gegnern und einem Boss.

## ERST SPÄTER, nur wenn er es sagt
- [ ] 7 Unterschlupf: geheime Höhle unter der Stadt, selbst gestaltbar
- [x] 8 Menschen (vorgezogen, er wollte sie vor den restlichen Vierteln): bis 40 in der Nähe, gehen auf Gehwegen und über Zebrastreifen, sitzen auf Bänken, verkaufen an Ständen, reden, telefonieren, staunen, rennen weg. Seine Wünsche: über sie laufen, packen, mit ihnen klettern (ein Arm hält, drei klettern), schlagen, werfen. Stand davor: `441ae50`.
- Ideen für Menschen: Stimmen (nur echte freie Aufnahmen), Hüte und Taschen, Arbeiter mit Werkzeug im Hafen.
- [x] 9 Verkehr (vorgezogen): bis 28 Autos in der Nähe (Limousine, Kombi, Geländewagen, Taxi, Lieferwagen, Pritsche), rechts, zwei Spuren, abbiegen mit Blinker, Ampeln in der Innenstadt, sonst Stoppschilder; bremsen vor Menschen, hupen, man kann auf dem Dach mitfahren. Menschen warten auf Grün. Wartet auf seinen Test. Stand davor: `5108392`.
- [x] Kritik (Video 30.12.): Schlagen ohne Greifarme neu gemacht (Deckung vor dem Kinn, echte Fäuste, Arm streckt sich, weiches Ende; danach keine Kritik mehr). Ursache: Haltungen wurden mit veralteten Knochenwerten berechnet (`posen.gd` `genau`). Wartet auf seinen Test. Stand davor: `98b640d`. Danach: Autos werfen und Schäden, dann Blut, dann Stadt.
- [x] Kritik (Bild 30.12.): zwischendurch kurz 29 Bilder/s. Gemacht: Zellen in Felder geteilt und leichtere Schatten (890.000 → 645.000 Dreiecke), Nachladen nur noch ein Nebenfaden und höchstens 2 ms je Bild, Autos rechnen weniger, `kern/regler.gd` senkt bei Bedarf Bildschärfe und Menschen, ohne hin und her zu springen. Anzeige zeigt „Rechnen“ (Prozessor) und „Stufe“. Ursache auf dem iPhone nicht sicher bewiesen: beim nächsten Ruckler sein Bild ansehen (Rechnen klein = Grafik oder Wärme). Wartet auf Test. Stand davor: `799fa49`.
- [x] Kritik (Bild): alle Menschen stehen komisch, vorderes Bein zappelt. Ursache: die Stand-Korrektur rechnete mit veralteten Knochen und tat nichts. Neu: `posen.gd` `ruhig()` (Füße flach unter der Hüfte), Schläge behalten den breiten Stand (`_kampf`), Füße setzen beim Anhalten weich auf (`fuesse.gd` `_hub`). Wartet auf Test. Stand davor: `6f3207f`.
- [x] Autos packen, werfen, kaputt machen: mit den Greifarmen packen (auch fahrende), tragen, damit klettern, werfen; Greifarm-Schlag schiebt sie weg, Faust macht eine Beule, Sprung aufs Dach drückt es ein, geworfene Müllcontainer auch. Dellen, Glasbruch, Haube und Türen springen auf, Stoßstangen und Räder fallen ab, Rauch. Verkehr wechselt vor Wracks die Spur. Wartet auf Test. Stand davor: `a86cba5`.
- [x] Starkes Hängen (Video 30.12., 18–40 Bilder/s beim Rennen): Es wurde beim Spielen dauernd nachgeladen. Jetzt Ladebalken am Anfang, danach nichts mehr. Rauch dicht vor der Kamera durchsichtig. Wartet auf Test. Stand davor: `65278db`. Falls es weiter hängt: im Video auf Rechnen/Zeichnen/Grafik schauen.
- [x] Feinschliff 2, Verkehr: Linksabbieger und Gegenverkehr fahren nie zugleich, am Stoppschild kommt der Längste zuerst, Autos sehen Fußgänger früher, Menschen laufen nicht in Autos, Autos weichen aus, wenn er auf der Straße steht (danach „weiter“). Stand davor: `9d31254`.
- [x] Feinschliff 3, Menschen: gehen um Bänke, Bäume, Tonnen und Hausecken herum, stehen nach vorn von der Bank auf, niemand läuft mehr oben auf Bänken („ansonsten top“). Stand davor: `06c4f1a`.
- [x] Kritik (Bilder 31.12.): Leute steckten in den Bänken. Sitz niedriger, Leute weiter vorn (`mensch.gd` „sitzen“, `moebel.gd` `bank`).
- [x] Feinschliff 4, Altstadt: Rückseiten mit Türen, Fensterläden, Fachwerk, Holzgalerien, Schuppen, Efeu; Höfe mit Brunnen, Gemüse, Wäsche, Weinlaube, Holzplatz, Stall (`stadt/althof.gd`). Wartet auf Test. Stand davor: `8311c53`.
- [x] Kritik (Bild 31.12.): hing auf dem Tisch unter der Weinlaube fest. Lauben höher, Bänke einzeln fest; steckt er doch einmal, setzt ihn `_loesen()` (`spieler.gd`) nach kurzem Drücken ins Freie. Sonst keine Kritik an der Altstadt.
- [x] Feinschliff 5, Wohnviertel: 7 Zaunarten, Vorgärten, Terrassen, 8 große und 6 kleine Gartenthemen (`stadt/wohngarten.gd`), Häuser mit Läden, Erker, Gauben, Hintertür, Solarplatten (`wohnblock.gd` `_details`); Becken platscht, Trampolin federt (`kern/garten.gd`), Gartenzwerg und Ball zum Werfen mit eigenen Tönen. Wartet auf Test. Stand davor: `839089c`.
- [x] Blut: Tropfen beim Treffer, Flecken an Boden und Wand, Lache unter Liegenden, Flecken auf Haut und Kleidung, Tropfspur beim Fliehen; trocknet und verschwindet nach 90 s. Wartet auf Test. Stand davor: `5fb9317`.
- [x] Ladebalken dauerte auf seinem iPhone 1–3 Minuten (Video 30.12.): Stadt liegt jetzt fertig gerechnet in `gebacken/` (24 MB). („Perfekt“)
- [x] Töne (30.12.): Springen, Landen, Faust, Greifarm, Werfen (je Material) und Unfall klingen verschieden; Menschen schreien mit eigener Stimme (Mann/Frau). Kritik 31.12.: Stimmen verstimmt, Männer mit Frauenschrei → neue Aufnahmen (8 Männer, u. a. Medieval Underground, 9 Frauen), nicht mehr verzerrt. Wartet auf Test. Stand davor: `b60417f`.
- [x] Feinschliff 1, freie Sicht: Masten, Stämme, Kisten, Bordwände zwischen Kamera und Figur lösen sich auf (danach „weiter“). Stand davor: `ece3148`.
- [ ] Weiter mit dem Feinschliff (er wählt), keine neuen Viertel.
- **Sein Auftrag vom 31.12. („Aufgabe nach Aufgabe, immer Bescheid sagen“), Reihenfolge:**
  - [x] A. („Perfekt“) Figur muskulös, ein bisschen wie Hulk, Hautfarbe wie jetzt, nicht ganz so riesig: `tools/figur/muskeln.gd` → `modelle/figuren/ich_netz.res` (`KRAFT=` macht mehr oder weniger), Größe und Schultern in `figuren/ich.gd`. Guter Stand: `97caa11`.
  - [x] B. Boden nimmt sichtbar Schaden beim Sprung aus großer Höhe (ab etwa 6 m), die Hauswand beim Sprung oder Ziehen dagegen (`kern/schaden.gd`). Fenster in der Nähe bekommen schon Risse. Nebenbei: Landungen auf der Straße wurden nie erkannt (kein Landeton), jetzt schon. („Es ist perfekt“) Guter Stand: `2919f3b`.
  - [x] C. Glasscheiben: Risse, Löcher und Scherben an allen Fenstern (Läden, Hochhäuser, Altstadt, Wohnhäuser), wenn Kisten, Bälle, Menschen, Autos, Faust oder Greifarm treffen (`schaden.wurf()`), je fester, desto größer. Eigene Töne `glas_sprung`, `glas_bruch`. Wartet auf Test. Stand davor: `2919f3b`.
  - [x] D. (siehe Inselplan 5) Menschen haben begrenzt Leben und können sterben.
  - [x] E. (siehe Inselplan 5) Knochenbrüche: gegen etwas geworfen humpeln sie oder halten sich den Arm.
  - [ ] F. Autos: Fahrer sitzt drin, Scheiben durchsichtig, innen Sitze und Lenkrad.
- **Seine neue Reihenfolge (31.12., ersetzt „keine neuen Viertel“), immer eins, dann melden:**
  - [x] 1. Armenviertel am Hügel (Süden, wie Plattenbau in Osteuropa und Medinghoven): 10 Grundstücke in `stadt/siedlung.gd`, vermüllt, Leute hocken, kauern, trinken, rauchen, liegen herum, Feuertonnen (danach gleich Bunker gewünscht, keine Kritik; auf seinem Bild 59 Bilder/s). Kritik davor: **keine Kopfbedeckungen** (Kappen, Kapuzen, Mützen, Tücher), sind raus. Stand davor: `aa453c2`.
  - [x] 2. Sein Bunker (31.12. vorgezogen): rote Garage Nr. 7 in der hinteren Garagenreihe, nur er hat den Schlüssel. Innen normal eingerichtet; ist das Tor von innen zu, fährt der Boden als Aufzug hinunter in eine große kahle Halle (32 x 44 m, `kern/bunker.gd`). **Aussehen und Einrichtung bestimmt er später, nichts vorgreifen.** („Perfekt“) Stand davor: `ae73f7c`.
  - [x] Kritik (Bild 31.12.): griff durch Garagendächer, Fassdeckel flackerte. Greifen, Schlagen und Tragen gehen nicht mehr durch Wände, Decken und breite Zäune (`erreichbar()`, `_mit_platz()` in `greifarme.gd`), ganze Karte geprüft (`tools/greifen.gd`). Keine weitere Kritik. Stand davor: `8258a4f`.
  - [x] Kritik (Bild 31.12.): beim Fahren mit dem Aufzug war eine Wiese im Schacht (Platte vom Stadtrand unter dem Hügel). Jetzt ist auch der Stadtrand (`rand` in `spiel.gd`) im Bunker unsichtbar; dazu selten: beim Klettern im Bunker durch die Decke geschleudert (`_dachstrahl()`), beim Fahren dicht an der Wand in die Schachtwand gesetzt (`pruefe_wand()`). Aufzug sonst „perfekt“. („Perfekt“) Stand davor: `1429e07`.
  - [x] 3. Reichenviertel am Hügel im Norden: 10 Grundstücke mit Villen, Schloss, Tennisclub, Poolparty, Golfgarten, Hubschrauber; Palmen, Sportwagen, reiche Leute, eigene Töne; großer Schriftzug „TOWN“ oben. Dabei die Ferne sparsamer gemacht (halb so viele Dreiecke beim Blick vom Hügel). Wartet auf Test. Stand davor: `092b400`. Der untere Garten der Zelle (2, -4) hat für die Leute keine Verbindung zum Haus oben (nur Treppe).
  - [x] Kritik (Bilder 31.12.): Äste flogen neben dem Baum; am Rohbau fehlten Stützen an den Treppen-Ecken, Stützen waren je Etage durchgeschnitten, Stufen schwebten. Behoben (`siedlung.gd` `_ast`, `_lauf`, `_rohbau`).
  - [x] 4. Beide Hügel bis zum Meer (Beispielbilder gefielen ihm, nur ohne Wiesen am Fluss): 4 neue Grundstücke (2 Villen, Hotel, 2 Plattenbau-Höfe), Schlucht mit 2 hohen Brücken, Strand mit Seebrücke und Riesenrad, Schrottstrand mit Wrack. Wartet auf Test. Stand davor: `21248e3`.
    Danach weiter, keine Kritik.
- **Sein neuer Plan: Die Welt wird eine INSEL. Diese 8 Aufgaben gelten jetzt (ersetzen alles Ältere), immer eine, dann melden:**
  - [x] 1. Armenviertel erweitert: der „Koloss“ neben der Altstadt (Südwesten, `stadt/koloss.gd`): riesiger Blockbau wie Chorweiler / Tours Nuages, eine Stadt in einem Block. Grenzmauer mit Tor, Loch, Stacheldraht und Wachtürmen; neues Südtor in der Altstadt; Freitreppe, Garagen, Halbkreis aus 11 Häusern, 4 Wolkentürme, Hochweg, Bolzplatz, Läden, Boxclub, Heizwerk; eigene Töne. Wartet auf Test. Stand davor: `82fc257`.
  - [x] Kritik zu 1 (Video 31.12.): an den Enden der Garagen fehlten Seitenwände (Blick und Weg unter die Karte), die Betonwand darüber saß 5 m zu weit hinten. Behoben; ganze Karte mit neuem `tools/durchsehen.gd` geprüft. Dazu sein Wunsch: glatte Betonwand mit Riesen-Graffiti über Hoffnungslosigkeit („KEINER HÖRT UNS“, „HOFFNUNGSLOS“, 224 m lang). Wartet auf Test. Stand davor: `8f49a58`.
  - [x] Kritik zu den Balkonen (Video 31.12.): Schüsseln schwebten, Tücher waren Platten in der Luft, man fiel durch Balkone. Behoben auf der ganzen Karte (Koloss, Armenviertel, Hochhäuser, Feuerleitern, Rathaus, Hotel, Vordächer); mit den Armen kommt man über die Brüstung hinaus. Neues Werkzeug `tools/balkone.gd`. Stand davor: `d38b2ec`.
  - [x] 2. Reichenviertel erweitert: die „Kaskade“ neben der Altstadt (`stadt/kaskade.gd`): drei Ebenen mit Bogengängen und Läden, große Freitreppe mit Wasserfall, Casino, Skybar, Rosengarten, Schach; dahinter Irrgarten mit Residenz und Terrassenhaus. Wartet auf Test (zusammen mit der Insel hochgeladen). Stand davor: `af95710`.
  - ~~3. Gefängnis, Polizei, Feuerwehr, Flughafen hinter der Altstadt~~: von ihm gestrichen (31.12.). Nicht bauen.
  - [x] 4. Alles Land drumherum weg: die Welt ist eine Insel (`stadt/kueste.gd`, `kern/seefahrt.gd`). Wartet auf Test. Stand davor: `af95710`. Seine Wünsche (31.12.):
    - Rundherum überall Strand, nur am Hafen nicht. Danach nur noch Meer.
    - Strand und Übergang ins Meer passen jeweils zur Gegend dahinter (Armenviertel, Reichenviertel, Altstadt, Stadt, Wohnviertel).
    - Ab und zu fährt draußen ein Schiff vorbei oder Ähnliches. Es darf nie so aussehen, als wäre die Karte dort zu Ende. Es soll seriös (echt) wirken.
    - Neues bekommt gleich eigene Töne.
  - [x] 5. Menschen bekommen Leben (können sterben), Autos explodieren bei zu viel Schaden. Sein Zusatz: „mehr Gore“, Knochenbrüche, Körper können platzen, echte Reaktionen. Gebaut: Leben, Brüche (halten sich den Arm, humpeln, kriechen), schlaffe Tote, abgerissene Teile, Zerplatzen, brennende und explodierende Autos mit Kettenreaktion, 7 neue Töne. Wartet auf Test. Stand davor: `ee947a0`.
  - [x] Kritik zu 5 (Video 31.12.): nach der Explosion flimmerten lose Teile (sie zitterten und kreiselten am Boden). Behoben mit `kern/ruhe.gd`. Wartet auf Test. Stand davor: `8079a08`.
  - [x] Kritik zu 5 (Video 31.12.): Blut am kaputten Fenster flackerte (gleich tief wie das Glasloch), Flammen am getragenen Auto zappelten (Muster hing am Ort, 40 cm Verzug). Behoben. Wartet auf Test. Stand davor: `c380aba`.
  - [x] 6. Gebäude begehbar, Viertel für Viertel, zuerst das Armenviertel.
  - [x] Seine Frage (Video 01.01. abends): kommt das Hängen von zu vielen Leuten? Ja, vom Rechnen, nicht vom Grafikchip. Behoben: 30-Bilder-Falle (`kern/gleichtakt.gd`), frische Tote, Gedränge, Teile billiger. Gegner-Zahl gleich gelassen. Reicht es nicht: höchstens 12 statt 18 zugleich (ihn vorher fragen). Wartet auf seinen Test. Stand davor: `c8b274d`. Klein, noch offen: beim Betreten des Bunkers wird ab und zu 1–2 Mal neu übersetzt (war vorher schon so).
    - [x] Armenviertel und Koloss: 68 Treppenhäuser bis aufs Dach, auf jedem Stock Wohnungen (7 Arten), Türen auf, zu oder eintreten, Bewohner; Kiosk, Wettbüro, Spielhalle, Getränkeladen. Stand davor: `7a70705`. Getestet: „An sich ist es top“. Behoben: Leute steckten in den Sofas, Flackern an Stufen, Zetteln und Schmierereien, flackernder Sonnenstrich im Hof vom Koloss (offene Hausseiten).
    - **Seine Entscheidung (31.12.): nicht zu viel begehbar machen („unnötiger Schnickschnack“).** Nur noch:
    - [x] Häuser im Reichenviertel: 9 Villen begehbar (zwei Stockwerke, Küche, Kamin, Billard, Bad, Tresor; Partyhaus mit DJ, Clubhaus mit Bar und Fitness), Haustür und Glastüren gehen von selbst auf, eigene Töne. Wartet auf Test. Stand davor: `798bbfc`.
    - [x] Hochhäuser: **nur Läden** (seine Entscheidung). 46 Läden, je Hochhaus einer: Bäckerei, Café, Pizzeria, Buchladen, Schuhladen, Frisör; Tür geht von selbst auf, eigene Töne. Einfach gehalten. Wartet auf Test. Stand davor: `c60b551`.
    - [ ] Irgendwann später (sein Wunsch): die Läden weiter ausbauen.
  - **Kämpfen, in Stufen** (immer nur die nächste, wenn er es sagt):
    - [x] Schlägergruppen auf der ganzen Karte, wehren sich nur, wenn ich sie angreife (sein Wunsch). Dazu mein Lebensbalken. Wartet auf Test. Stand davor: `cd218f1`.
    - [ ] Polizei, Spezialeinheit, Militär, Endgegner: nur Vorschlag, noch nicht bestellt.
  - [ ] 7. Neue Outfits.
  - [ ] 8. Seinen Bunker ausbauen, Feinarbeit, alles perfekt machen. Wie, besprechen wir, wenn es so weit ist.
  - Noch aus älteren Listen offen: Fahrer und Innenraum in Autos (F), Missionen, Knopf „Probe“ ausbauen.
- Gemerkt für später (31.12.): in Läden und Gebäude hineingehen, Unterschlupf, andere Outfits.
- Offen, sehr selten (etwa 1 von 6 Härtetests in der Altstadt): beim Klettern um eine Ecke springt die Figur 3–4 m weit.
- [ ] 10 Missionen. Ob er gut oder böse ist, entscheidet er dann.

- [ ] Seine Wünsche dazu: in Läden hineingehen; Autos bekommen Schaden (Würfe, Draufspringen); Boden bricht auf bei Sprung aus großer Höhe; andere Outfits; Menschen und Verkehr müssen Sinn ergeben, nicht nur dastehen.

## Gute Stände
- `eadb161`: Aufgabe 1 („soweit ganz gut“)
- `8e52528`: Aufgabe 3 („Das ist top“)
- `3301b42`: Aufgabe 4, Aussehen der Figur („Diese Figur einbauen“)
- `5e69ad6`: Aufgabe 5 („An sich perfekt“, danach „weiter“), Stand vor dem Fluss
- `c9001fe`: Flussviertel („alles perfekt“)
- `a27ab08`: Altstadt, Dächer begehbar (danach „weiter“), Stand vor dem Hafen
- `441ae50`: Hafen (danach „weiter mit Menschen“, keine Kritik), Stand vor den Menschen
- `b60417f`: Autos, Blut, schnelles Laden („Perfekt“), Stand vor den neuen Tönen
- `ece3148`: Töne und neue Stimmen (danach „weiter“), Stand vor dem Feinschliff
- `8311c53`: Feinschliff 1–3 („ansonsten ist es top“), Stand vor den Altstadt-Höfen
- `5108392`: Menschen (danach „weiter mit den Autos“, keine Kritik außer dem Schlag), Stand vor den Autos
- `97caa11`: muskulöse Figur („Perfekt“), Stand vor dem Schaden an Boden und Wand
- `2919f3b`: Schaden an Boden und Hauswand („Es ist perfekt“), Stand vor den Glasscheiben
- `7a70705`: Verletzungen, Explosionen, Blut ohne Flimmern (danach „weiter mit den Gebäuden im Armenviertel“)
- `b567b85`: Häuser zu, Kämpfe mit Kontern, Tritt, Rammen („Perfekt für den Anfang“), Stand vor den Gangs
- `798bbfc`: Sofas, Flackern und Schatten in den Häusern behoben (danach „Weiter“, keine Kritik)
- `10e20a6`: Häuser im Armenviertel und Koloss begehbar („An sich ist es top“)
- `c60b551`: Villen begehbar (keine Kritik), Stand vor den Läden in den Hochhäusern
- `cd218f1`: Läden in den Hochhäusern (keine Kritik), Stand vor den Schlägern

## Teile aus meinen anderen Projekten
Er will, dass Passendes übernommen oder umgebaut wird (nur lesen, dort nichts ändern). Jeweils erst bei der Aufgabe:
- Aufgabe 3 (drin): Blätter, Texturen, Schrift, Stadtgeräusch, Schritte aus Trailerpark.
- Aufgabe 4: Frisuren, Tattoo-Technik (für die Schminke), Kleidung aus Fighting-Underground (MakeHuman, CC0; ist three.js, muss umgebaut werden).
- Aufgabe 5: Greifarme aus Trailerpark (`figuren/greifarme.gd`), Arm-Geräusche.
- Aufgabe 6: Ideen aus Trailerpark „Gesamtauftrag“ (Höfe, Gassen, keine leeren Flächen, jedes Viertel eigene Farben).
- Aufgabe 7: Möbel aus den Quaternius-Paketen (Google Drive, CC0).
- Aufgabe 8/9: Figuren und Autos aus den Quaternius-Paketen; Motorgeräusche aus Trailerpark/Ride.
- Aufgabe 10: Trefferklänge aus Fighting-Underground und Medieval-Underground (dort Lizenzen prüfen).
- `ae73f7c`: Armenviertel (keine Kritik), Stand vor dem Bunker
- `092b400`: Bunker, Aufzug und Greifen („Perfekt“), Stand vor dem Reichenviertel
- `ee947a0`: Kaskade und Insel (danach weiter, keine Kritik), Stand vor den Verletzungen
- `21248e3`: Reichenviertel (keine Kritik), Stand vor den Hügeln bis zum Meer
- `82fc257`: Hügel bis zum Meer (keine Kritik), Stand vor dem Koloss
- `af95710`: Koloss und Balkone (danach „weiter mit dem Reichenviertel“, keine Kritik), Stand vor Kaskade und Insel
