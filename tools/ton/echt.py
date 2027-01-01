"""Schlaege, Spruenge und Aufprall aus echten Aufnahmen (alles CC0, Quellen in ton/QUELLEN.md).
Jede Sorte bekommt einen eigenen Klang: Dauer, Hoehe und Material sind verschieden. Der iPhone-Lautsprecher
gibt unter etwa 200 Hz fast nichts wieder, deshalb wird dort weggenommen und in der Mitte betont.
python3 tools/ton/echt.py GSE   (Stimmen: stimmen.py)
  GSE = entpacktes npm-Paket game-sound-effects 0.2.6 (.../package/public/sounds)"""
import os, subprocess, sys, tempfile, wave
import numpy as np

R = 44100
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "ton")
G = sys.argv[1]
I = G + "/impact-sounds/impact"


def lies(f):
    if not os.path.exists(f):
        sys.exit("fehlt: " + f)
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
    a = np.flatnonzero(np.abs(x) > 0.03 * np.abs(x).max())      # Stille vorn weg
    return x[max(0, a[0] - 60):]


def band(x, tief=0.0, hoch=0.0, betont=None):
    """tief: darunter weg, hoch: darueber weg, betont: (Hz, Breite in Oktaven, Faktor)"""
    n = len(x) * 2
    s = np.fft.rfft(x, n)
    f = np.fft.rfftfreq(n, 1 / R) + 1e-3
    if tief:
        s /= np.sqrt(1 + (tief / f) ** 4)
    if hoch:
        s /= np.sqrt(1 + (f / hoch) ** 4)
    if betont:
        s *= 1 + (betont[2] - 1) * np.exp(-(np.log2(f / betont[0]) / betont[1]) ** 2)
    return np.fft.irfft(s, n)[:len(x)]


def tempo(x, k):
    """k > 1 = hoeher und kuerzer"""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def norm(x):
    return x / (np.abs(x).max() + 1e-9)


def rau(x, k):
    """Saettigung: tiefe Schlaege bekommen Obertoene, die auch kleine Lautsprecher schaffen"""
    return np.tanh(norm(x) * k)


def mix(dauer, *teile):
    """teile: (Ton, Staerke, Beginn in s)"""
    x = np.zeros(int(R * dauer))
    for t, st, ab in teile:
        o = int(R * ab)
        t = t[:len(x) - o]
        x[o:o + len(t)] += norm(t) * st
    return x


def luft(dauer, von, bis, spitze, z):
    """Luftzug: Rauschen, dessen Hoehe von -> bis wandert (kein echter Ton, nur Beimischung)"""
    n = int(R * dauer)
    u = np.arange(n) / n
    x = z.standard_normal(n)
    aus, y1, y2 = np.zeros(n), 0.0, 0.0
    f = von * (bis / von) ** u
    k = 2 * np.sin(np.pi * f / R)
    for i in range(n):                    # wandernder Bandpass
        y1 += k[i] * y2
        y2 += k[i] * (x[i] - y1 - 0.9 * y2)
        aus[i] = y2
    h = np.where(u < spitze, u / spitze, (1 - u) / (1 - spitze)) ** 1.6
    return aus * h


def gedaempft(x, hoch):
    """steil gedaempft: ueber "hoch" bleibt fast nichts uebrig"""
    return band(band(band(x, 205, hoch), 0, hoch * 1.1), 0, hoch * 1.2)


def nur_anschlag(x, s):
    """nur der Anschlag, kein Nachklingen (s = Sekunden bis auf ein Drittel)"""
    return x * np.exp(-np.arange(len(x)) / R / s)


NUR = os.environ.get("NUR", "").split(",")         # NUR=wand_krach schreibt nur diese


def schreibe(name, x, spitze=0.8, aus=0.3):
    if NUR != [""] and name.rsplit("_", 1)[0] not in NUR:
        return
    x = band(band(x, 190), 190)            # unter 190 Hz hoert man auf dem iPhone nichts, es kostet nur Lautstaerke
    n = int(R * 0.002)
    x[:n] *= np.linspace(0, 1, n)
    m = int(len(x) * aus)
    x[-m:] *= np.linspace(1, 0, m) ** 1.5
    x = norm(x)
    x = norm(x) * spitze
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        w = wave.open(f, "wb")
        w.setparams((1, 2, R, 0, "NONE", ""))
        w.writeframes((x * 32767).astype("<i2").tobytes())
        w.close()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", os.path.join(ZIEL, name + ".ogg")], check=True)
    sp = np.abs(np.fft.rfft(x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1 / R)
    print("%-22s %.2f s  Schwerpunkt %4d Hz  unter 200 Hz %3d %%  laut %3d dB" % (name, len(x) / R, (sp * fr).sum() / sp.sum(), 100 * sp[fr < 200].sum() / sp.sum(), 20 * np.log10(x.std())))


z = np.random.default_rng(5)
for i in range(3):
    n = i + 1
    stoff = band(lies("%s/rpg-audio/cloth%d.mp3" % (G, [2, 3, 4][i])), 350, 5000)
    schuh = band(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, i)), 200, 4500)
    # Sprung: Schuh stoesst ab, Stoff und Luft gehen nach oben - leicht, ohne Schlag
    schreibe("sprung_%d" % n, mix(0.30, (schuh, 0.45, 0.0), (stoff, 0.6, 0.01), (luft(0.28, 500 + 60 * i, 2100, 0.35, z), 0.8, 0.01)), 0.6, 0.5)
    # Landung: beide Schuhe kurz nacheinander, dumpfer Koerper dahinter
    schuh2 = band(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, i + 2)), 280, 3400)
    dumpf = band(rau(lies("%sSoft_heavy_00%d.mp3" % (I, i)), 5), 220, 1000)
    schreibe("landung_%d" % n, mix(0.26, (tempo(schuh2, 0.85), 1.0, 0.0), (tempo(schuh, 0.9), 0.7, 0.035 + 0.01 * i), (dumpf, 0.8, 0.0)), 0.75, 0.5)
    # Ausholen: Luftzug, faellt ab
    schreibe("wusch_%d" % n, luft(0.20 + 0.03 * i, 1700 - 150 * i, 480, 0.55, z), 0.6, 0.2)
    # Koerper faellt: weich, lang, Stoff schleift nach
    fall = band(rau(lies("%sSoft_heavy_00%d.mp3" % (I, i + 1)), 6), 220, 1200, (400, 0.8, 2.5))
    leder = band(lies(G + "/rpg-audio/dropLeather.mp3"), 200, 2500)
    schreibe("koerper_%d" % n, mix(0.42, (fall, 1.0, 0.0), (tempo(leder, 0.85 + 0.12 * i), 0.55, 0.02), (stoff, 0.3, 0.12)), 0.8, 0.5)
    # Holzkiste: Brett kracht, Splitter
    brett = band(lies("%sPlank_medium_00%d.mp3" % (I, [0, 3, 4][i])), 250, 6000, (900, 1.0, 2.5))
    holz = band(rau(lies("%sWood_heavy_00%d.mp3" % (I, i)), 4), 320, 2500)
    ast = band(lies("%s/opengameart/twig_snap-%d.mp3" % (G, 1 + i % 2)), 700, 6000)
    schreibe("holz_krach_%d" % n, mix(0.40, (brett, 1.0, 0.0), (holz, 0.8, 0.0), (ast, 0.45, 0.05 + 0.02 * i)), 0.8, 0.4)
    # Muelleimer, Zeitungskasten: duennes Blech, scheppert kurz nach (nicht hell)
    dose = band(lies("%sTin_medium_00%d.mp3" % (I, [0, 3, 4][i])), 250, 3200)
    platte = band(lies("%sPlate_medium_00%d.mp3" % (I, i)), 250, 2600)
    schreibe("blech_mittel_%d" % n, mix(0.42, (platte, 1.0, 0.0), (dose, 0.8, 0.0), (dose, 0.45, 0.09 + 0.02 * i), (tempo(dose, 1.12), 0.25, 0.17 + 0.03 * i)), 0.75, 0.5)
    # Haustonne: hohles Plastik, dumpfer Plopp statt Blech
    plaste = band(lies(G + "/opengameart/plastic-2.mp3"), 300, 3000)
    schreibe("plastik_%d" % n, mix(0.34, (tempo(dumpf, 1.5 + 0.12 * i), 1.0, 0.0), (tempo(plaste, 0.75 + 0.08 * i), 0.7, 0.0), (tempo(dumpf, 1.7), 0.4, 0.11 + 0.02 * i)), 0.8, 0.5)
    # Container, Fass: grosser hohler Koerper
    hohl = band(lies("%s/opengameart/clang-%d.mp3" % (G, i + 1)), 180, 1800, (420, 0.8, 2.0))
    schwer = band(rau(lies("%sPlate_heavy_00%d.mp3" % (I, [0, 2, 4][i])), 3), 180, 2200)
    schreibe("blech_schwer_%d" % n, mix(0.85, (schwer, 1.0, 0.0), (tempo(hohl, 0.8), 0.9, 0.0)), 0.85, 0.6)
    # Beule: Blech gibt nach, ganz kurz und trocken
    knack = band(lies("%sMetal_medium_00%d.mp3" % (I, [0, 1, 3][i])), 300, 2600)
    schreibe("beule_%d" % n, mix(0.24, (tempo(schwer, 0.9), 1.0, 0.0), (tempo(knack, 0.7), 0.55, 0.008), (dose, 0.3, 0.05)), 0.8, 0.5)
    # Unfall: Aufprall, Blech reisst, Teile fallen nach
    unfall = band(lies("%s/opengameart/car_crash-%d.mp3" % (G, 1 + i % 2)), 200, 6000, (700, 1.2, 1.8))
    schreibe("crash_%d" % n, mix(1.25, (tempo(unfall, [1.0, 1.0, 0.86][i]), 1.0, 0.0), (schwer, 0.8, 0.0), (rau(hohl, 2), 0.35, 0.02), (dose, 0.18, 0.34 + 0.05 * i), (platte, 0.14, 0.55 + 0.06 * i)), 0.9, 0.5)
    # Greifarm trifft: Metallfaust, schwer und satt
    faust = rau(lies("%sPunch_heavy_00%d.mp3" % (I, i)), 7)
    metall = band(lies("%sMetal_heavy_00%d.mp3" % (I, [0, 1, 3][i])), 200, 1700)
    schreibe("pranke_%d" % n, mix(0.40, (band(faust, 150, 1500, (320, 0.8, 2.5)), 1.0, 0.0), (tempo(metall, 0.75), 0.6, 0.0), (tempo(leder, 0.7), 0.35, 0.03)), 0.9, 0.5)
    # Boden bricht auf: satter Schlag, Stein reisst, Brocken fallen lange nach
    stein = [band(lies("%sMining_00%d.mp3" % (I, (i + j) % 5)), 200, 3000) for j in range(4)]
    wucht = band(rau(lies("%s/sci-fi-sounds/explosionCrunch_00%d.mp3" % (G, i)), 3), 200, 1500, (330, 0.9, 2.2))
    schreibe("boden_krach_%d" % n, mix(1.15, (wucht, 1.0, 0.0), (tempo(stein[0], 0.62), 0.9, 0.0), (tempo(stein[1], 0.75), 0.4, 0.12), (tempo(stein[2], 0.95), 0.26, 0.3 + 0.03 * i), (tempo(stein[3], 1.1), 0.16, 0.48), (tempo(stein[1], 1.2), 0.1, 0.66 + 0.04 * i)), 0.9, 0.5)
    # Hauswand: kuerzer und trockener, Putz und Ziegel broeckeln
    kies = band(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, i + 1)), 500, 5000)
    schreibe("wand_krach_%d" % n, mix(0.75, (tempo(stein[1], 0.8), 1.0, 0.0), (dumpf, 0.8, 0.0), (tempo(stein[3], 1.15), 0.35, 0.09), (tempo(kies, 1.2), 0.4, 0.17), (tempo(kies, 1.4), 0.3, 0.28 + 0.02 * i), (tempo(stein[0], 1.4), 0.14, 0.4)), 0.85, 0.5)
    # Fenster: ein Sprung (trockenes Knacken) und ein Bruch (Schlag, Scherben fallen nach) - nie hell klingelnd
    schlag = band(lies("%sGlass_heavy_00%d.mp3" % (I, i)), 250, 3200, (700, 0.9, 2.0))
    knick = band(lies("%s/opengameart/twig_snap-%d.mp3" % (G, 1 + i % 2)), 600, 4500)
    scherben = [band(lies("%sGlass_medium_00%d.mp3" % (I, (i + j) % 5)), 350, 3400) for j in range(3)]
    schreibe("glas_sprung_%d" % n, mix(0.42, (tempo(schlag, 1.15), 0.9, 0.0), (knick, 0.7, 0.004), (tempo(knick, 1.25), 0.4, 0.07 + 0.02 * i), (tempo(knick, 0.9), 0.25, 0.16)), 0.75, 0.5)
    schreibe("glas_bruch_%d" % n, mix(1.0, (tempo(schlag, 0.78), 1.0, 0.0), (dumpf, 0.6, 0.0), (tempo(scherben[0], 0.85), 0.7, 0.03), (tempo(scherben[1], 0.8), 0.45, 0.14), (tempo(scherben[2], 0.95), 0.3, 0.27 + 0.03 * i), (tempo(scherben[0], 1.0), 0.18, 0.42), (tempo(scherben[1], 0.92), 0.1, 0.58)), 0.85, 0.5)
