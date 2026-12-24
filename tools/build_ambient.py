# the game's own night-time background: every sound is made here from scratch
import numpy as np, wave, os
SR, N = 32000, 48            # seconds; every tone fits the loop a whole number of times
n = SR * N
t = np.arange(n) / SR
rng = np.random.default_rng(23)
L = np.zeros(n); R = np.zeros(n)
fit = lambda f: round(f * N) / N
def add(sig, pan=0.0, at=0.0):
    i = int(at * SR)
    s = np.roll(np.pad(sig, (0, max(0, n - len(sig))))[:n], i)   # tails wrap round the seam
    L[:] += s * np.sqrt((1 - pan) / 2); R[:] += s * np.sqrt((1 + pan) / 2)
def swell(cycles, phase): return 0.5 - 0.5 * np.cos(2 * np.pi * (cycles * t / N + phase))
# low uneasy drone: D with a flat second that beats against it
for f, a, c, ph, pan in [(36.7, .20, 2, 0, -.2), (36.95, .16, 3, .3, .2), (73.4, .09, 4, .5, -.4), (77.8, .05, 3, .1, .4), (110.0, .035, 5, .7, 0)]:
    add(a * np.sin(2*np.pi*fit(f)*t + 0.6*np.sin(2*np.pi*fit(0.125)*t)) * (0.45 + 0.55*swell(c, ph)), pan)
# wind: noise shaped in the frequency domain, so it loops with no click
def band(lo, hi):
    X = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1/SR)
    X *= np.exp(-((np.log(f + 1) - np.log((lo*hi)**.5)) / np.log(hi/lo)*2)**2)
    y = np.fft.irfft(X, n); return y / np.abs(y).max()
add(0.20 * band(120, 500) * (0.2 + 0.8*swell(3, .2)**2), -.6)
add(0.17 * band(180, 700) * (0.2 + 0.8*swell(4, .6)**2), .6)
add(0.035 * band(600, 1100) * swell(5, .1)**6, .2)
# a slow broken music box, minor and slightly out of tune
def bell(f, a, dur=4.5):
    u = np.arange(int(SR*dur)) / SR
    y = sum(k * np.sin(2*np.pi*f*m*u) * np.exp(-u*d) for m, k, d in [(1, 1, 1.1), (2.76, .32, 2.6), (5.4, .12, 4.5)])
    return a * y * np.minimum(u/0.004, 1)
notes = [587.3, 698.5, 880.0, 830.6, 587.3, 0, 698.5, 659.3, 554.4, 0, 587.3, 440.0]
for k, f in enumerate(notes):
    if f:
        when = 3.0 + k * 1.15 + (0.12 if k % 3 == 2 else 0)
        y = bell(f * (1 + rng.uniform(-.006, .006)), .055)
        add(y, (-1)**k * .35, when)
        add(y * .35, -(-1)**k * .6, when + 0.43)
for k, f in enumerate([880.0, 830.6, 587.3]):             # it tries again, further away
    add(bell(f * 0.5, .03), .7, 31 + k * 1.7)
# distant metal groans and two soft heartbeats
def groan(f, dur, a):
    u = np.arange(int(SR*dur)) / SR
    ph = 2*np.pi*np.cumsum(f*(1 - 0.22*u/dur + 0.02*np.sin(2*np.pi*5*u)))/SR
    return a * (np.sin(ph) + .5*np.sin(2.7*ph) + .25*np.sin(4.1*ph)) * np.sin(np.pi*u/dur)**2
add(groan(190, 3.2, .035), -.8, 18.5); add(groan(142, 4.0, .04), .8, 39.0)
def thump(a):
    u = np.arange(int(SR*.4)) / SR
    return a * np.sin(2*np.pi*(52*u - 22*u*u)) * np.exp(-u*11)
for start in (26.0, 43.5):
    for k in range(3):
        add(thump(.22), 0, start + k*1.05); add(thump(.14), 0, start + k*1.05 + .28)
m = max(np.abs(L).max(), np.abs(R).max())
out = (np.stack([L, R], 1) / m * 0.85 * 32767).astype('<i2')
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../game/sfx/ambient.wav')
with wave.open(path, 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(out.tobytes())
rms = np.sqrt((out.astype(float)**2).mean())/32767
print('ok', path, 'rms', round(float(rms), 3), 'seam', int(np.abs(out[0].astype(int)-out[-1].astype(int)).max()))
