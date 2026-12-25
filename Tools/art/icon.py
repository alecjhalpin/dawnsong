"""Builds the app icon SVGs: a cardinal singing at sunrise."""
import re, sys
from birds import BIRDS, bird

def art(b, pose='sing'):
    s = bird(next(x for x in BIRDS if x['id'] == b), pose)
    return re.sub(r'^<svg[^>]*>|</svg>$', '', s)

def rays(n, r0, r1, col, op):
    import math
    out = ''
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n; w = 2 * math.pi / n * .24
        pts = [(512 + r * math.cos(t), 700 + r * math.sin(t)) for r, t in ((r0, a - w * .8), (r1, a - w), (r1, a + w), (r0, a + w * .8))]
        out += '<polygon points="%s" fill="%s" opacity="%s"/>' % (' '.join('%.1f,%.1f' % p for p in pts), col, op)
    return out

def icon(mode):
    if mode == 'tinted':
        sky = '<rect width="1024" height="1024" fill="#000"/>'; sun = '<circle cx="512" cy="700" r="330" fill="#6E6E6E"/>'; ray = ''
        hill1, hill2 = '#3C3C3C', '#262626'
    elif mode == 'dark':
        sky = '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0D1626"/><stop offset=".62" stop-color="#22314F"/><stop offset="1" stop-color="#5A4568"/></linearGradient></defs><rect width="1024" height="1024" fill="url(#g)"/>'
        sun = '<circle cx="512" cy="700" r="330" fill="#E9A85A"/>'; ray = rays(18, 380, 1100, '#F3C77A', .07); hill1, hill2 = '#1E3A40', '#12272E'
    else:
        sky = '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2F7C8A"/><stop offset=".5" stop-color="#7FBBAE"/><stop offset=".8" stop-color="#F8D48C"/></linearGradient></defs><rect width="1024" height="1024" fill="url(#g)"/>'
        sun = '<circle cx="512" cy="700" r="330" fill="#FFD25E"/>'; ray = rays(18, 380, 1100, '#FFF1C4', .20); hill1, hill2 = '#2F6F63', '#1D4E49'
    hills = (f'<path d="M0 800 C180 700 330 760 512 800 C700 842 860 740 1024 770 V1024 H0 Z" fill="{hill1}"/>'
             f'<path d="M0 902 C220 830 420 900 600 902 C780 904 900 850 1024 872 V1024 H0 Z" fill="{hill2}"/>')
    b = f'<g transform="translate(160 92) scale(3.5)">{art("cardinal")}</g>'
    if mode == 'tinted': b = f'<g filter="url(#bw)">{b}</g><defs><filter id="bw"><feColorMatrix type="matrix" values=".45 .45 .3 0 .12 .45 .45 .3 0 .12 .45 .45 .3 0 .12 0 0 0 1 0"/></filter></defs>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{sky}{ray}{sun}{hills}{b}</svg>'

if __name__ == '__main__':
    for m in ('light', 'dark', 'tinted'): open(f'{sys.argv[1]}/icon-{m}.svg', 'w').write(icon(m))