# Faust: kurz, trocken, mit Klatscher
klatsch = band(lies(G + "/opengameart/slap-1.mp3"), 500, 4000)
for i in range(4):
    f = band(rau(lies("%sPunch_medium_00%d.mp3" % (I, i)), 6), 200, 2600, (520, 0.8, 2.5))
    schreibe("hieb_%d" % (i + 1), mix(0.19, (f, 1.0, 0.0), (tempo(klatsch, 0.8 + 0.08 * i), 0.5, 0.002)), 0.85, 0.5)
# Armenviertel: Feuertonne (laeuft im Kreis), Hund in der Ferne, Schluck, Ruelpser, Feuerzeug
glut = band(lies(G + "/opengameart/campfire-1.mp3"), 250, 5500, (900, 1.5, 1.6))[:int(R * 13.5)]
glut = np.tanh(norm(glut) * 4)                       # Knacken baendigen, Rauschen hoerbar
u = int(R * 1.5)
kreis = glut[:-u].copy()
kreis[:u] = kreis[:u] * np.sqrt(np.linspace(0, 1, u)) + glut[-u:] * np.sqrt(np.linspace(1, 0, u))
schreibe("feuer_1", kreis, 0.7, 0.0005)
for i in range(3):
    n = i + 1
    hund = [band(lies("%s/opengameart/dog-%d.mp3" % (G, 1 + (i + j) % 5)), 250, 2600) for j in range(3)]
    hall = mix(1.9, *[(tempo(h, 0.86 + 0.05 * i), 1.0 - 0.15 * j, [0.0, 0.42, 0.95 + 0.1 * i][j]) for j, h in enumerate(hund)])
    echo = band(hall, 300, 1500)
    schreibe("bellen_%d" % n, mix(2.5, (hall, 1.0, 0.0), (echo, 0.35, 0.19), (echo, 0.18, 0.41)), 0.8, 0.3)
    schreibe("ruelps_%d" % n, band(lies("%s/freesound/burp-%d.mp3" % (G, n))[:int(R * 1.3)], 200, 3500), 0.7, 0.3)
for i in range(2):
    schreibe("schluck_%d" % (i + 1), mix(1.15, *[(band(lies("%s/opengameart/drink-%d.mp3" % (G, [2, 4, 5][(i + j) % 3])), 220, 3000), 0.9, 0.36 * j) for j in range(3)]), 0.6, 0.3)
    schreibe("feuerzeug_%d" % (i + 1), band(lies("%s/freesound/lighter-%d.mp3" % (G, i + 3)), 300, 1500), 0.55, 0.4)
# Bunker: Schluessel im Schloss, Garagentor auf und zu, Aufzug (laeuft im Kreis), Aufzug haelt, Lueftung unten (im Kreis)
def rund(x, dauer, u=0.8):
    """Schleife ohne Naht: Ende und Anfang ueberblenden"""
    u = int(R * u)
    x = x[:int(R * dauer) + u]
    k = x[:-u].copy()
    k[:u] = k[:u] * np.sqrt(np.linspace(0, 1, u)) + x[-u:] * np.sqrt(np.linspace(1, 0, u))
    return k


riegel = band(rau(lies(I + "Metal_heavy_001.mp3"), 3), 220, 1500)
klack = band(lies(G + "/rpg-audio/metalLatch.mp3"), 300, 2600)
for i in range(2):
    schreibe("schloss_%d" % (i + 1), mix(0.62, (band(lies("%s/opengameart/unlock-%d.mp3" % (G, 2 + i)), 350, 3600), 0.9, 0.0), (tempo(klack, 0.8), 0.7, 0.34)), 0.6, 0.3)
rollt = lies(G + "/freesound/gate-2.mp3")
rollt = band(np.tanh(norm(rollt) * 2.5), 230, 2200, (600, 1.2, 1.6))
schreibe("tor_auf_1", mix(1.7, (rollt, 0.8, 0.0), (tempo(riegel, 1.2), 0.5, 1.4)), 0.7, 0.2)
schreibe("tor_zu_1", mix(1.65, (tempo(rollt, 0.88), 0.8, 0.0), (tempo(riegel, 1.3), 0.35, 0.03)), 0.7, 0.2)
halt = band(rau(lies(I + "Plate_heavy_002.mp3"), 4), 210, 1300, (380, 0.9, 2.0))
schreibe("aufzug_halt_1", mix(0.8, (halt, 1.0, 0.0), (tempo(riegel, 0.8), 0.5, 0.05), (tempo(klack, 0.6), 0.25, 0.3)), 0.85, 0.5)
werk = rau(lies(G + "/sci-fi-sounds/spaceEngineLow_001.mp3"), 6)
brumm = band(werk, 220, 900, (330, 0.7, 2.0))
schreibe("aufzug_1", rund(norm(brumm) + 0.25 * norm(band(tempo(np.tile(werk, 2), 1.7), 500, 1800))[:len(brumm)], 3.9), 0.6, 0.0005)
wind = band(np.random.default_rng(9).standard_normal(int(R * 7)), 260, 520)
schreibe("bunker_1", rund(norm(wind) + 0.5 * norm(np.tile(band(werk, 230, 420), 2))[:len(wind)], 6.0), 0.5, 0.0005)

# Reichenviertel: Springbrunnen und Party (laufen im Kreis), Voegel, Sportwagen
fluss = band(lies(G + "/opengameart/water_flow-2.mp3"), 300, 3800)
quirl = band(tempo(np.tile(lies(G + "/opengameart/water_flow-3.mp3"), 2), 1.3), 500, 3000)
schreibe("brunnen_1", rund(np.tanh(norm(fluss) * 2.5) + 0.5 * norm(quirl)[:len(fluss)], 7.0, 1.2), 0.5, 0.0005)
for i in range(3):
    v = band(tempo(lies("%s/opengameart/bird-%d.mp3" % (G, [1, 3, 5][i])), 0.82), 500, 2600)
    schreibe("vogel_%d" % (i + 1), v[:int(R * 2.6)], 0.4, 0.3)


def party():
    """Tanzmusik wie von nebenan: selbst gerechnet, 122 Schlaege je Minute, vier Takte, gedaempft"""
    schlag = 60 / 122
    n = int(R * schlag * 16)
    x = np.zeros(n)
    rau_ = np.random.default_rng(4)

    def dazu(t, ton, st):
        o = int(R * t) % n
        m = np.arange(len(ton))
        np.add.at(x, (o + m) % n, ton * st)
    t = np.arange(int(R * 0.22)) / R
    kick = np.tanh(4 * np.sin(2 * np.pi * (95 * t + 9 * (1 - np.exp(-t * 28)))) * np.exp(-t * 13))
    t2 = np.arange(int(R * 0.05)) / R
    hat = rau_.standard_normal(len(t2)) * np.exp(-t2 * 90)
    klat = rau_.standard_normal(int(R * 0.12)) * np.exp(-np.arange(int(R * 0.12)) / R * 34)
    for b in range(16):
        dazu(b * schlag, kick, 1.0)
        dazu((b + 0.5) * schlag, hat, 0.12)
        if b % 2:
            dazu(b * schlag, klat, 0.22)
    grund = [220.0, 174.6, 261.6, 196.0]            # a, f, c, g
    for takt in range(4):
        g = grund[takt]
        for k in [0.5, 1.5, 2.5, 3.25, 3.5]:
            t3 = np.arange(int(R * 0.2)) / R
            bass = np.tanh(2.5 * np.sin(2 * np.pi * g / 2 * t3)) * np.exp(-t3 * 9)
            dazu((takt * 4 + k) * schlag, bass, 0.5)
        moll = takt == 0
        for k in [0.0, 0.75, 1.5, 2.75]:
            t4 = np.arange(int(R * 0.3)) / R
            akk = sum(np.sin(2 * np.pi * g * v * t4) + 0.4 * np.sin(4 * np.pi * g * v * t4) for v in [1.0, 1.2 if moll else 1.26, 1.5])
            dazu((takt * 4 + k) * schlag, akk * np.exp(-t4 * 11), 0.12)
    return band(x, 0, 1900)


