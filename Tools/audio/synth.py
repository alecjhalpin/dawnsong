"""Synthesizes every sound in Dawnsong. Nothing here is sampled or recorded.

Bird songs are stylized sketches of each species' rhythm and shape, not field recordings.
usage: python3 synth.py <outDir>
"""
import os, subprocess, sys
import numpy as np
SR = 44100
rng = np.random.default_rng(7)

def env(n, a, r):
    e = np.ones(n); a = max(1, int(a * SR)); r = max(1, int(r * SR)); a = min(a, n // 2); r = min(r, n - a)
    e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2; e[n - r:] = np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return e

def sweep(f0, f1, dur, vib=0, vibr=0, h2=.16, bend=1.0, a=.012, r=.05, amp=1.0, fm=0, fmr=0):
    n = int(dur * SR); t = np.arange(n) / SR; x = np.linspace(0, 1, n) ** bend
    f = f0 * (f1 / f0) ** x + vib * np.sin(2 * np.pi * vibr * t) + fm * np.sin(2 * np.pi * fmr * t)
    p = 2 * np.pi * np.cumsum(f) / SR
    return amp * env(n, a, r) * (np.sin(p) + h2 * np.sin(2 * p) + .04 * np.sin(3 * p))

def reverb(x, secs=.9, wet=.22, tail=.7):
    n = int(secs * SR); ir = rng.normal(size=n) * np.exp(-np.linspace(0, 7, n))
    ir = np.convolve(ir, np.ones(6) / 6, 'same'); ir /= np.sqrt((ir ** 2).sum())
    x = np.concatenate([x, np.zeros(int(tail * SR))]); L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L)[:len(x)]
    out = x + wet * y
    out[-int(.08 * SR):] *= np.linspace(1, 0, int(.08 * SR))
    return out

def norm(x, peak): return x / max(1e-9, np.abs(x).max()) * peak
def gap(s): return np.zeros(int(s * SR))
def seq(*parts): return np.concatenate(parts)

def save(name, x, peak=.7, aac=False):
    x = norm(x, peak); raw = (np.clip(x, -1, 1) * 32767).astype('<i2').tobytes()
    out = f'{OUT}/{name}.' + ('m4a' if aac else 'wav')
    codec = ['-c:a', 'aac', '-b:a', '96k'] if aac else ['-c:a', 'pcm_s16le']
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-map_metadata', '-1', *codec, out], input=raw, check=True)

# One note per row, C major pentatonic, so any solution sounds in tune.
SCALE = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51, 1567.98, 1760.0]
def note(f):
    chirp = sweep(f * .82, f, .05, a=.006, r=.012, amp=.8)
    body = sweep(f, f * 1.003, .30, vib=f * .006, vibr=7, h2=.22, a=.01, r=.24)
    return reverb(seq(chirp, body), wet=.26, tail=.35)

def S(*n):
    """n: (f0, f1, dur, gapAfter[, extra dict])"""
    out = []
    for q in n:
        out += [sweep(q[0], q[1], q[2], **(q[4] if len(q) > 4 else {})), gap(q[3])]
    return seq(*out)
def rep(k, *n): return seq(*[S(*n) for _ in range(k)])
def trill(f0, f1, rate, dur, amp=1.0):
    step = 1 / rate; return seq(*[S((f0, f1, step * .62, step * .38, dict(amp=amp * (.55 + .45 * min(1, i / 3)), a=.004, r=.012))) for i in range(int(dur * rate))])
buzz = dict(fm=260, fmr=120)

