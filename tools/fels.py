"""Felswand fuer texturen/fels.jpg: selbst gerechnet (Schichten, Risse, Koernung), ohne Naht.
python3 tools/fels.py"""
import os
import numpy as np
from PIL import Image

N = 512
z = np.random.default_rng(5)


def rausch(kx, ky, stufen, hart=0.55):
    """Rauschen ohne Naht; kx, ky = Wellen je Bild"""
    f = np.fft.fft2(z.standard_normal((N, N)))
    qx, qy = np.meshgrid(np.fft.fftfreq(N, 1 / N), np.fft.fftfreq(N, 1 / N))
    r = np.zeros((N, N))
    for i in range(stufen):
        g = np.exp(-((np.hypot(qx / kx, qy / ky) / 2 ** i - 1) ** 2) * 3)
        a = np.fft.ifft2(f * g).real
        r += a / a.std() * hart ** i
    return r / r.std()


y, x = np.mgrid[0:N, 0:N] / N
form = rausch(3, 5, 6)
quer = rausch(2, 14, 4)
risse = np.exp(-(np.abs(rausch(4, 3, 4)) / 0.07)) + 0.7 * np.exp(-(np.abs(rausch(7, 3, 3)) / 0.06))
licht = np.roll(form, 3, 0) - form
b = 0.5 + 0.05 * form + 0.045 * quer + 0.16 * np.tanh(licht * 3) - 0.24 * np.clip(risse, 0, 1) + 0.02 * z.standard_normal((N, N))
b += 0.5 - b.mean()
bild = np.stack([b * 1.01, b, b * 0.98], -1)
Image.fromarray((np.clip(bild, 0.05, 0.95) * 255).astype("u1")).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "texturen", "fels.jpg"), quality=88)