schreibe("musik_1", party(), 0.75, 0.0005)

# Strand: Brandung und Riesenrad laufen im Kreis, dazu Moewen
w = [norm(band(lies("%s/opengameart/ocean_wave-%d.mp3" % (G, i)), 260, 3400)) for i in (1, 2, 3, 4)]
lang = int(R * 16.8)
see = np.zeros(lang)
for i, ab in enumerate([0.0, 3.4, 7.1, 10.6, 13.4]):
    t = w[i % 4][:lang - int(R * ab)]
    h = np.minimum(1, np.minimum(np.arange(len(t)), np.arange(len(t))[::-1]) / (R * 0.8))
    see[int(R * ab):int(R * ab) + len(t)] += t * h
schreibe("brandung_1", rund(np.tanh(norm(see) * 2.0), 15.0, 1.6), 0.55, 0.0005)
for i in range(3):
    m = band(tempo(lies("%s/opengameart/seagull-%d.mp3" % (G, [1, 3, 5][i])), 0.9), 400, 2600)
    schreibe("moewe_%d" % (i + 1), m[:int(R * 2.4)], 0.4, 0.3)


def orgel():
    """Drehorgel am Riesenrad: eigene kleine Melodie im Walzertakt (kein fremdes Lied), acht Takte"""
    s = 60 / 150
    n = int(R * s * 24)
    x = np.zeros(n)

    def pfeife(t0, hz, dauer, st):
        t = np.arange(int(R * dauer)) / R
        beben = 0.6 * np.sin(2 * np.pi * 5.5 * t)
        ton = sum(a * np.sin(2 * np.pi * hz * k * t + beben) for k, a in [(1, 1.0), (2, 0.45), (3, 0.2), (4, 0.1)])
        h = np.minimum(1, np.minimum(t / 0.02, (dauer - t) / 0.05))
        np.add.at(x, (int(R * t0) + np.arange(len(t))) % n, ton * h * st)
    hz = lambda k: 220.0 * 2 ** (k / 12)
    lied = [(0, 7, 2), (2, 9, 1), (3, 12, 2), (5, 7, 1), (6, 5, 1), (7, 9, 1), (8, 12, 1), (9, 11, 3), (12, 7, 2), (14, 11, 1), (15, 14, 2), (17, 11, 1),
            (18, 12, 1), (19, 9, 1), (20, 7, 1), (21, 3, 3)]
    for ab, k, l in lied:
        pfeife(ab * s, hz(k + 3), l * s * 0.92, 0.5)
    for takt, g in enumerate([3, 3, 8, 10, 10, 10, 3, 3]):
        pfeife(takt * 3 * s, hz(g), s * 0.6, 0.4)
        for b in (1, 2):
            for k in (4, 7):
                pfeife((takt * 3 + b) * s, hz(g + k), s * 0.35, 0.2)
    return band(x, 0, 2200)


schreibe("riesenrad_1", orgel(), 0.55, 0.0005)


def beat():
    """Koloss: langsamer, dumpfer Hinterhof-Beat aus einem Fenster (eigener, kein fremdes Lied), 84 Schlaege je Minute, vier Takte"""
    s = 60 / 84
    n = int(R * s * 16)
    x = np.zeros(n)
    z = np.random.default_rng(9)

    def dazu(t0, ton, st):
        np.add.at(x, (int(R * t0) + np.arange(len(ton))) % n, ton * st)
    t = np.arange(int(R * 0.3)) / R
    kick = np.tanh(5 * np.sin(2 * np.pi * (88 * t + 7 * (1 - np.exp(-t * 24)))) * np.exp(-t * 9))
    t2 = np.arange(int(R * 0.2)) / R
    snare = z.standard_normal(len(t2)) * np.exp(-t2 * 22) + 0.8 * np.sin(2 * np.pi * 330 * t2) * np.exp(-t2 * 30)
    for takt in range(4):
        a = takt * 4 * s
        for b in ([0, 1.75, 2.5] if takt % 2 else [0, 0.75, 2.5]):
            dazu(a + b * s, kick, 1.0)
        for b in (1, 3):
            dazu(a + b * s, snare, 0.3)
        for b in range(8):
            t3 = np.arange(int(R * 0.04)) / R
            dazu(a + (b * 0.5 + (0.07 if b % 2 else 0)) * s, z.standard_normal(len(t3)) * np.exp(-t3 * 110), 0.07)
        for b, k in [(0, 0), (1.5, 3), (2, 7), (3.25, 5 if takt % 2 else 10)]:
            t4 = np.arange(int(R * 0.9)) / R
            hz = 220 * 2 ** (([0, 0, -4, -2][takt] + k) / 12)
            ton = sum(np.sin(2 * np.pi * hz * m * t4) / m ** 1.4 for m in (1, 2, 3)) * np.exp(-t4 * 3.2) * np.minimum(1, t4 / 0.01)
            dazu(a + b * s, ton, 0.22)
    return band(np.tanh(norm(x) * 2.2), 0, 1100, (320, 0.8, 1.8))


schreibe("beat_1", beat(), 0.6, 0.0005)
g1 = band(np.concatenate([lies("%s/freesound/generator-%d.mp3" % (G, i)) for i in (1, 2)]), 230, 1500)
g1 = np.tile(g1, 3)
schreibe("heizwerk_1", rund(g1, min(6.0, len(g1) / R - 1.0), 0.6), 0.45, 0.0005)
fett = np.tile(np.tanh(6 * norm(band(np.concatenate([norm(lies("%s/freesound/frying_sizzle-%d.mp3" % (G, i))) for i in (1, 2, 3)]), 700, 4200))), 2)
schreibe("bruzzeln_1", rund(fett, min(6.0, len(fett) / R - 1.0), 0.6), 0.35, 0.0005)
tr = np.zeros(int(R * 7.0))
for i, ab in enumerate([0.2, 1.3, 1.9, 3.4, 4.2, 5.6, 6.1]):
    d = lies("%s/freesound/drip-%d.mp3" % (G, i % 4 + 1))[:int(R * 0.8)]
    for echo, st in [(0.0, 1.0), (0.11, 0.35), (0.23, 0.18)]:
        o = int(R * (ab + echo))
        m = min(len(d), len(tr) - o)
        tr[o:o + m] += norm(d)[:m] * st
schreibe("tropfen_1", band(tr, 300, 2600), 0.4, 0.0005)
v8 = lies(os.path.join(ZIEL, "motor.wav"))
v8 = np.tile(v8, 4)
schreibe("motor_sport_1", rund(band(np.tanh(norm(tempo(v8, 1.12)) * 5), 220, 2600, (700, 1.0, 2.2)), min(3.0, len(v8) / 1.12 / R - 0.6), 0.4), 0.7, 0.0005)

# ---------------------------------------------------------------- Insel: jede Kueste rauscht anders, dazu Steg, Schiffshorn, Glockenboje


def wellen(lang_s, folge, tief, hoch, k):
    """folge: (welche Aufnahme, Beginn in s, Tempo, Staerke)"""
    x = np.zeros(int(R * lang_s))
    for i, ab, t, st in folge:
        q = norm(tempo(band(lies("%s/opengameart/ocean_wave-%d.mp3" % (G, i)), tief, hoch), t))
        o = int(R * ab)
        q = q[:len(x) - o]
        h = np.minimum(1, np.minimum(np.arange(len(q)), np.arange(len(q))[::-1]) / (R * 0.9))
        x[o:o + len(q)] += q * h * st
    return np.tanh(norm(x) * k)


# Sandstrand im Norden: lange, weiche Wellen
schreibe("brandung_sanft_1", rund(wellen(17.8, [(2, 0.0, 0.72, 1.0), (4, 5.2, 0.7, 0.8), (1, 9.6, 0.68, 1.0), (3, 13.2, 0.75, 0.7)], 240, 1700, 1.4), 16.0, 1.6), 0.5, 0.0005)
# Beton und Tetrapoden im Sueden: das Wasser schlaegt gegen und laeuft durch die Luecken
hart = wellen(15.8, [(1, 0.0, 1.0, 0.7), (3, 3.6, 1.05, 0.8), (2, 7.4, 1.0, 0.7), (4, 11.0, 1.08, 0.8)], 260, 3800, 2.0)
for i, ab in [(1, 1.7), (3, 5.0), (2, 9.1), (4, 12.4)]:
    q = norm(tempo(band(lies("%s/opengameart/splash-%d.mp3" % (G, i)), 230, 2600), 0.62))
    o = int(R * ab)
    q = q[:len(hart) - o]
    hart[o:o + len(q)] += 0.75 * q * np.exp(-np.arange(len(q)) / R * 1.6)
schreibe("brandung_rau_1", rund(hart, 14.0, 1.6), 0.55, 0.0005)
# Am Steg: Plaetschern an den Pfaehlen, ab und zu knarrt das Holz
fluss1 = np.tile(band(tempo(lies(G + "/opengameart/water_flow-1.mp3"), 0.8), 280, 1900), 6)[:int(R * 13.0)]
u = np.arange(len(fluss1)) / R
steg = norm(fluss1) * (0.45 + 0.35 * np.sin(2 * np.pi * u / 3.2) * np.sin(2 * np.pi * u / 6.4 + 1.0))
for i, ab in [(1, 1.4), (3, 5.6), (2, 9.8)]:
    q = norm(band(tempo(lies("%s/rpg-audio/creak%d.mp3" % (G, i)), 0.7), 250, 1500))
    o = int(R * ab)
    q = q[:len(steg) - o]
    steg[o:o + len(q)] += 0.4 * q
schreibe("steg_1", rund(np.tanh(norm(steg) * 2), 11.0, 1.2), 0.45, 0.0005)


def horn(hz, dauer):
    """Schiffshorn aus der Ferne: tiefer Akkord mit Obertoenen, weich an und aus, mit Nachhall ueber dem Wasser"""
    t = np.arange(int(R * dauer)) / R
    beben = 1 + 0.02 * np.sin(2 * np.pi * 4.1 * t)
    ton = sum(np.sin(2 * np.pi * hz * k * t + 0.3 * k) / k ** 0.9 for k in range(1, 9)) + 0.6 * sum(np.sin(2 * np.pi * hz * 1.335 * k * t) / k for k in range(1, 6))
    x = np.tanh(ton * 0.8) * beben * np.minimum(1, np.minimum(t / 0.22, (dauer - t) / 0.5))
    aus = np.zeros(len(x) + int(R * 2.6))
    aus[:len(x)] += x
    for ab, st in [(0.31, 0.4), (0.62, 0.28), (1.05, 0.2), (1.6, 0.12), (2.3, 0.06)]:
        o = int(R * ab)
        aus[o:o + len(x)] += x * st
    return band(aus, 170, 900)