SONGS = {
 'robin': lambda: S((2200,2900,.16,.05),(2700,2100,.16,.12),(2300,3000,.16,.05),(2800,2200,.18,.18),(2100,2800,.16,.05),(2900,2300,.2,0)),
 'chickadee': lambda: S((3900,3850,.38,.12,dict(a=.03,r=.08)),(3400,3380,.24,.05,dict(a=.02,r=.06)),(3380,3340,.3,0,dict(a=.02,r=.1))),
 'cardinal': lambda: seq(rep(3,(3600,1900,.26,.07)), rep(5,(2100,2700,.1,.05))),
 'goldfinch': lambda: S((3600,4300,.09,.05),(4200,3300,.1,.05),(3500,4400,.09,.05),(4300,3100,.16,.2),(3700,4500,.09,.05),(4300,3400,.1,.05),(3600,4200,.14,0)),
 'waxwing': lambda: rep(3,(6100,5900,.36,.2,dict(fm=90,fmr=60,a=.05,r=.1,h2=.03))),
 'oriole': lambda: S((1900,2300,.18,.07),(2400,1900,.16,.07),(1800,2600,.2,.1),(2500,2100,.14,.06),(2000,2400,.24,0)),
 'bluejay': lambda: rep(2,(2700,2300,.3,.16,dict(h2=.6,fm=180,fmr=90,a=.01,r=.06))),
 'downy': lambda: seq(S((3700,3600,.07,.35)), *[S((3600*(1-i*.012),3000*(1-i*.012),.045,.03)) for i in range(14)]),
 'nuthatch': lambda: rep(6,(1500,1650,.11,.08,dict(h2=.55,fm=70,fmr=55))),
 'redwing': lambda: seq(S((2200,2500,.1,.04),(2700,2400,.1,.04)), trill(3400,2900,34,.75)),
 'kingfisher': lambda: rep(18,(3100,2300,.028,.026,dict(h2=.5))),
 'yellowthroat': lambda: rep(4,(2600,4000,.09,.02),(4000,3000,.09,.02),(3000,2600,.08,.04)),
 'bluebird': lambda: S((2100,2500,.17,.06),(2500,1900,.2,.12),(2000,2300,.12,.05),(2400,1900,.24,0)),
 'swallow': lambda: seq(rep(5,(3200,4600,.05,.03),(4500,3500,.05,.03)), trill(2700,3300,42,.3), S((4300,4700,.12,0))),
 'indigo': lambda: seq(*[rep(2,(a,b,.12,.05)) for a,b in ((4800,3600),(3400,4700),(4300,3300),(3300,4100))]),
 'junco': lambda: trill(4100,3500,17,1.3),
 'titmouse': lambda: rep(4,(2900,2050,.24,.09)),
 'tanager': lambda: rep(4,(2300,3000,.15,.03,buzz),(2900,2200,.15,.1,buzz)),
 'vermilion': lambda: seq(*[S((3300+i*160,3900+i*160,.05,.05-i*.004)) for i in range(7)], S((4700,4000,.2,0))),
 'cactuswren': lambda: rep(11,(1300,1500,.06,.05,dict(h2=.7,fm=120,fmr=70))),
 'verdin': lambda: rep(3,(3700,3500,.2,.13)),
 'painted': lambda: S((3600,4400,.09,.03),(4300,3300,.1,.03),(3200,4600,.09,.03),(4000,2900,.12,.04),(3000,4200,.1,.03),(4400,3500,.1,.03),(3300,4000,.14,0)),
 'hummingbird': lambda: seq(rep(4,(5200,4400,.05,.05)), rep(6,(4700,5300,.03,.03))),
 'woodthrush': lambda: seq(S((1900,1900,.12,.03),(2500,2550,.26,.04,dict(vib=30,vibr=9))), trill(3300,3900,38,.5,.6), gap(.3), S((2100,2100,.12,.03),(2900,2850,.28,.02,dict(vib=30,vibr=9))), trill(3900,3300,38,.45,.6)),
 'eurorobin': lambda: S((4300,3300,.12,.04),(3200,3900,.1,.03),(5000,4700,.2,.06),(3500,2600,.14,.04),(2700,3300,.09,.03),(3300,2900,.09,.03),(2900,2500,.22,0)),
 'bluetit': lambda: seq(S((5200,5000,.12,.05),(5200,5000,.12,.06)), trill(4300,3800,20,.7)),
 'bullfinch': lambda: S((2300,1950,.32,.35,dict(a=.04,r=.12)),(2250,1900,.34,0,dict(a=.04,r=.12))),
}

def pad(freqs, dur):
    n = int(dur * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for f in freqs:
        for d in (-.35, .3): y += np.sin(2 * np.pi * (f + d) * t + rng.uniform(0, 6)) + .25 * np.sin(4 * np.pi * (f + d) * t)
    return y * env(n, dur * .45, dur * .5)

def ambience():
    """A quiet 40-second dawn: slow chords, a little wind, distant birds. Starts and ends silent so it can loop."""
    n = 40 * SR; y = np.zeros(n)
    for i, ch in enumerate([(130.8,196,329.6),(110,164.8,261.6,392),(87.3,174.6,261.6,329.6),(98,196,293.7,392),(130.8,196,293.7,329.6)]):
        c = pad(ch, 10); s = int(i * 7.4 * SR); c = c[:max(0, n - s)]; y[s:s + len(c)] += c * .16
    w = np.cumsum(rng.normal(size=n)); w -= np.convolve(np.pad(w, (400, 400), 'edge'), np.ones(801) / 801, 'valid'); w /= np.abs(w).max()
    y += w * .16 * (1 + .5 * np.sin(2 * np.pi * np.arange(n) / SR / 13))
    for k, at in zip(['bluebird','titmouse','robin','bullfinch','oriole','chickadee'], (4, 10.5, 17, 23.5, 28, 34)):
        b = reverb(SONGS[k](), 1.8, .9, 1.2); s = int(at * SR); b = norm(b, .10)[:n - s]; y[s:s + len(b)] += b
    f = int(2.5 * SR); y[:f] *= np.linspace(0, 1, f) ** 1.5; y[-f:] *= np.linspace(1, 0, f) ** 1.5
    return y

if __name__ == '__main__':
    OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
    for i, f in enumerate(SCALE): save(f'note{i}', note(f), .55)
    for k, fn in SONGS.items(): save(f'song-{k}', reverb(fn(), wet=.3), .6, aac=True)
    tick = lambda f, d: sweep(f, f * .7, d, h2=.4, a=.001, r=d * .9) + .25 * env(int(d * SR), .001, d * .9) * rng.normal(size=int(d * SR))
    save('mark', tick(900, .035), .22); save('unmark', tick(620, .04), .2); save('tap', tick(1200, .03), .2)
    save('oops', reverb(S((330,300,.12,.05,dict(h2=.4)),(262,240,.2,0,dict(h2=.4))), wet=.12, tail=.2), .4)
    save('hint', reverb(S((1318,1318,.09,.0),(1568,1568,.09,.0),(2093,2093,.22,0)), wet=.4), .32)
    save('unlock', reverb(S((784,784,.12,.02),(988,988,.12,.02),(1175,1175,.12,.02),(1568,1570,.5,0,dict(vib=9,vibr=6,r=.4))), wet=.4), .5)
    save('ambience', ambience(), .5, aac=True)
