"""Stimmen der Menschen: echte Aufnahmen (alle CC0, Quellen in ton/QUELLEN.md), nur geschnitten und gleich laut
gemacht. Nichts uebersteuern, nichts verstimmen - sonst klingt es verzerrt.
python3 tools/ton/stimmen.py ROH MEDIEVAL CDOGS
  ROH: fs_<Freesound-Nr>.mp3, oga_<Name>.ogg, pack/RPG Voice Starter Pack/, m15/slightscream-NN.flac
  MEDIEVAL: assets/sound aus dem Projekt Medieval Underground
  CDOGS: Paket cdogs-sdl-data (.../cdogs-sdl/sounds/chars)"""
import os, subprocess, sys, tempfile, wave
import numpy as np

R = 44100
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "ton")
ROH, MED, CD = sys.argv[1:4]


def lies(f):
    if not os.path.exists(f):
        sys.exit("fehlt: " + f)
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
    return x - x.mean()


def stueck(f, nr):
    """Der nr-te Laut einer Aufnahme (Pausen ab 0,18 s trennen)"""
    x = lies(f)
    w = 882
    n = len(x) // w * w
    e = np.sqrt((x[:n].reshape(-1, w) ** 2).mean(1))
    an = e > 0.06 * e.max()
    teile, i = [], 0
    while i < len(an):
        if an[i]:
            j, still = i, 0
            while j < len(an) and still < 9:
                still = 0 if an[j] else still + 1
                j += 1
            teile.append((i, j - still))
            i = j
        else:
            i += 1
    a, b = teile[nr]
    return x[max(0, a * w - 400): b * w + 600]


def fs(n, k=0): return (ROH + "/fs_%d.mp3" % n, k)
def oga(n, k=0): return (ROH + "/oga_%s.ogg" % n, k)
def pack(t, n): return (ROH + "/pack/RPG Voice Starter Pack/Type %d/damaged%d.wav" % (t, n), 0)
def med(n): return (MED + "/%s.mp3" % n, 0)
def m15(n): return (ROH + "/m15/slightscream-%02d.flac" % n, 0)
def cd(n): return (CD + "/%s.ogg" % n, 0)


GR = "female_hurt_grunts_groans_1"
# Sprecher: Schreie, kurze Laute
STIMMEN = {
    "m1": ([med("k_schmerz5"), med("k_schwer1"), med("k_schwer2")], [med("k_schmerz1"), med("k_schmerz4"), med("k_anstr3")]),
    "m2": ([med("k_schmerz2"), med("k_schmerz3"), med("k_schwer3")], [med("k_anstr2"), med("k_anstr4"), med("k_anstr5")]),
    "m3": ([med("r_schwer2"), med("r_schmerz1"), med("r_tod3")], [med("r_schmerz4"), med("r_schmerz5"), med("r_anstr3")]),
    "m4": ([med("r_schwer1"), med("r_schwer3"), med("r_schmerz3")], [med("r_schmerz2"), med("r_schmerz6")]),
    "m5": ([fs(556976, 0), fs(556976, 1)], [fs(556976, 2), fs(556976, 4), fs(556976, 5)]),
    "m6": ([cd("die/man/3"), cd("die/man/4"), cd("die/man/5")], [cd("alert/man/0"), cd("alert/man/1")]),
    "m7": ([fs(416545)], [m15(6), m15(9), m15(10)]),
    "m8": ([fs(325548, 2), fs(325548, 4)], [m15(5), m15(1), m15(13)]),
    "f1": ([oga(GR, 3), oga("female_exasperated_yell")], [oga(GR, 0), oga(GR, 1), oga(GR, 4)]),
    "f2": ([fs(319258, 1), fs(319258, 2), fs(319258, 3)], [fs(319258, 6), fs(796094)]),
    "f3": ([fs(169810, 0), fs(169811)], [pack(1, 1), pack(1, 3)]),
    "f4": ([fs(351333, 1), fs(351333, 0)], [pack(2, 2), pack(2, 3)]),
    "f5": ([fs(208893, 0), fs(208893, 1)], [oga(GR, 2), fs(796094)]),
    "f6": ([oga("please_help_somebody", 0), oga("please_help_somebody", 5), oga("please_help_somebody", 9)], [oga("please_help_somebody", 3), oga("female_distressed_no_no_no", 3), oga("female_distressed_no_no_no", 4)]),
    "f7": ([fs(219666)], [fs(475296), pack(3, 2)]),
    "f8": ([oga("female_scream_1")], [oga(GR, 6), oga(GR, 2)]),
    "f9": ([fs(400183)], [pack(2, 3), pack(1, 1)]),
}
for name, arten in STIMMEN.items():
    for art, liste in zip(["schrei", "au"], arten):
        for i, (f, k) in enumerate(liste):
            x = stueck(f, k)
            s = np.fft.rfft(x, len(x) * 2)
            fr = np.fft.rfftfreq(len(x) * 2, 1 / R) + 1e-3
            x = np.fft.irfft(s / np.sqrt(1 + (110 / fr) ** 4), len(x) * 2)[:len(x)]      # nur Rumpeln weg
            lang = 1.45 if art == "schrei" else 0.75
            gekuerzt = len(x) > R * lang
            x = x[:int(R * lang)]
            m = int(R * (0.3 if gekuerzt else 0.03))          # gekuerzt: weich ausklingen
            x[-m:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m))
            x[:90] *= np.linspace(0, 1, 90)
            laut = 0.15 if art == "schrei" else 0.13          # gleich laut, aber nie uebersteuern
            x *= min(laut / x.std(), 0.85 / np.abs(x).max())
            with tempfile.NamedTemporaryFile(suffix=".wav") as t:
                w = wave.open(t, "wb")
                w.setparams((1, 2, R, 0, "NONE", ""))
                w.writeframes((x * 32767).astype("<i2").tobytes())
                w.close()
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "6", os.path.join(ZIEL, "stimme_%s_%s_%d.ogg" % (name, art, i + 1))], check=True)
            print("%s %s %d  %.2f s  Spitze %.2f  laut %.1f dB" % (name, art, i + 1, len(x) / R, np.abs(x).max(), 20 * np.log10(x.std())))