schreibe("schiffshorn_1", horn(131.0, 2.4), 0.6, 0.9)
schreibe("schiffshorn_2", horn(156.0, 1.7), 0.55, 0.9)
for i in range(2):
    # Glockenboje: dumpf, weit weg
    g_ = band(tempo(lies(I + "Bell_heavy_00%d.mp3" % [1, 3][i]), 0.55), 230, 1100)
    schreibe("boje_%d" % (i + 1), mix(2.2, (g_, 1.0, 0.0), (g_, 0.5, 0.62), (g_, 0.2, 1.15)), 0.4, 0.6)

# ---------------------------------------------------------------- Kaskade: Wassertreppe, Casino, Klavier auf der Dachterrasse
fall = np.tanh(norm(np.tile(fluss, 2)[:int(R * 9)]) * 3.0) + 0.7 * norm(np.tile(quirl, 3)[:int(R * 9)])
schreibe("wassertreppe_1", rund(band(fall, 260, 2700), 7.5, 1.2), 0.5, 0.0005)
kas = np.zeros(int(R * 13.0))
z6 = np.random.default_rng(6)
for name, zahl, wie in [("chips-stack", 6, 9), ("chips-handle", 6, 6), ("chip-lay", 3, 9), ("card-slide", 8, 9), ("card-place", 4, 6), ("dice-throw", 3, 3), ("dice-shake", 3, 2)]:
    for k in range(wie):
        q = norm(band(tempo(lies("%s/casino-audio/%s-%d.mp3" % (G, name, k % zahl + 1)), 0.86), 260, 2600))
        o = int(R * z6.uniform(0.0, 11.6))
        q = q[:len(kas) - o]
        kas[o:o + len(q)] += q * z6.uniform(0.25, 0.8)
schreibe("casino_1", rund(np.tanh(norm(kas) * 5), 11.8, 1.0), 0.5, 0.0005)


def klavier():
    """Leiser Barjazz: eigene kleine Folge (kein fremdes Lied), 92 Schlaege je Minute mit Swing, acht Takte"""
    s = 60 / 92
    n = int(R * s * 32)
    x = np.zeros(n)
    z = np.random.default_rng(12)

    def taste(t0, halb, st, laenge=1.6):
        hz = 220.0 * 2 ** (halb / 12)
        t = np.arange(int(R * laenge)) / R
        ton = sum(np.sin(2 * np.pi * hz * k * (1 + 0.0004 * k * k) * t) / k ** 1.5 * np.exp(-t * (1.7 + 0.9 * k)) for k in range(1, 7))
        ton *= np.minimum(1, t / 0.006) * np.minimum(1, (laenge - t) / 0.08)
        np.add.at(x, (int(R * t0) + np.arange(len(t))) % n, ton * st)
    # Akkorde (Halbtoene ueber a): je Takt [Bass, Griff]
    folge = [(-7, [5, 9, 12, 16]), (-2, [2, 8, 12, 15]), (3, [7, 10, 14, 17]), (3, [7, 12, 14, 17]), (0, [3, 7, 10, 14]), (5, [3, 9, 12, 14]), (-2, [5, 8, 12, 15]), (3, [7, 10, 14, 15])]
    lied = [(0, 21), (0.67, 19), (1, 17), (2.67, 16), (3, 14), (4.67, 15), (5, 17), (6, 20), (6.67, 19), (8, 22), (9.67, 19), (10, 17), (12, 14), (12.67, 17), (13, 19),
            (16, 22), (16.67, 21), (17, 19), (18.67, 17), (20, 21), (21, 24), (21.67, 21), (22, 17), (24, 20), (24.67, 19), (25, 17), (26.67, 15), (28, 14), (29.67, 10), (30, 14)]
    for takt, (b, griff) in enumerate(folge):
        taste(takt * 4 * s, b, 0.5, 2.0)
        taste((takt * 4 + 2) * s, b + 7 if takt % 2 else b + 12, 0.35, 1.4)
        for ab in ([1.0, 2.67] if takt % 2 else [0.0, 1.67, 3.0]):
            for h in griff:
                taste((takt * 4 + ab) * s + z.uniform(0, 0.012), h, 0.13, 0.9)
    for ab, h in lied:
        taste(ab * s + z.uniform(0, 0.02), h, z.uniform(0.32, 0.42))
    nach = np.roll(x, int(R * 0.09)) * 0.22 + np.roll(x, int(R * 0.17)) * 0.13
    return band(x + nach, 0, 2300)


schreibe("klavier_1", klavier(), 0.5, 0.0005)

# ---------------------------------------------------------------- Verletzungen: Knochen, Platzen, Fetzen; explodierende Autos
SF = G + "/sci-fi-sounds/"
for i in range(3):
    # Knochen bricht: trockener Knacks im Fleisch, dumpf (kein helles Holz)
    ast = tempo(lies(G + "/opengameart/twig_snap-%d.mp3" % (i % 2 + 1)), [0.62, 0.7, 0.52][i])
    knack = band(ast, 260, 2300, (750, 0.9, 2.2))
    dumpf_ = band(rau(lies("%sPunch_medium_00%d.mp3" % (I, i)), 5), 220, 1100)
    schreibe("knochen_%d" % (i + 1), mix(0.42, (knack[:int(R * 0.2)], 1.0, 0.0), (dumpf_, 0.5, 0.0), (tempo(knack, 1.25)[:int(R * 0.12)], 0.55, 0.055)), 0.8, 0.001)
    # Koerper platzt: dumpfer Schlag, dann nass und lang
    nass = band(tempo(lies(G + "/opengameart/squish-%d.mp3" % (i + 1)), 0.68), 230, 2600)
    schleim = band(tempo(lies(SF + "slime_00%d.mp3" % (i % 2)), 0.72 + 0.1 * i), 230, 2200)
    wumm = band(rau(lies("%sPunch_heavy_00%d.mp3" % (I, i)), 9), 210, 1500, (380, 0.9, 2.2))
    schreibe("platzen_%d" % (i + 1), mix(1.15, (wumm, 1.0, 0.0), (nass, 0.9, 0.02), (schleim, 0.75, 0.08), (tempo(nass, 1.3), 0.45, 0.3), (knack[:int(R * 0.2)], 0.35, 0.01)), 0.9, 0.001)
    # Fetzen klatscht auf den Boden: kurz und nass
    klatsch = band(tempo(lies(G + "/opengameart/squish-%d.mp3" % (i + 3)), 1.05), 260, 2400)
    schreibe("fetzen_%d" % (i + 1), mix(0.34, (klatsch, 1.0, 0.0), (dumpf_, 0.45, 0.0)), 0.6, 0.001)
    # Auto explodiert: harter Knall, Druckwelle, dann regnet Blech
    z7 = np.random.default_rng(70 + i)
    knall_ = band(rau(lies(SF + "explosionCrunch_00%d.mp3" % [0, 2, 4][i]), 9), 200, 3000, (420, 1.2, 2.4))
    tief_ = band(rau(lies(SF + "lowFrequency_explosion_00%d.mp3" % (i % 2)), 14), 200, 900)
    stuecke = [(band(tempo(lies("%sMetal_medium_00%d.mp3" % (I, z7.integers(0, 5))), z7.uniform(0.6, 0.95)), 260, 2400), z7.uniform(0.1, 0.24), 0.45 + 0.16 * k + z7.uniform(0, 0.1)) for k in range(9)]
    schreibe("explosion_%d" % (i + 1), mix(2.5, (knall_, 1.0, 0.0), (tempo(knall_, 0.7), 0.6, 0.05), (tief_, 0.85, 0.0), *stuecke), 0.97, 0.001)
for i in range(2):
    # abgerissen: Stoff reisst, Knacks, nass
    riss_ = band(tempo(lies(G + "/rpg-audio/cloth%d.mp3" % (i + 2)), 1.2), 300, 3000)
    schreibe("abriss_%d" % (i + 1), mix(0.6, (riss_, 0.5, 0.0), (band(tempo(lies(G + "/opengameart/twig_snap-%d.mp3" % (i + 1)), 0.6), 250, 2300)[:int(R * 0.2)], 0.9, 0.05), (band(tempo(lies(G + "/opengameart/squish-%d.mp3" % (i + 4)), 0.85), 230, 2400), 0.9, 0.08)), 0.8, 0.001)
# Benzin faengt Feuer: fauchender Zug, dann brennt es
z8 = np.random.default_rng(80)
schreibe("zuendet_1", mix(1.1, (band(luft(1.0, 260, 900, 0.18, z8), 210, 1800), 1.0, 0.0), (band(lies(SF + "thrusterFire_001.mp3"), 220, 1500), 0.4, 0.05)), 0.75, 0.001)
# Autobrand (laeuft im Kreis): voller und fauchender als die Tonne
glut_ = np.tile(lies(G + "/opengameart/campfire-2.mp3"), 3)[:int(R * 7)]
zug_ = np.tile(lies(SF + "thrusterFire_002.mp3")[:int(R * 1.2)], 7)[:int(R * 7)]
hauch = band(z8.standard_normal(int(R * 7)), 260, 900) * (1 + 0.5 * np.sin(np.arange(int(R * 7)) / R * 2 * np.pi * 1.7))
schreibe("autobrand_1", rund(mix(7.0, (band(tempo(glut_, 0.8), 250, 2600), 1.0, 0.0), (hauch, 0.4, 0.0)), 5.6, 1.0), 0.6, 0.0005)

# ---------------------------------------------------------------- Haeuser: Tueren, Treppenhaus, was in den Wohnungen laeuft
RP = G + "/rpg-audio/"


def raum(x, k=0.3, hoch=2600):
    """kahles Treppenhaus: ein paar dumpfe Rueckwuerfe"""
    aus = np.concatenate([x, np.zeros(int(R * 0.55))])
    for t0, st in [(0.031, 0.5), (0.053, 0.42), (0.089, 0.34), (0.137, 0.26), (0.21, 0.18), (0.31, 0.11)]:
        a = int(R * t0)
        aus[a:a + len(x)] += band(x, 200, 1800) * st * k * 2
    return band(aus, 200, hoch)


for i in range(2):
    knarr = band(tempo(lies(RP + "creak%d.mp3" % (i + 1)), 0.72), 220, 1900)
    klinke = band(tempo(lies(RP + "metalLatch.mp3"), 0.8), 240, 2200)[:int(R * 0.3)]
    # Wohnungstuer: Klinke, Knarren / faellt ins Schloss
    schreibe("tuer_auf_%d" % (i + 1), mix(1.3, (raum(klinke), 0.5, 0.0), (raum(knarr), 0.75, 0.12), (raum(band(lies(RP + "doorOpen_%d.mp3" % (i + 1)), 220, 2000)), 0.7, 0.03)), 0.55, 0.3)
    schreibe("tuer_zu_%d" % (i + 1), mix(1.1, (raum(band(lies(RP + "doorClose_%d.mp3" % (i + 1)), 210, 1800)), 1.0, 0.0), (raum(klinke), 0.3, 0.16)), 0.7, 0.3)
