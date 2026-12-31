"""Weiche, dunkle Geraeusche fuer die Greifarme und Wasser (kein helles Klingeln). Alles andere: echt.py.
Nicht tiefer als etwa 150 Hz: das gibt der iPhone-Lautsprecher nicht mehr wieder.
python3 tools/ton/bauen.py  -> schreibt ton/*.ogg (braucht numpy und ffmpeg)"""
import os, subprocess, tempfile, wave
import numpy as np

R = 44100
ZIEL = os.path.join(os.path.dirname(__file__), "..", "..", "ton")
z = np.random.default_rng(7)


def zeit(s):
    return np.arange(int(R * s)) / R


def tief(x, f, mal=2):
    """Tiefpass ueber das Spektrum (weiche Flanke)."""
    s = np.fft.rfft(x, len(x) * 2)
    fr = np.fft.rfftfreq(len(x) * 2, 1 / R)
    return np.fft.irfft(s / (1 + (fr / f) ** (2 * mal)))[: len(x)]


def hoch(x, f):
    return x - tief(x, f, 1)


def rausch(n):
    return z.standard_normal(n)


def norm(x, p):
    n = int(R * 0.004)
    x[:n] *= np.linspace(0, 1, n) ** 0.5
    m = int(len(x) * 0.25)
    x[-m:] *= np.linspace(1, 0, m)
    return x / np.abs(x).max() * p


def rums(f0, f1, ab, s, dumpf, koernig):
    """Dumpfer Schlag: Ton, der schnell absackt, dazu weiches Rauschen."""
    t = zeit(s)
    f = f1 + (f0 - f1) * np.exp(-t * 35)
    k = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * ab)
    g = tief(rausch(len(t)), dumpf) * np.exp(-t * ab * 2.2)
    return k + g / np.abs(g).max() * koernig


def surren(s, f0, f1, dumpf):
    """Arm faehrt: leises tiefes Surren mit Luftzug."""
    t = zeit(s)
    u = t / s
    f = f0 + (f1 - f0) * u
    ph = 2 * np.pi * np.cumsum(f) / R
    m = np.sin(ph) + 0.35 * np.sin(2 * ph + 0.5) + 0.12 * np.sin(3 * ph)
    luft = hoch(tief(rausch(len(t)), dumpf), 200)
    huelle = np.sin(np.pi * np.clip(u, 0, 1) ** 0.6) ** 1.3
    return (0.35 * m + luft / np.abs(luft).max()) * huelle


toene = {
    # Hand setzt auf: Gummi auf Stein
    "aufsetzen_1": norm(rums(300, 170, 34, 0.16, 1100, 0.8), 0.7),
    "aufsetzen_2": norm(rums(270, 155, 32, 0.17, 1000, 0.85), 0.7),
    # Arm faehrt aus, ein, schnellt los
    "arm_1": norm(surren(0.34, 170, 250, 1100), 0.6),
    "arm_2": norm(surren(0.38, 155, 225, 1000), 0.6),
    # Hand packt zu: zwei kurze dumpfe Griffe
    "greif_1": None, "greif_2": None,
}
for i, (a, d) in enumerate([(0.05, 1100), (0.06, 950)]):
    x = np.zeros(int(R * 0.26))
    for w, st, f in [(0.0, 0.6, 340), (a, 1.0, 280)]:
        r = rums(f, f * 0.6, 32, 0.19, d, 0.8) * st
        o = int(R * w)
        x[o:o + len(r)] += r
    toene["greif_%d" % (i + 1)] = norm(x, 0.7)
# Wasser: weiches Rauschen, das aufgeht und verrieselt
for i in range(2):
    t = zeit(0.75)
    x = hoch(tief(rausch(len(t)), 1500), 250) * (1 - np.exp(-t * 60)) * np.exp(-t * (7 + i))
    x += 0.25 * x.std() * np.sin(2 * np.pi * np.cumsum(230 + 160 * np.exp(-t * 18)) / R) * np.exp(-t * 16) * 4
    toene["platsch_%d" % (i + 1)] = norm(x, 0.6)

# Gartenzwerg: Steingut kracht auf Stein, ein paar dumpfe Scherben (kein Klingeln)
for i, f0 in enumerate([520, 610, 460]):
    x = np.zeros(int(R * 0.42))
    for w, st, k in [(0.0, 1.0, 1.0), (0.05, 0.45, 1.35), (0.10 + 0.02 * i, 0.35, 1.2), (0.17, 0.2, 1.6)]:
        t = zeit(0.2)
        y = tief(rausch(len(t)), 2600) * np.exp(-t * 55)
        y /= np.abs(y).max()
        for m, a in [(1.0, 0.5), (1.52, 0.35), (2.23, 0.2)]:
            y += a * np.sin(2 * np.pi * f0 * k * m * t) * np.exp(-t * (48 + 20 * m))
        o = int(R * w)
        x[o:o + len(y)] += (y * st)[: len(x) - o]
    toene["scherben_%d" % (i + 1)] = norm(hoch(x, 200), 0.75)
# Ball: hohler, weicher Aufsetzer
for i, f0 in enumerate([300, 330, 280]):
    t = zeit(0.2)
    x = np.sin(2 * np.pi * np.cumsum(f0 * (0.75 + 0.25 * np.exp(-t * 50))) / R) * np.exp(-t * 30)
    g = tief(rausch(len(t)), 1300) * np.exp(-t * 90)
    toene["ball_%d" % (i + 1)] = norm(x + 0.8 * g / np.abs(g).max(), 0.7)
# Trampolin: Tuch gibt nach, Federn ziehen hoch
for i, f0 in enumerate([210, 235]):
    t = zeit(0.42)
    f = f0 * (1.0 + 0.75 * np.clip(t / 0.3, 0, 1) ** 1.5)
    x = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * 9) * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * t))
    g = tief(rausch(len(t)), 900) * np.exp(-t * 30)
    toene["federn_%d" % (i + 1)] = norm(x + 0.9 * g / np.abs(g).max(), 0.7)

NUR = os.environ.get("NUR", "").split(",")        # NUR=ball,federn schreibt nur diese (die anderen gefallen ihm)
if NUR != [""]:
    toene = {k: x for k, x in toene.items() if k.rsplit("_", 1)[0] in NUR}
for name, x in toene.items():
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        w = wave.open(f, "wb")
        w.setparams((1, 2, R, 0, "NONE", ""))
        w.writeframes((x * 32767).astype("<i2").tobytes())
        w.close()
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "4", os.path.join(ZIEL, name + ".ogg")], check=True)
    sp = np.abs(np.fft.rfft(x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1 / R)
    print("%-15s %.2f s  Schwerpunkt %4d Hz  ueber 2 kHz %.1f %%" % (name, len(x) / R, (sp * fr).sum() / sp.sum(), 100 * sp[fr > 2000].sum() / sp.sum()))