# Haustuer: Blech und Glas, schwer; Tuerschliesser schnauft
zh = np.random.default_rng(90)
blech_ = band(tempo(lies(I + "Metal_medium_001.mp3"), 0.6), 210, 1500)
schreibe("haustuer_auf_1", mix(1.3, (raum(band(tempo(lies(RP + "metalLatch.mp3"), 0.6), 220, 1700)), 0.7, 0.0), (band(luft(0.7, 420, 260, 0.3, zh), 210, 1200), 0.3, 0.08), (raum(band(tempo(lies(RP + "creak2.mp3"), 0.55), 210, 1200)), 0.5, 0.1)), 0.55, 0.3)
schreibe("haustuer_zu_1", mix(1.4, (raum(band(tempo(lies(RP + "doorClose_4.mp3"), 0.68), 210, 1400), 0.45), 1.0, 0.0), (raum(blech_, 0.4), 0.45, 0.01)), 0.75, 0.3)
for i in range(2):
    # eingetreten: Holz splittert, Tuer knallt auf den Boden
    holz_ = band(rau(lies("%sWood_heavy_00%d.mp3" % (I, i)), 7), 210, 2300)
    split = band(tempo(lies(G + "/opengameart/twig_snap-%d.mp3" % (i + 1)), 0.75), 260, 2600)
    platt = band(rau(tempo(lies("%sPlank_medium_00%d.mp3" % (I, i + 1)), 0.62), 6), 200, 1500)
    schreibe("tuer_tritt_%d" % (i + 1), mix(1.6, (raum(holz_), 1.0, 0.0), (split, 0.55, 0.02), (tempo(split, 1.2), 0.35, 0.11), (raum(platt, 0.45), 0.95, 0.36)), 0.92, 0.25)
# laeuft im Kreis: Summen der Leuchte und weit weg ein Beat durch die Decke; Luefter der Pflanzen; Fernseher
n_ = int(R * 7)
t_ = np.arange(n_) / R
summ = sum(np.sin(2 * np.pi * 100 * m * t_ + m) / m for m in (2, 3, 4, 6)) * (1 + 0.15 * np.sin(2 * np.pi * 3 / 7 * t_))
hall_ = band(zh.standard_normal(n_), 220, 700)
schreibe("hausflur_1", rund(mix(7.0, (summ, 0.35, 0.0), (hall_, 0.3, 0.0), (band(np.tile(beat(), 1)[:n_], 200, 420), 0.4, 0.0)), 5.6, 1.0), 0.4, 0.0005)
kuehl = np.tile(lies(G + "/freesound/fridge-1.mp3"), 2)[:n_]
schreibe("luefter_1", rund(mix(7.0, (band(kuehl, 210, 1500), 0.8, 0.0), (band(zh.standard_normal(n_), 300, 1300) * (1 + 0.12 * np.sin(2 * np.pi * 9 * t_)), 0.5, 0.0)), 5.6, 1.0), 0.4, 0.0005)
menge = np.tile(lies(G + "/opengameart/crowd-1.mp3"), 1)[:int(R * 14)]
melo = np.zeros(int(R * 14))
for k_, (a_, h_) in enumerate([(0.4, 392), (0.7, 523), (1.0, 659), (1.45, 784), (7.6, 330), (7.9, 392), (8.2, 523)]):
    tt = np.arange(int(R * 0.7)) / R
    melo[int(R * a_):int(R * a_) + len(tt)] += np.sin(2 * np.pi * h_ * tt + 1.5 * np.sin(2 * np.pi * h_ * 2 * tt)) * np.exp(-tt * 6)
schreibe("fernseher_1", rund(band(mix(14.0, (menge, 1.0, 0.0), (melo, 0.5, 0.0)), 380, 1900, (900, 0.8, 1.6)), 12.0, 1.0), 0.5, 0.0005)
# Laeden: Glocke ueber der Tuer (zwei weiche, tiefe Toene), Kuehlschraenke, Spielhalle
tt = np.arange(int(R * 0.9)) / R
gong = lambda hz: sum(np.sin(2 * np.pi * hz * m_ * tt) * np.exp(-tt * (5 + 5 * k_)) / (1 + 2 * k_) for k_, m_ in enumerate((1, 2.02, 2.9)))
schreibe("ladenglocke_1", band(mix(1.3, (gong(494), 0.8, 0.0), (gong(392), 0.9, 0.22)), 220, 1500), 0.45, 0.4)
kalt = np.tile(lies(G + "/freesound/fridge-2.mp3"), 2)[:n_]
schreibe("kuehlschrank_1", rund(mix(7.0, (band(kalt, 205, 900), 1.0, 0.0), (np.sin(2 * np.pi * 200 * t_) + 0.4 * np.sin(2 * np.pi * 300 * t_), 0.12, 0.0)), 5.6, 1.0), 0.4, 0.0005)
zs_ = np.random.default_rng(95)
halle = np.zeros(int(R * 12))
for a_ in np.arange(0.1, 10.8, 0.42):
    # Dudeln der Automaten: kurze Laeufe auf einer Fuenftonleiter, tief gestimmt
    if zs_.random() < 0.62:
        grund = 262 * 2 ** (zs_.choice([0, 3, 5, 7, 10]) / 12)
        for s_ in range(zs_.integers(2, 6)):
            t5 = np.arange(int(R * 0.1)) / R
            h_ = grund * 2 ** ([0, 4, 7, 12, 7][s_] / 12)
            i5 = int(R * (a_ + s_ * 0.085))
            halle[i5:i5 + len(t5)] += (np.tanh(3 * np.sin(2 * np.pi * h_ * t5)) * np.exp(-t5 * 22) * zs_.uniform(0.25, 0.7))[:max(0, len(halle) - i5)]
muenz = lies(G + "/casino-audio/" + sorted(f for f in os.listdir(G + "/casino-audio") if f.startswith("chips"))[0])
teile_ = [(band(tempo(muenz, 0.8), 240, 2200), 0.5, w_) for w_ in (1.7, 4.9, 8.3)]
schreibe("automaten_1", rund(band(mix(12.0, (halle, 1.0, 0.0), (band(kuehl[:n_], 210, 700), 0.15, 0.0), *teile_), 210, 1700), 10.4, 1.0), 0.45, 0.0005)

# Villen: schwere Holztuer (satt, weich), Glastuer rollt in ihrer Schiene, Kamin knistert (dichter und waermer als die Tonne)
zv = np.random.default_rng(120)
holzt = band(tempo(lies(RP + "doorClose_2.mp3"), 0.8), 210, 1300)
klick = band(tempo(lies(RP + "metalLatch.mp3"), 1.1), 300, 2400)[:int(R * 0.18)]
schreibe("villentuer_auf_1", mix(1.0, (klick, 0.7, 0.0), (band(luft(0.6, 380, 300, 0.4, zv), 210, 900), 0.45, 0.08)), 0.5, 0.35)
schreibe("villentuer_zu_1", mix(1.0, (raum(holzt, 0.25), 1.0, 0.0), (klick, 0.35, 0.09)), 0.62, 0.3)
def rollt(dauer):
    m_ = int(R * dauer)
    u = np.arange(m_) / m_
    x = band(zv.standard_normal(m_), 260, 1500, (620, 0.5, 2.2)) * np.sin(np.pi * u) ** 0.6
    return x * (1 + 0.35 * np.sin(2 * np.pi * 23 * dauer * u))
stopp = band(tempo(lies(I + "Glass_medium_001.mp3"), 0.55), 230, 1500)[:int(R * 0.3)]
schreibe("schiebetuer_auf_1", mix(0.75, (rollt(0.5), 0.8, 0.0), (stopp, 0.35, 0.44)), 0.5, 0.3)
schreibe("schiebetuer_zu_1", mix(0.85, (rollt(0.45), 0.7, 0.0), (stopp, 0.6, 0.4), (klick, 0.35, 0.45)), 0.55, 0.3)
n_ = int(R * 9)
glut = band(zv.standard_normal(n_), 210, 520) * (1 + 0.3 * np.interp(np.arange(n_), np.linspace(0, n_, 40), zv.standard_normal(40)))
knack = np.zeros(n_)
for _ in range(46):
    a_ = zv.integers(0, n_ - 4000)
    l_ = zv.integers(200, 1500)
    knack[a_:a_ + l_] += zv.standard_normal(l_) * np.exp(-np.arange(l_) / (l_ * 0.18)) * zv.uniform(0.2, 1.0) ** 2
schreibe("kamin_1", rund(mix(9.0, (glut, 0.45, 0.0), (band(knack, 350, 2300), 0.9, 0.0)), 7.6, 1.0), 0.45, 0.0005)

# Laeden der Hochhaeuser: Glastuer mit weicher Glocke, Kaffeemaschine, Foehn, Standuhr, Backofen
zl = np.random.default_rng(140)
schreibe("ladentuer_auf_1", band(mix(1.4, (klick, 0.6, 0.0), (band(luft(0.5, 420, 340, 0.4, zl), 220, 1000), 0.35, 0.05), (gong(330), 0.55, 0.12), (gong(415), 0.45, 0.3)), 210, 1600), 0.45, 0.4)
schreibe("ladentuer_zu_1", mix(0.9, (band(tempo(lies(RP + "doorClose_2.mp3"), 1.15), 240, 1700), 0.8, 0.0), (klick, 0.4, 0.08)), 0.5, 0.3)
n_ = int(R * 9)
u_ = np.arange(n_) / R
def an_(a, b, weich=0.25):
    return np.clip((u_ - a) / weich, 0, 1) * np.clip((b - u_) / weich, 0, 1)
dampf = band(zl.standard_normal(n_), 700, 2600) * (an_(0.6, 2.6) * (1 + 0.3 * np.sin(2 * np.pi * 7 * u_)))
pumpe = band(np.sign(np.sin(2 * np.pi * 55 * u_)) + 0.4 * zl.standard_normal(n_), 215, 700) * an_(3.6, 6.9)
blubb = np.zeros(n_)
for _ in range(30):
    a_ = zl.integers(int(R * 3.8), int(R * 7.0)); l_ = zl.integers(500, 1600); t_ = np.arange(l_) / R
    blubb[a_:a_ + l_] += np.sin(2 * np.pi * (zl.uniform(260, 460) * t_ + 1500 * t_ * t_)) * np.exp(-t_ * 60)
schreibe("kaffee_1", rund(mix(9.0, (dampf, 0.35, 0.0), (pumpe, 0.4, 0.0), (blubb, 0.35, 0.0), (band(zl.standard_normal(n_), 220, 500), 0.08, 0.0)), 7.8, 0.9), 0.45, 0.0005)
n_ = int(R * 5)
u_ = np.arange(n_) / R
geblaese = band(zl.standard_normal(n_), 380, 1900, (900, 0.5, 2.0)) * (1 + 0.12 * np.sin(2 * np.pi * 0.6 * u_))
schreibe("foehn_1", rund(mix(5.0, (geblaese, 0.6, 0.0), (np.sin(2 * np.pi * 412 * u_ + 0.8 * np.sin(2 * np.pi * 0.6 * u_)), 0.12, 0.0)), 4.0, 0.8), 0.45, 0.0005)
schlaege = np.zeros(int(R * 4))
for i_ in range(4):
    l_ = int(R * 0.09); t_ = np.arange(l_) / R; f_ = 620 if i_ % 2 else 480
    schlaege[int(R * i_):int(R * i_) + l_] += (np.sin(2 * np.pi * f_ * t_) + 0.5 * zl.standard_normal(l_)) * np.exp(-t_ * 70)
schreibe("uhr_1", band(schlaege, 230, 1500), 0.45, 0.0005)
n_ = int(R * 6)
u_ = np.arange(n_) / R
schreibe("ofen_1", rund(mix(6.0, (band(zl.standard_normal(n_), 210, 480), 0.5, 0.0), (np.sin(2 * np.pi * 236 * u_) * (1 + 0.2 * np.sin(2 * np.pi * 1.5 * u_)), 0.16, 0.0)), 5.0, 0.8), 0.42, 0.0005)

# Schlaeger: was mich trifft, klingt dumpfer als meine eigenen Schlaege; Flasche zerspringt
zb = np.random.default_rng(150)
for i in range(3):
    schreibe("faust_ich_%d" % (i + 1), mix(0.3, (band(rau(tempo(lies("%sPunch_medium_00%d.mp3" % (I, i)), 0.85), 5), 210, 900, (380, 0.8, 1.8)), 1.0, 0.0), (band(zb.standard_normal(int(R * 0.05)) * np.linspace(1, 0, int(R * 0.05)), 300, 1100), 0.25, 0.0)), 0.75, 0.4)
for i in range(2):
    punch = band(rau(tempo(lies("%sPunch_heavy_00%d.mp3" % (I, i)), 0.9), 5), 210, 1000)
    schreibe("keule_%d" % (i + 1), mix(0.45, (punch, 0.9, 0.0), (band(tempo(lies("%sWood_medium_00%d.mp3" % (I, i)), 0.85), 260, 1900), 0.8, 0.0)), 0.85, 0.35)
    schreibe("rohr_%d" % (i + 1), mix(0.6, (punch, 0.8, 0.0), (band(tempo(lies("%sMetal_medium_00%d.mp3" % (I, i)), 0.55), 230, 1300), 0.7, 0.0)), 0.8, 0.35)
    # Kampf: Unterarm blockt (trocken, kurz), Tritt (Stoff und Bauch), auf einen Liegenden treten (nass, mit Knacken),
    # kontern (Griff, dann grosser Knochen), Koerper in den Boden schmettern (Masse, Stein, nass)
    ms = lies("%sSoft_heavy_00%d.mp3" % (I, i + 1))
    hk = lies("%sWood_light_00%d.mp3" % (I, i))
    tuch = lies("%s/rpg-audio/cloth%d.mp3" % (G, 2 + i))
    schreibe("block_%d" % (i + 1), mix(0.2, (band(rau(tempo(lies("%sPunch_medium_00%d.mp3" % (I, i + 2)), 1.25), 3), 420, 1900), 1.0, 0.0), (band(tuch, 600, 2600), 0.3, 0.0)), 0.55, 0.5)
    schreibe("tritt_%d" % (i + 1), mix(0.42, (band(rau(tempo(ms, 0.8), 6), 210, 900, (330, 0.7, 2.0)), 1.0, 0.0), (band(tuch, 350, 1800), 0.35, 0.0), (punch, 0.5, 0.012)), 0.85, 0.4)
    brei = band(tempo(lies("%sPunch_medium_00%d.mp3" % (I, i)), 0.6), 260, 1500)
    schreibe("stampf_%d" % (i + 1), mix(0.5, (band(rau(ms, 6), 210, 800), 0.9, 0.0), (band(tempo(hk, 0.6), 400, 1600), 0.7, 0.02), (band(tempo(hk, 0.8), 400, 1700), 0.45, 0.06), (brei, 0.6, 0.05)), 0.85, 0.4)
    schreibe("konter_%d" % (i + 1), mix(0.55, (band(tuch, 400, 2200), 0.35, 0.0), (band(tempo(hk, 0.5), 320, 2000), 1.0, 0.09), (band(tempo(hk, 0.8), 450, 2400), 0.6, 0.13), (band(tempo(hk, 1.1), 500, 2400), 0.35, 0.165), (punch, 0.6, 0.1)), 0.85, 0.4)
    stein = band(tempo(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, i)), 0.5), 260, 1700)
    schreibe("schmettern_%d" % (i + 1), mix(0.8, (band(rau(tempo(ms, 0.55), 7), 205, 700), 1.0, 0.0), (punch, 0.8, 0.0), (stein, 0.55, 0.01), (stein, 0.3, 0.16), (band(tempo(hk, 0.6), 400, 1900), 0.5, 0.03)), 0.9, 0.45)
    # Anfuehrer mit Metall (figuren/metall.gd): dumpf, nie klingelnd
    mh = lies("%sMetal_heavy_00%d.mp3" % (I, i + 1))
    mm_ = lies("%sMetal_medium_00%d.mp3" % (I, i + 2))
    schnitt = band(tempo(lies(RP + "knifeSlice%s.mp3" % ("" if i == 0 else "2")), 0.55), 300, 1700)
    schreibe("stachel_%d" % (i + 1), mix(0.4, (band(tempo(mm_, 0.75), 300, 1500), 0.6, 0.0), (schnitt, 0.8, 0.02), (brei, 0.6, 0.05)), 0.75, 0.4)
    schreibe("metallarm_%d" % (i + 1), mix(0.6, (band(rau(tempo(mh, 0.5), 5), 210, 1000), 1.0, 0.0), (punch, 0.9, 0.0), (band(rau(ms, 6), 210, 700), 0.6, 0.02)), 0.9, 0.4)
    schreibe("metall_block_%d" % (i + 1), mix(0.28, (band(tempo(mm_, 0.65), 280, 1300), 1.0, 0.0), (band(rau(tempo(ms, 1.2), 4), 300, 900), 0.5, 0.0)), 0.7, 0.55)
    schreibe("metall_ab_%d" % (i + 1), mix(0.8, (band(tempo(lies(RP + "creak%d.mp3" % (i + 1)), 1.1), 350, 1900), 0.55, 0.0), (band(tempo(mh, 0.6), 240, 1400), 1.0, 0.16), (band(tempo(lies("%sTin_medium_00%d.mp3" % (I, i)), 0.6), 300, 1500), 0.5, 0.3)), 0.85, 0.35)
    # Gang Weiss
    zieh = band(tempo(lies(RP + "drawKnife%d.mp3" % (i + 1)), 0.75), 400, 2100)
    schreibe("stock_%d" % (i + 1), mix(0.34, (band(tempo(lies("%sPlank_medium_00%d.mp3" % (I, i)), 1.15), 320, 1700), 1.0, 0.0), (punch, 0.6, 0.0)), 0.75, 0.4)
    schreibe("saebel_%d" % (i + 1), mix(0.5, (schnitt, 1.0, 0.0), (zieh, 0.35, 0.02), (brei, 0.75, 0.05)), 0.8, 0.4)
    schreibe("klinge_%d" % (i + 1), mix(0.34, (tempo(schnitt, 1.45), 1.0, 0.0), (brei, 0.55, 0.03), (tempo(schnitt, 1.7), 0.5, 0.1)), 0.75, 0.4)
    schreibe("metalltritt_%d" % (i + 1), mix(0.55, (band(rau(tempo(mm_, 0.5), 4), 230, 1100), 0.9, 0.0), (punch, 0.9, 0.0), (band(tempo(ms, 0.8), 210, 800), 0.6, 0.01)), 0.88, 0.4)
    schreibe("federbein_%d" % (i + 1), mix(0.6, (band(tempo(lies(RP + "creak%d.mp3" % (i + 2)), 1.5), 380, 1800), 0.8, 0.0), (band(luft(0.2, 700, 1900, 0.5, zb), 400, 2200), 0.5, 0.36), (band(tempo(mm_, 0.9), 300, 1300), 0.6, 0.4)), 0.65, 0.35)
    schreibe("wurfmesser_%d" % (i + 1), mix(0.26, (band(tempo(lies("%sWood_light_00%d.mp3" % (I, i + 2)), 0.9), 400, 1900), 0.9, 0.0), (band(tempo(mm_, 1.1), 400, 1700), 0.45, 0.0)), 0.65, 0.5)
    # Gang Gruen: Beil (Holz und nass), Vorschlaghammer (Masse), Schlagring, Pflasterstein, zupacken (Stoff),
    # Kettenhand (schiesst los, Kette rasselt zurueck, krallt sich fest), Metallfaust des Halben, Faust prallt an ihm ab
    zg = np.random.default_rng(300 + i)
    schreibe("beil_%d" % (i + 1), mix(0.42, (band(tempo(lies("%sWood_heavy_00%d.mp3" % (I, i + 1)), 1.25), 400, 1700), 0.9, 0.0), (brei, 0.9, 0.02), (band(tempo(hk, 0.7), 400, 1700), 0.45, 0.05)), 0.82, 0.4)
    schreibe("hammer_%d" % (i + 1), mix(0.65, (band(rau(tempo(ms, 0.5), 7), 205, 650), 1.0, 0.0), (punch, 0.7, 0.0), (band(tempo(hk, 0.45), 320, 1400), 0.6, 0.03), (nur_anschlag(band(tempo(mh, 0.42), 220, 800), 0.06), 0.5, 0.0)), 0.92, 0.45)
    schreibe("ring_%d" % (i + 1), mix(0.28, (band(rau(tempo(lies("%sPunch_medium_00%d.mp3" % (I, i + 1)), 1.0), 5), 240, 1100), 1.0, 0.0), (nur_anschlag(band(tempo(mm_, 0.7), 350, 1300), 0.03), 0.55, 0.0)), 0.75, 0.45)
    schreibe("stein_%d" % (i + 1), mix(0.36, (band(tempo(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, i + 2)), 0.7), 300, 1900), 1.0, 0.0), (band(rau(tempo(ms, 1.0), 4), 220, 800), 0.6, 0.0), (band(tempo(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, i)), 1.1), 400, 2200), 0.3, 0.13)), 0.75, 0.45)
    schreibe("packen_%d" % (i + 1), mix(0.36, (band(tempo(tuch, 0.8), 300, 2000), 1.0, 0.0), (band(rau(tempo(ms, 1.1), 3), 230, 800), 0.6, 0.03), (band(tempo(tuch, 1.1), 400, 2200), 0.6, 0.14)), 0.62, 0.45)
    kette_ = [(nur_anschlag(band(tempo(lies("%sMetal_light_00%d.mp3" % (I, k % 5)), 0.5 + 0.03 * (k % 3)), 330, 1400), 0.03), 0.35 + 0.25 * zg.random(), 0.045 * k + 0.012 * zg.random()) for k in range(15)]
    schreibe("kette_los_%d" % (i + 1), mix(0.55, (band(rau(tempo(mm_, 0.6), 4), 260, 1100), 1.0, 0.0), (band(luft(0.35, 1100, 500, 0.3, zg), 350, 1700), 0.5, 0.02), *kette_[1:9]), 0.72, 0.35)
    schreibe("kette_zieh_%d" % (i + 1), mix(0.75, *kette_, (band(tempo(lies(RP + "creak%d.mp3" % (i + 1)), 0.9), 320, 1200), 0.3, 0.05)), 0.6, 0.3)
    schreibe("kettengriff_%d" % (i + 1), mix(0.4, (band(rau(tempo(mm_, 0.55), 4), 250, 1100), 0.8, 0.0), (band(tuch, 350, 1900), 0.5, 0.02), (punch, 0.8, 0.0)), 0.82, 0.4)
    schreibe("metallfaust_%d" % (i + 1), mix(0.5, (band(rau(tempo(mh, 0.42), 5), 210, 850), 0.9, 0.0), (band(rau(tempo(ms, 0.7), 6), 210, 700), 1.0, 0.0), (band(tempo(hk, 0.55), 350, 1500), 0.4, 0.03)), 0.9, 0.42)
    schreibe("abprall_%d" % (i + 1), mix(0.34, (band(tempo(mh, 0.72), 260, 1150), 1.0, 0.0), (band(rau(tempo(ms, 1.3), 3), 300, 900), 0.5, 0.0)), 0.7, 0.55)
    # Metallanzug: seine Kritik „viel zu hell“. Darum kein Klingeln (nur_anschlag()) und fast nichts ueber 800 Hz (gedaempft()),
    # Masse statt Blech: Fausthiebe, Sack und Holz, vom Metall nur der Anschlag
    schreibe("panzer_%d" % (i + 1), mix(0.26, (gedaempft(rau(tempo(ms, 0.8), 5), 560), 1.0, 0.0), (nur_anschlag(gedaempft(tempo(mm_, 0.4), 620), 0.035), 0.5, 0.0)), 0.62, 0.45)
    schreibe("eisentritt_%d" % (i + 1), mix(0.5, (gedaempft(rau(tempo(ms, 0.6), 7), 500), 1.0, 0.0), (gedaempft(punch, 620), 0.9, 0.0), (nur_anschlag(gedaempft(tempo(mh, 0.33), 560), 0.05), 0.5, 0.0), (gedaempft(brei, 700), 0.45, 0.05)), 0.92, 0.45)
    schreibe("eisensprung_%d" % (i + 1), mix(0.45, (gedaempft(rau(tempo(ms, 0.65), 6), 480), 1.0, 0.0), (gedaempft(luft(0.4, 300, 620, 0.25, zb), 700), 0.5, 0.02)), 0.7, 0.5)
    schreibe("eisenlandung_%d" % (i + 1), mix(0.6, (gedaempft(rau(tempo(ms, 0.45), 8), 430), 1.0, 0.0), (gedaempft(rau(tempo(lies("%sWood_heavy_00%d.mp3" % (I, i)), 0.4), 4), 460), 0.5, 0.015), (gedaempft(stein, 640), 0.4, 0.03), (nur_anschlag(gedaempft(tempo(mh, 0.3), 480), 0.06), 0.35, 0.0)), 0.9, 0.45)
    for k in ([0, 1] if i == 0 else [2]):
        pk = lies("%sPunch_heavy_00%d.mp3" % (I, k + 1))
        schreibe("eisenfaust_%d" % (k + 1), mix(0.38, (gedaempft(rau(tempo(pk, 0.68), 6), 560), 1.0, 0.0), (nur_anschlag(gedaempft(tempo(lies("%sMetal_heavy_00%d.mp3" % (I, k)), 0.36), 600), 0.04), 0.45, 0.0), (gedaempft(tempo(hk, 0.45), 760), 0.3, 0.03)), 0.88, 0.45)
        schreibe("eisenschritt_%d" % (k + 1), mix(0.17, (gedaempft(tempo(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, k)), 0.55), 600), 1.0, 0.0), (gedaempft(rau(tempo(lies("%sSoft_medium_00%d.mp3" % (I, k)), 0.75), 4), 480), 0.7, 0.0)), 0.55, 0.55)
    for k in ([0, 1] if i == 0 else [2]):
        schreibe("spinne_%d" % (k + 1), mix(0.16, (band(tempo(lies("%sMetal_light_00%d.mp3" % (I, k)), 0.6), 320, 1500), 1.0, 0.0), (band(tempo(lies("%s/impact-sounds/footstep_concrete_00%d.mp3" % (G, k)), 0.9), 400, 2000), 0.6, 0.0)), 0.6, 0.5)
    schreibe("messer_%d" % (i + 1), mix(0.4, (band(luft(0.14, 1500, 700, 0.4, zb), 400, 1900), 0.5, 0.0), (band(tempo(lies(RP + "knifeSlice%s.mp3" % ("" if i == 0 else "2")), 0.62), 300, 1700), 0.7, 0.03), (punch, 0.35, 0.08)), 0.65, 0.35)
    schreibe("flasche_%d" % (i + 1), mix(0.8, (band(tempo(lies("%sGlass_heavy_00%d.mp3" % (I, i + 1)), 0.9), 350, 3000), 1.0, 0.0), (band(tempo(lies("%sGlass_medium_00%d.mp3" % (I, i)), 1.1), 500, 3200), 0.4, 0.07), (band(tempo(lies("%sGlass_light_00%d.mp3" % (I, i)), 1.0), 500, 3000), 0.3, 0.17)), 0.65, 0.35)
# Katana (kern/geraet.gd): dumpf wie der Anzug. Jeder Hieb zieht anders durch die Luft: breit = langer Zug, von oben = tief und
# schwer, Sturm = Satz nach vorn und dann der Zug. Schnitt = Stoff, Fleisch, nass; klirr = Klinge auf Holz oder Eisen, ohne Nachklang
zk = np.random.default_rng(410)
OG = G + "/opengameart/"
for i in range(2):
    wh = lies(OG + "whoosh-%d.mp3" % (1 + 2 * i))
    schwer_ = lies(OG + "whoosh-%d.mp3" % (2 + 2 * i))
    satz_ = gedaempft(rau(tempo(lies(I + "Soft_heavy_00%d.mp3" % (i + 1)), 0.7), 5), 480)
    schreibe("katana_zug_%d" % (i + 1), mix(0.62, (gedaempft(tempo(wh, 0.72), 950), 1.0, 0.12), (gedaempft(luft(0.34, 420, 900, 0.55, zk), 1000), 0.6, 0.17)), 0.6, 0.35)
    schreibe("katana_wucht_%d" % (i + 1), mix(0.75, (gedaempft(tempo(schwer_, 0.5), 680), 1.0, 0.2), (gedaempft(luft(0.36, 700, 300, 0.6, zk), 760), 0.7, 0.24)), 0.68, 0.35)
    schreibe("katana_sturm_%d" % (i + 1), mix(0.7, (satz_, 0.8, 0.16), (gedaempft(luft(0.3, 300, 560, 0.4, zk), 640), 0.6, 0.18), (gedaempft(tempo(wh, 0.95), 980), 1.0, 0.27)), 0.66, 0.35)
    klirr_ = nur_anschlag(gedaempft(tempo(lies("%sMetal_medium_00%d.mp3" % (I, i + 1)), 0.55), 1000), 0.05)
    schreibe("katana_klirr_%d" % (i + 1), mix(0.34, (klirr_, 1.0, 0.0), (gedaempft(rau(tempo(lies("%sWood_medium_00%d.mp3" % (I, i + 1)), 0.9), 3), 900), 0.9, 0.0), (gedaempft(tempo(lies(RP + "drawKnife%d.mp3" % (i + 1)), 0.5), 900), 0.35, 0.03)), 0.72, 0.5)
for i in range(3):
    sch_ = gedaempft(tempo(lies(RP + "knifeSlice%s.mp3" % ("" if i % 2 == 0 else "2")), 0.42 + 0.05 * i), 1150)
    nass_ = gedaempft(rau(tempo(lies("%sPunch_medium_00%d.mp3" % (I, i)), 0.55), 4), 780)
    schreibe("katana_schnitt_%d" % (i + 1), mix(0.5, (sch_, 1.0, 0.0), (nass_, 0.9, 0.015), (gedaempft(tempo(lies("%sSoft_medium_00%d.mp3" % (I, i)), 0.7), 620), 0.6, 0.0), (gedaempft(tempo(lies("%s/cloth%d.mp3" % (G + "/rpg-audio", i + 1)), 0.7), 1000), 0.35, 0.05), (gedaempft(tempo(lies("%sWood_light_00%d.mp3" % (I, i)), 0.5), 800), 0.3, 0.05)), 0.86, 0.45)
# So kaempft der Anzug (figuren/wucht.gd), alles dumpf: griff = Metallhand schliesst sich um ihn (Stoff, satter Griff, ein Knack),
# schleuder = er fliegt los (Luftzug mit Stoff), ramme = ich renne ihn um (Masse und Knochen), einschlag = ich lande zwischen ihnen
# (grosser tiefer Schlag, Stein bricht, Brocken fallen nach)
zw = np.random.default_rng(520)
for i in range(3):
    fl_ = lies("%sPunch_heavy_00%d.mp3" % (I, i))
    sh_ = lies("%sSoft_heavy_00%d.mp3" % (I, i))
    ho_ = lies("%sWood_light_00%d.mp3" % (I, i))
    st_ = lies("%sfootstep_concrete_00%d.mp3" % (G + "/impact-sounds/", i))
    tu_ = lies("%scloth%d.mp3" % (G + "/rpg-audio/", i + 1))
    schreibe("ramme_%d" % (i + 1), mix(0.42, (gedaempft(rau(tempo(sh_, 0.62 + 0.05 * i), 7), 520), 1.0, 0.0), (gedaempft(rau(tempo(fl_, 0.72), 5), 640), 0.9, 0.006), (nur_anschlag(gedaempft(tempo(ho_, 0.5 + 0.06 * i), 860), 0.06), 0.5, 0.035), (gedaempft(tempo(tu_, 0.8), 900), 0.25, 0.05)), 0.9, 0.45)
    if i == 2:
        continue
    schreibe("griff_%d" % (i + 1), mix(0.26, (nur_anschlag(gedaempft(tempo(lies("%sMetal_medium_00%d.mp3" % (I, i)), 0.42), 640), 0.03), 0.6, 0.0), (gedaempft(rau(tempo(sh_, 0.95), 4), 600), 1.0, 0.0), (gedaempft(tempo(tu_, 0.9), 980), 0.5, 0.02), (nur_anschlag(gedaempft(tempo(ho_, 0.75), 900), 0.03), 0.35, 0.075)), 0.72, 0.5)
    schreibe("schleuder_%d" % (i + 1), mix(0.5, (gedaempft(tempo(lies(G + "/opengameart/whoosh-%d.mp3" % (2 + 2 * i)), 0.72), 820), 1.0, 0.0), (gedaempft(luft(0.36, 320, 760, 0.3, zw), 860), 0.7, 0.0), (gedaempft(tempo(tu_, 0.7), 900), 0.35, 0.02)), 0.72, 0.4)
    schreibe("einschlag_%d" % (i + 1), mix(1.15, (gedaempft(rau(tempo(sh_, 0.36), 9), 420), 1.0, 0.0), (gedaempft(rau(tempo(fl_, 0.48), 6), 520), 0.8, 0.0), (gedaempft(tempo(st_, 0.42), 700), 0.6, 0.02),
        (gedaempft(tempo(st_, 0.6), 780), 0.35, 0.17), (gedaempft(tempo(st_, 0.75), 800), 0.22, 0.31), (gedaempft(tempo(st_, 0.9), 800), 0.13, 0.46), (gedaempft(luft(0.9, 420, 230, 0.12, zw), 560), 0.35, 0.04)), 0.94, 0.4)
# der Anzug faltet sich Platte fuer Platte aus dem Geraet, am Ende sitzt er satt; zurueck andersherum.
# Jede Platte ist ein dumpfes Klacken von Holz und Sack, kein Blech
for name_, um_ in (("anzug_an_1", False), ("anzug_aus_1", True)):
    teile_ = [(gedaempft(luft(0.9, 520 if um_ else 260, 260 if um_ else 520, 0.5, zb), 600), 0.45, 0.0)]
    for k in range(9):
        t_ = 0.05 + 0.08 * k + 0.008 * (k % 3)
        h_ = (0.62 - 0.018 * k) if um_ else (0.48 + 0.018 * k)
        teile_ += [(nur_anschlag(gedaempft(tempo(lies("%sWood_medium_00%d.mp3" % (I, k % 4)), h_), 620), 0.045), 0.40 + 0.03 * k, t_),
                   (gedaempft(tempo(lies("%sSoft_medium_00%d.mp3" % (I, k % 4)), 0.8), 520), 0.35, t_)]
    teile_ += [(gedaempft(rau(tempo(lies(I + "Soft_heavy_002.mp3"), 0.6), 6), 480), 1.0, 0.8), (nur_anschlag(gedaempft(tempo(lies(I + "Metal_heavy_002.mp3"), 0.35), 560), 0.05), 0.5, 0.8)]
    schreibe(name_, mix(1.15, *teile_), 0.72, 0.25)
# Riesenanzug: wie der kleine, aber noch tiefer, breiter und laenger. Nichts klingelt.
zr = np.random.default_rng(610)
for i in range(3):
    sr_ = lies("%sSoft_heavy_00%d.mp3" % (I, i))
    pr_ = lies("%sPunch_heavy_00%d.mp3" % (I, i))
    wr_ = lies("%sWood_heavy_00%d.mp3" % (I, i))
    br_ = lies("%sfootstep_concrete_00%d.mp3" % (G + "/impact-sounds/", i))
    mr_ = nur_anschlag(gedaempft(tempo(lies("%sMetal_heavy_00%d.mp3" % (I, i)), 0.30), 560), 0.07)
    schreibe("riesenschritt_%d" % (i + 1), mix(0.42, (gedaempft(rau(tempo(sr_, 0.42 + 0.03 * i), 8), 400), 1.0, 0.0), (gedaempft(tempo(br_, 0.42), 560), 0.55, 0.0), (mr_, 0.25, 0.02)), 0.72, 0.5)
    schreibe("riesenfaust_%d" % (i + 1), mix(0.7, (gedaempft(rau(tempo(sr_, 0.46 + 0.03 * i), 9), 460), 1.0, 0.0), (gedaempft(rau(tempo(pr_, 0.55), 6), 600), 0.95, 0.004), (nur_anschlag(gedaempft(tempo(wr_, 0.45), 760), 0.07), 0.5, 0.04), (mr_, 0.4, 0.0)), 0.94, 0.45)
    schreibe("platte_ab_%d" % (i + 1), mix(0.75, (gedaempft(rau(tempo(wr_, 0.5), 5), 620), 1.0, 0.0), (mr_, 0.7, 0.0), (gedaempft(tempo(lies(RP + "creak%d.mp3" % (i + 1)), 0.6), 720), 0.35, 0.03), (gedaempft(tempo(br_, 0.5), 620), 0.5, 0.34), (mr_, 0.35, 0.36)), 0.84, 0.4)
    if i == 2:
        continue
    schreibe("riesenhieb_%d" % (i + 1), mix(0.6, (gedaempft(tempo(lies(G + "/opengameart/whoosh-%d.mp3" % (2 + 2 * i)), 0.46), 620), 1.0, 0.0), (gedaempft(luft(0.45, 260, 520, 0.4, zr), 640), 0.7, 0.0)), 0.7, 0.4)
    schreibe("auto_hoch_%d" % (i + 1), mix(0.8, (gedaempft(rau(tempo(sr_, 0.6), 6), 520), 0.9, 0.0), (mr_, 0.5, 0.0), (gedaempft(tempo(lies(RP + "creak%d.mp3" % (i + 1)), 0.5), 780), 0.7, 0.08), (gedaempft(tempo(lies(RP + "creak%d.mp3" % (i + 2)), 0.45), 700), 0.5, 0.3)), 0.72, 0.35)
for name_, um_ in (("riese_an_1", False), ("riese_aus_1", True)):
    teile_ = [(gedaempft(luft(1.4, 420 if um_ else 220, 220 if um_ else 420, 0.5, zr), 480), 0.5, 0.0)]
    for k in range(11):
        t_ = 0.06 + 0.115 * k + 0.01 * (k % 3)
        h_ = (0.50 - 0.014 * k) if um_ else (0.36 + 0.014 * k)
        teile_ += [(nur_anschlag(gedaempft(tempo(lies("%sWood_heavy_00%d.mp3" % (I, k % 4)), h_), 560), 0.06), 0.45 + 0.03 * k, t_),
                   (gedaempft(tempo(lies("%sSoft_heavy_00%d.mp3" % (I, k % 4)), 0.6), 460), 0.4, t_)]
    teile_ += [(gedaempft(rau(tempo(lies(I + "Soft_heavy_002.mp3"), 0.42), 8), 420), 1.1, 1.40), (nur_anschlag(gedaempft(tempo(lies(I + "Metal_heavy_002.mp3"), 0.28), 480), 0.08), 0.5, 1.40)]
    schreibe(name_, mix(1.9, *teile_), 0.82, 0.25)
teile_ = [(gedaempft(rau(tempo(lies(I + "Soft_heavy_001.mp3"), 0.36), 9), 430), 1.0, 0.0), (gedaempft(luft(1.2, 500, 220, 0.1, zr), 560), 0.4, 0.0)]
for k in range(8):
    teile_ += [(nur_anschlag(gedaempft(tempo(lies("%sWood_heavy_00%d.mp3" % (I, k % 4)), 0.42 + 0.03 * (k % 3)), 620), 0.07), 0.6 - 0.05 * k, 0.1 + 0.13 * k + 0.03 * zr.random()),
               (nur_anschlag(gedaempft(tempo(lies("%sMetal_heavy_00%d.mp3" % (I, k % 4)), 0.33), 560), 0.06), 0.35 - 0.03 * k, 0.16 + 0.13 * k)]
schreibe("riese_kaputt_1", mix(1.7, *teile_), 0.94, 0.3)
# rollen = schwere Raeder auf Asphalt: tiefes Rauschen mit leichtem Poltern, genau im Kreis (ganze Schwingungen in 2 s)
n_ = int(R * 2)
f_ = np.fft.rfftfreq(n_, 1 / R)
ph_ = np.exp(2j * np.pi * zr.random(len(f_)))
st_ = np.exp(-(np.log2(np.maximum(f_, 1) / 300) / 0.55) ** 2)
ro_ = norm(np.fft.irfft(ph_ * st_, n_))
t_ = np.arange(n_) / R
ro_ = ro_ * (0.75 + 0.18 * np.sin(2 * np.pi * 9 * t_) + 0.10 * np.sin(2 * np.pi * 14 * t_ + 1.0))
schreibe("rollen_1", ro_, 0.6, 0.0005)
schreibe("einrasten_1", mix(0.34, (nur_anschlag(gedaempft(tempo(lies(I + "Wood_medium_002.mp3"), 0.6), 680), 0.05), 0.9, 0.0), (gedaempft(rau(tempo(lies(I + "Soft_heavy_001.mp3"), 0.8), 4), 520), 1.0, 0.08)), 0.6, 0.45)
schreibe("umgehauen_1", mix(1.1, (band(rau(tempo(lies(I + "Punch_heavy_003.mp3"), 0.6), 6), 205, 700), 1.0, 0.0), (band(rau(tempo(lies(I + "Plank_medium_001.mp3"), 0.5), 5), 205, 600), 0.6, 0.4), (band(luft(0.8, 700, 260, 0.2, zb), 210, 900), 0.25, 0.1)), 0.8, 0.35)
# Herzschlag: zwei dumpfe Schlaege je Sekunde
hz_ = np.zeros(int(R * 2))
for a_, st_ in ((0.05, 1.0), (0.3, 0.65), (1.05, 1.0), (1.3, 0.65)):
    l_ = int(R * 0.16); t_ = np.arange(l_) / R
    hz_[int(R * a_):int(R * a_) + l_] += st_ * np.sin(2 * np.pi * (95 * t_ + 1.2 * np.exp(-t_ * 30))) * np.exp(-t_ * 24) * np.minimum(1, t_ / 0.006)
schreibe("herz_1", band(np.tanh(hz_ * 4), 205, 620), 0.6, 0.0005)
